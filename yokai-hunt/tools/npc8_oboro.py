"""面の剣士・朧（oboro_hito）。源次の足元と脚絆、澪の襟と束ね髪の組み方を写し、羽織・面・刀・組紐は設計図から測って作る。
面の下の顔は作らない（肌の頭は、面の裏で平らに終わる）。単位は npc8_shape.py と同じ"""
import numpy as np
from sculpt import *
from scipy.interpolate import CubicSpline
A = np.array; N8 = lambda: __import__('npc8_shape'); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))
ID = 'oboro_hito'; SKIN = A([119, 142, 178.])
P = dict(CX=397, SY=254, BX=331, H=1.76/1036, tris=19000, rough=.88, face=(868, 1030, -72, 70, 56), eye=(25, 946), nose=(916, -78, 9), mouth=898, eyew=16)
EAR = (53, 17, 937); HAND = ((106, 24, 806), (178, 12, 664), (240, -30, 540)); LEG = ((60, 0, 470), (62, 6, 262), (53, 26, 60), (4, -90, -58), (0, 32, -58), 24)
ARM = ([(530, 221, 72), (545, 213, 71), (560, 205, 69), (575, 198, 67), (590, 191, 66), (603, 185, 65), (617, 179, 63), (640, 170, 60), (660, 163, 56), (700, 147, 48), (750, 126, 43), (808, 100, 36)], [(206, -6, 594), (240, -30, 540)], (252, -46, 513),
       [(8, 46), (8, 48), (8, 50), (8, 51), (8, 52), (8, 52), (10, 52), (14, 51), (16, 50), (20, 48), (24, 44), (26, 34)], 5, None, .1, 1.04)
# 羽織の前の端（高さ → 横）。左の身頃は帯の下、右の身頃は帯の上
EZ = (300, 420, 480, 560, 600, 700, 780, 840, 875); ER = lambda z: np.interp(z, EZ, (-83, -78, -73, -67, -65, -62, -58, -52, -46)); EL = lambda z: np.interp(z, EZ, (86, 81, 79, 75, 69, 60, 55, 50, 45))
HL = ((-90, -58, -50, -44, -38, -32, -26, -14, -4, 4, 24, 28, 33, 42, 90), (1002, 1002, 995, 983, 967, 952, 943, 945, 952, 958, 956, 935, 912, 900, 897))
SAYA = [(85, -81, 616), (121, 8, 540), (155, 88, 460), (186, 158, 380), (216, 222, 300)]; TSUKA = [(85, -81, 616), (28, -188, 704)]
MZ = (869, 872, 876, 882, 890, 900, 910, 922, 940, 960, 978, 990, 998, 1003); MW = (8, 14, 20, 26.5, 34, 41, 45.5, 48, 49, 48.5, 45.5, 39, 29, 13)
MF = (-51, -56, -59.5, -62.5, -65.5, -68, -69.5, -70, -69.5, -71, -70, -67, -62, -56); MB = (-43, -41, -38, -31, -24, -19, -17, -17, -21, -28, -36, -43, -47, -49)      # 面：半幅、前、後ろの縁
HIBI = [[(25, 941), (28, 931), (30, 926), (34, 917), (39, 910), (45, 904)], [(22, 969), (27, 979), (30, 988), (35, 999)]]
grid = lambda s: np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True)


def head(n):
    """頭と首。顔は無い"""
    s = Field((-80, -70, 776), (80, 100, 1030), 1.6)
    s.loft([(0, (a+b)/2, z, w, (b-a)/2) for z, w, a, b in ((874, 16, -40, -14), (884, 24, -48, -6), (896, 33, -53, 8), (910, 39, -55, 18), (926, 43, -56, 34), (946, 46, -57, 54), (970, 48, -57, 62), (990, 46, -54, 60), (1005, 38, -46, 50), (1016, 17, -28, 24))], 4, p=2.15)
    s.cap((0, 28, 786), (0, 8, 902), 35.5, 32, 7, .95); s.path([(33, 16, 888), (22, -8, 850), (9, -20, 826)], (5, 5, 4), 10, mir=True); s.ell((0, -21, 862), (7, 6, 10), 9, mir=False)      # 首筋と喉
    x, y, z = EAR; s.ell((x-2, y, z), (6, 11.5, 20), 4, R=rot('z', -16)); s.ell((x+2.5, y-2, z+3), (3.2, 6, 11.5), 3, R=rot('z', -16), sub=True); return s


def hae(x, y, z): return z-np.interp(y, *HL)


def hair(s):
    """真ん中から分けて後ろへ梳き、低く結んだ灰色の髪。脇にほつれた房"""
    o = s.f.copy(); s.f[:] = 30.
    s.loft([(0, 32, 893, 18, 8), (0, 26, 902, 37, 22), (0, 17, 914, 50, 39), (0, 9, 930, 57, 56), (0, 4, 946, 61, 64), (0, 2, 962, 62.5, 67), (0, 1, 980, 61.5, 66), (0, -2, 1000, 55.5, 62), (0, -4, 1012, 49, 56), (0, -5, 1021, 41, 47), (0, -4, 1029, 30, 35), (0, -2, 1035, 18, 22), (0, -1, 1038, 7, 9)], 4, p=2.15, fold=1.7, nf=30, seed=3)
    X, Y, Z = grid(s); d = hae(X, Y, Z); s.f = np.minimum(o, np.maximum(s.f+6*np.clip((14-d)/14, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1)+3.4*np.exp(-(X/3.)**2)*np.clip((24-Y)/20, 0, 1), -d)).astype(np.float32)
    def w(Q, R, k=1.4): u = np.arange(len(Q)); v = np.linspace(0, len(Q)-1, 18); s.path(np.stack([CubicSpline(u, A(Q, float)[:, i])(v) for i in range(3)], 1).tolist(), tuple(np.interp(v, u, R)), k)
    for g in (1, -1):
        w([(g*5, -57, 1009), (g*20, -61, 1007), (g*32, -58, 999), (g*41, -50, 984), (g*46, -43, 962), (g*47, -39, 944)], (3.4, 4.4, 4.6, 4.6, 3.6, 1.2), 3)      # 額の分け目から、面の縁に沿って
        w([(g*40, -48, 990), (g*49, -38, 966), (g*51.5, -33, 942), (g*49, -30, 920), (g*48, -27, 896)], (4.4, 5, 4., 2.6, .9), 2.4); w([(g*48, -36, 984), (g*56, -25, 960), (g*57, -20, 936), (g*52, -18, 912), (g*52, -15, 884)], (4.4, 5, 4., 2.8, .9), 2.4)
        w([(g*54, -22, 978), (g*61, -11, 954), (g*60, -9, 930), (g*55, -9, 906), (g*59, -8, 878)], (4.2, 4.6, 3.4, 2.4, .9), 2.4); w([(g*57, -8, 984), (g*66, -4, 962), (g*67.5, -3, 942), (g*62, -4, 926)], (3, 2.4, 1.9, .9)); w([(g*60, -4, 948), (g*65, -4, 926), (g*66, -4, 910), (g*62, -5, 895)], (2.6, 2.2, 1.8, .9))
    s.ell((0, 58, 928), (19, 13, 14), 8, mir=False)


