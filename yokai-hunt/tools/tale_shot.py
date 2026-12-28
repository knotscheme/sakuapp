"""「物語」の挿絵の元になる一枚を、ゲームと同じ舞台・人の模型で撮る。人には、その場面のための姿勢を付ける。
WORK=… KITS=舞台の表(json) python tools/tale_shot.py 名前 [--fast] → WORK/tale_<名前>.png と深さ .npy"""
import os, sys, json, math, random, numpy as np
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); ROOT = os.path.dirname(D); W_ = os.environ['WORK']; FAST = '--fast' in sys.argv; name = sys.argv[1]; sys.argv = ['x', 'hero']
import bpy, cv2
from mathutils import Matrix, Vector
A = np.array; bpy.ops.wm.read_factory_settings(use_empty=True); COL = bpy.context.collection; MT = {}; KIT = {}
def link(o): COL.objects.link(o); return o
def mat(k, color=None, glow=None, rough=.85):
    if k in MT: return MT[k]
    m = bpy.data.materials.new(k); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; MT[k] = m
    if glow: b.inputs['Emission Color'].default_value = (*glow[:3], 1); b.inputs['Emission Strength'].default_value = glow[3]; b.inputs['Base Color'].default_value = (*glow[:3], 1); return m
    if color is not None and not isinstance(color, str): b.inputs['Base Color'].default_value = (*color, 1); return m
    for f in ([color] if color else [f'{ROOT}/art/rbx/{k}_color.png', f'{ROOT}/art/rbx/{k}_color.jpg']):
        if os.path.exists(f):
            t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f); nt.links.new(t.outputs[0], b.inputs['Base Color'])
            if f.endswith('.png') and not color: nt.links.new(t.outputs[1], b.inputs['Alpha'])
            break
    return m
def kit(f):
    bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/rbx/{f}.glb')
    for o in list(bpy.context.selected_objects):
        if o.type == 'MESH' and '__' in o.name:
            n, k = o.name.split('__'); k = k.split('.')[0]; o.data.materials.clear(); o.data.materials.append(mat('glow', glow=(1, .45, .14, 1.6)) if k == 'glow' else mat('glowr', glow=(1, .10, .03, 2.2)) if k == 'glowr' else mat(k)); KIT[n] = o.data
        bpy.data.objects.remove(o)
def lay(f, near=None, skip=()):
    t = json.load(open(f'{os.environ["KITS"]}/{f}.json'))
    for n, x, y, z, yw, tl, s in t['list']:
        if n in skip or near and n[:4] not in ('Land', 'Peak') and math.hypot(x-near[0], y-near[1]) > near[2]: continue
        for k in (t.get('set') or {}).get(n) or [n]: place(k, x, y, z, yw, tl, s)
def place(k, x, y, z, yw=0, tl=0, s=1):
    if k not in KIT: return
    o = link(bpy.data.objects.new(k, KIT[k])); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(tl), 4, 'X') @ Matrix.Scale(s, 4); return o
def solid(V, F, U, img, key, at, face, rough=.85):
    me = bpy.data.meshes.new('f'); me.from_pydata(V.tolist(), [], F.tolist()); ul = me.uv_layers.new(); ul.data.foreach_set('uv', U[F.ravel()].astype(np.float32).ravel()); p = f'{W_}/_{key}_{name}.png'; cv2.imwrite(p, np.clip(img, 0, 255).astype(np.uint8)); me.materials.append(mat(key, p, rough=rough)); me.shade_smooth(); o = link(bpy.data.objects.new('f', me)); o.location = at; o.rotation_euler = (0, 0, math.atan2(face[0], -face[1])); return o
def man(n, at, face, pose=None, clip='idle', u=0., flip=True, s=1.):
    """姿勢 pose は、いつもの構えからの差（mob_motion と同じ書き方）"""
    import preview_mob as pm, mob_motion as mm; P, _, F, U, Wt, tex, *_ = pm.load(n); H = pm.CFG_H(n)
    if pose is None: V = pm.posed(n, clip, int(u*(len(pm.load(n)[7][clip+'_R'])-1)))[0]
    else:
        if n not in mm.SPEC: from ch2_motion import SPEC2; mm.SPEC.update(SPEC2)
        M = mm.Mob(n); q = mm.tracks(mm.SPEC[n]()[0], .5, {k: [(0, v)] for k, v in pose.items()}); R, T = M.bake(q, False, wind=0); J = pm.load(n)[8]; V = np.zeros_like(P)
        for b in range(len(J)): k = Wt[:, b] > 0; V[k] += Wt[k, b, None]*((P[k]-J[b]) @ R[8][b].T+T[8][b])
    U = U.copy(); U[:, 1] = U[:, 1]; return solid(V*H*s, F, U, tex, n, at, face)
