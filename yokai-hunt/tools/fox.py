"""九尾の衣の大狐（奥義と、避けた後の残像）。ユーザーの三面図 art/raw/kitsune_sheet.jpg と拡大図 kitsune_parts.jpg から起こす。
体は、真横の絵の輪郭を膨らませて立体にし、同じ絵を貼る。尾は、拡大図の「尾一本」の輪郭と絵をそのまま使う。
絵の座標は px（横の絵は x 482 が中心、592 が地面）。1px = 2.66"""
import os
import numpy as np
from scipy import ndimage as ndi
import dog
A = np.array; st = dog.st; LR = dog.LR; K = 2.66; CX, GY, FX = 482., 592., 168.5
RAW = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art/raw/')
FOX = dict(kitsune=dict(CX=369, SY=520, BX=215, H=.50/600, tex=2048, tris=19000, rough=.95))
U3 = lambda x, py, X=0: (X*K, (x-CX)*K, (GY-py)*K)      # 絵の点 → 立体の点（X は左右の px）
ip = lambda q, *P: np.interp(q, [a for a, _ in P], [b for _, b in P])
# ---- 横の絵の輪郭。毛先は絵の濃淡から取り、尾・首飾り・奥の足との境だけを線で切る
TRUNK = [(355, 352), (360, 380), (362, 400), (367, 420), (375, 430), (387, 444), (397, 454), (408, 463), (420, 469), (436, 473), (455, 472), (472, 469), (490, 463), (502, 456), (514, 451), (526, 452), (545, 468), (575, 468), (586, 455), (588, 440), (584, 426), (577, 410), (566, 396), (556, 386), (546, 377), (520, 372), (480, 374), (462, 366), (452, 361), (440, 357), (433, 349), (430, 335), (424, 318), (412, 300), (400, 293), (380, 300), (362, 330)]
# ---- 頭は、顔の拡大図から（u, v = 横顔の拡大図の px, 正面の拡大図は x 180 が中心）
MZ = 1.08; UK = lambda y: (y+332)/np.where(y < -332, MZ, 1.24)+452      # 横顔の px ← 前後の位置。鼻先は三面図の長さに合わせる
UV = lambda u, v: (357.2+(u-452)*(MZ/K if u < 452 else .4662), 326.2+(v-210)*.3985)
SKULL = [(350, 265), (353, 257), (362, 253), (376, 239), (398, 219), (404, 208), (401, 196), (403, 184), (411, 171), (424, 156), (440, 143), (460, 132), (480, 127), (500, 126), (535, 127), (556, 136), (574, 156), (586, 182), (592, 214), (592, 244), (590, 272), (562, 286), (530, 288), (500, 285), (475, 281), (450, 283), (430, 290), (410, 296), (392, 298), (378, 296), (366, 288), (356, 277)]
ROWS = ((115, ((440, 28), (470, 46), (500, 46), (540, 50), (600, 44))), (140, ((430, 28), (460, 50), (500, 62), (540, 72), (600, 64))), (165, ((418, 22), (440, 37), (470, 55), (510, 76), (545, 86), (605, 76))), (187, ((405, 23), (425, 30), (450, 47), (480, 66), (515, 88), (550, 97), (610, 86))),
        (209, ((400, 20), (425, 22), (440, 29), (455, 39), (480, 60), (510, 84), (545, 100), (615, 90))), (230, ((375, 17), (400, 21), (430, 25), (455, 38), (480, 55), (510, 78), (545, 98), (615, 88))), (250, ((352, 13), (370, 20), (400, 25), (430, 29), (455, 38), (480, 50), (510, 64), (540, 80), (610, 74))),
        (266, ((350, 14), (370, 22), (400, 27), (430, 30), (455, 36), (480, 42), (510, 52), (540, 64), (610, 62))), (285, ((358, 14), (380, 22), (400, 25), (430, 27), (455, 30), (480, 34), (510, 41), (540, 49), (600, 50))), (300, ((370, 14), (410, 18), (455, 23), (500, 32), (540, 46))))
HEAD = [UV(*q) for q in SKULL]
F2 = lambda v: np.interp(v, (47, 110, 140, 168, 193, 209, 222, 235, 265, 287, 297), (45, 108, 145, 174, 202, 218, 237, 252, 296, 314, 323))      # 横顔の高さ → 正面の絵の高さ（正面の絵は、少しうつむいている）


def skull(s):
    from scipy.interpolate import PchipInterpolator as PC, RegularGridInterpolator as RG
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; ug, vg = np.arange(330, 640, 2.), np.arange(100, 312, 2.); w = PC([r[0] for r in ROWS], A([ndi.gaussian_filter1d(ip(ug, *r[1]), 4) for r in ROWS]), axis=0)(np.clip(vg, 115, 300))
    U, V = np.meshgrid(ug, vg); bl = lambda u, v, a, b: np.exp(-((U-u)/a)**2-((V-v)/b)**2); w = w-4.*bl(453, 212, 17, 8)+3.*bl(462, 193, 24, 7)+2.2*bl(453, 210, 8, 5.5)      # 眼窩, 眉の張り, 目玉
    m = poly(SKULL, k=1); D = ndi.gaussian_filter(ndi.distance_transform_edt(m), 1.2); O = ndi.distance_transform_edt(~m); cap = ip(np.arange(1024.), (360, 12), (420, 20), (480, 40), (560, 46)); t = np.clip(D/cap, 0, 1); e = np.sqrt(1-(1-t)**2)
    u, v = np.meshgrid(UK(Y), 210+(707-Z)/1.06, indexing='ij'); H = RG((vg, ug), w, bounds_error=False, fill_value=None)(np.stack([np.clip(v, 100, 310), np.clip(u, 330, 638)], -1))*1.02; c = lambda q: ndi.map_coordinates(q, [v, u], order=1, mode='nearest'); H = H*c(e); o = c(O)*1.1; gy, gz = np.gradient(ndi.gaussian_filter(H, 1.), s.h); g = np.minimum(np.sqrt(1+gy**2+gz**2), 3)
    dx = np.abs(X)[:, None, None]; return np.where(o[None] > .4, np.hypot(o[None], np.maximum(dx-5, 0)), (dx-H[None])/g[None]).astype(np.float32)


def ears(s):
    """耳：正面の拡大図の輪郭。斜め外を向き、前は深くくぼむ"""
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; P = [(80, 44), (77, 60), (75, 90), (78, 125), (84, 150), (94, 178), (120, 178), (140, 162), (152, 140), (154, 118), (140, 104), (120, 86), (100, 62), (86, 46)]; m = poly([(a, b) for a, b in P], k=2); D = ndi.gaussian_filter(ndi.distance_transform_edt(m)/2, 1.5); O = ndi.distance_transform_edt(~m)/2; lowz = np.where(Z < 705, 705-Z, -99)[None, None]
    a, v = np.meshgrid(180-np.abs(X)/1.02, (706-Z)/1.03+215, indexing='ij'); c = lambda q: ndi.map_coordinates(q, [v*2, a*2], order=1, mode='nearest'); d, o = c(D), c(O); th = ip(v, (44, 3), (80, 8), (120, 15), (170, 22))*np.sqrt(1-(1-np.clip(d/16, 0, 1))**2); yc = (-332+(524-452)*1.24)+ip(v, (44, 14), (170, 0))+(152-a)*.62-40      # 外の縁ほど、後ろ
    dy = Y[None, :, None]-yc[:, None]; f = np.where(o[:, None] > .4, np.hypot(o[:, None], np.maximum(np.abs(dy)-3, 0)), (np.abs(dy)-th[:, None])*.85); dig = np.clip((d-3.5)/9, 0, 1); dig = dig*dig*(3-2*dig)*ip(v, (50, .7), (90, 1.05), (140, 1.15), (165, .5)); f = np.maximum(f, np.where(d[:, None] > 3.5, (yc-th+dig*th*1.45)[:, None]-Y[None, :, None], -99)*.8); f = np.maximum(f, lowz); return f.astype(np.float32)


FDX = 15      # 横の絵では、左右の前足が前後にずれて描かれている（手前 442, 奥 415）。立つ所は、その間
FLEG = [(424, 440), (464, 436), (468, 476), (462, 492), (456, 520), (451, 545), (452, 564), (447, 578), (444, 594), (424, 600), (404, 598), (406, 584), (418, 577), (426, 572), (430, 560), (429, 530), (429, 500), (428, 482), (424, 466)]
HLEG = [(524, 430), (527, 452), (530, 470), (534, 488), (544, 504), (560, 517), (571, 530), (576, 545), (575, 568), (562, 575), (556, 586), (557, 594), (592, 594), (595, 575), (597, 550), (599, 524), (588, 508), (581, 494), (582, 480), (588, 455), (587, 438), (580, 416), (560, 404), (540, 408)]
EAR = [(126, 300), (125, 280), (126, 266), (130, 260), (136, 262), (147, 276), (157, 288), (162, 292), (154, 304), (143, 313), (136, 320), (130, 313)]
FRONT = [(125, 264), (133, 260), (160, 290), (178, 290), (204, 260), (211, 266), (210, 300), (207, 318), (218, 335), (209, 352), (206, 362), (212, 385), (214, 420), (214, 440), (206, 462), (200, 480), (180, 478), (168, 485), (158, 478), (136, 478), (130, 460), (124, 440), (124, 420), (126, 385), (132, 362), (129, 350), (120, 335), (131, 318), (126, 300)]
LIP = ((315, 353), (318.2, 353.2), (323.9, 355.7), (330, 356.9), (336.1, 356.9), (344.2, 354.1), (352.3, 350.1), (356.4, 348.5), (361.9, 347.7), (372, 347.7))      # 口の線
HINGE = U3(367, 347); Q3 = 3