def men(hana):
    """白い面。裏は埋めて、縁だけが肌から浮く"""
    s = Field((-58, -96, 860), (58, -6, 1012), 1.15); X, Y, Z = grid(s); f = lambda v: pchip(MZ, v)(np.clip(Z, MZ[0], MZ[-1])); w, a, b = f(MW), f(MF), f(MB); c = b
    e = (np.abs(X/w)**2.05+np.abs(np.minimum(Y-c, 0)/(c-a))**2.05)**(1/2.05); s.f = np.maximum(np.maximum((e-1)*np.minimum(w, c-a), Y-c), np.maximum(MZ[0]-Z, Z-MZ[-1])).astype(np.float32)
    s.ell((22, -76, 953), (18, 11, 9), 12, sub=True); hana(ID, s)
    for g in (1, -1): s.ell((g*25, -68, 945.5), (12.6, 9.5, 4.1), .8, R=rot('y', -g*14), mir=False, sub=True)      # 目の切れ込み
    return s


def men_y(x, z): w, a, b = [float(pchip(MZ, v)(z)) for v in (MW, MF, MB)]; return b-(b-a)*max(1-abs(x/w)**2.05, 0)**(1/2.05)


def body(s, shell):
    L = s.loft; T = np.linspace(0, 6.283, 20); X, Y, Z = grid(s)
    def tmp(fn): o = s.f.copy(); s.f[:] = 30.; fn(); r = s.f.copy(); s.f = o; return r
    add = lambda q: setattr(s, 'f', np.minimum(s.f, q).astype(np.float32))
    L([(50, 26, 58, 25, 28), (50, 25, 100, 26, 29), (54, 22, 145, 33, 37), (57, 19, 184, 36.5, 41), (57, 16, 212, 37, 43)], 5, fold=1.4, nf=5, seed=3)
    for a, b, k in ((64, 74, 1), (80, 94, 0), (90, 102, 1), (106, 124, 0), (126, 146, 1), (132, 152, 0), (164, 184, 1), (178, 194, 0), (190, 200, 1)): m = (a+b)/2; r, c, y = [np.interp(m, (58, 100, 145, 184), q) for q in ((25, 26, 33, 36.5), (50, 50, 54, 57), (26, 25, 22, 19))]; s.path([(c+(r+.6)*np.sin(t), y-(r*1.12+.6)*np.cos(t), a+(b-a)*(.5+.5*np.sin(t+k*np.pi))) for t in T], 2.7, 2, mir=True)      # 脚絆の巻き
    L([(57, 14, 204, 38, 45), (57, 10, 224, 51, 56), (57, 6, 250, 48.5, 56), (57, 2, 285, 52, 60), (57, 0, 320, 52, 64), (54, 0, 450, 56, 80)], 8, p=2.35, fold=6, nf=7, seed=4)
    shell(s, lambda: L([(0, 0, 400, 105, 93), (0, 0, 480, 105, 93), (0, 0, 572, 101, 82)], 4, p=2.5, jag=13, fold=3, nf=9, seed=6), lambda x, y, z: np.where((y < 0) & (z < 446), (446-z)*.20-np.abs(x+32+(446-z)*.1), -30.))      # 着物の裾
    q = tmp(lambda: L([(0, 5, 262, 160, 121), (0, 5, 300, 157, 118), (0, 5, 340, 151, 113.5), (0, 4, 380, 143, 108), (0, 3, 440, 133, 102.5), (0, 3, 500, 123, 98), (0, 1, 560, 112, 88.5), (0, 0, 590, 107, 84), (0, 0, 616, 107, 84)], 4, p=2.5, fold=5, nf=10, seed=11))      # 羽織の裾
    op = np.minimum(np.minimum(X-ER(Z), EL(Z)-X), np.where(Z < 408, 34., -30.)-Y); bs = np.minimum((446-Z)*.15-np.abs(X), Y-20); sl = np.minimum((462-Z)*.075-np.abs(Y-31), np.abs(X)-70); an = np.arctan2(Y-5, X); hem = 305+30*np.clip((np.abs(X)-84)/68, 0, 1)**1.5+13*np.abs(np.sin(an*6.5+.7))**5+5*np.sin(an*19+1)+2.5*np.sin(an*43)-Z      # 前の開き、後ろと脇の切れ目
    add(np.maximum.reduce([q, op, bs, sl, np.minimum(-(q+7.5), 470-Z), np.broadcast_to(hem, q.shape)]))
    k = [(0, 0, 566, 102, 80), (0, 0, 612, 102, 81), (0, 1, 630, 107, 90), (0, 2, 660, 108, 92), (0, 4, 700, 107, 91), (0, 8, 740, 106, 87), (0, 16, 780, 101, 74), (0, 23, 820, 90, 58), (0, 28, 844, 70, 44), (0, 34, 862, 48, 31), (0, 38, 874, 39, 24)]; L(k, 3, p=2.45, fold=3, nf=8, seed=5)      # 着物
    C = [(0, 0, 604, 107, 84), (0, 1, 616, 108, 86), (0, 2, 632, 114, 97), (0, 2, 660, 114.5, 99), (0, 4, 700, 113, 98), (0, 8, 740, 112, 93.5), (0, 16, 780, 108, 80.5), (0, 23, 820, 97, 64.5), (0, 28, 844, 77, 49), (0, 34, 862, 54, 36), (0, 39, 876, 43, 26)]; q = tmp(lambda: L(C, 3, p=2.45, fold=4, nf=8, seed=7)); add(np.maximum(q, np.minimum(np.minimum(X-ER(Z), EL(Z)-X), -Y)))
    q = tmp(lambda: L([(0, 2, 500, 124, 99), (0, 1, 540, 120, 98.5), (0, 0, 585, 117.5, 98.5), (0, 1, 625, 116.5, 99.5), (0, 2, 660, 115, 99.5), (0, 4, 690, 112, 96)], 3, p=2.5, fold=2.4, nf=8, seed=7)); add(np.maximum(q, np.maximum(X-ER(Z), Y+30)))      # 帯の上に垂れた、右の身頃
    s.f = np.maximum(s.f, 58-Z).astype(np.float32)


