"""陽子編一章の写真（人は写らない）。教室の椅子（stage21 の Isu21）を三段に並べて撮り、一脚だけ姿を消して影を残す → art/rbx/ui/y1_isu.jpg。見つけた後（名札の消えた椅子と赤いリボン）→ y1_isu_mie.jpg
WORK=作業の場所 python tools/isu21.py [粗さ]"""
import bpy, os, sys, math, numpy as np, cv2
from mathutils import Matrix, Vector
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = os.environ.get('WORK', '/tmp'); N = int(sys.argv[1]) if len(sys.argv) > 1 else 48; A = f'{R}/art/rbx'
FX, FY = [[207, 331, 452, 585, 705, 826], [253, 383, 518, 652, 793], [184, 350, 514, 675, 846]], [100, 202, 304]      # 押す所（Utsushi.luau と同じ）
GAP = (0, 2); PX = 250.; TILT = math.radians(7); rg = np.random.default_rng(21)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{A}/stage21.glb')
isu = next(o for o in bpy.data.objects if o.name.startswith('Isu21')); me = isu.data.copy()
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc = bpy.context.scene
def mat(n, col=None, img=None, rough=.8, scale=1.):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough
    if img is not None: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(img); m.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = (*col, 1)
    return m
me.materials.clear(); me.materials.append(mat('ko', img=f'{A}/ko21_color.jpg'))
def box(n, lo, hi, m, uv=1.):
    v = [(x, y, z) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]; f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    q = bpy.data.meshes.new(n); q.from_pydata(v, [], f); u = q.uv_layers.new()
    for p in q.polygons:
        k = max(range(3), key=lambda i: abs(p.normal[i])); a, b = [i for i in range(3) if i != k]
        for l in p.loop_indices: c = q.vertices[q.loops[l].vertex_index].co; u.data[l].uv = (c[a]*uv, c[b]*uv)
    q.materials.append(m); o = bpy.data.objects.new(n, q); sc.collection.objects.link(o); return o
P = np.array([v.co for v in me.vertices]); top = P[P[:, 2] > .55]; by = top[:, 1].mean(); front = 1 if by < P[:, 1].mean() else 0      # 背もたれのある側
print('椅子', P.min(0).round(3), P.max(0).round(3), '背', round(by, 3)); BZ = .66
kabe, yuka = mat('kabe', img=f'{A}/kabe21_color.jpg'), mat('yuka', img=f'{A}/yuka21_color.jpg')
YB = [.0, -.62, -1.24]      # 段の奥行き
u = lambda y, z: y*math.sin(TILT)+z*math.cos(TILT)
Zs = [(296-FY[r])/PX for r in range(3)]; base = [(Zs[r]-YB[r]*math.sin(TILT))/math.cos(TILT)-BZ for r in range(3)]; z0 = base[2]; base = [b-z0 for b in base]
for r in range(3): box(f'dan{r}', (-4, YB[r]-.31, -.5), (4, YB[r]+.33, base[r]), yuka, .9)
box('kabe', (-4, YB[0]+.33, -1), (4, YB[0]+.4, 5), kabe, .5); box('yuka', (-4, -6, -.6), (4, YB[2]-.3, -.001), yuka, .9)
kami = [mat(f'kami{i}', img=None, col=(.62, .58, .48)) for i in range(1)][0]; sumi = mat('sumi', (.008, .008, .01), rough=.5); aka = mat('aka', (.42, .012, .015), rough=.6)
hide = []; extra = []
def plate(M, k, name):      # 背に貼った名札。字は読めない、墨の線
    a = box(name, (-.036, -.004, -.05), (.036, .0, .05), kami); a.matrix_world = M; L = [a]
    if k:
        for j in range(3): z = .03-.03*j; b = box(name+'s', (-.005-rg.random()*.012, -.0055, z-.008), (.006+rg.random()*.012, -.004, z-.002+rg.random()*.004), sumi); b.matrix_world = M; L.append(b)
    return L
for r in range(3):
    for i, fx in enumerate(FX[r]):
        x = (fx-512)/PX; o = bpy.data.objects.new('isu', me); sc.collection.objects.link(o); j = rg.normal(0, .035)
        o.matrix_world = Matrix.Translation((x, YB[r], base[r]))@Matrix.Rotation(j+(0 if not front else math.pi), 4, 'Z')
        bk = YB[r]+(abs(by) if True else 0); M = Matrix.Translation((x, YB[r]+abs(by)-.032, base[r]+BZ+.005))@Matrix.Rotation(j, 4, 'Z')@Matrix.Rotation(rg.normal(0, .05), 4, 'Y')
        g = (r, i) == GAP; L = plate(M, not g, 'fuda')
        if g: hide = [o]+L; GM = M
