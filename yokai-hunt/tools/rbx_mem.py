"""記憶の場面に浮かぶ人の絵。見本の正面だけを抜き、裾を墨に溶かす。python tools/rbx_mem.py → art/rbx/ui/mem_*.png（384×576）"""
import os, numpy as np, cv2
from scipy.ndimage import binary_fill_holes, label
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W, H = 384, 576; rng = np.random.default_rng(5)
def noise(s): z = np.zeros((H, W), np.float32); [np.add(z, cv2.resize(rng.random((H//s*2**i+2, W//s*2**i+2)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)*.5**i, out=z) for i in range(4)]; return (z-z.min())/(z.max()-z.min())
import sys
for n in sys.argv[1:] or ('enkei', 'ryonen', 'otaki', 'sayo', 'tomori', 'rokurota', 'hatsu'):
    a = cv2.imread(f'{R}/art/raw/{n}_sheet.jpg').astype(np.float32)/255; h, w = a.shape[:2]; a = cv2.resize(a[:int(h*.985), :int(w*.355)], None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); bg = np.median(a[:40].reshape(-1, 3), 0); d = np.abs(a-bg).max(2)
    k = binary_fill_holes(cv2.morphologyEx((d > .13).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))); k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)); q, m = label(k); z = np.bincount(q.ravel()); z[0] = 0; k = (q == z.argmax()).astype(np.float32); gap = (np.abs(cv2.GaussianBlur(a, (0, 0), 1.2)-bg).max(2) < .09).astype(np.uint8); q, m = label(gap); z = np.bincount(q.ravel()); z[0] = 0; cut = np.isin(q, np.where(z > 60)[0]); cut[:int(len(cut)*(.16 if n == 'okinu' else 0))] = False; k[cut] = 0      # 足の間や髪の隙間は、抜く
    y, x = np.where(k > 0); s = 548/(y.max()-y.min()) * (.86 if n == 'sayo' else 1); al = np.clip(cv2.GaussianBlur(k, (0, 0), 1.6)*2-.95, 0, 1); M = np.float32([[s, 0, W/2-s*(x.min()+x.max())/2], [0, s, 566-s*y.max()]])
    s2 = min(1, 376/(s*(x.max()-x.min()))); M[0] = [s*s2, 0, W/2-s*s2*(x.min()+x.max())/2]; M[1] = [0, s*s2, 566-s*s2*y.max()]
    o = cv2.warpAffine(np.dstack([a*al[..., None], al]), M, (W, H), flags=cv2.INTER_AREA); A = np.clip(o[..., 3], 0, 1); c = o[..., :3]/np.maximum(A, .02)[..., None]
    yy = np.mgrid[0:H, 0:W][0]/H; f = noise(48); A = A*np.clip((1.02-yy+(f-.5)*.30)/.17, 0, 1); g = c.mean(2, keepdims=True); c = np.clip((g+(c-g)*.62)*np.array([1.04, 1.0, .94])*(1.12-.35*yy[..., None]), 0, 1)
    cv2.imwrite(f'{R}/art/rbx/ui/mem_{n}.png', (np.dstack([c, A])*255+.5).astype(np.uint8))
