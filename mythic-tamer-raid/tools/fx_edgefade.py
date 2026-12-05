"""連番シートの各コマのふちを透明にぼかす（絵がコマいっぱいで四角く切れて見えるのを防ぐ・区切り線の残りも消す）
使い方: python3 -I tools/fx_edgefade.py assets/fx/fx_<名前>.png [...]
"""
import sys
import numpy as np
from PIL import Image
for p in sys.argv[1:]:
    im = np.asarray(Image.open(p).convert('RGBA')).astype(np.float32)
    s = im.shape[0]; n = im.shape[1] // s
    t = np.linspace(0, 1, s)
    d = np.minimum(t, 1 - t) * 2  # ふち0〜中心1
    e = np.clip((d - 0.03) / 0.22, 0, 1)
    e = e * e * (3 - 2 * e)
    m = np.minimum.outer(e, e)
    for i in range(n):
        f = im[:, i * s:i * s + s]
        # ふち近くの縦横の細い線（区切り線の残り）を消す
        for ax in (0, 1):
            cov = (f[..., 3] > 40).sum(axis=ax)
            for x in range(s):
                if (x < s * 0.12 or x > s * 0.88) and cov[x] > s * 0.8:
                    if ax == 0:
                        f[:, max(0, x - 1):x + 2, 3] = 0
                    else:
                        f[max(0, x - 1):x + 2, :, 3] = 0
        f[..., 3] *= m
    Image.fromarray(im.astype(np.uint8), 'RGBA').save(p)
    print('ok', p)
