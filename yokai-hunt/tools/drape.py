"""布を体の上に垂らす計算。伸びない糸（辺）と曲げの硬さを持つ網を、重力と体の丸みに当てて落ち着かせる。"""
import numpy as np
from numba import njit
from scipy import ndimage as ndi
from scipy.spatial import cKDTree


class Dist:
    """面からの距離の箱。中は負"""
    def __init__(s, V, F, lo, hi, h=3.):
        from sculpt import normals
        s.lo, s.h = np.array(lo, float), h; n = np.ceil((np.array(hi)-s.lo)/h).astype(int)+1; g = np.stack(np.meshgrid(*[s.lo[i]+h*np.arange(n[i]) for i in range(3)], indexing='ij'), -1).reshape(-1, 3)
        a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; w = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4]])/np.array([[3], [6], [6], [6]]); P = np.concatenate([a*u+b*v+c*t for u, v, t in w]); fn = np.cross(b-a, c-a); fn /= np.linalg.norm(fn, axis=1, keepdims=True)+1e-9; N = np.tile(fn, (4, 1))
        d, i = cKDTree(P).query(g, k=6, workers=-1); q = g[:, None]-P[i]; sd = (q*N[i]).sum(-1); w = 1/(d+.3)**3; m = (sd*w).sum(1)/w.sum(1); s.d = np.where(np.abs(m) < 5, m, np.sign(m)*np.maximum(np.abs(m), d[:, 0])).reshape(n).astype(np.float32)
        s.d = ndi.gaussian_filter(s.d, .7)

    def add(s, V, F, t):
        """布の層を重ねる：布の外側 t までを体とみなす"""
        g = np.stack(np.meshgrid(*[s.lo[i]+s.h*np.arange(s.d.shape[i]) for i in range(3)], indexing='ij'), -1); k = np.abs(s.d) < 90; a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; P = np.concatenate([(a+b+c)/3, a, b, c]); d, _ = cKDTree(P).query(g[k], workers=-1); s.d[k] = np.minimum(s.d[k], d-t); return s

    def at(s, p):
        q = ((p-s.lo)/s.h).T; return ndi.map_coordinates(s.d, q, order=1, mode='nearest')

    def grad(s, p, e=2.): return (lambda g: g/(np.linalg.norm(g, axis=1, keepdims=True)+1e-9))(np.stack([s.at(p+np.eye(3)[i]*e)-s.at(p-np.eye(3)[i]*e) for i in range(3)], 1))


