"""ドット絵風の模様（白黒。Roblox の Texture.Color3 でエリアの色をつける）を assets/out に作る
使い方: python3 -I tools/make_tex.py （sushi-fling フォルダで）"""
import random
from PIL import Image, ImageDraw, ImageFilter

OUT = 'assets/out'


def g(v):
    v = max(0, min(255, int(v)))
    return (v, v, v, 255)


def save(im, name, scale=8):
    im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(f'{OUT}/{name}.png')


# 壁のブロック：4 つの四角、ふちに明るい線と暗い線、少しざらざら
r = random.Random(1)
im = Image.new('RGBA', (32, 32))
px = im.load()
for y in range(32):
    for x in range(32):
        bx, by = x % 16, y % 16
        v = 215 + r.randint(-14, 14)
        if bx == 0 or by == 0:
            v = 250
        elif bx == 15 or by == 15:
            v = 150
        elif bx == 14 or by == 14:
            v = 185
        px[x, y] = g(v)
save(im, 'tx_block')

# 上の面（草・雪など）：まだらの点
im = Image.new('RGBA', (32, 32))
px = im.load()
for y in range(32):
    for x in range(32):
        v = 225 + r.randint(-10, 10)
        if r.random() < 0.12:
            v = 255
        elif r.random() < 0.1:
            v = 190
        px[x, y] = g(v)
save(im, 'tx_top')

# 道：大きな市松もよう
im = Image.new('RGBA', (32, 32))
px = im.load()
for y in range(32):
    for x in range(32):
        v = 245 if ((x // 16) + (y // 16)) % 2 == 0 else 212
        v += r.randint(-6, 6)
        if x % 16 == 0 or y % 16 == 0:
            v -= 25
        px[x, y] = g(v)
save(im, 'tx_road')

# 舞う粒：花びら・まるい点
im = Image.new('RGBA', (64, 64), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.ellipse((14, 4, 50, 60), fill=(255, 255, 255, 255))
d.polygon([(32, 0), (26, 10), (38, 10)], fill=(0, 0, 0, 0))
im.save(f'{OUT}/tx_petal.png')
im = Image.new('RGBA', (64, 64), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.ellipse((8, 8, 56, 56), fill=(255, 255, 255, 255))
im = im.filter(ImageFilter.GaussianBlur(6))
im.save(f'{OUT}/tx_dot.png')
print('ok')
