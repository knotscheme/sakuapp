"""クロノ（時間の 変異）：白と 金の よろい・歯車・時計の 針。設定画と art/ch_chrono.png に あわせる。
chrono … 変身中の 全身、g_chrono … ふだんの 装備、…2 … 進化「時の皇帝」、clockfx … わざに つかう 針・歯車・文字盤"""
from chars import *
from gear import mitt, cuff, boot, pad, belt, strap
from evo2 import sheet, T4
WH, W2, GO, G2, SU, DK = rgb('e6eaef'), rgb('b9c2cc'), rgb('d9a336'), rgb('a8741e'), rgb('2b2f38'), rgb('171a20')
LUA = 'LeftUpperArm'; LLA = 'LeftLowerArm'; CENTER[LUA] = (-1.5, .369, 0); CENTER[LLA] = (-1.5, -.224, 0)


def cog(K, part, M, R, ri, n=12, th=.12, col=GO, tooth=.16, spokes=4, hub=.0, bevel=.018):
    """あなの あいた 歯車（XY 平面）"""
    bm = bmesh.new(); O = []; w = math.tau / n
    for i in range(n):
        for t, r in ((.0, R), (.27, R), (.34, R + tooth), (.66, R + tooth), (.73, R)): O.append(((i + t - .5) * w, r))
    F = [[bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)) for a, r in O] for z in (-th / 2, th / 2)]; I = [[bm.verts.new((math.cos(a) * ri, math.sin(a) * ri, z)) for a, r in O] for z in (-th / 2, th / 2)]; m = len(O)
    for j in range(m):
        k = (j + 1) % m; bm.faces.new((F[0][j], F[0][k], F[1][k], F[1][j])); bm.faces.new((I[0][j], I[0][k], I[1][k], I[1][j])); [bm.faces.new((F[q][j], F[q][k], I[q][k], I[q][j])) for q in (0, 1)]
    bm.transform(M); K.add(part, bm, col, 'metal', bevel=bevel)
    for i in range(spokes):
        q = M @ Matrix.Rotation(i * math.tau / spokes + .4, 4, 'Z'); K.slab(part, [(0, -.075 * R), (ri * 1.04, -.06 * R), (ri * 1.04, .06 * R), (0, .075 * R)], th * .7, col, 'metal', q, bevel=.012, seg=1)
    if hub: K.tube(part, [M @ V((0, 0, z * th)) for z in (-.9, -.75, .75, .9)], [hub * .8, hub, hub, hub * .8], col, 'metal', seg=16); K.tube(part, [M @ V((0, 0, z * th)) for z in (-1.15, 1.15)], hub * .45, G2, 'metal', seg=12)


def needle(K, part, M, L, w, col=GO, glow=True, tail=.22):
    """時計の 針：ほそい 軸 → ふくらんだ 矢じり"""
    P = [(0, 1), (.5, .74), (.34, .69), (.3, .64), (.14, .62), (.13, .1), (.3, .02), (.13, -.06), (.1, -tail)]
    K.slab(part, [(x * w, y * L) for x, y in P] + [(-x * w, y * L) for x, y in P[1:][::-1]], w * .42, col, 'metal', M, bevel=w * .07, seg=1)
    if glow: K.slab(part, [(0, .92 * L), (.24 * w, .745 * L), (0, .69 * L), (-.24 * w, .745 * L)], w * .5, 1, 'metal', M, bevel=0, neon=True)


def dial(K, part, M, r, ticks=12, hands=True, back=None):
    """光る 文字盤（M の -Z が おもて）。金の わくと くろい 目もり"""
    K.tube(part, [M @ V((0, 0, .06)), M @ V((0, 0, -.03))], r * .95, 1, 'metal', seg=24, neon=True)
    q = M.to_euler(); rt = [math.degrees(a) for a in (M @ Matrix.Rotation(math.pi / 2, 4, 'X')).to_euler()]; K.ring(part, M @ V((0, 0, 0)), r, r * .15, GO, rot=rt, seg=28, rs=8)
    for i in range(ticks): a = i * math.tau / ticks; l = .26 if i % 3 == 0 else .14; K.slab(part, [(-.045 * r, (.82 - l) * r), (.045 * r, (.82 - l) * r), (.045 * r, .82 * r), (-.045 * r, .82 * r)], .03, DK, 'metal', M @ Matrix.Translation((0, 0, -.04)) @ Matrix.Rotation(a, 4, 'Z'), bevel=0)
    if hands:
        for a, l, w in ((52, .5, .16), (-48, .7, .13)): K.slab(part, [(-w * r * .5, -.08 * r), (w * r * .5, -.08 * r), (w * r * .8, l * r * .6), (0, l * r), (-w * r * .8, l * r * .6)], .03, DK, 'metal', M @ Matrix.Translation((0, 0, -.055)) @ Matrix.Rotation(math.radians(a), 4, 'Z'), bevel=0)


