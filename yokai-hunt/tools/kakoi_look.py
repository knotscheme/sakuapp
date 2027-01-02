"""校舎の外囲い（rbx/src/shared/Kakoi22.luau）の下見。ゲームの作りをそのまま並べて描く。
$S/lune/bin/lune run $S/kdump.luau（rbx の中で）の /tmp/kakoi.json と art/rbx/stage22.glb を使う。python tools/kakoi_look.py 出力 'x,y,z>x,y,z' …（m。校舎は y 392〜424）"""
import bpy, json, sys, os, math
from mathutils import Matrix, Vector
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = json.load(open(os.environ.get('KJ', '/tmp/kakoi.json'))); M = 3.2; T = f'{R}/art/rbx/stage'
bpy.ops.wm.read_factory_settings(use_empty=True); [bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/{g}.glb') for g in os.environ.get('GLB', 'stage22').split(',')]; sc = bpy.context.scene; import re, glob
ob = {}
for o in bpy.data.objects:
    if o.type == 'MESH':
        n = re.match(r'^(\w+?)(__.*)?(\.\d+)?$', o.name)[1]
        if n in D['mesh']: ob[n] = o
print('部品', len(ob), '/', len(D['mesh']), [n for n in D['mesh'] if n not in ob][:9])
mats = {}
def tex(n):
    if n in mats: return mats[n]
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .9; f = [q for e in ('jpg', 'png') for d in (f'{R}/art/rbx', f'{R}/art/tex') for q in glob.glob(f'{d}/**/{n}_color.{e}', recursive=True)]
    if f: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f[0]); m.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color']); m.node_tree.links.new(t.outputs['Alpha'], b.inputs['Alpha'])
    else: print('絵が無い', n)
    if n in ('akari21',): m.node_tree.links.new(t.outputs['Color'], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = .5
    if n == 'glow': b.inputs['Base Color'].default_value = (1, .5, .2, 1); b.inputs['Emission Color'].default_value = (1, .45, .14, 1); b.inputs['Emission Strength'].default_value = 2.4
    mats[n] = m; return m
C = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))      # ゲームの向き → 作る時の向き
base = {}
for n, o in ob.items():      # 真ん中を芯にし、大きさ1にそろえた写し（ゲームの Size と同じ考え）
    me = o.data.copy(); me.transform(o.matrix_world); v = [q.co.copy() for q in me.vertices]; lo = Vector([min(q[i] for q in v) for i in range(3)]); hi = Vector([max(q[i] for q in v) for i in range(3)]); c = (lo+hi)/2; s = hi-lo
    for q in me.vertices: q.co = Vector([(q.co[i]-c[i])/max(s[i], 1e-6) for i in range(3)])
    me.materials.clear(); me.materials.append(tex(D['mesh'][n][0])); base[n] = me
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def lay(n, mw, size, sa=None):
    me = base[n]
    if sa: me = me.copy(); me.materials.clear(); me.materials.append(tex(sa))
    o = bpy.data.objects.new(n, me); sc.collection.objects.link(o); o.matrix_world = mw @ Matrix.Diagonal((*size, 1))
def cf(c): return Matrix(((c[3], c[4], c[5], c[0]/M), (c[6], c[7], c[8], c[1]/M), (c[9], c[10], c[11], c[2]/M), (0, 0, 0, 1)))
def put(l):
    if l[0][:6] == 'Bamboo' and l[0] not in base:      # 竹は別の模型なので、幹と葉のかたまりで代わりに
        k = l[6]
        if 'take' not in bpy.data.meshes:      # 一つ作って、使い回す
            V, F = [], []
            for a in range(6): V += [(.05*math.cos(a*math.pi/3), .05*math.sin(a*math.pi/3), z) for z in (0, 9)]
            F += [(a*2, (a*2+2) % 12, (a*2+3) % 12, a*2+1) for a in range(6)]
            for i in range(60): a, z, r = i*2.4, 4+(i*37 % 60)/60*5, .25+(i*17 % 10)*.09; x, y = r*math.cos(a), r*math.sin(a); n = len(V); V += [(x, y, z), (x+.5*math.cos(a), y+.5*math.sin(a), z-.25), (x+.25*math.cos(a+.6), y+.25*math.sin(a+.6), z-.05)]; F.append((n, n+1, n+2))
            c = bpy.data.materials.new('take'); c.use_nodes = True; c.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.10, .15, .06, 1); me = bpy.data.meshes.new('take'); me.from_pydata(V, [], F); me.materials.append(c)
        o = bpy.data.objects.new('take', bpy.data.meshes['take']); sc.collection.objects.link(o); o.location = l[1:4]; o.rotation_euler = (math.radians(l[5]), 0, math.radians(l[4])); o.scale = (k, k, k)
        return
    q = Matrix.Translation(Vector(l[1:4])) @ Matrix.Rotation(-math.radians(l[4]) if 0 else math.radians(l[4]), 4, 'Z')
    for n in D['set'].get(l[0], [l[0]]):
        if n in base: b = D['mesh'][n]; k = l[6] if len(l) > 6 else 1; lay(n, q @ Matrix.Translation(Vector(b[1:4])*k), [x*k for x in b[4:7]])
