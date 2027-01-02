p='tools/kaihatsu_head.py'; s=open(p).read()
i=s.index("DEEP = A(["); j=s.index("EDGE = A([")
s=s[:i]+"DEEP = A([(84, 608, 831), (45, 604, 802), (50, 512, 808), (138, 435, 868), (92, 412, 828), (92, 446, 831), (148, 367, 867), (62, 362, 800)], float)\n"+s[j:]
i=s.index("def deep(X):"); j=s.index("    v = 428-(X[:, 2]-814)/Q; e = np.interp(v, EDGE")
s=s[:i]+'''def deep(X):
    from scipy.interpolate import PchipInterpolator as PC; from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); T = tris(X); zs = np.arange(744., 884, 2); b = A([(front(X, T, 13., z)+front(X, T, -13., z))/2 for z in zs]); b = np.interp(zs, zs[np.isfinite(b)], b[np.isfinite(b)]); b = g1(b, 5.)
    d = X[:, 1]-np.interp(X[:, 2], zs, b); h = PC([-60, 0, 8, 24, 40, 70, 300], [-60, 0, 9.5, 32, 48, 71, 300]); w = ss(X[:, 2], 736, 750)*(1-ss(X[:, 2], 850, 884)); X[:, 1] += (h(np.clip(d, -60, 300))-d)*w      # 幅を広げた分、頬や額の丸みの奥行きも同じ割合で広げる
    G = [(d[0]*Q, float(fz(d[1])), float(fy(d[2]))) for d in DEEP]; PR = [(150, 905), (185, 868), (212, 846), (232, 830), (254, 808), (275, 795), (295, 783), (313, 774)]+[tuple(q) for q in profile() if not 588 < q[0] < 622]      # 唇の合わせ目は、口の中へ抜けるので測らない
    for it in range(4):      # 一度では合いきらないので、当てては寄せる
        M = [(0, float(fz(v)), float(fy(u))-front(X, T, 0., float(fz(v)))) for v, u in PR]; K = [(x, z, y-(front(X, T, x, z)+front(X, T, -x, z))/2) for x, z, y in G]
        print('奥行きのずれ(u)', [round(k[2], 1) for k in K], '真ん中', [round(m[2], 1) for m in M[::4]])
        n = len(K); K += [(x, m[1], m[2]) for m, (v, _) in zip(M, PR) for x in (14, 28) if v < 330 or v > 660]; K += [(x, float(fz(v)), 0) for x in (26, 36) for v in (470, 500, 540)]; K += [(x, float(fz(v)), 0) for x in (48, 60) for v in (150, 300, 450, 600, 740)]
        sm = [.1]*len(M)+[1.]*n+[4.]*(len(K)-n); K = A(M+K); ok = np.isfinite(K[:, 2]); K, sm = K[ok], A(sm)[ok]; o = K[:, 0] > 0; K = np.r_[K, K[o]*[-1, 1, 1]]; sm = np.r_[sm, sm[o]]; f = RBF(K[:, :2], K[:, 2], kernel='linear', smoothing=sm)
        d = np.clip(f(np.stack([X[:, 0], np.clip(X[:, 2], 742, 885)], 1)), -12, 32); w = (1-ss(X[:, 1], -52, -20))*ss(X[:, 2], 738, 750)*(1-ss(X[:, 2], 874, 896)); X[:, 1] += d*w
'''+s[j:]
open(p,'w').write(s)
