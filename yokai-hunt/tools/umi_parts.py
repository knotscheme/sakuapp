"""海坊主の小物：体に沿う縄・割れた板・ひし形の網・大小のフジツボ・まぶた。ch7_shape.py から使う。
縄と板は、同じ一枚の絵（タイル）を、縄の周りと長さに合わせて巻く。貼り方は $WORK/umi_tile.npz に残し、uv7.py が使う"""
import os, numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator as pchip
from sculpt import normals
A = np.array; un = lambda v: v/(np.linalg.norm(v)+1e-9)
STEP = 10.      # より目一つ分の長さ。絵一枚に、四つ分


def outer(parts):
    """体の外から見える面だけの点と向き。parts: [(Field, (点, 面))]。重なって中に隠れた面は捨てる"""
    P, N = [], []
    for i, (s, (v, f)) in enumerate(parts):
        n = normals(v, f); k = np.ones(len(v), bool)
        for j, (q, _) in enumerate(parts):
            if j != i: k &= ndi.map_coordinates(q.f, ((v-q.lo)/q.h).T, order=1, mode='constant', cval=30.) > -1.
        P.append(v[k]); N.append(n[k])
    P, N = np.concatenate(P), np.concatenate(N); return P, N, cKDTree(P)


def even(P, step):
    P = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return pchip(u, P)(np.linspace(0, u[-1], max(4, int(round(u[-1]/step))+1)))


def height(SK, q):
    """体の表からの高さと、その向き"""
    P, N, t = SK; d, i = t.query(q, 6); w = 1/(d+1.); w /= w.sum(1, keepdims=True); n = (N[i]*w[..., None]).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True)+1e-9; return ((q-(P[i]*w[..., None]).sum(1))*n).sum(1), n


def hug(SK, P, off, it=90, reach=26.):
    """道筋を、張った縄のように滑らかにしながら、体の表へ押し付ける。両端は、表に乗せるだけで動かさない"""
    q = even(P, 5.); loop = np.linalg.norm(q[0]-q[-1]) < 1.
    for i in range(it):
        a = np.r_[q[-2:-1], q, q[1:2]] if loop else np.r_[2*q[:1]-q[1:2], q, 2*q[-1:]-q[-2:-1]]; l = (a[:-2]+a[2:])/2-q; l[[0, -1]] *= loop; q = q+l*.55; h, n = height(SK, q); g = np.where(h < off, off-h, np.maximum(off-h, -reach)*.30); q = q+n*(g*.8)[:, None]
        if loop: q[-1] = q[0]
    if len(q) > 9: q[1:-1] = ndi.gaussian_filter1d(q, 2.6, axis=0, mode='wrap' if loop else 'nearest')[1:-1]
    return q


class Tiled:
    """絵一枚を繰り返し巻く部品を集める"""
    def __init__(s): s.V, s.F, s.U, s.K, s.b, s.C = [], [], [], [], 0, []
    def add(s, V, F, U, K): s.V.append(V); s.F.append(F+s.b); s.U.append(U); s.K.append(K); s.b += len(V)
    def mesh(s): return np.concatenate(s.V), np.concatenate(s.F).astype(np.int32)
    def tile(s): return np.concatenate(s.U).reshape(-1, 2), np.repeat(np.concatenate(s.K), 3)


