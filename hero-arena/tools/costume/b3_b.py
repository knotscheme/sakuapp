"""フレイム・アイス・ボルト・シャドウ"""
from base3 import *

# ---------------------------------------------------------------- フレイム
FB, FH = rgb('171414'), rgb('2e2927'); FR, FO, FY = rgb('d42a0a'), rgb('ff7a14'), rgb('ffe04a')
fb = lambda c, n: lerp(FB, FH, n.y * .4 + .3)


def fire(K, part, at_, d, ln, w, bend=(0, 0, 0), cols=(FY, FO, FR), seed=0, flat=.42):
    """ペンで かいた ような 炎の 舌：S字に うねって、先が わかれる"""
    q = __import__('random').Random(seed * 31 + 5); a, D, b = V(at_), V(d).normalized(), V(bend); side = D.cross(V((0, 0, 1)) if abs(D.z) < .8 else V((1, 0, 0))).normalized(); sg = 1 if seed % 2 else -1
    def tongue(o, L, W, ph, lean, t0=0):
        n = 9; P, R = [], []
        for i in range(n + 1): t = i / n; P.append(o + D * L * t + b * L * 1.6 * t * t + side * sg * (math.sin(t * 4.4 + ph) * .13 * L * (.3 + t) + lean * L * t * t)); R.append(W * (.55 + 1.5 * t if t < .3 else 1.0 * (1 - (t - .3) / .7) ** .85))
        f = lambda c, nn: (lambda u: lerp(cols[0], cols[1], u * 2.1) if u < .48 else lerp(cols[1], cols[2], (u - .48) * 2.6))(max(0, min(1, t0 + (1 - t0) * (c - o).dot(D) / L)) + .12 * abs((c - o).dot(side)) / W)
        K.tube(part, P, R, f, 'flame', seg=8, flatz=flat); return P
    P = tongue(a, ln, w, q.random() * .6, .0)
    if ln > .4: tongue(P[3] + side * sg * w * .4, ln * .52, w * .55, 1.0, .35, .3); tongue(P[4] - side * sg * w * .3, ln * .4, w * .45, .4, -.35, .42)


def firering(K, p, cx, y, r, n, ln, w, up=1, ph=0, back=.5, seed=0, tw=0):
    for i in range(n): a = i * math.tau / n + ph; d = V((math.cos(a), 0, math.sin(a))); fire(K, p, V((cx, y + .05 * (i % 2), 0)) + d * r, d * .55 + V((0, up, back)), ln * (1 if i % 2 else .72), w, bend=(0, .15, .1), seed=seed + i)


hotc = lambda y0, y1: lambda c, n: lerp(rgb('7a2210'), fb(c, n), (c.y - y0) / (y1 - y0))


def fl_fore(K, s=1, big=0):
    farm(K, hotc(-1.0, -.1), 'ink', 1.0 * s); b = K.surf(LA)
    crack(K, LA, [(1.35, .02, -.5), (1.6, -.22, -.6), (1.42, -.46, -.6), (1.55, -.74, -.5)], .034, [(1, (1.95, -.28, -.2)), (2, (1.1, -.56, -.3))], 3); crack(K, LA, [(1.95, -.05, .1), (1.98, -.35, .0), (1.85, -.7, .1)], .03, [(1, (1.8, -.46, .5))], 5)
    firering(K, LA, 1.5, -.74, .17 * s, 7, .85 + .1 * big, .14 * s, seed=1); firering(K, LA, 1.5, -.4, .2 * s, 4, .62 + .1 * big, .12 * s, ph=.6, seed=11)


def fl_hand(K, s=1):
    fist2(K, lambda c, n: lerp(rgb('c2411a'), rgb('6a1c0c'), (c.y + 1.4 * 1) * 1.5 + .2), 'ink', 1.16 * s); crack(K, HAND, [(1.75, -.86, -.2), (1.85, -1.05, .02), (1.85, -1.2, -.12)], .026, [(1, (1.85, -1.1, .3))], 7)
    for i in range(5): a = i * math.tau / 5 + .3; fire(K, HAND, (1.5 + math.cos(a) * .2 * s, -.92, math.sin(a) * .26 * s), (math.cos(a) * .8, 1, math.sin(a) * .6 + .5), .62, .12 * s, seed=i + 20)


def fl_shin(K, s=1, big=0):
    calf(K, hotc(-3.0, -2.2), 'ink', 1.0 * s); crack(K, LL, [(.45, -1.95, -.5), (.62, -2.2, -.5), (.42, -2.45, -.5), (.55, -2.8, -.4)], .034, [(1, (.95, -2.3, -.1)), (2, (.1, -2.55, -.2))], 8)
    firering(K, LL, .5, -2.7, .13 * s, 7, .82 + .1 * big, .13 * s, seed=31, back=.7); firering(K, LL, .5, -2.36, .17 * s, 4, .56 + .1 * big, .11 * s, ph=.5, seed=41, back=.8)


def fl_foot(K, s=1): boot2(K, lambda c, n: lerp(rgb('8a2a10'), rgb('4a160c'), (c.y + 3) * 2.4), 'ink', 1.0 * s, None); [fire(K, FOOT, (.5 + x * s, -2.74, .16 * s), (x * 2, .8, 1), .42, .09, seed=i + 50) for i, x in enumerate((-.12, .12, 0))]


def visor_face(K, k=1):
    pass


