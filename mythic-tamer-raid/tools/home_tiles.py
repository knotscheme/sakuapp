# マイルームの壁紙・床の仮タイル（64×64・ドット絵ふう）。正式な絵（プロンプト⑤）が来たら差しかえる
from PIL import Image, ImageDraw
import random
OUT = 'rbx/assets/home/'
def tile(): return Image.new('RGBA', (64, 64))
def c(h): return tuple(int(h[i:i+2], 16) for i in (1, 3, 5)) + (255,)
def noise(im, amt, seed):
    r = random.Random(seed); px = im.load()
    for y in range(64):
        for x in range(64):
            if r.random() < 0.08:
                p = px[x, y]; d = r.randint(-amt, amt)
                px[x, y] = tuple(max(0, min(255, v + d)) for v in p[:3]) + (255,)
    return im
W = {}
# 1 クリーム（ふつう）
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#f3e6c8')); noise(im, 8, 1)
for x in (0, 32): d.line((x, 0, x, 63), c('#e8d6b0'))
W['wall_1'] = im
# 2 ストライプ（水色）
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#cfe6f2'))
for x in range(0, 64, 16): d.rectangle((x, 0, x + 5, 63), c('#b3d4e8'))
W['wall_2'] = noise(im, 6, 2)
# 3 水玉（ピンク）
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#f8d8e0'))
for (x, y) in ((8, 8), (40, 8), (24, 40), (56, 40)): d.ellipse((x - 4, y - 4, x + 4, y + 4), c('#f0b4c4'))
W['wall_3'] = im
# 4 木の板（茶）
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#a8744a'))
for x in range(0, 64, 16): d.line((x, 0, x, 63), c('#7a5032')); d.line((x + 1, 0, x + 1, 63), c('#c08a5a'))
W['wall_4'] = noise(im, 12, 4)
# 5 れんが
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#e8e0d4'))
for row in range(4):
    y = row * 16; off = 0 if row % 2 == 0 else 16
    for x in range(-32, 64, 32): d.rectangle((x + off + 1, y + 1, x + off + 30, y + 14), c('#b5583e'))
W['wall_5'] = noise(im, 14, 5)
# 6 夜空（紺に星）
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#26305e'))
for (x, y) in ((6, 10), (30, 4), (50, 22), (18, 36), (44, 50), (8, 56)): d.point((x, y), c('#fff3a0')); d.point((x + 1, y), c('#fff3a0'))
d.rectangle((30, 30, 32, 32), c('#ffffff'))
W['wall_6'] = im
# 床 1 木のフローリング
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#c9935e'))
for y in range(0, 64, 16):
    d.line((0, y, 63, y), c('#93643a'))
    off = 0 if (y // 16) % 2 == 0 else 32
    d.line((off + 20, y, off + 20, y + 15), c('#a87444'))
W['floor_1'] = noise(im, 10, 11)
# 2 白黒チェック
im = tile(); d = ImageDraw.Draw(im)
for y in range(2):
    for x in range(2): d.rectangle((x * 32, y * 32, x * 32 + 31, y * 32 + 31), c('#f2f2f0') if (x + y) % 2 == 0 else c('#3c3f4a'))
W['floor_2'] = im
# 3 赤いじゅうたん
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#b23a3a'))
for (x, y) in ((16, 16), (48, 48)): d.polygon(((x, y - 5), (x + 5, y), (x, y + 5), (x - 5, y)), c('#e0b050'))
W['floor_3'] = noise(im, 10, 13)
# 4 石だたみ
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#8f939c'))
for (x0, y0, x1, y1) in ((1, 1, 30, 20), (33, 1, 62, 26), (1, 23, 22, 46), (25, 29, 62, 46), (1, 49, 38, 62), (41, 49, 62, 62)): d.rectangle((x0, y0, x1, y1), c('#b0b4bc'))
W['floor_4'] = noise(im, 12, 14)
# 5 たたみ
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#c8c47a'))
for y in range(0, 64, 3): d.line((0, y, 63, y), c('#b8b468'))
d.rectangle((0, 0, 63, 3), c('#3c5a3c')); d.rectangle((0, 32, 63, 35), c('#3c5a3c'))
W['floor_5'] = im
# 6 水色のタイル
im = tile(); d = ImageDraw.Draw(im); d.rectangle((0, 0, 63, 63), c('#9fd8e8'))
for v in (0, 16, 32, 48): d.line((v, 0, v, 63), c('#ffffff')); d.line((0, v, 63, v), c('#ffffff'))
W['floor_6'] = im
for k, im in W.items(): im.save(OUT + k + '.png')
print('ok', len(W))
