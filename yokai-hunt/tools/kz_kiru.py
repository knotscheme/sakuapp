"""おように飾りを着けた姿の下見。着け方は KIRU（ゲームでも同じ表を使う）：頭の骨の元からの (x, y, z) m・向き（度：縦の軸・横の軸・前後の軸）・大きさ。
python tools/kz_kiru.py 出力の頭 名,名…"""
import bpy, math, os, sys, cv2, numpy as np
from mathutils import Vector, Euler
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = R+'/art/rbx/'
HEAD = Vector((0, .026, 1.451))      # 頭の骨。glb では手前が -y
KIRU = {'tsubaki': ((-.104, -.038, 1.600), (-58, 0, 8), 1.0), 'bekko': ((-.046, .110, 1.590), (203, 13, -16), 1.0), 'kitsunemen': ((0, -.040, 1.556), (0, 0, 0), 1.10),
        'ichimegasa': ((0, .008, 1.602), (0, -5, 0), 1.0), 'nekozukin': ((0, .0, 1.578), (0, 0, 0), .95), 'daruma': ((0, .004, 1.645), (0, 0, 0), 1.12)}
KAKUSU = {k: ('HairB', 'HairF1') for k in ('nekozukin', 'daruma', 'ichimegasa')}      # 被り物は、長い髪を中へしまう（利用者の決まり）。前髪だけ残す
def mat(n, im, al=0., rough=.8):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = .2; x = t.nodes.new('ShaderNodeTexImage'); x.image = bpy.data.images.load(im); t.links.new(x.outputs[0], b.inputs['Base Color'])
    if al: q = t.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY'; q.inputs[1].default_value = al; t.links.new(x.outputs[1], q.inputs[0]); t.links.new(q.outputs[0], b.inputs['Alpha'])
    return m
if __name__ == '__main__':
    out, names = sys.argv[1], sys.argv[2].split(','); [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; bpy.ops.import_scene.gltf(filepath=A+'yoko.glb'); sc = bpy.context.scene; ms = dict(Body=mat('b', A+'yoko_color.jpg'), Extra=mat('e', A+'yoko_extra_color.jpg'), Face=mat('f', A+'yoko_face_color.jpg'), Hair=mat('h', A+'yoko_hair_color.png', 1., .5))
    for o in list(bpy.data.objects):
        if o.type != 'MESH': continue
        k = next((k for k in ms if 'M_'+k in o.name), None)
        if not k: bpy.data.objects.remove(o); continue
        o.data.materials.clear(); o.data.materials.append(ms[k])
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.72, .74, .78, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7; l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 1.6; l.data.angle = .3; sc.collection.objects.link(l)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 8; sc.cycles.max_bounces = 3; sc.cycles.transparent_max_bounces = 48; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 400, 480; c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'
    for n in names:
        p, r, k = KIRU[n]; add = []
        for x in ('', '_nuno') if n == 'ichimegasa' else ('',):
            b = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}kz_{n}{x}.glb'); o = (set(bpy.data.objects)-b).pop(); o.rotation_mode = 'XYZ'; o.location = p; o.rotation_euler = (Euler((0, 0, math.radians(r[0]))).to_matrix() @ Euler((math.radians(r[1]), 0, 0)).to_matrix() @ Euler((0, math.radians(r[2]), 0)).to_matrix()).to_euler(); o.scale = (k,)*3; o.data.materials.clear(); o.data.materials.append(mat(n, f'{A}kz_{n}'+('_nuno.png' if x else '_color.jpg'), .72 if x else 0)); add.append(o)
        for o in bpy.data.objects: o.hide_render = any(q in o.name for q in KAKUSU.get(n, ()))
        I = []
        for i, a in enumerate((0, -40, -90, 180)):
            a = math.radians(a); d = Vector((math.sin(a), -math.cos(a), .06)).normalized(); C = Vector((0, 0, dict(ichimegasa=1.45, daruma=1.60, nekozukin=1.53, bekko=1.52, kitsunemen=1.52).get(n, 1.50))); c.location = C+d*3; c.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); c.data.ortho_scale = dict(ichimegasa=.66, daruma=.66).get(n, .56); l.rotation_euler = (d+Vector((-.5*math.cos(a), -.5*math.sin(a), .8))).to_track_quat('Z', 'Y').to_euler(); sc.render.filepath = f'{out}_{n}.png'; bpy.ops.render.render(write_still=True); I.append(cv2.imread(sc.render.filepath))
        cv2.imwrite(f'{out}_{n}.jpg', np.hstack(I)); [bpy.data.objects.remove(o) for o in add]
