"""小さな敵を軽くし、三面図の絵を焼き付ける。python tools/make_mob.py 名前 → $WORK/mob_名前.blend, art/tex/"""
import sys, os, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
from kit import *
from mob_shape import CFG, sheet
from ch3_shape import CH3, LEGS
from ch4_shape import CH4
from ch5_shape import CH5; from ch6_shape import CH6; import ch6_paint; from ch7_shape import CH7; import ch7_paint
from npc_shape import NPC as NPC_
from npc5_shape import NPC5; from npc8_shape import P8, view8, paint8, clean8
from scipy.spatial import cKDTree
import nhand
n = sys.argv[1]; WORK = os.environ['WORK']; c = CFG[n]; T = c.get('tex', 1024 if n != 'kamaitachi' else 2048); t0 = time.time(); d = np.load(f'{WORK}/mob_{n}_hi.npz', allow_pickle=True); FX_ = n in ('kitsune', 'shishi', 'shishihead'); OT_ = n in ('mamedanuki', 'nekomata'); S = {} if FX_ else sheet(n); g = 0 if FX_ else S['ground']
reset(); objs = []
for nm in d['names']:
    v, f, w = d['v_'+nm], d['f_'+nm], float(d['w_'+nm]); o = mesh(str(nm), v, f.tolist()); bpy.context.view_layer.objects.active = o; o.select_set(True)
    if w > 0:
        for _ in range(3):
            k = (c['tris']*w if not (n in NPC_ and nm in ('HandL', 'HandR')) else nhand.tris(n))/len(o.data.polygons)
            if k > .97: break
            m = o.modifiers.new('d', 'DECIMATE'); m.ratio = k; bpy.ops.object.modifier_apply(modifier='d')
    objs.append(o)
for o in objs: o.select_set(True)
if n == 'umibozu': import uv7; uv7.layout(n, objs)
else: bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(64), island_margin=.003, area_weight=.2); bpy.ops.object.mode_set(mode='OBJECT')
if n == 'haha':      # 毛束は、一本ずつまっすぐな帯に開く（毛筋が斜めに割れて、粗く見えないように）
    for nm, k_ in (('Head', 1.35), ('Me', 2.2)):      # 顔の正面は、切れ目のない一枚に開く（目や唇の所で割れない）
        me = next(o for o in objs if o.name == nm).data; me.calc_loop_triangles(); C_ = np.array([p.center for p in me.polygons]); N_ = np.array([p.normal for p in me.polygons]); ul = me.uv_layers[0].data; u = np.empty(len(ul)*2, np.float32); ul.foreach_get('uv', u); u = u.reshape(-1, 2); a_ = np.array([p.area for p in me.polygons]); ua = sum(abs((u[t.loops[1]]-u[t.loops[0]])[0]*(u[t.loops[2]]-u[t.loops[0]])[1]-(u[t.loops[2]]-u[t.loops[0]])[0]*(u[t.loops[1]]-u[t.loops[0]])[1])/2 for t in me.loop_triangles); de = np.sqrt(ua/a_.sum())*k_
        f_ = (N_[:, 1] < (-.22 if nm == 'Head' else -.05)) & (C_[:, 1] < (-22 if nm == 'Head' else 0)) & ~((nm == 'Head') & (np.abs(C_[:, 0]) < 16) & (np.abs(C_[:, 2]-900.5) < 6) & (C_[:, 1] > -56.5))
        for p in np.flatnonzero(f_):
            p = me.polygons[p]
            for l in p.loop_indices: v = me.vertices[me.loops[l].vertex_index].co; ul[l].uv = (3+v.x*de, 3+(v.z-900)*de)
    o = next(o for o in objs if o.name == 'Kami'); me = o.data; me.calc_loop_triangles(); b_ = next(q for q in objs if q.name == 'Hair').data; ar = lambda u: abs((u[1, 0]-u[0, 0])*(u[2, 1]-u[0, 1])-(u[2, 0]-u[0, 0])*(u[1, 1]-u[0, 1]))/2
    b_.calc_loop_triangles(); ub = np.empty(len(b_.loops)*2, np.float32); b_.uv_layers[0].data.foreach_get('uv', ub); ub = ub.reshape(-1, 2); den = np.sqrt(sum(ar(ub[list(t.loops)]) for t in b_.loop_triangles)/sum(t.area for t in b_.loop_triangles))*1.5
    q = np.load(f'{WORK}/haha_kami_uv.npy'); V_ = np.array([p.co for p in me.vertices]); G = V_.reshape(-1, 17, 5, 3); wd = np.linalg.norm(np.diff(G, axis=2), axis=3).sum(2).max(1); ln = np.linalg.norm(np.diff(G[:, :, 2], axis=1), axis=2).sum(1); i_ = np.repeat(np.arange(len(G)), 85); uv_ = np.c_[q[:, 1]*wd[i_]+i_*40., q[:, 0]*ln[i_]]*den; li = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', li); me.uv_layers[0].data.foreach_set('uv', uv_[li].astype(np.float32).ravel())
if n == 'nadakichi' or n in P8:      # 顔の絵を細かくする：頭の割り付けだけ 1.7 倍にして、詰め直す
    q = next(o for o in objs if o.name == ('Head' if n != 'oboro_hito' else 'Men')).data.uv_layers[0].data; u = np.empty(len(q)*2, np.float32); q.foreach_get('uv', u); q.foreach_set('uv', u*(1.7 if n != 'oboro_hito' else 2.6)); 
    if n == 'oboro_hito':
        for o in objs:
            if o.name in ('Hair', 'Fusa'): q = o.data.uv_layers[0].data; u = np.empty(len(q)*2, np.float32); q.foreach_get('uv', u); q.foreach_set('uv', u*1.45)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.003, **(dict(rotate_method='CARDINAL') if n == 'haha' else {})); bpy.ops.object.mode_set(mode='OBJECT')
P, N, UV, F, I = [], [], [], [], []; b = 0
for q, o in enumerate(objs):
    me = o.data; me.calc_loop_triangles(); L = len(me.loops); co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); li = np.empty(L, np.int32); me.loops.foreach_get('vertex_index', li); uv = np.empty(L*2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); tl = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get('loops', tl); tl = tl.reshape(-1, 3)
    P.append(co[li]); N.append(normals(co.astype(float), li[tl])[li]); UV.append(uv.reshape(-1, 2)); F.append(tl+b); I.append(np.full(L, q, float)); b += L
P, N, UV, F, I = [np.concatenate(a) for a in (P, N, UV, F, I)]; F = F.astype(np.int32); N = __import__('npc8_haha').awase(P, N, np.array([o.name for o in objs])[I.astype(int)]) if n == 'haha' else N; print(n, '三角形', len(F), {o.name: len(o.data.polygons) for o in objs})
if n in P8:      # 割り付けが重なった小さな面は、よその色が出て黒い三角に見える。すぐ隣のきちんとした面の色を借りる
    uv_ = np.stack([UV[:, 0]*T-.5, (1-UV[:, 1])*T-.5], 1).astype(float); pc, uc = P[F].mean(1), uv_[F].mean(1); bad = np.zeros(len(F), bool)
    for _ in range(3):
        _, at, fid = raster(uv_, np.zeros(len(P)), F[~bad], np.c_[P].astype(float), T, T)
        for w_ in ((1, 1, 1), (3, 1, 1), (1, 3, 1), (1, 1, 3)):
            w_ = np.array(w_)/sum(w_); q = np.einsum('i,fij->fj', w_, uv_[F]).round().astype(int).clip(0, T-1); p_ = np.einsum('i,fij->fj', w_, P[F]); bad |= (fid[q[:, 1], q[:, 0]] >= 0) & (np.linalg.norm(at[q[:, 1], q[:, 0], :3]-p_, axis=1) > 9)
    fi = I[F[:, 0]]; d1, d2 = uv_[F[:, 1]]-uv_[F[:, 0]], uv_[F[:, 2]]-uv_[F[:, 0]]; ar_ = np.abs(d1[:, 0]*d2[:, 1]-d1[:, 1]*d2[:, 0]); big = ~bad & (ar_ > 3)
    for q in np.unique(fi[bad]): k = np.flatnonzero(bad & (fi == q)); g_ = np.flatnonzero(big & (fi == q)); UV[F[k]] = (UV[F[g_]].mean(1)[cKDTree(pc[g_]).query(pc[k])[1]])[:, None]+np.array([[0, 0], [.2, 0], [0, .2]])/T
    b = 0
    for o in objs: L = len(o.data.loops); o.data.uv_layers[0].data.foreach_set('uv', UV[b:b+L].astype(np.float32).ravel()); b += L
    print('隣の色を借りた面', int(bad.sum()))
_, at, fid = raster(np.stack([UV[:, 0]*T-.5, (1-UV[:, 1])*T-.5], 1).astype(float), np.zeros(len(P)), F, np.c_[P, N, I].astype(float), T, T); on = fid >= 0; pos, nor, ido = at[..., :3][on], at[..., 3:6][on], at[..., 6][on].round().astype(int); nor /= np.linalg.norm(nor, axis=1, keepdims=True)+1e-9; names = [o.name for o in objs]


def load(im, m, e=4):
    m = ndi.binary_erosion(m, iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); return im[tuple(i)].astype(np.float32)


