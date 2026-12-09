"""小物シート（assets/raw/acc_sheet.jpg）から、マント・しっぽを丸ごと切り出して背中の小物（Av/cape_*）にする。
体の絵の後ろに置くので、体からはみ出た所だけでなく全体を描く（前は体の外だけ残す方式で、切れはしに見えていた）。
使い方: python3 -I tools/make_backs.py 出力フォルダ
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage
out = sys.argv[1]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open('assets/raw/acc_sheet.jpg').convert('RGB')).astype(int)
R, G, B = im[..., 0], im[..., 1], im[..., 2]
mag = (G < .55 * np.minimum(R, B)) & (np.minimum(R, B) > 60)
fg = ndimage.binary_opening(~mag, iterations=1)
HCX = 61
# 名前: (シートの範囲 y0,y1,x0,x1, 幅（px）, 置く中心x, てっぺんy, 左右反転)
ITEMS = {
    'cloak': ((240, 440, 67, 288), 56, HCX, 69, False),
    'hero': ((694, 840, 665, 829), 54, HCX, 73, False),
    'fox': ((330, 433, 856, 994), 28, HCX - 18, 96, True),
}
for name, ((y0, y1, x0, x1), W, cx, top, flip) in ITEMS.items():
    lab, n = ndimage.label(fg[y0:y1, x0:x1])
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    k_ = int(np.argmax(sizes)) + 1
    sl = ndimage.find_objects(lab)[k_ - 1]
    m = ndimage.binary_fill_holes(lab[sl] == k_)
    src = im[y0:y1, x0:x1][sl]
    s = W / m.shape[1]
    k = 1 / s
    w, h = int(round(m.shape[1] * s)), int(round(m.shape[0] * s))
    canvas = np.zeros((128, 128, 4), np.uint8)
    ox = int(round(cx - w / 2))
    for y in range(h):
        for x in range(w):
            ya, yb, xa, xb = int(y * k), int((y + 1) * k), int(x * k), int((x + 1) * k)
            mm = m[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < .5:
                continue
            blk = src[ya:yb, xa:xb][mm]
            q = (blk // 24) * 24 + 12
            keys, cnt = np.unique(q, axis=0, return_counts=True)
            mode = keys[cnt.argmax()]
            xx = (w - 1 - x) if flip else x
            cy_, cx_ = top + y, ox + xx
            if 0 <= cy_ < 128 and 0 <= cx_ < 128:
                canvas[cy_, cx_, :3] = blk[np.abs(q - mode).sum(1) == 0].mean(0)
                canvas[cy_, cx_, 3] = 255
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, w, h, 'at', ox, top)
