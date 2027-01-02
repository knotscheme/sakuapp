"""五章の妖怪の形：提灯お化け・三味線の付喪神・朧車・骨女。ch4_shape.py と同じ単位と作り方。"""
from sculpt import *
from ch3_shape import rough
from ch4_shape import field, un
A = np.array
CH5 = dict(chochin=dict(CX=393, SY=228, BX=374, H=1.62/700, tris=11500, rough=.85),
           shamisen=dict(CX=393, SY=250, BX=391, H=1.95/1028, tris=11500, rough=.7),
           oboro=dict(CX=318, SY=520, BX=276, H=2.7/677, tris=16500, tex=2048, rough=.8),
           honeonna=dict(CX=378, SY=380, BX=432, H=2.5/1035, tris=17500, tex=2048, rough=.85))
P_ = lambda sg: (lambda x, y, z: (sg*x, y, z))
grid = lambda s: np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)


def bone(s, a, b, r, R, k=5, tw=(0, 1., 0)):
    """骨：細い軸と、二つに分かれた両端のこぶ"""
    a, b = A(a, float), A(b, float); d = b-a; m = lambda t: tuple(a+d*t); s.path([m(0), m(.12), m(.32), m(.66), m(.88), m(1)], (R*.86, R*.9, r, r*.94, R*.82, R*.86), k)
    u = un(np.cross(un(d), tw))
    for e, q in ((a, un(d)), (b, -un(d))):
        for sg in (1, -1): s.ell(tuple(e+u*sg*R*.52+q*R*.18), (R*.72, R*.72, R*.72), 3, mir=False)


def hand(s, w, tips, rp=7., kn=6.2, th=None):
    """骨の手。w 手首, tips: 指ごとの (付け根, 指先)。節ごとに太る"""
    w = A(w, float)
    for b, e, bow in tips:
        b, e, bow = A(b, float), A(e, float), A(bow, float); s.path([tuple(w), tuple((w+b)/2), tuple(b)], (rp, rp*.62, rp*.8), 3)
        Q = [b+(e-b)*t+bow*np.sin(np.pi*t) for t in (0, .42, .74, 1)]
        for i in range(3): m = (Q[i]+Q[i+1])/2; s.path([tuple(Q[i]), tuple(m), tuple(Q[i+1])], (kn*(1-.12*i), kn*(.62-.08*i), kn*(.9-.12*i) if i < 2 else 1.1), 2)
    s.ell(tuple(w), (rp*1.5, rp*1.3, rp*1.2), 4, mir=False)


def fist(s, w, c, x_, r=13):
    """柄を握った骨の手。c 握りの中心, x_ 柄の向き"""
    c, w = A(c, float), A(w, float); w_ = w-c; w_ = un(w_-x_*(w_@x_)); v_ = np.cross(x_, w_); hand(s, w, []); s.path([tuple(w), tuple(c+w_*(r+4))], (11, 14), 5)
    for i in range(4): b = c+x_*(i-1.5)*13; s.path([tuple(c+w_*(r+4)+x_*(i-1.5)*9), tuple(b+w_*(r-1)+v_*(r+2)), tuple(b-w_*4+v_*(r+5)), tuple(b-w_*(r+4)+v_*5), tuple(b-w_*(r+1)-v_*8)], (6.6, 6.2, 5.8, 5.2, 4.2), 2)
    s.path([tuple(c+w_*(r+1)-x_*18), tuple(c-v_*(r+3)-x_*10), tuple(c-v_*(r+1)-w_*10+x_*6)], (6.6, 5.6, 4.6), 2)


def box(c, r, R=None):
    c, r = A(c, float), A(r, float); V = A([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)*r; V = (V if R is None else V @ A(R).T)+c
    return V, A([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)], np.int32)


