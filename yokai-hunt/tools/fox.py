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
MZ = 1.08; UB, YB = A([452, 470, 545, 604, 700.]), A([-332, -314, -249, -144, -24.]); UK = lambda y: np.where(y < -332, (y+332)/MZ+452, np.interp(y, YB, UB))      # 横顔の px ← 前後の位置。鼻先は三面図の長さに合わせる
UV = lambda u, v: (357.2+((u-452)*MZ if u < 452 else np.interp(u, UB, YB)+332)/K, 326.2+(v-210)*.3985)
SKULL = [(350, 265), (353, 257), (362, 253), (376, 239), (398, 219), (404, 208), (401, 196), (403, 184), (411, 171), (424, 158), (440, 148), (460, 140), (480, 135), (500, 132), (535, 131), (556, 138), (574, 156), (586, 182), (592, 214), (592, 244), (590, 272), (562, 286), (530, 288), (500, 288), (475, 287), (450, 288), (430, 292), (410, 296), (392, 298), (378, 296), (366, 288), (356, 277)]
LW = ((318, 3), (322, 5.6), (330, 8.8), (340, 11.8), (350, 14.6), (358, 17.6))      # 口の幅の半分
LIPJ = ((315, 355), (322, 355), (330, 354.9), (336, 354), (344, 352.1), (352, 349.8), (358, 348.2), (372, 347.7))      # 下顎の縁。まっすぐにして、開いた時に先が反らないように（真ん中は上唇の内に隠れる）
CHIN = [(368, 288), (377, 291), (384, 297), (390, 305), (400, 309), (415, 309.5), (430, 307), (445, 303), (460, 298), (480, 294)]      # 下顎の底
ROWS = ((115, ((440, 26), (470, 44), (500, 46), (540, 50), (600, 44))), (140, ((420, 24), (440, 38), (460, 52), (500, 66), (540, 74), (600, 64))), (165, ((415, 24), (430, 36), (445, 48), (470, 66), (510, 82), (545, 90), (605, 78))), (187, ((403, 25), (420, 34), (435, 44), (450, 58), (470, 74), (500, 92), (550, 102), (610, 88))),
        (209, ((400, 23), (420, 28), (432, 36), (445, 49), (460, 62), (480, 77), (510, 94), (545, 106), (615, 92))), (230, ((375, 18), (400, 26), (425, 33), (440, 42), (455, 54), (480, 72), (510, 90), (545, 104), (615, 90))), (250, ((352, 14), (370, 21), (400, 29), (425, 36), (440, 43), (455, 52), (480, 67), (510, 80), (540, 90), (610, 78))),
        (266, ((350, 14), (370, 23), (400, 31), (425, 36), (440, 41), (455, 47), (480, 57), (510, 67), (540, 75), (610, 66))), (285, ((358, 14), (380, 23), (400, 28), (430, 33), (455, 38), (480, 44), (510, 52), (540, 58), (600, 54))), (300, ((370, 14), (410, 20), (455, 27), (500, 37), (540, 48))))
HEAD = [UV(*q) for q in SKULL]
F2 = lambda v: np.interp(v, (47, 110, 140, 168, 191, 205, 219, 235, 265, 287, 297), (45, 108, 145, 176, 202, 215.5, 230, 251, 296, 314, 323))      # 横顔の高さ → 正面の絵の高さ（正面の絵は、少しうつむいている）


def skull(s):
    from scipy.interpolate import PchipInterpolator as PC, RegularGridInterpolator as RG
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; ug, vg = np.arange(330, 640, 2.), np.arange(100, 312, 2.); w = PC([r[0] for r in ROWS], A([ndi.gaussian_filter1d(ip(ug, *r[1]), 4) for r in ROWS]), axis=0)(np.clip(vg, 115, 300)); w = w*(1+.30*np.clip((vg-218)/40, 0, 1)[:, None]*ip(ug, (376, 0), (402, 1), (420, 1), (490, 0))[None])      # 口元は、牙の並ぶ幅まで広げる
    U, V = np.meshgrid(ug, vg); bl = lambda u, v, a, b: np.exp(-((U-u)/a)**2-((V-v)/b)**2); w = w-4.*bl(453, 212, 17, 8)+3.*bl(462, 193, 24, 7)+2.2*bl(453, 210, 8, 5.5)      # 眼窩, 眉の張り, 目玉
    m = poly(SKULL, k=1); D = ndi.gaussian_filter(ndi.distance_transform_edt(m), 1.2); O = ndi.distance_transform_edt(~m); cap = ip(np.arange(1024.), (360, 9), (420, 15), (480, 40), (560, 46)); t = np.clip(D/cap, 0, 1); e = np.sqrt(1-(1-t)**2)
    u, v = np.meshgrid(UK(Y), 210+(707-Z)/1.06, indexing='ij'); H = RG((vg, ug), w, bounds_error=False, fill_value=None)(np.stack([np.clip(v, 100, 310), np.clip(u, 330, 638)], -1))*1.02; c = lambda q: ndi.map_coordinates(q, [v, u], order=1, mode='nearest'); H = H*c(e); o = c(O)*1.1; gy, gz = np.gradient(ndi.gaussian_filter(H, 1.), s.h); g = np.minimum(np.sqrt(1+gy**2+gz**2), 3)
    dx = np.abs(X)[:, None, None]; return np.where(o[None] > .4, np.hypot(o[None], np.maximum(dx-5, 0)), (dx-H[None])/g[None]).astype(np.float32)


def ears(s):
    """耳：正面の拡大図の輪郭。斜め外を向き、前は深くくぼむ"""
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; P = [(80, 44), (77, 60), (75, 90), (78, 125), (84, 150), (94, 182), (120, 188), (150, 182), (172, 170), (174, 146), (158, 122), (140, 104), (120, 86), (100, 62), (86, 46)]; m = poly([(a, b) for a, b in P], k=2); D = ndi.gaussian_filter(ndi.distance_transform_edt(m)/2, 1.5); O = ndi.distance_transform_edt(~m)/2; lowz = np.where(Z < 705, 705-Z, -99)[None, None]
    a, v = np.meshgrid(180-np.abs(X)/1.02, (706-Z)/1.03+215, indexing='ij'); c = lambda q: ndi.map_coordinates(q, [v*2, a*2], order=1, mode='nearest'); d, o = c(D), c(O); th = ip(v, (44, 3), (80, 8), (120, 15), (170, 22))*np.sqrt(1-(1-np.clip(d/16, 0, 1))**2); yc = (-332+(524-452)*1.24)+ip(v, (44, -20), (110, -8), (170, 0))+(152-a)*.86-69      # 外の縁ほど、後ろ
    dy = Y[None, :, None]-yc[:, None]; f = np.where(o[:, None] > .4, np.hypot(o[:, None], np.maximum(np.abs(dy)-3, 0)), (np.abs(dy)-th[:, None])*.85); dig = np.clip((d-3.5)/9, 0, 1); dig = dig*dig*(3-2*dig)*ip(v, (50, .7), (90, 1.05), (140, 1.15), (165, .5)); f = np.maximum(f, np.where(d[:, None] > 3.5, (yc-th+dig*th*1.45)[:, None]-Y[None, :, None], -99)*.8); f = np.maximum(f, lowz); return f.astype(np.float32)


