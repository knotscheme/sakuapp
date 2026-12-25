"""ロック・ビースト"""
from base3 import *

# ================================================================ ロック
RA, RB, RC, RD = rgb('aa9b84'), rgb('90826d'), rgb('786b59'), rgb('0d0a08')
AM = rgb('ffb52e')


def bould(K, p, c, r, col=None, n=30, rot=None, sq=.7, bevel=.016):
    """角の ある 岩の かたまり（絵の 岩の 筋肉）"""
    q = K.rnd; n = int(n * .62); sq = sq * .9; r = [t * 1.13 for t in r]; bm = bmesh.new(); g = math.pi * (3 - 5 ** .5); ph = q.random() * 6
    for i in range(n):
        y = 1 - 2 * (i + .5) / n; e = (1 - y * y) ** .5; a = g * i + ph; v = V((math.cos(a) * e, y, math.sin(a) * e)); bm.verts.new(V([math.copysign(abs(t) ** sq, t) for t in v]) * (.86 + q.random() * .22))
    h = bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[x for x in h['geom_interior'] if isinstance(x, bmesh.types.BMVert)], context='VERTS'); bmesh.ops.dissolve_limit(bm, angle_limit=.42, verts=bm.verts, edges=bm.edges)
    bm.transform(Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*r, 1))); o = K.add(p, bm, col or (RA, RB, RB, RC)[q.randrange(4)], 'inkrock', bevel=bevel, seg=2); return o


def amber(K, p, b, d, l, w): K.gem(p, b, d, l, w, lambda q, n: lerp(rgb('e87608'), rgb('ffd65a'), n.y * .4 + .3 - n.z * .3), 'inkgem', n=6)
def cluster(K, p, b, d, k=1, more=()):
    d = V(d).normalized(); amber(K, p, b, d, .66 * k, .17 * k)
    for i in range(4): a = i * 1.7 + .4; s = d.orthogonal().normalized(); t = d.cross(s); o = s * math.cos(a) + t * math.sin(a); amber(K, p, V(b) + o * .17 * k, d + o * .55, (.4, .3, .36, .26)[i] * k, (.11, .09, .1, .08)[i] * k)


def rk_fore(K, s=1):
    b = lambda x, y, z, r, c=None, n=30, rot=None: bould(K, LA, (1.5 + x * s, y, z * s), (r[0] * s, r[1], r[2] * s), c, n, rot)
    K.loft(LA, [(.2, .26 * s, .26 * s, 1.5, 0), (-.3, .4 * s, .42 * s, 1.5, 0), (-.9, .32 * s, .34 * s, 1.5, 0)], RD, 'inkb', seg=12)
    b(.05, .0, -.24, (.3, .3, .24), RA); b(.3, -.02, .06, (.24, .34, .34), RB); b(-.06, .04, .26, (.32, .28, .24), RB); b(-.28, -.06, -.02, (.2, .32, .32), RC)
    b(.02, -.42, -.32, (.34, .3, .2), RB); b(.36, -.44, -.08, (.2, .34, .28), RA); b(.24, -.42, .3, (.28, .3, .2), RC); b(-.18, -.46, .28, (.26, .3, .22), RB); b(-.32, -.46, -.12, (.18, .3, .3), RB)
    for a in range(6): t = a * math.tau / 6 + .3; b(math.cos(t) * .27, -.76, math.sin(t) * .3, (.18, .15, .18), None, 18)


def rk_fist(K, s=1):
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s); b = lambda x, y, z, r, c=None, n=26, rot=None: bould(K, HAND, o(x, y, z), tuple(t * s for t in r), c, n, rot, .62)
    K.box(HAND, o(0, -.28, 0), (.5 * s, .5 * s, .74 * s), RD, 'inkb', bevel=.08); b(.16, -.16, 0, (.24, .3, .44), RA, 34)
    for i, z in enumerate((-.36, -.12, .12, .35)):
        e = (0, .03, .015, -.03)[i]; b(.2, -.46 - e, z, (.18, .2, .125), RA, 24); b(.0, -.66 - e, z, (.2, .11, .12), RB, 22); b(-.24, -.5 - e, z, (.11, .2, .115), RA if i % 2 else RB, 22)
    b(-.14, -.22, -.42, (.2, .24, .16), RB); b(-.3, -.42, -.42, (.17, .17, .15), RA); b(-.38, -.42, -.18, (.11, .13, .2), RB)


