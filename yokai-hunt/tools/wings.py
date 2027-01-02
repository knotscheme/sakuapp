"""翼と羽団扇。羽は一枚ずつ別の薄い板で、絵は1枚の「羽の絵」（wing）を共用する。
絵の上半分=広げた翼の覆い羽（art/raw/tengu_wing.jpg）、下半分=描いた風切羽 6種と、団扇の柄・紐。"""
import os, cv2, numpy as np
from scipy import ndimage as ndi
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = 1024
# 絵の中の座標（tengu_wing.jpg の右の翼）→ 翼の座標：u 外へ, v 上へ（根元が原点、440px=1）
uv0 = lambda p: ((p[0]-555)/440, (222-p[1])/440)
SLAB = [(536, 215), (548, 190), (575, 182), (612, 186), (655, 166), (700, 134), (735, 128), (790, 152), (830, 178), (872, 212), (905, 246), (900, 285), (866, 340), (842, 338), (800, 318), (752, 300), (704, 330), (652, 336), (604, 330), (566, 322), (544, 280)]
J = dict(A=(565, 215), B=(640, 226), C=(722, 160), S=(668, 214), P=(800, 200), Q=(850, 232))      # 骨：付け根, 肘, 手首, 次列, 初列の内と外
PRI = [((812, 232), (820, 408)), ((820, 226), (858, 428)), ((828, 220), (912, 456)), ((836, 216), (956, 462)), ((844, 214), (986, 438)), ((850, 212), (994, 386)), ((856, 210), (972, 306)), ((800, 236), (790, 396))]
SEC = [((x+8, 250-(x > 690)*30), (x, 372+14*np.sin(i*1.9)+i*1.2)) for i, x in enumerate(range(568, 780, 25))]