fx = lambda p: (p[:, 0]+c['CX'], g-p[:, 2]); sx = lambda p: (p[:, 1]+c['SY'], g-p[:, 2]); bx = lambda p: (c['BX']-p[:, 0], g-p[:, 2]); nmz_ = np.array(names)[ido]; acc = np.zeros((len(pos), 3), np.float32); wt = np.zeros(len(pos), np.float32); W_ = 1400 if n in ('kamaitachi', 'tengu') else 1000
if n in CH7: yy_, xx_ = np.nonzero(on); ch7_paint.TEX = np.stack([(xx_+.5)/T, 1-(yy_+.5)/T], 1)
if n in CH7: acc, wt = ch7_paint.project(n, pos, nor, nmz_, P, F, I, names, S, g)
for v, k, fn in () if FX_ or OT_ or n in CH7 else (('front', 'front', fx), ('left', 'side', sx), ('right', 'side', sx), ('back', 'back', bx)):
    im = load(S[k], S['m_'+k], 9 if n == 'shiro' else 7 if n in CH3 or n in ('tsuchigumo', 'jorogumo') else 5 if n in CH4 or n in CH5 or n in CH6 else 4); im = clean8(n, k, S, im) if n in P8 else im; ax, s_, sd = VIEWS[v]; uv, dep = project(P.astype(float), v, 1., W_, 1090); dep = np.where(I == names.index('Tongue'), 1e6, dep) if n == 'gama' else dep; zb, _, _ = raster(uv, dep, F, np.zeros((len(P), 1)), W_, 1090); quv, qd = project(pos.astype(float), v, 1., W_, 1090); z = ndi.map_coordinates(ndi.minimum_filter(zb, 3), [quv[:, 1], quv[:, 0]], order=1, mode='nearest')
    vis = np.clip(1-(qd-z-6)/6, 0, 1); face = np.clip(-sd*nor[:, 1-ax], 0, 1); w = np.clip((face-.10)/.9, 0, 1)**(3 if v in ('front', 'back') else 3.4)*vis
    if n == 'kamaitachi':      # 体の長い獣：胴は横の絵、顔の正面だけ前の絵。刃と尾も横から
        y = pos[:, 1]; w *= {'front': np.where(np.abs(nor[:, 0]) < .8, np.clip((-110-y)/60, .003, 1), .003), 'back': np.clip((y-190)/60, .003, 1)*(pos[:, 2] > 205)}.get(v, 1.)
        w = np.where(np.char.startswith(A_ := np.array(names)[ido], 'Sickle') & (v in ('front', 'back')), 0, w)
    if n == 'katashiro' and v in ('left', 'right'): w = np.where((np.array(names)[ido] == 'Body') & (pos[:, 2] > 400) & (pos[:, 2] < 800), w*.0005, w)       # 横の絵は袖で隠れている
    if n == 'gaki' and v in ('left', 'right'): q = pos[:, 1]+c['SY']; b_ = np.array(names)[ido] == 'Body'; arm = b_ & (pos[:, 2] > 300) & (pos[:, 2] < 720) & (q > 215) & (q < 435) | b_ & (pos[:, 2] > 430) & (pos[:, 2] < 640) & (pos[:, 0] > 25); w = np.where(arm, w*.0005, w)
    if 'face' in c:      # 村人：横の絵の腕は、胴には写さない。腕には、胴の絵を写さない。顔は正面を強く
        nm_ = np.array(names)[ido]; q = pos[:, 1]+c['SY']; hx = q-c['SY']
        if v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 2] > 405) & (pos[:, 2] < 850) & (hx > -62) & (hx < (np.where(pos[:, 2] < 505, 24, 100) if n in NPC5 else 95)), w*.0005, w); w = np.where((nm_ == 'Head') & (pos[:, 1] < c['face'][2]+34), w*.25, w); w = np.where((nm_ == 'Head') & ('Hair' in names) & (pos[:, 1] < c['face'][3]-40), w*(.05 if n not in ('banto', 'nadakichi') else np.clip((np.abs(nor[:, 0])-.55)/.2, .02, 1)*np.clip((pos[:, 1]+52)/18, .02, 1)*4), w)
        else: w = np.where((nm_ == 'Body') & (pos[:, 2] > 420) & (pos[:, 2] < 830) & (np.abs(nor[:, 1]) < (np.where((np.abs(pos[:, 0]) > 62) & (pos[:, 2] > 730), .06, .4) if n in NPC5 else .5)), 0, w)
        if v == 'front': w = np.where(np.char.startswith(nm_, 'Arm') & (np.abs(pos[:, 0]) < 118), w*.001, w)
    if n == 'karakasa' and v in ('left', 'right'): q = pos[:, 1]+c['SY']; arm = np.isin(np.array(names)[ido], ('Shade', 'Ribs')) & (pos[:, 2] < 760) & (q > 150) & (q < 330); w = np.where(arm, w*.0005, w)
    x, y = fn(pos); im_ = im
    if n == 'honeonna' and v == 'front': x = np.where(np.isin(nmz_, ('Skull', 'Jaw')), np.abs(pos[:, 0]+4)+391.6, x)      # 絵の顔の中心に合わせる
    if 'arm' in c:      # 二章から：横の絵で、腕が隠している胴には写さない
        nm_ = nmz_; is_arm = np.char.startswith(nm_, 'Arm')
        if v in ('left', 'right'): ya = np.interp(pos[:, 2], *zip(*c['arm'])); hid = ~is_arm & (nm_ != 'Tongue') & ((n != 'dorotabo') | (pos[:, 0] < 150)) & (np.abs(pos[:, 1]-ya) < c['aw']) & (pos[:, 2] > c['arm'][0][0]) & (pos[:, 2] < c['arm'][-1][0]); w = np.where(hid & ((nm_ != 'Head') | (pos[:, 2] < 800)), w*.0005, w)
        if n in ('datara', 'tengu', 'karasu') and v in ('front', 'back'): w = np.where(is_arm & (np.abs(pos[:, 0]) < 100), w*.001, w)
        if n == 'karasu' and v == 'back': w = np.where((nm_ != 'Head') & (np.abs(pos[:, 0]) > 34) & (pos[:, 2] > 590) & (pos[:, 2] < 840), w*.0005, w)
        if n == 'karasu' and v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 1] > 66) & (pos[:, 2] > 560), w*.0005, w)
        if n == 'tengu':
            if v == 'front':      # 前の絵は左手が拝んでいる：左腕は右腕の裏返し、隠れた胴は後ろの絵の同じ袈裟から
                x = np.where(nm_ == 'ArmL', c['CX']-pos[:, 0], x); w = np.where((nm_ == 'Body') & (pos[:, 0] > -30) & (pos[:, 2] > 500) & (pos[:, 2] < 735) & (pos[:, 0] < 215), 0, w)
                k = (nm_ == 'Body') & (pos[:, 0] > -30) & (pos[:, 2] > 500) & (pos[:, 2] < 735) & (nor[:, 1] < -.05); bk_ = load(S['back'], S['m_back']); q_ = np.stack([ndi.map_coordinates(bk_[..., i], [g-pos[k, 2], c['BX']+pos[k, 0]], order=1, mode='nearest') for i in range(3)], 1); wq = np.clip(-nor[k, 1], 0, 1)**2; acc[k] += q_*wq[:, None]; wt[k] += wq
            if v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 1] > 70) & (pos[:, 2] > 560), w*.0005, w)
        if n == 'mokugyo' and v in ('front', 'back'): w = np.where((nm_ == 'Legs') & (np.abs(pos[:, 0]) < 72) & (v == 'front'), 0, w)
    if n in CH4:      # 四章：重なる所に、手前の物の絵を写さない
        if n == 'jorogumo':
            w = np.where(np.char.startswith(nmz_, 'Leg'), 0, w); w = np.where((nmz_ == 'Abdomen') & (v == 'front'), 0, w); hd = np.interp(pos[:, 2], (100, 160, 262, 330, 425), (-228, -200, -130, -138, -152))
            if v in ('left', 'right'): w = np.where((nmz_ == 'Body') & (np.abs(pos[:, 1]-hd) < 26) & (pos[:, 2] < 440), w*.001, w); w = np.where((nmz_ == 'Abdomen') & (pos[:, 2] < 210) & (pos[:, 1] < 200), w*.001, w); w = np.where((nmz_ == 'ArmL') & (v == 'right') | (nmz_ == 'ArmR'), w*(.001 if v == 'right' else 0.), w)
            if v == 'front': w = np.where((nmz_ == 'Body') & (pos[:, 0] < -46) & (pos[:, 2] < 405), 0, w); w = np.where(nmz_ == 'ArmR', w*.02, w)
            if v == 'back': w = np.where(np.isin(nmz_, ('ArmL', 'ArmR', 'Sleeve')) & (pos[:, 2] < 330) | (nmz_ == 'Body') & (pos[:, 2] < 340), 0, w)
        if n == 'ningyo':
            if v in ('left', 'right'): w = np.where(np.isin(nmz_, ('Body', 'Shorts')) & (pos[:, 1] > -58) & (pos[:, 1] < 52), w*.001, w)
            else: w = np.where((nmz_ == 'Head') & (np.abs(nor[:, 1]) < .3), w*.1, w)
        if n == 'momen' and v in ('left', 'right'): w = np.where((nmz_ == 'Body') & (pos[:, 2] > 480) & (pos[:, 1] > 16), w*.001, w)
    if n in CH5:      # 五章：重なる所に、手前の物の絵を写さない
        sd_ = v in ('left', 'right')
        if n == 'chochin' and sd_: w = np.where((nmz_ == 'Shell') & (pos[:, 1] > -75), 0, w); w = np.where(np.char.startswith(nmz_, 'Arm') & (np.abs(pos[:, 0]) < 138), w*.01, w)
        if n == 'chochin' and not sd_: w = np.where((nmz_ == 'Shell') & (np.abs(pos[:, 0]) > 118), w*.01, w)
        if n == 'shamisen': w = np.where((nmz_ == 'Dou') & sd_, 0, w); w = np.where((nmz_ == 'Koma') & sd_, 0, w)
        if n == 'oboro': w = np.where((nmz_ == 'Body') & sd_ & ((pos[:, 2] < 335) | (pos[:, 1] < -160) | (pos[:, 1] > 196) & (pos[:, 2] > 380)), 0, w); w = np.where((nmz_ == 'Face') & sd_ & (pos[:, 1] > -205), w*.01, w)
        if n == 'honeonna': w = np.where((nmz_ == 'Skirt') & (sd_ | (v == 'back') | (pos[:, 2] > 150) & (np.abs(pos[:, 0]) > 112) & (pos[:, 2] < 560)), 0, w); w = np.where(np.isin(nmz_, ('Robe', 'Ribs', 'Neck', 'Under')) & sd_ | np.isin(nmz_, ('Skull', 'Jaw')) & ((v == 'back') | (v == 'front') & (np.abs(nor[:, 1]) < .25)), 0, w); w = np.where(np.char.startswith(nmz_, 'Sleeve') & ~sd_ & (np.abs(pos[:, 0]) < 135), w*.01, w); w = np.where(np.char.startswith(nmz_, 'Sleeve') & sd_ & (np.abs(pos[:, 1]+20-(500-pos[:, 2])*.12) < 34) & (pos[:, 2] < 520) & (pos[:, 2] > 300), w*.01, w)
    if n in CH6: x, y, w = ch6_paint.view(n, v, nmz_, pos, nor, x, y, w, c)
    if n in CH3:      # 三章
        if n == 'gama': w = np.where(np.char.startswith(nmz_, 'Leg') & (v == 'front'), w*.05, w); w = np.where((nmz_ == 'Body') & (v in ('left', 'right')) & (pos[:, 2] < 230) & (pos[:, 1] > 40), w*.001, w)
        if n == 'dorotabo' and v == 'left': w = np.where(nmz_ == 'ArmR', w*.02, w)
        if n == 'ushioni': w = np.where(np.char.startswith(nmz_, 'Leg'), w*.0, w); w = np.where((nmz_ == 'Abdomen') & (v == 'front') | np.isin(nmz_, ('Body', 'Abdomen')) & (v in ('left', 'right')) & (pos[:, 2] < 250), w*.001, w)
        if n == 'ushioni' and v == 'right': w = np.where(nmz_ == 'HornL', w*.05, w)
        if n == 'ushioni' and v in ('left', 'right'): w = np.where((nmz_ == 'Body') & (np.abs(pos[:, 1]+20) < 160) & (pos[:, 2] < 300), w*.001, w)
    if n == 'kamaitachi' and v in ('left', 'right'):      # 背中の上：横の絵を、背骨から左右へ巻き付けて写す（真横から写すと縞になる）
        up = np.clip((nor[:, 2]-.35)/.3, 0, 1)*(nmz_ == 'Body')*(pos[:, 1] > -300)*(pos[:, 2] > 330); mine = (pos[:, 0] >= 0) == (v == 'left'); y = y+up*np.maximum(62-np.abs(pos[:, 0]), 0)*.9; w = np.where(up > 0, np.where(mine, np.maximum(w, up*.6), w*(1-up)), w)
    if n == 'shino':      # 背の三味線と、その紐の影は、着物へ写さない
        a_, b_ = np.array([-84, 540.]), np.array([140, 900.]); q_ = np.c_[pos[:, 0], pos[:, 2]]; t_ = np.clip((q_-a_)@(b_-a_)/((b_-a_)@(b_-a_)), 0, 1); d_ = np.linalg.norm(q_-a_-t_[:, None]*(b_-a_), axis=1); bag_ = d_ < np.interp(t_, (0, .12, .3, 1), (92, 78, 62, 50))
        if v == 'back': w = np.where(np.isin(nmz_, ('Body', 'ArmL', 'ArmR', 'Head', 'Hair')) & bag_ & (pos[:, 2] < 900), 0, w)
        elif v != 'front': w = np.where((nmz_ == 'Body') & (pos[:, 1] > 56) & (pos[:, 2] > 440) | np.char.startswith(nmz_, 'Arm') & (v == 'left') & (pos[:, 1] > 52), 0, w)
        if v in ('left', 'right'): w = np.where(np.isin(nmz_, ('Body', 'ArmL', 'ArmR')) & (pos[:, 2] > 770) & (np.abs(pos[:, 0]) > 26), 0, w)      # 肩へ、横の絵の首と襟を写さない
        w = np.where(nmz_ == 'Sao', 0, w)
    if n == 'namie':      # 横の絵の手と袖は、上着と前掛けへ写さない。首は襟へ、手拭いは髪へ写さない
        if v in ('left', 'right'): b_ = nmz_ == 'Body'; w = np.where(b_ & (pos[:, 2] > 415) & (pos[:, 2] < 530) & (pos[:, 1] < 6) | b_ & (pos[:, 2] > 500) & (pos[:, 2] < 850) & (pos[:, 1] < 60) & (pos[:, 1] > -84) | b_ & (pos[:, 2] >= 835), 0, w)
        if v == 'front': w = np.where((nmz_ == 'Body') & (np.abs(pos[:, 0]) > 104) & (pos[:, 2] > 415) & (pos[:, 2] < 600) & (pos[:, 1] > -40), w*.01, w)
        if v in ('front', 'back'): w = np.where(np.isin(nmz_, ('Hair', 'Cloth')) & (np.abs(nor[:, 1]) < .45), w*.02, w)
    if n == 'nadakichi':      # 横の絵の手と袖・持ち物は、体へ写さない
        sd_ = v in ('left', 'right'); b_ = nmz_ == 'Body'; gear_ = np.isin(nmz_, ('Nawa', 'Toro', 'Hoya', 'Koshi'))
        if sd_: w = np.where(b_ & (pos[:, 2] > 375) & (pos[:, 1] < (62 if v else 0)) | b_ & (pos[:, 2] > 835), 0, w)
        if v == 'right': w = np.where(gear_ & (nmz_ != 'Toro') & (nmz_ != 'Hoya'), 0, w)
    if n in P8: x, y, w = view8(n, v, nmz_, pos, nor, x, y, w)
    if n == 'banto' and v in ('left', 'right'): w = np.where((nm_ == 'Body') & (pos[:, 2] > 395) & (pos[:, 2] < 600) & (pos[:, 1] < 34), 0, w)      # 横の絵の手は、羽織へ写さない
    if n == 'tanmonoya' and v in ('left', 'right'):      # 横の絵の手と袖を前掛けへ、首の巻き尺を肩へ、写さない
        w = np.where((nmz_ == 'Body') & (pos[:, 2] > 395) & (pos[:, 2] < 850) & ((pos[:, 2] < 520) | (pos[:, 1] > -62)), w*.0005, w)
        t_ = cv2.morphologyEx(((im.mean(2) > 132) & (im[..., 0]-im[..., 2] < 26)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((4, 4), np.uint8)); t_[:int(g)-862] = 0; t_[int(g)-545:] = 0; im2 = cv2.inpaint(im.clip(0, 255).astype(np.uint8), cv2.dilate(t_, np.ones((13, 13), np.uint8)), 5, cv2.INPAINT_TELEA).astype(np.float32); arm_ = np.char.startswith(nmz_, 'Arm')
        acc[arm_] += np.stack([ndi.map_coordinates(im2[..., i], [y[arm_], x[arm_]], order=1, mode='nearest') for i in range(3)], 1)*w[arm_, None]; wt[arm_] += w[arm_]; w = np.where(arm_, 0, w)
    acc += np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1)*w[:, None]; wt += w
