"""館のラウンジ：背景を左右に広げる・家具とエレベーターを切り抜く（マゼンタ背景）
assets/raw/home/lounge2.png（背景 1344×756）→ assets/pixel/lounge/bg.png（2560×756）
assets/raw/home/lounge_furn.jpg・elevator.jpg → assets/pixel/lounge/<id>.png（ゲームの大きさそのまま）
使い方: python3 -I tools/cut_lounge.py
ゲームの座標（Config/Lounge.luau）は bg.png の画素と同じ（ラウンジの左上が LX0,0）
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = 'assets/pixel/lounge'
os.makedirs(OUT, exist_ok=True)

# ---- 背景：床の寄せ木は 67px ごと。壁と床は別の場所に帯を入れる（壁と床の境目 y=282 で分かれているので、ずらしても合う）
src = Image.open('assets/raw/home/lounge2.png').convert('RGB')
H = src.height
P = 67
YB = 282                      # 壁と床の境目
NL, NR = 8, 10                # 左右に入れる帯の数
WALL_L, WALL_R = 378, 940     # 壁を入れる所（すじかい・柱・絵のない所）
FLOOR_L, FLOOR_R = 337, 940   # 床を入れる所（寄せ木の継ぎ目）
WSTRIP = src.crop((885, 0, 885 + P, YB))      # 何もない壁
FSTRIP = src.crop((873, YB, 873 + P, H))      # 何もない床
BEAM = src.crop((1027, 0, 1063, YB + 2))      # ランプつきの柱


def band(y0, y1, strip, xl, xr):
    """y0〜y1 の帯を、xl と xr に strip を NL・NR 個入れて広げる"""
    parts = [src.crop((0, y0, xl, y1))] + [strip] * NL + [src.crop((xl, y0, xr, y1))] + [strip] * NR + [src.crop((xr, y0, src.width, y1))]
    w = sum(p.width for p in parts)
    o = Image.new('RGB', (w, y1 - y0))
    x = 0
    for p in parts:
        o.paste(p, (x, 0))
        x += p.width
    return o


wall = band(0, YB, WSTRIP, WALL_L, WALL_R)
floor = band(YB, H, FSTRIP, FLOOR_L, FLOOR_R)
W = 2560
bg = Image.new('RGB', (W, H), src.getpixel((5, 5)))
bg.paste(floor, (0, YB))
bg.paste(wall, (0, 0))
# 左の広げた壁に柱を2本（だんろの左右）
for cx in (WALL_L + 90, WALL_L + NL * P - 90):
    bg.paste(BEAM, (cx - BEAM.width // 2, 0))
# 右はしの暗いふち：もとの絵の右はし（外の暗い所）でうめる
edge = src.crop((src.width - 40, 0, src.width, H))
x0 = src.width + (NL + NR) * P - 40
for x in range(x0, W, 40):
    bg.paste(edge, (x, 0))
bg.save(f'{OUT}/bg.png')
print('bg', bg.size, 'shift L', NL * P, 'shift R', (NL + NR) * P)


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
    px[px[..., 3] < 24] = 0
    return Image.fromarray(px, 'RGBA')


def items(path, n):
    """シートから大きいかたまりを n 個（上の段から左→右の順）"""
    im = unmix(path)
    a = np.asarray(im)[..., 3] > 60
    lab, k = ndimage.label(ndimage.binary_dilation(a, iterations=8))
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(a, lab, range(1, k + 1))
    big = sorted(range(k), key=lambda i: -sizes[i])[:n]
    Hh = im.height
    pairs = sorted(((objs[i], i) for i in big), key=lambda p: (int((p[0][0].start + p[0][0].stop) / 2 > Hh / 2), p[0][1].start))
    out = []
    for s, i in pairs:
        sub = np.asarray(im)[s].copy()
        sub[lab[s] != i + 1] = 0
        c = Image.fromarray(sub, 'RGBA')
        out.append(c.crop(c.getbbox()))
    return out


# 名前と、ゲームでの幅（ワールドの px）
FURN = [('piano', 190), ('aquarium', 230), ('vending', 92), ('sofa', 200), ('armchair', 92), ('table', 104), ('fire', 150), ('fire_off', 150)]
for (name, w), im in zip(FURN, items('assets/raw/home/lounge_furn.jpg', len(FURN))):
    im = im.resize((w, max(1, round(im.height * w / im.width))), Image.LANCZOS)
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)
for (name, w), im in zip([('elev_c', 176), ('elev_o', 176)], items('assets/raw/home/elevator.jpg', 2)):
    im = im.resize((w, max(1, round(im.height * w / im.width))), Image.LANCZOS)
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)

# 受付の机だけ（背景と同じ画素）：受付の人（机のうしろ）の手前にかさねる
bg.crop((1084, 258, 1333, 362)).convert('RGBA').save(f'{OUT}/desk.png')
print('desk')

# 自販機の缶（10種）：1枚目4本＋2枚目6本
CANS = ['can_milk', 'can_cocoa', 'can_melon', 'can_gold', 'can_orange', 'can_grape', 'can_lemon', 'can_matcha', 'can_ramune', 'can_rainbow']


def cans_of(path, n):
    # キラキラ（小さいかたまり）は捨てて、缶だけを左から順に
    im = unmix(path)
    a = np.asarray(im)[..., 3] > 60
    lab, k = ndimage.label(ndimage.binary_closing(a, iterations=3))
    sizes = ndimage.sum(a, lab, range(1, k + 1))
    big = sorted(sorted(range(k), key=lambda i: -sizes[i])[:n], key=lambda i: ndimage.find_objects(lab)[i][1].start)
    out = []
    for i in big:
        s = ndimage.find_objects(lab)[i]
        sub = np.asarray(im)[s].copy()
        sub[lab[s] != i + 1] = 0
        c = Image.fromarray(sub, 'RGBA')
        out.append(c.crop(c.getbbox()))
    return out


cans = cans_of('assets/raw/home/cans1.png', 4) + cans_of('assets/raw/home/cans2.png', 6)
for name, im in zip(CANS, cans):
    im = im.resize((48, max(1, round(im.height * 48 / im.width))), Image.LANCZOS)
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)
