# 二章　鐘なし山。rbx_stage.py から読み込む。石段の勾配はどこも同じ（10 段 = 奥へ 4.4m、上へ 1.4m）
H = [(-200, 0), (-160, 0), (-138, 7), (-122, 7), (-108.8, 11.2), (-76, 11.2), (-62.8, 15.4), (-26, 15.4), (-8.4, 21), (40, 21)]
YARD, COURT, TOP = (0, -92, 13.), (0, -44, 12.), (0, 12, 16.); POND = (20.5, -41, 7.6); BELL = (9.5, -54.5); HALL = (-27, -44, 15.4, 90); GATE = (0, -132)
CLEAR = [(0, -166, 5.), (0, -131, 5.5), YARD, COURT, (11.2, -41, 3.4), (9.5, -52, 4.2), TOP]
CORR = [(0, -170, 0, -138, 2.1), (0, -140, 0, -122, 2.2), (0, -124, 0, -106, 2.1), (0, -78, 0, -60, 2.1), (0, -30, 0, -4, 2.1), (-12, -44, -21, -44, 1.5), (-22.5, -48.2, -22.5, -39.8, 1.7), (-26.5, -48.0, -26.5, -40.0, 2.6), (-29.8, -47.6, -29.8, -40.4, 1.6)]
def land(x, y):
    d = sd(x, y); hall = max(abs(x+27)-7.2, abs(y+44)-9.0); d = min(d, max(0, hall)); z = hy(y)+.02*wob(x*3, y*3); k = sm((y+14)/10)
    up = 6.5*sm((d-1.2)/17)+(.5*wob(x, y)+.3)*sm((d-1)/6); dn = -34*sm((d-1.4)/22)-2.2*sm((d-1.2)/2.4)+(.8*wob(x*1.3, y))*sm((d-2)/4)
    z += up*(1-k)+dn*k
    q = math.hypot(x-POND[0], y-POND[1])
    if q < 15: p = sm((15-q)/5); z = z*(1-p)+(15.4+.05*wob(x, y)-3.0*sm((POND[2]+.7-q)/3.6))*p
    return z
for i, (a, b) in enumerate(((-196, -122), (-122, -62), (-62, -8))): ground(f'Land{i}', -46, 46, a, b, 'cedar', 1.02 if i != 0 else 1.1)
ground('Land3', -46, 46, -8, 62, 'iwa', 1.0, 3.2)
# 石段：不ぞろいの石。10 段で一組
ps = []
for i in range(10):
    x = -2.15
    while x < 2.1: w = min(random.uniform(.7, 1.35), 2.2-x); ps.append(box((x+w/2, .22+.44*i+random.uniform(-.02, .02), .07+.14*i-.10+random.uniform(-.012, .012)), (w-.025, .50, .24), 'koke', .03, (random.gauss(0, .012), random.gauss(0, .010), random.gauss(0, .012)), 1.9)); x += w
for q in (-1, 1):
    for j in range(3): ps.append(box((q*2.42, .74+j*1.466, .22+.4667*j), (.36, 1.44, .34), 'koke', .04, (math.atan2(1.4, 4.4), 0, 0), 1.9))
part('Steps', 'koke', ps)
for y0, y1 in ((-160, -138), (-122, -108.8), (-76, -62.8), (-26, -8.4)):
    for k in range(round((y1-y0)/4.4)): L.append(('Steps', 0, round(y0+4.4*k, 2), round(hy(y0+4.4*k), 2), 0, 0, 1))
# 杉
for k, (h, r) in enumerate(((21, .62), (18, .46), (23, .78))):
    n = 14; a = np.arange(n); g = np.random.default_rng(k+3); fl = np.clip(np.sin(a*2*math.pi/n*5+k), 0, 1)
    o = sweep('t', [ring(.10*math.sin(z*.2+k), .08*math.cos(z*.17), z, r*q, n, .05*g.normal(0, 1, n)+fl*f) for z, q, f in ((-1.2, 1.75, .8), (0, 1.38, .5), (.5, 1.14, .22), (1.6, 1., .05), (5, .88, 0), (10, .66, 0), (h, .16, 0))], M('sugi'), cap=False); uvs(o, lambda u, v, c, q: (u*max(2, round(6.28*r/1.3)), c.z/2.4)); cs = []
    for i in range(78): z = random.uniform(8.2+k*.6, h+.4); t = max(0, min(1, (z-8)/(h-8))); R_ = (3.5 if k != 1 else 2.8)*(1-t)**.75+.6; a_ = i*2.4+random.gauss(0, .3); c = Vector((math.cos(a_), math.sin(a_), 0)); w = random.uniform(2.3, 3.2)*(1-.40*t); q_ = c.cross(Vector((0, 0, 1))); cs.append(((c.x*.12, c.y*.12, z+.5), (q_+Vector((0, 0, random.gauss(0, .35))))*w, c*R_+Vector((0, 0, -R_*random.uniform(.25, .85))), random.randrange(4)))
    part(f'Sugi{k}', 'sugi', [o]); part(f'Sugi{k}', 'frond', [cards(cs, 'frond')])
def fern(n, s_):      # しだの株：葉は根元から弓なりに広がる
    lv, lf, lu = [], [], []
    for j in range(n):
        a = j*2*math.pi/n+random.gauss(0, .2); c = Vector((math.cos(a), math.sin(a), 0)); d = Vector((-c.y, c.x, 0)); L_ = random.uniform(.75, 1.05)*s_; q = random.randrange(4); lift = random.uniform(.55, .95); P2 = [c*(L_*(u*.9))+Vector((0, 0, L_*lift*(u*1.35-u*u*1.25)+.02)) for u in (0, .35, .7, 1)]
        for s1 in (1, -1):
            for e in range(3): i = len(lv); w = .17*s_; lv += [P2[e]-d*w, P2[e]+d*w, P2[e+1]+d*w, P2[e+1]-d*w]; f = (i, i+1, i+2, i+3); lf.append(f if s1 > 0 else f[::-1]); r_ = [((q+x_)/4, y_/3) for x_, y_ in ((0, 3-e), (1, 3-e), (1, 2-e), (0, 2-e))]; lu.append(r_ if s1 > 0 else r_[::-1])
    me = bpy.data.meshes.new('l'); me.from_pydata([tuple(v) for v in lv], [], lf); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(lu, np.float32).ravel()); me.materials.append(M('shida')); o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o); return o
