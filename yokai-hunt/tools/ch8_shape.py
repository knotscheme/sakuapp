"""八章の妖怪の形。ch7_shape.py と同じ単位と作り方（x=本人の左, y=奥, z=上。三面図の画素）。ch7 の仕組み（色・骨・見比べ）に、名前を足して使う。
垢嘗めの「横」の絵は真横ではなく 67 度（左右の手足の横のずれから計算した）。u = SY + x*cos67 + y*sin67"""
from ch7_shape import *
from ch7_shape import pipe, barnacles, rough, un, P_, grid
CH8 = dict(akaname=dict(CX=388, SY=380, BX=335, H=1.4/915, tris=10000, rough=.42, tex=2048),
           bakedanuki=dict(CX=389, SY=282, BX=302, H=2.3/944, tris=10800, rough=.86, tex=2048),
           kama=dict(CX=389, SY=282, BX=302, H=2.3/944, tris=6000, rough=.62, tex=1024),
           ungaikyo=dict(CX=388, SY=317, BX=297, H=2.1/912, tris=11000, rough=.8, tex=2048),
           nue=dict(CX=366, SY=400, BX=250, H=2.4/765, tris=19500, rough=.86, tex=2048))      # 茶釜：絵は無い。笠（蓋）を化け狸と共に使う
BUILD8 = {}


def slab(P, side, w, t, seed=0, rag=6.):
    """割れ板：P 真ん中の点の並び, side 幅の向き（点ごと）, w 半分の幅, t 半分の厚み。両端はささくれる"""
    g = np.random.default_rng(seed); P = A(P, float); n = len(P); side = np.broadcast_to(A(side, float), P.shape); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); o = np.cross(side, T); o /= np.linalg.norm(o, axis=1, keepdims=True)
    K = np.linspace(-1, 1, 5); jag = [g.uniform(-rag, rag, 5), g.uniform(-rag, rag, 5)]; V = []
    for i in range(n):
        ww = w*(1+.05*np.sin(i*2.1+seed)); e = jag[0] if i == 0 else jag[1] if i == n-1 else np.zeros(5)
        for q, ks in ((1, K), (-1, K[::-1])): V += [P[i]+side[i]*k*ww+T[i]*e[int(round((k+1)*2))]+o[i]*q*t*(1-.28*abs(k)**6+.10*np.sin(k*9+seed)) for k in ks]
    m = 10; F = [t_ for i in range(n-1) for j in range(m) for a, b, c, d in ((i*m+j, i*m+(j+1) % m, (i+1)*m+(j+1) % m, (i+1)*m+j),) for t_ in ((a, b, c), (a, c, d))]
    for i, s_ in ((0, -1), (n-1, 1)):
        for j in range(4): a, b, c, d = i*m+j, i*m+j+1, i*m+8-j, i*m+9-j; F += [(a, b, c)[::s_], (a, c, d)[::s_]]
    from mob_shape import vol; V, F = A(V), A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


# ---------- 垢嘗め ----------
AK_J = dict(sh=(148, -50, 662), el=(222, -30, 462), wr=(252, -186, 296), hip=(78, 62, 372), kn=(166, -72, 240), an=(100, 66, 92))
TAGA = (A([0, 2., 552]), 22.)      # 桶の胴の中心と、前へのかしぎ


def taga(th, v, r=1.):
    """桶の胴の上の点。th 0=前・+=本人の左, v=軸に沿った高さ"""
    c, a = TAGA; a = np.radians(a); ax, fr = A([0, -np.sin(a), np.cos(a)]), A([0, -np.cos(a), -np.sin(a)]); return c+ax*v+(A([1., 0, 0])*np.sin(th)*117+fr*np.cos(th)*114)*r*(1+v*.0002)


def akaname(d, trim, h=2.3):
    from mob_shape import join, tube
    out = []; g = np.random.default_rng(8); s = Field((-255, -190, -6), (255, 200, 745), h); E = s.ell
    s.loft([(0, 62, 335, 92, 74), (0, 60, 390, 104, 86), (0, 48, 440, 106, 92), (0, 20, 510, 108, 98), (0, -6, 580, 112, 98), (0, -34, 640, 118, 88), (0, -56, 690, 92, 70), (0, -78, 722, 56, 50)], 14, mir=False, p=2.2); s.path([(0, 20, 610), (0, -20, 676), (0, -84, 708)], (62, 54, 46), 22); s.ell((0, 22, 622), (86, 42, 62), 24, mir=False)
    E((62, -112, 636), (52, 24, 40), 20); E((112, -48, 664), (52, 46, 40), 24); E((58, 30, 668), (44, 30, 62), 20)      # 胸・肩・肩甲
    s.path([(20, -128, 690), (60, -120, 700), (120, -76, 704)], (6, 7, 7), 14, mir=True)
    for i in range(6): t = i/5; E((0, 58-80*t, 590+t*118), (11, 13, 10), 10, mir=False)      # 背骨
    for sg in (1, -1):
        p = lambda q, r, k=9: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        p([AK_J['hip'], (128, 0, 316), AK_J['kn']], (58, 47, 35), 14); E((sg*170, -86, 244), (31, 28, 34), 9, mir=False); s.path([(sg*120, -30, 330), (sg*150, -66, 280)], (30, 20), 14); p([(166, -66, 226), (140, 4, 168), AK_J['an']], (33, 32, 21), 11); E((sg*139, 24, 176), (23, 28, 52), 18, mir=False); p([(100, 74, 104), (97, 88, 36)], (15, 20), 16)
        E((sg*112, 58, 82), (12, 12, 12), 7, mir=False); E((sg*86, 66, 82), (11, 12, 12), 7, mir=False); E((sg*97, 92, 26), (24, 26, 24), 14, mir=False); p([(100, 70, 80), (116, 38, 48), (146, 4, 26)], (24, 27, 21), 12); p([(92, 96, 50), (98, 72, 110)], (13, 9), 10)
        T = [(142, -96, 118, -10), (182, -88, 136, -18), (218, -62, 154, -12), (242, -26, 160, 6)]
        for x, y, bx, by in T: m = A([(x+bx)/2, (y+by)/2]); p([(bx, by, 28), (*m, 23), (x*.92+bx*.08, y*.92+by*.08, 13)], (15, 11.5, 9.5), 6); E((sg*m[0], m[1], 24), (12.5, 12.5, 12), 4, mir=False); p([(x*.92+bx*.08, y*.92+by*.08, 13), (x, y, 7)], (10.5, 6), 3)
        for a, b in zip(T[:-1], T[1:]): p([(140, -2, 16), ((a[0]+b[0])/2*.80+27, (a[1]+b[1])/2*.74, 9)], (22, 9), 9)      # 水かき
    out.append(('Body', zcut(rough(s, ((60, 1.8), (24, .8), (11, .5)), 1), .6), .36))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 長い腕と、吸い付く手
        p = P_(sg); a, e, w = [p(*AK_J[q]) for q in ('sh', 'el', 'wr')]; s = Field((min(sg*98, sg*300), -310, 85), (max(sg*98, sg*300), 30, 725), 2.); s.ell(p(144, -48, 654), (38, 42, 46), 14, mir=False); s.path([p(148, -50, 640), p(190, -40, 556), e], (34, 27, 21), 12); s.ell(p(180, -50, 586), (23, 27, 56), 18, R=rot('y', sg*-20), mir=False)
        s.ell(p(224, -25, 460), (17, 15, 24), 12, mir=False); s.path([e, p(240, -100, 386), w], (19.5, 23, 16), 12); s.ell(p(238, -82, 404), (23, 24, 52), 18, R=rot('x', 42), mir=False)
        flesh_(s, w, [(p(234, -240, 222), p(214, -286, 126), p(8, -16, 0)), (p(250, -238, 212), p(246, -272, 104), p(6, -18, 0)), (p(264, -224, 212), p(266, -236, 110), p(8, -16, 0)), (p(273, -204, 222), p(284, -200, 144), p(9, -10, 0)), (p(228, -206, 258), p(200, -238, 188), p(-8, -8, 0))], 16, 10.5, p(250, -212, 252))
        out.append(('Arm'+k, [s.ell(p(*q), (7.2, 7.4, 9.), 4, mir=False) for q in ((214, -285, 129), (246, -271, 107), (266, -235, 113), (283, -199, 147), (201, -237, 191))] and rough(s, ((40, 1.), (16, .5)), 3), .125))
    # 頭：伏せたまぶた、つぶれた鼻、大きく開いた口
    s = Field((-100, -310, 650), (100, -60, 905), 1.9); E = s.ell; s.path([(0, -168, 740), (0, -110, 712), (0, -70, 700)], (54, 56, 58), 16); E((0, -200, 812), (81, 76, 84), 8, mir=False); E((0, -228, 750), (74, 54, 54), 16, mir=False); E((0, -234, 692), (60, 44, 28), 14, mir=False)
    s.path([(-62, -240, 818), (-34, -268, 822), (0, -272, 812), (34, -268, 822), (62, -240, 818)], (9, 12, 9, 12, 9), 12); E((0, -276, 768), (23, 17, 18), 9, mir=False); s.path([(0, -268, 806), (0, -280, 782)], (9, 12), 8); E((56, -236, 762), (20, 20, 18), 12)
    E((42, -262, 789), (25, 20, 18), 7, sub=True); E((10, -291, 765), (5.5, 7, 7.5), 3, R=rot('y', 20), sub=True)
    s._put(lambda x, y, z: np.sqrt((x/56)**2+(z-(717-.0052*x*x))**2/17**2+((y+262)/48)**2)*17-17, (-58, -312, 690), (58, -210, 738), 4, True)      # 口
    s.path([(-58, -244, 706), (-34, -272, 730), (0, -281, 738), (34, -272, 730), (58, -244, 706)], (7, 8.5, 9, 8.5, 7), 5); s.path([(-58, -244, 704), (-32, -266, 696), (0, -273, 694), (32, -266, 696), (58, -244, 704)], (7, 8, 8, 8, 7), 5)
    for i in range(3): s.path([(-44, -258+i*4, 838+i*13), (0, -272+i*5, 834+i*14), (44, -258+i*4, 838+i*13)], (2.5, 3.6, 2.5), 5)      # 額のしわ
    s.path([(24, -272, 750), (48, -256, 738), (66, -232, 716)], (3, 4, 3), 6, mir=True); out.append(('Head', rough(s, ((30, .9), (12, .6)), 5), .16))
    s = Field((-68, -285, 768), (68, -236, 812), 1.3); E = s.ell; E((42, -249, 788), (18, 16, 15.5), 1); out.append(('Eye', s, .012))
    s = Field((-72, -292, 766), (72, -232, 816), 1.3); s.ell((42, -249, 789), (23, 19, 18.5), 1); s._put(lambda x, y, z: np.maximum(np.abs(z-(780-.0009*(np.abs(x)-42)**2))-3.2+.0050*(np.abs(x)-42)**2, y+254), (-64, -282, 778), (64, -254, 792), 2, True); s.ell((42, -249, 788), (18.6, 16.6, 16), 1, sub=True); s._put(lambda x, y, z: y+244, (-72, -300, 766), (72, -244, 816), 2) if 0 else None; out.append(('Lid', s, .035))
    T = [(0, -226, 712), (0, -262, 714), (0, -290, 706), (0, -303, 682), (0, -300, 630), (0, -290, 560), (0, -280, 470), (0, -272, 370), (0, -266, 260), (0, -264, 160), (0, -270, 90), (0, -284, 46), (-12, -304, 20), (-30, -322, 11), (-54, -338, 9)]
    out.append(('Tongue', tube(T, (24, 27, 28, 28, 27, 26, 25, 25, 25, 25, 25, 26, 30, 32, 14), (8, 9, 10, 10, 9, 9, 9, 9, 9, 8.5, 8, 7.5, 6.5, 5, 2), (1, 0, .01), 8, 44), None))
    # 頭にかぶった手拭い：肩まで垂れ、前は顔の形に開く
    L = [(0, -158, 918, 26, 26), (0, -160, 906, 62, 66), (0, -164, 880, 88, 104), (0, -162, 840, 101, 118), (0, -152, 790, 110, 120), (0, -138, 740, 124, 124), (0, -122, 690, 137, 134), (0, -118, 640, 130, 136), (0, -120, 590, 118, 134)]; s = Field((-160, -300, 585), (160, 40, 935), 2.2); s.loft(L[3:], 4, mir=False, p=2.1); s.ell((0, -162, 836), (101, 118, 84), 10, mir=False); X, Y, Z = grid(s); a = np.arctan2(X, -(Y+145)); dn = np.clip((880-Z)/220, 0, 1); fold = (3.2*np.sin(a*9+Z*.012)+2.2*np.sin(a*17+1.3-Z*.02)+1.4*np.sin(a*29))*dn; s.f = s.f+fold*(np.abs(s.f) < 24)
    s.f = np.maximum(s.f, -(s.f+7.5)); aa = np.abs(a); lo = np.interp(aa, (0, .55, .8, 1., 1.25, 1.7, 2.4, 3.15), (604, 602, 606, 640, 680, 686, 700, 714))+7*np.sin(a*23+.6)+6*np.sin(a*41)+4*np.sin(a*67); s.f = np.maximum(s.f, (lo-Z)*.8)
    arch = np.interp(Z, (590, 640, 700, 760, 820, 850, 872, 886), (56, 62, 70, 78, 75, 62, 40, 1))+2.5*np.sin(Z*.21)+2*np.sin(Z*.09+X*.02); s.f = np.maximum(s.f, np.where(Y < -165, np.minimum(arch-np.abs(X), 886+3*np.sin(X*.2)-Z), -30.)); out.append(('Hood', s, .125))
    # 桶の板の胴と、肩の帯板
    o = []; th = np.linspace(-np.pi, np.pi, 24)[:-1]
    for i, t in enumerate(th):
        f_ = .5+.5*np.cos(t); sd = abs(np.sin(t))**3; hi = 92+26*(1-f_)-50*sd+g.uniform(-10, 10); lw = -92-8*(1-f_)+g.uniform(-8, 8); r = 1.0+.02*(i % 2); Z_ = np.linspace(lw, hi, 5); P = [taga(t+.018*np.sin(i*3), v, r) for v in Z_]; q = (taga(t+.02, 0)-taga(t-.02, 0)); w = np.linalg.norm(q)/.04*(2*np.pi/23)*.5*.985; o.append(slab(P, un(q), w, 7., i, 7.))
    for sg in (1, -1):
        for j, x in enumerate((74, 92)): P = pchip(range(6), [(sg*(x+2), -122, 588), (sg*(x+2), -128, 640), (sg*(x+4), -112, 698), (sg*(x+2), -60, 722), (sg*x, 14, 716), (sg*(x-6), 84, 664)])(np.linspace(0, 5, 11)); o.append(slab(P, (1., .05*sg, 0), 10.5, 5.5, 40+j, 3.))
    out.append(('Barrel', join(o), None)); o = []
    for v, r_ in ((-62, 5.4), (-52, 5.), (26, 5.2), (36, 4.6)): o.append(pipe([taga(t, v+4*np.sin(t*3+v), 1.085) for t in np.linspace(0, 2*np.pi, 40)], r_, 5, 34))
    belt = lambda t, z, r=1.: (r*121*np.sin(t), 50-r*106*np.cos(t), z-14*np.cos(t)+3*np.sin(t*4+z))
    for z in (444, 430, 418): o.append(pipe([belt(t, z) for t in np.linspace(0, 2*np.pi, 38)], 8, 5, 34))
    for sg, l in ((1, 100), (-1, 92)): o.append(pipe([(sg*40, -58, 414), (sg*52, -70, 392), (sg*(62+6*sg), -76, 414-l*.6), (sg*(66+4*sg), -72, 414-l)], (7, 7, 6.5, 4), 6, 12))
    o.append(pipe([belt(-2.75, 440), (-54, 162, 404), (-60, 172, 366)], (7, 7, 4), 6, 9)); o += [pipe([belt(1.75, 432, 1.03), (140, 66, 412), (156, 62, 398)], 3, 4, 7), pipe([belt(-2.2, 436, 1.03), (-108, 128, 412), (-112, 130, 392)], 3, 4, 7)]
    for sg in (1, -1): o += [pipe([(sg*(83+9*np.cos(a)*2.2), -128-12*np.sin(a), 604+7*np.cos(a*.5)) for a in np.linspace(0, 6.28, 14)], 3.4, 5, 16), pipe([(sg*(82+22*np.cos(a)), 74+13*np.sin(a), 680+6*np.sin(a)) for a in np.linspace(0, 6.28, 14)], 3.4, 5, 16)]
    out.append(('Rope', join(o), None))
    s = Field((-165, -100, 170), (165, 185, 510), h); L = [(0, 60, 176, 136, 108), (0, 58, 260, 134, 106), (0, 56, 330, 130, 104), (0, 52, 400, 120, 102), (0, 50, 450, 114, 98), (0, 40, 505, 113, 102)]; s.loft(L, 4, mir=False, fold=9, nf=11, seed=6); i_ = Field(s.lo, s.lo+s.h*(s.n-1), h); i_.loft([(a, b, c-6, e-7, f-7) for a, b, c, e, f in L], 4, mir=False, fold=9, nf=11, seed=6); m = tuple(slice(0, min(a, b)) for a, b in zip(s.f.shape, i_.f.shape)); s.f[m] = np.maximum(s.f[m], -i_.f[m])      # 腰の布：前と後ろに長く、ももの上は短い
    X, Y, Z = grid(s); a = np.arctan2(X, -(Y-56)); aa = np.abs(a); lo = np.interp(aa, (0, .5, .72, 1., 1.6, 2., 2.5, 3.15), (212, 226, 300, 342, 340, 262, 226, 206))+15*np.sin(a*13+.4)+12*np.sin(a*29+2)+7*np.sin(a*47); s.f = np.maximum(s.f, (lo-Z)*.75); out.append(('Skirt', s, .16))
    # 束子と湯札
    R = rot('y', -17); c = A([166., 62, 354]); bx = lambda c, r, R, p=4.: (lambda s_: s_)((c, r, R, p)); s = Field((110, 10, 290), (225, 115, 425), 1.8)
    def rbox(s, c, r, R, e=5.): s._put(lambda x, y, z: (lambda q: np.sqrt(sum(np.maximum(np.abs(q[j])-r[j]+e, 0)**2 for j in range(3)))+np.minimum(np.maximum.reduce([np.abs(q[j])-r[j]+e for j in range(3)]), 0)-e)([(x-c[0])*R[0, j]+(y-c[1])*R[1, j]+(z-c[2])*R[2, j] for j in range(3)]), c-max(r)*1.2, c+max(r)*1.2, 2)
    rbox(s, c, (8, 27, 48), R, 6.); out.append(('Wood', s, .012)); o = []
    for i in range(11):
        for j in range(5): b = c+R @ A([7., (j-2)*10.5, (i-5)*8.4]); o.append(pipe([b, b+R @ A([24+g.uniform(-3, 3), (j-2)*3, (i-5)*1.5+g.uniform(-2, 2)])], (4.6, 3.2), 4, 2))
    out.append(('Brush', join(o), None)); R2 = rot('y', 6) @ rot('x', -6); s = Field((-165, 90, 275), (-65, 175, 412), 1.8); rbox(s, A([-114., 134, 342]), (30, 8, 52), R2, 5.); s.cap((-114, 110, 384), (-114, 160, 384), 6, 6, 1, mir=False, sub=True); out.append(('Tag', s, .012)); return out


