# rbx/src/client/Spirit.luau と同じ数字で、三つの場面を並べる
E = {'yakusoku': 'yakusoku_1'}; rng = np.random.default_rng(3); up = Ro.identity
SEQ = dict(yakusoku=('yakusoku_1', .62, 'yakusoku_2', .78), mumei=('slash1', .40, 'slash3', .55), shiranagashi=('shiranagashi_1', .34, 'shiranagashi_4', .5), uemura=('uemura_1', .47, 'uemura_3', .6), honeshigure=('honeshigure_1', .42, 'honeshigure_3', .66), tsujikaze=('tsujikaze_1', .40, 'tsujikaze_3', .62), nureba=('nureba_1', .27, 'nureba_5', .48), yamaoroshi=('yamaoroshi_2', .38, 'yamaoroshi_3', .66), mizukagami=('mizukagami_3', .30, 'mizukagami_4', .42), yonaki=('yonaki_2', .33, 'yonaki_4', .55))[blade]
WAKE = dict(mumei=('heavy', .42, .95), shiranagashi=('shiranagashi_4', 0, .75), uemura=('uemura_3', .02, .95), honeshigure=('honeshigure_3', .05, .95), tsujikaze=('tsujikaze_3', 0, .92), yakusoku=('yakusoku_2', .10, 1)).get(blade, (SEQ[2], .1, .6))
NEW = blade in ('nureba', 'yamaoroshi', 'mizukagami', 'yonaki')
ougi = scene.startswith('ougi'); trial = scene == 'trial' or ougi; T_ = 2 if scene in ('last', 'trial', 'ougi', 'ougi0') else 0; h = (WAKE[0], WAKE[1]+.52*WAKE[2]) if scene == 'wake' else (SEQ[T_], SEQ[T_+1]); h = {'ougi': h, 'ougi0': (h[0], max(0, h[1]-.3))}.get(scene, h); HP = put('hero', *h, (0, 0, 2.3 if ougi else 0), 0, hide=('M_Weapon', 'M_Saya') if NEW else ()); foe = (0, 0, -2.6)
last_ = scene in ('last', 'trial'); cs, sn = math.cos, math.sin; last = scene in ('last', 'trial', 'ougi', 'ougi0'); sm = []; J = lambda r, q: r[0][r[2][q]]
if ougi:        # Spirit.giant と同じ立ち位置：一撃が相手（原点）に落ちる
    who, act, ht, k, bone, tip, deg = dict(yakusoku=('oni', 'slam', 1.36, 2.3, 'Weapon', 2.25, 180), mumei=('hero', 'slash3', .58, 3.3, 'Weapon', .6, 180), shiranagashi=('katashiro', 'attack', .65, 3., 'HandR', 0, 180), uemura=('gaki', 'leap', .94, 3.9, 'Head', 0, 180), honeshigure=('karakasa', 'spin', .9, 2.8, 'Hips', 0, 180), tsujikaze=('kamaitachi', 'slash', .70, 2.7, 'SickleR', .4, 249), nureba=('karasu', 'dive', 1.71, 4., 'Head', 0, 180), yamaoroshi=('tengu', 'dive', .98, 2.1, 'Hips', 0, 180), mizukagami=('gama', 'slam', 1.47, 1.9, 'Hips', 0, 180), yonaki=('ushioni', 'pounce', 1.25, 1.75, 'Head', 0, 180))[blade]
    N, _, P, Q = clip(who, act); f = int(ht*30); I = {n: i for i, n in enumerate(N)}; w_ = (P[f][I[bone]]+Ro.from_quat(Q[f][I[bone]]).as_matrix()@np.array([0, tip, 0]))*k; a = math.radians(deg); c_, s_ = math.cos(a), math.sin(a)
    pos = -np.array([w_[0]*c_+w_[2]*s_, 0, -w_[0]*s_+w_[2]*c_]); r = put(who, act, ht-(.36 if scene == 'ougi0' else 0), pos, a, True, size=k); R_ = lambda v: np.array([v[0]*c_+v[2]*s_, v[1], -v[0]*s_+v[2]*c_]); sm = [(R_(np.array(J(r, 'Hips'))*k)+pos, 3.)]
    HD = r[0][r[2]['Head' if 'Head' in r[2] else 'Hips']], r[1][r[2]['Head' if 'Head' in r[2] else 'Hips']]; EY = [R_((HD[0]+HD[1]@np.array((sg*.052, .085, -.135)))*k)+pos for sg in (-1, 1)]