def rk_shin(K, s=1, top=0):
    b = lambda x, y, z, r, c=None, n=28: bould(K, LL, (.5 + x * s, y, z * s), (r[0] * s, r[1], r[2] * s), c, n)
    K.loft(LL, [(-1.7 + top, .24 * s, .24 * s, .5, 0), (-2.2, .34 * s, .36 * s, .5, 0), (-2.92, .3 * s, .32 * s, .5, 0)], RD, 'inkb', seg=12)
    b(0, -1.9 + top, -.28, (.28, .24, .17), RA); b(-.02, -2.32, -.26, (.27, .27, .2), RB); b(.3, -2.2, .02, (.19, .32, .3), RA); b(-.28, -2.2, .02, (.18, .32, .3), RC); b(0, -2.16, .28, (.3, .34, .2), RB)
    for a in range(6): t = a * math.tau / 6; b(math.cos(t) * .28, -2.68, math.sin(t) * .3, (.2, .19, .19), None, 20)


def rk_foot(K, s=1):
    b = lambda x, y, z, r, c=None, n=26: bould(K, FOOT, (.5 + x * s, y, z * s), (r[0] * s, r[1], r[2] * s), c, n, None, .62)
    b(0, -2.78, .06, (.36, .2, .36), RB, 32); b(0, -2.82, -.28, (.38, .16, .26), RA, 30)
    for x, z in ((-.28, -.58), (0, -.64), (.27, -.58)): b(x, -2.87, z, (.135, .125, .2), RA if x else RB, 22)


