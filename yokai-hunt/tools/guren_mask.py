"""紅蓮：両肩の鬼面。設定画の小物の絵（guren_parts.jpg 左上）の正面と斜めの二枚から寸法を取って彫る。
座標は絵の1画素：X=絵の右, y=奥（鼻先が負）, Z=上（Z = 266-絵の縦, X = 絵の横-137）。斜めの絵は 横 = 270.6 - |X|*.41 - y*.91 で重なる。
色も同じ二枚から写す（paint）。place() で肩へ載せる"""
import numpy as np, cv2
from sculpt import Field, clean, ndi, RAW
from kyubi_shape import A, nz, ss, spline, tube, lathe, grid
OUT = []       # (名, V, F, UV, 材, 面の数 or None)
def add(n, V, F, UV, mat, dec=None, mir=False):
    OUT.append((n, A(V, float), A(F, int), A(UV, float), mat, dec))
    if mir: OUT.append((n, A(V, float)*[-1, 1, 1], A(F, int)[:, ::-1], A(UV, float), mat, dec))
def chain(f, P, r, k, n=0, **o):
    P = spline(P, n)[0] if n else A(P, float); r = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(r)), r); [f.cap(a, b, ra, rb, k, **o) for a, b, ra, rb in zip(P[:-1], P[1:], r[:-1], r[1:])]
def surf(f, X, Z, o=0.):
    yy = np.arange(-104, 20, .6); d = ndi.map_coordinates(f.f, ((np.c_[np.full(len(yy), X), yy, np.full(len(yy), Z)]-f.lo)/f.h).T, order=1, mode='nearest'); i = np.flatnonzero(d < 0); return (yy[i[0]] if len(i) else 10)-o
LIP = [(0, -80, 53), (12, -78, 55), (23, -70, 60), (34, -58, 67), (42, -44, 68), (47, -34, 62), (46, -30, 50), (40, -36, 40), (32, -50, 31), (22, -64, 24), (10, -76, 23), (0, -80, 23)]      # 口のまわりを一周する唇


