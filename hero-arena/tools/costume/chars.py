"""11体の デザイン（選択画面の 絵 art/ch_*.png に あわせる）。右手・右足だけ つくる（左は うらがえし）"""
from kit import *


def lerp(a, b, t): return tuple(x + (y - x) * max(0, min(1, t)) for x, y in zip(a, b))


def torso(K, col, kind='skin', w=1, d=1, fat=0, tris=1800, pec=1):
    P = CHEST
    K.loft(P, [(-.86, .5 * w, .36 * d), (-.62, .62 * w, .42 * d + fat * .5, 0, -fat * .3), (-.2, .7 * w, .45 * d + fat, 0, -fat * .5), (.25, .88 * w, .5 * d + fat * .5, 0, -fat * .2), (.6, .98 * w, .5 * d), (.86, .72 * w, .4 * d), (1.02, .34 * w, .32 * d), (1.16, .27, .28)], col, kind)
    for x in (1, -1):
        K.ball(P, (x * .4 * w, .5, -.33 * d), (.45 * w, .3, .27 * pec), col, kind, rot=(0, 0, x * -8))
        K.ball(P, (x * .74 * w, .18, .06), (.27 * w, .58, .38), col, kind, rot=(0, 0, x * -14))
        K.ball(P, (x * .46 * w, .92, .1), (.4 * w, .2, .28), col, kind, rot=(0, 0, x * -24))
        K.ball(P, (x * .4 * w, .45, .36 * d), (.4 * w, .45, .2), col, kind); K.ball(P, (x * 1.0, .66, 0), (.3, .24, .3), col, kind)
        if not fat:
            for y in (.1, -.18, -.46): K.ball(P, (x * .17, y, -.43 * d), (.17, .135, .1), col, kind)
            for y in (0, -.26): K.ball(P, (x * .46, y - .05, -.34 * d), (.17, .15, .12), col, kind, rot=(0, 0, x * 25))
    K.fuse(P, tris, .04)


def hips(K, col, kind='skin', w=1, tris=520, fat=0):
    K.loft(HIP, [(-1.3, .22 * w, .28), (-1.16, .52 * w, .38), (-.92, .68 * w, .45 + fat * .4), (-.68, .62 * w, .42 + fat * .5, 0, -fat * .3), (-.46, .52 * w, .37)], col, kind)
    for x in (1, -1): K.ball(HIP, (x * .32, -.98, .22), (.32, .28, .28), col, kind)
    K.fuse(HIP, tris, .04)


def arm(K, col, kind='skin', b=1, fb=1, tris=620, cx=1.46):
    K.loft(UA, [(.98, .12, .12, cx - .12, 0), (.86, .3 * b, .3 * b, cx - .08, 0), (.55, .4 * b, .4 * b, cx - .02, 0), (.2, .34 * b, .35 * b, cx + .02, 0), (-.08, .27 * b, .27 * b, 1.5, 0), (-.2, .2 * b, .2 * b, 1.5, 0)], col, kind)
    K.ball(UA, (cx + .06, .62, 0), (.4 * b, .36, .44 * b), col, kind); K.ball(UA, (1.47, .24, -.17 * b), (.25 * b, .3, .23 * b), col, kind); K.ball(UA, (1.54, .26, .17 * b), (.24 * b, .34, .22 * b), col, kind)
    K.fuse(UA, tris, .035)
    K.loft(LA, [(.16, .18 * fb, .18 * fb, 1.5, 0), (.05, .28 * fb, .28 * fb, 1.5, 0), (-.18, .34 * fb, .36 * fb, 1.5, 0), (-.5, .27 * fb, .28 * fb, 1.5, 0), (-.74, .21 * fb, .23 * fb, 1.5, 0), (-.84, .18 * fb, .2 * fb, 1.5, 0)], col, kind)
    K.ball(LA, (1.6, -.14, -.12), (.24 * fb, .32, .22 * fb), col, kind); K.fuse(LA, tris, .035)


def fist(K, col, kind='skin', s=1, tris=900, fuse=True):
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s); q = lambda *a: tuple(t * s for t in a)
    K.box(HAND, o(.03, -.16, 0), q(.46, .42, .62), col, kind, bevel=.09 * s)
    for i, z in enumerate((-.24, -.08, .08, .24)):
        L = (.3, .34, .32, .27)[i]
        K.box(HAND, o(.06, -.4, z), q(.36, .2, .15), col, kind, bevel=.055 * s); K.box(HAND, o(-.14, -.36, z), q(.2, L, .145), col, kind, bevel=.05 * s)
    K.box(HAND, o(-.12, -.18, -.32), q(.2, .36, .17), col, kind, rot=(18, 0, -18), bevel=.06 * s)
    if fuse: K.fuse(HAND, tris, .026 * s, 2)


def clawhand(K, col, kind, ccol, neon=False, ln=.5, s=1, tris=1000):
    K.box(HAND, (1.5, -.94, 0), (.36 * s, .34, .5 * s), col, kind, bevel=.1); C = []
    for i, z in enumerate((-.2, -.07, .07, .2)):
        a, b, c = V((1.52, -1.04, z * s)), V((1.6, -1.26, z * 1.7 * s)), V((1.52, -1.45, z * 2.1 * s)); K.tube(HAND, [a, b, c], [.095 * s, .09 * s, .07 * s], col, kind); C.append((c, V((1.34, -1.45 - ln, z * 2.5 * s)), V((.1, -.02, 0))))
    a, b, c = V((1.42, -.92, -.24)), V((1.32, -1.08, -.4)), V((1.24, -1.24, -.42)); K.tube(HAND, [a, b, c], [.1 * s, .09 * s, .07 * s], col, kind); C.append((c, V((1.06, -1.24 - ln * .6, -.42)), V((.06, 0, 0))))
    K.fuse(HAND, tris, .026, 1)
    for a, t, m in C: K.horn(HAND, a, t, .062 * s, ccol, 'metal', bend=m, n=4, seg=5, neon=neon)


def leg(K, col, kind='skin', b=1, cb=1, tris=620):
    K.loft(UL, [(-.8, .2, .2, .47, 0), (-.95, .38 * b, .4 * b, .47, 0), (-1.25, .41 * b, .44 * b, .49, 0), (-1.65, .32 * b, .34 * b, .5, 0), (-1.88, .27 * b, .28 * b, .5, 0), (-2.0, .2 * b, .2 * b, .5, 0)], col, kind)
    K.ball(UL, (.58, -1.3, -.16 * b), (.25 * b, .48, .3 * b), col, kind); K.ball(UL, (.4, -1.35, -.14 * b), (.22 * b, .44, .28 * b), col, kind); K.fuse(UL, tris, .038)
    K.loft(LL, [(-1.72, .2 * cb, .2 * cb, .5, 0), (-1.86, .27 * cb, .28 * cb, .5, 0), (-2.15, .31 * cb, .33 * cb, .5, .04), (-2.55, .22 * cb, .24 * cb, .5, .03), (-2.82, .19 * cb, .21 * cb, .5, .02), (-2.9, .16 * cb, .17 * cb, .5, .02)], col, kind)
    K.ball(LL, (.5, -2.14, .16 * cb), (.25 * cb, .34, .2 * cb), col, kind); K.ball(LL, (.5, -1.88, -.18 * cb), (.17 * cb, .16, .14), col, kind); K.fuse(LL, tris, .035)


def shoe(K, col, kind='skin', s=1, sole=None, tris=420):
    K.ball(FOOT, (.5, -2.85, -.2), (.26 * s, .16, .44 * s), col, kind); K.ball(FOOT, (.5, -2.77, .08), (.23 * s, .22, .25 * s), col, kind); K.box(FOOT, (.5, -2.92, -.14), (.46 * s, .16, .84 * s), col, kind, bevel=.06); K.fuse(FOOT, tris, .035, 2)
    if sole: K.box(FOOT, (.5, -2.955, -.14), (.52 * s, .09, .92 * s), sole, 'metal', bevel=.03)


def skull(K, col, kind='skin', r=(.45, .54, .5), tris=1100, fuse=True, chin=1):
    K.ball(HEAD, (0, 1.66, .02), r, col, kind, u=20, v=14); K.ball(HEAD, (0, 1.36, -.12 * chin), (r[0] * .7, .3, r[2] * .72), col, kind); K.loft(HEAD, [(.96, .24, .25), (1.3, .25, .27)], col, kind)
    if fuse: K.fuse(HEAD, tris, .035)


def eyes(K, x, y, z, r, tilt, w=.05):
    for s in (1, -1): K.horn(HEAD, (s * (x - r), y - r * tilt, z), (s * (x + r), y + r * tilt, z + .1), w, (1, 1, 1), neon=True, n=4, seg=6, bend=(0, -.02, -.02))


def flame(K, part, at, d, ln, r, cols, bend=(0, 0, 0)):
    """ほのおの 舌（ねもと 黄 → さき 赤）"""
    a = V(at); D = V(d).normalized(); f = lambda c, n: lerp(cols[0], cols[1], (c - a).dot(D) / ln * 1.25) if (c - a).dot(D) / ln < .75 else lerp(cols[1], cols[2], ((c - a).dot(D) / ln - .75) * 4)
    b = V(bend); up = D.cross(V((1, 0, 0))); up = up.normalized() if up.length > .1 else V((0, 0, 1)); P, R = [], []
    for i in range(10): t = i / 9; P.append(a + D * ln * (t * 1.08 - .06) + b * 4 * t * (1 - t) + up * math.sin(t * 6) * ln * .15 * t); R.append(r * (.95 + .9 * t) * (1 - t) ** 1.25 * 1.15)
    K.tube(part, P, R, f, 'flame', seg=8)


def orbit(K, i, c, c2, ringc=None, r=.3):
    P = f'Planet{i}'; K.ball(P, (0, 0, 0), r, lambda p, n: c if math.sin(p.y * 26 + p.x * 3) > -.2 else c2, 'skin', u=16, v=12)
    if ringc: K.ring(P, (0, 0, 0), r * 1.75, r * .28, ringc, 'metal', rot=(20, 0, 24), ry=.18, seg=22)