@reg('rock', 'ffc23c', 27000)
def rock(K):
    B = lambda p: (lambda x, y, z, r, c=None, n=30, rot=None: bould(K, p, (x, y, z), r, c, n, rot))
    K.loft(CHEST, [(-.88, .5, .4), (-.4, .62, .44), (.2, .94, .5), (.7, .98, .5), (1.02, .5, .4)], RD, 'inkb', seg=20); b = B(CHEST)
    for x in (1, -1):
        b(x * .4, .47, -.4, (.42, .33, .24), RA, 38, (0, 0, x * -8)); b(x * .82, .5, -.3, (.24, .3, .26), RB)            # むね
        b(x * .52, .96, -.14, (.42, .17, .3), RB, 30, (0, 0, x * -14)); b(x * .5, .98, .26, (.5, .24, .34), RA, 34, (0, 0, x * -16)); b(x * .2, 1.14, .1, (.24, .15, .28), RB)   # かたの 山
        b(x * .78, .08, -.06, (.22, .32, .36), RB, 30, (0, 0, x * -16)); b(x * .62, -.3, -.12, (.2, .24, .32), RC, 26, (0, 0, x * -14)); b(x * .5, -.68, -.12, (.2, .24, .32), RB)
        for i, (y, h, w) in enumerate(((.05, .13, .2), (-.2, .12, .19), (-.44, .115, .18), (-.7, .15, .17))): b(x * .185, y, -.42, (w, h, .12), (RA, RB, RA, RB)[i], 22)
        b(x * .43, -.06, -.36, (.13, .2, .13), RC, 20); b(x * .4, -.44, -.36, (.12, .2, .12), RB, 20)
        b(x * .44, .5, .4, (.42, .42, .2), RB, 34); b(x * .38, -.06, .36, (.34, .26, .16), RA); b(x * .26, -.52, .32, (.28, .28, .14), RB)
    for x in (1, -1): cluster(K, CHEST, (x * .56, 1.08, .1), (x * .28, 1, .1), 1.05); cluster(K, CHEST, (x * .86, .98, .28), (x * .6, 1, .3), .6)
    amber(K, CHEST, (.1, 1.14, .34), (.1, 1, .6), .34, .1)
    b = B(HIP); K.loft(HIP, [(-1.24, .24, .26), (-.95, .56, .38), (-.5, .5, .36)], RD, 'inkb', seg=16); b(0, -.8, -.34, (.26, .16, .13), RB, 24); b(0, -1.08, -.3, (.21, .2, .15), RA, 24)
    for x in (1, -1): b(x * .4, -.74, -.24, (.24, .2, .2), RA, 26, (0, 0, x * 24)); b(x * .52, -.82, .02, (.18, .25, .28), RC); b(x * .28, -.86, .26, (.28, .3, .2), RB)
    b = B(UA); K.loft(UA, [(.95, .24, .24, 1.4, 0), (.4, .34, .36, 1.46, 0), (-.24, .24, .26, 1.5, 0)], RD, 'inkb', seg=12)
    b(1.4, .74, -.16, (.42, .34, .36), RA, 36); b(1.68, .62, .08, (.32, .38, .38), RB); b(1.36, .7, .28, (.38, .36, .28), RC); b(1.48, .26, -.24, (.26, .28, .2), RA); b(1.7, .2, .02, (.18, .28, .26), RB); b(1.46, .2, .24, (.28, .3, .2), RB); b(1.28, .24, -.02, (.16, .26, .26), RC)
    for a in range(5): t = a * math.tau / 5; b(1.5 + math.cos(t) * .18, -.1, math.sin(t) * .19, (.15, .13, .15), RC, 16)
    rk_fore(K, 1.04); cluster(K, LA, (1.92, -.02, .0), (1, .7, 0), .62); amber(K, LA, (1.9, -.36, .2), (1, .3, .4), .3, .1); rk_fist(K, 1.34)
    b = B(UL); K.loft(UL, [(-.84, .28, .28, .48, 0), (-1.3, .36, .38, .5, 0), (-1.98, .22, .24, .5, 0)], RD, 'inkb', seg=12)
    b(.6, -1.16, -.26, (.27, .34, .2), RA, 34); b(.32, -1.22, -.24, (.19, .3, .2), RB); b(.82, -1.2, .04, (.16, .36, .28), RB); b(.5, -1.14, .28, (.32, .34, .2), RC); b(.26, -1.2, .06, (.15, .3, .26), RC); b(.52, -1.62, -.22, (.28, .22, .18), RB); b(.72, -1.64, .06, (.16, .24, .24), RA); b(.4, -1.62, .2, (.24, .24, .18), RB); b(.3, -1.6, -.02, (.13, .22, .2), RC)
    rk_shin(K, 1.0); rk_foot(K, 1.16); amber(K, LL, (.86, -2.16, .06), (1, .6, .1), .3, .1)
    # かお：うもれた 小さい 頭。つるりと した 岩の めん
    b = B(HEAD); K.ball(HEAD, (0, 1.56, .02), (.36, .44, .4), RD, 'inkb'); K.loft(HEAD, [(.92, .34, .3), (1.3, .3, .3)], RD, 'inkb')
    for x in (1, -1):
        b(x * .19, 1.94, -.1, (.22, .18, .28), RA, 30); b(x * .2, 1.9, .24, (.23, .22, .22), RB); b(x * .38, 1.68, -.02, (.11, .24, .26), RB, 24); b(x * .18, 1.77, -.38, (.2, .075, .09), RB, 24, (0, 0, x * 16)); b(x * .27, 1.49, -.3, (.15, .14, .13), RA, 24); b(x * .32, 1.32, -.12, (.13, .17, .2), RC, 22)
        K.slab(HEAD, [(-.11, -.03), (.1, .035), (.12, .075), (0, .06), (-.12, .015)], .06, 1, 'skin', Matrix.Translation((x * .185, 1.655, -.41)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True)
    b(0, 1.58, -.43, (.075, .15, .08), RA, 20); b(0, 1.28, -.35, (.19, .15, .12), RA, 28); b(0, 1.425, -.4, (.14, .05, .06), RC, 18); b(0, 1.56, .34, (.3, .4, .16), RC)
    glowpaint(K, rgb('ffb030'), .09, .7)
    for D in (K.objs, K.neon):
        for o in D.get(HEAD, []): o.data.transform(Matrix.Translation((0, -.1, -.12)) @ Matrix.Translation((0, 1.2, 0)) @ Matrix.Diagonal((1.12, .96, 1.1, 1)) @ Matrix.Translation((0, -1.2, 0)))


@reg('g_rock', 'ffc23c', 18000)
def g_rock(K):
    rk_fore(K, 1.2); cluster(K, LA, (2.0, -.02, 0), (1, .7, 0), .66); rk_fist(K, 1.36); rk_shin(K, 1.24, -.16); rk_foot(K, 1.22)
    B = lambda p: (lambda x, y, z, r, c=None, n=30, rot=None: bould(K, p, (x, y, z), r, c, n, rot)); b = B(UA)
    b(1.42, .92, -.24, (.42, .28, .36), RA, 36, (0, 0, -8)); b(1.72, .82, .04, (.4, .36, .44), RB, 34); b(1.4, .92, .3, (.42, .28, .34), RB, 32); b(1.84, .5, -.28, (.26, .24, .28), RC, 24); b(1.84, .5, .3, (.26, .24, .28), RA, 24); cluster(K, UA, (1.56, 1.14, .02), (.3, 1, 0), 1.0); cluster(K, UA, (1.96, .92, .2), (.9, .9, .3), .6)
    K.box(UA, (1.51, .72, 0), (1.12, .66, 1.12), RD, 'inkb', bevel=.12); b(1.5, .56, -.5, (.3, .24, .16), RB, 24); b(1.5, .56, .52, (.32, .24, .16), RA, 24); b(2.02, .56, .0, (.16, .24, .24), RB, 22); b(1.24, .56, -.48, (.16, .22, .16), RC, 20)
    b = B(CHEST)   # むねの 岩の 筋肉よろい
    K.box(CHEST, (0, .46, 0), (2.0, 1.14, 1.08), RD, 'inkb', bevel=.08)
    for x in (1, -1): b(x * .78, .1, -.5, (.22, .22, .12), RC, 22); b(x * .5, .1, -.52, (.16, .16, .1), RA, 20); b(x * .74, .1, .52, (.28, .26, .13), RC, 24); b(x * .3, .02, .53, (.24, .2, .12), RA, 22); b(x * .98, .34, .0, (.1, .34, .36), RB, 22); b(x * .24, .92, -.5, (.24, .13, .14), RB, 20); b(x * .7, .9, .5, (.3, .16, .14), RC, 20)
    for x in (1, -1): b(x * .4, .5, -.52, (.4, .3, .14), RA, 34, (0, 0, x * -8)); b(x * .8, .5, -.5, (.2, .26, .14), RB, 26); b(x * .36, .54, .54, (.4, .4, .14), RB, 32); b(x * .6, .98, -.02, (.32, .13, .5), RC, 28)
    for y in (.08,): 
        for x in (1, -1): b(x * .2, y, -.52, (.19, .12, .09), RB, 20)
    amber(K, CHEST, (0, .72, -.6), (0, .7, -.6), .36, .13); amber(K, CHEST, (.12, .66, -.6), (.5, .5, -.6), .26, .09); amber(K, CHEST, (-.12, .66, -.6), (-.5, .5, -.6), .26, .09)
    b = B(HIP); K.loft(HIP, [(-.92, 1.02, .56, 0, 0, 5), (-.62, 1.02, .56, 0, 0, 5)], RD, 'inkb', seg=28, sub=1)
    for i in range(14): a = i * math.tau / 14; b(math.cos(a) * .98, -.74, math.sin(a) * .54, (.22, .16, .16), None, 20)
    b(0, -.86, -.6, (.3, .24, .12), RA, 28)
    b = B(HEAD)   # ひたいと ほおの 岩（かおは 見える）
    for i in range(9): a = math.radians(-20 - 140 * i / 8); b(math.cos(a) * .6, 2.06 + .03 * (i % 2), math.sin(a) * .6, (.17, .14, .13), (RA, RB)[i % 2], 22, (0, -math.degrees(a) - 90, 0))
    for i in range(8): a = math.radians(20 + 140 * i / 7); b(math.cos(a) * .6, 1.98 - .1 * (i % 2), math.sin(a) * .58, (.19, .24, .15), (RB, RC)[i % 2], 22, (0, -math.degrees(a) - 90, 0))
    for x in (1, -1): b(x * .6, 1.6, .08, (.12, .3, .26), RB, 24); cluster(K, HEAD, (x * .42, 2.1, -.1), (x * .4, 1, 0), .62)


# ================================================================ ビースト
BF, BG_, BD = rgb('3a3c44'), rgb('565a66'), rgb('0c0d11'); CY = rgb('46e6f5')
bf = lambda c, n: lerp(BF, BG_, n.y * .4 + .2)


def tuft(K, p, b, d, ln, r, col=None, bend=(0, 0, 0), n=3): K.horn(p, b, V(b) + V(d).normalized() * ln, r, col or (BF, BG_, BF)[K.rnd.randrange(3)], 'inkfur', bend=bend, n=n, seg=5)
def tuftring(K, p, cx, y, rx, rz, n, ln, r, up=1, ph=0, col=None):
    for i in range(n): a = i * math.tau / n + ph; d = V((math.cos(a), 0, math.sin(a))); tuft(K, p, V((cx, y, 0)) + V((d.x * rx, 0, d.z * rz)), d * .55 + V((0, up, 0)), ln * (.8 + .4 * K.rnd.random()), r, col)


def bs_fore(K, s=1, cuff=0):
    farm(K, bf, 'inkfur', 1.22 * s)
    for i in range(6): t = i / 5; tuft(K, LA, (1.54, .1 - .62 * t, .24 * s), (.12, .75, .75), .42 - .14 * t, .1, bend=(0, -.04, .05))   # ひじの うしろの 毛
    if cuff: tuftring(K, LA, 1.5, -.02, .44 * s, .46 * s, 14, .4, .13); tuftring(K, LA, 1.5, -.22, .42 * s, .44 * s, 14, .34, .12, ph=.2)
    b = K.surf(LA)
    for y, h, w in ((-.1, .18, .062), (-.4, .14, .05)): y -= cuff * .3; slash(K, LA, [(1.1, y + .02, -.5), (1.5, y - h * .4, -.65), (2.0, y - h, -.35), (2.1, y - h * .7, .2)], w * s, b)
    slash(K, LA, [(1.2, -.2 - cuff * .3, .6), (1.55, -.34 - cuff * .3, .6), (1.9, -.3 - cuff * .3, .5)], .045 * s, b)


BR = [(0, 0), (.07, .32), (.2, .8), (.33, .92), (.23, 1.75), (.4, .84), (.54, .78), (.45, 1.5), (.61, .68), (.78, .45), (.9, .23), (1, 0)]   # ふちの ぎざぎざ（炎）の がわ
BL = [(0, 0), (.06, .5), (.15, .95), (.24, 1.06), (.3, 1.06), (.38, 1.0), (.47, .92), (.55, .84), (.63, .74), (.78, .5), (.9, .26), (1, 0)]


def blade(K, part, P, side, w, th, ly):
    """光の ツメ 1本。まがった 線 P に そう ひらたい 刃：こい ふち → 水色（光る） → まんなかの 白"""
    import bmesh
    def at(t):
        n = len(P) - 1; u = min(max(t, 0), .9999) * n; k = int(u); f = u - k; g = lambda i: P[min(max(i, 0), n)]; a, b, c, d = g(k - 1), g(k), g(k + 1), g(k + 2)
        return .5 * ((2 * b) + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3)
    for (kw, kt, t0, t1), col, neon in zip(((1.0, .3, 0, 1), (.8, .6, .03, .96), (.52, 1.0, .09, .86)), ly, (0, 1, 0)):
        bm = bmesh.new(); R = []
        for (tr, wr), (tl, wl) in zip(BR, BL):
            f = lambda t: at(t0 + (t1 - t0) * t); tm = (tr + tl) / 2; T = (at(min(1, tm + .03)) - at(max(0, tm - .03))).normalized(); S_ = (side - T * side.dot(T)).normalized(); N = T.cross(S_); e = max(0, math.sin(math.pi * min(1, tm * 1.0 + .0))) ** .6
            if kw < .6: wr = 1 + (wr - 1) * .55 if wr > 1 else wr
            c = f(tm); R.append([bm.verts.new(q) for q in (f(tr) + S_ * wr * w * kw, c + N * th * kt * e, f(tl) - S_ * wl * w * kw, c - N * th * kt * e)])
        for a, b in zip(R, R[1:]):
            for k in range(4): bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); o = K.add(part, bm, col, 'clean', flat=True, neon=bool(neon)); o['keep'] = 1


