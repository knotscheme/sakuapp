"""マイルーム：家具シート・壁かざり・マンションを切り抜く（マゼンタ背景）
assets/raw/home/furn1.jpg・furn2.jpg・wall_off.jpg・mansion.jpg → rbx/assets/home/<id>.png（家具は2倍の大きさで保存。ゲームでは半分で出す）
                                                                 assets/pixel/misc/mansion.png（街のマンション）
使い方: python3 -I tools/cut_home.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = 'rbx/assets/home'
os.makedirs(OUT, exist_ok=True)


def unmix(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    px = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    # ふちのバリ取り：半分より濃い所だけ残す（くっきり）。ふちの1画素と、色がにじんだ所は、内側のいちばん近い画素の色にする
    mask = al > 0.5
    core = ndimage.binary_erosion(mask, iterations=1) & (al > 0.92)
    if core.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~core, return_indices=True)
        ring = mask & ~core
        px[ring, :3] = px[iy[ring], ix[ring], :3]
    px[..., 3] = np.where(mask, 255, 0)
    px[~mask] = 0
    return Image.fromarray(px, 'RGBA')


def items(path, n):
    """シートから大きいかたまりを n 個（上の段から左→右の順）"""
    im = unmix(path)
    a = np.asarray(im)[..., 3] > 60
    lab, k = ndimage.label(ndimage.binary_dilation(a, iterations=8))
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(a, lab, range(1, k + 1))
    big = sorted(range(k), key=lambda i: -sizes[i])[:n]
    H = im.height
    pairs = sorted(((objs[i], i) for i in big), key=lambda p: (int((p[0][0].start + p[0][0].stop) / 2 > H / 2), p[0][1].start))
    out = []
    for s, i in pairs:
        sub = np.asarray(im)[s].copy()
        sub[lab[s] != i + 1] = 0
        c = Image.fromarray(sub, 'RGBA')
        out.append(c.crop(c.getbbox()))
    return out


# 名前と、ゲームでの幅（ワールドの px）。保存はその2倍
F1 = [('bed', 120), ('sofa', 100), ('chair', 34), ('table', 92), ('desk', 76), ('shelf', 60), ('wardrobe', 66), ('fire', 80)]
F2 = [('rug', 120), ('plant', 46), ('lamp', 30), ('tv', 64), ('stable', 40), ('partition', 76), ('petbed', 60), ('chest', 50)]
F3 = [('window', 64), ('poster', 44), ('clock', 42), ('painting', 64), ('lamp_off', 30), ('tv_off', 64), ('fire_off', 80)]
for path, names in (('furn1', F1), ('furn2', F2), ('wall_off', F3)):
    got = items(f'assets/raw/home/{path}.jpg', len(names))
    for (name, w), im in zip(names, got):
        W = w * 2
        im = im.resize((W, max(1, round(im.height * W / im.width))), Image.LANCZOS)
        im.save(f'{OUT}/{name}.png')
        print(name, im.size)

# 街のマンション（幅 380）
m = unmix('assets/raw/home/mansion.jpg')
m = m.crop(m.getbbox())
m = m.resize((380, round(m.height * 380 / m.width)), Image.LANCZOS)
os.makedirs('assets/pixel/misc', exist_ok=True)
m.save('assets/pixel/misc/mansion.png')
print('mansion', m.size)
