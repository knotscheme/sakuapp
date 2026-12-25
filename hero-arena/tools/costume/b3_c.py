"""マグネット・スライム・ウィンド・ギャラクシー"""
from base3 import *
from b3_b import scarf

rib = lambda v: Matrix.Rotation(v, 4, 'Y')
side = lambda x, y, z: Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, 'Y')


def bolt(K, p, c, r, d=(0, 0, -1), col=None, kind='inkm'):
    """六角ボルトの あたま"""
    d = V(d).normalized(); c = V(c); K.tube(p, [c - d * r * .4, c + d * r * .5], r, col or rgb('8d95a1'), kind, seg=6, bevel=r * .14); K.ball(p, c + d * r * .5, (r * .45,) * 3, col or rgb('8d95a1'), kind, u=8, v=6)


# ---------------------------------------------------------------- マグネット
MM, MH, MD = rgb('2e3238'), rgb('5a606b'), rgb('101215'); MR, MRH, MB_, MBH = rgb('b3141c'), rgb('e5363a'), rgb('16489c'), rgb('3a7fe0')
mg = lambda c, n: lerp(MM, MH, n.y * .4 + .35); md = lambda c, n: lerp(MD, rgb('33373f'), n.y * .4 + .3)


def mg_fore(K, s=1):
    o = lambda y, a, b, *e: (y, a * s, b * s, 1.5, 0) + e
    K.loft(LA, [o(.16, .2, .22), o(.0, .26, .28), o(-.2, .27, .29)], md, 'inkm', seg=20); K.loft(LA, [o(-.02, .3, .32, 3), o(-.14, .4, .42, 3), o(-.4, .46, .48, 3.4), (-.66, .45 * s, .47 * s, 1.5, 0, 3.4), (-.76, .38 * s, .4 * s, 1.5, 0, 3)], mg, 'inkm', seg=28)
    K.loft(LA, [o(-.1, .43, .45, 3.2), o(-.24, .465, .485, 3.2)], mg, 'inkm', seg=28, sub=1, bevel=.02); K.loft(LA, [o(-.58, .475, .495, 3.4), (-.72, .455 * s, .475 * s, 1.5, 0, 3.4)], mg, 'inkm', seg=28, sub=1, bevel=.02)
    plate(K, LA, [(-.24, .16), (.24, .16), (.3, .0), (.22, -.17), (-.22, -.17), (-.3, .0)], .1, mg, side(1.5 + .47 * s, -.41, 0) @ Matrix.Scale(s, 4)); K.box(LA, (1.5 + .53 * s, -.41, 0), (.05, .12, .22 * s), md, 'inkm', bevel=.02)
    for z in (1, -1): bolt(K, LA, (1.5 + .52 * s, -.41, z * .22 * s), .05, (1, 0, 0)); bolt(K, LA, (1.5 + .2 * s, -.42, -z * .48 * s), .055, (0, 0, -z))


