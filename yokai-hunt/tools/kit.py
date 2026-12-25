"""モデル制作の共通部品。Blender の Python モジュール(bpy)で動く。単位は m、Z が上。"""
import math, os
import bpy, numpy as np
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh(name, verts, faces, uvs=None, mat=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    if uvs:
        lay = me.uv_layers.new(name='UVMap')
        i = 0
        for f in uvs:
            for uv in f:
                lay.data[i].uv = uv
                i += 1
    me.validate()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    if mat:
        me.materials.append(mat)
    me.shade_smooth() if smooth else me.shade_flat()
    return o


def sweep(name, rings, mat=None, cap=True, closed=True, smooth=True):
    """同じ点数の輪を順につないで筒にする。UVは u=周、v=長さ。"""
    n, m = len(rings[0]), len(rings)
    verts = [p for r in rings for p in r]
    faces, uvs = [], []
    for j in range(m - 1):
        for i in range(n if closed else n - 1):
            k = (i + 1) % n
            faces.append((j*n+i, j*n+k, (j+1)*n+k, (j+1)*n+i))
            uvs.append([(i/n, j/(m-1)), ((i+1)/n, j/(m-1)), ((i+1)/n, (j+1)/(m-1)), (i/n, (j+1)/(m-1))])
    if cap:
        faces.append(tuple(reversed(range(n))))
        uvs.append([(.5, 0)]*n)
        faces.append(tuple((m-1)*n+i for i in range(n)))
        uvs.append([(.5, 1)]*n)
    return mesh(name, verts, faces, uvs, mat, smooth)


def image(name, arr, data=False):
    """arr: (高さ, 幅, 3)、0〜1、下の行が先頭"""
    h, w = arr.shape[:2]
    im = bpy.data.images.new(name, w, h, alpha=False, is_data=data)
    px = np.ones((h, w, 4), np.float32)
    px[..., :3] = arr
    im.pixels.foreach_set(px.ravel())
    im.pack()
    return im


def pbr(name, color=(.5, .5, .5), metal=0., rough=.5, color_img=None, rough_img=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    for im, slot in ((color_img, 'Base Color'), (rough_img, 'Roughness')):
        if im:
            t = nt.nodes.new('ShaderNodeTexImage')
            t.image = im
            nt.links.new(t.outputs[0], b.inputs[slot])
    return m


def bevel(o, w=.01, seg=2):
    d = o.modifiers.new('bevel', 'BEVEL')
    d.width, d.segments, d.limit_method = w, seg, 'ANGLE'
    d.harden_normals = True
    return o


def tris(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    n = 0
    for o in objs:
        if o.type == 'MESH':
            me = o.evaluated_get(dg).to_mesh()
            me.calc_loop_triangles()
            n += len(me.loop_triangles)
    return n


def light(kind, loc, target, energy, color=(1, 1, 1), size=1.):
    d = bpy.data.lights.new('L', kind)
    d.energy, d.color = energy, color
    if kind == 'AREA':
        d.size = size
    o = bpy.data.objects.new('L', d)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(o)
    return o


def render(path, cam, target, lens=50, size=(1280, 720), spp=48, world=(.01, .012, .02), fstop=None):
    s = bpy.context.scene
    c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
    bpy.context.collection.objects.link(c)
    c.location = cam
    c.rotation_euler = (Vector(target) - Vector(cam)).to_track_quat('-Z', 'Y').to_euler()
    c.data.lens = lens
    s.camera = c
    w = s.world or bpy.data.worlds.new('W')
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (*world, 1)
    s.render.engine = 'CYCLES'
    s.cycles.samples = spp
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - Medium High Contrast'
    s.render.resolution_x, s.render.resolution_y = size
    s.render.image_settings.file_format = 'JPEG'
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)


def export(objs, path):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_apply=True)
