"""ウルトラレアの変換後の手直し（自動変換では直せない、1体だけの細かい所）。

使い方: python3 tools/touchup_ur.py   （pixelize_monsters.py で ur_* を変換した後に実行）
- ur_seraphia：頭の上の輪と頭のあいだ（元の絵ではすき間）が、64pxでは1画素しかなく、
  上下の輪郭線で黒く埋まってしまう。その1行を透明にして、輪が浮いて見えるようにする。
"""
import numpy as np
from PIL import Image

p = 'assets/pixel/mon/ur_seraphia.png'
a = np.array(Image.open(p).convert('RGBA'))
y, xs = 22, range(27, 34)
for x in xs:
    if a[y, x, :3].astype(int).sum() < 120:  # 線の色だけ（体の色は残す）
        a[y, x] = 0
Image.fromarray(a).save(p)
print('touched', p)