def back(K, z, k=1, y=.42):
    """せなか：歯車の 輪と、剣の ように とび出す 2本の 針"""
    M = T4(0, y, z); cog(K, CHEST, M, .92 * k, .7 * k, 14, .15, GO, .17 * k, 4, .26 * k)
    for a, L, d in ((-38, 1.95, .13), (-142, 1.6, .16)): needle(K, CHEST, M @ Matrix.Translation((0, 0, d)) @ Matrix.Rotation(math.radians(a), 4, 'Z'), L * k, .34 * k)


def skirt(K, y, rx, rz, L, col=WH, trim=GO, front=True, kind='cloth', flare=.34):
    """こしの 布（左右と 前だれ）。ふちは 金"""
    def flap(a0, a1, n, l0, l1):
        at = lambda u, t: (lambda a, q: (math.cos(a) * rx * q, y - (l0 + (l1 - l0) * u) * t, -math.sin(a) * rz * q))(math.radians(a0 + (a1 - a0) * u), 1 + flare * t + .03 * math.sin(u * 11) * t)
        sheet(K, HIP, [[at(j / n, i / 6) for j in range(n + 1)] for i in range(7)], col, kind, .06)
        K.tube(HIP, [at(0, i / 5) for i in range(6)] + [at(j / n, 1) for j in range(1, n)] + [at(1, i / 5) for i in range(5, -1, -1)], .045, trim, 'metal', seg=5)
    flap(-88, 48, 9, L * 1.25, L * .8); flap(268, 132, 9, L * 1.25, L * .8)
    if front: K.slab(HIP, [(-.3, 0), (.3, 0), (.36, -L * .95), (0, -L * 1.3), (-.36, -L * .95)], .07, trim, 'metal', T4(0, y, -rz - .1, 6), bevel=.02, seg=1); K.slab(HIP, [(-.25, 0), (.25, 0), (.3, -L * .9), (0, -L * 1.2), (-.3, -L * .9)], .1, col, kind, T4(0, y, -rz - .1, 6), bevel=.02, seg=1)


