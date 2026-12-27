def relief(s, f, box, thr, cell, zc, L, side, up, N=(64, 40)):      # 絵の金具を、そのまま浮き彫りにする（右=切先、下=刃）
    im = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); x0, y0, x1, y1 = box; c = im[y0:y1, x0:x1]; m = (thr(c)).astype(np.uint8); m = cv2.morphologyEx(cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    k, lab, st_, _ = cv2.connectedComponentsWithStats(m); m = (lab == 1+np.argmax(st_[1:, 4])).astype(np.uint8); cn = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len); m = cv2.drawContours(m*0, [cn], -1, 1, -1)
    if side is None: return c, m
    h, w = m.shape; nx, ny = N; d = cv2.distanceTransform(cv2.copyMakeBorder(m, 1, 1, 1, 1, cv2.BORDER_CONSTANT), cv2.DIST_L2, 5)[1:-1, 1:-1]; lum = cv2.GaussianBlur(c.mean(-1), (0, 0), 1.6); lum = (lum-90)/110; H = np.minimum(d/9, 1)**.55*(.0026+.0016*np.clip(lum, -.4, 1)); id_, V, F, UV = {}, [], [], []
    sc = L/w; g = lambda i, j: (min(w-1, i*(w-1)/nx), min(h-1, j*(h-1)/ny))
    def vt(i, j):
        if (i, j) not in id_: a, b = g(i, j); x, z = (b-h/2)*sc, (a-w/2)*sc; id_[i, j] = len(V); V.append((x, side*(up(x)+float(H[int(b), int(a)])), zc+z))
        return id_[i, j]
    for j in range(ny):
        for i in range(nx):
            a, b = g(i+.5, j+.5)
            if m[int(b), int(a)]: q = [(i, j), (i+1, j), (i+1, j+1), (i, j+1)]; q = q if side > 0 else q[::-1]; F.append(tuple(vt(*e) for e in q)); UV.append([(g(*e)[1]/h, g(*e)[0]/w) for e in q])
    # 縁は面へ落とす
    ed = {}
    for f_ in F:
        for a, b in zip(f_, f_[1:]+f_[:1]): ed[a, b] = 1
    base = {}
    for a, b in [e for e in ed if (e[1], e[0]) not in ed]:
        for q in (a, b):
            if q not in base: p = V[q]; base[q] = len(V); V.append((p[0], side*(up(p[0])-.0012), p[2]))
        F.append((b, a, base[a], base[b])); k0 = lambda q: ((V[q][0]/sc+h/2)/h, ((V[q][2]-zc)/sc+w/2)/w); UV.append([k0(b), k0(a), k0(a), k0(b)])
    s.add(V, F, UV, cell)
