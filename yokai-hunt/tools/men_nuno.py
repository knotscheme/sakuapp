"""（下の方で men_kao.glb も作る：本人のキャラの札の、丸い所だけの布。絵は遊ぶ時に Roblox の顔写真を貼る）
名無しの札（面布）を替えるための、薄い布の模型 → art/rbx/men.glb。主人公の札の布だけを写し、2.5mm 手前へ重ねる。骨は Head・Cloth・Cloth2 だけ（画面側で主人公の同じ骨の動きを写す）。
絵は 1 枚＝札 1 枚（tools/men_gara.py の柄）。5着の衣で共通。裏衣の札は 2cm 長いので、裾を少し伸ばす。python tools/men_nuno.py --e（--e は送る絵も）"""
import bpy, os, sys, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); HONE = ('Head', 'Cloth', 'Cloth2')
[bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; bpy.ops.import_scene.gltf(filepath=R+'/art/rbx/hero.glb')
s = bpy.data.objects['M_Extra1']; m = s.data; arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE'); M = np.array(s.matrix_world); uv = np.zeros(len(m.loops)*2, np.float32); m.uv_layers.active.data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); uv[:, 1] = 1-uv[:, 1]
V = np.array([v.co for v in m.vertices])@M[:3, :3].T+M[:3, 3]; nam = {g.index: g.name for g in s.vertex_groups}
P = [p for p in m.polygons if all(uv[i, 0] > .7285 and uv[i, 1] < .375 for i in p.loop_indices)]; F = np.array([list(p.vertices) for p in P]); UV = np.array([[uv[i] for i in p.loop_indices] for p in P]); u, iv = np.unique(F, return_inverse=True); f = iv.reshape(-1, 3); v = V[u].copy(); n = np.zeros_like(v); g = np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]])
for k in range(3): np.add.at(n, f[:, k], g)
n /= np.linalg.norm(n, axis=1, keepdims=True); assert n[:, 1].mean() < -.5; sh = v+n*.0025; sh[:, 0] = (sh[:, 0]+.001)*1.022-.001; q = np.clip((1.45-sh[:, 2])/(1.45-sh[:, 2].min()), 0, 1); sh[:, 2] -= q*.021
k = len(v); X = np.vstack([sh, sh-n*.0006]); G = np.vstack([f, f[:, ::-1]+k]); lo, hi = np.array([1494/2048, 2/2048]), np.array([2011/2048, 763/2048]); t = np.clip((UV-lo)/(hi-lo), .004, .996); T = np.vstack([t, t[:, ::-1]]); T[..., 1] = 1-T[..., 1]
W = np.array([[next((g.weight for g in m.vertices[a].groups if nam[g.group] == h), 0) for h in HONE] for a in u]); assert W.sum(1).min() > .5; W /= W.sum(1, keepdims=True)
from men_gara import maru, W as GW, H as GH
cx, cy, rx, ry = maru(); rr, na = np.linspace(0, 1, 7)[1:], 40; D = np.vstack([[0, 0]]+[[[r*np.cos(a), r*np.sin(a)] for a in np.arange(na)*2*np.pi/na] for r in rr]); kf = [[0, 1+i, 1+(i+1) % na] for i in range(na)]
for q_ in range(len(rr)-1):
    for i in range(na): a, b, c, d = 1+q_*na+i, 1+q_*na+(i+1) % na, 1+(q_+1)*na+i, 1+(q_+1)*na+(i+1) % na; kf += [[a, c, d], [a, d, b]]
kf = np.array(kf); pu = np.c_[(cx+D[:, 0]*rx)/GW, (cy+D[:, 1]*ry)/GH]; tr = np.clip((UV-lo)/(hi-lo), .004, .996); KX, KW = np.zeros((len(D), 3)), np.zeros((len(D), 3))
for z, c in enumerate(pu):      # 丸の点を、札の布の上へ置く
    A_, B_, C_ = tr[:, 0], tr[:, 1], tr[:, 2]; de = lambda p, q, r: (q[..., 0]-p[..., 0])*(r[..., 1]-p[..., 1])-(q[..., 1]-p[..., 1])*(r[..., 0]-p[..., 0]); ar = de(A_, B_, C_)+1e-12; ba = np.stack([de(c, B_, C_)/ar, de(A_, c, C_)/ar, de(A_, B_, c)/ar], 1); j_ = ba.min(1).argmax(); KX[z] = ba[j_]@(sh[f[j_]]+n[f[j_]]*.0012); KW[z] = ba[j_]@W[f[j_]]
kn = np.zeros_like(KX); kg = np.cross(KX[kf[:, 1]]-KX[kf[:, 0]], KX[kf[:, 2]]-KX[kf[:, 0]])
if kg[:, 1].sum() > 0: kf = kf[:, ::-1]; kg = -kg
for z in range(3): np.add.at(kn, kf[:, z], kg)
kn /= np.linalg.norm(kn, axis=1, keepdims=True); kt = np.c_[.5+D[:, 0]*.5, .5-D[:, 1]*.5]
def dasu(nm, X, G, T, N_, W_):
    me = bpy.data.meshes.new(nm); me.from_pydata(X.tolist(), [], G.tolist()); me.uv_layers.new().data.foreach_set('uv', T.astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True]*len(G)); me.normals_split_custom_set_from_vertices(N_.tolist()); o = bpy.data.objects.new(nm, me); bpy.context.collection.objects.link(o)
    for z, h in enumerate(HONE):
        g_ = o.vertex_groups.new(name=h)
        for i, x in enumerate(W_[:, z]):
            if x > .001: g_.add([i], float(x), 'REPLACE')
    me.materials.append(bpy.data.materials.new(nm)); o.parent = arm; d = o.modifiers.new('a', 'ARMATURE'); d.object = arm; return o
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for b in list(arm.data.edit_bones):
    if b.name not in HONE: arm.data.edit_bones.remove(b)
bpy.ops.object.mode_set(mode='OBJECT')
for fn, o in (('men', dasu('M_Men', X, G, T, np.vstack([n, -n]), np.vstack([W, W]))), ('men_kao', dasu('M_MenKao', KX, kf, kt[kf], kn, KW))):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); arm.select_set(True); bpy.ops.export_scene.gltf(filepath=f'{R}/art/rbx/{fn}.glb', use_selection=True, export_skins=True, export_animations=False); print(fn, '面', len(o.data.polygons), [round(x, 3) for x in o.dimensions])
if '--e' in sys.argv:      # 送る絵：512x768
    import cv2, men_gara as MG
    for k_ in MG.KIRI: cv2.imwrite(f'{R}/art/rbx/men_{k_}_color.jpg', cv2.resize(MG.gara(k_).clip(0, 255).astype(np.uint8), (512, 768), interpolation=cv2.INTER_AREA), [1, 93])