# ============================================================ ビースト
def beast(K):
    F, G, D = rgb('343a48'), rgb('4a5163'), rgb('191c25')
    f = lambda c, n: lerp(F, G, n.y * .5 + .3); torso(K, f, 'fur', 1.06); hips(K, f, 'fur'); arm(K, f, 'fur', 1.04, 1.16); leg(K, f, 'fur', 1.08, .95)
    clawhand(K, D, 'fur', rgb('b8fbff'), neon=True, ln=.62, s=1.12)
    # あたま
    K.ball(HEAD, (0, 1.68, .06), (.45, .42, .46), F, 'fur', u=20, v=14); K.ball(HEAD, (0, 1.52, -.42), (.24, .2, .36), F, 'fur'); K.ball(HEAD, (0, 1.6, -.5), (.15, .14, .32), F, 'fur'); K.loft(HEAD, [(.94, .34, .34, 0, .06), (1.35, .34, .36, 0, .06)], F, 'fur')
    for x in (1, -1):
        K.ball(HEAD, (x * .26, 1.47, -.12), (.2, .24, .28), F, 'fur'); K.ball(HEAD, (x * .19, 1.8, -.33), (.17, .07, .12), F, 'fur', rot=(0, 0, x * 22))
    K.fuse(HEAD, 1300, .032, 2)
    K.ball(HEAD, (0, 1.29, -.36), (.16, .07, .3), F, 'fur', rot=(14, 0, 0)); K.ball(HEAD, (0, 1.36, -.36), (.15, .05, .3), rgb('6b1f2a')); K.ball(HEAD, (0, 1.63, -.8), (.085, .065, .06), rgb('07080b'))
    for x in (1, -1):
        for i in range(3): K.horn(HEAD, (x * (.15 - i * .01), 1.43, -.66 + i * .14), (x * .145, 1.3 - (i == 0) * .06, -.67 + i * .14), .04, rgb('f4f1e4'), 'metal', seg=5, n=2)
        for i in range(2): K.horn(HEAD, (x * .11, 1.31, -.58 + i * .16), (x * .12, 1.43, -.59 + i * .16), .035, rgb('f4f1e4'), 'metal', seg=5, n=2)
        M = Matrix.Translation((x * .3, 1.95, .1)) @ Euler((.12, x * -.35, x * -.22)).to_matrix().to_4x4()
        K.slab(HEAD, [(-.19, -.06), (.19, -.06), (.13, .3), (0, .66), (-.12, .3)], .13, F, 'fur', M, bevel=.045); K.slab(HEAD, [(-.1, 0), (.1, 0), (.07, .27), (0, .5), (-.07, .27)], .15, rgb('1a4f66'), 'skin', M, bevel=.02)
        for a in range(4): K.horn(HEAD, (x * .36, 1.62 - a * .13, -.02 + a * .05), (x * (.74 - a * .05), 1.5 - a * .19, .26 + a * .05), .13, F, 'fur', seg=4, n=3, bend=(0, .04, 0))
    eyes(K, .2, 1.68, -.44, .115, .42, .05)
    # たてがみ・しっぽ
    for i in range(22):
        a = math.radians(10 + 160 * (i % 11) / 10); q = i // 11; b = V((math.cos(a) * (.6 - q * .12), .98 - q * .22 + .06 * math.sin(a), .05 + math.sin(a) * .34)); K.horn(CHEST, b, b + V((math.cos(a) * .42, -.1 - q * .12, .2 + math.sin(a) * .45)), .15, G if q else F, 'fur', seg=4, n=3, bend=(0, .07, 0))
    for i in range(5): K.horn(CHEST, (0, .75 - i * .28, .42), (0, .72 - i * .3, .86), .13, F, 'fur', seg=4, n=2)
    T = [(0, -.8, .36), (0, -.86, .8), (0, -.62, 1.25), (0, -.1, 1.55), (0, .5, 1.62), (0, 1.1, 1.42), (0, 1.6, 1.0)]
    K.tube(HIP, T[:6], [.12, .19, .27, .32, .31, .16], F, 'fur', seg=10)
    for i in range(15):
        t = i / 15 * 4 + .6; j = int(t); p = V(T[j]).lerp(V(T[j + 1]), t - j); d = (V(T[j + 1]) - V(T[j])).normalized(); s = V((math.cos(i * 2.4), 0, 0)) + d.cross(V((1, 0, 0))) * math.sin(i * 2.4); K.horn(HIP, p + s * .15, p + s * .42 + d * .5, .15, G if i % 2 else F, 'fur', seg=4, n=3)
    for i in range(7): s = V((math.cos(i * .9) * .16, 0, math.sin(i * .9) * .1)); K.horn(HIP, V(T[5]) + s, V(T[6]) + s * 1.3 + V((0, (i % 3) * .14, (i % 2) * .12)), .16, (1, 1, 1), neon=True, seg=5, n=4, bend=(0, .05, .1))
    # 光る しま
    for x in (1, -1):
        for y, l in ((.42, .5), (.18, .42), (-.08, .34)): K.vein(CHEST, [(x * .95, y + .16, -.2), (x * .72, y + .02, -.6), (x * (.72 - l), y - .12, -.7)], .045, 1)
        K.vein(HIP, [(x * .7, -.75, -.1), (x * .5, -.9, -.5), (x * .25, -.95, -.6)], .035, 1)
    for y in (.72, .48, .2): K.vein(UA, [(1.35, y + .1, -.5), (1.9, y, -.3), (1.95, y - .1, .25)], .05, 1)
    for y in (-.02, -.24, -.46): K.vein(LA, [(1.2, y + .04, -.4), (1.75, y, -.32), (1.95, y - .1, .2)], .045, 1)
    for y in (-1.12, -1.36, -1.6): K.vein(UL, [(.55, y + .08, -.6), (.95, y, -.2), (.95, y - .08, .25)], .045, 1)
    for y in (-2.05, -2.3): K.vein(LL, [(.5, y + .06, -.5), (.85, y, -.1), (.8, y - .08, .3)], .04, 1)
    for i in range(3): K.horn(LA, (1.52, .06 - i * .16, .26), (1.56, .16 - i * .2, .72), .12, F, 'fur', seg=4, n=2)
    for i in range(3): K.horn(LL, (.5, -1.95 - i * .18, .22), (.5, -1.9 - i * .22, .6), .1, F, 'fur', seg=4, n=2)
    shoe(K, D, 'fur', 1.06)
    for z in (-.16, 0, .16): K.ball(FOOT, (.5 + z, -2.9, -.6), (.1, .1, .15), D, 'fur'); K.horn(FOOT, (.5 + z, -2.9, -.7), (.5 + z * 1.15, -2.98, -.94), .05, rgb('b8fbff'), 'metal', n=2, seg=5)


# ============================================================ フレイム
def flame_(K):
    B, C = rgb('2a201d'), rgb('57281a'); FL = (rgb('ffd62e'), rgb('ff7412'), rgb('d41c08'))
    f = lambda c, n: lerp(B, rgb('46302a'), n.y * .4 + .2); torso(K, f, 'suit'); hips(K, f, 'suit'); leg(K, lambda c, n: lerp(C, B, (c.y + 2.9) * 1.1) if c.y < -1.7 else B, 'suit'); shoe(K, C, 'suit', sole=rgb('ff7a1a')); hot = lambda c, n: lerp(rgb('8c2a12'), B, (c.y + .8) * 1.4)
    arm(K, lambda c, n: hot(c, n) if c.y < 0 else B, 'suit', 1, 1.08); fist(K, lambda c, n: lerp(rgb('d8481a'), rgb('6e2010'), (c.y + 1.3) * 2), 'suit', 1.12)
    K.ball(HEAD, (0, 1.64, .04), (.46, .53, .52), B, 'metal', u=20, v=14); K.loft(HEAD, [(.96, .24, .25), (1.3, .26, .3)], B, 'suit'); K.fuse(HEAD, 900, .035)
    K.slab(HEAD, [(-.3, .24), (0, .1), (.3, .24), (.27, -.12), (.12, -.44), (0, -.5), (-.12, -.44), (-.27, -.12)], .2, rgb('5a2618'), 'metal', Matrix.Translation((0, 1.6, -.44)) @ Euler((.1, 0, 0)).to_matrix().to_4x4(), bevel=.05)
    K.slab(HEAD, [(-.07, .2), (.07, .2), (.05, -.4), (-.05, -.4)], .12, rgb('201512'), 'metal', Matrix.Translation((0, 1.58, -.53)), bevel=.03)
    K.slab(HEAD, [(-.34, -.05), (0, -.17), (.34, -.05), (.4, .14), (0, .02), (-.4, .14)], .1, B, 'metal', Matrix.Translation((0, 1.84, -.46)), bevel=.03)
    for x in (1, -1):
        K.horn(HEAD, (x * .38, 1.78, -.04), (x * .52, 2.42, .5), .17, B, 'metal', bend=(x * .1, .02, .06), n=6, seg=6); K.horn(HEAD, (x * .42, 1.62, .05), (x * .62, 1.86, .62), .12, B, 'metal', n=4, seg=5)
    eyes(K, .19, 1.68, -.56, .13, .4, .05)
    for i, (x, y, z, l) in enumerate([(0, 2.1, .05, .95), (.15, 2.05, .2, .75), (-.16, 2.02, .22, .8), (0, 1.9, .42, .8), (.2, 1.75, .45, .55), (-.2, 1.72, .46, .6)]): flame(K, HEAD, (x, y, z), (x * .6, .9, .75), l, .19, FL, (x * .3, .12, -.05))
    v = lambda p, *q, r=.032: K.vein(p, q, r, 1)
    for x in (1, -1):
        v(CHEST, (x * .04, .72, -.6), (x * .5, .8, -.5), (x * .85, .55, -.45)); v(CHEST, (x * .05, .26, -.7), (x * .45, .18, -.7), (x * .8, .32, -.4)); v(CHEST, (x * .33, .1, -.6), (x * .3, -.3, -.6), (x * .4, -.7, -.4)); v(CHEST, (x * .2, .85, .4), (x * .5, .3, .6), (x * .3, -.4, .5)); v(HIP, (x * .62, -.6, -.2), (x * .4, -.95, -.5), (x * .1, -1.15, -.4))
    v(CHEST, (0, .75, -.6), (0, .1, -.6), (0, -.75, -.5)); v(UA, (1.6, .95, -.2), (1.7, .5, -.45), (1.4, .1, -.4)); v(UA, (1.9, .6, .1), (1.85, .2, .2), (1.6, -.1, .3)); v(LA, (1.3, .02, -.35), (1.7, -.3, -.4), (1.5, -.7, -.3), r=.04); v(LA, (1.85, 0, .05), (1.8, -.4, .1), (1.7, -.7, .05), r=.04)
    v(UL, (.75, -1.0, -.4), (.5, -1.4, -.5), (.65, -1.85, -.3)); v(UL, (.95, -1.1, .1), (.9, -1.5, .1), (.75, -1.85, .1)); v(LL, (.4, -1.85, -.35), (.65, -2.2, -.35), (.45, -2.75, -.3), r=.038); v(LL, (.85, -2, .1), (.75, -2.5, .15), r=.038)
    for i in range(7):
        a = i * .9; flame(K, LA, (1.5 + math.cos(a) * .24, -.58 + (i % 3) * .16, math.sin(a) * .24), (math.cos(a) * .55, .9, math.sin(a) * .5 + .25), .62 + (i % 3) * .16, .14, FL, (math.cos(a) * .1, 0, math.sin(a) * .1))
    for i in range(5): a = i * 1.26 + .4; flame(K, LL, (.5 + math.cos(a) * .17, -2.62 + (i % 2) * .14, math.sin(a) * .17), (math.cos(a) * .4, .9, .5 + math.sin(a) * .3), .55 + (i % 2) * .15, .12, FL, (0, 0, .08))
    for i in range(3): flame(K, UA, (1.55 + (i - 1) * .16, .82, .1), ((i - 1) * .4 + .25, .9, .5), .62 + (i == 1) * .2, .15, FL)
    for x in (1, -1): flame(K, CHEST, (x * .3, .85, .38), (x * .3, .8, .8), .7, .17, FL)


