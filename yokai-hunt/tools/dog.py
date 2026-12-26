"""シロ（里の犬）。形・骨・重み・動き。形はユーザーの三面図の寸法から。単位は mob_shape.py と同じ（y=0 は横の絵の 520）"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1))
DOG = dict(shiro=dict(CX=369, SY=520, BX=215, H=.50/600, tris=17000, rough=.95))


FPATH = [(86, -148, 400), (85, -134, 320), (82, -122, 235), (82, -128, 150), (82, -132, 40)]; HPATH = [(88, 214, 410), (100, 204, 312), (108, 252, 226), (112, 310, 166), (112, 318, 40)]


def build(n, d):
    """胴・首・頭・足・尾を、一つのつながった形として彫る（継ぎ目を作らない）。首紐だけ別"""
    from sculpt import Field, rot
    from mob_shape import sdf, ndi
    c = DOG[n]; g = d['ground']; o = []; r = np.random.default_rng(4); grid = ndi.gaussian_filter(r.standard_normal((48, 48, 48)), 1., mode='wrap'); grid /= grid.std()
    def fur(s, a):      # 後ろ下へ流れる毛並み。同じ間隔の筋にならないよう、引き伸ばした乱れで
        x, y, z = np.meshgrid(*[(s.lo[i]+s.h*np.arange(s.n[i])).astype(np.float32) for i in range(3)], indexing='ij'); u, v = y*.42-z*.91, y*.91+z*.42; m = np.abs(s.f) < 14; q = np.stack([x[m]/11, v[m]/13, u[m]/46])
        w = ndi.map_coordinates(grid, q, order=1, mode='wrap')+.5*ndi.map_coordinates(grid, q*2.1+7, order=1, mode='wrap'); zz, yy = z[m], y[m]; amp = a*np.clip((zz-60)/160, .1, 1)*np.where(yy < -330, .15, np.where((zz > 610) & (yy < -200), .5, 1.)); s.f[m] += (amp*w).astype(np.float32)
    s = Field((-196, -480, -4), (196, 370, 850), 2.7); E, p = s.ell, s.path
    E((0, -150, 446), (108, 150, 150), 30, mir=False); E((0, 40, 442), (102, 215, 128), 50, mir=False); E((0, 200, 456), (108, 122, 124), 50, mir=False); p([(0, -170, 520), (0, -226, 585), (0, -262, 640)], (120, 106, 94), 46); E((0, -222, 456), (90, 82, 106), 36, mir=False)
    for i in range(18): a = r.uniform(-1.5, 1.5); z = r.uniform(420, 560); y = -238-62*np.cos(a)-(z-480)*.12; s.path([(94*np.sin(a), y+18, z), (103*np.sin(a), y+8, z-26), (106*np.sin(a), y+10, z-54)], (24, 18, 5), 16)      # 胸の厚い毛
    for P_, R_, paw in ((FPATH, (60, 48, 34, 28, 28), (85, -160, 24)), (HPATH, (84, 64, 39, 28, 26), (113, 300, 23))):
        for q in (1, -1):
            s.path([(q*a, b, e) for a, b, e in P_], R_, 30); s.ell((q*paw[0], paw[1], paw[2]), (35, 44, 26), 12, mir=False)
            for k in (-1.5, -.5, .5, 1.5): s.ell((q*(paw[0]+k*17), paw[1]-34+abs(k)*7, 17), (11, 20, 16), 3, mir=False); s.ell((q*(paw[0]+k*17), paw[1]-53+abs(k)*7, 10), (3.5, 8, 4.5), 1, mir=False)
    E((0, -284, 690), (100, 92, 84), 30, mir=False); E((56, -280, 640), (56, 70, 62), 30); p([(0, -330, 642), (0, -400, 626), (0, -434, 616)], (60, 42, 33), 24); p([(0, -330, 604), (0, -412, 588)], (42, 22), 12); p([(0, -330, 706), (0, -372, 672), (0, -432, 640)], (44, 30, 21), 22)
    for q in (1, -1):
        s.path([(q*68, -262, 738), (q*85, -262, 784), (q*97, -266, 822)], (38, 27, 6), 16); s.ell((q*84, -298, 772), (19, 22, 36), 8, R=rot('y', q*14), mir=False, sub=True)
        s.ell((q*43, -352, 682), (18, 13, 12), 10, mir=False, sub=True); s.ell((q*42, -337, 681), (15, 15, 14), 2, mir=False); s.path([(q*62, -334, 692), (q*42, -350, 698), (q*26, -354, 685)], (4, 5, 3), 7); s.ell((q*28, -404, 604), (18, 34, 21), 14, mir=False)
    s.path([(0, 250, 500), (-4, 300, 560), (-16, 288, 640), (-32, 226, 664), (-46, 162, 638), (-56, 148, 580), (-64, 172, 535), (-68, 200, 505)], (38, 43, 45, 47, 45, 36, 20, 6), 12)
    fur(s, 2.6); E((0, -448, 624), (21, 15, 17), 4, mir=False); E((9, -463, 621), (5, 5, 4), 3, sub=True); M = sdf(d['m_side']); M[:, 690:] += 14; s.carve(M, lambda X, Y, Z: (1, Y+c['SY'], g-Z), 7, 14.); s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append(('Body', s, .93))
    s = Field((-160, -400, 390), (160, -70, 680), 1.9); T = np.linspace(0, 6.283, 72)
    for k in (0, 1): s.path([((119+6*np.cos(t*18+k*np.pi))*np.sin(t), -224-(np.where(np.cos(t) > 0, 108, 132)+6*np.cos(t*18+k*np.pi))*np.cos(t), 556-68*np.cos(t)+5*np.sin(t*18+k*np.pi)) for t in T], 7.5, 2)      # 二つ縒りの組み紐
    s.ell((0, -340, 488), (17, 13, 15), 4, mir=False); s.ell((0, -350, 446), (22, 20, 22), 2, mir=False); s.ell((0, -369, 440), (12, 5, 3), 2, mir=False, sub=True); s.path([(6, -344, 488), (32, -344, 456), (48, -334, 424)], (9, 8, 6), 3, mir=True); o.append(('Collar', s, .07))
    return o


def clean(k, im):
    """絵から、首紐と鈴・汚れの濃い所を消して、毛の色で埋める（首紐は別に塗る）"""
    import cv2
    b, g, r = im[..., 0].astype(int), im[..., 1].astype(int), im[..., 2].astype(int); m = ((r-g > 34) & (r > 60)).astype(np.uint8); H, W = m.shape
    if k == 'front': m[:, :] *= 0; m[1054-560:1054-380, 369-130:369+130] = ((r-g > 26) | (r+g+b < 330))[1054-560:1054-380, 369-130:369+130]
    elif k == 'side': q = np.zeros_like(m); q[1054-640:1054-370, 130:380] = ((r-g > 26) | (r+g+b < 300))[1054-640:1054-370, 130:380]; q[1054-350:1054-300, 590:680] = 1; m = q
    else: m[1054-500:1054-420, 215-40:215+40] = 1; m[1054-425:1054-300, 215-26:215+26] = 1
    return cv2.inpaint(im.astype(np.uint8), cv2.dilate(m, np.ones((11, 11), np.uint8)), 9, cv2.INPAINT_TELEA).astype(im.dtype)


def tint(n, v, nm, pos, nor, w):
    """絵を写す強さ：横の絵が主。顔の正面と胸だけ前の絵、尻だけ後ろの絵"""
    x, y, z = pos.T; hd = (z > 575) & (y < -180); fr = np.clip((-nor[:, 1]-.45)/.35, 0, 1)
    if v == 'front': w = w*np.where(hd, np.clip((-300-y)/30, .001, 1)*np.where(y < -372, fr+.001, 1)*3, np.where(z < 330, np.where(y < -40, 1, .001), np.clip((-250-y)/40, .001, 1)))
    if v == 'back': w = w*np.where((y > 200) & (z < 505), 1, .001)
    if v in ('left', 'right'): w = np.where(hd & (y < -300) & (np.abs(x) < 66), w*(1-.95*fr), w); w = np.where((np.abs(y-126) < 50) & (z < 350), w*.001, w); w = np.where((z < 330) & ((x > 0) != (v == 'left')), w*.02, w)
    if v in ('left', 'right'): w = np.where(hd & (y < -405), w*.004, w)
    return w


def dark(nm, pos, col):
    """輪郭線が写り込んだ所（目・鼻・口・爪のほか）。近い毛の色で埋める"""
    x, y, z = pos.T; l = col.mean(1); b = nm == 'Body'; return b & (l < 128) & ~((z > 560) & (y < -300)) & (z > 45) | b & (y > 90) & (z > 540) & (col[:, 2]-col[:, 0] < 24) & (l < 205) | b & (y < -375) & (l < 158) & ((np.abs(x) > 25) & (z > 598) | (z > 642))


def paint(nm, pos, nor, col, front):
    """首紐：縒った赤い紐。鈴は前の絵から"""
    x, y, z = pos.T; k = nm == 'Collar'; t = np.arctan2(x, -(y+226)); s_ = .5+.5*np.cos(t*18+np.where(nor[:, 2] > 0, .8, 0)+z*.12); red = A([66, 68, 122])*(.62+.5*s_)[:, None]*(1+.10*np.sin(x*1.3+z*.9))[:, None]; bell = (np.hypot(x, z-446) < 25) & (y < -322)
    return np.where(k[:, None], np.where(bell[:, None], front, red), col)


def skel(B, LIMB, SOFT):
    for k, p, q in (('Hips', 'Root', (0, 215, 480)), ('Spine', 'Hips', (0, 60, 490)), ('Chest', 'Spine', (0, -105, 490)), ('Neck', 'Chest', (0, -205, 545)), ('Head', 'Neck', (0, -258, 640)), ('Tail1', 'Hips', (0, 285, 510)), ('Tail2', 'Tail1', (-14, 292, 630))): B[k] = (p, q)
    for s, g in LR:
        for k, p, q in (('FUpper', 'Chest', (84, -145, 400)), ('FLower', 'FUpper'+s, (82, -108, 262)), ('FPaw', 'FLower'+s, (82, -132, 70)), ('HUpper', 'Hips', (98, 214, 400)), ('HLower', 'HUpper'+s, (106, 190, 285)), ('HMeta', 'HLower'+s, (112, 314, 166)), ('HPaw', 'HMeta'+s, (112, 314, 48))): B[k+s] = (p, (g*q[0], q[1], q[2]))
        LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -78, -70), (0, 24, -70)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -62, -166), (0, 22, -166)])


def weights(part, V, B, chain):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    if part == 'Collar': W['Neck'] = one; return W
    def dist(P_, q):
        P_ = [(q*a, b, c) for a, b, c in P_]; o = None
        for a, b in zip(P_[:-1], P_[1:]): a, b = A(a, float), A(b, float); d = b-a; t = np.clip((V-a) @ d/(d@d), 0, 1); e = np.linalg.norm(V-a-t[:, None]*d, axis=1); o = e if o is None else np.minimum(o, e)
        return o
    lf = one.copy()
    for s, q in LR:
        for P_, C_, r_, top, up, R0 in ((FPATH, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (36, 14), 400, 'Chest', 66), (HPATH, [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (42, 22, 14), 420, 'Hips', 88)):
            m = st((top-z)/130)*st((R0+34-dist(P_, q))/40)*st((q*x+6)/34); m = np.where((z < 285) & (q*x > 0) & ((y < 40) == (up == 'Chest')), 1, m); m = np.minimum(m, lf)
            for k, v in chain(V, None, C_, B, r_).items(): W[k] = W.get(k, 0)+v*m
            lf = lf-m
    tl = st((z-545+np.clip(y-240, -200, 0)*.0)/50)*st((y-90)/30); t2 = st((z-570)/90); t2 = np.maximum(t2, st((235-y)/40)); W['Tail2'] = lf*tl*t2; W['Tail1'] = lf*tl*(1-t2); lf = lf*(1-tl)
    h = st((z-575-np.clip(y+262, -90, 90)*.75)/75); hd = lf*h*(y < 0); W['Head'] = hd; lf = lf-hd
    for b, s in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = W.get(b, 0)+lf*s; lf = lf*(1-s)
    W['Hips'] = W.get('Hips', 0)+lf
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