# ============================================================ 変身中の 全身
def chrono(K):
    f = lambda c, n: lerp(SU, rgb('4a505c'), n.y * .4 + .25); w = lambda c, n: lerp(W2, WH, n.y * .5 + .75)
    torso(K, f, 'suit', 1.02); hips(K, f, 'suit'); arm(K, f, 'suit', 1.02, 1.0); leg(K, f, 'suit', 1.04, .95); fist(K, rgb('3a404b'), 'suit', 1.1)
    # ヘルメット：なめらかな 白。右目は 時計の レンズ、左目は 光の 切れ目
    K.ball(HEAD, (0, 1.66, .03), (.47, .55, .53), w, 'metal', u=24, v=16); K.ball(HEAD, (0, 1.36, -.16), (.33, .3, .36), w, 'metal'); K.box(HEAD, (0, 1.2, -.3), (.32, .22, .36), w, bevel=.09); K.fuse(HEAD, 1200, .035); K.loft(HEAD, [(.94, .25, .26), (1.22, .27, .3)], f, 'suit')
    K.vein(HEAD, [(0, 2.3, .2), (0, 2.2, -.3), (0, 1.92, -.6), (0, 1.62, -.6), (0, 1.36, -.6), (0, 1.12, -.55)], .014, DK, neon=False, kind='metal', taper=False)
    dial(K, HEAD, T4(.2, 1.67, -.52, -4, -16), .19, 12); K.box(HEAD, (.215, 1.9, -.5), (.08, .1, .1), GO, bevel=.02); K.ring(HEAD, (.225, 1.98, -.49), .05, .018, GO, rot=(90, 0, 0), seg=12, rs=5)
    b = K.surf(HEAD, 0); K.vein(HEAD, [(-.09, 1.64, -.6), (-.22, 1.69, -.55), (-.36, 1.77, -.4)], .062, 1, bvh=b, lift=-.012); K.vein(HEAD, [(-.06, 1.72, -.6), (-.22, 1.78, -.55), (-.4, 1.87, -.4)], .04, W2, neon=False, bvh=b, kind='metal')
    for x in (1, -1): K.vein(HEAD, [(x * .1, 1.2, -.6), (x * .26, 1.4, -.5), (x * .42, 1.5, -.2)], .016, DK, neon=False, bvh=b, kind='metal', taper=False)
    for x in (1, -1): K.tube(HEAD, [(x * .44, 1.62, .06), (x * .55, 1.62, .06)], [.17, .14], GO, 'metal', seg=16); K.tube(HEAD, [(x * .54, 1.62, .06), (x * .58, 1.62, .06)], .08, W2, 'metal', seg=12)
    # むねの よろい（白）と 金の かたひも、まんなかの 時計
    K.loft(CHEST, [(-.02, .7, .5, 0, 0, 2.6), (.2, .88, .6, 0, -.03, 2.6), (.52, 1.02, .64, 0, -.02, 2.7), (.84, .86, .53, 0, 0, 2.6), (.99, .5, .4, 0, 0, 2.4)], w, 'metal', seg=30, sub=2, bevel=.03)
    for x in (1, -1):
        K.slab(CHEST, [(.1, .26), (.62, .34), (.86, .1), (.72, -.2), (.3, -.3), (.1, -.16)][::x], .1, w, 'metal', T4(0, .56, -.63, 5) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.04)
        K.tube(CHEST, [(x * .5, .72, -.66), (x * .5, .96, -.5), (x * .5, 1.04, -.05), (x * .5, .98, .36), (x * .5, .6, .6)], .085, GO, 'metal', seg=6); K.box(CHEST, (x * .5, .68, -.67), (.24, .2, .1), GO, bevel=.03)
        K.vein(CHEST, [(x * .42, .52, -.75), (x * .3, .38, -.75)], .03, 1); b = K.surf(CHEST, 0)
        K.vein(CHEST, [(x * .5, .02, -.6), (x * .42, -.25, -.6), (x * .5, -.5, -.55), (x * .36, -.82, -.45)], .026, 1, bvh=b)
    dial(K, CHEST, T4(0, .3, -.7, 3), .3)
    # 肩：右は 白い 板（左も うつる）、左だけ 大きな 金の 歯車
    K.loft(UA, [(1.04, .2, .22, 1.44, 0, 3), (.94, .4, .44, 1.48, 0, 3), (.62, .5, .54, 1.52, 0, 3.2), (.42, .49, .53, 1.53, 0, 3.4)], w, 'metal', seg=24, sub=2, bevel=.03); K.ball(UA, (2.02, .66, 0), (.05, .1, .1), GO, 'metal', u=12, v=8)
    for r, x, y, z in ((.5, -2.06, .56, 0), (.24, -2.12, .3, -.48)): cog(K, LUA, T4(x, y, z, 0, 90), r, r * .55, 12 if r > .4 else 8, .16, GO if r > .4 else G2, r * .27, 4, r * .38)
    cog(K, LUA, T4(-1.72, 1.0, 0, 0, 0, -50) @ T4(0, 0, 0, 0, 90), .56, .3, 12, .16, GO, .14, 4, .2); K.loft(LUA, [(.36, .55, .58, -1.53, 0, 3.4), (.5, .55, .58, -1.53, 0, 3.4)], GO, 'metal', seg=24, sub=1, bevel=.03)
    # うで・あし
    K.loft(LA, [(.02, .42, .43, 1.5, 0, 3), (-.36, .37, .39, 1.5, 0, 3), (-.74, .4, .42, 1.5, 0, 3)], w, 'metal', seg=20, bevel=.02)
    for y in (0, -.66): K.loft(LA, [(y + .08, .44, .45, 1.5, 0, 3), (y - .08, .44, .45, 1.5, 0, 3)], GO, 'metal', seg=22, sub=1, bevel=.03)
    K.slab(LA, [(-.15, .3), (.15, .3), (.2, 0), (.1, -.24), (-.1, -.24), (-.2, 0)], .1, W2, 'metal', T4(1.87, -.33, 0, 0, 90), bevel=.03); K.slab(LA, [(-.03, .2), (.03, .2), (.03, -.14), (-.03, -.14)], .06, 1, 'metal', T4(1.93, -.33, 0, 0, 90), bevel=0, neon=True)
    K.slab(LL, [(-.17, .26), (.17, .26), (.1, -.24), (-.1, -.24)], .1, W2, 'metal', T4(.5, -2.36, -.36, 6), bevel=.03); K.slab(LL, [(-.025, .18), (.025, .18), (.025, -.14), (-.025, -.14)], .06, 1, 'metal', T4(.5, -2.36, -.42, 6), bevel=0, neon=True)
    v = lambda p, *q, r=.026: K.vein(p, q, r, 1, bvh=K.surf(p, 0))
    v(UA, (1.75, .38, -.3), (1.5, .2, -.4), (1.6, 0, -.3)); v(UL, (.78, -.95, -.3), (.66, -1.25, -.45), (.78, -1.5, -.35), (.6, -1.8, -.35))
    K.loft(LL, [(-1.98, .35, .38, .5, .02, 2.8), (-2.2, .4, .43, .5, .04, 2.6), (-2.55, .31, .34, .5, .02, 2.6), (-2.72, .33, .36, .5, 0, 2.8)], w, 'metal', seg=20, bevel=.02); K.loft(LL, [(-2.66, .36, .39, .5, 0, 3), (-2.8, .37, .4, .5, 0, 3)], GO, 'metal', seg=22, sub=1, bevel=.025)
    K.slab(LL, [(-.22, .24), (.22, .24), (.27, -.02), (.12, -.28), (-.12, -.28), (-.27, -.02)], .2, w, 'metal', T4(.5, -1.86, -.32, -4), bevel=.06); K.slab(LL, [(-.27, .02), (0, -.3), (.27, .02), (.31, -.03), (0, -.39), (-.31, -.03)], .12, GO, 'metal', T4(.5, -1.88, -.36, -4), bevel=.02)
    shoe(K, w, 'metal', 1.08, sole=GO); K.ball(FOOT, (.5, -2.86, -.5), (.24, .14, .2), GO, 'metal')
    K.loft(HIP, [(-.74, .7, .5, 0, 0, 3), (-.56, .68, .48, 0, 0, 3)], GO, 'metal', seg=28, sub=1, bevel=.03); K.slab(HIP, [(-.2, .13), (.2, .13), (.24, -.02), (0, -.24), (-.24, -.02)], .14, GO, 'metal', T4(0, -.64, -.52), bevel=.035); skirt(K, -.68, .74, .54, .66, flare=.42)
    back(K, .74)


