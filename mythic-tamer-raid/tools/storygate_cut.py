"""ストーリーの門の絵を切り抜く：assets/raw/story/gate.jpg（マゼンタ背景）→ assets/pixel/misc/storygate.png（幅 260・不透明）
やり方は tools/raid_cut.py の門と同じ（マゼンタを差し引いて、半分より濃い所だけ残す）。
使い方: python3 -I tools/storygate_cut.py
"""
import numpy as np
from PIL import Image

W = 260
a = np.asarray(Image.open('assets/raw/story/gate.jpg').convert('RGB')).astype(np.float32)
h, w, _ = a.shape
M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
al = np.clip((170 - m) / 120, 0, 1)
fg = np.zeros_like(a)
for c in range(3):
    fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
im = Image.fromarray(np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8), 'RGBA')
px = np.asarray(im).copy()
px[..., 3] = np.where(px[..., 3] > 110, 255, 0)
px[px[..., 3] == 0] = 0
im = Image.fromarray(px, 'RGBA')
im = im.crop(im.getbbox())
im = im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)
px = np.asarray(im).copy()
px[..., 3] = np.where(px[..., 3] > 128, 255, 0)
r, g, b = (px[..., i].astype(int) for i in range(3))
# ランタンのまわりの光（マゼンタとまざった明るいピンク）は消す。暗い紫のふち線はそのまま
glow = (px[..., 3] > 0) & (np.minimum(r, b) > 110) & (np.minimum(r, b) - g > 8)
px[glow] = 0
r, g, b = (px[..., i].astype(int) for i in range(3))
pink = (px[..., 3] > 0) & (r > g + 50) & (b > g + 50)  # 残った濃いピンクは、あたたかい光の色に
px[pink, 0], px[pink, 1], px[pink, 2] = 255, 200, 120
r, g, b = (px[..., i].astype(int) for i in range(3))
xs = np.arange(px.shape[1])[None, :]
side = (xs < 40) | (xs > px.shape[1] - 40)  # ランタンのあたり：白っぽい光の残り（オレンジの灯りは残す）
px[side & (px[..., 3] > 0) & (np.minimum(np.minimum(r, g), b) > 170) & (b > g - 12)] = 0
from scipy.ndimage import label  # 光を消したあとに残った、はなれた小さな点を消す
lab, n = label(px[..., 3] > 0)
sizes = np.bincount(lab.ravel())
px[(lab > 0) & (sizes[lab] < 40)] = 0
im = Image.fromarray(px, 'RGBA')
im.save('assets/pixel/misc/storygate.png')
print('storygate', im.size)