def bs_hand(K, s=1):
    """ゆびさきは くろい 小さな ツメ。光の ツメは 3本：手の甲がわの ゆびの つけねから、ゆびの 上を こえて のびる"""
    q = 1.12 * s; claw2(K, lambda c, n: lerp(BD, BF, n.y * .3 + .55), 'inkfur', rgb('1b1d24'), q, .2, False, spread=1.12); tuftring(K, HAND, 1.5, -.92, .16 * s, .22 * s, 8, .22, .07, -.6)
    o = lambda x, y, z: V((1.5 + x * q, -.8 + y * q, z * q))
    for z, L, b in ((-.27, .95, -.07), (-.07, 1.1, .0), (.14, 1.0, .07)):
        P = [o(.19, -.3, z * 1.05), o(.31, -.5, z * 1.25), o(.36, -.8 * L, z * 1.65 + b * .5), o(.3, -1.12 * L, z * 1.95 + b), o(.13, -1.46 * L, z * 2.05 + b), o(-.15, -1.8 * L, z * 1.9 + b * .5)]
        blade(K, HAND, P, V((.25, 0, 1)), .108 * q, .08 * q, (rgb('17788f'), 1, rgb('f2ffff')))


def bs_shin(K, s=1, cuff=0):
    calf(K, bf, 'inkfur', 1.12 * s)
    for i in range(4): t = i / 3; tuft(K, LL, (.5, -1.98 - .5 * t, .24 * s), (0, .7, .8), .36 - .1 * t, .09)
    if cuff: tuftring(K, LL, .5, -2.02, .4 * s, .42 * s, 14, .36, .13); tuftring(K, LL, .5, -2.22, .36 * s, .38 * s, 12, .3, .11, ph=.2)
    b = K.surf(LL); slash(K, LL, [(.2, -2.1 - cuff * .3, -.4), (.55, -2.2 - cuff * .3, -.5), (.95, -2.3 - cuff * .3, -.1)], .045 * s, b); slash(K, LL, [(.75, -2.2 - cuff * .3, -.3), (.95, -2.45, .0), (.85, -2.6, .3)], .04 * s, b)