def bar(P, w, t, up=(0, 0, 1.), br=0, seed=0):
    """四角い棒。P は折れ線。br: 先を折れて裂けた形にする"""
    from mob_shape import vol
    P = A(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; S = np.cross(T, A(up, float)); S /= np.linalg.norm(S, axis=1)[:, None]; U = np.cross(S, T); w = np.broadcast_to(w, len(P)); t = np.broadcast_to(t, len(P)); g = np.random.default_rng(seed); V = []; n = len(P)
    for i in range(n): V += [P[i]+S[i]*a*w[i]+U[i]*b*t[i]+(T[i]*g.uniform(-br, br) if br and i == n-1 else 0) for a, b in ((-1, -1), (0, -1), (1, -1), (1, 1), (0, 1), (-1, 1))]
    F = [(i*6+j, i*6+(j+1) % 6, (i+1)*6+(j+1) % 6) for i in range(n-1) for j in range(6)]+[(i*6+j, (i+1)*6+(j+1) % 6, (i+1)*6+j) for i in range(n-1) for j in range(6)]
    for o, r in ((0, 1), (6*(n-1), -1)): F += [(o, o+a, o+b)[::r] for a, b in ((2, 1), (3, 2), (4, 3), (5, 4))]
    V, F = A(V), A(F, np.int32); return V, F if vol(V, F) > 0 else F[:, ::-1]


def ring(c, R, r, ax=0, n=40, m=6, a0=0., a1=2*np.pi):
    """輪。ax: 軸の向き"""
    a = np.linspace(a0, a1, n); u, v = [i for i in range(3) if i != ax]; P = np.zeros((n, 3)); P[:, u] = np.cos(a)*R; P[:, v] = np.sin(a)*R; from mob_shape import tube
    e = [0, 0, 0]; e[ax] = 1.; return tube([tuple(p+A(c, float)) for p in P], (r,)*3, (r,)*3, e, m, n)


# ---------- 提灯お化け ----------
def chochin(d, trim, h=2.4):
    from mob_shape import tube, join
    out = []; g = np.random.default_rng(5); Z = (330, 358, 372, 400, 450, 510, 700, 750, 800, 826, 844); Rz = (62, 64, 84, 110, 130, 135, 135, 131, 111, 88, 66); CY = 5.
    tr = lambda t, n, a: a*(np.abs((t*n/np.pi) % 2-1)*2-1); jr = g.uniform(-1, 1, 40); jag = lambda t, a: a*np.interp(t, np.linspace(-np.pi, np.pi, 40), np.r_[jr[:-1], jr[0]])
    def shell(x, y, z):
        q = np.hypot(x, y-CY); t = np.arctan2(x, -(y-CY)); R = pchip(Z, Rz)(np.clip(z, 330, 844)).astype(np.float32)-2.6+3.8*np.sqrt(np.abs(np.sin(np.pi*(z-357)/27.))); dd = q-R; dd = np.maximum(dd, -(dd+6.4)); dd = np.maximum(dd, np.maximum(357-z, z-843))
        up = 549+54*np.cos(np.clip(t/1.62, -1, 1)*np.pi/2)+tr(t+.2, 13, 9)+jag(t, 9); lo = 540-58*np.cos(np.clip(t/1.62, -1, 1)*np.pi/2)+tr(t, 11, 8)+jag(-t, 8)
        dd = np.maximum(dd, -np.maximum(np.maximum(z-up, lo-z), (np.abs(t)-1.62)*110)*.7)      # 裂けた口
        ey = np.sqrt((x/70)**2+((z-690)/60)**2)-1+.10*tr(np.arctan2(z-690, x), 11, 1); dd = np.maximum(dd, -np.maximum(ey*50, y+20))      # 目の穴
        for sg in (1, -1): dd = np.maximum(dd, -np.maximum((np.sqrt(((y-10)/31)**2+((z-690)/44)**2)-1+.14*tr(np.arctan2(z-690, y-10), 9, 1))*30, 90-sg*x))      # 腕の出る裂け目
        for x0, z0, a, b, sy in ((-88, 792, 24, 17, -1), (74, 585, 20, 26, 1), (-76, 512, 26, 16, 1), (78, 445, 26, 18, 1)): dd = np.maximum(dd, -np.maximum((np.sqrt(((x-x0)/a)**2+((z-z0)/b)**2)-1+.2*tr(np.arctan2(z-z0, x-x0), 7, 1))*18, 20-sy*(y-CY)))
        return dd*.8
    s = Field((-146, -142, 350), (146, 152, 850), h); s._put(shell, (-142, -138, 354), (142, 148, 846), 1); out.append(('Shell', s, .50))
    s = Field((-76, -72, 316), (76, 84, 884), 2.2)      # 上下の黒い輪
    def caps(x, y, z): q = np.hypot(x, y-CY); a = np.maximum(np.abs(q-55)-7.5, np.abs(z-858)-17); b = np.maximum(np.abs(q-55)-7.5, np.abs(z-340)-18); c = np.maximum(q-60, np.abs(z-845)-3); e = np.maximum(q-60, np.abs(z-356)-3); return np.minimum(np.minimum(a, b), np.minimum(c, e))
    s._put(caps, (-66, -62, 320), (66, 74, 877), 2); s.ell((-26, -52, 878), (9, 16, 9), 2, mir=False, sub=True); s.ell((-22, -52, 322), (10, 16, 8), 2, mir=False, sub=True); out.append(('Caps', s, .06))
    s = Field((-92, -172, 612), (92, -40, 772), 2.); s.ell((0, -84, 690), (74, 50, 63), 6, mir=False); s.ell((0, -128, 690), (43, 40, 34), 7, mir=False, sub=True)      # 目のまわりの皺
    for r, w, y in ((1., 7.5, -128), (1.24, 6, -119), (1.44, 5, -108)): s.path([(46*r*np.cos(a), y+abs(np.cos(a))*12*r, 690+38*r*np.sin(a)) for a in np.linspace(0, 6.2832, 34)], w, 3)
    out.append(('Lid', s, .10)); s = Field((-52, -160, 638), (52, -56, 742), 2.); s.ell((0, -108, 690), (44, 43, 44), 1, mir=False); out.append(('Eye', s, .035))
    o = []; q = []      # 竹ひごの歯。上下で分ける
    for i, a in enumerate(np.linspace(-1.34, 1.34, 13)): l = (30, 52, 26, 60, 34, 46, 66, 30, 56, 40, 60, 28, 44)[i]; p = A([128*np.sin(a), CY-128*np.cos(a), 616-22*abs(a)]); o.append(tube([tuple(p), tuple(p+[0, 0, -l*.6]), tuple(p+[g.uniform(-4, 4), 0, -l-14])], (6.5, 6, 4.2), (2.8, 2.6, 2), (np.cos(a), np.sin(a), 0), 6, 5))
    for i, a in enumerate(np.linspace(-1.26, 1.26, 11)): l = (34, 48, 28, 56, 36, 30, 58, 34, 50, 30, 40)[i]; p = A([126*np.sin(a), CY-126*np.cos(a), 466+20*abs(a)]); q.append(tube([tuple(p), tuple(p+[0, 0, l*.6]), tuple(p+[g.uniform(-4, 4), 0, l+8])], (6.8, 6, 4), (2.8, 2.6, 2), (np.cos(a), np.sin(a), 0), 6, 5))
    o.append(ring((0, CY, 604), 125, 4, 2, 30, 5, -np.pi*.94, -np.pi*.06)); q.append(ring((0, CY, 476), 124, 4, 2, 30, 5, -np.pi*.94, -np.pi*.06)); out += [('TeethU', join(o), None), ('TeethD', join(q), None)]
    s = Field((-112, -108, 392), (112, 118, 446), 2.6); s.ell((0, CY, 412), (102, 102, 13), 1, mir=False); [s.ell((g.uniform(-70, 70), g.uniform(-70, 70), 424), (13, 13, 8), 3, mir=False) for _ in range(16)]; out.append(('Ember', s, .03))      # 底で燃え残る火
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*108, sg*325), -72, 268), (max(sg*108, sg*325), 66, 738), 1.9); bone(s, p(120, 8, 704), p(192, 38, 570), 11.5, 18); bone(s, p(194, 38, 562), p(262, -22, 440), 9, 14, tw=(.2, .4, 1)); s.path([p(204, 44, 548), p(238, 14, 486), p(258, -12, 446)], (5, 4.4, 5.5), 2)
        s.path([p(148, 18, 652), p(153, 20, 643)], (17, 17), 3); s.path([p(254, -15, 454), p(260, -20, 444)], (15, 15), 3)
        hand(s, p(268, -26, 424), [(p(250, -46, 398), p(246, -70, 330), p(0, -9, 0)), (p(278, -52, 384), p(276, -62, 296), p(5, -9, 0)), (p(290, -42, 380), p(296, -48, 286), p(8, -8, 0)), (p(300, -28, 382), p(309, -26, 292), p(9, -4, 0)), (p(304, -14, 388), p(313, -4, 306), p(7, 0, 0))]); out.append(('Arm'+k, s, .075))
    o = [tube([(-62, CY, 856), (-59, CY, 893), (-34, CY, 916), (0, CY, 926), (34, CY, 916), (59, CY, 893), (62, CY, 856)], (3.4,)*3, (3.4,)*3, (0, 1, 0), 6, 18)]; r_ = lambda P, w: tube(P, (w, w, w, w*.7), (w, w, w, w*.7), (.3, 1, .2), 6, 16)
    o += [r_([(0, CY, 916), (0, CY, 950), (0, CY, 996)], 7.5), r_([(0, CY, 944), (50, 28, 970), (104, 72, 906), (138, 98, 888)], 5.4), r_([(0, CY, 944), (56, 34, 974), (116, 84, 872), (166, 128, 818)], 5.4)]
    for z in (926, 935, 944): o.append(ring((0, CY, z), 9.5, 4.6, 2, 14, 5))
    out.append(('Rope', join(o), None)); return out


