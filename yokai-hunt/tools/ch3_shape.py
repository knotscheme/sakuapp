"""三章の妖怪の形：河童・泥田坊・大蝦蟇・牛鬼。ch2_shape.py と同じ単位と作り方。"""
from sculpt import *
from ch2_shape import claw, bird, tufts, ropes, flo, mx
A = np.array
CH3 = dict(kappa=dict(CX=377, SY=360, BX=332, H=1.38/974, tris=11500, rough=.86, arm=((205, -125), (330, -118), (400, -98), (560, 8), (770, -15)), aw=50),
           dorotabo=dict(CX=377, SY=320, BX=327, H=1.62/872, tris=9500, rough=.9, arm=((470, 45), (690, 45)), aw=52),
           gama=dict(CX=367, SY=330, BX=337, H=2.15/572, tris=16500, tex=2048, rough=.84, arm=((8, -165), (60, -92), (200, 0), (345, -62)), aw=66),
           ushioni=dict(CX=355, SY=370, BX=333, H=3.15/668, tris=16800, tex=2048, rough=.8))


def plates(s, c, r, R, seeds, dep, k=4, cut=None):
    """割れた板で葺いた甲：楕円体の外側に、ボロノイの溝を刻む"""
    c, r = A(c, float), A(r, float); P = A(seeds, float)
    def fn(x, y, z):
        p = [x-c[0], y-c[1], z-c[2]]; q = [sum(p[i]*R[i, j] for i in range(3)) for j in range(3)]; k0 = np.sqrt(sum((q[j]/r[j])**2 for j in range(3))); k1 = np.sqrt(sum((q[j]/r[j]**2)**2 for j in range(3)))+1e-9; d = k0*(k0-1)/k1
        a = np.full(np.broadcast(*q).shape, 1e9, np.float32); b = a.copy()
        for u, v in P: e = np.hypot(q[0]-u, (q[2]-v)*.92); b = np.where(e < a, a, np.minimum(b, e)); a = np.minimum(a, e)
        g = np.clip(1-(b-a)/9, 0, 1); d = d+dep*g-dep*.5*np.clip(1-a/46, 0, 1); return np.maximum(d, -(q[1]+r[1]*(cut or .1)))
    e = np.sqrt(((R*r)**2).sum(1)); s._put(fn, c-e, c+e, k)


def rough(s, L, seed=0):
    """肌のうねり：(波の長さ, 高さ) の並び"""
    g = np.random.default_rng(seed); w = np.clip(1-np.abs(s.f)/22, 0, 1)
    for l, a in L:
        a *= np.interp(l, [10, 20, 45, 80], [.12, .3, .5, .9])
        c = l/s.h; m = [max(4, int(k/c*2)+3) for k in s.n]; q = ndi.zoom(g.normal(size=m).astype(np.float32), [k/n for k, n in zip(s.n, m)], order=2, mode='nearest', grid_mode=False)[:s.n[0], :s.n[1], :s.n[2]]; s.f = s.f+(a*w*q).astype(np.float32)
    return s


