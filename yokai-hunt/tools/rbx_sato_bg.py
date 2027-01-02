"""五章の終わりの絵：霧の向こうに、灯りだけがともる里。EMPTY=1 で写した門の絵（$WORK/village_bgs.jpg）に、霧と暗がりを足す → art/rbx/ui/bg_sato.jpg"""
import cv2, numpy as np, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); a = cv2.imread(f'{os.environ["WORK"]}/village_bgs.jpg').astype(np.float32)/255; H, W = a.shape[:2]; r = np.random.default_rng(6); Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
n = lambda sx, sy: (lambda q: q/q.std())(cv2.GaussianBlur(r.standard_normal((H, W)).astype(np.float32), (0, 0), sx, sigmaY=sy))
glow = cv2.GaussianBlur(np.clip(a-.45, 0, 1), (0, 0), 22)*2.6+cv2.GaussianBlur(np.clip(a-.5, 0, 1), (0, 0), 6)*.8      # 灯りの滲み
fog = np.clip(.46+.13*n(90, 26)+.07*n(34, 10), 0, .85)*np.exp(-((Y/H-.62)/.30)**2)+.16*np.exp(-((Y/H-.1)/.3)**2)      # 低く流れる霧
o = a*np.array([.92, .86, .84])*(1-fog[..., None])+np.array([.215, .200, .175])*fog[..., None]+glow*np.array([.55, .8, 1.])
v = 1-.62*np.clip(np.hypot((X/W-.5)/.62, (Y/H-.48)/.66), 0, 1.2)**2.4; o = o*v[..., None]+r.standard_normal((H, W, 1))*.008
cv2.imwrite(f'{R}/art/rbx/ui/bg_sato.jpg', np.clip(o*255, 0, 255).astype(np.uint8), [1, 90])
