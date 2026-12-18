"""たまごのシート（E-4）から、左の列（ひびのない たまご）4ランクを切り出して、ドット絵に戻すスクリプト。

使い方: python3 -I tools/make_eggs.py シート画像 出力png
- ひび（3段階）と、割れて殻が上下に分かれる絵はゲームのコードで描く（AIの絵はひびの線が列ごとにばらばらで、
  ゴールドと虹の「割れたあと」も描けていなかったため）。
- ぶち模様（灰色の4つの丸）は使わないので、まわりの殻の色で埋めて消す。
- 出力：横に6個（白・銀・金・赤・ピンク・虹）並べた 1枚の PNG（1個 W×H、すき間なし）。白は銀の絵、赤とピンクは金の絵の色を変えて作る（ブロンズは使わない）。
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

W, H = 56, 64
src, out = sys.argv[1], sys.argv[2]
im = np.array(Image.open(src).convert('RGB')).astype(int)
R_, G_, B_ = im[..., 0], im[..., 1], im[..., 2]
mag = (G_ < .55 * np.minimum(R_, B_)) & (np.minimum(R_, B_) > 110)
fg = ndimage.binary_opening(~mag, iterations=2)
# シートの帯（マゼンタの行）の中で、左の列のたまご4個を探す
rows = np.where(mag.mean(1) > .3)[0]
y0s, y1s = rows.min(), rows.max()
band = fg.copy(); band[:y0s] = False; band[y1s:] = False
lab, n = ndimage.label(band)
objs = [o for o in ndimage.find_objects(lab) if o[0].stop - o[0].start > 40 and o[1].stop - o[1].start > 40]
left = sorted([o for o in objs if o[1].start < im.shape[1] * .15], key=lambda o: o[0].start)
assert len(left) == 4, len(left)
tiles = []
for k, o in enumerate(left):
    e = im[o]; m = fg[o]
    h, w = m.shape
    px, py = w / W, h / H
    rgb = np.zeros((H, W, 3)); a = np.zeros((H, W), bool)
    for y in range(H):
        for x in range(W):
            ya, yb, xa, xb = int(y * py), int((y + 1) * py), int(x * px), int((x + 1) * px)
            mm = m[ya:yb, xa:xb]
            if mm.mean() < .5:
                continue
            blk = e[ya:yb, xa:xb]
            c = blk[1:-1, 1:-1].reshape(-1, 3) if min(blk.shape[:2]) > 2 else blk.reshape(-1, 3)
            rgb[y, x] = np.median(c, 0); a[y, x] = True
    a = ndimage.binary_fill_holes(a)
    inner = ndimage.binary_erosion(a)
    edge = a & ~inner
    # 色を段階に（ドット絵らしく）：中の画素を6色にまとめる
    pts = rgb[inner]
    from scipy.cluster.vq import kmeans2
    np.random.seed(1)
    cent, lbl = kmeans2(pts, 12 if k == 3 else 10, minit='++', seed=1)
    q = rgb.copy(); q[inner] = cent[lbl]
    # ぶち模様（虹以外）：4つの決まった位置にある丸。位置のまわり17×17で「灰色っぽさ」が強い画素の重心を中心にして、
    # 半径6の丸を印の色にする（元の灰色の丸は、この丸でおおう）
    spot = np.zeros_like(a)
    if k < 3:
        r, g, b = q[..., 0], q[..., 1], q[..., 2]
        gray = (r - b) if k == 1 else -(q.max(2) - q.min(2))
        yy, xx = np.mgrid[0:H, 0:W]
        for fx, fy in [(.3, .27), (.68, .27), (.3, .76), (.68, .76)]:
            cx, cy = int(fx * W), int(fy * H)
            win = (abs(xx - cx) <= 8) & (abs(yy - cy) <= 8) & inner
            th = np.percentile(gray[win], 65)
            sel = win & (gray >= th)
            my, mx_ = yy[sel].mean(), xx[sel].mean()
            spot |= inner & ((xx + .5 - mx_ - .5) ** 2 + (yy + .5 - my - .5) ** 2 <= 8.5 ** 2)
    if k == 3:  # 虹：シートの絵は淡すぎるので、色を少し濃く
        mx = q.max(2, keepdims=True)
        q[inner] = np.clip(mx[inner] - (mx[inner] - q[inner]) * 1.6, 0, 255)
    tile = np.zeros((H, W, 4), np.uint8)
    tile[a, :3] = np.clip(q[a], 0, 255); tile[a, 3] = 255
    tile[edge, :3] = (26, 16, 32)
    # ぶち模様は使わない（2026-12-03）：ぶちの画素を、まわりの殻の色で外側から順に埋め、その たまごの色のどれかにそろえる
    spot &= ndimage.binary_erosion(inner, iterations=3)  # 縁の近くは消さない（縁の暗い色で埋まらないように）
    if spot.any():
        rgbf = tile[..., :3].astype(float); todo = spot.copy(); ok = inner & ~spot
        while todo.any():
            ring = todo & ndimage.binary_dilation(ok, structure=np.ones((3, 3), bool))
            for y, x in zip(*np.where(ring)):
                ys, xs = slice(max(0, y - 1), y + 2), slice(max(0, x - 1), x + 2)
                rgbf[y, x] = rgbf[ys, xs][ok[ys, xs]].mean(0)
            ok |= ring; todo &= ~ring
        pal = np.unique(tile[inner & ~spot, :3].reshape(-1, 3), axis=0).astype(float)
        for y, x in zip(*np.where(spot)):
            tile[y, x, :3] = pal[np.abs(pal - rgbf[y, x]).sum(1).argmin()]
    tiles.append(tile)
    print(k, 'spots', int(spot.sum()))


# 6ランク（白・銀・金・赤・ピンク・虹）：シートにない白・赤・ピンクは、銀と金の絵の色を変えて作る
import colorsys
def recolor(tile, f):
    t = tile.copy()
    for y in range(H):
        for x in range(W):
            r, g, b, a = t[y, x]
            if not a or (r, g, b) == (26, 16, 32) or (r == 0 and g == 255):
                continue
            h, sat, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h, sat, v = f(h, sat, v)
            t[y, x, :3] = [round(c * 255) for c in colorsys.hsv_to_rgb(h % 1, min(1, max(0, sat)), min(1, max(0, v)))]
    return t
white = recolor(tiles[1], lambda h, s_, v: (.11, s_ * .25, .66 + .34 * v))
red = recolor(tiles[2], lambda h, s_, v: (h - .13, s_ * 1.08 + .05, v * .93))
pink = recolor(tiles[2], lambda h, s_, v: (h - .21, s_ * .62, min(1, v * 1.02 + .06)))
sheet = np.concatenate([white, tiles[1], tiles[2], red, pink, tiles[3]], axis=1)
Image.fromarray(sheet).save(out)