# ============================================================ ふだんの 装備
def g_chrono(K):
    w = lambda c, n: lerp(W2, WH, n.y * .5 + .75); f = rgb('3a404b')
    mitt(K, f, 'suit', 1.06); cuff(K, -.84, .1, .58, .62, w, bevel=.03)
    for y in (.06, -.72): K.loft(LA, [(y + .1, .66, .66, 1.5, 0, 5), (y - .1, .66, .66, 1.5, 0, 5)], GO, 'metal', seg=26, sub=1, bevel=.035)
    pad(K, w, 'metal', .68, .46, bevel=.03); K.ball(UA, (2.17, .76, 0), (.06, .12, .12), GO, 'metal', u=12, v=8)
    cog(K, LUA, T4(-2.24, .64, 0, 0, 90), .6, .33, 12, .18, GO, .16, 4, .24); cog(K, LUA, T4(-2.32, .34, -.56, 0, 90), .28, .15, 8, .16, G2, .1, 4, .12); cog(K, LUA, T4(-1.84, 1.16, 0, 0, 0, -48) @ T4(0, 0, 0, 0, 90), .66, .36, 12, .18, GO, .17, 4, .24)
    K.loft(LUA, [(.36, .72, .74, -1.55, 0, 3.6), (.52, .72, .74, -1.55, 0, 3.6)], GO, 'metal', seg=24, sub=1, bevel=.03)
    for x in (1, -1): strap(K, x * .62, GO, .2, 'metal')
    # むね：白い 板と 時計
    K.slab(CHEST, [(-.84, .42), (-.3, .52), (.3, .52), (.84, .42), (.8, .02), (.42, -.3), (0, -.42), (-.42, -.3), (-.8, .02)], .2, w, 'metal', T4(0, .4, -.56), bevel=.06); dial(K, CHEST, T4(0, .4, -.69), .32)
    for x in (1, -1): K.vein(CHEST, [(x * .72, .62, -.7), (x * .5, .48, -.7), (x * .4, .46, -.7)], .032, 1)
    # 右目の 片めがね と くさり
    dial(K, HEAD, T4(.25, 1.68, -.66, 0, -8), .23, 12); K.box(HEAD, (.27, 1.95, -.64), (.1, .1, .1), GO, bevel=.02); K.ring(HEAD, (.28, 2.04, -.63), .06, .022, GO, rot=(90, 0, 0), seg=12, rs=5)
    for i in range(9): t = i / 8; K.ball(HEAD, (.44 + .2 * t, 1.6 - .34 * math.sin(t * math.pi) + .06 * t, -.62 + .5 * t), .034, GO, 'metal', u=6, v=5)
    K.tube(HEAD, [(.45, 1.72, -.6), (.6, 1.74, -.3), (.62, 1.74, .05)], .03, GO, 'metal', seg=6); K.tube(HEAD, [(.58, 1.66, .06), (.7, 1.66, .06)], [.17, .14], GO, 'metal', seg=14)
    belt(K, GO, G2); K.ball(HIP, (0, -.72, -.68), (.12, .12, .06), 1, neon=True, u=10, v=7); skirt(K, -.78, 1.06, .58, .74)
    boot(K, w, 'metal', sole=GO)
    K.slab(LA, [(-.26, .32), (.26, .32), (.3, 0), (.16, -.26), (-.16, -.26), (-.3, 0)], .12, W2, 'metal', T4(2.12, -.32, 0, 0, 90), bevel=.04); K.slab(LA, [(-.045, .2), (.045, .2), (.045, -.14), (-.045, -.14)], .08, 1, 'metal', T4(2.19, -.32, 0, 0, 90), bevel=0, neon=True)
    K.loft(UA, [(.5, .72, .74, 1.55, 0, 3.6), (.6, .72, .74, 1.55, 0, 3.6)], GO, 'metal', seg=24, sub=1, bevel=.02)
    K.slab(LL, [(-.3, .3), (.3, .3), (.34, 0), (0, -.36), (-.34, 0)], .16, W2, 'metal', T4(.5, -2.3, -.6), bevel=.05); K.slab(LL, [(-.05, .14), (.05, .14), (0, -.2)], .1, 1, 'metal', T4(.5, -2.3, -.68), bevel=0, neon=True)
    for y in (-2.12, -2.72): K.loft(LL, [(y + .08, .62, .62, .5, 0, 5), (y - .08, .62, .62, .5, 0, 5)], GO, 'metal', seg=26, sub=1, bevel=.03)
    K.box(FOOT, (.5, -2.78, -.7), (.9, .22, .36), GO, bevel=.09); back(K, .78, 1.08)


