"""妖怪を、色・凹凸・照りの三枚ともゲームと同じように使って描く（Blender）。
python tools/pbr_shot.py 名前 動き 秒 向き 幅 高さ 出力.jpg [中心x,中心z,写る幅] [game] [n=枚数] [ref=絵.jpg]
向きは度（0 正面・37 斜め・90 横・180 後ろ）。game を付けると、海辺の夜の暗さと霧で描く。lit で、海坊主の灯籠をともす。art/rbx の絵（ゲームへ入れる大きさ）を使う"""
import os, sys, bpy, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from preview_mob import load, posed, ROOT, CFG_H
n, c, t, az, W, H, out = sys.argv[1:8]; X = sys.argv[8:]; game = 'game' in X; spp = next((int(q[2:]) for q in X if q[:2] == 'n='), 40); at = next((tuple(map(float, q.split(','))) for q in X if ',' in q), None)
t, az, W, H = float(t), np.radians(float(az)), int(W), int(H); P, N, F, U = load(n)[:4]; V, M = posed(n, c, int(t*30)); k = CFG_H(n)*(2 if n == 'umibozu' else 1); V = V*k      # m。海坊主はゲームの中で二倍
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; me = bpy.data.meshes.new(n); me.from_pydata(V.tolist(), [], F.tolist()); uv = me.uv_layers.new(); uv.data.foreach_set('uv', U[F.ravel()].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', np.ones(len(F), bool)); me.normals_split_custom_set_from_vertices((M/(np.linalg.norm(M, axis=1, keepdims=True)+1e-9)).tolist()); ob = bpy.data.objects.new(n, me); sc.collection.objects.link(ob)


def mat(nm, rgb=None, rough=.6):
    m = bpy.data.materials.new(nm); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough
    if rgb: b.inputs['Base Color'].default_value = (*rgb, 1)
    return m, b, m.node_tree


m, b, nt = mat('skin'); R = f'{ROOT}/art/rbx/{n}_'
def img(f, cs): q = nt.nodes.new('ShaderNodeTexImage'); q.image = bpy.data.images.load(R+f); q.image.colorspace_settings.name = cs; return q.outputs['Color']
nt.links.new(img('color.jpg', 'sRGB'), b.inputs['Base Color']); nt.links.new(img('rough.png', 'Non-Color'), b.inputs['Roughness']); q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(img('normal.png', 'Non-Color'), q.inputs['Color']); nt.links.new(q.outputs['Normal'], b.inputs['Normal']); me.materials.append(m)
top = V[:, 2].max(); cx, cz, wd = at or (0, top*.49, max(top*1.1*W/H, 1)); d = 9*wd; cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; f = np.array([np.sin(az), -np.cos(az), 0.]); r = np.array([np.cos(az), np.sin(az), 0.])
from mathutils import Vector
eye = r*cx+f*d+np.array([0, 0, cz+(.12 if not game else -.07)*d]); aim = r*cx+np.array([0, 0, cz])
if game: d = 1.15*wd; eye = r*cx+f*d+np.array([0, 0, 1.9])
cam.location = eye.tolist(); cam.rotation_euler = Vector((aim-eye).tolist()).to_track_quat('-Z', 'Y').to_euler(); cam.data.sensor_fit = 'HORIZONTAL'; cam.data.lens = 36*np.linalg.norm(eye-aim)/wd; cam.data.clip_end = 2000
def sun(v, e, rgb, ang): l = bpy.data.lights.new('s', 'SUN'); l.energy, l.color, l.angle = e, rgb, ang; o = bpy.data.objects.new('s', l); o.rotation_euler = Vector((-np.array(v)).tolist()).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']
if not game:      # 設計図と同じ、曇りの撮影台
    bg.inputs[0].default_value = (.80, .80, .79, 1); bg.inputs[1].default_value = .26; sun(r*-.45+f*.55+np.array([0, 0, .9]), 4.2, (1, .98, .95), .35); sun(r*.9+f*-.25+np.array([0, 0, .55]), 4.4, (.95, .98, 1), .25); sun(r*-.95+f*-.1+np.array([0, 0, .6]), 3.4, (.95, .98, 1), .25)
else:      # 六章までの森と同じ霧の濃さに、海の夜の色
    bg.inputs[0].default_value = (.105, .128, .134, 1); bg.inputs[1].default_value = 1.; sun(r*.7+f*-.25+np.array([0, 0, .8]), 3.4, (.66, .82, .90), .2); sun(r*-.6+f*.8+np.array([0, 0, .7]), 1.1, (.86, .92, .92), .5)
    mg, bm, nn = mat('sea', (.004, .009, .011), .30); bp = nn.nodes.new('ShaderNodeBump'); ns = nn.nodes.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value = .55; ns.inputs['Detail'].default_value = 5; tc = nn.nodes.new('ShaderNodeTexCoord'); nn.links.new(tc.outputs['Object'], ns.inputs['Vector']); nn.links.new(ns.outputs[0], bp.inputs['Height']); bp.inputs['Strength'].default_value = .55; nn.links.new(bp.outputs['Normal'], bm.inputs['Normal'])
    g = bpy.data.meshes.new('g'); g.from_pydata([(-400, -400, .02), (400, -400, .02), (400, 400, .02), (-400, 400, .02)], [], [(0, 1, 2, 3)]); g.materials.append(mg); sc.collection.objects.link(bpy.data.objects.new('g', g))
    sc.view_layers[0].use_pass_z = True
if n == 'umibozu' and (game or 'lit' in X):      # client/Shio.luau と同じ、顔と胸の弱い光・灯籠の火
    from mob_rig import skel; an, J = load(n)[7:9]; nb = list(skel(n)[0]); i_ = int(t*30)
    def bone(b, p): b = nb.index(b); return Vector((((an[c+'_R'][i_][b] @ np.array(p, float))/CFG_H(n)/2+an[c+'_T'][i_][b])*k).tolist())      # p: 骨からの位置 m（x 本人の左, y 奥, z 上）
    def lamp(p, rgb, e, r=.3): l = bpy.data.lights.new('l', 'POINT'); l.color, l.energy, l.shadow_soft_size = rgb, e, r; o = bpy.data.objects.new('l', l); o.location = p; sc.collection.objects.link(o); return o
    if game: lamp(bone('Head', (0, -4.6, 1.0)), (.77, .84, .87), 62); lamp(bone('Lantern', (0, -3.4, -.6)), (1, .89, .75), 60)
    if 'lit' in X:
        a_, b_ = bone('Lantern', (0, -.22, -2.92)), bone('Lantern', (0, -.22, -1.18)); mf, bf, nf = mat('fire'); bf.inputs['Emission Color'].default_value = (1., .43, .11, 1); bf.inputs['Emission Strength'].default_value = 2.6; bpy.ops.mesh.primitive_cylinder_add(radius=.65, depth=(b_-a_).length, location=(a_+b_)/2, vertices=40); o = bpy.context.object; o.rotation_euler = (b_-a_).to_track_quat('Z', 'Y').to_euler(); o.data.materials.append(mf); o.visible_shadow = False; lamp(bone('Lantern', (0, -1.6, -2.05)), (1, .55, .22), 260 if game else 200, .5)
sc.render.engine = 'CYCLES'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('TH', 3)); sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x, sc.render.resolution_y = W, H; sc.render.image_settings.file_format = 'PNG'; sc.render.filepath = out+'.png'
if not game: sc.render.film_transparent = True
bpy.ops.render.render(write_still=True); import cv2; a = cv2.imread(out+'.png', -1).astype(np.float32); os.remove(out+'.png')
if not game: al = a[..., 3:]/255; a = a[..., :3]*al+214*(1-al)
else:      # 霧：遠いほど、霧の色へ溶ける
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); from sculpt import raster; C = np.array(cam.matrix_world.inverted()) if False else None; e_ = (aim-eye)/np.linalg.norm(aim-eye); rr = np.cross(e_, [0, 0, 1.]); rr /= np.linalg.norm(rr); uu = np.cross(rr, e_); ft = np.linalg.norm(eye-aim)/wd*W; q = V-eye; z = q@e_; zb = raster(np.stack([W/2+q@rr/z*ft, H/2-q@uu/z*ft], 1), z, F, np.zeros((len(V), 1)), W, H); z = np.where(zb[2] >= 0, zb[0], 1e9); dy = (e_[2]-(y-H/2)/ft*uu[2]); gz = np.where(dy < -1e-4, -eye[2]/np.minimum(dy, -1e-4), 1e9); z = np.minimum(z, gz); fog = np.array([74, 70, 60.]); k = (1-np.exp(-np.minimum(z, 400)/46.))[..., None]; k = k*(.86+.14*cv2.GaussianBlur(np.random.default_rng(3).normal(size=(H, W)).astype(np.float32), (0, 0), W/14)[..., None]*W/14*2.); a = a[..., :3]*(1-k)+fog*k*(1.1-.35*np.clip(y/H, 0, 1))[..., None]
cv2.imwrite(out, np.clip(a, 0, 255).astype(np.uint8), [1, 94]); print('描いた', out, W, H)
