"""小さな敵を軽くし、三面図の絵を焼き付ける。python tools/make_mob.py 名前 → $WORK/mob_名前.blend, art/tex/"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from kit import *
from mob_shape import CFG, sheet
from scipy.spatial import cKDTree
n = sys.argv[1]; WORK = os.environ['WORK']; c = CFG[n]; T = c.get('tex', 1024 if n != 'kamaitachi' else 2048); t0 = time.time(); d = np.load(f'{WORK}/mob_{n}_hi.npz'); S = sheet(n); g = S['ground']
reset(); objs = []
for nm in d['names']:
    v, f, w = d['v_'+nm], d['f_'+nm], float(d['w_'+nm]); o = mesh(str(nm), v, f.tolist()); bpy.context.view_layer.objects.active = o; o.select_set(True)
    if w > 0:
        for _ in range(3):
            k = c['tris']*w/len(o.data.polygons)
            if k > .97: break
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = k; bpy.ops.object.modifier_apply(modifier='d')
    objs.append(o)
for o in objs: o.select_set(True)
bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(64), island_margin=.003, area_weight=.2); bpy.ops.object.mode_set(mode='OBJECT')
P, N, UV, F, I = [], [], [], [], []; b = 0
for q, o in enumerate(objs):
    me = o.data; me.calc_loop_triangles(); L = len(me.loops); co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); li = np.empty(L, np.int32); me.loops.foreach_get('vertex_index', li); uv = np.empty(L*2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); tl = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get('loops', tl); tl = tl.reshape(-1, 3)
    P.append(co[li]); N.append(normals(co.astype(float), li[tl])[li]); UV.append(uv.reshape(-1, 2)); F.append(tl+b); I.append(np.full(L, q, float)); b += L
P, N, UV, F, I = [np.concatenate(a) for a in (P, N, UV, F, I)]; F = F.astype(np.int32); print(n, '三角形', len(F), {o.name: len(o.data.polygons) for o in objs})
_, at, fid = raster(np.stack([UV[:, 0]*T-.5, (1-UV[:, 1])*T-.5], 1).astype(float), np.zeros(len(P)), F, np.c_[P, N, I].astype(float), T, T); on = fid >= 0; pos, nor, ido = at[..., :3][on], at[..., 3:6][on], at[..., 6][on].round().astype(int); nor /= np.linalg.norm(nor, axis=1, keepdims=True)+1e-9; names = [o.name for o in objs]


def load(im, m, e=4):
    m = ndi.binary_erosion(m, iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); return im[tuple(i)].astype(np.float32)


fx = lambda p: (p[:, 0]+c['CX'], g-p[:, 2]); sx = lambda p: (p[:, 1]+c['SY'], g-p[:, 2]); bx = lambda p: (c['BX']-p[:, 0], g-p[:, 2]); nmz_ = np.array(names)[ido]; acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); W_ = 1400 if n in ('kamaitachi', 'tengu') else 1000
for v, k, fn in (('front', 'front', fx), ('left', 'side', sx), ('right', 'side', sx), ('back', 'back', bx)):
    im = load(S[k], S['m_'+k]); ax, s_, sd = VIEWS[v]; uv, dep = project(P.astype(float), v, 1., W_, 1090); zb, _, _ = raster(uv, dep, F, np.zeros((len(P), 1)), W_, 1090); quv, qd = project(pos.astype(float), v, 1., W_, 1090); z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [quv[:, 1], quv[:, 0]], order=1, mode='nearest')
    vis = np.clip(1-(qd-z-6)/6, 0, 1); face = np.clip(-sd*nor[:, 1-ax], 0, 1); w = np.clip((face-.10)/.9, 0, 1)**(3 if v in ('front', 'back') else 3.4)*vis
    if n == 'kamaitachi':      # 体の長い獣：胴は横の絵、顔の正面だけ前の絵。刃と尾も横から
        y = pos[:, 1]; w *= {'front': np.where(np.abs(nor[:, 0]) < .8, np.clip((-110-y)/60, .003, 1), .003), 'back': np.clip((y-190)/60, .003, 1)*(pos[:, 2] > 205)}.get(v, 1.)
        w = np.where(np.char.startswith(A_ := np.array(names)[ido], 'Sickle') & (v in ('front', 'back')), 0, w)
    if n == 'katashiro' and v in ('left', 'right'): w = np.where((np.array(names)[ido] == 'Body') & (pos[:, 2] > 400) & (pos[:, 2] < 800), w*.0005, w)       # 横の絵は袖で隠れている
    if n == 'gaki' and v in ('left', 'right'): q = pos[:, 1]+c['SY']; b_ = np.array(names)[ido] == 'Body'; arm = b_ & (pos[:, 2] > 300) & (pos[:, 2] < 720) & (q > 215) & (q < 435) | b_ & (pos[:, 2] > 430) & (pos[:, 2] < 640) & (pos[:, 0] > 25); w = np.where(arm, w*.0005, w)
    if 'face' in c:      # 村人：横の絵の腕は、胴には写さない。腕には、胴の絵を写さない。顔は正面を強く
        nm_ = np.array(names)[ido]; q = pos[:, 1]+c['SY']; hx = q-c['SY']
        if v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 2] > 405) & (pos[:, 2] < 850) & (hx > -62) & (hx < 95), w*.0005, w); w = np.where((nm_ == 'Head') & (pos[:, 1] < c['face'][2]+34), w*.25, w)
        else: w = np.where((nm_ == 'Body') & (pos[:, 2] > 420) & (pos[:, 2] < 830) & (np.abs(nor[:, 1]) < .5), 0, w)
        if v == 'front': w = np.where(np.char.startswith(nm_, 'Arm') & (np.abs(pos[:, 0]) < 118), w*.001, w)
    if n == 'karakasa' and v in ('left', 'right'): q = pos[:, 1]+c['SY']; arm = np.isin(np.array(names)[ido], ('Shade', 'Ribs')) & (pos[:, 2] < 760) & (q > 150) & (q < 330); w = np.where(arm, w*.0005, w)
    x, y = fn(pos); im_ = im
    if 'arm' in c:      # 二章から：横の絵で、腕が隠している胴には写さない
        nm_ = nmz_; is_arm = np.char.startswith(nm_, 'Arm')
        if v in ('left', 'right'): ya = np.interp(pos[:, 2], *zip(*c['arm'])); hid = ~is_arm & (nm_ != 'Tongue') & (np.abs(pos[:, 1]-ya) < c['aw']) & (pos[:, 2] > c['arm'][0][0]) & (pos[:, 2] < c['arm'][-1][0]); w = np.where(hid & ((nm_ != 'Head') | (pos[:, 2] < 800)), w*.0005, w)
        if n in ('datara', 'tengu', 'karasu') and v in ('front', 'back'): w = np.where(is_arm & (np.abs(pos[:, 0]) < 100), w*.001, w)
        if n == 'karasu' and v == 'back': w = np.where((nm_ != 'Head') & (np.abs(pos[:, 0]) > 34) & (pos[:, 2] > 590) & (pos[:, 2] < 840), w*.0005, w)
        if n == 'karasu' and v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 1] > 66) & (pos[:, 2] > 560), w*.0005, w)
        if n == 'tengu':
            if v == 'front':      # 前の絵は左手が拝んでいる：左腕は右腕の裏返し、隠れた胴は後ろの絵の同じ袈裟から
                x = np.where(nm_ == 'ArmL', c['CX']-pos[:, 0], x); w = np.where((nm_ == 'Body') & (pos[:, 0] > -30) & (pos[:, 2] > 500) & (pos[:, 2] < 735) & (pos[:, 0] < 215), 0, w)
                k = (nm_ == 'Body') & (pos[:, 0] > -30) & (pos[:, 2] > 500) & (pos[:, 2] < 735) & (nor[:, 1] < -.05); bk_ = load(S['back'], S['m_back']); q_ = np.stack([ndi.map_coordinates(bk_[..., i], [g-pos[k, 2], c['BX']+pos[k, 0]], order=1, mode='nearest') for i in range(3)], 1); wq = np.clip(-nor[k, 1], 0, 1)**2; acc[k] += q_*wq[:, None]; wt[k] += wq
            if v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 1] > 70) & (pos[:, 2] > 560), w*.0005, w)
        if n == 'mokugyo' and v in ('front', 'back'): w = np.where((nm_ == 'Legs') & (np.abs(pos[:, 0]) < 72) & (v == 'front'), 0, w)
    if n == 'kamaitachi' and v in ('left', 'right'):      # 背中の上：横の絵を、背骨から左右へ巻き付けて写す（真横から写すと縞になる）
        up = np.clip((nor[:, 2]-.35)/.3, 0, 1)*(nmz_ == 'Body')*(pos[:, 1] > -300)*(pos[:, 2] > 330); mine = (pos[:, 0] >= 0) == (v == 'left'); y = y+up*np.maximum(62-np.abs(pos[:, 0]), 0)*.9; w = np.where(up > 0, np.where(mine, np.maximum(w, up*.6), w*(1-up)), w)
    acc += np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)*w[:, None]; wt += w
col = acc/np.maximum(wt, 1e-5)[:, None]; good = wt > .012
for q in range(len(names)):      # 見えない所は、同じ部品の近い面から借りる
    k = ido == q; gi = np.flatnonzero(k & good); bad = np.flatnonzero(k & ~good)
    if len(bad) == 0: continue
    if len(gi) < 50: gi = np.flatnonzero(good)
    gi = gi[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*14]).query(np.c_[pos[bad], nor[bad]*14], k=5, workers=1); w = 1/(dd+1.5)**2; col[bad] = (col[gi][ii]*w[..., None]).sum(1)/w.sum(1)[:, None]*.92
nmz = np.array(names)[ido]
if n in ('karasu', 'tengu', 'mokugyo'):      # 背景の灰色を拾った明るい斑点を、まわりの色で埋める
    lu = col.mean(1); k = (col.max(1)-col.min(1) < 26) & (lu > (104 if n != 'mokugyo' else 135)) & np.isin(nmz, ('Body', 'ArmL', 'ArmR', 'Legs', 'Pad') if n != 'karasu' else ('Body', 'ArmL', 'ArmR', 'Head')); k &= ~((n == 'karasu') & (pos[:, 2] > 840) & (pos[:, 1] < -60)); gi = np.flatnonzero(~k)[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*10]).query(np.c_[pos[k], nor[k]*10], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('斑点', int(k.sum()))
if n == 'karakasa':
    from mob_shape import A
    ins = (nmz == 'Shade') & (((nor[:, :2]*(pos[:, :2]-[0, 4])).sum(1)) < 0); lum = col.mean(1, keepdims=True); col = np.where(ins[:, None], np.array([38, 46, 74])*(.55+.45*lum/90), col); k = nmz == 'Shaft'; col[k] = np.array([60, 82, 104])*(.8+.2*np.sin(pos[k, 0]*.5+pos[k, 2]*.013))[:, None]; k = nmz == 'Ribs'; col[k] = np.array([74, 104, 134])*(.82+.08*np.sin(pos[k, 2]*.05+pos[k, 0])[:, None])      # 傘の裏は暗い油紙、骨は竹
    k = nmz == 'Eye'; r = np.hypot(pos[k, 0], pos[k, 2]-706); fr = pos[k, 1] < -92; e = np.clip(1-r/37, 0, 1)[:, None]; base = np.array([196, 200, 200])*(.62+.38*e); ir = np.array([150, 148, 140])*(.9+.08*np.sin(np.arctan2(pos[k, 2]-706, pos[k, 0])*31))[:, None]; m = np.clip((19-r)/2, 0, 1)[:, None]; pu = np.clip((7-r)/2, 0, 1)[:, None]; q = base*(1-m)+ir*m; q = q*(1-pu)+np.array([92, 88, 84])*pu; col[k] = np.where(fr[:, None], q, [120, 124, 150])
if n == 'gaki':      # 腰の椀の後ろの布は、反対側の布を写す
    b_ = nmz == 'Body'; k = b_ & (pos[:, 0] > 66) & (pos[:, 2] > 318) & (pos[:, 2] < 474); gi = np.flatnonzero(b_ & (pos[:, 0] < -40) & (pos[:, 2] > 300) & (pos[:, 2] < 490)); dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*14]).query(np.c_[pos[k]*[-1, 1, 1], nor[k]*[-14, 14, 14]], k=1, workers=1); col[k] = col[gi][ii]
if n == 'katashiro':      # 顔の円盤は正面の絵だけ
    k = (nmz == 'Body') & (pos[:, 1] < -36) & (pos[:, 2] > 858) & (np.hypot(pos[:, 0], pos[:, 2]-945) < 86) & (nor[:, 1] < -.05); im = load(S['front'], S['m_front']); x, y = fx(pos[k]); col[k] = np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)
img = np.zeros((T, T, 3), np.float32); img[on] = np.clip(col, 0, 255); i = ndi.distance_transform_edt(~on, return_distances=False, return_indices=True); img = img[tuple(i)]
gr = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)/255; h = np.clip((gr-ndi.gaussian_filter(gr, 9))+.5*(ndi.gaussian_filter(gr, .8)-ndi.gaussian_filter(gr, 3)), -.16, .16); gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0)/8, cv2.Sobel(h, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(on, iterations=2); gx[~e] = gy[~e] = 0
nm = np.stack([-gx*6, gy*6, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5; ro = np.full((T, T), c['rough'], np.float32)+(gr-.4)*.2; ro[on] = np.where(nmz == 'Eye', .12, np.where(np.char.startswith(nmz, 'Sickle'), .45, ro[on])); ro = np.clip(ro, .08, .95)
cv2.imwrite(f'{ROOT}/art/tex/{n}_color.jpg', np.clip(img, 0, 255).astype(np.uint8), [1, 93]); cv2.imwrite(f'{ROOT}/art/tex/{n}_normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(f'{ROOT}/art/tex/{n}_rough.jpg', (ro*255).astype(np.uint8), [1, 90])
mat = bpy.data.materials.new(n); mat.use_nodes = True; nt = mat.node_tree; bs = nt.nodes['Principled BSDF']
for fn, slot in ((f'{n}_color.jpg', 'Base Color'), (f'{n}_rough.jpg', 'Roughness'), (f'{n}_normal.png', 'Normal')):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{ROOT}/art/tex/{fn}')
    if slot != 'Base Color': t.image.colorspace_settings.name = 'Non-Color'
    if slot == 'Normal': q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], bs.inputs[slot])
    else: nt.links.new(t.outputs[0], bs.inputs[slot])
for o in objs: o.data.materials.clear(); o.data.materials.append(mat)
bpy.ops.wm.save_as_mainfile(filepath=f'{WORK}/mob_{n}.blend')
# 確認用の絵：絵を貼った形を4方向から
tx = img; q = []; W = 1400 if n == 'kamaitachi' else 640
for deg in (0, -50, -90, 180, 130):
    a = np.radians(deg); R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); V = (P-[0, 80*(n == 'kamaitachi'), 0]) @ R.T; nn = N @ R.T; uv, dep = project(V, 'front', .8, 1000 if n == 'kamaitachi' else 560, 860 if n != 'kamaitachi' else 540); zb, o, f = raster(uv, dep, F, np.c_[UV, nn].astype(float), 1000 if n == 'kamaitachi' else 560, 860 if n != 'kamaitachi' else 540)
    cl = np.stack([ndi.map_coordinates(tx[..., i], [(1-o[..., 1])*T-.5, o[..., 0]*T-.5], order=1, mode='nearest') for i in range(3)], 2); l = np.clip(o[..., 2]*-.45-o[..., 3]*.65+o[..., 4]*.6, 0, 1)[..., None]; r = cl*(.45+.75*l); r[f < 0] = (54, 58, 60); q.append(np.clip(r, 0, 255).astype(np.uint8))
cv2.imwrite(f'{WORK}/tex_{n}.jpg', np.hstack(q[:2]+q[3:] if n != 'kamaitachi' else [np.vstack(q[:3])])); print('完了', round(time.time()-t0, 1))