col = acc/np.maximum(wt, 1e-5)[:, None]; good = wt > .012
if FX_: fox_paint = __import__('fox' if n == 'kitsune' else 'lion').paint; col = fox_paint(nmz_, pos, nor); good = np.ones(len(pos), bool)
if OT_: from otomo import paint as ot_paint; col = ot_paint(n, nmz_, pos, nor, P, F, I, names, S); import otomo; good = np.ones(len(pos), bool)
if n == 'shiro': from dog import paint as dog_paint; col = dog_paint(nmz_, pos, nor); good = np.ones(len(pos), bool)
if n == 'tanmonoya':      # 袖の裏の白、襟に写った肌は、写し直す。物差しと巻き尺の色は、体へ広げない
    lu, sk = col.mean(1), col[:, 2]-col[:, 0]; b_ = nmz_ == 'Body'; sg_ = lambda a, b: np.linalg.norm(pos-np.array(a, float)-np.clip(((pos-np.array(a, float))@(np.array(b, float)-a))/np.sum((np.array(b, float)-a)**2), 0, 1)[:, None]*(np.array(b, float)-a), axis=1); rul = (sg_((26, -106, 704), (103, -104, 446)) < 17) & (pos[:, 1] < -60) | (sg_((-72, 106, 718), (78, 101, 494)) < 17) & (pos[:, 1] > 60)
    good &= ~(b_ & (np.abs(pos[:, 0]) > 76) & (pos[:, 2] > 395) & (pos[:, 2] < 740) & (lu > 95) & (sk > -14) & ~rul & ~((pos[:, 2] > 570) & (pos[:, 2] < 618) & (sk > 34))); good &= ~(b_ & (pos[:, 2] > 838) & (sk > 6)); stick = b_ & ~rul & (sk > 22) & (pos[:, 2] > 440) & ~((pos[:, 2] > 570) & (pos[:, 2] < 618))
if n == 'namie':      # 部品ごとに、その部品の色だけを残す（布は明るい生成り、髪は灰色）
    lu, sk = col.mean(1), col[:, 2]-col[:, 0]; good &= ~((nmz_ == 'Cloth') & ((lu < 96) | (sk > 62))); good &= ~((nmz_ == 'Hair') & ((lu > 150) | (sk > 26))); good &= ~((nmz_ == 'Body') & (pos[:, 2] > 822) & (np.abs(pos[:, 0]) > 20) & (sk > 6)); good &= ~((nmz_ == 'Body') & (pos[:, 2] > 380) & (pos[:, 2] < 620) & (sk > 22) & ((pos[:, 0] < 60) | (pos[:, 1] > -20) | (np.abs(nor[:, 0]) > .8)))
if n == 'nadakichi':      # 絵の縄は、縄の部品だけに出す
    def near_(P_): P_ = np.array(P_, float); q = pos[:, [0, 2]]; return np.min([np.linalg.norm(q-a-np.clip((q-a)@(b-a)/((b-a)@(b-a)), 0, 1)[:, None]*(b-a), axis=1) for a, b in zip(P_, P_[1:])], 0)
    cl_ = np.isin(nmz_, ('Body', 'ArmL', 'ArmR')); good &= ~(cl_ & (nor[:, 1] > -.1) & (near_([(108, 632), (60, 678), (-20, 772), (-76, 842)]) < 13)); good &= ~(cl_ & (nor[:, 1] < .25) & (np.minimum(np.minimum(near_([(70, 842), (62, 800), (45, 758), (0, 714)]), near_([(-70, 842), (-62, 800), (-45, 758), (0, 714)])), near_([(0, 714), (35, 690), (72, 655), (112, 630)])) < 12) & (np.abs(pos[:, 0]) > 40)); good &= ~(cl_ & (pos[:, 2] > 780) & (np.abs(pos[:, 0]) > 56) & (np.abs(pos[:, 0]) < 92) & (col[:, 2]-col[:, 0] > -6))
for q in range(len(names)):      # 見えない所は、同じ部品の近い面から借りる
    k = ido == q; gi = np.flatnonzero(k & good); bad = np.flatnonzero(k & ~good)
    if len(bad) == 0: continue
    if len(gi) < 50: gi = np.flatnonzero(good)
    if n == 'tanmonoya' and names[q] == 'Body':
        b1, b2 = bad[rul[bad]], bad[~rul[bad]]; g1 = gi[rul[gi] & (col[gi, 2]-col[gi, 0] > 22)]
        if len(b1) and len(g1) > 20: col[b1] = np.median(col[g1][cKDTree(pos[g1]).query(pos[b1], k=5)[1]], 1)*.9
        gi = gi[~stick[gi] & ~rul[gi]]; bad = b2
    if n in NPC5 and names[q] in ('Body', 'ArmL', 'ArmR'):      # 線画の黒と、襷などの白は、隠れた面へ広げない
        l_ = col[gi].mean(1); lo_ = np.percentile(l_, 22); gi = gi[(l_ > lo_) & ~((pos[gi, 2] > 640) & (l_ > 150) & (col[gi, 2]-col[gi, 0] < 60) & (n in ('chiyo', 'zenimaru', 'sumi', 'tanmonoya', 'namie')))]
    if len(gi): gi = gi[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*14]).query(np.c_[pos[bad], nor[bad]*14], k=5, workers=1); w = 1/(dd+1.5)**2; col[bad] = (col[gi][ii]*w[..., None]).sum(1)/w.sum(1)[:, None]*.92
nmz = np.array(names)[ido]
if n in P8: col = paint8(n, nmz, pos, nor, col, S, g, c, ROOT)
if 'Hair' in names and n in NPC_ and n not in P8:      # 髪に写った肌の色、肌に写った髪の色を、それぞれ同じ部品の色で埋める
    lu = col.mean(1); sk = col[:, 2]-col[:, 0]; red = (n == 'sayo') & (pos[:, 1] > 84) & (np.abs(pos[:, 0]) < 32) | (n == 'tanmonoya') & (pos[:, 1] > 64) & (pos[:, 2] > 936) & (np.abs(pos[:, 0]) < 40); hr = nmz == 'Hair'; k1 = hr & ~red & (sk > (64 if n == 'gensai' else 16)); ey = NPC_[n]['eye']; k2 = (nmz == 'Head') & (sk < 24) & (lu < 118) & (np.abs(pos[:, 0]) > ey[0]+(20 if n == 'sayo' else 24)) & (pos[:, 2] > NPC_[n]['face'][0]+4)
    k2 |= (nmz == 'Head') & (pos[:, 1] > -22) & (lu < 70) & (pos[:, 2] > NPC_[n]['face'][0]+4)
    k2 |= (n != 'nadakichi') & (nmz == 'Head') & (np.abs(pos[:, 0]) > ey[0]+8) & (pos[:, 1] > NPC_[n]['face'][2]+16) & ((lu < 140) | (sk < 36)) & (pos[:, 2] > NPC_[n]['face'][0]-12) & (pos[:, 2] < ey[1]-14)
    if n in NPC5: k2 |= (nmz == 'Head') & (pos[:, 2] < NPC_[n]['face'][0]+20) & (pos[:, 1] > -40) & (lu < 105)
    if n in ('banto', 'nadakichi'): k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 33) & (pos[:, 1] > -66) & (pos[:, 2] > 878) & (lu < 146) & ((pos[:, 2] > 905) & (np.abs(pos[:, 0]) > 37) | (pos[:, 2] < 914)); k2 &= ~((np.abs(pos[:, 0]) > 50) & (np.hypot((pos[:, 1]-10)/15, (pos[:, 2]-921)/20) < 1))
    if n == 'gensai': k2 &= pos[:, 1] < 60
    if n == 'sayo': k1 |= hr & ~red & ((np.abs(pos[:, 0]) > 56) & (np.abs(pos[:, 1]-15) < 27) & (pos[:, 2] > 832) & (pos[:, 2] < 893) | (pos[:, 2] < 805) & ((sk < -3) | (lu > 78)))      # 耳の回りの黒ずみと、髪先に写った着物の色
    if n in ('sayo', 'okinu', 'shino'):      # 輪郭の線と髪は、頬・顎の下・首の横へ写さない。前髪の下の額と、耳は残す
        from npc_shape import FACE, CL_; fz, fw, ch_, er_ = FACE[n]; hd = nmz == 'Head'; ax_ = np.abs(pos[:, 0]); ear = (ax_ > er_) & (pos[:, 1] > -2) & (pos[:, 2] > ch_+43); jaw = pos[:, 2] > ch_; top_ = {'sayo': 893, 'okinu': 962, 'shino': 942}[n]
        k2 = hd & ~ear & jaw & (pos[:, 2] < top_) & ((ax_ > np.interp(pos[:, 2], fz, fw)-5) | (pos[:, 1] > (-46 if n == 'shino' else -34)) | (pos[:, 2] < ch_+7) | (nor[:, 2] < -.55) & (pos[:, 2] < ch_+15)) | hd & ~jaw & ((lu < 138) | (sk < 44)) | hd & ear & (sk < 30)
        if n == 'okinu':
            cl = hr & (pos[:, 2] > np.interp(pos[:, 1], *CL_)-1); m_ = cl & (lu > 140); k = cl & ~m_; gi = np.flatnonzero(m_)[::3]; ii = cKDTree(np.c_[pos[gi], nor[gi]*6]).query(np.c_[pos[k], nor[k]*6], k=8, workers=1)[1]; col[k] = np.median(col[gi][ii], 1)*.93
            hr = hr & ~cl; k1 = hr & ((sk > 14) | (lu > 84))
    if n == 'tanmonoya': k2 |= (nmz == 'Head') & (np.abs(pos[:, 0]) > 30) & (pos[:, 2] > 862) & (pos[:, 2] < 916) & (lu < 138); k2 |= (nmz == 'Head') & (pos[:, 2] < 870) & (pos[:, 1] > -30) & (lu < 130)
    for k, m in ((k1, hr & ~k1 & ~red), (k2, (nmz == 'Head') & ~k2 & (sk > 34) & (lu > 110))):
        gi = np.flatnonzero(m)[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*6]).query(np.c_[pos[k], nor[k]*6], k=8, workers=1); col[k] = np.median(col[gi][ii], 1); print('髪と肌', int(k.sum()))
