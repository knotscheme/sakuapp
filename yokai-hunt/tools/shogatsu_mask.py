"""初春の獅子：右肩の獅子頭。設定画の小物の絵（shogatsu_parts.jpg）の正面と横から寸法を取って作る。
座標は絵の1画素：X=絵の右, Y=奥（鼻先が負）, Z=上（顎の下が0）。place() で肩へ載せる"""
import numpy as np
from sculpt import Field, clean, ndi
from kyubi_shape import A, nz, ss, spline, tube, lathe, grid, out
OUT = []      # (名, V, F, UV, 材, 面の数 or None)
def add(n, V, F, UV, mat, dec=None, mir=False):
    OUT.append((n, A(V, float), A(F, int), A(UV, float), mat, dec))
    if mir: OUT.append((n, A(V, float)*[-1, 1, 1], A(F, int)[:, ::-1], A(UV, float), mat, dec))
def rope_(P, r, n, mat, m=6, mir=False, lobes=0, twist=0., name='tube'): V, F, U, L = tube(spline(P, n)[0], r if np.isscalar(r) else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(r)), r), m, lobes, twist); add(name, V, F, U, mat, None, mir)


def head():
    f = Field((-118, -100, -6), (118, 92, 282), 1.7); ps = lambda P, r, k: [f.cap(a, b, ra, rb, k) for a, b, ra, rb in zip(P[:-1], P[1:], r[:-1], r[1:])]
    f.ell((0, 22, 186), (92, 62, 72), 8, mir=False); f.ell((0, 0, 214), (62, 48, 40), 14, mir=False)      # 頭の丸みと額
    f.ell((76, 44, 126), (24, 32, 70), 12); f.ell((84, 34, 92), (11, 26, 40), 10); f.ell((66, -8, 140), (30, 26, 22), 12); f.ell((84, 18, 128), (17, 24, 26), 10)      # 頬
    f.ell((42, -16, 164), (23, 14, 15), 5, sub=True)      # 目のくぼみ
    f.cap((20, -36, 178), (0, -46, 164), 13, 11, 8); f.ell((0, -62, 146), (20, 19, 18), 5, mir=False); f.ell((27, -48, 137), (15, 15, 13), 5); f.ell((25, -64, 128), (7, 7, 4.5), 3, sub=True)      # 鼻
    ps([(0, -56, 114), (22, -54, 113), (42, -45, 118), (60, -28, 125), (78, -4, 127), (90, 20, 120)], [14, 14, 13, 12, 11, 10], 7)      # 上の唇
    ps([(90, 20, 122), (95, 38, 104), (92, 42, 78), (80, 30, 56), (64, 6, 40), (50, -24, 32), (30, -50, 32), (0, -56, 30)], [9, 9, 10, 11, 12, 11, 9, 9], 6)      # 口の端から下の唇
    ps([(74, 26, 40), (56, -2, 20), (38, -40, 15), (0, -54, 17)], [13, 15, 15, 14], 8); ps([(56, -6, 13), (32, -46, 10), (0, -56, 13)], [10, 11, 10], 5)      # 顎
    f.ell((0, -8, 78), (62, 60, 40), 5, mir=False, sub=True)      # 開いた口
    g = np.meshgrid(*[f.lo[i]+f.h*np.arange(f.n[i]) for i in range(3)], indexing='ij', sparse=True); x, y, z = np.abs(g[0]), g[1], g[2]; fr = np.clip((14-y)/20, 0, 1)
    for z0, dz, w, k in ((230, 5, 60, 2.6), (219, 9, 54, 3.0), (206, 13, 40, 3.0)): c = z0-dz*np.cos(x/w*3.0); f.f += k*np.exp(-((z-c)/2.4)**2)*(x < w)*np.clip((w-x)/10, 0, 1)*fr      # 額のしわ
    f.f += 2.6*np.exp(-((z-(120+.35*(x-40)+6*np.sin((x-30)*.09)))/2.2)**2)*np.clip((x-34)/8, 0, 1)*np.clip((82-x)/8, 0, 1)*fr
    f.f = np.maximum(f.f, g[1]-78); f.f = ndi.gaussian_filter(f.f, .7); v, t = clean(*f.mesh(.4), 300); add('men', v, t, np.zeros((len(v), 2)), 'aka', 3400)
    at = lambda p: ndi.map_coordinates(f.f, ((A(p, float)-f.lo)/f.h).T, order=1, mode='nearest')
    def face_y(X, Z, o=0.):
        """正面から見て最初に当たる面の奥行き"""
        yy = np.arange(-98, 80, .8); d = at(np.c_[np.full(len(yy), X), yy, np.full(len(yy), Z)]); i = np.flatnonzero(d < 0); return (yy[i[0]] if len(i) else 60)-o
    return at, face_y


