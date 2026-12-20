"""シート画像（灰色背景・グリッド配置）を マスごとに切り分け、背景を抜いて 512px 正方形の PNG にする。
使い方: python3 -I tools/cut_sheet.py art/raw/weapons_sheet.jpg 4 2 name1,name2,...  （pastel-pop フォルダで）
背景抜きは leather-factory/tools/cut_icons.py と同じ方式。"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def cut_array(a, square=True, holes=True):
    a = a.astype(np.float32)
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1)
    greyish = (sat < 0.16) & (mx > 70)
    lab, _ = nd.label(greyish)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    bg = nd.binary_erosion(bg, iterations=3)
    w = bg.astype(np.float32)
    s = 40
    den = nd.gaussian_filter(w, s) + 1e-6
    B = np.dstack([nd.gaussian_filter(a[..., c] * w, s) / den for c in range(3)])
    d = np.sqrt(((a - B) ** 2).sum(2))
    alpha = np.clip((d - 22) / 70, 0, 1)
    solid = nd.binary_fill_holes(nd.binary_closing(d > 60, iterations=2))
    solid = nd.binary_opening(solid, iterations=2)
    alpha = np.maximum(alpha, solid.astype(np.float32))
    # 輪っかの内側など、囲まれた背景色の大きな穴は透明に戻す
    hole = (d < 14) & (sat < 0.08) & holes
    lab3, n3 = nd.label(hole)
    if n3:
        sz = nd.sum(hole, lab3, range(1, n3 + 1))
        big = np.isin(lab3, [i + 1 for i, v in enumerate(sz) if v > 400])
        big = nd.binary_dilation(big, iterations=1) & (d < 22)
        alpha[big] = 0
    alpha[bg & ~solid] = 0
    near = nd.binary_dilation(solid, iterations=3)
    darker = (a.mean(2) < B.mean(2) + 6) & (sat < 0.25)
    alpha[~near & darker] = 0
    keep = alpha > 0.05
    lab2, n = nd.label(keep)
    if n:
        sizes = nd.sum(keep, lab2, range(1, n + 1))
        small = np.isin(lab2, [i + 1 for i, sz in enumerate(sizes) if sz < 150])
        alpha[small] = 0
    al = np.maximum(alpha, 1e-3)[..., None]
    F = np.clip(B + (a - B) / al, 0, 255)
    F = np.where(alpha[..., None] > 0.95, a, F)
    im = Image.fromarray(np.dstack([F, alpha * 255]).astype(np.uint8), 'RGBA')
    ys, xs = np.where(alpha > 0.1)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    if not square:
        return im.crop((max(x0 - 6, 0), max(y0 - 6, 0), x1 + 6, y1 + 6))
    side = int(max(x1 - x0, y1 - y0) * 1.06)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im.crop((x0, y0, x1, y1)), (x0 - (cx - side // 2), y0 - (cy - side // 2)))
    return sq.resize((512, 512), Image.LANCZOS)


def main():
    path, cols, rows, names = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(',')
    a = np.asarray(Image.open(path).convert('RGB'))
    H, W, _ = a.shape
    os.makedirs('art', exist_ok=True)
    i = 0
    for r in range(rows):
        for c in range(cols):
            cell = a[r * H // rows:(r + 1) * H // rows, c * W // cols:(c + 1) * W // cols]
            cut_array(cell, holes=names[i] not in os.environ.get('NOHOLES', '').split(',')).save(f'art/{names[i]}.png')
            print('cut', names[i])
            i += 1


if __name__ == '__main__':
    main()
