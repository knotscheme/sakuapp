"""売り物（ゲームパス）の絵：ゲームの中の姿と、同じ尾・狐火で組む"""
import cv2, numpy as np
N = 1024; f = cv2.imread('art/rbx/ui/hero_kyubi_kyubi.png', -1).astype(float)[80:600, 100:620]; f = cv2.resize(f, (N, N), interpolation=cv2.INTER_CUBIC)
y, x = np.mgrid[0:N, 0:N]; r = np.hypot(x-560, (y-560)*.9)/720; o = np.zeros((N, N, 3))+np.array([26, 18, 12.])+np.array([96, 58, 26.])*np.clip(1-r, 0, 1)[..., None]**1.5
def tail(im, a, L, W, k, add):      # 根元（絵の上端）を腰へ、先を外へ。先へ行くほど撓る
    global o
    h, w = im.shape[:2]; a = np.radians(a); d = np.array([np.sin(a), -np.cos(a)]); n = np.array([-d[1], d[0]]); q = np.stack([x-560., y-640.], -1); v = q @ d/L; s = q @ n-np.sign(a)*-L*.22*v*np.abs(v); u = s/W+.5
    m = cv2.remap(im, (u*w).astype(np.float32), (v*h).astype(np.float32), cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)); al = m[..., 3:]/255*k; c = m[..., :3]*np.array([1.12, .98, .82]); o = o+c*al*.7 if add else o*(1-al)+c*al
fur, glow = (cv2.imread(f'art/rbx/ui/{n}.png', -1).astype(np.float32) for n in ('fx_tail', 'fx_tailglow'))
for a in (-98, 98, -74, 74, -50, 50, -26, 26, 2): tail(glow, a, 640, 250, .5, True); tail(fur, a, 620, 215, .8, False)
fire = cv2.imread('art/rbx/ui/fx_foxfire.png', -1).astype(np.float32)
for i, (cx, cy, sz) in enumerate(((120, 330, 190), (905, 250, 170), (930, 640, 210), (90, 740, 160))):
    c = fire[(i % 4)*256:(i % 4)*256+256, 512:768]; c = cv2.resize(c, (sz, sz)); Y, X = max(0, cy-sz//2), max(0, cx-sz//2); p = o[Y:Y+sz, X:X+sz]; c = c[:p.shape[0], :p.shape[1]]; p += c[..., :3]*c[..., 3:]/255
al = f[..., 3:4]/255; o = np.clip(o, 0, 255)*(1-al)+f[..., :3]*al; cv2.imwrite('art/rbx/pass_kyubi.png', cv2.resize(np.clip(o, 0, 255).astype('uint8'), (512, 512), interpolation=cv2.INTER_AREA))
