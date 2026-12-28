"""お供（豆狸・猫又）の骨・重み・動き。形は otomo.py。単位も同じ（前=-y, 上=z, 本人の左=+x）"""
import os, numpy as np
from dog import curve, st, LR
from otomo import OTOMO, TAIL, TANU
import otomo_kazari
A = np.array
FPATH = [(66, -96, 360), (67, -92, 290), (62, -98, 200), (58, -108, 110), (57, -114, 30)]; HPATH = [(74, 215, 370), (82, 236, 290), (88, 258, 200), (90, 286, 142), (89, 272, 50)]
NZ, NP, NQ = -58, (-196, -262, 280), (-197, -270, 268)      # 握り飯を差し出す時の、前腕の寄せと、握り飯の所
NIG = (196.5, 62., 368.)      # 箱の中の、握り飯の真ん中
TJ = dict(A=(.06, .30, .56, .80), B=(.06, .32, .58, .80)); TT = (.05, .34, .64)


def at(P, t):      # 折れ線の、長さの割合 t の所
    c = curve(A(P, float), 10)[:, :3]; s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]; return tuple(np.array([np.interp(t*s[-1], s, c[:, i]) for i in range(3)]))


def skel(n, B, LIMB, SOFT):
    skel_(n, B, LIMB, SOFT)
    for k, (p, h, t) in otomo_kazari.HANG[n].items(): B[k] = (p, h); SOFT[k] = (t, 150, 9, .8, 24)


def skel_(n, B, LIMB, SOFT):
    if n == 'nekomata':
        for k, p, q in (('Hips', 'Root', (0, 215, 430)), ('Spine', 'Hips', (0, 60, 440)), ('Chest', 'Spine', (0, -85, 440)), ('Neck', 'Chest', (0, -160, 490)), ('Head', 'Neck', (0, -200, 545)), ('Kakera', 'Neck', (0, -270, 400))): B[k] = (p, q)
        for k in 'AB':
            for i, t in enumerate(TJ[k]): B[f'Tail{k}{i+1}'] = (f'Tail{k}{i}' if i else 'Hips', at(TAIL[k], t))
            for i in (1, 2, 3): SOFT[f'Tail{k}{i+1}'] = (at(TAIL[k], TJ[k][i+1] if i < 3 else .99), 110, 10, .0, (0, 20, 26, 32)[i])
        for s, g in LR:
            for k, p, q in (('FUpper', 'Chest', (66, -96, 345)), ('FLower', 'FUpper'+s, (64, -78, 215)), ('FPaw', 'FLower'+s, (57, -112, 54)), ('HUpper', 'Hips', (76, 215, 350)), ('HLower', 'HUpper'+s, (86, 200, 236)), ('HMeta', 'HLower'+s, (90, 288, 142)), ('HPaw', 'HMeta'+s, (89, 270, 44))): B[k+s] = (p, (g*q[0], q[1], q[2]))
            LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -58, -54), (0, 20, -54)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -78, -142), (0, 10, -142)])
        return
    for k, p, q in (('Hips', 'Root', (0, 30, 330)), ('Spine', 'Hips', (0, 26, 450)), ('Chest', 'Spine', (0, 30, 590)), ('Neck', 'Chest', (0, 26, 745)), ('Head', 'Neck', (0, 14, 806)), ('Box', 'Hips', (190, 66, 432)), ('EndL', 'Chest', (12, -130, 688)), ('EndR', 'Chest', (-12, -130, 688))): B[k] = (p, q)
    for i, t in enumerate(TT): B[f'Tail{i+1}'] = (f'Tail{i}' if i else 'Hips', at(TANU, t))
    B['Cape'] = ('Chest', (0, 130, 775)); B['Nigiri'] = ('Box', NIG); SOFT['Cape'] = ((0, 178, 600), 120, 9, .35, 26); SOFT['Tail2'] = (at(TANU, TT[2]), 120, 10, .06, 24); SOFT['Tail3'] = (at(TANU, .98), 90, 8, .10, 32); SOFT['Box'] = ((190, 66, 360), 170, 9, .8, 14); SOFT['EndL'] = ((56, -128, 560), 140, 9, .5, 24); SOFT['EndR'] = ((-48, -128, 560), 140, 9, .5, 24)
    for s, g in LR:
        for k, p, q in (('Thigh', 'Hips', (96, 34, 290)), ('Shin', 'Thigh'+s, (105, 20, 180)), ('Foot', 'Shin'+s, (92, 58, 64)), ('UpperArm', 'Chest', (128, 30, 655)), ('Forearm', 'UpperArm'+s, (208, 22, 525)), ('Hand', 'Forearm'+s, (242, -24, 448))): B[k+s] = (p, (g*q[0], q[1], q[2]))
        LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, -1, 0), [(g*18, -112, -64), (g*4, 34, -64)]); LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.75, .5, -.45), None)


