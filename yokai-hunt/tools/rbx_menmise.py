"""お面屋の屋台に並べる物：art/rbx/menmise.glb（部品 MenMono 一つ）。骨組みと日除けは、玩具の屋台（OmochaPlank・OmochaShima）をそのまま使う。
色は、里の売り物の色の一枚（village の mono）のます。人の顔に見えないよう、獣と縁起物の面だけにする。python tools/rbx_menmise.py [--look 絵の名]"""
import bpy, math, os, sys, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); LOOK = sys.argv[sys.argv.index('--look')+1] if '--look' in sys.argv else None
src = open(f'{R}/tools/rbx_village.py').read(); WARE = eval(next(l for l in src.split('\n') if l.startswith('WARE = ')).split('#')[0].replace('WARE = ', '')); NAMES = list(WARE)
VV, FF, UV = [], [], []      # 点、面、面ごとの色のます
def add(V, F, c, out=None):
    """out: この向きを表にそろえる（薄い板の絵の具）"""
    n = len(VV); V = [tuple(map(float, v)) for v in V]
    if out is not None:
        G = []
        for f in F:
            p = [np.array(V[i]) for i in f]; q = np.cross(p[1]-p[0], p[-1]-p[0]); G.append(f if np.dot(q, out) >= 0 else f[::-1])
        F = G
    VV.extend(V); FF.extend([tuple(i+n for i in f) for f in F]); UV.extend([c]*len(F))
def lathe(p, pr, c, n=12, ax=(0, 0, 1), sx=1.):
    ax = np.array(ax, float); ax /= np.linalg.norm(ax); u = np.cross(ax, (0, 1, 0) if abs(ax[1]) < .9 else (1, 0, 0)); u /= np.linalg.norm(u); v = np.cross(ax, u); p = np.array(p, float)
    V = [p+ax*z+r*(u*math.cos(a)*sx+v*math.sin(a)) for z, r in pr for a in np.arange(n)*2*math.pi/n]; F = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(len(pr)-1) for i in range(n)]+[tuple(range(n))[::-1], tuple((len(pr)-1)*n+i for i in range(n))]; add(V, F, c)
def rod(a, b, r, c, n=6): a, b = np.array(a, float), np.array(b, float); lathe(a, [(0, r), (np.linalg.norm(b-a), r)], c, n, b-a)
def slab(c0, s, c):
    x, y, z = c0; a, b, d = np.array(s)/2; V = [(x+i*a, y+j*b, z+k*d) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]; add(V, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], c)
