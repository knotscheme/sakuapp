"""試し斬りの藁人形（art/rbx/dummy.glb と rbx/src/shared/Dummy.luau）。袈裟に割ってあり、奥義の締めで上がずれ落ちる。
原点は足元の地面、正面は手前（-y）。--look で絵にして確かめる。"""
import sys, os
LOOK = '--look' in sys.argv; sys.argv = [a for a in sys.argv if a != '--look']
from rbx_arena import *
import bmesh
random.seed(77); rng = np.random.default_rng(77); base = set(K); g = {k: [] for k in ('straw', 'thatch', 'bark', 'iron', 'stone')}
N = 26; TW = np.arange(N)*2*math.pi/N
def bundle(prof, ax=0, c=(0, 0, 0), seed=0, strands=300):      # 藁束。prof: (軸の位置, 横の半径, 奥の半径)。束の筋を、半径の凹凸で出す
    r = np.random.default_rng(seed); rib = r.normal(0, .028, N); out = []
    for t, a, b in prof:
        q = 1+rib+r.normal(0, .012, N); ps = [(a*k*math.cos(w), b*k*math.sin(w)) for k, w in zip(q, TW)]
        out.append([(c[0]+t, c[1]+v, c[2]+u) if ax == 0 else (c[0]+u, c[1]+v, c[2]+t) for u, v in ps])
    o = sweep('b', out, M('thatch')); uvs(o, (lambda u, v, c_, n: (c_.x*.9, math.atan2(c_.y-c[1], c_.z-c[2])*.16)) if ax == 0 else (lambda u, v, c_, n: (math.atan2(c_.y-c[1], c_.x-c[0])*.16, c_.z*.9)))
    T = [p[0] for p in prof]; V, F, cid = [], [], []; lo, hi = T[0], T[-1]      # 表面を覆う、一本ずつの藁しべ
    for i in range(strands):
        l = r.uniform(.16, .34); t0 = r.uniform(lo-.02, hi-.05); t1 = min(hi+.02, t0+l); w0 = r.uniform(0, 6.283); dw = r.normal(0, .10); th = r.uniform(.0035, .0062); lift = r.uniform(.000, .006); fly = r.random() < .10
        for k in range(5):
            f = k/4; t = t0+(t1-t0)*f; w = w0+dw*f; A_, B_ = np.interp(t, T, [p[1] for p in prof]), np.interp(t, T, [p[2] for p in prof]); q = lift+(.022*f*f if fly else 0); h = th*(1 if k < 4 else .4); nx, ny = math.cos(w), math.sin(w)
            for e, d in ((-1, -.3), (0, 1.), (1, -.3)): u, v = (A_+q+d*h)*nx-e*h*ny, (B_+q+d*h)*ny+e*h*nx; V.append((c[0]+t, c[1]+v, c[2]+u) if ax == 0 else (c[0]+u, c[1]+v, c[2]+t))
            if k: b_ = len(V)-6; F += [(b_, b_+1, b_+4, b_+3), (b_+1, b_+2, b_+5, b_+4)]; cid += [i, i]
    m_ = mesh('st', V, F, mat=M('straw')); lay = m_.data.uv_layers.new(); off = r.uniform(0, 1, (strands, 2))
    for f, i in zip(m_.data.polygons, cid):
        for li in f.loop_indices: q = m_.data.vertices[m_.data.loops[li].vertex_index].co; lay.data[li].uv = (off[i][0]+(q.x+q.y)*.12, off[i][1]+q.z*.12+q.x*.05)
    bm = bmesh.new(); bm.from_mesh(m_.data); bm.to_mesh(m_.data); bm.free(); return o, m_
def tie(z, a, b, ax=1, c=(0, 0, 0), n=3, th=.0105):      # 縄を n 巻き。撚りが見えるよう、二本を絡める
    out = []
    for k in range(n):
        for s in (0, math.pi):
            m = 40; rg = []
            for i in range(m):
                w = i/(m-1)*2*math.pi; tw = w*11+s; R = 1+.0; p = np.array((a*R*math.cos(w), b*R*math.sin(w), 0.)); nr = np.array((math.cos(w), math.sin(w), 0.)); up_ = np.array((0, 0, 1.)); q = p+nr*(.004+th*.55*math.cos(tw))+up_*((k-(n-1)/2)*th*2.1+th*.55*math.sin(tw)+.004*math.sin(w*2+k)); ring_ = [q+(nr*math.cos(e)+up_*math.sin(e))*th*.62 for e in np.arange(5)*2*math.pi/5]
                rg.append([(c[0]+x, c[1]+y, c[2]+z+h) if ax == 1 else (c[0]+z+h, c[1]+y, c[2]+x) for x, y, h in ring_])
            o = sweep('t', rg, M('bark'), cap=False); cube(o, .25); out.append(o)
    return out
