"""点呼（陽子編一章のボス）の形。出席簿の頁の外套・黒板の肩・乳白の電灯・机の脚の腕・白墨の指・指し棒・胸の手持ち鐘・墨の芯。
単位は三面図の画素（x=本人の左, y=奥, z=上）。「横」の絵は真横ではなく 40 度"""
from ch7_shape import *
from ch7_shape import pipe, grid
from ch8_shape import flow, slab, lathe
CXY = dict(CX=380, SY=335, BX=298, H=3.2/1034, tris=17000, rough=.82, tex=2048)
GL = A([3., -166, 908]); BELL = A([3., -104, 640]); ITA = A([-8., 96, 766]); ROLL = np.radians(5.2); AR = {}
BODY = ((800, 88, 62), (770, 104, 70), (700, 98, 74), (620, 90, 76), (520, 102, 86), (400, 118, 98), (300, 128, 108), (200, 146, 126), (80, 174, 154), (30, 184, 164))      # 高さ, 半幅, 半奥行き
J = dict(sh=(126, 12, 742), el=(163, 34, 556), wr=(188, -22, 352))
P0, P1 = A([-160., 6, 350]), A([-272., -142, 50])      # 指し棒
PAGES = []      # 色を塗る時に使う：頁ごとの点と、頁の中の位置


def rad(z): q = A(BODY[::-1], float); return np.interp(z, q[:, 0], q[:, 1]), np.interp(z, q[:, 0], q[:, 2])
def gap(z): return np.interp(z, (60, 180, 330, 480, 575, 590), (50, 48, 33, 16, 4, 0))      # 前の合わせ目の、開いた半幅


def page(c, out, dn, w, l, curl, tw, g):
    """紙一枚：c 上の辺の真ん中, out 外の向き, dn 垂れる向き。裏も張る"""
    s = np.cross(dn, out); s /= np.linalg.norm(s); o2 = np.cross(s, dn); s, dn = s*np.cos(tw)+dn*np.sin(tw), dn*np.cos(tw)-s*np.sin(tw); nu, nv = 3, 4; V, UV = [], []; k1, k2 = g.uniform(-.5, 1, 2); co = g.integers(0, 4)
    for sd in (0, 1):
        for j in range(nv):
            for i in range(nu):
                u, v = i/(nu-1)-.5, j/(nv-1); b = curl*v**1.8*l+(abs(u)*2)**2*-3*k1+(5*k2*u*v*2)+(9*v**3 if (co == 0 and i == 0) or (co == 1 and i == 2) else 0); V.append(c+s*u*w*(1-.03*v)+dn*v*l+o2*(b-(1.4 if sd else 0))); UV.append((u+.5, v))
    F = []; n = nu*nv
    for j in range(nv-1):
        for i in range(nu-1): a, b, c_, d = j*nu+i, j*nu+i+1, (j+1)*nu+i+1, (j+1)*nu+i; F += [(a, d, c_), (a, c_, b), (n+a, n+c_, n+d), (n+a, n+b, n+c_)]
    V = A(V); F = A(F, np.int32); q = np.cross(V[F[0, 1]]-V[F[0, 0]], V[F[0, 2]]-V[F[0, 0]])@o2
    if q < 0: F = F[:, ::-1]
    m = 15; uu, vv = np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, 20)); G = V[:n].reshape(nv, nu, 3); from scipy.ndimage import map_coordinates as mc
    PAGES.append((np.stack([mc(G[..., k], [vv.ravel()*(nv-1), uu.ravel()*(nu-1)], order=1) for k in range(3)], 1), np.c_[uu.ravel(), vv.ravel()], (lambda e: e/np.linalg.norm(e, axis=1, keepdims=True))(np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)).reshape(-1, 3)[(np.round(vv.ravel()*(nv-1))*nu+np.round(uu.ravel()*(nu-1))).astype(int)]))); return V, F


