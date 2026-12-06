"""雪合戦の雪玉のドット絵（14×14）→ assets/pixel/misc/snowball.png
使い方: python3 -I tools/snowball_make.py
"""
from PIL import Image

N = 14
OUT = (44, 52, 78, 255)
im = Image.new('RGBA', (N, N))
c = (N - 1) / 2
for y in range(N):
    for x in range(N):
        d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
        if d <= 6.2:
            if d > 5.2:
                col = OUT
            else:
                # 左上が明るい・右下が青い影
                t = ((x - c) + (y - c)) / 10
                if t > 0.35:
                    col = (170, 200, 236, 255)
                elif t > 0.05:
                    col = (214, 230, 250, 255)
                else:
                    col = (255, 255, 255, 255)
            im.putpixel((x, y), col)
for p in ((4, 4), (5, 4), (4, 5)):
    im.putpixel(p, (255, 255, 255, 255))
im.save('assets/pixel/misc/snowball.png')
print('ok')
