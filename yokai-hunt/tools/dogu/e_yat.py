f='tools/swords.py'; s=open(f).read()
new='''def yatsuka():      # 八握。土蜘蛛の刀。設計図 art/raw/yatsuka_sword.jpg, yatsuka_sword_parts.jpg
    L = .72; s = Sword(.040, L); u = .00086; y, x = yx(256, 256); n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('35363a')*(.66+.55*n[..., None]+.22*f[..., None]), n*.9+f*.5, .40+.18*f, np.full((256, 256), .8))); s.tex('leg', 1, (C('2c2d31')*(.62+.50*noise(256, 256, 3, 12, 4)[..., None]+.25*f[..., None]), f*.6+n*.4, .34+.14*f, np.full((256, 256), .75)))
    s.tex('kawa', 2, (lambda t: (t[0], t[1]*.6, .70+.1*n, t[3]))(t_ito('573a2d', .70))); s.tex('same', 3, t_same('4a4c50', '17181b')); s.tex('asa', 4, t_rope(256, 256, '9c917c')); s.tex('nail', 5, flat(256, 256, 'a39a84', .4, .9, .2, .4))
    im = cv2.imread(f'{ROOT}/art/raw/yatsuka_sword.jpg'); mk = np.zeros(im.shape[:2], np.uint8)      # 刃に重なる爪の先を、まわりの地金で埋める
    for q in (((524, 218), (540, 240), (552, 262), (565, 278)), ((612, 218), (630, 240), (640, 256), (648, 272)), ((524, 358), (545, 335), (565, 300)), ((612, 356), (625, 338), (645, 312)), ((566, 216), (584, 256))): cv2.polylines(mk, [np.array(q, np.int32)], False, 255, 13)
    cv2.imwrite(f'{ROOT}/art/raw/_yat.jpg', cv2.inpaint(im, mk, 7, cv2.INPAINT_TELEA), [1, 98])
    B = unroll('_yat', ((452, 250), (560, 254), (700, 255), (800, 254), (900, 250), (1000, 243), (1100, 233), (1200, 220), (1291, 206)), ((452, 321), (560, 325), (700, 326), (800, 324), (900, 319), (1000, 312), (1100, 300), (1200, 282), (1224, 272), (1248, 256), (1272, 234), (1291, 208)), 456, 1289, False)[..., ::-1]/255; os.remove(f'{ROOT}/art/raw/_yat.jpg')
    c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_AREA)
    c[:6] = c[6:7]; c[-8:] = c[-9:-8]; l = c.mean(-1); hot = np.clip((c[..., 0]-c[..., 2]-.16)*4.5, 0, 1); gr = noise(256, 1024, 60, 12, 3); up = np.clip((np.arange(256)[:, None]/255-.50)*8, 0, 1); c = np.clip(c*1.12*(.92+.16*gr[..., None]), 0, 1); c = mix(c, C('ffb648')[None, None], cv2.GaussianBlur(hot, (0, 0), 1.0)*.75)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*1.1+up*noise(256, 1024, 26, 70, 4)*.8, .20+.16*(1-l)+.26*up*gr+.3*hot, (.85-.25*up)*(1-hot)*np.ones((256, 1024), np.float32)))
    # 鞘：ひび割れた、つやのない赤茶の漆。設計図の縄より先を、そのまま伸ばす
    P = ((395, 509), (455, 514), (575, 521), (695, 523), (815, 522), (935, 518), (1055, 509), (1175, 495), (1215, 490)); Q = tuple((a, b+d) for (a, b), d in zip(P, (71, 70, 70, 70, 70, 68, 67, 66, 65))); S_ = unroll('yatsuka_sword', tuple((a, b+2) for a, b in P), tuple((a, b-2) for a, b in Q), 600, 1200, True)[..., ::-1]/255
    S_ = cv2.resize(S_, (752, 256), interpolation=cv2.INTER_AREA); S_ = np.concatenate([S_[:, :272][:, ::-1], S_], 1); l = S_.mean(-1); S_ = S_/(.35+.65*cv2.GaussianBlur(l, (0, 0), 40)[..., None]/l.mean()); l = S_.mean(-1); s.tex('saya', 'saya', (np.clip(S_*.92, 0, 1), np.clip((l-cv2.GaussianBlur(l, (0, 0), 5))*5, -1, .3), .56+.12*noise(256, 1024, 30, 90, 3), np.zeros((256, 1024))))
    s.blade(.0500, .0440, .0092, hi=.10, kiss=.074, N=80); s.habaki('iron', .0270, .0096, .044)
    # 鍔：楕円の黒い鉄の座から、八本の脚。四本は上へ、四本は下へ。刃の根元を抱く
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0300, .0185, -.0165), (.0318, .0200, -.0150), (.0318, .0200, -.0070), (.0300, .0186, -.0055))], 'iron')
    for sg in (1, -1): s.sweep([s.oval(a, b, z, 20, cy=sg*c_) for a, b, c_, z in ((.0200, .0110, .0080, -.006), (.0185, .0112, .0090, .000), (.0150, .0100, .0090, .008), (.0155, .0104, .0090, .015), (.0190, .0110, .0085, .021), (.0175, .0070, .0070, .0245))], 'iron')
    def leg(P, r=.0054):      # 節のある脚。最後の一節は、細い爪
        P = [np.array(p, float) for p in P]; m = len(P)
        for i in range(m-2):
            a, b = P[i], P[i+1]; s.tube([a+(b-a)*q for q in np.linspace(-.03, 1.02, 11)], lambda q, i=i: r*(1-.10*i)*(.70+.46*abs(2*q-1)**2.6+.10*(q > .9)-.30*(q < .02 or q > .985)), 'leg', 9, bend=False)
        for i in range(m-1): ball(s, tuple(P[i]), r*(1.12-.08*i), 'leg', 9)
        a, b, d = P[-2], P[-1], P[-2]-P[-3]; d = d/np.linalg.norm(d); c_ = a+d*np.linalg.norm(b-a)*.42; s.tube([(1-q)**2*a+2*q*(1-q)*c_+q*q*b for q in np.linspace(0, 1, 13)], lambda q: r*.86*(1-q)**.8*(1+.25*math.exp(-(q/.08)**2))+.00025, 'leg', 9, bend=False)
    g = lambda px, py: ((py-430)/3*u*.86, (px-120)/3*u*.86+.008)      # 三倍に拡げた設計図の画素 → 刃の向き, 長さの向き
    for sg, K in ((1, (((86, 350), .012), ((92, 190), .030), ((210, 78), .030), ((352, 37), .010))), (-1, (((122, 345), .013), ((222, 138), .032), ((300, 124), .035), ((484, 62), .030), ((654, 120), .010))), (1, (((150, 355), .016), ((296, 190), .040), ((368, 206), .045), ((508, 238), .042), ((610, 402), .024))), (-1, (((165, 350), .016), ((400, 148), .044), ((478, 156), .048), ((680, 176), .046), ((856, 386), .024))),
                  (-1, (((74, 490), .012), ((72, 655), .030), ((178, 784), .030), ((308, 832), .010))), (1, (((112, 495), .013), ((206, 708), .032), ((272, 742), .035), ((434, 812), .030), ((612, 776), .010))), (-1, (((150, 492), .016), ((280, 668), .040), ((344, 674), .045), ((494, 650), .042), ((608, 494), .024))), (1, (((165, 495), .016), ((390, 710), .044), ((462, 720), .048), ((664, 708), .046), ((846, 528), .024)))):
        leg([(g(*p)[0], sg*d, g(*p)[1]) for p, d in K])
    HL = .262; s.grip('same', HL, .0196, .0146); s.ito('kawa', 11, .0062, lift=1.5, z0=-.036, z1=-HL+.030)
    s.sweep([s.oval(a_, b_, z) for a_, b_, z in ((.0212, .0160, -.0345), (.0228, .0174, -.0335), (.0228, .0174, -.0170), (.0214, .0162, -.0160))], 'iron')
    for sg in (1, -1):
        for x0, z in ((.0015, -.070), (-.0015, -.092)): nail(s, x0, sg*(s.hb(z)+.0026), z, 0, sg, .0040, 'nail')
    s.sweep([s.oval(.0226*q, .0174*q, z) for q, z in ((.45, -HL-.0130), (.86, -HL-.0118), (.98, -HL-.0070), (1, -HL), (1.02, -HL+.024), (1.05, -HL+.0250), (1.05, -HL+.0285), (.96, -HL+.0295))], 'iron')
    KW = [(.0085, -.012), (.0085, .012), (.003, .012), (.003, .004), (-.003, .004), (-.003, .012), (-.0085, .012), (-.0085, -.012)]; window(s, KW, -HL+.018, .0230, .0178, 'same'); [s.sweep([s.oval(.0226*k, .0174*k, z) for k, z in ((.98, z0), (1.08, z0+.001), (1.08, z0+.0055), (.98, z0+.0065))], 'kawa') for z0 in (-HL+.0300, -HL+.0375)]
    for sg in (1, -1): [s.tube([(a*.0062, sg*(.0174+.0016), -HL+.012+b) for a, b in ((k-1, 0), (k-1, .012), (k-.6, .024))], .0031, 'kawa', 7, .7) for k in (0, 2)]
    # 鞘と、麻縄の結び
    s.to = 'Sheath'; s.E = E = L+.026; s.sa = lambda z: .0325-.0025*z/E; s.sb = lambda z: .0200-.0020*z/E
    s.sweep([s.oval(s.sa(z), s.sb(z), z, 36, cx=-.001) for z in np.linspace(.030, E-.010, 48)], 'saya'); s.sweep([s.oval(.0325*k, .0200*k, z, cx=-.001) for k, z in ((1.0, .0285), (1.09, .0290), (1.11, .0305), (1.11, .0455), (1.08, .0470), (1.0, .0475))], 'iron')
    ze = E-.052; s.sweep([[(a, b, z+(.014*max(0, a/s.sa(z)) if j < 3 else 0)) for a, b, _ in s.oval(s.sa(z)*k, s.sb(z)*k, z, 36, cx=-.001)] for j, (k, z) in enumerate(((1.0, ze-.001), (1.07, ze), (1.09, ze+.004), (1.09, ze+.034), (1.07, E-.004), (.95, E+.0015), (.55, E+.0035), (.1, E+.004)))], 'iron')
    zc = .150
    for z in (zc-.016, zc-.0085, zc+.0085, zc+.016): s.coil(z, 1, .0036, 'asa', 1.02)
    for sg in (1, -1):
        h = lambda x_, z: sg*(s.sb(z)*math.sqrt(max(.05, 1-(x_/s.sa(z))**2))); s.tube([(x_, h(x_, zc)+sg*.0062, zc+dz) for x_, dz in ((-.020, -.014), (-.006, -.004), (.006, .005), (.018, .014))], .0036, 'asa', 8); s.tube([(x_, h(x_, zc)+sg*.0090, zc+dz) for x_, dz in ((-.020, .014), (-.006, .004), (.006, -.005), (.018, -.014))], .0036, 'asa', 8); ball(s, (s.curve(zc)-.001, sg*(s.sb(zc)+.0100), zc), .0082, 'asa', 11, (1, .7, 1.1))
        if sg > 0:
            for d in (-1, 1):
                T_ = [(.004, .030, zc+d*.006), (.016, .0275, zc+d*.020), (.034, .016, zc+d*.040), (.052, .008, zc+d*.054)]; s.tube(T_, .0036, 'asa', 8); e_, a_ = np.array(T_[-1]), np.array(T_[-1])-np.array(T_[-2]); a_ /= np.linalg.norm(a_); ball(s, (e_[0]+s.curve(e_[2]), e_[1], e_[2]), .0050, 'asa', 9); s.fur(lambda q_, e_=e_, a_=a_: ((e_[0]+s.curve(e_[2]), e_[1], e_[2]), a_), 'asa', 30, .020, .0030, .16, .0011)
    return s
'''
s=s.replace('def yuibi():',new+'def yuibi():',1) if 'def yatsuka' not in s else s[:s.index('def yatsuka')]+new+s[s.index('def yuibi():'):]
import re; s=re.sub(r'FIT = dict\(yatsuka=\([^)]*\)','FIT = dict(yatsuka=(1.56, .17, -.13)',s)
if 'yatsuka=.' not in s: s=s.replace('CLEAN = dict(','CLEAN = dict(yatsuka=.20, ',1).replace('FIT = dict(','FIT = dict(yatsuka=(1.56, .17, -.13), ',1).replace("if max(z) < (.13 if min(z) < -.015 else .035):","if max(z) < (.3 if n == 'yatsuka' else .13 if min(z) < -.015 else .035):",1)
open(f,'w').write(s)
