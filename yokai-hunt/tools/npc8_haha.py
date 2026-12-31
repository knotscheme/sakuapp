"""陽子の母（haha）。昭和四十年、白い割烹着の下に紺鼠の着物。女将・澪の頭と体の組み方を写し、割烹着・結び紐・帯・下駄だけを新しく作る。単位は npc8_shape.py と同じ"""
import numpy as np
from sculpt import *
A = np.array; N8 = lambda: __import__('npc8_shape'); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))
ID = 'haha'
P = dict(CX=512.5, SY=172, BX=349.5, H=1.58/1040, tris=17600, rough=.88, face=(877, 1030, -72, 60, 52), eye=(24, 948), nose=(919, -76, 7), mouth=901, eyew=16)
EAR = (49, 9, 936); HAND = ((102, 14, 800), (176, 8, 668), (236, -6, 540)); LEG = ((44, 0, 500), (44, -2, 285), (42, 10, 60), (5, -88, -58), (0, 40, -58), 130)
ARM = ([(550, 200, 12), (560, 204, 30), (574, 206, 42), (600, 193, 52), (630, 173, 56), (660, 158, 51), (690, 144, 46), (720, 134, 41), (750, 123, 36), (780, 110, 34), (808, 95, 32)], [(226, -3, 572), (238, -7, 538)], (251, -13, 508),
       [(4, 16), (4, 28), (5, 35), (9, 41), (14, 43), (17, 43), (18, 44), (19, 45), (20, 46), (20, 44), (20, 34)], 6, None, .1, .94)
KAO = dict(z=((870, 896, 921, 951, 1016), (877, 899.5, 920, 948, 1026)), w=(8, 15.5, 23, 31, 36.5, 40, 43, 45.5, 47.5, 48, 45.5, 37, 14), dy=0, ear=(49, 9, 936))
HL = ((-80, -64, -59, -54, -47, -38, -26, -14, 0, 16, 22, 27, 33, 90), (1006, 1005, 998, 985, 969, 957, 950, 948, 952, 953, 940, 918, 900, 896))
HANA = ((913, 916, 918.5, 922, 927, 933, 939, 945, 953, 964), (-69.5, -73, -75.6, -76.2, -74.4, -70.8, -67.8, -65.9, -65.7, -65))
PX = -13.      # 髪の分け目
EDGE = lambda z: np.interp(z, (280, 300, 380, 450, 520, 570, 596, 612, 630, 660, 830), (88, 86, 75, 65, 54, 47, 30, 6, 28, 47, 47))      # 後ろの開きの、半幅
NECK = lambda z: np.interp(z, (784, 790, 850, 870), (46, 48, 60, 62))      # 前の四角い襟ぐり
KAP = [(0, -11, 276, 131, 103), (0, -11, 300, 130, 102), (0, -11, 390, 126, 99), (0, -10, 480, 119, 94), (0, -9, 560, 107, 91), (0, -8, 604, 101, 88), (0, -7, 660, 99, 88), (0, -4, 720, 102, 91), (0, 0, 755, 101, 88), (0, 8, 792, 95, 77), (0, 17, 824, 77, 58), (0, 26, 848, 62, 43), (0, 34, 866, 48, 32)]
grid = lambda s: np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)