if n == 'namie':      # 手拭いは、洗いざらしの生成り。端ににじんだ肌と紺を抜く。耳の影、襟の紺、こめかみの髪
    k = nmz == 'Cloth'; l_ = np.clip(col[k].mean(1, keepdims=True), 70, 196)*.80; z_ = pos[k, 2]; blue = ((col[k, 0]-col[k, 2] > 4) & (z_ > 925))[:, None]; col[k] = np.where(blue, l_*np.array([1.06, .97, .88]), l_*np.array([.84, .97, 1.05])); u_ = np.clip((912-z_)/20, 0, 1)[:, None]; col[k] = col[k]*(1-u_*.6)+u_*.6*np.array([104, 122, 134])*(.94+.12*np.sin(pos[k, 0]*.9+z_*.7))[:, None]
    k = (nmz == 'Head') & (np.abs(pos[:, 0]) > 50) & (np.hypot((pos[:, 1]-5)/14, (pos[:, 2]-915)/20) < 1.05); q_ = np.hypot((pos[k, 1]-3)/7, (pos[k, 2]-917)/11); fc = np.median(col[(nmz == 'Head') & (nor[:, 1] < -.5) & (pos[:, 2] < 925) & (pos[:, 2] > 870)], 0); col[k] = fc*(.62+.36*np.clip((q_-.45)/.5, 0, 1)-.10*np.exp(-((q_-1.25)/.12)**2))[:, None]
    b_ = (nmz == 'Body') & (pos[:, 2] > 806); g_ = np.median(col[(nmz == 'Body') & (pos[:, 1] > 50) & (pos[:, 2] > 640) & (pos[:, 2] < 800)], 0); sk = col[:, 2]-col[:, 0]; k = b_ & (np.abs(pos[:, 0]) > 24) & ((sk > -6) | (col.mean(1) > 104)); col[k] = g_*(.86+.28*np.clip(np.sin(pos[k, 0]*1.3)*np.sin(pos[k, 2]*1.1)*.5+.5, 0, 1))[:, None]
if n == 'sayo': k = (nmz == 'Hair') & ~red; g_ = col[k].mean(1, keepdims=True); col[k] = g_*.8+np.minimum(col[k], g_*1.12)*.2      # 髪に残った肌の赤みを抜く
if n == 'tanmonoya':      # 首の後ろを回る巻き尺
    q_ = [np.array(v, float) for v in ((62, -40, 800), (56, -8, 830), (46, 40, 852), (24, 70, 846), (0, 78, 842))]; ap = pos*[0, 1, 1]+np.abs(pos)*[1, 0, 0]; dq = np.min([np.linalg.norm(ap-a_-np.clip((ap-a_)@(b_-a_)/np.sum((b_-a_)**2), 0, 1)[:, None]*(b_-a_), axis=1) for a_, b_ in zip(q_, q_[1:])], 0); k = (nmz == 'Body') & (dq < 8.5); col[k] = np.array([176, 200, 212])*(1-.55*np.clip((dq[k]-6.3)/2.2, 0, 1))[:, None]
if n == 'nadakichi':
    # 目元は、前の絵だけをそのまま写す（横の絵や隣の色と混ぜると、目がにじむ）
    p = pos; ax_ = np.abs(p[:, 0]); im = S['front'].astype(np.float32); x, y = fx(p); fr_ = np.stack([ndi.map_coordinates(im[..., i], [y, x], order=3, mode='nearest') for i in range(3)], 1).clip(0, 255)
    a_ = ((nmz == 'Head')*np.clip((43-ax_)/6, 0, 1)*np.clip((p[:, 2]-908)/6, 0, 1)*np.clip((957-p[:, 2])/6, 0, 1)*np.clip((-28-p[:, 1])/8, 0, 1))[:, None]; col = col*(1-a_)+a_*fr_
if n in ('banto', 'nadakichi'):      # 髪：頭の面にも同じ筋を描き、生え際を一本ずつ乱して肌へ溶かす
    from npc5_shape import hair_line, hair_paint
    k = np.flatnonzero(np.isin(nmz, ('Hair', 'Head')) & (pos[:, 2] > 868)); p = pos[k]; hc, rag = hair_paint(p, *(((0, 62, 963),) if n == 'nadakichi' else ())); hc = hc if n == 'banto' else (hc.mean(0)+(hc-hc.mean(0))*.8)*1.25+18; hd_ = hair_line(p[:, 0], p[:, 1], p[:, 2]); ear = (nmz[k] == 'Head') & (np.abs(p[:, 0]) > 50) & (np.hypot((p[:, 1]-10)/15, (p[:, 2]-921)/20) < 1); keep = np.clip((np.maximum(np.abs(nor[k, 0]), nor[k, 1])-.62)/.2, 0, 1)*np.clip((p[:, 1]+16)/16, 0, 1)*np.clip((1000-p[:, 2])/10, 0, 1); hk = nmz[k] == 'Hair'; col[k[hk]] = np.minimum(col[k[hk]].mean(1, keepdims=True), 118)*np.array([.97, 1., 1.02]); a_ = np.where(nmz[k] == 'Hair', 1-.8*keep, np.clip((hd_+13*rag-6)/4.5, 0, 1)*.94*(~ear)*(p[:, 2] > 890))[:, None]; col[k] = col[k]*(1-a_)+hc*a_
    tie = (n == 'banto') & (nmz[k] == 'Hair') & (np.abs(p[:, 1]-52) < 4) & (p[:, 2] > 996) & (np.abs(p[:, 0]) < 17) & (np.hypot(p[:, 0]/15, (p[:, 2]-996)/14) > .97); col[k[tie]] = np.array([150, 172, 182])
if n == 'nadakichi':      # 無精ひげ、目と眉、縄の撚り、襟に写った肌と縄、脇の影
    rn = np.random.default_rng(3)
    p = pos; ax_ = np.abs(p[:, 0]); hd = nmz == 'Head'; lip = np.exp(-((p[:, 2]-879)/5.5)**2-(p[:, 0]/17)**2); hige = np.clip((np.interp(p[:, 1], (-72, -40, -18, 0), (892, 893, 902, 916))-p[:, 2])/7, 0, 1)*np.clip((p[:, 2]-842)/8, 0, 1)*np.clip((4-p[:, 1])/10, 0, 1)*(1-lip); hige = np.maximum(hige, np.clip((898-p[:, 2])/3, 0, 1)*np.clip((p[:, 2]-884)/3, 0, 1)*np.clip((24-ax_)/6, 0, 1)*(p[:, 1] < -56))
    nz_ = rn.random(len(p)); a_ = (hige*(.30+.34*nz_)*hd)[:, None]; col = col*(1-a_)+a_*np.array([122, 128, 132])*(.62+.6*nz_)[:, None]
    k = nmz == 'Nawa'; q = p[k]; t_ = np.sin((q[:, 0]*.62+q[:, 2]*.9+q[:, 1]*.35)*1.15); col[k] = np.array([78, 108, 126])*(.94+.24*t_+.12*rn.random(len(q)))[:, None]
    b_ = nmz == 'Body'; g_ = np.median(col[b_ & (p[:, 1] > 50) & (p[:, 2] > 640) & (p[:, 2] < 800)], 0); lu, sk = col.mean(1), col[:, 2]-col[:, 0]; k = b_ & (p[:, 2] > 600) & (ax_ > np.interp(p[:, 2], (600, 700, 800, 858), (40, 45, 50, 44))) & ((sk > -8) & (p[:, 2] > 770) | (sk > 14) | (p[:, 2] > 846)) | b_ & (p[:, 1] > 26) & (p[:, 2] > 830); col[k] = g_*(.92+.16*np.sin(p[k, 0]*.35)*np.sin(p[k, 2]*.23)+.08*nz_[k])[:, None]
    k = np.isin(nmz, ('Body', 'ArmL', 'ArmR')) & (p[:, 2] > 770) & (ax_ > 54) & (ax_ < 125) & ((sk > 2) | (lu > 122)); col[k] = g_*(1.05+.12*nz_[k])[:, None]
    sd_ = b_ & (np.abs(nor[:, 1]) < .62); k = b_ & (p[:, 2] > 554) & (p[:, 2] < 597) & (np.abs(nor[:, 1]) < .8) & (ax_ > 60); col[k] = np.array([52, 52, 54])*(.95+.3*np.sin(p[k, 2]*.62+p[k, 1]*.03)*(.6+.4*np.sin(p[k, 1]*.05)))[:, None]; k = sd_ & (ax_ > 62) & (p[:, 2] > 380) & ((p[:, 2] < 554) | (p[:, 2] > 597)) & ((lu < 58) | (sk > -4)); col[k] = g_*(.80+.14*np.sin(p[k, 1]*.16+p[k, 2]*.02)+.08*nz_[k])[:, None]
if n == 'banto':      # 羽織の襟：横の絵の首と、下の襟の縞を写さない
    k = (nmz == 'Body') & (pos[:, 2] > 812) & (pos[:, 1] > -34) & ((np.abs(pos[:, 0]) > 24) | (pos[:, 1] > 20)) | (nmz == 'Body') & (pos[:, 2] > 856) & (pos[:, 1] > 20); b_ = (nmz == 'Body') & (pos[:, 1] > 60) & (pos[:, 2] > 560) & (pos[:, 2] < 780); lu = col[k].mean(1, keepdims=True); a_ = np.clip((pos[k, 2]-812)/34, 0, 1)[:, None]; col[k] = col[k]*(1-a_)+a_*np.median(col[b_], 0)*(.86+.28*np.clip((lu-lu.min())/160, 0, 1))
