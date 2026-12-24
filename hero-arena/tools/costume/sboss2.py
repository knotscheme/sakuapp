"""新ヒロイン編の ボス 3体：ノイズキング・マンティス・クイーン・クラックジェスター"""
from sboss import *
from girls import smooth, sheet


def noiseking(K):
    I1, I2, I3 = rgb('403c39'), rgb('78695c'), rgb('201d1d'); G, G2 = rgb('d6a24c'), rgb('7a5226'); ST, BN = rgb('9a968e'), rgb('e8dcc0'); D = rgb('121114'); f = lambda c, n: lerp(I3, I2, .42 + n.y * .3 - n.z * .28 + .07 * math.sin(c.x * 17 + c.y * 23)); g = lambda c, n: lerp(G2, G, .6 + n.y * .3 - n.z * .35)
    def spk(p, M, r, neon=False):   # スピーカー（-Z が おもて）
        e = [math.degrees(a) for a in (M @ Matrix.Rotation(math.pi / 2, 4, 'X')).to_euler()]; at = lambda z: tuple(M @ V((0, 0, z)))
        K.ring(p, at(0), r, r * .13, ST, rot=e, seg=22, rs=6); K.tube(p, [at(.02), at(-.01)], [r * .96] * 2, I3, 'metal', seg=20); K.ring(p, at(-.02), r * .66, r * .08, I1, rot=e, seg=18, rs=5); K.ball(p, at(-.02), (r * .3,) * 3, 1 if neon else I2, 'metal', u=12, v=8, neon=neon)
    def cab(p, c, s, rot=(0, 0, 0)):   # スピーカーの 箱と 金の かど
        K.box(p, c, s, f, 'metal', rot=rot, bevel=.04); m = T(*c, *rot)
        for x in (1, -1):
            for y in (1, -1):
                for z in (1, -1): K.box(p, tuple(m @ V((x * s[0] * .46, y * s[1] * .46, z * s[2] * .46))), (.15, .15, .15), g, rot=rot, bevel=.025, seg=1)
    # たるの 体（ジュークボックス）
    K.loft(CHEST, [(-.98, .82, .66), (-.8, .98, .8), (-.3, 1.08, .92), (.3, 1.08, .92), (.7, 1.0, .82), (.98, .74, .62), (1.08, .5, .46)], f, 'metal', seg=30)
    for y, r, q, h in ((-.82, 1.0, .82, .06), (.74, 1.0, .82, .06), (1.0, .74, .62, .08)): K.tube(CHEST, [(math.cos(a) * r, y, math.sin(a) * q) for a in [math.tau * i / 36 for i in range(37)]], h, g, 'metal', seg=7)
    for x in (1, -1):
        K.tube(CHEST, smooth([(x * .74, -.8, -.6), (x * .8, 0, -.68), (x * .72, .72, -.6)], 5), .055, g, 'metal', seg=6)
        K.box(CHEST, (x * .93, .42, -.5), (.24, .4, .06), g, rot=(0, x * -48, 0), bevel=.02); K.box(CHEST, (x * .945, .42, -.515), (.16, .31, .05), D, rot=(0, x * -48, 0), bevel=.01); K.box(CHEST, (x * .86, -.06, -.64), (.3, .1, .06), 1, rot=(0, x * -40, 0), bevel=.01, seg=1, neon=True)
        for y in (-.34, -.6): cyl(K, CHEST, (x * .88, y, -.56), .1, .09, g, rot=(90, x * -44, 0), seg=14)
        bolts(K, CHEST, [(x * math.sin(a) * 1.0, -.82, -math.cos(a) * .88) for a in (.2, .6, 1.0, 1.4)], .045, I3)
    # むねの われた スピーカー
    m = T(0, -.06, -.9); spk(CHEST, m, .62); K.ball(CHEST, (0, -.06, -1.02), (.2, .2, .13), 1, neon=True, u=16, v=10)
    for i, a in enumerate((25, 78, 140, 205, 262, 318)):
        P = [V((0, -.06, -1.0))]; 
        for j in range(1, 4): P.append(V((math.cos(R_(a + (9 if j % 2 else -5))) * .19 * j, -.06 + math.sin(R_(a + (9 if j % 2 else -5))) * .19 * j, -1.0 + .02 * j)))
        K.tube(CHEST, P, [.06, .045, .035, .008], 1, seg=5, neon=True)
    # せなか：コードの マント
    for r in range(2):
        for i in range(13):
            t = i / 12 * 2 - 1; l = 2.5 + .35 * math.sin(i * 2.7 + r); K.tube(CHEST, smooth([(t * .8, .72 - r * .1, .72), (t * 1.08, .1, 1.02 + r * .1), (t * 1.16, -l * .55, 1.08 + r * .1 + .08 * math.sin(i)), (t * 1.2 + .06 * math.sin(i * 3), -l, 1.0 + .1 * r)], 4), .062, lerp(D, I2, (i % 3) * .2), 'cloth', seg=6)
            if i % 3 == 1: K.box(CHEST, (t * 1.2 + .06 * math.sin(i * 3), -l - .05, 1.0 + .1 * r), (.12, .18, .1), g, bevel=.02)
    sheet(K, CHEST, [[(t * (.85 + .3 * u), .7 - u * (2.6 + .3 * math.sin(t * 13)), .82 + .22 * math.sin(u * 3) + .05 * math.sin(t * 16)) for t in [i / 14 * 2 - 1 for i in range(15)]] for u in [j / 6 for j in range(7)]], lambda c, n: lerp(D, I1, .4 + .3 * math.sin(c.x * 14)), 'cloth', .04)
    # かた：のこぎり刃の レコード
    m = T(1.74, 1.02, -.1, 0, 0, -52); N = 22; P = []
    for i in range(N): a = math.tau * i / N; P += [(math.cos(a) * .68, math.sin(a) * .68), (math.cos(a + .12) * .84, math.sin(a + .12) * .84)]
    face = m @ T(0, 0, 0, 90); K.slab(UA, P, .05, rgb('c8c6c0'), 'metal', face, bevel=.008, seg=1); K.tube(UA, [m @ V((0, .055, 0)), m @ V((0, -.055, 0))], [.67, .67], rgb('0c0b0e'), 'metal', seg=30); e = [math.degrees(a) for a in m.to_euler()]
    for r in (.55, .46, .37): K.ring(UA, tuple(m @ V((0, .05, 0))), r, .014, I2, rot=e, seg=28, rs=4)
    K.tube(UA, [m @ V((0, .07, 0)), m @ V((0, -.07, 0))], [.24, .24], g, 'metal', seg=20); K.horn(UA, m @ V((0, .05, 0)), m @ V((0, .4, 0)), .09, g, 'metal', n=3, seg=10)
    K.ball(UA, (1.42, .7, 0), (.42, .34, .44), f, 'metal'); cab(UA, (1.52, .26, 0), (.6, .52, .6)); spk(UA, T(1.52, .26, -.32), .2); spk(UA, T(1.84, .26, 0, 0, -90), .2)
    cyl(K, LA, (1.5, .02, 0), .17, .5, g, rot=(0, 0, 90), seg=14); cab(LA, (1.54, -.42, 0), (.84, .8, .86)); spk(LA, T(1.54, -.5, -.45), .28, True); spk(LA, T(1.54, -.16, -.45), .1); spk(LA, T(1.98, -.42, 0, 0, -90), .3)
    K.box(HAND, (1.52, -1.04, 0), (.66, .36, .68), f, bevel=.06); spk(HAND, T(1.88, -1.04, 0, 0, -90), .15); [K.box(HAND, (1.4, -1.3, z), (.5, .26, .16), ST if i % 2 else I2, bevel=.04) for i, z in enumerate((-.27, -.09, .09, .27))]; K.box(HAND, (1.12, -1.12, -.3), (.2, .4, .2), I2, rot=(20, 0, 0), bevel=.04)
    # こし・あし
    K.box(HIP, (0, -1.0, 0), (.86, .56, .74), f, bevel=.08); K.box(HIP, (0, -.96, -.39), (.36, .16, .05), g, bevel=.015); [K.tube(HIP, smooth([(t * .36, -1.1, -.3), (t * .42 + .05, -1.5, -.36), (t * .3, -1.8 - .12 * (i % 2), -.3)], 3), .035, D, 'cloth', seg=5) for i, t in enumerate((-1, -.3, .4, 1))]
    K.box(UL, (.54, -1.32, 0), (.6, .72, .66), f, rot=(0, 0, 4), bevel=.07); K.box(UL, (.55, -1.24, -.35), (.34, .2, .05), g, bevel=.015); cyl(K, UL, (.54, -1.78, 0), .17, .52, g, rot=(0, 0, 90), seg=14)
    cab(LL, (.56, -2.02, 0), (.5, .36, .52)); spk(LL, T(.56, -2.02, -.28), .13); cab(LL, (.58, -2.5, 0), (.82, .56, .82)); spk(LL, T(.58, -2.5, -.43), .24, True); spk(LL, T(1.0, -2.5, 0, 0, -90), .2)
    K.box(FOOT, (.58, -2.88, -.06), (.74, .2, .86), f, bevel=.05); [K.box(FOOT, (.58 + i * .25, -2.93, -.6), (.2, .16, .38), ST if i else I2, rot=(-8, 0, 0), bevel=.05) for i in (-1, 0, 1)]
    # あたま：ラッパの 口（きば）・緑の 目・マイクの かんむり
    K.tube(HEAD, [(0, 1.2, .2), (0, 1.5, .5), (0, 1.62, .2)], [.24, .22, .3], g, 'metal', seg=14); K.tube(HEAD, [(0, 1.62, .3), (0, 1.62, .0), (0, 1.6, -.22), (0, 1.58, -.38), (0, 1.57, -.44)], [.26, .32, .46, .66, .74], g, 'metal', seg=24)
    for i in range(10): a = math.tau * i / 10; K.ball(HEAD, (math.cos(a) * .6, 1.58 + math.sin(a) * .6, -.45), (.2, .3, .1), g, 'metal', rot=(0, 0, math.degrees(a)), u=14, v=10)
    K.tube(HEAD, [(0, 1.5, -.4), (0, 1.5, -.575)], [.4, .5], lambda c, n: lerp(rgb('200608'), rgb('6a1a18'), max(0, (V((c.x, c.y - 1.5, 0)).length - .2) * 2.4)), 'skin', seg=24); K.ring(HEAD, (0, 1.5, -.575), .47, .06, rgb('8a2a22'), 'skin', rot=(90, 0, 0), seg=26)
    for i in range(18): a = math.tau * i / 18; K.horn(HEAD, (math.cos(a) * .46, 1.5 + math.sin(a) * .46, -.6), (math.cos(a) * (.25 if i % 2 else .3), 1.5 + math.sin(a) * (.2 if i % 2 else .26), -.68), .055, BN, 'metal', n=3, seg=6)
    for x in (1, -1): K.slab(HEAD, [(x * .1, -.05), (x * .34, .07), (x * .32, -.08), (x * .18, -.12)][::x], .1, 1, 'metal', T(0, 2.06, -.55, 14), bevel=0, seg=1, neon=True); K.box(HEAD, (x * .24, 2.12, -.58), (.4, .09, .14), G2, rot=(0, 0, x * 26), bevel=.03)
    K.tube(HEAD, [(0, 2.16, -.02), (0, 2.34, -.02)], [.46, .5], f, 'metal', seg=24); K.ring(HEAD, (0, 2.34, -.02), .5, .045, g, seg=24)
    for i in range(7):
        a = math.tau * i / 7 - math.pi / 2; b = V((math.cos(a) * .46, 2.34, -.02 + math.sin(a) * .46)); l = .2 if i in (0, 1, 6) else .1; e = b + V((math.cos(a) * .18, l, math.sin(a) * .14)); K.tube(HEAD, [b, e], .04, ST, 'metal', seg=6); K.tube(HEAD, [e - V((0, .02, 0)), e + V((0, .1, 0)), e + V((0, .24, 0)), e + V((0, .32, 0))], [.1, .13, .13, .06], ST, 'metal', seg=12); K.ring(HEAD, tuple(e + V((0, .12, 0))), .135, .02, I1, seg=12, rs=4)


