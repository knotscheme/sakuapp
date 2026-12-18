"""マゼンタ背景に肌色のタイル（2列×5段）が並んだ顔パーツシートから、顔レイヤー（128px・素体の頭の目の位置）を作る。
使い方: python3 -I tools/pixelize_faces2.py 出力フォルダ 番号 シート:タイル番号(1〜10) ...
例: python3 -I tools/pixelize_faces2.py assets/pixel/final 11 assets/raw/face_sheet2.jpg:1 assets/raw/face_sheet3.jpg:3
- 縮小率はシートごとに、タイルの両目の間隔の中央値を素体の目の間隔（17.9px）に合わせる
- 右向きにそろえるため左右反転。素体の頭の外にはみ出す部分（眼帯のひもなど）は切る
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

out, start = sys.argv[1], int(sys.argv[2])
picks = [a.rsplit(':', 1) for a in sys.argv[3:]]
EYE_MID = (63.8, 62.6)  # 既存の顔（f1）の両目の塊の中心
EYE_UP = 0  # 目の中心をキャンバスの EYE_MID に置く（下で調整）
head = np.array(Image.open('rbx/assets/av/head_0.png'))[..., 3] > 0
headIn = ndimage.binary_erosion(head, iterations=2)


def tiles(path):
    im = np.array(Image.open(path).convert('RGB')).astype(int)
    R, G, B = im[..., 0], im[..., 1], im[..., 2]
    mag = (G < .5 * np.minimum(R, B)) & (np.minimum(R, B) > 60)
    lab, n = ndimage.label(ndimage.binary_opening(~mag, iterations=3))
    T = []
    for s in ndimage.find_objects(lab):
        h, w = s[0].stop - s[0].start, s[1].stop - s[1].start
        if h > 60 and w > 100:
            T.append((s[0].start + 4, s[0].stop - 4, s[1].start + 4, s[1].stop - 4))
    T.sort(key=lambda t: (round(t[0] / 50), t[2]))
    return im, T


def analyze(im, t):
    y0, y1, x0, x1 = t
    rgb = im[y0:y1, x0:x1]
    SKIN = np.median(rgb.reshape(-1, 3), 0)
    d = np.abs(rgb - SKIN).sum(2)
    L = rgb.sum(2)
    dark = (d > float(__import__("os").environ.get("DK", "40"))) & (L < 735)
    region = ndimage.binary_fill_holes(ndimage.binary_closing(dark, iterations=2))
    blush = (d > 22) & ((rgb[..., 0] - rgb[..., 2]) > 70) & (L < 720)
    feat = region | blush
    h, w = feat.shape
    # 目の中心：左右それぞれ、上65%の中でいちばん大きな塊（眉は細いので選ばれない）の重心
    up = region.copy()
    up[int(h * .65):] = False
    cs = []
    for half in (slice(0, w // 2), slice(w // 2, w)):
        u = np.zeros_like(up)
        u[:, half] = up[:, half]
        lab, n = ndimage.label(u)
        sz = ndimage.sum(u, lab, range(1, n + 1))
        yy, xx = np.where(lab == np.argmax(sz) + 1)
        cs.append((xx.mean(), yy.mean()))
    (lx, ly), (rx, ry) = cs
    return rgb, feat, (lx + rx) / 2, (ly + ry) / 2 - EYE_UP, rx - lx


sheets = {}
for path, _ in picks:
    if path not in sheets:
        im, T = tiles(path)
        A = [analyze(im, t) for t in T]
        sheets[path] = (A, np.median([a[4] for a in A]) / 16.3)  # f1 の両目の間隔
        print(path, len(T), 'tiles scale', round(sheets[path][1], 2))
n = start
for path, k in picks:
    A, sc = sheets[path]
    rgb, feat, ex, ey, _ = A[int(k) - 1]
    h, w = feat.shape
    canvas = np.zeros((128, 128, 4), np.uint8)
    for Y in range(128):
        for X in range(128):
            # 右向き（左右反転）：キャンバスの X → タイルの x
            sx = ex - (X - EYE_MID[0]) * sc
            sy = ey + (Y - EYE_MID[1]) * sc
            xa, xb, ya, yb = int(sx - sc / 2), int(sx + sc / 2), int(sy - sc / 2), int(sy + sc / 2)
            if xa < 0 or ya < 0 or xb > w or yb > h or not headIn[Y, X]:
                continue
            m = feat[ya:yb, xa:xb]
            if m.size == 0 or m.mean() < float(__import__("os").environ.get("TH", ".2")):
                continue
            c = rgb[ya:yb, xa:xb][m]
            darkest = c[c.sum(1).argsort()[: max(1, len(c) // 2)]] if m.mean() < .7 else c
            canvas[Y, X, :3] = darkest.mean(0)
            canvas[Y, X, 3] = 255
    Image.fromarray(canvas).save(f'{out}/face_{n:02d}.png')
    print('face', n, path.split('/')[-1], k)
    n += 1