sode_d = lambda x, y, z: (np.abs(x)-152)*.62-(z-543)*.78+2.6*np.sin(y*.31+x*.13)+2.2*np.sin(y*.83-x*.21+1)+1.6*np.abs(np.sin(y*.17+x*.09))-(y-8)*.10


def sode(s):
    """袖の先を斜めに切り、ほつれた口にして、中を空ける"""
    X, Y, Z = grid(s); d = sode_d(X, Y, Z); o = s.f; s.f = np.maximum(np.maximum(o, d), np.minimum(-(o+6.2), d+30)).astype(np.float32); return s


def curve(Q, m=40): u = np.arange(len(Q)); return np.stack([CubicSpline(u, A(Q, float)[:, i])(np.linspace(0, len(Q)-1, m)) for i in range(3)], 1)


def kote(g):
    """手甲。前腕に巻いた布と、手の甲の当て布。手の形（z ごとの中心と外の面）を測って沿わせる"""
    c = lambda z: A([np.interp(z, (518, 534, 545, 565, 594, 626), (246, 241, 235, 226, 207, 186)), np.interp(z, (518, 534, 545, 565, 594, 626), (-41, -36, -29, -22, -6, 6)), z]); rr = lambda z: np.interp(z, (530, 545, 565, 594, 626), (19.5, 20.5, 22, 22.5, 23)); m = A([g, 1, 1.])
    s = Field(A([160, -90, 462]) if g > 0 else A([-288., -90, 462]), A([288, 44, 652]) if g > 0 else A([-160., 44, 652]), 1.35); zz = (630, 610, 594, 580, 565, 553, 543, 534); s.path([c(z)*m for z in zz], tuple(rr(z) for z in zz), 2)
    for i, z in enumerate(np.arange(538, 626, 9.5)):
        u = c(z-6)-c(z+6); u /= np.linalg.norm(u); q = np.cross(u, [0, 1., 0]); q /= np.linalg.norm(q); v = np.cross(u, q); k = (-1)**i*5; R = rr(z)
        s.path([(c(z)+u*k*np.sin(t)+q*R*np.cos(t)+v*R*np.sin(t))*m for t in np.linspace(0, 6.283, 24)], 1.8, 2.2)
    def fn(x, y, z):
        f = lambda a: np.interp(z, (476, 492, 505, 518, 534, 548), a); cy = f((-45, -45, -44, -41, -36, -29)); d = (y-cy)/27; X0 = f((269, 266.5, 263.5, 262, 261, 257))+1.5-13*np.clip(np.abs(d), 0, 1.3)**2.3; return np.maximum.reduce([np.broadcast_to(np.abs(x*g-X0)*.8-2., np.broadcast_shapes(x.shape, y.shape, z.shape)), np.broadcast_to(z-550, np.broadcast_shapes(x.shape, y.shape, z.shape)), np.broadcast_to((477+26*np.clip(np.abs(d), 0, 1.4)**2.4-z)*.8, np.broadcast_shapes(x.shape, y.shape, z.shape)), np.broadcast_to((np.abs(d)-1.06)*27, np.broadcast_shapes(x.shape, y.shape, z.shape))])
    s._put(fn, A([224, -80, 470]) if g > 0 else A([-280., -80, 470]), A([280, -4, 556]) if g > 0 else A([-224., -4, 556]), 2.); return s