elif NEW:      # 控えの妖怪。打つ時は、そこから踏み込んで当たる所まで
    sz = dict(yamaoroshi=.82, yonaki=.60).get(blade, 1.); on = scene != 'wake'; Z = {'nureba': (('karasu', 'dive', 1.71, 'idle', (-1.7, 0, .1), (-1.1, 0, -2.4)), ('karasu', 'dive', 1.62, 'idle', (1.7, 0, .1), (1.1, 0, -2.2))), 'yamaoroshi': (('tengu', 'storm', 1.76 if last_ else .66, 'fly', (-1.9, -1.05, .1), (-1.6, -1.05, -.4)),), 'mizukagami': (('kappa', 'ram', 1.30, 'idle', (-1.45, 0, -.35), (-.95, 0, -1.6)), ('kappa', 'ram', 1.24, 'idle', (1.45, 0, -.35), (.95, 0, -1.5))), 'yonaki': (('ushioni', 'pounce' if last_ else 'gore', 1.25 if last_ else .81, 'idle', (-1.95, 0, .35), (-1.4, 0, -2.0 if last_ else -.6)),)}[blade]
    for i, (who, act, ht, idle, hm, to) in enumerate(Z): go = on and (last_ or i == 0); pos = np.array(to if go else hm); r = put(who, act if go else idle, ht if go else .5, pos, 0, True, size=sz); sm.append((np.array(J(r, 'Hips'))*sz+pos, 1.3))
elif blade == 'yakusoku':
    if scene == 'wake': pos = (.35, 0, 2.5); r = put('oni', 'roar', .87, pos, 0, True)
    else: a = ('slam', 1.29, .4, .9) if last else ('sweep', 1.16, .5, .35); pos = (-1.75+a[3], 0, -.2-a[2]); r = put('oni', a[0], a[1], pos, 0, True)
    sm = [(np.array(J(r, 'Hips'))+pos, 2.6)]; HD = r[0][r[2]['Head']]+pos, r[1][r[2]['Head']]; EY = [HD[0]+HD[1]@np.array((sg*.052, .085, -.135)) for sg in (-1, 1)]
elif blade == 'mumei':
    for i, s in ((1, -1.5), (2, 1.5)): pos = (s, 0, .7 if scene == 'wake' else -.3); r = put('hero', 'guard' if scene == 'wake' else h[0], .5 if scene == 'wake' else h[1]-.07*i, pos, 0, True); sm.append((np.array(J(r, 'Hips'))+pos, 1.))
elif blade in ('shiranagashi', 'tsujikaze'):
    kama = blade == 'tsujikaze'; who, act, idle, ht = ('kamaitachi', 'slash', 'run', .70) if kama else ('katashiro', 'attack', 'idle', .65)
    for i in (1, 2, 3):
        t = .8; a = (-t*3.4 if kama else t*1.5)+i*2*math.pi/3; hm = np.array((cs(a)*2.4, 0, sn(a)*1.0-1.5)) if kama else np.array((cs(a)*1.9, .35, sn(a)*.7-.35+1.5*(scene == 'wake'))); on = scene != 'wake' and (last or i == 1); pos = hm*[0, 1, 0]+[(i-2)*1.5*last, 0, -2.6+.5*(i-1)*last] if on and kama else hm-[0, 0, 2.3] if on else hm; yaw = 0 if not kama or on else -a+math.pi
        r = put(who, act if on else idle, ht if on else .4*i, pos, yaw, True); sm.append((np.array(J(r, 'Hips'))+pos, .8))
