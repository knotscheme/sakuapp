"""シロ（里の犬）。形・骨・重み・動き。形はユーザーの三面図の寸法から。単位は mob_shape.py と同じ（y=0 は横の絵の 520）"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1))
DOG = dict(shiro=dict(CX=369, SY=520, BX=215, H=.50/600, tris=13000, rough=.95))


def build(n, d):
    from sculpt import Field, rot
    from mob_shape import sdf, ndi
    c = DOG[n]; g = d['ground']; o = []; r = np.random.default_rng(4)
    def fur(s, a, zmin=-99):      # 後ろ下へ流れる毛並み
        x, y, z = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij', sparse=True); u = y*.35-z
        s.f = s.f+(a*(z > zmin)*(.6*np.sin(x*.20+u*.04+1.7*np.sin(y*.035))*np.sin(u*.085+x*.03+y*.04)+.5*np.sin(x*.12-u*.12+y*.16))).astype(np.float32)
    def side(s, tol=6): s.carve(sdf(ndi.binary_fill_holes(d['m_side']) if s is not None else 0), lambda X, Y, Z: (1, Y+c['SY'], g-Z), tol, 14.); return s
    def tuft(s, p, q, r0): s.path([p, tuple((A(p)+A(q))/2+A([0, 0, 4])), q], (r0, r0*.72, 2.5), 10)
    s = Field((-160, -345, 240), (160, 350, 720), 3.); E, p = s.ell, s.path
    E((0, -150, 452), (116, 158, 160), 30, mir=False); E((0, 40, 446), (106, 210, 136), 40, mir=False); E((0, 212, 452), (116, 118, 128), 40, mir=False); p([(0, -170, 520), (0, -236, 585), (0, -262, 640)], (124, 112, 98), 40); E((0, -232, 452), (92, 82, 110), 30, mir=False)
    for i in range(26): a = r.uniform(-1.9, 1.9); z = r.uniform(400, 560); y = -238-70*np.cos(a)-(z-480)*.12; tuft(s, (96*np.sin(a), y+16, z), (112*np.sin(a), y+6, z-52), 24)      # 胸と首の厚い毛
    for i in range(10): y = -90+i*34; tuft(s, (r.uniform(-50, 50), y, 322), (r.uniform(-54, 54), y+36, 296+i*3), 20)
    for x in (-86, 86): [tuft(s, (x, 250+k*22, 430-k*24), (x*1.04, 306+k*6, 372-k*22), 26) for k in range(3)]
    fur(s, 3.6); o.append(('Body', side(s), .34))
    for nm, pt, paw in (('LegF', [((86, -148, 410), 64), ((85, -134, 320), 50), ((82, -122, 235), 34), ((82, -128, 150), 27), ((82, -132, 60), 27)], (85, -160, 24)), ('LegB', [((90, 214, 410), 88), ((100, 204, 312), 66), ((108, 252, 226), 38), ((112, 310, 166), 27), ((112, 318, 60), 25)], (113, 300, 23))):
        for s_, q in LR:
            lo, hi = sorted((q*2, q*190)); s = Field((lo, paw[1]-60, -4), (hi, 350 if nm == 'LegB' else 0, 500), 2.4); s.path([(q*a[0], a[1], a[2]) for a, _ in pt], [k for _, k in pt], 22); s.ell((q*paw[0], paw[1], paw[2]), (35, 44, 26), 14, mir=False)
            for k in (-1.5, -.5, .5, 1.5): s.ell((q*(paw[0]+k*17), paw[1]-34+abs(k)*7, 17), (11, 20, 16), 4, mir=False); s.ell((q*(paw[0]+k*17), paw[1]-53+abs(k)*7, 10), (3, 8, 4), 2, mir=False)
            fur(s, 1.8, 70); s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append((nm+s_, s, .085))
    s = Field((-150, -480, 520), (150, -150, 850), 2.); E, p = s.ell, s.path
    E((0, -284, 690), (100, 92, 84), 24, mir=False); E((56, -280, 640), (56, 70, 62), 26); p([(0, -330, 642), (0, -400, 626), (0, -436, 618)], (62, 43, 34), 22); p([(0, -330, 604), (0, -416, 592)], (42, 21), 12); p([(0, -330, 706), (0, -372, 672), (0, -436, 640)], (44, 30, 21), 20); p([(0, -250, 640), (0, -230, 600)], (96, 100), 30)
    for q in (1, -1):
        s.path([(q*70, -262, 738), (q*86, -262, 784), (q*97, -266, 822)], (37, 25, 5), 14); s.ell((q*85, -296, 772), (19, 22, 38), 6, R=rot('y', q*14), mir=False, sub=True); s.path([(q*66, -278, 748), (q*78, -276, 790)], (7, 3), 5)
        s.ell((q*43, -350, 682), (17, 13, 12), 9, mir=False, sub=True); s.ell((q*42, -336, 681), (14.5, 14.5, 13.5), 2, mir=False); s.path([(q*60, -334, 692), (q*42, -350, 697), (q*28, -354, 685)], (4, 5, 3), 6)      # 目
        [tuft(s, (q*(84+k*5), -276+k*18, 652-k*16), (q*(98+k*3), -254+k*18, 606-k*12), 24) for k in range(3)]; s.ell((q*30, -408, 606), (17, 34, 21), 12, mir=False)      # 頬の毛、上唇
    fur(s, 2.2); E((0, -450, 624), (21, 15, 17), 4, mir=False); E((8, -463, 621), (5, 5, 4), 3, sub=True); s.path([(0, -458, 606), (0, -446, 590)], 2.4, 3) if 0 else None
    p([(0, -452, 598), (20, -424, 588), (32, -384, 584), (36, -352, 592)], 2.4, 2, mir=True) if 0 else None; o.append(('Head', side(s, 5), .26))
    s = Field((-130, 70, 440), (60, 360, 740), 2.4); s.path([(0, 262, 500), (-4, 300, 560), (-16, 288, 640), (-32, 226, 664), (-46, 162, 638), (-54, 146, 580), (-60, 172, 530), (-62, 200, 498)], (36, 42, 44, 46, 44, 36, 20, 4), 18); fur(s, 3.4); o.append(('Tail', side(s, 8), .10))
    s = Field((-150, -370, 400), (150, -110, 640), 2.); T = np.linspace(0, 6.283, 50); R_ = lambda k: [(124*np.sin(t), -236-(98+k)*np.cos(t), 549-62*np.cos(t)) for t in T]
    s.path([(x+4*np.sin(i*2.1), y, z+4*np.cos(i*2.1)) for i, (x, y, z) in enumerate(R_(0))], 9.5, 3); s.ell((0, -340, 486), (17, 12, 15), 4, mir=False); s.ell((0, -344, 446), (22, 20, 22), 2, mir=False); s.ell((0, -362, 440), (12, 5, 3), 2, mir=False, sub=True); s.path([(6, -340, 486), (34, -338, 456), (50, -330, 424)], (9, 8, 6), 3, mir=True); o.append(('Collar', s, .06))
    return o


def tint(n, v, nm, pos, nor, w):
    """絵を写す強さ：胴と足は横の絵、顔と胸の正面だけ前の絵、尻と後ろ足だけ後ろの絵"""
    x, y, z = pos.T; leg = np.char.startswith(nm, 'Leg')
    if v == 'front': w = w*np.where(np.isin(nm, ('Head', 'Collar')), np.clip((-292-y)/40, .001, 1), np.where(nm == 'LegF' , 1, np.where(np.char.startswith(nm, 'LegF'), 1, np.where(nm == 'Body', np.clip((-250-y)/40, .001, 1), .001))))
    if v == 'back': w = w*np.where(np.char.startswith(nm, 'LegB') & (np.abs(x) > 78), 1, np.where((nm == 'Body') & (y > 250) & (np.abs(x) > 58), 1, .001))
    if v in ('left', 'right'): w = np.where((nm == 'Body') & (np.abs(y-126) < 52) & (z < 356), w*.001, w); w = np.where(leg & ((x > 0) != (v == 'left')) & (np.abs(x) < 80), w*.35, w)
    return w


def skel(B, LIMB, SOFT):
    for k, p, q in (('Hips', 'Root', (0, 215, 480)), ('Spine', 'Hips', (0, 60, 490)), ('Chest', 'Spine', (0, -105, 490)), ('Neck', 'Chest', (0, -205, 545)), ('Head', 'Neck', (0, -258, 640)), ('Tail1', 'Hips', (0, 285, 510)), ('Tail2', 'Tail1', (-14, 292, 630))): B[k] = (p, q)
    for s, g in LR:
        for k, p, q in (('FUpper', 'Chest', (84, -145, 400)), ('FLower', 'FUpper'+s, (82, -108, 262)), ('FPaw', 'FLower'+s, (82, -132, 70)), ('HUpper', 'Hips', (98, 214, 400)), ('HLower', 'HUpper'+s, (106, 190, 285)), ('HMeta', 'HLower'+s, (112, 314, 166)), ('HPaw', 'HMeta'+s, (112, 314, 48))): B[k+s] = (p, (g*q[0], q[1], q[2]))
        LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -78, -70), (0, 24, -70)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -62, -166), (0, 22, -166)])


def weights(part, V, B, chain):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    if part == 'Body':
        lf = one
        for b, s in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = lf*s; lf = lf*(1-s)
        W['Hips'] = lf
    elif part.startswith('Leg'):
        s = part[-1]; f = part[3] == 'F'; C = chain(V, None, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)] if f else [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], B, (38, 14) if f else (44, 22, 16)); up = st((z-(330 if f else 320))/110)*.85
        for k, v in C.items(): W[k] = v*(1-up)
        W['Chest' if f else 'Hips'] = up
    elif part == 'Head': h = st((z-590-np.clip(y+250, -80, 60)*.9)/60); W['Head'] = h; W['Neck'] = 1-h
    elif part == 'Tail': h = st((z-560)/90); h = np.maximum(h, st((230-y)/40)); W['Tail2'] = h; W['Tail1'] = 1-h
    else: W['Neck'] = one
    return W


def motion(step, sin):
    """立つ・歩く・小走り・座る・人を見上げて尾を振る"""
    wag = lambda p, k, a: {'Tail1': (0, 0, .5*a*sin(k*p)), 'Tail2': (0, 6*sin(k*p, .1), a*sin(k*p, -.08))}
    def idle(p):
        lk = st((p-.30)/.05)*(1-st((p-.52)/.06)); l2 = st((p-.66)/.05)*(1-st((p-.86)/.06)); br = sin(3*p)
        return {'move': (3*sin(p, .1), 0, 1.5*br), 'Spine': (.6*br, 0, 0), 'Chest': (-.8*br, 0, 1.5*sin(p)), 'Neck': (-3*lk+5*l2, 0, 12*lk-10*l2), 'Head': (3*lk+6*l2+.8*br, 7*l2, 16*lk-12*l2), **wag(p, 4, 7+9*lk)}
    def gait(S, duty, up, off, sw):
        def f(p):
            q = {}
            for k, o in off.items(): y, z, a = step(p+o, S, duty, up*(1 if k[0] == 'f' else .8), (-4, 26, 42 if k[0] == 'f' else 20)); q[k] = ((-16 if k[1] == 'L' else 16), y-6, z, a)
            q.update({'move': (6*sw*sin(p, .1), 0, -6+6*sw*sin(2*p, .1)), 'Hips': (1.6*sin(2*p), 3*sw*sin(p, .1), 4*sw*sin(p, .2)), 'Spine': (0, 0, -4*sw*sin(p, .2)), 'Chest': (1.6*sin(2*p, .3), -3*sw*sin(p, .3), -3*sw*sin(p, .3)), 'Neck': (6+3*sin(2*p, .2), 0, 3*sin(p, .3)), 'Head': (-4-3*sin(2*p, .12), 0, 2*sin(p, .3)), **wag(p, 1, 9)}); return q
        return f
    def sit(p):
        br = sin(3*p); lk = st((p-.35)/.06)*(1-st((p-.62)/.07)); return {'move': (0, 26, -216+1.2*br), 'Hips': (-37, 0, 0), 'Spine': (4+.6*br, 0, 0), 'Chest': (5-.8*br, 0, 0), 'Neck': (12-4*lk, 0, 10*lk), 'Head': (15, 9*lk, 13*lk), 'fL': (-10, 66, 0, 0), 'fR': (10, 66, 0, 0), 'bL': (20, -46, 0, 0), 'bR': (-20, -46, 0, 0), 'Tail1': (26, 0, 5*sin(5*p)), 'Tail2': (0, 5*sin(5*p, .1), 13*sin(5*p, -.08))}
    def talk(p):
        t = st((p-.12)/.1)*(1-st((p-.55)/.12)); q = idle(p*0); q.update({'move': (4*sin(3*p), 0, 0), 'Neck': (-9, 0, 0), 'Head': (-8, 20*t, 5*t), 'Hips': (0, 0, 2.5*sin(6*p)), **wag(p, 6, 24)}); return q
    return {'move': (0, 0, -4)}, dict(idle=(5., idle, 0), walk=(.92, gait(270, .62, 46, dict(bL=0., fL=.24, bR=.5, fR=.74), 1.), 270/.62/.92), run=(.5, gait(330, .44, 74, dict(bL=0., fR=.03, bR=.5, fL=.53), .8), 330/.44/.5), sit=(5., sit, 0), talk=(3.2, talk, 0))
