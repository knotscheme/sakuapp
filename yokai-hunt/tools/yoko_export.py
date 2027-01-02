"""陽子をゲームの形にまとめる：$WORK/yoko_final.npz（形）＋yoko_rig.npz（重み）＋無銘の刀と鞘 → art/rbx/yoko.glb と絵、指の表 rbx/src/shared/HandsYoko.luau
WORK=… python tools/yoko_export.py。髪は裏の面も入れる（ゲームは裏を描かない）。描く順は並べた順なので、内の束→外の束。hero_export.py と同じ骨の置き方"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_poze as PZ      # 仕上げの骨（shiage）を先に掛ける
from kit import *
import cv2, body_base as B, yoko_sk as Y
A = np.array; H = 1/532.; OUT = f'{ROOT}/art/rbx'; CAP = 19000; FK = PZ.R.FUKU; MOTO = FK == 'final'; NA = 'yoko' if MOTO else 'yoko_'+FK      # FUKU=名 で着せ替え：$WORK/yoko_名.npz → yoko_名.glb と、服の絵だけ（顔・髪・小物の絵は制服と同じ物を使う）
n = PZ.Ningyo(); k = np.load(n.npz); V, F, N, uv, fp, W = k['V'].astype(float), k['F'], k['N'].astype(float), k['uv'].astype(float), k['fpart'], n.W.copy(); pn, tex = [str(x) for x in k['names']], [str(x) for x in k['tex']]; names = n.names; rest = {a: A(b, float)*H for a, b in zip(names, n.rest)}
use = [a for i, a in enumerate(names) if W[:, i].sum() > 1e-6]
FING = ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky')
def oya(a):
    if a[:4] in ('Ushi', 'Yoko', 'Hoho', 'Suso') and a[-1] != '0' or a[:4] == 'Suka' and a[-1] != '0': return a[:-1]+str(int(a[-1])-1)
    if a[:4] == 'Suso': return 'Hips'
    if a[:4] == 'Suka': return n.nu.par[a[:5]]
    if a[:4] in ('Ushi', 'Yoko', 'Hoho') or a[:3] == 'Mae' or a in ('SageA', 'SageB', 'Suzu'): return 'Head'
    q = a[-1]
    if a[:-2] in FING: return 'Hand'+q if a[-2] == '1' else f'{a[:-2]}{int(a[-2])-1}{q}'
    return dict(Spine='Hips', Chest='Spine', Neck='Chest', Head='Neck').get(a) or dict(Sh='Chest', UpperArm='Chest', UTwA='Chest', UTwB='Chest', Forearm='UpperArm', Elbow='UpperArm', FTwA='Forearm', FTwB='Forearm', FTwist='Forearm', Hand='Forearm', Wrist='Forearm', Hip='Hips', Thigh='Hips', Knee='Thigh', Shin='Thigh', Foot='Shin').get(a[:-1], '')+('' if a[:-1] in ('Sh', 'UpperArm', 'UTwA', 'UTwB', 'Hip', 'Thigh') or a == 'Hips' else q)
reset(); bpy.ops.import_scene.gltf(filepath=f'{OUT}/../src/hero_blade.glb'); arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; ws = [o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith(('M_Weapon', 'M_Saya'))]
for o in list(bpy.data.objects):
    if o is not arm and o not in ws: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.data.edit_bones
for b in list(eb):
    if b.name not in ('Root', 'Weapon', 'Saya'): eb.remove(b)
for a in use: b = eb.new(a); b.head = rest[a]; b.tail = rest[a]+[0, 0, .02]
for a in use: p = oya(a); assert not p or p in eb, (a, p); eb[a].parent = eb[p] if p else eb.get('Root')
bpy.ops.object.mode_set(mode='OBJECT'); mats = {}


def part(nm, f, t):
    u, iv = np.unique(f, return_inverse=True); f = iv.reshape(-1, 3).copy(); _, i1 = np.unique(np.sort(f, 1), axis=0, return_index=True); d = np.setdiff1d(np.arange(len(f)), i1); nr = N[u]
    q = f[d].ravel(); f[d] = np.arange(len(q)).reshape(-1, 3)+len(u); u = np.r_[u, u[q]]; nr = np.r_[nr, -nr[q]]      # 二度目に出た面＝裏。点を分けて、向きを逆に
    assert len(f) < 19990, (nm, len(f)); me = bpy.data.meshes.new(nm); me.from_pydata((V[u]*H).tolist(), [], f.tolist()); U = uv[u][f.ravel()].copy(); U[:, 1] = 1-U[:, 1]; me.uv_layers.new().data.foreach_set('uv', U.astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True]*len(f)); me.normals_split_custom_set_from_vertices(nr.tolist())
    o = bpy.data.objects.new(nm, me); bpy.context.collection.objects.link(o); w = W[u]
    for i in np.flatnonzero(w.sum(0) > 0):
        g = o.vertex_groups.new(name=names[i]); j = np.flatnonzero(w[:, i] > 0); r = np.round(w[j, i], 3)
        for v in np.unique(r): g.add(j[r == v].tolist(), float(v), 'REPLACE')
    o.parent = arm; md = o.modifiers.new('a', 'ARMATURE'); md.object = arm; me.materials.append(mats.setdefault(t, bpy.data.materials.new(t))); return o
nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
def split(nm, ids, t):
    o, cur, c = [], [], 0
    for i in ids:
        f = F[fp == i]
        if c+len(f) > CAP and cur: o.append(cur); cur, c = [], 0
        for z in range(0, len(f), CAP):      # 顔（2.3万面）は一つでも越えるので、分ける
            g = f[z:z+CAP]
            if c+len(g) > CAP and cur: o.append(cur); cur, c = [], 0
            cur.append(g); c += len(g)
    o.append(cur); return [part(f'{nm}{j+1}', np.vstack(q), t) for j, q in enumerate(o)]
of = lambda t: [i for i, x in enumerate(tex) if x == t]
obs = split('M_Body', of('body'), 'body')+split('M_Face', of('face'), 'face')+split('M_Extra', of('extra'), 'extra')
# 髪：後ろの束と、前と横の束で分ける（離れた物から描かれるので、後ろから見た時も前から見た時も順が合う）
hang = {i: k['hang'][k['part'] == i][0, 0] for i in of('hair')}; ushi = [i for i in of('hair') if pn[i][:4] == 'fuda' and (pn[i] == 'fuda_us' or pn[i][4:].isdigit() and hang[i] == 0)]; mae = [i for i in of('hair') if i not in ushi]; KAO = A([0., 14.])
far = lambda i: np.linalg.norm(V[F[fp == i]].reshape(-1, 3)[:, :2]-KAO, axis=1).mean(); order = lambda q: sorted(q, key=lambda i: (0 if pn[i][:7] == 'matsuge' else 3 if pn[i] == 'fuda_us' else 2 if pn[i] == 'bangs' else 1, far(i)))
ura = lambda i: np.vstack([F[fp == i][:, ::-1], F[fp == i]]) if pn[i] != 'fuda_us' else F[fp == i]      # 裏の面を先に
for nm, q in (('M_HairB', order(ushi)), ('M_HairF', order(mae))):
    cur, c, j = [], 0, 1
    for f in [ura(i) for i in q]+[None]:
        if f is None or c+len(f) > CAP: obs.append(part(f'{nm}{j}', np.vstack(cur), 'hair')); cur, c, j = [], 0, j+1
        if f is not None: cur.append(f); c += len(f)
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs+ws+[arm]]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/{NA}.glb', use_selection=True, export_skins=True, export_animations=False)
import yoko_kami_muki; yoko_kami_muki.naosu(f'{OUT}/{NA}.glb')      # 髪の表と裏：光を受ける向きを面の表に合わせる
print([(o.name, len(o.data.polygons), len(o.vertex_groups)) for o in obs+ws], '計', sum(len(o.data.polygons) for o in obs), '骨', len(arm.data.bones))
# 絵。余白は無地にし、首の下の肌は形も影も出ない一色にする（立体の影だけで見せる）
for t in ('body', 'face', 'extra', 'hair') if MOTO else ('body',):
    e = 'png' if t == 'hair' else 'jpg'; im = cv2.imread(f'{ROOT}/art/tex/yoko_{t if MOTO else FK}_color.{e}', -1); h, w = im.shape[:2]; s = '' if t == 'body' else '_'+t
    if t != 'hair':
        fill = lambda ids: [cv2.fillConvexPoly(g_, np.round(uv[f]*[w, h]).astype(np.int32), 255) for f in F[np.isin(fp, ids)]] and g_
        g_ = np.zeros((h, w), np.uint8)
        if t == 'face':
            # 首の下（襟から見える所）は、鎖骨の影を消す：首と合わせて「高さだけで決まる色」にするので、形は写らず、境目も出ない
            from sculpt import raster; i_ = [pn.index('neck'), pn.index('mune')]; q = np.isin(fp, i_); z, r, f_ = raster(uv*w-.5, np.zeros(len(uv)), F[q].astype(np.int32), V[:, 2:3], w, h); on = f_ >= 0; Zz = r[..., 0]; mu = on & (np.isin(fp[q], i_[1:])[np.maximum(f_, 0)]); T = im.astype(np.float32); zs = np.arange(700, 782, 2.)
            pick = lambda c: np.median(T[c], 0) if c.sum() > 40 else [np.nan]*3; pr = A([pick(on & (np.abs(Zz-x) < 2) & (mu if x < 752 else ~mu)) for x in zs]); ok = ~np.isnan(pr[:, 0]); pr = np.stack([np.interp(zs, zs[ok], pr[ok, j]) for j in range(3)], 1); import scipy.ndimage as ni; pr = ni.gaussian_filter1d(pr, 4, axis=0, mode='nearest')
            k_ = np.where(mu, 1., np.clip((775-Zz)/18, 0, 1))[..., None]; C_ = np.stack([np.interp(Zz, zs, pr[:, j]) for j in range(3)], -1); T = np.where(on[..., None], T*(1-k_)+C_*k_, T); g = on.astype(np.uint8); d = cv2.dilate(g, np.ones((9, 9), np.uint8)) > 0; bl = cv2.GaussianBlur(T*g[..., None], (0, 0), 4)/(cv2.GaussianBlur(g.astype(np.float32), (0, 0), 4)[..., None]+1e-4); T[d & ~on] = bl[d & ~on]; im = T.clip(0, 255).astype(np.uint8); c = pr[5]; MUNE = mu
        if t == 'face':      # 目のまわりの、見えない所の赤茶を消す（目の絵だけが赤い中に浮いて見えないように）
            y0, y1, x0, x1 = [int(v_*h) for v_ in (.36, .535, .83, .985)]; q = im[y0:y1, x0:x1].astype(np.float32); u_ = q.mean(2, keepdims=True); k_ = np.clip((120-q.max(2, keepdims=True))/40, 0, 1)*.75; im[y0:y1, x0:x1] = q*(1-k_)+u_*k_
        m = cv2.dilate(fill(of(t)), np.ones((25, 25), np.uint8)); im[m == 0] = (70, 72, 74) if t != 'face' else c
    cv2.imwrite(f'{OUT}/{NA}{s}_color.{e}', im, [1, 95] if e == 'jpg' else [])
    for a in ('normal', 'rough'):
        q = cv2.imread(f'{ROOT}/art/tex/yoko_{t if MOTO else FK}_{a}.png')
        if t == 'face' and a == 'normal': q[cv2.dilate(cv2.resize(MUNE.astype(np.uint8), q.shape[1::-1], interpolation=cv2.INTER_NEAREST), np.ones((9, 9), np.uint8)) > 0] = (255, 128, 128)
        cv2.imwrite(f'{OUT}/{NA}{s}_{a}.png', cv2.resize(q, (1024, 1024), interpolation=cv2.INTER_AREA))
if not MOTO: sys.exit()
# 指の曲がりの表（名無しと同じ並び）
C = A([[-1., 0, 0], [0, 0, 1], [0, 1, 0]]); L = []; I3 = np.eye(3)
for g in ('relax', 'sup', 'saya', 'main'):
    for q in 'LR':
        D, P = {'Hand'+q: I3}, {'Hand'+q: A(n.sk.rest('Hand'+q), float)}; n.sk.fingers(D, P, q, n.G[g]); row = []
        for f in FING:
            for i in (1, 2, 3): b = f'{f}{i}{q}'; p = oya(b); R = C @ (D[p].T @ D[b]) @ C.T; t = C @ (D[p].T @ (P[b]-P[p]))*H; row.append('CFrame.new('+', '.join(f'{x:.5f}' for x in [*t, *R.ravel()])+')')
        L.append(f'\t{g}{q} = {{ '+', '.join(row)+' },')
open(f'{ROOT}/rbx/src/shared/HandsYoko.luau', 'w').write('-- tools/yoko_export.py が書く。陽子の指の節ごとの、親から見た位置と曲がり（m）。並びは Hands と同じ\nreturn {\n'+'\n'.join(L)+f'\n\tgrip = {.1}, knee = {B.KNEE*H:.5f}, hiza = {B.HIZA*H:.5f},\n}}\n')
