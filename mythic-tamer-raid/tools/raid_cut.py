"""レイドの絵を切り抜く：assets/raw/raid/*.jpg（マゼンタ背景）→ assets/pixel/raid/*.png
マゼンタと混ざった色（太陽の神獣の光の輪など）は、マゼンタを差し引いて半透明にもどす（色のまざりを取る）。
ボス：幅 W にそろえる。門：幅 300。背景（bg）：1024 幅に縮めるだけ。
使い方: python3 -I tools/raid_cut.py
"""
import numpy as np
from PIL import Image

SRC, DST = 'assets/raw/raid', 'assets/pixel/raid'
BOSS_W = 500


def unmix(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    # 背景の色：四すみの平均
    M = np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0)
    M = np.clip(M, 1, 254)
    # マゼンタらしさ：R と B の小さい方 − G（背景は 200 くらい、ふつうの色はマイナス〜小さい）
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    out = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    im = Image.fromarray(out, 'RGBA')
    # 小さなゴミ（はなれた点）を消す：ほとんど透明は透明に
    px = np.asarray(im).copy()
    px[px[..., 3] < 24] = 0
    im = Image.fromarray(px, 'RGBA')
    return im.crop(im.getbbox())


for k in ['sun', 'moon', 'lava', 'sea', 'tree', 'gold']:
    im = unmix(f'{SRC}/{k}.jpg')
    if k == 'sun':
        # 光の輪がマゼンタにそまってピンクになるので、ピンク〜紫の色を金色に変える
        hsv = np.asarray(im.convert('RGB').convert('HSV')).copy()
        hue = hsv[..., 0].astype(int)
        pink = (hue > 190) & (hue < 250)
        hsv[..., 0] = np.where(pink, 28, hsv[..., 0])
        rgb = np.asarray(Image.fromarray(hsv, 'HSV').convert('RGB'))
        im = Image.fromarray(np.dstack([rgb, np.asarray(im)[..., 3]]), 'RGBA')
    h = round(im.height * BOSS_W / im.width)
    im = im.resize((BOSS_W, h), Image.LANCZOS)
    if k == 'sun':
        # 太陽の神獣だけ腰まで描かれているので、ほかのボスと同じくらい（胸から上）になるように下を切る
        im = im.crop((0, 0, BOSS_W, round(BOSS_W * 0.74)))
    im.save(f'{DST}/{k}.png')
    print(k, im.size)
g = unmix(f'{SRC}/gate.jpg')
g = g.resize((300, round(g.height * 300 / g.width)), Image.LANCZOS)
px = np.asarray(g).copy()
px[..., 3] = np.where(px[..., 3] > 110, 255, 0)  # 門は不透明にそろえる（街の建物と同じ）
Image.fromarray(px, 'RGBA').save(f'{DST}/gate.png')
print('gate', g.size)
bg = Image.open(f'{SRC}/bg.jpg').convert('RGB')
bg = bg.resize((1024, round(bg.height * 1024 / bg.width)), Image.LANCZOS)
bg.save(f'{DST}/bg.png')
print('bg', bg.size)

# 手前の床のふち（fg）：奈落と床のさかい目から下の床だけを切り抜く。ボスの前に重ねて、奈落から上半身を出しているように見せる
# 背景の絵の x=290〜734・y=200〜340 だけ（ボスのまわり）。ゲームでは背景と同じ 1.5 倍で、(-768+290*1.5, -455+200*1.5) に置く
from scipy.ndimage import median_filter
FX0, FY0, FX1, FY1 = 290, 200, 734, 340
px = np.asarray(bg).astype(int)
r, g_, b = px[..., 0], px[..., 1], px[..., 2]
aby = (b > g_ + 12) & (b >= r - 5) & (np.maximum(np.maximum(r, g_), b) < 175)  # 奈落（紫・暗い青）
edge = np.full(px.shape[1], float(FY1))
for x in range(FX0, FX1):
    col = aby[150:FY1, x]
    idx = np.where(col)[0]
    if len(idx) == 0:
        continue
    for i in range(idx[-1], len(col) - 6):
        if not col[i:i + 6].any():
            edge[x] = 150 + i
            break
edge = median_filter(edge, size=9)
fg = np.zeros((FY1 - FY0, FX1 - FX0, 4), np.uint8)
fg[..., :3] = px[FY0:FY1, FX0:FX1].astype(np.uint8)
for x in range(FX0, FX1):
    fg[int(max(edge[x], FY0)) - FY0:, x - FX0, 3] = 255
Image.fromarray(fg, 'RGBA').save(f'{DST}/fg.png')
print('fg', fg.shape[1], fg.shape[0])
