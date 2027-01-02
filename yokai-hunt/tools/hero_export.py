"""新しい主人公を Roblox 用にまとめる。素体と服（$WORK/nanashi_parts.npz, nanashi_rig.npz）＋刀と鞘（前の hero.glb から） → art/rbx/hero.glb
指の形の表は rbx/src/shared/Hands.luau へ。python tools/hero_export.py [出力名] [parts] [rig]"""
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, body_base as B
A = np.array; WORK = os.environ['WORK']; H = SK_H = 1.70/905; OUT = f'{ROOT}/art/rbx'; name = sys.argv[1] if len(sys.argv) > 1 else 'hero'; src = sys.argv[2] if len(sys.argv) > 2 else 'nanashi'
k = np.load(f'{WORK}/{src}_parts.npz'); r = np.load(f'{WORK}/{src}_rig.npz'); V, F, N, uv, W, names = (r if 'V' in r else k)['V'], k['F'], (r if 'N' in r else k)['N'], k['uv'], r['W'], [str(x) for x in r['names']]; pn = [str(x) for x in k['names']]; tex = [str(x) for x in k['tex']]
HB = {'Thumb': 5, 'Index': 4}; G = json.load(open(f'{ROOT}/art/base/grips.json')); H5 = B.rig()[5]; sk = B.Skin(V, W, H5, G)
PAR = {**{f'{n}1{q}': 'Hand'+q for n in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky') for q in 'LR'}, **{f'{n}{i}{q}': f'{n}{i-1}{q}' for n in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky') for i in (2, 3) for q in 'LR'}, **{f'{a}{q}': b+(q if b not in ('Chest', 'Hips') else '') for a, b in (('Sh', 'Chest'), ('Hip', 'Hips'), ('Knee', 'Thigh'), ('Wrist', 'Forearm'), ('Hiza', 'Shin')) for q in 'LR'}}
if src != 'nanashi':
    import importlib
    TB = importlib.import_module(src+'_rig').table(r); PAR.update({n: t[0] for n, t in TB.items()}); B.J.update({n: A(t[1], float) for n, t in TB.items()})
for n in ('HandL', 'HandR', 'Index3L', 'Index3R', 'FootL', 'FootR'):      # 腕を開いた形のまま書き出すと、手が伸びて崩れる。骨から離れていたら止める
    m = W[:, names.index(n)] > .6; d = np.linalg.norm(V[m]-sk.rest(n), axis=1).max()*H; assert d < (.25 if 'Foot' in n else .13), (n, '骨から離れている', round(float(d), 3))
new = [n for n in names if n in PAR]; base = f'{OUT}/../src/hero_blade.glb'      # 刀と鞘だけの控え
if not os.path.exists(base): import shutil; shutil.copy(f'{OUT}/hero.glb', base)
reset(); bpy.ops.import_scene.gltf(filepath=base); arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
for o in list(bpy.data.objects):
    if o.type == 'MESH' and not o.name.startswith(('M_Weapon', 'M_Saya')): bpy.data.objects.remove(o)
ws = [o for o in bpy.data.objects if o.type == 'MESH']
for o in [o for o in bpy.data.objects if o.type == 'EMPTY']: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); eb = arm.data.edit_bones
miss = [n for n in names if n not in eb and n not in PAR]; assert not miss, miss
for n in new: p = A(sk.rest(n))*H; b = eb.new(n); b.head = p; b.tail = p+[0, 0, .02]
for n in new: eb[n].parent = eb[PAR[n]]
bpy.ops.object.mode_set(mode='OBJECT'); mats = {}
# 布の奥の顔（黒い所）は、口の中の黒い升へ移し、絵の側は肌で埋める。肌の中に黒い穴があるように見える絵を作らない。(x0, x1, y0, y1, 移す先)
FACE = {'uragoromo': (.070, .182, .134, .256, .61, .43), 'guren': (.054, .136, .086, .186, .455, .32)}.get(src)
hid = np.zeros(len(F), bool); skn = np.isin(k['fpart'], [i for i, n in enumerate(pn) if n == 'skin']); ude = np.isin(k['fpart'], [i for i, n in enumerate(pn) if n.startswith('ude_s')])
if FACE:
    im_ = cv2.imread(f'{ROOT}/art/tex/{src}_extra_color.jpg', 0); c_ = uv[F].mean(1); hid = skn & (c_[:, 0] > FACE[0]) & (c_[:, 0] < FACE[1]) & (c_[:, 1] > FACE[2]) & (c_[:, 1] < FACE[3]); t_ = im_[np.clip((uv[F][..., 1]*im_.shape[0]).astype(int), 0, im_.shape[0]-1), np.clip((uv[F][..., 0]*im_.shape[1]).astype(int), 0, im_.shape[1]-1)].min(1); hid &= t_ < 95; print('隠す顔の面', hid.sum())