def mantis(K):
    E1, E2, E3 = rgb('23573f'), rgb('56a87c'), rgb('102a20'); BN, B2 = rgb('efe8d6'), rgb('a89a80'); BR = rgb('5a4634'); f = lambda c, n: lerp(E3, E2, .36 + n.y * .32 - n.z * .3); fl = lambda c, n: lerp(rgb('2c231c'), rgb('7a6248'), .5 + .3 * math.sin(c.y * 34) + n.y * .1); bn = lambda c, n: lerp(B2, BN, .7 + n.y * .3 - n.z * .15); gl = 'gloss'
    # 体：ほそい くびれ、うろこの 甲
    K.loft(CHEST, [(-.94, .36, .28), (-.6, .32, .26), (-.2, .4, .32), (.2, .56, .4), (.6, .68, .4), (.88, .5, .32), (1.06, .22, .22)], fl, 'suit', seg=22)
    K.loft(CHEST, [(.06, .5, .4, 0, -.06), (.26, .62, .5, 0, -.08), (.52, .7, .46, 0, -.04), (.8, .62, .36), (.96, .4, .28)], f, gl, seg=26); [K.ball(CHEST, (x * .27, .42, -.36), (.29, .27, .22), f, gl) for x in (1, -1)]; K.fuse(CHEST, 2200, .03, 3)
    for i, (y, w) in enumerate(((.02, .56), (-.22, .5), (-.46, .5), (-.7, .56))): K.slab(CHEST, [(-w * .8, .14), (0, .1), (w * .8, .14), (w * .62, -.12), (0, -.26), (-w * .62, -.12)], .1, f, gl, T(0, y, -.33 + .01 * i, -6), bevel=.035)
    K.gem(CHEST, (0, .4, -.5), (0, 0, -1), .2, .1, 1, neon=True, n=4)
    # はら：うしろへ のびる ふし（光る 点）
    P = [V(p) for p in ((0, -.7, .3), (0, -.8, .8), (0, -1.0, 1.3), (0, -1.25, 1.8), (0, -1.55, 2.25), (0, -1.9, 2.6))]; R = [.3, .46, .54, .5, .38, .14]; K.tube(HIP, P, R, fl, 'suit', seg=16, flatz=.9)
    for i in range(1, 6):
        d = (P[i] - P[i - 1]).normalized(); c = P[i].lerp(P[i - 1], .35); rx = math.degrees(math.atan2(-d.y, d.z)); K.ball(HIP, c + V((0, .1, 0)), (R[i - 1] * .7 + R[i] * .5, R[i] * .9 + .08, .36), f, gl, rot=(rx, 0, 0), u=20, v=12)
        for x in (1, -1): K.ball(HIP, c + V((x * (R[i - 1] * .55 + R[i] * .5), -.1, 0)), (.07, .06, .1), 1, neon=True, u=10, v=7)
    [K.horn(HIP, P[-1], P[-1] + V((x * .16, -.3, .34)), .1, BN, 'metal') for x in (1, 0, -1)]
    # 羽 4まい（やぶれ・光る すじ）
    for x in (1, -1):
        for a0, L, w, y, z in ((38, 2.5, .62, .7, .46), (-10, 2.1, .56, .3, .5)):
            m = T(x * .16, y, z, 0, x * -20, 0) @ Matrix.Diagonal((x, 1, 1, 1)) @ T(0, 0, 0, 0, 0, a0); n = 16
            up = [(L * t, w * .62 * math.sin(math.pi * min(1, t * .94 + .06) ** .8) + .03) for t in [i / n for i in range(n + 1)]]; lo = [(L * t, -w * .72 * math.sin(math.pi * t ** 1.35) * (1 - (.34 if i % 5 == 2 else .14 if i % 5 == 3 else 0) * (t > .35)) - .03) for i, t in [(i, i / n) for i in range(n + 1)]]
            sheet(K, CHEST, [[tuple(m @ V((*V(a).lerp(V(b), u), .05 * math.sin(u * 3.1)))) for u in (0, .3, .6, 1)] for a, b in zip(up, lo)], lambda c, nn: lerp(rgb('356e52'), rgb('a4d2ac'), min(1, max(0, .3 + .3 * math.sin(c.x * 5 + c.y * 4)))), 'leaf', .03)
            K.tube(CHEST, [m @ V((*q, 0)) for q in up], [.07 - .05 * i / n for i in range(n + 1)], E1, gl, seg=6)
            for k, (t, u) in enumerate(((.42, .5), (.6, .35), (.78, .5), (.9, .2), (.95, .6))): i = int(t * n); q = V(up[i]).lerp(V(lo[i]), u); K.tube(CHEST, [m @ V((.1, 0, -.03)), m @ V((q.x * .5, q.y * .32, -.03)), m @ V((*q, -.03))], [.013, .012, .005], 1, seg=4, neon=True)
        # 骨の 花びらの かた
        K.slab(CHEST, [(-.12, -.1), (.1, -.36), (.5, -.44), (.86, -.2), (1.02, .3), (1.0, .78), (.72, .36), (.5, .3), (.34, .56), (.2, .22), (-.06, .2)], .14, bn, 'metal', T(x * .5, .84, -.26, -10, x * -22, 0) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.045)
    hips(K, f, gl, .74, tris=460)
    for a, w, l in ((66, .62, .84), (-66, .62, .84), (118, .56, .7), (-118, .56, .7)): m = T(0, 0, 0, 0, a, 0) @ T(0, -.62, -.42, 26); K.slab(HIP, [(-w * .3, .06), (w * .3, .06), (w * .56, -l * .45), (w * .3, -l * .82), (0, -l), (-w * .3, -l * .82), (-w * .56, -l * .45)], .09, bn, 'metal', m, bevel=.03); [K.tube(HIP, [m @ V((0, 0, -.055)), m @ V((q * w * .2, -l * .4, -.055)), m @ V((q * w * .34, -l * .7, -.055))], [.025, .02, .006], E1, gl, seg=4) for q in (-1, 0, 1)]
    K.slab(HIP, [(-.2, .1), (.2, .1), (.17, -.4), (0, -.74), (-.17, -.4)], .1, f, gl, T(0, -.7, -.42, 6), bevel=.035)
    for x, y, s in ((-.34, -1.0, 1), (.32, -.96, 1.1), (-.12, -1.34, .95)):   # まゆと 糸
        K.tube(HIP, [(x * .8, -.62, -.44), (x, y + .16, -.52)], .014, BN, 'cloth', seg=4); K.tube(HIP, [(x, y + .2 * s, -.52), (x, y + .1 * s, -.54), (x, y, -.54), (x, y - .12 * s, -.53), (x, y - .22 * s, -.52)], [.03, .1 * s, .12 * s, .1 * s, .02], lambda c, n: lerp(B2, BN, .5 + .4 * math.sin(c.y * 70)), 'cloth', seg=10); K.tube(HIP, [(x, y - .2, -.52), (x * 1.5, y - .42, -.46), (x * .6, y - .52, -.46)], .011, BN, 'cloth', seg=4)
    # うで：大鎌
    K.ball(UA, (1.42, .78, 0), (.34, .22, .36), f, gl, rot=(0, 0, -18)); K.loft(UA, [(.86, .16, .18, 1.42, 0), (.5, .25, .27, 1.46, 0), (.1, .21, .23, 1.5, 0), (-.14, .13, .14, 1.5, 0)], f, gl); K.ball(UA, (1.5, -.14, 0), (.17, .16, .17), fl, 'suit')
    K.loft(LA, [(.06, .14, .15, 1.5, 0), (-.2, .25, .29, 1.52, 0), (-.55, .22, .25, 1.52, 0), (-.82, .12, .13, 1.5, 0)], f, gl); [K.horn(LA, (1.66, -.15 - i * .2, .1), (1.92, -.02 - i * .2, .22), .07, E1, gl, n=3) for i in range(3)]
    m = T(1.52, -.86, -.04, -96, 0, 0); O = [(.0, .2), (.3, .34), (.75, .4), (1.25, .28), (1.7, -.02), (2.02, -.48)]; I_ = [(1.62, -.26), (1.18, -.02), (.72, .06), (.3, .02), (.04, -.1)]   # 鎌（手から 前へ のびて 下へ まがる）
    bl = T(1.52, -.9, 0, 0, 90, 0); K.slab(HAND, [(p[0], p[1]) for p in O] + I_, .15, lambda c, n: lerp(E1, BN, max(0, min(1, (-c.z - 1.1) * 2))) if n.y < .9 else E2, gl, bl, bevel=.05)
    for i in range(7): t = i / 6; q = V(I_[4]).lerp(V(I_[2]), min(1, t * 2)).lerp(V(I_[2]).lerp(V(I_[0]), max(0, t * 2 - 1)), 1 if t > .5 else 0); K.horn(HAND, bl @ V((q.x, q.y + .05, 0)), bl @ V((q.x + .07, q.y - .2, 0)), .075, 1, neon=True, n=3, seg=5)
    K.tube(HAND, [bl @ V((*q, 0)) for q in (I_[4], I_[3], I_[2], I_[1], I_[0], O[-1])], [.05, .06, .06, .055, .045, .01], 1, seg=5, neon=True); K.horn(HAND, bl @ V((.1, .24, 0)), bl @ V((-.16, .72, 0)), .13, E1, gl); K.ball(HAND, (1.5, -.92, 0), (.19, .19, .19), fl, 'suit'); [K.horn(HAND, (1.5 + i * .1, -1.0, .02), (1.44 + i * .16, -1.5, -.1), .06, BN, 'metal', bend=(0, 0, .1)) for i in (-1, 0, 1)]
    # あし（虫の 足）
    K.loft(UL, [(-.82, .2, .22, .44, 0), (-1.1, .36, .4, .5, -.02), (-1.5, .28, .32, .52, -.04), (-1.86, .16, .18, .5, -.06)], f, gl); [K.horn(UL, (.8, -1.05 - i * .2, -.05), (.98, -.95 - i * .2, -.02), .05, E1, gl, n=3) for i in range(3)]
    K.loft(LL, [(-1.74, .15, .16, .5, -.06), (-2.05, .27, .3, .5, .03), (-2.5, .18, .2, .5, .04), (-2.84, .15, .16, .5, .0)], f, gl); K.horn(LL, (.5, -1.98, -.2), (.5, -1.62, -.42), .17, f, gl); [K.horn(LL, (.5, -2.2 - i * .2, .26), (.5, -2.12 - i * .2, .5), .06, BN, 'metal', n=3) for i in range(3)]
    K.ball(FOOT, (.5, -2.86, -.08), (.26, .17, .36), f, gl); [K.horn(FOOT, (.5 + i * .17, -2.86, -.3), (.5 + i * .3, -2.97, -.86), .1, bn if i else BN, 'metal', bend=(0, .1, 0)) for i in (-1, 0, 1)]; K.horn(FOOT, (.5, -2.88, .2), (.5, -2.96, .56), .08, BN, 'metal')
    # さんかくの 顔・こはくの 目・触角
    K.tube(HEAD, [(0, .92, 0), (0, 1.2, -.02), (0, 1.36, -.04)], [.17, .15, .2], fl, 'suit', seg=12)
    K.loft(HEAD, [(1.12, .1, .12, 0, -.3), (1.28, .22, .26, 0, -.22), (1.5, .36, .36, 0, -.1), (1.74, .5, .42), (1.94, .46, .4), (2.08, .26, .26)], f, gl, seg=24)
    for x in (1, -1):
        K.ball(HEAD, (x * .42, 1.76, -.24), (.22, .3, .2), 1, rot=(10, x * -18, x * -24), neon=True, u=18, v=12); K.ring(HEAD, (x * .41, 1.76, -.2), .25, .05, E1, gl, rot=(84, x * -24, 0), seg=20, ry=1)
        for i, (p, q) in enumerate((((.52, 1.96, -.06), (.86, 2.26, .04)), ((.58, 1.78, 0), (.94, 1.9, .1)), ((.34, 2.04, -.1), (.5, 2.4, .02)))): K.horn(HEAD, (x * p[0], *p[1:]), (x * q[0], *q[1:]), .1, E1, gl)
        K.tube(HEAD, smooth([(x * .12, 2.02, -.3), (x * .34, 2.6, -.34), (x * .84, 3.06, -.26), (x * 1.42, 3.16, -.1)], 6), [.045 - .036 * i / 18 for i in range(19)], BR, 'metal', seg=6)
        K.horn(HEAD, (x * .15, 1.24, -.44), (x * .05, .98, -.62), .07, BN, 'metal', bend=(x * .12, 0, 0)); [K.horn(HEAD, (x * (.04 + i * .07), 1.25, -.46 + i * .03), (x * (.04 + i * .06), 1.12, -.49 + i * .03), .03, BN, 'metal', n=2, seg=5) for i in range(3)]
    K.horn(HEAD, (0, 2.0, -.16), (0, 2.5, .04), .16, E1, gl); K.slab(HEAD, [(0, .26), (.13, .1), (.1, -.16), (0, -.34), (-.1, -.16), (-.13, .1)], .08, f, gl, T(0, 1.64, -.42, 14), bevel=.03)


