"""歩きのこま（Av/body_*_p1/p2/n1/n2）の、腕・脚のつなぎ目にできるすき間（幅1〜3px）をうめる。
腕・脚は四角で切って回すので、つなぎ目が開いて背景が線のように見える（手足が切れて見える）。
左右（または上下）の両側が描かれている透明のすき間で、立ちのこま（body_*.png）ではそこが描かれている所だけうめる
（脚のあいだなど、もとからあいている所はそのまま）。色は明るいほうのとなりから（太い黒線にしない）。
使い方: python3 -I tools/fill_walk_gaps.py [フォルダ（既定 rbx/assets/av）] [立ちのこまのフォルダ（既定 同じ）]
"""
import sys, glob, re, os
import numpy as np
from PIL import Image

d = sys.argv[1] if len(sys.argv) > 1 else 'rbx/assets/av'
idir = sys.argv[2] if len(sys.argv) > 2 else d
MAXW = 3
n = 0
for f in sorted(glob.glob(f'{d}/body_*.png')):
    m_ = re.search(r'^(.*)_[pn][12]\.png$', os.path.basename(f))
    if not m_:
        continue
    ip = f'{idir}/{m_.group(1)}.png'
    if not os.path.exists(ip):
        continue
    idle = np.array(Image.open(ip).convert('RGBA'))[..., 3] > 0
    im = np.array(Image.open(f).convert('RGBA'))
    a = im[..., 3] > 0
    L = im[..., :3].astype(int).sum(-1)
    H, W = a.shape
    out = im.copy()
    done = np.zeros_like(a)
    for horiz in (True, False):
        A = a if horiz else a.T
        I = idle if horiz else idle.T
        Lm = L if horiz else L.T
        for y in range(A.shape[0]):
            row = A[y]
            x = 1
            while x < A.shape[1] - 1:
                if not row[x] and row[x - 1]:
                    e = x
                    while e < A.shape[1] and not row[e]:
                        e += 1
                    w = e - x
                    if e < A.shape[1] and w <= MAXW and I[y, x:e].all():
                        for xx in range(x, e):
                            sx = x - 1 if (Lm[y, x - 1] >= Lm[y, e]) else e
                            py, px = (y, xx) if horiz else (xx, y)
                            sy, sx2 = (y, sx) if horiz else (sx, y)
                            if not done[py, px]:
                                out[py, px] = im[sy, sx2]
                                done[py, px] = True
                    x = e
                else:
                    x += 1
    if done.any():
        Image.fromarray(out).save(f)
        n += 1
print('fixed', n)
