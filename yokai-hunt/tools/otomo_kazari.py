"""お供の飾り：渡した思い出の品を、小さくして身に着ける。品の形と色は、ユーザーの絵（art/rbx/ui/items8.png）から。
部品は (角度 u, 流れ v) の格子で作り、同じ格子で絵も描く。一つの絵（1024x1024、横4・縦2の区画）を二匹で分け合う。
python tools/otomo_kazari.py → art/tex/kazari_{color.jpg,normal.png,rough.png}。形は mob_rig.py が extra(n, 点) で呼ぶ"""
import os, numpy as np
A = np.array; TAU = 2*np.pi; nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
ITEM = dict(mamedanuki=('nigiri', 'koma', 'netsuke', 'matsu'), nekomata=('suzu', 'temari', 'chawan', 'niboshi'))      # 並びは shared/Ido.luau と同じ
# 下げる所：骨の名、親、つけ根、先（mob_motion の揺れにも使う）
HANG = dict(mamedanuki=dict(KzKoma=('Hips', (-107, -121, 444), (-128, -146, 384)), KzOno=('Hips', (-30, 186, 466), (-34, 214, 400)), KzMatsu=('Chest', (0, -150, 640), (0, -162, 590))),
            nekomata=dict(KzSuzu=('Neck', (52, -238, 424), (60, -256, 396)), KzMari=('Neck', (-52, -238, 424), (-60, -256, 394)), KzWan=('Chest', (100, -14, 400), (118, -14, 350)), KzFukuro=('Chest', (-100, -14, 400), (-118, -14, 350))))
sp = lambda c, p: np.sign(c)*np.abs(c)**p
_r = np.random.default_rng(4); _V = None


def noise(p):
    global _V
    from scipy import ndimage as ndi
    if _V is None: _V = ndi.gaussian_filter(np.random.default_rng(4).standard_normal((64, 64, 64)), 1., mode='wrap'); _V /= _V.std()
    return ndi.map_coordinates(_V, np.moveaxis(np.asarray(p) % 64, -1, 0), order=1, mode='grid-wrap')


# ---------- 格子の部品：(点 [nu+1, nv, 3], 塗り f(p, u, v) → (色 BGR, 高さ, 粗さ)) ----------
def lathe(prof, nu=28, sx=1., sy=1., pw=1., d=None):
    """prof: (半径, 高さ) の列。d(u, v) → 半径の倍率"""
    u = np.linspace(0, TAU, nu+1); r = A([q[0] for q in prof], float); z = A([q[1] for q in prof], float); c, s = sp(np.cos(u), pw), sp(np.sin(u), pw); R = r[None]*np.ones((nu+1, 1))
    if d is not None: k = d(u[:, None], np.linspace(0, 1, len(r))[None]); k[-1] = k[0]; R = R*k
    return np.stack([R*sx*c[:, None], R*sy*s[:, None], np.broadcast_to(z, R.shape)], 2)


def tube(P, r, nu=7, tw=0., m=None):
    """線に沿った管"""
    P = A(P, float)
    if m: from scipy.interpolate import CubicSpline as CS; t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; r = np.interp(np.linspace(0, t[-1], m), t, np.broadcast_to(r, len(P))); P = CS(t, P)(np.linspace(0, t[-1], m))
    T = nz(np.gradient(P, axis=0)); n = nz(np.cross(T[0], [.31, .52, .79])); o = []; r = np.broadcast_to(r, len(P)); u = np.linspace(0, TAU, nu+1)
    for p, t, q in zip(P, T, r): n = nz(n-t*(n@t)); b = np.cross(t, n); o.append(p+q*(np.cos(u)[:, None]*n+np.sin(u)[:, None]*b))
    return np.stack(o, 1)


wood = lambda base, s=1.: lambda p, u, v: (A(base)*(.92+.13*noise(p*[.9, .9, .10]*s)+.10*noise(p*[2.2, 2.2, .22]*s)-.10*(noise(p*.35)))[..., None], .5*noise(p*[1.6, 1.6, .16]*s), .72)
ito = lambda base, k=26, len_=1.: lambda p, u, v: (A(base)*(.72+.34*np.abs(np.sin((v*k+u)*np.pi)))[..., None], 1.4*np.abs(np.sin((v*k+u)*np.pi)), .9)


