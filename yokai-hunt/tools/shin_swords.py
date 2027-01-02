"""百灯の塔の、伝説の刀4本。swords.py から呼ばれる（python tools/swords.py namidaame …）。設計図 art/raw/<名>_sword.jpg（上＝抜いた姿、下＝納めた姿）
部品：Blade＝抜いた姿の全部（目覚めた飾りも）、Hilt＝納めた時の柄と鍔（目覚めていない形）、Sheath＝鞘（刃の先の形まで含む）。
動く部品は別に分ける：Taiko（太鼓の輪）, IwaA〜（浮く岩）, HaneU/D（羽）, AbaU/D（あばら）, Wa（車輪）, Cho（提灯）。
花びら・稲妻・炎は形にしない。ゲームではエフェクト（client/Shinken）が出す。絵にだけ要る分は Hair に入れる（glb には書き出さない）。
寸法は設計図の画素 × u"""
from swords import *
u = .0013
ip = lambda q: (lambda a: np.interp(a, *zip(*q)))
def to(s, name): s.parts.setdefault(name, []); s.to = name
def kotsu(s, P, r, cell='hone', n=8, m=12):      # 骨：両端が太く、真ん中がくびれた一本
    P = np.array(smo(P, 6), float); q = np.linspace(0, len(P)-1, m); P = [P[int(i)]*(1-i%1)+P[min(len(P)-1, int(i)+1)]*(i%1) for i in q]; s.tube([tuple(p) for p in P], lambda q: r*(.72+.62*abs(2*q-1)**2.6)*(.55 if q < .01 or q > .99 else 1), cell, n, bend=False)
class Zu:      # 設計図の上の絵・下の絵の座標を、刀の座標へ
    def __init__(s, a0, ax): s.a0, s.ax = a0, ax
    X = lambda s, b: (b-s.ax)*u
    Z = lambda s, a: (a-s.a0)*u
    def p(s, a, b, y=0.): return (s.X(b), y, s.Z(a))
def smo(L, n=8): L = [np.array(q, float) for q in L]; L = [L[0]]+L+[L[-1]]; o = [.5*(2*b+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(-a+3*b-3*c+e)*t**3) for a, b, c, e in zip(L, L[1:], L[2:], L[3:]) for t in np.linspace(0, 1, n, endpoint=False)]; return [tuple(q) for q in o]+[tuple(L[-2])]
def both(s, f):      # 抜いた姿と、納めた姿の両方に付く部品
    for k in ('Blade', 'Hilt'): s.to = k; f()
    s.to = 'Blade'
def mask(PL, sc=3, W=1024, H=576):
    k = np.zeros((H*sc, W*sc), np.uint8); cv2.fillPoly(k, [(np.array(PL, float)*sc*8).astype(np.int32)], 1, cv2.LINE_8, 3); return (cv2.GaussianBlur(k*255, (0, 0), 1.6) > 127).astype(np.uint8)
def ita(s, zu, PL, box, thick, cell, step=14, inset=1.6, sc=3):      # 刃：輪郭のままの板。thick(a, b): 半分の厚み。box: 質感の範囲
    x0, x1, y0, y1 = box; k = mask(PL, sc); return kiri(s, k, lambda a, b, h=0: (zu.X(b/sc), zu.Z(a/sc)), lambda a, b: ((b/sc-y0)/(y1-y0), (a/sc-x0)/(x1-x0)), lambda a, b: thick(a/sc, b/sc), cell, step*sc, .9, inset*sc, fine=True)
def px(box, h=256, w=1024): x0, x1, y0, y1 = box; return np.meshgrid(np.linspace(x0, x1, w), np.linspace(y0, y1, h))
L_ = lambda a, b, w: 1/(1+np.exp(-np.clip((a-b)/w, -60, 60)))
g1 = lambda v, c, w: np.exp(-((v-c)/w)**2)
def saya(s, zu, top, bot, hb, a0, a1, cell, box, tip=0., e=.62, m=17, y_in=None, N=46, extra=()):      # 鞘：絵の輪郭のまま、断面は小判形。両側に同じ絵
    x0, x1, y0, y1 = box; s.to = 'Sheath'; AL = sorted({*np.linspace(a0, a1, N), *extra}); R_ = []; tt = [2*PI*i/(2*m) for i in range(2*m)]; pw = lambda q, k: math.copysign(abs(q)**k, q)
    for a in AL:
        t, b = float(top(a)), float(bot(a)); c, h = (t+b)/2, max((b-t)/2, .4); w = float(hb(a)); R_.append([(zu.X(c-h*pw(math.cos(q), .86)), w*pw(math.sin(q), e), zu.Z(a)) for q in tt])
    n = 2*m; V = [p for r in R_ for p in r]; F, UV = [], []; U = lambda p, a: ((p[0]/u+zu.ax-y0)/(y1-y0), (a-x0)/(x1-x0))
    for j in range(len(AL)-1):
        for i in range(n): k = (i+1) % n; I = ((j, i), (j, k), (j+1, k), (j+1, i)); F.append(tuple(q*n+r for q, r in I)); UV.append([U(R_[q][r], AL[q]) for q, r in I])
    for j, a in ((0, AL[0]), (len(AL)-1, AL[-1])): F.append(tuple(j*n+i for i in (range(n) if j else reversed(range(n))))); UV.append([(.5, (a-x0)/(x1-x0))]*n)
    s.add(V, F, UV, cell, False); s.E = zu.Z(a1)
    def hug(a, b): t, q = float(top(a)), float(bot(a)); c, h = (t+q)/2, max((q-t)/2, .4); k = min(1., abs((b-c)/h))**(1/.86); return float(hb(a))*max(0., 1-k*k)**(e/2)
    return hug
def hari(s, zu, hug, PL, cell, lift=.0018, holes=(), step=6, sc=3, uvb=None, tl=5):      # 鞘や鍔に沿わせて貼る、金物の板
    k = mask(PL, sc)
    for h in holes: k[mask(h, sc) > 0] = 0
    d = cv2.distanceTransform(k, cv2.DIST_L2, 5)/sc; A_ = np.array(PL); x0, y0 = A_.min(0)-1; x1, y1 = A_.max(0)+1; x0, x1, y0, y1 = uvb or (x0, x1, y0, y1)
    for sd in (1, -1):
        o = kiri(s, k, lambda a, b, h=0: (zu.X(b/sc), zu.Z(a/sc)), lambda a, b: ((b/sc-y0)/(y1-y0), (a/sc-x0)/(x1-x0)), lambda a, b: lift*min(1, (float(d[int(b), int(a)])/tl)**.6), cell, step*sc, .9, 1.2*sc)
        for v in o.data.vertices: a = v.co.z/u+zu.a0; b = v.co.x/u+zu.ax; v.co.y = v.co.y+sd*(hug(a, b)+.0005)
def happa(s, p, d, ln, w, N, cell, th=.0012, curl=.25, k=5, yoko=0.):      # 花びら・火の舌：根元の三割で太り、先は細く流れる一枚。yoko: 横へなびく量
    p, d, N = (np.array(q, float) for q in (p, d, N)); d /= np.linalg.norm(d); c = np.cross(N, d); c /= np.linalg.norm(c); N = np.cross(d, c); V, F, UV = [], [], []; pw = ip([(0, .10), (.16, .74), (.34, 1), (.55, .78), (.78, .36), (1, .02)])
    for i in range(k+1):
        q = i/k; h = w/2*float(pw(q)); o = p+d*ln*q+N*curl*ln*q*q+c*yoko*ln*(q*q*1.5-.5*q); t = N*th*(1-.8*q); V += [tuple(o-c*h+N*h*.5), tuple(o-t), tuple(o+c*h+N*h*.5)]
    for i in range(k):
        for a, b, x, y in ((0, 1, 0, .5), (1, 2, .5, 1)): F.append((i*3+a, i*3+b, i*3+3+b, i*3+3+a)); UV.append([(x, i/k), (y, i/k), (y, (i+1)/k), (x, (i+1)/k)])
    n = len(V); M = [tuple(np.array(q)+N*.0005) for q in V]; F += [tuple(n+i for i in reversed(f)) for f in F]; UV += [list(reversed(f)) for f in UV]; return s.add(V+M, F, UV, cell, False)
def himo(s, P, r, cell, n=8): s.tube(smo(P), r, cell, n, bend=False)
def nuno(s, P, w, cell, N=(0, 1, 0), th=.0007, sake=False):      # ほつれた布の帯。w(q): 幅
    P = [np.array(q, float) for q in smo(P, 7)]; m = len(P); N = np.array(N, float); rr = []
    for i, p in enumerate(P):
        d = P[min(i+1, m-1)]-P[max(i-1, 0)]; d /= np.linalg.norm(d); c = np.cross(N, d); c /= np.linalg.norm(c)+1e-9; M = np.cross(d, c); q = i/(m-1); k = w(q)/2; f = .0016*math.sin(q*9); rr.append([tuple(p+c*x*k+M*(y*th+f*x)) for x, y in ((1, 1), (.3, 1.4), (-.3, .8), (-1, 1), (-1, -1), (-.3, -1.2), (.3, -.6), (1, -1))])
    s.sweep(rr, cell, bend=False)
met = lambda lo, hi, r=.34, m=.88: (lambda a, b: (mix(C(lo)[None, None]*(.8+.4*b[..., None]), C(hi)[None, None]*(.85+.3*b[..., None]), np.clip((a-.3)*1.8, 0, 1)), a*.4+b*.4, r+.16*b, m+0*a))(noise(256, 256, 5, 5, 4), noise(256, 256, 26, 26, 3))
def horimono(lo, hi, seed=0, n=5, r=.34):      # 唐草を彫った金物
    c, h, ro, m = met(lo, hi, r); rg = np.random.default_rng(seed); P = []
    for i in range(n):
        x, y = rg.uniform(.15, .85, 2); sg = rg.choice((-1, 1)); P.append([(x+.16*q*math.cos(sg*t+i), y+.16*q*math.sin(sg*t+i)) for t, q in ((j*.35, 1-j/24) for j in range(24))]); P.append([(x+.16*math.cos(i)+.05*j*math.cos(i+1.2), y+.16*math.sin(i)+.05*j*math.sin(i+1.2)) for j in range(5)])
    l = lines(256, 256, P, 3.4); ao = cv2.GaussianBlur(l, (0, 0), 5); return mix(c*(1-.55*np.clip(ao*2-l, 0, 1))[..., None], C(hi)[None, None]*1.25, l*.85).astype(np.float32), h*.3+l, ro-.08*l, m
def shiage(box, c, H, rough, metal): return (np.clip(c, 0, 1).astype(np.float32), H, rough, metal)
def tsuka(s, ito, core, HL, slope, a0=.0190, b0=.0142, turns=10, hw=.0072, z0=-.026):      # 柄。slope: 柄頭が棟の側へ反る量（1mあたり）
    s.curve = lambda z: slope*z*(1+.9*max(0, -z)) if z < 0 else 0.
    both(s, lambda: (s.grip(core, HL, a0, b0), s.ito(ito, turns, hw, True, 1.25, z0, -HL+.012)))
def hako(s, f, box, k):      # 設計図から、鞘の絵を切り出す（縦=厚みの向き、横=長さ）。明るさを持ち上げ、まわりは延ばす
    I = cv2.imread(f'{ROOT}/art/raw/{f}.jpg')[..., ::-1].astype(np.float32)/255; x0, x1, y0, y1 = box; B = bleed(I, k)[y0:y1, x0:x1]; return np.clip(cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC), 0, 1)