if n == 'tanmonoya': k = (nmz == 'Body') & (pos[:, 2] < 12); lu = col[k].mean(1, keepdims=True); col[k] = np.array([84, 128, 168])*(.75+.25*np.clip(lu/170, 0, 1))      # 草履の木の台
if n == 'shino':      # 布と木の色。帯の後ろ
    k = nmz == 'Sao'; p = pos[k]; t = cv2.imread(f'{ROOT}/art/raw/tex_nuno.jpg').astype(np.float32); t = t/cv2.GaussianBlur(t, (0, 0), 90).clip(20); h, w = t.shape[:2]; tx = t[(p[:, 2]*2.2).astype(int) % h, ((p[:, 0]+p[:, 1]*.7)*2.2).astype(int) % w].mean(1, keepdims=True)
    al = (p-np.array([-84, 122, 540.]))@np.array([.53, .03, .85]); base = np.array([98, 90, 86.])+np.array([-7, 0, 7])*np.sin(al*.021+1)[:, None]; col[k] = base*np.clip(tx, .7, 1.3)*(.88+.12*nor[k, 2:3])
    ax = np.array([.53, .1, .84]); ax /= np.linalg.norm(ax); q = p-np.array([133, 161, 889.]); ra = np.linalg.norm(q-(q@ax)[:, None]*ax, axis=1); u = q@ax; wd = (u > -4) & (ra < 15) | (u > 16); i = np.flatnonzero(k); col[i[wd]] = np.array([44, 66, 112])*np.clip(tx[wd], .8, 1.2); pg = wd & (ra > 15.5) & (u < 66) & (u > 8) & (p[:, 1] < 184); col[i[pg]] = np.array([44, 48, 56])
    for c_, r_ in (((-18, 128, 650), 34.5), ((72, 140, 790), 21)): q = p-np.array(c_, float); u = q@ax; rr = np.linalg.norm(q-u[:, None]*ax, axis=1); m = (np.abs(u) < 5.5) & (rr > r_-1) | (p[:, 1] > c_[1]+r_-1.5) & (p[:, 2] < c_[2]+3) & (p[:, 2] > c_[2]-64) & (np.abs(p[:, 0]-c_[0]) < 24); col[i[m]] = np.array([104, 136, 152])
    k = (nmz == 'Body') & (pos[:, 1] > 40) & (((pos[:, 2] > 566) & (pos[:, 2] < 660)) | (pos[:, 1] > 84) & (pos[:, 2] > 526) & (pos[:, 2] < 684)); lu = col[k].mean(1, keepdims=True); col[k] = np.array([54, 60, 62])*(.86+.2*np.sin(pos[k, 2:3]*.12))
if n in CH3:      # 三章：写真っぽい艶を抑え、筆で描いた沈んだ色へ。細かい部品は、素材の絵や色で塗る
    lu = col.mean(1, keepdims=True); lo = ndi.gaussian_filter1d(lu, 1, axis=0); cap = {'kappa': 118, 'dorotabo': 104, 'gama': 200, 'ushioni': 150}[n]; col = col*np.minimum(1, (cap+(lu-cap)*.35)/np.maximum(lu, 1)); col = lu*.0+col.mean(1, keepdims=True)*.16+col*.84
    tri = lambda f, s, k: sum(ndi.map_coordinates(q[..., 0], [0], order=0)*0 for q in ()) if 0 else _tri(f, s, k)
    def _tri(f, s, k):
        t = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); h, w = t.shape[:2]; p = pos[k]; b = np.abs(nor[k])**4; b /= b.sum(1, keepdims=True); return sum(t[(np.round(p[:, j]*s).astype(int) % h), (np.round(p[:, i]*s+37*a).astype(int) % w)]*b[:, a:a+1] for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))))
    def put(k, c, v=.25): m = 1+v*(np.sin(pos[k, 0]*.21+pos[k, 2]*.13)*np.sin(pos[k, 1]*.17+pos[k, 2]*.31)); col[k] = A_(c, float)*m[:, None]
    A_ = np.array
    if n == 'kappa': put(nmz == 'Water', (62, 66, 52), .1); put(nmz == 'Moss', (34, 66, 58))
    if n == 'dorotabo': put(nmz == 'Straw', (78, 118, 142)); k = (nmz == 'Head') & (np.hypot(pos[:, 0]/31, (pos[:, 2]-733)/43) < 1) & (pos[:, 1] < -70) & (pos[:, 1] > -190); q = np.clip((np.hypot(pos[k, 0]/31, (pos[k, 2]-733)/43)-.72)/.28, 0, 1)[:, None]; col[k] = col[k]*q+A_([12, 14, 18])*(1-q)
    if n == 'gama':
        k = nmz == 'Eye'; q = A_([(np.sign(x)*103, -238, 518) for x in pos[k, 0]]); f = -(nor[k] @ A_([0, .94, -.05])); c_ = np.clip((f+.1)/.9, 0, 1)[:, None]; col[k] = A_([150, 164, 170])*(.55+.5*c_)*(1-.10*np.clip((c_-.80)/.1, 0, 1)); put(nmz == 'Tongue', (96, 92, 138), .12)
        k = np.isin(nmz, ('Head', 'Jaw')) & (np.abs(pos[:, 2]-436) < 30) & (np.hypot(pos[:, 0]/126, (pos[:, 1]+190)/112) < 1) & (np.abs(nor[:, 2]) > .3); col[k] = A_([44, 40, 62])
    if n == 'ushioni':
        k = np.char.startswith(nmz, 'Leg'); t = _tri('tex_kara', 2.1, k); g_ = t.mean(1, keepdims=True); t = (t*.22+g_*.78)*A_([.84, .87, .86])*.98; L_ = {f'Leg{i+1}': q for i, q in enumerate(LEGS)}; d_ = np.full(k.sum(), 1e9); nk = nmz[k]
        for i, q in enumerate(LEGS):
            m = np.char.startswith(nk, f'Leg{i+1}'); pp = np.abs(pos[k][m]*[1, 0, 0])+pos[k][m]*[0, 1, 1]
            for j in (1, 2): d_[m] = np.minimum(d_[m], np.linalg.norm(pp-A_(q[j]), axis=1))
            tip = np.clip((44-pp[:, 2])/40, 0, 1)*(np.linalg.norm(pp-A_(q[3]), axis=1) < 90); t[m] *= (1-.6*tip)[:, None]
        r_ = .35*np.exp(-((d_-26)/5)**2)[:, None]; t = t*(1-.5*r_)+A_([44, 56, 80])*.3*r_; col[k] = t
        put(nmz == 'Bells', (58, 92, 112), .3); put(nmz == 'Cloth', (92, 100, 122), .2); put(nmz == 'Moss', (28, 48, 46), .3)
        k = (nmz == 'Head') & (np.abs(pos[:, 0]) > 34) & (np.hypot(pos[:, 1]+262, pos[:, 2]-400) < 22); col[k] *= .35
