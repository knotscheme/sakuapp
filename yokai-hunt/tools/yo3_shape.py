"""およう編三章の二体：音符の虫（onpumushi）・夜鳴き（yopiano）の形。四つ脚の板と、二章の穴あき板・角材の作りを借りる。
部品の名は「材の二文字＋骨の名」：Ku 黒い殻, Ue 虫の腹, As 脚, Ki 牙, Hz 茎, Ha 旗の膜, Ya 闇 ／ Ur 黒い漆の板, Wo 中の木, Ga 金の鉄骨, In 弦, Sh 白い鍵, Kk 黒い鍵, Le 彫った脚, Br 真鍮の爪, Fe 槌の羊毛, Ao 奥の青い光。
夜鳴きの中は木と鉄と弦だけ（肉に見せない）。単位は三面図の画素の1.5倍（x=本人の左, y=奥, z=上）"""
import numpy as np
from yotsuashi_shape import plank, disc, nz, LR
from yo2_shape import slab, stud, rot, turn, sq
A = np.array; X, Y, Z = A([1., 0, 0]), A([0, 1., 0]), A([0, 0, 1.])
CXY = dict(onpumushi=dict(CX=351, SY=300, BX=300, H=1.5/725, tris=12000, rough=.45, tex=1024), yopiano=dict(CX=333, SY=300, BX=300, H=3.5/690, tris=24000, rough=.55, tex=1024))


def loft(R, caps=True):
    """同じ数の点の輪を順につなぐ。両端は真ん中へ閉じる"""
    from mob_shape import vol
    R = [A(r, float) for r in R]; n = len(R[0]); V = np.concatenate(R+[r.mean(0)[None] for r in (R[0], R[-1])]); F = [q for j in range(len(R)-1) for i in range(n) for p, r in ((j*n+i, j*n+(i+1) % n),) for q in ((p, r, r+n), (p, r+n, p+n))]; b = len(R)*n
    F += [(b, (i+1) % n, i) for i in range(n)]+[(b+1, b-n+i, b-n+(i+1) % n) for i in range(n)]; F = A(F, np.int32); return V, (F if vol(V-V.mean(0), F) > 0 else F[:, ::-1])


def bx(c, u, v, hw, hh, t, ch=1.6):
    """角を落とした箱（28面）。たくさん並ぶ鍵に使う"""
    from mob_shape import vol
    u = nz(u); v = A(v, float); v = nz(v-u*(v @ u)); w = np.cross(u, v); q = ((1, 1), (-1, 1), (-1, -1), (1, -1)); V = A([A(c, float)+u*a*(hw-e)+v*b*(hh-e)+w*z for z, e in ((-t, ch), (-t+ch, 0), (t-ch, 0), (t, ch)) for a, b in q]); F = [s for j in range(3) for i in range(4) for p, r in ((j*4+i, j*4+(i+1) % 4),) for s in ((p, r, r+4), (p, r+4, p+4))]+[(0, 2, 1), (0, 3, 2), (12, 13, 14), (12, 14, 15)]; F = A(F, np.int32); return V, (F if vol(V-A(c, float), F) > 0 else F[:, ::-1])


def ball(c, r, n=16, m=10, f=None):
    a = np.arange(n)*2*np.pi/n; P = [np.stack([np.cos(a)*np.cos(t)*r[0], np.sin(a)*np.cos(t)*r[1], np.full(n, np.sin(t)*r[2])], -1) for t in np.linspace(-1.5, 1.5, m)]; return loft([A(c)+(f(p) if f else p) for p in P])


# ---------- 音符の虫 ----------
OL = ((( 80, -92, 142), (152, -132, 182), (184, -166, 64), (228, -206, 5)), ((90, -18, 142), (176, -12, 210), (222, 4, 72), (290, 14, 5)), ((84, 58, 144), (162, 124, 236), (214, 186, 80), (262, 250, 5)))
KUKI = ((0, 178, 262), (0, 192, 300), (0, 206, 360), (0, 226, 470), (0, 246, 590), (0, 268, 716))
HD = nz((.66, .75, 0)); HN = nz(np.cross(HD, Z))
def kuki(z): K = A(KUKI, float); return A([0, np.interp(z, K[:, 2], K[:, 1]), z])


