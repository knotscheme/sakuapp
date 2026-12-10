"""奥義ボタンの絵を切り出す。
assets/raw/ougi_btn.jpg（マゼンタ背景）→ rbx/assets/icon/btn_ougi.png（色つき）と btn_ougi_off.png（灰色：たまっている途中の下地）
assets/raw/ougi_ring.jpg（黒背景）→ rbx/assets/fx/ougi_ring.png（満タンのときに後ろで回る光の輪。黒は透明に）
使い方: python3 -I tools/cut_ougi_btn.py
"""
import numpy as np
from PIL import Image
SZ = 160
im = np.array(Image.open('assets/raw/ougi_btn.jpg').convert('RGB')).astype(float)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
mag = (r > 170) & (b > 170) & (g < 110)  # マゼンタの背景
a = np.where(mag, 0, 255).astype(float)
ys, xs = np.where(a > 0)
box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
rgba = np.dstack([im, a]).astype(np.uint8)
o = Image.fromarray(rgba, 'RGBA').crop(box)
# ふちに残るマゼンタのにじみを消す：丸の外を透明に（ボタンは円）
w, h = o.size
yy, xx = np.mgrid[0:h, 0:w]
rr = ((xx - w / 2 + 0.5) / (w / 2)) ** 2 + ((yy - h / 2 + 0.5) / (h / 2)) ** 2
arr = np.array(o)
arr[..., 3] = np.where(rr > 0.985, 0, arr[..., 3])
o = Image.fromarray(arr, 'RGBA').resize((SZ, SZ), Image.LANCZOS)
o.save('rbx/assets/icon/btn_ougi.png')
arr = np.array(o).astype(float)
gr = arr[..., :3].mean(axis=2, keepdims=True) * 0.55
off = np.dstack([np.repeat(gr, 3, axis=2), arr[..., 3:]]).astype(np.uint8)
Image.fromarray(off, 'RGBA').save('rbx/assets/icon/btn_ougi_off.png')
# 光の輪
im = np.array(Image.open('assets/raw/ougi_ring.jpg').convert('RGB')).astype(float)
a = im.max(axis=2)
rgb = np.where(a[..., None] > 0, im / np.maximum(a[..., None], 1) * 255, 0)
a = np.clip((a - 34) / (255 - 34), 0, 1) ** 1.2 * 255
# 外のふち（四角いはしの線・JPEG のゴミ）を消す：中心からの距離で外側をなめらかに透明に（回したときに線が見えないように）
H, W = a.shape
yy, xx = np.mgrid[0:H, 0:W]
rr = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2))
a = a * np.clip((0.97 - rr) / 0.12, 0, 1)
ring = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8), 'RGBA').resize((240, 240), Image.LANCZOS)
ring.save('rbx/assets/fx/ougi_ring.png')
print('ok')