def seg(V, P):
    P = A(P, float); o = None
    for a, b in zip(P[:-1], P[1:]): d = b-a; t = np.clip((V-a) @ d/(d@d), 0, 1); e = np.linalg.norm(V-a-t[:, None]*d, axis=1); o = e if o is None else np.minimum(o, e)
    return o


def tail(W, V, P, names, ts, m0, wid=.10):
    """尾：芯の線に沿った長さで、骨を受け渡す"""
    from scipy.spatial import cKDTree
    c = curve(A(P, float), 14); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c[:, :3], axis=0), axis=1))]; s /= s[-1]; d, i = cKDTree(c[:, :3]).query(V); m = m0*st((np.where(s[i] > .3, np.maximum(c[i, 3], 45), c[i, 3])*1.75-d)/14); lf = m*st((s[i]-ts[0]+wid*.6)/(wid*1.6)); used = lf.copy()
    for k in range(len(names)-1, 0, -1): g = st((s[i]-ts[k]+wid)/(2*wid)); W[names[k]] = W.get(names[k], 0)+lf*g; lf = lf*(1-g)
    W[names[0]] = W.get(names[0], 0)+lf; return used


def weights(n, part, V, B, chain):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    def add(D, m):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if part in ('Eyes', 'Whisk'): W['Head'] = one; return W
    if n == 'nekomata':
        if part in ('Collar', 'Shard'): W['Neck' if part == 'Collar' else 'Kakera'] = one; return W
        lf = one.copy()
        for k in 'AB': lf = lf-tail(W, V, TAIL[k], [f'Tail{k}{i}' for i in (1, 2, 3, 4)], TJ[k], lf*st((y-285)/22))
        for s, q in LR:
            for P_, C_, r_, top, up, R0 in ((FPATH, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (30, 12), 350, 'Chest', 50), (HPATH, [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (36, 18, 12), 380, 'Hips', 72)):
                m = st((top-z)/120)*st((R0+30-seg(V, [(q*a, b, c) for a, b, c in P_]))/34)*st((q*x+6)/30); m = np.where((z < 200) & (q*x > 0) & ((y < 80) == (up == 'Chest')), 1, m); m = np.minimum(m, lf); add(chain(V, None, C_, B, r_), m); lf = lf-m
        h = st((z-492-np.clip(y+210, -100, 80)*.75)/64)*(y < 0); W['Head'] = lf*h; lf = lf*(1-h)
        for b, s in (('Neck', st((-120-y+(z-490)*.75)/90)), ('Chest', st((20-y)/140)), ('Spine', st((190-y)/140))): W[b] = W.get(b, 0)+lf*s; lf = lf*(1-s)
        W['Hips'] = W.get('Hips', 0)+lf; return W
    if part == 'Nigiri': W['Nigiri'] = one; return W
    if part in ('Box', 'Tie'):
        k = one if part == 'Box' else st((438-z)/14); W['Box'] = k; W['Hips'] = 1-k; return W
    if part in ('EndL', 'EndR'): k = st((690-z)/30); W[part] = k; W['Chest'] = 1-k; return W
    if part == 'Knot': W['Chest'] = one; return W
    def trunk(lf):
        hd = st((z-778+np.clip(y-10, -90, 90)*.30)/46); hd = np.maximum(hd, st((-62-y)/40)*st((z-738)/26));      # 鼻先とあごは、まるごと頭に付ける
        W['Head'] = lf*hd; lf = lf*(1-hd)
        for b, s in (('Neck', st((z-712)/62)), ('Chest', st((z-520)/110)), ('Spine', st((z-385)/110))): W[b] = W.get(b, 0)+lf*s; lf = lf*(1-s)
        W['Hips'] = W.get('Hips', 0)+lf
    if part == 'Rope': trunk(one); return W
    lf = one.copy()
    if part == 'Body': lf = lf-tail(W, V, TANU, ['Tail1', 'Tail2', 'Tail3'], TT, lf*st((y-168)/26)*(z < 360), .14)
    for s, q in LR:
        ax = q*x
        if part == 'Body': m = st((ax-np.interp(z, (400, 520, 580, 640, 700), (176, 160, 146, 118, 104)))/np.interp(z, (400, 520, 640, 700), (8, 16, 52, 60)))*st((735-z)/60)*(z > 345); m = np.where((z < 520) & (ax < 196) & (y > -5), m*st((ax-178)/14), m)
        else: m = st((ax-112)/70)*st((742-z)/50)*.8      # 肩に掛かる布は、腕に少し付いて行く
        m = np.minimum(m, lf); add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None)] if part == 'Body' else [('UpperArm'+s, None)], B, (34, 13)), m); lf = lf-m
    if part == 'Body':
        th = st((330-z)/130); rs = st((x+26)/52)
        for s, m in (('L', rs), ('R', 1-rs)): add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (44, 16)), lf*th*m)
        lf = lf*(1-th)
    trunk(lf)
    if part == 'Scarf': k = st((772-z)/130)*st((y-24)/80); W = {q: v*(1-k) for q, v in W.items()}; W['Cape'] = k      # 背の布は、動くと遅れて揺れる
    return W


