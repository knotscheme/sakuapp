"""モンスターシート（同じ種族の5体を横一列）を、64×64のドット絵に変換するスクリプト。

使い方: python3 tools/pixelize_monsters.py シート画像 出力フォルダ ID1 ID2 ID3 ID4 ID5
例:     python3 tools/pixelize_monsters.py assets/raw/mon_slime.jpg assets/pixel/mon slime_Fire slime_Water slime_Grass slime_Light slime_Dark
- 背景（白・マゼンタ・真緑のどれでも）を透明にする。輪郭線の内側の白（目のハイライト等）は残す
- 体から離れた飾り（きらめき等）は、いちばん近い個体に含める
- 5体を同じ縮小率にそろえる（いちばん大きい個体が高さ54pxに収まる）。中心 x=32、足元 y=60 に置く
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, out, ids = sys.argv[1], sys.argv[2].rstrip('/'), sys.argv[3:]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
corner = np.median(np.concatenate([im[:8, :8].reshape(-1, 3), im[:8, -8:].reshape(-1, 3), im[-8:, :8].reshape(-1, 3), im[-8:, -8:].reshape(-1, 3)]), 0)
bgdist = np.abs(im - corner).sum(2)
fg = bgdist > 45
lab, n = ndimage.label(ndimage.binary_closing(fg, iterations=1))
objs = ndimage.find_objects(lab)
sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
big = [i for i in range(n) if sizes[i] > 1500]
big.sort(key=lambda i: objs[i][1].start)
assert len(big) >= len(ids), f'found {len(big)} bodies'
big = sorted(sorted(big, key=lambda i: -sizes[i])[:len(ids)], key=lambda i: objs[i][1].start)
centers = [(objs[i][1].start + objs[i][1].stop) / 2 for i in big]
masks = [np.zeros((H, W), bool) for _ in ids]
for i in range(n):
    if sizes[i] < 30:
        continue
    cx = (objs[i][1].start + objs[i][1].stop) / 2
    k = int(np.argmin([abs(cx - c) for c in centers]))
    masks[k] |= lab == i + 1
masks = [ndimage.binary_fill_holes(m) for m in masks]
boxes = [ndimage.find_objects(m.astype(int))[0] for m in masks]
TARGET = 54
scale = max((b[0].stop - b[0].start) for b in boxes) / TARGET
scale = max(scale, max((b[1].stop - b[1].start) for b in boxes) / 60)
L = im.sum(2)
for k, (mid, m, b) in enumerate(zip(ids, masks, boxes)):
    y0, x0, h, w = b[0].start, b[1].start, b[0].stop - b[0].start, b[1].stop - b[1].start
    ph, pw = int(h / scale) + 1, int(w / scale) + 1
    patch = np.zeros((ph, pw, 4), np.uint8)
    for yy in range(ph):
        for xx in range(pw):
            ya, yb = int(y0 + yy * scale), int(y0 + (yy + 1) * scale)
            xa, xb = int(x0 + xx * scale), int(x0 + (xx + 1) * scale)
            mm = m[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < .45:
                continue
            c = im[ya:yb, xa:xb][mm]
            if mm.mean() < .8:  # 縁は暗い側を採って輪郭線を残す
                c = c[L[ya:yb, xa:xb][mm].argsort()[: max(1, len(c) // 3)]]
            patch[yy, xx, :3] = np.median(c, 0)
            patch[yy, xx, 3] = 255
    canvas = np.zeros((64, 64, 4), np.uint8)
    ox, oy = 32 - pw // 2, 60 - ph
    for yy in range(ph):
        for xx in range(pw):
            Y, X = oy + yy, ox + xx
            if 0 <= Y < 64 and 0 <= X < 64 and patch[yy, xx, 3]:
                canvas[Y, X] = patch[yy, xx]
    Image.fromarray(canvas).save(f'{out}/{mid}.png')
print('scale', round(scale, 2), 'saved', ids)
