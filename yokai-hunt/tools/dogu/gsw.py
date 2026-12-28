#GUREN<
def tsume(s, base, d, ln, r, cell, curl, n=11, flat=.86, m=14):      # 太い爪：根元が太く、曲がって尖る
    P = []; p = np.array(base, float); d = np.array(d, float); d /= np.linalg.norm(d)
    for i in range(m+1): P.append(tuple(p)); d = d+np.array(curl)/m; d /= np.linalg.norm(d); p = p+d*ln/m
    s.tube(P, lambda q: r*max(.02, 1-q**1.35)**.95*(1+.018*math.sin(q*46)*(q < .7)), cell, n, flat, v=(.05, .95)); return P
def guren():      # 紅蓮の刀。設計図 art/raw/guren_sword.jpg, guren_sword_parts.jpg（食い違う所は設計図。目貫は部品図の鬼の爪）
    import guren_mask as GM
    u = .000956; Z = lambda x: (x-345)*u; L = Z(1098); s = Sword(.0165, L); F_ = 'guren_sword'; n, f = noise(256, 256, 7, 7, 4), noise(256, 256, 40, 40, 3)
    s.tex('iron', 0, (C('55524f')*(.62+.62*n[..., None]+.16*f[..., None]), n*.8+f*.4, .36+.20*f, np.full((256, 256), .80))); s.tex('same', 1, t_same('8a2a28', '3a0f10')); s.tex('ito', 2, t_ito('3a3634', .75)); s.tex('rope', 3, t_rope(256, 256, '7a6550')); s.tex('ember', 5, (np.full((256, 256, 3), C('ff7a24')), n*0, n*0+.5, n*0)); s.tex('kami', 6, flat(256, 256, 'd8cba8', .9, 0., .16, .3))
    a = GM.source('f').astype(np.float32)[..., ::-1]/255; a = cv2.resize(a, (256, 256), interpolation=cv2.INTER_AREA); l = a.mean(-1); hot = np.clip((a[..., 0]-a[..., 2]-.18)*4, 0, 1); s.tex('men', 4, (np.clip(a*.92, 0, 1), (l-cv2.GaussianBlur(l, (0, 0), 5))*1.2, .38+.2*(1-l), .75*(1-hot)))
    # 刀身：設計図の刃文は、溶けた岩が流れる線
    B = unroll(F_, ((388, 208), (420, 210), (500, 214), (620, 216), (700, 215), (780, 211), (860, 205), (940, 197), (1020, 186), (1060, 179), (1097, 171)), ((388, 249), (460, 252), (540, 254), (660, 253), (740, 249), (820, 244), (900, 235), (980, 225), (1020, 217), (1040, 210.5), (1060, 203), (1080, 190), (1097, 172)), 392, 1096, False)[..., ::-1]/255
    k0 = int(1024*Z(392)/L); c = cv2.resize(B, (1024-k0, 256), interpolation=cv2.INTER_AREA); c = np.concatenate([c[:, 6:6+k0][:, ::-1], c], 1); c[:8] = c[8:9]; c[-9:] = c[-10:-9]
    hot = np.clip((c[..., 0]-c[..., 2]-.14)*3.0, 0, 1); hz = cv2.GaussianBlur(hot, (0, 0), 6); l = c.mean(-1); gr = noise(256, 1024, 60, 14, 3); c = np.clip(c*1.05*(.92+.16*gr[..., None]), 0, 1); c = mix(c, C('ff8a30')[None, None], hot**1.4*.55); c = np.clip(c+C('a8330c')*hz[..., None]*.42, 0, 1)
    s.tex('blade', 'blade', (c, (l-cv2.GaussianBlur(l, (0, 0), 7))*.8*(1-hot)-.35*hot, .22+.18*(1-l), .86*(1-hot)))
    w0 = (249-208)*u; s.blade(w0, w0*.96, .0082, hi=.10, kiss=.080, N=70); s.habaki('iron', w0*.5+.0032, .0072, Z(389))
    s.sweep([s.oval(.0290, .0135, z) for z in (.0010, .0018, .0040, .0048)], 'iron')
    # 鍔：四つ葉の鉄の板に、鬼の面。口と目の奥が燃える。角は刃の背の側へ立つ
    R0 = .0510; o_ = lambda a: R0*(1-.055*abs(math.sin(2*a))**6); s.ringplate(o_, lambda a: .0150, -.0060, .0005, 'iron', 72); s.ringplate(lambda a: o_(a)+.0008, lambda a: o_(a)-.0050, -.0074, .0026, 'iron', 72)
    k = .000440; put = lambda V: [(-(p[2]-96)*k, p[0]*k, .0010-(p[1]+6)*k*.60) for p in V]
    for nm, V, F, U, mt, dec in GM.build():
        if nm == 'oku': s.add([(-(p[2]-96)*k, p[0]*k*1.1, .0052) for p in V], [tuple(q) for q in F.tolist()], [[(.5, .5)]*len(q) for q in F.tolist()], 'ember'); continue
        V = np.array(V, float); F = np.array(F)
        if dec and len(F) > 2600:
            import fast_simplification as fs; V, F = fs.simplify(V.astype(np.float32), F.astype(np.int32), target_count=2600); F = np.array(F)
        if nm == 'tsuno': b = V[np.argmin(V[:, 2])]; V = V+(V[:, 1:2]+40)*[0, 1.1, 0]      # 角は刃の側へ寄せて曲げる
        cell = 'men' if nm in ('men', 'mimi') else 'ember' if nm == 'me' else 'kami' if nm == 'ha' else 'iron'; uv = [((266-V[i][2]+.5)/290, (97+V[i][0]+.5)/186) for i in range(len(V))]; s.add(put(V), [tuple(q) for q in F.tolist()], [[uv[i] if cell == 'men' else (.5+V[i][0]/200, (V[i][2]+10)/240) for i in q] for q in F.tolist()], cell, True)
    # 柄：赤い鮫皮に、焦げた革の平巻き。鬼の爪の目貫
    HL = .250; s.grip('same', HL, .0192, .0136); s.ito('ito', 11, .0098, lift=1.15, z0=-.036, z1=-HL+.020)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.0205, .0150, -.0310), (.0214, .0158, -.0300), (.0220, .0164, -.0070), (.0210, .0154, -.0060))], 'iron')
    for z in (-.0285, -.0095): s.tube([(.0222*math.cos(t), .0166*math.sin(t), z) for t in np.linspace(0, 2*PI, 33)], .0013, 'iron', 6)
    for sg in (1, -1):
        zc = -.082; hb = s.hb(zc)+.0018; ball(s, (0, sg*(hb+.0008), zc), .0078, 'iron', 9, (1., .50, 1.05)); s.tube([(0, sg*(hb+.0005), zc+.004), (0, sg*(hb+.0008), zc+.012)], .0056, 'iron', 8, .7); s.tube([(.0060*math.cos(t), sg*(hb+.0008+.0036*max(0, math.sin(t))), zc+.0125) for t in np.linspace(-.3, PI+.3, 9)], .0014, 'iron', 5)
        for dx, ln, lean in ((-.0060, .0170, -.0040), (-.0022, .0210, -.0014), (.0022, .0205, .0014), (.0060, .0160, .0045)): p = np.array([dx, sg*(hb+.0016), zc-.004]); s.tube([p, p+[lean*.5, sg*.0030, -ln*.34], p+[lean, sg*.0020, -ln*.68], p+[lean*1.1, -sg*.0012, -ln]], lambda q: .0025*(1-.35*q)*(1 if q < .62 else max(.05, (1-q)/.38)), 'iron', 6)
        p = np.array([.0066, sg*(hb+.001), zc+.002]); s.tube([p, p+[.0050, sg*.001, -.004], p+[.0062, -sg*.0022, -.012]], lambda q: .0026*(1-q)**.7+.0002, 'iron', 6)
        nail(s, 0, sg*(s.hb(-.05)+.0016), -.050, 0, sg, .0030, 'iron')
    # 柄頭：鉄の頭と、刃の側へ曲がる鬼の爪
    s.sweep([s.oval(.0212*q, .0158*q, z) for q, z in ((.55, -HL-.0135), (.88, -HL-.0110), (1.0, -HL-.0045), (1.06, -HL+.004), (1.06, -HL+.018), (1.10, -HL+.0190), (1.10, -HL+.0225), (1.00, -HL+.0232))], 'iron')
    for sg in (1, -1): s.tube([(.0105*math.cos(t)-.001, sg*(.0163*math.sqrt(max(.05, 1-((.0105*math.cos(t)-.001)/.0225)**2))+.0004), -HL+.009+.0080*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0015, 'iron', 6); s.tube([(-.004, sg*.0170, -HL+.007), (.002, sg*.0185, -HL+.014), (.003, sg*.0165, -HL+.027)], lambda q: .0034*(1-.35*q), 'ito', 7, .7)
    s.sweep([s.oval(a, b, z, 20, cx=.0105) for a, b, z in ((.0135, .0120, -HL-.0165), (.0142, .0128, -HL-.0125), (.0130, .0118, -HL-.006))], 'iron'); tsume(s, (.0080, 0, -HL-.0080), (.42, 0, -1), .064, .0128, 'iron', (1.45, 0, .05), 12)
    # 鞘：割れた岩肌。ひびの奥を溶岩が流れる
    E = .738; X_ = lambda z: 345+z/u*(1075-345)/(E/u); xs = [(x, a, b) for x, a, b in ((350, 411, 461), (375, 413, 463), (515, 420, 470), (590, 421, 473), (710, 422, 471), (790, 418, 467), (870, 411, 460), (950, 402, 451), (1030, 390, 441), (1052, 387, 437))]
    G_ = unroll(F_, [(x, a+3) for x, a, _ in xs], [(x, b-3) for x, _, b in xs], 350, 1050, True)[..., ::-1]/255; c = cv2.resize(G_, (1024, 256), interpolation=cv2.INTER_AREA); q_ = lambda x: int((x-350)/700*1024)
    for a_, b_, sfrom in ((410, 520, 600), (566, 588, 700), (348, 364, 640), (836, 862, 930)): A_, B_ = max(0, q_(a_)), q_(b_); src = c[:, q_(sfrom):q_(sfrom)+B_-A_].copy(); w = np.minimum(1, np.minimum(np.arange(B_-A_)+1, np.arange(B_-A_)[::-1]+1)/9)[None, :, None]; c[:, A_:B_] = c[:, A_:B_]*(1-w)+src*w      # 縄と輪の下も岩肌で続ける
    hot = np.clip((c[..., 0]-c[..., 2]-.20)*2.8, 0, 1)*(c[..., 0] > .42); l = c.mean(-1); hz = cv2.GaussianBlur(hot, (0, 0), 7); c = np.clip(c*1.06, 0, 1); c = mix(c, C('ff7e28')[None, None], hot**1.3*.5); c = np.clip(c+C('8a2408')*hz[..., None]*.35, 0, 1); hh = cv2.GaussianBlur(l*(1-hot), (0, 0), 2.); s.tex('saya', 'saya', (c, hh*2.2-.8*hot, .62+.2*(1-l)-.1*hot, .12*(1-hot)))
    lo = cv2.GaussianBlur(np.clip(l*2.2, 0, 1)*(1-cv2.dilate(hot.astype(np.float32), np.ones((5, 5)))), (0, 0), 5); lo = (lo-lo.mean())*2.; pr = lambda t, q: 1+.055*float(np.clip(lo[min(255, int(abs(1-(t % (2*PI))/PI)*0+255*(1-math.cos(t))/2)), min(1023, int(q*1023))], -1, 1))
    s.saya('saya', .0246, .0158, .0238, .0146, 40, prof=pr, end=E, N=100)
    s.sweep([s.oval(.0262*k_, .0174*k_, z, 32, cx=-.001) for k_, z in ((.93, .0060), (1.0, .0072), (1.0, .0215), (.95, .0228))], 'iron'); s.sweep([s.oval(.0205, .0112, z, 24) for z in (.0052, .0064)], 'iron')
    zb = lambda px: (px-345)*u*E/((1075-345)*u)
    for px in (575, 849): s.band(zb(px), .0085, 'iron', 1.12, .0012)
    s.band(zb(462), .0070, 'iron', 1.10, .0012)
    # 縄：二か所の巻きと、背へ渡した結び、ほつれた四つの端
    r = .0040; s.coil(zb(425), 4, r, 'rope', 1.03); s.coil(zb(480), 4, r, 'rope', 1.03); z0, z1 = zb(428), zb(506); xb = lambda z: -(s.sa(z)+.0105)-.001
    s.tube([(xb(z)+.0030*math.cos(t), .0072*math.sin(t), z) for t, z in ((2*PI*9*q, z0+(z1-z0)*q) for q in np.linspace(0, 1, 9*12+1))], r, 'rope', 7); s.tube([(xb(z)+.002, 0, z) for z in np.linspace(z0-.004, z1+.004, 6)], .0058, 'rope', 8)
    for sg in (1, -1): s.tube([(xb(z0)+.004, sg*.004, z0-.002), (-.008, sg*(s.sb(z0)+.0060), z0+.014), (-.004, sg*(s.sb(z0)+.0072), (z0+z1)/2), (-.009, sg*(s.sb(z1)+.0058), z1-.016), (xb(z1)+.004, sg*.004, z1+.002)], r*1.02, 'rope', 8)
    for z, dz, dx, sy in ((z0, -.046, -.024, .0035), (z0, -.047, -.004, -.0045), (z1, .046, -.022, -.0035), (z1, .047, -.003, .0045)):
        P = [(xb(z)+.003, sy*.6, z), (xb(z)+.002+dx*.10, sy*1.2, z+dz*.35), (xb(z)+.002+dx*.45, sy*1.5, z+dz*.70), (xb(z)+.002+dx, sy*1.6, z+dz)]; s.tube(P, .0039, 'rope', 8); d = np.array(P[-1])-np.array(P[-2]); s.fur(lambda q, p=P[-1], d=d: (p, d), 'rope', 26, .0125, .0028, .16, .0008)
    for sg in (1, -1): kamishide(s, .006, s.sb(.1)+.0085, zb(440), 1, 4, .0125, .0110, .0070) if sg > 0 else kamishide(s, .006, -(s.sb(.1)+.0085), zb(440), -1, 4, .0125, .0110, .0070); kamishide(s, .006, sg*(s.sb(.1)+.0085), zb(494), sg, 4, .0125, .0110, .0070)
    # 鐺：鉄の受けと、背へ反る大きな爪
    ze = E-.040; m = 40; tq = lambda t: .012*math.cos(2*t)+.006*math.cos(5*t); s.sweep([[(s.sa(ze)*k_*math.cos(t)-.001, s.sb(ze)*k_*math.sin(t), ze+dz+tq(t)*w) for t in (2*PI*i/m for i in range(m))] for k_, dz, w in ((1.0, 0, 1), (1.13, .0012, 1), (1.15, .016, .5), (1.12, .034, 0), (1.0, .046, 0), (.72, .054, 0))], 'iron')
    for sg in (1, -1): s.tube([(-.004+.0095*math.cos(t), sg*(s.sb(ze)*1.15*math.sqrt(max(.1, 1-((-.004+.0095*math.cos(t))/.028)**2))+.0006), ze+.017+.0085*math.sin(t)) for t in np.linspace(-.6, 1.55*PI, 17)], lambda q: .0022*(1-.5*q), 'iron', 6)
    tsume(s, (.0010, 0, E-.012), (-.35, 0, 1), .096, .0205, 'iron', (-1.05, 0, .10), 14, .74); return s
#GUREN>
