"""顔ハメパネル（assets/raw/photopanel.jpg）を切り出す → assets/pixel/misc/photopanel.png
- まわりのマゼンタを消し、顔の穴（水色）を透明にする
- 幅 W にちぢめ（NEAREST）、穴の中心と大きさを表示する（クライアントの PHOTO.holes に使う）
使い方: python3 -I tools/photopanel_cut.py
"""
from PIL import Image
from collections import deque

W = 400
im = Image.open('assets/raw/photopanel.jpg').convert('RGB')
w, h = im.size
px = im.load()
mag = [[False] * w for _ in range(h)]
cy = [[False] * w for _ in range(h)]
for y in range(h):
    for x in range(w):
        r, g, b = px[x, y]
        mag[y][x] = r > 170 and b > 150 and g < 120
        cy[y][x] = g > 170 and b > 170 and r < 140
# マゼンタはふちからつながっている所だけ
bg = [[False] * w for _ in range(h)]
q = deque()
for x in range(w):
    for y in (0, h - 1):
        if mag[y][x]:
            bg[y][x] = True; q.append((x, y))
for y in range(h):
    for x in (0, w - 1):
        if mag[y][x] and not bg[y][x]:
            bg[y][x] = True; q.append((x, y))
while q:
    x, y = q.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx]:
            r, g, b = px[nx, ny]
            if r > 140 and b > 120 and g < 140:  # にじみも
                bg[ny][nx] = True; q.append((nx, ny))
# 水色の穴（大きなかたまり）
seen = [[False] * w for _ in range(h)]
holes = []
hole = [[False] * w for _ in range(h)]
for y in range(h):
    for x in range(w):
        if cy[y][x] and not seen[y][x]:
            comp = []; q = deque([(x, y)]); seen[y][x] = True
            while q:
                a, b2 = q.popleft(); comp.append((a, b2))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = a + dx, b2 + dy
                    if 0 <= nx < w and 0 <= ny < h and cy[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True; q.append((nx, ny))
            if len(comp) > 2000:
                xs = [c[0] for c in comp]; ys = [c[1] for c in comp]
                holes.append((min(xs), min(ys), max(xs), max(ys)))
                for a, b2 in comp:
                    hole[b2][a] = True
# 穴のふちのにじみ（水色っぽい）も、穴のまわり2pxは消す
out = Image.new('RGBA', (w, h))
op = out.load()
for y in range(h):
    for x in range(w):
        t = bg[y][x] or hole[y][x]
        if not t:
            r, g, b = px[x, y]
            if g > 150 and b > 150 and r < 170:
                for dx in range(-3, 4):
                    for dy in range(-3, 4):
                        if 0 <= x + dx < w and 0 <= y + dy < h and hole[y + dy][x + dx]:
                            t = True
        op[x, y] = (0, 0, 0, 0) if t else (*px[x, y], 255)
bb = out.getbbox()
out = out.crop(bb)
k = W / out.width
out = out.resize((W, round(out.height * k)), Image.NEAREST)
a = out.getchannel('A').point(lambda v: 255 if v >= 128 else 0)
out.putalpha(a)
out.save('assets/pixel/misc/photopanel.png')
holes.sort()
print('size', out.size)
for x0, y0, x1, y1 in holes:
    print('hole', round(((x0 + x1) / 2 - bb[0]) * k), round(((y0 + y1) / 2 - bb[1]) * k), 'w', round((x1 - x0) * k), 'h', round((y1 - y0) * k))
