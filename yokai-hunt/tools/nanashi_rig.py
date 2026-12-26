"""新しいナナシの重み：体の重みを服へ写し、袴・顔布・髪は揺れる骨へ預ける。 → $WORK/nanashi_rig.npz (W, names)
python3 tools/nanashi_rig.py"""
import os, sys, numpy as np
from scipy.spatial import cKDTree
import scipy.sparse as sp
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B
A = np.array; N = B.NAMES; I = {n: i for i, n in enumerate(N)}; J = B.J; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
WORK = os.environ['WORK']


def near(V, Q, WQ, k=10, r=9.):
    """近い点の重みを、距離でならして写す"""
    d, i = cKDTree(Q).query(V, k=k); w = np.exp(-((d-d[:, :1])/r)**2); w /= w.sum(1, keepdims=True); return (WQ[i]*w[..., None]).sum(1)


def smooth(V, F, W, it):
    """同じ場所の点をまとめて、面づたいにならす"""
    _, iv = np.unique(np.round(V, 1), axis=0, return_inverse=True); iv = iv.ravel(); n = iv.max()+1; f = iv[F]; e = np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]; e = np.r_[e, e[:, ::-1]]; G = sp.coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n)).tocsr(); G.data[:] = 1; G = sp.diags(1/np.maximum(np.asarray(G.sum(1)).ravel(), 1)) @ G; c = np.maximum(np.bincount(iv), 1)
    X = np.stack([np.bincount(iv, W[:, j], n)/c for j in range(W.shape[1])], 1)
    for _ in range(it): X = X*.5+(G @ X)*.5
    return X[iv]


def limit(W, k=4): W = W.copy(); W[W < np.sort(W, 1)[:, -k][:, None]] = 0; W[W < .01] = 0; return W/W.sum(1, keepdims=True)


def hakama(V, F=None, crotch=318, it=5):
    """袴。股から上は左右の脚の間をゆるやかに渡し、股から下は脚ごとに分ける。膝の前のふくらみは、曲げると縮む骨へ預ける"""
    x, y, z = V.T; W = np.zeros((len(V), len(N))); wd = np.interp(z, [crotch, crotch+50, 450], [14, 44, 70]); up = ss(x, -wd, wd); lo = .5+.5*np.sign(x)*np.clip((crotch-z)/60+np.abs(x)/16, 0, 1); sL = np.where(z >= crotch, up, np.where(np.abs(x) < 1e-3, .5, lo))
    hip = ss(z, 415, 492)      # 腰にのる割合
    for q, sg, side in (('L', 1, sL), ('R', -1, 1-sL)):
        t_, k_, f_ = J['Thigh'+q], J['Shin'+q], J['Foot'+q]; n = B.nz(B.nz(k_-t_)+B.nz(f_-k_)); kn = B.sm(((V-k_) @ n)/80+.5); a = side*(1-hip)
        W[:, I['Thigh'+q]] += a*np.clip(1-2*kn, 0, 1); W[:, I['Knee'+q]] += a*(1-np.abs(1-2*kn)); W[:, I['Shin'+q]] += a*np.clip(2*kn-1, 0, 1); W[:, I['Hip'+q]] += side*hip*(1-hip)*1.6
        u, t = x*sg-66, y+8; r = np.hypot(u, t)+1e-6; c, s = u/r, t/r
        zf = .92*np.exp(-((z-258)/46)**2)*np.clip(-s*1.3+.1, 0, 1)*ss(r, 26, 52); W[:, I['Hiza'+q]] = a*zf; W[:, [I[p+q] for p in ('Thigh', 'Knee', 'Shin')]] *= (1-zf)[:, None]
        g = .80*ss(z, 262, 325)*(1-ss(z, 350, 440))*(1-zf)*ss(np.abs(x), 4, 40); m = a*g; W[:, [I[p+q] for p in ('Thigh', 'Knee', 'Shin')]] *= (1-ss(z, 262, 325)*.80*(1-ss(z, 350, 440))*ss(np.abs(x), 4, 40))[:, None]
        for nm, v in (('F', np.maximum(-s, 0)**2), ('B', np.maximum(s, 0)**2), ('O', np.maximum(c, 0)**2), ('I', np.maximum(-c, 0)**2)): W[:, I[f'Hk{nm}{q}']] += m*v
    W[:, I['Hips']] += hip; W /= W.sum(1, keepdims=True); return smooth(V, F, W, it) if F is not None else W


