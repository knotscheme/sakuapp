"""確認の 絵。使い方: python3 shot.py フォルダ キャラ 出力.png [pose]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
d, name, png = sys.argv[1:4]; pose = len(sys.argv) > 4; bpy.ops.wm.open_mainfile(filepath=f'{d}/{name}.blend'); sc = bpy.context.scene
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
PAR = {'Head': 'UpperTorso', 'UpperTorso': 'LowerTorso', 'LowerTorso': None}
for s in ('Right', 'Left'): PAR.update({s + 'UpperArm': 'UpperTorso', s + 'LowerArm': s + 'UpperArm', s + 'Hand': s + 'LowerArm', s + 'UpperLeg': 'LowerTorso', s + 'LowerLeg': s + 'UpperLeg', s + 'Foot': s + 'LowerLeg'})
# かまえの かくど（X, Y, Z 度）
P = {'LowerTorso': (-6, 0, 0), 'UpperTorso': (-10, 14, 0), 'Head': (12, -12, 0), 'RightUpperArm': (28, 0, 26), 'RightLowerArm': (72, 0, 0), 'LeftUpperArm': (52, 0, -20), 'LeftLowerArm': (84, 0, 0), 'RightUpperLeg': (-10, 0, 10), 'RightLowerLeg': (-26, 0, 0), 'RightFoot': (20, 0, 0), 'LeftUpperLeg': (42, 0, -10), 'LeftLowerLeg': (-46, 0, 0), 'LeftFoot': (10, 0, 0)} if pose else {}
def mat(p):
    if not p: return Matrix()
    j = V(JOINT.get(p.replace('Left', 'Right'), (0, -.8, 0))); j.x *= -1 if p.startswith('Left') else 1
    return mat(PAR[p]) @ Matrix.Translation(j) @ Euler([math.radians(a) for a in P.get(p, (0, 0, 0))], 'YXZ').to_matrix().to_4x4() @ Matrix.Translation(-j)
import json
for q in json.load(open(f'{d}/{name}.json'))['pieces']:
    o = bpy.data.objects[q['name']]
    if q['part'].startswith('Planet'): i = int(q['part'][6]); a = i * 2.1; o.matrix_world = Q @ Matrix.Translation((math.cos(a) * 2.2, .3 + (i - 2) * .6, math.sin(a) * 2.2)) @ Q.inverted()
    else: o.matrix_world = Q @ mat(q['part']) @ Q.inverted()
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('SPP', 20)); sc.cycles.use_denoising = True; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('THR', 2)); sc.cycles.max_bounces = 3
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.32, .38, .52, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.1
def sun(rot, e, c):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; l.angle = .2; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.collection.objects.link(o)
sun((48, 0, 28), 3.2, (1, .97, .9)); sun((60, 0, 200), 2.2, (.6, .8, 1))
sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
views = [(28, 8), (90, 4), (205, 10)] if not pose else [(38, 7)]; R = int(os.environ.get('RES', 520))
cam = bpy.data.cameras.new('c'); cam.lens = 70; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co; sc.render.resolution_x = R; sc.render.resolution_y = int(R * 1.12); fs = []
for i, (a, e) in enumerate(views):
    a, e = math.radians(a), math.radians(e); t = V((0, 0, -.25 if not pose else -.1)); dv = V((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))); co.location = t + dv * 14.6; co.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler(); f = f'{png[:-4]}_{i}.png'; sc.render.filepath = f; bpy.ops.render.render(write_still=True); fs.append(f)
