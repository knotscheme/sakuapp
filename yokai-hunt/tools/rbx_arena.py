"""切り株の広場の部品（art/rbx/arena.glb）と、敷き詰め用の質感、置き場所（rbx/src/shared/Arena.luau）を作る。
--look で、同じ置き場所のまま絵にして確かめる。単位 m、手前（主人公の入口）= -y、奥（赤鬼）= +y。"""
import sys, os, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
OUT = f'{ROOT}/art/rbx'; RAW = f'{ROOT}/art/raw'; os.makedirs(OUT, exist_ok=True); random.seed(7); rng = np.random.default_rng(7); reset()
S = 1024
def save(n, c, rough, bump=6., alpha=None):
    """色から凹凸と粗さも作る。端はつながるように混ぜてから"""
    c = c.astype(np.float32); g = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY)/255.; W_ = cv2.BORDER_WRAP; b = lambda s: cv2.GaussianBlur(np.pad(g, 64, mode='wrap'), (0, 0), s)[64:-64, 64:-64]; h = (g-b(18))+.5*(b(1)-b(5)); h = np.pad(h, 1, mode='wrap')
    gx, gy = (cv2.Sobel(h, cv2.CV_64F, a, 1-a)[1:-1, 1:-1]/8 for a in (1, 0)); nm = np.stack([-gx*bump, gy*bump, np.ones_like(gx)], 2); nm /= np.linalg.norm(nm, axis=2, keepdims=True)
    cv2.imwrite(f'{OUT}/{n}_color.{"png" if alpha is not None else "jpg"}', np.clip(np.dstack([c, alpha]) if alpha is not None else c, 0, 255).astype(np.uint8)); cv2.imwrite(f'{OUT}/{n}_normal.png', ((nm*.5+.5)[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(f'{OUT}/{n}_rough.png', cv2.resize((np.clip(rough+(g-g.mean())*.5, .15, .98)*255).astype(np.uint8), (512, 512)))
def tile(a):
    """上下左右をつなげる"""
    a = a.astype(np.float32); m = 90
    for ax in (0, 1):
        a = np.moveaxis(a, ax, 0); t = np.linspace(0, 1, m)[:, None, None]; n = len(a)-m; o = a[:n].copy(); o[:m] = a[:m]*t+a[n:]*(1-t); a = np.moveaxis(o, 0, ax)
    return cv2.resize(a, (S, S))
raw = lambda n: tile(cv2.imread(f'{RAW}/tex_{n}.jpg')); nz = lambda sx, sy=None: (lambda q: q/q.std())(sum(cv2.GaussianBlur(np.pad(rng.normal(0, 1, (S, S)).astype(np.float32), 128, mode='wrap'), (0, 0), sx, sigmaY=sy or sx)[128:-128, 128:-128] for _ in (0,)))
save('ground', raw('ground')*.80, .97, 6); save('stone', raw('stone')*.85, .88, 6); save('torii', raw('torii')*.95, .8, 6); b = raw('bamboo'); save('bamboo', b*np.array([.62, .74, .66]), .5, 3)
wood = cv2.resize(cv2.cvtColor(cv2.cvtColor(np.clip(raw('torii'), 0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY), cv2.COLOR_GRAY2BGR), (S, S))*np.array([.55, .64, .70])*.8; save('plank', wood, .82, 8)
st = nz(1.2, 40)*.6+nz(2.6, 90)*.5+nz(30)*.35; save('thatch', (np.array([66, 88, 102])*(1+.26*st)[..., None]), .92, 9)
bk = nz(5, 44)+.7*nz(13, 90)+.35*nz(2, 6); ms = np.clip(nz(46)-.6, 0, 1)[..., None]; save('bark', np.clip(np.array([48, 60, 70])*(1+.38*bk)[..., None], 8, 255)*(1-ms*.7)+np.array([34, 78, 66])*(1+.3*nz(2))[..., None]*ms*.7, .9, 11)
y, x = np.mgrid[0:S, 0:S]/(S/2.)-1; wob = cv2.GaussianBlur(rng.normal(0, 1, (S, S)).astype(np.float32), (0, 0), 60); wob = wob/wob.std()*.035; r = np.hypot(x+.06, y-.04)+wob; a = np.arctan2(y-.04, x+.06); rg = np.sin(r*150+6*wob*20)*.5+.5; ck = np.clip(1-np.abs(np.sin(a*4.5+3*r+wob*30))*22, 0, 1)*(r > .15)*(r < .95); cut = np.sin((x*.8+y*.6)*46+wob*60)*.05
c = np.array([92, 124, 148])*(.62+.30*rg**2+cut)[..., None]*(1-.75*ck)[..., None]*np.clip(1.15-.5*r**3, .3, 1)[..., None]; save('rings', c*.8, .85, 9)
def alpha(n):
    im = cv2.imread(f'{RAW}/{n}.jpg').astype(np.float32); k = (np.minimum(im[..., 0], im[..., 2])-im[..., 1])/255; al = np.clip(1-(k-.10)/.22, 0, 1); im = np.where(k[..., None] > .06, np.minimum(im, im[..., 1:2]+26), im)
    ii = cv2.distanceTransformWithLabels((al < .9).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]; lut = np.zeros((ii.max()+1, 3), np.float32); lut[ii[al >= .9]] = im[al >= .9]; im = lut[ii]; return cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255
c, al = alpha('cut_leaves'); save('leaves', c*.72, .82, 3, al); c, al = alpha('cut_hitogata'); save('hito', c*.85, .9, 3, al)

mats = {}
def M(n):
    if n not in mats:
        m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; al = os.path.exists(f'{OUT}/{n}_color.png')
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{OUT}/{n}_color.{"png" if al else "jpg"}'); nt.links.new(t.outputs[0], b.inputs['Base Color'])
        if al: nt.links.new(t.outputs[1], b.inputs['Alpha'])
        t2 = nt.nodes.new('ShaderNodeTexImage'); t2.image = bpy.data.images.load(f'{OUT}/{n}_normal.png'); t2.image.colorspace_settings.name = 'Non-Color'; q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t2.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], b.inputs['Normal']); b.inputs['Roughness'].default_value = .75; mats[n] = m
    return mats[n]
ring = lambda x, y, z, r, n=12, w=None: [(x+r*(1+(w[i] if w is not None else 0))*math.cos(2*math.pi*i/n), y+r*(1+(w[i] if w is not None else 0))*math.sin(2*math.pi*i/n), z) for i in range(n)]
def uvs(o, f):
    d = o.data.uv_layers.active.data
    for p in o.data.polygons:
        for li in p.loop_indices: u, v = d[li].uv; d[li].uv = f(u, v, o.data.vertices[o.data.loops[li].vertex_index].co, p.normal)
def cube(o, s=1.):
    """面の向きに合わせて貼る"""
    if not o.data.uv_layers.active: o.data.uv_layers.new()
    uvs(o, lambda u, v, c, n: ((c.y if abs(n.x) > .6 else c.x)/s, (c.z if abs(n.z) < .6 else c.y)/s))
def cull():      # 絵の時も、Roblox と同じく裏の面を描かない
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        nt = m.node_tree; o = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None)
        if not o or not o.inputs[0].links or m.get('cull'): continue
        s = o.inputs[0].links[0].from_socket; g = nt.nodes.new('ShaderNodeNewGeometry'); t = nt.nodes.new('ShaderNodeBsdfTransparent'); x = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(g.outputs['Backfacing'], x.inputs[0]); nt.links.new(s, x.inputs[1]); nt.links.new(t.outputs[0], x.inputs[2]); nt.links.new(x.outputs[0], o.inputs[0]); m['cull'] = 1
def join(ps, name):
    bpy.ops.object.select_all(action='DESELECT'); [p.select_set(True) for p in ps]; bpy.context.view_layer.objects.active = ps[0]; bpy.ops.object.convert(target='MESH')
    if len(ps) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); __import__('outward').outward(o); o.name = o.data.name = name; return o
