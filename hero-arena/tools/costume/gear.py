"""ふだんの 装備（アバターの 顔・髪・体は そのまま。手・足・かた・こし・せなか などに つける）。
見本の 体は 四角い R15（うで・あしの はばが 1）なので、それを おおう 大きさで つくる。右だけ つくる（左は うらがえし）"""
from chars import *


def mitt(K, col, kind, s=1, tris=900, fuse=True, vox=.035):
    """大きな グローブ。ゆびは にぎって いる"""
    K.box(HAND, (1.5, -1.0, 0), (1.04 * s, .66 * s, 1.1 * s), col, kind, bevel=.2 * s)
    for i, z in enumerate((-.39, -.13, .13, .39)):
        K.box(HAND, (1.54, -1.34 - (.03 if i in (1, 2) else 0), z * s), (.74 * s, .3 * s, .27 * s), col, kind, bevel=.1 * s)
    K.box(HAND, (1.08, -1.06, -.36 * s), (.3 * s, .52 * s, .34 * s), col, kind, rot=(16, 0, -10), bevel=.12 * s)
    if fuse: K.fuse(HAND, tris, vox * s, 2)


def cuff(K, y0, y1, r0, r1, col, kind='metal', n=6, **k):
    r0, r1 = r0 + .03, r1 + .02
    K.loft(LA, [(y0, r0, r0, 1.5, 0, n), ((y0 + y1) / 2, (r0 + r1) / 2 * .97, (r0 + r1) / 2 * .97, 1.5, 0, n), (y1, r1, r1, 1.5, 0, n)], col, kind, seg=24, **k)


def boot(K, col, kind, sole=None, top=-2.05, r=.57, s=1, tris=600, fuse=True):
    """すねの つつ（LL）と 大きな くつ（FOOT）"""
    K.loft(LL, [(top, r, r, .5, 0, 6), ((top - 2.8) / 2, r * .98, r * .98, .5, 0, 6), (-2.8, r, r, .5, 0, 6)], col, kind, seg=24)
    K.box(FOOT, (.5, -2.83, -.14 * s), (1.12 * s, .36, 1.32 * s), col, kind, bevel=.15); K.ball(FOOT, (.5, -2.78, -.34 * s), (.56 * s, .3, .5 * s), col, kind)
    if fuse: K.fuse(FOOT, tris, .04, 2)
    if sole: K.box(FOOT, (.5, -2.97, -.14 * s), (1.2 * s, .1, 1.4 * s), sole, 'metal', bevel=.035)


def pad(K, col, kind, r=.64, y0=.42, y1=1.14, **k):
    """かたあて（うでの うえに かぶさる）"""
    K.loft(UA, [(y1, r * .45, r * .45, 1.46, 0, 3), (y1 - .13, r * .86, r * .86, 1.5, 0, 3), ((y0 + y1) / 2, r, r, 1.53, 0, 3.4), (y0, r * .98, r * .98, 1.54, 0, 3.6)], col, kind, seg=24, **k)


def belt(K, col, buckle, kind='metal', h=.2):
    K.loft(HIP, [(-.62 - h, 1.05, .57, 0, 0, 5), (-.62, 1.05, .57, 0, 0, 5)], col, kind, seg=32, sub=1, bevel=.03)
    K.box(HIP, (0, -.62 - h / 2, -.6), (.46, h * 1.6, .12), buckle, bevel=.05)


def strap(K, x, col, w=.16, kind='suit'):
    """むねから かたを こえて せなかへ"""
    K.tube(CHEST, [(x, -.55, -.55), (x, .4, -.56), (x, .98, -.52), (x, 1.1, -.2), (x, 1.1, .2), (x, .98, .52), (x, .3, .56), (x, -.55, .55)], w * .5, col, kind, seg=6, flatz=1)


