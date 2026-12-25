"""骨を入れて重みを付け、2万三角形以下に分けて保存する。python tools/rig.py oni|hero"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from skeleton import SK
import bmesh, hand
w = sys.argv[1]; S = SK[w]; H = S['H']; bpy.ops.wm.open_mainfile(filepath=f'{os.environ["WORK"]}/{w}.blend')
body = bpy.data.objects['Body']; _hakama_todo = w == 'hero'; extra = [o for o in bpy.data.objects if o.type == 'MESH' and o is not body]
# 腕（袖）を、脇の下まで胴から切り離す。切り口には面を張る
CUT, PIT = (95.5, 655) if w == 'hero' else (118., 652)
def hakama():
    """袴：丸い膨らみを絞り、縦のひだを彫る。網目が粗いので、先に細かくする"""
    me = body.data; bm = bmesh.new(); bm.from_mesh(me); inr = lambda v: 222 < v.co.z/H < 452 and not (v.co.z/H > 340 and abs(v.co.x/H) > 116)
    for lim in (18, 14.5):
        es = [e for e in bm.edges if e.calc_length()/H > lim and all(inr(v) for v in e.verts)]; bmesh.ops.subdivide_edges(bm, edges=es, cuts=1, use_grid_fill=False); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(min(1, max(0, (x-a)/(b-a)))); n = 0
    for v in bm.verts:
        x, y, z = v.co/H
        if not inr(v) or (z > 340 and abs(x) > 112): continue
        m = 1 if x > 0 else -1; u = x*m-66; t = y+8; g = ss(z, 222, 285)*(1-ss(z, 375, 450)); th = math.atan2(t, u); r = math.hypot(u, t)
        if r < 25: continue
        ph = th*13/math.pi+.5*math.sin(3*th+m)+.25*math.sin(z/47+2*th); tri = abs((ph % 2)-1)*2-1; pl = tri*4.6*ss(z, 225, 262)*(1-ss(z, 400, 450))*(1 if u > -40 else .3)
        k = (r+pl)/r; u, t = u*(1-.07*g)*k, t*(1-.21*g)*k; v.co = ((66+u)*m*H, (t-8)*H, v.co.z); n += 1
    for _ in range(5): bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if 378 < v.co.z/H < 446 and not (v.co.z/H > 340 and abs(v.co.x/H) > 112)], factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=False)      # 腰板の下の段差をならす
    bm.to_mesh(me); bm.free(); me.update(); print('袴の点', n, '面', len(me.polygons))
if _hakama_todo: hakama()
def part():
    me = body.data; bm = bmesh.new(); bm.from_mesh(me); uvl = bm.loops.layers.uv.active; lay = bm.verts.layers.int.new('side'); nc = 0; own = {}
    for sg in (1, -1):
        geo = [f for f in bm.faces if min(v.co.z for v in f.verts)/H < PIT and max(v.co.z for v in f.verts)/H > 520 and min(v.co.x*sg for v in f.verts)/H < CUT < max(v.co.x*sg for v in f.verts)/H]
        es = {e for f in geo for e in f.edges}; vs = {v for f in geo for v in f.verts}; bmesh.ops.bisect_plane(bm, geom=geo+list(es)+list(vs), dist=1e-6, plane_co=(sg*CUT*H, 0, 0), plane_no=(1, 0, 0))
        on = lambda v: abs(v.co.x*sg/H-CUT) < .02 and v.co.z/H > 520
        cut = [e for e in bm.edges if on(e.verts[0]) and on(e.verts[1]) and max(v.co.z for v in e.verts)/H < PIT and len(e.link_faces) == 2]; bmesh.ops.split_edges(bm, edges=cut)
        be = [e for e in bm.edges if e.is_boundary and on(e.verts[0]) and on(e.verts[1])]
        for side in (1, -1):      # 切り口のふた：高さごとに、いちばん前と後ろの点をつなぐ。布のひだは、ふたの裏に隠れる
            vs = list({v for e in be if (e.link_faces[0].calc_center_median().x*sg/H-CUT)*side > 0 for v in e.verts}); Yv, Zv = np.array([v.co.y for v in vs])/H, np.array([v.co.z for v in vs])/H
            near = [f for f in bm.faces if 6 < (f.calc_center_median().x*sg/H-CUT)*side < 45 and 535 < f.calc_center_median().z/H < PIT+10]; nc_ = np.array([f.calc_center_median() for f in near])/H; nu = [[l[uvl].uv.copy() for l in f.loops][:3] for f in near]; rows = []
            zg = np.arange(Zv.min(), Zv.max()+7, 7.); ed = []
            for m_ in (-1, 1):      # 前（後ろ）の輪郭。点のない高さは飛ばし、ひだで大きく引っ込んだ点は使わない
                kk = [k[(Yv[k]*m_).argmax()] for z in zg for k in [np.flatnonzero(np.abs(Zv-z) <= 3.5)] if len(k)]; kk = [i for i in kk if Yv[i]*m_ >= np.interp(Zv[i], zg, [max([Yv[j]*m_ for j in kk if abs(Zv[j]-z) < 22] or [-999]) for z in zg])-14]; ed.append(sorted(set(kk), key=lambda i: Zv[i]))
            for z in zg:
                a, b = (vs[min(e, key=lambda i: abs(Zv[i]-z))] for e in ed)
                if rows and rows[-1][0].co == a.co and rows[-1][-1].co == b.co: continue
                if a is b: continue
                r = []
                for v in (a, b):
                    if own.setdefault(v, side) != side: v = bm.verts.new(v.co, v); own[v] = side
                    r.append(v)
                mid = []
                for t in np.linspace(0, 1, 7)[1:-1]: v = bm.verts.new(r[0].co.lerp(r[1].co, t), r[0] if t < .5 else r[1]); own[v] = side; mid.append(v)
                rows.append([r[0]]+mid+[r[1]])
            for p, q in zip(rows, rows[1:]):
                for i in range(6):
                    for T in ((p[i], p[i+1], q[i+1]), (p[i], q[i+1], q[i])):
                        if len(set(T)) < 3 or (T[1].co-T[0].co).cross(T[2].co-T[0].co).length < 1e-9: continue
                        if (T[1].co-T[0].co).cross(T[2].co-T[0].co).x*sg*side > 0: T = T[::-1]
                        try: f = bm.faces.new(T)
                        except ValueError: continue
                        f.smooth = True; nc += 1; u = nu[np.linalg.norm(nc_-np.array(f.calc_center_median())/H, axis=1).argmin()]
                        for l, x in zip(f.loops, u): l[uvl].uv = x
    for v in bm.verts:
        x = [abs(f.calc_center_median().x)/H-CUT for f in v.link_faces]; v[lay] = own[v] > 0 if v in own else 1 if x and np.mean(x) > 0 else 0
    side = np.array([v[lay] for v in bm.verts]); bm.to_mesh(me); bm.free(); me.update(); print('脇の切り離し 面', nc); return side.astype(bool)
arm = bpy.data.objects.new('Rig', bpy.data.armatures.new('Rig')); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for n, (p, a, b) in S['bones'].items():
    e = arm.data.edit_bones.new(n); e.head, e.tail = Vector(a)*H, Vector(b)*H; e.roll = 0
    if p: e.parent = arm.data.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT'); names = list(S['bones'])
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); arm.select_set(True); bpy.context.view_layer.objects.active = arm
for n in S.get('noauto', ()): arm.data.bones[n].use_deform = False
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
ARM = part()
me = body.data; V = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', V); V = V.reshape(-1, 3)/H
W = np.zeros((len(V), len(names))); gi = {g.index: names.index(g.name) for g in body.vertex_groups}
for v in me.vertices:
    for g in v.groups: W[v.index, gi[g.group]] = g.weight
print('重みなし', int((W.sum(1) < 1e-4).sum()), '/', len(V)); W = S['fix'](V, W, names)
# 脇より下は、腕は腕だけ・胴は胴だけで動かす
ac = [i for i, n in enumerate(names) if n.startswith(('UpperArm', 'Forearm', 'Hand'))]
ARM &= (V[:, 2] > 538) | ((np.abs(V[:, 0]) > (120 if w == 'hero' else 133)) & (W[:, ac].sum(1) > .5))      # 腰の布は腕に数えない
bc = [names.index(n) for n in ('Hips', 'Spine', 'Chest', 'Neck')]; fz = np.clip((PIT+6-V[:, 2])/34, 0, 1); fz = fz*fz*(3-2*fz)*(V[:, 2] > 335)
def apart():      # 腕と胴の重みを分ける
    for k, cols, to in ((ARM, bc, None), (~ARM, ac, 'Chest')):
        mv = W[np.ix_(k, cols)]*fz[k][:, None]; W[np.ix_(k, cols)] -= mv
        if to: lo_ = V[k][:, 2] < 538; W[k, names.index(to)] += mv.sum(1)*~lo_; W[k, names.index('Hips')] += mv.sum(1)*lo_
        else:
            for q, sg in (('L', 1), ('R', -1)): z = V[k][:, 0]*sg > 0; ii = np.flatnonzero(k)[z]; W[ii, names.index('UpperArm'+q)] += mv.sum(1)[z]
apart()
W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
# 手と袴など、つながってしまった面を切り離す
ax = W[:, [names.index(a+q) for a in ('Forearm', 'Hand', 'Fingers') for q in 'LR']].sum(1); lx = W[:, [names.index(a) for a in ('Hips', 'Spine', 'Chest', 'ThighL', 'ThighR', 'ShinL', 'ShinR')]].sum(1)
cl = W[:, [i for i, n in enumerate(names) if n.startswith('Cloth')]].sum(1); ch = W[:, [names.index(a) for a in ('Chest', 'Neck', 'UpperArmL', 'UpperArmR')]].sum(1)
low = V[:, 2] < PIT-30; bm = bmesh.new(); bm.from_mesh(me); st_ = [f for f in bm.faces if all(low[v.index] for v in f.verts) and len({bool(ARM[v.index]) for v in f.verts}) > 1]; print('腕と胴をまたぐ面', len(st_), np.array([np.mean([V[v.index] for v in f.verts], 0) for f in st_]).round().tolist()[:6]); bmesh.ops.delete(bm, geom=st_, context='FACES_ONLY'); kill = [f for f in bm.faces if max(ax[v.index] for v in f.verts) > .5 and max(lx[v.index] for v in f.verts) > .5 or max(cl[v.index] for v in f.verts) > .3 and max(ch[v.index] for v in f.verts) > .3]; print('切り離した面', len(kill))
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
loose = [i for i, n in enumerate(names) if n.startswith(('Hair', 'Cloth'))]; keep = W[:, loose+[i for i, n in enumerate(names) if n.startswith(('Hand', 'Fingers', 'Head', 'Thumb'))]].sum(1) > .3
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
    apart()
    W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
b, x = torn(T); print('切り離し', len(kill), '裂け面 後', b.sum(), '最大', round(x))
# 肘と膝：骨の中ほどは曲げず、関節の所だけで折る。前腕のひねりは手首へ向けて少しずつ
N_ = names.index; J = {n: np.array(q[1], float) for n, q in S['bones'].items()}
def hinge(a, b, c, wd):
    ia, ib = N_(a), N_(b); t = W[:, ia]+W[:, ib]; n = (J[b]-J[a])/np.linalg.norm(J[b]-J[a])+(J[c]-J[b])/np.linalg.norm(J[c]-J[b]); n /= np.linalg.norm(n); u = np.clip((V-J[b]) @ n/wd*.5+.5, 0, 1); u = u*u*(3-2*u); W[:, ia] = t*(1-u); W[:, ib] = t*u
for q in 'LR':
    hinge('Thigh'+q, 'Shin'+q, 'Foot'+q, 46 if w == 'hero' else 30)
if w == 'hero':      # 袴の布は、前後左右の揺れる骨に預ける
    for q, m in (('L', 1), ('R', -1)):
        k = (V[:, 0]*m > 0) & (V[:, 2] > 235) & (V[:, 2] < 440); st_ = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); u, t = V[:, 0]*m-66, V[:, 1]+8; r = np.hypot(u, t)+1e-6; c_, s_ = u/r, t/r; tot = (W[:, N_('Thigh'+q)]+W[:, N_('Shin'+q)])*k; a = tot*.85*st_(V[:, 2], 238, 300)*(1-st_(V[:, 2], 355, 440)); f = a/(tot+1e-9)
        for n in ('Thigh', 'Shin'): W[:, N_(n+q)] *= 1-f
        for n, x in (('F', np.maximum(-s_, 0)**2), ('B', np.maximum(s_, 0)**2), ('O', np.maximum(c_, 0)**2), ('I', np.maximum(-c_, 0)**2)): W[:, N_('Hk'+n+q)] = a*x
    W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
wr = S['wrist']; sd = np.sign(V[:, 0]); oldhand = (np.abs(V[:, 0]) > wr[0]) & (V[:, 2] < wr[1]) & (V[:, 2] > wr[2])
for q, sg in (('L', 1), ('R', -1)):
    fo = N_('Forearm'+q); a, b, c = J['UpperArm'+q], J['Forearm'+q], J['Hand'+q]; k = sd == sg; st = lambda x: np.clip(x, 0, 1)**2*(3-2*np.clip(x, 0, 1))
    z = (W[:, fo]+W[:, N_('Hand'+q)]+W[:, N_('Fingers'+q)])*k; za = W[:, N_('UpperArm'+q)]*k; t = z+za; W[k, N_('Hand'+q)] = W[k, N_('Fingers'+q)] = 0
    d1, d2 = (b-a)/np.linalg.norm(b-a), (c-b)/np.linalg.norm(c-b); n = d1+d2; n /= np.linalg.norm(n); s_ = (V-b) @ n; ro = 26. if w == 'hero' else 34.; g1, g2 = st((s_/ro+.62)/.60), st((s_/ro-.02)/.60)      # 上腕→肘→前腕
    up, el, lo = t*(1-g1), t*(g1-g2), t*g2; W[k, N_('Elbow'+q)] = el[k]
    def spread(tot, u, bones, xs):
        for i, B_ in enumerate(bones):
            v = np.interp(u, xs, np.eye(len(xs))[i]); W[k, N_(B_+q)] = (tot*v)[k]
    spread(up, (V-a) @ d1/np.linalg.norm(b-a), ('UTwA', 'UTwB', 'UpperArm'), (.10, .45, .80)); spread(lo, (V-b) @ d2/np.linalg.norm(c-b), ('Forearm', 'FTwA', 'FTwB', 'FTwist'), (.22, .45, .68, .90))
bm = bmesh.new(); bm.from_mesh(me); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(oldhand[v.index] for v in f.verts)], context='FACES_ONLY')
# 古い手の切れ端を捨てる
bmesh.ops.delete(bm, geom=[f for f in bm.faces if sum(oldhand[v.index] for v in f.verts) > 1 and min(v.co.z for v in f.verts)/H < wr[1]-14], context='FACES_ONLY'); seen = set(); junk = []
for f0 in bm.faces:
    if f0 in seen: continue
    st, comp = [f0], []; seen.add(f0)
    while st:
        f = st.pop(); comp.append(f)
        for e in f.edges:
            for g in e.link_faces:
                if g not in seen: seen.add(g); st.append(g)
    if len(comp) < 160 and not all(abs(abs(v.co.x/H)-CUT) < .3 for f in comp[:5] for v in f.verts): junk += comp
bmesh.ops.delete(bm, geom=junk, context='FACES_ONLY'); print('切れ端', len(junk))
be = [e for e in bm.edges if e.is_boundary and not all(abs(abs(v.co.x/H)-CUT) < .3 and 515 < v.co.z/H < PIT+2 for v in e.verts) and not all(abs(v.co.x/H) > wr[0]-6 and wr[1]-16 < v.co.z/H < wr[1]+16 for v in e.verts)]; r = bmesh.ops.holes_fill(bm, edges=be, sides=40); uvl = bm.loops.layers.uv.active; nf = bmesh.ops.triangulate(bm, faces=r['faces'])['faces']
new = set(nf)
old = [f for f in bm.faces if f not in new and len(f.verts) == 3]; oc = np.array([f.calc_center_median() for f in old])/H if nf else None
import cv2 as cv_; tx_ = cv_.imread(f'{ROOT}/art/tex/{w}_color.jpg').astype(float); n_ = tx_.shape[0]
def tone(f): u = np.mean([l[uvl].uv for l in f.loops], 0); return tx_[int(np.clip((1-u[1])*n_, 0, n_-1)), int(np.clip(u[0]*n_, 0, n_-1))]
tone_ = np.array([tone(f) for f in old]) if nf else None
for f in nf:      # 色は、少し離れた布の面から借りる（まわりといちばん近い明るさの所）
    c = np.array(f.calc_center_median())/H; dd = np.linalg.norm(oc-c, axis=1); rim_ = np.median(tone_[(dd > 14) & (dd < 45)], 0) if ((dd > 14) & (dd < 45)).any() else tone_[dd.argmin()]; g = old[np.where((dd > 20) & (dd < 90), np.abs(tone_-rim_).sum(1), 1e9).argmin()]
    for l, m in zip(f.loops, g.loops): l[uvl].uv = m[uvl].uv.copy()
bm.to_mesh(me); bm.free(); assert len(me.vertices) == len(W); print('穴ふさぎ', len(r['faces']))
W[W < np.sort(W, 1)[:, -4][:, None]] = 0; W /= W.sum(1, keepdims=True)
hv, hf, huv, hw = hand.make(w, S['bones']); mat = bpy.data.materials.new(w+'_hand'); mat.use_nodes = True; nt = mat.node_tree; ti = nt.nodes.new('ShaderNodeTexImage'); ti.image = bpy.data.images.load(f'{ROOT}/art/tex/{w}_hand_color.jpg'); bs = nt.nodes['Principled BSDF']; nt.links.new(ti.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .62; hands = []
for q, m in (('L', 1), ('R', -1)):
    hm = bpy.data.meshes.new('Hand'+q); T_ = hf if m > 0 else hf[:, ::-1]; U_ = huv if m > 0 else huv[:, ::-1]; hm.from_pydata((hv*[m, 1, 1]*H).tolist(), [], T_.tolist()); ul = hm.uv_layers.new(name='UVMap'); ul.data.foreach_set('uv', U_.astype(np.float32).ravel()); hm.polygons.foreach_set('use_smooth', [True]*len(hf)); hm.materials.append(mat); o = bpy.data.objects.new('Hand'+q, hm); bpy.context.collection.objects.link(o)
    HW = np.zeros((len(hv), len(names))); HW[:, [N_(n+q) for n in ('Hand', 'Fingers', 'Fingers2', 'Thumb', 'FTwist')]] = hw; hands.append((o, HW))
# 脇の切り口まわりは、胴の前の布（肌）と同じ模様を貼る
me.calc_loop_triangles(); uvd = me.uv_layers[0].data; Tq = np.array([p.vertices[:3] for p in me.polygons]); Lq = np.array([p.loop_indices[:3] for p in me.polygons]); Cq = V[Tq].mean(1); Nq = np.cross(V[Tq[:, 1]]-V[Tq[:, 0]], V[Tq[:, 2]]-V[Tq[:, 0]]); Nq /= np.linalg.norm(Nq, axis=1)[:, None]+1e-9
x0_, x1_ = (-82, -46) if w == 'hero' else (-92, -40); fr = (Nq[:, 1] < -.6) & (Cq[:, 0] > x0_-3) & (Cq[:, 0] < x1_+3) & (Cq[:, 2] > 545) & (Cq[:, 2] < 650) & (Cq[:, 1] < 0); X_ = V[Tq[fr]].reshape(-1, 3)[:, [0, 2]]; U_ = np.array([uvd[i].uv for i in Lq[fr].ravel()]); Bm = np.c_[X_, np.ones(len(X_))]; ok = np.ones(len(X_), bool)
best = 0; rg_ = np.random.default_rng(3)      # 絵は何枚かに分かれているので、いちばん広い一枚を選ぶ
for t in rg_.permutation(len(X_)//3)[:300]:
    M_ = Bm[t*3:t*3+3]
    if abs(np.linalg.det(M_)) < 15: continue
    c_ = np.linalg.solve(M_, U_[t*3:t*3+3]); o_ = np.abs(Bm @ c_-U_).max(1) < .004
    if o_.sum() > best: best, ok = o_.sum(), o_
cf = np.linalg.lstsq(Bm[ok], U_[ok], rcond=None)[0]; er = np.abs(Bm[ok] @ cf-U_[ok]).max(1); lo_, hi_ = X_[ok].min(0), X_[ok].max(0); print('模様の範囲', lo_.round(), hi_.round())
print('脇の模様 ずれ', np.median(er).round(5), '使えた割合', ok.mean().round(2)); sd_ = ((np.abs(np.abs(V[Tq][:, :, 0])-CUT) < .3).all(1) | (np.abs(np.abs(Cq[:, 0])-CUT) < 12) & (np.abs(Nq[:, 0]) > .85)) & (Cq[:, 2] > 540) & (Cq[:, 2] < PIT+45)
for i in np.flatnonzero(sd_):
    for v_, l_ in zip(Tq[i], Lq[i]): t = abs((V[v_, 1]/(hi_[0]-lo_[0]-12)) % 2-1); uvd[int(l_)].uv = np.array([lo_[0]+6+(hi_[0]-lo_[0]-12)*t, np.clip(552+80*abs(((V[v_, 2]-540)/80) % 2-1), 552, 632), 1]) @ cf
# 袴に写り込んだ手の色を、まわりの布の色で消す
import cv2; from sculpt import raster; from scipy import ndimage as ndi
tp = f'{ROOT}/art/tex/{w}_color.jpg'; tx = cv2.imread(tp); ts = tx.shape[0]; me.calc_loop_triangles(); li = np.array([l.vertex_index for l in me.loops]); tl = np.array([t.loops for t in me.loop_triangles], np.int32); uv = np.array([q.uv for q in me.uv_layers[0].data], float); leg = W[:, [names.index(n) for n in ('Hips', 'ThighL', 'ThighR', 'ShinL', 'ShinR')]].sum(1)
_, at, fi = raster(np.stack([uv[:, 0]*ts-.5, (1-uv[:, 1])*ts-.5], 1), np.zeros(len(li)), tl, np.c_[V, leg][li].astype(float), ts, ts); lab = cv2.cvtColor(tx, cv2.COLOR_BGR2LAB).astype(int); z0, z1, x0 = (335, 520, 66) if w == 'hero' else (285, 500, 100)
m = (fi >= 0) & (at[..., 2] > z0) & (at[..., 2] < z1) & (np.abs(at[..., 0]) > x0) & (at[..., 3] > .5) & ((lab[..., 1] > (133 if w == 'hero' else 146)) | ((lab[..., 0] > 110) if w == 'hero' else False)); m |= (w == 'oni') & (fi >= 0) & (at[..., 2] > 435) & (at[..., 2] < 512) & (np.abs(at[..., 0]) > 100) & (at[..., 3] > .5) & (lab[..., 1] > 134); ax = np.abs(at[..., 0]); m |= (fi >= 0) & (((at[..., 2] > 526) & (at[..., 2] < 556) & (ax > 138) & (at[..., 1] < 25) & (lab[..., 0] < 62)) if w == 'hero' else ((at[..., 2] > 545) & (at[..., 2] < 700) & (ax > 80) & (at[..., 3] < .3) & (lab[..., 2] < 131) & (lab[..., 1] < 140)))      # 肘の内側の黒い影（主人公）と、わきの灰色（鬼）
m = ndi.binary_dilation(ndi.binary_opening(m, iterations=1), iterations=7); print('塗り直し', int(m.sum()))
idx = ndi.distance_transform_edt(m | (fi < 0), return_distances=False, return_indices=True); cl = tx[tuple(idx)].astype(np.float32); nb = np.random.default_rng(1).normal(0, 1, m.shape); nb = ndi.gaussian_filter(nb, 2); nb /= nb.std(); so = ndi.gaussian_filter(m.astype(np.float32), 2)[..., None]; cl = cv2.GaussianBlur(cl, (0, 0), 5)*(1+.09*nb[..., None]); tx = tx*(1-so)+cl*so; cv2.imwrite(tp, np.clip(tx, 0, 255).astype(np.uint8), [1, 94]) if m.any() else None
body.vertex_groups.clear()
def setw(o, W):
    for i, n in enumerate(names):
        g = o.vertex_groups.new(name=n); k = np.flatnonzero(W[:, i] > 1e-3)
        for j in k: g.add([int(j)], float(W[j, i]), 'REPLACE')
setw(body, W)
for o in extra: setw(o, np.eye(len(names))[[names.index('Head')]*len(o.data.vertices)]); o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm
for o, HW in hands: setw(o, HW); o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm
for n in names: arm.data.bones[n].use_deform = True
# プレビュー用に配列で保存
P, F, U, WW, base = [], [], [], [], 0
for o in [body]+extra+[h[0] for h in hands]:
    m = o.data; m.calc_loop_triangles(); co = np.array([v.co for v in m.vertices], np.float32)/H; li = np.array([l.vertex_index for l in m.loops]); tl = np.array([t.loops for t in m.loop_triangles]); uv = np.array([q.uv for q in m.uv_layers[0].data], np.float32)
    hh = [h[1] for h in hands if h[0] is o]; uv = uv+[1, 0] if hh else uv; ww = W if o is body else hh[0] if hh else np.eye(len(names))[[names.index('Head')]*len(co)]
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