# ---------- 河童 ----------
def kappa(d, trim, h=2.4):
    n = 'kappa'; out = []; g = np.random.default_rng(5); s = Field((-250, -155, -4), (250, 200, 850), h); E, C, L = s.ell, s.cap, s.loft
    L([(0, 75, 425, 92, 88), (0, 66, 480, 104, 88), (0, 42, 545, 100, 88), (0, 14, 610, 110, 92), (0, -12, 680, 122, 100), (0, -18, 740, 128, 88), (0, -20, 790, 90, 66), (0, -26, 822, 56, 50)], 14, p=2.2)
    E((0, 0, 520), (74, 62, 84), 22, mir=False); E((52, -78, 688), (50, 30, 34), 18); E((130, -14, 748), (54, 58, 50), 20); E((0, 96, 455), (86, 78, 62), 20, mir=False)
    for i in range(5): z = 652-i*19; s.path([(16, -84+i*13, z-14), (60, -80+i*13, z), (98, -44+i*10, z+10)], (3, 4, 3), 12, mir=True)
    s.path([(14, -100, 742), (62, -96, 756), (128, -48, 776)], (6, 6, 7), 16, mir=True); s.path([(0, 162, 500), (0, 168, 450), (0, 162, 396)], (22, 14, 3), 9)
    s.path([(30, -56, 478), (60, -38, 520), (90, 0, 548)], 4, 16, mir=True); E((0, -72, 522), (10, 8, 5), 4, mir=False, sub=True)
    for sg in (1, -1):
        p = lambda q, r, k=9: s.path([(sg*a, b, c) for a, b, c in q], r, k); p([(62, 74, 462), (88, 38, 385), (112, -2, 300)], (74, 60, 41), 16); s.ell((sg*114, -14, 288), (36, 32, 36), 10, mir=False); p([(114, 0, 280), (117, 36, 200), (110, 62, 110), (108, 72, 52)], (40, 38, 24, 27), 12); s.ell((sg*122, 52, 205), (30, 32, 48), 14, mir=False)
        s.ell((sg*104, 88, 26), (30, 32, 27), 9, mir=False); p([(108, 66, 50), (128, 14, 34), (150, -30, 20)], (30, 30, 22), 12)
        T = [(118, -98), (158, -96), (194, -74), (226, -44)]
        for i, (x, y) in enumerate(T): b = (122+i*14, 0+i*8); p([(*b, 26), ((x+b[0])/2, (y+b[1])/2, 22), (x*.93+b[0]*.07, y*.9+b[1]*.1, 12)], (16, 12, 9), 5); s.ell((sg*(x+b[0]*.8)/1.8, (y+b[1]*.8)/1.8, 20), (12, 12, 11), 4, mir=False); p([(x*.93+b[0]*.07, y*.9+b[1]*.1, 13), (x, y, 4)], (7, 1.8), 3)
        for (a, b), (a2, b2) in zip(T[:-1], T[1:]): p([(140, -20, 14), ((a+a2)/2*.93+9, (b+b2)/2*.78, 7)], (24, 9), 6)      # 水かき
    out.append(('Body', flo(rough(s, ((70, 3.), (30, 2.), (12, .9)), 1)), .42))
    # 甲羅：朽ちた板
    s = Field((-172, -70, 440), (172, 235, 910), 2.6); R = rot('x', 30); sd = [(0, 190), (0, 108), (0, 20), (0, -76), (0, -160)]+[(sg*a, b) for sg in (1, -1) for a, b in ((62, 150), (78, 60), (80, -40), (62, -128), (28, 226), (74, 206), (112, 150), (128, 84), (134, 10), (128, -66), (110, -134), (74, -190), (26, -222))]
    plates(s, (0, 74, 678), (150, 108, 238), R, sd, 7., cut=.12); ax, up = R @ A([0, 0, 1.]), R @ A([0, 1., 0]); c = A([0, 74, 678.])
    P = [tuple(c+A([1., 0, 0])*149*np.sin(t)+ax*236*np.cos(t)+up*2) for t in np.linspace(0, 2*np.pi, 60)]; s.path(P, [12+3*np.sin(i*2.4) for i in range(60)], 6)
    for u, v, w in ((40, 60, 3), (-52, 98, 3), (20, -30, 3.4), (-80, -90, 3)): q = c+A([1., 0, 0])*u+ax*v+up*104*np.sqrt(max(0, 1-(u/150)**2-(v/238)**2)); s.path([tuple(q-ax*32+A([6, 0, 0])), tuple(q), tuple(q+ax*30-A([9, 0, 0]))], (2, w+2, 2), 3, ) if 0 else s._put(lambda x, y, z, q=q: np.sqrt((x-q[0]-.3*(z-q[2])*0-5*np.sin(z*.13))**2+(y-q[1])**2*.05+((z-q[2])*.12)**2)-w, q-40, q+40, 3, True)
    out.append(('Shell', s, .13))
    # 頭：水を張った皿、嘴
    s = Field((-125, -318, 690), (125, -30, 995), 2.); E, C = s.ell, s.cap
    E((0, -178, 868), (86, 98, 74), 10, mir=False); E((0, -212, 826), (72, 78, 46), 18, mir=False); s.path([(0, -170, 838), (0, -100, 800), (0, -36, 748)], (62, 66, 84), 20); s.path([(26, -190, 770), (34, -130, 750), (40, -96, 716)], (9, 11, 8), 8, mir=True)
    s.path([(0, -248, 858), (0, -284, 838), (0, -299, 806), (0, -293, 777)], (38, 25, 13, 2.5), 12); E((0, -222, 786), (50, 60, 22), 16, mir=False); s.path([(60, -190, 806), (40, -244, 802), (14, -284, 790)], (7, 8, 6), 10, mir=True); s.path([(44, -196, 774), (22, -250, 772), (0, -280, 768)], (9, 9, 6), 12, mir=True); s._put(lambda x, y, z: np.maximum(np.abs(z-(784+.30*np.abs(x)))-(1.5+np.clip(-(y+225), 0, 60)*.09), np.maximum(y+200, np.abs(x)-60)), (-62, -310, 775), (62, -196, 806), 3, True)
    E((13, -290, 842), (4, 8, 8), 2, sub=True); E((46, -240, 878), (30, 20, 17), 10); E((46, -256, 878), (17, 8, 4), 4, sub=True); s.path([(22, -262, 894), (52, -254, 902), (80, -216, 892)], (8, 11, 8), 8, mir=True); E((87, -128, 850), (9, 18, 25), 4, R=rot('x', 24)); E((92, -130, 850), (5, 10, 15), 3, R=rot('x', 24), sub=True)
    Rm = rot('x', 14); cc = A([0, -184., 938]); ring = lambda r, z, w, wob: s.path([tuple(cc+Rm @ A([r[0]*np.sin(t), -r[1]*np.cos(t), z+wob*np.sin(t*5+1)+wob*.6*np.sin(t*9)])) for t in np.linspace(0, 2*np.pi, 54)], w, 7)
    ring((86, 88), -30, 18, 2); ring((91, 93), -10, 19, 3); ring((92, 94), 10, 14, 5); cu = A(cc+Rm @ A([0, 0, 34.])); s.ell(tuple(cu), (82, 84, 46), 8, R=Rm, mir=False, sub=True)
    rough(s, ((40, 2.2), (16, 1.3)), 2); out.append(('Head', s, .24))
    w_ = [(0, 0)]; V = [cc+Rm @ A([0, 0, 2.])]+[cc+Rm @ A([84*np.sin(t), -86*np.cos(t), 2.]) for t in np.linspace(0, 2*np.pi, 28, False)]; out.append(('Water', (A(V), A([(0, 1+i, 1+(i+1) % 28) for i in range(28)], np.int32)), None))
    from mob_shape import tube, join      # 皿の縁から垂れる苔
    o = []
    for i in range(34):
        t = g.uniform(0, 6.28); l = g.uniform(16, 60)*(1.3 if abs(np.sin(t)) > .8 else .75)*(.45 if np.cos(t) > .5 else 1); a = cc+Rm @ A([107*np.sin(t), -108*np.cos(t), g.uniform(-22, 0)]); o.append(tube([tuple(a), tuple(a+[2*np.sin(t), -2*np.cos(t), -l*.5]), tuple(a+[g.uniform(-3, 3), g.uniform(-3, 3), -l])], (3.6, 2.6, .8), (2., 1.6, .7), (np.cos(t), np.sin(t), 0), 4, 5))
    out.append(('Moss', join(o), None))
    for nm, sg in (('ArmL', 1), ('ArmR', -1)):
        s = Field((min(sg*95, sg*300), -185, 195), (max(sg*95, sg*300), 80, 815), 2.1); p = lambda q, r, k=9: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        s.ell((sg*148, -14, 750), (46, 50, 50), 12, mir=False); p([(154, -14, 742), (184, -2, 650), (212, 12, 568)], (42, 34, 27), 12); s.ell((sg*178, -16, 670), (28, 32, 52), 12, R=rot('y', sg*-16), mir=False); s.ell((sg*215, 22, 562), (25, 24, 28), 8, mir=False)
        p([(214, 8, 560), (234, -44, 480), (243, -100, 398)], (31, 31, 21), 10); s.ell((sg*228, -22, 516), (30, 32, 44), 12, R=rot('x', 28), mir=False)
        tp = [((246, -158, 296), (240, -164, 262), (228, -164, 226)), ((262, -130, 290), (258, -132, 250), (238, -128, 212)), ((264, -98, 296), (260, -94, 258), (238, -90, 222)), ((250, -80, 310), (246, -72, 284), (228, -70, 254))]; claw(s, sg, (244, -102, 394), (250, -118, 338), tp, ((210, -124, 344), (192, -128, 326), (180, -126, 304)), 12.)
        for (a, _, _), (b, _, _) in zip(tp[:-1], tp[1:]): p([(250, -118, 330), tuple((A(a)+A(b))/2+[0, 0, 8])], (14, 5), 6)
        out.append((nm, rough(s, ((40, 1.8), (16, .9)), 3), .105))
    return out


