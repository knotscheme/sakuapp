"""ショップの KO演出で つかう 形（KoMeshes）。使い方: PYTHONPATH=bpyの場所 python3 kofx.py 出力フォルダ"""
import bpy, math, json, sys, colorsys
from mathutils import Vector as V, Matrix
out = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
N = 16; pal = []   # 色の ます（N×N）
img = bpy.data.images.new('T_kofx', N * 8, N * 8)
def cell(c):
    c = tuple(round(max(0, min(1, x)), 3) for x in c)
    if c not in pal: pal.append(c)
    assert len(pal) <= N * N; return pal.index(c)
def mat(n, tex):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    if tex: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; t.interpolation = 'Closest'; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = b.inputs['Emission Color'].default_value = (.35, 1, .45, 1); b.inputs['Emission Strength'].default_value = 1
    return m
skin, glow = mat('Skin', True), mat('Glow', False); final = []; pieces = []
def mesh(name, vs, fs, col=None, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.materials.append(glow if col is None else skin); me.update()
    for p in me.polygons: p.use_smooth = smooth
    uv = me.uv_layers.new(name='UVMap')
    if col:
        for p in me.polygons:
            i = cell(col(p.center, p.normal)); u, v = (i % N + .5) / N, (i // N + .5) / N
            for l in p.loop_indices: uv.data[l].uv = (u, v)
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); final.append(o)
    lo, hi = [V([f(q.co[i] for q in me.vertices) for i in range(3)]) for f in (min, max)]; mid = (lo + hi) / 2
    pieces.append(dict(part=name.split('_')[0], name=name, neon=col is None, off=[round(x, 4) for x in mid], size=[round(x, 4) for x in hi - lo], tris=sum(len(p.vertices) - 2 for p in me.polygons)))
def lathe(prof, n, ph=0):   # prof: (半径, z)。じくは Z（コインの おもて）
    vs, fs = [], []
    for r, z in prof: vs += [(r * math.cos(2 * math.pi * (i + ph) / n), r * math.sin(2 * math.pi * (i + ph) / n), z) for i in range(n)]
    for a in range(len(prof) - 1): fs += [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for i in range(n)]
    return vs, fs
def flip(vs, fs):   # 面を ぜんぶ 外むきに
    import bmesh
    bm = bmesh.new(); B = [bm.verts.new(v) for v in vs]
    for f in fs: bm.faces.new([B[k] for k in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update(); return [tuple(v.co) for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]
def up(vs): return [(x, z, y) for x, y, z in vs]   # じくを Z → Y（上）
def bar(vs, fs, pts, w, h):   # 平たい 線（XY の 面）。pts: (x, y, 太さの 倍率)
    k = len(vs)
    for i, (x, y, q) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]; d = V((b[0] - a[0], b[1] - a[1])).normalized(); n_ = V((-d.y, d.x)) * w * q
        vs += [(x + n_.x, y + n_.y, h), (x - n_.x, y - n_.y, h), (x - n_.x, y - n_.y, -h), (x + n_.x, y + n_.y, -h)]
    for i in range(len(pts) - 1):
        for j in range(4): fs.append((k + i * 4 + j, k + i * 4 + (j + 1) % 4, k + i * 4 + 4 + (j + 1) % 4, k + i * 4 + 4 + j))
    e = k + (len(pts) - 1) * 4; fs += [(k + 3, k + 2, k + 1, k), (e, e + 1, e + 2, e + 3)]
# ---- クラッカー（上に ひらく。金の ふちと むらさきの しま）
vs, fs = lathe([(.001, -1.3), (.10, -1.28), *[(.13 + .53 * t / 12, -1.15 + 2.01 * t / 12) for t in range(13)], (.74, .9), (.74, 1.0), (.66, 1.02), (.6, .9), (.08, -1.0), (.001, -1.0)], 24)
def crk(c, nm):
    a = math.atan2(c.z, c.x); r = math.hypot(c.x, c.z)
    if c.y > .84 and r > .6: return (1, .82, .25)
    if c.y < -1.14: return (1, .82, .25)
    if (c.x * nm.x + c.z * nm.z) < 0: return (.25, .08, .4)
    return (.98, .96, 1) if int((c.y + 1.3) * 3.1 + a / math.pi * 1.5 + 4) % 2 else (.60, .22, .95)
mesh('Cracker', *flip(up(vs), fs), crk)
# ---- スライムの べちゃっ（まるい うでが のびた もり上がり）
import random; rd = random.Random(7); L = 9; amp = [rd.uniform(.18, .62) for _ in range(L)]; phs = [i / L + rd.uniform(-.018, .018) for i in range(L)]; nA, nR = 132, 9
def rad(a):
    u = a / (2 * math.pi); r = .55
    for q, ph in zip(amp, phs):
        d = abs((u - ph + .5) % 1 - .5) * L; r += q * math.exp(-(d / .33) ** 4)
    return r
vs, fs = [(0, 0, .30)], []
for k in range(1, nR + 1):
    f = k / nR
    for i in range(nA):
        a = 2 * math.pi * i / nA; r = rad(a) * f; edge = .15 * math.sqrt(max(0, 1 - f ** 6)); vs.append((r * math.cos(a), r * math.sin(a), edge + .15 * math.exp(-(r / .45) ** 2)))
b = len(vs); vs += [(x * .97, y * .97, -.05) for x, y, z in vs[-nA:]]; vs.append((0, 0, -.05))
for i in range(nA):
    j = (i + 1) % nA; fs.append((0, 1 + i, 1 + j))
    for k in range(nR): p = 1 + k * nA; fs.append((p + i, p + nA + i, p + nA + j, p + j))
    fs.append((b + i, len(vs) - 1, b + j))
def goo(c, nm):
    l = nm.dot(V((-.4, .75, .55)).normalized()); g = max(0, min(1, .5 + .5 * l)); hi = 1 if l > .93 else 0
    g = round(g * 10) / 10; return (.16 + .30 * g + .35 * hi, .50 + .42 * g + .1 * hi, .06 + .16 * g + .35 * hi)
mesh('Splat', *flip(vs, fs), goo, True)
vs, fs = lathe([(.001, -.6)] + [(.6 * math.sin(math.pi * t / 14), -.6 * math.cos(math.pi * t / 14)) for t in range(1, 10)] + [(.40, .52), (.25, .78), (.12, 1.02), (.04, 1.2), (.001, 1.25)], 20)
mesh('Drop', *flip(up(vs), fs), goo, True)
# ---- 氷の 結晶（六角の 柱と とがった 先）
hx = lambda r, y, ph=0: [(r * math.cos(math.pi / 3 * i + ph), y, r * math.sin(math.pi / 3 * i + ph)) for i in range(6)]
vs = hx(.46, 0) + hx(.62, 1.55) + hx(.36, 2.3) + [(.06, 2.95, 0), (0, -.2, 0)]; fs = []
for i in range(6):
    j = (i + 1) % 6; fs += [(i, j, 6 + j, 6 + i), (6 + i, 6 + j, 12 + j, 12 + i), (12 + i, 12 + j, 18), (j, i, 19)]
cr = [0]
def ice(c, nm):
    cr[0] += 1; k = (.0, .55, .25, .85, .4, .7)[cr[0] % 6] * .7 + (.3 if c.y > 1.6 else 0); return (.36 + .5 * k, .72 + .25 * k, .98)
cv, cf = flip(vs, fs); mesh('Crystal', cv, cf, ice)
vs, fs = [], []
E_ = [(6 + i, 6 + (i + 1) % 6) for i in range(6)] + [(6 + i, 12 + i) for i in range(6)] + [(12 + i, 18) for i in range(6)] + [(i, 6 + i) for i in range(6)]
for a, b in E_:
    a, b = V(cv[a]) * 1.0, V(cv[b]) * 1.0; d = (b - a).normalized(); u = d.cross(V((.3, .2, 1))).normalized(); w = d.cross(u); k = len(vs); r = .028
    vs += [tuple(q + (u * math.cos(z) + w * math.sin(z)) * r) for q in (a, b) for z in (0, 2.094, 4.189)]; fs += [(k + i, k + (i + 1) % 3, k + 3 + (i + 1) % 3, k + 3 + i) for i in range(3)]
mesh('Crystal_N', vs, fs)
# ---- 雪の 結晶（光る）
vs, fs = [], []
for i in range(6):
    a = math.pi / 3 * i; R = lambda x, y, q=1: (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), q)
    bar(vs, fs, [R(0, 0), R(1.0, 0), R(1.12, 0, .05)], .045, .04)
    for x, l in ((.38, .22), (.62, .30), (.84, .17)):
        for s_ in (1, -1): bar(vs, fs, [R(x, 0), R(x + l * .55, s_ * l), R(x + l * .62, s_ * l * 1.12, .05)], .034, .036)
    b = math.pi / 3 * (i + 1); bar(vs, fs, [(.25 * math.cos(a), .25 * math.sin(a), 1), (.25 * math.cos(b), .25 * math.sin(b), 1)], .035, .036)
mesh('Flake_N', vs, fs)
# ---- ブラックホールの うず（光る 3本の うでと ほそい わ）
vs, fs = [], []
for arm in range(4):
    pts = []
    for t in range(30):
        f = t / 29; r = .46 + .84 * f ** 1.25; a = arm * math.pi / 2 - f * 3.6; pts.append((r * math.cos(a), r * math.sin(a), max(.05, 1 - f) ** .8))
    bar(vs, fs, pts, .11, .03)
bar(vs, fs, [(.43 * math.cos(2 * math.pi * i / 40), .43 * math.sin(2 * math.pi * i / 40), 1) for i in range(41)], .035, .05)
mesh('Swirl_N', vs, fs)
px = [0.0] * (N * 8 * N * 8 * 4)
for y in range(N * 8):
    for x in range(N * 8):
        i = y // 8 * N + x // 8; c = pal[i] if i < len(pal) else (1, 1, 1); px[(y * N * 8 + x) * 4:][:0]; k = (y * N * 8 + x) * 4; px[k:k + 4] = [*c, 1]
img.pixels = px; img.filepath_raw = f'{out}/kofx.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon='dff6ff', pieces=pieces), open(f'{out}/kofx.json', 'w'), indent=0); print([(p['name'], p['tris'], p['size']) for p in pieces], len(pal))
# 見本の 絵
sc = bpy.context.scene; Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
for i, o in enumerate(final): o.location = ((-3.6, -1.2, 1.2, 3.6, 3.6, -2.4, 1.4)[i], 0, (1.2, 1.4, 1.2, 0, 0, -1.6, -1.6)[i])
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .08, .25, 1)
l = bpy.data.lights.new('s', 'SUN'); l.energy = 4; o = bpy.data.objects.new('s', l); o.rotation_euler = (.9, 0, .5); sc.collection.objects.link(o)
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 10; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (0, -10, 0); o.rotation_euler = (math.pi / 2, 0, 0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1000, 560; sc.render.filepath = f'{out}/shot.png'; bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/kofx.blend')   # 確認用（meshes.py）
for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/kofx.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
