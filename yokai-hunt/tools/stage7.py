# 七章　忘れ浜。漁村 → 潮の道 → 干潟 → 船の墓場（場所だけ。画像待ち）→ 灯台 → 沖の岩。見本は art/raw/key_ch7.jpg。水面は、各自の画面が潮に合わせて上げ下げする
H = [(-240, .1), (-166, .1), (-154, -1.0), (-146, -1.75), (-117, -1.75), (-112, -1.5), (-50, -1.4), (-30, 3.3), (-8, 3.3), (16, .1), (120, .1), (140, 11.), (240, 11.)]
TIDE = dict(high=-.75, low=-2.05); WATER = TIDE[os.environ.get('LEVEL', 'low')]; SHELL = -1.55      # 満ち潮・引き潮の水面と、フジツボの下端
MURA, HAMA, HIGATA, HAKA, TODAI, IWA = (0, -181, 9.), (0, -155, 7.), (0, -98, 16.5), (0, -62, 13.), (0, -19, 9.), (0, 44, 18.)
CLEAR = [(0, -208, 4.5), MURA, HAMA, HIGATA, HAKA, TODAI, IWA, (0, 172, 3.7)]
CORR = [(0, -212, 0, -181, 3.0), (0, -181, 0, -155, 3.4), (0, -155, 0, -98, 2.4), (0, -98, 0, -62, 4.0), (0, -62, 0, -19, 2.9), (0, -19, 0, 44, 2.6)]
DS, FLAT, DEEP = (-23, -13, 21, 19), -1.93, -4.4      # 岬の丘（真ん中と半径）／引き潮で顔を出す泥の高さ／沖の深さ
def oka(x, y): q = math.hypot((x-DS[0])/DS[2], (y-DS[1])/DS[3]); return -3.4+9.4*sm((1.06-q)/.42)+.9*sm((1-q)/.8)+.25*wob(x*1.3, y*1.3)-7*sm((x+12.5)/5)
def land(x, y):
    d = sd(x, y); z = hy(y)+.03*wob(x*2.4, y*2.4); mura = sm((-155.5-y)/6); near = sm((y+162)/8)*sm((-52-y)/12); w = 24*near+1.; lo = min(z, FLAT+.07*wob(x*.9, y*.9)); sea = z+(lo-z)*sm((d-.7)/(2.6+4*near)); sea += (DEEP-sea)*sm((d-w)/9)
    hill = z+.12*wob(x, y)*sm(d/3)+7.5*sm((d-15)/26)*(.75+.25*math.sin(x*.12+y*.07)); return sea*(1-mura)+hill*mura
IKE = (HAKA[0]+11.4*math.cos(math.radians(28)), HAKA[1]+11.4*math.sin(math.radians(28)))      # 船底の名を映す水たまり。下をくり抜き、上下を逆にした舟を沈めて、水面から透かす
def landp(x, y): return land(x, y)-6*(math.hypot(x-IKE[0], y-IKE[1]) < 8.4)
for i, (a, b) in enumerate(((-236, -160), (-160, -84), (-84, -8), (-8, 74))): ground(f'Land{i}', -58, 58, a, b, 'iso' if i == 3 else 'higata', 1.15, 6.4 if i < 3 else 3.4, landp)
ground('Oka', DS[0]-24, -7, DS[1]-22, DS[1]+22, 'oka', 1.05, 3.4, oka)
for n_, s_, sd_, m_ in (('Edge', (.52, .36, .26), 3, 'iso'), ('EdgeB', (.36, .30, .20), 9, 'iso'), ('Boulder', (1.2, 1.0, .8), 12, 'iso'), ('Iso', (3.4, 2.8, 2.6), 21, 'iso'), ('IsoB', (2.6, 3.4, 3.8), 33, 'iso'), ('Yama', (15, 11, 9), 41, 'oka')): rock2(n_, s_, sd_, m_, 3 if s_[0] < 2 else 4, sc=1.4 if s_[0] < 1 else 3.0 if s_[0] < 9 else 5., amp=.05 if s_[0] < 2 else .10, k=11 if s_[0] < 2 else 26, hs=(.6, .95) if s_[0] < 2 else (.66, 1.02))
N_ = random.gauss
# ---------- 漁師の家：かやぶきに石を載せ、竹竿で押さえる ----------
def gable(W, D, z0, z1, th=.42, skin='kaya', sc=2.2):      # 二方へ流れる屋根。棟は x に沿う
    out = []; nx, nt = 14, 7
    for s_ in (-1, 1):
        P = lambda i, j, k: (-W/2+W*i/nx, s_*D/2*(1-j/nt), z0+(z1-z0)*(j/nt)**.94-.05*math.sin(i/nx*math.pi)*(1+j/nt)-k*th*(1-.35*j/nt)+(.035*math.sin(i*2.3+j*1.7) if k == 0 else 0)); V = [P(i, j, k) for k in (0, 1) for j in range(nt+1) for i in range(nx+1)]; I = lambda i, j, k: k*(nt+1)*(nx+1)+j*(nx+1)+i; F = [(I(i, j, k), I(i+1, j, k), I(i+1, j+1, k), I(i, j+1, k)) for k in (0, 1) for j in range(nt) for i in range(nx)]+[(I(i, 0, 0), I(i, 0, 1), I(i+1, 0, 1), I(i+1, 0, 0)) for i in range(nx)]+[(I(q, j, 0), I(q, j+1, 0), I(q, j+1, 1), I(q, j, 1)) for q in (0, nx) for j in range(nt)]
        o = fix(mesh('r', V, F, mat=M(skin))); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/sc, (c.y*s_*1.15+c.z*.4)/sc)); out.append(o)
    return out, lambda x, t, s_: (x, s_*D/2*(1-t), z0+(z1-z0)*t**.94)
def stone(p, r): o = rock_(p, r); return o
def rock_(p, r):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1); o = bpy.context.view_layer.objects.active; k = random.uniform(0, 6)
    for v in o.data.vertices: c = Vector(v.co); f = 1+.13*math.sin(c.x*3+k)+.1*math.sin(c.y*4+c.z*3+k); v.co = Vector((c.x*r*1.25*f, c.y*r*f, c.z*r*.68*f))
    o.data.materials.clear(); o.data.materials.append(M('iwa')); cube(o, .9); o.location = p; o.rotation_euler = (0, 0, k); return o
def lattice(g, x0, x1, y, z0, z1, n, side=False):
    f = lambda x, z: (y, x, z) if side else (x, y, z); w = lambda a, b: (b, a) if side else (a, b)
    for i in range(n): x = x0+(x1-x0)*(i+.5)/n; g.append(box(f(x, (z0+z1)/2), (*w(.045, .05), z1-z0), 'plank', 0, sc=1.2))
    for z in (z0, (z0+z1)/2, z1): g.append(box(f((x0+x1)/2, z), (*w(x1-x0+.1, .07), .07), 'plank', 0, sc=1.2, along=1 if side else 0))
