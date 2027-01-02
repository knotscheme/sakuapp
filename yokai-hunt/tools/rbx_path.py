"""一章の道（参道→形代の空き地→迷い竹→薪割り場→広場の入口）の部品 art/rbx/path.glb と、置き場所 rbx/src/shared/Path.luau。
広場（rbx_arena.py）の部品と質感をそのまま使う。--look で絵にして確かめる（VIEW=a,b,c）。"""
import sys, os
LOOK = '--look' in sys.argv; sys.argv = [a for a in sys.argv if a != '--look']
from rbx_arena import *
random.seed(21); base = set(K); FORK = (0, -104, 9.); YARD = (0, -62, 13.); WIND = (12, -40, 8.5); HUT = (-34, -62); FRONT = (-23.5, -62, 5.); GLADE = (0, -128, 9.)
CLEAR = [GLADE, FORK, YARD, WIND, FRONT]; ends = [(round(15*math.cos(math.radians(a)), 2), round(-104+15*math.sin(math.radians(a)), 2)) for a in (142, 90, 38)]
CORR = [(0, -162, 0, -128, 2.6), (0, -128, 0, -104, 2.4), *[(0, -104, x, y, 1.8) for x, y in ends], (0, -81, 0, -62, 2.4), (0, -62, 12, -40, 2.2), (12, -40, 0, -33, 2.2), (0, -33, 0, -15, 2.4),
        (0, -62, -23.5, -62, 1.9), (-23.5, -62, -33, -62, .95), (-34, HUT[1]-1.35, -34, HUT[1]+1.35, 3.55)]      # 家の戸口と中
def sd(x, y):
    d = min(math.hypot(x-a, y-b)-r for a, b, r in CLEAR)
    for a, b, c, e, h in CORR: t = max(0, min(1, ((x-a)*(c-a)+(y-b)*(e-b))/((c-a)**2+(e-b)**2))); d = min(d, math.hypot(x-a-t*(c-a), y-b-t*(e-b))-h)
    return d
# 地面：真ん中は平らで、両側だけ土手になる。奥行き50mごとに同じ形がつながる
GX, GY = 48, 40; f = lambda x, y: .012*math.sin(x*1.7)*math.sin(y*2*math.pi/50*9)+(.75+.4*math.sin(y*2*math.pi/50*2+x*.4)+.25*math.sin(y*2*math.pi/50*5-x*.7))*max(0, min(1, (abs(x)-14)/10)); v = [((i/GX-.5)*64, (j/GY-.5)*50) for j in range(GY+1) for i in range(GX+1)]
o = mesh('g', [(x, y, f(x, y)) for x, y in v], [(j*(GX+1)+i, j*(GX+1)+i+1, (j+1)*(GX+1)+i+1, (j+1)*(GX+1)+i) for j in range(GY) for i in range(GX)], mat=M('ground')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/2.7778, c.y/2.7778)); K['PathG'] = join([o], 'PathG__ground')
GW = 64; bk = lambda x, y: (.35+.4*math.sin(y*.25+x*.4)**2+.35*math.sin(x*.31+1)**2)*max(0, min(1, (min(sd(x, y), math.hypot(max(0, abs(x+34)-5.4), max(0, abs(y+62)-6.4)))-2.2)/8))
def wide(x, y):
    e = max(0, min(1, (min(y+96, -46-y))/5)); return .012*math.sin(x*1.7)*math.sin(y*2*math.pi/50*9)+e*bk(x, y)+(1-e)*(f(x, y)-.012*math.sin(x*1.7)*math.sin(y*2*math.pi/50*9) if abs(x) < 32 else 1.)