def box(c, s, m, b=.015, rot=(0, 0, 0), sc=1.2, along=2):
    x, y, z = (q/2 for q in s); v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]; o = mesh('b', v, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat=M(m), smooth=False); o.data.uv_layers.new()
    if along == 0: uvs(o, lambda u, v, c, n: ((c.z if abs(n.z) < .6 else c.y)/sc+c.x*.02, c.x/sc))
    else: cube(o, sc)
    o.location, o.rotation_euler = c, rot
    if b: bevel(o, b, 1)
    return o
K = {}      # 部品
for k, (hh, n_) in enumerate(((13, 9), (11, 8), (14.5, 10))):
    zs = [0]+[i*hh/n_/1. for i in range(1, n_+1)]; rr = lambda z: .058*(1-z/hh*.55); rs = []
    for z in zs: rs += [ring(math.sin(z*.13+k)*.05*z*.2, 0, z+d, rr(z)*q, 9) for d, q in ((0, 1.), (.02, 1.16), (.05, 1.))]
    o = sweep('s', rs, M('bamboo'), cap=False); uvs(o, lambda u, v, c, n: (u*.6+k*.3, c.z*.5)); K[f'Bamboo{k}'] = join([o], f'Bamboo{k}__bamboo')
    lv, lf, lu = [], [], []
    for _ in range(46):
        c = Vector((random.gauss(0, .62), random.gauss(0, .62), random.uniform(hh*.30, hh))); a = random.uniform(0, 6.3); z = random.uniform(.65, 1.15); d = Vector((math.cos(a), math.sin(a), random.uniform(-.5, .1)))*z; u = Vector((random.gauss(0, .25), random.gauss(0, .25), 1))*z*.95; q, r_ = random.randrange(3), random.randrange(2)
        for s in (1, -1): i = len(lv); lv += [c-d*.5-u, c+d*.5-u, c+d*.5, c-d*.5]; lf.append((i, i+1, i+2, i+3) if s > 0 else (i+3, i+2, i+1, i)); w = [(q/3, r_/2), ((q+1)/3, r_/2), ((q+1)/3, (r_+1)/2), (q/3, (r_+1)/2)]; lu.append(w if s > 0 else w[::-1])
    me = bpy.data.meshes.new('l'); me.from_pydata([tuple(v) for v in lv], [], lf); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(lu, np.float32).ravel()); me.materials.append(M('leaves')); o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o); K[f'Leaves{k}'] = join([o], f'Leaves{k}__leaves')
