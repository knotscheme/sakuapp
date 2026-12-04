# Roblox のアイコン（512×512）：レトロなドット絵。ゲームのアバター（試作の drawAv で描いた初期の見た目 assets/class/icon_avatar.png）を
# 真ん中にぽつんと置き、となりにスライム。128×128 で描いて 4倍（ぼかさない）
from PIL import Image, ImageDraw
N = 128
av = Image.open('assets/class/icon_avatar.png').convert('RGBA')
av = av.crop(av.getbbox())
sl = Image.open('assets/pixel/mon/slime_Grass.png').convert('RGBA')
sl = sl.crop(sl.getbbox())
bg = Image.new('RGBA', (N, N))
px = bg.load()
# 空：上から下へ 4段の色。段の境目は市松でまぜる（レトロゲームのグラデーション）
C = [(120, 196, 255), (150, 212, 255), (186, 228, 255), (222, 244, 255)]
for y in range(N):
    for x in range(N):
        t = y / N * len(C)
        i = int(t)
        if (t - i) > .75 and (x + y) % 2 and i + 1 < len(C):
            i += 1
        px[x, y] = C[min(i, len(C) - 1)] + (255,)
g = ImageDraw.Draw(bg)
GY = 112  # 足もと
# 草の地面（上の縁はぎざぎざ）
g.rectangle((0, GY, N, N), fill=(96, 184, 72))
g.rectangle((0, GY + 6, N, N), fill=(70, 150, 56))
for x in range(0, N, 4):
    g.rectangle((x, GY - 1 - (x // 4) % 2, x + 1, GY), fill=(96, 184, 72))
# 雲（ドット）
def cloud(x, y):
    for dx, dy, w, h in ((0, 3, 18, 5), (4, 0, 8, 4), (10, 1, 6, 3)):
        g.rectangle((x + dx, y + dy, x + dx + w - 1, y + dy + h - 1), fill=(255, 255, 255))
cloud(8, 14)
cloud(98, 30)
# 影（だ円）
def shadow(cx, w):
    g.ellipse((cx - w // 2, GY - 2, cx + w // 2, GY + 3), fill=(50, 110, 40))
x0 = (N - (av.width + 4 + sl.width)) // 2
shadow(x0 + av.width // 2, av.width - 10)
shadow(x0 + av.width + 4 + sl.width // 2, sl.width - 4)
bg.alpha_composite(av, (x0, GY + 1 - av.height))
bg.alpha_composite(sl, (x0 + av.width + 4, GY + 1 - sl.height))
# きらきら（十字の4ドット）
for x, y in ((24, 44), (104, 60), (16, 80)):
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        px[x + dx, y + dy] = (255, 255, 255, 255)
bg.resize((512, 512), Image.NEAREST).save('rbx/thumbs/0_icon.png')
