"""紅蓮の重み。設定画の立ち姿が骨の休みの形と同じなので、そのまま骨を入れる。 → $WORK/guren_rig.npz (V, N, W, names, p_骨)"""
import os, sys, numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B, dangle as DG, nanashi_rig as NR, guren_shape as M
from nanashi_rig import near, smooth, ss, limit
A = np.array; WORK = os.environ['WORK']; N = list(B.NAMES)+list(DG.GUREN); I = {n: i for i, n in enumerate(N)}; J = B.J


def build():
    k = dict(np.load(f'{WORK}/guren_parts.npz')); BV, BF, _, _, BW, H = B.rig(); BW = np.c_[BW, np.zeros((len(BV), len(N)-len(B.NAMES)))]; V, F, part, names = k['V'].astype(float), k['F'], k['part'], k['names']; K = k['w'][part]; nm = names[part]; z = V[:, 2]; W = np.zeros((len(V), len(N))); NN = k['N'].astype(float)
    ids = lambda L: [I[n+q] for n in L for q in 'LR']; mask = lambda L: np.isin(np.arange(len(N)), ids(L)); arm = mask(('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand', *B.FING)); hand = mask(('Hand', *B.FING)); sh = mask(('Sh',)); leg = mask(('Thigh', 'Shin', 'Knee', 'Hip', 'Foot'))
    fa, fh, fl = BW[:, arm].sum(1), BW[:, hand].sum(1), BW[:, leg].sum(1); hh = np.zeros(len(N)); hh[I['Hips']] = 1; piv = {}
    def sm(m, w, it): ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); return smooth(V[m], ix[F[m[F].all(1)]], w, it)
    m = K == 'body'; W[m] = near(V[m], BV, BW, k=4, r=1.5); m = K == 'fore'; W[m] = sm(m, near(V[m], BV[(fa > .9) & (fh < .02)], BW[(fa > .9) & (fh < .02)], k=12), 3)
    # 袖：肩から肘までの短い袖。腕の線に沿って上腕・肘・前腕のつけ根へ渡す
    for q, sg in (('L', 1), ('R', -1)):
        a, b, c = [A(J[n+q], float) for n in ('UpperArm', 'Forearm', 'Hand')]; ax = B.nz(c-a); e = (b-a) @ ax; m = (K == 'sleeve') & (V[:, 0]*sg > 0); s = (V[m]-a) @ ax; w = np.zeros((m.sum(), len(N))); base = np.interp(s, [0, e], [0, 1]); lo = ss(s, e-45, e+55)*.6; w[:, I['UTwA'+q]] = (1-lo)*(1-base); w[:, I['UTwB'+q]] = (1-lo)*base; w[:, I['Elbow'+q]] = lo*(1-.6*ss(s, e, e+70)); w[:, I['FTwA'+q]] = lo*.6*ss(s, e, e+70); W[m] = w
    o = np.isin(nm, ('sleeve', 'sleeve_R')); W[o] = sm(o, W[o], 5); BB = (BV[:, 2] < 800) & (fl < .3) & (np.abs(BV[:, 0]) < 128)
    t_ = K == 'torso'; w = near(V[t_], BV[BB], BW[BB], k=24, r=16); w[:, arm] *= .75; w /= w.sum(1, keepdims=True); g = ss(z[t_], 525, 575)[:, None]; W[t_] = sm(t_, w*g+hh*(1-g), 12); T, WT = V[t_], W[t_]
    dt = cKDTree(T).query(V[o])[0]; k_ = (.55*(1-ss(dt, 6, 40))*ss(z[o], 610, 690))[:, None]; W[o] = W[o]*(1-k_)+near(V[o], T, WT, k=16, r=12)*k_
    for q, sg in (('L', 1), ('R', -1)):
        o1 = o & (V[:, 0]*sg > 0); m = (K == 'sleeve') & ~o & (V[:, 0]*sg > 0); W[m] = near(V[m], V[o1], W[o1], k=6, r=5)
    m = K == 'hips'; W[m, I['Hips']] = 1; m = K == 'hakama'; ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m, :len(B.NAMES)] = NR.hakama(V[m], ix[F[m[F].all(1)]], crotch=330, it=8); HV, HW = V[m], W[m]
    m = K == 'obif'; a = ss(z, 486, 430)[:, None]*.9; W[m] = near(V[m], HV, HW, k=24, r=22)*a[m]+hh*(1-a[m])
    # 襷は胴に付き、肩の上だけ肩に付く
    Wt = WT.copy(); Wt[:, arm] *= .35; Wt /= Wt.sum(1, keepdims=True); up = ss(z, 700, 748)[:, None]; s_ = t_ | o; Vs, Ws = V[s_], W[s_]
    for u_n in ('tasuki', 'bow'): m = K == u_n; W[m] = near(V[m], T, Wt, k=24, r=16)*(1-up[m])+near(V[m], Vs, Ws, k=16, r=10)*up[m]
    m = K == 'tasuki'; W[m] = sm(m, W[m], 12); m = K == 'bow'; W[m] = W[m].mean(0)
    # 腰から下：裂け布は、腰→二本の骨。前垂れ・下げ緒・鈴も一本ずつ揺れる
    def hang(m, P, D, n, v1, v2, up_='Hips'):
        """P[横, 縦]: 布の網。縦の割合 v1 で一本目、v2 で二本目へ渡す"""
        q, l = P.shape[:2]; j = cKDTree(P.reshape(-1, 3)).query(V[m])[1] % l; v = j/(l-1); f1, f2 = ss(v, v1-.10, v1+.22), ss(v, v2-.18, v2+.20); W[m] = 0; W[m, I['Hips']] = 1-f1; W[m, I[n]] = f1*(1-f2); W[m, I[n+'2']] = f1*f2; c = P.mean(0); a, b, e = c[int(v1*(l-1))], c[int(v2*(l-1))], c[-1]; d = B.nz(D[:, l//2].mean(0)*[1, 1, 0]); piv[n] = A([a, b, d]); piv[n+'2'] = A([b, e, d])
    for q in 'LR':
        for c in 'BCD': m = np.char.startswith(K.astype(str), f'suso{c}{q}'); hang(m, k[f'sp_{c}{q}'], k[f'sn_{c}{q}'], f'Suso{c}{q}', .06, .50)
    to = lambda m, n, f: (W.__setitem__((m, I['Hips']), (1-f)[m]), W.__setitem__((m, I[n]), f[m])); x = V[:, 0]
    for q, sg in (('L', 1), ('R', -1)):
        to(K == 'sage'+q, 'Sage'+q, ss(z, 512, 488)); to(K == 'nawa'+q, 'Nawa'+q, ss(np.abs(x), 14, 48)); to(K == 'tare'+q, 'Tare'+q, ss(np.abs(x), 12, 40)); m = K == 'shide'+q; W[m, I['Shide'+q]] = 1
        to((K == 'kusaS') & (x*sg > 0), 'Kusa'+q, ss(z, 497, 482)); m = np.isin(K, ('kata', 'kata'+q)) & (x*sg > 0); W[m, I['Sh'+q]] = .55; W[m, I['UTwA'+q]] = .45; m = (K == 'te') & (x*sg > 0); W[m, I['Hand'+q]] = 1      # 肩当ては形を保ったまま、肩と一緒に動く
    to(K == 'kusaF', 'KusaF', ss(z, 497, 482)); to(K == 'kusaB', 'KusaB', ss(z, 497, 482))
    for q, sg in (('L', 1), ('R', -1)):
        o_ = V[:, 0]*sg > 0; m = (K == 'shin') & o_; f = ss(z, 92, 58)*.9; W[m, I['Shin'+q]] = 1-f[m]; W[m, I['Foot'+q]] = f[m]; m = (K == 'foot') & o_; f = ss(z, 66, 100)*.85; W[m, I['Foot'+q]] = 1-f[m]; W[m, I['Shin'+q]] = f[m]
    m = np.isin(K, ('head', 'hairs')); W[m, I['Head']] = 1; m = K == 'cloth'; a = ss(z, 858, 806); b = ss(z, 806, 754); W[m, I['Head']] = (1-a)[m]; W[m, I['Cloth']] = (a*(1-b))[m]; W[m, I['Cloth2']] = (a*b)[m]
    m = K == 'hair'; a = ss(z, 858, 818)*.8; W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]; m = K == 'loose'; a = .62*ss(z, 812, 735)*ss(V[:, 1], -40, 20); W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]
    for u_n in ('ura_hakama', 'ura_torso'): m, o2 = K == u_n, K == u_n[4:]; W[m] = near(k['src'][m], V[o2], W[o2], k=4, r=2)
    bad = (W.sum(1) == 0) | ~np.isfinite(W).all(1); print('空', int(bad.sum()), sorted({str(x) for x in nm[bad]})); W[bad] = hh; W = limit(W); W[~np.isfinite(W).all(1)] = hh; np.savez(f'{WORK}/guren_rig.npz', V=V, N=NN, W=W, names=A(N), **{'p_'+n: p for n, p in piv.items()}); print('重み', W.shape, {n: p.round().tolist() for n, p in piv.items()})


def table(r=None):
    r = np.load(f'{WORK}/guren_rig.npz') if r is None else r; t = dict(DG.GUREN)
    for n in t:
        if 'p_'+n in r: p = r['p_'+n]; q = t[n]; t[n] = (q[0], tuple(p[0]), tuple(p[1]))+q[3:7]+((tuple(p[2]),) if len(p) > 2 else (q[7],))
    return t


if __name__ == '__main__': build()
