"""八章の人たち（宿の女将・澪・源次・おたま・朧）。単位と作り方は npc_shape.py と同じ。色のきわを濁らせないよう、帯・前掛け・襷・櫛・鍵は体と別の部品にする"""
import numpy as np
from sculpt import *
from scipy.interpolate import CubicSpline
A = np.array; mx = lambda L: __import__("functools").reduce(np.maximum, L)
P8 = dict(okami=dict(CX=396, SY=240, BX=404, H=1.56/1044, tris=16400, rough=.86, face=(868, 1030, -72, 60, 53), eye=(22, 947), nose=(920, -78, 7), mouth=898, eyew=15),
          mio=dict(CX=396.5, SY=240, BX=405, H=1.55/1040, tris=16400, rough=.86, face=(871, 1030, -72, 60, 52), eye=(23, 950), nose=(920, -76, 7), mouth=901, eyew=15),
          genji=dict(CX=397, SY=246, BX=384, H=1.66/1036, tris=18400, rough=.88, face=(862, 1024, -72, 60, 56), eye=(23, 946), nose=(917, -77, 9), mouth=897, eyew=16))
EAR8 = dict(okami=(50, 14, 925), mio=(49, 12, 933), genji=(54, 17, 932))
HAND8 = dict(okami=((102, 14, 800), (178, 2, 665), (238, -30, 535)))
LEG8 = dict(okami=((46, 0, 500), (50, -2, 285), (50, 14, 60), (6, -90, -58), (0, 26, -58), 130))
ARM8 = dict(okami=([(451, 152, 7), (480, 149, 18), (505, 148, 25), (530, 153, 33), (550, 169, 49), (572, 188, 66), (600, 181, 63), (650, 163, 56), (700, 145, 47), (752, 124, 41), (808, 97, 34)], [(222, -14, 572), (238, -30, 535)], (250, -44, 507),
                   [(30, 9), (36, 26), (40, 42), (38, 58), (22, 72), (16, 70), (13, 64), (13, 57), (15, 50), (18, 45), (18, 33)], 5, None, .1, .94))
ARM8['mio'] = ([(z+(12 if z < 540 else 6 if z < 560 else 0), *q) for z, *q in ARM8['okami'][0]], *ARM8['okami'][1:])
for q in (HAND8, LEG8): q['mio'] = q['okami']
# 源次：灘吉から写して、袖と手の位置を合わせた
HAND8['genji'] = ((106, 20, 806), (176, 14, 668), (236, -38, 534)); LEG8['genji'] = ((60, 0, 470), (66, 4, 262), (52, 22, 60), (4, -90, -58), (0, 32, -58), 24)
ARM8['genji'] = ([(530, 174, 8), (546, 184, 24), (566, 196, 40), (588, 204, 54), (620, 188, 55), (660, 170, 52), (700, 154, 47), (750, 133, 42), (808, 103, 33)], [(222, -20, 578), (236, -38, 534)], (252, -54, 502), [(-2, 12), (0, 38), (2, 48), (6, 52), (14, 53), (20, 52), (24, 48), (24, 43), (26, 32)], 5, None, .1, 1.08)
SIZE8 = dict(okami=.94, mio=.92, genji=1.08)
GAIT8 = dict(okami=(1.10, 176, 18, .5), mio=(1.08, 190, 20, .6), genji=(1.28, 226, 20, .6))
FOLD8 = dict(okami=(30, -152, 556), mio=(30, -146, 556)); FOLD8['genji'] = (0, 0, 0); BOW8 = dict(okami=5, mio=1, genji=2)
HEADW = ('okami', 'mio', 'genji')      # 頭。お絹の骨組みを、三面図の目・鼻・口の高さへ合わせる
Z0 = (870, 873, 878, 886, 893, 901, 912, 926, 946, 970, 990, 1005, 1016)
KAO = dict(okami=dict(z=((870, 896, 921, 951, 1016), (868, 896, 919, 947, 1026)), w=(8, 15, 23, 31.5, 37, 41, 44.5, 46.5, 48, 48.5, 46, 37, 14), dy=0, ear=(50, 14, 926)),
           mio=dict(z=((870, 896, 921, 951, 1016), (871, 899.5, 920, 950, 1026)), w=(8, 14.5, 21.5, 29.5, 35, 39, 42.5, 45, 47, 47.5, 45, 37, 14), dy=0, ear=(49, 12, 933)),
           genji=dict(z=((870, 896, 921, 951, 1016), (862, 897, 918, 946, 1023)), w=(15, 25, 35, 42, 46, 48.5, 50, 51, 52, 52, 49, 40, 17), F=(-46, -55, -60, -62.5, -64, -65, -65.5, -66, -67.5, -67, -62, -51, -28), dy=0, ear=(53, 17, 932)))
# 生え際（横から見た、奥行き → 髪の下の端の高さ）
HL8 = dict(okami=((-80, -61, -52, -42, -30, -20, -11, -4, 24, 29, 33, 90), (1003, 1001, 993, 981, 970, 954, 941, 938, 938, 914, 890, 884)),
           mio=((-80, -64, -59, -54, -47, -38, -26, -12, 0, 16, 22, 27, 33, 90), (1006, 1005, 997, 983, 965, 954, 947, 946, 945, 943, 932, 912, 890, 884)),
           genji=((-80, -31, -27, -18, -14, -9, -3, 3, 26, 31, 37, 60, 90), (1100, 1004, 986, 966, 950, 930, 920, 942, 948, 926, 905, 896, 894)))


# 横顔の線（設計図から測った、高さ → 奥行き）。鼻筋・鼻先・鼻の下
HANA = dict(okami=((914, 917, 919.5, 923, 928, 934, 940, 946, 954, 964), (-69.5, -73, -75.4, -76.4, -74.8, -71.6, -68.6, -66.7, -66.3, -65)),
            mio=((914, 917, 919.5, 923, 928, 934, 940, 946, 954, 964), (-69.5, -73, -75.6, -76.4, -74.8, -71, -67.8, -65.9, -65.7, -65)),
            genji=((911, 914, 917, 920.5, 925, 931, 937, 943, 951, 962), (-70, -73.5, -76, -77.4, -76, -73, -70.6, -68.6, -68.6, -69)))


def hana(n, s):
    """鼻。横顔の線を峰にして、両脇へなだらかに下ろす。下は斜めに切り上げ、小鼻と鼻の穴を付ける"""
    w = {'okami': 1.12, 'genji': 1.28}.get(n, 1.); dz = -3 if n == 'genji' else 0; sx_ = lambda a, b, k: np.maximum(a, b)+np.maximum(k-np.abs(a-b), 0)**2/(4*k)
    def f(x, y, z):
        R = np.interp(z, *HANA[n]); z = z-dz; rho = np.interp(z, (916, 924, 934, 946, 964), (5.4, 5.2, 3.6, 3.8, 6))*w; m = np.interp(z, (916, 926, 940, 964), (1.15, 1.25, 1.15, .8))/w
        a = (R-rho+np.sqrt(rho**2+(m*x)**2)-y)/np.sqrt(1+m*m); return sx_(sx_(a, (916.-(y+70)*.22-z)*.9, 3.), np.maximum(z-962, y+44), 2.)
    s._put(f, (-24, -82, 904), (24, -42, 966), 5., False); s.ell((9.4*w, -62.5, 920.6+dz), (4.1*w, 7.6, 5.4), 3.2); s.ell((4.9*w, -67.5, 914.2+dz), (2.1, 3.8, 2.0), 1.6, sub=True)


def head8(n):
    k = KAO[n]; Z = lambda z: float(np.interp(z, *k['z'])); dy = k['dy']; s = Field((-100, -104, k['z'][1][0]-90), (100, 108, k['z'][1][-1]+16), 1.6)
    q = lambda P: [(x, y+dy, Z(z)) for x, y, z in P]; E = lambda c, r, kk, **g: s.ell(q([c])[0], r, kk, **g)
    F = k['F'] if 'F' in k else (-42, -49, -56, -60.5, -63, -64.5, -65, -65.5, -66, -68.5, -67, -60, -40); B = (-30, -27, -20, -9, 0, 9, 20, 34, 52, 62, 60, 50, 24)
    s.loft([(0, (a+b)/2+dy, Z(z), w, (b-a)/2) for z, w, a, b in zip(Z0, k['w'], F, B)], 4, p=2.15); s.cap((0, 27, Z(870)-84), (0, 7, Z(900)), *((40, 35) if n == 'genji' else (32, 28)), 7, .95)
    E((22, -63, 951), (12.5, 4, 7.5), 9, sub=True); E((21.5, -50.5, 950.5), (12.5, 10.5, 7.2), 4); E((27, -46, 926), (14.5, 12, 13), 13)
    s.ell((0, -53.5, 982), (27, 13.5, 25), 14, mir=False); hana(n, s)      # 額の張りと、鼻
    s.path(q([(-17, -57.5, 899), (-7, -64, 902), (0, -64.5, 901), (7, -64, 902), (17, -57.5, 899)]), (1.5, 3., 3.2, 3., 1.5), 4); s.path(q([(-12, -59.5, 895), (0, -63, 893), (12, -59.5, 895)]), (1.7, 3.5, 1.7), 4)
    E((0, -51, 880), (13, 9, 8), 8, mir=False); x, y, z = k['ear']; s.ell((x-3, y, z), (6.5, 12, 14.5), 4, R=rot('z', -14)); s.ell((x+3, y-2, z+2), (3.3, 6, 8.5), 3, R=rot('z', -14), sub=True)
    if n == 'genji':      # 眉の骨、頬骨、口ひげと顎ひげの厚み。大きな耳
        s.ell((19, -54, 959), (19, 10, 6.5), 11, R=rot('z', -14)); s.ell((36, -42, 926), (13, 13, 10), 12); s.ell((53, 17, 933), (6, 13, 20), 4, R=rot('z', -20)); s.ell((57, 14, 936), (3.2, 6, 11), 3, R=rot('z', -20), sub=True); s.path([(-24, -54, 896), (-10, -64.5, 905.5), (0, -66, 906.5), (10, -64.5, 905.5), (24, -54, 896)], (2, 3.4, 3, 3.4, 2), 4); s.ell((0, -52, 873), (20, 12, 11), 10, mir=False); s.ell((0, -3, 994), (49, 57, 31), 10, mir=False)
    return s