def tuft(p, d, n, L, sp, th=.0035, seed=1):      # ほつれた藁しべ
    r = np.random.default_rng(seed); d = np.array(d, float); out = []; V, F = [], []
    for i in range(n):
        e = d+r.normal(0, sp, 3); e /= np.linalg.norm(e); o = np.array(p[0])+np.array(p[1])*r.uniform(-1, 1, 3); l = L*r.uniform(.6, 1.15); s = np.cross(e, (.3, .8, .5)); s /= np.linalg.norm(s); u = np.cross(e, s); b = len(V); g_ = np.array((0, 0, -.18*l)); mid = o+e*l*.55+g_*.3; tip = o+e*l+g_
        for q, k in ((o, 1), (mid, .85)): V += [tuple(q+(s*math.cos(w)+u*math.sin(w))*th*k) for w in (0, 2.09, 4.19)]
        V.append(tuple(tip)); F += [(b+j, b+(j+1) % 3, b+3+(j+1) % 3, b+3+j) for j in range(3)]+[(b+3+j, b+3+(j+1) % 3, b+6) for j in range(3)]
    o = mesh('tf', V, F, mat=M('straw')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x*1.7+c.y, c.z*1.3)); return o
# 胴・頭・腕
body = [(.66, .235, .185), (.70, .222, .178), (.80, .190, .158), (.90, .172, .146), (.95, .160, .138), (1.00, .176, .150), (1.12, .208, .168), (1.26, .226, .176), (1.38, .218, .168), (1.45, .176, .146), (1.50, .112, .104), (1.535, .082, .080)]
head = [(1.53, .082, .080), (1.565, .112, .108), (1.62, .140, .134), (1.70, .146, .140), (1.78, .128, .124), (1.84, .088, .086), (1.875, .050, .050), (1.90, .056, .054), (1.95, .074, .070)]
for a_, b_ in (bundle(body, 1, seed=3, strands=620), bundle(head, 1, seed=5, strands=260), bundle([(-.70, .070, .066), (-.62, .056, .054), (-.57, .046, .045), (-.52, .058, .056), (-.34, .070, .066), (0, .080, .076), (.34, .070, .066), (.52, .058, .056), (.57, .046, .045), (.62, .056, .054), (.70, .070, .066)], 0, (0, -.01, 1.335), 7, 260)): g['thatch'].append(a_); g['straw'].append(b_)
g['straw'] += [tuft(((0, 0, .69), (.17, .13, .03)), (0, 0, -1), 230, .23, .30, seed=1), tuft(((0, 0, 1.93), (.05, .05, .02)), (0, 0, 1), 90, .15, .34, seed=2), tuft(((.69, -.01, 1.335), (.01, .05, .05)), (1, 0, 0), 80, .13, .28, seed=3), tuft(((-.69, -.01, 1.335), (.01, .05, .05)), (-1, 0, 0), 80, .13, .28, seed=4), tuft(((0, -.13, 1.1), (.15, .05, .33)), (0, -.75, -.7), 60, .10, .55, seed=6), tuft(((0, .13, 1.1), (.15, .05, .33)), (0, .75, -.7), 60, .10, .55, seed=8)]
g['bark'] += tie(.95, .164, .142, n=4)+tie(1.525, .086, .084, n=3)+tie(1.875, .054, .053, n=2)+tie(.57, .048, .047, 0, (0, -.01, 1.335), 2)+tie(-.57, .048, .047, 0, (0, -.01, 1.335), 2)
# 胸の前で交わる襷の縄
for s in (-1, 1):
    pts = [np.array((s*(.215-.40*u), -.176-.020*math.sin(u*math.pi)+.03*abs(2*u-1)**3, 1.40-.40*u)) for u in np.linspace(0, 1, 26)]
    for f in (0, math.pi): o = sweep('x', [[tuple(p+np.array((math.cos(e)*.0066+.006*math.cos(i*1.35+f), math.sin(e)*.0066, .006*math.sin(i*1.35+f)))) for e in np.arange(5)*2*math.pi/5] for i, p in enumerate(pts)], M('bark')); cube(o, .25); g['bark'].append(o)
