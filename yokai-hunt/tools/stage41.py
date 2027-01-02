# 打ち直しの社。百灯の塔の前、巫女が伝説の刀を打つ所。見本は art/raw/yashiro_sheet.jpg
# 新しい質感は無い（塔と里の物だけ）。中心 0,0、正面が -y、z=0 が地面
import re as re6; _s = open(f'{ROOT}/tools/stage6.py').read()
_l = lambda *q: '\n'.join(b for b in re6.split(r'\n(?=\S)', _s) if b.startswith(q))
H = [(-40, 0), (40, 0)]; land = lambda x, y: 0.
CLEAR = [(0, 0, 4)]; CORR = [(0, -6, 0, 6, 4)]
exec(_l('bx = ', 'def quad(', 'def wall('))
_u = open(f'{ROOT}/tools/stage20.py').read(); exec('\n'.join(b for b in re6.split(r'\n(?=\S)', _u) if b.startswith(('def twist(', 'def shide20('))))
KEYS = ('plank', 'koke', 'kawara', 'shu', 'iron', 'straw', 'shoji', 'bronze', 'glow')
GG = lambda: {k: [] for k in KEYS}
R = random.Random(41)
HX, HY, DZ = 3.25, 2.55, .78      # 石の壇：半分の幅、奥行き、高さ
PX, PY, PT_ = 1.95, 1.45, 3.15      # 柱の位置と、桁の高さ（壇から）
def dan():
    g = GG(); k = g['koke']
    k.append(box((0, 0, DZ/2-.06), (2*HX-.4, 2*HY-.4, DZ), 'koke', .02, sc=1.6))
    for s in range(4):      # 石垣：大きさの違う石を二段
        hw, hd = (HX, HY) if s % 2 == 0 else (HY, HX)
        for j in range(2):
            x = -hw
            while x < hw-.03:
                w = min(R.uniform(.38, .78), hw-x); w = hw-x if hw-x-w < .2 else w; u = x+w/2; x += w; z = .15+.29*j; q = hd-.2+R.uniform(-.04, .05)
                if s == 0 and abs(u) < 1.1: continue
                p = ((u, -q), (q, u), (-u, q), (-q, -u))[s]; h = .285; k.append(box((*p, z), (w*.97, .42, h) if s % 2 == 0 else (.42, w*.97, h), 'koke', .055, (R.gauss(0, .025), R.gauss(0, .025), R.gauss(0, .02)), 1.1))
    for s in range(4):      # 縁の葛石
        hw, hd = (HX, HY) if s % 2 == 0 else (HY, HX); n = 6 if s % 2 == 0 else 5
        for i in range(n): u = -hw+2*hw*(i+.5)/n; p = ((u, -hd+.16), (hd-.16, u), (-u, hd-.16), (-hd+.16, -u))[s]; k.append(box((*p, DZ-.08), (2*hw/n*.985, .44, .2) if s % 2 == 0 else (.44, 2*hw/n*.985, .2), 'koke', .03, (0, 0, R.gauss(0, .006)), 1.3))
    for i in range(7):      # 床の敷石
        y = -HY+.38
        while y < HY-.4: d = min(R.uniform(.7, 1.2), HY-.38-y); d = max(d, .12); k.append(box((-HX+.38+(2*HX-.76)*(i+.5)/7, y+d/2, DZ-.05), ((2*HX-.76)/7*.98, d*.975, .12), 'koke', .016, (R.gauss(0, .004), R.gauss(0, .004), 0), 1.3)); y += d
    for i in range(3):      # 石段
        for q in (-1, 0, 1): k.append(box((q*.72+R.uniform(-.02, .02), -HY-.02-.34*(2-i), .10+.215*i), (.715, .46, .25), 'koke', .03, (R.gauss(0, .008), R.gauss(0, .008), 0), 1.2))
    for q in (-1, 1): k += [box((q*1.27, -HY-.42, .44), (.34, 1.35, .30), 'koke', .04, (math.atan2(.62, 1.05), 0, 0), 1.2), box((q*1.27, -HY-.98, .15), (.40, .44, .34), 'koke', .04, sc=1.2)]
    return g
