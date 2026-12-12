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
# 床：寄せ木は2列（2P）で1つの柄。入れる所と同じ位置から2列ずつ切って入れると、継ぎ目も柄もそろう
def fband(y0, y1, xl, xr):
    sl = src.crop((xl, y0, xl + 2 * P, y1))
    sr = src.crop((xr, y0, xr + 2 * P, y1))
    parts = [src.crop((0, y0, xl, y1))] + [sl] * (NL // 2) + [src.crop((xl, y0, xr, y1))] + [sr] * (NR // 2) + [src.crop((xr, y0, src.width, y1))]
    o = Image.new('RGB', (sum(p.width for p in parts), y1 - y0))
    x = 0
    for p in parts:
        o.paste(p, (x, 0))
        x += p.width
    return o


floor = fband(YB, H, FLOOR_L, FLOOR_R)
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
    # ふちのバリ取り：半分より濃い所だけ残す（くっきり）。ふちの1画素と、色がにじんだ所は、内側のいちばん近い画素の色にする
    mask = al > 0.5
    core = ndimage.binary_erosion(mask, iterations=1) & (al > 0.92)
    if core.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~core, return_indices=True)
        ring = mask & ~core
        px[ring, :3] = px[iy[ring], ix[ring], :3]
    # ふちの色抜き：線の色が背景のマゼンタとまざって紫になっているので、ふちから5画素の暗い所だけマゼンタ分（min(R,B)-G）を引く
    # （明るいピンク＝クレーンの台などは、もとの色なので残す）
    f = px[..., :3].astype(np.int16)
    lum = f[..., 0] * 0.3 + f[..., 1] * 0.59 + f[..., 2] * 0.11
    band = mask & ~ndimage.binary_erosion(mask, iterations=5) & (lum < 140)
    sp = np.clip(np.minimum(f[..., 0], f[..., 2]) - f[..., 1], 0, None)
    for c in (0, 2):
        f[..., c] = np.where(band, f[..., c] - sp, f[..., c])
    px[..., :3] = np.clip(f, 0, 255).astype(np.uint8)
    px[..., 3] = np.where(mask, 255, 0)
    px[~mask] = 0
    return Image.fromarray(px, 'RGBA')


def rs(im, size):
    """縮小：色は透明度をかけてから縮める（ふちに黒がにじまない）。透明度は半分を境に 0 か 255 にそろえる
    （アトラスでは少しでも色があると不透明になるので、半透明のふちを残すと黒い点になる）"""
    a = im.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA')
    px = np.asarray(a).copy()
    on = px[..., 3] >= 128
    px[..., 3] = np.where(on, 255, 0)
    px[~on] = 0
    return Image.fromarray(px, 'RGBA')


def despill_all(im):
    """絵全体からマゼンタ分（min(R,B)-G）を抜く：シャンデリアの飾りを透明っぽく（白っぽく）する"""
    px = np.asarray(im.convert('RGBA')).astype(np.int16)
    sp = np.clip(np.minimum(px[..., 0], px[..., 2]) - px[..., 1], 0, None)
    px[..., 0] -= sp
    px[..., 2] -= sp
    return Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), 'RGBA')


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
FURN = [('piano', 150), ('aquarium', 230), ('vending', 76), ('sofa', 160), ('armchair', 72), ('table', 84), ('fire', 150), ('fire_off', 150)]
for (name, w), im in zip(FURN, items('assets/raw/home/lounge_furn.jpg', len(FURN))):
    im = rs(im, (w, max(1, round(im.height * w / im.width))))
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)
for (name, w), im in zip([('elev_c', 176), ('elev_o', 176)], items('assets/raw/home/elevator.jpg', 2)):
    im = rs(im, (w, max(1, round(im.height * w / im.width))))
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)

# 受付の机だけ（背景と同じ画素）：受付の人（机のうしろ）の手前にかさねる
_dk = bg.crop((1084, 258, 1333, 362)).convert('RGBA')
# 上のはし（まん中の低いところ）は机のうしろの壁：透明にして受付の人を隠さない
for _x in range(37, 210):
    for _y in range(6):
        _dk.putpixel((_x, _y), (0, 0, 0, 0))
_dk.save(f'{OUT}/desk.png')
print('desk')

# 自販機の缶（10種）：1枚目4本＋2枚目6本
CANS = ['can_milk', 'can_cocoa', 'can_melon', 'can_gold', 'can_orange', 'can_grape', 'can_lemon', 'can_matcha', 'can_ramune', 'can_rainbow']


