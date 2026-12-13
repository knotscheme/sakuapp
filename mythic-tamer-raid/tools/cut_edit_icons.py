"""白い線のアイコン（マゼンタの背景）→ rbx/assets/icon/<名前>.png（64×64・白＋透明）
1枚目：模様替えの操作8こ（edit_icons.jpg）／2枚目：省エネ（eco_icons.jpg）
使い方: python3 -I tools/cut_edit_icons.py"""
from PIL import Image
import numpy as np
SETS = [
    ('assets/raw/home/edit_icons.jpg', ['ed_undo', 'ed_flip', 'ed_store', 'ed_ok', 'ed_move', 'ed_zoom', 'ed_save', 'ed_close'], 176),
    ('assets/raw/home/eco_icons.jpg', ['eco_moon', 'eco_arrow'], None),
]
for path, names, fixed in SETS:
    im = np.asarray(Image.open(path).convert('RGB')).astype(int)
    a = np.clip((im[:, :, 1] - 40) * 255 / 200, 0, 255)  # マゼンタ(G=0) → 白(G=255)
    cols = np.where((a > 128).any(axis=0))[0]
    groups, s0 = [], cols[0]
    for p, c in zip(cols, cols[1:]):
        if c - p > 20:
            groups.append((s0, p)); s0 = c
    groups.append((s0, cols[-1]))
    assert len(groups) == len(names), groups
    boxes = []
    for x0, x1 in groups:
        rows = np.where((a[:, x0:x1 + 1] > 128).any(axis=1))[0]
        boxes.append((x0, x1, rows[0], rows[-1]))
    # みんな同じ倍率（線の太さをそろえる）
    s = fixed or max(max(x1 - x0, y1 - y0) for x0, x1, y0, y1 in boxes) + 24
    for n, (x0, x1, y0, y1) in zip(names, boxes):
        cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
        box = (cx - s // 2, cy - s // 2, cx - s // 2 + s, cy - s // 2 + s)
        al = Image.fromarray(a.astype('uint8')).crop(box).resize((64, 64), Image.LANCZOS)
        out = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); out.putalpha(al)
        out.save(f'rbx/assets/icon/{n}.png'); print(n, s)
