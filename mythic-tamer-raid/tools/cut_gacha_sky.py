"""ガチャの空の演出の絵を切り出す（2026-12-10）。
assets/raw/gacha_{day,night,sunset}.jpg → assets/class/gacha_{day,night,sunset}_bg.png（GachaBg/day・night・sunset）
assets/raw/gacha_stars.jpg（黒背景・流れ星3つ）→ rbx/assets/fx/gsky_star{1,2,3}.png（黒を透明に）
assets/raw/gacha_birds.jpg（マゼンタ・3行×3コマ：白い鳥・すずめ・青い鳥）→ rbx/assets/fx/gsky_{white,sparrow,blue}{1,2,3}.png
assets/raw/gacha_phoenix.jpg（マゼンタ・3コマ）→ rbx/assets/fx/gsky_phoenix{1,2,3}.png
使い方: python3 -I tools/cut_gacha_sky.py
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, 'tools')
from cut_gacha_fx_lib import runs_of, glow  # noqa: E402


def fgmask(im):
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    bg = (r > 170) & (b > 170) & (g < 120)
    lab, _ = ndimage.label(bg)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    return ~np.isin(lab, list(edge))


def cut(im, fg, y0, y1, x0, x1, k, out):
    sub = fg[y0:y1, x0:x1]
    ys, xs = np.where(sub)
    ya, yb, xa, xb = y0 + ys.min(), y0 + ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1
    c = im[ya:yb, xa:xb]
    bg = ~fg[ya:yb, xa:xb]
    a = np.where(bg, 0, 255).astype(float)
    near = bg.copy()
    for _ in range(2):
        near = near | np.roll(near, 1, 0) | np.roll(near, -1, 0) | np.roll(near, 1, 1) | np.roll(near, -1, 1)
    mg = np.clip((np.minimum(c[..., 0], c[..., 2]) - c[..., 1] - 60) / 80, 0, 1) * near
    a = a * (1 - mg)
    o = Image.fromarray(np.dstack([c, a]).astype(np.uint8), 'RGBA')
    o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
    o.save(out)
    print(out, o.size)


def grid(path, rows, cols, size, out, gap=30):
    im = np.array(Image.open(path).convert('RGB')).astype(float)
    fg = fgmask(im)
    rr = runs_of(fg.sum(axis=1) > 0, 20, 20)
    assert len(rr) == len(rows), (path, len(rr))
    for (y0, y1), rn in zip(rr, rows):
        cc = runs_of(fg[y0:y1].sum(axis=0) > 0, gap, 20)
        assert len(cc) == cols, (path, rn, len(cc))
        # 同じ行のコマは同じ倍率（はばたきで大きさが変わらないように）
        k = size / max(x1 - x0 for x0, x1 in cc)
        for i, (x0, x1) in enumerate(cc, 1):
            cut(im, fg, y0, y1, x0, x1, k, out % (rn, i))


for n in ('day', 'night', 'sunset'):
    Image.open(f'assets/raw/gacha_{n}.jpg').convert('RGBA').resize((1024, 576), Image.LANCZOS).save(f'assets/class/gacha_{n}_bg.png')
    print(n, 'bg ok')
grid('assets/raw/gacha_birds.jpg', ['white', 'sparrow', 'blue'], 3, 96, 'rbx/assets/fx/gsky_%s%d.png')
# 鳳凰：コマどうしが横で重なるので、つながった大きな塊3つで分ける（小さな火の粉は捨てる）
im = np.array(Image.open('assets/raw/gacha_phoenix.jpg').convert('RGB')).astype(float)
fg = fgmask(im)
lab, n = ndimage.label(fg)
sizes = ndimage.sum(fg, lab, range(1, n + 1))
objs = ndimage.find_objects(lab)
big = sorted((int(i) + 1 for i in np.argsort(sizes)[-3:]), key=lambda i: objs[i - 1][1].start)
boxes = [objs[i - 1] for i in big]
k = 256 / max(b[1].stop - b[1].start for b in boxes)
for j, (i, b) in enumerate(zip(big, boxes), 1):
    cut(im, lab == i, b[0].start, b[0].stop, b[1].start, b[1].stop, k, f'rbx/assets/fx/gsky_phoenix{j}.png')
im = np.array(Image.open('assets/raw/gacha_stars.jpg').convert('RGB')).astype(float)
parts = runs_of(im.max(axis=2).max(axis=0) > 60, 40, 20)
assert len(parts) == 3, len(parts)
for i, (s, e) in enumerate(parts, 1):
    s, e = max(0, s - 16), min(im.shape[1], e + 16)
    col = im[:, s:e]
    ys = np.where(col.max(axis=2).max(axis=1) > 30)[0]
    c = col[max(0, ys.min() - 8):ys.max() + 9]
    o = Image.fromarray(glow(c), 'RGBA')
    k = 300 / max(o.size)
    o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
    o.save(f'rbx/assets/fx/gsky_star{i}.png')
    print('star', i, o.size)
