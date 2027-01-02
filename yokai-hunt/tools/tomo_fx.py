"""刀「結灯」の斬撃の筆跡と、宙に残る小さな灯籠 → art/rbx/ui/fx_sl_yuibi.png, fx_toro.png。灯籠の格子と紙の色は、設計図 art/raw/yuibi_sword.jpg の鍔から"""
import sys, math, os, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def slash():      # 外の縁は細い刃の線。内側へ、糸でつないだ灯が点々と並び、尾を引いて消える
    u, e = field(); t = env(u); r = np.random.default_rng(17); L, A = np.zeros_like(u), np.zeros_like(u)
    rim = np.exp(-np.clip(e, 0, 9)*52)*st(-.005, .003, e); veil = st(-.004, .012, e)*st(.20*t+.01, .015, e); n = grain(u, e, 30, 5, 5); silk = veil*(.20+.55*np.clip(n-.45, 0, 1)*2)
    for k, (d, m) in enumerate(((.075, 15), (.150, 11), (.225, 8))):      # 三筋の灯の列
        c = d*t*(1+.10*np.sin(u*9+k*2)); L = np.maximum(L, np.exp(-((e-c)/.0032)**2)*.40*st(0, .2, t))
        for i in range(m):
            q = .07+.86*(i+.5+r.uniform(-.28, .28))/m; tq = float(env(np.float32(q))); cq = d*tq*(1+.10*math.sin(q*9+k*2)); z = (.0075+.0065*r.random())*(1-.12*k)*(.5+.5*tq); du, de = (u-q)*1.55, e-cq; g = np.sqrt(du**2+de**2)
            L = np.maximum(L, np.maximum(np.exp(-(g/z)**2.6), np.exp(-(g/(z*2.9))**1.5)*.42)*(.65+.35*r.random())*min(1, tq*2)); A = np.maximum(A, np.exp(-(g/(z*1.5))**2))
    glow = cv2.GaussianBlur(L, (0, 0), 9)*.6; f = st(0, .10, t)
    sheet('fx_sl_yuibi', np.maximum.reduce([rim, L, glow, silk*.6])*f, np.maximum.reduce([A*.9, veil*.55, rim])*f)
def toro():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 512; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.10, .13, .20, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
    wd = bpy.data.materials.new('wd'); wd.use_nodes = True; b = wd.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.075, .038, .018, 1); b.inputs['Roughness'].default_value = .7
    pa = bpy.data.materials.new('pa'); pa.use_nodes = True; nt = pa.node_tree; nt.nodes.clear(); N = nt.nodes.new; k = nt.links.new
    tc, sep, ramp, em, out, nz, mx = N('ShaderNodeNewGeometry'), N('ShaderNodeSeparateXYZ'), N('ShaderNodeValToRGB'), N('ShaderNodeEmission'), N('ShaderNodeOutputMaterial'), N('ShaderNodeTexNoise'), N('ShaderNodeMath')
    nz.inputs['Scale'].default_value = 5; nz.inputs['Detail'].default_value = 6; mx.operation = 'MULTIPLY_ADD'; mx.inputs[1].default_value = .34; k(tc.outputs['Position'], sep.inputs[0]); k(tc.outputs['Position'], nz.inputs['Vector']); k(nz.outputs[0], mx.inputs[0]); k(sep.outputs[2], mx.inputs[2]); k(mx.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp.elements; e[0].position, e[0].color = .22, (1, .80, .42, 1); e[1].position, e[1].color = 1.12, (.62, .15, .025, 1); q = e.new(.62); q.color = (1, .47, .13, 1)
    em.inputs[1].default_value = 1.05; k(ramp.outputs[0], em.inputs[0]); k(em.outputs[0], out.inputs[0])
    def bx(c, s, m, tilt=0):
        bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object; o.scale = s; o.data.materials.append(m); bpy.ops.object.transform_apply(location=False); md = o.modifiers.new('b', 'BEVEL'); md.width = .006 if m == wd else .001; md.segments = 2; return o
    bx((0, 0, .47), (.66, .66, .86), pa)
    for a in (-1, 1):
        for c in (-1, 1): bx((a*.34, c*.34, .47), (.055, .055, .96), wd)
        for z in (.03, .91): bx((a*.34, 0, z), (.05, .66, .055), wd); bx((0, a*.34, z), (.66, .05, .055), wd)
        for q in (-.11, .11): bx((a*.336, q, .47), (.016, .016, .86), wd); bx((q, a*.336, .47), (.016, .016, .86), wd)      # 鍔と同じ格子
        for z in (.32, .62): bx((a*.336, 0, z), (.016, .66, .016), wd); bx((0, a*.336, z), (.66, .016, .016), wd)
    bx((0, 0, -.03), (.90, .90, .05), wd)
    bpy.ops.object.light_add(type='AREA', location=(-2, -3, 4)); l = bpy.context.object; l.data.energy = 60; l.data.size = 2; l.data.color = (.6, .75, 1); l.rotation_euler = (.6, -.4, 0)
    from mathutils import Vector
    c = bpy.data.cameras.new('c'); o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (1.9, -4.1, .1); o.rotation_euler = (Vector((0, 0, .45))-o.location).to_track_quat('-Z', 'Y').to_euler(); c.lens = 92; sc.camera = o
    f = os.environ['WORK']+'/toro.png'; sc.render.filepath = f; sc.render.image_settings.color_mode = 'RGBA'; bpy.ops.render.render(write_still=True)
    i = cv2.imread(f, -1).astype(np.float32)/255; a = i[..., 3]; g = cv2.GaussianBlur(a, (0, 0), 34)**1.2*.62; y, x = np.mgrid[0:512, 0:512]/511.; g *= st(0, .10, x)*st(0, .10, 1-x)*st(0, .10, y)*st(0, .10, 1-y)      # まわりへにじむ灯り
    al = a+g*(1-a); c = (i[..., :3]*a[..., None]+np.array((.20, .52, 1.))*(g*(1-a))[..., None])/np.maximum(al, 1e-4)[..., None]; cv2.imwrite(f'{O}/fx_toro.png', (np.dstack([c, al]).clip(0, 1)*255).astype(np.uint8))
if __name__ == '__main__':
    slash(); toro()
    if A_:
        g = lambda q, s: (lambda q: q[..., :3]*q[..., 3:]*s+np.array((.16, .12, .10))*(1-q[..., 3:]))(q.astype(np.float32)/255); a = cv2.imread(f'{O}/fx_sl_yuibi.png', -1); print(a.shape); a = cv2.resize(a, (700, 700)); b = cv2.imread(f'{O}/fx_toro.png', -1); b = np.vstack([b, np.zeros((188, 512, 4), np.uint8)]); cv2.imwrite(A_[0], (np.hstack([g(a, np.array((.45, .75, 1.))), g(b, 1)]).clip(0, 1)*255).astype(np.uint8))