def part(nm, ids):
    m = np.isin(k['fpart'], ids); f = F[m]; hd = hid[m]; u, iv = np.unique(f, return_inverse=True); f = iv.reshape(-1, 3).copy(); _, i1 = np.unique(np.sort(f, 1), axis=0, return_index=True); d_ = np.setdiff1d(np.arange(len(f)), i1); q_ = f[d_].ravel(); f[d_] = np.arange(len(q_)).reshape(-1, 3)+len(u); u = np.r_[u, u[q_]]; assert len(f) < 19900, (nm, len(f)); me = bpy.data.meshes.new(nm); me.from_pydata((V[u]*H).tolist(), [], f.tolist()); ul = me.uv_layers.new(); li = f.ravel(); U = uv[u][li].copy(); U[np.repeat(hd, 3)] = FACE[4:] if FACE else 0; U[:, 1] = 1-U[:, 1]; ul.data.foreach_set('uv', U.astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True]*len(f)); me.normals_split_custom_set_from_vertices(N[u].tolist())
    o = bpy.data.objects.new(nm, me); bpy.context.collection.objects.link(o); w = W[u]
    for i in np.flatnonzero(w.sum(0) > 0):
        g = o.vertex_groups.new(name=names[i]); q = np.flatnonzero(w[:, i] > 0)
        for v in np.unique(np.round(w[q, i], 3)): g.add(q[np.round(w[q, i], 3) == v].tolist(), float(v), 'REPLACE')
    o.parent = arm; md = o.modifiers.new('a', 'ARMATURE'); md.object = arm; t = 'extra' if nm.startswith('M_Extra') else 'hair' if nm.startswith('M_Hair') else 'body'; mt = mats.setdefault(t, bpy.data.materials.new(t)); me.materials.append(mt); return o
def split(nm, ids, cap=19000):
    """描く部品の数を増やしすぎないよう、上限まで詰める"""
    o, cur, c = [], [], 0
    for i in ids:
        n = int((k['fpart'] == i).sum())
        if c+n > cap: o.append(cur); cur, c = [], 0
        cur.append(i); c += n
    o.append(cur); return [part(f'{nm}{j+1}', q) for j, q in enumerate(o)]