def namidaame():      # 涙雨。大鎌のような三日月の鍔、羽、赤い樋。雨と紅の花びら
    s = Sword(0., .84); s.parts['Hilt'] = []; U, D = Zu(346, 196), Zu(330, 444); rg = np.random.default_rng(8)
    s.tex('ito', 0, t_ito('8a1f27')); s.tex('same', 1, t_same('6f7268', '2c2e2c')); s.tex('gin', 2, met('6a6e78', 'd2d6de', .26)); s.tex('hori', 3, horimono('43464f', 'b4b9c4', 4, 9)); s.tex('hane', 4, t_feather(256, 256, '1b1b20', ('2b2d36', '33313c', '26272e'), '6b6e78')); s.tex('hana', 5, hana_tex('c4101a', 'ff6a50')); s.tex('nuno', 6, flat(256, 256, '8d2029', .85, g=.22)); s.tex('aka', 7, (np.ones((256, 256, 3), np.float32)*C('ff3a2a'), np.zeros((256, 256)), np.full((256, 256), .3), np.zeros((256, 256))))
    # 刃
    TP = [(376, 173), (420, 171.5), (560, 170.5), (680, 166.5), (760, 159.5), (860, 138), (920, 113.5), (960, 92), (987, 74)]; BT = [(987, 74), (975, 101), (960, 124.5), (940, 146), (920, 165), (900, 182), (860, 204), (800, 221.5), (740, 231.5), (660, 237), (580, 239), (500, 239.5), (470, 242), (452, 246), (438, 249), (433, 239), (424, 230), (410, 227), (376, 228)]
    box = (370, 992, 66, 256); x, y = px(box); tp, bt = ip(TP), ip([(370, 228), (410, 227), (424, 230), (433, 239), (438, 248)]+[q for q in BT[::-1] if q[0] > 440]); t_, b_ = tp(x), bt(x); ns = noise(256, 1024, 30, 6, 3)[..., None]; dz = lambda c_: C(c_)[None, None]*(.90+.20*ns)
    hi_ = ip([(370, 196), (500, 198), (600, 197), (700, 192), (760, 186), (800, 179.5), (840, 167), (870, 150)])(x); mu = ip([(370, 186), (600, 181), (700, 179), (780, 172), (863, 152), (945, 108), (987, 74)])(x)      # 樋の芯、棟の稜線
    hm = b_-(ip([(440, 11), (500, 14), (640, 14), (760, 15), (880, 21), (930, 26), (970, 16), (987, 2)])(x)+3.2*np.sin(x/15+1.3*np.sin(x/37))+1.2*np.sin(x/6.1))      # 刃文
    c = mix(dz('5d6068'), dz('2a2b31'), L_(y, mu, .6)); c = mix(c, dz('1b1c21'), g1(y, hi_, 13)*.8*(x < 850)); c = mix(c, dz('aeb3bb'), L_(y, hm, 1.1)); c = mix(c, C('eef2f6')[None, None], np.clip(g1(y, hm, 1.3)*.55+L_(y, b_-4.5, .8)*.85, 0, 1)*(x > 436)); c = mix(c, C('d6dae0')[None, None], np.clip(g1(y, mu, 1.0)*.8+g1(y, t_, 1.4)*.75, 0, 1))
    gw = np.clip((846-x)/60, 0, 1)*3.6+.4; core = np.exp(-((y-hi_)/gw)**4)*(x < 852); c = mix(c, C('0d0d10')[None, None], np.exp(-((y-hi_)/(gw+2.2))**6)*(x < 858)*.9); c = mix(c, C('ff2c22')[None, None], core); c = mix(c, C('ffd2b0')[None, None], np.exp(-((y-hi_)/(gw*.45))**2)*(x < 846)*.9); s.hot = np.clip(core+.25*g1(y, hi_, 11)*(x < 850), 0, 1)
    H = .25*ns[..., 0]-1.4*np.exp(-((y-hi_)/(gw+1.5))**4)*(x < 850); s.tex('blade', 'blade', shiage(box, c, H, .22+.10*ns[..., 0], np.clip(.86-core, 0, 1)))
    th = lambda a, b: max(.0006, .0052*min(1, ((float(bt(a))-b)/(float(bt(a))-float(tp(a))+1e-6)*2.1+.04))*(1-.5*max(0, (a-820)/170))*(.72 if b < float(ip([(370, 186), (600, 181), (700, 179), (780, 172), (863, 152), (945, 108), (987, 74)])(a))-4 else 1))
    ita(s, U, TP+BT[1:], box, th, 'blade')
    # はばき：唐草の金物と、赤い菱の石
    tsuba_hug = lambda a, b: .0098*math.sqrt(max(0, 1-((b-196)/40)**2))+.0012
    for zu, k in ((U, 'Blade'), (D, 'Hilt')):
        s.to = k; dy = zu.ax-196; da = zu.a0-346; PL = [(a+da, b+dy) for a, b in ((348, 166), (366, 158.5), (386, 162), (386, 168), (379, 175), (383, 183), (395, 191), (424, 197), (395, 203), (384, 211), (379, 218), (386, 226), (386, 232), (366, 234), (348, 228))]
        s.sweep([s.oval(r1, r2, z) for r1, r2, z in ((.046, .0100, .004), (.048, .0118, .008), (.046, .0120, .026), (.040, .0112, .034), (.034, .0080, .040))], 'hori', bend=False); hari(s, Zu(346+da, 196+dy), lambda a, b: tsuba_hug(a, b-dy), PL, 'hori', .0026)
        for sd in (1, -1): s.sweep([[zu.p(385+da+17*q*math.cos(t), 196.5+dy+8.5*q*math.sin(t), sd*(.0118+h)) for t in (PI/2*i for i in range(4))] for q, h in ((1, -.002), (1, .0012), (.45, .0034), (.05, .0036))], 'aka', smooth=False, bend=False)
    # 鍔：銀の輪と、三日月の刃
    def wa(zu, w=.0038): s.sweep([s.oval(a, b, z, 44) for a, b, z in ((.022, .017, -w), (.0725, .0400, -w), (.0752, .0420, -w*.4), (.0752, .0420, w*.4), (.0725, .0400, w), (.064, .0345, w), (.061, .0320, w*.5), (.022, .017, w*.5))], 'gin', bend=False)
    both(s, lambda: wa(U))
    wd = lambda q: .0250*math.sin(PI*min(1, q*.86+.14))**.75+.0012
    for sg, P in ((1, [(352, 176), (353, 138), (372, 96), (408, 78), (452, 72)]), (1, [(352, 214), (353, 256), (372, 296), (404, 316), (446, 321)])): sickle(s, [U.p(*q) for q in P], wd, .0095, 'gin', (0, 1, 0), 30, False)
    s.to = 'Hilt'
    for P in ([(334, 424), (338, 394), (366, 364), (412, 358), (449, 398)], [(334, 464), (338, 494), (366, 526), (412, 532), (447, 498)]): sickle(s, [D.p(*q) for q in P], wd, .0095, 'gin', (0, 1, 0), 30, False)
    s.to = 'Blade'
    # 羽：抜いた時だけ、鍔の後ろから左右へ開く
    FE = [((338, 168), (312, 37), 15), ((334, 168), (284, 43), 15), ((330, 170), (267, 70), 14), ((326, 172), (262, 99), 13), ((326, 174), (266, 125), 12), ((326, 176), (274, 145), 11), ((340, 168), (338, 94), 12), ((336, 170), (323, 98), 13), ((332, 172), (306, 108), 13), ((330, 174), (307, 140), 12), ((342, 170), (344, 120), 10), ((336, 172), (318, 128), 12), ((330, 176), (288, 161), 10)]
    for (a, b), (a2, b2), w in FE:
        for sg in (1, -1):
            to(s, 'HaneU' if sg > 0 else 'HaneD')
            for y_ in (.0060, -.0060) if w < 13 else (0.0,):
                p0, p1 = np.array(U.p(a, 196+sg*(b-196))), np.array(U.p(a2, 196+sg*(b2-196))); d = p1-p0; vane(s, p0, (d[0], rg.uniform(-.05, .05)+y_*1.5, d[2]), np.linalg.norm(d), w*u*1.75, 'hane', y_+rg.uniform(-.0015, .0015), .0013, .10*(-sg), 7, .25)
    # 花びら：絵だけ
    to(s, 'Hair')
    for i in range(104):
        q = rg.random()**.9; a = 392+q*440; bt0 = float(tp(a)); low = rg.random() < .22*(a < 520); b = 204+rg.uniform(0, 12) if low else bt0+rg.uniform(-3, 7 if a > 500 else 20); fl = math.exp(-((a-770)/90)**2); ln = .019+.020*rg.random()+.022*fl*rg.random(); sd = rg.choice((-1, 1)); d = (rg.uniform(.18, .55) if low else -rg.uniform(.15, .60+.6*fl), sd*rg.uniform(.02, .30), 1); happa(s, U.p(a, b, sd*.0050), d, ln, ln*rg.uniform(.30, .46), (rg.uniform(-.3, .3), sd, rg.uniform(-.2, .2)), 'hana', .0012, rg.uniform(.05, .4), 4, rg.uniform(-.35, .35))
    for a, b, q in ((604, 130, 1.3), (686, 128, 1.2), (700, 92, .7), (812, 82, .8), (836, 106, 1.4), (892, 70, 1.3), (925, 78, 1.1), (900, 118, 1.2), (648, 236, 1.1), (725, 232, 1.5), (775, 226, 1.6), (828, 216, 1.3), (882, 190, 1.5), (880, 234, 1.1), (925, 194, 1.0), (952, 164, .8), (820, 248, 1.0)): up_ = b < 150; happa(s, U.p(a-9, b+(8 if up_ else -6), rg.uniform(-.02, .02)), (-.9 if up_ else .5, rg.uniform(-.3, .3), 1), .030*q, .0115*q, (rg.uniform(-.3, .3), 1, rg.uniform(-.3, .3)), 'hana', .0012, .3, 5, rg.choice((-.5, .5)))
    for a, h, yk in ((575, 17, .5), (640, 24, .6), (716, 26, -.5), (752, 48, .75), (772, 38, -.55), (800, 24, .5), (842, 40, .6), (868, 26, -.5)):      # 立ちのぼる、紅の火の舌
        for sd in (-1, 1): happa(s, U.p(a-8, float(tp(a))+4, sd*.003), (-1, sd*.10, .75), h*u*1.35, 15*u, (0, sd, 0), 'hana', .0016, .10, 6, yk*sd*-1)
    s.to = 'Blade'
    # 柄
    HL = .300; tsuka(s, 'ito', 'same', HL, .052); e_ = lambda z0, z1, cell, k_=1.: s.sweep([s.oval(a*k_, b*k_, z) for a, b, z in ((.0205, .0155, z0), (.0262, .0200, z0+.0015), (.0272, .0210, z0+.005), (.0255, .0195, (z0+z1)/2), (.0272, .0210, z1-.005), (.0262, .0200, z1-.0015), (.0205, .0155, z1))], cell)
    def eh():
        e_(-.034, -.004, 'hori'); [nail(s, 0, sd*.0150, -.062, 0, sd, .0036, 'gin') for sd in (1, -1)]; cu = s.curve(-HL)
        s.sweep([s.oval(a, b, z) for a, b, z in ((.0190, .0150, -HL+.014), (.0232, .0185, -HL+.012), (.0236, .0188, -HL+.002), (.0225, .0178, -HL-.004), (.0160, .0120, -HL-.006))], 'hori')
        P = [(cu+.016, 0, -HL), (cu+.018, 0, -HL-.018), (cu+.010, 0, -HL-.036), (cu-.006, 0, -HL-.042), (cu-.018, 0, -HL-.028), (cu-.019, 0, -HL)]; s.tube(smo(P), lambda q: .0078+.0035*math.sin(PI*q), 'gin', 10, 1.25, False)
        bz, bx = -HL-.056, cu+.033; s.tube([(cu+.010+.0085*math.sin(t), .006*math.cos(t), -HL-.036-.012*math.cos(t)*.4+.001*t) for t in np.linspace(0, 2*PI, 18)], .0018, 'gin', 6, bend=False); himo(s, [(cu+.010, 0, -HL-.034), (cu+.018, .003, -HL-.046), (bx-.018, 0, bz)], .0019, 'gin', 6)
        ball(s, (bx, 0, bz), .0215, 'gin', 18); s.sweep([[(bx+h, (.0220+q)*math.cos(t), bz+(.0220+q)*math.sin(t)) for t in (2*PI*i/28 for i in range(28))] for h, q in ((-.0016, -.002), (-.0016, .0008), (.0016, .0008), (.0016, -.002))], 'hori', bend=False)
        for sd in (1, -1): s.tube([(bx+.004, sd*.0213, bz), (bx+.016, sd*.0150, bz)], .0016, 'same', 6, bend=False); ball(s, (bx+.006, sd*.0200, bz), .0034, 'same', 8, (1, .5, 1))
        for y_ in (.018, -.018): himo(s, [(cu-.004, y_*.9, -HL+.022), (cu+.006, y_, -HL+.006), (cu+.018, y_*.8, -HL-.004)], .0052, 'nuno')
        ball(s, (cu+.026, 0, -HL-.002), .0105, 'nuno', 10, (1, 1.1, .9))
        nuno(s, [(cu+.028, .004, -HL), (cu+.050, .008, -HL+.012), (cu+.078, .004, -HL+.040), (cu+.086, -.004, -HL+.078), (cu+.084, .002, -HL+.115), (cu+.100, .006, -HL+.145)], lambda q: .0185*(1.05-.35*q) if q < .97 else .002, 'nuno'); nuno(s, [(cu+.028, -.004, -HL), (cu+.062, -.008, -HL+.004), (cu+.098, -.006, -HL+.022), (cu+.112, .004, -HL+.060), (cu+.112, 0, -HL+.095), (cu+.132, -.004, -HL+.135)], lambda q: .0225*(1.05-.3*q) if q < .97 else .002, 'nuno')
    both(s, eh)
    # 鞘：黒の蝋色に、雨と紅の牡丹。絵は設計図のまま
    T_ = ip([(338, 402), (366, 403), (380, 405.5), (440, 410), (520, 411.5), (620, 409.5), (700, 404), (780, 395), (860, 379), (900, 365), (940, 349), (980, 332)]); B_ = ip([(338, 486), (366, 485), (440, 486), (540, 487), (640, 484), (720, 478), (800, 467), (870, 449), (900, 437), (930, 419), (950, 401), (968, 374), (980, 334)]); hb = ip([(338, .0190), (366, .0200), (420, .0185), (860, .0165), (940, .0120), (970, .0060), (980, .0008)])
    sb = (336, 984, 328, 492); k = np.zeros((576, 1024), np.uint8); aa = np.linspace(338, 980, 200); cv2.fillPoly(k, [np.array([(a, T_(a)+2.5) for a in aa]+[(a, B_(a)-2.5) for a in aa[::-1]], np.int32)], 1); c = hako(s, 'namidaame_sword', sb, k); l = c.mean(-1); x, y = px(sb); gi = np.clip(L_(ip([(328, 366), (400, 366), (444, 420), (486, 366), (492, 366)])(y), x, 1)+(x > 880)*np.clip((l-.30)*6, 0, 1), 0, 1); s.tex('saya', 'saya', (np.clip(c*1.25, 0, 1), cv2.GaussianBlur(l, (0, 0), .8)*1.6, .16+.14*gi, gi*.85))
    hug = saya(s, D, T_, B_, hb, 338, 980, 'saya', sb, extra=(960, 972, 977)); KG = [(344, 404), (352, 401), (369, 402), (367, 412), (371, 424), (381, 428), (383, 419), (393, 424), (398, 434), (414, 444), (398, 456), (391, 468), (383, 468), (382, 458), (371, 462), (367, 473), (369, 484), (352, 487), (344, 483)]; hari(s, D, hug, KG, 'saya', .0030, uvb=sb)
    TI = [(878, 372), (930, 352), (980, 332), (976, 352), (962, 385), (944, 410), (925, 424), (900, 438), (874, 448), (880, 430), (893, 420), (896, 408), (904, 400), (908, 407), (920, 408), (926, 398), (924, 389), (934, 389), (941, 377), (940, 368), (929, 364), (916, 369), (913, 375), (917, 381), (904, 381), (897, 377)]; hari(s, D, hug, TI, 'saya', .0026, uvb=sb, step=5); s.to = 'Blade'; return s
