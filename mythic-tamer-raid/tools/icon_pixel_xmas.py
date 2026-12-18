# Roblox のアイコン（512×512）クリスマス版：tools/icon_pixel.py と同じレトロなドット絵。
# メイド服・金のツインテールのアバター（assets/class/icon_avatar_xmas.png、試作の drawAv で描いたもの）と、聖夜竜ノエル。

from PIL import Image, ImageDraw
import numpy as np
N = 176  # 176×176 で描いて 512 に拡大（ぼかさない）。キャラを大きく見せるため小さめのキャンバスにする
# ゲームでは、アバター（128の絵）は96px、ノエル（128の絵）は128pxで出る（比 3:4）。
# アバターはそのままの大きさ、ノエルは 4/3 倍（171の大きさでドット絵にし直したもの assets/class/icon_noel_xmas.png）
def load(p, w=None):
    im = Image.open(p).convert('RGBA')
    im = im.crop(im.getbbox())
    if w and im.width != w:
        h = round(im.height * w / im.width)
        # 縮小は BOX で色を平均してから、透明度をはっきり分ける（ドット絵のまま）
        a = np.array(im.resize((w, h), Image.BOX)).astype(int)
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        im = Image.fromarray(a.astype(np.uint8))
    return im
av = load('assets/class/icon_avatar_xmas.png')
noel = load('assets/class/icon_noel_xmas.png')  # 左向き（もとの絵のまま）
# tree = load('assets/pixel/map/x_tree.png', 26)
bg = Image.new('RGBA', (N, N))
px = bg.load()
C = [(22, 26, 70), (36, 42, 104), (58, 62, 138), (92, 90, 168)]  # 夜空：上が濃い
for y in range(N):
    for x in range(N):
        t = y / N * len(C)
        i = int(t)
        if (t - i) > .75 and (x + y) % 2 and i + 1 < len(C):
            i += 1
        px[x, y] = C[min(i, len(C) - 1)] + (255,)
g = ImageDraw.Draw(bg)
GY = N - 12
# 月
g.ellipse((136, 8, 164, 36), fill=(255, 246, 214))
g.ellipse((142, 14, 147, 19), fill=(236, 226, 196))
g.ellipse((152, 24, 156, 28), fill=(236, 226, 196))
# 雪の地面（上の縁はぎざぎざ）
g.rectangle((0, GY, N, N), fill=(236, 244, 255))
g.rectangle((0, GY + 12, N, N), fill=(200, 218, 244))
for x in range(0, N, 8):
    g.rectangle((x, GY - 2 - 2 * ((x // 8) % 2), x + 3, GY), fill=(236, 244, 255))
def shadow(cx, w):
    g.ellipse((cx - w // 2, GY - 4, cx + w // 2, GY + 6), fill=(170, 190, 226))
# 奥のツリー（右はし、ノエルの後ろ）
# （ツリーはノエルに隠れるので置かない）
GAP = -22  # 少し重ねる
x0 = max(0, (N - (av.width + GAP + noel.width)) // 2)
shadow(x0 + av.width // 2, av.width - 14)
shadow(x0 + av.width + GAP + noel.width // 2, noel.width - 14)
bg.alpha_composite(av, (x0, GY + 1 - av.height))
bg.alpha_composite(noel, (x0 + av.width + GAP, GY + 2 - noel.height))
# 雪（1ドットと十字）
import random
random.seed(4)
for _ in range(50):
    x, y = random.randrange(N), random.randrange(GY - 4)
    if bg.getpixel((x, y))[:3] in [c for c in C]:
        px[x, y] = (255, 255, 255, 255)
for x, y in ((30, 30), (100, 14), (12, 80), (166, 60)):
    for d in range(-2, 3):
        px[x + d, y] = px[x, y + d] = (255, 255, 255, 255)
bg.resize((512, 512), Image.NEAREST).save('rbx/thumbs/0_icon_xmas_pixel.png')
