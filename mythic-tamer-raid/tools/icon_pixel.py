# Roblox のアイコン（512×512）：ドット絵のバハムートだけ。128×128 で描いて 4倍（ぼかさない）
import math
from PIL import Image
N = 128
d = Image.open('assets/pixel/mon/bahamut.png').convert('RGBA')
d = d.crop(d.getbbox())
# 元の大きさのまま（ドットをくずさない）
# 背景：中心から外へ、色を段々に（ドットらしく階段状）
C = [(255, 214, 110), (255, 160, 60), (226, 88, 70), (150, 40, 90), (70, 20, 80), (34, 12, 54)]
bg = Image.new('RGBA', (N, N))
px = bg.load()
cx, cy = N / 2, N / 2 - 4
for y in range(N):
    for x in range(N):
        r = math.hypot(x + .5 - cx, y + .5 - cy) / (N * .72)
        # 2×2 の市松でまぜて段差をやわらげる
        r += (0.035 if (x // 2 + y // 2) % 2 else 0)
        px[x, y] = C[min(len(C) - 1, int(r * len(C)))] + (255,)
# 竜のふち（1ドットの明るい縁どり）
a = d.split()[3]
rim = Image.new('RGBA', (d.width + 4, d.height + 4))
for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
    m = Image.new('RGBA', d.size, (255, 240, 190, 255))
    rim.paste(m, (2 + ox, 2 + oy), a)
x0, y0 = (N - d.width) // 2, (N - d.height) // 2 + 4
bg.alpha_composite(rim, (x0 - 2, y0 - 2))
bg.alpha_composite(d, (x0, y0))
bg.resize((512, 512), Image.NEAREST).save('rbx/thumbs/0_icon.png')
