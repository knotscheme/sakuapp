"""ロビーに ふる コインと 虹色ダイヤの 3D（DropMeshes）。使い方: PYTHONPATH=bpyの場所 python3 drops.py 出力フォルダ"""
import bpy, math, json, sys, colorsys
from mathutils import Vector as V, Matrix
out = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
N = 16; pal = []   # 色の ます（N×N）
img = bpy.data.images.new('T_drops', N * 8, N * 8)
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
def mesh(name, vs, fs, col=None):
    me = bpy.data.meshes.new(name); me.from_pydata(vs, [], fs); me.materials.append(glow if col is None else skin)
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
# ---- コイン：ふちが もり上がった 金貨
n = 40
vs, fs = lathe([(.001, -.1), (.82, -.1), (.86, -.17), (1.0, -.17), (1.06, -.11), (1.06, .11), (1.0, .17), (.86, .17), (.82, .1), (.001, .1)], n)
# まんなかの 緑の 結晶（ゲームの コインと おなじ 六角）：ふち → ななめの 面 → 平らな 面（ネオン）
HEX = [(0, .62), (.36, .37), (.36, -.37), (0, -.62), (-.36, -.37), (-.36, .37)]
H2 = [(x * .55, y * .66) for x, y in HEX]
for s_ in (1, -1):
    b = len(vs); vs += [(x * 1.16, y * 1.12, s_ * .09) for x, y in HEX] + [(x * 1.1, y * 1.08, s_ * .16) for x, y in HEX] + [(x, y, s_ * .17) for x, y in HEX] + [(x, y, s_ * .27) for x, y in H2]
    for r in range(3):
        for i in range(6):
            j = (i + 1) % 6; q = (b + r * 6 + i, b + r * 6 + j, b + r * 6 + 6 + j, b + r * 6 + 6 + i); fs.append(q if s_ < 0 else q[::-1])
    # 内がわの わ（金の だんさ）
    b = len(vs); rv, rf = lathe([(.70, .1), (.72, .15), (.78, .15), (.80, .1)], n); vs += [(x, y, s_ * z) for x, y, z in rv]; fs += [tuple(b + k for k in (f if s_ < 0 else f[::-1])) for f in rf]
def gold(c, nm):
    r = math.hypot(c.x, c.y); a = math.atan2(c.y, c.x); z = abs(c.z)
    if r > 1.0: k = .72 if int((a + math.pi) / (2 * math.pi) * n) % 2 else 1.0; return (1.0 * k, .72 * k, .12 * k)   # ギザギザ
    if r > .84: return (1, .86, .32)
    if r < .66 and z > .164 and abs(nm.z) < .97:   # 結晶の 面
        k = (.62, .95, .50, .34, .42, .80)[int(((a + math.pi) / (2 * math.pi)) * 6) % 6]; return (.16 * k + .05, .95 * k + .05, .22 * k + .04)
    if r < .70 and .102 < z: return (.05, .30, .09)   # 結晶の こい ふち
    if r > .69 and z > .105: return (1, .84, .30)
    k = .5 + .5 * math.cos(round((a - .8) * 4) / 4 * 2); return (.93 + .07 * k, .56 + .14 * k, .05 + .07 * k)
mesh('coin', vs, fs, gold)
vs, fs = [], []
for s_ in (1, -1):
    b = len(vs); vs += [(x * 1.01, y * 1.01, s_ * .275) for x, y in H2] + [(x * .9, y * .92, s_ * .30) for x, y in H2]
    for i in range(6):
        j = (i + 1) % 6; q = (b + i, b + j, b + 6 + j, b + 6 + i); fs.append(q if s_ < 0 else q[::-1])
    q = tuple(b + 6 + i for i in range(6)); fs.append(q[::-1] if s_ > 0 else q)
