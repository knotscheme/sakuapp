"""三章の妖怪の骨組みと重み。mob_rig.py から使う。"""
import numpy as np
from ch3_shape import LEGS
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG3 = ('kappa', 'dorotabo', 'gama', 'ushioni')
TNG = [(0, -150-i*112, 428) for i in range(7)]


def skel(n, B, LIMB, SOFT):
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    def row(names, q, par='Root'):
        for a, p in zip(names, q): B[a] = (par, p); par = a
    if n == 'kappa':
        row(('Hips', 'Spine', 'Chest', 'Neck', 'Head'), ((0, 66, 470), (0, 38, 560), (0, -2, 660), (0, -60, 775), (0, -150, 836))); B['Jaw'] = ('Head', (0, -176, 790))
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest', 'UpperArm', 'Forearm', 'Hand'), ((152, -14, 744), (214, 12, 564), (243, -101, 396), (250, -122, 330))): lr(a, b, p)
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((66, 68, 455), (113, -6, 290), (108, 68, 62))): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.6, .55, -.6), None); LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(0, -160, -58), (0, 46, -58)])
    if n == 'dorotabo':
        B['Base'] = ('Root', (0, 10, 0)); row(('Hips', 'Spine', 'Chest', 'Neck', 'Head'), ((0, 12, 150), (0, 12, 310), (0, 14, 470), (0, 12, 640), (0, -40, 700)))
        for a, p in (('BF', (0, -120, 60)), ('BB', (0, 140, 60)), ('BL', (130, 10, 60)), ('BR', (-130, 10, 60))): B[a] = ('Base', p)
        for a, b, p in zip(('UpperArmR', 'ForearmR', 'HandR', 'FingersR'), ('Chest', 'UpperArmR', 'ForearmR', 'HandR'), ((-150, 44, 616), (-232, 14, 430), (-256, -126, 290), (-262, -156, 226))): B[a] = (b, p)
        LIMB['hR'] = ('UpperArmR', 'ForearmR', 'HandR', 'ElbowR', (-.6, .55, .3), None); B['Stump'] = ('Chest', (150, 42, 612)); SOFT['Stump'] = ((200, 44, 440), 110, 10, .4, 24)
    if n == 'gama':
        row(('Hips', 'Chest', 'Head'), ((0, 190, 230), (0, 20, 320), (0, -40, 440))); B['Jaw'] = ('Head', (0, -56, 412)); row([f'T{i}' for i in range(1, 7)], TNG[:6], 'Jaw')
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand'), ('Chest', 'UpperArm', 'Forearm'), ((150, -56, 322), (216, 2, 196), (180, -96, 48))): lr(a, b, p)
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Hips', 'Thigh', 'Shin'), ((126, 208, 196), (239, 126, 154), (251, 284, 78))): lr(a, b, p)
        for s, g in LR: LIMB['a'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.35, 1, .25), [(0, -150, -44), (0, 40, -40)]); LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (g*.6, -1, .5), [(0, -220, -74), (0, 6, -74)])
    if n == 'ushioni':
        B.update(Hips=('Root', (0, -20, 340)), Abd=('Hips', (0, 48, 360)), Neck=('Hips', (0, -130, 410)), Head=('Neck', (0, -186, 430)), Jaw=('Head', (0, -184, 348)), Bell1=('Head', (204, -262, 546)), Bell2=('Head', (122, -196, 454)), Cloth=('Head', (156, -226, 474)), Moss=('Neck', (0, -150, 440)))
        SOFT.update(Bell1=((204, -262, 500), 200, 7, .7, 60), Bell2=((122, -196, 408), 200, 7, .7, 60), Cloth=((156, -226, 380), 90, 8, .7, 60), Moss=((0, -150, 320), 100, 9, .6, 40))
        for i, (c, k, j, t) in enumerate(LEGS):
            for a, b, p in zip(('Femur', 'Tibia', 'Tarsus'), ('Hips', f'Femur{i+1}', f'Tibia{i+1}'), (c, k, j)): lr(f'{a}{i+1}', b, p)
            for s, g in LR: LIMB[f'f{i+1}{s}'] = (f'Femur{i+1}{s}', f'Tibia{i+1}{s}', f'Tarsus{i+1}{s}', f'Knee{i+1}{s}', (g*.35, 0, 1.), [(g*(t[0]-j[0]), t[1]-j[1], t[2]-j[2])])


