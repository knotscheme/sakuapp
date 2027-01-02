"""伝説の四本の、一覧用の絵。上が抜いた姿、下が納めた姿（どちらも設計図の向き）。動く部品（太鼓・羽・岩・車輪…）は、抜いた刀の側に付く。
python tools/shin_pic.py 刀  … 模型は作業場（WORK/shinpic）に作り直すので、送った glb には触らない"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); n = sys.argv[1]; spp = int(os.environ.get('SPP', 40)); sys.argv = ['x']
import bpy, cv2, numpy as np, swords, shin_swords
R = swords.A; A = swords.A = os.environ['WORK']+'/shinpic'; os.makedirs(A, exist_ok=True)
for f in os.listdir(R):
    if f.startswith('hero') and not os.path.exists(f'{A}/{f}'): os.symlink(f'{R}/{f}', f'{A}/{f}')
setattr(swords, n, getattr(shin_swords, n)); O = swords.out(n); PI = math.pi
old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{A}/sw_{n}.glb')
new = [o for o in bpy.data.objects if o not in old]; hilt = next(o for o in new if o.name.startswith('Hilt')); [bpy.data.objects.remove(o) for o in new if o != hilt]
YAW = dict(kaminari=-26).get(n, swords.YAW); UP, DN, SC, CX = dict(kaminari=(.175, -.150, 1.90, .03)).get(n, (.165, -.165, 1.90, .03)); O['Hilt'] = hilt
m = bpy.data.materials.new('w'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; I = {}
for k in ('color', 'rough', 'metal', 'normal', 'glow'):
    q = I[k] = t.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(f'{A}/sw_{n}_{k}.png'); q.image.colorspace_settings.name = 'sRGB' if k == 'color' else 'Non-Color'
for k, i in (('color', 'Base Color'), ('rough', 'Roughness'), ('metal', 'Metallic'), ('color', 'Emission Color'), ('glow', 'Emission Strength')): t.links.new(I[k].outputs[0], b.inputs[i])
if n == 'namidaame': mu = t.nodes.new('ShaderNodeMath'); mu.operation = 'MULTIPLY'; mu.inputs[1].default_value = .30; t.links.new(I['glow'].outputs[0], mu.inputs[0]); t.links.new(mu.outputs[0], b.inputs['Emission Strength'])      # 花びらは、白くとばさない
nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(I['normal'].outputs[0], nm.inputs['Color']); t.links.new(nm.outputs[0], b.inputs['Normal'])
for k, o in O.items():
    o.parent = None; o.data.materials.clear(); o.data.materials.append(m); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, math.radians(94), math.radians(YAW)); o.location = (-.22, 0, DN if k in ('Sheath', 'Hilt') else UP)
L = swords.light; L('AREA', (0, -1.0, 1.4), (0, 0, 0), 17, (1, .95, .88), 1.4); L('AREA', (-.9, -.9, -.3), (-.2, 0, 0), 5, (.8, .88, 1) if n == 'kaminari' else (1, .62, .36), .6); L('AREA', (.2, -2.4, -.5), (0, 0, 0), 15, (.86, .93, 1), 1.6); L('AREA', (.8, .9, .8), (0, 0, 0), 34, (.7, .85, 1), .8)
s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = spp; s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background'].inputs[0]; bg.default_value = (.10, .11, .12, 1)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = SC; c.rotation_euler = (PI/2, 0, 0); c.location = (CX, -2, 0); s.render.resolution_x, s.render.resolution_y = 1000, 400
fn = f'{A}/pic_{n}.png'; s.render.filepath = fn; bpy.ops.render.render(write_still=True)
for o in bpy.data.objects:      # 光る所だけを、もう一度。にじみを作る
    if o.type == 'LIGHT': o.hide_render = True
bg.default_value = (0, 0, 0, 1); s.cycles.samples = 12; s.render.filepath = f'{A}/glow_{n}.png'; bpy.ops.render.render(write_still=True)
a = cv2.imread(fn, -1).astype(np.float32)/255; g = cv2.imread(f'{A}/glow_{n}.png', -1).astype(np.float32)/255; g = g[..., :3]*g[..., 3:]
rgb = np.clip(a[..., :3]**.74*1.12, 0, 1); al = a[..., 3]; HOT = dict(kaminari=(1., .48, .55), naraku=(1., .62, .12), namidaame=(.16, .10, 1.), ieji=(.16, .5, 1.))[n]      # BGR
l = g.max(-1); bl = np.clip(cv2.GaussianBlur(l, (0, 0), 2.2)*1.0+cv2.GaussianBlur(l, (0, 0), 7)*1.1, 0, .85); col = np.array(HOT, np.float32)
ao = 1-(1-al)*(1-bl*.8); pre = rgb*al[..., None]; pre = 1-(1-pre)*(1-bl[..., None]*col*.75); out = np.clip(pre/np.maximum(ao, 1e-3)[..., None], 0, 1)
def nose(q, x, y, w, h, rot=0., k=1.):      # いただいたエフェクトの絵を、中心 x y に重ねる
    global out, ao
    q = cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)/255; M = cv2.getRotationMatrix2D((w/2, h/2), rot, 1); M[:, 2] += (x-w/2, y-h/2)
    q[..., :3] *= q[..., 3:]; q = cv2.warpAffine(q, M, (1000, 400))*k; p = out*ao[..., None]; p = 1-(1-p)*(1-q[..., :3]); ao = 1-(1-ao)*(1-q[..., 3]); out = np.clip(p/np.maximum(ao, 1e-3)[..., None], 0, 1)
if n == 'ieji':      # 刃を走る炎の波と、燃える車輪
    fx = lambda k: cv2.imread(f'{R}/ui/fx_{k}_ieji.png', -1); bu, ma = fx('bu'), fx('ma'); ys = np.where(ma[..., 3].max(1) > 40)[0]; ma = ma[ys[0]:ys[-1]]
    nose(bu[512:, :512], 369, 113, 108, 200, 0, .9); nose(ma, 545, 90, 300, 44, 2.5, .95); nose(bu[:512, :512], 672, 66, 150, 150, 8, 1.)
cv2.imwrite(f'{R}/ui/sword_{n}.png', (np.dstack([out, ao])*255+.5).astype(np.uint8)); print('描いた', n)
