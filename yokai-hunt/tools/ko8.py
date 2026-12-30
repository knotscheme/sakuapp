"""八章の小道具の絵。4×4 の升に、布・真鍮・紙・木・飴の色を一枚にまとめる。python tools/ko8.py → art/rbx/ko8_{color,normal,rough}
色は利用者の絵 art/raw/ch8_kodougu.jpg から測り、布目と木目は、もうある絵（zabu・ita）から借りる。文字は無い"""
import os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx'; S = 256; g = np.random.default_rng(81); A = lambda *q: np.array(q, np.float32)
nz = lambda s: (lambda a: a/a.std())(cv2.GaussianBlur(g.normal(0, 1, (S+200, S+200)).astype(np.float32), (0, 0), s)[100:-100, 100:-100])
W = cv2.resize(cv2.imread(f'{R}/art/raw/ch8_kodougu.jpg'), (1500, 844)).astype(np.float32); px = lambda x0, x1, y0, y1: np.median(W[y0:y1, x0:x1].reshape(-1, 3), 0)
def ori(n, z=512): a = cv2.resize(cv2.imread(f'{O}/{n}_color.jpg').astype(np.float32).mean(2)[:z, :z], (S, S), interpolation=cv2.INTER_AREA); return a/cv2.GaussianBlur(a, (0, 0), 40)
C = [None]*16; Rg = [.95]*16; y, x = np.mgrid[0:S, 0:S]/S; nu, ki = ori('zabu'), ori('ita')
f = lambda c, k: c[None, None]*k[..., None]
C[0] = f(px(600, 660, 110, 220)*1.05, nu**1.1*(1+.10*nz(30))); C[1] = f(px(1260, 1360, 620, 720), nu*(1+.12*nz(24)+.05*nz(4)))      # 紫の布・藍の布
C[2] = f(px(500, 560, 100, 200), 1+.10*nz(40)+.05*nz(9)-.05*np.clip(nz(5)-1.4, 0, 2)); Rg[2] = .42; C[3] = f(px(130, 270, 250, 320)*1.15, 1+.10*nz(16)+.10*nz(2)); Rg[3] = .7      # 真鍮・鉄
e = np.minimum.reduce([x, 1-x, y, 1-y])
for i in (4, 5): C[i] = f(px(1210, 1300, 180, 280), 1+.035*nz(40)+.02*nz(3)-.22*np.exp(-e/.035)*(1+.4*nz(12)).clip(0, 2)-.10*np.clip(nz(26)-1.1, 0, 2))      # 白紙の頁。縁だけ焼けている
C[6] = f(px(1210, 1300, 180, 280)*.80, 1+.16*np.sin(y*S*.9)+.06*nz(2)); C[7] = f(px(860, 960, 550, 580), ki**.40*(1+.05*nz(3))); Rg[7] = .6      # 紙の束の横・櫛の木
for i, c in enumerate(((150, 140, 226), (128, 196, 178), (120, 206, 226), (226, 230, 234), (132, 168, 232), (168, 160, 232))): C[8+i] = f(A(*c), 1+.05*np.sin(x*50)+.03*nz(20)); Rg[8+i] = .3      # 飴
mo = px(880, 1000, 280, 300)*1.15; C[14] = f(mo*.6+mo.mean()*.4, ki**.42*(1+.05*nz(3))*(1-.12*np.clip(nz(30), 0, 2))); Rg[14] = .75; C[15] = f(px(1165, 1185, 200, 300)*.8, nu)
co = np.vstack([np.hstack(C[k:k+4]) for k in range(0, 16, 4)]); ro = np.vstack([np.hstack([np.full((S, S), v, np.float32) for v in Rg[k:k+4]]) for k in range(0, 16, 4)])
h = co.mean(2).astype(np.float32)/255; h = h-cv2.GaussianBlur(h, (0, 0), 12); m = np.ones_like(h); [m.__setitem__((slice(None), slice(max(0, i*S-3), i*S+3)), 0) or m.__setitem__((slice(max(0, i*S-3), i*S+3), slice(None)), 0) for i in range(5)]
v = np.stack([-cv2.Sobel(h, cv2.CV_32F, 1, 0)*1.2*m, cv2.Sobel(h, cv2.CV_32F, 0, 1)*1.2*m, np.ones_like(h)], 2); v /= np.linalg.norm(v, axis=2, keepdims=True)
cv2.imwrite(f'{O}/ko8_color.jpg', np.clip(co, 0, 255).astype(np.uint8), [1, 94]); cv2.imwrite(f'{O}/ko8_normal.png', (v[..., ::-1]*127.5+127.5).astype(np.uint8)); cv2.imwrite(f'{O}/ko8_rough.png', cv2.resize((ro*255).astype(np.uint8), (512, 512), interpolation=cv2.INTER_NEAREST))
