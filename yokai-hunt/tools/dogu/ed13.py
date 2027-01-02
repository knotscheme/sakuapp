import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("(ss(-P[:, 0], 6, 20)+.3*","(.42*ss(-P[:, 0], 6, 20)+.3*")
i=s.index("V[..., 1] -= 3*ss"); j=s.index("P = V.reshape(-1, 3)\n    N ="); s=s[:i]+s[j:]
# こめかみ：面をならす
r("r2 = ndi.gaussian_filter(np.pad(r2, ((8, 8), (0, 0)), mode='wrap'), (.8, .6))[8:-8];","r2 = ndi.gaussian_filter(np.pad(r2, ((8, 8), (0, 0)), mode='wrap'), (.8, .6))[8:-8]; r3 = ndi.gaussian_filter(np.pad(r2, ((12, 12), (0, 0)), mode='wrap'), (3., 2.2))[12:-12]; Pk = P.reshape(nb+1, nq, 3); tk = ss(np.abs(Pk[..., 0]), 30, 40)*ss(-Pk[..., 1], 22, 34)*ss(Pk[..., 2], 806, 818); r2 = r2*(1-tk)+r3*tk;")
r("def locks():","def locks(X):"); r("P = P[0]; w = np.interp","P = P[0]; T = tris(X); sy = A([front(X, T, a, b) for a, _, b in P]); sy = np.where(np.isfinite(sy), sy, -60); g_ = np.interp(np.linspace(0, 1, len(P)), [0, .4, 1], [1.5, 6, 4.5] if kk < 4 else [1, 3.2, 2.2]); P[:, 1] = np.maximum(P[:, 1], sy-g_); w = np.interp")
r("    for L in [[(a+13","    for kk, L in enumerate([[(a+13"); r("for i, (a, b, c, d) in enumerate(l)] for l in B0]:\n","for i, (a, b, c, d) in enumerate(l)] for l in B0]):\n")
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read(); r("KH.locks()","KH.locks(X)"); open(q,'w').write(s)