def build():
    k = np.load(f'{WORK}/nanashi_parts.npz'); BV, BF, _, _, BW, H = B.rig(); V, F, part, kind = k['V'], k['F'], k['part'], k['w']; names = k['names']; W = np.zeros((len(V), len(N))); K = np.where(names[part] == 'skin', 'skin', kind[part]); z = V[:, 2]
    arm = np.zeros(len(N), bool); arm[[I[n+q] for n in ('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand', 'Sh') for q in 'LR']] = 1; hand = np.zeros(len(N), bool); hand[[I[n+q] for n in B.FING+['Hand'] for q in 'LR']] = 1; leg = np.zeros(len(N), bool); leg[[I[n+q] for n in ('Thigh', 'Shin', 'Knee', 'Hip', 'Foot') for q in 'LR']] = 1
    fa, fh, fl = BW[:, arm].sum(1), BW[:, hand].sum(1), BW[:, leg].sum(1); m = K == 'skin'; W[m] = BW[k['bi']]
    def take(m, src, it=0, **o):
        if not m.any(): return
        W[m] = near(V[m], BV[src], BW[src], **o)
        if it: fm = m[F].all(1); ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = smooth(V[m], ix[F[fm]], W[m], it)
    lo = np.abs(BV[:, 0])
    take((K == 'sleeve') | (K == 'upper'), (fa > .5) & (fh < .05), 6, k=24, r=14); take(K == 'fore', (fa > .9) & (fh < .02), 3, k=12)
    for q, sg in (('L', 1), ('R', -1)):      # 手甲より先は手首の骨まで
        pass
    t = K == 'torso'; take(t, (fa < .75) & (fl < .3) & (BV[:, 2] < 800), 10, k=24, r=16)
    low = t & (z < 520); W[low] = 0; W[low, I['Hips']] = 1; g = ss(z, 520, 560)[:, None]; j = t & (z >= 520) & (z < 560); hh = np.zeros(len(N)); hh[I['Hips']] = 1; W[j] = W[j]*g[j]+hh*(1-g[j])
    # 肩の布は、胴と袖の両方へなじませる
    s = (K == 'sleeve') | t; fm = s[F].all(1); ix = np.full(len(V), -1); ix[s] = np.arange(s.sum()); W[s] = smooth(V[s], ix[F[fm]], W[s], 4); T = cKDTree(V[s]); Ws = W[s]
    To = V[t]; Wt = W[t].copy(); Wt[:, arm] *= .35; Wt /= Wt.sum(1, keepdims=True); up = ss(z, 700, 748)[:, None]      # 襷：脇から下は胴だけに付き、肩の上だけ肩に付く
    m = K == 'sleeve'; dt = cKDTree(To).query(V[m])[0]; k_ = (1-ss(dt, 5, 38))[:, None]; W[m] = W[m]*(1-k_)+near(V[m], To, W[t], k=24, r=14)*k_; fm = m[F].all(1); ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = smooth(V[m], ix[F[fm]], W[m], 4)      # 袖の付け根は胴に縫い付いたまま
    for nm in ('tasuki', 'bow'): m = K == nm; W[m] = near(V[m], To, Wt, k=24, r=16)*(1-up[m])+near(V[m], V[s], Ws, k=16, r=10)*up[m]
    m = K == 'tasuki'; ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = smooth(V[m], ix[F[m[F].all(1)]], W[m], 12)
    for i in np.flatnonzero(kind == 'bow'): m = part == i; W[m] = W[m].mean(0) if 0 else W[(K == 'bow')].mean(0)      # 結びは形を保つ
    m = K == 'hips'; W[m, I['Hips']] = 1; m = K == 'hakama'; fm = m[F].all(1); ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = hakama(V[m], ix[F[fm]])
    m = K == 'obif'; a = ss(z, 486, 430)[:, None]*.9; wh = near(V[m], V[K == 'hakama'], W[K == 'hakama'], k=24, r=22); W[m] = wh*a[m]+hh*(1-a[m])
    for q, sg in (('L', 1), ('R', -1)):
        o = V[:, 0]*sg > 0; m = (K == 'shin') & o; f = ss(z, 92, 58)*.9; W[m, I['Shin'+q]] = 1-f[m]; W[m, I['Foot'+q]] = f[m]; m = (K == 'foot') & o; f = ss(z, 66, 100)*.85; W[m, I['Foot'+q]] = 1-f[m]; W[m, I['Shin'+q]] = f[m]
    m = np.isin(K, ('head', 'hairs')); W[m, I['Head']] = 1
    m = K == 'cloth'; a = ss(z, 858, 806); b = ss(z, 806, 754); W[m, I['Head']] = (1-a)[m]; W[m, I['Cloth']] = (a*(1-b))[m]; W[m, I['Cloth2']] = (a*b)[m]
    m = K == 'hair'; d = np.linalg.norm(V-[0, 32, 798], axis=1); a = ss(d, 10, 46)*(V[:, 1] > 30); W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]
    for u in sorted({str(q) for q in K if str(q).startswith('ura_')}): m, o = K == u, K == u[4:]; W[m] = near(k['src'][m], V[o], W[o], k=4, r=2)
    W = limit(W); np.savez(f'{WORK}/nanashi_rig.npz', W=W, names=A(N)); print('重み', W.shape, '空', int((W.sum(1) < .99).sum()), sorted({str(x) for x in K})); return W


if __name__ == '__main__': build()