if n in CH4 or n in CH5:      # 四章・五章の共通の道具
    A_ = np.array
    def _tri(f, s, k):
        t = cv2.imread(f'{ROOT}/art/raw/{f}.jpg').astype(np.float32); h, w = t.shape[:2]; p = pos[k]; b = np.abs(nor[k])**4; b /= b.sum(1, keepdims=True); return sum(t[(np.round(p[:, j]*s).astype(int) % h), (np.round(p[:, i]*s+37*a).astype(int) % w)]*b[:, a:a+1] for a, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))))
    def put(k, c, v=.25): m = 1+v*(np.sin(pos[k, 0]*.21+pos[k, 2]*.13)*np.sin(pos[k, 1]*.17+pos[k, 2]*.31)); col[k] = A_(c, float)*m[:, None]
    def heal(k, m, w=10):
        gi = np.flatnonzero(m)[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*w]).query(np.c_[pos[k], nor[k]*w], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('埋めた', int(k.sum()))
    lu = col.mean(1); cr = col.max(1)-col.min(1); is_ = lambda *a: np.isin(nmz, a)
    def tex(k, f, s, c, a=1.): t = _tri(f, s, k).mean(1, keepdims=True); col[k] = np.clip(t/t.mean(), .3, 1.7)**a*A_(c, float)
    def wrap(k, half, cy, lim):      # 後ろの絵を、背中から左右へ巻き付けて写す
        im = load(S['back'], S['m_back'], 6); p = pos[k]; a = np.arctan2(p[:, 0], p[:, 1]-cy); x = c['BX']-half(p[:, 2])*np.clip(a/lim, -1, 1); return np.stack([ndi.map_coordinates(im[..., i], [g-p[:, 2], x], order=1, mode='nearest') for i in range(3)], 1), np.abs(a)
    if n == 'chochin':
        k = np.flatnonzero(is_('Shell')); q, a = wrap(k, lambda z: np.interp(z, (358, 400, 450, 700, 750, 800, 842), (66, 92, 112, 112, 108, 90, 60)), 5, 2.0); m = np.clip((2.05-a)/.25, 0, 1)[:, None]; col[k] = col[k]*(1-m)+q*m; r_ = np.hypot(pos[k, 0], pos[k, 1]-5); ins = ((nor[k, 0]*pos[k, 0]+nor[k, 1]*(pos[k, 1]-5)) < 0) | (r_ < np.interp(pos[k, 2], (358, 372, 400, 450, 510, 700, 750, 800, 842), (62, 84, 110, 130, 135, 135, 131, 111, 66))-8); col[k[ins]] = A_([34, 48, 86])*(.6+.9*np.clip((620-pos[k[ins], 2])/220, 0, 1))[:, None]
        put(is_('TeethU', 'TeethD'), (98, 148, 176), .3); k = is_('Ember'); t = _tri('tex_kumo', 2.4, k).mean(1); t = np.clip((t/t.mean()-.75)/.6, 0, 1)[:, None]; col[k] = A_([20, 24, 60])*(1-t)+A_([60, 150, 250])*t; put(is_('Rope'), (70, 104, 126), .4); k = is_('Rope') & (pos[:, 2] < 922) & (np.abs(pos[:, 1]-5) < 11); put(k, (36, 36, 40)); k = is_('Lid') & (lu > 175); heal(k, is_('Lid') & ~k)
        k = is_('Eye'); r = np.hypot(pos[k, 0], pos[k, 2]-690); fr = pos[k, 1] < -118; e = np.clip(1-r/44, 0, 1)[:, None]; ba = A_([206, 208, 206])*(.66+.36*e); an = np.arctan2(pos[k, 2]-690, pos[k, 0]); ir = A_([176, 172, 158])*(.92+.09*np.sin(an*37))[:, None]; m = np.clip((23-r)/2, 0, 1)[:, None]; rg = np.exp(-((r-23)/2.2)**2)[:, None]; pu = np.clip((8.5-r)/2.5, 0, 1)[:, None]; q = ba*(1-m)+ir*m; q = q*(1-.55*rg); q = q*(1-pu)+A_([118, 112, 104])*pu; col[k] = np.where(fr[:, None], q, A_([120, 118, 158]))
        k = is_('ArmL', 'ArmR'); m = k & ((lu > 170) | (col[:, 1] > col[:, 2]-8) | (col[:, 2] > col[:, 1]*1.7)); heal(m, k & ~m)
    if n == 'shamisen':
        k = is_('Dou') & (np.abs(nor[:, 1]) < .8) | is_('Dou') & (pos[:, 1] > -60) & (pos[:, 1] < 60); tex(k, 'tex_sugi', 2.2, (46, 72, 112), .5); e_ = np.clip((np.abs(pos[k, 1])-80)/7, 0, 1); col[k] *= (1-.45*e_)[:, None]; ins = is_('Dou') & (np.abs(pos[:, 0]) < 112) & (pos[:, 2] > 388) & (pos[:, 2] < 610) & (np.abs(pos[:, 1]) < 69.5); col[ins] = A_([18, 24, 34])
        put(is_('Strings'), (128, 158, 172), .15); k = is_('Strings') & (np.abs(pos[:, 0]) < 100) & (np.hypot(pos[:, 1]+12, 0) > 30); k = is_('Strings') & (pos[:, 2] < 893); put(k, (150, 166, 176), .1); put(is_('Koma'), (40, 56, 84), .06)
        k = is_('Bachi'); tex(k, 'tex_ito', 2.2, (150, 188, 204), .7); e_ = np.clip((np.linalg.norm(pos[k]-A_([-277, -52, 402]), axis=1)-88)/40, 0, 1); col[k] *= (1-.25*e_)[:, None]
        k = is_('ArmL', 'ArmR', 'LegL', 'LegR'); m = k & ((lu > 178) | (cr < 16)); heal(m, k & ~m); k = is_('Neck') & (cr < 18) & (lu > 90); heal(k, is_('Neck') & ~k); k = is_('FootL', 'FootR'); m = k & (lu > 205); heal(m, k & ~m)
    if n == 'oboro':
        k = is_('Body'); m = k & ((lu > 120) & (cr < 30) | (pos[:, 2] < 335) | (np.abs(nor[:, 2]) > .6)); tex(m, 'tex_ita', 2.6, (40, 48, 54)); sh = k & (np.abs(np.abs(pos[:, 0])-135) < 40) & (pos[:, 2] < 250) & ((pos[:, 1] < -192) | (pos[:, 1] > 192)); tex(sh, 'tex_ita', 3., (50, 74, 100))
        gd = k & ((np.abs(np.abs(pos[:, 1])-184) < 26) & ((np.abs(pos[:, 2]-512) < 13) | (np.abs(pos[:, 2]-222) < 12)) & (np.abs(pos[:, 0]) > 112) | (np.abs(pos[:, 0]) > 143) & (np.abs(pos[:, 2]-526) < 6)); tex(gd, 'tex_kara', 2., (52, 118, 158), .8)      # 角の金具
        k = is_('Roof'); m = k & ((lu > 88) & (cr < 30) & (np.abs(pos[:, 0]) < 246) | (np.abs(pos[:, 0]) < 70) & (nor[:, 2] > .5) | (np.abs(pos[:, 0]) < 200) & (np.abs(pos[:, 1]) < 255) & (nor[:, 2] < -.3)); tex(m, 'tex_ita', 2.6, (36, 42, 46)); m = k & (np.abs(pos[:, 1]+15) > 262) & (pos[:, 2] > 640); tex(m, 'tex_kara', 2., (46, 104, 140), .8)
        for q, cx in (('WheelL', 180), ('WheelR', -180)): k = is_(q); tex(k, 'tex_ita', 2.8, (52, 76, 104)); r = np.hypot(pos[k, 1]+10, pos[k, 2]-157); col[k] *= (1-.42*np.exp(-((r-131)/4)**2)-.3*np.clip((r-150)/10, 0, 1)-.25*np.exp(-((r-34)/5)**2))[:, None]; m = k & (np.hypot(pos[:, 1]+10, pos[:, 2]-157) < 22) & (np.abs(pos[:, 0]) > 212); tex(m, 'tex_kara', 2., (40, 92, 124), .8)
        k = is_('Sudare'); put(k, (74, 122, 150), .2); col[k] *= (.72+.28*np.sin(pos[k, 2]*1.05)-.25*np.clip(np.cos(pos[k, 0]*.19), .82, 1)+.2)[:, None]; k = np.char.startswith(nmz, 'Lamp'); dz = np.abs(pos[k, 2]-447); base = A_([44, 52, 182])*(.82+.18*np.cos((pos[k, 2]-447)*2*np.pi/8.5))[:, None]; col[k] = np.where(((dz > 35.5) & (dz < 45))[:, None], A_([26, 28, 30]), np.where((pos[k, 2] < 447-44)[:, None], A_([40, 44, 128]), np.where((dz >= 45)[:, None], A_([40, 40, 40]), base)))
        put(is_('Rope'), (64, 92, 108), .4); k = is_('RagL', 'RagR'); col[k] = A_([50, 48, 52])*(.8+.4*np.clip((pos[k, 2]-60)/180, 0, 1))[:, None]; put(is_('TeethU', 'TeethD'), (120, 156, 168), .25)
        k = is_('Eyes'); cx = np.sign(pos[k, 0])*57; r = np.hypot(pos[k, 0]-cx, pos[k, 2]-397); fr = pos[k, 1] < -226; q = A_([188, 200, 206])*(1.04-.35*np.clip(r/26, 0, 1)**2)[:, None]; m = np.clip((7.2-r)/1.5, 0, 1)[:, None]; pu = np.clip((3.2-r)/1.2, 0, 1)[:, None]; q = q*(1-m)+A_([88, 96, 104])*m; q = q*(1-pu)+A_([16, 16, 18])*pu; col[k] = np.where(fr[:, None], q, A_([110, 112, 150]))
        k = is_('Face') & (((pos[:, 0]/57)**2+((pos[:, 2]-280)/43)**2) < 1) & (pos[:, 1] > -242); col[k] = A_([26, 22, 34]); k = is_('Face') & (pos[:, 1] > -200); m = k & ((cr < 24) | (lu > 170) | (col[:, 1] > col[:, 2]-6)); heal(m, is_('Face') & ~m & (np.abs(pos[:, 2]-300) < 190) & (cr > 22) & (lu > 70)); k = is_('Face') & (pos[:, 1] > -150); col[k] *= .25
    if n == 'honeonna':
        k = np.flatnonzero(is_('Skirt')); q, a = wrap(k, lambda z: np.interp(z, (0, 30, 60, 110, 190, 400, 560), (225, 205, 172, 132, 104, 92, 78)), 60, 2.35); w0 = wt[k] > .05; m = np.clip((np.where(w0, 1.75, 9.)-a)/.3, 0, 1)[:, None]; col[k] = col[k]*(1-m)+q*m; ins = (nor[k, 0]*pos[k, 0]/150+nor[k, 1]*(pos[k, 1]-40)/140) < -.15; col[k[ins]] = A_([24, 24, 40])
        lu = col.mean(1); cr = col.max(1)-col.min(1); good0 = wt > .25; bone = is_('Ribs', 'Neck', 'FootL', 'FootR'); tex(bone, 'tex_ito', 2., (116, 150, 168), .5); k = is_('Ribs'); dp = np.clip(1-np.hypot(pos[k, 0]/66, (pos[k, 1]-6)/68), 0, 1); col[k] *= (1-.75*np.clip(dp*3, 0, 1))[:, None]; k = is_('Ribs') & (np.hypot(pos[:, 0]/38, (pos[:, 1]-20)/34) < 1) & (np.abs(pos[:, 2]-730) < 68); col[k] = A_([22, 26, 36])
        put(is_('Hair'), (26, 24, 26), .3); col[is_('Hair')] *= (1+.5*np.clip(np.sin((np.arctan2(pos[:, 0]+4, pos[:, 2]-930))*34+pos[:, 1]*.05), 0, 1))[is_('Hair'), None]; put(is_('Locks'), (22, 20, 22), .2); tex(is_('Pins'), 'tex_kara', 2., (66, 146, 190), .8); tex(is_('Sao'), 'tex_ita', 3., (40, 60, 92)); k = is_('Sao') & (pos[:, 2] < 185); col[k] *= .8
        k = is_('ArmL', 'ArmR'); m = k & ((lu > 205) | (cr < 14) | (col[:, 2] > col[:, 1]*1.5)); heal(m, k & ~m); k = is_('Skull', 'Jaw'); m = k & ((lu < 80) & (pos[:, 2] > 914) & (np.abs(pos[:, 0]+4) > 26) | (pos[:, 1] > -112) & (lu < 105) | (cr < 12) & (lu > 222) & (pos[:, 1] > -130)); heal(m, k & ~m & (lu > 105)); f_ = A_([.93, .99, 1.02]); col[k] = np.minimum(col[k]*f_, 224); ex = np.abs(np.abs(pos[:, 0]+4)-21.5); k = is_('Skull') & (pos[:, 1] < -126) & ((ex/12.6)**2+((pos[:, 2]-899)/9.8)**2 < 1) & (pos[:, 1] > -160+ex*.4); dp = np.clip((pos[k, 1]+160)/16, 0, 1)[:, None]; col[k] = A_([62, 80, 92])*(1-dp)+A_([16, 18, 24])*dp; k = is_('Skull') & (np.abs(np.abs(pos[:, 0]+4)-4) < 4.6) & (np.abs(pos[:, 2]-877) < 10) & (pos[:, 1] > -164) & (pos[:, 1] < -148); col[k] = A_([22, 26, 34])
        k = is_('TeethU', 'TeethD'); p = pos[k]; g_ = np.where(np.isin(nmz_, ('TeethU',))[k], np.clip((p[:, 2]-860)/9, 0, 1), np.clip((853-p[:, 2])/9, 0, 1)); col[k] = A_([176, 204, 214])*(1-.5*g_**1.6)[:, None]
        k = is_('Skull', 'Jaw') & (pos[:, 2] < 867) & (pos[:, 2] > 846) & (np.hypot(pos[:, 0]+4, (pos[:, 1]+131)*.62) < 23); col[k] *= .42
        k = is_('Mask'); p = pos[k]; rx = p[:, 0]+4; out_ = nor[k, 1] < -.1; sp = np.exp(-(((rx+20)/6)**2+((p[:, 2]-931)/2.6)**2)); ed_ = np.exp(-((np.sqrt(((rx+21.5)/13)**2+((p[:, 2]-899)/9.4)**2)-1)/.16)**2); ck = np.min([np.hypot(rx-a, p[:, 2]-b) for a, b in np.c_[np.interp(np.linspace(0, 1, 60), np.linspace(0, 1, 9), (10, 15, 8, 12, 1, -3, -10, -18, -28)), np.interp(np.linspace(0, 1, 60), np.linspace(0, 1, 9), (958, 938, 925, 914, 904, 896, 884, 873, 868))]], 0); col[k] = np.where(out_[:, None], A_([212, 222, 226])*(1-.12*np.clip((890-p[:, 2])/22, 0, 1)-.42*sp-.30*ed_-.55*np.exp(-(ck/1.6)**2))[:, None], A_([48, 60, 70]))
        k = is_('Neck'); col[k] *= A_([.70, .74, .80])*(.86+.22*np.sin(np.arctan2(pos[k, 0], 40)*30+pos[k, 1]*.03))[:, None]
        k = is_('ArmL', 'ArmR') & (pos[:, 2] > 560); tex(k, 'tex_ito', 2., (116, 150, 168), .5); k = np.flatnonzero(is_('Robe')); p = pos[k]; pl = lambda Q: np.min([np.linalg.norm(p-a-np.clip((p-a)@(b-a)/((b-a)@(b-a)), 0, 1)[:, None]*(b-a), axis=1) for a, b in zip(A_(Q, float)[:-1], A_(Q, float)[1:])], 0); Q_ = [[(136, 30, 764), (122, -40, 752), (76, -84, 706), (20, -100, 668), (-34, -98, 642)], [(-136, 30, 764), (-122, -40, 752), (-76, -84, 706), (-16, -96, 662), (30, -94, 640)], [(136, 30, 764), (112, 82, 742), (50, 104, 716), (0, 108, 710), (-50, 104, 716), (-112, 82, 742), (-136, 30, 764)]]
        do = np.min([pl(q) for q in Q_], 0); di = np.min([pl(A_(q, float)+[0, 0, 13]) for q in Q_], 0); wk = (np.abs(nor[k, 1]) < .55) | (lu[k] > 150) & (cr[k] < 30); fl = np.clip(np.sin(p[:, 0]*.33+1)*np.sin(p[:, 2]*.41)*np.sin(p[:, 1]*.29+2)*4-1.6, 0, 1)[:, None]; bk = A_([36, 42, 46])*(1-fl)+A_([62, 116, 146])*fl; be = A_([98, 140, 166])*(.85+.15*np.sin(p[:, 0]*.2+p[:, 1]*.23))[:, None]; m = wk & (do < 20.5); col[k[m]] = bk[m]; m = (wk | (nor[k, 2] > .4)) & (di < 10.8) & (di < do); col[k[m]] = be[m]; m = (di > 10.8) & (p[:, 1] > 12) & (p[:, 1] < 98) & (p[:, 2] > 716) & (do > 11) & (np.abs(p[:, 0]) < np.interp(p[:, 2], (716, 726, 744, 775), (40, 60, 114, 130))) & (nor[k, 1] < .6) | (p[:, 1] < 60) & (do > 19.5) & (di > 11) & (np.abs(p[:, 0]) < np.interp(p[:, 2], (655, 706, 752, 775), (8, 74, 120, 134))) & (p[:, 1] < 99) & (p[:, 1] > -92) & (p[:, 2] > 656); col[k[m]] = A_([24, 26, 32])
        k = is_('Robe') & (cr < 20) & (lu > 150); col[k] = A_([34, 40, 44]); k = is_('SleeveL', 'SleeveR') & (pos[:, 2] > 690) & (cr < 45); heal(k, is_('SleeveL', 'SleeveR') & (pos[:, 2] > 600) & (cr > 60) & (lu > 60))
        for q in ('SleeveL', 'SleeveR'): sg = 1 if q[-1] == 'L' else -1; k = is_(q) & (np.linalg.norm((pos-A_([sg*246, -26, 498]))/A_([34, 42, 46]), axis=1) < 1.03) & (sg*pos[:, 0] < 244); col[k] = A_([26, 26, 40])
        k = is_('Skirt', 'SleeveL', 'SleeveR', 'Robe', 'Obi', 'Bow', 'Under'); m = k & (cr < 14) & (lu > 120); heal(m, k & ~m)
    if n == 'tsuchigumo':
        from ch4_shape import TSU
        lg = np.char.startswith(nmz, 'Leg') | np.char.startswith(nmz, 'Palp') | np.char.startswith(nmz, 'Fang'); t = _tri('tex_kumo', 2.2, lg); g_ = t.mean(1, keepdims=True); base = g_/g_.mean()*A_([44, 62, 84]); good_ = np.clip((cr[lg]-22)/14, 0, 1)[:, None]*(lu[lg][:, None] < 150); col[lg] = base*(1-.7*good_)+col[lg]*.7*good_
        tip = np.clip((44-pos[lg][:, 2])/40, 0, 1)*np.char.startswith(nmz[lg], 'Leg'); fg = np.char.startswith(nmz[lg], 'Fang')*np.clip((190-pos[lg][:, 2])/70, 0, 1); col[lg] *= (1-.55*np.maximum(tip, fg))[:, None]
        heal((nmz == 'Belly') & (cr < 20), (nmz == 'Belly') & (cr >= 20)); put(nmz == 'Eyes', (16, 15, 17), .1); k = nmz == 'Roots'; t = _tri('tex_ita', 3., k).mean(1, keepdims=True); col[k] = t/t.mean()*A_([44, 58, 72])
    if n == 'jorogumo':
        from ch4_shape import JOR
        k = np.char.startswith(nmz, 'Leg'); t = _tri('tex_kara', 2.4, k); g_ = t.mean(1, keepdims=True); nk = nmz[k]; d_ = np.full(k.sum(), 1e9); t = g_/g_.mean()*A_([40, 40, 47])
        for i, q in enumerate(JOR):
            m = np.char.startswith(nk, f'Leg{i+1}'); pp = np.abs(pos[k][m]*[1, 0, 0])+pos[k][m]*[0, 1, 1]
            for j in (1, 2): d_[m] = np.minimum(d_[m], np.linalg.norm(pp-A_(q[j]), axis=1))
            t[m] *= (1-.45*np.clip((70-pp[:, 2])/70, 0, 1))[:, None]
        r_ = np.exp(-((d_-13)/5)**2)[:, None]; col[k] = t+r_*A_([20, 24, 34])
        t = _tri('tex_ito', 2.0, nmz == 'Abdomen'); k = np.flatnonzero(nmz == 'Abdomen'); bad = (pos[k][:, 1] < 60) | (pos[k][:, 2] < 214); g_ = t.mean(1, keepdims=True); f_ = g_/g_.mean()*A_([116, 156, 168]); m_ = np.clip((60-pos[k][:, 1])/60, 0, 1)+np.clip((236-pos[k][:, 2])/50, 0, 1); m_ = np.clip(m_, 0, 1)[:, None]; col[k] = col[k]*(1-m_)+f_*m_
        k = nmz == 'Beams'; t = _tri('tex_ita', 3., k).mean(1, keepdims=True); col[k] = t/t.mean()*A_([48, 66, 86]); put(nmz == 'Threads', (120, 150, 160), .15); k = (nmz == 'Threads') & (pos[:, 2] > 300); put(k, (46, 44, 122), .1); put(nmz == 'Hair', (24, 22, 24), .3)
        k = np.flatnonzero(nmz == 'Sleeve'); t = cv2.imread(f'{ROOT}/art/raw/tex_tsuru.jpg').astype(np.float32); h_, w_ = t.shape[:2]; p = pos[k]; an = np.arctan2(p[:, 1]+152, p[:, 0]+108); u_ = (an/6.2832*150+75)*w_/300; v_ = (440-p[:, 2])*w_/300; c_ = t[(v_.astype(int)) % h_, u_.astype(int) % w_]; e_ = np.clip((190-p[:, 2])/90, 0, 1)[:, None]*.35; col[k] = (c_*.72+c_.mean(1, keepdims=True)*.28)*.72*(1-e_)
        fl = np.isin(nmz, ('ArmL', 'ArmR', 'Body')); k = fl & (lu > 178) & (cr < 14); heal(k, fl & ~k)
        bl = fl & ((col[:, 0] > col[:, 2]+10)); heal(bl, fl & ~bl)      # 藍の袖の色が、肌に写った所
        w_ = _tri('tex_ito', 2.4, nmz == 'Body').mean(1, keepdims=True); k = np.flatnonzero(nmz == 'Body'); z_ = pos[k][:, 2]; y_ = pos[k][:, 1]; x_ = pos[k][:, 0]; m_ = np.zeros(len(k))
        for z, y, rx, ry, tl in ((388, -131, 63, 54, .10), (371, -122, 60, 52, -.14), (354, -112, 56, 49, .08), (246, -44, 58, 56, .1), (231, -36, 63, 60, -.12), (216, -28, 68, 66, .06)): a = np.arctan2((y_-y)/ry, x_/rx); m_ = np.maximum(m_, np.clip((8.5-np.abs(z_-z-tl*70*np.cos(a)))/2, 0, 1)*np.clip((np.hypot(x_/rx, (y_-y)/ry)-.9)/.05, 0, 1))
        low = np.clip((222-z_)/16, 0, 1); m_ = np.maximum(m_, low)[:, None]; col[k] = col[k]*(1-m_)+w_/w_.mean()*A_([128, 164, 174])*m_
    if n == 'momen': heal((nmz == 'Body') & (pos[:, 2] < 260) & (cr < 12), (nmz == 'Body') & (pos[:, 2] < 420) & (cr >= 16)); put(nmz == 'Fray', (118, 144, 158), .2); put(nmz == 'Pins', (52, 62, 92), .1); k = nmz == 'Face'; col[k] *= .42; k = (nmz == 'Hood') & (np.hypot(pos[:, 0]/58, (pos[:, 2]-882)/72) < .98) & (pos[:, 1] > -88) & (nor[:, 1] < .2); col[k] *= .45
    if n == 'ningyo':
        w_ = np.char.startswith(nmz, 'UpArm') | np.char.startswith(nmz, 'LoArm') | np.char.startswith(nmz, 'Thigh') | np.char.startswith(nmz, 'Shin') | np.char.startswith(nmz, 'Hand') | np.char.startswith(nmz, 'Foot'); k = w_ & ((cr < 24) | (col[:, 1] > col[:, 2])); heal(k, w_ & ~k, 4); k = np.isin(nmz, ('Body', 'CuffL', 'CuffR')) & (col[:, 1] > col[:, 2]-3); heal(k, np.isin(nmz, ('Body', 'CuffL', 'CuffR')) & ~k)
        put(nmz == 'Hair', (30, 32, 38), .3); put(nmz == 'Strings', (88, 116, 134), .2); k = nmz == 'Mask'; g_ = np.clip((col[k].mean(1)-60)/130, .25, 1.15)[:, None]; col[k] = np.where((cr[k] > 46)[:, None], col[k], A_([176, 190, 196])*g_)
if n in CH7: col = ch7_paint.paint(n, nmz, pos, nor, col, wt, S, c)
if n in CH6: col = ch6_paint.paint(n, nmz, pos, nor, col, wt, S, c, load)
if n in ('kappa', 'dorotabo', 'gama', 'ushioni'):      # 輪郭から拾った灰色を埋める
    lu = col.mean(1); cr = col.max(1)-col.min(1); k = (cr < {'kappa': 13, 'dorotabo': 17, 'gama': 13, 'ushioni': 5}[n]) & (lu > {'kappa': 112, 'dorotabo': 86, 'gama': 120, 'ushioni': 150}[n]) & ~np.isin(nmz_, ('Eye',)); k |= (cr < 26) & (lu > 150) & (n in ('kappa', 'dorotabo')); k |= (n == 'gama') & (nmz_ == 'Head') & (np.hypot(pos[:, 1]+226, pos[:, 2]-516) < 62) & (np.abs(pos[:, 0]) > 40) & (cr < 26) & (lu > 96); gi = np.flatnonzero(~k)[::3]; dd, ii = cKDTree(np.c_[pos[gi], nor[gi]*10]).query(np.c_[pos[k], nor[k]*10], k=6, workers=2); col[k] = np.median(col[gi][ii], 1); print('斑点', int(k.sum()))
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
if n == 'enkei':      # 脇の黒い染みを、まわりの衣の色で埋める
    b_ = (nmz_ == 'Body') & (np.abs(pos[:, 0]) > 52) & (pos[:, 2] > 585) & (pos[:, 2] < 790) & (pos[:, 1] < 60); k = b_ & (ndi.uniform_filter1d(col.mean(1), 1) < 44); gi = np.flatnonzero(b_ & (col.mean(1) > 58))[::2]; dd, ii = cKDTree(np.c_[pos[gi]*[1, 1, .5], nor[gi]*8]).query(np.c_[pos[k]*[1, 1, .5], nor[k]*8], k=6, workers=1); col[k] = np.median(col[gi][ii], 1); print('染み', int(k.sum()))
if n in NPC_ and 'HandL' in names:      # 手：前の絵の手から肌の色だけを取り、手の形に合わせて塗る
    k = np.isin(nmz_, ('HandL', 'HandR')) & (nor[:, 1] < -.3); im = load(S['front'], S['m_front']); x, y = fx(pos[k]); q = np.stack([ndi.map_coordinates(im[..., i], [y, x], order=1, mode='nearest') for i in range(3)], 1); lo_ = np.percentile(pos[k][:, 2], 45); q = q[(pos[k][:, 2] < lo_) & (q[:, 2]-q[:, 0] > 26)]; l_ = q.mean(1); q = q[(l_ > np.percentile(l_, 55)) & (l_ < np.percentile(l_, 95))]; base = np.median(q, 0); k = (nmz_ == 'Head') & (nor[:, 1] < -.5); f_ = col[k]; f_ = f_[(f_[:, 2]-f_[:, 0] > 26) & (f_.mean(1) > np.percentile(f_.mean(1), 50))]; f_ = np.median(f_, 0); base = base*.35+f_*base.mean()/f_.mean()*.65 if n not in ('namie', 'genji') else f_*.93; print('手の肌', base.round())
    from npc_shape import cuff_end; h_ = d['hands'].item()['a']; e_, a_, b_ = [np.array(q, float) for q in h_[0]]; w_ = (b_+np.array(h_[1], float))/2; q_ = cuff_end(n, a_, w_)
    if n not in ('rokurota', 'ibuki', 'oboro_hito', 'menya'):      # 袖口の布は、すぐ上の袖の色を写す。口の内側は暗く
        ax = (q_-a_)/np.linalg.norm(q_-a_)
        for nm_, sg in (('ArmL', 1), ('ArmR', -1)):
            k0 = np.flatnonzero(nmz_ == nm_); p = pos[k0]*[sg, 1, 1]; N_ = nor[k0]*[sg, 1, 1]; u = (p-q_) @ ax; r = p-q_-u[:, None]*ax; rr = np.linalg.norm(r, axis=1); cu = (rr < 29) & (u > -58) & (u < 30); src = k0[~((np.linalg.norm(p-a_-((p-a_) @ ax)[:, None]*ax, axis=1) < 34) & (u > -70)) & (p[:, 2] > a_[2]-20)]
            q_n = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-6); sk_ = ((q_n(col[k0]) @ q_n(base)) > .9965) & (col[k0].mean(1) > base.mean()*.62) & (u > -75) & (rr < 75) & ~cu & (n != 'genji')      # 袖に写り込んだ、三面図の手の肌
            src = np.setdiff1d(src, k0[sk_])
            if sk_.sum() and len(src): dd, ii = cKDTree(np.c_[pos[src][::2], nor[src][::2]*12]).query(np.c_[pos[k0[sk_]], nor[k0[sk_]]*12], k=5, workers=1); col[k0[sk_]] = np.median(col[src][::2][ii], 1)
            if cu.sum() and len(src): t = pos[k0[cu]]-ax*[sg, 1, 1]*62; dd, ii = cKDTree(np.c_[pos[src][::2], nor[src][::2]*12]).query(np.c_[t, nor[k0[cu]]*12], k=3, workers=1); col[k0[cu]] = col[src][::2][ii].mean(1); i_ = cu & ((N_*r).sum(1) < 0); col[k0[i_]] *= .38; ed_ = cu & ~i_ & (u > -4); col[k0[ed_]] *= .8
            if n in nhand.SIZE8:      # 塗り直した所の境目のギザギザを、まわりとならす
                nb = (rr < 80) & (u > -100) & (u < 50); g_ = k0[nb]; X_ = np.c_[pos[g_], nor[g_]*7]; dd, ii = cKDTree(X_[::3]).query(X_, k=22, workers=1); w_n = np.exp(-(dd/4)**2)[..., None]+1e-6; av_ = (col[g_[::3]][ii]*w_n).sum(1)/w_n.sum(1); mx = lambda m: (lambda f: 4*f*(1-f))(m[nb][::3][ii].mean(1)); e_w = np.clip(1.6*np.maximum(mx(cu | sk_), mx(i_)), 0, 1)[:, None]; col[g_] = col[g_]*(1-e_w)+av_*e_w
    if n == 'oboro_hito': base = np.array([119, 142, 178.])
    if n == 'genji': print('手の色', base); base = np.array([106, 141, 192.])      # 日に焼けた手
    for nm_ in ('HandL', 'HandR'): k = nmz_ == nm_; col[k] = nhand.paint(n, d['hands'].item()['a'], nm_, pos[k], nor[k], base)
