"""花の着物の女の子の骨組み・重み・動き。形は musume_shape.py、絵は musume_make.py。全身 1027 単位で 120cm。"""
import os, numpy as np
A = np.array; LR = (('L', 1), ('R', -1)); st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); nz = lambda v: v/(np.linalg.norm(v)+1e-9)
MUSUME = dict(musume=dict(H=1.2/1027, tex=2048, rough=.7)); ARM = [(104, 14, 770), (172, 8, 640), (229, -30, 512)]; FP = (99., 30, 958)


def skel(B, LIMB, SOFT):
    for a, p, j in (('Hips', 'Root', (0, 0, 470)), ('Spine', 'Hips', (0, 0, 540)), ('Chest', 'Spine', (0, 0, 655)), ('Neck', 'Chest', (0, 8, 800)), ('Head', 'Neck', (0, 6, 842)), ('HairB', 'Head', (0, 62, 880)), ('Fusa', 'Head', FP), ('Bow', 'Spine', (0, 100, 650))): B[a] = (p, j)
    for k, s in LR:
        for a, p, j in (('UpperArm', 'Chest', ARM[0]), ('Forearm', 'UpperArm'+k, ARM[1]), ('Hand', 'Forearm'+k, ARM[2]), ('Thigh', 'Hips', (54, 8, 440)), ('Shin', 'Thigh'+k, (57, 4, 245)), ('Foot', 'Shin'+k, (57, 22, 62)), ('Hair', 'Head', (78, -28, 872)), ('Sode', 'Forearm'+k, (164, 16, 590))): B[a+k] = (p, (s*j[0], j[1], j[2]))
        LIMB['h'+k] = ('UpperArm'+k, 'Forearm'+k, 'Hand'+k, 'Elbow'+k, (s*.6, .7, -.4), None); LIMB['f'+k] = ('Thigh'+k, 'Shin'+k, 'Foot'+k, 'Knee'+k, (s*.05, -1, 0), [(0, -100, -62), (0, 48, -62)])
        SOFT['Hair'+k] = ((s*84, -48, 740), 210, 17, .55, 22); SOFT['Sode'+k] = ((s*150, 24, 345), 330, 27, .6, 42)
    SOFT.update(HairB=((0, 92, 740), 200, 17, .55, 20), Fusa=((108, 24, 872), 160, 9, .85, 45), Bow=((0, 134, 545), 420, 24, .1, 5))


def legs(V, W, m):
    """裾は一枚の筒。左右の脚の間をゆるやかに渡すので、歩いても破れない"""
    x, y, z = V.T; wd = np.interp(z, [60, 300, 440], [96, 92, 100]); sL = st((x+wd)/(2*wd)); hip = st((z-330)/140)
    for k, s in (('L', sL), ('R', 1-sL)): kn = st((245+75-z)/150)*.85; W['Thigh'+k] = m*s*(1-hip)*(1-kn); W['Shin'+k] = m*s*(1-hip)*kn
    W['Hips'] = W.get('Hips', 0)+m*hip


def weights(part, V):
    x, y, z = V.T; W = {}; o = np.ones(len(V)); k = part[-1]
    if part in ('Kanzashi', 'EarL', 'EarR'): return {'Head': o}
    if part == 'Fusa': return {'Fusa': o}
    if part == 'Head': h = np.maximum(st((z-812)/26), st((-y-44)/10)); return {'Head': h, 'Neck': (1-h)}
    if part[:4] in ('Hair', 'Tuck'):
        lo = st((876-z)/80); b = st((y+22)/50); g = st((x+30)/60); return {'Head': 1-lo, 'HairB': lo*b, 'HairL': lo*(1-b)*g, 'HairR': lo*(1-b)*(1-g)}
    if part[:4] in ('Tare', 'Hane'): b = st((np.abs(x)-10)/40); return {'Bow': b, 'Spine': 1-b}
    if part in ('Obi', 'Himo', 'Hana', 'Musubi', 'Knot'): return {'Spine': o}
    if part[:4] in ('Zori', 'Tabi', 'Hana', 'Mae1'): return {'Foot'+k: o}
    if part[:4] == 'Shin': f = st((110-z)/40); return {'Shin'+k: 1-f, 'Foot'+k: f}
    if part[:5] == 'Skirt': legs(V, W, o); return W
    if part[:4] == 'Hand': f = _arm(V, k); return {q: v for q, v in f.items()}
    if part[:6] == 'Sleeve':
        f = _arm(V, k); s = 1 if k == 'L' else -1; p = V*[s, 1, 1]; a, c = A(ARM[0], float), A(ARM[2], float); d = c-a; t = np.clip(((p-a) @ d)/(d@d), 0, 1); q = a+t[:, None]*d; low = st((q[:, 2]-z-58)/120)*st((620-z)/110); r = st(((p-a) @ nz(d)+64)/150); W = {b: v*(1-low)*r for b, v in f.items()}; W['Sode'+k] = low*r; W['Chest'] = 1-r; return W
    c = st((z-664)/62); h = st((552-z)/40); return {'Chest': c, 'Hips': h*(1-c), 'Spine': (1-h)*(1-c)}


