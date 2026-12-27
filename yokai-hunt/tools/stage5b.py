# 五章の後半：大広間・座敷・鏡の間・雪の中庭（stage5.py から読む）
def quad(P, uv, m, two=False):
    V = [tuple(p) for p in P]; F = [(0, 1, 2, 3)]; U = [uv]
    if two: V += V; F.append((7, 6, 5, 4)); U.append(uv[::-1])
    me = bpy.data.meshes.new('q'); me.from_pydata(V, [], F); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(U, np.float32).ravel()); me.materials.append(M(m)); o = bpy.data.objects.new('q', me); bpy.context.collection.objects.link(o); return o
def cell(q, c=2, r=2, e=.004): a, b = q % c, q//c; return [(a/c+e, b/r+e), ((a+1)/c-e, b/r+e), ((a+1)/c-e, (b+1)/r-e), (a/c+e, (b+1)/r-e)]
def room5(cx, cy, W, D, HH): solid((cx, cy, 0, 0), (0, 0, -1), (W+2, D+2, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2+.1), 0, HH/2), (.5, D, HH), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (0, q*(D/2+.1), HH/2), (W, .5, HH), 'House') for q in (-1, 1)]
# ---------------- 小物
def byobu(n, half):      # 六曲の屏風。折れ目ごとに向きが変わる
    g = GG(); g['byobu'] = []; w, h_ = .92, 2.35; x = -3*w*math.cos(.30); v0 = 0. if half else .5; y = 0.
    for i in range(6):
        s_ = 1 if i % 2 else -1; x1 = x+w*math.cos(.30); y1 = y-s_*w*math.sin(.30)*-1; g['byobu'].append(quad([(x, y, .07), (x1, y1, .07), (x1, y1, h_), (x, y, h_)], [(i/6+.002, v0+.004), ((i+1)/6-.002, v0+.004), ((i+1)/6-.002, v0+.496), (i/6+.002, v0+.496)], 'byobu')); a = math.atan2(y1-y, x1-x); c = ((x+x1)/2, (y+y1)/2)
        g['plank'] += [bx((c[0]-math.sin(a)*-.02, c[1]+math.cos(a)*.02, (h_+.07)/2), (w, .025, h_-.02), 'plank', 0, (0, 0, a))]+[bx((c[0], c[1], z), (w, .05, .06), 'plank', 0, (0, 0, a)) for z in (.07, h_)]+[bx((p[0], p[1], (h_+.07)/2), (.05, .05, h_+.05), 'plank', 0, (0, 0, a)) for p in ((x, y), (x1, y1))]; x, y = x1, y1
    bl(n, g)
byobu('ByobuA', False); byobu('ByobuB', True)
def zen(n, seed):      # 朱塗りの膳と、椀・皿。わきに座布団
    r = random.Random(seed); g = GG(); g['zabu'] = []; g['shu'] += [bx((0, 0, .27), (.62, .42, .035), 'shu', .006)]+[bx((x, y, .30), a, 'shu') for x, y, a in ((0, .2, (.62, .02, .05)), (0, -.2, (.62, .02, .05)), (.30, 0, (.02, .42, .05)), (-.30, 0, (.02, .42, .05)))]+[bx((a*.27, b*.17, .13), (.05, .05, .26), 'shu', .006) for a in (-1, 1) for b in (-1, 1)]
    for x, y in ((-.18, .08), (.02, -.08), (.19, .07)): g['iron'].append(lathe(((.29, .03), (.30, .035), (.32, .065), (.36, .075), (.355, .068), (.325, .01)), 12, 'iron', .3, (x+r.gauss(0, .015), y)))
    for x, y in ((-.16, -.10), (.20, -.09)): g['stone'].append(lathe(((.29, .035), (.305, .075), (.31, .08), (.300, .01)), 12, 'stone', .3, (x, y)))
    g['zabu'].append(cushion((r.gauss(0, .03), .72, 0), .62, r.gauss(0, .1))); bl(n, g)
def cushion(at, w, a=0.):
    n = 9; V = []; 
    for j in range(n):
        for i in range(n): u, v = i/(n-1)*2-1, j/(n-1)*2-1; e = max(abs(u), abs(v)); V.append((u*w/2*(1-.03*(1-abs(v))), v*w/2*(1-.03*(1-abs(u))), .025+.085*(1-e**4)**.7-.03*math.exp(-(u*u+v*v)*26)))
    F = [(j*n+i, j*n+i+1, (j+1)*n+i+1, (j+1)*n+i) for j in range(n-1) for i in range(n-1)]; o = mesh('z', V, F, mat=M('zabu')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/.7, c.y/.7)); o.rotation_euler = (0, 0, a); o.location = at; return o