def head():
    f = Field((-74, -104, -10), (74, 14, 204), 1.1)
    f.ell((0, -30, 132), (64, 48, 62), 8, mir=False); f.ell((0, -20, 82), (53, 32, 50), 12, mir=False)      # 鉢と、口の奥のかたまり
    f.ell((0, -44, 152), (43, 38, 36), 14, mir=False)      # 額
    f.ell((56, -18, 118), (12, 18, 20), 8)      # こめかみ
    f.ell((32, -66, 105), (17.5, 20, 11), 4, R=None, sub=True)      # 目の穴
    chain(f, [(6, -80, 113), (20, -80, 111.5), (34, -71, 119), (47, -56, 128), (57, -38, 134)], [6, 7, 7, 6.5, 4], 3, 14); chain(f, [(24, -78, 121), (38, -66, 130), (52, -46, 138)], [3, 5, 2], 4, 10); chain(f, [(30, 0, 139), (42, 0, 146), (55, 0, 150)], [1, 1, 1], 2) if 0 else None      # 眉：中央が低く、外へ跳ね上がる
    f.cap((0, -72, 118), (0, -86, 90), 5.5, 6.5, 4, mir=False); f.ell((0, -87, 80), (9.5, 11, 10), 4, mir=False); f.ell((13.5, -73, 76), (8.5, 10, 7.5), 3); chain(f, [(10, -74, 100), (13, -70, 90), (21, -66, 84)], [.6, 1.8, .6], 2, 8, sub=True); f.ell((9, -80, 69.5), (5.5, 7, 3.6), 2, sub=True)      # 鼻
    chain(f, [(17, -72, 93), (30, -66, 91), (43, -54, 96), (54, -34, 104)], [4.5, 7, 9, 9], 5, 12)      # 目の下の頬骨。外へ張り出す
    chain(f, [(20, -72, 82), (34, -62, 80), (48, -46, 84), (57, -26, 94)], [3, 6, 8, 8], 5, 12); chain(f, [(17, -78, 86), (25, -72, 72), (38, -58, 73), (50, -42, 76)], [1.5, 2.4, 2.2, .8], 2, 12, sub=True)      # ほうれい線の溝
    chain(f, [(0, -76, 62), (16, -73, 63), (30, -60, 71), (44, -42, 72)], [10, 9.5, 8, 7], 6, 12)      # 上唇のふくらみ
    chain(f, [(51, -14, 80), (51, -16, 58), (42, -26, 38), (29, -44, 20), (14, -60, 9)], [7, 7, 7, 7.5, 8], 5, 14); f.ell((0, -66, 11), (17, 17, 11), 6, mir=False)      # えらから顎
    f.ell((0, -84, 4), (12, 10, 5), 4, mir=False, sub=True)      # 顎先のへこみ
    f.ell((0, -52, 41), (37, 50, 15), 5, mir=False, sub=True); f.ell((32, -46, 54), (11, 26, 11), 5, sub=True)      # 開いた口
    chain(f, LIP, [3.4, 3.4, 3.6, 3.6, 3.6, 4, 4, 4.4, 4.6, 4.6, 4.6, 4.6], 2.0, 36)      # 唇の縁
    P = spline(LIP, 40)[0]; Q = P+nz((P-A([0, -50, 44]))*[1, .3, 1])*6.8; chain(f, Q[12:36], [.4, 1.5, 1.5, .5], 1.4, sub=True)
    chain(f, [(0, surf(f, 0, z), z) for z in (118, 124, 131)], [1.2, 1.2, .4], 2, mir=False, sub=True)
    for P in ([(0, 0, 129), (9, 0, 133), (17, 0, 143), (22, 0, 147), (28, 0, 146)],): q = spline(P, 14)[0]; q[:, 1] = [surf(f, x, z) for x, _, z in q]; chain(f, q+[0, .6, -1.6], [1, 1.5, 1.5, .5], 1.6, sub=True)      # 額の甲の縁
    for d in (0,):      # 眉根の渦
        c = A([17.5, surf(f, 17.5, 124)-1.5, 124.]); n = nz(A([.18, -1, .25])); x = nz(np.cross([0, 0, 1.], n)); y = np.cross(n, x); R = np.stack([x, y, n], 1); f.ell(c, (13.5, 13.5, 7), 2.4, R=R); t = np.linspace(0, 1, 30); a = -1.3+t*1.55*2*np.pi; q = 13.5*(.86-.70*t); h = 7*np.sqrt(np.clip(1-(q/13.5)**2, .02, 1)); P = c+(q*np.cos(a))[:, None]*x*-1+(q*np.sin(a))[:, None]*y+(h+.5)[:, None]*n; chain(f, P, [.5, 1.6, 1.5, .8], 1.3, sub=True)
    f.f = np.maximum(f.f, (f.lo[1]+f.h*np.arange(f.n[1]))[None, :, None]+2)      # 裏は平らに切る
    v, t = clean(*f.mesh(.5), 300); add('men', v, t, np.zeros((len(v), 2)), 'men', 5200); return f


def tooth(X, y, z0, z1, w, k=0., lean=(0, 0), th=.8, mat='ha'):
    s = np.linspace(0, 1, 7)**(1-.45*k); r = w*(np.clip(1-s**9, 0, 1)**.4*k+(1-k)*(1-s**1.35)**.85)*(1+.10*np.sin(s*np.pi)); r[-1] = .15; c = np.stack([X+lean[0]*s**1.6, y+lean[1]*s**1.4, z0+(z1-z0)*s], 1); a = np.linspace(0, 2*np.pi, 8); e = lambda v: np.sign(v)*np.abs(v)**(1-.38*k); P = c[None]+np.stack([e(np.cos(a))[:, None]*r, th*e(np.sin(a))[:, None]*r, 0*a[:, None]*r], -1); V, F, U = grid(P); add('ha', V, F, U, mat, None, X != 0)
