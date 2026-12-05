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