def brass(p, u, v): g = noise(p*.35); q = noise(p*1.1); return A([64, 112, 142])*(.82+.10*g+.07*q)[..., None]+A([26, 10, -26])*np.clip(g*.5, 0, 1)[..., None], .15*q, .42+.12*np.clip(g, -1, 1)


def nigiri():
    """竹皮の包み。まん中が原点、広い面が手前（-y）"""
    n = 40; t = np.linspace(-np.pi/2, np.pi/2, 17); prof = [(max(0., np.cos(a))**.34, 23*np.sin(a)/abs(np.sin(a) or 1)*abs(np.sin(a))**.62) for a in t]
    B = lathe(prof, n, 34, 16, .42)

    def bark(p, u, v): x = p[..., 0]; s = noise(np.stack([x*.12+3, p[..., 1]*.2, p[..., 2]*1.3], -1)); k = noise(np.stack([x*.25, p[..., 1]*.3, p[..., 2]*.9+9], -1)); fold = np.exp(-((p[..., 2]-6-x*.35)/1.1)**2)*(p[..., 1] < 0); return A([104, 158, 198])*(.95+.12*s)[..., None]*(1-.55*np.clip(k-1.05, 0, 1))[..., None]*(1-.5*fold)[..., None], .8*s-3*fold, .66
    ring = lambda ax, h: [((34+1.6)*sp(np.cos(a), .42)*q, (16+1.8)*sp(np.sin(a), .42)*q, h) if ax else (h, (16+1.8)*sp(np.cos(a), .5), (23+1.8)*sp(np.sin(a), .5)) for a in np.linspace(0, TAU, 33) for q in (1.,)]
    K = A([92, 132, 164]); y = -19.5; o = [(B, bark, 5), (tube(ring(1, 0), 1.7, 6), ito(K, 40), 1), (tube(ring(0, 0), 1.7, 6), ito(K, 34), 1)]
    for s in (1, -1): o.append((tube([(0, y, 0), (s*7, y-3, 6), (s*15, y-2, 6), (s*15, y-1, 0), (s*7, y-2, -1), (0, y, 0)], 1.5, 6, m=18), ito(K, 14), 1)); o.append((tube([(0, y, 0), (s*6, y-2, -7), (s*12, y-1, -14)], (1.5, 1.5, 1.2), 6, m=9), ito(K, 10), 1))
    o.append((lathe([(0, 3), (2.6, 2), (3.2, 0), (2.6, -2), (0, -3)], 8)+[0, y-1, 0], ito(K, 3), 1)); return o


def koma():
    """木の独楽。つけ根から紐で下がる"""
    prof = [(0, -16), (4, -16), (4.6, -18), (4.4, -30), (6, -33), (17, -34.5), (24, -36), (26, -38.5), (26, -46), (24.5, -48.5), (18, -56), (10, -63), (5.5, -66.5), (5, -71), (3, -75), (0, -76)]
    w = wood((62, 98, 142))

    def f(p, u, v): c, h, r = w(p, u, v); R = np.hypot(p[..., 0], p[..., 1]); z = p[..., 2]; g = (np.cos(R*1.15) > .82)*(z > -37)*(R > 6)+(np.abs(z+42) < .8)*(R > 20); crack = np.exp(-((u-.31)/.004)**2)*(z < -36)*(z > -58); return c*(1-.42*g-.6*crack)[..., None]*(1.06-.16*(z < -48))[..., None], h-2*g-4*crack, .55
    return [(lathe(prof, 30), f, 5), (tube([(0, 0, 3), (1, 0, -8), (0, 0, -17), (4.4, 0, -21), (0, 4.8, -22.5), (-4.8, 0, -22), (0, -5, -21.5), (4.6, 1, -20.5)], 1.5, 6, m=26), ito((92, 128, 152), 24), 1)]