def g_beast(K):
    F, G, D = rgb('343a48'), rgb('566079'), rgb('1d2029'); f = lambda c, n: lerp(F, G, n.y * .5 + .35); CL = rgb('b8fbff')
    # けものの うで：ひじから 先が 毛だらけ、大きな ツメ
    K.loft(LA, [(.3, .5, .5, 1.5, 0, 3), (.05, .58, .6, 1.52, 0, 3), (-.35, .6, .62, 1.52, 0, 3), (-.8, .52, .54, 1.5, 0, 3)], f, 'fur', seg=22)
    for r_, y in ((0, .3), (1, .08), (2, -.16)):
        for i in range(9):
            a = i / 9 * 6.283 + r_ * .35; d = V((math.cos(a), 0, math.sin(a))); b = V((1.5, y, 0)) + d * .5; K.horn(LA, b, b + d * .24 + V((0, .3, 0)), .17, G if (i + r_) % 2 else F, 'fur', seg=4, n=2)
    K.box(HAND, (1.5, -1.0, 0), (1.0, .62, 1.12), f, 'fur', bevel=.22); C = []
    for z in (-.4, -.13, .13, .4):
        a, b, c = V((1.52, -1.2, z)), V((1.66, -1.45, z * 1.15)), V((1.6, -1.66, z * 1.25)); K.tube(HAND, [a, b, c], [.18, .17, .13], D, 'fur'); C.append((c, V((1.36, -2.2, z * 1.45)), V((.14, 0, 0))))
    a, b = V((1.1, -1.0, -.42)), V((1.0, -1.3, -.6)); K.tube(HAND, [a, b], [.18, .13], D, 'fur'); C.append((b, V((.9, -1.72, -.62)), V((-.08, 0, 0)))); K.fuse(HAND, 1100, .035, 2)
    for a, t, m in C: K.horn(HAND, a, t, .11, 1, bend=m, n=5, seg=6, neon=True)
    for y in (0, -.26, -.52): K.vein(LA, [(1.0, y + .06, -.6), (1.6, y - .02, -.7), (2.15, y - .08, -.2), (2.1, y - .12, .4)], .055, 1)
    # かたの たてがみ（顔には かぶらない）
    for x in (1, -1):
        for i in range(10):
            a = math.radians(-60 + 170 * i / 9); b = V((x * (.5 + .1 * (i % 3)), 1.0 - .1 * (i % 2), .1 + .42 * math.sin(a))); K.horn(CHEST, b, b + V((x * (.42 + .1 * (i % 2)), .12, .16 + .3 * math.sin(a))), .2, G if i % 2 else F, 'fur', seg=5, n=3, bend=(0, .08, 0))
    for i in range(4): K.horn(CHEST, (0, .85 - i * .3, .5), (0, .95 - i * .32, 1.0), .19, F, 'fur', seg=5, n=2)
    for x in (1, -1):   # 耳
        M = Matrix.Translation((x * .42, 2.0, .08)) @ Euler((.1, x * -.3, x * -.28)).to_matrix().to_4x4()
        K.slab(HEAD, [(-.27, -.1), (.27, -.1), (.2, .42), (.02, .86), (-.17, .42)], .2, f, 'fur', M, bevel=.06); K.slab(HEAD, [(-.14, 0), (.15, 0), (.1, .36), (.02, .62), (-.09, .36)], .23, rgb('1a4f66'), 'skin', M, bevel=.02)
    T = [(0, -.75, .5), (0, -.85, .95), (0, -.6, 1.4), (0, -.05, 1.7), (0, .55, 1.75), (0, 1.1, 1.5), (0, 1.55, 1.05)]
    K.tube(HIP, T[:6], [.15, .24, .34, .39, .37, .2], f, 'fur', seg=10)
    for i in range(18):
        t = i / 18 * 4 + .6; j = int(t); p = V(T[j]).lerp(V(T[j + 1]), t - j); d = (V(T[j + 1]) - V(T[j])).normalized(); s = V((math.cos(i * 2.4), 0, 0)) + d.cross(V((1, 0, 0))) * math.sin(i * 2.4); K.horn(HIP, p + s * .2, p + s * .5 + d * .55, .18, G if i % 2 else F, 'fur', seg=5, n=3)
    K.horn(HIP, T[5], T[6], .22, 1, neon=True, seg=6, n=4, bend=(0, .1, .12))
    boot(K, f, 'fur', top=-2.1, r=.56, s=1.02)
    for r_, y in ((0, -2.05), (1, -2.3)):
        for i in range(9): a = i / 9 * 6.283 + r_ * .3; d = V((math.cos(a), 0, math.sin(a))); b = V((.5, y, 0)) + d * .48; K.horn(LL, b, b + d * .22 + V((0, .26, 0)), .16, G if (i + r_) % 2 else F, 'fur', seg=4, n=2)
    for x in (-.32, 0, .32): K.ball(FOOT, (.5 + x, -2.86, -.78), (.17, .15, .2), D, 'fur'); K.horn(FOOT, (.5 + x, -2.84, -.92), (.5 + x * 1.1, -2.97, -1.28), .09, 1, n=3, seg=5, neon=True)


def g_flame(K):
    B, H_, O = rgb('2c1d1a'), rgb('7a2412'), rgb('ff7a1a'); FL = (rgb('ffd62e'), rgb('ff7412'), rgb('d41c08')); GD = rgb('f0b028')
    hot = lambda c, n: lerp(rgb('c43c14'), H_, (c.y + 1.5) * 1.5); mitt(K, hot, 'suit', 1.1)
    for z in (-.42, -.14, .14, .42): K.box(HAND, (1.62, -1.5, z * 1.08), (.56, .1, .2), GD, 'metal', bevel=.04)
    cuff(K, -.82, .1, .6, .62, B); K.ring(LA, (1.5, .1, 0), .6, .07, GD, seg=26); K.ring(LA, (1.5, -.76, 0), .58, .07, GD, seg=26)
    for a in (-90, 0, 180): d = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))); K.vein(LA, [V((1.5, 0, 0)) + d * .8 + V((0, y, 0)) + V((d.z, 0, -d.x)) * o for y, o in ((-.04, .12), (-.24, -.12), (-.42, .12), (-.66, -.06))], .06, 1)
    pad(K, B, 'metal', .66, .5); K.ring(UA, (1.54, .5, 0), .64, .07, GD, seg=26)
    for i, (dx, dz) in enumerate(((.1, 0), (.34, -.2), (.34, .22))): K.horn(UA, (1.62 + dx * .6, 1.0, dz), (1.86 + dx, 1.62 - i * .1, dz * 1.7 + .12), .17, O, 'metal', bend=(.12, 0, 0), n=5, seg=6)
    for x in (1, -1):   # つの（髪の 外がわ）
        K.horn(HEAD, (x * .5, 1.96, -.12), (x * .78, 2.72, .02), .17, B, 'metal', bend=(x * .22, 0, 0), n=7, seg=8); K.horn(HEAD, (x * .65, 2.3, -.07), (x * .79, 2.76, .03), .1, 1, bend=(x * .07, 0, 0), n=4, seg=6, neon=True)
        strap(K, x * .62, B, .2)
    K.slab(CHEST, [(0, -.34), (.3, .02), (.17, .16), (.12, .02), (.02, .36), (-.12, .1), (-.18, .2), (-.3, -.02)], .12, 1, 'metal', Matrix.Translation((0, .42, -.58)), bevel=0, neon=True); K.ring(CHEST, (0, .42, -.56), .44, .06, GD, rot=(90, 0, 0), seg=26); K.tube(CHEST, [(-.62, .42, -.55), (-.44, .42, -.56)], .07, B, 'suit'); K.tube(CHEST, [(.62, .42, -.55), (.44, .42, -.56)], .07, B, 'suit')
    belt(K, B, GD); boot(K, lambda c, n: lerp(rgb('8a2c14'), B, (c.y + 2.95) * 1.4), 'suit', sole=O); K.ring(LL, (.5, -2.06, 0), .57, .06, GD, seg=26); K.vein(LL, [(.3, -2.15, -.7), (.62, -2.35, -.7), (.4, -2.52, -.7), (.55, -2.75, -.7)], .055, 1); K.vein(LL, [(1.2, -2.2, .1), (1.2, -2.45, -.1), (1.2, -2.7, .1)], .055, 1)


