"""初春の獅子の重み。設定画の立ち姿が骨の休みの形と同じなので、そのまま骨を入れる。 → $WORK/shogatsu_rig.npz (V, N, W, names, p_骨)"""
import os, sys, numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B, dangle as DG, nanashi_rig as NR, shogatsu_shape as M
from nanashi_rig import near, smooth, ss, limit
A = np.array; WORK = os.environ['WORK']; N = list(B.NAMES)+list(DG.SHOGATSU); I = {n: i for i, n in enumerate(N)}; J = B.J


def build():
    k = dict(np.load(f'{WORK}/shogatsu_parts.npz')); BV, BF, _, _, BW, H = B.rig(); BW = np.c_[BW, np.zeros((len(BV), len(N)-len(B.NAMES)))]; V, F, part, names = k['V'].astype(float), k['F'], k['part'], k['names']; K = k['w'][part]; nm = names[part]; z = V[:, 2]; W = np.zeros((len(V), len(N))); NN = k['N'].astype(float)
    ids = lambda L: [I[n+q] for n in L for q in 'LR']; mask = lambda L: np.isin(np.arange(len(N)), ids(L)); arm = mask(('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand', *B.FING)); hand = mask(('Hand', *B.FING)); sh = mask(('Sh',)); leg = mask(('Thigh', 'Shin', 'Knee', 'Hip', 'Foot'))
    fa, fh, fl = BW[:, arm].sum(1), BW[:, hand].sum(1), BW[:, leg].sum(1); hh = np.zeros(len(N)); hh[I['Hips']] = 1; piv = {}
    def sm(m, w, it): ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); return smooth(V[m], ix[F[m[F].all(1)]], w, it)
    m = K == 'body'; W[m] = near(V[m], BV, BW, k=4, r=1.5); m = K == 'fore'; W[m] = sm(m, near(V[m], BV[(fa > .9) & (fh < .02)], BW[(fa > .9) & (fh < .02)], k=12), 3)
    # 袖：腕の線に沿って上腕・肘・前腕を渡し、口もとの袋は揺れる骨へ
    for q, sg in (('L', 1), ('R', -1)):
        a, b, c = [A(J[n+q], float) for n in ('UpperArm', 'Forearm', 'Hand')]; ax = B.nz(c-a); e = (b-a) @ ax; tot = (c-a) @ ax; m = (K == 'sleeve') & (V[:, 0]*sg > 0); X = V[m]; s = (X-a) @ ax; w = np.zeros((m.sum(), len(N))); base = np.interp(s, [0, e], [0, 1]); lo = ss(s, e-50, e+45)
        w[:, I['UTwA'+q]] = (1-lo)*(1-base); w[:, I['UTwB'+q]] = (1-lo)*base; w[:, I['Elbow'+q]] = lo*(1-ss(s, e, e+60)); w[:, I['Sode'+q]] = lo*ss(s, e, e+60)
        r = X-(a+ax*np.clip(s, 0, tot+60)[:, None]); tip = A([sg*116., 78., 392.]); d_ = tip-(a+ax*((tip-a) @ ax)); d_ = B.nz(d_); dn = r @ d_; bag = ss(dn, 16, 78)*ss(s, e-30, e+90); w *= (1-bag)[:, None]; w[:, I['SodeW'+q]] += bag; W[m] = w
        ce = (b+c)/2; piv['Sode'+q] = A([ce, ce+d_*90]); p0 = a+ax*(tot-10)+d_*30; piv['SodeW'+q] = A([p0, tip])
    o = np.isin(nm, ('sleeve', 'sleeve_R')); W[o] = sm(o, W[o], 5); BB = (BV[:, 2] < 800) & (fl < .3) & (np.abs(BV[:, 0]) < 128)
    t_ = K == 'torso'; w = near(V[t_], BV[BB], BW[BB], k=24, r=16); w[:, arm] *= .75; w /= w.sum(1, keepdims=True); g = ss(z[t_], 525, 575)[:, None]; W[t_] = sm(t_, w*g+hh*(1-g), 12); T, WT = V[t_], W[t_]
    dt = cKDTree(T).query(V[o])[0]; k_ = (.55*(1-ss(dt, 6, 40))*ss(z[o], 610, 690))[:, None]; W[o] = W[o]*(1-k_)+near(V[o], T, WT, k=16, r=12)*k_
    for q, sg in (('L', 1), ('R', -1)):
        o1 = o & (V[:, 0]*sg > 0); m = (K == 'sleeve') & ~o & (V[:, 0]*sg > 0); W[m] = near(V[m], V[o1], W[o1], k=6, r=5)
    m = K == 'hips'; W[m, I['Hips']] = 1; m = K == 'hakama'; ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m, :len(B.NAMES)] = NR.hakama(V[m], ix[F[m[F].all(1)]], crotch=330, it=8); HV, HW = V[m], W[m]
    m = K == 'obif'; a = ss(z, 486, 430)[:, None]*.9; W[m] = near(V[m], HV, HW, k=24, r=22)*a[m]+hh*(1-a[m])
    for a_ in 'FB':
        for q in 'LR': m = K == f'tare_{a_.lower()}{q}'; f = ss(z, 497, 470); W[m, I['Hips']] = (1-f)[m]; W[m, I[f'Nawa{a_}{q}']] = f[m]
    for q, sg in (('L', 1), ('R', -1)):
        o_ = V[:, 0]*sg > 0; m = (K == 'shin') & o_; f = ss(z, 92, 58)*.9; W[m, I['Shin'+q]] = 1-f[m]; W[m, I['Foot'+q]] = f[m]; m = (K == 'foot') & o_; f = ss(z, 66, 100)*.85; W[m, I['Foot'+q]] = 1-f[m]; W[m, I['Shin'+q]] = f[m]
    m = K == 'neckrope'; a = .95*ss(z, 745, 690)*(V[:, 1] < 0); wt = near(V[m], T, WT, k=20, r=16); wt[:, arm | sh] *= .5; wt /= wt.sum(1, keepdims=True); W[m] = wt*(1-a[m])[:, None]; W[m, I['Suzu']] += a[m]; m = np.isin(nm, ('suzu', 'suzu_l')); W[m] = 0; W[m, I['Suzu']] = 1
    m = np.isin(K, ('head', 'hairs')); W[m, I['Head']] = 1; m = K == 'cloth'; a = ss(z, 858, 806); b = ss(z, 806, 754); W[m, I['Head']] = (1-a)[m]; W[m, I['Cloth']] = (a*(1-b))[m]; W[m, I['Cloth2']] = (a*b)[m]
    m = K == 'hair'; a = ss(z, 858, 818)*.8; W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]; m = K == 'loose'; a = .62*ss(z, 812, 735)*ss(V[:, 1], -40, 20); W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]
    m = K == 'men'; W[m, I['ShR']] = .62; W[m, I['UTwAR']] = .38      # 獅子頭は形を保ったまま、肩と一緒に動く
    # 肩掛け：肩の上は下の布に付き、垂れた所は三筋の骨へ
    m = K == 'cape'; P, n_ = k['cape_p'], k['cape_n']; G = P.reshape(-1, 3); u_, v_ = np.meshgrid(np.linspace(0, 1, M.CN), np.linspace(0, 1, M.CM), indexing='ij'); j = cKDTree(G).query(V[m])[1]; u, v = u_.ravel()[j], v_.ravel()[j]; S_ = t_ | (o & (V[:, 0] > 0)); w0 = near(V[m], V[S_], W[S_], k=24, r=18); w0[:, [i for i, n in enumerate(N) if n.startswith('Sode')]] = 0; w0 /= w0.sum(1, keepdims=True)
    CU = (.10, .48, .86); w1 = np.zeros_like(w0); zt = [next(i for i in range(M.CM) if P[int(c*(M.CN-1)), i, 2] < 628) for c in CU]; v1 = np.interp(u, CU, A(zt)/(M.CM-1)); v2 = v1+(1-v1)*.46; f1, f2 = ss(v, v1-.16, v1+.24)[:, None], ss(v, v2-.26, v2+.30)
    cu = np.stack([np.interp(u, CU, e) for e in np.eye(3)], 1)
    for i, c in enumerate('ABC'):
        w1[:, I['Cape'+c]] = cu[:, i]*(1-f2); w1[:, I['Cape'+c+'2']] = cu[:, i]*f2; g_ = P[int(CU[i]*(M.CN-1))]; i1 = zt[i]; i2 = int(round(i1+(M.CM-1-i1)*.46)); out = n_[int(CU[i]*(M.CN-1)), i1]*[1, 1, 0]; out = B.nz(out if out @ (g_[i1]-A([0, 0, 640])) > 0 else -out); out = B.nz(out+[0, .35, 0]); piv['Cape'+c] = A([g_[i1], g_[i2], out]); piv['Cape'+c+'2'] = A([g_[i2], g_[-1], out])
    W[m] = np.nan_to_num(w0)*(1-f1)+w1*f1
    for u_n in ('ura_hakama', 'ura_torso'): m, o2 = K == u_n, K == u_n[4:]; W[m] = near(k['src'][m], V[o2], W[o2], k=4, r=2)
    bad = (W.sum(1) == 0) | ~np.isfinite(W).all(1); print('空', int(bad.sum()), sorted({str(x) for x in nm[bad]})); W[bad] = hh; W = limit(W); np.savez(f'{WORK}/shogatsu_rig.npz', V=V, N=NN, W=W, names=A(N), **{'p_'+n: p for n, p in piv.items()}); print('重み', W.shape, {n: p.round().tolist() for n, p in piv.items()})


def table(r=None):
    if 'ShL' not in B.J: B.J['ShL'] = A(B.J['UpperArmL'], float)      # 肩掛けの親
    r = np.load(f'{WORK}/shogatsu_rig.npz') if r is None else r; t = dict(DG.SHOGATSU)
    for n in t:
        if 'p_'+n in r: p = r['p_'+n]; q = t[n]; t[n] = (q[0], tuple(p[0]), tuple(p[1]))+q[3:7]+((tuple(p[2]),) if len(p) > 2 else (q[7],))
    return t


if __name__ == '__main__': build()
