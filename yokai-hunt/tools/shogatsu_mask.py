"""初春の獅子：右肩の獅子頭。設定画の小物の絵（shogatsu_parts.jpg）の正面と斜め横の二枚から寸法を取って彫る。
座標は絵の1画素：X=絵の右, Y=奥（鼻先が負）, Z=上（Z = 366-絵の縦）。斜めの絵は 横 = C + X cosθ + Y sinθ で重なる。
色も同じ二枚から写す（paint）。place() で肩へ載せる"""
import os, numpy as np, cv2
from scipy.spatial import cKDTree
from sculpt import Field, clean, ndi, normals, RAW
from kyubi_shape import A, nz, ss, spline, tube, lathe, grid, out
LIP = []
GR = []       # 金の渦の溝の線
OUT = []      # (名, V, F, UV, 材, 面の数 or None)
CT, ST, CU = .68, .733, 477.
def add(n, V, F, UV, mat, dec=None, mir=False):
    OUT.append((n, A(V, float), A(F, int), A(UV, float), mat, dec))
    if mir: OUT.append((n, A(V, float)*[-1, 1, 1], A(F, int)[:, ::-1], A(UV, float), mat, dec))
def rope_(P, r, n, mat, m=6, mir=False, lobes=0, twist=0., name='tube'): V, F, U, L = tube(spline(P, n)[0], r if np.isscalar(r) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(r)), r), m, lobes, twist); add(name, V, F, U, mat, None, mir)
def chain(f, P, r, k, n=0, **o):
    P = spline(P, n)[0] if n else A(P, float); r = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(r)), r); [f.cap(a, b, ra, rb, k, **o) for a, b, ra, rb in zip(P[:-1], P[1:], r[:-1], r[1:])]


GOLD_LIP = [(0, -90, 108), (10, -87, 106.5), (24, -78, 106), (39, -70, 113), (49, -66, 122), (57, -61, 125), (65, -48, 120), (73, -33, 113)]
RIM = [(0, -84, 100), (22, -77, 99), (42, -62, 106), (58, -46, 112), (72, -20, 112), (82, 12, 121), (87, 26, 110), (86, 28, 93), (78, 18, 75), (68, -4, 58), (59, -30, 42), (51, -47, 28), (38, -60, 22.5), (20, -70, 27.5), (0, -76, 29.5)]      # 口のまわりを一周する唇