class Men:
    """面。u: 右、v: 上、手前（-y）へふくらむ。k: 大きさ。形は丸い殻に、こぶを足す"""
    def __init__(s, p, k=1., tilt=0., W=.105, H=.135, D=.06, low=1., bumps=(), roll=0.): s.p, s.k, s.t, s.W, s.H, s.D, s.low, s.b, s.r = np.array(p, float), k, tilt, W, H, D, low, bumps, roll
    def at(s, u, v, up=0.):
        x, y, z = u, -s.h(u, v)-up, v; a, b = math.cos(s.r), math.sin(s.r); x, z = x*a-z*b, x*b+z*a; c, q = math.cos(s.t), math.sin(s.t); return s.p+s.k*np.array((x, y*c+z*q, -y*q+z*c))
    def w(s, v): return s.W*(1-(1-s.low)*np.clip(-v/s.H, 0, 1)**1.5)
    def h(s, u, v): r = math.hypot(u/s.w(v), v/s.H); return s.D*max(0, 1-min(r, 1)**2.3)**.6+sum(d*math.exp(-((u-x)/a)**2-((v-y)/b)**2) for x, y, a, b, d in s.b)*(1 if r < .97 else 0)
    def shell(s, c, n=26, m=9):
        V = [s.at(0, 0)]; F = []
        for j in range(1, m+1):
            q = math.sin(j/m*math.pi/2)
            for i in range(n): a = i*2*math.pi/n; v = s.H*q*math.sin(a); V.append(s.at(q*math.cos(a)*s.w(v), v))
        back = len(V); V += [s.at(math.cos(a)*s.w(s.H*math.sin(a))*.96, s.H*.96*math.sin(a), -.014) for a in np.arange(n)*2*math.pi/n]
        F = [(0, 1+i, 1+(i+1) % n) for i in range(n)]+[(1+(j-1)*n+i, 1+j*n+i, 1+j*n+(i+1) % n, 1+(j-1)*n+(i+1) % n) for j in range(1, m) for i in range(n)]; add(V[:back], F, c, (0, -1, 0))
        e = back-n; add(V[e:], [(i, i+n, (i+1) % n+n, (i+1) % n) for i in range(n)], c)
    def blob(s, u, v, a, b, c, rot=0., n=14, up=.0022, two=True):      # 塗り（だ円）
        for q in ((1, -1) if two and abs(u) > 1e-6 else (1,)):
            P = lambda r, t: (lambda x, y: s.at(q*(u+x*math.cos(rot)-y*math.sin(rot)), v+x*math.sin(rot)+y*math.cos(rot), up))(a*r*math.cos(t), b*r*math.sin(t)); V = [P(0, 0)]+[P(r, i*2*math.pi/n) for r in (.55, 1) for i in range(n)]; add(V, [(0, 1+i, 1+(i+1) % n) for i in range(n)]+[(1+i, 1+n+i, 1+n+(i+1) % n, 1+(i+1) % n) for i in range(n)], c, (0, -1, 0))
    def line(s, pts, w, c, n=12, up=.0026, two=True):      # 筆の線。両はしは細く
        pts = np.array(pts, float); t = np.linspace(0, 1, len(pts)); T = np.linspace(0, 1, n+1); g = np.polyfit(t, pts, min(3, len(pts)-1)); C = np.array([np.polyval(g[:, i], T) for i in (0, 1)]).T; d = np.gradient(C, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]+1e-9; q = np.c_[-d[:, 1], d[:, 0]]*(w*np.sin(np.pi*(.08+.84*T))**.6)[:, None]
        for sg in ((1, -1) if two else (1,)): add([s.at(sg*x, y, up) for x, y in np.r_[C+q, C-q]], [(i, i+1, i+n+2, i+n+1) for i in range(n)], c, (0, -1, 0))
    def ear(s, u, v, w, h, c, ci, lean=.25, rnd=0.):      # 三角の耳（rnd: 先の丸み）
        for q in (1, -1):
            f = lambda x, y, up: s.at(0, 0)*0+s.p+s.k*(lambda X, Y, Z: np.array((X, Y*math.cos(s.t)+Z*math.sin(s.t), -Y*math.sin(s.t)+Z*math.cos(s.t))))(q*(u+x+lean*y), -up, v+y)
            n = 7; pr = [(w*(1-t)**(1-rnd*.6)*(1 if t < 1 else 0), h*t) for t in np.linspace(0, 1, n)]
            for col, m, b in ((c, 1, .0), (ci, .58, .007)):
                V = [f(e*x*m, y*m+(.10*h if m < 1 else 0), b+(.022*(1-y/h) if e == 0 else .004)) for x, y in pr for e in (-1, 0, 1)]; add(V, [(j*3+i, j*3+i+1, j*3+i+4, j*3+i+3) for j in range(n-1) for i in (0, 1)], col, (0, -1, 0))
                if m == 1: V = [f(e*x, y, -.012 if e == 0 else .004) for x, y in pr for e in (-1, 0, 1)]; add(V, [(j*3+i, j*3+i+1, j*3+i+4, j*3+i+3) for j in range(n-1) for i in (0, 1)], col, (0, 1, 0))
    def himo(s, c='beni'):
        for q in (1, -1): a = s.at(q*s.W*.98, .01, -.004); b = a+np.array((q*.012, 0, -.10))*s.k; rod(a, b, .0045*s.k, c, 5); lathe(b, [(-.022*s.k, .010*s.k), (0, .004*s.k)], c, 6)
def kitsune(p, k=1., t=0., base='shiro', ink='beni'):
    m = Men(p, k, t, .098, .135, .055, .42, ((0, -.045, .030, .050, .045),)); m.shell(base); m.ear(.055, .095, .034, .092, base, ink); m.blob(0, -.062, .015, .010, ink, up=.004); m.line([(.020, .012), (.042, .022), (.070, .046)], .0085, 'sumi'); m.line([(.016, .002), (.044, .010), (.078, .046)], .0035, ink, up=.003); m.line([(.0, -.088), (.022, -.092), (.040, -.074)], .0035, ink)
    for a in (.0, .018): m.line([(.050+a*.3, -.024-a), (.068, -.020-a), (.082, -.006-a)], .0032, ink)
    m.blob(.022, .066, .007, .013, ink, -.3); m.blob(0, .092, .0055, .017, 'kin'); m.himo()