def hana_tex(a, b): y, x = yx(256, 256); v = np.abs(y/256-.5)*2; n = noise(256, 256, 12, 4, 4); c = mix(C(a)[None, None], C(b)[None, None], np.clip(.15+.75*(x/256)*n+.5*v**6, 0, 1)); return c*(1-.4*np.exp(-(v/.06)**2))[..., None], n*.4, .35+.2*n, n*0

def inazuma(rg, p, q, n=7, amp=.18):      # 稲妻の折れ線
    p, q = np.array(p, float), np.array(q, float); L = np.linalg.norm(q-p); P = [p+(q-p)*i/n+(rg.normal(0, amp*L/2.2, 3) if 0 < i < n else 0) for i in range(n+1)]; return [tuple(a) for a in P]
def fusa(s, P, rad, n, w, cell, rg, sp=.9, end=.9):      # 毛の房：曲線 P に沿って流れる、平たい毛束の集まり。rad(q): 房の太さ
    P = np.array(smo(P, 5), float); m = len(P); T_ = np.gradient(P, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True); A_ = np.cross(T_, (0, 1., 0)); A_ /= np.linalg.norm(A_, axis=1, keepdims=True); B_ = np.cross(T_, A_); ix = np.linspace(0, m-1, 9)
    for i in range(n):
        t, q0, ln = rg.uniform(0, 2*PI), rg.random()**1.3*.55, rg.uniform(.38, .62); r_ = math.sqrt(rg.random()); fl = rg.uniform(.2, 1.)*sp; V, F, UV = [], [], []; k = 7; ph = rg.uniform(0, 6); v0 = rg.random()*.8
        for j in range(k+1):
            e = j/k; z = min(1, q0+e*ln)*(m-1); a = int(min(m-2, z)); f = z-a; pos = lambda M: M[a]*(1-f)+M[a+1]*f; R_ = float(rad(min(1, q0+e*ln)))*r_*(1+fl*e**2.2)+.0008; c, d, b = pos(A_), pos(T_), pos(B_); o = pos(P)+(c*math.cos(t)+b*math.sin(t))*R_+(c*math.sin(ph+e*5)+b*math.cos(ph+e*4))*.0022; h = w*(.35+1.3*e)*(1-e)**.75 if e > .3 else w*.74; h = max(h, .0002); sd = -c*math.sin(t)+b*math.cos(t); N = c*math.cos(t)+b*math.sin(t); V += [tuple(o-sd*h), tuple(o+N*h*.5), tuple(o+sd*h)]
        for j in range(k):
            for a, b in ((0, 1), (1, 2), (2, 0)): F.append((j*3+a, j*3+b, j*3+3+b, j*3+3+a)); UV.append([(v0+a*.06, j/k), (v0+b*.06, j/k), (v0+b*.06, (j+1)/k), (v0+a*.06, (j+1)/k)])
        s.add(V, F, UV, cell, False)
def taiko(s, c, ax, r, L, n=18):      # 太鼓：胴は樽形、両端は鋲で留めた皮。ax: 向き
    c, ax = np.array(c, float), np.array(ax, float); ax /= np.linalg.norm(ax); a = np.cross(ax, (.3, .9, .1)); a /= np.linalg.norm(a); b = np.cross(ax, a); R_ = lambda q, h: [tuple(c+(a*math.cos(t)+b*math.sin(t))*r*q+ax*L*h) for t in (2*PI*i/n for i in range(n))]
    s.sweep([R_(q, h) for q, h in ((.90, -.5), (1.0, -.47), (1.04, -.30), (1.10, -.24), (1.14, 0), (1.10, .24), (1.04, .30), (1.0, .47), (.90, .5))], 'do', cap=False, bend=False, v=(.0, .76))
    for g in (-1, 1): s.sweep([R_(q, g*h) for q, h in ((.92, .50), (.86, .525), (.5, .545), (.02, .55))], 'do', cap=False, bend=False, v=(.82, .98))
def t_do():      # 太鼓の胴（横 0〜.76）と、皮（.8〜1）
    y, x = yx(256, 256); x, y = x/256, y/256; n, n2 = noise(256, 256, 3, 20, 4), noise(256, 256, 30, 30, 3); c = mix(C('4a2018')[None, None], C('7c3c2c')[None, None], n)*(.8+.35*n2[..., None]); ring = np.clip(L_(.20, x, .004)+L_(x, .56, .004)*L_(.77, x, .004), 0, 1); c = mix(c, C('d8bd93')[None, None]*(.85+.25*n2[..., None]), ring); H = ring*.6+n2*.2; M = np.zeros((256, 256))
    for cx in (.15, .61): d = np.hypot((x-cx)*2.2, ((y*9) % 1-.5)/2.6); b = np.clip(1-d/.10, 0, 1)**.5; c = mix(c, C('b28a4c')[None, None], (d < .1).astype(float)); c = c*(1-.5*((d >= .1) & (d < .135)))[..., None]; H += b*1.2; M += d < .1
    d = np.hypot((x-.38)*1.5, ((y*2) % 1-.5)*.9); q = (d < .15) & (d > .115) | (d < .10) & (np.sin(np.arctan2(((y*2) % 1-.5)*.9, (x-.38)*1.5)*6) > .1); c = mix(c, C('c19a58')[None, None], q.astype(float)); H += q*1.; M += q; k = x > .79; c[k] = (C('ecdcc0')*(.86+.18*n2[..., None])*(1-.25*np.clip((.86-x)/.07, 0, 1))[..., None])[k]; H[k] = n2[k]*.15; M[k] = 0; return c.astype(np.float32), H, .5-.15*np.clip(M, 0, 1), np.clip(M, 0, 1)*.85
