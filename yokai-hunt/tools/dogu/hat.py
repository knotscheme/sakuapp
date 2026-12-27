def unroll(f, top, bot, x0, x1, cyl):      # 設計図の刃や鞘を、まっすぐに伸ばす（縦：0=刃の側 → 1=背の側）
    i = cv2.imread(f'{ROOT}/art/raw/{f}.jpg'); X = np.linspace(x0, x1, 1024*2); p = np.linspace(0, 1, 512); p = (1-np.cos(PI*p))/2 if cyl else p
    t, b = (np.interp(X, *zip(*q)) for q in (top, bot)); my = b[None]+(t-b)[None]*p[:, None]; return cv2.remap(i, np.tile(X, (512, 1)).astype(np.float32), my.astype(np.float32), cv2.INTER_CUBIC).astype(np.float32)
def half(m): return cv2.resize(m.astype(np.float32), (1024, 256), interpolation=cv2.INTER_AREA)
def hataori():      # 絡新婦の刀。設計図 art/raw/hataori_sword.jpg, hataori_sword_parts.jpg
    s = Sword(.030, .75); s.tex('iron', 0, t_iron(256, 256, '4a3e3a', '6b3524', .22)); s.tex('leg', 1, t_iron(256, 256, '4c403c', '5e3226', .12)); s.tex('ito', 2, t_silk(256, 256, '343a5c', 9)); s.tex('silk', 3, t_rope(256, 256, 'dcd8cc')); s.tex('red', 5, t_rope(256, 256, 'a5322a')); s.tex('thread', 6, flat(256, 256, 'c6cacb', .55, 0, .10, .2))
    y, x = yx(256, 256); r = np.hypot(x-128, y-128)/128; s.tex('eye', 7, (mix(np.full((256, 256, 3), C('5a0a08')), C('ff4a2c')[None, None], st(.75, .05, r)), 0*r, np.full((256, 256), .12), np.zeros((256, 256))))
    g = np.zeros((256, 256), np.float32)
    for j in range(20):
        for i in range(34): cv2.ellipse(g, (int((4+i*8+(j % 2)*4)*16), (6+j*13)*16), (52, 86), 0, 0, 360, 1., -1, cv2.LINE_AA, 4)
    s.tex('same', 4, (mix(np.full((256, 256, 3), C('8c8a86')), C('dedbd2')[None, None], cv2.GaussianBlur(g, (0, 0), .8)), g*1.1, .55-.1*g, np.zeros((256, 256))))
    # 刀身：絵の赤い巣と刃文を、そのまま写す
    B = unroll('hataori_sword', ((476.7, 213.5), (551, 219.4), (676, 221.7), (807, 221.7), (888, 218), (936.7, 215.3), (1064, 201.7), (1250.5, 173.3), (1283.9, 164.4)), ((476.7, 266.1), (560, 268), (660, 268.9), (760, 267.2), (870, 262.2), (970, 255), (1070, 244.7), (1170, 227.2), (1214.4, 217.8), (1258.9, 193.3), (1283.9, 164.4)), 478, 1283, False)
    rd = B[..., 2]-(B[..., 1]+B[..., 0])/2; rd[:, :6] = rd[:, 12:18]; web = half(np.clip((cv2.GaussianBlur(rd, (0, 0), 1.0)-34)/26, 0, 1)); glow = cv2.GaussianBlur(web, (0, 0), 5); V_ = (np.arange(256)/256)[:, None]
    l = B.mean(-1); l[rd > 20] = 60; l = cv2.medianBlur(np.clip(l, 0, 255).astype(np.uint8), 21).astype(np.float32); ha = half(np.clip((cv2.GaussianBlur(l, (0, 0), 2)-112)/16, 0, 1))*st(.50, .40, V_); ha = np.maximum(ha, st(.17, .13, V_)); n = noise(256, 1024, 6, 10, 3); gr = noise(256, 1024, 60, 14, 3)
    c = mix(C('2a2c30')*(.8+.35*n[..., None]+.12*gr[..., None]), C('565a62')*(.85+.2*gr[..., None]), (st(.60, .63, V_)*np.ones((1, 1024))).astype(np.float32)); c = mix(c, C('d6dadd')*(.92+.12*gr[..., None]), ha*.95); c = mix(c, C('8a1408')[None, None], np.clip(glow*.9, 0, .7)); c = mix(c, C('ff5a34')[None, None], web); s.tex('blade', 'blade', (c, .35*web-.10*ha, .30+.05*gr-.05*ha, 1-.85*np.clip(web+glow*.6, 0, 1)))
    # 鞘：黒漆に、巣へ掛かった金と銀の鶴
    A_ = unroll('hataori_sword', ((444, 505.6), (596.7, 509), (680, 511), (857.8, 507.8), (954.6, 501.6), (1059, 491.5), (1152, 479.8), (1215, 471)), ((444, 563.9), (596.7, 571), (680, 569.4), (850, 565.6), (954.6, 556.9), (1059, 546.7), (1152, 536.5), (1215, 527)), 446, 1213, True)
    hsv = cv2.cvtColor(np.clip(A_, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); L_ = A_.mean(-1); th = L_-cv2.medianBlur(np.clip(L_, 0, 255).astype(np.uint8), 41).astype(np.float32); gm = np.clip((A_[..., 2]-A_[..., 0]-34)/22, 0, 1); wm = np.clip((th-17)/16, 0, 1)*(1-gm)
    X = (np.arange(2048)/2048*(1213-446)+446)[None]; keep = 1-((X > 500) & (X < 607))-(X > 1160)*.0; edge = st(0, .05, np.linspace(0, 1, 512))[:, None]*st(1, .95, np.linspace(0, 1, 512))[:, None]; gm, wm = gm*keep*edge, wm*keep*edge
    sh = half(np.clip(L_/170, .35, 1.25)); gm, wm = half(gm), half(wm); base = t_lac(256, 1024, '15161a', '2a2024', .06, .12); t = on(base, gm, 'd0a350', .85, .30, .35); t = (t[0]*(1-gm[..., None])+t[0]*gm[..., None]*sh[..., None]*1.15,)+t[1:]; s.tex('saya', 'saya', on(t, wm, 'cfd4d6', .2, .4, .45)); cv2.imwrite(f'{os.environ["WORK"]}/hat_tex.png', (np.vstack([s.atlas['blade'][0], s.atlas['saya'][0]])[..., ::-1]*255).clip(0, 255))
    s.blade(.0400, .0330, .0074, hi=0, kiss=.105); s.habaki('iron', .0218, .0088, .036); s.seppa('iron')
    for i, z in enumerate((.070, .185, .305, .428, .548)):      # 背から生えた、節のある脚の棘
        k = 1-.05*i; w = .040-.007*z/.75; X0 = s.curve(z)-w/2+.004; f = lambda x, d: (X0-x*k, 0, z+d*k)
        s.tube([f(-.002, -.012), f(.004, -.004), f(.014, .008), f(.022, .019), f(.0265, .0265)], lambda q: .0066*k*(1.25-1.35*q+.75*q*q)+.0004, 'leg', 9, .62, bend=False); ball(s, f(.0268, .0270), .0050*k, 'leg', 9, (1, .8, 1))
        s.tube([f(.0268, .0270), f(.0320, .040), f(.0365, .056), f(.0385, .076)], lambda q: .0046*k*(1-q)**.75+.0003, 'leg', 8, .70, bend=False)
    # 鍔：蜘蛛。八本の脚が外へ開き、刃の側へ折れる。間に巣が張る
    s.sweep([[(a*math.cos(t), b*math.sin(t), z) for t in (2*PI*i/40 for i in range(40))] for a, b, z in ((.0220, .0165, -.0130), (.0262, .0200, -.0110), (.0275, .0212, -.0060), (.0262, .0200, .0005), (.0225, .0165, .0030))], 'iron')
    legs = []
    for i, a in enumerate((-66, -38, 38, 66, 114, 142, 218, 246)):
        a = math.radians(a); far = 1.0 if abs(math.cos(a)) > .7 else .80; c_, n_ = math.cos(a), math.sin(a); sw = .16*(1 if math.sin(2*a) > 0 else -1)*0
        p = lambda r_, z, d=0.: (r_*math.cos(a+d), r_*math.sin(a+d), z); q0, q1, q2, q3 = p(.022, -.005), p(.050*far, -.013), p(.083*far, .006), p(.100*far, .052); d = np.array
        for u, v, r0, r1 in ((q0, q1, .0052, .0040), (q1, q2, .0046, .0036)): s.tube([tuple(d(u)+(d(v)-d(u))*h) for h in np.linspace(0, 1, 6)], lambda q, r0=r0, r1=r1: (r0+(r1-r0)*q)*(1+.28*(abs(2*q-1)**4)), 'leg', 8, bend=False)
        for v, r_ in ((q1, .0062), (q2, .0054)): ball(s, v, r_, 'leg', 10)
        m1 = d(q2)+(d(q3)-d(q2))*.5+d(p(.010, .0))*1.; s.tube([tuple((1-h)**2*d(q2)+2*h*(1-h)*m1+h*h*d(q3)) for h in np.linspace(0, 1, 9)], lambda q: .0042*(1-q)**.7+.0003, 'leg', 8, bend=False); legs.append((q0, q1, q2, m1))
    for i, j in ((0, 1), (1, 2), (2, 3), (4, 5), (5, 6), (6, 7)):      # 脚のあいだの巣
        P, Q = legs[i], legs[j]; along = lambda L_, h: d(L_[0])+(d(L_[1])-d(L_[0]))*min(1, h*2) if h < .5 else d(L_[1])+(d(L_[2])-d(L_[1]))*(h*2-1); wide = (i, j) in ((1, 2), (5, 6))
        for h in (.30, .48, .66, .84): u, v = along(P, h), along(Q, h); m = (u+v)/2; m = m*(1-.16*h*(1.5 if wide else 1)); m[2] = (u[2]+v[2])/2; s.tube([tuple((1-e)**2*u+2*e*(1-e)*m+e*e*v) for e in np.linspace(0, 1, 7)], .00062, 'thread', 4, bend=False)
        for e in ((.33, .67) if wide else (.5,)): s.tube([tuple((1-e)*along(P, h)*(1-.10*h)+e*along(Q, h)*(1-.10*h)) for h in np.linspace(.05, .92, 6)], .00055, 'thread', 4, bend=False)
    for a, r_, z in ((0, .0082, -.005), (180, .0082, -.005), (30, .0045, .001), (-30, .0045, .001), (150, .0045, .001), (210, .0045, .001), (90, .0068, -.005), (270, .0068, -.005)):
        a = math.radians(a); ball(s, (.0262*math.cos(a), .0200*math.sin(a), z), r_*.80, 'eye', 12, (.75, .75, 1))
    # 柄：紺の菱巻き。柄頭は、白い絹の繭
    HL = .235; s.grip('same', HL, .0170, .0124); s.ito('ito', 14, .0062, lift=1.25, z0=-.030, z1=-HL+.004); s.sweep([s.oval(.0200, .0150, z) for z in (-.036, -.034, -.014, -.012)], 'iron')
    for q in (1, -1): s.tube([(.006*math.cos(t)*0+.0145*math.sin(t*.5-.8), q*.0155, -.025+.0045*math.sin(t)) for t in np.linspace(0, 6.28, 25)], .0010, 'thread', 5)
    co = lambda q: math.sin(PI*min(1, .16+.84*q))**.55; zc = lambda q: -HL+.016-.078*q; bend_ = lambda q: -.010*q*q
    s.sweep([[(.0275*co(q)*math.cos(t)+bend_(q), .0235*co(q)*math.sin(t), zc(q)) for t in (2*PI*i/24 for i in range(24))] for q in np.linspace(0, .995, 15)], 'silk')
    for k in range(9):      # 斜めに幾重にも巻いた絹糸
        tl, ph = R.uniform(-.55, .55), R.uniform(0, 6.28); q0 = .12+.74*k/8; P = []
        for t in np.linspace(0, 2*PI, 33): q = min(.97, max(.02, q0+tl*.45*math.cos(t-ph))); P.append(((.0275*co(q)+.0004)*math.cos(t)+bend_(q), (.0235*co(q)+.0004)*math.sin(t), zc(q)))
        s.tube(P, .0021, 'silk', 6, .8)
    kz = -HL-.022; s.tube([(.024, .003, kz), (.031, .001, kz-.001), (.034, -.001, kz+.004)], .0034, 'red', 7)      # 赤い組み紐と、二つの房
    for q, L_, sw in ((1, .118, .030), (-1, .088, .046)):
        P = [(.033, .002*q, kz+.002), (.043, .004*q, kz+.012), (.056, .005*q, kz+.028*sw/.03), (.064+L_*.30, .006*q, kz+.030+L_*.30), (.066+L_*.62, .005*q, kz+.026+L_*.42)]; u = np.linspace(0, 1, 18); Bz = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in u]) @ np.array(P); s.tube(Bz, .0023, 'red', 7, bend=False); e, dr = Bz[-1], Bz[-1]-Bz[-3]; dr /= np.linalg.norm(dr); ball(s, tuple(e), .0046, 'red', 9); s.fur(lambda q_, e=e, dr=dr: (e+dr*.003, dr), 'red', 34, .034, .0028, .16, .0009)
    # 鞘
    pr = lambda t, q: 1.; s.saya('saya', .0262, .0165, .0232, .0140, 36, pr, .735); s.band(.013, .0085, 'iron', 1.10); E = s.E; s.band(.0225, .0016, 'iron', 1.06)
    for z0 in (.083, .131):      # 白い糸の束
        for sg in (1, -1): s.tube([((s.sa(z0)+.0016)*math.cos(t)-.001, (s.sb(z0)+.0016)*math.sin(t), z0+sg*.010*math.cos(t)) for t in np.linspace(0, 2*PI, 33)], .0026, 'silk', 6)
        for k in range(7): z = z0-.0135+.0045*k; s.tube([((s.sa(z)+.0008)*math.cos(t)-.001, (s.sb(z)+.0008)*math.sin(t), z+.0012*math.sin(t+k)) for t in np.linspace(0, 2*PI, 29)], .0027, 'silk', 6)
    bx = -s.sa(.107)-.005; s.tube([(s.curve(z)*0+bx-.002*math.cos((z-.107)*60), 0, z) for z in np.linspace(.076, .139, 12)], .0062, 'silk', 9)      # 背の、結びの芯
    for k in range(9): z = .079+.007*k; s.tube([(bx-.002*math.cos((z-.107)*60)+.0066*math.cos(t), .0066*math.sin(t), z) for t in np.linspace(0, 2*PI, 13)], .0021, 'silk', 5)
    for sg in (1, -1):      # 赤い蝶結び
        zc_ = .107+sg*.034; P = [(bx, .002, zc_), (bx-.016, .004, zc_+sg*.016), (bx-.022, .005, zc_+sg*.040), (bx-.008, .006, zc_+sg*.046), (bx-.001, .004, zc_+sg*.026), (bx+.001, .002, zc_)]; u = np.linspace(0, 1, 20); Bz = np.array([[math.comb(5, i)*(1-a)**(5-i)*a**i for i in range(6)] for a in u]) @ np.array(P); Bz[:, 0] = bx+(Bz[:, 0]-bx)*1.35; Bz[:, 2] = zc_+(Bz[:, 2]-zc_)*1.35; ribbon(s, Bz, .0095, 'red', (.25, 1, 0))
    u = np.linspace(0, 1, 8); ribbon(s, np.c_[bx+.004-.004*np.sin(u*6), .004+.003*u, .143+.050*u], .0085, 'red', (.2, 1, 0))
    for q in (1, -1):
        for sg in (1, -1): s.tube([(bx+.002, q*.007, .107-sg*.018), (-.012, q*(s.sb(.1)+.0035), .107-sg*.006), (.004, q*(s.sb(.1)+.0040), .107+sg*.010)], .0034, 'red', 7, .7)
    s.tube([(.003+.0085*math.cos(t), s.sb(.107)+.004, .107+.013*math.sin(t)) for t in np.linspace(0, 2*PI, 25)], .0030, 'iron', 7)      # 栗形
    # 先の金具と、曲がった鉤爪
    ze = E-.082; n = 48; nt = lambda t: .030*math.exp(-((abs(math.cos(t))-1)/.16)**2)-.008; hole_ = lambda t: .024*math.exp(-(math.cos(t)/.30)**4)
    s.sweep([[(s.sa(ze)*k*math.cos(t)-.001, s.sb(ze)*k*math.sin(t), ze-nt(t)*w+hole_(t)*w+dz) for t in (2*PI*i/n for i in range(n))] for k, dz, w in ((1.00, 0, 1), (1.11, .001, 1), (1.14, .022, .6), (1.12, .048, .2), (1.02, .068, 0), (.70, .082, 0))], 'iron')
    for q in (1, -1): s.tube([(-.001+(.0085+.002*math.cos(2*t))*math.cos(t), q*(s.sb(ze)*1.02), ze+.026+.015*math.sin(t)) for t in np.linspace(0, 2*PI, 29)], .0024, 'iron', 7)
    for x_, l in ((1.0, .030), (-1.05, .020)): s.tube([(x_*s.sa(E)*.95, 0, E-.030), (x_*s.sa(E)*1.12, 0, E-.012), (x_*s.sa(E)*1.05, 0, E-.012+l)], lambda q: .0062*(1-q)**.8+.0004, 'iron', 8, 1.3)
    X_ = s.curve(E); s.tube([(X_, 0, E-.022), (X_-.001, 0, E+.004), (X_-.006, 0, E+.030), (X_-.018, 0, E+.058), (X_-.036, 0, E+.082), (X_-.058, 0, E+.102)], lambda q: .0158*(1-q**1.25)**.85*(1-.12*q)+.0004, 'leg', 12, .70, bend=False)
    return s