def paint(seed=4):
    """羽の絵 1024x1024：色(BGR)と粗さ"""
    g = np.random.default_rng(seed); src = cv2.imread(f'{ROOT}/art/raw/tengu_wing.jpg'); im = np.zeros((T, T, 3), np.float32); im[:] = (42, 38, 36)
    lab = src.astype(float); m = np.linalg.norm(lab-A([230, 230, 230]), axis=2) > 46; m = ndi.binary_erosion(ndi.binary_fill_holes(m), iterations=3); q = src[tuple(ndi.distance_transform_edt(~m, return_distances=False, return_indices=True))]
    c = q[110:366, 520:1000]; c = cv2.resize(c, (960, 512), interpolation=cv2.INTER_CUBIC).astype(np.float32); im[:512, :960] = c*1.05; im[:512, 960:] = c[:, -1:]      # 覆い羽
    pr = cv2.imread(f'{ROOT}/art/raw/ch2_props.jpg').astype(np.float32); mk = pr.mean(2) < 120; mk = ndi.binary_erosion(mk, iterations=1)      # 風切羽：団扇の絵から一枚ずつ真っすぐに写し取る
    for k, (a, b, hw) in enumerate((((537, 262), (563, 60), 21), ((549, 262), (613, 57), 24), ((517, 268), (515, 72), 20), ((565, 268), (653, 86), 22), ((497, 272), (474, 101), 18), ((578, 280), (689, 125), 21))):
        a, b = A(a, float), A(b, float); v, u = np.mgrid[0:512, 0:128].astype(np.float32); t = .06+.94*v/512; e = (u-64)/64*hw; d = (b-a)/np.hypot(*(b-a)); X, Y = a[0]+(b-a)[0]*t-d[1]*e, a[1]+(b-a)[1]*t+d[0]*e
        q = np.stack([ndi.map_coordinates(pr[..., c], [Y, X], order=1) for c in range(3)], 2); m = ndi.map_coordinates(mk.astype(float), [Y, X], order=1) > .6; m[:, :3] = m[:, -3:] = False; m &= np.abs(u-64) < 58; ax = np.abs(u-64) < 5; m |= ax & (v < 470); i = ndi.distance_transform_edt(~m, sampling=(3, 1), return_distances=False, return_indices=True); q = q[tuple(i)]; q = q+ndi.gaussian_filter1d(g.normal(size=(512, 128)), 2.2, axis=0)[..., None]*3
        im[512:, k*128:(k+1)*128] = np.clip(q*1.30+4, 8, 190)
    y, x = np.mgrid[0:512, 0:128].astype(np.float32); gr = ndi.gaussian_filter(g.normal(size=(512, 128)), (22, 1.1)); gr /= gr.std(); im[512:, 768:896] = A([44, 66, 96])*(1+.20*gr)[..., None]      # 木
    ro = np.sin((x+y*.55)*.42); im[512:, 896:] = A([96, 134, 158])*(.72+.26*ro+.10*g.normal(size=(512, 128)))[..., None]; im[960:, 896:] = A([46, 42, 128])*(.9+.2*g.random((64, 128)))[..., None]      # 縄と、朱の房
    im = np.clip(im, 0, 255); gy = cv2.cvtColor(im.astype(np.float32), cv2.COLOR_BGR2GRAY)/255; hgt = np.clip(gy-ndi.gaussian_filter(gy, 7), -.12, .12); gx, gz = cv2.Sobel(hgt, cv2.CV_32F, 1, 0)/8, cv2.Sobel(hgt, cv2.CV_32F, 0, 1)/8; nm = np.stack([-gx*7, gz*7, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    rgh = np.full((T, T), .62, np.float32); rgh[512:, :768] = .46; rgh[512:, 768:] = .8; return im.astype(np.uint8), (nm[..., ::-1]*255).astype(np.uint8), (rgh*255).astype(np.uint8)


def feather(a, b, w, k, y0, bow=0., tip=.55, m=5):
    """根元 a から先 b への一枚。二次元(u,v)と奥行き y。→ 頂点(u,y,v), 面, 絵の座標"""
    a, b = A(a, float), A(b, float); d = b-a; L = np.hypot(*d); d /= L; n = A([-d[1], d[0]]); V, U, F = [], [], []
    ts = np.linspace(0, 1, m+1)
    for i, t in enumerate(ts):
        hw = w*(.34+.66*min(t/.3, 1))*(1 if t < tip else max(1-((t-tip)/(1-tip))**2.2, .04)); c = a+d*L*t+n*bow*L*np.sin(np.pi*t*.5)**2; 
        for s in (-1, 0, 1): V.append((*(c+n*s*hw), y0-(s == 0)*.004-.0015*i)); U.append(((k*128+64+s*min(60, 60*hw/w))/T, 1-(512+8+t*498)/T))
    V = A([(p[0], p[2], p[1]) for p in V])
    for i in range(m):
        for s in range(2): p = i*3+s; F += [(p, p+1, p+4), (p, p+4, p+3)]
    F = A(F, np.int32); q = len(V); V2 = V+[0, .003, 0]; return np.r_[V, V2], np.r_[F, F[:, ::-1]+q], A(U+U)


def slab(thick=.055):
    """覆い羽の厚み。前縁は丸く、後ろは薄い"""
    P = A([uv0(p) for p in SLAB]); nu, nv = 18, 7; us = np.linspace(P[:, 0].min()+.004, P[:, 0].max()-.004, nu); pf = (P*1000).astype(np.float32).reshape(-1, 1, 2); V, U, F = [], [], []
    vv = np.linspace(-.35, .25, 1201); g = []
    for u in us: k = A([cv2.pointPolygonTest(pf, (float(u*1000), float(q*1000)), False) >= 0 for q in vv]); g.append((vv[k].max(), vv[k].min()) if k.any() else (0, -.1))
    for sd in (0, 1):
        for i, u in enumerate(us):
            hi, lo = g[i]
            for j in range(nv): t = j/(nv-1); v = hi*(1-t)+lo*t; h = thick*(1-.62*(i/(nu-1)))*np.sqrt(np.sin(np.pi*min(.06+t*.62, 1))+.02)*(1-.75*t)*1.15*(0 < j < nv-1 or .35); V.append((u, (-h if sd == 0 else h)-.004*0, v)); x, y = u*440+555, 222-v*440; U.append(((x-520)*2/T, 1-(y-110)*2/T))
    N = nu*nv; q = lambda s, i, j: s*N+i*nv+j
    for i in range(nu-1):
        for j in range(nv-1): a, b, c, d = q(0, i, j), q(0, i+1, j), q(0, i+1, j+1), q(0, i, j+1); F += [(a, d, c), (a, c, b)]; a, b, c, d = a+N, b+N, c+N, d+N; F += [(a, c, d), (a, b, c)]
    for i in range(nu-1): F += [(q(0, i, 0), q(0, i+1, 0), q(1, i+1, 0)), (q(0, i, 0), q(1, i+1, 0), q(1, i, 0)), (q(0, i, nv-1), q(1, i, nv-1), q(1, i+1, nv-1)), (q(0, i, nv-1), q(1, i+1, nv-1), q(0, i+1, nv-1))]
    for j in range(nv-1): F += [(q(0, 0, j), q(1, 0, j), q(1, 0, j+1)), (q(0, 0, j), q(1, 0, j+1), q(0, 0, j+1)), (q(0, nu-1, j), q(1, nu-1, j+1), q(1, nu-1, j)), (q(0, nu-1, j), q(0, nu-1, j+1), q(1, nu-1, j+1))]
    return A(V), A(F, np.int32), A(U)


BN = ('WA', 'WB', 'WC', 'WS', 'WP', 'WQ'); st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1))
def wing(sg, root, size):
    """一枚の翼 → 頂点(px), 面, 絵, 骨の重み {名前: 列}。sg: 本人の左が+1"""
    Vs, Fs, Us, Ws, b = [], [], [], [], 0
    def add(V, F, U, W): nonlocal b; Vs.append(V); Fs.append(F+b); Us.append(U); Ws.append(W); b += len(V)
    V, F, U = slab(); u, v = V[:, 0], V[:, 2]; W = np.zeros((len(V), 6)); jb, jc, jp = [uv0(J[k]) for k in 'BCP']; low = st((-.04-v)/.12)
    b1 = st((u-jb[0]+.05)/.10); c1 = st((u-jc[0]+.05)/.10); p1 = st((u-jp[0]+.03)/.10); W[:, 0] = 1-b1; m = b1*(1-c1); W[:, 1] = m*(1-low); W[:, 3] = m*low; W[:, 2] = c1*(1-p1); W[:, 4] = c1*p1*.6; W[:, 5] = c1*p1*.4; add(V, F, U, W)
    for i, (a, t) in enumerate(SEC): V, F, U = feather(uv0(a), uv0(t), .040, i % 6, .012+.0035*(i % 3)+i*.0006, bow=.02, tip=.72); W = np.zeros((len(V), 6)); k = float(st((t[0]-660)/110)); W[:, 3] = 1-k; W[:, 4] = k; add(V, F, U, W)
    o = sorted(PRI, key=lambda p: -p[1][1] if p[1][0] < 960 else p[1][1]-1000); L = sorted(PRI, key=lambda p: np.arctan2(p[1][1]-p[0][1], p[1][0]-p[0][0]))
    for i, (a, t) in enumerate(L): V, F, U = feather(uv0(a), uv0(t), .036, (i+2) % 6, .016+.0045*i, bow=-.05, tip=.6, m=6); W = np.zeros((len(V), 6)); k = i/(len(L)-1); W[:, 5] = 1-k; W[:, 4] = k; add(V, F, U, W)
    V = np.concatenate(Vs); F = np.concatenate(Fs); U = np.concatenate(Us); V[:, 1] += .16*np.clip(V[:, 0], 0, 2)**2; V = V*size; V[:, 0] *= sg; F = F if sg > 0 else F[:, ::-1]; return V+A(root, float), F, U, np.concatenate(Ws)