# ============================================================ 進化：時の皇帝（瑠璃色の からだ・時計の 顔・砂時計・くだけた 輪）
BL, B2, RG, R2, IV = rgb('2a3f86'), rgb('16224e'), rgb('c98444'), rgb('8a5228'), rgb('ece4d0')


def emperor(K, g):
    """g … ふだんの 装備（アバターの 体に あわせて ひとまわり 大きい）"""
    k = 1.12 if g else 1; f = lambda c, n: lerp(B2, BL, n.y * .45 + .55); zc = -.6 if g else -.62
    # 顔：象牙色の 文字盤と 光る 2本の 針。うしろに 歯車の 半円の かんむり
    if not g:
        K.ball(HEAD, (0, 1.66, .03), (.5, .56, .54), f, 'metal', u=24, v=16); K.ball(HEAD, (0, 1.34, -.12), (.36, .32, .38), f, 'metal'); K.fuse(HEAD, 1100, .035); K.loft(HEAD, [(.94, .27, .28), (1.24, .29, .32)], rgb('1a1d28'), 'suit')
        F = T4(0, 1.7, -.5); r = .36
        for x in (1, -1): K.tube(HEAD, [(x * .47, 1.64, .06), (x * .58, 1.64, .06)], [.17, .13], RG, 'metal', seg=16)
        K.tube(HEAD, [F @ V((0, 0, .08)), F @ V((0, 0, -.03))], r, IV, 'metal', seg=28); K.ring(HEAD, F @ V((0, 0, -.01)), r, .055, RG, rot=(90, 0, 0), seg=30, rs=8)
        for i in range(12): a = i * math.tau / 12; K.slab(HEAD, [(-.016, r * .72), (.016, r * .72), (.016, r * .9), (-.016, r * .9)], .03, DK, 'metal', F @ T4(0, 0, -.035) @ Matrix.Rotation(a, 4, 'Z'), bevel=0)
        for a, l in ((-52, .3), (58, .24)): K.slab(HEAD, [(-.03, -.05), (.03, -.05), (.035, l * .6), (.075, l * .64), (0, l), (-.075, l * .64), (-.035, l * .6)], .06, 1, 'metal', F @ T4(0, 0, -.06) @ Matrix.Rotation(math.radians(a), 4, 'Z'), bevel=0, neon=True)
        K.ball(HEAD, F @ V((0, 0, -.07)), (.06, .06, .04), 1, neon=True, u=10, v=7)
        b = K.surf(HEAD, 0); [K.vein(HEAD, [(x * .18, 2.2, -.1), (x * .3, 2.08, -.25), (x * .27, 1.98, -.4)], .022, 1, bvh=b) for x in (1, -1)]
    y, z, R = (1.92, .3, .92) if g else (1.78, .16, .76); H = T4(0, y, z)
    for i in range(9):   # 歯車の 半円
        a0 = math.radians(-8 + i * 21.8)
        P = [(math.cos(a0 + t) * q * R, math.sin(a0 + t) * q * R) for t, q in ((0, 1), (.1, 1), (.13, 1.2), (.25, 1.2), (.28, 1), (.385, 1), (.385, .82), (.19, .81), (0, .82))]; K.slab(HEAD, P, .13, RG, 'metal', H, bevel=.02, seg=1)
    for a in (35, 90, 145): a = math.radians(a); K.tube(HEAD, [H @ V((math.cos(a) * .35, math.sin(a) * .3, 0)), H @ V((math.cos(a) * R * .85, math.sin(a) * R * .85, 0))], .045, RG, 'metal', seg=6)
    if g: K.loft(HEAD, [(1.8, .64, .65, 0, 0, 3), (1.98, .65, .66, 0, 0, 3)], RG, 'metal', seg=30, sub=1, bevel=.02); dial(K, HEAD, T4(0, 1.92, -.7), .19)
    # むねの 砂時計
    c = V((0, .34, zc - .16)); s = 1.05 if g else 1
    for q in (1, -1): K.tube(CHEST, [c + V((0, q * .44 * s, 0)), c + V((0, q * .36 * s, 0))], .27 * s, RG, 'metal', seg=20)
    for x in (1, -1): K.tube(CHEST, [c + V((x * .22 * s, -.4 * s, -.02)), c + V((x * .22 * s, .4 * s, -.02))], .035, RG, 'metal', seg=6)
    K.loft(CHEST, [(c.y - .36 * s, .19 * s, .19 * s, 0, c.z), (c.y - .2 * s, .18 * s, .18 * s, 0, c.z), (c.y, .035, .035, 0, c.z), (c.y + .2 * s, .18 * s, .18 * s, 0, c.z), (c.y + .36 * s, .19 * s, .19 * s, 0, c.z)], 1, 'metal', seg=16, sub=3, neon=True)
    if not g:
        for x in (1, -1):
            K.slab(CHEST, [(.3, .34), (.74, .36), (.92, .08), (.8, -.2), (.4, -.34), (.3, -.1)][::x], .1, lambda p, n: lerp(BL, rgb('4a66b8'), n.y * .4 + .35), 'metal', T4(0, .52, -.55, 4) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.035)
            K.slab(CHEST, [(.2, .1), (.5, .16), (.46, -.1), (.2, -.14)][::x], .1, rgb('1d2c66'), 'metal', T4(0, -.2, -.52) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.03); K.slab(CHEST, [(.2, .1), (.46, .14), (.4, -.1), (.2, -.14)][::x], .1, rgb('1d2c66'), 'metal', T4(0, -.5, -.48) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.03)
    # とがった 肩あて
    for i, (y1, r) in enumerate(((1.0, .46 if not g else .58), (.76, .56 if not g else .64))): K.loft(UA, [(y1 + .16, r * .6 * k, r * .66 * k, 1.46, 0, 3), (y1, r * k, r * k, 1.52, 0, 3 if not g else 4.5), (y1 - .2, r * 1.06 * k, r * 1.06 * k, 1.55, 0, 3 if not g else 4.5)], RG if i == 0 else R2, 'metal', seg=22, sub=1, bevel=.025)
    K.horn(UA, (1.66, 1.0, 0), (2.5 if not g else 2.62, 1.36, 0), .34 * k, RG, 'metal', n=5, seg=4, bend=(0, -.1, 0)); K.tube(UA, [(1.5, .72, (-.56 if not g else -.62) * k), (1.5, .72, (-.66 if not g else -.72) * k)], .16, RG, 'metal', seg=14); K.ball(UA, (1.5, .72, (-.67 if not g else -.73) * k), (.09, .09, .04), 1, neon=True, u=10, v=6)
    # くだけて うく 時計の 輪
    C = V((0, .75, 1.15 * k))
    for i in range(11):
        a = i * math.tau / 11 + .1; n = 3; w = .2; j = 1 + .03 * math.sin(i * 5); P = [(math.cos(a + (t / n * 2 - 1) * w) * 1.32 * k * j, math.sin(a + (t / n * 2 - 1) * w) * 1.32 * k * j) for t in range(n + 1)] + [(math.cos(a + (1 - t / n * 2) * w * .9) * 1.02 * k * j, math.sin(a + (1 - t / n * 2) * w * .9) * 1.02 * k * j) for t in range(n + 1)]
        K.slab(CHEST, P, .2, lambda p, n: lerp(rgb('6b7280'), rgb('b8bec8'), n.y * .5 + .5), 'rock', T4(*C, 8 * math.sin(i * 3), 6 * math.sin(i * 2)), bevel=.035, seg=1)
    K.ring(CHEST, C, 1.17 * k, .03, 1, rot=(90, 0, 0), seg=44, rs=5, neon=True)
    # すその やぶれた マント
    L = 2.5; us = [j / 6 - 1 for j in range(13)]; sheet(K, CHEST, [[(u * .84 * k * (1 + .4 * t), 1.02 - L * t * (1 - .13 * abs(math.sin(u * 5.3 + 1)) * t), .56 * k + .5 * t ** 1.3 - .14 * u * u + .05 * math.sin(u * 9) * t) for u in us] for t in [i / 10 for i in range(11)]], lambda c, n: lerp(rgb('2a4390'), rgb('121b40'), (.9 - c.y) * .4), 'cloth', .06)
    K.ring(CHEST, (0, 1.0, .0), .54 * k, .1, RG, rot=(8, 0, 0), ry=.8, seg=26)
    # 右うでの 長針の 刃（左右）
    needle(K, LA, T4(2.02 * (1.05 if g else 1), -.5, 0, 0, 90, 0) @ Matrix.Rotation(math.pi, 4, 'Z'), 1.35, .3, RG)


