"""陽子の形：制服・スカート・タイツ・靴・髪・組紐と鈴。寸法はすべて設計図（art/raw/yoko_sheet.jpg, yoko_head.jpg）の px から。
着せ替え：tex=body は服（上着・襟・スカート・タイツ・靴）、extra と hair は本人（顔・手・髪・組紐）。服を替える時は body の組だけ差し替える。
部品 = dict(name, V, F(三角), UV(0..1), mat, tex, wh(絵の大きさ px), w(重みの付け方))"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y, yoko_head as H
from kaihatsu_head import front, tris, ss
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator as PC
A = np.array; K, Q = Y.K, Y.Q; nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); PARTS = []


def quads(m, n, loop=False):
    i = np.arange(m*n).reshape(m, n); r = np.c_[i, i[:, :1]] if loop else i; q = np.stack([r[:-1, :-1], r[:-1, 1:], r[1:, 1:], r[1:, :-1]], 2).reshape(-1, 4); return np.r_[q[:, [0, 1, 2]], q[:, [0, 2, 3]]]


def put(name, G, mat, wh, tex='body', face=None, keep=None, w=None, uv=None):
    """点の格子 (m, n, 3) を一枚の布にする。横が UV の u、縦が v。face: 表の向き（None=筒の外側, 'in'=内側, 向き=その方を表に）"""
    m, n = G.shape[:2]; F = quads(m, n); V = G.reshape(-1, 3).astype(float)
    c = V[F].mean(1); nn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); r = np.repeat(np.tile(np.arange(m-1), 2), n-1); ax = (G[:-1].mean(1)+G[1:].mean(1))/2; d = c-ax[r] if face is None or isinstance(face, str) else np.broadcast_to(A(face, float), c.shape); sg = (nn*d).sum()*(-1 if isinstance(face, str) else 1)
    if sg < 0: F = F[:, ::-1]
    if keep is not None: F = F[keep(c)]
    u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m)); U = np.stack([u, v], 2).reshape(-1, 2) if uv is None else uv.reshape(-1, 2)
    p = dict(name=name, V=V, F=F, UV=U, mat=mat, tex=tex, wh=wh, w=w or mat, gs=(m, n)); PARTS.append(p); return p


def mirror(p, name):
    q = {**p, 'name': name, 'V': p['V']*[-1, 1, 1], 'F': p['F'][:, ::-1], 'UV': p['UV'].copy(), 'mir': p['name']}; PARTS.append(q); return q


def table(rows): T = A(rows, float); T = T[np.argsort(T[:, 0])]; return lambda y: np.stack([PC(T[:, 0], T[:, i])(np.clip(y, T[0, 0], T[-1, 0])) for i in range(1, T.shape[1])], -1)
def ring(a, w, yf, yb, e): s, c = np.sin(a), np.cos(a); p = lambda v: np.sign(v)*np.abs(v)**(2/e); yc = (yf+yb)/2; return w*p(s), yc-(yb-yf)/2*p(c)      # a=0 が前、π/2 が本人の左


def tube(P, r, n=10, ell=None, up=(0, 1., 0), twist=0.):
    """道に沿った筒。r は半径の並び、ell は（横, 縦）の倍率"""
    P = A(P, float); r = np.broadcast_to(r, len(P)); T = nz(np.gradient(P, axis=0)); u = nz(np.cross(T[0], up)) if abs(nz(T[0])@nz(A(up, float))) < .98 else A([1., 0, 0]); o = []; a = np.linspace(0, 2*np.pi, n+1)
    for i, (p, t) in enumerate(zip(P, T)): u = nz(u-t*(u@t)); v = np.cross(t, u); e = (1, 1) if ell is None else ell; o.append(p+r[i]*(np.cos(a)[:, None]*u*e[0]+np.sin(a)[:, None]*v*e[1]))
    return A(o)


def spline(P, n): P = A(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; f = PC(t/t[-1], P); from scipy.interpolate import CubicSpline as CS; return CS(t/t[-1], P)(np.linspace(0, 1, n))


class Solid:
    """服の外側：点を、布の面から決めた高さより内側へ入れない"""
    def __init__(s, ps): s.C, s.N = [], []; [s.add(p) for p in ps]; s.go()
    def add(s, p):
        V, F = p['V'], p['F']
        for w in ((1/3, 1/3, 1/3), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8)): s.C.append((V[F]*A(w)[None, :, None]).sum(1)); s.N.append(nz(np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])))
    def go(s):
        s.c, s.n = np.concatenate(s.C), np.concatenate(s.N); g = np.concatenate([np.full(len(c), i//4) for i, c in enumerate(s.C)]); bad = np.zeros(len(g), bool)      # ほかの部品の中に隠れた面は使わない
        for i in np.unique(g):
            for j in np.unique(g):
                if i == j: continue
                m = np.flatnonzero(g == i); o = np.flatnonzero(g == j); d, q = cKDTree(s.c[o]).query(s.c[m], k=5); h = ((s.c[m][:, None]-s.c[o][q])*s.n[o][q]).sum(2); bad[m] |= (h.max(1) < -.8) & (d[:, 0] < 45)
        s.c, s.n = s.c[~bad], s.n[~bad]; s.t = cKDTree(s.c); return s
    def push(s, P, off, soft=0.):
        S = P.shape; P = P.reshape(-1, 3).copy(); off = np.broadcast_to(np.asarray(off, float), S[:-1]).ravel() if np.ndim(off) else np.full(len(P), float(off))
        P0 = P.copy()
        for it in range(7):
            if soft and it: D = (P-P0).reshape(S); [np.copyto(D[1:-1, 1:-1], D[1:-1, 1:-1]*.4+.15*(D[:-2, 1:-1]+D[2:, 1:-1]+D[1:-1, :-2]+D[1:-1, 2:])) for _ in range(int(soft))]; P = P0+D.reshape(-1, 3)
            d, i = s.t.query(P, k=14); w = 1/(d+1.5)**2; w /= w.sum(1)[:, None]; n = nz((s.n[i]*w[..., None]).sum(1)); h = (((P[:, None]-s.c[i])*s.n[i]).sum(2)*w).sum(1); k = np.maximum(off-h, 0); k[d[:, 0] > 60] = 0; P += n*k[:, None]
        return P.reshape(S)


# ── 上着 ─────────────────────────────
TOR = table([(150.5, 19, 664, 688), (155, 22, 663, 691), (160, 26, 661, 696), (165, 33.5, 659, 701), (170, 43, 656, 705), (175, 51, 652, 708), (180, 56.5, 647.5, 711), (190, 60.3, 639, 715), (200, 60.3, 631.5, 718), (215, 58.2, 623, 719.5), (230, 56.8, 621, 719.5), (248, 54.8, 620.8, 718), (270, 52.4, 622, 715.5), (290, 51.6, 622.5, 715), (308, 52.8, 621.5, 717), (318, 53.8, 621, 718.5)])
def tor(a, y): w, f, b = np.moveaxis(TOR(y), -1, 0); return ring(a, w*K, Y.Y(f), Y.Y(b), 2.0+.08*ss(y, 160, 200))
def tfront(x, y, back=False):
    """上着の、前（後ろ）の面の y。x は px"""
    w, f, b = np.moveaxis(TOR(y), -1, 0); e = 2.0+.08*ss(y, 160, 200); t = np.clip(1-np.clip(np.abs(x)/w, 0, 1)**e, 0, 1)**(1/e); c = (f+b)/2; return Y.Y(c+(b-f)/2*t*(1 if back else -1))
VIN = lambda y: np.interp(y, [150, 178, 216], [24, 14.3, 0])      # 襟の内側の線（中心からの px）


def jacket():
    ys = np.r_[150.5, 153, 156, 159, 162, 165, 168, 171, 174.5, 178, 183, 189, 196, 204, 213, 223, 234, 246, 258, 270, 282, 294, 307, 318]; a = np.linspace(-np.pi, np.pi, 57); ya, aa = np.meshgrid(ys, a, indexing='ij'); x, y = tor(aa, ya); G = np.stack([x, y, Y.Z(ya)], 2)
    for d, z in ((-1.2, -1.5), (-5, 0), (-7, 30)): g = G[len(ys)-1].copy(); c = g.mean(0); g[:, :2] += nz(g[:, :2]-c[:2])*d; g[:, 2] += z; G = np.r_[G, g[None]]      # 裾の折り返し
    v = np.r_[np.linspace(0, .965, len(ys)), .975, .99, 1]; uv = np.stack(np.broadcast_arrays(np.linspace(0, 1, 57)[None], v[:, None]), 2)
    p = put('torso', G, 'sei', (980, 560), uv=uv, keep=lambda c: ~((c[:, 1] < 0) & (c[:, 2] > Y.Z(178)) & (np.abs(c[:, 0]) < (VIN(Y.GY-c[:, 2]/K)+3)*K)), w='torso')
    # 袖：中心 (x, z), 奥行きの中心, 幅の半分, 奥行きの半分
    S = A([(52.0, 712, 13.0, 19.2, 22.8), (60.5, 706, 14.1, 23.2, 26.0), (69.7, 697, 15.1, 24.9, 28.0), (81.8, 680.3, 16.3, 24.5, 27.9), (94.3, 658.8, 18.0, 23.8, 27.0), (107.1, 634.5, 19.7, 22.6, 26.1), (120.5, 610.5, 20.9, 22.2, 25.5), (127.9, 597.8, 21.1, 22.0, 25.3), (134.1, 586.8, 20.1, 22.1, 24.8), (140.9, 575.8, 18.8, 22.8, 25.0), (148.5, 562.8, 17.2, 23.6, 25.1), (159.1, 545.2, 14.5, 24.6, 25.6), (168.7, 527.6, 11.7, 24.8, 25.5), (176.3, 511.8, 9.0, 23.3, 23.9), (182.1, 499.4, 6.3, 19.9, 21.0), (186.0, 491.5, 4.8, 17.3, 18.6)], float)
    t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(S[:, :2], axis=0), axis=1))]; f = PC(t, S); T = np.r_[0, 5, 11, 18, 26, 35, 46, 58, 71, 84, 97, 109, 120, 129, 137, 144, 151, 158, 166, 175, 186, 198, 210, 222, 233, 243, t[-1]-3.5, t[-1]]; T = T[T <= t[-1]]; s = f(T); d = nz(np.gradient(s[:, :2], axis=0)); a = np.linspace(-np.pi, np.pi, 29); G = []
    for (x, z, y, rw, rd), (dx, dz), tt in zip(s, d, T): fl = 1+.045*np.cos(a*9)*ss(tt, t[-1]-34, t[-1]-6)+.02*np.sin(a*3+tt*.09)*ss(tt, 60, 90); G.append(np.stack([x-dz*np.sin(a)*rw*fl, y-np.cos(a)*rd*fl, z+dx*np.sin(a)*rw*fl], 1))
    sl = put('sleeve_L', A(G), 'sei', (560, 640), w='sleeve'); C = A([(184.5, 494.2, 4.8, 17.4, 18.6), (185.1, 493, 4.7, 18.8, 20.0), (192.5, 480.5, 3.8, 17.6, 19.3), (200.1, 467.5, 3, 16.4, 18.8), (199.9, 467.8, 3, 15.8, 18.2), (191.5, 482, 3.6, 16.4, 18.4), (189, 486.5, 3.9, 12.5, 14.5), (187.6, 489, 4.1, 5, 6)]); G = []      # 最後の二つは、袖口の奥のふた（無いと、手首との間から向こうが見える）
    for (x, z, y, rw, rd) in C: dx, dz = .515, -.857; G.append(np.stack([x-dz*np.sin(a)*rw, y-np.cos(a)*rd, z+dx*np.sin(a)*rw], 1))
    cu = put('cuff_L', A(G), 'cuff', (330, 110), w='sleeve', uv=np.stack(np.broadcast_arrays(np.linspace(0, 1, 29)[None], A([0, .05, .45, .9, .95, .985, .993, 1.])[:, None]), 2)); mirror(sl, 'sleeve_R'); mirror(cu, 'cuff_R'); return p, sl, PARTS[-2]


def collar(sol):
    """白い襟：内の線（首まわりと V）と外の線（肩の角、背の四角）の間に張る"""
    I = A([(0, 216.5, 626), (6.6, 198, 636), (13.6, 181, 650), (19.6, 168.5, 663), (23.2, 159, 675), (22.2, 154, 684), (15.8, 153.5, 690), (8.5, 155.5, 693), (0, 156, 694)], float); O = A([(0, 221, 623), (16, 211, 631), (33, 200.5, 641), (51, 186.5, 659), (62.5, 175.5, 682), (62.5, 177.5, 700), (60.5, 199, 717.5), (59, 220.5, 723.5), (0, 220.5, 726)], float)
    ti, to = np.arange(9.), np.arange(9.); fi, fo = PC(ti, I), PC(to, O); u = np.unique(np.r_[np.linspace(0, 4, 17), np.linspace(4, 6, 9), np.linspace(6, 7, 7), np.linspace(7, 8, 11)]); a, b = fi(u), fo(u); k = u > 7; b[k] = O[7]+(O[8]-O[7])*(u[k]-7)[:, None]; tv = [0, .12, .26, .42, .58, .74, .88, 1.]
    G = A([a*(1-t)+b*t for t in tv]); P = np.stack([G[..., 0]*K, Y.Y(G[..., 2]), Y.Z(G[..., 1])], 2); lift = A([1.8, 3.2, 3.6, 3.5, 3.4, 3.3, 3.2, 3.2])[:, None]*np.ones(len(u)); P = sol.push(P, lift, 3); rr = P[-1:].copy(); d, i = sol.t.query(rr.reshape(-1, 3)); rr = (rr.reshape(-1, 3)-sol.n[i]*3.4).reshape(rr.shape)
    P = np.r_[P, rr]; v = A(tv+[1.])*.97; v[-1] = 1; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff((P[4]), axis=0), axis=1))]; uu = L/L[-1]; uv = np.stack(np.broadcast_arrays(uu[None], v[:, None]), 2)
    p = put('collar_L', P, 'eri', (760, 250), uv=uv, w='collar', face=(.35, -.2, 1.)); mirror(p, 'collar_R'); g = P[:8].copy(); g[..., :2] *= .985; g[..., 2] -= 1.4; g[0, :, 2] += 1.2; g[-1] = P[7]; q = put('eriin_L', g, 'eriin', (200, 60), w='collar', face=(-.35, .2, -1.)); mirror(q, 'eriin_R'); return p


def leaf(c, w, y0, bul, n=9, back=3.):
    """垂れた布の一枚：中心の線 c[(x, y px)], 幅の半分 w[px], 前の面の y（u）。ふちを後ろへ丸める"""
    m = 15; t = np.linspace(0, 1, m); C = PC(np.linspace(0, 1, len(c)), A(c, float))(t); W = PC(np.linspace(0, 1, len(w)), A(w, float))(t); D = np.interp(t, np.linspace(0, 1, len(y0)), y0); T = nz(np.gradient(C, axis=0)); N = np.stack([-T[:, 1], T[:, 0]], 1); s = np.linspace(-1, 1, n)
    G = A([[((C[i]+N[i]*W[i]*e)[0]*K, D[i]-bul[0]*np.sqrt(max(0, 1-(e*.97)**2))*min(1, W[i]/6)-bul[1]*np.cos(e*np.pi*2.2+.6)*min(1, W[i]/8), Y.Z((C[i]+N[i]*W[i]*e)[1])) for e in s] for i in range(m)]); B_ = G[:, ::-1].copy(); B_[:, 1:-1, 1] = D[:, None]+back*.4; return G, B_


def tie(sol):
    f = lambda x, y: float(tfront(x, y)); z = lambda n, g: put(n, g, 'tie', (170, 330), w='tie', face=(0, 1 if n[4] == 'b' else -1, 0))
    for sg, q in ((1, 'L'), (-1, 'R')):
        c = [(sg*3.5, 224), (sg*11, 234), (sg*17.5, 249), (sg*19.5, 264), (sg*(21 if sg > 0 else 20.8), 281.5)] if sg > 0 else [(-3, 224), (-10, 234), (-16.5, 248), (-18.5, 264), (-20.5, 281.5)]
        G, B_ = leaf(c, [3.2, 6.6, 9.6, 6.6, .4], [f(0, 224)-2, f(8, 236)-6, f(17, 250)-10, f(20, 268)-12.5, f(20, 281)-14], (3.4, 1.5)); z('tail_'+q, G if sg > 0 else G); z('tailb_'+q, B_)
        # 襟の下から結び目へ寄る帯
        t = np.linspace(0, 1, 10); up = A([(36, 199), (20, 207), (4, 217.5)], float); lo = A([(31, 207), (17, 222), (4, 229)], float); u_, l_ = [PC([0, .5, 1], v)(t) for v in (up, lo)]; g = A([[((u_*(1-e)+l_*e)[i, 0]*sg, (u_*(1-e)+l_*e)[i, 1]) for i in range(10)] for e in np.linspace(0, 1, 6)])
        P = np.stack([g[..., 0]*K, tfront(g[..., 0], g[..., 1])-2.2-A([.2, 2.2, 1.2, 2.6, 1.8, 0])[:, None]*ss(t, 0, .5), Y.Z(g[..., 1])], 2); put('band_'+q, P, 'tie', (200, 120), w='tie', face=(0, -1, 0))
    a = np.linspace(-np.pi, np.pi, 17); G = []
    for y, w, d in ((217, 2.5, 2), (218, 5, 5.5), (221, 6.4, 7), (225, 6.7, 7.4), (229, 6.1, 6.8), (231.6, 4.6, 5), (232.4, 2, 2)): x, yy = ring(a, w*K, -d, d, 2.6); G.append(np.stack([x, yy+f(0, 225), np.full(17, float(Y.Z(y)))], 1))
    put('knot', A(G), 'tie', (150, 90), w='tie')


def tag():
    xs, ys = np.linspace(31.5, 48, 5), np.linspace(225, 251.5, 6); x, y = np.meshgrid(xs, ys); f = tfront(x, y); G = np.stack([x*K, f-2.4, Y.Z(y)], 2); c = G.mean((0, 1)); O = G.copy(); e = np.pad(G, ((1, 1), (1, 1), (0, 0)), 'edge'); 
    m = np.ones(e.shape[:2], bool); m[1:-1, 1:-1] = 0; e[m, 1] += 3; u = np.linspace(0, 1, 5); v = np.linspace(0, 1, 6); uv = np.stack(np.meshgrid(np.r_[0, u, 1], np.r_[0, v, 1]), 2); put('tag', e, 'tag', (190, 300), tex='body', uv=uv, w='torso', face=(0, -1, 0))


# ── スカート ───────────────────────────
SKT = table([(314, 49.8, 629, 709), (322, 53, 627, 713), (335, 60, 623.5, 719), (350, 66, 620, 723.5), (370, 71.5, 617.8, 728), (400, 76.3, 615.5, 733), (430, 80, 613.5, 737), (470, 84.6, 611, 742), (510, 89.2, 608, 746.5), (550, 94.2, 604.5, 751.5), (570, 96.8, 603, 753.5)])
NP = 26
def skirt(inner=False):
    ys = np.r_[314, 322, 332, 344, 358, 374, 392, 412, 434, 456, 478, 500, 522, 544, 562, 571]; tt = A([0, .5, .93]); a = ((np.arange(NP)[:, None]+tt[None]).ravel()/NP*2*np.pi); a = np.r_[a, 2*np.pi]+.115; r = np.r_[np.tile([1, .5, 0], NP), 1]; G = []
    # 弧の長さで割り付けて、ひだの幅をそろえる
    for y in ys:
        w, f, b = SKT(y); b_ = np.linspace(0, 2*np.pi, 721)+.0; x_, y_ = ring(b_, w*K, Y.Y(f), Y.Y(b), 2.25); L = np.r_[0, np.cumsum(np.hypot(np.diff(x_), np.diff(y_)))]; L /= L[-1]; c = np.interp((a/(2*np.pi)) % 1.0000001, L, b_); d = 1.2+7.2*ss(y, 316, 470)+2.5*ss(y, 470, 571); x, yy = ring(c, w*K, Y.Y(f), Y.Y(b), 2.25); q = np.stack([x, yy], 1); n = nz(q-[0, Y.Y((f+b)/2)]); q = q-n*(1-r[:, None])*d; zz = Y.Z(y)+(np.sin(a*NP+.8)*2.6+np.sin(a*3)*1.8)*ss(y, 500, 571); G.append(np.c_[q, zz])
    G = A(G)
    e = G[-1].copy(); c = e.mean(0); e[:, :2] -= nz(e[:, :2]-c[:2])*2.2; e[:, 2] += .5; e2 = G[-3].copy(); e2[:, :2] -= nz(e2[:, :2]-c[:2])*3.4; U = np.linspace(0, 1, G.shape[1]); v = (ys-314)/257*.96; put('skirt', np.r_[G, e[None], e2[None]], 'skirt', (1560, 660), uv=np.stack(np.broadcast_arrays(U[None], np.r_[v, .97, 1.][:, None]), 2), w='skirt')
    g = G[1:-1:2, ::3].copy(); cc = g.mean(1, keepdims=True); g[..., :2] -= nz(g[..., :2]-cc[..., :2])*3.6*A([1, 1.5, 2.4, 2.6, 2.6, 2.6, 2.6])[:len(g), None, None]; put('skirt_in', g, 'ura', (200, 120), w='skirt', face='in')


# ── 足とタイツ・靴 ────────────────────────
LEG = table([(385, -29.5, 30, 642, 712), (420, -31.5, 28.5, 651, 711), (450, -33, 26.5, 656, 710.5), (480, -33.3, 21.6, 660, 707.5), (510, -32.3, 19, 662.5, 705.5), (530, -31.8, 18.2, 663, 704.5), (552, -31.3, 18.2, 663, 706.5), (575, -30.6, 17.7, 664, 709), (590, -29.8, 16.4, 665, 709), (605, -28.4, 14.3, 666.5, 707.5), (620, -27, 12.2, 668.5, 705.5), (640, -25.3, 10.1, 670.5, 702.8), (652, -24.8, 9.5, 670, 701.8), (662, -24.5, 9.8, 668, 702), (672, -24.2, 11, 665, 704), (684, -24, 12.6, 657, 703.5), (697, -24, 12.6, 647, 702.5), (708, -24, 12.6, 640, 702)])
def legs():
    ys = np.r_[385, 405, 425, 445, 462, 478, 492, 504, 515, 525, 536, 548, 562, 577, 592, 607, 622, 637, 650, 661, 671, 680, 690, 700, 708]; a = np.linspace(-np.pi, np.pi, 25); G = []
    for y in ys: c, w, f, b = LEG(y); x, yy = ring(a, w*K, Y.Y(f), Y.Y(b), 2.15); G.append(np.stack([x-c*K, yy+0*x, np.full(25, float(Y.Z(y)))], 1))
    l = put('leg_L', A(G), 'tights', (300, 760), tex='body', w='leg'); mirror(l, 'leg_R'); shoe()


def shoe():
    """メリージェーン：底・踵・甲革・ベルト・留め金"""
    cx = 24*K; L0, L1 = -78., 52.; prof = PC([0, .03, .1, .22, .38, .55, .72, .88, .97, 1.], [.3, 14.5, 21.5, 25.8, 26., 23., 20.4, 19.6, 13.5, .02]); n = 25; t = np.r_[0, .012, .035, .07, .12, .18, .25, .32, .40, .48, .56, .64, .72, .80, .87, .93, .97, .99, 1]; yy = L0+(L1-L0)*t; w = prof(t); off = PC([0, .2, .5, 1], [-3.5, -2.2, 0, 0])(t)      # 爪先は少し内へ
    sole = PC([0, .06, .2, .45, .66, 1.], [4.8, 2.6, 1., 1.6, 5.5, 7.4])(t); hv = np.full(len(t), 0.)
    # 甲革：底の縁から、口の縁へ、丸くふくらませて張る（網の目が口の縁に沿うので、縁がぎざぎざしない）
    b = np.linspace(-np.pi, np.pi, 57); T = (1-np.cos(b))/2; sg = np.sign(np.sin(b)); of = PC([0, .2, .5, 1], [-3.5, -2.2, 0, 0]); sl = PC([0, .06, .2, .45, .66, 1.], [4.8, 2.6, 1., 1.6, 5.5, 7.4])
    lo = np.stack([cx+sg*prof(T)*.95+of(T), L0+(L1-L0)*T, sl(T)+1.5], 1); mo = 17.3*np.clip(1-np.abs(2*T-1)**2.6, 0, 1)**(1/2.2); hi = np.stack([cx+sg*mo+of(T)*.5, -41+86*T, PC([0, .06, .16, .3, .5, .75, .92, 1.], [28.5, 26.5, 23, 22.5, 26.5, 36.5, 44.5, 46.5])(T)], 1); G = []
    for k in np.linspace(0, 1, 11): e = k*np.pi/2; g_ = hi+(lo-hi)*np.cos(e)**.82; g_[:, 2] = lo[:, 2]+(hi[:, 2]-lo[:, 2])*np.sin(e)**1.05; g_[:, :2] += nz(lo[:, :2]-hi[:, :2])*(1.5*np.sin(e*2)); G.append(g_)
    n2 = nz(hi[:, :2]-A([cx, 2.])); q_ = hi.copy(); q_[:, :2] -= n2*1.1; q_[:, 2] += .2; G.append(q_); q_ = hi.copy(); q_[:, :2] -= n2*1.6; q_[:, 2] -= 5; G.append(q_)
    s = put('shoe_L', A(G), 'kutsu', (520, 260), tex='body', w='foot', face=(0, 0, 1))
    b = np.linspace(-np.pi, np.pi, 41); xs = lambda q: prof(np.clip((q-L0)/(L1-L0), 0, 1)); T = (1-np.cos(b))/2; out = np.stack([np.sign(np.sin(b))*(prof(T)*.965+.9)+PC([0, .2, .5, 1], [-3.5, -2.2, 0, 0])(T), L0-1.5+(L1-L0+3)*T], 1); so = PC([0, .06, .2, .45, .66, 1.], [4.8, 2.6, 1., 1.6, 5.5, 7.4])(T)
    R = lambda k, z: np.stack([cx+out[:, 0]*k, out[:, 1]*k+(L0+L1)/2*(1-k)*0, z], 1); S = A([R(.93, so+5), R(1., so+4.6), R(1., so+.6), R(.965, so-.4)]); cen = np.stack([np.full(41, cx), out[:, 1], so-.4], 1); put('sole_L', np.r_[S, cen[None]], 'soko', (420, 70), tex='body', w='foot')
    q = np.linspace(.67, 1, 12); hw = prof(np.clip(q, 0, .985))*.95+.5; hw[-1] = 7; hx = np.r_[hw, -hw[::-1], hw[0]]; hy = L0+(L1-L0)*np.r_[q, q[::-1], q[0]]; tp = PC([0, .06, .2, .45, .66, 1.], [4.8, 2.6, 1., 1.6, 5.5, 7.4])(np.r_[q, q[::-1], q[0]])+.8; H_ = [np.stack([cx+hx*k, hy+d, z], 1) for k, d, z in ((1, 0, tp), (.96, -.6, tp*0+.8), (.94, -.8, tp*0), (0, 0, tp*0))]; put('heel_L', A(H_), 'soko', (240, 60), tex='body', w='foot')
    for p in [q for q in PARTS if q['name'] in ('shoe_L', 'sole_L', 'heel_L')]: mirror(p, p['name'][:-1]+'R')
    # 甲（タイツ）
    G = []; e = np.linspace(-np.pi, np.pi, 17)
    for y, wd, zt in ((-50, 13, 20), (-40, 15, 26.5), (-28, 16, 33.5), (-16, 16.6, 42), (-6, 17, 52), (4, 17, 62)): G.append(np.stack([cx-.5+np.sin(e)*wd, np.full(17, float(y)), np.maximum(14+(zt-14)*np.maximum(np.cos(e), -.4), 7.)], 1))
    p = put('kou_L', A(G), 'tights', (200, 180), tex='body', w='foot', face=(0, 0, 1)); mirror(p, 'kou_R'); foot = Solid([p, [o for o in PARTS if o['name'] == 'leg_L'][0], [o for o in PARTS if o['name'] == 'shoe_L'][0]])
    # ベルト：甲を斜めに回して、足の面に沿わせる。外側に留め金
    c0 = A([cx, 9., 27.]); d0 = nz(A([0, -.70, .714])); nn = nz(np.cross(A([1., 0, 0]), d0)); nn *= np.sign(nn[1]); th = np.radians(np.linspace(-96, 100, 27)); G = []
    def hit(o, dr):
        r = np.linspace(48, 6, 85); P = o+r[:, None]*dr; dd, i = foot.t.query(P, k=4); h = ((P[:, None]-foot.c[i])*foot.n[i]).sum(2).min(1); k = np.flatnonzero((h < .4) & (dd[:, 0] < 9)); return r[k[0]] if len(k) else 14.
    from scipy.ndimage import gaussian_filter1d as g1
    dr = np.sin(th)[:, None]*A([1., 0, 0])+np.cos(th)[:, None]*d0; rr = [g1(A([hit(c0+nn*w, q) for q in dr]), 1.) for w in (-4.2, 4.2)]; rr = [np.maximum(rr[0], g1(np.maximum(*rr), 1.)-3), rr[1]]
    for w, o, k in ((-4.6, .1, 0), (-4.3, 1.7, 0), (4.3, 1.7, 1), (4.6, .1, 1)): G.append(c0+nn*w+dr*np.minimum(rr[k]+o, 25.6/np.maximum(np.abs(dr[:, 0]), .05))[:, None])
    put('strap_L', A(G), 'kutsu', (300, 60), tex='body', w='foot', face=(0, -.5, 1)); i = 21; m = A(G)[1:3, i].mean(0); e1 = nz(A(G)[1, i+1]-A(G)[1, i-1]); e2 = nz(A(G)[2, i]-A(G)[1, i]); e3 = nz(np.cross(e1, e2)); e3 *= np.sign(e3[0]); t_ = np.linspace(0, 2*np.pi, 17); sq = lambda v: np.sign(v)*np.abs(v)**.5
    put('buckle_L', tube(m+e3*.8+sq(np.cos(t_))[:, None]*e1*5.2+sq(np.sin(t_))[:, None]*e2*5.6, .85, 6, up=tuple(e3)), 'kin', (120, 24), tex='body', w='foot'); put('pin_L', tube([m+e3*1.1-e1*5, m+e3*1.5, m+e3*1.1+e1*5], .6, 6, up=tuple(e3)), 'kin', (40, 16), tex='body', w='foot')
    for q in ('strap', 'buckle', 'pin'): mirror([o for o in PARTS if o['name'] == q+'_L'][0], q+'_R')


# ── 髪 ────────────────────────────────
HR = table([(136.6, 3, 832, 846.0), (137.4, 17, 814, 858.0), (139.2, 27.5, 802, 865.5), (142, 36, 793, 871.5), (146, 43.5, 783.5, 877.5), (151, 51.2, 772, 884.0), (158, 60, 755, 893.0), (168, 70, 740, 902.0), (180, 79.5, 730, 910.0), (195, 85.5, 721.5, 915.5), (210, 89.5, 716.5, 919.0), (225, 93, 714, 922.5), (240, 95, 713.5, 923.0), (258, 95.5, 714, 924.3), (280, 94, 716, 925.5), (310, 95, 722, 926.1), (345, 98, 735, 929.0), (380, 101, 782, 932.0), (410, 104, 824, 938.0), (450, 105, 866, 949.0), (500, 104, 896, 957.0), (545, 100, 906, 960.0), (600, 88, 908, 959.0), (650, 78, 908, 958.0)])
MAE = True
EDGE = lambda y: np.interp(y, [160, 168, 178, 190, 204, 208, 214, 226, 240, 250, 258, 265, 270, 276, 288, 302, 320, 341, 369, 397, 419, 441, 474, 507, 540, 600], [700, 728, 742, 752, 762, 766, 773, 788, 804, 815, 825, 833, 838, 846, 856, 853, 850, 852, 859, 871, 888, 904, 918, 930, 937, 943])      # 髪の前の縁（設計図の横の絵：耳の下から、肩の後ろへ流れる）
# おでこの上のふくらみを引っ込める量（px）：斜めの設計図 22・42・68・74 度の外の線から（高さ × 向き）
ODE = lambda y, a: np.interp(y, [138, 143, 150, 156, 163, 172, 186, 200, 215], [0, .16, .72, .98, .88, .68, .42, .16, 0])*np.interp(a, [0, .15, .4, .85, 1.2, 1.5, 1.7], [4.5, 6., 10.5, 10.5, 6.5, 0, 0])+3.6*np.exp(-((y-198)/13.)**2)*np.interp(a, [.6, .95, 1.6, 2.1], [0, 1, 1, 0])+1.3*np.exp(-((y-210)/16.)**2)*np.interp(a, [0, .5, 1.], [1, 1, 0])
def shell(a, y, off=0.):
    """髪の外側の面。a=0 が前。y は顔の絵の高さ px"""
    w, f, b = np.moveaxis(HR(y), -1, 0); e = 1.84+.53*ss(y, 236, 420); x, yy = ring(a, w*Q, Y.HY(f), Y.HY(b), e); c = Y.HY((f+b)/2); y_ = np.broadcast_to(y, np.shape(x)); a_ = np.abs((np.broadcast_to(a, np.shape(x))+np.pi) % (2*np.pi)-np.pi); r_ = np.hypot(x, yy-c); k_ = 1-ODE(y_, a_)*Q/np.maximum(r_, 1.); x, yy = x*k_, c+(yy-c)*k_; d = np.stack([x, yy-c], -1); n = nz(d); p = np.stack([x, yy, Y.HZ(y)*np.ones_like(x)], -1); p[..., :2] += n*np.asarray(off)[..., None] if np.ndim(off) else n*off; return p


def osae(G, o):
    """こめかみより上で、髪の面から外へ飛び出した札を、面の o だけ外まで押さえる（角ばりを出さない）"""
    G = G.copy(); al = np.linspace(0, np.pi, 91); v = 137+(905-G[..., 2])/Q; c0 = 5.
    for i in range(len(G)):
        vm = float(v[i].mean()); k = 1-ss(vm, 218, 244)
        if k <= 0 or vm < 139: continue
        p = shell(al, np.full(91, vm), o-2.6*(1-ss(vm, 148, 178))); r = np.hypot(p[:, 0], p[:, 1]-c0); t = np.arctan2(p[:, 0], -(p[:, 1]-c0)); d = G[i, :, :2]-A([0, c0]); rg = np.hypot(d[:, 0], d[:, 1]); R_ = np.interp(np.arctan2(np.abs(d[:, 0]), -d[:, 1]), t, r); f = np.minimum(1, R_/np.maximum(rg, 1e-3)); G[i, :, :2] = A([0, c0])+d*(1-k+k*f)[:, None]
    return G


def fronts(ps, sg=1):
    """正面から見て一番手前の布の y を、(x, z) の表にする"""
    from sculpt import raster; V = np.concatenate([p['V'] for p in ps]); n = np.cumsum([0]+[len(p['V']) for p in ps]); F = np.concatenate([p['F']+k for p, k in zip(ps, n)]); z, _, f = raster(np.c_[V[:, 0]+130, 770-V[:, 2]].astype(np.float32), (V[:, 1]*sg).astype(np.float32), F.astype(np.int32), np.zeros((len(V), 1), np.float32), 260, 240)
    from scipy.ndimage import gaussian_filter as gf, minimum_filter as mf; z[f < 0] = np.nan; k = np.isfinite(z); a = np.where(k, z, 0); w = gf(k.astype(float), 3.); g = np.where(w > .05, gf(a, 3.)/np.maximum(w, 1e-3), 99); g[k] = np.minimum(g[k], z[k]+.5)
    from scipy.ndimage import map_coordinates as mc; return lambda x, zz: mc(g, [np.clip(770-zz, 0, 239), np.clip(x+130, 0, 259)], order=1)*sg


def amax(y, e, b0=0.):
    """縁の y（u）になる角度"""
    a = np.linspace(0, np.pi, 181); p = shell(a, np.full(181, float(y))); return float(np.interp(e, p[:, 1], a))


def matsuge(X, F):
    """まつげ：まぶたの穴の縁（上）に沿って、前へ・目じり側ほど外へ長く反る細い帯（1本ずつの毛は虫の足のように見え、遠くでちらつく）。横から見た時に目の線が立つ"""
    L_ = A([(24.5, 266.), (29, 264.4), (34, 263.9), (40, 265.), (45, 266.7), (48, 268.4), (50, 269.5), (52.6, 270.2)]); v = 137+(905-X[:, 2])/Q; f = X[:, 1] < -15
    for sg in (1, -1):
        dy = [X[f & (np.hypot(X[:, 0]*sg/Q-a_, v-v_) < 2.6), 1] for a_, v_ in np.c_[H.zure(L_[:, 0], sg), L_[:, 1]]]; top = np.c_[H.zure(L_[:, 0], sg)*Q, [d.min() if len(d) else np.nan for d in dy], Y.HZ(L_[:, 1])]; top = top[np.isfinite(top[:, 1])]; assert len(top) > 5, len(top); xs = np.linspace(top[0, 0], top[-1, 0], 15)[1:]
        xs = np.linspace(top[0, 0], top[-1, 0], 25); k = np.linspace(0, 1, 25); P0 = np.stack([xs, PC(top[:, 0], top[:, 1])(xs)-.12, PC(top[:, 0], top[:, 2])(xs)-.25], 1); L = .3+.2*np.exp(-((k-.55)/.25)**2)+2.1*ss(k, .84, 1.); wt = ss(k, .78, .94); d0 = np.stack([.05+.42*k+.9*wt, -1+.6*wt, -.10-.22*wt], 1); d0 /= np.linalg.norm(d0, axis=1)[:, None]
        G = np.stack([P0+(A([.3, 1.7, .1])+A([.5, 3.9, -.1])*ss(k, .35, .85)[:, None])*ss(k, 0, .12)[:, None]]+[P0+d0*(L*t)[:, None]+A([0, 0, 1.])*(L*t*t*.2)[:, None] for t in (0, .5, 1.)], 0); G[..., 0] *= sg; put('matsuge_'+('L' if sg > 0 else 'R'), G, 'fuda', (10, 10), tex='hair', w='head', face=(0, -.4, 1)); PARTS[-1].update(kd=0, UV=np.broadcast_to(A([.5, .45]), (100, 2)).copy(), hang=np.c_[np.full(100, 3), np.zeros(100), 137+(905-G[..., 2].ravel())/Q])


XM_ = {}
def haba(y):
    """後ろ髪の左右の縮め方：真後ろの設計図（yoko_head8.jpg）の幅に合わせる。肩の上で広げず、まっすぐ落とす"""
    k = round(float(y)); XM_.setdefault(k, shell(np.linspace(.8, 2.4, 40), np.full(40, float(k)), 2.)[:, 0].max()); return 1+ss(y, 248, 284)*(np.interp(y, [250, 284, 337, 363, 390, 417, 470, 523, 580, 640], [53.2, 54.2, 56.4, 57.9, 58.6, 56.4, 53.2, 49.5, 44.5, 40.])/XM_[k]-1)


def oku(G):
    """後ろ髪を背中へ寄せる量：横からの設計図では、髪は背中から離れて浮かない（高さごとの差は tools/yoko_katachi.py で測った）"""
    G = G.copy(); v = 137+(905-G[..., 2])/Q; G[..., 1] -= np.interp(v, [300, 340, 380, 440, 500, 550, 640], [0, 2.2, 5., 7.5, 9., 14., 20.])*ss(G[..., 1], 14, 44); return G


KM = int(os.environ.get('KM', 0))      # こめかみの細い束。設計図を写した面（fuda_ne）と二重になり、耳の上でカクカクした破片に見えたので外した
def hair(sol, skull):
    """髪：地の髪（頭に沿う面）の上に、細い毛束の札を何層も重ねる。札ごとに、どの骨の列で揺れるかを覚えさせる"""
    BS = fronts([p for p in PARTS if p['name'][:-2] in ('torso', 'sleeve', 'collar') or p['name'] == 'torso'], -1)
    def behind(G, o=3.4): G = G.copy(); q = BS(G[..., 0], G[..., 2])+o; k = ss(760-G[..., 2], 0, 22); G[..., 1] = np.where(q > G[..., 1], G[..., 1]*(1-k)+q*k, G[..., 1]); return G
    rng = np.random.default_rng(7); amx = {}; am = lambda y: amx.setdefault(round(float(y), 1), amax(min(y, 540), float(Y.HY(EDGE(min(y, 540)))))) if y >= 160 else 0.
    tag = lambda kind, sv, G: PARTS[-1].update(hang=np.c_[np.full(G.shape[0]*G.shape[1], kind), np.broadcast_to(sv, G.shape[:2]).ravel(), 137+(905-G[..., 2].ravel())/Q])
    SUSO = 358.      # 地の髪は襟より上で終わらせる（長いと、首を振った時に襟の内側へ突き出る。下は毛束が覆う）
    ys = np.r_[136.6, 136.9, 137.5, 138.4, 139.6, 141.1, 142.9, 145, 147, 149, 151.5, 154, 157, 160, 163.5, 167, 171, 175, 179.5, 184, 189, 194, 199, 204, 208, 214, 226, 240, 250, 258, 265, 270, 276, 288, 302, 320, 340, 362, 384, 406, 425, 442, 456]; r = np.r_[np.linspace(0, .9, 22), .96, 1.]; s = np.unique(np.r_[-r, r]); kk = len(s); G = []
    for y in ys:
        a = np.pi-s*(np.pi-am(y)); p = shell(a, np.full(kk, y), .8-2.6*ss(y, 240, 300)-2.4*ss(y, 146, 162)*(1-ss(np.abs(a), 1.15, 1.3))*ss(np.abs(a), .45, .6)*(1-ss(y, 262, 275))-1.2*ss(y, 170, 205)*(1-ss(y, 262, 275))*ss(np.abs(a), .6, .85)*(1-ss(np.abs(a), 1.7, 2.1)))
        if y >= 208:
            k = ss(np.abs(s), .72, 1.)*ss(y, 205, 236); p[:, 0] *= (1-.08*k*(1-ss(y, 270, 330))-.04*k)*min(haba(y), 1.)*(1-.03*ss(y, 262, 300))
            if y < 330: d, i = skull.t.query(p); q = skull.c[i]+skull.n[i]*(1.2-4.2*ss(y, 262, 270)*(1-ss(y, 296, 312))); m = ss(np.abs(s), .62+.28*ss(y, 262, 285), 1.)[:, None]*(1-ss(y, 300, 330))*ss(y, 205, 232); p[:, :2] = (p*(1-m)+q*m)[:, :2]
        G.append(p)
    G = A(G); yf = np.interp(np.arange(kk), np.arange(0, kk, 1), SUSO+(15+5*rng.uniform(-1, 1, kk)+np.where(np.arange(kk) % 2, 6, -5)))
    for i, y in enumerate(ys):      # 地の髪の下の縁は、房ごとに長さを変えて尖らせる
        if y > SUSO: G[i, :, 2] = Y.HZ(SUSO+(y-SUSO)*(yf-SUSO)/(456-SUSO))
    w_ = (ss(np.abs(s), .72, 1.)[None]*(ss(ys, 284, 304)*(1-ss(ys, 325, 384)))[:, None]); G[..., 0] *= 1-.17*w_; G[..., 1] += 6*w_      # 耳たぶの下で縁が急に張り出して角になるのを、なだらかに
    G = behind(oku(G), .8); q_ = nz(G[..., :2]-A([0, 5.])); G[..., :2] -= q_*(7.5*ss(ys, 345, 425))[:, None, None]; v = (ys-137)/(456-137); G0 = G; G = np.concatenate([np.broadcast_to(G[0].mean(0)+A([0, 0, .15]), (1,)+G[0].shape), G]); v = np.r_[v[0]-.0005, v]; put('hair', G, 'hair', (1000, 860), tex='extra', w='hair', uv=np.stack(np.broadcast_arrays(np.linspace(0, 1, kk)[None], v[:, None]), 2)); tag(0, s, G); G = G0      # 一段目は、てっぺんの穴をふさぐ
    j = np.r_[0, np.arange(1, kk-1, 2), kk-1]; g = G[np.searchsorted(ys, 240)-0:, j].copy(); e_ = np.ones(len(j)); e_[[0, -1]] = 0; g[..., :2] -= nz(g[..., :2]-A([0, 5.]))*(2.4*e_)[None, :, None]; g[-1] = G[-1, j]; put('hair_in', g, 'hairin', (200, 120), tex='extra', w='hair', face='in'); tag(0, s[j], g)
    # 前髪：正面の絵の毛先をそのまま写す網
    yb = np.r_[150, 154, 158, 163, 168, 174, 180, 186, 193, 199, 205, 211, 217, 223, 229, 235, 241, 247, 253, 260, 270]; a = np.linspace(-1.22, 1.22, 41); G = []
    for y in yb: p = shell(a*(1-.17*ss(y, 212, 246)), np.full(41, float(y)), .7); k = ss(y, 222, 270); p[:, 1] += 5.2*k; p[:, 0] *= 1-.065*k; G.append(p)
    G = A(G); put('bangs', G, 'bangs', (820, 520), tex='hair', w='head', face=(0, -1, 0)); tag(3, a/1.22, G)
    # 毛束の札。rows=道の点数, 横4点。kd は絵の種類
    N = [0]
    def card(G, kind, sv, kd, face=None): kd = kd if kd > 5 else kd % 3+3*(kind != 2); m, n = G.shape[:2]; put(f'fuda{N[0]:03d}', G, 'fuda', (10, 10), tex='hair', w='hair', face=face if face is not None else nz(G[m//3, n//2]-A([0, 6., G[m//3, n//2, 2]]))); PARTS[-1]['kd'] = kd; tag(kind, sv, G); N[0] += 1
    c4 = np.linspace(-1, 1, 4); CC = np.linspace(-.92, .92, 11)+rng.uniform(-.05, .05, 11); CL = rng.uniform(-16, 14, 11)
    def flow(G, m, sg=4.):
        """細かく作った道を、折れ目が残らないようにならしてから m 段に取り直す"""
        from scipy.ndimage import gaussian_filter1d as gf
        q = gf(G, sg, axis=0, mode='nearest'); n = len(G); e = np.minimum(np.arange(n), n-1-np.arange(n))/(2*sg); e = ss(e, 0, 1)[:, None, None]; q = G*(1-e)+q*e; return q[np.round(np.linspace(0, n-1, m)).astype(int)]
    ky = A([141., 175, 205, 240, 270, 302, 341, 369, 397, 419, 441, 474, 507, 540]); KU = A([806., 806, 808, 830, 853, 864, 860, 862, 877, 898, 916, 932, 945, 953]); ka = A([amax(max(y, 205.), float(Y.HY(u))) for y, u in zip(ky, KU)]); acf = PC(ky, ka); ac = lambda y: float(acf(np.clip(y, 141, 540)))
    def back(s0, y0, y1, hw, off, kd, drift=0., flick=0.):
        off += .32*(N[0] % 4); g_ = np.abs(CC-s0).argmin(); sw = (CC[g_]-s0)*46+rng.uniform(-1, 1)*1.6; y1 += CL[g_]
        t = np.linspace(0, 1, 60); tu = t**1.75 if y0 < 141 else t; yy = y0+(y1-y0)*(.62*tu+.38*tu**2); wv = rng.uniform(-1, 1)*.5; ph = rng.uniform(0, 6); G = []
        for y, tt in zip(yy, tu):
            a0 = ac(y); s_ = np.clip(s0+drift*ss(tt, .35, 1.), -.97-.08*(1-ss(tt, .02, .12)), .97+.08*(1-ss(tt, .02, .12))); a = np.pi-s_*(np.pi-a0); d = hw*(1-.74*ss(tt, .62, 1.))/57; o = (-1.+.14*(N[0] % 4)+.5*(off > 1.8)+(off+.6)*ss(tt, .1, .32) if y0 < 141 else -1.8+(off+1.8)*ss(tt, 0, .24))+flick*ss(tt, .72, 1.)**2; p = shell(a+c4*d, np.full(4, y), o+1.1*(1-c4**2)); p[:, 0] = p[:, 0]*haba(y)+wv*np.sin(tt*5+ph)*ss(tt, .3, 1.)+sw*ss(tt, .55, 1.)**2; G.append(p)
        card(flow(behind(oku(A(G)), 1.6+.7*off), 23 if y0 < 141 else 20), 0, s0, kd)
    for i, s0 in enumerate(np.linspace(-1.03, 1.03, 29)): back(s0, 262+rng.uniform(-30, 48)-52*ss(abs(s0), .86, 1.), 634+rng.uniform(-14, 12)-158*abs(s0)**1.7, 12.5, .5, i % 6, -.05*s0)
    for i, s0 in enumerate(np.linspace(-.93, .93, 24)+rng.uniform(-.02, .02, 24)): back(s0, 285+rng.uniform(-40, 60)-50*ss(abs(s0), .84, .93), 620+rng.uniform(-40, 14)-140*abs(s0)**1.7, 9., 1.2, (i*5+2) % 6, -.08*s0+rng.uniform(-.03, .03), rng.uniform(-.5, 1.5))
    for i, s0 in enumerate(np.linspace(-.82, .82, 14)+rng.uniform(-.05, .05, 14)): back(s0, 262+rng.uniform(-20, 50), 600+rng.uniform(-60, 26)-125*abs(s0), 3., 2.0, 6+i % 2, rng.uniform(-.08, .08), rng.uniform(1., 5.))
    # 後ろ髪の表：後ろ全体を覆う一枚。上は頭の髪へ、下は毛束へ、透かして溶け込ませる（絵は yoko_make.py。境目の横線を隠す）
    ym = np.linspace(188, 462, 40); sm = np.linspace(-.99, .99, 33); G = []
    for y in ym: p = shell(np.pi-sm*(np.pi-ac(y)), np.full(33, y), 1.+1.7*ss(y, 225, 285)); p[:, 0] *= haba(y); G.append(p)
    G = behind(oku(A(G)), 3.7); put('fuda_us', G, 'fuda', (10, 10), tex='hair', w='hair', face=(0, 1, 0), uv=np.stack(np.broadcast_arrays(np.linspace(0, 1, 33)[None], ((ym-188)/274.)[:, None]), 2)); PARTS[-1]['box'] = 2; tag(0, sm, G)
    # 胸の前へ垂れる束
    FS = fronts([p for p in PARTS if p['name'][:-2] in ('torso', 'sleeve', 'collar', 'tail', 'band') or p['name'] in ('torso', 'knot')])
    def lay(G, j): G = G.copy(); on = ss(772-G[..., 2], 0, 16); lim = FS(G[..., 0], G[..., 2]); lim = np.where(lim > 30, G[..., 1]+9, lim)-2.6-1.05*j; t = np.linspace(0, 1, len(G))[:, None]; fr = np.minimum(G[..., 1], lim); G[..., 1] = G[..., 1]*(1-on)+np.where(G[..., 1] > lim, lim, np.minimum(lim, G[..., 1]*.35+lim*.65))*on; return G
    CP = spline([(56, 205, 884), (60, 235, 884), (64, 262, 880), (61, 292, 868), (57, 320, 858), (58, 335, 846), (59, 350, 842), (61, 377, 842), (64, 395, 842), (68, 417, 838), (71, 439, 829), (72, 461, 818), (73, 483, 806), (72, 506, 794), (71, 528, 780), (69, 600, 760)], 60)
    from scipy.interpolate import griddata
    sc = skull.c[skull.c[:, 0] > 20]; gy, gz = np.meshgrid(np.arange(-60, 60, 2.), np.arange(735, 905, 2.)); import scipy.ndimage as ni; k_ = np.floor((sc[:, 1]+60)/2).astype(int), np.floor((sc[:, 2]-735)/2).astype(int); HM_ = np.zeros(gy.shape); ok = (k_[0] >= 0) & (k_[0] < gy.shape[1]) & (k_[1] >= 0) & (k_[1] < gy.shape[0]); np.maximum.at(HM_, (k_[1][ok], k_[0][ok]), sc[ok, 0]); HM_ = ni.gaussian_filter(ni.maximum_filter(HM_, 5), 1.5); HO = lambda y, z: ni.map_coordinates(HM_, [(z-735)/2-.5, (y+60)/2-.5], order=1, mode='nearest'); fx = skull.c[np.abs(skull.c[:, 1]) < 90]; FM_ = np.full((85, 50), 99.); k2 = np.clip((fx[:, 2]-735)/2, 0, 84).astype(int), np.clip(np.abs(fx[:, 0])/1.5, 0, 49).astype(int); np.minimum.at(FM_, k2, fx[:, 1]); FM_ = ni.gaussian_filter(ni.minimum_filter(FM_, 3), .8); FO = lambda x, z: ni.map_coordinates(FM_, [(z-735)/2-.5, np.abs(x)/1.5-.5], order=1, mode='nearest')      # 正面から見た顔の面の奥行き
    HN_ = ni.gaussian_filter(ni.maximum_filter(HM_, 7), 4.5); HS = lambda y, z: ni.map_coordinates(HN_, [(z-735)/2-.5, (y+60)/2-.5], order=1, mode='nearest')      # 顔の横の張り（x の最大）。HS はもっとなだらかな物
    oshi = lambda d, n=13, q=5.: ni.gaussian_filter1d(ni.maximum_filter1d(np.maximum(d, 0).max(1), n, mode='nearest'), q, mode='nearest')[:, None]      # 顔へ埋まる分だけ押し出す。道がうねらないよう、束ごとにならした量で
    for sg in (1, -1):      # MAE：肩の前へ垂らす束（始まりと艶の筋は耳の上に隠す。耳の下から始めると光るこぶに見えた。八方向の設計図 yoko_head8.jpg から道筋を写した）
        W_ = [(.0, 604, 11, 0, 0), (-.45, 580, 10, .3, 1), (.45, 592, 10, .5, 2), (-.8, 516, 6.5, .7, 3), (.85, 532, 7, .9, 4), (.2, 584, 6.5, 1.2, 5), (-.6, 530, 5, 1.7, 2), (.65, 546, 5, 1.9, 3), (-1.02, 492, 3.6, 1.6, 6), (1.05, 506, 4, 1.8, 6), (-.3, 592, 3.4, 2.6, 6), (.5, 582, 3.4, 2.7, 7)] if MAE else []
        for j, (w0, y1, hw, off, kd) in enumerate(W_):
            y1 += rng.uniform(-12, 12); y0 = 206+rng.uniform(0, 14); t = np.linspace(0, 1, 54); yy = y0+(y1-y0)*t; P = np.stack([np.interp(yy, CP[:, 1], CP[:, k]) for k in (0, 1, 2)], 1); ph = rng.uniform(0, 6); G = []; jj = j*.42
            for (x, y, u), tt in zip(P, t):
                sp = np.interp(y, [262, 320, 370, 412, 470, 520, 580, 600], [.5, .62, .9, 1.15, 1.2, 1.12, .85, .7]); us = np.interp(y, [262, 292, 320, 350, 377, 417, 461, 506, 560, 600], [4, 6, 10, 15, 21, 27, 27, 23, 17, 12]); dr = nz(A([9+17*ss(y, 395, 460), us])); w = hw*(.5+.5*ss(y, 290, 350))*(1+.45*ss(y, 400, 450))*(1-.4*ss(tt, .8, 1.)); cx, cy = x+w0*(10+4*ss(y, 440, 520))*sp+1.3*np.sin(tt*5+ph)*ss(tt, .2, .6), u+w0*us; no = A([dr[1], -dr[0]]); G.append(np.stack([(cx+c4*w/Q*dr[0]*Q)*Q+no[0]*(off+.9*(1-c4**2)), Y.HY(cy+c4*w*dr[1])+no[1]*(off+.9*(1-c4**2)), np.full(4, float(Y.HZ(y)))], 1))
            G = A(G); lim = FS(G[..., 0], G[..., 2]); lim = np.where(lim > 30, 99, lim)-1.2-.4*off-.2*jj; G[..., 1] = np.where(G[..., 2] < 772, np.minimum(G[..., 1], lim), G[..., 1]); G = flow(G, 24, 4.5)      # 耳の後ろから首の横を広く覆い、肩から胸へ流れる幅のある束（前と後ろの線は、42・68・74度の設計図から写した）
            for _ in range(2):      # 襟や肩に埋もれないよう、点と点の間も見て前へ出す
                M_ = (G[1:]+G[:-1])/2; f = lambda q: np.where((q[..., 2] < 754) & (FS(q[..., 0], q[..., 2]) < 34), np.maximum(q[..., 1]-FS(q[..., 0], q[..., 2])+.9+.15*jj+off*.3, 0), 0); d0, dm = f(G), f(M_); e = d0.copy(); e[1:] = np.maximum(e[1:], dm); e[:-1] = np.maximum(e[:-1], dm); e = np.maximum(e, (np.pad(e, ((0, 0), (1, 1)), 'edge')[:, :-2]+np.pad(e, ((0, 0), (1, 1)), 'edge')[:, 2:])/2); G[..., 1] -= e
            G[..., 0] *= sg; card(G, 1, sg*1., kd, face=(sg*.5, -.6, .2))
        # 耳の後ろから肩まで：前の束と後ろ髪の間を、正面を向いた面でひと続きに埋める（すき間が空くと、二つ結びに見える）
        for j, (x0, y1, hw, kd) in enumerate(((50, 396, 6.5, 3), (58, 397, 7., 4), (66, 399, 7., 5), (74, 402, 7., 3), (81, 406, 6., 4), (54, 394, 3., 6), (70, 401, 3., 7), (84, 408, 2.6, 6), (88, 411, 5.6, 3))):
            t = np.linspace(0, 1, 40); yy = 262+(y1-262)*t; x = x0*(1+.13*ss(yy, 300, 400)*(x0-40)/45)*(.93+.07*ss(yy, 262, 300)); x = PC([262, 292, 320, 355, 385, 412], [80, 80.5, 83, 88, 92, 94.5])(yy)+.9*(x0-88) if x0 > 83 else x; u = 866+.10*(x0-50)+np.interp(yy, [262, 300, 350, 400, 440, 480], [6, 0, -3, 6, 22, 40])-1.2*(j % 3)-15*ss(x0, 56, 68)*ss(yy, 296, 338)*(1-.6*ss(yy, 400, 440))-(6*ss(x0, 62, 76)+9*ss(x0, 55, 64)+7*ss(x0, 66, 80))*ss(yy, 298, 372)*(1-.4*ss(yy, 385, 405)); w = hw*(1-.86*ss(t, .55, 1.)); G = np.stack([np.stack([x*Q+e*w, Y.HY(u)-.9*(1-e*e), Y.HZ(yy)], 1) for e in c4], 1); G[..., 0] *= sg; card(flow(G, 14, 2.), 0, sg*.9, kd, face=(0, -1, 0))
        for x0, u0, y0, y1, hw in ((66, 806, 186, 262, 5.),):      # こめかみの奥：正面から、束の間に向こうが透けないための面
            t = np.linspace(0, 1, 12); G = np.stack([np.stack([x0*Q+e*hw*(1-.5*ss(t, .7, 1)), Y.HY(np.full(12, float(u0))), Y.HZ(y0+(y1-y0)*t)], 1) for e in c4], 1); G[..., 0] *= sg; card(G, 0, sg*.96, 3, face=(0, -1, 0))
        # こめかみ：分け目から下り、耳の上を回って、後ろの髪へ合わさる束
        an = lambda v, u: amax(max(v, 150.), float(Y.HY(u))); W0 = [(38, 153), (40, 166), (770, 198), (782, 214), (802, 235), (816, 240), (830, 246), (849, 257), (865, 282), (878, 372)]; W1 = [(59, 153), (60, 166), (770, 206), (777, 240), (788, 260), (801, 270), (817, 277), (838, 277), (860, 292), (882, 372)]; WM = [(66, 150), (76, 164), (800, 186), (812, 206), (828, 221), (838, 228), (846, 234), (860, 250), (870, 280), (882, 372)]; NT = 9      # WM は、分け目と後ろの髪の間（ひもの上）を埋める束
        for j, k in enumerate(np.linspace(.42, 1, NT) if KM else []):
            wa, wb, thin = (W0, W1, j >= NT) if k >= 0 else (W0, WM, False); neg = k < 0; k = abs(k)
            P = [((np.radians(a0*(1-k)+a1*k), v0*(1-k)+v1*k) if i < 2 else (an(v0*(1-k)+v1*k, a0*(1-k)+a1*k), v0*(1-k)+v1*k)) for i, ((a0, v0), (a1, v1)) in enumerate(zip(wa, wb))]; P = A([p_[:2] for p_ in P]); t_ = np.r_[0, np.cumsum(np.hypot(np.diff(P[:, 0])*70, np.diff(P[:, 1])))]; t_ /= t_[-1]; P = np.stack([PC(t_, P[:, q])(np.linspace(0, 1, 54)) for q in (0, 1)], 1); off = -1.3+.08*(j % 5)+(.9 if thin else 0)-(.5 if k > 1 else 0); C_ = A([shell(A([a]), A([v]), off+2.*(1-ss(v, 172, 196))*ss(v, 145, 164)-2.6*(1-ss(v, 145, 166)))[0] for a, v in P]); C_[:, 0] *= 1-.075*ss(P[:, 1], 205, 270)*(1-ss(P[:, 1], 285, 330))-.02*ss(P[:, 1], 262, 300); T_ = nz(np.gradient(C_, axis=0)); no = nz(np.c_[C_[:, 0], C_[:, 1]-7, (C_[:, 2]-835)*.35]); sd = nz(np.cross(T_, no)); t = np.linspace(0, 1, 54); w = (3. if thin else 8.2)*(.2+.8*ss(t, 0, .24))*(1-.45*ss(t, .75, 1.))*(1-(0 if neg else .62)*ss(k, .62, 1.)*ss(P[:, 1], 232, 252)); G = C_[:, None]+sd[:, None]*(c4[None, :, None]*w[:, None, None])+no[:, None]*(.8*(1-c4**2))[None, :, None]
            G = flow(G, 24, 2.); v_ = 137+(905-G[..., 2])/Q; u_ = 808+(G[..., 1]-float(Y.HY(808)))/Q; k_ = ss(v_, 200, 266)*(1-ss(u_, 850, 872)); G[..., 0] = G[..., 0]*(1-k_)+np.minimum(G[..., 0], HS(G[..., 1], G[..., 2])+.9+1.6*ss(u_, 818, 834)+.13*(j % 5)+(.6 if thin else 0)+.5*(1-c4**2))*k_; kb = np.maximum(ss(u_, 845, 858)*ss(v_, 250, 264), ss(u_, 816, 825)*ss(v_, 263, 271)); G[..., 0] = G[..., 0]*(1-kb)+np.minimum(G[..., 0], (69.3-17*np.maximum(ss(u_, 818, 826)*ss(v_, 264, 271), ss(v_, 272, 288)))*Q+.13*(j % 5))*kb; G = flow(G, 24, 1.6)      # 耳の上は、頭と耳にぴったり添わせる
            G[..., 0] *= sg; card(G, 0, sg*.96, 6+j % 2 if thin else j % 6, face=(sg, .1, .3))
        # こめかみの面：分け目から耳の上まで、設計図の斜めの絵（42・68度）を写す一枚（絵は yoko_yokogami.py）
        va = np.r_[146, 150, 155, 160, 166, 173, 180, 188, 196, 204, 212, 220, 228, 236, 244, 252, 260, 268, 276, 286, 298]; an_ = np.radians(np.linspace(26, 122, 33)); G = []
        for v in va:
            q = shell(an_, np.full(33, float(v)), 1.1-.8*(1-ss(v, 146, 170))); u_ = 808+(q[:, 1]-float(Y.HY(808)))/Q; k_ = ss(v, 205, 262)*ss(u_, 748, 768); q[:, 0] = q[:, 0]*(1-k_)+np.minimum(q[:, 0], HS(q[:, 1], q[:, 2])+1.1+.8*(1-ss(v, 236, 262)))*k_; G.append(q)
        G = A(G); G[..., 0] *= sg; put('fuda_ne'+str(sg), G, 'fuda', (10, 10), tex='hair', w='hair', face=(sg, -.3, .2), uv=np.stack(np.broadcast_arrays(np.linspace(0, 1, 33)[None], ((va-146)/152.)[:, None]), 2)); PARTS[-1]['box'] = 0; tag(0, sg*.96, G)
        # 耳の前の束：道は設計図4方向から解いた物。形と毛先は、絵の抜きで出す
        # 前の縁（正面の絵の |x|, 68度の絵の横位置）と後ろの縁を、高さごとに測った物。二つの絵の線が同時に合う場所を解く
        T9 = A([(196, 60, 55, 73, 95), (219, 62, 61, 74.5, 95.7), (240, 62, 62, 75, 96), (250, 62, 67.5, 75, 96), (258, 62.3, 74, 74.5, 96.2), (268, 62.5, 79.3, 74, 96.5), (288, 62, 82.5, 72.5, 97), (311, 60.5, 85, 70.5, 95), (334, 57, 86.6, 67, 93), (357, 53.5, 87.8, 61, 91.3), (380, 49.8, 89.3, 53, 90.3), (396, 47, 90, 47.6, 90.2)]); v9 = np.linspace(200, 394, 30); f9 = PC(T9[:, 0], T9[:, 1:])(v9); s6, c6 = np.sin(np.radians(68.)), np.cos(np.radians(68.)); y6 = lambda x, X: ((X-37.)/1.440928-x*Q*c6)/s6+float(Y.HY(744)); pf, pb = np.c_[f9[:, 0]*Q, y6(f9[:, 0], f9[:, 1])], np.c_[f9[:, 2]*Q, y6(f9[:, 2], f9[:, 3])]
        def ha(xy):      # 生え際は、髪の面の上に乗せる
            al = np.linspace(.3, 2.4, 160); o = xy.copy()
            for i, v in enumerate(v9):
                k = 1-ss(v, 214, 252)
                if k > 0: q = shell(al, np.full(160, float(v)), .9)[:, :2]; o[i] = xy[i]*(1-k)+q[np.abs(q[:, 1]-xy[i, 1]).argmin()]*k
            return o
        pf, pb = ha(pf), ha(pb); e9 = np.linspace(0, 1, 9); no9 = nz(np.c_[pb[:, 1]-pf[:, 1], -(pb[:, 0]-pf[:, 0])]); G = np.stack([np.c_[pf*(1-e)+pb*e+no9*(1.5*4*e*(1-e)*np.clip(np.linalg.norm(pb-pf, axis=1)/9, 0, 1))[:, None], Y.HZ(v9)] for e in e9], 1); P = np.c_[v9, v9]
        for _ in range(4):      # ほおに埋まらないよう、縁まで全部を顔の面の外へ出す
            r, i = skull.t.query(G); e = np.where(r < 14, np.maximum(1.5*Q-((G-skull.c[i])*skull.n[i]).sum(2), 0), 0); e = ni.gaussian_filter(ni.maximum_filter(e, (3, 3)), (1.5, .8)); G[..., :2] += (skull.n[i]*e[..., None])[..., :2]
        G = ni.gaussian_filter1d(G, 1.3, axis=0, mode='nearest'); G[..., 2] = Y.HZ(v9)[:, None]; G[..., 0] *= sg
        put('fuda_ta'+str(sg), G, 'fuda', (10, 10), tex='hair', w='hair', face=(sg, -.45, 0), uv=np.stack(np.broadcast_arrays(np.linspace(0, 1, 9)[None], ((P[:, 1]-196)/236.)[:, None]), 2)); PARTS[-1]['box'] = 1; tag(2, sg*1., G)
        # 前髪の端から耳の前の束へ、斜めに流れ込む毛束（利用者の赤い線と、正面の設計図の線。前髪が横に切れて束と別々に見えないように）
        # (|x|, 高さ, 68度の絵の横位置)。奥行きは、正面と横の二つの線が同時に合う所
        for j, (pt, hw, kd) in enumerate((
            (((69, 214, 76), (71.5, 238, 81), (73.5, 262, 85), (74, 288, 87.5), (70, 318, 89.5)), 3.8, 3), (((60, 210, 69), (64.5, 236, 74.5), (68.5, 260, 80), (71, 286, 84), (69, 320, 87.5)), 3.8, 4),
            (((51, 208, 64), (57, 234, 70), (62.5, 258, 76), (66.8, 284, 81.5), (67, 322, 86)), 3.6, 5), (((43, 206, 60), (49.5, 232, 66), (55.5, 256, 72.5), (61, 280, 78), (64, 304, 82), (63.5, 328, 85.5)), 3., 3),
            (((52, 208, 62), (57.5, 236, 68.5), (60.5, 262, 75), (61, 286, 78.5), (57.5, 314, 80)), 1.6, 6), (((38, 208, 57), (44, 232, 61.5), (51, 254, 68), (57.5, 276, 75), (62, 300, 80)), 1.4, 7))):
            pt = A(pt); v = np.linspace(pt[0, 1], pt[-1, 1], 20); x9, X9 = PC(pt[:, 1], pt[:, 0])(v), PC(pt[:, 1], pt[:, 2])(v); t = np.linspace(0, 1, 20); w = hw*(.75+.25*ss(t, 0, .2))*(1-.75*ss(t, .5, 1.)); X_ = x9[:, None]+c4[None]*(w*.78)[:, None]; y3 = y6(x9, X9)[:, None]+c4[None]*(w*.63*Q)[:, None]; Y_ = np.zeros_like(X_); al = np.linspace(.05, 1.45, 90)
            for i in range(20): q = shell(al, np.full(90, float(v[i])), 1.2+.12*j)[:, :2]; k = ss(v[i], 214, 250); Y_[i] = np.interp(X_[i]*Q, q[:, 0], q[:, 1])*(1-k)+y3[i]*k
            Y_ = ni.gaussian_filter1d(Y_, 1.8, axis=0, mode='nearest'); no = A([.63, -.78]); b_ = (.6*(1-c4[None]**2)+.18*j)*ss(v, 214, 240)[:, None]; G = np.stack([X_*Q+no[0]*b_, Y_+no[1]*b_, np.broadcast_to(Y.HZ(v)[:, None], X_.shape)], 2)
            for _ in range(3): r, i = skull.t.query(G); e = np.where(r < 9, np.clip(1.3*Q-((G-skull.c[i])*skull.n[i]).sum(2), 0, 1.5), 0).max(1, keepdims=True); e = ni.gaussian_filter1d(e, 1.5, axis=0, mode='nearest'); G[..., :2] += e[..., None]*no
            G[..., 0] *= sg; card(G, 2, sg*1., kd, face=(sg*.45, -1, 0)); PARTS[-1]['kd'] = kd


HABA_V = [136, 150, 160, 170, 180, 190, 200, 210, 220, 230, 240, 250, 260, 270, 280, 290, 300, 320, 340, 360, 380, 400, 430, 460, 500, 560, 640]
HABA_E = [40, 56, 67.5, 75, 79.5, 85, 89, 94, 96.8, 98, 98.2, 96.8, 93, 90.8, 90, 90.3, 90.6, 92.2, 95, 96.7, 96.4, 95.6, 94, 92, 87, 78, 68]      # 直す前の、正面から見た髪のいちばん外（/Q）
HABA_T = [40, 58.5, 69, 76.3, 81, 84, 86, 87.8, 89.4, 90.8, 92.3, 93.7, 95, 96.3, 97.5, 98.7, 99.8, 101.7, 103, 103.8, 104.1, 104, 103, 100.5, 94, 81, 68]      # 正面の設計図の線（下は、後ろの設計図の幅との間）
def narasu():
    """正面と斜めから見た髪の外の線をひと続きにする：こめかみの上の張り出し（斜めでコブに見える）を引き、目から耳の高さの凹みを、耳より後ろの髪だけ外へ出して埋める"""
    from scipy.ndimage import gaussian_filter1d as gf
    iv = np.arange(136, 641, 2.); E_ = np.zeros(len(iv))      # いまの外の線は、その場で測る（束ごとの出入りの波も一緒に消える）
    for p in PARTS:
        if p['name'] in ('hair', 'hair_in', 'bangs') or p['name'][:5] in ('fuda0', 'fuda1', 'fuda_') and p['name'][:7] not in ('fuda_ta', 'fuda_us'):
            T_ = p['V'][p['F']]
            for w in ((1, 0, 0), (0, 1, 0), (0, 0, 1), (.5, .5, 0), (0, .5, .5), (.5, 0, .5), (.25, .75, 0), (0, .25, .75), (.75, 0, .25), (.75, .25, 0), (0, .75, .25), (.25, 0, .75)): q = (T_*A(w)[None, :, None]).sum(1); np.maximum.at(E_, np.clip(((137+(905-q[:, 2])/Q-136)/2).astype(int), 0, len(iv)-1), np.abs(q[:, 0])/Q)
    tn = PC(HABA_V, A(HABA_T)-A(HABA_E))(iv); E_ = np.where(E_ > 20, E_, PC(HABA_V, HABA_E)(iv)); E_ = gf(E_, 5.); k_ = ss(iv, 420, 500); d_ = (PC(HABA_V, HABA_T)(iv)-E_)*(1-k_)+tn*k_; d_[iv < 150] *= 0; e, f = (lambda v: np.interp(v, iv, E_)), (lambda v: np.interp(v, iv, gf(d_, 3.)))
    for p in PARTS:
        n = p['name']; h = n in ('hair', 'hair_in', 'bangs') or n[:4] == 'fuda'; k = n[:4] in ('himo', 'wa_a', 'wa_b', 'sage', 'musu', 'fusa', 'suzu') or n == 'kan'
        if not h and not k: continue
        V = p['V']; v = np.clip(137+(905-V[:, 2])/Q, 136, 640); x = np.abs(V[:, 0])/Q; u = 808+(V[:, 1]-float(Y.HY(808)))/Q
        if k: v = np.minimum(v, 240) if n[:4] == 'himo' else np.full(len(V), 240.)      # 垂れる紐と鈴は、結び目と同じだけ動かす
        d = f(v); d = np.minimum(d, 0) if n[:7] == 'fuda_ta' else d; w = ss(x/e(v), .55, .95) if h else np.ones(len(V)); w = np.where(d > 0, w*(np.maximum(ss(u, 832, 846), 1-ss(v, 196, 214)) if h else 1), w); V[:, 0] += np.sign(V[:, 0])*d*w*Q
        if n == 'bangs' or n[:7] == 'fuda_ne': V[:, 0] -= np.sign(V[:, 0])*np.interp(v, [196, 208, 220, 229, 237, 246], [0, .8, 2.2, 3.8, 5.2, 6. if n == 'bangs' else 3.])*(1-ss(v, 250, 262))*ss(x, 60, 80)*(1-ss(u, 800, 822))*Q      # こめかみの髪の下の端が、段にならず頬へすぼまるように


NANA_V = [150, 158, 166, 174, 182, 190, 198, 206, 214, 222, 230, 238, 246, 254, 262, 270, 278, 286, 294, 302, 318]
NANA_22 = [54, 45.5, 38.6, 32.8, 28, 24, 20.8, 18.4, 16.8, 15.8, 15.3, 15.3, 15.7, 16.4, 17.2, 18, 18.7, 19.4, 20.1, 21.2, 23.8]      # 斜めの設計図（22度と42度）の、奥側の髪の外の線（1コマの横位置）
NANA_42 = [56.5, 46.3, 38.3, 31.8, 26.4, 22, 18.3, 15.5, 13.6, 12.5, 12, 12, 12.6, 13.7, 15.2, 16.8, 18.4, 19.8, 21.2, 23, 25]
def suso():
    """地の髪の裾（耳たぶより下）を、毛束の内側へ引っこめる。毛束とほぼ同じ面にあると、裾の線が後ろ髪の表に細いキズのように透ける"""
    for p in PARTS:
        if p['name'] in ('hair', 'hair_in'):
            V = p['V']; vv = 137+(905-V[:, 2])/Q; ax = np.abs(V[:, 0]); k = ss(vv, 316, 356); V[:, 2] += 14*ss(ax, 34, 46)*ss(vv, 325, 385); q = nz(V[:, :2]-A([0, 6.])); V[:, :2] -= q*(7.5*k)[:, None]


def naname(skull):
    """斜め（22〜42度）のコブと、正面の外の線のガタつきを消す。髪を「高さ×頭のまわりの角度」のなめらかな一枚の伸び縮みで動かす（束ごとに押し引きすると破れるので、しない）"""
    import scipy.ndimage as ni; gf, g2, mc = ni.gaussian_filter1d, ni.gaussian_filter, ni.map_coordinates
    yc = float(Y.HY(795)); hs = [p for p in PARTS if p['name'] in ('hair', 'hair_in', 'bangs') or p['name'][:4] == 'fuda']; vof = lambda V: 137+(905-V[:, 2])/Q
    for p in PARTS:      # 毛束の途中の折れ（耳の下でかくんと曲がる）を、長さの向きにならす
        if p['name'][:4] == 'fuda' and p['name'][:7] not in ('fuda_ta', 'fuda_ne') and p['gs'][0] > 6:
            G = p['V'].reshape(*p['gs'], 3); dz = np.abs(np.diff(G[:, :, 2], axis=0)).mean()/Q; X_ = G[..., 0]; t = np.linspace(0, 1, len(G))[:, None]; ln = X_[:1]*(1-t)+X_[-1:]*t; sm = gf(X_-ln, min(20/max(dz, .5), len(G)/5), axis=0, mode='reflect')+ln; v = 137+(905-G[..., 2])/Q; p['V'][:, 0] = (X_+(sm-X_)*ss(t, 0, .12)*(1-ss(t, .88, 1))*ss(v, 225, 250)*(1-ss(v, 420, 470))).reshape(-1)
    iv = np.arange(120, 501, 4.); it = np.arange(-90, 91, 6.); S_ = np.zeros((len(iv), len(it)))      # 角度は、真横が 0、前が正
    def ugoku(V, S_): th = np.degrees(np.arctan2(-(V[:, 1]-yc), np.abs(V[:, 0]))); k = mc(S_, [(vof(V)-120)/4, (th+90)/6], order=1, mode='nearest'); W = V.copy(); W[:, 0] *= 1+k; W[:, 1] = yc+(V[:, 1]-yc)*(1+k); return W
    P_ = []
    for p in hs:
        T_ = p['V'][p['F']]; P_ += [(T_*A(w)[None, :, None]).sum(1) for w in ((1, 0, 0), (0, 1, 0), (0, 0, 1), (.5, .5, 0), (0, .5, .5), (.5, 0, .5), (.34, .33, .33))] if p['name'][:7] != 'fuda_ne' else [q[vof(q) < 246] for q in (p['V'], T_.mean(1))]
    P_ = np.concatenate(P_); P_ = P_[(vof(P_) > 118) & (vof(P_) < 503)]; b = ((vof(P_)-118)/4).astype(int).clip(0, len(iv)-1); jv = np.clip(iv, 150, 318); f_ = (21.7, 41.9); F0 = PC(HABA_V, HABA_T)(np.clip(iv, 136, 640))*Q; F1, F2 = (PC(NANA_V, c-A(T))(jv)/1.440928+(yc-float(Y.HY(744)))*np.sin(np.radians(a)) for c, T, a in ((70.6, NANA_22, f_[0]), (51.7, NANA_42, f_[1])))
    for rep in range(14):
        W = ugoku(P_, S_); dS, wS = np.zeros_like(S_), np.zeros_like(S_)+.15
        for dg in (0, 8, 15, 22, 29, 36, 42):
            a = np.radians(dg); h = np.full(len(iv), -1e9); np.maximum.at(h, b, np.abs(W[:, 0])*np.cos(a)-(W[:, 1]-yc)*np.sin(a)); ok = h > 5; h = gf(np.interp(iv, iv[ok], h[ok]), 1.)
            go = F0*(dg-f_[0])*(dg-f_[1])/(f_[0]*f_[1])+F1*dg*(dg-f_[1])/(f_[0]*(f_[0]-f_[1]))+F2*dg*(dg-f_[0])/(f_[1]*(f_[1]-f_[0])); r = (go-h)/h; r = np.where((r < 0) & (dg > 0), r, r)*ss(iv, 142, 156)*(1-(ss(iv, 296, 318) if dg else ss(iv, 420, 470))); g = np.exp(-.5*((it-dg)/(9 if dg else 6.5))**2); dS += r[:, None]*g; wS += g
        S_ = np.clip(S_+.7*g2(dS/wS, (1.1, .8), mode='nearest'), -.09, .07)
    S_ = g2(S_, (1.3, .8), mode='nearest'); mu = [p for p in PARTS if p['name'] == 'musubi'][0]['V'].mean(0)[None]; dm = ugoku(mu, S_)-mu
    for p in PARTS:
        if any(p is q for q in hs) or p['name'][:4] == 'himo': p['V'] = ugoku(p['V'], S_)
        elif p['name'][:4] in ('wa_a', 'wa_b', 'sage', 'musu', 'fusa', 'suzu') or p['name'] == 'kan': p['V'] = p['V']+dm
    for p in hs:      # 頬の前へ下りる束は、肌に触れたら、横一列をまとめて外へ（点ごとに押すと裂ける）
        if p['name'][:4] != 'fuda' or p['gs'][0] < 12: continue
        G = p['V'].reshape(*p['gs'], 3).copy(); v = 137+(905-G[..., 2])/Q; u = 808+(G[..., 1]-float(Y.HY(808)))/Q
        if not ((v > 235) & (v < 330) & (u < 806)).any() or np.abs(np.diff(v.mean(1))).mean() < .5: continue
        dz = np.abs(np.diff(v.mean(1))).mean(); no = np.where(G[..., :1] < 0, -1, 1)*A([.72, 0, 0])+A([0, -.69, 0])
        for _ in range(5): ds, i = skull.t.query(G); e = np.where((ds < 12) & (u < 812), np.clip(1.5*Q-((G-skull.c[i])*skull.n[i]).sum(2), 0, 3), 0).max(1); e = gf(ni.maximum_filter1d(e, max(int(8/dz), 1)), 5/dz, mode='nearest'); G += e[:, None, None]*no
        p['V'] = G.reshape(-1, 3)


def himo():
    """赤い組紐と鈴（本人の左）"""
    def on(u, v, off=4.6):      # 横の絵の点を、髪の面の上へ
        a = np.linspace(.05, np.pi-.05, 400); p = shell(a, np.full(400, float(v)), off); return p[np.abs(p[:, 1]-float(Y.HY(u))).argmin()]
    cord = lambda n, P, m=22, r=1.32, w='himo': put(n, tube(spline(P, m), np.full(m, r), 7), 'himo', (int(12*m), 44), tex='extra', w=w); kx = on(833, 236)[0]-3.2; k = lambda u, v, d=0.: A([kx+d, float(Y.HY(u-14.5)), float(Y.HZ(v-6))])
    cord('himo_a', [on(778, 191, .8), on(791, 206), on(804, 218), on(818, 229, 3.6), k(845, 243)]); cord('himo_b', [on(859, 206, 1.2), on(855, 215), on(847, 226, 3.6), k(845, 243)])
    cord('wa_a', [k(845, 243), k(829, 249, 3), k(816, 260, 4.5), k(813, 272, 5), k(821, 277, 5), k(831, 271, 4), k(840, 257, 3), k(845, 244, 1.5)], 26, w='wa'); cord('wa_b', [k(845, 243), k(862, 245, 4), k(876, 254, 7), k(879, 265, 8), k(869, 268, 7), k(857, 257, 4.5), k(846, 245, 1.5)], 26, w='wa')
    cord('sage_a', [k(845, 246, 2), k(845, 256, 3.2), k(845.5, 280, 4.2), k(846, 305, 5), k(847, 326, 5.6)], 26, w='sage_a'); cord('sage_b', [k(847, 246, 2), k(857, 266, 5), k(859.5, 285, 7), k(864, 302, 8), k(868, 315, 9)], 22, w='sage_b')
    a = np.linspace(0, 1, 9); S = lambda n, c, d, R, H_, mat, wh, w: put(n, tube([c+A(d)*h for h in H_], R, 11), mat, wh, tex='extra', w=w)
    S('musubi', k(845, 247.5, 2.4), (0, 0, 1.), [.5, 2.2, 3., 3.1, 2.3, .5], [-3.6, -3, -1, 1, 3, 3.6], 'himo', (90, 60), 'himo')
    for n, c, w in (('fusa_a', k(847, 325, 5.6), 'sage_a'), ('fusa_b', k(868, 314, 9), 'sage_b')): S(n, c, (0, 0, -1.), [.6, 2.1, 2.1, 1.7, 2.3, 2.9, 3.0, .4], [-.6, .6, 2.6, 3.4, 5.6, 10, 14.6, 15], 'fusa', (110, 130), w)
    c = k(849, 263, 4.6); t = np.linspace(0, np.pi, 15); r = 4.9; put('suzu', tube([c+[0, 0, r*np.cos(q)] for q in t], r*np.maximum(np.sin(t), .02)*(1+.05*np.exp(-((t-1.5)/.07)**2)), 24, up=(1, 0, 0)), 'suzu', (260, 150), tex='extra', w='suzu'); put('kan', tube([c+[0, 1.2*np.cos(q), 5.+1.2*np.sin(q)] for q in np.linspace(0, 2*np.pi, 11)], .45, 6, up=(1, 0, 0)), 'suzu', (60, 20), tex='extra', w='suzu')


def chest():
    """襟の中に見える首の付け根と胸元（鎖骨まで）"""
    a = np.linspace(-np.pi, np.pi, 81); zz = np.linspace(757, 711, 29); G = []
    for z in zz: w, f, b = neck_ring(z); x, y = ring(a, w, f, b, 2.1); y = y-sakotsu(x, z)*(y < 5)+(y < 5)*5*(1-ss(z, 712, 719)); G.append(np.stack([x, y, np.full(81, float(z))], 1))
    put('mune', A(G), 'mune', (420, 200), tex='face', w='neck')
    an_ = np.linspace(0, 2*np.pi, 25); put('eriura', A([[(np.cos(t)*72*r_, 8+np.sin(t)*42*r_, 706.) for t in an_] for r_ in (.02, .5, .9)]+[[(np.cos(t)*62, 8+np.sin(t)*36, 706+h_*float(ss(np.sin(t), -.55, -.25))) for t in an_] for h_ in (8., 23.)]), 'eriin', (60, 40), w='torso', face=(0, 0, 1.))      # 襟の内側から、服の中の向こうが透けて見えないためのふた


NR = A([(790, 24.4, -11.4, 33), (773, 24.6, -11.4, 33.5), (764, 24.8, -11.2, 34), (757, 25.6, -10.6, 34), (751, 27.6, -10., 34), (746, 30.8, -9.6, 33.5), (740, 36, -9.8, 32), (734, 41.5, -11.5, 32), (727, 46, -16.5, 31), (720, 48.5, -25, 30), (712, 49, -37.5, 29), (702, 49, -46, 28)])
def neck_ring(z):
    """首から肩への広がり：高さ → 半幅・前・後ろ（正面の顔の設計図から測った。首は下へ向かってなだらかに肩へ流れる）"""
    q = NR[::-1]; return [PC(q[:, 0], q[:, k])(z) for k in (1, 2, 3)]


def sakotsu(x, z):
    """鎖骨の盛り上がり（前へ出る量）。のどの下のくぼみと、耳の下から鎖骨へ下りる筋も"""
    a = np.abs(x); l = 727.8+.10*(a-6)+.004*np.maximum(a-14, 0)**2; e = ss(a, 3.5, 8)*(1-ss(a, 40, 48)); s = (z-731)/16.; m = 6+9.5*np.clip(s, 0, 1.6); return 1.9*np.exp(-((z-l)/2.1)**2)*e-1.5*np.exp(-((z-l-6)/4.)**2)*ss(a, 12, 20)*(1-ss(a, 34, 44))-1.5*np.exp(-(a/4.5)**2-((z-730.5)/3.6)**2)+.9*np.exp(-((a-m)/2.4)**2)*ss(z, 729, 734)*(1-ss(z, 748, 757))


def eyes(X, F):
    """まぶたの奥の目の玉の前と、唇の合わせ目の奥"""
    T = tris(X); o = []
    for g in (-1, 1):
        cx, cz = g*36*Q, float(Y.HZ(270.8)); a, b = np.meshgrid(np.sort(np.r_[-1.34, -1.22, -1.1, np.linspace(-1, 1, 22)]*g), np.linspace(-1, 1, 13)); P = np.stack([cx+a*13.6, H.tama(np.abs(cx+a*13.6)/Q, 137+(905-(cz+b*8.6))/Q)*Q, cz+b*8.6], 2); i = quads(13, 25); B_ = P.copy(); B_[..., 1] = np.maximum(P[..., 1]+1.2, (-73.+(np.abs(P[..., 0])/Q-22)*.36+2.6)*Q); o.append(('eye_'+'LR'[g < 0], np.r_[P.reshape(-1, 3), B_.reshape(-1, 3)], np.r_[i, i+13*25]))      # 後ろの一枚は、まぶたとの間から向こうが透けないための裏当て
    a, b = np.meshgrid(np.linspace(-1, 1, 17), np.linspace(-1, 1, 5)); yy = A([np.nanmin([front(X, T, x*13.4, float(Y.HZ(338))+e) for e in (2.4, -2.4)]) for x in np.linspace(-1, 1, 17)]); P = np.stack([a*12.6, yy[None]+3.2+2*b*b+a*0, float(Y.HZ(338))+b*2.2], 2); o.append(('mouth', P.reshape(-1, 3), quads(5, 17))); return o


def everything():
    PARTS.clear(); X, F, uv, UV = H.head(); t, a, b = jacket(); sol = Solid([t, a, b]); c = collar(sol); full = Solid([t, a, b, c, PARTS[-1]]); tie(sol); tag(); skirt(); legs(); chest(); Fh = F[(X[F][:, :, 2].min(1) > 735)]; T = np.r_[Fh[:, [0, 1, 2]], Fh[:, [0, 2, 3]]]; T = T[np.abs(X[T][:, :, 0]).max(1) < 46.5]; sk = Solid([dict(V=X, F=T)])
    if (sk.n*(sk.c-[0, 0, 820])).sum() < 0: sk.n *= -1
    hair(full, sk); himo(); narasu(); naname(sk); suso(); matsuge(X, F); t['F'] = t['F'][t['V'][t['F']][:, :, 2].min(1) < Y.Z(166)]; return PARTS, X, F, uv, UV


if __name__ == '__main__':
    P, X, F, uv, UV = everything(); print(len(P), '部品', sum(len(p['F']) for p in P), '面'); import pickle; pickle.dump((P, X, F, uv, UV), open(os.environ['WORK']+'/yoko_shape.pkl', 'wb'))
