"""八章の妖怪の骨組みと重み。ch7_rig.py から呼ばれる（mob_rig.py は変えなくてよい）"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG8 = ('akaname',)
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
    return W