part('Fern', 'shida', [fern(9, 1.0)]); part('FernB', 'shida', [fern(6, .7)])
# 落ち枝と、濡れた経の紙
part('Twig', 'sugi', [tube([(random.gauss(0, .5), random.gauss(0, .5), .03), (random.gauss(0, .1), random.gauss(0, .1), .06), (random.gauss(0, .5), random.gauss(0, .5), .03)], [.012, .024, .010], 'sugi', 5, .5) for _ in range(5)]); part('Paper', 'sutra', [box((random.uniform(-.8, .8), random.uniform(-.8, .8), .02+.01*i), (.21, .30, .004), 'sutra', 0, (random.gauss(0, .08), random.gauss(0, .08), random.uniform(0, 6)), .6) for i in range(3)])
# 倒れた杉
o = tube([(-4.5, 0, .3), (-2, .1, .34), (0, 0, .33), (2.4, -.1, .36), (4.6, 0, .4)], [.30, .36, .38, .42, .50], 'sugi', 12, 1.2); part('Fallen', 'sugi', [o])
# 山門
g = G_('plank', 'kawara', 'koke', 'plaster')
for x in (-3.1, -1.55, 1.55, 3.1):
    for y in (-1.5, 1.5): g['plank'].append(lathe(((.12, .21), (2.4, .20), (4.5, .19)), 14, 'plank', 1.2, (x, y))); g['koke'].append(box((x, y, .08), (.62, .62, .22), 'koke', .03))
for y in (-1.5, 1.5): g['plank'] += [P_((0, y, 3.55), (7.0, .20, .34), .02, along=0), P_((0, y, 4.4), (7.6, .24, .32), .02, along=0)]
for x in (-3.1, -1.55, 1.55, 3.1): g['plank'] += [P_((x, 0, 3.55), (.18, 3.4, .30), .02), P_((x, 0, 4.42), (.22, 3.9, .28), .02)]
for q in (-1, 1): g['plaster'].append(box((q*2.32, 0, 1.9), (1.34, .08, 3.0), 'plaster', 0)); g['plank'] += boards(-3.0 if q < 0 else 1.62, -1.62 if q < 0 else 3.0, -1.42, False, .15, 1.2, .06)+[P_((q*(1.7+.24*i), -1.46, 2.3), (.07, .07, 2.2)) for i in range(6)]+[P_((q*2.32, -1.44, 1.26), (1.5, .10, .12), along=0), P_((q*2.32, -1.44, 3.2), (1.5, .10, .12), along=0)]
for i in range(9): g['plank'].append(P_((-3+i*.75, 0, 4.66), (.16, 4.6, .14)))
rafters(g['plank'], 9.6, 6.2, 4.86, 0, 26, 1.3); t, b, pt = roof(10.0, 6.6, 4.85, 7.3, 5.6, up=.5); g['kawara'] += t; g['plank'] += b; ridges(g['kawara'], 10, 6.6, 4.85, 7.3, 5.6, pt)
g['plank'].append(P_((0, -1.72, 3.98), (1.7, .07, .66), .02, along=0)); g['koke'] += [box((0, 0, -.02), (8.2, 4.6, .22), 'koke', .04, sc=1.9)]      # 額（文字は消えている）
build('Gate', g); put('Gate', *GATE, 7.0); base = (*GATE, 7.0, 0)
for q in (-1, 1): solid(base, (q*2.35, 0, 2), (1.9, 3.4, 4), 'House')
solid(base, (0, 0, 4.6), (9, 5.6, 1.6), 'House')
# 土塀
g = G_('plaster', 'kawara', 'koke'); g['plaster'].append(box((0, 0, 1.0), (5.0, .42, 1.7), 'plaster', .02, sc=2)); g['koke'].append(box((0, 0, .1), (5.1, .62, .5), 'koke', .05, sc=1.9)); t, b, pt = roof(5.3, 1.15, 1.85, 2.35, 5.2, up=0, pw=1., nu=8, nt=2, th=.08, under='kawara'); g['kawara'] += t+b+[box((0, 0, 2.38), (5.3, .22, .16), 'kawara', .04, sc=2.6)]; build('Wall', g)
for q in (-1, 1): put('Wall', q*6.4, -132, 6.9); put('Wall', q*11.4, -132.2, 7.6, q*4, 0); put('Wall', q*16.3, -132.8, 8.9, q*8)
# 鐘楼
g = G_('plank', 'kawara', 'koke', 'straw'); lean = .14
for x in (-1, 1):
    for y in (-1, 1): g['plank'].append(tube([(x*1.62, y*1.62, .3), (x*(1.62-lean), y*(1.62-lean), 3.7)], .165, 'plank', 12, 1.2)); g['koke'].append(box((x*1.62, y*1.62, .2), (.6, .6, .35), 'koke', .05))
for z, q in ((.75, 1.6), (2.9, 1.52), (3.62, 1.5)):
    for s in (-1, 1): g['plank'] += [P_((0, s*q, z), (q*2+.7, .13, .20), .01, along=0), P_((s*q, 0, z), (.13, q*2+.7, .20), .01)]