# ============================================================ マグネット
def magnet(K):
    M, L, D = rgb('5b6370'), rgb('98a2b0'), rgb('2a2e36'); R, B = rgb('d8202c'), rgb('1f5fd8'); W = rgb('eef2f6')
    torso(K, D, 'suit', 1.05, tris=700); hips(K, D, 'suit', tris=300); arm(K, D, 'suit', 1.05, 1.05, tris=260); leg(K, D, 'suit', 1.05, 1.05, tris=260)
    K.loft(CHEST, [(-.1, .78, .56), (.25, .98, .64), (.65, 1.06, .62), (.92, .72, .46)], M, 'metal', seg=16, arc=(8, 172), th=.1, bevel=.03); K.loft(CHEST, [(-.1, .76, .52), (.3, .96, .58), (.7, 1.02, .56), (.95, .66, .42)], M, 'metal', seg=14, arc=(192, 348), th=.1, bevel=.03)
    for i, y in enumerate((-.3, -.52, -.74)): K.loft(CHEST, [(y - .1, .66 - i * .03, .5), (y + .08, .7 - i * .03, .53)], L if i == 1 else M, 'metal', seg=16, arc=(15, 165), th=.08, bevel=.025, sub=1); K.loft(CHEST, [(y - .1, .66 - i * .03, .46), (y + .08, .7 - i * .03, .48)], M, 'metal', seg=12, arc=(200, 340), th=.08, bevel=.025, sub=1)
    K.ring(CHEST, (0, .4, -.72), .22, .05, L, rot=(90, 0, 0)); K.ball(CHEST, (0, .4, -.7), (.18, .18, .06), 1, neon=True)
    # U字 磁石の かた
    for x, c in ((1, R), (-1, B)):
        Mx = Matrix.Translation((x * .74, 1.0, 0)) @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4() @ Euler((0, 0, 0)).to_matrix().to_4x4()
        n = 12; out = [(math.cos(math.pi * i / n) * .7, math.sin(math.pi * i / n) * .44) for i in range(n + 1)]; inn = [(math.cos(math.pi * i / n) * .42, math.sin(math.pi * i / n) * .2) for i in range(n, -1, -1)]
        K.slab(CHEST, out + [(-.7, -.22), (-.42, -.22)] + inn + [(.42, -.22), (.7, -.22)], .44, c, 'metal', Mx, bevel=.05)
        for z in (.56, -.56): K.box(CHEST, (x * .74, .67, z), (.46, .24, .3), W, 'metal', bevel=.035)
        for z in (.5, -.5): K.ball(CHEST, (x * .74, 1.27 - .02, z * .62), (.07, .06, .07), L, 'metal', u=8, v=6)
    # ヘルメット
    K.ball(HEAD, (0, 1.66, 0), (.5, .56, .54), rgb('434a56'), 'metal', u=24, v=16); K.loft(HEAD, [(.96, .28, .28), (1.3, .34, .36)], D, 'metal'); K.loft(HEAD, [(1.12, .3, .36), (1.3, .42, .47), (1.52, .5, .53)], M, 'metal', seg=16, arc=(-20, 200), th=.06, bevel=.02)
    K.slab(HEAD, [(-.42, .02), (0, -.08), (.42, .02), (.42, .17), (0, .09), (-.42, .17)], .16, rgb('101216'), 'metal', Matrix.Translation((0, 1.64, -.47)), bevel=.03); K.box(HEAD, (0, 1.36, -.52), (.16, .3, .12), D, 'metal', bevel=.03)
    for x in (1, -1): K.box(HEAD, (x * .2, 1.67, -.555), (.3, .06, .05), 1, rot=(0, x * -14, x * 11), bevel=.015, seg=1, neon=True); K.ball(HEAD, (x * .5, 1.6, 0), (.07, .16, .16), L, 'metal')
    K.box(HIP, (0, -.62, 0), (1.34, .16, .98), D, bevel=.05); K.box(HIP, (0, -.62, -.5), (.34, .22, .1), L, bevel=.03); K.slab(HIP, [(-.26, 0), (.26, 0), (.16, -.42), (0, -.52), (-.16, -.42)], .1, M, 'metal', Matrix.Translation((0, -.74, -.45)), bevel=.03)
    for x in (1, -1): K.slab(HIP, [(-.24, 0), (.24, 0), (.2, -.4), (-.2, -.4)], .1, M, 'metal', Matrix.Translation((x * .7, -.72, 0)) @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4(), bevel=.03)
    K.loft(UA, [(1.05, .2, .2, 1.44, 0), (.88, .48, .5, 1.47, 0), (.54, .59, .59, 1.5, 0), (.3, .56, .56, 1.52, 0)], M, 'metal', seg=16, bevel=.02, sub=2); K.ring(UA, (1.51, .32, 0), .47, .05, L); K.loft(UA, [(-.02, .33, .33, 1.5, 0), (.2, .38, .38, 1.5, 0)], M, 'metal', seg=14)
    # 大きな こて
    K.loft(LA, [(.08, .3, .3, 1.5, 0), (-.06, .46, .46, 1.5, 0, 2.6), (-.42, .54, .54, 1.5, 0, 3), (-.72, .5, .5, 1.5, 0, 3), (-.78, .38, .38, 1.5, 0, 3)], M, 'metal', seg=20, sub=2, bevel=.02)
    for y in (-.2, -.5): K.ring(LA, (1.5, y, 0), .55, .045, 1, neon=True, seg=22, rs=5)
    K.box(LA, (2.02, -.34, 0), (.14, .5, .44), L, bevel=.04)
    fist(K, L, 'metal', 1.42, fuse=False)
    for z in (-.34, -.11, .11, .34): K.box(HAND, (1.6, -1.5, z), (.34, .12, .19), M, bevel=.035)
    K.loft(UL, [(-1.0, .46, .48, .5, 0), (-1.3, .47, .5, .5, 0), (-1.62, .4, .42, .5, 0)], M, 'metal', seg=16, arc=(-60, 200), th=.05, bevel=.02)
    K.loft(LL, [(-1.98, .36, .38, .5, 0), (-2.2, .42, .44, .5, .02), (-2.6, .38, .4, .5, 0), (-2.82, .4, .44, .5, 0)], M, 'metal', seg=16, bevel=.02); K.box(LL, (.5, -1.84, -.32), (.36, .36, .16), L, bevel=.06); K.box(LL, (.5, -2.35, -.44), (.14, .56, .08), D, bevel=.02)
    K.box(FOOT, (.5, -2.87, -.14), (.66, .24, .98), M, bevel=.07, taper=.86); K.box(FOOT, (.5, -2.88, -.52), (.6, .2, .3), L, bevel=.06); K.box(FOOT, (.5, -2.965, -.14), (.7, .07, 1.04), D, bevel=.02)