FDX = 15      # 横の絵では、左右の前足が前後にずれて描かれている（手前 442, 奥 415）。立つ所は、その間
FLEG = [(424, 440), (464, 436), (468, 476), (462, 492), (456, 520), (451, 545), (452, 564), (447, 578), (444, 594), (424, 600), (404, 598), (406, 584), (418, 577), (426, 572), (430, 560), (429, 530), (429, 500), (428, 482), (424, 466)]
HLEG = [(524, 430), (527, 452), (530, 470), (534, 488), (544, 504), (560, 517), (571, 530), (576, 545), (575, 568), (562, 575), (556, 586), (557, 594), (592, 594), (595, 575), (597, 550), (599, 524), (588, 508), (581, 494), (582, 480), (588, 455), (587, 438), (580, 416), (560, 404), (540, 408)]
EAR = [(126, 300), (125, 280), (126, 266), (130, 260), (136, 262), (147, 276), (157, 288), (162, 292), (154, 304), (143, 313), (136, 320), (130, 313)]
FRONT = [(125, 264), (133, 260), (160, 290), (178, 290), (204, 260), (211, 266), (210, 300), (207, 318), (218, 335), (209, 352), (206, 362), (212, 385), (214, 420), (214, 440), (206, 462), (200, 480), (180, 478), (168, 485), (158, 478), (136, 478), (130, 460), (124, 440), (124, 420), (126, 385), (132, 362), (129, 350), (120, 335), (131, 318), (126, 300)]
LIP = ((315, 355), (318.2, 355.6), (323.9, 356.4), (330, 357.1), (336.1, 356.9), (344.2, 354.1), (352.3, 350.1), (356.4, 348.5), (361.9, 347.7), (372, 347.7))      # 口の線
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


NECK = [(0, 428, 340), (22, 425, 346), (36, 418, 358), (39, 407, 372), (33, 393, 383), (20, 377, 391), (0, 364, 394)]      # 注連縄の道筋（左右 px, 横の絵の x, 高さ）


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
    for X, x, py, r, d in ((0, 366, 416, 30, (0, -1, 0)), (38, 403, 388, 20, (1, -.35, 0)), (-38, 403, 388, 20, (-1, -.35, 0))): c = lift(s, A(U3(x, py, X)), d, r*.80); bs.append((c, r))
    for c, r in bs:
        q = np.linspace(-1, 1, 13); bell.append(sweep([c+A([0, .001*i, r*v]) for i, v in enumerate(q)], [r*max(.06, np.sqrt(1-v*v)) for v in q], 18)); bell.append(sweep([c+A([0, 0, r*v]) for v in (-.10, -.07, .07, .10)], [r*.97, r*1.09, r*1.09, r*.97], 18)); bell.append(sweep([c+[0, 0, r*.92], c+[0, 5, r*1.3], c+[0, 14, r*1.7]], [r*.2]*3, 6))
    c, r = bs[0]; straw.append(sweep([c+[0, 0, -r*.95], c+[0, 3, -r-10], c+[0, 6, -r-20], c+[0, 9, -r-58]], [5, 8, 9, 19], 12))
    for q in (1, -1): p = lift(s, A(U3(426, 366, q*38)), (q, .3, 0), 10); straw.append(sweep([p, p+[q*5, 3, -10], p+[q*7, 5, -18], p+[q*12, 10, -46]], [6, 8, 7, 15], 10))
    for q in (1, -1):
        V, F = [], []; p0 = lift(s, A(U3(381, 399, q*21)), (q*.45, -1, 0), 9); n = A([q*.45, -1., 0]); n /= np.linalg.norm(n); e = np.cross(n, [0, 0, 1.])*q
        for i in range(4):      # 紙垂：四枚の菱が、互い違いに下がる
            b = len(V); h = 22; o = e*(7 if i % 2 else -7); p = p0+A([0, 0, -h*i]); p = lift(s, p, n, 15)
            for t in (0, 2.4): V += [p+o-e*13+n*t+[0, 0, 6], p+o+e*13+n*t-[0, 0, 6], p+o+e*13+n*t-[0, 0, 6+h], p+o-e*13+n*t+[0, 0, 6-h]]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): F += [(b+f[0], b+f[1], b+f[2]), (b+f[0], b+f[2], b+f[3])]
        paper.append((A(V), A(F)))
    return dict(Rope=join(rope), Bells=join(bell), Paper=join(paper), Straw=join(straw)), bs


# ---- しわ：牙をむくと寄る皮。細いすじを一本ずつ、口が開いた時の場所に置き、骨の動きの分だけ戻して皮の下に沈めておく
WR = [((347, 337.6), (337, 336.8), (328.5, 343.5)), ((353, 340.4), (341, 340), (332, 347.6)), ((358.5, 343.4), (347, 343), (337.5, 350)), ((358, 341.5), (369.5, 341), (371, 352)), ((362, 337.6), (375, 339.5), (377, 351))]
SHIWA = dict(ShiwaL=((0., -190., 600.), (-4.2, 0, 4.0)), ShiwaR=((0., -190., 600.), (-4.2, 0, -4.0)), Miken=((0., -300., 800.), (-7.0, 0, 0)))


snout_w = lambda y, z=0: st((353-(y/K+CX))/15)      # 鼻先の骨に付いていく割合


def creases(s):
    L, rec = [], []; SINK = 5.; SEC = ((-1, -1.4, 1), (-.52, 2.4, .80), (-.12, 1.6, .30), (.40, 4.8, 1.05), (1, -1.4, 1))      # 切り口（幅, 高さ, 明るさ）：谷のすじと、寄った皮の山
    def nrm(p): e = np.eye(3)*3; n = val(s, p+e)-val(s, p-e); return n/np.linalg.norm(n)
    def slide(b, p): o, a = SHIWA[b]; return np.cross(np.radians(a), p-A(o))
    def strip(C, w, bone, amp=1.):
        m = len(C); C = A(C); T = np.gradient(C, axis=0); V = []
        for i in range(m):
            t = i/(m-1); e = np.sin(np.pi*(.03+.94*t))**.55; n = nrm(C[i]); a = np.cross(n, T[i]); a /= np.linalg.norm(a)
            for u, h, k in SEC:
                p = C[i]+a*u*w*e; n_ = nrm(p); t_ = np.arange(-14, 14, .5); f_ = val(s, p+t_[:, None]*n_); j_ = np.flatnonzero((f_[:-1] < 0) & (f_[1:] >= 0)); p = p+n_*t_[j_[np.abs(t_[j_]).argmin()]] if len(j_) else p; h = h*amp*e-(1-e)*1.6; g = float(st(A((p[0]+9)/18))); B_ = {'Miken': 1.} if bone == 'Miken' else {'ShiwaL': g, 'ShiwaR': 1-g}
                d = sum(c*slide(b, p) for b, c in B_.items())-snout_w(p[1], p[2])*np.cross(np.radians((-9, 0, 0)), p-A(U3(351, 341))); q = np.clip((h+SINK)/max(d @ n_, 1.), 0, 1); v = p+h*n_-q*d      # 鼻先の骨（Snout）が持ち上げる分も引く
                V.append(v); rec.append((*v, *(q*B_.get(b, 0) for b in SHIWA), 1-(1-k)*e))
        F = [t for i in range(m-1) for j in range(4) for t in ((i*5+j, i*5+j+1, i*5+j+6), (i*5+j, i*5+j+6, i*5+j+5))]; V, F = A(V), A(F); n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])
        L.append((V, F if (n*A([nrm(V[i]) for i in F[:, 0]])).sum() > 0 else F[:, ::-1]))
    bez = lambda a, b, c, m: [(1-t)**2*A(a, float)+2*t*(1-t)*A(b, float)+t*t*A(c, float) for t in np.linspace(0, 1, m)]
    for g in (1, -1):
        for k, P in enumerate(WR): strip([lift(s, A(U3(*q)), (g*1., 0, .25), 0) for q in bez(*P, 13)], (7.2, 7.6, 6.4, 6.6, 5.6)[k], 'S')
        strip([lift(s, A([g*x, -310, (GY-y)*K]), (0, -1, .1), 0) for x, y in bez((13, 312), (20, 321), (12, 331), 12)], 7.4, 'Miken', .7)
    for x, w in ((335.5, 8.0), (330.5, 8.0), (326, 7.0)):      # 鼻すじを横切るしわ
        c = A(U3(x+9, ip(x, (326, 345), (337, 338)))); strip([lift(s, c, (np.sin(a), -.5, np.cos(a)*.9), 0) for a in np.radians(np.linspace(-58, 58, 13))], w, 'Miken', .5)
    np.save(f'{os.environ["WORK"]}/fox_crease.npy', A(rec)); return [('Shiwa', join(L), None)]