def g_magnet(K):
    M, L, D = rgb('5b6370'), rgb('a4aebc'), rgb('2a2e36'); R, B, W = rgb('d8202c'), rgb('1f5fd8'), rgb('eef2f6')
    mitt(K, L, 'metal', 1.2, fuse=False); cuff(K, -.84, .14, .66, .62, M, bevel=.03)
    for y in (-.12, -.42, -.7): K.ring(LA, (1.5, y, 0), .67, .055, 1, neon=True, seg=28, rs=5)
    K.box(LA, (2.16, -.34, 0), (.14, .7, .5), D, bevel=.05)
    pad(K, D, 'metal', .6, .5)   # かたに 大きな U字 磁石（右が 赤、左が 青に なる ように 2色）
    n = 12; out = [(math.cos(math.pi * i / n) * .84, math.sin(math.pi * i / n) * .62) for i in range(n + 1)]; inn = [(math.cos(math.pi * i / n) * .5, math.sin(math.pi * i / n) * .3) for i in range(n, -1, -1)]
    Mx = Matrix.Translation((1.56, .92, 0)) @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4()
    K.slab(UA, out + [(-.84, -.2), (-.5, -.2)] + inn + [(.5, -.2), (.84, -.2)], .52, lambda c, nn: R if c.z < 0 else B, 'metal', Mx, bevel=.06)
    for z in (.67, -.67): K.box(UA, (1.56, .58, z), (.54, .28, .36), W, 'metal', bevel=.04)
    for x in (1, -1): strap(K, x * .55, D, .24); K.ball(HEAD, (x * .66, 1.6, .02), (.13, .3, .3), R if x > 0 else B, 'metal'); K.ball(HEAD, (x * .76, 1.6, .02), (.06, .17, .17), 1, neon=True)
    K.tube(HEAD, [(math.cos(math.radians(a)) * .7, 1.62 + math.sin(math.radians(a)) * .72, .04) for a in range(0, 181, 15)], .075, M, 'metal', seg=8)
    K.box(CHEST, (0, .34, -.56), (1.2, .5, .14), M, bevel=.06); K.ring(CHEST, (0, .34, -.66), .3, .075, L, rot=(90, 0, 0)); K.ball(CHEST, (0, .34, -.66), (.25, .25, .08), 1, neon=True); K.box(CHEST, (0, .34, .66), (1.1, .8, .26), M, bevel=.08); K.ring(CHEST, (0, .34, .8), .28, .06, 1, rot=(90, 0, 0), neon=True)
    belt(K, D, L, h=.24); boot(K, M, 'metal', sole=D, r=.6, s=1.1, fuse=False); K.box(LL, (.5, -2.4, -.6), (.6, .6, .14), L, bevel=.06); K.box(FOOT, (.5, -2.8, -.66), (1.0, .3, .5), L, bevel=.09)
    K.ring(LL, (.5, -2.14, 0), .6, .05, 1, neon=True, seg=28, rs=5)


def lf(K, p, at, d, ln, w, c, roll=0):
    H = rgb('8be060'); d = V(d).normalized(); x = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); z = x.cross(d); M = Matrix.Translation(V(at)) @ Matrix((x, d, z)).transposed().to_4x4() @ Matrix.Rotation(roll, 4, 'Y')
    K.slab(p, [(-.04, 0), (.04, 0), (w * .4, ln * .22), (w * .5, ln * .45), (w * .34, ln * .74), (0, ln), (-w * .34, ln * .74), (-w * .5, ln * .45), (-w * .4, ln * .22)], .07, lambda c_, n: lerp(c, H, .4 * (n.z > .5)), 'leaf', M, bevel=.02, seg=1)


def wrap(K, p, cx, y0, y1, r, turns, th=.085, ph=0, thorn=True):
    G, H = rgb('3f9a3a'), rgb('7ed957'); n = 30; P = [(cx + math.cos(ph + t * turns * 6.283 / n) * r, y0 + (y1 - y0) * t / n, math.sin(ph + t * turns * 6.283 / n) * r) for t in range(n + 1)]
    K.tube(p, P, [th * (.45 + min(1, i / 5, (n - i) / 5) * .55) for i in range(n + 1)], G, 'leaf', seg=6)
    for i in range(3, n, 4): q = V(P[i]); d = V((q.x - cx, 0, q.z)).normalized(); K.horn(p, q, q + d * .24 + V((0, .08, 0)), .06, rgb('c23a56'), n=2, seg=5)
    for i in (7, 20): q = V(P[i]); lf(K, p, q, V((q.x - cx, .3, q.z)), .5, .32, H, i)


