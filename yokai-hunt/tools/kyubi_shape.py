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
    if sg > 0: k = 1-.36*np.exp(-(x/58)**2)*ss(z, 690, 742); d = d*k; e = e*k      # 首の後ろは、うなじへ寄せる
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
        Q = P.copy(); Q[..., 1] -= sg*2.6*np.clip((m-1-np.arange(m))/4, 0, 1); Q[..., 0] -= np.sign(Q[..., 0])*3.4*np.clip((np.abs(u)-.6)/.2, 0, 1)[:, None]; k = np.zeros((n-1, m-1), bool); k[:4] = k[-4:] = True; k[:, :9] = False; V, F, U = grid(Q, flip=sg < 0, keep=k); put('torso_in_'+nm, V, F, U, (60, 60), mat='inner', w='torso')
        for s_ in (0, n-1):
            e = np.stack([P[s_, 9:], Q[s_, 9:]], 0); V, F, U = grid(e, flip=(s_ == 0) != (sg > 0)); put(f'torso_rim_{nm}{s_}', V, F, U, (12, 90), mat='hem', w='torso')


def build_under():
    """脇の開きと肩の合わせ目の下に見える、白い着物。腕を上げても、中が空に見えないように"""
    z = np.linspace(596, 739, 16); t = np.linspace(-1, 1, 9); P = np.zeros((9, 16, 3))
    for j, h in enumerate(z):
        w, yc, d, e = (float(_c(h, q)) for q in (HW, YC, DP, ED)); w = min(w, 42+(767-h-3)/.53) if h > 700 else w
        b = e+15; y = t*b; q = np.clip((np.abs(y)-e)/(d-e), 0, 1); P[:, j] = np.stack([w*(1-q**2.2)**(1/2.5)-3.2, yc+y*.97, np.full(9, h)], 1)
    V, F, U = grid(P); put('torso_under', V, out(V, F, 1), U, (90, 170), mat='cloth2', w='torso', mir=True)
    x = np.linspace(38, 117, 14); t = np.linspace(-1, 1, 7); P = np.stack([np.stack([np.full(7, a), 10+t*15, np.full(7, float(ridge(a))-2.6)-np.abs(t)**2*7.5], 1) for a in x]); V, F, U = grid(P); n = np.cross(V[F[0, 1]]-V[F[0, 0]], V[F[0, 2]]-V[F[0, 0]]); put('torso_ridge', V, F if n[2] > 0 else F[:, ::-1], U, (120, 40), mat='cloth2', w='torso', mir=True)