# ---------- 泥田坊 ----------
def dorotabo(d, trim, h=3.):
    n = 'dorotabo'; out = []; g = np.random.default_rng(9); s = Field((-330, -310, -4), (330, 320, 760), h); E, C, L = s.ell, s.cap, s.loft
    L([(0, 10, 0, 236, 240), (0, 10, 24, 298, 288), (0, 10, 46, 280, 262), (0, 12, 84, 236, 206), (0, 14, 140, 192, 162), (0, 16, 210, 166, 136), (0, 14, 300, 146, 126), (0, 6, 400, 128, 120), (0, 12, 500, 142, 130), (0, 26, 600, 156, 124), (0, 34, 660, 122, 100), (0, 30, 715, 74, 72)], 14, p=2.15)
    E((66, -72, 560), (72, 46, 62), 26); E((0, -78, 330), (92, 52, 78), 30, mir=False); E((150, 40, 620), (62, 72, 60), 26); E((62, 96, 270), (62, 46, 56), 24); E((74, 116, 560), (62, 40, 84), 26); E((0, -124, 338), (9, 12, 9), 5, mir=False, sub=True); s.path([(0, 146, 640), (0, 148, 500), (0, 134, 330)], 8, 14) if 0 else E((0, 162, 480), (10, 22, 150), 14, mir=False, sub=True)
    for i in range(6): z = 520-i*24; s.path([(20, -120, z-10), (70, -112, z), (116, -60, z+8)], (4, 7, 5), 18, mir=True)
    for i in range(150):      # 泥の瘤と、流れ
        a, z = g.uniform(0, 6.28), g.uniform(20, 660)**1.; r = np.interp(z, [20, 46, 84, 140, 210, 300, 400, 500, 600, 660], [290, 272, 224, 178, 152, 137, 124, 137, 142, 112]); x, y = r*np.sin(a), 12-r*.92*np.cos(a); w = g.uniform(7, 20); l = g.uniform(10, 46)
        if i % 3 == 0 and z < 240: E((x, y, z), (w*1.1, w*1.1, w*.9), 9, mir=False, sub=True)
        else: s.path([(x, y, z), (x*1.015, y*1.015, max(4, z-l))], (w*.6, w), 10)
    for i in range(16): a = i*.41+g.uniform(-.1, .1); s.path([(175*np.sin(a), 12-160*np.cos(a), 130), (225*np.sin(a), 12-205*np.cos(a), 74), (290*np.sin(a), 12-275*np.cos(a), 14)], (15, 17, 12), 16)
    # 左肩：腕は溶け落ちている
    s.path([(158, 42, 622), (196, 44, 560), (206, 44, 510)], (62, 48, 40), 18)
    for x, y, z, r in ((168, 30, 420, 9), (193, 48, 380, 8), (222, 36, 448, 9), (210, 66, 440, 9), (182, 72, 456, 8)): s.path([(x, y, 520), (x, y, z+34), (x, y, z+10), (x, y, z)], (r*2.1, r*.8, r*.62, r*.85), 7)
    s.f[..., :1] = np.maximum(s.f[..., :1], .5); out.append(('Body', trim(flo(rough(s, ((90, 6.), (42, 6.5), (20, 3.4), (10, 1.5)), 4)), n, d, ('front',), 12.), .58))
    s = Field((-110, -200, 590), (110, 95, 895), 2.4); E = s.ell; E((0, -66, 782), (77, 94, 88), 8, mir=False); E((0, -84, 706), (66, 74, 66), 22, mir=False); s.path([(0, -52, 712), (0, 6, 668), (0, 30, 630)], (68, 82, 96), 22)
    E((0, -152, 734), (46, 26, 58), 12, mir=False); E((0, -170, 733), (35, 90, 47), 7, mir=False, sub=True); E((0, -110, 726), (42, 60, 50), 12, mir=False, sub=True)
    for i in range(26): a = g.uniform(0, 6.28); z = g.uniform(690, 850); r = 80*np.sqrt(max(.1, 1-((z-775)/98)**2)); s.path([(r*.95*np.sin(a), -66-r*1.12*np.cos(a), z), (r*.97*np.sin(a), -66-r*1.14*np.cos(a), z-g.uniform(14, 44))], (4, g.uniform(6, 12)), 8)
    for x, y, z in ((-24, -140, 628), (-6, -148, 642), (16, -144, 636), (34, -128, 646)): s.path([(x, y, 676), (x, y-2, z+14), (x, y-2, z)], (12, 4.5, 5.5), 6)
    rough(s, ((46, 5.), (22, 3.2), (11, 1.4)), 5); E((0, -168, 733), (34, 86, 46), 4, mir=False, sub=True); out.append(('Head', s, .17))
    s = Field((-325, -235, 90), (-90, 120, 700), 2.4); p = lambda q, r, k=10: s.path([(-a, b, c) for a, b, c in q], r, k)      # 残った右腕
    p([(150, 44, 622), (196, 40, 540), (232, 14, 430)], (62, 48, 38), 14); p([(232, 14, 430), (246, -52, 366), (256, -124, 292)], (39, 36, 25), 12); claw(s, -1, (256, -128, 286), (258, -152, 232), [((272, -196, 206), (270, -202, 176), (256, -200, 156)), ((280, -170, 194), (276, -172, 158), (260, -168, 132)), ((276, -144, 192), (270, -142, 160), (254, -140, 138)), ((262, -126, 206), (256, -120, 182), (244, -120, 160))], ((214, -156, 244), (202, -162, 220), (196, -162, 192)), 14.)
    for x, y, z0, z in ((190, 34, 500, 446), (212, -40, 360, 318), (250, -20, 380, 336), (262, -168, 170, 108)): p([(x, y, z0), (x, y, z+16), (x, y, z)], (13, 4.5, 6), 7)
    for i in range(22): t = g.uniform(0, 1); c = A([150., 44, 622])*(1-t)+A([246., -52, 366])*t; a = g.uniform(0, 6.28); r = 50-16*t; p([(c[0]+r*np.cos(a), c[1]+r*np.sin(a), c[2]), (c[0]+r*np.cos(a), c[1]+r*np.sin(a), c[2]-g.uniform(12, 34))], (5, g.uniform(8, 13)), 8)
    out.append(('ArmR', rough(s, ((46, 4.4), (22, 2.8)), 6), .25))
    from mob_shape import tube, join; o = []      # 藁
    for i in range(44):
        a, z = g.uniform(0, 6.28), g.choice([g.uniform(20, 110), g.uniform(420, 690), g.uniform(300, 660)]); r = np.interp(z, [20, 46, 84, 140, 300, 400, 500, 600, 660, 700], [286, 268, 224, 180, 140, 126, 136, 146, 116, 84]); c = A([r*np.sin(a), 14-r*.94*np.cos(a), z+4]); v = A([np.sin(a), -np.cos(a), .25])*g.uniform(.1, .75)+A([np.cos(a), np.sin(a), 0])*g.normal()*.8+A([0, 0, g.normal()*.6]); v /= np.linalg.norm(v); l = g.uniform(26, 58)
        if abs(c[2]-540) < 100 and c[0] < -110: continue
        o.append(tube([tuple(c-v*l*.4), tuple(c+v*l*.3), tuple(c+v*l+[0, 0, -8])], (2.6, 2.4, 1.2), (1.4, 1.3, .8), (.3, .2, 1), 4, 4))
    out.append(('Straw', join(o), None)); return out


