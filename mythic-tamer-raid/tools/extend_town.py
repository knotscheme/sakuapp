"""街の絵を下に 360px のばして、ストーリーの門の広場を作る（2560×720 → 2560×1080）。
- まん中の縦の道（ワールド x=615〜665）を、下の木の列をぬけて広場（ワールド y≈940〜1050）までのばす
- 門の絵（tools/storygate_cut.py → Misc/storygate）と札の文字はクライアントが広場に置く
- 訓練場とレイドの門の広場の下は森、街の下は左右と下を木でかこむ
- 季節ごとの絵 assets/town_xmas.png・assets/town_normal.png を、高さが 720 のときだけのばす（何回実行しても同じ）
  のばしたあと、今の季節の絵を rbx/assets/town.png にコピーする（tools/season.py と同じ）
使い方: python3 -I tools/extend_town.py
      python3 -I tools/extend_town.py --redo   … のばした下の部分だけをかき直す（上の 720 はそのまま）
- 下の広場の飾りの雪だるまは置かない（顔ハメパネルを置くため。乱数の順番は前と同じ）
"""
import random
import re
import shutil
import sys

from PIL import Image

W, H0, H1 = 2560, 720, 1080
OX = 640  # ワールド x=0 が絵の x=640
G, M = 'assets/pixel/ground', 'assets/pixel/map'
SETS = {
    'xmas': ('Xmas', 'x_tree', ['x_snowman', 'x_gifts', 'x_snowman']),
    'normal': ('town', 't_tree', ['t_bush', 't_flower', 't_rock']),
}
SNOW_X0, SNOW_Y0 = 640 - 420, 770  # 雪合戦の広場の左はし（絵の x。ワールド -420）と上のはし（絵の y）
NOPASTE = {'x_snowman'}  # 下の広場には置かない飾り
ROAD_X0, ROAD_X1 = 1255, 1305  # 縦の道（絵の x）
PLAZA = (1130, 930, 1430, H1)  # 門の広場（絵の x0, y0, x1, y1）。門の手前（下のはし）まで砂利道


def sprite(name):
    sp = Image.open(f'{M}/{name}.png').convert('RGBA')
    return sp.crop(sp.getbbox())


def tile(tex, box, ox=OX, oy=0):
    """box に tex を、絵の (ox, oy) を原点にしてしきつめた画像"""
    x0, y0, x1, y1 = box
    out = Image.new('RGBA', (x1 - x0, y1 - y0))
    tw, th = tex.size
    sx = x0 - ((x0 - ox) % tw)
    sy = y0 - ((y0 - oy) % th)
    for y in range(sy, y1, th):
        for x in range(sx, x1, tw):
            out.paste(tex, (x - x0, y - y0))
    return out


