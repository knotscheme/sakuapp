"""レイド限定キャラ（6人）を切り抜く：assets/raw/raid/chars.jpg（マゼンタ背景）→ assets/pixel/mon/rd_<ボス>.png（96×96）
使い方: python3 -I tools/raid_chars.py
"""
import numpy as np
from PIL import Image

KS = ['sun', 'moon', 'lava', 'sea', 'tree', 'gold']
a = np.asarray(Image.open('assets/raw/raid/chars.jpg').convert('RGB')).astype(np.float32)
m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
# 背景：マゼンタっぽい色のうち、画像のふちからつながっている所だけ（目や宝石などのピンクは中にあるので残る）
# 光のもや（マゼンタと混ざった色）も、ふちからつながっていれば背景あつかい
from scipy import ndimage
bgc = (m > 45) & (np.maximum(a[..., 0], a[..., 2]) > 170)  # 暗い紫（ノクスの羽など）は背景にしない
lab, _ = ndimage.label(bgc)
edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
bg = np.isin(lab, edge[edge > 0])
# 体の中にとじこめられた大きなマゼンタ（光の輪の内側・羽のすきま等）も背景。目や宝石くらいの小さいピンクは残す
sz = ndimage.sum(np.ones_like(lab), lab, range(1, lab.max() + 1))
big = [i + 1 for i, n in enumerate(sz) if n > 900]
bg |= np.isin(lab, big)
# 体の中にとじこめられたマゼンタ（腕と体のすきま等）：かなり濃いマゼンタだけ背景にする
bg |= (m > 150) & ndimage.binary_opening(m > 150, iterations=2)
# 体の中にとじこめられた光のピンク（腕と体のすきま・光の輪の内側など。サーモンピンク）も背景。
# ファフィの目（赤紫）やマリンの羽（うす紫）は色がちがうので残る
cand = (m > 30) & ~bg
lab2, n2 = ndimage.label(cand)
if n2:
    idx = range(1, n2 + 1)
    mr = ndimage.mean(a[..., 0], lab2, idx)
    mg = ndimage.mean(a[..., 1], lab2, idx)
    mb = ndimage.mean(a[..., 2], lab2, idx)
    glow = [i + 1 for i in range(n2) if mr[i] > 220 and mb[i] > 150 and mg[i] < 165]
    bg |= np.isin(lab2, glow)
# ふちの光（白っぽいピンク・うすいピンク）を外側から少しずつはがす。キャラの輪郭線は暗いので残る
mx = np.maximum(a[..., 0], a[..., 2])
lum = a.mean(axis=2)
for _ in range(6):
    border = ~bg & ndimage.binary_dilation(bg)
    pale = ((m > 8) & (mx > 150)) | ((lum > 185) & (m > -25))
    peel = border & pale
    if not peel.any():
        break
    bg |= peel
al = np.where(bg, 0, 255).astype(np.uint8)
# ふち1〜2ドットに残るマゼンタのにじみをとる（R・B を G に寄せる）
ring = (al > 0) & ~ndimage.binary_erosion(al > 0, iterations=2)
spill = np.clip(m - 20, 0, None) * ring
a[..., 0] -= spill * 0.6
a[..., 2] -= spill * 0.6
a = np.clip(a, 0, 255)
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
# 大きさ：元の絵は同じ大きさで描かれているので、6人とも同じ倍率で縮める（光の輪・角などは上にはみ出してよい）
# 向き：全員左向き（FLIP＝元の絵が右向きのキャラ）
R = 84 / 420  # 竜姫アリシア（84）と同じくらいの背たけ
FLIP = {'sun', 'moon', 'lava', 'sea', 'gold'}
from scipy import ndimage
for k, (x0, x1) in zip(KS, runs):
    c = im.crop((x0, 0, x1, im.height))
    px = np.asarray(c).copy()
    # 小さなかけら（火の粉・泡・ホタルなど）は、本体から離れていれば落とす
    lab, n = ndimage.label(px[..., 3] > 0)
    if n:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        keep = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s >= 400])
        px[~keep] = 0
    c = Image.fromarray(px, 'RGBA')
    c = c.crop(c.getbbox())
    if k in FLIP:
        c = c.transpose(Image.FLIP_LEFT_RIGHT)
    # 透明な所に残っているマゼンタの色がふちににじまないよう、不透明度をかけた色で縮める
    c = c.convert('RGBa').resize((max(1, round(c.width * R)), max(1, round(c.height * R))), Image.LANCZOS).convert('RGBA')
    p = np.asarray(c).copy()
    p[..., 3] = np.where(p[..., 3] > 128, 255, 0)
    p[p[..., 3] == 0] = 0
    c = Image.fromarray(p, 'RGBA')
    W, H = max(84, c.width + 4), max(84, c.height)
    out = Image.new('RGBA', (W, H))
    out.paste(c, ((W - c.width) // 2, H - c.height))
    out.save(f'assets/pixel/mon/rd_{k}.png')
    print(k, 'src h', round(c.height / R), '->', out.size)
print('ok', runs)