# ---------- 大蝦蟇 ----------
def gama(d, trim, h=3.):
    n = 'gama'; out = []; g = np.random.default_rng(6); s = Field((-240, -190, 60), (240, 325, 575), h); E, C, L = s.ell, s.cap, s.loft
    E((0, 70, 280), (196, 218, 196), 8, mir=False); E((0, -40, 372), (176, 176, 160), 40, mir=False); E((0, 170, 250), (178, 140, 150), 40, mir=False); E((96, 190, 190), (110, 120, 105), 30); E((60, 40, 480), (60, 110, 40), 30); s.path([(0, -120, 520), (0, 60, 486), (0, 200, 380), (0, 290, 230)], (26, 24, 24, 14), 22)
    F0 = s.f.copy()
    def surf(y, z):      # 横から見た位置 → 体の表面
        j, k = min(F0.shape[1]-1, int((y-s.lo[1])/h)), min(F0.shape[2]-1, int((z-s.lo[2])/h)); i = np.flatnonzero(F0[:, j, k] < 0); return s.lo[0]+i[-1]*h if len(i) else 0
    for i in range(170):
        y, z = g.uniform(-150, 280), g.uniform(230, 500); x = surf(y, z)
        if x > 20: w = g.uniform(5, 13); s.ell((x*g.choice([1, -1]), y, z), (w*.8, w, w), 6, mir=False)
    for y, z in ((2, 418), (215, 356)): x = surf(y, z); s.path([(x+4, y-14, z+16), (x+7, y+14, z-14)], 14, 3, mir=True)      # 浮き
    for q in ([(-40, 440), (10, 400), (60, 350), (120, 330), (180, 334), (212, 352)], [(40, 470), (90, 430), (150, 420), (205, 372)], [(-30, 350), (30, 330), (90, 300)]): s.path([(surf(y, z)+3, y, z) for y, z in q], 4.5, 3, mir=True)
    for i in range(-3, 9):      # 網の目
        for sg in (1, -1):
            P = [(y, z) for y, z in ((i*30+t*sg, 500-t*.9) for t in range(0, 190, 18)) if surf(y, z) > 30 and y < 240 and z > 330 and y > -30]
            if len(P) > 2: s.path([(surf(y, z)+1.5, y, z) for y, z in P], 2.6, 2, mir=True)
    for x, y0, z0, y1, z1 in ((40, 214, 350, 268, 236), (-44, 200, 372, 274, 240), (70, 190, 372, 240, 280)): s.path([(x, y0+22, z0+10), (x*.9, y1+16, z1)], (13, 9), 3)      # 食い込んだ舟板
    out.append(('Body', trim(rough(s, ((60, 5.), (26, 3.2), (13, 1.6)), 1), n, d, ('front',), 9.), .36))
    cut = lambda x, y, z: z-(440-.0019*x*x+.05*(y+300)*0-np.maximum(0, y+230)*.30)
    s = Field((-190, -362, 380), (190, -20, 595), 2.5); E = s.ell      # 上顎と目
    E((0, -168, 462), (166, 152, 92), 8, mir=False); E((0, -240, 468), (118, 88, 50), 26, mir=False); E((96, -200, 512), (52, 56, 50), 16); s.path([(60, -256, 536), (100, -250, 556), (138, -206, 552), (150, -150, 540)], (12, 17, 16, 10), 9, mir=True); s.path([(0, -290, 505), (0, -180, 536), (0, -60, 526)], (9, 20, 28), 34); rough(s, ((44, 3.4), (18, 2.2), (9, 1.)), 2)
    E((108, -246, 518), (38, 36, 33), 6, sub=True); s.path([(68, -240, 492), (98, -262, 486), (130, -240, 494)], (5, 8, 6), 6, mir=True); s.path([(66, -238, 500), (98, -258, 494), (130, -236, 502)], (3, 5, 4), 4, mir=True); E((24, -318, 504), (6, 5, 4), 3, sub=True); E((150, -122, 480), (12, 24, 24), 6)
    s.path([(154, -128, 404), (142, -212, 414), (96, -280, 432), (0, -322, 450)], (9, 12, 13, 13), 9, mir=True)
    for i in range(90): a, b = g.uniform(-1.4, 1.4), g.uniform(.1, 1.2); w = g.uniform(4, 10); s.ell((160*np.sin(a)*np.cos(b*.6), -168-146*np.cos(a)*np.cos(b*.8), 462+90*np.sin(b)), (w, w, w*.8), 5, mir=False)
    s._put(lambda x, y, z: -cut(x, y, z)-3, (-190, -330, 380), (190, -20, 470), 3) if 0 else None
    X, Y, Z = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True); s.f = np.maximum(s.f, (3-cut(X, Y, Z))*.9).astype(np.float32); E((0, -190, 436), (130, 116, 24), 8, mir=False, sub=True)
    out.append(('Head', trim(s, n, d, ('front',), 3.), .17)); f_ = []
    for sg in (1, -1):
        th = np.linspace(0, np.pi, 8); q = A([sg*103, -238., 518]); r = 33.; V = [q+[0, 0, r]]+[q+r*A([np.sin(t)*np.cos(a), np.sin(t)*np.sin(a), np.cos(t)]) for t in th[1:-1] for a in np.arange(12)*np.pi/6]+[q-[0, 0, r]]; F = []
        for j in range(12): F.append((0, 1+j, 1+(j+1) % 12)); [F.extend([(1+k*12+j, 1+(k+1)*12+j, 1+(k+1)*12+(j+1) % 12), (1+k*12+j, 1+(k+1)*12+(j+1) % 12, 1+k*12+(j+1) % 12)]) for k in range(5)]; F.append((73, 61+(j+1) % 12, 61+j))
        f_.append((A(V), A(F, np.int32)))
    from mob_shape import join, tube; out.append(('Eye', join(f_), None))
    s = Field((-180, -362, 215), (180, -10, 465), 2.7); E = s.ell      # 下顎と、膨らむ喉
    E((0, -176, 424), (156, 146, 62), 8, mir=False); E((0, -196, 344), (136, 94, 104), 26, mir=False); s.path([(150, -130, 396), (138, -212, 402), (94, -282, 418), (0, -318, 434)], (9, 11, 12, 12), 8, mir=True)
    rough(s, ((50, 3.), (20, 2.4)), 3)
    X, Y, Z = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True); s.f = np.maximum(s.f, (cut(X, Y, Z)+3)*.9).astype(np.float32); E((0, -186, 434), (128, 112, 30), 8, mir=False, sub=True); out.append(('Jaw', s, .10))
    # 舌：折り畳んで口の中に
    out.append(('Tongue', tube([(0, -170-i*62, 428) for i in range(12)], (30, 32, 32, 31, 30, 29, 28, 28, 30, 36, 44, 30), (13, 14, 13, 12, 12, 11, 11, 11, 12, 15, 17, 8), (0, 0, 1), 8, 44), None))
    barn = lambda s, c, w: (s.ell(c, (w, w, w), 4, mir=False), s.ell(tuple(A(c)+A([np.sign(c[0])*w*.8, -w*.2, w*.3])), (w*.5,)*3, 2, mir=False, sub=True))
    for nm, sg in (('ArmL', 1), ('ArmR', -1)):
        s = Field((min(sg*45, sg*300), -290, -4), (max(sg*45, sg*300), 70, 410), 2.7); p = lambda q, r, k=10: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        s.ell((sg*150, -56, 320), (62, 66, 68), 14, mir=False); p([(158, -58, 322), (194, -34, 262), (214, 0, 200)], (62, 56, 44), 16); s.ell((sg*220, 6, 196), (40, 40, 40), 10, mir=False); p([(214, -2, 194), (202, -48, 122), (180, -94, 54)], (47, 46, 34), 14)
        for t in (.72, .88): c = A([214., -2, 194])*(1-t)+A([180., -94, 54])*t; p([tuple(c+36*(1.05-.2*t)*A([np.cos(a), np.sin(a)*.8, np.sin(a)*.5])) for a in np.linspace(0, 6.28, 16)], 5, 5)
        p([(180, -96, 46), (174, -124, 24)], (34, 27), 12)
        for i, (x, y) in enumerate(((66, -186), (122, -246), (194, -250), (252, -176))): p([(160+i*12, -122+i*4, 26), ((x+160+i*12)/2, (y-122)/2, 22), (x*.94+10, y*.94-7, 11)], (21, 14, 9.5), 7); p([(x*.94+10, y*.94-7, 11), (x, y, 5)], (9, 3), 3)
        for y, z, x, w in ((-84, 306, 196, 13), (-62, 292, 214, 11), (-46, 312, 212, 12), (-30, 280, 226, 12), (-68, 268, 214, 9), (-74, 158, 224, 13), (-56, 142, 230, 11), (-80, 136, 222, 12), (-44, 164, 240, 10), (-90, 330, 184, 9)): barn(s, (sg*x, y, z), w)
        for i in range(50): t = g.uniform(0, 1); c = A([170., -50, 330])*(1-t)+A([210., -20, 170])*t; a = g.uniform(-1.6, 1.6); w = g.uniform(4, 9); s.ell((sg*(c[0]+54*np.cos(a)), c[1]+54*np.sin(a), c[2]), (w, w, w), 5, mir=False)
        s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append((nm, rough(s, ((44, 3.), (18, 2.)), 4), .095))
    for nm, sg in (('LegL', 1), ('LegR', -1)):
        s = Field((min(sg*50, sg*340), 30, -4), (max(sg*50, sg*340), 330, 300), 2.8); p = lambda q, r, k=12: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        p([(130, 210, 190), (196, 166, 178), (238, 128, 158)], (84, 72, 48), 20); s.ell((sg*240, 122, 152), (42, 46, 46), 12, mir=False); p([(240, 126, 142), (256, 206, 118), (252, 280, 84)], (44, 48, 32), 14); s.ell((sg*250, 286, 76), (28, 28, 30), 10, mir=False); p([(250, 282, 70), (258, 218, 34), (268, 168, 22)], (28, 27, 22), 10)
        for i, (x, y) in enumerate(((206, 78), (258, 62), (318, 82), (328, 142))): b = (256+i*7, 170+i*6); p([(*b, 22), ((x+b[0])/2, (y+b[1])/2, 18), (x, y+6, 9)], (18, 13, 8), 7); p([(x, y+6, 9), (x+(x-b[0])*.1, y-8, 4)], (8, 2.5), 3)
        for y, z, x, w in ((180, 226, 230, 12), (206, 232, 222, 10), (226, 214, 232, 11), (196, 130, 300, 13), (216, 118, 300, 11), (228, 138, 292, 12), (246, 116, 288, 9)): barn(s, (sg*x, y, z), w)
        for i in range(40): t = g.uniform(0, 1); c = A([140., 205, 190])*(1-t)+A([238., 130, 158])*t; a = g.uniform(-.4, 2.2); w = g.uniform(4, 10); s.ell((sg*(c[0]+66*np.cos(a)*(1-.3*t)), c[1]+20*np.sin(a), c[2]+64*np.sin(a)*(1-.3*t)), (w, w, w), 5, mir=False)
        s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append((nm, rough(s, ((44, 3.), (18, 2.)), 5), .085))
    return out


