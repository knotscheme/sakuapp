"""着せ替え「九尾」の形。設定画の腕を広げた姿勢で、部品ごとに薄い布や紐として作る。
単位は主人公と同じ（1 = 1.70/905 m, x=本人の左, y=奥, z=上）。k=絵の1画素の長さ"""
import numpy as np
from sculpt import Field, clean, pchip, normals
import head_shape as HS
K = .9457; CX, GY, SX, BX = 383, 997, 235, 726       # 正面の中心・地面・横の中心・背中の中心
A = np.array; nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x, float)-a)/(b-a), 0, 1))
F_ = lambda px, py: ((px-CX)*K, (GY-py)*K)            # 正面の絵 → (x, z)
PARTS = []


def put(name, V, F, UV, wh, mat='cloth', tex='body', w=None, mir=False, **o):
    """V: 点, UV: 0〜1, wh: 絵の中で使う大きさ（幅, 高さ）, w: 重みの付け方"""
    PARTS.append(dict(name=name, V=A(V, float), F=A(F, int), UV=A(UV, float), wh=wh, mat=mat, tex=tex, w=w, **o))
    if mir: PARTS.append(dict(name=name+'_R', V=A(V, float)*[-1, 1, 1], F=A(F, int)[:, ::-1], UV=A(UV, float), wh=wh, mat=mat, tex=tex, w=w, right=True, **o))


def grid(P, flip=False, keep=None):
    """P[i, j, 3]: i=横, j=縦"""
    n, m = P.shape[:2]; i, j = np.meshgrid(np.arange(n-1), np.arange(m-1), indexing='ij'); a = (i*m+j).ravel(); q = np.stack([a, a+m, a+m+1, a+1], 1)
    if keep is not None: q = q[keep.ravel()]
    F = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]); F = F[:, ::-1] if flip else F
    U = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'), -1).reshape(-1, 2); return P.reshape(-1, 3), F, U


def out(V, F, c=None):
    """面を外向きにそろえる。c=None なら閉じた形（体積の符号で見る）"""
    a, b, d = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; n = np.cross(b-a, d-a); m = (a+b+d)/3; q = m-(V.mean(0) if c is None else np.c_[np.zeros(len(m)), np.full(len(m), -5.), m[:, 2]]); return F[:, ::-1] if (n*q).sum() < 0 else F


def spline(P, n):
    P = A(P, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1))]; from scipy.interpolate import CubicSpline
    return CubicSpline(d, P)(np.linspace(0, d[-1], n)), d[-1]


def tube(P, r, m=6, lobes=0, twist=0., amp=.22, cap=True, closed=False):
    """道に沿った紐。lobes: 撚り糸の数, twist: 1u あたりの回転"""
    P = A(P, float); n = len(P); T = nz(np.gradient(P, axis=0)); r = np.broadcast_to(r, n); N = np.zeros_like(P); v = A([0, 0, 1.]) if abs(T[0, 2]) < .8 else A([1., 0, 0]); N[0] = nz(np.cross(T[0], v))
    for i in range(1, n): N[i] = nz(N[i-1]-T[i]*(N[i-1]@T[i]))
    B = np.cross(T, N); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; t = np.linspace(0, 2*np.pi, m+1); R = np.zeros((m+1, n, 3))
    for i, a in enumerate(t):
        ph = a+s*twist; rr = r*(1-amp+amp*np.abs(np.cos(lobes*a/2))) if lobes else r
        R[i] = P+rr[:, None]*(np.cos(ph)[:, None]*N+np.sin(ph)[:, None]*B)
    V, F, U = grid(R); q = len(F)//2; a_, b_, c_, d_ = F[:q, 0], F[:q, 1], F[:q, 2], F[q:, 2]; F = np.r_[np.stack([a_, b_, d_], 1), np.stack([b_, c_, d_], 1)] if lobes else F; tc = V[F].mean(1)-P[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*tc).sum() > 0 else F[:, ::-1]; U = U.copy(); U[:, 1] = np.repeat(s[None]/s[-1], m+1, 0).ravel()
    if cap:
        for e, o in ((0, 1), (n-1, -1)):
            c = len(V); V = np.r_[V, P[e][None]+T[e]*(-o)*r[e]*.5]; U = np.r_[U, [[.5, U[e, 1]]]]; i = np.arange(m); q = np.stack([np.full(m, c), i*n+e, (i+1)*n+e], 1); F = np.r_[F, q[:, ::-1] if ((np.cross(V[q[0, 1]]-V[q[0, 0]], V[q[0, 2]]-V[q[0, 0]])@T[e])*-o < 0) else q]
    return V, F, U, s[-1]


def lathe(prof, m=14, c=(0, 0, 0), ax=None, fold=0, nf=0):
    """prof: (半径, 高さ)。ax: 軸の向き（上）"""
    p = A(prof, float); t = np.linspace(0, 2*np.pi, m+1); R = np.stack([np.stack([p[:, 0]*(1+fold*np.cos(nf*a))*np.cos(a), p[:, 0]*(1+fold*np.cos(nf*a))*np.sin(a), p[:, 1]], 1) for a in t]); V, F, U = grid(R); F = out(V, F)
    if ax is not None: z = nz(A(ax, float)); x = nz(np.cross([0, 1., 0], z)); y = np.cross(z, x); V = V @ np.stack([x, y, z])
    return V+A(c), F, U


# ---------------------------------------------------------------- 胴（袖なしの上着）
_c = lambda z, a: pchip(A(a)[:, 0], A(a)[:, 1])(np.clip(z, a[0][0], a[-1][0]))
HW = [(530, 86), (541, 94), (560, 95), (600, 92.5), (640, 92), (665, 98), (695, 109), (727, 119), (800, 122)]
YC = [(530, -4), (555, -7), (630, 4), (697, 9), (727, 10), (800, 10)]; DP = [(530, 74), (541, 84), (555, 86), (630, 77), (697, 68), (727, 60), (800, 50)]; ED = [(600, 0), (640, 3), (668, 26), (700, 38), (800, 38)]
ridge = lambda x: 767-np.clip(np.abs(x)-42, 0, 99)*.53
def torso(x, z, sg):
    """sg=-1 前, +1 後ろ。表面の奥行き"""
    w, yc, d, e = (_c(z, q) for q in (HW, YC, DP, ED)); q = np.clip(np.abs(x)/w, 0, 1); d = d*(1.0 if sg < 0 else .94)
    body = e+(d-e)*(1-q**2.5)**(1/2.2); s = np.clip((ridge(x)-z)/30, 0, 1); body = body*np.sqrt(np.clip(1-(1-s)**2, 0, 1))
    return yc+sg*body
def vneck(z): return np.interp(z, [676, 767], [0, 44])      # 前の襟の開き


