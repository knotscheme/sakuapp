"""プロローグの絵を切り抜く：assets/raw/prologue/*.jpg → assets/pixel/prologue/*.png
castle＝背景（1024幅）／boss・boss2＝霧の主（マゼンタ背景を差し引いて半透明に。boss2 は左右のはしで切れた霧の翼をぼかす）
books＝始原の魔導書（左＝book、右＝book_crack）／shard＝記憶のかけら（黒背景→明るさを透明度に）
使い方: python3 -I tools/cut_prologue.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage

SRC, DST = 'assets/raw/prologue', 'assets/pixel/prologue'


def unmix(a):
    a = a.astype(np.float32)
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    px = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    px[px[..., 3] < 24] = 0
    return px


def save(px, name, w):
    im = Image.fromarray(px, 'RGBA')
    im = im.crop(im.getbbox())
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(f'{DST}/{name}.png')
    print(name, im.size)


bg = Image.open(f'{SRC}/castle.jpg').convert('RGB')
bg.resize((1024, round(bg.height * 1024 / bg.width)), Image.LANCZOS).save(f'{DST}/castle.png')
print('castle')

for k in ('boss', 'boss2'):
    px = unmix(np.asarray(Image.open(f'{SRC}/{k}.jpg').convert('RGB')))
    h, w = px.shape[:2]
    # 絵のはし（左右・下）に触れる霧は、はしに向かってうすくする（切れて見えないように）
    x = np.arange(w)[None, :]
    y = np.arange(h)[:, None]
    fx = np.clip(np.minimum(x, w - 1 - x) / (w * 0.12), 0, 1)
    fy = np.clip((h - 1 - y) / (h * 0.08), 0, 1)
    px[..., 3] = (px[..., 3] * fx * fy).astype(np.uint8)
    save(px, k, 460)

a = np.asarray(Image.open(f'{SRC}/books.jpg').convert('RGB'))
px = unmix(a)
lab, n = ndimage.label(px[..., 3] > 60)
sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
big = sorted(range(1, n + 1), key=lambda i: -sizes[i - 1])[:2]
boxes = sorted([ndimage.find_objects((lab == i).astype(int))[0] for i in big], key=lambda s: s[1].start)
for name, sl in zip(('book', 'book_crack'), boxes):
    y0, y1 = max(sl[0].start - 40, 0), min(sl[0].stop + 40, a.shape[0])
    x0, x1 = max(sl[1].start - 40, 0), min(sl[1].stop + 40, a.shape[1])
    save(px[y0:y1, x0:x1].copy(), name, 160)

s = np.asarray(Image.open(f'{SRC}/shard.jpg').convert('RGB')).astype(np.float32)
al = np.clip((s.max(axis=2) - 18) / 180, 0, 1)
rgb = np.clip(s / np.maximum(al[..., None], 0.05), 0, 255)
px = np.dstack([rgb, al * 255]).astype(np.uint8)
px[px[..., 3] < 10] = 0
save(px, 'shard', 128)

# 回想 2・3・5・6（assets/raw/prologue/mem*.png → 768×432）
for i in (2, 3, 5, 6):
    Image.open(f'assets/raw/prologue/mem{i}.png').convert('RGB').resize((768, 432), Image.LANCZOS).save(f'{DST}/mem{i}.png')