g['plank'] += [P_((0, 0, 3.72), (.26, 3.5, .30), .02), P_((0, 0, 3.98), (3.5, .24, .26), .02, along=0)]; g['koke'].append(box((0, 0, 0), (4.7, 4.7, .36), 'koke', .06, sc=1.9)); rafters(g['plank'], 5.4, 5.4, 4.0, 0, 15, 1.1); t, b, pt = roof(5.9, 5.9, 3.95, 6.1, .9, up=.55, nu=14); g['kawara'] += t; g['plank'] += b; ridges(g['kawara'], 5.9, 5.9, 3.95, 6.1, .9, pt)
g['straw'].append(tube([(1.0, -1.5, 3.5), (1.02, -1.52, 2.4), (.98, -1.48, 1.5)], .028, 'straw', 6, .3)); build('Bellhouse', g); put('Bellhouse', *BELL, 15.3, 0); base = (*BELL, 15.4, 0); solid(base, (0, 0, .1), (4.8, 4.8, .5), 'Floor'); solid(base, (0, 0, 4.6), (5, 5, 1.6), 'House')
for x in (-1, 1):
    for y in (-1, 1): solid(base, (x*1.6, y*1.6, 1.6), (.5, .5, 3.2))
# 鐘
prof = [(0, .55), (.03, .60), (.10, .615), (.12, .60), (.40, .565), (.42, .575), (.46, .575), (.48, .56), (.85, .53), (.87, .54), (.90, .54), (.92, .525), (1.18, .49), (1.30, .42), (1.38, .30), (1.42, .12), (1.44, .02)]; b = [lathe(prof, 36, 'bronze', 1.3)]
b.append(lathe(((.02, .53), (.6, .50), (1.1, .42)), 24, 'bronze', 1.3)); [setattr(p, 'loop_start', p.loop_start) for p in []]
for r_ in range(3):
    for i in range(20):
        if i % 5 == 0: continue
        a = i*2*math.pi/20; R_ = .525-.014*r_; z = .97+.075*r_; o = lathe(((-.028, .024), (.0, .026), (.022, .014), (.026, .002)), 7, 'bronze', 1.); o.rotation_euler = (0, math.pi/2, a); o.location = (R_*math.cos(a), R_*math.sin(a), z); b.append(o)
for a in (0, math.pi/2, math.pi, -math.pi/2): b.append(box((.565*math.cos(a), .565*math.sin(a), .66), (.012, .05, .42), 'bronze', .004, (0, 0, a)))
b.append(tube([(-.14, 0, 1.42), (-.17, 0, 1.56), (-.09, 0, 1.68), (0, 0, 1.70), (.09, 0, 1.68), (.17, 0, 1.56), (.14, 0, 1.42)], .042, 'bronze', 8, .6)); part('Bell', 'bronze', b); put('Bell', POND[0]-3.0, POND[1]-.6, 13.05, 20, 58)
PT['bell'] = (*BELL, 15.4+1.95); PT['sunk'] = (POND[0]-3.0, POND[1]-.6, 13.05); PT['pond'] = POND
# 巻き上げの櫓（池の縁）と、水抜きの栓
g = G_('plank', 'straw', 'iron'); top = (0, 0, 3.1)
for a in (0.4, 2.5, 4.6): g['plank'].append(tube([(1.15*math.cos(a), 1.15*math.sin(a), -.1), (.05*math.cos(a), .05*math.sin(a), 3.3)], .075, 'plank', 9, 1.2))
g['straw'] += [tube([(.12*math.cos(t), .12*math.sin(t), 3.0+.022*t) for t in np.linspace(0, 12, 40)], .03, 'straw', 6, .3), tube([(0, 0, 3.0), (.5, .1, 2.2), (1.6, .3, .9)], .03, 'straw', 6, .3)]; g['plank'] += [tube([(-.55, -.55, .85), (.35, -.85, .85)], .10, 'plank', 10, 1.2), tube([(-.5, -.75, .85), (-.5, -.35, .85)], .025, 'plank', 6)]
build('Winch', g); put('Winch', 12.6, -42.4, 15.4, -10); PT['winch'] = (12.0, -42.6); solid((12.6, -42.4, 15.4, 0), (0, 0, 1), (1, 1, 2))
g = G_('koke', 'plank'); g['koke'] += [box((q*.42, 0, .35), (.26, .8, 1.0), 'koke', .05) for q in (-1, 1)]+[box((0, 0, .92), (1.2, .7, .18), 'koke', .05)]; g['plank'] += [P_((0, 0, .75), (.12, .12, 1.5), .02), P_((0, 0, 1.45), (.62, .09, .09), .02, along=0), P_((0, .02, .3), (.56, .07, .7), .01)]; build('Sluice', g); put('Sluice', 13.6, -33.4, 15.3, 30); PT['sluice'] = (13.0, -34.2)
# 轍
for n, x0, y0, x1, y1 in (('Rut', 10.4, -52.0, 15.6, -43.8),):
    a = math.atan2(y1-y0, x1-x0); ps = []; Q = math.hypot(x1-x0, y1-y0)
    for q in (-.42, .42):
        V = []; F = []
        for i in range(25): u = i/24; c = Vector((x0+(x1-x0)*u, y0+(y1-y0)*u, 0))+Vector((-math.sin(a), math.cos(a), 0))*(q+.10*math.sin(u*7)); s_ = Vector((-math.sin(a), math.cos(a), 0)); w = .13+.03*math.sin(u*19+q); V += [tuple(c+s_*k*w+Vector((0, 0, land(c.x, c.y)+z_))) for k, z_ in ((-1.5, .015), (-.8, .055), (0, .012), (.8, .055), (1.5, .015))]
        for i in range(24): F += [(i*5+j, i*5+j+1, (i+1)*5+j+1, (i+1)*5+j) for j in range(4)]
        o = fix(mesh('r', V, [f[::-1] for f in F], mat=M('doro'))); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/1.6, c.y/1.6)); ps.append(o)
    part(n, 'doro', ps); L.append((n, 0, 0, 0, 0, 0, 1))