for l in D['list']: put(l)
for w in D['wood']: put([w[0], w[1], w[2], 0, w[3], 0, w[4]])
for p in D['parts']:
    m = C @ cf(p['cf'])
    if p.get('src'): lay(p['src'], m @ C.inverted(), (p['size'][0]/M, p['size'][2]/M, p['size'][1]/M), p.get('sa')); continue
    x, y, z = [q/M/2 for q in p['size']]; V = [(a*x, b*y, c*z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]; F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    if p['class'] == 'WedgePart': V = [(a*x, -y, c*z) for a in (-1, 1) for c in (-1, 1)]+[(a*x, y, z) for a in (-1, 1)]; F = [(0, 1, 4), (2, 5, 3), (0, 2, 3, 1), (1, 3, 5, 4), (0, 4, 5, 2)]
    me = bpy.data.meshes.new('p'); me.from_pydata(V, [], F); o = bpy.data.objects.new('p', me); sc.collection.objects.link(o); o.matrix_world = m
    t = p.get('tex')
    if t:
        n = 'plank' if '133707308018293' in t else 'oka'; uv = me.uv_layers.new(); k = p['tile']/M
        for f in me.polygons:
            ax = max(range(3), key=lambda i: abs(f.normal[i])); a, b = [(2, 1), (0, 2), (0, 1)][ax]
            for li in f.loop_indices: co = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = (co[a]/k, co[b]/k)
        me.materials.append(tex(n))
    else:
        g = bpy.data.materials.new('c'); g.use_nodes = True; g.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*[q**2.2 for q in p['color']], 1); g.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .9; me.materials.append(g)
for q in D.get('lights', []): l = bpy.data.lights.new('p', 'POINT'); l.energy = 260*q[4]; l.color = (1, .55, .25); l.shadow_soft_size = .3; o = bpy.data.objects.new('p', l); o.location = (q[0], q[1], q[2]+.3); sc.collection.objects.link(o)
if os.environ.get('KIRI'):      # 霧。遠いほど、空の色に溶ける（数字は 1 m あたりの濃さ）
    for m in list(mats.values()):
        nt = m.node_tree; ou = next(q for q in nt.nodes if q.type == 'OUTPUT_MATERIAL'); s0 = ou.inputs[0].links[0].from_socket; cd = nt.nodes.new('ShaderNodeCameraData'); mu = nt.nodes.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = -float(os.environ['KIRI']); ex = nt.nodes.new('ShaderNodeMath'); ex.operation = 'EXPONENT'; em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = (.36, .36, .36, 1); mx = nt.nodes.new('ShaderNodeMixShader')
        nt.links.new(cd.outputs['View Distance'], mu.inputs[0]); nt.links.new(mu.outputs[0], ex.inputs[0]); nt.links.new(ex.outputs[0], mx.inputs[0]); nt.links.new(em.outputs[0], mx.inputs[1]); nt.links.new(s0, mx.inputs[2]); nt.links.new(mx.outputs[0], ou.inputs[0])
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.12, .17, .25, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 3
l = bpy.data.lights.new('l', 'SUN'); l.energy = 3; l.color = (.8, .88, 1); lo = bpy.data.objects.new('l', l); lo.rotation_euler = (.9, .3, .5); sc.collection.objects.link(lo)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3; sc.cycles.transparent_max_bounces = 12; sc.view_settings.view_transform = 'Standard'
cd = bpy.data.cameras.new('c'); cd.lens = 24; co = bpy.data.objects.new('c', cd); sc.collection.objects.link(co); sc.camera = co; sc.render.resolution_x, sc.render.resolution_y = 960, 540
for i, q in enumerate(sys.argv[2:]):
    a, b = [Vector([float(v) for v in k.split(',')]) for k in q.split('>')]; co.location = a; co.rotation_euler = (b-a).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f'{sys.argv[1]}{i}.png'; bpy.ops.render.render(write_still=True)
