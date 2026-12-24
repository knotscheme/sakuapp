"""ボスの 顔アイコン（すけた 背景の PNG）。使い方: python3 face.py フォルダ キャラ 出力.png"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
d, name, png = sys.argv[1:4]; bpy.ops.wm.open_mainfile(filepath=f'{d}/{name}.blend'); sc = bpy.context.scene
Z, W = {'bastion': (1.55, 3.4), 'tesla': (1.75, 3.6), 'tempest': (1.6, 3.2), 'rotwood': (1.9, 4.0), 'scrapking': (1.65, 2.9), 'meltdown': (1.6, 3.4), 'rapidzero': (1.55, 2.6), 'mistral': (1.6, 3.6), 'astral': (1.8, 3.5), 'eclipse': (1.9, 3.7), 'nullomega': (1.75, 3.4), 'timebell': (1.95, 3.1), 'tsuchigumo': (1.7, 3.2), 'kyubi': (1.75, 3.5)}.get(name, (1.6, 2.5))
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.render.threads_mode = 'FIXED'; sc.render.threads = 1; sc.cycles.max_bounces = 3
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .7, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.6
def sun(rot, e, c):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; l.angle = .2; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.collection.objects.link(o)
sun((48, 0, 28), 4.2, (1, .97, .9)); sun((60, 0, 200), 3, (.6, .8, 1))
sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 256
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = W; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co
a, e = math.radians(24), math.radians(5); dv = V((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))); co.location = V((0, 0, Z)) + dv * 12; co.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = png; bpy.ops.render.render(write_still=True)