def poly(P, wh=(1024, 768), k=Q3):
    import cv2
    m = np.zeros((wh[1]*k, wh[0]*k), np.uint8); cv2.fillPoly(m, [np.round((A(P, float)+.5)*k).astype(np.int32)], 1); return m > 0


def ink(im, k=Q3):
    """絵のある所（背景の灰色でない所）"""
    import cv2
    a = cv2.GaussianBlur(im, (0, 0), .6).astype(np.float32); d = np.maximum(np.abs(a-134).max(2)-6, (a.max(2)-a.min(2))*1.2-4); m = cv2.resize(d, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC) > 14
    return ndi.binary_fill_holes(ndi.binary_opening(ndi.binary_closing(m, iterations=3), iterations=1))


def soft(m, q=2.6): return ndi.gaussian_filter(m.astype(np.float32), q*Q3) > .5      # 毛先のぎざぎざは形にせず、房として別に立てる


def art(n):
    import cv2
    return cv2.imread(f'{RAW}{n}.jpg')


def puff(m, win, p=2.1):
    """輪郭の中での、丸みの割合（0=縁, 1=真ん中）と、縁の外への距離"""
    D = ndi.distance_transform_edt(m)/Q3; q = ndi.zoom(ndi.maximum_filter(D[::Q3, ::Q3], size=win), Q3, order=1)[:m.shape[0], :m.shape[1]]; R = np.maximum(ndi.gaussian_filter(q, win*Q3*.3), 1.); t = np.clip(D/R, 0, 1); return (1-(1-t)**p)**(1/p), ndi.distance_transform_edt(~m)/Q3


def solid(s, m, W, cx, win, p=2.1, view='side', yc=None):
    """輪郭 m を、左右の厚み W(x,py) で膨らませた塊（s の格子の上の値）"""
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; h, out = puff(m, win, p); c = lambda a, u, v: ndi.map_coordinates(a, [(v+.5)*Q3-.5, (u+.5)*Q3-.5], order=1, mode='nearest')
    if view == 'side':
        u, v = np.meshgrid(Y/K+CX, GY-Z/K, indexing='ij'); H = c(h, u, v)*W(u, v)*K; o = c(out, u, v)*K; dx = np.abs(X[:, None, None]-(cx(u, v)*K)[None]); return np.where(o[None] > .3, np.hypot(o[None], np.maximum(dx-6, 0)), dx-H[None]).astype(np.float32)
    u, v = np.meshgrid(X/K+FX, GY-Z/K, indexing='ij'); H = (c(h, u, v)*W(u, v)*K)[:, None]; o = (c(out, u, v)*K)[:, None]; dy = np.abs(Y[None, :, None]-((yc(u, v)-CX)*K)[:, None]); return np.where(o > .3, np.hypot(o, np.maximum(dy-6, 0)), dy-H).astype(np.float32)


def smin(a, b, k): r = np.maximum(k-np.abs(a-b), 0)/k; return np.minimum(a, b)-r*r*k/4


def sweep(P, r, n=8, flat=None):
    """線に沿った筒（網をじかに作る）"""
    P = A(P, float); m = len(P); V = []; up = A([.3, .2, .93]); r = np.broadcast_to(r, m)
    for i in range(m):
        t = P[min(i+1, m-1)]-P[max(i-1, 0)]; t /= np.linalg.norm(t); a = np.cross(t, up); a /= np.linalg.norm(a); b = np.cross(t, a); q = np.arange(n)*2*np.pi/n; V.append(P[i]+(np.cos(q)[:, None]*a+np.sin(q)[:, None]*b)*r[i])
    F = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n) for i in range(m-1) for j in range(n)]+[(i*n+j, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(m-1) for j in range(n)]+[(0, j+1, j) for j in range(1, n-1)]+[((m-1)*n, (m-1)*n+j, (m-1)*n+j+1) for j in range(1, n-1)]
    return np.vstack(V), A(F, np.int64)


def join(L):
    V, F, b = [], [], 0
    for v, f in L: V.append(v); F.append(f+b); b += len(v)
    return np.vstack(V).astype(np.float32), np.vstack(F).astype(np.int64)


NECK = [(0, 438, 355), (22, 434, 361), (37, 426, 375), (40, 415, 391), (34, 399, 404), (20, 381, 411), (0, 367, 413)]      # 注連縄の道筋（左右 px, 横の絵の x, 高さ）


def ring(s):
    """首の周りの縄の芯。体の表面から、縄の太さの半分だけ浮かせる"""
    import copy; s = copy.copy(s); s.f = ndi.gaussian_filter(s.f, 4.)
    P = NECK+[(-a, b, c) for a, b, c in NECK[-2:0:-1]]; P = A([U3(b, c, a) for a, b, c in P]); P = np.vstack([P[-3:], P, P[:3]]); C = dog.curve(np.c_[P, np.ones(len(P))], 12)[36:36-36+12*12+1, :3] if 0 else dog.curve(np.c_[P, np.ones(len(P))], 12)[:, :3]; i0 = 3*12; C = C[i0:i0+12*12+1]; c0 = C[:-1].mean(0)
    for i in range(len(C)): C[i] = lift(s, C[i], C[i]-c0, 10)
    for _ in range(4): C[:-1] = .5*C[:-1]+.25*np.roll(C[:-1], 1, 0)+.25*np.roll(C[:-1], -1, 0); C[-1] = C[0]
    return C


def val(s, p): return ndi.map_coordinates(s.f, ((A(p, float)-s.lo)/s.h).T, order=1, mode='nearest')


def lift(s, p, d, r):
    """p を d の向きへ動かし、表面から r だけ離れた所に置く"""
    d = A(d, float)/np.linalg.norm(d); t = np.arange(-60, 90, 1.); f = val(s, p+t[:, None]*d); i = np.flatnonzero(f < 0); return p+d*((t[i[-1]] if len(i) else 0)+r)


def dress(s):
    rope, bell, paper, straw = [], [], [], []; C = ring(s); m = len(C); T = np.gradient(np.vstack([C[-3:-1], C, C[1:3]]), axis=0)[2:-2]; T /= np.linalg.norm(T, axis=1)[:, None]; ax = C[:-1].mean(0)
    for k in range(3):
        P = []
        for i in range(m): u = np.cross(T[i], C[i]-ax); u /= np.linalg.norm(u); v = np.cross(T[i], u); a = i/(m-1)*2*np.pi*8+k*2*np.pi/3; P.append(C[i]+(u*np.cos(a)+v*np.sin(a))*8)
        rope.append(sweep(P, 9.6, 7))
    top = C[0]+A([0, 0, 6]); rope.append(sweep([top+A(q) for q in ((-14, 4, 8), (-6, -8, 16), (8, 4, 18), (16, 8, 6), (0, 14, 2), (-14, 4, 8))], 8.5, 7))
    for q in (1, -1): straw.append(sweep([top+A(o) for o in ((q*6, 4, 10), (q*20, 14, 24), (q*32, 20, 32), (q*42, 26, 34))], [5, 5, 7, 9], 8))
    bs = []
    for X, x, py, r, d in ((0, 368, 436, 30, (0, -1, 0)), (38, 414, 417, 20, (1, -.35, 0)), (-38, 414, 417, 20, (-1, -.35, 0))): c = lift(s, A(U3(x, py, X)), d, r*.80); bs.append((c, r))
    for c, r in bs:
        q = np.linspace(-1, 1, 13); bell.append(sweep([c+A([0, .001*i, r*v]) for i, v in enumerate(q)], [r*max(.06, np.sqrt(1-v*v)) for v in q], 18)); bell.append(sweep([c+A([0, 0, r*v]) for v in (-.10, -.07, .07, .10)], [r*.97, r*1.09, r*1.09, r*.97], 18)); bell.append(sweep([c+[0, 0, r*.92], c+[0, 5, r*1.3], c+[0, 14, r*1.7]], [r*.2]*3, 6))
    c, r = bs[0]; straw.append(sweep([c+[0, 0, -r*.95], c+[0, 3, -r-10], c+[0, 6, -r-20], c+[0, 9, -r-58]], [5, 8, 9, 19], 12))
    for q in (1, -1): p = lift(s, A(U3(436, 382, q*38)), (q, .3, 0), 10); straw.append(sweep([p, p+[q*5, 3, -10], p+[q*7, 5, -18], p+[q*12, 10, -46]], [6, 8, 7, 15], 10))
    for q in (1, -1):
        V, F = [], []; p0 = lift(s, A(U3(385, 419, q*21)), (q*.45, -1, 0), 9); n = A([q*.45, -1., 0]); n /= np.linalg.norm(n); e = np.cross(n, [0, 0, 1.])*q
        for i in range(4):      # 紙垂：四枚の菱が、互い違いに下がる
            b = len(V); h = 22; o = e*(7 if i % 2 else -7); p = p0+A([0, 0, -h*i]); p = lift(s, p, n, 15)
            for t in (0, 2.4): V += [p+o-e*13+n*t+[0, 0, 6], p+o+e*13+n*t-[0, 0, 6], p+o+e*13+n*t-[0, 0, 6+h], p+o-e*13+n*t+[0, 0, 6-h]]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): F += [(b+f[0], b+f[1], b+f[2]), (b+f[0], b+f[2], b+f[3])]
        paper.append((A(V), A(F)))
    return dict(Rope=join(rope), Bells=join(bell), Paper=join(paper), Straw=join(straw)), bs