def cans_of(path, n, close=3, rows=False):
    # キラキラ（小さいかたまり）は捨てて、大きいものだけを上の段から左→右の順に
    im = unmix(path)
    a = np.asarray(im)[..., 3] > 60
    lab, k = ndimage.label(ndimage.binary_closing(a, iterations=close))
    sizes = ndimage.sum(a, lab, range(1, k + 1))
    objs = ndimage.find_objects(lab)
    Hh = im.height
    big = sorted(sorted(range(k), key=lambda i: -sizes[i])[:n], key=lambda i: (int(rows and (objs[i][0].start + objs[i][0].stop) / 2 > Hh / 2), objs[i][1].start))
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
    im = rs(im, (48, max(1, round(im.height * 48 / im.width))))
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)


# 豪華な飾り：シャンデリア（点灯・消灯）・赤じゅうたん・ロープの柵・看板・窓（昼・夜）
def save_w(name, im, w):
    im = rs(im, (w, max(1, round(im.height * w / im.width))))
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)


for name, im in zip(['chand', 'chand_off'], cans_of('assets/raw/home/chandelier.jpg', 2, 6)):
    save_w(name, despill_all(im), 120)
car = cans_of('assets/raw/home/carpet.png', 3, 4)
# じゅうたんは入口〜受付のラグまで（幅 112・高さ 220 に引きのばす）
rs(car[0], (112, 220)).save(f'{OUT}/carpet.png')
print('carpet')
save_w('rope', car[1], 50)
save_w('sign', car[2], 44)
for name, im in zip(['win_day', 'win_night'], cans_of('assets/raw/home/window.png', 2, 4)):
    save_w(name, im, 92)
# クレーンゲーム：台（2コマ）・アーム（開・閉）・つり具・中の奥の壁・景品口
for name, im in zip(['crane_a', 'crane_b'], cans_of('assets/raw/home/crane.jpg', 2, 4)):
    save_w(name, im, 96)
cl = cans_of('assets/raw/home/claw.jpg', 5, 2)
for (name, w), im in zip([('claw_o', 56), ('claw_c', 42), ('claw_top', 46), ('crane_bg', 340), ('chute', 64)], cl):
    save_w(name, im, w)

# ぬいぐるみ（クレーンの景品＝マイルームの家具）：rbx/assets/home/plush_<k>.png（2倍で保存）
PL = ['plush_slime', 'plush_rabbit', 'plush_mush', 'plush_cat', 'plush_owl', 'plush_ghost', 'plush_dragon', 'plush_white']
for name, im in zip(PL, cans_of('assets/raw/home/plush.png', 8, 3, True)):
    W = 72
    im = rs(im, (W, max(1, round(im.height * W / im.width))))
    im.save(f'rbx/assets/home/{name}.png')
    print(name, im.size)


# 記念撮影スポット（背景パネル＋ライト・カメラ）とカフェ（カウンター・いす・ラテ・ケーキ）：シートの決まった範囲を切る
def region(path, box, w, name):
    im = unmix(path).crop(box)
    a = np.asarray(im).copy()
    a[a[..., 3] < 60] = 0
    im = Image.fromarray(a, 'RGBA')
    save_w(name, im.crop(im.getbbox()), w)


region('assets/raw/home/photo.jpg', (40, 60, 680, 700), 140, 'photo')
region('assets/raw/home/photo.jpg', (860, 100, 1160, 700), 46, 'camera')
region('assets/raw/home/cafe.jpg', (150, 50, 830, 480), 180, 'cafe')
region('assets/raw/home/cafe.jpg', (960, 160, 1160, 470), 32, 'stool')
region('assets/raw/home/cafe.jpg', (400, 550, 580, 700), 20, 'latte')
region('assets/raw/home/cafe.jpg', (740, 520, 960, 700), 24, 'cake')

# 飾り6種・噴水（2コマ）
for (name, w), im in zip([('vase', 32), ('dstatue', 50), ('palm', 70), ('champ', 40), ('gclock', 44), ('bust', 34)], cans_of('assets/raw/home/decor.jpg', 6, 4)):
    save_w(name, im, w)
for name, im in zip(['fount_a', 'fount_b'], cans_of('assets/raw/home/fountain.jpg', 2, 4)):
    save_w(name, im, 130)

# ピアノの演出：音符・キラキラ（白い絵。ゲームで ImageColor3 で色をつける）
for (name, h), im in zip([('note1', 28), ('note2', 26), ('note4', 28), ('clef', 32), ('spark', 18), ('dot', 10), ('heart', 16), ('star', 18)], cans_of('assets/raw/home/notes.jpg', 8, 3, True)):
    im = rs(im, (max(1, round(im.width * h / im.height)), h))
    im.save(f'{OUT}/{name}.png')
    print(name, im.size)
