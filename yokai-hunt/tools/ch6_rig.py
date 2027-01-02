"""六章の妖怪の骨組みと重み。mob_rig.py から使う。"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG6 = ('nunobito', 'teshoji', 'yanushi', 'gashadokuro')


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    def arms(par, *q, pole=(.6, .55, -.6)):
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), (par, 'UpperArm', 'Forearm', 'Hand'), q): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*pole[0], pole[1], pole[2]), None)
    def legs(*q, sole):
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), q): lr(a, b, p)
        for s, g in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, sole[0], -q[2][2]), (0, sole[1], -q[2][2])])
    if n == 'nunobito':
        B.update(Hips=('Root', (0, 0, 460)), Spine=('Hips', (0, -2, 555)), Chest=('Spine', (0, -14, 660)), Neck=('Chest', (0, -54, 772)), Head=('Neck', (-42, -186, 862)))
        arms('Chest', (106, -30, 748), (152, -26, 535), (187, -108, 318), (194, -124, 262)); legs((58, 0, 420), (94, -10, 268), (75, 52, 66), sole=(-108, 26))
        for k, s in LR: B['Sleeve'+k] = ('Forearm'+k, (s*158, -32, 510)); SOFT['Sleeve'+k] = ((s*164, -20, 400), 80, 8, .6, 40)
    if n == 'teshoji':
        from ch6_shape import TE
        B.update(Hips=('Root', (0, 0, 380)), Face=('Hips', (0, 0, 530)))
        for a, (p, e, w) in TE.items(): B['Up'+a] = ('Hips', p); B['Lo'+a] = ('Up'+a, e); B['Pa'+a] = ('Lo'+a, w)
        legs((140, 6, 348), (244, -34, 268), (228, -60, 96), sole=(-108, -20))
        for s, g in LR: LIMB['f'+s] = (*LIMB['f'+s][:4], (g*.8, -.3, .75), LIMB['f'+s][5])
    if n == 'yanushi':
        B.update(Hips=('Root', (0, 46, 370)), Spine=('Hips', (0, 46, 450)), Chest=('Spine', (0, 34, 590)), Head=('Chest', (0, -120, 672)), Jaw=('Head', (0, -190, 612)), House=('Chest', (0, 60, 760)))
        for k, s, p in (('L', 1, ((178, 18, 655), (218, 52, 495), (220, 8, 356), (222, -8, 318))), ('R', -1, ((-186, 16, 655), (-240, -40, 480), (-236, -142, 300), (-228, -158, 236)))):
            for a, b, q in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest', 'UpperArm'+k, 'Forearm'+k, 'Hand'+k), p): B[a+k] = (b, q)
            LIMB['h'+k] = ('UpperArm'+k, 'Forearm'+k, 'Hand'+k, 'Elbow'+k, (s*.6, .55, -.6), None)
        legs((82, 40, 350), (99, 8, 245), (112, 52, 64), sole=(-150, 50)); B.update(LampL=('House', (240, 122, 752)), LampR=('House', (-256, 26, 778)), Apron=('Hips', (0, -58, 356)), Tail=('Hips', (0, 150, 372)))
        SOFT.update(LampL=((240, 122, 620), 60, 5, .75, 55), LampR=((-256, 26, 640), 60, 5, .75, 55), Apron=((0, -58, 190), 60, 7, .7, 40), Tail=((0, 150, 170), 60, 7, .7, 40))
    if n == 'gashadokuro':
        B.update(Hips=('Root', (0, 150, 130)), Spine=('Hips', (0, 124, 225)), Chest=('Spine', (0, 104, 330)), Neck=('Chest', (0, 10, 540)), Neck2=('Neck', (0, -60, 572)), Head=('Neck2', (0, -140, 630)), Jaw=('Head', (0, -196, 612)), Train=('Hips', (0, 176, 90)))
        arms('Chest', (196, -24, 506), (264, 22, 292), (212, -124, 88), (212, -180, 52), pole=(.75, .6, .1)); SOFT.update(Train=((0, 250, 20), 50, 9, .4, 14))
        for k, s in LR: B['End'+k] = ('Head', (s*83, -206, 676)); SOFT['End'+k] = ((s*83, -206, 470), 70, 6, .85, 60); B['Rag'+k] = ('Chest', (s*125, -60, 352)); SOFT['Rag'+k] = ((s*125, -60, 240), 80, 6, .85, 60)


def weights(n, part, V, B, chain, segd):
    x, y, z = V.T; W = {}; one = np.ones(len(V)); s = part[-1]
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    def arm(w): add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, w))
    def leg(w, m=1.): add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, w), m)
    def down(q, lf):
        for b, a, e in q: k = st((z-a)/(e-a)); W[b] = W.get(b, 0)+lf*k; lf = lf*(1-k)
        return lf
    def loin(top, bot, wx):      # 腰から腿へ
        nonlocal s
        th = st((top-z)/(top-bot)); rs = st((x+wx)/(2*wx))
        for k, m in (('L', rs), ('R', 1-rs)): s = k; add({'Thigh'+k: th*m})
        return 1-th
    if n == 'nunobito':
        if part[:3] == 'Arm': arm((24, 13, 10))
        elif part[:3] == 'Leg': leg((28, 13)); k = st((z-370)/60); [W.__setitem__(b, W[b]*(1-k)) for b in list(W)]; add({'Hips': k})
        elif part[:6] == 'Sleeve':
            g = 1 if s == 'L' else -1; add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None)], B, (52,))); h = st((520-z)/70); [W.__setitem__(b, W[b]*(1-h)) for b in list(W)]; add({'Sleeve'+s: h}); k = st((112-g*x)/44)*st((z-640)/90)*.8; [W.__setitem__(b, W[b]*(1-k)) for b in list(W)]; add({'Chest': k})
        elif part == 'Head': W['Head'] = one
        elif part == 'Obi': W['Hips'] = down([('Spine', 520, 590)], one.copy())
        elif part == 'Skirt': th = st((430-z)/120)*.8; rs = st((x+50)/100); add({'ThighL': th*rs, 'ThighR': th*(1-rs), 'Hips': 1-th})
        elif part == 'Chest': u = st((-70-y+.0*z)/90)*st((z-770)/30); hd = st((-150-y)/36)*st((z-800)/20); W['Head'] = hd; W['Neck'] = u*(1-hd); W['Chest'] = 1-W['Head']-W['Neck']
        else: W['Hips'] = down([('Chest', 580, 700), ('Spine', 490, 590)], one.copy())
    if n == 'teshoji':
        if part[:3] == 'Arm': a = s; add(chain(V, None, [('Up'+a, None), ('Lo'+a, None), ('Pa'+a, None)], B, (16, 11)))
        elif part[:3] == 'Leg': leg((22, 15))
        elif part == 'Paper': k = st((128-np.hypot(x/1., (z-530)/1.15))/90)*st((-y-2)/22); W['Face'] = k; W['Hips'] = 1-k
        else: W['Hips'] = one
    if n == 'yanushi':
        if part[:3] == 'Arm': arm((44, 30, 20) if s == 'R' else (32, 16, 12))
        elif part[:3] == 'Leg': leg((44, 26)); k = st((z-350)/70); [W.__setitem__(b, W[b]*(1-k)) for b in list(W)]; add({'Hips': k})
        elif part == 'Beam': W['HandR'] = one
        elif part == 'Head': W['Head'] = one
        elif part == 'Jaw': W['Jaw'] = one
        elif part in ('House', 'Shoji', 'Thatch', 'Thatch2', 'Straw'): W['House'] = one
        elif part in ('LampL', 'LampR', 'Apron', 'Tail'):
            k = one if part[0] == 'L' else st((350-z)/60); W[part] = k; W['House' if part[0] == 'L' else 'Hips'] = 1-k
        elif part == 'Strips': k = (x < -225) & (y < -60); q = (x > 210) & (z < 480); W['ForearmR'] = k*1.; W['ForearmL'] = q*1.; u = (x > 160) & ~q; W['UpperArmL'] = u*1.; W['Chest'] = 1.-k-q-u
        else:
            l = np.zeros(len(V))
            if part == 'Rope':
                for q, cx, cy in (('LampL', 240, 122), ('LampR', -256, 26)): k = (np.hypot(x-cx, y-cy) < 12)*(z < 756+(cx < 0)*22); W[q] = k*1.; l = l+k
                h = (z > 740)*(np.abs(x) > 135)*(1-l); W['House'] = h; l = l+h
            hd = st((-128-y)/50)*st((z-560)/20); hd = np.where(l > .5, 0, hd); W['Head'] = hd; W['Hips'] = down([('Chest', 520, 620), ('Spine', 390, 500)], (1-hd)*(1-np.clip(l, 0, 1)))
    if n == 'gashadokuro':
        if part[:3] == 'Arm': arm((12, 9, 9))
        elif part in ('Skull', 'TeethU', 'Wrap'): W['Head'] = one
        elif part in ('Jaw', 'TeethD'): W['Jaw'] = one
        elif part == 'Ends': k = st((672-z)/30)*(np.abs(x) > 60); W['EndL'] = k*(x > 0); W['EndR'] = k*(x < 0); W['Head'] = 1-k
        elif part == 'Rags': k = st((362-z)/20); W['RagL'] = k*(x > 0); W['RagR'] = k*(x < 0); W['Chest'] = 1-k
        elif part == 'Pelvis': W['Hips'] = one
        elif part == 'Train': k = st((110-z)/60)*st((y-190)/30); W['Train'] = k; W['Hips'] = 1-k
        elif part == 'Spine': a = st((-100-y)/16)*(z > 450); b = st((-34-y)/16)*(z > 450); c = st((40-y)/20)*(z > 480); W['Head'] = a; W['Neck2'] = b*(1-a); W['Neck'] = c*(1-b)*(1-a); lf = (1-a)*(1-b)*(1-c); k = st((z-312)/36); W['Chest'] = lf*k; q = st((z-205)/36); W['Spine'] = lf*(1-k)*q; W['Hips'] = lf*(1-k)*(1-q)
        elif part == 'Rope': k = st((190-z)/20); W['Hips'] = k; W['Chest'] = 1-k
        else: W['Chest'] = one
    return W