def build():
    F_ = dog.field(); im = art('kitsune_sheet'); I = ink(im); s = F_((-150, -470, -4), (150, 330, 896), 2.4); X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; o = []; one = lambda c: lambda u, v: np.full_like(u, c)
    claw = []; f = solid(s, soft(poly(TRUNK) & I, 3.4), lambda x, y: np.minimum(ip(x, (360, 38), (400, 42), (432, 45), (480, 37), (530, 41), (560, 40), (588, 32)), ip(y, (300, 20), (340, 25), (358, 29), (380, 37), (415, 45), (445, 40), (475, 31))), one(0.), 61)
    for g in (1, -1):
        a = solid(s, soft(np.roll(poly(FLEG) & I, -FDX*Q3, 1), 1.1), lambda x, y: ip(y, (440, 17), (470, 14), (490, 12), (510, 10), (530, 8.4), (560, 9), (574, 10), (592, 10)), lambda x, y: g*ip(y, (440, 23), (480, 20), (560, 20), (585, 21.5)), 17)
        b = solid(s, soft(poly(HLEG) & I, 1.3), lambda x, y: ip(y, (420, 17), (460, 17), (490, 13), (512, 9.5), (530, 8), (560, 9), (574, 10), (590, 10)), lambda x, y: g*ip(y, (420, 24), (470, 27), (525, 29), (560, 34), (585, 36)), 21)
        for q, X0, x0, y0 in ((0, 21.5, -FDX, 0), (1, 36, 153, -5)):      # 足先：丸い甲に、四本の指
            E = lambda X_, x, py, rx, ry, rz: (np.sqrt(((X[:, None, None]/K-X_)/rx)**2+((Y[None, :, None]/K+CX-x-x0)/ry)**2+((GY-Z[None, None, :]/K-py-y0)/rz)**2)-1)*min(rx, rz)*K
            w = E(g*X0, 430, 586, 10.5, 13, 10); cut = np.where(GY-Z[None, None, :]/K > 576+y0, (422+x0-(Y[None, :, None]/K+CX))*K, -99)
            for i, (dx, x, r) in enumerate(((-9.9, 419, 3.9), (-3.4, 413.5, 4.2), (3.4, 413.5, 4.2), (9.9, 419, 3.9))): w = smin(w, E(g*X0+dx, x, 591.5, r, 11.5, 8), 1.5); X_ = g*X0+dx; claw.append(sweep([U3(x+x0+o_, p_+y0, X_) for o_, p_ in ((-7, 590), (-12.5, 591), (-16, 595), (-17.5, 599.3))], [6, 5.4, 3.8, .6], 7))
            if q: b = smin(np.maximum(b, cut), w, 12)
            else: a = smin(np.maximum(a, cut), w, 12)
        f = smin(smin(f, a, 26), b, 26)
    lw = lambda x: ip(x, (309, 3.5), (313, 5.5), (320, 7.5), (328, 9), (336, 10.5), (343, 12.5), (350, 15), (357, 18), (365, 23), (374, 31), (384, 39), (395, 42), (410, 35))
    hd = skull(s)
    ys = Y[None, :, None]/K+CX; zl = (GY-ip(ys, *LIP))*K; zz = Z[None, None, :]; front = ys < 367      # 口の線で、上と下に分ける
    pit = lambda r, x, py, w: np.sqrt(((X[:, None, None])/(w*K))**2+((ys-x)/r)**2+(((GY-zz/K)-py)/3.6)**2)-1      # 口の中のくぼみ
    up = np.where(front, np.maximum(hd, zl-zz), hd); up = np.maximum(up, -pit(16, 341, 354, 6)*9)
    f = smin(f, up, 10); f = np.where(front & (zz < zl) & (ys < 361.5), np.maximum(f, (ys < 361.5)*8.), f); jf = np.maximum(np.maximum(hd+.8, zz-zl), (ys-362)*K); jf = np.maximum(jf, -pit(15, 341, 355, 5)*9)
    er = ears(s); f = smin(f, er, 7)
    s.f = f.astype(np.float32); tuft = dog.tufts(s); r = np.random.default_rng(5)
    def tf(X, x, py, d, v, L, w, k=9, li=.20): p = s.shoot(U3(x, py, X), d); tuft(p, v, L, w, k, li)
    for g in (1, -1):
        for u, v, L, w, d in ((540, 190, 40, 6, (.80, .50, -.02)), (536, 202, 50, 7, (.95, .42, -.10)), (532, 214, 60, 7.5, (1.0, .36, -.16)), (530, 226, 54, 7.5, (.92, .36, -.34)), (526, 238, 50, 7, (.80, .38, -.55)), (518, 250, 46, 7, (.62, .40, -.78)), (508, 262, 42, 6.5, (.42, .42, -.90)), (560, 206, 54, 7, (.72, .75, -.16)), (558, 224, 56, 7, (.62, .78, -.40)), (552, 244, 52, 7, (.45, .70, -.70))): x, py = UV(u, v); tf(g*4, x, py, (g, .0, 0), (g*d[0], d[1], d[2]), L*.95, w*.9, 7, .12)      # 頬の毛。横へ張り、先は後ろへ流れる
        for py in range(366, 408, 9):      # 首の横と前
            for a in (.25, .8, 1.35, 1.9): c = 412-(py-366)*.35; tf(0, c, py, (g*np.sin(a), -np.cos(a), .0), (g*np.sin(a)*.25, .15+.3*(a > 1.2), -1), r.uniform(34, 52), r.uniform(9, 13), 13, .09)
        for py in range(424, 474, 10):
            for a in (.15, .55, 1.0): tf(0, 420, py-6*np.sin(a), (g*np.sin(a), -np.cos(a), 0), (g*np.sin(a)*.2, .35, -1), r.uniform(30, 46), r.uniform(8, 12), 13, .09)
        for py in range(424, 500, 9):
            for a in (.0, .5, 1.0): tf(g*24, 556, py, (g*np.sin(a), np.cos(a), 0), (g*.1, .30, -1), r.uniform(34, 50), r.uniform(5, 8), 14, .05)      # 腿の後ろ
        for x in range(466, 526, 8): tf(g*10, x, 440, (g*.35, 0, -1), (0, .9, -.35), r.uniform(30, 44), r.uniform(5, 7), 12, .06)      # 腹
        for py in range(476, 516, 9): tf(g*20, 440-FDX, py, (g*.2, 1, 0), (0, .35, -1), 30, 7, 9, .12)      # 肘
    for i in range(24): x = 404+i*6.; tf(((-7, 7, 0)[i % 3]), x, 400 if x > 440 else 372, (0, .35*(x < 440), 1), (0, 1, .02-.5*(x < 440)), r.uniform(32, 46)*(1-.6*st((i-15)/5)), r.uniform(6, 9)*(1-.4*st((i-15)/5)), 14, .05)      # 首すじから背
    g = np.argwhere(np.abs(s.f) < 9); p = s.lo+g*s.h; sf = ndi.gaussian_filter(s.f, 2.); n = np.stack([np.gradient(sf, axis=a_)[tuple(g.T)] for a_ in range(3)], 1); n /= np.linalg.norm(n, axis=1)[:, None]+1e-6; fl = flow(p, n); vol = ndi.gaussian_filter(r.standard_normal((96,)*3).astype(np.float32), .9, mode='wrap'); fl = fl+.22*np.sin(p @ A([.031, .043, .021]))[:, None]*np.cross(n, fl); ups = [sum(ndi.map_coordinates(vol, ((p+fl*t)/q_).T % 95, order=1, mode='wrap')*(1.25-.5*(t/l_+.5)) for t in np.linspace(-l_/2, l_/2, 8)) for q_, l_ in ((5.2, 58), (9.5, 96))]; bump = 1.15*ups[0]/ups[0].std()+1.7*ups[1]/ups[1].std()      # 流れに沿った毛束の凹凸
    py_ = GY-p[:, 2]/K; px_ = p[:, 1]/K+CX; am = (1-.62*st((py_-478)/40)-.25*st((py_-540)/30))*(1-.88*st((400-px_)/14)*st((372-py_)/14))*(1-.9*(ndi.map_coordinates(er, g.T, order=0) < 6)); s.f[tuple(g.T)] -= (bump*am).astype(np.float32)
    f = np.maximum(s.f, .7-zz); s.f = f.astype(np.float32); j = F_.__new__(F_); j.lo, j.h, j.n = s.lo, s.h, s.n; j.f = jf.astype(np.float32); s.f = ndi.gaussian_filter(s.f, .5); j.f = ndi.gaussian_filter(j.f, .5)-.7
    o += [('Body', s, .70), ('Jaw', j, .06)]; up_, lo_ = [], []      # 牙：閉じている時は、口の中へ寝かせておく
    for g in (1, -1):
        up_.append(sweep([U3(328, 354, g*3.0), U3(327.7, 357, g*2.9), U3(328.5, 359.4, g*2.7)], [5, 3.6, .8], 7)); lo_.append(sweep([U3(326, 359, g*3.4), U3(325.5, 355, g*3.6), U3(326, 350.8, g*3.4)], [5.6, 4.4, .8], 7))
        for i in range(5): x = 332+i*4.6; py = ip(x, *LIP); w = lw(x)*.48; h = (2.2, 2.0, 2.5, 2.7, 2.2)[i]; up_.append(sweep([U3(x, py-1.2, g*w), U3(x+.3, py+h, g*w)], [5.2, .8], 6)); lo_.append(sweep([U3(x+1.8, py+1.4, g*w*.86), U3(x+2.1, py-h*.9, g*w*.86)], [4.8, .8], 6))
        for i in range(3): up_.append(sweep([U3(327, 355.8, g*(.8+i*1.0)), U3(327.1, 357.7, g*(.8+i*1.0))], [2.6, 1.2], 5)); lo_.append(sweep([U3(325, 359.2, g*(.8+i*1.0)), U3(325.1, 357.2, g*(.8+i*1.0))], [2.4, 1.1], 5))
    D, bs = dress(s); o += [('Teeth', join(up_), None), ('TeethLow', join(lo_), None), ('Rope', D['Rope'], .12), ('Bells', D['Bells'], None), ('Paper', D['Paper'], None), ('Straw', D['Straw'], None), ('Claws', join(claw), None)]
    np.savez(f'{os.environ["WORK"]}/fox_pts.npz', f=s.f.astype(np.float16), lo=s.lo, h=s.h, bell=A([(*c, r) for c, r in bs]), ear=er.astype(np.float16)); return o


