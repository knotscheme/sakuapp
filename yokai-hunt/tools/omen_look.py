"""お面屋の屋台の下見。ゲームのコード（server/Omen.luau）が置いた並び /tmp/omen.json（OMEN=1 STUB=1 の sim.luau が書く）を、そのまま描く。python tools/omen_look.py 出力.jpg"""
import bpy, json, math, os, sys
from mathutils import Matrix, Vector
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); M = 3.2; C = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); AT = (-5.35, 12.2, 90); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
def mat(n, im=None, col=(.2, .13, .08, 1)):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .85; b.inputs['Base Color'].default_value = col
    if im: x = t.nodes.new('ShaderNodeTexImage'); x.image = bpy.data.images.load(im); t.links.new(x.outputs[0], b.inputs['Base Color']); im.endswith('.png') and t.links.new(x.outputs[1], b.inputs['Alpha'])
    return m
bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/village.glb')
for o in list(bpy.data.objects):
    n = o.name.split('__')[0]
    if n not in ('OmochaPlank', 'OmochaShima'): bpy.data.objects.remove(o); continue
    o.matrix_world = Matrix.Translation((AT[0], AT[1], 0)) @ Matrix.Rotation(math.radians(AT[2]), 4, 'Z') @ o.matrix_world; o.data.materials.clear(); o.data.materials.append(mat(n, f'{R}/art/rbx/plank_color.jpg' if n == 'OmochaPlank' else None, (.5, .25, .16, 1)))
for p in json.load(open('/tmp/omen.json')):
    c = p['cf']; w = C @ Matrix(((c[3], c[4], c[5], c[0]/M), (c[6], c[7], c[8], c[1]/M), (c[9], c[10], c[11], c[2]/M), (0, 0, 0, 1))) @ C.inverted(); s = [q/M for q in p['s']]; s = Vector((s[0], s[2], s[1])); n = p['n']
    if n[:3] == 'kz_':
        a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{R}/art/rbx/{n}.glb'); o = [q for q in set(bpy.data.objects)-a if q.type == 'MESH'][0]; v = [o.matrix_world @ q.co for q in o.data.vertices]; me = o.data; o.parent = None; lo = Vector([min(q[i] for q in v) for i in range(3)]); hi = Vector([max(q[i] for q in v) for i in range(3)])
        for q, k in zip(me.vertices, v): q.co = Vector([(k[i]-(lo[i]+hi[i])/2)/(hi[i]-lo[i]) for i in range(3)])
        me.materials.clear(); me.materials.append(mat(n, f'{R}/art/rbx/kz_ichimegasa_nuno.png' if n.endswith('_nuno') else f'{R}/art/rbx/{n}_color.jpg'))
    else:
        bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; g = p.get('d'); o.data.materials.append(mat('w'))
        if g:      # 絵の面は手前（-y）。お客から見て、左が絵の左
            o.data.materials.append(mat(g, f'{R}/art/rbx/{g.split("@")[1]}_color.jpg')); f = [q for q in o.data.polygons if q.normal.y < -.9][0]; f.material_index = 1
            for l in f.loop_indices: k = o.data.vertices[o.data.loops[l].vertex_index].co; o.data.uv_layers[0].data[l].uv = (k.x+.5, (k.z+.5)*.867)
    o.matrix_world = w @ Matrix.Diagonal((*s, 1))
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .62, .68, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
for p in ((-3.6, 11.6, 2.0), (-3.4, 13.1, 1.9)): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'POINT')); l.data.energy = 32; l.data.color = (1, .86, .7); l.data.shadow_soft_size = .3; l.location = p; sc.collection.objects.link(l)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; c.location = (-2.35, 12.2, 1.62); c.rotation_euler = (Vector((-5.35, 12.2, 1.46))-c.location).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = 34
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = 1000, 750; sc.render.image_settings.file_format = 'JPEG'; sc.render.filepath = sys.argv[1]; bpy.ops.render.render(write_still=True)
