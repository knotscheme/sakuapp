"""ボスの前の警告アニメの絵を切り抜く：assets/raw/warn/*.jpg（マゼンタ背景）→ assets/pixel/warn/*.png
band（帯）・mark（三角の！）・skull（ドクロ）・warning・danger（文字）
やり方は tools/storygate_cut.py と同じ（マゼンタを差し引いて、半分より濃い所だけ残す）。
mark はまわりの光を消すため、黒いふち線の内がわだけ残す。
使い方: python3 -I tools/warn_cut.py
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import ConvexHull
from scipy.ndimage import label

WIDTH = {'band': 1024, 'mark': 132, 'skull': 230, 'warning': 416, 'danger': 416}  # 画面に出す大きさ（Fx.warn）と同じ


def unmix(a):
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    return np.clip(fg, 0, 255), al


def cut(name):
    a = np.asarray(Image.open(f'assets/raw/warn/{name}.jpg').convert('RGB')).astype(np.float32)
    fg, al = unmix(a)
    keep = al > 0.45
    if name == 'mark':  # 黒いふち線（とその内がわ）だけ：黒い点をかこむ凸包の中
        ys, xs = np.nonzero(a.max(axis=2) < 90)
        pts = np.stack([xs, ys], 1)
        hull = pts[ConvexHull(pts).vertices]
        mk = Image.new('L', (a.shape[1], a.shape[0]), 0)
        ImageDraw.Draw(mk).polygon([tuple(p) for p in hull], fill=255)
        keep = (np.asarray(mk) > 0) & ~((a[..., 1] > 140) & (a[..., 2] < a[..., 1] - 30))  # ふちにかかった黄色い光は消す
        fg = a
    lab, n = label(keep)
    sizes = np.bincount(lab.ravel())
    keep &= sizes[lab] >= 60
    px = np.dstack([fg, keep * 255.0]).astype(np.uint8)
    px[~keep] = 0
    im = Image.fromarray(px, 'RGBA')
    im = im.crop(im.getbbox())
    W = WIDTH[name]
    im = im.resize((W, round(im.height * W / im.width)), Image.LANCZOS)
    p = np.asarray(im).copy()
    p[..., 3] = np.where(p[..., 3] > 128, 255, 0)
    p[p[..., 3] == 0] = 0
    im = Image.fromarray(p, 'RGBA')
    im.save(f'assets/pixel/warn/{name}.png')
    print(name, im.size)


for n in WIDTH:
    cut(n)