def house(n, W, D, door, win):      # 正面は -y。土間庇が前へ出る
    g = G_('plank', 'ita', 'plaster', 'kaya', 'iwa', 'straw'); hh = 2.35; hw, hd = W/2, D/2
    xs = np.linspace(-hw, hw, int(W/1.7)+1); ys = np.linspace(-hd, hd, int(D/1.8)+1)
    for x in xs: g['plank'] += [P_((x, q*hd, hh/2-.2), (.17, .17, hh+.4), .012) for q in (-1, 1)]
    for y in ys[1:-1]: g['plank'] += [P_((q*hw, y, hh/2-.2), (.16, .16, hh+.4), .012) for q in (-1, 1)]
    g['plank'] += [P_((0, q*hd, z), (W+.2, .13, .15), .01, along=0) for q in (-1, 1) for z in (hh-.05, .98, .08)]+[box((q*hw, 0, z), (.13, D+.1, .15), 'plank', .01, sc=1.2, along=1) for q in (-1, 1) for z in (hh-.05, .98, .08)]
    for q in (-1, 1):
        g['plaster'].append(box((q*hw, 0, 1.66), (.07, D-.1, 1.3), 'plaster', 0, sc=2.2)); g['ita'] += boards(-hd, hd, q*(hw+.03), True, -.15, .95, .02, .26, 'ita')
        v = [(q*hw, -hd-.1, hh), (q*hw, hd+.1, hh), (q*hw, 0, hh+D*.36)]; o = mesh('t', v, [(0, 1, 2) if q > 0 else (2, 1, 0)], mat=M('ita')); o.data.uv_layers.new(); cube(o, 1.5); g['ita'].append(o); g['plank'].append(P_((q*(hw+.03), 0, hh+D*.17), (.14, .14, D*.34)))
    g['plaster'].append(box((0, hd, 1.66), (W-.1, .07, 1.3), 'plaster', 0, sc=2.2)); g['ita'] += boards(-hw, hw, hd+.03, False, -.15, .95, .02, .26, 'ita')
    a, b = door; c, e = win      # 前：戸と窓の間だけ壁
    for x0, x1 in ((-hw, min(a, c)), (min(b, e), max(a, c)), (max(b, e), hw)):
        if x1-x0 > .2: g['plaster'].append(box(((x0+x1)/2, -hd, 1.66), (x1-x0, .07, 1.3), 'plaster', 0, sc=2.2))
    for x0, x1 in ((-hw, a), (b, hw)): g['ita'] += boards(x0, x1, -hd-.03, False, -.15, .95, .02, .26, 'ita')
    g['plaster'] += [box(((c+e)/2, -hd, 1.12), (e-c, .07, .24), 'plaster', 0, sc=2.2), box(((c+e)/2, -hd, 2.16), (e-c, .07, .30), 'plaster', 0, sc=2.2)]; g['ita'].append(box(((c+e)/2, -hd+.16, 1.6), (e-c, .04, .9), 'ita', 0, sc=1.6)); lattice(g['plank'], c, e, -hd-.03, 1.22, 2.0, int((e-c)/.16)); g['ita'].append(box(((a+b)/2, -hd+.05, 1.1), (b-a, .04, 2.2), 'ita', 0, sc=1.6)); lattice(g['plank'], a, (a+b)/2-.02, -hd-.03, .95, 2.05, int((b-a)/.32)); lattice(g['plank'], (a+b)/2+.02, b, -hd-.07, .95, 2.05, int((b-a)/.32)); g['ita'] += boards(a, b, -hd-.05, False, .02, .95, 0, .3, 'ita')
    R, at = gable(W+1.3, D+1.5, hh-.05, hh+D*.42); g['kaya'] += R; zr = hh+D*.42
    for s_ in (-1, 1):
        for t in (.12, .34, .56, .78): p = [Vector(at(x, t, s_))+Vector((0, 0, .06+N_(0, .02))) for x in np.linspace(-W/2-.75, W/2+.75, 6)]; g['plank'].append(tube(p, .042, 'plank', 6, .9))
        for x in np.arange(-W/2-.35, W/2+.5, 1.15): p = [Vector(at(x, t, s_))+Vector((N_(0, .03), 0, .10)) for t in (.03, .35, .7)]+[Vector((x, -s_*.38, zr+.40))]; g['plank'].append(tube(p, .04, 'plank', 6, .9))
        for t in (.16, .38, .60):
            for x in np.arange(-W/2-.2, W/2+.3, 1.05): g['iwa'].append(rock_(tuple(Vector(at(x+N_(0, .16), t+.02, s_))+Vector((0, 0, .20))), random.uniform(.13, .21)))
    g['plank'] += [tube([(-W/2-.8, 0, zr+.12), (0, 0, zr+.09), (W/2+.8, 0, zr+.12)], .075, 'plank', 7, .9)]
    ex = 1.55      # 板の庇
    for x in np.linspace(-hw+.15, hw-.15, max(3, int(W/2.4)+1)): g['plank'] += [P_((x, -hd-ex, .95), (.14, .14, 2.3), .012), P_((x, -hd-ex/2, 2.18), (.10, ex+.5, .10), 0, (.17, 0, 0), along=1)]
    g['plank'].append(P_((0, -hd-ex, 2.04), (W, .13, .14), .01, along=0)); k = int((W+.5)/.30)
    for i in range(k): g['ita'].append(box((-W/2-.25+(i+.5)*(W+.5)/k, -hd-ex/2-.12, 2.27+N_(0, .012)), ((W+.5)/k*1.05, ex+.75, .035), 'ita', 0, (.17+N_(0, .01), 0, N_(0, .012)), 1.5))
    g['plank'] += [tube([(-W/2-.3, y, z), (W/2+.3, y, z)], .032, 'plank', 6) for y, z in ((-hd-ex*.95, 2.14), (-hd-ex*.3, 2.32))]
    g['ita'] += [box((min(e+.1, hw-.7), -hd-.42, .43), (1.35, .34, .06), 'ita', .006, sc=1.4, along=0)]+[P_((min(e+.1, hw-.7)+q*.5, -hd-.42, .2), (.07, .28, .42), 0, m='ita') for q in (-1, 1)]
    for i in range(3): g['ita'].append(box((hw+.34+i*.05, -hd+.5+i*.42, 1.05), (.05, .26, 2.3+.2*i), 'ita', 0, (0, .22, N_(0, .06)), 1.5))
    build(n, g)
house('Ie', 8.0, 5.8, (-.4, 1.7), (2.2, 3.5)); house('IeB', 6.2, 5.0, (-2.3, -.4), (.5, 2.2))
part('Chouchin7', 'glow', [lathe(((-.25, .10), (-.22, .165), (-.10, .195), (.10, .195), (.22, .165), (.25, .10)), 14, 'glow', .5)]); part('Chouchin7', 'plank', [lathe(((z, .01), (z, .115), (z+.05, .115), (z+.05, .01)), 12, 'plank', .5) for z in (-.29, .24)]+[tube([(0, 0, .28), (0, 0, .62)], .01, 'plank', 5)]+[lathe(((z-.006, .19-abs(z)**2*1.4), (z, .203-abs(z)**2*1.4), (z+.006, .19-abs(z)**2*1.4)), 14, 'plank', .5) for z in np.linspace(-.18, .18, 6)])
# 網干し・桶・籠・浮き
def netrack():
    g = G_('plank', 'straw'); W = 3.4
    for q in (-1, 1): g['plank'] += [tube([(q*W/2, s_*.75, -.1), (q*W/2+N_(0, .03), 0, 2.15), (q*W/2, -s_*.14, 2.5)], .05, 'plank', 7) for s_ in (-1, 1)]
    g['plank'].append(tube([(-W/2-.4, 0, 2.18), (0, 0, 2.13), (W/2+.4, 0, 2.18)], .042, 'plank', 7)); Q = lambda u, v: (-W/2+.15+(W-.3)*u, .05*math.sin(u*9+v*3)+.16*v, 2.14-(1.55+.30*math.sin(u*math.pi*2.2+.5))*v-.10*abs(math.sin(u*math.pi*4)))
    n = 22; m = 11
    for i in range(-m, n):
        for e in (0, 1):
            p = [Q((i+j if e == 0 else n-(i+j))/n, j/m) for j in range(m+1) if 0 <= i+j <= n]
            if len(p) > 1: g['straw'].append(tube(p, .0075, 'straw', 3, .3, False))
    return build('Amihoshi', g)
netrack()
g = G_('ita', 'straw'); g['ita'] += [lathe(((0, .25), (.02, .27), (.36, .31), (.62, .29), (.62, .25), (.50, .25)), 16, 'ita', .7)]; g['straw'] += [tube([(r*math.cos(t), r*math.sin(t), z) for t in np.linspace(0, 6.283, 17)], .014, 'straw', 5, .4, False) for z, r in ((.10, .29), (.50, .312))]; build('Oke', g)
g = G_('straw'); g['straw'] += [tube([(r*math.cos(t), r*math.sin(t), z+.012*math.sin(t*9+i*3)) for t in np.linspace(0, 6.283, 19)], .020, 'straw', 4, .4, False) for i, (z, r) in enumerate(((.02, .30), (.07, .34), (.12, .37), (.17, .39), (.22, .405), (.27, .415), (.32, .42), (.37, .42)))]+[lathe(((.0, .01), (.01, .30)), 14, 'straw', .5), lathe(((.02, .30), (.20, .39), (.38, .41)), 16, 'straw', .5), lathe(((.38, .40), (.20, .38), (.05, .29)), 16, 'straw', .5)]; build('Kago', g)
# ---------- 杭：フジツボは、水に浸かる高さにだけ付く ----------
for n_, r_, top, seed_ in (('Kui7', .17, 1.55, 1), ('Kui7b', .13, 1.15, 2), ('Kui7c', .20, 1.9, 3)):      # 杭の 0 は、潮の道の地面（-1.75）
    q = np.random.default_rng(seed_); ln = q.normal(0, .05, 2); zs = [-1.2, 0, top*.4, top*.8, top]; rs = [r_*1.08, r_*1.05, r_, r_*.93, r_*.86]; axis = lambda z: (ln[0]*z, ln[1]*z, z); part(n_, 'plank', [tube([axis(z) for z in zs], rs, 'plank', 11, 1.0)]); ps = []; lo_, hi_ = SHELL+1.75, TIDE['high']+1.75
    zz = np.linspace(lo_, hi_, 9); sl = sweep('f', [[tuple(Vector(axis(z))+Vector((math.cos(t), math.sin(t), 0))*r_*(1.10+.05*math.sin(t*3+z*9+seed_)-(.10 if i in (0, 8) else 0))) for t in np.arange(12)*math.pi/6] for i, z in enumerate(zz)], M('fuji'), cap=False); uvs(sl, lambda u, v, c, q_: (u*2, c.z/.55)); ps.append(sl)
    for _ in range(62):      # 縁からこぼれるように付く、一つずつの貝
        z = q.uniform(lo_-.0, hi_+.10); a = q.uniform(0, 6.283); s_ = q.uniform(.012, .028); c = Vector(axis(z))+Vector((math.cos(a), math.sin(a), 0))*r_*(1.10 if z < hi_ else 1.0); d = Vector((math.cos(a), math.sin(a), .25)).normalized(); u = d.cross(Vector((0, 0, 1))).normalized(); v = d.cross(u); R1 = [tuple(c+(u*math.cos(t)+v*math.sin(t))*s_*k+d*h_) for k, h_ in ((1.2, -.012), (.6, s_*.9), (.42, s_*.6)) for t in np.arange(6)*math.pi/3]; o = mesh('b', R1, [(i*6+j, i*6+(j+1) % 6, i*6+6+(j+1) % 6, i*6+6+j) for i in (0, 1) for j in range(6)], mat=M('fuji')); o.data.uv_layers.new(); cube(o, 1.6); ps.append(fix(o))
    part(n_, 'fuji', ps)
