"""assets/raw/party_lights2.jpg（黒背景の光、4段×4色）から、パーティーのライトを切り出す。
黒は透明にする：明るさ（RGB の最大）をそのまま不透明度にして、色は明るさで割りもどす（光のふちがきれいに残る）。
1段目 まっすぐの光 → rbx/assets/fx/party_beam_1..4.png
2段目 ななめの光   → party_angle_1..4.png
3段目 床の光の輪   → party_ring_1..4.png
4段目 ぼけた光の粒 → party_bokeh_1..4.png
使い方: python3 -I tools/cut_party_lights.py
"""
import numpy as np
from PIL import Image
im = np.array(Image.open('assets/raw/party_lights2.jpg').convert('RGB')).astype(float)
H, W, _ = im.shape
ROWS = {'beam': (32, 280, 0.55), 'angle': (332, 510, 0.6), 'ring': (552, 680, 0.6), 'bokeh': (712, 832, 0.6)}
for name, (y0, y1, k) in ROWS.items():
    for i in range(4):
        x0, x1 = i * W // 4, (i + 1) * W // 4
        c = im[y0:y1, x0:x1]
        a = c.max(axis=2)
        a = np.where(a < 16, 0, a)  # JPEG の黒のノイズは消す
        ys, xs = np.where(a > 30)
        c, a = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        rgb = np.where(a[..., None] > 0, c / np.maximum(a[..., None], 1) * 255, 0)
        # 白くくもらないように：うすいもや（黒の近く）は消し、不透明度をしぼる（a を下げて曲げる）
        a = np.clip((a - 26) / (255 - 26), 0, 1) ** 1.35 * 255
        # 色をこくする（白っぽい中心も色をのせる）：灰色からはなす
        g = rgb.mean(axis=2, keepdims=True)
        rgb = np.clip(g + (rgb - g) * 1.5, 0, 255)
        out = np.dstack([np.clip(rgb, 0, 255), a]).astype(np.uint8)
        o = Image.fromarray(out, 'RGBA')
        o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
        o.save(f'rbx/assets/fx/party_{name}_{i + 1}.png')
        print(name, i + 1, o.size)
