p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("wraps(); KS.build_feet()","wraps(); build_feet()")
r("a, b = A([78.5, 8, 214.]), A([88.5, 14, 52.]); m = 44;","a, b = A([78.5, 8, 214.]), A([86.2, 12, 77.]); m = 40;")
r("R = limb(a, b, zs2, 28, saw, tilt=6); V, F, U","""R = limb(a, b, zs2, 28, saw, tilt=6)
    c_ = R[:-1].mean(0); fl = np.clip((zs2-.93)/.07, 0, 1); R += (R-c_)*(.10*fl)[None, :, None]; th = np.linspace(0, 1, 29); teeth = np.interp((th*9) % 1, [0, .35, .5, 1], [0, 1, .8, 0])*(5+3*np.sin(np.floor(th*9)*2.3)); teeth[-1] = teeth[0]; R[:, -1, 2] -= teeth; R[:, -2, 2] -= teeth*.4      # 破れた裾
    e = R[:, -1]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.09, e+(c-e)*.16+[0, 0, 12]], 1); V, F, U = grid(Q); k = Q.shape[1]; n_ = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); q = V[F].mean(1)-c; F = F if (n_[:, :2]*q[:, :2]).sum() < 0 else F[:, ::-1]; put('kyahan_e', V, F, U, (200, 14), mat='darkhem', w='shin', mir=True)
    V, F, U""")
