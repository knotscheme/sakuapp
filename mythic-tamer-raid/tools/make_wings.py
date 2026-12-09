"""小物シート（assets/raw/acc_sheet.jpg、マゼンタ背景）から羽を切り出して背中の小物（Av/cape_*）にする。
シートの羽は2枚とも同じ向き（先が右上）の横から見た絵なので、大きいほう（右）を1枚だけ使い、
右側はそのまま・左側は左右反転して、根元が体の中心の後ろで重なるように置く。
大きな頭の後ろに上半分が隠れて切れて見えないよう、大きめにして頭の横まで上げる。
使い方: python3 -I tools/make_wings.py 出力フォルダ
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
# 名前: (シートの範囲 y0,y1,x0,x1, 縮小率, 羽のてっぺんの高さ, 根元の中心からのずれ, 左右のずらし)
WINGS = {
    # 羽エディタ（editor/wings.html）の設定 angel x-4 y+18 s.52 / bat x-2 y+19 s.52 を反映した値
    'angel': ((235, 320, 360, 570), float(os.environ.get('SA', .26)), int(os.environ.get('TA', 70)), int(os.environ.get('GA', 2)), -4),
    'bat': ((235, 320, 620, 860), float(os.environ.get('SB', .25)), int(os.environ.get('TB', 72)), int(os.environ.get('GB', 2)), -2),
}
for name, ((y0, y1, x0, x1), s, top, gap, dx) in WINGS.items():
    lab, n = ndimage.label(fg[y0:y1, x0:x1])
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    k_ = int(np.argmax(sizes)) + 1  # いちばん大きい羽（右の1枚）
    sl = ndimage.find_objects(lab)[k_ - 1]
    m = lab[sl] == k_
    src = im[y0:y1, x0:x1][sl]
    k = 1 / s
    w, h = int(round(m.shape[1] * s)), int(round(m.shape[0] * s))
    one = np.zeros((h, w, 4), np.uint8)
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
            one[y, x, :3] = blk[np.abs(q - mode).sum(1) == 0].mean(0)
            one[y, x, 3] = 255
    canvas = np.zeros((128, 128, 4), np.uint8)
    def put(img, ox):
        for y in range(h):
            for x in range(w):
                cy, cx = top + y, ox + x
                if img[y, x, 3] and 0 <= cy < 128 and 0 <= cx < 128:
                    canvas[cy, cx] = img[y, x]
    put(one[:, ::-1], HCX + dx - gap - w)  # 左（反転）
    put(one, HCX + dx + gap)  # 右
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, 'one wing', w, h, 'top', top)