obs = split('M_Body', [i for i, t in enumerate(tex) if t == 'body'])+split('M_Extra', [i for i, t in enumerate(tex) if t == 'extra'])+(split('M_Hair', [i for i, t in enumerate(tex) if t == 'hair']) if 'hair' in tex else [])
if src == 'kaihatsu':      # 開発者は刀を持たない
    for o in ws: bpy.data.objects.remove(o)
    ws = []
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs+ws+[arm]]
bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb', use_selection=True, export_skins=True, export_animations=False); print(name, [(o.name, len(o.data.polygons)) for o in obs+ws], '計', sum(len(o.data.polygons) for o in obs))
for t, s in (('body', ''), ('extra', '_extra')):
    for a, e in (('color', 'jpg'), ('normal', 'png'), ('rough', 'png'), *((('glow', 'png'),) if src == 'guren' else ())):      # glow: 光る所（SurfaceAppearance.EmissiveMaskContent）
        im = cv2.imread(f'{ROOT}/art/tex/{src}_{t}_{a}.{e}'); im = cv2.resize(im, ((2048, 2048) if a == 'normal' and t == 'body' and src == 'shogatsu' else (1024, 1024)), interpolation=cv2.INTER_AREA) if a != 'color' else im
        if a == 'color':      # 使っていない余白は灰色に、口の中の赤は影の色に
            h, w = im.shape[:2]; m = np.zeros((h, w), np.uint8)
            for f in np.flatnonzero(A(tex)[k['part'][F[:, 0]]] == t): cv2.fillConvexPoly(m, np.round(uv[F[f]]*[w, h]+[0, 0]).astype(np.int32), 255)
            m = cv2.dilate(m, np.ones((25, 25), np.uint8)); im[m == 0] = (70, 72, 74)
            if t == 'extra':
                for x0, x1, y0, y1 in {'nanashi': ((.59, .715, .405, .515), (.157, .257, .712, .782)), 'kyubi': ((.511, .618, .352, .440), (.134, .225, .618, .676), (.1, .7, .6755, .6805)), 'shogatsu': ((.452, .536, .310, .384), (.118, .192, .541, .592)), 'uragoromo': ((.562, .658, .394, .466), (.1506, .2321, .6686, .7276)), 'guren': ((.4175, .4929, .2918, .3494), (.1106, .1754, .5042, .5446))}.get(src, ()): im[int(y0*h):int(y1*h), int(x0*w):int(x1*w)] = (22, 22, 24)      # 口の中（外からは見えない）
            if t == 'extra' and FACE:
                fill = lambda fs, g: [cv2.fillConvexPoly(g, np.round(uv[F[f]]*[w, h]).astype(np.int32), 255) for f in np.flatnonzero(fs)] and g
                g = cv2.dilate(fill(hid, np.zeros((h, w), np.uint8)), np.ones((21, 21), np.uint8)); s4 = cv2.resize(im, (w//4, h//4), interpolation=cv2.INTER_AREA); g4 = cv2.resize(g, (w//4, h//4), interpolation=cv2.INTER_NEAREST); fl = cv2.resize(cv2.GaussianBlur(cv2.inpaint(s4, g4, 5, cv2.INPAINT_TELEA), (0, 0), 3), (w, h)); im[g > 0] = fl[g > 0]
                hn = np.isin([names[i] for i in W[F].sum(1).argmax(1)], [n for n in names if n[:-1] in ('Hand', 'Wrist') or n[:-2] in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky')]); z_ = V[F][..., 2].mean(1)
                c_ = uv[F].mean(1); hd_ = (c_[:, 0] < FACE[1]+.03) & (c_[:, 1] < FACE[3]+.13); used = np.zeros((h, w), np.uint8); [cv2.fillConvexPoly(used, np.round(uv[f]*[w, h]).astype(np.int32), 255) for f in F[(A(tex)[k['part'][F[:, 0]]] == t) & (~(skn | ude) | (ude & hn) | (skn & hd_))]]; used = cv2.dilate(used, np.ones((9, 9), np.uint8))
                tg = (skn & ~hd_) | (ude & ~hn); g = fill(tg, np.zeros((h, w), np.uint8)); g[im.max(2) < 40] = 0; n_, lb, st, _ = cv2.connectedComponentsWithStats(cv2.dilate(g, np.ones((13, 13), np.uint8))); mx = im.max(2)
                for q_, (x0, y0, w_, h_, a_) in enumerate(st[1:], 1):      # 首・胸元・腕：形も影も出ない、無地の四角にする
                    if a_ < 400: continue
                    r_ = im[y0:y0+h_, x0:x0+w_]; on_ = (g[y0:y0+h_, x0:x0+w_] > 0) & (lb[y0:y0+h_, x0:x0+w_] == q_); 
                    if on_.sum() > 50: ok_ = (used[y0:y0+h_, x0:x0+w_] == 0) & ((mx[y0:y0+h_, x0:x0+w_] > 45) | on_); md = np.median(r_[on_], 0); r_[ok_] = md+np.random.default_rng(q_).normal(0, 2.5, (int(ok_.sum()), 1))
            if t == 'extra' and src == 'shogatsu':      # 獅子の漆と金：細かい片の間を同じ色で埋め、塗り物の一枚に見せる
                g = np.zeros((h, w), np.uint8); mt = k['mat'][k['part'][F[:, 0]]]
                for f in np.flatnonzero(A(tex)[k['part'][F[:, 0]]] == t): cv2.fillConvexPoly(g, np.round(uv[F[f]]*[w, h]).astype(np.int32), 255)
                g = cv2.dilate(g, np.ones((3, 3), np.uint8))
                for c, q in (((34, 38, 126), ('m_aka',)), ((44, 98, 136), ('m_kin',)), ((38, 40, 44), ('m_mimi',))):
                    P = uv[F[np.isin(mt, q)]].reshape(-1, 2)*[w, h]; x0, y0 = np.maximum(P.min(0).astype(int)-6, 0); x1, y1 = P.max(0).astype(int)+6; r = im[y0:y1, x0:x1]; r[g[y0:y1, x0:x1] == 0] = c
        cv2.imwrite(f'{OUT}/{name}{s}_{a}.{e}', im, [1, 95] if e == 'jpg' else [])
if 'hair' in tex:
    import shutil
    for a in ('color', 'normal', 'rough'): shutil.copy(f'{ROOT}/art/tex/{src}_hair_{a}.png', f'{OUT}/{name}_hair_{a}.png')
if name in ('hero', 'kaihatsu'):
    C = A([[-1., 0, 0], [0, 0, 1], [0, 1, 0]]); L = []; I3 = np.eye(3)
    G.update({k: v for k, v in json.load(open(f'{ROOT}/art/base/pc_grips.json')).items() if k != 'h'})      # パソコンを持つ手
    for g in ('relax', 'sup', 'saya', 'main', 'plate', 'hook', 'type'):
        for q in 'LR':
            D, P = {'Hand'+q: I3}, {'Hand'+q: A(B.J['Hand'+q], float)}; sk.fingers(D, P, q, G[g]); row = []
            for n in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky'):
                for i in (1, 2, 3): b = f'{n}{i}{q}'; p = PAR[b]; R = C @ (D[p].T @ D[b]) @ C.T; t = C @ (D[p].T @ (P[b]-P[p]))*H; row.append('CFrame.new('+', '.join(f'{x:.5f}' for x in [*t, *R.ravel()])+')')
            L.append(f'\t{g}{q} = {{ '+', '.join(row)+' },')
    open(f'{ROOT}/rbx/src/shared/Hands.luau', 'w').write('-- tools/hero_export.py が書く。指の節ごとの、親から見た位置と曲がり（m）。親指・人差し・中・薬・小の順に三節ずつ\nreturn {\n'+'\n'.join(L)+f'\n\tgrip = {.1}, knee = {B.KNEE*H:.5f}, hiza = {B.HIZA*H:.5f},\n}}\n')
if src != 'nanashi':      # 揺れる骨の表（m）。向きは Roblox に合わせて (-x, z, y)
    import dangle as DG, re
    v = lambda p, q=H: '{ '+', '.join(f'{x:.5f}' for x in (-p[0]*q, p[2]*q, p[1]*q))+' }'; L = []
    for n, (up, a, b, kk, c, g, lim, out) in TB.items():
        L.append(f'\t\t{{ name = "{n}", up = "{up}", a = {v(a)}, b = {v(b)}, k = {kk}, c = {c}, g = {g}, lim = {lim}'+(', roll = true' if out == 'roll' else f', out = {v(out, 1)}' if out is not None else '')+(', soft = true' if n[:4] in ('Sode', 'Fusa') else f', hit = "{n[:4]}"' if n[:4] in DG.HIT else '')+(', chest = true, gust = true' if n[:4] == 'Cape' else '')+' },')
    cap = ', '.join(f'{{ "{a}", "{b}", {r0*H:.4f}, {r1*H:.4f}'+(f', "{q[0]}"' if q else '')+' }' for a, b, r0, r1, *q in DG.CAPS[src])
    fp = f'{ROOT}/rbx/src/shared/Dangles.luau'; old = {m[1]: m[0] for m in re.finditer(r'\t(\w+) = \{ cap = .*?\n\t\} \},\n', open(fp).read(), re.S)}; old[src] = '\t'+src+' = { cap = { '+cap+' }, bones = {\n'+'\n'.join(L)+'\n\t} },\n'      # ほかの衣装の分は残す
    open(fp, 'w').write('-- tools/hero_export.py が書く。着せ替えごとの、揺れる骨\nreturn {\n'+''.join(old[n] for n in sorted(old))+'}\n')