# ---- 尾：拡大図の一本を、そのまま膨らませる
ANG = [np.radians(q) for q in (0, 29, -29, 53, -53, 87, -87, 115, -115)]; BOX = (60, 412, 676, 724); TA = [(66, 560), (130, 555), (200, 560), (270, 580), (340, 605), (410, 612), (470, 595), (520, 555), (565, 515), (610, 470), (662, 425)]
BACK = [np.radians(q) for q in (27, 35, 35, 41, 41, 44, 44, 44, 44)]; TLEN = 610.
PROF = ((0, 15), (.06, 21), (.16, 34), (.30, 49), (.44, 57), (.54, 56), (.64, 46), (.74, 31), (.84, 18), (.93, 8), (1, 1))      # 太さ（半幅）


def path(i, n=121):
    """i 番目の尾の芯：付け根では外へ垂れ、先ほど上へ反る。点, 向き, 反る向き, 厚みの向き"""
    t = np.linspace(0, 1, n); a = ANG[i]; g = np.sign(a) if i else 1.; o = np.radians(np.where(i == 0, 30*np.sin(2*np.pi*(t*.98+.04)), 44-150*t**1.5+138*st((t-.70)/.30))); th = a+g*o; b = BACK[i]*(1.12-.35*t); e = np.c_[np.sin(th), 0*t, np.cos(th)]; T = e*np.cos(b)[:, None]+np.outer(np.sin(b), [0, 1., 0]); P = np.array([0, 222, 492.])+np.vstack([[0, 0, 0], np.cumsum((T[1:]+T[:-1])/2, 0)*TLEN/(n-1)]); N = np.c_[-np.cos(th), 0*t, np.sin(th)]*(g if i else 1.); N = N-T*(N*T).sum(1)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; return P, T, N, np.cross(T, N)


def tail_mesh():
    """(u, v, 厚み) の網と、絵の座標。u, v は拡大図の px"""
    import cv2
    im = art('kitsune_parts'); x0, y0, x1, y1 = BOX; a = cv2.GaussianBlur(im[y0:y1, x0:x1], (0, 0), .7).astype(np.float32); c = a.max(2)-a.min(2); bg = (np.abs(a.mean(2)-131) < 26) & (a[..., 0]-a[..., 2] < 40) & (c < 40); l, _ = ndi.label(bg); m = ~np.isin(l, np.unique(np.r_[l[0], l[-1], l[:, 0], l[:, -1]])[1:] if 0 else [k for k in np.unique(np.r_[l[0], l[-1], l[:, -1]]) if k])
    m = ndi.binary_fill_holes(ndi.binary_opening(m, iterations=1)); l, n = ndi.label(m); m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); y, x = np.mgrid[0:m.shape[0], 0:m.shape[1]]; o = ndi.binary_opening(np.pad(m, 20, mode='edge'), ndi.generate_binary_structure(2, 1), iterations=9)[20:-20, 20:-20]; tip = poly([(560, 520), (590, 440), (640, 405), (676, 405), (676, 445), (640, 480), (600, 520)], k=1)[y0:y1, x0:x1]; m = m & (ndi.binary_dilation(o, iterations=4) | tip); l, n = ndi.label(m); m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); return m, a      # 細かなとげは落とし、大きな炎の流れだけを残す


def lock(P, V, N, L, w, lift, bend, pt=3, th=.40):
    """先の尖った毛束。P 付け根, V 流れ, N 面の向き → 点, 三角形, 先への割合, 幅の割合"""
    V = V/np.linalg.norm(V); s_ = np.cross(V, N); s_ /= np.linalg.norm(s_); o, u = [], []; T = (0, .42, 1) if pt == 3 else (0, .3, .65, 1)
    for t in T:
        c = P+V*L*t+N*(L*(lift*t-.30*lift*t*t)-w*.35*(t == 0))+bend*L*t*t; r = w*(.72, 1., .02)[T.index(t)] if pt == 3 else w*(.7, 1., .6, .02)[T.index(t)]
        for a in (-1, 0, 1): o.append(c+s_*r*a+N*r*th*(a == 0)); u.append((t, a))
    f = [q for j in range(len(T)-1) for k in range(3) for q in ((j*3+k, j*3+(k+1) % 3, (j+1)*3+(k+1) % 3), (j*3+k, (j+1)*3+(k+1) % 3, (j+1)*3+k))]
    o, f = A(o), A(f); c = o.mean(0); q = np.einsum('ij,ij->i', o[f[:, 0]]-c, np.cross(o[f[:, 1]]-o[f[:, 0]], o[f[:, 2]]-o[f[:, 0]])).sum(); return o, f if q > 0 else f[:, ::-1], A(u, float)


def extra():
    """九本の尾と、体の輪郭に立つ毛束。絵は一枚を共に使う"""
    m, k = 42, 12; o = []; r = np.random.default_rng(8)
    for i in range(9):
        P, T, N, B = path(i); t = np.linspace(0, 1, m+1); at = lambda q: np.stack([np.interp(t, np.linspace(0, 1, len(q)), q[:, c]) for c in range(3)], 1); P, N, B = at(P), at(N), at(B); w = np.interp(t, [a for a, _ in PROF], [b for _, b in PROF]); w = ndi.gaussian_filter1d(w, 1.2, mode='nearest'); w[-1] = .6; V, U = [], []; ph = r.uniform(0, 1, k)
        for j in range(m+1):
            for q in range(k+1):
                f = 2*np.pi*q/k; c, z = np.cos(f), np.sin(f); u = t[j]; saw = (u*8.5+ph[q % k]*.8) % 1; h = w[j]*(1+(.13*saw**1.5-.03)*st(u/.15)*(1-st((u-.86)/.12))); V.append(P[j]+N[j]*c*h+B[j]*z*h*.78); U.append((.004+.992*u, q/k*2 if q <= k/2 else 2-q/k*2))      # 絵は、左右で折り返す
        F = [q for j in range(m) for a in range(k) for q in ((j*(k+1)+a, j*(k+1)+a+1, (j+1)*(k+1)+a+1), (j*(k+1)+a, (j+1)*(k+1)+a+1, (j+1)*(k+1)+a))]; V, U, F = A(V), A(U), A(F); u = np.repeat(t, k+1)
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0), np.cross(V[F[:, 1]]-V.mean(0), V[F[:, 2]]-V.mean(0))).sum() < 0: F = F[:, ::-1]
        def add(v_, f_, u_, j):
            nonlocal V, F, U, u
            F = np.vstack([F, f_+len(V)]); V = np.vstack([V, v_]); U = np.vstack([U, u_]); u = np.r_[u, np.full(len(v_), t[j])]
        for u0, g, L in ((.60, 1, 96), (.66, -1, 104), (.74, 1, 84), (.80, -1, 66)):      # 先へ流れる、炎の舌
            j = int(u0*m); q = P[j]+N[j]*g*w[j]*.45; T_ = P[min(j+3, m)]-P[j]; T_ /= np.linalg.norm(T_); d = np.linspace(0, 1, 6)[:, None]; v_, f_ = sweep(q+T_*L*d+N[j]*g*L*(.62*d-.95*d**2+.60*d**3), [w[j]*.46, w[j]*.44, w[j]*.34, w[j]*.22, w[j]*.10, .5], 5); d = np.repeat(np.linspace(0, 1, 6), 5); add(v_, f_, np.c_[np.clip(u0+.02+d*(.97-u0), 0, 1), .5+.2*np.cos(np.tile(np.arange(5), 6)*np.pi*.4)], j)
        for n in range(15):      # 縁の毛束
            u0 = .10+.50*(n+r.uniform(0, .8))/15; j = int(u0*m); a = (0, np.pi)[n % 2]+r.uniform(-.55, .55)+(np.pi/2*r.choice((-1, 1)) if n % 5 == 4 else 0); nn = N[j]*np.cos(a)+B[j]*np.sin(a); T_ = P[min(j+3, m)]-P[j]; T_ /= np.linalg.norm(T_); L = r.uniform(50, 78)*(.6+.9*u0); v_, f_, q_ = lock(P[j]+(N[j]*np.cos(a)+B[j]*np.sin(a)*.78)*w[j]*.93, T_, nn, L, r.uniform(9, 14), .17, 0*nn, th=.12); add(v_, f_, np.c_[np.clip(u0+q_[:, 0]*L/TLEN, 0, .98), np.clip((a/np.pi) % 1, .08, .92)+q_[:, 1]*.03], j)
        a, b, c = st((u-.02)/.18), st((u-.26)/.24), st((u-.52)/.26); o.append((f'Tail{i}', V, F, U, {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}))
    o.append(coat(19700-sum(len(q[2]) for q in o))); return o


