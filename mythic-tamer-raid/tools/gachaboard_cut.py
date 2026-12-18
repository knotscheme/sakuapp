"""ガチャの看板（assets/raw/gachaboard.jpg：マゼンタ背景・画面は水色 #00FFFF）を切りぬく。
出力 assets/pixel/misc/gachaboard.png と、画面の位置（絵の中の x, y, w, h）を表示する。"""
from PIL import Image
import numpy as np
W = 150  # 出力の横幅
im = np.array(Image.open('assets/raw/gachaboard.jpg').convert('RGB')).astype(int)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
mag = (r > 140) & (b > 110) & (g < 110) & (abs(r - b) < 90)  # マゼンタとそのにじみ
cy = (g > 150) & (b > 150) & (r < 150)  # 水色とそのにじみ
# 画面：水色のいちばん大きい四角（行・列ごとに水色が多いところ）
rows = np.where(cy.sum(1) > cy.sum(1).max() * 0.6)[0]
cols = np.where(cy.sum(0) > cy.sum(0).max() * 0.6)[0]
sy0, sy1, sx0, sx1 = rows.min(), rows.max() + 1, cols.min(), cols.max() + 1
a = np.where(mag | cy, 0, 255).astype(np.uint8)
# 画面の四角の中は全部すかす（リボンが上にかかっているところは残す）
# 画面の中は、上にかかるリボン（赤）のまわりだけ残して全部すかす（キラキラの点・にじみを消す）
pad = 6
red = (r > 130) & (g < 90) & (b < 90)
red[:sy0] = False
red[sy1:] = False
ys, xs = np.where(red[sy0:sy1, sx0:sx1])
keep = np.zeros_like(a, bool)
if len(ys):
    keep[sy0 + max(0, ys.min() - pad):sy0 + ys.max() + pad, sx0 + max(0, xs.min() - pad):sx0 + xs.max() + pad] = True
inner = np.zeros_like(a, bool)
inner[max(0, sy0 - 2):sy1 + 3, max(0, sx0 - 2):sx1 + 3] = True
a[inner & ~keep] = 0
a[keep & cy] = 0
rgba = np.dstack([im.astype(np.uint8), a])
out = Image.fromarray(rgba, 'RGBA')
bb = out.getbbox()
out = out.crop(bb)
k = W / out.width
H = round(out.height * k)
out = out.resize((W, H), Image.NEAREST)
# 縮めたあと、半透明は 0/255 に
arr = np.array(out)
arr[..., 3] = np.where(arr[..., 3] > 127, 255, 0)
out = Image.fromarray(arr, 'RGBA')
out.save('assets/pixel/misc/gachaboard.png')
x, y = (sx0 - bb[0]) * k, (sy0 - bb[1]) * k
print('size', out.size, 'screen', round(x), round(y), round((sx1 - sx0) * k), round((sy1 - sy0) * k))
