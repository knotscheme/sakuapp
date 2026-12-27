import re
p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
# 紐：布と頭にぴんと張った線
i=s.index("    a = np.linspace(0, 2*np.pi, 57); c = np.cos(a); x = np.sin(a)*52.5"); j=s.index("    for dz, r_ in ((0, 2.0)")
s=s[:i]+'''    from scipy.spatial import ConvexHull
    a = np.linspace(0, 2*np.pi, 90, False); hp = np.c_[np.sin(a)*52.5, -15-69*np.cos(a)*np.where(np.cos(a) > 0, .92, 1)]; xc = np.linspace(-39, 39, 25); hp = np.r_[hp, np.c_[xc-.5, -85.6+13*np.abs(xc/39)**2.6]]; h = hp[ConvexHull(hp).vertices]; h = np.roll(h, -np.argmax(h[:, 1]), 0); h = np.r_[h, h[:1]]; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(h, axis=0), axis=1))]; t = np.linspace(0, l[-1], 57); x, y = [np.interp(t, l, h[:, i]) for i in (0, 1)]; x[1:-1], y[1:-1] = [(q[:-2]+2*q[1:-1]+q[2:])/4 for q in (x, y)]; z = 857+1.5*(y+15)/69+1.2*np.sin(t/l[-1]*4*np.pi)
'''+s[j:]
r("R = np.stack([C-S*ww[:, None]-dp, C+(O if surf else N)*(ww*th*(.6 if surf else 1))[:, None], C+S*ww[:, None]-dp, C-(O if surf else N)*(ww*th*.5)[:, None], C-S*ww[:, None]-dp])",
  "R = np.stack([C-S*ww[:, None]-dp, C+(O if surf else N)*(ww*th*(.6 if surf else 1))[:, None], C+S*ww[:, None]-dp]+([] if surf else [C-N*(ww*th*.5)[:, None], C-S*ww[:, None]]))")
r("F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*tc).sum() > 0","if surf: tc = O[F % m].mean(1)\n        F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*tc).sum() > 0")
i=s.index("    for lay, nb, w0, w1, r1 in ((0, 31"); j=s.index("    for dz in (-3.4, 0, 3.4)")
s=s[:i]+'''    def comb(lm, r1, start=0.):
        """前の生え際から、頭の上を櫛で梳いたように後ろの結び目へ。lm: 真ん中からの横の角度"""
        ph = np.radians(np.arange(0, 150, 1.)); g = lambda l, f: c0+np.stack([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1)*A([49., 61.5, 65.5]); q = g(np.full(len(ph), lm), ph); k = np.flatnonzero(hair_depth(q) > start); f0 = ph[k[0]] if len(k) else 1.2
        t = np.linspace(0, 1, 9); f = f0+(np.radians(207)-f0)*t; l = lm*np.interp(t, [0, .3, .55, .8, 1], [1, 1.04, .96, .55, .07]); rr = np.interp(t, [0, .12, .3, .8, 1], [.975, .5+.5*r1, r1, r1*.995, .985]); P = c0+(g(l, f)-c0)*rr[:, None]; P[0] = push(P[:1], .4, 8)[0]; return P
    for lay, nb, w0, w1, r1 in ((0, 25, 6.2, 7.2, 1.03), (1, 34, 2.8, 5, 1.052), (2, 26, 1., 2., 1.066)):
        for lm in np.linspace(-1.26, 1.26, nb)+rg.uniform(-.03, .03, nb)*(lay > 0): lock(comb(lm, r1+rg.uniform(-.006, .01), (0, rg.uniform(-.02, .16), rg.uniform(0, .3))[lay]), rg.uniform(w0, w1), .30, None, 'head', 13, .72, True, tip=.45, root=.12)
    for lay, nb, w0, w1, r1 in ((0, 9, 7, 8.5, 1.03), (1, 11, 3.5, 5.5, 1.05), (2, 8, 1.2, 2.2, 1.065)):      # うなじから結び目へ
        for b in np.concatenate([np.linspace(1.45, 2.95, nb), -np.linspace(1.45, 2.95, nb)])+rg.uniform(-.04, .04, 2*nb)*(lay > 0): k = abs(b); lock(back(b, hairline(k)*(1-.02*lay)-(.08*rg.random() if lay else 0), .97, r1+rg.uniform(-.008, .01)), rg.uniform(w0, w1), .30, None, 'head', 8, .72, True, tip=.35, root=.12)
'''+s[j:]
i=s.index("        for x, y, L, w, dx, z0 in ((7, -66"); j=s.index("        # もみあげ")
s=s[:i]+'''        for x0, L, dx, nn in ((6, 62, 24, 4), (13, 104, 27, 6), (24, 124, 21, 6)):      # 束ごとに、太い毛と細い毛を寄せる。根元は肌から
            for i in range(nn):
                w = (3., 2., 1.5, .9, .7, .6)[i]*rg.uniform(.9, 1.1); a_ = x0+rg.uniform(-3.5, 3.5); l = L*(1. if i == 0 else rg.uniform(.62, 1.05)); f = rg.uniform(-2, 5); b_ = np.arcsin(min(.95, a_/49/np.sin(hairline(.3)))); p0 = shell_(sg*b_, float(hairline(b_))-.04, .99); X = a_+dx+rg.uniform(-2.5, 2.5); y0 = p0[1]; z0 = p0[2]
                P = [p0, p0+A([sg*dx*.30, -7, 7]), A([sg*(X-3), y0-9+x0*.15, z0-4]), A([sg*(X+1), y0-8+x0*.30, z0-l*.35]), A([sg*(X+f*.4), y0-5+x0*.35, z0-l*.68]), A([sg*(X+f*1.5+2), y0-2+x0*.35, z0-l])]; lock(P, w, .45, A([1., .35*sg, 0]), 'hairs', 13, .45, wave=1.6, root=.12)
'''+s[j:]
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
i=s.index("def mask(im, th=9):"); j=s.index("def solid(im):")
s=s[:i]+'''def mask(im, th=7):
    """外の背景だけを抜く。白い布は背景と色が近いので、縁の線の外からつながる所だけを背景とみなす"""
    lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); bg = np.median(np.concatenate([lab[:, :10], lab[:, -10:]], 1), 1)[:, None]; near = np.linalg.norm((lab-bg)*[.6, 1.6, 1.6], axis=2) < th; core = ndi.binary_erosion(near, iterations=2, border_value=1); l, n = ndi.label(core); e = np.unique(np.r_[l[0], l[:, 0], l[:, -1]]); out_ = ndi.binary_dilation(np.isin(l, e[e > 0]), iterations=2); return ndi.binary_erosion(~out_, iterations=2)
'''+s[j:]
r("tekko=800,","tekko=800, skin=9000,")
r("P.append(skin_part())","""q = skin_part(); hi = dict(q); simplify(q, DEC['skin']); k = cKDTree(np.c_[hi['UV']*300, hi['V']*.2]).query(np.c_[q['UV']*300, q['V']*.2])[1]; q.update(old=hi['old'][k]+(q['UV']-hi['UV'][k])*hi['sc'][k][:, None]*A([hi['WH']]), bi=hi['bi'][k]); P.append(q)      # 肌は面を減らす""")
r("bx.append((u[q].max(0), c))","bx.append((u[q].max(0), c)); sc[q] = 1/s"); r("P = V[vi]; bx = []","P = V[vi]; bx = []; sc = np.zeros(n)"); r("bi=vi, old=uv[ui])","bi=vi, old=uv[ui], sc=sc, WH=(W, H))")
open(p,'w').write(s)