mesh('coin_N', vs, fs)
# ---- ダイヤ：ブリリアントカット、面ごとに 虹色。じくは Y（上）
n = 8
def ring(r, y, ph): return [(r * math.cos(2 * math.pi * (i + ph) / n), y, r * math.sin(2 * math.pi * (i + ph) / n)) for i in range(n)]
T, M, G, P = ring(.6, .62, .5), ring(.92, .38, 0), ring(1.12, .1, .5), ring(.6, -.52, 0)
vs = T + M + G + P + [(0, .66, 0), (0, -1.15, 0)]; t, m, g, p = 0, n, 2 * n, 3 * n; fs = []
for i in range(n):
    j = (i + 1) % n
    fs += [(t + i, t + j, 32), (t + i, m + j, t + j), (t + i, m + i, m + j), (m + i, g + i, m + j), (m + j, g + i, g + j), (g + i, p + j, g + j), (g + i, p + i, p + j), (p + i, 33, p + j)]
import bmesh
bm = bmesh.new(); B = [bm.verts.new(v) for v in vs]
for f in fs: bm.faces.new([B[k] for k in f])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update(); vs = [tuple(v.co) for v in bm.verts]; fs = [tuple(v.index for v in f.verts) for f in bm.faces]
seen = {}
def rain(c, nm):
    a = (math.atan2(c.z, c.x) / (2 * math.pi)) % 1; h = (a + c.y * .16) % 1; k = seen.setdefault('i', 0); seen['i'] += 1
    s, v = ((.30, 1) if c.y > .5 else (.62, 1) if c.y > .1 else (.78, .97)); s *= (.72, 1.08, .88)[k % 3]
    return colorsys.hsv_to_rgb(round(h * 24) / 24, min(1, s), v)
mesh('dia', vs, fs, rain)
# 光る ふちどり：まわりと 上の かどに ほそい ぼう
bars = [(G[i], G[(i + 1) % n]) for i in range(n)] + [(T[i], T[(i + 1) % n]) for i in range(n)] + [(G[i], (0, -1.15, 0)) for i in range(0, n, 2)]
vs, fs = [], []
for a, b in bars:
    a, b = V(a) * 1.012, V(b) * 1.012; d = (b - a).normalized(); u = d.cross(V((0, 1, .01))).normalized(); w = d.cross(u); k = len(vs); r = .03
    vs += [tuple(q + (u * math.cos(z) + w * math.sin(z)) * r) for q in (a, b) for z in (0, 2.094, 4.189)]
    fs += [(k + i, k + (i + 1) % 3, k + 3 + (i + 1) % 3, k + 3 + i) for i in range(3)]
mesh('dia_N', vs, fs)
px = [0.0] * (N * 8 * N * 8 * 4)
for y in range(N * 8):
    for x in range(N * 8):
        i = y // 8 * N + x // 8; c = pal[i] if i < len(pal) else (1, 1, 1); px[(y * N * 8 + x) * 4:][:0]; k = (y * N * 8 + x) * 4; px[k:k + 4] = [*c, 1]
img.pixels = px; img.filepath_raw = f'{out}/drops.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon='fff2b0', pieces=pieces), open(f'{out}/drops.json', 'w'), indent=0); print([(p['name'], p['tris'], p['size']) for p in pieces], len(pal))
# 見本の 絵
sc = bpy.context.scene; Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
for o in final: o.location.x = -1.4 if 'coin' in o.name else 1.4; o.rotation_euler = (0, 0, .5) if 'coin' in o.name else (.25, 0, .2)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .08, .25, 1)
l = bpy.data.lights.new('s', 'SUN'); l.energy = 4; o = bpy.data.objects.new('s', l); o.rotation_euler = (.9, 0, .5); sc.collection.objects.link(o)
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 6; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (0, -10, 0); o.rotation_euler = (math.pi / 2, 0, 0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 900, 480; sc.render.filepath = f'{out}/shot.png'; bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/drops.blend')   # 確認用（meshes.py）
for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/drops.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
