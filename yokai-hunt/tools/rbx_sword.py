"""打てる刀の質感と、画面に出す刀の絵。python tools/rbx_sword.py [名前...]
質感 art/rbx/hero_weapon_<名前>_color.png（形は無銘と同じ。糸・鮫皮・鍔・鞘・刃文を替える）→ 絵 art/rbx/ui/sword_<名前>.png（背景なし、実物の模型を描く）"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
A = f'{ROOT}/art/rbx'; hexc = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32)
# 単色の並び：鉄 真鍮 柄糸 鮫皮 角 鉄2 下げ緒。saya: 漆の色と剥げた下地。ha: 刃文（ゆれの幅, 細かさ, 刃の色, 地の色）
SW = dict(
    mumei=None,
    shiranagashi=dict(cell='6a6a68 c9c2ae d8d2c2 8d887c d9d3c2 6a6a68 b9b2a0', saya=('d6cfbd', 'a39a84'), ha=(.018, 200, 'eef0f2', 'a4a8aa')),
    uemura=dict(cell='4a3f33 7d6a42 6b5636 b3a585 3a2e22 4a3f33 54432c', saya=('5b4630', '2c2219'), ha=(.05, 34, 'b9b7ae', '5a5852')),
    honeshigure=dict(cell='2a2726 a8803e 9c2f22 e0d8c4 2a2420 2a2726 1d1b1c', saya=('7c1d17', '3a1410'), ha=(.13, 46, 'e6e2dc', '7c7a7a')),
    tsujikaze=dict(cell='5c666c c0c8cc eceae2 4a5359 40484d 5c666c 8fa3ae', saya=('6d7f88', 'c3cdd1'), ha=(.17, 150, 'f2f7fa', '7f8c94')),
    yakusoku=dict(cell='6b2f20 b98a3a 2f4062 cfc4aa 241a18 6b2f20 2f4062', saya=('2a1112', '8a2c20'), ha=(.11, 70, 'f0d2c2', '4a4446')))
def noise(h, w, fy, fx, o, r):
    z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(r.random((max(2, int(fy*2**i)), max(2, int(fx*2**i)))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    z -= z.min(); return z/z.max()
def skin(n):
    q = SW[n]; base = cv2.imread(f'{A}/hero_weapon_color.png')[..., ::-1].astype(np.float32)
    if not q: return base
    r = np.random.default_rng(sum(map(ord, n))); im = base.copy()
    for i, c in enumerate(q['cell'].split()): im[:64, i*64:i*64+64] = hexc(c)
    lac = base[128:512]; m = np.clip((lac.max(-1)-46)/45, 0, 1)[..., None]; g = noise(384, 1024, 5, 9, 4, r)[..., None]; a, b = (hexc(c) for c in q['saya']); im[128:512] = (a*(.86+.24*g))*(1-m)+b*m
    amp, st, hi, lo = q['ha']; y = np.arange(512); wave = noise(512, 8, 512/st*2, 2, 3, r)[:, 3]; line = .26+amp*2*(wave-.5); x = np.arange(1024)/1024; d = x[None]-line[:, None]; ha = 1/(1+np.exp(d*60)); nioi = np.exp(-(d/.016)**2)
    old = base[512:].mean(-1); gr = (old-cv2.GaussianBlur(old, (0, 0), 24))/255; dark = np.where(x > .62, .74, 1.)[None]
    c = hexc(lo)[None, None]*dark[..., None]*(1-ha[..., None])+hexc(hi)[None, None]*ha[..., None]; im[512:] = c*(1+.55*np.clip(gr, -.5, .5)[..., None])+nioi[..., None]*34; return np.clip(im, 0, 255)
def draw(n, tex):
    reset(); bpy.ops.import_scene.gltf(filepath=f'{A}/hero.glb'); m = bpy.data.materials.new('w'); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']
    for f, s in ((tex, 'Base Color'), (f'{A}/hero_weapon_rough.png', 'Roughness'), (f'{A}/hero_weapon_metal.png', 'Metallic')):
        i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(f); t.links.new(i.outputs[0], b.inputs[s])
        if s != 'Base Color': i.image.colorspace_settings.name = 'Non-Color'
    W = {}
    for o in list(bpy.data.objects):
        if o.name in ('M_Weapon', 'M_Saya'): o.parent = None; o.modifiers.clear(); o.data.materials.clear(); o.data.materials.append(m); W[o.name] = o
        elif o.type != 'ARMATURE': bpy.data.objects.remove(o)
    for k, o in W.items():      # 柄頭を左、切先を右に。刃は上
        V = np.array([v.co for v in o.data.vertices]); ax = int(np.ptp(V, 0).argmax()); print(k, V.min(0).round(3), V.max(0).round(3), 'axis', ax)
        o.matrix_world = Matrix.Identity(4); o.rotation_mode = 'XYZ'; o.location = (0, 0, 0); o.rotation_euler = (math.radians(180), math.radians(-95.2), 0) if ax == 2 else (math.radians(90), 0, 0)
    bpy.context.view_layer.update()
    lo = np.array([W['M_Weapon'].matrix_world @ v.co for v in W['M_Weapon'].data.vertices]); print(lo.min(0).round(3), lo.max(0).round(3))
    W['M_Weapon'].location = (-(lo[:, 0].min()+lo[:, 0].max())/2, 0, .005); W['M_Saya'].location = (-(lo[:, 0].min()+lo[:, 0].max())/2+.02, -.01, -.085)
    light('AREA', (0, -1.0, 1.4), (0, 0, 0), 26, (1, .93, .84), 1.6); light('AREA', (-.9, -.9, -.3), (-.2, 0, 0), 5, (1, .62, .36), .6); light('AREA', (.2, -2.4, -.5), (0, 0, 0), 30, (.86, .92, 1), 2.2); light('AREA', (.6, .6, .7), (0, 0, 0), 12, (.72, .82, 1), .9)
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 40; s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.resolution_x, s.render.resolution_y = 1000, 280; s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.16, .17, .19, 1)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = 1.06; c.location = (0, -2, 0); c.rotation_euler = (math.radians(90), 0, 0)
    s.render.filepath = f'{A}/ui/sword_{n}.png'; bpy.ops.render.render(write_still=True)
if __name__ == '__main__':
    from mathutils import Matrix
    for n in sys.argv[1:] or SW:
        f = f'{A}/hero_weapon_color.png' if n == 'mumei' else f'{A}/hero_weapon_{n}_color.png'
        if SW[n]: cv2.imwrite(f, skin(n)[..., ::-1])
        draw(n, f)