def curl(c, nrm, r, turn=1.7, sg=1, up=(0, 0, 1.), mir=True, a0=0.):
    """渦巻きの飾り：丸い盛り上がりの上に、巻いた畝"""
    n = nz(A(nrm, float)); x = nz(np.cross(A(up, float), n)); y = np.cross(n, x); fr = np.stack([x, y, n]); q = [(r, -5), (r*1.02, 0), (r*.86, 3.2), (r*.45, 5.0), (.1, 5.4)]
    V, F, U = lathe(q, 12); add('uzu', V @ fr+A(c), F, U, 'kin', None, mir)
    t = np.linspace(0, 1, 17); a = a0+sg*t*turn*2*np.pi; rr = r*(.93-.80*t); P = np.stack([rr*np.cos(a), rr*np.sin(a), 2.2+4.4*np.sqrt(t)], 1) @ fr+A(c); V, F, U, _ = tube(P, r*np.interp(t, [0, .2, 1], [.10, .16, .15]), 5); add('uzu_t', V, F, U, 'kin', None, mir)


def tooth(c, d, w, h, k=.7, mat='ha', mir=True):
    """d: 先の向き。k: 先の細り（0=牙）"""
    c, up = A(c, float), nz(A(d, float)); q = [(w, -3), (w*1.04, h*.25), (w*(.6+.36*k), h*.68), (w*max(k*.8, .16), h*.94), (.1, h)]; V, F, U = lathe(q, 7, (0, 0, 0)); x = nz(np.cross([0, 1., 0], up)); y = np.cross(up, x); add('ha', V*[1, .75, 1] @ np.stack([x, y, up])+c, F, U, mat, None, mir)


def ear():
    f = Field((52, 24, 196), (146, 104, 270), 1.6); P = [(66, 46, 232), (84, 50, 238), (104, 58, 234), (122, 74, 238), (139, 92, 250)]; R = [17, 20, 17, 11, 2.5]
    for a, b, ra, rb in zip(P[:-1], P[1:], R[:-1], R[1:]): f.cap(a, b, ra, rb, 5, .55, mir=False)
    f.ell((104, 38, 226), (30, 14, 12), 6, R=None, mir=False, sub=True); v, t = clean(*f.mesh(.4), 100); add('mimi', v, t, np.zeros((len(v), 2)), 'mimi', 420, True)