def flesh_(*a): from ch6_shape import flesh; return flesh(*a)


# ---------- 化け狸（「横」の絵は 70 度から。足と手の横のずれから計算した） ----------
BK_J = dict(sh=(150, 18, 628), el=(222, -4, 478), wr=(236, -70, 368), hip=(88, 10, 290), kn=(108, 4, 180), an=(102, 34, 84))
BK_TAIL = ((0, 130, 345), (0, 200, 262), (0, 246, 188), (0, 288, 136), (0, 322, 104))
BK_HAT = (A([0, -6, 806.]), 11.5)      # 笠（茶釜の蓋）の縁の中心と、後ろへの傾き


def lathe(prof, seg, wob=None):
    """ろくろ：prof (半径, 高さ) の並びを回す。wob(角, 半径, 高さ) → (半径, 高さ)。両端が半径 0 なら閉じる"""
    a = np.arange(seg)*2*np.pi/seg; V = []; m = len(prof)
    for r, z in prof:
        for t in a: q = wob(t, r, z) if wob else (r, z); V.append((q[0]*np.sin(t), -q[0]*np.cos(t), q[1]))
    F = [f for i in range(m-1) for j in range(seg) for a_, b, c, d in ((i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j),) for f in ((a_, b, c), (a_, c, d))]
    return A(V), A(F, np.int32)


def flow(s, amp, l=(9, 9, 46), seed=0, shear=(0, 0)):
    """毛並みの筋：l の長い向きに流れる、細い凹凸"""
    g = np.random.default_rng(seed); m = [max(4, int(k*s.h/q)+4) for k, q in zip(s.n, l)]; q = g.normal(size=m).astype(np.float32); I = [np.arange(k, dtype=np.float32)*s.h/w for k, w in zip(s.n, l)]; w = np.clip(1-np.abs(s.f)/18, 0, 1); i = np.nonzero(w > 0)
    c = [I[0][i[0]]+shear[0]*I[2][i[2]], I[1][i[1]]+shear[1]*I[2][i[2]], I[2][i[2]]]; o = ndi.map_coordinates(q, c, order=1, mode='wrap'); s.f[i] += (amp*w[i]*o).astype(np.float32); return s


def tufts8(V, F, pick, D, n, L, w, seed, gap=.8, lift=.28):
    """寝た毛の房：面の上に、先の細い房を植える。pick(点, 向き) → 植える所, D(点) → 流れる向き"""
    g = np.random.default_rng(seed); N = normals(V, F); i = np.flatnonzero(pick(V, N)); g.shuffle(i); C, o = [], []
    for j in i:
        if len(C) >= n: break
        if C and np.linalg.norm(A(C)-V[j], axis=1).min() < w*gap*2: continue
        C.append(V[j]); u = un(N[j]); d = un(D(V[j])+g.normal(size=3)*.16); d = un(d-u*(d@u)*.92); b = un(np.cross(u, d)); l, q = L*g.uniform(.7, 1.3), w*g.uniform(.75, 1.2); p = V[j]-u*q*.45; e = un(d+u*lift)
        P = [p-b*q, p+u*q*.62, p+b*q, p+e*l*.52-b*q*.72, p+e*l*.52+u*q*.42, p+e*l*.52+b*q*.72, p+un(d+u*lift*.45)*l+b*q*g.uniform(-.7, .7)]
        f = A([(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4), (3, 4, 6), (4, 5, 6)], np.int32); q_ = A(P); f = f if np.cross(q_[1]-q_[0], q_[4]-q_[0])@(u-b) > 0 else f[:, ::-1]; o.append((q_, f))
    from mob_shape import join; return join(o)


def ropes8():
    """縄の芯の道筋と太さ。色（撚りの溝）も、ここから計算する"""
    f = lambda P, m: pchip(np.linspace(0, 1, len(P)), A(P, float))(np.linspace(0, 1, m))
    return [(A([belt8(t) for t in np.linspace(.10, 2*np.pi-.10, 52)]), 14.5), (f([(26, -188, 372), (16, -204, 386), (-10, -208, 384), (-28, -198, 370), (-16, -206, 357), (12, -207, 360), (28, -194, 374)], 13), 11.5),
            (f([(20, -196, 366), (-10, -206, 358), (-40, -204, 348), (-58, -200, 324), (-60, -198, 298)], 12), 11), (f([(-8, -198, 372), (18, -206, 364), (40, -202, 346), (50, -198, 320), (54, -196, 298)], 12), 11)]


def coin(c, d, R=21, seg=12):
    d = un(A(d, float)); u = un(np.cross([0, 0, 1.], d)); w = np.cross(d, u); a = np.arange(seg)*2*np.pi/seg; ho = 6.5/np.maximum(np.abs(np.cos(a)), np.abs(np.sin(a))); V = []
    for r, h in ((R, -2), (R, 2), (R*.82, 1.6), (ho, 1.4), (ho, -1.4), (R*.82, -1.6), (R, -2)): V += list(A(c)+np.outer(np.cos(a)*r, u)+np.outer(np.sin(a)*r, w)+d*h)
    F = [f for i in range(6) for j in range(seg) for p, q, s, t in ((i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j),) for f in ((p, q, s), (p, s, t))]; from mob_shape import vol; V, F = A(V), A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def belt8(t, k=0.): c = np.cos(t); return A([(175+k)*np.sin(t), 3-(182+k)*c, np.interp(c, (-1, -.3, .2, 1), (426, 420, 412, 374))])