def netsuke():
    """手斧の根付。柄の端の穴から紐、刃は下"""
    x = np.linspace(0, 1, 15); H = lathe([(0, 0), (4, -.6), (5.6, -3), (5.4, -10), (4.6, -22), (4.3, -38), (4.6, -54), (5, -64), (4.6, -67), (0, -68)], 14, 1.15, .8); H[..., 0] += 3.5*np.sin((-H[..., 2])/68*np.pi)
    # 斧の頭：峰から刃へ、薄く広がる
    S = [(-11, 0, 0), (-11, 7.5, 5.2), (-10, 8.5, 6), (2, 9, 6.4), (8, 9.5, 5.6), (16, 12, 4), (25, 16, 2.2), (32, 19, .9), (33.5, 19.5, .3), (33.5, 0, 0)]; u = np.linspace(0, TAU, 21); q = np.stack([np.stack([np.full(21, a), t*sp(np.sin(u), .45), b*sp(np.cos(u), .45)-(max(0, a-6)/27)**1.5*5], 1) for a, b, t in S], 1); q[..., 2] -= 57
    iron = lambda p, u, v: (A([58, 78, 104])*(.86+.12*noise(p*.8)+.08*noise(p*[.3, 1, 2.4]))[..., None]*(1+.45*np.clip((p[..., 0]-25)/8, 0, 1))[..., None]-0*u[..., None], .35*noise(p*.8), .5)
    w = wood((54, 88, 130)); bite = lambda p, u, v: (lambda c, h, r: (c*(1-.45*((np.abs(p[..., 2]+14) < 4) & (np.cos(p[..., 2]*2.4) > .5) & (p[..., 1] < 0)))[..., None], h-3*((np.abs(p[..., 2]+14) < 4) & (np.cos(p[..., 2]*2.4) > .5) & (p[..., 1] < 0)), r))(*w(p, u, v))      # 小さな歯の跡
    return [(H, bite, 3), (q, iron, 3), (tube([(0, 0, 14), (1, -1, 7), (3, -5.4, 0), (4, -4.8, -4), (0, 0, -6), (-3, 5, -3), (-2, 3, 3), (0, 0, 9)], 1.4, 6, m=22), ito((92, 128, 152), 20), 1)]


def matsu(cone_only=True):
    """松ぼっくり。かさが、らせんに重なる"""
    nu, nv = 56, 44; k, rows = 8, 8; t = np.linspace(0, 1, nv); R = 21*np.interp(t, (0, .06, .22, .5, .8, .95, 1), (0, .42, .86, 1, .72, .34, 0)); z = -8-46*t; P = lathe(list(zip(R, z)), nu)
    u = np.linspace(0, TAU, nu+1)[:, None]; v = t[None]*rows; i = np.floor(v); f = v-i; g = np.abs(np.cos((u*k+i*np.pi)/2)); lift = g**.8*np.where(f < .82, f/.82, (1-f)/.18)
    P[..., :2] *= (1+.42*lift*np.minimum(1, np.minimum(t/.1, (1-t)/.12))-.16)[..., None]; P[..., 2] += (6*lift*(t > .02)*(t < .98))

    def f_(p, u, v): q = v*rows; i = np.floor(q); f = q-i; g = np.abs(np.cos((u*TAU*k+i*np.pi)/2)); e = np.clip(g**.8*f*1.25, 0, 1); c = A([44, 66, 92])*(.34+.75*e)[..., None]+A([52, 62, 66])*np.clip(e-.72, 0, 1)[..., None]*1.6; return c*(.94+.12*noise(p*1.1))[..., None], 4*e, .82
    return [(P, f_, 5), (lathe([(0, -4), (2.6, -5), (3.4, -9), (4.5, -12), (0, -13)], 10), wood((52, 80, 112)), 1), (tube([(0, 0, 9), (.6, 0, 0), (0, 0, -7)], 1.6, 6, m=8), ito((92, 128, 152), 9), 1)]


