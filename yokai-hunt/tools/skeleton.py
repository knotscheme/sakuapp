"""骨組みの定義。座標は正面図のピクセル（左右 x>0 が本人の左）。"""
import numpy as np


def mk(c, l):
    """c: 中心の骨, l: 左側の骨（右へ写す）"""
    b = dict(c)
    for n, (p, a, t) in l.items():
        for s, sg in (('L', 1), ('R', -1)):
            q = p+s if p in l else p
            b[n+s] = (q, (a[0]*sg, a[1], a[2]), (t[0]*sg, t[1], t[2]))
    return b


ss = lambda x, a, b: np.clip((x-a)/(b-a), 0, 1)**2*(3-2*np.clip((x-a)/(b-a), 0, 1))


def fix_common(V, W, N, wrist, knuck, low):
    i = N.index; x, y, z = V.T; bad = W.sum(1) < 1e-4; W[bad, i('Hips')] = 1
    W /= W.sum(1, keepdims=True)
    legs = [i(n+q) for n in ('UpperArm', 'Forearm', 'Hand', 'Fingers') for q in 'LR']; b = z < low; W[np.ix_(b, legs)] = 0; W[b & (W.sum(1) < 1e-4), i('Hips')] = 1; W /= W.sum(1, keepdims=True)
    # 手は腕の骨だけで動かす
    armz = np.zeros(len(V), bool)
    for s, sg in (('L', 1), ('R', -1)):
        A = [i(n+s) for n in ('UpperArm', 'Forearm', 'Hand')]; hand = (x*sg > wrist[0]) & (z < wrist[1]+6) & (z > low)
        W[hand] = 0; t = ss(wrist[1]-z[hand], -6, 10); W[hand, A[1]] = 1-t; W[hand, A[2]] = t
        f = hand & (z < knuck+8); t = ss(knuck-z[f], -8, 12)*(1 if True else 0); W[f, A[2]] *= 1-t; W[f, i('Fingers'+s)] = t
        armz |= hand
    return W, armz


def fix_oni(V, W, N):
    i = N.index; x, y, z = V.T; W, hand = fix_common(V, W, N, (140, 432), 356, 272)
    th = (np.abs(x) < 172) & (y < -36) & (z < 410) & (z > 325) & hand      # 親指は曲げない
    W[th, i('HandL')] += np.where(x[th] > 0, W[th, i('FingersL')], 0); W[th, i('HandR')] += np.where(x[th] < 0, W[th, i('FingersR')], 0); W[th, i('FingersL')] = W[th, i('FingersR')] = 0
    h = (z > 730) & (y < -60); t = ss(z[h], 735, 775); W[h] *= (1-t)[:, None]; W[h, i('Head')] += t
    # 野良着の裾は腰に半分つける
    k = (z > 310) & (z < 520) & (np.abs(x) < 135) & ~hand; t = ss(z[k], 300, 440)*.85+.15; W[k] *= (1-t)[:, None]; W[k, i('Hips')] += t
    return W


def fix_hero(V, W, N):
    i = N.index; x, y, z = V.T; W, hand = fix_common(V, W, N, (119, 440), 402, 346)
    # 胴の布は前腕に引っ張られない
    f = (np.abs(x) < 112) & (z > 440) & (z < 700)
    for q in 'LR':
        for n in ('Forearm', 'Hand', 'Fingers'): W[f, i('Chest')] += W[f, i(n+q)]; W[f, i(n+q)] = 0
    h = z > 752; t = ss(z[h], 752, 785); W[h] *= (1-t)[:, None]; W[h, i('Head')] += t
    c = (y < -70) & (z > 740) & (z < 868) & (np.abs(x) < 47); W[c] = 0; t = ss(-z[c], -856, -790); W[c, i('Head')] = 1-t; W[c, i('Cloth')] = t
    c2 = c & (z < 800); t = ss(-z[c2], -800, -750); W[c2, i('Cloth')] = 1-t*.9; W[c2, i('Cloth2')] = t*.9; W[c2, i('Head')] = 0
    p = (y > 44) & (z > 715) & (z < 815) & (np.abs(x) < 28); W[p] = 0; t = ss(-z[p], -812, -775); W[p, i('Head')] = 1-t; W[p, i('Hair')] = t
    k = (z > 405) & (z < 500) & (np.abs(x) < 118) & ~hand; t = ss(z[k], 400, 480); W[k] *= (1-t)[:, None]; W[k, i('Hips')] += t
    return W