def hat8(at, tilt=0.):
    """笠＝茶釜の蓋。縁は反り、三か所欠ける。化け狸と茶釜で、同じ物を使う（見分けの手がかりにしない）"""
    from mob_shape import vol
    o_, i_ = [(218, -4), (219, 4), (200, 17), (178, 37), (146, 59), (112, 74), (81, 84), (80, 94), (70, 100), (14, 104), (12, 113), (22, 117), (24, 124), (17, 130), (0, 132)], [(0, 86), (70, 80), (130, 57), (180, 22), (204, -2), (218, -4)]
    def wob(t, r, z):
        k = 1+(.012*np.sin(3*t+.5)+.008*np.sin(5*t+2))*(r > 90); z += (r/218)**4*(3*np.sin(2*t+1)+2*np.sin(5*t)); bite = sum(np.exp(-((((t-q+np.pi) % (2*np.pi))-np.pi)/.055)**2) for q in (2.55, 5.6, .95)); return (r*k-(16*bite if r > 205 else 0), z)
    v, f = lathe(i_+o_[1:], 30, wob); R = rot('x', -tilt); R = R if (R @ A([0, 0, 1.]))[1] >= 0 else R.T; f = f if vol(v, f) > 0 else f[:, ::-1]; return v @ R.T+A(at, float), f


def bakedanuki(d, trim, h=2.3):
    from mob_shape import join, tube, vol
    out = []; g = np.random.default_rng(18); fu = []
    # 胴・足：腹は丸く前へ出し、胸との境に一本のくびれ
    s = Field((-215, -205, 30), (215, 215, 775), h); E = s.ell
    s.loft([(0, 28, 755, 84, 82), (0, 24, 700, 104, 92), (0, 28, 640, 132, 112), (0, 24, 600, 142, 126), (0, 20, 552, 146, 134), (0, 6, 505, 154, 154), (0, 3, 455, 160, 166), (0, 2, 400, 154, 162), (0, 4, 340, 148, 156), (0, 10, 280, 140, 134), (0, 16, 232, 104, 100)], 10, mir=False, p=2.05)
    E((50, -84, 612), (62, 40, 54), 16); E((0, -16, 462), (142, 158, 104), 14, mir=False); s.path([(-100, -112, 546), (-50, -136, 548), (0, -142, 560), (50, -136, 548), (100, -112, 546)], 5, 12) if 0 else None
    s._put(lambda x, y, z: np.sqrt(((z-(552+.0016*(np.abs(x)-0)**1.0*0-.0012*x*x*0))/7)**2+((y+146+(-.0040)*x*x*-1)/16)**2)*7-7, (-110, -190, 535), (110, -90, 570), 8, True); s.ell((0, -178, 420), (5, 7, 4), 4, mir=False, sub=True)
    s.path([(86, 10, 300), (106, 6, 212), (106, 18, 142), (103, 32, 92), (102, 34, 66)], (84, 73, 48, 37, 36), 14, mir=True); E((104, 40, 120), (34, 34, 52), 14)
    s.f = np.maximum(s.f, (52-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); flow(s, 2.3, (8, 8, 44), 1); rough(s, ((60, 1.6), (24, .8)), 1); body = clean(*s.mesh(.5), 300); out.append(('Body', s, .24))
    fu.append(tufts8(*body, lambda V, N: (V[:, 2] < 292) & (V[:, 2] > 96) & (np.abs(V[:, 0]) > 20), lambda p: A([np.sign(p[0])*.18, .05, -1.]), 126, 50, 7.5, 2))
    fu.append(tufts8(*body, lambda V, N: (V[:, 2] < 260) & (V[:, 2] > 200) & (np.abs(V[:, 0]) < 60) & (N[:, 1] < -.2), lambda p: A([0, .1, -1.]), 26, 46, 7.5, 3))
    fu.append(tufts8(*body, lambda V, N: (np.abs(V[:, 0]) < 90) & (V[:, 2] > 585) & (V[:, 2] < 690) & (N[:, 1] < -.5), lambda p: A([p[0]*.004, 0, -1.]), 22, 42, 7, 4, 1.1, .10))
    # 腕：袖の中から、内へゆるく握った手まで
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*110, sg*300), -170, 262), (max(sg*110, sg*300), 90, 690), 2.); s.path([p(150, 18, 628), p(200, 8, 540), p(222, -4, 478), p(234, -42, 418), p(236, -66, 372)], (44, 42, 42, 36, 30), 14); s.ell(p(231, -84, 344), (31, 26, 36), 14, mir=False)
        for (x, y, z), (x1, y1, z1), (x2, y2, z2) in (((246, -100, 332), (246, -116, 306), (232, -114, 290)), ((232, -106, 326), (228, -122, 300), (214, -116, 286)), ((216, -102, 326), (210, -114, 304), (198, -106, 292)), ((252, -84, 330), (256, -94, 304), (244, -98, 288)), ((206, -84, 348), (190, -100, 332), (184, -106, 312))):
            s.path([p(231, -84, 344), p(x, y, z), p(x1, y1, z1), p(x2, y2, z2)], (15, 11.5, 10.5, 8), 5)
        flow(s, 1.7, (8, 8, 36), 5); arm = clean(*s.mesh(.5), 300); out.append(('Arm'+k, s, .085)); fu.append(tufts8(*arm, lambda V, N: (V[:, 2] < 470) & (V[:, 2] > 362), lambda q: A([sg*.12, -.30, -1.]), 50, 42, 6.5, 6+sg)); o = []
        for a, b, c in (((232, -114, 290), (225, -115, 280), (212, -108, 268)), ((214, -116, 286), (207, -115, 277), (195, -108, 268)), ((198, -106, 292), (191, -104, 283), (181, -96, 276)), ((244, -98, 288), (238, -101, 278), (226, -98, 267)), ((184, -106, 312), (181, -108, 301), (184, -106, 288))): o.append(pipe([p(*a), p(*b), p(*c)], (6.4, 5, .6), 4, 4))
        out.append(('Claw'+k, join(o), None))
    # 頭：平たい額、幅広のほお、短い鼻先
    s = Field((-135, -190, 660), (135, 130, 880), 1.9); E = s.ell; E((0, 4, 782), (100, 102, 78), 10, mir=False); E((64, -26, 742), (54, 56, 46), 22); E((0, -40, 726), (84, 68, 40), 20, mir=False); s.path([(0, -78, 760), (0, -112, 750), (0, -142, 744)], (47, 38, 27), 14); E((20, -128, 734), (24, 28, 18), 10); E((0, -114, 714), (34, 40, 17), 10, mir=False)
    s.path([(0, -66, 812), (0, -100, 786), (0, -134, 762)], (34, 24, 15), 14); s.path([(22, -96, 808), (50, -84, 812), (82, -52, 794)], (12, 14, 11), 14, mir=True); E((38, -106, 781), (17, 15, 12), 9, sub=True)
    s.path([(0, -172, 722), (0, -160, 716), (20, -152, 713), (42, -128, 711), (62, -96, 720)], (2.6, 3, 3, 3, 1.5), 4, mir=False); s.f = s.f
    E((102, -16, 816), (25, 13, 28), 8, R=rot('y', 14)); E((104, -30, 817), (16, 13, 19), 4, R=rot('y', 14), sub=True)
    for q in (1, -1): s.path([(0, -166, 720), (q*20, -155, 714), (q*42, -130, 711), (q*64, -96, 720)], (2.2, 2.6, 2.6, 1.), 3) if 0 else [s.cap(a, b, 2.6, 2.6, 3, mir=False, sub=True) for a, b in zip([(0, -168, 721), (q*20, -156, 714), (q*42, -133, 711)], [(q*20, -156, 714), (q*42, -133, 711), (q*64, -100, 721)])]
    flow(s, 1.5, (7, 30, 11), 9); head = clean(*s.mesh(.5), 300); out.append(('Head', s, .148))
    fu.append(tufts8(*head, lambda V, N: (np.abs(V[:, 0]) > 72) & (V[:, 2] < 800) & (V[:, 1] > -74) & (V[:, 1] < 60), lambda p: A([np.sign(p[0])*.75, .40, -.80]), 92, 42, 6.5, 11, .7, .42)); fu.append(tufts8(*head, lambda V, N: (V[:, 2] < 716) & (V[:, 1] > -104) & (np.abs(V[:, 0]) < 84), lambda p: A([p[0]*.006, .10, -1.]), 36, 40, 6.5, 12, .9, .3))
    s = Field((-30, -194, 722), (30, -134, 772), 1.2); E = s.ell; E((0, -160, 750), (18, 15, 13.5), 1, mir=False); E((0, -162, 741), (9, 11, 10), 7, mir=False); E((8.5, -174, 748), (4.2, 5, 3.6), 2, R=rot('y', -24), sub=True); s.cap((0, -178, 744), (0, -174, 730), 1.5, 1.5, 2, sub=True, mir=False); out.append(('Nose', s, .022))
    s = Field((-58, -124, 762), (58, -78, 800), 1.1); s.ell((38, -100, 781), (11, 10, 10.5), 1); out.append(('Eye', s, .012)); s = Field((-64, -130, 760), (64, -76, 804), 1.1); s.ell((38, -100, 781), (15, 13, 14), 1); s._put(lambda x, y, z: np.maximum(np.abs(z-(780-.007*(np.abs(x)-38)**2))-6.4+.028*(np.abs(x)-38)**2, y+104), (-56, -126, 770), (56, -104, 792), 1.5, True); s.ell((38, -100, 781), (11.5, 10.5, 11), 1, sub=True); out.append(('Lid', s, .03))
    o = []
    for sg in (1, -1):      # ひげ
        for i, (y, z, dz, L) in enumerate(((-146, 740, .16, 62), (-140, 733, -.10, 70), (-136, 727, -.36, 60), (-130, 736, .02, 74))): b = A([sg*(23+i*2), y, z]); e = un([sg*1., .50, dz]); o.append(pipe([b, b+e*L*.5+A([0, 0, 3]), b+e*L+A([0, 0, -6])], (.9, .8, .2), 3, 4))
    out.append(('Whisk', join(o), None))
    # 尾：太く、先だけ黒い
    s = Field((-95, 90, 40), (95, 385, 400), h); s.path(BK_TAIL, (40, 58, 62, 55, 26), 22); flow(s, 2.4, (9, 9, 40), 14, (0, 1.1)); tail = clean(*s.mesh(.5), 300); out.append(('Tail', s, .085)); T = A(BK_TAIL, float)
    fu.append(tufts8(*tail, lambda V, N: V[:, 1] > 175, lambda p: un(T[min(4, 1+int(np.linalg.norm(T-p, axis=1).argmin()))]-T[max(0, int(np.linalg.norm(T-p, axis=1).argmin())-1)]), 130, 46, 7.5, 15, .8, .20)); out.append(('Fur', join(fu), None))
    # 野良着：前を開けた藍の一枚。袖口と裾はほつれる
    s = Field((-312, -205, 215), (312, 235, 765), h); C = [(0, 52, 762, 66, 66), (0, 48, 735, 84, 76), (0, 36, 700, 116, 104), (0, 30, 640, 150, 128), (0, 27, 600, 160, 144), (0, 18, 540, 167, 157), (0, 5, 460, 175, 180), (0, 2, 414, 166, 174), (0, 6, 372, 169, 176), (0, 16, 320, 180, 184), (0, 24, 270, 190, 190), (0, 28, 222, 198, 194)]; s.loft(C, 6, mir=False, p=2.05)
    X, Y, Z = grid(s); a = np.arctan2(X, -(Y-10)); wv = np.clip((410-Z)/120, 0, 1); s.f = s.f+wv*(5*np.sin(a*9+.6)+3*np.sin(a*17+2)); q = np.exp(-((Z-452)/26)**2); s.f = s.f-q*(3+4*np.sin(a*11+Z*.05))      # 裾のひだと、帯の上のたるみ
    s.path([(112, 32, 664), (150, 20, 618), (193, 8, 540), (223, -3, 452), (241, -8, 392)], (52, 57, 61, 64, 66), 20, mir=True); ax_ = np.abs(X); s.f = s.f+np.clip((ax_-150)/40, 0, 1)*np.clip((590-Z)/90, 0, 1)*2.6*np.sin(np.arctan2(Y, ax_-(196+(540-Z)*.38))*7+Z*.02); flow(s, 3.4, (24, 24, 120), 22, (.18, 0)); flow(s, 1.5, (12, 12, 70), 23, (-.2, .1))
    s.f = np.maximum(s.f, -(s.f+7.5)); e_ = np.interp(Z, (222, 300, 372, 420, 500, 560, 620, 690, 720, 765), (100, 106, 100, 100, 108, 100, 95, 96, 112, 140))+2*np.sin(Z*.21)+1.5*np.sin(Z*.5); s.f = np.maximum(s.f, np.where(Y < 0, e_-ax_, -30.)); yc = np.interp(Z, (600, 640, 660, 700, 740, 765), (-90, -46, -28, 32, 92, 112)); s.f = np.maximum(s.f, np.where((ax_ < 122) & (Z > 600), (yc-Y)*.7, -30.)); s.f = np.maximum(s.f, (Z-746)*.9)
    hem = np.interp(np.abs(a), (0, .55, .8, 1.3, 2.0, 2.6, 3.0, 3.15), (240, 236, 246, 262, 262, 276, 300, 312))+np.interp(np.sin(a*8.5+.7)+.6*np.sin(a*19+1), (-1.6, 0, 1.6), (-16, 2, 14))+5*np.sin(a*47); tor = ax_ < 176+np.clip(430-Z, 0, 85)*.10+np.clip(345-Z, 0, 30)*.8; s.f = np.maximum(s.f, np.where(tor | (Z < 380), hem-Z, -30.)*.8); b_ = np.arctan2(Y, ax_-228); sl = 402+(ax_-175)*.56+7*np.sin(b_*6+1)+6*np.sin(b_*13)+4*np.sin(b_*23); s.f = np.maximum(s.f, np.where(~tor & (Z < 520), (sl-Z)*.85, -30.)); out.append(('Coat', s, .26))
    # 縄帯・結び目・房・銭・笠の紐
    o = [pipe(P, r_, 7 if i == 0 else 6, len(P)) for i, (P, r_) in enumerate(ropes8())]
    for x, y in ((-60, -198), (54, -196)):
        o.append(pipe([(x, y, 303), (x, y, 297)], (12.5, 12.5), 7, 2))
        for i in range(7): t = i*2*np.pi/6; r = 0 if i == 6 else 1; o.append(pipe([(x+r*6*np.cos(t), y+r*6*np.sin(t), 302), (x+r*11*np.cos(t), y+r*11*np.sin(t), 283), (x+r*17*np.cos(t)+g.uniform(-3, 3), y+r*14*np.sin(t), 266+g.uniform(-5, 6))], (5.5, 5, 1.2), 4, 4))
    out.append(('Rope', join(o), None)); cy = lambda z: A([106, -152-(330-z)*.02, z]); dn = A([.46, -.88, .05]); out.append(('Coin', join([coin(cy(z), dn) for z in (328, 283, 238)]), None))
    o = [pipe([belt8(.62, 13), belt8(.62, 17)-A([0, 0, 22]), cy(338)+dn*3, cy(326)+dn*3], 2.2, 3, 6), pipe([belt8(.58, 13), belt8(.60, 17)-A([0, 0, 22]), cy(338)-dn*3, cy(326)-dn*3], 2.2, 3, 6), pipe([cy(318)+dn*2, cy(306)+dn*4, cy(293)+dn*2], 2.4, 4, 4), pipe([cy(273)+dn*2, cy(261)+dn*4, cy(248)+dn*2], 2.4, 4, 4)]
    for sg in (1, -1): o.append(pipe([(sg*100, 20, 846), (sg*112, 6, 790), (sg*116, -12, 746), (sg*96, -44, 708), (sg*50, -92, 680), (sg*6, -116, 668)], 3.2, 3, 10)); o.append(pipe([(0, -118, 666), (sg*16, -126, 668), (sg*21, -128, 648), (sg*13, -126, 634), (sg*6, -124, 648), (0, -120, 664)], 2.8, 3, 9)); o.append(pipe([(0, -120, 664), (sg*8, -130, 636), (sg*11, -136, 606+sg*3)], (2.8, 2.8, 2), 4, 5))
    # 手桶
    c0, ax3 = A([212., 82, 304]), un([-.20, -.16, .96]); u3 = un(np.cross([0, 1., 0], ax3)); v3 = np.cross(ax3, u3); M = np.stack([u3, v3, ax3], 1); sg_ = 28; ear = lambda t: max(np.cos((t-1.35)), np.cos(t-1.35-np.pi))
    v, f = lathe(((0, -56), (45, -58), (48, -60), (56, 58), (50, 59), (43, -46), (0, -46)), sg_, lambda t, r, z: (r-(1.6 if int(round(t/(2*np.pi/sg_))) % 2 == 0 and r > 45 else 0), z+(22 if z > 50 and ear(t) > .93 else 1.5*np.sin(t*5) if z > 50 else 0))); out.append(('Pail', (v @ M.T+c0, f), None))
    ho = [];
    for z, r in ((26, 55.5), (-42, 50.5)): ho.append(pipe([c0+M @ A([r*np.sin(t), -r*np.cos(t), z]) for t in np.linspace(0, 2*np.pi, 21)], 4.4, 4, 21))
    out.append(('Hoop', join(ho), None)); E1, E2 = [c0+M @ A([52*np.sin(t), -52*np.cos(t), 71]) for t in (1.35, 1.35+np.pi)]
    o += [pipe([E1+A([0, 0, -6]), E1+A([0, -6, 10]), (E1+belt8(1.55, 16))/2+A([4, 0, -4]), belt8(1.55, 15)], 5, 5, 8), pipe([E2+A([0, 0, -6]), E2+A([0, 4, 8]), (E2+belt8(2.05, 16))/2+A([4, 2, -4]), belt8(2.05, 15)], 5, 5, 8)]; out.append(('Cord', join(o), None))
    # 笠：錆びた茶釜の蓋
    out.append(('Hat', hat8(BK_HAT[0], BK_HAT[1]), None))
    # 足と下駄
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*50, sg*210), -135, 44), (max(sg*50, sg*210), 95, 150), 1.9); s.path([p(102, 38, 112), p(102, 44, 78)], (36, 34), 14); s.path([p(100, 52, 74), p(114, -10, 76), p(130, -62, 66)], (30, 34, 26), 16); s.ell(p(132, -52, 64), (46, 34, 20), 14, mir=False); tp = ((97, -88), (120, -102), (144, -100), (167, -80))
        for x, y in tp: s.path([p(x*.7+36, y*.55-14, 70), p(x, y+12, 66), p(x+1, y, 59)], (16, 13.5, 11.5), 5)
        s.f = np.maximum(s.f, (47-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); flow(s, 1.0, (7, 24, 12), 30); out.append(('Foot'+k, s, .045)); yaw = np.radians(14); fw, sd = A([np.sin(yaw)*sg, -np.cos(yaw), 0]), A([np.cos(yaw), np.sin(yaw)*sg, 0]); c = A([sg*120., -14, 0]); o = []
        def bx(q, r, e=3.):
            V = []; s_ = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            for z, k_ in ((-1, e), (-1, 0), (1, 0), (1, e)):
                zz = z*r[2] if k_ else z*(r[2]-e)
                V += [q+sd*(a*(r[0]-k_))+fw*(b*(r[1]-k_))+A([0, 0, zz]) for a, b in s_]
            F = [f for i in range(3) for j in range(4) for a, b, c_, d_ in ((i*4+j, i*4+(j+1) % 4, i*4+4+(j+1) % 4, i*4+4+j),) for f in ((a, b, c_), (a, c_, d_))]+[(0, 2, 1), (0, 3, 2), (12, 13, 14), (12, 14, 15)]; V, F = A(V), A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])
        o.append(bx(c+A([0, 0, 37]), (48, 98, 10))); o += [bx(c+fw*q+A([0, 0, 14]), (43, 15, 14)) for q in (44, -50)]; out.append(('Geta'+k, join(o), None)); po = p(126, -84, 48)
        q = [pipe([po, p(124, -74, 82), p(150, -46, 92), p(170, -2, 74), p(166, 24, 46)], (6, 6.5, 7, 6.5, 5), 4, 9), pipe([po, p(122, -74, 82), p(96, -46, 98), p(74, -4, 78), p(70, 20, 46)], (6, 6.5, 7, 6.5, 5), 4, 9)]; out.append(('Strap'+k, join(q), None)); out.append(('Nail'+k, join([pipe([p(x+1, y-6, 62), p(x+2, y-17, 58), p(x+3, y-24, 48)], (6, 4.6, .6), 4, 4) for x, y in tp]), None))
    return out


