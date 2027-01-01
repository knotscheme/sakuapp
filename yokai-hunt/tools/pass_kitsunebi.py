"""売り物（ゲームパス）の絵：妖狐・狐火（およう）。ゲームの中の姿に、燃える斬り跡・火の粉・狐火を合わせる → art/pass_kitsunebi.png"""
import cv2, numpy as np
N = 1024; f = cv2.imread('art/rbx/ui/hero_mukaebi_kitsunebi.png', -1).astype(np.float32); f = np.pad(f, ((0, 60), (60, 60), (0, 0)))[96:656, 126:686]; f = cv2.resize(f, (N, N), interpolation=cv2.INTER_CUBIC)
y, x = np.mgrid[0:N, 0:N].astype(np.float32); r = np.hypot(x-520, (y-600)*.9)/740; o = np.zeros((N, N, 3), np.float32)+np.float32([10, 9, 16])+np.float32([14, 34, 118])*np.clip(1-r, 0, 1)[..., None]**1.5
R = np.random.default_rng(7)
def fbm(sx, sy, seed): q = np.random.default_rng(seed); z = np.zeros((N, N), np.float32); [np.add(z, cv2.resize(q.random((max(2, sy*2**i), max(2, sx*2**i))).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC)*.5**i, out=z) for i in range(5)]; return (z-z.min())/(z.max()-z.min())
b = cv2.imread('art/rbx/ui/fx_mukaehi.png', -1).astype(np.float32); c_ = b.shape[0]//4; m = cv2.imread('art/rbx/ui/fx_mukae.png', -1).astype(np.float32)[:512, 512:]
def oku(q, cx, cy, s, k=1.):      # 絵を、明るさを足して置く（cx, cy は中心）
    global o; q = cv2.resize(q, (s, s), interpolation=cv2.INTER_CUBIC).clip(0, 255); M = np.float32([[1, 0, cx-s/2], [0, 1, cy-s/2]]); q = cv2.warpAffine(q, M, (N, N)); a = q[..., 3:]/255*k; o = o*(1-a)+q[..., :3]*a*1.1
oku(m, 742, 300, 620, .42)      # 後ろの夜に浮かぶ、狐の面
for i, (cx, cy, s) in enumerate([(90, 640, 300), (965, 760, 340), (200, 300, 190), (905, 470, 150), (60, 930, 380), (330, 120, 120), (880, 960, 360), (560, 950, 300)]): j = (i*5) % 16; oku(b[j//4*c_:(j//4+1)*c_, j%4*c_:(j%4+1)*c_], cx, cy, s, .95)      # 狐火
for _ in range(150):      # 火の粉
    cx, cy, s = R.uniform(0, N), N*R.beta(2, 1.6), R.exponential(2.2)+1.1; g = np.exp(-((x-cx)**2+((y-cy)*.55)**2)/(2*s*s)); o += g[..., None]*np.float32([60, 150, 255])*R.uniform(.4, 1)
al = np.clip(f[..., 3:]/255, 0, 1); rim = cv2.GaussianBlur(al[..., 0], (0, 0), 14)[..., None]*(1-al); o += rim*np.float32([18, 70, 190])*.9
o = np.clip(o, 0, 255)*(1-al)+f[..., :3]*al; cv2.imwrite('art/pass_kitsunebi.png', cv2.resize(np.clip(o, 0, 255).astype('uint8'), (512, 512), interpolation=cv2.INTER_AREA))