def suzu():
    """鈴と、朱い紐の房"""
    r = 15.; a = np.linspace(0, np.pi, 19); prof = [(r*np.sin(q)*(1+.10*np.exp(-((q-np.pi*.50)/.055)**2)), -r-5+r*np.cos(q)*.97) for q in a]

    def f(p, u, v): c, h, k = brass(p, u, v); z = p[..., 2]+r+5; slit = (np.abs(p[..., 0]) < 1.1) & (z < -2.5); hole = np.hypot(p[..., 0], z+3.6) < 2.6; s = (slit | hole) & (np.abs(p[..., 1]) > 1); return np.where(s[..., None], A([10., 14, 16]), c*(1-.35*np.exp(-((np.abs(z)-1.9)/.5)**2))[..., None]), h-5*s, np.where(s, .95, k)
    red = (34, 36, 158); o = [(lathe(prof, 28), f, 5), (tube([(-3, 0, -6), (-3.2, 0, -1.5), (0, 0, 1), (3.2, 0, -1.5), (3, 0, -6)], 1.3, 6, m=13), brass, 1), (tube([(0, 0, 4), (1.5, -2, 1), (6, -4, -2), (10, -6, -9), (12, -7, -16)], 1.5, 6, m=16), ito(red, 16), 1), (lathe([(0, 2.6), (2.4, 1.8), (3, 0), (2.4, -1.8), (0, -2.6)], 10)+[12, -7, -17], ito(red, 4), 1)]
    T = lathe([(0, 1), (2.4, .4), (2.8, -2), (2.3, -4), (3.4, -9), (4.4, -17), (4.8, -22), (0, -21)], 20, d=lambda u, v: 1+.16*np.sin(u*10)*np.clip((v-.45)*4, 0, 1))+[12, -7, -18.5]; o.append((T, lambda p, u, v: (A(red)*(.62+.42*np.abs(np.sin(u*np.pi*20)))[..., None], 1.5*np.abs(np.sin(u*np.pi*20)), .92), 2)); return o


def temari():
    """色糸の手鞠。八方の菱"""
    r = 16.; a = np.linspace(0, np.pi, 17); prof = [(r*np.sin(q), -r-3+r*np.cos(q)) for q in a]

    def f(p, u, v):
        q = nz(p-[0, 0, -r-3]); c_, s_ = np.cos(.5), np.sin(.5); q = np.stack([q[..., 0]*c_-q[..., 1]*s_, q[..., 0]*s_+q[..., 1]*c_, q[..., 2]], -1); a = np.sort(np.abs(q), -1); e = np.minimum(a[..., 0], (a[..., 2]-a[..., 1])*.8); star = a[..., 1]-a[..., 0]; th = .9+.16*np.sin((a[..., 2]*3+a[..., 1])*46)
        red, blue, cream = A([58, 52, 164.]), A([104, 74, 52.]), A([150, 188, 210.]); c = np.where((star > .40)[..., None], red, np.where((a[..., 2] > .93)[..., None], cream, blue)); c = np.where((np.abs(star-.40) < .05)[..., None], cream, c); c = np.where((e < .030)[..., None], cream*1.04, c); return c*th[..., None], 1.2*np.sin((a[..., 2]*3+a[..., 1])*46), .8
    return [(lathe(prof, 26), f, 6), (tube([(0, 0, 4), (.6, 0, 0), (0, 0, -4)], 1.4, 6, m=7), ito((40, 40, 150), 8), 1)]