v = [(-58+i/GW*90, -96+j/GY*50) for j in range(GY+1) for i in range(GW+1)]; o = mesh('g', [(x, y+71, wide(x, y)) for x, y in v], [(j*(GW+1)+i, j*(GW+1)+i+1, (j+1)*(GW+1)+i+1, (j+1)*(GW+1)+i) for j in range(GY) for i in range(GW)], mat=M('ground')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/2.7778, c.y/2.7778)); K['PathW'] = join([o], 'PathW__ground')
def lathe(prof, n, m, sx=1., sy=1., sc=1.): o = sweep('l', [[(a*sx, b*sy, z) for a, b, _ in ring(0, 0, 0, r, n)] for z, r in prof], M(m)); cube(o, sc); return o
# 地蔵：欠けた石の肩、赤い前掛け
bd = [box((0, 0, .10), (.52, .46, .22), 'stone', .03, sc=.8), lathe(((.20, .20), (.30, .215), (.55, .20), (.78, .165), (.86, .10), (.89, .07)), 18, 'stone', 1, .82, .8)]
hd = lathe(((.86, .05), (.89, .10), (.95, .135), (1.03, .148), (1.11, .135), (1.17, .09), (1.195, .02)), 18, 'stone', .95, 1, .8); hd.rotation_euler = (.10, 0, .06); bd += [hd, box((0, -.155, .62), (.13, .09, .10), 'stone', .03, sc=.8)]; K['Jizo'] = join(bd, 'Jizo__stone')
nk = lambda z: float(np.interp(z, (.50, .55, .78, .86), (.203, .20, .165, .10))); bb = mesh('b', [((nk(z)+.014+.02*r*r)*math.sin(t), -(nk(z)*.82+.012+.03*r*r+.006*math.sin(t*7)*r)*math.cos(t), z) for r, z, t in ((r, .835-.29*r*(1-.30*abs(t)), t) for r in np.linspace(0, 1, 6) for t in np.linspace(-1.35, 1.35, 13))], [(j*13+i, j*13+i+1, (j+1)*13+i+1, (j+1)*13+i) for j in range(5) for i in range(12)]+[(j*13+i, (j+1)*13+i, (j+1)*13+i+1, j*13+i+1) for j in range(5) for i in range(12)], mat=M('torii')); bb.data.uv_layers.new(); cube(bb, .9); K['JizoB'] = join([bb], 'JizoBib__torii')
# 石灯籠
K['Toro'] = join([lathe(((0, .30), (.12, .30), (.16, .20), (.22, .13), (.95, .11), (1.02, .16), (1.10, .27), (1.17, .27)), 6, 'stone'), *[box((.17*math.cos(a), .17*math.sin(a), 1.33), (.07, .07, .34), 'stone', .01, (0, 0, a)) for a in np.arange(6)*math.pi/3], lathe(((1.49, .24), (1.52, .42), (1.60, .30), (1.74, .10), (1.80, .06), (1.88, .09), (1.95, .02)), 6, 'stone')], 'Toro__stone')
# 薪の山：割っていない丸太を積む
rows = [(-.62+.31*i, .16, 0) for i in range(5)]+[(-.465+.31*i, .43, 0) for i in range(4)]+[(-.31+.31*i, .70, 0) for i in range(3)]; bk_, tp_ = [], []
for x, z, _ in rows:
    r = random.uniform(.135, .16); y0 = random.uniform(-.06, .06); wv = [random.gauss(0, .05) for _ in range(12)]; rs = [[(a+x, y+y0, b+z) for a, b, _ in ring(0, 0, 0, r, 12, wv)] for y in (-.75, 0, .75)]; o = sweep('p', rs, M('bark'), cap=False); uvs(o, lambda u, v, c, n: (u*1.5, c.y*.8)); bk_.append(o)
    for e, y in ((0, -.75), (2, .75)): q = rs[e]; t = mesh('t', [(x, y+y0, z)]+q, [((0, i+1, (i+1) % 12+1) if e == 2 else (0, (i+1) % 12+1, i+1)) for i in range(12)], mat=M('rings')); t.data.uv_layers.new(); uvs(t, lambda u, v, c, n: ((c.x-x)/.36+.5, (c.z-z)/.36+.5)); tp_.append(t)