C = lambda **k: k
EXT = tuple(n+q for n in ('Fingers', 'Fingers2', 'Thumb', 'FTwist', 'FTwA', 'FTwB', 'UTwA', 'UTwB', 'Elbow') for q in 'LR')
SK = {
 'oni': dict(wrist=(140, 432, 272), H=3.5/870, cut=415, fix=fix_oni, noauto=('Root', *EXT), bones=mk(
    C(Root=(None, (0, 0, 0), (0, 0, 60)), Hips=('Root', (0, -2, 480), (0, -2, 560)), Spine=('Hips', (0, -2, 560), (0, 0, 650)), Chest=('Spine', (0, 0, 650), (0, -25, 750)), Neck=('Chest', (0, -25, 750), (0, -95, 790)), Head=('Neck', (0, -95, 790), (0, -125, 870))),
    C(UpperArm=('Chest', (130, 4, 708), (160, 24, 556)), Forearm=('UpperArm', (160, 24, 556), (183, -4, 432)), Hand=('Forearm', (183, -4, 432), (185, -16, 356)), FTwist=('Forearm', (171, 10, 494), (183, -4, 432)), Fingers=('Hand', (185, -16, 356), (168, -22, 290)), Fingers2=('Fingers', (180, -16, 330), (168, -22, 290)), Thumb=('Hand', (170, -30, 400), (160, -40, 370)),
      Thigh=('Hips', (58, -2, 455), (78, -12, 288)), Shin=('Thigh', (78, -12, 288), (90, 6, 58)), Foot=('Shin', (90, 6, 58), (112, -90, 14))))),
 'hero': dict(wrist=(119, 440, 346), H=1.70/905, cut=440, fix=fix_hero, noauto=('Root', *EXT, 'Cloth', 'Cloth2', 'Hair'), bones=mk(
    C(Root=(None, (0, 0, 0), (0, 0, 60)), Hips=('Root', (0, -8, 485), (0, -8, 560)), Spine=('Hips', (0, -8, 560), (0, -4, 640)), Chest=('Spine', (0, -4, 640), (0, 0, 738)), Neck=('Chest', (0, 0, 738), (0, -12, 785)), Head=('Neck', (0, -12, 785), (0, -14, 905)),
      Cloth=('Head', (0, -80, 858), (0, -82, 800)), Cloth2=('Cloth', (0, -82, 800), (0, -86, 742)), Hair=('Head', (0, 42, 812), (-3, 66, 735))),
    C(UpperArm=('Chest', (104, 8, 704), (135, 38, 565)), Forearm=('UpperArm', (135, 38, 565), (148, 30, 440)), Hand=('Forearm', (148, 30, 440), (151, 20, 402)), FTwist=('Forearm', (141, 34, 502), (148, 30, 440)), Fingers=('Hand', (151, 20, 402), (138, 14, 358)), Fingers2=('Fingers', (148, 20, 385), (138, 14, 358)), Thumb=('Hand', (140, 10, 420), (135, 0, 405)),
      Thigh=('Hips', (52, -8, 455), (74, -12, 262)), Shin=('Thigh', (74, -12, 262), (86, 8, 60)), Foot=('Shin', (86, 8, 60), (110, -86, 14))))),
}


def _helpers():
    """腕がつぶれないための補助の骨。上腕のひねり2本、肘の曲げ半分、前腕のひねり2本"""
    for S in SK.values():
        B = S['bones']
        for q in 'LR':
            u, e, h = [np.array(B[n+q][1], float) for n in ('UpperArm', 'Forearm', 'Hand')]; at = lambda a, b, t: tuple(a+(b-a)*t)
            B['UTwA'+q] = ('Chest', tuple(u), at(u, e, .3)); B['UTwB'+q] = ('Chest', tuple(u), at(u, e, .6)); B['Elbow'+q] = ('UpperArm'+q, tuple(e), at(e, h, .2))
            B['FTwA'+q] = ('Forearm'+q, at(e, h, .3), at(e, h, .5)); B['FTwB'+q] = ('Forearm'+q, at(e, h, .55), at(e, h, .75))


HK = dict(F=(0, -78), B=(0, 62), O=(50, -8), I=(-46, -8))      # 袴の布：前・後・外・内


def _hakama():
    """袴の布が、脚から遅れて揺れるための骨。片脚に4本"""
    S = SK['hero']; S['noauto'] = (*S['noauto'], *(f'Hk{n}{q}' for n in HK for q in 'LR'))
    for q, m in (('L', 1), ('R', -1)):
        for n, (x, y) in HK.items(): S['bones'][f'Hk{n}{q}'] = ('Thigh'+q, ((66+x*.9)*m, y, 345), ((68+x)*m, y, 300))


def _hands():
    """指の骨の位置を、彫った手に合わせる"""
    import hand
    for who, S in SK.items():
        B = S['bones']; d = hand.dims(who); M, c = hand.rest(who, B); S['hand'] = (M, c, d); at = lambda p: c+M @ np.array(p, float); K, Q, T = [[*d[n], 0.] for n in 'KQT']
        for n, p, a, b in (('Fingers', 'Hand', K, Q), ('Fingers2', 'Fingers', Q, T), ('Thumb', 'Hand', d['th'][0]*.4+d['th'][1]*.6, d['th'][3])):
            for q, m in (('L', 1), ('R', -1)): B[n+q] = (p+q, tuple(at(a)*[m, 1, 1]), tuple(at(b)*[m, 1, 1]))


_helpers(); _hakama(); _hands()