def chrono2(K):
    f = lambda c, n: lerp(B2, BL, n.y * .45 + .55)
    torso(K, f, 'metal', 1.05); hips(K, f, 'metal'); arm(K, f, 'metal', 1.06, 1.04); leg(K, f, 'metal', 1.06, 1); fist(K, rgb('1c2a5c'), 'metal', 1.14); emperor(K, False)
    v = lambda p, *q, r=.028: K.vein(p, q, r, 1, bvh=K.surf(p, 0))
    for x in (1, -1): v(CHEST, (x * .85, .75, -.4), (x * .62, .55, -.6), (x * .68, .3, -.6), (x * .5, .1, -.6)); v(CHEST, (x * .4, -.1, -.6), (x * .5, -.3, -.5), (x * .3, -.55, -.5)); v(CHEST, (x * .75, .3, .4), (x * .5, 0, .5), (x * .6, -.4, .4))
    v(UA, (1.8, .4, -.3), (1.6, .2, -.4), (1.75, 0, -.2)); v(UL, (.75, -1.0, -.35), (.55, -1.25, -.5), (.75, -1.5, -.4), (.6, -1.75, -.3)); v(LL, (.7, -2.0, -.3), (.55, -2.3, -.4), (.65, -2.55, -.3))
    for y in (-.02, -.68): K.loft(LA, [(y + .11, .43, .45, 1.5, 0, 3), (y - .11, .43, .45, 1.5, 0, 3)], RG, 'metal', seg=22, sub=1, bevel=.035)
    K.loft(LA, [(-.1, .39, .41, 1.5, 0, 3), (-.6, .39, .41, 1.5, 0, 3)], f, 'metal', seg=20, sub=1)
    K.slab(LL, [(-.24, .24), (.24, .24), (.29, 0), (.13, -.27), (-.13, -.27), (-.29, 0)], .2, RG, 'metal', T4(.5, -1.86, -.33, -4), bevel=.06)
    K.loft(LL, [(-2.02, .36, .39, .5, .03, 2.8), (-2.25, .4, .43, .5, .04, 2.6), (-2.6, .32, .35, .5, .02, 2.6)], f, 'metal', seg=20, bevel=.02); K.loft(LL, [(-2.6, .38, .41, .5, 0, 3), (-2.78, .4, .43, .5, 0, 3)], RG, 'metal', seg=22, sub=1, bevel=.03)
    K.slab(LL, [(-.17, .24), (.17, .24), (.1, -.22), (-.1, -.22)], .1, rgb('4a66b8'), 'metal', T4(.5, -2.34, -.36, 6), bevel=.03); K.slab(LL, [(-.025, .16), (.025, .16), (.025, -.12), (-.025, -.12)], .06, 1, 'metal', T4(.5, -2.34, -.42, 6), bevel=0, neon=True)
    cog(K, LL, T4(.92, -2.69, 0, 0, 90), .13, .06, 8, .08, R2, .04, 0, .05); shoe(K, f, 'metal', 1.1, sole=RG)
    K.loft(HIP, [(-.74, .7, .5, 0, 0, 3), (-.56, .68, .48, 0, 0, 3)], RG, 'metal', seg=28, sub=1, bevel=.03); K.slab(HIP, [(-.24, .14), (.24, .14), (.28, -.04), (0, -.34), (-.28, -.04)], .16, RG, 'metal', T4(0, -.64, -.54), bevel=.035)