img = np.zeros((T, T, 3), np.float32); img[on] = np.clip(col, 0, 255)
if n in P8:      # 画素より細い三角へ、自分の部品の色を敷く（隣の部品の色がにじむのを防ぐ）
    from scipy.spatial import cKDTree
    uv_ = np.stack([UV[:, 0]*T-.5, (1-UV[:, 1])*T-.5], 1); on2_ = on.copy(); fc = uv_[F].mean(1).round().astype(int).clip(0, T-1); own = np.zeros((T, T), '<U12'); own[on] = nmz_; nmF = np.array([str(names[int(k_)]) for k_ in I[F[:, 0]]]); bad_ = np.flatnonzero(own[fc[:, 1], fc[:, 0]] != nmF); print('細い三角', len(bad_))
    for q_ in set(nmF[bad_]):
        k_ = nmz_ == q_; b_ = bad_[nmF[bad_] == q_]
        if not k_.any(): continue
        L_ = np.ptp(uv_[F[b_]], axis=1).max(1); w_ = np.linspace(0, 1, int(min(L_.max(), 200)*2)+3)[None, :, None]; px, ps = [], []
        for a_, b2 in ((0, 1), (1, 2), (2, 0)):
            u0, u1, p0, p1 = uv_[F[b_, a_]][:, None], uv_[F[b_, b2]][:, None], P[F[b_, a_]][:, None], P[F[b_, b2]][:, None]; pt, p3 = (u0*(1-w_)+u1*w_).reshape(-1, 2), (p0*(1-w_)+p1*w_).reshape(-1, 3)
            for f_ in (np.floor, np.ceil): px.append(f_(pt).astype(int).clip(0, T-1)); ps.append(p3)
        px, ps = np.concatenate(px), np.concatenate(ps); ok = ~on[px[:, 1], px[:, 0]]; px, ps = px[ok], ps[ok]
        if not len(px): continue
        _, i_ = np.unique(px[:, 1]*T+px[:, 0], return_index=True); px, ps = px[i_], ps[i_]; img[px[:, 1], px[:, 0]] = img[on][np.flatnonzero(k_)[cKDTree(pos[k_]).query(ps)[1]]]; on2_[px[:, 1], px[:, 0]] = True
