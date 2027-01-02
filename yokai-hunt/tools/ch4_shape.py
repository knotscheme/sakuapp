"""四章の妖怪の形：一反木綿・糸繰り人形・土蜘蛛・絡新婦。ch3_shape.py と同じ単位と作り方。"""
from sculpt import *
from ch3_shape import rough
A = np.array
CH4 = dict(momen=dict(CX=400, SY=240, BX=348, H=1.9/1024, tris=9500, rough=.95),
           ningyo=dict(CX=400, SY=262, BX=368, H=1.18/980, tris=11500, rough=.82),
           tsuchigumo=dict(CX=365, SY=360, BX=338, H=3.2/640, tris=16800, tex=2048, rough=.92),
           jorogumo=dict(CX=363, SY=330, BX=328, H=3.0/545, tris=15500, tex=2048, rough=.8))
# 脚：付け根, 膝, 脛の先, 足先（左。右は裏返し）
TSU = [((105, -150, 170), (165, -185, 245), (185, -222, 95), (155, -250, 2)), ((130, -60, 170), (235, -70, 262), (290, -78, 110), (308, -82, 2)), ((130, 40, 170), (235, 60, 262), (290, 88, 110), (308, 104, 2)), ((110, 130, 175), (195, 165, 250), (245, 228, 100), (270, 262, 2))]
JOR = [((55, -45, 185), (150, -110, 262), (205, -190, 112), (190, -225, 2)), ((65, -10, 180), (205, -70, 280), (285, -120, 125), (305, -140, 2)), ((65, 30, 180), (210, 75, 285), (290, 125, 125), (310, 145, 2)), ((55, 62, 185), (170, 165, 262), (225, 265, 115), (225, 310, 2))]
un = lambda v: v/(np.linalg.norm(v)+1e-9)


def field(P, m, h):
    P = A(P, float); return Field(P.min(0)-m, P.max(0)+m, h)


def fibo(n, seed, lo=-1.):
    g = np.random.default_rng(seed); i = np.arange(n)+.5; z = 1-(1-lo)*i/n; r = np.sqrt(np.maximum(0, 1-z*z)); a = i*2.39996; v = np.stack([r*np.cos(a), r*np.sin(a), z], 1)+g.normal(size=(n, 3))*.09
    return v/np.linalg.norm(v, axis=1)[:, None]


def boulder(s, c, r, n, seed, k=4, bottom=None):
    """岩を寄せた甲：面を持つ石が、溝を挟んで噛み合う"""
    c, r = A(c, float), A(r, float); D = fibo(n, seed, -.35); g = np.random.default_rng(seed+1); off = g.uniform(-9, 7, n); R0 = r.mean()
    def fn(x, y, z):
        p = [x-c[0], y-c[1], z-c[2]]; q = [p[i]/r[i] for i in range(3)]; l = np.sqrt(sum(v*v for v in q))+1e-6; k1 = np.sqrt(sum((p[i]/r[i]**2)**2 for i in range(3)))+1e-9; d = l*(l-1)/k1
        a = np.full(np.broadcast(*q).shape, 9., np.float32); b = a.copy(); h = a*0; w = a*0
        for i, v in enumerate(D):
            e = np.sqrt(sum((q[j]/l-v[j])**2 for j in range(3))); t = e < a; b = np.where(t, a, np.minimum(b, e)); h = np.where(t, off[i], h); w = np.where(t, (sum(q[j]*v[j] for j in range(3))-1)*R0, w); a = np.where(t, e, a)
        f = .52*(w+14)+.48*d; gr = np.clip(1-(b-a)/.075, 0, 1)
        d = f-h+15*gr*gr
        if bottom is not None: t = np.arctan2(p[1], p[0]); d = np.maximum(d, bottom+9*np.sin(t*7)+7*np.sin(t*13+1)-z)
        return d*.8
    s._put(fn, c-r-16, c+r+16, k)


def on(c, r, x=None, y=None, z=None, sg=1):
    """楕円体の表の点"""
    c, r = A(c, float), A(r, float); v = [x, y, z]; i = v.index(None); q = sum(((v[j]-c[j])/r[j])**2 for j in range(3) if j != i); v[i] = c[i]+sg*r[i]*np.sqrt(max(0, 1-q)); return A(v, float)