def chawan():
    """欠けた小さな茶碗。底を外（-y）へ向けて、紐で背負う"""
    prof = [(0, -23), (9, -23), (10, -22), (10, -18.5), (11, -18), (17, -14), (22, -7), (24.5, 0), (25.5, 7), (25.2, 8.4), (24, 8), (22.5, 1), (19, -8), (12, -13.5), (0, -15)]
    B = lathe(prof, 34); u = np.arctan2(B[..., 1], B[..., 0]); up = np.clip((B[..., 2]-1)/7, 0, 1)
    for a, w, d in ((.7, .16, 5.), (-2.2, .09, 3.)): B[..., 2] -= d*np.exp(-((u-a)/w)**2)*up      # 欠け

    def f(p, u, v): z = p[..., 2]; g = noise(p*.22); s = noise(p*[.12, .12, 1.4]); foot = (z < -17.5) & (v < .5); c = A([134, 158, 168])*(.94+.08*g+.07*s)[..., None]; c = np.where((g > .7)[..., None], c*A([.86, .92, .98]), c); a = np.arctan2(p[..., 1], p[..., 0]); crack = np.exp(-((a-.7-.05*np.sin(z*.9))/.022)**2)*(z > -9); rim = np.exp(-((z-8)/1.)**2)*.35; c = np.where(foot[..., None], A([84, 112, 134.])*(.9+.1*s)[..., None], c); return c*(1-.6*crack-rim)[..., None], .5*s-3*crack, np.where(foot, .85, .38)
    B = np.stack([B[..., 0], B[..., 2], -B[..., 1]], -1); g = lambda p, u, v: f(np.stack([p[..., 0], -p[..., 2], p[..., 1]], -1), u, v); K = (92, 128, 152); o = [(B, g, 6)]
    for a in (.5, 2.07): d = A([np.cos(a), 0, np.sin(a)]); L = [(-27, 9), (-26, 2), (-23.5, -7), (-18, -15), (-11, -20.5), (-9, -24.6), (0, -25), (9, -24.6), (11, -20.5), (18, -15), (23.5, -7), (26, 2), (27, 9)]; o.append((tube([d*(x*1.03)+[0, y*1.03, 0] for x, y in L], 1.5, 6, m=30), ito(K, 30), 1))
    return o


def niboshi():
    """煮干しの袋。口を絞り、魚の頭がのぞく"""
    prof = [(0, -30), (12, -30), (17, -28.5), (19, -24), (19, -14), (17, -4), (13, 4), (8.6, 9), (8.2, 11), (10, 14), (13.4, 20), (13.8, 21), (12, 19), (7, 13), (0, 12)]
    w = lambda u, v: 1+.06*np.sin(u*9+1)*np.clip((v-.25)*3, 0, 1)+.10*np.sin(u*7)*np.clip((v-.62)*6, 0, 1)
    cloth = lambda p, u, v: (A([104, 136, 158])*(.9+.10*np.sin(u*TAU*46)*np.sin(p[..., 2]*3.6)+.09*noise(p*.4))[..., None]*(1-.5*np.exp(-((p[..., 2]-10)/2.4)**2)-.45*(v > .84))[..., None], np.sin(u*TAU*46)*np.sin(p[..., 2]*3.6), .94)
    o = [(lathe(prof, 32, 1.05, .66, .8, d=w), cloth, 5), (tube([((9.6+.6*np.sin(a*4))*np.cos(a), 6.8*np.sin(a), 10+.6*np.sin(a*2)) for a in np.linspace(0, TAU*2, 41)], 1.4, 6), ito((92, 128, 152), 40), 1)]
    for s in (1, -1): o.append((tube([(s*9, -3, 10), (s*15, -6, 8), (s*18, -7, 0), (s*19, -7, -7)], (1.3, 1.3, 1.3, 2.4), 6, m=12), ito((92, 128, 152), 12), 1))

    def fish(p, u, v): e = np.exp(-(((v-.80)/.022)**2+((np.abs(((u*2) % 1)-.5))/.10)**2)); c = A([150, 146, 132])*(.72+.5*np.abs(np.sin(u*TAU)))[..., None]*(.9+.12*noise(p*1.3))[..., None]; return c*(1-.9*e)[..., None]*(1-.35*np.exp(-((v-.70)/.012)**2))[..., None], noise(p*1.5)*.4, .34
    for x, y, l, t in ((-5, 1, 36, -.22), (1.5, -2, 39, .04), (6.5, 1, 34, .30)):
        F = lathe([(0, 0), (2.2, .10*l), (3.3, .4*l), (3.5, .68*l), (3., .82*l), (1.7, .95*l), (0, l)], 10, 1., .6); c, s = np.cos(t), np.sin(t); F = np.stack([F[..., 0]*c+F[..., 2]*s, F[..., 1], -F[..., 0]*s+F[..., 2]*c], -1); o.append((F+[x*.6, y, -4], fish, 1))
    return o