def ran(g, x0, y0, x1, y1, a=True, b=True):      # 朱の高欄。両端の柱に擬宝珠
    L_ = math.hypot(x1-x0, y1-y0); an = math.atan2(y1-y0, x1-x0); al = 0
    def bar(z, t, h): g['shu'].append(box(((x0+x1)/2, (y0+y1)/2, DZ+z), (L_, t, h), 'shu', .01, (0, 0, an), 1., 0))
    bar(.15, .09, .10); bar(.40, .06, .07); bar(.64, .09, .09)
    n = max(1, round(L_/.62))
    for i in range(1, n): t = i/n; g['shu'].append(box((x0+(x1-x0)*t, y0+(y1-y0)*t, DZ+.38), (.065, .065, .48), 'shu', .006, (0, 0, an), 1.))
    for on, x, y in ((a, x0, y0), (b, x1, y1)):
        if not on: continue
        g['shu'].append(box((x, y, DZ+.40), (.15, .15, .82), 'shu', .012, (0, 0, an), 1.))
        g['bronze'].append(lathe(((DZ+.80, .088), (DZ+.86, .092), (DZ+.885, .066), (DZ+.91, .052), (DZ+.935, .060), (DZ+.975, .082), (DZ+1.02, .074), (DZ+1.06, .034), (DZ+1.10, .006)), 12, 'bronze', .5, (x, y)))
g = dan()
for q in (-1, 1):
    ran(g, q*(HX-.2), -HY+.2, q*(HX-.2), HY-.2); ran(g, q*1.25, -HY+.2, q*(HX-.2), -HY+.2, True, False)
ran(g, -HX+.2, HY-.2, HX-.2, HY-.2, False, False)
build('Dan41', g)
# ---------------- 柱・桁・斗栱・屋根
def masu(g, x, y, z, ax):      # 斗と肘木。外へ張り出す
    g['plank'] += [box((x, y, z+.07), (.34, .34, .14), 'plank', .03)]
    for d, w in ((0, .95), (1, .95)): g['plank'].append(box((x, y, z+.20), (w, .13, .14) if d == 0 else (.13, w, .14), 'plank', .035, sc=1.2, along=d))
    for dx, dy in ((-.40, 0), (.40, 0), (0, -.40), (0, .40), (0, 0)): g['plank'].append(box((x+dx, y+dy, z+.33), (.20, .20, .12), 'plank', .025))
    for dx, dy in ((-.485, 0), (.485, 0), (0, -.485), (0, .485)): g['bronze'].append(box((x+dx, y+dy, z+.20), (.02, .10, .11) if dx else (.10, .02, .11), 'bronze', .004))
