"""売り物（ゲームパス）の絵：紅蓮。ゲームの中の姿に、燃える斬り跡・火の粉・暗い赤の地を合わせる → art/pass_guren.png"""
import cv2, numpy as np
N = 1024; f = cv2.imread('art/rbx/ui/hero_guren_guren.png', -1).astype(np.float32); f = np.pad(f, ((0, 0), (40, 40), (0, 0)))[62:612, 60:610]; f = cv2.resize(f, (N, N), interpolation=cv2.INTER_CUBIC)
y, x = np.mgrid[0:N, 0:N].astype(np.float32); r = np.hypot(x-520, (y-600)*.9)/740; o = np.zeros((N, N, 3), np.float32)+np.float32([10, 9, 16])+np.float32([14, 34, 118])*np.clip(1-r, 0, 1)[..., None]**1.5
R = np.random.default_rng(7)
def fbm(sx, sy, seed): q = np.random.default_rng(seed); z = np.zeros((N, N), np.float32); [np.add(z, cv2.resize(q.random((max(2, sy*2**i), max(2, sx*2**i))).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)*.5**i, out=z) for i in range(5)]; return (z-z.min())/(z.max()-z.min())
w = fbm(4, 3, 3); fx = x+(w-.5)*150; fl = cv2.remap(fbm(9, 3, 5), fx, y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)      # 足もとから立つ炎
h = np.clip(fl*1.25-(1-y/N)*1.05-.06*np.abs(x-512)/512, 0, 1); o += np.stack([h**3*120, h**1.6*300, h**.9*430], -1)*.85
for _ in range(150):      # 火の粉
    cx, cy, s = R.uniform(0, N), N*R.beta(2, 1.6), R.exponential(2.2)+1.1; g = np.exp(-((x-cx)**2+((y-cy)*.55)**2)/(2*s*s)); o += g[..., None]*np.float32([60, 150, 255])*R.uniform(.4, 1)
al = np.clip(f[..., 3:]/255, 0, 1); rim = cv2.GaussianBlur(al[..., 0], (0, 0), 14)[..., None]*(1-al); o += rim*np.float32([18, 70, 190])*.9
o = np.clip(o, 0, 255)*(1-al)+f[..., :3]*al; cv2.imwrite('art/pass_guren.png', cv2.resize(np.clip(o, 0, 255).astype('uint8'), (512, 512), interpolation=cv2.INTER_AREA))
