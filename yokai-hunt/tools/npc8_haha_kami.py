"""母の髪：毛束を一本ずつ、分け目から耳の上を通して団子へ流す。下地の髪（Hair）の上に重ね、色は毛束に沿った筋で描く"""
import os, numpy as np
from sculpt import *
A = np.array; PX = -13.; C0 = A([0, 0, 955.]); CB, RB = A([0, 55, 928.]), A([33.5, 23.5, 26.5])
LO = [(0, 33, 903, 24, 10), (0, 30, 910, 38, 19), (0, 22, 922, 50, 32), (0, 10, 936, 57.5, 47), (0, 2, 950, 61.5, 60), (0, -4, 966, 61.5, 66.5), (0, -7, 984, 59.5, 67.5), (0, -9, 1002, 54.5, 61.5), (0, -9, 1014, 46.5, 51.5), (0, -8, 1024, 37, 39.5), (0, -7, 1031, 26, 26.5), (0, -6, 1036, 12, 13)]
nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))


def omote():
    """生え際で切る前の、髪の面。向き → 中心からの距離"""
    s = Field((-80, -90, 880), (80, 90, 1052), 2.); s.loft(LO, 4, p=2.15); r = np.linspace(20, 110, 226)
    def f(P):
        d = nz(P-C0); q = C0+d[..., None, :]*r[:, None]; v = ndi.map_coordinates(s.f, [(q[..., i]-s.lo[i])/s.h for i in range(3)], order=1, mode='nearest'); k = len(r)-1-np.argmax((v < 0)[..., ::-1], -1); return C0+d*r[k][..., None], d
    return f


def dango(P): q = (P-CB)/RB; d = nz(q); return CB+d*RB, nz(d/RB)