def neko(p, k=1., t=0.):
    m = Men(p, k, t, .115, .108, .052, .92, ((.017, -.034, .022, .018, .012), (-.017, -.034, .022, .018, .012))); m.shell('shiro'); m.ear(.070, .066, .036, .062, 'shiro', 'beni', .15); m.blob(.052, .064, .036, .030, 'kaki', .5, up=.0014); m.blob(0, -.016, .009, .006, 'beni', up=.004); m.line([(.0, -.034), (.012, -.046), (.030, -.036)], .003, 'sumi'); m.line([(.026, .012), (.046, .026), (.068, .012)], .0052, 'sumi')
    for a in (0, .014): m.line([(.048, -.024-a), (.070, -.022-a*1.2), (.094, -.016-a*1.5)], .0018, 'sumi')
    m.himo()
def tanuki(p, k=1., t=0.):
    m = Men(p, k, t, .118, .112, .052, .85, ((0, -.036, .034, .028, .026),)); m.shell('kawa'); m.ear(.076, .070, .030, .044, 'miso', 'kome', .1, 1.); m.blob(.048, .012, .036, .027, 'miso', -.5); m.blob(.044, .016, .014, .015, 'shiro', up=.004); m.blob(.043, .015, .0075, .009, 'sumi', up=.0058); m.blob(0, -.048, .036, .026, 'kome', up=.002); m.blob(0, -.026, .014, .010, 'sumi', up=.005); m.line([(0, -.046), (.012, -.060), (.028, -.050)], .003, 'sumi', up=.0042); m.himo('ai')
def daruma(p, k=1., t=0.):
    m = Men(p, k, t, .112, .124, .062, 1.); m.shell('beni'); m.blob(0, .006, .078, .066, 'kome', up=.0016); m.blob(.034, .018, .021, .021, 'shiro', up=.0034); m.blob(.032, .017, .010, .011, 'sumi', up=.005); m.line([(.010, .046), (.040, .066), (.074, .044)], .010, 'sumi', up=.004); m.line([(.012, -.026), (.034, -.020), (.050, -.040)], .0065, 'sumi', up=.004); m.blob(0, -.010, .010, .008, 'kaki', up=.005); m.line([(-.016, -.043), (0, -.040), (.016, -.043)], .003, 'beni', up=.004, two=False)
    for a in (.058, .082): m.line([(a, -.070), (a*.84, -.088), (a*.42, -.096)], .004, 'kin')
    m.himo('kin')
def karasu(p, k=1., t=0.):
    m = Men(p, k, t, .096, .122, .052, .7, ((0, -.028, .024, .024, .030),)); m.shell('sumi'); m.blob(.040, .024, .021, .017, 'kin', .4); m.blob(.038, .024, .009, .012, 'sumi', up=.0045); m.line([(.016, .050), (.046, .060), (.076, .080)], .007, 'nasu', up=.004); m.himo('beni')
    a = m.at(0, -.030); lathe(a+np.array((0, .02, 0))*k, [(0, .034*k), (.03*k, .030*k), (.07*k, .020*k), (.105*k, .003*k)], 'kin', 10, (0, -1, -.35+t)); m.blob(0, .088, .010, .018, 'beni')
def fuda(p, k, ink, kind):      # 名無しの札（無地の布に、墨の印）
    x, y, z = p; W, H = .085*k, .20*k; f = lambda u, v, d=0.: (x+u, y-.010*math.sin(u*40+v*9+x*7)-d, z-v); g = [(u, v) for v in np.linspace(0, H, 8) for u in np.linspace(-W, W, 7)]; F = [(j*7+i, j*7+i+1, j*7+i+8, j*7+i+7) for j in range(7) for i in range(6)]
    add([f(*q) for q in g], F, 'kami', (0, -1, 0)); add([f(*q, -.004) for q in g], F, 'kome', (0, 1, 0)); rod((x-W*1.1, y, z), (x+W*1.1, y, z), .006, 'beni', 6)
    def ln(P, w, c=ink): P = np.array(P, float)*k; n = len(P); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; q = np.c_[-d[:, 1], d[:, 0]]*w*k; add([f(*a, .003) for a in np.r_[P+q, P-q]], [(i, i+1, i+n+1, i+n) for i in range(n-1)], c, (0, -1, 0))
    if kind == 0: ln([(.045*math.cos(a), .10+.045*math.sin(a)) for a in np.linspace(.3, 6.1, 22)], .007)      # 筆の丸
    if kind == 1: [ln([(u, .10+o+.014*math.sin(u*75)) for u in np.linspace(-.062, .062, 14)], .005) for o in (-.03, 0, .03)]      # 波
    if kind == 2: [ln([a, b], .0055) for q in (((-.05, .13), (.05, .13), (0, .045)), ((-.05, .075), (.05, .075), (0, .16))) for a, b in zip(q, q[1:]+q[:1])]      # 籠目
    if kind == 3: [ln([(.030*math.cos(a+b)*1.0, .10+.030*math.sin(a+b)) for b in np.linspace(0, .9, 6)], .009, 'beni' if a < 3 else ink) for a in (0, 1.257, 2.513, 3.77, 5.027)]