# ============================================================ プラント
def plant(K):
    W, D, G, H = rgb('8a6238'), rgb('553a20'), rgb('3f9a3a'), rgb('7ed957'); f = lambda c, n: lerp(D, W, n.y * .35 + .6 - .3 * abs(math.sin(c.x * 9 + c.y * 2)))
    torso(K, f, 'wood', .98); hips(K, f, 'wood'); arm(K, f, 'wood', .98, 1.12); leg(K, f, 'wood', 1, 1.05); clawhand(K, D, 'wood', rgb('d8c79a'), ln=.26, s=1.15)
    skull(K, f, 'wood', (.42, .54, .48), 1000); K.slab(HEAD, [(-.35, .12), (0, -.02), (.35, .12), (.3, .24), (0, .14), (-.3, .24)], .16, W, 'wood', Matrix.Translation((0, 1.72, -.42)), bevel=.05); K.box(HEAD, (0, 1.56, -.47), (.12, .3, .14), W, 'wood', bevel=.05)
    for x in (1, -1): K.box(HEAD, (x * .24, 1.46, -.36), (.18, .16, .16), W, 'wood', rot=(0, x * -25, x * 20), bevel=.06)
    K.box(HEAD, (0, 1.3, -.44), (.26, .035, .06), 1, bevel=.01, seg=1, neon=True); eyes(K, .18, 1.66, -.47, .1, .34, .055)
    # えだと はっぱの かみ
    def leaf(p, at, d, ln, w, c, roll=0):
        d = V(d).normalized(); x = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); z = x.cross(d); M = Matrix.Translation(V(at)) @ Matrix((x, d, z)).transposed().to_4x4() @ Matrix.Rotation(roll, 4, 'Y')
        K.slab(p, [(-.03, 0), (.03, 0), (w * .5, ln * .35), (w * .42, ln * .65), (0, ln), (-w * .42, ln * .65), (-w * .5, ln * .35)], .05, lambda c_, n: lerp(c, H, .35 * (n.z > .5)), 'leaf', M, bevel=.015, seg=1)
    for i in range(20):
        a = i * 2.4; r = .1 + .34 * (i / 20) ** .7; b = V((math.cos(a) * r, 2.12 - r * r * .9, .05 + math.sin(a) * r)); d = V((math.cos(a) * r * 2.2, 1.1 - r, math.sin(a) * r * 2 + .35)); leaf(HEAD, b, d, .5 + (i % 4) * .11, .25, [G, rgb('2c7a34'), H][i % 3], i)
    for x in (1, -1): K.tube(HEAD, [(x * .3, 1.95, .1), (x * .5, 2.25, .2), (x * .48, 2.5, .3), (x * .62, 2.72, .34)], [.08, .06, .045, .015], D, 'wood'); K.tube(HEAD, [(x * .5, 2.25, .2), (x * .72, 2.42, .16)], [.045, .012], D, 'wood')
    # むねの ひび・ツタ
    v = lambda p, *q, r=.035: K.vein(p, q, r, 1)
    v(CHEST, (.02, .8, -.6), (-.06, .4, -.6), (.06, 0, -.6), (-.03, -.4, -.6), (.03, -.8, -.5), r=.05)
    for x in (1, -1): v(CHEST, (x * .02, .5, -.6), (x * .4, .62, -.6), (x * .8, .8, -.4)); v(CHEST, (x * .04, .1, -.6), (x * .4, .02, -.6), (x * .75, .2, -.3)); v(CHEST, (0, -.3, -.6), (x * .3, -.4, -.5), (x * .6, -.3, -.3)); v(CHEST, (x * .2, .8, .5), (x * .4, .2, .6), (x * .2, -.4, .5))
    v(UA, (1.4, .9, -.3), (1.75, .5, -.4), (1.5, 0, -.4)); v(LA, (1.4, .05, -.35), (1.75, -.3, -.3), (1.5, -.7, -.3)); v(UL, (.55, -1, -.5), (.8, -1.4, -.35), (.55, -1.85, -.3)); v(LL, (.6, -1.9, -.3), (.4, -2.3, -.35), (.6, -2.75, -.25))
    def wrap(p, cx, y0, y1, r, turns, th=.055, ph=0):
        P = [(cx + math.cos(ph + t * turns * 6.283 / 24) * r(t / 24), y0 + (y1 - y0) * t / 24, math.sin(ph + t * turns * 6.283 / 24) * r(t / 24)) for t in range(25)]; K.tube(p, P, [th * (.5 + min(1, i / 4, (24 - i) / 4) * .5) for i in range(25)], G, 'leaf', seg=5)
        for i in range(3, 24, 4): q = V(P[i]); d = V((q.x - cx, 0, q.z)).normalized(); K.horn(p, q, q + d * .17 + V((0, .06, 0)), .04, rgb('b23a56'), n=2, seg=4)
        for i in (6, 17): q = V(P[i]); d = V((q.x - cx, .25, q.z)); leaf(p, q, d, .32, .2, H, i)
    wrap(LA, 1.5, .02, -.78, lambda t: .4 - .1 * t, 2.2); wrap(UA, 1.48, .72, -.05, lambda t: .47 - .12 * t, 1.6, ph=1); wrap(LL, .5, -1.95, -2.8, lambda t: .37 - .1 * t, 2, ph=2); K.tube(CHEST, [(-.95, .85, -.3), (-.5, .55, -.68), (0, .2, -.66), (.45, -.2, -.6), (.72, -.6, -.3)], [.03, .06, .06, .06, .03], G, 'leaf')
    # かたの 花
    c = V((.78, 1.0, -.32))
    for i in range(5):
        a = i / 5 * 6.283; d = V((math.cos(a), math.sin(a), -.35)); x = V((-math.sin(a), math.cos(a), 0)); d.normalize(); z = x.cross(d); M = Matrix.Translation(c) @ Matrix((x, d, z)).transposed().to_4x4(); K.slab(CHEST, [(-.05, 0), (.05, 0), (.14, .22), (.09, .36), (0, .42), (-.09, .36), (-.14, .22)], .06, lambda c_, n: lerp(rgb('ff5fc0'), rgb('ffb6e6'), (c_ - c).length * 2), 'leaf', M, bevel=.02, seg=1)
    K.ball(CHEST, c + V((0, 0, -.05)), .1, rgb('ffe14a'), 'leaf'); leaf(CHEST, c, (.7, .5, .3), .4, .24, G); leaf(CHEST, c, (.2, .3, .9), .4, .24, H)
    K.ball(FOOT, (.5, -2.82, -.05), (.28, .2, .36), f, 'wood'); K.fuse(FOOT, 260, .035)
    for x, z in ((-.24, -.7), (-.02, -.82), (.2, -.74), (.34, -.4), (-.32, -.3), (0, .5)): K.tube(FOOT, [(.5 + x * .3, -2.8, z * .3), (.5 + x * .8, -2.88, z * .7), (.5 + x * 1.1, -2.96, z)], [.13, .1, .03], f, 'wood')


# ============================================================ ロック
def rock(K):
    A, B, C = rgb('a08c74'), rgb('86735e'), rgb('6d5d4d'); c = lambda: [A, B, C][K.rnd.randrange(3)]; AM = rgb('ffb52e'); D = rgb('33291f')
    # しん（すきまの かげ）
    K.loft(CHEST, [(-.85, .55, .42), (-.4, .72, .48), (.3, 1.0, .56), (.8, .9, .5), (1.0, .4, .36)], D); K.loft(HIP, [(-1.2, .4, .36), (-.9, .7, .46), (-.5, .55, .4)], D); K.loft(UA, [(.95, .2, .2, 1.45, 0), (.5, .4, .4, 1.5, 0), (-.18, .28, .28, 1.5, 0)], D, seg=10, sub=1); K.loft(LA, [(.15, .24, .24, 1.5, 0), (-.8, .34, .34, 1.5, 0)], D, seg=10, sub=1); K.loft(UL, [(-.85, .3, .3, .52, 0), (-1.3, .42, .42, .52, 0), (-1.95, .26, .26, .5, 0)], D, seg=10, sub=1); K.loft(LL, [(-1.75, .24, .24, .5, 0), (-2.85, .32, .32, .5, 0)], D, seg=10, sub=1)
    r = lambda p, x, y, z, a, b, d, n=16, col=None: K.rock(p, (x, y, z), (a, b, d), col or c(), npts=n)
    for x in (1, -1):
        r(CHEST, x * .46, .5, -.42, .5, .36, .34, 20, A); r(CHEST, x * .84, .86, .02, .46, .34, .5, 18, B); r(CHEST, x * .82, .12, -.05, .36, .4, .48, 16); r(CHEST, x * .45, .55, .42, .5, .5, .3, 16); r(CHEST, x * .42, -.15, .38, .4, .36, .26)
        for y in (.08, -.22, -.52): r(CHEST, x * .2, y, -.48, .21, .16, .17, 12)
        for y in (-.08, -.42): r(CHEST, x * .56, y, -.32, .24, .2, .24, 12)
        r(HIP, x * .42, -.72, -.22, .36, .2, .32); r(HIP, x * .4, -.95, .2, .38, .28, .32)
    r(CHEST, 0, .95, .2, .5, .3, .4); r(HIP, 0, -1.0, -.28, .28, .28, .26, 14, B)
    r(UA, 1.56, .66, 0, .6, .46, .6, 22, A); r(UA, 1.55, .22, -.14, .42, .32, .4); r(UA, 1.55, .12, .18, .38, .32, .34)
    r(LA, 1.56, -.12, 0, .48, .32, .5, 18, B); r(LA, 1.6, -.46, -.12, .52, .36, .46, 18, A); r(LA, 1.44, -.5, .2, .46, .36, .42, 16)
    r(HAND, 1.52, -1.02, 0, .52, .42, .6, 22, A)
    for z in (-.42, -.14, .14, .42): r(HAND, 1.62, -1.4, z, .28, .22, .165, 14); r(HAND, 1.24, -1.3, z, .2, .26, .16, 12)
    r(HAND, 1.16, -1.0, -.46, .22, .36, .2, 14)
    r(UL, .56, -1.15, -.08, .5, .42, .5, 18, B); r(UL, .55, -1.6, -.06, .42, .34, .42, 16); r(LL, .52, -1.95, -.12, .38, .3, .4, 16, A); r(LL, .53, -2.35, .02, .46, .36, .46, 18); r(LL, .54, -2.7, 0, .46, .26, .48, 16, B)
    r(FOOT, .54, -2.84, -.1, .46, .2, .6, 18, C)
    for x in (-.26, 0, .26): r(FOOT, .54 + x, -2.88, -.62, .15, .13, .18, 10)
    # かお
    r(HEAD, 0, 1.6, .02, .42, .5, .46, 26, A); r(HEAD, 0, 1.82, -.32, .4, .13, .2, 14, B); r(HEAD, 0, 1.28, -.28, .32, .18, .24, 14, B); r(HEAD, 0, 1.56, -.46, .1, .18, .1, 10)
    for x in (1, -1): r(HEAD, x * .28, 1.46, -.3, .17, .16, .18, 12); K.rock(HEAD, (x * .19, 1.67, -.46), (.12, .05, .07), 1, npts=10, bevel=0) and None
    for o in [o for o in K.objs[HEAD] if abs(o.data.color_attributes['Col'].data[0].color[0] - 1) < 1e-3 and abs(o.data.color_attributes['Col'].data[0].color[2] - 1) < 1e-3]: K.objs[HEAD].remove(o); K.neon.setdefault(HEAD, []).append(o)
    g = lambda p, b, d, l, w: K.gem(p, b, d, l, w, lambda q, n: lerp(AM, rgb('fff0a0'), n.y * .5 + .2), 'gem')
    for x in (1, -1): g(CHEST, (x * .8, 1.1, .12), (x * .35, 1, .2), .62, .15); g(CHEST, (x * .58, 1.08, .28), (x * .05, 1, .5), .5, .13); g(CHEST, (x * 1.0, 1.0, -.1), (x * .8, 1, -.1), .42, .11); g(CHEST, (x * .3, 1.05, .45), (0, .9, .8), .42, .12)
    g(UA, (1.95, .85, 0), (.8, .9, .1), .5, .13); g(UA, (1.9, .7, .3), (.8, .5, .6), .4, .11); g(LA, (1.98, -.2, .1), (1, .5, .2), .46, .13); g(LA, (1.95, -.45, -.12), (1, .1, -.2), .36, .1); g(LL, (.92, -2.3, .05), (1, .5, .1), .34, .1)
    for p, q in ((CHEST, [(0, .7, -.8), (.05, .3, -.75), (-.04, -.1, -.7), (.03, -.6, -.6)]), (LA, [(1.3, -.1, -.6), (1.6, -.32, -.65), (1.8, -.6, -.5)]), (UL, [(.4, -1.2, -.6), (.7, -1.45, -.5)])): K.vein(p, q, .04, 1, lift=-.01)


