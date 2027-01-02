"""四つ脚（陽子編一章の雑魚）の形。机と椅子が、飛びかかる犬のように組み合わさった獣。
部品の名は「材の二文字＋骨の名」：Wd 板, Br 赤茶の棒, Mt 鉄, Ik 墨, En 鉛筆, Hi 鞄の紐, Ya 口の闇。骨ごとに固いまま動く。
単位は三面図の画素（x=本人の左, y=奥, z=上）。「横」の絵は 72 度"""
import numpy as np
A = np.array
CXY = dict(CX=372, SY=376, BX=275, H=1.72/752, tris=9000, rough=.80, tex=1024)
LR = (('L', 1), ('R', -1))
# 関節（左）
J = dict(sh=(150, -80, 556), el=(210, -52, 338), wr=(186, -150, 134), hip=(92, 212, 366), kn=(102, 172, 218), ho=(86, 248, 114), an=(98, 226, 40), jaw=(0, -176, 604), head=(0, -160, 632), neck=(0, -96, 596), lid=(0, -148, 664), t1=(0, 270, 388), t2=(0, 306, 330), t3=(0, 328, 208))

TEETH = []      # 色を塗る時に使う：鉛筆ごとの根元・向き・長さ


def nz(v): v = A(v, float); return v/np.linalg.norm(v)