def head():
    f = Field((-116, -106, -8), (116, 80, 270), 1.3)
    f.ell((0, 36, 180), (87, 70, 78), 8, mir=False); f.ell((0, 36, 99), (78, 44, 52), 12, mir=False)      # 頭と、口の奥のかたまり
    f.ell((0, -8, 212), (52, 26, 30), 16, mir=False)      # 額
    f.cap((12, -34, 194), (9, -46, 172), 12, 9, 7); f.cap((0, -48, 172), (0, -66, 154), 15, 14, 7, mir=False)      # 眉間から鼻筋
    f.ell((47, -14, 163), (25, 24, 18), 6, sub=True)      # 目のくぼみ
    chain(f, [(33, -37, 148), (46, -32, 144), (60, -18, 148), (70, -2, 158)], [4, 5.5, 5.5, 5], 5)      # 下のまぶた
    chain(f, [(20, -40, 176), (38, -32, 187), (56, -17, 191), (70, 0, 191)], [8, 8, 8, 8], 5)      # 上のまぶたと眉の土台
    chain(f, [(34, -56, 134), (50, -46, 136), (66, -24, 142), (78, 6, 143), (84, 26, 130), (85, 36, 106), (80, 36, 84)], [11, 13, 15, 15.5, 13, 9.5, 8], 8, 14)      # 頬から口の端へ回る大きなふくらみ
    chain(f, [(0, -76, 116), (22, -68, 115), (42, -61, 118), (56, -52, 124), (70, -26, 121), (82, 10, 127)], [13, 13, 12.5, 11.5, 10, 8], 6, 12)      # 上唇のふくらみ
    f.ell((0, -76, 141), (22, 20, 19.5), 3, mir=False); f.ell((29, -66, 134), (14.5, 16, 14), 3); f.ell((26, -80, 125.5), (7.5, 9, 4.6), 2.5, R=None, sub=True)      # 鼻
    chain(f, RIM[8:], [8, 9, 10, 10, 9, 8, 8], 7, 12)
    chain(f, [(0, -72, 17), (18, -66, 14), (33, -56, 11), (43, -40, 15), (49, -16, 28), (54, 8, 47), (66, 28, 60)], [12.5, 13, 13.5, 13, 11.5, 11, 10], 7, 14)      # 顎
    f.ell((0, -46, 73), (74, 53, 36), 6, mir=False, sub=True); f.ell((50, -30, 90), (30, 42, 22), 8, sub=True); f.ell((0, -80, 68), (34, 30, 27), 6, mir=False, sub=True)      # 開いた口
    chain(f, RIM, [5.2, 5.4, 5.6, 5.2, 5, 5, 5, 5.2, 5.4, 5.8, 6, 6, 6, 6, 6], 2.2, 40)      # 唇の縁の太い筋
    P = spline(RIM, 44)[0]*[1, 1, 1]; Q = P+nz(P-A([0, 40, 72]))*[7.5, 7.5, 7.5]; chain(f, Q[4:26], [.6, 1.7, 1.7, .6], 1.6, sub=True)      # その外の溝
    for q, r in (([(-26, 0, 232), (-14, 0, 223), (0, 0, 219.5), (14, 0, 223), (26, 0, 232)], 2.2), ([(-37, 0, 221), (-24, 0, 210), (-10, 0, 203.5), (10, 0, 203.5), (24, 0, 210), (37, 0, 221)], 2.6)): R_ = spline(q, 18)[0]; R_[:, 1] = [surf(f, x, z) for x, _, z in R_]; chain(f, R_+[0, -1., 0], [r*.5, r, r, r, r*.5], 2.5, mir=False, sub=True); R_ = R_+[0, 1.5, -7]; chain(f, R_, [2, 4, 4.4, 4, 2], 6, mir=False)      # 額のしわ：溝と、その下の盛り上がり
    chain(f, [(0, surf(f, 0, z)-.6, z) for z in (196, 186, 176)], [1, 2.2, 1.2], 2, mir=False, sub=True); chain(f, [(x, surf(f, x, z)-.4, z) for x, z in ((56, 130), (62, 137), (72, 143))], [.8, 1.8, .8], 2, sub=True); chain(f, [(x, surf(f, x, z)-.4, z) for x, z in ((12, 163), (20, 156), (27, 150))], [1, 2, 1], 2, sub=True)
    f.f = np.maximum(f.f, (f.lo[1]+f.h*np.arange(f.n[1]))[None, :, None]-70); v, t = clean(*f.mesh(.55), 300); add('men', v, t, np.zeros((len(v), 2)), 'aka', 7600); return f


def surf(f, X, Z, o=0.):
    """正面から見て最初に当たる面の奥行き"""
    yy = np.arange(-104, 78, .6); d = ndi.map_coordinates(f.f, ((np.c_[np.full(len(yy), X), yy, np.full(len(yy), Z)]-f.lo)/f.h).T, order=1, mode='nearest'); i = np.flatnonzero(d < 0); return (yy[i[0]] if len(i) else 60)-o


def curl(f, c, n, r, turn=1.6, sg=1, a0=0., th=.42):
    """渦巻き：ふくらんだ円盤に、渦の溝を彫る。右半分だけ作って後で写す"""
    n = nz(A(n, float)); x = nz(np.cross([0, 0, 1.], n)); y = np.cross(n, x); c = A(c, float); f.ell(c, (r, r, r*th), 1.6, R=np.stack([x, y, n], 1), mir=False); f.ell(c+n*r*th*.62, (r*.42, r*.42, r*.30), 4, R=np.stack([x, y, n], 1), mir=False)
    t = np.linspace(0, 1, 34); a = a0+sg*t*turn*2*np.pi; q = r*(.90-.74*t); h = r*th*np.sqrt(np.clip(1-(q/r)**2, .02, 1))+r*.10*(t > .55)*(t-.55)/.45; P = c+(q*np.cos(a))[:, None]*x+(q*np.sin(a))[:, None]*y+(h+.7)[:, None]*n; return P, r*np.interp(t, [0, .12, .85, 1], [.05, .105, .095, .05])