def pages():
    PAGES.clear(); g = np.random.default_rng(12); L = []
    for r, z in enumerate(np.arange(268, 770, 39.)):      # 下の段から。上の段が、下の段の上へかぶさる
        a, b = rad(z); n = int(round(2*np.pi*np.sqrt((a*a+b*b)/2)/40)); gp = gap(z-25)
        for i in range(n):
            t = (i+.5*(r % 2)+g.uniform(-.16, .16))/n*2*np.pi; x, y = a*np.sin(t), -b*np.cos(t)
            if y < 0 and abs(x) < gp+15:
                if gp < 5: pass
                else: x = np.copysign(gp+17, x if x else 1); y = -b*np.sqrt(max(0, 1-(x/a)**2)); 
            if y < 0 and z < 345 and abs(x) < gp+34: continue      # 前の合わせ目の下は、布だけ
            o = A([x/a**2, y/b**2, 0]); o /= np.linalg.norm(o); sl = .22 if z < 560 else .05; dn = A([o[0]*sl, o[1]*sl, -1]); dn /= np.linalg.norm(dn); L.append(page(A([x, y, z+g.uniform(-7, 7)])+o*3.5, o, dn, g.uniform(40, 56), g.uniform(56, 78), g.uniform(.08, .30), g.normal(0, .19), g))
    # 肩：放射に広がる
    for k, (ro, z0, n, sl) in enumerate(((.95, 788, 23, .46), (.72, 806, 17, .62), (.48, 829, 12, 1.0))):
        for i in range(n):
            t = (i+.5*(k % 2)+g.uniform(-.14, .14))/n*2*np.pi; x, y = 154*ro*np.sin(t), -84*ro*np.cos(t)
            if y < 0 and abs(x) < (12, 20, 26)[k]: continue
            if y > 0: y *= .62
            o = A([x/152, y/88*.9, 0]); o /= np.linalg.norm(o); dn = A([o[0]*sl, o[1]*sl*(.75 if y < 0 else .12), -.8]); dn /= np.linalg.norm(dn); up = A([0, 0, 1.])+o*.5; L.append(page(A([x, y, z0+g.uniform(-4, 4)]), up/np.linalg.norm(up), dn, g.uniform(40, 48), g.uniform(56, 68), g.uniform(-.12, .10), g.normal(0, .3), g))
    return L


def box(c, r, R=None):
    from mob_shape import vol
    V = A([(a*r[0], b*r[1], q*r[2]) for a in (-1, 1) for b in (-1, 1) for q in (-1, 1)], float); V = (V if R is None else V@R.T)+A(c, float); F = A([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)], np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def spin(prof, seg, c=(0, 0, 0)):
    """回し形：prof (半径, 高さ) を上から下へ"""
    from mob_shape import vol
    t = np.arange(seg)*2*np.pi/seg; V = [(r*np.sin(a), -r*np.cos(a), z) for r, z in prof for a in t]; n = len(prof); F = [q for i in range(n-1) for j in range(seg) for a, b, d, e in ((i*seg+j, i*seg+(j+1) % seg, (i+1)*seg+(j+1) % seg, (i+1)*seg+j),) for q in ((a, b, d), (a, d, e))]; V = A(V, float)+A(c, float); F = A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def coil(a, b, r, n, th, ph, w=2.6, m=22):      # 墨の糸：棒に巻き付く
    a, b = A(a, float), A(b, float); d = (b-a)/np.linalg.norm(b-a); u = np.cross(d, [0, 1, .1]); u /= np.linalg.norm(u); v = np.cross(d, u); t = np.linspace(0, 1, m); R = r*(1+.35*np.sin(t*9+ph)); return pipe(a+(b-a)*t[:, None]+R[:, None]*(np.cos(t*n*2*np.pi+ph)[:, None]*u+np.sin(t*n*2*np.pi+ph)[:, None]*v), (w*.5, w, w*.9, w*.35), 4, m)


def chalk(P, r):      # 白墨の指：節ごとに切れた丸棒と、墨の節
    c, k = [], []
    for i, (a, b) in enumerate(zip(P[:-1], P[1:])): d = (b-a)/np.linalg.norm(b-a); q = r*(1-.10*i); c.append(pipe([a+d*2.5, a+d*4, b-d*4, b-d*2], (q*.86, q, q*.97, q*.80), 7, 4)); k.append(pipe([a-d*3, a+d*4], (q*.72, q*.72), 5, 2))
    return c, k