def plank(c, u, v, hw, hh, t, r=14, n=3, bend=0., bend2=0.):
    """角の丸い板。c 中心, u 横の向き, v 縦の向き, hw/hh 半幅, t 半分の厚み。bend は横に、bend2 は縦に反らせる量（画素）"""
    from mob_shape import vol
    u = nz(u); v = A(v, float); v = nz(v-u*(v@u)); w = np.cross(u, v); r = min(r, hw*.95, hh*.95); P = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for a in np.radians(np.linspace(a0, a0+90, n)): P.append((sx*(hw-r)+r*np.cos(a), sy*(hh-r)+r*np.sin(a)))
    # 反る板は、横に切り足す
    P = A(P); Q = []
    for i in range(len(P)):
        a, b = P[i], P[(i+1) % len(P)]; k = max(1, int(np.ceil(np.linalg.norm(b-a)/(hw*.55)))) if bend or bend2 else 1
        for q in range(k): Q.append(a+(b-a)*q/k)
    P = A(Q); m = len(P); L = [(1., -t+2.2), (1., t-2.2), ((hw-3)/hw, t)]; L = [((hw-3)/hw, -t)]+L; V = []
    f = lambda p, z: A(c, float)+u*p[0]+v*p[1]+w*(z+bend*(p[0]/hw)**2+bend2*(p[1]/hh)**2)
    for k, z in L: V += [f(p*k, z) for p in P]
    F = [q for i in range(len(L)-1) for j in range(m) for a, b, c_, d in ((i*m+j, i*m+(j+1) % m, (i+1)*m+(j+1) % m, (i+1)*m+j),) for q in ((a, b, c_), (a, c_, d))]
    # 面は、中の帯を渡して張る（反りが出るように）
    from scipy.spatial import Delaunay
    k = 5 if bend or bend2 else 1; g = [(x, y) for x in np.linspace(-.7, .7, k) for y in np.linspace(-.6, .6, 3 if k > 1 else 1)]; g = A(g)*[hw, hh] if k > 1 else np.zeros((1, 2))
    try: T = Delaunay(np.r_[P*((hw-3)/hw), g]).simplices
    except Exception: T = A([(i, (i+1) % m, m) for i in range(m)])      # 円に乗る形は、真ん中から扇に張る
    for s, z in ((0, -t), (len(L)-1, t)):
        b0 = len(V); V += [f(p, z) for p in g]
        for t_ in T:
            q = [s*m+i if i < m else b0+i-m for i in t_]; e = np.cross(A(V[q[1]])-V[q[0]], A(V[q[2]])-V[q[0]])@w
            if abs(e) < 1e-6: continue
            F.append(tuple(q if (e > 0) == (z > 0) else q[::-1]))
    V, F = A(V), A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def disc(c, ax, r, h, seg=10, dome=0.):
    """軸 ax の円い板（関節の金具・鋲）"""
    from mob_shape import vol
    ax = nz(ax); u = nz(np.cross(ax, [.1, .3, 1.])); v = np.cross(ax, u); V = []; R = [(r*.86, -h), (r, -h*.7), (r, h*.7), (r*.86, h)]
    for q, z in R: V += [A(c, float)+ax*z+q*(np.cos(a)*u+np.sin(a)*v) for a in np.arange(seg)*2*np.pi/seg]
    V += [A(c, float)-ax*(h+dome), A(c, float)+ax*(h+dome)]; n = len(R)*seg; F = [q for i in range(len(R)-1) for j in range(seg) for a, b, d, e in ((i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j),) for q in ((a, b, d), (a, d, e))]
    F += [(n, (j+1) % seg, j) for j in range(seg)]+[(n+1, n-seg+j, n-seg+(j+1) % seg) for j in range(seg)]; V, F = A(V), A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def yotsuashi(d, trim, h=2.6):
    from mob_shape import join
    from ch7_shape import pipe
    TEETH.clear(); O = {}; g = np.random.default_rng(8); X, Z = A([1., 0, 0]), A([0, 0, 1.])
    def add(k, *m): O.setdefault(k, []).extend(m)
    rod = lambda P, r, n=7, m=None: pipe(P, r, n, m or max(2, len(P)))
    def nail(k, c, ax, r=5.5): add('Mt'+k, disc(c, ax, r, 3.2, 7, 1.2))
    # ---- 頭：引き出しの箱が上顎、傾いだ引き出しが下顎、持ち上がった蓋
    a = np.radians(9); f, u = A([0, -np.cos(a), np.sin(a)]), A([0, np.sin(a), np.cos(a)]); H0 = A([0, -178., 652]); L = 158; hd = lambda x, y, z: H0+X*x+f*y+u*z
    add('WdHead', plank(hd(0, L-6, 0), X, u, 76, 29, 6, 4), plank(hd(0, L/2-4, 25), X, f, 73, L/2-2, 4, 4), plank(hd(70, L/2-6, -1), f, u, L/2-4, 25, 5, 3), plank(hd(-70, L/2-6, -1), f, u, L/2-4, 25, 5, 3), plank(hd(0, 4, 0), X, u, 70, 26, 5, 3))
    for s in (1, -1): add('MtHead', plank(hd(s*77, 6, -14), f, u, 15, 30, 2.6, 4)); nail('Head', hd(s*80, 8, 2), X); nail('Head', hd(s*80, 6, -30), X)
    b = np.radians(-41); f2, u2 = A([0, -np.cos(b), np.sin(b)]), np.cross([0, -np.cos(b), np.sin(b)], X); u2 = u2*np.sign(u2[2]); J0 = A([0, -182., 590]); M = 150; jw = lambda x, y, z: J0+X*x+f2*y+u2*z
    add('WdJaw', plank(jw(0, M, 0), X, u2, 75, 27, 6, 4), plank(jw(0, M/2, -22), X, f2, 70, M/2, 4, 4), plank(jw(70, M/2-2, 0), f2, u2, M/2-3, 26, 5, 3), plank(jw(-70, M/2-2, 0), f2, u2, M/2-3, 26, 5, 3), plank(jw(0, 6, -4), X, u2, 68, 21, 4, 3))
    add('MtJaw', rod([jw(-30, M+6, -2), jw(-29, M+15, -3), jw(-22, M+17, -8), jw(22, M+17, -8), jw(29, M+15, -3), jw(30, M+6, -2)], 4.2, 6, 14), disc(jw(-31, M+7, -1), f2, 8, 2, 8), disc(jw(31, M+7, -1), f2, 8, 2, 8))
    for s in (1, -1): nail('Jaw', jw(s*76, 10, 12), X)
    # 鉛筆の歯：六角の軸と、削った先と、芯
    def pencil(k, base, dr, l, r): dr = nz(dr); base = A(base, float); TEETH.append((base, dr, l)); add('En'+k, rod([base, base+dr*l*.62, base+dr*l*.66, base+dr*l*.93, base+dr*l], (r, r, r*.98, r*.30, r*.10), 6, 5))
    for i, x in enumerate((-62, -42, -24, 6, 26, 44, 63)): pencil('Head', hd(x, L-12+g.uniform(-3, 2), -20), -u+f*g.uniform(-.05, .16)+X*g.uniform(-.1, .1), (40, 74, 48, 58, 52, 78, 44)[i], 7.4)
    for i, x in enumerate((-60, -34, -10, 14, 40, 61)): pencil('Jaw', jw(x, M-14+g.uniform(-3, 3), -14), u2+f2*g.uniform(-.1, .18)+X*g.uniform(-.16, .16), (62, 56, 74, 52, 70, 58)[i], 7.2)
    for s in (1, -1):
        for i, y in enumerate((112, 78, 44)): pencil('Head', hd(s*62, y, -18), -u+X*-s*.10+f*g.uniform(-.1, .1), (50, 38, 32)[i], 6.4); pencil('Jaw', jw(s*60, y-2, -12), u2+X*-s*.16+f2*g.uniform(-.15, .1), (52, 60, 44)[i], 6.4)
    add('YaJaw', rod([(0, -150, 606), (0, -176, 610), (0, -206, 612), (0, -238, 604)], (44, 56, 50, 16), 9, 6))      # 喉の闇
    # 蓋と、支えの棒
    q = np.radians(39); lv = A([0, -np.cos(q), np.sin(q)]); lc = A([0, -205., 702]); add('WdLid', plank(lc, X, lv, 91, 76, 7, 12)); ln = np.cross(X, lv); ln = ln if ln[2] < 0 else -ln
    for s in (1, -1): add('MtLid', rod([lc+X*s*62+lv*14+ln*7, hd(s*62, 58, 26)], (5, 5), 6), plank(lc+X*s*62+lv*16+ln*8.5, X, lv, 13, 10, 2, 3))
    # ---- 首・胸：墨の芯と、椅子の背の胸板
    add('IkNeck', rod([(0, -40, 560), (0, -90, 588), (0, -140, 610), (0, -172, 622)], (50, 46, 42, 34), 9, 7), *[rod([(s*30, -60, 540), (s*(46+i*5), -112-8*i, 530-22*i), (s*36, -150, 560), (s*24, -176, 590-6*i)], (4.5, 4, 3.6, 3), 5, 9) for s in (1, -1) for i in range(3)]); add('BrNeck', rod([(0, -70, 606), (0, -168, 632)], (13, 12), 8))
    P = A([(0, -60, 520), (0, 10, 505), (0, 84, 470), (0, 150, 428), (0, 214, 382), (0, 258, 360)], float); core = pipe(P, (36, 40, 34, 27, 27, 18), 9, 12); V, F = core; an = np.arctan2(V[:, 0], V[:, 2]-np.interp(V[:, 1], P[:, 1], P[:, 2])); V = V+np.c_[np.sin(an), 0*an, np.cos(an)]*(5*np.sin(an*5+V[:, 1]*.05))[:, None]; add('IkCore', (V, F))
    for i in range(7): s = 1 if i % 2 else -1; y = -30+i*36; z = np.interp(y, P[:, 1], P[:, 2]); add('IkCore', rod([(s*20, y-24, z+18), (s*(52+6*(i % 3)), y, z-20), (s*44, y+26, z-56), (s*14, y+44, z-58)], (4.5, 4.2, 3.6, 2), 5, 9))
    c0 = plank((0, -124, 402), X, (0, -.38, .92), 90, 48, 6.5, 14, bend=-50, bend2=-10); add('WdChest', c0)
    for s in (1, -1): [nail('Chest', (s*74, -98+(-10 if z > 420 else 6), z), (s*.6, -.8, .2)) for z in (432, 384)]
    # ---- 背：伏せた机の天板・薄い鉄の箱・曲げた管
    t = nz([0, 170, -128]); tp = plank((0, -8, 640), X, t, 143, 108, 8, 16); add('WdChest', tp); up = nz(np.cross(X, t)); up = up if up[2] > 0 else -up
    add('WdChest', plank((0, -112, 700), X, (0, -1, .10), 122, 26, 7, 10)); bx = A([0, -14., 634])-up*36
    add('MtChest', plank(bx+X*104, t, up, 88, 30, 3, 4), plank(bx-X*104, t, up, 88, 30, 3, 4), plank(bx-t*88, X, up, 104, 30, 3, 4), plank(bx+t*88, X, up, 104, 30, 3, 4), plank(bx-up*28, X, t, 102, 86, 3, 4))
    for s in (1, -1):
        add('MtChest', rod([(s*92, -172, 498), (s*108, -128, 578), (s*118, -92, 646), (s*120, -78, 660), (s*121, -60, 662), (s*122, 20, 606), (s*122, 34, 592), (s*120, 34, 572), (s*114, 12, 512)], 8.5, 7, 17)); add('MtChest', rod([(s*109, -30, 612), (s*111, -8, 588), (s*111, -4, 574), (s*111, -18, 574), (s*111, -26, 590), (s*111, 6, 590)], 2.4, 4, 12))
    # ---- 背骨と肋
    sp = lambda y: np.interp(y, (40, 74, 226, 256), (566, 548, 420, 404)); n_ = 8
    for i in range(n_):
        y0 = 58+i*22.5; y1 = y0+19; k = 'Spine' if y0 < 150 else 'Hips'; add('Br'+k, rod([(0, y0, sp(y0)), (0, y0+3, sp(y0+3)), (0, y1-3, sp(y1-3)), (0, y1, sp(y1))], (13, 16.5, 16.5, 13), 9))
    add('IkCore', rod([(0, 50, sp(50)), (0, 150, sp(150)), (0, 250, sp(250))], 9, 6))
    for i, y in enumerate((-26, 16, 58, 100, 142)):
        z = sp(y) if y > 40 else 566+(40-y)*.55; w = (118, 122, 118, 106, 90)[i]; dz = (170, 172, 168, 150, 126)[i]; k = 'Chest' if y < 40 else 'Spine'; fw = (48, 40, 30, 22, 16)[i]
        for s in (1, -1):
            e = [(s*10, y, z-4), (s*w*.55, y+6, z-6), (s*w*.93, y+2, z-dz*.34), (s*w, y-fw*.35, z-dz*.62), (s*w*.80, y-fw*.8, z-dz*.88), (s*w*(.62 if i < 2 else .10), y-fw*(2.3 if i < 2 else 1.1), z-dz*(.86 if i < 2 else 1.07))]
            if i < 2: e[-1] = (s*70, -99+i*8, 422-i*36)
            add('Mt'+k, rod(e, (7.6, 8.4, 8.6, 8.4, 8, 7), 6, 10))
        if y > 40: add('Mt'+k, plank((0, y+4, z-6), X, (0, .75, -.66), 22, 9, 11, 4))
    # ---- 腰：椅子の背もたれと、腹の受け板
    add('WdHips', plank((0, 236, 424), X, (0, .80, -.60), 76, 60, 7, 18, bend=-20, bend2=-12), plank((0, 150, 316), X, (0, -.42, .90), 68, 27, 6, 12, bend=-34))
    for s in (1, -1): add('MtHips', rod([(s*24, 196, 402), (s*66, 204, 396), (s*78, 212, 372), (s*70, 204, 340), (s*40, 176, 318)], 8, 6, 11))
    add('IkHips', rod([(0, 170, 400), (0, 206, 356), (0, 180, 318)], (44, 48, 30), 9, 5))
    # ---- 尾：金具・二本の紐・小さな板・裂けた紐
    add('MtTail1', plank((0, 281, 402), X, (0, .72, -.70), 19, 24, 5, 4), disc((0, 296, 380), X, 11, 19, 8)); nail('Tail1', (9, 280, 412), (0, .7, .7), 4); nail('Tail1', (-9, 280, 412), (0, .7, .7), 4)
    def strap(k, Q, w, tx=0., fray=False):
        Q = A(Q, float); n = len(Q)*2; tt = np.linspace(0, 1, n); from scipy.interpolate import PchipInterpolator as pc; q = pc(np.linspace(0, 1, len(Q)), Q)(tt); T = np.gradient(q, axis=0); sd = np.stack([np.cos(tx*tt), np.sin(tx*tt), 0*tt], 1); V = []; o = np.cross(sd, T); o /= np.linalg.norm(o, axis=1, keepdims=True)
        for e in (-1.6, 1.6):
            for x in (-1, 0, 1): V.append(q+sd*(x*w)+o*e+(T/np.linalg.norm(T, axis=1, keepdims=True))*((tt > .99)*(9 if x else -12))[:, None]*fray)
        V = np.concatenate(V); ix = lambda a, i: a*n+i; ring = (0, 1, 2, 5, 4, 3); F = [t_ for i in range(n-1) for r in range(6) for a, b in ((ring[r], ring[(r+1) % 6]),) for t_ in ((ix(a, i), ix(b, i), ix(b, i+1)), (ix(a, i), ix(b, i+1), ix(a, i+1)))]
        for i in (0, n-1): F += [(ix(0, i), ix(1, i), ix(4, i)), (ix(0, i), ix(4, i), ix(3, i)), (ix(1, i), ix(2, i), ix(5, i)), (ix(1, i), ix(5, i), ix(4, i))]
        from mob_shape import vol
        F = A(F, np.int32); add(k, (V, F if vol(V, F) > 0 else F[:, ::-1]))
    strap('HiTail1', [(10, 296, 376), (-4, 304, 345), (-20, 312, 312), (-22, 318, 278)], 8.5, .2); strap('HiTail1', [(-10, 298, 376), (6, 312, 345), (20, 324, 312), (22, 326, 278)], 8.5, -.2)
    add('WdTail2', plank((0, 326, 248), X, (0, -.12, 1), 41, 44, 6, 9)); [nail('Tail2', (x*29, 334, 248+z*31), (0, 1, .12), 4.5) for x in (1, -1) for z in (1, -1)]; [add('MtTail2', plank((x, 335, z), X, Z, 11, 4.5, 2.5, 2)) for x, z in ((-22, 279), (22, 213))]
    strap('HiTail3', [(-20, 326, 212), (-22, 332, 178), (-14, 338, 146), (-20, 346, 112)], 9, .5, True); strap('HiTail3', [(22, 334, 214), (26, 338, 170), (14, 352, 128), (12, 374, 92), (4, 398, 66)], 9, -.6, True)
    # ---- 脚
    for k, s in LR:
        m = lambda *p: A([p[0]*s, p[1], p[2]], float); j = {q: m(*v) for q, v in J.items()}; sx = X*s
        # 前：板・二本の棒・円い膝
        ax = nz([.32, .10, -.94]); ax[0] *= s; nr = nz([.80*s, -.52, .30]); wd = np.cross(ax, nr); add('WdUpperArm'+k, plank(m(180, -86, 504), wd, ax, 45, 77, 7, 22)); [nail('UpperArm'+k, m(180, -86, 504)+nr*8+wd*a+ax*b, nr) for a, b in ((0, -44), (28, 56), (-28, 56))]
        add('BrUpperArm'+k, rod([m(118, -64, 580), m(150, -80, 556)], (15, 14), 8), rod([m(146, -92, 560), m(174, -88, 452), m(198, -70, 346)], (10, 10.5, 10), 8), rod([m(160, -56, 548), m(196, -44, 450), m(218, -36, 346)], (10, 10.5, 10), 8), disc(j['el'], sx, 25, 15, 12)); add('MtUpperArm'+k, disc(j['el']+sx*4, sx, 11, 15, 8))
        e0, e1, w0, w1 = m(192, -66, 338), m(228, -34, 334), m(170, -160, 134), m(204, -138, 132); add('BrForearm'+k, rod([e0, e0+(w0-e0)*.5, w0], (11, 10.5, 9.5), 8), rod([e1, e1+(w1-e1)*.5, w1], (11, 10.5, 9.5), 8), disc(e1, sx, 20, 8, 11), disc(e0, sx, 18, 8, 11)); add('MtForearm'+k, disc(e1+sx*6, sx, 8, 5, 8))
        add('BrHand'+k, disc(w0, sx, 15, 9, 10), disc(w1, sx, 17, 9, 10), rod([w0, m(158, -186, 32)], (10, 10.5), 8), rod([w1, m(208, -156, 32)], (10, 10.5), 8)); add('MtHand'+k, disc(w1+sx*6, sx, 7, 5, 8), plank(m(186, -150, 112), (s*.35, .2, 0), Z, 11, 26, 7, 4))
        for c in (m(157, -189, 0), m(208, -159, 0)): add('MtHand'+k, rod([c+Z*37, c+Z*34, c+Z*3, c], (13, 14.5, 17, 15.5), 9))
        # 墨の糸：関節に絡み、垂れる
        add('IkUpperArm'+k, rod([m(140, -40, 500), m(172, -20, 440), m(176, -28, 384), m(196, -44, 352)], (4, 3.6, 3.4, 3), 5, 10), rod([m(150, -100, 470), m(140, -86, 410), m(166, -72, 372), m(188, -62, 350)], (3.6, 3.4, 3, 2.6), 5, 10)); add('IkForearm'+k, rod([m(202, -40, 330), m(178, -30, 270), m(190, -70, 214), m(206, -82, 220)], (4, 3.4, 3, 2.4), 5, 10), rod([m(208, -46, 322), m(196, -28, 262), m(192, -34, 206)], (3.4, 2.4, .8), 5, 7))
        # 後ろ：腿の板・棒・飛節・鉄の足
        ax = nz([.22*s, -.10, -.97]); nr = nz([.90*s, .34, .22]); wd = np.cross(ax, nr); add('WdThigh'+k, plank(m(126, 218, 326), wd, ax, 41, 66, 7, 14)); [nail('Thigh'+k, m(126, 218, 326)+nr*8+wd*a+ax*b, nr) for a, b in ((0, -36), (28, 46), (-28, 46))]
        add('MtThigh'+k, rod([m(88, 232, 384), m(98, 200, 398), m(104, 172, 384), m(104, 162, 330), m(94, 160, 226)], (9, 9.5, 9.5, 9, 8.5), 7, 12), rod([m(100, 224, 366), m(112, 210, 290), m(116, 188, 224)], (8.5, 8.5, 8), 7)); add('BrThigh'+k, disc(j['kn'], sx, 24, 14, 12)); add('MtThigh'+k, disc(j['kn']+sx*4, sx, 10, 14, 8))
        k0, k1, h0, h1 = m(88, 162, 216), m(118, 186, 218), m(74, 240, 110), m(100, 256, 118); add('BrShin'+k, rod([k0, h0], (10.5, 9), 8), disc(k0, sx, 17, 7, 10)); add('MtShin'+k, rod([k1, h1], (9, 8), 7), disc(k1, sx, 14, 6, 9))
        add('BrMeta'+k, disc((h0+h1)/2, sx, 16, 20, 11), rod([h0, m(80, 206, 34)], (9.5, 9.5), 8), rod([h1, m(114, 232, 34)], (9, 9), 8)); add('MtMeta'+k, disc((h0+h1)/2+sx*4, sx, 7, 20, 8))
        for x, y, l, r in ((66, 168, 40, 13), (90, 160, 44, 14.5), (112, 178, 38, 13)): add('MtPaw'+k, rod([m(x+(90-x)*.3, y+l, 26), m(x, y+l*.45, 23), m(x, y+4, 14), m(x, y-8, 9)], (11, r-1, r-1, r*.72), 6, 6))
        add('MtPaw'+k, rod([m(80, 210, 42), m(80, 200, 14)], (13, 15), 8), rod([m(114, 234, 42), m(114, 230, 5)], (12, 14.5), 8)); add('IkShin'+k, rod([m(104, 190, 214), m(120, 222, 180), m(98, 236, 140), m(92, 246, 112)], (3.6, 3.2, 3, 2.6), 5, 9))
    return [(k, join(v), None) for k, v in O.items()]
