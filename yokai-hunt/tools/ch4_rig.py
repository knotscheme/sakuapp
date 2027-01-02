"""四章の妖怪の骨組みと重み。mob_rig.py から使う。"""
import numpy as np
from ch4_shape import TSU, JOR
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG4 = ('momen', 'ningyo', 'tsuchigumo', 'jorogumo')


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    def row(names, q, par='Root'):
        for a, p in zip(names, q): B[a] = (par, p); par = a
    def spider(L, pole):
        for i, (c, k, j, t) in enumerate(L):
            for a, b, p in zip(('Femur', 'Tibia', 'Tarsus'), ('Hips', f'Femur{i+1}', f'Tibia{i+1}'), (c, k, j)): lr(f'{a}{i+1}', b, p)
            for s, g in LR: LIMB[f'f{i+1}{s}'] = (f'Femur{i+1}{s}', f'Tibia{i+1}{s}', f'Tarsus{i+1}{s}', f'Knee{i+1}{s}', (g*pole, 0, 1.), [(g*(t[0]-j[0]), t[1]-j[1], t[2]-j[2])])
    if n == 'momen':
        row(('Hips', 'Chest', 'Neck', 'Head'), ((0, -10, 600), (0, 0, 700), (0, 10, 820), (0, -10, 860))); row([f'Tail{i}' for i in range(1, 6)], ((0, -20, 560), (-22, -40, 420), (-18, 5, 300), (8, 26, 200), (13, 20, 120)), 'Hips')
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand'), ('Chest', 'UpperArm', 'Forearm'), ((92, 40, 770), (124, 62, 640), (138, 78, 540))): lr(a, b, p)
        SOFT.update(Tail4=((13, 20, 110), 110, 11, .25, 40), Tail5=((30, 50, 10), 80, 9, .3, 50)); [SOFT.__setitem__('Hand'+k, ((s*142, 86, 470), 90, 10, .45, 50)) for k, s in LR]
    if n == 'ningyo':
        row(('Hips', 'Chest', 'Neck', 'Head'), ((0, -12, 470), (0, -16, 552), (0, -8, 772), (0, -8, 800)))
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand'), ('Chest', 'UpperArm', 'Forearm'), ((112, 0, 700), (193, 13, 575), (263, -54, 460))): lr(a, b, p)
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((65, 0, 400), (68, 4, 258), (75, 8, 74))): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.6, .55, -.6), None); LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, -118, -70), (0, 34, -70)])
        B['String'] = ('Head', (0, -6, 984)); SOFT['String'] = ((0, -6, 1044), 120, 9, 0, 50)
    if n == 'tsuchigumo':
        B.update(Hips=('Root', (0, 0, 220)), Abd=('Hips', (0, 0, 250)), Head=('Hips', (0, -165, 268)))
        lr('Fang', 'Head', (30, -286, 236)); lr('Palp', 'Head', (66, -262, 212)); spider(TSU, .35)
    if n == 'jorogumo':
        B.update(Hips=('Root', (0, 0, 190)), Abd=('Hips', (0, 50, 215)), Spine=('Hips', (0, -44, 250)), Chest=('Spine', (0, -95, 335)), Neck=('Chest', (0, -165, 432)), Head=('Neck', (0, -218, 458)))
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest', 'UpperArm', 'Forearm', 'Hand'), ((92, -154, 422), (120, -129, 262), (76, -216, 143), (74, -240, 110))): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.7, .6, .1), None)
        B['Sleeve1'] = ('UpperArmR', (-104, -152, 350)); B['Sleeve2'] = ('Sleeve1', (-114, -156, 240)); SOFT.update(Sleeve1=((-114, -156, 240), 120, 9, .6, 60), Sleeve2=((-122, -160, 130), 90, 8, .6, 50))
        B['HairF'] = ('Head', (0, -280, 452)); B['HairB'] = ('Neck', (0, -200, 455)); SOFT.update(HairF=((0, -284, 330), 90, 7, .8, 50), HairB=((0, -130, 370), 80, 8, .35, 40)); spider(JOR, .3)


