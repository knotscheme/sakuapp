"""新ヒロイン 3人の ふだんの 装備（自分の アバターの うえに つける）"""
from girls2 import *
import girls
from gear import mitt, cuff, boot, pad, belt, strap


def ringy(K, part, ys, r, cx, col, kind='gold', h=.05): [K.loft(part, [(y + h, r, r, cx, 0, 5), (y - h, r, r, cx, 0, 5)], col, kind, seg=26, sub=1, bevel=.02) for y in ys]


def g_melody(K, C=STM):
    evo = C is EVM; a = lambda c, n: lerp(C['arm2'], C['arm'], n.y * .5 + .65); G = C['rim']; m = 'gloss'; dk = lambda c, n: lerp(tuple(v * .6 for v in C['suit']), C['suit'], n.y * .5 + .6)
    catphones(K, z=.0, col=C['arm'] if evo else GR, rim=G, r=.31, s=1.02)
    K.tube(HEAD, smooth([(-.78, 1.5, -.1), (-.8, 1.22, -.42), (-.5, 1.1, -.72)], 5), .03, G, 'gold', seg=6); K.ball(HEAD, (-.46, 1.1, -.75), (.09, .07, .08), GR, m, u=12, v=8)   # マイク
    mitt(K, dk, m, 1.0); cuff(K, -.84, .1, .57, .59, a, m, bevel=.05); pad(K, a, m, .66, .5, bevel=.05); spk(K, UA, T4(2.18, .8, 0, 0, -90), .3, rim=G, neon=True); ringy(K, LA, (.08, -.76), .635, 1.5, G)
    eqbars(K, LA, T4(2.1, -.34, 0, 0, 90) @ T4(0, 0, 0, 0, 0, 90), (.1, .22, .32, .16, .26, .12), .055, .095, th=.07); K.loft(UA, [(.42, .68, .7, 1.55, 0, 3.6), (.52, .68, .7, 1.55, 0, 3.6)], G, 'gold', seg=24, sub=1, bevel=.02)
    # みじかい ジャケットと むねの スピーカー
    for x in (1, -1):
        K.slab(CHEST, [(x * .98, .92), (x * .52, .98), (x * .3, .2), (x * .42, -.3), (x * .98, -.2)], .16, a, m, T4(0, 0, -.55), bevel=.05); K.tube(CHEST, [(x * .52, .98, -.65), (x * .3, .2, -.66), (x * .42, -.3, -.65), (x * .98, -.2, -.64)], .03, G, 'gold', seg=6); K.box(CHEST, (x * .72, 1.02, 0), (.46, .12, 1.24), a, m, bevel=.05)
        eqbars(K, CHEST, T4(x * .74, .5, -.65), (.06, .16, .11, .06), .04, .07)
    spk(K, CHEST, T4(0, .3, -.6), .3, neon=True, rim=G); K.slab(CHEST, [(-.98, .92), (.98, .92), (.9, -.2), (-.9, -.2)], .14, a, m, T4(0, 0, .56), bevel=.05); spk(K, CHEST, T4(0, .4, .62, 0, 180), .34, neon=True, rim=G)
    pleats(K, -.7, 1.04, .6, .72, C['skirt'], G, 18, .32); belt(K, a, G, m); spk(K, HIP, T4(-1.06, -.84, -.1, 0, 78), .2, neon=True, rim=G)
    boot(K, dk, m, sole=G); ringy(K, LL, (-2.1, -2.62), .605, .5, G); spk(K, LL, T4(1.06, -2.36, 0, 0, -90), .23, rim=G, neon=True); eqbars(K, LL, T4(.5, -2.45, -.6), (.08, .18, .26, .18, .08), .05, .09); K.box(FOOT, (.5, -2.78, -.7), (.9, .2, .36), a, m, bevel=.09)
    if evo:
        for q, z in ((1.4, -.15), (1.7, .15)): K.horn(UA, (q, 1.05, z), (q + .14, 1.45, z), .12, G, 'gold', n=3, seg=8)
        for x in (1, -1):
            M = T4(x * 1.25, 1.0, 1.05, 0, x * 16, x * -24); K.slab(CHEST, [(-.44, -.9), (.44, -.9), (.52, .7), (0, 1.3), (-.52, .7)], .46, a, m, M, bevel=.07); K.tube(CHEST, [M @ V((*q, -.24)) for q in ((-.44, -.9), (.44, -.9), (.52, .7), (0, 1.3), (-.52, .7), (-.44, -.9))], .035, G, 'gold', seg=6)
            for y, r in ((-.44, .35), (.22, .27), (.72, .17)): spk(K, CHEST, M @ T4(0, y, -.25), r, neon=True, rim=G, cone=rgb('8a1a20')); spk(K, CHEST, M @ T4(0, y, .25, 0, 180), r, neon=True, rim=G, cone=rgb('8a1a20'))
            K.tube(CHEST, [(x * .3, .5, .5), (x * .85, .6, 1.0)], .08, G, 'metal', seg=6)


