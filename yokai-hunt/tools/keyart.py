"""宣材（アイコン・サムネイル）。python tools/keyart.py pose hero|oni 動き 秒 出力 ／ render 構図 出力.png"""
import os, sys
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); W = os.environ['WORK']; mode = sys.argv[1]; a = sys.argv[2:]
if mode == 'pose':
    who, clip, t, out = a; src = open(f'{D}/preview_anim.py', encoding='utf-8').read().split("if __name__ == '__main__':")[0]; sys.argv = ['x', who]; g = dict(__name__='pv', __file__=f'{D}/preview_anim.py'); exec(compile(src, 'pv', 'exec'), g); np = g['np']
    g['SHOW'][who] = [(clip, 1)]; q = g['reel'](g[who]())[int(float(t)*30)][0]; V, N, X, _ = g['pose_mesh'](q); R = g['R']; B = np.stack([R.f, np.cross(R.d, R.f), R.d], 1); s = g['SK'][who]['H']; o = np.array([*q['hip'][:2], 0])
    k = dict(V=(V-o)*s, U=g['U'], F=g['F'], B=B, G=(R.G-o)*s)
    if who == 'hero': k['O'], k['BS'] = R.saya(q); k['O'] = (k['O']-o)*s
    np.savez(f'{W}/{out}.npz', **k); print(who, clip, k['V'].min(0).round(2), k['V'].max(0).round(2), 'G', k['G'].round(2)); sys.exit()
from kit import *
from mathutils import Matrix
reset(); s = bpy.context.scene; TX = f'{ROOT}/art/tex'; RX = f'{ROOT}/art/rbx'
def mat(n, c, nm=None, r=None, rough=.7, met=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough
    def im(f, data=False): i = t.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(f); i.image.colorspace_settings.name = 'Non-Color' if data else 'sRGB'; return i.outputs[0]
    t.links.new(im(c), b.inputs['Base Color'])
    if nm: q = t.nodes.new('ShaderNodeNormalMap'); q.inputs['Strength'].default_value = 1.4; t.links.new(im(nm, True), q.inputs['Color']); t.links.new(q.outputs[0], b.inputs['Normal'])
    if r: t.links.new(im(r, True), b.inputs['Roughness'])
    if met: t.links.new(im(met, True), b.inputs['Metallic'])
    return m
wpn = {}
def weapon(who):
    if who in wpn: return wpn[who]
    o0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{RX}/{who}.glb'); r = {}
    for o in [o for o in bpy.data.objects if o not in o0]:
        if o.name.startswith(('M_Weapon', 'M_Saya')): me = o.data; me.materials.clear(); r[o.name[2:6]] = me
        bpy.data.objects.remove(o)
    wpn[who] = r; return r
def actor(who, f, loc, rot, k=1.):
    d = np.load(f'{W}/{f}.npz'); V, F, U = d['V'], d['F'], d['U']; hand = U[F[:, 0], 0] > 1; Mx = Matrix.Translation(loc) @ Matrix.Rotation(math.radians(rot), 4, 'Z') @ Matrix.Scale(k, 4)
    m = [mat(who, f'{TX}/{who}_color.jpg', f'{TX}/{who}_normal.png', rough=.62 if who == 'oni' else .8), mat(who+'h', f'{TX}/{who}_hand_color.jpg', rough=.6)]
    key, inv = np.unique(np.round(V, 5), axis=0, return_inverse=True); inv = inv.ravel(); G = inv[F]; ok = (G[:, 0] != G[:, 1]) & (G[:, 1] != G[:, 2]) & (G[:, 0] != G[:, 2]); F, G, hand = F[ok], G[ok], hand[ok]
    me = bpy.data.meshes.new(who); me.from_pydata(key.tolist(), [], G.tolist()); l = me.uv_layers.new(name='u'); uv = U[F].reshape(-1, 2).copy(); uv[:, 0] %= 1.0000001; l.data.foreach_set('uv', uv.astype(np.float32).ravel()); [me.materials.append(x) for x in m]; me.polygons.foreach_set('material_index', hand.astype(np.int32)); me.shade_smooth(); o = bpy.data.objects.new(who, me); o.matrix_world = Mx; bpy.context.collection.objects.link(o)
    wm = mat(who+'w', f'{RX}/{who}_weapon_color.png', None, f'{RX}/{who}_weapon_rough.png', met=f'{RX}/{who}_weapon_metal.png')
    for n, me in weapon(who).items():
        B, O = (d['B'], d['G']) if n == 'Weap' else (d['BS'], d['O']); q = me.copy(); q.materials.append(wm); o = bpy.data.objects.new(n, q); o.matrix_world = Mx @ Matrix([[*B[i], O[i]] for i in range(3)]+[[0, 0, 0, 1]]); bpy.context.collection.objects.link(o)
def cam(loc, to, lens, size): c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); bpy.context.collection.objects.link(c); c.location = loc; c.rotation_euler = (Vector(to)-Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); c.data.lens = lens; s.camera = c; s.render.resolution_x, s.render.resolution_y = size
what, out = a[:2]; layer = a[2] if len(a) > 2 else 'all'; P = float(os.environ.get('P', 1))
if what == 'icon':
    if layer != 'hero': actor('oni', 'k_oni', (.06, 1.05, -1.02), -16, 1.)
    if layer != 'oni': actor('hero', 'k_hero', (-.20, -.75, .02), 16)
    cam((0, -3.6, 1.38), (0, 0, 1.66), 66, (1024, 1024))
else:
    if layer != 'hero': actor('oni', 'k_oni', (.95, 1.5, -.25), -26)
    if layer != 'oni': actor('hero', 'k_hero', (-.95, -1.1, .02), 58, 1.06)
    cam((-.15, -5.7, .95), (.12, 0, 1.47), 37, (1920, 1080))
light('AREA', (-2.6, -3.6, 3.0), (-.1, -.6, 1.3), 150, (.86, .93, 1), 1.3); light('AREA', (3.0, 2.4, 3.2), (.2, .4, 1.6), 560, (1, .20, .07), 1.0); light('AREA', (-3.2, 2.4, 2.8), (0, .2, 1.5), 420, (.55, .76, 1), 1.0); light('AREA', (1.4, -2.8, .3), (.5, 1., 1.9), 70, (1, .45, .22), .9)
w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.018, .022, .028, 1)
s.render.engine = 'CYCLES'; s.cycles.samples = int(48*P) if P < 1 else 64; s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.resolution_percentage = int(100*P); s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - High Contrast'
s.render.filepath = os.path.abspath(out); bpy.ops.render.render(write_still=True)

