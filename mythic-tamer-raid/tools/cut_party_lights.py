"""assets/raw/party_lights.jpg（黒背景の光）から、パーティーのライトを切り出す。
黒は透明にする：明るさ（RGB の最大）をそのまま不透明度にして、色は明るさで割りもどす（光のふちがきれいに残る）。
1段目の光の帯（4色）→ rbx/assets/fx/party_beam_1..4.png、3段目のきらきら（4色）→ party_dust_1..4.png
使い方: python3 -I tools/cut_party_lights.py
"""
import numpy as np
from PIL import Image
im = np.array(Image.open('assets/raw/party_lights.jpg').convert('RGB')).astype(float)
H, W, _ = im.shape
ROWS = {'beam': (20, 350), 'dust': (555, 675)}
for name, (y0, y1) in ROWS.items():
    for i in range(4):
        x0, x1 = i * W // 4, (i + 1) * W // 4
        c = im[y0:y1, x0:x1]
        a = c.max(axis=2)
        a = np.where(a < 14, 0, a)  # JPEG の黒のノイズは消す
        m = a > 0
        ys, xs = np.where(a > 30)
        c, a = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        rgb = np.where(a[..., None] > 0, c / np.maximum(a[..., None], 1) * 255, 0)
        out = np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8)
        o = Image.fromarray(out, 'RGBA')
        k = 0.6
        o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
        o.save(f'rbx/assets/fx/party_{name}_{i + 1}.png')
        print(name, i + 1, o.size)
