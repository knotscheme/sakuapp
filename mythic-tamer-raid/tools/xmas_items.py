# クリスマス更新の絵（ダイヤのパック・ガチャチケット・ガチャの背景）を、ゲームで使う形にする
# 使い方：python3 -I tools/xmas_items.py
# - assets/raw/gem_packs.jpg → assets/pixel/item/gp_1〜gp_6.png（64×64 のドット絵。同じ縮小率なので小さいパックは小さい）
# - assets/raw/ticket_xmas.jpg → assets/pixel/item/ticket_xmas.png（48×48）
# - assets/raw/gacha_xmas_bg.jpg → assets/class/gacha_xmas_bg.png（横1024。イラストのまま）
# どれも rbx/assets/icon にも写す（Roblox のアイコン）
import subprocess, sys, shutil
from PIL import Image
run = lambda *a: subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', *a], check=True, capture_output=True)
ids = [f'gp_{i}' for i in range(1, 7)]
run('assets/raw/gem_packs.jpg', 'assets/pixel/item', *ids, '--nodeco', '--canvas', '64')
run('assets/raw/ticket_xmas.jpg', 'assets/pixel/item', 'ticket_xmas', '--nodeco', '--canvas', '48')
for k in ids + ['ticket_xmas']:
    shutil.copy(f'assets/pixel/item/{k}.png', f'rbx/assets/icon/{k}.png')
im = Image.open('assets/raw/gacha_xmas_bg.jpg').convert('RGB')
im.resize((1024, round(im.height * 1024 / im.width)), Image.LANCZOS).save('assets/class/gacha_xmas_bg.png')
print('ok')
# 試作版（prototype/index.html）にガチャの背景を埋め込む：/*GBG*/window.GACHA_BG='...';/*GBG_END*/
import base64, io
b = io.BytesIO()
im.resize((960, round(im.height * 960 / im.width)), Image.LANCZOS).save(b, 'WEBP', quality=78)
p = 'prototype/index.html'
s = open(p).read()
tag = "/*GBG*/window.GACHA_BG='data:image/webp;base64," + base64.b64encode(b.getvalue()).decode() + "';/*GBG_END*/"
if '/*GBG*/' in s:
    s = s[:s.index('/*GBG*/')] + tag + s[s.index('/*GBG_END*/') + 11:]
else:
    s = s.replace('function openGacha(){', tag + '\nfunction openGacha(){', 1)
open(p, 'w').write(s)
print('GACHA_BG', len(b.getvalue()) // 1024, 'KB')