def g_papillon(K, C=PS):
    evo = C['evo']; G = C['rim']; a = lambda c, n: lerp(C['arm2'], C['arm'], n.y * .5 + .65); m = 'gloss'; ed = 'gold' if evo else 'gloss'; P_ = C['key']; dk = C['suit']; PD = C['pad']
    # 触角の カチューシャ と ちょうの かざり
    K.tube(HEAD, [(math.cos(D(t)) * .7, 1.82 + math.sin(D(t)) * .66, -.1) for t in range(4, 177, 9)], .05, G if evo else rgb('6a58b8'), ed, seg=8, flatz=1.5)
    for s in (1, -1):
        Q = smooth([(s * .2, 2.44, -.12), (s * .3, 2.78, -.24), (s * .5, 3.0, -.26), (s * .68, 2.94, -.2)], 5); K.tube(HEAD, Q, [.045 - .015 * i / len(Q) for i in range(len(Q))], G if evo else rgb('8a72d8'), ed, seg=7); K.ball(HEAD, Q[-1], (.085, .085, .085), 1, neon=True, u=12, v=8)
    minifly(K, HEAD, T4(.58, 2.24, -.36, -8, -30, -18), P_, .24)
    # 花びらの むね当て
    for x in (1, -1):
        for i, (pts) in enumerate((((0, .74), (x * .5, .92), (x * .96, .8), (x * .9, .3), (x * .5, .04), (0, .16)), ((0, .16), (x * .5, .04), (x * .86, .22), (x * .7, -.3), (x * .3, -.62), (0, -.7)))):
            K.slab(CHEST, list(pts), .16 - .03 * i, a, m, T4(0, 0, -.55 + i * .01), bevel=.05); K.tube(CHEST, [(*q, -.645 + i * .02) for q in pts[1:]], .028, G, ed, seg=6)
        K.vein(CHEST, [(x * .12, .3, -.66), (x * .34, .46, -.66), (x * .7, .62, -.66)], .018, 1, bvh=K.surf(CHEST), lift=.004); K.box(CHEST, (x * .72, 1.02, 0), (.42, .12, 1.22), a, m, bevel=.05)
    K.gem(CHEST, (0, .28, -.64), (0, 0, -1), .3, .13, 1, neon=True, n=6); K.slab(CHEST, [(-.94, .9), (.94, .9), (.6, -.3), (0, -.6), (-.6, -.3)], .14, a, m, T4(0, 0, .55), bevel=.05)
    furcollar(K, C, 1.06, .62, .5, 1.5)
    # かた：花びら 2まい
    pad(K, a, m, .64, .56, bevel=.05)
    for i, (t, l) in enumerate(((-30, .62), (-58, .5))):
        M = T4(1.72, 1.06 - i * .1, 0, 0, 0, t); K.slab(UA, [(-.1, -.46), (.3, -.4), (l + .2, 0), (.3, .4), (-.1, .46)], .09, PD if i else a, m, M @ T4(0, 0, 0, 90), bevel=.03); K.tube(UA, [M @ V((x, .05, y)) for x, y in ((-.1, -.46), (.3, -.4), (l + .2, 0), (.3, .4), (-.1, .46))], .026, G, ed, seg=5)
    mitt(K, dk, m, .98); cuff(K, -.8, .02, .55, .58, a, m, bevel=.05); ringy(K, LA, (.0, -.74), .625, 1.5, G, ed); minifly(K, LA, T4(2.12, -.36, 0, 0, -90), P_, .24)
    petalskirt(K, C, a, -.66, 11, .74, 24, .34, 1.0, .58); belt(K, G, PD, ed); minifly(K, HIP, T4(0, -.74, -.7), P_, .2)
    boot(K, dk, m, sole=G); ringy(K, LL, (-2.08, -2.66), .605, .5, G, ed); K.slab(LL, [(-.34, .14), (0, .42), (.34, .14), (.24, -.3), (0, -.46), (-.24, -.3)], .12, a, m, T4(.5, -2.3, -.6), bevel=.04); K.gem(LL, (.5, -2.24, -.66), (0, 0, -1), .2, .08, 1, neon=True, n=6)
    # はね
    for sh, y, rz, k in (('U', .5, 8, 1.2), ('L', .25, 0, 1.12)): bwing(K, WING, sh, P_, T4(.3, y, .72 + (.05 if sh == 'L' else 0), 0, -16, rz), k)


