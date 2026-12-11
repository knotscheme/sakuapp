"""限定キャラのまわりにうかぶ飾り（ハデス＝青い魂、アリス＝光）。rbx/assets/fx/orn_soul.png / orn_light.png
python3 -I tools/make_orn.py"""
from PIL import Image
import math

def soul():
    W, H = 16, 22
    im = Image.new('RGBA', (W, H))
    p = im.load()
    cx = 7.5
    for y in range(H):
        for x in range(W):
            # 下が丸く、上が細くゆらいだ炎の形
            t = y / (H - 1)
            if t > 0.55:
                r = 6.6 * math.sqrt(max(0.0, 1 - ((t - 0.72) / 0.3) ** 2))
            else:
                r = 6.6 * (t / 0.55) ** 1.3
            off = math.sin(t * 5.5) * 1.6 * (1 - t)
            d = abs(x - cx - off)
            if d <= r and r > 0.3:
                k = d / max(r, 0.01)
                if k > 0.78:
                    c = (24, 70, 190, 255)
                elif k > 0.45:
                    c = (60, 150, 255, 255)
                elif k > 0.2 or t < 0.45:
                    c = (140, 215, 255, 255)
                else:
                    c = (235, 250, 255, 255)
                p[x, y] = c
    return im

def light():
    W = 13
    im = Image.new('RGBA', (W, W))
    p = im.load()
    c = 6
    for y in range(W):
        for x in range(W):
            dx, dy = abs(x - c), abs(y - c)
            if (dx == 0 and dy <= 6) or (dy == 0 and dx <= 6):
                p[x, y] = (255, 250, 210, 255) if max(dx, dy) <= 2 else (255, 214, 110, 255)
            elif dx == 1 and dy == 1:
                p[x, y] = (255, 236, 150, 255)
    p[c, c] = (255, 255, 255, 255)
    return im

soul().save('rbx/assets/fx/orn_soul.png')
light().save('rbx/assets/fx/orn_light.png')
print('ok')