def rope(T, P, r, n=7, fine=1, var=None, ends=.55):
    """より縄。var(点) → 絵の種類（0 乾いた・1 藻の付いた・2 濡れた）"""
    T.C.append(even(P, 6.)); m = max(3, int(round(np.linalg.norm(np.diff(A(P, float), axis=0), axis=1).sum()/STEP*fine))); q = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; q = pchip(u, q)(np.linspace(0, u[-1], m+1)); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    e = un(np.cross(t[0], [.31, .52, .79])); E = []
    for i in range(m+1): e = un(e-t[i]*(e@t[i])); E.append(e)
    E = A(E); B = np.cross(t, E); a = np.arange(n)*2*np.pi/n; R = np.full(m+1, float(r)); R[[0, -1]] *= ends; V = q[:, None]+(E[:, None]*np.cos(a)[None, :, None]+B[:, None]*np.sin(a)[None, :, None])*R[:, None, None]; V = np.r_[V.reshape(-1, 3), q[:1]-t[:1]*r*.4, q[-1:]+t[-1:]*r*.4]; F, U, K = [], [], []; c = 4*fine; k0 = (m+1)*n
    kind = np.zeros(m, int) if var is None else var((q[1:]+q[:-1])/2)
    for i in range(m):
        b0 = (i % c)/c; b1 = b0+1/c
        for j in range(n): x, y = i*n+j, i*n+(j+1) % n; a0, a1 = j/n, (j+1)/n; F += [(x, y, y+n), (x, y+n, x+n)]; U += [((a0, b0), (a1, b0), (a1, b1)), ((a0, b0), (a1, b1), (a0, b1))]; K += [kind[i]]*2
    for j in range(n): F += [(k0, (j+1) % n, j), (k0+1, m*n+j, m*n+(j+1) % n)]; U += [((.5, .3), (.6, .32), (.5, .34)), ((.5, .3), (.5, .34), (.6, .32))]; K += [kind[0], kind[-1]]
    T.add(V, A(F, np.int32), A(U, float), A(K))


def coil(c, ax, R, turns=1., n=16, tilt=0., sq=1., lead=0.):
    """結び目の一巻き：軸 ax のまわりの輪。lead は、一巻きで進む長さ"""
    ax = un(A(ax, float)); u = un(np.cross(ax, [.13, -.98, .17])); w = np.cross(ax, u); t = np.linspace(0, 2*np.pi*turns, int(n*turns)+1); return A(c, float)+R*(np.cos(t)[:, None]*u+np.sin(t)[:, None]*w*sq)+ax*(tilt*np.sin(t)+lead*(t/(2*np.pi)-turns/2))[:, None]


def plank(T, a, b, w, th, up, g):
    """幅のある一枚板。木目に沿って一か所で割れ、割れ目は片方の端へ向かって開く。両端は折れてぎざぎざ"""
    a, b = A(a, float), A(b, float); L = np.linalg.norm(b-a); d = (b-a)/L; up = un(up-d*(up@d)); s = np.cross(d, up); v = int(g.integers(3)); cut = g.uniform(-.25, .25); end = g.random() < .5; U_ = A([0, .10, .3, .52, .75, .9, 1.])
    for i, (y0, y1) in enumerate(((-1., cut), (cut, 1.))):      # 割れた二枚。間に、細い割れ目
        n = 6; y = np.linspace(y0, y1, n); e0, e1 = [g.uniform(-3, 15, n)*np.where(np.arange(n) % 2, 1., .25) for _ in (0, 1)]; V = []
        for u in U_:
            o = (1-u if end else u); gap = (.35+4.2*np.clip(o-.35, 0, 1)**1.5)*(1 if i else -1); x = -e0*(1-u)**6+(L+e1*1.)*u-e1*u*(1-u**5); k = 1-.55*(abs(u-.5) > .49); c = a+d*x[:, None]+s*((y*w+gap)*(1-.03*(abs(u-.5) > .49)))[:, None]+up*(g.normal(size=n)*.25-1.1*y**2+(.8 if i else -.4)*o)[:, None]; V += [c+up*th*.5*k, c-up*th*.5*k]
        V = np.concatenate(V); m = len(U_); F, U = [], []; I = lambda r, q, j: (r*2+q)*n+j; X = lambda y_, q: (.02 if q == 0 else .52)+.44*(y_*.5+.5); B = lambda r: U_[r]*.84*min(1, L/170)+.08
        def quad(p, uv): F.extend([(p[0], p[1], p[2]), (p[0], p[2], p[3])]); U.extend([(uv[0], uv[1], uv[2]), (uv[0], uv[2], uv[3])])
        for r in range(m-1):
            for j in range(n-1): quad((I(r, 0, j), I(r, 0, j+1), I(r+1, 0, j+1), I(r+1, 0, j)), ((X(y[j], 0), B(r)), (X(y[j+1], 0), B(r)), (X(y[j+1], 0), B(r+1)), (X(y[j], 0), B(r+1)))); quad((I(r, 1, j+1), I(r, 1, j), I(r+1, 1, j), I(r+1, 1, j+1)), ((X(y[j+1], 1), B(r)), (X(y[j], 1), B(r)), (X(y[j], 1), B(r+1)), (X(y[j+1], 1), B(r+1))))
            quad((I(r, 1, 0), I(r, 0, 0), I(r+1, 0, 0), I(r+1, 1, 0)), ((.505, B(r)), (.475, B(r)), (.475, B(r+1)), (.505, B(r+1)))); quad((I(r, 0, n-1), I(r, 1, n-1), I(r+1, 1, n-1), I(r+1, 0, n-1)), ((.475, B(r)), (.505, B(r)), (.505, B(r+1)), (.475, B(r+1))))
        for j in range(n-1): quad((I(0, 1, j), I(0, 1, j+1), I(0, 0, j+1), I(0, 0, j)), ((.47, .03), (.50, .03), (.50, .05), (.47, .05))); quad((I(m-1, 0, j), I(m-1, 0, j+1), I(m-1, 1, j+1), I(m-1, 1, j)), ((.47, .95), (.50, .95), (.50, .97), (.47, .97)))
        F = A(F, np.int32); U = A(U, float)
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0), np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])).sum() < 0: F, U = F[:, ::-1], U[:, ::-1]
        T.add(V, F, np.clip(U, 0, 1), np.full(len(F), v))