# ---- 奥の格子に、面を二段
for z in (1.60, 1.84, 2.10, 2.32): rod((-1.18, .43, z), (1.18, .43, z), .011, 'kago', 6)
for x in np.linspace(-1.14, 1.14, 9): rod((x, .445, 1.46), (x, .445, 2.36), .010, 'kago', 6)
Y = .405
for i, (f, k) in enumerate(((neko, .92), (kitsune, 1.), (daruma, .95), (karasu, .98), (tanuki, .94))): f((-.94+i*.47, Y, 1.99), k*1.22, -.08)
for i, (f, k) in enumerate(((tanuki, .84), (daruma, .84), (neko, .84), (kitsune, .88))): f((-.705+i*.47, Y, 1.62), k*1.25, -.04)
for x, f in ((-.10, karasu), (.20, neko), (.98, kitsune)): f((x, .165, 1.235), .98, -.04); rod((x, .175, 1.30), (x, .19, 1.42), .004, 'beni', 5)      # 棚の下にも
# ---- 台の上：左に「名無し用」の札、右に「およう用」の飾り
for i in range(4): fuda((-1.08+i*.205, -.02, 1.09), .92, ('sumi', 'ai', 'beni', 'sumi')[i], i)
for x in (-1.21, -.335): rod((x, -.01, .82), (x, -.01, 1.12), .010, 'urushi', 7); lathe((x, -.01, .822), [(0, .035), (.012, .032)], 'urushi', 10)
rod((-1.21, -.005, 1.105), (-.335, -.005, 1.105), .008, 'urushi', 7)
slab((.10, -.13, .834), (.50, .42, .018), 'urushi')      # 髪飾りの盆
for i, c in enumerate(('kin', 'miso', 'kin', 'urushi')): x = -.08+i*.12; rod((x, -.30, .851), (x, -.02, .858), .0055, c, 6); lathe((x, -.01, .846), [(0, .024), (.008, .027), (.016, .020)], c, 12)
def tsubaki(x, y, z, r):
    for i in range(5): a = i*1.257; lathe((x+r*.55*math.cos(a), y+r*.55*math.sin(a), z), [(0, r*.35), (r*.25, r*.56), (r*.5, r*.50), (r*.55, r*.2)], 'beni', 9)
    lathe((x, y, z+r*.2), [(0, r*.26), (r*.5, r*.24), (r*.55, r*.1)], 'kin', 8)
for x, y in ((-.02, -.14), (.22, -.13)): tsubaki(x, y, .848, .040)
rod((.60, .02, .82), (.60, .02, 1.02), .014, 'miso', 8); lathe((.60, .02, 1.00), [(0, .235), (.012, .238), (.03, .20), (.10, .085), (.155, .070), (.17, .02)], 'kago', 20); lathe((.60, .02, 1.055), [(0, .148), (.012, .130)], 'beni', 20)      # 市女笠
for x, y, k in ((.90, -.22, 1.25), (1.12, -.10, 1.)):      # 小さなだるま
    lathe((x, y, .825), [(0, .045*k), (.02*k, .066*k), (.06*k, .074*k), (.10*k, .064*k), (.135*k, .036*k), (.145*k, .008*k)], 'beni', 14); m = Men((x, y-.060*k, .825+.082*k), .34*k, -.25, .11, .085, .035); m.shell('kome', 14, 4); m.blob(.036, .015, .017, .017, 'sumi', n=8); m.line([(.008, .046), (.040, .058), (.076, .036)], .010, 'sumi', 6); m.line([(.010, -.026), (.034, -.030), (.050, -.050)], .008, 'sumi', 6)
