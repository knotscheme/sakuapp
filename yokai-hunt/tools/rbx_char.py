"""主人公と赤鬼を Roblox 用にまとめる：体の骨に武器の骨を足し、武器の質感を1枚の絵にする。python tools/rbx_char.py hero|oni"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
from skeleton import SK
who = sys.argv[1]; H = SK[who]['H']; OUT = f'{ROOT}/art/rbx'; os.makedirs(OUT, exist_ok=True); reset()
def load(n): a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb'); return [o for o in bpy.data.objects if o not in a]
ch = load(who); arm = [o for o in ch if o.type == 'ARMATURE'][0]; body = [o for o in ch if o.type == 'MESH' and o.find_armature()]; [bpy.data.objects.remove(o) for o in ch if o.type == 'MESH' and o not in body]
T = 1024; atlas = {k: np.zeros((T, T, 3), np.float32) for k in ('color', 'rough', 'metal')}; cell = {}; big = [0]; small = [0]
def px(im): w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); return a.reshape(h, w, 4)[..., :3]
def slot(m):
    if m.name in cell: return cell[m.name]
    b = m.node_tree.nodes['Principled BSDF']; g = lambda s: b.inputs[s]; im = {}
    for s in ('Base Color', 'Roughness'):
        if g(s).links:
            n = g(s).links[0].from_node
            while n.type != 'TEX_IMAGE': n = [i for i in n.inputs if i.links][0].links[0].from_node
            im[s] = n.image
    iron = m.name.startswith('kanabo')
    if iron: im = dict(iron=1)
    if im: x, y, w, h = 0, 512*big[0], 1024, 512; big[0] += 1       # 下半分・上半分の順
    else: x, y, w, h = 64*(small[0] % 16), 960-64*(small[0]//16), 64, 64; small[0] += 1
    f = lambda i: cv2.resize(px(i), (w, h), interpolation=cv2.INTER_AREA)
    c = f(im['Base Color']) if 'Base Color' in im else np.clip(np.array(g('Base Color').default_value[:3]), 0, 1)**.4545
    r = f(im['Roughness'])[..., 1:2] if 'Roughness' in im else g('Roughness').default_value
    if iron:      # 鍛えた鉄：鎚目のむらと、雨ざらしの錆
        rg = np.random.default_rng(4); nz = lambda a, b: (lambda q: (q-q.mean())/q.std())(cv2.GaussianBlur(rg.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b))
        a, b2, c2 = nz(9, 6), nz(26, 34), nz(1.4, 1.4); ru = np.clip((b2+.5*a+.3*c2-.75)*1.3, 0, 1)[..., None]; c = np.array([.30, .285, .28])*(1+.16*a+.06*c2)[..., None]*(1-ru)+np.array([.42, .25, .16])*(1+.20*c2+.12*a)[..., None]*ru; r = .42+.10*a[..., None]+.40*ru; met = .9-.8*ru
    if big[0] == 2 and im: h = 512-64*2; c = c[:h] if hasattr(c, 'shape') and c.ndim == 3 else c; r = r[:h] if hasattr(r, 'shape') else r      # 上の2段は単色のために空ける
    atlas['color'][y:y+h, x:x+w] = c; atlas['rough'][y:y+h, x:x+w] = r; atlas['metal'][y:y+h, x:x+w] = met if iron else 1. if m.name.startswith('blade') else g('Metallic').default_value; cell[m.name] = (x, y, w, h, bool(im)); return cell[m.name]
def weapon(src, name, off=0.):
    ms = [o for o in load(src) if o.type == 'MESH']
    for o in ms:
        x, y, w, h, tx = slot(o.data.materials[0]); ul = o.data.uv_layers.active or o.data.uv_layers.new(); full = 512 if tx else 64
        for d in ul.data: u, v = d.uv; d.uv = ((x+2+(w-4)*(u % 1.0001))/T, (y+2+min(h-4, (full-4)*(v % 1.0001)))/T) if tx else ((x+w/2)/T, (y+h/2)/T)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in ms]; bpy.context.view_layer.objects.active = ms[0]; bpy.ops.object.join(); o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.name = o.data.name = name
    for v in o.data.vertices: v.co.z += off
    g = o.vertex_groups.new(name=name); g.add(range(len(o.data.vertices)), 1, 'REPLACE'); return o
ws = [weapon('katana_mumei', 'Weapon', .066), weapon('saya_mumei', 'Saya')] if who == 'hero' else [weapon('kanabo', 'Weapon')]
for i in [i for i in bpy.data.objects if i.type == 'EMPTY']: bpy.data.objects.remove(i)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for o in ws: b = arm.data.edit_bones.new(o.name); b.head, b.tail = (0, 0, 0), (0, 0, .2); b.parent = arm.data.edit_bones['Root']
bpy.ops.object.mode_set(mode='OBJECT')
for o in ws: o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm
for k, a in atlas.items():
    if k == 'color': a = np.where(a.sum(-1, keepdims=True) == 0, .1, a)
    cv2.imwrite(f'{OUT}/{who}_weapon_{k}.png', (np.clip(a[::-1, :, ::-1], 0, 1)*255).astype(np.uint8))
plain = {}
for o in body+ws:
    k = 'hand' if o.name.startswith('Hand') else 'weapon' if o in ws else 'body'; m = plain.setdefault(k, bpy.data.materials.new(k)); o.data.materials.clear(); o.data.materials.append(m)
bpy.ops.object.select_all(action='DESELECT')
for o in body+ws+[arm]: o.select_set(True)
print(who, [(o.name, len(o.data.polygons)) for o in body+ws], cell)
# 骨と同じ名前の形は、Roblox が読み込む時に骨と1つにまとめて壊すので、必ず名前を変える
for o in list(bpy.data.objects):
    if o.type == 'MESH': o.name = o.data.name = 'M_'+o.name
bpy.ops.export_scene.gltf(filepath=f'{OUT}/{who}.glb', use_selection=True, export_skins=True, export_animations=False)
for k, s in (('color', 'jpg'), ('normal', 'png'), ('rough', 'jpg')):
    im = cv2.imread(f'{ROOT}/art/tex/{who}_{k}.{s}'); cv2.imwrite(f'{OUT}/{who}_{k}.png' if k != 'color' else f'{OUT}/{who}_{k}.jpg', cv2.resize(im, (1024, 1024) if k == 'rough' else im.shape[1::-1], interpolation=cv2.INTER_AREA))
cv2.imwrite(f'{OUT}/{who}_hand_color.jpg', cv2.imread(f'{ROOT}/art/tex/{who}_hand_color.jpg'), [1, 93])