# ---------- 牛鬼 ----------
LEGS = [((62, -105, 238), (172, -185, 298), (228, -255, 148), (212, -246, 2)), ((76, -48, 236), (206, -76, 314), (290, -104, 162), (272, -88, 2)), ((78, 14, 236), (206, 50, 314), (290, 92, 162), (272, 82, 2)), ((66, 74, 240), (176, 152, 298), (236, 240, 152), (220, 232, 2))]
def ushioni(d, trim, h=2.8):
    n = 'ushioni'; out = []; g = np.random.default_rng(2); s = Field((-165, -190, 180), (165, 80, 535), h); E = s.ell
    E((0, -50, 388), (112, 128, 118), 8, mir=False); E((0, -40, 320), (120, 118, 106), 30, mir=False)
    for sg in (1, -1):      # 肩の装甲。板が重なる
        for (y, z, a, b) in ((-92, 408, 58, 66), (-30, 424, 62, 74), (26, 402, 52, 78), (-66, 330, 60, 44), (-4, 326, 60, 44)): s.ell((sg*78, y, z), (44, a+10, b+14), 5, R=rot('y', sg*-20), mir=False)
        for l in LEGS: x, y, z = l[0]; s.path([(sg*(x+4), y*.86, 300), (sg*(x+8), y*.95, 262), (sg*x, y, z)], (31, 27, 26), 9); s.path([(sg*(x+8)+30*np.cos(t), y*.95+30*np.sin(t), 262) for t in np.linspace(0, 6.28, 12)], 4, 4)
    for i in range(7): t = (i-3)/3.2; s.path([(-70, -46+i*18, 494-20*t*t-14), (0, -52+i*20, 512-22*t*t), (70, -46+i*18, 494-20*t*t-14)], (5, 9, 5), 8)
    out.append(('Body', trim(rough(s, ((60, 3.), (24, 2.2)), 1), n, d, ('front',), 6.), .15))
    s = Field((-150, 10, 170), (150, 310, 475), h)      # 腹：重なる帯の殻
    def ab(x, y, z):
        t = np.clip((y-20)/270, 0, 1); cz = 338-22*t-34*t*t; R = 128*np.sqrt(np.maximum(.0, 1-((t-.40)/.63)**2)); u = t*6.2+(z-cz)*.0022; f = u-np.floor(u); q = np.hypot(x/1.0, (z-cz)/1.0)+1e-3; return (q-(R+7*(f-.55)-9*np.exp(-(f/.05)**2)))*.8
    s._put(ab, (-140, 20, 185), (140, 292, 470), 6); s.path([(0, 60, 452), (0, 120, 454), (0, 190, 424), (0, 250, 362), (0, 284, 290)], (10, 12, 12, 10, 5), 12); s.path([(0, 262, 300), (0, 290, 250), (0, 284, 214)], (34, 20, 4), 16)
    out.append(('Abdomen', trim(s, n, d, ('side',), 5.), .14))
    # 頭：牛の髑髏
    s = Field((-108, -362, 215), (108, -120, 530), 1.9); E, C = s.ell, s.cap
    E((0, -216, 448), (62, 68, 58), 8, mir=False); s.path([(0, -224, 434), (0, -276, 372), (0, -322, 306)], (58, 48, 34), 14); s.path([(26, -276, 378), (30, -318, 318), (22, -342, 286)], (22, 19, 9), 9, mir=True); s.path([(0, -262, 450), (0, -316, 362), (0, -346, 306)], (16, 13, 6), 9)
    s.path([(62, -196, 450), (76, -234, 436), (72, -274, 412)], (13, 15, 10), 7, mir=True); s.path([(70, -200, 380), (74, -240, 368), (52, -286, 350)], (12, 13, 11), 8, mir=True); E((60, -250, 400), (30, 32, 26), 6, R=rot('z', 34), sub=True); E((30, -240, 398), (30, 26, 18), 4, sub=True)
    E((0, -346, 318), (17, 34, 33), 5, R=rot('x', 38), mir=False, sub=True); E((0, -270, 322), (30, 62, 34), 6, R=rot('x', 46), mir=False, sub=True)
    for i in range(5): y, z = -238-i*20, 330-i*13; s.path([(38-i*2, y, z), (37-i*2, y-3, z-20)], (9, 6), 3, mir=True)      # 上の歯
    for x, l in ((8, 26), (20, 34), (29, 22)): s.path([(x, -340, 290), (x*.95, -346, 290-l)], (6, 1.5), 3, mir=True)
    s.path([(40, -160, 470), (84, -170, 474)], (32, 30), 10, mir=True); s.path([(0, -190, 440), (0, -150, 420), (0, -120, 400)], (54, 66, 82), 14); out.append(('Head', rough(s, ((40, 1.6), (14, 1.)), 2), .155))
    s = Field((-80, -350, 210), (80, -140, 370), 1.9); s.path([(54, -168, 352), (52, -186, 316), (40, -238, 286), (22, -300, 252), (6, -334, 244)], (15, 19, 14, 12, 8), 7, mir=True); s.path([(0, -318, 246), (0, -336, 244)], (15, 10), 7)
    for i in range(6): y, z = -216-i*17, 304-i*9.5; s.path([(43-i*5, y, z-6), (42-i*5, y-2, z+13)], (8, 5), 3, mir=True)
    for x in (6, 17): s.path([(x, -330, 250), (x, -340, 274)], (5, 1.6), 3, mir=True)
    out.append(('Jaw', s, .055))
    for nm, sg, P, r in (('HornL', 1, [(56, -172, 474), (112, -188, 466), (170, -226, 492), (204, -262, 546), (196, -286, 612), (146, -292, 666)], (36, 34, 30, 24, 14, 2)), ('HornR', -1, [(56, -172, 474), (112, -188, 468), (168, -224, 494), (196, -252, 542), (194, -264, 604)], (36, 33, 28, 22, 19))):
        s = Field((min(sg*30, sg*245), -325, 420), (max(sg*30, sg*245), -115, 680), 2.1); P = A(P, float)*[sg, 1, 1]; q = np.linspace(0, len(P)-1, 40); c = np.stack([pchip(range(len(P)), P[:, i])(q) for i in range(3)], 1); rr = pchip(range(len(r)), r)(q); s.path([tuple(v) for v in c], rr+.5*np.sin(np.arange(40)*1.9), 3)
        for i in ((13, 15, 17, 22, 24, 26) if sg > 0 else (9, 11)): t = c[i+1]-c[i]; t /= np.linalg.norm(t); u = np.cross(t, [0, 1., 0]); u /= np.linalg.norm(u); v = np.cross(t, u); s.path([tuple(c[i]+(u*np.cos(a)+v*np.sin(a))*(rr[i]-1.6)+t*5*np.sin(a+i)) for a in np.linspace(0, 6.3, 20)], 5., 5)
        if sg < 0: e_ = c[-1]; s._put(lambda x, y, z: (e_[2]-2+7*np.sin(3*np.arctan2(y-e_[1], x-e_[0]))+5*np.sin(5*np.arctan2(y-e_[1], x-e_[0])+1)-z)*.6, e_-[40, 40, 14], e_+[40, 40, 40], 2, True)
        out.append((nm, s, .05))
    from mob_shape import tube, join; o = []; bl = []
    for c, r in (((204, -262, 520), 13), ((122, -196, 428), 15)):      # 鈴
        c = A(c, float); a_ = np.arange(12)*np.pi/6; pr = ((4, .18), (0, .55), (-6, .8), (-18, .92), (-26, 1.12), (-27, .86), (-10, .6)); V = [c+[r*w*np.cos(a), r*w*np.sin(a), z*r/14] for z, w in pr for a in a_]; F = []
        for i in range(len(pr)-1):
            for j in range(12): p, q = i*12+j, i*12+(j+1) % 12; F += [(p, p+12, q+12), (p, q+12, q)]
        bl.append((A(V), A(F, np.int32))); bl.append(tube([tuple(c+[0, 0, 26]), tuple(c+[0, 0, 3])], (2.4, 2.4), (2.4, 2.4), (0, 1, 0), 5, 3))
    out.append(('Bells', join(bl), None))
    for x, y, z, l, w in ((118, -206, 448, 74, 13), (152, -222, 468, 110, 11), (176, -236, 490, 70, 13), (184, -240, 496, 52, 8), (138, -214, 456, 58, 8)): o.append(tube([(x, y, z), (x+2, y-2, z-l*.45), (x-3, y+3, z-l)], (w, w*.92, w*.5), (1.8, 1.6, 1.2), (.3, 1, 0), 6, 9))
    out.append(('Cloth', join(o), None)); o = []
    for i in range(74):      # 水草
        if i < 46: a = g.uniform(-1.5, 1.5); r = 78+10*np.cos(a); b = A([r*np.sin(a), g.uniform(-178, -138), 446+58*np.cos(a)-40*(abs(a) > 1.1)]); l = g.uniform(40, 150)
        elif i < 60: sg = g.choice([1, -1]); b = A([sg*g.uniform(80, 176), g.uniform(-226, -186), 452]); l = g.uniform(22, 66)
        else: sg = g.choice([1, -1]); b = A([sg*g.uniform(20, 60), g.uniform(-60, 160), 214]); l = g.uniform(18, 46)
        o.append(tube([tuple(b), tuple(b+[b[0]*.06, -3, -l*.45]), tuple(b+[b[0]*.07+g.uniform(-6, 6), g.uniform(-6, 6), -l])], (4.6, 3.6, 1.), (2.6, 2.2, .8), (.2, 1, .1), 3, 4))
    out.append(('Moss', join(o), None))
    for i, (c, k, j, t) in enumerate(LEGS):
        for nm, sg in ((f'Leg{i+1}L', 1), (f'Leg{i+1}R', -1)):
            q = A([c, k, j, t], float)*[sg, 1, 1]; s = Field(q.min(0)-40, q.max(0)+40, 2.3); s.lo[2] = -2; p = lambda P, r, kk=6: s.path([tuple(v) for v in P], r, kk); c_, k_, j_, t_ = q; m = lambda a, b, f: a+(b-a)*f; up = A([0, 0, 1.])
            p([c_, m(c_, k_, .5)+up*3, m(c_, k_, .92)], (22, 23, 19), 6); s.ell(tuple(k_), (22, 22, 21), 6, mir=False); p([m(k_, j_, .06), m(k_, j_, .4)+[sg*4, 0, 2], m(k_, j_, .93)], (22, 21, 15), 6); s.ell(tuple(j_), (18, 18, 17), 5, mir=False); p([m(j_, t_, .08), m(j_, t_, .4)+[sg*4, 0, 0], m(j_, t_, .72)+[sg*3, 0, 0], t_], (16.5, 14.5, 10, 1.6), 5)
            o_ = A([sg*1., 0, 0])
            for a, b, f, w in ((k_, j_, .0, 24), (k_, j_, .22, 17), (k_, j_, .46, 15), (k_, j_, .72, 13), (j_, t_, .16, 12), (j_, t_, .36, 11), (j_, t_, .56, 9), (c_, k_, .7, 13)): v = m(a, b, f); r = 21-6*f if a is k_ else 14-5*f; n_ = o_*.9+up*(.75 if f == 0 or a is c_ else .28); n_ /= np.linalg.norm(n_); s.path([tuple(v+n_*r*.5), tuple(v+n_*(r+w))], (8, 1.2), 4)
            for a, b, f in ((k_, j_, .34), (k_, j_, .66), (j_, t_, .3)): v = m(a, b, f); ax = (b-a)/np.linalg.norm(b-a); u = np.cross(ax, [0, 1., 0]); u /= np.linalg.norm(u); w = np.cross(ax, u); r = (20 if a is k_ else 14)-3*f; s.path([tuple(v+(u*np.cos(e)+w*np.sin(e))*r) for e in np.linspace(0, 6.3, 14)], 3.4, 4)
            s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append((nm, s, .05))
    return out


BUILD3 = dict(kappa=kappa, dorotabo=dorotabo, gama=gama, ushioni=ushioni)
def build(n, d):
    from mob_shape import trim
    return BUILD3[n](d, trim)
