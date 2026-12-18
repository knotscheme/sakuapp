"""マイルーム：寝ているときの顔（目を閉じた顔）rbx/assets/av/face_zz_<瞳の色0〜5>.png と肌ちがい _s1〜s5 を1ドットずつ描く
顔パーツと同じ 128×128。目の位置は face_f1 にそろえた（左目 x51〜59・右目 x68〜77・y59〜67）
使い方: python3 -I tools/make_sleep_face.py
"""
import numpy as np
from PIL import Image

LINE = (70, 42, 40, 255)
LASH = (110, 70, 60, 255)
MOUTH = (176, 96, 88, 255)
BLUSH = (246, 176, 166, 200)
im = Image.new('RGBA', (128, 128), (0, 0, 0, 0))
px = im.load()
for x0 in (51, 69):
    # とじた目：下にふくらんだ線（︶）
    px[x0, 63] = LASH
    px[x0 + 8, 63] = LASH
    px[x0 + 1, 64] = LINE
    px[x0 + 7, 64] = LINE
    for x in range(x0 + 2, x0 + 7):
        px[x, 65] = LINE
    # ほっぺ
    for x in range(x0 + 1, x0 + 5):
        px[x, 68] = BLUSH
for x in (63, 64, 65):
    px[x, 71] = MOUTH
base = np.array(im).astype(float)
SKINS = ["#ffe2cc", "#f6c9a4", "#e6ad84", "#c98a5e", "#9a6440", "#6e4630"]
for eye in range(6):
    im.save(f'rbx/assets/av/face_zz_{eye}.png')
    r, g, b, al = base[..., 0], base[..., 1], base[..., 2], base[..., 3]
    skinish = (r >= g) & (g >= b - 6) & (al > 0)
    for si in range(1, 6):
        h = SKINS[si]
        R, G, B = int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)
        o = base.copy()
        o[..., 0] = np.where(skinish, np.minimum(255, np.floor(r * R / 251)), r)
        o[..., 1] = np.where(skinish, np.minimum(255, np.floor(g * G / 225)), g)
        o[..., 2] = np.where(skinish, np.minimum(255, np.floor(b * B / 200)), b)
        Image.fromarray(o.astype('uint8')).save(f'rbx/assets/av/face_zz_{eye}_s{si}.png')
print('ok')