# ---------- 茶釜（化け狸が化けた物と、空の偽物。形は三つとも同じ） ----------
KM_Z = 424.      # 蓋の縁の高さ


def kama(d, trim, h=2.6):
    from mob_shape import join
    s = Field((-350, -350, -4), (350, 350, 470), h); out = []
    P = [(0, 0, 44, 120, 120), (0, 0, 62, 190, 190), (0, 0, 110, 256, 256), (0, 0, 180, 290, 290), (0, 0, 236, 298, 298), (0, 0, 300, 284, 284), (0, 0, 352, 246, 246), (0, 0, 384, 212, 212), (0, 0, 402, 200, 200), (0, 0, 432, 202, 202)]
    s.loft(P, 6, mir=False, p=2.); s.loft([(0, 0, 210, 318, 318), (0, 0, 216, 336, 336), (0, 0, 226, 338, 338), (0, 0, 234, 312, 312)], 12, mir=False, p=2.)      # 羽
    for t in (0, 2.094, 4.189): c, n = np.cos(t+np.pi/2), np.sin(t+np.pi/2); s.path([(c*196, n*196, 88), (c*228, n*228, 44), (c*222, n*222, 6)], (40, 27, 22), 18)
    X, Y, Z = grid(s); a = np.arctan2(Y, X); R = np.hypot(X, Y); u = a*54/np.pi; row = (Z-248)/17.5; k = np.clip((Z-252)/8, 0, 1)*np.clip((352-Z)/8, 0, 1); u2 = u+.5*(np.floor(row) % 2); dot = np.clip(1-np.hypot((u2-np.round(u2))*2.1, (row-np.floor(row)-.5)*2.1), 0, 1); s.f = s.f-(k*dot**.7*5.5).astype(np.float32)      # 霰（あられ）の粒
    s.f = s.f+2.4*np.exp(-((Z-243)/2.6)**2)+1.8*np.exp(-((Z-361)/2.4)**2)
    for sg in (1, -1): s.path([(sg*250, -26, 326), (sg*292, -20, 340), (sg*296, 0, 344), (sg*292, 20, 340), (sg*250, 26, 326)], (18, 16, 16, 16, 18), 9)      # 鐶付
    s.f = np.maximum(s.f, -(s.f+13)) if 0 else s.f; s.loft([(0, 0, 330, 150, 150), (0, 0, 380, 180, 180), (0, 0, 445, 186, 186)], 3, mir=False) if 0 else None
    s._put(lambda x, y, z: np.maximum(np.hypot(x, y)-186, 372-z), (-186, -186, 372), (186, 186, 470), 3, True); s.f = np.maximum(s.f, (1.-Z)); rough(s, ((60, 1.2), (24, .9)), 31); out.append(('Kama', s, .72))
    for sg, k_ in ((1, 'L'), (-1, 'R')): out.append(('Wa'+k_, pipe([(sg*(303+9*np.cos(t)), 44*np.sin(t), 300+46*np.cos(t)) for t in np.linspace(0, 2*np.pi, 23)], 7.5, 6, 23), None))
    out.append(('Hat', hat8((0, 0, KM_Z)), None)); return out


# ---------- 雲外鏡（「横」の絵は 64 度から。鏡の楕円の細さから計算した）。手は無く、宙に浮く ----------
UG_Z, UG_R = 688., 154.      # 鏡の面の中心の高さと半径
UG_C = [(0, 30, 738, 44, 30), (0, 36, 722, 60, 38), (0, 36, 706, 76, 46), (0, 33, 684, 104, 54), (0, 28, 640, 128, 64), (0, 24, 600, 134, 70), (0, 14, 520, 116, 80), (0, 2, 450, 98, 82), (0, 4, 400, 110, 90), (0, 8, 300, 119, 100), (0, 18, 200, 132, 114), (0, 32, 110, 142, 132), (0, 42, 20, 148, 146)]
UG_S = [(116, 18, 668, 26, 40), (124, 14, 640, 34, 48), (138, 8, 595, 36, 52), (158, -10, 500, 40, 54), (172, -26, 420, 50, 56), (177, -36, 372, 54, 58), (166, -34, 300, 44, 52), (168, -30, 245, 34, 42), (170, -28, 200, 16, 24)]
UG_K = [(380, 430, 480, 560, 620, 660, 700, 722), (132, 130, 128, 142, 152, 142, 108, 78), (156, 140, 124, 98, 84, 72, 58, 48), (34, 30, 27, 26, 28, 32, 38, 38)]      # 肩掛け：高さ, 幅, 奥行き, 中心
UG_MB = [(-68, -50, -40, -30, -10, 10, 30, 45, 60, 74), (677, 685, 690, 694.5, 697.5, 697.5, 694.5, 688, 681.5, 677)], [(-68, -48, -30, -15, 0, 15, 30, 45, 58, 74), (676, 675, 667, 662.5, 660.5, 662, 666, 673, 677, 676)]      # 上まぶたの縁と、下まぶたの縁：設計図から測った
ug_zu, ug_zl = [lambda x, q=q: np.interp(x, *q) for q in UG_MB]
ug_y = lambda r: -68-8*(1-(np.asarray(r)/156.)**2)      # 鏡の面のふくらみ


