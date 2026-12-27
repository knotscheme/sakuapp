p='tools/swords.py'; t=open(p).read()
if '#MUEN<' in t: a,b=t.index('#MUEN<'),t.index('#MUEN>'); t=t[:a]+t[b+len('#MUEN>\n'):]
new=r'''#MUEN<
def hone(s, P, r, cell='bone', n=6, m=6, ends=(1., 1.), sq=1.):      # 一節の骨：両端が太り、真ん中がくびれる
    a, b = (np.array(p, float) for p in P); s.tube([a+(b-a)*q for q in np.linspace(-.04, 1.04, m)], lambda q: r*(.60+.44*abs(2*q-1)**2.4-(.42 if q < .01 or q > .99 else 0))*(ends[0]+(ends[1]-ends[0])*q), cell, n, sq, bend=False)
def yubi(s, J, r):      # 指の骨。J: 関節の点。最後は尖る
    J = [np.array(j, float) for j in J]; m = len(J)-1
    for i in range(m-1): hone(s, (J[i], J[i+1]), r*(1-.13*i)); ball(s, tuple(J[i+1]), r*.86*(1-.13*i), 'bone', 6)
    a, b = J[-2], J[-1]; d = a-J[-3]; d /= np.linalg.norm(d); c = a+d*np.linalg.norm(b-a)*.45; s.tube([(1-q)**2*a+2*q*(1-q)*c+q*q*b for q in np.linspace(0, 1, 7)], lambda q: r*(1-.13*(m-1))*(.80*(1-q)**.75+.05), 'bone', 6, bend=False)
def sebone(s, z, h, ln, p, lean, xc, k=1.):      # 背骨の一つ。胴と、後ろへ立つ棘突起。xc: 胴の中心
    s.sweep([s.oval(h*.5*g, h*.40*g, z+ln*q, 11, cx=xc) for q, g in ((-.50, .74), (-.44, 1.03), (-.32, 1.02), (0, .72), (.32, 1.0), (.44, 1.01), (.50, .72))], 'bone')
    rr = []
    for q in np.linspace(0, 1, 5): x = xc-h*.30-(h*.18+p)*q; w = ln*(.30-.17*math.sin(q*2.2)+.10*q*q); th = h*(.24-.14*q+.06*(q > .85)); rr.append([(x-(.10*w*math.cos(a) if q > .9 else 0), th*math.sin(a), z+lean*q*q+w*math.cos(a)) for a in (2*PI*i/8 for i in range(8))])
    s.sweep(rr, 'bone')
    for sg in (1, -1) if h > .022 else (): ball(s, (xc-h*.16+s.curve(z), sg*h*.40, z+ln*.08), h*.20, 'bone', 6, (1, 1.1, 1.3))
def nawa(s, a, b, cell, r, z0, z1, n, ph=0., sg=1, cx=0.):      # 楕円の胴へ斜めに掛かる縄
    s.tube([(cx+a*math.cos(t), sg*b*math.sin(t), z0+(z1-z0)*(t-ph)/(2*PI*n)) for t in np.linspace(ph, ph+2*PI*n, int(22*n)+2)], r, cell, 6)
def kamishide(s, x, y, z, sg, n=4, w=.020, h=.0185, o=.0115):      # 紙垂：稲妻の形に、段ごとに横へずれて垂れる
    for i in range(n): a, c = x+h*.80*i, z+(o if i % 2 else 0)+.0025*i; s.sweep([[(a, y+e, c-w/2), (a+.3*h*.4, y+e, c+w/2), (a+h, y+e+sg*.0015, c+w/2), (a+h-.3*h*.4, y+e+sg*.0015, c-w/2)] for e in (i*.0007*sg, i*.0007*sg+.0007)], 'kami', smooth=False)
def muen():      # 無縁。がしゃどくろの大太刀。設計図 art/raw/muen_sword.jpg, muen_sword_parts.jpg
    Z = lambda x: .032+(x-497)*.00096 if x > 497 else .032*(x-430)/67; L = Z(1292); s = Sword(.0345, L); n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    bn = t_bone(256, 256, 'd6bb86', '5a4426'); s.tex('bone', 0, (bn[0]*(.86+.22*f[..., None]), bn[1]+.4*f, bn[2]+.12, bn[3])); s.tex('iron', 1, t_iron(256, 256, '3f3a36', '7a4428', .34)); s.tex('same', 2, t_bone(256, 256, 'b7a176', '4a3a26')); s.tex('nuno', 3, (lambda t: (t[0], t[1], .92+0*n, t[3]))(t_ito('6e6252', .62))); s.tex('asa', 4, t_rope(256, 256, 'a08458'))
    y, x = yx(256, 256); w = noise(256, 256, 6, 6, 5); q = np.clip(1.25-np.abs(w-.52)*4.2, 0, 1); s.tex('ember', 5, (mix(C('0f8f96')[None, None]*np.ones((256, 256, 1)), C('d9fff4')[None, None], q), q, np.full((256, 256), .5), np.zeros((256, 256)))); s.tex('kami', 6, flat(256, 256, 'd9d0bb', .9, 0., .10, .3))
    B = unroll('muen_sword', ((598, 243), (650, 246), (700, 249), (800, 247), (900, 239), (1000, 226), (1100, 206), (1150, 190), (1200, 166), (1250, 144), (1292, 128)), ((598, 304), (700, 306), (800, 305), (900, 300), (1000, 290), (1100, 270), (1200, 236), (1250, 198), (1275, 166), (1292, 130)), 598, 1291, False)[..., ::-1]/255
    k0 = int(1024*Z(598)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([c[:, 40:40+k0][:, ::-1], c], 1); c[:7] = c[7:8]; c[-7:] = c[-8:-7]
    glow = np.clip((c[..., 2]-c[..., 0]-.16)*3.2, 0, 1); hz = cv2.GaussianBlur(glow, (0, 0), 5); l = c.mean(-1); gr = noise(256, 1024, 60, 14, 3); c = np.clip(c*1.10*(.90+.20*gr[..., None]), 0, 1); c = mix(c, C('5ff2e6')[None, None], np.clip(glow*.7, 0, 1)); c = np.clip(c+C('127a80')*hz[..., None]*.55, 0, 1); ru = np.clip((c[..., 0]-c[..., 2]-.05)*6, 0, 1)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*1.0-glow*.5+.2*ru*gr, .26+.16*(1-l)+.34*ru, (.80-.55*ru)*(1-glow)))
    ch = lambda z: float(np.interp(z, [Z(v) for v in (545, 595, 700, 900, 1100, 1200, 1292)], (.066, .064, .056, .054, .054, .052, .050)))      # 鋼の幅
    s.blade(.062, .054, .0096, hi=.10, kiss=.150, N=50); s.habaki('iron', .0290, .0100, .040)
    # 背骨：先へ行くほど小さく
    CX = (546, 597, 646, 693, 740, 786, 832, 876, 919, 960, 1000, 1038, 1074, 1108, 1141, 1171)
    def ridge(lift=0., k=1.): [sebone(s, Z(a), .0385*(1-q)**.62*k+.0075, .0415*(1-.50*q), .031*(1-.62*q), .006, -.0345-.006*(1-q)-lift, k) for a, q in ((a, i/(len(CX)-1)*.93) for i, a in enumerate(CX))]
    ridge()
    # 鍔：手の骨が、鉄の輪を握り込む。掌の奥に鬼火
    s.sweep([s.oval(.0600*a, .0450*a, z, 30) for a, z in ((.76, .0275), (.80, .0265), (.985, .0275), (1, .0295), (1, .0365), (.985, .0385), (.80, .0395), (.76, .0385), (.76, .0275))], 'iron', cap=False); s.sweep([s.oval(a, b, z) for a, b, z in ((.0300, .0170, .0255), (.0320, .0190, .0265), (.0320, .0190, .0395), (.0300, .0170, .0405))], 'iron'); [bar(s, (.030*c_, .017*d, .033), (.049*c_, .0375*d, .033), .0060, .0070, 'iron') for c_, d in ((.7, .8), (-.7, .8), (.7, -.8), (-.7, -.8))]
    for sg in (1, -1): [nail(s, .050*math.cos(t), .0372*math.sin(t), .0385, 0, sg, .0001, 'iron') for t in ()]
    ball(s, (0, 0, .013), .031, 'ember', 14, (1.05, .85, .50))
    g_ = np.random.default_rng(8)
    for i in range(16): t = 2*PI*i/8+(.4 if i > 7 else 0); r_ = 1. if i < 8 else .80; ball(s, (.0300*r_*math.cos(t), .0235*r_*math.sin(t), -.006 if i < 8 else -.021), .0098*g_.uniform(.88, 1.12), 'bone', 7, (1, 1, 1.15))
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0190, .0150, -.040), (.0235, .0185, -.032), (.0270, .0215, -.018), (.0240, .019, -.003))], 'bone')
    yubi(s, ((-.030, 0, -.008), (-.060, 0, .009), (-.078, 0, .034), (-.076, 0, .060), (-.066, 0, .088)), .0092)
    yubi(s, ((.030, 0, -.008), (.060, 0, .009), (.074, 0, .034), (.066, 0, .058), (.050, 0, .078)), .0092)
    for sg in (1, -1):
        yubi(s, ((-.018, sg*.020, -.008), (-.028, sg*.043, .012), (-.030, sg*.056, .036), (-.027, sg*.040, .072), (-.020, sg*.020, .112)), .0088)
        yubi(s, ((.004, sg*.024, -.008), (.006, sg*.046, .010), (.007, sg*.059, .036), (.009, sg*.043, .076), (.012, sg*.019, .120)), .0092)
        yubi(s, ((.022, sg*.018, -.008), (.036, sg*.036, .012), (.041, sg*.047, .036), (.040, sg*.034, .066), (.036, sg*.016, .098)), .0086)
    # 柄：古い布と縄
    HL = .272; s.grip('same', HL, .0196, .0146); s.ito('nuno', 7, .0115, lift=1.4, z0=-.044, z1=-HL+.012)
    for ph, sg in ((0., 1), (.6, -1)): s.tube([((s.ha(z)+.0042)*math.cos(a), sg*(s.hb(z)+.0042)*math.sin(a), z) for a, z in ((ph+2*PI*2.5*q, -.050-(HL-.070)*q) for q in np.linspace(0, 1, 32))], .0024, 'asa', 6)
    for z, ln, w_ in ((-.232, .052, .011), (-.120, .036, .008)): ribbon(s, [(.018, .010, z), (.030, .012, z-.002), (.030+ln*.55, .009, z-.004), (.030+ln, .006, z+.002)], w_, 'nuno', (0, 1, .1))
    s.tube([(.019*math.cos(0)+.022*math.sin(PI*q), .012, -.120-.050*q) for q in np.linspace(0, 1, 12)], .0022, 'asa', 6)
    # 柄頭：骨の指が、鬼火の玉を掴む
    zb = -HL-.044
    for i in range(7): t = 2*PI*i/7; ball(s, (.0165*math.cos(t), .0140*math.sin(t), -HL-.004), .0085, 'bone', 7)
    ball(s, (0, 0, -HL-.010), .0170, 'bone', 9, (1, .9, .6)); ball(s, (0, 0, zb-.004), .0175, 'ember', 14)
    for i in range(5):
        t = PI+2*PI*i/5; c_, s_ = math.cos(t), math.sin(t)*.92; yubi(s, [(a*c_, a*s_, z) for a, z in ((.0150, -HL-.008), (.0320, -HL-.026), (.0345, -HL-.050), (.0215, -HL-.084))], .0070)
    # 鞘：あばら骨の籠。中で刃が光る
    s.to = 'Sheath'; E = L-.040; top = lambda z: -.034; bot = lambda z: float(np.interp(z, (.05, .30, .60, E), (.066, .066, .058, .046))); bul = lambda z: float(np.interp(z, (.05, .30, .60, E), (.0300, .0300, .0260, .0210)))
    N = 26; s.sweep([s.oval((bot(z)-top(z))*.44, bul(z)*.52, z, 20, cx=(bot(z)+top(z))/2-.002) for z in np.linspace(.050, E-.004, N)], 'blade', v=(.05, .80))
    ridge(.004, 1.); rib = lambda t, z: ((bot(z)+top(z))/2-(bot(z)-top(z))/2*math.cos(t), bul(z)*1.04*math.sin(t)**.8, z)
    for i, a in enumerate((560, 606, 672, 718, 765, 812, 858, 905, 942, 985, 1028, 1068, 1104)):
        for sg in (1, -1): s.tube([(v[0], sg*v[1], v[2]+.007*math.sin(t)) for t, v in ((t, rib(t, Z(a))) for t in np.linspace(.05, PI-.05, 9))], lambda q: (.0056 if a < 1000 else .0046)*(1.+.42*abs(2*q-1)**3), 'bone', 6)
    for i, a in enumerate((560, 612, 664, 716, 768, 820, 872, 920, 966, 1010, 1052, 1092)): z = Z(a); d = .024*(1-.02*i); hone(s, ((bot(z)+s.curve(z-d), 0, z-d), (bot(z)+s.curve(z+d), 0, z+d)), .0128-.0004*i, n=8)
    # 縄の十字と、鎖の十字
    h_ = lambda z: (bot(z)-top(z))/2+.0085; b_ = lambda z: bul(z)*1.04+.0075; m_ = lambda z: (bot(z)+top(z))/2
    def cross(za, zb_, r_, fn):      # 前後の面で、それぞれ斜めに渡して十字にする
        for fl in (1, -1): fn([(m_(z)-h_(z)*math.cos(t), b_(z)*math.sin(t), z) for t, z in ((2*PI*q, (za+zb_)/2+fl*(zb_-za)/2*math.cos(2*PI*q)) for q in np.linspace(0, 1, 41))])
    cross(Z(578), Z(660), .003, lambda P: s.tube(P, .0036, 'asa', 7)); cross(Z(978), Z(1050), .003, lambda P: s.tube(P, .0033, 'asa', 7))
    def kusari(P, st_=.0150):      # 鎖：輪を一つおきに起こして繋ぐ
        P = np.array(P, float); P[:, 0] += [s.curve(z) for z in P[:, 2]]; d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; k = max(2, int(d[-1]/st_))
        for i in range(k):
            u0 = d[-1]*(i+.5)/k; c = np.array([np.interp(u0, d, P[:, j]) for j in range(3)]); T_ = np.array([np.interp(min(d[-1], u0+.004), d, P[:, j])-np.interp(max(0, u0-.004), d, P[:, j]) for j in range(3)]); T_ /= np.linalg.norm(T_); o = np.cross(T_, (0, 1, 0) if abs(T_[1]) < .8 else (1, 0, 0)); o /= np.linalg.norm(o); o2 = np.cross(T_, o); o = o if i % 2 else o2
            s.tube([c+T_*math.cos(a)*st_*.78+o*math.sin(a)*st_*.44 for a in np.linspace(0, 2*PI, 7)], .0022, 'iron', 4, bend=False)
    cross(Z(705), Z(815), 0, kusari); cross(Z(815), Z(925), 0, kusari); z = Z(800); kusari([(bot(z)+.012, 0, z), (bot(z)+.034, 0, z+.001), (bot(z)+.058, 0, z)])
    for a in (606, 884, 1088): z = Z(a); [kamishide(s, bot(z)+.002, sg*(bul(z)*.55+.010), z, sg) for sg in (1, -1)]
    # 先：骨の受けと、鉄の帯、角
    s.sweep([s.oval(a, b, z, 20, cx=cx) for a, b, z, cx in ((.030, .016, E-.062, .008), (.041, .0215, E-.040, .007), (.038, .0205, E-.014, .005), (.036, .0200, E+.010, .003))], 'bone', v=(.2, .34))
    s.sweep([s.oval(a, b, z, 28, cx=.002) for a, b, z in ((.0365, .0205, E-.002), (.0405, .0245, E-.001), (.0405, .0245, E+.027), (.0365, .0205, E+.028))], 'iron')
    for sg in (1, -1): [nail(s, .002+dx, sg*.0245*math.sqrt(max(.1, 1-(dx/.0405)**2)), E+.013, dx*.3, sg*.02, .0044, 'iron') for dx in (-.026, 0, .026)]
    P = [(.002, 0, E+.020), (.000, 0, E+.050), (-.012, 0, E+.085), (-.036, 0, E+.118), (-.066, 0, E+.138)]; P = np.array([[math.comb(4, i)*(1-a)**(4-i)*a**i for i in range(5)] for a in np.linspace(0, 1, 16)]) @ np.array(P); s.tube([tuple(p) for p in P], lambda q: .0350*(1-q)**.72*(1+.03*math.sin(q*34))+.0008, 'bone', 14, .58, v=(.1, .5)); s.E = E
    return s
KOSHI = ((795, 307.5), (815, 294), (850, 289), (877, 270), (895, 265), (907, 257), (927, 257), (940, 247))      # 白障：格子の先の、破れた縁（設計図の画素）
def kaku(a, b, z, n=36, p=4.2, cx=0., tilt=0.): return [(lambda c, q: (cx+a*math.copysign(abs(c)**(2/p), c), b*math.copysign(abs(q)**(2/p), q), z+tilt*math.copysign(abs(c)**(2/p), c)))(math.cos(2*PI*i/n), math.sin(2*PI*i/n)) for i in range(n)]      # 角の丸い四角
def shirasawari():      # 白障。手障子の刀。設計図 art/raw/shirasawari_sword.jpg, shirasawari_sword_parts.jpg
    u, v_ = .00094, .00090; Z = lambda x: (x-418)*u; X = lambda y: (y-277)*v_; L = Z(1271); s = Sword(0., L); F_ = 'shirasawari_sword'; n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('34343a')*(.72+.42*n[..., None]+.16*f[..., None]), n*.7+f*.35, .44+.16*f, np.full((256, 256), .75))); s.tex('same', 1, t_same('34363c', '101114')); s.tex('nuno', 2, (lambda t: (t[0]*(1.02-.22*np.abs(np.sin(yx(256, 256)[0]/256*PI*3))[..., None]**6), t[1], t[2], t[3]))(t_cloth(256, 256, 'd6cab0', 'a8997a', False))); s.tex('gold', 3, flat(256, 256, 'a98a55', .38, .9, .2, .35)); s.tex('kuro', 4, t_lac(256, 256, '1b1a1c', '3a342e', .10, .34)); s.tex('aji', 5, flat(256, 256, 'd9cdb2', .9, 0., .14, .4))
    B = unroll(F_, ((430, 246), (940, 247), (1271, 249)), ((430, 307.5), (1190, 305.5), (1215, 300), (1240, 286), (1271, 250)), 431, 1270, False)[..., ::-1]/255; k0 = int(1024*Z(431)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([np.repeat(c[:, 4:5], k0, 1), c], 1); c[:6] = c[6:7]; c[-6:] = c[-7:-6]
    px = np.arange(1024)/1024*L/u+418; l = c.mean(-1); warm = np.clip((c[..., 0]-c[..., 2]-.05)*4, 0, 1)*(px < 945); gr = noise(256, 1024, 60, 12, 3); steel = c*1.10*(.94+.12*gr[..., None]); pap = np.clip(c**.86*np.array([1.16, 1.05, .92]), 0, 1); c = mix(np.clip(steel, 0, 1), pap, warm); s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 6))*.5*(1-warm), (.17+.16*(1-l))*(1-warm)+.8*warm, .82*(1-warm)))
    w0 = X(307.5)-X(246); s.blade(w0, w0*.97, .0074, hi=.10, kiss=.078, N=60)
    # 刃の根元を挟む、黒鉄の障子。紙と影は刃の絵、桟は立体
    h = .0064; O = [(X(246.5), Z(430)), (X(307.5), Z(430))]+[(X(b), Z(a)) for a, b in KOSHI]
    for sg in (1, -1):
        m = len(O); V = [(a, sg*h, b) for a, b in O]; uv = [((w0/2-a)/w0, b/L) for a, b in O]; T_ = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5), (0, 5, 6), (0, 6, 7), (0, 7, 8), (0, 8, 9)]; s.add(V, [q if sg < 0 else q[::-1] for q in T_], [[uv[i] for i in (q if sg < 0 else q[::-1])] for q in T_], 'blade', False, False)
        def b2(x0, y0, x1, y1, w=.0026, t=.0022): bar(s, (X(y0), sg*(h+.0006), Z(x0)), (X(y1), sg*(h+.0006), Z(x1)), w, t, 'iron', N=(0, 1, 0))
        for a, y0, y1 in ((457.5, 253, 301), (472.5, 253, 301), (487, 253, 301), (502, 253, 301), (531.5, 253, 301), (607.5, 253, 301), (626, 253, 301), (737.5, 253, 301), (755.5, 253, 301), (823, 253, 293), (838, 253, 291), (853, 253, 287), (867.5, 253, 277), (882.5, 253, 268)): b2(a, y0, a, y1)
        for y0, xs in ((264.5, ((443, 626), (737.5, 893))), (276.5, ((443, 868),)), (289, ((443, 502), (607.5, 626), (737.5, 755.5)))): [b2(a, y0, b, y0) for a, b in xs]
    for (a, b), (c_, d) in zip(KOSHI, KOSHI[1:]): bar(s, (X(b), 0, Z(a)), (X(d), 0, Z(c_)), .0058, 2*h+.0052, 'iron', N=(0, 1, 0)); ball(s, (X(d), 0, Z(c_)), .0029, 'iron', 6, (1, 2.9, 1))
    bar(s, (X(250), 0, Z(428)), (X(250), 0, Z(938)), .0072, 2*h+.0052, 'iron', N=(0, 1, 0)); bar(s, (X(304), 0, Z(428)), (X(304), 0, Z(798)), .0068, 2*h+.0052, 'iron', N=(0, 1, 0))
    s.sweep([kaku(.0295*a, .0104*a, z) for a, z in ((.96, .006), (1, .007), (1, .0215), (.97, .0225))], 'iron'); s.sweep([s.oval(a, b, z) for a, b, z in ((.0330, .0165, .0018), (.0345, .0178, .0024), (.0345, .0178, .0046), (.0330, .0165, .0054))], 'gold')
    # 鍔：四角い組子
    def edge(k=1.):
        q = [(.0620, 0), (.0622, .020), (.0618, .0300), (.0600, .0335), (.0565, .0348), (.0545, .0362), (.0535, .0395), (.0515, .0432), (.0470, .0452), (.030, .0464), (0, .0466)]; q = q+[(-a, b) for a, b in q[-2::-1]]; q = q+[(a, -b) for a, b in q[-2:0:-1]]; return [(a*k, b*k) for a, b in q]
    zc, hh = -.0045, .0042; s.sweep([[(a, b, z) for a, b in edge(k)] for k, z in ((.885, zc-hh+.0008), (.90, zc-hh), (.985, zc-hh), (1, zc-hh+.001), (1, zc+hh-.001), (.985, zc+hh), (.90, zc+hh), (.885, zc+hh-.0008), (.885, zc-hh+.0008))], 'iron', cap=False)
    for a in (-.0465, -.0165, .0165, .0465): e_ = .0430 if abs(a) < .04 else .0410; bar(s, (a, -e_, zc), (a, e_, zc), .0028, 2*hh-.0014, 'iron')
    for b in (-.0325, -.0165, 0, .0165, .0325): e_ = .0585 if abs(b) < .02 else .0560; bar(s, (-e_, b, zc), (e_, b, zc), .0028, 2*hh-.0014, 'iron')
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0310, .0175, zc-hh-.0010), (.0325, .0190, zc-hh), (.0325, .0190, zc+hh), (.0310, .0175, zc+hh+.0010))], 'iron')
    # 柄：生成りの布と、黒い鮫。柄頭の窓に結び、裂けた端が二筋
    HL = .278; s.grip('same', HL, .0218, .0150); s.ito('nuno', 9, .0062, lift=1.5, z0=-.030, z1=-HL+.036)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0232, .0164, -.0290), (.0246, .0178, -.0280), (.0246, .0178, -.0115), (.0234, .0166, -.0100))], 'iron'); [ball(s, (.003, sg*(s.hb(-.060)+.0030), -.060), .0036, 'gold', 8) for sg in (1, -1)]
    s.sweep([kaku(.0252*q, .0186*q, z, p=3.2) for q, z in ((.55, -HL-.0100), (.90, -HL-.0090), (.99, -HL-.0050), (1, -HL), (1, -HL+.030), (.96, -HL+.0315))], 'iron')
    for sg in (1, -1):
        window(s, [(-.0060, -.0060), (-.0060, .0060), (.0060, .0060), (.0060, -.0060)][::-1], -HL+.012, .0252, .0190, 'same', .0008) if False else None; s.sweep([kaku(.0068, .0002, 0, 4)]*0 or [[(a, sg*(.0190+q), -HL+.012+b) for a, b in ((-.0070*k, -.0070*k), (.0070*k, -.0070*k), (.0070*k, .0070*k), (-.0070*k, .0070*k))] for k, q in ((1.35, -.001), (1.35, .0010), (1.0, .0010), (.96, -.0012))], 'iron', smooth=False)
        ribbon(s, [(-.002, sg*.0200, -HL+.036), (-.001, sg*.0225, -HL+.024), (.004, sg*.0215, -HL+.012), (.016, sg*.0205, -HL+.010), (.027, sg*.0080, -HL+.010)], .0100, 'nuno')
    ball(s, (.0285, 0, -HL+.010), .0080, 'nuno', 10, (1, .9, 1.1))
    for dz, ln, sg in ((-.012, .088, 1), (.010, .070, -1)): ribbon(s, [(.029, sg*.002, -HL+.010), (.046, sg*.005, -HL+.010+dz*.5), (.062, sg*.004, -HL+.010+dz*1.1), (.029+ln, sg*.002, -HL+.010+dz*.9)], .0125, 'nuno', (.1, 1, 0)); ribbon(s, [(.026+ln, sg*.002, -HL+.011+dz*.92), (.040+ln, sg*.003, -HL+.006+dz*1.25)], .0062, 'nuno')
    # 鞘：黒塗りの桟と、破れ障子
    s.to = 'Sheath'; E = L+.022; a0, b0 = .0345, .0178; s.sa = lambda z: a0; s.sb = lambda z: b0; s.E = E; s.sweep([kaku(a0*k, b0*k, z) for k, z in ((.90, .0150), (1, .0160), (1, .12), (1, .40), (1, .66), (1, E-.012), (.9, E-.010))], 'kuro')
    s.sweep([kaku(a0*k, b0*k, z) for k, z in ((1.0, .0135), (1.06, .0140), (1.07, .0155), (1.07, .0300), (1.0, .0310))], 'iron'); s.sweep([kaku(a0*k, b0*k, z) for k, z in ((1.0, E-.047), (1.07, E-.046), (1.08, E-.043), (1.08, E-.004), (1.03, E+.003), (.80, E+.005))], 'iron')
    Zs = lambda x: .0135+(x-418)*(E-.0135)/(1272-418); Xs = lambda y: (y-501.5)*a0*2/77; im = unroll(F_, ((460, 479), (1222, 479)), ((460, 524.5), (1222, 524.5)), 460, 1222, False)[..., ::-1]/255; c = cv2.resize(im, (1024, 256), interpolation=cv2.INTER_AREA); q = (np.arange(1024)/1024*762+460)
    j0, j1 = int((568-460)/762*1024), int((628-460)/762*1024); w_ = j1-j0; c[:, j0:j1] = c[:, j1+110:j1+110+w_]      # 布に隠れた所は、先の紙で埋める
    pap = np.clip(c.mean(-1)*4-.9, 0, 1); s.tex('saya', 'saya', (np.clip(c*np.array([1.12, 1.03, .94]), 0, 1), (c.mean(-1)-cv2.GaussianBlur(c.mean(-1), (0, 0), 6))*.6, .55+.3*pap, np.zeros((256, 1024))))
    x0, x1, y0, y1 = 460, 1222, 479, 524.5
    for sg in (1, -1):
        fy = lambda x: sg*(b0*(1-(abs(x)/a0)**4.2)**(1/4.2)+.0003); G = [y0+(y1-y0)*i/8 for i in range(9)]; V = [(Xs(b), fy(Xs(b)), Zs(a)) for a in (x0, x1) for b in G]; Fq = [(i, i+1, i+10, i+9) for i in range(8)]; s.add(V, [q_ if sg > 0 else q_[::-1] for q_ in Fq], [[((y1-(G[i % 9]))/(y1-y0), i//9) for i in (q_ if sg > 0 else q_[::-1])] for q_ in Fq], 'saya', False, True)
        def b3(xa, ya, xb, yb, w=.0032, t=.0026): bar(s, (Xs(ya), fy(Xs(ya))+sg*.0002, Zs(xa)), (Xs(yb), fy(Xs(yb))+sg*.0002, Zs(xb)), w, t, 'kuro', N=(0, 1, 0))
        for a in (460, 474.5, 488, 502, 552, 621, 639.5, 752, 767.5, 784.5, 836, 887.5, 903, 918.5, 934.5, 1046, 1065, 1130.5, 1180.5, 1194.5, 1208, 1222): b3(a, y0, a, 501.5); b3(a, 501.5, a, y1)
        for yy, xs in ((479, ((460, 1222),)), (524.5, ((460, 1222),)), (501.5, ((460, 1222),)), (490, ((460, 621), (1130.5, 1222))), (513, ((460, 552), (621, 752), (1065, 1222)))): [b3(a, yy, b, yy) for a, b in xs]
    for t_, k in ((.0125, 1.10), (-.0125, 1.16)): zc_ = Zs(600); s.sweep([kaku(a0*q, b0*q, zc_+d, tilt=t_) for q, d in ((1.0, -.0095), (k, -.0088), (k, .0088), (1.0, .0095))], 'nuno', cap=False)
    return s
#MUEN>
'''
t=t.replace('# ---- 書き出しと絵\n',new+'# ---- 書き出しと絵\n',1)
import re
t=t.replace('CLEAN = dict(yatsuka=.20','CLEAN = dict(muen=.25, shirasawari=.12, yatsuka=.20') if 'CLEAN = dict(muen' not in t else t
t=t.replace("FIT = dict(yatsuka=","FIT = dict(muen=(1.60, .19, -.13), shirasawari=(1.52, .13, -.17), yatsuka=") if 'FIT = dict(muen' not in t else t
open(p,'w').write(t)