def g_chrono2(K):
    f = lambda c, n: lerp(B2, BL, n.y * .45 + .55)
    mitt(K, rgb('1c2a5c'), 'metal', 1.06); cuff(K, -.84, .1, .58, .62, f, bevel=.03); emperor(K, True)
    for y in (.06, -.72): K.loft(LA, [(y + .11, .66, .66, 1.5, 0, 5), (y - .11, .66, .66, 1.5, 0, 5)], RG, 'metal', seg=26, sub=1, bevel=.035)
    for x in (1, -1): strap(K, x * .62, RG, .2, 'metal')
    K.slab(CHEST, [(-.88, .5), (.88, .5), (.86, .0), (.44, -.42), (0, -.54), (-.44, -.42), (-.86, .0)], .2, f, 'metal', T4(0, .4, -.55), bevel=.06)
    for x in (1, -1): K.vein(CHEST, [(x * .78, .8, -.7), (x * .55, .6, -.7), (x * .62, .4, -.7), (x * .42, .16, -.7)], .034, 1)
    belt(K, RG, R2); K.ball(HIP, (0, -.72, -.68), (.12, .12, .06), 1, neon=True, u=10, v=7); skirt(K, -.78, 1.06, .58, .8, rgb('24387c'), RG)
    boot(K, f, 'metal', sole=RG)
    for y in (-2.12, -2.72): K.loft(LL, [(y + .08, .62, .62, .5, 0, 5), (y - .08, .62, .62, .5, 0, 5)], RG, 'metal', seg=26, sub=1, bevel=.03)
    K.slab(LL, [(-.3, .3), (.3, .3), (.34, 0), (0, -.36), (-.34, 0)], .16, RG, 'metal', T4(.5, -2.3, -.6), bevel=.05); K.box(FOOT, (.5, -2.78, -.7), (.9, .22, .36), RG, bevel=.09)


