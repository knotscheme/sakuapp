"""瞳の色をつける処理（試作 tintEyes：色みのない中間の明るさの点を染める）から、眼帯・メガネのふちを外すため、
それらの点を染まらない暗さ（明るさの平均 26 未満）まで暗くする。
使い方: python3 -I tools/face_keepdark.py  （assets/pixel/final/face_17.png・face_19.png を書きかえる）
"""
import numpy as np
from PIL import Image
EYES = [(63.8 - 8.15, 62.6), (63.8 + 8.15, 62.6)]
for n, mode in [(17, 'ring'), (19, 'patch')]:
    p = f'assets/pixel/final/face_{n:02d}.png'
    a = np.array(Image.open(p)).astype(int)
    rgb, al = a[..., :3], a[..., 3] > 0
    L = rgb.mean(2)
    sat = rgb.max(2) - rgb.min(2)
    gray = al & (sat < 40) & (L < 190)
    yy, xx = np.mgrid[:128, :128]
    dist = np.min([np.hypot(xx - ex, yy - ey) for ex, ey in EYES], 0)
    if mode == 'ring':
        tgt = gray & (dist > 4.6)
    else:  # 眼帯：右向きにすると奥（左）の目。黒っぽい大きな塊とひも
        tgt = gray & (L < 120) & ((xx < 63.8) | (yy < 56) | (yy > 68))
    k = np.where(tgt)
    a[k[0], k[1], :3] = np.minimum(a[k[0], k[1], :3], 0) + np.clip(rgb[k] * 0.3, 0, 24).astype(int)
    Image.fromarray(a.astype(np.uint8)).save(p)
    print(n, int(tgt.sum()), 'px darkened')