def g_plant(K):
    W, D, G, H = rgb('8a6238'), rgb('553a20'), rgb('3f9a3a'), rgb('7ed957'); f = lambda c, n: lerp(D, W, n.y * .35 + .6 - .3 * abs(math.sin(c.x * 9 + c.y * 2)))
    K.loft(LA, [(.14, .54, .54, 1.5, 0, 3), (-.3, .56, .58, 1.5, 0, 3), (-.82, .52, .54, 1.5, 0, 3)], f, 'wood', seg=20); wrap(K, LA, 1.5, .16, -.8, .62, 2)
    K.box(HAND, (1.5, -1.0, 0), (1.0, .6, 1.08), f, 'wood', bevel=.2)
    for z in (-.4, -.13, .13, .4): K.tube(HAND, [(1.52, -1.2, z), (1.68, -1.5, z * 1.2), (1.5, -1.98, z * 1.4)], [.18, .15, .03], f, 'wood')
    K.tube(HAND, [(1.1, -1.0, -.42), (.98, -1.3, -.6), (1.0, -1.6, -.66)], [.18, .13, .03], f, 'wood'); K.fuse(HAND, 900, .035, 1)
    for i in range(9): a = i * .72; lf(K, UA, (1.54 + math.cos(a) * .3, 1.04 - .05 * (i % 3), math.sin(a) * .3), (math.cos(a), -.1 + .22 * (i % 2), math.sin(a)), .74, .5, [G, rgb('2c7a34'), H][i % 3], 0)
    # 右も 左も かたに 薔薇いろの 花
    c = V((1.62, 1.2, 0))
    for q in range(2):
        for i in range(6 - q):
            a = i / (6 - q) * 6.283 + q * .5; d = V((math.cos(a), .35 + q * .6, math.sin(a))).normalized(); x = V((-math.sin(a), 0, math.cos(a))); z = x.cross(d); M = Matrix.Translation(c) @ Matrix((x, d, z)).transposed().to_4x4(); s = 1.25 - q * .35
            K.slab(UA, [(-.06 * s, 0), (.06 * s, 0), (.19 * s, .24 * s), (.12 * s, .42 * s), (0, .47 * s), (-.12 * s, .42 * s), (-.19 * s, .24 * s)], .07, lambda c_, n: lerp(rgb('e0307a'), rgb('ff9ccc'), (c_ - c).length * 1.7), 'leaf', M, bevel=.025, seg=1)
    K.ball(UA, c + V((0, .14, 0)), .13, rgb('ffe14a'), 'leaf')
    for i in range(16):   # はっぱの かんむり（ひたいの まわり）
        a = i / 16 * 6.283; b = V((math.cos(a) * .64, 1.98 + .03 * (i % 2), math.sin(a) * .64)); lf(K, HEAD, b, (math.cos(a) * .7, 1, math.sin(a) * .7), .44 + .12 * (i % 3), .28, [G, H, rgb('2c7a34')][i % 3], 0)
    K.ring(HEAD, (0, 1.97, 0), .64, .06, D, 'wood', seg=24)
    K.tube(CHEST, [(-.98, 1.0, -.3), (-.6, .72, -.6), (-.1, .3, -.6), (.4, -.1, -.6), (.95, -.5, -.5)], [.05, .1, .1, .1, .05], G, 'leaf', seg=7); K.tube(CHEST, [(-.98, 1.0, .3), (-.4, .6, .6), (.3, 0, .6), (.95, -.5, .5)], [.05, .1, .1, .05], G, 'leaf', seg=7)
    for p, d, r in (((-.5, .64, -.62), (-.4, .9, -.6), 1), ((.1, .16, -.62), (.5, .7, -.6), 2), ((.6, -.24, -.62), (.2, .9, -.6), 3), ((0, .3, .6), (.3, .9, .6), 1)): lf(K, CHEST, p, d, .46, .3, H, r)
    K.tube(HIP, [(math.cos(a / 20 * 6.283) * 1.06, -.74 + .03 * math.sin(a * 1.9), math.sin(a / 20 * 6.283) * .6) for a in range(21)], .1, G, 'leaf', seg=7)
    for i in range(12): a = i / 12 * 6.283; lf(K, HIP, (math.cos(a) * 1.06, -.76, math.sin(a) * .6), (math.cos(a) * .4, -1, math.sin(a) * .4), .5, .34, [G, H][i % 2], 0)
    K.loft(LL, [(-2.08, .53, .53, .5, 0, 3), (-2.8, .56, .56, .5, 0, 3)], f, 'wood', seg=20); wrap(K, LL, .5, -2.1, -2.8, .62, 1.5, ph=1); K.ball(FOOT, (.5, -2.8, -.08), (.58, .26, .68), f, 'wood', u=18, v=10)
    for x, z in ((-.42, -.8), (-.02, -.96), (.4, -.8), (.62, -.2), (-.6, .1), (0, .72)): K.tube(FOOT, [(.5 + x * .4, -2.78, z * .4), (.5 + x, -2.86, z * .85), (.5 + x * 1.25, -2.96, z * 1.22)], [.2, .15, .04], f, 'wood')


def g_rock(K):
    A, B, C = rgb('a08c74'), rgb('86735e'), rgb('6d5d4d'); c = lambda: [A, B, C][K.rnd.randrange(3)]; AM = rgb('ffb52e')
    r = lambda p, x, y, z, a, b, d, n=18, col=None: K.rock(p, (x, y, z), (a, b, d), col or c(), npts=n)
    r(LA, 1.54, -.02, 0, .6, .4, .6, 22, B); r(LA, 1.6, -.5, -.14, .62, .42, .54, 22, A); r(LA, 1.42, -.52, .24, .56, .42, .46, 18)
    r(HAND, 1.52, -1.1, 0, .72, .52, .78, 26, A)
    for z in (-.55, -.18, .18, .55): r(HAND, 1.66, -1.56, z, .38, .28, .22, 16); r(HAND, 1.16, -1.44, z, .26, .32, .2, 14)
    r(HAND, 1.02, -1.06, -.6, .3, .44, .28, 16)
    r(UA, 1.6, .82, 0, .68, .46, .7, 26, A); r(UA, 1.76, .5, -.3, .4, .3, .34, 16, B); r(UA, 1.74, .5, .32, .4, .3, .34, 16, C)
    g = lambda p, b, d, l, w: K.gem(p, b, d, l, w, lambda q, n: lerp(AM, rgb('fff0a0'), n.y * .5 + .2), 'gem')
    g(UA, (1.7, 1.06, 0), (.4, 1, 0), .8, .2); g(UA, (1.9, .95, .28), (.8, 1, .4), .6, .16); g(UA, (1.9, .95, -.3), (.8, 1, -.4), .56, .15); g(LA, (2.06, -.1, .1), (1, .7, .2), .56, .16); g(LA, (2.08, -.44, -.2), (1, .3, -.3), .44, .13)
    for x in (1, -1): strap(K, x * .6, rgb('4a3826'), .2, 'cloth')
    r(CHEST, 0, .4, -.6, .5, .38, .2, 20, B); g(CHEST, (0, .42, -.74), (0, .05, -1), .3, .2); r(CHEST, .5, .46, .62, .42, .5, .26, 18, A); r(CHEST, -.45, .36, .62, .46, .5, .28, 18, B)
    for x in (1, -1): r(HEAD, x * .56, 2.02, 0, .2, .2, .26, 14, B); g(HEAD, (x * .6, 2.14, 0), (x * .5, 1, .05), .5, .13)
    for x in (.0, .34, -.34): r(HEAD, x, 2.0, -.6 + abs(x) * .3, .2, .13, .13, 12)
    for i in range(12): a = i / 12 * 6.283; r(HIP, math.cos(a) * 1.0, -.74, math.sin(a) * .56, .27, .17, .2, 12)
    g(HIP, (0, -.74, -.66), (0, .05, -1), .26, .16)
    r(LL, .52, -2.24, 0, .6, .32, .6, 20, B); r(LL, .54, -2.62, 0, .62, .32, .62, 20, A); r(FOOT, .54, -2.8, -.12, .66, .26, .82, 24, C)
    for x in (-.38, 0, .38): r(FOOT, .54 + x, -2.84, -.84, .22, .18, .26, 12)
    g(LL, (1.02, -2.3, .05), (1, .7, .1), .42, .13)