def dogu(d):
    e8 = N8(); o = []; K = e8.Kawa([d['Body']]); tape = e8.obi_tape; s = Field((-128, -132, 296), (128, 84, 902), 1.75)      # 羽織の襟
    S = [((-16, 57, 871), (0, .4, -.92)), ((0, 58, 871), (0, .4, -.92)), ((32, 51, 870), (.4, .3, -.85)), ((49, 30, 866), (.75, .15, -.62)), ((55, 7, 858), (.85, 0, -.52)), ((56, -14, 846), (.88, -.15, -.45))]; zz = (822, 800, 770, 730, 690, 650, 625, 605, 585, 565, 540, 500, 460, 420, 380, 345, 314)
    for g, E in ((-1, ER), (1, EL)): Q = [(E(z)+g*11, K.y(E(z)+g*13, z)-(1.2 if g < 0 or z > 630 or z < 556 else -.6), z) for z in zz]; tape(s, [(g*a, b, c) for (a, b, c), _ in S]+Q, [(g*a, b, c) for _, (a, b, c) in S]+[(g*.92, 0, -.35)]*2+[(1.*g, 0, 0)]*(len(zz)-2), 12.5, 2.2)
    o.append(('Kubi', s, .16))
    s = Field((-116, -112, 552), (120, 106, 626), 1.7); s.loft([(0, 0, 572, 108.5, 87), (0, 0, 610, 107.5, 86)], 3, p=2.5, fold=1., nf=9, seed=2)      # 帯
    for z, a, f, w in ((575, 3, 0, 6), (586, -4, 1, 6), (597, 4, 2.4, 6), (607, -2, .6, 5)): s.path([(107.5*np.sign(np.sin(q))*np.abs(np.sin(q))**.86, -86.5*np.sign(np.cos(q))*np.abs(np.cos(q))**.86, z+a*np.sin(q+f)) for q in np.linspace(0, 6.283, 56)], w, 2)
    o.append(('Obi', s, .11)); B = e8.Kawa([d['Body'], s])
    s = Field((8, -206, 280), (236, 242, 724), 2.0); c = curve(SAYA); t0, t1 = A(TSUKA[0], float), A(TSUKA[1], float); u = (t1-t0)/np.linalg.norm(t1-t0)      # 刀
    s.path(c.tolist(), tuple(np.interp(np.arange(len(c)), (0, 4, len(c)-1), (10.6, 9.8, 9.4))), 1.5); s.path([t0+u*5, t0+u*30, t0+u*70, t1], (8.6, 8.4, 8.2, 8.6), 1.); s.cap(t1-u*8, t1, 9.6, 9., 1, mir=False)
    def tsuba(x, y, z): a, b, c_ = x-t0[0], y-t0[1], z-t0[2]; h = a*u[0]+b*u[1]+c_*u[2]; r = np.sqrt(np.maximum(a*a+b*b+c_*c_-h*h, 0)); return np.maximum(r-22.5, np.abs(h-2)-2.4)
    s._put(tsuba, t0-26, t0+26, 1.); q = np.cross(u, [0, 0, 1.]); q /= np.linalg.norm(q); v = np.cross(q, u)
    for i in range(8):      # 柄巻きの、菱の目
        for g in (1, -1):
            for k in (1, -1): p0, p1 = t0+u*(14+i*12), t0+u*(26+i*12); s.cap(p0+q*g*7.6+v*k*5, p1+q*g*7.6-v*k*5, 2.4, 2.4, 1, mir=False)
    o.append(('Katana', s, .12))
    s = Field((18, -140, 444), (140, 20, 620), 1.15); y = lambda x, z: B.y(x, z); f = lambda Q, e: [(x, y(x, z)-e, z) for x, z in Q]      # 赤い組紐と鈴
    yo = min(y(x, z) for x, z in ((49, 560), (49, 500), (36, 540), (49, 470)))-3.4; F_ = lambda Q: [(x, min(y(x, z)-3.2, yo) if z < 572 else y(x, z)-3.4, z) for x, z in Q]
    s.path(F_([(44, 612), (43, 598), (41, 584), (36, 566), (32, 546), (33, 528), (39, 521), (44, 530), (45, 548), (46, 570), (47, 590)]), 2.9, 1); s.path(F_([(50, 606), (51, 588), (50, 566), (50, 540), (50, 515), (50, 497)]), 2.9, 1); s.ell((48, y(48, 588)-5, 588), (8, 5, 7), 2, mir=False)
    yb = yo-10; s.path([(50+5.5*np.cos(t), yo-2, 492+5.5*np.sin(t)) for t in np.linspace(0, 6.283, 16)], 1.7, .6); s.ell((51, yb, 470), (15, 15, 15), 1, mir=False); s.path([(51+15.2*np.cos(t), yb+15.2*np.sin(t), 470) for t in np.linspace(0, 6.283, 30)], 1.6, .8); s.path([(51, yb-15.5, 468), (52, yb-11, 459)], 2.2, .5, mir=False)
    i = int(np.argmin(np.abs(c[:, 2]-566))); w = c[i+1]-c[i-1]; w /= np.linalg.norm(w); a = np.cross(w, [0, 0, 1.]); a /= np.linalg.norm(a); b = np.cross(w, a)
    for h in (-9, -3, 3, 9): s.path([c[i]+w*(h+2*np.sin(t))+a*12.2*np.cos(t)+b*12.2*np.sin(t) for t in np.linspace(0, 6.283, 22)], 3, .8)
    y1 = lambda x, z: min(y(x, z)-3.2, -40); s.ell((100, y1(100, 562)-4, 562), (8, 6, 7), 2, mir=False); s.path([(100, y1(100, 562)-4, 562), (90, y1(90, 574)-3, 574), (84, y1(84, 566)-3, 566), (92, y1(92, 556)-3, 556), (100, y1(100, 562)-4, 562)], 2.9, 1); s.path([(101, y1(101, 556)-3, 556), (106, y1(106, 536)-2, 536), (108, y1(108, 512)-2, 512), (108, y1(108, 494)-2, 494), (110, y1(110, 478)-2, 478)], (2.9, 2.9, 2.9, 4, 5), 1); o.append(('Kumi', s, .10))
    o += e8.suashi(53, 26); o += [('KoteL', kote(1), .10), ('KoteR', kote(-1), .10)]; o.append(('Men', men(e8.hana), .13))
    s = Field((-42, 44, 770), (42, 128, 940), 1.5); s.loft([(0, 103, 779, 2.5, 2.5), (2, 102, 792, 6, 5), (0, 98, 812, 17, 9), (0, 94, 832, 26, 13), (0, 90, 852, 29.5, 16.5), (0, 86, 872, 28, 18), (0, 80, 892, 21.5, 16.5), (0, 74, 908, 15, 13), (0, 66, 922, 11, 10), (0, 62, 930, 9, 8)], 3, mir=False, p=2.2, fold=2.8, nf=13, seed=6)      # 束ねた髪
    for Q in ([(-20, 96, 850), (-27, 99, 826), (-20, 103, 804)], [(20, 98, 846), (26, 102, 820), (18, 106, 794)], [(8, 104, 850), (10, 113, 826), (6, 120, 814)], [(-7, 100, 820), (-6, 104, 795), (-10, 105, 780)]): s.path(Q, (6, 4, 1.2), 3)
    o.append(('Fusa', s, .10)); s = Field((-26, 40, 902), (26, 90, 948), 1.2); w = e8.un_(A([0, 14., -12])); v = np.cross(w, [1, 0, 0])      # 結い紐
    for h in (-7, -2.5, 2, 6.5): s.path([A([0, 65, 924])+w*h+A([1, 0, 0])*14.5*np.cos(t)+v*13*np.sin(t) for t in np.linspace(0, 6.283, 24)], 3.6, 1)
    o.append(('Himo', s, .035)); return o


# ---------- 色 ----------
ZERO = ('Kubi', 'Obi', 'Katana', 'Kumi', 'KoteL', 'KoteR', 'Men', 'Himo')


def view(v, nm, pos, nor, x, y, w):
    X, Y, Z = pos.T; ax = np.abs(X); arm = np.char.startswith(nm, 'Arm'); sd = v in ('left', 'right'); w = np.where(np.isin(nm, ZERO), 0, w)
    if sd: w = np.where((nm == 'Body') & (Z > 205) | (nm == 'Body') & (Z < 205) & (Y < 6) | arm & (ax < 116) & (Z > 690), 0, w)
    else: w = np.where(arm & (v == 'back') & (ax < 118) & (Z < 700), 0, w); w = np.where((nm == 'Hair') & (np.abs(nor[:, 1]) < .5), w*.03, w)
    w = np.where(np.isin(nm, ('Hair', 'Fusa')), w**3.5, w); return x, y, np.where((nm == 'Fusa') & (v == 'front'), 0, w)