def build_torso():
    n, m = 45, 27; u = np.linspace(-1, 1, n); u = np.sign(u)*np.abs(u)**.88
    for sg, nm in ((-1, 'front'), (1, 'back')):
        P = np.zeros((n, m, 3))
        for i, a in enumerate(u):
            # 肩の線まで。角は±119
            xt = a*119; zt = ridge(xt); t = np.linspace(0, 1, m); z = 530+(zt-530)*t; x = a*_c(z, HW); z = np.minimum(z, ridge(x) if sg < 0 else np.minimum(ridge(x), 744+np.clip(np.abs(x)-12, 0, 99)*.75)); y = torso(x, z, sg)
            if sg < 0: k = ss(vneck(z)-np.abs(x), -3, 8)*(z > 676); y = y+k*26
            # 布の張りとたるみ
            f = 1.7*np.sin(x*.11+z*.035)*ss(z, 700, 560)+2.2*np.sin(x*.085+1.2+sg)*ss(z, 600, 545); y = y+sg*f*(np.abs(a) < .97)
            P[i] = np.stack([x, y, z], 1)
        V, F, U = grid(P, flip=sg > 0); put('torso_'+nm, V, F, U, (560, 470), w='torso')
        # 脇の開きの縁：布の厚みと裏地
        Q = P.copy(); Q[..., 1] -= sg*2.6*np.clip((m-1-np.arange(m))/4, 0, 1); k = np.zeros((n-1, m-1), bool); k[:4] = k[-4:] = True; k[:, :9] = False; V, F, U = grid(Q, flip=sg < 0, keep=k); put('torso_in_'+nm, V, F, U, (60, 60), mat='inner', w='torso')
        for s_ in (0, n-1):
            e = np.stack([P[s_, 9:], Q[s_, 9:]], 0); V, F, U = grid(e, flip=(s_ == 0) != (sg > 0)); put(f'torso_rim_{nm}{s_}', V, F, U, (12, 90), mat='hem', w='torso')


