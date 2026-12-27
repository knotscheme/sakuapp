p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("(80, 6, 640), 38, 44), (.2, (97, 6, 740), (88, 8, 628), 40, 46)","(80, 6, 640), 26, 30), (.2, (97, 6, 740), (88, 8, 628), 37, 41)")
r("(97, 15, 602), 46, 42), (.84, (154, 25, 613), (98, 16, 599), 44, 40), (.92, (166, 26, 594), (99, 17, 596), 42, 42), (1., (166, 27, 560), (101, 18, 590), 36, 38)","(97, 15, 602), 46, 47), (.84, (156, 25, 613), (98, 16, 599), 44, 48), (.92, (166, 26, 594), (99, 17, 595), 42, 50), (1., (166, 27, 560), (101, 18, 588), 37, 45)")
r("np.where(p > 0, f, k); return C","np.where(p > 0, f, k); C[..., 1] -= np.sign(p)*(np.abs(p)**.45-np.abs(p)**.8)*np.where(p > 0, f, k)*ss(s, .55, .8)*.8; return C")
r("P = push2(P); P[-1] = P[0]; V, F, U = grid(P); F = out(V, F); put('sleeve', V","P = push2(P); P[-1] = P[0]; V, F, U = grid(P); F = out(V, F)\n    from scipy import ndimage as ndi\n    Pc = P[:-1]; Pc = Pc*.35+.65*np.stack([ndi.gaussian_filter(Pc[..., i], (.9, .8), mode=('wrap', 'nearest')) for i in range(3)], -1); P = np.concatenate([Pc, Pc[:1]]); V = P.reshape(-1, 3); put('sleeve', V")
r("for b in np.linspace(-3.0, 3.0, nb)+","for b in 3.*np.sign(np.linspace(-1, 1, nb))*np.abs(np.linspace(-1, 1, nb))**1.3+"); r("rg.uniform(w0, w1), .30, None, 'head', 10, .72, True, tip=.35)","rg.uniform(w0, w1)*np.interp(k, [0, .8], [.55, 1]), .30, None, 'head', 10, .72, True, tip=.35, root=.08)")
r("wave=0., tip=.03):\n        C, L = spline(P, m); q = np.linspace(0, 1, m); T","wave=0., tip=.03, root=.6):\n        C, L = spline(P, m); q = np.linspace(0, 1, m); T"); r("[.6, 1, .9, tip])\n        O","[root, 1, .9, tip])\n        O")
r("[.98, 1.0, 1.14, 1.36, 1.48, 1.54, 1.95, 2.16]","[1.0, 1.03, 1.20, 1.44, 1.50, 1.55, 1.95, 2.16]")
open(p,'w').write(s)