def g_mirror(K, C=MS):
    evo = C['evo']; G = C['rim'] if evo else rgb('56627a'); ch = C['ch']; ek = 'gold' if evo else 'gloss'; dk = C['suit'] if evo else rgb('23262f'); sh_ = lambda i: lerp(rgb('30304a') if evo else rgb('9db2cf'), rgb('9a9ac8') if evo else (1, 1, 1), i % 4 / 3 * .75 + .2); tr = G if evo else rgb('55647c')
    # かけらの かんむり（うしろへ ながれる）
    K.loft(HEAD, [(1.98, .635, .645, 0, 0, 3), (2.12, .62, .63, 0, 0, 3)], G if evo else ch, 'gold' if evo else 'chrome', seg=30, sub=1, bevel=.02); K.gem(HEAD, (0, 2.08, -.66), (0, .1, -1), .26, .12, 1, neon=True, n=6)
    for row, (y, n, sp, l, up) in enumerate(((2.12, 9, 150, .62, .5), (1.98, 10, 142, .6, .1), (1.76, 9, 120, .54, -.35))):
        for i in range(n):
            t = i / (n - 1) * 2 - 1; q = D(90 + t * sp * .82); p = V((math.cos(q) * .6, y, math.sin(q) * .6)); shard(K, HEAD, along(p, (math.cos(q) * .8, up, math.sin(q) * .5 + .75), (0, 1, 0), (i % 3 - 1) * 9), l * (.86 + .2 * math.sin(i * 2.3 + row) ** 2), .14, sh_(i * 7 + row * 3), tr if (i + row) % 2 else None, .035)
    # むね
    K.slab(CHEST, [(-.96, .84), (-.4, .96), (.4, .96), (.96, .84), (.92, .24), (.5, -.04), (0, .06), (-.5, -.04), (-.92, .24)], .18, ch, 'chrome', T4(0, 0, -.56), bevel=.07); K.slab(CHEST, [(-.62, -.02), (0, .06), (.62, -.02), (.46, -.5), (0, -.8), (-.46, -.5)], .13, ch, 'chrome', T4(0, 0, -.55), bevel=.045)
    K.tube(CHEST, [(x, y, -.655) for x, y in ((-.92, .24), (-.5, -.02), (0, .07), (.5, -.02), (.92, .24))], .03, tr, ek, seg=6); K.gem(CHEST, (0, .42, -.66), (0, 0, -1), .3, .13, 1, neon=True, n=4); K.slab(CHEST, [(-.94, .92), (.94, .92), (.7, -.3), (-.7, -.3)], .14, ch, 'chrome', T4(0, 0, .55), bevel=.05)
    for x in (1, -1): K.box(CHEST, (x * .72, 1.02, 0), (.42, .12, 1.22), ch, 'chrome', bevel=.05); K.vein(CHEST, [(x * .2, .48, -.66), (x * .5, .6, -.66), (x * .82, .56, -.66)], .016, 1, bvh=K.surf(CHEST), lift=.004); K.vein(CHEST, [(x * .06, -.12, -.63), (x * .24, -.3, -.63), (x * .04, -.56, -.63)], .014, tr, neon=False, kind=ek, bvh=K.surf(CHEST), lift=.004)
    for r, (y, n, l) in enumerate(((.8, 6, .9), (.5, 7, .95), (.18, 6, .9))):
        for i in range(n): t = i / (n - 1) * 2 - 1; shard(K, CHEST, along((t * .78, y - abs(t) * .05, .64 + .05 * (i % 2)), (t * 1.4, -.2 - r * .25 - (1 - abs(t)) * .4, .6), (0, 0, 1), t * -16), l, .17, sh_(i * 5 + r), tr if i % 2 else None, .035)
    pad(K, ch, 'chrome', .66, .62, bevel=.06); K.loft(UA, [(.4, .62, .64, 1.55, 0, 3.6), (.62, .63, .65, 1.55, 0, 3.6)], ch, 'chrome', seg=24, sub=1, bevel=.05); ringy(K, UA, (.62,), .665, 1.54, tr, ek, .03)
    mitt(K, dk, 'gloss', .98); cuff(K, -.8, .04, .55, .58, ch, 'chrome', bevel=.05); ringy(K, LA, (.02, -.74), .62, 1.5, tr, ek, .035); K.gem(LA, (2.1, -.36, 0), (1, 0, 0), .24, .09, 1, neon=True, n=4)
    belt(K, ch, G if evo else ch, 'chrome')
    for i in range(12): q = math.tau * (i + .5) / 12 - math.pi / 2; M = T4(math.cos(q) * 1.0, -.72, math.sin(q) * .56) @ Matrix.Rotation(-(q + math.pi / 2), 4, 'Y') @ Matrix.Rotation(D(18), 4, 'X'); L_ = .62 - .12 * (i % 2); K.slab(HIP, [(-.16, .04), (.16, .04), (.25, -L_ * .5), (0, -L_), (-.25, -L_ * .5)], .05, sh_(i * 5), 'chrome', M, bevel=.014, seg=1)
    boot(K, ch, 'chrome', sole=G); ringy(K, LL, (-2.08, -2.68), .605, .5, tr, ek, .035); K.slab(LL, [(-.28, .16), (0, .4), (.28, .16), (.3, -.14), (0, -.4), (-.3, -.14)], .16, ch, 'chrome', T4(.5, -2.18, -.6), bevel=.06)
    if evo:
        for i in range(9): q = math.tau * i / 9 - math.pi / 2; l = .42 if i == 0 else .26; b_ = V((math.cos(q) * .6, 2.12, math.sin(q) * .6)); K.horn(HEAD, b_, b_ + V((math.cos(q) * .08, l, math.sin(q) * .08)), .08, G, 'gold', n=3, seg=6)


GIRLS3 = {'g_melody': (g_melody, '74f0ff'), 'g_melody2': (lambda K: g_melody(K, EVM), 'ff5a2a'), 'g_papillon': (g_papillon, 'b88cff'), 'g_papillon2': (lambda K: g_papillon(K, PE), '6ff0e6'), 'g_mirror': (g_mirror, '8fe6ff'), 'g_mirror2': (lambda K: g_mirror(K, ME), 'ffd84a')}
