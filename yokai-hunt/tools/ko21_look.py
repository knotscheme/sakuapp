"""学校の小道具を、見本と同じ向きで見る。WORK=… python tools/ko21_look.py 出力の頭 番号…（0〜7）"""
import os, sys, math; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); out, ids = sys.argv[1], [int(a) for a in sys.argv[2:]] or list(range(8)); sys.path.insert(0, R+'/tools'); sys.argv = ['x', '21']
s = open(f'{R}/tools/rbx_stage.py').read(); exec(s[:s.index("exec(open(f'{ROOT}/tools/stage{CH}.py').read())")]); s = open(f'{R}/tools/stage21.py').read(); exec(s[:s.index('# ---------------- 昇降口')])
exec(open(f'{R}/tools/kodougu21.py').read()); print('面', {n: tris([K[q] for q in SETS[n]]) for n in KO21})
sc = bpy.context.scene; [setattr(o, 'hide_render', True) for o in bpy.data.objects if o.type == 'MESH']; [bpy.data.objects.remove(o) for o in list(bpy.data.objects) if o.type in ('LIGHT', 'CAMERA')]
rx = lambda a, b=0, c=0: Matrix.Rotation(math.radians(c), 4, 'Z') @ Matrix.Rotation(math.radians(b), 4, 'Y') @ Matrix.Rotation(math.radians(a), 4, 'X')
SET = [([('TsukueA21', (0, 0, 0), rx(0, 0, 32)), ('IsuA21', (.36, -.42, 0), rx(0, 0, 32))], (.10, -.12, .36), 3.1, 24, 1.32), ([('Shusseki21', (0, 0, 0), rx(0, 0, -24))], (0, 0, .0), .75, 48, .40), ([('Shashin21', (0, 0, 0), rx(0, 0, 18))], (0, .02, .125), .85, 9, .36), ([('Tekane21', (0, 0, 0), rx(0))], (0, 0, .128), .85, 12, .34),
       ([('Mike21', (0, 0, 0), rx(0, 0, 38))], (0, 0, .118), .85, 10, .33), ([('Shinai21', (0, 0, .4), rx(0, -47, 0))], (.12, 0, .53), 2.6, 0, .92), ([('Kaban21', (0, 0, 0), rx(0, 0, -24))], (0, 0, .15), 1.3, 12, .56), ([('GetaS21', (0, 0, 0), rx(0, 0, 28))], (.02, 0, .44), 2.8, 12, 1.24)]
bpy.ops.mesh.primitive_plane_add(size=300); fl_ = bpy.context.object; m = bpy.data.materials.new('w'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.72, .73, .74, 1); fl_.data.materials.append(m)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.86, .88, .9, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .70
l = bpy.data.lights.new('l', 'AREA'); lo = bpy.data.objects.new('l', l); sc.collection.objects.link(lo); c = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', c); sc.collection.objects.link(co); sc.camera = co; c.clip_start = .01; c.sensor_width = 36
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get('SPP', 20)); sc.cycles.use_denoising = False; sc.render.resolution_x, sc.render.resolution_y = 480, 540; sc.view_settings.view_transform = 'Standard'; sc.render.image_settings.file_format = 'JPEG'; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
for i in ids:
    ob = []
    for n, p, r in SET[i][0]:
        for k in SETS[n]: o = K[k]; q = o.copy(); sc.collection.objects.link(q); q.hide_render = False; q.matrix_world = Matrix.Translation(p) @ r; ob.append(q)
    _, at, d, el, wd = SET[i]; e = math.radians(el); co.location = Vector(at)+Vector((0, -d*math.cos(e), d*math.sin(e))); co.rotation_euler = (Vector(at)-co.location).to_track_quat('-Z', 'Y').to_euler(); c.lens = 32*d/wd*.98; c.sensor_fit = 'HORIZONTAL'
    l.size = wd*1.2; l.energy = 34*wd*wd; lo.location = Vector(at)+Vector((-1.1*wd, -1.0*wd, 1.9*wd)); lo.rotation_euler = (Vector(at)-lo.location).to_track_quat('-Z', 'Y').to_euler(); fl_.hide_render = i == 5
    sc.render.filepath = f'{out}{i}.jpg'; bpy.ops.render.render(write_still=True); [bpy.data.objects.remove(q) for q in ob]
