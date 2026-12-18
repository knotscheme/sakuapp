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
    out = np.isin(lab, list(edge))
    # ひげ・手綱のすきまに閉じこめられた、ほぼ純粋なマゼンタも背景に
    pure = (r > 200) & (b > 200) & (g < 90) & (np.abs(r - b) < 50)
    return ~(out | pure)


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

# 2枚目（2026-12-10）：月と日食（黒）・虹（黒）・サンタのそり（マゼンタ2コマ）・神竜（マゼンタ3コマ）
grid('assets/raw/gacha_sleigh.jpg', ['sleigh'], 2, 300, 'rbx/assets/fx/gsky_%s%d.png')
grid('assets/raw/gacha_dragon.jpg', ['dragon'], 3, 300, 'rbx/assets/fx/gsky_%s%d.png')
im = np.array(Image.open('assets/raw/gacha_moon.jpg').convert('RGB')).astype(float)
parts = runs_of(im.max(axis=2).max(axis=0) > 25, 20, 40)
assert len(parts) == 2, len(parts)
for n, (s, e) in zip(['moon', 'eclipse'], parts):
    s, e = max(0, s - 10), min(im.shape[1], e + 10)
    col = im[:, s:e]
    ys = np.where(col.max(axis=2).max(axis=1) > 25)[0]
    c = col[max(0, ys.min() - 8):ys.max() + 9]
    if n == 'eclipse':
        # 黒い円盤は透明にせず、暗い紫のまま残す（月をかくす）
        h, w = c.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        cy, cx = h / 2, w / 2
        disk = (yy - cy) ** 2 + (xx - cx) ** 2 < (min(h, w) * 0.33) ** 2
        g = glow(c)
        g[disk] = np.dstack([c, np.full(c.shape[:2], 255)])[disk].astype(np.uint8)
        o = Image.fromarray(g, 'RGBA')
    else:
        o = Image.fromarray(glow(c), 'RGBA')
    k = 256 / max(o.size)
    o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
    o.save(f'rbx/assets/fx/gsky_{n}.png')
    print(n, o.size)
c = np.array(Image.open('assets/raw/gacha_rainbow.jpg').convert('RGB')).astype(float)
ys = np.where(c.max(axis=2).max(axis=1) > 25)[0]
xs = np.where(c.max(axis=2).max(axis=0) > 25)[0]
c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
o = Image.fromarray(glow(c), 'RGBA')
k = 512 / max(o.size)
o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS).save('rbx/assets/fx/gsky_rainbow.png')
print('rainbow ok')

# 3枚目：神竜の正面顔・こちらへ向かうそり（斜め前・2コマ）・手前の雲3つ（すべてマゼンタ）
grid('assets/raw/gacha_dragonhead.jpg', ['dragonhead'], 1, 400, 'rbx/assets/fx/gsky_%s%d.png')
grid('assets/raw/gacha_sleighf.jpg', ['sleighf'], 2, 300, 'rbx/assets/fx/gsky_%s%d.png')
grid('assets/raw/gacha_clouds.jpg', ['cloud'], 3, 300, 'rbx/assets/fx/gsky_%s%d.png')


# 4枚目（神竜の描き直し）：目のアップ（2コマ横並び）・天へ昇る竜（縦長）・横長の竜。マゼンタのにじみ（光の輪）はマゼンタを引いて半透明に
def unmix(path, size, out):
    im = np.array(Image.open(path).convert('RGB')).astype(float)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    m = np.clip((np.minimum(r, b) - g) / 255 * 1.5, 0, 1)
    fg = fgmask(im)
    a = np.where(fg, 1 - m, 0)
    a = np.where(m < 0.08, np.where(fg, 1, 0), a)
    mag = np.array([255, 0, 255], float)
    rgb = (im - (1 - a[..., None]) * mag) / np.maximum(a[..., None], 1e-3)
    ys, xs = np.where(a > 0.05)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    o = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a * 255])[y0:y1, x0:x1].astype(np.uint8), 'RGBA')
    k = size / max(o.size)
    o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
    o.save(out)
    print(out, o.size)


unmix('assets/raw/gacha_dragon_rise.jpg', 900, 'rbx/assets/fx/gsky_rise.png')
unmix('assets/raw/gacha_dragon_long.jpg', 900, 'rbx/assets/fx/gsky_long.png')
eye = Image.open('assets/raw/gacha_dragon_eye.jpg').convert('RGBA')
for n, x0 in (('eye_c', 0), ('eye_o', 680)):
    # 1コマ 664×756 → 横長 16:9 に（目が入る上下を切る）
    eye.crop((x0, 212, x0 + 664, 212 + 374)).resize((1024, 576), Image.LANCZOS).save(f'assets/class/gacha_{n}.png')
    print(n, 'ok')