def extend(season):
    path = f'assets/town_{season}.png'
    old = Image.open(path).convert('RGBA')
    if old.height != H0:
        if '--redo' not in sys.argv:
            print(path, 'already', old.size)
            return
        old = old.crop((0, 0, W, H0))
    gid, tree_n, deco = SETS[season]
    rnd = random.Random(season)
    img = Image.new('RGBA', (W, H1))
    img.paste(old, (0, 0))
    g = Image.open(f'{G}/{gid}_g.png').convert('RGBA')
    v = Image.open(f'{G}/{gid}_v.png').convert('RGBA')
    # 地面：下の 360 と、いまの木の列の道のところ（ぬけ道）
    img.paste(tile(g, (0, H0, W, H1)), (0, H0))
    for _ in range(40):  # ところどころ色ちがいの地面
        x, y = rnd.randrange(0, W - 96), rnd.randrange(H0, H1 - 96)
        patch = tile(v, (x, y, x + 96, y + 96))
        mask = Image.new('L', (96, 96), 0)
        from PIL import ImageDraw
        ImageDraw.Draw(mask).ellipse((8, 8, 88, 88), fill=255)
        img.paste(patch, (x, y), mask)
    gap = (1190, 672, 1390, H0)  # 木（中心 x≡15 mod 50）を4本ぬく（道の3本と、「ストーリーの門」の看板にかかる右の1本）
    img.paste(tile(g, gap), gap[:2])
    img.paste(Image.new('RGBA', (200, 2), old.getpixel((1500, 670))), (1190, 670))  # 横の道の下のふち（木の星がかかっていた所）
    # 道：上の縦の道の絵をそのまま下へくり返す。広場は横の道の絵をしきつめる
    vroad = old.crop((ROAD_X0, 520, ROAD_X1, 616))  # 噴水の下〜横の道の上
    img.paste(tile(vroad, (ROAD_X0, 664, ROAD_X1, PLAZA[1] + 10), ox=ROAD_X0, oy=664), (ROAD_X0, 664))
    hroad = old.crop((1400, 628, 1592, 666))
    img.paste(tile(hroad, PLAZA, ox=PLAZA[0], oy=PLAZA[1]), PLAZA[:2])
    edge = old.getpixel((1500, 669))
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    d.rectangle((PLAZA[0], PLAZA[1], PLAZA[2] - 1, PLAZA[1] + 1), fill=edge)  # ふちは上と左右だけ（下は絵のはしまで道がつづく）
    d.rectangle((PLAZA[0], PLAZA[1], PLAZA[0] + 1, PLAZA[3] - 1), fill=edge)
    d.rectangle((PLAZA[2] - 2, PLAZA[1], PLAZA[2] - 1, PLAZA[3] - 1), fill=edge)
    d.rectangle((ROAD_X0, PLAZA[1], ROAD_X1 - 1, PLAZA[1] + 2), fill=img.getpixel((ROAD_X0 + 20, PLAZA[1] - 6)))  # 道と広場のつなぎめのふちを消す
    # 置き物（足もとの y の順にかく）
    items = []
    tree = sprite(tree_n)
    # もとの絵のいちばん下の木の列（中心 x≡15 mod 50・足もと y=742）は、絵のはし（y=720）で切れているので、同じ場所に木をかき直す（道のぬけ道はとばす）
    for x in range(15, W, 50):
        if not (1190 < x < 1390):
            items.append((x, 742, tree))
    for x in range(OX - 20, OX + 1300, 50):  # いちばん下の木の列（門の広場の下はあける）
        if not (PLAZA[0] - 20 < x < PLAZA[2] + 20):
            items.append((x, H1 + 4, tree))
    def in_snow(x, y):  # 雪合戦の広場（街の左下から訓練場の下の森まで）。木を置かない
        return SNOW_X0 - 25 < x < OX + 30 and y > SNOW_Y0
    for y in range(H0 + 30, H1, 44):  # 街の左右の木の列（上の木の列のつづき）
        if not in_snow(OX + 2, y):
            items.append((OX + 2, y, tree))
        items.append((OX + 1280 - 2, y, tree))
    for y in range(H0 + 20, H1 + 30, 40):  # 訓練場とレイドの門の広場の下は森
        k = (y // 40) % 2 * 25
        for x in list(range(20 + k, OX - 30, 50)) + list(range(OX + 1310 + k, W - 10, 50)):
            tx, ty = x + rnd.randint(-6, 6), y + rnd.randint(-4, 4)  # 乱数の順番は前と同じ
            if not in_snow(tx, ty):
                items.append((tx, ty, tree))
    for x in range(SNOW_X0, OX - 20, 50):  # 雪合戦の広場の下のはしの木の列
        items.append((x, H1 + 4, tree))
    pl = []
    for _ in range(300):  # 街の下の広い所に飾り
        x, y = rnd.uniform(OX + 70, OX + 1210), rnd.uniform(H0 + 50, H1 - 50)
        if PLAZA[0] - 60 < x < PLAZA[2] + 60 and y > PLAZA[1] - 40:
            continue
        if ROAD_X0 - 50 < x < ROAD_X1 + 50:
            continue
        if any((x - a) ** 2 + (y - b) ** 2 < 120 ** 2 for a, b in pl):
            continue
        pl.append((x, y))
        if len(pl) >= 9:
            break
    for x, y in pl:
        name = rnd.choice(deco)
        if name not in NOPASTE:
            items.append((x, y, sprite(name)))
    # 門の絵（Misc/storygate）はクライアントが広場のまん中に置く
    items.sort(key=lambda t: t[1])
    for x, y, sp in items:
        img.paste(sp, (int(x - sp.width / 2), int(y - sp.height)), sp)
    img.save(path)
    print(path, img.size, len(items), 'items')


if __name__ == '__main__':
    for s in SETS:
        extend(s)
    cur = re.search(r'local SEASON = "(\w+)"', open('rbx/src/shared/Config/Audio.luau', encoding='utf-8').read()).group(1)
    shutil.copy(f'assets/town_{cur}.png', 'rbx/assets/town.png')
    print('town.png <-', cur)