def gold(face):
    """金の眉と、頬の渦"""
    f = Field((8, -66, 40), (124, 78, 232), 1.05); G = []; s = lambda X, Z, o=0.: surf(face, X, Z, o)
    B = [(28.5, 186, 15.6, 2.2), (47, 199, 14.6, 2.2), (66, 207, 14.8, 2.2)]
    for i, (X, Z, r, a0) in enumerate(B): G.append(curl(f, (X, [-44, -34, -17][i], Z), ([.12, .30, .55][i], -1, .12), r, 1.45, 1 if 0 else -1, a0, .55))
    for P, r in (([(24, -44, 180), (37, -41, 181), (47, -34, 189), (55, -26, 197)], [7, 8.5, 9, 8]), ([(44, -34, 191), (56, -26, 192), (68, -12, 197), (77, 2, 207)], [7, 8, 9.5, 9]), ([(72, -8, 198), (78, -1, 206), (80, 2, 214), (80, 5, 223)], [10, 10, 6.5, .8])): chain(f, P, r, 3.5, 9, mir=False)      # 渦から外へ流れる眉の胴
    for P in ([(30, -53, 172), (42, -48, 178), (52, -40, 187)], [(27, -52, 169), (40, -45, 171), (50, -38, 178)], [(54, -36, 184), (66, -23, 190), (77, -8, 200)], [(50, -34, 181), (64, -22, 183), (78, -4, 192)], [(76, -8, 206), (81, 0, 216), (80, 9, 227)]): G.append((spline(P, 9)[0], np.interp(np.linspace(0, 1, 9), [0, .3, 1], [.5, 1.3, .4])))
    for X, Y, Z, r in ((101, 47, 171, 20.5), (106, 55, 131, 19), (101, 47, 97, 17.5), (86, 33, 66, 13.5)): G.append(curl(f, (X, Y, Z), (.74, -.67, .02), r, 1.75, -1, 1.0, .46))
    chain(f, [(104, 58, 150), (108, 60, 114), (98, 50, 80)], [11, 11, 9], 5, mir=False); chain(f, [(88, 36, 56), (76, 20, 53), (66, 2, 56)], [8, 6, 1.5], 4, 7, mir=False); G.append((spline([(90, 28, 53), (78, 12, 53), (69, -2, 57)], 8)[0], np.full(8, 1.1)))
    for P, r in G: [f.cap(a, b, ra*.8, rb*.8, 1.6, mir=False, sub=True) for a, b, ra, rb in zip(P[:-1], P[1:], r[:-1], r[1:])]
    GR.clear(); GR.extend(G); v, t = clean(*f.mesh(.35), 200); add('kin', v, t, np.zeros((len(v), 2)), 'kin', 3400, True)


def tooth(X, y, z0, z1, w, k=0., lean=(0, 0), th=.8):
    """z0: 根もと, z1: 先。k: 0=牙, 1=平たい歯"""
    s = np.linspace(0, 1, 7)**(1-.45*k); r = w*(np.clip(1-s**9, 0, 1)**.4*k+(1-k)*(1-s**1.35)**.85)*(1+.10*np.sin(s*np.pi)); r[-1] = .15; c = np.stack([X+lean[0]*s**1.6, y+lean[1]*s**1.4, z0+(z1-z0)*s], 1); a = np.linspace(0, 2*np.pi, 11); e = lambda v: np.sign(v)*np.abs(v)**(1-.38*k); P = c[None]+np.stack([e(np.cos(a))[:, None]*r, th*e(np.sin(a))[:, None]*r, 0*a[:, None]*r], -1); V, F, U = grid(P); add('ha', V, F, U, 'ha', None, X != 0)


def ear():
    f = Field((50, 6, 188), (146, 96, 268), 1.25); chain(f, [(68, 30, 236), (90, 40, 238), (110, 56, 237), (126, 72, 243), (138, 82, 252)], [16, 19.5, 14, 8, 1.8], 5, 10, mir=False); chain(f, [(76, 34, 212), (94, 44, 206), (110, 56, 212), (126, 71, 230), (137.5, 81, 249)], [8, 8.5, 8, 6, 1.8], 7, 10, mir=False)
    chain(f, [(82, 14, 216), (98, 27, 215), (114, 45, 222), (128, 62, 236)], [9, 11, 8.5, 3], 3, 9, mir=False, sub=True); v, t = clean(*f.mesh(.4), 100); add('mimi', v, t, np.zeros((len(v), 2)), 'mimi', 800, True)