PT['rut'] = (12.4, -48.8)
# 本堂
W, D, HH, FL = 15., 12., 4.4, .8; g = G_('plank', 'kawara', 'koke', 'shoji', 'tatami', 'plaster', 'glow', 'zabu', 'sutra', 'bronze', 'iron'); wd = g['plank']
for x in np.linspace(-W/2, W/2, 7):
    for y in (-D/2, D/2): wd.append(lathe(((0, .17), (HH, .16)), 12, 'plank', 1.2, (x, y)))
for x in (-W/2, W/2): wd += [lathe(((0, .17), (HH, .16)), 12, 'plank', 1.2, (x, y)) for y in (-3, 0, 3)]
for x in (-4.6, 4.6): wd += [lathe(((FL, .20), (HH+.6, .19)), 14, 'plank', 1.2, (x, y)) for y in (-2.6, 1.0, 3.9)]
for y in (-D/2, D/2): wd += [P_((0, y, HH-.12), (W+.8, .24, .34), .02, along=0), P_((0, y, 3.05), (W, .14, .18), .01, along=0), P_((0, y, FL-.06), (W+.2, .26, .28), .02, along=0)]
for x in (-W/2, W/2): wd += [P_((x, 0, HH-.12), (.24, D+.8, .34), .02), P_((x, 0, 3.05), (.14, D, .18), .01), P_((x, 0, FL-.06), (.26, D+.2, .28), .02)]
for x in (-4.6, 4.6): wd.append(P_((x, 0, HH+.45), (.30, D-.4, .40), .02))
for y in (-2.6, 1.0, 3.9): wd.append(P_((0, y, HH+.75), (W-1, .28, .34), .02, along=0))
wd += [P_((-W/2+.3+i*(W-.6)/29, 0, HH+1.02), (.09, D-.3, .10)) for i in range(30)]+[box((0, 0, HH+1.10), (W-.2, D-.2, .05), 'plank', 0, sc=2.)]      # 天井
for q in (-1, 1): wd += boards(-W/2+.1, W/2-.1, q*(D/2-.0), False, 3.15, HH-.3, .1, .32) if q > 0 else []
def shoji(cx, cy, side, w=1.18, h=2.2, torn=.12, rot=0.):      # 障子：破れた所は抜ける
    z0 = FL+.06; f = lambda a, z, sa, sz, t=.035: wd.append(box((cx, cy+a, z) if side else (cx+a, cy, z), (t, sa, sz) if side else (sa, t, sz), 'plank', 0))
    f(0, z0+.05, w, .10); f(0, z0+h-.04, w, .08); f(-w/2+.03, z0+h/2, .06, h); f(w/2-.03, z0+h/2, .06, h); f(0, z0+.52, w, .05); f(0, z0+.29, w-.1, .44, .015)
    for i in range(1, 4): f(-w/2+w*i/4, z0+.52+(h-.56)/2, .018, h-.6, .025)
    for j in range(1, 6): f(0, z0+.52+(h-.56)*j/6, w-.08, .018, .025)
    for i in range(4):
        for j in range(6):
            if random.random() < torn: continue
            a, z = -w/2+w*(i+.5)/4, z0+.54+(h-.56)*(j+.5)/6; g['shoji'].append(box((cx, cy+a, z) if side else (cx+a, cy, z), (.006, w/4-.01, (h-.56)/6-.01) if side else (w/4-.01, .006, (h-.56)/6-.01), 'shoji', 0, sc=1.6))
for x in (-6.8, -5.55, -4.3, -3.05, 3.05, 4.3, 5.55, 6.8): shoji(x, -D/2, False, 1.2, 2.2, .10 if abs(x) > 4 else .3)
for q in (-1, 1):
    for y in (-5.3, -4.05, -2.25, -1.0, .75, 2.0): shoji(q*W/2, y, True, 1.2, 2.2, .25 if random.random() < .4 else .08)
    g['plaster'].append(box((q*W/2, 4.5, 2.0), (.08, 3.0, 2.3), 'plaster', 0, sc=2.)); g['plaster'].append(box((q*W/2, 0, 3.7), (.06, D, 1.1), 'plaster', 0, sc=2.))