def crease_at(p):
    from scipy.spatial import cKDTree
    c = np.load(f'{os.environ["WORK"]}/fox_crease.npy'); d, i = cKDTree(c[:, :3]).query(p, k=4); w = 1/(d+.02)**2; return (c[i, 3:]*w[..., None]).sum(1)/w.sum(1)[:, None]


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
    f = smin(f, up, 10); f = np.where(front & (zz < zl) & (ys < 361.5), np.maximum(f, (ys < 361.5)*8.), f); 
    # 下顎：口の線で上顎とぴたり合う幅から、丸い底へ。厚みは拡大図の顎の線
    yv, zv = ys[0, :, 0], zl[0, :, 0]; hw = np.zeros(len(yv))
    for i in np.flatnonzero((yv > 316) & (yv < 372)): c_ = hd[:, i, int(round((zv[i]-Z[0])/s.h))] < 0; hw[i] = c_.sum()*s.h/2
    zj = (GY-ip(ys, *LIPJ))*K; hw = ndi.gaussian_filter1d(np.where(yv > 358, np.interp(358, yv, hw), hw), 1.5); hl = hw; hw = np.maximum(hw-1.6, np.where(yv > 325, ip(yv, *LW)*K*.93, 0)); bt = (GY-ip(yv, *[UV(*q) for q in CHIN]))*K; dp = np.maximum(zv-bt, 1.); wd = np.maximum(hw, .5); X3 = np.abs(X)[:, None, None]; q_ = ((X3/wd[None, :, None])**2.6+np.clip((zj-zz)/dp[None, :, None], 0, 9)**2.2)**(1/2.4); jf = (q_-1)*np.minimum(wd, dp*1.15)[None, :, None]
    jf = np.maximum(np.maximum(np.maximum(jf, (325.2-ys)*K), zz-zj-1.6), (ys-366)*K); fl_ = zj-np.minimum(dp*.42, 6.)[None, :, None]; in_ = np.maximum(np.maximum(X3-(wd-5.5)[None, :, None], (327-ys)*K*.8), fl_-zz); jf = np.maximum(jf, -in_)
    f = np.maximum(f, -(np.sqrt((X[:, None, None]/(11*K))**2+((ys-361)/9.)**2+((GY-zz/K-351.5)/3.6)**2)-1)*9)      # 喉の奥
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
    py_ = GY-p[:, 2]/K; px_ = p[:, 1]/K+CX; am = (1-.62*st((py_-478)/40)-.25*st((py_-540)/30))*(1-(.88-.40*st((px_-368)/12)*st((318-py_)/12))*st((400-px_)/14)*st((372-py_)/14))*(1-.9*(ndi.map_coordinates(er, g.T, order=0) < 6)); s.f[tuple(g.T)] -= (bump*am).astype(np.float32)
    f = np.maximum(s.f, .7-zz); s.f = f.astype(np.float32); j = F_.__new__(F_); j.lo, j.h, j.n = s.lo, s.h, s.n; j.f = jf.astype(np.float32); s.f = ndi.gaussian_filter(s.f, .5); j.f = ndi.gaussian_filter(j.f, .5)-.7
    o += [('Body', s, .70), ('Jaw', j, .06)]; up_, lo_, fu_, fd_ = [], [], [], []      # 牙：閉じている時は、口の中へ寝かせておく
    for g in (1, -1):
        bu, bd = g*(ip(338, *LW)-3.0), g*(ip(329.5, *LW)-2.6)      # 長い牙は、閉じている間は後ろへ寝ている。開くと起き上がる（motion の fang）
        fu_.append(sweep([U3(338, 354.0, bu), U3(341.2, 355.9, bu*1.03), U3(344.8, 357.0, bu*1.03), U3(348.4, 357.0, bu*.98)], [6.0, 5.0, 3.1, .5], 9)); fd_.append(sweep([U3(329.5, 357.4, bd), U3(332, 355.6, bd*1.04), U3(334.9, 354.6, bd*1.06), U3(337.9, 354.7, bd*1.02)], [5.2, 4.4, 2.7, .5], 9))
        for i in range(4): x = 343.5+i*3.7; py = ip(x, *LIP); w = ip(x, *LW)-2.4; h = (2.6, 3.0, 3.2, 2.4)[i]; up_.append(sweep([U3(x, py-1.2, g*w), U3(x+.3, py+h, g*w)], [5.2, .8], 6)); x_ = (337.5, 342, 346.7, 351.4)[i]; h = (2.6, 3.4, 3.7, 3.0)[i]; lo_.append(sweep([U3(x_, ip(x_, *LIPJ)+1.6, g*(ip(x_, *LW)-2.6)), U3(x_+.5, ip(x_, *LIPJ)-h, g*(ip(x_, *LW)-2.3))], [6.2, .7], 6))
        for i in range(3): up_.append(sweep([U3(326.5+i*1.5, 356.2, g*(1.0+i*1.5)), U3(326.7+i*1.5, 359.0, g*(1.0+i*1.5))], [2.9, 1.0], 6)); lo_.append(sweep([U3(327.4, 356.4, g*(.6+i*.8)), U3(327.4, 353.4, g*(.6+i*.8))], [2.0, 1.0], 5))
    tg = [(332.5, 1.4), (334.5, 1.5), (338, 1.2), (344, .8), (350, .6), (356, .5), (361, .3)]; V = []; w_ = (1.2, 3.0, 4.0, 4.4, 4.6, 4.6, 3.6)      # 舌
    for (x, dz), b in zip(tg, w_):
        for a in np.arange(12)*np.pi/6: c = U3(x, ip(x, *LIPJ)+dz, 0); V.append([b*K*np.cos(a), c[1], c[2]+(3.4*np.sin(a)-(1.6*np.exp(-(np.cos(a)/.25)**2) if np.sin(a) > 0 else 0))*min(1, b/3)])
    T_ = []
    for i in range(len(tg)-1):
        for a in range(12): p0, p1, p2, p3 = i*12+a, i*12+(a+1) % 12, (i+1)*12+(a+1) % 12, (i+1)*12+a; T_ += [(p0, p1, p2), (p0, p2, p3)]
    T_ += [(0, a+1, a) for a in range(1, 11)]; V, T_ = A(V), A(T_); n_ = np.cross(V[T_[:, 1]]-V[T_[:, 0]], V[T_[:, 2]]-V[T_[:, 0]]); T_ = T_ if ((V[T_].mean(1)-A([0, 0, V[:, 2].mean()]))*n_)[:, 2].sum() > 0 else T_[:, ::-1]; o.append(('Tongue', (V, T_), None))
    V, T_ = [], []; ce = (343, 346.5, 350, 354, 359.5, 366)      # 口角の皮：上下の唇をつなぎ、開くと丸く張る
    for g in (1, -1):
        for sd in (0, 1):
            b = len(V)
            for x in ce:
                for v in np.linspace(0, 1, 9): x_ = x+(366.5-x)*.62*np.sin(np.pi*v)**.8; V.append((g*(np.interp(x_, yv, hl)+.4-1.5*sd), (x_-CX)*K, (GY-ip(x_, *LIP))*K+1.5-3*v))
            for i in range(len(ce)-1):
                for a in range(8): p = b+i*9+a; q4 = (p, p+1, p+10, p+9) if (g > 0) ^ (sd == 1) else (p, p+9, p+10, p+1); T_ += [(q4[0], q4[1], q4[2]), (q4[0], q4[2], q4[3])]
    V, T_ = A(V), A(T_); n_ = np.cross(V[T_[0, 1]]-V[T_[0, 0]], V[T_[0, 2]]-V[T_[0, 0]]); T_ = T_ if n_[0] > 0 else T_[:, ::-1]; o.append(('Cheek', (V, T_), None))
    o += creases(s)
    D, bs = dress(s); o += [('Teeth', join(up_), None), ('TeethLow', join(lo_), None), ('Fang', join(fu_), None), ('FangLow', join(fd_), None), ('Rope', D['Rope'], .12), ('Bells', D['Bells'], None), ('Paper', D['Paper'], None), ('Straw', D['Straw'], None), ('Claws', join(claw), None)]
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


