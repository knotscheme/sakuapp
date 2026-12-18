"""ボス・中ボス用の邪悪なオーラ：ウルトラの炎のオーラ（rbx/assets/aura/aura_Ultra_*.png）を紫と黒っぽい赤の炎に色替えして
rbx/assets/aura/aura_Evil_<コマ>.png にする。使い方: python3 -I tools/aura_evil.py → rbx_pack.py → rbx_upload.py Aura → rbx_pack.py
"""
import colorsys
import numpy as np
from PIL import Image
for c in range(8):
    im = np.array(Image.open(f'rbx/assets/aura/aura_Ultra_{c}.png').convert('RGBA')).astype(np.float32) / 255
    out = im.copy()
    H, W = im.shape[:2]
    for y in range(H):
        for x in range(W):
            r, g, b, a = im[y, x]
            if a <= 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r, g, b)
            # 外側の炎は暗い紫、明るい芯はうすい紫に
            t = min(1, max(0, (l - 0.35) / 0.5))
            nh = 0.76  # 紫だけ（赤とまぜるとピンクになる）
            nl = l * (0.45 + 0.5 * t)
            ns = min(1, s * (1.1 - 0.35 * t))
            out[y, x, :3] = colorsys.hls_to_rgb(nh, nl, ns)
    Image.fromarray((out * 255).astype('uint8'), 'RGBA').save(f'rbx/assets/aura/aura_Evil_{c}.png')
print('ok')
