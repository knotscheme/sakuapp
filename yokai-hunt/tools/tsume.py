"""刀「八握」の岩の爪 → art/rbx/tsume.glb と質感。根元が原点、高さ 1、先は -y（前）へ曲がる。割れた黒い岩の面の間に、琥珀のひびが走る（設計図 art/raw/yatsuka_sword.jpg の刃と同じ肌）"""
import bpy, math, numpy as np, cv2, os
from mathutils import noise as N, Vector
A = 'art/rbx'; bpy.ops.wm.read_factory_settings(use_empty=True)
r = np.random.default_rng(8); n, m = 26, 46; v, f, uv = [], [], []
cut = [(r.uniform(0, 2*math.pi), r.uniform(.05, .95), r.uniform(.80, .97), r.normal(0, .35)) for _ in range(46)]      # 欠け落ちた平らな面
for j in range(m+1):
    t = j/m; R = .150*(1-t)**.72*(1+.35*math.exp(-t*9))+.004; c = Vector((.035*math.sin(t*5), -.34*t**2.1, t-.10))
    for i in range(n+1):
        a = i/n*2*math.pi; k = 1.
        for b, h, d, s in cut:
            da = (a-b+math.pi) % (2*math.pi)-math.pi; q = math.cos(da)+s*(t-h)*2.2
            if abs(t-h) < .17 and q > .3: k = min(k, d/q*1.0)
        k *= 1+.10*N.noise(Vector((math.cos(a)*2.2, math.sin(a)*2.2, t*7)))+.05*N.noise(Vector((math.cos(a)*6, math.sin(a)*6, t*22))); ridge = 1+.16*max(0, math.cos(a-math.pi/2))**3      # 背に稜
        v.append((c.x+math.cos(a)*R*k*.86, c.y+math.sin(a)*R*k*ridge, c.z)); uv.append((i/n, t))
w = n+1
for j in range(m):
    for i in range(n): p = j*w+i; f.append((p, p+1, p+w+1, p+w))
me = bpy.data.meshes.new('Claw'); me.from_pydata(v, [], f); l = me.uv_layers.new(); l.data.foreach_set('uv', np.array([uv[x] for q in f for x in q], np.float32).ravel()); o = bpy.data.objects.new('Claw', me); bpy.context.collection.objects.link(o)
for p in me.polygons: p.use_smooth = True
o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.export_scene.gltf(filepath=f'{A}/tsume.glb', use_selection=True, export_materials='NONE'); V = np.array(v); print('面', len(f)*2, '箱', V.min(0).round(3), V.max(0).round(3))
# 質感：左右がつながる割れ岩
W, H = 512, 1024; y, x = np.mgrid[0:H, 0:W].astype(np.float32); P = np.c_[r.uniform(0, W, 170), r.uniform(0, H, 170)]; D = np.full((2, H, W), 1e9, np.float32); I = np.zeros((H, W), int)
sm = lambda s, sd: (lambda q: (q-q.min())/(q.max()-q.min()))(cv2.GaussianBlur(np.tile(np.random.default_rng(sd).normal(0, 1, (H, W)).astype(np.float32), (1, 3)), (0, 0), s)[:, W:2*W])
wx, wy = (sm(14, 1)-.5)*46, (sm(14, 2)-.5)*46
for i, (a, b) in enumerate(P):
    dx = np.abs(x+wx-a) % W; d = np.hypot(np.minimum(dx, W-dx), (y+wy-b)*.62); c = d < D[0]; D[1] = np.where(c, D[0], np.minimum(D[1], d)); D[0] = np.where(c, d, D[0]); I[c] = i
e = D[1]-D[0]; g = sm(2, 3); g2 = sm(9, 4); sh = r.uniform(.55, 1.25, 170).astype(np.float32)[I]; hot = np.clip(1-e/3.6, 0, 1)*np.clip((sm(34, 5)-.47)*6, 0, 1); gl = cv2.GaussianBlur(np.tile(hot, (1, 3)), (0, 0), 7)[:, W:2*W]*.8; edge = np.clip(1-np.abs(e-9)/5, 0, 1)
C = np.array((.155, .125, .10))*(sh*(.55+.9*g)*(.7+.6*g2))[..., None]+np.array((.20, .16, .12))*(edge*g)[..., None]*.7; C *= (1-.8*np.clip(1-e/4, 0, 1))[..., None]; C = C+np.array((1., .50, .10))*(hot+gl*.55)[..., None]+np.array((0, .35, .30))*(hot**2)[..., None]
cv2.imwrite(f'{A}/tsume_color.jpg', (np.clip(C, 0, 1)**(1/1.15)*255)[..., ::-1].astype(np.uint8), [1, 92]); h = np.clip(e/14, 0, 1)*1.2+g*.5+sh*.5; h = np.tile(h, (1, 3)); nx, ny = -cv2.Sobel(h, -1, 1, 0)[:, W:2*W]*.9, cv2.Sobel(h, -1, 0, 1)[:, W:2*W]*.9; q = np.dstack([nx, ny, np.ones_like(nx)]); q /= np.linalg.norm(q, axis=2, keepdims=True); cv2.imwrite(f'{A}/tsume_normal.png', ((q*.5+.5)*255)[..., ::-1].astype(np.uint8)); cv2.imwrite(f'{A}/tsume_rough.png', (np.clip(.78+.2*g-.2*edge, 0, 1)*255).astype(np.uint8))