# ============================================================ アイス
def ice(K):
    U, I, J = rgb('1b2436'), rgb('8fdcff'), rgb('d8f5ff'); f = lambda c, n: lerp(U, rgb('33425e'), n.y * .4 + .25); ic = lambda c, n: lerp(I, J, n.y * .45 + n.x * .15 - n.z * .25 + .3)
    torso(K, f, 'suit', tris=900); hips(K, f, 'suit', tris=360); arm(K, f, 'suit', tris=420); leg(K, f, 'suit', tris=420); fist(K, f, 'suit', 1.05, tris=600); shoe(K, U, 'suit', sole=rgb('5fb8e6'))
    p = lambda pt, x, y, z, a, b, d, n=12, rot=None: K.rock(pt, (x, y, z), (a * 1.14, b * 1.14, d * 1.08), ic, 'crystal', npts=n, bevel=.018, rot=rot)
    for x in (1, -1):
        p(CHEST, x * .42, .5, -.42, .42, .3, .24, 16, (0, 0, x * -10)); p(CHEST, x * .22, .06, -.46, .22, .19, .16); p(CHEST, x * .2, -.26, -.44, .19, .16, .14); p(CHEST, x * .58, .06, -.3, .22, .28, .2, 12, (0, 0, x * -20)); p(CHEST, x * .4, .5, .42, .4, .42, .18, 14); p(CHEST, x * .16, -.55, -.42, .15, .14, .12, 10)
        p(HIP, x * .5, -.78, -.2, .28, .24, .28, 12); p(HIP, x * .22, -.64, -.38, .2, .11, .12, 10)
        for i, (d, l, w) in enumerate([((x * .75, 1, 0), .85, .17), ((x * .3, 1, .25), .72, .15), ((x * 1, .55, -.15), .66, .14), ((x * .55, 1, -.45), .56, .12), ((x * .9, .7, .45), .6, .13)]): K.gem(CHEST, (x * (.86 + (i % 2) * .08), .88, (-.1, .18, -.1, -.24, .26)[i]), d, l, w, ic)
    p(CHEST, 0, .34, -.5, .12, .2, .12, 10); p(HIP, 0, -.86, -.36, .2, .24, .16, 12)
    K.ball(HEAD, (0, 1.62, .02), (.45, .55, .5), I, u=14, v=10); K.ball(HEAD, (0, 1.36, -.12), (.3, .28, .36), I); K.loft(HEAD, [(.96, .22, .24), (1.25, .24, .28)], I); K.fuse(HEAD, 170, .04, 2)
    o = K.objs[HEAD][0]; o['kind'] = 'crystal'; K.paint(o, ic)
    for q in o.data.polygons: q.use_smooth = False
    K.slab(HEAD, [(-.36, .1), (0, -.04), (.36, .1), (.3, .24), (0, .12), (-.3, .24)], .14, ic, 'crystal', Matrix.Translation((0, 1.72, -.46)), bevel=.03, seg=1); eyes(K, .18, 1.65, -.52, .11, .36, .05)
    for x, d, l in ((0, (0, 1, .35), .55), (.16, (.25, 1, .5), .42), (-.16, (-.25, 1, .5), .42), (0, (0, .7, .9), .46)): K.gem(HEAD, (x, 2.05, .1 + abs(x)), d, l, .11, ic)
    p(UA, 1.6, .66, 0, .46, .36, .5, 16)
    for d, l in (((1, 1, 0), .6), ((1, .6, -.5), .5), ((1, .6, .5), .5), ((.5, 1, -.3), .46)): K.gem(UA, (1.78, .8, d[2] * .3), d, l, .13, ic)
    p(LA, 1.58, -.34, 0, .38, .42, .38, 16); K.gem(LA, (1.86, -.1, 0), (.45, 1, 0), .62, .13, ic); K.gem(LA, (1.84, -.3, .18), (.7, .9, .3), .46, .11, ic); K.gem(LA, (1.84, -.3, -.2), (.7, .8, -.3), .46, .11, ic)
    K.gem(LA, (1.88, -.45, 0), (.22, -1, 0), 1.0, .12, ic)
    for z in (-.2, 0, .2): p(HAND, 1.66, -1.02, z, .16, .2, .11, 10)
    p(UL, .62, -1.25, -.22, .3, .36, .28, 14); p(LL, .5, -1.86, -.26, .24, .22, .2, 12); p(LL, .5, -2.32, -.2, .28, .36, .24, 14); K.gem(LL, (.5, -1.86, -.38), (0, 1, -.45), .42, .11, ic); K.gem(LL, (.76, -2.2, .05), (.5, 1, .2), .42, .1, ic); p(FOOT, .5, -2.82, -.36, .26, .16, .3, 14)