def stump(name, R, h, seed):
    g = np.random.default_rng(seed); n = 40; a = np.arange(n)*2*math.pi/n; nr = g.integers(5, 8); w = .05*np.sin(a*nr+g.uniform(0, 6))+.03*np.sin(a*11)+.02*g.normal(0, 1, n); root = np.clip(np.sin(a*nr+g.uniform(0, 6)), 0, 1)**2; rs = []
    for z, k, t in ((-.25, 1.35, 1.1), (0., 1.18, .8), (h*.25, 1.06, .35), (h*.6, 1., .1), (h*.93, .99, .04), (h, .96, .03)): rs.append(ring(0, 0, z, R*k, n, w+root*t*.45))
    o = sweep('s', rs, M('bark'), cap=False); uvs(o, lambda u, v, c, q: (u*max(1, round(R*4)), c.z*.9)); tp = rs[-1]; zt = .02*np.sin(a*2+1)*R*2
    t = mesh('t', [(0, 0, h+.01)]+[(p[0], p[1], h) for p in tp], [(0, i+1, (i+1) % n+1) for i in range(n)], mat=M('rings')); t.data.uv_layers.new(); uvs(t, lambda u, v, c, q: (c.x/R/2.1+.5, c.y/R/2.1+.5)); K[name] = join([o], f'{name}__bark'); K[name+'T'] = join([t], f'{name}Top__rings')
stump('StumpBig', 1.5, .55, 1); stump('StumpA', .34, .48, 2); stump('StumpB', .26, .34, 3); stump('StumpC', .42, .62, 5)
def rock(name, s, seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1); o = bpy.context.view_layer.objects.active; g = np.random.default_rng(seed); ds = g.normal(0, 1, (9, 3)); ds /= np.linalg.norm(ds, axis=1)[:, None]; hs = g.uniform(.62, .95, 9)
    for v in o.data.vertices: p = np.array(v.co); m = np.max(ds @ p/hs); p = p/max(m, 1.)*s; v.co = p*(1+.02*g.normal())
    o.data.materials.append(M('stone')); cube(o, .9); K[name] = join([o], f'{name}__stone')
