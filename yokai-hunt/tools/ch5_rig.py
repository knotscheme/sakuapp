"""五章の妖怪の骨組みと重み。mob_rig.py から使う。"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG5 = ('chochin', 'shamisen', 'oboro', 'honeonna')


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    def arms(par, *q, pole=(.6, .55, -.6)):
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), (par, 'UpperArm', 'Forearm', 'Hand'), q): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*pole[0], pole[1], pole[2]), None)
    def legs(*q, sole):
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), q): lr(a, b, p)
        for s, g in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, sole[0], -q[2][2]), (0, sole[1], -q[2][2])])
    if n == 'chochin':
        B.update(Hips=('Root', (0, 5, 640)), Jaw=('Hips', (0, 104, 545)), Eye=('Hips', (0, -108, 690)), Cord=('Hips', (0, 5, 922)), Cord2=('Cord', (56, 34, 972))); arms('Hips', (122, 8, 704), (193, 38, 566), (268, -28, 428), (276, -48, 388))
        SOFT.update(Cord2=((140, 100, 860), 90, 7, .45, 60))
    if n == 'shamisen':
        B.update(Hips=('Root', (0, 0, 400)), Chest=('Hips', (0, 0, 460)), Neck=('Chest', (0, -20, 632)), Head=('Neck', (0, -26, 890)), Hair=('Head', (0, 0, 930))); arms('Chest', (102, 4, 700), (194, 33, 584), (275, -38, 436), (284, -58, 396)); legs((68, 4, 392), (70, -8, 262), (68, 26, 92), sole=(-86, 66))
        SOFT.update(Hair=((0, 50, 800), 70, 6, .6, 50))
    if n == 'oboro':
        B.update(Hips=('Root', (0, -10, 157)), Body=('Hips', (0, 0, 205)), Face=('Body', (0, -40, 370)), Jaw=('Face', (0, -128, 300)))
        for k, s in LR: B['Wheel'+k] = ('Hips', (s*180, -10, 157)); B['Rag'+k] = ('Body', (s*96, -212, 236)); SOFT['Rag'+k] = ((s*98, -212, 80), 60, 7, .5, 60)
        for k, x, y in (('FL', 200, -200), ('FR', -200, -200), ('BL', 200, 222), ('BR', -200, 222)): B['Lamp'+k] = ('Body', (x, y, 537)); SOFT['Lamp'+k] = ((x, y, 400), 70, 4, .75, 60)
    if n == 'honeonna':
        B.update(Hips=('Root', (0, 6, 560)), Spine=('Hips', (0, 12, 640)), Chest=('Spine', (0, 22, 715)), Neck=('Chest', (0, 56, 808)), Neck2=('Neck', (0, -12, 846)), Head=('Neck2', (-4, -78, 878)), Jaw=('Head', (-4, -98, 872)), Locks=('Head', (-4, -112, 892)))
        arms('Chest', (99, 10, 784), (207, 0, 574), (259, -38, 460), (270, -60, 412), pole=(.7, .6, -.3))
        for k, s in LR: B['Sleeve'+k] = ('Forearm'+k, (s*200, 14, 540)); SOFT['Sleeve'+k] = ((s*172, 54, 300), 60, 7, .62, 70)
        legs((45, -10, 540), (52, -30, 290), (50, -40, 48), sole=(-116, 26))
        B.update(Bow=('Hips', (8, -112, 580)), Train1=('Hips', (0, 80, 400)), Train2=('Train1', (0, 130, 130))); SOFT.update(Bow=((10, -128, 400), 80, 8, .6, 40), Train1=((0, 130, 130), 70, 9, .55, 30), Train2=((0, 300, 20), 60, 9, .5, 40), Locks=((-4, -128, 740), 80, 6, .8, 60))


def weights(n, part, V, B, chain, segd):
    x, y, z = V.T; W = {}; one = np.ones(len(V)); s = part[-1]
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    def arm(w): add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, w))
    def down(q, lf):
        for b, a, e in q: k = st((z-a)/(e-a)); W[b] = W.get(b, 0)+lf*k; lf = lf*(1-k)
        return lf
    if n == 'chochin':
        if part[:3] == 'Arm': arm((16, 11, 9))
        elif part == 'Eye': W['Eye'] = one
        elif part in ('TeethU', 'Lid'): W['Hips'] = one
        elif part in ('TeethD', 'Ember'): W['Jaw'] = one
        elif part == 'Rope':
            c = st((z-918)/6); k = st((np.hypot(x-0, y-5)-30)/40)*(np.abs(y-5) > 11); W['Cord2'] = k; W['Cord'] = c*(1-k); W['Hips'] = (1-c)*(1-k)
        else: b = np.interp(y, (-70, -10, 40, 130), (5, 24, 70, 105)); k = st((545+b-z)/(2*b)); W['Jaw'] = k; W['Hips'] = 1-k
    if n == 'shamisen':
        if part[:3] == 'Arm':
            arm((18, 12, 10)); r = B['UpperArm'+s][1]; g = 1 if s == 'L' else -1; k = st((g*r[0]-g*x*g*g+8)/26) if 0 else st((92-g*x)/24)*st((718-z)/20)
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
        elif part[:3] == 'Leg': add(chain(V, None, [('Thigh'+s, None), ('Shin'+s, None), ('Foot'+s, None)], B, (13, 12)))
        elif part[:4] == 'Foot': W['Foot'+s] = one
        elif part == 'Bachi': W['HandR'] = one
        elif part == 'Strings':
            lo = (np.abs(x) > 19) & (z < 948) & (np.abs(z-915) > 14) | (y > 12) & (z < 925); h = st((z-840)/60); nk = st((z-600)/60); W['Hair'] = lo*1.; W['Head'] = (~lo)*h; W['Neck'] = (~lo)*(1-h)*nk; W['Chest'] = (~lo)*(1-h)*(1-nk)
        elif part == 'Neck': h = st((z-862)/40); k = st((z-622)/36); W['Head'] = h; W['Neck'] = (1-h)*k; W['Chest'] = (1-h)*(1-k)
        else: W['Chest'] = one
    if n == 'oboro':
        if part[:5] == 'Wheel' or part[:4] == 'Lamp': W[part] = one
        elif part[:3] == 'Rag': k = st((226-z)/30); W[part] = k; W['Body'] = 1-k
        elif part == 'TeethD': W['Jaw'] = one
        elif part in ('TeethU', 'Eyes'): W['Face'] = one
        elif part == 'Face': b = 5+np.clip((np.abs(x)-50)/40, 0, 1)*34+np.clip((y+216)/110, 0, 1)*50; k = st((283+b-z)/(2*b)); W['Jaw'] = k; W['Face'] = 1-k
        elif part == 'Body': k = (z < 185)*(np.abs(y+10) < 30)*1.; W['Hips'] = k; W['Body'] = 1-k
        else: W['Body'] = one
    if n == 'honeonna':
        g = 1 if s == 'L' else -1; T = [('Chest', 700, 770), ('Spine', 610, 680)]
        if part[:3] == 'Arm': arm((17, 12, 10))
        elif part[:4] == 'Foot': W['Foot'+s] = one
        elif part == 'Sao': W['HandR'] = one
        elif part[:6] == 'Sleeve':
            a, e, h = (B[k+s][1] for k in ('UpperArm', 'Forearm', 'Hand')); hang = st((548-z)/60)*st((g*234-x*g*g*0-np.abs(x)+np.clip(520-z, 0, 60))/40); add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None)], B, (52,)), 1-hang); W['Sleeve'+s] = hang; k = st((150-np.abs(x))/54)*st((z-640)/60)*.85
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
        elif part == 'Ribs': W['Spine'] = 1-st((z-660)/50); W['Chest'] = 1-W['Spine']
        elif part == 'Neck': t = st((26-y)/34); u = st((-46-y)/26); W['Head'] = u; W['Neck2'] = (1-u)*t; W['Neck'] = (1-u)*(1-t)
        elif part in ('Skull', 'Hair', 'Pins', 'Mask', 'TeethU'): W['Head'] = one
        elif part in ('Jaw', 'TeethD'): W['Jaw'] = one
        elif part == 'Locks': k = st((880-z)/40); W['Locks'] = k; W['Head'] = 1-k
        elif part == 'Robe': W['Hips'] = down(T, one.copy())
        elif part == 'Obi': W['Hips'] = down([('Spine', 600, 690)], one.copy())
        elif part == 'Bow': k = st((548-z)/70); W['Bow'] = k; W['Hips'] = 1-k
        else:      # 裾：前は脚が押し、後ろは引きずる
            u = part == 'Under'; fr = st((90-y)/90) if not u else one; th = st((540-z)/150)*(.9 if u else .72)*fr; rs = st((x+58)/116); lg = np.zeros(len(V))
            for k, m in (('L', rs), ('R', 1-rs)): sh = st((330-z)/90); add({'Thigh'+k: th*m*(1-sh), 'Shin'+k: th*m*sh})
            bk = (1-fr)*st((430-z)/160); t2 = st((170-z)/110)*st((y-90)/90); W['Train1'] = bk*(1-t2); W['Train2'] = bk*t2; W['Hips'] = np.clip(1-th-bk, 0, 1)
    return W