def tsuchigumo(d, trim, h=3.0):
    n = 'tsuchigumo'; out = []; C, R = (0, 20, 322), (206, 246, 178); from mob_shape import tube, join; g = np.random.default_rng(5)
    s = Field((-235, -262, 175), (235, 300, 525), h); boulder(s, C, R, 58, 3, bottom=212); boulder(s, (0, -150, 372), (128, 92, 92), 22, 8, 10, bottom=318)      # 甲と、額にかぶさる庇
    co = [on(C, R, x=x, z=z, sg=-1) for x, z in ((-119, 430), (-150, 374), (80, 442), (122, 372), (150, 392))]+[on(C, R, y=y, z=z, sg=q) for q in (1, -1) for y, z in ((-55, 350), (-20, 366), (47, 391), (88, 372), (150, 398))]+[on(C, R, x=x, z=z) for x, z in ((-96, 402), (-120, 352), (104, 396), (92, 440))]
    for i, p in enumerate(co): nr = un((p-A(C))/A(R)**2); t = un(np.cross(nr, [0, 1, .2])); a = i*1.7; u = un(np.cross(nr, t)); ax = t*np.cos(a)*.4+u; ax = un(ax); s.path([tuple(p+nr*3-ax*20), tuple(p+nr*7-ax*8), tuple(p+nr*7+ax*8), tuple(p+nr*3+ax*20)], (6, 12.5, 12.5, 6), 4)
    out.append(('Shell', rough(s, ((40, 4.), (14, 2.2)), 1), .27))
    s = Field((-190, -250, 105), (190, 250, 330), h); E = s.ell; E((0, 10, 226), (166, 214, 92), 10, mir=False); E((0, -130, 200), (118, 84, 72), 24, mir=False)      # 腹の下
    for i, l in enumerate(TSU): x, y, z = l[0]; s.ell((x-8, y, z+22), (46, 44, 40), 12)
    for i in range(5): s.path([(-120+i*4, -70+i*52, 172), (0, -78+i*52, 138), (120-i*4, -70+i*52, 172)], (9, 12, 9), 10)
    out.append(('Belly', rough(s, ((30, 3.), (12, 1.6)), 2), .08))
    s = Field((-125, -360, 170), (125, -130, 365), 2.2); E = s.ell; E((0, -245, 268), (100, 84, 74), 8, mir=False); E((0, -276, 306), (62, 48, 34), 14, mir=False); E((58, -262, 252), (42, 48, 44), 14); E((0, -300, 262), (46, 26, 40), 12, mir=False); s.path([(0, -230, 270), (0, -160, 280)], (86, 104), 16)
    for x, z in ((26, 304), (64, 292)): s.path([(x-20, -308+x*.35, z+16), (x+16, -302+x*.35, z+17)], (8, 7), 7, mir=True)      # 眼の上の縁
    s.path([(0, -330, 300), (0, -318, 230)], (5, 9), 9); out.append(('Head', rough(s, ((26, 2.4), (10, 1.6)), 3), .09)); hs = s
    ey = []      # 八つの眼。頭の面から外へ押し出して置く
    for x, z, r in ((29, 251, 11), (53, 267, 8.5), (59, 289, 5.5), (14, 232, 5.2), (36, 230, 5.2)):
        for sg in (1, -1):
            ys = np.arange(-352, -170, 1.); v = ndi.map_coordinates(hs.f, [np.full(len(ys), (sg*x-hs.lo[0])/hs.h), (ys-hs.lo[1])/hs.h, np.full(len(ys), (z-hs.lo[2])/hs.h)], order=1); y = ys[np.argmax(v < 0)]; ey.append((sg*x, y+r*.42, z, r))
    f = Field((-110, -360, 235), (110, -170, 322), 1.7); [f.ell((x, y, z), (r, r, r), 1, mir=False) for x, y, z, r in ey]; out.append(('Eyes', f, .035))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 牙
        s = Field((min(sg*4, sg*66), -362, 88), (max(sg*4, sg*66), -235, 262), 1.9); s.path([(sg*30, -286, 236), (sg*36, -318, 206), (sg*33, -326, 172)], (25, 28, 19), 6); s.path([(sg*33, -326, 172), (sg*34, -332, 140), (sg*20, -324, 106)], (14, 10, 2), 4); out.append(('Fang'+k, rough(s, ((14, 1.4),), 4), .022))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 触肢
        P = [(66, -262, 212), (92, -300, 208), (94, -318, 150), (72, -326, 92)]; P = [(sg*x, y, z) for x, y, z in P]; s = field(P, 34, 2.); s.path(P, (21, 20, 14, 5), 4); s.ell(P[1], (20, 21, 20), 4, mir=False); out.append(('Palp'+k, s, .018))
    for i, L in enumerate(TSU):
        for sg, k in ((1, 'L'), (-1, 'R')):
            a, b, c, e = [A(p, float)*[sg, 1, 1] for p in L]; s = field([a, b, c, e], 46, 2.4); m = lambda p, q, t: tuple(p+(q-p)*t); up = A([0, 0, 1.])
            s.path([tuple(a+up*14), m(a, b, .45), m(a, b, .9)], (33, 38, 31), 7); s.ell(tuple(b), (30, 31, 29), 5, mir=False); s.path([m(b, c, .1), m(b, c, .42), m(b, c, .9)], (29, 32, 23), 6); s.ell(m(b, c, .5), (33, 33, 7), 4, mir=False)
            s.ell(tuple(c), (24, 25, 22), 4, mir=False); s.path([m(c, e, .06), m(c, e, .5), m(c, e, .84)], (22, 20, 15), 5); fw = un((e-c)*[1, 1, 0]); t = e*[1, 1, 0]
            for o in (-.55, 0, .55): q = A([fw[0]*np.cos(o)-fw[1]*np.sin(o), fw[0]*np.sin(o)+fw[1]*np.cos(o), 0]); s.path([tuple(t+up*17), tuple(t+q*20+up*14), tuple(t+q*42+up*2)], (13, 9, 1.6), 3)
            for p, q, w0, nn in ((a, b, 34, 9), (b, c, 28, 15), (c, e, 19, 11)):      # 剛毛
                ax = un(q-p); u = un(np.cross(ax, [.3, 1., .2])); w = np.cross(ax, u)
                for j in range(nn): t_ = .14+.76*j/nn; an = g.uniform(0, 6.28); dr = u*np.cos(an)+w*np.sin(an); v = p+(q-p)*t_+dr*(w0-6); s.path([tuple(v), tuple(v+dr*15+ax*13)], (4.6, 1.2), 2)
            s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append((f'Leg{i+1}{k}', rough(s, ((22, 2.),), 6+i), .053))
    o = []      # 甲を這う根。先は宙へ跳ねる
    for j in range(9):
        a0 = j*.7+.3+g.uniform(-.2, .2); el = g.uniform(.25, 1.0); P = []; a = a0
        for q in range(8): e_ = el+q*.10*(1 if el < .6 else -1)*(.6+.4*(j % 2)); a += .19*(-1)**j+g.uniform(-.08, .08); v = A([np.cos(a)*np.cos(e_), np.sin(a)*np.cos(e_), np.sin(e_)]); P.append(A(C)+v*A(R)*(1.0+(.0 if q < 6 else .07*(q-5))))
        P = [p for p in P if p[2] > 222]
        if len(P) > 4: w = 10.5-j % 3*2; o.append(tube([tuple(p) for p in P], (w, w*1.15, w*.8, 1.2), (w, w*1.05, w*.8, 1.2), (.1, .2, 1), 6, 17)); v = P[len(P)//2]; nr = un((v-A(C))/A(R)**2); t = un(np.cross(nr, un(P[-1]-P[0]))); o.append(tube([tuple(v), tuple(v+t*26+nr*3), tuple(v+t*44+nr*16)], (w*.7, w*.5, 1), (w*.7, w*.5, 1), (.1, .2, 1), 5, 8))
    out.append(('Roots', join(o), None)); return out


def ball(s, c, r, seed, k=3):
    """糸を幾重にも巻いた玉"""
    c, r = A(c, float), A(r, float); g = np.random.default_rng(seed); B = [(un(g.normal(size=3)), g.uniform(-.55, .55), g.uniform(.11, .2)) for _ in range(34)]
    def fn(x, y, z):
        p = [x-c[0], y-c[1], z-c[2]]; q = [p[i]/r[i] for i in range(3)]; l = np.sqrt(sum(v*v for v in q))+1e-6; k1 = np.sqrt(sum((p[i]/r[i]**2)**2 for i in range(3)))+1e-9; d = l*(l-1)/k1; h = np.zeros(np.broadcast(*q).shape, np.float32)
        for i, (v, o, w) in enumerate(B): t = (sum(q[j]*v[j] for j in range(3))/l-o)/w; m = np.abs(t) < 1; h = np.where(m, (i % 7)*1.1+2.4*np.sqrt(np.maximum(0, 1-t*t))+1.5*np.abs(np.cos(t*7.5)), h)
        return (d-h+4)*.85
    s._put(fn, c-r-14, c+r+14, k)


def jorogumo(d, trim, h=2.4):
    n = 'jorogumo'; out = []; from mob_shape import tube, join; g = np.random.default_rng(11)
    s = Field((-118, -192, 110), (118, 100, 468), 2.1); E = s.ell; P = s.path
    E((0, 10, 182), (70, 88, 50), 10, mir=False); E((0, -34, 226), (54, 52, 54), 26, mir=False)      # 糸に埋もれた腰
    s.path([(0, -36, 250), (0, -66, 302), (0, -104, 346), (0, -134, 388)], (45, 39, 47, 52), 16); E((0, -128, 392), (62, 46, 44), 14, mir=False); P([(26, -140, 424), (92, -152, 424)], (22, 23), 14, mir=True)
    P([(0, -150, 424), (0, -186, 440), (0, -212, 456)], (30, 24, 25), 12)
    for i in range(7):      # 肋骨。皮の下に浮く
        z = 398-i*13; y = -132+i*9; w = 58-i*2.2; s.path([(8, y-46+i*1.3, z-7), (w*.66, y-38+i*1.2, z-1), (w, y-6, z+7), (w*.8, y+26, z+12)], (3.4, 5., 4.4, 3), 5, mir=True)
    for i in range(12): t = i/11; s.ell((0, -96+76*t if i > 0 else -96, 436-150*t-34*np.sin(t*3.1)*0), (8, 9, 6), 6, mir=False)
    s.path([(10, -190, 422), (58, -184, 428), (94, -160, 430)], (5, 6, 5), 6, mir=True)      # 鎖骨
    for i, (z, y, rx, ry, tl) in enumerate(((388, -131, 63, 54, .10), (371, -122, 60, 52, -.14), (354, -112, 56, 49, .08), (246, -44, 58, 56, .1), (231, -36, 63, 60, -.12), (216, -28, 68, 66, .06))):      # 胸と腰に巻いた、生成りの糸
        s.path([(rx*np.cos(a), y+ry*np.sin(a), z+tl*70*np.cos(a)) for a in np.linspace(0, 6.3, 26)], 6.6, 3)
    out.append(('Body', trim(rough(s, ((20, 1.6), (9, .8)), 1), n, d, ('side',), 9.), .15))
    s = Field((-62, -325, 395), (62, -192, 562), 1.6); E = s.ell; E((0, -250, 498), (45, 53, 50), 6, mir=False); s.path([(0, -272, 462), (0, -284, 432), (0, -280, 412)], (33, 25, 14), 10); s.path([(25, -262, 462), (22, -276, 434)], (13, 9), 8, mir=True); s.path([(0, -236, 470), (0, -212, 452)], (30, 25), 12)
    s.path([(16, -286, 452), (17, -291, 432), (0, -297, 418)], (10, 8, 9), 7, mir=True); s.path([(0, -286, 418), (0, -292, 414)], (13, 9), 6); E((0, -310, 437), (7.5, 20, 12), 3, mir=False, sub=True)      # 開いた口
    for i in range(11): z = 470+i*7.4; tl = .32*(-1)**i; q = np.sqrt(max(.05, 1-((z-498)/52)**2)); s.path([((46*q+1.5)*np.cos(a), -250+(54*q+1.5)*np.sin(a), z+tl*22*np.cos(a)) for a in np.linspace(0, 6.3, 26)], 5.4, 2)      # 目を覆う布
    s.f = np.minimum(s.f, 30); out.append(('Head', trim(s, n, d, ('side',), 6.), .08))
    s = Field((-178, -4, 72), (178, 332, 408), h); ball(s, (0, 165, 240), (143, 146, 138), 4); s.path([(0, 20, 196), (0, 70, 214)], (62, 92), 24); out.append(('Abdomen', s, .16))
    o = []      # 糸玉に刺さった、折れた機の木
    def beam(p, q, w, t):
        p, q = A(p, float), A(q, float); ax = un(q-p); u = un(np.cross(ax, [.2, .9, .3])); v = np.cross(ax, u); V = []; F = []
        for i, k in enumerate(np.linspace(0, 1, 5)): c = p+(q-p)*k; V += [c+u*(a*w)+v*(b*t)+ax*(g.uniform(-9, 9) if i == 4 else 0) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for i in range(4):
            for j in range(4): a, b = i*4+j, i*4+(j+1) % 4; F += [(a, b, b+4), (a, b+4, a+4)]
        F += [(0, 2, 1), (0, 3, 2), (16, 17, 18), (16, 18, 19)]; V, F = A(V), A(F, np.int32); from mob_shape import vol; return V, F if vol(V, F) > 0 else F[:, ::-1]
    BM = [((70, 130, 330), (158, 100, 430), 13, 7), ((-70, 130, 330), (-150, 104, 436), 13, 7), ((86, 210, 330), (196, 262, 412), 14, 8), ((-84, 214, 322), (-190, 270, 398), 14, 8), ((30, 250, 300), (62, 356, 386), 14, 8), ((-110, 200, 240), (-196, 236, 262), 22, 8), ((40, 260, 230), (70, 338, 226), 24, 8), ((-30, 100, 360), (-46, 86, 452), 12, 7), ((-20, 260, 180), (-52, 330, 150), 14, 7)]
    for b in BM: o.append(beam(*b))
    out.append(('Beams', join(o), None)); o = []
    for a, b in ((0, 2), (1, 3), (2, 4), (1, 7), (7, 0), (4, 6)): p, q = A(BM[a][1], float), A(BM[b][1], float); m = (p+q)/2-[0, 0, 34]; o.append(tube([tuple(p-[0, 0, 10]), tuple(m), tuple(q-[0, 0, 14])], (1.5, 1.5, 1.5), (1.5, 1.5, 1.5), (.2, .1, 1), 4, 10))      # 渡した糸
    for i in range(12): a = i*2.4; p = A([120*np.cos(a), 165+120*np.sin(a), 165]); o.append(tube([tuple(p), tuple(p+[6, 4, -46]), tuple(p+[-4, 8, -88-i % 4*16])], (2, 1.7, .8), (2, 1.7, .8), (1, .2, .1), 4, 8))
    out.append(('Threads', join(o), None))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 長過ぎる腕と、糸を引く指
        p = lambda *v: (sg*v[0], v[1], v[2]); s = Field((min(sg*24, sg*160), -300, 4), (max(sg*24, sg*160), -108, 456), 1.8)
        s.path([p(90, -152, 424), p(104, -146, 392), p(113, -136, 330), p(120, -130, 268)], (22, 19, 13, 12.5), 6); s.ell(p(121, -126, 262), (14, 15, 15), 5, mir=False); s.path([p(120, -132, 258), p(108, -160, 218), p(88, -196, 166), p(76, -216, 144)], (14, 14.5, 9.5, 8.5), 6); s.path([p(114, -150, 236), p(92, -194, 172)], (6, 4), 5)
        s.path([p(76, -217, 142), p(74, -229, 118)], (11, 15), 6)
        for i, (x, y, l) in enumerate(((60, -222, 70), (68, -238, 92), (78, -242, 98), (88, -238, 88))): b_ = A([x, y, 112.]); s.path([p(74, -230, 124), p(*b_), p(*(b_+[(i-1.5)*5, -15, -l*.42])), p(*(b_+[(i-1.5)*7, -10, -l*.74])), p(*(b_+[(i-1.5)*7, 6, -l]))], (10, 6.6, 6., 4.8, 1.2), 3)
        s.path([p(68, -222, 126), p(48, -232, 102), p(42, -246, 74), p(46, -252, 54)], (8, 6.4, 5.4, 1.2), 3); out.append(('Arm'+k, rough(s, ((14, .8),), 7), .075))
    o = []      # 右肩に残った、藍の袖
    s = Field((-172, -236, 96), (-40, -84, 452), 2.0); an = np.linspace(0, 6.283, 2)
    def sl(x, y, z):
        t = np.clip((440-z)/320, 0, 1); cx, cy = -(94+30*t), -150+10*np.sin(t*3)-14*t; rx, ry = 27+17*t, 30+22*t; a = np.arctan2(y-cy, x-cx); rr = np.hypot((x-cx)/rx, (y-cy)/ry); f = 1+.07*np.sin(5*a+z*.02)+.05*np.sin(9*a+1); d_ = np.abs((rr-f)*np.minimum(rx, ry))-2.6
        hem = 128+34*np.sin(a*2+.6)+13*np.sin(a*7)+8*np.sin(a*17+2); return np.maximum(np.maximum(d_, hem-z), z-440+.35*np.abs(x-cx))*.8
    s._put(sl, (-168, -232, 100), (-44, -88, 446), 2); out.append(('Sleeve', s, .07))
    for i, L in enumerate(JOR):
        for sg, k in ((1, 'L'), (-1, 'R')):
            a, b, c, e = [A(p, float)*[sg, 1, 1] for p in L]; s = field([a, b, c, e], 26, 2.); m = lambda p, q, t: tuple(p+(q-p)*t)
            s.path([tuple(a), m(a, b, .3), m(a, b, .92)], (15, 14, 10.5), 5); s.ell(tuple(b), (13, 13, 12.5), 4, mir=False); s.path([m(b, c, .06), m(b, c, .4), m(b, c, .94)], (11.5, 10.5, 8), 4); s.ell(tuple(c), (10.5, 10.5, 10), 3, mir=False); s.path([m(c, e, .05), m(c, e, .5), tuple(e+[0, 0, 1])], (9, 6.8, 1.6), 3); s.ell(tuple(a), (24, 24, 22), 6, mir=False)
            ax = un(b-a); s.path([m(a, b, .12), m(a, b, .16)], (18, 18), 3); s.path([m(b, c, .16), m(b, c, .19)], (13.5, 13.5), 3); s.path([m(c, e, .1), m(c, e, .13)], (11.5, 11.5), 3); out.append((f'Leg{i+1}{k}', s, .037))
    o = []      # 髪：布の下から、胸と背へ流れる
    for i in range(54):
        a = g.uniform(-2.5, 2.5); fr = abs(a) < 1.5; sx = np.sin(a); b_ = A([44*sx, -250-46*np.cos(a), g.uniform(462, 482)]); l = g.uniform(80, 170) if fr else g.uniform(60, 150)
        if fr and abs(sx) < .55: continue
        e_ = b_+(A([12*np.sign(sx)+g.uniform(-9, 9), 8+g.uniform(-14, 14), -l]) if fr else A([g.uniform(-14, 14)+20*sx, l*.62, -l*.72])); m_ = (b_+e_)/2+(A([9*np.sign(sx), -7, 0]) if fr else A([0, 8, 22])); w = g.uniform(2.4, 5); o.append(tube([tuple(b_), tuple(m_), tuple(e_)], (w, w*.8, .5), (1.6, 1.4, .5), (0, 1, .2) if fr else (1, .2, 0), 5, 9))
    out.append(('Hair', join(o), None)); return out


def momen(d, trim, h=3.0):
    n = 'momen'; out = []; from mob_shape import tube, join; g = np.random.default_rng(3)
    Z = [(100, 13, 15, 78, 40), (130, 13, 17, 83, 42), (200, 13, 27, 78, 37), (300, -18, 15, 80, 34), (400, -24, -40, 79, 30), (500, -4, -35, 78, 31), (600, 2, -10, 78, 32), (720, 0, 12, 84, 42), (770, 0, 18, 78, 44)]; q_ = A(Z, float)
    s = Field((-125, -98, 40), (125, 90, 800), h)
    def body(x, y, z):      # 中が空の、一反の布。裾は裂けている
        v = [pchip(q_[:, 0], q_[:, i])(np.clip(z, 100, 770)) for i in (1, 2, 3, 4)]; u, w = (x-v[0])/v[2], (y-v[1])/v[3]; a = np.arctan2(w, u); e = (np.abs(u)**2.6+np.abs(w)**2.2)**(1/2.4); f = 1+.05*np.sin(7*a+z*.013)+.035*np.sin(12*a-z*.021); dn = np.clip((620-z)/520, 0, 1)
        dd = (e-f)*np.minimum(v[2], v[3]); dd = np.maximum(dd, -(dd+6.)*np.clip((190-z)/30, 0, 1)-6*(1-np.clip((190-z)/30, 0, 1))-30*(z > 190)); hem = 92+32*np.sin(a*3+.5)*dn+18*np.sin(a*8+1)+9*np.sin(a*19); return np.maximum(np.maximum(dd, hem-z), z-770)*.7
    s._put(body, (-112, -80, 45), (112, 75, 772), 3); out.append(('Body', rough(s, ((60, 1.6),), 1), .36))
    s = Field((-140, -84, 680), (140, 116, 860), 2.6)
    for i, (z, rx, ry, w) in enumerate(((742, 116, 74, 20), (770, 108, 72, 19), (796, 96, 70, 18), (818, 82, 68, 14))): s.path([(rx*np.sin(a), 20-ry*np.cos(a), z+(-26 if i < 2 else -12)*np.cos(a)*(1-abs(np.sin(a)))+5*np.sin(3*a+i)) for a in np.linspace(0, 6.283, 72)], w, 6)
    s.ell((0, 22, 776), (92, 60, 44), 10, mir=False); out.append(('Cape', s, .13))
    s = Field((-112, -118, 772), (112, 100, 1036), 2.4); E = s.ell; E((0, -6, 902), (91, 86, 86), 10, mir=False); E((0, 4, 956), (64, 68, 60), 18, mir=False); s.path([(0, 14, 830), (0, 0, 900)], (76, 86), 16); E((0, -44, 966), (58, 42, 30), 16, mir=False)
    E((0, -112, 882), (62, 78, 76), 6, mir=False, sub=True)      # 顔の穴
    hy = lambda x, z: -6-86*np.sqrt(np.maximum(.02, 1-(x/91)**2-((z-902)/86)**2)); s.path([(60*np.sin(a), hy(60*np.sin(a), 882+72*np.cos(a))+3, 882+72*np.cos(a)) for a in np.linspace(0, 6.283, 60)], 7, 6)
    for a, b in (((-30, -20, 1010), (-84, 0, 880)), ((40, 10, 1005), (92, 10, 870)), ((10, 60, 1000), (30, 84, 860))): s.path([a, b], (7, 9), 12)
    out.append(('Hood', rough(s, ((44, 2.),), 3), .19))
    s = Field((-78, -70, 790), (78, 30, 985), 2.4); s.ell((0, -10, 886), (62, 36, 84), 6, mir=False); s.ell((0, -40, 866), (34, 18, 50), 14, mir=False); s.ell((27, -52, 898), (13, 15, 17), 5, sub=True); out.append(('Face', s, .05))
    for sg, k in ((1, 'L'), (-1, 'R')):
        P = [(sg*92, 40, 780), (sg*112, 52, 720), (sg*124, 62, 640), (sg*136, 72, 560), (sg*140, 84, 500)]; s = field(P, 60, 2.6); s.path(P, (26, 27, 28, 31, 28), 8)
        def cut(x, y, z): a = np.arctan2(y-80, x-sg*138); return (524+26*np.sin(a*2+sg)+15*np.sin(a*5)+7*np.sin(a*11)-z)
        s.f = np.maximum(s.f, cut(*[c.astype(np.float32) for c in np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True)])*.7); out.append(('Sleeve'+k, rough(s, ((50, 2.),), 4), .10))
    o = []
    for i in range(26): a = i*2.4; p = A([13+72*np.cos(a), 16+34*np.sin(a), 118]); l = g.uniform(40, 92); o.append(tube([tuple(p), tuple(p+[g.uniform(-9, 9), 8, -l*.5]), tuple(p+[g.uniform(-18, 18), 20, -l])], (g.uniform(2, 5), 2, .6), (1.4, 1.2, .5), (0, 1, .1), 4, 7))
    for i in range(6): o.append(tube([(10+i*4, 30, 120), (14+i*9, 40, 50), (30+i*11, 60, 12), (70+i*16, 70+i*5, 6)], (3.2, 2.6, 2, .8), (2.6, 2.2, 1.8, .7), (0, 1, .2), 5, 14))
    for sg in (1, -1):
        for i in range(8): p = A([sg*138+20*np.cos(i*2.4), 82+18*np.sin(i*2.4), 520]); o.append(tube([tuple(p), tuple(p+[sg*3, 4, -34]), tuple(p+[sg*8, 8, -62-i*4])], (3., 2, .6), (1.4, 1.2, .5), (0, 1, .1), 4, 6))
    out.append(('Fray', join(o), None)); o = []
    for p, q in (((104, -14, 800), (136, -34, 836)), ((-104, -14, 800), (-140, -30, 838)), ((-40, -62, 520), (-66, -92, 540)), ((60, -40, 220), (96, -66, 246)), ((40, 70, 640), (58, 104, 664))):      # 待ち針
        o.append(tube([p, q], (2.4, 2.4), (2.4, 2.4), (.1, .2, 1), 6, 3)); f = Field(A(q)-9, A(q)+9, 1.6); f.ell(q, (6, 6, 6), 1, mir=False); o.append(tuple(clean(*f.mesh(.5), 10)))
    out.append(('Pins', join(o), None)); return out


def ningyo(d, trim, h=2.0):
    n = 'ningyo'; out = []; from mob_shape import tube, join; g = np.random.default_rng(9)
    s = Field((-112, -138, 770), (112, 88, 1000), h); s.ell((0, -26, 888), (89, 95, 98), 8, mir=False); s.path([(0, -30, 850), (0, -34, 806)], (70, 42), 20); s.path([(0, -8, 800), (0, -4, 782)], (28, 26), 6); out.append(('Head', trim(s, n, d, ('front',), 4.), .10))
    s = Field((-88, -142, 775), (88, -40, 985), 1.8); s.ell((0, -38, 868), (79, 92, 92), 6, mir=False); s.ell((0, -20, 872), (76, 88, 96), 4, mir=False, sub=True)      # 割れた白塗りの面
    s.ell((0, -124, 868), (8, 12, 12), 9, mir=False); s.ell((30, -128, 890), (17, 9, 9), 6, sub=True); pass
    for P in ([(6, -150, 950), (18, -134, 912), (8, -134, 884), (34, -128, 850)], [(-90, -90, 930), (-50, -118, 916), (-34, -124, 930)], [(70, -96, 826), (40, -116, 820)]): f = Field((-90, -160, 770), (90, -30, 990), 1.8); [s.cap(a, b, 3.2, 2.2, 1.5, mir=False, sub=True) for a, b in zip(P[:-1], P[1:])]
    s.ell((-70, -80, 946), (28, 50, 24), 3, mir=False, sub=True); s.ell((74, -80, 938), (20, 50, 20), 3, mir=False, sub=True); s.ell((60, -100, 800), (22, 40, 18), 3, mir=False, sub=True); out.append(('Mask', s, .09))
    s = Field((-134, -132, 388), (134, 104, 800), 2.4)
    s.loft([(0, -18, 756, 58, 50), (0, -20, 730, 92, 62), (0, -22, 680, 97, 76), (0, -20, 610, 96, 80), (0, -18, 552, 92, 76)], 6, p=2.5, fold=2.4, nf=9, seed=2); s.loft([(0, -18, 556, 92, 76), (0, -16, 480, 112, 90), (0, -14, 404, 126, 101)], 5, p=2.4, jag=34, fold=5, nf=11, seed=4)
    s.path([(94*np.cos(a), -19+79*np.sin(a), 545) for a in np.linspace(0, 6.3, 28)], 11, 4); s.ell((4, -101, 545), (17, 11, 14), 5, mir=False); s.path([(0, -104, 540), (-14, -110, 500), (-18, -108, 462)], (8, 9, 7), 3); s.path([(6, -104, 540), (20, -110, 508), (26, -110, 474)], (8, 9, 7), 3)
    s.path([(46, -58, 760), (22, -92, 690), (-22, -98, 600), (-34, -98, 556)], (9, 10, 10, 9), 5); s.path([(-46, -58, 760), (-24, -90, 700), (-2, -98, 660)], (9, 10, 9), 5); s.ell((0, -104, 742), (24, 34, 46), 6, mir=False, sub=True); s.path([(0, -10, 700), (0, -8, 790)], (30, 22), 8); out.append(('Body', s, .26))
    s = Field((-110, -110, 300), (110, 90, 430), 2.2); s.loft([(46, -10, 424, 52, 70), (56, -8, 370, 53, 62), (60, -6, 316, 54, 60)], 5, jag=24, fold=3, nf=8, seed=6); out.append(('Shorts', s, .06))
    def seg(P, r, k=3, m=10):
        s = field(P, max(r)+m, 1.7); s.path(P, r, k); return s
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = lambda *v: (sg*v[0], v[1], v[2]); sh, el, wr = A(p(112, 0, 700)), A(p(193, 13, 575)), A(p(263, -54, 460)); m = lambda a, b, t: tuple(a+(b-a)*t)
        s = seg([m(sh, el, .02), m(sh, el, .5), m(sh, el, .84)], (24, 23, 19)); s.ell(tuple(sh), (25, 25, 25), 3, mir=False); s.ell(tuple(el), (19, 19, 19), 1, mir=False); out.append(('UpArm'+k, s, .035))
        s = seg([m(el, wr, .12), m(el, wr, .4), m(el, wr, .9)], (18, 21, 15)); s.path([m(el, wr, .82), m(el, wr, .86)], (18, 18), 2); s.ell(tuple(wr), (13.5, 13.5, 13.5), 1, mir=False); out.append(('LoArm'+k, s, .03))
        s = Field((min(sg*225, sg*330), -130, 290), (max(sg*225, sg*330), 10, 470), 1.6); ax = A([sg*.28, -.12, -.95]); s.path([tuple(wr+ax*8), tuple(wr+ax*48)], (15, 20), 5)
        for i in range(4): b_ = wr+ax*50+A([sg*(i-1.5)*9, -(i-1.5)*5, 0]); L_ = (36, 42, 40, 32)[i]; s.path([tuple(b_), tuple(b_+ax*L_*.6+A([sg*(i-1.5)*3, -7, 0])), tuple(b_+ax*L_*1.6+A([-sg*4, -16, 0]))], (7.2, 6.6, 5), 2)
        b_ = wr+ax*22; s.path([tuple(b_), tuple(b_+A([-sg*24, -12, -20])), tuple(b_+A([-sg*30, -20, -52]))], (8, 7, 5), 3); out.append(('Hand'+k, s, .035))
        s = field([p(100, 0, 740), p(200, 14, 560)], 60, 2.2)      # 破れた袖
        a, b = A(p(98, -2, 716)), A(p(186, 12, 586)); D = b-a; Ln = np.linalg.norm(D); ax_ = D/Ln; u = un(np.cross(ax_, [0, 1., 0])); w = np.cross(ax_, u)
        def slv(x, y, z): q = [x-a[0], y-a[1], z-a[2]]; t = sum(q[i]*ax_[i] for i in range(3)); e, f = sum(q[i]*u[i] for i in range(3)), sum(q[i]*w[i] for i in range(3)); an = np.arctan2(f, e); r = 36+18*np.clip(t/Ln, 0, 1)+2.5*np.sin(6*an); return np.maximum(np.maximum(np.abs(np.hypot(e, f)-r)-3.4, -6-t), t-Ln-10-14*np.sin(3*an+sg)-8*np.sin(9*an))*.8
        s._put(slv, np.minimum(a, b)-54, np.maximum(a, b)+54, 2); out.append(('Cuff'+k, s, .04))
        s = seg([p(64, 0, 390), p(65, 2, 330), p(68, 4, 276)], (27, 30, 25)); s.ell(p(68, 4, 258), (24, 24, 24), 1, mir=False); out.append(('Thigh'+k, s, .025)); s = seg([p(69, 5, 238), p(71, 10, 180), p(74, 9, 92)], (26, 30, 19)); s.path([p(74, 9, 104), p(74, 9, 98)], (22, 22), 2); s.ell(p(75, 8, 74), (17, 17, 17), 1, mir=False); out.append(('Shin'+k, s, .035))
        s = Field((min(sg*36, sg*124), -124, 0), (max(sg*36, sg*124), 48, 84), 1.7); s.path([p(75, 14, 40), p(77, -40, 32), p(80, -78, 20)], (27, 25, 19), 8); s.path([p(75, 8, 60), p(75, 10, 40)], (19, 24), 6); [s.path([p(62+i*10, -78-(3-abs(i-1))*3, 15), p(61+i*11, -106-(3-i)*3, 11)], (9 if i else 12, 7 if i else 10), 3) for i in range(5)]; s.f = np.maximum(s.f, (1.-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append(('Foot'+k, s, .035))
    o = []
    for i in range(70): a = g.uniform(0, 6.283); e = g.uniform(.15, 1.3); v = A([np.cos(a)*np.cos(e), np.sin(a)*np.cos(e), np.sin(e)]); b_ = A([0, -24, 890])+v*[88, 94, 97]; t = un(A([v[0], v[1]*.6+(.5 if v[1] > 0 else -.15), -.7])+g.normal(size=3)*.25); l = g.uniform(26, 66); o.append(tube([tuple(b_), tuple(b_+v*10+t*l*.5), tuple(b_+v*7+t*l)], (3.6, 2.4, .5), (1.6, 1.3, .5), tuple(v), 5, 6)) if not (v[1] < -.55 and e < .75) else None
    out.append(('Hair', join(o), None)); o = []
    for x, y, z, l in ((0, -6, 984, 60), (112, 2, 724, 58), (-112, 2, 724, 90), (263, -48, 476, 46), (-263, -48, 476, 78), (92, 4, 262, -40), (-92, 4, 262, -56)):      # 切れ残った糸と、金具
        sg = np.sign(l); o.append(tube([(x, y, z), (x+6, y+2, z+l*.5), (x-3, y-3, z+l)], (3.2, 3, 2), (3.2, 3, 2), (1, .2, .1), 6, 7)); o.append(tube([(x+9*np.cos(a), y, z+3*sg+9*np.sin(a)) for a in np.linspace(0, 6, 9)], (2.4,)*9, (2.4,)*9, (.1, 1, .1), 5, 12))
    out.append(('Strings', join(o), None)); return out


BUILD4 = dict(momen=momen, ningyo=ningyo, tsuchigumo=tsuchigumo, jorogumo=jorogumo)
def build(n, d):
    from mob_shape import trim
    return BUILD4[n](d, trim)