def paint(nm, pos, nor, col, S, g, c, fr, nz):
    e8 = N8(); seg = e8.seg; from npc5_shape import hair_paint
    X, Y, Z = pos.T; ax = np.abs(X); q2 = np.c_[X, Z]; body = nm == 'Body'; arm = np.char.startswith(nm, 'Arm'); pic = {v: S[v].astype(np.float32) for v in ('front', 'back')}
    sm = lambda v, x, z: np.stack([ndi.map_coordinates(pic[v][..., i], [g-z, (x+c['CX']) if v == 'front' else (c['BX']-x)], order=1, mode='nearest') for i in range(3)], 1)
    mixc = lambda col, q, f: col*(1-f[:, None])+q*f[:, None]; med = lambda v, x0, x1, z0, z1: np.median(pic[v][int(g-z1):int(g-z0), int((c['CX']+x0) if v == 'front' else c['BX']-x1):int((c['CX']+x1) if v == 'front' else c['BX']-x0)].reshape(-1, 3), 0)
    kb, kf, kh = med('back', -60, 60, 640, 740), med('front', -30, 20, 625, 700), med('front', -100, -72, 480, 700)
    back = nor[:, 1] > 0; xb = np.where(ax < 40, X+np.where(X >= 0, 58., -58.), X); xb = np.where(X > 92, -X, xb); kf_ = st((36-ax)/6)*st((Z-770)/8)+st((X-88)/8)*(Z < 625); col = mixc(col, sm('back', np.where((Z > 765) & (ax < 42), xb, np.where(X > 86, -X, X)), Z), body*back*(Z > 205)*np.clip(kf_, 0, 1))      # 束ねた髪と鞘の下
    pan = (X > e8N(EL, Z)-1)*(Z < 632)*(Z > 296); col = mixc(col, sm('front', np.clip(-X, -146, 0), Z), body*(~back)*pan*1.)      # 左の身頃は、右の身頃を写す
    hid = np.max([st((27-seg(q2, [(26, 708), (86, 612)]))/6), st((34-np.hypot(X-86, Z-614))/6), st((20-seg(q2, [(42, 612), (42, 520), (50, 470)]))/6), st((26-np.hypot(X-51, Z-470))/6), st((8-np.abs(Z-566))/4)*(Z < 590)], 0)*(X > ER(Z)+2)*(X < EL(Z)+3); t = sm('back', np.clip(-X*.6, -70, 70), np.clip(Z, 460, 990)-np.where(Z > 560, 0, 0)); t = t*(kf/kb); col = mixc(col, t*(.96+.08*nz)[:, None], body*(~back)*hid*(Z > 402))
    zc = np.where((Z > 560) & (Z < 624), np.where(Z > 592, 626+(Z-592)*.3, 558-(592-Z)*.3), Z); f = body*(Z > 330)*st((.74-np.abs(nor[:, 1]))/.3); xs = 22+np.abs((Y+150) % 132-66); col = mixc(col, sm('back', -xs, zc)*(.96+.08*nz)[:, None], f); col = mixc(col, sm('back', np.clip(X, -90, 90), zc), body*back*st((36-np.abs(Z-592))/5)*(Z > 540))      # 脇と、帯の跡
    f = body*(Z <= 330)*(Z > 205)*st((.8-np.abs(nor[:, 1]))/.3); col = mixc(col, sm('front', np.sign(X)*np.clip(62+Y*.5, 26, 96), np.minimum(Z, 296)), f)      # 袴の脇
    f = body*(Z > 262)*(Z < 470)*((np.abs(X/150)**2.5+np.abs((Y-3)/112)**2.5)**.4 < .80)*st((Z-262)/44)*(~back)*st((ax-46)/14); col = mixc(col, sm('front', np.sign(X)*(34+14*np.sin(Y*.05+Z*.02)), np.clip(Z, 262, 470)), f)      # 羽織に隠れた袴（歩くと見える）
    cl = np.median(col[body & back & (Z > 640) & (Z < 740)], 0); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = (body & (Z > 205) | arm) & ((lu > 128) | (sk > 44)); k |= body & (Z > 826) & (Y > -10); col[k] = cl*(.90+.14*nz[k])[:, None]
    u = (body*(Y < 30)*st((np.interp(Z, (780, 803, 828, 858), (0, 8, 19, 36))-ax)/4)*(Z > 779))[:, None]; col = col*(1-u)+SKIN*(.71+.04*nz)[:, None]*u      # 襟の間の胸もと
    f = (arm | body)*st((Z-778)/18)*np.clip((ax-70)/10, 0, 1)*np.clip((nor[:, 2]-.35)/.25, 0, 1); n2 = .5+.5*np.sin(X*.23+Y*.11)*np.sin(Y*.19-X*.05); col = mixc(col, A([72, 82, 92])*(.84+.20*n2+.10*nz)[:, None], f*.45)      # 肩の継ぎ当て
    weave = .035*np.sin(Z*1.3)*np.sin(X*1.1+Y*1.1); k = nm == 'Kubi'; y_ = .5+.5*np.sin(X*.5); col[k] = kh*(.92+weave[k]+.12*nz[k]+.05*y_[k]-.18*st((Z[k]-842)/14))[:, None]; q = np.where(((X > 0) & (Z < 640))[:, None], sm('front', np.clip(-X, -146, 0), Z), sm('front', X, Z)); lq = q.mean(1); col = mixc(col, q, k*st((-nor[:, 1]-.15)/.3)*st((840-Z)/14)*st((lq-22)/14))
    k = nm == 'Eri'; col[k] = kf*(1.10+.12*nz[k]+weave[k])[:, None]; k = nm == 'Juban'; col[k] = A([104, 128, 146])*(.90+.10*nz[k]+weave[k])[:, None]
    k = nm == 'Obi'; col[k] = A([50, 56, 61])*(.86+.16*np.sin(Z[k]*.62+np.sin(X[k]*.04)*2.4)+.12*nz[k]+.20*np.clip(nor[k, 2], -.6, .8))[:, None]
    for s_ in ('KoteL', 'KoteR'): k = nm == s_; col[k] = A([43, 45, 47])*(.88+.18*np.sin(Z[k]*.8+X[k]*.35)*np.sin(Y[k]*.2)+.16*nz[k]+.18*np.clip(nor[k, 2], -.6, .8))[:, None]
    ins = arm & (sode_d(X, Y, Z) > -33); ay = np.interp(Z, [q[0] for q in ARM[0]], [q[1] for q in ARM[0]]); ry_ = np.interp(Z, [q[0] for q in ARM[0]], [q[0] for q in ARM[3]]); inn = ins & (((ax-ay)*np.sign(X)*nor[:, 0]+(Y-ry_)*nor[:, 1]) < -4); col[inn] = cl*(.34+.06*nz[inn])[:, None]; f = ins*(~inn)*st((sode_d(X, Y, Z)+20+6*np.sin(Y*.3))/14)*.6; col = mixc(col, A([70, 82, 92])*(.82+.20*n2+.12*nz)[:, None], f)      # 袖の内と、すれた口
    k = body & (nor[:, 2] < -.55) & (Z > 292) & (Z < 352) & (np.hypot(X/150, Y/112) < 1.02); col[k] = cl*(.42+.06*nz[k])[:, None]      # 羽織の裏の影
    rx, ry = np.interp(Z, (300, 380, 440, 500, 560), (157, 143, 133, 123, 112)), np.interp(Z, (300, 380, 440, 500, 560), (118, 108, 102.5, 98, 88.5)); ou = np.c_[X/rx**2, (Y-3)/ry**2]; ou /= np.linalg.norm(ou, axis=1, keepdims=True)+1e-9; e_ = (np.abs(X/rx)**2.5+np.abs((Y-3)/ry)**2.5)**.4; k = body & (Z > 292) & (Z < 530) & (e_ > .80) & ((nor[:, :2]*ou).sum(1) < .30) | body & (Z > 298) & (Z < 470) & (np.abs(Y+30) < 10) & (nor[:, 1] < -.55); col[k] = cl*(.40+.08*nz[k])[:, None]
    # 髪
    N = lambda s, m, sd_: np.interp(s*m % 512, np.arange(513), np.r_[(lambda q: np.r_[q, q[:1]])(np.random.default_rng(sd_).random(512))]); str_ = lambda s: .44*N(s, 40, 1)+.40*N(s, 22, 2)+.16*N(s, 9, 3)
    pj, bg = col.copy(), np.clip((col[:, 2]-col[:, 0]-30)/14, 0, 1)
    k = nm == 'Hair'; ph = np.arctan2(X, np.maximum(Z-922, -30)+34)+6; s1 = str_(ph+.05*np.sin(Y*.045)); low = Z < np.interp(Y, *HL)+3; lk = k & (Y < 8) & ((low) | (ax > 63)); fall = st((30-Y)/40)*st((np.interp(Y, *HL)+22-Z)/20); s2 = str_((Y*.9+ax*.8)*.028+7); s_ = s1*(1-fall)+s2*fall; hi = np.exp(-((Y-12-2*np.sin(ph*9))/30)**2)*st((Z-950)/40)+.7*np.exp(-((Z-962)/16)**2)*(Y > 0); v_ = (.52+.72*s_+.24*hi*s_-.30*st((935-Z)/24)*(Y > 10)-.42*np.exp(-(X/1.8)**2)*(Z > 1004)*(Y < 24)-.26*np.exp(-((np.hypot(X, Y-64, Z-926) if 0 else np.sqrt(X*X+(Y-64)**2+(Z-926)**2))/19)**2))
    v_ = np.where(lk, .74+.62*str_((Y+ax*.7)*.020+3)-.10*np.clip(nor[:, 1], 0, 1), v_); hc = A([128, 135, 141])*np.clip(v_+.05*(nz-.5), .30, 1.36)[:, None]; m = np.maximum.reduce([st((nor[:, 2]-.74)/.22), k*st((np.interp(Y, *HL)+16-Z)/26)*st((14-Y)/10), bg])[:, None]; hc = hc*m+pj*(1-m); col[k] = hc[k]
    k = nm == 'Fusa'; a = (X[k])/np.interp(Z[k], (779, 812, 852, 892, 922), (4, 17, 30, 22, 11)); s_ = str_(np.clip(a, -1.3, 1.3)*.8+(Y[k] < np.interp(Z[k], (779, 850, 930), (103, 90, 62)))*3+5); col[k] = A([128, 135, 141])*np.clip(.46+.80*s_+.22*np.exp(-((Z[k]-862)/24)**2)*s_-.20*st((Z[k]-900)/18)+.05*nz[k], .3, 1.36)[:, None]; m = np.maximum(bg[k], st((np.abs(nor[k, 0])-.75)/.2)*0+st((pj[k].mean(1)-200)/12)*1.)[:, None]; col[k] = col[k]*(.35+.65*m)+pj[k]*.65*(1-m)
    k = nm == 'Himo'; col[k] = A([34, 37, 42])*(.8+.3*nz[k]+.3*np.clip(nor[k, 2], -.5, 1))[:, None]
    # 頭と首
    k = nm == 'Head'; ex, ey, ez = EAR; ear = (ax > 46) & (np.hypot((Y-ey)/14, (Z-ez)/23) < 1.1); e = np.hypot((Y-ey+1)/7, (Z-ez-2)/14); sh = .92-.24*st((900-Z)/40)*np.clip((14-Y)/40, 0, 1)-.16*st((Z-884)/14)*(Y < -8)+.05*nz+.05*np.sin(X*.16+Z*.03); sh = np.where(ear, .66+.34*np.clip((e-.4)/.5, 0, 1)-.12*np.exp(-((e-1.25)/.12)**2), sh); q = SKIN*sh[:, None]; h = np.clip((hae(X, Y, Z)+2+1.6*np.sin(X*2.1+Z*.35)*np.sin(Y*1.7))/5, 0, 1)*(~ear)*(Z > 890); q = q*(1-h[:, None])+A([66, 72, 78])*(.8+.3*nz)[:, None]*h[:, None]; col[k] = q[k]
    # 面
    k = nm == 'Men'; b = np.interp(Z, MZ, MB); w = np.interp(Z, MZ, MW); iv = A([198, 214, 221])*(.985+.030*np.sin(X*.13+1)*np.sin(Z*.09)+.025*nz)[:, None]; dk = .20*np.exp(-(((ax-23)/17)**2+((Z-954)/8)**2)*1.1)+.40*np.exp(-((ax/9.5)**4+((Z-908.5+ax*-.35)/2.6)**2))+.24*st((ax-w+12)/14)*(nor[:, 1] > -.75)+.22*st((880-Z)/14)+.15*np.exp(-((Z-(960-((ax-24)/18)**2*9))/4.5)**2)*st((ax-3)/6)*st((44-ax)/8)+.10*np.exp(-((ax-13)/5)**2-((Z-934)/14)**2)
    iv = iv*(1-np.clip(dk, 0, .6))[:, None]*np.where(dk[:, None] > .02, A([.985, .995, 1.]), 1); iv = np.where((Y > b-1.6)[:, None], A([70, 84, 96])*(.9+.2*nz)[:, None], iv); t = np.radians(14); u_, v_ = (ax-25)*np.cos(t)+(Z-945.5)*np.sin(t), -(ax-25)*np.sin(t)+(Z-945.5)*np.cos(t); ey_ = np.hypot(u_/12.9, v_/4.2); f = st((1.12-ey_)/.16); iv = iv*(1-f[:, None])+A([9, 10, 12])*f[:, None]
    wob = .4*np.sin(Z*.9)+.25*np.sin(Z*2.1+X); cr = np.minimum(*[seg(np.c_[X+wob, Y, Z], [(a, men_y(a, b_), b_) for a, b_ in P_]) for P_ in HIBI]); f = st((1.5-cr)/.9)*.80+.10*st((4-cr)/3); iv = iv*(1-np.clip(f, 0, .9)[:, None])+A([28, 36, 44])*np.clip(f, 0, .9)[:, None]; col[k] = iv[k]
    # 刀と組紐
    k = nm == 'Katana'; p = pos[k]; t0, t1 = A(TSUKA[0], float), A(TSUKA[1], float); u = (t1-t0)/np.linalg.norm(t1-t0); h = (p-t0)@u; r = np.linalg.norm(p-t0-h[:, None]*u, axis=1); C = A([37, 36, 35])*(.86+.14*nz[k]+.40*np.clip(nor[k, 2], -.2, 1)**2)[:, None]; q_ = np.cross(u, [0, 0, 1.]); q_ /= np.linalg.norm(q_); v = np.cross(q_, u); m = (h > 6)
    a = (h-14)/12; b_ = (p-t0)@v; dia = np.abs(np.abs(((a % 1)-.5)*2)*7-(7-np.abs(b_))); ito = np.where((dia > 2.6) & (np.abs(b_) < 5.4) & (np.abs((p-t0)@q_) > 5), 1., 0.); C[m] = (A([42, 44, 46])*(.8+.3*nz[k])[:, None]*(1-ito[:, None])+A([112, 120, 124])*(.85+.2*nz[k])[:, None]*ito[:, None])[m]; m = h > np.linalg.norm(t1-t0)-10; C[m] = A([78, 80, 80])*(.8+.3*nz[k][m])[:, None]; m = (np.abs(h-2) < 3.6) & (r > 11); C[m] = (A([74, 78, 80])*(.78+.25*nz[k]+.16*np.sin(r*1.1)+.25*np.clip(nor[k, 2], 0, 1))[:, None])[m]; col[k] = C
    k = nm == 'Kumi'; bell = k & (np.hypot(X-51, Z-470) < 18) & (Z < 487); col[k] = A([48, 46, 108])*(.74+.30*np.sin((X[k]*.8+Z[k])*1.25)**2+.10*nz[k]+.18*np.clip(nor[k, 2], -.6, 1))[:, None]; zz = Z[bell]; col[bell] = A([70, 134, 166])*(.74+.34*np.clip(nor[bell, 2]*.6-nor[bell, 1]*.5, -.4, 1)+.10*nz[bell]+.10*np.sin(X[bell]*.6+zz*.9))[:, None]*(1-.55*np.exp(-((zz-467.6)/1.)**2))[:, None]
    m = bell & (seg(q2, [(51, 466), (52, 459)]) < 2.6) & (nor[:, 1] < -.1); col[m] = A([16, 20, 24]); m = k & (Z > 485) & (Z < 500) & (np.abs(np.hypot(X-50, Z-492)-5.5) < 2.6) & (Y < np.median(Y[k])); col[m] = A([66, 112, 140])*(.8+.3*nz[m])[:, None]
    return e8.suashi_paint(nm, pos, nor, col, nz, SKIN, 53, 26)