def blade(P, w, q, twist=0., m=8, t=.45, prof=(.42, .95, 1., .86, .62, .36, .16)):
    """柔らかい葉：なめらかに曲がり、ゆるくねじれ、先は一点へ細く消える。表と裏の二枚を、先でつなぐ"""
    P = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; C = ndi.gaussian_filter1d(pchip(u, P)(np.linspace(0, u[-1], 4*m+1)), 3.4, axis=0, mode='nearest')[::4]; C[0] = P[0]; T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)+1e-9; W = w*np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(prof)), prof); V = []
    for i in range(m): s = un(np.cross(q, T[i])); n = np.cross(T[i], s); a = twist*i/m; s, n = s*np.cos(a)+n*np.sin(a), n*np.cos(a)-s*np.sin(a); V += [C[i]-s*W[i]+n*t, C[i]+s*W[i]+n*t, C[i]-s*W[i]-n*t, C[i]+s*W[i]-n*t]
    V.append(C[m]); F = []
    for i in range(m-1): a = i*4; F += [(a, a+1, a+5), (a, a+5, a+4), (a+3, a+2, a+6), (a+3, a+6, a+7)]
    a = (m-1)*4; F += [(a, a+1, m*4), (a+3, a+2, m*4)]; V, F = A(V), A(F, np.int32); f = V[F[0]]; n0 = V[0]-V[2]; return V, F if np.cross(f[1]-f[0], f[2]-f[0])@n0 > 0 else F[:, ::-1]


def net(SK, ray, P, nu, nv, g, r=1.1, sag=3., fray=(10, 34), torn=.3):
    """ひし形の網。四隅 P の間へ、目をそろえて張り、体から少し浮かせてたるませる。下の端は、ほつれる"""
    from mob_shape import tube
    a, b, c, d = [A(q, float) for q in P]; u, v = np.linspace(0, 1, nu), np.linspace(0, 1, nv); G = A([[(a*(1-s)+b*s)*(1-t)+(d*(1-s)+c*s)*t for s in u] for t in v]); G = A([[ray(q) for q in l] for l in G]); G[..., 2] -= (v[:, None]**1.5*np.abs(np.sin(u*np.pi*2.5+.4))[None])*13
    for _ in range(12):
        G[1:-1] = ndi.gaussian_filter1d(G, .9, axis=1, mode='nearest')[1:-1]*.5+G[1:-1]*.5; G[1:-1] = (G[:-2]+G[2:])/4+G[1:-1]/2; h, n = height(SK, G.reshape(-1, 3)); want = np.broadcast_to(2.2+sag*np.sin(np.pi*np.clip(v*.9+.05, 0, 1))[:, None], G.shape[:2]).ravel(); G = G+(n*(want-h)[:, None]*.7).reshape(G.shape)
    o = []
    def cord(i, j, e):
        Q = []
        while 0 <= i < nu and j < nv:
            if j == nv-1 and g.random() < torn: break
            Q.append(G[j, i]); i += e; j += 1
        if len(Q) < 2: return
        Q = A(Q); S = Q; w = np.full(len(S), r*1.15); o.append(tube([tuple(q) for q in S], tuple(w), tuple(w), (.13, .2, .97), 3, len(S)))
    for i in range(nu):
        if i % 2 == 0: cord(i, 0, 1); cord(i, 0, -1)
    for j in range(2, nv, 2): cord(0, j, 1); cord(nu-1, j, -1) if (nu-1+j) % 2 == 0 else None
    if (nu-1) % 2: [cord(nu-1, j, -1) for j in range(1, nv, 2)]
    for i in range(nu):
        for _ in range(int(g.integers(1, 3))): p = G[nv-2+(nv-2+i) % 2, i]; l = g.uniform(*fray); x = g.uniform(-5, 5); o.append(tube([tuple(p), tuple(p+[x*.3, 0, -l*.5]), tuple(p+[x, 0, -l])], (r*.9, r*.7, .3), (r*.9, r*.7, .3), (.1, 1, .1), 3, 4))
    return o


