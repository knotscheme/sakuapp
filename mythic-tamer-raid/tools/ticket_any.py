# 共通ガチャチケット（どのガチャでも使える）のアイコン：神竜祭チケットの赤い部分を青に塗りかえる
from PIL import Image
import colorsys
src = 'rbx/assets/icon/ticket_shinryu.png'
im = Image.open(src).convert('RGBA')
px = im.load()
for y in range(im.height):
    for x in range(im.width):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        # 赤〜赤紫（金・黄は残す）
        if s > 0.25 and (h < 0.06 or h > 0.85):
            h = 0.60
            r2, g2, b2 = colorsys.hsv_to_rgb(h, s * 0.9, min(1, v * 1.08))
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
im.save('rbx/assets/icon/ticket_any.png')
im.save('assets/pixel/item/ticket_any.png')