def bs_foot(K, s=1):
    q = lambda x, y, z: (.5 + x * s, y, z * s); c = lambda c_, n: lerp(BD, BF, n.y * .4 + .5)
    K.ball(FOOT, q(0, -2.74, .06), (.2 * s, .2, .24 * s), c, 'inkfur'); K.ball(FOOT, q(0, -2.84, -.2), (.29 * s, .15, .36 * s), c, 'inkfur')
    for x, z in ((-.24, -.46), (-.08, -.56), (.09, -.56), (.24, -.46)): K.tube(FOOT, [q(x * .5, -2.78, z * .4), q(x * .95, -2.79, z * .82), q(x * 1.1, -2.9, z * 1.08)], [.09 * s, .095 * s, .085 * s], c, 'inkfur', seg=10)
    sculpt(K, FOOT, .02, 1)
    for x, z in ((-.24, -.46), (-.08, -.56), (.09, -.56), (.24, -.46)): K.horn(FOOT, q(x * 1.12, -2.88, z * 1.12), q(x * 1.2, -2.99, z * 1.12 - .22), .06 * s, rgb('2a2d36'), 'clean', bend=(0, .04, 0), n=4, seg=6)
    tuftring(K, FOOT, .5, -2.72, .2 * s, .22 * s, 8, .2, .07, -.7)