def shells(V, N, items, HOLES, g):
    """フジツボ。items: (点の番号, 半径)。大きい物は、筋の入った山の真ん中に、深い穴が開く"""
    C, R, o = [], [], []
    for j, q in items:
        if C and (np.linalg.norm(A(C)-V[j], axis=1) < (A(R)+q)*.86).any(): continue
        C.append(V[j]); R.append(q); K = 14 if q > 8 else 9 if q > 4.6 else 6; rg = (1+(.025 if q > 8 else 0)*(-1.)**np.arange(K))[:, None]; w = un(N[j]+g.normal(size=3)*.10); u = un(np.cross(w, [.3, .5, .81])); v = np.cross(w, u); a = np.arange(K)*2*np.pi/K+g.uniform(0, 1); c = np.cos(a)[:, None]*u+np.sin(a)[:, None]*v; b = V[j]-w*q*.18; h = q*g.uniform(.72, 1.); m = .36 if q > 4 else .40
        L = [b+c*q*x*(rg if x > .7 else 1)+w*h*y for x, y in ((1.08, 0), (.98, .30), (.76, .64), (m+.13, .86), (m, .80))]; L = L if q > 4.6 else [L[0], b+c*q*.84+w*h*.62, L[4]]; k = np.arange(K); e = (k+1) % K; o.append((np.concatenate(L), A([t for l in range(len(L)-1) for t in np.concatenate([np.stack([l*K+k, l*K+e, l*K+K+e], 1), np.stack([l*K+k, l*K+K+e, l*K+K+k], 1)])], np.int32))); HOLES.append((np.concatenate([L[-1], (b+w*h*.15)[None]]), np.stack([k, e, k*0+K], 1).astype(np.int32)))
    return o


def web(P, Q, sag, t=1.5, n=7, m=5):
    """指の間の薄い膜。P・Q は二本の指に沿う道筋（根元から先へ）。先の縁は、弓なりにへこむ"""
    P, Q = even(P, 1.), even(Q, 1.); f = lambda S, u: A([np.interp(u*(len(S)-1), np.arange(len(S)), S[:, i]) for i in range(3)]); G = np.zeros((n, m, 3)); s = np.linspace(0, 1, m)
    for i, u in enumerate(np.linspace(0, 1, n)):
        for j, x in enumerate(s): k = u*(1-sag*4*x*(1-x)*u); G[i, j] = f(P, k)*(1-x)+f(Q, k)*x
    du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9; th = t*np.linspace(1.3, .35, n)[:, None, None]; V = np.r_[(G+N*th).reshape(-1, 3), (G-N*th).reshape(-1, 3)]; o = n*m; F = []
    for i in range(n-1):
        for j in range(m-1): a, b, c, d = i*m+j, i*m+j+1, i*m+m+j+1, i*m+m+j; F += [(a, c, b), (a, d, c), (o+a, o+b, o+c), (o+a, o+c, o+d)]
    for j in range(m-1): a, b = (n-1)*m+j, (n-1)*m+j+1; F += [(a, o+a, b), (b, o+a, o+b)]; a, b = j, j+1; F += [(a, b, o+a), (b, o+b, o+a)]
    F = A(F, np.int32); c = V[F]; nn = np.cross(c[:, 1]-c[:, 0], c[:, 2]-c[:, 0]); out = (N.reshape(-1, 3)[F[0, 0]]@nn[0]); return V, F if out > 0 else F[:, ::-1]