def flow(pos, nor):
    """毛の流れ：背は後ろへ、首と胸は下へ、腿は斜め後ろへ"""
    y, z = pos[:, 1], pos[:, 2]; px, py = y/K+CX, GY-z/K; w = lambda a, b, v: st((v-a)/(b-a))[:, None]; mix = lambda a, b, w: a*(1-w)+b*w
    fl = np.zeros_like(pos)+[0, .92, -.38]; fl = mix(fl, A([[0, .38, -.92]]), w(455, 415, px)*w(490, 440, py)); fl = mix(fl, A([[0, .35, -.93]]), w(505, 535, px)*w(405, 440, py)); fl = mix(fl, A([[0, .1, -.99]]), w(470, 505, py)); fl = fl-nor*(fl*nor).sum(1)[:, None]; return fl/(np.linalg.norm(fl, axis=1)[:, None]+1e-6)


def coat(tris):
    """体の毛束。付け根の骨に丸ごと従う（伸びない）"""
    from mob_rig import chain
    Z = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(12); g = np.argwhere(np.abs(f) < .9); p = lo+g[r.permutation(len(g))[:60000]]*h; gr = lambda p_: np.stack([ndi.map_coordinates(f, ((p_+e-lo)/h).T, order=1, mode='nearest')-ndi.map_coordinates(f, ((p_-e-lo)/h).T, order=1, mode='nearest') for e in np.eye(3)*7], 1); n = gr(p); n /= np.linalg.norm(n, axis=1)[:, None]+1e-6
    px, py = p[:, 1]/K+CX, GY-p[:, 2]/K; x = np.abs(p[:, 0]); d = np.zeros(len(p))      # どこに、どれだけ生やすか
    d += 1.6*(px > 362)*(px < 425)*(py > 372)*(py < 474)*(n[:, 1] < .2)      # 首と胸
    d += 1.1*(px > 408)*(px < 440)*(py > 318)*(py < 380)*(n[:, 2] > -.3)      # うなじ
    d += .5*(px >= 432)*(px < 556)*(py > 360)*(py < 392)*(n[:, 2] > .75)      # 背の峰
    d += 1.3*(px > 440)*(px < 525)*(py > 445)*(py < 482)*(n[:, 2] < -.2)      # 腹
    d += 1.7*(px > 556)*(px < 600)*(py > 415)*(py < 505)*(n[:, 1] > .1)      # 腿の後ろ
    d += 1.2*(px > 430)*(px < 460)*(py > 470)*(py < 515)*(n[:, 1] > .3)      # 肘
    q = np.flatnonzero(r.uniform(0, 1.7, len(p)) < d); keep = []; from_ = np.zeros((0, 3))
    for i in q:
        if len(keep)*12 >= tris-12: break
        if len(keep) and (np.linalg.norm(from_-p[i], axis=1) < 15).any(): continue
        keep.append(i); from_ = np.vstack([from_, p[i]])
    i = A(keep); p, n = p[i], n[i]; fl = flow(p, n); B = {'Root': (None, (0, 0, 0))}; skel(B, {}, {}); B = {k: (a_, A(b_, float)) for k, (a_, b_) in B.items()}; W = weights('Body', p, B, chain); V, F, U, I = [], [], [], []
    for j in range(len(p)): L = r.uniform(46, 82); v_, f_, u_ = lock(p[j]-n[j]*1.6, fl[j]+r.normal(0, .05, 3), n[j], L, r.uniform(6, 9.5), .055, A([0, 0, -.03]), th=.05); F.append(f_+9*j); V.append(v_); U.append(np.c_[.24+.14*r.uniform()+u_[:, 0]*.09, r.uniform(.12, .88)+u_[:, 1]*.035]); I += [j]*9
    print('毛束', len(p)); return 'Coat', np.vstack(V), np.vstack(F), np.vstack(U), {b: q[I] for b, q in W.items() if q.max() > .01}


def tail_paint(out):
    """尾の絵：設計図の描き方で、毛束を付け根側から重ねて描く。先は、澄んだ狐火へ移る。横=付け根→先, 縦=縁から縁"""
    import cv2
    H_, W_, Q = 512, 1024, 2; r = np.random.default_rng(6); im = np.zeros((H_*Q, W_*Q, 3), np.float32); ht = np.zeros((H_*Q, W_*Q), np.float32)
    tg = r.uniform(-.075, .075, 23)
    def base(u, v):      # 三面図から拾った色（BGR）
        u = np.clip(u+np.interp(v % 1, np.linspace(0, 1, 23), tg)*np.exp(-((u-.60)/.16)**2), 0, 1); a = 1.13*np.stack([np.interp(u, (0, .07, .20, .42, .56, .63, .72, .84, 1), c) for c in ((132, 168, 210, 216, 214, 226, 234, 240, 250), (138, 176, 220, 226, 214, 208, 206, 214, 236), (142, 182, 226, 232, 212, 184, 160, 158, 196))], -1); e = np.abs(v-.5)*2; return a*(1-.17*e**2.2)[..., None]
    u, v = np.meshgrid(np.linspace(0, 1, W_*Q), np.linspace(0, 1, H_*Q)); im[:] = base(u, v)
    L_ = [(a, b) for a in np.arange(-.04, .74, .0115) for b in (np.arange(0, 1, .062)+r.uniform(0, .062))]; L_ = sorted(L_, key=lambda q: -q[0]+r.uniform(0, .02))      # 先の側から描き、付け根の毛が上に重なる
    for a, b in L_:
        a += r.uniform(-.01, .01); fire = float(st((a-.50)/.16)); L = r.uniform(.07, .13)*(1+.6*fire); w = r.uniform(.022, .040); sw = (b-.5)*.10*(1-a)+r.normal(0, .012)+fire*.035*np.sin(a*46+b*9); t = np.linspace(0, 1, 12); cu = a+L*t; cv_ = b+sw*t+.02*np.sin(t*3+b*20)*fire; hw = w*np.sin(np.pi*np.clip(t*.86+.14, 0, 1))**.8*(1-t**3); up = np.c_[cu, cv_-hw]; dn = np.c_[cu, cv_+hw]; P = np.vstack([up, dn[::-1]])*[W_*Q, H_*Q]
        x0, y0 = np.maximum(np.floor(P.min(0)).astype(int)-2, 0); x1, y1 = np.minimum(np.ceil(P.max(0)).astype(int)+2, [W_*Q, H_*Q])
        if x1-x0 < 3 or y1-y0 < 3: continue
        m = np.zeros((y1-y0, x1-x0), np.uint8); cv2.fillPoly(m, [np.round((P-[x0, y0])*8).astype(np.int32)], 255, cv2.LINE_AA, 3); m = m.astype(np.float32)/255; uu, vv = u[y0:y1, x0:x1], v[y0:y1, x0:x1]; q = np.clip((uu-a)/L, 0, 1); side = np.clip((vv-(b+sw*q))/w, -1, 1)
        c = base(uu, vv)*(1+r.normal(0, .035)); c = c*(.90+.13*q-.05*side*(1-fire))[..., None]; c = c*(1-.07*(np.sin(side*9+q*2) > .75)*(1-fire))[..., None]; hot = fire*np.exp(-(side/.42)**2)*np.sin(np.pi*q)**.7*r.uniform(0, 1)**.7; c = c*(1-.8*hot[..., None])+A([255, 252, 238.])*.8*hot[..., None]; al = (m*(1-.45*fire))[..., None]; Z = im[y0:y1, x0:x1]; Z[:] = Z*(1-al)+c*al; hh = ht[y0:y1, x0:x1]; hh[:] = hh*(1-m)+(1-side**2+.8*q)*m
        if r.uniform() < .42*(1-.75*fire):      # 毛先の墨の線
            k = np.round((np.vstack([up[6:], dn[:8:-1]])*[W_*Q, H_*Q]-[x0, y0])*8).astype(np.int32); ln = np.zeros(m.shape, np.uint8); cv2.polylines(ln, [k], False, 255, 2, cv2.LINE_AA, 3); ln = (ln/255.*r.uniform(.25, .6))[..., None]; Z[:] = Z*(1-ln)+(A([112, 118, 122.])*(1-fire)+A([196, 160, 96.])*fire)*ln
    for n_ in range(70):      # 狐火の筋：毛の中から立ち、うねりながら先へ集まる
        a = r.uniform(.46, .78); L = r.uniform(.16, .34); b = r.uniform(0, 1); t = np.linspace(0, 1, 40); cu = a+L*t; cv_ = b+(.5-b)*.30*t+.030*np.sin(t*r.uniform(5, 9)+r.uniform(0, 6))*(.3+t); w = r.uniform(.006, .017)*np.sin(np.pi*t)**.8; P = np.vstack([np.c_[cu, cv_-w], np.c_[cu, cv_+w][::-1]])*[W_*Q, H_*Q]; m = np.zeros((H_*Q, W_*Q), np.uint8); cv2.fillPoly(m, [np.round(P*8).astype(np.int32)], 255, cv2.LINE_AA, 3); al = (cv2.GaussianBlur(m, (0, 0), 2.2).astype(np.float32)/255*r.uniform(.45, .9))[..., None]; c = A([255, 253, 240.]) if n_ % 3 else A([226, 178, 104.]); im[:] = im*(1-al)+c*al
    n = ndi.gaussian_filter(r.standard_normal((H_*Q, W_*Q)).astype(np.float32), (1.3, 38)); im *= (1+.030*n/n.std())[..., None]; im = cv2.resize(np.clip(im, 0, 255), (W_, H_), interpolation=cv2.INTER_AREA); g = cv2.resize(cv2.GaussianBlur(ht, (0, 0), 2.), (W_, H_), interpolation=cv2.INTER_AREA); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); fa = 1-.7*st((np.linspace(0, 1, W_)-.55)/.15)[None]; n = np.dstack([-gx*.30*fa, gy*.30*fa, np.ones_like(g)]); n /= np.linalg.norm(n, axis=2, keepdims=True); cv2.imwrite(out+'color.jpg', im, [1, 95]); cv2.imwrite(out+'normal.png', ((n*.5+.5)*255).astype(np.uint8)[..., ::-1]); cv2.imwrite(out+'rough.jpg', np.full((512, 1024), 235, np.uint8))


