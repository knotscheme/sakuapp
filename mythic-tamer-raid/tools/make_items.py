"""アイテム（エサ・お金・魔導書・メニューのアイコン）のシートを、正方形のアイコンのドット絵に変換するスクリプト。
tools/pixelize_monsters.py で変換したあと、余白を切り落として正方形の中央に置く（どのアイコンも枠いっぱいに見えるように）。
2段のシート（魔導書10冊）は上下に切り分けてから変換する。

使い方: python3 -I tools/make_items.py   （assets/raw の各シート → assets/pixel/item/）
"""
import os, glob, subprocess, sys
from PIL import Image

R, O, TMP = 'assets/raw', 'assets/pixel/item', '/tmp/mtr_items'
os.makedirs(TMP, exist_ok=True)
os.makedirs(O, exist_ok=True)
# (シート, y範囲[0〜1] または None, 名前…)  名前が _ で始まるものは使わない（捨てる）
JOBS = [
    ('items_a', None, ['normal', 'good', 'super', '_x1', '_x2']),
    ('items_b', None, ['_x3', '_x4', '_x5', 'coin', 'gem']),
    ('items_elem', None, ['elem_Fire', 'elem_Water', 'elem_Grass', 'elem_Light', 'elem_Dark']),
    ('books', (0, .5), ['bk_novice', 'bk_beast', 'bk_wind', 'bk_star', 'bk_fire']),
    ('books', (.5, 1), ['bk_water', 'bk_grass', 'bk_light', 'bk_dark', 'bk_sage']),
    ('icons_a', None, ['sword', 'shield', 'hammer', 'scissor', 'shirt']),
    ('icons_b', None, ['mirror', 'paw', 'bag', 'flag', 'swirl']),
]
for sheet, yr, names in JOBS:
    src = f'{R}/{sheet}.jpg'
    if yr:
        im = Image.open(src)
        src = f'{TMP}/{sheet}_{names[0]}.png'
        im.crop((0, int(yr[0] * im.height), im.width, int(yr[1] * im.height))).save(src)
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', src, TMP, *names, '--nodeco', '--shadow', '--canvas', '56'], check=True)
    for n in names:
        if n.startswith('_'):
            continue
        im = Image.open(f'{TMP}/{n}.png').convert('RGBA')
        im = im.crop(im.getbbox())
        s = max(im.size) + 2
        q = Image.new('RGBA', (s, s))
        q.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
        q.save(f'{O}/{n}.png')