# ============================================================ わざに つかう 部品（まんなかが 原点）
def clockfx(K):
    needle(K, 'Hand', T4(0, 0, 0), 1, .3, GO, True, .2)      # 長い 針の 剣（柄が 原点。+Y が さき）
    K.slab('Blade', [(0, 1), (.13, .74), (.085, .69), (.05, .1), (-.05, .1), (-.085, .69), (-.13, .74)], .05, 1, 'metal', T4(0, 0, 0), bevel=0, neon=True)
    cog(K, 'Cog', T4(0, 0, 0), .84, .6, 12, .16, GO, .16, 4, .2)
    K.ring('Dial', (0, 0, 0), 1, .035, 1, rot=(90, 0, 0), seg=48, rs=5, neon=True); K.ring('Dial', (0, 0, 0), .68, .014, 1, rot=(90, 0, 0), seg=40, rs=4, neon=True)
    for i in range(24): a = i * math.tau / 24; l, t = (.22, .03) if i % 6 == 0 else (.15, .018) if i % 2 == 0 else (.07, .012); K.slab('Dial', [(-t, .93 - l), (t, .93 - l), (t, .93), (-t, .93)], .03, 1, 'metal', Matrix.Rotation(a, 4, 'Z'), bevel=0, neon=True)
    def shard(p, a0, a1):   # われた 歯車の かけら
        n = 4; w = (a1 - a0) / n; P = []
        for i in range(n): P += [((i + t) * w + a0, r) for t, r in ((.1, .8), (.25, 1), (.7, 1), (.85, .8))]
        P = [(math.cos(a) * r - .55, math.sin(a) * r) for a, r in P] + [(math.cos(a) * r - .55, math.sin(a) * r) for a, r in ((a1, .62), ((a0 + a1) / 2, .55), (a0, .6))]; K.slab(p, P, .16, GO, 'metal', T4(0, 0, 0), bevel=.02)
    shard('Shard', -.6, .6)


CHRONO = {'chrono': (chrono, '6fe9ff'), 'g_chrono': (g_chrono, '6fe9ff'), 'clockfx': (clockfx, '6fe9ff'), 'chrono2': (chrono2, '4fe6ff'), 'g_chrono2': (g_chrono2, '4fe6ff')}
