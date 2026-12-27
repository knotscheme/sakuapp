import re
p='/home/user/sakuapp/yokai-hunt/tools/kaihatsu_head.py'; s=open(p).read()
i=s.index("def oblique(X):"); j=s.index("def lips(X):")
s=s[:i]+'''def oblique(X):
    """斜めから見た頬とあごの輪郭を、斜めの絵に合わせる。目・小鼻・口の場所と、正面の幅・横顔の線は動かさない"""
    from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); X0 = X.copy(); c, s = np.cos(np.radians(36)), np.sin(np.radians(36)); zz = np.arange(738, 840, 1.5); to = np.interp(zz, *OBL.T)
    F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 725)]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.maximum(np.bincount(E.ravel(), minlength=len(X)), 1)[:, None]
    a, z = np.abs(X0[:, 0]), X0[:, 2]; ok = (a < 46) & (X0[:, 1] < 0); hs = [758, 768, 798, 806, 836]; gate = ss(a, np.interp(z, hs, [2, 13, 13, 22, 24]), np.interp(z, hs, [22, 33, 34, 38, 38]))*(1-ss(X0[:, 1], -36, -12))*ss(z, 739, 746); amp = ss(zz, 742, 752)*(1-ss(zz, 798, 824))
    m0 = None; D = np.zeros((len(X), 2))
    for _ in range(12):
        for g in (-1, 1):
            h = ok & (g*X[:, 0] < 0); q = g*X[:, 0]*c+X[:, 1]*s; m = g1(A([q[h & (np.abs(z-k) < 2.4)].min() for k in zz]), 1); m0 = m if m0 is None else m0; d = g1((m0+(to-m0)*amp)-m, 1.5)
            w = ss(1-np.clip((q-np.interp(z, zz, m))/22, 0, 1), 0, 1)*h*gate*np.interp(z, zz, d)*.8; D[:, 0] += w*g*c; D[:, 1] += w*s
        for l in range(3):      # 動かす量そのものを、まわりとならす
            t = np.zeros_like(D); np.add.at(t, E[:, 0], D[E[:, 1]]); np.add.at(t, E[:, 1], D[E[:, 0]]); D += (t/n-D)*.6*ok[:, None]*(gate > 0)[:, None]
        X = X0.copy(); X[:, :2] += D
    print('斜めの輪郭のずれ', np.round((to-m)[(zz > 752) & (zz < 818)][::4], 1).tolist()); return X


'''+s[j:]
def r(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("[16, 17, 21, 21, 15, 15, 26, 26, 24, 24, 28]","[16, 17, 23, 23, 18, 18, 33, 33, 32, 32, 30]")
r("[26, 25, 27, 27, 20, 20, 33, 33, 32, 32, 38]","[26, 27, 34, 34, 28, 28, 40, 40, 40, 40, 40]")
r("(1-ss(g, 50, 66)))[:, None]; q","(1-ss(g, 44, 62)))[:, None]; q")
r("yy[None]+2.2+a*0","yy[None]+3.+a*0")
open(p,'w').write(s)