K['Logs'] = join(bk_, 'Logs__bark'); K['LogsT'] = join(tp_, 'LogsTop__rings')
# 斧：切り株に刃を立てた形（原点は切り株の上）
h = sweep('h', [ring(.0, .0, 0, .001, 8)]+[[(a*.7+.02*math.sin(z*5), b-.02, z) for a, b, _ in ring(0, 0, 0, .021+.005*(z > .66), 8)] for z in np.linspace(0, .72, 9)], M('plank')); uvs(h, lambda u, v, c, n: (u*.2, c.z)); h.rotation_euler = (math.radians(-52), 0, 0); h.location = (0, 0, .12); K['Axe'] = join([h], 'Axe__plank')
b_ = [(-.018, -.05, .20), (.018, -.05, .20), (.018, .06, .16), (-.018, .06, .16), (-.003, -.075, -.03), (.003, -.075, -.03), (.003, .055, -.04), (-.003, .055, -.04)]; hh = mesh('b', b_, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], mat=M('stone'), smooth=False); hh.data.uv_layers.new(); cube(hh, .6); K['AxeH'] = join([hh], 'AxeHead__stone')
# 印の竹：太い竹を目の前に一本。印（なた目）は別の部品で、高さを変えられる
o = sweep('s', [q for z in np.linspace(0, 6.4, 17) for q in ([ring(0, 0, z, .155, 14), ring(0, 0, z+.03, .170, 14), ring(0, 0, z+.07, .155, 14)])], M('bamboo')); uvs(o, lambda u, v, c, n: (u*.6, c.z*.45)); K['Pole'] = join([o], 'Pole__bamboo')
nt = []
for i in range(3): z = .20*(i-1); a = [((.163)*math.sin(t), -.163*math.cos(t)-.006*math.cos(t*1.3), z+t*.10+s*.052*(1-abs(t)/.95)) for s in (-1, 1) for t in np.linspace(-.95, .95, 9)]; q = mesh('n', a, [(j, j+1, j+10, j+9) for j in range(8)], mat=M('rings')); q.data.uv_layers.new(); uvs(q, lambda u, v, c, n: (.5+c.x*.8, .5+c.z*.8)); nt.append(q)
K['Notch'] = join(nt, 'Notch__rings')
new = [K[k] for k in K if k not in base]; print([(o.name, len(o.data.polygons)) for o in new]); bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/path.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BP = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}

L2 = []; put = lambda n, x, y, z=0., yaw=0., tilt=0., s=1.: L2.append((n, round(x, 2), round(y, 2), round(z, 2), round(yaw % 360, 1), round(tilt, 1), round(s, 2)))
put('PathW', 0, -71, -.015)
for y in (-121, -171): put('PathG', 0, y, -.015)
put('Torii', 0, -151, 0, 0, .8, 1.15); put('Torii', .1, -139.5, 0, 2, -2.2, .95)
for i, y in enumerate((-157, -148, -143, -135)):
    for q in (-1, 1): (i, q) != (2, 1) and put('Toro', q*2.45, y, -.03, random.uniform(0, 60), random.gauss(0, 3), .92)
for x, y, w in ((2.2, -137.2, -70), (-7.2, -110.2, 40), (-6.6, -111.1, 36), (-7.9, -109.2, 48), (5.0, -34.6, 150)): put('Jizo', x, y, -.02, w, random.gauss(0, 2), random.uniform(.85, 1.05))
y = -161.
while y < -137:
    x = -1.0
    while x < .9:
        i = random.randrange(3); w = (.62, .85, .74)[i]
        if random.random() > .06: put(f'Slab{i}', x+w/2, y+random.uniform(-.06, .06), -.03+random.uniform(-.03, .02), random.gauss(0, 5), random.gauss(0, 1.8))
        x += w+.05
    y += .79
