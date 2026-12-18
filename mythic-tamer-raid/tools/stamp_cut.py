# スタンプ8種（assets/raw/stamps.jpg：4×2・マゼンタ背景）を切り抜く → rbx/assets/stamp/stamp_<1〜8>.png
# 番号は shared/Config/Stamps.luau の順（よろしく・準備OK・ありがとう・レアアイテムゲット・ごめん・ナイス・いくよ・ちょっとまって）
# 使い方: python3 -I tools/stamp_cut.py → rbx_pack.py → rbx_upload.py Stamp → rbx_pack.py
import os
import numpy as np
from PIL import Image
src = np.array(Image.open('assets/raw/stamps.jpg').convert('RGB')).astype(float)
r, g, b = src[..., 0], src[..., 1], src[..., 2]
mag = np.clip((np.minimum(r, b) - g - 60) / 120, 0, 1)
alpha = 1 - mag
rgb = src.copy()
m = alpha < 0.999
k = np.clip(alpha, 0.05, 1)[..., None]
bgc = np.array([255, 0, 255.0])
rgb[m] = np.clip((src[m] - bgc * (1 - k[m])) / k[m], 0, 255)
a8 = (np.where(alpha < 0.12, 0, alpha) * 255).astype(np.uint8)
img = Image.fromarray(np.dstack([rgb.astype(np.uint8), a8]), 'RGBA')
H, W = img.height, img.width
os.makedirs('rbx/assets/stamp', exist_ok=True)
n = 0
for row in range(2):
    for col in range(4):
        n += 1
        cell = img.crop((col * W // 4, row * H // 2, (col + 1) * W // 4, (row + 1) * H // 2))
        cell = cell.crop(cell.getbbox())
        s = 160 / max(cell.width, cell.height)
        cell.resize((round(cell.width * s), round(cell.height * s)), Image.LANCZOS).save(f'rbx/assets/stamp/stamp_{n}.png')
        print(n, cell.size)