def kaminari():      # 神鳴。逆立つ三つの牙の刃に、稲妻の樋。八つの雷太鼓が輪になって浮く
    s = Sword(0., .86); s.parts['Hilt'] = []; U, D = Zu(327, 191), Zu(327, 455); rg = np.random.default_rng(6); s.glow = {'den': 1.}
    s.tex('ito', 0, t_ito('e2ddd0')); s.tex('same', 1, t_same('3a4150', '12151c')); s.tex('kin', 2, horimono('6b4a25', 'c39a5a', 2, 7)); s.tex('hori', 3, horimono('2c2f36', '868c98', 5, 9)); s.tex('ke', 4, t_fur(256, 256, 'f2efe8', '8b8983')); s.tex('do', 5, t_do()); s.tex('den', 6, (np.ones((256, 256, 3), np.float32)*C('cfe6ff'), np.zeros((256, 256)), np.full((256, 256), .3), np.zeros((256, 256)))); s.tex('himo', 7, t_rope(256, 256, '7c3a32'))
    BK = [(345, 160), (440, 160), (500, 155), (535, 146), (553, 140.5), (547, 150), (544.5, 158), (549, 163.5), (600, 161), (640, 151), (664, 142), (657, 152), (655, 159), (660, 164), (700, 161), (745, 151), (770, 144), (764.5, 153), (764, 159.5), (775, 164.5), (810, 168.5), (850, 169), (900, 165), (940, 157), (970, 148), (988, 142)]; BT = [(988, 142), (975, 157), (955, 171.5), (935, 185), (900, 202), (870, 214), (830, 223), (780, 229), (720, 232), (660, 232), (560, 229), (500, 227), (445, 231), (420, 238), (415, 228), (405, 221), (385, 218), (345, 218)]
    box = (340, 992, 134, 246); x, y = px(box); se = ip([(340, 160), (440, 160), (500, 157), (553, 153), (600, 162), (664, 153), (700, 162), (770, 154), (800, 168), (850, 169), (900, 165), (940, 157), (988, 142)]); bt = ip([q for q in BT[::-1] if q[0] not in (415, 405)]); rg_ = ip([(340, 201), (760, 201), (880, 183), (940, 163), (988, 142)]); ns = noise(256, 1024, 26, 7, 4)[..., None]; dz = lambda c_: C(c_)[None, None]*(.88+.24*ns)
    hm = bt(x)-(ip([(340, 8), (440, 9), (700, 15), (780, 16), (860, 20), (920, 20), (960, 11), (988, 1)])(x)+2.6*np.sin(x/17)+1.3*np.sin(x/7.3)); bd = se(x)+ip([(340, 9), (700, 13), (860, 10), (988, 1)])(x); hd = .5+.5*np.sin(ns[..., 0]*30)
    c = mix(dz('b9c0c9'), dz('80878f')*(.85+.25*hd[..., None]), L_(y, bd, .7)); c = mix(c, dz('3d434c'), L_(y, rg_(x), .7)); c = mix(c, dz('b4bbc4'), L_(y, hm, 1.)); c = mix(c, C('f4f8fc')[None, None], np.clip(g1(y, bd, .8)*.6+g1(y, rg_(x), .8)*.7+g1(y, hm, 1.)*.5+L_(y, bt(x)-3.6, .7)*.9, 0, 1))
    ZG = [(345, 190), (378, 186), (398, 189), (432, 181), (470, 196), (520, 184), (552, 198), (612, 183), (640, 184), (665, 198), (700, 189), (720, 180), (750, 184), (776, 198), (802, 203), (832, 197), (868, 208), (886, 205)]; BR = [[(520, 184), (532, 168), (548, 156)], [(612, 183), (636, 176), (655, 158)], [(720, 180), (733, 170), (758, 154)], [(552, 198), (572, 211), (598, 219)], [(665, 198), (692, 213), (722, 222)], [(776, 198), (800, 184), (838, 173), (870, 168)]]
    nm = lambda L: [((a-box[0])/(box[1]-box[0]), (b-box[2])/(box[3]-box[2])) for a, b in L]; co = np.clip(lines(256, 1024, [nm(ZG)], 5)+lines(256, 1024, [nm(q) for q in BR], 2.2), 0, 1); ha = cv2.GaussianBlur(lines(256, 1024, [nm(ZG)], 16), (0, 0), 7); c = mix(c, C('5a74c8')[None, None], ha*.55); c = mix(c, C('f3faff')[None, None], co); s.hot = np.clip(co+ha*.35, 0, 1)
    s.tex('blade', 'blade', shiage(box, c, ns[..., 0]*.3+.3*L_(rg_(x), y, 2)-co*.8, .18+.10*ns[..., 0], .9-.8*co)); tp = ip([(a, b) for a, b in sorted(BK, key=lambda q: q[0])]); th = lambda a, b: max(.0006, .0055*min(1, (float(bt(a))-b)/(float(bt(a))-float(rg_(a))+1e-6)*.95+.04)*(1-.5*max(0, (a-820)/170))*min(1, .45+(b-float(se(a)))/14 if b > se(a) else .45)); ita(s, U, BK+BT[1:], box, th, 'blade')
    # はばき：雲を彫った鉄の板。稲妻の樋が、真ん中から出る
    s.sweep([s.oval(a, b, z) for a, b, z in ((.044, .0125, .004), (.046, .0140, .010), (.0400, .0120, .030), (.0370, .0090, .036))], 'hori', bend=False); HP = [(345, 158), (396, 159), (403, 166), (397, 173), (414, 176), (440, 190.5), (414, 200), (397, 205), (403, 212), (396, 220), (345, 221)]; hari(s, U, lambda a, b: .0064*(1-.3*max(0, (a-360)/80)), HP, 'hori', .0030)
    def den(P, r=.0021, k=5): to(s, 'Hair'); s.tube(P, lambda q: r*(1-.75*q)+.0002, 'den', 3, bend=False)
    for sd in (1, -1): den([U.p(a, b, sd*(.0125 if a < 400 else .0068)) for a, b in ZG], .0026)
    for P, r in (([(520, 184), (558, 150), (570, 127), (582, 126), (594, 140), (609, 139), (622, 154)], .0016), ([(570, 127), (592, 118), (603, 112), (616, 104)], .0009), ([(742, 152), (758, 130), (775, 115), (802, 117), (812, 104), (827, 96), (828, 82), (845, 76), (878, 58)], .0020), ([(828, 82), (832, 70), (838, 62)], .0009), ([(802, 117), (820, 129), (846, 122), (868, 129), (888, 121)], .0011), ([(802, 184), (830, 172), (848, 148), (868, 141), (884, 153), (904, 160), (926, 155)], .0015), ([(498, 224), (522, 247), (548, 247), (562, 262), (577, 274)], .0014), ([(548, 247), (562, 238), (578, 230)], .0009), ([(598, 219), (616, 238), (632, 255)], .0011), ([(674, 232), (692, 246), (710, 255), (725, 261)], .0012), ([(728, 230), (736, 245), (760, 255), (784, 270), (804, 264), (820, 270), (834, 289), (850, 288), (872, 298)], .0019), ([(736, 245), (752, 262), (756, 276), (776, 298)], .0011), ([(868, 211), (888, 222), (912, 216), (922, 200), (933, 186)], .0013), ([(912, 216), (932, 222), (950, 226)], .0009), ([(802, 204), (822, 219), (842, 231), (862, 224), (874, 212)], .0012)): den([U.p(a, b, rg.normal(0, .006)) for a, b in P], r)
    # 鍔：真鍮の覆輪をかけた、雲形の鉄
    def mo(r0, r1, w, zc, cell): f = lambda t, k: k*(1+.10*abs(math.cos(2*t))**1.5-.07*math.exp(-((math.sin(2*t)-1)/.25)**2)); n = 48; s.sweep([[(f(t, q*r0)*math.cos(t), f(t, q*r1)*math.sin(t), zc+h) for t in (2*PI*i/n for i in range(n))] for q, h in ((.3, -w), (.95, -w), (1, -w*.5), (1, w*.5), (.95, w), (.3, w))], cell, bend=False)
    s.to = 'Blade'; mo(.0790, .0480, .0035, -.0020, 'kin'); mo(.0730, .0430, .0035, .0040, 'hori'); s.to = 'Hilt'; mo(.0500, .0330, .0030, .0000, 'kin')
    # 雷太鼓：抜くと八つが広がり、稲妻でつながる。納めると、鍔のまわりに寄り合う
    s.to = 'Blade'; RR = .158; TI = .42; ce = [np.array((RR*math.cos(t), RR*.92*math.sin(t), -.020-TI*RR*.92*math.sin(t)*-1)) for t in (PI/2+2*PI*i/8 for i in range(8))]; ce = [np.array((p[0], p[1], -.020+TI*p[1])) for p in ce]
    to(s, 'Taiko')
    for p in ce: taiko(s, p, (0, 0, 1), .0300, .046)
    for i in range(8):
        p, q = ce[i], ce[(i+1) % 8]
        for j in range(3): den(inazuma(rg, p+(q-p)*.22, p+(q-p)*.78, 5, .26), (.0024, .0015, .0011)[j])
    for i, a_ in ((1, 430), (7, 470), (3, 450), (5, 500), (2, 470), (6, 440)):
        p = ce[i]; up_ = p[0] < 0
        for j in range(5): a = a_+j*16; b = float(tp(a))+12+j*2 if up_ else 212-j*2; den([tuple(p+np.array((rg.uniform(-.014, .014), rg.uniform(-.014, .014), .026))), U.p(a, b, math.copysign(.0060, p[1]) if abs(p[1]) > .01 else .0)], .0008)
    s.to = 'Hilt'; ce = [np.array((.066*math.cos(t), .052*math.sin(t), .004+.012*(i % 2))) for i, t in enumerate(PI/2+2*PI*i/8 for i in range(8))]
    for p in ce: taiko(s, p, (0, 0, 1), .0200, .034, 14)
    for i in range(8): s.tube([tuple(ce[i]*1.02), tuple((ce[i]+ce[(i+1) % 8])/2*1.10), tuple(ce[(i+1) % 8]*1.02)], .0042, 'hori', 6, bend=False)
    # 柄
    HL = .272; tsuka(s, 'ito', 'same', HL, .055, turns=9, hw=.0084); cu = s.curve(-HL); r2 = np.random.default_rng(4)
    def eh():
        s.sweep([s.oval(a, b, z) for a, b, z in ((.0200, .0150, -.030), (.0268, .0205, -.029), (.0276, .0212, -.025), (.0258, .0196, -.018), (.0276, .0212, -.009), (.0268, .0205, -.004), (.0200, .0150, -.003))], 'kin'); [nail(s, 0, sd*.0158, -.052, 0, sd, .0034, 'kin') for sd in (1, -1)]
        s.sweep([s.oval(a, b, z) for a, b, z in ((.0195, .0150, -HL+.014), (.0262, .0205, -HL+.012), (.0272, .0212, -HL+.004), (.0262, .0205, -HL-.004), (.0250, .0190, -HL-.006))], 'kin'); [ball(s, (cu+.002, sd*.0200, -HL+.004), .0062, 'kin', 10, (1, .6, 1)) for sd in (1, -1)]
        s.tube(smo([(cu-.018, 0, -HL-.002), (cu-.022, 0, -HL-.022), (cu-.014, 0, -HL-.040), (cu+.004, 0, -HL-.046), (cu+.018, 0, -HL-.036), (cu+.024, 0, -HL-.018), (cu+.019, 0, -HL-.002)]), .0088, 'kin', 10, 1.5, False)
        himo(s, [(cu+.006, .010, -HL-.026), (cu-.006, .013, -HL-.046), (cu+.006, .010, -HL-.066), (cu+.022, .002, -HL-.072)], .0088, 'ke', 8); himo(s, [(cu+.006, -.010, -HL-.026), (cu-.002, -.013, -HL-.048), (cu+.010, -.010, -HL-.064), (cu+.022, -.002, -HL-.072)], .0088, 'ke', 8)
        for i in range(5): s.tube([(cu+.022+i*.0056, .0140*math.cos(t), -HL-.074-.002*i+.0150*math.sin(t)) for t in np.linspace(0, 2*PI, 15)], .0032, 'himo', 6, bend=False)
        fusa(s, [(cu+.036, 0, -HL-.078), (cu+.080, .004, -HL-.082), (cu+.118, 0, -HL-.056), (cu+.122, -.004, -HL-.004), (cu+.108, .002, -HL+.050), (cu+.132, 0, -HL+.100), (cu+.172, 0, -HL+.138)], ip([(0, .011), (.15, .020), (.45, .022), (.75, .012), (1, .002)]), 84, .0085, 'ke', r2)
        himo(s, [(cu+.046, .016, -HL-.070), (cu+.084, .022, -HL-.060), (cu+.112, .024, -HL-.030), (cu+.140, .018, -HL+.002)], .0024, 'himo', 6); ball(s, (cu+.142, .018, -HL+.004), .0050, 'kin', 8); [s.tube([(cu+.142, .018, -HL+.004), (cu+.160+.004*i, .018+.003*(i-1), -HL+.016-.004*i)], lambda q: .0030*(1-.6*q), 'himo', 5, bend=False) for i in range(3)]
    both(s, eh)
    # 鞘：牙の形のまま。口に白い毛皮、灰の綱、雲の金具と、消えきらない稲妻
    TP = [(348, 420), (440, 421), (500, 417), (540, 410.5), (555.5, 408), (555.9, 430), (575, 431), (620, 424), (661, 411), (661.4, 431), (690, 429), (730, 419), (769.5, 408), (769.9, 430), (800, 430), (850, 424), (890, 418), (940, 409), (997, 395)]; T_ = ip(TP); B_ = ip([(348, 500), (450, 504), (540, 505), (640, 502), (720, 498), (800, 489), (880, 478), (910, 466), (940, 447), (970, 421), (988, 403), (997, 396)]); hb = ip([(348, .0195), (420, .0190), (860, .0170), (940, .0125), (980, .0055), (997, .0008)]); sb = (344, 1000, 392, 512)
    k = np.zeros((576, 1024), np.uint8); aa = np.linspace(348, 997, 640); cv2.fillPoly(k, [np.array([(a, T_(a)+2.5) for a in aa]+[(a, B_(a)-2.5) for a in aa[::-1]], np.int32)], 1); c = hako(s, 'kaminari_sword', sb, k); l = c.mean(-1); x, y = px(sb); bl = np.clip((c[..., 2]-c[..., 0]-.10)*4, 0, 1)*np.clip((l-.35)*4, 0, 1); gl = np.clip((l-.22)*5, 0, 1)*(1-bl); s.tex('saya', 'saya', (np.clip(mix(c*1.25, C('eaf4ff')[None, None], bl*.6), 0, 1), cv2.GaussianBlur(l, (0, 0), .8)*1.8, .55-.25*gl, gl*.8)); s.sayahot = bl
    hug = saya(s, D, T_, B_, hb, 348, 997, 'saya', sb, N=54, extra=(540, 555.5, 555.9, 661, 661.4, 769.5, 769.9, 975, 990)); hari(s, D, hug, [(893, 418.5), (940, 409), (997, 395.5), (972, 420), (940, 446), (908, 467), (882, 478), (893, 468), (900, 452), (908, 445), (918, 451), (930, 448), (932, 436), (926, 431), (930, 424), (924, 420), (914, 425), (914, 430), (903, 427)], 'saya', .0026, uvb=sb, step=5)
    hari(s, D, hug, [(402, 421), (415, 420.5), (421, 428), (413, 440), (430, 456), (438, 461), (428, 466), (412, 480), (420, 492), (414, 503), (400, 503)], 'saya', .0026, uvb=sb, step=5)
    for i in range(190):      # 口の毛皮：根元から先へ寝て、外へふくらむ房
        t = 2*PI*(i*.618 % 1); a = 360+26*r2.random(); h = float(B_(a)-T_(a))/2*u; m_ = (float(B_(a)+T_(a))/2-455)*u; n_ = np.array((math.cos(t), math.sin(t), 0)); p = (m_+h*.95*n_[0], float(hb(a))*.95*n_[1], D.Z(a)); d = n_*r2.uniform(.25, .75)+r2.normal(0, .16, 3)+(0, 0, 1); happa(s, p, d, r2.uniform(.036, .058), r2.uniform(.009, .014), n_, 'ke', .0030, -.18, 4, r2.uniform(-.25, .25))
    for sg in (1, -1):
        for o in (-4.5, 4.5): s.tube([(D.X(455+6+46.5*math.sin(t)), (float(hb(445))+.0030)*math.cos(t), D.Z(442+sg*9*math.sin(t)+o)) for t in np.linspace(0, 2*PI, 25)], .0046, 'ke', 7, bend=False)
    s.to = 'Blade'; return s