def joints(sg, root, size):
    o = {}
    for n, k, p in (('WA', 'A', None), ('WB', 'B', 'WA'), ('WC', 'C', 'WB'), ('WS', 'S', 'WB'), ('WP', 'P', 'WC'), ('WQ', 'Q', 'WC')): u, v = uv0(J[k]); o[n] = (p, A([sg*u, .16*max(u, 0)**2, v])*size+A(root, float))
    return o


def fold(f, sg=1, flap=0., sweep=0., pitch=0.):
    """畳み具合 f(0=広げる,1=畳む) → 骨ごとの角度（度, y軸まわり）。flap 前後のあおぎ, sweep 上げ下げ"""
    q = {'WA': (pitch, 34*f-sweep, -(-10+58*f)+flap), 'WB': (0, -56*f, 0), 'WC': (0, 78*f, 0), 'WS': (0, 20*f, 0), 'WP': (0, -62*f, 0), 'WQ': (0, -14*f, 0)}; return {k: (v[0], sg*v[1], sg*v[2]) for k, v in q.items()}


def fan(size=1.):
    """羽団扇：持ち手の握る所が原点、先が +z。大きさ1で全長ほぼ1.35"""
    Vs, Fs, Us, b = [], [], [], 0
    def add(V, F, U): nonlocal b; Vs.append(V); Fs.append(F+b); Us.append(U); b += len(V)
    for i in range(11): a = np.radians((i-5)*15.5); r = .80-.10*abs(i-5)/5; V, F, U = feather((.03*np.sin(a), .34+.03*np.cos(a)), (np.sin(a)*r, .34+np.cos(a)*r), .085, i % 6, (.006 if i % 2 else -.006)-.0012*i, bow=.02*np.sign(i-5), tip=.62); add(V, F, U)
    def rod(z0, z1, r0, r1, u0, u1, v0=520, v1=940, n=8, m=4):
        V, U, F = [], [], []
        for i in range(m+1):
            t = i/m; r = r0+(r1-r0)*t
            for j in range(n+1): q = 2*np.pi*j/n; V.append((r*np.cos(q), r*np.sin(q)*.8, z0+(z1-z0)*t)); U.append(((u0+(u1-u0)*j/n)/T, 1-(v0+(v1-v0)*t)/T))
        k = n+1
        for i in range(m):
            for j in range(n): p = i*k+j; F += [(p, p+1, p+1+k), (p, p+1+k, p+k)]
        for q0, s in ((0, -1), (m*k, 1)):
            c = len(V); V.append((0, 0, z0 if s < 0 else z1)); U.append(U[q0])
            for j in range(n): F.append((c, q0+j+1, q0+j) if s < 0 else (c, q0+j, q0+j+1))
        add(A(V), A(F, np.int32), A(U))
    rod(-.26, .30, .030, .024, 772, 892); rod(.24, .40, .030, .092, 900, 1020, 520, 700); rod(-.20, -.17, .036, .036, 900, 1020, 962, 1000, m=1); rod(-.20, -.40, .012, .030, 900, 1020, 962, 1020, m=3)
    V = np.concatenate(Vs)*size; return V, np.concatenate(Fs), np.concatenate(Us)
