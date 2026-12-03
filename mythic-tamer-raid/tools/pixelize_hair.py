"""髪型シート（グレーの髪10種）を、96px素体の頭に重ねる髪レイヤーに変換するスクリプト。

使い方: python3 tools/pixelize_hair.py assets/raw/hair_sheet.jpg assets/pixel/
- 白背景（と顔の入る穴）を透明にし、髪の塊ごとに縮小する（グレーのまま＝ゲーム内で髪色に染める）
- 髪型ごとに、頭頂部の幅が素体の頭（耳込み49px）になる縮小率にする（髪が頭より小さく見えないように）
- 頭頂部の中心とてっぺんを素体の頭に合わせ、右向きにそろえるため左右反転
"""
import sys, json, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2].rstrip('/')
im = np.array(Image.open(src).convert('RGB')).astype(int)
L = im.sum(2)
fg = L < 735
lab, _ = ndimage.label(ndimage.binary_closing(fg, iterations=1))
SCALE = 4.64
O = (12, 28)  # 96px基準の座標を128キャンバスのどこに置くか
HEAD_CX, HEAD_TOP = 49 + O[0], 3 + O[1]  # 頭の中心xと髪のてっぺんのy（96px基準で 49, 3）
# 髪型ごと：(塊を拾う点 x,y, 頭の中心x, 頭頂y)  ※シート上の座標
# 髪型ごと：(塊を拾う点, 頭頂部（てっぺんの丸み）の中心x, てっぺんのy, こめかみでの頭頂部の幅)  ※シート上の座標
# 頭頂部の幅が素体の頭（耳を含めて x25〜73）＝49px になる縮小率にする
HAIR = {
    1: ((160, 150), 160, 40, 230), 2: ((480, 150), 478, 58, 215), 3: ((760, 150), 768, 59, 195), 4: ((969, 150), 968, 36, 185),
    5: ((1200, 150), 1205, 55, 182), 6: ((150, 600), 152, 490, 225), 7: ((435, 600), 435, 469, 240), 8: ((680, 600), 680, 478, 220),
    9: ((985, 470), 985, 428, 230), 10: ((1225, 600), 1230, 470, 210),
}
CAP_W = 49
# 素体の頭（96px）から、覆うべき頭頂部・見せるべき耳・目の範囲を取る
base = (np.array(Image.open(f'{out}/base_full.png'))[..., 3] > 0)[O[1]:O[1] + 96, O[0]:O[0] + 96]
skull = np.zeros_like(base); skull[6:27, 29:70] = base[6:27, 29:70]
ears = np.zeros_like(base)
for y in range(29, 40):
    for x in range(96):
        if base[y, x] and (x < 29 or x > 69):
            ears[y, x] = True
eyes = (np.array(Image.open(f'{out}/face_01.png'))[..., 3] > 0)[O[1]:O[1] + 96, O[0]:O[0] + 96].copy(); eyes[37:] = False  # 目（顔セット1の目の画素）
# 頭の上半分の外周（ここが髪からはみ出すと「髪が小さい」に見える）
edge = base & ~ndimage.binary_erosion(base, iterations=2); edge[29:] = False


def pad(a):
    z = np.zeros((128, 128), bool); z[O[1]:O[1] + 96, O[0]:O[0] + 96] = a; return z


skull, ears, eyes, edge = pad(skull), pad(ears), pad(eyes), pad(edge)


