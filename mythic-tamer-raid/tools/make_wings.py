"""小物シート（assets/raw/acc_sheet.jpg、マゼンタ背景）から、羽を左右まるごと切り出して背中の小物（Av/cape_*）にする。
羽の根元は体の中心の後ろに隠れるように置く（体の外に出る先だけ切り出す方式だと、幅の広い服で隠れて切れて見えた）。
使い方: python3 -I tools/make_wings.py 出力フォルダ
大きな頭の後ろに羽の上半分が隠れて「切れて」見えたので、大きめ（.46/.44）にして頭の横まで上げる（てっぺん y=50）。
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
HCX = 61  # 128キャンバスでの体の中心
# 名前: (シートの範囲 y0,y1,x0,x1, 縮小率, 羽のてっぺんの高さ)
WINGS = {
    'angel': ((235, 320, 360, 570), float(os.environ.get('SA', .46)), int(os.environ.get('TA', 50))),
    'bat': ((235, 320, 620, 860), float(os.environ.get('SB', .44)), int(os.environ.get('TB', 50))),
}
for name, ((y0, y1, x0, x1), s, top) in WINGS.items():
    m = fg[y0:y1, x0:x1]
    ys, xs = np.where(m)
    y0, x0, y1, x1 = y0 + ys.min(), x0 + xs.min(), y0 + ys.max() + 1, x0 + xs.max() + 1
    m = fg[y0:y1, x0:x1]
    src = im[y0:y1, x0:x1]
    k = 1 / s
    w, h = int(round((x1 - x0) * s)), int(round((y1 - y0) * s))
    canvas = np.zeros((128, 128, 4), np.uint8)
    ox, oy = int(round(HCX - w / 2)), top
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
            cy, cx = oy + y, ox + x
            if 0 <= cy < 128 and 0 <= cx < 128:
                canvas[cy, cx, :3] = blk[np.abs(q - mode).sum(1) == 0].mean(0)
                canvas[cy, cx, 3] = 255
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, 'size', w, h, 'at', ox, oy)