def ire(W, D, z0, zg, z1, RL, tg, nu=22, n1=5, n2=6, sc=2.2, th=.13, up=.34):
    """入母屋の屋根。t: 軒 0 → 棟 1。tg までは四方へ流れ、そこから上は前後だけ（左右は破風）"""
    zt = lambda t: z0+(z1-z0)*(.52*t+.48*t**2.1)
    ht = lambda t: W/2+(RL/2-W/2)*min(1, t/tg); dt = lambda t: D/2*(1-t)
    lift = lambda u, t: up*abs(u)**3.4*(1-t)**2.2
    fr = lambda s, u, t: (s*-u*ht(t), s*dt(t), zt(t)+lift(u, t)) if s > 0 else (-s*-1*-u*ht(t) if 0 else u*ht(t), s*dt(t), zt(t)+lift(u, t))
    sd_ = lambda s, u, t: (s*ht(t), s*u*dt(t), zt(t)+lift(u, t))
    top, bot = [], []
    def sheet(f, ts, uv_x, ln):
        V = [f(i/nu*2-1, t) for t in ts for i in range(nu+1)]; F = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(len(ts)-1) for i in range(nu)]
        o = mesh('r', V, F, mat=M('kawara')); o.data.uv_layers.new(); e = o.data.uv_layers.active.data
        for p in o.data.polygons:
            for li in p.loop_indices: v = o.data.loops[li].vertex_index; e[li].uv = (V[v][uv_x]/sc, ts[v//(nu+1)]*ln/sc)
        top.append(o); w = [(x, y, z-th) for x, y, z in V]; q = mesh('u', w, [f_[::-1] for f_ in F], mat=M('plank')); q.data.uv_layers.new(); cube(q, 1.2); bot.append(q)
        k = len(V); E_ = mesh('e', V[:nu+1]+w[:nu+1], [(i+nu+1, i+nu+2, i+1, i) for i in range(nu)], mat=M('kawara')); E_.data.uv_layers.new(); uvs(E_, lambda u, v, c, q: ((c.x+c.y)/sc, c.z/sc)); top.append(E_)
    T1 = [tg*i/n1 for i in range(n1+1)]; T2 = T1+[tg+(1-tg)*i/n2 for i in range(1, n2+1)]; ln = math.hypot(D/2, z1-z0)
    for s in (-1, 1): sheet(lambda u, t, s=s: fr(s, u, t), T2, 0, ln); sheet(lambda u, t, s=s: sd_(s, u, t), T1, 1, ln)
    # 丸瓦の筋と、軒先の巴瓦
    def suji(f, half, ts, step=.235):
        n = int(half*2/step)
        for i in range(n+1):
            a = -half+.06+(2*half-.12)*i/n; pts = []
            for t in ts:
                h = f(1, t); w = max(abs(h[0]), 1e-6) if f is not None and half == W/2 else max(abs(h[1]), 1e-6)
                if abs(a) > w-.02: break
                p = f(a/w, t); pts.append((p[0], p[1], p[2]+.022))
            if len(pts) < 2: continue
            top.append(tube(pts, .046, 'kawara', 6, 1.0, cap=True)); p, q = Vector(pts[0]), Vector(pts[1]); d = (p-q).normalized()
            c = p+d*.015; top.append(tube([tuple(c), tuple(c+d*.035)], .062, 'kawara', 8, .5))
    for s in (-1, 1): suji(lambda u, t, s=s: fr(s, u, t), W/2, T2); suji(lambda u, t, s=s: sd_(s, u, t), D/2, T1)
    return top, bot, zt, ht, dt, fr, sd_
def yashiro():
    g = GG(); p = g['plank']; z = DZ
    for x in (-PX, PX):
        for y in (-PY, PY):
            g['koke'].append(box((x, y, z+.06), (.50, .50, .14), 'koke', .03)); p.append(bx((x, y, z+PT_/2+.06), (.29, .29, PT_), 'plank', .03, sc=1.1))
            g['bronze'] += [box((x, y, z+.24), (.305, .305, .22), 'bronze', .012), box((x, y, z+PT_-.52), (.303, .303, .06), 'bronze', .01)]
            masu(g, x, y, z+PT_, 0)
    a = z+PT_
    for q in (-1, 1):
        p += [bx((0, q*PY, a-.25), (2*PX+1.0, .17, .26), 'plank', .02, al=0), bx((q*PX, 0, a-.25), (.17, 2*PY+1.0, .26), 'plank', .02, al=1)]      # 頭貫
        p += [bx((0, q*PY, a+.50), (2*PX+1.7, .24, .24), 'plank', .02, al=0), bx((q*PX, 0, a+.50), (.24, 2*PY+1.7, .24), 'plank', .02, al=1)]      # 桁
        for e in (-1, 1): g['bronze'] += [box((e*(PX+.86), q*PY, a+.50), (.03, .25, .25), 'bronze', .004), box((q*PX, e*(PY+.86), a+.50), (.25, .03, .25), 'bronze', .004)]+[box((e*(PX+.5), q*PY, a-.25), (.02, .15, .22), 'bronze', .004), box((q*PX, e*(PY+.5), a-.25), (.15, .02, .22), 'bronze', .004)]
        for x in np.linspace(-.52, .52, 2)*0:      # 中備えの蛙股
            p.append(box((0, q*PY, a-.02), (.9, .10, .12), 'plank', .03))
        for e in (-1, 1): p.append(tube([(0, q*PY, a+.34), (e*.16, q*PY, a+.27), (e*.30, q*PY, a+.12), (e*.50, q*PY, a+.03), (e*.60, q*PY, a+.06), (e*.56, q*PY, a+.12)], (.085, .085, .075, .06, .04, .02), 'plank', 8))
        g['bronze'].append(lathe(((a+.10, .005), (a+.12, .07), (a+.24, .07), (a+.26, .005)), 10, 'bronze', .4, (0, q*(PY+.0))))
    W, D, z0, z1, RL, tg = 7.5, 6.0, a+.52, a+2.75, 4.5, .46
    top, bot, zt, ht, dt, fr, sd_ = ire(W, D, z0, 0, z1, RL, tg); g['kawara'] += top; p += bot; k = g['kawara']
    def mune(pts, r=.11):      # 棟：のし瓦を重ねた帯と、丸い冠瓦
        pts = [Vector(q) for q in pts]; rs = []
        for i, c in enumerate(pts):
            d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized(); n = d.cross(Vector((0, 0, 1))).normalized(); U = n.cross(d).normalized()
            if U.z < 0: U = -U
            rs.append([tuple(c+n*b*r+U*h*r) for b, h in ((-1, -.9), (1, -.9), (1, .2), (.8, .22), (.8, .8), (.62, .82), (.62, 1.3), (-.62, 1.3), (-.62, .82), (-.8, .8), (-.8, .22), (-1, .2))])
        o = sweep('m', rs, M('kawara'), cap=True, smooth=False); cube(o, 1.2); k.append(o); k.append(tube([tuple(c+Vector((0, 0, r*1.42))) for c in pts], r*.52, 'kawara', 8, .8))
    def oni(c, d, s=1.):      # 鬼瓦
        y = math.atan2(d[1], d[0]); k.extend([box(c, (.10*s, .34*s, .38*s), 'kawara', .05*s, (0, 0, y), .9), box((c[0]+d[0]*.05*s, c[1]+d[1]*.05*s, c[2]+.02*s), (.08*s, .20*s, .22*s), 'kawara', .05*s, (0, 0, y), .9)])
        for e in (-1, 1): k.append(tube([(c[0]-d[1]*e*.14*s, c[1]+d[0]*e*.14*s, c[2]+.14*s), (c[0]-d[1]*e*.19*s, c[1]+d[0]*e*.19*s, c[2]+.25*s), (c[0]-d[1]*e*.14*s, c[1]+d[0]*e*.14*s, c[2]+.33*s)], (.045*s, .032*s, .008*s), 'kawara', 6, .6))
    rz = zt(1)+.13; so = lambda x: rz+.16*(abs(x)/(RL/2))**3
    mune([(x, 0, so(x)) for x in np.linspace(-RL/2-.05, RL/2+.05, 11)], .17); k.append(box((0, 0, rz+.02), (RL, .24, .30), 'kawara', .02, sc=1.3))
    for q in (-1, 1): oni((q*(RL/2+.10), 0, so(RL/2)+.16), (q, 0), 1.35)
    for i in range(3): g['bronze'] += [tube([(-1.5+1.5*i, s*.155, rz+.06), (-1.5+1.5*i, s*.18, rz+.06)], .062, 'bronze', 12, .3) for s in (-1, 1)]
    for q in (-1, 1):
        for s in (-1, 1):
            x = q*(RL/2-.28); mune([(x, s*dt(t), zt(t)+.10) for t in np.linspace(tg-.06, .97, 8)], .10); oni((x, s*(dt(tg-.06)+.05), zt(tg-.06)+.16), (0, s), .85)      # 降り棟
            f = [fr(s, (1 if s < 0 else -1)*q*1., t) for t in np.linspace(.03, tg, 8)]; mune([(c[0], c[1], c[2]+.09) for c in f], .095); d = Vector((f[0][0]-f[2][0], f[0][1]-f[2][1], 0)).normalized(); oni((f[0][0]+d.x*.03, f[0][1]+d.y*.03, f[0][2]+.17), (d.x, d.y), .8)      # 隅棟
            k.append(tube([(f[0][0]+d.x*.03, f[0][1]+d.y*.03, f[0][2]+.24), (f[0][0]+d.x*.16, f[0][1]+d.y*.16, f[0][2]+.34)], (.05, .03), 'kawara', 8, .5))
            c = Vector(f[0]); g['bronze'].append(box((c.x-d.x*.10, c.y-d.y*.10, c.z-.20), (.30, .13, .14), 'bronze', .01, (0, 0, math.atan2(d.y, d.x))))      # 隅木の先の金具
        # 破風：板壁・破風板・懸魚
        x = q*(RL/2-.34); N = 9; ys = [dt(t) for t in np.linspace(tg, 1, N)]; zs = [zt(t)-.10 for t in np.linspace(tg, 1, N)]
        V = [(x, y, z_) for y, z_ in zip(ys, zs)]+[(x, -y, z_) for y, z_ in zip(ys[:-1][::-1], zs[:-1][::-1])]
        o = mesh('h', V, [tuple(range(len(V))) if q > 0 else tuple(range(len(V)))[::-1]], mat=M('plank')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.y/1.2, c.z/1.2)); p.append(fix(o)); [p.append(box((x+q*.03, y, (zs[0]+zt(1-abs(y)/(D/2))-.1)/2), (.05, .05, max(.05, zt(1-abs(y)/(D/2))-.1-zs[0])), 'plank', .006)) for y in np.linspace(-ys[0]*.8, ys[0]*.8, 9)]
        for s in (-1, 1):
            rs = []
            for t in np.linspace(tg-.03, 1, 9): y, z_ = s*dt(t), zt(t)-.05; h = .26-.05*t; rs.append([(q*(RL/2-.02)+e*.035, y, z_+b) for e, b in ((-1, -h), (1, -h), (1, .02), (-1, .02))])
            o = sweep('hf', rs, M('plank'), cap=True, smooth=False); cube(o, 1.2); p.append(fix(o))
        g['bronze'].append(box((q*(RL/2+.03), 0, zt(1)-.20), (.03, .22, .22), 'bronze', .02, (math.pi/4, 0, 0)))
        p.append(box((q*(RL/2+.0), 0, zt(1)-.48), (.07, .26, .34), 'plank', .07))
    n = 25      # 垂木。先に金の小口
    for i in range(n):
        x = -W/2+.34+(W-.68)*i/(n-1); u = x/(W/2); z_ = z0-.20+.34*abs(u)**3.4
        l = min(1.35, D/2-.105-dt(min(1, (W/2-abs(x))/(W/2-RL/2)*tg))+.04)      # 隅では、隅木に当たる所まで
        for s in (-1, 1): p.append(box((x, s*(D/2-.105-l/2), z_+.11-.20*(1.35-l)/2), (.085, l, .10), 'plank', 0, (s*-.20, 0, 0))); g['bronze'].append(box((x, s*(D/2-.105), z_-.025), (.088, .012, .103), 'bronze', 0, (s*-.20, 0, 0)))
    n = 20
    for i in range(n):
        y = -D/2+.34+(D-.68)*i/(n-1); u = y/(D/2); z_ = z0-.20+.34*abs(u)**3.4
        l = min(1.35, W/2-.105-ht(min(1, 1-abs(y)/(D/2)))+.04)
        for s in (-1, 1): p.append(box((s*(W/2-.105-l/2), y, z_+.11-.20*(1.35-l)/2), (l, .085, .10), 'plank', 0, (0, s*.20, 0))); g['bronze'].append(box((s*(W/2-.105), y, z_-.025), (.012, .088, .103), 'bronze', 0, (0, s*.20, 0)))
    p += [box((0, 0, a+.60), (2*PX+.2, 2*PY+.2, .06), 'plank', 0, sc=1.2)]+[bx((x, 0, a+.52), (.10, 2*PY, .12), 'plank', .01, al=1) for x in np.linspace(-PX+.5, PX-.5, 5)]      # 格子の天井
    return g
build('Yane41', yashiro())
def shime(x0, y0, x1, y1, z, sag, r, fs, ss):      # 注連縄。房と紙垂
    g = GG(); at = lambda t: (x0+(x1-x0)*t, y0+(y1-y0)*t, z-sag*(1-(2*t-1)**2)); rr = lambda t: r*(.62+.38*math.sin(math.pi*t)); P = [at(i/22) for i in range(23)]
    yaw = math.atan2(y1-y0, x1-x0); g['straw'] += twist(P, r)
    for t in fs: c = at(t); g['straw'] += [lathe(((c[2]-r-.30, .075), (c[2]-r-.26, .085), (c[2]-r-.10, .05), (c[2]-r-.07, .034), (c[2]-r+.02, .038)), 10, 'straw', .3, c[:2])]
    for t in ss: c = at(t); g['shoji'] += shide20(c[0], c[1]-.03*math.cos(yaw), c[2]-r*.6, .68, yaw)
    return g
def add(g, h): [g[k].extend(v) for k, v in h.items()]
g = GG(); zz = DZ+PT_-.42
add(g, shime(-PX, -PY-.17, PX, -PY-.17, zz, .42, .075, (.24, .5, .76), (.10, .37, .63, .90)))
for q in (-1, 1): add(g, shime(q*(PX+.17), -PY, q*(PX+.17), PY, zz, .30, .055, (.25, .5, .75), (.12, .38, .62, .88)))
build('Shime41', g)
def chochin(r, h):      # 軒に下がる白い提灯。灯が入っている。z=0 が底
    g = GG(); n = 11; pf = [(.05+h*i/(n*2), r*(.60+.40*math.sin(math.pi*i/(n*2))**.55)*(1 if i % 2 else .965)) for i in range(n*2+1)]
    g['glow'].append(lathe(pf, 18, 'glow', .8)); g['plank'] += [lathe(((.05+h*t-.004, r*(.60+.40*math.sin(math.pi*t)**.55)*.975), (.05+h*t+.004, r*(.60+.40*math.sin(math.pi*t)**.55)*.975)), 18, 'plank', .5) for t in np.arange(1, n)/n]
    g['iron'] += [lathe(((.0, .001), (.0, r*.55), (.06, r*.62), (.07, r*.56)), 14, 'iron', .4), lathe(((h+.03, r*.56), (h+.04, r*.62), (h+.10, r*.56), (h+.11, .001)), 14, 'iron', .4), tube([(-r*.4, 0, h+.1), (0, 0, h+.26), (r*.4, 0, h+.1)], .008, 'iron', 5), tube([(0, 0, h+.25), (0, 0, h+.55)], .007, 'iron', 5)]
    return g
build('Cho41', chochin(.17, .40))
def dai():      # 黒い石の台。火の鉢が載る
    g = GG(); k = g['iron']
    k += [box((0, 0, .10), (2.50, 1.02, .20), 'iron', .03, sc=1.1), box((0, 0, .46), (2.20, .80, .54), 'iron', .02, sc=1.1), box((0, 0, .80), (2.62, 1.10, .17), 'iron', .035, sc=1.1)]
    for q in (-1, 1):
        for i in range(3):      # 格狭間の彫り
            x = -.72+.72*i; P = [(x-.30, .30), (x-.30, .46), (x-.20, .58), (x-.08, .60), (x, .66), (x+.08, .60), (x+.20, .58), (x+.30, .46), (x+.30, .30), (x-.30, .30)]; k.append(tube([(a, q*.41, b) for a, b in P], .018, 'iron', 6, .6))
    return g
build('Dai41', dai())
def hachi():      # 銅の大きな鉢と、薪
    g = GG(); g['bronze'] += [lathe(((.0, .001), (.0, .26), (.05, .27), (.07, .22), (.10, .30), (.20, .50), (.30, .62), (.345, .655), (.36, .66), (.355, .62), (.28, .54), (.20, .42), (.17, .001)), 30, 'bronze', .6)]
    for i in range(9): a = i*2.4; r = R.uniform(.05, .26); l = R.uniform(.34, .5); g['plank'].append(box((r*math.cos(a), r*math.sin(a), .25+R.uniform(0, .07)), (l, .065, .06), 'plank', .012, (R.gauss(0, .2), R.gauss(0, .22), a*1.3), .6, 0))
    for i in range(16): a = i*2.4; r = .40*math.sqrt(i/16); g['glow'].append(box((r*math.cos(a), r*math.sin(a), .235+R.uniform(0, .03)), (R.uniform(.06, .11), R.uniform(.05, .09), .05), 'glow', .015, (R.gauss(0, .4), R.gauss(0, .4), a), .5))
    return g
build('Hachi41', hachi())
def kake():      # 刀掛け。向かって反る腕木が二本
    g = GG(); p = g['plank']
    for q in (-1, 1): p += [box((q*.36, 0, .035), (.085, .36, .07), 'plank', .02, along=1), box((q*.36, .02, .30), (.06, .09, .50), 'plank', .012), tube([(q*.36, .04, .54), (q*.36, -.03, .565), (q*.36, -.09, .56), (q*.36, -.12, .60)], (.034, .032, .026, .012), 'plank', 7), tube([(q*.36, .0, .36), (q*.36, -.08, .36), (q*.36, -.12, .41)], (.030, .026, .012), 'plank', 7)]
    p += [box((0, .02, .24), (.68, .035, .20), 'plank', .012, along=0), box((0, .02, .11), (.76, .05, .05), 'plank', .01, along=0), box((0, .02, .50), (.80, .04, .045), 'plank', .012, along=0)]
    return g
build('Kake41', kake())
def kanatoko():      # 縄を巻いた切り株と、鉄床
    g = GG(); p = g['plank']; h = .62
    for i in range(3):
        for j in range(3): p.append(box((-.22+.22*i, -.20+.20*j, h/2+R.uniform(-.008, .008)), (.222, .202, h+R.uniform(0, .02)), 'plank', .022, (R.gauss(0, .008), R.gauss(0, .008), 0), .8))
    for z, t in ((.24, .06), (.33, -.05), (.41, .05)):
        c = [(-.35, -.32), (.35, -.32), (.35, .32), (-.35, .32)]; P = []
        for i in range(4):
            a, b = c[i], c[(i+1) % 4]
            for k in range(7): u = k/7; P.append((a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u, z+t*math.sin((i+u)*math.pi/2+1)))
        g['straw'] += twist(P+[P[0]], .026, tw=1.7, n=6)
    k = g['iron']; z = h
    def blk(rings): o = sweep('a', rings, M('iron'), cap=True, smooth=False); cube(o, .8); bevel(o, .012, 2); k.append(fix(o))
    rc = lambda a, b, z: [(-a, -b, z), (a, -b, z), (a, b, z), (-a, b, z)]
    blk([rc(.25, .15, z), rc(.25, .15, z+.05), rc(.16, .10, z+.11), rc(.12, .085, z+.17), rc(.15, .095, z+.23), rc(.24, .11, z+.29), rc(.27, .115, z+.40)])
    k.append(box((.20, 0, z+.37), (.36, .21, .09), 'iron', .012, sc=.8)); k.append(box((.34, 0, z+.415), (.05, .05, .012), 'iron', .002, sc=.8))
    o = sweep('tsuno', [[(-.24-.40*t, w*math.cos(a), z+.335+.055*t+w*.62*math.sin(a)) for a in np.arange(14)*2*math.pi/14] for t, w in ((0, .108), (.15, .106), (.35, .092), (.55, .070), (.75, .046), (.9, .024), (1, .006))], M('iron'), cap=True); cube(o, .8); k.append(fix(o))
    return g
build('Kana41', kanatoko())
def kago():      # 鉄の三脚に載る、火の籠
    g = GG(); k = g['iron']; zc = 1.02
    for i in range(3): a = i*2.094+.5; c, s = math.cos(a), math.sin(a); k.append(tube([(.34*c, .34*s, .012), (.30*c, .30*s, .018), (.16*c, .16*s, .32), (.012*c, .012*s, .62), (-.12*c, -.12*s, .88), (-.20*c, -.20*s, 1.12), (-.23*c, -.23*s, 1.14)], (.008, .013, .013, .014, .013, .012, .006), 'iron', 6, .4))
    k += [lathe(((.605, .03), (.615, .038), (.64, .038), (.65, .03)), 10, 'iron', .3), tube([(0, 0, .02), (0, 0, .96)], .010, 'iron', 6)]
    pr = ((0, .06), (.04, .13), (.12, .19), (.22, .215), (.34, .225), (.42, .235), (.47, .27))
    for i in range(12): a = i*math.pi/6; k.append(tube([(r*math.cos(a), r*math.sin(a), zc-.06+z) for z, r in pr], .0095, 'iron', 5, .3))
    for z, r in ((.10, .182), (.22, .222), (.37, .234)): k.append(tube([(r*math.cos(a), r*math.sin(a), zc-.06+z) for a in np.linspace(0, 2*math.pi, 19)], .0115, 'iron', 6, .3))
    k.append(lathe(((zc-.07, .001), (zc-.06, .07), (zc-.02, .13)), 12, 'iron', .3))
    for i in range(15): a = i*2.4; r = .15*math.sqrt(i/15); g['glow'].append(box((r*math.cos(a), r*math.sin(a), zc+.02+.10*(1-r/.15)+R.uniform(0, .05)), (.085, .07, .065), 'glow', .018, (R.gauss(0, .5), R.gauss(0, .5), a), .5))
    return g
build('Kago41', kago())
def zen():      # 朱の膳。素材を納める七つの器
    g = GG(); s = g['shu']; a, b = .46, .32; c = .10; z = .34
    o8 = lambda e, z: [(x*(1+e/a), y*(1+e/b), z) for x, y in ((-a+c, -b), (a-c, -b), (a, -b+c), (a, b-c), (a-c, b), (-a+c, b), (-a, b-c), (-a, -b+c))]
    def sw(r, m='shu'): o = sweep('z', r, M(m), cap=True, smooth=False); cube(o, .8); return fix(o)
    s += [sw([o8(0, z), o8(0, z+.03)]), sw([o8(-.01, z-.05), o8(-.01, z)])]
    Q = o8(.0, z+.06)
    for i in range(8): p, q = Vector(Q[i]), Vector(Q[(i+1) % 8]); m = (p+q)/2; s.append(box(tuple(m), ((q-p).length+.02, .022, .075), 'shu', .006, (0, 0, math.atan2(q.y-p.y, q.x-p.x)), .8, 0))
    for x in (-1, 1):
        for y in (-1, 1): s += [tube([(x*(a-.09), y*(b-.07), z-.02), (x*(a-.085), y*(b-.065), .20), (x*(a-.05), y*(b-.04), .02)], (.040, .030, .038), 'shu', 4, .5)]
    for x, y, r in ((-.27, .13, .085), (.0, .17, .062), (.27, .13, .085), (0, .0, .085), (-.27, -.10, .085), (.0, -.18, .062), (.27, -.10, .085)): g['koke'].append(lathe(((z+.03, .001), (z+.03, r*.55), (z+.055, r*.9), (z+.075, r), (z+.07, r*.86), (z+.045, r*.5), (z+.043, .001)), 14, 'koke', .5, (x, y)))
    return g
build('Zen41', zen())
LOOK and [put(*q) for q in (('Dan41', 0, 0, 0), ('Yane41', 0, 0, 0), ('Shime41', 0, 0, 0), ('Dai41', 0, .35, DZ), ('Hachi41', 0, .35, DZ+.885), ('Kake41', .35, -.75, DZ), ('Kana41', 5.3, -3, 0, 200), ('Kago41', 6.6, -3.2, 0), ('Zen41', 5.4, -4.4, 0, 20))]
LOOK and [put('Cho41', x*3.15, y*2.45, DZ+PT_-.42) for x in (-1, 1) for y in (-1, 1)]
LIGHT += [(0, .2, 2.4, 10, 1.3)]
FAR0 = (0, 0, -300)
VIEWS = dict(a=((-9, -15.6, 4.4), (.3, 0, 3.0), 36, (-2.2, -4.2, 0)), b=((5.8, -6.9, 1.9), (5.7, -3.3, .7), 36, FAR0), c=((11, -7, 6.5), (0, 0, 3.4), 36, FAR0), d=((.2, -7.2, 2.0), (0, 0, 2.3), 24, FAR0))