for x, y, w in ((-9.6, -66, 12), (-10.2, -61, -8), (10.1, -57, 70), (8.2, -53.2, 40), (9.8, -67.5, -20), (3.2, -51.6, 85), (-26.2, -66.0, 10), (-20.2, -65.4, -30)): put('Logs', x, y, 0, w, 0, random.uniform(1., 1.2))
AX = [(-5.4, -55.2, 25), (5.9, -60.6, -40), (-3.4, -69.6, 100)]
for x, y, w in AX: put('StumpC', x, y, 0, w); put('Axe', x, y, .62, w+random.uniform(-20, 20))
for x, y in ((17.0, -36.0), (6.5, -44.0), (15.2, -46.0), (-20.5, -58.4), (6.6, -69.4), (-7.6, -58.6), (1.8, -53.8), (-6.1, -121.6), (5.8, -133.2)): put(random.choice(('StumpA', 'StumpB')), x, y, 0, random.uniform(0, 360), random.gauss(0, 3), random.uniform(.9, 1.2))
for x, y in ((-14.6, -59.6), (-14.6, -64.4), (7.4, -53.4), (2.2, -35.6)): put('Toro', x, y, -.03, random.uniform(0, 60), random.gauss(0, 4), .85)
for i in range(13): x = -13.6-i*.98; [put(f'Slab{random.randrange(3)}', x+random.uniform(-.1, .1), -62+q*.42, -.03, random.gauss(0, 8), random.gauss(0, 2)) for q in (-1, 1) if random.random() > .12]
marks = []
for x, y in ends:      # 分かれ道の口。道の右わきに印の竹が立つ
    d = math.hypot(x, y+104); ux, uy = x/d, (y+104)/d; px, py = ux*8.7+uy*1.72, -104+uy*8.7-ux*1.72; w = math.degrees(math.atan2(-px, py+104)); marks.append((round(px, 2), round(py, 2), round(w, 1))); put('Pole', px, py, -.1, w)
    for j in range(6):      # 口から奥へ、欠けた石畳
        for s_ in (-.42, .42): i = random.randrange(3); random.random() > .15 and put(f'Slab{i}', ux*(7.6+j*.95)+uy*s_*1.05+random.uniform(-.08, .08), -104+uy*(7.6+j*.95)-ux*s_*1.05, -.03, math.degrees(math.atan2(uy, ux))+90+random.gauss(0, 7), random.gauss(0, 2))
    put('Toro', ux*9.1-uy*1.75, -104+uy*9.1+ux*1.75, -.03, random.uniform(0, 60), random.gauss(0, 4), .8)
pts = []; n_ = 0; hut = lambda x, y, m: abs(x+34) < 4.0+m and abs(y+62) < 5.0+m
while len(pts) < 760 and n_ < 90000:
    n_ += 1; x, y = (random.uniform(-26, 26), random.uniform(-171, -31)) if random.random() < .72 else (random.uniform(-50, -13), random.uniform(-82, -42)); d = sd(x, y)
    if hut(x, y, 1.6): continue
    if hut(x, y, 7) and d > 1.5: d = 1.2
    if d < .45 or d > 7.5 or random.random() > (1-d/9) or any((x-p)**2+(y-q)**2 < (.62 if d < 1.7 else 1.0 if d < 3 else 2.1) for p, q in pts) or any(math.hypot(x-a, y-b) < .5 for a, b, _ in marks): continue
    pts.append((x, y)); put(f'Bamboo{random.randrange(3)}', x, y, -.05, random.uniform(0, 360), random.gauss(0, 2.8), random.uniform(.8, 1.2))
k = 0
while k < 34:
    x, y = random.uniform(-26, 18), random.uniform(-165, -35); d = sd(x, y)
    if -.35 < d < .8 and not hut(x, y, 1.5) and x > -29: k += 1; put(random.choice(('RockA', 'RockB', 'RockB')), x, y, .02, random.uniform(0, 360), random.gauss(0, 8), random.uniform(.5, 1.2))