def build():
    OUT.clear(); f = head(); gold(f); ear()
    LIP[:] = [spline(GOLD_LIP, 26)[0]]; P = LIP[0].copy(); P[:, 1] = [surf(f, x, z)-.4 for x, y, z in P]; P[:, 1] = ndi.gaussian_filter1d(P[:, 1], 1.); P = np.r_[(P[1:]*[-1, 1, 1])[::-1], P]; rope_([tuple(q) for q in P], [.6, 2.2, 2.9, 2.9, 2.9, 2.2, .6], 51, 'kin2', 6, name='kuchi')      # 唇の金の縁
    for X, y in ((8.6, -72), (25, -64)): tooth(X, y, 104, 86, 8., 1, th=.7)
    for X, y in ((7.4, -66), (21.5, -60)): tooth(X, y, 31, 49, 6.9, 1, th=.7)
    tooth(42, -46, 109, 70, 9., 0, (1.5, 3)); tooth(37.5, -45, 34, 65, 9.4, 0, (.5, 2))
    for X, y, z0, z1, w in ((56, -25, 109, 91, 6.4), (65, -8, 111, 94, 5.8), (73, 8, 114, 100, 5)): tooth(X, y, z0, z1, w, .15)
    for X, y, z0, z1, w in ((49, -28, 44, 65, 6.4), (57, -12, 53, 73, 6.2), (64, 4, 63, 82, 5.6)): tooth(X, y, z0, z1, w, .3)
    V, F, U = lathe([(33, -7), (35, 0), (31, 6), (17, 8.5), (.1, 8)], 20, (0, -22, 45)); V[:, 2] -= 3.2*np.exp(-(V[:, 0]/5.)**2)*(V[:, 2] > 46)-.10*np.clip(V[:, 1]+34, 0, 60)*2.2; add('shita', V, F, U, 'shita')
    V, F, U = lathe([(.01, -1), (.6, -.95), (.8, -.6), (.95, -.3), (1, 0), (.95, .3), (.8, .6), (.5, .87), (.01, 1)], 18, (0, 0, 0)); R_ = np.stack([nz(A([1., .35, .22])), nz(A([-.2, 0, 1.]))]); R_ = np.stack([R_[0], np.cross(R_[0], np.cross(R_[0], nz(A([.42, -1., 0])))), nz(A([.42, -1., 0]))]); R_[1] = nz(np.cross(R_[2], R_[0])); add('me', V @ (R_*A([22.5, 16.5, 17.5])[:, None])+[47, -13, 163], F, U, 'me', None, True)
    q = np.stack([R_[0], R_[1], R_[2]]); e = A([22.5, 16.5, 17.5]); y0 = min(np.arange(-45, 0, .05), key=lambda y: abs((((q @ (A([44.5, y, 163])-A([47, -13, 163])))/e)**2).sum()-1)+(y > -13)*9); w = q @ (A([44.5, y0, 163])-A([47, -13, 163]))/e**2; n = nz(w @ q); V, F, U = lathe([(6.7, -3), (6.6, .5), (4, 1.1), (.01, 1.3)], 16, (0, 0, 0)); x = nz(np.cross([0, 0, 1.], n)); add('hitomi', V @ np.stack([x, np.cross(n, x), n])+[44.5, y0, 163]-n*.2, F, U, 'kuro', None, True)
    rope_([(0, 45, 246), (0, 45, 262), (0, 48, 284), (0, 57, 304), (0, 72, 322)], [18.5, 17.6, 14, 8.4, .9], 14, 'tsuno', 14, name='tsuno'); V, F, U = lathe([(20, -9), (24.5, -7), (26, -2), (24.5, 2), (25, 5), (22, 9), (17, 10)], 24, (0, 43, 251), (0, -.10, 1), .045, 9); V[:, 2] -= 6*np.exp(-(V[:, 0]/11)**2)*(V[:, 1] < 43); add('tsuno_w', V, F, U, 'tsuno')
    rope_([(88, 52, 226), (66, 50, 248), (38, 50, 259), (0, 54, 260), (-38, 50, 259), (-66, 50, 248), (-88, 52, 226)], 11, 31, 'nawa', 12, name='hachi', lobes=3, twist=.12)
    # 横の紐：結び目、輪、垂れる房
    k = (111, 76, 153); rope_([(100, 62, 166), (106, 72, 160), k], 3., 5, 'himo', 6, True)
    for d, s_ in (((0, 0, 0), 1.), ((1.5, -2, 5), .8), ((-1.5, 1, -5), .8)): V, F, U = lathe([(.1, 6*s_), (4.6*s_, 4.5*s_), (6.6*s_, 0), (4.6*s_, -4.5*s_), (.1, -6*s_)], 10, A(k)+d, (.3, .2, 1)); add('himo_k', V, F, U, 'himo', None, True)
    rope_([k, (124, 80, 132), (134, 82, 104), (127, 82, 86), (116, 80, 92), (110, 78, 124), k], 2.9, 21, 'himo', 6, True); rope_([k, (113, 80, 120), (112, 80, 84), (113, 80, 54)], 2.9, 11, 'himo', 6, True); V, F, U = lathe([(.1, 6), (4.6, 5), (4.8, 1), (3.8, -2), (6, -9), (7.4, -26), (.1, -22)], 12, (113, 80, 52), None, .10, 6); add('fusa', V, F, U, 'fusa', None, True)
    for i, (n, V, F, U, m, d) in enumerate(OUT):      # 閉じた部品は、面を外向きにそろえる
        a, b, e = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; OUT[i] = (n, V, F if (np.cross(b, e)*a).sum() > 0 else F[:, ::-1], U, m, d)
    return OUT