# ---------- 松：海風で傾いた、岬の木 ----------
def matsu(n, seed_, h_):
    q = np.random.default_rng(seed_); p = [Vector((.10*h_*math.sin(t*2.2+seed_)*t, .16*h_*t*t, h_*t)) for t in np.linspace(0, 1, 7)]; g = [tube([p[0]-Vector((0, 0, .5))]+p, [.05*h_, .042*h_, .036*h_, .030*h_, .024*h_, .017*h_, .011*h_, .005*h_], 'bark', 8, 1.2)]; cs = []
    for i in range(11):
        t = .42+.56*i/10; k = t*5.99; j = int(k); b_ = p[j].lerp(p[j+1], k-j); a = i*2.4+q.uniform(-.3, .3); L_ = h_*(.40-.26*t)*q.uniform(.8, 1.2); d = Vector((math.cos(a), math.sin(a), .10)); e = b_+d*L_; g.append(tube([b_, b_+d*L_*.5-Vector((0, 0, .03*h_)), e], [.013*h_, .009*h_, .004*h_], 'bark', 5, .9))
        for _ in range(17): c = b_+d*L_*q.uniform(.30, 1.08)+Vector((q.normal(0, .035*h_), q.normal(0, .035*h_), q.uniform(-.01, .05)*h_)); f = q.uniform(0, 6.28); w = h_*q.uniform(.17, .25); cs.append((tuple(c), Vector((math.cos(f), math.sin(f), q.normal(0, .2)))*w, Vector((-math.sin(f)*q.uniform(-.6, .6), math.cos(f)*q.uniform(-.6, .6), q.uniform(-.5, .75)))*w, int(q.integers(4))))
    part(n, 'bark', g); part(n, 'frond', [cards(cs, 'frond')])
matsu('Matsu', 3, 5.2); matsu('MatsuB', 8, 3.8)
# ---------- 舟 ----------
def boat7(n, L_, W_, dep, mast=False, broken=0):
    k = 23; hull = []; g = G_('ita', 'plank', 'straw')
    for j in range(k):
        u = j/(k-1)*2-1; w = W_/2*(1-abs(u)**2.8*.86); z0 = .55*dep*max(0, abs(u)-.25)**2*(1.5 if u > 0 else .9); h_ = dep*(1+.42*u*u+(.35*max(0, u-.6)/.4)); y = u*L_/2+(.30*max(0, u-.7)); hull.append([(-w, y, z0+h_), (-w*.90, y, z0+h_*.55), (-w*.62, y, z0+.12), (0, y, z0), (w*.62, y, z0+.12), (w*.90, y, z0+h_*.55), (w, y, z0+h_), (w-.07, y, z0+h_), (w*.86-.05, y, z0+h_*.55), (w*.58, y, z0+.19), (0, y, z0+.08), (-w*.58, y, z0+.19), (-w*.86+.05, y, z0+h_*.55), (-w+.07, y, z0+h_)])
    o = fix(sweep('b', hull, M('ita'), smooth=False)); cube(o, 1.5); g['ita'].append(o)
    for s_ in (-1, 1): g['plank'] += [tube([(s_*hull[j][6][0]*(1.02 if t else 1.), hull[j][6][1], hull[j][6][2]-.02-t*dep*.34) for j in range(0, k, 2)], .045 if t == 0 else .026, 'plank', 6, .9) for t in (0, 1)]
    for j in range(3, k-2, 3): w = hull[j][6][0]; g['plank'].append(tube([(hull[j][13][0], hull[j][0][1], hull[j][13][2]-.05), (hull[j][11][0], hull[j][0][1], hull[j][11][2]+.03), (hull[j][9][0], hull[j][0][1], hull[j][9][2]+.03), (hull[j][7][0], hull[j][0][1], hull[j][7][2]-.05)], .035, 'plank', 5, .8))
    for u in (-.55, -.05, .45): j = int((u+1)/2*(k-1)); g['ita'].append(box((0, hull[j][0][1], hull[j][0][2]-.12), (hull[j][6][0]*1.9, .27, .05), 'ita', 0, sc=1.4, along=0))
    if mast: g['plank'].append(tube([(0, -.2, .1), (.12, .1, dep+1.4), (.30, .5, dep+2.9)], [.075, .06, .035], 'plank', 7)); g['straw'] += [tube([(.28, .46, dep+2.7), (q*W_*.44, a, dep*1.02)], .010, 'straw', 4, .3) for q, a in ((-1, -.9), (1, -.7), (0, L_*.46))]
    build(n, g)
boat7('Fune', 6.4, 1.75, .62, True); boat7('FuneB', 4.9, 1.45, .52)
# ---------- 船の墓場：見本は key_ch7_haka.jpg と ch7_fune.jpg ----------
def SETS_OBJ(st, m): return [K[st+m.capitalize()]]
def flip(o):      # 水に映った姿：上下を逆にし、面の向きも返す
    q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q)
    for v in q.data.vertices: v.co.z = -v.co.z
    q.data.flip_normals(); return q
def fune_hull(u):      # 伏せた舟の断面。u: -1 艫 〜 1 舳先。返すのは 縁・角・竜骨 の (幅, 高さ)
    a = max(0, (u-.15)/.85); w = .98*(1-a**2.3)*(1-.10*max(0, -u)**2); low = .40-.10*max(0, -u)**2-.36*a**2.4; top = 1.22-.06*u*u-1.02*max(0, (u-.45)/.55)**2.3; ch = low+(top-low)*.74
    return (w, low), (w*.80, ch), (.035, top)
def fune7():
    g = G_('ita', 'plank', 'fuji', 'iron'); L_, k = 6.3, 25; U = [i/(k-1)*2-1 for i in range(k)]; q = np.random.default_rng(7)
    for s_ in (-1, 1):
        def P(u, t, lift=0.):      # t: 0 縁 → 1 角 → 2 竜骨
            a, b, c = fune_hull(u); (x0, z0), (x1, z1), e = (a, b, t) if t <= 1 else (b, c, t-1); d = Vector((z1-z0, 0, x0-x1)).normalized() if abs(z1-z0)+abs(x0-x1) > 1e-6 else Vector((1, 0, 0)); return Vector((s_*(x0+(x1-x0)*e+d.x*lift), u*L_/2, z0+(z1-z0)*e+d.z*lift))
        for a, b in ((0, .36), (.33, .69), (.66, 1.02), (1., 1.52), (1.48, 2.)):      # 板を一枚ずつ、鎧張りに
            V = [tuple(P(u, t, l)) for t, l in ((a, .026), (b, .008), (b, -.03), (a, -.03)) for u in U]; F = [(j*k+i, j*k+i+1, ((j+1) % 4)*k+i+1, ((j+1) % 4)*k+i) for j in range(4) for i in range(k-1)]+[(0, k, 2*k, 3*k), (k-1, 2*k-1, 3*k-1, 4*k-1)]
            o = fix(mesh('it', V, F, mat=M('ita'), smooth=False)); o.data.uv_layers.new(); h_ = q.uniform(0, 1); uvs(o, lambda u, v, c, n, a=a, h_=h_: (c.y/1.7+h_, (abs(c.x)*.6-c.z)/1.7+h_)); g['ita'].append(o)
        g['plank'].append(tube([P(u, 0, .05) for u in U], .055, 'plank', 6, .9))
        for u in (-.86, -.45, -.05, .35, .62):      # 鉄の鋲
            for t in (.18, .52, .86, 1.3): c = P(u, t, .045); g['iron'].append(lathe(((c.z-.012, .004), (c.z, .022), (c.z+.012, .004)), 6, 'iron', .3, (c.x, c.y)))
        for uc, tc, n in ((-.72, .12, 26), (-.30, .10, 9), (.28, .10, 16), (.66, .12, 22), (-.62, .92, 20)):      # フジツボ
            for _ in range(n):
                u, t = uc+q.normal(0, .07), max(.02, tc+q.normal(0, .06)); c = P(u, t, .04); d = Vector((s_*.9, 0, .45)).normalized(); e = Vector((0, 1, 0)); f = d.cross(e); r = q.uniform(.016, .034); R1 = [tuple(c+(e*math.cos(i*1.047)+f*math.sin(i*1.047))*r*m_+d*h_) for m_, h_ in ((1.25, -.01), (.62, r*.9), (.40, r*.55)) for i in range(6)]
                o = mesh('b', R1, [(j*6+i, j*6+(i+1) % 6, j*6+6+(i+1) % 6, j*6+6+i) for j in range(2) for i in range(6)]+[(12, 13, 14, 15, 16, 17)], mat=M('fuji')); o.data.uv_layers.new(); cube(o, .5); g['fuji'].append(o)
    kz = [(0, u*L_/2, fune_hull(u)[2][1]+.035) for u in U]; o = fix(sweep('k', [[(-.05, y-(.03 if i == k-1 else 0), z-.10), (.05, y, z-.10), (.05, y, z+.04), (-.05, y, z+.04)] for i, (_, y, z) in enumerate(kz)], M('plank'), smooth=False)); cube(o, 1.2); g['plank'].append(o)
    a, b, c = fune_hull(-1); y = -L_/2+.30; o = fix(mesh('tr', [(x, yy, z) for yy in (y, y+.05) for x, z in ((-a[0], a[1]), (a[0], a[1]), (b[0], b[1]), (0, c[1]), (-b[0], b[1]))], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)], mat=M('ita'))); o.data.uv_layers.new(); cube(o, 1.4); g['ita'].append(o)      # 艫の板は、少し内へ入る
    for y in (-1.95, 1.55): g['plank'] += [P_((0, y, .16), (2.35, .34, .34), .015, along=0)]
    build('Fune7', g); FG = [o for k_ in ('ita', 'plank') for o in SETS_OBJ('Fune7', k_)]
    import json      # 船底の名。舟が起きていた時は左右が逆＝伏せた今は、天地が逆。水に映ると、正しく読める
    J_ = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)) if '__file__' in globals() else 'tools', 'ji_nadakichi.json'))); V = []
    for a_, b_ in J_['v']: u = a_*.60/(L_/2)-.12; t = .50-b_*.60/.62; V.append(tuple(P(u, min(1., max(0, t)), .044)))
    o = mesh('na', V, [tuple(f)[::-1] for f in J_['f']], mat=M('plaster'), smooth=False); o.data.uv_layers.new(); cube(o, 1.); part('FuneNa', 'plaster', [o])
    for m_, o in [('ita', FG[0]), ('plank', FG[1]), ('plaster', SETS_OBJ('FuneNa', 'plaster')[0])]: part('FuneM', m_, [flip(o)])
