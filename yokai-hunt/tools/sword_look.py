"""刀を設計図と同じ向きで並べて見る。python tools/sword_look.py 名 図 → $WORK/lk_図.png
図：side=抜き身と納めた姿（設計図と同じ配置） tsuba=鍔の正面 naname=斜め uchi=鞘の背から"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
from mathutils import Matrix, Vector
A = f'{ROOT}/art/rbx'; n, V = sys.argv[1:3]; u = .001 if n == 'meigen' else .0013; WK = os.environ['WORK']
reset(); bpy.ops.import_scene.gltf(filepath=f'{A}/sw_{n}.glb'); m = bpy.data.materials.new('w'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
for k, i in (('color', 'Base Color'), ('rough', 'Roughness'), ('metal', 'Metallic'), ('normal', None), ('glow', 'Emission Strength')):
    f = f'{A}/sw_{n}_{k}.png'
    if not os.path.exists(f): continue
    q = t.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(f); q.image.colorspace_settings.name = 'sRGB' if k == 'color' else 'Non-Color'
    if k == 'color': t.links.new(q.outputs[0], b.inputs['Emission Color'])
    if i: t.links.new(q.outputs[0], b.inputs[i])
    else: nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(q.outputs[0], nm.inputs['Color']); t.links.new(nm.outputs[0], b.inputs['Normal'])
O = {o.name: o for o in bpy.data.objects if o.type == 'MESH'}
# 制作の座標 (x=刃の側, y=厚み, z=切先) → 画面 (右=切先, 下=刃)
B = Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (-1, 0, 0, 0), (0, 0, 0, 1)))
def put(o, x, z, R=Matrix()):
    for e in (e for k, e in O.items() if o is O['Blade'] and k not in ('Blade', 'Hilt', 'Sheath')): put(e, x, z, R)      # 動く部品は、刃と一緒に置く
    o.data.materials.clear(); o.data.materials.append(m); o.matrix_world = Matrix.Translation((x, 0, z)) @ R @ B
def dup(o): c = o.copy(); bpy.context.collection.objects.link(c); return c
cx, cz = (672*u, -378*u) if n == 'meigen' else (512*u, -288*u); AY = dict(namidaame=196, kaminari=191, naraku=194, ieji=191, meigen=251, jusanya=217, yugane=217, mukaebi=224).get(n, 183); X0 = dict(namidaame=346, kaminari=327, naraku=330, ieji=345, meigen=430, jusanya=342, mukaebi=325).get(n, 335); place = lambda o, dy, R=Matrix(): put(o, X0*u-cx, -(AY+dy)*u-cz, R)
if V == 'side':
    b2 = dup(O['Blade']); DY = dict(namidaame=248, kaminari=262, naraku=253, ieji=254, meigen=323.5, jusanya=209, yugane=221, mukaebi=154).get(n, 242); place(O['Blade'], 0)
    if 'Hilt' in O and n in ('yugane', 'namidaame', 'kaminari', 'naraku', 'ieji'): b2.hide_render = True; b2 = O['Hilt']      # 納めた姿は、刃を隠した写しで見る
    place(b2, DY); place(O['Sheath'], DY); sc, at, W, H = (1344*u, (0, 0), 1344, 756) if n == 'meigen' else (1024*u, (0, 0), 1024, 576)
elif V == 'tsuba': O['Sheath'].hide_render = True; put(O['Blade'], 0, 0, Matrix.Rotation(math.radians(-90), 4, 'Z')); sc, at, W, H = .32, (0, 0), 640, 640
elif V == 'naname':
    R = Matrix.Rotation(math.radians(-48), 4, 'Z'); b2 = O['Hilt'] if n in ('namidaame', 'kaminari', 'naraku', 'ieji') else dup(O['Blade']); put(O['Blade'], -.18, .19, R); put(b2, -.18, -.19, R); put(O['Sheath'], -.18, -.19, R); sc, at, W, H = 1.02, (0, 0), 1024, 740
elif V == 'tome': b2 = O['Blade']; place(b2, 242); place(O['Sheath'], 242); sc, at, W, H = 330*u, ((655-512)*u, -(425-288)*u), 1200, 560      # 鞘の寄り
elif V == 'yori': place(O['Blade'], 0); O['Sheath'].hide_render = True; sc, at, W, H = 420*u, ((780-512)*u, -(205-288)*u), 1500, 560      # 刃の先の半分の寄り
elif V == 'uchi': R = Matrix.Rotation(math.radians(62), 4, 'X'); b2 = dup(O['Blade']); s2 = dup(O['Sheath']); put(O['Blade'], -.33, .22, R); put(b2, -.33, 0, R); put(O['Sheath'], -.33, 0, R); put(s2, -.33, -.22, R); sc, at, W, H = 1.33, (0, 0), 1024, 576
light('AREA', (-.3, -1.4, 1.5), (0, 0, 0), 42, (1, .97, .93), 1.6); light('AREA', (.5, -2.4, -.3), (0, 0, 0), 30, (.9, .95, 1), 2.4); light('AREA', (.5, 1.0, 1.0), (0, 0, 0), 26, (.75, .86, 1), .8)
for o in bpy.data.objects:      # 使わない写しは、映さない
    if o.type == 'MESH' and (m.name not in [x.name for x in o.data.materials if x] or V == 'naname' and o.name == 'Hilt' and b2 is not o or V == 'tsuba' and o.name == 'Hilt'): o.hide_render = True
s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 20; s.cycles.use_denoising = True; w_ = bpy.data.worlds.new('w'); s.world = w_; w_.use_nodes = True; w_.node_tree.nodes['Background'].inputs[0].default_value = (.045, .06, .075, 1); s.view_settings.view_transform = 'Standard'
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.rotation_euler = (math.pi/2, 0, 0); c.location = (at[0], -3, at[1]); c.data.ortho_scale = sc; s.render.resolution_x, s.render.resolution_y = W, H; s.render.filepath = f'{WK}/lk_{V}.png'; bpy.ops.render.render(write_still=True)