def band(name, a, b, wh, mat='cloth', off=0., thick=2.2, n=40, w='torso', across=4, mir=False, bulge=1.2, **o):
    """二本の縁の間に張る帯。縁の点は 3D"""
    A_, _ = spline(a, n); B_, _ = spline(b, n); t = np.linspace(0, 1, across+1); P = A_[None]+(B_-A_)[None]*t[:, None, None]; N = nz(np.cross(np.gradient(A_, axis=0), B_-A_)); N = N*np.sign((N*(A_-A([0, -5., 0]))*[1, 1, 0]).sum()+1e-9); P = P+N[None]*(bulge*4*(t*(1-t))[:, None, None]+off)
    V, F, U = grid(P, flip=True); F0 = F; F = out(V, F, 1); rev = F is not F0; put(name, V, F, U, wh, mat=mat, w=w, mir=mir, **o); rev = False
    for e, f in ((0, True), (across, False)):
        q = np.stack([P[e], P[e]-N*thick], 0); V, F, U = grid(q, flip=not f); F = F if ((np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*np.repeat((P[e]-P[across//2]).mean(0)[None], len(F), 0)).sum() > 0) else F[:, ::-1]; put(f'{name}_e{e}', V, F, U, (10, 120), mat='hem', w=w, mir=mir, **o)


def on(x, z, off=3.): return [x, float(torso(A(float(x)), A(float(z)), -1))-off, z]


def build_collar():
    # 本人の左の襟が上。首の後ろから、右の腰へ斜めに下りる
    a = [(0, 42, 748), (30, 36, 754), (52, 8, 755), (57, -24, 745), on(49, 716), on(26, 690), on(12, 672), on(-17, 628), on(-42, 586), on(-66, 541, 4)]
    b = [(0, 23, 778), (21, 17, 780), (36, -6, 776), (37.5, -30, 760), on(27, 720, 1), on(6, 690, 2), on(-12, 668), on(-41, 624), on(-64, 582), on(-84, 541, 4)]
    band('eri_L', a, b, (90, 620), n=46, off=1.4)
    a = [(0, 42, 748), (-30, 36, 754), (-52, 8, 755), (-57, -24, 745), on(-49, 716, 1.5), on(-29, 690, 1.5), on(-12, 668, 1.5)]; b = [(0, 23, 778), (-21, 17, 780), (-36, -6, 776), (-37.5, -30, 760), on(-27, 720, 0), on(-7, 690, 0), on(4, 676, 0)]
    a, b = A(a), A(b); band('eri_R', b, a, (90, 400), n=34, off=1.4)
    # 内側の襟
    for sg, d in ((1, -1.), (-1, 0.)):
        a = A([(0, 25, 775), (23, 18, 776), (36.5, -6, 771), (37, -29, 757), on(25, 722, 0), on(4, 692, 0), on(-10, 672, 0)]); b = A([(0, 17, 783), (18, 11, 784), (32, -9, 779), (32.5, -31, 765), on(14, 728, -1), on(-8, 700, -1), on(-24, 680, -1)])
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
def sheet(V, sg=None, inv=False):
    """設定画の腕の開き（外へ21度）。V は腕の部品だけ。sg: 左 +1, 右 -1"""
    V = A(V, float); S_ = A([104., 8, 704]); a = np.radians(-SPREAD if inv else SPREAD); c, s_ = np.cos(a), np.sin(a); R = A([[c, 0, -s_], [0, 1, 0], [s_, 0, c]]); q = V*[sg, 1, 1]-S_; return (q @ R.T+S_)*[sg, 1, 1]
SPREAD = 21.


def ringpath(off=0., n=61):
    """頭と顔布を巻く線（真上から見た形）。t=0 が後ろの真ん中"""
    from scipy.spatial import ConvexHull
    a = np.linspace(0, 2*np.pi, 90, False); hp = np.c_[np.sin(a)*(51.6+1.6*np.cos(a)), -26-62*np.cos(a)*np.where(np.cos(a) > 0, .92, .89)]; xc = np.linspace(-39, 39, 25); hp = np.r_[hp, np.c_[xc-.5, -84.5+33*np.abs(xc/39)**3.4]]; h = hp[ConvexHull(hp).vertices]; h = np.roll(h, -np.argmax(h[:, 1]), 0); h = np.r_[h, h[:1]]
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(h, axis=0), axis=1))]; t = np.linspace(0, l[-1], n); q = np.stack([np.interp(t, l, h[:, i]) for i in (0, 1)], 1); q[1:-1] = (q[:-2]+2*q[1:-1]+q[2:])/4; o = nz(q-A([0, -26.])); return q+o*off, t/l[-1]


def common():
    """素体の肌（頭・首・手）と顔布。どの衣装でも同じ物を使う"""
    import os; k = np.load(os.environ['WORK']+'/common.npz'); T = 2048
    def cp(key, V, F, N, uv, name, w, **o): r = k['r_'+key]; U = (uv*T-r[:2]-.5)/(r[2:]-1); PARTS.append(dict(name=name, V=V, F=F.astype(int), UV=U, wh=tuple(int(v) for v in r[2:]), mat='copy', tex='extra', w=w, share='n_'+key, src=tuple(int(v) for v in r), N0=N, **o))
    V, F, N = k['skV'].copy(), k['skF'], k['skN'].copy(); c = V[F].mean(1); x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]; arm = (np.abs(V[F][..., 0]).min(1) > 80) & (z < 500); keep = (z > 738) | ((z > 700) & (x < 22+(z-706)*.75) & (y < 2)) | arm; keep &= ~((z < 768) & (((x > 35) & (y > -26)) | ((y > 4) & (z < 750))) & ~arm); F = F[keep]
    m = (np.abs(V[:, 0]) > 78) & (V[:, 2] < 660); sg = np.sign(V[:, 0]); V[m] = sheet(V[m], sg[m, None][:, 0] if 0 else 1) if 0 else np.c_[(sheet(np.c_[np.abs(V[m, 0]), V[m, 1:]], 1))[:, 0]*sg[m], sheet(np.c_[np.abs(V[m, 0]), V[m, 1:]], 1)[:, 1:]]
    V[m, 1] -= 15*ss(V[m, 2], 478, 520)      # 肘の側は、袖の中ほどへ寄せて突き抜けないように
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    _, iv = np.unique(np.round(k['skV'], 2), axis=0, return_inverse=True); iv = iv.ravel(); f = iv[F]; nv = iv.max()+1; lab = connected_components(coo_matrix((np.ones(len(f)*2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (nv, nv)), False)[1][f[:, 0]]; F = F[np.bincount(lab)[lab] > 150]      # ちぎれた切れ端は捨てる
    u, inv = np.unique(F, return_inverse=True); cp('skin', V[u], inv.reshape(F.shape), N[u], k['skuv'][u], 'skin', 'body', bi=k['bi'][u])
    for n in sorted(q[4:] for q in k.files if q.startswith('c_V_')):
        key = n if 'r_'+n in k.files else 'uraw'; cp(key, k['c_V_'+n], k['c_F_'+n], k['c_N_'+n], k['c_uv_'+n], n, 'cloth')


def build_head():
    # 鉢巻き（白）と、その下の焦茶の紐
    zc = lambda y: 862.+2*(y+88)/124; q, t = ringpath(0.); q = q+nz(q-A([0, -26.]))*np.interp(np.abs(t-.5), [0, .17, .30, .5], [1.2, 2., 6.5, 6.5])[:, None]; w = np.interp(np.abs(t-.5), [0, .18, .5], [3.8, 4.6, 6.]); Z = np.linspace(-1, 1, 4); P = np.stack([np.c_[q+nz(q-A([0, -26.]))*(1.2*(1-v*v)), zc(q[:, 1])+v*w] for v in Z], 1); V, F, U = grid(P); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, :2]*(V[F].mean(1)[:, :2]-A([0, -26.]))).sum() > 0 else F[:, ::-1]; put('hachi', V, F, U, (420, 44), mat='sash', w='head')
    q, t = ringpath(1.6); C = np.c_[q, zc(q[:, 1])-7.2]; V, F, U, L = tube(C[8:-8], 2.0, 6); put('kao_h', V, F, U, (24, 160), mat='cordd', tex='extra', w='head', share='cordd', rep=L/60)
    KY = float(ringpath(6.)[0][0, 1]); KZ = float(zc(KY))
    v, f, u = lathe([(.1, -8), (4.6, -7.4), (6.2, -3), (5.6, 0), (6.2, 3), (4.6, 7.4), (.1, 8)], 10, (0, KY+2, KZ), (0.12, .1, 1)); put('hachi_k', v, f, u, (50, 40), mat='sash', w='head')
    for i, (a, b) in enumerate((([(-1, 49, 855), (5, 56, 838), (12, 61, 820), (16, 62, 802)], [(3, 49, 856), (13, 56, 840), (20, 60, 824), (22, 60, 811)]), ([(-3, 49, 856), (-11, 56, 840), (-17, 61, 822), (-21, 62, 808)], [(1, 49, 855), (-3, 56, 837), (-9, 61, 818), (-12, 62, 796)]))):
        a, b = [[(x_, y_-47+KY, z_-856+KZ) for x_, y_, z_ in c_] for c_ in (a, b)]
        band(f'hachi_t{i}', a, b, (40, 130), mat='sash', n=10, w='hair', across=3, bulge=1.)
        Pa, Pb = spline(a, 10)[0], spline(b, 10)[0]; V, F, U = grid(np.stack([Pa, Pb])+[0, -1.5, 0], flip=False); F = out(V, F, 1)[:, ::-1]; put(f'hachi_t{i}b', V, F, U, (20, 40), mat='sash', w='hair')


def borrow(f, *a, **o):
    """ナナシの部品作りを呼び、できた部品を受け取る"""
    import nanashi_shape as N; k = list(N.PARTS); N.PARTS.clear(); f(N)(*a, **o); r = list(N.PARTS); N.PARTS[:] = k; return r


def build_hair():
    for p in borrow(lambda N: N.build_hair, loose=True):
        if p['w'] == 'loose':      # 襟と縄の外へ垂らす
            V = p['V']; k = ss(-V[:, 2], -806, -758); b = np.clip((V[:, 1]+4)/24, 0, 1); V[:, 1] += k*b*(24+.12*np.clip(760-V[:, 2], 0, 60)); V[:, 0] *= 1+.10*k*(1-b)
        PARTS.append(p)


def body():
    PARTS.clear(); build_torso(); build_under(); build_collar(); build_sleeves(); build_obi(); build_hakama(); common(); build_head(); build_hair(); return PARTS


# ---------------------------------------------------------------- 足元
def build_feet():
    """足の形はナナシと同じ。足袋は白、鼻緒は黒、紐は茶"""
    for p in borrow(lambda N: N.build_feet):
        if p['name'] in ('tabi', 'tabi_R'): p['dec'] = 950
        if p['name'] == 'hanao': p.update(mat='black', share='black')
        PARTS.append(p)


def legs():
    """袴の中のすねと膝。足を高く上げた時に、裾から見える"""
    import body_base as B
    V, F, *_ = B.rig(); f = np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]; q = V[f]; f = f[(q[..., 0].min(1) > 2) & (q[..., 0].max(1) < 126) & (q[..., 2].min(1) > 82) & (q[..., 2].max(1) < 322)]; u, i = np.unique(f, return_inverse=True); V = V[u]; f = i.reshape(-1, 3); c = B.J['ShinL']
    V[:, :2] = c[:2]+(V[:, :2]-c[:2])*(1-.42*ss(V[:, 2], 262, 318))[:, None]      # 膝から上は細くして、袴の外へ出さない
    a = np.arctan2(V[:, 0]-np.interp(V[:, 2], [60, c[2]], [86, c[0]]), -(V[:, 1]-np.interp(V[:, 2], [60, c[2]], [10, c[1]+10]))); put('ashi', V, f, np.c_[np.abs(a)/np.pi, 1-(V[:, 2]-80)/245], (110, 260), mat='leg', w='leg', mir=True, share='ashi', dec=2200)
    # 袖の中の前腕。手首の肌の少し先から、肘の上まで
    V, F, *_ = B.rig(); f = np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]; q = V[f]; e, h = B.J['ForearmL'], B.J['HandL']; ax = nz(h-e); s = (q-e) @ ax; f = f[(q[..., 0].min(1) > 90) & (s.min(1) > -34) & (q[..., 2].min(1) > 478)]; u, i = np.unique(f, return_inverse=True); V = V[u]; f = i.reshape(-1, 3); s = (V-e) @ ax; r = V-e-s[:, None]*ax; V = V-nz(r)*(1.*ss(V[:, 2], 520, 505))[:, None]
    a = np.arctan2(r[:, 0], -r[:, 1]); put('ude', sheet(V, 1), f, np.c_[np.abs(a)/np.pi, (s+36)/130], (90, 130), mat='arm', w='leg', mir=True, share='ude', dec=1100)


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
    bk = lambda x, z: (x, float(torso(A(float(x)), A(float(z)), 1))+7.5, z)
    P = [bk(0, 719), bk(18, 721), bk(36, 731), bk(54, 749), (67, 12, 764), (66, -20, 758), f(441, 233, 7), f(430, 262, 8), f(410, 281, 9), f(383, 288, 9), f(356, 281, 9), f(336, 262, 8), f(325, 233, 7), (-66, -20, 758), (-67, 12, 764), bk(-54, 749), bk(-36, 731), bk(-18, 721), bk(0, 719)]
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
    e = ss(yy, np.interp(np.abs(XX), [0, 17, 45, 69], [690, 700, 722, 738])[...], np.interp(np.abs(XX), [0, 17, 45, 69], [680, 688, 700, 712])[...]) if False else np.clip((np.interp(np.abs(XX), [0, 17, 45, 69], [698, 702, 722, 738])-yy)/16, 0, 1); ear = np.interp(yy, [660, 672, 700, 740], [5, 12, 26, 34])*np.sqrt(np.clip(1-((np.abs(XX)-45)/27)**2*np.interp(yy, [662, 700], [3, 1]), .05, 1)); D = D*(1-e)+ear*e
    red = np.clip(1-((np.abs(XX)-45+(yy-700)*.06)/np.interp(yy, [672, 720], [3, 14]))**2, 0, 1)*np.clip((yy-670)/8, 0, 1)*np.clip((722-yy)/10, 0, 1); D = D-6*red*e
    P = np.stack([XX, D, (815-yy)], -1); uv = lambda V: np.c_[V[:, 0]/150+.5, (V[:, 2]+64)/222]; parts = []; V, F, U = grid(P); parts.append((V, F[:, ::-1], uv(V), 'men'))
    c = A([0, 0, 40.]); Q = P.copy(); Q[..., :] = P-np.stack([XX*.03, 4+0*D, np.clip(P[..., 2], -60, 60)*.03], -1); eb = -9*np.sqrt(np.clip(1-((np.abs(XX)-45)/24)**2, 0, 1))*np.clip((yy-662)/46, 0, 1)**.7; Q[..., 1] = Q[..., 1]*(1-e)+np.minimum(eb, D-3)*e; V, F, U = grid(Q); parts.append((V, F, U, 'men_in'))      # 耳の裏は、丸くふさぐ
    L = np.concatenate([P[:, 0], P[-1, 1:], P[::-1, -1][1:], P[0, ::-1][1:]]); L2 = np.concatenate([Q[:, 0], Q[-1, 1:], Q[::-1, -1][1:], Q[0, ::-1][1:]]); V, F, U = grid(np.stack([L, L2], 1)); parts.append((V, F, U*.02+.5, 'men_in'))
    s = .512; a = np.radians(20); f = A([np.cos(a), np.sin(a), .06]); f = nz(f); r = nz(np.cross([0, 0, 1.], f)); up = np.cross(f, r); M_ = np.stack([r, f, up]); c = A([40, 5, 841.])
    for V, F, uv_, mt in parts:
        W = (V*s) @ M_+c; put(mt, W, F, uv_, (700, 1036) if mt == 'men' else (64, 64), mat=mt, tex='extra', w='head', share=mt)
    # 面の紐：左右の穴から鉢巻きへ
    for q in ([(45, -44, 858), (51, -36, 860), (56, -30, 861), (58, -26, 859), (55, -25, 856)],): V, F, U, L = tube(spline(q, 8)[0], 2., 6); put('men_h', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='cord', rep=L/60)


def extra(): neck_rope(); back_ropes(); cuff_cords(); mask()
def everything(): body(); build_feet(); legs(); extra(); return PARTS