def sen(P, n):
    from scipy.interpolate import CubicSpline
    P = A(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return CubicSpline(t, P)(np.linspace(0, t[-1], n))


def michi():
    """毛束の道（面の種類, 道, 半分の幅, 浮き, 前の縁を沈めるか）"""
    r = np.random.default_rng(12); o = []; N = 48
    for g in (1, -1):
        a = A([(PX+g*.1, -66, 1003), (PX+g*13, -62, 999), (37*g-(4 if g < 0 else 0), -52, 973), (g*55, -27, 960), (g*61, 2, 958), (g*55, 30, 945), (g*31, 47, 931)], float); b = A([(-4+g*1, 22, 1033), (-2+g*4, 36, 1026), (g*5, 48, 1013), (g*5.5, 58, 998), (g*5.5, 62, 981), (g*5, 62, 965), (g*4, 58, 950)], float); n = 13
        L = [sen(a*(1-u)+b*u, N) for u in np.linspace(0, 1, n)**1.05]
        for i, p in enumerate(L):
            q = L[i+1] if i < n-1 else L[i-1]; w = np.linalg.norm(q-p, axis=1); w = ndi.gaussian_filter1d(np.clip(w*.92, 2.6, 13), 3)*r.uniform(.9, 1.2); o.append((0, p, w, r.uniform(.1, 1.3) if i else 1.5, g if i == 0 else 0))
        for i, (p, w) in enumerate((([(g*54, 21, 937), (g*52, 28, 931), (g*47, 36, 926), (g*33, 46, 927)], 7), ([(g*50, 27, 922), (g*47, 34, 919), (g*42, 40, 919), (g*30, 47, 922)], 7), ([(g*41, 31, 909), (g*38, 37, 910), (g*31, 43, 913), (g*23, 48, 917)], 7), ([(g*27, 38, 901), (g*25, 41, 904), (g*20, 45, 909), (g*15, 50, 914)], 7), ([(g*11, 41, 898), (g*10, 43, 902), (g*8, 47, 907), (g*6, 52, 912)], 7))): o.append((0, sen(p, N), w*np.interp(np.linspace(0, 1, N), (0, .3, 1), (.35, 1, 1)), r.uniform(.2, 1.), 0))
    for i, th in enumerate(np.linspace(-.5, 5.0, 11)):      # 団子：上の縁から、下の真ん中へ巻き込む
        t = np.linspace(0, 1, 7); ph = np.pi/2+th*.95-.6+(1-t)*.0+t*1.1; R = 1-.93*t**1.25; x, z = R*np.cos(ph), R*np.sin(ph)-.18*t; y = np.sqrt(np.clip(1-x*x-z*z, .0, 1)); o.append((1, sen(CB+np.stack([x, y+.02, z], 1)*RB, N), 10.5*np.interp(np.linspace(0, 1, N), (0, .4, 1), (.8, 1, .25)), r.uniform(.2, 1.4), 0))
    t = np.linspace(-.55, 3.5, 12); x, z = .93*np.cos(t), .93*np.sin(t); o.append((1, sen(CB+np.stack([x, np.full(12, .30), z], 1)*RB, N), 7.*np.sin(np.linspace(.35, 2.8, N)), 2.2, 0))      # 団子を巻く一束
    return o


def tsukuru(n=17, m=5):
    f = omote(); V, F, S, b = [], [], [], 0; r = np.random.default_rng(4)
    for i, (kd, P, w, up, front) in enumerate(michi()):
        pr = f if kd == 0 else dango; P, d = pr(P); T = nz(np.gradient(P, axis=0)); L = nz(np.cross(d, T)); h = 1.5+.10*w
        def men(k, s):      # k：道の番号（細かい並び）, s：横 -1..1
            q, e = pr(P[k][:, None]+L[k][:, None]*w[k][:, None, None]*s[None, :, None]); t = np.linspace(0, 1, len(P))[k][:, None]; z = up+h[k][:, None]*(1-np.abs(s)**2.2)-1.6*np.abs(s)**4; z = z-3.2*(1-np.clip(t/.05, 0, 1))-3.5*np.clip((t-.93)/.07, 0, 1)
            if front: z = z-5.5*np.clip((s*front*FS-.35)/.65, 0, 1)**1.5*np.clip(1-(t-.62)/.2, 0, 1)
            return q+e*z[..., None]
        FS = 1. if (L[len(P)//3] @ A([0, -1., -1]))*(front or 1) > 0 else -1.
        k = np.linspace(0, len(P)-1, n).round().astype(int); s = np.linspace(-1, 1, m); G = men(k, s); V.append(G.reshape(-1, 3)); q = np.arange(n*m).reshape(n, m); a, b_, c, d_ = [x.ravel() for x in (q[:-1, :-1], q[1:, :-1], q[1:, 1:], q[:-1, 1:])]; t = np.concatenate([np.stack([a, b_, c], 1), np.stack([a, c, d_], 1)]); v = V[-1]; nn = np.cross(v[t[:, 1]]-v[t[:, 0]], v[t[:, 2]]-v[t[:, 0]]); t = t if (nn*np.repeat(d[k][:-1], m-1, 0)[np.r_[0:len(a), 0:len(a)]]).sum() > 0 else t[:, ::-1]; F.append(t+b); b += len(v)
        k = np.arange(len(P)); s = np.linspace(-1, 1, 25); G = men(k, s); S.append(np.c_[G.reshape(-1, 3), np.full(G[..., 0].size, i), np.tile(s, len(k)), np.repeat(k/(len(P)-1), 25), np.full(G[..., 0].size, kd)])
    UV_ = np.concatenate([np.stack([np.repeat(np.linspace(0, 1, n), m), np.tile(np.linspace(0, 1, m), n)], 1)]*len(S)); np.save(os.environ['WORK']+'/haha_kami_uv.npy', UV_); V, F = np.concatenate(V), np.concatenate(F); kd_ = np.repeat([q[0, 6] for q in S], n*m); np.savez(os.environ['WORK']+'/haha_kami.npz', V=V, F=F, st=np.c_[UV_[:, 1]*2-1, UV_[:, 0]], i=np.repeat(np.arange(len(S)), n*m), kd=kd_); print('毛束', len(F)); return V, F


def iro(p):
    """毛束に沿った筋の色（BGR）"""
    from scipy.spatial import cKDTree      # 面の上の点なので、乗っている三角を探して、帯の中の位置（横 s・長さ t）を正しく出す
    K = np.load(os.environ['WORK']+'/haha_kami.npz'); V, F = K['V'], K['F']; Tr = V[F]; nn = np.cross(Tr[:, 1]-Tr[:, 0], Tr[:, 2]-Tr[:, 0]); nn /= np.linalg.norm(nn, axis=1, keepdims=True)+1e-9; _, j = cKDTree(Tr.mean(1)).query(p, k=40); best = np.full(len(p), 1e9); s, t = np.zeros(len(p)), np.zeros(len(p)); i = np.zeros(len(p), int); kd = np.zeros(len(p))
    for c in range(j.shape[1]):
        f = j[:, c]; a, e1, e2 = Tr[f, 0], Tr[f, 1]-Tr[f, 0], Tr[f, 2]-Tr[f, 0]; q = p-a; d11, d12, d22, a1, a2 = [(x*y).sum(1) for x, y in ((e1, e1), (e1, e2), (e2, e2), (q, e1), (q, e2))]; dn = d11*d22-d12**2+1e-9; b1, b2 = (d22*a1-d12*a2)/dn, (d11*a2-d12*a1)/dn; out = np.maximum.reduce([-b1, -b2, b1+b2-1, np.zeros(len(p))]); sc = np.abs((q*nn[f]).sum(1))+out*6
        g = sc < best; best[g] = sc[g]; w = np.stack([1-b1-b2, b1, b2], 1).clip(0, 1); w /= w.sum(1, keepdims=True); U = np.einsum('ij,ijk->ik', w, K['st'][F[f]]); s[g], t[g] = U[g, 0], U[g, 1]; i[g] = K['i'][F[f, 0]][g]; kd[g] = K['kd'][F[f, 0]][g]
    r = np.random.default_rng(9); N = lambda m: (lambda R: ndi.map_coordinates(R, [i, (s+1)/2*(m-1)], order=1, mode='nearest'))(r.random((i.max()+1, m)).astype(np.float32)); fi, mi, wi = N(46), N(17), N(5); x = .42*fi+.38*mi+.2*wi; pk = r.uniform(.30, .46, i.max()+1)[i]; pk = np.where(kd > 0, .42, pk)
    hi = np.exp(-((t-pk-.05*(mi-.5))/.15)**2)+.35*np.exp(-((t-.78)/.08)**2); l = 31+24*x+74*hi*np.clip((x-.32)/.45, 0, 1)**1.4; l = l*(1-.34*np.abs(s)**5)*(1-.45*(1-st(t/.07)))*(1-.45*st((t-.88)/.12)); return l[:, None]*A([.97, .99, 1.0])
