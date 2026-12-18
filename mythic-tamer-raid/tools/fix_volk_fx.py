"""ヴォルカイザーの技の絵の「切れ」を直す＋奥義前の登場の絵を作る
- volk_meteor：元絵から全体を切り抜き直す（岩の右下が欠けていた）
- sec_volk_*：元絵のコマで切れている辺を、内側に向かって透明にぼかす（四角く切れて見えないように）
- 奥義前の登場の絵：assets/raw/pre/volk.jpg → assets/pixel/raid/pre_volk.png（翼が切れている左右と下はぼかす）
使い方: python3 -I tools/fix_volk_fx.py [fx]
  fx をつけた時だけ隕石と連番を直す（連番は上書きなので2回やるとぼけすぎる）
"""
import sys
import numpy as np
from PIL import Image


def unmix(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    px = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    px[px[..., 3] < 24] = 0
    return Image.fromarray(px, 'RGBA')


def fade(im, sides, frac):
    """sides の辺（'L','R','T','B'）を、絵のある範囲の frac 分だけ内側に向かってぼかす"""
    px = np.asarray(im).astype(np.float32)
    x0, y0, x1, y1 = im.getbbox()
    H, W = px.shape[:2]
    xs, ys = np.arange(W)[None, :], np.arange(H)[:, None]
    m = np.ones((H, W), np.float32)
    def ramp(d, n):
        e = np.clip(d / n, 0, 1)
        return e * e * (3 - 2 * e)
    fw, fh = (x1 - x0) * frac, (y1 - y0) * frac
    if 'L' in sides: m *= ramp(xs - x0, fw)
    if 'R' in sides: m *= ramp(x1 - 1 - xs, fw)
    if 'T' in sides: m *= ramp(ys - y0, fh)
    if 'B' in sides: m *= ramp(y1 - 1 - ys, fh)
    px[..., 3] *= m
    return Image.fromarray(px.astype(np.uint8), 'RGBA')


if 'fx' in sys.argv:
    # 隕石
    im = unmix('assets/raw/shinryu/volk_meteor.jpg')
    im = im.crop(im.getbbox())
    im = im.resize((103, round(im.height * 103 / im.width)), Image.LANCZOS)
    im.save('rbx/assets/fx/volk_meteor.png')
    print('meteor', im.size)

    # 連番：切れている辺
    CUT = {
        'sec_volk_ult_1': 'T', 'sec_volk_ult_2': 'T', 'sec_volk_ult_4': 'T', 'sec_volk_ult_5': 'T', 'sec_volk_ult_6': 'T',
        'sec_volk_waza_3': 'L', 'sec_volk_waza_4': 'LR', 'sec_volk_waza_5': 'R', 'sec_volk_waza_6': 'R',
    }
    for k, s in CUT.items():
        p = f'rbx/assets/fxsheet/{k}.png'
        fade(Image.open(p).convert('RGBA'), s, 0.28).save(p)
        print('fade', k, s)

# 奥義前の登場（上半身・幅 500。レイドのボスと同じ大きさ）。ぼかす辺＝絵が切れている辺
for k, sides in (('volk', 'LRB'), ('hades', 'B'), ('alice', 'B'), ('cerb', 'LRB'), ('cind', 'B')):
    im = unmix(f'assets/raw/pre/{k}.jpg')
    im = fade(im, sides, 0.12)
    im = im.crop(im.getbbox())
    im = im.resize((500, round(im.height * 500 / im.width)), Image.LANCZOS)
    im.save(f'assets/pixel/raid/pre_{k}.png')
    print('pre', k, im.size)
