"""レア度のオーラ（assets/raw/aura_sheet.jpg：4段×8コマ・黒背景・白い区切り線）を切り出して
rbx/assets/aura/aura_<レア度>_<コマ>.png（黒を透明に）にする。段：エピック・レジェンド・ミシック・ウルトラ
使い方: python3 -I tools/aura_sheet.py → rbx_pack.py → rbx_upload.py Aura → rbx_pack.py
"""
import os
import numpy as np
from PIL import Image
im = np.array(Image.open('assets/raw/aura_sheet.jpg').convert('RGB')).astype(np.float32)
H, W = im.shape[:2]
xs = [round(i * W / 8) for i in range(9)]
ys = [round(i * H / 4) for i in range(5)]
os.makedirs('rbx/assets/aura', exist_ok=True)
OW, OH = 120, 102  # 1コマの大きさ（元の比率 250:214）
for r, name in enumerate(['Epic', 'Legendary', 'Mythic', 'Ultra']):
    for c in range(8):
        cell = im[ys[r] + 4: ys[r + 1] - 3, xs[c] + 4: xs[c + 1] - 3]
        a = cell.max(axis=2)
        a = np.clip((a - 30) / (255 - 30), 0, 1) ** 1.4  # 黒の地と、うすいもやを透明に（輪の中が色で塗りつぶされないように）
        rgb = np.clip(cell / np.maximum(a[..., None] ** (1 / 1.4), 0.25), 0, 255)  # 黒とまざった色をもどす（暗いところは持ち上げすぎない）
        out = np.dstack([rgb, a * 255]).astype('uint8')
        Image.fromarray(out, 'RGBA').resize((OW, OH), Image.LANCZOS).save(f'rbx/assets/aura/aura_{name}_{c}.png')
print('ok')