def e8N(f, z): return f(z)


# ---------- 骨：遅れて揺れる物（先, ばね, 減衰, 垂れやすさ, 最大角） ----------
def hone(B, SOFT):
    SOFT.update(Kami1=((0, 90, 850), 170, 15, .14, 16), Kami2=((0, 103, 780), 120, 11, .2, 24))
    def b(k, par, p, tip, *s): B[k] = (par, p); SOFT[k] = (tip, *s)
    b('Suzu', 'Hips', (49, -90, 588), (51, -100, 470), 120, 5, .95, 26); b('Tama', 'Hips', (101, -62, 556), (110, -56, 478), 130, 7, .9, 26); b('Saya', 'Hips', (85, -81, 616), (216, 222, 300), 260, 16, .02, 4)
    for s, g in (('L', 1), ('R', -1)): b('SusoF'+s, 'Hips', (g*84, -62, 560), (g*106, -88, 316), 85, 9, .55, 20); b('SusoB'+s, 'Hips', (g*56, 74, 560), (g*78, 104, 316), 85, 9, .55, 20); b('Sode'+s, 'Forearm'+s, (g*178, 12, 664), (g*202, 14, 536), 120, 9, .35, 16)


def omomi(part, V):
    x, y, z = V.T
    if part == 'Katana': return {'Saya': np.ones(len(V))}
    a = st((594-z)/40)*(x < 76); b = st((556-z)/30)*(x >= 76)*(z < 556); return {'Suzu': a, 'Tama': b, 'Hips': 1-a-b}