# ---------------------------------------------------------------- 色：設定画の二枚から写す
UP = 4; _src = {}
def source(view, kind):
    """その材の画素だけを残し、ほかは近い色で埋めた絵（4倍）"""
    if (view, kind) in _src: return _src[view, kind]
    im = cv2.imread(f'{RAW}/shogatsu_parts.jpg')[0:420, 0:400] if view == 'f' else cv2.imread(f'{RAW}/shogatsu_parts.jpg')[0:420, 384:690]; hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV).astype(int); H, S_, V_ = hsv[..., 0], hsv[..., 1], hsv[..., 2]; line = V_ < 52; b, g, r = im[..., 0].astype(int), im[..., 1].astype(int), im[..., 2].astype(int); bg = (np.abs(r-b) < 22) & (V_ > 95) & (S_ < 42)
    red = (r-g > 24) & (r > g*1.5); gld = (r-b > 34) & (g-b > 16) & ~red; k = ndi.binary_opening(gld, iterations=1); near = lambda m, n: ndi.binary_dilation(m, iterations=n)
    if kind == 'aka': e = near(k, 2) | ndi.binary_opening(bg, iterations=2); d = ndi.distance_transform_edt(~e); ok = (d > 3) & (red & (V_ > 60) | ((d > 7) & near(red, 14) & ~k))
    elif kind == 'kin': ok = (gld | (line & near(k, 2))) & ~near(ndi.binary_opening(bg, iterations=2), 2)
    elif kind == 'ha': ok = gld
    else: ok = ~near(ndi.binary_opening(bg, iterations=2), 3) & ~k
    _src[view, kind+'_d'] = cv2.resize(ndi.distance_transform_edt(~ok).astype(np.float32), None, fx=UP, fy=UP); q = im[tuple(ndi.distance_transform_edt(~ok, return_distances=False, return_indices=True))]; q = cv2.bilateralFilter(q, 5, 18, 3); q = cv2.resize(q, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC).astype(np.float32); q = np.clip(q+.8*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255); _src[view, kind] = q; return q


