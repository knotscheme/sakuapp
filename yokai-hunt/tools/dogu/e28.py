p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
i=s.index("    a, b = A([78.5, 8, 214.]), A([86.2, 12, 77.]); m = 40;"); j=s.index("    c_ = R[:-1].mean(0); fl")
s=s[:i]+"""    m = 40; zs2 = np.linspace(0, 1, m); a = np.linspace(0, 2*np.pi, 29); zz = 214-137*zs2; R = np.stack([shin(z, a, 1.6*((zs2[j]*8.4+a/(2*np.pi)) % 1)-.8+.4*np.sin(a*3+j*.7), 5*np.sin(a+.6)) for j, z in enumerate(zz)], 1)
"""+s[j:]
i=s.index("    coil(a, b, [(.085"); j=s.index("def coil(a, b,")
# 足の定義は coil の手前にある
j=s.index("FO, FD, FT = ")
s=s[:i]+"""    for z, sl in ((203, 1.), (197.5, -1.2), (100, 1.4), (94.5, -1.2), (90, .8)):
        t = np.linspace(0, 2*np.pi, 25); P = shin(z, t, 1.5, sl*np.sin(t+z)); P[-1] = P[0]; V, F, U, L = tube(P, 1.7, 5, cap=False); put('himo_s', V, F, U, (24, 160), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=L/60)
    for z, x, ln in ((200, 1, 20), (97, -1, 17)):      # 結び目の切れ端
        p = shin(z, A([np.pi/2*x+.25]), 1.5)[0]
        for d in (-3, 4): V, F, U, L = tube(spline([p-[2*x, 0, 0], p+[4*x, 1, -3], p+[(6+d)*x, 2, -ln*.55], p+[(5+d)*x, 1, -ln]], 6)[0], [1.8, 2, 2, 1.8, 1.4, .6], 5); put('kire', V, F, U, (24, 60), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.4)


_SZ = [79, 87, 107, 134.5, 168, 197, 230]      # 脚絆の輪郭（設定画の正面と横から）
def shin(z, a, off=0., dz=0.):
    f = lambda v: float(np.interp(z, _SZ, v)); x0, x1 = f([62, 64, 61.8, 55.7, 47.3, 44.6, 44]), f([107, 104.9, 105.9, 106.6, 108.6, 109.3, 110]); u0, u1 = f([18.5, 20.5, 19.5, 12.7, 7.6, 4.2, 4]), f([64.5, 61.8, 61.8, 65.9, 70, 67.9, 68])
    xc, rx, uc, ru = (x0+x1)/2, (x1-x0)/2, (u0+u1)/2, (u1-u0)/2; yc = (uc-.39*xc)/.92; ry = np.sqrt(max(ru**2-(.39*rx)**2, 60))/.92; return np.stack([xc+(rx+off)*np.sin(a), yc-(ry+off)*np.cos(a), np.full(len(a), float(z))+dz], 1)


"""+s[j:]
r("f.cap((84.5, 11, 128), (84.8, 12, 62), 24, 20.6, 7, mir=False)","f.cap((84.3, 9, 104), (84.8, 11.5, 62), 17, 20.6, 7, mir=False)"); r("f.f = np.maximum(f.f, 8.6-g[2]);","f.f = np.maximum(np.maximum(f.f, 8.6-g[2]), g[2]-96);")
r("[2, 10, 16, 18.8, 19.5, 19.8, 21.8, 24.6, 25, 23.4, 19.5, 13.5, 2]","[2, 10, 16, 18.8, 19.5, 19.8, 21.8, 24.6, 25.2, 24.4, 21.8, 17, 4]")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("f((52, 72, 90))*(1+.20*fib)","f((47, 62, 76))*(1+.22*fib)"); r("return f((56, 76, 94))*(1+.2*st)","return f((52, 68, 84))*(1+.2*st)")
r("x, y = fn(q); xs","x, y = fn(q); x = x+(np.interp(q[:, 2], [440, 528], [-60, -44])/1.332 if v == 'left' and p['name'].startswith(('tekko', 'uchisode')) else 0); xs")
r("face-.18)/.82","face-cut)/(1-cut)"); r("    pair = any(","    cut = .30 if p['name'].startswith(('kyahan', 'tekko')) else .18; pair = any(")
open(p,'w').write(s)
