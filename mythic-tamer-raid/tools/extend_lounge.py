# ラウンジの背景（assets/raw/home/lounge.jpg 1344×756）を左右に広げる：なにもない壁と床の帯（x=1068〜1135）をくり返して入れ、柱（ランプつき）をところどころに立てる
from PIL import Image
import sys
src = Image.open('assets/raw/home/lounge.jpg').convert('RGB')
STRIP = (1068, 1135)          # 柱・植木のない帯（床の寄せ木2マスぶん）
BEAM = (1029, 1062, 0, 372)   # 右の柱（ランプつき）：壁の部分だけ
L_AT, R_AT = 332, 1068        # 左は柱と絵のあいだ、右は柱のすぐ右に入れる
NL, NR = int(sys.argv[1]) if len(sys.argv) > 1 else 6, int(sys.argv[2]) if len(sys.argv) > 2 else 9
sw = STRIP[1] - STRIP[0]
strip = src.crop((STRIP[0], 0, STRIP[1], src.height))
# 壁の上のほうは、すじかい（ななめの木）がかからない帯（x=1150〜）から
WALL_X, WALL_Y = 1150, 372
strip.paste(src.crop((WALL_X, 0, WALL_X + STRIP[1] - STRIP[0], WALL_Y)), (0, 0))
beam = src.crop((BEAM[0], BEAM[2], BEAM[1], BEAM[3]))
W = src.width + sw * (NL + NR)
out = Image.new('RGB', (W, src.height))
x = 0
out.paste(src.crop((0, 0, L_AT, src.height)), (0, 0)); x = L_AT
lx0 = x
for i in range(NL):
    out.paste(strip, (x, 0)); x += sw
lx1 = x
out.paste(src.crop((L_AT, 0, R_AT, src.height)), (x, 0)); x += R_AT - L_AT
rx0 = x
for i in range(NR):
    out.paste(strip, (x, 0)); x += sw
rx1 = x
out.paste(src.crop((R_AT, 0, src.width, src.height)), (x, 0))
# 柱：入れた帯の中に等間隔
for a, b in ((lx0, lx1), (rx0, rx1)):
    n = max(1, round((b - a) / 260))
    for k in range(1, n + 1):
        cx = a + (b - a) * k / (n + 1)
        out.paste(beam, (int(cx - beam.width / 2), BEAM[2]))
out.save('assets/pixel/misc/lounge_bg.png')
print(W, src.height, 'left', lx0, lx1, 'right', rx0, rx1)