def ball(c, r, n, m, ax):
    """なめらかな玉。ax の向きに、極を置く"""
    ax = un(A(ax, float)); u = un(np.cross(ax, [.1, .2, .97])); v = np.cross(ax, u); a = np.arange(n)*2*np.pi/n; V = [A(c)+r*(np.cos(b)*ax+np.sin(b)*(np.cos(a)[:, None]*u+np.sin(a)[:, None]*v)) for b in np.linspace(0, np.pi*.62, m//2+1)[1:]]; F = [(0, 1+j, 1+(j+1) % n) for j in range(n)]
    for i in range(len(V)-1): F += [t for j in range(n) for t in ((1+i*n+j, 1+i*n+n+j, 1+i*n+n+(j+1) % n), (1+i*n+j, 1+i*n+n+(j+1) % n, 1+i*n+(j+1) % n))]
    return np.r_[(A(c)+r*ax)[None], np.concatenate(V)], A(F, np.int32)


def lids(SK, c, R, e, u, w, n=40):
    """まぶた：玉に触れる縁 → 厚み → 顔の面へ、なめらかに消える。上のまぶたが半分ほど降り、目尻が下がって、静かで悲しげに見える"""
    from mob_shape import join
    g = np.random.default_rng(23); t = np.arange(n)*2*np.pi/n; s = -1. if u[0] < 0 else 1.; x, z = np.cos(t)*s, np.sin(t); up = np.clip(z, 0, 1); ax, az = R*.88*np.cos(t)*s, R*np.where(z > 0, .47, .74)*np.sign(z)*np.abs(z)**np.where(z > 0, .85, 1.); az = az-.17*ax*s-.8; L = []
    wob = lambda: sum(g.normal()*np.cos(k*t+g.uniform(0, 6.28))/k**.6 for k in (1, 2, 3, 5))/1.9      # 一筋ずつ違う、乱れ
    on = lambda k, h: c+u*(ax*k)[:, None]+w*(az*k)[:, None]+e*(np.sqrt(np.maximum(R**2-np.minimum(np.hypot(ax*k, az*k), R*.985)**2, 0))+h)[:, None]
    L += [on(.97, -1.2), on(1.0, .8), on(1.06, 1.8+.8*up), on(1.15, 1.8+1.2*up)]; k0 = 1.15
    for k, h in ((1.27, 2.5), (1.36, .8), (1.47, 2.3), (1.58, .7), (1.72, 1.9), (1.86, .6), (2.02, 1.), (2.34, -2.2)):      # しわ：太さも間隔も不ぞろいで、所々で浅くなって消える
        last = k > 2.1; k_ = np.maximum(k+(0 if last else .062)*wob()+.10*up*(k < 1.7), k0+.045); k0 = k_; hh = h if last else .55+(h-.55)*np.clip(.75+.75*wob(), .05, 1.6); r = R*.88*(k_-1.15); q = on(1.15, 0)+u*(np.cos(t)*s*r)[:, None]+w*(np.sin(t)*r)[:, None]
        for _ in range(4): d, nn = height(SK, q); q = q+e*((hh*(1+.4*up*(k < 1.5))-d)/np.maximum(nn@e, .35))[:, None]
        L.append(q)
    V = np.concatenate(L); F = []
    for i in range(len(L)-1):
        for j in range(n): a, b = i*n+j, i*n+(j+1) % n; F += [(a, b, b+n), (a, b+n, a+n)]
    F = A(F, np.int32); q = V[F]; F = F if (np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0])@e).sum() > 0 else F[:, ::-1]; return join([(V, F), (V*[-1, 1, 1], F[:, ::-1])])