MAKE = dict(nigiri=nigiri, koma=koma, netsuke=netsuke, matsu=matsu, suzu=suzu, temari=temari, chawan=chawan, niboshi=niboshi); ORDER = [k for v in ITEM.values() for k in v]; S = 1024
HIMO = {'matsu': 1, 'suzu': 0, 'chawan': 1, 'niboshi': 0}      # 体に巻く紐がある品


def rects(k, parts):
    """区画（256x512）の中を、部品の大事さで縦に割る。最後の 26px は体に巻く紐"""
    i = ORDER.index(k); x0, y0 = i % 4*256, i//4*512; tot = sum(q[2] for q in parts); y = 0.; o = []
    for q in parts: h = 484*q[2]/tot; o.append((x0+2, y0+y+2, 252, h-4)); y += h
    return o, (x0+2, y0+488, 252, 20)


def grid(P, R):
    """格子 → 点・面・絵の座標。面は外向き"""
    a, b = P.shape[:2]; V = P.reshape(-1, 3); u, v = np.meshgrid(np.linspace(0, 1, a), np.linspace(0, 1, b), indexing='ij'); U = np.stack([(R[0]+u*R[2])/S, 1-(R[1]+v*R[3])/S], -1).reshape(-1, 2); i, j = np.meshgrid(np.arange(a-1), np.arange(b-1), indexing='ij'); q = (i*b+j).ravel(); F = np.r_[np.c_[q, q+b, q+b+1], np.c_[q, q+b+1, q+1]]
    ar = np.linalg.norm(np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]), axis=1); F = F[ar > 1e-5]; T = V[F]; vol = np.einsum('ij,ij->i', T[:, 0]-V.mean(0), np.cross(T[:, 1]-V.mean(0), T[:, 2]-V.mean(0))).sum(); return V, F if vol > 0 else F[:, ::-1], U


def ring(n, pts):
    """体に巻く紐の道。n: 豆狸は首飾り、猫又は胴"""
    a = np.linspace(0, TAU, 73)[:-1]; o = []
    def far(q, d, u, w): return next(np.sort(q[k] @ d) for g in (9, 15, 24, 40, 70) for k in [(np.abs(q @ u) < g) & (np.abs(q @ w) < g) & (q @ d > 0)] if k.sum() > 5)
    for t in a:
        if n == 'mamedanuki': f = (1-np.cos(t))/2; d = A([np.sin(t), -np.cos(t), 0]); c = A([0, 14, np.interp(np.degrees(min(t, TAU-t)), (0, 25, 60, 100, 180), (646, 664, 706, 736, 762))]); r = far(pts-c, d, A([0, 0, 1.]), A([d[1], -d[0], 0]))[-1]+3.2
        else: d = A([np.sin(t), 0, -np.cos(t)]); c = A([0, -14, 370.]); r = far(pts-c, d, A([0, 1., 0]), A([d[2], 0, -d[0]]))[-1]+4.5
        o.append(c+d*r)
    from scipy import ndimage as ndi; o = ndi.gaussian_filter1d(A(o), 1.4, axis=0, mode='wrap'); return np.r_[o, o[:1]]


def frame_(h, tip, side=None):
    """下げる向き：z は先と逆、手前（-y）は体の外"""
    z = nz(A(h, float)-tip); o = A([tip[0]-h[0], tip[1]-h[1], 0.]); o = o if side is None else A(side, float); y = -nz(o-z*(o@z)); return np.stack([np.cross(y, z), y, z], 1)