q = lambda l: '{ '+', '.join('{ '+', '.join(map(str, r))+' }' for r in l)+' }'
open(f'{ROOT}/rbx/src/shared/Path.luau', 'w').write('-- tools/rbx_path.py が作る。部品, x, y(奥), z(高さ), 向き, 傾き, 大きさ（m・度）\nreturn { clear = %s,\ncorr = %s,\nforks = %s,\nmarks = %s,\nmesh = {\n' % (q(CLEAR), q(CORR), q(ends), q(marks))+''.join('%s = { %s },\n' % (o.name.split('__')[0], ', '.join([repr(o.name.split('__')[1]).replace(chr(39), chr(34))]+['%.4f' % q for q in (*BP[o.name][0], *BP[o.name][1])])) for o in new)+'}, list = {\n'+'\n'.join('{ "%s", %s },' % (l[0], ', '.join(map(str, l[1:]))) for l in L2)+'\n} }\n'); print('置いた数', len(L2), '竹', len(pts))
if LOOK:
    from mathutils import Matrix
    for o in list(K.values()): o.location = (0, 0, -100)
    pair = {'Torii': 'ToriiD', **{f'Bamboo{k}': f'Leaves{k}' for k in range(3)}, 'StumpA': 'StumpAT', 'StumpB': 'StumpBT', 'StumpC': 'StumpCT', 'Jizo': 'JizoB', 'Logs': 'LogsT', 'Axe': 'AxeH'}
    for i, (x, y, w) in enumerate(marks): L2.append(('Notch', x, y, (1.65, .62, 1.65)[i], w, 0, 1.))
    for n, x, y, z, yw, t, s in L2:
        for k in (n, pair.get(n)):
            if k: o = K[k].copy(); bpy.context.collection.objects.link(o); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(t), 4, 'X') @ Matrix.Scale(s, 4)
    v = os.environ.get('VIEW', 'a'); c, t, hero, mobs, lens = dict(a=((.9, -165.5, 2.5), (0, -148, 1.4), (0, -161), [], 26), b=((1.2, -108.5, 2.4), (.6, -97, 1.3), (-1.3, -105.5), [], 17), c=((2.5, -75.5, 3.), (-.5, -62, 1.), (0, -71), [('gaki', -2.2, -66, .3), ('gaki', 2.6, -65, -.3), ('karakasa', .4, -63, 0), ('kamaitachi', -4.4, -61, .4), ('katashiro', 5, -62, -.4)], 26),
        yard=((-1.5, -69.5, 2.6), (-10, -60, 1.4), (-3, -66), [], 22), hut=((-19, -64.5, 2.4), (-34, -61.5, 1.8), (-23, -62.6), [], 24), axe=((1.5, -65, 2.4), (6, -60, .8), (4, -62.5), [], 24), wind=((2.5, -56.5, 2.6), (12, -40, 1.), (5, -53), [], 22), name=((9.5, -45.5, 2.2), (12.3, -38.5, 1.), (11.6, -42.6), [], 24), last=((4.5, -38.5, 2.5), (0, -26, 1.6), (2.4, -36), [], 24))[v]
    if v in ('yard', 'hut'):
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{OUT}/house.glb'); piv = bpy.data.objects.new('piv', None); bpy.context.collection.objects.link(piv)
        for o in set(bpy.data.objects)-old-{piv}:
            if o.type != 'MESH': continue
            n = o.data.name.split('__')[1].split('.')[0]; f = f'{OUT}/{n}_color.jpg'; m = bpy.data.materials.new('h_'+n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .9
            if os.path.exists(f): t_ = m.node_tree.nodes.new('ShaderNodeTexImage'); t_.image = bpy.data.images.load(f); m.node_tree.links.new(t_.outputs[0], b.inputs['Base Color'])
            o.data.materials.clear(); o.data.materials.append(m); w = o.matrix_world.copy(); o.parent = piv; o.matrix_world = w
        piv.location, piv.rotation_euler = (-34, -62, 0), (0, 0, math.radians(90))
    with bpy.data.libraries.load(f'{os.environ["WORK"]}/hero.blend') as (a, b): b.objects = a.objects
    for o in b.objects:
        if o and o.type == 'MESH': bpy.context.collection.objects.link(o); o.location, o.rotation_euler = (*hero, 0), (0, 0, math.pi)
    for n, x, y, r in mobs:
        a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb')
        for o in set(bpy.data.objects)-a:
            if o.parent is None: o.location = (x, y, 0); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, r)
            if o.type == 'EMPTY' or o.name.startswith('Icosphere'): o.hide_render = True
    light('AREA', (c[0]-6, c[1]+8, 22), (t[0], t[1], 0), 7000, (.80, .92, .95), 14); light('AREA', (c[0]+2, c[1]-3, 7), (t[0], t[1], 1), 500, (.85, .93, 1), 5); sc = bpy.context.scene; sc.cycles.transparent_max_bounces = 24
    render(f'{os.environ["WORK"]}/path_{v}.jpg', c, t, lens, (900, 510), 8, (.20, .24, .24))