def ug_on(a, z, off=0.):
    """着物の上の点。a=0 が前、+ が本人の左"""
    q = A(sorted(UG_C, key=lambda t: t[2]), float); cy, rx, ry = [float(pchip(q[:, 2], q[:, i])(np.clip(z, q[0, 2], q[-1, 2]))) for i in (1, 3, 4)]; return A([(rx+off)*np.sin(a), cy-(ry+off)*np.cos(a), z])


def ug_ropes():
    """組紐の芯の道筋・太さ・房の付く端。色の撚りも、ここから計算する"""
    f = lambda P, m: pchip(np.linspace(0, 1, len(P)), A(P, float))(np.linspace(0, 1, m)); o = []
    for z, w in ((458, 0.), (441, 1.3)): o.append((A([ug_on(t, z+4*np.sin(2*t+w), 7) for t in np.linspace(0, 2*np.pi, 40)]), 7.5, None))
    o.append((f([ug_on(-.72, 452, 12), ug_on(-.74, 420, 13), ug_on(-.72, 370, 11), ug_on(-.70, 318, 10)], 12), 7, 1)); o.append((f([ug_on(.50, 452, 13), ug_on(.52, 420, 15), ug_on(.50, 350, 12), ug_on(.46, 300, 11)], 12), 7, 1))
    o.append((f([ug_on(.62, 452, 12), ug_on(.86, 410, 14), ug_on(1.02, 362, 14), ug_on(1.12, 346, 14), ug_on(1.20, 366, 13), ug_on(1.16, 420, 12), ug_on(1.0, 455, 11)], 16), 6.5, None)); o.append((f([ug_on(-.6, 440, 13), ug_on(-.2, 424, 14), ug_on(.2, 426, 14), ug_on(.5, 444, 13)], 10), 6.5, None))
    o.append((f([ug_on(.40, 456, 11), ug_on(.52, 470, 15), ug_on(.64, 456, 18), ug_on(.52, 440, 17), ug_on(.42, 454, 13)], 10), 7.5, None))
    o.append((f([(80, -84, 250), (88, -92, 200), (93, -94, 150), (94, -92, 112)], 9), 6, 1))      # 裾の中から垂れる、長い一本
    B = lambda x, z, off=10: (lambda w, b, c: A([x, c+(b+off)*np.sqrt(max(0, 1-(x/(w+off))**2)), z]))(*[float(np.interp(z, UG_K[0], q)) for q in UG_K[1:]])      # 背中：肩掛けの上
    kn = B(-73, 632, 24); o.append((f([B(118, 676), B(104, 640), B(60, 606), B(8, 598), B(-36, 610), kn], 20), 7.5, None)); o.append((f([kn, B(-92, 668), B(-104, 698, 14), A([-104, -8, 702])], 9), 7.5, None)); o.append((f([kn, B(-108, 652), B(-122, 676, 14), A([-126, 0, 690])], 9), 7.5, None)); o.append((f([B(118, 676), A([126, 0, 690])], 4), 7.5, None))
    o.append((f([kn, B(-60, 580, 26), B(-20, 520, 26), B(24, 478, 20)], 14), 7, None)); o.append((f([kn, B(-70, 590, 27), B(-68, 500, 30), A([-68, 142, 420]), A([-66, 148, 352])], 18), 7, 1)); o.append((f([ug_on(np.pi-.50, 452, 12), ug_on(np.pi-.50, 400, 13), ug_on(np.pi-.48, 322, 12)], 10), 7, 1))
    o.append((f([kn+A([12, -4, 6]), kn+A([2, 9, 14]), kn+A([-13, 6, 3]), kn+A([-4, 9, -13]), kn+A([11, 7, -5]), kn+A([12, -2, 6])], 12), 8, None)); return o


def ungaikyo(d, trim, h=2.3):
    from mob_shape import join, tube, vol
    out = []; g = np.random.default_rng(21); im = d['front'].astype(np.float32).mean(2); G = float(d['ground']); vo = lambda v, f: (v, f if vol(v, f) > 0 else f[:, ::-1])
    # 額縁：輪郭と透かしは正面の絵、彫りの高低は絵の明るさから
    m = ndi.binary_fill_holes(d['m_front'][:, :]) & True; m = d['m_front'].astype(bool); zz, xx = np.mgrid[:m.shape[0], :m.shape[1]]; R_ = np.hypot(xx-388, G-zz-UG_Z); up = m & (G-zz > 590); up |= R_ < 196; lo_ = up[::-1]; T = np.zeros_like(up); k = int(round(2*(G-UG_Z))); r_ = np.arange(m.shape[0]); src = k-r_; ok = (src >= 0) & (src < m.shape[0]); fl = np.zeros_like(up); fl[r_[ok]] = up[src[ok]]; T = np.where(G-zz > 596, up, fl) & (R_ < 240)
    T = ndi.binary_opening(T, iterations=1); sd = ndi.gaussian_filter(ndi.distance_transform_edt(T)-ndi.distance_transform_edt(~T), .8); L = ndi.gaussian_filter(im, 2.4)-ndi.gaussian_filter(im, 15); L = ndi.gaussian_filter(np.clip(L, -30, 34)*T*(sd > 5), 1.2)*.17
    s = Field((-234, -112, 444), (234, -34, 936), 2.); X, Y, Z = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True); r = np.hypot(X, Z-UG_Z); co = [np.broadcast_arrays(G-Z, X+388)[i][:, 0, :] for i in (0, 1)]; e = ndi.map_coordinates(sd, co, order=1, mode='nearest')[:, None, :]; b = ndi.map_coordinates(L, co, order=1, mode='nearest')[:, None, :]
    pr = np.interp(r, (150, 156, 161, 166, 171, 178, 192, 208, 226), (6, 13, 16, 13, 5, 10, 16, 15, 6))+b*np.clip((r-168)/8, .25, 1)*np.clip((234-r)/12, 0, 1); s.f = np.maximum.reduce(np.broadcast_arrays(-e*.8, (151-r)*.9, -(Y+68+pr)*.72, Y+46-3*np.clip((190-r)/30, 0, 1))).astype(np.float32); out.append(('Frame', s, .355))
    # 鏡の面：ゆるくふくらむ一枚
    n_, rr = 40, (156, 118, 78, 40, 0.); v = [(q*np.sin(t), ug_y(q), UG_Z+q*np.cos(t)) for q in rr[:-1] for t in np.arange(n_)*2*np.pi/n_]+[(0, ug_y(0), UG_Z)]; f = [t_ for i in range(3) for j in range(n_) for a, b_, c, e_ in ((i*n_+j, i*n_+(j+1) % n_, (i+1)*n_+(j+1) % n_, (i+1)*n_+j),) for t_ in ((a, b_, c), (a, c, e_))]+[(3*n_+j, 3*n_+(j+1) % n_, 4*n_) for j in range(n_)]
    face = lambda v, f: (lambda v, f: (v, np.where((np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]])[:, 1] > 0)[:, None], f[:, ::-1], f)))(A(v, float), A(f, np.int32)); out.append(('Glass', face(v, f), None))
    ro = lambda x, z: np.hypot(x, z-UG_Z); v = [(2+q*np.sin(t), ug_y(ro(2+q*np.sin(t), 695+q*np.cos(t)))-1.6, 695+q*np.cos(t)) for q in (26, 13) for t in np.arange(20)*2*np.pi/20]+[(2, ug_y(7)-1.8, 695)]; f = [t_ for j in range(20) for t_ in ((j, (j+1) % 20, 20+(j+1) % 20), (j, 20+(j+1) % 20, 20+j), (20+j, 20+(j+1) % 20, 40))]; out.append(('Hitomi', face(v, f), None))      # 瞳：まぶたの下を滑る
    xs = np.linspace(-68, 74, 23); u = np.clip(1-((xs-3)/71)**2, 0, 1); zu = ug_zu(xs); v, f = [], []      # まぶた：上は瞬きで下りる
    for e0, e1 in ((zu, 682+54*u**.7),):
        o = len(v)
        for q in (0, .33, .66, 1.):
            for x, a, b_ in zip(xs, e0, e1): z = a+(b_-a)*q; v.append((x, ug_y(ro(x, z))-(8.6-7.4*q**2), z))
        f += [t_ for i in range(3) for j in range(22) for a, b_, c, e_ in ((o+i*23+j, o+i*23+j+1, o+(i+1)*23+j+1, o+(i+1)*23+j),) for t_ in ((a, b_, c), (a, c, e_))]
    out.append(('Lid', face(v, f), None))
    # 裏板：丸い縁・縦の板・桟と柱
    def bx(c, r):
        V = A([(c[0]+a*r[0], c[1]+b*r[1], c[2]+q*r[2]) for a in (-1, 1) for b in (-1, 1) for q in (-1, 1)], float); return vo(V, A([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)], np.int32))
    o = [pipe([(162*np.sin(t), -38, UG_Z+162*np.cos(t)) for t in np.linspace(0, 2*np.pi, 33)], 8.5, 5, 33)]
    for i in range(9): x = (i-4)*35.; l = np.sqrt(max(162**2-(abs(x)+4)**2, 900)); o.append(bx((x, -45+g.uniform(-1.5, 1.5), UG_Z), (17, 6, l)))
    o += [bx((0, -33, 772), (134, 6, 10)), bx((0, -33, 682), (156, 6, 10)), bx((78, -19, 700), (9, 9, 98)), bx((-78, -19, 700), (9, 9, 98)), bx((0, -33, 590), (120, 6, 10))]; out.append(('Ita', join(o), None))
    fuchi = []
    # 着物：手の無い、空の一枚。裾は裂けて垂れる
    def tear(a, n, lo, hi, seed, p=1.6):
        q = np.random.default_rng(seed); u = (a/(2*np.pi) % 1)*n; i = np.floor(u).astype(int) % n; t = np.abs(u-np.floor(u)-.5)*2; l = q.uniform(*lo, n)[i]; tp = q.uniform(*hi, n+1); j = np.where(u-np.floor(u) < .5, i, (i+1) % n); return l+(tp[j]-l)*t**p
    s = Field((-172, -124, 14), (172, 208, 748), h); s.loft(UG_C, 6, mir=False, p=2.1); X, Y, Z = grid(s); cy = np.interp(Z, [q[2] for q in UG_C[::-1]], [q[1] for q in UG_C[::-1]]); a = np.arctan2(X, -(Y-cy)); w = np.clip((440-Z)/160, 0, 1); s.f = s.f+w*(6*np.sin(a*8+.6+Z*.004)+3.4*np.sin(a*17+2)); q = np.clip((Z-470)/60, 0, 1)*np.clip((690-Z)/40, 0, 1); s.f = s.f+q*2.4*np.sin(a*7+Z*.05)
    flow(s, 3.2, (22, 22, 120), 3, (.12, 0)); flow(s, 1.5, (11, 11, 64), 4); s.f = s.f-3.2*np.exp(-((X-(-16+(400-Z)*.05))/3.)**2)*(Y < 0)*(Z < 445)*0; s.f = s.f+3.5*np.exp(-((X+14)/2.6)**2)*(Y < 0)*(Z < 445)      # 前の合わせ目
    s.f = np.maximum(s.f, -(s.f+6.5)); s.f = np.maximum(s.f, (Z-732)*.9); hem = tear(a+.1, 23, (34, 128), (150, 240), 5)+tear(a, 61, (0, 0), (0, 34), 6, 2.); s.f = np.maximum(s.f, (hem-Z)*.7); s.f = np.maximum(s.f, np.where((Y < 14) & (Z > 520), (Y+34)*-.8, -30.)); out.append(('Robe', s, .30)); suso = clean(*s.mesh(.5), 300)[0]      # 鏡の裏に当たる前身頃は切る
    # 肩掛け：背から垂れる、破れた上の一枚
    s = Field((-180, -40, 372), (180, 222, 726), h); s.loft([(0, c_, z_, w_, b_) for z_, w_, b_, c_ in zip(*UG_K)], 5, mir=False, p=2.1); X, Y, Z = grid(s); a = np.arctan2(X, Y-30); s.f = s.f+np.clip((700-Z)/120, 0, 1)*(4.5*np.sin(a*9+1+Z*.01)+2.4*np.sin(a*19)); flow(s, 2.6, (20, 20, 90), 8, (.2, 0)); s.f = np.maximum(s.f, -(s.f+5.5)); s.f = np.maximum(s.f, (Z-712)*.9)
    a_ = np.abs(a); hem = np.interp(a_, (0, .5, 1., 1.4, 1.8, 2.4), (430, 420, 470, 540, 590, 640))+tear(a, 21, (-44, 6), (10, 64), 9); s.f = np.maximum(s.f, (hem-Z)*.75); s.f = np.maximum(s.f, (12-Y-np.clip((Z-640)*.3, 0, 30))*.8)
    for x, z, w_, l in ((34, 520, 5, 26), (-20, 476, 9, 20), (-86, 500, 6, 22), (70, 470, 8, 16), (-44, 560, 3, 18)): s.f = np.maximum(s.f, np.where(Y > 60, 5-np.hypot((X-x)*5/w_, (Z-z)*5/l), -30.))
    out.append(('Cape', s, .13))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 袖：袂が長く垂れ、外の下へ口が開く。中は空
        s = Field((min(sg*80, sg*244), -112, 178), (max(sg*80, sg*244), 82, 690), h); C = [(sg*q[0], *q[1:]) for q in UG_S]; s.loft(C, 6, mir=False, p=2.2); X, Y, Z = grid(s); ax = sg*X; cx, cy = [np.interp(Z, [q[2] for q in UG_S[::-1]], [q[i] for q in UG_S[::-1]]) for i in (0, 1)]; a = np.arctan2(ax-cx, -(Y-cy)); s.f = s.f+np.clip((640-Z)/200, 0, 1)*(3.6*np.sin(a*5+Z*.012+sg)+2*np.sin(a*11)); flow(s, 2.6, (18, 18, 100), 12+sg, (.2*sg, 0)); s.f = np.maximum(s.f, -(s.f+6))
        ed = 366-(ax-196)*.22+2.5*np.sin(a*7)+1.5*np.sin(a*17); ins = 182+44*np.clip((Z-235)/130, 0, 1.1)**1.3+2*np.sin(Z*.09)+1.5*np.sin(Z*.23)+np.clip(Y-cy, 0, 30)*.25; s.f = np.maximum(s.f, np.minimum((ed-Z)*.85, (ax-ins)*.85)); hem = 196+np.abs(ax-172)*1.1+tear(a, 11, (0, 8), (6, 26), 14+sg); s.f = np.maximum(s.f, (hem-Z)*.7); out.append(('Sode'+k, s, .085)); fuchi.append((sg, clean(*s.mesh(.5), 300)[0]))
    # 組紐と房
    o = []
    for P, r_, e_ in ug_ropes():
        o.append(pipe(P, r_, 5, len(P) if len(P) < 30 else 32))
        if e_:
            c = P[-1]; o.append(pipe([c+A([0, 0, 6]), c, c-A([0, 0, 9])], (8, 12, 9.5), 7, 3))
            for i in range(7): t = i*2*np.pi/6; q = 0 if i == 6 else 1; L = 56+g.uniform(-6, 8); o.append(pipe([c+A([q*4*np.cos(t), q*4*np.sin(t), -6]), c+A([q*11*np.cos(t), q*11*np.sin(t), -L*.5]), c+A([q*17*np.cos(t)+g.uniform(-3, 3), q*15*np.sin(t), -L])], (5.6, 6., 1.), 4, 3))
    out.append(('Rope', join(o), None)); o = []
    for a0, a1, z0, z1, sag in ((-.95, -.1, 190, 170, 60), (-.2, .75, 160, 176, 46), (1.0, 2.0, 180, 170, 54), (2.2, 3.3, 170, 180, 52), (3.4, 4.5, 176, 170, 56), (4.4, 5.3, 170, 186, 40)): o.append(pipe([ug_on(a0+(a1-a0)*t, z0+(z1-z0)*t-4*sag*t*(1-t), 1) for t in np.linspace(0, 1, 9)], 4.6, 5, 13))      # 裾にからむ、黒ずんだ縄
    out.append(('Nawa', join(o), None)); o = []
    def strand(c0, L0, w0, back, n, am=11):
        for _ in range(n):
            c = c0+g.normal(size=3)*[6, 6, 5]; l = min(L0*g.uniform(.6, 1.), c[2]-12); ph = g.uniform(0, 6.28); P = [c+A([am*np.sin(ph+u*6.5)*u**.5, back*u*u+am*.5*np.cos(ph+u*4)*u, -l*u]) for u in np.linspace(0, 1, 6)]; a_ = g.uniform(0, 3.14); o.append(tube([tuple(p) for p in P], tuple(w0*A([.6, 1., .75, 1.1, .65, .12])), (1.5, 1.8, 1.5, 1.7, 1.2, .4), (np.cos(a_), np.sin(a_), .05), 3, 8))
    for x, y, z, L, b in ((-44, -66, 250, 226, 14), (-40, -60, 200, 176, 14), (36, -70, 190, 176, 12), (-100, -20, 180, 120, 20), (104, -10, 180, 110, 24), (66, 90, 190, 150, 50), (-50, 100, 190, 160, 64), (10, 116, 190, 150, 96), (96, 70, 176, 130, 40), (-100, 60, 176, 126, 30)): strand(A([x, y, z], float), L, 5., b, 4 if x < 0 and y < 0 else 3)
    strand(A([-30, 128, 176.]), 142, 6., 104, 3); out.append(('Weed', join(o), None)); o = []
    def tip(V, x, y, r=9): q = V[np.hypot(V[:, 0]-x, V[:, 1]-y) < r]; return q[q[:, 2].argmin()]+A([0, 0, 6]) if len(q) else None      # 布の端の、いちばん低い所から下げる
    for i in range(30):
        a_ = i*2*np.pi/30+g.uniform(-.06, .06); q = ug_on(a_, 90, -3); q = tip(suso, *q[:2], 14)
        if q is not None: strand(q, g.uniform(50, 100), 3.8, 60*max(0, -np.cos(a_))+6, 1, 4)
    for sg, V in fuchi:
        for x, y in ((158, -44), (172, -28), (182, -14), (216, -60), (222, -34), (214, -8)):
            q = tip(V, sg*x, y, 16)
            if q is not None: strand(q, g.uniform(30, 56), 2.6, 4, 1, 3)
    out.append(('Hire', join(o), None)); return out