def hae(n, x, y, z):
    """生え際からの高さ。正なら髪"""
    return z-np.interp(y+np.maximum(np.abs(x)-40, 0)*.35, *HL8[n])+(np.clip(np.abs(x)-3, 0, 26)*.55*np.clip((-46-y)/8, 0, 1) if n == 'mio' else 0)


def hair8(n, s, shell):
    E, L = s.ell, s.loft
    if n == 'okami':      # 前を膨らませて上げ、脇に鬢を張り、襟足に髱。後ろに団子
        o = s.f.copy(); s.f[:] = 30.; L([(0, 46, 894, 14, 9), (0, 45, 899, 27, 19), (0, 42, 908, 42, 31), (0, 34, 922, 52, 44), (0, 16, 934, 61, 60), (0, 7, 943, 69, 69), (0, 5, 958, 71.5, 71), (0, 3, 980, 68.5, 70), (0, 0, 1000, 61, 65), (0, -3, 1016, 49, 58), (0, -8, 1028, 38, 46), (0, -12, 1036, 27, 33), (0, -14, 1041, 12, 15)], 4, p=2.2, fold=.8, nf=30, seed=3)
        X, Y, Z_ = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True); d = hae(n, X, Y, Z_); s.f = np.maximum(s.f+11*np.clip((20-d)/20, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1), -d); s.f = np.minimum(o, s.f).astype(np.float32)      # 生え際では、頭の面へ沈めて薄くする
        s.path([(-40, -44, 1004), (-22, -55, 1010), (0, -58, 1011), (22, -55, 1010), (40, -44, 1004)], (9, 13, 14, 13, 9), 9)      # 前髪の張り
        E((0, 77, 990), (32, 19, 30), 3, mir=False); s.path([(20*np.cos(t), 91, 990+17*np.sin(t)) for t in np.linspace(.4, 5.9, 18)], 5, 4)      # 団子

    if n == 'mio':      # 真ん中で分けて撫でつけ、首の後ろで結ぶ
        o = s.f.copy(); s.f[:] = 30.; L([(0, 48, 889, 16, 9), (0, 46, 895, 28, 20), (0, 42, 905, 43, 31), (0, 34, 918, 54, 42), (0, 18, 932, 61, 56), (0, 7, 945, 65, 67), (0, 4, 962, 66, 70), (0, 1, 982, 65, 69), (0, -4, 1002, 59, 64), (0, -5, 1016, 50, 53), (0, -3, 1027, 38, 38), (0, 0, 1034, 24, 25), (0, 3, 1038, 10, 12)], 4, p=2.15, fold=.7, nf=34, seed=3)
        X, Y, Z_ = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True); d = hae(n, X, Y, Z_); s.f = s.f+7*np.clip((16-d)/16, 0, 1.4)**2*np.clip((-4-Y)/10, 0, 1)+2.6*np.exp(-(X/2.2)**2)*np.clip((20-Y)/20, 0, 1); s.f = np.minimum(o, np.maximum(s.f, -d)).astype(np.float32)
        w_ = lambda P, R_: (lambda u, v: s.path(np.stack([CubicSpline(u, A(P, float)[:, i])(v) for i in range(3)], 1).tolist(), tuple(np.interp(v, u, R_)), 1.2))(np.arange(len(P)), np.linspace(0, len(P)-1, 16))
        for g in (1, -1): w_([(g*43, -38, 972), (g*50, -27, 946), (g*52.5, -17, 922), (g*51, -13, 902), (g*46.5, -16, 882)], (2.6, 2.1, 1.7, 1.5, .8)); w_([(g*61, 12, 940), (g*63, 20, 914), (g*60, 23, 894), (g*55, 22, 876)], (2.0, 1.7, 1.5, .8))      # ほつれた後れ毛

    if n == 'genji':      # 月代を剃り、脇と後ろの髪だけを後ろの髷へ集める
        o = s.f.copy(); s.f[:] = 30.; L([(0, 41, 884, 22, 8), (0, 36, 894, 36, 18), (0, 24, 913, 49, 38), (0, 9, 934, 56, 57), (0, 2, 954, 58.5, 67), (0, 1, 976, 57, 66), (0, 2, 994, 52.5, 60), (0, 3, 1008, 44, 50), (0, 4, 1018, 30, 36)], 4, fold=.9, nf=34, seed=3)
        X, Y, Z_ = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True); d = np.minimum(hae(n, X, Y, Z_), saka(X, Y)-Z_); s.f = np.minimum(o, np.maximum(s.f+6*np.clip((9-d)/9, 0, 1.4)**2, -d)).astype(np.float32)
        s.path([(0, 66, 978), (0, 64, 992), (0, 57, 1006)], (13, 12, 11), 6); E((0, 68, 1000), (13, 12, 13), 3, mir=False); s.path([(0, 61, 1006), (0, 51, 1015), (0, 37, 1020), (0, 25, 1021)], (9, 10, 11, 9), 4)      # 髷
        s.path([(12*np.sin(t), 61+4*np.cos(t), 1009-9*np.cos(t)) for t in np.linspace(0, 6.283, 18)], 2.4, 1)


def saka(x, y): return np.interp(y, (-40, 0, 30, 60), (1000, 1001, 1000, 997))      # 月代の下の端


def body8(n, s, shell, feet, band, on, flat, collar):
    L, E = s.loft, s.ell
    if n == 'okami':
        L([(0, 0, 74, 104, 88), (0, 0, 98, 111, 92), (0, -4, 300, 111, 85), (0, -5, 430, 113, 90), (0, -4, 540, 107, 91), (0, -6, 610, 96, 88)], 4, p=2.5, fold=3, nf=6, seed=3); on([(-84, 78), (-84, 200), (-82, 330)], 4, 5)
        L([(0, -5, 560, 104, 93), (0, -5, 590, 99, 90)], 4, p=2.5)
        L([(0, -6, 600, 94, 86), (0, -5, 690, 99, 90), (0, -1, 740, 102, 90), (0, 7, 790, 98, 76), (0, 16, 828, 74, 54), (0, 27, 853, 44, 33), (0, 37, 868, 33, 21)], 5, p=2.45, fold=4, nf=7, seed=5)
        feet(s, 52, 12, 14, 23, .22)
    if n == 'mio':
        L([(0, 0, 92, 108, 88), (0, -2, 112, 119, 95), (0, -3, 200, 118.5, 93), (0, -4, 300, 116, 88), (0, -5, 430, 114, 90), (0, -4, 520, 108, 91), (0, -6, 562, 99, 88), (0, -6, 590, 86, 78), (0, -6, 604, 85, 77)], 4, p=2.5, fold=3, nf=6, seed=3); on([(-78, 96), (-78, 200), (-80, 330), (-82, 470)], 4, 5)
        L([(0, -6, 590, 86, 78), (0, -6, 632, 87, 79), (0, -5, 656, 98, 90), (0, -5, 690, 100, 91), (0, -1, 740, 102, 90), (0, 7, 790, 98, 76), (0, 16, 828, 74, 54), (0, 27, 853, 44, 33), (0, 37, 868, 33, 21)], 5, p=2.45, fold=4, nf=7, seed=5)
        feet(s, 50, 12, 14, 21, .22)
    if n == 'genji':      # 灘吉から写した。股引・脚絆・仕事着
        L([(49, 23, 62, 24, 27), (50, 22, 100, 27, 30), (54, 20, 145, 34, 38), (57, 18, 184, 38.5, 43), (59, 14, 212, 37, 43)], 5, fold=1.6, nf=5, seed=3)
        for a, b, k in ((82, 96, 0), (92, 104, 1), (108, 126, 0), (128, 148, 1), (134, 152, 0), (166, 186, 1), (180, 194, 0), (190, 200, 1)): m = (a+b)/2; r = np.interp(m, (62, 100, 145, 184), (24, 27, 34, 38.5)); c_ = np.interp(m, (62, 100, 145, 184), (49, 50, 54, 57)); y_ = np.interp(m, (62, 145, 184), (23, 20, 18)); s.path([(c_+(r+.6)*np.sin(t), y_-(r*1.11+.6)*np.cos(t), a+(b-a)*(.5+.5*np.sin(t+k*np.pi))) for t in np.linspace(0, 6.283, 20)], 2.6, 2, mir=True)
        L([(58, 12, 204, 38, 46), (67, 8, 222, 50, 58), (69, 2, 262, 48, 60), (67, -2, 310, 52, 66), (62, -2, 370, 58, 74), (54, 0, 450, 60, 84)], 9, p=2.35, fold=6, nf=7, seed=4)
        L([(0, 0, 400, 112, 86), (0, 0, 480, 112, 90), (0, -3, 556, 98, 82)], 6, p=2.5)
        shell(s, lambda: L([(0, 2, 398, 139, 112), (0, 2, 420, 137, 112), (0, 1, 480, 129, 108), (0, -1, 530, 116, 98), (0, -3, 556, 103, 86), (0, -3, 600, 97, 82)], 4, p=2.6, jag=5, fold=5, nf=9, seed=6), lambda x, y, z: np.where((np.abs(x) > 80) & (z < 470), 4-np.abs(y-14)-(z-398)*.05, np.where((y < 0) & (z < 450), 1.5-np.abs(x+73)-(z-398)*.02, -30.)))
        L([(0, -3, 552, 98, 82), (0, -3, 600, 98, 82)], 3, p=2.5)
        L([(0, -2, 594, 97, 82), (0, -1, 606, 108, 92), (0, 0, 628, 118, 100), (0, 3, 700, 114, 100), (0, 9, 760, 112, 90), (0, 16, 806, 100, 68), (0, 24, 836, 78, 52), (0, 32, 858, 50, 38), (0, 38, 872, 40, 26)], 5, p=2.45, fold=4.5, nf=8, seed=5)