def mg_hand(K, s=1):
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s)
    K.loft(HAND, [(-.7, .22 * s, .26 * s, 1.5, 0), (-.8, .26 * s, .32 * s, 1.5, 0, 3), (-.8 - .34 * s, .27 * s, .44 * s, 1.53, 0, 3.4), (-.8 - .46 * s, .2 * s, .42 * s, 1.54, 0, 3.4)], mg, 'inkm', seg=22)
    for i, z in enumerate((-.32, -.11, .1, .31)):
        K.box(HAND, o(.2, -.42, z), (.25 * s, .26 * s, .185 * s), mg, 'inkm', rot=(0, 0, 20), bevel=.05); K.box(HAND, o(.13, -.6, z), (.3 * s, .2 * s, .18 * s), mg, 'inkm', bevel=.05); K.box(HAND, o(-.12, -.58, z), (.2 * s, .24 * s, .175 * s), mg, 'inkm', rot=(0, 0, -16), bevel=.05); K.box(HAND, o(-.19, -.4, z), (.12 * s, .22 * s, .165 * s), md, 'inkm', bevel=.04)
        bolt(K, HAND, o(.3, -.36, z), .085 * s, (1, .25, 0))
    K.box(HAND, o(-.04, -.2, -.42), (.24 * s, .28 * s, .2 * s), mg, 'inkm', rot=(-20, 0, 20), bevel=.06); K.box(HAND, o(-.2, -.4, -.4), (.2 * s, .3 * s, .19 * s), mg, 'inkm', rot=(16, 0, -14), bevel=.05); K.box(HAND, o(-.29, -.55, -.24), (.17 * s, .18 * s, .28 * s), mg, 'inkm', bevel=.05)
    # 磁力の ひかり（右手＝赤、左手＝青。色は build / template で つく）：指の すきま・甲の いた・手首の 輪・こぶしを まわる 電気
    G = lambda P, r: K.tube(HAND, [o(*p) for p in P], [r * s] * len(P) if isinstance(r, float) else [q * s for q in r], 1, 'skin', seg=5, neon=True)
    for z in (-.215, -.005, .205): G([(.27, -.3, z), (.33, -.44, z), (.27, -.62, z), (.1, -.7, z), (-.14, -.7, z), (-.22, -.56, z)], .03)
    K.slab(HAND, [(-.2, .07), (.2, .07), (.26, 0), (.2, -.07), (-.2, -.07), (-.26, 0)], .05 * s, 1, 'skin', Matrix.Translation(o(.285, -.2, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Y') @ Matrix.Scale(s, 4), bevel=0, neon=True)
    G([(.335 * math.cos(a), .03, .4 * math.sin(a)) for a in [math.tau * i / 14 for i in range(15)]], .034)
    R_ = random.Random(8)
    for a0, y0, y1, r0 in ((.3, -.05, -.75, .56), (2.3, -.7, -.1, .56), (4.2, -.2, -.85, .58)):   # いなずま
        P = []
        for i in range(8): t = i / 7; a = a0 + 1.9 * t; r_ = r0 + (.09 if i % 2 else -.05) + R_.uniform(-.03, .03); P.append((r_ * .86 * math.cos(a), y0 + (y1 - y0) * t + (.07 if i % 2 else -.07), r_ * 1.05 * math.sin(a)))
        G(P, [.004, .026, .034, .036, .034, .03, .022, .002])
        q = P[3]; G([q, (q[0] * 1.22, q[1] + .12, q[2] * 1.2), (q[0] * 1.3, q[1] + .04, q[2] * 1.34)], [.024, .018, .002])


def mg_shin(K, s=1):
    o = lambda y, a, b, z=0, e=3: (y, a * s, b * s, .5, z, e)
    K.loft(LL, [o(-1.72, .2, .22, 0, 2), o(-1.95, .22, .24, 0, 2), o(-2.1, .24, .25, 0, 2)], md, 'inkm', seg=20); K.loft(LL, [o(-1.98, .24, .27, .01), o(-2.12, .31, .33, .02), o(-2.4, .3, .33, .02), o(-2.72, .25, .28), o(-2.84, .27, .3)], mg, 'inkm', seg=26)
    plate(K, LL, [(-.17, .2), (.17, .2), (.24, .02), (.17, -.2), (0, -.27), (-.17, -.2), (-.24, .02)], .15, mg, Matrix.Translation((.5, -1.84, -.27 * s)) @ Matrix.Scale(s, 4), bevel=.045); K.slab(LL, [(-.09, .1), (.09, .1), (.12, 0), (.07, -.12), (-.07, -.12), (-.12, 0)], .06, mg, 'inkm', Matrix.Translation((.5, -1.83, -.36 * s)) @ Matrix.Scale(s, 4), bevel=.02)
    plate(K, LL, [(-.13, .3), (.13, .3), (.16, .1), (.09, -.34), (-.09, -.34), (-.16, .1)], .09, mg, Matrix.Translation((.5, -2.42, -.32 * s)) @ Matrix.Scale(s, 4)); K.box(LL, (.5 + .3 * s, -2.38, .03), (.07, .4, .2 * s), md, 'inkm', bevel=.02)
    for x in (1, -1): bolt(K, LL, (.5 + x * .24 * s, -1.84, -.24 * s), .05, (x, 0, -.4))


def mg_foot(K, s=1):
    K.loft(FOOT, [(-2.99, .29 * s, .5 * s, .5, -.15 * s, 3.4), (-2.88, .29 * s, .5 * s, .5, -.15 * s, 3.4), (-2.76, .25 * s, .38 * s, .5, -.08 * s, 3), (-2.6, .2 * s, .22 * s, .5, .02 * s, 2.6)], mg, 'inkm', seg=26); K.loft(FOOT, [(-3.01, .305 * s, .525 * s, .5, -.15 * s, 3.4), (-2.93, .31 * s, .53 * s, .5, -.15 * s, 3.4)], md, 'inkm', seg=26, sub=1)
    K.loft(FOOT, [(-2.93, .3 * s, .24 * s, .5, -.45 * s, 3), (-2.82, .27 * s, .2 * s, .5, -.42 * s, 3)], mg, 'inkm', seg=20, sub=1, bevel=.03); plate(K, FOOT, [(-.16, .1), (.16, .1), (.12, -.12), (-.12, -.12)], .07, md, Matrix.Translation((.5, -2.72, -.26 * s)) @ Matrix.Rotation(-.8, 4, 'X') @ Matrix.Scale(s, 4))


def umag(K, x, c, ch, k=1, at_=(.7, .82, 0)):
    """磁石の 肩あて：胸の 上の いたから 2本の 帯が V字に わかれ、首の よこと かたを すきまを あけて またぐ。下に 金ぐ"""
    f = lambda p, n: lerp(c, ch, max(0, n.y) * .75 - n.z * .22 + .12); U = []; PP = []; X = Matrix.Diagonal((x, 1, 1, 1)); B = Matrix.Translation(at_ if x > 0 else (-at_[0], at_[1], at_[2])) @ X @ Matrix.Scale(k, 4)
    for Q in ([(-.17, -.6, -.605), (-.175, -.32, -.605), (-.18, -.08, -.585), (-.19, .17, -.47), (-.19, .33, -.2), (-.18, .33, .1), (-.17, .18, .37), (-.14, -.08, .5), (-.1, -.36, .54)],
              [(-.01, -.6, -.605), (.1, -.33, -.605), (.23, -.09, -.585), (.35, .1, -.46), (.42, .23, -.2), (.42, .23, .1), (.36, .1, .37), (.24, -.12, .5), (.09, -.36, .54)]):
        Q = [V(q) for q in Q]; P = []
        for m in range(len(Q) - 1):
            a, b, c_, d = Q[max(0, m - 1)], Q[m], Q[m + 1], Q[min(len(Q) - 1, m + 2)]
            for h in (0, .5): P.append(.5 * (2 * b + (c_ - a) * h + (2 * a - 5 * b + 4 * c_ - d) * h * h + (3 * b - a - 3 * c_ + d) * h ** 3))
        P.append(Q[-1]); PP.append(P); bm = bmesh.new(); R = []
        for m, p in enumerate(P):
            T = (P[min(len(P) - 1, m + 1)] - P[max(0, m - 1)]).normalized(); n_ = p - V((p.x * .8, -.35, 0)); n_ = (n_ - T * n_.dot(T)).normalized(); sd = T.cross(n_)
            R.append([bm.verts.new(B @ (p + sd * a + n_ * b)) for a, b in ((-.125, -.07), (.125, -.07), (.125, .07), (-.125, .07))])
        for a, b in zip(R, R[1:]):
            for m in range(4): bm.faces.new((a[m], a[(m + 1) % 4], b[(m + 1) % 4], b[m]))
        bm.faces.new(R[0]); bm.faces.new(R[-1]); U.append(K.add(CHEST, bm, f, 'inkm'))
    U.append(K.slab(CHEST, [(-.3, -.3), (-.05, -.33), (-.03, -.38), (.0, -.4), (.03, -.38), (.05, -.33), (.215, -.4), (.12, -.74), (.1, -.77), (-.24, -.72), (-.27, -.69)], .141, f, 'inkm', B @ Matrix.Translation((0, 0, -.605)), bevel=0)); o = U[2]   # 1つの かたまりに
    for u in U[:2]: q = o.modifiers.new('b', 'BOOLEAN'); q.operation = 'UNION'; q.object = u; q.solver = 'EXACT'; K.apply(o); K.objs[CHEST].remove(u); bpy.data.objects.remove(u)
    q = o.modifiers.new('w', 'WELD'); q.merge_threshold = .006; q = o.modifiers.new('b', 'BEVEL'); q.width = .024 * k; q.segments = 2; q.limit_method = 'ANGLE'; q.angle_limit = math.radians(40); K.apply(o); o.data.set_sharp_from_angle(angle=math.radians(38)); K.paint(o, f)
    K.slab(CHEST, [(-.12, -.18), (.07, -.26), (.07, -.8), (-.2, -.75)], .1, f, 'inkm', B @ Matrix.Translation((0, 0, .52)), bevel=.022 * k)
    # V の あいだ：帯の 下に ふくらんだ 黒い 肩の よろい（すきまから むこうが 見えない）
    bm = bmesh.new(); R = []; ct = V((.1, -.3, -.02))
    for m, (p, q) in enumerate(zip(*PP)):
        e = V((.12, 0, 0)); w = [ct.lerp(p - e * .5, .86), ct.lerp(p.lerp(q, .3), .95), ct.lerp(p.lerp(q, .5), .985), ct.lerp(p.lerp(q, .7), .95), ct.lerp(q + e * .5, .86), ct.lerp(q, .35), ct.lerp(p, .35)]; R.append([bm.verts.new(B @ v) for v in w])
    for a, b in zip(R, R[1:]):
        for m in range(7): bm.faces.new((a[m], a[(m + 1) % 7], b[(m + 1) % 7], b[m]))
    bm.faces.new(R[0]); bm.faces.new(R[-1]); K.add(CHEST, bm, mg, 'inkm')
    for m in (5, 8, 11): p, q = PP[0][m], PP[1][m]; K.tube(CHEST, [B @ ct.lerp(p.lerp(q, h), z) for h, z in ((.05, .91), (.3, .965), (.5, 1.0), (.7, .965), (.95, .91))], .016 * k, rgb('08090b'), 'inkb', seg=5)
    for q in ((-.14, -.58, -.68), (.05, -.63, -.68)): bolt(K, CHEST, B @ V(q), .055 * k)
    K.tube(CHEST, [B @ V(q) for q in ((-.17, -.7, -.6), (-.17, -.88, -.6), (-.13, -.93, -.6), (.01, -.95, -.6), (.05, -.91, -.6), (.05, -.72, -.6))], .035 * k, rgb('9aa0ac'), 'inkm', seg=6)


@reg('magnet', '8fe6ff', 28000)
def magnet(K):
    mgl = rgb('6f7582'); C, H = CHEST, HEAD; B = lambda p, c, r, rot=None: K.ball(p, c, r, mg, 'inkm', rot=rot, u=20, v=14)
    K.loft(C, [(-.86, .56, .38), (-.5, .64, .42), (0, .76, .45), (.4, .88, .47), (.75, .9, .44), (.98, .6, .38)], mg, 'inkm', seg=26)
    for y in (-.13, -.35, -.57): K.loft(C, [(y - .018, .68 + .16 * (y + .57), .45), (y + .018, .69 + .16 * (y + .57), .455)], rgb('08090b'), 'inkb', seg=28, sub=1)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1))
        B(C, (x * .42, .5, -.34), (.46, .38, .24)); plate(K, C, [(.03, .34), (.4, .38), (.8, .3), (.86, .02), (.62, -.26), (.24, -.34), (.03, -.24)], .13, mg, Matrix.Translation((0, .46, -.55)) @ Euler((.06, x * -.2, 0)).to_matrix().to_4x4() @ X, bevel=.05); B(C, (x * .5, .5, .3), (.42, .42, .22)); plate(K, C, [(.05, .36), (.5, .4), (.8, .2), (.66, -.2), (.3, -.44), (.05, -.4)], .12, mg, Matrix.Translation((0, .5, .47)) @ Euler((0, x * .16, 0)).to_matrix().to_4x4() @ X, bevel=.045)
        for i, y in enumerate((-.02, -.24, -.46)): plate(K, C, [(.34, .1), (.62 - i * .03, .16), (.6 - i * .03, -.02), (.34, -.11)], .1, mg, Matrix.Translation((0, y, -.4)) @ Euler((0, x * -.42, 0)).to_matrix().to_4x4() @ X, bevel=.03)
        B(C, (x * .84, .74, -.04), (.36, .34, .42))   # かたの 丸い 装甲
        K.loft(C, [(.7, .3, .32, x * .82, 0), (.9, .22, .26, x * .74, 0)], md, 'inkm', seg=16)
    for i, y in enumerate((.02, -.2, -.42, -.64)): K.slab(C, [(-.3 + i * .015, .1), (0, .06), (.3 - i * .015, .1), (.26 - i * .015, -.09), (0, -.13), (-.26 + i * .015, -.09)], .15, mg, 'inkm', Matrix.Translation((0, y, -.42 + i * .015)), bevel=.035); K.box(C, (0, y, .4 - .01 * i), (.6, .16, .12), mg, 'inkm', bevel=.035)
    K.loft(C, [(.84, .62, .5, 0, .0, 2.5), (1.04, .56, .5, 0, .0, 2.5), (1.18, .47, .44, 0, .02, 2.5)], mg, 'inkm', seg=30, sub=2, bevel=.02); K.loft(C, [(1.12, .52, .49, 0, .01, 2.5), (1.24, .5, .47, 0, .02, 2.5), (1.27, .42, .39, 0, .03, 2.5)], mgl, 'inkm', seg=30, sub=2, bevel=.02)   # えりの 輪
    for x, c, h in ((1, MR, MRH), (-1, MB_, MBH)): umag(K, x, c, h, 1.2, (.72, .92, 0))
    # 兜：つるりと した ドーム・おくまった 顔・青い 目
    K.loft(H, [(1.02, .24, .25), (1.2, .22, .23)], md, 'inkm'); B(H, (0, 1.72, .03), (.42, .46, .47)); K.loft(H, [(1.12, .26, .28, 0, -.1, 3), (1.3, .36, .39, 0, -.04, 3), (1.6, .42, .465, 0, .02, 2.4)], mg, 'inkm', seg=28)
    K.slab(H, [(-.3, .15), (0, .2), (.3, .15), (.33, -.02), (.21, -.42), (.1, -.5), (-.1, -.5), (-.21, -.42), (-.33, -.02)], .2, rgb('08090b'), 'inkb', Matrix.Translation((0, 1.6, -.385)), bevel=.03)
    for x in (1, -1): K.slab(H, [(.0, -.06), (.27, .02), (.29, .11), (.0, .04)], .06, 1, 'skin', Matrix.Translation((0, 1.62, -.49)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True); plate(K, H, [(.3, .16), (.4, .14), (.36, -.16), (.2, -.48), (.1, -.52), (.16, -.4), (.26, -.12)], .16, mg, Matrix.Translation((0, 1.6, -.36)) @ Euler((0, x * -.16, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.03); K.tube(H, [(x * .38, 1.62, .04), (x * .45, 1.62, .04)], .13, mg, 'inkm', seg=16, bevel=.02)
    # こし・もも・うで
    K.loft(HIP, [(-1.26, .2, .24), (-1.1, .4, .34), (-.8, .56, .4), (-.5, .5, .37)], md, 'inkm', seg=24); K.loft(HIP, [(-.72, .56, .42, 0, 0, 3), (-.56, .56, .42, 0, 0, 3)], mg, 'inkm', seg=28, sub=1, bevel=.025); K.box(HIP, (0, -.64, -.43), (.26, .2, .1), mg, 'inkm', bevel=.04)
    K.slab(HIP, [(-.19, .16), (.19, .16), (.2, -.12), (.08, -.36), (-.08, -.36), (-.2, -.12)], .2, mg, 'inkm', Matrix.Translation((0, -.9, -.32)), bevel=.05); K.box(HIP, (0, -.92, .34), (.5, .4, .16), mg, 'inkm', bevel=.06)
    for x in (1, -1): plate(K, HIP, [(-.18, .16), (.18, .16), (.22, -.14), (0, -.26), (-.22, -.14)], .1, mg, side(x * .58, -.78, 0)); bolt(K, HIP, (x * .34, -.64, -.42), .06)
    K.loft(UA, [(.98, .18, .2, 1.4, 0), (.8, .28, .3, 1.42, 0), (.4, .26, .28, 1.47, 0), (-.05, .24, .26, 1.5, 0), (-.18, .2, .22, 1.5, 0)], md, 'inkm', seg=20)
    for i, (y, r) in enumerate(((.78, .4), (.58, .41), (.38, .38), (.2, .34), (.03, .31))): K.loft(UA, [(y - .1, r - .02, r, 1.44 + .015 * i, 0, 2.6), (y + .06, r, r + .02, 1.44 + .015 * i, 0, 2.6), (y + .1, r - .05, r - .03, 1.43 + .015 * i, 0, 2.6)], mg, 'inkm', seg=24, sub=2, bevel=.015)
    K.loft(UL, [(-.84, .24, .26, .48, 0), (-1.2, .28, .3, .49, 0), (-1.7, .24, .26, .5, 0), (-1.92, .2, .22, .5, 0)], md, 'inkm', seg=20); K.loft(UL, [(-.98, .32, .34, .5, 0, 3), (-1.2, .355, .375, .51, 0, 3), (-1.5, .33, .35, .5, 0, 3), (-1.68, .29, .31, .5, 0, 3)], mg, 'inkm', seg=26)
    plate(K, UL, [(-.17, .28), (.17, .28), (.2, .04), (.12, -.3), (-.12, -.3), (-.2, .04)], .09, mg, Matrix.Translation((.52, -1.32, -.36))); plate(K, UL, [(-.17, .24), (.17, .24), (.19, -.1), (.08, -.26), (-.08, -.26), (-.19, -.1)], .08, mg, side(.87, -1.3, 0)); bolt(K, UL, (.92, -1.22, 0), .055, (1, 0, 0))
    mg_fore(K, .98); mg_hand(K, 1.16); mg_shin(K, 1.02); mg_foot(K, 1.04); glowpaint(K, rgb('7fe4ff'), .025, .5)


@reg('g_magnet', '8fe6ff', 20000)
def g_magnet(K):
    mg_fore(K, 1.16); mg_hand(K, 1.24); mg_shin(K, 1.36); mg_foot(K, 1.3)
    K.box(CHEST, (0, .2, 0), (2.0, 1.3, 1.06), md, 'inkm', bevel=.06)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1)); plate(K, CHEST, [(.03, .38), (.5, .42), (.94, .34), (.98, .0), (.7, -.28), (.26, -.38), (.03, -.26)], .16, mg, Matrix.Translation((0, .5, -.58)) @ X, bevel=.05); plate(K, CHEST, [(.05, .4), (.6, .44), (.94, .2), (.76, -.24), (.3, -.5), (.05, -.46)], .13, mg, Matrix.Translation((0, .48, .57)) @ X, bevel=.045); bolt(K, CHEST, (x * .8, .62, -.67), .07); plate(K, CHEST, [(.42, .1), (.94, .16), (.92, -.08), (.42, -.13)], .1, mg, Matrix.Translation((0, -.04, -.55)) @ X); plate(K, CHEST, [(.42, .1), (.9, .15), (.88, -.07), (.42, -.13)], .1, mg, Matrix.Translation((0, -.29, -.55)) @ X)
    for y in (0, -.25): K.slab(CHEST, [(-.36, .11), (0, .07), (.36, .11), (.32, -.1), (0, -.14), (-.32, -.1)], .14, mg, 'inkm', Matrix.Translation((0, y, -.56)), bevel=.035)
    for x, c, h in ((1, MR, MRH), (-1, MB_, MBH)): umag(K, x, c, h, 1.24, (.72, .96, 0))
    for y, r in ((.86, .6), (.6, .62), (.34, .59)): K.loft(UA, [(y - .13, r - .02, r, 1.52, 0, 3.4), (y + .08, r, r + .02, 1.52, 0, 3.4), (y + .14, r - .06, r - .04, 1.51, 0, 3.4)], mg, 'inkm', seg=26, sub=2, bevel=.015)
    K.loft(HIP, [(-.86, 1.05, .57, 0, 0, 5), (-.6, 1.05, .57, 0, 0, 5)], mg, 'inkm', seg=32, sub=1, bevel=.025); K.box(HIP, (0, -.73, -.6), (.4, .3, .12), mg, 'inkm', bevel=.04)
    for x in (1, -1): bolt(K, HIP, (x * .5, -.73, -.6), .09); plate(K, HIP, [(-.22, .2), (.22, .2), (.26, -.16), (0, -.3), (-.26, -.16)], .1, mg, side(x * 1.08, -.86, 0))
    # 兜：ひたいと 耳あて（かおは 見える）
    K.loft(HEAD, [(1.9, .63, .64, 0, .02, 4), (2.1, .61, .62, 0, .02, 3.2), (2.26, .46, .48, 0, .03, 2.4), (2.33, .14, .16, 0, .04)], mg, 'inkm', seg=30); K.loft(HEAD, [(1.4, .62, .63, 0, .08, 4), (1.94, .64, .65, 0, .05, 4)], mg, 'inkm', seg=22, arc=(172, 368), th=.05, sub=1); K.slab(HEAD, [(-.56, .12), (0, .02), (.56, .12), (.52, .24), (0, .16), (-.52, .24)], .12, mg, 'inkm', Matrix.Translation((0, 1.88, -.62)), bevel=.03)
    for x in (1, -1): K.slab(HEAD, [(0, -.02), (.44, .06), (.45, .13), (0, .05)], .05, 1, 'skin', Matrix.Translation((0, 1.92, -.69)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True); K.tube(HEAD, [(x * .58, 1.66, .06), (x * .74, 1.66, .06)], .22, mg, 'inkm', seg=20, bevel=.03); bolt(K, HEAD, (x * .75, 1.66, .06), .1, (x, 0, 0))
    glowpaint(K, rgb('7fe4ff'), .06, .6)


# ---------------------------------------------------------------- スライム
GS, GH, GD = rgb('1f7d1c'), rgb('5ccb34'), rgb('0e3f12')
go = lambda c, n: lerp(GS, GH, n.y * .45 - n.z * .15 + .25)


def drip(K, p, a, ln, r):
    """とろりと たれる しずく"""
    a = V(a); c = {UA: 1.5, LA: 1.5, HAND: 1.5, UL: .5, LL: .5, FOOT: .5}.get(p, 0); q = V((c + (a.x - c) * .8, a.y, a.z * .8)); b = a + V((0, 0, 0))   # 上は 体に とけこみ、下で まるく ふくらむ
    K.tube(p, [q + V((0, .16, 0)), q.lerp(b, .5) + V((0, .02, 0)), q.lerp(b, .8) + V((0, -ln * .4, 0)), q.lerp(b, .85) + V((0, -ln * .7, 0)), q.lerp(b, .85) + V((0, -ln * .92, 0)), q.lerp(b, .85) + V((0, -ln, 0))], [r * .7, r * 1.35, r * .62, r * .6, r * .95, r * .45], go, 'inkgoo', seg=10)
def bub(K, p, L): pass   # あわの つぶは つけない（きもちわるく 見える）


def sl_fore(K, s=1):
    e = lambda y, r: (y, r * s, r * 1.04 * s, 1.5, 0); K.loft(LA, [e(.18, .2), e(-.05, .26), e(-.3, .27), e(-.6, .25), e(-.88, .24)], go, 'inkgoo', seg=20); K.ball(LA, (1.5, .02, 0), (.24 * s, .22, .25 * s), go, 'inkgoo'); K.ball(LA, (1.5 + .1 * s, -.34, -.03), (.27 * s, .3, .29 * s), go, 'inkgoo')
    drip(K, LA, (1.5 + .04 * s, -.42, .33 * s), .5, .085 * s); drip(K, LA, (1.5 + .33 * s, -.5, .06 * s), .4, .07 * s); drip(K, LA, (1.5 - .1 * s, -.5, -.3 * s), .34, .06 * s); sculpt(K, LA, .024, 3); bub(K, LA, [(1.9, -.1, -.3, .05), (1.5, -.3, -.6, .06), (1.8, -.5, -.3, .04), (1.9, -.36, .3, .055), (1.3, -.1, -.5, .035)])
def sl_hand(K, s=1): fist2(K, go, 'inkgoo', 1.28 * s, .02, done=False); drip(K, HAND, (1.5 + .1 * s, -1.25 - .2 * s, .22 * s), .34, .07 * s); sculpt(K, HAND, .021, 3); bub(K, HAND, [(1.9, -1.0, -.2, .05), (1.9, -1.1, .2, .04), (1.7, -.9, -.5, .035)])
def sl_shin(K, s=1):
    e = lambda y, r, z=0: (y, r * s, r * 1.06 * s, .5, z); K.loft(LL, [e(-1.7, .25), e(-1.95, .29), e(-2.25, .3, .02), e(-2.6, .24, .01), e(-2.94, .25)], go, 'inkgoo', seg=20); K.ball(LL, (.5, -1.88, -.04), (.27 * s, .22, .28 * s), go, 'inkgoo'); drip(K, LL, (.5 + .16 * s, -2.1, .22 * s), .4, .07 * s); drip(K, LL, (.5 - .1 * s, -2.2, -.26 * s), .3, .05 * s)
    sculpt(K, LL, .026, 3); bub(K, LL, [(.7, -2.0, -.4, .05), (.4, -2.3, -.5, .06), (.9, -2.4, 0, .05), (.6, -2.6, -.4, .035), (.5, -2.2, .5, .05)])
def sl_foot(K, s=1): K.ball(FOOT, (.5, -2.82, -.14 * s), (.29 * s, .19, .44 * s), go, 'inkgoo', u=20, v=12); K.ball(FOOT, (.5, -2.68, .04), (.24 * s, .2, .26 * s), go, 'inkgoo'); K.loft(FOOT, [(-3.0, .32 * s, .48 * s, .5, -.14 * s), (-2.92, .28 * s, .44 * s, .5, -.14 * s)], go, 'inkgoo', seg=22, sub=1); sculpt(K, FOOT, .024, 3); bub(K, FOOT, [(.7, -2.7, -.4, .04), (.35, -2.7, -.5, .035)])


@reg('slime', 'c8ff9a', 25000)
def slime(K):
    g = lambda p, c, r, rot=None: K.ball(p, c, r, go, 'inkgoo', rot=rot, u=24, v=16)
    # ぽっこり した おなか・まるい むね
    K.loft(CHEST, [(-.95, .6, .5), (-.6, .72, .58, 0, -.05), (-.2, .74, .56, 0, -.03), (.2, .74, .48), (.6, .76, .44), (.9, .5, .38), (1.1, .28, .3)], go, 'inkgoo', seg=26); g(CHEST, (0, -.4, -.2), (.78, .6, .68))
    for x in (1, -1): g(CHEST, (x * .34, .5, -.24), (.46, .3, .19), (0, 0, x * -6)); g(CHEST, (x * .5, .8, 0), (.44, .26, .36), (0, 0, x * -24)); g(CHEST, (x * .84, .7, 0), (.3, .3, .34)); g(CHEST, (x * .4, .4, .26), (.42, .44, .26)); g(CHEST, (x * .5, -.4, .1), (.34, .36, .4)); drip(K, CHEST, (x * .78, .2, .1), .4, .07)
    g(CHEST, (0, .52, -.22), (.3, .34, .2)); g(CHEST, (0, .84, -.05), (.42, .22, .34)); sculpt(K, CHEST, .028, 4); bub(K, CHEST, [(.3, -.3, -.9, .08), (-.36, -.1, -.9, .06), (.1, -.7, -.9, .05), (-.2, -.6, -.9, .035), (.6, .5, -.6, .055), (-.55, .55, -.6, .06), (.7, -.4, -.5, .05), (-.7, -.5, -.4, .055), (.3, .5, .8, .07), (-.4, .2, .8, .055), (.1, -.3, .8, .06), (.15, .1, -.8, .035)])
    K.loft(HIP, [(-1.34, .26, .28), (-1.15, .5, .42), (-.85, .66, .52), (-.5, .62, .5)], go, 'inkgoo', seg=24); [g(HIP, (x * .3, -.95, .2), (.34, .28, .3)) for x in (1, -1)]; [g(HIP, (x * .48, -.98, -.06), (.28, .28, .34)) for x in (1, -1)]; drip(K, HIP, (.46, -.7, -.5), .5, .08); drip(K, HIP, (-.2, -.7, -.56), .44, .07); drip(K, HIP, (.7, -.76, .1), .4, .07); drip(K, HIP, (-.68, -.76, -.1), .5, .075); drip(K, HIP, (.2, -.8, .52), .46, .07); sculpt(K, HIP, .028, 4); bub(K, HIP, [(.5, -.8, -.6, .06), (-.4, -.9, -.6, .05), (.3, -.9, .7, .06)])
    g(UA, (1.16, .74, 0), (.28, .27, .3)); K.loft(UA, [(.96, .2, .22, 1.36, 0), (.7, .31, .33, 1.42, 0), (.3, .27, .29, 1.47, 0), (-.16, .23, .25, 1.5, 0)], go, 'inkgoo', seg=20); drip(K, UA, (1.78, .42, .1), .46, .08); drip(K, UA, (1.46, .3, -.32), .36, .065); K.ball(UA, (1.52, .5, 0), (.32, .36, .34), go, 'inkgoo', u=20, v=14); sculpt(K, UA, .025, 4); bub(K, UA, [(1.4, .8, -.5, .06), (1.7, .5, -.3, .045), (1.5, .2, -.5, .05), (1.8, .7, .2, .06), (1.4, .4, .5, .055)])
    K.loft(UL, [(-.8, .28, .3, .47, 0), (-1.15, .36, .39, .5, 0), (-1.6, .31, .33, .5, 0), (-1.98, .26, .28, .5, 0)], go, 'inkgoo', seg=22); drip(K, UL, (.62, -1.4, -.4), .44, .07); drip(K, UL, (.88, -1.3, .1), .4, .06); sculpt(K, UL, .027, 4); bub(K, UL, [(.7, -1.1, -.5, .07), (.4, -1.4, -.5, .05), (.9, -1.4, 0, .06), (.6, -1.7, -.4, .04), (.5, -1.3, .5, .06)])
    sl_fore(K, 1.02); sl_hand(K, 1.06); sl_shin(K, 1.04); sl_foot(K, 1.06)
    # つるんと した 頭：目は ない・にやりと 笑う 口
    H = HEAD; K.loft(H, [(.92, .44, .4), (1.12, .36, .36, 0, -.02), (1.34, .42, .44, 0, -.04)], go, 'inkgoo', seg=24); g(H, (0, 1.68, -.02), (.53, .55, .54)); sculpt(K, H, .024, 3); b = K.surf(H)
    def P(x, y, l=0.0): h = b.find_nearest(V((x, y, -.9))); r = b.ray_cast(V((x, y, -2)), V((0, 0, 1))); return r[0] + r[1].normalized() * l if r[0] else h[0]
    n = 14; U_, D2 = [], []
    for i in range(n + 1): t = i / n * 2 - 1; x = t * .39; U_.append(P(x, 1.44 + .16 * t * t, .012)); D2.append(P(x, 1.44 + .16 * t * t - .17 * (1 - t * t) ** .8 - .004, .012))
    bm = bmesh.new(); A = [bm.verts.new(p) for p in U_]; B = [bm.verts.new(p) for p in D2]
    for i in range(n): bm.faces.new((A[i], A[i + 1], B[i + 1], B[i]))
    K.add(H, bm, 1, 'skin', neon=True)
    for L, r in ((U_, .02), (D2, .018)): K.tube(H, [p + V((0, 0, -.006)) for p in L], [r * (.5 + 1.0 * math.sin(math.pi * i / n)) for i in range(n + 1)], GD, 'inkb', seg=5)
    M = [(a + c) / 2 for a, c in zip(U_, D2)]; K.tube(H, [p + V((0, 0, -.004)) for p in M[1:-1]], .006, GD, 'inkb', seg=4)
    for i in range(2, n - 1, 2): K.tube(H, [U_[i] + V((0, 0, -.004)), D2[i] + V((0, 0, -.004))], .005, GD, 'inkb', seg=4)
    for x in (1, -1): K.ball(H, P(x * .35, 1.62, .0), (.05, .035, .03), go, 'inkgoo')
    bub(K, H, [(.3, 2.1, -.5, .04), (-.36, 1.9, -.5, .05), (.45, 1.7, .1, .05), (-.2, 2.0, .5, .06), (.3, 1.6, .6, .05)])


@reg('g_slime', 'c8ff9a', 19000)
def g_slime(K):
    g = lambda p, c, r, rot=None: K.ball(p, c, r, go, 'inkgoo', rot=rot, u=24, v=16)
    sl_fore(K, 1.4); sl_hand(K, 1.16); sl_shin(K, 1.42); sl_foot(K, 1.36)
    # かたから とろける スライム
    K.loft(UA, [(1.1, .28, .3, 1.42, 0), (.98, .5, .54, 1.46, 0, 3), (.6, .6, .62, 1.51, 0, 3.4), (.2, .54, .56, 1.51, 0, 3), (-.16, .36, .38, 1.5, 0)], go, 'inkgoo', seg=26); [drip(K, UA, (1.51 + math.cos(a) * .55, .2, math.sin(a) * .56), .3 + .16 * (i % 2), .1) for i, a in enumerate((-2.2, -1.4, -.5, .5, 1.4, 2.3))]; sculpt(K, UA, .03, 4); bub(K, UA, [(1.4, .9, -.8, .09), (1.8, .6, -.8, .06), (2.2, .8, 0, .08), (2.2, .4, .2, .06), (1.5, .6, .8, .08)])
    K.loft(CHEST, [(.3, 1.04, .58, 0, 0, 5), (.7, 1.05, .59, 0, 0, 5), (.98, 1.0, .56, 0, 0, 4), (1.09, .8, .46, 0, 0, 3)], go, 'inkgoo', seg=36)
    for i in range(18): a = i * math.tau / 18; x = max(-.98, min(.98, math.cos(a) * 1.3)); z = max(-.55, min(.55, math.sin(a) * .8)); drip(K, CHEST, (x, .32, z), (.3, .62, .42)[i % 3], .115)
    sculpt(K, CHEST, .032, 4); bub(K, CHEST, [(.4, .7, -.9, .1), (-.5, .6, -.9, .08), (0, .5, -.9, .06), (.7, .5, -.9, .055), (-.2, .85, -.9, .05), (.4, .6, .9, .1), (-.4, .7, .9, .08)])
    K.loft(HIP, [(-.86, 1.04, .57, 0, 0, 5), (-.6, 1.04, .57, 0, 0, 5)], go, 'inkgoo', seg=32, sub=2); [drip(K, HIP, (x, -.8, z), l, .1) for x, z, l in ((.7, -.55, .3), (.2, -.56, .42), (-.4, -.56, .28), (-.8, -.5, .36), (.5, .54, .36), (-.3, .54, .3))]; sculpt(K, HIP, .032, 3); bub(K, HIP, [(.4, -.7, -.9, .07), (-.6, -.7, -.9, .06)])
    # 頭から かぶった スライム（かおは 見える）
    K.loft(HEAD, [(1.92, .63, .64, 0, .02, 4), (2.08, .63, .64, 0, .02, 3.2), (2.26, .5, .52, 0, .03, 2.4), (2.36, .2, .22, 0, .04)], go, 'inkgoo', seg=30)
    for i, a in enumerate(range(0, 360, 26)): q = D_(a); x, z = max(-.6, min(.6, math.cos(q) * .8)), max(-.61, min(.61, math.sin(q) * .8)); f = z < -.5; drip(K, HEAD, (x, 1.95, z), (.16 if abs(x) < .4 else .3) if f else .5 + .16 * (i % 2), .1)
    K.ball(HEAD, (.16, 2.42, .05), (.13, .12, .13), go, 'inkgoo'); sculpt(K, HEAD, .028, 4); bub(K, HEAD, [(.3, 2.1, -.9, .07), (-.36, 2.1, -.9, .05), (.7, 2.0, .2, .07), (-.3, 2.1, .8, .08)])


# ---------------------------------------------------------------- ウィンド
WN, WNH = rgb('1c2230'), rgb('39445a'); WT, WTD, WG = rgb('2f9a8c'), rgb('135049'), rgb('5cf0c0'); WL = rgb('3b2a20')
wn = lambda c, n: lerp(WN, WNH, n.y * .4 + .3)


def panel(K, p, L, w=.013): [K.vein(p, q, w, rgb('0a0c12'), neon=False, taper=False, kind='inkb', lift=.0, seg=4) for q in L]


def wd_fore(K, s=1):
    farm(K, wn, 'ink', .92 * s); q = lambda y, a, b: (y, a * s, b * s, 1.5, 0, 2.6)
    K.loft(LA, [q(-.12, .24, .26), q(-.3, .255, .275), q(-.62, .22, .235), q(-.78, .2, .22)], wn, 'inkm', seg=22); K.loft(LA, [q(-.7, .235, .25), q(-.8, .23, .245)], wn, 'inkm', seg=22, sub=1, bevel=.015)
    for i in range(3): y = -.18 - i * .18; K.slab(LA, [(0, -.07), (.3 - i * .04, .16), (.06, .08)], .045, wn, 'inkm', Matrix.Translation((1.5 + .2 * s, y, .04)) @ Matrix.Scale(s, 4), bevel=.01); K.slab(LA, [(.06, .09), (.3 - i * .04, .17), (.31 - i * .04, .21), (.05, .13)], .055, 1, 'skin', Matrix.Translation((1.5 + .2 * s, y, .04)) @ Matrix.Scale(s, 4), bevel=0, neon=True)
def wd_hand(K, s=1): claw2(K, wn, 'ink', WNH, 1.0 * s, .06, False, spread=.86)
def wd_shin(K, s=1):
    calf(K, wn, 'ink', .96 * s); q = lambda y, a, b, z=0: (y, a * s, b * s, .5, z, 2.6)
    K.loft(LL, [q(-2.02, .22, .25), q(-2.2, .24, .26, .01), q(-2.55, .2, .22), q(-2.8, .18, .21)], wn, 'inkm', seg=22); plate(K, LL, [(-.12, .14), (.12, .14), (.16, 0), (.08, -.18), (-.08, -.18), (-.16, 0)], .12, wn, Matrix.Translation((.5, -1.85, -.22 * s)) @ Matrix.Scale(s, 4)); plate(K, LL, [(-.09, .24), (.09, .24), (.11, .1), (.05, -.3), (-.05, -.3), (-.11, .1)], .07, wn, Matrix.Translation((.5, -2.36, -.245 * s)) @ Matrix.Scale(s, 4))
    K.vein(LL, [(.5 + .22 * s, -2.05, -.1), (.5 + .24 * s, -2.4, -.05), (.5 + .18 * s, -2.76, -.05)], .016 * s, 1, seg=4)
def wd_foot(K, s=1): boot2(K, wn, 'ink', .96 * s, rgb('0d1017'), toe=1.1)


def mwing(K, k=1, o=(.24, .5, .4)):
    """きかいの つばさ：かんせつと 刃の はね（左は うつして つくる）"""
    o = V(o); T = lambda x, y, z: o + V((x, y, z)) * k; root, el, tip = T(0, 0, 0), T(.62, .62, .32), T(1.12, 1.0, .4)
    K.box(WING, root, (.2 * k, .42 * k, .2 * k), wn, 'inkm', bevel=.05); K.tube(WING, [root, T(.3, .38, .2), el], [.11 * k, .1 * k, .09 * k], wn, 'inkm', seg=10); K.tube(WING, [el, tip], [.085 * k, .045 * k], wn, 'inkm', seg=10); K.ring(WING, el, .11 * k, .04 * k, wn, 'inkm', rot=(90, 0, 0), seg=16); K.ball(WING, el, (.085 * k,) * 3, rgb('5a6478'), 'inkm')
    for lay, (n, a0, a1, l0, l1, w) in enumerate(((8, -58, 52, .95, 1.9, .13), (6, -40, 44, .5, .95, .11))):
        for i in range(n):
            t = i / (n - 1); b = root.lerp(el, .2 + t * 1.4) if t < .57 else el.lerp(tip, (t - .57) / .43); a = D_(a0 + (a1 - a0) * t); d = V((math.cos(a), math.sin(a), .16 + .04 * lay)).normalized(); ln = (l0 + (l1 - l0) * t ** .8) * k; u = V((0, 0, 1)); w_ = (u - d * u.dot(d)).normalized().cross(d) * -1; M = Matrix.Translation(b + V((0, 0, (.035 * i - .07 * lay) * k))) @ Matrix((w_, d, w_.cross(d))).transposed().to_4x4(); W = w * k
            K.slab(WING, [(-W * .5, 0), (W * .5, 0), (W, ln * .35), (W * .9, ln * .86), (-W * .55, ln), (-W * .8, ln * .5)], .035 * k, wn, 'inkm', M, bevel=.012, seg=1); K.slab(WING, [(-W * .84, ln * .5), (-W * .76, ln * .5), (-W * .46, ln * .945), (W * .8, ln * .82), (W * .94, ln * .85), (-W * .6, ln * 1.02)], .05 * k, 1, 'skin', M, bevel=0, neon=True)


def wscarf(K, k, y, r):
    global SPX
    import b3_b; a, b = b3_b.SP, b3_b.SPD; b3_b.SP, b3_b.SPD = WT, WTD
    try: scarf(K, k, y, r)
    finally: b3_b.SP, b3_b.SPD = a, b


def core(K, c, r, k=1):
    x, y, z = c; K.tube(CHEST, [(x, y, z + .08), (x, y, z - .02)], r * 1.5, wn, 'inkm', seg=24, bevel=.02); K.ring(CHEST, (x, y, z - .03), r * 1.18, r * .2, rgb('6d7a92'), 'inkm', rot=(90, 0, 0), seg=26); K.ball(CHEST, (x, y, z - .02), (r, r, .05), 1, neon=True, u=18, v=8)
    for a in range(0, 360, 60): q = D_(a + 30); K.tube(CHEST, [(x + math.cos(q) * r * 1.35, y + math.sin(q) * r * 1.35, z - .01), (x + math.cos(q) * r * 1.8, y + math.sin(q) * r * 1.8, z + .06)], r * .13, 1, neon=True, seg=4)


@reg('wind', '7dffd8', 30000)
def wind(K):
    bod(K, wn, 'ink', .8, .82, .78, .84, sj=.75); hip2(K, wn, 'ink', .8, .86); uarm(K, wn, 'ink', .87); thigh(K, wn, 'ink', .93); wd_fore(K); wd_hand(K, .96); wd_shin(K); wd_foot(K)
    panel(K, CHEST, [[(x * a, b, c) for a, b, c in L] for x in (1, -1) for L in (((.12, .2, -.7), (.36, .24, -.7), (.62, .4, -.5), (.72, .7, -.3)), ((.3, .16, -.7), (.34, -.3, -.6), (.22, -.85, -.5)), ((.6, .1, -.4), (.5, -.3, -.4), (.46, -.8, -.2)), ((.14, .8, .7), (.4, .4, .7), (.2, -.2, .7), (.24, -.8, .6)))])
    K.loft(UA, [(1.0, .18, .2, 1.36, 0), (.9, .3, .32, 1.4, 0, 2.6), (.64, .33, .35, 1.45, 0, 2.6), (.5, .3, .32, 1.47, 0, 2.6)], wn, 'inkm', seg=22); K.loft(UA, [(.5, .3, .32, 1.47, 0, 2.6), (.4, .28, .3, 1.48, 0, 2.6)], wn, 'inkm', seg=22, sub=1, bevel=.015); K.vein(UA, [(1.2, .86, -.5), (1.5, .72, -.5), (1.7, .54, -.4)], .014, 1, seg=4)
    st = lambda p, L, w=.045: K.vein(p, L, w, lambda c, n: lerp(rgb('241812'), rgb('5a4030'), n.y * .4 + .4), neon=False, taper=False, kind='inkcl', lift=.01, seg=5)
    for x in (1, -1): st(CHEST, [(x * .56, 1.0, -.2), (x * .5, .6, -.7), (x * .56, .2, -.6), (x * .66, -.02, -.1), (x * .5, .3, .6), (x * .52, .9, .3)]); K.box(CHEST, (x * .49, .7, -.4), (.13, .12, .06), rgb('5a4030'), 'inkcl', bevel=.02); panel(K, HIP, [[(x * .5, -.6, -.5), (x * .3, -.9, -.6), (x * .1, -1.2, -.5)]])
    core(K, (0, .36, -.41), .135); wscarf(K, 1.0, 1.02, .34); K.loft(HIP, [(-.68, .47, .35, 0, 0), (-.56, .45, .34, 0, 0)], rgb('4a3426'), 'inkcl', seg=26, sub=1, bevel=.012); K.box(HIP, (0, -.62, -.35), (.18, .15, .06), rgb('6d7a92'), 'inkm', bevel=.02)
    [st(UL, [(.5 + math.cos(a) * .4, -1.38 + .03 * math.sin(a), math.sin(a) * .4) for a in [i * math.tau / 12 for i in range(13)]], .04)]; K.box(UL, (.79, -1.22, 0), (.12, .36, .2), rgb('4a3426'), 'inkcl', bevel=.03); K.box(UL, (.84, -1.12, 0), (.05, .1, .2), rgb('5a4030'), 'inkcl', bevel=.015); panel(K, UL, [[(.3, -1.0, -.5), (.55, -1.3, -.5), (.4, -1.75, -.4)]])
    # とりの 兜：くちばし・耳の はね・するどい 目
    H = HEAD; neck(K, wn, 'ink'); K.ball(H, (0, 1.73, .04), (.36, .4, .43), wn, 'inkm', u=24, v=16); K.loft(H, [(1.14, .12, .13, 0, -.2, 2.6), (1.28, .2, .22, 0, -.16, 2.6), (1.48, .3, .34, 0, -.06), (1.7, .355, .41, 0, .01)], wn, 'inkm', seg=22)
    K.tube(H, [(0, 1.78, -.28), (0, 1.68, -.41), (0, 1.53, -.52), (0, 1.38, -.54), (0, 1.27, -.5)], [.1, .13, .115, .065, .01], wn, 'inkm', seg=8); sculpt(K, H, .017, 1); K.tube(H, [(0, 2.02, -.32), (0, 1.86, -.41), (0, 1.7, -.45)], [.015, .035, .03], wn, 'inkm', seg=6)
    for x in (1, -1):
        K.slab(H, [(.04, -.02), (.32, .13), (.33, .2), (.18, .2), (.04, .08)], .1, wn, 'inkm', Matrix.Translation((0, 1.72, -.375)) @ Euler((0, x * -.3, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02); K.horn(H, (x * .08, 1.67, -.43), (x * .3, 1.78, -.3), .045, 1, neon=True, n=4, seg=6, bend=(0, -.015, -.02))
        for i, (y, l, q) in enumerate(((1.8, .62, .1), (1.7, .5, .2), (1.6, .36, .3))): K.slab(H, [(0, -.06), (-.04, .08), (-.12 - .1 * i, l * .6), (-.26 - .16 * i, l), (-.2 - .1 * i, l * .4), (-.2, 0)], .045, wn, 'inkm', side(x * (.36 + .025 * i), y, .0) @ Matrix.Scale(1.0, 4), bevel=.012)
    glowpaint(K, WG, .055, .7); mwing(K, 1.0)


@reg('g_wind', '7dffd8', 22000)
def g_wind(K):
    wd_fore(K, 1.42); wd_hand(K, 1.2); wd_shin(K, 1.5); wd_foot(K, 1.36); mwing(K, 1.1, (.3, .55, .62)); wscarf(K, 1.3, 1.02, .56); core(K, (0, .28, -.6), .18)
    K.box(CHEST, (0, .3, -.53), (1.86, 1.24, .1), wn, 'ink', bevel=.05); K.box(CHEST, (0, .36, .56), (1.5, 1.1, .14), wn, 'inkm', bevel=.05)
    for x in (1, -1): X = Matrix.Diagonal((x, 1, 1, 1)); plate(K, CHEST, [(.22, .3), (.6, .34), (.9, .22), (.9, -.06), (.6, -.26), (.32, -.2)], .1, wn, Matrix.Translation((0, .56, -.58)) @ X); plate(K, CHEST, [(.12, .1), (.5, .16), (.8, .06), (.6, -.3), (.12, -.24)], .08, wn, Matrix.Translation((0, -.04, -.57)) @ X); K.tube(CHEST, [(x * .62, 1.05, .5), (x * .64, 1.08, -.5), (x * .7, .6, -.64), (x * .84, -.2, -.6)], .06, rgb('4a3426'), 'inkcl', seg=6); K.box(CHEST, (x * .66, .8, -.63), (.18, .16, .07), rgb('6d7a92'), 'inkm', bevel=.02)
    K.loft(UA, [(1.12, .2, .24, 1.42, 0), (1.02, .46, .5, 1.47, 0, 3), (.78, .58, .6, 1.51, 0, 3.4), (.56, .57, .59, 1.52, 0, 3.4)], wn, 'inkm', seg=26); K.loft(UA, [(.6, .59, .61, 1.52, 0, 3.4), (.44, .57, .59, 1.52, 0, 3.4)], wn, 'inkm', seg=26, sub=1, bevel=.02); K.vein(UA, [(1.2, 1.0, -.6), (1.6, .9, -.7), (2.0, .68, -.5), (2.2, .62, .2)], .026, 1, seg=4)
    K.loft(HIP, [(-.84, 1.05, .57, 0, 0, 5), (-.62, 1.05, .57, 0, 0, 5)], rgb('4a3426'), 'inkcl', seg=32, sub=1, bevel=.02); K.box(HIP, (0, -.73, -.6), (.36, .26, .1), rgb('6d7a92'), 'inkm', bevel=.03); [K.box(HIP, (x * .7, -.78, -.58), (.28, .3, .16), rgb('5a4030'), 'inkcl', bevel=.05) for x in (1, -1)]
    K.loft(HEAD, [(1.92, .62, .63, 0, .02, 4), (2.08, .6, .61, 0, .02, 3.4), (2.24, .46, .48, 0, .04, 2.6), (2.31, .16, .18, 0, .05)], wn, 'inkm', seg=28); K.tube(HEAD, [(0, 2.24, -.36), (0, 2.12, -.6), (0, 1.98, -.74), (0, 1.88, -.76)], [.1, .13, .08, .01], wn, 'inkm', seg=8)
    for x in (1, -1):
        K.horn(HEAD, (x * .14, 2.02, -.66), (x * .42, 2.12, -.58), .05, 1, neon=True, n=4, seg=6)
        for i, (y, l) in enumerate(((1.92, .86), (1.78, .7), (1.64, .5))): K.slab(HEAD, [(0, -.08), (-.06, .12), (-.18 - .14 * i, l * .6), (-.38 - .22 * i, l), (-.3 - .14 * i, l * .4), (-.28, 0)], .06, wn, 'inkm', side(x * (.63 + .035 * i), y, .0), bevel=.015)
        K.slab(HEAD, [(-.02, .16), (-.12, .5), (-.32, .84), (-.2, .5), (-.08, .16)], .08, 1, 'skin', side(x * .63, 1.92, .0), bevel=0, neon=True)
    glowpaint(K, WG, .06, .7)


# ---------------------------------------------------------------- ギャラクシー
XS, XH = rgb('1b1c4e'), rgb('3a3288'); XF, XFH = rgb('14152c'), rgb('34365e'); SV, SVD, GO_, GOD = rgb('d8dde6'), rgb('767d8c'), rgb('e0aa4a'), rgb('8a5c1c'); XC = rgb('7fe8ff')
xs = lambda c, n: lerp(XS, XH, n.y * .4 + .4); xf = lambda c, n: lerp(XF, XFH, n.y * .4 + .3); sv = lambda c, n: lerp(SVD, SV, n.y * .4 + .6); gl = lambda c, n: lerp(GOD, GO_, n.y * .4 + .6)


def star(K, p, pts, dots=(), r=.013, bvh=None):
    """星座：ほそい 光の 線と 星"""
    b = bvh or K.surf(p); K.vein(p, pts, r, 1, seg=4, bvh=b, taper=False)
    for q in list(pts) + list(dots): h = b.find_nearest(V(q)); K.ball(p, h[0], (.036,) * 3, 1, neon=True, u=8, v=6)


def gx_fore(K, s=1):
    farm(K, xs, 'inkstar', 1.0 * s); q = lambda y, a, b, e=2.6: (y, a * s, b * s, 1.5, 0, e)
    K.loft(LA, [q(-.16, .3, .32), q(-.24, .325, .345), q(-.34, .31, .33)], gl, 'inky', seg=24); K.loft(LA, [q(-.3, .28, .3), q(-.42, .33, .35), q(-.62, .31, .33), q(-.78, .3, .32)], sv, 'inkm', seg=26); K.loft(LA, [q(-.72, .325, .345), q(-.8, .32, .34)], gl, 'inky', seg=26, sub=1, bevel=.015)
    plate(K, LA, [(-.14, .22), (.14, .22), (.24, .02), (.16, -.24), (-.16, -.24), (-.24, .02)], .09, sv, side(1.5 + .33 * s, -.52, 0) @ Matrix.Scale(s, 4)); K.slab(LA, [(-.05, .14), (.05, .14), (.09, .0), (.05, -.15), (-.05, -.15), (-.09, .0)], .06, gl, 'inky', side(1.5 + .39 * s, -.52, 0) @ Matrix.Scale(s, 4), bevel=.02); K.slab(LA, [(-.1, 0), (.1, 0), (.14, .16), (0, .34), (-.14, .16)], .07, sv, 'inkm', side(1.5 + .36 * s, -.3, 0) @ Matrix.Rotation(-.12, 4, 'X') @ Matrix.Scale(s, 4), bevel=.02)
def gx_hand(K, s=1): fist2(K, xf, 'ink', 1.14 * s)
def gx_shin(K, s=1):
    calf(K, xs, 'inkstar', 1.0 * s); plate(K, LL, [(-.14, .2), (.14, .2), (.21, .04), (.15, -.18), (0, -.25), (-.15, -.18), (-.21, .04)], .14, sv, Matrix.Translation((.5, -1.86, -.25 * s)) @ Matrix.Scale(s, 4), bevel=.045); K.slab(LL, [(-.06, .1), (.06, .1), (.09, 0), (0, -.14), (-.09, 0)], .06, gl, 'inky', Matrix.Translation((.5, -1.85, -.335 * s)) @ Matrix.Scale(s, 4), bevel=.02)
    q = lambda y, a, b: (y, a * s, b * s, .5, .01, 2.6); K.loft(LL, [q(-2.5, .21, .235), q(-2.58, .235, .26), q(-2.68, .22, .24)], gl, 'inky', seg=22); star(K, LL, [(.5 + .2 * s, -2.0, -.3), (.5 + .05 * s, -2.2, -.4), (.5 + .16 * s, -2.42, -.3)], r=.012)
def gx_foot(K, s=1): boot2(K, xf, 'ink', 1.0 * s, rgb('0b0c1a')); plate(K, FOOT, [(-.13, .1), (.13, .1), (.1, -.12), (-.1, -.12)], .06, sv, Matrix.Translation((.5, -2.7, -.24 * s)) @ Matrix.Rotation(-.8, 4, 'X') @ Matrix.Scale(s, 4))


def planets(K):
    q = __import__('chars').orbit; q(K, 1, rgb('d88a4a'), rgb('8a4a2a'), rgb('f0cc88'), .3); q(K, 2, rgb('4ac8e8'), rgb('2a6ab8'), rgb('9ff0ff'), .24); q(K, 3, rgb('b86a3a'), rgb('6a3420'), None, .22)


@reg('galaxy', '9ff0ff', 27000)
def galaxy(K):
    bod(K, xs, 'inkstar', .92, .9, .86, .86, sj=.84); hip2(K, xs, 'inkstar', .88, .9); uarm(K, xs, 'inkstar', 1.0); thigh(K, xs, 'inkstar', 1.02); gx_fore(K); gx_hand(K, 1.0); gx_shin(K); gx_foot(K)
    b = K.surf(CHEST)
    star(K, CHEST, [(.62, .74, -.5), (.5, .42, -.7), (.2, .34, -.7), (.06, .56, -.7), (-.26, .4, -.7), (-.6, .52, -.6), (-.7, .78, -.4)], [(-.4, .72, -.6)], bvh=b); star(K, CHEST, [(.2, .34, -.7), (.26, -.04, -.6), (.12, -.34, -.6), (.2, -.78, -.5)], bvh=b); star(K, CHEST, [(-.26, .4, -.7), (-.46, .04, -.5), (-.36, -.36, -.5)], bvh=b); star(K, CHEST, [(-.6, .7, .6), (-.3, .4, .7), (.1, .56, .7), (.5, .3, .6), (.3, -.1, .6), (.1, -.5, .6)], [(-.4, .06, .6)], bvh=b)
    star(K, UA, [(1.3, .3, -.5), (1.6, .2, -.5), (1.5, -.08, -.4)]); b = K.surf(UL); star(K, UL, [(.8, -1.0, -.4), (.6, -1.2, -.5), (.8, -1.45, -.4), (.55, -1.7, -.5)], [(.3, -1.3, -.5)], bvh=b)
    # 星の かたあて：黒い ふち
    f = lambda w, d: [(1.06, .16, .18, 1.34, 0), (.98, .32, .36, 1.4, 0, 2.8), (.74, .4 + w, .43 + w, 1.46, 0, 3), (.48 + d, .39 + w, .42 + w, 1.49, 0, 3)]
    K.loft(UA, f(0, 0), xs, 'inkstar', seg=26); K.loft(UA, [(.52, .42, .45, 1.49, 0, 3), (.42, .415, .445, 1.49, 0, 3)], xf, 'inkm', seg=26, sub=1, bevel=.018); K.vein(UA, [(1.14, .9, -.4), (1.3, .7, -.6), (1.22, .5, -.6)], .03, xf, neon=False, taper=False, kind='inkm', seg=5); star(K, UA, [(1.36, .84, -.6), (1.56, .72, -.6), (1.7, .86, -.3), (1.84, .62, -.2)])
    for x in (1, -1): K.tube(CHEST, [(x * .2, 1.04, -.28), (x * .5, .94, -.34), (x * .74, .82, -.28)], .06, xf, 'inkm', seg=6)
    K.loft(HIP, [(-.7, .53, .38, 0, 0), (-.56, .51, .37, 0, 0)], gl, 'inky', seg=28, sub=1, bevel=.015); K.slab(HIP, [(-.16, .1), (.16, .1), (.2, 0), (0, -.14), (-.2, 0)], .1, sv, 'inkm', Matrix.Translation((0, -.62, -.39)), bevel=.025)
    for x in (1, -1): K.slab(HIP, [(-.09, .08), (.09, .08), (.09, -.08), (-.09, -.08)], .08, sv, 'inkm', Matrix.Translation((x * .36, -.63, -.31)) @ Euler((0, x * -.7, 0)).to_matrix().to_4x4(), bevel=.02)
    # 兜：星空の ドーム・白く 光る V の 目
    H = HEAD; neck(K, xf, 'ink'); K.ball(H, (0, 1.73, .04), (.38, .43, .45), xs, 'inkstar', u=26, v=18); K.loft(H, [(1.13, .13, .14, 0, -.25, 3), (1.24, .21, .23, 0, -.2, 3), (1.46, .32, .36, 0, -.08, 2.6), (1.7, .375, .42, 0, -.01)], xf, 'inkm', seg=24)
    K.tube(H, [(0, 1.92, -.38), (0, 2.12, -.18), (0, 2.18, .1), (0, 2.04, .38)], [.025, .045, .05, .03], xf, 'inkm', seg=8); K.slab(H, [(-.3, .15), (0, .0), (.3, .15), (.27, -.1), (.12, -.4), (-.12, -.4), (-.27, -.1)], .14, rgb('07070f'), 'inkb', Matrix.Translation((0, 1.6, -.385)), bevel=.03)
    for x in (1, -1):
        K.slab(H, [(0, -.14), (.1, -.05), (.33, .1), (.37, .2), (.16, .12), (0, .02)], .07, 1, 'skin', Matrix.Translation((0, 1.63, -.455)) @ Euler((0, x * -.26, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True); plate(K, H, [(.28, .06), (.36, .12), (.33, -.16), (.18, -.44), (.08, -.48), (.12, -.36), (.23, -.12)], .12, xf, Matrix.Translation((0, 1.6, -.375)) @ Euler((0, x * -.18, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.025); star(K, H, [(x * .14, 1.98, -.5), (x * .26, 1.9, -.4), (x * .4, 1.96, -.1), (x * .36, 2.02, .2)], r=.01)
        K.slab(H, [(-.36, .04), (0, -.06), (0, .06), (-.34, .17)], .1, xf, 'inkm', Matrix.Translation((0, 1.8, -.4)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.025); K.ring(H, (x * .37, 1.6, .04), .11, .03, xf, 'inkm', rot=(0, 0, 90), seg=16)
    planets(K); glowpaint(K, XC, .05, .6)


@reg('g_galaxy', '9ff0ff', 20000)
def g_galaxy(K):
    gx_fore(K, 1.42); gx_hand(K, 1.22); gx_shin(K, 1.5); gx_foot(K, 1.36)
    K.box(CHEST, (0, .2, 0), (1.99, 1.4, 1.06), xs, 'inkstar', bevel=.06); b = K.surf(CHEST)
    star(K, CHEST, [(.8, .7, -.9), (.56, .36, -.9), (.2, .3, -.9), (.04, .56, -.9), (-.3, .36, -.9), (-.62, .5, -.9), (-.84, .76, -.9)], [(-.5, .08, -.9)], r=.02, bvh=b); star(K, CHEST, [(.2, .3, -.9), (.3, -.06, -.9), (.1, -.36, -.9)], r=.02, bvh=b); star(K, CHEST, [(-.6, .7, .9), (-.2, .4, .9), (.2, .6, .9), (.6, .2, .9), (.2, -.2, .9)], r=.02, bvh=b)
    for x in (1, -1): X = Matrix.Diagonal((x, 1, 1, 1)); K.slab(CHEST, [(.0, .16), (.4, .3), (.9, .3), (.9, .18), (.42, .16), (.0, .02)], .1, xf, 'inkm', Matrix.Translation((0, .72, -.55)) @ X, bevel=.03); K.box(CHEST, (x * .62, 1.0, 0), (.26, .12, 1.14), xf, 'inkm', bevel=.03)
    f = [(1.13, .2, .24, 1.42, 0), (1.03, .47, .51, 1.47, 0, 3), (.78, .6, .62, 1.52, 0, 3.4), (.5, .6, .62, 1.53, 0, 3.4)]; K.loft(UA, f, xs, 'inkstar', seg=28); K.loft(UA, [(.56, .63, .65, 1.53, 0, 3.4), (.42, .62, .64, 1.53, 0, 3.4)], xf, 'inkm', seg=28, sub=1, bevel=.02); star(K, UA, [(1.3, .96, -.8), (1.54, .76, -.8), (1.8, .94, -.8), (2.1, .7, -.6), (2.3, .86, .1)], r=.02)
    K.loft(HIP, [(-.84, 1.05, .57, 0, 0, 5), (-.62, 1.05, .57, 0, 0, 5)], gl, 'inky', seg=32, sub=1, bevel=.02); K.slab(HIP, [(-.26, .16), (.26, .16), (.32, 0), (0, -.24), (-.32, 0)], .12, sv, 'inkm', Matrix.Translation((0, -.72, -.6)), bevel=.03); [K.box(HIP, (x * .72, -.73, -.58), (.26, .26, .1), sv, 'inkm', bevel=.03) for x in (1, -1)]
    K.loft(HEAD, [(1.92, .62, .63, 0, .02, 4), (2.08, .6, .61, 0, .02, 3.4), (2.24, .46, .48, 0, .04, 2.6), (2.31, .16, .18, 0, .05)], xs, 'inkstar', seg=30); K.tube(HEAD, [(0, 2.1, -.58), (0, 2.32, -.28), (0, 2.37, .14), (0, 2.2, .5)], [.04, .07, .075, .05], xf, 'inkm', seg=8); K.loft(HEAD, [(1.9, .64, .65, 0, .02, 4), (2.0, .635, .645, 0, .02, 3.8)], xf, 'inkm', seg=30, sub=1, bevel=.015)
    for x in (1, -1): K.slab(HEAD, [(0, -.12), (.14, -.02), (.46, .1), (.52, .2), (.2, .13), (0, .03)], .06, 1, 'skin', Matrix.Translation((0, 1.98, -.68)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True); K.tube(HEAD, [(x * .58, 1.68, .04), (x * .72, 1.68, .04)], .2, sv, 'inkm', seg=20, bevel=.03); K.ball(HEAD, (x * .73, 1.68, .04), (.03, .1, .1), 1, neon=True); star(K, HEAD, [(x * .16, 2.2, -.6), (x * .36, 2.14, -.4), (x * .5, 2.2, 0), (x * .4, 2.2, .4)], r=.018)
    planets(K); glowpaint(K, XC, .06, .6)