fune7()
def abara7(n, y0, y1, seed_):      # 肋だけになった船。下の板は少し残る
    q = np.random.default_rng(seed_); g = G_('ita', 'plank'); L_ = 8.4; W = lambda u: 1.35*(1-abs(u)**2.4*.85); Z = lambda u: .55*max(0, abs(u)-.2)**2
    ys = np.linspace(y0, y1, int((y1-y0)*L_/2/.62)); g['plank'].append(tube([(0, u*L_/2, Z(u)+.05) for u in np.linspace(y0, y1, 9)], .12, 'plank', 6, 1.))
    for u in ys:
        for s_ in (-1, 1):
            top = q.uniform(1.5, 2.7) if q.random() > .22 else q.uniform(.5, 1.0); w = W(u); p = [(s_*w*math.sin(min(1, t*1.25)*math.pi/2)*(1-.18*max(0, t-.7)/.3), u*L_/2+q.normal(0, .02), Z(u)+top*t**1.7+.05) for t in np.linspace(0, 1, 8)]; g['plank'].append(tube(p, [.085, .08, .078, .075, .07, .062, .052, .03], 'plank', 6, .9))
    for s_ in (-1, 1):
        for t, a, b in ((.34, 0, 1), (.46, .0, .85), (.57, .12, .62), (.68, .2, .45), (.80, .45, .9)):
            uu = np.linspace(y0+(y1-y0)*a, y0+(y1-y0)*(b-q.uniform(0, .12)), 9); V = []
            for u in uu:
                for dt, off in ((0, .06), (.105, .04), (.105, 0), (0, .02)): tt = t+dt; w = W(u)+off; V.append((s_*w*math.sin(min(1, tt*1.25)*math.pi/2), u*L_/2, Z(u)+2.0*tt**1.7+.05))
            o = fix(mesh('p', V, [(i*4+j, i*4+4+j, i*4+4+(j+1) % 4, i*4+(j+1) % 4) for i in range(8) for j in range(4)]+[(0, 1, 2, 3), (35, 34, 33, 32)], mat=M('ita'))); o.data.uv_layers.new(); h_ = q.uniform(0, 1); uvs(o, lambda u, v, c, n_, h_=h_: (c.y/1.7+h_, (c.z+abs(c.x)*.4)/1.7+h_)); g['ita'].append(o)
    build(n, g)
abara7('Abara7', -.95, .12, 4); abara7('Abara7b', -.62, .98, 9)
g = G_('plank', 'straw', 'iron')      # 傾いた帆柱と、角灯
g['plank'] += [tube([(0, 0, -.4), (.10, 0, 1.6), (.26, 0, 3.6)], [.12, .10, .07], 'plank', 8, 1.), tube([(-.35, 0, 3.15), (1.05, 0, 3.42)], .05, 'plank', 6, .9)]; g['iron'] += [tube([(.95, 0, 3.38), (.95, 0, 3.16)], .012, 'iron', 5, .3)]+[lathe(((z, .02), (z, r), (z+.035, r), (z+.035, .02)), 8, 'iron', .4, (.95, 0)) for z, r in ((2.72, .15), (3.08, .17))]+[tube([(.95+.13*math.cos(a), .13*math.sin(a), 2.74), (.95+.13*math.cos(a), .13*math.sin(a), 3.09)], .010, 'iron', 4, .3) for a in np.arange(4)*math.pi/2+.4]
g['straw'] += [tube([(.24, 0, 3.3), (-.9-.35*i, .1*i, .1)], .010, 'straw', 4, .4, False) for i in range(5)]+[tube([(.24-1.14*t, 0, 3.3-3.2*t), (.24-(1.14+1.4)*t, .4*t, 3.3-3.2*t+.25*math.sin(t*3))], .008, 'straw', 4, .4, False) for t in np.linspace(.2, .95, 9)]
build('Hobashira', g); [part('HobashiraM', m_, [flip(K['Hobashira'+m_.capitalize()])]) for m_ in ('plank', 'straw')]; part('KakutoHi', 'glow', [lathe(((2.76, .02), (2.80, .06), (2.90, .085), (3.0, .05), (3.05, .01)), 10, 'glow', .4, (.95, 0))])
part('KakutoHiM', 'glow', [flip(K['KakutoHiGlow'])])
def ukidama(r=.21):      # 緑の硝子の浮き玉。網で包む
    g = G_('mizu', 'straw'); g['mizu'].append(lathe([(r-r*math.cos(t), max(.004, r*math.sin(t))) for t in np.linspace(0, math.pi, 11)], 16, 'mizu', .6))
    for i in range(6): a = i*math.pi/6; g['straw'].append(tube([(1.03*r*math.sin(t)*math.cos(a+.5*math.sin(t)), 1.03*r*math.sin(t)*math.sin(a+.5*math.sin(t)), r-1.03*r*math.cos(t)) for t in np.linspace(0, 2*math.pi, 21)], .009, 'straw', 4, .3, False))
    g['straw'] += [tube([(1.03*r*c*math.cos(t), 1.03*r*c*math.sin(t), r+1.03*r*h_) for t in np.linspace(0, 6.283, 17)], .009, 'straw', 4, .3, False) for c, h_ in ((.86, .5), (1., 0), (.86, -.5))]+[tube([(0, 0, 2*r), (.05, .02, 2*r+.10), (.02, .10, 2*r+.05)], .018, 'straw', 5, .3)]; build('Ukidama', g)
ukidama()
g = G_('straw')      # 浜に投げ出された綱
q = np.random.default_rng(5); g['straw'] += [tube([((.42+.05*math.sin(t*1.7)-.012*t)*math.cos(t), (.42+.05*math.sin(t*1.7)-.012*t)*math.sin(t)*.8, .035+.010*t*(t < 13)) for t in np.linspace(0, 15, 60)]+[(.9, .3, .03), (1.5, .1, .03), (2.0, .5, .03), (2.7, .3, .03)], .030, 'straw', 5, .4)]; build('Tsuna7', g)
g = G_('ita'); g['ita'] += [tube([(0, -1.5, .05), (0, .6, .07)], .032, 'ita', 6, .9), box((0, 1.15, .07), (.19, 1.2, .035), 'ita', .01, sc=1.5, along=1)]; build('Kai7', g)
# ---------- 灯台：板張りの八角の塔。回廊、灯りの間、反りのある屋根 ----------
def oct(z, r, off=math.pi/8): return [(r*math.cos(off+i*math.pi/4), r*math.sin(off+i*math.pi/4), z) for i in range(8)]
g = G_('ita', 'plank', 'kawara', 'koke', 'shoji', 'iron'); Zt = 10.4; r0, r1 = 3.1, 1.75; g['koke'].append(lathe(((-1.2, r0+.75), (.55, r0+.55), (.58, r0+.3), (.58, .5)), 24, 'koke', 2.4, sm=False)); pr = lambda z: r0+(r1-r0)*(z/Zt)**.86
for i in range(8):      # 面ごとに、横板を重ねる
    a0, a1 = [math.pi/8+(i+q)*math.pi/4 for q in (0, 1)]; k = 30
    for j in range(k): z0, z1 = .5+(Zt-.5)*j/k, .5+(Zt-.5)*(j+1.12)/k; q0, q1 = pr(z0)+.045, pr(min(z1, Zt)); V = [(q0*math.cos(a0), q0*math.sin(a0), z0), (q0*math.cos(a1), q0*math.sin(a1), z0), (q1*math.cos(a1), q1*math.sin(a1), z1), (q1*math.cos(a0), q1*math.sin(a0), z1), (q0*.985*math.cos(a0), q0*.985*math.sin(a0), z0), (q0*.985*math.cos(a1), q0*.985*math.sin(a1), z0)]; o = mesh('w', V, [(0, 1, 2, 3), (4, 5, 1, 0)], mat=M('ita')); o.data.uv_layers.new(); dx, dy = math.cos(a1)-math.cos(a0), math.sin(a1)-math.sin(a0); of = random.random()*3; uvs(o, lambda u, v, c, q: ((c.x*dx+c.y*dy)/1.15+of, c.z/.9+of*.37)); g['ita'].append(o)
    g['plank'].append(tube([(pr(z)*1.02*math.cos(a0), pr(z)*1.02*math.sin(a0), z) for z in np.linspace(.4, Zt, 6)], .11, 'plank', 6))
def deck(z, r, w): 
    g['plank'] += [tube([(q[0], q[1], z+dz) for q in oct(0, r, math.pi/8)]+[(oct(0, r)[0][0], oct(0, r)[0][1], z+dz)], t_, 'plank', 6, 1., False) for dz, t_ in ((-.06, .10), (.95, .05), (.52, .035))]; g['ita'].append(lathe(((z-.05, .3), (z-.05, r+.05), (z+.03, r+.05), (z+.03, .3)), 8, 'ita', 1.4, sm=False))
    for i in range(24): a = i*math.pi/12+math.pi/8; f = r*math.cos(math.pi/8)/math.cos(((a-math.pi/8) % (math.pi/4))-math.pi/8); g['plank'].append(P_((f*math.cos(a), f*math.sin(a), z+.47), (.07, .07, 1.0), 0, (0, 0, a)))
    for i in range(8): a = i*math.pi/4+math.pi/8; g['plank'].append(tube([(w*math.cos(a), w*math.sin(a), z-1.15), (r*.95*math.cos(a), r*.95*math.sin(a), z-.10)], .075, 'plank', 6))