# ============================================================ ボルト
def volt(K):
    W, Y, D, C = rgb('eef1f5'), rgb('ffc814'), rgb('23262e'), rgb('c8702c'); f = lambda c, n: lerp(rgb('c3cad6'), W, n.y * .5 + .55)
    torso(K, f, 'suit', .98); hips(K, D, 'suit'); arm(K, f, 'suit', .96, .98); leg(K, f, 'suit', .97, .97); fist(K, Y, 'suit', 1.1); shoe(K, W, 'suit', sole=Y)
    for x in (1, -1):
        K.slab(CHEST, [(.1, .24), (.62, .3), (.84, .02), (.66, -.12), (.2, -.02)], .1, Y, 'metal', Matrix.Translation((0, .58, -.62)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.03); K.slab(CHEST, [(.36, .2), (.56, .1), (.42, -.5), (.26, -.62), (.3, -.2)], .08, Y, 'metal', Matrix.Translation((0, .1, -.52)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.025)
        # せなかの コイル
        M = V((x * .42, .55, .62)); K.tube(CHEST, [M + V((0, -.5, 0)), M + V((x * .2, .95, .12))], .13, D, 'metal', seg=10)
        for i in range(7): q = M + V((x * .2 * (i / 6) * .72, -.3 + i * .16, .12 * i / 6 * .72)); K.ring(CHEST, q, .2, .075, C, 'metal', rot=(5, 0, -x * 9), seg=14, rs=6)
        for t, r0 in ((-.46, .27), (.78, .27)): K.box(CHEST, M + V((x * .2 * max(0, t), t, .06)), (r0 * 1.9, .1, r0 * 1.9), Y, bevel=.04)
        K.ball(CHEST, M + V((x * .22, 1.06, .13)), .16, 1, neon=True, u=10, v=7); K.tube(CHEST, [(x * .5, .1, .6), (x * .85, -.2, .5), (x * .8, -.5, .2)], .05, D)
    K.box(CHEST, (0, .4, .62), (.7, .8, .3), D, bevel=.06); K.slab(CHEST, [(.05, .2), (-.14, -.02), (-.01, -.02), (-.06, -.22), (.14, .04), (.01, .04)], .08, 1, 'metal', Matrix.Translation((0, .36, -.64)), bevel=0, neon=True)
    K.ball(HEAD, (0, 1.65, .02), (.47, .55, .53), W, 'metal', u=22, v=16); K.ball(HEAD, (0, 1.36, -.14), (.32, .3, .38), W, 'metal'); K.loft(HEAD, [(.96, .24, .25), (1.3, .26, .3)], D); K.fuse(HEAD, 900, .035)
    K.loft(HEAD, [(1.54, .47, .52), (1.68, .5, .56), (1.8, .48, .54)], D, 'metal', seg=16, arc=(5, 175), th=.04, sub=1, bevel=.01); K.loft(HEAD, [(1.59, .5, .555), (1.68, .53, .585), (1.75, .51, .57)], 1, 'metal', seg=16, arc=(14, 166), th=.03, sub=1, neon=True)
    K.box(HEAD, (0, 2.0, .02), (.14, .4, .84), Y, bevel=.06); K.box(HEAD, (0, 1.32, -.5), (.2, .1, .1), D, bevel=.03)
    for x in (1, -1): K.ball(HEAD, (x * .5, 1.66, .04), (.08, .17, .17), Y, 'metal'); K.tube(HEAD, [(x * .54, 1.7, .06), (x * .62, 2.3, .22)], [.03, .018], D); K.ball(HEAD, (x * .625, 2.33, .225), .055, 1, neon=True, u=8, v=6)
    K.loft(UA, [(1.03, .22, .22, 1.46, 0), (.86, .46, .48, 1.49, 0), (.56, .53, .55, 1.51, 0)], Y, 'metal', seg=16, bevel=.02); K.vein(UA, [(1.75, .4, -.4), (1.6, .15, -.4), (1.7, .05, -.3)], .035, 1)
    K.loft(LA, [(-.24, .37, .39, 1.5, 0), (-.5, .35, .37, 1.5, 0), (-.76, .39, .41, 1.5, 0)], Y, 'metal', seg=16, bevel=.02); K.ring(LA, (1.5, -.3, 0), .4, .045, 1, neon=True); K.ring(LA, (1.5, -.62, 0), .4, .035, D)
    K.box(HIP, (0, -.6, 0), (1.28, .15, .94), Y, bevel=.05); K.box(HIP, (0, -.6, -.48), (.28, .2, .08), D, bevel=.03)
    for x in (1, -1): K.box(HIP, (x * .66, -.78, -.02), (.14, .3, .34), Y, bevel=.04)
    K.slab(UL, [(-.14, .25), (.16, .3), (.2, -.2), (0, -.36), (-.16, -.2)], .1, Y, 'metal', Matrix.Translation((.6, -1.3, -.46)), bevel=.03); K.box(LL, (.5, -1.86, -.28), (.34, .34, .18), Y, bevel=.07)
    K.loft(LL, [(-2.2, .35, .37, .5, .02), (-2.5, .32, .34, .5, .02), (-2.78, .3, .32, .5, 0)], lambda c, n: Y if int((c.y + 5) * 11.5) % 2 else D, 'metal', seg=20, sub=8, arc=(0, 180), th=.04)


# ============================================================ スライム
def slime(K):
    A, B, C = rgb('2f8a1c'), rgb('66d02e'), rgb('d6ffb0'); f = lambda c, n: lerp(lerp(A, B, n.y * .5 + .6), C, max(0, n.y * .62 - n.z * .45 + abs(n.x) * .1 - .52) * 2.4); k = 'goo'
    K.loft(CHEST, [(-.95, .7, .55), (-.6, .98, .78, 0, -.06), (-.2, 1.05, .86, 0, -.12), (.2, .98, .74, 0, -.05), (.6, .95, .56), (.9, .66, .44), (1.1, .4, .38)], B, k)
    for x in (1, -1): K.ball(CHEST, (x * .42, .52, -.34), (.46, .3, .3), B, k); K.ball(CHEST, (x * .78, .74, 0), (.4, .32, .42), B, k)
    K.ball(CHEST, (0, -.3, -.42), (.7, .6, .52), B, k); K.fuse(CHEST, 1300, .05, 5); K.loft(HIP, [(-1.36, .3, .3), (-1.15, .74, .56), (-.8, .92, .7), (-.5, .82, .62)], B, k); K.fuse(HIP, 420, .05, 4)
    K.loft(HEAD, [(.92, .5, .46), (1.2, .46, .45), (1.5, .56, .55), (1.85, .52, .52), (2.1, .34, .34), (2.24, .1, .1)], B, k); K.fuse(HEAD, 900, .04, 4)
    n = 12; up = [(-.36 + .72 * i / n, .1 - .13 * math.sin(math.pi * i / n)) for i in range(n + 1)]; lo = [(.36 - .72 * i / n, .1 - .34 * math.sin(math.pi * i / n)) for i in range(1, n)]
    G = K.slab(HEAD, up + lo, .3, rgb('2a0a45'), 'skin', Matrix.Translation((0, 1.48, -.42)), bevel=.03)
    T = K.slab(HEAD, [(x * .92, y * .93 + .0) for x, y in up] + [(x * .88, y + .07) for x, y in lo], .36, rgb('ffffff'), 'flame', Matrix.Translation((0, 1.475, -.42)), bevel=.02)
    for x in (1, -1): K.ball(HEAD, (x * .2, 1.78, -.45), (.085, .12, .06), 1, neon=True, rot=(0, 0, x * -12))
    K.loft(UA, [(1.0, .2, .2, 1.4, 0), (.75, .44, .44, 1.46, 0), (.3, .4, .42, 1.5, 0), (-.05, .36, .38, 1.5, 0), (-.22, .24, .26, 1.5, 0)], B, k); K.fuse(UA, 420, .045, 4)
    K.loft(LA, [(.2, .22, .24, 1.5, 0), (0, .38, .4, 1.5, 0), (-.35, .46, .48, 1.5, 0), (-.7, .46, .48, 1.5, 0), (-.88, .3, .32, 1.5, 0)], B, k); K.fuse(LA, 460, .045, 4)
    fist(K, B, k, 1.55, tris=800)
    K.loft(UL, [(-.8, .3, .3, .5, 0), (-1.05, .5, .5, .52, 0), (-1.5, .46, .48, .52, 0), (-1.95, .3, .32, .5, 0)], B, k); K.fuse(UL, 400, .045, 4); K.loft(LL, [(-1.7, .3, .32, .5, 0), (-2.1, .4, .42, .5, 0), (-2.5, .36, .38, .5, 0), (-2.86, .42, .46, .5, -.02), (-2.95, .3, .34, .5, 0)], B, k); K.fuse(LL, 420, .045, 4)
    K.ball(FOOT, (.52, -2.86, -.14), (.48, .2, .62), B, k); K.fuse(FOOT, 260, .045, 3)
    # しずく と あわ
    def drip(p, x, y, z, l, r): K.tube(p, [(x, y + .08, z), (x, y - l * .4, z), (x, y - l * .8, z), (x, y - l, z)], [r * .3, r * .5, r * 1.05, r * .4], B, k, seg=9)
    for x, y, z, l, r in ((.95, .5, -.25, .5, .09), (-.8, .46, -.35, .36, .08), (.4, -.75, -.72, .3, .09), (-.3, -.7, -.74, .42, .08)): drip(CHEST, x, y, z, l, r)
    drip(UA, 1.82, .3, 0, .5, .09); drip(UA, 1.5, .05, .34, .4, .08); drip(LA, 1.88, -.5, .1, .5, .1); drip(LA, 1.5, -.55, .44, .42, .08); drip(HIP, .62, -1.1, -.4, .4, .09); drip(HIP, -.3, -1.2, .45, .36, .08); drip(UL, .9, -1.5, 0, .36, .08); drip(HEAD, .44, 1.3, -.1, .3, .08); drip(HEAD, -.46, 1.4, .15, .34, .08)
    for p, x, y, z, r in ((HEAD, .3, 2.0, -.28, .07), (HEAD, -.36, 1.95, -.2, .05), (LA, 1.62, -.3, -.45, .07), (UL, .7, -1.2, -.42, .07)): K.ball(p, (x, y, z), r, C, k, u=10, v=7)
    for o in [o for L in K.objs.values() for o in L if o['kind'] == k]: K.paint(o, f)


# ============================================================ ウインド
def wind(K):
    N, T, S, G = rgb('263040'), rgb('35d6ae'), rgb('5d6b80'), rgb('9ff5dd'); f = lambda c, n: lerp(N, rgb('3e4c63'), n.y * .4 + .3)
    torso(K, f, 'suit', .94); hips(K, f, 'suit', .95); arm(K, f, 'suit', .92, .96); leg(K, f, 'suit', .95, .95); fist(K, rgb('1a212d'), 'suit', 1.02, tris=700); shoe(K, rgb('1a212d'), 'suit', .98, sole=T)
    K.ball(HEAD, (0, 1.65, .04), (.44, .5, .5), N, 'metal', u=20, v=14); K.loft(HEAD, [(.96, .22, .24), (1.3, .25, .3)], N); K.ball(HEAD, (0, 1.42, -.14), (.28, .24, .34), N, 'metal'); K.fuse(HEAD, 900, .035)
    K.tube(HEAD, [(0, 1.66, -.34), (0, 1.62, -.62), (0, 1.48, -.86), (0, 1.3, -.98)], [.2, .15, .08, .01], S, 'metal', seg=8); K.slab(HEAD, [(-.4, .12), (0, -.06), (.4, .12), (.34, .27), (0, .14), (-.34, .27)], .16, S, 'metal', Matrix.Translation((0, 1.74, -.42)), bevel=.04); eyes(K, .2, 1.68, -.47, .12, .4, .05)
    for x in (1, -1):
        for i, (y, l) in enumerate(((1.88, .85), (1.72, .7), (1.56, .5))): K.horn(HEAD, (x * .4, y, .05), (x * (.52 + .06 * i), y + l * .55, .1 + l * .75), .13, S if i != 1 else T, 'metal', n=4, seg=4)
    # マフラー
    K.ring(CHEST, (0, 1.0, -.02), .4, .15, T, 'cloth', rot=(8, 0, 0), ry=.85, seg=18, rs=8); K.ring(CHEST, (0, .88, -.04), .46, .13, T, 'cloth', rot=(14, 0, 4), ry=.8, seg=18, rs=8)
    def cloth(x0, L, w, dy, ph):
        bm = bmesh.new(); R = []; n = 12
        for i in range(n + 1):
            t = i / n; z = .42 + L * t; y = .92 + dy * t + .16 * math.sin(t * 7 + ph); ww = w * (1 + t * .5) * (1 if i < n else .55); x = x0 + .14 * math.sin(t * 5 + ph); R.append([bm.verts.new((x + s * .5 * .25, y + s * .5 * ww, z + (.1 if s and i == n else 0))) for s in (-1, 0, 1)])
        for a, b in zip(R, R[1:]):
            for j in (0, 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
        o = K.add(CHEST, bm, lambda c, nn: lerp(T, G, (c.z - .6) * .5), 'cloth'); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .05; K.apply(o); K.paint(o, lambda c, nn: lerp(T, G, (c.z - .6) * .5))
    cloth(.16, 2.0, .42, -.25, 0); cloth(-.18, 1.6, .36, -.75, 2)
    K.ring(CHEST, (0, .42, -.56), .2, .055, S, rot=(90, 0, 0)); K.ball(CHEST, (0, .42, -.54), (.17, .17, .07), 1, neon=True)
    for x in (1, -1):
        K.tube(CHEST, [(x * .75, .9, -.35), (x * .4, .62, -.62), (x * .18, .48, -.6)], .06, rgb('4a3a2e')); K.tube(CHEST, [(x * .2, .32, -.6), (x * .5, 0, -.55), (x * .66, -.4, -.3)], .06, rgb('4a3a2e'))
    for x in (1,):   # きかいの つばさ（はばたく ように 体と べつの 部品。左は うつして つくる）
        root = V((x * .28, .55, .6)); K.box(WING, root, (.3, .6, .26), S, bevel=.06); el = V((x * 1.15, 1.25, .95)); K.tube(WING, [root, el], [.13, .1], S, 'metal', seg=8); K.ball(WING, el, .16, S, 'metal', u=10, v=8); tip = V((x * 1.75, 1.75, 1.05)); K.tube(WING, [el, tip], [.1, .05], S, 'metal', seg=8)
        for i in range(8):
            t = i / 7; b = root.lerp(el, min(1, .35 + t * 1.3)) if t < .5 else el.lerp(tip, (t - .5) * 2); a = math.radians(-62 + t * 116); d = V((x * math.cos(a), math.sin(a), .18)).normalized(); ln = 1.05 + .85 * math.sin(math.pi * (.25 + t * .55)); u = V((0, 0, 1)); w = u.cross(d).normalized() * -x; M = Matrix.Translation(b + V((0, 0, .03 * i))) @ Matrix((w, d, w.cross(d))).transposed().to_4x4()
            K.slab(WING, [(-.11, 0), (.11, 0), (.15, ln * .6), (.02, ln), (-.13, ln * .72)], .05, lambda c, n: rgb('2f3c50'), 'metal', M, bevel=.015, seg=1); K.slab(WING, [(.1, ln * .1), (.13, ln * .1), (.17, ln * .6), (.02, ln * 1.02), (.0, ln * .95), (.12, ln * .6)], .07, 1, 'metal', M, bevel=0, neon=True)
    K.loft(UA, [(1.03, .2, .2, 1.44, 0), (.86, .44, .46, 1.47, 0), (.6, .52, .52, 1.5, 0), (.42, .5, .5, 1.51, 0)], S, 'metal', seg=16, bevel=.02); K.loft(LA, [(-.1, .35, .36, 1.5, 0), (-.45, .31, .32, 1.5, 0), (-.74, .28, .3, 1.5, 0)], S, 'metal', seg=14, bevel=.02)
    for i in range(3): K.slab(LA, [(0, -.1), (.42 - i * .06, .2), (.1, .1)], .05, T, 'metal', Matrix.Translation((1.78, -.2 - i * .2, .04)), bevel=.012, seg=1)
    K.ring(LA, (1.5, -.12, 0), .36, .035, 1, neon=True); K.box(HIP, (0, -.62, 0), (1.2, .13, .88), rgb('4a3a2e'), bevel=.04); K.box(HIP, (0, -.62, -.45), (.22, .18, .08), T, bevel=.03); K.box(HIP, (.6, -.76, -.1), (.16, .26, .26), rgb('4a3a2e'), bevel=.04)
    K.ring(UL, (.5, -1.4, 0), .4, .05, rgb('4a3a2e')); K.vein(UL, [(.85, -1.1, -.2), (.8, -1.6, -.2)], .03, 1); K.loft(LL, [(-1.98, .35, .39, .5, .05), (-2.4, .32, .35, .5, .04), (-2.76, .28, .3, .5, 0)], S, 'metal', seg=14, bevel=.02); K.box(LL, (.5, -1.85, -.24), (.28, .28, .16), S, bevel=.06)
    for i in range(2): K.slab(LL, [(0, -.08), (.4 - i * .08, .26), (.08, .14)], .05, T, 'metal', Matrix.Translation((.72, -2.3 - i * .22, .1)), bevel=.012, seg=1)


# ============================================================ ギャラクシー
def galaxy(K):
    A, B, S, O = rgb('1c1c5a'), rgb('5a2a9a'), rgb('c8d2e2'), rgb('e8b13a'); f = lambda c, n: lerp(A, B, .5 + .5 * math.sin(c.x * 2.6 + c.y * 1.9)); k = 'star'
    torso(K, f, k, 1.05); hips(K, f, k); arm(K, f, k, 1.05, 1.02); leg(K, f, k, 1.04, 1); fist(K, rgb('4a3aa0'), k, 1.12)
    K.ball(HEAD, (0, 1.65, .02), (.48, .56, .54), A, k, u=22, v=16); K.ball(HEAD, (0, 1.36, -.14), (.32, .3, .38), A, k); K.loft(HEAD, [(.96, .25, .26), (1.3, .28, .32)], A, k); K.fuse(HEAD, 1000, .035); K.paint(K.objs[HEAD][0], f)
    K.slab(HEAD, [(-.44, .16), (-.12, -.02), (0, -.14), (.12, -.02), (.44, .16), (.36, -.1), (.12, -.24), (0, -.34), (-.12, -.24), (-.36, -.1)], .14, 1, 'metal', Matrix.Translation((0, 1.72, -.48)) @ Euler((.08, 0, 0)).to_matrix().to_4x4(), bevel=.02, seg=1, neon=True)
    K.slab(HEAD, [(-.09, .34), (.09, .34), (.05, -.02), (0, -.1), (-.05, -.02)], .14, O, 'metal', Matrix.Translation((0, 1.86, -.47)) @ Euler((.3, 0, 0)).to_matrix().to_4x4(), bevel=.03); K.box(HEAD, (0, 1.3, -.46), (.24, .16, .12), S, bevel=.04)
    for x in (1, -1): K.ball(HEAD, (x * .5, 1.64, .06), (.07, .18, .18), S, 'metal'); K.ball(HEAD, (x * .55, 1.64, .06), (.05, .09, .09), O, 'metal', u=10, v=7); K.horn(HEAD, (x * .5, 1.76, .1), (x * .6, 2.3, .38), .08, S, 'metal', n=3, seg=5)
    for x in (1, -1):
        K.ball(CHEST, (x * .88, .84, 0), (.46, .3, .52), f, k, u=16, v=10); K.ring(CHEST, (x * .92, .74, 0), .5, .05, S, rot=(0, 0, x * -16), seg=22)
        P = [(x * .2, .64, -.7), (x * .5, .74, -.65), (x * .78, .5, -.55), (x * .5, .24, -.65), (x * .24, .0, -.6), (x * .36, -.36, -.55)]; b = K.surf(CHEST, 0)
        for i in range(5): K.vein(CHEST, [P[i], P[i + 1]], .018, 1, taper=False, bvh=b)
        for i, q in enumerate(P): p = b.find_nearest(V(q))[0]; K.ball(CHEST, p, (.055, .07, .055, .07, .05, .06)[i], 1, neon=True, u=8, v=6)
    K.box(HIP, (0, -.62, 0), (1.3, .17, .96), O, bevel=.05); K.slab(HIP, [(-.22, .12), (.22, .12), (.26, 0), (0, -.24), (-.26, 0)], .12, S, 'metal', Matrix.Translation((0, -.64, -.48)), bevel=.03); K.ball(HIP, (0, -.65, -.56), (.07, .07, .04), 1, neon=True, u=8, v=6)
    K.loft(LA, [(-.1, .42, .43, 1.5, 0), (-.4, .38, .4, 1.5, 0), (-.76, .43, .45, 1.5, 0)], S, 'metal', seg=16, bevel=.025); K.ring(LA, (1.5, -.12, 0), .43, .06, O); K.ring(LA, (1.5, -.74, 0), .43, .06, O); K.box(LA, (1.88, -.44, 0), (.12, .3, .26), O, bevel=.04); K.ball(LA, (1.95, -.44, 0), (.05, .09, .09), 1, neon=True, u=8, v=6)
    def con(p, P):
        b = K.surf(p, 0)
        for a, c in zip(P, P[1:]): K.vein(p, [a, c], .017, 1, taper=False, bvh=b, sub=3)
        for q in P: K.ball(p, b.find_nearest(V(q))[0], .05, 1, neon=True, u=8, v=6)
    con(UA, [(1.6, .7, -.5), (1.85, .45, -.3), (1.6, .15, -.4)]); con(UL, [(.4, -1.05, -.5), (.75, -1.3, -.4), (.5, -1.6, -.4)]); con(LL, [(.5, -2.05, -.4), (.72, -2.3, -.2)])
    K.box(LL, (.5, -1.84, -.27), (.38, .36, .2), S, bevel=.08); K.loft(LL, [(-2.42, .3, .32, .5, .02), (-2.62, .3, .32, .5, .02), (-2.82, .34, .37, .5, 0)], S, 'metal', seg=16, bevel=.02); K.ring(LL, (.5, -2.42, .02), .31, .05, O); shoe(K, S, 'metal', 1.06, sole=O)
    orbit(K, 1, rgb('f07adc'), rgb('b04ab0'), rgb('ffd9f4')); orbit(K, 2, rgb('5ab6ff'), rgb('2f7ad0'), None, .26); orbit(K, 3, rgb('ffb446'), rgb('d9822a'), rgb('ffe7b0'), .28)


# ============================================================ シャドウ
def shadow(K):
    B, P, V_ = rgb('1a1522'), rgb('7a3cc0'), rgb('5a2a86'); f = lambda c, n: lerp(B, rgb('322842'), n.y * .4 + .3); FL = (rgb('d78cff'), rgb('8a2ee6'), rgb('2a0d4a'))
    torso(K, f, 'suit', .95); hips(K, f, 'suit', .95); arm(K, f, 'suit', .92, 1.0); leg(K, f, 'suit', .95, .95); clawhand(K, B, 'suit', rgb('c07aff'), ln=.42, s=1.05); shoe(K, B, 'suit', .98)
    skull(K, f, 'suit', (.43, .53, .49), 900); eyes(K, .19, 1.66, -.47, .14, .5, .06); K.slab(HEAD, [(-.36, .1), (0, -.04), (.36, .1), (.3, .2), (0, .08), (-.3, .2)], .1, B, 'suit', Matrix.Translation((0, 1.76, -.44)), bevel=.035)
    v = lambda p, *q, r=.028: K.vein(p, q, r, 1)
    v(HEAD, (.1, 2.15, -.2), (.22, 1.95, -.4), (.16, 1.8, -.5)); v(HEAD, (-.3, 2.0, -.1), (-.38, 1.8, -.3)); v(HEAD, (.42, 1.6, -.2), (.3, 1.4, -.4))
    for x in (1, -1): v(CHEST, (x * .9, .7, -.35), (x * .5, .5, -.65), (x * .25, .2, -.6), (x * .3, -.2, -.6)); v(CHEST, (x * .75, .1, -.3), (x * .5, -.2, -.5), (x * .4, -.7, -.4)); v(CHEST, (x * .3, .8, .5), (x * .5, .2, .6), (x * .2, -.5, .4)); v(HIP, (x * .6, -.65, -.3), (x * .3, -1.05, -.5))
    v(UA, (1.7, .85, -.3), (1.75, .5, -.35), (1.4, .2, -.4), (1.5, -.05, -.3)); v(LA, (1.4, .05, -.3), (1.7, -.25, -.35), (1.45, -.6, -.3), r=.034); v(LA, (1.8, -.05, .1), (1.75, -.6, .1), r=.034); v(UL, (.7, -1, -.45), (.45, -1.35, -.5), (.65, -1.8, -.3)); v(LL, (.5, -1.9, -.35), (.65, -2.25, -.3), (.45, -2.7, -.25), r=.034)
    K.ring(CHEST, (0, 1.0, -.02), .4, .16, P, 'cloth', rot=(8, 0, 0), ry=.85, seg=18, rs=8); K.ring(CHEST, (0, .87, -.05), .47, .14, V_, 'cloth', rot=(16, 0, -5), ry=.8, seg=18, rs=8)
    def rag(x0, L, w, dy, ph):
        bm = bmesh.new(); R = []; n = 11
        for i in range(n + 1):
            t = i / n; z = .4 + L * t; y = .95 + dy * t + .18 * math.sin(t * 7 + ph); x = x0 + .12 * math.sin(t * 6 + ph); ww = w * (1 + t * .4) * (.75 + .25 * (i % 2)) * (1 if i < n else .3); R.append([bm.verts.new((x + s * .1, y + s * ww * .5, z + (abs(s) * .2 if i == n else 0))) for s in (-1, 0, 1)])
        for a, b in zip(R, R[1:]):
            for j in (0, 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
        c = lambda q, n: lerp(P, rgb('3a1660'), (q.z - .8) * .7); o = K.add(CHEST, bm, c, 'cloth'); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .05; K.apply(o); K.paint(o, c)
    rag(.18, 2.1, .4, .35, 0); rag(-.16, 1.7, .36, -.25, 1.8); rag(.02, 1.2, .3, .1, 3.4)
    for i in range(5): a = i * 1.26; flame(K, LL, (.5 + math.cos(a) * .16, -2.72, math.sin(a) * .16), (math.cos(a) * .35, .9, .55 + math.sin(a) * .3), .6 + (i % 2) * .22, .12, FL, (0, 0, .1))
    for i in range(4): a = i * 1.57; flame(K, LA, (1.5 + math.cos(a) * .2, -.5, math.sin(a) * .2), (math.cos(a) * .5, .9, .5 + math.sin(a) * .3), .5 + (i % 2) * .16, .1, FL, (0, 0, .08))
    for x in (1, -1): flame(K, CHEST, (x * .78, .92, .12), (x * .5, .9, .7), .62, .14, FL)
    K.box(HIP, (0, -.62, 0), (1.22, .13, .9), V_, 'cloth', bevel=.05); K.slab(HIP, [(-.18, 0), (.18, 0), (.14, -.5), (.03, -.38), (-.05, -.56), (-.16, -.42)], .06, V_, 'cloth', Matrix.Translation((0, -.66, -.46)), bevel=.015, seg=1); K.ring(LA, (1.5, -.7, 0), .27, .05, V_, 'cloth')


ALL = {'beast': (beast, '4df0ff'), 'flame': (flame_, 'ffa626'), 'magnet': (magnet, '7fe6ff'), 'plant': (plant, '6dff4a'), 'rock': (rock, 'ffb52e'), 'ice': (ice, 'e8fbff'), 'volt': (volt, '5fe0ff'), 'slime': (slime, 'fff3a0'), 'wind': (wind, '5dffd0'), 'galaxy': (galaxy, 'bff4ff'), 'shadow': (shadow, 'c46bff')}


# ---------------------------------------------------------------- わざの エフェクトに つかう 花（薔薇は +Z むき・半径 1）
def fx(K):
    dark, mid, edge = rgb('5a0016'), rgb('d0122f'), rgb('ff6a86')
    mixc = lambda a, b, t: tuple(x + (y - x) * max(0, min(1, t)) for x, y in zip(a, b))

    def petal(part, az, R, H, wrap, curl, seed, cols, nu=8, nv=8, base=.05, th=.03):
        """az … むき、R … 先の 半径、H … 立ちあがり、wrap … 左右に まきつく 角度、curl … ふちの そりかえり"""
        r = random.Random(seed); ph, am = r.random() * 6, .006 + r.random() * .012
        def at(u, v, o):
            w = math.sin(math.pi * (.16 + .7 * u)) ** .7 * (1 - max(0, u - .8) * 1.1 * v * v); a = az + v * wrap * w
            rr = base + (R - base) * u ** .75 * (1 - .16 * v * v * u) + am * math.sin(v * 5 + ph) * u * u
            z = H * math.sin(min(1, u * 1.15) * math.pi * .5) - curl * max(0, u - .55) ** 2 * 4 + .10 * H * v * v * u + o
            return V((math.cos(a) * rr, math.sin(a) * rr, z))
        bm = bmesh.new(); G = [[[bm.verts.new(at(i / nu, j / nv * 2 - 1, o)) for j in range(nv + 1)] for i in range(nu + 1)] for o in (0, -th)]
        for q in range(2):
            for i in range(nu):
                for j in range(nv): bm.faces.new((G[q][i][j], G[q][i + 1][j], G[q][i + 1][j + 1], G[q][i][j + 1]))
        rim = [(0, j) for j in range(nv)] + [(i, nv) for i in range(nu)] + [(nu, j) for j in range(nv, 0, -1)] + [(i, 0) for i in range(nu, 0, -1)]
        for a, b in zip(rim, rim[1:] + rim[:1]): bm.faces.new((G[0][a[0]][a[1]], G[0][b[0]][b[1]], G[1][b[0]][b[1]], G[1][a[0]][a[1]]))
        c0, c1, c2 = cols
        K.add(part, bm, lambda p, n: mixc(mixc(c0, c1, math.hypot(p.x, p.y) / R * 1.7), c2, (math.hypot(p.x, p.y) / R - .8) * 4), 'goo')
    for i in range(6): petal('RoseOuter', i * math.pi / 3, 1 + .05 * (i % 2), .2, .72, .34, i, (dark, mid, edge))
    for i in range(5): petal('RoseMid', i * math.tau / 5 + .3, .72, .42, .82, .24, 20 + i, (dark, mid, edge))
    for i in range(4): petal('RoseInner', i * math.tau / 4 + .8, .46, .6, 1.0, .1, 40 + i, (dark, rgb('b80a28'), rgb('f0405e')))
    for i in range(3): petal('RoseInner', i * math.tau / 3 + .2, .27, .7, 1.25, .02, 60 + i, (rgb('5a0014'), rgb('a80a26'), rgb('d8203f')), nu=6)
    for i in range(2): petal('RoseInner', i * math.pi + .9, .15, .78, 1.7, 0, 80 + i, (rgb('5a0014'), rgb('b00c2a'), rgb('e02a48')), nu=5)
    K.ball('RoseInner', (0, 0, .5), (.13, .13, .26), rgb('8c0a20'), 'goo')
    g0, g1, g2 = rgb('123d1a'), rgb('2f8a34'), rgb('8fdc5a')
    for i in range(5):   # がく と 葉っぱ
        a = i * math.tau / 5 + .5; d, t = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0)); leaf(K, 'RoseLeaf', d * .45 + V((0, 0, -.12)), d, t, 1.0, .3, g0, g1, g2)
    petal('Petal', 0, 1, .22, .62, .2, 90, (rgb('7a0a22'), mid, edge), nu=6, nv=6)
    leaf(K, 'Leaf', V((0, 0, 0)), V((1, 0, 0)), V((0, 1, 0)), 1, .3, g0, g1, g2)


def leaf(K, part, o, d, t, L, W, c0, c1, c2):
    bm = bmesh.new(); n = 9; up = d.cross(t); G = [[], []]
    for q in range(2):
        for i in range(n + 1):
            u = i / n; w = W * math.sin(math.pi * u ** .8) ** .9 * (1 + (.16 if i % 2 else -.06)) + .004
            G[q].append([bm.verts.new(o + d * L * u + t * w * s + up * (abs(s) * w * .45 - .16 * u * u - q * .03)) for s in (-1, -.5, 0, .5, 1)])
        for a, b in zip(G[q], G[q][1:]):
            for j in range(4): bm.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    rim = [(i, 0) for i in range(n + 1)] + [(n, j) for j in range(1, 5)] + [(i, 4) for i in range(n - 1, -1, -1)] + [(0, j) for j in range(3, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]): bm.faces.new((G[0][a[0]][a[1]], G[0][b[0]][b[1]], G[1][b[0]][b[1]], G[1][a[0]][a[1]]))
    def col(p, nn):
        v = abs((p - o).dot(t)) / W; u = (p - o).dot(d) / L; c = [x + (y - x) * min(1, .25 + v) for x, y in zip(c0, c1)]; k = max(0, v - .55) * 1.3 + (.8 if v < .04 else 0); return tuple(x + (y - x) * min(1, k) for x, y in zip(c, c2))
    K.add(part, bm, col, 'goo')


ALL['fx'] = (fx, 'ff6a86')
