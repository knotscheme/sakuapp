"""レイドのアイコンを切り抜く：assets/raw/raid/medal.jpg・books.jpg（マゼンタ背景）→ rbx/assets/icon/
medal_raid（コインと同じ 46 の大きさ）、book_raid_<ボス>（いまの本と同じ 50×50 の枠に、縦横の比をたもって入れる）
soul_<ボス>・mat_<ボス>（48×48。光のもやは半透明のまま残す）
使い方: python3 -I tools/raid_icons.py
"""
import numpy as np
from PIL import Image

SRC, DST = 'assets/raw/raid', 'rbx/assets/icon'


def key(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    al = np.where(al > 0.5, 255, 0).astype(np.uint8)  # ドット絵なので、ふちはくっきり
    return Image.fromarray(np.dstack([a.astype(np.uint8), al]), 'RGBA')


def soft(path):
    # マゼンタと混ざった光（もや）を半透明にもどす（raid_cut.py と同じ）
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((150 - m) / 110, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    px = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    px[px[..., 3] < 30] = 0
    return Image.fromarray(px, 'RGBA')


def split6(im):
    # 6つは同じ間かくで並んでいるので、中身（ほぼ不透明）の左はしから右はしまでを6等分して切る（光のもやがつながっていても分けられる）
    col = np.where(np.asarray(im)[..., 3].max(axis=0) > 230)[0]
    x0, x1 = col[0], col[-1]
    step = (x1 - x0) / 6
    cut = [0] + [round(x0 + step * i) for i in range(1, 6)] + [im.width]
    return [im.crop((cut[i], 0, cut[i + 1], im.height)) for i in range(6)]


def fit(im, S, hard=True):
    im = im.crop(im.getbbox())
    k = S / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    if hard:
        px = np.asarray(im).copy()
        px[..., 3] = np.where(px[..., 3] > 128, 255, 0)
        im = Image.fromarray(px, 'RGBA')
    out = Image.new('RGBA', (S, S))
    out.paste(im, ((S - im.width) // 2, (S - im.height) // 2))
    return out


fit(key(f'{SRC}/medal.jpg'), 46).save(f'{DST}/medal_raid.png')
b = key(f'{SRC}/books.jpg')
col = np.asarray(b)[..., 3].max(axis=0) > 0
runs, x = [], 0
while x < len(col):
    if col[x]:
        s = x
        while x < len(col) and col[x]:
            x += 1
        if x - s > 40:
            runs.append((s, x))
    x += 1
assert len(runs) == 6, runs
for k, (x0, x1) in zip(['sun', 'moon', 'lava', 'sea', 'tree', 'gold'], runs):
    fit(b.crop((x0, 0, x1, b.height)), 50).save(f'{DST}/book_raid_{k}.png')
print('ok', runs)
KS = ['sun', 'moon', 'lava', 'sea', 'tree', 'gold']
for kind in ['soul', 'mat']:
    for k, im in zip(KS, split6(soft(f'{SRC}/{kind}s.jpg'))):
        fit(im, 48, hard=False).save(f'{DST}/{kind}_{k}.png')
print('souls/mats ok')
