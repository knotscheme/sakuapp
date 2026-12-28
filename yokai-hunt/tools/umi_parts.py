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
    """木目に沿って割れた板。五本の割れ木が、ずれながら並び、両端はささくれる"""
    a, b = A(a, float), A(b, float); L = np.linalg.norm(b-a); d = (b-a)/L; up = un(up-d*(up@d)); s = np.cross(d, up); n = 4; v = int(g.integers(3)); e0, e1 = g.uniform(-13, 6, n), g.uniform(-13, 6, n)
    for i in range(n):
        y = (i-(n-1)/2)*w*2/n; hw = w/n*g.uniform(1.0, 1.05); t = th*g.uniform(.9, 1.05); lift = g.uniform(-.5, .5); u = A([-e0[i]/L, .16, .38, .64, .85, 1+e1[i]/L]); W_ = A([.38, .93, 1., 1., .93, .34]); H_ = A([.5, 1, 1, 1, 1, .5]); fan = A([1.05, 1.0, 1, 1, 1.0, 1.05]); c = a+(b-a)*u[:, None]+s*(y*fan+g.normal(size=6)*.25)[:, None]+up*(lift+g.normal(size=6)*.2)[:, None]
        V = np.concatenate([c+s*(p*hw*W_)[:, None]+up*(q*t*H_)[:, None] for p, q in ((-.86, -1), (.86, -1), (1, -.5), (1, .5), (.86, 1), (-.86, 1), (-1, .5), (-1, -.5))]).reshape(8, 6, 3).transpose(1, 0, 2).reshape(-1, 3); F, U = [], []; au = A([0, .30, .34, .42, .46, .86, .90, .97, 1.])*.96+.02
        for k in range(5):
            for j in range(8): x, z = k*8+j, k*8+(j+1) % 8; A0, A1 = (i+au[j])/n, (i+au[j+1])/n; B0, B1 = np.clip([u[k], u[k+1]], -.1, 1.1)*L/170+.08; F += [(x, z, z+8), (x, z+8, x+8)]; U += [((A0, B0), (A1, B0), (A1, B1)), ((A0, B0), (A1, B1), (A0, B1))]
        for o in (0, 40): F += [((o, o+j, o+j+1) if o else (o, o+j+1, o+j)) for j in range(1, 7)]; U += [(((i+.4)/n, .02), ((i+.5)/n, .02), ((i+.5)/n, .04))]*6
        F = A(F, np.int32); U = A(U, float)
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0), np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])).sum() < 0: F, U = F[:, ::-1], U[:, ::-1]
        T.add(V, F, np.clip(U, 0, 1), np.full(len(F), (v+i) % 3))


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


def lids(SK, c, R, e, u, w, n=36):
    """まぶたの輪：玉に触れる縁 → 厚み → 顔の面へ、なめらかに消える。上は厚く、目尻が下がって、悲しげに見える"""
    from mob_shape import join
    t = np.arange(n)*2*np.pi/n; s = -1. if u[0] < 0 else 1.; x, z = np.cos(t)*s, np.sin(t); up = np.clip(z, 0, 1); ax, az = R*.86*np.cos(t)*s, R*np.where(z > 0, .72, .80)*np.sign(z)*np.abs(z)**1.0; az = az-.10*ax*s*np.where(z > -.3, 1, .6)-.6; L = []
    on = lambda k, h: c+u*(ax*k)[:, None]+w*(az*k)[:, None]+e*(np.sqrt(np.maximum(R**2-np.minimum(np.hypot(ax*k, az*k), R*.985)**2, 0))+h)[:, None]
    L += [on(.97, -1.2), on(1.0, .8), on(1.06, 1.7+.5*up), on(1.15, 1.7+.9*up)]
    for k, h in ((1.25, 2.3), (1.33, -.1), (1.44, 1.9), (1.54, -.2), (1.67, 1.3), (1.80, -.1), (1.98, .4), (2.25, -.9)):      # 外側：二重三重のしわを刻みながら、顔の面へ消える
        q = on(1.15, 0)+u*(ax*(k-1.15))[:, None]+w*(az*(k-1.15))[:, None]
        for _ in range(4): d, nn = height(SK, q); q = q+e*((h*(1+.4*up*(k < 1.5))-d)/np.maximum(nn@e, .35))[:, None]
        L.append(q)
    V = np.concatenate(L); F = []
    for i in range(len(L)-1):
        for j in range(n): a, b = i*n+j, i*n+(j+1) % n; F += [(a, b, b+n), (a, b+n, a+n)]
    F = A(F, np.int32); q = V[F]; F = F if (np.cross(q[:, 1]-q[:, 0], q[:, 2]-q[:, 0])@e).sum() > 0 else F[:, ::-1]; return join([(V, F), (V*[-1, 1, 1], F[:, ::-1])])