deck(Zt, 2.75, 1.78)
for i in range(8):      # 灯りの間
    a = i*math.pi/4+math.pi/8; g['plank'].append(P_((1.5*math.cos(a), 1.5*math.sin(a), Zt+1.1), (.15, .15, 2.2), .01, (0, 0, a))); p, q = [Vector((1.5*math.cos(a+t), 1.5*math.sin(a+t), 0)) for t in (0, math.pi/4)]
    for z in (.72, 1.35, 2.12): g['plank'].append(tube([p+Vector((0, 0, Zt+z)), q+Vector((0, 0, Zt+z))], .045, 'plank', 5))
    for t in (.33, .67): c = p.lerp(q, t); g['plank'].append(tube([c+Vector((0, 0, Zt+.72)), c+Vector((0, 0, Zt+2.12))], .026, 'plank', 5))
    m_ = (p+q)/2; g['ita'].append(box((m_.x, m_.y, Zt+.37), (1.1, .05, .70), 'ita', 0, (0, 0, a+math.pi/8+math.pi/2), 1.4))
rf = [[(r*math.cos(t+math.pi/8), r*math.sin(t+math.pi/8), Zt+z+(.16*abs(math.cos(t*4))**6 if r > 2 else 0)) for t in np.arange(32)*math.pi/16] for r, z in ((.3, 1.98), (2.45, 1.98), (2.62, 2.08), (2.58, 2.20), (1.9, 2.52), (1.2, 2.98), (.55, 3.62), (.10, 4.05), (.02, 4.1))]; o = sweep('rf', rf, M('kawara'), smooth=False); uvs(o, lambda u, v, c, q: (u*14, math.hypot(c.x, c.y)/1.5)); g['kawara'].append(o); g['iron'].append(tube([(0, 0, Zt+4.0), (0, 0, Zt+4.4), (0, 0, Zt+4.9)], [.06, .09, .015], 'iron', 7))
a_ = math.pi/2*3; g['plank'] += [P_((q*.62, -pr(1.4)*.93-.10, 1.65), (.14, .16, 2.2), .01) for q in (-1, 1)]+[P_((0, -pr(1.4)*.93-.10, 2.78), (1.5, .18, .16), .01, along=0)]; g['ita'] += boards(-.6, .6, -pr(1.4)*.93-.10, False, .58, 2.72, 0, .24, 'ita'); g['koke'] += [box((0, -pr(0)*.95-.55-i*.36, .40-i*.2), (1.7, .42, .22), 'koke', .03) for i in range(3)]
for z, a in ((5.0, a_), (7.7, a_)): r = pr(z)*.93+.03; g['plank'] += [box((0, -r, z), (.62, .10, .78), 'plank', .01)]
build('Todai', g); part('TodaiHi', 'glow', [lathe(((Zt+.75, .05), (Zt+.80, .30), (Zt+1.15, .42), (Zt+1.6, .36), (Zt+1.85, .08)), 14, 'glow', .5)])
g = G_('plank'); g['plank'] += [P_((0, 0, .45), (.11, .11, 1.3)), P_((2.0, 0, .45), (.11, .11, 1.3))]+[tube([(-.1, N_(0, .02), z), (1, N_(0, .03), z-.03), (2.1, 0, z)], .038, 'plank', 6) for z in (.55, .95)]; build('Saku', g)
for n_, s_ in (('Reed', 1.), ('ReedB', .7)): cs = [((N_(0, .32), N_(0, .32), -.1), Vector((math.cos(a), math.sin(a), 0))*.62*s_, Vector((N_(0, .12), N_(0, .12), random.uniform(1.0, 1.6)*s_)), random.randrange(4)) for a in np.arange(7)*.9]; part(n_, 'ashi', [cards(cs, 'ashi', 4, 1)])
# 水たまり：泥のくぼみに残った、形の不ぞろいな水。平らで、空を映す
for k_, (rx, ry) in enumerate(((1.7, .8), (1.1, .9), (2.4, 1.0))):
    q = np.random.default_rng(70+k_); f = q.uniform(0, 6.28, 5); R_ = lambda t: 1+.22*math.sin(2*t+f[0])+.17*math.sin(3*t+f[1])+.12*math.sin(5*t+f[2])+.07*math.sin(9*t+f[3]); n = 40; V = [(0, 0, 0)]+[(rx*R_(t)*math.cos(t), ry*R_(t)*math.sin(t), 0) for t in np.arange(n)*2*math.pi/n]; o = mesh('m', V, [(0, 1+i, 1+(i+1) % n) for i in range(n)], mat=M('mizu')); o.data.uv_layers.new(); cube(o, 3.); part(('Tamari', 'TamariB', 'TamariC')[k_], 'mizu', [o])
