"""確認の 絵。使い方: python3 shot.py フォルダ キャラ 出力.png [pose]"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
d, name, png = sys.argv[1:4]; pose = len(sys.argv) > 4; bpy.ops.wm.open_mainfile(filepath=f'{d}/{name}.blend'); sc = bpy.context.scene
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
PAR = {'Head': 'UpperTorso', 'UpperTorso': 'LowerTorso', 'LowerTorso': None}
for s in ('Right', 'Left'): PAR.update({s + 'UpperArm': 'UpperTorso', s + 'LowerArm': s + 'UpperArm', s + 'Hand': s + 'LowerArm', s + 'UpperLeg': 'LowerTorso', s + 'LowerLeg': s + 'UpperLeg', s + 'Foot': s + 'LowerLeg'})
for s in ('Right', 'Left'): PAR[s + 'Wing'] = 'UpperTorso'
# かまえの かくど（X, Y, Z 度）
P = {'LowerTorso': (-6, 0, 0), 'UpperTorso': (-10, 14, 0), 'Head': (12, -12, 0), 'RightUpperArm': (28, 0, 26), 'RightLowerArm': (72, 0, 0), 'LeftUpperArm': (52, 0, -20), 'LeftLowerArm': (84, 0, 0), 'RightUpperLeg': (-10, 0, 10), 'RightLowerLeg': (-26, 0, 0), 'RightFoot': (20, 0, 0), 'LeftUpperLeg': (42, 0, -10), 'LeftLowerLeg': (-46, 0, 0), 'LeftFoot': (10, 0, 0)} if pose else {'RightUpperArm': (4, 0, 14), 'LeftUpperArm': (4, 0, -14)} if name.rstrip('2') in ('melody', 'papillon', 'mirror', 'bee', 'glass', 'diva') else {}
# 試合の ポーズ（ゲームの 角度そのまま）：FIGHT=stance / claw / claw2。あしは 地面から 見た 角度
RBX = os.environ.get('FIGHT')
if RBX:
    import re
    job = (name[2:] if name.startswith('g_') else name).rstrip('2'); job = {'moon': 'shadow', 'moong': 'shadow'}.get(job, job); G = {}
    if job == 'beast':
        G = dict(stance=dict(RT=(-14, -12, 0), W=(-16, -10, 0), RS=(30, 0, 22), RE=(75, 0, 0), LS=(55, 0, -14), LE=(70, 0, 0), RH=(-18, 0, 0), RK=(-42, 0, 0), LH=(48, 0, 0), LK=(-62, 0, 0)),
            claw=dict(RT=(-26, 34, 0), W=(-28, 44, 8), RS=(58, 0, -16), RE=(4, 0, 0), LS=(-42, 0, -28), LE=(62, 0, 0), RH=(-46, 0, 0), RK=(-12, 0, 0), LH=(62, 0, 0), LK=(-74, 0, 0)),
            claw2=dict(RT=(4, -54, 6), W=(22, -52, -16), RS=(172, 0, 44), RE=(104, 0, 0), LS=(96, 0, -4), LE=(10, 0, 0), RH=(-26, 0, 0), RK=(-92, 0, 0), LH=(62, 0, 0), LK=(-58, 0, 0)))[RBX]
    else:
        T_ = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../src/client/Controllers/PoseTypes.luau')).read(); n_ = [float(x) for x in re.findall(r'-?[\d.]+', re.search(r'\n\t%s = (.*)' % job, T_[T_.index('local STANCE'):]).group(1))]; b_, a_, l_ = n_[:7], n_[7:13], n_[13:17]; hw_ = n_[17:23]
        G = dict(RT=(b_[2], b_[3], 0), W=(b_[4], b_[5], b_[6]), RS=(a_[0], 0, a_[1]), RE=(a_[2], 0, 0), LS=(a_[3], 0, a_[4]), LE=(a_[5], 0, 0), RH=(l_[0], 0, 0), RK=(l_[1], 0, 0), LH=(l_[2], 0, 0), LK=(l_[3], 0, 0))
    hw_ = [-55, 0, 0, 0, 0, 0] if job == 'ice' and RBX != 'stance' else hw_ if job != 'beast' and len(hw_ := globals().get('hw_', [])) == 6 else [0] * 6
    lean = G['RT'][0] + G['W'][0]; P = {'RightHand': tuple(hw_[:3]), 'LeftHand': tuple(hw_[3:]), 'LowerTorso': G['RT'], 'UpperTorso': G['W'], 'Head': (-lean * .85, -(G['RT'][1] + G['W'][1]) * .8, 0)}
    for s_, w_ in (('R', 'Right'), ('L', 'Left')): h_, k_ = G[s_ + 'H'][0], G[s_ + 'K'][0]; P.update({w_ + 'UpperArm': G[s_ + 'S'], w_ + 'LowerArm': G[s_ + 'E'], w_ + 'UpperLeg': (h_ - G['RT'][0], 0, 7 if s_ == 'R' else -7), w_ + 'LowerLeg': (k_, 0, 0), w_ + 'Foot': (max(-50, min(40, -(h_ + k_))), 0, 0)})
if not RBX and not name.startswith('g_'): P = dict(P, RightUpperArm=(6, 0, 9), LeftUpperArm=(6, 0, -9), RightLowerArm=(14, 0, 0), LeftLowerArm=(14, 0, 0)) if __import__('base3').FORM.get(name) and not pose else P
EO = 'ZYX' if RBX else 'YXZ'
# ほそい 体の 女の子：おやがわの 関節・この がわの 関節（Mutation.SLIM と おなじ）
SLIM = {'RightUpperArm': ((.62, .86, 0), (1.46, .82, 0)), 'RightUpperLeg': ((.31, -.95, 0), (.5, -.95, 0))} if name.rstrip('2') in ('melody', 'papillon', 'mirror', 'bee', 'glass', 'diva') else {}
def mat(p):
    if not p: return Matrix()
    j = V(JOINT.get(p.replace('Left', 'Right'), (0, -.8, 0))); j.x *= -1 if p.startswith('Left') else 1
    q = SLIM.get(p.replace('Left', 'Right')); sg = -1 if p.startswith('Left') else 1; j0 = V((q[0][0] * sg, q[0][1], q[0][2])) if q else j; j = V((q[1][0] * sg, q[1][1], q[1][2])) if q else j
    return mat(PAR[p]) @ Matrix.Translation(j0) @ Euler([math.radians(a) for a in P.get(p, (0, 0, 0))], EO).to_matrix().to_4x4() @ Matrix.Translation(-j)
import json
# Mutation.TALL と おなじ 体の わりあい
TALL = {'Head': (.92, .92, .92), 'UpperTorso': (.9, .87, 1.02), 'LowerTorso': (.96, .9, 1), 'UpperArm': (1, .96, 1), 'UpperLeg': (1, 1.22, 1), 'LowerLeg': (1, 1.22, 1)} if name in ('plant',) else {}
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import base3
SHJ, HPJ = .76, .92
if name in base3.FORM: TALL, SHJ, HPJ = base3.FORM[name]
if TALL:
    bare = lambda p: p.replace('Right', '').replace('Left', ''); fm = lambda p: V(TALL.get(bare(p), (1, 1, 1))) if p else V((1, 1, 1)); cen = lambda p: V([(-c if p.startswith('Left') and i == 0 else c) for i, c in enumerate(CENTER[p.replace('Left', 'Right')])]); vm = lambda a, b: V([x * y for x, y in zip(a, b)])
    def mat(p):
        if not p: return Matrix()
        j = V(JOINT.get(p.replace('Left', 'Right'), (0, -.8, 0))); j.x *= -1 if p.startswith('Left') else 1; q = PAR[p]; ja = j.copy(); sg = -1 if p.startswith('Left') else 1; SJ_ = SHJ if isinstance(SHJ, tuple) else (SHJ, 1); ja.x *= SJ_[0] if 'UpperArm' in p else HPJ if 'UpperLeg' in p else 1;
        if 'UpperArm' in p: j.x = sg * SJ_[1]
        a = vm(ja - cen(q), fm(q)) + cen(q) if q else j + V((0, .42, 0)); b = vm(j - cen(p), fm(p)) + cen(p)
        return mat(q) @ Matrix.Translation(a) @ Euler([math.radians(x) for x in P.get(p, (0, 0, 0))], EO).to_matrix().to_4x4() @ Matrix.Translation(-b)
    mat0 = mat; mat = lambda p: mat0(p)
for q in json.load(open(f'{d}/{name}.json'))['pieces']:
    o = bpy.data.objects[q['name']]
    if q['part'].startswith('Planet'): i = int(q['part'][6]); a = i * 2.1; o.matrix_world = Q @ Matrix.Translation((math.cos(a) * 2.2, .3 + (i - 2) * .6, math.sin(a) * 2.2)) @ Q.inverted()
    else: o.matrix_world = Q @ mat(q['part']) @ (Matrix.Translation(cen(q['part'])) @ Matrix.Diagonal((*fm(q['part']), 1)) @ Matrix.Translation(-cen(q['part'])) if TALL else Matrix()) @ Q.inverted()
# 武器を もたせる: ARMS='melodyfx:Spear'（みぎ手）,'mirrorfx:Shield'（ひだり うで）
for w_ in filter(None, os.environ.get('ARMS', '').split(',')):
    fx, pn = w_.split(':'); L_ = [q for q in json.load(open(f'{d}/{fx}.json'))['pieces'] if q['part'] == pn]
    with bpy.data.libraries.load(f'{d}/{fx}.blend') as (A_, B_): B_.objects = [q['name'] for q in L_]
    h = float(os.environ.get('WK', 1.0)); M_ = mat('LeftLowerArm') @ Matrix.Translation((-1.78, -.5, 0)) @ Matrix.Rotation(math.radians(90), 4, 'Y') if 'Shield' in pn else mat('RightHand') @ Matrix.Translation((1.4, -1.24, 0) if pn == 'Spear' and fx == 'icefx' else (1.5, -.95, 0)) @ Matrix.Rotation(math.radians(-90 + float(os.environ.get('WA', 14))), 4, 'X')
    gl_ = bpy.data.materials.get('Glow')
    for o in B_.objects: bpy.context.collection.objects.link(o); o.data.materials[0] = gl_ if o.name.split('.')[0].endswith('_N') and name.endswith('2') else o.data.materials[0]; o.matrix_world = Q @ M_ @ Matrix.Scale(h, 4) @ Q.inverted()
# 見本の アバター（手と 足は 装備に おきかわる）
if name.startswith('g_'):
    goo = name.rstrip('2') == 'g_slime'; m = {}
    def mt(h):
        x = bpy.data.materials.new(h); x.use_nodes = True; x.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*rgb(h), 1); return x
    sk, sh, pn, hr = mt('e8b896'), mt('d8dde6'), mt('3c4a66'), mt('4a2a1a')
    for p, z in SIZE.items():
        for sd in ((1, -1) if p.startswith('Right') else (1,)):
            q = p if sd > 0 else p.replace('Right', 'Left')
            if (name in ('g_duck', 'g_onigiri') and p != 'Head') or 'Hand' in p or 'Foot' in p or (goo and 'Arm' in p) or ((name == 'g_plant' or name in base3.B3) and 'LowerLeg' in p) or ((name.rstrip('2') in ('g_beast', 'g_rock', 'g_plant') or name in base3.B3) and 'LowerArm' in p): continue
            c = V(CENTER[p]); c.x *= sd; bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.data.materials.append(sh if 'Torso' in p or 'UpperArm' in p else pn if 'Leg' in p else sk)
            b = o.modifiers.new('b', 'BEVEL'); b.width = .28 if p == 'Head' else .05; b.segments = 5; bpy.ops.object.shade_smooth()
            for v in o.data.vertices: v.co = V((v.co.x * z[0], v.co.y * z[1], v.co.z * z[2]))
            o.matrix_world = Q @ mat(q) @ Matrix.Translation(c)
    if name not in ('g_duck', 'g_onigiri'): bpy.ops.mesh.primitive_uv_sphere_add(radius=1); o = bpy.context.object; o.data.materials.append(hr); bpy.ops.object.shade_smooth(); o.matrix_world = Q @ mat('Head') @ Matrix.Translation((0, 1.95, .12)) @ Matrix.Diagonal((.64, .36, .6, 1))
    for x in (.2, -.2):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1); o = bpy.context.object; o.data.materials.append(mt('101010')); o.matrix_world = Q @ mat('Head') @ Matrix.Translation((x, 1.62, -.57)) @ Matrix.Diagonal((.06, .11, .03, 1))
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('SPP', 20)); sc.cycles.use_denoising = True; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('THR', 2)); sc.cycles.max_bounces = 3
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.32, .38, .52, 1) if name.rstrip('2') not in ('melody', 'papillon', 'mirror', 'bee', 'glass', 'diva') else (.42, .42, .44, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.1
def sun(rot, e, c):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.color = c; l.angle = .2; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.collection.objects.link(o)
sun((48, 0, 28), 3.2, (1, .97, .9)); sun((60, 0, 200), 2.2, (.6, .8, 1) if name.rstrip('2') not in ('melody', 'papillon', 'mirror', 'bee', 'glass', 'diva') else (1, .95, .92))
sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True
views = [(28, 8), (90, 4), (205, 10)] if not pose else [(38, 7)]; views = eval(os.environ['VIEWS']) if 'VIEWS' in os.environ else views; R = int(os.environ.get('RES', 520))
cam = bpy.data.cameras.new('c'); cam.lens = 70; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co; sc.render.resolution_x = R; sc.render.resolution_y = int(R * 1.12); fs = []
for i, (a, e) in enumerate(views):
    a, e = math.radians(a), math.radians(e); t = V((0, 0, -.25 if not pose else -.1)); t = (Q @ mat('Head') @ V((0, 1.62, 0))) if 'FACE' in os.environ else t; dv = V((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))); co.location = t + dv * float(os.environ.get('DIST', 14.6)); co.rotation_euler = (-dv).to_track_quat('-Z', 'Y').to_euler(); f = f'{png[:-4]}_{i}.png'; sc.render.filepath = f; bpy.ops.render.render(write_still=True); fs.append(f)
