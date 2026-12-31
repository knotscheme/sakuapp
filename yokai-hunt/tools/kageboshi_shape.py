"""影法師（陽子編一章の雑魚）の形。三本足の古い写真機に、焼けて裂けた冠布（かぶり布）が掛かり、紐で写真が下がる。目は硝子の玉。
単位は三面図の画素（x=本人の左, y=奥, z=上）。真ん中の絵は 42 度。部品の名は「材の二文字＋骨の名」：Wd 木, Br 真鍮, Dk 黒い鉄と革, Ph 写真, Ko 紐"""
import numpy as np
from yotsuashi_shape import plank, disc, nz
from tenko_shape import spin, box
A = np.array
CXY = dict(CX=374, SY=336, BX=266, H=1.72/894, tris=16000, rough=.72, tex=2048)
LR = (('L', 1), ('R', -1)); X, Y, Z = A([1., 0, 0]), A([0, 1., 0]), A([0, 0, 1.])
LEG = dict(L=((46, -27, 524), (142, -84, 289), (212, -124, 0)), R=((-46, -27, 524), (-142, -84, 289), (-212, -124, 0)), B=((0, 54, 524), (0, 204, 289), (0, 312, 0)))
LENS = A([0., -178, 694]); JT = A([-190., -112, 739]); PHOTO = dict(A=(-200, 178, 396, .32), B=(200, 186, 378, -.30), C=(-76, 96, 308, .14))      # 写真の真ん中と、傾き
NU, NV = 84, 21


def rag(u, n, lo, hi, seed, p=1.5):
    q = np.random.default_rng(seed); w = (u+1)/2*n; i = np.clip(np.floor(w).astype(int), 0, n-1); f = w-i; a, b = q.uniform(*hi, n+1), q.uniform(*lo, n); e = np.where(f < .5, a[i], a[np.minimum(i+1, n)]); return b[i]+(e-b[i])*np.abs(f*2-1)**p