def hair(s, hae):
    """片寄せに分けて、襟足で低い団子に"""
    from scipy.interpolate import CubicSpline
    o = s.f.copy(); s.f[:] = 30.
    s.loft([(0, 37, 903, 20, 13), (0, 34, 910, 36, 24), (0, 27, 922, 50, 35), (0, 12, 936, 59, 50), (0, 2, 950, 63.5, 62), (0, -4, 966, 63, 68), (0, -7, 984, 61, 69), (0, -9, 1002, 56, 63), (0, -9, 1014, 48, 53), (0, -8, 1024, 38, 41), (0, -7, 1031, 27, 28), (0, -6, 1036, 13, 14)], 4, p=2.15, fold=.7, nf=34, seed=3)
    X, Y, Z = grid(s); d = hae(ID, X, Y, Z); s.f = s.f+7*np.clip((16-d)/16, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1)+2.6*np.exp(-((X-PX)/2.2)**2)*np.clip((10-Y)/20, 0, 1); s.f = np.minimum(o, np.maximum(s.f, -d)).astype(np.float32)
    s.ell((0, 53, 927), (37, 24, 29), 4, mir=False)
    for a, r, w in ((.2, 30, 7), (2.3, 23, 7), (4.4, 15, 7)): s.path([(r*1.12*np.cos(t), 62+(30-r)*.42, 927+r*.86*np.sin(t)) for t in np.linspace(a, a+3.6, 16)], tuple(np.interp(np.linspace(0, 1, 16), (0, .25, .75, 1), (3, w, w, 3))), 3)      # 巻いた団子
    w_ = lambda P_, R_: (lambda u, v: s.path(np.stack([CubicSpline(u, A(P_, float)[:, i])(v) for i in range(3)], 1).tolist(), tuple(np.interp(v, u, R_)), 1.2))(np.arange(len(P_)), np.linspace(0, len(P_)-1, 16))
    for g in (1, -1): w_([(g*44, -34, 968), (g*51, -25, 946), (g*54.5, -17, 926), (g*54, -14, 909), (g*49, -15, 893)], (2.6, 2.1, 1.7, 1.5, .8))      # 後れ毛


def body(s, shell):
    L = s.loft
    L([(0, -5, 90, 104, 84), (0, -5, 112, 108, 86), (0, -5, 300, 108, 84), (0, -5, 430, 106, 84), (0, -5, 540, 99, 82), (0, -6, 610, 88, 78)], 4, p=2.5, fold=3, nf=6, seed=3)
    L([(0, -6, 600, 87, 78), (0, -5, 690, 90, 81), (0, -1, 740, 92, 81), (0, 7, 790, 88, 68), (0, 16, 828, 69, 50), (0, 27, 853, 43, 33), (0, 37, 868, 33, 21)], 5, p=2.45, fold=3, nf=7, seed=5)


def tabi(cx):
    s = Field((-90, -108, 14), (90, 76, 122), 1.5); s.cap((cx, 14, 118), (cx, 14, 48), 24, 23, 6); s.path([(cx, 26, 47), (cx+1, -14, 45), (cx+3, -52, 41), (cx+2, -82, 38)], (21, 23, 20, 12), 9, mir=True); X, Y, Z = grid(s); s.f = np.maximum(s.f, 27.5-Z).astype(np.float32); return s


def geta(cx):
    """低い塗りなしの下駄。前後に歯が二枚"""
    V, F = [], []
    def kaku(P_, z0, z1, e=1.6):
        P_ = A(P_, float); c = P_.mean(0); n_ = len(P_); q = c+(P_-c)*(1-e/np.abs(P_-c).max(0)); b = sum(map(len, V)); V.append(np.concatenate([np.c_[R, np.full(n_, z)] for R, z in ((q, z0), (P_, z0+e), (P_, z1-e), (q, z1))])); f = []
        for k in range(3):
            for i in range(n_): j = (i+1) % n_; f += [(b+k*n_+i, b+k*n_+j, b+(k+1)*n_+j), (b+k*n_+i, b+(k+1)*n_+j, b+(k+1)*n_+i)]
        for i in range(1, n_-1): f += [(b, b+i+1, b+i), (b+3*n_, b+3*n_+i, b+3*n_+i+1)]
        F.append(f)
    for g in (1, -1):
        rr = lambda w, y0, y1, c: [(g*cx+x, y) for x, y in ((w-c, y0), (w, y0+c), (w, y1-c), (w-c, y1), (-w+c, y1), (-w, y1-c), (-w, y0+c), (-w+c, y0))]
        kaku(rr(32, -93, 53, 10), 13, 28); kaku(rr(30, -50, -14, 2), 0, 14); kaku(rr(30, 14, 46, 2), 0, 14)
    return np.concatenate(V), A(sum(F, []))


