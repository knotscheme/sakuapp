"""街の道のテクスチャ（assets/pixel/ground/town_r.png、96×96で継ぎ目なし）をコードで描く。
AIの絵は焦げ茶の石の粒が多くて「汚い」ように見えたので、明るい砂の道に小さな白っぽい小石を少しだけ置く。"""
import random
from PIL import Image
N = 96
rnd = random.Random(7)
H = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
BASE, DK, LT = H('#e8d4a0'), H('#e0ca92'), H('#efdeb0')
im = Image.new('RGB', (N, N), BASE)
px = im.load()
# うすいむら（大きめのやわらかい斑点。色の差は小さく）
for _ in range(26):
    cx, cy, r = rnd.randrange(N), rnd.randrange(N), rnd.randint(3, 7)
    c = DK if rnd.random() < 0.5 else LT
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + (y * 1.4) ** 2 <= r * r and rnd.random() < 0.85:
                px[(cx + x) % N, (cy + y) % N] = c
# 砂の点
for _ in range(110):
    x, y = rnd.randrange(N), rnd.randrange(N)
    px[x, y] = H('#d8c088') if rnd.random() < 0.5 else H('#f6e8c4')
# 小石（2〜4pxの丸。上が明るく、下に1pxの影）
STONES = [(H('#f8eed6'), H('#e4d4b0'), H('#c8b07a')), (H('#e6e0d2'), H('#cfc6b2'), H('#b8a37a')), (H('#f2e0b8'), H('#dcc596'), H('#c4aa74'))]
placed = []
while len(placed) < 14:
    cx, cy = rnd.randrange(N), rnd.randrange(N)
    if any(min(abs(cx - a), N - abs(cx - a)) < 12 and min(abs(cy - b), N - abs(cy - b)) < 12 for a, b in placed):
        continue
    placed.append((cx, cy))
    w, h = rnd.choice([(2, 2), (3, 2), (4, 3), (3, 3)])
    hi, mid, sh = rnd.choice(STONES)
    for y in range(h):
        for x in range(w):
            if (x in (0, w - 1) and y in (0, h - 1)) and w > 2 and h > 2:
                continue
            px[(cx + x) % N, (cy + y) % N] = hi if y == 0 else mid
    for x in range(w):
        if not (x in (0, w - 1) and w > 2):
            px[(cx + x) % N, (cy + h) % N] = sh
im.save('assets/pixel/ground/town_r.png')
