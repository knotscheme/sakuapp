"""骨を入れて重みを付け、2万三角形以下に分けて保存する。python tools/rig.py oni|hero"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from skeleton import SK
import bmesh
w = sys.argv[1]; S = SK[w]; H = S['H']; bpy.ops.wm.open_mainfile(filepath=f'{os.environ["WORK"]}/{w}.blend')
body = bpy.data.objects['Body']; extra = [o for o in bpy.data.objects if o.type == 'MESH' and o is not body]
arm = bpy.data.objects.new('Rig', bpy.data.armatures.new('Rig')); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for n, (p, a, b) in S['bones'].items():
    e = arm.data.edit_bones.new(n); e.head, e.tail = Vector(a)*H, Vector(b)*H; e.roll = 0
    if p: e.parent = arm.data.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT'); names = list(S['bones'])
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
for n in S.get('noauto', ()): arm.data.bones[n].use_deform = False
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
me = body.data; V = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', V); V = V.reshape(-1, 3)/H
W = np.zeros((len(V), len(names))); gi = {g.index: names.index(g.name) for g in body.vertex_groups}
for v in me.vertices:
    for g in v.groups: W[v.index, gi[g.group]] = g.weight
print('重みなし', int((W.sum(1) < 1e-4).sum()), '/', len(V)); W = S['fix'](V, W, names)
W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
# 手と袴など、つながってしまった面を切り離す
ax = W[:, [names.index(a+q) for a in ('Forearm', 'Hand', 'Fingers') for q in 'LR']].sum(1); lx = W[:, [names.index(a) for a in ('Hips', 'Spine', 'Chest', 'ThighL', 'ThighR', 'ShinL', 'ShinR')]].sum(1)
cl = W[:, [i for i, n in enumerate(names) if n.startswith('Cloth')]].sum(1); ch = W[:, [names.index(a) for a in ('Chest', 'Neck', 'UpperArmL', 'UpperArmR')]].sum(1)
bm = bmesh.new(); bm.from_mesh(me); kill = [f for f in bm.faces if max(ax[v.index] for v in f.verts) > .5 and max(lx[v.index] for v in f.verts) > .5 or max(cl[v.index] for v in f.verts) > .3 and max(ch[v.index] for v in f.verts) > .3]; print('切り離した面', len(kill))
bmesh.ops.delete(bm, geom=kill, context='FACES_ONLY'); bm.to_mesh(me); bm.free(); assert len(me.vertices) == len(W)
# 実際の動きで曲げてみて、引き裂かれる所の重みをまわりとなじませる。髪や布が体に張り付いた面は切り離す
import motion, scipy.sparse as sp
def tris(): me.calc_loop_triangles(); return np.array([t.vertices for t in me.loop_triangles])
MR = motion.Rig(w); poses = [MR.solve(q[int(i)]) for q, _, _ in motion.ALL[w]().values() for i in np.linspace(0, len(q)-1, 6)]; V = V.astype(float); edge = lambda X, T: np.stack([np.linalg.norm(X[T[:, a]]-X[T[:, b]], axis=1) for a, b in ((0, 1), (1, 2), (2, 0))], 1)
def torn(T):
    e0 = edge(V, T); bad = np.zeros(len(T), bool); worst = 0
    for D, Q in poses:
        X = sum(W[:, i, None]*((V-MR.j[n]) @ D[n].T+Q[n]) for i, n in enumerate(names)); e = edge(X, T); bad |= ((e-e0 > 18) & (e > 2*(e0+1))).any(1); worst = max(worst, (e-e0).max())
    return bad, worst
T = tris(); E = np.r_[T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]; Ad = sp.coo_matrix((np.ones(len(E)*2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), shape=(len(V),)*2).tocsr(); Ad.data[:] = 1; Mn = sp.diags(1/np.maximum(Ad.sum(1).A1 if hasattr(Ad.sum(1), 'A1') else np.asarray(Ad.sum(1)).ravel(), 1)) @ Ad
loose = [i for i, n in enumerate(names) if n.startswith(('Hair', 'Cloth'))]; keep = W[:, loose+[i for i, n in enumerate(names) if n.startswith(('Hand', 'Fingers', 'Head'))]].sum(1) > .3
b, x = torn(T); print('裂け面 前', b.sum(), '最大', round(x)); kill = set(np.flatnonzero(b & (np.ptp(W[:, loose].sum(1)[T], axis=1) > .3)) if loose else [])
kv = {tuple(sorted(T[i])) for i in kill}; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[f for f in bm.faces if tuple(sorted(v.index for v in f.verts)) in kv], context='FACES_ONLY'); bm.to_mesh(me); bm.free(); T = tris()
for r in range(8):
    b, x = torn(T)
    if not b.any(): break
    m = np.zeros(len(V)); m[T[b]] = 1
    for _ in range(7): m = np.maximum(m, (Mn @ m > 0)*m.max()*1.)
    for _ in range(3): m = Mn @ m
    m[keep] = 0
    for _ in range(12): W = W*(1-m[:, None])+(Mn @ W)*m[:, None]
    W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
b, x = torn(T); print('切り離し', len(kill), '裂け面 後', b.sum(), '最大', round(x))
body.vertex_groups.clear()
def setw(o, W):
    for i, n in enumerate(names):
        g = o.vertex_groups.new(name=n); k = np.flatnonzero(W[:, i] > 1e-3)
        for j in k: g.add([int(j)], float(W[j, i]), 'REPLACE')
setw(body, W)
for o in extra: setw(o, np.eye(len(names))[[names.index('Head')]*len(o.data.vertices)]); o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm
for n in names: arm.data.bones[n].use_deform = True
# プレビュー用に配列で保存
P, F, U, WW, base = [], [], [], [], 0
for o in [body]+extra:
    m = o.data; m.calc_loop_triangles(); co = np.array([v.co for v in m.vertices], np.float32)/H; li = np.array([l.vertex_index for l in m.loops]); tl = np.array([t.loops for t in m.loop_triangles]); uv = np.array([q.uv for q in m.uv_layers[0].data], np.float32)
    ww = W if o is body else np.eye(len(names))[[names.index('Head')]*len(co)]
    P.append(co[li]); F.append(tl+base); U.append(uv); WW.append(ww[li]); base += len(li)
np.savez(f'{os.environ["WORK"]}/{w}_rig.npz', P=np.concatenate(P), F=np.concatenate(F).astype(np.int32), U=np.concatenate(U), W=np.concatenate(WW).astype(np.float32), names=names)
# 上下に分割
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
cuts = S['cut']; zs = np.array([p.center.z for p in me.polygons])/H
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT')
me.polygons.foreach_set('select', zs < cuts); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT')
ms = [o for o in bpy.data.objects if o.type == 'MESH']; body.name = 'Upper'
for o in ms:
    if o.name.startswith('Body'): o.name = 'Lower'
print([(o.name, len(o.data.polygons)) for o in ms])
bpy.ops.object.select_all(action='DESELECT')
for o in ms+[arm]: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{ROOT}/art/mesh/{w}.glb', use_selection=True, export_skins=True, export_animations=False, export_image_format='NONE' if False else 'AUTO')