# ---------- 灯りの間：灯台の中。見本は key_ch7_todai.jpg と ch7_kodougu.jpg。別の所（y 172、高さ 11）に作り、戸口から移る ----------
MA = (0, 172, 11.0); RR = 4.7
def toma():
    g = G_('ita', 'plank', 'straw'); v8 = [Vector((RR*math.cos(math.pi/8+i*math.pi/4), RR*math.sin(math.pi/8+i*math.pi/4), 0)) for i in range(8)]; q = np.random.default_rng(17); hx, hy_, hs = 1.95, -1.75, .62      # 床の口
    w = .30; k = int(2*RR/w)
    for i in range(k):      # 床板。口の所はあける
        x = -RR+(i+.5)*w; e = min(RR*math.cos(math.pi/8), RR*math.cos(math.pi/8)*math.sqrt(2)-abs(x)+w*.6)
        for a, b in (((-e, hy_-hs), (hy_+hs, e)) if abs(x-hx) < hs else ((-e, e),)):
            if b-a > .1: g['ita'].append(box((x, (a+b)/2, -.03+q.normal(0, .003)), (w+.002, b-a, .06), 'ita', 0, sc=1.7, along=1))
    for i in range(8):
        a, b = v8[i], v8[(i+1) % 8]; m = (a+b)/2; n = -m.normalized(); an = math.atan2((b-a).y, (b-a).x); L_ = (b-a).length; g['plank'].append(P_((a.x, a.y, 1.5), (.24, .24, 3.1), .015, (0, 0, math.pi/8+i*math.pi/4)))
        for j in range(12): c = a.lerp(b, (j+.5)/12); g['ita'] += [box((c.x, c.y, z), (L_/12+.004, .045, h), 'ita', 0, (0, 0, an), 1.5) for z, h in ((.48, .96), (2.70, .60))]
        for z, d, h in ((1.0, .26, .10), (.10, .10, .16), (2.36, .16, .16), (3.02, .20, .18)): c = m+n*(.02 if d < .2 else .05); g['plank'].append(P_((c.x, c.y, z), (L_-.1, d, h), .01, (0, 0, an), along=0))
        g['plank'].append(tube([a*1.02+Vector((0, 0, 3.0)), Vector((a.x*.5, a.y*.5, 3.72)), Vector((0, 0, 4.35))], .085, 'plank', 6, 1.))
        g['plank'] += [tube([a*t+Vector((0, 0, 3.06+1.3*(1-t))), b*t+Vector((0, 0, 3.06+1.3*(1-t)))], .045, 'plank', 5, 1.) for t in (.72, .42)]
        V = [tuple(a*1.03+Vector((0, 0, 3.13))), tuple(b*1.03+Vector((0, 0, 3.13))), (0, 0, 4.47)]; o = mesh('y', V, [(1, 0, 2)], mat=M('ita')); o.data.uv_layers.new(); ta = (b-a).normalized(); uvs(o, lambda u, v, c, n_, ta=ta: (c.dot(ta)/1.6, math.hypot(c.x, c.y)/1.6)); g['ita'].append(o)
    g['plank'] += [P_((0, y, 3.06), (2*math.sqrt(max(.1, (RR*.95)**2-y*y)), .17, .20), .012, along=0) for y in (-1.6, 1.6)]
    g['plank'] += [P_((hx+dx*(hs+.05), hy_+dy*(hs+.05), .05), (.12, 2*hs+.22, .12) if dx else (2*hs+.22, .12, .12), .01, along=1 if dx else 0) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]      # 口の枠と、はしご
    g['plank'] += [tube([(hx+s_*.26, hy_-.45, -2.2), (hx+s_*.26, hy_+.42, .85)], .045, 'plank', 6, .9) for s_ in (-1, 1)]+[tube([(hx-.26, hy_-.45+.87*t, -2.2+3.05*t), (hx+.26, hy_-.45+.87*t, -2.2+3.05*t)], .03, 'plank', 5, .9) for t in (.3, .44, .58, .72, .86, .97)]
    build('Toma', g); part('TomaAna', 'mizu', [box((hx, hy_, -1.3), (2.4, 2.4, .04), 'mizu', 0)]+[box((hx+dx*1.2, hy_+dy*1.2, -.68), (.04, 2.4, 1.2) if dx else (2.4, .04, 1.2), 'mizu', 0) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))])
    # 灯の台：八角の台、回す取っ手、鏡、灯の器、しゃ光の板
    g = G_('plank', 'ita', 'iron', 'bronze'); g['plank'] += [lathe(((0, .05), (0, .66), (.12, .66), (.12, .56)), 8, 'plank', .9, sm=False), lathe(((.12, .52), (.80, .38), (.80, .05)), 8, 'ita', .9, sm=False) if 0 else lathe(((.12, .52), (.80, .38), (.80, .05)), 8, 'plank', .9, sm=False), lathe(((.78, .1), (.78, .54), (.92, .56), (.92, .1)), 8, 'plank', .8, sm=False)]
    for i in range(8): a = i*math.pi/4; c = lambda r, z=.85: (r*math.cos(a), r*math.sin(a), z); g['plank'].append(tube([c(.50), c(.62), c(.72), c(.84), c(.88)], [.022, .026, .042, .036, .02], 'plank', 8, .5))
    g['iron'] += [lathe(((.92, .1), (.92, .40), (.96, .42), (.99, .40), (.99, .1)), 24, 'iron', .6), lathe(((.99, .05), (.99, .16), (1.03, .19), (1.13, .19), (1.18, .13), (1.20, .07), (1.24, .075), (1.24, .02)), 20, 'iron', .5)]
    t_ = .16      # 鏡は、灯の手前（-y）に、少し仰向けで立つ
    R_ = lambda r, a, d: (r*math.cos(a), -.36+d+r*math.sin(a)*math.sin(-t_)*0, 1.50+r*math.sin(a))
    rings_ = [[R_(r, a, d) for a in np.arange(28)*2*math.pi/28] for r, d in ((.004, -.075), (.16, -.066), (.30, -.035), (.375, 0), (.40, .004), (.40, -.03), (.30, -.07), (.004, -.11))]; o = fix(sweep('kg', rings_, M('bronze'), cap=False)); o.data.uv_layers.active or o.data.uv_layers.new(); uvs(o, lambda u, v, c, n_: (c.x/.9, c.z/.9)); g['bronze'].append(o)
    g['iron'] += [tube([(s_*.10, -.34, 1.0), (s_*.34, -.36, 1.16), (s_*.45, -.38, 1.40), (s_*.43, -.38, 1.52)], [.03, .028, .024, .03], 'iron', 6, .4) for s_ in (-1, 1)]
    g['iron'] += [tube([(s_*.24, .40, .97), (s_*.24, .40, 1.86)], .018, 'iron', 5, .4) for s_ in (-1, 1)]+[tube([(-.24, .40, 1.86), (.24, .40, 1.86)], .018, 'iron', 5, .4)]; build('Hidai', g)
    g = G_('iron', 'plank'); g['iron'] += [box((0, .40, 1.40), (.44, .025, .62), 'iron', .004, sc=.8), tube([(.20, .40, 1.16), (.34, .30, 1.08)], .016, 'iron', 5, .4)]; g['plank'].append(tube([(.34, .30, 1.08), (.42, .20, 1.03), (.52, .06, .97)], [.02, .032, .022], 'plank', 7, .5)); build('Futa', g)
    part('Hoya', 'mizu', [lathe(((1.24, .07), (1.30, .10), (1.38, .105), (1.50, .06), (1.72, .05)), 18, 'mizu', .5)]); part('TomaHi', 'glow', [lathe(((1.25, .012), (1.30, .034), (1.37, .036), (1.45, .016), (1.51, .003)), 10, 'glow', .3)])
    # 机：日誌・灯明・筆・硯
    g = G_('plank', 'ita', 'iron', 'shoji', 'straw', 'indigo', 'tetsu6'); T_ = lambda c, s, m, **k: g[m].append(box((-2.75+c[0], .05+c[1], c[2]), s, m, .006, sc=1.3, **k)); T_((0, 0, .50), (.95, 1.9, .06), 'ita', along=1)
    for y in (-.78, .78): T_((-.36, y, .25), (.09, .09, .46), 'plank'); T_((.36, y, .25), (.09, .09, .46), 'plank'); T_((0, y, .08), (.80, .07, .07), 'plank', along=0)
    build('Tsukue', g); g = G_('shoji', 'indigo', 'iron', 'plank', 'tetsu6', 'straw', 'ita')
    by, bx, bz = -.10, -2.66, .53; a_ = .16; r2 = lambda x, y: (bx+x*math.cos(a_)-y*math.sin(a_), by+x*math.sin(a_)+y*math.cos(a_))      # 開いた日誌。右の頁は、縁が破れている（読む人は +x 側）
    for s_ in (-1, 1):
        n = 9; rag = [0]*(n+1) if s_ < 0 else [q.uniform(.0, .09) for _ in range(n+1)]; V = []
        for j in range(n+1):
            for i in range(7): u = i/6*(1-(rag[j] if i == 6 else 0)); y = s_*(.004+.27*u); x = -.19+.38*j/n; p = r2(x, y); V.append((p[0], p[1], bz+.022+.020*math.sin(min(1, u*1.6)*math.pi)*(1-u*.4)))
        o = mesh('pg', V, [(j*7+i, j*7+i+1, j*7+8+i, j*7+7+i)[::s_*1] if s_ > 0 else (j*7+i, j*7+7+i, j*7+8+i, j*7+i+1) for j in range(n) for i in range(6)], mat=M('shoji')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n_: (c.x/.7, c.y/.7)); o.data.flip_normals() if sum(p.normal.z*p.area for p in o.data.polygons) < 0 else None; g['shoji'].append(o)
        c = r2(0, s_*.137); g['shoji'].append(box((c[0], c[1], bz+.010), (.375, .265, .018), 'shoji', 0, (0, 0, a_), .7)); g['indigo'].append(box((c[0], c[1], bz-.002+.004), (.41, .285, .006), 'indigo', 0, (0, 0, a_), .6))
    ink = [];      # 頁の字：短・長・短 と 長・短・長 の印だけ
    for s_, w_ in ((-1, 'SLS'), (1, 'LSL')):
        for row in range(3 if s_ < 0 else 2):
            x = -.14
            for ch in w_: l_ = .085 if ch == 'L' else .03; c = r2(x+l_/2, s_*(.07+.065*row)); g['tetsu6'].append(box((c[0], c[1], bz+.047-.003*row), (l_, .014, .004), 'tetsu6', 0, (0, 0, a_), .5)); x += l_+.03
    g['iron'] += [lathe(((.53, .01), (.53, .09), (.55, .11), (.555, .09), (.545, .02)), 18, 'iron', .4, (-2.86, .55))]; part('TomaRo', 'glow', [lathe(((.66, .008), (.69, .018), (.73, .016), (.78, .003)), 8, 'glow', .2, (-2.86, .55))]); g['shoji'].append(lathe(((.545, .006), (.545, .022), (.66, .018), (.66, .003)), 10, 'shoji', .3, (-2.86, .55)))
    g['plank'] += [lathe(((.53, .01), (.53, .055), (.66, .05), (.66, .035)), 14, 'plank', .4, (-2.95, -.72))]+[tube([(-2.95+.02*i, -.72, .55), (-2.95+.05*i, -.72+.03*i, .82+.02*i)], .007, 'plank', 5, .3) for i in (-1, 0, 1)]; g['iron'].append(box((-2.55, .45, .545), (.12, .20, .03), 'iron', .004, (0, 0, .2), .4))
    # くじの箱と、名札の束
    kx, ky = -2.35, 2.35; g['ita'] += [P_((kx, ky, .20), (.75, .55, .40), .01, (0, 0, .8), 0, 'ita', 1.4)]; g['plank'] += [box((kx, ky, .52), (.42, .42, .22), 'plank', .012, (0, 0, .5), .9, 0)]; g['tetsu6'].append(lathe(((.632, .005), (.634, .125)), 22, 'tetsu6', .5, (kx, ky))); g['plank'].append(lathe(((.625, .115), (.645, .125), (.645, .145), (.625, .15)), 22, 'plank', .5, (kx, ky)))
    for i in range(11): a = q.uniform(0, 6.28); r = q.uniform(0, .075); g['shoji'].append(box((kx+r*math.cos(a), ky+r*math.sin(a), .640+.004*i), (.055, .035, .003), 'shoji', 0, (q.normal(0, .25), q.normal(0, .25), a), .4))
    for i in range(6): a = 2.75+(i-2.5)*.032; c = Vector((4.18*math.cos(a), 4.18*math.sin(a), 0)); g['ita'].append(box((c.x, c.y, 1.98-.02*(i % 3)), (.11, .018, .30), 'ita', .003, (q.normal(0, .06), q.normal(0, .10), a+math.pi/2), .8, 2)); g['straw'].append(tube([(c.x, c.y, 2.12), (4.18*math.cos(2.75), 4.18*math.sin(2.75), 2.32)], .006, 'straw', 4, .3))
    # 座布団と湯呑み、油の壺、綱と浮き玉の棚
    zx, zy = 1.55, 1.75; V = [[(zx+s*.33*(1-.05*abs(math.sin(t*2)))*(1.0/max(abs(math.cos(t)), abs(math.sin(t))))**.86*math.cos(t+.3), zy+s*.33*(1.0/max(abs(math.cos(t)), abs(math.sin(t))))**.86*math.sin(t+.3), z) for t in np.arange(32)*math.pi/16] for s, z in ((.05, .005), (.95, .01), (1.04, .055), (.95, .10), (.6, .125), (.2, .118), (.02, .095))]; o = fix(sweep('z', V, M('indigo'), cap=False)); cube(o, .7); g['indigo'].append(o)
    g['plank'].append(box((zx+.62, zy-.25, .02), (.30, .22, .025), 'plank', .004, (0, 0, -.3), .7)); g['iron'].append(lathe(((.035, .01), (.035, .035), (.12, .042), (.12, .036), (.05, .03)), 16, 'iron', .3, (zx+.64, zy-.24)))
    jx, jy = 3.35, .55; g['tetsu6'].append(lathe(((0, .02), (0, .17), (.20, .28), (.42, .33), (.60, .29), (.70, .20), (.74, .20), (.77, .23), (.80, .22), (.80, .02)), 26, 'tetsu6', .9, (jx, jy))); g['plank'] += [lathe(((.80, .02), (.80, .25), (.835, .25), (.835, .02)), 24, 'plank', .7, (jx, jy)), box((jx, jy, .86), (.34, .05, .045), 'plank', .006, (0, 0, .5), .6, 0)]; g['straw'].append(tube([(jx+.215*math.cos(t), jy+.215*math.sin(t), .715+.01*math.sin(3*t)) for t in np.linspace(0, 6.283, 21)]+[(jx-.20, jy-.18, .60), (jx-.24, jy-.22, .46)], .016, 'straw', 5, .3))
    g['straw'] += [tube([(2.75+(.30+.03*math.sin(t*1.3))*math.cos(t), -.35+(.30+.03*math.sin(t*1.3))*math.sin(t), .03+.0085*t) for t in np.linspace(0, 30, 100)], .026, 'straw', 5, .4)]
    rx, ry = 3.05, 2.35; e = lambda x, y: rot2(x, y, 128-90); w_ = lambda x, y, z: (rx+e(x, y)[0], ry+e(x, y)[1], z); ra = math.radians(38)
    g['plank'] += [box(w_(x, y, .42), (.06, .06, .86), 'plank', .006, (0, 0, ra), .9, 2) for x in (-.42, .42) for y in (-.15, .15)]+[box(w_(0, y, z), (.84, .045, .055), 'plank', .004, (0, 0, ra), .9, 0) for y in (-.15, .15) for z in (.12, .74)]+[box(w_(x, 0, z), (.045, .30, .05), 'plank', .004, (0, 0, ra), .9, 1) for x in (-.42, .42) for z in (.12, .74)]
    g['straw'] += [tube([w_(-.22+.02*i+.012*math.sin(t*2), .15*math.sin(t)*1.05, .55+.24*math.cos(t)) for t in np.linspace(0, 6.283, 15)], .016, 'straw', 5, .3) for i in range(6)]
    build('Tomamono', g)
    for x, y, z, s_ in ((.08, -.03, .13, .55), (.27, .03, .13, .55), (.18, .0, .32, .5)): c = w_(x, y, z); put('Ukidama', MA[0]+c[0], MA[1]+c[1], MA[2]+c[2], 30*x*10, 0, s_)