class Kawa:
    """いまの体の表面。物を沿わせるのに使う"""
    def __init__(k, B): k.B = B
    def y(k, x, z, back=False):
        r = []
        for q in k.B:
            i, m = round((x-q.lo[0])/q.h), round((z-q.lo[2])/q.h)
            if 0 <= i < q.n[0] and 0 <= m < q.n[2]:
                c = np.flatnonzero(q.f[i, :, m] < 0)
                if len(c): r.append(q.lo[1]+q.h*c[-1 if back else 0])
        return 0. if not r else max(r) if back else min(r)
    def z(k, x, y):
        r = []
        for q in k.B:
            i, j = round((x-q.lo[0])/q.h), round((y-q.lo[1])/q.h)
            if 0 <= i < q.n[0] and 0 <= j < q.n[1]:
                c = np.flatnonzero(q.f[i, j] < 0)
                if len(c): r.append(q.lo[2]+q.h*c[-1])
        return max(r)


un_ = lambda v: v/(np.linalg.norm(v)+1e-9)


def obi_tape(s, P, U, w, t):
    """平たい紐。P の折れ線に、U の向きへ幅 w、厚さ t"""
    P, U = A(P, float), A(U, float); m = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; u = np.linspace(0, m[-1], max(int(m[-1]/5), 6)); f = lambda Q: np.stack([np.convolve(np.pad(np.interp(u, m, Q[:, i]), 3, mode='edge'), np.ones(7)/7, 'valid') for i in range(3)], 1); P, U = f(P), f(U); T = np.gradient(P, axis=0); U = U-T*((U*T).sum(1)/(T*T).sum(1))[:, None]; U /= np.linalg.norm(U, axis=1, keepdims=True)
    N_ = np.cross(U, T); N_ /= np.linalg.norm(N_, axis=1, keepdims=True); T /= np.linalg.norm(T, axis=1, keepdims=True)
    for i in range(0, len(P)-1):      # 一枚の布として、短い板をつなぐ
        c, h, e, v, q = (P[i]+P[i+1])/2, np.linalg.norm(P[i+1]-P[i])/2+1.6, un_(T[i]+T[i+1]), un_(U[i]+U[i+1]), un_(N_[i]+N_[i+1]); r = w+t+h+3
        s._put(lambda x, y, z: mx([np.abs((x-c[0])*v[0]+(y-c[1])*v[1]+(z-c[2])*v[2])-w, np.abs((x-c[0])*q[0]+(y-c[1])*q[1]+(z-c[2])*q[2])-t, np.abs((x-c[0])*e[0]+(y-c[1])*e[1]+(z-c[2])*e[2])-h]), c-r, c+r, 1., False)


def plate(s, q0, q1, w, t, k=1.5, up=(0, 1, 0)):
    """木札や板。q0 から q1 へ、幅 w（半分）・厚さ t（半分）"""
    a, b = A(q0, float), A(q1, float); L_ = np.linalg.norm(b-a); d = (b-a)/L_; n_ = A(up, float); n_ = n_-d*(n_@d); n_ /= np.linalg.norm(n_); u = np.cross(d, n_); c = (a+b)/2
    s._put(lambda x, y, z: np.maximum(np.maximum(np.abs((x-c[0])*u[0]+(y-c[1])*u[1]+(z-c[2])*u[2])-w, np.abs((x-c[0])*n_[0]+(y-c[1])*n_[1]+(z-c[2])*n_[2])-t), np.abs((x-c[0])*d[0]+(y-c[1])*d[1]+(z-c[2])*d[2])-L_/2), np.minimum(a, b)-w-t-4, np.maximum(a, b)+w+t+4, k)


def eri(K, n):
    """襟を、一枚の布の帯として作る。n：女将・澪は白い下襟つき、源次は胸の開いた仕事着"""
    w = 13. if n != 'genji' else 12.; s = Field((-84, -128, 556), (84, 84, 900), 1.6); y = lambda x, z, e: K.y(x, z)-e
    S = [((-14, 55.5, 866), (0, .4, -.92)), ((0, 57, 866), (0, .4, -.92)), ((30, 50, 866), (.4, .3, -.85)), ((47, 28, 863), (.75, .15, -.62)), ((51, 5, 855), (.85, 0, -.52)), ((47, -17, 842), (.88, -.15, -.45))]
    F = dict(okami=[(38, 822), (24, 794), (6, 762), (-14, 728), (-26, 700)], mio=[(38, 820), (23, 790), (4, 752), (-17, 712), (-34, 672), (-42, 642)], genji=[(42, 822), (32, 794), (19, 762), (-2, 722), (-26, 680), (-47, 640), (-60, 600)])[n]
    B = dict(okami=[(38, 822), (24, 794), (8, 766)], mio=[(38, 820), (23, 790), (8, 762)], genji=[(42, 822), (32, 794), (17, 758), (4, 734)])[n]
    for g, Q, e in ((-1, B, 1.5), (1, F, 3.6)): P = [(g*a, b, c) for (a, b, c), _ in S]+[(g*x, y(g*x, z, e), z) for x, z in Q]; U = [(g*a, b, c) for _, (a, b, c) in S]+[(g*.85, -.1, -.52)]*len(Q); obi_tape(s, P, U, w, 2.6)
    o = [('Eri', s, .12)]
    if n == 'genji': return o
    s = Field((-60, -118, 740), (60, 76, 900), 1.5); S = [((-12, 49, 877), (0, .3, -.95)), ((0, 50, 877), (0, .3, -.95)), ((23, 44, 877), (.3, .3, -.9)), ((36, 25, 873), (.6, .15, -.75)), ((39, 3, 864), (.75, 0, -.65)), ((35, -18, 850), (.85, -.1, -.5))]      # 下の白い襟
    for g, Q, e in ((-1, [(27, 828), (14, 802), (2, 780)], 0.), (1, [(27, 828), (14, 802), (0, 778), (-6, 766)], 1.)): P = [(g*(a+4.5*uz*ux/np.hypot(ux, uy)), b+4.5*uz*uy/np.hypot(ux, uy), c-4.5*np.hypot(ux, uy)) for (a, b, c), (ux, uy, uz) in S]+[(g*x, y(g*x, z, e), z) for x, z in Q]; U = [(g*a, b, c) for _, (a, b, c) in S]+[(g*.85, -.1, -.52)]*len(Q); obi_tape(s, P, U, 8.5, 2.)
    return o+[('Juban', s, .08)]


def snug(q, P, e, m=26):
    """点の列をなめらかにつなぎ、足の面から e だけ浮いた所へ寄せる"""
    P = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; P = CubicSpline(u, P)(np.linspace(0, u[-1], m)); f = lambda p: ndi.map_coordinates(q.f, ((p-q.lo)/q.h).T, order=1, mode='nearest')
    for _ in range(14):
        g = np.stack([f(P+d)-f(P-d) for d in np.eye(3)*2.], 1); g /= np.linalg.norm(g, axis=1, keepdims=True)+1e-6; P = P-g*np.clip(f(P)-e, -4, 4)[:, None]*.7; P[:, 2] = np.maximum(P[:, 2], 12)
    return P.tolist()


def waraji(q, c0, y0, r=2.8, tz=0):
    """草鞋の緒。q は足の形、c0・y0 は足首の中心"""
    s = Field((-116, -98, 0), (116, 76, 104), 1.25); C = lambda P: s.path(snug(q, [(c0+x, y0+y, z) for x, y, z in P], r*.55), r, 1, mir=True)
    for z in (71, 79): s.path(snug(q, [(c0+24*np.sin(t), y0-24*np.cos(t), z+tz+2.5*np.sin(t+z)) for t in np.linspace(0, 6.283, 13)], r*.5, 30), r, 1, mir=True)
    C([(11, -70, 38), (19, -61, 36), (28, -47, 26), (33, -32, 13)]); C([(11, -70, 38), (3, -59, 38), (-9, -45, 32), (-20, -28, 13)]); C([(11, -70, 38), (11.5, -79, 32), (11.5, -87, 20)])      # 前緒から両脇へ
    C([(0, -28, 68), (14, -24, 54), (24, -14, 36), (29, -4, 14)]); C([(0, -28, 68), (-12, -24, 54), (-20, -14, 36), (-23, -4, 14)])      # 足首から斜めに下りる
    C([(24, 2, 70), (26, 6, 46), (28, 2, 14)]); C([(-23, 2, 70), (-23, 6, 46), (-23, 2, 14)]); C([(28, 4, 14), (25, 20, 34), (14, 30, 46), (0, 33, 48), (-14, 30, 46), (-22, 20, 34), (-23, 4, 14)])      # 踵を回る
    return s


TAGS = (((78, 547), (77, 466), 13), ((97, 549), (113, 472), 13), ((117, 556), (141, 491), 12))      # 鍵の木札（上、下、半分の幅）


