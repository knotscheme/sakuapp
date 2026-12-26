"""九尾の重み。設定画の腕の開きで重みを決め、骨の休みの形へ戻す。 → $WORK/kyubi_rig.npz (V, N, W, names, piv)"""
import os, sys, numpy as np
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B, dangle as DG, nanashi_rig as NR, kyubi_shape as KS
from nanashi_rig import near, smooth, ss, limit
A = np.array; WORK = os.environ['WORK']; N = list(B.NAMES)+list(DG.KYUBI); I = {n: i for i, n in enumerate(N)}; J = B.J
ARM = [n+q for n in ('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand', *DG.SODE) for q in 'LR']+[n+q for n in B.FING for q in 'LR']


def dn_(X, a, b, c, s, e, tot, sg):
    """腕の線から、下へどれだけ離れた布か"""
    r = X-np.where((s < e)[:, None], a+(b-a)*np.clip(s/max(e, 1), 0, 1)[:, None], b+(c-b)*np.clip((s-e)/(tot-e), 0, 1.4)[:, None]); return -r[:, 2]*.8-r[:, 0]*sg*.6


def build():
    k = dict(np.load(f'{WORK}/kyubi_parts.npz')); BV, BF, _, _, BW, H = B.rig(); nb = len(B.NAMES); BW = np.c_[BW, np.zeros((len(BV), len(N)-nb))]; V, F, part, kind = k['V'], k['F'], k['part'], k['w']; names = k['names']; NM = k['N'].copy(); W = np.zeros((len(V), len(N))); K = kind[part]; z = V[:, 2]
    arm = np.zeros(len(N), bool); arm[[I[n] for n in ARM if n in I]] = 1; sh = np.zeros(len(N), bool); sh[[I['ShL'], I['ShR']]] = 1; leg = np.zeros(len(N), bool); leg[[I[n+q] for n in ('Thigh', 'Shin', 'Knee', 'Hip', 'Foot') for q in 'LR']] = 1
    def mats(W):      # 設定画の腕の開き：骨の休みの形 → 絵の形
        fa, fs = W[:, arm].sum(1), W[:, sh].sum(1); sg = np.sign(W[:, [i for i in np.flatnonzero(arm | sh) if N[i][-1] == 'L']].sum(1)-W[:, [i for i in np.flatnonzero(arm | sh) if N[i][-1] == 'R']].sum(1)); M = np.zeros((len(W), 3, 3)); t = np.zeros((len(W), 3)); M += np.eye(3)*(1-fa-fs)[:, None, None]
        for f, a in ((fa, KS.SPREAD), (fs, KS.SPREAD/2)): a = np.radians(a)*sg; R = np.zeros_like(M); c, s = np.cos(a), np.sin(a); R[:, 0, 0] = c; R[:, 0, 2] = -s; R[:, 1, 1] = 1; R[:, 2, 0] = s; R[:, 2, 2] = c; P = np.stack([104.*sg, sg*0+8., sg*0+704.], 1); M += R*f[:, None, None]; t += (P-np.einsum('nij,nj->ni', R, P))*f[:, None]
        return M, t
    M, t = mats(BW); BS = np.einsum('nij,nj->ni', M, BV)+t      # 腕を開いた素体
    fa, fl = BW[:, arm].sum(1), BW[:, leg].sum(1); hh = np.zeros(len(N)); hh[I['Hips']] = 1
    def sm(m, w, it):
        ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); return smooth(V[m], ix[F[m[F].all(1)]], w, it)
    m = np.isin(K, ('body', 'leg')); W[m] = near(V[m], BS, BW, k=4, r=1.5)
    # 袖：腕の線に沿った位置で上腕・肘・前腕を渡し、下の袋は揺れる骨へ
    for q, sg in (('L', 1), ('R', -1)):
        a, b, c = [KS.sheet(A([J[n+q]*[sg, 1, 1]]), 1)[0]*[sg, 1, 1] for n in ('UpperArm', 'Forearm', 'Hand')]; m = np.isin(K, ('sleeve', 'cuff')) & (V[:, 0]*sg > 0); X = V[m]; u1, u2 = b-a, c-b; l1, l2 = np.linalg.norm(u1), np.linalg.norm(u2); ax = B.nz(c-a); s = (X-a) @ ax; e = (b-a) @ ax; tot = (c-a) @ ax
        fq = .45*ss(dn_(X, a, b, c, s, e, tot, sg), 25, 110); mid = np.interp(X[:, 2], [344, 420, 560], [62, 42, 24]); X = X.copy(); X[:, 1] = mid+(X[:, 1]-mid)*(1-fq); V[m] = X; NM[m, 1] /= 1-fq      # 袋は薄く。前と後ろの布が寄り添って垂れる
        base = np.stack([np.interp(s, [0, e], [0, 1]), ], 1)[:, 0]; w = np.zeros((m.sum(), len(N))); lo = ss(s, e-50, e+45)
        w[:, I['UTwA'+q]] = (1-lo)*(1-base); w[:, I['UTwB'+q]] = (1-lo)*base; w[:, I['Elbow'+q]] = lo*(1-ss(s, e, e+60)); w[:, I['Sode'+q]] = lo*ss(s, e, e+60)
        pc = np.where((s < e)[:, None], a+u1*np.clip(s/max(e, 1), 0, 1)[:, None], b+u2*np.clip((s-e)/(tot-e), 0, 1.4)[:, None]); r_ = X-pc; dn = -(r_[:, 2])*.8+r_[:, 0]*-sg*.6; bag = ss(dn, 18, 105)*ss(s, 20, 110)      # 腕の線から下へ離れた分だけ、袋の骨に預ける
        tp = A(DG.FUSA_)*[sg, 1, 1]; dt_ = np.linalg.norm(X-tp, axis=1); t2 = ss(dt_, 118, 30); wr = ss(s-dn*.25, e-25, e+75); w = w*(1-bag)[:, None]; w[:, I['SodeE'+q]] += bag*(1-t2)*(1-wr); w[:, I['SodeW'+q]] += bag*(1-t2)*wr; w[:, I['SodeT'+q]] += bag*t2; cu = K[m] == 'cuff'; W[m] = w
        ms = (K == 'sleeve') & (V[:, 0]*sg > 0); W[ms] = sm(ms, W[ms], 5); mc = (K == 'cuff') & (V[:, 0]*sg > 0); W[mc] = 0; W[mc, I['Fusa'+q]] = 1
    m = K == 'shoulder'; W[m] = near(V[m], BS[(fa > .25)], BW[(fa > .25)], k=24, r=14)
    t_ = K == 'torso'; o = (BV[:, 2] < 800) & (fl < .3) & (np.abs(BV[:, 0]) < 128); w = near(V[t_], BS[o], BW[o], k=24, r=16); w[:, arm] *= .75; w /= w.sum(1, keepdims=True); g = ss(z[t_], 525, 575)[:, None]; W[t_] = sm(t_, w*g+hh*(1-g), 12)
    # 袖の付け根は、胴の肩と離れすぎないように混ぜる
    T = V[t_]; m = K == 'sleeve'; dt = cKDTree(T).query(V[m])[0]; tp = ss(z[m], 610, 690); k_ = (.55*(1-ss(dt, 6, 40))*tp)[:, None]; W[m] = W[m]*(1-k_)+near(V[m], T, W[t_], k=16, r=12)*k_
    m = K == 'hips'; W[m, I['Hips']] = 1; m = K == 'hakama'; mh = m; ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m, :nb] = NR.hakama(V[m], ix[F[m[F].all(1)]], crotch=330, it=8)
    for i in np.flatnonzero(np.isin(names, ('waL', 'waR'))): m = part == i; a = (ss(z[m], 478, 446)*ss(np.abs(V[m, 0]), 58, 88))[:, None]; W[m] = W[m]*(1-a)+near(V[m], V[mh], W[mh], k=20, r=18)*a      # 腰の横の縄は、袴の上に乗ったまま動く
    m = K == 'obit'; a = ss(z, 500, 440); W[m, I['Hips']] = (1-a)[m]; W[m, I['ObiT']] = a[m]
    for q in 'LR':
        m = K == 'tare'+q; a = ss(z, 478, 420); b = ss(z, 390, 310); W[m, I['Hips']] = (1-a)[m]; W[m, I['Tare'+q]] = (a*(1-b))[m]; W[m, I['Tare2'+q]] = (a*b)[m]
        sg = 1 if q == 'L' else -1; o_ = V[:, 0]*sg > 0; m = (K == 'shin') & o_; f = ss(z, 92, 58)*.9; W[m, I['Shin'+q]] = 1-f[m]; W[m, I['Foot'+q]] = f[m]; m = (K == 'foot') & o_; f = ss(z, 66, 100)*.85; W[m, I['Foot'+q]] = 1-f[m]; W[m, I['Shin'+q]] = f[m]
    m = K == 'neckrope'; a = .95*ss(z, 745, 690)*(V[:, 1] < 0); wt = near(V[m], T, W[t_], k=20, r=16); wt[:, arm | sh] *= .5; wt /= wt.sum(1, keepdims=True); W[m] = wt*(1-a[m])[:, None]; W[m, I['Suzu']] += a[m]
    for i in np.flatnonzero(np.isin(names, ('suzu', 'suzu_l'))): W[part == i] = 0; W[part == i, I['Suzu']] = 1
    m = np.isin(K, ('head', 'hairs')); W[m, I['Head']] = 1
    m = K == 'cloth'; a = ss(z, 858, 806); b = ss(z, 806, 754); W[m, I['Head']] = (1-a)[m]; W[m, I['Cloth']] = (a*(1-b))[m]; W[m, I['Cloth2']] = (a*b)[m]
    m = K == 'hair'; a = ss(z, 858, 818)*.8; W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]
    m = K == 'loose'; a = .62*ss(z, 812, 735)*ss(V[:, 1], -40, 20); W[m, I['Head']] = (1-a)[m]; W[m, I['Hair']] = a[m]
    for q in ('', '_R'):      # 袖の裏と二枚目は、表と同じ重みにして、曲がっても層が入れ替わらないように
        o = names[part] == 'sleeve'+q
        for n in ('sleeve_in', 'sleeve_rim', 'sleeve2', 'sleeve2_in', 'sleeve2_rim'): m = names[part] == n+q; W[m] = near(V[m], V[o], W[o], k=6, r=5)
    m = np.isin(names[part], ('waL', 'waR')); d_ = V[m]*[1, 1, 0]; V[m] += d_/(np.linalg.norm(d_, axis=1, keepdims=True)+1e-6)*(9*ss(z[m], 480, 450))[:, None]      # 腰の横の縄は、袴の外へ
    W[W.sum(1) == 0, 0] = 1; W[~np.isfinite(W).all(1)] = hh; W = limit(W); M, t = mats(W); Mi = np.linalg.inv(M); VR = np.einsum('nij,nj->ni', Mi, V-t); NN = np.einsum('nji,nj->ni', M, NM); NN /= np.linalg.norm(NN, axis=1, keepdims=True)+1e-9
    piv = {n+q: A([KS.sheet(A([p], float), 1, True)[0]*[sg, 1, 1] for p in t]) for n, t in ((n_, v_[1:3]) for n_, v_ in DG.SODE.items()) for q, sg in (('L', 1), ('R', -1))}
    for q, sg in (('L', 1), ('R', -1)):      # 袖は、回っても前腕に当たらない太さを保つ
        e = J['Forearm'+q]; ax = B.nz(J['Hand'+q]-e)
        for nm, R0 in (('sleeve2_in', 24.), ('sleeve2_rim', 25.), ('sleeve2', 26.), ('sleeve_in', 28.5), ('sleeve_rim', 29.5), ('sleeve', 31.)):
            m = np.isin(names[part], (nm, nm+'_R')) & (V[:, 0]*sg > 0); s_ = (VR[m]-e) @ ax; r_ = VR[m]-e-s_[:, None]*ax; d = np.linalg.norm(r_, axis=1)+1e-6; R_ = R0*ss(s_, -70, -20); VR[m] += r_/d[:, None]*((d**6+R_**6)**(1/6)-d)[:, None]
    for q in 'LR': c = (J['Forearm'+q]+J['Hand'+q])/2; piv['Sode'+q] = A([c, c+piv['Sode'+q][1]-piv['Sode'+q][0]])      # 筒の回る中心は、前腕の芯
    np.savez(f'{WORK}/kyubi_rig.npz', V=VR, N=NN, W=W, names=A(N), **{'p_'+n: v for n, v in piv.items()}); u = np.unique(F); print('重み', W.shape, '空', int((W.sum(1) < .99).sum()), VR[u].min(0).round(), VR[u].max(0).round())


def table(r=None):
    r = np.load(f'{WORK}/kyubi_rig.npz') if r is None else r; t = dict(DG.KYUBI)
    for n in [k+c for k in DG.SODE for c in 'LR']: q = t[n]; t[n] = (q[0], tuple(r['p_'+n][0]), tuple(r['p_'+n][1]))+q[3:]
    return t


if __name__ == '__main__': build()
