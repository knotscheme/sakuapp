p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("K += [(x, float(fz(v)), 0) for x in (26, 36) for v in (470, 500, 540)]; ","K += [(x, float(fz(v)), u*(it == 0)) for x, u in ((24, 4.5), (31, 7), (38, 6)) for v in (465, 500, 540, 570)]; ")
r("    X = X.copy(); T = tris(X); zs =","    X = X.copy(); T = tris(X); X0 = X.copy(); zs =")
r("    v = 428-(X[:, 2]-814)/Q; e = np.interp(v, EDGE","""    from scipy.spatial import cKDTree
    m = np.flatnonzero((X0[:, 2] > 736) & (np.abs(X0[:, 0]) < 60) & (X0[:, 1] < 0)); D = (X-X0)[m, 1]; t = cKDTree(X0[m]*[1, .5, 1]); e_, q_ = t.query(X0[m]*[1, .5, 1], k=90); w = np.exp(-(e_/5.)**2/2); o = (D[q_]*w).sum(1)/w.sum(1); k = ss(np.abs(X0[m, 0]), 15, 24); X[m, 1] = X0[m, 1]+D*(1-k)+o*k      # 頬・こめかみの寄せ方はなだらかに
    v = 428-(X[:, 2]-814)/Q; e = np.interp(v, EDGE""")
r("V[..., 1] -= 7*ss","V[..., 1] -= 3*ss")
r("    for L in ([(838, 165","    B0 = ([(838, 165"); r("(757, 280, 186, 1.4), (762, 300, 178, .1)]):\n","(757, 280, 186, 1.4), (762, 300, 178, .1)])\n    for L in [[(a+13*min(i, 2)/2, b, c, d) for i, (a, b, c, d) in enumerate(l)] for l in B0]+[[(a+30*min(i, 2)/2, b-9*i/2, c+6, d*1.1) for i, (a, b, c, d) in enumerate(l)] for l in B0]:\n")
open(p,'w').write(s)