def dogu8(n, parts, shell):
    d = {q[0]: q[1] for q in parts}; o = eri(Kawa([d['Body']]), n)
    if n == 'okami':
        s = Field((-140, -140, 300), (140, 60, 622), 1.8)      # 前掛け
        shell(s, lambda: s.loft([(0, -5, 328, 125, 103), (0, -5, 352, 124.5, 103), (0, -6, 440, 121, 99), (0, -5, 540, 110, 96), (0, -6, 604, 100, 92)], 3, p=2.5, jag=3, fold=3, nf=8, seed=8), lambda x, y, z: y+16+np.maximum(z-540, 0)*.03)
        K = Kawa([s]); q = lambda P, e=2.: [(x, K.y(x, z)-e, z) for x, z in P]
        s.path([(101*np.sin(t), -6-93*np.cos(t), 594) for t in np.linspace(-1.5, 1.5, 30)], 7, 4)      # 前掛けの紐と、結び
        s.ell((0, -105, 586), (13, 9, 13), 3, mir=False)
        for g in (1, -1): s.path([(g*4, -106, 588), (g*28, -111, 594), (g*40, -106, 577), (g*16, -108, 573)], (5, 7, 7, 4), 3)
        for P in ([(-7, 580), (-24, 552), (-37, 530)], [(7, 580), (26, 546), (31, 518)]): P = q(P, 3); obi_tape(s, P, [(1, 0, .45 if P[0][0] > 0 else -.45)]*3, 9, 3.4)
        s.path(q([(-111, 497), (-110, 412), (-52, 406), (-51, 490)], .6), 2, 1.5)      # 物入れの縫い目
        o.append(('Mae', s, .11))
        s = Field((-106, -110, 536), (106, 128, 702), 1.8); B = d['Body']; L = s.loft      # 帯・お太鼓・帯締め・帯揚げ
        L([(0, -6, 603, 100, 91), (0, -6, 686, 101, 92)], 2.5, p=2.5, fold=1.2, nf=9, seed=2)
        s.path([(101*np.sin(t), -6-92*np.cos(t), 690+3*np.cos(t*3)) for t in np.linspace(0, 6.283, 40)], 6, 3); s.path([(103*np.sin(t), -6-94*np.cos(t), 641+1.5*np.sin(t*2)) for t in np.linspace(0, 6.283, 40)], 5, 1.5); s.path([(11*np.cos(a), -103, 641+7*np.sin(a)) for a in np.linspace(0, 6.283, 18)], 3.6, 1.2); s.path([(-15, -100, 645), (-3, -106, 643), (6, -106, 638), (16, -100, 636)], 4, 1.2)
        s._put(lambda x, y, z: np.linalg.norm(np.stack(np.broadcast_arrays(np.maximum(np.abs(x)-66, 0), np.maximum(np.abs(y-93+(z-636)**2*.0035)-13, 0), np.maximum(np.abs(z-638)-42, 0))), axis=0)-8, (-80, 60, 578), (80, 124, 696), 3); s._put(lambda x, y, z: np.linalg.norm(np.stack(np.broadcast_arrays(np.maximum(np.abs(x)-68, 0), np.maximum(np.abs(y-88)-3, 0), np.maximum(np.abs(z-565)-20, 0))), axis=0)-5, (-80, 60, 536), (80, 104, 600), 1.5)
        o.append(('Obi', s, .13))
        K = Kawa([d['Body'], d['ArmL'], d['ArmR']]); s = Field((-128, -140, 680), (138, 140, 900), 1.6)      # 襷
        for g in (1, -1):
            f = [(g*x, K.y(g*x, z)-e, z) for x, z, e in ((97, 696, 3.2), (97, 730, 3.2), (94, 770, 3.2), (87, 808, 4.5), (79, 834, 7))]; top = [(g*x, y, K.z(g*x, y)+(9. if y < 0 else 5.)) for x, y in ((72, -12), (67, 14), (62, 36))]; b = [(g*x, K.y(g*x, z, True)+(7 if z > 800 else 3.6), z) for x, z in ((50, 838), (28, 812), (0, 784), (-30, 756), (-58, 731), (-78, 713))]
            obi_tape(s, f+top+b, [(g*1., .25, .0)]*4+[(g*1., .3, .3)]+[(g*.9, .25, .3)]*3+[(g*.68, 0, -.73)]*6, 7.2, 2.2)
        x, z = 98, 768; y = K.y(x, z)-5; s.ell((x, y, z), (6.5, 5.5, 8), 2, mir=False)      # 左胸の結び目
        for P in ([(98, 772), (101, 790), (104, 808)], [(98, 764), (100, 748), (107, 728)]): obi_tape(s, [(a, min(K.y(a, b), y)-3, b) for a, b in P], [(1, 0, 0)]*3, 6.5, 2.4)
        o.append(('Tasuki', s, .11))
        K = Kawa([d['Body'], dict((a, b) for a, b, _ in o)['Mae'], d['ArmL']]); s = Field((56, -146, 456), (160, 0, 630), 1.25); ys = min(K.y(x, z) for x, z in ((78, 500), (90, 520), (78, 470)))-7      # 鍵の木札
        for i, ((x0, z0), (x1, z1), w) in enumerate(TAGS):
            y0 = min(ys+i*4.5+(4 if i == 2 else 0), 0); plate(s, (x0, y0, z0), (x1, y0-1, z1), w, 2.6); u = A([x0-x1, 0, z0-z1], float); u /= np.linalg.norm(u); p = A([x0, y0, z0])-u*7; s._put(lambda x, y, z: np.hypot(x-p[0], z-p[2])-2.6, (p[0]-6, y0-9, p[2]-6), (p[0]+6, y0+9, p[2]+6), .6, True); s.path([tuple(p), tuple(p+u*16), (88+i*5, ys, 574), (84+i*3, -92, 604)], 1.9, 1)
        s.path([(88+11*np.cos(t), ys-1, 571+11*np.sin(t)) for t in np.linspace(0, 6.283, 20)], 2.2, 1); o.append(('Kagi', s, .06))
        s = Field((-66, 20, 962), (60, 100, 1052), 1.2); c0, e = A([0, 50, 1014.]), A([0, -.50, .866]); m = A([0, .866, .5])      # 木の櫛
        s._put(lambda x, y, z: (lambda v, w: mx([np.hypot(x, v+42)-61, 26-np.hypot(x, v+42), np.abs(x)*.94-(v+42)*.72, np.abs(w)-3.4]))((y-c0[1])*e[1]+(z-c0[2])*e[2], (y-c0[1])*m[1]+(z-c0[2])*m[2]), (-44, 24, 974), (44, 78, 1046), .8, False)
        s.path([(-24, 74, 984), (-42, 72, 988), (-58, 66, 992)], (2.4, 2.6, 2.2), 1); o.append(('Kushi', s, .04))
    if n == 'mio':
        s = Field((-112, -118, 552), (112, 100, 656), 1.7)      # 巻いた帯。三重の折りと、前の結び
        s.loft([(0, -6, 576, 99, 90), (0, -6, 605, 97, 88.5), (0, -6, 638, 97, 88)], 3, p=2.5, fold=1., nf=9, seed=2); s.f += 0
        for z, a, f, w in ((579, 5, 0, 7), (597, -4, 1, 6.5), (614, 5, 2.4, 7), (634, 3, .6, 6.5)): s.path([((95+(z < 590)*2)*np.sin(q), -6-(86+(z < 590)*2)*np.cos(q), z-(7 if z < 590 else 0)*np.cos(q)*(np.cos(q) > 0)+a*np.sin(q+f)) for q in np.linspace(0, 6.283, 44)], w, 2)
        s.path([(-19, -97, 594), (-6, -101, 604), (8, -100, 611), (15, -97, 606)], (5, 8, 8, 5), 2); s.path([(-12, -97, 609), (0, -101, 602), (17, -97, 598)], (4, 7, 5), 1.5); o.append(('Obi', s, .13))
        K = Kawa([s, d['Body']]); B = Kawa([d['Body']]); y1, y0 = [min(B.y(x, z) for x in (22, 34, 46, 58, 70))-3 for z in (672, 650)]; s = Field((0, -124, 612), (88, -50, 692), 1.2)      # 帯に挿した櫛
        s._put(lambda x, y, z: mx([(np.abs((x-45-(z-640)*.12)/29)**2.5+np.abs((z-640)/36)**2.5-1)*12, 632-z, np.abs(y-y0-(y1-y0)*(z-646)/28)-3.]), (6, -120, 616), (84, -56, 688), .8, False); o.append(('Kushi', s, .04))
        ys = min(B.y(x, z) for x, z in ((78, 500), (84, 520), (74, 460)))-6; f = lambda P: [(x, ys+max(x-92, 0)*.55, z) for x, z in P]; s = Field((52, ys-14, 392), (146, ys+60, 632), 1.25)      # 帯に下げた和鋏
        ring = lambda c, a, b, th: [(c[0]+a*np.cos(q)*np.cos(th)-b*np.sin(q)*np.sin(th), c[1]+a*np.cos(q)*np.sin(th)+b*np.sin(q)*np.cos(th)) for q in np.linspace(0, 6.283, 28)]
        s.path(f(ring((83, 508), 12.5, 31, .22)), 2.9, 1); s.path(f(ring((112, 513), 9.5, 32, .20)), 2.9, 1)
        for P in ([(98, 494), (108, 480), (118, 464), (126, 438), (133, 404)], [(114, 484), (118, 468), (121, 448), (126, 424), (131, 404)]): s.path(f(P), (3, 4.4, 6.2, 5.6, 1.3), 1)
        k = [(97, 541), (91, 562), (84, 590), (77, 612), (71, 620)]; ob = [min(K.y(x, z)-2.5, ys) if z > 566 else ys-2 for x, z in k]
        for e in (0, 4): s.path([(x+e, y, z) for (x, z), y in zip(k, ob)], 2., .6)
        s.path([(a, b-1, e) for a, b, e in f(ring((97, 541), 5, 7, 0))], 2.2, .8); o.append(('Hasami', s, .08))
        s = Field((-58, 44, 584), (58, 136, 900), 1.6); s.loft([(0, 98, 592, 3, 3), (3, 99, 612, 11, 7), (0, 101, 640, 23, 11), (0, 103, 680, 36, 14.5), (0, 102, 725, 40, 16), (0, 97, 772, 36, 16), (0, 88, 820, 28, 15), (0, 77, 862, 20, 13), (0, 68, 886, 12, 11), (0, 62, 894, 11, 10)], 3, mir=False, p=2.2, fold=2.4, nf=13, seed=6)      # 垂らした髪
        for P in ([(-26, 103, 690), (-31, 104, 640), (-25, 103, 604)], [(26, 103, 690), (30, 105, 650), (24, 104, 616)], [(-10, 100, 660), (-11, 100, 630), (-12, 99, 598)]): s.path(P, (7, 5, 1.4), 3)
        o.append(('Fusa', s, .10)); s = Field((-40, 40, 846), (40, 112, 912), 1.2)      # 白い結び紐
        for z in (887, 893.5): s.path([(16*np.cos(q), 66+14.5*np.sin(q), z+3*np.sin(q)*-1) for q in np.linspace(0, 6.283, 24)], 4.2, 1.2)
        for g in (1, -1): obi_tape(s, [(g*5, 82, 890), (g*14, 86, 880), (g*21, 91, 868), (g*26, 95, 857)], [(1, 0, g*.5)]*4, 5.6, 1.8)
        s.ell((0, 82, 891), (6, 4.5, 6), 1.5, mir=False); o.append(('Himo', s, .05))
        from npc_shape import feet; feet(d['Body'], 50, 12, 14, 21, .22); q_ = d['Body']; q_.f = np.maximum(q_.f, (.7-q_.lo[2]-q_.h*np.arange(q_.n[2]))[None, None, :].astype(np.float32)); o.append(('Waraji', waraji(q_, 50, 12), .09))
    if n == 'genji': o += dogu_genji(d)
    return o