def paint(nm, pos, nor):
    """三面図の絵を貼る。横を向いた面は横の絵、前を向いた顔と胸は前の絵。首飾りの下は、周りの毛で埋める。BGR"""
    import cv2
    Z = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); x, y, z = pos.T; f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(3); sm = lambda a, b, v: st((v-a)/(b-a)); im = art('kitsune_sheet').astype(np.float32); G = 4
    I = ink(art('kitsune_sheet')); side = (poly(TRUNK) | poly(HEAD) | poly(FLEG) | poly(HLEG)) & I; fr = poly(FRONT) & I; low = lambda m: m[1::Q3, 1::Q3]
    gold = ((im[..., 2]-im[..., 0]) > 30) | (im.max(2) < 92); Yp, Xp = np.mgrid[0:768, 0:1024]; nk = gold & ((Xp > 355) & (Yp > 338) & (Xp < 455) & (Yp < 475) & ~((Xp < 372) & (Yp < 362)) | (Xp > 118) & (Xp < 222) & (Yp > 370) & (Yp < 476)); nk = ndi.binary_dilation(nk, iterations=3)
    for q in ([(392, 416), (404, 416), (410, 440), (410, 456), (398, 456), (393, 432)], [(358, 412), (372, 412), (372, 450), (358, 450)], [(366, 420), (392, 420), (390, 470), (366, 474)], [(139, 418), (156, 418), (156, 458), (139, 458)], [(182, 418), (200, 418), (200, 458), (182, 458)], [(156, 424), (182, 424), (180, 474), (158, 474)]): nk |= low(poly(q))
    im = cv2.inpaint(im.astype(np.uint8), nk.astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(np.float32)
    im0 = im.copy(); e_ = low(poly([(362, 306), (368, 288), (380, 256), (390, 258), (402, 290), (406, 320), (394, 322), (380, 310)])); im = cv2.inpaint(im.astype(np.uint8), e_.astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(np.float32)      # 横顔の絵の耳は、頭の地肌には写さない
    k_ = low(poly([(545, 420), (600, 420), (600, 500), (545, 500)]) | poly([(470, 420), (530, 420), (530, 480), (470, 480)])) & (im.max(2) < 120); im = cv2.inpaint(im.astype(np.uint8), ndi.binary_dilation(k_, iterations=2).astype(np.uint8), 4, cv2.INPAINT_TELEA).astype(np.float32)      # 墨の濃い影は、毛の色に戻す
    def view(m, e=2, im=im):
        m = ndi.binary_erosion(low(m), iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); q = im[tuple(i)]; q = cv2.resize(q, None, fx=G, fy=G, interpolation=cv2.INTER_CUBIC); return np.clip(q+.15*(q-cv2.GaussianBlur(q, (0, 0), 3.2)), 0, 255)
    smp = lambda q, u, v: np.stack([ndi.map_coordinates(q[..., c], [(v+.5)*G-.5, (u+.5)*G-.5], order=1, mode='nearest') for c in range(3)], 1); px, py = y/K+CX, GY-z/K; px = px+FDX*sm(455, 482, py)*(y < 40)
    sm_ = low(side); D = ndi.distance_transform_edt(sm_).astype(np.float32); R_ = ndi.gaussian_filter(ndi.maximum_filter(D, size=19), 3); Do = ndi.distance_transform_edt(~sm_).astype(np.float32); Ds = ndi.gaussian_filter(D-Do, 2.); gy, gx = np.gradient(Ds); gl = np.hypot(gx, gy)+1e-3; at = lambda q: ndi.map_coordinates(q, [py, px], order=1, mode='nearest')      # 縁を回り込む面は、絵を内側へ巻き取って写す（引き伸ばした縞にしない）
    t = (1-np.clip(np.abs(nor[:, 0]), 0, 1))*np.minimum(17, at(R_)*1.15)*np.clip(1.5-at(D)/np.maximum(at(R_), 1), 0, 1)*(1-sm(352, 340, px)*sm(366, 360, py)*.7); t = t+(at(Do)+5)*sm(0, 2, at(Do)); sx_, sy_ = px+at(gx/gl)*t, py+at(gy/gl)*t; Sd = smp(view(side, 3), sx_, sy_); Fr = smp(view(fr), FX-x/K, py)
    body, jaw = nm == 'Body', nm == 'Jaw'; k1 = sm(.42, .75, -nor[:, 1])*sm(404, 392, px)*sm(466, 450, py)*(1-(px > 335)*(py < 362)*1.); col = Sd*(1-k1[:, None])+Fr*k1[:, None]
    # 頭：顔の拡大図。目と模様は正面の絵、鼻面の横と頬は横顔の絵
    u, v = UK(y), 210+(707-z)/1.06; er = ndi.map_coordinates(Z['ear'].astype(np.float32), ((pos-lo)/h).T, order=1, mode='nearest'); ear = body*sm(5, 1, er)*sm(705, 730, z); pa = art('kitsune_parts'); ha = np.where(jaw, 1., sm(588, 560, u)*sm(298, 284, v)*body*(1-sm(462, 474, u)*sm(276, 286, v)))
    def pick(P, holes, x0, x1, e=3):
        m = poly(P, k=1); q = pa.copy()
        for o in holes: q = cv2.inpaint(q, poly(o, k=1).astype(np.uint8), 4, cv2.INPAINT_TELEA)
        q = q.astype(np.float32); m = ndi.binary_erosion(m, iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); q = q[tuple(i)]; q = cv2.resize(q, None, fx=G, fy=G, interpolation=cv2.INTER_CUBIC); return np.clip(q+.4*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255)
    sd = smp(pick(SKULL, [[(478, 152), (484, 126), (500, 84), (520, 44), (556, 44), (574, 126), (572, 180), (548, 190), (520, 172), (498, 164)]], 0, 0), u, v)
    FP = [(180, 120), (150, 121), (122, 134), (100, 160), (84, 188), (72, 210), (66, 221), (80, 236), (90, 250), (108, 262), (128, 268), (146, 282), (152, 300), (162, 316), (180, 323)]; FP = FP+[(360-a, b) for a, b in FP[::-1]]; fu, fv = 180-x/1.02, F2(v); sk = [(84, 40), (70, 90), (78, 160), (112, 168), (142, 160), (156, 122), (148, 104)]
    ff = smp(pick(FP, [sk, [(360-a, b) for a, b in sk]], 0, 0, 2), fu, fv); fe = smp(pick([(80, 45), (77, 60), (76, 90), (79, 125), (86, 150), (100, 172), (128, 164), (146, 142), (152, 118), (138, 104), (118, 86), (100, 62)], [], 0, 0, 1), 180-np.abs(x)/1.02, (706-z)/1.03+215)
    kf = sm(74, 60, np.abs(x)/1.02)*sm(252, 238, v)*sm(505, 485, u)*sm(.12, .30, -nor[:, 1]); kf = np.maximum(kf, sm(.55, .80, -nor[:, 1])*sm(520, 490, u)); kf = kf*(1-sm(246, 256, v)*sm(27, 34, np.abs(x)/1.02)); kf = np.where(jaw, 0, kf); hc = sd*(1-kf[:, None])+ff*kf[:, None]; col = col*(1-ha[:, None])+hc*ha[:, None]
    tp = body*(1-ear)*ha*sm(.35, .75, nor[:, 2])*sm(172, 142, v)*.85; col = col*(1-tp[:, None])+A([[206, 214, 218.]])*tp[:, None]      # 頭の天辺：絵の縁の線を写さず、地の毛へつなぐ
    bk = A([[208, 216, 220.]])*(1-sm(800, 862, z)[:, None])+A([[52, 50, 52.]])*sm(800, 862, z)[:, None]; kk = sm(-.05, .25, -nor[:, 1])[:, None]; col = col*(1-ear[:, None])+(fe*kk+bk*(1-kk))*ear[:, None]
    jg = jaw*sm(.2, .5, -nor[:, 1])*sm(330, 318, px); col = col*(1-jg[:, None])+A([[176, 184, 188.]])*jg[:, None]
    fr_ = sm(.25, .6, -nor[:, 1])*body*(1-ear); ck = np.maximum(fr_*sm(244, 254, v)*sm(292, 280, v)*sm(24, 32, np.abs(x)/1.02), fr_*sm(276, 286, v)*sm(345, 318, v)*(px > 345)*sm(400, 385, px)); col = col*(1-ck[:, None])+A([[196, 203, 206.]])*(1-.30*sm(262, 290, v)*sm(350, 305, v))[:, None]*(1+.03*np.sin(x*.9+z*.13))[:, None]*ck[:, None]      # 口角の横と喉元は、絵の線が伸びるので毛の色だけにする
    ch = sm(300, 318, v)*sm(452, 425, px)*sm(470, 455, py)*(body*(1-ha))*.45; col = col*(1-ch[:, None])+A([[214, 222, 226.]])*ch[:, None]      # 胸の毛は、絵の陰を少し払う
    cl = body*(1-ha)*(1-ear)*sm(515, 465, py)*.80; col = col*(1-cl[:, None])+A([[212, 220, 224.]])*cl[:, None]      # 胴の毛は、絵の白さに寄せる
    lg = body*(1-ha)*sm(478, 510, py)*np.clip(1.15-.55*np.abs(nor[:, 0])+sm(566, 578, py), 0, 1); rc = np.stack([ip(py, (470, a_), (530, b_), (560, c_), (585, d_), (600, e_)) for a_, b_, c_, d_, e_ in ((196, 132, 86, 60, 48), (202, 136, 88, 60, 47), (206, 141, 93, 65, 52))], 1); col = col*(1-lg[:, None])+rc*lg[:, None]      # 足の前後と足先：絵の縁を引き伸ばさず、墨色へのぼかしだけを移す
    # 毛筋：絵の荒さを隠す、細い流れ
    vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; head = np.maximum(ha, ear); neck = (1-head)*sm(455, 415, px)*sm(480, 440, py); leg = sm(470, 505, py); fl = np.zeros_like(pos)+[0, .92, -.38]; away = pos-A(U3(318, 345)); away /= np.linalg.norm(away, axis=1)[:, None]+1e-6
    fl = mix(fl, A([[0, .38, -.92]]), neck); fl = mix(fl, A([[0, .1, -.99]]), leg); fl = mix(fl, away, head); fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6; fl = fl+.24*np.sin(pos @ A([.031, .043, .021])*1.7)[:, None]*np.cross(nor, fl)
    lic = lambda p, L, m=11: sum(ndi.map_coordinates(vol, ((pos+fl*t)/p).T % 127, order=1, mode='wrap') for t in np.linspace(-L/2, L/2, m))/m**.5; a, b = [q/q.std() for q in (lic(2.0, 34), lic(5., 64))]; ao = np.zeros(len(pos))
    for t, w in ((7, .30), (18, .35), (44, .35)): ao += w*np.clip(ndi.map_coordinates(f, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    q = 1-.55*head; dk = np.clip((-b-.95)/.8, 0, 1)*.10*q; ik = np.clip((-a-1.15)/.7, 0, 1)*np.clip(b+.9, 0, 1)*.30*(1-head)*(1-.5*leg); col = mix(col, A([[138, 142, 144.]]), ik); col = col*((1+.040*a*q+.035*b*q)*(1-dk)*(.80+.24*np.clip(ao*1.25, 0, 1)))[:, None]*A([[1.07, 1.10, 1.12]])
    # 口の中：切り口は、暗い赤茶
    lip = ip(px, *LIP)
    ln = (body | jaw)*sm(1.0, .35, np.abs(py-lip-.2))*(px > 319)*sm(362, 359, px)*(np.abs(nor[:, 2]) < .8); col = mix(col, A([[30, 28, 30.]]), ln*.55); mo = (body & (nor[:, 2] < -.35) & (py > lip-3.2) & (py < lip+8) | jaw & (nor[:, 2] > .35) & (py > lip-3) & (py < lip+7))*(px < 356)*(px > 317)*1.; mi = np.abs(x)/K < ip(px, (317, 2), (330, 5), (345, 7), (356, 7)); col = mix(col, A([[84, 66, 118.]])*(1+.05*a)[:, None]*np.where(mi, 1, .34)[:, None], mo*.92)
    k = nm == 'Rope'; col[k] = (A([[90, 118, 140.]])*((1+.10*a+.08*b)*(.70+.30*np.clip(ao, 0, 1)))[:, None])[k]; k = nm == 'Straw'; col[k] = (A([[98, 128, 150.]])*(1+.16*a+.12*b)[:, None])[k]; k = nm == 'Paper'; col[k] = A([206, 224, 232.]); k = nm == 'Bells'; q = np.ones(len(pos))
    for *c_, r_ in Z['bell']: d = np.linalg.norm(pos-c_, axis=1); m = d < r_*1.3; q = np.where(m & (np.abs(z-c_[2]) < r_*.06), 1.3, q); q = np.where(m & ((np.abs(x-c_[0]) < r_*.09) & (z < c_[2]-r_*.25) | (np.hypot(x-c_[0], z-c_[2]+r_*.36) < r_*.17)) & (y < c_[1]), .16, q)
    col[k] = (A([[58, 122, 158.]])*(q*(.86+.40*nor[:, 2]))[:, None]*(1+.05*b)[:, None])[k]; k = nm == 'Claws'; col[k] = A([44, 46, 50.]); k = (nm == 'Teeth') | (nm == 'TeethLow'); col[k] = A([200, 222, 234.]); return col


FPATH = [U3(442-FDX, 442, 22), U3(442-FDX, 480, 20), U3(440-FDX, 510, 20), U3(440-FDX, 545, 20), U3(432-FDX, 582, 21)]; HPATH = [U3(552, 430, 24), U3(548, 478, 27), U3(568, 506, 28), U3(587, 528, 30), U3(582, 582, 36)]


def skel(B, LIMB, SOFT):
    dog.skel(B, LIMB, SOFT); del B['Tail2']
    J = dict(Hips=U3(556, 414), Spine=U3(506, 408), Chest=U3(446, 408), Neck=U3(412, 382), Head=U3(390, 344), Tail1=(0, 226, 496), **{k+s: (g*q[0], q[1], q[2]) for s, g in LR for k, q in dict(FUpper=U3(438-FDX*.6, 438, 22), FLower=U3(448-FDX, 482, 20), FPaw=U3(440-FDX, 560, 20), HUpper=U3(548, 434, 25), HLower=U3(540, 484, 28), HMeta=U3(588, 527, 30), HPaw=U3(585, 572, 35)).items()})
    for k, q in J.items(): B[k] = (B[k][0], tuple(q))
    B['Jaw'] = ('Head', HINGE); B['FangU'] = ('Head', U3(330, 354)); B['FangD'] = ('Jaw', U3(332, 358)); C = dog.curve([(*p, 0, 1) for p in TA], 12)[:, :2]
    B['EarL'] = ('Head', (46., -218., 716.)); B['EarR'] = ('Head', (-46., -218., 716.)); B['Suzu'] = ('Chest', U3(376, 410))      # 耳, 胸の大鈴（体に遅れて揺れる）
    for i in range(9):
        for j, u in enumerate((.10, .36, .62)): c = C[int(u*(len(C)-1))]; B[f'Q{i}{"abc"[j]}'] = ('Tail1' if j == 0 else f'Q{i}{"abc"[j-1]}', tuple(path(i)[0][int(u*120)]))


def weights(part, V, B, chain):
    one = np.ones(len(V)); x, y, z = V.T
    if part == 'Teeth': return {'FangU': one}
    if part == 'TeethLow': return {'FangD': one}
    if part == 'Jaw': return {'Jaw': one}
    if part in ('Rope', 'Bells', 'Paper', 'Straw'): h = .35+.25*st((z-470)/160); g = (part != 'Rope')*st((U3(400, 0)[1]-y)/12); return {'Neck': h*(1-g), 'Chest': (1-h)*(1-g), 'Suzu': g}
    W, lf = {}, one.copy()
    for s, g in LR:      # 腿と上腕は、肉を丸ごと骨に付ける（半分だけ付けると、脚を振った時に伸びて薄くなる）
        for C_, r_, on, near, far, back in (([('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (34, 16), (46, 58), 62, 112, 1.), ([('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (50, 26, 16), (62, 58), 78, 150, .45)):
            a, b = A(B[C_[0][0]][1], float), A(B[C_[1][0]][1], float); L = np.linalg.norm((b-a)[1:]); ax = (b-a)[1:]/L; t = (V[:, 1:]-a[1:]) @ ax; c = np.clip(t, 0, L); e = V[:, 1:]-a[1:]-c[:, None]*ax; d = np.hypot(e[:, 0]*np.where(e[:, 0] > 0, back, 1.), e[:, 1]*(t > L)); hind = C_[0][0][0] == 'H'
            m = st((t+on[0])/(on[0]+on[1]))*st((far-d)/(far-near))*st((g*x-(4 if hind else 0))/30); m = np.where((z < 285) & (g*x > 0) & ((y < 40) == (not hind)), 1, m); m = np.minimum(m, lf)
            for k_, v in chain(V, None, C_, B, r_).items(): W[k_] = W.get(k_, 0)+v*m
            lf = lf-m
    for b, q in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = W.get(b, 0)+lf*q; lf = lf*(1-q)
    W['Hips'] = W.get('Hips', 0)+lf
    m = poly(HEAD); d = (ndi.distance_transform_edt(~m)-ndi.distance_transform_edt(m))/Q3; px, py = y/K+CX, GY-z/K; q = st((9-ndi.map_coordinates(d, [(py+.5)*Q3, (px+.5)*Q3], order=1, mode='nearest'))/20); q = np.where((px < 372) & (py < 362) | (py < 318) & (px < 408), 1, q)*(py < 385); W = {k: v*(1-q) for k, v in W.items()}; er = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); d = ndi.map_coordinates(er['ear'].astype(np.float32), ((V-er['lo'])/float(er['h'])).T, order=1, mode='nearest'); g = st((9-d)/8)*st((z-714)/46); W['Head'] = q*(1-g); W['EarL'], W['EarR'] = q*g*(x > 0), q*g*(x <= 0); return W


def motion(step, sin):
    """控え（忍び寄る構え）・駆ける・伏せて尾を開き、頭上を跳び越えて噛む"""
    def fan(wave, fold, am, seg=(.62, .26, .12)):
        """九つの尾。wave(i,j): 揺れの位相, fold(i,j): 後ろへ畳む角度, 付け根から先へ遅れて伝わる"""
        q = {}
        for i, a in enumerate(ANG):
            for j, g in enumerate((.6, 1., 1.7)): f = fold(i, j)*seg[j]*1.; w = wave(i, j); q[f'Q{i}{"abc"[j]}'] = (-f*np.cos(a)+am*g*np.sin(w), am*g*.8*np.sin(w*1.+1.7), f*np.sin(a))
        return q
    pi2 = 2*np.pi; tick = lambda p, at, w=.018: np.exp(-(((p-at+.5) % 1-.5)/w)**2)      # 耳がぴくりと動く
    def idle(p):      # 頭を低く、にらんだまま、左右の肩を代わる代わる沈める
        br, sw = sin(2*p, .05), sin(p); return {'move': (9*sw, 0, -24+3.5*sin(2*p)), 'Hips': (2, 1.5*sin(p, .12), -2.5*sin(p, .1)), 'Spine': (1.5+.8*br, 0, 2*sin(p, .06)), 'Chest': (3-1.2*br, 4.5*sw, 2.5*sin(p, .04)), 'Neck': (15+1.5*br, -3*sin(p, .05), -4*sin(p, .1)), 'Head': (-3-br, -2.5*sin(p, .08), 3*sin(p, .16)), 'Jaw': (1.5+1.5*max(sin(p, .3), 0), 0, 0), 'EarL': (-9*tick(p, .22)+3*sin(p, .2), 14*tick(p, .22), 0), 'EarR': (-9*tick(p, .61)-9*tick(p, .67), -14*tick(p, .61)-12*tick(p, .67), 0), 'Suzu': (2.*sin(2*p, .2), 5*sin(p, .16), 0),
                'fL': (13, -46, 0, 0), 'fR': (-15, 26, 0, 0), 'bL': (9, 30, 0, 0), 'bR': (-10, -34, 0, 0), 'Tail1': (2*sin(p, .15), 0, 3*sin(p, .2)), **fan(lambda i, j: pi2*(p*(1+(i % 3 == 2))+i*.27-j*.13), lambda i, j: 5*sin(p, i*.11), 4.6)}
    def run(p):
        """狐の駆け足。後ろ足で蹴って一直線に伸び（p=.22 ごろ）、前足で受けて背を丸め、後ろ足が前足を追い越す（p=.72 ごろ）。頭の高さは変えない"""
        q = {}; c = np.cos(pi2*(p-.72)); m = np.cos(pi2*(p-.74)); up = .5+.5*np.cos(2*pi2*(p-.22))      # c: 1=縮む, -1=伸びる
        for k, o in dict(bL=0., bR=-.07, fL=-.42, fR=-.50).items():
            f = k[0] == 'f'; y, z, a = step(p+o, 590, .22, 96 if f else 46, (-14, 34, 52 if f else 40)); q[k] = ((-24 if k[1] == 'L' else 24)*(1 if f else .7), y+(40 if f else -14), z, a)
        q.update({'move': (0, 0, -24+24*up+14*c), 'Hips': (-18*c-3, 0, 3*sin(p)), 'Spine': (22*c+3, 0, 0), 'Chest': (24*c+4, 3*sin(p, .1), -3*sin(p)), 'Neck': (37-13*m, 0, 0), 'Head': (-31-9*m, 0, 0), 'Jaw': (5+3*c, 0, 0), 'EarL': (30+5*c, 0, 0), 'EarR': (30+5*c, 0, 0), 'Suzu': (-14+12*np.cos(pi2*(p-.85)), 6*sin(p, .3), 0), 'Tail1': (14*np.cos(pi2*(p-.84)), 0, 0), **fan(lambda i, j: pi2*(p+i*.05-j*.16), lambda i, j: 58+12*np.cos(pi2*(p-.88-j*.14)), 7.)}); return q
    T, H = 2.8, 1.36      # 長さ, 噛む時刻
    def bite(p):
        t = p*T; o = t-.56; e = lambda a, b, x=None: st(((o if x is None else x)-a)/(b-a)); E = lambda a, b: st((t-a)/(b-a))
        low = E(0, .20)*(1-e(.33, .42)); sink = E(.52, .84)*(1-e(.33, .42)); co = .45*low+.55*sink; wig = E(.30, .42)*(1-E(.74, .86)); W = lambda lag=0.: wig*np.sin(pi2*(t-lag)/.24)      # 跳ぶ前に、腰を小刻みに振る
        fly = e(.36, .50)*(1-e(.84, 1.0)); u = np.clip((o-.36)/.52, 0, 1); op = e(.40, .62)*(1-e(.77, .82)); land = e(.86, .96)*(1-e(1.0, 1.30)); arc = 4*u*(1-u); hold = e(.78, .84)*(1-E(2.05, 2.35)); sh = E(1.46, 1.54)*(1-E(1.86, 2.10)); S_ = lambda lag=0.: sh*np.sin(pi2*(t-1.46-lag)/.27); back = E(2.12, 2.52)      # 首を振って引きちぎり、振り返る
        q = {'move': (7*W(), 70*co-560*st(u)*.5-560*u*.5+16*S_(.05), -96*co+430*arc-76*land-22*hold), 'Hips': (9*co-34*fly*(1-u)**.7+16*fly*u, 3*W(.02), 5*W()-6*S_(.10)), 'Spine': (6*co-9*fly*(1-u)+4*land, 0, -4*W(.03)+4*S_(.06)), 'Chest': (6*co-11*fly*(1-u)+6*hold, 7*S_(.04), 9*S_(.04)), 'Neck': (20*co-5*op+15*hold-6*back, 8*S_(.02), 16*S_(.02)+34*back), 'Head': (-16*co+5*op+8*hold+2*back, 24*S_(), 13*S_()+36*back), 'Jaw': (36*op+3*sink, 0, 0),
             'EarL': (30*sink+26*fly+20*hold*(1-back)-6*back, 6*S_(-.03), 0), 'EarR': (30*sink+26*fly+20*hold*(1-back)-6*back, 6*S_(-.03), 0), 'Suzu': (-14*co-46*fly*(1-u)+34*e(.84, .94)*(1-e(.98, 1.2))+10*S_(.10), 26*S_(.09)+8*W(.05), 0), 'Tail1': (-8*fly+10*land, 0, 5*W(.05))}
        g = 560*u*.5+560*st(u)*.5
        for k, s_ in (('fL', -1), ('fR', 1)): q[k] = (s_*18*fly-s_*12*hold, -g-(250+170*np.sin(np.pi*u))*fly*(1-.35*u)-16*land-s_*30*hold+s_*16*co, (430*arc+215*(1-u)**.8+170*np.sin(np.pi*u))*fly, 46*fly*(1-u))
        for k, s_ in (('bL', 1), ('bR', -1)): b = e(.44, .62)*(1-e(.90, 1.04)); g2 = 560*e(.50, 1.02); q[k] = (s_*12*b+s_*8*hold, -g+(g-g2)*(1-b)+(400*(1-u)-90*u)*b+s_*24*hold, (430*arc+90*u+150*np.sin(np.pi*u))*b, 78*b*(1-u))
        def fold(i, j):      # 畳んだ束から、一本ずつ、行き過ぎて戻りながら開く。跳ぶ間は後ろへ流れ、着くと前へあおられる
            x = max(t-.06-.045*i-.05*j, 0); shut = 82*(1-(1-np.exp(-7.5*x)*np.cos(10*x))); y = o-.07*(j+1)-.012*i; f = e(.36, .50, y)*(1-e(.86, 1.02, y)); k = max(y-.92, 0); return shut+58*f-46*np.exp(-5*k)*np.sin(9*k)*(k > 0)
        q.update(fan(lambda i, j: pi2*(t*1.15+i*.27-j*.15), fold, 5.5+4*fly)); return q
    n = int(round(T*30)); return {'move': (0, 0, -4)}, dict(idle=(5., idle, 0), run=(.40, run, 590/.22/.40), bite=(T, {k: [(i/30, bite(i/n)[k]) for i in range(n+1)] for k in bite(0)}))


if __name__ == '__main__':
    tail_paint(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art/tex/tailfox_'))