def build():
    OUT.clear(); at, fy = head(); ear()
    for X, Z, r, sg in ((28, 187, 13.5, -1), (47, 201, 13., -1), (67, 209, 13.5, -1)): curl((X, fy(X, Z)-1, Z), (.35+X*.006, -1, .15), r, 1.6, sg, a0=2.4)
    rope_([(15, fy(15, 180)-1, 178), (36, fy(36, 186)-2, 183), (57, fy(57, 193)-1, 195), (82, fy(80, 205)-1, 214)], [5, 7, 7, 2], 9, 'kin', 6, True, name='mayu')
    for X, Y, Z, r in ((97, 56, 171, 21), (101, 56, 131, 18.5), (96, 52, 98, 17), (83, 42, 64, 14)): curl((X-3, Y, Z), (1, -.42, 0), r, 1.8, 1, a0=1.2)
    V, F, U = lathe([(.1, -12), (9, -9), (15, -3), (17, 2), (15, 8), (9, 13), (.1, 15)], 14, (0, 0, 0)); R_ = np.stack([nz(A([1., .25, -.12])), nz(A([.12, 0, 1.])), nz(A([.3, -1., 0]))]); add('me', V @ np.stack([R_[0]*1.18, -R_[1]*.80, R_[2]*.8])+[43, -4, 164], F, U, 'me', None, True)
    V, F, U = lathe([(6.4, -1), (6.2, 1.2), (.1, 2.0)], 12, (0, 0, 0)); add('hitomi', V @ np.stack([A([1., 0, 0]), A([0, 0, -1.]), A([.12, -1., 0])])+[39.5, -16.6, 162], F, U, 'kuro', None, True)
    for X in (0,): rope_([(0, 30, 246), (0, 32, 268), (0, 40, 292), (0, 54, 318)], [16, 14.5, 9, .8], 9, 'kin', 10, name='tsuno'); V, F, U = lathe([(17, -5), (21, -2), (22, 3), (18, 7), (15, 8)], 14, (0, 31, 250), (0, .05, 1), .05, 7); add('tsuno_w', V, F, U, 'kin')
    rope_([(84, 58, 236), (62, 50, 254), (34, 44, 266), (0, 42, 270), (-34, 44, 266), (-62, 50, 254), (-84, 58, 236)], 7.5, 21, 'nawa', 9, name='hachi', lobes=3, twist=.14)
    lip = lambda X: 113+7*np.clip((X-30)/26, 0, 1)+8*np.exp(-((X-56)/12)**2)+3*np.sin(X*.16); xs = [0, 10, 22, 34, 44, 54, 64, 76, 88]; rope_([(X, fy(X, lip(X))-.4, lip(X)) for X in xs], [2.2, 2.4, 2.4, 2.4, 1.2], 14, 'kin', 5, True, name='kuchi')      # 唇の金の縁
    for X, w in ((9, 8.2), (25, 7.2)): tooth((X, -47+X*.18, 104), (0, -.05, -1), w, 17, .85); tooth((X, -47+X*.18, 35), (0, -.05, 1), w, 15, .85)
    tooth((43, -36, 110), (.02, -.12, -1), 9, 40, 0); tooth((39, -38, 34), (.04, -.1, 1), 9.5, 36, 0)
    for X, Y, Z in ((58, -16, 115), (69, 0, 118), (79, 16, 116)): tooth((X, Y, Z), (-.1, 0, -1), 5.5, 17, .1)
    for X, Y, Z in ((53, -12, 40), (64, 6, 48), (74, 22, 58), (81, 32, 72)): tooth((X, Y, Z), (-.25, -.1, 1), 5.8, 16, .15)
    V, F, U = lathe([(70, 0), (66, 14), (48, 26), (20, 32), (.1, 33)], 18, (0, 0, 0)); W_ = V*[1.08, .80, .34] @ np.stack([A([1., 0, 0]), A([0, 0, 1.]), A([0, 1., 0])])+[0, -5, 78]; add('kuchi_in', np.r_[W_, W_+[0, .8, 0]], np.r_[F, F[:, ::-1]+len(V)], np.r_[U, U], 'kuchi')
    V, F, U = lathe([(38, -6), (40, 0), (34, 6), (16, 9), (.1, 9)], 14, (0, -8, 44)); add('shita', V*[1, 1.05, 1], F, U, 'shita')
    # 横の紐：結び目、輪、垂れる房
    k = (92, 74, 154); rope_([(97, 62, 171), (99, 72, 162), k], 2.8, 5, 'himo', 5, True); V, F, U = lathe([(.1, 6), (5, 4.5), (6, 0), (5, -4.5), (.1, -6)], 8, k); add('himo_k', V, F, U, 'himo', None, True)
    rope_([k, (106, 78, 138), (116, 78, 112), (112, 78, 94), (102, 78, 100), (96, 78, 126), k], 2.6, 15, 'himo', 5, True); rope_([k, (93, 78, 130), (90, 78, 80), (90, 78, 56)], 2.6, 9, 'himo', 5, True); V, F, U = lathe([(.1, 5), (4.5, 4), (3.6, 0), (6, -8), (8, -26), (.1, -23)], 10, (90, 78, 54), None, .08, 5); add('fusa', V, F, U, 'fusa', None, True)
    for i, (n, V, F, U, m, d) in enumerate(OUT):      # 閉じた部品は、面を外向きにそろえる
        if n not in ('men', 'mimi', 'kuchi_in'): c = V.mean(0); a, b, e = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; OUT[i] = (n, V, F if (np.cross(b-a, e-a)*((a+b+e)/3-c)).sum() > 0 else F[:, ::-1], U, m, d)
    return OUT


S_ = .50
def place(V, sg=1):
    """右肩へ。顔は外（本人の右）を向き、少しだけ前を見る"""
    V = A(V, float)*[1, 1.45, 1]*S_; f = nz(A([-np.cos(np.radians(34)), -np.sin(np.radians(34)), 0])); l = np.cross([0, 0, 1.], -f)      # f: 顔の向き
    return V[:, :1]*l*1+V[:, 1:2]*-f+V[:, 2:]*A([0, 0, 1.])+A([-157, -14, 607.])