# 胸に打たれた五寸釘
o = sweep('n', [[(.052+r*math.cos(w), y, 1.262+(-.186-y)*-.18+r*math.sin(w)) for w in np.arange(8)*math.pi/4] for y, r in ((-.12, .0045), (-.235, .0055), (-.236, .013), (-.243, .013), (-.244, .002))], M('iron')); cube(o, .3); g['iron'].append(o)
# 杭と、根元の石
o = sweep('p', [ring(.012*math.sin(z*3), .008*math.cos(z*4), z, .046-.004*z, 10) for z in np.linspace(-.05, 1.5, 9)], M('bark')); uvs(o, lambda u, v, c, n: (math.atan2(c.y, c.x)*.3, c.z)); g['bark'].append(o)
for i in range(8): a = i*.785+random.uniform(-.2, .2); r = random.uniform(.11, .20); s = random.uniform(.09, .15); g['stone'].append(box((r*math.cos(a), r*math.sin(a), s*.28), (s*1.25, s, s*.85), 'stone', s*.28, (random.uniform(-.3, .3), random.uniform(-.3, .3), a), .6))
CO, NO = Vector((0, 0, 1.16)), Vector((-math.sin(math.radians(40)), 0, math.cos(math.radians(40))))
for m, ps in g.items():
    o = join(ps, f'Dum{m.capitalize()}__{m}')
    if m in ('stone',): K[f'Dum{m.capitalize()}B'] = o; o.name = o.data.name = f'Dum{m.capitalize()}B__{m}'; continue
    for side, inner, outer in (('T', True, False), ('B', False, True)):
        d = o.data.copy(); bm = bmesh.new(); bm.from_mesh(d); r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=CO, plane_no=NO, clear_inner=inner, clear_outer=outer); ed = [e for e in r['geom_cut'] if isinstance(e, bmesh.types.BMEdge) and e.is_valid]
        if ed and m != 'straw': bmesh.ops.holes_fill(bm, edges=ed, sides=0)
        uv = bm.loops.layers.uv.active
        for f in bm.faces:
            if abs(f.normal.dot(NO)) > .999 and max(abs((v.co-CO).dot(NO)) for v in f.verts) < 1e-4 and m != 'straw':
                for l in f.loops: l[uv].uv = (l.vert.co.x*2.2, l.vert.co.y*2.2)
                f.smooth = False
        if not len(bm.faces): bm.free(); continue
        bm.to_mesh(d); bm.free(); n = f'Dum{m.capitalize()}{side}'; q = bpy.data.objects.new(f'{n}__{m}', d); bpy.context.scene.collection.objects.link(q); K[n] = q
    bpy.data.objects.remove(o)
new = [K[k] for k in K if k not in base]; print([(o.name, tris([o])) for o in new]); assert max(tris([o]) for o in new) < 19900
bpy.ops.object.select_all(action='DESELECT'); [(o.select_set(True), setattr(o.data, 'name', o.name)) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/dummy.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BH = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}
open(f'{ROOT}/rbx/src/shared/Dummy.luau', 'w').write('-- tools/rbx_dummy.py が作る。試し斬りの藁人形。名の終わりが T の物は、袈裟に割れて落ちる上半分\nreturn { mesh = {\n'+''.join(f'{n.split("__")[0]} = {{ "{n.split("__")[1]}", '+', '.join(f'{v:.4f}' for v in (*c, *s))+' },\n' for n, (c, s) in BH.items())+'} }\n')
if LOOK:
    for k, o in K.items():
        if k in base and k != 'Ground': o.location = (0, 0, -100)
    if os.environ.get('CUT'):
        for k, o in K.items():
            if k.startswith('Dum') and k.endswith('T'): o.location = (-.20, -.02, -.17)
    light('AREA', (-3, -4, 4), (0, 0, 1), 300, (1, .86, .7), 1.5); light('AREA', (4, 3, 4), (0, 0, 1), 500, (.7, .88, 1), 3)
    render(f'{os.environ["WORK"]}/h/dummy{os.environ.get("CUT", "")}.jpg', (1.2, -3.6, 1.5), (0, 0, 1.0), 42, (640, 720), 24, (.05, .06, .06))
