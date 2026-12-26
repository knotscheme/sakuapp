"""ナナシの素体：人の形 → 主人公の骨格（tools/skeleton.py）に合わせ、指1本ずつと関節の間の骨まで重みを付ける。
どの服でも、この体の上に着せる。単位と骨の位置は主人公と同じ。x=本人の左, y=奥, z=上"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skeleton import SK
import hand as OH
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9); B = SK['hero']['bones']; J = {n: A(b[1], float) for n, b in B.items()}; J['HeadTop'] = A([0, -14., 893])
M, CEN = OH.rest('hero', B); DM = OH.dims('hero'); FN = ('Index', 'Middle', 'Ring', 'Pinky')
FING = [f'{n}{i}' for n in ('Thumb',)+FN for i in (1, 2, 3)]      # 指の骨。1=付け根
HALF = ('Sh', 'Hip', 'Knee', 'Wrist')      # 関節の間で半分だけ曲がる骨（肘は前からある Elbow）
sm = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1))


def frame(d, n): d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)


def load():
    z = np.load(f'{ROOT}/art/base/human.npz'); P = z['P'].astype(float); jn = [str(s) for s in z['jn']]; jp = z['jp'].astype(float); s = 893/np.ptp(P[:, 2]); o = A([0, 0, P[:, 2].min()]); g = {n: (jp[i]-o)*s for i, n in enumerate(jn)}
    return (P-o)*s, z['F'], z['uv'], z['UV'], z['W'].astype(float), [str(n) for n in z['names']], g


def fit():
    """元の姿勢から、主人公の休みの姿勢へ。骨ごとの写し方を、重みで混ぜる"""
    P, F, uv, UV, W, names, g = load(); h = lambda n: g[n+'____head']; T = {}; I = np.eye(3)
    hip = (h('upperleg01.L')+h('upperleg01.R'))/2; top = P[P[:, 2].argmax()]
    def seg(a, b, A0, B0, n0, n1, cr=1.):      # 骨 a→b を A0→B0 へ。太さは cr 倍
        R0, R1 = frame(b-a, n0), frame(B0-A0, n1); k = np.linalg.norm(B0-A0)/np.linalg.norm(b-a); return R1 @ np.diag([k, cr, cr]) @ R0.T, a, A0
    # 胴：高さと前後だけを合わせる
    zs = A([0, hip[2], h('spine03')[2], h('spine01')[2], h('neck01')[2], h('head')[2], top[2]]); zt = A([0, J['ThighL'][2]+6, 566, 652, 752, 804, 893]); ys = A([h('foot.L')[1], hip[1], h('spine03')[1], h('spine01')[1], h('neck01')[1], h('head')[1], h('head')[1]]); yt = ys+A([0, 0, -4, -6, 3, 6, 6.])
    from scipy.interpolate import PchipInterpolator as pc; fz, fy = pc(zs, zt), pc(zs, yt-ys); trunk = np.c_[P[:, 0], P[:, 1]+fy(np.clip(P[:, 2], 0, top[2])), fz(np.clip(P[:, 2], 0, top[2]))]; jt = lambda p: A([p[0], p[1]+float(fy(p[2])), float(fz(p[2]))])
    for q, sg in (('L', 1), ('R', -1)):
        m = A([sg, 1, 1.]); j = lambda n: J[n+q]; f = lambda n: h(f'{n}.{q}')
        sh = j('UpperArm')-jt(f('upperarm01')); T[f'clavicle.{q}'] = ('t', sh*.45); T[f'shoulder01.{q}'] = ('t', sh)
        wr = f('wrist'); K = [f(f'finger{i}-1') for i in (2, 3, 4, 5)]
        pn = nz(np.cross(K[1]-wr, K[0]-K[3]))*sg      # 手のひらの向き
        th = f('finger1-3')-f('finger1-1'); hd = nz(K[1]*.5+K[2]*.5-wr); W0 = CEN+M @ DM['wrist']; HH = M @ OH.FWD; HW = M @ A([0, -OH.FWD[2], OH.FWD[1]]); PP = M @ A([1., 0, 0]); mm = np.diag(m)
        wd = nz(K[0]-K[3]); pn = pn if (np.cross(hd, wd)*sg @ pn) > 0 else -pn
        # 本物の手のひら側＝指が曲がっている側
        tip = f('finger3-3'); curl = (tip-K[1])-hd*((tip-K[1])@hd); pn = pn if pn @ curl > 0 else -pn
        R0 = np.stack([hd, nz(pn-hd*(pn@hd)), np.zeros(3)], 1); R0[:, 2] = np.cross(R0[:, 0], R0[:, 1]); R1 = np.stack([mm @ HH, mm @ PP, np.zeros(3)], 1); R1[:, 2] = np.cross(R1[:, 0], R1[:, 1])
        kh = .97; Th = (R1 @ np.diag([kh]*3) @ R0.T, K[1], mm @ (W0+HH*45-PP*2.4+HW*2.5)); W1 = Th[0] @ (wr-K[1])+Th[2]; HANDS[q] = dict(T=Th, k=kh, side=float((R1 @ R0.T @ (K[0]-K[3])) @ (mm @ HW)))
        for n in names:
            if n.endswith('.'+q) and (n.startswith(('wrist', 'metacarpal', 'finger'))): T[n] = Th
        nA0 = pn; ua = seg(f('upperarm01'), f('lowerarm01'), j('UpperArm'), j('Forearm'), A([0, -1., .2]), A([0, -1., .1]), 1.03); T[f'upperarm01.{q}'] = T[f'upperarm02.{q}'] = ua
        fa0 = seg(f('lowerarm01'), wr, j('Forearm'), W1, A([0, -1., .2]), A([0, -1., .1]), 1.03); fa1 = seg(f('lowerarm01'), wr, j('Forearm'), W1, pn, mm @ PP, 1.03); T[f'lowerarm01.{q}'] = fa0; T[f'lowerarm02.{q}'] = fa1; ARM[q] = (fa0, fa1)
        T[f'upperleg01.{q}'] = T[f'upperleg02.{q}'] = seg(f('upperleg01')+[0, 0, 0], f('lowerleg01'), j('Thigh'), j('Shin'), A([0, -1., 0]), A([0, -1., 0]), 1.04); an = f('foot'); T[f'lowerleg01.{q}'] = T[f'lowerleg02.{q}'] = seg(f('lowerleg01'), an+[0, 0, 0], j('Shin'), A([j('Foot')[0], j('Foot')[1]+3, an[2]+6]), A([0, -1., 0]), A([0, -1., 0]), 1.05)
        tb = f('toe3-1'); d0 = (tb-an)*[1, 1, 0]; d1 = (A(B['Foot'+q][2])-j('Foot'))*[1, 1, 0]; Rf = np.stack([nz(d1), np.cross([0, 0, 1.], nz(d1)), [0, 0, 1.]], 1) @ np.stack([nz(d0), np.cross([0, 0, 1.], nz(d0)), [0, 0, 1.]], 1).T; ft = (Rf*1.02, A([an[0], an[1], 0]), A([j('Foot')[0], j('Foot')[1]+3, 1.]))
        for n in names:
            if n.endswith('.'+q) and n.startswith(('foot', 'toe')): T[n] = ft
    def ap(t, p):
        if t is None: return np.c_[p[:, 0], p[:, 1]+fy(np.clip(p[:, 2], 0, top[2])), fz(np.clip(p[:, 2], 0, top[2]))]
        if t[0] == 't' if isinstance(t[0], str) else False: return ap(None, p)+t[1]
        return (p-t[1]) @ t[0].T+t[2]
    out = np.zeros_like(P); W = W/W.sum(1, keepdims=True)
    # 前腕は、肘から手首へ少しずつねじって写す
    for i, n in enumerate(names):
        k = W[:, i] > 0
        if not k.any(): continue
        t = T.get(n); q = n[-1]
        if n.startswith('lowerarm'):
            a0, a1 = ARM[q]; u = np.clip(((P[k]-a0[1]) @ (h('wrist.'+q)-a0[1]))/((h('wrist.'+q)-a0[1])@(h('wrist.'+q)-a0[1])), 0, 1); from_ = ap(a0, P[k]); ax = nz(J['Hand'+q]-J['Forearm'+q]); R = a1[0] @ np.linalg.inv(a0[0]); w_ = twist_of(R, ax); X = from_-J['Forearm'+q]; an_ = (w_*sm(u*1.05))[:, None]; c, s = np.cos(an_), np.sin(an_); X = X*c+np.cross(ax, X)*s+ax*(X @ ax)[:, None]*(1-c); out[k] += W[k, i, None]*(X+J['Forearm'+q])
        else: out[k] += W[k, i, None]*ap(t, P[k])
    lr = relax(P, out, F, W, names); jf = {}
    for n, p in g.items():
        b = n.split('____')[0]; jf[n] = ap(T.get(b), p[None])[0]
    return out, F, uv, UV, W, names, jf
HANDS, ARM = {}, {}


def relax(P, X, F, W, names):
    """肩：腕を下ろした時のしわ寄せを、面の形を保つように解き直す（ARAP）"""
    import scipy.sparse as sp; from scipy.sparse.linalg import splu
    T = np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]; n = len(P); I_, J_, C_ = [], [], []
    for a, b, c in ((0, 1, 2), (1, 2, 0), (2, 0, 1)):
        u, v = P[T[:, a]]-P[T[:, c]], P[T[:, b]]-P[T[:, c]]; w = np.clip((u*v).sum(1)/(np.linalg.norm(np.cross(u, v), axis=1)+1e-6), .02, 5)*.5; I_ += [T[:, a], T[:, b]]; J_ += [T[:, b], T[:, a]]; C_ += [w, w]
    L = sp.coo_matrix((np.concatenate(C_), (np.concatenate(I_), np.concatenate(J_))), shape=(n, n)).tocsr(); i, j = L.nonzero(); w = np.asarray(L[i, j]).ravel(); arm = sum(W[:, k] for k, m in enumerate(names) if m.startswith(('upperarm', 'lowerarm', 'wrist', 'finger', 'metacarpal')))
    free = np.zeros(n, bool)
    for sg in (1, -1): d = np.linalg.norm((X-[104*sg, 4, 690])*[1, .8, .8], axis=1); free |= (d < 74) & (np.abs(X[:, 0]) > 34) & (X[:, 2] > 612)
    fx = ~free; D = sp.diags(np.asarray(L.sum(1)).ravel())-L; Dff = splu(D[free][:, free].tocsc()); Y = X.copy(); e0 = P[i]-P[j]
    for it in range(60):
        e1 = Y[i]-Y[j]; S_ = np.zeros((n, 3, 3)); np.add.at(S_, i, w[:, None, None]*e0[:, :, None]*e1[:, None, :]); U, _, Vt = np.linalg.svd(S_); R = np.einsum('nji,nkj->nik', Vt, U); neg = np.linalg.det(R) < 0; Vt[neg, 2] *= -1; R[neg] = np.einsum('nji,nkj->nik', Vt[neg], U[neg])
        b = np.zeros((n, 3)); np.add.at(b, i, (w/2)[:, None]*np.einsum('nij,nj->ni', R[i]+R[j], e0)); Y[free] = Dff.solve(b[free]-D[free][:, fx] @ Y[fx])
    X[:] = Y; return free


def twist_of(R, ax):
    v = nz(np.cross(ax, [0.31, .2, .93])); w = R @ v; w = nz(w-ax*(w@ax)); return np.arctan2(np.cross(v, w)@ax, v@w)


if __name__ == '__main__':
    V, F, uv, UV, W, names, jf = fit(); print(HANDS['L']['k'], HANDS['L']['side'], HANDS['R']['side']); np.savez(os.environ['S']+'/base_fit.npz', V=V, F=F)
    for q in 'LR': print(q, [jf[f'{n}.{q}____head'].round(1).tolist() for n in ('upperarm01', 'lowerarm01', 'wrist', 'finger1-1', 'finger2-1', 'finger5-1', 'upperleg01', 'lowerleg01', 'foot')])