def _arm(V, k):
    s = 1 if k == 'L' else -1; p = V*[s, 1, 1]; a, b, c = [A(q, float) for q in ARM]; e = (p-b) @ nz(nz(b-a)+nz(c-b)); w = (p-c) @ nz(c-b); f = st((e+34)/68); m = f*(1-f)*2; h = st((w+16)/30); return {'UpperArm'+k: (1-f)-m*.5, 'Elbow'+k: m, 'Forearm'+k: (f-m*.5)*(1-h), 'Hand'+k: (f-m*.5)*h}


def extra():
    """顔と手（X_）、髪と簪（X_H_）は、別の絵を使う"""
    d = np.load(f'{os.environ["WORK"]}/musume_x.npz'); o = []
    for i, (n, t, _) in enumerate(d['meta']):
        if t in ('extra', 'hair'): V = d[f'{i}_V'].astype(float); o.append((('H_' if t == 'hair' else '')+str(n), V, d[f'{i}_F'], d[f'{i}_UV'], weights(str(n), V)))
    return o


def spec():
    from mob_motion import sin, step
    b = {'air': 0, 'Chest': (-1, 0, 0), 'Head': (-2, 0, 0), 'UpperArmL': (2, 4, 0), 'UpperArmR': (2, -4, 0), 'ForearmL': (-9, 3, 0), 'ForearmR': (-9, -3, 0)}
    def idle(p):      # つま先立ちで少し揺れ、あちこちを見る
        w = sin(2*p); l1 = st((p-.18)/.05)*(1-st((p-.42)/.06)); l2 = st((p-.62)/.05)*(1-st((p-.86)/.06)); return {'move': (5*sin(p, .1), 0, 1.2*w-1.2), 'Hips': (0, .8*sin(p, .1), 2.4*sin(p)), 'Spine': (.4*w, 0, 1.2*sin(p)), 'Chest': (-.8*w, -.8*sin(p, .1), 2*sin(p, -.05)), 'Head': (1.5*l1-3*l2, 5*l1-4*l2, 13*l1-15*l2), 'UpperArmL': (4*sin(p), 0, 0), 'UpperArmR': (-4*sin(p), 0, 0), 'ForearmL': (-3-3*w, 0, 0), 'ForearmR': (-3+3*w, 0, 0)}
    def talk(p):      # 首をかしげて笑い、片手を上げて話す
        g = st((p-.08)/.10)*(1-st((p-.70)/.16)); n = max(0, np.sin(2*np.pi*3*p))*st(p/.1)*(1-st((p-.85)/.1)); q = idle(0); q.update({'move': (0, 0, 3*n-1), 'Head': (3.2*n-2*g, 8*g, 5*g), 'Chest': (-1.5*g, 2*g, 5*g), 'UpperArmR': (-26*g, 2*g, 0), 'ForearmR': (-64*g+9*n, 0, 10*g), 'HandR': (-10*g+8*n, 0, 24*g)}); return q
    def give(p):      # 両手をそろえて差し出し、ぺこりと頭を下げる
        g = st((p-.08)/.16)*(1-st((p-.76)/.18)); n = st((p-.34)/.10)*(1-st((p-.56)/.12)); q = idle(0); q.update({'Hips': (3*g+7*n, 0, 0), 'Spine': (2*g+9*n, 0, 0), 'Chest': (1*g+7*n, 0, 0), 'Head': (-5*g+15*n, 4*g*(1-n), 0), 'UpperArmL': (-34*g, 12*g, -8*g), 'UpperArmR': (-34*g, -12*g, 8*g), 'ForearmL': (-44*g, 6*g, -20*g), 'ForearmR': (-44*g, -6*g, 20*g)}); return q
    sec, S, duty = .54, 140, .60
    def walk(p):      # 小またで、少し弾む
        q = {'move': (6*sin(p, .02), 0, -5+6*sin(2*p, .14)), 'Hips': (2, 2*sin(p, .02), -6*sin(p, .25)), 'Spine': (1.5, 0, 3*sin(p, .25)), 'Chest': (1.4*sin(2*p, .2), -1.5*sin(p), 8*sin(p, .25)), 'Head': (-2-1.4*sin(2*p, .25), 2.5*sin(p, .1), -4*sin(p, .25))}
        for s, o in (('L', 0), ('R', .5)): y, z, a = step(p+o, S, duty, 17, (-12, 18, 14)); q['f'+s] = (0, y, z, a)
        a = sin(p, .25); q.update({'UpperArmL': (12*a, -2, 0), 'UpperArmR': (-12*a, 2, 0), 'ForearmL': (-10-8*max(0, -a), 0, 0), 'ForearmR': (-10-8*max(0, a), 0, 0)}); return q
    return b, dict(idle=(6., idle, 0), talk=(3.2, talk, 0), give=(3.2, give, 0), walk=(sec, walk, S/duty/sec))