rock('RockA', (.8, .6, .5), 1); rock('RockB', (.45, .5, .3), 4)
for i in range(3): o = box((0, 0, 0), ((.62, .85, .74)[i], (.7, .62, .8)[i], .16), 'stone', .04, sc=1.5); [setattr(v, 'co', v.co+Vector((random.uniform(-.05, .05), random.uniform(-.05, .05), 0))) for v in o.data.vertices]; K[f'Slab{i}'] = join([o], f'Slab{i}__stone')
ps = []
for q in (-1, 1): o = sweep('h', [ring(q*(1.62-.05*z), 0, z, .175-.008*z, 14) for z in (0, 1, 2, 3, 3.7)], M('torii')); uvs(o, lambda u, v, c, n: (u, c.z/1.6)); ps.append(o)
ps.append(box((0, 0, 2.95), (4.3, .13, .24), 'torii', .01, sc=1.6, along=0)); rr = [[(u*2.5, -.15, 3.59+.2*abs(u)**3), (u*2.5, -.15, 3.81+.2*abs(u)**3), (u*2.5, .15, 3.81+.2*abs(u)**3), (u*2.5, .15, 3.59+.2*abs(u)**3)] for u in np.linspace(-1, 1, 15)]; o = sweep('k', rr, M('torii'), smooth=False); uvs(o, lambda u, v, c, n: ((c.z+c.y)/1.6, c.x/1.6)); ps.append(o); K['Torii'] = join(ps, 'Torii__torii')
ps = [sweep('n', [ring(q*1.62, 0, z, .205, 14) for z in (-.1, .5, .52)], M('plank')) for q in (-1, 1)]; ps.append(box((0, 0, 3.32), (.30, .12, .5), 'plank')); rr = [[(u*2.75, -.23, 3.81+.2*abs(u)**3), (u*2.75, -.25, 3.98+.2*abs(u)**3), (u*2.75, 0, 4.06+.2*abs(u)**3), (u*2.75, .25, 3.98+.2*abs(u)**3), (u*2.75, .23, 3.81+.2*abs(u)**3)] for u in np.linspace(-1, 1, 15)]; ps.append(sweep('k', rr, M('plank'), smooth=False)); K['ToriiD'] = join(ps, 'ToriiDark__plank')
# 弥助の家：板壁の小さな小屋。かやぶき屋根は片側が落ちかけ、戸口が黒く開いている
ps = [box((x, y, 1.15), (.17, .17, 2.4), 'plank', .012) for x in (-2.6, -.75, .75, 2.6) for y in (-1.7, 1.7)]
for x0, x1, y in ((-2.6, -.75, -1.7), (.75, 2.6, -1.7), (-2.6, 2.6, 1.7)):
    n = int((x1-x0)/.24); ps += [box((x0+(i+.5)*(x1-x0)/n, y+random.uniform(-.015, .015), 1.12+random.uniform(-.05, .02)), ((x1-x0)/n*.95, .035, 2.1), 'plank', 0, (0, random.gauss(0, .008), 0)) for i in range(n) if random.random() > .05]
for x in (-2.6, 2.6): ps += [box((x+random.uniform(-.015, .015), -1.7+(i+.5)*3.4/14, 1.12), (.035, .232, 2.1), 'plank', 0, (random.gauss(0, .008), 0, 0)) for i in range(14) if random.random() > .05]
ps += [box((0, y, 2.34), (5.6, .16, .18), 'plank', .01, along=0) for y in (-1.7, 1.7)]+[box((0, -1.95, .26), (5.0, .62, .06), 'plank', .008, along=0), box((0, 0, .18), (5.1, 3.3, .1), 'plank', 0)]; K['House'] = join(ps, 'House__plank')
ps = []
for s in (-1, 1):
    n = 22; g = [(x/n*7.0-3.5, j/8) for j in range(9) for x in range(n+1)]; sag = lambda x, t: -.10*math.sin(t*3.1)-.07*math.cos(x*1.3)*t+(-.42*max(0, x-1.9)*t if s < 0 else 0); hx = lambda x, t: x*(1-.16*(1-t)); V = []
    for d in (0, -.30): V += [(hx(x, t), s*t*2.75, 4.15-1.95*t+sag(x, t)+random.uniform(-.03, .03)+d*(.55+.45*t)) for x, t in g]
    m_ = (n+1)*9; F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(8) for i in range(n)]; F = F if s < 0 else [f[::-1] for f in F]; F = [f[::-1] for f in F]+[tuple(q+m_ for q in f) for f in F]; e = [8*(n+1)+i for i in range(n+1)]; F += [((e[i], e[i+1], e[i+1]+m_, e[i]+m_) if s < 0 else (e[i+1], e[i], e[i]+m_, e[i+1]+m_)) for i in range(n)]
    for c in (0, n): F += [(j*(n+1)+c, (j+1)*(n+1)+c, (j+1)*(n+1)+c+m_, j*(n+1)+c+m_)[::1 if (c == 0) == (s < 0) else -1] for j in range(8)]
    o = mesh('r', V, F, mat=M('thatch')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x*.5, c.y*.45+c.z*.3)); import bmesh; bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); ps.append(o)