def hero(at, face, clip='down', sec=None, roll=0):
    if os.environ.get('NOHERO'): return      # 舞台だけを撮る
    f = f'{W_}/tale_hero_{clip}_{sec}.npz'; os.path.exists(f) or hero_bake(f, clip, sec); z = np.load(f); a = solid(z['V'], z['F'], z['U'], z['tex'], 'hero', at, face); C, X, WF = z['C'], z['X'], z['WF']; me = bpy.data.meshes.new('w'); me.from_pydata(X.tolist(), [], WF.tolist()); c = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT')
    return blade(a, me, c, C, X, at)
def hero_bake(f, clip, sec):      # 全部の動きを組むのに2分ほどかかるので、使う姿をまとめて作っておく
    g = dict(__name__='pv', __file__=f'{D}/preview_anim.py'); exec(compile(open(f'{D}/preview_anim.py', encoding='utf-8').read().split("if __name__ == '__main__':")[0], 'pv', 'exec'), g); st = g['hero'](); from motion import nz, ik, SHEATHED; R = g['R']
    def save(q, f):
        V, _, X, _ = g['pose_mesh'](q); PX = g['PX']; U = g['U'].copy(); U[:, 0] *= .5; np.savez(f, V=V/PX, F=g['F'], U=U, tex=g['tex'], C=g['WC'], X=X/PX, WF=g['WF'])
    import copy
    for c, t in (('guard', .5), ('idle', 1.), ('walk', .2)):
        q = st[c][0]; g['SHOW']['hero'] = [(c, 1)]; o = g['reel'](st); save(o[min(len(o)-1, int(t*30))][0], f'{W_}/tale_hero_{c}_{t}.npz')
    q = copy.deepcopy(st['down'][0][int(2.3*30)]); q.update(SHEATHED, lw=0.); q['curl2'] = 10.; q['grip'], q['dir'], _ = R.sword(q); De, P = R.solve(q); fw = q['Rh'] @ A([0, -1., 0]); fw[2] = 0; fw = nz(fw); sd = np.cross(A([0, 0, 1.]), fw)      # 倒れていた所から、手をついて身を起こす
    for k, sg, a, b, h in (('R', -1, 150, 95, 26), ('L', 1, 60, 60, 200)):
        s0 = P['UpperArm'+k]; tg = A([*(P['Hips'][:2]+fw[:2]*(a+60)+sd[:2]*sg*b), h]); E, W = ik(s0, tg, *R.len['UpperArm'+k], De['Chest'] @ A([sg*.6, .5, -.2])); q['u'+k], q['a'+k] = nz(E-s0), nz(W-E)
    S = [copy.deepcopy(q) for _ in range(20)]; R.bake(S, sig=1.3); from motion import simulate; g['drape'](g['Body']('hero'), S); save(S[-1], f'{W_}/tale_hero_fallen_1.0.npz'); print('姿', {k: v.round() for k, v in R.solve(S[-1])[1].items() if k in ('HandR', 'HandL', 'Hips', 'ForearmR')})
def blade(a, me, c, C, X, at):
    c.data.foreach_set('color', np.c_[(np.clip(C[:, 2::-1], 0, 255)/255)**2.2 if C.max() > 2 else C[:, 2::-1], np.ones(len(C))].astype(np.float32).ravel()) if len(C) == len(X) else None; m = bpy.data.materials.new('w'); m.use_nodes = True; k = m.node_tree.nodes.new('ShaderNodeVertexColor'); k.layer_name = 'c'; m.node_tree.links.new(k.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs['Base Color']); me.materials.append(m); o = link(bpy.data.objects.new('w', me)); o.location = at; o.rotation_euler = a.rotation_euler; return a
def lamp(at, color, e, size=.12, kind='POINT', to=None, spot=None):
    l = bpy.data.lights.new('l', kind); l.energy = e; l.color = color; o = link(bpy.data.objects.new('l', l)); o.location = at
    if kind == 'AREA': l.size = size
    else: l.shadow_soft_size = size
    if spot: l.spot_size = math.radians(spot); l.spot_blend = .35
    if to is not None: o.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    return o
def prim(kind, m, loc, scale, rot=(0, 0, 0), **k):
    getattr(bpy.ops.mesh, f'primitive_{kind}_add')(location=loc, rotation=rot, **k); o = bpy.context.view_layer.objects.active; o.scale = scale; o.data.materials.append(m)
    if kind != 'cube': bpy.ops.object.shade_smooth()
    return o
def turn(prof, m, at, n=40):      # 回して作る器。prof: (半径, 高さ)
    V = [(r*math.cos(6.28318*i/n), r*math.sin(6.28318*i/n), z) for r, z in prof for i in range(n)]; F = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(len(prof)-1) for i in range(n)]; me = bpy.data.meshes.new('t'); me.from_pydata(V, [], F); me.materials.append(m); me.shade_smooth(); o = link(bpy.data.objects.new('t', me)); o.location = at; return o
def lantern(at, e=60, s=1.):      # 手提げの提灯
    turn([(.02, -.16*s), (.07*s, -.16*s), (.105*s, -.10*s), (.12*s, 0), (.105*s, .10*s), (.07*s, .16*s), (.02, .16*s)], mat('paper', glow=(1, .52, .20, 3.2)), at); w = mat('dark', (.02, .015, .012)); turn([(.075*s, .15*s), (.075*s, .19*s), (.0, .19*s)], w, at); turn([(.0, -.19*s), (.075*s, -.19*s), (.075*s, -.15*s)], w, at); lamp(at, (1, .60, .30), e, .10)