def weights(n, part, V, B, chain, segd):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    def leg(w): i, s = part[3], part[4]; add(chain(V, None, [(f'Femur{i}{s}', f'Knee{i}{s}'), (f'Tibia{i}{s}', None), (f'Tarsus{i}{s}', None)], B, w))
    def down(q, lf):      # 高さで分ける。q: (骨, 下端, 上端) を上から
        for b, a, e in q: s = st((z-a)/(e-a)); W[b] = W.get(b, 0)+lf*s; lf = lf*(1-s)
        return lf
    if n == 'momen':
        if part in ('Hood', 'Face'): k = st((z-800)/40); W['Head'] = k; W['Neck'] = 1-k
        elif part == 'Cape': k = st((z-770)/60); W['Neck'] = k; W['Chest'] = 1-k
        elif part[:6] == 'Sleeve' or part == 'Fray' and 0:
            s = part[-1]; add(chain(V, None, [('UpperArm'+s, None), ('Forearm'+s, None), ('Hand'+s, None)], B, (50, 40)))
        else:
            lf = one.copy()
            if part in ('Fray', 'Pins'):
                a = (np.abs(x) > 104) & (z > 400) & (z < 600) & (part == 'Fray')
                for s, g in LR: W['Hand'+s] = a*(x*g > 0)*1.
                lf = lf*~a
            lf = down((('Chest', 610, 730), ('Hips', 520, 620), ('Tail1', 390, 500), ('Tail2', 270, 380), ('Tail3', 170, 270), ('Tail4', 80, 165)), lf); W['Tail5'] = lf
    if n == 'ningyo':
        s = part[-1]; m = {'UpArm': 'UpperArm', 'LoArm': 'Forearm', 'Hand': 'Hand', 'Cuff': 'UpperArm', 'Thigh': 'Thigh', 'Shin': 'Shin', 'Foot': 'Foot'}.get(part[:-1])
        if m: W[m+s] = one
        elif part in ('Head', 'Mask', 'Hair'): W['Head'] = one
        elif part == 'Shorts':
            k = st((420-z)/70)*.75
            for s, g in LR: W['Thigh'+s] = k*st((x*g+16)/32)
            W['Hips'] = 1-k
        elif part == 'Strings':
            h = z > 960; W['String'] = h*1.; a = (np.abs(x) > 200); c = (np.abs(x) < 200) & (z > 600) & ~h; l = z < 400; W['Chest'] = c*1.
            for s, g in LR: W['Hand'+s] = a*(x*g > 0)*1.; W['Shin'+s] = l*(x*g > 0)*1.
        else:
            hem = st((470-z)/70)*.45; k = st((z-515)/60); W['Chest'] = k
            for s, g in LR: W['Thigh'+s] = (1-k)*hem*st((x*g+40)/80)
            W['Hips'] = (1-k)*(1-hem)
    if n == 'tsuchigumo':
        if part[:3] == 'Leg': leg((34, 22))
        elif part in ('Shell', 'Roots'): W['Abd'] = one
        elif part[:4] in ('Fang', 'Palp'): W[part] = one
        elif part == 'Belly': W['Hips'] = one
        elif part == 'Eyes': W['Head'] = one
        else: k = st((-y-150)/50); W['Head'] = k; W['Hips'] = 1-k
    if n == 'jorogumo':
        if part[:3] == 'Leg': leg((13, 9))
        elif part[:3] == 'Arm':
            s = part[-1]; g = 1 if s == 'L' else -1; add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, (17, 11, 9))); k = st((92-x*g+12)/30)*.8*st((z-385)/20)
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
        elif part in ('Beams', 'Threads'): W['Abd'] = one
        elif part == 'Abdomen': k = st((y-20)/50); W['Abd'] = k; W['Hips'] = 1-k
        elif part == 'Sleeve': lf = down((('UpperArmR', 330, 380), ('Sleeve1', 210, 290)), one.copy()); W['Sleeve2'] = lf
        elif part == 'Hair':
            f = y < -248-(z < 440)*0; f = np.where(np.abs(x) > 22, y < -235, y < -270); k = st((468-z)/50); W['HairF'] = f*k; W['HairB'] = (~f)*k; W['Head'] = 1-k
        elif part == 'Head': k = st((-y-212)/26+(z-455)/40); W['Head'] = k; W['Neck'] = 1-k
        else:
            lf = one.copy(); s = st((-y-160)/36)*st((z-428)/14)*st((60-np.abs(x))/24); W['Neck'] = s; lf = lf*(1-s); t = z-.35*y
            for b, a, e in (('Chest', 330, 420), ('Spine', 225, 310)): s = st((t-a)/(e-a)); W[b] = lf*s; lf = lf*(1-s)
            W['Hips'] = lf
    return W
