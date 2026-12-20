"""UI シートを 切り分けて 背景を抜く（正方形にせず、ぴったり 切る）。
使い方: python3 -I tools/ui_cut.py   （hero-arena フォルダで）"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
from cut_sheet import cut_array

def grid(path, cols, rows, names, holes=True, maxw=1024):
    a = np.asarray(Image.open(path).convert('RGB'))
    H, W, _ = a.shape
    i = 0
    for r in range(rows):
        for c in range(cols):
            cell = a[r * H // rows:(r + 1) * H // rows, c * W // cols:(c + 1) * W // cols]
            im = cut_array(cell, square=False, holes=holes)
            if im.width > maxw:
                im = im.resize((maxw, round(im.height * maxw / im.width)), Image.LANCZOS)
            im.save(f'art/{names[i]}.png')
            print('cut', names[i], im.size)
            i += 1

grid('art/raw/ui_buttons.png', 2, 3, ['ui_btn_green', 'ui_btn_purple', 'ui_btn_red', 'ui_btn_yellow', 'ui_btn_blue', 'ui_btn_grey'])
grid('art/raw/ui_header.png', 1, 1, ['ui_header'])
grid('art/raw/ui_cards.png', 2, 2, ['ui_card_red', 'ui_card_blue', 'ui_card_yellow', 'ui_card_green'], holes=False)
grid('art/raw/ui_meter.png', 1, 1, ['ui_meter'])
for n, size in (('ui_bg', 512), ('ui_results', 1024)):
    im = Image.open(f'art/raw/{n}.png').convert('RGB')
    im.thumbnail((size, size), Image.LANCZOS)
    im.save(f'art/{n}.png')
    print('copy', n, im.size)
