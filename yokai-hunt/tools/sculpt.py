"""三面図に合わせて形を彫る道具。単位は正面図のピクセル（x=右, y=奥, z=上）。"""
import os, cv2, numpy as np
from numba import njit, prange
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator as pchip

RAW = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art', 'raw')


def rot(ax, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a)
    return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]], 'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax])


class Field:
    def __init__(s, lo, hi, h):
        s.lo, s.h = np.array(lo, float), h
        s.n = np.ceil((np.array(hi) - s.lo) / h).astype(int) + 1
        s.f = np.full(s.n, 30., np.float32)

    def _put(s, fn, lo, hi, k, sub=False):
        m = k + 14
        a = np.maximum(0, np.floor((np.array(lo) - m - s.lo) / s.h).astype(int))
        b = np.minimum(s.n, np.ceil((np.array(hi) + m - s.lo) / s.h).astype(int) + 1)
        if (b <= a).any(): return
        sl = tuple(slice(i, j) for i, j in zip(a, b))
        g = np.meshgrid(*[(s.lo[i] + s.h*np.arange(a[i], b[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)
        d = fn(*g).astype(np.float32); o = s.f[sl]
        if sub: d = -d; q = np.maximum(k - np.abs(o - d), 0) / k; s.f[sl] = np.maximum(o, d) + q*q*k/4
        else: q = np.maximum(k - np.abs(o - d), 0) / k; s.f[sl] = np.minimum(o, d) - q*q*k/4

    def ell(s, c, r, k=8, R=None, mir=True, sub=False):
        for sg in ((1, -1) if mir and abs(c[0]) > .5 else (1,)):
            cc, rr = np.array(c, float)*[sg, 1, 1], np.array(r, float)
            M = np.eye(3) if R is None else (np.diag([sg, 1, 1]) @ R)
            def fn(x, y, z):
                p = [x-cc[0], y-cc[1], z-cc[2]]
                q = [sum(p[i]*M[i, j] for i in range(3)) for j in range(3)]
                k0 = np.sqrt(sum((q[j]/rr[j])**2 for j in range(3))); k1 = np.sqrt(sum((q[j]/rr[j]**2)**2 for j in range(3))) + 1e-9
                return k0*(k0-1)/k1
            e = np.sqrt(((M*rr)**2).sum(1))
            s._put(fn, cc-e, cc+e, k, sub)

    def cap(s, a, b, ra, rb, k=8, sq=1., mir=True, sub=False):
        """a→b の先細りの柱。sq は奥行きの倍率"""
        for sg in ((1, -1) if mir and (abs(a[0]) > .5 or abs(b[0]) > .5) else (1,)):
            A, B = np.array(a, float)*[sg, 1, 1], np.array(b, float)*[sg, 1, 1]; D = B-A; L = D@D + 1e-9
            def fn(x, y, z):
                t = np.clip(((x-A[0])*D[0]+(y-A[1])*D[1]+(z-A[2])*D[2])/L, 0, 1)
                return (np.sqrt((x-A[0]-t*D[0])**2+((y-A[1]-t*D[1])/sq)**2+(z-A[2]-t*D[2])**2) - (ra+(rb-ra)*t))*min(1, sq)
            r = max(ra, rb)*np.array([1, max(1, sq), 1])
            s._put(fn, np.minimum(A, B)-r, np.maximum(A, B)+r, k, sub)

    def loft(s, pts, k=6, mir=True, p=2.4, jag=0., fold=0., nf=11, seed=0):
        """pts: (cx, cy, z, rx, ry) の並び。高さごとの楕円を滑らかにつなぐ。上下は平ら"""
        P = np.array(sorted(pts, key=lambda q: q[2]), float)
        g = np.random.default_rng(seed); ph = g.random(8)*6.28
        tear = g.random(47)**1.6
        for sg in ((1, -1) if mir and np.abs(P[:, 0]).max() > .5 else (1,)):
            def fn(x, y, z):
                v = [pchip(P[:, 2], P[:, i])(np.clip(z, P[0, 2], P[-1, 2])) for i in (0, 1, 3, 4)]
                e = (np.abs((x-sg*v[0])/v[2])**p + np.abs((y-v[1])/v[3])**p)**(1/p)
                d = (e-1)*np.minimum(v[2], v[3]); lo = P[0, 2]
                if jag or fold:
                    t = np.arctan2((y-v[1])/v[3], (x-sg*v[0])/v[2]); dn = np.clip((P[-1, 2]-z)/(P[-1, 2]-P[0, 2]), 0, 1)
                    d = d + fold*(.35+.65*dn)*(np.sin(nf*t+ph[0]+z*.012)+.6*np.sin(nf*1.7*t+ph[1]-z*.02))*.5
                    lo = lo + jag*np.interp(t, np.linspace(-np.pi, np.pi, 47), np.r_[tear[:-1], tear[0]])
                return np.maximum(d, np.maximum(lo-z, z-P[-1, 2]))
            s._put(fn, [min(sg*P[:, 0]-P[:, 3]), min(P[:, 1]-P[:, 4]), P[0, 2]], [max(sg*P[:, 0]+P[:, 3]), max(P[:, 1]+P[:, 4]), P[-1, 2]], k)

    def path(s, pts, r, k=3, mir=False):
        r = np.broadcast_to(r, len(pts))
        for a, b, ra, rb in zip(pts[:-1], pts[1:], r[:-1], r[1:]): s.cap(a, b, ra, rb, k, mir=mir)

    def carve(s, sd, xy, tol, k=9.):
        """輪郭の外を削る。sd: 輪郭内が正の距離、xy: 格子→画像座標"""
        X, Y, Z = [s.lo[i] + s.h*np.arange(s.n[i]) for i in range(3)]
        ax, u, v = xy(X, Y, Z)          # ax: 0=x, 1=y
        d = ndi.map_coordinates(sd, np.meshgrid(v, u, indexing='ij'), order=1, mode='nearest').T   # [横, z]
        d = -(d + tol)
        d = (d[:, None, :] if ax == 0 else d[None, :, :]).astype(np.float32); q = np.maximum(k-np.abs(s.f-d), 0)/k
        s.f = np.maximum(s.f, d) + q*q*k/4

    def mesh(s, blur=.6):
        from skimage.measure import marching_cubes
        v, f, _, _ = marching_cubes(ndi.gaussian_filter(s.f, blur), 0)
        return v*s.h + s.lo, f.astype(np.int32)


def clean(v, f, keep=400):
    """離れた小片を捨てる"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(v); g = coo_matrix((np.ones(len(f)*2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n))
    _, l = connected_components(g, False); c = np.bincount(l); ok = c[l] > keep
    m = np.cumsum(ok)-1
    return v[ok], m[f[ok[f].all(1)]].astype(np.int32)


def normals(v, f):
    fn = np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]]); n = np.zeros_like(v)
    for i in range(3): np.add.at(n, f[:, i], fn)
    return n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9)


@njit(cache=True)
def raster(uv, depth, f, attr, W, H):
    """三角形を塗る。小さい depth が手前"""
    zb = np.full((H, W), 1e9, np.float32); out = np.zeros((H, W, attr.shape[1]), np.float32); fid = np.full((H, W), -1, np.int32)
    for t in range(len(f)):
        a, b, c = f[t]; x0, y0 = uv[a]; x1, y1 = uv[b]; x2, y2 = uv[c]
        D = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(D) < 1e-9: continue
        for j in range(max(0, int(np.ceil(min(y0, y1, y2)))), min(H-1, int(max(y0, y1, y2)))+1):
            for i in range(max(0, int(np.ceil(min(x0, x1, x2)))), min(W-1, int(max(x0, x1, x2)))+1):
                w1 = ((i-x0)*(y2-y0)-(x2-x0)*(j-y0))/D; w2 = ((x1-x0)*(j-y0)-(i-x0)*(y1-y0))/D; w0 = 1-w1-w2
                if w0 < -1e-4 or w1 < -1e-4 or w2 < -1e-4: continue
                z = w0*depth[a]+w1*depth[b]+w2*depth[c]
                if z < zb[j, i]:
                    zb[j, i] = z; fid[j, i] = t
                    for q in range(attr.shape[1]): out[j, i, q] = w0*attr[a, q]+w1*attr[b, q]+w2*attr[c, q]
    return zb, out, fid


VIEWS = {'front': (0, 1, 1), 'back': (0, -1, -1), 'left': (1, 1, -1), 'right': (1, -1, 1)}   # 使う軸, 左右の符号, 奥行きの符号


def project(v, view, scale=1., W=500, H=1000):
    ax, sx, sd = VIEWS[view]
    uv = np.stack([W/2+sx*v[:, ax]*scale, H-20-v[:, 2]*scale], 1)
    return uv, (sd*v[:, 1-ax])


def clay(v, f, view, col=None, scale=1., W=500, H=1000):
    n = normals(v, f); uv, d = project(v, view, scale, W, H)
    zb, o, fid = raster(uv, d, f, np.concatenate([n, np.zeros_like(n) if col is None else col], 1), W, H)
    ax, sx, sd = VIEWS[view]
    nn = o[..., :3]/(np.linalg.norm(o[..., :3], axis=2, keepdims=True)+1e-9)
    l = np.stack([sx*nn[..., ax], -sd*nn[..., 1-ax], nn[..., 2]], 2) @ (np.array([-.45, .65, .6]))
    s = np.clip(.22+.78*np.clip(l, 0, 1), 0, 1)[..., None]
    im = s*np.array([190, 200, 210]) if col is None else s*1.15*o[..., 3:]
    im[fid < 0] = 60
    return np.clip(im, 0, 255).astype(np.uint8), fid >= 0
