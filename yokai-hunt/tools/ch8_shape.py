"""八章の妖怪の形。ch7_shape.py と同じ単位と作り方（x=本人の左, y=奥, z=上。三面図の画素）。ch7 の仕組み（色・骨・見比べ）に、名前を足して使う。
垢嘗めの「横」の絵は真横ではなく 67 度（左右の手足の横のずれから計算した）。u = SY + x*cos67 + y*sin67"""
from ch7_shape import *
from ch7_shape import pipe, barnacles, rough, un, P_, grid
CH8 = dict(akaname=dict(CX=388, SY=380, BX=335, H=1.4/915, tris=10000, rough=.42, tex=2048))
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


BUILD8.update(akaname=akaname)
