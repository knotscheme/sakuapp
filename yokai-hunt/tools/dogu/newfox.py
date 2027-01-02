s=open('tools/fox.py').read()
cut=lambda a,b:s[s.index(a):s.index(b)]
SW=cut('def sweep(','RING = lambda'); MO=s[s.index('def motion('):]
new='''"""九尾の衣の大狐（奥義と、避けた後の残像）。ユーザーの三面図 art/raw/kitsune_sheet.jpg と拡大図 kitsune_parts.jpg から起こす。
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
TRUNK = [(355, 352), (360, 380), (362, 400), (367, 420), (373, 436), (385, 448), (388, 458), (396, 468), (406, 476), (430, 480), (455, 476), (472, 476), (490, 470), (500, 462), (514, 455), (526, 452), (545, 468), (575, 468), (586, 455), (588, 440), (584, 426), (577, 410), (566, 396), (556, 386), (546, 377), (520, 372), (480, 374), (462, 366), (452, 361), (440, 357), (433, 349), (430, 335), (424, 318), (412, 300), (400, 293), (380, 300), (362, 330)]
HEAD = [(309, 349), (316, 341), (326, 333), (334, 327), (335, 316), (338, 307), (346, 299), (356, 294), (366, 290), (376, 289), (392, 291), (402, 300), (407, 314), (410, 330), (406, 343), (397, 352), (382, 356), (366, 358), (352, 359), (341, 364), (328, 365), (318, 360), (311, 354)]
FLEG = [(424, 440), (464, 436), (468, 476), (462, 492), (456, 520), (451, 545), (452, 564), (447, 578), (444, 594), (424, 600), (404, 598), (406, 584), (418, 577), (426, 572), (430, 560), (429, 530), (429, 500), (428, 482), (424, 466)]
HLEG = [(524, 430), (527, 452), (530, 470), (534, 488), (544, 504), (560, 517), (571, 530), (576, 545), (575, 568), (562, 575), (556, 586), (557, 594), (592, 594), (595, 575), (597, 550), (599, 524), (588, 508), (581, 494), (582, 480), (588, 455), (587, 438), (580, 416), (560, 404), (540, 408)]
EAR = [(126, 300), (125, 280), (126, 266), (130, 260), (136, 262), (147, 276), (157, 288), (162, 292), (154, 304), (143, 313), (136, 320), (130, 313)]
FRONT = [(125, 264), (133, 260), (160, 290), (178, 290), (204, 260), (211, 266), (210, 300), (207, 318), (218, 335), (209, 352), (206, 362), (212, 385), (214, 420), (214, 440), (206, 462), (200, 480), (180, 478), (168, 485), (158, 478), (136, 478), (130, 460), (124, 440), (124, 420), (126, 385), (132, 362), (129, 350), (120, 335), (131, 318), (126, 300)]
LIP = ((312, 357), (320, 357.5), (328, 357.5), (336, 355.5), (345, 352), (352, 349.5), (360, 349), (372, 349))      # 口の線
HINGE = U3(367, 347); Q3 = 3


def poly(P, wh=(1024, 768), k=Q3):
    import cv2
    m = np.zeros((wh[1]*k, wh[0]*k), np.uint8); cv2.fillPoly(m, [np.round((A(P, float)+.5)*k).astype(np.int32)], 1); return m > 0


def ink(im, k=Q3):
    """絵のある所（背景の灰色でない所）"""
    import cv2
    a = cv2.GaussianBlur(im, (0, 0), .6).astype(np.float32); d = np.maximum(np.abs(a-134).max(2)-6, (a.max(2)-a.min(2))*1.2-4); m = cv2.resize(d, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC) > 14
    return ndi.binary_fill_holes(ndi.binary_opening(ndi.binary_closing(m, iterations=3), iterations=1))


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


'''+SW+'''NECK = [(0, 438, 355), (22, 434, 361), (37, 426, 375), (40, 415, 391), (34, 399, 404), (20, 381, 411), (0, 367, 413)]      # 注連縄の道筋（左右 px, 横の絵の x, 高さ）


def ring(s):
    """首の周りの縄の芯。体の表面から、縄の太さの半分だけ浮かせる"""
    P = NECK+[(-a, b, c) for a, b, c in NECK[-2:0:-1]]; P = A([U3(b, c, a) for a, b, c in P]); P = np.vstack([P[-3:], P, P[:3]]); C = dog.curve(np.c_[P, np.ones(len(P))], 12)[36:36-36+12*12+1, :3] if 0 else dog.curve(np.c_[P, np.ones(len(P))], 12)[:, :3]; i0 = 3*12; C = C[i0:i0+12*12+1]; c0 = C[:-1].mean(0)
    for i in range(len(C)): C[i] = lift(s, C[i], C[i]-c0, 13)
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
            b = len(V); h = 22; o = e*(7 if i % 2 else -7); p = p0+A([0, 0, -h*i]); p = lift(s, p, n, 9)
            for t in (0, 2.4): V += [p+o-e*13+n*t+[0, 0, 6], p+o+e*13+n*t-[0, 0, 6], p+o+e*13+n*t-[0, 0, 6+h], p+o-e*13+n*t+[0, 0, 6-h]]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): F += [(b+f[0], b+f[1], b+f[2]), (b+f[0], b+f[2], b+f[3])]
        paper.append((A(V), A(F)))
    return dict(Rope=join(rope), Bells=join(bell), Paper=join(paper), Straw=join(straw)), bs


def build():
    F_ = dog.field(); im = art('kitsune_sheet'); I = ink(im); s = F_((-150, -470, -4), (150, 330, 896), 2.4); X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; o = []; one = lambda c: lambda u, v: np.full_like(u, c)
    f = solid(s, poly(TRUNK) & I, lambda x, y: np.minimum(ip(x, (360, 38), (400, 42), (432, 45), (480, 37), (530, 41), (560, 40), (588, 32)), ip(y, (300, 30), (340, 36), (380, 40), (420, 47))), one(0.), 61)
    for g in (1, -1):
        a = solid(s, poly(FLEG) & I, lambda x, y: ip(y, (440, 17), (470, 14), (490, 12), (510, 10), (530, 8.4), (560, 8.4), (574, 11), (582, 13.5), (592, 14)), lambda x, y: g*ip(y, (440, 23), (480, 20), (560, 20), (585, 21.5)), 17)
        b = solid(s, poly(HLEG) & I, lambda x, y: ip(y, (420, 17), (460, 17), (490, 13), (512, 9.5), (530, 8), (560, 8.4), (574, 11.5), (590, 14)), lambda x, y: g*ip(y, (420, 24), (470, 27), (525, 29), (560, 34), (585, 36)), 21)
        f = smin(smin(f, a, 26), b, 26)
    lw = lambda x: ip(x, (309, 3.5), (313, 5.5), (320, 7.5), (328, 9), (336, 10.5), (343, 12.5), (350, 15), (357, 18), (365, 23), (374, 31), (384, 39), (395, 42), (410, 35))
    hm = poly(HEAD) & (I | poly([(400, 291), (412, 300), (412, 345), (380, 360), (355, 362), (355, 340)])); hd = solid(s, hm, lambda x, y: np.minimum(lw(x), ip(y, (288, 16), (294, 26), (301, 32), (312, 36), (325, 40), (335, 45), (342, 43), (350, 36), (358, 27))), one(0.), 31, 2.4)
    ys = Y[None, :, None]/K+CX; zl = (GY-ip(ys, *LIP))*K; zz = Z[None, None, :]; front = ys < 367      # 口の線で、上と下に分ける
    pit = lambda r, x, py, w: np.sqrt(((X[:, None, None])/(w*K))**2+((ys-x)/r)**2+(((GY-zz/K)-py)/3.6)**2)-1      # 口の中のくぼみ
    up = np.where(front, np.maximum(hd, zl-zz), hd); up = np.maximum(up, -pit(20, 341, 353, 6.5)*9)
    f = smin(f, up, 10); f = np.where(front & (zz < zl) & (ys < 360), np.maximum(f, (ys < 360)*8.), f); jf = np.maximum(np.maximum(hd, zz-zl), (ys-368)*K); jf = np.maximum(jf, -pit(19, 341, 352.5, 6)*9)
    E_ = poly(EAR); E_ = E_ & I
    for g in (1, -1):      # 耳：前から見た輪郭。前は深くくぼむ
        m = E_ if g < 0 else E_[:, ::-1]
        if g > 0: m = np.zeros_like(E_); w = int(2*FX*Q3)+Q3; m[:, :w] = E_[:, :w][:, ::-1]
        yc = lambda u, v: ip(v, (262, 384), (290, 387), (320, 392)); e = solid(s, m, lambda u, v: ip(v, (260, 3), (280, 8), (300, 13), (320, 15)), None, 25, 2.2, 'front', yc); q = solid(s, ndi.binary_erosion(m, iterations=5), lambda u, v: ip(v, (264, 3), (280, 7.5), (300, 12), (320, 13)), None, 25, 2.2, 'front', lambda u, v: yc(u, v)-ip(v, (262, 2), (290, 6), (320, 8))); f = smin(f, np.maximum(e, -q), 9)
    f = np.maximum(f, .7-zz); s.f = f.astype(np.float32); j = F_.__new__(F_); j.lo, j.h, j.n = s.lo, s.h, s.n; j.f = jf.astype(np.float32); s.f = ndi.gaussian_filter(s.f, .55); j.f = ndi.gaussian_filter(j.f, .55)
    o += [('Body', s, .70), ('Jaw', j, .06)]; up_, lo_ = [], []      # 牙：閉じている時は、口の中へ寝かせておく
    for g in (1, -1):
        up_.append(sweep([U3(321, 355.5, g*3.6), U3(320.5, 361, g*3.9), U3(322, 367, g*3.6)], [6.2, 5, .8], 7)); lo_.append(sweep([U3(324, 359, g*3.0), U3(323, 353.5, g*3.4), U3(324, 348.5, g*3.2)], [5.6, 4.4, .8], 7))
        for i in range(5): x = 328+i*5.2; py = ip(x, *LIP); w = lw(x)*.62; h = (3.4, 3.0, 4.2, 4.8, 3.6)[i]; up_.append(sweep([U3(x, py-1.2, g*w), U3(x+.3, py+h, g*w)], [5.2, .8], 6)); lo_.append(sweep([U3(x+1.8, py+1.4, g*w*.86), U3(x+2.1, py-h*.9, g*w*.86)], [4.8, .8], 6))
        for i in range(3): up_.append(sweep([U3(316.5, 356, g*(.8+i*1.0)), U3(316.6, 358.6, g*(.8+i*1.0))], [2.6, 1.2], 5)); lo_.append(sweep([U3(318.5, 358, g*(.8+i*1.0)), U3(318.6, 355.2, g*(.8+i*1.0))], [2.4, 1.1], 5))
    D, bs = dress(s); o += [('Teeth', join(up_), None), ('TeethLow', join(lo_), None), ('Rope', D['Rope'], .12), ('Bells', D['Bells'], None), ('Paper', D['Paper'], None), ('Straw', D['Straw'], None)]
    np.savez(f'{os.environ["WORK"]}/fox_pts.npz', f=s.f.astype(np.float16), lo=s.lo, h=s.h, bell=A([(*c, r) for c, r in bs])); return o


# ---- 尾：拡大図の一本を、そのまま膨らませる
ANG = [np.radians(q) for q in (0, 30, -30, 57, -57, 88, -88, 116, -116)]; BOX = (60, 412, 676, 724); TA = [(66, 560), (130, 555), (200, 560), (270, 580), (340, 605), (410, 612), (470, 595), (520, 555), (565, 515), (610, 470), (662, 425)]
SZ = [1.08, 1., 1., 1.02, 1.02, .98, .98, .94, .94]


def frame(i):
    """i 番目の尾：付け根, 伸びる向き, 反り上がる向き, 厚みの向き"""
    a = ANG[i]; e = A([np.sin(a), 0, np.cos(a)]); b = np.radians(30+6*(abs(a) > 1)); d = e*np.cos(b)+A([0, np.sin(b), 0]); n = A([-np.cos(a), 0, np.sin(a)])*(1 if a >= 0 else -1); return A([0, 226, 496])+e*10, d, n, np.cross(d, n)


def tail_mesh():
    """(u, v, 厚み) の網と、絵の座標。u, v は拡大図の px"""
    import cv2
    im = art('kitsune_parts'); x0, y0, x1, y1 = BOX; a = cv2.GaussianBlur(im[y0:y1, x0:x1], (0, 0), .7).astype(np.float32); c = a.max(2)-a.min(2); bg = (np.abs(a.mean(2)-131) < 26) & (a[..., 0]-a[..., 2] < 40) & (c < 40); l, _ = ndi.label(bg); m = ~np.isin(l, np.unique(np.r_[l[0], l[-1], l[:, 0], l[:, -1]])[1:] if 0 else [k for k in np.unique(np.r_[l[0], l[-1], l[:, -1]]) if k])
    m = ndi.binary_fill_holes(ndi.binary_opening(m, iterations=1)); l, n = ndi.label(m); m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); return m, a


def tails():
    """[(名前, 頂点, 面, 絵の座標, 重み)]"""
    from skimage import measure
    m, _ = tail_mesh(); k = 2; M = ndi.zoom(m.astype(np.float32), .5, order=1) > .5; M = np.pad(M, 3); D = ndi.distance_transform_edt(M)*k; R = np.maximum(ndi.gaussian_filter(ndi.maximum_filter(D, size=41), 9), 4); t = np.clip(D/R, 0, 1); H = R*.80*np.sqrt(1-(1-t)**2); out = ndi.distance_transform_edt(~M)*k
    zs = np.arange(-72, 73, 4.)
    f = np.where(out[..., None] > 0, np.hypot(out[..., None], np.maximum(np.abs(zs)-2, 0)), np.abs(zs)-H[..., None]); v, q, _, _ = measure.marching_cubes(ndi.gaussian_filter(f, (.5, .5, .4)), 0.); V = np.c_[(v[:, 1]-3)*k+BOX[0], (v[:, 0]-3)*k+BOX[1], v[:, 2]*4.-72]
    return V, q


def extra():
    """九本の尾。絵は一枚を共に使う"""
    import bpy
    from scipy.spatial import cKDTree
    V, F = tails(); me = bpy.data.meshes.new('t'); me.from_pydata(V.tolist(), [], F.tolist()); ob = bpy.data.objects.new('t', me); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = 2150/len(F); bpy.ops.object.modifier_apply(modifier='d'); me = ob.data; me.calc_loop_triangles(); V = A([v.co for v in me.vertices]); F = A([t.vertices for t in me.loop_triangles]); bpy.data.objects.remove(ob)
    C = dog.curve([(*p, 0, 1) for p in TA], 12)[:, :2]; u = cKDTree(C).query(V[:, :2])[1]/(len(C)-1); x0, y0, x1, y1 = BOX; T = np.c_[(V[:, 0]-x0)/(x1-x0), 1-(V[:, 1]-y0)/(y1-y0)]; o = []; a, b, c = st((u-.02)/.18), st((u-.26)/.24), st((u-.52)/.26)
    for i in range(9): r, d, n, w = frame(i); k = SZ[i]*.76; P = r+(V[:, :1]-70)*k*d-(V[:, 1:2]-560)*k*n+V[:, 2:]*k*w; f = F if np.dot(np.cross(d, -n), w) > 0 else F[:, ::-1]; o.append((f'Tail{i}', P, f, T, {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}))
    v = o[0][1]; q = o[0][2]; vol = np.einsum('ij,ij->i', v[q[:, 0]], np.cross(v[q[:, 1]], v[q[:, 2]])).sum()
    return [(a, b, (c if vol > 0 else c[:, ::-1]), d, e) for a, b, c, d, e in o]


def tail_paint(out):
    """尾の絵 → art/tex/tailfox_*。輪郭の墨の線の外を、内側の色で埋める"""
    import cv2
    m, a = tail_mesh(); im = art('kitsune_parts')[BOX[1]:BOX[3], BOX[0]:BOX[2]].astype(np.float32); e = ndi.binary_erosion(m, iterations=2); i = ndi.distance_transform_edt(~e, return_distances=False, return_indices=True); im = im[tuple(i)]; im = cv2.resize(im, (1024, 512), interpolation=cv2.INTER_LANCZOS4); im = np.clip(im+.5*(im-cv2.GaussianBlur(im, (0, 0), 1.6)), 0, 255)
    g = cv2.GaussianBlur(im.mean(2), (0, 0), 1.); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0)/255, cv2.Sobel(g, cv2.CV_32F, 0, 1)/255; n = np.dstack([-gx*.35, gy*.35, np.ones_like(g)]); n /= np.linalg.norm(n, axis=2, keepdims=True); cv2.imwrite(out+'color.jpg', im, [1, 95]); cv2.imwrite(out+'normal.png', ((n*.5+.5)*255).astype(np.uint8)[..., ::-1]); cv2.imwrite(out+'rough.jpg', np.full((512, 1024), 235, np.uint8))


def paint(nm, pos, nor):
    """三面図の絵を貼る。横を向いた面は横の絵、前を向いた顔と胸は前の絵。首飾りの下は、周りの毛で埋める。BGR"""
    import cv2
    Z = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); x, y, z = pos.T; f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(3); sm = lambda a, b, v: st((v-a)/(b-a)); im = art('kitsune_sheet').astype(np.float32); G = 4
    I = ink(art('kitsune_sheet')); side = (poly(TRUNK) | poly(HEAD) | poly(FLEG) | poly(HLEG)) & I; fr = poly(FRONT) & I; low = lambda m: m[1::Q3, 1::Q3]
    gold = ((im[..., 2]-im[..., 0]) > 30) | (im.max(2) < 92); Yp, Xp = np.mgrid[0:768, 0:1024]; nk = gold & ((Xp > 355) & (Yp > 338) & (Xp < 455) & (Yp < 475) & ~((Xp < 372) & (Yp < 362)) | (Xp > 118) & (Xp < 222) & (Yp > 370) & (Yp < 476)); nk = ndi.binary_dilation(nk, iterations=3)
    for q in ([(392, 416), (404, 416), (410, 440), (410, 456), (398, 456), (393, 432)], [(358, 412), (372, 412), (372, 450), (358, 450)], [(366, 420), (392, 420), (390, 470), (366, 474)], [(139, 418), (156, 418), (156, 458), (139, 458)], [(182, 418), (200, 418), (200, 458), (182, 458)], [(156, 424), (182, 424), (180, 474), (158, 474)]): nk |= low(poly(q))
    im = cv2.inpaint(im.astype(np.uint8), nk.astype(np.uint8), 5, cv2.INPAINT_TELEA).astype(np.float32)
    def view(m, e=2):
        m = ndi.binary_erosion(low(m), iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); q = im[tuple(i)]; q = cv2.resize(q, None, fx=G, fy=G, interpolation=cv2.INTER_CUBIC); return np.clip(q+.55*(q-cv2.GaussianBlur(q, (0, 0), 3.2)), 0, 255)
    smp = lambda q, u, v: np.stack([ndi.map_coordinates(q[..., c], [(v+.5)*G-.5, (u+.5)*G-.5], order=1, mode='nearest') for c in range(3)], 1); px, py = y/K+CX, GY-z/K; Sd = smp(view(side), px, py); Fr = smp(view(fr), FX-x/K, py)
    body, jaw = nm == 'Body', nm == 'Jaw'; ear = sm(300, 293, py)*body; k1 = sm(.42, .80, -nor[:, 1])*sm(404, 392, px)*sm(466, 450, py); eye = np.exp(-(((np.abs(x)/K-15.5)/9)**4))*np.exp(-(((py-330)/11)**4)); k1 = k1*(1-eye*(px > 335)); k1 = np.maximum(k1, ear*np.clip(-nor[:, 1]*2.2-.1, 0, 1))[:, None]; col = Sd*(1-k1)+Fr*k1
    # 毛筋：絵の荒さを隠す、細い流れ
    vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; head = sm(410, 385, px)*sm(362, 346, py); neck = (1-head)*sm(455, 415, px)*sm(480, 440, py); leg = sm(470, 505, py); fl = np.zeros_like(pos)+[0, .92, -.38]; away = pos-A(U3(318, 345)); away /= np.linalg.norm(away, axis=1)[:, None]+1e-6
    fl = mix(fl, A([[0, .38, -.92]]), neck); fl = mix(fl, A([[0, .1, -.99]]), leg); fl = mix(fl, away, head); fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6; fl = fl+.24*np.sin(pos @ A([.031, .043, .021])*1.7)[:, None]*np.cross(nor, fl)
    lic = lambda p, L, m=11: sum(ndi.map_coordinates(vol, ((pos+fl*t)/p).T % 127, order=1, mode='wrap') for t in np.linspace(-L/2, L/2, m))/m**.5; a, b = [q/q.std() for q in (lic(2.0, 34), lic(5., 64))]; ao = np.zeros(len(pos))
    for t, w in ((7, .30), (18, .35), (44, .35)): ao += w*np.clip(ndi.map_coordinates(f, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    q = 1-.55*head; dk = np.clip((-b-1.15)/.8, 0, 1)*.22*q; col = col*((1+.040*a*q+.035*b*q)*(1-dk)*(.80+.24*np.clip(ao*1.25, 0, 1)))[:, None]*1.05
    # 口の中：切り口は、暗い赤茶
    lip = ip(px, *LIP); mo = (body & (nor[:, 2] < -.35) & (np.abs(py-lip) < 8) | jaw & (nor[:, 2] > .35) & (py > lip-3) & (py < lip+7))*(px < 366)*(px > 312); col = mix(col, A([[84, 66, 118.]])*(1+.05*a)[:, None], mo*.92)
    k = nm == 'Rope'; col[k] = (A([[84, 124, 158.]])*((1+.10*a+.08*b)*(.70+.30*np.clip(ao, 0, 1)))[:, None])[k]; k = nm == 'Straw'; col[k] = (A([[92, 136, 168.]])*(1+.16*a+.12*b)[:, None])[k]; k = nm == 'Paper'; col[k] = A([206, 224, 232.]); k = nm == 'Bells'; q = np.ones(len(pos))
    for *c_, r_ in Z['bell']: d = np.linalg.norm(pos-c_, axis=1); m = d < r_*1.3; q = np.where(m & (np.abs(z-c_[2]) < r_*.06), 1.3, q); q = np.where(m & ((np.abs(x-c_[0]) < r_*.09) & (z < c_[2]-r_*.25) | (np.hypot(x-c_[0], z-c_[2]+r_*.36) < r_*.17)) & (y < c_[1]), .16, q)
    col[k] = (A([[58, 122, 158.]])*(q*(.86+.40*nor[:, 2]))[:, None]*(1+.05*b)[:, None])[k]; k = (nm == 'Teeth') | (nm == 'TeethLow'); col[k] = A([200, 222, 234.]); return col


FPATH = [U3(442, 442, 22), U3(442, 480, 20), U3(440, 510, 20), U3(440, 545, 20), U3(432, 582, 21)]; HPATH = [U3(552, 430, 24), U3(548, 478, 27), U3(568, 506, 28), U3(587, 528, 30), U3(582, 582, 36)]


def skel(B, LIMB, SOFT):
    dog.skel(B, LIMB, SOFT); del B['Tail2']
    J = dict(Hips=U3(556, 414), Spine=U3(506, 408), Chest=U3(446, 408), Neck=U3(412, 382), Head=U3(390, 344), Tail1=(0, 226, 496), **{k+s: (g*q[0], q[1], q[2]) for s, g in LR for k, q in dict(FUpper=U3(438, 440, 22), FLower=U3(448, 482, 20), FPaw=U3(440, 560, 20), HUpper=U3(548, 434, 25), HLower=U3(540, 484, 28), HMeta=U3(588, 527, 30), HPaw=U3(585, 572, 35)).items()})
    for k, q in J.items(): B[k] = (B[k][0], tuple(q))
    B['Jaw'] = ('Head', HINGE); B['FangU'] = ('Head', U3(330, 354)); B['FangD'] = ('Jaw', U3(332, 358)); C = dog.curve([(*p, 0, 1) for p in TA], 12)[:, :2]
    for i in range(9):
        r, d, n, w = frame(i); k = SZ[i]*.76
        for j, u in enumerate((.10, .36, .62)): c = C[int(u*(len(C)-1))]; B[f'Q{i}{"abc"[j]}'] = ('Tail1' if j == 0 else f'Q{i}{"abc"[j-1]}', tuple(r+(c[0]-70)*k*d-(c[1]-560)*k*n))


def weights(part, V, B, chain):
    one = np.ones(len(V)); x, y, z = V.T
    if part == 'Teeth': return {'FangU': one}
    if part == 'TeethLow': return {'FangD': one}
    if part == 'Jaw': return {'Jaw': one}
    if part in ('Rope', 'Bells', 'Paper', 'Straw'): h = .35+.25*st((z-470)/160); return {'Neck': h, 'Chest': 1-h}
    dog.FPATH, dog.HPATH = FPATH, HPATH; W = dog.weights('Body', V, {**B, 'Tail2': B['Tail1']}, chain); t = W.pop('Tail2')+W.pop('Tail1'); W['Hips'] = W.get('Hips', 0)+t; W['Neck'] = W.get('Neck', 0)+W.pop('Head')
    m = poly(HEAD); d = (ndi.distance_transform_edt(~m)-ndi.distance_transform_edt(m))/Q3; px, py = y/K+CX, GY-z/K; q = st((9-ndi.map_coordinates(d, [(py+.5)*Q3, (px+.5)*Q3], order=1, mode='nearest'))/20); q = np.where((px < 372) & (py < 362) | (py < 318) & (px < 408), 1, q)*(py < 385); W = {k: v*(1-q) for k, v in W.items()}; W['Head'] = q; return W


'''
MO=MO.replace("    shut = SHUT\n","    shut = 0.; lay = lambda o: {'FangU': (70*(1-o), 0, 0), 'FangD': (-70*(1-o), 0, 0)}\n")
MO=MO.replace("'Tail1': (0, 0, 3*sin(p)), **fan","**lay(0), 'Tail1': (0, 0, 3*sin(p)), **fan").replace("'Tail1': (-6+5*sin(p, -.2), 0, 0), **fan","**lay(0), 'Tail1': (-6+5*sin(p, -.2), 0, 0), **fan").replace("-shut*(1-op)+16*op","33*op").replace("'Tail1': (-10*fly, 0, 0), **fan","**lay(st(op/.45)), 'Tail1': (-10*fly, 0, 0), **fan")
MO=MO.replace("'Jaw': (-shut*.8, 0, 0)","'Jaw': (0, 0, 0)").replace("'Jaw': (-shut*.45, 0, 0)","'Jaw': (6, 0, 0)")
open('tools/fox.py','w').write(new+MO)
p='tools/ch2_rig.py'; t=open(p).read(); t=t.replace("EXTRA = dict(karasu='wing'","EXTRA = dict(kitsune='tailfox', karasu='wing'",1)
t=t.replace("    from ch2_shape import CH2\n    o = []\n    if 'wing'","    from ch2_shape import CH2\n    o = []\n    if n == 'kitsune': import fox; return fox.extra()\n    if 'wing'",1); open(p,'w').write(t)
