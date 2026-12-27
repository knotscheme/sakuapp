def shard(s, p, d, ln, r, cell='ice', N=(0, 1, 0), sq=.62, n=5, rot=0.):      # 氷の棘。根元は細く、三割で太り、先は針
    p, d, N = (np.array(q, float) for q in (p, d, N)); d /= np.linalg.norm(d); a = np.cross(N, d); a /= np.linalg.norm(a); b = np.cross(d, a)
    s.sweep([[tuple(p+d*ln*q+(a*math.cos(2*PI*i/n+rot)+b*math.sin(2*PI*i/n+rot)*sq)*r*k) for i in range(n)] for q, k in ((0, .60), (.10, .92), (.30, 1), (.62, .56), (1, .02))], cell, bend=False, smooth=False)
def petal(s, a, R0, R1, w, z0, rise, curl, cell='petal', ov=1., m=11, th=.0011):      # 椿の一枚。a: 向き、R0→R1: 根元と先、rise: 先の高さ、curl: 先の反り
    c_, n_ = math.cos(a), math.sin(a); rr = []; K = 7
    for j in range(m):
        q = j/(m-1); r = R0+(R1-R0)*q; ww = w*(math.sin(PI*(.16+.70*q))**.75)*(1-.0*q) if q < .72 else w*(math.sin(PI*(.16+.70*.72))**.75)*max(.03, 1-((q-.72)/.28)**1.35); z = z0+rise*q**1.5-curl*max(0, q-.55)**2*5
        f = []
        for sg in (1, -1):
            for i in range(K):
                u = (-1+2*i/(K-1))*sg*-1; cup = (.30*abs(u)**2-.10*math.exp(-(u/.12)**2))*ww*(1-.55*q); t = th*(1-abs(u)**4)*(1-.6*q)*sg; f.append(((r-.10*ww*u*u)*c_-u*ww*n_, ((r-.10*ww*u*u)*n_+u*ww*c_)*ov, z+cup+t))
        rr.append(f)
    s.sweep(rr, cell, bend=False)
