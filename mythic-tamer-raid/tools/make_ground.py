"""地面テクスチャのシート（暗い背景に正方形の見本が3枚横並び）を、継ぎ目なく敷き詰められる地面タイルに変換するスクリプト。

使い方: python3 tools/make_ground.py シート画像 出力フォルダ 名前1 名前2 名前3 [--size 96]
例:     python3 tools/make_ground.py assets/raw/ground_town.jpg assets/pixel/ground town_g town_v town_r
- 見本を自動で見つけて切り出す（枠や下の灰色の帯は内側に少し削って避ける）
- 右端と左端・下端と上端がつながるように、いちばん差の小さい線（最小コストの継ぎ目）で継ぎ合わせる。
  ぼかして混ぜないので、石畳の線などがにじまない
- size×size（論理px）に縮小し、色を減らしてドット絵の見た目にそろえる
"""
import sys, os
import numpy as np
from PIL import Image

args = [a for a in sys.argv[1:] if not a.startswith('--')]
SIZE = int(sys.argv[sys.argv.index('--size') + 1]) if '--size' in sys.argv else 96
if '--size' in sys.argv:
    args.remove(str(SIZE))
# --grid 0,1 ：目地（タイルの線）がまっすぐ格子になっている見本の番号。目地の間隔の整数倍で切り出す（継ぎ合わせ不要）
GRID = [int(v) for v in sys.argv[sys.argv.index('--grid') + 1].split(',')] if '--grid' in sys.argv else []
if '--grid' in sys.argv:
    args.remove(sys.argv[sys.argv.index('--grid') + 1])
# --colors N ：減色の数（既定 20）。小さな色つきの粒（貝がら等）が多い見本は多めにする
NCOL = int(sys.argv[sys.argv.index('--colors') + 1]) if '--colors' in sys.argv else 20
if '--colors' in sys.argv:
    args.remove(str(NCOL))
src, out, names = args[0], args[1].rstrip('/'), args[2:]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
bg = np.median(np.concatenate([im[:6].reshape(-1, 3), im[-6:].reshape(-1, 3)]), 0)
fg = np.abs(im - bg).sum(2) > 24

# 見本の範囲：全体の範囲を見本の数で等分する（見本はいつも同じ大きさで横並び。すき間や枠は内側を削って避ける）
cols = np.where(fg.mean(0) > .3)[0]
rows = np.where(fg.mean(1) > .3)[0]
X0, X1, Y0, Y1 = cols.min(), cols.max() + 1, rows.min(), rows.max() + 1
cw = (X1 - X0) / len(names)
segs = [(int(X0 + k * cw), int(X0 + (k + 1) * cw)) for k in range(len(names))]
assert len(segs) == len(names), f'found {len(segs)} swatches'


def seam_cut(A, B):
    """A と B（同じ大きさの重なり部分）の差が最小になる縦の継ぎ目。左は A、右は B を使うマスクを返す"""
    e = np.abs(A - B).sum(2).astype(float)
    h, w = e.shape
    cost = e.copy()
    back = np.zeros((h, w), int)
    for y in range(1, h):
        for xx in range(w):
            lo, hi = max(0, xx - 1), min(w, xx + 2)
            k = lo + int(np.argmin(cost[y - 1, lo:hi]))
            back[y, xx] = k
            cost[y, xx] += cost[y - 1, k]
    path = np.zeros(h, int)
    path[-1] = int(np.argmin(cost[-1]))
    for y in range(h - 1, 0, -1):
        path[y - 1] = back[y, path[y]]
    mask = np.arange(w)[None, :] < path[:, None]
    return mask


def tile_x(A, ov):
    """横方向に継ぎ目なくする。周期 P = 幅 − ov"""
    h, w, _ = A.shape
    P = w - ov
    T = A[:, :P].copy()
    # 左端 [0, ov) を、右はみ出し部分 A[:, P:P+ov]（＝右端から続く絵）と継ぎ合わせる
    m = seam_cut(A[:, P:P + ov], A[:, :ov])
    T[:, :ov][m] = A[:, P:P + ov][m]
    return T


def grid_lines(prof):
    """明るさの列（行）平均から、目地（暗い線）の位置を返す"""
    p = prof - np.convolve(prof, np.ones(15) / 15, 'same')
    idx = [i for i in range(2, len(p) - 2) if p[i] == p[i - 2:i + 3].min() and p[i] < min(-3, p.min() * .5)]  # ひびなど弱い線は除く
    out_ = []
    for i in idx:
        if not out_ or i - out_[-1] > 20:
            out_.append(i)
    return out_


for k_, ((x0, x1), name) in enumerate(zip(segs, names)):
    y0, y1 = Y0, Y1
    ins = int(min(x1 - x0, y1 - y0) * .09)
    x0, x1, y0, y1 = x0 + ins, x1 - ins, y0 + ins, y1 - ins
    if k_ in GRID:
        L = im[y0:y1, x0:x1].sum(2).astype(float)
        gx, gy = grid_lines(L.mean(0)), grid_lines(L.mean(1))
        # いちばん離れた2本の目地のあいだ（目地の数−1 マス分）を1周期にする
        T = im[y0 + gy[0]:y0 + gy[-1], x0 + gx[0]:x0 + gx[-1]].astype(float)
        n = min(T.shape[0], T.shape[1])
        img = Image.fromarray(T.astype(np.uint8)).resize((SIZE, SIZE), Image.BOX)
        img = img.quantize(colors=NCOL, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
        img.save(f'{out}/{name}.png')
        print(name, 'grid', gx, gy, '->', SIZE)
        continue
    n = min(x1 - x0, y1 - y0)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    A = im[cy - n // 2: cy - n // 2 + n, cx - n // 2: cx - n // 2 + n].astype(float)
    ov = int(n * .22)
    T = tile_x(A, ov)
    T = tile_x(T.transpose(1, 0, 2), ov).transpose(1, 0, 2)
    img = Image.fromarray(np.clip(T, 0, 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BOX)
    img = img.quantize(colors=NCOL, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
    img.save(f'{out}/{name}.png')
    print(name, 'swatch', n, 'period', n - ov, '->', SIZE)
