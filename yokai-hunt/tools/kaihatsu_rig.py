"""開発者の重み。骨は主人公と同じなので、主人公の動きがそのまま使える。 → $WORK/kaihatsu_rig.npz (V, N, W, names, p_骨)"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B, dangle as DG
from nanashi_rig import near, smooth, ss, limit
A = np.array; WORK = os.environ['WORK']; N = list(B.NAMES)+list(DG.KAIHATSU); I = {n: i for i, n in enumerate(N)}; J = B.J


def skirt(V, F, it=10):
    """一枚の筒の裾。腰から下は、左右の脚の間をゆるやかに渡す。両脚に引かれて開くので、破れも抜けもない"""
    x, y, z = V.T; W = np.zeros((len(V), len(N))); wd = np.interp(z, [60, 300, 450], [58, 60, 74]); sL = ss(x, -wd, wd); hip = ss(z, 400, 470)
    for q, side in (('L', sL), ('R', 1-sL)):
        t_, k_, f_ = J['Thigh'+q], J['Shin'+q], J['Foot'+q]; n = B.nz(B.nz(k_-t_)+B.nz(f_-k_)); kn = B.sm(((V-k_) @ n)/150+.5); a = side*(1-hip)
        W[:, I['Thigh'+q]] += a*(1-kn); W[:, I['Shin'+q]] += a*kn
    W[:, I['Hips']] += hip; return smooth(V, F, W/W.sum(1, keepdims=True), it)


def build():
    k = dict(np.load(f'{WORK}/kaihatsu_parts.npz')); BV, BF, _, _, BW, H = B.rig(); BW = np.c_[BW, np.zeros((len(BV), len(N)-len(B.NAMES)))]; V, F, part, names = k['V'].astype(float), k['F'], k['part'], k['names']; K = k['w'][part]; nm = names[part]; z = V[:, 2]; W = np.zeros((len(V), len(N))); bi = k['bi']
    ids = lambda L: [I[n+q] for n in L for q in 'LR']; mask = lambda L: np.isin(np.arange(len(N)), ids(L)); arm = mask(('UTwA', 'UTwB', 'UpperArm', 'Elbow', 'Forearm', 'FTwA', 'FTwB', 'FTwist', 'Wrist', 'Hand', *B.FING)); leg = mask(('Thigh', 'Shin', 'Knee', 'Hip', 'Foot')); fl = BW[:, leg].sum(1); hh = np.zeros(len(N)); hh[I['Hips']] = 1; piv = {}
    def sm(m, w, it): ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); return smooth(V[m], ix[F[m[F].all(1)]], w, it)
    m = K == 'hand'; W[m] = BW[bi[m]]
    for q, sg in (('L', 1), ('R', -1)):      # 袖：腕の筒と、下の袋
        a, b, c = [A(J[n+q], float) for n in ('UpperArm', 'Forearm', 'Hand')]; ax = B.nz(c-a); e = (b-a) @ ax; tot = (c-a) @ ax; m = (K == 'sleeve') & (V[:, 0]*sg > 0); X = V[m]; s = (X-a) @ ax; w = np.zeros((m.sum(), len(N))); base = np.interp(s, [0, e], [0, 1]); lo = ss(s, e-50, e+45)
        w[:, I['UTwA'+q]] = (1-lo)*(1-base); w[:, I['UTwB'+q]] = (1-lo)*base; w[:, I['Elbow'+q]] = lo*(1-ss(s, e, e+60)); w[:, I['Sode'+q]] = lo*ss(s, e, e+60)
        tip = X[np.argmin(X[:, 2])]; r = X-(a+ax*np.clip(s, 0, tot+60)[:, None]); d_ = B.nz(tip-(a+ax*((tip-a) @ ax))); dn = r @ d_; bag = ss(dn, 16, 78)*ss(s, e-30, e+90); w *= (1-bag)[:, None]; w[:, I['SodeW'+q]] += bag; W[m] = w; ce = (b+c)/2; piv['Sode'+q] = A([ce, ce+d_*90]); piv['SodeW'+q] = A([a+ax*(tot-10)+d_*30, tip])
    o = np.isin(nm, ('sleeve', 'sleeve_R')); W[o] = sm(o, W[o], 5); BB = (BV[:, 2] < 800) & (fl < .3) & (np.abs(BV[:, 0]) < 128)
    t_ = np.isin(nm, ('torso', 'torso_in', 'yoke')); w = near(V[t_], BV[BB], BW[BB], k=24, r=16); w[:, arm] *= .75; w /= w.sum(1, keepdims=True); g = ss(z[t_], 500, 560)[:, None]; W[t_] = sm(t_, w*g+hh*(1-g), 12); tt = nm == 'torso'; T, WT = V[tt], W[tt]
    m = (K == 'torso') & ~tt; W[m] = near(V[m], T, WT, k=16, r=12)
    dt = np.sqrt(((V[o][:, None, ::1]-T[None, ::7])**2).sum(2).min(1)); k_ = (.55*(1-ss(dt, 6, 40))*ss(z[o], 610, 690))[:, None]; W[o] = W[o]*(1-k_)+near(V[o], T, WT, k=16, r=12)*k_
    for sg in (1, -1): o1 = o & (V[:, 0]*sg > 0); m = (K == 'sleeve') & ~o & (V[:, 0]*sg > 0); W[m] = near(V[m], V[o1], W[o1], k=6, r=5)
    s_ = nm == 'skirt'; W[s_] = skirt(V[s_], (lambda ix: ix[F[s_[F].all(1)]])(np.cumsum(s_)-1)); f = ss(z[s_], 452, 486)[:, None]; W[s_] = W[s_]*(1-f)+hh*f; m = (K == 'skirt') & ~s_; W[m] = near(V[m], V[s_], W[s_], k=5, r=4)
    m = K == 'hips'; W[m] = hh; m = nm == 'tare'; f = ss(z, 440, 400)[:, None]; W[m] = near(V[m], V[s_], W[s_], k=8, r=8)*f[m]+hh*(1-f[m])
    for q, sg in (('L', 1), ('R', -1)): m = (K == 'foot') & (V[:, 0]*sg > 0); f = ss(z, 66, 100)*.85; W[m, I['Foot'+q]] = 1-f[m]; W[m, I['Shin'+q]] = f[m]
    m = np.isin(nm, ('hair', 'eye0', 'eye1', 'eye2')); W[m, I['Head']] = 1; m = np.isin(nm, ('head', 'neck')); W[m] = BW[bi[m]]; m &= z > 775; W[m] = 0; W[m, I['Head']] = 1
    m = K == 'leg'; W[m] = BW[bi[m]]
    bad = (W.sum(1) == 0) | ~np.isfinite(W).all(1); print('空', int(bad.sum()), sorted({str(x) for x in nm[bad]})); W[bad] = hh; W = limit(W); np.savez(f'{WORK}/kaihatsu_rig.npz', V=V, N=k['N'], W=W, names=A(N), **{'p_'+n: p for n, p in piv.items()}); print('重み', W.shape)


def table(r=None):
    r = np.load(f'{WORK}/kaihatsu_rig.npz') if r is None else r; t = dict(DG.KAIHATSU)
    for n in t: p = r['p_'+n]; q = t[n]; t[n] = (q[0], tuple(p[0]), tuple(p[1]))+q[3:]
    return t


if __name__ == '__main__': build()
