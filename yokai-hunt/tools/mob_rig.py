"""小さな敵の骨組みと重み。python tools/mob_rig.py 名前 → $WORK/<名前>_rig.npz, art/mesh/<名前>.glb
単位は px（前=-y, 上=z, 本人の左=+x）。関節の真ん中に、曲げの半分だけ回る骨（Mid）を置いて、管のように潰れないようにする。"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); nz = lambda v: v/(np.linalg.norm(v)+1e-9)
from npc8_shape import P8
from npc_shape import NPC
import ch2_rig
from ch2_rig import RIG2, EXTRA
import ch3_rig
from ch3_rig import RIG3
import ch4_rig
import ch5_rig
from ch5_rig import RIG5
import ch6_rig
from ch6_rig import RIG6
import ch7_rig
from ch7_rig import RIG7
from npc4_shape import HAND as HAND4, LEG as LEG4
from ch4_rig import RIG4
import dog, fox, lion, airobo_rig, musume_rig, otomo_rig
LR = (('L', 1), ('R', -1))


def lr(B, n, par, p, side=True): 
    for k, s in LR: B[n+k] = (par+(k if par in B or par+k in B and par+'L' in B else ''), (s*p[0], p[1], p[2])) if par+'L' in B else (par, (s*p[0], p[1], p[2]))


def skel(n):
    """骨: 名前 → (親, 関節の位置)。LIMB: 二本の骨で目標へ届かせる手足。SOFT: 遅れて揺れる骨（先, ばね, 減衰, 垂れやすさ, 最大角）"""
    B, LIMB, SOFT = {'Root': (None, (0, 0, 0))}, {}, {}
    if n in ('katashiro', 'gaki'):
        k = n == 'katashiro'; q = ((0, 0, 560), (0, 0, 640), (0, 2, 710), (0, 4, 850), (0, 0, 892)) if k else ((0, 12, 450), (0, 14, 530), (0, 22, 630), (0, 12, 735), (0, -14, 785))
        for a, b, p in zip(('Hips', 'Spine', 'Chest', 'Neck', 'Head'), ('Root', 'Hips', 'Spine', 'Chest', 'Neck'), q): B[a] = (b, p)
        leg = ((62, 0, 505), (63, 4, 290), (63, 18, 52)) if k else ((78, 0, 400), (86, -12, 236), (82, 20, 52)); arm = ((110, 12, 800), (160, 12, 645), (205, 10, 490)) if k else ((123, 28, 690), (184, 42, 548), (252, -10, 434))
        for a, b, p in zip(('Thigh', 'Shin', 'Foot', 'UpperArm', 'Forearm', 'Hand'), ('Hips', 'Thigh', 'Shin', 'Chest', 'UpperArm', 'Forearm'), leg+arm): lr(B, a, b, p)
        for s, _ in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, -100, -52), (0, 24, -52)]); LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (.6 if s == 'L' else -.6, .55, -.6), None)
        if k:
            for s, g in LR: SOFT['Hand'+s] = ((g*222, 12, 370), 90, 11, .55, 65)
        else:
            lr(B, 'Fingers', 'Hand', (270, -30, 386)); B['Bowl'] = ('Hips', (124, 40, 448)); SOFT['Bowl'] = ((140, 55, 380), 150, 7, .8, 45)
    if n in NPC:      # 灯ノ里の人々。裾の中の足は動かさない
        k = {'tomori': (0, 0, 0), 'rokurota': (22, 8, 25), 'hatsu': (4, 4, 6)}.get(n); c = NPC[n]['face'][0]
        for a, b, p in zip(('Hips', 'Spine', 'Chest', 'Neck', 'Head'), ('Root', 'Hips', 'Spine', 'Chest', 'Neck'), ((0, 5, 500), (0, 6, 590), (0, 10, 690), (0, 8, c-15), (0, -14, c+24))): B[a] = (b, p)
        hd = {'tomori': ((92, 16, 800), (172, 14, 655), (226, -8, 535)), 'rokurota': ((118, 22, 820), (184, 34, 665), (221, 2, 545)), 'hatsu': ((98, 10, 805), (176, 8, 660), (228, -14, 545)), 'enkei': ((110, 45, 788), (194, 45, 662), (268, -4, 534)), 'ryonen': ((102, 34, 813), (158, 30, 670), (184, -4, 536)), 'otaki': ((96, 20, 808), (176, 6, 670), (240, -46, 547)), 'sayo': ((90, 38, 733), (170, 34, 622), (248, 4, 510)), **HAND4}[n]
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand'), ('Chest', 'UpperArm', 'Forearm'), hd): lr(B, a, b, p)
        for s, _ in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (.75 if s == 'L' else -.75, .5, -.45), None)
        if n in LEG4:      # 歩く人
            l = LEG4[n]
            for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), l[:3]): lr(B, a, b, p)
            for s, g in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(g*l[3][0], *l[3][1:]), (g*l[4][0], *l[4][1:])])
    if n == 'mio': B['Kami1'] = ('Head', (0, 66, 888)); B['Kami2'] = ('Kami1', (0, 98, 770))      # 結んで垂らした髪
    if n == 'menya': B['Kami1'] = ('Head', (0, 70, 926)); B['Kami2'] = ('Kami1', (0, 93, 852))      # 束ねた髪
    if n == 'oboro_hito': B['Kami1'] = ('Head', (0, 66, 922)); B['Kami2'] = ('Kami1', (0, 90, 850)); __import__('npc8_oboro').hone(B, SOFT)      # 髪・鈴・房・裾・袖・鞘は、遅れて揺れる
    if n == 'karakasa':
        B.update(Hips=('Root', (0, 8, 500)), Core=('Hips', (0, 6, 520)), Thigh=('Hips', (0, 8, 500)), Shin=('Thigh', (-2, 10, 285)), Foot=('Shin', (0, 16, 92)), Lid=('Core', (0, -2, 958)), Eye=('Lid', (0, -92, 706)))
        LIMB['f'] = ('Thigh', 'Shin', 'Foot', 'Knee', (0, -1, 0), [(0, -122, -92), (0, 38, -92)])
        for i in range(12): B[f'Rib{i:02d}'] = ('Core', (0, -2, 958))
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Core', 'UpperArm', 'Forearm', 'Hand'), ((100, 8, 726), (200, 40, 590), (268, -26, 458), (284, -48, 410))): lr(B, a, b, p)
        for s, _ in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (.6 if s == 'L' else -.6, .55, -.6), None)
    if n == 'kamaitachi':
        for a, b, p in (('Hips', 'Root', (0, 190, 350)), ('Spine', 'Hips', (0, 60, 360)), ('Chest', 'Spine', (0, -80, 365)), ('Neck', 'Chest', (0, -205, 400)), ('Neck2', 'Neck', (0, -265, 460)), ('Head', 'Neck2', (0, -318, 505)), ('Tail1', 'Hips', (0, 270, 325)), ('Tail2', 'Tail1', (0, 338, 190)), ('Tail3', 'Tail2', (0, 425, 72)), ('Tail4', 'Tail3', (0, 505, 52))): B[a] = (b, p)
        for a, b, p in (('FUpper', 'Chest', (84, -165, 318)), ('FLower', 'FUpper', (85, -122, 196)), ('FPaw', 'FLower', (82, -148, 66)), ('HUpper', 'Hips', (80, 205, 310)), ('HLower', 'HUpper', (87, 178, 196)), ('HMeta', 'HLower', (88, 274, 110)), ('HPaw', 'HMeta', (88, 252, 38)), ('Sickle', 'FUpper', (132, -160, 218))): lr(B, a, b, p)
        for s, _ in LR: LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -80, -67), (0, 36, -67)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -96, -112), (0, 4, -112)])
        SOFT.update(Tail1=((0, 338, 190), 170, 18, .15, 26), Tail2=((0, 425, 72), 110, 11, .2, 45), Tail3=((0, 505, 52), 95, 9, .15, 45), Tail4=((0, 590, 26), 85, 8, .1, 45))
    if n in RIG2: ch2_rig.skel(n, B, LIMB, SOFT)
    if n in RIG3: ch3_rig.skel(n, B, LIMB, SOFT)
    if n in RIG4: ch4_rig.skel(n, B, LIMB, SOFT)
    if n in RIG5: ch5_rig.skel(n, B, LIMB, SOFT)
    if n in RIG6: ch6_rig.skel(n, B, LIMB, SOFT)
    if n in RIG7: ch7_rig.skel(n, B, LIMB, SOFT)
    if n == 'airobo': airobo_rig.skel(B, LIMB, SOFT)
    if n == 'musume': musume_rig.skel(B, LIMB, SOFT)
    if n == 'kitsune': fox.skel(B, LIMB, SOFT)
    if n == 'shishi': lion.skel(B, LIMB, SOFT)
    if n == 'shiro': dog.skel(B, LIMB, SOFT)
    if n in otomo_rig.OTOMO: otomo_rig.skel(n, B, LIMB, SOFT)
    for a, b, c, m, *_ in LIMB.values(): B[m] = (a, B[b][1])
    return {k: (p, A(v, float)) for k, (p, v) in B.items()}, LIMB, SOFT


def chain(V, J, names, B, w):
    """手足の筒に沿った重み。names: 付け根からの骨。Mid 骨は関節をまたぐ所だけ受け持つ"""
    W = {}; left = np.ones(len(V))
    for i, (n, mid) in enumerate(names):
        if i == len(names)-1: W[n] = left; break
        j = B[names[i+1][0]][1]; a = nz(j-B[n][1]); nx = names[i+2][0] if i+2 < len(names) else None; b = nz(B[nx][1]-j) if nx else a; d = (V-j) @ nz(a+b); r = w[i]
        if mid: s0, s1 = st((d+1.1*r)/r), st((d-.1*r)/r); W[mid] = left*s0*(1-s1); W[n] = left*(1-s0); left = left*s1
        else: s0 = st((d+r)/(2*r)); W[n] = left*(1-s0); left = left*s0
    return W


def segd(V, P):
    P = A(P, float); o = None
    for a, b in zip(P[:-1], P[1:]): d = b-a; t = np.clip((V-a) @ d/(d@d), 0, 1); e = np.linalg.norm(V-a-t[:, None]*d, axis=1); o = e if o is None else np.minimum(o, e)
    return o


def weights(n, part, V, E=None):
    B, LIMB, _ = skel(n); x, y, z = V.T; W = {}
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if n in RIG2: W = ch2_rig.weights(n, part, V, B, chain, segd)
    elif n in RIG3: W = ch3_rig.weights(n, part, V, B, chain, segd)
    elif n in RIG4: W = ch4_rig.weights(n, part, V, B, chain, segd)
    elif n in RIG6: W = ch6_rig.weights(n, part, V, B, chain, segd)
    elif n in RIG7: W = ch7_rig.weights(n, part, V, B, chain, segd)
    elif n in RIG5: W = ch5_rig.weights(n, part, V, B, chain, segd)
    elif n == 'airobo': W = airobo_rig.weights(part, V)
    elif n == 'musume': W = musume_rig.weights(part, V)
    elif n in otomo_rig.OTOMO: W = otomo_rig.weights(n, part, V, B, chain)
    elif n == 'shiro': W = dog.weights(part, V, B, chain)
    elif n == 'kitsune': W = fox.weights(part, V, B, chain)
    elif n == 'shishi': W = lion.weights(part, V, B, chain)
    elif part in ('ArmL', 'ArmR') or n in NPC and part in ('HandL', 'HandR', 'KoteL', 'KoteR'):
        s = part[-1]; c = [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None)]
        if n != 'katashiro' and n not in NPC: c.append(('Fingers'+s, None))
        add(chain(V, None, c, B, {'katashiro': (34, 62), 'tomori': (44, 16), 'hatsu': (44, 16), 'rokurota': (34, 16)}.get(n, (44, 16)) if part[0] == 'A' else (44, 24) if n == 'katashiro' or n in NPC else (22, 13, 12)))
        if n in NPC:      # 袖の付け根は胸に残す。腕を前へ出した時に、肩の布が角のように跳ね上がらない
            a, b = B['UpperArm'+s][1], B['Forearm'+s][1]; k = st(((V-a) @ nz(b-a)+60)/150); r = 1-k
            for q in list(W): W[q] = W[q]*k
            W['Chest'] = r
            if n in P8 and part[0] == 'A': W['Forearm'+s] = W['Forearm'+s]+W.pop('Hand'+s)      # 袖は手の骨に付けない（袖の先が、手に引かれて伸びる）
            if n == 'oboro_hito' and part[0] == 'A': k = __import__('npc8_oboro').sode_w(V, a, b); W = {q: v*(1-k) for q, v in W.items()}; W['Sode'+s] = k
    elif n in NPC:
        c = NPC[n]['face'][0]
        if n == 'oboro_hito' and part in ('Katana', 'Kumi'): W.update(__import__('npc8_oboro').omomi(part, V))
        elif part == 'Fusa': add(chain(V, None, [('Kami1', None), ('Kami2', None)], B, (44,)))      # 垂らした髪
        elif part in ('Hair', 'Cloth', 'Himo', 'Hachi', 'Men', 'Me', 'Kami') or part == 'Kushi' and n != 'mio': W['Head'] = np.ones(len(V))
        elif part in ('Koshi', 'Kagi', 'Hasami', 'Fukuro', 'Katana', 'Kumi'): W['Hips'] = np.ones(len(V))
        elif part in ('Sao', 'Nawa', 'Toro', 'Hoya', 'Mamori'): W['Chest'] = np.ones(len(V))
        elif part == 'Musubi': W['Spine'] = np.ones(len(V))      # 背中の蝶結び
        elif part == 'Head' or part == 'Kubi' and n != 'menya': h = st((z-c+22-np.clip(y+10, -60, 60)*.35)/34); h = np.maximum(h, st((-y-40)/14)); W['Head'] = h; W['Neck'] = 1-h
        else:
            lf = np.ones(len(V))
            for b, s in (('Neck', st((z-c+6)/40)*.6), ('Chest', st((z-600)/130)), ('Spine', st((z-500)/130))): W[b] = lf*s; lf = lf*(1-s)
            if n in LEG4:
                l = LEG4[n]; hz = l[0][2]; th = st((hz+30-z)/170)*(1-st((np.abs(x)-l[5]*1.6-70)/40)*(z > 330)*(l[5] > 60)); wx = l[5]*(.35+.65*st((z-60)/260)) if l[5] > 40 else l[5]*(.2+.8*st((z-300)/160)); rs = st((x+wx)/(2*wx))
                for s, m in (('L', rs), ('R', 1-rs)): add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (60, 20)), lf*th*m)
                lf = lf*(1-th)
            W['Hips'] = W.get('Hips', 0)+lf
            if n == 'oboro_hito': __import__('npc8_oboro').suso(part, V, W)
    elif n in ('katashiro', 'gaki'):
        if part == 'Bowl': W['Bowl'] = np.ones(len(V))
        else:
            k = n == 'katashiro'; hd = np.maximum(st((z-862)/22), (np.hypot(x, y-4) > 60)*st((z-852)/6)*(y < -20)+(y < -38)*(z > 856)) if k else np.maximum(st((z-.35*y-768)/26), st((-y-96)/14)*st((z-712)/8))
            nk = st((z-832)/30)*(np.hypot(x, y-4) < 62) if k else st((z-725)/40)*st((72-np.abs(x))/20); ch, sp = (st((z-655)/90), st((z-585)/80)) if k else (st((z-565)/95), st((z-465)/90)); lf = np.ones(len(V))
            for b, s in (('Head', hd), ('Neck', nk), ('Chest', ch), ('Spine', sp)): W[b] = lf*s; lf = lf*(1-s)
            top, bot, wx = (520, 330, 55) if k else (470, 300, np.where(y > 20, 75, 45)); th = st((top-z)/(top-bot)); rs = st((x+wx)/(2*wx))
            for s, m in (('L', rs), ('R', 1-rs)): add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (60, 14) if k else (30, 14)), lf*th*m)
            W['Hips'] = lf*(1-th)
    elif n == 'karakasa':
        if part in ('Shade', 'Ribs'):
            t = np.arctan2(x, -(y-3)); q = ((t-.13)/(np.pi/6)) % 12
            if part == 'Ribs': q = np.repeat(np.round(q.reshape(12, -1).mean(1) if 0 else q[np.arange(12)*(len(q)//12)+len(q)//24]) % 12, len(q)//12)
            i = np.floor(q).astype(int) % 12; f = q-np.floor(q)
            for j in range(12): W[f'Rib{j:02d}'] = np.where(i == j, 1-f, 0)+np.where((i+1) % 12 == j, f, 0)
        elif part == 'Leg': add(chain(V, None, [('Thigh', 'Knee'), ('Shin', None), ('Foot', None)], B, (18, 10)))
        else: W[{'Cap': 'Core', 'Shaft': 'Core', 'Lid': 'Lid', 'Eye': 'Eye'}[part]] = np.ones(len(V))
    else:
        s = part[-1]
        if part.startswith('Sickle'): W['Sickle'+s] = np.ones(len(V))
        elif part.startswith('Bind'): g = st((205-z+0)/16); b = st((250-z)/40); W['Sickle'+s] = b; W['FUpper'+s] = 1-b
        else:
            tail = [(0, 262, 335), (0, 312, 262), (0, 338, 190), (0, 368, 120), (0, 425, 72), (0, 500, 52), (0, 590, 24)]; dt = segd(V, tail); ax = np.abs(x); legd = segd(np.c_[ax, y, z], [(86, 190, 210), (88, 238, 146), (88, 276, 108), (88, 252, 40), (90, 200, 14)]); tl = st((dt*-1+np.interp(z, [20, 72, 190, 262, 330], [54, 54, 66, 72, 76]))/26)*st((y-252)/42)*st((legd-20-np.where(ax > 52, 60, 0))/24); tl = np.maximum(tl, np.maximum(st((y-306)/12), st((y-248)/22)*st((262-z)/50)*st((z-64)/20)*st((50-ax)/8)*st((legd-24)/12)))
            T = np.zeros(len(V)); f = chain(V, None, [('Tail1', None), ('Tail2', None), ('Tail3', None), ('Tail4', None)], B, (34, 30, 30)); add(f, tl); lf = 1-tl; sx = st((x+18)/36)
            fr = st((338-z)/110)*st((ax-22-np.clip(z-245, 0, 90)*.25)/34)*(y < 20)*st((-y-20)/50); fr = np.where(y < 0, np.maximum(fr, st((266-z)/64)), fr); hr = st((372-z)/150)*st((ax-18-np.clip(z-240, 0, 90)*.2)/40)*st((y-95)/60); hr = np.where(y > 60, np.maximum(hr, st((272-z)/74)*np.maximum(st((ax-6)/26), st((215-y)/40))), hr)
            for s, m in (('L', sx), ('R', 1-sx)):
                add(chain(V, None, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], B, (38, 14)), lf*fr*m); add(chain(V, None, [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], B, (38, 16, 12)), lf*hr*m)
            lf = lf*(1-np.maximum(fr, hr)); u = y+.55*(z-430)*(z > 0)      # 首は斜め：頭に近いほど小さい値
            ord_ = [('Head', st((-318+30-(y-.5*(z-500)))/60)*st((z-425)/30)), ('Neck2', st((-265+34-(y-.75*(z-460)))/68)), ('Neck', st((-190+45-(y-.6*(z-400)))/90)*st((z-300)/80)), ('Chest', st((-10-y+50)/120)), ('Spine', st((125-y+55)/120))]
            for b, s in ord_: W[b] = lf*s; lf = lf*(1-s)
            W['Hips'] = lf
    names = list(B); M = np.zeros((len(V), len(names)), np.float32)
    for k, v in W.items(): M[:, names.index(k)] = v
    if E is not None:      # 骨の境目が一つの面の中で切り替わらないよう、面のつながりに沿ってならす
        c = np.bincount(E.ravel(), minlength=len(V))[:, None]+1e-9
        for _ in range(5): S = np.zeros_like(M); np.add.at(S, E[:, 0], M[E[:, 1]]); np.add.at(S, E[:, 1], M[E[:, 0]]); M = (M*.4+S/c*.6).astype(np.float32)
    o = np.argsort(-M, axis=1)[:, 4:]; np.put_along_axis(M, o, 0, 1); M[M < .01] = 0; return M/M.sum(1, keepdims=True)


def main(n):
    from kit import bpy, ROOT
    WORK = os.environ['WORK']; bpy.ops.wm.open_mainfile(filepath=f'{WORK}/mob_{n}.blend'); from mob_shape import CFG
    B, LIMB, SOFT = skel(n); names = list(B); H = CFG[n]['H']; objs = [o for o in bpy.data.objects if o.type == 'MESH']; P, F, U, Wt, base = [], [], [], [], 0; ar = bpy.data.armatures.new(n+'_rig'); arm = bpy.data.objects.new(n+'_rig', ar); bpy.context.scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
    for k, (p, j) in B.items():
        b = ar.edit_bones.new(k); b.head = j*H; b.tail = (j+[0, 0, 30])*H
        if p: b.parent = ar.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in objs:
        me = o.data; me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); ch7_rig.EDGES = A([e.vertices[:] for e in me.edges]) if n in RIG7 else None; M = weights(n, o.name.split('.')[0], co, A([e.vertices[:] for e in me.edges]) if n in ('kamaitachi', 'mamedanuki', 'nekomata') and o.name == 'Body' or n in RIG2+RIG3 and o.name in ('Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR') else None); li = A([l.vertex_index for l in me.loops]); tl = A([t.loops for t in me.loop_triangles], np.int32); uv = A([q.uv for q in me.uv_layers[0].data], np.float32); P.append(co[li]); F.append(tl+base); U.append(uv); Wt.append(M[li]); base += len(li)
        for i, k in enumerate(names):
            v = np.flatnonzero(M[:, i])
            if len(v):
                g = o.vertex_groups.new(name=k)
                for q in v: g.add([int(q)], float(M[q, i]), 'REPLACE')
        for v in me.vertices: v.co = v.co*H
        o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm; print(n, o.name, len(tl))
    if n in otomo_rig.OTOMO:      # 毛束：体と同じ絵を使い、付け根の骨に従う
        import otomo; o = next(q for q in objs if q.name == 'Body'); me = o.data; co = A([v.co for v in me.vertices])/H; li = A([l.vertex_index for l in me.loops]); tl = A([t.loops for t in me.loop_triangles]); uv = A([q.uv for q in me.uv_layers[0].data]); M0 = np.zeros((len(co), len(names))); vg = {g.index: names.index(g.name) for g in o.vertex_groups}
        for v in me.vertices:
            for g in v.groups: M0[v.index, vg[g.group]] = g.weight
        from scipy.spatial import cKDTree; kd_ = cKDTree(co); pts_ = np.vstack([A([v.co for v in q.data.vertices])/H for q in objs]); near_ = lambda v: (lambda m: {k: m[:, i] for i, k in enumerate(names) if m[:, i].max() > .01})(M0[kd_.query(v, k=6)[1]].mean(1))      # 飾り（otomo_kazari.py）の、体に巻く紐の重み
        v, f, u, w = otomo.coat(n, co, li[tl], uv[tl], M0, np.vstack([A([v.co for v in q.data.vertices])/H for q in objs if q is not o]), 13540 if n == 'mamedanuki' else 18600)
        me = bpy.data.meshes.new('Coat'); me.from_pydata((v*H).tolist(), [], f.tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', u[f.ravel()].ravel().astype(np.float32)); me.materials.append(o.data.materials[0]); q_ = bpy.data.objects.new('Coat', me); bpy.context.scene.collection.objects.link(q_); [setattr(q, 'use_smooth', True) for q in me.polygons]
        for i, k in enumerate(names):
            if w[:, i].max() > .01:
                g = q_.vertex_groups.new(name=k)
                for e in np.flatnonzero(w[:, i] > .005): g.add([int(e)], float(w[e, i]), 'REPLACE')
        q_.parent = arm; m = q_.modifiers.new('a', 'ARMATURE'); m.object = arm; P.append(v); F.append(f+base); U.append(u); Wt.append(w); base += len(v)
    X = np.zeros(base, np.float32)
    for k, v, f, u, w in (musume_rig.extra() if n == 'musume' else otomo_rig.otomo_kazari.extra(n, pts_, near_) if n in otomo_rig.OTOMO else ch2_rig.extra(n) if n in EXTRA else []):      # 二枚目の絵を使う部品
        me = bpy.data.meshes.new('X_'+k); me.from_pydata((v*H).tolist(), [], f.tolist()); l = me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', u[f.ravel()].ravel().astype(np.float32)); o = bpy.data.objects.new('X_'+k, me); bpy.context.scene.collection.objects.link(o); [setattr(q, 'use_smooth', True) for q in me.polygons]; M = np.zeros((len(v), len(names)), np.float32)
        for b, q in w.items():
            M[:, names.index(b)] = q; g = o.vertex_groups.new(name=b)
            for i in np.flatnonzero(q > .01): g.add([int(i)], float(q[i]), 'REPLACE')
        if n == 'shishi': import bmesh; q_ = bmesh.new(); q_.from_mesh(me); bmesh.ops.remove_doubles(q_, verts=q_.verts, dist=1e-6); q_.to_mesh(me); q_.free(); w = 0      # 面の角ごとに分かれた頂点をつなぎ、陰を滑らかに
        o.parent = arm; m = o.modifiers.new('a', 'ARMATURE'); m.object = arm; P.append(v); F.append(f+base); U.append(u); Wt.append(M); X = np.r_[X, np.ones(len(v))]; base += len(v); print(n, k, len(f))
    np.savez(f'{WORK}/{n}_rig.npz', X=X, P=np.concatenate(P).astype(np.float32), F=np.concatenate(F), U=np.concatenate(U), W=np.concatenate(Wt), names=names)
    for i in bpy.data.images:      # 絵は art/tex を使うので、glb には色だけ小さく入れる
        if i.size[0] > 0 and 'color' not in i.name: [nt.links.remove(l) for m in bpy.data.materials if m.use_nodes for nt in [m.node_tree] for l in list(nt.links) if l.from_node.type in ('TEX_IMAGE', 'NORMAL_MAP') and l.to_socket.name in ('Roughness', 'Normal')]
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb', use_selection=True, export_skins=True, export_animations=False)


if __name__ == '__main__': main(sys.argv[1])