else: on2_ = on
i = ndi.distance_transform_edt(~on2_, return_distances=False, return_indices=True); img = img[tuple(i)]
gr = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)/255; h = np.clip((gr-ndi.gaussian_filter(gr, 9))+.5*(ndi.gaussian_filter(gr, .8)-ndi.gaussian_filter(gr, 3)), -.16, .16)
if OT_: q_ = np.zeros((T, T), np.float32); q_[on] = otomo.HGT; h = h*.6+q_*.040      # 毛束の盛り上がり
X7 = ch7_paint.EXTRA7 if n in CH7 else None
if X7: q_ = np.zeros((T, T), np.float32); q_[on] = X7[0]; h = h*.35+q_*.075
gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0)/8, cv2.Sobel(h, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(on, iterations=2); gx[~e] = gy[~e] = 0
nm = np.stack([-gx*6, gy*6, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5; ro = np.full((T, T), c['rough'], np.float32)+(gr-.4)*.2; ro[on] = np.where(nmz == 'Eyes', .16, ro[on]); ro[on] = np.where(nmz == 'Eye', .12 if n != 'gama' else .4, np.where(np.char.startswith(nmz, 'Sickle'), .45, np.where(nmz == 'Bells', .5, ro[on]))); ro[on] = np.where(np.isin(nmz, ('Glass', 'Hitomi', 'Lid')), .2, ro[on]) if n == 'ungaikyo' else ro[on]; ro = np.clip(ro, .08, .95)
if X7: ro[on] = np.clip(X7[1], .1, .95)
if n in ('shishi', 'shishihead'): import lion; ro[on] = np.select([nmz == k for k in lion.ROUGH], [v+(gr[on]-.4)*-.12 for v in lion.ROUGH.values()], ro[on]).clip(.1, .95)
if n == 'shishihead': np.savez(f'{WORK}/shishihead_x.npz', P=P, F=F, U=UV, I=I, names=names)
0
cv2.imwrite(f'{ROOT}/art/tex/{n}_color.jpg', np.clip(img, 0, 255).astype(np.uint8), [1, 93]); cv2.imwrite(f'{ROOT}/art/tex/{n}_normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(f'{ROOT}/art/tex/{n}_rough.jpg', (ro*255).astype(np.uint8), [1, 90])
mat = bpy.data.materials.new(n); mat.use_nodes = True; nt = mat.node_tree; bs = nt.nodes['Principled BSDF']
for fn, slot in ((f'{n}_color.jpg', 'Base Color'), (f'{n}_rough.jpg', 'Roughness'), (f'{n}_normal.png', 'Normal')):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{ROOT}/art/tex/{fn}')
    if slot != 'Base Color': t.image.colorspace_settings.name = 'Non-Color'
    if slot == 'Normal': q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], bs.inputs[slot])
    else: nt.links.new(t.outputs[0], bs.inputs[slot])
for o in objs: o.data.materials.clear(); o.data.materials.append(mat)
if n == 'haha':      # そろえた面の向きを、模型そのものにも持たせる
    b = 0
    for o in objs:
        L = len(o.data.loops)
        if o.name in ('Head', 'Kubi'): o.data.normals_split_custom_set(N[b:b+L].tolist())
        b += L
bpy.ops.wm.save_as_mainfile(filepath=f'{WORK}/mob_{n}.blend')
if n in CH7 or n in P8: np.savez(f'{WORK}/tex7_{n}.npz', P=P, F=F, U=UV, N=N, I=I, names=names)      # tools/cmp7.py が、三面図と並べて見る
# 確認用の絵：絵を貼った形を4方向から
tx = img; q = []; W = 1400 if n == 'kamaitachi' else 640
for deg in (0, -50, -90, 180, 130):
    a = np.radians(deg); R = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); V = (P-[0, 80*(n == 'kamaitachi'), 0]) @ R.T; nn = N @ R.T; uv, dep = project(V, 'front', .8, 1000 if n == 'kamaitachi' else 560, 860 if n != 'kamaitachi' else 540); zb, o, f = raster(uv, dep, F, np.c_[UV, nn].astype(float), 1000 if n == 'kamaitachi' else 560, 860 if n != 'kamaitachi' else 540)
    cl = np.stack([ndi.map_coordinates(tx[..., i], [(1-o[..., 1])*T-.5, o[..., 0]*T-.5], order=1, mode='nearest') for i in range(3)], 2); l = np.clip(o[..., 2]*-.45-o[..., 3]*.65+o[..., 4]*.6, 0, 1)[..., None]; r = cl*(.45+.75*l); r[f < 0] = (54, 58, 60); q.append(np.clip(r, 0, 255).astype(np.uint8))
cv2.imwrite(f'{WORK}/tex_{n}.jpg', np.hstack(q[:2]+q[3:] if n != 'kamaitachi' else [np.vstack(q[:3])])); print('完了', round(time.time()-t0, 1))