def dogu(d):
    e8 = N8(); tape = e8.obi_tape; o = []
    s = Field((-146, -132, 262), (146, 116, 882), 1.8); X, Y, Z = grid(s)      # 割烹着。後ろは開いて、紐で結ぶ
    s.loft(KAP, 3, p=2.45, fold=3.2, nf=9, seed=8)
    s.loft([(0, -11, 274, 124, 96), (0, -11, 300, 124, 96)], 1, p=2.45, sub=True) if 0 else None
    cut = np.maximum(np.minimum(Y-6, EDGE(Z)-np.abs(X)), np.minimum(-Y-4, np.minimum(NECK(Z)-np.abs(X), Z-787)*1.)); cut = np.maximum(cut, np.minimum(62-np.abs(X), Z-838)); hem = 281+4*np.sin(X*.03)-14*np.exp(-(X/90)**2)*(Y < 0)+14*np.clip(np.abs(X)/130, 0, 1)**4; s.f = mx(s.f, cut, hem-Z).astype(np.float32)
    s._put(lambda x, y, z: np.maximum((((np.abs(x)/122)**2.45+(np.abs(y+11)/94)**2.45)**(1/2.45)-1)*94, z-300), (-126, -108, 262), (126, 86, 304), 2, True)      # 裾の口
    K = e8.Kawa([s]); q = lambda P_, e=.4: [(x, K.y(x, z)-e, z) for x, z in P_]
    s.path(q([(-116, 552), (-77, 552), (-76, 468), (-80, 460), (-118, 462)]), 1.7, 1.5, mir=False); s.path(q([(-116, 546), (-77, 546)]), 1.4, 1, mir=False)      # 右の物入れ
    o.append(('Mae', s, .20))
    B = d['Body']; s = Field((-104, -100, 548), (104, 116, 676), 1.8); s.loft([(0, -6, 566, 93.5, 83), (0, -6, 658, 92.5, 83.5)], 2.5, p=2.5, fold=1.2, nf=9, seed=2)      # 帯と、低い結び
    s._put(lambda x, y, z: np.sqrt(np.maximum(np.abs(x)-33, 0)**2+np.maximum(np.abs(y-78)-5, 0)**2+np.maximum(np.abs(z-641)-13, 0)**2)-5, (-46, 56, 614), (46, 98, 668), 3); s._put(lambda x, y, z: np.sqrt(np.maximum(np.abs(x)-24, 0)**2+np.maximum(np.abs(y-76)-4, 0)**2+np.maximum(np.abs(z-590)-20, 0)**2)-4, (-36, 58, 560), (36, 94, 622), 3)
    for g in (1, -1): s.path([(g*4, 86, 640), (g*18, 87, 646), (g*33, 84, 651)], (3, 5, 3), 2)
    o.append(('Obi', s, .06))
    M = e8.Kawa([dict((a, b) for a, b, _ in o)['Mae'], s, B]); s = Field((-122, 20, 484), (122, 124, 850), 1.4); y = lambda x, z, e=3.: M.y(x, z, True)+e
    for g in (1, -1):
        tape(s, [(g*x, y(g*x, z), z) for x, z in ((104, 632), (92, 628), (74, 622), (50, 616), (28, 613), (0, 612))], [(0, 0, 1)]*6, 8, 2.)      # 腰の紐
        tape(s, [(g*3, 101, 612), (g*16, 105, 606), (g*31, 105, 588), (g*39, 101, 566), (g*30, 99, 566), (g*14, 100, 590), (g*3, 101, 608)], [(g*.5, 0, .6)]*7, 6, 1.8); tape(s, [(g*3, 100, 608), (g*11, 101, 580), (g*18, 100, 545), (g*24, 99, 503)], [(1, 0, g*.2)]*4, 6.5, 1.8)
        tape(s, [(g*x, y(g*x, z), z) for x, z in ((56, 828), (40, 827), (20, 827), (0, 827))], [(0, 0, 1)]*4, 5, 1.8)      # 襟元の紐
        yb = y(0, 815)+3; tape(s, [(g*2, yb+1, 827), (g*13, yb+5, 819), (g*28, yb+4, 803), (g*23, yb+2, 798), (g*9, yb+3, 812), (g*2, yb+1, 824)], [(g*.6, 0, .6)]*6, 4, 1.6); tape(s, [(g*2, yb, 824), (g*8, yb, 806), (g*12, yb-1, 784), (g*15, yb-2, 762)], [(1, 0, g*.2)]*4, 4, 1.6)
    s.ell((0, 101, 611), (8, 7, 9), 2, mir=False); s.ell((0, yb+1, 826), (6, 5, 6), 2, mir=False); o.append(('Ribon', s, .09))
    for k, g in (('L', 1), ('R', -1)):      # 袖口のゴム
        a = d['Arm'+k]; t = np.linspace(0, 6.283, 22); c, u = A([g*219, -2, 562]), A([g*.52, -.08, -.85]); u = u/np.linalg.norm(u); v = np.cross(u, [0, 1., 0]); v /= np.linalg.norm(v); w = np.cross(u, v); a.path([tuple(c+v*21*np.cos(q)+w*24*np.sin(q)) for q in t], 4.6, 5, mir=False); a.path([tuple(c+u*9+v*21*np.cos(q)+w*23*np.sin(q)) for q in t], 3.4, 3, mir=False)
    q = tabi(42); o.append(('Ashi', q, .06)); s = Field((-82, -98, 22), (82, 40, 82), 1.2)      # 黒い鼻緒
    for a in (1, -1): s.path(e8.snug(q, [(43, -66, 58), (43+a*12, -48, 60), (43+a*22, -22, 50), (43+a*25, 2, 32)], 1.6), 3.8, 1, mir=True)
    s.path([(43, -66, 58), (43, -72, 44), (43, -72, 28)], 3.4, 1, mir=True); o += [('Hanao', s, .03), ('Geta', geta(42), None)]
    return o