def paint(q, n, kind, solo=''):
    """q: 頭の座標, n: 同じ座標での向き → 色(BGR)"""
    X = np.abs(q[:, 0]) if kind != 'aka' else q[:, 0]; f = source('f', kind); s = source('s', kind); t = lambda im, u, v: np.stack([ndi.map_coordinates(im[..., i], [(v+.5)*UP-.5, (u+.5)*UP-.5], order=1, mode='nearest') for i in range(3)], 1); X = np.where(X < 0, -X, X); nx = n[:, 0]*np.sign(q[:, 0]+1e-9)
    a = t(f, 196+X, 366-q[:, 2]); b = t(s, CU-384+X*CT+q[:, 1]*ST, 366-q[:, 2]); vf, vs = -n[:, 1], nx*ST-n[:, 1]*CT; w = ss(q[:, 1], -16, 12)*ss(X, 40, 62)
    if solo == 'f': w = w*0
    if kind == 'me':      # 目玉：淡い金。縁だけ沈む
        c = A([112, 176, 200.])*(.80+.32*np.clip(n[:, 2]*.5+vf*.6, 0, 1))[:, None]; e = np.sqrt(((X-47)/24)**2+((q[:, 2]-163)/18)**2); return c*(1-.5*ss(e, .72, 1.05))[:, None]*(.5+.5*ss(np.maximum(vf, vs), -.1, .3))[:, None]
    if kind == 'mimi' or solo == 'n': w = ss(vs-vf, .0, .25)
    if kind == 'kin' and not solo: w = np.where(X > 84, ss(X, 84, 90), ss(q[:, 1], -14, 6)*ss(X, 62, 74))
    if kind == 'aka':      # 絵に写っていない所は、まわりの赤で埋める
        g = lambda v, u: ndi.map_coordinates(_src[v, 'aka_d'], [(366-q[:, 2]+.5)*UP-.5, (u+.5)*UP-.5], order=1, mode='nearest'); base = A([34, 38, 132.])*(.72+.5*np.clip(n[:, 2]*.6+vf*.4, 0, 1))[:, None]; k = lambda d: ss(d, 5, 15)[:, None]; a = a+(base-a)*k(g('f', 196+X)); b = b+(base-b)*k(g('s', CU-384+X*CT+q[:, 1]*ST))
    c = a*(1-w)[:, None]+b*w[:, None]
    if kind == 'aka':
        p = np.c_[np.abs(q[:, 0]), q[:, 1:]]; d = cKDTree(np.concatenate([LIP[0], (LIP[0][1:]+LIP[0][:-1])/2])).query(p)[0]; c = c*(1-.5*np.exp(-((d-3.6)/1.6)**2))[:, None]      # 金の縁の影
        x, y, z = p.T; i = np.clip((1-((x/70)**2+((y+40)/62)**2+((z-72)/37)**2))*4+.2, 0, 1)*ss(y, -52, -22); c = c*(1-.80*i*ss(y, -45, 6))[:, None]      # 口の奥
        e = np.sqrt(((x-47)/22)**2+((z-163)/17)**2); c = c*(1-.55*np.exp(-((e-1.02)/.16)**2)*(y < 14))[:, None]+A([18, 16, 60.])*(.45*(e < .95)*(y < 10))[:, None]      # 目のまわりの影
    dark = ss(np.maximum(vf, vs), .02, .38); return c*(.42+.58*dark)[:, None]


def gild(q, n):
    """金箔の塗り：渦の溝を濃い線で、溝のわきに照り、面の向きで明暗"""
    p = q.copy(); p[:, 0] = np.abs(p[:, 0]); d = np.full(len(p), 99.)
    for P, r in GR:
        r = np.broadcast_to(r, len(P))
        for a, b, ra, rb in zip(P[:-1], P[1:], r[:-1], r[1:]):
            m = np.flatnonzero((np.abs(p-(a+b)/2) < 14).all(1)); e = b-a; t = np.clip((p[m]-a) @ e/(e @ e+1e-9), 0, 1); d[m] = np.minimum(d[m], np.linalg.norm(p[m]-a-t[:, None]*e, axis=1)-(ra+(rb-ra)*t))
    f = np.maximum(-n[:, 1], np.abs(n[:, 0])*.733-n[:, 1]*.68); up = np.clip(n[:, 2]*.6+f*.6, 0, 1); c = A([46, 104, 142.])+(A([112, 180, 212.])-A([46, 104, 142.]))*ss(up, .35, .95)[:, None]
    w = np.sin(p[:, 0]*.9+p[:, 2]*.35+3*np.sin(p[:, 2]*.11))*.04; c = c*(1+w)[:, None]; c = c*(.74+.26*ss(d, 0, 2.6))[:, None]; c = c+(A([150, 214, 240.])-c)*(.32*np.exp(-((d-3.2)/1.3)**2)*ss(up, .2, .6))[:, None]
    k = ss(d, -.1, 1.1)[:, None]; c = c*k+A([18, 40, 58.])*(1-k); return c*(.45+.55*ss(f, -.05, .4))[:, None]


S_ = .50
def frame():
    f = nz(A([-np.cos(np.radians(22)), -np.sin(np.radians(22)), 0])); return np.stack([np.cross([0, 0, 1.], -f), -f, A([0, 0, 1.])])      # 頭の X, Y, Z が体のどちらを向くか
def place(V, sg=1):
    """右肩へ。顔は外（本人の右）を向き、少しだけ前を見る"""
    return A(V, float)*S_ @ frame()+A([-152, -13, 607.])
def unplace(W): return (A(W, float)-A([-152, -13, 607.])) @ frame().T/S_