# ---------- 三味線の付喪神 ----------
def shamisen(d, trim, h=2.3):
    from mob_shape import tube, join
    out = []; g = np.random.default_rng(8); s = Field((-140, -112, 340), (140, 100, 640), h)
    def dou(x, y, z):      # 四角くふくらんだ胴。中は空ろ
        w = 126-10*((z-499)/119)**2; t = 119-9*(x/126)**2; e = np.maximum(np.abs(x)-w+26, 0); f = np.maximum(np.abs(z-499)-t+26, 0); q = np.hypot(e, f)-26+np.minimum(np.maximum(np.abs(x)-w+26, np.abs(z-499)-t+26), 0)
        b = np.maximum(q, np.abs(y)-88); rim = np.maximum(q+15, 80-np.abs(y)); b = np.maximum(b, -rim); inn = np.maximum(q+20, np.abs(y)-70); a = np.arctan2((z-492)/48, x/78); ho = (np.sqrt((x/78)**2+((z-492)/48)**2)-1+.17*np.sin(a*5+.7)*np.abs(np.sin(a*4.))+.10*np.sin(a*11))*46
        return np.maximum(np.maximum(b, -inn), -np.maximum(ho, y+40))*.85
    s._put(dou, (-130, -92, 372), (130, 92, 624), 1); s.path([(0, 6, 612), (0, 0, 640)], (30, 26), 9); out.append(('Dou', s, .30))
    s = Field((-48, -72, 600), (48, 78, 1036), 1.9)      # 棹と、反り返った頭
    s.path([(0, -22, 606), (0, -36, 650)], (24, 24), 12); s.path([(0, -38, 640), (0, -34, 760), (0, -27, 884)], (21, 18.5, 17.5), 4); s.ell((0, -25, 896), (27, 24, 17), 8, mir=False); s.path([(12, -23, 905), (13, -14, 950), (13, 2, 976)], (10, 9, 10), 4, mir=True); s.path([(0, 0, 974), (0, 16, 1000), (0, 38, 1016)], (22, 25, 22), 8); s.path([(16, 12, 994), (24, 44, 1018)], (15, 10), 8, mir=True); s.ell((0, -30, 942), (6.5, 40, 32), 2, mir=False, sub=True)
    out.append(('Neck', s, .10))
    o = []      # 糸巻き、糸、駒
    for sg, z, y, e in ((1, 972, -4, 12), (-1, 942, -18, 0), (1, 915, -22, -3)): o.append(tube([(sg*4, y, z), (sg*46, y, z+e*.4), (sg*60, y, z+e*.6), (sg*102, y, z+e)], (4.5, 5, 9, 12.5), (4.5, 5, 9, 12.5), (0, 0, 1), 8, 9))
    for i, x in enumerate((-9, 0, 9)): o.append(tube([(x*1.4, -98, 420), (x*1.2, -97, 462), (x, -70, 760), (x*.7, -50, 902), (x*.5, -34, 944)], (1.7,)*3, (1.7,)*3, (0, 1, 0), 4, 14))
    for P in ([(4, -24, 950), (40, 10, 900), (52, 24, 850), (90, 34, 790)], [(-4, -24, 944), (-40, 6, 880), (-56, 26, 830), (-98, 60, 795)], [(2, -20, 920), (-38, 20, 870), (-42, 50, 800), (-60, 74, 735)]): o.append(tube(P, (1.8, 1.8, 1.2), (1.8, 1.8, 1.2), (.3, 1, .1), 4, 14))
    out.append(('Strings', join(o), None)); s = Field((-34, -108, 344), (34, -72, 478), 1.7); s.path([(0, -90, 410), (0, -90, 372)], (20, 17), 8); s.ell((0, -92, 356), (13, 10, 12), 4, mir=False); s.ell((0, -98, 392), (7, 10, 7), 2, mir=False, sub=True); s.path([(-22, -89, 463), (22, -89, 463)], (5, 5), 2); s.path([(-16, -94, 466), (16, -94, 466)], (3.4, 3.4), 2); out.append(('Koma', s, .03))
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*56, sg*325), -92, 272), (max(sg*56, sg*325), 62, 740), 1.9); s.path([p(72, 2, 608), p(80, 2, 650), p(100, 4, 692)], (13, 10.5, 16), 5); s.path([p(66, 2, 616), p(90, 2, 616)], (12, 12), 7); bone(s, p(110, 6, 704), p(192, 33, 590), 12, 19); bone(s, p(196, 33, 578), p(270, -32, 452), 9.5, 14.5, tw=(.2, .4, 1)); s.path([p(204, 40, 560), p(240, 8, 500), p(264, -22, 460)], (5, 4.4, 5.5), 2); s.path([p(264, -26, 462), p(270, -32, 450)], (15.5, 15.5), 3)
        if sg > 0: hand(s, p(277, -38, 434), [(p(258, -58, 406), p(252, -78, 338), p(0, -9, 0)), (p(286, -64, 394), p(282, -70, 306), p(5, -9, 0)), (p(298, -54, 390), p(302, -56, 296), p(8, -8, 0)), (p(308, -40, 392), p(314, -36, 302), p(9, -4, 0)), (p(312, -26, 398), p(317, -14, 316), p(7, 0, 0))])
        else:      # 撥を握った右手
            c = A(p(277, -52, 402)); x_ = un(A([.62, -.50, -.60])); v_ = un(np.cross(x_, [1., 0, .3])); w_ = np.cross(x_, v_); hand(s, p(277, -38, 434), []); s.path([p(277, -40, 432), tuple(c+w_*13)], (12, 15), 5)
            for i in range(4): b = c+x_*(i-1.5)*13; s.path([tuple(c+w_*15+x_*(i-1.5)*9), tuple(b+w_*13+v_*13), tuple(b-w_*4+v_*17), tuple(b-w_*16+v_*5), tuple(b-w_*13-v_*8)], (7, 6.4, 6, 5.4, 4.2), 2)
            s.path([tuple(c+w_*12-x_*18), tuple(c-v_*15-x_*10), tuple(c-v_*13-w_*10+x_*6)], (7, 6, 4.6), 2)
        out.append(('Arm'+k, s, .075)); s = Field((min(sg*36, sg*122), -48, 40), (max(sg*36, sg*122), 52, 400), 2.); bone(s, p(68, 4, 386), p(70, -6, 282), 16, 24); s.ell(p(70, -10, 262), (16, 14, 17), 3, mir=False); bone(s, p(70, -4, 238), p(68, 24, 92), 11.5, 20, tw=(0, .3, 1)); s.path([p(84, 8, 226), p(87, 20, 160), p(78, 28, 100)], (5.5, 4.6, 6), 2); out.append(('Leg'+k, s, .065))
        s = Field((min(sg*22, sg*152), -100, 0), (max(sg*22, sg*152), 74, 108), 1.8); s.path([p(68, 28, 92), p(68, 32, 40)], (25, 28), 6); s.path([p(68, 34, 30), p(76, -10, 30), p(90, -58, 20)], (29, 28, 21), 10); s.path([p(68, 28, 90), p(68, 28, 80)], (28, 27), 4); s.path([p(83, -60, 18), p(77, -84, 14)], (12, 10), 4); s.path([p(100, -58, 18), p(100, -78, 14)], (17, 14), 4)      # 足袋
        for P, w in (([p(66, 58, 4), p(72, 10, 4), p(90, -86, 4)], (34, 38, 40)),): s.path(P, (5, 5, 5), 1); [s.path([tuple(A(q)-[t, 0, 0]) for q in P], (5, 5, 5), 3) for t in (-24, -12, 12, 24)]
        s.path([p(88, -72, 26), p(74, -30, 58), p(62, 8, 60)], (4.6, 5, 5), 2); s.path([p(88, -72, 26), p(104, -28, 48), p(94, 20, 52)], (4.6, 5, 5), 2); s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append(('Foot'+k, s, .06))
    c = A((-277, -52, 402), float); x_ = un(A([.62, -.50, -.60])); w_ = un(np.cross(x_, [.5, 1., -.2])); t_ = np.cross(x_, w_)      # 象牙の撥。刃は欠けて鋭い
    L = (-72, -60, -20, 30, 62, 96, 122); Wd = (9, 14, 11, 13, 24, 50, 74); Th = (8, 11, 8, 7, 5, 3.4, 1.2); V = []; n = len(L); ed = (0, 9, -7, 5, -12, 6, 12)
    for l, w, th in zip(L, Wd, Th): V += [c+x_*(l+(ed[j]*(l > 110) if j < 7 else 0))+w_*w*q+t_*sgn*th for sgn in (1, -1) for j, q in enumerate(np.linspace(-1, 1, 7))]
    F = []; m = 14; lp = list(range(7))+list(range(13, 6, -1))
    for i in range(n-1):
        for j in range(14): a, b = i*m+lp[j], i*m+lp[(j+1) % 14]; F += [(a, b, b+m), (a, b+m, a+m)]
    for o, r in ((0, 1), ((n-1)*m, -1)): F += [(o+lp[0], o+lp[j], o+lp[j+1])[::r] for j in range(1, 13)]
    from mob_shape import vol; V, F = A(V), A(F, np.int32); out.append(('Bachi', (V, F if vol(V, F) > 0 else F[:, ::-1]), None)); return out