def ear(K, x, c, k=1, tilt=(.12, -.3, -.2)):
    M = Matrix.Translation(V((x * c[0], c[1], c[2]))) @ Euler((tilt[0], x * tilt[1], x * tilt[2])).to_matrix().to_4x4() @ Matrix.Scale(k, 4)
    K.slab(HEAD, [(-.2, -.1), (.2, -.1), (.17, .16), (.09, .42), (0, .64), (-.1, .4), (-.17, .14)], .13, BF, 'inkfur', M, bevel=.045); K.slab(HEAD, [(-.12, -.04), (.12, -.04), (.095, .18), (.045, .38), (0, .5), (-.05, .36), (-.095, .16)], .06, rgb('15171d'), 'inkfur', M @ Matrix.Translation((0, 0, -.06)), bevel=.015)


def tail2(K, k=1, th=1):
    T = [V(p) for p in ((0, -.78, .3), (0, -.9, .72), (0, -.78, 1.15), (0, -.32, 1.45), (0, .28, 1.5), (0, .84, 1.3), (0, 1.24, 1.02))]; T = [T[0] + (p - T[0]) * k for p in T]
    K.tube(HIP, T, [.1 * th, .15 * th, .22 * th, .27 * th, .27 * th, .2 * th, .06], BF, 'inkfur', seg=12)
    for i in range(64):
        t = .7 + i / 64 * 5.0; j = min(5, int(t)); p = T[j].lerp(T[j + 1], t - j); d = (T[j + 1] - T[j]).normalized(); a = i * 2.4; s = V((math.cos(a), 0, 0)) + d.cross(V((1, 0, 0))) * math.sin(a); r = (.12, .17, .24, .27, .24, .13)[j] * th; c = lerp(BF, CY, (t - 3.4) / 1.6 + .25 * (i % 3 == 0)); tuft(K, HIP, p + s * r * .7, d + s * .5, .46 * (1 if t < 5 else .8), .12 * th, c, bend=tuple(s * .06))
    for i in range(6): a = i * 1.05; K.horn(HIP, T[5] + V((math.cos(a) * .1, 0, math.sin(a) * .06)), T[6] + V((math.cos(a) * .1, .26 + .12 * (i % 3), .0 + math.sin(a) * .1 - .1)), .1, 1, neon=True, n=4, seg=6, bend=(0, .03, .08))


