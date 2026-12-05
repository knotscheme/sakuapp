"""訓練場のダミー3体（assets/raw/dummies.jpg・横に3つ・マゼンタ背景・黒い区切り線）を切り抜いて
assets/pixel/misc/dummy_1〜3.png にする（ゲームでの高さ：わら 72・よろい 78・丸太ゴーレム 112）。
使い方: python3 -I tools/dummy_cut.py"""
import numpy as np
from PIL import Image
from scipy import ndimage

src = np.array(Image.open('assets/raw/dummies.jpg').convert('RGB')).astype(int)
H, W = src.shape[:2]
HS = [72, 78, 112]
for k in range(3):
    c = src[:, k * W // 3 + 6:(k + 1) * W // 3 - 6]
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    bg = (r > 150) & (b > 150) & (g < 120) & (abs(r - b) < 100)
    m = ~bg
    # 区切り線などの細いもの・はしにふれている黒いものは捨てて、いちばん大きいかたまりだけ残す
    m = ndimage.binary_opening(m, iterations=2)
    lab, n = ndimage.label(m)
    sz = ndimage.sum(m, lab, range(1, n + 1))
    m = lab == (int(np.argmax(sz)) + 1)
    m = ndimage.binary_fill_holes(m) & ~bg | (lab == (int(np.argmax(sz)) + 1))
    ys, xs = np.nonzero(m)
    c, m = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h = HS[k]
    w = max(1, round(c.shape[1] * h / c.shape[0]))
    al = m.astype(float)
    prem = np.dstack([c * al[..., None], al * 255]).astype(np.uint8)
    q = np.array(Image.fromarray(prem, 'RGBA').resize((w, h), Image.BOX)).astype(float)
    aa = q[..., 3:4] / 255
    rgb = np.where(aa > 0, q[..., :3] / np.maximum(aa, 1e-3), 0).clip(0, 255)
    fr = (rgb[..., 0] - rgb[..., 1] > 40) & (rgb[..., 2] - rgb[..., 1] > 40)
    rgb[fr] = (30, 22, 48)
    out = np.dstack([rgb, np.where(q[..., 3] > 120, 255, 0)]).astype(np.uint8)
    Image.fromarray(out, 'RGBA').save(f'assets/pixel/misc/dummy_{k + 1}.png')
    print(k + 1, w, h)