def g_ice(K):
    U, I, J = rgb('26436e'), rgb('8fdcff'), rgb('e4f9ff'); ic = lambda c, n: lerp(I, J, n.y * .45 + n.x * .15 - n.z * .25 + .3); S_ = rgb('cfe2f2')
    mitt(K, U, 'suit', 1.06); cuff(K, -.84, .06, .58, .6, U, 'suit')
    p = lambda pt, x, y, z, a, b, d, n=14, rot=None: K.rock(pt, (x, y, z), (a, b, d), ic, 'crystal', npts=n, bevel=.02, rot=rot)
    for z in (-.42, -.14, .14, .42): p(HAND, 1.72, -1.4, z, .32, .2, .15, 12)
    p(LA, 1.95, -.36, 0, .26, .5, .5, 16); K.gem(LA, (2.0, -.1, 0), (.5, 1, 0), .95, .19, ic); K.gem(LA, (1.98, -.3, .28), (.7, .9, .4), .7, .16, ic); K.gem(LA, (1.98, -.3, -.28), (.7, .9, -.4), .7, .16, ic); K.gem(LA, (2.05, -.6, 0), (.3, -1, 0), 1.25, .18, ic)
    p(UA, 1.6, .84, 0, .62, .38, .64, 20)
    for d, l in (((.5, 1, 0), 1.0), ((1, .9, -.5), .8), ((1, .9, .5), .8), ((.1, 1, -.5), .66), ((.1, 1, .5), .66)): K.gem(UA, (1.66, .98, d[2] * .5), d, l, .19, ic)
    for i in range(11):   # 氷の ティアラ
        a = math.radians(-172 + i * 16.4); q = 1 - abs(i - 5) / 5; K.gem(HEAD, (math.cos(a) * .64, 1.96, math.sin(a) * .64), (math.cos(a) * .3, 1, math.sin(a) * .3), .3 + .55 * q, .1 + .05 * q, ic)
    K.ring(HEAD, (0, 1.95, 0), .64, .06, S_, seg=28)
    K.loft(CHEST, [(.8, 1.02, .58, 0, 0, 5), (1.0, .86, .54, 0, 0, 4.5), (1.12, .6, .44, 0, 0, 3)], U, 'suit', seg=28)   # えり
    for i in range(12): a = i / 12 * 6.283; K.gem(CHEST, (math.cos(a) * .98, .82, math.sin(a) * .56), (math.cos(a) * .5, -1, math.sin(a) * .5), .34, .12, ic)
    K.gem(CHEST, (0, .62, -.6), (0, -1, -.05), .6, .2, 1, neon=True, n=6)
    belt(K, U, S_, 'suit')
    for i in range(14): a = i / 14 * 6.283; K.gem(HIP, (math.cos(a) * 1.06, -.78, math.sin(a) * .58), (math.cos(a) * .25, -1, math.sin(a) * .25), .5 + .25 * (i % 2), .15, ic)
    boot(K, U, 'suit', sole=I); p(LL, .5, -2.2, -.42, .46, .34, .28, 16); K.gem(LL, (.5, -2.2, -.6), (0, 1, -.35), .66, .17, ic); K.gem(LL, (1.0, -2.4, 0), (.6, 1, .1), .6, .15, ic); p(FOOT, .5, -2.78, -.62, .46, .22, .36, 16)


