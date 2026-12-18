"""ガチャの演出の絵を切り出す（2026-12-10）。
assets/raw/gacha_boxes.jpg（マゼンタ背景・箱6つ）→ rbx/assets/fx/gbox_{silver,gold,rainbow}.png と ひびの入った gbox_{…}_c.png
assets/raw/gacha_fx.jpg（黒背景・5つ）→ rbx/assets/fx/gfx_{pillar,ring,bolt,feather,spark}.png（黒を透明に）
assets/raw/gacha_circle.jpg（黒背景・魔法陣）→ rbx/assets/fx/gfx_circle.png
assets/raw/gacha_door.jpg（マゼンタ背景・扉）→ rbx/assets/fx/gfx_door.png
assets/raw/gacha_night.jpg（夜空）→ assets/class/gacha_night_bg.png（GachaBg/night）
使い方: python3 -I tools/cut_gacha_fx.py
"""
import numpy as np
from PIL import Image


def runs_of(cols, gap, minw):
    runs, x, W = [], 0, len(cols)
    while x < W:
        if cols[x]:
            s = x
            while x < W and cols[x]:
                x += 1
            runs.append([s, x])
        else:
            x += 1
    merged = []
    for s, e in runs:
        if merged and s - merged[-1][1] < gap:
            merged[-1][1] = e
        else:
            merged.append([s, e])
    return [m for m in merged if m[1] - m[0] > minw]


def magenta(path, names, size, out):
    im = np.array(Image.open(path).convert('RGB')).astype(float)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    bg = (r > 170) & (b > 170) & (g < 120)
    # 外とつながっているマゼンタだけを背景に（虹の箱の中のピンク・紫を消さないように）
    from scipy import ndimage
    lab, _ = ndimage.label(bg)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    fg = ~bg
    parts = runs_of(fg.sum(axis=0) > 0, 14, 20)
    assert len(parts) == len(names), (path, len(parts))
    for (s, e), n in zip(parts, names):
        ys = np.where(fg[:, s:e].any(axis=1))[0]
        y0, y1 = ys.min(), ys.max() + 1
        c = im[y0:y1, s:e]
        a = np.where(bg[y0:y1, s:e], 0, 255).astype(float)
        near = bg[y0:y1, s:e].copy()
        for _ in range(2):
            near = near | np.roll(near, 1, 0) | np.roll(near, -1, 0) | np.roll(near, 1, 1) | np.roll(near, -1, 1)
        mg = np.clip((np.minimum(c[..., 0], c[..., 2]) - c[..., 1] - 60) / 80, 0, 1) * near
        a = a * (1 - mg)
        o = Image.fromarray(np.dstack([c, a]).astype(np.uint8), 'RGBA')
        k = size / max(o.size)
        o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
        o.save(out % n)
        print(n, o.size)


def glow(c, k=1.0):
    a = c.max(axis=2)
    a = np.where(a < 18, 0, a)
    rgb = np.where(a[..., None] > 0, c / np.maximum(a[..., None], 1) * 255, 0)
    a = np.clip((a - 18) / (255 - 18), 0, 1) ** 1.1 * 255
    return np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8)


magenta('assets/raw/gacha_boxes.jpg', ['silver', 'gold', 'rainbow', 'silver_c', 'gold_c', 'rainbow_c'], 192, 'rbx/assets/fx/gbox_%s.png')
magenta('assets/raw/gacha_door.jpg', ['door'], 400, 'rbx/assets/fx/gfx_%s.png')
im = np.array(Image.open('assets/raw/gacha_fx.jpg').convert('RGB')).astype(float)
parts = runs_of(im.max(axis=2).max(axis=0) > 60, 40, 20)
names = ['pillar', 'ring', 'bolt', 'feather', 'spark']
assert len(parts) == 5, len(parts)
for (s, e), n in zip(parts, names):
    s, e = max(0, s - 16), min(im.shape[1], e + 16)
    col = im[:, s:e]
    ys = np.where(col.max(axis=2).max(axis=1) > 30)[0]
    c = col[max(0, ys.min() - 8):ys.max() + 9]
    o = Image.fromarray(glow(c), 'RGBA')
    k = 300 / max(o.size)
    o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
    o.save(f'rbx/assets/fx/gfx_{n}.png')
    print(n, o.size)
c = np.array(Image.open('assets/raw/gacha_circle.jpg').convert('RGB')).astype(float)
Image.fromarray(glow(c), 'RGBA').resize((512, 512), Image.LANCZOS).save('rbx/assets/fx/gfx_circle.png')
print('circle ok')
Image.open('assets/raw/gacha_night.jpg').convert('RGBA').resize((1024, 576), Image.LANCZOS).save('assets/class/gacha_night_bg.png')
print('night ok')