# 墨で消えた名札と、赤いリボン（見つけた後だけ）
for x, z, w in ((0, .004, .031), (.012, -.016, .022), (-.014, .02, .02), (.004, .03, .014), (-.006, -.034, .012)):
    q = bpy.data.meshes.new('sumi'); n = 28; q.from_pydata([(x+w*(1+.12*math.sin(5*t))*math.cos(t), -.0065, z+w*(1+.1*math.cos(3*t))*math.sin(t)) for t in np.linspace(0, 2*math.pi, n, False)], [], [tuple(range(n))]); q.materials.append(sumi); o = bpy.data.objects.new('sumi', q); sc.collection.objects.link(o); o.matrix_world = GM; extra.append(o)
def himo(p, w):
    c = bpy.data.curves.new('rib', 'CURVE'); c.dimensions = '3D'; s = c.splines.new('NURBS'); s.points.add(len(p)-1); s.use_endpoint_u = True; s.order_u = 3
    for a, b in zip(s.points, p): a.co = (*b, 1)
    c.extrude = w; c.bevel_depth = .0015; c.materials.append(aka); o = bpy.data.objects.new('rib', c); sc.collection.objects.link(o); o.matrix_world = GM@Matrix.Translation((.095, -.012, .045))@Matrix.Rotation(-.12, 4, 'Y'); extra.append(o)
for s in (-1, 1):
    himo([(0, 0, 0), (s*.03, -.012, .03), (s*.066, -.006, .034), (s*.074, .004, .004), (s*.05, .002, -.012), (0, 0, 0)], .010); himo([(0, 0, 0), (s*.016, -.006, -.04), (s*.024, 0, -.08), (s*.038, -.004, -.125)], .010)
himo([(-.011, -.01, .006), (0, -.02, .0), (.011, -.01, -.006)], .012)
for o in extra: o.visible_shadow = False
for o in hide: o.visible_camera = o.visible_diffuse = o.visible_glossy = False
# 光とカメラ
def lamp(k, loc, to, e, s): l = bpy.data.lights.new(k, 'AREA'); l.energy, l.size = e, s; o = bpy.data.objects.new(k, l); o.location = loc; o.rotation_euler = (Vector(to)-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o)
lamp('key', (-3.6, -6.2, 3.0), (0, 0, .8), 620, .22); lamp('fill', (2, -7, 3), (0, 0, .6), 120, 5)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .5, .5, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .22
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 1024/PX; co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); sc.camera = co
co.rotation_euler = (math.pi/2-TILT, 0, 0); f = Vector((0, math.cos(TILT), -math.sin(TILT))); co.location = Vector((0, 0, -z0))-f*9      # 段を下げた分だけ、見る所も下げる
sc.render.engine = 'CYCLES'; sc.cycles.samples = N; sc.cycles.use_denoising = True; sc.render.resolution_x, sc.render.resolution_y = 1024, 592; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'PNG'
def shoot(n):
    for o in extra: o.hide_render = n == 'a'
    for o in hide: o.visible_camera = n == 'b'
    sc.render.filepath = f'{T}/isu_{n}.png'; bpy.ops.render.render(write_still=True); return cv2.imread(sc.render.filepath).astype(np.float32)
a, b = shoot('a'), shoot('b'); H, W = a.shape[:2]; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); r = np.random.default_rng(4)
gr = cv2.GaussianBlur(r.normal(0, 1, (H, W)).astype(np.float32), (0, 0), .8)*7; st = cv2.GaussianBlur(r.normal(0, 1, (H, W)).astype(np.float32), (0, 0), 50); st = st/st.std()*4
vg = 1-.42*np.clip(np.hypot((xx-W/2)/(W/2), (yy-H/2)/(H/2))-.55, 0, 1)
def old(v, red):      # 古い写真：セピア・粒・四隅の暗がり。赤いリボンだけ、色が残る
    g = v@np.array([.2, .55, .25], np.float32); g = np.clip((g-22)*1.62, 0, 255); g = 255*(g/255)**.92*vg+gr+st; s = np.clip(g, 0, 255)[..., None]/255; o = (np.array([26, 32, 40.])*(1-s)+np.array([184, 216, 234.])*s)
    if red: k = np.clip((v[..., 2]-np.maximum(v[..., 0], v[..., 1])*2.2)/22, 0, 1)*(np.abs(xx-FX[0][2]-20) < 60)*(yy < 190); k = cv2.GaussianBlur(k, (0, 0), .7)[..., None]; o = o*(1-k)+np.clip(v*np.array([.8, .8, 1.])+6, 0, 255)*vg[..., None]*k
    return np.clip(o, 0, 255).astype(np.uint8)
for n, v, q in (('y1_isu', a, 0), ('y1_isu_mie', b, 1)): cv2.imwrite(f'{T}/{n}.jpg' if 'DASU' not in os.environ else f'{A}/ui/{n}.jpg', old(v, q), [1, 92])
