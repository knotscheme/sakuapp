# 機神の光の輪。部品図の輪から切り出し、明るさを光の強さにする → art/rbx/ui/fx_halo.png
import cv2, numpy as np
a = cv2.imread('art/raw/airobo_parts.jpg').astype(np.float32); s = 756/800*1.104*1.0
cx, cy, r = (2340-1288)*1.104*s/1.0, 522*1.104*s/1.0, 200*1.104*s
cx, cy = cx-.314*r, cy-.1*r
m = cv2.warpAffine(a, np.float32([[1, 0, -(cx-r)], [0, 1, -(cy-r)]]), (int(2*r), int(2*r)), borderMode=cv2.BORDER_REPLICATE); bg = np.median(m[:9].reshape(-1, 3), 0)
# 輪の外周を円に当てはめて、真ん中に置く
g = cv2.GaussianBlur(m[..., 0]-bg[0], (0, 0), 1.2); ys, xs = np.nonzero(g > 12); mx, my = np.median(xs), np.median(ys); ang = np.arctan2(ys-my, xs-mx); P = []
for q in np.linspace(-np.pi, np.pi, 90, False):
    k = np.abs(ang-q) < .035
    if k.any() and not -1.25 < q < -.1: w = np.argmax(np.hypot(xs-mx, ys-my)*k); P.append((xs[w], ys[w]))
P = np.array(P, float); q = np.linalg.lstsq(np.c_[2*P, np.ones(len(P))], (P**2).sum(1), rcond=None)[0]; ro = np.sqrt(q[2]+q[0]**2+q[1]**2); z = 512*.86/ro; print('輪', q[:2], ro)
c = cv2.warpAffine(m, np.float32([[z, 0, 512-q[0]*z], [0, z, 512-q[1]*z]]), (1024, 1024), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); d = c-bg
l = np.clip(d[..., 0]*.8+d[..., 1]*.4, -60, 90); l = np.clip((l-6)/42, 0, 1); l = np.maximum(l, .55*cv2.GaussianBlur(l, (0, 0), 14)); sm = cv2.GaussianBlur(l, (0, 0), 30)
y, x = np.mgrid[:1024, :1024]-512.; R = np.hypot(x, y)/512; l *= np.clip((1-R)/.06, 0, 1)
col = np.dstack([255*np.ones_like(l), 190+65*l, 110+145*l**1.5]); cv2.imwrite('art/rbx/ui/fx_halo.png', np.dstack([col, l*255]).astype(np.uint8))
k = col*l[..., None]+18*(1-l[..., None]); import os; cv2.imwrite(os.environ['S']+'/look.jpg', np.hstack([cv2.resize(c, (700, 700)), cv2.resize(k, (700, 700))]))