def hyoka():      # 骨女の刀。設計図 art/raw/hyoka_sword.jpg
    L = .80; s = Sword(.024, L); y, x = yx(256, 256); n = noise(256, 256, 8, 8)
    s.tex('wood', 0, (lambda t: (t[0]*.96+C('4a1f1c')*.10, t[1]*.6, t[2]*.55, t[3]))(t_wood(256, 256, '6a3630', '321615'))); s.tex('gold', 1, flat(256, 256, 'b98f45', .30, 1., .18, .25)); s.tex('string', 2, flat(256, 256, 'e6dcc0', .35, .1, .10))
    sp = np.sin((y/256*1.0+x/256*13)*2*PI); s.tex('cord', 3, (mix(C('a5281c')*(.62+.5*n[..., None]), C('c99a4a')[None, None], st(.55, .8, sp)), .5+.5*sp, np.full((256, 256), .75), np.zeros((256, 256))))
    # 花びら：根元は深い紅、先と縁は霜。横=根元から先
    v, u = x/256, np.abs(y/128-1); f1, f2 = noise(256, 256, 34, 10, 4), noise(256, 256, 90, 90, 2); vein = .5+.5*np.cos((y/128-1)*26*(1.1-.35*v)); fr = np.clip(st(.52, .95, v+.34*(f1-.5)+.14*u*u)+st(.80, 1.02, u+.22*(f1-.5))*st(.2, .6, v)*.8, 0, 1); sg = (f2 > .74)*st(.25, .6, v)*.45
    red = C('b3261f')*(.62+.50*st(0, .7, v)[..., None])*(.86+.16*vein[..., None])*(.9+.2*n[..., None]); ice = mix(C('b9d6e6')[None, None], C('f3fafd')[None, None], np.clip(f1*1.1, 0, 1)); s.tex('petal', 4, (mix(red, ice, np.maximum(fr, sg)), .35*vein+.5*fr*f2, .42-.18*fr, np.zeros((256, 256))))
    k = noise(256, 256, 5, 3, 4); s.tex('ice', 5, (mix(mix(C('5fa9c8')[None, None], C('d9f1fa')[None, None], np.clip(.15+.75*v+.5*(k-.5), 0, 1)), C('ffffff')[None, None], np.clip((np.abs(np.sin(k*24))-.90)*7, 0, 1)*.8), k*.6, .10+.10*k, np.full((256, 256), .08)))
    s.tex('ivory', 6, (lambda t: (np.clip(t[0]*1.0, 0, 1), t[1]*.5, t[2]*.8, t[3]))(t_bone(256, 256, 'e6d9b8', 'a58c5e')))
    # 刀身：絵の氷と刃文を、そのまま写す
    B = unroll('hyoka_sword', ((509, 226), (600, 231.5), (700, 234.5), (800, 234.5), (880, 230.5), (960, 225), (1040, 216), (1120, 205), (1180, 194), (1240, 178), (1287, 163)), ((509, 276), (600, 281), (700, 284), (800, 284), (900, 279.5), (1000, 269), (1100, 250), (1160, 234), (1210, 214), (1250, 194), (1287, 164)), 510, 1285, False)[..., ::-1]/255
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA); Y = np.arange(256)[:, None]/256; c[:6] = c[6:7]; c[-10:] = c[-11:-10]; c = np.clip(c*1.16+.03, 0, 1); l = c.mean(-1); c = mix(c, C('bfe6f4')[None, None], .16*np.ones((256, 1024))); s.tex('blade', 'blade', (np.clip(c, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 7))*1.6, .14+.10*(1-l), np.full((256, 1024), .28, np.float32)))
    # 鞘：朱漆に金の椿、雪の結晶、先は氷
    A_ = unroll('hyoka_sword', ((490, 541), (600, 543), (700, 545), (800, 546), (900, 541), (950, 530), (1040, 518), (1100, 512), (1166, 502)), ((490, 597), (600, 601), (700, 602), (800, 600), (900, 595), (1000, 590), (1060, 583), (1120, 573), (1166, 565)), 492, 1164, True)[..., ::-1]/255; c = cv2.resize(A_, (1024, 256), interpolation=cv2.INTER_AREA); hs = cv2.cvtColor(c.astype(np.float32), cv2.COLOR_RGB2HSV); Q = np.arange(1024)[None]/1024
    au = np.clip((hs[..., 0]-18)/9, 0, 1)*np.clip((62-hs[..., 0])/8, 0, 1)*np.clip((hs[..., 1]-.30)/.15, 0, 1)*st(.62, .55, Q); wh = np.clip((.62-hs[..., 1])/.22, 0, 1)*np.clip((c.mean(-1)-.30)/.2, 0, 1)*st(.40, .46, Q); l = c.mean(-1); c = c*(1+.10*(1-wh[..., None])); s.icy = st(.56, .72, Q)*np.ones((256, 1)); s.tex('saya', 'saya', (np.clip(c, 0, 1), .30*au+(l-cv2.GaussianBlur(l, (0, 0), 6))*1.6*s.icy, .20+.12*au-.06*s.icy, .85*au))
    s.blade(.0460, .0385, .0082, hi=0, kiss=.125, N=64); s.sweep([s.oval(a, b, z) for a, b, z in ((.0225, .0088, .012), (.0238, .0098, .013), (.0238, .0098, .0445), (.0244, .0104, .046), (.0244, .0104, .049), (.0232, .0092, .050))], 'gold')
    # 棟に咲く、氷の羽。根元と、切先寄りの二か所
    bk = lambda z: s.curve(z)-(.046-.0075*z/L)/2+.0035; g = np.random.default_rng(12)
    for z, ln, r, an in ((.055, .026, .0036, 40), (.070, .040, .0044, 33), (.088, .030, .0036, 45), (.100, .052, .0050, 31), (.122, .034, .0036, 26), (.140, .030, .0030, 17),
                         (.425, .030, .0032, 20), (.446, .058, .0050, 29), (.470, .034, .0038, 40), (.492, .070, .0060, 36), (.515, .046, .0048, 48), (.532, .098, .0074, 38), (.556, .052, .0054, 50), (.574, .112, .0084, 40), (.600, .060, .0058, 28), (.622, .066, .0054, 22), (.648, .040, .0040, 15)):
        for k in range(3): a = math.radians(an+(0, 11, -9)[k]); q = (1, .56, .44)[k]; e = (0, .0024, -.0024)[k]; shard(s, (bk(z)+.004, e, z+(0, .006, -.007)[k]), (-math.sin(a), e*60, math.cos(a)), ln*q, r*(1, .72, .66)[k], rot=g.uniform(0, 1))
    for z0, z1, m in ((.055, .185, 9), (.42, .69, 17)):      # 刃の面へ伏せる、細い羽枝
        for i in range(m):
            z = z0+(z1-z0)*(i+.5)/m; sg = 1 if i % 2 else -1; h = .0046-.0011*z/L; x0 = bk(z)+.006+.002*(i % 3); a = math.radians(g.uniform(14, 34)); shard(s, (x0, sg*h, z), (math.sin(a)*(1 if i % 3 else -.6), 0, math.cos(a)), g.uniform(.022, .040), .0024, N=(0, sg, 0), sq=.42)
    # 鍔：霜の降りた椿。三重の花びらが、刃の側へ開く
    for m, R0, R1, w, z0, rise, curl, ph in ((8, .012, .0760, .0235, -.0110, .010, .012, .20), (7, .012, .0620, .0205, -.0040, .021, .010, .52), (5, .012, .0445, .0165, .0020, .029, .004, .10)):
        for i in range(m): petal(s, 2*PI*i/m+ph, R0, R1*(1+.05*math.sin(i*2.7)), w, z0+.0016*(i % 2), rise, curl, ov=.94)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.016, .012, -.013), (.024, .019, -.012), (.024, .019, -.007), (.016, .012, -.004))], 'gold')
    for i in range(22): a = 2*PI*i/22; e = 1+.10*(i % 2); s.tube([(.0225*math.cos(a), .0110*math.sin(a), .004), (.0262*math.cos(a)*e, .0148*math.sin(a)*e, .018), (.0290*math.cos(a)*e, .0180*math.sin(a)*e, .030-.003*(i % 2))], .00115, 'gold', 5, bend=False); ball(s, (.0292*math.cos(a)*e, .0182*math.sin(a)*e, .0312-.003*(i % 2)), .0023, 'gold', 7)
    for sx, an, ln in ((-1, 22, .098), (-1, 47, .100), (1, 22, .094), (1, 46, .098)):      # 簪：二股の足と、丸い頭
        a = math.radians(an); d = np.array([sx*math.cos(a), .10 if an < 30 else -.10, -math.sin(a)]); d /= np.linalg.norm(d); o = np.array([sx*.012, 0, -.008]); e = np.cross(d, (0, 1, 0)); at = lambda q, k=0.: tuple(o+d*ln*q+e*k)
        for sg in (1, -1): s.tube([at(.20, .0030*sg), at(.45, .0036*sg), at(.66, .0034*sg), at(.72, .0012*sg)], .0016, 'gold', 6, bend=False)
        s.tube([at(.70), at(.76), at(.84), at(.90)], lambda q: .0032-.0012*math.sin(PI*q), 'gold', 8, bend=False); s.tube([at(.88), at(.92), at(.965), at(1.0), at(1.02)], lambda q: .0022+.0032*math.sin(PI*min(1, q*.95+.05)), 'gold', 9, bend=False)
    # 柄：三味線の棹。鍔元が太く、糸倉へ細くなる
    s.HL = HL = .325; zk = ((-.012, .0190, .0140), (-.10, .0176, .0132), (-.185, .0160, .0124), (-.205, .0168, .0126), (-.216, .0212, .0130), (-.228, .0216, .0130), (-.240, .0196, .0126)); f_ = lambda i: (lambda z: float(np.interp(-z, [-q[0] for q in zk], [q[i] for q in zk]))); s.ha, s.hb = f_(1), f_(2)
    box_ = lambda hx, hy, z, cx=0., p=3.2: [(cx+hx*np.sign(math.cos(t))*abs(math.cos(t))**(2/p), hy*np.sign(math.sin(t))*abs(math.sin(t))**(2/p), z) for t in (2*PI*i/24 for i in range(24))]
    s.sweep([box_(s.ha(z), s.hb(z), z, p=2.6) for z in np.r_[np.linspace(-.2280, -.2050, 5), np.linspace(-.19, -.012, 12)]], 'wood')
    s.sweep([box_(s.ha(-.02)+a, s.hb(-.02)+a, z, p=2.6) for a, z in ((.0002, -.0345), (.0018, -.0335), (.0012, -.0310), (.0012, -.0170), (.0020, -.0150), (.0020, -.0125))], 'gold')
    for sg in (1, -1): s.sweep([box_(hx, .0125, z, cx=sg*cx) for hx, cx, z in ((.0064, .0120, -.293), (.0058, .0126, -.280), (.0056, .0138, -.255), (.0062, .0148, -.226))], 'wood')      # 糸倉の、二本の枠
    def head(q): z = -.288-.044*q; return .0186+.0135*q**1.7, .0127-.0010*q, z
    s.sweep([[(a, b, z-.0085*q*(1-(a/hx)**2)) for a, b, z in box_(hx, hy, z, p=4)] for q in np.linspace(1, 0, 9) for hx, hy, z in (head(q),)], 'wood')      # 海老尾
    s.sweep([box_(.0156, .0136, z, p=5) for z in (-.2330, -.2325, -.2295, -.2290)], 'gold')      # 糸を受ける金
    for sg in (1, -1):
        for k in (-1, 0, 1): s.tube([(k*.0072, sg*(s.hb(-.03)*.965+.0014), -.030), (k*.0066, sg*(s.hb(-.12)*.96+.0013), -.12), (k*.0056, sg*(s.hb(-.21)*.97+.0013), -.21), (k*.0050, sg*.0146, -.2312), (k*.0045, sg*.0040, -.2460-.0135*(k+1))], .00062, 'string', 5)
    for sx, z, y0 in ((-1, -.250, .001), (-1, -.274, -.001), (1, -.256, -.001), (1, -.280, .001)):      # 糸巻き
        s.tube([(-sx*.014, y0, z), (sx*.024, y0, z-.001*sx)], .0030, 'gold', 8); s.sweep([[(sx*(.022+.046*q), y0+r*math.sin(2*PI*i/6+.26), z-.004*q*0-.006*q+r*math.cos(2*PI*i/6+.26)) for i in range(6)] for q, r in ((0, .0034), (.10, .0036), (.22, .0040), (.90, .0072), (.97, .0070), (1, .0056))], 'gold', smooth=False)
    s.tube([(.0125, .0135*math.cos(t), -.2865+.0085*math.sin(t)*0+.0*t) if 0 else (.0125+.0085*math.cos(t), .0142*math.sin(t), -.2870) for t in np.linspace(0, 2*PI, 21)], .0024, 'cord', 7)
    for q, ln, y1 in ((1, .096, .010), (-1, .070, -.008)):      # 紅と金の組み紐、二つの房
        P = np.array([(.019, y1*.4, -.287), (.036, y1, -.300), (.036+ln*.45, y1*1.2, -.300), (.040+ln*.75, y1, -.288+.010*q), (.040+ln, y1, -.282+.018*q)]); u = np.linspace(0, 1, 16); Bz = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in u]) @ P; s.tube(Bz, .0023, 'cord', 7, bend=False); e, dr = Bz[-1], Bz[-1]-Bz[-2]; dr /= np.linalg.norm(dr); ball(s, tuple(e), .0044, 'gold', 9); s.fur(lambda q_, e=e, dr=dr: (e+dr*.003, dr), 'tuft', 34, .030, .0026, .15, .0011) if 'tuft' in s.cells else None
    # 鞘
    E_ = .815; nz = np.random.default_rng(5).uniform(0, 6.28, 6); ic = lambda q: float(st(.60, .74, q)); pr = lambda t, q: 1+ic(q)*(.075*math.sin(3*t+nz[0]+q*21)+.05*math.sin(5*t-q*37+nz[1])+.05*math.sin(q*63+2*t+nz[2])+.05)
    s.saya('saya', .0290, .0175, .0268, .0162, 32, pr, E_, 64); s.sweep([s.oval(.0290*k, .0175*k, z, cx=-.001) for k, z in ((1.0, .0105), (1.13, .0110), (1.13, .0165), (1.06, .0175), (1.06, .0400), (1.13, .0415), (1.13, .0465), (1.0, .0475))], 'gold')
    g = np.random.default_rng(8)
    for i in range(26): t = g.uniform(0, 2*PI); z = g.uniform(.50, .74); shard(s, (s.curve(z)-.001+s.sa(z)*.97*math.cos(t), s.sb(z)*.97*math.sin(t), z), (math.cos(t)*.20, math.sin(t)*.20, 1), g.uniform(.018, .042), g.uniform(.0022, .0042), sq=.5)
    # 先：金の口金と、象牙の撥
    ze = E_-.034; X_ = s.curve(ze); sl = (s.curve(ze+.01)-s.curve(ze-.01))/.02; fx = lambda x_, y_, z: (X_-.001+x_+sl*(z-ze), y_, z)
    def fan_(q, hx, hy): return [(a, b, ze+.012+.105*q+.016*q*q*(1-(a/hx)**2)) for a, b, _ in box_(hx, hy, 0, p=5)]
    s.sweep([[fx(*p) for p in fan_(q, .0245+.0325*q**1.9, .0135*(1-q)**.8+.0022)] for q in np.linspace(0, 1, 14)], 'ivory', bend=False)
    s.sweep([[fx(a, b, ze+dz) for a, b, _ in s.oval(s.sa(ze)*k, s.sb(ze)*k, 0)] for k, dz in ((1.0, -.006), (1.12, -.005), (1.15, .000), (1.09, .002), (1.09, .016), (1.15, .018), (1.13, .023), (.95, .024))], 'gold', bend=False)
    Q = [(.0275, 0), (.0275, .014), (.0215, .020), (.0245, .033), (.0165, .028), (.0105, .030), (.0060, .046), (0, .056)]; Q = Q+[(-a, b) for a, b in Q[-2::-1]]; W_ = [(.0275, 0), (.0215, -.008), (.0135, -.007), (.0085, -.017), (0, -.034)]; W_ = W_+[(-a, b) for a, b in W_[-2::-1]]
    for sg in (1, -1):      # 猪の目の唐草の飾り板。撥の側と、鞘の側へ
        for P, dz, hh in ((Q, .010, lambda x_, z: .0135*(1-max(0, z-.012)/.105)**.8+.0032), (W_, -.002, lambda x_, z: s.sb(ze)*1.13*math.sqrt(max(.10, 1-(x_/(s.sa(ze)*1.16))**2))+.0008)):
            m = len(P); cz = sum(b for _, b in P)/m; V = []; F = []; UV = []
            for k, up in ((1, -.003), (1, .0006), (.86, .0018), (.45, .0022)):
                V += [fx(a*k, sg*(hh(a*k, dz+cz+(b-cz)*k)+up), ze+dz+cz+(b-cz)*k) for a, b in P]
            V.append(fx(0, sg*(hh(0, dz+cz)+.0022), ze+dz+cz)); N_ = len(V)-1
            for r in range(3):
                for i in range(m): j = (i+1) % m; q = (r*m+i, r*m+j, (r+1)*m+j, (r+1)*m+i); F.append(q if sg > 0 else q[::-1]); UV.append([(.2*r, i/m), (.2*r, j/m), (.2*r+.2, j/m), (.2*r+.2, i/m)])
            for i in range(m): j = (i+1) % m; q = (3*m+i, 3*m+j, N_); F.append(q if sg > 0 else q[::-1]); UV.append([(.6, i/m), (.6, j/m), (.8, .5)])
            s.add(V, F, UV, 'gold', False)
            s.tube([fx(a*.72, sg*(hh(a*.72, dz+cz+(b-cz)*.72)+.0024), ze+dz+cz+(b-cz)*.72) for a, b in P+P[:1]], .0007, 'gold', 4, bend=False)
    return s