def render(m, x0, y0, h, w, scale):
    ph, pw = int(h / scale) + 1, int(w / scale) + 1
    patch = np.zeros((ph, pw, 4), np.uint8)
    for yy in range(ph):
        for xx in range(pw):
            ya, yb = int(y0 + yy * scale), int(y0 + (yy + 1) * scale)
            xa, xb = int(x0 + xx * scale), int(x0 + (xx + 1) * scale)
            mm = m[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < .45:
                continue
            v = np.minimum(L[ya:yb, xa:xb][mm] / 3, 245)
            g = np.percentile(v, 35) if mm.mean() < .8 else np.median(v)
            patch[yy, xx] = (g, g, g, 255)
    return patch[:, ::-1], ph, pw


def place(patch, ox, oy):
    ph, pw = patch.shape[:2]
    canvas = np.zeros((128, 128, 4), np.uint8)
    ys0, xs0 = max(0, oy), max(0, ox)
    ys1, xs1 = min(128, oy + ph), min(128, ox + pw)
    if ys1 > ys0 and xs1 > xs0:
        canvas[ys0:ys1, xs0:xs1] = patch[ys0 - oy:ys1 - oy, xs0 - ox:xs1 - ox]
    return canvas


report = {}
# エディタで調整した値（元の位置からの差）。あれば final/ に反映版を書き出す
ADJ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'adjust.json'))) if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'adjust.json')) else None
os.makedirs(f'{out}/final', exist_ok=True)
for n, ((px_, py_), cx, top, capw) in HAIR.items():
    # 拾う点に一番近い大きな塊
    ys, xs = np.where(lab > 0)
    k = lab[ys[((ys - py_) ** 2 + (xs - px_) ** 2).argmin()], xs[((ys - py_) ** 2 + (xs - px_) ** 2).argmin()]]
    m = lab == k
    # ハイライトの白が背景扱いで抜けた小さな穴は髪として埋める（顔の入る大きな開口部はそのまま）
    holes, nh = ndimage.label(ndimage.binary_fill_holes(m) & ~m)
    for hidx, hs in enumerate(ndimage.find_objects(holes)):
        hm = holes[hs] == hidx + 1
        if hm.sum() < 600:
            m[hs] |= hm
    sl = ndimage.find_objects(m.astype(int))[0]
    y0, x0 = sl[0].start, sl[1].start
    h, w = sl[0].stop - y0, sl[1].stop - x0
    scale = capw / CAP_W
    patch, ph, pw = render(m, x0, y0, h, w, scale)
    ox = round(HEAD_CX - (pw - 1 - (cx - x0) / scale))
    oy = round(HEAD_TOP - (top - y0) / scale)
    # 前髪が目にかかりすぎる髪型は、目が見えるところまで少し上げる（最大5px）
    for _ in range(4):
        if ((place(patch, ox, oy)[..., 3] > 0) & eyes).sum() <= 4:
            break
        oy -= 1
    canvas = place(patch, ox, oy)
    report[n] = {'scale': round(scale, 2), 'x': ox, 'y': oy}
    Image.fromarray(canvas).save(f'{out}/hair_{n:02d}.png')  # エディタ用（調整前）
    orig_canvas = canvas.copy()
    A, S_, D_ = (ADJ or {}).get('anchor', [0, 0]), 1, (0, 0)
    # 調整を反映：基準点 R（頭の中心・てっぺん）を エディタと同じ式 A+(R-A)*s+d で動かし、縮小率を s 分の1 にして描き直す
    a = next((o for o in (ADJ or {}).get('hair', []) if o['id'] == n), None)
    if a and (a['x'] or a['y'] or a['s'] != 1):
        A = ADJ['anchor']
        rx, ry = ox + (pw - 1 - (cx - x0) / scale), oy + (top - y0) / scale
        nx, ny = A[0] + (rx - A[0]) * a['s'] + a['x'], A[1] + (ry - A[1]) * a['s'] + a['y']
        sc2 = scale / a['s']
        patch, ph, pw = render(m, x0, y0, h, w, sc2)
        canvas = place(patch, round(nx - (pw - 1 - (cx - x0) / sc2)), round(ny - (top - y0) / sc2))
        report[n]['adjusted'] = a
        S_, D_ = a['s'], (a['x'], a['y'])
    # エディタでの描き込み：調整前の画像との差分の画素だけを、調整後の位置・大きさへ写して重ねる
    ep = (ADJ or {}).get('edits', {}).get(f'hair_{n:02d}')
    if ep:
        ed = np.array(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', ep)).convert('RGBA'))
        diff = (ed[..., 3] != orig_canvas[..., 3]) | ((ed[..., 3] > 0) & (np.abs(ed[..., :3].astype(int) - orig_canvas[..., :3]).sum(2) > 0))
        for y, x in zip(*np.where(diff)):
            x0_, x1_ = A[0] + (x - A[0]) * S_ + D_[0], A[0] + (x + 1 - A[0]) * S_ + D_[0]
            y0_, y1_ = A[1] + (y - A[1]) * S_ + D_[1], A[1] + (y + 1 - A[1]) * S_ + D_[1]
            for yy in range(int(np.floor(y0_ + .5)), max(int(np.floor(y0_ + .5)) + 1, int(np.floor(y1_ + .5)))):
                for xx in range(int(np.floor(x0_ + .5)), max(int(np.floor(x0_ + .5)) + 1, int(np.floor(x1_ + .5)))):
                    if 0 <= yy < 128 and 0 <= xx < 128:
                        canvas[yy, xx] = ed[y, x]
        report[n]['edits'] = int(diff.sum())
    Image.fromarray(canvas).save(f'{out}/final/hair_{n:02d}.png')
print(report)
