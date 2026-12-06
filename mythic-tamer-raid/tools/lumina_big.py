"""ルミナの大きい絵（ストーリーの出撃カード・会話の立ち絵用）：assets/raw/lumina.jpg（マゼンタ背景）→ rbx/assets/icon/lumina_big.png
高さ 180px のドット絵にする（色を減らして、輪郭のにじみを消す）。"""
import numpy as np
from PIL import Image
from scipy import ndimage

im = np.array(Image.open('assets/raw/lumina.jpg').convert('RGB')).astype(int)
R, G, B = im[..., 0], im[..., 1], im[..., 2]
# マゼンタ（とそのにじみ）を背景に
bg = (G < 0.55 * np.minimum(R, B)) & (np.abs(R - B) < 0.35 * np.maximum(R, B)) & (np.maximum(R, B) > 120)
fg = ~bg
lab, n = ndimage.label(fg)
sizes = ndimage.sum(fg, lab, range(1, n + 1))
keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 400])
keep = ndimage.binary_fill_holes(keep) & fg | keep
ys, xs = np.where(keep)
y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
rgba = np.dstack([im, np.where(keep, 255, 0)]).astype(np.uint8)[y0:y1, x0:x1]
H = 180
W = round((x1 - x0) * H / (y1 - y0))
small = Image.fromarray(rgba, 'RGBA').resize((W, H), Image.BOX)
a = np.array(small)
a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
rgb = Image.fromarray(a[..., :3]).quantize(48, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
out = np.dstack([np.array(rgb), a[..., 3]])
# 外側に1pxの濃い輪郭
m = out[..., 3] > 0
edge = ndimage.binary_dilation(m) & ~m
out[edge] = (40, 30, 50, 255)
Image.fromarray(out.astype(np.uint8), 'RGBA').save('rbx/assets/icon/lumina_big.png')
print('saved', W, H)