ZERO = ('Eri', 'Juban', 'Ashi', 'Geta', 'Hanao', 'Obi', 'Ribon')
def mx(*L): return __import__('functools').reduce(np.maximum, L)


def view(v, nm, pos, nor, x, y, w):
    X, Y, Z = pos.T; ax = np.abs(X); arm = np.char.startswith(nm, 'Arm'); sd = v in ('left', 'right'); w = np.where(np.isin(nm, ZERO), 0, w); mae = nm == 'Mae'
    if sd: w = np.where(mae & (Z > 400) & (Y > -58) | mae & (Z > 760) | (nm == 'Body') & (Z > 262) | arm & (ax < 116) & (Z > 690), 0, w)
    elif v == 'front': w = np.where((nm == 'Body') & (Z > 262) | mae & (Y > -4), 0, w)
    else: w = np.where(arm & (ax < 128) & (Z < 700) | mae & (Y < 4) | mae & (np.abs(Z-612) < 60) & (ax < 100), 0, w)
    return x, y, np.where((nm == 'Hair') & (v in ('front', 'back')) & (np.abs(nor[:, 1]) < .45), w*.02, w)


def paint(nm, pos, nor, col, S, g, c, fr, nz):
    from npc5_shape import hair_paint
    X, Y, Z = pos.T; ax = np.abs(X); body = nm == 'Body'; arm = np.char.startswith(nm, 'Arm'); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; W_ = A([214, 224, 229.]); pic = S['back'].astype(np.float32)
    bk = np.stack([ndi.map_coordinates(pic[..., i], [g-Z, c['BX']-X], order=1, mode='nearest') for i in range(3)], 1)
    fold = lambda k: (.955+.035*np.sin(X[k]*.055+Y[k]*.045+1.3*np.sin(Z[k]*.012))+.02*np.sin(X[k]*.13+Z[k]*.03)+.035*nz[k]+.05*np.clip(nor[k, 2], -1, 1))[:, None]
    k = nm == 'Hair'; hc, _ = hair_paint(pos[k], (0, 52, 927.)); q = np.clip(lu[k], 28, 84); part = np.exp(-((X[k]-PX)/1.2)**2)*np.clip((Z[k]-1004)/6, 0, 1)*np.clip((6-Y[k])/12, 0, 1); hc = A([7, 8, 9.])+hc*A([.90, .92, .93])*(.80+.42*(q/52-.6)).clip(.7, 1.3)[:, None]; col[k] = hc*(1-.5*part[:, None])+A([92, 118, 148])*.5*part[:, None]
    b = np.flatnonzero(k & (((X/40)**2+((Z-927)/32)**2) < 1) & (Y > 44)); r = np.hypot(X[b], (Z[b]-927)*1.25); t = np.arctan2(Z[b]-927, X[b]); col[b] = A([42, 45, 47])*(.62+.42*np.sin(r*.55+t*1.6)**2+.28*np.sin(r*1.7+t*5)**2+.22*np.exp(-((Z[b]-942)/7)**2)+.08*nz[b])[:, None]
    cl = np.median(col[body & (Z > 120) & (Z < 250)], 0); k = body & (Z > 258); col[k] = cl*(.95+.05*np.sin(X[k]*.06+np.sin(Z[k]*.02))+.08*nz[k])[:, None]
    f = (body*st((nor[:, 1]-.35)/.3)*st((Y-20)/20)*np.maximum(st((292-Z)/10), np.maximum((ax < 40)*st((Z-672)/12)*st((750-Z)/12), (ax < EDGE(Z)-12)*st((Z-296)/10)*st((492-Z)/12))))[:, None]; col = col*(1-f)+bk*f      # 後ろの開きは、絵のとおり
    col[body & (Z < 262) & (lu > 128)] = cl; k = body & (Z < 97); col[k] = cl*.72
    mae = nm == 'Mae'; k = np.flatnonzero(mae & ((lu < 150) | (sk > 34))); col[k] = W_*fold(k)
    f = (mae*np.maximum(st((Z-392)/20)*st((Y+66)/14)*st((np.abs(nor[:, 0])-.25)/.3), np.maximum(st((Z-770)/18)*st((Y+46)/12), (np.abs(Z-612) < 62)*(Y > 0))))[:, None]; k = np.ones(len(X), bool); col = col*(1-f)+W_*fold(k)*f
    k = np.flatnonzero(mae & (np.abs(Z-291) < 1.2) & (Y < 40)); col[k] *= .9
    k = np.flatnonzero(arm & ((lu < 128) | (sk > 36))); col[k] = W_*.80*fold(k); f = (arm*st((Z-770)/18)*st((nor[:, 2]-.22)/.25))[:, None]; col = col*(1-f)+W_*fold(np.ones(len(X), bool))*f
    k = np.flatnonzero(nm == 'Ribon'); col[k] = W_*(.88+.08*nz[k]+.09*np.clip(nor[k, 1], -1, 1))[:, None]
    k = np.flatnonzero(nm == 'Obi'); col[k] = A([58, 76, 98])*(.80+.12*np.sin(Z[k]*.5+2*np.sin(X[k]*.09))+.10*nz[k]+.18*np.clip(nor[k, 1], 0, 1)+.10*np.sin(X[k]*.21+Z[k]*.13)*np.sin(X[k]*.17-Z[k]*.15))[:, None]
    k = np.flatnonzero(nm == 'Ashi'); cut = np.abs(ax[k]-42-6-np.clip(-Y[k]-40, 0, 99)*.05) < 1.2; col[k] = A([212, 218, 221])*(.84+.13*np.clip(nor[k, 2], -.4, 1)+.05*nz[k])[:, None]*np.where(cut & (Y[k] < -62), .66, 1)[:, None]
    k = np.flatnonzero(nm == 'Hanao'); col[k] = A([40, 44, 50])*(.85+.3*nz[k]*.5+.15*np.clip(nor[k, 2], -1, 1))[:, None]
    k = np.flatnonzero(nm == 'Geta'); gr = .5+.5*np.sin((X[k]*.55+1.6*np.sin(Y[k]*.045+X[k]*.1))); col[k] = A([92, 128, 158])*(.84+.10*gr+.06*nz[k]+.10*np.clip(nor[k, 2], -1, 1)-.18*(Z[k] < 13))[:, None]
    k = np.flatnonzero(nm == 'Eri'); col[k] = cl*(1.02+.07*nz[k]+.05*np.sin(X[k]*.1+Z[k]*.08))[:, None]; k = np.flatnonzero(nm == 'Juban'); col[k] = A([196, 208, 214])*(.93+.07*nz[k])[:, None]
    return col
