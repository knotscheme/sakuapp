"""八章の妖怪の骨組みと重み。ch7_rig.py から呼ばれる（mob_rig.py は変えなくてよい）"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG8 = ('akaname', 'bakedanuki', 'kama', 'ungaikyo')
SHITA = ((0, -236, 712), (0, -300, 688), (0, -291, 566), (0, -277, 430), (0, -266, 280), (0, -266, 130))      # 舌の節


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    if n == 'akaname':
        import ch7_shape; from ch8_shape import AK_J as J      # ch7_shape を先に（互いに読み合うため）
        B.update(Hips=('Root', (0, 60, 370)), Spine=('Hips', (0, 56, 415)), Chest=('Spine', (0, 40, 470)), Neck=('Chest', (0, -80, 706)), Head=('Neck', (0, -130, 730)))
        for i, p in enumerate(SHITA): B[f'Tongue{i+1}'] = (f'Tongue{i}' if i else 'Head', p)
        for a, b, k in (('UpperArm', 'Chest', 'sh'), ('Forearm', 'UpperArm', 'el'), ('Hand', 'Forearm', 'wr'), ('Thigh', 'Hips', 'hip'), ('Shin', 'Thigh', 'kn'), ('Foot', 'Shin', 'an')): lr(a, b, J[k])
        lr('Fingers', 'Hand', (254, -238, 214))
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.6, .7, -.1), None); LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(g*60, -140, -90), (0, 34, -90)])
        B.update(HemF=('Hips', (0, -46, 390)), HemB=('Hips', (0, 150, 390)), Brush=('Hips', (134, 62, 408)), Tag=('Hips', (-112, 132, 396)))
        SOFT.update(HemF=((0, -50, 220), 70, 8, .7, 40), HemB=((0, 160, 215), 60, 7, .6, 40), Brush=((158, 62, 320), 90, 7, .7, 30), Tag=((-114, 134, 300), 80, 6, .8, 30))
        for i, (k, m) in enumerate(((420, 26), (400, 30), (370, 34), (340, 38), (300, 44))): t = SHITA[i+2] if i < 4 else (0, -284, 20); SOFT[f'Tongue{i+2}'] = (t, k, 19-i*.8, .06, m)
    if n == 'kama':      # 蓋は Head。左右の輪は揺れる
        B.update(Hips=('Root', (0, 0, 200)), Head=('Hips', (0, 0, 424)), WaL=('Hips', (298, 0, 344)), WaR=('Hips', (-298, 0, 344))); SOFT.update(WaL=((312, 0, 254), 140, 7, .85, 40), WaR=((-312, 0, 254), 140, 7, .85, 40))
    if n == 'ungaikyo':      # 鏡は Head。MabU は上まぶた、Hitomi は瞳（どちらも滑らせる）
        B.update(Hips=('Root', (0, 12, 440)), Spine=('Hips', (0, 20, 530)), Chest=('Spine', (0, 26, 630)), Head=('Chest', (0, -34, 688)), MabU=('Head', (0, -74, 716)), Hitomi=('Head', (3, -72, 694)))
        for a, b, p in (('UpperArm', 'Chest', (118, 16, 650)), ('Forearm', 'UpperArm', (156, -8, 510)), ('Hand', 'Forearm', (176, -34, 385)), ('Sode', 'Forearm', (160, -24, 400))): lr(a, b, p)
        for s, g in LR: SOFT['Sode'+s] = ((g*168, -28, 205), 70, 8, .45, 40)
        for k, x, y in (('FL', 84, -58), ('FR', -84, -58), ('BL', 84, 92), ('BR', -84, 92)): B['Hem'+k] = ('Hips', (x, y, 350)); SOFT['Hem'+k] = ((x*1.15, y*1.2, 60), 46, 6, .55, 38)
        B.update(Kata=('Chest', (0, 118, 560)), FusaA=('Hips', (-74, -72, 440)), FusaB=('Hips', (48, -84, 440)), FusaD=('Chest', (-68, 138, 560)), FusaE=('Hips', (48, 98, 440))); SOFT.update(Kata=((0, 150, 410), 60, 7, .5, 36), FusaA=((-74, -72, 270), 110, 6, .8, 40), FusaB=((50, -84, 250), 100, 6, .8, 40), FusaD=((-66, 150, 300), 80, 5, .8, 44), FusaE=((50, 104, 270), 110, 6, .8, 40))
    if n == 'bakedanuki':
        import ch7_shape; from ch8_shape import BK_J as J, BK_TAIL as T
        B.update(Hips=('Root', (0, 20, 310)), Spine=('Hips', (0, 16, 400)), Chest=('Spine', (0, 20, 520)), Neck=('Chest', (0, 12, 680)), Head=('Neck', (0, 0, 724)), Hat=('Head', (0, 0, 836)), Hara=('Spine', (0, 10, 455)))
        B.update(Tail1=('Hips', (0, 142, 334)), Tail2=('Tail1', (0, 200, 262)), Tail3=('Tail2', (0, 246, 188)), Pail=('Hips', (178, 78, 408)), Zeni=('Hips', (106, -156, 372)), Musubi=('Hips', (0, -198, 362)))
        for a, b, k in (('UpperArm', 'Chest', 'sh'), ('Forearm', 'UpperArm', 'el'), ('Hand', 'Forearm', 'wr'), ('Thigh', 'Hips', 'hip'), ('Shin', 'Thigh', 'kn'), ('Foot', 'Shin', 'an')): lr(a, b, J[k])
        lr('Fingers', 'Hand', (228, -104, 330)); lr('HemF', 'Hips', (140, -90, 392)); B['HemB'] = ('Hips', (0, 176, 396))
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.7, .6, -.3), None); LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(g*18, -140, -84), (g*18, 62, -84)]); SOFT['HemF'+s] = ((g*160, -110, 245), 80, 8, .6, 34)
        SOFT.update(HemB=((0, 200, 262), 70, 8, .5, 34), Tail2=((0, 246, 188), 60, 7, .05, 26), Tail3=((0, 322, 104), 46, 6, .05, 32), Pail=((212, 82, 304), 80, 6, .85, 36), Zeni=((106, -156, 240), 120, 6, .85, 40), Musubi=((0, -200, 280), 110, 7, .8, 36), Hara=((0, -170, 445), 190, 8, 0., 6))


def weights(n, part, V, B, chain, segd):
    import ch7_rig; x, y, z = V.T; W = {}; one = np.ones(len(V)); s = part[-1]; J = lambda k: B[k][1]
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if n == 'akaname':
        if part[:3] == 'Arm': add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, (30, 15, 12)))
        elif part == 'Tongue': add(chain(V, None, [(f'Tongue{i+1}', None) for i in range(6)], B, (22, 60, 64, 66, 66)))
        elif part in ('Eye', 'Lid'): W['Head'] = one
        elif part == 'Head': h = st((-y-104+.35*(z-720))/52); W['Head'] = h; W['Neck'] = 1-h
        elif part == 'Hood': k = .5+.5*st((z-640)/100); W['Head'] = k; W['Chest'] = 1-k
        elif part == 'Barrel': W['Chest'] = one
        elif part == 'Rope': c = ch7_rig.isle(V); k = (c[:, 2] > 462)*1.; b = ((c[:, 0] > 125) & (k < 1))*1.; t = ((c[:, 0] < -90) & (k < 1))*1.; W['Chest'] = k; W['Brush'] = b; W['Tag'] = t; W['Hips'] = 1-k-b-t
        elif part in ('Wood', 'Brush'): W['Brush'] = one
        elif part == 'Tag': W['Tag'] = one
        elif part == 'Skirt':
            k = st((372-z)/120)*.95; a = np.abs(np.arctan2(x, -(y-56))); f = st((1.75-a)/.5); th = st((np.abs(x)-52)/50)*st((400-z)/70)*.75; W['HemF'] = k*f*(1-th); W['HemB'] = k*(1-f)*(1-th); W['ThighL'] = th*(x > 0); W['ThighR'] = th*(x < 0); W['Hips'] = 1-sum(W.values())
        else:
            rs = st((x+26)/52); th = st((400-z)/90)*st((np.abs(x)-14+np.clip(345-z, 0, 60))/50); lf = one-th
            for k, m in (('L', rs), ('R', 1-rs)): add(chain(V, None, [('Thigh'+k, 'Knee'+k), ('Shin'+k, None), ('Foot'+k, None)], B, (34, 18)), th*m)
            nk = st((z-705)/40)*st((-y-30)/50); c = st((z-436)/56); sp = st((z-388)/50); W['Neck'] = lf*nk; lf = lf*(1-nk); W['Chest'] = lf*c; lf = lf*(1-c); W['Spine'] = lf*sp; W['Hips'] = lf*(1-sp)
    if n == 'kama': W[{'Hat': 'Head', 'WaL': 'WaL', 'WaR': 'WaR'}.get(part, 'Hips')] = one
    if n == 'ungaikyo':
        def hem(x, y, m):      # 裾を四つの骨へ
            l, b = st((x+50)/100), st((y-10+50)/100)
            for k, w in (('FL', l*(1-b)), ('FR', (1-l)*(1-b)), ('BL', l*b), ('BR', (1-l)*b)): W['Hem'+k] = W.get('Hem'+k, 0)+m*w
        def sode(V, s):
            x, z = V[:, 0], V[:, 2]; k = st((420-z)/80); q = {a: w*(1-k) for a, w in chain(V, None, [('UpperArm'+s, None), ('Forearm'+s, None)], B, (60,)).items()}; up = st((np.abs(x)-184)/14)*st((z-315)/40); q['Hand'+s] = k*up; q['Sode'+s] = k*(1-up); return q
        if part in ('Frame', 'Glass', 'Ita'): W['Head'] = one
        elif part == 'Hitomi': W['Hitomi'] = one
        elif part == 'Lid': from ch8_shape import ug_zu, ug_zl; u = np.clip(1-((x-3)/71)**2, 0, 1); zu = ug_zu(x); k = np.clip(1-(z-zu)/(30+20*u), 0, 1)*np.clip((zu-ug_zl(x)+1)/39, 0, 1); W['MabU'] = k; W['Head'] = 1-k
        elif part[:4] == 'Sode': W.update(sode(V, s))
        elif part == 'Robe':
            k = st((430-z)/170); hem(x, y, k); lf = 1-k; c = st((z-545)/80); sp = st((z-440)/80); W['Chest'] = lf*c; lf = lf*(1-c); W['Spine'] = lf*sp; W['Hips'] = lf*(1-sp)
        elif part == 'Cape': k = st((590-z)/130)*st((y-20)/50); W['Kata'] = k; W['Chest'] = 1-k
        elif part == 'Rope':
            c = ch7_rig.isle(V); cx, cy, cz = c.T; bk = (cy > 60) & (cz > 470); d = (cx < -40) & (cy > 100) & (cz < 600) & (cz > 250); e = (cx > 20) & (cy > 60) & (cz < 425) & (cz > 200); a = (cx < -40) & (cy < 0) & (cz < 425) & (cz > 230); b = (cx > 20) & (cx < 76) & (cy < 0) & (cz < 425) & (cz > 200); lo = cz < 200; k = st((450-z)/60); ch = bk & ~d
            for nm, m, t, p in (('FusaA', a, 446, 'Hips'), ('FusaB', b, 446, 'Hips'), ('FusaE', e, 446, 'Hips'), ('FusaD', d, 600, 'Chest')): q = m*st((t-z)/60); W[nm] = q; W[p] = W.get(p, 0)+m*1.-q
            hem(x, y, lo*1.); W['Chest'] = W['Chest']+ch; W['Hips'] = W['Hips']+(~(a | b | d | e | lo | ch))*1.
        else:
            c = ch7_rig.isle(V); sd = (np.abs(c[:, 0]) > 148) & (c[:, 2] > 135) & (part == 'Hire')
            top = V.copy()      # 糸は、布に付いた根元と同じ重み
            if sd.any():
                u_, iv = np.unique(np.round(c, 3), axis=0, return_inverse=True); iv = iv.ravel()
                for i in np.unique(iv[sd]): m = iv == i; top[m] = V[m][V[m][:, 2].argmax()]
                for k, g in (('L', 1), ('R', -1)):
                    for a, w in sode(top, k).items(): W[a] = W.get(a, 0)+w*(sd & (c[:, 0]*g > 0))
            hem(c[:, 0], c[:, 1], (~sd)*st((430-(c[:, 2] if part != 'Nawa' else z))/170))
            W['Hips'] = np.maximum(0, 1-sum(W.values()))
    if n == 'bakedanuki':
        if part == 'Fur':
            V = ch7_rig.isle(V); x, y, z = V.T; t = (y > 150) & (z < 400); h = z > 692; a = (np.abs(x) > 188) & (z > 330) & ~h & ~t; q = [('Tail', t), ('Head', h), ('ArmL', a & (x > 0)), ('ArmR', a & (x < 0)), ('Body', ~t & ~h & ~a)]
            for nm, m in q: [W.__setitem__(k, W.get(k, 0)+v*m) for k, v in weights(n, nm, V, B, chain, segd).items()]
            return W
        g = s if s in 'LR' else ''
        if part[:3] == 'Arm': add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, (34, 18, 14)))
        elif part[:4] == 'Claw': W['Fingers'+s] = one
        elif part[:4] in ('Foot', 'Geta', 'Stra', 'Nail'): W['Foot'+s] = one
        elif part in ('Eye', 'Lid', 'Nose', 'Whisk'): W['Head'] = one
        elif part == 'Head': h = st((z-688)/40); h = np.maximum(h, st((-y-60)/30)); W['Head'] = h; W['Neck'] = 1-h
        elif part == 'Hat': W['Hat'] = one
        elif part in ('Pail', 'Hoop'): W['Pail'] = one
        elif part == 'Coin': W['Zeni'] = one
        elif part == 'Rope': c = ch7_rig.isle(V); m = (c[:, 2] < 354)*st((372-z)/16); W['Musubi'] = m; W['Hips'] = 1-m
        elif part == 'Cord':
            c = ch7_rig.isle(V); h = (z > 590)*1.; pl = (c[:, 1] > 0)*(1-h)*st((424-z)/24); ze = (c[:, 1] <= 0)*(1-h)*st((372-z)/14); W['Head'] = h; W['Pail'] = pl; W['Zeni'] = ze; W['Hips'] = 1-h-pl-ze
        elif part == 'Tail': add(chain(V, None, [('Tail1', None), ('Tail2', None), ('Tail3', None)], B, (34, 34)))
        else:
            ax = np.abs(x); lf = one
            if part == 'Coat':
                rx = np.interp(z, (222, 300, 372, 460, 540, 600, 640, 690, 760), (400, 400, 215, 176, 166, 158, 140, 116, 100)); a = st((ax-rx+16)/52)*st((z-345)/40)
                for k, m in (('L', x > 0), ('R', x < 0)): add(chain(V, None, [('UpperArm'+k, 'Elbow'+k), ('Forearm'+k, None)], B, (60,)), a*m)
                lf = 1-a; k = st((396-z)/110); an = np.abs(np.arctan2(x, -(y-10))); bk = st((an-1.55)/.6); th = st((ax-40)/60)*st((330-z)/80)*.55*(1-bk*.6); kk = lf*k; W['HemB'] = kk*bk*(1-th); fr = kk*(1-bk)*(1-th); W['HemFL'] = fr*(x > 0); W['HemFR'] = fr*(x <= 0); W['ThighL'] = kk*th*(x > 0); W['ThighR'] = kk*th*(x <= 0); lf = lf*(1-k)
            else:
                rs = st((x+30)/60); th = st((300-z)/110)*st((ax-6+np.clip(250-z, 0, 60))/56)
                for k, m in (('L', rs), ('R', 1-rs)): add(chain(V, None, [('Thigh'+k, 'Knee'+k), ('Shin'+k, None), ('Foot'+k, None)], B, (42, 16)), th*m)
                lf = 1-th; hb = lf*st((-y-60)/90)*st((z-350)/60)*st((560-z)/50)*.8; W['Hara'] = hb; lf = lf-hb
            nk = st((z-676)/50)*(1 if part == 'Body' else .55); c = st((z-452)/90); sp = st((z-352)/70); W['Neck'] = W.get('Neck', 0)+lf*nk; lf = lf*(1-nk); W['Chest'] = lf*c; lf = lf*(1-c); W['Spine'] = lf*sp; W['Hips'] = W.get('Hips', 0)+lf*(1-sp)
    return W