def dogu_genji(d):
    """源次の持ち物：素足と草鞋、鉢巻、腰帯、首から提げた守り袋、腰の墨壺・糸車・物差し・金槌"""
    o = []; s = Field((-112, -96, -2), (112, 80, 92), 1.4); x, y = 51, 22      # 素足。指を分ける
    s.cap((x, y, 100), (x, y, 34), 20, 20, 8); s.path([(x, y+9, 25), (x+4, y-34, 25), (x+11, y-72, 17)], (23.5, 24, 17), 9, mir=True); s.ell((x+22, y-1, 44), (6, 7, 7), 6); s.ell((x-20, y-3, 47), (6, 7, 7), 6)
    for a, b, r in ((0, -88, 9.6), (12.5, -90, 7.4), (21.5, -86, 7), (29.5, -80, 6.6), (36.5, -72, 6.2)): s.path([(x+a*.7+3, y+b+22, 18), (x+a, y+b+6, 15), (x+a+1, y+b-2, 12)], (r, r*.95, r*.9), 2.2, mir=True)
    s.f = np.maximum(s.f, (9.-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append(('Ashi', s, .16))
    q = Field((-120, -110, -6), (120, 100, 110), 1.6); q.f = np.minimum(q.f, 40); [q.cap((x, y, 100), (x, y, 34), 20, 20, 8), q.path([(x, y+9, 25), (x+4, y-34, 25), (x+11, y-72, 17)], (23.5, 24, 17), 9, mir=True), q.ell((x+16, y-80, 14), (23, 16, 9), 6)]
    s = waraji(q, x, y, 2.9, -6); s.ell((x+6, y-24, 6), (36, 79, 9.5), 2, R=rot('z', 9)); s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append(('Waraji', s, .13))
    s = Field((-78, -92, 900), (84, 96, 1034), 1.5); T = np.linspace(0, 6.283, 48); z_ = lambda t: 973+18*np.cos(t)      # 鉢巻。前はねじり、後ろは平たい布
    for h in (0, np.pi):      # 二本を撚る。脇へ行くほど細く、布に消える
        tt = np.linspace(-1.75, 1.75, 60); a = tt*8+h; g = np.clip((1.75-np.abs(tt))/.6, .35, 1); s.path([((62+4*q*np.cos(b))*np.sin(t), 1-(72+4*q*np.cos(b))*np.cos(t), z_(t)+4.6*q*np.sin(b)) for t, b, q in zip(tt, a, g)], 7.4*g, 1.2)
    P = [(62.5*np.sin(t), 2-71.5*np.cos(t), z_(t)) for t in np.linspace(1.05, 5.23, 28)]; obi_tape(s, P, [(0, .12, 1)]*28, 13, 3.4)
    s.ell((39, -58, 988), (9, 8, 9), 2, mir=False); s.path([(33, -62, 982), (44, -58, 992), (47, -50, 984)], 4, 1.5); obi_tape(s, [(42, -56, 992), (50, -52, 1004), (57, -48, 1017)], [(.8, .1, -.5)]*3, 8, 2.4); obi_tape(s, [(42, -56, 992), (54, -52, 998), (68, -48, 1001)], [(.3, .1, .9)]*3, 6.5, 2.4)
    s.ell((0, 75, 954), (12.5, 8, 12), 2, mir=False); s.path([(-10, 79, 944), (0, 83, 956), (11, 78, 962)], 5, 1.5)
    for g in (1, -1): obi_tape(s, [(g*5, 77, 950), (g*17, 76, 942), (g*29, 71, 929)], [(1, 0, g*.9)]*3, 7.5, 2.2)
    o.append(('Hachi', s, .13))
    E0 = Kawa([d['Body']]); zz = np.arange(460, 637, 6.); ym = A([min(E0.y(51+(638-z)*.264+q, z) for q in (-10, 0, 10))-4 for z in zz]); yr_ = min(((a, b) for a in np.arange(-125, -60, 1.) for b in np.arange(-125, -60, 1.) if (a+(b-a)*(zz-456)/182 <= ym).all()), key=lambda q: -(q[0]+q[1])); yr = lambda z: yr_[0]+(yr_[1]-yr_[0])*(z-456)/182      # 物差しは、体に当たらない一番奥の真っすぐな線
    s = Field((-116, -136, 484), (116, 108, 606), 1.7)      # 腰帯
    s.loft([(0, -3, 560, 108, 93), (0, -3, 594, 107, 92)], 3, p=2.5, fold=1., nf=9, seed=2)
    for z, a, f, w in ((563, 4, 0, 6.5), (577, -5, 1, 6.5), (590, 4, 2.4, 6)): s.path([(107*np.sin(q), -3-92*np.cos(q), z-9*np.cos(q)*(np.cos(q) > 0)+a*np.sin(q+f)) for q in np.linspace(0, 6.283, 44)], w, 2)
    for z, r in ((564, 6), (576, 6), (589, 5.5)): x_ = 51+(638-z)*.264; s.path([(x_-30, -3-92*np.sqrt(1-((x_-30)/107)**2)+2, z-4), (x_-13, yr(z)-7, z-3), (x_+13, yr(z)-6, z-1), (x_+27, -3-92*np.sqrt(1-((x_+27)/107)**2)+3, z)], r, 5)      # 物差しの上を帯が押さえる
    s.ell((0, -101, 562), (12, 9, 13), 3, mir=False); s.path([(-9, -105, 570), (2, -110, 562), (8, -105, 551)], 4.5, 1.5); K = Kawa([s, d['Body']]); f = lambda P, e: [(x, K.y(x, z)-e, z) for x, z in P]
    obi_tape(s, f([(-7, 556), (-21, 540), (-29, 526), (-36, 508)], 5), [(1, 0, -.4)]*4, 9.5, 2.8); obi_tape(s, f([(8, 556), (20, 540), (26, 524), (31, 506)], 5), [(1, 0, .3)]*4, 9.5, 2.8); o.append(('Obi', s, .13))
    B = Kawa([d['Body'], o[-1][1]]); E_ = Kawa([d['Body']]); s = Field((-60, -134, 672), (60, 40, 880), 1.4)      # 守り袋と紐
    for g in (1, -1):
        for e in (0, 3.6): s.path([(g*(38+e*.6), -2, 862)]+[(g*(x+e), E_.y(g*(x+e), z)-6.4, z) for x, z in ((34, 832), (26, 802), (16, 776), (6, 756))], 1.9, .6)
    ya = E_.y(0, 720)-12; plate(s, (0, ya, 736), (0, ya-3, 692), 19, 5, 2); s.ell((0, ya, 737), (15, 6, 9), 4, mir=False); s.ell((0, ya-3, 750), (5, 4.5, 5), 1.5, mir=False)
    for g in (1, -1): s.path([(g*3, ya-4, 750), (g*12, ya-6, 756), (g*18, ya-5, 751), (g*11, ya-5, 746), (g*3, ya-4, 750)], 2.1, .8)
    o.append(('Mamori', s, .10))
    s = Field((-172, -136, 356), (180, 60, 652), 1.5); plate(s, (51, yr(638), 638), (99, yr(456), 456), 10.5, 3)      # 物差し
    h0, h1 = A([117., -34, 545]), A([160., 10, 372]); s.cap(tuple(h0), tuple(h1), 7, 9.5, 1, mir=False); s.cap((100, -50, 548), (127, -30, 556), 10, 9, 1.5, mir=False); s.path([(124, -30, 558), (138, -26, 566), (150, -24, 558)], (8, 6, 2.4), 2)      # 金槌
    yw = B.y(-90, 488)-9; s.path([(-94+22*np.cos(t), yw-3, 487+22*np.sin(t)) for t in np.linspace(0, 6.283, 28)], 5.4, 1.5); s.path([(-94+22*np.cos(t), yw+6, 487+22*np.sin(t)) for t in np.linspace(0, 6.283, 28)], 5.4, 1.5); s.ell((-94, yw, 487), (6, 8, 6), 1, mir=False)      # 糸車
    for a in np.arange(5)*1.2566+.3: s.path([(-94, yw, 487), (-94+20*np.cos(a), yw, 487+20*np.sin(a))], 2.6, 1)
    s.path([(-92, yw, 512), (-90, yw, 526), (-88, yw+2, 545), (-84, B.y(-84, 575)-3, 582)], (4, 2.4, 2.2, 2.2), 1)
    yp = -58; s.ell((-134, yp, 496), (23, 21, 26), 5, mir=False); s.ell((-128, yp, 528), (13, 14, 20), 8, mir=False); s.ell((-122, yp-4, 548), (13, 11, 12), 5, mir=False); s.ell((-134, yp-22, 502), (13, 10, 11), 2, mir=False, sub=True); s.path([(-122, yp-3, 556), (-112, yp-8, 572), (-100, B.y(-100, 582)-2, 584)], 2.4, 1)      # 墨壺
    o.append(('Koshi', s, .16)); return o


# ---------- 色 ----------
def seg(p, P):
    P = A(P, float); return np.min([np.linalg.norm(p-a-np.clip((p-a)@(b-a)/((b-a)@(b-a)), 0, 1)[:, None]*(b-a), axis=1) for a, b in zip(P, P[1:])], 0)


def view8(n, v, nm, pos, nor, x, y, w):
    """どの絵を、どの部品のどこへ写すか"""
    X, Y, Z = pos.T; ax = np.abs(X); sd = v in ('left', 'right'); body, arm = nm == 'Body', np.char.startswith(nm, 'Arm'); w = np.where(np.isin(nm, ('Eri', 'Juban', 'Ashi', 'Waraji', 'Mamori', 'Hachi', 'Koshi')), 0, w)
    if n == 'genji':
        if sd: w = np.where(body & (Z > 205) & (Y > -84) | body & (Z > 830) | (nm == 'Obi') | arm & (ax < 112) & (Z > 700), 0, w)
        else: w = np.where((nm == 'Obi') & (v == 'back') & (X < -84), 0, w)
        w = np.where((nm == 'Hair'), w*.3, w); w = np.where(arm & (v == 'back') & (ax < 118) & (Z < 700), 0, w)
    if n == 'okami':
        w = np.where(np.isin(nm, ('Tasuki', 'Kagi', 'Kushi')), 0, w)
        if sd:      # 袖と手に隠れた着物の脇は、下の方の同じ布を借りる
            k = body & (Z > 395) & (Z < 610) & (Y > -30); y = np.where(k, y+215, y); w = np.where(k, np.maximum(np.clip(np.abs(nor[:, 0]), 0, 1)**3, 0)*((X > 0) == (v == 'left')), w); w = np.where(body & ~k & ((Z > 395) & (Y > -62) | (Z > 830)), 0, w); k = nm == 'Mae'; y = np.where(k & (Z > 408), y+(Z-408)-np.abs((Z-408) % 120-60)*-1-60, y) if 0 else np.where(k & (Z > 408), y+Z-(408-(60-np.abs((Z-408) % 120-60))), y); w = np.where((nm == 'Obi') & (Y < 72) & (Y > -50), 0, w); w = np.where(np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (Z > 770) & (ax > 26) & ~(arm & (ax > 112)), 0, w)
            w = np.where((nm == 'Hair') & (Z > 972) & (Y > 22) & (Y < 66), 0, w)
        else:
            q = np.c_[X, Z]
            if v == 'front': w = np.where(np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (seg(np.c_[ax, Z], [(105, 690), (104, 740), (94, 800), (76, 850)]) < 13), 0, w); x = np.where(np.isin(nm, ('Body', 'ArmL')) & (X > 78) & (X < 132) & (Z > 712) & (Z < 846), 2*(x-X)-x, x); w = np.where((nm != 'Obi') & (np.min([seg(q, [a, b]) for a, b, _ in TAGS], 0) < 21) | np.isin(nm, ('Mae', 'Body')) & (X > 60) & (X < 118) & (Z > 540) & (Z < 612), 0, w)
            else: w = np.where(np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (seg(np.c_[ax, Z], [(-6, 780), (40, 820), (70, 850)]) < 13) | np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (seg(np.c_[ax, Z], [(0, 786), (60, 736), (104, 696)]) < 14), 0, w); w = np.where((nm == 'Hair') & (Z > 978) & (Z < 1026) & (ax < 40) & (Y < 72), 0, w); w = np.where(arm & (ax < 128) & (Z < 700), 0, w); w = np.where((nm == 'Obi') & ((Z < 576) & (np.abs(X) > 76)), 0, w)
            w = np.where((nm == 'Hair') & (np.abs(nor[:, 1]) < .45), w*.02, w)
    if n == 'mio':
        cl = np.isin(nm, ('Body', 'ArmL', 'ArmR')); w = np.where(np.isin(nm, ('Kushi', 'Hasami', 'Fusa', 'Himo', 'Waraji')) | body & (Z < 90), 0, w)
        if sd: k = body & (Z > 395) & (Z < 640) & (Y > -82); y = np.where(k, y+2*(Z-395), y); w = np.where(k, np.clip(np.abs(nor[:, 0]), 0, 1)**3*((X > 0) == (v == 'left')), w); w = np.where(body & ~k & ((Z > 395) & (Y > -62) | (Z > 830) | (Z > 625)), 0, w); w = np.where((nm == 'Obi') & (Y > -50), 0, w); w = np.where(cl & (Z > 770) & (ax > 26) & ~(arm & (ax > 112)), 0, w)
        elif v == 'front': w = np.where((nm == 'Obi') & (X > 62) & (X < 92), 0, w)
        else: k = cl & (ax < 52) & (Z > 575); x = np.where(k, x-(np.where(X >= 0, 104.-ax, ax-104.)-X), x); w = np.where((nm == 'Obi') & ((ax < 30) | (X > 60)), 0, w); w = np.where(arm & (ax < 128) & (Z < 700), 0, w)
        w = np.where((nm == 'Hair') & (v in ('front', 'back')) & (np.abs(nor[:, 1]) < .45), w*.02, w)
    return x, y, w


def clean8(n, v, S, im):
    """絵に描かれた小物（別の部品にした物）を、写す前に布で埋める"""
    if n != 'mio' or v == 'side': return im
    g, q = int(S['ground']), im.clip(0, 255).astype(np.uint8); f = q.astype(int); m = np.zeros(q.shape[:2], bool)
    def box(x0, x1, z0, z1, k): m[g-z1:g-z0, x0:x1] |= k[g-z1:g-z0, x0:x1]
    dk = (f.mean(2) < 118) | (f[..., 2]-f[..., 0] > -4)
    if v == 'front': box(456, 536, 396, 568, dk); box(408, 478, 641, 682, (f[..., 2]-f[..., 0] > -18) | (f.mean(2) < 118))
    else: box(262, 342, 396, 574, dk)
    return cv2.inpaint(q, cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8)), 6, cv2.INPAINT_TELEA).astype(np.float32)