# ---------- 鵺（絵は約 9 度の見下ろし。「横」は 75 度から。地面に近い所ほど、奥の物が高く描かれている → ch8_paint.lift） ----------
NU_J = dict(sh=(152, -136, 572), el=(196, -100, 392), wr=(184, -204, 124), hip=(84, 158, 330), kn=(98, 122, 200), ho=(90, 198, 114), an=(88, 176, 34), toe=(88, 118, 14))
NU_TAIL = ((0, 226, 372), (0, 262, 318), (0, 283, 245), (0, 296, 168), (-3, 316, 98), (-16, 350, 42), (-48, 386, 18), (-94, 392, 14), (-120, 352, 14), (-114, 306, 14), (-148, 268, 14), (-202, 262, 14), (-236, 228, 15), (-236, 186, 20), (-230, 150, 24))
NU_TR = (34, 27, 21.5, 18.5, 17, 16.5, 16.5, 16.5, 16.5, 16.5, 16.5, 16, 15, 13.5, 13)
NU_SEC = ((-206, 508, 84, 86, 92), (-172, 508, 110, 130, 126), (-110, 512, 120, 150, 150), (-40, 498, 121, 158, 150), (30, 470, 119, 140, 130), (78, 446, 116, 112, 104), (120, 420, 112, 82, 84))
rope8 = lambda t, e=0.: A([(112+e)*np.sin(t), 60-(58+e*.7)*np.cos(t)*1.04, 424-(82+e*.8)*np.cos(t)-14*np.sin(t)**2])      # 腰の縄の輪。前が低く、背が高い。t 0=前（腹の下）


def nu_ropes():
    """腰の縄の芯の道筋・太さ・刻み。色（撚りの溝）も、ここから計算する"""
    o = []; T = np.linspace(0, 2*np.pi, 44)
    for i, e in enumerate((-1, 0, 1)): o.append(([rope8(t, 3+2*(i == 1))+A([0, e*9.6, -e*7.2])+A([0, 0, 2.2*np.sin(t*5+i)]) for t in T], 9., 40))
    k = rope8(.42, 12); o.append(([k+A(q, float) for q in ((-16, 0, 8), (0, -10, 12), (14, -4, 2), (4, -9, -10), (-12, -4, -6), (-6, -13, 6))], 8, 14))
    for dx, L in ((-6, 104), (9, 118)): q = [k+A([dx, -4, -6]), k+A([dx*1.6, -8, -L*.4]), k+A([dx*1.9, -4, -L*.8]), k+A([dx*2, -2, -L])]; o.append((q, (6.5, 6, 6, 7.5), 8)); o.append(([q[-1], q[-1]-A([1, 0, 12]), q[-1]-A([-1, 0, 28])], (8, 9, 2.5), 4))
    k2 = rope8(-.35, 12); o.append(([k2, k2+A([-6, -4, -34]), k2+A([-14, 0, -66])], (5, 4.5, 2), 6)); return o