def bowls(at, yaw=0, rice=True, s=1.):      # 脚の付いた膳と、椀
    r = mat('urushi', (.16, .018, .012), rough=.35); k = mat('kuro', (.02, .014, .012), rough=.4); x, y, z = at; c, q = math.cos(yaw), math.sin(yaw); T = lambda a, b, h: (x+(a*c-b*q)*s, y+(a*q+b*c)*s, z+h*s); R = (0, 0, yaw)
    prim('cube', r, T(0, 0, .15), (.19*s, .19*s, .008*s), R)
    for a, b, u, v in ((0, .185, .19, .008), (0, -.185, .19, .008), (.185, 0, .008, .19), (-.185, 0, .008, .19)): prim('cube', r, T(a, b, .165), (u*s, v*s, .016*s), R)
    for a in (-.15, .15):
        for b in (-.15, .15): prim('cube', r, T(a, b, .07), (.016*s, .016*s, .075*s), R)
    B = [(.028, 0), (.034, .012), (.055, .022), (.066, .05), (.070, .072), (.064, .072), (.056, .045), (.0, .030)]
    for a, b, f in ((-.08, -.06, .9), (.08, -.06, .55)):
        turn([(p*s, h*s) for p, h in B], k if f < .6 else r, T(a, b, .16))
        if f > .6 and rice: prim('uv_sphere', mat('rice', (.50, .48, .42)), T(a, b, .215), (.050*s, .050*s, .026*s), segments=24, ring_count=12)
    prim('cube', k, T(0, -.155, .172), (.11*s, .003*s, .003*s), R); prim('cube', k, T(0, -.145, .172), (.11*s, .003*s, .003*s), R)
def dango(at, yaw=0, n=3, s=1.):
    x, y, z = at; turn([(0, .006), (.10*s, .006), (.13*s, .022), (.135*s, .022), (.105*s, 0), (0, 0)], mat('sara', (.30, .28, .24), rough=.45), at); m = mat('mochi', (.66, .60, .50), rough=.5); w = mat('kushi', (.38, .25, .12))
    for i in range(n):
        b = (i-(n-1)/2)*.055*s; c, q = math.cos(yaw), math.sin(yaw)
        for j in range(3): a = (j-1)*.045*s; prim('uv_sphere', m, (x+a*c-b*q, y+a*q+b*c, z+.042*s), (.0235*s, .0235*s, .0215*s), segments=28, ring_count=14)
        a = .055*s; prim('cylinder', w, (x+a*c-b*q, y+a*q+b*c, z+.042*s), (.0022*s, .0022*s, .105*s), (math.pi/2, 0, yaw+math.pi/2), vertices=8, radius=1, depth=2)
def floor(x, y, top=60):      # その場所の地面の高さ
    bpy.context.view_layer.update(); r = bpy.context.scene.ray_cast(bpy.context.evaluated_depsgraph_get(), Vector((x, y, top)), Vector((0, 0, -1))); return r[1].z if r[0] else 0
def shoot(cam, to, fov, world=(.10, .12, .13), size=(1152, 922), roll=0., ex=0.):
    s = bpy.context.scene; c = link(bpy.data.objects.new('c', bpy.data.cameras.new('c'))); c.location = cam; c.rotation_euler = ((Vector(to)-Vector(cam)).to_track_quat('-Z', 'Y') @ __import__('mathutils').Quaternion((0, 0, 1), math.radians(roll))).to_euler(); c.data.angle = math.radians(fov); c.data.clip_start = .02; s.camera = c; w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (*world, 1)
    s.render.engine = 'CYCLES'; s.cycles.samples = 10 if FAST else 48; s.cycles.use_denoising = True; s.cycles.max_bounces = 4; s.cycles.transparent_max_bounces = 16; s.render.resolution_x, s.render.resolution_y = size; s.render.resolution_percentage = 45 if FAST else 100; s.view_settings.view_transform = 'AgX'; s.view_settings.exposure = ex; s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('CPU', 2)); s.render.filepath = f'{W_}/tale_{name}.png'
    bpy.context.view_layer.use_pass_z = True; s.use_nodes = True; f = f'{W_}/taled_{name}'
    try:
        t = s.node_tree; r = t.nodes.new('CompositorNodeRLayers'); o = t.nodes.new('CompositorNodeOutputFile'); o.base_path = W_; o.format.file_format = 'OPEN_EXR'; o.format.color_depth = '32'; o.file_slots[0].path = f'taled_{name}_'; t.links.new(r.outputs['Depth'], o.inputs[0]); m = t.nodes.new('CompositorNodeComposite'); t.links.new(r.outputs['Image'], m.inputs[0])
    except Exception as e: print('深さなし', e)
    bpy.ops.render.render(write_still=True)
exec(open(f'{D}/tale_scenes.py', encoding='utf-8').read()); SCENE[name]()
