"""連番シートの各コマのふちを透明にぼかす（絵がコマいっぱいで四角く切れて見えるのを防ぐ・区切り線の残りも消す）
使い方: python3 -I tools/fx_edgefade.py [--nob] assets/fx/fx_<名前>.png [...]
  --nob：下のふちはぼかさない（地面から生える絵・下までびっしりの波など）
"""
import sys
import numpy as np
from PIL import Image
nob = '--nob' in sys.argv
for p in [a for a in sys.argv[1:] if a != '--nob']:
    im = np.asarray(Image.open(p).convert('RGBA')).astype(np.float32)
    s = im.shape[0]; n = im.shape[1] // s
    t = np.linspace(0, 1, s)
    d = np.minimum(t, 1 - t) * 2  # ふち0〜中心1
    e = np.clip((d - 0.03) / 0.22, 0, 1)
    e = e * e * (3 - 2 * e)
    ev = e.copy()
    if nob:
        ev[s // 2:] = 1
    m = np.minimum.outer(ev, e)
    for i in range(n):
        f = im[:, i * s:i * s + s]
        # ふち近くの縦横の細い線（区切り線の残り）を消す
        for ax in (0, 1):
            cov = (f[..., 3] > 40).sum(axis=ax)
            for x in range(s):
                if (x < s * 0.12 or x > s * 0.88) and cov[x] > s * 0.8 and not (nob and ax == 1 and x > s * 0.5):
                    if ax == 0:
                        f[:, max(0, x - 1):x + 2, 3] = 0
                    else:
                        f[max(0, x - 1):x + 2, :, 3] = 0
        f[..., 3] *= m
    Image.fromarray(im.astype(np.uint8), 'RGBA').save(p)
    print('ok', p)