def weights(n, part, V, B, chain, segd):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if n == 'kappa':
        if part[:3] == 'Arm':
            s = part[-1]; g = 1 if s == 'L' else -1; add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, (32, 18, 16))); k = st((152-x*g+6)/40)*.8*st((z-690)/50)
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
        elif part == 'Shell': W['Chest'] = one
        elif part in ('Water', 'Moss'): W['Head'] = one
        elif part == 'Head':
            j = st((784+.3*np.abs(x)-z)/5)*st((-(y+196))/26); t = (y+160)/110+((835-z)/120)*.4; h = st((.42-t)/.45); c = st((t-.8)/.45); W['Jaw'] = j; W['Head'] = h*(1-j); W['Chest'] = (1-h)*c*(1-j); W['Neck'] = (1-h)*(1-c)*(1-j)
        else:
            lf = one.copy()
            for b, s in (('Neck', st((z-795)/45)*.5), ('Chest', st((z+.25*y-600)/110)), ('Spine', st((z+.2*y-520)/90))): W[b] = lf*s; lf = lf*(1-s)
            ax = np.abs(x); dl = segd(np.c_[ax, y, z], [(66, 68, 455), (113, -6, 290), (108, 68, 62), (150, -70, 14)]); leg = np.where(z < 372, 1., st((80-dl)/16)*(z < 500))*np.where((y > 120) & (z < 520) & (ax < 30), 0, 1); up = st((495-z)/130); sx = st((x+22)/44)
            for s, m in (('L', sx), ('R', 1-sx)): add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (38, 18)), lf*leg*np.where(z < 410, 1, up)*m)
            W['Hips'] = lf*(1-leg*np.where(z < 410, 1, up))
    if n == 'dorotabo':
        if part == 'ArmR':
            add(chain(V, None, [('UpperArmR', 'ElbowR'), ('ForearmR', None), ('HandR', None), ('FingersR', None)], B, (46, 26, 18))); k = st((x+150+14)/60)*.8*st((z-560)/50)
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest': k})
        elif part == 'Head': h = st((-(y-.55*(z-690))-6)/60)*st((z-640)/40); W['Head'] = h; c = st((676-z)/50); W['Chest'] = (1-h)*c; W['Neck'] = (1-h)*(1-c)
        else:
            lf = one.copy(); s = st((x-146)/34)*st((z-380)/20)*st((650-z)/50); W['Stump'] = s; lf = lf*(1-s)
            for b, s in (('Neck', st((z-655)/50)*.5), ('Chest', st((z-400)/130)), ('Spine', st((z-240)/130)), ('Hips', st((z-86)/120))): W[b] = lf*s; lf = lf*(1-s)
            r = np.hypot(x, y-10)+1e-6; e = st((r-130)/110)*.8; c = {'BF': np.clip(-(y-10)/r, 0, 1)**2, 'BB': np.clip((y-10)/r, 0, 1)**2, 'BL': np.clip(x/r, 0, 1)**2, 'BR': np.clip(-x/r, 0, 1)**2}
            for k, v in c.items(): W[k] = lf*e*v
            W['Base'] = lf*(1-e)
    if n == 'gama':
        if part[:3] in ('Arm', 'Leg'):
            s = part[-1]; g = 1 if s == 'L' else -1; a = part[:3] == 'Arm'; add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None)] if a else [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (42, 24) if a else (46, 26))); k = st((150-x*g+4)/60)*.8*st((z-(250 if a else 120))/40)*(1 if a else st((y-150)/40))
            for b in list(W): W[b] = W[b]*(1-k)
            add({'Chest' if a else 'Hips': k})
        elif part == 'Tongue': add(chain(V, None, [(f'T{i}', None) for i in range(1, 7)], B, (16,)*5))
        elif part in ('Eye',): W['Head'] = one
        elif part in ('Head', 'Jaw'): k = st((y+92)/70); W[part] = 1-k; W['Chest'] = k
        else: k = st((210-y)/170); hd = st((-y-60)/80)*st((z-440)/60)*.7; W['Head'] = hd; W['Chest'] = k*(1-hd); W['Hips'] = (1-k)*(1-hd)
    if n == 'ushioni':
        if part[:3] == 'Leg':
            i, s = part[3], part[4]; add(chain(V, None, [(f'Femur{i}{s}', f'Knee{i}{s}'), (f'Tibia{i}{s}', None), (f'Tarsus{i}{s}', None)], B, (17, 11)))
        elif part == 'Abdomen': W['Abd'] = one
        elif part == 'Jaw': W['Jaw'] = one
        elif part[:4] == 'Horn': W['Head'] = one
        elif part == 'Bells': k = (x > 165)*1.; W['Bell1'] = k; W['Bell2'] = 1-k
        elif part == 'Cloth': k = st((478-z-(x-118)*.0)/50+.1); W['Cloth'] = k; W['Head'] = 1-k
        elif part == 'Moss': f = (z > 235)*1.; h = f*((np.abs(x) > 74) & (y < -182)); k = (f-h)*st((440-z)/90); W['Head'] = h; W['Moss'] = k; W['Neck'] = f-h-k; W['Hips'] = 1-f
        elif part == 'Head': k = st((y+176)/46); W['Neck'] = k; W['Head'] = 1-k
        else: k = st((-y-120)/40)*.5; W['Neck'] = k; W['Hips'] = 1-k
    return W