def band(name, a, b, wh, mat='cloth', off=0., thick=2.2, n=40, w='torso', across=4, mir=False, bulge=1.2, **o):
    """二本の縁の間に張る帯。縁の点は 3D"""
    A_, _ = spline(a, n); B_, _ = spline(b, n); t = np.linspace(0, 1, across+1); P = A_[None]+(B_-A_)[None]*t[:, None, None]; N = nz(np.cross(np.gradient(A_, axis=0), B_-A_)); N = N*np.sign((N*(A_-A([0, -5., 0]))*[1, 1, 0]).sum()+1e-9); P = P+N[None]*(bulge*4*(t*(1-t))[:, None, None]+off)
    V, F, U = grid(P, flip=True); F0 = F; F = out(V, F, 1); rev = F is not F0; put(name, V, F, U, wh, mat=mat, w=w, mir=mir, **o); rev = False
    for e, f in ((0, True), (across, False)):
        q = np.stack([P[e], P[e]-N*thick], 0); V, F, U = grid(q, flip=not f); F = F if ((np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*np.repeat((P[e]-P[across//2]).mean(0)[None], len(F), 0)).sum() > 0) else F[:, ::-1]; put(f'{name}_e{e}', V, F, U, (10, 120), mat='hem', w=w, mir=mir, **o)


def on(x, z, off=3.): return [x, float(torso(A(float(x)), A(float(z)), -1))-off, z]


def build_collar():
    # 本人の左の襟が上。首の後ろから、右の腰へ斜めに下りる
    a = [(0, 57, 757), (34, 44, 763), (56, 10, 757), (60, -28, 742), on(49, 716), on(26, 690), on(12, 672), on(-17, 628), on(-42, 586), on(-66, 541, 4)]
    b = [(0, 47, 772), (28, 36, 776), (43, 6, 772), (42, -28, 757), on(27, 720, 1), on(6, 690, 2), on(-12, 668), on(-41, 624), on(-64, 582), on(-84, 541, 4)]
    band('eri_L', a, b, (90, 620), n=46)
    a = [(0, 57, 757), (-34, 44, 763), (-56, 10, 757), (-60, -28, 742), on(-49, 716, 1.5), on(-29, 690, 1.5), on(-12, 668, 1.5)]; b = [(0, 47, 772), (-28, 36, 776), (-43, 6, 772), (-42, -28, 757), on(-27, 720, 0), on(-7, 690, 0), on(4, 676, 0)]
    a, b = A(a), A(b); band('eri_R', b, a, (90, 400), n=34)
    # 内側の襟
    for sg, d in ((1, -1.), (-1, 0.)):
        a = A([(0, 46, 768), (28*1, 34, 766), (42, 4, 760), (41, -28, 746), on(24, 720, -5), on(2, 694, -5)]); b = A([(0, 38, 772), (23, 28, 774), (35, 2, 769), (33, -30, 756), on(13, 728, -7), on(-9, 702, -6)])
        a[:, 1] += d; b[:, 1] += d; a, b = a*[sg, 1, 1], b*[sg, 1, 1]
        band('uchi_'+('L' if sg > 0 else 'R'), *((a, b) if sg > 0 else (b, a)), (60, 300), n=26, across=3)


# ---------------------------------------------------------------- 袖
T_ = [(0, 137, 14, 697), (.25, 170, 16, 650), (.5, 203, 14, 599), (.75, 234, 4, 550), (1., 260, -10, 509)]
B_ = [(0, 90, 30, 628), (.25, 91, 42, 566), (.5, 96, 54, 488), (.75, 124, 62, 408), (1., 178, 66, 341)]
def sleeve(s, th, grow=0.):
    """s: 肩0→袖口1, th: 0=上の縁, 90°=前, 180°=下の縁, 270°=後ろ"""
    cv = lambda q: np.stack([pchip(A(q)[:, 0], A(q)[:, i])(np.clip(s, 0, 1)) for i in (1, 2, 3)], -1)
    ex = np.clip(s-1, 0, 1)[..., None]*A([90, -30, -110.]); T, B = cv(T_)+ex, cv(B_)+ex; w = np.interp(s, [0, .3, .6, 1, 1.2], [45, 47, 55, 64, 64])
    g = (1-np.cos(th))/2; g = g**.9; C = T+(B-T)*g[..., None]; prof = np.abs(np.sin(th))**.72*np.sign(np.sin(th))*(1-.25*(g > .5)*(g-.5)*2); C[..., 1] -= prof*w*(1-grow)
    C = C-(ss(s, .5, 1.)*np.sin(th)**2*np.where(np.sin(th) > 0, 31, 10))[..., None]*A([1., 0, -.05])
    if grow: M_ = (T+B)/2; C = C+(M_-C)*grow
    return C


def build_sleeves():
    n, m = 45, 25; th = np.linspace(0, 2*np.pi, n); s = np.linspace(0, 1, m)**.92; TH, S = np.meshgrid(th, s, indexing='ij'); P = sleeve(S, TH)
    e = 1e-3; N = nz(np.cross(sleeve(S, TH+e)-sleeve(S, TH-e), sleeve(S+e, TH)-sleeve(S-e, TH))); N = np.nan_to_num(N); c = nz(P-P[:-1].mean(0)[None]); N *= np.sign((N*c).sum(-1, keepdims=True)+1e-9)
    amp = np.interp(S, [0, .3, .7, 1], [.8, 2.2, 3., 2.2])*np.clip(np.abs(np.sin(TH))*1.6, 0, 1); fo = np.sin(TH*5+S*3)*.8+.6*np.sin(TH*8+1.3-S*2); P1 = P+N*(amp*fo)[..., None]
    V, F, U = grid(P1, flip=False); put('sleeve', V, F, U, (900, 560), w='sleeve', mir=True)
    P2 = P1-N*2.4; k = np.ones((n-1, m-1), bool); k[:, :8] = False; V, F, U = grid(P2, flip=True, keep=k); put('sleeve_in', V, F, U, (120, 90), mat='inner', w='sleeve', mir=True)
    e_ = np.stack([P1[:, -1], P2[:, -1]], 1); V, F, U = grid(e_, flip=False); put('sleeve_rim', V, F, U, (300, 10), mat='hem', w='sleeve', mir=True)
    e_ = np.stack([P2[:, 0]-N[:, 0]*6, P1[:, 0]], 1); V, F, U = grid(e_, flip=False); put('sleeve_top', V, F, U, (200, 16), mat='hem', w='sleeve', mir=True)
    # 重ね着の二枚目：少し細く、袖口から少しのぞく
    s2 = np.linspace(.66, 1.055, 10); TH, S = np.meshgrid(th[::2], s2, indexing='ij'); Q = sleeve(S, TH, .10); V, F, U = grid(Q); put('sleeve2', V, F, U, (500, 160), mat='cloth2', w='sleeve', mir=True)
    ce = Q.mean(0)[None]; Q2 = Q+(ce-Q)*.035; V, F, U = grid(Q2, flip=True); put('sleeve2_in', V, F, U, (100, 60), mat='inner', w='sleeve', mir=True)
    e_ = np.stack([Q[:, -1], Q2[:, -1]], 1); V, F, U = grid(e_); put('sleeve2_rim', V, F, U, (200, 8), mat='hem', w='sleeve', mir=True)
    # 肩：上着の下の、内側の袖
    a, b = A([84, 9, 709.]), A([140, 24, 622.]); t = np.linspace(0, 1, 6); C = a+(b-a)*t[:, None]; d = nz(b-a); y = A([0, 1., 0]); x = np.cross(y, d); th2 = np.linspace(0, 2*np.pi, 21); r = np.interp(t, [0, .3, 1], [33, 35, 24])
    R = np.stack([C+(x*np.cos(q)+y*np.sin(q)*1.12)*r[:, None] for q in th2]); V, F, U = grid(R); put('shoulder', V, F, U, (220, 120), mat='cloth2', w='shoulder', mir=True)
    # 腕（袖の中）
    P_, _ = spline([(134, 24, 640), (178, 28, 580), (212, 12, 535), (241, -9, 492)], 8); V, F, U, _ = tube(P_, np.linspace(21, 14, 8), 10); put('arm', V, F, U, (60, 60), mat='skin', w='arm', mir=True)


# ---------------------------------------------------------------- 帯
def build_obi():
    n, m = 61, 13; t = np.linspace(0, 2*np.pi, n); z = np.linspace(482, 532, m); TT, Z = np.meshgrid(t, z, indexing='ij'); v = (Z-482)/50
    r = 3.2*np.abs(np.sin(v*np.pi*3+.35*np.sin(2*TT)+.5*np.sin(TT)))**.6*np.clip(np.minimum(v, 1-v)*8, 0, 1)+1.2*np.sin(3*TT+v*6)
    X = np.sin(TT)*(86.5+r); Y = -7+np.cos(TT)*(75+r); P = np.stack([X, Y, Z], -1); V, F, U = grid(P, flip=True); put('obi', V, F, U, (860, 130), w='hips')
    for j, f in ((0, True), (m-1, False)):
        e = np.stack([P[:, j], P[:, j]*[.9, .9, 1]], 1); V, F, U = grid(e, flip=f); put(f'obi_e{j}', V, F, U, (200, 10), mat='hem', w='hips')
    # 結び目
    s = Field((-24, -104, 480), (24, -70, 530), 1.6); s.ell((1, -86, 505), (13.5, 10, 15), 3, mir=False); g = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij'); s.f += 1.3*np.sin(g[0]*.75+g[2]*.12)*np.exp(-((g[2]-512)/14)**2)
    v, f = clean(*s.mesh(.3), 50); put('knot', v, f, None if False else np.c_[(v[:, 0]+24)/48, (v[:, 2]-480)/50], (90, 90), w='obit', dec=260)
    # 垂れ：二本
    for i, (pa, pb) in enumerate((([(377, 465), (362, 490), (352, 520), (347, 562)], [(384, 472), (377, 495), (366, 530), (358, 577)]), ([(386, 470), (396, 492), (404, 530), (409, 571)], [(394, 466), (408, 485), (420, 520), (426, 560)]))):
        ed = [[(x_, -87-2*(i == 1)-1.5*q, z_) for q, (x_, z_) in enumerate(F_(*p) for p in e)] for e in (pa, pb)]; band(f'tail{i}', ed[1], ed[0], (70, 230), n=14, w='obit', bulge=2.2, across=5)
        Pa, Pb = spline(ed[0], 14)[0], spline(ed[1], 14)[0]; back = np.stack([Pa, Pb])+[0, 2.2, 0]; V, F, U = grid(back, flip=False); F = out(V, F, 1)[:, ::-1]; put(f'tail{i}_b', V, F, U, (30, 90), mat='inner', w='obit')


# ---------------------------------------------------------------- 袴
OUT = [(78, 171), (186, 153), (281, 135), (400, 118), (445, 107), (486, 84)]; DF = [(78, 95), (281, 90), (430, 82), (486, 70)]; DB = [(78, 106), (281, 92), (430, 79), (486, 66)]
LX = [(74, 122), (50, 67), (31, 25.5)]; LS = [-31, -66]; LB = [43, 90]      # ひだの線：前後は（腰の x, 裾の x）、横は裾の y
def _base(z):
    """高さ z の断面（ひだを付ける前）。th: 0=外, 90°=前, 180°=内, 270°=後ろ"""
    th = np.linspace(0, 2*np.pi, 1441); xo = _c(z, OUT); xi = np.interp(z, [78, 300, 440], [3., 2., -8]); cx, rx = (xo+xi)/2, (xo-xi)/2; c, s = np.cos(th), np.sin(th); d = np.where(s > 0, _c(z, DF), _c(z, DB)); p = np.where(c < 0, 6.5, 2.35)
    r = (np.abs(c)**p+np.abs(s)**p)**(-1/p); return th, cx+c*r*rx, -7-s*r*d


def build_hakama():
    m = 19; zt = np.linspace(0, 1, m)**.9; hz = 486+(82-486)*zt; ncol = 4; cols = []; hp = np.pi/2
    # 線の並び：外(0) → 前へ → 内(π) → 後ろ → 外(2π)
    th, x, y = _base(82.); f, b = th <= np.pi, th >= np.pi; side = [float(np.interp(-(q), -y[th < hp][::1], th[th < hp])) for q in LS]; sb = [float(np.interp(q, y[th > 3*hp][::-1], th[th > 3*hp][::-1])) for q in LB]
    P = []; P0 = []
    for z in hz:
        q = (486-z)/404; th, x, y = _base(z); ff, bb = (th <= np.pi), (th >= np.pi); lx = [a*(1-q)+c*q for a, c in LX]; k = x[ff]; tf = [float(np.interp(-v, -k, th[ff])) for v in lx]; tb = [float(np.interp(v, x[bb], th[bb])) for v in lx]
        L = [0.]+side+tf+[np.pi]+tb[::-1]+sb[::-1]+[2*np.pi]; L = np.maximum.accumulate(L); row = []; sw = []
        for i, (a, c) in enumerate(zip(L[:-1], L[1:])):
            t = np.linspace(0, 1, ncol+1); front = i < 6; row += list(a+(c-a)*t); inner = i in (5, 6); sw += list((t**.8 if front else (1-t)**.8)*(.45 if inner else 1.))
        row, sw = A(row), A(sw); X, Y = np.interp(row, th, x), np.interp(row, th, y); e = .01; nx = np.interp(row+e, th, y, period=2*np.pi)-np.interp(row-e, th, y, period=2*np.pi); ny = -(np.interp(row+e, th, x, period=2*np.pi)-np.interp(row-e, th, x, period=2*np.pi)); N = nz(np.stack([-nx, -ny], 1)); N *= np.sign((N*np.stack([X-x.mean(), Y+7], 1)).sum(1, keepdims=True)+1e-9)
        P0.append(np.stack([X, Y, z-sw*5.*q**3], 1)); am = (.6+8.6*q**.9)*np.clip((486-z)/14, 0, 1); D = (sw-.35)*am; sag = 1.6*np.sin(row*9+z*.02)*q
        P.append(np.stack([np.maximum(X+N[:, 0]*(D+sag), np.interp(z, [440, 470], [1.2, -8])), Y+N[:, 1]*(D+sag), z-sw*5.*q**3+12*q**4*np.clip(np.cos(row), 0, 1)**6*0], 1))
    P = A(P).transpose(1, 0, 2); P0 = A(P0).transpose(1, 0, 2); V, F, U = grid(P); F = out(V, F); put('hakama', V, F, U, (1240, 760), w='hakama', mir=True)
    c = P.mean(0)[None]; Q = (P0+(c-P0)*[.07, .06, 0])[::2, 9:]; V, F, U = grid(Q); F = out(V, F)[:, ::-1]; put('hakama_in', V, F, U, (90, 120), mat='inner', w='hakama', mir=True)
    e = np.stack([P[:, -1], P0[:, -1]+((c-P0)*[.07, .06, 0])[:, -1]], 1); V, F, U = grid(e); put('hakama_rim', V, F, U, (500, 10), mat='hem', w='hakama', mir=True)


# ---------------------------------------------------------------- 頭
def build_head():
    v, f = HS.skull(); put('head', v, f, np.zeros((len(v), 2)), (520, 520), mat='skin', w='head', dec=2000, smart=True)
    v, f = HS.ear(); put('ear', v, f, np.zeros((len(v), 2)), (300, 300), mat='skin', w='head', dec=900, smart=True, mir=True)
    # 顔布：顔の丸みに沿って、横まで回る
    n, m = 27, 19; u = np.linspace(-1, 1, n); t = np.linspace(0, 1, m); UU, T = np.meshgrid(u, t, indexing='ij'); hw = 39.5+2.2*T; X = UU*hw-1
    Y = -79-6*T+15*np.abs(UU)**2.4*(1-.45*T)-3.4*np.sin(X*.09+T*1.5)*T**.7-1.3*np.sin(X*.23+1)*T; Z = 853-T*(112+3*(1-np.abs(UU)**2))+2.4*np.sin(X*.11)*T; P = np.stack([X, Y, Z], -1)
    V, F, U = grid(P, flip=True); put('cloth', V, F, U, (330, 440), w='cloth'); Nn = nz(np.stack([UU*1.3*np.abs(UU)**.8, -np.ones_like(UU), UU*0], -1)); Q = P-Nn*2.
    V, F, U = grid(Q[::2, ::2]); put('cloth_b', V, F, U, (60, 80), mat='inner', w='cloth')
    for i in (0, -1): V, F, U = grid(np.stack([P[i], Q[i]]), flip=i == -1); put(f'cloth_e{i}', V, F, U, (8, 60), mat='hem', w='cloth')
    V, F, U = grid(np.stack([P[:, -1], Q[:, -1]], 1), flip=True); put('cloth_e2', V, F, U, (60, 8), mat='hem', w='cloth')
    # 鉢巻き（白）と、その下の焦茶の紐
    t = np.linspace(0, 2*np.pi, 41); z = np.linspace(-1, 1, 4); T, Z = np.meshgrid(t, z, indexing='ij'); w = np.interp(np.cos(T), [-1, 0, 1], [6, 4.6, 3.7]); r = 1.2*(1-Z**2)
    ring = lambda T, r: (np.sin(T)*(48+r), -14-np.cos(T)*(64.5+r)*np.where(np.cos(T) < 0, .90, 1))
    X, Y = ring(T, r+.6); P = np.stack([X, Y, 857.5+Z*w-1.5*np.cos(T)], -1); V, F, U = grid(P, flip=False); put('hachi', V, F, U, (420, 44), mat='sash', w='head')
    a = np.linspace(-1.75, 1.75, 25); X, Y = ring(a, 2.6); V, F, U, L = tube(np.stack([X, Y, 852.3+7.5*np.clip(np.abs(a)-.55, 0, 2)], 1), 2.1, 6); put('kao_h', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='cord', rep=L/60)
    v, f, u = lathe([(.1, -8), (4.6, -7.4), (6.2, -3), (5.6, 0), (6.2, 3), (4.6, 7.4), (.1, 8)], 10, (0, 45, 857), (0.12, .1, 1)); put('hachi_k', v, f, u, (50, 40), mat='sash', w='head')
    for i, (a, b) in enumerate((([(-1, 49, 855), (5, 56, 838), (12, 61, 820), (16, 62, 802)], [(3, 49, 856), (13, 56, 840), (20, 60, 824), (22, 60, 811)]), ([(-3, 49, 856), (-11, 56, 840), (-17, 61, 822), (-21, 62, 808)], [(1, 49, 855), (-3, 56, 837), (-9, 61, 818), (-12, 62, 796)]))):
        band(f'hachi_t{i}', a, b, (40, 130), mat='sash', n=10, w='hair', across=3, bulge=1.)
        Pa, Pb = spline(a, 10)[0], spline(b, 10)[0]; V, F, U = grid(np.stack([Pa, Pb])+[0, -1.5, 0], flip=False); F = out(V, F, 1)[:, ::-1]; put(f'hachi_t{i}b', V, F, U, (20, 40), mat='sash', w='hair')


def build_hair():
    rg = np.random.default_rng(23); c0 = A([0, -13, 852.]); R0 = A([46., 55., 51.])
    def dirs(b, q, r=1.): return c0+A([np.sin(q)*np.sin(b)*R0[0], -np.sin(q)*np.cos(b)*R0[1]*(1. if np.cos(b) > 0 else .96), np.cos(q)*R0[2]])*r
    a = np.linspace(0, 2*np.pi, 29); G = np.zeros((29, 11, 3))      # 地の髪：頭のふた
    for i, b in enumerate(a):
        k = abs((b+np.pi) % (2*np.pi)-np.pi); lim = np.interp(k, [0, .30, .6, .95, 1.5, 3.2], [.80, .92, 1.25, 1.75, 1.9, 2.2]); G[i] = [dirs(b, q, .97) for q in np.linspace(0, lim, 11)]
    V, F, U = grid(G); F = out(V, F); put('hair_cap', V, F, U, (256, 256), mat='hair', w='head', share='hair')
    lk = []
    def lock(P, w, th, side, bone, m=8, taper=.6, surf=False, wave=0.):
        """平たい毛束。断面はひし形で、先は一本に細る。surf: 頭の丸みに沿わせる"""
        C, L = spline(P, m); q = np.linspace(0, 1, m)
        if C[:, 0].max() > 0:      # 面の裏に入る所は、頭へ寄せる
            k = (C[:, 1] > -30) & (C[:, 1] < 42) & (C[:, 2] > 806) & (C[:, 0] > 41); C[k, 0] = 41+(C[k, 0]-41)*.15
        T = nz(np.gradient(C, axis=0)); S = np.cross(nz((C-c0)/R0**2), T) if surf else side-(T*side).sum(1, keepdims=True)*T; S = nz(S); C = C+S*(wave*np.sin(q*6.3+rg.random()*6)*q)[:, None]; N = np.cross(T, S); ww = w*np.interp(q, [0, .10, taper, 1], [.6, 1, .86, .03])
        R = np.stack([C-S*ww[:, None], C+N*(ww*th)[:, None], C+S*ww[:, None], C-N*(ww*th*.5)[:, None], C-S*ww[:, None]]); V, F, U = grid(R); tc = V[F].mean(1)-C[F % m].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*tc).sum() > 0 else F[:, ::-1]; o = rg.integers(0, 4)/4; U = np.c_[o+.01+U[:, 0]*.23, U[:, 1]]; put('lock', V, F, U, (256, 256), mat='hair', w=bone, share='hair')
    # 分け目（中央）から、左右と後ろへ、丸く流れる
    for sg in (1, -1):
        for i in range(15):
            f = i/14
            if i < 8:      # 分け目から額の上を通り、耳の後ろへ
                e = i/7; P = [(sg*1., -47+e*9, 899+e*3), (sg*(11+e*3), -60+e*14, 893+e*5), (sg*(27+e*3), -60+e*22, 879+e*9), (sg*(41+e*2), -42+e*26, 862+e*12), (sg*(47+e), -14+e*22, 848+e*6), (sg*46, 6+e*20, 836+e*4)]
            else: g = (i-8)/6; y = -38+g*42; b1 = .75+g*1.1; rt = A([sg*1.5, y, 852+52*np.sqrt(1-((y+13)/55)**2)]); P = [rt, dirs(sg*b1*.9, .45, 1.05), dirs(sg*b1, .85, 1.065), dirs(sg*(b1+.12), 1.38, 1.03), dirs(sg*(b1+.2), 1.72, .98)]
            lock(P, rg.uniform(6.5, 8.5), .30, None, 'head', 9, .95, True)
    for b in np.linspace(1.75, 2*np.pi-1.75, 19):      # 頭頂 → 鉢巻き
        P = [dirs(b*.3+np.pi*.7, .10, 1.0), dirs(b, .50, 1.045), dirs(b, .98, 1.06), dirs(b, 1.42, 1.03), dirs(b, 1.74, .98)]; lock(P, rg.uniform(8.5, 11), .28, None, 'head', 8, .97, True)
    # 鉢巻きの下から。太い束、中くらい、細い束を重ね、後ろの真ん中がいちばん長い
    for lay, n, r0, k0, k1, fl, w0, w1 in ((0, 13, .97, .92, 1.04, 1, 10, 13), (1, 17, 1.01, .78, 1.02, 4, 7, 10), (2, 17, 1.05, .52, .88, 9, 5, 7.5), (3, 14, 1.07, .40, 1.0, 14, 1.6, 2.8)):
        for b in np.linspace(1.86, 2*np.pi-1.86, n)+rg.uniform(-.08, .08, n):
            back = np.clip(-np.cos(b), 0, 1); L = (96+58*back**1.5)*rg.uniform(k0, k1); p0 = dirs(b, 1.40, r0); o = nz(A([np.sin(b), -np.cos(b), 0])); tn = A([np.cos(b), np.sin(b), 0]); f = fl*rg.uniform(.3, 1.5); g = rg.normal(0, 5+lay*2); lean = A([-np.sin(b)*13*back, 10*back, 0]); h = rg.uniform(-3, 3)
            P = [p0, p0+o*4.5+tn*h+lean*.2-A([0, 0, L*.25]), p0+o*5-tn*h+lean*.6-A([0, 0, L*.52]), p0+o*(3.5+f*.25)+lean*1.1+tn*g*.5-A([0, 0, L*.79]), p0+o*(3+f*1.5)+lean*1.4+tn*g*1.8-A([0, 0, L])]; lock(P, rg.uniform(w0, w1), .36, tn, 'hair', 9, rg.uniform(.45, .7), wave=1.6)
    for sg in (1, -1):      # こめかみから肩へ落ちる束。鉢巻きの上から始まる
        for b, q0, L, w, f in ((.80, 1.16, 70, 2.6, 3), (.92, 1.16, 104, 3.8, 6), (1.04, 1.2, 84, 3.2, 10), (1.16, 1.2, 118, 3.6, 8), (1.30, 1.2, 60, 2.4, 14), (1.72, 1.3, 116, 7.5, 9), (1.80, 1.3, 98, 8, 16), (1.88, 1.3, 126, 8, 7), (1.76, 1.3, 78, 2.6, 22), (.98, 1.16, 76, 1.6, 14)):
            b = b+rg.uniform(-.03, .03); p0 = dirs(sg*b, q0, 1.03); o = nz(A([np.sin(sg*b), -np.cos(b)*.45, 0])); tn = A([np.cos(b), np.sin(sg*b), 0]); g = rg.uniform(-5, 5); h = rg.uniform(-3, 3)
            P = [p0, p0+o*7+tn*h-A([0, 0, L*.22]), p0+o*7.5-tn*h-A([0, 0, L*.52]), p0+o*(5+f*.2)+tn*g*.6-A([0, 0, L*.8]), p0+o*(4+f)+tn*g*1.7-A([0, 0, L])]; lock(P, w, .40, tn, 'hairs', 9, rg.uniform(.45, .62), wave=1.8)
        for x, y, L, w, dx in ((13, -50, 52, 1.7, 13), (20, -48, 76, 2.8, 12), (25, -45, 100, 3.4, 11), (28, -40, 64, 3.8, 11)):      # 分け目から、顔布の両脇へかかる毛
            P = [(sg*x*.35, y, 901), (sg*(x+2), -62, 888), (sg*(x+dx*.8), -67, 868), (sg*(x+dx+1), -67+x*.35, 868-L*.45), (sg*(x+dx-2+rg.uniform(-3, 5)), -65+x*.4, 874-L)]; lock(P, w, .5, A([1., .35*sg, 0]), 'hairs', 9, .5)
    for sg in (1, -1):      # こめかみから、耳の上を通って後ろへ
        for i in range(8):
            e = i/7; P = [(sg*(33+e*5), -50+e*24, 866-e*5), (sg*(41+e*3), -34+e*22, 858-e*8), (sg*(45.5+e*1.5), -14+e*16, 848-e*7), (sg*(47+e), 6+e*8, 838-e*6), (sg*(43-e*2), 26+e*3, 826-e*5), (sg*36, 40, 812-e*6)]
            if sg > 0: P = [(min(a, 42.5), b, c) for a, b, c in P]
            lock(P, rg.uniform(4.2, 5.6), .30, None, 'head', 9, .8, True)
        for y, z, L, w in ((-31, 838, 26, 1.8), (-28, 838, 32, 2.2), (-25, 836, 24, 1.8)): P = [(sg*38.5, y, z+6), (sg*40, y-.5, z-L*.4), (sg*38.5, y-1.5, z-L)]; lock(P, w, .4, A([0, 1., 0]), 'head', 5, .5)      # もみあげ
    for x0, x1, L in ((4, 13, 30), (-3, -10, 26), (7, 24, 44), (-6, -23, 40), (1.5, 6, 20)):      # 額にかかる細い毛
        P = [(x0*.4, -50, 899), (x0, -62, 888), ((x0+x1)/2, -69, 875), (x1, -73, 890-L)]; lock(P, 1.5, .5, A([1., 0, 0]), 'head', 7, .5)
    for _ in range(18):      # はね毛
        b = rg.uniform(1.0, 5.3); p0 = dirs(b, rg.uniform(1.0, 1.5), 1.03); o = nz(A([np.sin(b), -np.cos(b), 0])); l = rg.uniform(.6, 1.3); P = [p0, p0+o*5+A([0, 0, -9*l]), p0+o*11*l-A([0, 0, 24*l]), p0+o*22*l-A([0, 0, 29*l])]; lock(P, 1.5, .5, A([np.cos(b), np.sin(b), 0]), 'head', 6)


def body():
    PARTS.clear(); build_torso(); build_collar(); build_sleeves(); build_obi(); build_hakama(); build_head(); build_hair(); return PARTS


# ---------------------------------------------------------------- 足元
def build_feet():
    s = Field((50, -80, -2), (150, 64, 128), 1.6); E, C = lambda c, r, k: s.ell(c, r, k, mir=False), lambda a, b, r1, r2, k: s.cap(a, b, r1, r2, k, mir=False)
    C((85, 13, 126), (88, 17, 58), 24, 18.5, 6); E((89, 30, 28), (17.5, 19, 23), 8); C((89, 9, 50), (104, -30, 25), 20, 14.5, 9); E((109, -36, 21), (25.5, 22, 14), 8); C((98, -40, 21), (102, -54, 20), 11, 10.5, 5); C((118, -34, 20), (122, -47, 18.5), 14.5, 12.5, 6)
    g = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True); s.f += 6*np.exp(-((g[0]-(109.5-(g[1]+52)*.10))/1.9)**2)*np.clip((-34-g[1])/9, 0, 1)      # 親指との割れ目
    s.f = np.maximum(s.f, 9-g[2]); v, f = clean(*s.mesh(.3), 300); put('tabi', v, f, np.zeros((len(v), 2)), (330, 330), mat='tabi', w='foot', mir=True, dec=1000, smart=True)
    # 草履：平たい底
    t = np.linspace(0, 2*np.pi, 33); ax = lambda q: np.interp(q, [-1, 1], [0, 1]); L = []
    for a in t:
        q = -np.cos(a); y = -7.5-q*60; cx = 101-(y+7.5)*.215; w = np.interp(q, [-1, -.6, 0, .55, 1], [25, 26, 28, 35, 33]); L.append((cx+np.sin(a)*abs(np.sin(a))**-.25*w if np.sin(a) else cx, y))
    L = A(L); zz = [(1.0, .93), (3, 1.0), (8, 1.0), (10.5, .95), (10.5, .0)]; c = L[:-1].mean(0); P = np.stack([np.c_[c+(L-c)*k, np.full(33, z)] for z, k in zz], 1); V, F, U = grid(P); F = out(V, F); put('zori', V, F, U, (420, 80), mat='zori', tex='extra', w='foot', mir=True)
    # 黒い鼻緒と、茶の紐
    tp = (108, -42, 33)
    for q in ([tp, (98, -34, 38), (86, -18, 36), (77, 0, 22), (75, 6, 11)], [tp, (120, -30, 35), (128, -14, 27), (124, 6, 17), (120, 14, 11)]): V, F, U, _ = tube(spline(q, 9)[0], [2.6, 3.4, 4, 4.2, 4.2, 4.2, 4, 3.6, 3.2], 6); put('hanao', V, F, U, (16, 60), mat='black', tex='extra', w='foot', mir=True)
    V, F, U, _ = tube(spline([(108, -42, 35), (108.5, -45, 24), (109, -47, 11)], 4)[0], 2.4, 5); put('hanao2', V, F, U, (16, 20), mat='black', tex='extra', w='foot', mir=True)
    kn = (92, -9, 68)      # 足首の前の結び目 → 草履の両脇 → かかとの上で交わる
    for q, n in (([kn, (77, -8, 52), (67, 2, 32), (67, 12, 11)], 7), ([kn, (109, -10, 51), (119, 3, 33), (120, 16, 11)], 7), ([(67, 12, 11), (68, 30, 30), (77, 46, 48), (92, 45, 58), (109, 30, 66)], 9), ([(120, 16, 11), (112, 33, 30), (102, 47, 47), (84, 45, 58), (65, 28, 66)], 9)): V, F, U, L_ = tube(spline(q, n)[0], 2.3, 5); put('himo', V, F, U, (24, 160), mat='cord', tex='extra', w='foot', mir=True, share='cord', rep=L_/60)
    for i in range(3): a = np.linspace(0, 2*np.pi, 9); V, F, U, L_ = tube(np.stack([118+2*np.sin(a), 18+i*3.5+5*np.cos(a), 17+5.5*np.sin(a+i)], 1), 1.9, 5, cap=False); put('himo_b', V, F, U, (24, 160), mat='cord', tex='extra', w='foot', mir=True, share='cord', rep=.6)
    for z, r in ((66, 21.5), (71, 22)): a = np.linspace(0, 2*np.pi, 17); V, F, U, L_ = tube(np.stack([87+r*np.sin(a), 17-(r+3)*np.cos(a), z+1.2*np.sin(a*2+z)], 1), 2.4, 5, cap=False); put('himo_a', V, F, U, (24, 160), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=L_/60)
    v, f, u = lathe([(.1, -5.5), (5, -4), (6.4, 0), (5, 4), (.1, 5.5)], 8, (92, -9, 68), (0, -1, .2)); put('himo_k', v, f, u, (24, 24), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.3)


# ---------------------------------------------------------------- 紐・鈴・房・狐面（別の絵を使う）
def rope(name, P, r, w, step=5.2, lobes=3, closed=False, m=12, **o):
    n = max(6, int(spline(P, 60)[1]/step)); C, L = spline(P, n); V, F, U, _ = tube(C, r, m, lobes, .155*6/np.mean(r), .40, cap=not closed); put(name, V, F, U, (64, 256), mat='rope', tex='extra', w=w, share='rope', rep=L/(np.mean(r)*8), **o); return C


def tassel(name, c, d, w, k=1.):
    """c: 上の端, d: 下の向き。玉二つと、房の糸"""
    up = -nz(A(d, float)); q = [(.1, 7), (5.2, 6), (7.2, 2.5), (5.6, -1), (4.6, -2), (7.4, -5), (7.8, -8), (5.6, -11.5)]; V, F, U = lathe(A(q)*k, 12, c, up); put(name+'_k', V, F, U, (64, 64), mat='gold2', tex='extra', w=w, share='knot')
    q = [(5.4, -11), (8, -17), (9.4, -27), (10.6, -40), (12, -55), (9.5, -56), (.1, -50)]; V, F, U = lathe(A(q)*k, 18, c, up, .05, 9); put(name, V, F, U, (128, 128), mat='tassel', tex='extra', w=w, share='tassel')


def neck_rope():
    # 首：背中の低い所から肩に乗り、胸へ垂れる。輪にする
    f = lambda px, py, o: (F_(px, py)[0], float(torso(A(F_(px, py)[0]), A(min(F_(px, py)[1], 762.)), -1))-o, F_(px, py)[1])
    P = [(0, 77, 727), (34, 71, 737), (58, 48, 755), (67, 14, 766), (66, -20, 758), f(441, 233, 7), f(430, 262, 8), f(410, 281, 9), f(383, 288, 9), f(356, 281, 9), f(336, 262, 8), f(325, 233, 7), (-66, -20, 758), (-67, 14, 766), (-58, 48, 755), (-34, 71, 737), (0, 77, 727)]
    rope('neck', P, 6.4, 'neckrope', closed=True)
    for px, py, r in ((333, 290, 10.8), (381, 308, 13.2), (432, 290, 10.8)):
        x, z = F_(px, py); y = float(torso(A(x), A(z), -1))-r*.80-3; a = np.linspace(-np.pi/2+.02, np.pi/2-.02, 13); q = [(np.cos(t)*r*(1.07 if abs(t) < .16 else 1), np.sin(t)*r*.96) for t in a]; q[-1] = (.1, r*.96)
        V, F, U = lathe(q, 20, (x, y, z), (0, -.12, 1)); put('suzu', V, F, U, (512, 256), mat='bell', tex='extra', w='neckrope', share='bell'); a = np.linspace(0, 2*np.pi, 11); V, F, U, _ = tube(np.stack([np.zeros(11)+x, y+4*np.cos(a), z+r+3.4+4.6*np.sin(a)], 1), 1.5, 5, cap=False); put('suzu_l', V, F, U, (16, 16), mat='gold2', tex='extra', w='neckrope', share='knot')


def back_ropes():
    B = lambda px, py, y: ((BX-px)*K*1.105, y, (GY-py)*K)
    rope('koshi', [B(680, 452, 73), B(676, 440, 76), B(690, 436, 77), B(702, 446, 74), B(726, 449, 72), B(752, 446, 74), B(762, 436, 77), B(776, 440, 76), B(772, 452, 73)], 5.2, 'hips')
    for sg in (1, -1):
        m = lambda P: [(p[0]*sg, p[1], p[2]) for p in P]; n = 'L' if sg > 0 else 'R'
        rope('wa'+n, m([B(678, 440, 74), B(672, 462, 80), B(676, 490, 82), B(664, 512, 78), B(645, 531, 60), B(628, 545, 34), B(622, 538, 16), B(624, 522, 6), B(632, 505, 14)]), 5., 'hips'); rope('wb'+n, m([B(702, 440, 75), B(694, 462, 80), B(682, 490, 84)]), 5., 'hips')
        C = rope('tare'+n, m([B(680, 490, 86), B(676, 520, 92), B(668, 570, 102), B(657, 630, 112), B(646, 680, 119), B(639, 704, 123)]), 5.2, 'tare'+n)
        V, F, U = lathe([(.1, 7.5), (6, 6.5), (9, 0), (6, -6.5), (.1, -7.5)], 10, tuple(A(B(680, 491, 84))*[sg, 1, 1]), (sg*.15, .1, 1)); put('musubi', V, F, U, (64, 64), mat='rope', tex='extra', w='hips', share='knot'); tassel('fusa', C[-1], C[-1]-C[-4], 'tare'+n, 1.08)


def cuff_cords():
    # 袖先の結びと二本の紐
    x, y, z = 181, 66, 337
    V, F, U = lathe([(.1, 9), (5.5, 7.5), (8.2, 3), (6.6, 0), (8, -3.5), (5, -8), (.1, -9)], 10, (x-3, y, z-14), (0, 0, 1)); put('sode_k', V, F, U, (64, 64), mat='rope', tex='extra', w='cuff', mir=True, share='knot'); V, F, U, L = tube(spline([(x-6, y, z+16), (x-1, y, z), (x-3, y, z-10)], 5)[0], 2.8, 6); put('sode_h', V, F, U, (24, 160), mat='cord', tex='extra', w='cuff', mir=True, share='cord', rep=L/60)
    for dx, l in ((-9, 64), (6, 70)): V, F, U, L = tube(spline([(x-3, y, z-18), (x-3+dx*.8, y+dx*.3, z-30), (x-3+dx, y+dx*.4, z-50), (x-3+dx*.95, y+dx*.4, z-18-l)], 9)[0], 2.8, 6); put('sode_t', V, F, U, (24, 160), mat='cord', tex='extra', w='cuff', mir=True, share='cord', rep=L/60)


def mask_depth(X, y):
    """絵の寸法（正面図の画素、x=中心から, y=画面の高さ）での、面の高さ"""
    w = _c(y, [(698, 67), (740, 69), (780, 70), (800, 67.5), (820, 61.5), (840, 51.5), (850, 43.5), (860, 33), (868, 19), (874, 6)]); face = _c(y, [(650, 30), (698, 40), (712, 50), (740, 60), (770, 64), (800, 61), (830, 55), (850, 44), (862, 32), (874, 12)])
    full = _c(y, [(698, 40), (712, 50), (740, 60), (772, 64), (786, 68), (796, 81), (805, 95), (813, 104), (822, 101), (835, 93), (845, 86), (855, 70), (863, 50), (874, 16)]); q = np.clip(np.abs(X)/w, 0, 1); d = face*(1-q**2.6)**.55
    sg = np.interp(y, [770, 795, 815, 835, 860], [15, 17, 20, 29, 30]); d = d+(full-face)*np.exp(-(np.abs(X)/sg)**2.4); g = lambda x0, y0, sx, sy, h, sl=0.: h*np.exp(-((np.abs(X)-x0)/sx)**2-((y-y0+sl*(np.abs(X)-x0))/sy)**2)
    return d-g(37, 773, 19, 9, 8, .45)+g(40, 756, 20, 7, 4, .4)-g(44, 806, 14, 12, 4)+g(24, 832, 12, 9, 5)-g(20, 843, 22, 2.6, 4)+g(0, 820, 11, 7, 3.5)-g(0, 730, 60, 6, 0)


def mask():
    """狐面。耳まで一枚の面。頭の左の横に、外（少し後ろ）を向けて付ける"""
    n, m = 39, 35; u = np.linspace(-1, 1, n); u = np.sign(u)*np.abs(u)**.94; X = u*69.5; ax = np.abs(X)
    top = np.interp(ax, [0, 16.5, 22, 30, 38, 42, 45, 48, 52, 57, 62, 66, 69.5], [698, 699, 693, 681, 669, 664, 662, 664, 672, 686, 706, 730, 768]); bot = np.interp(ax, [0, 14, 24, 33, 43.5, 51.5, 57, 61.5, 65, 67.5, 69.5], [874, 871, 866, 860, 850, 840, 830, 820, 810, 798, 784]); t = np.linspace(0, 1, m)
    P = np.zeros((n, m, 3)); yy = top[:, None]+(bot-top)[:, None]*t[None]; XX = np.repeat(X[:, None], m, 1); D = mask_depth(XX, yy)
    # 耳：付け根から上は、少し後ろへ寝た板。赤い所はくぼむ
    e = ss(yy, np.interp(np.abs(XX), [0, 17, 45, 69], [690, 700, 722, 738])[...], np.interp(np.abs(XX), [0, 17, 45, 69], [680, 688, 700, 712])[...]) if False else np.clip((np.interp(np.abs(XX), [0, 17, 45, 69], [698, 702, 722, 738])-yy)/16, 0, 1); ear = np.interp(yy, [660, 740], [17, 30])*np.sqrt(np.clip(1-((np.abs(XX)-45)/27)**2*np.interp(yy, [662, 700], [3, 1]), .05, 1)); D = D*(1-e)+ear*e
    red = np.clip(1-((np.abs(XX)-45+(yy-700)*.06)/np.interp(yy, [672, 720], [3, 14]))**2, 0, 1)*np.clip((yy-670)/8, 0, 1)*np.clip((722-yy)/10, 0, 1); D = D-6*red*e
    P = np.stack([XX, D, (815-yy)], -1); uv = lambda V: np.c_[V[:, 0]/150+.5, (V[:, 2]+64)/222]; parts = []; V, F, U = grid(P); parts.append((V, F[:, ::-1], uv(V), 'men'))
    c = A([0, 0, 40.]); Q = P.copy(); Q[..., :] = P-np.stack([XX*.03, 4+0*D, np.clip(P[..., 2], -60, 60)*.03], -1); V, F, U = grid(Q); parts.append((V, F, U, 'men_in'))
    L = np.concatenate([P[:, 0], P[-1, 1:], P[::-1, -1][1:], P[0, ::-1][1:]]); L2 = np.concatenate([Q[:, 0], Q[-1, 1:], Q[::-1, -1][1:], Q[0, ::-1][1:]]); V, F, U = grid(np.stack([L, L2], 1)); parts.append((V, F, uv(V), 'men'))
    s = .512; a = np.radians(20); f = A([np.cos(a), np.sin(a), .06]); f = nz(f); r = nz(np.cross([0, 0, 1.], f)); up = np.cross(f, r); M_ = np.stack([r, f, up]); c = A([40, 5, 841.])
    for V, F, uv_, mt in parts:
        W = (V*s) @ M_+c; put(mt, W, F, uv_, (700, 1036) if mt == 'men' else (64, 64), mat=mt, tex='extra', w='head', share=mt)
    # 面の紐：左右の穴から鉢巻きへ
    for q in ([(45, -44, 858), (51, -36, 860), (56, -30, 861), (58, -26, 859), (55, -25, 856)],): V, F, U, L = tube(spline(q, 8)[0], 2., 6); put('men_h', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='cord', rep=L/60)


def extra(): neck_rope(); back_ropes(); cuff_cords(); mask()
def everything(): body(); build_feet(); extra(); return PARTS