def shell(G, keep, t=2.2):
    """格子の布に厚みを付ける。keep：残すます目"""
    n, m, _ = G.shape; dv, du = np.gradient(G, axis=0), np.gradient(G, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9; V = np.concatenate([(G+N*t).reshape(-1, 3), (G-N*t).reshape(-1, 3)]); k = n*m; F = []
    for i in range(n-1):
        for j in range(m-1):
            if not keep[i, j]: continue
            a, b, c, d = i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j; F += [(a, b, c), (a, c, d), (k+a, k+c, k+b), (k+a, k+d, k+c)]
            for (p, q), (i2, j2) in (((a, b), (i-1, j)), ((b, c), (i, j+1)), ((c, d), (i+1, j)), ((d, a), (i, j-1))):
                if not (0 <= i2 < n-1 and 0 <= j2 < m-1 and keep[i2, j2]): F += [(q, p, k+p), (q, k+p, k+q)]
    F = A(F, np.int32); u, F = np.unique(F, return_inverse=True); F = F.reshape(-1, 3).astype(np.int32); V = V[u]; return V, F


def cloth():
    """上の布：写真機の後ろ半分に掛かり、裾へ向けて広がる。u -1（本人の右の前の端）→ 0 後ろ → 1"""
    u = np.linspace(-1, 1, NU); a = u*np.pi*.5; s, c = np.sin(a), np.cos(a); p = .30; ex, ey = 127*np.sign(s)*np.abs(s)**p, 24+78*np.abs(c)**p      # 縁（角の丸い四角）
    hx, hy = 210*np.sign(s)*np.abs(s)**.82, 14+262*np.abs(c)**.80; hem = rag(u, 11, (440, 500), (372, 440), 3, 1.2)+rag(u, 47, (0, 12), (-30, 4), 4, 2.)-62*np.exp(-(u/.34)**2)-20*np.exp(-((np.abs(u)-.66)/.14)**2)+52*np.clip((np.abs(u)-.70)/.12, 0, 1); v = np.linspace(0, 1, NV); G = np.zeros((NV, NU, 3)); FOLD = np.zeros((NV, NU)); g = np.random.default_rng(2)
    ph = g.uniform(0, 6.28, 4); fold = lambda k: np.sin(u*17+ph[0]+.7*np.sin(k*3+ph[1]))+.55*np.sin(u*31+ph[2]+k*1.4)+.3*np.sin(u*53+ph[3])
    for i in range(NV):
        if i < 3: k = i/3; G[i] = np.c_[ex*(.62+.36*k), 14+(ey-14)*(.18+.80*k), 843+1.6*fold(0)*k-1.5*k]; continue      # 上に載る所
        k = (i-3)/(NV-4); z = 836+(hem-836)*k; w = .30*np.sin(k*np.pi/2)**3+.70*k**1.7; sw = k*3.4-1.5*(1-np.clip(np.abs(u)/.62, 0, 1)**2); f = fold(k)*(1.5+15*k**1.1)+10*np.sin(sw*4.2)*np.exp(-((k-.34)/.26)**2)*np.clip(1.25-np.abs(u)*1.5, 0, 1)+9*np.exp(-((k-.16)/.10)**2)*np.clip(np.abs(u)*2-1, 0, 1); FOLD[i] = f/(6+10*k); x = ex*1.02+(hx-ex)*w+s*f; y = ey+6+(hy-ey)*w+c*f+5*k*np.sin(u*9+k*4); G[i] = np.c_[x, y, z]
    keep = np.ones((NV-1, NU-1), bool)
    for i, j in ((17, 7), (17, 8), (18, 8), (18, 27), (16, 53), (17, 53), (17, 54), (18, 73), (17, 67), (18, 35), (16, 16), (17, 76), (18, 48), (18, 44), (15, 60)): keep[i, j] = False      # 焼けた穴
    global FOLDS; FOLDS = (G, FOLD); return G, keep


def ink():
    """下の布：墨のように黒く、裂けて垂れる"""
    n, m = 14, 76; u = np.linspace(-1, 1, m); a = u*np.pi*.62; s, c = np.sin(a), np.cos(a); g = np.random.default_rng(6); ph = g.uniform(0, 6.28, 3); G = np.zeros((n, m, 3)); L = rag(u, 15, (350, 440), (215, 350), 8, 1.3)+rag(u, 38, (0, 40), (-34, 6), 9, 1.6)-90*np.exp(-((u-.30)/.05)**2)-40*np.exp(-((u+.22)/.06)**2); L = np.clip(L, 170, 480)
    for i in range(n): k = i/(n-1); f = (np.sin(u*19+ph[0]+k*2)+.6*np.sin(u*37+ph[1]))*(3+9*k); G[i] = np.c_[s*(98+34*k**.8+f), 66+c*(38+62*k**.9+f)-26*(1-np.abs(c))*0, 560+(L-560)*k]
    keep = np.ones((n-1, m-1), bool)
    for i, j in ((7, 11), (8, 11), (8, 28), (9, 28), (9, 47), (10, 46), (10, 47), (7, 60), (8, 61), (10, 18), (6, 40), (10, 54), (9, 22), (11, 33), (11, 50), (9, 66), (8, 5)): keep[i, j] = False
    return G, keep


def photo(c, tilt, w=25., h=37.):
    n, m = 6, 4; q = np.linspace(-1, 1, n); r = np.linspace(-1, 1, m); G = np.zeros((n, m, 3)); cs, sn = np.cos(tilt), np.sin(tilt)
    for i, b in enumerate(q):
        for j, a in enumerate(r): x, z = a*w, -b*h; G[i, j] = A(c)+[x*cs-z*sn, -16*(1-b*b)+7*a*b, z*cs+x*sn]
    return shell(G, np.ones((n-1, m-1), bool), 1.)


def kageboshi(d, trim, h=2.6):
    from mob_shape import join, vol
    from ch7_shape import pipe
    O = {}; fixed = {}
    def add(k, *m): O.setdefault(k, []).extend(m)
    rod = lambda P, r, n=7, m=None: pipe(P, r, n, m or max(2, len(P)))
    knob = lambda k, c, s, r=13, l=9: add('Br'+k, disc(A(c, float), X, r, l, 14, 1.5), disc(A(c, float)-X*s*l, X, r*.45, 9, 8))
    # ---- 三本の足
    for k, (a, b, f) in LEG.items():
        a, b, f = (A(p, float) for p in (a, b, f)); ra = nz([f[0], f[1], 0]); tn = A([-ra[1], ra[0], 0]); d1, d2 = nz(b-a), nz(f-b); n1, n2 = np.cross(tn, d1), np.cross(tn, d2); th, sh = 'Thigh'+k, 'Shin'+k
        for s in (1, -1):
            p0, p1 = a+tn*s*26+d1*2, b+tn*s*14-d1*4; ax = nz(p1-p0); L = np.linalg.norm(p1-p0); add('Wd'+th, plank((p0+p1)/2, tn, ax, 6.6, L/2, 6.6, 2.4, 2)); c = p0+ax*27; add('Br'+th, plank(c, tn, ax, 9, 33, 8.6, 8, 4)); [add('Br'+th, disc(p0+ax*q+n1*9*o, n1, r, 1.8, 8, 1)) for q, r in ((4, 5.5), (48, 3)) for o in (1, -1)]
        add('Br'+th, plank(b, tn, d1, 24, 11, 14, 4)); add('Br'+th, disc(b+tn*27, tn, 9, 7, 10, 1.5), disc(b+n1*15, n1, 4, 3, 8)); add('Wd'+th, plank(b-d1*17, tn, d1, 13, 9, 6, 2, 2))
        c0, c1 = b+d2*7, b+(f-b)*.785; m = (c0+c1)/2; L = np.linalg.norm(c1-c0)/2; [add('Wd'+sh, plank(m+tn*s*9.4, tn, d2, 5.0, L*.99, 8.6, 2, 2)) for s in (1, -1)]; add('Wd'+sh, plank(c0+d2*14, tn, d2, 13, 14, 8, 2, 2), plank(c1-d2*13, tn, d2, 13, 16, 8, 2, 2))
        e = b+(f-b)*.81; add('Br'+sh, plank(e, tn, d2, 15, 10.5, 11.5, 3.5), rod([e+d2*8, e+d2*13, f-d2*8, f], (11, 9.6, 5.4, 2.6), 10, 6))
    # ---- 雲台
    add('DkHips', spin([(1, 552), (47, 552), (49, 549), (49, 540), (45, 538), (57, 537), (60, 533), (60, 521), (56, 517), (1, 517)], 22)); add('DkHips', spin([(16, 518), (17, 506), (13, 500), (1, 499)], 12))
    for k, (a, b, f) in LEG.items(): ra = nz([f[0], f[1], 0]); tn = A([-ra[1], ra[0], 0]); add('DkHips', plank(A([a[0], a[1], 526]), tn, ra, 16, 14, 9, 4))
    # ---- 台（引き出しの敷板）
    for s in (1, -1): add('WdBody', plank((s*99, -106, 565), X, Y, 11, 137, 9, 2.5, 2)); knob('Body', (s*124, -214, 565), s, 16, 7); add('BrBody', plank((s*70, -100, 575), X, Y, 4, 128, 2.4, 1.5, 2))
    add('WdBody', plank((0, -232, 565), Y, X, 11, 110, 9, 2.5, 2), plank((0, -106, 561), X, Y, 92, 126, 4, 2, 2), plank((0, -20, 565), Y, X, 14, 94, 9, 2, 2), plank((0, 58, 572), X, Y, 104, 38, 12, 3, 2)); add('DkBody', plank((0, -108, 568), X, Y, 58, 118, 3.4, 2, 2))
    # ---- 後ろの枠と箱
    for s in (1, -1): add('WdBody', plank((s*111, 11, 712.5), Y, Z, 23, 119, 6.5, 2, 2))
    for z in (825, 600): add('WdBody', plank((0, 11, z), Y, X, 23, 106, 6.5, 2, 2))
    add('DkBody', box((0, 62, 712), (108, 32, 113)), plank((0, 6, 712.5), X, Z, 106, 108, 4, 2, 2)); add('WdBody', plank((0, 98, 712), X, Z, 112, 117, 5, 4, 2))
    for s in (1, -1):
        knob('Body', (s*126, 12, 708), s, 13, 7); add('BrBody', plank((s*118.5, -2, 614), Y, Z, 30, 9, 2.2, 5, 3), plank((s*118.5, 10, 636), Y, Z, 11, 30, 2.4, 9, 4), plank((s*118.5, -6, 806), Y, Z, 4, 16, 2.2, 2, 2), disc((s*121, 10, 652), X, 4.5, 2, 8))
        add('BrBody', plank((s*116, -40, 640), X, nz([0, 62, 128]), 2.6, 72, 5, 2.2, 2))      # 斜めの突っ張り
    for x in (-52, 52): add('DkBody', plank((x*1.12, 6, 834), X, Y, 13, 9, 3.6, 3, 3))
    add('DkBody', rod([(-56, 6, 836), (-44, 6, 848), (-22, 6, 861), (0, 6, 865), (22, 6, 861), (44, 6, 848), (56, 6, 836)], (5, 5.4, 5.8, 6, 5.8, 5.4, 5), 8, 14))
    # ---- 蛇腹
    V = []; nr = 19
    for i in range(nr):
        t = i/(nr-1); hw, hh, cz = 101+(61-101)*t, 103+(68-103)*t, 712+(694-712)*t; o = 0 if i % 2 else -9; hw += o; hh += o; ch = 16; y = -4+(-160+4)*t; V += [(x_, y, cz+z_) for x_, z_ in ((hw-ch, hh), (-hw+ch, hh), (-hw, hh-ch), (-hw, -hh+ch), (-hw+ch, -hh), (hw-ch, -hh), (hw, -hh+ch), (hw, hh-ch))]
    F = [q for i in range(nr-1) for j in range(8) for a, b, c, e in ((i*8+j, i*8+(j+1) % 8, i*8+8+(j+1) % 8, i*8+8+j),) for q in ((a, b, c), (a, c, e))]+[(0, j, j+1) for j in range(1, 7)]+[((nr-1)*8, (nr-1)*8+j+1, (nr-1)*8+j) for j in range(1, 7)]; V, F = A(V, float), A(F, np.int32); fixed['DkJabara'] = (V, F if vol(V, F) > 0 else F[:, ::-1])
    # ---- 前の板とレンズ
    add('WdFront', plank((0, -166, 694), X, Z, 70, 80, 6, 2.5, 2), plank((0, -172, 694), X, Z, 60, 69, 3.6, 2, 2)); L0 = LENS
    for s in (1, -1):
        add('WdFront', plank((s*74.5, -166, 699), X, Z, 6.5, 86, 9.5, 2, 2)); knob('Front', (s*92, -166, 694), s, 11, 6); knob('Front', (s*92, -166, 626), s, 10, 6); add('BrFront', plank((s*84, -166, 638), Y, Z, 8.5, 72, 1.8, 3, 3), plank((s*70, -162, 577), X, Y, 17, 15, 2.6, 3, 3))
    for z, w in ((757, 58), (632, 56)): add('BrFront', plank((0, -176, z), X, Z, w, 7.2, 2.2, 5, 4)); [add('BrFront', disc((x, -178.6, z), Y, 3.4, 1.2, 8, .8)) for x in (-w+13, w-13)]
    ring = lambda prof, seg=26: (lambda V, F: (np.c_[V[:, 0], -V[:, 2]+L0[1], V[:, 1]*1.+L0[2]], F))(*spin(prof, seg))      # 高さ＝前へ
    def lens(k, prof, seg=26): V, F = ring(prof, seg); add(k, (V, F if vol(V, F) > 0 else F[:, ::-1]))
    lens('BrFront', [(1, 7), (45, 7), (48.5, 4.5), (48.5, -2), (1, -2)]); lens('DkLens', [(33, 25), (38, 26), (40.5, 23), (40.5, 6), (38, 2), (33, 2)][::1]+[(33, 25)]); lens('GmLens', [(.1, 25), (10, 24.4), (20, 22.4), (28, 19), (33.6, 15), (33.6, 3), (.1, 3)], 28)
    add('BrFront', rod([L0+[-33, -9, -34], L0+[-40, -12, -42]], (3, 3), 7), disc(L0+A([-43, -12, -45]), nz([1, 0, 1]), 5.4, 5, 8), plank(L0+A([0, -10, 49]), X, Z, 3, 7, 2, 2, 2))
    # ---- 閃光の皿と腕
    add('BrBody', plank((-119, 0, 706), Y, Z, 11, 36, 3, 4)); A0 = A([-126., -6, 688]); add('BrArm1', disc(A0, X, 9, 6, 10, 1.5), rod([A0, A0+(JT-A0)*.5, JT], (6.4, 6, 6), 8, 4)); add('BrArm1', disc(JT, Y, 12.5, 8, 14, 1.5), disc(JT, Y, 6, 11, 10, 1.)); at = lambda z: A([JT[0], JT[1], z])
    add('BrArm2', rod([at(745), at(822)], (6, 6), 9, 2), rod([at(808), at(812), at(818), at(822)], (6.5, 8.6, 8.6, 11), 10, 4), spin([(.1, 853), (13.4, 853), (13.4, 846), (11.5, 844), (11.5, 830), (9.4, 822), (.1, 821)], 14, (JT[0], JT[1], 0)), rod([at(842)+X*10, at(842)+X*20], (3, 3), 7), disc(at(842)+X*23, X, 7, 3.6, 10, 1))
    add('BrArm2', spin([(.1, 861), (22, 864), (40, 871), (53, 881), (56.5, 884), (56.8, 881), (52, 871), (40, 861), (24, 853.5), (12, 851), (.1, 850)], 26, (JT[0], JT[1], 0))); add('BrArm2', spin([(.1, 894), (2.6, 884), (8, 870), (9, 862), (.1, 861)], 10, (JT[0], JT[1], 0)))
    q = lambda *p: A(p, float); add('KoArm2', rod([q(-203, -108, 838), q(-211, -106, 810), q(-211, -106, 778), q(-203, -108, 752), q(-197, -104, 742)], 2.6, 6, 14)); add('KoArm1', rod([q(-197, -104, 742), q(-190, -98, 700), q(-176, -76, 672), q(-150, -40, 668), q(-122, -6, 680)], 2.6, 6, 16))
    # ---- 布・紐・写真
    G, k = cloth(); fixed['Nuno'] = shell(G, k, 2.2); I, k2 = ink(); fixed['Sumi'] = shell(I, k2, 1.8)
    on = lambda x: G[NV-3, np.abs(G[NV-3, :, 0]-x).argmin()]
    for n_, (x, y, z, t) in PHOTO.items():
        top = A([x, y, z])+A([-np.sin(t)*34, -8, np.cos(t)*34]); s = on(x) if n_ != 'C' else A([x-6., 104, 452]); add('Ko'+'Photo'+n_, rod([s+[0, -3, 6], s*.5+top*.5+[5, 4, 0], top+[0, 0, 6], top-[0, 0, 3]], 2.1, 5, 9), disc(top, Z, 4.6, 4, 7)); add('PhPhoto'+n_, photo((x, y, z), t))
    J = lambda i, j: I[i, j]
    fixed['Himo'] = join([rod([a, (a+b)/2+[0, 8, -s_], b], 1.9, 5, 14) for a, b, s_ in ((J(8, 7), J(7, 23), 74), (J(8, 16), J(8, 30), 56), (J(7, 49), J(8, 68), 82), (J(8, 57), J(7, 72), 50), (G[NV-3, 9], G[NV-3, 17], 50), (G[NV-3, 56], G[NV-3, 64], 62))])
    j = int(np.argmin(I[-1, :, 2])); dr = []      # 墨の雫
    for j_, l in ((j, 44), (j-7, 26), (j+11, 30), (19, 24)): p = I[-1, j_]; dr.append(rod([p+[0, 0, 16], p, p-[0, 0, l*.7], p-[0, 0, l*.9], p-[0, 0, l+4]], (3.4, 2.6, 1.6, 4.2, 1.), 7, 12))
    fixed['Shizuku'] = join(dr); return [(k, join(v), None) for k, v in O.items()]+[(k, v, None) for k, v in fixed.items()]
