"""UI アイコンのシート（4×4・マゼンタ背景、assets/raw/ui_icons_sheet.jpg）を切り分けて
rbx/assets/icon/<name>.png にする。マゼンタを抜き、まわりのにじみを落として、ドット絵のまま縮める。
使い方: python3 -I tools/ui_icons_cut.py"""
import numpy as np
from PIL import Image
from scipy import ndimage

NAMES = ['lock', 'check', 'note', 'drop', 'medal_1', 'medal_2', 'medal_3', 'tree',
         'hand', 'trophy', 'talk', 'door', 'fountain', 'star', 'sparkle', 'bell']
H = 40  # 出来上がりの大きさの目安（いちばん長い辺）
src = Image.open('assets/raw/ui_icons_sheet.jpg').convert('RGB')
W = src.width // 4
for k, n in enumerate(NAMES):
    c = np.array(src.crop(((k % 4) * W, (k // 4) * W, (k % 4 + 1) * W, (k // 4 + 1) * W))).astype(int)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    # マゼンタ：赤と青が強く緑が弱い
    bg = (r > 150) & (b > 150) & (g < 120) & (abs(r - b) < 90)
    m = ndimage.binary_opening(~bg, iterations=1)
    lab, nl = ndimage.label(m)
    if nl:
        sz = ndimage.sum(m, lab, range(1, nl + 1))
        keep = [i + 1 for i, s in enumerate(sz) if s >= max(40, sz.max() * 0.004)]
        m = np.isin(lab, keep)
    a = np.dstack([c, (m * 255)]).astype(np.uint8)
    im = Image.fromarray(a, 'RGBA')
    im = im.crop(im.getbbox())
    s = H / max(im.size)
    w, h = max(1, round(im.width * s)), max(1, round(im.height * s))
    # 色は透明でないところだけで平均（マゼンタがにじまないように）
    pa = np.array(im).astype(float)
    al = pa[..., 3:4] / 255
    prem = Image.fromarray(np.dstack([pa[..., :3] * al, pa[..., 3]]).astype(np.uint8), 'RGBA').resize((w, h), Image.BOX)
    q = np.array(prem).astype(float)
    aa = q[..., 3:4] / 255
    rgb = np.where(aa > 0, q[..., :3] / np.maximum(aa, 1e-3), 0).clip(0, 255)
    # 縁に残ったマゼンタまじりの紫は、縁取りの濃い紺にする
    fr = (rgb[..., 0] - rgb[..., 1] > 35) & (rgb[..., 2] - rgb[..., 1] > 35)
    rgb[fr] = (30, 22, 48)
    out = np.dstack([rgb, np.where(q[..., 3] > 120, 255, 0)]).astype(np.uint8)
    Image.fromarray(out, 'RGBA').save(f'rbx/assets/icon/{n}.png')
    print(n, w, h)