elif blade == 'uemura':
    for i in (1, 2, 3, 4):
        hx, hz = (i % 2*2-1)*(1. if i > 2 else 1.9), .55 if i > 2 else -.25; pos = (hx, .6, hz+1.0) if scene == 'wake' else (hx-np.sign(hx)*.5, 0, hz-2.3); r = put('gaki', 'leap', .70 if scene == 'wake' else .74+.03*i, pos, 0, True); sm.append((np.array(J(r, 'Hips'))+pos, .9))
else: pos = (-1.35, .75, .35) if scene == 'wake' else (-1., .8, -2.55); r = put('karakasa', 'spin', .3 if scene == 'wake' else .9, pos, 0, True); sm = [(np.array(J(r, 'Hips'))+pos, .9)]
# 背景：霧の竹と地面
def flat(c, n, col): m = bpy.data.materials.new(n); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*col, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; c.data.materials.append(m)
bpy.ops.mesh.primitive_plane_add(size=60); g = bpy.context.object; flat(g, 'g', (.045, .045, .04)); t = g.data.materials[0].node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{A}/ground_color.jpg'); g.data.materials[0].node_tree.links.new(t.outputs[0], g.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'])
for l in g.data.uv_layers[0].data: l.uv = (l.uv[0]*21, l.uv[1]*21)
for k in range(46):
    a = rng.uniform(0, 6.28); d = rng.uniform(6.5, 15); bpy.ops.mesh.primitive_cylinder_add(radius=.055, depth=12, location=(d*cs(a), d*sn(a), 5.9), rotation=(rng.normal(0, .03), rng.normal(0, .03), 0), vertices=10); flat(bpy.context.object, 'b', (.07, .10, .07))
import mathutils
for m in bpy.data.materials:
    if m.name[0] in 'gb' and m.name[:2] not in ('ga',):
        nt = m.node_tree; o_ = nt.nodes['Material Output']; b_ = nt.nodes['Principled BSDF']; cd = nt.nodes.new('ShaderNodeCameraData'); mr = nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value, mr.inputs[2].default_value = 3.5, 13; em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = (.30, .36, .37, 1); em.inputs[1].default_value = .55; mi = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(cd.outputs['View Distance'], mr.inputs[0]); nt.links.new(mr.outputs[0], mi.inputs[0]); nt.links.new(b_.outputs[0], mi.inputs[1]); nt.links.new(em.outputs[0], mi.inputs[2]); nt.links.new(mi.outputs[0], o_.inputs[0])
if trial:
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}/dummy.glb')
    for o in set(bpy.data.objects)-old:
        if o.type != 'MESH': continue
        n = o.name.split('__')[1].split('.')[0]; m = bpy.data.materials.new('g_'+n) if False else bpy.data.materials.new('d_'+n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .95; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{A}/{n}_color.jpg'); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color']); o.data.materials.clear(); o.data.materials.append(m); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, math.pi); o.location = (0, 0 if ougi else 1.8, 0)
    for x, z in ((-2.7, -3.3), (2.9, -3.7)):
        bpy.ops.mesh.primitive_cylinder_add(radius=.17, depth=.5, location=(-x, -z, .3)); m = bpy.data.materials.new('l'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .5, .2, 1); b.inputs['Emission Strength'].default_value = 5; bpy.context.object.data.materials.append(m)
        d = bpy.data.lights.new('l', 'POINT'); d.energy, d.color, d.shadow_soft_size = 90, (1, .55, .25), .2; o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = (-x, -z+.3, .6)
