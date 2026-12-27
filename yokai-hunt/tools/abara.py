"""刀「無縁」の、地から生える肋骨 → art/rbx/abara.glb と質感。根元が原点、高さ 1、-y（前）へ大きく弧を描く。骨の色は、設計図 art/raw/muen_sword.jpg の鞘と同じ"""
import bpy, math, numpy as np, cv2
from mathutils import noise as N, Vector
A = 'art/rbx'; bpy.ops.wm.read_factory_settings(use_empty=True)
n, m = 16, 44; v, f, uv = [], [], []
def C(t): a = math.radians(-20+150*t); return Vector((0, -(.46-.52*math.cos(a)*1.0+.0)+.03 if False else -.50*(1-math.cos(math.radians(128*t)))*.62-.02*math.sin(t*6), .80*math.sin(math.radians(100*t))+.20*t-.12*(1-t)))
for j in range(m+1):
    t = j/m; c = C(t); T = (C(min(1, t+.01))-C(max(0, t-.01))).normalized(); X = Vector((1, 0, 0)); Y = T.cross(X).normalized(); R = (.058*(1-t)**.55+.006)*(1+.35*math.exp(-t*12)+.10*math.exp(-((t-.33)/.05)**2))
    for i in range(n+1):
        a = i/n*2*math.pi; p = Vector((math.cos(a), math.sin(a), t*9)); k = 1+.09*N.noise(p*1.4)+.05*N.noise(p*4); q = c+X*math.cos(a)*R*k*.80+Y*math.sin(a)*R*k*1.25; v.append(tuple(q)); uv.append((i/n, t))
w = n+1
for j in range(m):
    for i in range(n): p = j*w+i; f.append((p, p+1, p+w+1, p+w))
me = bpy.data.meshes.new('Rib'); me.from_pydata(v, [], f); l = me.uv_layers.new(); l.data.foreach_set('uv', np.array([uv[x] for q in f for x in q], np.float32).ravel()); o = bpy.data.objects.new('Rib', me); bpy.context.collection.objects.link(o)
for p in me.polygons: p.use_smooth = True
import bmesh
b = bmesh.new(); b.from_mesh(me); vol = b.calc_volume(signed=True)
if vol < 0: bmesh.ops.reverse_faces(b, faces=b.faces); b.to_mesh(me)
b.free()
o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.export_scene.gltf(filepath=f'{A}/abara.glb', use_selection=True, export_materials='NONE'); V = np.array(v); print('面', len(f)*2, '箱', V.min(0).round(3), V.max(0).round(3), '体積', round(vol, 4))
W, H = 256, 1024; r = np.random.default_rng(3); y, x = np.mgrid[0:H, 0:W].astype(np.float32)
sm = lambda sx, sy, sd: (lambda q: (q-q.min())/(q.max()-q.min()))(cv2.GaussianBlur(np.tile(np.random.default_rng(sd).normal(0, 1, (H, W)).astype(np.float32), (1, 3)), (0, 0), sigmaX=sx, sigmaY=sy)[:, W:2*W])
g, s, b_, c = sm(18, 40, 1), sm(1.6, 16, 2), sm(1.5, 1.5, 4), sm(7, 60, 5); cr = np.clip(1-np.abs(c-.5)/.012, 0, 1)*np.clip((g-.42)*5, 0, 1); t = 1-y/H
col = np.array((.84, .73, .53))*(.62+.40*g+.30*(s-.5)+.12*(b_-.5))[..., None]; dirt = np.clip((sm(12, 22, 6)-.52)*3.6, 0, 1)*.55+np.clip(1-t/.16, 0, 1)*.6; dirt = np.clip(dirt, 0, .85); col = col*(1-dirt[..., None])+np.array((.30, .21, .125))*(.7+.6*s)[..., None]*dirt[..., None]; col *= (1-.72*cr)[..., None]
cv2.imwrite(f'{A}/abara_color.jpg', (np.clip(col, 0, 1)*255)[..., ::-1].astype(np.uint8), [1, 92]); h = np.tile(s*.8+b_*.5-cr*1.2, (1, 3)); nx, ny = -cv2.Sobel(h, -1, 1, 0)[:, W:2*W]*.8, cv2.Sobel(h, -1, 0, 1)[:, W:2*W]*.8; q = np.dstack([nx, ny, np.ones_like(nx)]); q /= np.linalg.norm(q, axis=2, keepdims=True); cv2.imwrite(f'{A}/abara_normal.png', ((q*.5+.5)*255)[..., ::-1].astype(np.uint8)); cv2.imwrite(f'{A}/abara_rough.png', (np.clip(.66+.25*dirt+.1*b_, 0, 1)*255).astype(np.uint8))
