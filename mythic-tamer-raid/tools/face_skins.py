"""顔パーツの肌色ちがい（rbx/assets/av/face_*_s1〜s5.png）を作る。
スマホではパーツを重ねて出すので、顔を肌に「乗算」した絵を先に用意しておく（Sprite.luau の faceMul と同じ計算）。
使い方: python3 -I tools/face_skins.py   （そのあと tools/rbx_pack.py → rbx_upload.py Av → rbx_pack.py）
"""
import glob, os
import numpy as np
from PIL import Image
SKINS = ["#ffe2cc", "#f6c9a4", "#e6ad84", "#c98a5e", "#9a6440", "#6e4630"]
for f in sorted(glob.glob('rbx/assets/av/face_*.png')):
    last = os.path.basename(f)[:-4].split('_')[-1]
    if last.startswith('s') or last == 'f9':   # 肌ちがいの絵と、色ちがいの元絵（face_f9）は飛ばす
        continue
    a = np.array(Image.open(f).convert('RGBA')).astype(float)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    mx, mn = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
    white = (mn > 228) & (mx - mn < 22)
    skinish = (r >= g) & (g >= b - 6) & ~white & (al > 0)
    for si in range(1, 6):
        h = SKINS[si]
        R, G, B = int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)
        o = a.copy()
        o[..., 0] = np.where(skinish, np.minimum(255, np.floor(r * R / 251)), r)
        o[..., 1] = np.where(skinish, np.minimum(255, np.floor(g * G / 225)), g)
        o[..., 2] = np.where(skinish, np.minimum(255, np.floor(b * B / 200)), b)
        Image.fromarray(o.astype('uint8')).save(f[:-4] + f'_s{si}.png')
print('ok')