def onpumushi(d, trim, h=2.6):
    from mob_shape import join; from ch7_shape import pipe
    O = {}; g = np.random.default_rng(31); add = lambda k, *m: O.setdefault(k, []).extend(m)
    # 背の殻：左右二枚。合わせ目はくぼみ、ふちは外へ反る
    def sec(s, g_, zr, h_, w_, n=13, seam=True):      # 一つの輪切り：合わせ目→背→ふち→裏
        a = np.linspace(0, 1, n)**.9*np.pi/2*1.10; x = .5+np.sin(a)*w_*s; z = zr+np.cos(a)*h_*s; z = z-6*s*np.exp(-(x/4.5)**2); P = [(x_, z_) for x_, z_ in zip(x, z)]; e = P[-1]; P += [(e[0]+8*s, e[1]-3), (e[0]+9*s, e[1]-10*s), (e[0]-4*s, e[1]-12*s), (e[0]*.5, zr+h_*s*.35), (.5, zr+h_*s*.52)]; return [(g_*p, q) for p, q in P]
    for s, g_ in LR:
        R = []
        for t in np.linspace(-1, 1, 21):
            t = np.sin(t*np.pi/2*.985); k = max(1-abs(t)**2.5, .0)**(1/2.3)+.03; y = 46+t*(158 if t > 0 else 126); R.append([(x, y-(z-215)*.10*(t < 0), z+14*t-4*t*t) for x, z in sec(k, g_, 204-14*max(t, 0), 126, 118)])
        add('KuHips', loft(R))
    # 前の殻：一枚。前のふちは、牙の付け根でくぼむ
    R = []; m_ = 23
    for t in np.linspace(-1, 1, 17):
        t = np.sin(t*np.pi/2*.985); k = max(1-abs(t)**2.4, 0)**(1/2.4)+.03; y = -112+t*92; a = np.linspace(-1, 1, m_)*np.pi/2*1.12; x = np.sin(a)*108*k; z = 176+np.cos(a)*106*k; f_ = np.clip(-t, 0, 1)**3; ys = y-f_*0
        up = np.stack([x, np.broadcast_to(ys, x.shape)+(z-176)*.16, z], -1); e0, e1 = up[0], up[-1]; lip = lambda e, q: [e+A([q*7*k, 0, -3]), e+A([q*6*k, 0, -12*k]), e+A([-q*8*k, 0, -12*k])]; R.append(np.r_[up, lip(e1, 1), [[40*k, y, 150+30*k], [-40*k, y, 150+30*k]], lip(e0, -1)[::-1]])
    add('KuMune', loft(R))
    # 腹：節のある、つや消しの黒
    a = np.arange(20)*2*np.pi/20; R = []
    for i, t in enumerate(np.linspace(-1, 1, 23)): t = np.sin(t*np.pi/2*.98); k = (1-abs(t)**2.6)**(1/2.4)+.03; k *= 1-.045*(i % 3 == 0); R.append(np.stack([np.cos(a)*102*k, np.full(20, 42+t*150), 168+np.sin(a)*(58 if 1 else 0)*k], -1))
    add('UeHips', loft(R)); add('UeMune', ball((0, -100, 152), (84, 74, 44), 16, 8)); add('UeMune', ball((0, -176, 142), (56, 34, 36), 14, 8)); add('YaMune', ball((0, -196, 126), (30, 20, 15), 12, 6))
    for s, g_ in LR:      # 口のひげ
        add('AsMune', pipe([(g_*16, -196, 118), (g_*20, -210, 100), (g_*15, -216, 82), (g_*19, -222, 72)], (5, 4.2, 3.4, 1), 6, 9), pipe([(g_*40, -186, 120), (g_*46, -198, 92), (g_*40, -208, 72)], (4.6, 3.6, .9), 6, 8))
        # 牙：三日月。内側に小さな歯
        P = [(g_*46, -172, 176), (g_*60, -214, 158), (g_*66, -252, 132), (g_*52, -284, 104), (g_*20, -304, 88)]; add('Ki'+'Kiba'+s, pipe(P, (21, 23, 19.5, 12, 1.2), 12, 20, up=(0, .5, .86))); add('KiKiba'+s, pipe([(g_*50, -256, 124), (g_*33, -268, 114), (g_*25, -277, 110)], (11, 7, .8), 7, 6), pipe([(g_*50, -230, 140), (g_*38, -240, 130), (g_*32, -247, 127)], (10, 6, .8), 7, 6)); add('KuKiba'+s, ball((g_*46, -170, 177), (28, 18, 24), 12, 7))
    # 脚：三対
    for i, L in enumerate(OL):
        for s, g_ in LR:
            hp, kn, an, ft = (A([p[0]*g_, p[1], p[2]], float) for p in L); q = f'{i+1}{s}'; out = nz((kn-hp)*[1, 1, 0]); ax = nz(np.cross(kn-hp, an-kn))
            add('AsThigh'+q, ball(hp, (19, 19, 18), 10, 7), pipe([hp, hp+(kn-hp)*.2+Z*3, hp+(kn-hp)*.6+Z*5, kn], (10, 14, 12.5, 9.5), 9, 10)); add('AsShin'+q, disc(kn, ax, 12.5, 9.5, 10)); v = nz(an-kn)
            add('AsShin'+q, pipe([kn, kn+(an-kn)*.5+out*3, an-v*12, an-v*3, an], (9.5, 8.4, 9, 11.5, 8), 8, 12))
            for e in range(7): t = .24+.10*e; p = kn+(an-kn)*t; r_ = nz(out*(1 if e % 2 else -.5)+np.cross(v, out)*g.uniform(-.8, .8)-Z*.35); add('AsShin'+q, pipe([p, p+r_*16+v*9], (2.6, .5), 4, 3))
            J = [an+(ft-an)*t+Z*b for t, b in ((0, 0), (.30, 1), (.58, 1), (.84, 3))]
            for a_, b_ in zip(J[:-1], J[1:]): add('AsPaw'+q, pipe([a_, a_+(b_-a_)*.8, b_], (5.4, 7.2, 5.2), 7, 5))
            f_ = nz((ft-an)*[1, 1, 0]); sd = np.cross(Z, f_)
            for e in (-1, 1): add('AsPaw'+q, pipe([J[3]-f_*2, J[3]+f_*13+sd*e*9+Z*3, ft+f_*16+sd*e*13-Z*3.5], (5.4, 4.2, .6), 6, 7))
    # 茎と、やぶれた旗が二枚
    add('HzKuki', pipe([(0, 158, 246), (0, 176, 262), *KUKI[1:]], (36, 31, 20, 14.5, 12, 12.5, 15), 12, 30), ball((0, 270, 720), (17.5, 17.5, 15), 12, 8))
    for e in range(5): a_ = e*1.256+.3; add('HzKuki', pipe([(28*np.cos(a_), 160+20*np.sin(a_), 262-10*np.sin(a_)), (18*np.cos(a_), 184+12*np.sin(a_), 292), (11*np.cos(a_), 203+9*np.sin(a_), 352)], (6, 5, 1.2), 6, 8))
    def hata(z0, k, o, hs, name):      # 縁を細かく割って、ゆるく反らせる
        P = A(o, float)*k; Q = [P[i]+(P[(i+1) % len(P)]-P[i])*q/n for i in range(len(P)) for n in (max(1, int(np.linalg.norm(P[(i+1) % len(P)]-P[i])//16)),) for q in range(n)]; c = kuki(z0); V, F = slab(c, HD, Z, [tuple(q) for q in Q], [[(x*k, y*k) for x, y in h_] for h_ in hs], 2.6, 1.1); u = (V-c) @ HD; z = V[:, 2]-z0
        V = V+HN*(15*np.sin(np.clip(u/170, 0, 1.3)*2.6)+5*np.sin(z*.055+u*.03))[:, None]; V[:, 1] += np.interp(V[:, 2], [470, 590, 716], [226, 246, 268])*0+(z*.166)*np.clip(1-u/60, 0, 1); add('Ha'+name, (V, F))
        bend = lambda u, z: HN*(15*np.sin(np.clip(u/170, 0, 1.3)*2.6)+5*np.sin(z*.055+u*.03))+Y*(z*.166*np.clip(1-u/60, 0, 1)); E_ = [i for i, q in enumerate(o) if i < 7]
        for L, w in (([o[i] for i in E_], 5.), ([(-4, -30), (40, -62), (88, -96), (122, -128)], 3.), ([(-4, -52), (28, -74), (58, -104)], 2.6)): add('Hz'+name, pipe([c+HD*x*k+Z*(y+(1 if w > 4 else 0))*k+bend(x*k, y*k) for x, y in L], (w, w*.9, w*.75, w*.5, .8), 5, 12))
    hole = lambda x, y, r: [(x+r*np.cos(a), y+r*1.5*np.sin(a)) for a in np.arange(7)*2*np.pi/7]
    hata(700, 1., [(-6, 6), (22, -14), (62, -42), (112, -66), (146, -98), (166, -140), (178, -196), (160, -172), (154, -186), (146, -150), (134, -164), (124, -140), (112, -148), (104, -112), (92, -130), (80, -108), (66, -122), (54, -98), (38, -108), (22, -92), (-6, -84)], [hole(96, -88, 6), hole(128, -118, 5)], 'Hata1')
    hata(562, 1.02, [(-6, 6), (26, -18), (72, -52), (118, -70), (140, -98), (158, -146), (174, -208), (154, -182), (146, -196), (136, -162), (122, -172), (114, -138), (98, -152), (88, -120), (70, -134), (58, -106), (40, -116), (24, -84), (-6, -78)], [hole(84, -92, 7), hole(112, -112, 6), hole(50, -74, 5)], 'Hata2')
    return [(k, join(v), None) for k, v in O.items()]


# ---------- 夜鳴き：獣になったピアノ ----------
YJ = dict(sh=(186, -96, 268), el=(206, -76, 176), wr=(188, -108, 92), hip=(136, 196, 296), kn=(164, 158, 178), ho=(154, 242, 128), an=(150, 222, 56), head=(0, -140, 372), jaw=(0, -140, 250), futa=(-226, 60, 424), bou=(204, -26, 420), t1=(-20, 296, 392), t2=(-16, 372, 372), t3=(-10, 420, 268), t4=(-6, 446, 140))
DAI = [(-218, -150), (218, -150), (220, -40), (214, 30), (196, 84), (176, 128), (170, 180), (160, 226), (128, 268), (70, 296), (0, 306), (-80, 304), (-150, 290), (-196, 262), (-216, 214), (-220, 60)]      # 胴の輪郭
FU = np.radians(33); FUX = A([np.cos(FU), 0, np.sin(FU)]); FUZ = A([-np.sin(FU), 0, np.cos(FU)])      # 蓋：横の向きと、表の向き
def smooth(P, n=3):
    P = A(P, float); m = len(P); o = []
    for i in range(m):
        a, b, c, d = P[i-1], P[i], P[(i+1) % m], P[(i+2) % m]
        for t in np.arange(n)/n: o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return o
def inset(P, e): P = A(P, float); a = P-np.roll(P, 1, 0); b = np.roll(P, -1, 0)-P; n = lambda q: np.c_[-q[:, 1], q[:, 0]]/np.linalg.norm(q, axis=1)[:, None]; m = n(a)+n(b); return P+m/np.maximum((m*n(b)).sum(1), .6)[:, None]*e
UE = lambda s: A([204*np.sin(s*np.pi/2), -158-178*np.cos(s*np.pi/2)**.9, 303+78*np.cos(s*np.pi/2)**2])      # 上の唇の下のふち
SI = lambda s: A([202*np.sin(s*np.pi/2), -156-166*np.cos(s*np.pi/2)**.9, 276-78*np.cos(s*np.pi/2)**2])      # 下の唇の上のふち


def yopiano(d, trim, h=2.6):
    from mob_shape import join; from ch7_shape import pipe
    O = {}; g = np.random.default_rng(44); add = lambda k, *m: O.setdefault(k, []).extend(m)
    D = smooth(DAI[2:-1], 3); D = [(-218, -150), (218, -150)]+[tuple(p) for p in D if p[1] > -36]+[(-220, 60)]; D = [p for i, p in enumerate(D) if np.hypot(*(A(p)-D[i-1])) > 5]; I_ = [tuple(p) for p in inset(D, 17)]
    add('UrHips', slab((0, 0, 350), X, Y, D, [I_], 74, 3)); add('UrHips', slab((0, 0, 422), X, Y, [tuple(p) for p in inset(D, -5)], [[tuple(p) for p in inset(D, 15)]], 6, 2.5), slab((0, 0, 274), X, Y, [tuple(p) for p in inset(D, 14)], [], 12, 3))      # 胴・上のふち・底
    for y in (-60, 40, 140, 220): add('WoHips', plank((0, y, 258), X, Y, 165 if y < 200 else 120, 13, 9, 3, 2))
    add('WoHips', slab((0, 0, 366), X, Y, [tuple(p) for p in inset(D, 18)], [], 5, 2))      # 響板
    G_ = inset(D, 24); q = lambda x0, x1, y0, y1: [(x0, y0), (x1, y0), (x1*.92, y1), (x0*.96, y1)]
    add('GaHips', slab((0, 0, 396), X, Y, [tuple(p) for p in G_], [q(-178, -96, -96, 236), q(-78, 6, -96, 262), q(24, 104, -96, 246), [(122, -96), (184, -96), (184, 20), (150, 110), (132, 130)]], 5, 2))
    for a, b in (((-186, -116, 408), (150, 226, 406)), ((-90, -116, 410), (-64, 276, 408)), ((112, -116, 410), (30, 280, 408))): add('GaHips', sq([A(a, float), (A(a, float)+b)/2+Z*3, A(b, float)], (4.5, 5.5, 4.5)))
    for i in range(24): x = -176+i*15.3; y1 = np.interp(x, (-180, -60, 60, 120, 176), (232, 262, 258, 200, 60)); add('InHips', pipe([(x, -112, 388), (x*.97, y1, 388)], 1.7, 3, 2))
    for i in range(16): add('GaHips', disc((-172+i*22.5, -126+6*(i % 2), 404), Z, 3.4, 5, 5))
    add('UrHips', plank((0, -140, 420), X, Y, 206, 24, 6, 3, 2))      # 譜面台の下の板
    # 腕木（鍵盤の両脇）
    pr = [(-146, 425), (-190, 424), (-206, 410), (-204, 386), (-190, 362), (-196, 342), (-222, 328), (-234, 306), (-236, 250), (-226, 240), (-146, 240)]
    for s, g_ in LR: add('UrHips', slab((g_*219, 0, 0), Y, Z, [tuple(p) for p in pr], [], 15, 4)); add('GaHips', disc((g_*236, -196, 268), X*g_, 10, 3, 10, 2))
    # 中の闇と、奥の青い光・張った弦
    add('YaHips', plank((0, -128, 320), X, Z, 198, 74, 5, 3, 2)); add('AoHips', ball((0, -152, 306), (46, 22, 40), 16, 9))
    for i in range(18): x = -120+i*14+g.uniform(-5, 5); b = g.uniform(-34, 34); add('InHips', pipe([(x, -140, 380), (x*.72+b*.5, -176-g.uniform(0, 22), 312), (x+b, -140, 238)], 1.7, 4, 7))
    for i in range(8): x = -96+i*27; add('WoHips', sq([A([x, -136., 352]), A([x+4, -168., 340])], (4, 3.4))); add('FeHips', ball((x+4, -172, 338), (7, 9, 9), 7, 5))
    # 上あご：反り上がった鍵盤の蓋。前へ突き出す
    N = 25; sg = np.linspace(-1, 1, N); R = []
    for s in sg:
        p = UE(s); c = np.cos(s*np.pi/2); o = nz(A([np.sin(s*np.pi/2)*.55, -max(c, .08), 0])); bk = A([p[0]*.99, -134., 0]); t = lambda k, z: A([p[0]*(1-k)+bk[0]*k, p[1]*(1-k)+bk[1]*k, z]); h_ = 50+8*c; zt = p[2]+h_; zb = 424.
        R.append([p, p+o*9+Z*3, p+o*12+Z*14, p+o*6+Z*26, p+o*7+Z*(h_-12), p+o*12+Z*(h_-5), p+o*9+Z*(h_+2), t(.12, zt+3), t(.45, zt*.55+zb*.45+10*c), t(.8, zt*.15+zb*.85+6*c), t(1, zb-4), t(1, zb-18), t(.6, zt*.4+zb*.6-12+4*c), t(.16, zt-12), t(.11, p[2]+14), p-o*9+Z*2])
    add('UrHead', loft(R))
    R = []      # 裏の木
    for s in sg[1:-1]: p = UE(s); c = np.cos(s*np.pi/2); zt = p[2]+50+8*c; t = lambda k, z: A([p[0]*(1-k)*.97+p[0]*k, p[1]*(1-k)-136*k, z]); R.append([t(.10, p[2]+10), t(.18, zt-17), t(.6, zt*.4+424*.6-22), t(.98, 398), t(.98, 392), t(.6, zt*.4+424*.6-28), t(.24, zt-25), t(.15, p[2]+8)])
    add('WoHead', loft(R)); add('UrHead', *[plank(UE(s)*[1, 0, 1]+A([0, -150, 78-26*np.cos(s*1.57)]), X, Y, 50, 20, 5, 3, 2) for s in ()])
    def key(k, p, up, fr, l, w=8.6, t=6.5, base=0): p = A(p, float); up = nz(up); x_ = nz(np.cross(up, fr)); add(k, bx(p+up*(l/2-base), x_, up, w, l/2+base/2, t))
    LN = (20, 34, 26, 48, 30, 62, 40, 70, 54, 36, 58, 30, 66, 52, 74, 44, 62, 34, 50, 28, 40, 22)
    for i, s in enumerate(np.linspace(-.74, .74, 22)): p = UE(s); o = nz(A([np.sin(s*np.pi/2)*.55, -np.cos(s*np.pi/2), 0])); key('ShHead', p-o*3+Z*9, -Z+o*.10+X*g.uniform(-.10, .10), o, LN[i]*(.25+.72*np.cos(s*np.pi/2)**1.5)+12, 9.4, 6.4)
    # 下あご：たわんだ鍵盤
    R = []
    for s in sg:
        p = SI(s); c = np.cos(s*np.pi/2); o = nz(A([np.sin(s*np.pi/2)*.55, -max(c, .08), 0])); t = lambda k, z: A([p[0], p[1]*(1-k)-136*k, z]); d_ = 40; zb = 262-30*c
        R.append([p, p+o*8-Z*2, p+o*11-Z*12, p+o*5-Z*20, p+o*8-Z*(d_-8), p+o*4-Z*d_, t(.25, p[2]-d_-1+4*c), t(.7, p[2]*.5+zb*.5-d_), t(1, zb-d_+4), t(1, zb), t(.6, p[2]*.45+zb*.55-3), t(.12, p[2]-8)])
    add('UrJaw', loft(R))
    for i, s in enumerate(np.linspace(-.93, .93, 30)):      # 寝ている白い鍵と黒い鍵
        p = SI(s); c = np.cos(s*np.pi/2); zb = 262-30*c; a = A([p[0], p[1]*.90-136*.10, p[2]-1]); b = A([p[0]*.97, p[1]*.22-136*.78, p[2]*.22+zb*.78+5]); f = nz(b-a); L = np.linalg.norm(b-a); u_ = nz(Z-f*(Z @ f)); j = g.uniform(-3, 3); w = 202*np.sin(np.pi/2*.93)/30*np.clip(c, .35, 1)*1.50
        add('ShJaw', bx((a+b)/2+u_*(3+j), X-f*(X @ f), f, max(w, 3.2), L/2, 6))
        if i % 7 in (0, 1, 3, 4, 5): s2 = s+.032; p = SI(s2); a2 = a+(p-SI(s))*[1, .9, 1]; b2 = b+A([p[0]-SI(s)[0], 0, 0]); add('KkJaw', bx(a2*.28+b2*.72+u_*12, X-f*(X @ f), f, 3.6+1.2*c, L*.29, 7))
    LN = (18, 30, 22, 44, 34, 26, 52, 38, 30, 56, 34, 46, 28, 50, 36, 24, 40, 20)
    for i, s in enumerate(np.linspace(-.62, .62, 18)): p = SI(s); o = nz(A([np.sin(s*np.pi/2)*.55, -np.cos(s*np.pi/2), 0])); key('ShJaw', p-o*2-Z*7, Z+o*.16+X*g.uniform(-.14, .14), o, LN[i]*.78+8, 8, 6)
    # 裂けたふちの木のささくれ
    for i in range(20): s = g.uniform(-.9, .9); up = i % 2; p = UE(s) if up else SI(s)-Z*38; add('WoHead' if up else 'WoJaw', pipe([p+Z*(6 if up else 4), p+A([g.uniform(-6, 6), g.uniform(-4, 4), -g.uniform(12, 24)])], (5, .6), 5, 4))
    # 蓋
    H_ = A(YJ['futa'], float); P = [(0, -212), (150, -214), (168, -198), (190, -216), (300, -212), (330, -216), (452, -214), (456, -120), (446, -96), (452, -30), (436, 30), (412, 74), (396, 90), (388, 128), (378, 176), (346, 214), (292, 238), (214, 246), (160, 240), (140, 222), (124, 236), (60, 222), (18, 186), (0, 130)]
    c = H_*[1, 0, 1]+Y*60; add('UrFuta', slab(c+FUZ*7, FUX, Y, P, [], 6, 2.5)); add('WoFuta', slab(c-FUZ*3, FUX, Y, [tuple(p) for p in inset(P, 9)], [], 5, 2))
    for u, l in ((120, 190), (240, 196), (350, 150)): add('WoFuta', plank(c+FUX*u-FUZ*12+Y*(-6), Y, FUX, l, 9, 5, 2, 2))
    add('UrFuta', plank(c+FUX*236+FUZ*19-Y*168, FUX, Y, 218, 38, 5, 3, 2)); add('WoFuta', *[pipe([c+FUX*u+Y*v, c+FUX*(u+a)+Y*(v+b)-Z*l], (4, .5), 5, 4) for u, v, a, b, l in ((452, -60, 6, 2, 30), (440, 10, 4, 6, 22), (380, 150, 8, 4, 34), (150, -208, 2, -6, 26), (250, 240, 2, 8, 24))])
    for y in (-90, 40, 170): add('GaFuta', plank(H_*[1, 0, 1]+Y*y+FUX*16-FUZ*9, FUX, Y, 20, 16, 2.5, 3, 2)); add('GaHips', pipe([(-228, y-16, 428), (-228, y+16, 428)], 5, 7, 3))
    b0, b1 = A(YJ['bou'], float), A([104., -34, 0]); b1[2] = H_[2]+(b1[0]-H_[0])*np.tan(FU)-10; L = b1-b0; add('WoBou', sq([b0+L*t for t in (0, .10, .22, .34, .5, 1)], (6, 8, 11, 7, 6, 5))); add('GaHips', disc(b0, Y, 9, 6, 10))
    # 脚：彫りのある木。足首から先は真鍮の爪
    def volute(c, n, u, r, t, k=1, m=16): n, u = nz(n), nz(u); v = np.cross(n, u); return pipe([c+n*(1-.3*a)*3+(u*np.cos(a*9*k)+v*np.sin(a*9*k))*r*(1-.82*a) for a in np.linspace(0, 1, m)], (t, t, t*.8, t*.5), 5, 15)
    def foot(k, an, r):      # 太い指が四本。節と、曲がった爪
        add('BrHipsX', ) if 0 else None; add(k, ball(an+A([0, -4, -16]), (r*1.05, r*1.15, 34), 12, 7)); add(k, disc(an+Z*8, Z, r*1.12, 9, 14, 3))
        for a in (-62, -22, 20, 58):
            f = A([np.sin(np.radians(a)), -np.cos(np.radians(a)), 0]); p = A([an[0], an[1]-4, 0]); add(k, pipe([p+f*8+Z*(an[2]*.52), p+f*(r*1.05)+Z*(an[2]*.44), p+f*(r*1.6)+Z*20, p+f*(r*2.0)+Z*13], (14, 15, 13, 10), 7, 7)); add(k, pipe([p+f*(r*1.85)+Z*16, p+f*(r*2.45)+Z*22, p+f*(r*3.0)+Z*12, p+f*(r*3.25)+Z*.5], (9, 8.5, 5.5, .7), 6, 6))
        f = A([0, 1., 0]); p = A([an[0], an[1], 0]); add(k, pipe([p+Z*26, p+f*r*1.1+Z*20, p+f*r*1.7+Z*12, p+f*r*2.0+Z*1], (12, 10, 6, .7), 6, 6))
    for s, g_ in LR:
        m = lambda k: A(YJ[k], float)*[g_, 1, 1]; a, b, w = m('sh'), m('el'), m('wr')
        add('LeUpperArm'+s, pipe([a+Z*26, a+A([g_*4, -6, -6.]), (a+b)/2+A([g_*7, -10, 4.]), b], (46, 54, 50, 33), 14, 12, up=(1, 0, 0)), volute(a+A([g_*50, -12, -4.]), (g_, 0, 0), Z, 27, 6.5), volute(a+A([g_*46, -14, -56.]), (g_, 0, 0), -Z, 18, 5, -1))
        for e in range(5): r_ = np.radians(-60+30*e); add('LeUpperArm'+s, pipe([a+A([g_*50, -12+np.sin(r_)*10, 14.]), a+A([g_*50, -12+np.sin(r_)*36, 14+np.cos(r_)*30.])], (4, 7.5), 6, 4))      # 貝の彫り
        add('LeForearm'+s, pipe([b+Z*10, b, (b+w)/2+A([-g_*3, 8, 0.]), w+Z*6], (28, 31, 21, 24), 13, 10, up=(1, 0, 0)), disc(b+A([0, 0, -6.]), nz(w-b), 30, 5, 14, 2), volute(b+A([g_*30, -8, -10.]), (g_, 0, 0), Z, 15, 4.4)); foot('BrHand'+s, w, 26)
        a, b, c_, w = m('hip'), m('kn'), m('ho'), m('an')
        add('LeThigh'+s, pipe([a+Z*24+Y*6, a, (a+b)/2+A([g_*8, 2, 0.]), b], (40, 56, 50, 32), 14, 12, up=(1, 0, 0)), volute(a+A([g_*53, 0, -2.]), (g_, 0, 0), Z, 28, 6.5), volute((a+b)/2+A([g_*54, 0, -6.]), (g_, 0, 0), -Z, 17, 5, -1)); add('LeShin'+s, ball(b, (33, 34, 33), 12, 8), pipe([b, (b+c_)/2, c_], (31, 25, 23), 12, 7, up=(1, 0, 0))); add('LeMeta'+s, ball(c_, (23, 25, 24), 12, 7), pipe([c_, (c_+w)/2, w+Z*4], (22, 19, 22), 12, 7, up=(1, 0, 0))); foot('BrPaw'+s, w, 22)
    # 尾：切れた弦の束
    T = [A(YJ[k], float) for k in ('t1', 't2', 't3', 't4')]
    add('WoTail1', slab((-20, 309, 372), X, Z, [(-74, -40), (-30, -52), (40, -46), (78, -24), (70, 34), (24, 48), (-40, 44), (-80, 20)], [], 4, 2))
    for i in range(30):
        a = g.uniform(0, 6.28); r = g.uniform(.3, 1); sp = A([np.cos(a), .35*np.sin(a), np.sin(a)*.5])*r; e = g.uniform(0, 1); ph, wv, am = g.uniform(0, 6.28), g.uniform(5, 9), g.uniform(5, 13); en = A([sp[0]*150+g.uniform(-30, 30), 470+g.uniform(0, 130), g.uniform(3, 14) if e > .35 else g.uniform(40, 150)])
        K_ = A([A([-20, 262., 398])+sp*[56, 20, 20], A([-20, 322., 424])+sp*[60, 24, 40], T[1]+sp*[56, 44, 50]+Z*20, T[2]+sp*[60, 66, 40]+Y*10, T[3]+sp*[80, 66, 30], en, en+A([sp[0]*34+g.uniform(-20, 20), g.uniform(20, 60), 0 if e > .35 else -34])]); K_[:, 2] = np.maximum(K_[:, 2], 3)
        from scipy.interpolate import PchipInterpolator as pc; q_ = np.linspace(0, 1, 15); Q = pc(np.linspace(0, 1, 7), K_)(q_); Q[:, 0] += am*np.sin(q_*wv+ph)*np.clip(q_*3, 0, 1); Q[:, 1] += am*.7*np.sin(q_*wv*1.2+ph*2)*np.clip(q_*3-.3, 0, 1); add('InTail', pipe([tuple(p) for p in Q], (3.2, 3.2, 3.1, 3, 2.8, 2.5, 1.0), 4, 17))
    for i in range(14): a = g.uniform(-1.4, 1.4); p = A([-20+np.sin(a)*64, 282., 410]); l = g.uniform(60, 130); add('InTail1', pipe([p, p+A([np.sin(a)*l*.3, l*.15, l*.55]), p+A([np.sin(a)*l*.7, l*.55, l*.72]), p+A([np.sin(a)*l, l*.95, l*.50])], (2.4, 2.2, 1.9, .9), 4, 8))      # はね上がった弦
    for g_, y, x in ((1, 560, 130), (-1, 548, -118)):      # 先に下がる槌
        add('InTail', pipe([(-10, 420, 268), (g_*34, 452, 128), (x*.7, y-60, 30), (x, y-10, 14)], (3, 3, 2.8, 2.6), 5, 14)); q_ = A([x, y-10., 14]); f = nz((g_*.8, .6, 0)); add('WoTail4', sq([q_, q_+f*56], (5, 5))); add('FeTail4', ball(q_+f*64, (20, 20, 13), 12, 7))
    return [(k, join(v), None) for k, v in O.items() if v]


BUILD = dict(onpumushi=onpumushi, yopiano=yopiano)