def jester(K):
    B1, B2, SV, S2 = rgb('2c2c33'), rgb('74747e'), rgb('eef6ff'), rgb('a9bace'); D = rgb('131318'); f = lambda c, n: lerp(D, B2, .4 + n.y * .35 - n.z * .28); GR_ = rgb('b9b6ae')
    def dia(c, n):   # ひしがた もよう（build.py の 'dia' が ぬる）
        X_ = abs(c.x); a = math.atan2(c.x, -c.z) if (X_ < 1.05 and c.y > -.9 and not (c.y < -.78 and X_ > .3)) else math.atan2(X_ - (1.5 if X_ > 1.08 else .5), -c.z); return (abs(a) / math.tau * 8 + 20, c.y * 1.75 + 20, 1)
    def sh(p, b, d, l, w, k=.6, rim=True): d = V(d).normalized(); x = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((0, 1, 0))).normalized(); z = x.cross(d); m = Matrix.Translation(V(b)) @ Matrix((x, d, z)).transposed().to_4x4(); K.slab(p, [(0, l), (w, l * .5), (w * .7, 0), (-w * .7, 0), (-w, l * .6)], .05, lerp(S2, (1, 1, 1), k), 'chromef', m, bevel=.012, seg=1)
    torso(K, dia, 'dia', .84, .92, tris=2600); K.paint(K.objs[CHEST][0], dia)
    b = K.surf(CHEST); 
    for P in ([(.62, .5, -.6), (.4, .3, -.6), (.46, .08, -.6), (.24, -.1, -.6)], [(-.7, .36, -.5), (-.46, .24, -.6), (-.5, .02, -.6)], [(-.24, -.3, -.6), (0, -.46, -.6), (.2, -.34, -.6), (.34, -.4, -.5)], [(.4, .3, -.6), (.66, .2, -.5)]): K.vein(CHEST, P, .032, 1, bvh=b, lift=.004)
    K.slab(CHEST, [(-.56, .1), (0, -.08), (.56, .1), (.44, -.02), (0, -.24), (-.44, -.02)], .08, f, 'metal', T(0, .02, -.5), bevel=.02)
    for r, (n, l, y, t) in enumerate(((16, .74, .92, -.55), (14, .56, 1.0, -.2))):   # えりの かけら
        for i in range(n): a = math.tau * (i + r * .5) / n; sh(CHEST, (math.cos(a) * .3, y, math.sin(a) * .28 - .04), (math.cos(a), t, math.sin(a)), l * (.9 + .15 * (i % 2)), .13, .3 + .6 * ((i * 5 + r) % 4) / 3)
    hips(K, dia, 'dia', .82, tris=1000); K.paint(K.objs[HIP][0], dia); K.slab(HIP, [(0, .15), (.14, 0), (0, -.17), (-.14, 0)], .1, f, 'metal', T(0, -.62, -.44), bevel=.03)
    for a in (58, -58, 100, -100): m = T(0, 0, 0, 0, a, 0) @ T(0, -.66, -.46, 20); [K.slab(HIP, [(-.3, .14), (.3, .14), (.34, -.12), (0, -.2), (-.34, -.12)], .08, f, 'metal', m @ T(0, -.24 * j, -.03 * j), bevel=.025) for j in range(2)]; K.vein(HIP, [m @ V((.04, .1, -.09)), m @ V((-.05, -.1, -.11)), m @ V((.05, -.36, -.13))], .02, 1)
    # うで
    arm(K, dia, 'dia', .86, .86, tris=1200); [K.paint(K.objs[p][0], dia) for p in (UA, LA)]
    for i, (y, r) in enumerate(((.86, .5), (.62, .5), (.42, .46))): K.ball(UA, (1.5, y, 0), (r, .2, r), f, 'metal', rot=(0, 0, -20), u=20, v=10)
    K.vein(UA, [(1.7, .98, -.3), (1.84, .86, -.24), (1.8, .72, -.34), (1.94, .6, -.2)], .03, 1); sh(UA, (1.78, .92, 0), (.8, .8, .1), .6, .13, .9); [K.horn(UA, (1.6 + i * .16, .98 - i * .14, z), (1.72 + i * .3, 1.32 - i * .16, z * 1.4), .09, D, 'metal') for i, z in ((0, -.22), (0, .22), (1, .2), (1, -.26))]
    for i in range(9): a = math.tau * i / 9; sh(LA, (1.5 + math.cos(a) * .22, -.7 + .2 * (i % 3), math.sin(a) * .22), (math.cos(a) * .42, 1, math.sin(a) * .42), .56, .12, .2 + .7 * (i % 4) / 3)
    K.vein(LA, [(1.74, -.1, -.22), (1.66, -.34, -.3), (1.76, -.56, -.2)], .03, 1); clawhand(K, f, 'metal', SV, ln=.56, s=1.06, tris=700)
    # あし：まるい ズボン・くるんと まがった くつ
    K.loft(UL, [(-.8, .24, .26, .46, 0), (-1.0, .42, .44, .5, 0), (-1.35, .47, .49, .54, 0), (-1.62, .4, .42, .53, 0), (-1.78, .24, .26, .5, 0)], dia, 'dia', seg=24); K.vein(UL, [(.5, -1.0, -.5), (.62, -1.2, -.5), (.5, -1.36, -.5), (.6, -1.56, -.5)], .028, 1, bvh=K.surf(UL), lift=.004)
    K.slab(LL, [(-.24, .12), (0, .32), (.24, .12), (.18, -.2), (0, -.34), (-.18, -.2)], .2, f, 'metal', T(.5, -1.92, -.22, -6), bevel=.06); K.loft(LL, [(-1.8, .23, .24, .5, 0), (-2.1, .3, .32, .5, .03), (-2.5, .23, .25, .5, .03), (-2.84, .2, .22, .5, .02)], f, 'metal'); K.ring(LL, (.5, -2.66, .03), .25, .04, S2, seg=18); K.vein(LL, [(.52, -2.14, -.4), (.44, -2.3, -.4), (.56, -2.46, -.4)], .026, 1, bvh=K.surf(LL), lift=.004); K.horn(LL, (.74, -2.2, .02), (1.0, -2.02, .06), .07, D, 'metal')
    K.tube(FOOT, smooth([(.5, -2.86, .2), (.5, -2.85, -.2), (.52, -2.86, -.6), (.56, -2.76, -.92), (.58, -2.5, -1.0), (.58, -2.38, -.82), (.57, -2.48, -.72)], 4), [.21, .23, .24, .24, .23, .21, .19, .17, .15, .13, .12, .11, .1, .09, .085, .08, .07, .065, .06, .055, .05, .045, .04, .035, .02], f, 'metal', seg=12); [K.ring(FOOT, (.51, -2.85, z), .225, .025, S2, rot=(90, 0, 0), seg=16, rs=5) for z in (-.1, -.36)]
    # 顔：われた 鏡の 仮面
    K.ball(HEAD, (0, 1.64, .04), (.48, .5, .44), f, 'metal'); e = T(0, 1.62, -.4, 4); q = lambda x, y, z=0: tuple(e @ V((x, y, z)))
    K.slab(HEAD, [(math.cos(a) * .47, math.sin(a) * .55) for a in [math.tau * i / 30 for i in range(30)]], .16, f, 'metal', e, bevel=.03); K.slab(HEAD, [(math.cos(a) * .41, math.sin(a) * .49) for a in [math.tau * i / 30 for i in range(30)]], .12, lambda c, n: lerp(S2, SV, .85 + .3 * math.sin(c.x * 5 + c.y * 7)), 'gloss', e @ T(0, 0, -.045), bevel=.01)
    [K.horn(HEAD, q(math.cos(a) * .46, math.sin(a) * .54), q(math.cos(a) * .58, math.sin(a) * .67), .05, B2, 'metal', n=2, seg=5) for a in [math.tau * i / 20 for i in range(20)]]
    for x in (1, -1):
        K.slab(HEAD, [(x * .06, .06), (x * .2, .13), (x * .31, .25), (x * .29, .08), (x * .17, .02)][::x], .06, 1, 'metal', e @ T(0, 0, -.11), bevel=0, seg=1, neon=True); K.tube(HEAD, [q(x * .06, .15, -.12), q(x * .2, .24, -.12), q(x * .33, .36, -.11)], [.02, .032, .01], D, 'metal', seg=5)
        for P in (((.24, .3), (.2, .42), (.26, .47)), ((.3, .06), (.38, -.02), (.36, -.14)), ((.12, .02), (.1, -.1), (.16, -.16))): K.tube(HEAD, [q(x * a, b_, -.108) for a, b_ in P], [.014, .012, .005], D, 'metal', seg=4)
    up = [(-.33, -.06), (-.24, -.16), (-.18, -.13), (-.09, -.22), (0, -.17), (.09, -.22), (.18, -.13), (.24, -.16), (.33, -.06)]; lo = [(.25, -.26), (.15, -.3), (.1, -.26), (.0, -.35), (-.1, -.26), (-.15, -.3), (-.25, -.26)]; K.slab(HEAD, [(a, b_) for a, b_ in lo[::-1]] + up[::-1], .06, 1, 'metal', e @ T(0, 0, -.11), bevel=0, seg=1, neon=True)
    # ピエロの ぼうし：3本の つのと すず
    K.loft(HEAD, [(1.96, .5, .5), (2.14, .46, .46), (2.3, .3, .3)], dia, 'dia', seg=20); K.ring(HEAD, (0, 1.98, 0), .5, .07, f, seg=24)
    for P, r in (([(0, 2.1, .02), (.02, 2.6, .06), (.1, 3.0, .08), (.36, 3.12, .06), (.56, 2.9, .02)], .27), ([(.2, 2.06, 0), (.62, 2.4, .02), (1.02, 2.38, .02), (1.2, 2.04, 0), (1.2, 1.76, -.04)], .26), ([(-.2, 2.06, 0), (-.62, 2.4, .02), (-1.02, 2.38, .02), (-1.2, 2.04, 0), (-1.2, 1.76, -.04)], .26)):
        Q = smooth(P, 5); n = len(Q); K.tube(HEAD, Q, [r * (1 - .82 * i / (n - 1)) for i in range(n)], lambda c, nn: (c.x * 1.7 + 20.5, c.y * 1.7 + 20, 1), 'dia', seg=14)
        for i in (n // 4, n // 2, 3 * n // 4): d = (Q[i] - Q[i - 1]).normalized(); K.horn(HEAD, Q[i], Q[i] + V((-d.y, d.x, 0)) * (r * (1 - .82 * i / (n - 1)) + .16) * (1 if P[1][0] <= .1 else math.copysign(1, P[1][0])), .06, D, 'metal', n=3, seg=5)
        c = Q[-1] - V((0, .12, 0)); K.ball(HEAD, c, (.14, .14, .14), GR_, 'metal', u=16, v=10); K.ring(HEAD, tuple(c), .142, .02, B1, seg=16, rs=4); K.ball(HEAD, c - V((0, .1, .06)), (.035, .05, .05), D, 'metal', u=8, v=6)
    # つえ（左手だけ）：われた 赤い 鏡
    L = 'LeftHand'; X = -1.5; K.tube(L, [(X, -2.7, -.16), (X, 1.7, -.16)], .065, f, 'metal', seg=10); [K.ring(L, (X, y, -.16), .085, .03, S2, seg=12, rs=5) for y in (-2.3, -.5, .9, 1.4)]; K.horn(L, (X, -2.6, -.16), (X, -3.0, -.16), .1, S2, 'metal'); c = T(X, 2.2, -.16)
    K.slab(L, [(math.cos(a) * .5, math.sin(a) * .62) for a in [math.tau * i / 28 for i in range(28)]], .14, f, 'metal', c, bevel=.03); [K.slab(L, [(math.cos(a) * .42, math.sin(a) * .54) for a in [math.tau * i / 28 for i in range(28)]], 0.05, SV, 'gloss', c @ T(0, 0, z), bevel=.01) for z in (-.07, .07)]
    for z in (-.1, .1):
        K.slab(L, [(math.cos(math.tau * i / 14) * (.2 if i % 2 else .09), math.sin(math.tau * i / 14) * (.24 if i % 2 else .1)) for i in range(14)], .03, 1, 'metal', c @ T(0, 0, z), bevel=0, seg=1, neon=True); [K.tube(L, [c @ V((math.cos(a) * .12, math.sin(a) * .14, z)), c @ V((math.cos(a + .2) * .27, math.sin(a + .2) * .33, z)), c @ V((math.cos(a) * .41, math.sin(a) * .53, z))], [.018, .014, .008], 1, seg=4, neon=True) for a in [math.tau * i / 7 + .2 for i in range(7)]]
    [K.horn(L, c @ V((math.cos(a) * .47, math.sin(a) * .59, 0)), c @ V((math.cos(a) * (.8 if i % 2 else .68), math.sin(a) * (.96 if i % 2 else .8), 0)), .075, S2, 'metal', n=2, seg=6) for i, a in enumerate([math.tau * i / 12 + .26 for i in range(12)]) if i != 8]


SBOSS2 = {'noiseking': (noiseking, '5cff4a'), 'mantis': (mantis, 'ffa21e'), 'jester': (jester, 'ff2a44')}
