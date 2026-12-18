"""背中の小物エディタ（editor/back.html）の設定 {"back":{"angel":{"x":..,"y":..,"s":..},...}} を絵に反映する。
もとの絵（assets/raw/cape_orig/cape_*.png）を、小物の中心を基準に s 倍して x,y ずらし、rbx/assets/av/cape_*.png に書く。
使い方: python3 -I tools/adjust_back.py '<設定のJSON>'
"""
import sys, json
import numpy as np
from PIL import Image
cfg = json.loads(sys.argv[1])
cfg = cfg.get('back', cfg)
for k, t in cfg.items():
    src = Image.open(f'assets/raw/cape_orig/cape_{k}.png').convert('RGBA')
    a = np.array(src)
    ys, xs = np.where(a[:, :, 3] > 0)
    cx, cy = (xs.min() + xs.max() + 1) / 2, (ys.min() + ys.max() + 1) / 2
    s, dx, dy = float(t.get('s', 1)), float(t.get('x', 0)), float(t.get('y', 0))
    out = np.zeros_like(a)
    # 出力の各画素 → もとの絵の画素（最近傍。ドット絵がにじまないように）
    for y in range(128):
        for x in range(128):
            sx = (x + 0.5 - cx - dx) / s + cx
            sy = (y + 0.5 - cy - dy) / s + cy
            ix, iy = int(np.floor(sx)), int(np.floor(sy))
            if 0 <= ix < 128 and 0 <= iy < 128:
                out[y, x] = a[iy, ix]
    Image.fromarray(out).save(f'rbx/assets/av/cape_{k}.png')
    print(k, t)