def extra(n, pts, near=None):
    """[(部品名, 頂点px, 面, 絵の座標, {骨: 重み})]。pts: 体の点、near(点) → {骨: 重み}（体に巻く紐は、下の体と同じに動く）"""
    o = []; H = HANG[n]
    PUT = dict(nigiri=None, koma='KzKoma', netsuke='KzOno', matsu='KzMatsu', suzu='KzSuzu', temari='KzMari', chawan='KzWan', niboshi='KzFukuro')
    for i, k in enumerate(ITEM[n]):
        parts = MAKE[k](); R, RH = rects(k, parts); V, F, U, W, b = [], [], [], {}, 0; bone = PUT[k]
        if bone is None: M = frame_((-158, 34, 500), (-168, 36, 440), (-1, .12, 0)); at = A([-179, 38, 442.])
        else:
            h, tip = A(H[bone][1], float), A(H[bone][2], float); M = frame_(h, tip, (0, -1, 0) if k == 'matsu' else (np.sign(h[0]), 0, 0) if k in ('chawan', 'niboshi') else None); at = h
            if k == 'chawan': at = h+M @ A([0, -4, -26.])
            if k == 'niboshi': at = h+M @ A([0, -9, -20.])
        W_ = []
        for (P, f, s), r in zip(parts, R): v, q, u = grid(P*(1.28 if n == 'mamedanuki' else 1.) @ M.T+at, r); V.append(v); F.append(q+b); U.append(u); b += len(v); W_.append(near(v*0+at) if bone is None else {bone: np.ones(len(v))})
        m_ = b
        if HIMO.get(k): v, q, u = grid(tube(ring(n, pts), 2.6 if n == 'mamedanuki' else 2.2, 6), RH); V.append(v); F.append(q+b); U.append(u); W_.append(near(v)); b += len(v)
        V = np.concatenate(V); m = 0
        for w in W_:
            L = len(next(iter(w.values())))
            for x, y in w.items(): W.setdefault(x, np.zeros(len(V)))[m:m+L] = y
            m += L
        if k == 'matsu': c = ring(n, pts)[0]; V[:m_] += c+[0, -1, -5]-h      # 首飾りの、いちばん下に付ける
        o.append((f'K{i+1}', V, np.concatenate(F), np.concatenate(U), W)); print(k, len(o[-1][2]), '面')
    return o


def paint():
    import cv2; from scipy import ndimage as ndi
    C = np.zeros((S, S, 3), np.float32)+A([92, 128, 152.]); H_ = np.zeros((S, S), np.float32); Q = np.full((S, S), .8, np.float32)
    def put(P, f, r):
        x, y, w, h = r; x0, y0, x1, y1 = int(x)-2, int(np.floor(y))-2, int(x+w)+2, int(np.ceil(y+h))+2; X, Y = np.meshgrid(np.arange(x0, x1)+.5, np.arange(y0, y1)+.5); u, v = np.clip((X-x)/w, 0, 1), np.clip((Y-y)/h, 0, 1); a, b = P.shape[:2]; p = np.stack([ndi.map_coordinates(P[..., i], [u*(a-1), v*(b-1)], order=1) for i in range(3)], -1); c, g, k = f(p, u, v); s = np.s_[y0:y1, x0:x1]; C[s] = c; H_[s] = g; Q[s] = k
    for k in ORDER:
        parts = MAKE[k](); R, RH = rects(k, parts); [put(P, f, r) for (P, f, s), r in zip(parts, R)]; put(tube([(0, 0, 0), (0, 0, 1)], 1), ito((92, 128, 152), 1), RH); x, y, w, h = [int(q) for q in RH]; X, Y = np.meshgrid(np.arange(w), np.arange(h)); t = np.abs(np.sin((Y/h*46+X/w)*np.pi)); C[y:y+h, x:x+w] = A([92, 128, 152])*(.70+.34*t)[..., None]; H_[y:y+h, x:x+w] = t
    gx, gy = np.gradient(H_, axis=1), np.gradient(H_, axis=0); N = nz(np.stack([-gx*.55, gy*.55, np.ones_like(gx)], 2))*.5+.5; T = f'{os.path.dirname(os.path.dirname(os.path.abspath(__file__)))}/art/tex/kazari_'
    cv2.imwrite(T+'color.jpg', C.clip(0, 255), [1, 95]); cv2.imwrite(T+'normal.png', (N[..., ::-1]*255).clip(0, 255).astype(np.uint8)); cv2.imwrite(T+'rough.png', (Q*255).clip(0, 255).astype(np.uint8)); print(T)


if __name__ == '__main__': paint()