def suso(part, V, W):
    """羽織の裾を、切れ目で分かれた4枚として揺らす。残りの半分は脚に付いて動く"""
    if part not in ('Body', 'Kubi'): return
    x, y, z = V.T; Z = (300, 340, 380, 440, 500, 560, 590); rx, ry, cy = [np.interp(z, Z, q) for q in ((157, 151, 143, 133, 123, 112, 107), (118, 113.5, 108, 102.5, 98, 88.5, 84), (5, 5, 4, 3, 3, 1, 0))]
    e = (np.abs(x/rx)**2.5+np.abs((y-cy)/ry)**2.5)**.4; k = st((e-.88)/.05)*(1-(y < 0)*(x > ER(z)+2)*(x < EL(z)-2)) if part == 'Body' else 1.; k = k*st((566-z)/150)*(z > 292)*.93; wx = np.where(z > 446, 34, 3.); wy = np.where(z > 462, 34, 3.); l = np.where(y < 0, x > 0, st((x+wx)/(2*wx))); f = st((31-y+wy)/(2*wy))
    for q in list(W): W[q] = W[q]*(1-k)
    for n, w in (('SusoFL', l*f), ('SusoFR', (1-l)*f), ('SusoBL', l*(1-f)), ('SusoBR', (1-l)*(1-f))): W[n] = k*w


def sode_w(V, a, b):
    u = (b-a)/np.linalg.norm(b-a); d = V-b; h = d@u; r = np.linalg.norm(d-h[:, None]*u, axis=1); return .75*st((h+10)/90)*st((r-20)/24)