def ear():
    f = Field((48, -30, 62), (96, 22, 156), 1.0); chain(f, [(63, -8, 80), (70, -2, 92), (74, 2, 110), (78, 4, 128), (79.5, 6, 144)], [8, 11, 11, 7, 1.2], 4, 12, mir=False, sq=1.); chain(f, [(62, -10, 110), (68, -4, 118), (76, 3, 134)], [9, 8, 4], 5, 8, mir=False); f.ell((66, -8, 76), (7, 6, 8), 4, mir=False); chain(f, [(68, -16, 88), (73, -11, 106), (77.5, -5, 126)], [6, 7.5, 2.5], 2.5, 9, mir=False, sub=True); v, t = clean(*f.mesh(.4), 100); add('mimi', v, t, np.zeros((len(v), 2)), 'mimi', 520, True)
def horn(P, r, n=17, m=12):
    C, L = spline(P, n); t = np.linspace(0, 1, n); q = np.interp(t, np.linspace(0, 1, len(r)), r)*(1+.035*np.sin(t*34)*(t < .75)); V, F, U, L = tube(C, q, m); return V, F, U


def build():
    OUT.clear(); f = head(); ear(); V, F, U = horn([(41, -40, 152), (50, -52, 163), (64, -62, 178), (70.5, -68, 200), (62.5, -73, 227)], [16.5, 15.5, 12.4, 8, .5]); add('tsuno', V, F, U, 'mtsuno', None, True)
    V, F, U = lathe([(17, -4), (20.5, -1), (20.5, 2.5), (17, 5)], 18, (45, -46, 157), nz(A([.55, -.62, .60]))); add('tsuno_w', V, F, U, 'men2', None, True)
    for X, y in ((5.6, -74), (16, -68)): tooth(X, y, 58, 46, 5.4, 1, th=.7)
    for X, y in ((5.2, -72), (15, -65)): tooth(X, y, 26, 34, 4.8, 1, th=.7)
    tooth(24, -60, 62, 40, 5.4, 0, (1, 0)); tooth(24, -56, 24, 47, 6, 0, (0, 2)); tooth(34, -50, 71, 42, 8.2, 0, (19, 6)); tooth(35, -36, 62, 50, 5, .3); tooth(32, -42, 32, 41, 4, .3)
    V, F, U = lathe([(.01, -1), (.6, -.95), (.9, -.4), (1, 0), (.9, .4), (.6, .95), (.01, 1)], 16, (0, 0, 0)); add('me', V*[16, 7, 8.2]+[31, -54, 104], F, U, 'me', None, True)      # 穴の奥で光る目
    V, F, U = grid(np.stack([np.stack([np.linspace(-30, 30, 5), np.full(5, -14.), np.full(5, z)], 1) for z in np.linspace(32, 80, 4)])); F = F if np.cross(V[F[0, 1]]-V[F[0, 0]], V[F[0, 2]]-V[F[0, 0]])[1] < 0 else F[:, ::-1]; add('oku', V, F, U, 'kuchi')
    for i, (n, V, F, U, m, d) in enumerate(OUT):
        if n == 'oku': continue
        c = V.mean(0); a, b, e = V[F[:, 0]]-c, V[F[:, 1]]-c, V[F[:, 2]]-c; OUT[i] = (n, V, F if (np.cross(b, e)*a).sum() > 0 else F[:, ::-1], U, m, d)
    return OUT