def lock(P, V, N, L, w, lift, bend, pt=3, th=.40, rt=.72):
    """先の尖った毛束。P 付け根, V 流れ, N 面の向き → 点, 三角形, 先への割合, 幅の割合"""
    V = V/np.linalg.norm(V); s_ = np.cross(V, N); s_ /= np.linalg.norm(s_); o, u = [], []; T = (0, .42, 1) if pt == 3 else (0, .3, .65, 1)
    for t in T:
        c = P+V*L*t+N*(L*(lift*t-.30*lift*t*t)-w*.35*(t == 0))+bend*L*t*t; r = w*(rt, 1., .02)[T.index(t)] if pt == 3 else w*(.7, 1., .6, .02)[T.index(t)]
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
            u0 = .10+.50*(n+r.uniform(0, .8))/15; j = int(u0*m); a = (0, np.pi)[n % 2]+r.uniform(-.55, .55)+(np.pi/2*r.choice((-1, 1)) if n % 5 == 4 else 0); nn = N[j]*np.cos(a)+B[j]*np.sin(a); T_ = P[min(j+3, m)]-P[j]; T_ /= np.linalg.norm(T_); L = r.uniform(50, 78)*(.6+.9*u0); v_, f_, q_ = lock(P[j]+(N[j]*np.cos(a)+B[j]*np.sin(a)*.78)*w[j]*.93, T_, nn, L, r.uniform(9, 14), .17, 0*nn, th=.12, rt=.12); add(v_, f_, np.c_[np.clip(u0+q_[:, 0]*L/TLEN, 0, .98), np.clip((a/np.pi) % 1, .08, .92)+q_[:, 1]*.03], j)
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
    ch = (px > 362)*(px < 425)*(py > 372)*(py < 474)*(n[:, 1] < .2); d += 1.7*(px > 362)*(px < 425)*(py > 432)*(py < 474)*(n[:, 1] < .2)      # 首と胸
    d += 1.1*(px > 408)*(px < 440)*(py > 318)*(py < 380)*(n[:, 2] > -.3)      # うなじ
    d += .5*(px >= 432)*(px < 556)*(py > 360)*(py < 392)*(n[:, 2] > .75)      # 背の峰
    d += 1.3*(px > 440)*(px < 525)*(py > 445)*(py < 482)*(n[:, 2] < -.2)      # 腹
    d += 1.7*(px > 556)*(px < 600)*(py > 415)*(py < 505)*(n[:, 1] > .1)      # 腿の後ろ
    d += 1.2*(px > 430)*(px < 460)*(py > 470)*(py < 515)*(n[:, 1] > .3)      # 肘
    q = np.flatnonzero(r.uniform(0, 1.7, len(p)) < d); q = q[np.argsort(~ch[q], kind='stable')]; keep = []; from_ = np.zeros((0, 3))
    for i in q:
        if len(keep)*12 >= tris-12: break
        if len(keep) and (np.linalg.norm(from_-p[i], axis=1) < 15).any(): continue
        keep.append(i); from_ = np.vstack([from_, p[i]])
    i = A(keep); p, n, ch = p[i], n[i], ch[i]; fl = flow(p, n); B = {'Root': (None, (0, 0, 0))}; skel(B, {}, {}); B = {k: (a_, A(b_, float)) for k, (a_, b_) in B.items()}; W = weights('Body', p, B, chain); V, F, U, I = [], [], [], []
    for j in range(len(p)): L = r.uniform(40, 66) if ch[j] else r.uniform(48, 80); v_, f_, u_ = lock(p[j]-n[j]*1.0, fl[j]+r.normal(0, .07, 3), n[j], L, r.uniform(4.6, 7.6), .035, A([0, 0, -.03]), th=.03, rt=.10); F.append(f_+9*j); V.append(v_); U.append(np.c_[.24+.14*r.uniform()+u_[:, 0]*.09, r.uniform(.12, .88)+u_[:, 1]*.035]); I += [j]*9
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
    body, jaw = np.isin(nm, ('Body', 'Shiwa')), nm == 'Jaw'; k1 = sm(.42, .75, -nor[:, 1])*sm(404, 392, px)*sm(466, 450, py)*(1-(px > 335)*(py < 362)*1.); col = Sd*(1-k1[:, None])+Fr*k1[:, None]
    # 頭：顔の拡大図。目と模様は正面の絵、鼻面の横と頬は横顔の絵
    u, v = UK(y), 210+(707-z)/1.06; er = ndi.map_coordinates(Z['ear'].astype(np.float32), ((pos-lo)/h).T, order=1, mode='nearest'); ear = body*sm(5, 1, er)*sm(705, 730, z); pa = art('kitsune_parts'); ha = np.where(jaw, 1., sm(588, 560, u)*sm(298, 284, v)*body*(1-sm(462, 474, u)*sm(276, 286, v)))
    def pick(P, holes, x0, x1, e=3):
        m = poly(P, k=1); q = pa.copy()
        for o in holes: q = cv2.inpaint(q, poly(o, k=1).astype(np.uint8), 4, cv2.INPAINT_TELEA)
        q = q.astype(np.float32); m = ndi.binary_erosion(m, iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); q = q[tuple(i)]; q = cv2.resize(q, None, fx=G, fy=G, interpolation=cv2.INTER_CUBIC); return np.clip(q+.4*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255)
    sd = smp(pick(SKULL, [[(478, 152), (484, 126), (500, 84), (520, 44), (556, 44), (574, 126), (572, 180), (548, 190), (520, 172), (498, 164)]], 0, 0), u, v)
    FP = [(180, 120), (150, 121), (122, 134), (100, 160), (84, 188), (72, 210), (66, 221), (80, 236), (90, 250), (108, 262), (128, 268), (146, 282), (152, 300), (162, 316), (180, 323)]; FP = FP+[(360-a, b) for a, b in FP[::-1]]; v0 = v; ax = np.abs(x)/1.02; ew = sm(14, 24, ax)*sm(84, 60, ax)*sm(188, 198, v)*sm(228, 218, v); fu, fv = 180-np.sign(x)*(ax+ew*(ax-37)*.17), F2(v-ew*(v-206)*.15); sk = [(84, 40), (70, 90), (78, 160), (112, 168), (142, 160), (156, 122), (148, 104)]
    ff = smp(pick(FP, [sk, [(360-a, b) for a, b in sk]], 0, 0, 2), fu, fv); fe = smp(pick([(80, 45), (77, 60), (76, 90), (79, 125), (86, 150), (100, 172), (128, 164), (146, 142), (152, 118), (138, 104), (118, 86), (100, 62)], [], 0, 0, 1), 180-np.abs(x)/1.02, (706-z)/1.03+215)
    kf = sm(74, 60, np.abs(x)/1.02)*sm(252, 238, v)*sm(505, 485, u)*sm(.12, .30, -nor[:, 1]); kf = np.maximum(kf, sm(.55, .80, -nor[:, 1])*sm(520, 490, u)); kf = kf*(1-sm(246, 256, v)*sm(27, 34, np.abs(x)/1.02)); kf = np.where(jaw, 0, kf); hc = sd*(1-kf[:, None])+ff*kf[:, None]; col = col*(1-ha[:, None])+hc*ha[:, None]
    tp = body*(1-ear)*ha*sm(.35, .75, nor[:, 2])*sm(172, 142, v)*.85; col = col*(1-tp[:, None])+A([[206, 214, 218.]])*tp[:, None]      # 頭の天辺：絵の縁の線を写さず、地の毛へつなぐ
    bk = A([[208, 216, 220.]])*(1-sm(800, 862, z)[:, None])+A([[52, 50, 52.]])*sm(800, 862, z)[:, None]; kk = sm(.28, .55, -nor[:, 1])[:, None]; col = col*(1-ear[:, None])+(fe*kk+bk*(1-kk))*ear[:, None]
    jc = A([[196, 205, 210.]])*(1-.20*sm(-.2, -.9, nor[:, 2])-.16*sm(328, 319, px))[:, None]; col = np.where(jaw[:, None], jc, col)      # 下顎：絵の線を伸ばさず、毛の色で塗る
    fr_ = sm(.25, .6, -nor[:, 1])*body*(1-ear); ck = np.maximum(fr_*sm(244, 254, v)*sm(292, 280, v)*sm(24, 32, np.abs(x)/1.02), fr_*sm(276, 286, v)*sm(345, 318, v)*(px > 345)*sm(400, 385, px)); col = col*(1-ck[:, None])+A([[196, 203, 206.]])*(1-.30*sm(262, 290, v)*sm(350, 305, v))[:, None]*(1+.03*np.sin(x*.9+z*.13))[:, None]*ck[:, None]      # 口角の横と喉元は、絵の線が伸びるので毛の色だけにする
    ch = sm(300, 318, v)*sm(452, 425, px)*sm(470, 455, py)*(body*(1-ha))*.45; col = col*(1-ch[:, None])+A([[214, 222, 226.]])*ch[:, None]      # 胸の毛は、絵の陰を少し払う
    cl = body*(1-ha)*(1-ear)*sm(515, 465, py)*.80; col = col*(1-cl[:, None])+A([[212, 220, 224.]])*cl[:, None]      # 胴の毛は、絵の白さに寄せる
    lg = body*(1-ha)*sm(478, 510, py)*np.clip(1.15-.55*np.abs(nor[:, 0])+sm(566, 578, py), 0, 1); rc = np.stack([ip(py, (470, a_), (530, b_), (560, c_), (585, d_), (600, e_)) for a_, b_, c_, d_, e_ in ((196, 132, 86, 60, 48), (202, 136, 88, 60, 47), (206, 141, 93, 65, 52))], 1); col = col*(1-lg[:, None])+rc*lg[:, None]      # 足の前後と足先：絵の縁を引き伸ばさず、墨色へのぼかしだけを移す
    # 毛筋：絵の荒さを隠す、細い流れ
    vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; head = np.maximum(ha, ear); neck = (1-head)*sm(455, 415, px)*sm(480, 440, py); leg = sm(470, 505, py); fl = np.zeros_like(pos)+[0, .92, -.38]; away = pos-A(U3(318, 345)); away /= np.linalg.norm(away, axis=1)[:, None]+1e-6
    fl = mix(fl, A([[0, .38, -.92]]), neck); fl = mix(fl, A([[0, .1, -.99]]), leg); fl = mix(fl, away, head); fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6; fl = fl+.24*np.sin(pos @ A([.031, .043, .021])*1.7)[:, None]*np.cross(nor, fl)
    lic = lambda p, L, m=11: sum(ndi.map_coordinates(vol, ((pos+fl*t)/p).T % 127, order=1, mode='wrap') for t in np.linspace(-L/2, L/2, m))/m**.5; a, b = [q/q.std() for q in (lic(2.0, 34), lic(5., 64))]; ao = np.zeros(len(pos))
    for t, w in ((7, .30), (18, .35), (44, .35)): ao += w*np.clip(ndi.map_coordinates(f, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    q = 1-.55*head+.75*head*(1-ear)*sm(190, 160, v)*sm(410, 440, u); dk = np.clip((-b-.95)/.8, 0, 1)*.10*q; ik = np.clip((-a-1.15)/.7, 0, 1)*np.clip(b+.9, 0, 1)*.30*(1-head)*(1-.5*leg); col = mix(col, A([[138, 142, 144.]]), ik); col = col*((1+.040*a*q+.035*b*q)*(1-dk)*(.80+.24*np.clip(ao*1.25, 0, 1)))[:, None]*A([[1.07, 1.10, 1.12]])
    nk_ = np.clip(neck*1.15, 0, 1)*(1-.7*sm(.3, .0, np.clip(ao, 0, 1))); c_ = lic(1.7, 46, 31); c_ /= c_.std(); col = col*(1+nk_*(.085*c_+.05*a))[:, None]; col = mix(col, A([[120, 124, 128.]]), nk_*np.clip((-c_-1.05)/.6, 0, 1)*.42)      # 首と胸：細い毛筋
    # 口の中：切り口は、暗い赤茶
    lip = np.where(jaw, ip(px, *LIPJ), ip(px, *LIP)); lp_ = ip(px, *LW)
    ln = (body*sm(1.0, .45, np.abs(py-lip+.1))+jaw*sm(1.5, .9, py-lip))*(px > 321)*sm(364, 361, px)*((np.abs(nor[:, 2]) < .9) | jaw); col = mix(col, A([[36, 28, 38.]]), ln*.90); mo = (body & (nor[:, 2] < -.2) & (py > lip-9) & (py < lip+8) | body & (px > 354) & (py > lip-5) | jaw & (nor[:, 2] > .2) & (py > lip-3) & (py < lip+7) | jaw & (py > lip+.3) & (np.abs(x)/K < lp_-2.2) & (nor[:, 2] > -.3) & (px > 325))*(px < 371)*(py < 358)*(px > 322.5)*sm(.6, 1.6, lp_-np.abs(x)/K); dp_ = sm(1.5, 5, lp_-np.abs(x)/K)*(1-.86*sm(350, 361, px)); col = mix(col, A([[74, 62, 92.]])*(1+.05*a+.10*np.sin(px*2.4)*body)[:, None]*(.30+.70*dp_)[:, None], mo)
    k = nm == 'Rope'; col[k] = (A([[90, 118, 140.]])*((1+.10*a+.08*b)*(.70+.30*np.clip(ao, 0, 1)))[:, None])[k]; k = nm == 'Straw'; col[k] = (A([[98, 128, 150.]])*(1+.16*a+.12*b)[:, None])[k]; k = nm == 'Paper'; col[k] = A([206, 224, 232.]); k = nm == 'Bells'; q = np.ones(len(pos))
    for *c_, r_ in Z['bell']: d = np.linalg.norm(pos-c_, axis=1); m = d < r_*1.3; q = np.where(m & (np.abs(z-c_[2]) < r_*.06), 1.3, q); q = np.where(m & ((np.abs(x-c_[0]) < r_*.09) & (z < c_[2]-r_*.25) | (np.hypot(x-c_[0], z-c_[2]+r_*.36) < r_*.17)) & (y < c_[1]), .16, q)
    col[k] = (A([[58, 122, 158.]])*(q*(.86+.40*nor[:, 2]))[:, None]*(1+.05*b)[:, None])[k]; 
    k = nm == 'Shiwa'
    if k.any(): col[k] *= crease_at(pos[k])[:, 3:]
    k = nm == 'Cheek'; e_ = sm(352, 358, px)[:, None]; col[k] = (A([[46, 38, 52.]])*(1-e_)+A([[168, 178, 184.]])*e_*(1+.05*a)[:, None])[k]; k = nm == 'Tongue'; col[k] = (A([[100, 88, 132.]])*((1+.04*a)*(1-.72*sm(346, 361, px)))[:, None])[k]; k = nm == 'Claws'; col[k] = A([44, 46, 50.]); k = np.isin(nm, ('Teeth', 'TeethLow', 'Fang', 'FangLow')); col[k] = A([200, 222, 234.]); return col


FPATH = [U3(442-FDX, 442, 22), U3(442-FDX, 480, 20), U3(440-FDX, 510, 20), U3(440-FDX, 545, 20), U3(432-FDX, 582, 21)]; HPATH = [U3(552, 430, 24), U3(548, 478, 27), U3(568, 506, 28), U3(587, 528, 30), U3(582, 582, 36)]


def skel(B, LIMB, SOFT):
    dog.skel(B, LIMB, SOFT); del B['Tail2']
    J = dict(Hips=U3(556, 414), Spine=U3(506, 408), Chest=U3(446, 408), Neck=U3(412, 382), Head=U3(390, 344), Tail1=(0, 226, 496), **{k+s: (g*q[0], q[1], q[2]) for s, g in LR for k, q in dict(FUpper=U3(438-FDX*.6, 438, 22), FLower=U3(448-FDX, 482, 20), FPaw=U3(440-FDX, 560, 20), HUpper=U3(548, 434, 25), HLower=U3(540, 484, 28), HMeta=U3(588, 527, 30), HPaw=U3(585, 572, 35)).items()})
    for k, q in J.items(): B[k] = (B[k][0], tuple(q))
    B['Snout'] = ('Head', U3(351, 341)); B['Jaw'] = ('Head', HINGE); B.update({b: ('Head', o) for b, (o, _) in SHIWA.items()}); B['FangU'] = ('Snout', U3(338, 354.6)); B['FangD'] = ('Jaw', U3(329.5, 357.0)); C = dog.curve([(*p, 0, 1) for p in TA], 12)[:, :2]
    B['EarL'] = ('Head', (44., -286., 704.)); B['EarR'] = ('Head', (-44., -286., 704.)); B['Suzu'] = ('Neck', U3(372, 392))      # 耳, 胸の大鈴（体に遅れて揺れる）
    for i in range(9):
        for j, u in enumerate((.10, .36, .62)): c = C[int(u*(len(C)-1))]; B[f'Q{i}{"abc"[j]}'] = ('Tail1' if j == 0 else f'Q{i}{"abc"[j-1]}', tuple(path(i)[0][int(u*120)]))


def weights(part, V, B, chain):
    one = np.ones(len(V)); x, y, z = V.T
    sn = st((353-(y/K+CX))/15)      # 鼻先は、牙をむくと上へ反る
    if part == 'Teeth': return {'Snout': sn, 'Head': 1-sn}
    if part == 'Fang': return {'FangU': one}
    if part == 'FangLow': return {'FangD': one}
    if part == 'TeethLow': return {'Jaw': one}
    if part == 'Shiwa': c = crease_at(V); return {**{b: c[:, i] for i, b in enumerate(SHIWA)}, 'Snout': sn*(1-c[:, :3].sum(1)), 'Head': (1-sn)*(1-c[:, :3].sum(1))}
    if part == 'Cheek': j = np.clip(((GY-ip(y/K+CX, *LIP))*K+1.5-z)/3, 0, 1); return {'Jaw': j, 'Head': 1-j}
    if part in ('Jaw', 'Tongue'): j = st((365-(y/K+CX))/13); return {'Jaw': j, 'Head': 1-j}      # 口角と舌の根は、頭に残る
    if part == 'Bells': c = np.abs(x) < 45; return {'Suzu': c*1., 'Neck': (~c)*.70, 'Chest': (~c)*.30}      # 鈴は硬いまま揺れる
    if part in ('Rope', 'Bells', 'Paper', 'Straw'): h = .72+.23*st((z-520)/130); g = (part != 'Rope')*st((U3(400, 0)[1]-y)/12); return {'Neck': h*(1-g), 'Chest': (1-h)*(1-g), 'Suzu': g}
    W, lf = {}, one.copy()
    for s, g in LR:      # 腿と上腕は、肉を丸ごと骨に付ける（半分だけ付けると、脚を振った時に伸びて薄くなる）
        for C_, r_, on, near, far, back in (([('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (34, 16), (46, 58), 62, 112, 1.), ([('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (50, 26, 16), (62, 58), 78, 150, .45)):
            a, b = A(B[C_[0][0]][1], float), A(B[C_[1][0]][1], float); L = np.linalg.norm((b-a)[1:]); ax = (b-a)[1:]/L; t = (V[:, 1:]-a[1:]) @ ax; c = np.clip(t, 0, L); e = V[:, 1:]-a[1:]-c[:, None]*ax; d = np.hypot(e[:, 0]*np.where(e[:, 0] > 0, back, 1.), e[:, 1]*(t > L)); hind = C_[0][0][0] == 'H'
            m = st((t+on[0])/(on[0]+on[1]))*st((far-d)/(far-near))*st((g*x-(4 if hind else 0))/30); m = np.where((z < 285) & (g*x > 0) & ((y < 40) == (not hind)), 1, m); m = np.minimum(m, lf)
            for k_, v in chain(V, None, C_, B, r_).items(): W[k_] = W.get(k_, 0)+v*m
            lf = lf-m
    for b, q in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = W.get(b, 0)+lf*q; lf = lf*(1-q)
    W['Hips'] = W.get('Hips', 0)+lf
    m = poly(HEAD); d = (ndi.distance_transform_edt(~m)-ndi.distance_transform_edt(m))/Q3; px, py = y/K+CX, GY-z/K; q = st((9-ndi.map_coordinates(d, [(py+.5)*Q3, (px+.5)*Q3], order=1, mode='nearest'))/20); q = np.where((px < 372) & (py < 362) | (py < 318) & (px < 408), 1, q)*(py < 385); W = {k: v*(1-q) for k, v in W.items()}; er = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); d = ndi.map_coordinates(er['ear'].astype(np.float32), ((V-er['lo'])/float(er['h'])).T, order=1, mode='nearest'); g = st((9-d)/8)*st((z-700)/58)*st((np.abs(x)-10)/26); W['Snout'] = q*(1-g)*sn; W['Head'] = q*(1-g)*(1-sn); W['EarL'], W['EarR'] = q*g*(x > 0), q*g*(x <= 0); return W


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
        br, sw = sin(2*p, .05), sin(p); return {'move': (9*sw, 0, -24+3.5*sin(2*p)), 'Hips': (2, 1.5*sin(p, .12), -2.5*sin(p, .1)), 'Spine': (1.5+.8*br, 0, 2*sin(p, .06)), 'Chest': (3-1.2*br, 4.5*sw, 2.5*sin(p, .04)), 'Neck': (15+1.5*br, -3*sin(p, .05), -4*sin(p, .1)), 'Head': (-20-br, -2.5*sin(p, .08), 3*sin(p, .16)), 'Jaw': (1.2*max(sin(p, .3), 0), 0, 0), 'EarL': (-9*tick(p, .22)+3*sin(p, .2), 14*tick(p, .22), 0), 'EarR': (-9*tick(p, .61)-9*tick(p, .67), -14*tick(p, .61)-12*tick(p, .67), 0), 'Suzu': (2.*sin(2*p, .2), 5*sin(p, .16), 0),
                'fL': (13, -46, 0, 0), 'fR': (-15, 26, 0, 0), 'bL': (9, 30, 0, 0), 'bR': (-10, -34, 0, 0), 'Tail1': (2*sin(p, .15), 0, 3*sin(p, .2)), **fan(lambda i, j: pi2*(p*(1+(i % 3 == 2))+i*.27-j*.13), lambda i, j: 5*sin(p, i*.11), 4.6)}
    def run(p):
        """狐の駆け足。後ろ足で蹴って一直線に伸び（p=.22 ごろ）、前足で受けて背を丸め、後ろ足が前足を追い越す（p=.72 ごろ）。頭の高さは変えない"""
        q = {}; c = np.cos(pi2*(p-.72)); m = np.cos(pi2*(p-.74)); up = .5+.5*np.cos(2*pi2*(p-.22))      # c: 1=縮む, -1=伸びる
        for k, o in dict(bL=0., bR=-.07, fL=-.42, fR=-.50).items():
            f = k[0] == 'f'; y, z, a = step(p+o, 590, .22, 96 if f else 46, (-14, 34, 52 if f else 40)); q[k] = ((-24 if k[1] == 'L' else 24)*(1 if f else .7), y+(40 if f else -14), z, a)
        q.update({'move': (0, 0, -24+24*up+14*c), 'Hips': (-18*c-3, 0, 3*sin(p)), 'Spine': (22*c+3, 0, 0), 'Chest': (24*c+4, 3*sin(p, .1), -3*sin(p)), 'Neck': (37-13*m, 0, 0), 'Head': (-31-9*m, 0, 0), 'Jaw': (5+3*c, 0, 0), 'EarL': (-24-4*c, 7, 12), 'EarR': (-24-4*c, -7, -12), 'Suzu': (-14+12*np.cos(pi2*(p-.85)), 6*sin(p, .3), 0), 'Tail1': (14*np.cos(pi2*(p-.84)), 0, 0), **fan(lambda i, j: pi2*(p+i*.05-j*.16), lambda i, j: 58+12*np.cos(pi2*(p-.88-j*.14)), 7.)}); return q
    T, H = 2.8, 1.36      # 長さ, 噛む時刻
    def bite(p):
        t = p*T; o = t-.56; e = lambda a, b, x=None: st(((o if x is None else x)-a)/(b-a)); E = lambda a, b: st((t-a)/(b-a))
        low = E(0, .20)*(1-e(.33, .42)); sink = E(.52, .84)*(1-e(.33, .42)); co = .45*low+.55*sink; wig = E(.30, .42)*(1-E(.74, .86)); W = lambda lag=0.: wig*np.sin(pi2*(t-lag)/.24)      # 跳ぶ前に、腰を小刻みに振る
        fly = e(.36, .50)*(1-e(.84, 1.0)); u = np.clip((o-.36)/.52, 0, 1); op = e(.40, .62)*(1-e(.77, .82)); land = e(.86, .96)*(1-e(1.0, 1.30)); arc = 4*u*(1-u); hold = e(.78, .84)*(1-E(2.05, 2.35)); sh = E(1.46, 1.54)*(1-E(1.86, 2.10)); S_ = lambda lag=0.: sh*np.sin(pi2*(t-1.46-lag)/.27); back = E(2.12, 2.52)      # 首を振って引きちぎり、振り返る
        ear = min(22*sink+30*fly+24*hold*(1-back), 30); ne = 26*op      # 吠える時は、首を前へ伸ばして顔を突き出し、耳を後ろへ伏せる
        q = {'move': (7*W(), 70*co-560*st(u)*.5-560*u*.5+16*S_(.05), -96*co+430*arc-76*land-22*hold), 'Hips': (9*co-34*fly*(1-u)**.7+16*fly*u, 3*W(.02), 5*W()-6*S_(.10)), 'Spine': (6*co-9*fly*(1-u)+4*land, 0, -4*W(.03)+4*S_(.06)), 'Chest': (6*co-11*fly*(1-u)+6*hold, 7*S_(.04), 9*S_(.04)), 'Neck': (20*co+ne+15*hold-6*back, 8*S_(.02), 16*S_(.02)+34*back), 'Head': (-16*co-ne-9*op+8*hold+2*back, 24*S_(), 13*S_()+36*back), 'Jaw': (45*op+3*sink, 0, 0),
             'EarL': (-ear, .3*ear+6*S_(-.03), .5*ear), 'EarR': (-ear, -.3*ear+6*S_(-.03), -.5*ear), 'Suzu': (-14*co-46*fly*(1-u)+34*e(.84, .94)*(1-e(.98, 1.2))+10*S_(.10), 26*S_(.09)+8*W(.05), 0), 'Tail1': (-8*fly+10*land, 0, 5*W(.05))}
        g = 560*u*.5+560*st(u)*.5
        for k, s_ in (('fL', -1), ('fR', 1)): q[k] = (s_*18*fly-s_*12*hold, -g-(250+170*np.sin(np.pi*u))*fly*(1-.35*u)-16*land-s_*30*hold+s_*16*co, (430*arc+215*(1-u)**.8+170*np.sin(np.pi*u))*fly, 46*fly*(1-u))
        for k, s_ in (('bL', 1), ('bR', -1)): b = e(.44, .62)*(1-e(.90, 1.04)); g2 = 560*e(.50, 1.02); q[k] = (s_*12*b+s_*8*hold, -g+(g-g2)*(1-b)+(400*(1-u)-90*u)*b+s_*24*hold, (430*arc+90*u+150*np.sin(np.pi*u))*b, 78*b*(1-u))
        def fold(i, j):      # 畳んだ束から、一本ずつ、行き過ぎて戻りながら開く。跳ぶ間は後ろへ流れ、着くと前へあおられる
            x = max(t-.06-.045*i-.05*j, 0); shut = 82*(1-(1-np.exp(-7.5*x)*np.cos(10*x))); y = o-.07*(j+1)-.012*i; f = e(.36, .50, y)*(1-e(.86, 1.02, y)); k = max(y-.92, 0); return shut+58*f-46*np.exp(-5*k)*np.sin(9*k)*(k > 0)
        q.update(fan(lambda i, j: pi2*(t*1.15+i*.27-j*.15), fold, 5.5+4*fly)); return q
    TH = 2.7
    def howl(p):      # 吠える：頭を引いて息を吸い、前足を踏み出しながら首ごと突き出し、頭を振って吠え、唸って戻る
        t = p*TH; E = lambda a, b: st((t-a)/(b-a)); br, sw = np.sin(pi2*t/2.7), np.sin(pi2*t/2.7+.6)
        pull = E(.02, .46)*(1-E(.46, .64)); go = E(.47, .66)*(1-E(1.78, 2.42)); over = np.exp(-6*max(t-.66, 0))*np.sin(15*max(t-.66, 0)); op = E(.50, .68)*(1-E(1.62, 1.98)); env = E(.62, .76)*(1-E(1.45, 1.8)); tr = lambda lag=0., f_=9.5: env*np.sin(pi2*f_*(t-lag)); turn = env*np.sin(pi2*(t-.62)/1.15); puffs = 1-.5*env*max(np.sin(pi2*(t-.8)/.8), 0)**4
        step_ = E(.40, .52)*(1-E(.54, .64)); q = {'move': (4*turn, 46*pull-78*go-10*over, -14*pull-26*go-10*over+3*tr(.02)), 'Hips': (5*pull+7*go, 0, -5*turn), 'Spine': (-5*pull+3*go+.6*tr(.03), 0, -2*turn), 'Chest': (-9*pull+3*go+5*over+1.*tr(.02), 4*turn, 4*turn), 'Neck': (8-20*pull+16*go+7*over+1.4*tr(.01), 2*turn, 7*turn), 'Head': (-12+30*pull-24*go-6*over+1.8*tr(), 9*turn+1.5*tr(.05, 7.3), 9*turn),
             'Jaw': (5*pull+46*op*puffs+2.2*tr(.02)+3*E(1.9, 2.1)*(1-E(2.3, 2.6))*(.6+.4*np.sin(pi2*14*t)), 0, 0), 'Suzu': (10*pull-20*go-14*go*np.exp(-2.2*max(t-.7, 0))*np.cos(8*max(t-.7, 0))+3*tr(.08, 6.), 8*np.sin(pi2*(t-.75)/.6)*env, 0), 'Tail1': (-6*pull+9*go+4*over, 0, 3*sw)}
        ear = -6*pull+30*go+2*tr(.03); q['EarL'], q['EarR'] = (-ear, .4*ear, .5*ear), (-ear, -.4*ear, -.5*ear)
        q['fL'] = (13+12*go, -46*(1-go)-118*go, 74*step_, -30*step_); q['fR'] = (-15-10*go, 26+4*go, 0, 0); q['bL'] = (9+7*go, 30+10*go, 0, 0); q['bR'] = (-10-7*go, -34, 0, 0)
        def fold(i, j): y = t-.05*j-.022*i; a = st((y-.05)/.4)*(1-st((y-.50)/.16)); b = st((y-.50)/.20)*(1-st((y-1.85)/.6)); z = max(y-.70, 0); return 5+30*a-34*b-20*b*np.exp(-4.5*z)*np.sin(13*z)
        q.update(fan(lambda i, j: pi2*(t*(1.1+.9*env)+i*.27-j*.15), fold, 4.6+3.2*go)); return q
    TC, TS, TW = 1.6, 1.5, 1.7      # 爪・踏み込んで噛む・尾の狐火（当たる時刻は .64 / .60 / .74）
    def claw(p):      # 後ろ足で立ち上がり、右の前足を振りかぶって、斜めに叩き裂く。跳ばない
        t = p*TC; E = lambda a, b: st((t-a)/(b-a)); up = E(.02, .40)*(1-E(.50, .66)); cut = E(.50, .66); low = cut*(1-E(1.0, 1.5)); bk = E(1.0, 1.5); k = max(t-.66, 0); o = np.exp(-7*k)*np.sin(16*k)*(k > 0); sg = E(.30, .50)*(1-E(.62, .70))
        q = {'move': (-14*up+30*low, 44*up-170*low-14*o, 104*up-52*low-24*(1-up)*(1-low)-10*o), 'Hips': (-39*up+9*low+3*o, -4*up+5*low, 5*up-9*low), 'Spine': (-9*up+6*low, 0, 5*up-8*low), 'Chest': (-10*up+8*low+4*o, 10*up-13*low, 8*up-14*low), 'Neck': (12+17*up+10*low, 0, 6*up+4*low), 'Head': (-15-2*up-12*low, 5*up-7*low, -8*up+13*low), 'Jaw': (20*up+38*E(.44, .60)*(1-E(.86, 1.2)), 0, 0), 'EarL': (-8-20*(up+low), 8, 10), 'EarR': (-8-20*(up+low), -8, -10), 'Suzu': (22*up-26*low+14*o, 9*o, 0), 'Tail1': (-10*up+14*low, 0, -8*up+10*low)}
        q['fR'] = (-15-70*sg+120*cut*(1-bk), 26*(1-cut)-90*up-110*sg-(380*cut)*(1-bk), 430*up+230*sg+16*cut*(1-E(.66, .72)), 40*up-20*sg)      # 振りかぶって、外から内へ
        q['fL'] = (13+10*low, -46-50*up-140*low, 250*up, 34*up); q['bL'] = (9+14*(up+low), 30-24*up+30*low, 0, 0); q['bR'] = (-10-14*(up+low), -34+34*up+26*low, 0, 0)
        def fold(i, j): y = t-.045*j-.014*i; a = st((y-.05)/.34)*(1-st((y-.50)/.15)); z = max(y-.66, 0); return 8+34*a-38*np.exp(-3.4*z)*np.cos(7*z)*(z > 0)*st(z/.08)
        q.update(fan(lambda i, j: pi2*(t*1.2+i*.27-j*.15), fold, 5.)); return q
    def snap(p):      # 首を引いて身を沈め、前足を大きく踏み出しながら、首ごと突き出して噛み、振り回す
        t = p*TS; E = lambda a, b: st((t-a)/(b-a)); pull = E(.02, .34)*(1-E(.38, .56)); go = E(.40, .58)*(1-E(1.0, 1.42)); op = E(.36, .52)*(1-E(.57, .61)); hold = E(.58, .62)*(1-E(.98, 1.12)); W = lambda lag=0.: hold*np.sin(pi2*(t-.60-lag)/.25); stp = E(.36, .46)*(1-E(.50, .59)); s2 = E(1.02, 1.14)*(1-E(1.26, 1.40))
        q = {'move': (12*W(.05), 78*pull-250*go, -24-46*pull-34*go), 'Hips': (7*pull+6*go, 0, -5*W(.10)), 'Spine': (-3*pull+3*go, 0, 4*W(.07)), 'Chest': (-4*pull+4*go, 6*W(.04), 8*W(.04)), 'Neck': (14-22*pull+34*go+6*hold, 7*W(.02), 15*W(.02)), 'Head': (-16+22*pull-34*go-12*op+8*hold, 22*W(), 14*W()), 'Jaw': (6*pull+50*op, 0, 0), 'EarL': (-8-20*(pull+go), 8+6*W(-.03), 11), 'EarR': (-8-20*(pull+go), -8+6*W(-.03), -11), 'Suzu': (12*pull-30*go+8*W(.1), 24*W(.09), 0), 'Tail1': (-6*pull+8*go, 0, 5*W(.12))}
        q['fL'] = (13+14*go, -46-250*go, 110*stp+60*s2, -34*stp); q['fR'] = (-15-12*go, 26-150*go, 70*E(.44, .50)*(1-E(.52, .60))+50*s2, -20*stp); q['bL'] = (9+8*go, 30-110*go, 60*stp+40*s2, 20*stp); q['bR'] = (-10-8*go, -34-150*go, 40*E(.46, .52)*(1-E(.54, .62))+40*s2, 0)
        def fold(i, j): y = t-.05*j-.018*i; a = st((y-.04)/.30)*(1-st((y-.44)/.16)); b = st((y-.40)/.16)*(1-st((y-.66)/.3)); return 6+22*a+50*b
        q.update(fan(lambda i, j: pi2*(t*1.3+i*.27-j*.15), fold, 5.5)); return q
    def tail(p):      # 前足を突いて伏せ、九つの尾を頭上から前へ振り抜いて、狐火を放つ
        t = p*TW; E = lambda a, b: st((t-a)/(b-a)); low = E(.02, .36)*(1-E(1.12, 1.62)); kick = E(.50, .72)*(1-E(.90, 1.25)); op = E(.52, .70)*(1-E(1.0, 1.3)); k = max(t-.74, 0); o = np.exp(-6*k)*np.sin(15*k)*(k > 0)
        q = {'move': (0, 40*low-90*kick, -24-58*low+26*kick), 'Hips': (12*low+8*kick, 0, 0), 'Spine': (4*low+6*kick+2*o, 0, 0), 'Chest': (5*low-3*kick, 0, 0), 'Neck': (12+4*low, 0, 0), 'Head': (-17-20*low-10*kick, 0, 0), 'Jaw': (34*op, 0, 0), 'EarL': (-10-20*low, 8, 11), 'EarR': (-10-20*low, -8, -11), 'Suzu': (-10*low-10*kick+12*o, 0, 0), 'Tail1': (-16*E(.05, .45)*(1-E(.50, .68))+26*kick, 0, 0)}
        q['fL'] = (13+26*low, -46-70*low, 0, 0); q['fR'] = (-15-26*low, 26-140*low, 0, 0); q['bL'] = (9+18*low, 30, 0, 0); q['bR'] = (-10-18*low, -34+40*low, 0, 0)
        def fold(i, j): y = t-.055*j-.010*abs(i-4); a = st((y-.05)/.36)*(1-st((y-.48)/.18)); b = st((y-.48)/.20)*(1-st((y-.98)/.5)); z = max(y-.68, 0); return 6+40*a-78*b-26*np.exp(-5*z)*np.sin(13*z)
        q.update(fan(lambda i, j: pi2*(t*1.2+i*.27-j*.15), fold, 4.5)); return q
    def fang(g):      # 口が開くと、寝ていた牙が立つ
        def h(p): q = g(p); o = st((q['Jaw'][0]-4)/12); q['FangU'] = (-58*o, 0, 0); q['FangD'] = (66*o, 0, 0); q['Snout'] = (-9*o, 0, 0); q['ShiwaL'] = (-4.2*o, 0, 4.0*o); q['ShiwaR'] = (-4.2*o, 0, -4.0*o); q['Miken'] = (-7.0*o, 0, 0); return q
        return h
    idle, run, bite, howl = fang(idle), fang(run), fang(bite), fang(howl); more = {k: (L, {b: [(i/30, fang(g)(i/round(L*30))[b]) for i in range(round(L*30)+1)] for b in fang(g)(0)}) for k, L, g in (('claw', TC, claw), ('snap', TS, snap), ('tail', TW, tail))}; m = int(round(TH*30)); n = int(round(T*30)); return {'move': (0, 0, -4)}, dict(idle=(5., idle, 0), run=(.40, run, 590/.22/.40), bite=(T, {k: [(i/30, bite(i/n)[k]) for i in range(n+1)] for k in bite(0)}), howl=(TH, {k: [(i/30, howl(i/m)[k]) for i in range(m+1)] for k in howl(0)}), **more)


if __name__ == '__main__':
    tail_paint(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art/tex/tailfox_'))