def nuno8(P, t=2.6):
    """布の一枚：P[i, j] の点の網を、厚み t の閉じた板にする"""
    P = A(P, float); n, m = P.shape[:2]; du, dv = np.gradient(P, axis=0), np.gradient(P, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9; V = np.r_[(P+N*t).reshape(-1, 3), (P-N*t).reshape(-1, 3)]; k = n*m; F = []
    for i in range(n-1):
        for j in range(m-1): a, b, c, d = i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j; F += [(a, b, c), (a, c, d), (k+a, k+c, k+b), (k+a, k+d, k+c)]
    R = [(0, j) for j in range(m)]+[(i, m-1) for i in range(1, n)]+[(n-1, j) for j in range(m-2, -1, -1)]+[(i, 0) for i in range(n-2, 0, -1)]; R = [a*m+b for a, b in R]
    for a, b in zip(R, R[1:]+R[:1]): F += [(a, k+a, b), (b, k+a, k+b)]
    from mob_shape import vol; F = A(F, np.int32); return V, F if vol(V, F) > 0 else F[:, ::-1]


def at_(s, p): return ndi.map_coordinates(s.f, ((A(p, float)-s.lo)/s.h).T, order=1, mode='nearest')


def nue(d, trim, h=2.6):
    from mob_shape import join, tube
    out = []; g = np.random.default_rng(12); J = NU_J
    # 虎の腰と後ろ脚
    s = Field((-165, 40, -4), (165, 290, 500), 2.4); E = s.ell; along(s, ((60, 400, 100, 78, 74), (120, 388, 116, 96, 92), (170, 366, 128, 98, 104), (212, 346, 118, 82, 98), (246, 334, 74, 48, 62)), 2.1); E((40, 206, 300), (52, 42, 60), 26); s.cap((0, 232, 396), (0, 250, 300), 5, 9, 26, sub=True, mir=False)
    s.path([J['hip'], (98, 138, 262), (99, 122, 206)], (62, 54, 38), 20, mir=True); s.path([(99, 120, 206), (96, 164, 154), J['ho']], (36, 27, 19), 14, mir=True); E((96, 196, 250), (34, 26, 56), 22); s.path([(94, 190, 190), (91, 212, 126)], (15, 10), 13, mir=True)
    s.path([J['ho'], (89, 190, 72), J['an']], (19, 19, 23), 10, mir=True); E((90, 208, 120), (14, 12, 15), 10); s.path([(88, 184, 26), (88, 152, 22)], (24, 27), 12, mir=True)
    for i, (x, y) in enumerate(((-23, 140), (-8, 128), (9, 128), (24, 140))): s.path([(88+x*.8, y+26, 27), (88+x, y+4, 22), (88+x*1.05, y-12, 13)], (13, 13.5, 10.5), 5, mir=True)
    for x in (-15.5, .5, 16.5): s.cap((88+x, 118, 40), (88+x, 112, 6), 2.2, 2.2, 4, mir=True, sub=True)
    out.append(('Body', zcut(rough(s, ((40, 1.2), (14, .5)), 1), .6), .125))
    o = []
    for sg in (1, -1):
        for x, y in ((-23, 128), (-8, 115), (9, 115), (24, 128)): o.append(tube([(sg*(88+x), y+4, 19), (sg*(88+x*1.03), y-6, 15), (sg*(88+x*1.05), y-13, 5)], (4, 3.2, .5), (3, 2.6, .5), (1, 0, .02), 5, 4))
    out.append(('Tume', join(o), None))
    # 着物の胴（V の前から、胸の毛がのぞく）
    def tor(s, e, sh=True, only=0):
        along(s, [(y+(e*.8 if y > 0 else -e*.6), z, w+e, u+e, b+e) for y, z, w, u, b in NU_SEC], 2.25, 8); s.path([(0, -196, 560), (0, -120, 600)], (74+e, 70+e), 24)
        for sg in ((1, -1) if not only else (only,)):
            if sh: s.ell((sg*142, -134, 562), (58+e, 60+e, 72+e), 26, mir=False)
    s = Field((-225, -262, 330), (225, 160, 690), h); tor(s, 0); X, Y, Z = grid(s); ax = np.abs(X); jag = lambda a, k, p: k*(np.sin(a*.11+p)+.7*np.sin(a*.23+p*2)+.5*np.sin(a*.41+p*3))
    s.f = s.f+(2.6*np.sin(X*.055+Z*.075+Y*.03)+1.6*np.sin(X*.10-Z*.06+Y*.08))*np.clip(2-np.abs(s.f)/24, 0, 1)
    s.f = np.maximum(s.f, (np.where(X < 0, np.interp(ax, (98, 114, 128, 200), (330, 520, 582, 596)), np.interp(ax, (98, 118), (330, 648)))+jag(Y*1.1+X*1.3, 9, .4)-Z)*.7); s.f = np.maximum(s.f, (Y-(60+(Z-424)*.73+16))*.8)      # 肩の裂け目と、縄までの下の端
    v = np.where(Y < -120, np.maximum(np.abs(X-4+(540-Z)*.10)-(Z-392)*.42, -(Z-400)), 30); s.f = np.maximum(s.f, np.minimum(-(v), s.f+7.)*1.) if 0 else np.maximum(s.f, -np.maximum(v, -s.f-9)); out.append(('Robe', s, .07))
    s = Field((-80, -230, 380), (90, -120, 580), 2.8); s.ell((4, -152, 485), (72, 66, 104), 4, mir=False); out.append(('Mune', rough(s, ((14, 1.6),), 5), .012))
    # 茶の羽織り：背から本人の左の肩へ
    s = Field((-70, -262, 400), (232, 150, 705), h); tor(s, 10., only=1); i_ = Field(s.lo, s.lo+s.h*(s.n-1), h); tor(i_, 2., only=1); X, Y, Z = grid(s); wv = (2.6*np.sin(X*.055+Z*.075+Y*.03)+1.6*np.sin(X*.10-Z*.06+Y*.08))*np.clip(2-np.abs(s.f+5)/24, 0, 1); s.f = np.maximum(s.f+wv, -(i_.f+wv))
    b = np.interp(X, (-30, 0, 112, 121, 130), (615, 592, 508, 452, 440)); f = np.interp(X, (60, 80, 98, 114, 128), (720, 610, 500, 430, 424)); q = np.clip((Y+120)/70, 0, 1); lo = f*(1-q)+b*q+jag(X+Y*1.1, 6, 1.); lo = np.maximum(lo, 622-.0045*(Y+138)**2+jag(Y+X*1.2, 7, 2.)-220*np.clip((136-X)/26, 0, 1)); s.f = np.maximum(s.f, (lo-Z)*.7); s.f = np.maximum(s.f, (Y-(44+(Z-480)*.32+jag(Z, 5, 1.))-160*np.clip((112-X)/30, 0, 1))*.8); s.f = np.maximum(s.f, (-22+6*np.sin(Z*.2)-X)*.9); s.f = np.maximum(s.f, (Y-(60+(Z-424)*.73-4))*.8); out.append(('Haori', s, .065))
    # 猿の腕と、指の背で突く手
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); a, e, w = [p(*J[q]) for q in ('sh', 'el', 'wr')]; s = Field((min(sg*85, sg*265), -285, 78), (max(sg*85, sg*265), -20, 665), 2.4)
        s.ell(p(156, -136, 548), (48, 51, 66), 14, mir=False); s.path([p(156, -134, 556), p(178, -118, 486), e], (42, 46, 46), 18); s.ell(p(184, -124, 470), (40, 40, 60), 20, mir=False); s.path([e, p(200, -136, 322), p(194, -176, 226), w, p(184, -214, 92)], (46, 52, 45, 36, 30), 18); s.ell(p(196, -82, 388), (26, 24, 34), 16, mir=False)
        flow(s, 2.6, (7, 7, 38), 3); rough(s, ((22, 1.4),), 4); out.append(('Arm'+k, s, .065))
        s = Field((min(sg*98, sg*245), -275, -3), (max(sg*98, sg*245), -160, 150), 1.7); s.path([p(184, -208, 140), p(187, -222, 100), p(189, -230, 74)], (24, 30, 29), 12); s.ell(p(190, -220, 78), (38, 20, 26), 12, mir=False)
        for i, (x, x1, r) in enumerate(((165, 161, 10.5), (188, 187, 11.5), (209, 210, 10.5), (222, 225, 8.8))):
            y = (-238, -243, -240, -232)[i]; s.path([p(x*.7+57, y+14, 92), p(x, y, 60)], (r*.9, r*1.12), 8); s.path([p(x, y, 60), p((x+x1)/2, y-3, 38), p(x1, y-2, r+1.5)], (r*1.1, r*.94, r*1.04), 4); s.path([p(x1, y-2, r+1.5), p(x1, y+22, r*.9+1), p(x1-2, y+40, r+4), p(x1-3, y+46, r+16)], (r, r*.94, r*.88, r*.7), 3); s.ell(p(x, y-5, 58), (r*.75, r*.75, r*.8), 4, mir=False)
        s.path([p(168, -212, 124), p(144, -214, 100), p(130, -218, 74), p(126, -223, 52)], (15, 13.5, 11, 8.5), 7); out.append(('Hand'+k, zcut(rough(s, ((12, .5),), 6), .8), .055))
    # 顔：前へ出た眉、くぼんだ目、低い鼻、大きな口元
    s = Field((-104, -400, 520), (104, -190, 750), 1.8); E = s.ell; E((0, -292, 664), (74, 76, 78), 8, mir=False); s.path([(-50, -346, 655), (-27, -369, 663), (0, -372, 661), (27, -369, 663), (50, -346, 655)], (11, 13, 12, 13, 11), 13); E((0, -346, 684), (46, 26, 26), 16, mir=False); E((0, -336, 610), (47, 40, 52), 18, mir=False)
    E((0, -342, 577), (42, 43, 30), 16, mir=False); E((0, -345, 551), (37, 36, 17), 12, mir=False); s.path([(0, -364, 648), (0, -367, 624), (0, -374, 606)], (10, 9.5, 12), 11); s.path([(-15, -376, 594), (0, -385, 600), (15, -376, 594)], (8.5, 8, 8.5), 6); E((0, -381, 587), (8, 7, 8), 6, mir=False)
    E((43, -334, 634), (20, 22, 26), 14); E((27, -368, 640), (19, 19, 13), 9, sub=True)
    s.path([(3.5, -391, 587), (9.5, -390, 594), (15, -384, 597)], (2.6, 4.2, 2.8), 2, mir=True, sub=True) if 0 else [s.cap(a_, b_, 3., 4., 2, sub=True) for a_, b_ in (((3.6, -390, 586), (9, -389, 593)), ((9, -389, 593), (14.5, -384, 597)))]
    s.path([(-36, -347, 552), (-22, -372, 557), (0, -388, 560), (22, -372, 557), (36, -347, 552)], .1, .1) if 0 else None
    for a_, b_ in (((0, -389, 560.5), (14, -382, 559)), ((14, -382, 559), (27, -367, 556)), ((27, -367, 556), (37, -346, 552))): s.cap(a_, b_, 2.6, 2.4, 2.5, sub=True)
    for i, (zz, w_) in enumerate(((676, 36), (684, 34), (692, 26))): s.path([(-w_, -352+i*4, zz-3), (0, -370+i*4, zz+1), (w_, -352+i*4, zz-3)], (2, 3.2, 2), 5)
    for i in range(3): s.path([(12+i*2, -362+i, 626-i*5), (27, -362+i*3, 621-i*5.5), (45+i, -346+i, 630-i*5)], (1.6, 2.6, 1.6), 4, mir=True)      # 目の下のたるみ
    for i in range(3): s.path([(14+i*6, -374+i*4, 612-i*2), (26+i*5, -368+i*5, 594-i*3), (36+i*2, -354+i*3, 572-i*2)], (1.4, 2.2, 1.2), 4, mir=True)
    for sg in (1, -1):      # 耳
        R = rot('z', sg*22); s.ell((sg*89, -278, 662), (8, 19, 27), 3, R=R, mir=False); s.ell((sg*95, -282, 663), (7, 12.5, 19), 4, R=R, mir=False, sub=True); s.path([(sg*76, -292, 660), (sg*86, -284, 664)], (12, 8), 6); s.ell((sg*92, -276, 656), (4, 5, 9), 4, mir=False)
    out.append(('Head', rough(s, ((16, .7), (7, .5)), 7), .125))
    s = Field((-50, -376, 618), (50, -330, 662), 1.2); s.ell((27, -349, 640), (14.5, 13.5, 13), 1); out.append(('Eye', s, .012))
    s = Field((-54, -380, 614), (54, -326, 668), 1.2); s.ell((27, -349, 640.5), (17.5, 16.5, 16), 1); s._put(lambda x, y, z: np.maximum(np.maximum(z-(638.2-.009*(np.abs(x)-27)**2), (634.2+.010*(np.abs(x)-27)**2)-z), y+352), (-50, -376, 626), (50, -352, 648), 1.5, True); out.append(('Lid', s, .032))
    # 髪とひげの塊：生え際から後ろと下へ流れる
    s = Field((-150, -385, 440), (150, 62, 785), 2.6); E = s.ell; E((0, -268, 682), (92, 92, 78), 8, mir=False); E((0, -190, 692), (104, 104, 72), 30, mir=False); E((0, -90, 668), (104, 96, 60), 30, mir=False); E((0, -10, 640), (70, 60, 42), 26, mir=False); E((58, -272, 600), (27, 56, 78), 22); E((48, -262, 530), (25, 48, 46), 22); E((0, -326, 516), (42, 42, 36), 22, mir=False); E((88, -190, 664), (36, 62, 48), 24)
    X, Y, Z = grid(s); th = np.broadcast_to(np.arctan2(X, (Z-640)), s.f.shape); r = np.hypot(X, Z-640); mm = [120, 24]; nz = ndi.gaussian_filter(g.normal(size=mm), (.6, .5), mode='wrap')*1.6; k = ndi.map_coordinates(nz, [np.where(Z > 660, (th+np.pi)*17, X/8+Y/11+60) % 120, np.broadcast_to((Y+400)/40-Z/46+20, th.shape) % 24], order=1, mode='wrap'); s.f = s.f+(3.4*k*(np.abs(s.f) < 18)).astype(np.float32)
    fw = np.interp(Z, (528, 540, 560, 585, 606, 625, 650, 672, 690, 701, 708), (6, 34, 40, 40, 43, 52, 56, 51, 40, 27, 0)); s.f = np.maximum(s.f, np.where(Y < -300+np.abs(X)*.1, np.minimum(np.minimum(fw-np.abs(X), Z-534), 704-Z+0*X), -30)); s.ell((90, -284, 662), (22, 22, 27), 8, sub=True); out.append(('Hair', s, .085))
    H = s; o = []
    # 毛の束：根元 → 流れ。頭の上と横は後ろへ、下は垂れる
    def lock(P, w, t=.45, up=(0, 0, 1), n=4, m=5): o.append(tube(P, [w*q for q in (.6, 1., .62, .03)[:len(P)]] if len(P) == 4 else [w*q for q in (.7, 1., .9, .6, .05)], [w*t*q for q in (.6, 1., .62, .03)[:len(P)]] if len(P) == 4 else [w*t*q for q in (.7, 1., .9, .6, .05)], up, n, m))
    Vh, Fh = H.mesh(.5); Nh = normals(Vh, Fh); pick = np.flatnonzero((Nh[:, 2] > -.55) & ~((np.abs(Vh[:, 0]) < 62) & (Vh[:, 1] < -318) & (Vh[:, 2] > 520)) & (Vh[:, 1] < 40)); g.shuffle(pick); C = []
    for j in pick:
        c = Vh[j]
        if C and (np.linalg.norm(A(C)-c, axis=1) < (30 if c[1] > -230 else 34)).any(): continue
        if abs(abs(c[0])-88) < 30 and abs(c[1]+288) < 44 and abs(c[2]-662) < 50: continue
        if c[2] < 560 and c[1] < -230: continue
        C.append(c); lowr = c[2] < 690 and abs(c[0]) > 70; n_ = Nh[j]; f_ = np.clip((c[2]-640)/90, 0, 1); D = un(A([np.sign(c[0])*(.25+.3*(1-f_))*(.35 if lowr else 1 if c[1] > -235 else .3), .95*f_+.25, -.25*f_-1.15*(1-f_)])+g.normal(size=3)*.12); D = un(D-n_*(D@n_)*.9); L = g.uniform(78, 118)*(.72 if lowr else 1)*(1.15 if c[1] > -150 else 1 if c[1] > -235 else .8); w = g.uniform(12, 17)*(1 if c[1] > -235 else .72); q = c-n_*3
        P = [q, q+D*L*.35+n_*4+A([g.uniform(-5, 5), 0, 0]), q+D*L*.7+n_*5+A([g.uniform(-9, 9), 0, -6.]), q+D*L+n_*g.uniform(-2, 8)+A([g.uniform(-8, 8), 0, -16+g.uniform(-6, 10)])]; lock(P, w, .2, tuple(un(np.cross(D, n_))))
    for x, y, z, L, w in ((0, -362, 541, 92, 11), (17, -358, 541, 106, 11), (-17, -358, 541, 112, 11), (32, -344, 545, 100, 11), (-32, -344, 545, 90, 11), (8, -326, 500, 96, 11), (-9, -326, 500, 84, 11), (44, -312, 530, 104, 11), (-44, -312, 530, 112, 11), (54, -290, 524, 112, 11), (-54, -290, 524, 98, 11), (60, -262, 520, 100, 11), (-60, -262, 520, 108, 11), (24, -302, 490, 84, 11), (-24, -302, 490, 92, 11), (68, -300, 588, 104, 10), (-68, -300, 588, 110, 10), (76, -268, 600, 118, 11), (-76, -268, 600, 110, 11), (58, -318, 610, 84, 9), (-58, -318, 610, 90, 9)):
        L *= .74 if y < -300 else .9; b_ = g.uniform(-7, 7, 4); lock([(x, y, z), (x*1.02+b_[0], y-4, z-L*.35), (x*.97+b_[1], y+3+b_[2]*.5, z-L*.72), (x*.92+b_[3]*1.4, y+10, z-L)], w, .24, (1, .2, .1))
    for i, a_ in enumerate((-.95, -.66, -.42, -.2, .02, .22, .46, .7, .98)):      # 生え際から後ろへ撫でた束
        c = A([54*np.sin(a_*1.15), -338+18*abs(a_), 640+60*np.cos(a_)**.8]); q = A([64*np.sin(a_*1.15), -318, 640+78*np.cos(a_)**.8]); e = A([92*np.sin(a_*1.2), -246, 640+112*np.cos(a_)**.8]); lock([c, q+A([0, -8, 6]), (q+e)/2+A([0, 0, 12]), e+A([g.uniform(-6, 6), 0, g.uniform(-2, 8)])], 14, .2, (1, 0, -np.sin(a_)*.6))
    for i in range(9):      # はねた毛先
        a_ = -1.2+2.4*i/8+g.uniform(-.12, .12); y = g.uniform(-320, -150); c = A([84*np.sin(a_), y, 676+74*np.cos(a_)]); q = un(A([np.sin(a_)*.8+.25*g.normal(), .85, .42])); l = g.uniform(44, 70); lock([c-q*14, c+q*l*.4, c+q*l*.8+A([np.sign(a_)*5, 8, -3]), c+q*l+A([np.sign(a_)*14, 18, -14])], 6.5, .4, (1, 0, .3), 3, 5)
    out.append(('Ke', join(o), None))
    # 蛇の尾
    P = A(NU_TAIL, float); u = np.linspace(0, 1, len(P)); s = Field((-275, 95, -4), (45, 420, 425), 2.2); q = np.linspace(0, 1, 90); Q = A([pchip(u, P[:, i])(q) for i in range(3)]).T; R = pchip(u, NU_TR)(q)
    for a_, b_, c_, d_ in zip(Q[:-1], Q[1:], R[:-1], R[1:]): s._put(lambda x, y, z: (lambda t: np.sqrt((x-a_[0]-t*(b_-a_)[0])**2+(y-a_[1]-t*(b_-a_)[1])**2+(z-a_[2]-t*(b_-a_)[2])**2)-(c_+(d_-c_)*t))(np.clip(((x-a_[0])*(b_-a_)[0]+(y-a_[1])*(b_-a_)[1]+(z-a_[2])*(b_-a_)[2])/((b_-a_)@(b_-a_)), 0, 1)), np.minimum(a_, b_)-c_, np.maximum(a_, b_)+c_, 2)
    c = A([-228., 132, 24]); s.ell(c, (20, 27, 14), 8, mir=False); s.ell(c+[1, -22, -2], (14.5, 22, 10.5), 8, mir=False); s.ell(c+[-15, 6, 1], (9, 15, 10), 6, mir=False); s.ell(c+[15, 6, 1], (9, 15, 10), 6, mir=False)
    for sg in (1, -1): s.path([tuple(c+[sg*9, -30, 6]), tuple(c+[sg*14, -8, 10]), tuple(c+[sg*13, 8, 11])], (3, 4, 3), 4); s.path([tuple(c+[sg*14, -34, -4]), tuple(c+[sg*20, -8, -4]), tuple(c+[sg*22, 10, -3])], (.8, .8, .8), .5) if 0 else None
    L_ = [c+[sg*x, y, -4] for sg in (1,) for x, y in ((-24, 12), (-21, -10), (-13, -34), (0, -44), (13, -34), (21, -10), (24, 12))]
    for a_, b_ in zip(L_[:-1], L_[1:]): s.cap(tuple(a_), tuple(b_), 1.8, 1.8, 2, mir=False, sub=True)
    out.append(('Tail', zcut(s, .6), .062)); s = Field(c-[26, 30, 4], c+[28, 14, 20], 1.); [s.ell(c+[sg*15.5, -13, 6], (4.6, 5.6, 5), 1, mir=False) for sg in (1, -1)]; out.append(('Hebime', s, .006))
    # 腰の縄・結び目・垂れ
    o = [pipe(P, r, 5, m_) for P, r, m_ in nu_ropes()]; out.append(('Rope', join(o), None))
    # 腰布：縄から下がる、裂けた布
    B = Field((-175, -60, 100), (175, 270, 520), 3.); along(B, ((60, 400, 100, 78, 74), (120, 388, 116, 96, 92), (170, 366, 128, 98, 104), (212, 346, 118, 82, 98), (246, 334, 74, 48, 62)), 2.1); B.path([J['hip'], (98, 138, 262), (99, 122, 206)], (62, 54, 38), 20, mir=True); B.path([(99, 120, 206), (96, 164, 154)], (36, 27), 14, mir=True)
    def hang(t0, t1, L, seed, n=11, m=15, e=4., sway=0., back=0.):
        q = np.random.default_rng(seed); ph = q.uniform(0, 6.28, 3); cut = np.convolve(q.uniform(.62, 1., m+4)**.8, (.3, .4, .3), 'same')[2:-2]*np.where(np.arange(m) % 3 == 1, 1.12, .92); G = np.zeros((n, m, 3))
        for j, t in enumerate(np.linspace(t0, t1, m)):
            r = rope8(t, e); ln = np.interp((t-t0)/(t1-t0), np.linspace(0, 1, len(L)), L)*cut[j]; o_ = un(A([np.sin(t), -np.cos(t)*.8, 0]))
            for i in range(n):
                f_ = i/(n-1); p_ = r+o_*(3+6*f_*np.sin(t*9+ph[0])+4*f_*np.sin(t*15+ph[1]))+A([sway*f_, back*f_*f_, -ln*f_])
                for _ in range(12):
                    v_ = float(at_(B, p_[None])[0])
                    if v_ > 5: break
                    p_ = p_+o_*(5.4-v_)*.6
                G[i, j] = p_
        return nuno8(G, 2.)
    out.append(('Skirt', join([hang(-.62, .56, (150, 215, 208, 225, 130), 3, 10, 13), hang(-1.42, -.5, (160, 185, 170, 130), 5, 8, 10, 6.), hang(.45, 1.4, (130, 175, 205, 185), 8, 8, 10, 6.), hang(-2.55, -1.3, (90, 150, 200, 215, 150), 9, 9, 12, 5.)]), None))
    out.append(('Aka', join([hang(1.25, 2.75, (130, 185, 165, 120, 90, 50), 12, 8, 14, 8.), hang(2.7, 3.6, (30, 40, 36, 26), 14, 4, 8, 6.)]), None))
    # 左の袖：上腕に残った、裂けた藍の布
    s = Field((112, -215, 350), (280, -15, 610), 2.2); L = [(200, -100, 356, 66, 72), (197, -104, 400, 64, 70), (188, -114, 480, 60, 64), (176, -126, 560, 53, 58), (166, -132, 606, 46, 52)]; s.loft(L, 4, mir=False, fold=5, nf=8, seed=4); i_ = Field(s.lo, s.lo+s.h*(s.n-1), 2.2); i_.loft([(a, b, c_, e-6, f-6) for a, b, c_, e, f in L], 4, mir=False, fold=5, nf=8, seed=4); m = tuple(slice(0, min(a, b)) for a, b in zip(s.f.shape, i_.f.shape)); i_.f[:, :, int((548-s.lo[2])/s.h):] = 30.; s.f[m] = np.maximum(s.f[m], -i_.f[m]); X, Y, Z = grid(s); a_ = np.arctan2(X-188, -(Y+112))
    lo = np.interp(a_, (-3.14, -2, -1, 0, .8, 1.5, 2.3, 3.14), (400, 440, 470, 455, 440, 400, 392, 400))+13*np.sin(a_*9+.5)+9*np.sin(a_*17+1); hi = np.interp(a_, (-3.14, -1.6, 0, .8, 1.6, 2.4, 3.14), (600, 600, 548, 512, 540, 592, 600))+5*np.sin(a_*11)+4*np.sin(a_*23); s.f = np.maximum(s.f, np.maximum((lo-Z)*.7, (Z-hi)*.7)); out.append(('SodeL', s, .042))
    # 腕の毛先
    o = []
    for nm in ('ArmL', 'ArmR'):
        s = next(q[1] for q in out if q[0] == nm); V, F = s.mesh(.6); sg = 1 if nm == 'ArmL' else -1
        o.append(tufts8(V, F, lambda p, n: (p[:, 2] < (440 if sg > 0 else 590)) & (p[:, 2] > 96), lambda p: A([sg*.10, .30 if p[2] > 150 else .1, -1.]), 105 if sg > 0 else 125, 44, 10, 21, 1., .16))
    out.append(('Tufts', join(o), None)); return out


BUILD8.update(akaname=akaname, bakedanuki=bakedanuki, kama=kama, ungaikyo=ungaikyo, nue=nue)
from tenko_shape import tenko, CXY; CH8['tenko'] = CXY; BUILD8['tenko'] = tenko      # 陽子編一章の「点呼」
import kageboshi_shape; CH8['kageboshi'] = kageboshi_shape.CXY; BUILD8['kageboshi'] = kageboshi_shape.kageboshi      # 陽子編一章の雑魚「影法師」
import yotsuashi_shape; CH8['yotsuashi'] = yotsuashi_shape.CXY; BUILD8['yotsuashi'] = yotsuashi_shape.yotsuashi      # 陽子編一章の雑魚「四つ脚」
import yo3_shape; CH8.update(yo3_shape.CXY); BUILD8.update(yo3_shape.BUILD)      # 陽子編三章の二体（音符の虫・夜鳴き）
import yo2_shape; CH8.update(yo2_shape.CXY); BUILD8.update(yo2_shape.BUILD)      # 陽子編二章の三体（上履き・跳び箱・段数え）