def naraku():      # 奈落。砕けて浮く岩の大太刀。芯に青い炎、鍔は開くあばら骨
    s = Sword(0., .88); s.parts['Hilt'] = []; U, D = Zu(314, 195), Zu(325, 448); rg = np.random.default_rng(12); s.glow = {'hi': 1.}; f_ = 'naraku_sword'
    def t_hi(): y, x = yx(256, 256); x, v = x/256, np.abs(y/256-.5)*2; n = noise(256, 256, 7, 3, 4); q = np.clip(x*.95+.35*v*v+.25*(n-.5), 0, 1); c = np.dstack([np.interp(q, (0, .3, .65, 1), z) for z in ((.88, .42, .12, .04), (1., .96, .68, .34), (1., 1., .94, .78))]); return c.astype(np.float32), n*.2, np.full((256, 256), .4), np.zeros((256, 256))
    s.tex('ito', 0, t_ito('97362f')); s.tex('same', 1, t_same('565c54', '20231f')); s.tex('kin', 2, horimono('5d4c2e', 'a98f5f', 8, 6)); s.tex('hone', 3, t_bone(256, 256, 'dccba4', '5d4526')); s.tex('hane', 4, t_feather(256, 256, '1a1b1f', ('2b2d33', '2f2e36', '24262a'), '62656d')); s.tex('hi', 5, t_hi()); s.tex('nawa', 6, t_rope(256, 256, '7d6a4c')); s.tex('tetsu', 7, t_iron(256, 256, '4a4c50', '5b3a28', .18))
    # 刃：岩の一つ一つ。色と割れ目は設計図のまま、青い照り返しだけ抜く
    RK = [[(400, 150), (440, 146), (452, 151), (480, 149), (500, 143), (519, 144), (513, 163), (503, 172), (488, 168), (474, 172), (462, 182), (440, 190), (400, 190)], [(400, 205), (440, 206), (470, 214), (498, 206), (520, 202), (531, 215), (546, 231), (550, 249), (505, 252), (490, 257), (478, 244), (455, 240), (436, 243), (400, 241)], [(518, 178), (530, 162), (545, 148), (583, 133), (588, 145), (577, 165), (578, 180), (565, 182), (555, 195), (545, 195), (520, 183)], [(592, 176), (600, 150), (615, 135), (640, 130), (672, 119), (678, 128), (658, 145), (655, 165), (645, 182), (635, 190), (632, 200), (620, 204), (605, 190)], [(683, 172), (695, 162), (700, 125), (712, 115), (740, 130), (740, 165), (735, 175), (722, 183), (716, 195), (705, 200), (695, 190)], [(755, 160), (757, 140), (768, 130), (790, 130), (824, 122), (822, 135), (808, 168), (793, 172), (775, 187), (765, 178)], [(552, 215), (575, 198), (600, 205), (617, 228), (618, 245), (605, 268), (590, 262), (570, 245)], [(634, 230), (650, 212), (678, 197), (685, 215), (695, 228), (685, 255), (675, 268), (640, 288), (628, 283), (625, 265)], [(712, 232), (725, 208), (740, 195), (755, 190), (765, 205), (778, 216), (768, 250), (735, 263), (712, 270), (705, 250)],
        [(822, 171), (838, 140), (843, 120), (865, 112), (905, 108), (940, 98), (994, 77), (982, 125), (965, 156), (945, 186), (920, 215), (895, 243), (888, 245), (835, 243), (820, 246), (785, 248), (793, 222), (785, 204), (800, 200), (815, 185), (845, 181)], [(752, 122), (757, 105), (773, 94), (777, 103), (768, 118)], [(594, 120), (605, 107), (609, 112), (605, 124), (598, 130)], [(685, 285), (690, 270), (702, 284), (709, 298), (706, 306), (692, 303)], [(555, 264), (558, 259), (567, 269), (569, 277), (560, 274)], [(773, 260), (778, 258), (786, 267), (784, 272), (777, 270)]]
    box = (396, 1000, 70, 310); I = cv2.imread(f'{ROOT}/art/raw/{f_}.jpg')[..., ::-1].astype(np.float32)/255; k = np.zeros((576, 1024), np.uint8); cv2.fillPoly(k, [np.array(q, np.int32) for q in RK], 1); k = cv2.erode(k, np.ones((5, 5), np.uint8)); cy = np.minimum(I[..., 1], I[..., 2])-I[..., 0]; k2 = ((k > 0) & (cy < .085)).astype(np.uint8); k2 = cv2.morphologyEx(k2, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); B = bleed(I, k2)[box[2]:box[3], box[0]:box[1]]; c = cv2.resize(B, (1024, 256), interpolation=cv2.INTER_CUBIC); l = c.mean(-1); hg = np.clip((l-.42)*4, 0, 1); rim = cv2.resize(np.clip((cy-.10)*3, 0, 1)*(cv2.dilate(k, np.ones((7, 7), np.uint8)) > 0), (576*0+1024, 576))[box[2]:box[3], box[0]:box[1]]; rim = cv2.resize(rim.astype(np.float32), (1024, 256)); c = mix(np.clip(c*1.15, 0, 1), C('3fd0ff')[None, None], rim*.55); s.hot = rim*.5; s.tex('blade', 'blade', (c.astype(np.float32), (l-cv2.GaussianBlur(l, (0, 0), 6))*3, .62-.34*hg, hg*.85))
    for n_, PL in enumerate(RK):      # 岩は厚く角ばらせ、切先は鋼の刃に
        A_ = np.array(PL, float); k = mask(PL); d = cv2.distanceTransform(k, cv2.DIST_L2, 5)/3; m_ = float(d.max()); gl = cv2.GaussianBlur(I.mean(-1), (0, 0), 1.); T0 = .0125 if n_ < 9 else .0090 if n_ == 9 else .0070
        def th(a, b):
            e = float(d[min(1727, int(b*3)), min(3071, int(a*3))]); t = T0*min(1, e/min(9, m_*.7))**.55+.014*(float(gl[int(b), int(a)])-.25)*min(1, e/4)*(n_ != 9)
            if n_ == 9: t *= min(1, .12+max(0, (915-a)*.55+(228-b)*.5+(0 if a < 890 else 0))/60) if a > 850 or b > 215 else 1
            return max(.0008, t)
        to(s, 'Blade' if n_ in (0, 1, 9) else 'Iwa'+'ABCDEFG'[n_-2] if n_ < 9 else 'IwaK'); ita(s, U, PL, box, th, 'blade', 11, 1.4)
        if n_ in (2, 4, 6, 8):      # 少しずつ、表と裏へずらして浮かせる
            for v in s.parts[s.to][-1].data.vertices: v.co.y += (-1)**(n_//2)*.0035
    s.parts['Blade'].insert(0, s.parts['Blade'].pop(2)); to(s, 'Hair')      # いちばん大事な切先は、間引かない
    PA = [(436, 196), (480, 197), (520, 190), (552, 202), (585, 190), (620, 208), (650, 202), (672, 185), (690, 192), (703, 204), (725, 196), (745, 187), (775, 193), (800, 179), (822, 175), (846, 179), (864, 168), (890, 166)]; W_ = ip([(436, 10), (520, 11), (585, 13), (620, 11), (672, 19), (703, 15), (745, 13), (790, 12), (822, 6), (890, .8)]); rr = []
    for a, b in smo(PA, 4): w = float(W_(a)); rr.append([U.p(a+0*q, b+w*math.cos(q), .0070*min(1, w/9)*math.sin(q)) for q in (2*PI*i/8 for i in range(8))])
    s.sweep(rr, 'hi', bend=False, v=(0, .22))
    for a, b, a2, b2, w, yk in ((530, 176, 558, 105, 15, .4), (536, 170, 540, 120, 10, -.3), (588, 176, 596, 140, 12, .3), (628, 150, 640, 98, 15, .45), (634, 165, 628, 118, 10, -.35), (668, 172, 690, 48, 30, .30), (678, 168, 668, 78, 22, -.40), (690, 178, 702, 78, 18, .35), (742, 182, 744, 122, 15, .3), (756, 172, 750, 138, 9, -.3), (798, 160, 816, 97, 17, .40), (806, 170, 800, 122, 11, -.3), (820, 172, 834, 130, 10, .3), (552, 202, 548, 238, 11, -.3), (624, 210, 622, 248, 12, .3), (700, 206, 700, 268, 15, -.3), (782, 196, 780, 234, 12, .3), (735, 252, 758, 232, 9, .3), (480, 196, 505, 168, 11, .3), (470, 200, 492, 222, 9, -.3)):
        for sd in (1, -1): p, q = np.array(U.p(a, b, sd*.003)), np.array(U.p(a2, b2, sd*.006)); happa(s, p, q-p, np.linalg.norm(q-p)*1.05, w*u*1.15, (0, sd, 0), 'hi', .0022, .05, 7, yk*-sd*(1 if b2 < b else -1))
    # 羽：抜いた時だけ
    for a2, b2, w in ((259, 33, 17), (214, 54, 19), (215, 98, 18), (233, 136, 15), (253, 162, 12), (313, 50, 15), (345, 88, 12), (320, 104, 13), (306, 114, 13), (293, 134, 12), (276, 176, 10)):
        for sg in (1, -1):
            to(s, 'HaneU' if sg > 0 else 'HaneD')
            for y_ in ((.007, -.007) if w < 14 else (0,)): p, q = np.array(U.p(338, 195+sg*(166-195))), np.array(U.p(a2, 195+sg*(b2-195))); d = q-p; vane(s, p, (d[0], y_*1.5, d[2]), np.linalg.norm(d), w*u*1.65, 'hane', y_, .0014, .10*-sg, 7, .25)
    # あばら骨：背骨は両面。抜くと爪まで開き、納めると鞘を抱く
    def abara_(zu, RB, da, claws):
        c0 = zu.ax
        for sd in (1, -1):
            for i in range(5): a = zu.a0+6+22*i; e = 24-i*1.0; rb = .0125; s.sweep([[(w*math.cos(t), sd*(.0275+h*math.sin(t)), zu.Z(a+f)) for t in (2*PI*j/10 for j in range(10))] for f, w, h in ((0, rb*.95, .0085), (4, rb*.72, .0065), (9, rb*.66, .0070), (14, rb*.9, .0095), (18, rb*1.20, .0105), (23, rb*.95, .0085))], 'hone', bend=False)
            s.sweep([[(w*math.cos(t), sd*(.0275+.004*q-h*.0+h*math.sin(t)), zu.Z(zu.a0+116+f)) for t in (2*PI*j/10 for j in range(10))] for q, f, w, h in ((0, 0, .0125, .0085), (0, 10, .0105, .0080), (-1, 26, .0055, .0050), (-2, 44, .0006, .0006))], 'hone', bend=False)
            for sg in (1, -1):
                if da: to(s, 'AbaU' if sg > 0 else 'AbaD')
                for i, P in enumerate(RB):
                    L = [zu.p(a, c0+sg*(b-c0), sd*y_) for (a, b), y_ in zip(P, (.0270, .0300, .0190, .0050))]; kotsu(s, L, .0074+.0008*i)
                    if i > 2: m_ = np.array(smo(L, 4)[7]); q_ = np.array(smo(L, 4)[8])-np.array(smo(L, 4)[6]); q_ /= np.linalg.norm(q_); s.tube([tuple(m_-q_*.010), tuple(m_-q_*.009), tuple(m_+q_*.009), tuple(m_+q_*.010)], lambda q: .0098 if .1 < q < .9 else .0085, 'tetsu', 10, bend=False)
            s.to = s.moto
            for sg in (1, -1): s.tube([zu.p(zu.a0+28, c0+sg*16, sd*.034), zu.p(zu.a0+42, c0, sd*.041), zu.p(zu.a0+56, c0-sg*16, sd*.034)], .0026, 'nawa', 6, bend=False)
        for sg in (1, -1):
            if da: to(s, 'AbaU' if sg > 0 else 'AbaD')
            for P, r in claws: tsume_(P, r, sg, c0, zu)
    def tsume_(P, r, sg, c0, zu): s.tube([zu.p(a, c0+sg*(b-c0)) for a, b in smo(P, 5)], lambda q: r*(1.1-.35*min(1, q*6))*(1-q**2.2)**.7+.0004, 'hone', 9, bend=False)
    s.to = 'Blade'; s.sweep([s.oval(a, b, z) for a, b, z in ((.020, .016, -.002), (.040, .022, .002), (.050, .024, .020), (.052, .022, .070), (.046, .016, .112), (.030, .010, .130))], 'tetsu', bend=False); s.moto = 'Blade'
    abara_(U, [[(322, 184), (326, 160), (338, 138), (352, 128)], [(345, 184), (347, 152), (358, 124), (370, 116)], [(368, 182), (370, 144), (382, 112), (396, 102)], [(391, 182), (399, 140), (414, 104), (428, 94)], [(414, 182), (428, 138), (454, 104), (474, 92)]], 1, [([(354, 127), (372, 124), (386, 138)], .0060), ([(372, 115), (392, 114), (410, 132)], .0068), ([(398, 101), (424, 104), (446, 142)], .0078), ([(430, 93), (462, 100), (482, 140)], .0086), ([(476, 91), (508, 102), (525, 126)], .0094)])
    s.moto = s.to = 'Hilt'; s.sweep([s.oval(a, b, z) for a, b, z in ((.020, .016, -.002), (.040, .022, .002), (.046, .023, .012))], 'tetsu', bend=False); abara_(D, [[(332, 437), (331, 420), (336, 404), (345, 396)], [(350, 437), (351, 414), (362, 390), (374, 382)], [(368, 437), (372, 408), (386, 384), (398, 376)], [(386, 437), (396, 406), (408, 384), (420, 376)], [(406, 437), (418, 410), (430, 390), (444, 382)]], 0, [([(346, 395), (356, 396), (364, 402)], .0058), ([(376, 381), (390, 384), (400, 394)], .0064), ([(400, 375), (414, 378), (424, 392)], .0070), ([(422, 375), (436, 379), (446, 394)], .0074), ([(446, 381), (455, 388), (460, 400)], .0078)])
    # 柄：丹の糸、真鍮の錫杖。数珠と、縄
    HL = .236; tsuka(s, 'ito', 'same', HL, .0, .0180, .0140, turns=8, hw=.0078)
    def eh():
        s.sweep([s.oval(a, b, z) for a, b, z in ((.0195, .0150, -.020), (.0225, .0180, -.018), (.0215, .0172, -.010), (.0230, .0185, -.002), (.0180, .0140, .001))], 'kin')
        s.sweep([s.oval(a, a*.9, -HL+z) for a, z in ((.0180, .010), (.0225, .008), (.0230, 0), (.0195, -.006), (.0200, -.018), (.0225, -.024), (.0170, -.032), (.0085, -.040), (.0070, -.060), (.0100, -.066), (.0070, -.072), (.0062, -.092), (.0095, -.098), (.0062, -.104), (.0058, -.122), (.0105, -.130), (.0070, -.140), (.0004, -.158))], 'kin')
        zc = -HL-.074; rr_ = .0355; s.tube([(rr_*math.cos(t), 0, zc+rr_*math.sin(t)) for t in np.linspace(0, 2*PI, 33)], .0034, 'kin', 8, bend=False)
        for sg in (1, -1):
            s.tube([(sg*(.004+.013*q*math.cos(t)), 0, zc+.030-.013*q*math.sin(t)) for t, q in ((j*.42, 1-j/22) for j in range(12))], .0028, 'kin', 6, bend=False); s.sweep([[(sg*(.026+h)+r_*math.cos(t)*.0, r_*math.sin(t), zc-.026-h*.9+r_*math.cos(t)) for t in (PI/2*i for i in range(4))] for h, r_ in ((0, .0040), (.012, .0004))], 'kin', bend=False)
            for j in range(3): t = .15+.50*j; c_ = np.array((sg*rr_*math.cos(t), 0, zc+rr_*math.sin(t))); o = c_+np.array((sg*.011, .003*(j-1), .002)); s.tube([tuple(o+np.array((.0125*math.cos(q), .006*math.sin(q)*(j-1), .0125*math.sin(q)))) for q in np.linspace(0, 2*PI, 17)], .0017, 'kin', 6, bend=False)
        for z in (-HL+.002, -HL-.006, -HL-.013): s.tube([(.0232*math.cos(t), .0205*math.sin(t), z+.001*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0030, 'nawa', 6, bend=False)
        himo(s, [(.021, .010, -HL), (.046, .012, -HL+.018), (.060, .008, -HL+.050), (.048, .010, -HL+.090), (.018, .016, -HL+.112)], .0030, 'nawa', 6); s.tube([(.0205*math.cos(t), .0172*math.sin(t), -HL+.106+.010*math.cos(t)) for t in np.linspace(0, 2*PI, 21)], .0028, 'nawa', 6, bend=False); himo(s, [(.020, .012, -HL+.118), (.046, .012, -HL+.120), (.078, .008, -HL+.128)], .0024, 'nawa', 5); himo(s, [(.020, .012, -HL+.116), (.040, .016, -HL+.126), (.062, .014, -HL+.138)], .0022, 'nawa', 5)
        J = smo([(.024, -.004, -HL+.000), (.048, -.006, -HL+.014), (.074, -.006, -HL+.036), (.100, -.004, -HL+.070), (.106, 0, -HL+.098), (.090, .004, -HL+.108), (.070, .006, -HL+.088), (.058, .006, -HL+.055), (.040, .004, -HL+.024)], 4); [s.sweep([[tuple(np.array(q)+(.0056*math.sin(b)*math.cos(t), .0056*math.sin(b)*math.sin(t), -.0056*math.cos(b))) for t in (2*PI*i/8 for i in range(8))] for b in np.linspace(.12, PI-.12, 5)], 'hane', bend=False, v=(.30, .34), u=(.1, .3)) for q in J]
    both(s, eh); s.to = 'Blade'; cz, cx = -HL-.012, .026
    for i in range(9): q = i/8; o = np.array((cx+.100*q, -.006, cz-.010*q+.045*q*q)); a_ = np.array((1, 0, .1+.5*q)); a_ /= np.linalg.norm(a_); b_ = np.array((0, 1, 0)) if i % 2 else np.cross(a_, (0, 1, 0)); s.tube([tuple(o+a_*.0090*math.cos(t)+b_*.0052*math.sin(t)) for t in np.linspace(0, 2*PI, 13)], .0021, 'tetsu', 5, bend=False)
    # 鞘：黒い板に鉄の帯、骨の留め
    T_ = ip([(330, 424), (400, 408), (430, 399), (455, 396.5), (560, 398), (603, 398), (612, 392.5), (622, 398), (660, 398), (680, 394), (697, 385), (712, 395), (790, 389), (840, 380), (872, 363), (886, 367.5), (920, 360), (922, 355.5), (988, 333)]); B_ = ip([(330, 472), (400, 494), (430, 510), (455, 512), (560, 508), (690, 508), (700, 511), (720, 508), (800, 503), (895, 498), (920, 476), (945, 440), (960, 418), (972, 385), (988, 335)]); hb = ip([(330, .0170), (430, .0205), (850, .0190), (930, .0150), (970, .0080), (988, .0008)]); sb = (428, 992, 328, 516)
    k = np.zeros((576, 1024), np.uint8); aa = np.linspace(428, 988, 400); cv2.fillPoly(k, [np.array([(a, T_(a)+2.5) for a in aa]+[(a, B_(a)-2.5) for a in aa[::-1]], np.int32)], 1); c = hako(s, f_, sb, k); l = c.mean(-1); sat = c.max(-1)-c.min(-1); gi = np.clip((l-.24)*6, 0, 1)*np.clip((.13-sat)*12, 0, 1); s.tex('saya', 'saya', (np.clip(c*1.25, 0, 1), cv2.GaussianBlur(l, (0, 0), .8)*2, .74-.34*gi, gi*.75)); hug = saya(s, D, T_, B_, hb, 330, 988, 'saya', sb, N=48, extra=(430, 697, 872, 921, 922, 960, 975))
    hari(s, D, hug, [(426, 398), (455, 394), (457, 423), (475, 452), (457, 478), (457, 512), (426, 512), (428, 474), (446, 470), (457, 452), (446, 434), (428, 428)], 'saya', .0038, uvb=sb); hari(s, D, hug, [(920, 356), (988, 333), (972, 384), (960, 418), (944, 441), (920, 477), (895, 498), (872, 490), (890, 474), (898, 455), (900, 440), (908, 434), (925, 428), (936, 413), (939, 398), (922, 394), (928, 376)], 'saya', .0032, uvb=sb, step=5)
    for a1, b1, a2, b2, bm in ((570, 394, 571, 513, 454), (650, 391, 652, 513, 454), (737, 385, 741, 510, 450), (817, 375, 834, 504, 440)):
        for sd in (1, -1):
            P = [D.p(a1+(a2-a1)*q, b1+(b2-b1)*q, sd*(max(.0060, hug(a1+(a2-a1)*q, b1+(b2-b1)*q))+.0030)) for q in np.linspace(0, 1, 11)]; W = [1.55, 1.75, 1.35, 1.05, .92, .88, .92, 1.05, 1.3, 1.7, 1.5]; rr = []
            for (x_, y_, z_), w in zip(P, W): rr.append([(x_, y_+sd*.0062*w*math.sin(t), z_+.0105*w*math.cos(t)) for t in (2*PI*i/10 for i in range(10))])
            s.sweep(rr, 'hone', bend=False); x_, z_ = D.X(bm), D.Z(a1+(a2-a1)*.5); y_ = sd*(hug((a1+a2)/2, bm)+.0035); s.sweep([[(x_+sx*.0135*q, y_+sd*h, z_+sy*.0150*q) for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1))] for q, h in ((1, -.006), (1, .0070), (.88, .0082))], 'tetsu', smooth=False, bend=False); nail(s, x_, y_+sd*.0075, z_, 0, sd, .0040, 'tetsu')
            for e in (-1, 1): s.tube([D.p(a1+e*27, b1+5, sd*.008), D.p(a1+e*17, (b1+bm)/2, sd*(hug(a1, (b1+bm)/2)+.003)), D.p((a1+a2)/2+e*7, bm, sd*(hug(a1, bm)+.007)), D.p(a2+e*17, (b2+bm)/2, sd*(hug(a2, (b2+bm)/2)+.003)), D.p(a2+e*27, b2-5, sd*.008)], .0030, 'nawa', 6, bend=False)
    s.to = 'Blade'; return s

def ieji():      # 家路。波の唐草と、火の通う樋。鍔は回る車輪、柄頭は灯籠、連なる小さな提灯
    s = Sword(0., .86); s.parts['Hilt'] = []; U, D = Zu(330, 192), Zu(330, 441); rg = np.random.default_rng(21); s.glow = {'hi': 1., 'cho': .75}
    def t_hi(): y, x = yx(256, 256); n = noise(256, 256, 5, 5, 4); q = np.clip(np.hypot((x/256-.5)*1.5, (y/256-.5)*1.5)+.5*(n-.5), 0, 1); return np.dstack([np.interp(q, (0, .5, 1), z) for z in ((1., 1., .88), (.93, .70, .36), (.66, .28, .08))]).astype(np.float32), n*.1, np.full((256, 256), .4), np.zeros((256, 256))
    def t_cho(): y, x = yx(256, 256); x, y = x/256, y/256; n = noise(256, 256, 6, 6, 3); q = np.abs(x-.5)*2; rb = np.abs(np.sin(x*PI*9)); c = np.dstack([np.interp(q, (0, .6, 1), z) for z in ((1., .96, .72), (.84, .62, .34), (.52, .30, .12))])*(.72+.28*rb**.5)[..., None]*(.9+.2*n[..., None]); k = np.abs(x-.5) > .44; c[k] = C('2a2420'); return c.astype(np.float32), rb*.8, np.full((256, 256), .7), np.zeros((256, 256))
    s.tex('ito', 0, t_ito('5b3f78')); s.tex('same', 1, t_same('dcc9a0', '8a744c')); s.tex('kin', 2, horimono('7c5c26', 'd6ac58', 3, 6)); s.tex('tetsu', 3, met('34373c', '8a8f96', .34)); s.tex('ki', 4, tuple(np.concatenate([np.asarray(p)[:, :128], np.asarray(q)[:, 128:]], 1) for p, q in zip(t_wood(256, 256, 'e0b982', 'a67d4c'), t_wood(256, 256, '6a4a34', '2a1a12')))); s.tex('hi', 5, t_hi()); s.tex('himo', 6, t_rope(256, 256, '6e4f92')); s.tex('cho', 7, t_cho())
    # 刃
    BK = [(355, 163), (440, 163), (520, 163), (620, 160), (700, 154), (780, 143), (860, 125), (920, 109), (960, 92), (991, 72)]; BT = [(991, 72), (984, 95), (965, 122), (940, 148), (920, 166), (895, 186), (860, 205), (810, 222), (760, 232), (700, 236), (600, 238), (520, 238), (460, 240), (440, 244), (433, 232), (422, 225), (405, 222), (355, 222)]
    box = (350, 996, 64, 252); x, y = px(box); tp = ip(BK); bt = ip([q for q in BT[::-1] if q[0] not in (433, 422)]); ns = noise(256, 1024, 26, 7, 4)[..., None]; dz = lambda c_: C(c_)[None, None]*(.86+.28*ns); hc = ip([(355, 193), (600, 192), (700, 188), (760, 184), (820, 175), (862, 156), (991, 72)])
    ha = ip([(355, 223), (440, 222), (600, 220), (700, 217), (800, 205), (880, 181), (930, 145), (962, 103), (991, 72)])(x)+1.3*np.sin(x/23); c = mix(dz('4b4a4c'), dz('b2b7bd'), L_(y, ha, .9)); c = mix(c, C('eef1f4')[None, None], np.clip(L_(y, bt(x)-3.5, .8)*.9+g1(y, ha, .9)*.5+g1(y, tp(x), 2.0)*.7, 0, 1))
    nm = lambda L: [((a-box[0])/(box[1]-box[0]), (b-box[2])/(box[3]-box[2])) for a, b in L]; G = []      # 金の波と渦
    for sg in (-1, 1):
        for i, a in enumerate(np.arange(415, 900, 46)):
            m_ = (float(hc(a))+(float(tp(a)) if sg < 0 else float(ha.mean(0)[int((a-box[0])/(box[1]-box[0])*1023)])))/2; h = abs(m_-float(hc(a)))*.62
            if h < 3: continue
            sl = (float(hc(min(980, a+30)))-float(hc(a)))/30; r_ = min(h*.95, 11); f = 1 if (i % 2) ^ (sg > 0) else -1; cx, cy = a, m_
            G.append([(cx+r_*q*math.cos(t), cy+sl*(r_*q*math.cos(t))+f*r_*q*math.sin(t)) for t, q in ((j*.38, 1-j/26) for j in range(25))]); G += [[(cx+r_+j*3.0, cy+sl*(r_+j*3.0)+f*(k_*2.8-3)+h*.5*math.sin(j*.62+.4*k_)*f*-1) for j in range(11)] for k_ in range(3)]
    gk = lines(256, 1024, [nm(q) for q in G], 1.7)*(y < ha-2)*(y > tp(x)+3.5)*(np.abs(y-hc(x)) > 9)*(x > 396); c = c*(1-.35*np.clip(cv2.GaussianBlur(gk.astype(np.float32), (0, 0), 3)*2-gk, 0, 1))[..., None]; c = mix(c, C('d9b26a')[None, None], gk*.9)
    w_ = ip([(355, 1), (372, 6.2), (600, 6.4), (760, 5.6), (830, 4), (862, .6), (870, .01), (991, .01)])(x); d_ = (y-hc(x))/w_; co = np.exp(-d_**4)*(x < 866); n2 = noise(256, 1024, 8, 26, 4); c = mix(c, C('1c1512')[None, None], np.exp(-((y-hc(x))/(w_+2.6))**6)*(x < 868)*.95); hc_ = np.dstack([np.interp(np.clip(np.abs(d_)*.8+(n2-.5)*.9, 0, 1), (0, .5, 1), z) for z in ((1., 1., .90), (.94, .66, .28), (.66, .20, .05))]); c = mix(c, hc_, co); s.hot = np.clip(co*(.7+.5*n2)+.22*np.exp(-((y-hc(x))/15)**2)*(x < 880), 0, 1)
    s.tex('blade', 'blade', shiage(box, c, ns[..., 0]*.3+gk*.8-co*1.2, .30+.12*ns[..., 0]-.1*L_(y, ha, 1), np.clip(.86-co, 0, 1))); th = lambda a, b: max(.0006, .0056*min(1, (float(bt(a))-b)/(float(bt(a))-float(tp(a))+1e-6)*2.0+.04)*(1-.5*max(0, (a-830)/170))*min(1, .5+(b-float(tp(a)))/12)); ita(s, U, BK+BT[1:], box, th, 'blade')
    hari(s, U, lambda a, b: .0060, [(352, 160), (392, 160), (396, 157), (398, 165), (408, 172), (424, 176), (440, 185), (420, 185), (396, 183), (376, 185), (363, 193), (376, 201), (396, 203), (420, 201), (440, 200), (424, 209), (408, 213), (398, 220), (396, 228), (392, 225), (352, 225)], 'kin', .0032)
    s.sweep([s.oval(a, b, z) for a, b, z in ((.030, .012, .010), (.044, .0165, .012), (.046, .0175, .020), (.046, .0175, .030), (.042, .0145, .034), (.030, .008, .036))], 'tetsu', bend=False)
    # 牛の角
    for sg in (1, -1):
        P = [U.p(a, 192+sg*(b-192)) for a, b in smo([(366, 156), (376, 136), (394, 122), (415, 118), (440, 127), (463, 125), (483, 109)], 5)]; s.tube(P, lambda q: .0102*(1-q)**.62*(1+.05*math.sin(q*40))+.0004, 'tetsu', 10, bend=False); s.tube([P[0], P[3], P[7]], .0122, 'kin', 12, bend=False)
    # 車輪の鍔
    def rin(r, w, zc, n=12):
        for i in range(8):      # 輪は八つの継ぎ。一つおきに、金の帯
            for c_, a0, a1, e in (('tetsu', i/8, (i+1)/8, 0), ('kin', i/8-.014, i/8+.014, .0016)): s.sweep([[((r+dx*(w+e))*math.cos(t), (r+dx*(w+e))*math.sin(t), zc+dz*(.0085+e)) for dx, dz in ((1, .8), (.8, 1), (-.8, 1), (-1, .8), (-1, -.8), (-.8, -1), (.8, -1), (1, -.8))] for t in np.linspace(a0*2*PI, a1*2*PI, 7 if c_ == 'tetsu' else 3)], c_, bend=False)
        for i in range(n): t = 2*PI*(i+.5)/n; d = np.array((math.cos(t), math.sin(t), 0)); e = np.array((-math.sin(t), math.cos(t), 0)); s.sweep([[tuple(d*q+e*sx*.0062+np.array((0, 0, zc+sy*.0048))) for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1))] for q in (.018, r-w*.7)], 'ki', smooth=False, bend=False, v=(.55, .98))
        s.sweep([s.oval(a, a, zc+z, 20) for a, z in ((.019, -.012), (.0285, -.011), (.0300, -.006), (.0300, .006), (.0285, .011), (.019, .012))], 'tetsu', bend=False)
    to(s, 'Wa'); rin(.1260, .0115, 0.); s.to = 'Hilt'; rin(.0980, .0100, .004)
    # 提灯の連なり：抜いた時だけ、柄頭から下がる
    to(s, 'Cho'); CP = smo([U.p(51, 196), U.p(50, 212), U.p(52, 232), U.p(62, 256), U.p(84, 276), U.p(118, 284), U.p(150, 281), U.p(182, 268), U.p(216, 258), U.p(246, 262), U.p(262, 288), U.p(268, 300)], 6); CP = [(a, .006*math.sin(i*.35), c_) for i, (a, _, c_) in enumerate(CP)]; s.tube(CP, .0017, 'himo', 5, bend=False)
    for i, (k_, r_) in enumerate(((6, .9), (12, .8), (17, 1.), (24, 1.05), (31, .95), (37, 1.), (43, .95), (49, .9), (55, .95), (66, 1.))):
        p = np.array(CP[min(k_, len(CP)-1)]); dn = np.array((.95, .25*(-1)**i, rg.uniform(-.25, .25))); dn /= np.linalg.norm(dn); a_ = np.cross(dn, (0, 1, .2)); a_ /= np.linalg.norm(a_); b_ = np.cross(dn, a_); ring = lambda q, h: [tuple(p+dn*(.006+h*.030*r_)+(a_*math.cos(t)+b_*math.sin(t))*q*.0118*r_) for t in (2*PI*j/12 for j in range(12))]; s.tube([tuple(p), tuple(p+dn*.007)], .0012, 'tetsu', 5, bend=False); s.sweep([ring(q, h) for q, h in ((.45, -.02), (.56, .0), (.56, .07), (.86, .16), (1, .34), (1, .66), (.86, .84), (.56, .93), (.56, 1.), (.40, 1.02))], 'cho', bend=False)
    # 柄：紫の糸、柄頭の灯籠
    HL = .262; tsuka(s, 'ito', 'same', HL, .052, turns=9, hw=.0082); cu = s.curve(-HL)
    def eh():
        s.sweep([s.oval(a, b, z) for a, b, z in ((.0200, .0155, -.030), (.0262, .0205, -.029), (.0270, .0212, -.025), (.0256, .0200, -.019), (.0270, .0212, -.013), (.0262, .0205, -.010), (.0190, .0150, -.009))], 'kin'); s.sweep([s.oval(a, b, z) for a, b, z in ((.0195, .0155, -HL+.016), (.0255, .0205, -HL+.014), (.0266, .0215, -HL+.009), (.0252, .0202, -HL+.002), (.0266, .0215, -HL-.005), (.0250, .0200, -HL-.008))], 'kin')
        hx = lambda r, z, sh=0.: [(cu+sh+r*math.cos(PI/3*i+PI/6), r*.92*math.sin(PI/3*i+PI/6), -HL+z) for i in range(6)]; s.sweep([hx(r, z, -.001) for r, z in ((.024, -.007), (.0315, -.008), (.0320, -.013), (.0285, -.015))], 'tetsu', smooth=False, bend=False); s.sweep([hx(r, z, -.0015) for r, z in ((.0235, -.014), (.0245, -.030), (.0235, -.052))], 'hi', smooth=False, bend=False)
        s.sweep([hx(r, z, -.002) for r, z in ((.0270, -.050), (.0385, -.053), (.0400, -.056), (.0290, -.062), (.0185, -.072), (.0095, -.080), (.0070, -.088))], 'tetsu', smooth=False, bend=False)
        for i in range(6): t = PI/3*i+PI/6; f = lambda r, z: (cu-.0015+r*math.cos(t), r*.92*math.sin(t), -HL+z); s.tube([f(.0270, -.012), f(.0275, -.052)], .0024, 'tetsu', 5, bend=False); s.tube(smo([f(.0370, -.054), f(.0420, -.055), f(.0455, -.051)], 3), lambda q: .0030*(1-.6*q), 'tetsu', 5, bend=False)
        for i in range(6): t = PI/3*(i+.5)+PI/6; s.tube([(cu-.0015+.0238*math.cos(t)+.006*math.cos(q)*-math.sin(t), (.0238*math.sin(t)+.006*math.cos(q)*math.cos(t))*.92, -HL-.032+.010*math.sin(q)) for q in np.linspace(0, 2*PI, 9)], .0010, 'tetsu', 4, bend=False)
        s.tube([(cu-.002+.0115*math.cos(t), 0, -HL-.098+.0115*math.sin(t)) for t in np.linspace(0, 2*PI, 21)], .0028, 'tetsu', 7, bend=False)
        s.tube([(s.curve(-HL+.024)+.0225*math.cos(t), .0180*math.sin(t), -HL+.024) for t in np.linspace(0, 2*PI, 21)], .0034, 'himo', 6, bend=False); ball(s, (cu+.024, 0, -HL+.024), .0078, 'himo', 8)
        for P in ([(cu+.026, .003, -HL+.024), (cu+.050, .004, -HL+.022), (cu+.066, .002, -HL+.034), (cu+.082, 0, -HL+.048)], [(cu+.026, -.003, -HL+.026), (cu+.044, -.005, -HL+.036), (cu+.050, -.003, -HL+.062), (cu+.056, 0, -HL+.082)]):
            himo(s, P, .0027, 'himo', 6); p, q = np.array(P[-1]), np.array(P[-1])-np.array(P[-2]); q /= np.linalg.norm(q); ball(s, tuple(p), .0052, 'himo', 8); [s.tube([tuple(p), tuple(p+q*.016+v), tuple(p+q*.034+v*1.9)], lambda e: .0026*(1-.5*e), 'himo', 4, bend=False) for v in (np.array((.004*math.cos(j), .0045*math.sin(j), .003*math.cos(j*2))) for j in range(7))]
    both(s, eh); s.to = 'Blade'; nuno(s, [(cu+.028, -.004, -HL+.022), (cu+.060, -.010, -HL+.020), (cu+.088, -.008, -HL+.040), (cu+.098, .004, -HL+.085), (cu+.112, .006, -HL+.125), (cu+.140, 0, -HL+.160)], lambda q: .0150*(1.05-.4*q) if q < .97 else .002, 'ito')
    # 鞘
    T_ = ip([(345, 398), (400, 397.5), (520, 399), (600, 399), (680, 397), (740, 392), (800, 382), (860, 367), (910, 352), (950, 337), (972, 327), (982, 331)]); B_ = ip([(345, 490), (440, 491), (540, 491), (680, 488), (760, 481), (830, 472), (896, 458), (930, 438), (955, 410), (972, 375), (980, 348), (982, 334)]); hb = ip([(345, .0205), (430, .0200), (860, .0180), (930, .0145), (965, .0085), (982, .0012)]); sb = (343, 986, 320, 496); f_ = 'ieji_sword'
    k = np.zeros((576, 1024), np.uint8); aa = np.linspace(345, 981, 300); cv2.fillPoly(k, [np.array([(a, T_(a)+2.5) for a in aa]+[(a, B_(a)-2.5) for a in aa[::-1]], np.int32)], 1); I = cv2.imread(f'{ROOT}/art/raw/{f_}.jpg')[..., ::-1].astype(np.float32)/255; cv2.rectangle(k, (343, 320), (366, 496), 0, -1); cv2.fillPoly(k, [np.array([(424, 380), (510, 380), (516, 440), (508, 462), (484, 496), (436, 496), (438, 470), (410, 440), (412, 424)], np.int32)], 0)      # 紐と札は、立体で付けるので、木目で埋める
    c = hako(s, f_, sb, k); q = np.s_[:, int((408-343)/643*1024):int((520-343)/643*1024)]; w2 = q[1].stop-q[1].start; src = c[:, int((545-343)/643*1024):int((545-343)/643*1024)+w2].copy(); cl = np.ones((256, w2), np.float32); cl[:, :12] = np.linspace(0, 1, 12); cl[:, -8:] = np.linspace(1, 0, 8); gm = (px(sb)[0][q] > ip([(320, 430), (400, 430), (414, 416), (440, 421), (470, 412), (490, 424), (496, 426)])(px(sb)[1][q])); cl *= cv2.GaussianBlur(gm.astype(np.float32), (0, 0), 1); c[q] = mix(c[q], src*.95, cl)
    l = c.mean(-1); go = np.clip((c[..., 0]-c[..., 2]-.20)*5, 0, 1)*np.clip((l-.24)*6, 0, 1); s.tex('saya', 'saya', (np.clip(c*1.25, 0, 1).astype(np.float32), cv2.GaussianBlur(l, (0, 0), .8)*1.9, .62-.32*go, go*.85)); hug = saya(s, D, T_, B_, hb, 345, 982, 'saya', sb, N=46, extra=(965, 975, 979))
    hari(s, D, hug, [(355, 397), (420, 397), (406, 414), (396, 410), (390, 420), (396, 430), (404, 428), (421, 443), (405, 458), (396, 456), (390, 466), (396, 477), (405, 473), (422, 489), (355, 490)], 'saya', .0032, uvb=sb); hari(s, D, hug, [(908, 352), (950, 337), (972, 327), (981, 333), (979, 350), (970, 380), (954, 411), (930, 438), (897, 458), (905, 438), (918, 428), (922, 415), (934, 410), (938, 400), (935, 390), (950, 384), (952, 372), (942, 362), (932, 370), (922, 366)], 'saya', .0030, uvb=sb, step=5)
    for a1, a2, w in ((534, 534, 11), (704, 709, 11), (805, 819, 11)): hari(s, D, hug, [(a1-w, T_(a1)-.5), (a1+w, T_(a1)-.5), (a2+w, B_(a2)+.5), (a2-w, B_(a2)+.5)], 'saya', .0036, uvb=sb); [nail(s, D.X(442-(a1-534)*.07), sd*(hug((a1+a2)/2, 442)+.0035), D.Z((a1+a2)/2), 0, sd, .0040, 'kin') for sd in (1, -1)]
    mk = lambda a: (float(T_(a))+float(B_(a)))/2; Rx = lambda a: (float(B_(a))-float(T_(a)))/2*u
    for a in (444, 454, 464, 474): s.tube([(D.X(mk(a))+(Rx(a)+.0030)*math.sin(t), (float(hb(a))+.0028)*math.copysign(abs(math.cos(t))**.75, math.cos(t)), D.Z(a)) for t in np.linspace(0, 2*PI, 29)], .0048, 'himo', 7, bend=False)
    x0, z0 = D.X(397), D.Z(459); ball(s, (x0-.004, 0, z0), .0105, 'himo', 10, (.9, 1.2, 1))
    for sg in (1, -1): himo(s, [(x0-.004, 0, z0), (x0-.016, .004, z0+sg*.022), (x0-.030, .006, z0+sg*.050), (x0-.024, .002, z0+sg*.064), (x0-.008, -.004, z0+sg*.056), (x0-.002, -.003, z0+sg*.026), (x0-.004, 0, z0)], .0050, 'himo', 7)
    for sd in (1, -1):
        for sg in (1, -1): y_ = lambda b: sd*(hug(459, b)+.0050); P = [(x0-.002, sd*.006, z0+sg*.006), (D.X(408), y_(408), z0+sg*.022), (D.X(424), y_(424), z0+sg*.044)]; himo(s, P, .0044, 'himo', 7); p = np.array(P[-1]); s.tube([tuple(p), tuple(p+(.004, 0, sg*.003)), tuple(p+(.020, 0, sg*.012))], lambda q: .0058+.0030*q, 'himo', 8, bend=False)
        for j, (a, b, an) in enumerate(((452, 424, .10), (472, 420, -.38))):
            o = np.array((D.X(b), sd*(hug(a, b)+.0085+.0040*j), D.Z(a))); dx = np.array((math.cos(an), 0, math.sin(an)*-1*1.)); dz_ = np.array((-dx[2], 0, dx[0])); V2 = [(0, -.009), (0, .009), (.007, .0165), (.058, .0165), (.058, -.0165), (.007, -.0165)]; s.sweep([[tuple(o+dx*p_+dz_*q_+np.array((0, sd*h, 0))) for p_, q_ in V2] for h in (-.0016, .0016)], 'ki', smooth=False, bend=False, v=(.15, .35)); himo(s, [(x0+.004, sd*.012, z0), tuple(o+dx*-.004), tuple(o+dx*.008+np.array((0, sd*.002, 0)))], .0016, 'same', 5)
    s.to = 'Blade'; return s
