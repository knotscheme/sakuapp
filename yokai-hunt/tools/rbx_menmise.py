"""お面屋の屋台の並べ方。骨組みと日除けは玩具の屋台、品は、およう用の飾り（kz_*）と名無し用の札の柄（men_gara.py の11枚）を、そのまま使う。
並べ方は NARABE（ゲームでも同じ表を使う）。向き：x 横、y 奥（お客は -y）、z 高さ。python tools/rbx_menmise.py 柄の置き場 出力.jpg"""
import bpy, math, os, sys, cv2, numpy as np
from mathutils import Vector
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GARA = ('heno', 'hyottoko', 'kitsune', 'ume', 'oni', 'nemui', 'mike', 'hitotsume', 'tsuki', 'ryu', 'jibun')
FUDA = [(g, x, .40, z) for g, (x, z) in zip(GARA, [(x, z) for z in (2.08, 1.775) for x in (-1.06, -.84, -.62, .62, .84, 1.06)])]      # 札の上の真ん中
NARABE = [('kitsunemen', -.19, .37, 1.80, 0, 1.12), ('kitsunemen', .19, .37, 1.80, 0, 1.12), ('tsubaki', 1.06, .395, 1.69, 0, 1.25),      # 名, x, y, z（模型の元の点）, 向き, 大きさ
          ('daruma', .92, -.10, 1.030, 14, .98), ('ichimegasa', .33, -.02, 1.345, 0, .92), ('nekozukin', -.30, -.06, 1.145, -10, .92), ('tsubaki', -.80, -.13, 1.055, 6, 1.2), ('bekko', -1.05, -.13, 1.03, -6, 1.25)]
def mat(n, im=None, col=(.2, .13, .08, 1), al=False):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .8; b.inputs['Base Color'].default_value = col
    if im is not None:
        x = t.nodes.new('ShaderNodeTexImage'); x.image = im; t.links.new(x.outputs[0], b.inputs['Base Color'])
        if al: q = t.nodes.new('ShaderNodeMath'); q.operation = 'MULTIPLY'; q.inputs[1].default_value = .7; t.links.new(x.outputs[1], q.inputs[0]); t.links.new(q.outputs[0], b.inputs['Alpha'])
    return m
if __name__ == '__main__':
    gd, out = sys.argv[1:3]; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; sc = bpy.context.scene; put = sc.collection.objects.link
    bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/village.glb'); q = np.ones((4, 64, 4), np.float32); q[:, :, :3] = np.where((np.arange(64)//8 % 2 == 0)[None, :, None], np.array([148, 84, 52])/255, np.array([186, 172, 146])/255); sh = bpy.data.images.new('sh', 64, 4); sh.pixels = q.ravel(); ki = bpy.data.images.load(f'{R}/art/rbx/plank_color.jpg')
    for p in list(bpy.data.objects):
        n = p.name.split('__')[0]
        if n not in ('OmochaPlank', 'OmochaShima'): bpy.data.objects.remove(p); continue
        p.data.materials.clear(); p.data.materials.append(mat(n, sh if n == 'OmochaShima' else ki))
    wd = mat('wd', None, (.10, .055, .03, 1)); tk = mat('tk', None, (.32, .22, .10, 1))
    def bar(a, b, r, m): a, b = Vector(a), Vector(b); bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=r, depth=(b-a).length, location=(a+b)/2); o = bpy.context.object; o.rotation_euler = (b-a).to_track_quat('Z', 'Y').to_euler(); o.data.materials.append(m)
    for z in (1.50, 1.80, 2.12): bar((-1.2, .43, z), (1.2, .43, z), .010, tk)
    for x in (-1.17, -.95, -.73, -.40, 0, .40, .73, .95, 1.17): bar((x, .44, 1.45), (x, .44, 2.36), .009, tk)
    bar((.33, -.02, .82), (.33, -.02, 1.46), .016, wd); bar((-.30, -.06, .82), (-.30, -.06, 1.26), .05, wd)      # 笠と頭巾の台
    bpy.ops.mesh.primitive_cube_add(size=1, location=(-.93, -.04, .99)); o = bpy.context.object; o.scale = (.50, .025, .34); o.rotation_euler = (-.12, 0, 0); o.data.materials.append(wd)      # 髪飾りを掛ける板
    for n, x, y, z, a, k in NARABE:
        for sfx in ('', '_nuno') if n == 'ichimegasa' else ('',):
            b = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/kz_{n}{sfx}.glb')
            for o in set(bpy.data.objects)-b: o.rotation_mode = 'XYZ'; o.location = (x, y, z); o.rotation_euler = (0, 0, math.radians(a)); o.scale = (k,)*3; o.data.materials.clear(); o.data.materials.append(mat(n, bpy.data.images.load(f'{R}/art/rbx/kz_{n}'+('_nuno.png' if sfx else '_color.jpg')), al=bool(sfx)))
    for g, x, y, z in FUDA:
        V = [(x+(i/6-.5)*.19, y-.008*math.sin(i*1.1+x*9)*(j/8), z-j/8*.27) for j in range(9) for i in range(7)]; F = [(j*7+i, (j+1)*7+i, (j+1)*7+i+1, j*7+i+1) for j in range(8) for i in range(6)]; me = bpy.data.meshes.new('f'); me.from_pydata(V, [], F); uv = me.uv_layers.new()
        for l in me.loops: j, i = divmod(l.vertex_index, 7); uv.data[l.index].uv = (i/6, 1-j/8)
        me.shade_smooth(); me.materials.append(mat(g, bpy.data.images.load(f'{gd}/{g}.png'))); put(bpy.data.objects.new('f', me)); bar((x-.105, y, z), (x+.105, y, z), .006, wd)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.60, .62, .68, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    for p, e in (((-.6, -1.7, 2.0), 32), ((.9, -1.9, 1.9), 32), ((0, -.5, 2.05), 8)): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'POINT')); l.data.energy = e; l.data.color = (1, .86, .70); l.data.shadow_soft_size = .3; l.location = p; put(l)
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 20; sc.cycles.transparent_max_bounces = 16; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1200, 900; c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); put(c); sc.camera = c; I = []
    for i, (a, b, f) in enumerate((((.0, -3.0, 1.62), (0, 0, 1.46), 34),)): c.location = a; c.rotation_euler = (Vector(b)-Vector(a)).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = f; sc.render.filepath = f'{out[:-4]}_{i}.png'; bpy.ops.render.render(write_still=True); I.append(cv2.imread(sc.render.filepath))
    cv2.imwrite(out, np.vstack(I))