def tenko(d, trim, h=2.6):
    from mob_shape import join, vol
    out = []; g = np.random.default_rng(5)
    # 電灯：乳白の丸い硝子、笠金具、曲がった管
    t = np.linspace(.30, np.pi, 12); out.append(('Globe', spin([(max(.05, 48.5*np.sin(a)), 48.5*np.cos(a)) for a in t], 22, GL), None))
    m = [spin([(.1, 88), (11, 88), (12, 84), (12, 74), (17, 71), (18, 64), (22, 60), (28, 51), (31, 45), (30, 40), (15, 41)], 18, GL)]
    tp = 1016; m.append(pipe([GL+[0, 0, 80], GL+[0, 0, 100], (3, -156, tp), (2, -120, tp-1), (0, -40, tp-6), (-1, -22, tp-9), (-2, -6, tp-22), (-2, 0, 960), (-3, 8, 880), (-3, 12, 812)], 9.5, 9, 30))
    for a, b, r in (((3, -160, tp), (3, -130, tp-1), 13), ((0, -46, tp-6), (0, -28, tp-8), 13), ((-2, 0, 985), (-2, 1, 966), 13), (GL+[0, 0, 86], GL+[0, 0, 97], 14)): m.append(pipe([a, b], r, 9, 2))
    out.append(('Kuda', join(m), None))
    # 墨の芯：首から、外套の中、裾の下まで
    s = Field((-110, -96, 60), (110, 100, 872), 3.); s.loft([(0, y, z, a, b) for z, a, b, y in ((866, 13, 13, 12), (840, 22, 20, 8), (806, 40, 32, 2), (770, 66, 46, 0), (640, 58, 44, 0), (460, 62, 50, 4), (300, 66, 56, 6), (190, 50, 42, 8), (120, 26, 22, 12), (75, 10, 9, 16))], 5, mir=False, p=2.0); X, Y, Z = grid(s); th = np.arctan2(X, -Y); s.f = s.f+2.6*np.sin(th*6+np.sin(Z*.026)*3.4)+1.4*np.sin(th*13-Z*.05); s.f = np.maximum(s.f, np.where((Z < 700) & (Z > 420), -8-s.f, -40)*0-40); out.append(('Sumi', s, .16))
    o = []
    for i in range(13):      # 首にまとわり付く墨の筋
        a = i/13*2*np.pi+g.uniform(-.2, .2); z = np.linspace(778, 878+g.uniform(-22, 16), 10); r = np.interp(z, (778, 806, 845, 870, 900), (62, 43, 25, 17, 19+g.uniform(0, 14)))+3*np.sin(z*.09+i); q = a+.9*np.sin(z*.045+i*1.7); o.append(pipe(np.c_[r*np.sin(q)-2, -r*.86*np.cos(q)+6, z], (6, 5.5, 4, 1.2), 5, 13))
    out.append(('Kubi', join(o), None)); o = []
    for i, (a, l, r0, f, k) in enumerate(((0., 2, 10, 0., 1.), (1.1, 4, 6, .5, 1.25), (2.3, 6, 6, 1.0, .8), (3.4, 58, 5, 1.7, 1.7), (4.3, 84, 5, 2.4, 2.0), (5.3, 40, 5, 3.0, 1.6), (.5, 108, 4, 3.8, 2.2), (2.9, 128, 4, 5.0, 2.0))):      # 足元の墨の煙：裾から地面へ、うねって細る
        q = np.linspace(0, 1, 15); z = 250-(250-l)*np.sin(q*np.pi/2*.98)**.9; R = 34*(1-q)+8; m = np.clip(q*1.3, 0, 1)*k; x = R*np.sin(a)+m*24*np.sin(q*5.4+f*.6)-6*q; y = R*np.cos(a)+8+m*16*np.sin(q*4.2+f+1)
        if i < 3: x[-3:] += A([4, 16, 34])*(1, -1, .4)[i]; y[-3:] += A([2, 6, 12])*(-1, .6, 1)[i]; z[-3:] = A([12, 7, 4])+l
        o.append(pipe(np.c_[x, y, z], (r0*1.7, r0*1.9, r0*1.5, r0*1.1, .8), 6, 20))
    out.append(('Kemu', join(o), None))
    # 外套の地：裾は裂けて垂れ、前は開く
    def tear(a, n, lo, hi, seed, p=1.6):
        q = np.random.default_rng(seed); u = (a/(2*np.pi) % 1)*n; i = np.floor(u).astype(int) % n; t = np.abs(u-np.floor(u)-.5)*2; l = q.uniform(*lo, n)[i]; tp = q.uniform(*hi, n+1); j = np.where(u-np.floor(u) < .5, i, (i+1) % n); return l+(tp[j]-l)*t**p
    s = Field((-186, -168, 60), (186, 176, 800), 3.); s.loft([(0, 0, z, a-5, b-5) for z, a, b in BODY], 5, mir=False, p=2.05); X, Y, Z = grid(s); a = np.arctan2(X, -Y); w = np.clip((330-Z)/200, 0, 1); s.f = s.f+w*(9*np.sin(a*9+.6+Z*.012)+5*np.sin(a*19+2)); flow(s, 3., (22, 22, 90), 3, (.12, 0)); s.f = np.maximum(s.f, -(s.f+6.5)); s.f = np.maximum(s.f, (Z-786)*.9)
    hem = tear(a+.1, 17, (70, 140), (180, 262), 5)+tear(a, 47, (0, 0), (0, 26), 6, 2.); s.f = np.maximum(s.f, (hem-Z)*.7); gz = np.interp(Z, (60, 180, 330, 480, 575, 590), (50, 48, 33, 16, 4, -9))+5*np.sin(Z*.09)+3*np.sin(Z*.21); s.f = np.maximum(s.f, np.where(Y < 0, (gz-np.abs(X))*.8, -40.))
    for x, z, w_, l, f in ((74, 236, 8, 26, 1), (-66, 262, 7, 24, 1), (104, 268, 5, 16, 1), (-28, 236, 8, 26, -1), (52, 252, 9, 22, -1), (-92, 214, 6, 18, -1), (6, 222, 26, 44, -1)): s.f = np.maximum(s.f, np.where(Y*f < 0, 5-np.hypot((X-x)*5/w_, (Z-z)*5/l), -30.))
    out.append(('Coat', s, .13)); out.append(('Page', join(pages()), None))
    # 黒板：板・枠・粉受け・ちびた白墨
    c, s_ = np.cos(ROLL), np.sin(ROLL); R = A([[c, 0, -s_], [0, 1, 0], [s_, 0, c]]); at = lambda x, y, z: ITA+R@A([x, y, z], float); W2, H2 = 201, 77; out.append(('Board', box(at(0, 0, 0), (W2-5, 5, H2-5), R), None)); o = []
    for z, l in ((H2-5, W2+4), (-H2+5, W2+5)): o.append(slab([at(q, 0, z) for q in np.linspace(-l, l, 6)], R@A([0, 0, 1.]), 8.5, 9, 1, 2.5))
    for x in (W2-6, -W2+6): o.append(slab([at(x, 0, q) for q in np.linspace(-H2-1, H2+1, 4)], R@A([1., 0, 0]), 8.5, 8, 7, 2.5))
    o.append(box(at(0, 15, -H2+1), (W2-10, 9, 3), R)); out.append(('Waku', join(o), None)); o = [pipe([at(x, 15, -H2+7), at(x+l, 15+q, -H2+7)], (3.4, 3.4), 6, 2) for x, l, q in ((150, 24, 2), (112, 30, -2), (60, 18, 1), (-96, 26, 2))]; o.append(box(at(-140, 15, -H2+9), (13, 6, 5), R)); out.append(('Hakuboku', join(o), None))
    # 腕
    for k, g_ in (('L', 1), ('R', -1)):
        m_ = lambda p: A([g_*p[0], p[1], p[2]], float); sh, el, wr = (m_(J[q]) for q in ('sh', 'el', 'wr')); w, i = [], []; ax = (el-sh)/np.linalg.norm(el-sh)
        w.append(pipe([sh+ax*34, sh+ax*46, sh+ax*110, el-ax*34, el-ax*20, el-ax*8, el-ax*1], (13, 15, 14.5, 15, 20, 21, 12), 9, 15))      # 机の脚
        for a, b in (((186, 38, 582), (198, -20, 362)), ((149, 26, 546), (178, -18, 360))): a, b = m_(a), m_(b); w.append(pipe([a, a+(b-a)*.02, a+(b-a)*.5, b-(b-a)*.03, b], (9, 10.5, 10, 10.5, 9), 8, 7))
        w.append(pipe([m_((152, 27, 528)), m_((187, 32, 540))], (7, 7), 7, 2)); w.append(pipe([m_((172, -8, 405)), m_((196, -8, 405))], (5, 5), 6, 2)); out.append(('Wood'+k, join(w), None))
        i.append(pipe([m_((96, 6, 768)), sh, sh+ax*40, sh+ax*62], (22, 25, 18, 13), 10, 9)); i.append(pipe([el-ax*10, el+A([0, 0, 0]), m_((166, 28, 530))], (13, 17, 9), 8, 5)); i += [coil(sh+ax*20, el-ax*30, 19, 2.2, 0, q, 3.4, 16) for q in (0., 2.6)]+[coil(el, wr+A([0, 0, 18]), 17, 1.7, 0, q, 2.8, 14) for q in (1., 3.9)]
        i.append(pipe([wr+A([0, 0, 24]), wr+A([0, 0, 8]), wr-A([0, 0, 14]), wr-A([0, 0, 30])], (11, 17, 17, 11), 9, 7)); c_, j_ = [], []
        if k == 'L':      # 開いて垂れた手
            for a in (((172, -36, 330), (161, -50, 300), (158, -58, 266)), ((180, -32, 322), (184, -44, 282), (180, -54, 250), (172, -60, 222)), ((190, -26, 320), (198, -34, 276), (196, -44, 238), (188, -52, 206)), ((198, -18, 322), (210, -22, 282), (212, -32, 248), (206, -42, 216)), ((204, -10, 328), (220, -10, 294), (224, -18, 264), (220, -28, 238))): p, q = chalk([A(v, float) for v in a], 6.5); c_ += p; j_ += q; i.append(pipe([wr-A([0, 0, 18]), A(a[0], float)], (8, 5.5), 5, 2))
        else:      # 指し棒を握る手：棒の周りに指を回す
            d_ = (P1-P0)/np.linalg.norm(P1-P0); c0 = P0+d_*((290-350)/d_[2]); u = np.cross(d_, [1., 0, 0]); u /= np.linalg.norm(u); u = u if u[1] < 0 else -u; v = np.cross(d_, u); v = v if v[0] < 0 else -v; ring = lambda q, a, r: c0+d_*q+r*(np.cos(a)*u+np.sin(a)*v)      # u 前, v 外
            for q, r in ((-20, 15), (-6, 15.5), (8, 15), (21, 14)): p, y = chalk([ring(q-6, a, r_) for a, r_ in ((2.45, 25), (1.25, 21), (.0, r+1), (-1.15, r))], 7.0); c_ += p; j_ += y; i.append(pipe([wr-A([0, 0, 12]), ring(q-6, 2.45, 25)], (8, 5.5), 5, 2))
            p, y = chalk([ring(-30, 3.6, 25), ring(-22, 4.5, 19), ring(-6, 5.4, 16)], 7.2); c_ += p; j_ += y; i.append(pipe([wr-A([0, 0, 8]), ring(-30, 3.6, 25)], (8, 5.5), 5, 2)); out.append(('Sashi', pipe([P0, P0+d_*3, P0+(P1-P0)*.5, P1-d_*4, P1], (5, 6.6, 5.6, 4.2, 2.6), 8, 7), None))
        out.append(('Chalk'+k, join(c_), None)); out.append(('Ink'+k, join(i+j_), None))
    # 鐘と縄
    out.append(('Bell', join([spin([(.1, 50), (9, 49), (18, 45), (23, 38), (25, 22), (28, 2), (34, -18), (42, -30), (47, -38), (46, -43), (41, -40), (32, -20), (22, 10), (.1, 30)], 22, BELL), spin([(5, 62), (8, 58), (8, 50), (.1, 48)], 10, BELL)]), None)); out.append(('Zetsu', join([spin([(.1, -37), (6, -39), (8.5, -46), (6, -53), (.1, -55)], 10, BELL), pipe([BELL+[0, 0, 20], BELL-[0, 0, 40]], 2.5, 5, 2)]), None))
    o = []; b = BELL+[0, 0, 58]
    for g_ in (1, -1): o.append(pipe([b+[g_*2, 2, 0], b+[g_*8, 0, 14], (3+g_*20, -92, 748), (g_*38, -62, 796), (g_*50, -26, 830), (g_*44, 22, 842), (g_*20, 44, 846), (0, 47, 847)], 5.2, 6, 30))
    o.append(spin([(3, 26), (9, 20), (11, 10), (9, 2), (4, -3)], 9, b)); o.append(pipe([b+[10*np.sin(q), 2, 8*np.cos(q)-2] for q in np.linspace(0, 2*np.pi, 11)], 3.4, 5, 14)); out.append(('Rope', join(o), None))
    return out