wake = scene == 'wake'; V3 = mathutils.Vector
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; M_ = 3.2
eye, look, fv = ((1.35/M_, (2.8+1.9-.2)/M_, -4.8/M_), (-.9/M_, 4.7/M_, 0), 46) if wake else ((1.9/M_, (4.9+1.2)/M_+.25, 11/M_), (.2, .95, -4), 72)
if trial: eye, look, fv = ((math.sin(.75)*5.2, 1.75, -1.8+1.35+math.cos(.75)*5.2), (-.1, 1.02, -.8), 60)
if ougi: eye, look, fv = ((math.sin(1.2)*5.6, 1.87, math.cos(1.2)*5.6), (0, .93+.6, 0), 80)
w = lambda p: V3((-p[0], p[2], p[1])); cam.location = w(eye); cam.rotation_euler = (w(look)-w(eye)).to_track_quat('-Z', 'Y').to_euler(); cam.data.sensor_fit = 'VERTICAL'; cam.data.angle = math.radians(fv)
face = cam.rotation_euler.copy(); face.x -= math.pi/2
ink = dict(yakusoku=(8, 4, 4), mumei=(9, 8, 11), shiranagashi=(120, 132, 142), uemura=(6, 4, 5), honeshigure=(44, 14, 8), tsujikaze=(14, 28, 40), nureba=(10, 8, 18), yamaoroshi=(38, 30, 18), mizukagami=(8, 52, 56), yonaki=(18, 14, 26))[blade]
if NEW:
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}/sw_{blade}.glb'); m = bpy.data.materials.new('sw'); m.use_nodes = True; nt = m.node_tree
    for k, i in (('color', 'Base Color'), ('rough', 'Roughness'), ('metal', 'Metallic')): q = nt.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(f'{A}/sw_{blade}_{k}.png'); q.image.colorspace_settings.name = 'sRGB' if k == 'color' else 'Non-Color'; nt.links.new(q.outputs[0], nt.nodes['Principled BSDF'].inputs[i])
    for o in set(bpy.data.objects)-old:
        if o.type != 'MESH': continue
        if o.name.startswith('Hilt'): o.hide_render = True; continue
        k = HP[2]['Saya' if o.name.startswith('Sheath') else 'Weapon']; V = np.array([v.co for v in o.data.vertices]); X = np.stack([-V[:, 0], V[:, 2], V[:, 1]], 1)@HP[1][k].T+HP[0][k]+[0, 0, 2.3 if ougi else 0]; o.parent = None; o.matrix_world = mathutils.Matrix.Identity(4); o.data.materials.clear(); o.data.materials.append(m)
        for v, x in zip(o.data.vertices, X): v.co = (-x[0], x[2], x[1])
    CO = lin(dict(nureba=(236, 228, 255), yamaoroshi=(255, 246, 222), mizukagami=(248, 255, 254), yonaki=(244, 255, 200))[blade]); FA = cam.rotation_euler.to_matrix()
    def stroke(c, tilt, r_, w_, back, k=1.):      # Fx.slash と同じ大きさ・重ね方
        W = r_*2.1/3.2; tall = W*.5*min(.95, max(.45, .42+w_*.09)); a = math.radians(tilt); R3 = FA @ mathutils.Euler((0, 0, a)).to_matrix() @ mathutils.Euler((-math.pi/2, 0, 0)).to_matrix(); up = FA @ V3((-math.sin(a), math.cos(a), 0)); c3 = V3((-c[0], c[2], c[1]))+up*(tall*.35-tall*.5+0)
        toward = (cam.location-c3).normalized()
        for i, (y0, col, al, kk, zz) in enumerate(((512, lin(ink), .88, 1., 1.), (0, hot, .75, 1.05, 3.), (0, CO, .6, 1., 4.))):
            q = c3+toward*(.02*i); card('fx_sl_'+blade, (1024 if back else 0, y0, -1024 if back else 1024, 512), (W*kk, tall*kk*1.0), (-q[0], q[2], q[1]), R3.to_euler(), col, zz*k if i else 1., al)
    T = dict(nureba=((-28, 5.8, 1.9, 1), (5, 8.6, 2.8, 1)), yamaoroshi=((6, 8.2, 4., 0), (84, 9., 4.6, 1)), mizukagami=((26, 6.4, 2.6, 0), (26, 6.4, 2.6, 0)), yonaki=((42, 6.4, 3.2, 0), (80, 8., 4.2, 1)))[blade][1 if last else 0]
    if scene != 'wake': stroke((0, 1.1, 1.2 if ougi else -.6), T[0], T[1]*(1.7 if ougi else 1.25), T[2]*1.2, T[3])
    if blade == 'nureba':
        for i in range(16): f = rng.integers(0, 16); q = np.array([rng.normal(0, 1.7), rng.uniform(.9, 3.2), -1.5+rng.normal(0, 1.2)]); z = rng.uniform(.7, 1.4); l = rng.random() < .5; card('fx_crow', (f % 4*256+(256 if l else 0), f//4*256, -256 if l else 256, 256), (z, z), q, face, lin((15, 12, 22)), 1., 1.)
        for i in range(34): q = np.array([rng.normal(0, 1.3), rng.uniform(.1, 2.6), -1.4+rng.normal(0, 1.1)]); z = rng.uniform(.28, .46); g_ = face.copy(); R3 = FA @ mathutils.Euler((0, 0, rng.uniform(0, 6.28))).to_matrix() @ mathutils.Euler((-math.pi/2, 0, 0)).to_matrix(); card('p_feather', (0, 0, 256, 256), (z, z), q, R3.to_euler(), lin((58, 50, 84)), 1., 1.)
for p, s in sm:      # 足元の墨の煙と、火の粉
    for i in range(int(16*s+6)): q = np.array([p[0], 0, p[2]])+[rng.normal(0, .42*s**.7), abs(rng.normal(0, .30*s**.6)), rng.normal(0, .3*s**.7)]; z = rng.uniform(.7, 1.4)*s**.4; k = 256; f = rng.integers(0, 16); card('p_smoke', (f % 4*k, f//4*k, k, k), (z, z), q, face, lin(ink), 1., .42)
    for i in range(int(16*s)): q = np.array(p)+rng.normal(0, .7*s**.5, 3)*[1, 1.1, 1]+[0, .5, 0]; z = rng.uniform(.03, .08); card('p_spark', (0, 0, *bpy.data.images.load(f'{A}/ui/p_spark.png', check_existing=True).size), (z, z*1.8), q, face, hot, 14)
if blade == 'yakusoku':
    for e in EY: bpy.ops.mesh.primitive_uv_sphere_add(radius=.027, location=(-e[0], e[2], e[1])); m = bpy.data.materials.new('e'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .32, .06, 1); b.inputs['Emission Strength'].default_value = 40; bpy.context.object.data.materials.append(m)
def L(p, e, c, s=1.): d = bpy.data.lights.new('l', 'AREA'); d.energy, d.color, d.size = e, c, s; o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = w(p); o.rotation_euler = (V3((0, 0, 1))-o.location).to_track_quat('-Z', 'Y').to_euler()
L((-3, 8, 5 if not wake else -5), 900, (.8, .92, 1), 6); L((4, 5, -5), 300, (.7, .85, 1), 4)
for p, s in sm: d = bpy.data.lights.new('l', 'POINT'); d.energy, d.color, d.shadow_soft_size = 60*s*(.35 if blade == 'honeshigure' else 1), hot, .3; o = bpy.data.objects.new('l', d); sc.collection.objects.link(o); o.location = w(p)
W_ = bpy.data.worlds.new('w'); sc.world = W_; W_.use_nodes = True; W_.node_tree.nodes['Background'].inputs[0].default_value = (.30, .36, .37, 1); W_.node_tree.nodes['Background'].inputs[1].default_value = .55
bpy.context.view_layer.use_pass_mist = True; W_.mist_settings.start, W_.mist_settings.depth = 4, 13
sc.render.engine = 'CYCLES'; sc.cycles.samples = 28; sc.cycles.use_denoising = True; sc.cycles.transparent_max_bounces = 40; sc.render.resolution_x, sc.render.resolution_y = 960, 540; sc.view_settings.view_transform = 'AgX'
sc.use_nodes = True if hasattr(sc, 'node_tree') else False; sc.render.filepath = out; sc.render.image_settings.file_format = 'JPEG'; bpy.ops.render.render(write_still=True)