# ---------------------------------------------------------------- 色：設定画の二枚から写す
UP = 4; _src = {}
def source(v):
    """面と耳と角の絵。背景と、面にかぶる角・牙は、まわりの鉄の色で埋める"""
    if v in _src: return _src[v]
    im = cv2.imread(f'{RAW}/guren_parts.jpg'); im = im[0:290, 40:226] if v == 'f' else im[0:290, 226:380]; f = im.astype(int); b, g, r = f[..., 0], f[..., 1], f[..., 2]; bg = (f.min(2) > 178) & (f.max(2)-f.min(2) < 20); bg = ndi.binary_dilation(ndi.binary_opening(bg, iterations=1), iterations=3); yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]; x0 = xx+(40 if v == 'f' else 226)
    ivory = (r-b > 22) & (r > 120) & (g > 100) & (r-g < 45); iv = ndi.binary_dilation(ndi.binary_opening(ivory, iterations=1), iterations=3); H = np.zeros(im.shape[:2], np.uint8)
    for q in ([[(66, 35), (62, 80), (80, 118), (100, 123), (106, 100), (90, 86), (78, 40)], [(206, 35), (212, 80), (196, 118), (176, 123), (166, 100), (184, 86), (196, 40)]] if v == 'f' else [[(300, 35), (302, 78), (282, 98), (282, 122), (308, 124), (322, 90), (322, 60), (314, 35)], [(360, 45), (356, 72), (336, 90), (348, 122), (374, 78), (372, 50)]]): cv2.fillPoly(H, [A(q, np.int32)-[40 if v == 'f' else 226, 0]], 1)
    bad = bg | iv | (H > 0); q = im[tuple(ndi.distance_transform_edt(~~bad, return_distances=False, return_indices=True))]; q = cv2.bilateralFilter(q, 5, 16, 3); q = cv2.resize(q, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC).astype(np.float32); _src[v] = np.clip(q+.8*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255); return _src[v]
def paint(q, n, kind):
    """q: 面の座標, n: 向き → 色(BGR), 光"""
    t = lambda im, u, v: np.stack([ndi.map_coordinates(im[..., i], [(v+.5)*UP-.5, (u+.5)*UP-.5], order=1, mode='nearest') for i in range(3)], 1); X = np.abs(q[:, 0]); nx = n[:, 0]*np.sign(q[:, 0]+1e-9); fr, sd = source('f'), source('s')
    a = t(fr, 97+q[:, 0], 266-q[:, 2]); b = t(sd, 44.6-X*.41-q[:, 1]*.91, 266-q[:, 2]); vf, vs = -n[:, 1], nx*.91-n[:, 1]*.41; w = ss(X, 40, 56)*ss(q[:, 1], -48, -22)
    if kind == 'mimi': w = ss(vs-vf, 0, .25)
    c = a*(1-w)[:, None]+b*w[:, None]; hot = np.clip((c[:, 2]-c[:, 0]-45)/70, 0, 1)*(c[:, 2] > 90)
    if kind == 'men':
        i = np.clip((1-((X/38)**2+((q[:, 2]-42)/18)**2))*3, 0, 1)*ss(q[:, 1], -60, -40); c = c*(1-.85*i)[:, None]; e = ((X-31)/19)**2+((q[:, 2]-105)/12)**2; k = (e < 1)*ss(q[:, 1], -74, -62); c = c*(1-k)[:, None]+A([10, 14, 22.])*k[:, None]; hot = hot*(1-i)*(1-k)
    if kind == 'men':      # 角の根元：絵では角に隠れている所を、鉄の色で埋める
        e = np.linalg.norm((q-A([0, -44, 156]))*[1, 1, 1]-np.stack([44*np.sign(q[:, 0]), 0*X, 0*X], 1), axis=1); k = (1-ss(e, 21, 31))[:, None]; c = c*(1-k)+A([62, 60, 62.])*(.8+.35*np.clip(n[:, 2], 0, 1))[:, None]*k; hot = hot*(1-k[:, 0])
    c = np.minimum(c*1.16+3, 255); d = ss(np.maximum(vf, vs), -.05, .35); c = c*(.35+.65*d)[:, None]; c = c*(1+.55*hot)[:, None]+A([0, 14, 40.])*hot[:, None]; return np.clip(c, 0, 255), hot


S_ = .64; O_ = A([133., 2, 640.])
def frame(sg=1):
    """面の X, 奥, 上 が体のどちらを向くか。外を向き、下へ行くほど腕に沿って外へ"""
    up = nz(A([-.25*sg, 0, 1.])); f = A([sg, -.16, .25]); f = nz(f-up*(f @ up)); x = np.cross(up, f); return np.stack([x, -f, up])
def place(V, sg=1): return A(V, float)*S_ @ frame(sg)+O_*[sg, 1, 1]
def unplace(W, sg=1): return (A(W, float)-O_*[sg, 1, 1]) @ frame(sg).T/S_
