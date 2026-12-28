"""海坊主の腰から流れ落ちる水の絵（上から下へ、継ぎ目なく繰り返す）。python tools/shio_fx.py → art/rbx/ui/fx_nagare.png"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
W, H = 128, 512; g = np.random.default_rng(5); y, x = np.mgrid[0:H, 0:W].astype(np.float32)
n = lambda sy, sx: (lambda a: (a-a.min())/np.ptp(a))(ndi.gaussian_filter(g.normal(size=(H, W)), (sy, sx), mode='wrap'))      # 上下がつながる雑音
wob = (n(60, 30)-.5)*16; a = ndi.map_coordinates(n(70, 1.6), [y, (x+wob) % W], order=1, mode='wrap'); b = n(26, .9); d = n(5, 2.5)
s = np.clip((a-.52)*4.2, 0, 1)*.8+np.clip((b-.60)*5, 0, 1)*.55; s = s*(.35+1.1*np.clip((d-.30)*2, 0, 1)); u = np.abs(x/W*2-1); s = np.clip(s*np.clip((1-u)/.35, 0, 1), 0, 1); c = np.clip(.60+.55*s, 0, 1)[..., None]*np.array([236, 240, 232.])
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); cv2.imwrite(f'{R}/art/rbx/ui/fx_nagare.png', np.dstack([c, s*235]).clip(0, 255).astype(np.uint8))
