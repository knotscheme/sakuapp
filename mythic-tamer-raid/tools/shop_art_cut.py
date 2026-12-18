# ショップの素材：背景（assets/raw/shop_bg.jpg の黒いふちを切る）・リボン3本とスタンプ（shop_ribbons.jpg）・店員（shop_girl.jpg）
#  → assets/class/shop_bg.png（GachaBg/shop）・assets/class/shop_girl.png（GachaBg/girl）・rbx/assets/icon/rib_red|rib_gold|rib_purple|stamp_done.png
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, 'tools')
from store_art_cut import cut, fit
# 背景：まわりの黒いふちを除く
bg = Image.open('assets/raw/shop_bg.jpg').convert('RGB')
a = np.array(bg).astype(int).sum(-1)
rows = np.where((a > 60).mean(1) > 0.5)[0]
cols = np.where((a > 60).mean(0) > 0.5)[0]
bg = bg.crop((cols[0] + 4, rows[0] + 4, cols[-1] - 4, rows[-1] - 4))
bg.resize((1024, round(1024 * bg.height / bg.width)), Image.LANCZOS).save('assets/class/shop_bg.png')
# 店員
g = cut('assets/raw/shop_girl.jpg')
fit(g, 400, 400).save('assets/class/shop_girl.png')
# リボンとスタンプ：左上・右上・左下・右下の4つに分けて、それぞれ切り抜く
full = Image.open('assets/raw/shop_ribbons.jpg').convert('RGB')
W, H = full.size
names = ['rib_red', 'rib_gold', 'rib_purple', 'stamp_done']
for k, n in enumerate(names):
    x0, y0 = (k % 2) * W // 2, (k // 2) * H // 2
    full.crop((x0, y0, x0 + W // 2, y0 + H // 2)).save('/tmp/_part.png')
    im = cut('/tmp/_part.png')
    fit(im, 200 if n != 'stamp_done' else 96, 96).save('rbx/assets/icon/%s.png' % n)
    print(n, im.size)