@reg('flame', 'ffb52a', 27000)
def flame_(K):
    bod(K, fb, 'ink', .84, .84, .84, .86, sj=.75); hip2(K, fb, 'ink', .84, .88); uarm(K, fb, 'ink', .95); thigh(K, fb, 'ink', .98); fl_fore(K); fl_hand(K, .98); fl_shin(K); fl_foot(K)
    H = HEAD; MB = lambda c, n: lerp(rgb('17171a'), rgb('4a4a52'), n.y * .5 + .3); neck(K, fb, 'ink')
    # 黒い 兜：うしろへ なでる とさか・耳の ひれ・とがった あご
    K.ball(H, (0, 1.72, .04), (.4, .43, .46), MB, 'inkm', u=24, v=16); K.loft(H, [(1.12, .11, .12, 0, -.3, 3), (1.24, .2, .22, 0, -.24, 3), (1.45, .32, .36, 0, -.1, 2.6), (1.7, .39, .43, 0, -.02, 2.4)], MB, 'inkm', seg=22); sculpt(K, H, .02, 1)
    K.tube(H, [(0, 1.98, -.36), (0, 2.16, -.12), (0, 2.18, .16), (0, 2.06, .4)], [.05, .075, .085, .05], MB, 'inkm', seg=8)
    for x in (1, -1):
        K.tube(H, [(x * .2, 1.92, -.36), (x * .24, 2.1, -.1), (x * .24, 2.1, .2)], [.02, .035, .03], rgb('0a0a0c'), 'inkm', seg=6)
        M = Matrix.Translation((x * .39, 1.72, .06)) @ Euler((0, x * -.12, 0)).to_matrix().to_4x4() @ Matrix.Rotation(math.pi / 2, 4, 'Y')
        K.slab(H, [(.16, -.24), (.22, .0), (.1, .2), (.0, .3), (-.16, .5), (-.62, .74), (-.36, .4), (-.6, .36), (-.3, .08), (-.36, -.04), (-.16, -.2)], .09, MB, 'inkm', M, bevel=.025); K.slab(H, [(-.2, .1), (-.06, .2), (-.24, .5)], .11, FO, 'flame', M, bevel=.01)
        K.ring(H, (x * .43, 1.58, .02), .12, .035, MB, 'inkm', rot=(0, 0, 90), seg=16); K.ball(H, (x * .43, 1.58, .02), (.05, .09, .09), rgb('2a2a30'), 'inkm')
        plate(K, H, [(-.02, .1), (.34, .2), (.36, .1), (.27, -.12), (.17, -.38), (.02, -.46)], .1, MB, Matrix.Translation((0, 1.5, -.4)) @ Euler((0, x * .0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)))
        for i in range(3): K.slab(H, [(0, 0), (.035, .0), (.035, .12 - i * .02), (0, .13 - i * .02)], .05, 1, 'skin', Matrix.Translation((x * (.12 + .05 * i), 1.3 + .02 * i, -.455 + .02 * i)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True)
        K.slab(H, [(0, -.075), (.36, .055), (.39, .15), (.02, .02), (0, .0)], .06, 1, 'skin', Matrix.Translation((0, 1.66, -.455)) @ Euler((0, x * -.2, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True)
    K.slab(H, [(-.38, .14), (0, .02), (.38, .14), (.3, .26), (0, .18), (-.3, .26)], .12, MB, 'inkm', Matrix.Translation((0, 1.68, -.4)), bevel=.03); K.slab(H, [(-.05, .16), (.05, .16), (.03, -.2), (0, -.26), (-.03, -.2)], .1, MB, 'inkm', Matrix.Translation((0, 1.42, -.47)), bevel=.02)
    # あかく もえる ひび（筋肉の みぞに そって）
    c = lambda p, P, r=.026, br=(), sd=1: crack(K, p, P, r * .56, br, sd, .018)
    for x in (1, -1):
        c(CHEST, [(x * .03, .74, -.6), (x * .3, .82, -.55), (x * .62, .78, -.45), (x * .88, .6, -.3)], .026, [(1, (x * .36, .6, -.6)), (2, (x * .62, .56, -.6))], 21 + x); c(CHEST, [(x * .04, .3, -.6), (x * .3, .24, -.6), (x * .62, .28, -.5), (x * .82, .42, -.3)], .03, [(1, (x * .4, .44, -.6))], 23 + x); c(CHEST, [(x * .36, .14, -.5), (x * .33, -.2, -.5), (x * .38, -.54, -.5), (x * .3, -.84, -.4)], .024, [(1, (x * .6, -.12, -.3))], 25 + x)
        c(CHEST, [(x * .12, .95, .5), (x * .36, .6, .6), (x * .3, .2, .6), (x * .14, -.3, .5)], .03, [(1, (x * .7, .56, .5)), (2, (x * .6, .06, .5))], 27 + x); c(HIP, [(x * .56, -.5, -.3), (x * .4, -.8, -.5), (x * .14, -1.12, -.4)], .03, [], 29 + x)
    c(CHEST, [(0, .78, -.6), (0, .4, -.6), (0, 0, -.6), (0, -.45, -.6), (0, -.8, -.5)], .024, [], 31)
    c(UA, [(1.2, .82, -.4), (1.5, .6, -.5), (1.42, .3, -.5), (1.56, .02, -.4)], .03, [(1, (1.85, .6, -.2)), (2, (1.2, .2, -.3))], 33); c(UA, [(1.9, .8, .1), (1.85, .45, .1), (1.75, .1, .1)], .026, [(1, (1.6, .4, .5))], 34)
    c(UL, [(.55, -.95, -.5), (.72, -1.25, -.5), (.5, -1.55, -.5), (.6, -1.85, -.4)], .032, [(1, (1.0, -1.35, -.1)), (2, (.2, -1.6, -.2))], 35); c(UL, [(.95, -1.0, .1), (.9, -1.4, .1), (.75, -1.8, .1)], .026, [], 36)
    # せなか・かた・ももの 炎
    for i, (x, y, z, dx, l) in enumerate(((.7, .9, .22, .9, .9), (-.7, .9, .22, -.9, .9), (.34, .98, .36, .4, 1.15), (-.34, .98, .36, -.4, 1.15), (0, .8, .42, .1, 1.35), (.5, .45, .44, .8, .8), (-.5, .45, .44, -.8, .8))): fire(K, CHEST, (x, y, z), (dx, .9, .9), l, .17, bend=(dx * .1, .1, .1), seed=i + 60)
    for i, (x, z, l) in enumerate(((1.4, .2, .8), (1.68, .08, .72), (1.55, -.1, .5))): fire(K, UA, (x, .8, z), (x - 1.1, .9, .6), l, .13, seed=i + 70)
    for i, (x, y, z) in enumerate(((.78, -1.5, .1), (.6, -1.3, .28), (.3, -1.6, .2))): fire(K, UL, (x, y, z), (x - .5, .8, .8), .55, .1, seed=i + 80)
    glowpaint(K, FO, .06, .8)


@reg('g_flame', 'ffb52a', 19000)
def g_flame(K):
    MB = lambda c, n: lerp(rgb('17171a'), rgb('4a4a52'), n.y * .5 + .3)
    fl_fore(K, 1.42, 1); fl_hand(K, 1.22); fl_shin(K, 1.5, 1); fl_foot(K, 1.36)
    K.loft(LA, [(.16, .44, .46, 1.5, 0, 3), (-.06, .46, .48, 1.5, 0, 3)], MB, 'inkm', seg=22, bevel=.02); K.loft(LL, [(-1.9, .46, .48, .5, 0, 3), (-2.1, .46, .48, .5, 0, 3)], MB, 'inkm', seg=22, bevel=.02)
    # かたあて：黒い 鋼と 炎
    K.loft(UA, [(1.12, .2, .24, 1.42, 0), (1.02, .46, .5, 1.47, 0, 3), (.78, .6, .62, 1.52, 0, 3.4), (.5, .61, .63, 1.53, 0, 3.4)], MB, 'inkm', seg=26); crack(K, UA, [(1.3, 1.0, -.6), (1.6, .8, -.7), (1.45, .55, -.7)], .036, [(1, (2.1, .8, -.3))], 3); crack(K, UA, [(2.1, .95, .0), (2.2, .7, .1), (2.2, .5, -.05)], .034, [], 4)
    for i, (x, z, l) in enumerate(((1.5, .1, .85), (1.76, .22, .74), (1.76, -.18, .66), (1.45, -.2, .5))): fire(K, UA, (x, 1.0, z), (x - 1.2, .9, .4 + z), l, .15, seed=i + 5)
    K.box(CHEST, (0, .42, -.54), (1.74, 1.1, .12), fb, 'ink', bevel=.06)
    for x in (1, -1): K.ball(CHEST, (x * .42, .6, -.56), (.42, .28, .14), fb, 'ink'); [K.ball(CHEST, (x * .18, y, -.58), (.17, .12, .07), fb, 'ink') for y in (.2, -.02)]
    sculpt(K, CHEST, .024); crack(K, CHEST, [(0, .92, -.8), (0, .6, -.8), (0, .2, -.8), (0, -.1, -.7)], .034, [], 6)
    for x in (1, -1): crack(K, CHEST, [(x * .04, .34, -.8), (x * .4, .3, -.8), (x * .8, .46, -.7)], .032, [(1, (x * .46, .6, -.8))], 7 + x); K.box(CHEST, (x * .6, 1.02, 0), (.24, .1, 1.16), MB, 'inkm', bevel=.03)
    K.box(CHEST, (0, .4, .56), (1.6, 1.0, .12), fb, 'ink', bevel=.05)
    for i, x in enumerate((-.55, 0, .55)): fire(K, CHEST, (x, .7, .58), (x * .7, 1, .6), .9 + (x == 0) * .3, .16, seed=i + 9)
    K.loft(HIP, [(-.84, 1.05, .57, 0, 0, 5), (-.62, 1.05, .57, 0, 0, 5)], MB, 'inkm', seg=32, sub=1, bevel=.02); K.box(HIP, (0, -.73, -.6), (.34, .2, .1), MB, 'inkm', bevel=.03); K.box(HIP, (0, -.73, -.65), (.22, .06, .03), 1, bevel=0, neon=True)
    # 兜の ひたいあてと 耳の ひれ（かおは 見える）
    K.loft(HEAD, [(1.92, .62, .63, 0, .0, 4), (2.08, .6, .61, 0, .0, 3.4), (2.22, .48, .5, 0, .02, 2.8), (2.29, .2, .22, 0, .04)], MB, 'inkm', seg=28); K.tube(HEAD, [(0, 2.08, -.6), (0, 2.3, -.3), (0, 2.4, .1), (0, 2.26, .5)], [.05, .08, .1, .06], MB, 'inkm', seg=8)
    for x in (1, -1):
        M = Matrix.Translation((x * .64, 1.8, .06)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'); K.slab(HEAD, [(.2, -.32), (.26, .0), (.14, .24), (.0, .36), (-.12, .62), (-.44, .98), (-.34, .5), (-.5, .34), (-.36, .08), (-.4, -.04), (-.18, -.26)], .12, MB, 'inkm', M, bevel=.03); K.slab(HEAD, [(-.2, .1), (-.04, .24), (-.26, .6)], .15, 1, 'skin', M, bevel=0, neon=True)
        K.slab(HEAD, [(0, -.03), (.5, .07), (.52, .15), (0, .05)], .06, 1, 'skin', Matrix.Translation((0, 1.98, -.64)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True)
    for i, (x, z) in enumerate(((0, .0), (.2, .2), (-.2, .2), (0, .36))): fire(K, HEAD, (x, 2.22, z), (x * 1.4, 1, .7), .62, .13, seed=i + 14)
    glowpaint(K, FO, .06, .8)


# ---------------------------------------------------------------- アイス
IU, IUH = rgb('1c2636'), rgb('3c4c68'); I0, I1, I2 = rgb('7fcfe4'), rgb('b8ecf7'), rgb('f2feff')
iu = lambda c, n: lerp(IU, IUH, n.y * .4 + .35); ic = lambda c, n: lerp(I0, I2, n.y * .4 - n.z * .25 + .42)


def ish(K, p, c, r, n=16, rot=None, sq=.7):
    """氷の よろい：大きな 面の カット"""
    q = K.rnd; bm = bmesh.new(); g = math.pi * (3 - 5 ** .5); ph = q.random() * 6
    for i in range(n): y = 1 - 2 * (i + .5) / n; e = (1 - y * y) ** .5; a = g * i + ph; v = V((math.cos(a) * e, y, math.sin(a) * e)); bm.verts.new(V([math.copysign(abs(t) ** sq, t) for t in v]) * (.88 + q.random() * .24))
    h = bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[x for x in h['geom_interior'] if isinstance(x, bmesh.types.BMVert)], context='VERTS'); bmesh.ops.dissolve_limit(bm, angle_limit=.24, verts=bm.verts, edges=bm.edges)
    bm.transform(Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*[t * 1.1 for t in r], 1))); return K.add(p, bm, ic, 'inkice', bevel=.01)
def isp(K, p, b, d, l, w, n=5): K.gem(p, b, d, l, w, ic, 'inkice', n=n)


def ic_fore(K, s=1):
    farm(K, iu, 'ink', 1.04 * s); o = lambda x, y, z: (1.5 + x * s, y, z * s)
    ish(K, LA, o(.12, -.5, -.02), (.25 * s, .3, .27 * s), 20); ish(K, LA, o(.16, -.2, -.02), (.22 * s, .24, .26 * s), 16); ish(K, LA, o(.02, -.42, -.22), (.18 * s, .26, .12 * s), 14)
    for x, y, z, d, l, w in ((.24, -.1, 0, (.5, 1, .1), .62, .12), (.24, -.2, .14, (.8, 1, .4), .5, .1), (.24, -.2, -.14, (.8, 1, -.3), .5, .1), (.28, -.38, .04, (1, .8, .1), .42, .09)): isp(K, LA, o(x, y, z), d, l * (.6 + .4 * s), w * s)
    for i in range(5): a = i * math.tau / 5; ish(K, LA, o(math.cos(a) * .16, -.76, math.sin(a) * .19), (.13 * s, .08, .13 * s), 12)


def ic_hand(K, s=1):
    fist2(K, lambda c, n: lerp(rgb('8fc4dc'), rgb('d6f2fb'), n.y * .4 + .5), 'ink', 1.1 * s)
    for i, z in enumerate((-.25, -.085, .08, .235)): ish(K, HAND, (1.5 + .24 * s, -.8 - .36 * s, z * 1.1 * s), (.09 * s, .13 * s, .085 * s), 12)
    ish(K, HAND, (1.5 + .16 * s, -.8 - .12 * s, 0), (.13 * s, .15 * s, .24 * s), 14)


def ic_shin(K, s=1):
    calf(K, iu, 'ink', 1.05 * s); o = lambda x, y, z: (.5 + x * s, y, z * s)
    ish(K, LL, o(0, -1.86, -.2), (.19 * s, .2, .14 * s), 16); ish(K, LL, o(0, -2.22, -.17), (.2 * s, .26, .14 * s), 16); ish(K, LL, o(0, -2.58, -.14), (.17 * s, .22, .13 * s), 14); ish(K, LL, o(.18, -2.2, .02), (.12 * s, .32, .19 * s), 14); ish(K, LL, o(-.17, -2.24, .02), (.11 * s, .3, .18 * s), 14); isp(K, LL, o(.2, -2.04, .06), (.5, 1, .3), .42, .09 * s); isp(K, LL, o(.05, -1.92, -.28), (.1, 1, -.35), .34, .08 * s)
    ish(K, LL, o(0, -2.82, -.1), (.17 * s, .1, .14 * s), 12)


def ic_foot(K, s=1): boot2(K, iu, 'ink', 1.06 * s, rgb('0f1622')); ish(K, FOOT, (.5, -2.72, -.2 * s), (.17 * s, .12, .15 * s), 14)


@reg('ice', 'dcfaff', 26000)
def ice(K):
    bod(K, iu, 'ink', .84, .86, .84, .86, sj=.75); hip2(K, iu, 'ink', .84, .9); uarm(K, iu, 'ink', .95); thigh(K, iu, 'ink', .98); ic_fore(K); ic_hand(K, .96); ic_shin(K); ic_foot(K)
    a = lambda c, r_, *q: ish(K, CHEST, (c[0] * .92, c[1], c[2] * .9), r_, *q)
    for x in (1, -1):
        a((x * .4, .52, -.4), (.36, .29, .2), 22, (0, 0, x * -12)); a((x * .74, .46, -.26), (.2, .26, .2), 16); a((x * .15, .13, -.43), (.17, .13, .12), 14); a((x * .42, .16, -.36), (.18, .16, .14), 14, (0, 0, x * -24)); a((x * .15, -.14, -.42), (.15, .13, .11), 14); a((x * .4, -.14, -.32), (.14, .17, .12), 14); a((x * .13, -.4, -.4), (.13, .12, .1), 12)
        a((x * .42, .6, .36), (.38, .34, .16), 20); a((x * .3, .12, .34), (.26, .26, .13), 16); a((x * .2, -.32, .32), (.18, .24, .1), 14)
        ish(K, HIP, (x * .52, -.72, -.14), (.17, .16, .22), 14); ish(K, HIP, (x * .32, -.6, -.32), (.14, .12, .12), 12); ish(K, HIP, (x * .3, -.62, .3), (.24, .13, .12), 12)
    a((0, .3, -.47), (.1, .15, .1), 12); K.slab(CHEST, [(-.13, 0), (0, -.2), (.13, 0), (.09, .16), (-.09, .16)], .06, 1, 'skin', Matrix.Translation((0, .56, -.57)), bevel=.01, neon=True)
    K.slab(HIP, [(-.2, .14), (.2, .14), (.24, -.02), (0, -.34), (-.24, -.02)], .16, ic, 'inkice', Matrix.Translation((0, -.74, -.38)), bevel=.03)
    # かた：つららの 山
    ish(K, UA, (1.46, .74, 0), (.36, .3, .4), 24); ish(K, UA, (1.6, .46, -.1), (.24, .2, .28), 16); ish(K, UA, (1.6, .44, .16), (.24, .2, .22), 16)
    for i, (x, y, z, d, l, w) in enumerate(((1.42, .9, 0, (.12, 1, 0), .95, .17), (1.6, .86, -.12, (.5, 1, -.25), .66, .13), (1.6, .86, .16, (.5, 1, .3), .7, .13), (1.24, .92, -.1, (-.2, 1, -.2), .5, .1), (1.26, .92, .16, (-.15, 1, .3), .52, .1), (1.72, .72, 0, (1, .7, 0), .56, .12), (1.72, .62, .22, (1, .4, .4), .44, .1), (1.72, .62, -.22, (1, .4, -.4), .44, .1), (1.46, .8, -.3, (.2, .8, -.7), .4, .09), (1.7, .46, .0, (1, .05, 0), .34, .08))): isp(K, UA, (x, y, z), d, l, w, 5 if i % 2 else 6)
    ish(K, UL, (.74, -1.14, -.1), (.13, .36, .22), 18); ish(K, UL, (.62, -1.3, -.26), (.17, .26, .1), 16); isp(K, UL, (.8, -.96, -.02), (.5, 1, 0), .34, .08)
    # つるりと した 氷の 顔：面の カット
    H = HEAD; neck(K, iu, 'ink'); K.loft(H, [(1.13, .13, .15, 0, -.24, 2.6), (1.3, .25, .3, 0, -.14, 2.4), (1.55, .36, .42, 0, -.03), (1.82, .4, .46, 0, .02), (2.05, .3, .36, 0, .05), (2.17, .1, .12, 0, .06)], ic, 'inkice', seg=9, sub=1, flat=True)
    for x in (1, -1):
        K.slab(H, [(0, 0), (.32, .12), (.34, .22), (.0, .1)], .12, ic, 'inkice', Matrix.Translation((x * .02, 1.68, -.41)) @ Euler((0, x * -.22, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02); K.horn(H, (x * .08, 1.655, -.45), (x * .29, 1.73, -.355), .046, 1, neon=True, n=4, seg=6, bend=(0, -.02, -.015)); K.slab(H, [(-.05, -.1), (.12, .0), (.1, .1), (-.03, .04)], .1, ic, 'inkice', Matrix.Translation((x * .22, 1.5, -.36)) @ Euler((0, x * -.5, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02); ish(K, H, (x * .38, 1.64, .02), (.07, .17, .15), 12)
    K.slab(H, [(-.045, .16), (.045, .16), (.07, -.12), (0, -.16), (-.07, -.12)], .12, ic, 'inkice', Matrix.Translation((0, 1.56, -.43)), bevel=.02); K.slab(H, [(-.13, .06), (.13, .06), (.09, -.1), (-.09, -.1)], .12, ic, 'inkice', Matrix.Translation((0, 1.24, -.34)), bevel=.02)
    glowpaint(K, rgb('8fefff'), .08, .6)


@reg('g_ice', 'dcfaff', 18000)
def g_ice(K):
    ic_fore(K, 1.44); ic_hand(K, 1.2); ic_shin(K, 1.5); ic_foot(K, 1.36)
    ish(K, UA, (1.5, .86, 0), (.58, .3, .62), 28); ish(K, UA, (1.84, .6, -.24), (.26, .24, .34), 16); ish(K, UA, (1.84, .58, .28), (.26, .24, .32), 16)
    for i, (x, y, z, d, l, w) in enumerate(((1.44, 1.0, 0, (.12, 1, 0), 1.0, .19), (1.7, .98, -.2, (.5, 1, -.25), .76, .15), (1.7, .98, .22, (.5, 1, .3), .8, .15), (1.24, 1.02, -.24, (-.1, 1, -.3), .5, .11), (1.26, 1.02, .24, (-.1, 1, .3), .54, .11), (1.94, .84, 0, (1, .7, 0), .64, .14), (1.94, .72, .3, (1, .4, .4), .5, .12), (1.94, .72, -.3, (1, .4, -.4), .5, .12), (1.5, .9, -.5, (.2, .8, -.7), .46, .1))): isp(K, UA, (x, y, z), d, l, w, 5 if i % 2 else 6)
    K.box(CHEST, (0, .2, 0), (1.98, 1.4, 1.05), iu, 'ink', bevel=.05); K.loft(CHEST, [(.86, .98, .55, 0, 0, 5), (1.04, .8, .5, 0, 0, 4)], iu, 'ink', seg=28); a = lambda *q: ish(K, CHEST, *q)
    for x in (1, -1): a((x * .42, .54, -.54), (.4, .3, .16), 24, (0, 0, x * -12)); a((x * .84, .44, -.5), (.18, .28, .14), 16); a((x * .18, .12, -.55), (.19, .14, .1), 14); a((x * .52, .1, -.53), (.2, .18, .1), 14, (0, 0, x * -24)); a((x * .17, -.18, -.55), (.17, .14, .09), 14); a((x * .44, .5, .54), (.42, .44, .14), 22); a((x * .56, 1.0, 0), (.3, .12, .5), 18)
    K.slab(CHEST, [(-.15, 0), (0, -.24), (.15, 0), (.1, .19), (-.1, .19)], .08, 1, 'skin', Matrix.Translation((0, .56, -.71)), bevel=.01, neon=True)
    for i in range(12): a_ = i * math.tau / 12; ish(K, HIP, (math.cos(a_) * 1.0, -.72, math.sin(a_) * .55), (.24, .15, .14), 12, (0, -math.degrees(a_) - 90, 0))
    K.slab(HIP, [(-.26, .14), (.26, .14), (.3, -.04), (0, -.44), (-.3, -.04)], .16, ic, 'inkice', Matrix.Translation((0, -.74, -.6)), bevel=.03)
    for i in range(13):   # 氷の かんむり
        a_ = D_(-200 + i * 18.4); q = 1 - abs(i - 6) / 6; isp(K, HEAD, (math.cos(a_) * .6, 1.98, math.sin(a_) * .6), (math.cos(a_) * .28, 1, math.sin(a_) * .28), .36 + .5 * q, .1 + .05 * q); ish(K, HEAD, (math.cos(a_) * .6, 2.0, math.sin(a_) * .6), (.12, .1, .09), 12)
    for x in (1, -1): ish(K, HEAD, (x * .61, 1.66, .06), (.09, .26, .24), 14); isp(K, HEAD, (x * .64, 1.8, .12), (x * .5, 1, .6), .5, .1)
    glowpaint(K, rgb('8fefff'), .08, .6)


# ---------------------------------------------------------------- ボルト
VW, VWH = rgb('b9c0ca'), rgb('f4f6f9'); VY, VYD = rgb('f5b91e'), rgb('b87c08'); VK = rgb('16181d'); VC = rgb('c86a32')
vw = lambda c, n: lerp(VW, VWH, n.y * .4 + .6); vy = lambda c, n: lerp(VYD, VY, n.y * .4 + .75)


def vline(K, p, pts, w=.03, c=None): K.vein(p, pts, w, c or VY, neon=False, taper=False, kind='inkcl', lift=.0, seg=4)


def vo_fore(K, s=1):
    farm(K, vw, 'inkw', 1.0 * s); g = lambda y, r, *e: (y, r * s, r * 1.06 * s, 1.5, 0) + e
    K.loft(LA, [g(-.32, .27), g(-.42, .3), g(-.62, .285), g(-.82, .27)], vy, 'inky', seg=24); K.loft(LA, [g(-.27, .3), g(-.34, .32), g(-.4, .3)], vy, 'inky', seg=24, sub=1, bevel=.012)
    for i in range(14):   # 黒と 黄の しま
        a = i * math.tau / 14; d = V((math.cos(a), 0, math.sin(a) * 1.06)); e = V((math.cos(a + .26), 0, math.sin(a + .26) * 1.06)); r = .296 * s; K.tube(LA, [V((1.5, -.46, 0)) + d * r, V((1.5, -.62, 0)) + e * r], .026 * s, VK, 'inkb', seg=4)
    K.ring(LA, (1.5, -.68, 0), .29 * s, .035, VY, 'inky', seg=24); K.box(LA, (1.5 + .3 * s, -.5, 0), (.08, .22, .2 * s), VK, 'inkm', bevel=.03); K.box(LA, (1.5 + .34 * s, -.5, 0), (.03, .14, .1 * s), 1, bevel=.0, neon=True)


def vo_hand(K, s=1): fist2(K, vy, 'inky', 1.14 * s); K.ring(HAND, (1.5, -.84, 0), .21 * s, .05 * s, VY, 'inky', seg=20)


def vo_shin(K, s=1):
    calf(K, vw, 'inkw', 1.02 * s); o = lambda x, y, z: (.5 + x * s, y, z * s)
    plate(K, LL, [(-.13, .16), (.13, .16), (.17, 0), (.1, -.18), (-.1, -.18), (-.17, 0)], .14, vy, kind='inky', M=Matrix.Translation(o(0, -1.86, -.24)) @ Matrix.Scale(s ** .8, 4), bevel=.04)
    K.loft(LL, [(-2.1, .21 * s, .24 * s, .5, .01), (-2.2, .25 * s, .27 * s, .5, .01), (-2.56, .22 * s, .23 * s, .5, .01), (-2.76, .2 * s, .22 * s, .5, .01)], vy, 'inky', seg=24)
    for i in range(5): y = -2.26 - i * .09; K.tube(LL, [o(-.17, y + .07, -.17), o(0, y, -.265 + .01 * i), o(.17, y - .07, -.17)], [.024, .032, .024], VK, 'inkb', seg=4)


def vo_foot(K, s=1): boot2(K, vw, 'inkw', 1.06 * s, VY); vline(K, FOOT, [(.5 - .24 * s, -2.8, .1), (.5, -2.7, -.24 * s), (.5 + .24 * s, -2.8, .1)], .03)


def coil(K, c, k=1, lean=.2):
    """せなかの 銅の コイル"""
    c = V(c); d = V((lean, 1, .12)).normalized(); R_ = V((0, 1, 0)).rotation_difference(d).to_euler(); rot = [math.degrees(t) for t in R_]; f = lambda t: c + d * t * k
    K.tube(CHEST, [f(-.52), f(.62)], .17 * k, rgb('5e2c14'), 'inkm', seg=12)
    for i in range(9): K.ring(CHEST, f(-.4 + i * .11), .2 * k, .06 * k, lambda q, n: lerp(rgb('8a4318'), rgb('f0a060'), n.y * .4 + .45), 'inkm', rot=rot, seg=18, rs=6)
    for t, r in ((.6, .29), (-.5, .27)): K.tube(CHEST, [f(t - .06), f(t + .06)], r * k, VC, 'inkm', seg=18, bevel=.02)
    K.tube(CHEST, [f(.64), f(.78)], .12 * k, VC, 'inkm', seg=12, bevel=.02); K.ball(CHEST, f(.84), .085 * k, 1, neon=True, u=10, v=7)
    for q in range(2):   # コイルに まとわりつく 電気
        P = [f(-.3 + i * .13) + (d.orthogonal().normalized() * math.cos(i * 1.1 + q * 3) + d.cross(d.orthogonal().normalized()) * math.sin(i * 1.1 + q * 3)) * (.27 + .05 * (i % 2)) * k for i in range(8)]; K.tube(CHEST, P, [.008, .018, .022, .018, .024, .018, .02, .008], 1, neon=True, seg=4)


@reg('volt', '6fe9ff', 28000)
def volt(K):
    bod(K, vw, 'inkw', .84, .8, .62, .86, sj=.75); hip2(K, vw, 'inkw', .84, .88); uarm(K, vw, 'inkw', .92); thigh(K, vw, 'inkw', .97); vo_fore(K); vo_hand(K, .98); vo_shin(K); vo_foot(K)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1))
        plate(K, CHEST, [(.34, .3), (.62, .34), (.86, .12), (.8, -.1), (.6, -.2), (.52, .02), (.36, .08)], .1, vy, kind='inky', M=Matrix.Translation((0, .56, -.52)) @ Euler((0, x * -.34, 0)).to_matrix().to_4x4() @ X)
        plate(K, CHEST, [(.6, .1), (.72, .06), (.62, -.24), (.5, -.5), (.46, -.44), (.54, -.2)], .08, vy, kind='inky', M=Matrix.Translation((0, .12, -.28)) @ Euler((0, x * -.3, 0)).to_matrix().to_4x4() @ X)
        K.tube(CHEST, [(x * .3, .1, -.5), (x * .5, 1.02, -.26), (x * .5, 1.1, .06), (x * .44, .9, .4)], .07, VY, 'inky', seg=6); K.box(CHEST, (x * .42, .72, -.44), (.2, .2, .1), VY, 'inky', bevel=.03); vline(K, CHEST, [(x * .3, .2, -.6), (x * .34, -.2, -.6), (x * .24, -.8, -.5)], .02)
        coil(K, (x * .38, .74, .56), 1.1, x * .28); K.tube(CHEST, [(x * .5, .2, .6), (x * .86, -.1, .5), (x * .92, -.36, .2), (x * .74, -.3, -.06)], .045, rgb('5a5f68'), 'inkm', seg=8)
        K.box(HIP, (x * .44, -.62, -.24), (.2, .2, .16), VY, 'inky', rot=(0, x * -30, 0), bevel=.03); vline(K, HIP, [(x * .5, -.72, -.4), (x * .3, -.95, -.5), (x * .12, -1.2, -.4)], .02)
    K.loft(CHEST, [(.94, .26, .28, 0, .0), (1.06, .3, .31, 0, .0), (1.16, .27, .28, 0, .02)], VK, 'inkm', seg=22); K.box(CHEST, (0, .46, .5), (.7, .9, .26), rgb('3a3e47'), 'inkm', bevel=.06); K.loft(HIP, [(-.7, .54, .38, 0, 0), (-.56, .52, .37, 0, 0)], VY, 'inky', seg=26, sub=1, bevel=.015); K.box(HIP, (0, -.63, -.38), (.24, .18, .08), rgb('d8dde4'), 'inkm', bevel=.03)
    K.loft(UA, [(1.0, .16, .18, 1.36, 0), (.92, .32, .34, 1.4, 0, 2.6), (.7, .38, .4, 1.45, 0, 2.8), (.52, .37, .39, 1.48, 0, 2.8)], vy, 'inky', seg=22); K.ring(UA, (1.47, .54, 0), .365, .03, VK, 'inkm', seg=22); vline(K, UA, [(1.7, .5, -.4), (1.62, .2, -.4), (1.66, -.05, -.3)], .02)
    vline(K, UL, [(.3, -1.0, -.5), (.5, -1.35, -.5), (.42, -1.7, -.4)], .02); vline(K, UL, [(.9, -.95, -.1), (.86, -1.5, -.2), (.7, -1.8, -.2)], .022); K.box(UL, (.82, -1.25, -.04), (.13, .4, .2), VY, 'inky', bevel=.04); K.box(UL, (.89, -1.12, -.04), (.04, .1, .14), VYD, 'inkm', bevel=.02)
    # ヘルメット：白・水色の バイザー・アンテナ
    H = HEAD; neck(K, VK, 'inkm'); K.ball(H, (0, 1.72, .03), (.41, .45, .47), vw, 'inkw', u=26, v=18); K.loft(H, [(1.13, .15, .15, 0, -.24, 3), (1.22, .24, .25, 0, -.2, 3), (1.42, .33, .37, 0, -.09, 2.8), (1.6, .39, .43, 0, -.02, 2.4)], vw, 'inkw', seg=26)
    K.loft(H, [(1.545, .4, .44), (1.6, .435, .485), (1.76, .44, .49), (1.82, .41, .455)], rgb('2a6f86'), 'inkm', seg=26, arc=(-4, 184), th=.03, sub=1); K.loft(H, [(1.61, .447, .497), (1.68, .458, .51), (1.75, .452, .502)], 1, 'skin', seg=20, arc=(10, 170), th=.02, sub=1, neon=True)
    K.tube(H, [(0, 1.84, -.44), (0, 2.08, -.28), (0, 2.19, .04), (0, 2.08, .34)], [.03, .05, .055, .04], VW, 'inkw', seg=8); K.loft(H, [(1.2, .16, .2, 0, -.22, 3), (1.34, .2, .27, 0, -.16, 3)], vw, 'inkw', seg=14, arc=(30, 150), th=.05, bevel=.01)
    for x in (1, -1): vline(K, H, [(x * .1, 1.44, -.5), (x * .24, 1.38, -.42), (x * .2, 1.2, -.36)], .014, rgb('4a505c')); K.tube(H, [(x * .36, 1.68, .02), (x * .5, 1.68, .02)], .13, vy, 'inky', seg=16, bevel=.02); K.tube(H, [(x * .47, 1.74, .04), (x * .52, 2.26, .16)], [.026, .014], rgb('5a5f68'), 'inkm', seg=6); K.ball(H, (x * .523, 2.29, .167), .05, 1, neon=True, u=8, v=6)
    glowpaint(K, rgb('8ff0ff'), .06, .6)


@reg('g_volt', '6fe9ff', 19000)
def g_volt(K):
    vo_fore(K, 1.5); vo_hand(K, 1.22); vo_shin(K, 1.62); vo_foot(K, 1.38)
    K.loft(UA, [(1.12, .22, .26, 1.42, 0), (1.02, .48, .52, 1.47, 0, 3), (.8, .6, .62, 1.52, 0, 3.6), (.5, .6, .62, 1.53, 0, 3.6)], vy, 'inky', seg=26); K.ring(UA, (1.53, .5, 0), .61, .045, VK, 'inkm', seg=26); K.box(UA, (2.1, .76, 0), (.06, .24, .4), rgb('d8dde4'), 'inkm', bevel=.02)
    K.box(CHEST, (0, .32, 0), (1.99, 1.2, 1.05), vw, 'inkw', bevel=.05); K.box(CHEST, (0, .46, .6), (1.1, 1.0, .24), rgb('3a3e47'), 'inkm', bevel=.06)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1)); K.ball(CHEST, (x * .38, .56, -.5), (.36, .28, .12), vw, 'inkw'); plate(K, CHEST, [(.36, .36), (.7, .4), (.98, .2), (.98, -.1), (.72, -.26), (.6, .02), (.38, .1)], .12, vy, kind='inky', M=Matrix.Translation((0, .56, -.57)) @ X); plate(K, CHEST, [(.78, .1), (.96, .06), (.9, -.24), (.66, -.44), (.6, -.36), (.72, -.2)], .1, vy, kind='inky', M=Matrix.Translation((0, .1, -.55)) @ X); K.box(CHEST, (x * .6, 1.02, 0), (.26, .12, 1.16), VY, 'inky', bevel=.03); coil(K, (x * .48, .7, .82), 1.12, x * .24)
    K.slab(CHEST, [(.08, .3), (-.2, -.03), (-.02, -.03), (-.09, -.32), (.2, .06), (.02, .06)], .1, 1, 'skin', Matrix.Translation((0, .42, -.62)), bevel=0, neon=True)
    K.loft(HIP, [(-.84, 1.05, .57, 0, 0, 5), (-.62, 1.05, .57, 0, 0, 5)], VY, 'inky', seg=32, sub=1, bevel=.02); K.box(HIP, (0, -.73, -.6), (.4, .28, .1), rgb('d8dde4'), 'inkm', bevel=.03)
    for x in (1, -1): K.box(HIP, (x * .72, -.76, -.58), (.28, .3, .14), VK, 'inkm', bevel=.04)
    # ヘッドギア：バイザーは ひたいへ 上げて（かおは 見える）
    K.loft(HEAD, [(1.9, .62, .63, 0, .02, 4), (2.08, .6, .61, 0, .02, 3.4), (2.24, .46, .48, 0, .04, 2.6), (2.3, .16, .18, 0, .05)], vw, 'inkw', seg=28); K.loft(HEAD, [(1.96, .645, .655, 0, .0, 4), (2.06, .64, .65, 0, .0, 3.6)], 1, 'skin', seg=20, arc=(20, 160), th=.04, sub=1, neon=True); K.tube(HEAD, [(0, 2.1, -.58), (0, 2.32, -.28), (0, 2.36, .14), (0, 2.2, .5)], [.05, .08, .08, .05], VY, 'inky', seg=8)
    for x in (1, -1): K.tube(HEAD, [(x * .56, 1.66, .02), (x * .74, 1.66, .02)], .24, vy, 'inky', seg=20, bevel=.03); K.ring(HEAD, (x * .75, 1.66, .02), .14, .035, 1, rot=(0, 0, 90), seg=18, neon=True); K.box(HEAD, (x * .62, 1.9, .02), (.09, .3, .2), rgb('3a3e47'), 'inkm', bevel=.03); K.tube(HEAD, [(x * .7, 1.8, .06), (x * .78, 2.66, .24)], [.035, .02], rgb('5a5f68'), 'inkm', seg=6); K.ball(HEAD, (x * .783, 2.7, .245), .075, 1, neon=True, u=8, v=6)
    glowpaint(K, rgb('8ff0ff'), .06, .6)


# ---------------------------------------------------------------- シャドウ
SB, SBH = rgb('121016'), rgb('262230'); SP, SPD = rgb('7c4a92'), rgb('43264f'); SG = rgb('b85cff'); SFL = (rgb('f0c8ff'), rgb('a83cf0'), rgb('2a0c48'))
sb = lambda c, n: lerp(SB, SBH, n.y * .4 + .3)


def sh_fore(K, s=1, big=0):
    farm(K, sb, 'ink', 1.02 * s)
    for y, l in ((.0, .4), (-.24, .34), (-.46, .26)): K.horn(LA, (1.54, y, .2 * s), (1.6, y + l * .8, .2 * s + l), .07 * s, SB, 'ink', n=4, seg=6, bend=(0, -.05, .03))
    crack(K, LA, [(1.3, -.02, -.4), (1.6, -.2, -.5), (1.45, -.5, -.5), (1.6, -.74, -.3)], .022, [(1, (1.9, -.3, -.1)), (1, (1.7, -.02, -.4))], 3); crack(K, LA, [(1.9, -.1, .2), (1.85, -.4, .1), (1.7, -.72, .2)], .02, [(1, (1.6, -.5, .5))], 4)
    for i in range(3 + 2 * big): a = i * 1.3 + .4; fire(K, LA, (1.5 + math.cos(a) * .18 * s, -.6, math.sin(a) * .2 * s), (math.cos(a) * .6, .9, .6 + math.sin(a) * .3), .62, .1 * s, cols=SFL, seed=i + 3)
def sh_hand(K, s=1): claw2(K, sb, 'ink', rgb('d9a8ff'), 1.12 * s, .26, True, spread=1.06); [K.horn(HAND, (1.5 + .13 * s, -.8 - .26 * s, z * s), (1.5 + .3 * s, -.8 - .06 * s, z * 1.5 * s + .1), .045 * s, SB, 'ink', n=3, seg=5) for z in (-.2, 0, .2)]
def sh_shin(K, s=1, big=0):
    calf(K, sb, 'ink', 1.03 * s); crack(K, LL, [(.42, -1.95, -.4), (.6, -2.2, -.4), (.42, -2.5, -.4), (.55, -2.8, -.3)], .022, [(1, (.9, -2.3, .0)), (2, (.15, -2.6, -.1))], 8)
    for i in range(5 + big): a = i * 1.26 + .5; fire(K, LL, (.5 + math.cos(a) * .15 * s, -2.7, math.sin(a) * .17 * s), (math.cos(a) * .4, .9, .7 + math.sin(a) * .3), .8 if i % 2 else .56, .12 * s, cols=SFL, seed=i + 12)
def sh_foot(K, s=1): boot2(K, sb, 'ink', .94 * s, None, toe=1.2); [fire(K, FOOT, (.5 + x * s, -2.74, .16 * s), (x * 2, .7, 1), .4, .08, cols=SFL, seed=i + 40) for i, x in enumerate((-.1, .1))]


def scarf(K, k=1, y=1.0, r=.4, z=.0):
    sc = lambda c, n: lerp(SPD, SP, n.y * .45 + .5 + .16 * math.sin(c.x * 14 + c.y * 22 + c.z * 9))
    for i, (dy, rr, th, tl) in enumerate(((.1, 1.0, .15, (6, 0, 3)), (-.03, 1.16, .16, (12, 0, -5)), (-.16, 1.2, .13, (22, 0, 4)))): K.ring(CHEST, (0, y + dy, z - .02 * i), r * rr, th * k, sc, 'ink', rot=tl, ry=.8, seg=26, rs=9)
    for i in range(16): a = i * math.tau / 16; d = V((math.cos(a), 0, math.sin(a))); K.tube(CHEST, [V((0, y + .16, z)) + d * r * .9, V((0, y + .0, z)) + d * r * 1.44, V((0, y - .22, z)) + d * r * 1.34], [.02, .04, .02], sc, 'ink', seg=5)
    K.slab(CHEST, [(-.3 * k, .1), (.3 * k, .1), (.16 * k, -.2), (0, -.36 * k), (-.18 * k, -.18)], .08, sc, 'ink', Matrix.Translation((0, y - .22, z - r * 1.3)) @ Euler((-.18, 0, 0)).to_matrix().to_4x4(), bevel=.03)
    def rag(x0, L, w, dy, ph):   # 風に なびく ちぎれた はし
        bm = bmesh.new(); R = []; n = 18; q = __import__('random').Random(int(ph * 10))
        for i in range(n + 1):
            t = i / n; zz = z + r * .9 + L * t; yy = y + dy * t + .2 * math.sin(t * 6 + ph) * (.4 + t); x = x0 + .16 * math.sin(t * 5 + ph); ww = w * (.7 + .5 * t); a, b = (q.random() * .4 if i % 3 == 0 else 0) * t, (q.random() * .4 if i % 3 == 1 else 0) * t; e = 0 if i < n else 1
            R.append([bm.verts.new((x + s_ * .12 + .04 * math.sin(s_ * 4 + t * 8), yy + s_ * .5 * ww * (1 - (a if s_ < 0 else b)) * (1 - .75 * e), zz + (.14 * abs(s_) * e))) for s_ in (-1, -.5, 0, .5, 1)])
        for a, b in zip(R, R[1:]):
            for j in range(4): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
        o = K.add(CHEST, bm, sc, 'ink'); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .045; K.apply(o); K.paint(o, sc)
    rag(.16, 2.2 * k, .5 * k, .55, 0); rag(-.16, 1.75 * k, .42 * k, .05, 1.8)


@reg('shadow', 'c070ff', 27000)
def shadow(K):
    bod(K, sb, 'ink', .82, .82, .82, .84, sj=.75); hip2(K, sb, 'ink', .82, .86); uarm(K, sb, 'ink', .9); thigh(K, sb, 'ink', .95); sh_fore(K); sh_hand(K, .98); sh_shin(K); sh_foot(K); scarf(K, 1.12, 1.02, .37)
    H = HEAD; neck(K, sb, 'ink'); b = lambda c, r, rot=None: K.ball(H, c, r, sb, 'ink', rot=rot, u=22, v=16); b((0, 1.73, .04), (.38, .43, .45)); K.loft(H, [(1.13, .12, .13, 0, -.25, 2.8), (1.24, .2, .22, 0, -.2, 2.6), (1.45, .31, .35, 0, -.09), (1.7, .37, .42, 0, -.01)], sb, 'ink', seg=22)
    for x in (1, -1): b((x * .2, 1.54, -.27), (.12, .11, .1)); K.box(H, (x * .17, 1.76, -.355), (.27, .06, .11), sb, 'ink', rot=(0, x * -20, x * 22), bevel=.03)
    b((0, 1.56, -.41), (.05, .13, .07)); sculpt(K, H, .018, 1)
    for x in (1, -1): K.horn(H, (x * .07, 1.645, -.435), (x * .3, 1.76, -.32), .058, 1, neon=True, n=5, seg=7, bend=(0, -.02, -.02)); crack(K, H, [(x * .3, 1.76, -.34), (x * .38, 1.84, -.16), (x * .36, 1.98, -.06), (x * .28, 2.1, .04)], .02, [(1, (x * .42, 1.72, .06))], 5 + x)
    c = lambda p, P, r=.022, br=(), sd=1: crack(K, p, P, r * .6, br, sd, .02)
    c(CHEST, [(.5, .72, -.5), (.62, .52, -.5), (.5, .36, -.6)], .022, [(1, (.82, .44, -.3))], 41); c(CHEST, [(-.4, .5, -.6), (-.6, .4, -.5), (-.8, .5, -.3)], .02, [], 42)
    for x in (1, -1): c(CHEST, [(x * .74, .05, -.2), (x * .56, -.2, -.4), (x * .52, -.5, -.3), (x * .34, -.82, -.4)], .024, [(1, (x * .34, -.24, -.5))], 43 + x); c(CHEST, [(x * .3, .8, .5), (x * .5, .4, .5), (x * .24, .0, .5), (x * .2, -.5, .4)], .024, [(1, (x * .74, .3, .4))], 45 + x); c(HIP, [(x * .52, -.5, -.3), (x * .4, -.82, -.4), (x * .14, -1.14, -.4)], .024, [], 47 + x)
    c(UA, [(1.3, .86, -.4), (1.55, .62, -.5), (1.42, .3, -.4), (1.55, 0, -.4)], .024, [(1, (1.85, .6, -.1))], 49); c(UL, [(.5, -.96, -.5), (.72, -1.25, -.5), (.48, -1.55, -.4), (.6, -1.85, -.4)], .026, [(1, (1.0, -1.36, -.1)), (2, (.2, -1.65, -.1))], 50)
    for i, (x, y, z) in enumerate(((.82, -1.2, .1), (.62, -1.05, .26))): fire(K, UL, (x, y, z), (x - .4, .8, .8), .6, .1, cols=SFL, seed=i + 60)
    for i, (x, z) in enumerate(((1.44, .16), (1.64, .04))): fire(K, UA, (x, .82, z), (x - 1.1, .9, .7), .56, .1, cols=SFL, seed=i + 66)
    glowpaint(K, SG, .06, .75)


@reg('g_shadow', 'c070ff', 18000)
def g_shadow(K):
    sh_fore(K, 1.44, 1); sh_hand(K, 1.16); sh_shin(K, 1.5, 1); sh_foot(K, 1.36); scarf(K, 1.3, 1.02, .56)
    K.loft(LA, [(.17, .42, .44, 1.5, 0, 3), (-.02, .44, .46, 1.5, 0, 3)], SP, 'ink', seg=22); K.loft(LL, [(-1.9, .46, .48, .5, 0, 3), (-2.06, .46, .48, .5, 0, 3)], SP, 'ink', seg=22)
    K.loft(UA, [(1.12, .2, .24, 1.42, 0), (1.02, .46, .5, 1.47, 0, 3), (.78, .58, .6, 1.51, 0, 3.4), (.5, .57, .59, 1.52, 0, 3.4)], sb, 'ink', seg=26); crack(K, UA, [(1.3, 1.0, -.6), (1.6, .8, -.7), (1.45, .55, -.7)], .03, [(1, (2.1, .8, -.3))], 3); crack(K, UA, [(2.1, .95, .0), (2.2, .7, .1), (2.2, .5, -.05)], .028, [], 4)
    for i, (x, z, l) in enumerate(((1.6, .0, .7), (1.86, .2, .56), (1.86, -.2, .56))): K.horn(UA, (x, .96, z), (x + .3, .96 + l, z * 1.6 + .2), .13, SB, 'ink', n=5, seg=7, bend=(.1, 0, -.05))
    for i in range(2): fire(K, UA, (1.6 + .2 * i, 1.0, .2), (.4, .9, .7), .7, .12, cols=SFL, seed=i + 5)
    K.box(CHEST, (0, .3, -.53), (1.8, 1.2, .1), sb, 'ink', bevel=.05)
    for x in (1, -1): K.ball(CHEST, (x * .42, .5, -.55), (.42, .3, .14), sb, 'ink'); [K.ball(CHEST, (x * .18, y, -.57), (.17, .12, .07), sb, 'ink') for y in (.1, -.12)]
    K.box(CHEST, (0, .3, .55), (1.7, 1.1, .1), sb, 'ink', bevel=.04); sculpt(K, CHEST, .024, 1, keep=[o for o in K.objs[CHEST][:22]])
    for x in (1, -1): crack(K, CHEST, [(x * .84, .5, -.8), (x * .56, .3, -.8), (x * .6, .0, -.8), (x * .4, -.26, -.8)], .028, [(1, (x * .3, .24, -.8))], 7 + x)
    for s in (0, 1): K.tube(HIP, [(math.cos(i / 28 * math.tau) * 1.06, -.72 + .035 * math.sin(i * 1.3 + s * 3), math.sin(i / 28 * math.tau) * .59) for i in range(29)], .08, lambda c, n: lerp(SPD, SP, n.y * .4 + .5), 'ink', seg=6)
    for x, l, r in ((-.16, .7, .1), (.14, .55, -.08)): K.slab(HIP, [(-.13, .06), (.13, .06), (.15, -l * .7), (.05, -l * .6), (.0, -l), (-.08, -l * .66), (-.15, -l * .8)], .06, lambda c, n: lerp(SPD, SP, .5 + .3 * math.sin(c.x * 20)), 'ink', Matrix.Translation((x, -.74, -.62)) @ Euler((0, 0, r)).to_matrix().to_4x4(), bevel=.012)
    # 忍びの 頭巾：ひたい・うしろを おおう（かおは 見える）
    K.loft(HEAD, [(1.4, .6, .62, 0, .06, 4), (1.7, .62, .635, 0, .04, 4), (1.96, .62, .63, 0, .03, 4), (2.14, .56, .58, 0, .04, 3.2), (2.26, .34, .36, 0, .06), (2.29, .1, .1, 0, .06)], sb, 'ink', seg=26, arc=(168, 372), th=.05); K.loft(HEAD, [(1.96, .62, .635, 0, .02, 4), (2.1, .6, .61, 0, .03, 3.4), (2.24, .42, .44, 0, .05, 2.6), (2.3, .1, .1, 0, .06)], sb, 'ink', seg=28)
    K.loft(HEAD, [(1.93, .64, .65, 0, .02, 4), (2.05, .635, .645, 0, .02, 3.8)], SP, 'ink', seg=28, sub=1)
    for x in (1, -1): K.horn(HEAD, (x * .06, 1.985, -.655), (x * .34, 2.08, -.6), .06, 1, neon=True, n=4, seg=6); K.horn(HEAD, (x * .5, 2.08, .1), (x * .74, 2.6, .5), .13, SB, 'ink', n=5, seg=7, bend=(x * .08, 0, 0)); crack(K, HEAD, [(x * .3, 2.3, -.3), (x * .46, 2.2, -.1), (x * .5, 2.1, .1)], .024, [], 9)
    glowpaint(K, SG, .06, .75)
