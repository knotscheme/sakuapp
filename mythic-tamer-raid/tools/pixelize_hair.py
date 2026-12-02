"""髪型シート（グレーの髪10種）を、96px素体の頭に重ねる髪レイヤーに変換するスクリプト。

使い方: python3 tools/pixelize_hair.py assets/raw/hair_sheet.jpg assets/pixel/
- 白背景（と顔の入る穴）を透明にし、髪の塊ごとに縮小する（グレーのまま＝ゲーム内で髪色に染める）
- 全髪型で同じ縮小率（ボブ06の幅が頭にちょうど合う 4.64 分の1）
- 頭頂（てっぺんの中央）を素体の頭頂に合わせ、右向きにそろえるため左右反転
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2].rstrip('/')
im = np.array(Image.open(src).convert('RGB')).astype(int)
L = im.sum(2)
fg = L < 735
lab, _ = ndimage.label(ndimage.binary_closing(fg, iterations=1))
SCALE = 4.64
HEAD_CX, HEAD_TOP = 49, 3  # 96キャンバス上の頭の中心xと、髪のてっぺんのy
# 髪型ごと：(塊を拾う点 x,y, 頭の中心x, 頭頂y)  ※シート上の座標
HAIR = {
    1: ((160, 150), 158, 40), 2: ((480, 150), 475, 58), 3: ((760, 150), 762, 59), 4: ((969, 150), 969, 36),
    5: ((1200, 150), 1205, 55), 6: ((150, 600), 150, 490), 7: ((435, 600), 433, 469), 8: ((680, 600), 680, 478),
    9: ((985, 470), 983, 428), 10: ((1225, 600), 1228, 470),
}
for n, ((px_, py_), cx, top) in HAIR.items():
    # 拾う点に一番近い大きな塊
    ys, xs = np.where(lab > 0)
    k = lab[ys[((ys - py_) ** 2 + (xs - px_) ** 2).argmin()], xs[((ys - py_) ** 2 + (xs - px_) ** 2).argmin()]]
    m = lab == k
    sl = ndimage.find_objects(m.astype(int))[0]
    y0, x0 = sl[0].start, sl[1].start
    h, w = sl[0].stop - y0, sl[1].stop - x0
    ph, pw = int(h / SCALE) + 1, int(w / SCALE) + 1
    patch = np.zeros((ph, pw, 4), np.uint8)
    for yy in range(ph):
        for xx in range(pw):
            ya, yb = int(y0 + yy * SCALE), int(y0 + (yy + 1) * SCALE)
            xa, xb = int(x0 + xx * SCALE), int(x0 + (xx + 1) * SCALE)
            mm = m[ya:yb, xa:xb] & fg[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < .45:
                continue
            v = L[ya:yb, xa:xb][mm] / 3
            g = np.percentile(v, 35) if mm.mean() < .8 else np.median(v)  # 縁は暗い側を採って線を残す
            patch[yy, xx] = (g, g, g, 255)
    patch = patch[:, ::-1]
    # 頭の中心・頭頂の位置（反転後）
    pcx = pw - 1 - (cx - x0) / SCALE
    ptop = (top - y0) / SCALE
    ox, oy = round(HEAD_CX - pcx), round(HEAD_TOP - ptop)
    canvas = np.zeros((96, 96, 4), np.uint8)
    for yy in range(ph):
        for xx in range(pw):
            Y, X = oy + yy, ox + xx
            if 0 <= Y < 96 and 0 <= X < 96 and patch[yy, xx, 3]:
                canvas[Y, X] = patch[yy, xx]
    Image.fromarray(canvas).save(f'{out}/hair_{n:02d}.png')
print('hairs', len(HAIR))