def hatsuhi():      # 大獅子の刀。設計図 art/raw/hatsuhi_sword.jpg, hatsuhi_sword_parts.jpg
    s = Sword(.030, .74); s.tex('iron', 0, t_iron(256, 256, '3b3a3a', '4a3a30', .10)); s.tex('gold', 1, flat(256, 256, 'a5813c', .34, 1., .16, .2)); s.tex('cord', 7, t_rope(256, 256, 'd9d2c2'))
    y, x = yx(256, 256); n = noise(256, 256, 40, 6, 4); k = np.abs(np.sin(y/256*PI)); s.tex('ito', 2, (C('8f2a22')*(.62+.45*n[..., None])*(.55+.55*k[..., None]**.6), n*.8+.5*k, .62+.15*n, np.zeros((256, 256))))      # 赤い革
    g = np.zeros((256, 256), np.float32)
    for j in range(20):
        for i in range(34): cv2.ellipse(g, (int((4+i*8+(j % 2)*4)*16), (6+j*13)*16), (52, 86), 0, 0, 360, 1., -1, cv2.LINE_AA, 4)
    s.tex('same', 4, (mix(np.full((256, 256, 3), C('0c0c0d')), C('3a3a3b')[None, None], cv2.GaussianBlur(g, (0, 0), .8)), g*1.1, .5-.1*g, np.zeros((256, 256))))
    au = lambda c: (c[..., 2]-c[..., 0] > 22) & (c.mean(-1) > 42) & (c[..., 1]-c[..., 0] > 10); BX = (872, 200, 1002, 292); c, m = relief(s, 'hatsuhi_sword_parts', BX, au, None, 0, 0, None, None); c = c[..., ::-1]/255; c = np.where(m[..., None] > 0, c, c[m > 0].mean(0)); c = cv2.resize(cv2.inpaint((c*255).astype(np.uint8), 1-cv2.erode(m, np.ones((3, 3), np.uint8)), 4, cv2.INPAINT_TELEA), (256, 256), interpolation=cv2.INTER_CUBIC).astype(np.float32)/255
    s.tex('lion', 5, (np.clip(c*1.08, 0, 1), c.mean(-1)*1.2, .34-.1*c.mean(-1), np.full((256, 256), .95, np.float32)))
    # 鍔：絵の面を、そのまま写す
    im = cv2.imread(f'{ROOT}/art/raw/hatsuhi_sword_parts.jpg')[95:403, 72:362].astype(np.float32); t = cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA)[..., ::-1]/255; gd = np.clip(((t[..., 0]-t[..., 2])*255-22)/26, 0, 1); hole = cv2.GaussianBlur((t.max(-1) < 0).astype(np.float32), (0, 0), 1); rr = np.hypot((x-128)/128, (y-128)/128); base = t_iron(256, 256, '3a3836', '4a3426', .22); gd = gd*(rr < .97)
    for q in (1, -1): h_ = (np.hypot((x-128-q*66)/16, (y-138)/30) < 1).astype(np.float32); hole = np.maximum(hole, cv2.GaussianBlur(h_, (0, 0), 1.)); gd = np.maximum(gd*(1-hole), 0)
    tc = mix(base[0], C('b08c48')*(.7+.6*noise(256, 256, 20, 20)[..., None]), gd); tc = mix(tc, C('060606')[None, None], hole); s.tex('face', 3, (np.clip(tc, 0, 1), base[1]*.6+gd*.8-2.2*hole, base[2]*(1-gd)+.32*gd, base[3]*(1-hole)))
    # 刀身：黒みのある地鉄。刃文が、鍔元から切先まで、朝焼けの色に燃える
    Y, X = yx(256, 1024); v = Y/256; q = X/1024; a = q*2*PI*17+1.6*np.sin(q*11)+.9*np.sin(q*31); w = .23+.050*np.sin(a)*(.6+.4*np.sin(q*23))+.018*np.sin(a*2.3+1); w = w*(1-.35*st(.93, 1, q)); d = v-w; ha = 1/(1+np.exp(d*70)); n = noise(256, 1024, 9, 14, 4); gr = noise(256, 1024, 70, 10, 3); wd = .5+.5*np.sin(n*40)
    c = mix(C('4a4f56')*(.80+.22*wd[..., None]+.14*gr[..., None]), C('2b2e33')*(.9+.18*gr[..., None]), (st(.60, .63, v)*np.ones_like(q))); c = mix(c, C('c9ced2')*(.9+.14*gr[..., None]), ha*.86); c = c+(np.exp(-((v-.615)/.010)**2)*.22)[..., None]
    pulse = .72+.28*np.sin(q*9+2*n); em = mix(np.ones((256, 1024, 3), np.float32)*C('ffc25a'), C('ff4a22')[None, None], st(-.10, .06, d)); e = np.clip(np.exp(-((d+.02)/.085)**2)*.95+np.exp(-((d-.04)/.13)**2)*.42, 0, 1)*pulse; c = mix(c, em, np.clip(e, 0, .96)); s.tex('blade', 'blade', (np.clip(c, 0, 1), -.10*ha, .26+.10*ha, .92-.5*np.clip(e, 0, 1)))
    s.emb = e
    l = t_lac(256, 1024, '9c1f17', '6e130e', .02, .17); s.tex('saya', 'saya', l)
    s.blade(.0345, .0255, .0072, hi=.10, kiss=.062); s.habaki('gold', .0188, .0074, .034); s.seppa('gold')
    R_ = lambda a: .0462-.0030*math.sin(a)**2; n = 64; P = [(R_(2*PI*i/n)*math.cos(2*PI*i/n), R_(2*PI*i/n)*math.sin(2*PI*i/n)) for i in range(n)]; k = .955; s.plate([(a*k, b*k) for a, b in P], -.0070, -.0022, 'face')
    s.sweep([[(a*e_, b*e_, z) for a, b in P] for e_, z in ((.93, -.0068), (.945, -.0082), (.985, -.0084), (1, -.0070), (1, -.0022), (.985, -.0008), (.945, -.0010), (.93, -.0024))], 'iron', cap=False)
    s.sweep([s.oval(.0215, .0145, z) for z in (-.0085, -.0080, -.0012, -.0004)], 'gold')
    HL = .270; s.grip('same', HL, .0180, .0128); s.ito('ito', 12, .0082, lift=1.30, z0=-.036, z1=-HL+.030); s.sweep([s.oval(a, b, z) for a, b, z in ((.0192, .0140, -.0325), (.0202, .0150, -.0315), (.0202, .0150, -.0095), (.0192, .0140, -.0085))], 'iron')      # 縁
    for sg in (1, -1):      # 縁の唐草
        for x0, z0, r0, d_ in ((.008, -.0165, .0036, 1), (.001, -.0245, .0034, -1), (-.007, -.0165, .0036, 1), (.012, -.0255, .0026, -1), (-.0115, -.0255, .0026, -1)): u = np.linspace(0, 1, 16); f_ = lambda x: sg*(.0150*math.sqrt(max(0, 1-(x/.0202)**2))+.0002); s.tube([(xx, f_(xx), z0+r0*(1-.85*e_)*math.sin(d_*e_*8)) for e_, xx in ((e_, x0+r0*(1-.85*e_)*math.cos(d_*e_*8)) for e_ in u)], .00042, 'gold', 4)
        relief(s, 'hatsuhi_sword_parts', BX, au, 'lion', -.095, .042, sg, lambda x: s.hb(-.095)*math.sqrt(max(.1, 1-(x/s.ha(-.095))**2))+.0024)
        nail(s, 0, sg*(s.hb(-.058)+.0008), -.058, 0, sg, .0034, 'gold')
    # 柄頭：黒鉄。環に、白い髪を結ぶ
    s.sweep([s.oval(.0196*q, .0144*q, z) for q, z in ((.42, -HL-.0140), (.78, -HL-.0125), (.95, -HL-.0070), (1, -HL), (1, -HL+.026), (1.05, -HL+.0268), (1.05, -HL+.0305), (.98, -HL+.0312))], 'iron')
    kz = -HL+.004; s.tube([(.0055*math.cos(t), 0, 0) for t in (0, 1)], .0001, 'iron', 3)
    for sg in (1, -1): s.tube([(.004+.0068*math.cos(t), sg*.0152, kz+.0068*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0016, 'gold', 6)
    s.tex('hair', 6, t_hair())
    for sg in (1, -1): s.tube([(.004, 0, kz), (.004, sg*.0155, kz), (.010, sg*.0165, kz-.008), (.016, sg*.010, kz-.020), (.020, 0, kz-.030)], .0042, 'hair', 8)      # 環から出て、一つに結ぶ
    B_ = lambda t: np.array([.020+.030*t, 0, kz-.030-.044*t]); s.tube([tuple(B_(t)) for t in np.linspace(-.25, .55, 9)], lambda q: .0060+.0050*q, 'hair', 12)
    for e_ in (.0, .16): c0 = B_(e_); d_ = np.array([.56, 0, -.83]); u_ = np.array([.83, 0, .56]); s.tube([tuple(c0+u_*.0088*math.cos(t)+np.array([0, 1, 0])*.0088*math.sin(t)+d_*.0016*math.sin(t+e_*9)) for t in np.linspace(0, 2*PI, 21)], .0040, 'hair', 7)
    s.tail = B_(.5)
    # 鞘
    s.saya('saya', .0232, .0150, .0196, .0122, 36, None, .772); s.band(.0215, .0105, 'iron', 1.07); s.sweep([s.oval(.0232, .0150, z, cx=-.001) for z in (.0108, .0118)], 'iron'); E = s.E; ze = E-.060
    s.sweep([s.oval(s.sa(z)*k-.0, s.sb(z)*k, z, cx=-.001) for k, z in ((1.00, ze), (1.09, ze+.001), (1.10, ze+.006), (1.05, ze+.0075), (1.07, ze+.030), (1.08, E-.008), (1.0, E-.001), (.7, E+.0035), (.2, E+.0045))], 'iron')
    for sg in (1, -1):      # 猪の目の窓（赤い漆がのぞく）
        Q = [(.0115, -.013), (.0078, -.016), (.0030, -.0135), (0, -.0150), (-.0030, -.0135), (-.0078, -.016), (-.0115, -.013), (-.0100, -.007), (-.0045, -.003), (-.0055, .004), (-.0095, .010), (-.0060, .0150), (0, .0130), (.0060, .0150), (.0095, .010), (.0055, .004), (.0045, -.003), (.0100, -.007)]; zc = ze+.033; f_ = lambda x: sg*(s.sb(zc)*1.075*math.sqrt(max(.05, 1-(x/(s.sa(zc)*1.075))**2)))
        V = [(a*.9, f_(a*.9)+sg*.0005, zc+b) for a, b in Q]+[(0, f_(0)+sg*.0005, zc)]; m_ = len(Q); s.add(V, [(i, (i+1) % m_, m_) if sg < 0 else ((i+1) % m_, i, m_) for i in range(m_)], [[(.5, .5), (.52, .5), (.5, .52)]]*m_, 'saya', True, False)
    # 白い組み紐：二つの帯で巻き、結び目と、蝶の輪
    for z0, tl in ((.098, -.10), (.107, -.10), (.134, .10), (.143, .10)): s.tube([((s.sa(z0)+.0018)*math.cos(t)-.001, (s.sb(z0)+.0018)*math.sin(t), z0-tl*.09*math.cos(t)) for t in np.linspace(0, 2*PI, 33)], .0043, 'cord', 7, .55)
    for sg in (1, -1):
        yy = lambda x, z, h=.0035: sg*(s.sb(z)*math.sqrt(max(.03, 1-(x/s.sa(z))**2))+h)
        for u, w_ in (((-.013, .100), (.006, .141)), ((-.013, .141), (.006, .100)), ((-.017, .108), (-.004, .133)), ((-.017, .133), (-.004, .108))): s.tube([(u[0]+(w_[0]-u[0])*t, yy(u[0]+(w_[0]-u[0])*t, u[1]+(w_[1]-u[1])*t, .0040), u[1]+(w_[1]-u[1])*t) for t in np.linspace(0, 1, 9)], .0042, 'cord', 7, .6)
        s.tube([(.004+.0085*math.cos(t), yy(.004+.0085*math.cos(t), .1205, .0035), .1205+.0055*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0028, 'saya', 7)      # 栗形
    xb = -s.sa(.12)-.0045
    for k in range(3): s.tube([(xb+.001+.0048*math.cos(t), .0085*math.sin(t), .112+.0085*k) for t in np.linspace(0, 2*PI, 17)], .0036, 'cord', 7)
    for sg in (1, -1):
        P = np.array([(xb, .001, .1205+sg*.004), (xb-.013, .002, .1205+sg*.018), (xb-.026, .004, .1205+sg*.040), (xb-.024, .005, .1205+sg*.066), (xb-.003, .004, .1205+sg*.056), (xb+.001, .001, .1205+sg*.012)], float); u = np.linspace(0, 1, 26); Bz = np.array([[math.comb(5, i)*(1-t)**(5-i)*t**i for i in range(6)] for t in u]) @ P; s.tube([tuple(p) for p in Bz], .0040, 'cord', 7, .55)
    s.tube([(xb+.001, .001, .134), (xb-.002, .006, .150), (xb+.004, .010, .172), (xb+.008, .0125, .192)], lambda q: .0040+.0016*max(0, q-.85)/.15, 'cord', 7, .6)
    return s
def t_hair():      # 白い髪。横=根元から先（先は朱に染まる）
    y, x = yx(256, 256); n = noise(256, 256, 90, 3, 3); m = noise(256, 256, 26, 2, 3); c = mix(C('a89c8c')[None, None]*np.ones((256, 256, 1), np.float32), C('f4efe6')[None, None], st(.15, .70, .6*n+.4*m)); return mix(c, C('d9604e')*(.7+.5*n[..., None]), st(.70, .98, x/256+.10*(m-.5))), n, np.full((256, 256), .62), np.zeros((256, 256))
def mane(s, tip=1., N=190, sd=5):      # 絵だけに使う、長い髪（ゲームでは client/Kami が動かす）
    r = np.random.default_rng(sd); o = s.tail; G = np.array([o, o+(.075, 0, -.040), (.24, 0, -.375), (.335, 0, -.20), (.300, 0, .02), (.345, 0, .20), (.300, 0, .40)]); s.to = 'Hair'; s.parts['Hair'] = []; Bz = lambda P, u: np.array([[math.comb(len(P)-1, i)*(1-t)**(len(P)-1-i)*t**i for i in range(len(P))] for t in u]) @ P
    for i in range(N):
        a = r.uniform(0, 2*PI); k = r.random()**.5; L_ = r.uniform(.55, 1.) if i % 5 else r.uniform(.3, .6); u = np.linspace(0, L_, 26); P = Bz(G, u); sp = .010+.060*np.sin(PI*np.clip(u/1.02, 0, 1))**.8+.012*u; T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; nn = np.stack([T[:, 2], T[:, 1]*0, -T[:, 0]], 1); ph = r.uniform(0, 6); off = k*math.cos(a)*sp+.012*u*np.sin(u*9+ph)+(.05*(u/L_)**3*r.normal(0, .8))
        P = P+nn*off[:, None]+np.array([0, 1, 0])*(k*math.sin(a)*sp*.55)[:, None]; w = r.uniform(.0022, .0052) if i % 4 else .0011; s.to = 'Hair'; s.tube([tuple(p) for p in P], lambda q: w*(.55+.45*math.sin(PI*min(1, q*1.5+.1)))*(1-q**3)+.0002, 'hair', 5, .8, bend=False)
