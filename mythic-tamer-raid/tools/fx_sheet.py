# 技エフェクトの連番シート（黒背景・8コマ）を1コマずつ切り出して、黒を透明にする
# 使い方：python3 tools/fx_sheet.py assets/fx/raw/fx_hit_fire.jpg  → assets/fx/fx_hit_fire.png（横に並べたコマ）
import sys, os
import numpy as np
from PIL import Image
src = sys.argv[1]
name = os.path.splitext(os.path.basename(src))[0]
im = np.array(Image.open(src).convert('RGB')).astype(np.float32)
# コマの場所：とても暗いマス（黒い四角）を探す。行・列ごとに「暗い画素が多いか」で区切る
dark = im.max(axis=2) < 22  # コマの中の黒（枠のまわりの灰色は 40 以上）
def runs(v, th):
    out, s = [], None
    for i, x in enumerate(v):
        if x > th and s is None: s = i
        if x <= th and s is not None:
            if i - s > 20: out.append((s, i))
            s = None
    if s is not None and len(v) - s > 20: out.append((s, len(v)))
    return out
rows = runs(dark.mean(axis=1), .3)
cells = []
# 列は、全部の段をまとめて見る（明るいコマが1つあっても切れないように）
band = np.concatenate([dark[y0:y1] for y0, y1 in rows], axis=0)
cols = runs(band.mean(axis=0), .3)
# 白い区切り線があるシート：白い行・列で区切る（明るいコマで暗い行が途切れても大丈夫）
def gaps(m, n):
    out, s = [], None
    for i in range(n + 1):
        sep = i == n or m[i]
        if not sep and s is None: s = i
        if sep and s is not None:
            if i - s > 60: out.append((s, i))
            s = None
    return out
wh = im.min(axis=2) > 170
r2 = gaps(wh.mean(axis=1) > .5, wh.shape[0]); c2 = gaps(wh.mean(axis=0) > .5, wh.shape[1])
if len(rows) != 2 or len(cols) != 4:
    if len(r2) == 2 and len(c2) == 4: rows, cols = r2, c2
# 枠線が無いシート（全部黒）は、4列×2段に等分する
if len(rows) != 2 or len(cols) != 4:
    H, W = dark.shape
    rows = [(H * i // 2, H * (i + 1) // 2) for i in range(2)]
    cols = [(W * i // 4, W * (i + 1) // 4) for i in range(4)]
for y0, y1 in rows:
    for x0, x1 in cols:
        cells.append((x0, y0, x1, y1))
print(name, "コマ", len(cells), cells)
# 1コマずつ：黒を透明に（明るさ＝不透明度、色は明るさで割って戻す）。周りの数画素は枠のにじみなので捨てる
fr = []
for x0, y0, x1, y1 in cells:
    c = im[y0 + 3:y1 - 3, x0 + 3:x1 - 3]
    a = c.max(axis=2)
    a = np.clip((a - 18) / (255 - 18), 0, 1)
    rgb = np.where(a[..., None] > 0, c / np.maximum(c.max(axis=2, keepdims=True), 1) * 255, 0)
    # 四角いコマ（ふちまで色が塗られている）は、角が見えないよう外側を丸くぼかす
    edge = np.concatenate([a[:4].ravel(), a[-4:].ravel(), a[:, :4].ravel(), a[:, -4:].ravel()])
    if edge.mean() > .25:
        h, w = a.shape
        yy, xx = np.mgrid[0:h, 0:w]
        r = np.hypot((xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2))
        a = a * np.clip((1 - r) / .45, 0, 1) ** 1.5
    fr.append(np.dstack([rgb, a * 255]).astype(np.uint8))
# コマは正方形に（足りない辺は透明で埋める。伸ばさない）
S = max(max(f.shape[0], f.shape[1]) for f in fr)
out = Image.new('RGBA', (S * len(fr), S))
for i, f in enumerate(fr):
    h, w = f.shape[:2]
    out.paste(Image.fromarray(f, 'RGBA'), (i * S + (S - w) // 2, (S - h) // 2))
os.makedirs('assets/fx', exist_ok=True)
out.save(f'assets/fx/{name}.png')
print('->', f'assets/fx/{name}.png', out.size)
