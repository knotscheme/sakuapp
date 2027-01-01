"""小さな敵を Roblox 用にまとめる：模型（art/rbx/<名前>.glb）、質感、動き（rbx/src/shared/Motion/<名前>/）。python tools/rbx_mob.py [名前...]
動きの形は tools/export_motion.py と同じ。先に tools/mob_motion.py で $WORK/<名前>_anim.npz を作っておく。"""
import base64, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2
from mob_shape import CFG
from mob_rig import skel, EXTRA
from scipy.ndimage import gaussian_filter1d as gs
from scipy.spatial.transform import Rotation as Ro
A = np.array; C = A([[-1., 0, 0], [0, 0, 1], [0, 1, 0]]); OUT = f'{ROOT}/art/rbx'
FIT = dict(onpumushi=('Paw1L', 'Paw1R', 'Mune', 'Hips'), uwabaki=('Toe', 'Tab', 'Upper', 'Hips'), tobibako=('PawFL', 'PawFR', 'Za', 'Hips'), dankazoe=('Thigh1L', 'Thigh1R', 'Head', 'Hips'), kageboshi=('FootL', 'FootR', 'Lens', 'Hips'), kama=('WaL', 'WaR', 'Head', 'Hips'), isonade=('FootL', 'FootR', 'Head', 'Hips'), bakegani=('Coxa1L', 'Coxa1R', 'StalkL', 'Hips'), nekomata=('HPawL', 'HPawR', 'Head', 'Hips'), teshoji=('FootL', 'FootR', 'Face', 'Hips'), chochin=('HandL', 'HandR', 'Eye', 'Hips'), oboro=('WheelL', 'WheelR', 'Face', 'Hips'), shishi=('HPawL', 'HPawR', 'Head', 'Hips'), momen=('HandL', 'HandR', 'Head', 'Hips'), ningyo=('HandL', 'HandR', 'Head', 'Hips'), tsuchigumo=('FangL', 'FangR', 'Head', 'Hips'), jorogumo=('HandL', 'HandR', 'Head', 'Hips'), dorotabo=('Stump', 'HandR', 'Head', 'Hips'), ushioni=('Femur1L', 'Femur1R', 'Head', 'Hips'), mokugyo=('HandL', 'HandR', 'Pad', 'Hips'), karakasa=('HandL', 'HandR', 'Eye', 'Hips'), shiro=('HPawL', 'HPawR', 'Head', 'Hips'), kitsune=('HPawL', 'HPawR', 'Head', 'Hips'), kamaitachi=('HPawL', 'HPawR', 'Head', 'Hips'))      # 骨の向きを合わせる目印：左, 右, 上, 基準
for n in sys.argv[1:] or ('katashiro', 'gaki', 'karakasa', 'kamaitachi'):
    reset(); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb'); arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]; ms = [o for o in bpy.data.objects if o.type == 'MESH' and o.find_armature()]
    for o in list(bpy.data.objects):
        if o not in ms and o != arm: bpy.data.objects.remove(o)
    m = bpy.data.materials.new('body')
    for o in ms: o.data.materials.clear(); o.data.materials.append(m)
    xs = [o for o in ms if o.name.startswith('X_')]; ms = [o for o in ms if o not in xs]
    if n == 'musume':      # 髪と簪は、透ける絵を使う三つ目の網
        g_ = [o for o in xs if o.name.startswith('X_H_')]; xs = [o for o in xs if o not in g_]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in g_]; bpy.context.view_layer.objects.active = g_[0]; bpy.ops.object.join(); g_ = bpy.context.view_layer.objects.active; g_.name = g_.data.name = 'M_Hair'; g_.data.materials.clear(); g_.data.materials.append(bpy.data.materials.new('hair')); assert len(g_.data.polygons) < 19900
    kz = [o for o in xs if o.name.startswith('X_K') and n in ('mamedanuki', 'nekomata')]; xs = [o for o in xs if o not in kz]      # お供の飾り：渡した品だけ見せるので、一つずつ別の網
    if kz: m2 = bpy.data.materials.new('extra')
    for h_ in kz: h_.name = h_.data.name = 'M_Kazari'+h_.name[3:]; h_.data.materials.clear(); h_.data.materials.append(m2)
    hair = [o for o in xs if n == 'shishi' and o.name == 'X_Hair']; xs = [o for o in xs if o not in hair]
    if xs:      # 二枚目の絵を使う部品は、別の網にまとめる
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in xs]; bpy.context.view_layer.objects.active = xs[0]
        if len(xs) > 1: bpy.ops.object.join()
        x_ = bpy.context.view_layer.objects.active; x_.name = x_.data.name = 'M_Extra'; m2 = bpy.data.materials.new('extra'); x_.data.materials.clear(); x_.data.materials.append(m2)
    for h_ in hair: h_.name = h_.data.name = 'M_Extra2'; h_.data.materials.clear(); h_.data.materials.append(m2); xs = xs+[h_]
    if n == 'musume': hair = [g_]
    hair = hair+kz
    SPLIT = dict(yopiano=tuple(m_+b_+s_ for m_, b_ in (('Le', 'UpperArm'), ('Le', 'Forearm'), ('Br', 'Hand'), ('Le', 'Thigh'), ('Le', 'Shin'), ('Le', 'Meta'), ('Br', 'Paw')) for s_ in 'LR')+('InTail', 'InTail1', 'WoTail1', 'WoTail4', 'FeTail4'), dankazoe=tuple(f'{b}{i}{s}' for b in ('WdThigh', 'MtThigh', 'WdShin') for i in range(1, 14) for s in 'LR'), kageboshi=('Nuno', 'Sumi', 'Himo', 'Shizuku', 'PhPhotoA', 'PhPhotoB', 'PhPhotoC', 'KoPhotoA', 'KoPhotoB', 'KoPhotoC'), tenko=('Kuda', 'Kubi', 'Kemu', 'Rope', 'Bell', 'Zetsu', 'Globe', 'InkL', 'InkR', 'Sashi', 'Hakuboku'), nue=('Hair', 'Ke', 'Rope', 'Skirt', 'Aka', 'SodeL', 'Tufts'), bakedanuki=('Hat', 'Rope', 'Coin', 'Pail', 'Hoop', 'Cord', 'GetaL', 'GetaR', 'StrapL', 'StrapR'), nadakichi=('Nawa', 'Toro', 'Hoya', 'Koshi', 'HandL', 'HandR'), isonade=('Rope', 'Hooks', 'Barn', 'Hole'), funayurei=('Mino', 'Weed', 'HatRope'), mamedanuki=('Scarf', 'EndL', 'EndR', 'Nigiri', 'Coat'), nekomata=('Coat', 'Collar', 'Shard'), yanushi=('Thatch', 'Thatch2', 'House', 'Shoji', 'Straw', 'LampR', 'LampL', 'Rope', 'Strips', 'Apron', 'Tail', 'Beam'), gashadokuro=('Wood', 'Tatami', 'Rope', 'Rags', 'Train', 'ArmL', 'ArmR', 'Ends', 'Wrap'), musume=('Skirt', 'SkirtIn', 'Obi', 'Obiage', 'Himo', 'TareL', 'TareR', 'HaneL', 'HaneR', 'Knot'), shishi=[q+a+s for q in ('Leg', 'Fur', 'Paw', 'Claw') for a in 'FH' for s in 'LR']+['Bells'], shino=('Sao', 'HandL', 'HandR'), kitsune=('Rope', 'Bells', 'Claws', 'Straw'), oboro=('WheelL', 'WheelR', 'Sudare', 'LampFL', 'LampFR', 'LampBL', 'LampBR', 'RagL', 'RagR', 'Rope'), honeonna=('Hair', 'Pins', 'Locks', 'Mask', 'TeethU', 'TeethD', 'Skull', 'Jaw', 'Neck', 'Ribs', 'ArmL', 'ArmR', 'Sao', 'FootL', 'FootR')); two = [o for o in ms if o.name in SPLIT.get(n, ())]      # 面が多い時は、体に付ける物を別の網に分ける
    if two:
        ms = [o for o in ms if o not in two]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in two]; bpy.context.view_layer.objects.active = two[0]; bpy.ops.object.join(); two = [bpy.context.view_layer.objects.active]; two[0].name = two[0].data.name = 'M_Body2'
    KAO = dict(haha=(('Head', 'Kubi', 'Me'), ('Hair', 'Kami', 'HandL', 'HandR')))      # 顔は、縮めない別の絵（_face）を使う
    if n in KAO:
        import kao_e; al_ = [q for g_ in KAO[n] for q in g_]; q_ = [o for o in ms if o.name in al_]; assert len(q_) == len(al_); kao_e.wakeru(n, q_); ms = [o for o in ms if o not in q_]; m3 = bpy.data.materials.new('face')
        for i_, w_ in enumerate([[o for o in q_ if o.name in g_] for g_ in KAO[n]]):
            bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in w_]; bpy.context.view_layer.objects.active = w_[0]; bpy.ops.object.join(); w_ = bpy.context.view_layer.objects.active; w_.name = w_.data.name = 'M_Face'+('B' if i_ else ''); w_.data.materials.clear(); w_.data.materials.append(m3); two.append(w_); print(w_.name, len(w_.data.polygons)); assert len(w_.data.polygons) < 19900
    if n in ('menya',): import muji; ms, mu_ = muji.wakeru(n, ms); two += mu_      # 肌・口・赤い帯は、絵の無い網へ
    G4 = dict(tobibako=tuple(tuple(m_+f'Dan{i}' for m_ in ('Bo', 'Hi', 'Mt', 'Ya')) for i in (3, 4)), menya=(('Head', 'Hair', 'Eri', 'Juban', 'Men', 'Fusa', 'Himo', 'Kake', 'Kubi'),), haha=(('Himo', 'Juban', 'Mae', 'Obi', 'Ribon'),), okami=(('Head', 'Hair', 'HandL', 'HandR', 'Eri', 'Juban', 'Tasuki', 'Kushi'),), mio=(('Head', 'Hair', 'HandL', 'HandR', 'Eri', 'Juban', 'Kushi', 'Fusa', 'Himo'),), genji=(('Head', 'Hair', 'HandL', 'HandR', 'Eri', 'Hachi', 'Mamori'), ('Koshi', 'Obi', 'Waraji', 'Ashi')), otama=(('Head', 'Hair', 'HandL', 'HandR', 'Eri', 'Juban', 'Shime', 'Musubi', 'Geta'),), oboro_hito=(('Head', 'Hair', 'HandL', 'HandR', 'Eri', 'Men', 'Fusa', 'Himo', 'Kubi'), ('KoteL', 'KoteR', 'Katana', 'Kumi', 'Ashi', 'Waraji', 'Obi', 'Juban')), umibozu=(('Weed', 'Net', 'WebL', 'WebR'), ('Rope', 'Plank', 'Lantern', 'Glass', 'Lid', 'Chain'), ('Barn', 'Hole', 'Float', 'Water', 'Foam')), airobo=(('Chest', 'Neck', 'Spine', 'UpperArmL', 'UpperArmR'), ('Sword', 'Edge', 'ForearmL', 'ForearmR', 'HandL', 'HandR', 'FingAL', 'FingAR', 'FingBL', 'FingBR', 'FingCL', 'FingCR', 'ThumbL', 'ThumbR', 'ThumbBL', 'ThumbBR'), ('ThighL', 'ThighR', 'ShinL', 'ShinR', 'FootL', 'FootR')))
    if n in G4:      # 面が多い物は、三つか四つの網に分ける
        for i_, g_ in enumerate(G4[n]):
            q_ = [o for o in ms if o.name.split('.')[0][2 if n == 'airobo' else 0:] in g_]; ms = [o for o in ms if o not in q_]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in q_]; bpy.context.view_layer.objects.active = q_[0]; bpy.ops.object.join(); q_ = bpy.context.view_layer.objects.active; q_.name = q_.data.name = f'M_Body{i_+2}'; two.append(q_); print(q_.name, len(q_.data.polygons)); assert len(q_.data.polygons) < 19900
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in ms]; bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = 'M_Body'; arm.select_set(True); [x_.select_set(True) for _ in xs[:1]]; [h_.select_set(True) for h_ in hair]; [t_.select_set(True) for t_ in two]; print(n, len(o.data.polygons)); assert len(o.data.polygons) < 19900
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{n}.glb', use_selection=True, export_skins=True, export_animations=False, export_image_format='NONE')
    T_ = f'{ROOT}/art/tex/{n}_'; c = cv2.imread(T_+'color.jpg'); s = 1024; cv2.imwrite(f'{OUT}/{n}_color.jpg', cv2.resize(c, (s, s), interpolation=cv2.INTER_AREA), [1, 94]); cv2.imwrite(f'{OUT}/{n}_normal.png', cv2.resize(cv2.imread(T_+'normal.png'), (s, s), interpolation=cv2.INTER_AREA)); cv2.imwrite(f'{OUT}/{n}_rough.png', cv2.resize(cv2.imread(T_+'rough.jpg'), (512, 512), interpolation=cv2.INTER_AREA))
    if n in ('menya',): muji.kesu(n, [o]+[t_ for t_ in two if t_ not in mu_])
    if n in KAO: kao_e.nokosu(n, [o]+[t_ for t_ in two if not t_.name.startswith('M_Face')])
    if n == 'ungaikyo': import ungaikyo_himo; ungaikyo_himo.nuru()      # 紐は茶色
    if kz: [cv2.imwrite(f'{OUT}/kazari_{t_}', cv2.imread(f'{ROOT}/art/tex/kazari_{t_}'), [1, 94] if t_[-1] == 'g' and t_[0] == 'c' else []) for t_ in ('color.jpg', 'normal.png', 'rough.png')]
    if n == 'musume':
        for t_ in ('extra', 'suso', 'hair'):
            e_ = 'png' if t_ == 'hair' else 'jpg'; cv2.imwrite(f'{OUT}/{n}_{t_}_color.{e_}', cv2.resize(cv2.imread(f'{T_}{t_}_color.{e_}', -1), (s, s), interpolation=cv2.INTER_AREA), [1, 94] if e_ == 'jpg' else []); cv2.imwrite(f'{OUT}/{n}_{t_}_normal.png', cv2.resize(cv2.imread(f'{T_}{t_}_normal.png'), (s, s), interpolation=cv2.INTER_AREA)); cv2.imwrite(f'{OUT}/{n}_{t_}_rough.png', cv2.resize(cv2.imread(f'{T_}{t_}_rough.png'), (512, 512), interpolation=cv2.INTER_AREA))
    if n == 'shishi':      # 面と鬣の絵
        T_ = f'{ROOT}/art/tex/shishihead_'; cv2.imwrite(f'{OUT}/shishihead_color.jpg', cv2.resize(cv2.imread(T_+'color.jpg'), (s, s), interpolation=cv2.INTER_AREA), [1, 94]); cv2.imwrite(f'{OUT}/shishihead_normal.png', cv2.resize(cv2.imread(T_+'normal.png'), (s, s), interpolation=cv2.INTER_AREA)); cv2.imwrite(f'{OUT}/shishihead_rough.png', cv2.resize(cv2.imread(T_+'rough.jpg'), (512, 512), interpolation=cv2.INTER_AREA))
    a = np.load(f'{os.environ["WORK"]}/{n}_anim.npz'); H = CFG[n]['H']; names = [str(x) for x in a['names']]; J = A([v[1] for v in skel(n)[0].values()], float); assert names == list(skel(n)[0]); d = f'{ROOT}/rbx/src/shared/Motion/{n}'; os.makedirs(d, exist_ok=True); hi = names.index('Hips')
    for c in map(str, a['clips']):
        R, T = a[c+'_R'].astype(float), a[c+'_T'].astype(float); lp, v = a[c+'_info']; r = T[:, hi, :2]; r = np.zeros_like(r)+r.mean(0) if lp else gs(r, 2., axis=0, mode='nearest'); r = r*0+J[hi, :2] if lp else r-r[0]+J[hi, :2]      # 本体の位置は腰の真下
        P = (T-np.c_[r, np.zeros(len(r))][:, None]) @ C.T*H; Q = Ro.from_matrix((C @ R @ C.T).reshape(-1, 3, 3)).as_quat().reshape(len(R), -1, 4)
        for i in range(1, len(Q)): Q[i] *= np.where((Q[i]*Q[i-1]).sum(-1, keepdims=True) < 0, -1, 1)
        rt = (np.c_[r-r[0], np.zeros(len(r))] @ C.T*H)[:, [0, 2]]; assert np.abs(P).max() < 8; b = base64.b64encode(np.concatenate([np.round(P*4000), np.round(Q*32767)], -1).astype('<i2').tobytes()).decode(); assert len(b) < 195000, (c, len(b))
        open(f'{d}/{c}.luau', 'w').write(f'return {{ n = {len(R)}, loop = {str(bool(lp)).lower()}, speed = {v*H:.3f}, root = {{'+','.join(f'{x:.3f}' for x in rt.ravel())+f'}}, data = "{b}" }}\n'); print(' ', c, len(R), f'{v*H:.2f}m/s 進み{-rt[-1][1]:.2f}m')
    rest = {b: ((C @ (J[i]-[*J[hi, :2], 0]))*H).round(4).tolist() for i, b in enumerate(names)}
    open(f'{d}/init.luau', 'w').write('-- 骨の並びと、休みの姿勢での位置（m）\nreturn { names = {'+','.join(f'"{x}"' for x in names)+'}, rest = {'+','.join('{'+','.join(map(str, rest[x]))+'}' for x in names)+'}, fit = {'+','.join(f'"{x}"' for x in FIT.get(n, ('HandL', 'HandR', 'Head', 'Hips')))+'} }\n')