g['plaster'] += [box((0, D/2, 2.), (W, .08, 2.3), 'plaster', 0, sc=2.), box((0, -D/2, 3.7), (W, .06, 1.1), 'plaster', 0, sc=2.)]
g['tatami'].append(box((0, 1.0, FL-.02), (W-.4, D-2.6, .06), 'tatami', 0, sc=1.9)); wd += [box((-W/2+.35+i*.62, -D/2+.72, FL-.03), (.60, 1.25, .06), 'plank', 0) for i in range(24)]      # 畳と、広縁
wd += [box((x, 1.0, FL+.018), (.045, D-2.6, .012), 'plank', 0) for x in np.arange(-5.7, 6, 1.9)]
wd += [P_((-8.4+i*.62, -D/2-.75, FL-.12), (.60, 1.5, .07)) for i in range(28)]+[P_((q*(D/2+.0)+0, 0, 0), (.01, .01, .01)) for q in (1,)]; g['koke'] += [box((0, -D/2-1.75-.38*i, .52-.24*i), (3.6, .42, .26), 'koke', .03, sc=1.9) for i in range(3)]+[box((x, -D/2-1.35, .2), (.3, .3, .75), 'koke', .03) for x in np.arange(-8, 8.1, 2.0)]
g['koke'] += [box((0, 0, .08), (W+1.0, D+1.0, .34), 'koke', .05, sc=1.9)]
# 須弥壇・前机・灯り・連署状と日記
wd += [box((0, 4.55, FL+.45), (6.2, 2.3, .86), 'plank', .03), box((0, 4.55, FL+.92), (6.5, 2.6, .08), 'plank', .02, sc=1.2, along=0)]+[P_((q*3.1+(-q*.42*i), 3.35, FL+1.12), (.06, .06, .36)) for q in (-1, 1) for i in range(5)]+[P_((q*2.25, 3.35, FL+1.30), (1.9, .06, .06), along=0) for q in (-1, 1)]
wd += [box((0, 2.55, FL+.42), (2.0, .62, .06), 'plank', .015, along=0)]+[P_((a*.9, 2.55+b*.22, FL+.21), (.08, .08, .40)) for a in (-1, 1) for b in (-1, 1)]
for q in (-1, 1): g['bronze'] += [lathe(((FL+.45, .06), (FL+.47, .02), (FL+.72, .018), (FL+.74, .05)), 10, 'bronze', .5, (q*.75, 2.55))]; g['sutra'].append(lathe(((FL+.74, .022), (FL+.86, .02)), 8, 'shoji', .5, (q*.75, 2.55))); g['glow'].append(lathe(((FL+.87, .008), (FL+.895, .015), (FL+.93, .002)), 8, 'glow', .5, (q*.75, 2.55)))
g['bronze'].append(lathe(((FL+.45, .05), (FL+.48, .11), (FL+.55, .12), (FL+.56, .10)), 14, 'bronze', .5, (0, 2.55)))
for q in (-1, 1): g['bronze'] += [lathe(((3.0, .18), (3.05, .20), (3.35, .15), (3.4, .05)), 6, 'bronze', .8, (q*2.6, 2.2), False), tube([(q*2.6, 2.2, 3.4), (q*2.6, 2.2, 5.3)], .012, 'bronze', 5)]
def desk(x, y, w=1.1, d=.42): wd.append(box((x, y, FL+.30), (w, d, .04), 'plank', .01, along=0)); wd.extend(P_((x+a*(w/2-.06), y+b*(d/2-.05), FL+.15), (.05, .05, .28)) for a in (-1, 1) for b in (-1, 1))
desk(5.6, .6, .46, 2.6); desk(-5.6, .6, .46, 2.6)
for q in (-1, 1):
    for i in range(6): g['sutra'].append(box((q*5.6+random.uniform(-.03, .03), -.45+i*.42, FL+.335), (.20, .27, .035), 'sutra', .004, (0, 0, random.gauss(0, .08)), .5))