toma(); [put(n_, *MA, -58 if n_ in ('Hidai', 'Futa', 'Hoya', 'TomaHi') else 0) for n_ in ('Toma', 'TomaAna', 'Hidai', 'Futa', 'Hoya', 'TomaHi', 'Tsukue', 'TomaRo', 'Tomamono')]
SOLID.append((MA[0], MA[1], MA[2]-1., 0, 0, 12, 12, 2., 'Floor')); [solid((*MA, 45*i), (0, -RR*math.cos(math.pi/8)-.12, 1.6), (4.0, .3, 3.4), 'Wall') for i in range(8)]; solid((*MA, 0), (0, 0, .6), (1.15, 1.15, 1.3), 'Block'); solid((*MA, 0), (-2.75, .05, .3), (.95, 1.9, .6), 'Block'); solid((*MA, 0), (3.2, .5, .5), (.9, .8, 1.), 'Block'); solid((*MA, 0), (3.05, 2.35, .4), (.9, .8, .9), 'Block'); solid((*MA, 0), (-2.35, 2.35, .3), (.8, .7, .7), 'Block')
LIGHT += [(MA[0]+.1, MA[1]-1.0, MA[2]+2.5, 17, 2.6), (MA[0], MA[1]+.9, MA[2]+1.6, 14, 1.7), (MA[0]-2.86, MA[1]+.55, MA[2]+.95, 7, .8)]; PT.update(hi=(MA[0]+.2, MA[1]-1.25), nisshi=(MA[0]-1.75, MA[1]-.1), kuji=(MA[0]-1.75, MA[1]+1.75), ana=(MA[0]+1.75, MA[1]-.75), ma=(MA[0], MA[1], MA[2]))
# ---------- 並べる ----------
def home(n, x, y, a, lamp=True):
    z = max(land(x, y), hy(y)-.1)-.02; put(n, x, y, z, a); W, D = (8.0, 5.8) if n == 'Ie' else (6.2, 5.0); solid((x, y, z, a), (0, 0, 1.6), (W+.3, D+.3, 4), 'House')
    if lamp: dx, dy = rot2((-1.2 if n == 'Ie' else .1), -D/2-.75, a); put('Chouchin7', x+dx, y+dy, z+1.62); LIGHT.append((round(x+dx, 2), round(y+dy, 2), round(z+1.55, 2), 11, 1.1))
for q in (('Ie', 12.8, -186, 90-180, True), ('IeB', 13.0, -176.0, -84, False), ('IeB', -12.8, -189, 96, True), ('Ie', -13.4, -176, 90, False), ('IeB', 10.8, -199, -70, False), ('Ie', -12.5, -202, 74, False), ('Ie', 12.9, -166.4, -92, False), ('IeB', -23, -166.5, 120, False)): home(*q)
for n_, x, y, a in (('Amihoshi', 8.2, -160.6, 84), ('Amihoshi', 9.0, -156.6, 78), ('Amihoshi', -9.0, -165.8, 100), ('Oke', 9.6, -183.6, 0), ('Oke', 9.8, -182.7, 40), ('Kago', 8.2, -188.6, 10), ('Kago', -8.6, -186.0, 0), ('Oke', -9.1, -178.5, 0), ('Kago', -8.9, -173.0, 30), ('Kago', 7.6, -168.7, 0)): put(n_, x, y, land(x, y), a); solid((x, y, land(x, y), a), (0, 0, .5), (3.9, .9, 2.2) if n_ == 'Amihoshi' else (.7, .7, 1.))
i = 0      # 潮の道の両側に続く杭。浜から干潟まで、沖へ向かって並ぶ
for y in np.arange(-147.6, -113.5, 1.28):
    for s_ in (-1, 1):
        i += 1
        if random.random() < .10: continue
        x = s_*(2.95+N_(0, .10)); put(random.choice(('Kui7', 'Kui7b', 'Kui7c')), x, y+N_(0, .12), -1.75, random.uniform(0, 360), N_(0, 3.2), 1.)
PT['shell'] = (2.4, -151.6, SHELL)
for n_, x, y, a, t_ in (('Fune', -12.5, -139.5, 62, 7), ('FuneB', -9.2, -133.0, -58, -7), ('Fune', -19.5, -131, 80, -9), ('FuneB', 15.5, -140, -30, 8), ('FuneB', -24, -119, 100, 8), ('FuneB', 23, -96, 130, -10)): put(n_, x, y, land(x, y)+.05, a, t_)
for x, y, a in ((-9.6, -146.6, 112),): L.append(('Fune', x, y, round(land(x, y)+.86, 2), a, 172, 1.))      # 伏せた舟
# 船の墓場：戦う広さ（半径13）の外を、舟で囲む。名のある舟は右の奥
HX, HY = HAKA[:2]; pol = lambda a, r: (HX+r*math.cos(math.radians(a)), HY+r*math.sin(math.radians(a)))
fx, fy = pol(28, 15.3); mz = hy(IKE[1])+.045; fz = mz+.02; fa = 208; put('Fune7', fx, fy, fz, fa, 0, 1.25); put('FuneNa', fx, fy, fz, fa, 0, 1.25); solid((fx, fy, fz, fa), (0, 0, .8), (2.4, 7.8, 1.8), 'Boat')
put('FuneM', fx, fy, 2*mz-fz, fa, 0, 1.25); PT['fune'] = pol(28, 9.0); PT['ike'] = (*IKE, mz)
def ike():      # 水面（MizuMen）と、まわりの泥のふた（Fuchi）、水の底（Soko）
    f = (.6, 2.1, 4.0, 1.3); R_ = lambda t: 1+.10*math.sin(2*t+f[0])+.09*math.sin(3*t+f[1])+.06*math.sin(5*t+f[2])+.04*math.sin(9*t+f[3]); n = 72; T = np.arange(n)*2*math.pi/n; ax = math.radians(28)
    e = lambda t, k: rot2(2.35*R_(t)*k*math.cos(t), 4.1*R_(t)*k*math.sin(t), 28); V = [(*IKE, mz)]+[(IKE[0]+e(t, 1.)[0], IKE[1]+e(t, 1.)[1], mz) for t in T]; o = mesh('m', V, [(0, 1+i, 1+(i+1) % n) for i in range(n)], mat=M('mizu')); o.data.uv_layers.new(); cube(o, 3.); part('MizuMen', 'mizu', [o])
    V = []; rs = [0, .12, .25, .4, .55, .7, .85, 1]
    for r in rs:
        for t in T:
            x0, y0 = e(t, .95); d = rot2(math.cos(t), math.sin(t), 28); x, y = x0*(1-r)+d[0]*10*r, y0*(1-r)+d[1]*10*r; X, Y = IKE[0]+x, IKE[1]+y; q = math.hypot(x, y); k = sm((q-8.2)/1.6); V.append((X, Y, (mz-.03+.07*sm(r/.30)*(.8+.4*wob(X*2.4, Y*2.4)))*(1-k)+(land(X, Y)+.03)*k-(.05 if r == 1 else 0)))
    m_ = len(rs); o = mesh('f', V+[(IKE[0]+(v[0]-IKE[0])*1.03, IKE[1]+(v[1]-IKE[1])*1.03, v[2]-.05) for v in V[:n]], [(j*n+i, j*n+n+i, j*n+n+(i+1) % n, j*n+(i+1) % n) for j in range(m_-1) for i in range(n)]+[(i, (i+1) % n, m_*n+(i+1) % n, m_*n+i) for i in range(n)], mat=M('higata')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/6.4, c.y/6.4)); part('Fuchi', 'higata', [o])
    Q = [[(IKE[0]+r*math.cos(t), IKE[1]+r*math.sin(t), z) for t in np.arange(32)*math.pi/16] for r, z in ((6.9, mz-.45), (6.9, mz-4.2), (.02, mz-4.2))]; o = fix(sweep('s', Q, M('mizu'), cap=False)); o.data.flip_normals() if sum(p.normal.z*p.area for p in o.data.polygons) < 0 else None; cube(o, 3.); part('Soko', 'mizu', [o])