def g_volt(K):
    W, Y, D, C = rgb('eef1f5'), rgb('ffc814'), rgb('23262e'), rgb('c8702c')
    mitt(K, Y, 'suit', 1.1); K.box(HAND, (2.06, -1.0, 0), (.1, .34, .6), D, bevel=.04)
    cuff(K, -.84, .12, .6, .62, W, bevel=.03)
    for y in (-.06, -.34, -.62): K.ring(LA, (1.5, y, 0), .62, .075, C, seg=28)
    K.ring(LA, (1.5, .16, 0), .6, .06, 1, neon=True, seg=28); K.slab(LA, [(.1, .34), (-.2, -.02), (-.02, -.02), (-.1, -.34), (.2, .06), (.02, .06)], .1, 1, 'metal', Matrix.Translation((2.14, -.34, 0)) @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4(), bevel=0, neon=True)
    pad(K, Y, 'metal', .66, .5, bevel=.02); K.ring(UA, (1.54, .5, 0), .65, .07, D, seg=26); K.horn(UA, (1.8, .96, 0), (2.3, 1.42, 0), .2, W, 'metal', n=4, seg=6)
    for x in (1, -1):
        strap(K, x * .6, D, .22); K.ball(HEAD, (x * .66, 1.62, .02), (.13, .29, .29), Y, 'metal'); K.ball(HEAD, (x * .77, 1.62, .02), (.05, .17, .17), 1, neon=True); K.slab(HEAD, [(0, 0), (.26, .42), (.12, .4), (.3, .92), (-.12, .36), (.02, .38), (-.16, 0)], .11, Y, 'metal', Matrix.Translation((x * .74, 1.78, .1)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02)
        M = V((x * .46, .5, .74)); K.tube(CHEST, [M + V((0, -.6, 0)), M + V((x * .24, 1.0, .14))], .15, D, 'metal', seg=10)
        for i in range(7): K.ring(CHEST, M + V((x * .24 * i / 6 * .72, -.36 + i * .17, .14 * i / 6 * .72)), .23, .085, C, rot=(5, 0, -x * 9), seg=16, rs=6)
        K.ball(CHEST, M + V((x * .26, 1.2, .16)), .21, 1, neon=True, u=12, v=8)
    K.tube(HEAD, [(math.cos(math.radians(a)) * .7, 1.62 + math.sin(math.radians(a)) * .72, .04) for a in range(0, 181, 15)], .07, D, 'metal', seg=8)
    K.box(CHEST, (0, .4, -.56), (1.24, .62, .12), W, bevel=.06); K.slab(CHEST, [(.1, .38), (-.27, -.04), (-.02, -.04), (-.12, -.4), (.27, .08), (.02, .08)], .1, 1, 'metal', Matrix.Translation((0, .4, -.64)), bevel=0, neon=True); K.box(CHEST, (0, .4, .62), (1.0, .9, .24), D, bevel=.06)
    belt(K, Y, D); boot(K, W, 'suit', sole=Y); K.ring(LL, (.5, -2.06, 0), .57, .07, Y, seg=26); K.slab(LL, [(.08, .3), (-.18, 0), (-.02, 0), (-.08, -.3), (.18, .05), (.02, .05)], .1, 1, 'metal', Matrix.Translation((1.08, -2.42, 0)) @ Euler((0, math.pi / 2, 0)).to_matrix().to_4x4(), bevel=0, neon=True); K.box(FOOT, (.5, -2.76, -.68), (.9, .26, .4), Y, bevel=.09)


SL = rgb('58bc28')


def g_slime(K):
    """うでは まるごと スライム（のびる うでと おなじ 色・おなじ つや。絵は つけない）"""
    A, B, C = rgb('2f8a1c'), rgb('66d02e'), rgb('d6ffb0'); f = lambda c, n: lerp(lerp(A, B, n.y * .5 + .6), C, max(0, n.y * .62 - n.z * .45 + abs(n.x) * .1 - .52) * 2.4); k = 'goo'
    K.loft(UA, [(1.08, .2, .2, 1.42, 0), (.94, .46, .46, 1.48, 0, 2.4), (.6, .56, .56, 1.5, 0, 2.6), (.1, .47, .48, 1.5, 0, 2.4), (-.24, .42, .43, 1.5, 0)], SL, k); K.fuse(UA, 700, .045, 4)
    K.loft(LA, [(.26, .4, .41, 1.5, 0), (0, .45, .46, 1.5, 0), (-.4, .53, .55, 1.5, 0, 2.4), (-.84, .56, .58, 1.5, 0, 2.6)], SL, k); K.fuse(LA, 700, .045, 4)
    goofist(K, HAND, (1.5, -1.0, 0))
    def drip(p, x, y, z, l, r): K.tube(p, [(x, y + .1, z), (x, y - l * .4, z), (x, y - l * .8, z), (x, y - l, z)], [r * .5, r * .6, r * 1.05, r * .4], B, k, seg=9)
    # えりから たれる スライム
    K.loft(CHEST, [(.72, 1.04, .6, 0, 0, 4), (.92, 1.02, .6, 0, 0, 4), (1.08, .84, .54, 0, 0, 3.4), (1.17, .58, .46, 0, 0, 2.6)], B, k, seg=30)
    for x, z, l in ((-.8, -.56, .5), (-.45, -.57, .95), (-.1, -.57, .55), (.25, -.57, 1.15), (.62, -.57, .62), (.88, -.5, .9), (-.7, .56, .8), (-.2, .57, 1.1), (.3, .57, .6), (.75, .56, .95)): drip(CHEST, x, .74, z, l, .15)
    K.fuse(CHEST, 1700, .045, 3)
    # あたまの 上に ちびスライム
    K.ball(HEAD, (0, 2.42, 0), (.52, .36, .5), B, k, u=20, v=12); K.ball(HEAD, (0, 2.24, 0), (.66, .2, .64), B, k, u=20, v=10); K.horn(HEAD, (.04, 2.66, 0), (.12, 3.0, 0), .17, B, k, n=5, seg=9, bend=(-.05, 0, 0))
    for x, z, l in ((-.5, -.3, .3), (.52, .1, .4), (-.45, .35, .42), (.2, .58, .34)): drip(HEAD, x, 2.2, z, l, .1)
    K.fuse(HEAD, 1000, .04, 3)
    for x in (1, -1): K.ball(HEAD, (x * .19, 2.45, -.46), (.085, .12, .06), rgb('1c0630'), 'skin', u=10, v=8); K.ball(HEAD, (x * .19 + .03, 2.5, -.51), .035, 1, neon=True, u=6, v=5)
    K.loft(HIP, [(-.98, .9, .54, 0, 0, 4), (-.8, 1.06, .6, 0, 0, 4.5), (-.6, 1.04, .58, 0, 0, 4.5)], B, k, seg=30)
    for i in range(9): a = i / 9 * 6.283 + .3; drip(HIP, math.cos(a) * .96, -.9, math.sin(a) * .52, .3 + .2 * (i % 3), .13)
    K.fuse(HIP, 900, .045, 3)
    K.loft(LL, [(-2.06, .5, .5, .5, 0, 3), (-2.4, .54, .54, .5, 0, 3), (-2.86, .6, .62, .5, 0, 2.6)], B, k, seg=24); K.fuse(LL, 500, .045, 3); K.ball(FOOT, (.5, -2.86, -.1), (.72, .22, .84), B, k, u=22, v=12); K.fuse(FOOT, 500, .045, 3)
    for o in [o for p, L in K.objs.items() for o in L if o['kind'] == k and p not in (UA, LA, HAND)]: K.paint(o, f)


def goofist(K, part, c):
    """まるい げんこつ。手首（+Y）が ふとい うでに そのまま つながる"""
    x, y, z = c; K.loft(part, [(y + .3, .5, .52, x, z), (y + .16, .55, .57, x, z, 2.3), (y - .12, .62, .64, x, z, 2.6), (y - .4, .52, .56, x, z, 2.6)], SL, 'goo')
    for i, q in enumerate((-.42, -.14, .14, .42)): K.ball(part, (x + .06, y - .46 - (.05 if i in (1, 2) else 0), z + q), (.36, .24, .19), SL, 'goo')
    K.ball(part, (x - .44, y - .16, z - .38), (.2, .34, .22), SL, 'goo', rot=(14, 0, -8)); K.fuse(part, 1300, .04, 4)


def goofx(K):
    """のびる うでの こぶし（GooFist：手首が 原点、先が -Y）と、つなぎの たま（GooBall）"""
    goofist(K, 'GooFist', (0, -.3, 0)); K.ball('GooBall', (0, 0, 0), .5, SL, 'goo', u=20, v=14)


def g_wind(K):
    N, T, S, G = rgb('263040'), rgb('35d6ae'), rgb('7a8aa2'), rgb('9ff5dd'); LT = rgb('5a4636')
    mitt(K, N, 'suit', 1.03); cuff(K, -.84, .06, .56, .6, S, bevel=.03); K.ring(LA, (1.5, .06, 0), .6, .055, 1, neon=True, seg=28); K.ring(LA, (1.5, -.74, 0), .57, .06, T, seg=26)
    for i in range(4): K.slab(LA, [(0, -.14), (.8 - i * .12, .36), (.18, .16)], .08, T if i % 2 else G, 'metal', Matrix.Translation((1.96, .02 - i * .22, .06)), bevel=.018, seg=1)
    pad(K, S, 'metal', .63, .52, bevel=.02)
    for i in range(4): K.slab(UA, [(0, -.12), (.86 - i * .14, .3), (.2, .16)], .08, T if i % 2 else rgb('2f3c50'), 'metal', Matrix.Translation((1.8, 1.0 - i * .16, -.24 + i * .16)), bevel=.018, seg=1)
    K.ring(CHEST, (0, 1.08, -.02), .56, .2, T, 'cloth', rot=(8, 0, 0), ry=.8, seg=22, rs=8); K.ring(CHEST, (0, .92, -.05), .64, .17, T, 'cloth', rot=(14, 0, 4), ry=.75, seg=22, rs=8)
    tail(K, .2, 2.3, .5, -.2, 0, T, G); tail(K, -.22, 1.8, .44, -.75, 2, T, G)
    K.box(CHEST, (0, .4, .66), (.9, .9, .26), N, bevel=.07)
    for x in (1,):   # きかいの つばさ（はばたく ように 体と べつの 部品。左は うつして つくる）
        root = V((x * .36, .6, .74)); el = V((x * 1.35, 1.4, 1.1)); tip = V((x * 2.1, 2.05, 1.2)); K.box(WING, root, (.36, .7, .3), S, bevel=.07); K.tube(WING, [root, el], [.16, .13], S, 'metal', seg=8); K.ball(WING, el, .2, S, 'metal', u=10, v=8); K.tube(WING, [el, tip], [.13, .06], S, 'metal', seg=8)
        for i in range(8):
            t = i / 7; b = root.lerp(el, min(1, .35 + t * 1.3)) if t < .5 else el.lerp(tip, (t - .5) * 2); a = math.radians(-62 + t * 116); d = V((x * math.cos(a), math.sin(a), .18)).normalized(); ln = 1.2 + 1.0 * math.sin(math.pi * (.25 + t * .55)); w = V((0, 0, 1)).cross(d).normalized() * -x; M = Matrix.Translation(b + V((0, 0, .035 * i))) @ Matrix((w, d, w.cross(d))).transposed().to_4x4()
            K.slab(WING, [(-.15, 0), (.15, 0), (.21, ln * .6), (.02, ln), (-.18, ln * .72)], .07, rgb('33425a'), 'metal', M, bevel=.018, seg=1); K.slab(WING, [(.14, ln * .1), (.18, ln * .1), (.24, ln * .6), (.02, ln * 1.03), (0, ln * .94), (.16, ln * .6)], .09, 1, 'metal', M, bevel=0, neon=True)
    for x in (1, -1):
        for i in range(3): K.slab(HEAD, [(0, 0), (.24, .1), (.42 - i * .06, .74 - i * .12), (.05, .42)], .09, G if i == 1 else T, 'metal', Matrix.Translation((x * .62, 1.72 - i * .14, .06 + i * .12)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.018, seg=1)
        K.ball(HEAD, (x * .64, 1.62, .02), (.1, .2, .2), S, 'metal')
    belt(K, LT, T, 'cloth'); boot(K, N, 'suit', sole=T); K.ring(LL, (.5, -2.06, 0), .57, .06, S, seg=26)
    for i in range(3): K.slab(LL, [(0, -.12), (.66 - i * .12, .42), (.14, .2)], .08, T if i % 2 == 0 else G, 'metal', Matrix.Translation((.94, -2.24 - i * .2, .14)), bevel=.018, seg=1)


def tail(K, x0, L, w, dy, ph, c0, c1, rag=False):
    bm = bmesh.new(); R = []; n = 12
    for i in range(n + 1):
        t = i / n; z = .5 + L * t; y = 1.0 + dy * t + .18 * math.sin(t * 7 + ph); x = x0 + .15 * math.sin(t * 5 + ph); ww = w * (1 + t * .5) * (1 if i < n else .5) * ((.75 + .25 * (i % 2)) if rag else 1); R.append([bm.verts.new((x + s * .12, y + s * .5 * ww, z + (.12 if s and i == n else 0))) for s in (-1, 0, 1)])
    for a, b in zip(R, R[1:]):
        for j in (0, 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    c = lambda q, nn: lerp(c0, c1, (q.z - .7) * .5); o = K.add(CHEST, bm, c, 'cloth'); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .07; K.apply(o); K.paint(o, c)


def g_galaxy(K):
    A, B, S, O = rgb('1c1c5a'), rgb('5a2a9a'), rgb('d2dbe8'), rgb('e8b13a'); f = lambda c, n: lerp(A, B, .5 + .5 * math.sin(c.x * 2.6 + c.y * 1.9)); k = 'star'
    mitt(K, rgb('4a3aa0'), k, 1.08); cuff(K, -.84, .1, .6, .63, S, bevel=.03); K.ring(LA, (1.5, .1, 0), .62, .08, O, seg=28); K.ring(LA, (1.5, -.76, 0), .6, .08, O, seg=28); K.box(LA, (2.1, -.34, 0), (.14, .46, .4), O, bevel=.05); K.ball(LA, (2.19, -.34, 0), (.06, .15, .15), 1, neon=True, u=10, v=8)
    K.ball(UA, (1.58, .84, 0), (.72, .46, .74), f, k, u=22, v=14); K.ring(UA, (1.62, .74, 0), .82, .09, O, rot=(8, 0, -20), seg=30, ry=.4)
    for x in (1, -1): strap(K, x * .6, A, .22, k)
    K.ball(CHEST, (0, .42, -.56), (.36, .36, .14), f, k, u=18, v=12); K.ring(CHEST, (0, .42, -.6), .42, .06, O, rot=(90, 0, 0), seg=28)
    K.slab(CHEST, [((.27 if i % 2 == 0 else .1) * math.sin(i * math.pi / 4), (.27 if i % 2 == 0 else .1) * math.cos(i * math.pi / 4)) for i in range(8)], .1, 1, 'metal', Matrix.Translation((0, .42, -.7)), bevel=0, neon=True)
    # 短い マント（星ぞら）
    bm = bmesh.new(); R = []
    for i in range(9):
        t = i / 8; R.append([bm.verts.new(((j / 6 - .5) * (1.7 + t * .9), 1.05 - t * 2.3, .6 + t * .75 + .07 * math.sin(j * 1.9 + t * 5))) for j in range(7)])
    for a, b in zip(R, R[1:]):
        for j in range(6): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    o = K.add(CHEST, bm, f, k); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .07; K.apply(o); K.paint(o, f)
    K.ring(HEAD, (0, 2.66, 0), .62, .06, 1, neon=True, rot=(12, 0, 0), seg=32)   # 頭の 上の 光の 輪
    for i in range(4): a = i / 4 * 6.283 + .4; K.ball(HEAD, (math.cos(a) * .62, 2.66 - math.sin(a) * .13, math.sin(a) * .62), .12, O, 'metal', u=10, v=8)
    belt(K, O, S); K.ball(HIP, (0, -.72, -.68), (.11, .11, .06), 1, neon=True, u=10, v=7)
    boot(K, f, k, sole=O); K.loft(LL, [(-2.0, .59, .61, .5, 0, 4), (-2.28, .6, .62, .5, 0, 4)], S, 'metal', seg=24, sub=1, bevel=.02); K.ring(LL, (.5, -2.3, 0), .6, .06, O, seg=26)
    orbit(K, 1, rgb('f07adc'), rgb('b04ab0'), rgb('ffd9f4')); orbit(K, 2, rgb('5ab6ff'), rgb('2f7ad0'), None, .26); orbit(K, 3, rgb('ffb446'), rgb('d9822a'), rgb('ffe7b0'), .28)


def g_shadow(K):
    B, P, V_ = rgb('1f1829'), rgb('8a48d8'), rgb('5a2a86'); f = lambda c, n: lerp(B, rgb('3a2e4e'), n.y * .4 + .3)
    K.box(HAND, (1.5, -1.0, 0), (.98, .58, 1.06), f, 'suit', bevel=.18); C = []
    for z in (-.4, -.13, .13, .4): a, b, c = V((1.52, -1.18, z)), V((1.64, -1.42, z * 1.12)), V((1.58, -1.6, z * 1.2)); K.tube(HAND, [a, b, c], [.16, .15, .12], B, 'suit'); C.append((c, V((1.34, -2.1, z * 1.35)), V((.12, 0, 0))))
    K.box(HAND, (1.06, -1.04, -.38), (.26, .5, .3), B, 'suit', rot=(16, 0, -10), bevel=.1); K.fuse(HAND, 900, .035, 2)
    for a, t, m in C: K.horn(HAND, a, t, .1, 1, bend=m, n=5, seg=6, neon=True)
    cuff(K, -.84, .16, .57, .6, f, 'suit')
    for y in (.08, -.2, -.5, -.76): K.ring(LA, (1.5, y, 0), .6, .07, V_ if y < .05 else P, 'cloth', rot=(6, 0, 7), seg=24)
    K.vein(LA, [(2.2, .02, -.1), (2.2, -.25, .1), (2.2, -.45, -.1), (2.2, -.72, .05)], .05, 1)
    for i in range(3): K.horn(UA, (1.7, .94 - i * .18, .06), (2.36 - i * .1, 1.36 - i * .34, .12), .24 - i * .03, B, 'metal', n=5, seg=5, bend=(.05, .12, 0))
    pad(K, f, 'suit', .6, .56)
    K.ring(CHEST, (0, 1.08, -.02), .58, .22, P, 'cloth', rot=(8, 0, 0), ry=.8, seg=22, rs=8); K.ring(CHEST, (0, .9, -.05), .66, .19, V_, 'cloth', rot=(16, 0, -5), ry=.75, seg=22, rs=8)
    tail(K, .22, 2.5, .52, .4, 0, P, rgb('3a1660'), True); tail(K, -.2, 2.0, .46, -.25, 1.8, P, rgb('3a1660'), True); tail(K, .02, 1.4, .4, .1, 3.4, V_, rgb('2a0f48'), True)
    for x in (1, -1): strap(K, x * .55, B, .18)
    # はちがね（ひたい）と 結び目
    K.loft(HEAD, [(1.86, .63, .64, 0, 0, 2.4), (2.08, .62, .63, 0, 0, 2.4)], B, 'cloth', seg=30, sub=1); K.box(HEAD, (0, 1.97, -.65), (.62, .24, .1), rgb('8c86a0'), 'metal', bevel=.04)
    K.slab(HEAD, [(-.22, .02), (0, -.06), (.22, .02), (0, .1)], .06, 1, 'metal', Matrix.Translation((0, 1.96, -.71)), bevel=0, neon=True)
    for s, l in ((.5, 1.0), (-.35, .8)): K.tube(HEAD, [(s * .1, 1.97, .62), (s * .5, 2.05, .95), (s * .6, 1.9, 1.25), (s * .9, 2.05, .7 + l)], [.09, .11, .1, .02], P, 'cloth', seg=5)
    belt(K, V_, B, 'cloth'); K.slab(HIP, [(-.26, 0), (.26, 0), (.2, -.8), (.04, -.6), (-.07, -.9), (-.22, -.66)], .08, V_, 'cloth', Matrix.Translation((0, -.76, -.6)), bevel=.02, seg=1)
    boot(K, f, 'suit', sole=V_)
    for y in (-2.12, -2.4, -2.66): K.ring(LL, (.5, y, 0), .58, .065, V_, 'cloth', rot=(5, 0, -6), seg=24)
    K.vein(LL, [(1.2, -2.15, -.1), (1.2, -2.4, .12), (1.2, -2.7, -.05)], .05, 1)


for n_ in 'beast flame magnet plant rock ice volt slime wind galaxy shadow'.split(): ALL['g_' + n_] = (globals()['g_' + n_], ALL[n_][1])
ALL['goofx'] = (goofx, 'ffffff')