@reg('beast', '4deaf8', 28000)
def beast(K):
    bod(K, bf, 'inkfur', .84, .9, .86, .86, sj=.74); hip2(K, bf, 'inkfur', .84, .9); uarm(K, bf, 'inkfur', .88, 1.44); thigh(K, bf, 'inkfur', .95); bs_fore(K, .8); bs_hand(K, .96); bs_shin(K, .86); bs_foot(K, 1.0)
    # おおかみの 頭
    H = HEAD; g = lambda c, n: lerp(bf(c, n), rgb('8a90a2'), max(0, min(1, (1.62 - c.y) * 1.6)) * (c.z < -.1))
    b = lambda c, r, rot=None: K.ball(H, c, r, g, 'inkfur', rot=rot, u=20, v=14); b((0, 1.72, .04), (.36, .36, .42)); b((0, 1.86, -.12), (.26, .17, .26)); K.loft(H, [(.92, .3, .3, 0, .1), (1.3, .3, .32, 0, .1), (1.6, .28, .3, 0, .1)], g, 'inkfur')
    K.tube(H, [(0, 1.72, -.24), (0, 1.68, -.48), (0, 1.62, -.72), (0, 1.585, -.86)], [.23, .2, .16, .12], g, 'inkfur', seg=14)
    for x in (1, -1):
        b((x * .21, 1.6, -.2), (.2, .17, .22)); b((x * .09, 1.56, -.62), (.12, .1, .24)); K.box(H, (x * .17, 1.83, -.36), (.26, .09, .16), g, 'inkfur', rot=(10, x * -18, x * 26), bevel=.035); b((x * .27, 1.42, .02), (.15, .26, .24))
        mus(K, H, (x * .1, 1.72, -.4), (x * .13, 1.62, -.68), .045, g, 'inkfur'); mus(K, H, (x * .16, 1.68, -.36), (x * .16, 1.58, -.62), .04, g, 'inkfur')   # はなの しわ
    sculpt(K, H, .018, 1)
    # 下あご・きば・した
    K.tube(H, [(0, 1.44, -.12), (0, 1.35, -.34), (0, 1.29, -.56), (0, 1.29, -.7)], [.15, .125, .1, .07], g, 'inkfur', seg=12, flatz=.6); K.tube(H, [(0, 1.47, -.2), (0, 1.4, -.4), (0, 1.35, -.62)], [.11, .1, .06], rgb('4a0d16'), 'clean', seg=10, flatz=.6); K.tube(H, [(0, 1.44, -.3), (0, 1.42, -.48), (0, 1.36, -.66)], [.07, .075, .045], rgb('c8505c'), 'clean', seg=8, flatz=.4); K.box(H, (0, 1.52, -.44), (.2, .05, .56), rgb('3a0a12'), 'clean', bevel=.02)
    K.ball(H, (0, 1.625, -.885), (.075, .06, .05), rgb('0a0a0d'), 'inkcl', u=12, v=8); IV = rgb('f2ecd8')
    for x in (1, -1):
        for i, (z, l, r) in enumerate(((-.82, .06, .024), (-.74, .17, .04), (-.62, .07, .03), (-.53, .08, .032), (-.44, .07, .032))): K.horn(H, (x * (.045 + .02 * i + .012 * (i == 1)), 1.53, z), (x * (.05 + .02 * i), 1.53 - l, z - .01), r, IV, 'clean', n=2, seg=6)
        for i, (z, l, r) in enumerate(((-.67, .13, .034), (-.57, .06, .026), (-.47, .06, .026), (-.38, .06, .026))): K.horn(H, (x * (.05 + .022 * i), 1.35 + .02 * i, z), (x * (.055 + .022 * i), 1.35 + .02 * i + l, z), r, IV, 'clean', n=2, seg=6)
        ear(K, x, (.25, 2.0, .06), .84); K.horn(H, (x * .1, 1.745, -.42), (x * .27, 1.815, -.31), .042, 1, neon=True, n=4, seg=7, bend=(0, -.02, -.03))
        for i in range(7): t = i / 6; tuft(K, H, (x * (.32 - .05 * t), 1.72 - .42 * t, -.04 + .04 * t), (x * 1, -.55 + .1 * t, .35), .32 + .06 * (i % 2), .1)   # ほおの 毛
        for i in range(5): t = i / 4; tuft(K, H, (x * .3, 1.86 - .4 * t, .2), (x * .8, -.1, .8), .34, .11)
    for i in range(5): tuft(K, H, (0, 2.0 - .06 * i, .02 + .1 * i), (0, .5, 1), .3, .1)
    for i in range(6): tuft(K, H, (-.12 + .05 * i, 1.24, -.1), (-.12 + .05 * i, -1, -.2), .26, .07)
    for D in (K.objs, K.neon):   # はなすじを みじかく・顔を はば広く
        for o in D.get(H, []):
            for v in o.data.vertices: v.co.z = v.co.z if v.co.z > -.3 else -.3 + (v.co.z + .3) * .8; v.co.x *= 1.1
    # たてがみ：くびから かた・せなかへ
    for r_, (y, rx, rz, ln, n) in enumerate(((1.2, .32, .3, .5, 16), (1.08, .46, .36, .5, 20), (.92, .6, .38, .48, 20))):
        for i in range(n):
            a = i * math.tau / n + r_ * .15; f = math.sin(a) < -.3; d = V((math.cos(a), -.35 if not f else -.8, math.sin(a) + .25)); tuft(K, CHEST, (math.cos(a) * rx, y - (.1 if f else 0), .04 + math.sin(a) * rz), d, ln * (.8 if f else 1.0), .13, bend=(0, .05, 0))
    for i in range(9): t = i / 8; tuft(K, CHEST, (0, .8 - 1.4 * t, .4 - .06 * t), (.15 * (-1) ** i, .1, 1), .4 - .12 * t, .12, bend=(0, .05, 0)); tuft(K, CHEST, (.1 * (-1) ** i, .72 - 1.4 * t, .38 - .06 * t), (.4 * (-1) ** i, -.2, 1), .32 - .1 * t, .1)
    tail2(K, 1.0)
    # 光る しま（かた・うで・わき・もも）
    b = K.surf(CHEST, 0)
    for x in (1, -1): slash(K, CHEST, [(x * .95, .34, -.1), (x * .72, .16, -.5), (x * .5, .1, -.7)], .05, b); slash(K, CHEST, [(x * .8, .06, -.1), (x * .6, -.12, -.5), (x * .42, -.16, -.6)], .042, b); slash(K, CHEST, [(x * .75, .5, .5), (x * .5, .3, .6), (x * .2, .32, .6)], .055, b); slash(K, CHEST, [(x * .7, .2, .5), (x * .42, .02, .6), (x * .18, .06, .6)], .048, b)
    b = K.surf(UA); slash(K, UA, [(1.1, .9, -.5), (1.45, .72, -.6), (1.85, .72, -.3), (2.0, .56, .1)], .085, b); slash(K, UA, [(1.25, .56, -.6), (1.6, .42, -.5), (2.0, .42, -.05)], .075, b); slash(K, UA, [(1.4, .24, -.5), (1.7, .14, -.4), (1.95, .16, .0)], .045, b); slash(K, UA, [(1.2, .62, .6), (1.6, .48, .6), (1.95, .46, .4)], .06, b)
    b = K.surf(UL); slash(K, UL, [(.42, -1.0, -.6), (.75, -1.14, -.5), (1.0, -1.34, -.05)], .065, b); slash(K, UL, [(.62, -1.34, -.55), (.88, -1.46, -.3), (1.0, -1.66, .1)], .05, b)
    glowpaint(K, CY, .07, .75)


