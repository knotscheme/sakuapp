# 4段×4コマ（16コマ・白い区切り線・黒背景）のシートを、上2段＝<名前>_waza・下2段＝<名前>_ult の8コマずつに分ける
# 使い方：python3 -I tools/fx_sheet16.py assets/fx/raw/fx_sec_noel.jpg [上の名前 下の名前] → assets/fx/fx_sec_noel_waza.png・fx_sec_noel_ult.png（あとは fx_embed.py）
import sys, os
import numpy as np
from PIL import Image
src = sys.argv[1]
name = os.path.splitext(os.path.basename(src))[0]
im = np.array(Image.open(src).convert('RGB')).astype(np.float32)
wh = im.min(axis=2) > 120
def lines(m):
    idx = np.where(m > .5)[0]
    out = []
    for i in idx:
        if not out or i - out[-1][-1] > 8:  # 2本の線が近くに並んでいるシートは1本とみなす
            out.append([i])
        else:
            out[-1].append(i)
    return [(g[0], g[-1]) for g in out]
def edges(ls, n):
    # 外わくの線が無いシートは、画像のはしを線の代わりにする
    if not ls or ls[0][0] > 10:
        ls = [(-1, -1)] + ls
    if ls[-1][1] < n - 11:
        ls = ls + [(n, n)]
    return ls
ys, xs = edges(lines(wh.mean(axis=1)), wh.shape[0]), edges(lines(wh.mean(axis=0)), wh.shape[1])
assert len(ys) == 5 and len(xs) == 5, (ys, xs)
cells = [(xs[c][1] + 1, ys[r][1] + 1, xs[c + 1][0], ys[r + 1][0]) for r in range(4) for c in range(4)]
fr = []
for x0, y0, x1, y1 in cells:
    c = im[y0 + 4:y1 - 4, x0 + 4:x1 - 4]
    a = np.clip((c.max(axis=2) - 18) / (255 - 18), 0, 1)
    rgb = np.where(a[..., None] > 0, c / np.maximum(c.max(axis=2, keepdims=True), 1) * 255, 0)
    # ふちまで光がとどいているコマは、外側をまるくぼかして四角が見えないように
    h, w = a.shape
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2))
    a = a * np.clip((1.02 - r) / .25, 0, 1)
    fr.append(np.dstack([rgb, a * 255]).astype(np.uint8))
S = max(max(f.shape[:2]) for f in fr)
names = sys.argv[2:4] if len(sys.argv) >= 4 else [name + '_waza', name + '_ult']
for part, sl in ((names[0], fr[:8]), (names[1], fr[8:])):
    out = Image.new('RGBA', (S * 8, S))
    for i, f in enumerate(sl):
        h, w = f.shape[:2]
        out.paste(Image.fromarray(f, 'RGBA'), (i * S + (S - w) // 2, (S - h) // 2))
    out.save(f'assets/fx/{part}.png')
    print('->', f'assets/fx/{part}.png', out.size)