@njit(cache=True, fastmath=True)
def _run(X, P0, inv, E, L, ks, D, lo, h, off, grav, steps, it, damp, T, tk, C, Cr, rad, fric):
    n = len(X); nx, ny, nz = D.shape; cs = rad*1.0; key = np.empty(n, np.int64); HS = 200003; head = np.empty(HS, np.int64); nxt = np.empty(n, np.int64)
    for st in range(steps):
        V = np.empty_like(X)
        for i in range(n):
            for a in range(3): V[i, a] = (X[i, a]-P0[i, a])*damp
            m = (V[i, 0]**2+V[i, 1]**2+V[i, 2]**2)**.5
            if m > 3.: 
                for a in range(3): V[i, a] *= 3./m
        for i in range(n):
            for a in range(3): P0[i, a] = X[i, a]
            if inv[i] > 0:
                for a in range(3): X[i, a] += V[i, a]
                X[i, 2] -= grav
        for q in range(it):
            for e in range(len(E)):
                i, j = E[e, 0], E[e, 1]; w = inv[i]+inv[j]
                if w == 0: continue
                dx, dy, dz = X[j, 0]-X[i, 0], X[j, 1]-X[i, 1], X[j, 2]-X[i, 2]; d = (dx*dx+dy*dy+dz*dz)**.5+1e-9; k = ks[e]
                if k < 0:      # 曲げ：縮みすぎだけを押し返す
                    if d >= L[e]: continue
                    k = -k
                s = (d-L[e])/d*k/w; a, b = inv[i]*s, inv[j]*s; X[i, 0] += a*dx; X[i, 1] += a*dy; X[i, 2] += a*dz; X[j, 0] -= b*dx; X[j, 1] -= b*dy; X[j, 2] -= b*dz
            for i in range(n):      # 引き寄せ（紐・結び目）
                if tk[i] > 0 and inv[i] > 0:
                    for a in range(3): X[i, a] += (T[i, a]-X[i, a])*tk[i]
            if rad > 0 and q % 3 == 0:      # 布どうし
                head[:] = -1
                for i in range(n):
                    c0, c1, c2 = int(np.floor(X[i, 0]/cs)), int(np.floor(X[i, 1]/cs)), int(np.floor(X[i, 2]/cs)); k = (c0*73856093 ^ c1*19349663 ^ c2*83492791) % HS; nxt[i] = head[k]; head[k] = i
                for i in range(n):
                    c0, c1, c2 = int(np.floor(X[i, 0]/cs)), int(np.floor(X[i, 1]/cs)), int(np.floor(X[i, 2]/cs))
                    for u in range(-1, 2):
                        for v in range(-1, 2):
                            for t in range(-1, 2):
                                j = head[((c0+u)*73856093 ^ (c1+v)*19349663 ^ (c2+t)*83492791) % HS]
                                while j >= 0:
                                    if j > i:
                                        dx, dy, dz = X[j, 0]-X[i, 0], X[j, 1]-X[i, 1], X[j, 2]-X[i, 2]; d2 = dx*dx+dy*dy+dz*dz; rx = (C[i, 0]-C[j, 0])**2+(C[i, 1]-C[j, 1])**2+(C[i, 2]-C[j, 2])**2; r0 = min(rad, .8*rx**.5); w = inv[i]+inv[j]
                                        if d2 < r0*r0 and w > 0:
                                            d = d2**.5+1e-6; s = (d-r0)/d*.5/w; a, b = inv[i]*s, inv[j]*s; X[i, 0] += a*dx; X[i, 1] += a*dy; X[i, 2] += a*dz; X[j, 0] -= b*dx; X[j, 1] -= b*dy; X[j, 2] -= b*dz
                                    j = nxt[j]
            for i in range(n):      # 体
                if inv[i] == 0: continue
                fx, fy, fz = (X[i, 0]-lo[0])/h, (X[i, 1]-lo[1])/h, (X[i, 2]-lo[2])/h; a, b, c = int(fx), int(fy), int(fz)
                if a < 0 or b < 0 or c < 0 or a >= nx-1 or b >= ny-1 or c >= nz-1: continue
                u, v, w = fx-a, fy-b, fz-c
                d000, d100, d010, d110, d001, d101, d011, d111 = D[a, b, c], D[a+1, b, c], D[a, b+1, c], D[a+1, b+1, c], D[a, b, c+1], D[a+1, b, c+1], D[a, b+1, c+1], D[a+1, b+1, c+1]
                y00, y10, y01, y11 = d000*(1-u)+d100*u, d010*(1-u)+d110*u, d001*(1-u)+d101*u, d011*(1-u)+d111*u; z0, z1 = y00*(1-v)+y10*v, y01*(1-v)+y11*v; d = z0*(1-w)+z1*w
                if d < off[i]:
                    gx = ((d100-d000)*(1-v)*(1-w)+(d110-d010)*v*(1-w)+(d101-d001)*(1-v)*w+(d111-d011)*v*w); gy = (y10-y00)*(1-w)+(y11-y01)*w; gz = z1-z0; m = (gx*gx+gy*gy+gz*gz)**.5+1e-6; s = (off[i]-d)/m
                    X[i, 0] += gx*s; X[i, 1] += gy*s; X[i, 2] += gz*s
                    for t in range(3): X[i, t] -= (X[i, t]-P0[i, t])*fric
    return X


def edges(F, bend=True):
    """三角形 → 辺と、向かい合う点（曲げ）"""
    e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); o = np.concatenate([F[:, 2], F[:, 0], F[:, 1]]); k = np.lexsort((e[:, 1], e[:, 0])); e, o = e[k], o[k]; same = (e[1:] == e[:-1]).all(1); i = np.flatnonzero(same); E = e[np.r_[True, ~same]]; return E, np.stack([o[i], o[i+1]], 1)


def drape(X, F, rest, sd, pin=None, off=1.5, grav=.12, steps=260, it=14, bend=.12, far=None, T=None, tk=None, rad=5., damp=.96, fric=.12, seed=1, stiff=1., E0=None, crease=None):
    """X: 始めの形, rest: 型紙（3D でも 2D でも）, pin: 動かさない点の印。E0: 型紙の辺の長さ（縫い目をまたぐ時）"""
    E, B = edges(F); n = len(X); lr = np.linalg.norm(rest[E[:, 0]]-rest[E[:, 1]], axis=1) if E0 is None else E0(E); lb = np.linalg.norm(rest[B[:, 0]]-rest[B[:, 1]], axis=1) if E0 is None else E0(B)
    kb = np.full(len(B), -bend); lb = lb*.96
    if crease is not None: c = crease(B); kb = np.where(c > 0, .35, kb); lb = np.where(c > 0, lb*c, lb)      # 折り目：その角度に保つ
    EE = np.r_[E, B]; L = np.r_[lr, lb]; ks = np.r_[np.full(len(E), stiff), kb]; rg = np.random.default_rng(seed); p = rg.permutation(len(EE)); EE, L, ks = EE[p], L[p], ks[p]
    inv = np.ones(n); inv[pin if pin is not None else []] = 0; X = X.astype(float).copy(); X += rg.normal(0, .15, X.shape)*inv[:, None]
    T = X.copy() if T is None else T.astype(float); tk = np.zeros(n) if tk is None else tk.astype(float); off = np.broadcast_to(np.asarray(off, float), n).copy()
    R3 = np.c_[rest, np.zeros((n, 3-rest.shape[1]))].astype(float) if E0 is None else X.copy()
    return _run(X, X.copy(), inv, EE.astype(np.int64), L, ks, sd.d, sd.lo, sd.h, off, grav, steps, it, damp, T, tk, R3, R3, rad, fric)