# ---------- 朧車 ----------
def oboro(d, trim, h=2.3):
    from mob_shape import tube, join, vol
    out = []; g = np.random.default_rng(3); s = Field((-134, -300, 176), (134, -30, 520), h); E = s.ell      # 前の口いっぱいの顔
    E((0, -150, 375), (112, 96, 142), 10, mir=False); E((0, -178, 266), (106, 84, 80), 26, mir=False); E((66, -205, 330), (40, 44, 48), 24); E((78, -188, 262), (34, 42, 46), 20); E((0, -214, 440), (72, 34, 58), 24, mir=False)
    s.path([(96, -206, 424), (58, -238, 438), (22, -246, 424)], (12, 15, 13), 12, mir=True); s.path([(0, -240, 428), (0, -262, 396), (0, -278, 362)], (13, 16, 21), 10); E((19, -262, 354), (15, 17, 13), 7); s.ell((11, -276, 341), (7, 12, 6), 3, sub=True)
    E((57, -254, 397), (31, 25, 26), 8, sub=True); s.path([(57+32*np.cos(a), -231+9*abs(np.cos(a))+4*np.sin(a), 397+24*np.sin(a)) for a in np.linspace(0, 6.2832, 24)], 6.2, 4, mir=True); s.path([(57+40*np.cos(a), -226+12*abs(np.cos(a)), 392+31*np.sin(a)) for a in np.linspace(3.3, 6.1, 12)], 5, 5, mir=True)
    s.path([(66*np.cos(a), -246+20*np.cos(a)**2+7*max(0, -np.sin(a)), 281+50*np.sin(a)) for a in np.linspace(0, 6.2832, 40)], 12, 9); E((0, -262, 280), (55, 82, 41), 5, mir=False, sub=True); E((0, -240, 208), (44, 30, 22), 14, mir=False)
    [s.cap(a, b, 4.8, 4.8, 7, sub=True) for a, b in (((32, -276, 350), (64, -262, 326)), ((64, -262, 326), (86, -238, 282)), ((86, -238, 282), (84, -232, 240)))]
    for z, w in ((462, 58), (446, 50), (478, 44)): [s.cap((x, -252+x*x*.004-(z-446)*.0, z+5*np.sin(x*.07)), (x+13, -252+(x+13)**2*.004, z+5*np.sin((x+13)*.07)), 3.4, 3.4, 5, mir=False, sub=True) for x in np.arange(-w, w-6, 13)]
    out.append(('Face', rough(s, ((38, 2.4), (13, 1.3)), 2), .30))
    s = Field((-88, -262, 366), (88, -188, 428), 1.9); s.ell((57, -217, 397), (26, 26, 26), 1); out.append(('Eyes', s, .03)); u, l = Field((-62, -268, 284), (62, -196, 330), 1.8), Field((-62, -268, 226), (62, -196, 280), 1.8)
    for i, x in enumerate(np.linspace(-46, 46, 8)): y = -243+20*(x/62)**2; u.path([(x, y, 324), (x, y-3, 310), (x*.98, y-1, 299+2.5*(i % 3))], (6.6, 7.2, 5.6), 1.5, mir=False); y = -240+22*(x/62)**2; l.path([(x*.95, y, 236+4*(x/46)**2), (x*.95, y-3, 250+4*(x/46)**2), (x*.95, y-1, 262+2.5*(i*2 % 3)+4*(x/46)**2)], (6.4, 6.8, 5.2), 1.5, mir=False)
    out += [('TeethU', u, .035), ('TeethD', l, .035)]; o = []      # ここから車体。角の立った木組み
    B = lambda c, r: o.append(box(c, r))
    for sx in (1, -1):
        for y in (-184, 184): B((sx*140, y, 366), (9, 9, 158))
        for y in (-92, 82): B((sx*142, y, 366), (6, 6, 154))
        for z, r in ((222, 9), (322, 7), (512, 10), (476, 5)): B((sx*143, 0, z), (7, 184, r))
        for y, ry, z, rz in ((-138, 42, 395, 72), (134, 46, 395, 72), (-138, 42, 270, 46), (-5, 82, 270, 46), (134, 46, 270, 46)): B((sx*138, y, z), (3, ry, rz))      # 羽目板
        B((sx*139, -5, 496), (3, 84, 16))
    for z, r in ((222, 9), (330, 5), (512, 10), (482, 5)): B((0, 184, z), (134, 7, r))
    B((0, 181, 352), (132, 3, 130)); B((0, 186, 300), (4, 5, 74)); [B((x, 187, 300), (2.4, 3, 74)) for x in np.arange(-76, 77, 15.2)]; [B((0, 187, z), (78, 3, 2.4)) for z in np.arange(236, 372, 15)]      # 後ろの格子戸
    B((0, -184, 512), (134, 8, 10)); B((0, -184, 212), (134, 8, 9)); B((0, 0, 205), (142, 192, 9)); B((0, 60, 520), (138, 122, 3)); B((0, -10, 157), (150, 11, 11)); [B((sx*96, -10, 178), (12, 16, 20)) for sx in (1, -1)]
    for i in range(27): [B((sx*150, -188+i*14.5, 526), (5, 4, 5)) for sx in (1, -1)]      # 垂木の先
    for sx in (1, -1): o.append(bar([(sx*122, 236, 197), (sx*122, 0, 194), (sx*122, -186, 193), (sx*134, -330, 203), (sx*146, -440, 220), (sx*156, -508, 240)], (12, 12, 12, 11, 10, 9), (11, 11, 11, 10, 9, 8), br=16, seed=int(sx)+4)); B((sx*122, 236, 197), (15, 11, 14))
    out.append(('Body', join(o), None)); o = []      # 唐破風の屋根
    X = np.linspace(-244, 244, 33); top = pchip([-244, -205, -150, -105, -55, 0, 55, 105, 150, 205, 244], [556, 549, 565, 598, 624, 632, 624, 598, 565, 549, 556])(X)
    def sheet(X, zt, th, y0, y1, m=7):
        n = len(X); ys = np.linspace(y0, y1, m); V = [(x, y, z+3*((y-(y0+y1)/2)/(y1-y0)*2)**4) for y in ys for x, z in zip(X, zt)]+[(x, y, z-th+3*((y-(y0+y1)/2)/(y1-y0)*2)**4) for y in ys for x, z in zip(X, zt)]; k = n*m; F = []
        for i in range(m-1):
            for j in range(n-1): a = i*n+j; F += [(a, a+1, a+n+1), (a, a+n+1, a+n), (k+a, k+a+n+1, k+a+1), (k+a, k+a+n, k+a+n+1)]
        for i in range(m-1):
            for j, r in ((0, 1), (n-1, -1)): a = i*n+j; F += [(a, a+n, k+a+n)[::r], (a, k+a+n, k+a)[::r]]
        for i, r in ((0, -1), (m-1, 1)):
            for j in range(n-1): a = i*n+j; F += [(a, a+1, k+a+1)[::-r], (a, k+a+1, k+a)[::-r]]
        V, F = A(V, float), A(F, np.int32); return V, F if vol(V, F) > 0 else F[:, ::-1]
    o.append(sheet(X, top, 13, -285, 255)); o.append(sheet(X*.965, top-13, 11, -276, 246)); o.append(sheet(X*.90, top-24, 9, -262, 232))
    for y in (-262, 232):      # 破風の板。中は塞ぐ
        x = np.linspace(-150, 150, 17); z = np.interp(x, X, top)-30; V = [(a, y+t, b) for t in (-5, 5) for a, b in zip(x, z)]+[(a, y+t, 520) for t in (-5, 5) for a in x]; F = []
        for j in range(16): F += [(j, j+1, 34+j+1), (j, 34+j+1, 34+j), (17+j, 51+j+1, 17+j+1), (17+j, 51+j, 51+j+1)]
        o.append((A(V, float), A(F, np.int32)))
        sg = 1 if y > 0 else -1; o.append(tube([(-40, y+sg*20, 596), (0, y+sg*22, 574), (40, y+sg*20, 596)], (9, 14, 9), (4, 5, 4), (0, 1, 0), 8, 9)); o.append(box((0, y+sg*6, 548), (7, 6, 27)))
    o.append(bar([(0, -290, 640), (0, -262, 628), (0, -120, 622), (0, 100, 622), (0, 232, 628), (0, 260, 640)], 15, 12)); [o.append(tube([(0, y, 624), (0, y, 650), (0, y-2, 664), (0, y, 682)], (13, 7, 10, 4), (13, 7, 10, 4), (0, 1, 0), 8, 9)) for y in (-268, 238)]; [o.append(tube([(sx*46, y, 632), (sx*26, y, 646), (sx*8, y, 650)], (6, 8, 5), (5, 5, 5), (0, 1, 0), 6, 7)) for sx in (1, -1) for y in (-268, 238)]
    out.append(('Roof', join(o), None))
    for sx, k in ((1, 'L'), (-1, 'R')):      # 車輪
        o = []; x0, c = sx*180, (-10, 157); n = 48; a = np.arange(n)*2*np.pi/n; V = [(x0+t, c[0]+r*np.cos(q), c[1]+r*np.sin(q)) for t, r in ((-13, 160), (13, 160), (13, 131), (-13, 131)) for q in a]; F = []
        for i in range(4):
            for j in range(n): p, q = i*n+j, i*n+(j+1) % n; b = ((i+1) % 4)*n; F += [(p, q, b+(j+1) % n), (p, b+(j+1) % n, b+j)]
        V, F = A(V, float), A(F, np.int32); o.append((V, F if vol(V, F) > 0 else F[:, ::-1]))
        for i in range(16): q = i*np.pi/8+.1; e = A([0, np.cos(q), np.sin(q)]); o.append(bar([tuple(A([x0, *c])+e*22), tuple(A([x0, *c])+e*134)], (6.5, 5), (6, 5), up=(1., 0, 0)))
        for i in range(8): q = i*np.pi/4+.3; e = A([0, np.cos(q), np.sin(q)]); f = A([0, -np.sin(q), np.cos(q)]); o.append(bar([tuple(A([x0+sx*13, *c])+e*146-f*17), tuple(A([x0+sx*13, *c])+e*148), tuple(A([x0+sx*13, *c])+e*146+f*17)], 9, 2.4, up=(1., 0, 0)))      # 輪木の継ぎ板
        o.append(tube([(x0-sx*30, *c), (x0-sx*24, *c), (x0, *c), (x0+sx*26, *c), (x0+sx*34, *c), (x0+sx*52, *c)], (24, 30, 36, 30, 20, 14), (24, 30, 36, 30, 20, 14), (0, 0, 1), 14, 12)); out.append(('Wheel'+k, join(o), None))
    o = []; q = []      # 裂けた簾
    def sudare(P, W, n=9, m=11, th=2.2):      # P: 上の端の2点と下の端の2点
        a, b, e, f = [A(p, float) for p in P]; V = []; F = []
        for i in range(m):
            t = i/(m-1); l, r = a+(e-a)*t, b+(f-b)*t; hang = A([0, -9*np.sin(np.pi*t), 0])
            for j in range(n): u = j/(n-1); z_ = (g.uniform(-1, 1)*13 if i == m-1 else 0); V.append(l+(r-l)*u+hang+[0, -5*np.sin(np.pi*u)+1.2*(i % 2), z_])
        k = len(V); V = A(V); nr = un(np.cross(b-a, e-a)); V = np.r_[V+nr*th, V-nr*th]
        for i in range(m-1):
            for j in range(n-1): c = i*n+j; F += [(c, c+1, c+n+1), (c, c+n+1, c+n), (k+c, k+c+n+1, k+c+1), (k+c, k+c+n, k+c+n+1)]
        E_ = [(i*n, (i+1)*n) for i in range(m-1)]+[((m-1)*n+j, (m-1)*n+j+1) for j in range(n-1)]+[((i+1)*n+n-1, i*n+n-1) for i in range(m-1)]+[(j+1, j) for j in range(n-1)]
        F += [t for p, q_ in E_ for t in ((p, q_, k+q_), (p, k+q_, k+p))]; F = A(F, np.int32); return V, F if vol(V, F) > 0 else F[:, ::-1]
    o += [sudare(((-132, -206, 506), (-14, -222, 506), (-134, -204, 316), (-92, -232, 330)), 0), sudare(((14, -222, 506), (132, -206, 506), (92, -232, 322), (134, -204, 306)), 0)]
    for sx in (1, -1): o.append(sudare(((sx*151, -88, 470), (sx*151, -12, 470), (sx*153, -86, 382), (sx*153, -20, 396)), 0, 6, 7)); o.append(sudare(((sx*151, -4, 470), (sx*151, 78, 470), (sx*153, 6, 372), (sx*153, 76, 388)), 0, 6, 7))
    o += [sudare(((78, 194, 470), (4, 194, 470), (76, 196, 404), (6, 196, 414)), 0, 6, 6), sudare(((-4, 194, 470), (-84, 194, 470), (-6, 196, 366), (-80, 196, 372)), 0, 6, 6)]; out.append(('Sudare', join(o), None))
    for i, (x, y) in enumerate(((200, -200), (-200, -200), (200, 222), (-200, 222))):
        k = ('FL', 'FR', 'BL', 'BR')[i]; z0 = 447; R_ = [(z0+44, 11), (z0+38, 12), (z0+36, 18), (z0+22, 24), (z0, 25.5), (z0-22, 24), (z0-36, 18), (z0-38, 12), (z0-44, 11)]; o = [tube([(x, y, z) for z, _ in R_], [r for _, r in R_], [r for _, r in R_], (0, 1, 0), 12, 17), tube([(x, y, z0+40), (x, y, z0+90)], (1.6, 1.6), (1.6, 1.6), (0, 1, 0), 4, 3)]
        for j in range(4): a = j*1.6; o.append(tube([(x+4*np.cos(a), y+4*np.sin(a), z0-42), (x+6*np.cos(a), y+6*np.sin(a), z0-64), (x+10*np.cos(a), y+9*np.sin(a), z0-88)], (3, 3, .8), (1.4, 1.4, .6), (0, 1, .1), 4, 5))
        out.append(('Lamp'+k, join(o), None))
    for sx, k in ((1, 'L'), (-1, 'R')):      # 顔の下に垂れた、喪の布
        s = Field((min(sx*58, sx*134), -256, 56), (max(sx*58, sx*134), -176, 246), 2.2); s.loft([(sx*84, -214, 240, 22, 14), (sx*92, -216, 190, 25, 13), (sx*96, -214, 130, 27, 12), (sx*98, -212, 66, 22, 10)], 5, mir=False, jag=40, fold=5, nf=7, seed=5); s.path([(sx*116, -206, 236), (sx*112, -210, 190)], (13, 9), 8); out.append(('Rag'+k, s, .03))
    o = [tube([(sx*138, -300+0, 206), (sx*150, -308, 176), (sx*140, -330, 158), (sx*138, -352, 184), (sx*142, -366, 212)], (4, 4, 4), (4, 4, 4), (1, 0, .1), 5, 14) for sx in (1, -1)]+[ring((sx*136, y, 200+(y < -330)*6), 15, 4.4, 1, 14, 5) for sx in (1, -1) for y in (-300, -308, -316, -364)]; out.append(('Rope', join(o), None)); return out