@reg('g_beast', '4deaf8', 19000)
def g_beast(K):
    bs_fore(K, 1.24, 1); bs_hand(K, 1.12); bs_shin(K, 1.3, 1); bs_foot(K, 1.3)
    for x in (1, -1):   # 耳（髪の うえに）
        ear(K, x, (.4, 2.06, .02), 1.25, (.1, -.25, -.22))
        for i in range(5): tuft(K, HEAD, (x * (.26 + .07 * i), 2.06 - .02 * i, -.08), (x * .3, .8, -.3), .24, .09)
    for r_, (y, rx, rz, ln, n) in enumerate(((1.1, .72, .5, .4, 20), (.96, .92, .56, .46, 24), (.78, 1.0, .58, .42, 24))):   # けがわの えりまき
        for i in range(n): a = i * math.tau / n + r_ * .13; f = math.sin(a) < -.3; tuft(K, CHEST, (math.cos(a) * rx, y, math.sin(a) * rz), (math.cos(a) * .7, -.7 if f else -.4, math.sin(a) * .7), ln, .16, bend=(math.cos(a) * .07, .03, math.sin(a) * .07))
    K.loft(CHEST, [(.8, .96, .54, 0, 0, 4), (1.0, .8, .5, 0, 0, 3.4), (1.14, .56, .42, 0, 0, 2.8)], BF, 'inkfur', seg=30)
    for i in range(9): a = D_(-80 + 230 * i / 8); tuft(K, UA, (1.46 + math.cos(a) * .42, .96, math.sin(a) * .42), (math.cos(a) * .9, -.25, math.sin(a) * .9), .44, .16, bend=(.06, .06, 0)); tuft(K, UA, (1.46 + math.cos(a + .2) * .5, .74, math.sin(a + .2) * .5), (math.cos(a) * .6, -.8, math.sin(a) * .6), .4, .15)
    K.loft(UA, [(1.08, .2, .22, 1.44, 0, 3), (.98, .5, .52, 1.48, 0, 5), (.7, .55, .56, 1.5, 0, 7)], BF, 'inkfur', seg=22)
    for s in (0, 1): K.tube(HIP, [(math.cos(i / 28 * math.tau) * 1.05, -.72 + .03 * math.sin(i * 1.3 + s * 3), math.sin(i / 28 * math.tau) * .58) for i in range(29)], .07, rgb('2a2d36'), 'inkcl', seg=6)
    for i in range(26): a = i * math.tau / 26; tuft(K, HIP, (math.cos(a) * 1.02, -.72, math.sin(a) * .56), (math.cos(a) * .35, -1, math.sin(a) * .35), .36, .12, bend=(math.cos(a) * .05, 0, math.sin(a) * .05))
    tail2(K, 1.05, 1.1); glowpaint(K, CY, .07, .75)