def paint8(n, nm, pos, nor, col, S, g, c, ROOT):
    """写した後の手直し。色は BGR"""
    X, Y, Z = pos.T; ax = np.abs(X); rn = np.random.default_rng(3); nz = rn.random(len(X)); im = S['front'].astype(np.float32); fr = np.stack([ndi.map_coordinates(im[..., i], [g-Z, X+c['CX']], order=3, mode='nearest') for i in range(3)], 1).clip(0, 255); hd = nm == 'Head'; body = nm == 'Body'
    if n in HEADW:      # 顔は、前の絵だけをそのまま写す（横の絵と混ぜると目がにじむ）。輪郭の線と髪は肌へ写さない
        k = KAO[n]; hw = np.interp(Z, [np.interp(z, *k['z']) for z in Z0], k['w']); ch, top = c['face'][0], k['z'][1][-1]
        def clean_(v, cx, keep):      # 肌でない画素（輪郭の線・髪・襟）を、まわりの肌で埋めた絵
            q = S[v].astype(np.uint8); H_, W_ = q.shape[:2]; zz = g-np.arange(H_)[:, None]; xx = np.arange(W_)[None]-cx; f = q.astype(int); bad = ((f.mean(2) < 122) | (f[..., 2]-f[..., 0] < 30) | ~S['m_'+v]); bad = cv2.dilate(bad.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0; bad &= ~keep(xx, zz); y0, y1 = int(g-top-6), int(g-ch+60); x0, x1 = max(int(cx-90), 0), int(cx+100); o = q.copy(); o[y0:y1, x0:x1] = cv2.inpaint(q[y0:y1, x0:x1], bad[y0:y1, x0:x1].astype(np.uint8), 4, cv2.INPAINT_TELEA); o = o.astype(np.float32); m_ = cv2.GaussianBlur((~keep(xx, zz)*np.ones((H_, W_))).astype(np.float32), (0, 0), 4)[..., None]; return o*(1-m_)+cv2.GaussianBlur(o, (0, 0), 6)*m_, bad
        ez = c['eye'][1]; hw_ = lambda z: np.interp(z, [np.interp(q, *k['z']) for q in Z0], k['w'])
        fc, _ = clean_('front', c['CX'], lambda x, z: (np.abs(x) < hw_(z)-8-(np.clip(z-ez-13, 0, 20)*1.1+6*np.clip((937-z)/8, 0, 1) if n == 'mio' else 0)) & (z > ch+5) & (z < ez+28)); sc, _ = clean_('side', c['SY'], lambda x, z: (x < (-52 if n == 'okami' else -44 if n == 'genji' else -90)) & (z > ch+6) & (z < ez+28) & (x > -80))
        sm = lambda I, x: np.stack([ndi.map_coordinates(I[..., i], [g-Z, x], order=1, mode='nearest') for i in range(3)], 1); st_ = lambda x: (lambda u: u*u*(3-2*u))(np.clip(x, 0, 1))
        wf = np.maximum.reduce([st_((26-ax)/8)*st_((-40-Y)/8), st_((-nor[:, 1]-.30)/.40), st_((-46-Y)/12)*st_((hw-2-ax)/8)])[:, None]; skin = np.median(fr[hd & (Y < -40) & (Z > c['mouth']+8) & (Z < ez-14) & (ax > 12) & (ax < 32)], 0); neck = st_((ch+4-Z)/8+(Y+50)/60*(Z < ch+20))[:, None]
        q = sm(fc, X+c['CX'])*wf+sm(sc, Y+c['SY'])*(1-wf); e_ = (st_((ax-28)/8)*st_((-Y-14)/14)*st_((ez-9-Z)/8)*st_((Z-ch-8)/10)*(.75 if n == 'mio' else 0.5 if n == 'genji' else .35))[:, None]; q = q*(1-e_)+e_*skin*np.clip(1.0-.10*np.clip((ax-36)/12, 0, 1), 0, 1)[:, None]; nk = skin*(np.clip(.96-.26*np.clip((Z-ch+34)/34, 0, 1)*np.clip((-Y+8)/40, 0, 1), .6, 1)*(.98+.04*nz))[:, None]; u_ = (st_((29-ax)/6)*st_((-nor[:, 1]-.3)/.3)*(Z < ch-(14 if n == 'genji' else 0)))[:, None]; nk = nk*(1-u_)+fr*u_; q = q*(1-neck)+nk*neck
        ear = hd & (ax > hw-3) & (np.hypot((Y-k['ear'][1])/15, (Z-k['ear'][2])/18) < 1.15); e = np.hypot((Y-k['ear'][1]+1)/7, (Z-k['ear'][2]-1)/11); q = np.where(ear[:, None], skin*(.66+.32*np.clip((e-.45)/.5, 0, 1)-.10*np.exp(-((e-1.25)/.12)**2))[:, None], q)
        d = hae(n, X, Y, Z); rag = np.sin(X*2.1+Z*.35)*np.sin(Y*1.7+Z*.5+1)+.6*np.sin(X*.9+Y*1.1); h_ = (np.clip((d-1+1.6*rag)/4.5, 0, 1)*(Y < 20)*(~ear)+(Y >= 20)*np.clip((Z-(ch+30))/6, 0, 1)*(~ear)).clip(0, 1)[:, None]*.94; h_ = h_*np.clip((saka(X, Y)-Z+.4*rag)/4, 0, 1)[:, None] if n == 'genji' else h_; q = q*(1-h_)+A([44, 47, 50])*(.8+.3*nz)[:, None]*h_; col[hd] = q[hd]
    if n == 'genji': col = paint_genji(nm, pos, nor, col, S, g, c, fr, nz)
    if n == 'okami':
        from npc5_shape import hair_paint; k = nm == 'Hair'; hc, rg = hair_paint(pos[k], (0, 66, 988.)); q = col[k].mean(1); q = np.where(col[k][:, 2]-col[k][:, 0] > 12, 60, np.clip(q, 40, 96)); col[k] = A([13, 14, 14.])+hc*1.16*(.80+.42*(q/64-.6)).clip(.7, 1.25)[:, None]; k = k & (np.hypot(X/35, (Z-990)/33) < 1) & (Y > 62); col[k] = A([56, 59, 62])*(.82+.34*np.sin(X[k]*.42+.4*np.sin(Z[k]*.1))**2+.30*np.exp(-((Z[k]-998)/8)**2)+.08*nz[k])[:, None]
        tan = lambda k, b, s_=.16: A(b, float)*(.92+s_*np.sin(Z[k]*.9+3*np.sin(X[k]*.05))*.5+.10*nz[k]+.10*np.clip(nor[k, 2], -1, 1))[:, None]
        k = nm == 'Kushi'; col[k] = tan(k, (66, 110, 154)); t = k & (Z < 1018) & (Z > 990) & (ax < 30) & (Y > 44); col[t] *= (.72+.28*(np.sin(X[t]*1.7) > -.2))[:, None]
        k = nm == 'Kagi'; col[k] = A([84, 126, 160])*(.92+.05*np.sin(X[k]*.7+Z[k]*.04)*np.sin(Z[k]*.05+1)+.08*nz[k])[:, None]; e = np.max([np.maximum(0, seg(np.c_[X, Z], [a, b])-w_+2.5)*(seg(np.c_[X, Z], [a, b]) < w_+1) for a, b, w_ in TAGS], 0); col[k] *= (1-.12*np.clip(e[k], 0, 2.5))[:, None]; r = k & (np.min([seg(np.c_[X, Z], [a, b]) for a, b, _ in TAGS], 0) > 14.5) & (Z > 552); col[r] = A([88, 116, 134])*(.8+.25*np.sin(Z[r]*1.3+X[r]))[:, None]
        k = nm == 'Tasuki'; col[k] = A([176, 194, 204])*(.86+.10*nz[k]+.02*np.sin(X[k]*.5+Z[k]*.7)+.08*np.clip(-nor[k, 1]*np.sign(-Y[k]), -1, 1))[:, None]
        k = nm == 'Obi'; l = col[k].mean(1); dk = A([50, 54, 56])*(.86+.25*np.clip(l/90, 0, 1.3)+.018*np.sin(Z[k]*1.1)+.05*nz[k])[:, None]; rim = np.clip((Z[k]-683)/3, 0, 1)*(np.hypot(X[k]/104, (Y[k]+6)/95) > .80)*(Y[k] < 70); cord = np.maximum(np.clip((5.5-np.abs(Z[k]-641))/1.5, 0, 1)*(Y[k] < 78), (np.hypot(X[k]/17, (Z[k]-641)/12) < 1)*(Y[k] < -100.5)); dk = dk*(1-rim[:, None])+rim[:, None]*A([118, 122, 148])*(.84+.2*nz[k])[:, None]; dk = dk*(1-cord[:, None])+cord[:, None]*A([124, 140, 150])*(.90+.05*np.sin(X[k]*.8+Z[k]*.6)-.34*np.exp(-((Z[k]-641)/1.1)**2)*(np.hypot(X[k]/17, (Z[k]-641)/12) > 1)-.30*np.exp(-((np.hypot(X[k]/11, (Z[k]-641)/7)-.45)/.16)**2)*(Y[k] < -100.5))[:, None]; fl = (np.abs(Z[k]-586) < 2.4) & (Y[k] > 80); dk[fl] *= .55; col[k] = dk
        cl = np.median(col[body & (Y > 40) & (Z > 640) & (Z < 800)], 0); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = body & (Z > 800) & (((sk > 34) | (lu > 126)) & ((ax > np.interp(Z, (800, 870), (18, 38))) | (Y > 0)) | (Y > 14) & (Z > 838)); col[k] = cl*(.95+.10*nz[k])[:, None]; k = body & (Y > 20) & (Z > 835) & ((sk > 24) | (lu > 92)); col[k] = cl*(.9+.10*nz[k])[:, None]
        k = np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (Z > 690) & (ax > 46) & ((lu > 104) | (sk < -14)) & (seg(np.c_[ax, Z], [(105, 690), (104, 740), (94, 800), (76, 850)]) < 26) & (Y < 40); k |= np.isin(nm, ('Body', 'ArmL', 'ArmR')) & (Z > 690) & (ax > 46) & (col[:, 1] > (col[:, 0]+col[:, 2])/2-7); col[k] = cl*(1.02+.10*nz[k])[:, None]
        k = np.isin(nm, ('Body', 'ArmL', 'ArmR')); f = (np.clip((Z-770)/18, 0, 1)*np.clip((ax-74)/8, 0, 1)*np.clip((nor[:, 2]-.22)/.25, 0, 1)*k)[:, None]; col = col*(1-f)+f*cl*(1.12+.06*(nz-.5))[:, None]      # 肩の上は、絵の端の線が伸びるので無地に
        k = np.char.startswith(nm, 'Arm') & (Z < 620) & (sk > 40); col[k] = cl*(.72+.08*nz[k])[:, None]
        k = (nm == 'Mae') & ((lu < 34) | (sk > 6)); g_ = np.median(col[(nm == 'Mae') & (Y < -80)], 0); col[k] = g_*(.92+.14*nz[k])[:, None]
    if n == 'mio':
        from npc5_shape import hair_paint; k = nm == 'Hair'; hc, rg = hair_paint(pos[k], (0, 60, 893.)); q = np.clip(col[k].mean(1), 28, 84); part = np.exp(-(X[k]/1.3)**2)*np.clip((Z[k]-1004)/6, 0, 1)*np.clip((14-Y[k])/12, 0, 1); hc = A([6, 6, 7.])+hc*A([.86, .88, .92])*(.80+.42*(q/52-.6)).clip(.7, 1.3)[:, None]; col[k] = hc*(1-.55*part[:, None])+A([92, 118, 148])*.55*part[:, None]
        k = nm == 'Fusa'; a = X[k]/np.interp(Z[k], (592, 640, 680, 725, 820, 886), (5, 23, 36, 40, 28, 12)); u = a+.02*np.sin(Z[k]*.03); st = .5+.5*np.sin(u*46+2*np.sin(u*9)); st2 = .5+.5*np.sin(u*19+1.3); col[k] = A([36, 38, 42])*(.62+.42*st+.30*st2+.35*np.exp(-((Z[k]-800+14*np.sin(u*7))/34)**2)*st2+.08*nz[k])[:, None]
        k = nm == 'Himo'; col[k] = A([178, 196, 206])*(.84+.10*nz[k]+.10*np.sin(Z[k]*1.0+X[k]*.3)*.5)[:, None]
        k = nm == 'Kushi'; col[k] = A([60, 102, 146])*(.94+.09*np.sin(Z[k]*.8+2*np.sin(X[k]*.08))+.08*nz[k])[:, None]; q = k & (Z < 662); col[q] *= (.70+.26*(np.sin(X[q]*2.0) > -.1))[:, None]
        k = nm == 'Hasami'; rope = (Z[k] > 548) | (np.hypot(X[k]-97, Z[k]-541) < 9) & (Y[k] < np.median(Y[k])); col[k] = np.where(rope[:, None], A([84, 112, 134])*(.80+.26*np.sin(Z[k]*1.4+X[k]))[:, None], A([66, 70, 74])*(.86+.30*nz[k]*.6+.35*np.clip((476-Z[k])/40, 0, 1)*(np.sin(X[k]*.9+Z[k]*.3) > .2)*.5)[:, None])
        k = nm == 'Waraji'; col[k] = A([80, 108, 132])*(.80+.24*np.sin((X[k]+Y[k]+Z[k])*1.3)+.10*nz[k])[:, None]
        k = body & (Z < 91) & (np.hypot(ax-50, Y-12) < 30) | body & (Z < 78); col[k] = (A([204, 212, 216])*(.80+.16*np.clip(nor[k, 2], -.4, 1)+.05*nz[k])[:, None]); q = k & (Z > 74); col[q] = A([138, 146, 152])*(.9+.1*nz[q])[:, None]; q = k & (Z < 13); col[q] = A([82, 114, 138])*(.80+.16*np.sin(X[q]*.55)*np.sin(Y[q]*.55)+.1*nz[q])[:, None]; q = k & (Z >= 13) & (np.abs(ax-50-9-np.clip(-Y-40, 0, 99)*.05) < 1.1) & (Y < -58); col[q] *= .62
        k = nm == 'Obi'; l = col[k].mean(1); nv = A([74, 57, 50]); z_ = Z[k]; col[k] = nv*(.62+.62*np.clip(l/70, .2, 1.3)+.06*np.sin(z_*1.2)+.05*nz[k])[:, None]
        cu = np.isin(nm, ('Body', 'ArmL', 'ArmR')); cl = np.median(col[body & (Y > 40) & (Z > 640) & (Z < 800)], 0); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = body & (Z > 660) & (sk > -14) & ((ax > np.interp(Z, (790, 870), (4, 38))) | (Y > 0)); k |= body & (Y > 14) & (Z > 838) | cu & (Z > 90) & (Z < 660) & (sk > -8) & (lu > 64); col[k] = cl*(.96+.08*nz[k])[:, None]
        ib = S['back'].astype(np.float32); bk = np.stack([ndi.map_coordinates(ib[..., i], [g-Z, c['BX']-X], order=1, mode='nearest') for i in range(3)], 1); q = np.char.startswith(nm, 'Arm')*np.clip((Z-668)/10, 0, 1)*np.clip((126-ax)/8, 0, 1)
        for J, sg in ((fr, -1), (bk, 1)): f = (q*np.clip((sg*nor[:, 1]-.12)/.25, 0, 1)*(ax > (0 if sg < 0 else 54)))[:, None]; col = col*(1-f)+J*f      # 袖の付け根
        f = (np.clip((Z-770)/18, 0, 1)*np.clip((ax-74)/8, 0, 1)*np.clip((nor[:, 2]-.22)/.25, 0, 1)*cu)[:, None]; col = col*(1-f)+f*cl*(1.06+.06*(nz-.5))[:, None]
    if n != 'genji':      # 襟は、絵の柄が取れる所だけ写し、ほかは布の色。白い下襟
        k = nm == 'Eri'; cl = np.median(col[body & (Y > 40) & (Z > 640) & (Z < 800)], 0)*(1.05 if n == 'mio' else 1.0); q = fr[k]; f = (np.clip((-nor[k, 1]-.45)/.2, 0, 1)*np.clip((60-np.abs(q-cl).sum(1))/25, 0, 1)*np.clip((815-Z[k])/20, 0, 1))[:, None]; col[k] = (cl*(1-f)+q*f)*(.97+.06*nz[k])[:, None]
        k = nm == 'Juban'; col[k] = A([190, 204, 212])*(.92+.08*nz[k])[:, None]
    return np.clip(col, 0, 255)


def paint_genji(nm, pos, nor, col, S, g, c, fr, nz):
    """源次：絵に描かれた道具の下と、手に隠れた脇は、後ろの絵の同じ布で埋める。部品はそれぞれの色"""
    from npc5_shape import hair_paint
    X, Y, Z = pos.T; ax = np.abs(X); ib = S['back'].astype(np.float32); body = nm == 'Body'; q = np.c_[X, Z]
    bk = lambda x, z: np.stack([ndi.map_coordinates(ib[..., i], [g-z, c['BX']-x], order=1, mode='nearest') for i in range(3)], 1); st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1))
    zb = np.where((Z > 540) & (Z < 614), np.where(Z > 577, 614+(Z-577)*.4, 540-(577-Z)*.4), Z); xb = np.clip(X, -84, 100)      # 帯の跡を避ける
    f = np.max([st((22-seg(q, [(52, 640), (100, 452)]))/7), st((46-np.hypot(X+94, Z-487))/8), st((40-seg(q, [(-134, 492), (-118, 560)]))/8), st((24-seg(q, [(116, 552), (165, 370)]))/7), st((30-seg(q, [(90, 550), (150, 560)]))/7), st((30-seg(q, [(0, 745), (0, 700)]))/7), st((20-seg(np.c_[ax, Z], [(0, 560), (34, 505)]))/6), st((30-np.abs(Z-574))/6), st((11-seg(np.c_[ax, Z], [(4, 750), (38, 850)]))/5)], 0)*(nor[:, 1] < .1)*(Z > 398)*(body | (nm == 'ArmL') & (Z < 560))
    f = np.maximum(f, body*(Z > 398)*st((.72-np.abs(nor[:, 1]))/.3)); xb = np.where(np.abs(nor[:, 1]) < .72, np.clip(xb*.55+Y*.6, -84, 100), xb); f = np.maximum(f, body*st((Z-838)/10)*(Y > 0)); f = f[:, None]; col = col*(1-f)+bk(xb, zb)*(.96+.08*nz)[:, None]*f
    k = body & (Z > 700) & (Y < 20); skin = np.median(fr[body & (ax < 14) & (Z > 790) & (Z < 830) & (nor[:, 1] < -.4)], 0); vx = np.interp(Z, (745, 762, 794, 822, 850), (0, 18, 31, 41, 48)); u = (k*st((vx+4-ax)/5)*(Z > 745))[:, None]; col = col*(1-u)+(fr*.6+skin*.4)*u      # 開いた胸
    k = body & (Z < 402) & (Z > 205) & (np.abs(nor[:, 1]) < .8); f = np.zeros(len(X)); f[k] = st((.8-np.abs(nor[k, 1]))/.3); f = f[:, None]; s_ = np.sign(X); col = col*(1-f)+fr_at(S, g, c, s_*np.clip(64+Y*.55, 26, 104), np.minimum(Z, 384))*f      # 股引の脇
    cl = np.median(col[body & (Y > 40) & (Z > 640) & (Z < 800)], 0)
    arm = np.char.startswith(nm, 'Arm'); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = arm & (Z < 620) & (sk > 62); col[k] = cl*(.85+.10*nz[k])[:, None]
    f = (st((Z-775)/18)*np.clip((ax-74)/8, 0, 1)*np.clip((nor[:, 2]-.4)/.25, 0, 1)*(arm | body))[:, None]; col = col*(1-f)+f*(np.array([82, 102, 116])*(.95+.1*nz)[:, None])      # 肩の継ぎ当て
    k = nm == 'Eri'; w_ = np.sin(X[k]*.9+Z[k]*.5)*np.sin(Z[k]*.7); col[k] = cl*(.88+.05*w_+.10*nz[k])[:, None]
    k = nm == 'Hair'; hc, rg = hair_paint(pos[k], (0, 60, 1000.)); col[k] = A([13, 14, 15.])+hc*(1.12+.1*nz[k])[:, None]; r = k & (Z > 1000) & (Z < 1018) & (np.abs(np.hypot(X/12, (Z-1009)/9)-1) < .22) & (Y > 54) & 0; col[r] = A([70, 84, 96])
    hd = nm == 'Head'; hg = st((np.interp(Y, (-74, -58, -44, -26, -10, 6), (884, 887, 895, 912, 932, 952))-Z+9*(nz-.5))/16)*st((8-Y)/6)*st((Z-858)/3)*st((X*X+(Y+20)**2-20**2)/500)*st((nor[:, 2]+.95)/.3)*(1-st((-nor[:, 1]-.45)/.3))*(1-st((866-Z)/8+(Y+50)/60*(Z < 882)))*(1-st((Y-np.interp(Z, (852, 870, 884, 896), (-58, -42, -30, -14)))/8)*st((906-Z)/18))*hd; a = (hg*(.60+.26*nz))[:, None]; col = col*(1-a)+A([34, 38, 44])*(.8+.4*nz)[:, None]*a      # 頬から顎の無精ひげ
    skf = np.median(fr[hd & (Y < -50) & (Z > 968) & (Z < 978) & (ax < 20)], 0); k = hd & (Z > 972) & (Z > saka(X, Y)-3) | hd & (Y < -30) & (Z > 976); f = (k*st((Z-974)/8)*.9)[:, None]; col = col*(1-f)+skf*A([.98, .93, .86])*(.98+.04*nz)[:, None]*f      # 月代
    k = nm == 'Hachi'; t = np.arctan2(X[k], -(Y[k]+2)); fr_ = np.cos(t) > .35; tw = np.ones(k.sum()); fl = .5+.5*np.sin((Z[k]-18*np.cos(t))*1.1+t*1.5); col[k] = A([168, 188, 200])*(.86+.08*nz[k]+np.where(fr_, .14*tw**.5, .10*fl))[:, None]
    k = nm == 'Obi'; col[k] = A([62, 65, 67])*(.88+.13*np.sin(Z[k]*.46+np.sin(X[k]*.04)*2.4)+.10*nz[k]+.18*np.clip(nor[k, 2], -.6, .8))[:, None]
    k = nm == 'Mamori'; bg = (Z[k] < 746) & (ax[k] < 24); h = (np.abs(ax[k]-14) < 1.2) | (np.abs(Z[k]-697) < 1.2); col[k] = np.where(bg[:, None], A([92, 138, 158])*(.90+.08*np.sin(X[k]*.7)*np.sin(Z[k]*.6)+.08*nz[k]-.12*h)[:, None], A([92, 120, 136])*(.82+.22*np.sin((X[k]+Z[k])*1.5))[:, None])
    k = nm == 'Koshi'; p = pos[k]; x, y, z = p.T; C = np.tile(A([48, 78, 118.]), (len(p), 1))*(.92+.10*np.sin(x*.7+z*.09)+.08*nz[k])[:, None]; m = seg(np.c_[x, z], [(51, 638), (99, 456)]) < 14; al = (np.c_[x-51, z-638] @ A([.255, -.967])); C[m] = A([84, 146, 184])*(.92+.10*nz[k][m])[:, None]*(1-.38*((al[m] % 11) < 1.3)*(np.c_[x[m]-51, z[m]-638] @ A([.967, .255]) > 5)-.34*(np.abs(np.abs(np.c_[x[m]-51, z[m]-638] @ A([.967, .255])+2)-3) < .8))[:, None]
    m = (x > 86) & (z > 536) & (seg(np.c_[x, z], [(100, 548), (127, 556), (150, 560)]) < 14); C[m] = A([78, 78, 74])*(.85+.25*nz[k][m]+.2*np.clip(nor[k, 2][m], 0, 1))[:, None]; m = (x > 104) & ~m; C[m] = A([62, 92, 122])*(.86+.12*np.sin(x[m]*.9)+.08*nz[k][m])[:, None]
    m = (x < -110) & (np.hypot(x+134, (z-502)*1.1) < 13.5) & (y < -66); C[m] = A([34, 36, 38]); m = (x < -76) & ((z > 554) | (np.abs(x+90) < 5) & (z > 516)); C[m] = A([88, 116, 134])*(.8+.24*np.sin(z[m]*1.4))[:, None]; col[k] = C
    f_ = np.median(fr[hd & (Y < -40) & (Z > 905) & (Z < 935) & (ax > 14) & (ax < 32)], 0)
    k = nm == 'Ashi'; p = pos[k]; e = np.min([np.hypot(ax[k]-52-a, (Y[k]-22-b)*.5) for a, b in ((6.5, -92), (17.2, -92), (25.6, -86), (33, -79))], 0); C = f_*(.92+.08*np.clip(nor[k, 2], -1, 1)+.05*nz[k])[:, None]*(1-.42*np.clip((1.4-e)/1.2, 0, 1)*(Y[k] < -56))[:, None]
    for a, b, r in ((1, -88, 5.6), (13.5, -90, 4), (22.5, -86, 3.8), (30.5, -80, 3.6), (37.5, -72, 3.4)): m = (np.hypot((ax[k]-51-a)/r, (Y[k]-22-b+3)/r/1.1) < 1) & (nor[k, 2] > .1); C[m] = f_*A([1.12, 1.08, 1.02])
    col[k] = C; k = nm == 'Waraji'; so = Z[k] < 12; col[k] = np.where(so[:, None], A([82, 114, 138])*(.80+.16*np.sin(ax[k]*.55)*np.sin(Y[k]*.55)+.10*nz[k])[:, None], A([80, 108, 132])*(.80+.24*np.sin((X[k]+Y[k]+Z[k])*1.3)+.10*nz[k])[:, None])
    return col


def fr_at(S, g, c, x, z): im = S['front'].astype(np.float32); return np.stack([ndi.map_coordinates(im[..., i], [g-z, x+c['CX']], order=1, mode='nearest') for i in range(3)], 1)
