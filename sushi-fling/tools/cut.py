"""raw の画像から背景のマゼンタをぬいて、1つずつ切り出す → assets/out/*.png
使い方: python3 -I tools/cut.py （sushi-fling フォルダで）"""
import os
from PIL import Image
import numpy as np

OUT = 'assets/out'
os.makedirs(OUT, exist_ok=True)


def key(im):
    a = np.asarray(im.convert('RGB')).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g  # マゼンタらしさ
    hue_ok = (np.abs(r - b) < 90)
    k = np.clip((m - 70) / 110, 0, 1) * hue_ok
    alpha = 1 - k
    # ふちのマゼンタのにじみを消す
    spill = np.clip(np.minimum(r, b) - g, 0, None) * (1 - alpha)
    r2 = r - spill * 0.8
    b2 = b - spill * 0.8
    out = np.dstack([np.clip(r2, 0, 255), g, np.clip(b2, 0, 255), alpha * 255]).astype(np.uint8)
    out[alpha < 0.08] = 0
    return Image.fromarray(out, 'RGBA')


def bbox(im):
    a = np.asarray(im)[..., 3]
    ys, xs = np.where(a > 20)
    return (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1) if len(xs) else None


# 顔：4x2。まばたきで入れかえるので、全部同じ切り取り枠にする
f = key(Image.open('assets/raw/faces.png'))
W, H = f.size
cw, ch = W // 4, H // 2
cells = [f.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)) for r in range(2) for c in range(4)]
boxes = [bbox(c) for c in cells]
x0 = min(b[0] for b in boxes) - 6
y0 = min(b[1] for b in boxes) - 6
x1 = max(b[2] for b in boxes) + 6
y1 = max(b[3] for b in boxes) + 6
for i, c in enumerate(cells):
    c.crop((x0, y0, x1, y1)).save(f'{OUT}/face{i + 1}.png')
print('face box', x1 - x0, y1 - y0)

# 顔 B（点の目）：同じ 4x2・同じ切り取りかた
fb = key(Image.open('assets/raw/faces_b.png'))
W, H = fb.size
cw, ch = W // 4, H // 2
cells = [fb.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)) for r in range(2) for c in range(4)]
# 絵の はしに 白い線が あるので、ふつうの顔と 同じ 切り取り枠を つかう（大きさも そろう）
for i, c in enumerate(cells):
    c.crop((x0, y0, x1, y1)).save(f'{OUT}/faceb{i + 1}.png')

# 画面の素材：4x3
NAMES = ['btnThrow', 'btnWasabi', 'icCoin', 'icArm', 'pnWood', 'pnGauge', 'pnNoren', 'ribbon', 'icTrophy', 'icPin', 'fxSpark', 'fxSplash']
u = key(Image.open('assets/raw/ui.png'))
W, H = u.size
cw, ch = W // 4, H // 3
for i, n in enumerate(NAMES):
    r, c = divmod(i, 4)
    cell = u.crop((c * cw + 6, r * ch + 6, (c + 1) * cw - 6, (r + 1) * ch - 6))
    b = bbox(cell)
    cell = cell.crop((max(0, b[0] - 4), max(0, b[1] - 4), min(cell.width, b[2] + 4), min(cell.height, b[3] + 4)))
    cell.save(f'{OUT}/{n}.png')
    print(n, cell.size)


def grid(path, cols, rows, names, pad=6):
    im = key(Image.open(path))
    W, H = im.size
    cw, ch = W // cols, H // rows
    for i, n in enumerate(names):
        r, c = divmod(i, cols)
        cell = im.crop((c * cw + pad, r * ch + pad, (c + 1) * cw - pad, (r + 1) * ch - pad))
        b = bbox(cell)
        cell = cell.crop((max(0, b[0] - 4), max(0, b[1] - 4), min(cell.width, b[2] + 4), min(cell.height, b[3] + 4)))
        cell.save(f'{OUT}/{n}.png')
        print(n, cell.size)


# お客さんの顔（Cfg の who の f の番号と同じ順）
grid('assets/raw/cust.png', 4, 3, [f'cu{i}' for i in range(1, 13)])
# ネタ
grid('assets/raw/neta.png', 4, 3, ['n_tamago', 'n_kappa', 'n_inari', 'n_salmon', 'n_ebi', 'n_ika', 'n_maguro', 'n_hamachi', 'n_tako', 'n_otoro', 'n_uni', 'n_ikura'])
grid('assets/raw/shop.png', 3, 2, ['s_x2', 's_vip', 's_plates', 's_coins', 's_glow', 's_boost'])
grid('assets/raw/icons.png', 3, 2, ['ic_book', 'ic_code', 'ic_shop', 'ic_snd', 'ic_sndoff'])
grid('assets/raw/uikit.png', 3, 3, ['ui_frame', 'ui_card', 'ui_banner', 'ui_green', 'ui_red', 'ui_yellow', 'ui_gray', 'ui_close', 'ui_plank'])
grid('assets/raw/stages.png', 3, 2, ['st1', 'st2', 'st3', 'st4', 'st5', 'st6'])
grid('assets/raw/stages2.png', 3, 2, ['st_fest', 'st_beach', 'st_bamboo', 'st_onsen', 'st_snow', 'st_galaxy'])
# 薬味屋の薬味（Cfg.YAKUMI の順）
grid('assets/raw/yakumi.png', 4, 2, ['y_wasabi', 'y_gari', 'y_karashi', 'y_yuzu', 'y_sansho', 'y_hon', 'y_kin', 'y_niji'])
# 下駄ボタンのアイコン
grid('assets/raw/geta_icon.png', 1, 1, ['ic_geta'])
# サイドメニューの 上から見た中身（器の上面に はる）
grid('assets/raw/sides_top.png', 4, 2, ['top_miso', 'top_arajiru', 'top_chawan', 'top_udon', 'top_ramen', 'top_ikuradon', 'top_takoyaki'])
