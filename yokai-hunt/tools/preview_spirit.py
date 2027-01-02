"""無双の見え方を、ゲームと同じ間合いとカメラで絵にする。WORK=… python tools/preview_spirit.py 刀 場面(wake|hit|last) 出力.jpg"""
import base64, math, os, re, sys
import bpy, numpy as np
from scipy.spatial.transform import Rotation as Ro
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = f'{R}/art/rbx'; blade, scene, out = sys.argv[1:4]
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
HOT = dict(mumei=(255, 120, 64), shiranagashi=(196, 226, 255), uemura=(214, 14, 28), honeshigure=(255, 86, 30), tsujikaze=(120, 208, 255), yakusoku=(255, 58, 18), nureba=(150, 98, 255), yamaoroshi=(255, 198, 88), mizukagami=(64, 232, 206), yonaki=(174, 240, 48)); DEEP = dict(mumei=(120, 10, 10), shiranagashi=(60, 84, 120), uemura=(30, 0, 6), honeshigure=(90, 18, 6), tsujikaze=(20, 60, 110), yakusoku=(70, 4, 0), nureba=(34, 14, 84), yamaoroshi=(104, 62, 14), mizukagami=(4, 62, 70), yonaki=(44, 58, 8))
lin = lambda c: tuple((v/255)**2.2 for v in c); hot, deep = lin(HOT[blade]), lin(DEEP[blade])
FILL = dict(yakusoku=(16, 4, 5, .22), mumei=(5, 4, 7, .04), shiranagashi=(214, 234, 255, .72), uemura=(20, 2, 5, .25), honeshigure=(16, 4, 5, .3), tsujikaze=(10, 26, 42, .3), nureba=(14, 9, 28, .28), yamaoroshi=(26, 18, 8, .24), mizukagami=(8, 46, 48, .3), yonaki=(20, 14, 30, .22))[blade]
def clip(who, n):
    d = f'{R}/rbx/src/shared/Motion/{who}/'; t = open(d+'init.luau').read(); N = re.findall(r'"(\w+)"', t.split('rest')[0]); rest = np.array([[float(x) for x in v.split(',')] for v in re.findall(r'\{(-?[\d.e-]+,-?[\d.e-]+,-?[\d.e-]+)\}', t)][:len(N)])
    s = open(d+n+'.luau').read(); m = int(re.search(r'n = (\d+)', s)[1]); a = np.frombuffer(base64.b64decode(re.search(r'data = "([^"]+)"', s)[1]), '<i2').reshape(m, -1, 7).astype(float); return N, rest, a[..., :3]/4000, a[..., 3:]/32767
def mat(who, name, spirit, see):
    m = bpy.data.materials.new(who); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .8
    f = next((f'{A}/{who}{k}_color.{e}' for k in (('_weapon',) if 'Weapon' in name or 'Saya' in name else ('_hand',) if 'Hand' in name else ('',))+('',) for e in ('jpg', 'png') if os.path.exists(f'{A}/{who}{k}_color.{e}')), None)
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f); nt.links.new(t.outputs[0], b.inputs['Base Color'])
    if spirit:      # Highlight：全体に濃い色、縁に光る線
        mx = nt.nodes.new('ShaderNodeMixRGB'); mx.inputs[0].default_value = 1-FILL[3]; mx.inputs[2].default_value = (*lin(FILL[:3]), 1); nt.links.new(t.outputs[0], mx.inputs[1]); nt.links.new(mx.outputs[0], b.inputs['Base Color'])
        l = nt.nodes.new('ShaderNodeLayerWeight'); l.inputs[0].default_value = .30; p = nt.nodes.new('ShaderNodeMath'); p.operation = 'POWER'; p.inputs[1].default_value = 7.; nt.links.new(l.outputs['Facing'], p.inputs[0]); q = nt.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY'; q.inputs[1].default_value = 6.; nt.links.new(p.outputs[0], q.inputs[0]); b.inputs['Emission Color'].default_value = (*hot, 1); nt.links.new(q.outputs[0], b.inputs['Emission Strength'])
        b.inputs['Alpha'].default_value = see
    return m
def put(who, n, t, pos, yaw, spirit=False, hide=(), see=1., size=1.):      # pos: 右, 上, 後ろ(m)
    N, rest, P, Q = clip(who, n); f = min(len(P)-1, int(t*30)) if t >= 0 else 0; P, M = P[f], Ro.from_quat(Q[f]).as_matrix(); I = {k: i for i, k in enumerate(N)}
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}/{who}.glb'); new = [o for o in bpy.data.objects if o not in old]
    for o in new:
        if o.type != 'MESH' or not o.vertex_groups or o.name.startswith('Icosphere') or any(o.name.startswith(h) for h in hide): o.hide_render = True; continue
        V = np.array([o.matrix_world @ v.co for v in o.data.vertices]); V = np.stack([-V[:, 0], V[:, 2], V[:, 1]], 1); X = np.zeros_like(V); T = np.zeros(len(V)); g = {g.index: g.name for g in o.vertex_groups}
        for i, v in enumerate(o.data.vertices):
            for e in v.groups:
                k = I.get(g[e.group])
                if k is not None: X[i] += e.weight*(M[k]@(V[i]-rest[k])+P[k]); T[i] += e.weight
        X /= np.maximum(T, 1e-6)[:, None]; X *= size; c, s = math.cos(yaw), math.sin(yaw); X = np.stack([X[:, 0]*c+X[:, 2]*s, X[:, 1], -X[:, 0]*s+X[:, 2]*c], 1)+np.array(pos)
        o.parent = None; o.modifiers.clear(); o.matrix_world.identity()
        for v, x in zip(o.data.vertices, X): v.co = (-x[0], x[2], x[1])
        o.data.materials.clear(); o.data.materials.append(mat(who, o.name, spirit, see)); [setattr(p, 'use_smooth', True) for p in o.data.polygons]
    return P, M, I
def card(img, off, size, pos, rot, col, k=1., a=1., face=True):      # 効果の板。色×絵、光る
    me = bpy.data.meshes.new('c'); me.from_pydata([(-.5, 0, -.5), (.5, 0, -.5), (.5, 0, .5), (-.5, 0, .5)], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(); im = bpy.data.images.load(f'{A}/ui/{img}.png', check_existing=True); w, h = im.size; x0, y0, x1, y1 = off[0]/w, 1-(off[1]+off[3])/h, (off[0]+off[2])/w, 1-off[1]/h
    for i, q in enumerate(((x0, y0), (x1, y0), (x1, y1), (x0, y1))): uv.data[i].uv = q
    o = bpy.data.objects.new('c', me); sc.collection.objects.link(o); o.scale = (size[0], 1, size[1]); o.location = (-pos[0], pos[2], pos[1]); o.rotation_euler = rot
    m = bpy.data.materials.new('c'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; t = nt.nodes.new('ShaderNodeTexImage'); t.image = im; mu = nt.nodes.new('ShaderNodeMixRGB'); mu.blend_type = 'MULTIPLY'; mu.inputs[0].default_value = 1; mu.inputs[2].default_value = (*col, 1); nt.links.new(t.outputs[0], mu.inputs[1]); nt.links.new(mu.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = k; b.inputs['Base Color'].default_value = (0, 0, 0, 1); mm = nt.nodes.new('ShaderNodeMath'); mm.operation = 'MULTIPLY'; mm.inputs[1].default_value = a; nt.links.new(t.outputs[1], mm.inputs[0]); nt.links.new(mm.outputs[0], b.inputs['Alpha']); me.materials.append(m); return o
exec(open(f'{R}/tools/preview_spirit_scenes.py').read())
