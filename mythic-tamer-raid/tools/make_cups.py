"""マイルーム：手に持つのみもの（コーヒーのマグ・ジュースのグラス）を1ドットずつ描く
rbx/assets/home/cup_coffee.png・cup_juice.png（2倍で保存。ゲームでは半分で出す）
使い方: python3 -I tools/make_cups.py
"""
from PIL import Image

PAL = {'.': None, 'O': (58, 38, 40), 'W': (246, 242, 232), 'S': (200, 194, 188), 'C': (96, 56, 30), 'K': (168, 112, 64),
       'G': (230, 70, 80), 'Y': (255, 236, 170), 'J': (250, 160, 50), 'H': (255, 214, 120), 'L': (205, 235, 245)}
COFFEE = [
    '.OOOOOO...',
    '.OCKKCO...',
    '.OWWWWOOO.',
    '.OWWWWO.O.',
    '.OWWWWO.O.',
    '.OSWWSOOO.',
    '.OSSSSO...',
    '..OOOO....',
]
JUICE = [
    '.....G..',
    '....G...',
    '.OOOGOO.',
    '.OYYGYO.',
    '.OJJJJO.',
    '.OJHJJO.',
    '.OJJJJO.',
    '..OJJO..',
    '..OOOO..',
]
for name, rows in (('cup_coffee', COFFEE), ('cup_juice', JUICE)):
    w, h = len(rows[0]), len(rows)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if PAL[ch]:
                im.putpixel((x, y), PAL[ch] + (255,))
    im.resize((w * 2, h * 2), Image.NEAREST).save(f'rbx/assets/home/{name}.png')
    print(name, w * 2, h * 2)