# ---------- 動き ----------
def motion(n):
    from mob_motion import step, sin
    pulse = lambda p, a, b, c, d: st((p-a)/(b-a))*(1-st((p-c)/(d-c)))
    if n == 'nekomata':
        def wag(p, k, a, ph=0.): return {'TailA1': (2*sin(k*p, ph), 0, a*.5*sin(k*p, ph)), 'TailA2': (3*sin(k*p, ph-.12), 0, a*.7*sin(k*p, ph-.14)), 'TailA3': (4*sin(k*p, ph-.2), a*.6*sin(k*p, ph-.26), a*.6*sin(k*p, ph-.26)), 'TailB1': (1.5*sin(k*p, ph+.3), 0, a*.5*sin(k*p, ph+.36)), 'TailB2': (3*sin(k*p, ph+.2), 0, a*.7*sin(k*p, ph+.24)), 'TailB3': (4*sin(k*p, ph+.1), 0, a*.9*sin(k*p, ph+.12))}
        def idle(p):
            br = sin(3*p); lk = pulse(p, .28, .33, .52, .58); l2 = pulse(p, .68, .72, .86, .92); return {'move': (2*sin(p, .1), 0, 1.2*br), 'Spine': (.6*br, 0, 0), 'Chest': (-.8*br, 0, 1.2*sin(p)), 'Neck': (-4*lk+4*l2, 0, 12*lk-10*l2), 'Head': (4*lk+5*l2+.7*br, 6*l2, 20*lk-14*l2), **wag(p, 2, 11)}
        def gait(S, duty, up, off, low, bend):
            def f(p):
                q = {}
                for k, o in off.items(): y, z, a = step(p+o, S, duty, up*(1 if k[0] == 'f' else .85), (-4, 28, 44 if k[0] == 'f' else 22)); q[k] = ((-14 if k[1] == 'L' else 14), y-4, z, a)      # 足あとは一本の線に寄る
                b = bend*sin(p, .05); q.update({'move': (4*sin(p, .1), 0, low+4*sin(2*p, .1)+abs(bend)*.9*sin(p, .30)), 'Hips': (1.4*sin(2*p)+b, 3*sin(p, .1), 5*sin(p, .2)), 'Spine': (-b*.9, 0, -5*sin(p, .2)), 'Chest': (1.4*sin(2*p, .3)-b*.7, -4*sin(p, .3), -4*sin(p, .3)), 'Neck': (12+2*sin(2*p, .2)+b*.4, 0, 2*sin(p, .3)), 'Head': (-11-2*sin(2*p, .12)+b*.3, 0, 3*sin(p, .3)), **wag(p, 1, 8)}); return q
            return f
        def sit(p):
            br = sin(3*p); lk = pulse(p, .30, .36, .60, .67); w = pulse(p, .74, .78, .90, .95); return {'move': (0, 6, -196+1.*br), 'Hips': (-46, 0, 0), 'Spine': (8+.6*br, 0, 0), 'Chest': (8-.8*br, 0, 0), 'Neck': (16-4*lk, 0, 9*lk-8*w), 'Head': (13-3*lk+6*w, 9*lk, 15*lk-13*w), 'Kakerap': (0, -20, 4), 'fL': (-10, 62, 0, 0), 'fR': (10, 62, 0, 0), 'bL': (30, -84, -98, -78), 'bR': (-30, -84, -98, -78), 'HPawL': (74, 0, 0), 'HPawR': (74, 0, 0), 'TailA1': (24, 0, 5*sin(2*p)), 'TailA2': (10+4*sin(2*p, .1), 0, 12*sin(2*p, -.1)), 'TailA3': (8, 8*sin(2*p, -.2), 14*sin(2*p, -.2)), 'TailB1': (62, 0, -14), 'TailB2': (14, 0, -26+6*sin(p)), 'TailB3': (6, 0, -30+16*sin(2*p, .2))}
        def joy(p):      # 体をこすりつけ、尾を立てる
            t = np.sin(np.pi*p)**.6; u = sin(p); return {'move': (22*u*t, -12*t, 2*sin(2*p)), 'Hips': (-3*t, 0, 8*u*t), 'Spine': (0, 0, -9*u*t), 'Chest': (2*t, 8*u*t, -8*u*t), 'Neck': (-8*t, 0, 6*u), 'Head': (-14*t, 24*u*t, 8*u), **wag(p, 2, 14), 'TailB1': (-46*t, 0, 0), 'TailB2': (-22*t, 0, 10*u), 'TailA1': (4*t, 0, 6*u)}
        Z = (0, 0, 0); F0 = (0, 0, 0, 0)
        act = dict(move=[(0, Z), (.16, (0, 34, -78)), (.26, (0, 40, -84)), (.42, (0, -150, 118)), (.56, (0, -240, 120)), (.72, (0, -300, -26)), (.90, (0, -300, -8)), (1.1, (0, -300, 0))], air=[(0, 0), (.27, 0), (.33, 1), (.64, 1), (.70, 0), (1.1, 0)], far=[(0, 0), (1.1, 0)],
                   Hips=[(0, Z), (.22, (8, 0, 0)), (.40, (-26, 0, 0)), (.58, (4, 0, 0)), (.72, (16, 0, 0)), (1., Z)], Spine=[(0, Z), (.22, (12, 0, 0)), (.42, (-10, 0, 0)), (.60, (10, 0, 0)), (1., Z)], Chest=[(0, Z), (.22, (10, 0, 0)), (.42, (-12, 0, 0)), (.58, (12, 0, 14)), (.70, (6, 0, -10)), (1., Z)], Neck=[(0, Z), (.2, (-10, 0, 0)), (.44, (14, 0, 0)), (.70, (-8, 0, 0)), (1., Z)], Head=[(0, Z), (.2, (-14, 0, 0)), (.44, (4, 0, 0)), (.62, (12, 0, 0)), (1., Z)],
                   fL=[(0, F0), (.26, (0, -20, 0, 0)), (.42, (6, -120, 90, -50)), (.54, (-26, -140, 96, -58)), (.66, (0, -330, 10, 0)), (.72, (0, -300, 0, 0)), (1.1, (0, -300, 0, 0))], fR=[(0, F0), (.26, (0, -20, 0, 0)), (.42, (-6, -96, 130, -60)), (.54, (30, -150, 40, -20)), (.66, (0, -330, 10, 0)), (.72, (0, -300, 0, 0)), (1.1, (0, -300, 0, 0))],
                   bL=[(0, F0), (.27, (0, 0, 0, 0)), (.40, (0, 96, -30, 60)), (.56, (0, 20, 26, 20)), (.68, (0, -290, 30, 0)), (.76, (0, -300, 0, 0)), (1.1, (0, -300, 0, 0))], bR=[(0, F0), (.27, (0, 0, 0, 0)), (.40, (0, 86, -26, 56)), (.56, (0, 30, 24, 20)), (.70, (0, -290, 30, 0)), (.78, (0, -300, 0, 0)), (1.1, (0, -300, 0, 0))],
                   TailA1=[(0, Z), (.2, (-10, 0, 0)), (.42, (34, 0, 0)), (.7, (-20, 0, 0)), (1., Z)], TailB1=[(0, Z), (.2, (-20, 0, 0)), (.42, (-40, 0, 0)), (.7, (10, 0, 0)), (1., Z)])
        return {'move': (0, 0, -5)}, dict(idle=(6., idle, 0), walk=(.8, gait(200, .62, 40, dict(bL=0., fL=.24, bR=.5, fR=.74), -10, 0), 200/.62/.8), run=(.38, gait(430, .30, 74, dict(bL=0., bR=.09, fL=.48, fR=.60), -26, 17), 430/.30/.38), sit=(6., sit, 0), joy=(2.4, joy, 0), act=(1.1, act))
    # ---- 豆狸：二本足でよちよち歩く ----
    b = {'move': (0, 0, -4), 'air': 0, 'UpperArmL': (0, 2, 0), 'UpperArmR': (0, -2, 0)}
    def wag(p, k, a): return {'Tail1': (0, 0, .5*a*sin(k*p)), 'Tail2': (3*sin(k*p, .1), 0, .8*a*sin(k*p, -.12))}
    def idle(p):
        br = sin(2*p); lk = pulse(p, .26, .31, .48, .54); sn = pulse(p, .64, .68, .84, .88); sf = sn*max(0, np.sin(2*np.pi*14*p)); return {'move': (5*sin(p, .1), 0, 0), 'Hips': (0, 1*sin(p, .1), 1.2*sin(p, .3)), 'Spine': (.8*br, 0, 0), 'Chest': (-1.2*br, -.6*sin(p, .1), 0), 'Neck': (-5*sn, 0, 6*lk), 'Head': (.8*br-7*sn+2.5*sf, 5*lk, 18*lk-9*sn), 'UpperArmL': (1.5*br-4*sn, 0, 0), 'UpperArmR': (1.5*br-4*sn, 0, 0), 'ForearmL': (-6*sn, 0, 0), 'ForearmR': (-6*sn, 0, 0), **wag(p, 2, 8)}
    def gait(S, duty, up, lean, sw, arm):
        def f(p):
            q = {'move': (15*sw*sin(p, .02), 0, -9+7*sin(2*p, .14)), 'Hips': (lean, 5*sw*sin(p, .02), -10*sw*sin(p, .25)), 'Spine': (lean*.4, -2*sw*sin(p), 4*sw*sin(p, .25)), 'Chest': (1.5*sin(2*p, .2), -4*sw*sin(p), 13*sw*sin(p, .25)), 'Neck': (-lean*.5, 0, 0), 'Head': (-lean*.8-2*sin(2*p, .25), 3*sw*sin(p), -6*sw*sin(p, .25)), **wag(p, 1, 14)}
            for s, o in (('L', 0), ('R', .5)): y, z, a = step(p+o, S, duty, up, (-12, 24, 18)); q['f'+s] = ((-14 if s == 'L' else 14), y, z, a)
            a = sin(p, .25); q.update({'UpperArmL': (arm*a, -4, 0), 'UpperArmR': (-arm*a, 4, 0), 'ForearmL': (-8-arm*.5*max(0, -a), 0, 0), 'ForearmR': (-8-arm*.5*max(0, a), 0, 0)}); return q
        return f
    def sit(p):
        br = sin(2*p); lk = pulse(p, .30, .35, .56, .62); n_ = pulse(p, .70, .80, .90, .95); return {'move': (0, 34, -252+.8*br), 'Hips': (-4, 0, 0), 'Spine': (7+.8*br, 0, 0), 'Chest': (5-br, 0, 0), 'Neck': (4+8*n_, 0, 6*lk), 'Head': (2+10*n_+.6*br, 6*lk, 16*lk), 'fL': (34, -112, 6, -58), 'fR': (-34, -112, 6, -58), 'UpperArmL': (-26, 8, 0), 'UpperArmR': (-26, -8, 0), 'ForearmL': (-46, 0, -18), 'ForearmR': (-46, 0, 18), 'Tail1': (66, 0, 4*sin(p)), 'Tail2': (4, 0, 8*sin(2*p, .1))}
    def joy(p):      # 両手を上げて、小さく跳ねる
        h = abs(np.sin(2*np.pi*p)); t = 1.; return {'move': (0, 0, 46*h-12*(1-h)), 'air': st(h*3), 'Hips': (0, 5*sin(p), 0), 'Spine': (-3*h, 0, 0), 'Chest': (-6*h, 0, 8*sin(p)), 'Head': (-9*h, 8*sin(p), 0), 'UpperArmL': (-40-62*h, -20, 0), 'UpperArmR': (-40-62*h, 20, 0), 'ForearmL': (-52+18*h, 0, 0), 'ForearmR': (-52+18*h, 0, 0), 'fL': (0, 0, 0, 16*h), 'fR': (0, 0, 0, 16*h), **wag(p, 2, 22)}
    Z = (0, 0, 0)
    act = dict(move=[(0, Z), (.35, (4, 6, -12)), (.75, (0, 0, -4)), (1.0, (0, -12, -10)), (1.7, (0, -12, -8)), (2.1, Z)], Hips=[(0, Z), (.35, (0, 0, 10)), (.8, (0, 0, 0)), (2.1, Z)], Spine=[(0, Z), (.35, (4, 0, 12)), (.8, (2, 0, 0)), (1.0, (8, 0, 0)), (1.7, (7, 0, 0)), (2.1, Z)], Chest=[(0, Z), (.35, (8, 6, 14)), (.8, (0, 0, 0)), (1.0, (6, 0, 0)), (1.7, (6, 0, 0)), (2.1, Z)], Head=[(0, Z), (.3, (16, 0, 26)), (.55, (16, 0, 26)), (.85, (0, 0, 0)), (1.1, (-14, 0, 0)), (1.7, (-14, 8, 0)), (2.1, Z)],      # 弁当を開け、握り飯を両手で差し出す
               UpperArmL=[(0, Z), (.32, (12, 6, 0)), (.55, (10, 6, 0)), (.95, (-58, 16, 0)), (1.7, (-58, 16, 0)), (2.1, Z)], ForearmL=[(0, Z), (.32, (-24, 0, 0)), (.95, (-34, 0, NZ)), (1.7, (-34, 0, NZ)), (2.1, Z)], UpperArmR=[(0, Z), (.32, (-46, -24, 30)), (.55, (-46, -24, 30)), (.95, (-58, -16, 0)), (1.7, (-58, -16, 0)), (2.1, Z)], ForearmR=[(0, Z), (.32, (-40, 0, 50)), (.55, (-40, 0, 50)), (.95, (-34, 0, -NZ)), (1.7, (-34, 0, -NZ)), (2.1, Z)], Nigirip=[(0, Z), (.33, Z), (.40, (12, -16, 34)), (.467, (6, -58, 62)), (.533, (-8, -96, 84)), (.6, (-32, -138, 110)), (.667, (-66, -188, 152)), (.733, (-104, -226, 206)), (.8, (-146, -244, 250)), (.867, (-190, -252, 278)), (.95, NP), (1.70, NQ), (1.77, (-150, -200, 170)), (1.84, Z), (2.1, Z)], Nigiri=[(0, Z), (.45, Z), (.90, (0, 0, -58)), (1.71, (0, 0, -58)), (1.77, Z), (2.1, Z)], Tail1=[(0, Z), (1., (0, 0, 14)), (1.3, (0, 0, -14)), (1.6, (0, 0, 12)), (2.1, Z)])
    return b, dict(idle=(6., idle, 0), walk=(.74, gait(150, .62, 28, 4, 1., 16), 150/.62/.74), run=(.36, gait(290, .32, 60, 15, .8, 40), 290/.32/.36), sit=(6., sit, 0), joy=(1.2, joy, 0), act=(2.1, act))