ike(); [put(n_, 0, 0, 0) for n_ in ('MizuMen', 'Fuchi', 'Soko')]
bx, by = pol(42, 15.3); bz = mz-.05; [put(n_, bx, by, bz, 150) for n_ in ('Hobashira', 'KakutoHi')]; [put(n_, bx, by, 2*mz-bz, 150) for n_ in ('HobashiraM', 'KakutoHiM')]; dx, dy = rot2(.95, 0, 150); LIGHT.append((round(bx+dx, 2), round(by+dy, 2), round(bz+2.9, 2), 13, 1.5))
for n_, a, r, y_, t_ in (('Abara7', 160, 17.9, 30, 3), ('Abara7b', 128, 17.5, 66, -4), ('Fune', -10, 16.2, -18, 6), ('FuneB', -40, 16.4, 30, -7), ('Fune', 192, 16.4, 8, -6), ('FuneB', 222, 16.4, -38, 8), ('Fune', 2, 21.5, 20, -8), ('FuneB', 176, 21.5, 20, 9), ('Fune', -26, 21, 60, 7), ('Fune', 208, 22, 100, -5), ('FuneB', 50, 20, 100, 5)):
    x, y = pol(a, r); put(n_, x, y, land(x, y)+(.35 if n_[:3] == 'Aba' else .06), y_, t_, 1.45 if n_[:3] == 'Aba' else 1.25)
    if n_[:6] == 'Abara7': solid((x, y, land(x, y), y_), (0, (-1.7 if n_ == 'Abara7' else .7), .8), (3.2, 6.4 if n_ == 'Abara7' else 9.2, 3.0), 'Boat')
for n_, a, r, y_ in (('Ukidama', -22, 13.9, 0), ('Ukidama', 209, 14.2, 50), ('Ukidama', 142, 14.4, 20), ('Tsuna7', 12, 14.0, 60), ('Tsuna7', 206, 14.0, 200), ('Tsuna7', 140, 14.2, 120), ('Kai7', -26, 14.2, 70), ('Kai7', 186, 13.9, 20), ('Oke', 214, 14.2, 0), ('Oke', -14, 13.9, 0), ('Amihoshi', 176, 16.2, 80), ('Kago', 150, 14.0, 0), ('Oke', 116, 14.2, 0), ('Ukidama', 114, 14.0, 0), ('Ukidama', 13, 13.6, 0), ('Kui7c', 134, 14.6, 0), ('Kui7', 205, 15.4, 0), ('Kui7b', -20, 15.0, 0)): x, y = pol(a, r); put(n_, x, y, land(x, y), y_)
TD = (-12.7, -15.0); zt = hy(TD[1]); put('Todai', *TD, zt-.15, 62); put('TodaiHi', *TD, zt-.15, 0); solid((*TD, zt, 0), (0, 0, 5), (6.6, 6.6, 11), 'House'); PT.update(todai=(TD[0], TD[1], zt+Zt+1.2), door=(TD[0]+4.4, TD[1]-2.2), namie=(3.6, -178.0), aite=(0, 60)); LIGHT.append((TD[0], TD[1], round(zt+Zt+1.3, 2), 30, 2.2)); put('IeB', TD[0]-5.6, TD[1]+4.4, zt-.2, 62, 0, .78); solid((TD[0]-5.6, TD[1]+4.4, zt, 62), (0, 0, 1.4), (5.2, 4.2, 3.2), 'House')
for k in range(5): put('Saku', 9.6-.35*abs(k-2), -24+k*2.1, hy(-24+k*2.1), 90)
for (x, y, r_), n_, s0 in ((TODAI, 26, 1.0), (IWA, 40, 1.25)):      # 灯台の崖と、沖の岩のふち
    for j in range(n_):
        a = j*6.283/n_+N_(0, .05); X, Y = x+(r_+2.6)*math.cos(a), y+(r_+2.6)*math.sin(a)
        if sd(X, Y) < 1.5: continue
        put(random.choice(('Iso', 'IsoB')), X, Y, hy(y)-2.5+N_(0, .22), random.uniform(0, 360), N_(0, 8), s0*random.uniform(.8, 1.08))
for y in np.arange(-47, -29, 2.6):      # 坂の土台
    for s_ in (-1, 1): put(random.choice(('Iso', 'IsoB')), s_*(6.0+N_(0, .4)), y, hy(y)-2.9, random.uniform(0, 360), N_(0, 8), random.uniform(.8, 1.05))
for y in np.arange(-9, 26, 2.7):
    for s_ in (-1, 1): put(random.choice(('Iso', 'IsoB')), s_*(5.6+N_(0, .4)), y, hy(y)-2.9, random.uniform(0, 360), N_(0, 8), random.uniform(.8, 1.05))
for k in range(26):      # 岬のふちの岩
    a = k*6.283/26; X, Y = DS[0]+DS[2]*.80*math.cos(a), DS[1]+DS[3]*.80*math.sin(a)
    if sd(X, Y) > 2.4: put(random.choice(('Iso', 'IsoB')), X, Y, oka(X, Y)-1.9, random.uniform(0, 360), N_(0, 12), random.uniform(.7, 1.15))
n_ = 0
while n_ < 26:      # 松
    X, Y = random.uniform(-41, -13), random.uniform(-29, 3); zz = oka(X, Y)
    if zz < 4.6 or math.hypot(X-TD[0], Y-TD[1]) < 6.5 or sd(X, Y) < 3 or math.hypot(X-TD[0]+5.6, Y-TD[1]-4.4) < 4.5: continue
    n_ += 1; put(random.choice(('Matsu', 'MatsuB')), X, Y, zz-.1, random.gauss(60, 40), 0, random.uniform(.8, 1.35))
for x, y, z, s_ in ((30, 6, -2, 2.6), (37, 18, -2, 1.7), (-34, 40, -2, 2.4), (-44, 66, -2, 3.2), (33, 74, -2, 2.8), (14, 88, -2, 1.5), (-40, -62, -2.6, 1.6), (34, -120, -2.6, 1.3)): put(random.choice(('Iso', 'IsoB')), x, y, z, random.uniform(0, 360), 0, s_)
for x, y, z, s_, a in ((-48, -196, 1, 1.5, 20), (-50, -172, 0, 1.3, 70), (-58, -146, -2, 1.5, 40), (50, -200, 1, 1.4, 100), (52, -176, 0, 1.3, 10), (0, -248, 0, 1.6, 0), (-32, -236, 0, 1.4, 50), (32, -238, 0, 1.5, 130), (-66, -28, -4, 1.7, 90), (-60, -62, -5, 1.3, 30)): put('Yama', x, y, z, a, 0, s_)
n_ = 0
while n_ < 150:      # 水たまり。地面の傾きが小さい所だけ、いちばん低い所に合わせて張る
    X, Y = random.uniform(-30, 30), random.uniform(-205, -56); s_ = random.uniform(.6, 1.35); e = [land(X+a, Y+b) for a, b in ((0, 0), (1.2, 0), (-1.2, 0), (0, 1.2), (0, -1.2))]
    if max(e)-min(e) > .13 or any(math.hypot(X-l[1], Y-l[2]) < 5 for l in L if l[0][:2] == 'Ie') or land(X, Y) < FLAT-.3 or math.hypot(X-IKE[0], Y-IKE[1]) < 7: continue
    n_ += 1; put(random.choice(('Tamari', 'TamariB', 'TamariC')), X, Y, sum(e)/5+.012, random.uniform(0, 360), 0, s_)
n_ = 0      # 浜の草・石
while n_ < 330:
    X, Y = random.uniform(-30, 30), random.uniform(-216, -30); d = sd(X, Y); mu = Y < -162
    if d < .35 or d > 15 or random.random() < d/17 or any(math.hypot(X-l[1], Y-l[2]) < (5.2 if l[0][:2] == 'Ie' else 2.4) for l in L if l[0][:2] in ('Ie', 'Fu', 'Am')): continue
    n_ += 1; k = n_ % 7; put(random.choice(('Reed', 'ReedB', 'ReedB')) if mu and k > 2 else 'Boulder' if k == 0 else random.choice(('Edge', 'EdgeB')), X, Y, land(X, Y)-.05, random.uniform(0, 360), N_(0, 4), random.uniform(.6, 1.3))
for k in range(len(H)-1):
    (a, za), (b, zb_) = H[k], H[k+1]; a = max(a, -222); b = min(b, 78)
    if b <= a: continue
    q = math.hypot(b-a, zb_-za); SOLID.append((0, round((a+b)/2, 2), round((za+zb_)/2-1.0/math.cos(math.atan2(zb_-za, b-a)), 3), 0, round(math.degrees(math.atan2(zb_-za, b-a)), 3), 60, round(q+.05, 3), 2., 'Floor'))
VIEWS = dict(toma=((.5, 168.35, 12.75), (-.15, 173, 11.75), 17, (0, 0, -300)), toma2=((2.6, 174.6, 12.9), (-2.4, 171, 11.4), 18, (0, 0, -300)), haka=((-2.5, -83, 2.2), (2, -58, -.4), 20, (0, -70, -1.4)), fune2=((2.6, -62.4, 1.5), (13, -55, -1.7), 22, (4.6, -61.0, -1.4)), fune=((7.0, -59.3, .55), (12.4, -55.6, -1.05), 24, (0, -66, -1.4)), kara=((4, -70, 1.4), (-14, -54, .2), 18, (0, -56, -1.4)), key=((1.0, -178.5, 2.5), (1.6, -140, 1.5), 20, (2.6, -168, .1)), a=((5.4, -170, 2.6), (-2.0, -128, 1.2), 20, (3.4, -161, -.2)), mura=((-1.5, -199, 2.4), (4, -176, 1.6), 20, (0, -189, .1)), kui=((3.9, -154.5, .3), (1.8, -140, -1.1), 24, (0, -146, -1.75)), todai=((7, -46, 2.2), (-9, -14, 9.5), 18, (0, -36, 1.9)), matsu=((-3, -30, 6), (-24, -10, 8), 24, (0, -26, 3.3)), iwa=((3, 6, 5.2), (0, 46, 1.2), 18, (0, 28, .1)), sora=((60, -150, 62), (0, -80, 0), 20, (0, -98, -1.5)))