r("coil(a, b, [(.055, .5, .5), (.10, -.6, .55), (.80, .8, .5), (.86, -.6, .5)], [(.12, .80, 1), (.12, .80, -1)], 6.2, 1.9, 'shin', 'himo_s')","coil(a, b, [(.085, .6, .5), (.125, -.7, .55), (.82, .9, .5), (.865, -.8, .5), (.905, .5, .5)], [], 5.6, 1.7, 'shin', 'himo_s')")
r("for z, x, ln in ((.085, 1, 20),): c","for z, x, ln in ((.105, 1, 20), (.86, -1, 17)): c"); r("p = cast(c, A([1., .2, 0]), 7., inner=True)","p = cast(c, A([1.*x, .2, 0]), 7., inner=True)"); r("p+[5, 1, -6], p+[7+d, 2, -ln*.6], p+[5+d, 1, -ln]","p+[5*x, 1, -6], p+[(7+d)*x, 2, -ln*.6], p+[(5+d)*x, 1, -ln]")
r("def coil(a, b,","""FO, FD, FT = A([79., 47, 0]), A([.28, -.96, 0]), A([.96, .28, 0])      # 足の座標：かかとの後ろ端、つま先の向き、外側の向き
def build_feet():
    \"\"\"足袋・草履・紐。設定画：甲がなだらかに下がり、親指側が長い。鼻緒も紐も縄\"\"\"
    from sculpt import Field, clean
    from scipy import ndimage as ndi
    f = Field((42, -108, -2), (152, 62, 124), 1.5); ks = [4, 7, 13, 22, 36, 55, 75, 94, 108, 119, 128, 134, 138]
    W_, T_, H_ = [pchip(ks, v) for v in ([2, 10, 16, 18.8, 19.5, 19.8, 21.8, 24.6, 25, 23.4, 19.5, 13.5, 2], [0, 0, 0, 0, .4, 1., 1.6, 1.6, .8, -.6, -2.6, -4.6, -6], [16, 27, 40, 52, 58, 54, 45, 36, 30.5, 27, 23.5, 20, 13])]
    def foot(x, y, z):
        dx, dy = x-FO[0], y-FO[1]; q = dx*FD[0]+dy*FD[1]; t = dx*FT[0]+dy*FT[1]; sc = np.clip(q, 4, 138); w = W_(sc); h = H_(sc); tt = (t-T_(sc))/w; up = np.clip((z-14)/np.maximum(h-14, 3), 0, None); lo_ = np.clip((14-z)/7, 0, None)
        tt = tt*(1+.55*np.clip((z-20)/45, 0, 1)*np.clip((95-q)/50, 0, 1))      # 甲は上へ行くほど細い
        k = (np.abs(tt)**2.3+up**2.0+lo_**3)**(1/2.3); d = (k-1)*np.minimum(w, 14); return np.maximum(d, np.maximum(q-138, 4-q))
    f._put(foot, (42, -108, -2), (152, 62, 70), 6); f.cap((84.5, 11, 128), (84.8, 12, 62), 24, 20.6, 7, mir=False); f.cap((84.8, 12, 62), (85, 21, 34), 20, 17, 8, mir=False); f.ell((105.5, 13, 52), (4.5, 7, 7), 8, mir=False); f.ell((65, 8, 55), (4.5, 7, 7), 8, mir=False)
    g = np.meshgrid(*[f.lo[i]+f.h*np.arange(f.n[i]) for i in range(3)], indexing='ij', sparse=True); dx, dy = g[0]-FO[0], g[1]-FO[1]; q, t = dx*FD[0]+dy*FD[1], dx*FT[0]+dy*FT[1]; f.f += 7.5*np.exp(-((t+7+.05*(q-110))/1.7)**2)*np.clip((q-107)/8, 0, 1); f.f = np.maximum(f.f, 8.6-g[2]); f.f = ndi.gaussian_filter(f.f, .6)
    v, fa = clean(*f.mesh(.3), 300); put('tabi', v, fa, np.zeros((len(v), 2)), (360, 360), mat='tabi', w='foot', mir=True, smart=True)
    at = lambda p: ndi.map_coordinates(f.f, ((p-f.lo)/f.h).T, order=1, mode='nearest')
    def on_(q, off):
        \"\"\"足の面から off だけ外へ\"\"\"
        q = A(q, float).copy()
        for _ in range(7): g_ = np.stack([at(q+e)-at(q-e) for e in np.eye(3)*1.5], 1); g_ = nz(g_); q += g_*np.clip(off-at(q), -6, 6)[:, None]; q[:, 2] = np.maximum(q[:, 2], 8.5)
        return q
    st = lambda q, t, z: FO+FD*q+FT*t+A([0, 0, z])
    def cord(nm, pts, rad, n, w='foot', keep=(), smooth=1):
        P = spline(pts, n)[0]; Q = on_(P, rad*.55); m_ = np.ones(n); m_[list(keep)] = 0; Q = P+(Q-P)*m_[:, None]; Q[1:-1] = (Q[:-2]+4*Q[1:-1]+Q[2:])/6; V, F, U, L = tube(Q, rad, 6); put(nm, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/45)
    # 草履
    t = np.linspace(0, 2*np.pi, 41); q = 70.5-72.5*np.cos(t); sc = np.clip(q, 4.2, 137.8); wo = np.interp(q, [-2, 2, 10, 24, 50, 75, 98, 112, 124, 134, 140, 143], [0, 11, 18.5, 22.3, 22.6, 24.4, 28, 28.6, 26.6, 20.5, 12.5, 0]); L = np.stack([st(a, float(T_(b_))+np.sign(np.sin(u_))*w_, 0)[:2] for a, b_, u_, w_ in zip(q, sc, t, wo)]); L[-1] = L[0]
    c = L[:-1].mean(0); P = np.stack([np.c_[c+(L-c)*k, np.full(41, z)] for z, k in ((0, .955), (1.8, .99), (4.5, 1.), (7.4, .99), (9., .95), (9., .0))], 1); V, F, U = grid(P); F = out(V, F); put('zori', V, F, U, (420, 80), mat='zori', tex='extra', w='foot', mir=True)
    tp = st(109, -7, 31)      # 鼻緒：指の股から、甲の両脇へ
    cord('hanao', [tp, st(103, 3, 35), st(90, 15, 32), st(77, 22, 20), st(69, 24, 9.5)], 2.9, 11); cord('hanao', [tp, st(103, -14, 33), st(92, -19, 26), st(80, -21, 17), st(72, -22, 9.5)], 2.9, 10)
    V, F, U, l_ = tube(spline([tp+[0, 0, 2.5], st(113, -7.2, 24), st(113, -7.2, 9)], 5)[0], 2.9, 6); put('hanao', V, F, U, (24, 160), mat='cord', tex='extra', w='foot', mir=True, share='cord', rep=l_/45)
    kn = st(47, -2.5, 68)      # 足首の前の結び目
    for sg in (1, -1):
        e = 22.5 if sg > 0 else -20.5; cord('chi', [st(64, e, 9), st(62, e, 19), st(58, e*.99, 23.5), st(54, e*.98, 19), st(52, e*.97, 9)], 2.1, 9)      # 乳（わきの輪）
        cord('himo', [kn, st(52, sg*10, 57), st(56, sg*18, 40), st(59, e, 22)], 2., 8); cord('himo', [kn, st(46, sg*15, 55), st(48, sg*19, 38), st(55, e, 21)], 1.8, 8)
        cord('himo', [st(57, e, 21), st(40, sg*20.5, 26), st(20, sg*17, 38), st(8, sg*5, 46), st(9, -sg*7, 52), st(20, -sg*17, 60), st(33, -sg*20, 66)], 2., 15)
    a = np.linspace(0, 2*np.pi, 21)
    for z, rad in ((66.5, 2.2), (70.5, 2.1)): Q = np.stack([84.7+24*np.sin(a), 12-24*np.cos(a), z+1.1*np.sin(a*2+z)], 1); Q = on_(Q, 1.3); Q[:, 2] = z+1.1*np.sin(a*2+z); Q[-1] = Q[0]; V, F, U, L_ = tube(Q, rad, 6, cap=False); put('himo_a', V, F, U, (24, 160), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=L_/45)
    kq = on_(A([kn]), 2.)[0]; V, F, U = lathe([(.1, -5), (4.4, -3.8), (5.6, 0), (4.4, 3.8), (.1, 5)], 8, kq, nz(A([.6, -1, .2]))); put('himo_k', V, F, U, (24, 24), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.3)


def coil(a, b,""")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("tabi=900","tabi=1300")
r("def like(c, mt):","def like(c, mt, wrap=False):"); r("    if mt == 'dark': return","    if wrap: return (V < 150) & ~red & ~((H < 16) & (S > 62) & (V > 122))\n    if mt == 'dark': return")
r("lk = like(c, mt) if","lk = like(c, mt, p['name'].startswith(('kyahan', 'tekko'))) if")
r("col += (A([64, 78, 90])-col)*(du*.5)[:, None]; col *= (1-.4*np.exp(-((pos[:, 0]-(109.5-(pos[:, 1]+52)*.10))/1.6)**2)*(pos[:, 1] < -30))[:, None]",
"""d_ = pos-M.FO; q_ = d_ @ M.FD; t_ = d_ @ M.FT; pt = sum(np.sin(pos @ A(k_)+f_) for k_, f_ in (((.11, .07, .05), 0), ((-.06, .13, .09), 2), ((.21, -.17, .12), 4), ((.35, .28, -.3), 1)))/4; mud = np.clip(du*.55+.35*np.clip((q_-95)/40, 0, 1)+.30*pt, 0, .8); col = col*(1+.16*pt)[:, None]; col += (A([58, 74, 88])-col)*mud[:, None]
                col *= (1-.6*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.28*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]""")
open(p,'w').write(s)
p=__import__('os').environ['S']+'/ft.py'; s=open(p).read()
s=s.replace("new(z,75,q,900,620) for z in (0,-67,180)","new(z,75,q,900,620,e) for z,e in ((0,13),(-67,13),(180,13))"); open(p,'w').write(s)
