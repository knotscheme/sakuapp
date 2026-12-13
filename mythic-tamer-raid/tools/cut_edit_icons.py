"""模様替えの操作アイコン（白い線のアイコン8こ・マゼンタの背景）→ rbx/assets/icon/ed_*.png（64×64・白＋透明）
使い方: python3 -I tools/cut_edit_icons.py"""
from PIL import Image
import numpy as np
NAMES = ['ed_undo', 'ed_flip', 'ed_store', 'ed_ok', 'ed_move', 'ed_zoom', 'ed_save', 'ed_close']
im = np.asarray(Image.open('assets/raw/home/edit_icons.jpg').convert('RGB')).astype(int)
a = np.clip((im[:, :, 1] - 40) * 255 / 200, 0, 255)  # マゼンタ(G=0) → 白(G=255)
cols = np.where((a > 128).any(axis=0))[0]
groups, s = [], cols[0]
for p, c in zip(cols, cols[1:]):
    if c - p > 20:
        groups.append((s, p)); s = c
groups.append((s, cols[-1]))
assert len(groups) == 8, groups
for n, (x0, x1) in zip(NAMES, groups):
    sub = a[:, x0:x1 + 1]
    rows = np.where((sub > 128).any(axis=1))[0]
    y0, y1 = rows[0], rows[-1]
    s = 176  # みんな同じ倍率（線の太さをそろえる）
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    box = (cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)
    al = Image.fromarray(a.astype('uint8')).crop(box).resize((64, 64), Image.LANCZOS)
    out = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); out.putalpha(al)
    out.save(f'rbx/assets/icon/{n}.png'); print(n, s)