desk(-2.2, 3.05-.55, .9, .5); g['sutra'].append(box((-2.2, 2.5, FL+.328), (.74, .30, .012), 'sutra', 0, (0, 0, .05), .8))
CU = [(q*1.75, -2.3+i*.86, 0) for q in (-1, 1) for i in range(6)]
def cushion(x, y, a): o = box((x, y, FL+.055), (.62, .66, .11), 'zabu', .045, (0, 0, a), .8); g['zabu'].append(o)
for x, y, a in CU: cushion(x+random.gauss(0, .03), y+random.gauss(0, .03), random.gauss(0, .06))
cushion(0, -3.35, .05)
for _ in range(26): g['sutra'].append(box((random.uniform(-6, 6), random.uniform(-4.5, 2), FL+.022), (.24, .34, .004), 'sutra', 0, (random.gauss(0, .03), random.gauss(0, .03), random.uniform(0, 6)), .5))
rafters(wd, W+3.2, D+3.2, HH+.22, 0, 40, 1.7); t, b, pt = roof(W+3.8, D+3.8, HH+.1, HH+5.2, 8.5, up=.75, pw=1.3, nu=26, nt=9, th=.22); g['kawara'] += t; ridges(g['kawara'], W+3.8, D+3.8, HH+.1, HH+5.2, 8.5, pt, .19); gb = b
a, b_ = wd[:len(wd)//2], wd[len(wd)//2:]; g['plank'] = []; part('Hall', 'plank', a, 'HallPlankA'); part('Hall', 'plank', b_, 'HallPlankB'); part('Hall', 'plank', gb, 'HallPlankC'); build('Hall', g); x, y, z, yw = HALL; put('Hall', x, y, z, yw)
hl = lambda lx, ly: tuple(round(v, 2) for v in (x-ly, y+lx))
PT.update(form=hl(-2.2, 2.0), diary=hl(4.9, .6), diary2=hl(-4.9, .6), seat=hl(0, -3.35), buddha=hl(0, 2.0), hall=hl(0, -6.9), room=(x, y))
for q in (-1, 1): solid(HALL, (q*W/2, 0, 2.6), (.25, D, 5.2), 'House'); solid(HALL, (q*(W/4+1.1), -D/2, 2.6), (W/2-2.2, .25, 5.2), 'House'); solid(HALL, (q*5.6, .6, FL+.3), (.6, 2.7, .6)); [solid(HALL, (q*4.6, y_, 2.5), (.45, .45, 4)) for y_ in (-2.6, 1., 3.9)]
solid(HALL, (0, D/2, 2.6), (W, .25, 5.2), 'House'); solid(HALL, (0, 3.0, FL/2-.3), (W+.4, 18-3.4+.0, FL+.6), 'Floor') if 0 else solid(HALL, (0, -.75, FL/2-.3), (W+.6, D+1.5, FL+.6), 'Floor'); solid(HALL, (0, -D/2-2.35, .28), (3.8, 1.75, .12), 'Floor', math.degrees(math.atan2(FL+.02, 1.6))); solid(HALL, (0, 4.4, FL+.6), (6.6, 2.7, 1.4)); solid(HALL, (0, 2.55, FL+.25), (2, .7, .5)); solid(HALL, (-2.2, 2.5, FL+.15), (.9, .5, .35)); solid(HALL, (0, 0, HH+1.4), (W+3, D+3, .4), 'House')
for lx, ly, lz, r, e in ((-.75, 2.4, FL+1.05, 12, 1.3), (.75, 2.4, FL+1.05, 12, 1.3)): a_ = hl(lx, ly); LIGHT.append((*a_, z+lz, r, e))
a_ = hl(0, 2.9); LIGHT.append((*a_, z+FL+1.7, 14, .9))
for lx, ly, lz, r, e in ((-6.4, -1, 2.6, 15, .8), (6.4, -1, 2.6, 15, .8), (0, -4.6, 2.9, 17, .8)): a_ = hl(lx, ly); LIGHT.append((*a_, z+lz, r, e, 1))
# 仏：三面図の輪郭を輪切りにし、前後の絵を貼る。顔は彫られていない
im = cv2.copyMakeBorder(cv2.imread(f'{RAW}/butsu_sheet.jpg'), 0, 0, 200, 200, cv2.BORDER_REPLICATE).astype(np.float32); h_, w_ = im.shape[:2]; bgc = np.median(im[:40, :40].reshape(-1, 3), 0); mk = (np.abs(im-bgc).max(2) > 60).astype(np.uint8); mk = cv2.morphologyEx(mk, cv2.MORPH_CLOSE, np.ones((9, 9))); nl, lb, st_, _ = cv2.connectedComponentsWithStats(mk); big = sorted([i for i in range(1, nl) if st_[i, 4] > 9000], key=lambda i: st_[i, 0])[:3]; bx = [st_[i] for i in big]; ms = [lb == i for i in big]
y0 = min(b[1] for b in bx); y1 = max(b[1]+b[3] for b in bx); N = 110; HB = 2.5; pix = HB/(y1-y0); rows = [int(y1-3-(y1-y0-6)*(j/(N-1))) for j in range(N)]; ext = []
for i in range(3): c = bx[i][0]+bx[i][2]/2; e = np.array([(lambda q: (q.min()-c, q.max()-c) if len(q) else (-1, 1))(np.where(ms[i][r])[0]) for r in rows], float); e = cv2.GaussianBlur(e, (1, 5), 0); ext.append((c, e))
n = 44; V = []
for j in range(N):
    (l0, r0), (l1, r1) = ext[0][1][j], ext[1][1][j]; zc = j/(N-1)*HB; hw = (r0-l0)/2*pix; cx = (r0+l0)/2*pix; fy, by = l1*pix, r1*pix; p = 2.3
    for i in range(n): t_ = 2*math.pi*i/n; c, s = math.cos(t_), math.sin(t_); c, s = math.copysign(abs(c)**(2/p), c), math.copysign(abs(s)**(2/p), s); V.append((cx+hw*c, (fy+by)/2+(by-fy)/2*s, zc))
F = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(N-1) for i in range(n)]+[tuple((N-1)*n+i for i in range(n))]
tx = np.zeros((1024, 1024, 3), np.float32); cr = [cv2.resize(im[y0:y1, int(ext[i][0]-256*(y1-y0)/512):int(ext[i][0]+256*(y1-y0)/512)], (512, 512), interpolation=cv2.INTER_CUBIC) for i in range(3)]
mc = [cv2.resize(ms[i][y0:y1, int(ext[i][0]-256*(y1-y0)/512):int(ext[i][0]+256*(y1-y0)/512)].astype(np.uint8), (512, 512), interpolation=cv2.INTER_NEAREST) for i in range(3)]
for i in range(3):
    m_ = cv2.erode(mc[i], np.ones((7, 7))); ii = cv2.distanceTransformWithLabels((m_ == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]; lut = np.zeros((ii.max()+1, 3), np.float32); lut[ii[m_ > 0]] = cr[i][m_ > 0]; tx[(i//2)*512:(i//2)*512+512, (i % 2)*512:(i % 2)*512+512] = lut[ii]
save('butsu', np.clip(tx*.62, 0, 255), .8, 6); o = mesh('b', V, F, mat=M('butsu')); o.data.uv_layers.new(); e = o.data.uv_layers.active.data
for p in o.data.polygons:
    nx, ny = p.normal.x, p.normal.y; k = 1 if abs(nx) > abs(ny)*1.25 and abs(nx) > .5 else 0 if ny < 0 else 2
    for li in p.loop_indices: v = V[o.data.loops[li].vertex_index]; q = {0: v[0], 1: v[1], 2: -v[0]}[k]/HB+.5; w = v[2]/HB; e[li].uv = ((k % 2+q)*.5, 1-((k//2)+1-w)*.5)
part('Buddha', 'butsu', [o]); a_ = hl(0, 4.55); put('Buddha', *a_, z+FL+.95, yw)
# 修行場：高さの違う杭、丸太、鉄床、割れた大岩
for k, h in enumerate((.9, 1.6, 2.3)):
    part(f'Post{k}', 'plank', [tube([(0, 0, -.3), (.01, 0, h*.5), (0, .01, h)], [.17, .165, .15], 'plank', 11, 1.2), box((0, 0, h+.01), (.24, .24, .03), 'plank', .01)])
    g = None
for i in range(9): a = math.radians(200+i*17); r_ = 10.4+.6*(i % 3); X, Y = r_*math.cos(a), -92+r_*math.sin(a)+.0; put(f'Post{i % 3}', X, Y, None, i*40, random.gauss(0, 3)); solid((X, Y, hy(Y), 0), (0, 0, 1), (.45, .45, 2.2))
for i in range(5): a = math.radians(30+i*15); X, Y = 11.2*math.cos(a), -92+11.2*math.sin(a); put(f'Post{(i+1) % 3}', X, Y, None, i*70, random.gauss(0, 4)); solid((X, Y, hy(Y), 0), (0, 0, 1), (.45, .45, 2.2))
g = G_('iron', 'koke'); g['iron'] += [box((0, 0, .62), (.95, .46, .34), 'iron', .05), box((.58, 0, .68), (.36, .26, .18), 'iron', .05)]; g['koke'].append(box((0, 0, .22), (.8, .7, .5), 'koke', .08)); build('Anvil', g); put('Anvil', 8.6, -86.5, None, 40); solid((8.6, -86.5, 11.2, 40), (0, 0, .4), (1.1, .7, .9)); PT['anvil'] = (7.9, -87.0)
rock2('BoulderA', (1.6, 1.3, 1.2), 5); rock2('BoulderB', (.9, 1.1, .75), 8, sub=3); rock2('Peak', (2.5, 2.0, 6.4), 21, hs=(.5, .8), k=26, amp=.07); rock2('PeakB', (1.5, 1.3, 4.2), 33, hs=(.5, .82), k=22, amp=.07); rock2('Slab', (1.5, 1.2, .16), 40, sub=3, hs=(.55, .9), k=14, amp=.02)
put('BoulderA', -9.6, -84.6, 11.5, 30, 0, 1.2); solid((-9.6, -84.6, 11.2, 30), (0, 0, 1), (2.8, 2.4, 2.4)); PT['rock'] = (-7.7, -85.6); put('BoulderB', -8.2, -82.8, 11.3, 110); PT['logs'] = (-7.6, -97.6); put('Logs', -8.8, -98.4, None, 25, 0, 1.2); put('Logs', -9.9, -95.6, None, 80, 0, 1.); solid((-8.8, -98.4, 11.2, 25), (0, 0, .5), (2, 1.9, 1.1)); put('Fallen', 13.6, -101.5, None, 62)
# 岩座：しめ縄の磐、割れた石畳、板木
SH = G_('straw', 'hito'); pk = K['PeakIwa']; pv = np.array([v.co for v in pk.data.vertices])
def hug(t, z, w=.45): q = pv[np.abs(pv[:, 2]-z) < w]; return float((q[:, 0]*math.cos(t)+q[:, 1]*math.sin(t)).max()) if len(q) else 1.
RZ = .35; sag = lambda t: -.16*math.sin(t*2-.6)-.10*max(0, -math.sin(t)); HG = [hug(t, RZ) for t in np.linspace(0, 2*math.pi, 73)]; HG = np.convolve(np.r_[HG[-4:-1], HG, HG[1:4]], np.ones(5)/5, 'same')[3:-3]; hr = lambda t: float(np.interp(t % (2*math.pi), np.linspace(0, 2*math.pi, 73), HG))
SH['straw'] += [tube([((hr(t)+.09+.06*math.cos(t*22+p_))*math.cos(t), (hr(t)+.09+.06*math.cos(t*22+p_))*math.sin(t), RZ+.07*math.sin(t*22+p_)+sag(t)) for t in np.linspace(0, 2*math.pi, 121)], .088, 'straw', 6, .4, False) for p_ in (0, math.pi)]
for i in range(9): t = -math.pi/2+(i-4)*.36; c = Vector(((hr(t)+.20)*math.cos(t), (hr(t)+.20)*math.sin(t), RZ-.22+sag(t))); [SH['hito'].append(box((c.x+.03*(j % 2), c.y, c.z-.14*j), (.15, .008, .16), 'shoji', 0, (.1, 0, t+math.pi/2))) for j in range(3)] if i % 2 else SH['straw'].append(tube([tuple(c+Vector((0, 0, .1))), tuple(c+Vector((0, 0, -.42)))], [.05, .075], 'straw', 7, .3))
SH = {'straw': SH['straw'], 'shoji': SH['hito']}; build('Shime', SH)
put('Peak', 0, 27.6, 24.2, 0, 0, 1.75); put('Shime', 0, 27.6, 24.2, 0, 0, 1.75)
for X, Y, n_, s_, z_ in ((-7.4, 27.0, 'PeakB', 1.5, 22.6), (8.0, 26.2, 'Peak', 1.05, 22.8), (-14.2, 21.6, 'Peak', 1.0, 22.4), (15.8, 20.6, 'PeakB', 1.9, 23), (-18.4, 12.2, 'PeakB', 1.35, 22.4), (19.2, 9.6, 'PeakB', 1.2, 22.), (-10.6, 25.6, 'BoulderA', 1.7, 21.5), (11.8, 24.6, 'BoulderA', 1.5, 21.4), (17.2, 15.6, 'BoulderA', 1.3, 21.4), (-16.6, 17.0, 'BoulderA', 1.4, 21.4), (-16.2, 2.2, 'BoulderA', 1.2, 21.3), (16.4, 1.4, 'BoulderA', 1.3, 21.3), (4.2, 26.4, 'BoulderB', 1.6, 21.4), (-4.4, 26.2, 'BoulderB', 1.7, 21.4), (-13.2, 23.4, 'BoulderB', 1.4, 21.3), (17.8, 12.6, 'BoulderB', 1.3, 21.3)): put(n_, X, Y, z_, random.uniform(0, 360), random.gauss(0, 4), s_)
for X, Y, z_, s_ in ((-34, 24, 17, 3.0), (31, 33, 15, 3.4), (-24, 46, 14, 3.6), (12, 54, 13, 4.2), (38, 10, 12, 2.6), (-40, 4, 11, 2.8), (-6, 60, 9, 3.4)): put('Peak', X, Y, z_, random.uniform(0, 360), random.gauss(0, 4), s_)      # 雲から出た遠い岩
for _ in range(60):      # 縁の欠けた岩
    a = random.uniform(0, 6.283); r_ = random.uniform(16.4, 19.5); X, Y = r_*math.cos(a), 12+r_*math.sin(a)
    if Y < 1 and abs(X) < 6: continue
    put(random.choice(('RockA', 'BoulderB', 'RockB')), X, Y, land(X, Y)+.05, random.uniform(0, 360), random.gauss(0, 9), random.uniform(.6, 1.3))
for _ in range(9): a = random.uniform(0, 6.283); r_ = random.uniform(3, 14); put('Paper', r_*math.cos(a), 12+r_*math.sin(a), 21.03, random.uniform(0, 360), 0, .9)
for _ in range(120):
    r_, a = 15.4*math.sqrt(random.random()), random.uniform(0, 6.283); X, Y = r_*math.cos(a), 12+r_*math.sin(a); put('Slab', X, Y, 20.93+random.uniform(-.03, .02), random.uniform(0, 360), random.gauss(0, 1.1), random.uniform(.7, 1.6))
g = G_('plank', 'straw'); g['plank'] += [P_((q*.72, 0, 1.05), (.12, .12, 2.3), .02) for q in (-1, 1)]+[P_((0, 0, 2.12), (1.9, .14, .14), .02, along=0), box((0, 0, 1.35), (1.05, .13, .52), 'plank', .04, along=0), tube([(.55, -.12, .5), (.55, -.12, 1.1)], .028, 'plank', 7), tube([(.45, -.12, 1.12), (.65, -.12, 1.12)], .065, 'plank', 9)]; g['straw'] += [tube([(q*.36, 0, 1.6), (q*.36, 0, 2.08)], .02, 'straw', 5, .2) for q in (-1, 1)]; build('Bangi', g)
for i, (X, Y, a) in enumerate(((-11.0, 5.0, 60), (11.4, 6.2, -62))): put('Bangi', X, Y, 21, a); PT[f'bangi{i+1}'] = (X, Y); solid((X, Y, 21, a), (0, 0, 1), (1.7, .4, 2))
# 灯籠・地蔵・木・下草
for y0, y1 in ((-160, -138), (-122, -108.8), (-76, -62.8), (-26, -8.4)):
    n_ = max(2, round((y1-y0)/5.5))
    for k in range(n_+1):
        Y = y0-.6+(y1-y0+1.2)*k/n_
        for q in (-1, 1): put('Toro', q*3.35, Y, hy(Y)-.05, random.uniform(0, 60), random.gauss(0, 2.5), .98); solid((q*3.35, Y, hy(Y), 0), (0, 0, 1), (.6, .6, 2))
for X, Y, a in ((3.2, -127.6, -70), (-3.6, -104.6, 40), (3.4, -58.4, 200), (-3.0, -29.4, 60)): put('Jizo', X, Y, None, a, 0, 1.); solid((X, Y, hy(Y), a), (0, 0, .6), (.6, .6, 1.2))
PT['jizo'] = (3.2, -127.6); BLOCK = [(1.5, -60, 5.5), (-27, -44, 11.5), (0, -132, 6), (*BELL, 4.4), (POND[0], POND[1], 9.4)]; pts = []; n_ = 0
bad = lambda x, y, m: any(math.hypot(x-a, y-b) < r+m for a, b, r in BLOCK) or (abs(y+132) < 2.2 and abs(x) < 20)
while len(pts) < 230 and n_ < 30000:
    n_ += 1; X, Y = random.uniform(-34, 34), random.uniform(-190, -9); d = sd(X, Y)
    if d < 1.9 or d > 21 or bad(X, Y, .4) or random.random() < d/26 or any((X-p)**2+(Y-q)**2 < 7.8 for p, q in pts): continue
    pts.append((X, Y)); put(f'Sugi{random.choice((0, 1, 2, 0))}', X, Y, land(X, Y)-.05, random.uniform(0, 360), random.gauss(0, 1.2), random.uniform(.85, 1.2)); d < 2.6 and solid((X, Y, land(X, Y), 0), (0, 0, 2), (1.3, 1.3, 5), 'Stump')
n_ = 0
while n_ < 520:
    X, Y = random.uniform(-26, 26), random.uniform(-186, -8); d = sd(X, Y)
    if d < .2 or d > 9 or bad(X, Y, -1.2) or random.random() < d/12: continue
    n_ += 1; k = n_ % 7; put(('Fern', 'Fern', 'FernB', 'Fern', 'FernB', 'Fern', random.choice(('RockA', 'RockB', 'BoulderB')))[k], X, Y, land(X, Y)-.03, random.uniform(0, 360), 0, random.uniform(.7, 1.45) if k < 6 else random.uniform(.5, 1.))
n_ = 0
while n_ < 66:      # 歩く所の落ち枝と紙
    X, Y = random.uniform(-14, 18), random.uniform(-168, -30); d = sd(X, Y)
    if d > -.3 or bad(X, Y, .3) or abs(X) < 2.6 and any(a < Y < b for a, b in ((-160, -138), (-122, -108.8), (-76, -62.8))): continue
    n_ += 1; put('Twig' if n_ % 5 else 'Paper', X, Y, land(X, Y)+.005, random.uniform(0, 360), 0, random.uniform(.7, 1.3))
for i, (a, b) in enumerate(((-160, -138), (-122, -108.8), (-76, -62.8), (-26, -8.4))):
    for j in range(5): k = random.randrange(int((b-a)/.44)); put('Paper', random.uniform(-1.3, 1.3), a+.22+.44*k, hy(a)+.14*(k+1)-.02+.03, random.uniform(0, 360), 0, .5)
for k in range(len(H)-1):      # 床：坂も平らも、見えない箱
    (a, za), (b, zb) = H[k], H[k+1]; q = math.hypot(b-a, zb-za); SOLID.append((0, round((a+b)/2, 2), round((za+zb)/2-1.0/math.cos(math.atan2(zb-za, b-a)), 3), 0, round(math.degrees(math.atan2(zb-za, b-a)), 3), 60 if a < -9 else 38, round(q+.05, 3), 2., 'Floor'))
VIEWS = dict(a=((.6, -171, 2.6), (0, -140, 7.5), 26, (0, -166, 0)), yard=((3, -108, 14.2), (-2, -88, 12.6), 24, (0, -100, 11.2)), court=((-6, -60, 18.6), (14, -44, 16.4), 24, (4, -52, 15.4)), hallout=((-8, -50, 17.4), (-24, -43, 18), 22, (-12, -45, 15.4)), hall=((-21.6, -44.3, 17.9), (-31, -44, 17.0), 19, (-23.8, -46.2, 16.2)), top=((2.5, -4, 23.4), (0, 20, 24.6), 22, (.4, 3.6, 21)), pond=((8, -50, 18), (17, -40, 14.6), 22, (10.6, -45, 15.4)), bell=((3, -62, 17.6), (10, -53, 17), 22, (6.4, -56.6, 15.4)))