# ---- 看板がわりの、大きな狐の面（左の柱の前）と、鈴の紐
kitsune((-1.25, -.60, 1.62), 1.75, 0.)
for i in range(3): z = 1.22-i*.10; lathe((-1.25, -.60, z), [(-.026, .010), (-.018, .024), (0, .029), (.018, .022), (.026, .008)], 'kin', 10)
rod((-1.25, -.60, 1.42), (-1.25, -.60, .99), .006, 'beni', 6); lathe((-1.25, -.60, .88), [(0, .020), (.09, .014), (.12, .010)], 'beni', 8)
me = bpy.data.meshes.new('MenMono__mono'); me.from_pydata(VV, [], FF); uv = me.uv_layers.new(); X = np.array(VV)
for f, c in zip(me.polygons, UV):
    i = NAMES.index(c); u0, v0 = (i % 4)/4+.03, 1-(i//4+1)/4+.03; f.use_smooth = True
    for li in f.loop_indices: q = X[me.loops[li].vertex_index]; uv.data[li].uv = (u0+.19*(.5+.5*math.sin(q[0]*4.5+q[1]*2.5)), v0+.19*(.5+.5*math.sin(q[2]*4.5+q[1]*2)))
me.set_sharp_from_angle(angle=math.radians(50)); bpy.ops.wm.read_factory_settings(use_empty=True) if 0 else None
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
o = bpy.data.objects.new('MenMono__mono', me); bpy.context.scene.collection.objects.link(o); o.select_set(True); bpy.context.view_layer.objects.active = o
lo, hi = X.min(0), X.max(0); c, s = (lo+hi)/2, hi-lo; print('三角形', sum(len(f)-2 for f in FF)); print('MenMono = { "mono", '+', '.join(f'{v:.4f}' for v in (*c, *s))+' },')
if not LOOK: bpy.ops.export_scene.gltf(filepath=f'{R}/art/rbx/menmise.glb', use_selection=True, export_image_format='NONE', export_animations=False); sys.exit()
# ---- 下見：今の屋台の骨組みに載せて見る
bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/village.glb')
def mat(n, img=None, col=(.2, .13, .08, 1)):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85; b.inputs['Base Color'].default_value = col
    if img is not None: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    return m
im = bpy.data.images.new('pal', 64, 64); px = np.ones((64, 64, 4), np.float32)
for i, c in enumerate(WARE.values()): v, u = divmod(i, 4); px[63-v*16-15:64-v*16, u*16:u*16+16, :3] = np.array(c[::-1])/255
im.pixels = px.ravel(); me.materials.append(mat('mono', im)); sh = bpy.data.images.new('sh', 64, 4); q = np.ones((4, 64, 4), np.float32); q[:, :, :3] = np.where((np.arange(64)//8 % 2 == 0)[None, :, None], np.array([148, 84, 52])/255, np.array([186, 172, 146])/255); sh.pixels = q.ravel()
for p in list(bpy.data.objects):
    n = p.name.split('__')[0]
    if p is o: continue
    if n not in ('OmochaPlank', 'OmochaShima'): bpy.data.objects.remove(p); continue
    p.data.materials.clear(); p.data.materials.append(mat(n, sh if n == 'OmochaShima' else None)); p.parent = None; p.location = (0, 0, 0) if 0 else p.location
sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .58, .66, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
from mathutils import Vector
for p, e in (((0, -1.6, 2.0), 45), ((-1.6, -2.6, 2.4), 70)): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'POINT')); l.data.energy = e; l.data.color = (1, .8, .6); l.data.shadow_soft_size = .3; l.location = p; sc.collection.objects.link(l)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1000, 700; cm = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cm); sc.camera = cm
for i, (a, b, f) in enumerate((((.7, -3.4, 1.6), (0, 0, 1.4), 32), ((-.35, -1.7, 1.62), (-.1, .4, 1.62), 22))): cm.location = a; cm.rotation_euler = (Vector(b)-Vector(a)).to_track_quat('-Z', 'Y').to_euler(); cm.data.lens = f; sc.render.filepath = f'{LOOK}{i}.png'; bpy.ops.render.render(write_still=True)