o = sweep('rg', [ring(0, 0, 0, .24, 8) for _ in range(9)], M('thatch'));
for i, v in enumerate(o.data.vertices): j, k = divmod(i, 8); a = k*math.pi/4; v.co = (-3.05+j*6.1/8, .30*math.cos(a), 4.1+.22*math.sin(a))
ps.append(o); K['Roof'] = join(ps, 'Roof__thatch')
# 地面：広場は平ら、外へ行くほど少し起伏
flat = lambda x, y: 1. if y > 0 else max(0., min(1., (abs(x)-3.)/5.))      # 入口の道は平ら（道が土に埋まらないように）
glen = lambda x, y: min(max(0., min(1., (d-.6)/5.)) for d in (math.hypot(x-12, y+40)-8.5, math.hypot(x, y+62)-13., (lambda t: math.hypot(x-12*(1-t), y+40-7*t)-2.4)(max(0, min(1, (-(x-12)*12+(y+40)*7)/193)))))      # 鎌鼬の空き地と、広場への道は平ら
G = 72; hgt = lambda x, y: (.02*math.sin(x*1.3+y*.7)*math.sin(y*.9)+(.5*math.sin(x*.21+1)*math.sin(y*.17)+.45)*max(0, min(1, (math.hypot(x, y)-17)/14))*flat(x, y)*glen(x, y)); v = [((i/G-.5)*92, (j/G-.5)*92) for j in range(G+1) for i in range(G+1)]; o = mesh('g', [(x, y, hgt(x, y)) for x, y in v], [(j*(G+1)+i, j*(G+1)+i+1, (j+1)*(G+1)+i+1, (j+1)*(G+1)+i) for j in range(G) for i in range(G)], mat=M('ground')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/2.8, c.y/2.8)); K['Ground'] = join([o], 'Ground__ground')
for i in range(2):      # 紙の人形
    vv = [(-.09+.18*a/3, .012*math.cos(a*2), -.09+.22*b/3) for b in range(4) for a in range(4)]; ff = [(b*4+a, b*4+a+1, b*4+a+5, b*4+a+4) for b in range(3) for a in range(3)]; f2 = ff+[f[::-1] for f in ff]; o = mesh('p', vv, f2, [[((i+.10+.80*(q % 4)/3)/4, (1+.02+.96*(q//4)/3)/3) for q in f] for f in f2], M('hito')); K[f'Hito{i}'] = join([o], f'Hito{i}__hito')
objs = list(K.values()); print([(o.name, len(o.data.polygons)) for o in objs]); assert tris(objs) and max(tris([o]) for o in objs) < 19900
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]
if not os.environ.get('KEEP'): bpy.ops.export_scene.gltf(filepath=f'{OUT}/arena.glb', use_selection=True, export_image_format='NONE', export_animations=False)

BB = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in objs}      # 中心と大きさ
# 置き場所：部品, x, y, z, 向き(度), 傾き(度), 大きさ
L = []; put = lambda n, x, y, z=0., yaw=0., tilt=0., s=1.: L.append((n, round(x, 2), round(y, 2), round(z, 2), round(yaw % 360, 1), round(tilt, 1), round(s, 2)))
HOUSE = (9.5, 14.5); put('Ground', 0, 0); put('Torii', 0, -19.5, 0, 0, 1.2); put('Torii', .3, -27, 0, 3, -1.6)
put('StumpBig', -5.2, 5.6, 0, 20); keep = [(-5.2, 5.6, 2.2)]
for _ in range(400):
    if len(keep) > 17: break
    r, a = 15.6*random.random()**.38, random.uniform(0, 6.283); x, y = r*math.cos(a), r*math.sin(a)
    if r < 6.5 or abs(x) < 2.2 and y < 0 or math.hypot(x-HOUSE[0], y-HOUSE[1]) < 5.5 or any(math.hypot(x-p, y-q) < 2.6+d*.3 for p, q, d in keep): continue
    keep.append((x, y, .5)); put(random.choice(('StumpA', 'StumpB', 'StumpC')), x, y, 0, random.uniform(0, 360), random.gauss(0, 3), random.uniform(.85, 1.35))
yaw = -33.; put('House', *HOUSE, 0, yaw); put('Roof', *HOUSE, 0, yaw)
y = -31.
while y < -13.5:
    d = .74; x = -1.0
    while x < .9: i = random.randrange(3); w = (.62, .85, .74)[i]; put(f'Slab{i}', x+w/2, y+random.uniform(-.06, .06), -.02+random.uniform(-.03, .02), random.gauss(0, 4), random.gauss(0, 1.5)); x += w+.05
    y += d+.04
for _ in range(14): a = random.uniform(0, 6.283); r = random.uniform(16.5, 20); x, y_ = r*math.cos(a), r*math.sin(a); (abs(x) > 2.6 and math.hypot(x-HOUSE[0], y_-HOUSE[1]) > 5) and put(random.choice(('RockA', 'RockB')), x, y_, .05, random.uniform(0, 360), random.gauss(0, 8), random.uniform(.8, 1.9))
pts = []; n_ = 0
while len(pts) < 300 and n_ < 20000:
    n_ += 1; a = random.uniform(0, 6.283); r = 17.2+random.random()**1.6*17; x, y_ = r*math.cos(a), r*math.sin(a)
    if abs(x) < 2.1 and y_ < 0 or math.hypot(x-HOUSE[0], y_-HOUSE[1]) < 4.4 or any((x-p)**2+(y_-q)**2 < .55 for p, q in pts): continue
    pts.append((x, y_)); k = random.randrange(3); t = random.gauss(0, 2.6); yw = random.uniform(0, 360); s = random.uniform(.85, 1.25); put(f'Bamboo{k}', x, y_, -.05, yw, t, s)
for q in (-1, 1):
    for _ in range(26): z = 3.1*random.random()**.8+.4; a = random.uniform(math.pi*1.05, math.pi*1.95); r = .195-.008*z; put(random.choice(('Hito0', 'Hito1')), q*(1.62-.05*z)+r*math.cos(a), -19.5+r*math.sin(a)-.01, z, math.degrees(a)+90, random.gauss(0, 10), random.uniform(.8, 1.3))
open(f'{ROOT}/rbx/src/shared/Arena.luau', 'w').write('-- tools/rbx_arena.py が作る。部品, x, y(奥), z(高さ), 向き, 傾き, 大きさ（m・度）\nreturn { radius = 16.2, house = { %s, %s, %s }, stump = { -5.2, 5.6, 1.6 }, mesh = {\n' % (*HOUSE, yaw)+''.join('%s = { %s },\n' % (o.name.split('__')[0], ', '.join([repr(o.name.split('__')[1]).replace(chr(39), chr(34))]+['%.4f' % q for q in (*BB[o.name][0], *BB[o.name][1])])) for o in objs)+'}, list = {\n'+'\n'.join('{ "%s", %s },' % (l[0], ', '.join(map(str, l[1:]))) for l in L)+'\n} }\n'); print('置いた数', len(L))
if '--look' in sys.argv:
    for o in objs: o.location = (0, 0, -100)
    pair = {'Torii': 'ToriiD', **{f'Bamboo{k}': f'Leaves{k}' for k in range(3)}, 'StumpBig': 'StumpBigT', 'StumpA': 'StumpAT', 'StumpB': 'StumpBT', 'StumpC': 'StumpCT'}
    from mathutils import Matrix
    for n, x, y, z, yw, t, s in L:
        for k in (n, pair.get(n)):
            if k: o = K[k].copy(); bpy.context.collection.objects.link(o); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(t), 4, 'X') @ Matrix.Scale(s, 4)
    for w, loc, tr in (('hero', (0, -6, 0), math.pi), ('oni', (.5, 4, 0), 0)):
        with bpy.data.libraries.load(f'{os.environ["WORK"]}/{w}.blend') as (a, b): b.objects = a.objects
        for o in b.objects:
            if o and o.type == 'MESH': bpy.context.collection.objects.link(o); o.location, o.rotation_euler = loc, (0, 0, tr)
    light('AREA', (-8, 6, 24), (0, 2, 0), 9000, (.80, .92, .95), 16); light('AREA', (6, -14, 9), (0, 0, 1), 900, (.85, .93, 1), 6); sc = bpy.context.scene; sc.cycles.transparent_max_bounces = 24
    v = os.environ.get('VIEW', 'a'); render(f'{os.environ["WORK"]}/arena_{v}.jpg', *dict(a=((1.6, -11.5, 2.6), (.2, 6, 1.6), 28), b=((-9, -9, 6), (4, 7, .5), 26))[v], (1100, 620), 10, (.10, .12, .12))
