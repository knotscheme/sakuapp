# Roblox のアイコン（512×512）クリスマス版：tools/icon_pixel.py と同じレトロなドット絵。
# メイド服・金のツインテールのアバター（assets/class/icon_avatar_xmas.png、試作の drawAv で描いたもの）と、聖夜竜ノエル。
# 夜空（市松のグラデーション）・雪の地面・雪・月。128×128 で描いて 4倍（ぼかさない）
from PIL import Image, ImageDraw
import numpy as np
N = 128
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
noel = load('assets/pixel/mon/xm_noel.png', 50).transpose(Image.FLIP_LEFT_RIGHT)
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
GY = 112
# 月
g.ellipse((96, 8, 116, 28), fill=(255, 246, 214))
g.ellipse((100, 12, 104, 16), fill=(236, 226, 196))
g.ellipse((107, 18, 110, 21), fill=(236, 226, 196))
# 雪の地面（上の縁はぎざぎざ）
g.rectangle((0, GY, N, N), fill=(236, 244, 255))
g.rectangle((0, GY + 6, N, N), fill=(200, 218, 244))
for x in range(0, N, 4):
    g.rectangle((x, GY - 1 - (x // 4) % 2, x + 1, GY), fill=(236, 244, 255))
def shadow(cx, w):
    g.ellipse((cx - w // 2, GY - 2, cx + w // 2, GY + 3), fill=(170, 190, 226))
# 奥のツリー（右はし、ノエルの後ろ）
# （ツリーはノエルに隠れるので置かない）
x0 = max(0, (N - (av.width - 6 + noel.width)) // 2)
shadow(x0 + av.width // 2, av.width - 14)
shadow(x0 + av.width - 6 + noel.width // 2, noel.width - 14)
bg.alpha_composite(av, (x0, GY + 1 - av.height))
bg.alpha_composite(noel, (x0 + av.width - 6, GY + 2 - noel.height))
# 雪（1ドットと十字）
import random
random.seed(4)
for _ in range(40):
    x, y = random.randrange(N), random.randrange(GY - 4)
    if bg.getpixel((x, y))[:3] in [c for c in C]:
        px[x, y] = (255, 255, 255, 255)
for x, y in ((24, 30), (70, 14), (88, 44), (12, 62)):
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        px[x + dx, y + dy] = (255, 255, 255, 255)
bg.resize((512, 512), Image.NEAREST).save('rbx/thumbs/0_icon_xmas_pixel.png')
