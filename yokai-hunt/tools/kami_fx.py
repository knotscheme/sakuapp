"""刀「初日」の髪の帯と、髪が払う斬撃の筆跡。髪は上が根元、下が先（先は朱）。Beam の絵は、縦が帯の長さの向き→ art/rbx/ui/fx_kami.png, fx_kami2.png, fx_sl_hatsuhi.png"""
import os, sys, numpy as np, cv2
U = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/ui'; st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def hair(seed, n, wide, W=1024, H=512, K=2):
    r = np.random.default_rng(seed); w, h = W*K, H*K; C = np.zeros((h, w, 3), np.float32)+np.array((180, 192, 204.)); A = np.zeros((h, w), np.float32); t = np.linspace(0, 1, 60)
    L = [(True, r.uniform(-1, 1)) for _ in range(n//5)]+[(False, r.uniform(-1, 1)) for _ in range(n)]
    for i, (big, c) in enumerate(L):
        ln = r.uniform(.78, .985) if big else r.uniform(.45, .99); c = np.sign(c)*abs(c)**(1.25 if big else .9); u = t*ln; sp = (.030+.40*wide*np.sin(np.pi*np.clip(u*.92+.02, 0, 1))**.85)*(1-.35*u); ph = c*1.6+r.uniform(-.5, .5)
        y = .5+c*sp*.52+(.040*np.sin(u*7.5+ph)+.014*np.sin(u*17+ph*2))*u**.7*wide+r.normal(0, .035)*t**3; X = (.012+u*.975)*w; Y = y*h; g = 1-.42*(1-abs(c))*0; tone = r.uniform(.62, 1.) if not big else r.uniform(.70, .92); tone *= .82+.18*(1-c)/2      # 上から光
        wd = (r.uniform(9, 17) if big else r.uniform(1.2, 4.2))*K/2
        for a, b, k in zip(range(59), range(1, 60), t):
            q = min(1, .45+k*3)*(1-k**2.6)**.8; th = max(1, int(round(wd*q*2))); red = float(st(.70, 1.0, u[a]+.05*np.sin(i))); col = (np.array((232, 242, 250.))*(1-red)+np.array((74, 92, 226.))*red)*tone; p, z = (int(X[a]*16), int(Y[a]*16)), (int(X[b]*16), int(Y[b]*16)); cv2.line(C, p, z, tuple(float(v) for v in col), th, cv2.LINE_AA, 4); cv2.line(A, p, z, 1., th, cv2.LINE_AA, 4)
    A *= st(0, .012, np.linspace(0, 1, w))[None]; out = np.dstack([C, A*255]); return cv2.resize(out, (W, H), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)
def slash():
    H, W, K = 512, 1024, 2; r = np.random.default_rng(31); P = lambda u, e: (W*.5+np.sin((u-.5)*np.pi)*(1-e)*W*.475, H*1.16-np.cos((u-.5)*np.pi)*(1-e)*H*1.06)
    y, x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K; dx, dy = (x-W*.5)/(W*.475), (y-H*1.16)/(H*1.06); e = 1-np.hypot(dx, dy); u = np.clip(np.arctan2(-dx, -dy)/(np.pi*.5)*-.5+.5, 0, 1); env = np.clip(np.sin(np.pi*np.clip(u*1.04-.02, 0, 1)), 0, 1)**.75
    L = np.zeros((H*K, W*K), np.float32); A = np.zeros_like(L); s = np.linspace(0, 1, 70)
    for i in range(210):      # 一本ずつの髪。弧に沿って流れ、終わりは内へほどけて払う
        a0 = r.uniform(.02, .45)*r.random()**.4; a1 = min(.99, a0+r.uniform(.38, .75)); c = r.random()**1.5*.30; q = a0+(a1-a0)*s; ev = np.sin(np.pi*np.clip(q, 0, 1))**.5; f = .010+c*ev+(.10+.16*c)*np.clip((q-.62)/.38, 0, 1)**2+.010*np.sin(q*13+i)*s; X, Y = P(q, f); v = r.uniform(.30, 1.); wd = r.uniform(1., 3.4) if i % 6 else r.uniform(5, 9)
        for j in range(69): z = np.sin(np.pi*min(1, .04+s[j]*.95))**.6; th = max(1, int(round(wd*z*K*.6))); p, o = (int(X[j]*K*16), int(Y[j]*K*16)), (int(X[j+1]*K*16), int(Y[j+1]*K*16)); cv2.line(L, p, o, float(v*(.35 if i % 6 == 0 else 1.)), th, cv2.LINE_AA, 4); cv2.line(A, p, o, 1., th, cv2.LINE_AA, 4)
    rim = np.exp(-np.clip(e, 0, 9)*34)*st(-.006, .004, e)*st(0, .12, env); band = st(-.01, .01, e)*st(.11*env+.01, .02, e)*.55; glow = cv2.GaussianBlur(L, (0, 0), 12)*.5; F = st(0, .07, y/H)*st(0, .05, x/W)*st(0, .05, 1-x/W)*st(0, .16, 1-y/H)*st(0, .10, env); d = lambda a: cv2.resize(np.clip(a, 0, 1).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)
    a = np.vstack([d(np.maximum.reduce([rim, L*.95, glow, band])*F), d(np.maximum.reduce([A*.92, rim, band])*F)]); return (np.dstack([np.ones_like(a)]*3+[a])*255).astype(np.uint8)
if __name__ == '__main__':
    a, b, c = hair(3, 230, 1.), hair(8, 90, .62), slash(); tm = lambda i: (lambda c, g: np.rot90(np.dstack([(c/np.maximum(g, 1)*(np.clip((g-110)/140., 0, 1)**1.3*.55+.40)*255).clip(0, 255), i[..., 3:]]).astype(np.uint8), -1))(i[..., :3].astype(float), i[..., :3].astype(float).max(2, keepdims=True)); a, b = tm(a), tm(b); cv2.imwrite(f'{U}/fx_kami.png', a); cv2.imwrite(f'{U}/fx_kami2.png', b); cv2.imwrite(f'{U}/fx_sl_hatsuhi.png', c)
    if len(sys.argv) > 1: g = lambda i: (i[..., :3]*(i[..., 3:]/255.)+np.array((70, 58, 52))*(1-i[..., 3:]/255.)).astype(np.uint8); cv2.imwrite(sys.argv[1], np.vstack([g(a), g(b), g(c)]))