zen('ZenA', 1); zen('ZenB', 2)
g = GG(); g['shu'] += [lathe(((.0, .24), (.03, .25), (.06, .20), (.08, .04), (1.05, .028), (1.10, .10)), 16, 'shu', .6)]+[tube([(.115*a+.0, .115*b, 1.10), (.20*a, .20*b, 1.72)], .016, 'shu', 5) for a in (-1, 1) for b in (-1, 1)]+[bx((0, 0, 1.73), (.46, .46, .03), 'shu')]; g['glow'].append(sweep('l', [[(x*r_, y*r_, z) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, r_ in ((1.11, .115), (1.71, .198))], M('glow'), smooth=False)); bl('Tate', g)      # 背の高い行灯
g = GG(); k_ = [(x, y) for x in (-.17, .17) for y in (-.17, .17)]; g['plank'] += [bx((x, y, .46), (.035, .035, .92), 'plank', .004) for x, y in k_]+[bx((0, 0, .05), (.46, .46, .05), 'plank', .008), bx((0, 0, .90), (.40, .40, .03), 'plank'), bx((0, 0, .36), (.36, .36, .025), 'plank'), tube([(-.15, 0, .92), (-.12, 0, 1.06), (.12, 0, 1.06), (.15, 0, .92)], .014, 'plank', 6)]; g['glow'].append(bx((0, 0, .62), (.31, .31, .50), 'glow'))
for a in (0, 1):
    for q in (-1, 1): grid(g, (0 if not a else q*.165, q*.165 if not a else 0, .62), .32, .50, 3, 3, .010, 'plank', .012, bool(a), .02)
bl('Oki', g)
def sham():      # 三味線：四角い胴、長い棹、三本の糸、撥
    g = GG(); g['ito'] = []; g['shoji'] = [bx((0, 0, .075), (.20, .24, .012), 'shoji', 0, sc=.4)]; g['shu'] = []; g['plank'] += [bx((0, 0, .035), (.215, .255, .075), 'plank', .02, sc=.6), tube([(0, .12, .055), (0, .82, .075)], .0155, 'plank', 8, .5), bx((0, .88, .070), (.045, .13, .03), 'plank', .008, (-.35, 0, 0))]+[tube([(-.055, y, .072), (.055, y, .072)], .008, 'plank', 6, .3) for y in (.85, .885, .92)]; g['ito'] += [tube([(x, -.12, .086), (x*.9, -.04, .095), (x*.6, .84, .092)], .0016, 'ito', 3, .3) for x in (-.012, 0, .012)]; g['ito'].append(bx((0, -.04, .088), (.05, .008, .016), 'ito')); g['shoji'].append(mesh('b', [(.20, -.05, .012), (.24, -.05, .012), (.29, .10, .012), (.15, .10, .012), (.20, -.05, .024), (.24, -.05, .024), (.29, .10, .016), (.15, .10, .016)], [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat=M('shoji'), smooth=False)); g['shoji'][-1].data.uv_layers.new(); return g
bl('Sham', sham())
g = GG(); g['zabu'] = [cushion((0, 0, 0), .72)]; bl('Zabuton', g)
# ---------------- 大広間
cx, cy = HALL; W, D, HH = 25.0, 46.0, 9.4; ZK = 6.4; YC = [-20.4, -13.6, -6.8, 0, 6.8, 13.6, 20.4]
g = GG()
for q in (-1, 1):
    for y in YC:
        x = q*8.1; g['shu'] += [bx((x, y, ZK/2), (.62, .62, ZK), 'shu', .05), bx((x, y, ZK-.05), (1.5, .50, .30), 'shu', .06), bx((x, y, ZK+.24), (2.3, .44, .28), 'shu', .06), bx((x, y, ZK-.36), (.86, .86, .16), 'shu', .04), bx((x, y, ZK+.02), (.48, 1.7, .26), 'shu', .06), bx((x+q*2.3, y, 5.3), (4.4, .28, .46), 'shu', .03, al=0)]; g['iron'] += [bx((x, y, .55), (.70, .70, 1.1), 'iron', .02), bx((x, y, 1.12), (.74, .74, .10), 'iron', .02)]; solid((cx+x, cy+y, 0, 0), (0, 0, 3), (.8, .8, 6), 'House')
    g['shu'] += [bx((q*8.1, 0, ZK+.55), (.50, D, .40), 'shu', .02, sc=2), bx((q*8.1, 0, 5.1), (.30, D, .40), 'shu', .02, sc=2), bx((q*8.1, 0, .04), (.5, D, .10), 'shu', 0, sc=2)]
    n = 7
    for i in range(n+1): y = -D/2+D*i/n; g['shu'].append(bx((q*W/2, y, 3.2), (.30, .30, 6.4), 'shu', .02))
    for z in (2.7, 3.0, 4.4, 5.6): g['shu'].append(bx((q*(W/2-.02), 0, z), (.22, D, .18), 'shu', sc=2))
    for i in range(n):
        y = -D/2+D*(i+.5)/n; L_ = D/n-.3; g['kin'] += [bx((q*(W/2+.02), y, 3.7), (.06, L_, 1.2), 'kin', sc=2.2), bx((q*(W/2+.02), y, 5.0), (.06, L_, 1.0), 'kin', sc=2.2)]
        if i % 3 == 1: g['shoji'].append(bx((q*(W/2+.03), y, 1.5), (.02, L_, 2.4), 'shoji', sc=1.2)); grid(g, (q*(W/2-.01), y, 1.55), L_, 2.3, 14, 9, .028, 'plank', .04, True); g['plank'] += [bx((q*(W/2), y, .22), (.05, L_, .44), 'plank')]
        else: g['kin'].append(bx((q*(W/2+.02), y, 1.4), (.06, L_, 2.6), 'kin', sc=2.2))
    # 折り上げの天井：金の弧
    for i in range(23):
        y = -D/2+D*(i+.5)/23; g['plank'].append(tube([(q*(7.85-1.45*(1-math.cos(t))), y-D/46, ZK+.75+1.55*math.sin(t)) for t in np.linspace(0, math.pi/2, 6)], .055, 'plank', 5))
    V = [(q*(7.95-1.5*(1-math.cos(t))), -D/2+D*j/12, ZK+.75+1.62*math.sin(t)) for j in range(13) for t in np.linspace(0, math.pi/2, 8)]; F = [(j*8+i, j*8+i+1, (j+1)*8+i+1, (j+1)*8+i) for j in range(12) for i in range(7)]; o = mesh('c', V, F if q > 0 else [f[::-1] for f in F], mat=M('kin')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n_: (c.y/2.2, (c.z*.9+c.x*.4)/2.2)); g['kin'].append(o)
    o = quad([(q*8.3, -D/2, 5.95), (q*W/2, -D/2, 5.75), (q*W/2, D/2, 5.75), (q*8.3, D/2, 5.95)][::-q], [(0, 0), (2, 0), (2, 20), (0, 20)], 'plank'); g['plank'].append(o); g['plank'] += [bx((q*10.3, y, 5.80), (4.2, .10, .12), 'plank') for y in np.arange(-D/2+.6, D/2, 1.2)]
for q in (-1, 1): g['plank'] += [bx((q*(W/2+.12), 0, 3.2), (.06, D+.2, 6.6), 'plank', sc=2), bx((q*8.32, 0, 6.5), (.05, D, 1.5), 'plank', sc=2)]
bl('HallS', g); put('HallS', cx, cy, 0)
ZT = ZK+2.36; nx_, ny_ = 11, 36; cw = 13.2/nx_; g = GG(); lf = []
g['goten'] = [];
V, F, U = [], [], []; r_ = random.Random(2)
for i in range(nx_):
    for j in range(ny_): x, y = -6.6+cw*i, -D/2+D/ny_*j; k = len(V); V += [(x, y, ZT), (x, y+D/ny_, ZT), (x+cw, y+D/ny_, ZT), (x+cw, y, ZT)]; F.append((k, k+1, k+2, k+3)); U.append(cell((i+j*2+(j//2)) % 4))
me = bpy.data.meshes.new('t'); me.from_pydata(V, [], F); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(U, np.float32).ravel()); me.materials.append(M('goten')); o = bpy.data.objects.new('t', me); bpy.context.collection.objects.link(o); g['goten'].append(o); g['plank'] += [bx((-6.6+cw*i, 0, ZT-.07), (.13, D, .16), 'plank', sc=2) for i in range(nx_+1)]+[bx((0, -D/2+D/ny_*j, ZT-.06), (13.2, .12, .14), 'plank') for j in range(ny_+1)]; bl('HallT', g); put('HallT', cx, cy, 0)
g = GG(); g['sumi5'] = []      # 前後の壁。奥（+y）は、牛車が突き破った大穴
for q in (-1, 1):
    y = q*D/2; g['shu'] += [bx((x, y, 3.3), (.40, .40, 6.6), 'shu', .02) for x in (-12.3, -8.1, 8.1, 12.3)]+[bx((0, y, z), (W, .30, .36), 'shu', .02, al=0) for z in (4.5, 5.5, 6.7)]; g['kin'] += [bx((0, y+q*.05, 6.1), (W, .06, .9), 'kin', sc=2.2), bx((0, y+q*.05, 7.8), (16.4, .06, 2.2), 'kin', sc=2.2)]
    for i in range(6): x = -8.1+16.2*(i+.5)/6; grid(g, (x, y, 5.0), 2.5, .74, 12, 4, .024, 'plank', .04); g['iron'].append(bx((x, y+q*.10, 5.0), (2.6, .03, .8), 'iron'))
    for q2 in (-1, 1): g['kin'].append(bx((q2*10.2, y+q*.05, 2.2), (4.0, .06, 4.4), 'kin', sc=2.2))
    for i in range(8):
        x = -8.1+16.2*(i+.5)/8
        if q > 0 and 1 < i < 6: continue
        if q < 0 and i in (3, 4): g['plank'] += boards(x-.98, x+.98, y+.02, False, 0, 4.3, 0, .33, 'plank'); continue
        g['shoji'].append(bx((x, y+q*.03, 2.5), (1.9, .02, 3.6), 'shoji', sc=1.2)); grid(g, (x, y, 2.5), 1.96, 3.6, 8, 11, .028, 'plank', .045); g['plank'].append(bx((x, y, .36), (1.96, .06, .72), 'plank'))
r_ = random.Random(9); y = D/2
for q in (-1, 1):
    for i in range(34):      # 裂けて突き出た板と桟
        a = r_.uniform(-.5, 1.1); L_ = r_.uniform(.7, 2.6); z = r_.uniform(.1, 4.2); x0 = q*(4.05-(.5 if z < 1.2 else 0)); g['plank'].append(bx((x0-q*L_*.34*math.cos(a), y-r_.uniform(-.1, .9), z+math.sin(a)*L_*.3), (L_, .035, r_.uniform(.05, .22)), 'plank', 0, (r_.gauss(0, .3), -q*a*-1, r_.gauss(0, .35)*q)))
    for i in range(20): x = q*r_.uniform(1.6, 5.4); g['plank'].append(bx((x, y-r_.uniform(.1, 2.6), r_.uniform(.04, .35)), (r_.uniform(.6, 2.2), .04, r_.uniform(.08, .24)), 'plank', 0, (r_.gauss(0, .5), r_.gauss(0, .22), r_.uniform(0, 3.1))))
g['yami'] = [bx((0, y+2.4, 3), (16, .1, 8), 'yami'), bx((0, -D/2-.22, 3.3), (6, .05, 6.6), 'yami')]+[bx((q*4.6, y+1.2, 3), (.1, 2.4, 8), 'yami') for q in (-1, 1)]; g['plank'] += [bx((q*8.6, q2*(D/2+.12), 3.4), (8.2, .06, 7.0), 'plank', sc=2) for q in (-1, 1) for q2 in (-1, 1)]; bl('HallF', g); put('HallF', cx, cy, 0)
ground('LandHall', cx-W/2, cx+W/2, cy-D/2, cy+D/2, 'tatami5', 1.0, 1.96, lambda x, y: 0)
part('Wadachi', 'wadachi', [quad([(-4.4, 2.5, .012), (4.4, 2.5, .012), (4.4, 23, .012), (-4.4, 23, .012)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'wadachi')]); put('Wadachi', cx, cy, 0)
for q in (-1, 1):
    for i in range(12):
        y = -17.6+i*3.0
        if q < 0 and 1.2 < y < 7.2 or abs(((y+20.4) % 6.8)-0) < .8: continue
        put('Zen'+'AB'[i % 2], cx+q*6.6, cy+y, 0, -90*q)
    for i, y in enumerate(YC[:-1]):
        if q < 0 and i in (3,): continue
        put('Byobu'+'AB'[(i+(q > 0)) % 2], cx+q*11.0, cy+y+3.4, 0, -90*q)
    for y in YC[::2]: put('Tate', cx+q*7.3, cy+y+.9, 0, 0); LIGHT.append((cx+q*6.9, cy+y+.9, 2.0, 21, 1.35))
g = GG(); g['kurot'] = [bx((0, 0, .17), (4.6, 3.6, .34), 'kurot', .02, sc=2)]; bl('Butai', g); put('Butai', cx-9.9, cy+3.6, 0); solid((cx-9.9, cy+3.6, 0, 0), (0, 0, .17), (4.6, 3.6, .34)); put('Zabuton', cx-10.0, cy+3.9, .34, 8); put('Sham', cx-9.1, cy+3.4, .34, -60); LIGHT += [(cx, cy+21, 3.0, 26, .5, 1), (cx, cy-8, 6.5, 30, .5), (cx, cy+8, 6.5, 30, .5)]
room5(cx, cy, W, D, HH); PT.update(call=(0, 107), hallIn=(cx, cy-19.6), hall=(cx, cy), hallOut=(cx, cy+18.6), sham=(cx-7.0, cy+3.4))
# ---------------- 五人の客の座敷
cx, cy = ROOM; W, D, HH = 9.6, 9.0, 3.5; g = GG(); g['akatsuchi'] = []
wl = lambda c, s_: g['akatsuchi'].append(bx(c, s_, 'akatsuchi', sc=2.4))
wl((-W/2, 0, HH/2), (.08, D, HH)); wl((0, D/2, 3.2), (W, .08, .6)); wl((0, -D/2, HH/2), (W, .08, HH)); wl((-W/2+1.0, D/2, HH/2), (2.0, .08, HH)); wl((W/2, 0, 3.2), (.08, D, .6))
g['plank'] += [bx((x, y, HH/2), (.17, .17, HH), 'plank', .01) for x, y in [(-W/2, y) for y in (-4.5, -1.5, 1.5, 4.5)]+[(W/2, y) for y in (-4.5, 0, 4.5)]+[(-W/2+2.0, D/2), (.9, D/2)]+[(x, -D/2) for x in (-1.6, 1.6)]]+[bx((0, q*D/2, z), (W, .16, .15), 'plank', al=0) for q in (-1, 1) for z in (2.10, 2.92, HH-.05)]+[bx((q*W/2, 0, z), (.16, D, .15), 'plank') for q in (-1, 1) for z in (2.10, 2.92, HH-.05)]
XS = (-W/2+2.0, W/2); w_ = (XS[1]-XS[0])/4
for i in range(4): x = XS[0]+w_*(i+.5); g['glow'].append(bx((x, D/2+.05, 1.28), (w_, .02, 1.62), 'glow')); grid(g, (x, D/2, 1.28), w_-.02, 1.62, 6, 7, .022, 'plank', .04); g['plank'].append(bx((x, D/2, .24), (w_-.02, .05, .48), 'plank')); g['shoji'].append(bx((x, D/2+.03, 2.5), (w_, .02, .66), 'shoji', sc=1.2)); grid(g, (x, D/2, 2.5), w_-.02, .66, 6, 3, .022, 'plank', .04)
for i in range(4): y = -D/2+D*(i+.5)/4; g['shoji'].append(bx((W/2+.03, y, 1.28), (.02, D/4, 1.62), 'shoji', sc=1.2)); grid(g, (W/2, y, 1.28), D/4-.02, 1.62, 7, 7, .022, 'plank', .04, True); g['plank'].append(bx((W/2, y, .24), (.05, D/4-.02, .48), 'plank'))
g['plank'] += [bx((0, 0, HH+.10), (W+.3, D+.3, .05), 'plank', sc=1.6)]+[bx((0, -D/2+D*(i+.5)/11, HH+.03), (W, .07, .09), 'plank', al=0) for i in range(11)]+boards(-1.45, 1.45, -D/2+.06, False, 0, 2.05, 0, .30, 'plank')
g['plank'] += [bx((q*(W/2+.12), 0, HH/2), (.05, D+.3, HH+.5), 'plank', sc=2) for q in (-1, 1)]+[bx((0, q*(D/2+.12), HH/2), (W+.3, .05, HH+.5), 'plank', sc=2) for q in (-1, 1)]
bl('Zashiki', g); put('Zashiki', cx, cy, 0); ground('LandRoom', cx-W/2, cx+W/2, cy-D/2, cy+D/2, 'tatami5', 1.0, 1.96, lambda x, y: 0); room5(cx, cy, W, D, HH)
g = GG(); g['kurot'] = [bx((0, 0, .36), (2.5, 1.15, .07), 'kurot', .012, sc=1.6)]+[bx((a*1.12, b*.46, .17), (.13, .13, .34), 'kurot', .012) for a in (-1, 1) for b in (-1, 1)]+[bx((0, b*.5, .29), (2.2, .05, .08), 'kurot') for b in (-1, 1)]; bl('Taku', g); put('Taku', cx, cy-.3, 0); solid((cx, cy-.3, 0, 0), (0, 0, .4), (2.6, 1.3, .8))
g = GG(); g['stone'] = [lathe(((0, .032), (.01, .036), (.075, .043), (.08, .040), (.06, .034), (.055, .01)), 14, 'stone', .3)]; g['shu'] = [lathe(((-.006, .05), (.002, .062), (.0, .02)), 14, 'shu', .3)]; bl('Yunomi', g)
g = GG(); g['iron'] += [lathe(((.0, .22), (.05, .27), (.22, .30), (.36, .27), (.37, .22), (.30, .20), (.28, .01)), 22, 'iron', .7), lathe(((.36, .06), (.38, .14), (.46, .175), (.55, .15), (.585, .07), (.60, .07), (.615, .02), (.64, .02), (.65, .005)), 20, 'iron', .6), tube([(.15, 0, .47), (.23, 0, .52), (.26, 0, .59)], [.03, .022, .017], 'iron', 7), tube([(-.12, 0, .56), (-.13, 0, .70), (0, 0, .80), (.13, 0, .70), (.12, 0, .56)], .011, 'iron', 6)]; g['glowr'].append(lathe(((.285, .19), (.30, .01)), 12, 'glowr')); g['plank'].append(bx((0, 0, .01), (.74, .66, .03), 'plank')); bl('Hibachi', g); put('Hibachi', cx-3.7, cy+.6, 0, 200); solid((cx-3.7, cy+.6, 0, 0), (0, 0, .4), (.8, .8, .8)); put('Oki', cx-3.9, cy+3.7, 0, 0); LIGHT += [(cx-3.6, cy+3.2, 1.0, 15, 1.6), (cx, cy+3.6, 1.6, 15, .9), (cx, cy-1.0, 2.8, 14, .45)]
SEAT = [(-2.2, .0), (-1.15, 1.3), (.35, 1.45), (1.85, 1.2), (2.5, -.35)]      # 五枚の座布団。障子の影は、並びの順に四つ
CUPS = [(-.95, .0), (-.6, .28), (0, 0), (.65, .28), (.95, -.1)]
for i, (x, y) in enumerate(SEAT):
    put('Zabuton', cx+x, cy+y-.3, 0, (90, 35, 5, -30, -80)[i]); PT[f'seat{i+1}'] = (cx+x, cy+y-.3)
    if i != 2: put('Yunomi', cx+CUPS[i][0], cy+CUPS[i][1]-.3, .40)
for k, i in enumerate((0, 1, 3, 4)):      # 影は、ひとつずつ部品にして動かせるように
    x = XS[0]+(XS[1]-XS[0])*(i+.5)/5; u = k*.25; part(f'Kage{k+1}', 'kage', [quad([(-.76, 0, 0), (.76, 0, 0), (.76, 0, 1.62), (-.76, 0, 1.62)], [(u+.004, .004), (u+.246, .004), (u+.246, .996), (u+.004, .996)], 'kage')]); put(f'Kage{k+1}', cx+x, cy+D/2+.022, .47); PT[f'kage{k+1}'] = (cx+x, cy+D/2)
PT.update(roomIn=(cx, cy-3.6), room=(cx, cy-1.9), kettle=(cx-2.9, cy+.4), roomOut=(cx, cy-3.9))
# ---------------- 鏡の間
cx, cy = MIRR; W, D, HH = 9.4, 28.0, 4.3; g = GG(); n = 8; B = D/n
for q in (-1, 1):
    for i in range(n+1): g['plank'].append(bx((q*W/2, -D/2+B*i, HH/2), (.26, .26, HH), 'plank', .015))
    for i in range(n):
        y = -D/2+B*(i+.5)
        if i % 2: g['plaster'].append(bx((q*W/2, y, 1.6), (.08, B, 3.2), 'plaster', sc=2.4)); g['plank'] += boards(y-B/2+.13, y+B/2-.13, q*(W/2-.03), True, 0, .7, 0, .28, 'plank')
        else: g['shoji'].append(bx((q*(W/2+.03), y, 1.75), (.02, B, 2.5), 'shoji', sc=1.2)); grid(g, (q*W/2, y, 1.75), B-.2, 2.5, 8, 7, .03, 'plank', .045, True); g['plank'].append(bx((q*W/2, y, .25), (.06, B, .5), 'plank'))
        g['shoji'].append(bx((q*(W/2+.03), y, 3.72), (.02, B, .74), 'shoji', sc=1.2)); grid(g, (q*W/2, y, 3.72), B-.2, .74, 10, 4, .026, 'plank', .045, True)
    g['plank'] += [bx((q*W/2, 0, z), (.22, D, .20), 'plank', sc=2) for z in (3.2, HH-.06)]+[bx((q*1.95, 0, .035), (.14, D, .08), 'plank', sc=2)]
g['plank'] += [bx((0, 0, HH+.42), (W, D, .05), 'plank', sc=1.6)]+[bx((0, -D/2+D*i/16, HH+.30), (W, .16, .22), 'plank', al=0) for i in range(17)]+[bx((x, 0, HH+.20), (.14, D, .16), 'plank', sc=2) for x in (-2.4, 2.4)]
for y in (-D/2+B*3, -D/2+B*6): g['plank'] += [bx((0, y, 3.15), (W, .24, .26), 'plank', al=0), bx((0, y, HH), (W, .2, .2), 'plank', al=0)]; [grid(g, (q*2.3, y, 3.7), 4.4, .80, 26, 6, .018, 'plank', .035) for q in (-1, 1)]
for q in (-1, 1): g['plaster'].append(bx((0, q*D/2, HH/2), (W, .08, HH), 'plaster', sc=2.4)); g['plank'] += [bx((x, q*(D/2-.05), HH/2), (.24, .24, HH), 'plank', .012) for x in (-1.9, 1.9)]+[bx((0, q*(D/2-.05), 3.2), (W, .2, .2), 'plank', al=0)]
g['plank'] += boards(-1.75, 1.75, -D/2+.06, False, 0, 3.05, 0, .32, 'plank'); g['yami'] = [bx((0, D/2-.08, 1.6), (3.6, .06, 3.1), 'yami')]; g['plank'] += [bx((q*(W/2+.12), 0, HH/2), (.05, D+.3, HH+.9), 'plank', sc=2) for q in (-1, 1)]+[bx((0, q*(D/2+.12), HH/2), (W+.3, .05, HH+.9), 'plank', sc=2) for q in (-1, 1)]; bl('Kagamima', g); put('Kagamima', cx, cy, 0); room5(cx, cy, W, D, HH)
ground('LandMir', cx-W/2, cx+W/2, cy-D/2, cy+D/2, 'tatami5', 1.0, 1.96, lambda x, y: 0); ground('LandMirK', cx-1.9, cx+1.9, cy-D/2, cy+D/2, 'kurot', 1.0, 2.6, lambda x, y: .02)
def kyodai(n, mode, R_=(.42, .56), big=False):      # 鏡台。丸い鏡は、台の両脇の柱に挟まれて少し仰向く
    g = GG(); g['kagami'] = []; a, b = R_; z0 = .50 if not big else .62; w = a*2+.62; zc = z0+b+.16; tl = -.14
    g['shu'] += [bx((0, 0, z0-.05), (w+.25, .56, .06), 'shu', .01), bx((0, 0, z0-.18), (w+.12, .50, .20), 'shu', .01)]+[bx((p*(w/2+.02), r*.20, (z0-.2)/2), (.09, .09, z0-.2), 'shu', .012) for p in (-1, 1) for r in (-1, 1)]+[bx((p*w*.25, -.255, z0-.18), (w*.42, .02, .13), 'shu', .004) for p in (-1, 1)]+[tube([(p*(a+.30), .06, z0-.02), (p*(a+.17), .07, z0+.24), (p*(a+.075), .06, zc-.10), (p*(a+.10), .05, zc+.10)], [.05, .040, .032, .038], 'shu', 7, .6) for p in (-1, 1)]+[bx((0, .06, z0+.05), (a*2+.4, .07, .08), 'shu', .01)]
    N_ = 40; an = np.arange(N_+1)/N_*2*math.pi; R3 = lambda x, z, y=0: (x, .05+y*math.cos(tl)-z*math.sin(tl), zc+z*math.cos(tl)+y*math.sin(tl))
    g['bronze'] = [tube([R3((a+.02)*math.cos(t), (b+.02)*math.sin(t)) for t in an], .038, 'bronze', 7, .5, False)]; me = bpy.data.meshes.new('k'); V = [R3(0, 0, -.012)]+[R3(a*math.cos(t), b*math.sin(t), -.012) for t in an[:-1]]; F = [(0, i+1, (i+1) % N_+1) for i in range(N_)]; me.from_pydata(V, [], F); ul = me.uv_layers.new(); o_ = .5 if mode else 0
    UV_ = [(o_+.25, .5)]+[(o_+.25+.24*math.cos(t), .5+.48*math.sin(t)) for t in an[:-1]]; ul.data.foreach_set('uv', np.array([UV_[k] for f in F for k in f], np.float32).ravel()); me.materials.append(M('kagami')); o = bpy.data.objects.new('k', me); bpy.context.collection.objects.link(o); g['kagami'].append(o); g['bronze'].append(fix(lathe([(0, .01), (.0, a*.98), (.02, a*.6), (.03, .01)], 20, 'bronze', .6))); q = g['bronze'][-1]; q.scale = (1, b/a, 1); q.rotation_euler = (-math.pi/2+tl, 0, 0); q.location = R3(0, 0, .012); bpy.context.view_layer.update()
    if not big:
        g['shoji'] += [bx((-w/2+.02, -.05, z0+.05), (.20, .16, .12), 'shoji', .01, (0, 0, .2)), lathe(((z0-.02, .02), (z0, .055), (z0+.005, .01)), 12, 'shoji', .3, (w/2-.12, -.12))]; g['plank'] += [tube([(x, -.17, z0-.01), (x+.17, -.13+x*.05, z0-.01)], .007, 'plank', 5, .3) for x in (-.1, -.04)]+[bx((.16, -.15, z0-.012), (.18, .06, .012), 'plank', .003, (0, 0, .3))]; g['kin'].append(bx((0, -.268, z0-.18), (.05, .012, .02), 'kin'))
    bl(n, g)
kyodai('Kyodai', 0); kyodai('KyodaiY', 1); kyodai('OkaK', 0, (.86, .86), True); kyodai('OkaY', 1, (.86, .86), True)
def iko(n, seed):      # 衣桁に掛けた打掛：左右の袖が下がり、裾が床へ流れる
    r = random.Random(seed); g = GG(); g['uchi'] = []; g['plank'] += [bx((p*1.05, 0, .92), (.055, .055, 1.84), 'plank', .008) for p in (-1, 1)]+[bx((0, 0, z), (2.1, .035, .05), 'plank', al=0) for z in (.35, 1.05)]+[tube([(-1.32, 0, 1.90), (-1.2, 0, 1.86), (1.2, 0, 1.86), (1.32, 0, 1.90)], .030, 'plank', 7)]+[bx((p*1.05, 0, .04), (.09, .56, .08), 'plank', .01) for p in (-1, 1)]
    for s_ in (-1, 1):
        nx, nz = 26, 14; V = []
        for j in range(nz+1):
            t = j/nz
            for i in range(nx+1):
                u = i/nx*2-1; e = max(0, (abs(u)-.42)/.58); zb = .62*min(1, e*30) if abs(u) > .42 else .05; z = 1.90-(1.90-zb)*t; x = u*(.92+.06*t*(1-e))*(1+.10*t*(1-min(1, e*4))); V.append((x, s_*(.045+.05*t+.035*t*math.sin(u*17+seed)+.02*math.sin(u*31+t*3))-(.16*t**4*(1 if s_ < 0 else -.2)*(1-min(1, e*3))), z))
        F = [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(nz) for i in range(nx) if not (j > 5 and abs(abs((i+.5)/nx*2-1)-.42) < .03)]; o = mesh('u', V, [f[::-1] for f in F] if s_ < 0 else F, mat=M('uchi')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.5, c.z/1.5)); g['uchi'].append(o)
    bl(n, g)
iko('IkoA', 1); iko('IkoB', 5)
YM = [-10.4, -5.4, -.2, 5.2]; k = 0; SNOW = 5
for i, y in enumerate(YM):
    for q in (-1, 1):
        put('KyodaiY' if k == SNOW else 'Kyodai', cx+q*2.75, cy+y, 0, -90*q, 0, 1.12); solid((cx+q*2.75, cy+y, 0, -90*q), (0, 0, .8), (1.7, .7, 1.6)); put('Zabuton', cx+q*2.05-q*-.0, cy+y+1.15, .0, 5*q); PT[f'mir{k+1}'] = (cx+q*1.6, cy+y); k += 1
        put('Iko'+'AB'[(i+(q > 0)) % 2], cx+q*4.1, cy+y+(1.9 if i < 3 else 2.4), 0, -90*q)
    g_ = None
g = GG(); lamp5(g, 0, 0, 0, 1.5); g['plank'].append(tube([(0, 0, .1), (0, 0, 1.0)], .01, 'plank', 4)); bl('Tsuri', g)
for i in range(6):
    for q in (-1, 1): put('Tsuri', cx+q*2.9, cy-12+i*4.5, 3.35-.06*(i % 2)); 
LIGHT += [(cx+q*2.2, cy-10+i*6.6, 2.5, 15, 1.15, 2) for i in range(4) for q in (-1, 1)]
put('OkaK', cx, cy+D/2-1.0, 0, 0, 0, 1.25); put('OkaY', cx, cy+D/2-1.0, 0, 0, 0, 1.25); solid((cx, cy+D/2-.9, 0, 0), (0, 0, 1), (3.2, .8, 2)); PT.update(mirIn=(cx, cy-12.6), mir=(cx, cy), oka=(cx, cy+D/2-2.6)); 
# ---------------- 雪の中庭
cx, cy = GARD; W, D = 41.0, 40.0
def kairo(n, L_, dark, seed):      # 中庭を囲む二階建て。前は -y、縁側つき
    random.seed(seed); g = GG(); m = max(3, round(L_/2.9)); B = L_/m; Z0 = .56
    g['kurot'] = [bx((0, -1.35, Z0-.05), (L_, 2.7, .10), 'kurot', sc=2)]; g['plank'] += [bx((-L_/2+L_*i/m, -2.45, Z0/2), (.2, .2, Z0), 'plank') for i in range(m+1)]; g['iron'] += [bx((0, -.6, .25), (L_, .05, .5), 'iron')]
    g['plank'] += [bx((-L_/2+B*i, 0, 1.95), (.22, .22, 2.8), 'plank') for i in range(m+1)]+[bx((0, 0, 3.2), (L_, .2, .26), 'plank'), bx((0, 0, 2.62), (L_, .14, .12), 'plank')]; g['shu'] += [bx((-L_/2+B*i, -2.5, 1.95), (.24, .24, 2.85), 'shu', .015) for i in range(m+1)]+[bx((0, -2.5, 3.26), (L_, .2, .24), 'shu', al=0)]
    rail(g, -L_/2, L_/2, -2.5, Z0, .80, 'shu', 1.45, False, True) if n != 'KairoD' else [rail(g, a, b, -2.5, Z0, .80, 'shu', 1.45, False, True) for a, b in ((-L_/2, -1.6), (1.6, L_/2))]
    for i in range(m):
        x = -L_/2+B*(i+.5); w = B-.24
        if i in dark: g.setdefault('yami', []).append(bx((x, .3, 1.6), (w, .05, 2.1), 'yami')); grid(g, (x-w*.36, .1, 1.6), w*.28, 2.0, 3, 7)
        else: lit(g, x, 1.80, w, 1.56, 8, 5); g['plank'] += boards(x-w/2, x+w/2, .02, False, Z0, 1.02, 0, .3, 'plank')
        g['plaster'].append(bx((x, .04, 2.92), (w, .06, .5), 'plaster', sc=2.4))
    pent(g, L_, -3.5, .3, 3.30, 4.35, snow=True); row(g, -L_/2, L_/2, -3.1, 3.12, 1.0, 1.0, 99); z = 4.55
    g['plank'].append(bx((0, -.45, z-.05), (L_, 1.3, .12), 'plank')); rail(g, -L_/2, L_/2, -1.0, z, .86, 'shu', 1.45, False, True); g['shu'] += [bx((-L_/2+B*i, -1.0, z+1.4), (.18, .18, 2.8), 'shu') for i in range(m+1)]+[bx((0, -1.0, z+2.72), (L_, .18, .22), 'shu', al=0)]; g['plank'] += [bx((-L_/2+B*i, .35, z+1.4), (.2, .2, 2.8), 'plank') for i in range(m+1)]+[bx((0, .35, z+2.6), (L_, .2, .3), 'plank')]
    for i in range(m):
        x = -L_/2+B*(i+.5); w = B-.24
        if (i+seed) % 4 == 1: g['plank'] += boards(x-w/2, x+w/2, .36, False, z, z+2.5, 0, .3, 'plank')
        elif (i+seed) % 4 == 3: g['shoji'].append(bx((x, .40, z+1.2), (w, .02, 2.3), 'shoji', sc=1.2)); grid(g, (x, .35, z+1.2), w, 2.3, 8, 7)
        else: lit(g, x, z+1.30, w, 1.9, 8, 6, .35); g['plank'].append(bx((x, .36, z+.18), (w, .05, .36), 'plank'))
    row(g, -L_/2, L_/2, -1.85, z+2.50, 1.2, .95, 99); pent(g, L_, -2.4, 3.2, z+2.75, z+5.4, snow=True); g['kawara'] += [bx((0, 3.3, z+5.6), (L_, .4, .5), 'kawara', .04, sc=2.4)]; g['yuki'].append(bx((0, 3.3, z+5.92), (L_, .46, .16), 'yuki', .05, sc=2.4)); bl(n, g)
kairo('KairoA', 14.5, (2,), 1); kairo('KairoB', 14.5, (1,), 2); kairo('KairoC', 14.5, (3,), 3); kairo('KairoD', 14.5, (2,), 4)
for k_, (dx, dy, a) in enumerate(((0, D/2+2.6, 0), (0, -D/2-2.6, 180), (-W/2-2.6, 0, 90), (W/2+2.6, 0, -90))):
    for i in (-1, 0, 1):
        x, y = (dx+i*14.5, dy) if k_ < 2 else (dx, dy+i*14.5); put('KairoD' if k_ == 1 and i == 0 else 'Kairo'+'ABC'[(i+k_+1) % 3], cx+x, cy+y, 0, a)
    s_ = (W+8, 1, 6) if k_ < 2 else (1, D+8, 6); q = -.0; solid((cx+dx, cy+dy, 0, 0), (0, 0, 3), s_, 'House'); 
    if k_ != 1: solid((cx+dx-(1 if dx > 0 else -1)*1.6*(k_ > 1), cy+dy-1.6*(k_ == 0), 0, 0), (0, 0, .7), (W, 2.0, 1.5) if k_ < 2 else (2.0, D, 1.5))
    else: solid((cx, cy+dy+1.3, 0, 0), (0, 0, .28), (W, 2.6, .56), 'Floor'); [solid((cx, cy+dy+2.5, 0, 0), (q*11.2, 0, .9), (19.2, .2, 1.8)) for q in (-1, 1)]
def yk(x, y): d = math.hypot(x-cx-.0, y-(cy+13)); e = min(W/2-abs(x-cx), D/2-abs(y-cy)); return .05*wob(x*2.2, y*2.2)*.5+.22*math.exp(-(d/2.6)**2)+.26*sm((1.6-e)/1.6)*(0 if abs(x-cx) < 2.2 and y < cy else 1)-.02
ground('LandYuki', cx-W/2-1.5, cx+W/2+1.5, cy-D/2-1.5, cy+D/2+1.5, 'yuki', .62, 3.4, yk); solid((cx, cy, 0, 0), (0, 0, -1), (W+4, D+4, 2), 'Floor')
g = GG(); g['stone'] += [bx((0, .36*i-.5, .46-.18*i), (2.8, .42, .20), 'stone', .03, sc=1.2) for i in range(3)]; g['yuki'] += [bx((0, .36*i-.5, .575-.18*i), (2.7, .36, .05), 'yuki', .02) for i in range(3)]; bl('Dan', g); put('Dan', cx, cy-D/2+.55, 0); SOLID.append((cx, cy-D/2+.55, .18, 0, -24, 2.8, 1.5, .12, 'Floor'))
# 椿の木：曲がった幹が低く分かれ、丸く広がる
def tsubaki():
    r = random.Random(11); ps, sn, cs = [], [], []
    def br(p, d, L_, r0, k):
        P = [Vector(p)]; d = Vector(d).normalized(); n = 6; 
        for i in range(n): d = (d+Vector((r.gauss(0, .20), r.gauss(0, .20), .06+(.10 if k else 0)))).normalized(); P.append(P[-1]+d*L_/n)
        R_ = [r0*(1-.45*i/n) for i in range(n+1)]; ps.append(tube([tuple(q) for q in P], R_, 'bark', 9 if k > 1 else 6, 1.0))
        if r0 > .05: sn.append(tube([tuple(q+Vector((0, 0, s_*.72))) for q, s_ in zip(P[1:], R_[1:])], [s_*.62 for s_ in R_[1:]], 'yuki', 6, 1.2))
        if k == 0:
            for q in (P[-1], P[-3]):
                for _ in range(3): a = r.uniform(0, 6.283); u = Vector((math.cos(a), math.sin(a), 0)); w = r.uniform(1.15, 1.6); t = Vector((r.gauss(0, .5), r.gauss(0, .5), .75)).normalized()*w; cs.append((tuple(q-t*.42+Vector((r.gauss(0, .2), r.gauss(0, .2), r.gauss(0, .1)))), u*w, t, r.randrange(4)))
            return
        for i in range(3 if k > 1 else 3): a = r.uniform(0, 6.283) if k < 2 else i*2.1+r.uniform(-.3, .3); e = .95 if k > 1 else .8; br(P[-1] if i else P[-2], (math.cos(a)*e, math.sin(a)*e, .62), L_*r.uniform(.62, .82), R_[-1]*.72, k-1)
    br((0, 0, -.1), (.25, -.1, 1), 1.9, .34, 3); part('Tsubaki', 'bark', ps, 'TsubakiB'); part('Tsubaki', 'yuki', sn, 'TsubakiY'); part('Tsubaki', 'tsubaki', [cards(cs, 'tsubaki', 2, 2)], 'TsubakiL'); print('椿', len(cs))
tsubaki(); put('Tsubaki', cx, cy+13, .08, 0, 0, 1.35); solid((cx, cy+13, 0, 0), (0, 0, 2), (1.1, 1.1, 4))
def hana(at, s_=1., a=0.):      # 落ちた椿の花。花ごと落ちる
    ps = []; r = random.Random(int(at[0]*99))
    for i in range(6): t = i*1.047+a; o = lathe(((.0, .012), (.012, .030), (.040, .048), (.052, .040), (.030, .01)), 6, 'hana', .3); o.location = (at[0]+.036*s_*math.cos(t), at[1]+.036*s_*math.sin(t), at[2]); o.rotation_euler = (.4*math.sin(t), -.4*math.cos(t), 0); o.scale = (s_,)*3; ps.append(o)
    return ps
if need('hana'): save('hana', np.zeros((S, S, 3), np.float32)+A5(52, 40, 176)*(1+.12*nz5(40)+.05*nz5(4)), .8, 2)
ps, ys = [], []; r_ = random.Random(3)
for _ in range(46): a = r_.uniform(0, 6.283); d = r_.uniform(.7, 4.4); p = (d*math.cos(a), d*math.sin(a)*.85, yk(cx+d*math.cos(a), cy+13+d*math.sin(a)*.85)+.01); s_ = r_.uniform(1.0, 1.5); ps += hana(p, s_, a); ys.append(lathe(((p[2]+.02*s_, .010*s_), (p[2]+.062*s_, .014*s_), (p[2]+.064*s_, .002)), 6, 'kin', .3, p[:2]))
bpy.context.view_layer.update(); part('Hana', 'hana', ps, 'HanaH'); part('Hana', 'kin', ys, 'HanaK'); put('Hana', cx, cy+13, 0)
g = GG(); g['stone'] += [lathe(((0, .30), (.10, .32), (.18, .24), (.26, .13), (.66, .12), (.74, .24), (.84, .30), (.86, .30)), 6, 'stone', .8, sm=False)]+[bx((p*.17, r*.17, 1.02), (.07, .07, .34), 'stone') for p in (-1, 1) for r in (-1, 1)]+[lathe(((1.18, .46), (1.24, .46), (1.42, .14), (1.52, .12), (1.62, .01)), 6, 'stone', .8, sm=False)]; g['glow'] = [bx((0, 0, 1.02), (.26, .26, .26), 'glow')]; g['yuki'] = [lathe(((1.25, .49), (1.33, .47), (1.52, .20), (1.66, .10), (1.70, .01)), 14, 'yuki', 1.2)]; bl('Toro5', g)
for x, y in ((-12.5, -9), (12.5, 8), (-11, 13)): put('Toro5', cx+x, cy+y, .02, 20); solid((cx+x, cy+y, 0, 0), (0, 0, .8), (.7, .7, 1.7)); LIGHT.append((cx+x, cy+y, 1.4, 12, 1.0))
put('Zabuton', cx-3.6, cy-D/2-1.2, .56, 10, 0, 1.1); [put('Yunomi', cx-3.6+x, cy-D/2-1.2+y, .57, 0, 0, 1.25) for x, y in ((.75, -.10), (.98, .14))]; put('Sham', cx-4.5, cy-D/2-1.2, .56, 30)
LIGHT += [(cx+q*17, cy+y, 3.4, 26, 1.1, 2) for q in (-1, 1) for y in (-12, 0, 12)]+[(cx+x, cy+q*17, 3.4, 26, 1.1, 2) for q in (-1, 1) for x in (-10, 6)]+[(cx, cy, 13, 60, .9, 1)]
PT.update(gardIn=(cx, cy-D/2-1.6), gard=(cx, cy), tree=(cx, cy+10.2), tea=(cx-3.0, cy-D/2-1.3))
VIEWS = dict(a=((0, -201, 2.3), (0, -170, 3.4), 20, (.6, -196.5, 0)), street=((1.6, -172, 1.7), (-1.0, -145, 3.2), 20, (-.2, -165, 0)), ochi=((-3.4, -166.5, 1.4), (0, -157, .7), 24, (0, 0, -300)), front=((-5, -170, 2.2), (7.6, -160, 3.6), 18, (4.2, -163, 0)), ageya=((1, -147, 2.4), (0, -128, 5.0), 18, (1.4, -136, 0)), gate=((0, -186, 2), (0, -204, 4), 20, (0, 0, -300)),
             hall=((0, -87.6, 2.2), (0, -60, 3.4), 18, (1, -82, 0)), hall2=((5.4, -58, 2.0), (-10, -66, 2.2), 20, (-5.6, -62.4, 0)), hallback=((0, -50, 2.4), (0, -80, 3.4), 18, (0, 0, -300)), room=((1.6, -17.9, 1.75), (-.8, -12, .9), 20, (-3.1, -15.8, 0)), room2=((-3.4, -16.6, 1.6), (2.4, -10, 1.1), 18, (0, 0, -300)), mir=((0, 15.0, 1.9), (0, 40, 1.8), 20, (.4, 18.6, 0)), mir2=((-.6, 24.6, 1.6), (3.6, 29.6, 1.0), 22, (0, 0, -300)), oka=((.8, 34.6, 1.6), (0, 41, 1.4), 22, (-1.2, 38, 0)),
             gard=((-6, 81.6, 2.7), (2, 108, 2.6), 18, (-3.2, 86.4, .02)), gard2=((12, 112, 2.2), (-6, 92, 3.0), 18, (6, 106, 0)), tree=((4, 109, 1.7), (0, 117, 2.6), 22, (2.4, 113.6, 0)))