# ---------- 骨女 ----------
def honeonna(d, trim, h=2.6):
    from mob_shape import tube, join
    out = []; g = np.random.default_rng(4)
    s = Field((-300, -200, 0), (300, 360, 665), 3.4)      # 打掛の裾。後ろへ長く引く
    s.loft([(10, 0, 655, 82, 82), (10, 2, 610, 88, 86), (6, 6, 500, 108, 100), (4, 10, 400, 122, 112), (4, 14, 300, 134, 122), (2, 26, 190, 146, 138), (0, 44, 110, 166, 164), (0, 74, 60, 206, 204), (0, 90, 30, 246, 232), (0, 94, 6, 272, 246)], 8, mir=False, p=2.15, fold=13, nf=13, seed=3)
    X, Y, Z = grid(s); w = np.interp(Z, (0, 60, 200, 420, 540, 560), (84, 74, 56, 30, 8, -20)); s.f = np.maximum(s.f, -np.maximum(np.abs(X-6)-w, np.maximum(Y-(-58-np.interp(Z, (0, 60, 200, 400, 540), (30, 22, 20, 16, 12))*1.), -Y-400))*.8)      # 前の合わせ
    a = np.arctan2(Y-90, X); q = np.hypot(X/272, (Y-94)/246); tear = .88+.07*np.sin(a*5+1)+.06*np.sin(a*11)+.05*np.sin(a*23+2); s.f = np.maximum(s.f, np.where(Z < 34, (q-tear)*200, -30)); s.f = np.maximum(s.f, (1.2-Z)); out.append(('Skirt', rough(s, ((60, 2.4),), 1), .235))
    s = Field((-112, -140, 18), (122, 20, 560), 2.8); s.loft([(8, -18, 552, 70, 62), (8, -20, 420, 74, 66), (6, -24, 280, 80, 74), (4, -28, 150, 86, 82), (4, -30, 40, 92, 90)], 6, mir=False, p=2.2, fold=9, nf=9, jag=20, seed=8); s.path([(16, -92, 520), (2, -104, 360), (-30, -118, 180), (-52, -124, 44)], (6, 9, 11, 9), 8); s.path([(0, -90, 520), (16, -104, 340), (40, -118, 180), (58, -122, 44)], (6, 9, 11, 9), 8); out.append(('Under', s, .06))
    s = Field((-172, -140, 610), (172, 130, 792), 2.7)      # 肩から落ちた打掛
    s.loft([(8, 0, 625, 86, 82), (8, 2, 660, 100, 86), (4, 10, 700, 128, 90), (0, 18, 740, 146, 88), (0, 22, 762, 150, 80)], 8, mir=False, p=2.3, fold=5, nf=9, seed=6); s.ell((0, 2, 806), (124, 84, 92), 5, mir=False, sub=True); s._put(lambda x, y, z: np.maximum(np.maximum((np.abs(x)-np.interp(z, (655, 706, 752, 775), (6, 72, 118, 132)))*.72, y-26), 656-z), (-140, -140, 650), (140, 34, 792), 5, True); s._put(lambda x, y, z: np.maximum(np.maximum((np.abs(x)-np.interp(z, (718, 726, 744, 775), (0, 50, 114, 132)))*.5, np.maximum(10-y, y-97)), 714-z), (-140, 4, 710), (140, 104, 792), 5, True)
    for P in ([(136, 30, 764), (122, -40, 752), (76, -84, 706), (20, -100, 668), (-34, -98, 642)], [(-136, 30, 764), (-122, -40, 752), (-76, -84, 706), (-16, -96, 662), (30, -94, 640)], [(136, 30, 764), (112, 82, 742), (50, 104, 716), (0, 108, 710), (-50, 104, 716), (-112, 82, 742), (-136, 30, 764)]): s.path(P, (18,)*len(P), 5); s.path([tuple(A(p)+[0, 0, 13]) for p in P], (9,)*len(P), 4)
    out.append(('Robe', rough(s, ((50, 1.6),), 2), .10))
    s = Field((-112, -112, 528), (132, 112, 662), 2.4)      # 金の帯
    for i, (z, r) in enumerate(((642, 0), (624, 2), (600, 3), (576, 2), (552, 0), (540, -3))): s.path([(9+(88+r)*np.cos(a), 2+(86+r)*np.sin(a), z) for a in np.linspace(0, 6.2832, 48)], 12, 5)
    out.append(('Obi', s, .055)); s = Field((-100, -190, 330), (110, -78, 662), 2.3)      # 前で結んだ大きな帯
    for sg in (1, -1):
        p = lambda x, y, z: (sg*x+8, y, z); s.path([p(14, -118, 610), p(44, -128, 620), p(76, -130, 590), p(84, -130, 548), p(66, -134, 520), p(38, -136, 540), p(16, -124, 592)], (15, 17, 17, 15, 14, 14, 14), 9); s.ell(p(52, -128, 570), (26, 10, 34), 10, mir=False); s.path([p(16, -122, 590), p(22, -134, 500), p(34, -140, 420), p(44, -140, 374)], (17, 20, 23, 21), 8); s.path([p(8, -122, 590), p(12, -136, 500), p(18, -142, 400)], (12, 14, 13), 8); s.path([p(38, -138, 480), p(56, -138, 400), p(62, -138, 384)], (10, 12, 10), 8)
    s.ell((8, -128, 604), (21, 22, 26), 6, mir=False); X, Y, Z = grid(s); s.f = np.maximum(s.f, 362+18*np.abs(np.sin(X*.05))-Z); s.f = np.maximum(s.f, -Y-150-14*np.clip((560-Z)/200, 0, 1)*0-6); out.append(('Bow', s, .07))
    s = Field((-118, -84, 640), (118, 104, 836), 1.9)      # 肋と背骨
    for i in range(8):
        z = 790-i*15.5; w = (44, 54, 60, 63, 64, 63, 60, 56)[i]; f = (-34, -46, -54, -59, -62, -63, -62, -60)[i]; s.path([(5, 58, z+12), (w*.55, 62, z+12), (w, 34, z+6), (w*1.02, 0, z-3), (w*.76, f*.78, z-9), (13, f, z-6-(i > 5)*4)], (5, 5, 4.8, 4.6, 4.8, 5), 3, mir=True)
    s.path([(0, -36, 790), (0, -56, 750), (0, -64, 690)], (9, 11, 8), 5); s.path([(9, -40, 788), (34, -36, 792), (64, -16, 802), (96, 6, 803)], (8.5, 6, 6, 9), 4, mir=True); s.path([(6, 58, 826), (44, 54, 812), (92, 24, 804)], (13, 10, 8), 10, mir=True); s.path([(34, 74, 790), (70, 58, 800), (98, 22, 802)], (6, 6, 8), 5, mir=True); s.path([(70, 66, 790), (34, 82, 740)], (15, 7), 14, mir=True); s.path([(58, 72, 786), (72, 74, 742)], (12, 7), 14, mir=True)
    for i in range(9): z = 806-i*18; s.ell((0, 62+5*np.sin(i*.5), z), (11, 10, 8), 4, mir=False); s.path([(0, 70, z), (0, 90, z-7)], (5, 2.6), 2)
    s.ell((0, 20, 730), (30, 26, 62), 12, mir=False); out.append(('Ribs', s, .125))
    s = Field((-40, -112, 782), (40, 96, 906), 1.7)      # 前へ長く伸びた首の骨
    for i in range(8): t = i/7; c = A([0, 56-128*t, 812+46*t+22*np.sin(np.pi*t*.5)*t]); s.ell(tuple(c), (12-2.5*t, 9, 10-1.5*t), 3, mir=False); s.path([tuple(c+[0, 4, 5]), tuple(c+[0, 11, 24-6*t])], (4.8, 2.), 2); s.path([tuple(c+[-15, 0, 0]), tuple(c+[15, 0, 0])], (4.2, 4.2), 2)
    s.path([(0, 58, 806), (0, 10, 830), (0, -40, 856), (0, -84, 880)], (11, 14, 14, 16), 5); s.path([(15, 44, 800), (12, -10, 834), (17, -74, 880)], (6, 4.5, 6), 5, mir=True); s.path([(12, 12, 796), (9, -30, 838), (9, -84, 868)], (4.5, 3.6, 4), 5, mir=True); out.append(('Neck', s, .045))
    s = Field((-58, -182, 838), (50, -48, 978), 1.45); m = lambda x, y, z: (x, y, z); E = s.ell; X0 = -4      # 頭の骨
    E((X0, -108, 926), (43, 58, 45), 5, mir=False); E((X0, -134, 890), (31, 32, 30), 14, mir=False)
    for sg in (1, -1):
        p = lambda x, y, z: (X0+sg*x, y, z); s.path([p(10, -163, 912), p(27, -155, 915), p(38, -136, 911)], (4, 4, 4), 6); s.path([p(20, -154, 886), p(34, -140, 890), p(39, -108, 898)], (6, 5.6, 4.4) if sg > 0 else (5, 3.4, 3), 4); E(p(21.5, -166, 899), (13, 30, 10), 3, mir=False, sub=True); E(p(38, -120, 876), (9, 18, 11), 5, mir=False, sub=True); E(p(4, -170, 877), (4.4, 13, 10), 2, mir=False, sub=True)
    s.path([(X0, -165, 908), (X0, -171, 891)], (4.6, 3.2), 3); s.path([(X0+19*np.sin(a), -132-29*np.cos(a), 868) for a in np.linspace(-1.35, 1.35, 9)], 5.2, 5)
    def teeth(r, y0, d, z0, z1, n, sm):      # 歯は一本ずつ。口の端へ向かって少し上がる
        o = []
        for a in np.linspace(-1.28, 1.28, n):
            e = A([np.sin(a), -np.cos(a), 0]); up = 3.2*(a/1.28)**2*sm; b = A([X0+r*np.sin(a), y0-d*np.cos(a), 0]); k = 1-.18*abs(a); t = lambda q, z: tuple(b+e*q+[0, 0, z+up]); o.append(tube([t(-1.2, z0), t(.6, z0*.6+z1*.4), t(.5, z0*.2+z1*.8), t(0, z1)], (2.0*k, 2.75*k, 2.7*k, 1.7*k), (1.6, 2.0, 1.6, .9), tuple(e), 6, 8))
        return join(o)
    out.append(('TeethU', teeth(19.5, -132, 31.5, 869, 857, 12, 1), None)); out.append(('TeethD', teeth(17, -130, 28.8, 843, 854.5, 12, 1), None))
    [s.cap(a, b, 2., 1.6, 1.5, mir=False, sub=True) for a, b in (((8, -160, 966), (14, -160, 948)), ((14, -160, 948), (4, -166, 938)), ((4, -166, 938), (14, -164, 922)))]; out.append(('Skull', s, .15))
    s = Field((-48, -178, 820), (40, -80, 884), 1.45)
    for sg in (1, -1): p = lambda x, y, z: (X0+sg*x, y, z); s.path([p(30, -100, 884), p(28.5, -106, 864), p(23, -122, 847), p(13, -144, 835), p(4, -157, 829), p(0, -159, 828)], (4.6, 5.2, 4.8, 4.8, 5.4, 5.6), 5); s.ell(p(28, -111, 868), (4.4, 12, 15), 5, mir=False)
    s.path([(X0+17*np.sin(a), -130-27*np.cos(a), 843) for a in np.linspace(-1.35, 1.35, 9)], 4.6, 5); out.append(('Jaw', s, .05))
    M_ = A([(10, 958), (15, 938), (8, 925), (12, 914), (1, 904), (-3, 896), (-10, 884), (-18, 873), (-28, 868), (-38, 878), (-46, 898), (-47, 930), (-36, 962)], float)      # 割れた白い面。顔の右半分を覆う
    def men(x, y, z):
        x, y, z = np.broadcast_arrays(x-X0, y, z); q = np.sqrt((x/46)**2+((y+112)/61)**2+((z-912)/np.where(z < 912, 72, 50))**2); sh = np.abs((q-1)*44)-1.7; d = np.full(x.shape, 1e9, np.float32); ins = np.zeros(x.shape, bool)
        for (ax, az), (bx, bz) in zip(M_, np.roll(M_, -1, 0)):
            ex, ez = bx-ax, bz-az; t = np.clip(((x-ax)*ex+(z-az)*ez)/(ex*ex+ez*ez), 0, 1); d = np.minimum(d, np.hypot(x-ax-t*ex, z-az-t*ez)); ins ^= ((az > z) != (bz > z)) & (x < (bx-ax)*(z-az)/(bz-az+1e-9)+ax)
        eye = (np.sqrt(((x+21.5)/13)**2+((z-899)/9.4)**2)-1)*10; return np.maximum(np.maximum(sh, np.where(ins, -d, d)), np.maximum(-eye, y+112))
    s = Field((-58, -182, 858), (22, -100, 972), 1.2); s._put(men, (-56, -178, 862), (18, -108, 968), .5); out.append(('Mask', s, .04))
    s = Field((-108, -190, 866), (102, 4, 1044), 2.1); E = s.ell; X0 = -4      # 二つに割って結い上げた髪
    E((X0, -92, 940), (50, 58, 50), 10, mir=False)
    for sg in (1, -1): p = lambda x, y, z: (X0+sg*x, y, z); s.path([p(14, -86, 976), p(34, -78, 1010), p(44, -66, 984)], (20, 27, 28), 14); s.path([p(28, -150, 944), p(54, -118, 938), p(64, -84, 914), p(50, -46, 906)], (13, 18, 21, 19), 12); s.path([p(66, -92, 896), p(60, -82, 888)], (13, 11), 8)
    s.path([(X0-26, -142, 951), (X0, -146, 957), (X0+26, -142, 951)], (13, 15, 13), 8); E((X0, -148, 970), (27, 25, 21), 3, mir=False); E((X0, -36, 938), (40, 24, 34), 14, mir=False); E((X0, -48, 896), (30, 24, 24), 12, mir=False); s.cap((X0, -150, 1040), (X0, -30, 1036), 9, 9, 8, mir=False, sub=True); E((X0, -152, 905), (36, 40, 42), 8, mir=False, sub=True)
    X, Y, Z = grid(s); s.f = s.f+1.1*np.sin((np.arctan2(X-X0, Z-930))*34+Y*.05)*(np.abs(s.f) < 9); out.append(('Hair', s, .125)); o = []      # 簪・櫛・後れ毛
    c = A([X0, -110, 958])
    for a, y, l, t in ((66, -138, 130, 0), (114, -138, 124, 1), (38, -120, 146, 1), (142, -120, 140, 0), (12, -128, 128, 0), (168, -128, 132, 1), (-10, -118, 124, 1), (190, -118, 128, 0), (-26, -96, 112, 0), (206, -96, 112, 1)):
        q = np.radians(a); e = A([np.cos(q), (y+138)*.012, np.sin(q)]); b = A([X0, y, 950]); o.append(tube([tuple(b+e*30), tuple(b+e*(l-24)), tuple(b+e*(l-16)), tuple(b+e*(l-8)), tuple(b+e*l)], (2.6, 2.6, 5.2, 2.8, 5), (2.6, 2.6, 4.2, 2.8, 4.2), (0, 1, .1), 6, 9))
        if t: [o.append(tube([tuple(b+e*(l-10)+[k*4, 0, 0]), tuple(b+e*(l-10)+[k*5, -2, -22]), tuple(b+e*(l-10)+[k*5, -2, -46-6*k])], (1.6, 1.8, 2.4), (1.6, 1.6, 1.8), (0, 1, .1), 4, 5)) for k in (-1, 0, 1)]
    o.append(tube([(X0-38, -146, 990), (X0, -160, 1000), (X0+38, -146, 990)], (10, 13, 10), (4, 4, 4), (0, 1, .3), 8, 11)); out.append(('Pins', join(o), None)); o = []
    for sg in (1, -1):
        for i in range(7): b = A([X0+sg*(44-i*1.5), -136+i*8, 894-i*2]); l = (150, 176, 120, 160, 96, 130, 84)[i]; o.append(tube([tuple(b), tuple(b+[sg*5, -6, -l*.4]), tuple(b+[sg*(1+i % 3*3), -4+i, -l])], (3.6, 3, .6), (2., 1.7, .5), (0, 1, .1), 5, 9))
    out.append(('Locks', join(o), None))
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*96, sg*262), -70, 178), (max(sg*96, sg*262), 156, 800), 2.9)      # 長い袖
        s.path([p(122, 16, 738), p(158, 14, 680), p(196, 4, 600), p(222, -8, 540)], (36, 48, 53, 45), 12); s.loft([(sg*206, 6, 570, 42, 52), (sg*196, 26, 500, 48, 72), (sg*180, 44, 420, 50, 84), (sg*170, 54, 330, 49, 86), (sg*162, 56, 250, 42, 76), (sg*160, 54, 200, 32, 60)], 16, mir=False, p=2.7, fold=8, nf=8, jag=26, seed=11+sg); s.ell(p(238, -20, 516), (24, 30, 38), 6, mir=False, sub=True); s.ell(p(252, -30, 482), (30, 40, 34), 6, mir=False, sub=True); out.append(('Sleeve'+k, rough(s, ((55, 2.),), 5), .085))
        s = Field((min(sg*74, sg*320), -122, 292), (max(sg*74, sg*320), 48, 812), 1.8); s.ell(p(98, 8, 786), (16, 16, 17), 4, mir=False); s.ell(p(104, 6, 776), (13, 14, 13), 5, mir=False); s.path([p(103, 10, 774), p(118, 14, 722), p(140, 14, 690)], (11.5, 8.5, 8.5), 6); bone(s, p(214, -2, 562), p(256, -36, 468), 8.5, 13, tw=(.2, .4, 1)); s.path([p(222, 6, 552), p(246, -18, 500), p(257, -32, 470)], (4.6, 4.2, 5), 2)
        if sg < 0: fist(s, p(260, -40, 456), (-261, -88, 430), un(A([-.04, -.55, -.83])))
        else: hand(s, p(260, -40, 456), [(p(240, -60, 424), p(233, -84, 356), p(-3, -9, 0)), (p(264, -76, 404), p(260, -90, 312), p(4, -10, 0)), (p(278, -66, 398), p(280, -74, 296), p(8, -9, 0)), (p(290, -50, 400), p(296, -50, 302), p(10, -4, 0)), (p(296, -34, 408), p(304, -24, 322), p(8, 0, 0))], 7.4, 6.4); out.append(('Arm'+k, s, .075))
    o = [bar([(-258, -60, 470), (-262, -96, 420), (-268, -150, 340), (-276, -204, 262), (-282, -238, 210)], (13, 14, 14, 15, 20), (11, 12, 12, 13, 12), up=(1., 0, 0), br=0), bar([(-281, -232, 220), (-285, -262, 176), (-289, -290, 134)], (24, 27, 22), (12, 13, 9), up=(1., 0, 0), br=26, seed=2), bar([(-250, 20, 584), (-254, -20, 526), (-258, -60, 470)][::-1], (13, 13, 11), (11, 11, 9), up=(1., 0, 0), br=20, seed=5)]      # 折れた三味線の棹
    for x in (-6, 0, 6): o.append(tube([(-258+x-12, -66, 474), (-268+x-13, -156, 336), (-280+x-13, -240, 208)], (1.6,)*3, (1.6,)*3, (1, 0, 0), 4, 6))
    out.append(('Sao', join(o), None))
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*10, sg*110), -176, 0), (max(sg*10, sg*110), -40, 72), 1.8); s.path([p(48, -76, 60), p(50, -96, 26)], (13, 17), 6)
        for i in range(5): s.path([p(44+i*4, -100, 24), p(38+i*8, -128, 17), p(34+i*11, -150-(3-abs(i-1))*4, 7)], (7.5, 5.2, 4.6), 3)
        s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append(('Foot'+k, s, .02))
    return out


BUILD5 = dict(chochin=chochin, shamisen=shamisen, oboro=oboro, honeonna=honeonna)
def build(n, d):
    from mob_shape import trim
    return BUILD5[n](d, trim)