# ---------- 歩き：名無しの歩きの関節の表（tools/motion.py の GAIT）を、朧の脚の長さで解き直す ----------
def aruki(J, sec=1.10):
    from motion import GAIT as HG; from scipy.interpolate import PchipInterpolator as PI; from scipy.ndimage import gaussian_filter1d as gs
    hj, kj, fj = [A(J[k], float) for k in ('ThighL', 'ShinL', 'FootL')]; Lt, Ls = np.linalg.norm(kj-hj), np.linalg.norm(fj-kj); N = 240; ph = np.arange(N)/N; g = np.linspace(0, 1, 11); G = HG['walk']; c = {k: PI(np.r_[g-1, g[1:], g[1:]+1], np.r_[G[k], G[k][1:], G[k][1:]]) for k in ('hip', 'knee', 'ank')}; legs = {}
    for k, o in (('L', 0), ('R', .5)):
        q = (ph+o) % 1; th, kn, an = [np.radians(c[i](q)) for i in ('hip', 'knee', 'ank')]; sh = th-kn; ft = sh+an; y = -(Lt*np.sin(th)+Ls*np.sin(sh)); z = -(Lt*np.cos(th)+Ls*np.cos(sh)); f = lambda py, pz: (y+py*np.cos(ft)+pz*np.sin(ft), z+pz*np.cos(ft)-py*np.sin(ft)); legs[k] = (y, z, ft, [f(28., -56), f(-30., -56), f(-84., -56)])
    ys, zs = [np.stack([p[i] for k in 'LR' for p in legs[k][3]]) for i in (0, 1)]; low = zs.argmin(0); h = gs(-zs.min(0), N*.022, mode='wrap'); vy = A([(np.roll(ys[l], -1)[i]-np.roll(ys[l], 1)[i])/2*N/sec for i, l in enumerate(low)]); v = gs(vy, N*.03, mode='wrap'); sp = v.mean(); dy = -np.cumsum(v-sp)*sec/N; dy -= dy.mean(); at = lambda q, p: float(np.interp((p % 1)*N, np.arange(N+1), np.r_[q, q[0]]))
    def walk(p):
        w = 2*np.pi*p; H, Y = at(h, p), at(dy, p); q = {'move': (6*np.sin(w+.25), Y, H-hj[2]), 'Hips': (.5, 2.4*np.sin(w+.15), -5*np.cos(w)), 'Spine': (0, -.8*np.sin(w), 3*np.cos(w-.25)), 'Chest': (-.5+1.0*np.cos(2*w-.6), -1.2*np.sin(w-.1), 7*np.cos(w-.25)), 'Neck': (0, 0, -1.5*np.cos(w-.25)), 'Head': (.5-.8*np.cos(2*w-1.), -.4*np.sin(w-.3), -3.5*np.cos(w-.25))}
        for k, sg in (('L', 1), ('R', -1)):
            y, z, ft = [at(i, p) for i in legs[k][:3]]; q['f'+k] = (-17*sg, y+Y+hj[1]-fj[1], max(z+H, 0)-fj[2], -np.degrees(ft)); s = -sg*np.cos(w-.12); u = .5+.5*s
            a_ = np.degrees(np.arctan2(-y, -z)); q['SusoF'+k] = (-.80*max(a_, 0)-1.5, 0, 0); q['SusoB'+k] = (-.75*min(a_, 0)+1.5, 0, 0)      # 裾は、出した脚に押される
            if k == 'L': q['Suzu'] = q['Tama'] = (-.42*max(a_, 0), 0, 0)
            f, e0, e1 = (17, 6, 20) if k == 'R' else (9, 10, 7); q['UpperArm'+k] = (3-f*s, 0, 0); q['Forearm'+k] = (-e0-e1*u, 0, 0); q['Hand'+k] = (-4*np.cos(w-.7)*-sg, 0, 0)      # 右はよく振り、左は鞘のそばで静か
        return q
    return sec, walk, sp


def himo(to, idle):
    """八章の終わりの寄り：左手が組紐に触れ、少しうつむき、離すと鈴が揺れる（5.4秒）"""
    def f(p):
        t = p*5.4; u = st((t-.25)/1.35)*(1-st((t-3.35)/1.45)); h = st((t-.7)/1.2)*(1-st((t-3.7)/1.4)); a = to(100, -139-20*np.sin(np.pi*u)*(u < 1), 556); s = max(t-3.45, 0); k = np.exp(-s*1.5)*np.sin(s*9.)*(s > 0)
        q = {**idle(p*0), 'hL': (*a, 0), 'hLw': u, 'hLo': tuple(A([0.205, -0.377, -0.903, -0.953, 0.197, 0.232])*(1-u)+A([-.86, -.22, -.46, .06, .93, -.36])*u), 'Head': (13*h, 0, 5*h), 'Neck': (6*h, 0, 2*h), 'Chest': (1.5*h, 0, 3*h), 'UpperArmL': (-12*u, -4*u, 0), 'Suzu': (-7*k-5*u, 5*k, 0), 'Tama': (-3*k, 0, 0)}
        return q
    return 5.4, f, 0


def musubu(to, idle):
    """陽子編一章の引き：うずくまる人の髪の紐を、結び直す手元（7.4秒）。両手を寄せ、輪を作り、左右へ引いて締め、静かに離す"""
    def f(p):
        t = p*7.4; u = st((t-.2)/1.5)*(1-st((t-5.6)/1.5)); w = st((t-1.7)/.5)*(1-st((t-4.2)/.4)); k = np.sin((t-1.7)*2.6)*w; g = st((t-4.2)/.45)*(1-st((t-5.2)/.5)); q = {**idle(p*0)}
        L, R = A([30+9*k+34*g, -196+10*np.cos((t-1.7)*2.6)*w, 618+13*k-4*g]), A([-28+7*k-36*g, -200-9*np.cos((t-1.7)*2.6)*w, 614-12*k-4*g]); a, b = to(*L), to(-R[0], R[1], R[2])
        q.update(hL=(*a, 0), hLw=u, hR=(-b[0], b[1], b[2], 0), hRw=u, Hips=(3*u, 0, 0), Spine=(8*u, 0, 0), Chest=(9*u, 0, 1.5*k), Neck=(7*u, 0, 0), Head=(13*u, 0, 2*k), HandL=(0, 0, 0), UpperArmL=(-10*u, -6*u, 0), UpperArmR=(-10*u, 6*u, 0))
        for h, sg, o in (('hLo', 1, A([0.205, -0.377, -0.903, -0.953, 0.197, 0.232])), ('hRo', -1, A([-0.205, -0.377, -0.903, 0.953, 0.197, 0.232]))): q[h] = tuple(o*(1-u)+A([-.40*sg, -.90, .02, -.78*sg, .36, -.50])*u)
        return q
    return 7.4, f, 0
