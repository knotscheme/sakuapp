"""きらめき瞳（face_f9）の瞳の色ちがい face_f9_0〜5.png を作る（試作の tintEyes と同じ色の付け方）。
使い方: python3 -I tools/f9_eyes.py → tools/face_skins.py → rbx_pack.py → rbx_upload.py Av → rbx_pack.py
"""
import numpy as np
from PIL import Image
EYEC = ["#3a7ae8", "#3fae5a", "#a8642a", "#e04a7a", "#9a5ae8", "#e8b020"]
h2a = lambda h: [int(h[i:i + 2], 16) for i in (1, 3, 5)]
def dk(c, k):
    r, g, b = c; return [r * k + (1 - k) * 30, g * k * .94, b * k + (1 - k) * 40]
def lt(c, k):
    r, g, b = c; return [r + (255 - r) * k, g + (255 - g) * k, b + (236 - b) * k]
src = 'rbx/assets/av/face_f9.png'
a = np.array(Image.open(src).convert('RGBA')).astype(float)
al = a[..., 3]
ys, xs = np.nonzero(al)
top = ys.min()
mid = (xs.min() + xs.max()) // 2
mask = np.zeros(al.shape, bool)
for y in range(top + 5, top + 10):          # 黒いまつ毛の下〜瞳の下まで
    for lo_x, hi_x in ((xs.min(), mid), (mid, xs.max() + 1)):
        row = np.nonzero(al[y, lo_x:hi_x])[0]
        if len(row) > 2:
            mask[y, lo_x + row[0] + 1: lo_x + row[-1]] = True
r, g, b = a[..., 0], a[..., 1], a[..., 2]
L = (r + g + b) / 3
mx, mn = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
white = (mn > 200) & (mx - mn < 30)
mask &= ~white & (L > 26) & (al > 0)
for i, h in enumerate(EYEC):
    c = h2a(h); lo, hi = np.array(dk(c, .45)), np.array(lt(c, .55))
    t = np.clip((L - 26) / 180, 0, 1)[..., None]
    col = lo + (hi - lo) * t
    o = a.copy()
    o[..., :3] = np.where(mask[..., None], np.clip(col, 0, 255), a[..., :3])
    Image.fromarray(o.astype('uint8')).save(f'rbx/assets/av/face_f9_{i}.png')
print('ok', mask.sum())
