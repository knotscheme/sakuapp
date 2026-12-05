"""レイド限定キャラ（6人）を切り抜く：assets/raw/raid/chars.jpg（マゼンタ背景）→ assets/pixel/mon/rd_<ボス>.png（96×96）
使い方: python3 -I tools/raid_chars.py
"""
import numpy as np
from PIL import Image

KS = ['sun', 'moon', 'lava', 'sea', 'tree', 'gold']
a = np.asarray(Image.open('assets/raw/raid/chars.jpg').convert('RGB')).astype(np.float32)
m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
# 光のもや（マゼンタと混ざった色）は落とす。ドット絵なので、ふちはくっきり
al = np.where(m < 70, 255, 0).astype(np.uint8)
im = Image.fromarray(np.dstack([a.astype(np.uint8), al]), 'RGBA')
col = (al > 0).sum(axis=0) > 6
runs, x = [], 0
while x < len(col):
    if col[x]:
        s = x
        while x < len(col) and (col[x] or col[x:x + 12].any()):
            x += 1
        if x - s > 120:
            runs.append((s, x))
    x += 1
if len(runs) == 5:  # 太陽の光の輪がとなりにくっつくので、いちばん中身の少ない列で分ける
    x0, x1 = runs[0]
    cnt = (al > 0).sum(axis=0)
    mid = x0 + 300 + int(np.argmin(cnt[x0 + 300:x0 + 500]))
    runs[0:1] = [(x0, mid), (mid, x1)]
assert len(runs) == 6, runs
S = 96
for k, (x0, x1) in zip(KS, runs):
    c = im.crop((x0, 0, x1, im.height))
    px = np.asarray(c).copy()
    # 小さなかけら（火の粉・泡・ホタルなど）は、本体から離れていれば落とす
    from scipy import ndimage
    lab, n = ndimage.label(px[..., 3] > 0)
    if n:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s >= 400])
        px[~keep] = 0
    c = Image.fromarray(px, 'RGBA')
    c = c.crop(c.getbbox())
    r = S / max(c.size)
    c = c.resize((max(1, round(c.width * r)), max(1, round(c.height * r))), Image.LANCZOS)
    p = np.asarray(c).copy()
    p[..., 3] = np.where(p[..., 3] > 128, 255, 0)
    p[p[..., 3] == 0] = 0
    out = Image.new('RGBA', (S, S))
    c = Image.fromarray(p, 'RGBA')
    out.paste(c, ((S - c.width) // 2, S - c.height))
    out.save(f'assets/pixel/mon/rd_{k}.png')
print('ok', runs)
