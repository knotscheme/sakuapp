import re
def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
s=open('tools/nanashi_shape.py').read(); i=s.index("    # 脇の下に垂れる袂の角"); j=s.index("\n\n\non = lambda x, z"); s=s[:i].rstrip()+s[j:]; open('tools/nanashi_shape.py','w').write(s)
s=open('tools/nanashi_rig.py').read(); i=s.index("def hakama(V):"); j=s.index("def build():")
s=s[:i]+'''def hakama(V, F=None, crotch=318, it=5):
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


'''+s[j:]
for a,b in [("W[m] = hakama(V[m])","fm = m[F].all(1); ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = hakama(V[m], ix[F[fm]])"),
("    for nm in ('tasuki', 'bow'): m = K == nm;","    m = K == 'sleeve'; dt = cKDTree(To).query(V[m])[0]; k_ = (1-ss(dt, 5, 38))[:, None]; W[m] = W[m]*(1-k_)+near(V[m], To, W[t], k=24, r=14)*k_; fm = m[F].all(1); ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = smooth(V[m], ix[F[fm]], W[m], 4)      # 袖の付け根は胴に縫い付いたまま\n    for nm in ('tasuki', 'bow'): m = K == nm;")]:
    assert s.count(a)==1,a; s=s.replace(a,b)
open('tools/nanashi_rig.py','w').write(s)
