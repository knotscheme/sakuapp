"""パピヨン（蝶）と ミラー（鏡）"""
from girls import *
import girls, wingart
import numpy as np
from chars import lerp

# ============================================================ パピヨン
PS = dict(key='papillon', suit=rgb('26253c'), arm=rgb('3c3a68'), arm2=rgb('1d1c33'), rim=rgb('43c8bc'), pad=rgb('e0ac4a'), h0=rgb('b9b8f6'), h1=rgb('8582d2'), fur=(rgb('fffaf0'), rgb('d9d2cc')), evo=False)
PE = dict(key='papillon2', suit=rgb('5a5668'), arm=rgb('f6f1ea'), arm2=rgb('c4bfd0'), rim=rgb('e2b24c'), pad=rgb('e2b24c'), h0=rgb('faf6ff'), h1=rgb('cfc4e2'), fur=(rgb('fffdf6'), rgb('e6dccb')), evo=True)


def bwing(K, part, sh, pal, M, k=1.0, bend=.18, n=44, m=7, th=.035):
    """羽 1まい（つけねが 原点。XY の 面に つくって M で おく）"""
    A = wingart.SHAPES[sh][0]; a0, a1 = A[0][0], A[-1][0]; bm = bmesh.new(); c = bm.verts.new((0, 0, 0)); R = []; X0, X1, Y0, Y1 = wingart.X0, wingart.X1, wingart.Y0, wingart.Y1
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n; r = float(wingart.R(sh, a)); R.append([bm.verts.new((math.cos(D(a)) * r * j / m, math.sin(D(a)) * r * j / m, 0)) for j in range(1, m + 1)])
    for a, b in zip(R, R[1:]):
        bm.faces.new((c, a[0], b[0]))
        for j in range(m - 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    col = lambda p, nn: ((p.x - X0) / (X1 - X0), (p.y - Y0) / (Y1 - Y0), 1); o = K.add(part, bm, col, f'wing:{sh}_{pal}'); q = o.modifiers.new('s', 'SOLIDIFY'); q.thickness = th; q.offset = 0; K.apply(o); K.paint(o, col)
    for v in o.data.vertices: d = math.hypot(v.co.x, v.co.y) / 2; v.co.z += bend * (d * d - d) * 1.6
    o.data.transform(M @ Matrix.Diagonal((k, k, 1, 1))); return o


def furcollar(K, C, y=.93, r=.27, rz=.25, s=1):
    N = 15
    for ring, (dy, dr, q) in enumerate(((0, 0, .1), (.06, -.06, .085))):
        for i in range(N):
            a = math.tau * (i + ring * .5) / N; u = V((math.cos(a), 0, math.sin(a))); b = V((u.x * (r + dr), y + dy - (.05 if u.z < -.5 else 0), u.z * (rz + dr) - .01)); K.ball('Fur', b, (q * s, q * s * .9, q * s), lambda c, n: lerp(C['fur'][1], C['fur'][0], n.y * .5 + .7), 'clean', u=10, v=8); K.horn('Fur', b, b + u * .15 * s + V((0, -.08 * s, 0)), .055 * s, lambda c, n: lerp(C['fur'][1], C['fur'][0], n.y * .5 + .7), 'clean', n=3, seg=6)
    K.fuse('Fur', 1500, .022, 1); K.objs[CHEST].append(K.objs.pop('Fur')[0])


def minifly(K, part, M, pal, k=.16):
    """かざりの ちょう"""
    for s in (1, -1): F = Matrix.Diagonal((s, 1, 1, 1)); bwing(K, part, 'U', pal, M @ F @ T4(0, 0, 0, 0, 18), k, 0, 18, 3, .12); bwing(K, part, 'L', pal, M @ F @ T4(0, 0, 0, 0, 10), k, 0, 18, 3, .12)
    K.tube(part, [M @ V((0, .5 * k, 0)), M @ V((0, 0, 0)), M @ V((0, -.7 * k, 0))], [.02 * k / .16, .034 * k / .16, .01], (1, 1, 1), 'gold', seg=8)


def antenna(K, C):
    for s in (1, -1):
        if C['evo']:   # 羽の 形の 触角
            Q = smooth([(s * .16, 2.34, -.18), (s * .24, 2.6, -.22), (s * .4, 2.78, -.18), (s * .5, 2.72, -.12)], 5); K.tube(HEAD, Q, .014, C['rim'], 'gold', seg=6)
            for i in range(3, len(Q) - 1): d = (Q[i + 1] - Q[i - 1]).normalized(); u = V((-d.y, d.x, 0)); [K.horn(HEAD, Q[i], Q[i] + u * e * .12 + d * .05, .03, (1, 1, 1), 'clean', n=2, seg=5) for e in (1, -1)]
        else:
            P = [(s * .15, 2.36, -.16), (s * .2, 2.62, -.24), (s * .32, 2.82, -.26)] + [(s * (.42 + math.cos(D(t)) * q), 2.8 + math.sin(D(t)) * q, -.26) for t, q in ((150, .1), (80, .1), (10, .09), (-70, .07), (-150, .045), (-240, .03))]; Q = smooth(P, 4); K.tube(HEAD, Q, [.024 - .01 * i / len(Q) for i in range(len(Q))], rgb('8a72d8'), 'gloss', seg=7)


def p_head(K, C):
    face(K, C['key']); h = hcol(K, C['h0'], C['h1'], rgb('ffe39a') if C['evo'] else None, .5, -.2); cap(K, h)
    backhair(K, h, .02, 11, .25, a0=84, wave=.07, out=.14)
    bangs(K, h, [(-64, 1.46, 1.0, 2), (-46, 1.62, 1.2, 6), (-27, 1.7, 1.3, 12), (-8, 1.72, 1.2, 14), (13, 1.84, 1.1, -14), (31, 1.68, 1.3, -10), (49, 1.6, 1.2, -4), (64, 1.46, 1.0, 0)], .19)
    for s in (1, -1):   # まえに たれる 長い 毛
        strand(K, [E(s * 62, 72, 1.05), E(s * 76, 34, 1.12), (s * .65, 1.55, -.24), (s * .66, 1.15, -.3), (s * .56, .82, -.42), (s * .6, .5, -.44), (s * .5, .2, -.42), (s * .56, .0, -.36)], .17, h, HR, th=.5, m=5, tipk=2.6); strand(K, [E(s * 78, 66, 1.05), (s * .69, 1.7, -.02), (s * .72, 1.2, -.04), (s * .76, .8, .0), (s * .7, .45, .02), (s * .82, .15, .06)], .17, h, HR, th=.5, m=5, tipk=2.6)
    hairdone(K, 8500, .016, smooth=4); antenna(K, C)
    if C['evo']:   # ティアラ
        Q = [E(a, 44, 1.17) for a in range(-52, 53, 8)]; K.tube(HEAD, Q, .024, C['rim'], 'gold', seg=7)
        for a, l in ((0, .24), (-17, .17), (17, .17), (-34, .11), (34, .11)): b = E(a, 44, 1.17); K.horn(HEAD, b, b + V((b.x * .15, l, .02)), .045, rgb('eef2fa'), 'chrome', n=3, seg=7)
        b = E(0, 47, 1.19); K.gem(HEAD, b - V((0, .02, .02)), (0, 1, -.15), .14, .05, 1, neon=True, n=6)
    else: minifly(K, HEAD, T4(.52, 2.02, -.42, -8, -40, -18), 'papillon', .15)


def petalskirt(K, C, a, y=-.66, n=9, L=.62, tilt=30, w=.2, rx=.4, rz=.29):
    """花びらの かたちの 板を 2だん。ふちに 線"""
    G = C['rim']
    for row, (l, dy, off, kk) in enumerate(((L, 0, .5, 1.02), (L * .66, .03, 0, 1.1))):
        for i in range(n):
            q = math.tau * (i + off) / n - math.pi / 2; M = T4(math.cos(q) * rx * kk, y + dy, math.sin(q) * rz * kk) @ Matrix.Rotation(-(q + math.pi / 2), 4, 'Y') @ Matrix.Rotation(D(tilt + row * 5), 4, 'X'); P = [(-w * .55, .04), (w * .55, .04), (w * .92, -l * .45), (w * .5, -l * .82), (0, -l), (-w * .5, -l * .82), (-w * .92, -l * .45)]
            K.slab(HIP, P, .035, a, 'gloss' if C['evo'] else 'metal', M, bevel=.012, seg=1); K.tube(HIP, [M @ V((*z, -.012)) for z in P[1:] + P[:1]], .015, G, 'gold' if C['evo'] else 'gloss', seg=5)
            if row == 1: K.tube(HIP, [M @ V((0, -.02, -.022)), M @ V((.02, -l * .4, -.022)), M @ V((0, -l * .8, -.022))], .009, 1, neon=True, seg=4)


def papillon(K, C=PS):
    evo = C['evo']; G = C['rim']; f = C['suit']; a = lambda c, n: lerp(C['arm2'], C['arm'], n.y * .5 + .65); ed = 'gold' if evo else 'gloss'; g = lambda part, P, w: K.tube(part, P, w, G, ed, seg=6)
    slim(K, f, arms=f); p_head(K, C); b0 = K.surf(CHEST, 0)
    A = [(-.62, .34, .245, 0, 0), (-.36, .325, .24, 0, 0), (-.12, .36, .27, 0, -.015), (.12, .43, .345, 0, -.04), (.33, .475, .39, 0, -.055), (.54, .495, .335, 0, -.03), (.74, .48, .25), (.86, .36, .205)]; plate(K, CHEST, A, a, None); b = K.surf(CHEST)
    for x in (1, -1):
        for P, w in (([(x * .04, .16, -.5), (x * .2, .08, -.5), (x * .36, .2, -.5), (x * .42, .42, -.4)], .014), ([(x * .03, -.02, -.5), (x * .16, -.16, -.5), (x * .3, -.1, -.4), (x * .4, .02, -.1)], .013), ([(x * .02, -.3, -.5), (x * .15, -.42, -.5), (x * .3, -.36, -.3)], .012), ([(x * .1, -.16, -.5), (x * .12, -.42, -.5), (x * .08, -.62, -.5)], .012), ([(x * .16, .42, -.5), (x * .3, .56, -.5), (x * .22, .76, -.4)], .012)): K.vein(CHEST, P, w, 1 if not evo else G, neon=not evo, kind='gold', bvh=b, lift=.006)
    K.slab(CHEST, [(0, .1), (.07, 0), (0, -.14), (-.07, 0)], .06, 1, 'metal', T4(0, .14, -.41), bevel=0, neon=True); g(CHEST, [(0, .27, -.41), (.09, .14, -.42), (0, -.04, -.38), (-.09, .14, -.42), (0, .27, -.41)], .016)
    furcollar(K, C, .9, .27, .235)
    # 肩：金の ふちの まるい 板 3まい
    for i, (dx, y, r) in enumerate(((0, .84, .235), (.045, .7, .22), (.07, .57, .2))):
        M = (0, 0, -22 - i * 4); K.ball(UA, (AX + dx, y, 0), (r, .13, r * 1.06), a, 'gloss', rot=M, u=26, v=14); K.ring(UA, (AX + dx, y - .02, 0), r * .985, .017, C['pad'], 'gold', rot=M, seg=30, rs=6)
    plate(K, LA, [(-.76, .1, .11, AX, 0), (-.5, .12, .13, AX, 0), (-.26, .145, .155, AX, 0), (-.06, .16, .17, AX, 0)], a, C['pad'], .014); K.horn(LA, (AX + .1, -.14, .06), (AX + .24, .14, .16), .07, a, 'gloss', n=4, seg=8)
    K.vein(LA, [(AX + .15, -.15, -.1), (AX + .15, -.35, .04), (AX + .13, -.5, -.06), (AX + .1, -.7, 0)], .01, 1); K.vein(UA, [(AX + .15, .45, 0), (AX + .14, .3, -.06), (AX + .12, .1, .02)], .01, 1)
    # 腰
    plate(K, HIP, [(-.76, .43, .31, 0, 0), (-.6, .37, .265, 0, 0)], a, G, .017, seg=30); petalskirt(K, C, a)
    Q = T4(0, -.7, -.35, 12); dk = lambda c, n: lerp(C['arm2'], C['arm'], .62); P = [(-.13, .1), (.13, .1), (.15, -.2), (0, -.56), (-.15, -.2)]; K.slab(HIP, P, .05, dk if not evo else a, 'metal' if not evo else 'gloss', Q, bevel=.015); g(HIP, [Q @ V((*z, -.02)) for z in P + P[:1]], .016); K.tube(HIP, [Q @ V((0, .05, -.03)), Q @ V((.03, -.16, -.03)), Q @ V((0, -.42, -.03))], .01, 1, neon=True, seg=4)
    for x in (1, -1): bwing(K, HIP, 'T', C['key'], T4(x * .16, -.62, .3, -24, x * 14, x * 6) @ Matrix.Diagonal((x, 1, 1, 1)), .82, .1, 16, 6)
    # あし
    K.slab(LL, [(-.1, .13), (0, .22), (.1, .13), (.12, -.03), (0, -.2), (-.12, -.03)], .1, a, 'gloss', T4(.5, -1.85, -.14, -4), bevel=.035); g(LL, [T4(.5, -1.85, -.2, -4) @ V((*z, 0)) for z in ((-.1, .13), (0, .22), (.1, .13), (.12, -.03), (0, -.2), (-.12, -.03), (-.1, .13))], .012)
    plate(K, LL, [(-2.78, .108, .125, .5, .02), (-2.52, .135, .155, .5, .03), (-2.2, .178, .2, .5, .035)], a, G, .015); K.vein(LL, [(.5, -2.1, -.3), (.56, -2.3, -.3), (.47, -2.5, -.3), (.5, -2.75, -.3)], .01, 1)
    plate(K, UL, [(-1.72, .162, .178, LX, 0), (-1.5, .2, .22, LX, 0), (-1.3, .238, .262, LX, 0)], a, G, .013); K.vein(UL, [(.5, -1.3, -.4), (.58, -1.45, -.4), (.48, -1.6, -.4), (.52, -1.72, -.4)], .01, 1); heel(K, a, C['pad'] if evo else rgb('5a56a0'), tk='gold' if evo else 'gloss')
    # 羽（はばたく）
    H = T4(.1, .45, .36, 0, -16, 4); bwing(K, WING, 'U', C['key'], H, 1.3); bwing(K, WING, 'L', C['key'], H @ T4(0, -.12, .05, 0, -4, 4), 1.16)


# ============================================================ ミラー
MS = dict(key='mirror', suit=rgb('17181d'), ch=rgb('f4f8ff'), rim=rgb('8d99aa'), sh=rgb('dfe9f6'), evo=False)
ME = dict(key='mirror2', suit=rgb('101015'), ch=rgb('4e4e5a'), rim=rgb('e8b445'), sh=rgb('7a7a98'), evo=True)


def shard(K, part, M, l, w, col, rim=None, th=.035):
    """鏡の かけら：細長い ひしがた"""
    P = [(0, l), (w, l * .55), (w * .82, -.0), (-w * .1, -l * .12), (-w * .82, .06 * l), (-w, l * .7)]; K.slab(part, P, th, col, 'chrome', M, bevel=.012, seg=1)
    if rim: K.tube(part, [M @ V((*q, 0)) for q in P + P[:1]], .011, rim, 'gold', seg=5)


def along(p, d, up=V((0, 0, 1)), roll=0):
    d = V(d).normalized(); x = d.cross(V(up)).normalized(); z = x.cross(d); return Matrix.Translation(V(p)) @ Matrix((x, d, z)).transposed().to_4x4() @ Matrix.Rotation(D(roll), 4, 'Y')


def front(K, o, col):
    if sum(p.normal.z for p in o.data.polygons) > 0: o.data.flip_normals()
    K.paint(o, col)


def decal(K, b, P, lift=.006, sub=4):
    """面に はりつく 光る 形"""
    c = V((sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P), 0)); Q = []
    for i in range(len(P)):
        for j in range(sub): Q.append(V((*P[i], 0)).lerp(V((*P[(i + 1) % len(P)], 0)), j / sub))
    bm = bmesh.new(); pr = lambda q: bm.verts.new(rayz(b, q.x, q.y)[0] - V((0, 0, lift))); C0 = pr(c); R = [[pr(c.lerp(q, t)) for q in Q] for t in (.35, .7, 1)]; n = len(Q)
    for i in range(n):
        bm.faces.new((C0, R[0][i], R[0][(i + 1) % n]))
        for a, e in zip(R, R[1:]): bm.faces.new((a[i], e[i], e[(i + 1) % n], a[(i + 1) % n]))
    o = K.add(HEAD, bm, 1, neon=True)
    if sum(p.normal.z for p in o.data.polygons) > 0: o.data.flip_normals()
    return o


def rayz(b, x, y):
    h = b.ray_cast(V((x, y, -4)), V((0, 0, 1))); return h if h[0] is not None else b.find_nearest(V((x, y, -.5)))


def panel(K, part, b, P, col, kind, lift=.02, th=.035, trim=None, tk='gold', w=.012, sub=6):
    """正面から 見た 多角形 P を 体の まるみに はりつけた 板"""
    c = V((sum(q[0] for q in P) / len(P), sum(q[1] for q in P) / len(P))); Q = [V(P[i]).lerp(V(P[(i + 1) % len(P)]), t / sub) for i in range(len(P)) for t in range(sub)]; at = lambda q, l: rayz(b, q.x, q.y)[0] - V((0, 0, l)); n = len(Q); bm = bmesh.new()
    F = [bm.verts.new(at(c, lift + th))]; R = [[bm.verts.new(at(c.lerp(q, t), lift + th)) for q in Q] for t in (.25, .5, .75, .94)] + [[bm.verts.new(at(q, lift + th * .55)) for q in Q], [bm.verts.new(at(q, -.02)) for q in Q]]
    for i in range(n):
        k = (i + 1) % n; bm.faces.new((F[0], R[0][i], R[0][k])); [bm.faces.new((A[i], B[i], B[k], A[k])) for A, B in zip(R, R[1:])]
    K.add(part, bm, col, kind)
    if trim: K.tube(part, [at(q, lift + th * .6) for q in Q + Q[:1]], w, trim, tk, seg=5)


def mi_head(K, C):
    ch, G = C['ch'], C['rim']
    K.loft(HEAD, [(1.02, .07, .08, 0, -.14), (1.045, .2, .2, 0, -.11), (1.11, .34, .35, 0, -.07), (1.23, .46, .47, 0, -.03), (1.42, .545, .53, 0, 0, 2.15), (1.68, .575, .555, 0, 0, 2.15), (1.95, .55, .54), (2.2, .41, .42), (2.34, .1, .11)], ch, 'chromef', seg=48, sub=6); b = K.surf(HEAD); K.loft(HEAD, [(.84, .14, .15), (1.0, .13, .14), (1.2, .14, .15, 0, .04)], C['suit'], 'gloss', seg=16)
    for s in (1, -1):   # 大きな 光る 目（たれ目・まるい）
        def ey(k): return [(s * (.262 + .148 * k * math.cos(t)), 1.5 + .125 * k * math.sin(t) * (1 if math.sin(t) > 0 else .86) + .022 * math.cos(t)) for t in [math.tau * i / 18 for i in range(18)]]
        P3 = lambda e, z: [rayz(b, *q)[0] - V((0, 0, z)) for q in e]; bm = bmesh.new(); A, B = [bm.verts.new(q) for q in P3(ey(1.3), .004)], [bm.verts.new(q) for q in P3(ey(.5), .004)]
        for i in range(18): j = (i + 1) % 18; bm.faces.new((A[i], A[j], B[j], B[i]))
        bm.faces.new(B); o = K.add(HEAD, bm, rgb('20283a') if not C['evo'] else rgb('050508'), 'flame'); front(K, o, rgb('20283a') if not C['evo'] else rgb('050508')); decal(K, b, ey(1), .012, 2)
        K.tube(HEAD, [(s * .5, 1.55, .04), (s * .63, 1.55, .04)], [.14, .125], ch, 'chrome', seg=22); K.ring(HEAD, (s * .63, 1.55, .04), .1, .022, G, 'gold' if C['evo'] else 'chrome', rot=(0, 0, 90), seg=22, rs=6)
    if C['evo']:   # 黒ガラスの ボブ と 王冠
        h = lambda c, n: lerp(rgb('15151f'), rgb('4c4c70'), n.y * .4 + .45 + .22 * math.sin(c.x * 20 + c.z * 12)); cap(K, h); backhair(K, h, 1.12, 9, .28, a0=70); bangs(K, h, [(-60, 1.12, 1.2, 0), (-40, 1.74, 1.3, 0), (-20, 1.75, 1.3, 0), (0, 1.75, 1.3, 0), (20, 1.75, 1.3, 0), (40, 1.74, 1.3, 0), (60, 1.12, 1.2, 0)], .19); hairdone(K, 5500, .017, smooth=3)
        N = 16; K.ring(HEAD, (0, 2.42, .02), .3, .03, G, 'gold', seg=30, rs=7)
        for i in range(N // 2): q = math.tau * i / (N // 2) - math.pi / 2; l = .3 if i == 0 else .2; b_ = V((math.cos(q) * .3, 2.42, .02 + math.sin(q) * .3)); K.horn(HEAD, b_, b_ + V((math.cos(q) * .06, l, math.sin(q) * .06)), .055, G, 'gold', n=3, seg=6); K.ball(HEAD, b_ + V((math.cos(q) * .07, l, math.sin(q) * .07)), .026, (1, 1, 1), 'chrome', u=8, v=6)
    else:          # かけらの 髪（絵の とおり）：おでこは 出す。頭の てっぺんと よこから うしろへ ながれて、えりあしで おちる
        r_, cc = (.565, .6, .555), (0, 1.75, .03)
        for row, (el, n, sp, l, w, back, dn) in enumerate(((78, 7, 150, .58, .13, 1.0, .5), (61, 11, 144, .64, .135, .9, .32), (43, 13, 134, .66, .135, .72, .06), (25, 13, 126, .64, .135, .52, -.24), (7, 13, 119, .6, .125, .32, -.58), (-11, 12, 115, .54, .115, .16, -.95), (-27, 10, 108, .44, .1, .06, -1.2))):
            for i in range(n):
                az = 180 + (i / (n - 1) * 2 - 1) * sp; p = E(az, el, 1.0, cc, r_); o = (p - V(cc)).normalized(); d = V((o.x * .85, dn, o.z * .35 + back)); t = (i * 7 + row * 3) % 4 / 3
                shard(K, HEAD, along(p + o * .025, d, o, (i % 3 - 1) * 9), l * (.86 + .2 * math.sin(i * 2.3 + row * 1.3) ** 2), w, lambda c, nn, t=t: lerp(rgb('8fa3bd'), (1, 1, 1), t * .75 + .2), rgb('55647c') if row % 2 else None, .03)


def mirror(K, C=MS):
    """絵の とおり：黒い 体に 銀の 鎧（むね・おなか・肩・うで・もも・すね）と かけらの マント"""
    evo = C['evo']; G = C['rim']; f, ch = C['suit'], C['ch']; ek = 'gold' if evo else 'gloss'; tr = G if evo else rgb('3d4656'); slim(K, f); b0 = K.surf(CHEST); mi_head(K, C)
    # 胸当て：なめらかに 1つに つながる
    K.loft('Bust', [(.08, .43, .33, 0, -.03), (.2, .465, .35, 0, -.035), (.4, .505, .35, 0, -.03), (.6, .52, .31), (.76, .5, .255), (.87, .42, .22)], ch, 'chromef', seg=32)
    for x in (1, -1): K.ball('Bust', (x * .195, .36, -.235), (.215, .205, .17), ch, 'chromef', u=24, v=16)
    K.fuse('Bust', 2200, .022, 9); K.objs[CHEST].append(K.objs.pop('Bust')[0]); b = K.surf(CHEST)
    K.tube(CHEST, [(math.cos(D(a)) * .425, .1 - .05 * max(0, math.sin(D(a))) ** 4, -.03 - math.sin(D(a)) * .325) for a in range(0, 361, 10)], .013, tr, ek, seg=6); K.tube(CHEST, [(math.cos(D(a)) * .41, .865, -math.sin(D(a)) * .217) for a in range(0, 361, 10)], .011, tr, ek, seg=6)
    panel(K, CHEST, b0, [(-.235, .06), (0, .0), (.235, .06), (.25, -.16), (.2, -.4), (.24, -.64), (0, -.9), (-.24, -.64), (-.2, -.4), (-.25, -.16)], ch, 'chrome', trim=tr, tk=ek, w=.01)
    for x in (1, -1):
        K.vein(CHEST, [(x * .04, .62, -.5), (x * .2, .54, -.5), (x * .36, .6, -.4)], .008, tr, neon=False, kind=ek, bvh=b, lift=.003); K.vein(CHEST, [(x * .02, -.08, -.5), (x * .13, -.26, -.5), (x * .02, -.46, -.5), (x * .12, -.66, -.5)], .007, tr, neon=False, kind=ek, bvh=b0, lift=.06); K.box(CHEST, (x * .27, .85, -.1), (.12, .07, .2), ch, 'chrome', rot=(20, 0, x * -14), bevel=.03)
    K.slab(CHEST, [(0, .09), (.05, 0), (0, -.09), (-.05, 0)], .05, 1, 'metal', T4(0, .5, -.335, 6), bevel=0, neon=True)
    # かけらの マント：肩の うしろから 羽の ように ひろがる
    for r, (y, n, l, w) in enumerate(((.82, 7, .62, .115), (.6, 8, .7, .125), (.36, 8, .72, .125), (.1, 7, .66, .115))):
        for i in range(n): t = i / (n - 1) * 2 - 1; p = V((t * (.4 - r * .03), y - abs(t) * .05, .22 + r * .05 + .04 * (i % 2))); k = (i * 5 + r) % 4 / 3; shard(K, CHEST, along(p, (t * (1.5 - r * .15), -.12 - r * .3 - (1 - abs(t)) * .35, .55), (0, 0, 1), t * -16), l * (.88 + .22 * abs(t)), w, lambda c, nn, k=k: lerp(rgb('8fa3bd') if not evo else rgb('30304a'), (1, 1, 1) if not evo else rgb('9a9ac8'), k * .75 + .18), G if evo else rgb('55647c') if i % 2 else None, .03)
    # 肩：小さく まるい 2まい
    M = (0, 0, -24); K.ball(UA, (AX - .005, .82, 0), (.2, .145, .215), ch, 'chrome', rot=M, u=30, v=20); K.ring(UA, (AX, .775, 0), .197, .012, tr, ek, rot=M, seg=30, rs=6); K.ball(UA, (AX + .025, .69, 0), (.178, .12, .19), ch, 'chrome', rot=M, u=30, v=18)
    for y in (.1, .04, -.02): K.ring(UA, (AX, y, 0), .112, .012, rgb('3a4050') if not evo else G, 'gloss' if not evo else 'gold', seg=20, rs=5)
    plate(K, LA, [(-.76, .088, .098, AX, 0), (-.5, .115, .125, AX, 0), (-.26, .145, .155, AX, 0), (-.1, .148, .158, AX, 0)], ch, tr, .01, kind='chrome')
    # 腰：黒。よこに 銀の おび
    for x in (1, -1): panel_ = [(-.05, .1), (.1, .13), (.12, -.0), (.02, -.12), (-.06, -.05)]; K.slab(HIP, panel_, .05, ch, 'chrome', T4(x * .4, -.74, -.12, 0, -66 * x) @ Matrix.Diagonal((x, 1, 1, 1)) @ T4(0, 0, 0, 14), bevel=.02)
    # もも・ひざ・すね
    plate(K, UL, [(-1.7, .162, .178, LX, 0), (-1.48, .205, .225, LX, -.005), (-1.25, .252, .276, LX, -.005), (-1.08, .264, .289, LX, 0), (-.95, .244, .268, LX, 0)], ch, None, kind='chrome', arc=(-62, 168), th=.018)
    K.ring(LL, (.5, -1.86, 0), .155, .014, rgb('3a4050') if not evo else G, 'gloss' if not evo else 'gold', seg=22, rs=5); K.slab(LL, [(-.075, .1), (0, .19), (.075, .1), (.095, -.03), (0, -.17), (-.095, -.03)], .09, ch, 'chrome', T4(.5, -1.85, -.135, -5), bevel=.035)
    plate(K, LL, [(-2.74, .098, .112, .5, .02), (-2.5, .13, .148, .5, .032), (-2.22, .172, .196, .5, .035), (-2.02, .17, .19, .5, .03)], ch, tr, .01, kind='chrome'); K.ring(LL, (.5, -2.78, .02), .1, .016, rgb('3a4050') if not evo else G, 'gloss' if not evo else 'gold', seg=20, rs=5); heel(K, ch, G if evo else rgb('6d7a8e'), 'chrome', s=.86, tk='gold' if evo else 'chrome')


# ============================================================ 手に もつ 武器・わざの 部品（まんなかが 原点。武器は にぎる ところが 原点で 先は +Y）
def _mic(K, P, col, grip, neon=True, k=1):
    dk = lambda c, n: tuple(v * .35 for v in col); K.tube(P, [(0, -1.55, 0), (0, 1.0, 0)], .042, col, 'gold', seg=14); K.tube(P, [(0, -.42, 0), (0, .42, 0)], .055, grip, 'suit', seg=14)
    for i in range(9): K.ring(P, (0, -.4 + i * .1, 0), .055, .01, lerp(grip, (1, 1, 1), .15), 'gloss', seg=14, rs=5)
    for y in (-.45, .45, .98): K.ring(P, (0, y, 0), .055, .026, col, 'gold', seg=20, rs=7)
    K.horn(P, (0, -1.5, 0), (0, -1.95, 0), .085, col, 'gold', n=4, seg=10); K.ring(P, (0, -1.52, 0), .07, .025, col, 'gold', seg=18, rs=7)


def spear(K, P='Spear'):
    """マイクスタンドの 槍：昔の マイク ＋ 穂先"""
    G = rgb('e4ab42'); _mic(K, P, G, rgb('2a2527')); K.loft(P, [(.98, .05, .05), (1.06, .13, .13), (1.14, .15, .15), (1.18, .1, .1)], G, 'gold', seg=22)
    K.loft(P, [(1.16, .1, .1), (1.22, .2, .17), (1.4, .235, .2), (1.68, .235, .2), (1.86, .19, .165), (1.93, .1, .1)], lerp(G, (0, 0, 0), .3), 'gold', seg=28, sub=4)
    for i in range(7): K.ring(P, (0, 1.27 + i * .085, 0), .218 if i not in (0, 6) else .205, .017, G, 'gold', seg=28, rs=6)
    for a in range(0, 360, 60): c, z = math.cos(D(a)), math.sin(D(a)); K.tube(P, [(c * .2, 1.22, z * .175), (c * .243, 1.45, z * .21), (c * .243, 1.66, z * .21), (c * .19, 1.88, z * .165)], .016, G, 'gold', seg=6)
    K.box(P, (0, 1.54, 0), (.5, .07, .43), G, 'gold', bevel=.03)
    for x in (1, -1): K.tube(P, smooth([(x * .05, 1.04, 0), (x * .3, 1.1, 0), (x * .33, 1.4, 0), (x * .33, 1.56, 0)], 4), .026, G, 'gold', seg=8); K.ball(P, (x * .33, 1.54, 0), .05, G, 'gold')
    K.slab(P, [(-.2, 0), (-.08, .1), (0, .06), (.08, .1), (.2, 0), (.1, .32), (0, .78), (-.1, .32)], .085, lerp(G, (1, 1, 1), .25), 'gold', T4(0, 1.9, 0), bevel=.035)
    for y in (1.02,): K.tube(P, [(0, y - .04, 0), (0, y + .02, 0)], .1, 1, neon=True, seg=18)


def spearg(K):
    """ギターの 槍（進化）"""
    P, G, RD_, BK_ = 'SpearG', rgb('f0b648'), rgb('b81e28'), rgb('19171c'); _mic(K, P, G, BK_); O = [(-.12, 1.0), (-.36, .92), (-.3, 1.14), (-.42, 1.3), (-.34, 1.5), (-.2, 1.46), (-.3, 1.72), (-.12, 1.66), (0, 1.74), (.12, 1.66), (.3, 1.72), (.2, 1.46), (.34, 1.5), (.42, 1.3), (.3, 1.14), (.36, .92), (.12, 1.0)]
    K.slab(P, O, .16, BK_, 'gloss', bevel=.03); K.slab(P, [(x * .84, 1.32 + (y - 1.32) * .84) for x, y in O], .2, RD_, 'gloss', bevel=.03); K.tube(P, [(x, y, 0) for x, y in O + O[:1]], .02, G, 'gold', seg=6)
    for z in (1, -1):
        for y in (1.16, 1.42): K.box(P, (0, y, z * .115), (.26, .07, .05), G, 'gold', bevel=.015)
        for i in range(5): K.tube(P, [((i - 2) * .034, 1.02, z * .13), ((i - 2) * .034, 1.7, z * .13)], .006, (1, 1, 1), 'chrome', seg=4)
        K.ring(P, (.17, 1.28, z * .11), .035, .02, G, 'gold', rot=(90, 0, 0), seg=12, rs=6)
    K.slab(P, [(-.24, -.04), (-.08, .1), (0, .06), (.08, .1), (.24, -.04), (.13, .34), (0, .86), (-.13, .34)], .1, lerp(G, (1, 1, 1), .25), 'gold', T4(0, 1.7, 0), bevel=.04); K.tube(P, [(0, .96, 0), (0, 1.02, 0)], .1, 1, neon=True, seg=18)


def rapier(K, P, evo):
    S_, G, pal = (rgb('f2f6ff'), rgb('f0b648'), 'papillon2') if evo else (rgb('dfe6f0'), rgb('a4acc0'), 'papillon'); K.slab(P, [(-.055, .2), (.055, .2), (.05, 1.7), (0, 2.12), (-.05, 1.7)], .045, S_, 'chrome', bevel=.02); K.slab(P, [(-.012, .24), (.012, .24), (.008, 1.75), (-.008, 1.75)], .055, 1, bevel=0, neon=True)
    K.tube(P, [(0, -.26, 0), (0, .16, 0)], .045, rgb('2c2742') if not evo else rgb('5a5668'), 'gloss', seg=14); K.ball(P, (0, -.31, 0), .075, G, 'gold'); K.ring(P, (0, .17, 0), .075, .028, G, 'gold', seg=20, rs=7)
    for i in range(6): K.ring(P, (0, -.22 + i * .065, 0), .046, .01, G, 'gold', seg=14, rs=5)
    for s in (1, -1): F = Matrix.Diagonal((s, 1, 1, 1)); M = T4(0, .2, 0) @ F @ T4(.03, 0, 0, 0, 20); bwing(K, P, 'U', pal, M, .22, 0, 22, 3, .16); bwing(K, P, 'L', pal, M, .2, 0, 22, 3, .16)
    K.tube(P, smooth([(.07, .16, 0), (.24, .04, 0), (.22, -.2, 0), (.05, -.3, 0)], 5), .02, G, 'gold', seg=8)


def dagger(K, P, evo):
    G = rgb('f0b648') if evo else rgb('b8c4d4'); a, b = (rgb('ffb020'), rgb('fff0a0')) if evo else (rgb('5cc0ec'), rgb('f4feff')); g = lambda c, n: lerp(a, b, (c.y - .3) * .45 + n.x * .35 + .4)
    K.slab(P, [(-.13, .2), (.13, .2), (.15, .75), (.02, 1.62), (-.02, 1.62), (-.15, .75)], .11, g, 'crystal', bevel=.05, seg=1); K.slab(P, [(0, .26), (.035, .7), (0, 1.35), (-.035, .7)], .125, 1, bevel=0, neon=True)
    K.tube(P, [(0, -.3, 0), (0, .12, 0)], .05, rgb('17181d'), 'gloss', seg=14); K.gem(P, (0, -.28, 0), (0, -1, 0), .2, .07, G, 'chrome', n=6)
    for s in (1, -1): K.horn(P, (s * .04, .16, 0), (s * .32, .3, 0), .075, G, 'gold' if evo else 'chrome', bend=(0, -.06, 0), n=6, seg=8); K.horn(P, (s * .2, .16, 0), (s * .25, .0, 0), .035, G, 'gold' if evo else 'chrome', n=3, seg=6)
    K.gem(P, (0, .1, 0), (0, 1, 0), .16, .085, 1, neon=True, n=6)


def shield(K, P, evo):
    """ふちに つる草の かざりが ある 丸い 鏡（おもて＝ -Z）"""
    G = rgb('e8b445') if evo else rgb('aeb9c8'); gk = 'gold' if evo else 'chrome'; R_ = .92; M = T4(0, 0, 0)
    K.ring(P, (0, 0, 0), R_, .12, G, gk, rot=(90, 0, 0), seg=60, rs=10, ry=.8); K.ring(P, (0, 0, -.05), R_ * .87, .035, lerp(G, (1, 1, 1), .35), gk, rot=(90, 0, 0), seg=56, rs=7); K.ring(P, (0, 0, -.05), R_ * 1.09, .03, lerp(G, (1, 1, 1), .35), gk, rot=(90, 0, 0), seg=60, rs=7)
    def gl(c, n):
        d = c.x * .7 + c.y; sm = lambda m, w: max(0, min(1, (w - abs(d - m)) / .09)); st = max(sm(.3, .2), sm(-.12, .09) * .8, sm(-.62, .13) * .6); r = math.hypot(c.x, c.y) / R_
        base = lerp(rgb('e8f7ff'), rgb('8cc4e4'), r) if not evo else lerp(rgb('3c3c58'), rgb('101018'), r); return lerp(base, (1, 1, 1) if not evo else rgb('8a8ab4'), .7 * st)
    N, RR = 72, 14; bm = bmesh.new(); c = bm.verts.new((0, 0, -.11)); L_ = [[bm.verts.new((math.cos(math.tau * i / N) * R_ * .88 * j / RR, math.sin(math.tau * i / N) * R_ * .88 * j / RR, -.11 + .07 * (j / RR) ** 2)) for i in range(N)] for j in range(1, RR + 1)]
    for i in range(N):
        bm.faces.new((c, L_[0][i], L_[0][(i + 1) % N]))
        for A_, B_ in zip(L_, L_[1:]): bm.faces.new((A_[i], B_[i], B_[(i + 1) % N], A_[(i + 1) % N]))
    o = K.add(P, bm, gl, 'flame'); front(K, o, gl); K.tube(P, [(0, 0, .02), (0, 0, .09)], R_ * .92, lerp(G, (0, 0, 0), .55), 'metal', seg=40)
    for i in range(12):
        a = math.tau * i / 12; u, w = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0)); p = u * R_; K.tube(P, smooth([p - w * .17 + u * .03 + V((0, 0, -.1)), p - w * .05 - u * .05 + V((0, 0, -.13)), p + w * .08 + u * .04 + V((0, 0, -.13)), p + w * .15 - u * .02 + V((0, 0, -.11)), p + w * .09 - u * .05 + V((0, 0, -.12))], 3), .016, lerp(G, (1, 1, 1), .4), gk, seg=5)
    for a in (0, 90, 180, 270): u = V((math.cos(D(a)), math.sin(D(a)), 0)); K.slab(P, [(-.1, 0), (0, -.09), (.1, 0), (0, .17)], .08, G, gk, along(u * R_ * 1.1, u, (0, 0, 1)), bevel=.025)
    if evo:   # 金の ひび
        rnd = K.rnd
        for k in range(9):
            a = math.tau * k / 9 + .2; P_ = [V((.12, -.1, -.13))]; q = V((.12, -.1, 0))
            for j in range(4): q = q + V((math.cos(a + (rnd.random() - .5) * .8), math.sin(a + (rnd.random() - .5) * .8), 0)) * .2; q = q if q.length < R_ * .84 else q.normalized() * R_ * .84; P_.append(V((q.x, q.y, -.125 + .06 * (q.length / R_) ** 2)))
            K.tube(P, P_, [.02, .017, .014, .01, .005], 1, neon=True, seg=4)
    K.tube(P, [(0, -.26, .16), (0, .26, .16)], .04, rgb('17181d'), 'gloss', seg=8); [K.tube(P, [(0, y, .06), (0, y, .16)], .035, rgb('17181d'), 'gloss', seg=8) for y in (.26, -.26)]


def bigspeaker(K, P, evo):
    G = rgb('e4ab42'); spk(K, P, T4(0, 0, 0), 1.0, neon=True, rim=G, d=.3, cone=rgb('8a1a20') if evo else rgb('4a3c2c')); K.ring(P, (0, 0, .05), 1.12, .1, rgb('19171c'), 'gloss', rot=(90, 0, 0), seg=44, rs=8)
    for i in range(6): a = D(60 * i + 30); spk(K, P, T4(math.cos(a) * 1.42, math.sin(a) * 1.42, .05), .26, rim=G, d=.16)


def note(K, P):
    for x, y in ((-.3, -.45), (.38, -.3)): K.ball(P, (x, y, 0), (.21, .15, .11), 1, rot=(0, 0, 24), neon=True); K.box(P, (x + .17, y + .42, 0), (.06, .85, .07), 1, neon=True, bevel=0)
    K.slab(P, [(-.17, .32), (.58, .47), (.58, .64), (-.17, .49)], .08, 1, bevel=0, neon=True)


def melodyfx(K):
    spear(K); spearg(K); bigspeaker(K, 'Speaker', False); bigspeaker(K, 'SpeakerG', True); note(K, 'Note')


def papillonfx(K):
    rapier(K, 'Rapier', False); rapier(K, 'RapierG', True)
    for P, pal in (('Fly', 'papillon'), ('FlyG', 'papillon2')): minifly(K, P, T4(0, 0, 0), pal, .5)
    for P, pal in (('WingU', 'papillon'), ('WingUG', 'papillon2')): bwing(K, P, 'U', pal, T4(0, 0, 0), 1, .1); bwing(K, P, 'L', pal, T4(0, -.1, .03), .95, .1)


def mirrorfx(K):
    dagger(K, 'Dagger', False); dagger(K, 'DaggerG', True); shield(K, 'Shield', False); shield(K, 'ShieldG', True)
    for P, c, g in (('Shard', rgb('dfeefc'), None), ('ShardG', rgb('6a6a90'), rgb('e8b445'))): shard(K, P, T4(0, -.45, 0), 1.0, .3, c, g, .07)


def icefx(K):
    """アイスの 氷の 槍：でこぼこの 柄・石づきの とげ・トゲの ある 大きな 穂先・光る ひび"""
    P = 'Spear'; R_ = random.Random(6); c0, c1, c2 = rgb('83cbe2'), rgb('c6edf7'), rgb('ffffff'); ic = lambda p, n: lerp(lerp(c0, c1, min(1, max(0, .5 + n.x * .7 + n.z * .25))), c2, max(0, n.x * .5 + n.y * .5 - .15) + (.35 if abs(n.z) > .93 else 0))
    # 柄：6角の 氷の ぼう（ところどころ ふくらむ）
    Y = [(-2.75, .004), (-2.3, .1), (-2.12, .135), (-2.02, .075), (-1.7, .085), (-1.56, .11), (-1.4, .072), (-1.0, .066), (-.8, .088), (-.55, .06), (0, .058), (.45, .06), (.62, .085), (.8, .066), (1.0, .08), (1.12, .09)]
    bm = bmesh.new(); L = []
    for y, r in Y:
        L.append([bm.verts.new((math.cos(D(a)) * r * R_.uniform(.88, 1.14), y + (R_.uniform(-.05, .05) if r > .07 else 0), math.sin(D(a)) * r * R_.uniform(.88, 1.14))) for a in range(0, 360, 60)])
    for a, b in zip(L, L[1:]):
        for j in range(6): bm.faces.new((a[j], b[j], b[(j + 1) % 6], a[(j + 1) % 6]))
    K.add(P, bm, ic, 'crystal', flat=True)
    # 穂先：左右の ふち（y, はば）
    A = [(1.0, .08), (1.12, .12), (1.02, .27), (1.24, .13), (1.42, .12), (1.56, .19), (1.44, .52), (1.68, .27), (1.95, .4), (1.86, .23), (2.12, .29), (2.5, .22), (3.25, .0)]
    B = [(1.0, .08), (1.1, .1), (.98, .24), (1.2, .14), (1.36, .11), (1.5, .17), (1.36, .5), (1.62, .24), (1.84, .37), (1.8, .22), (2.05, .3), (2.44, .23), (3.25, .0)]; C = [(1.0, .06), (1.1, .08), (1.14, .09), (1.24, .09), (1.42, .1), (1.54, .12), (1.6, .13), (1.7, .13), (1.8, .125), (1.9, .12), (2.1, .115), (2.48, .08), (3.25, .0)]
    bm = bmesh.new(); L = [[bm.verts.new(q) for q in ((a[1], a[0], 0), (.02, c[0], c[1]), (-b[1], b[0], 0), (-.02, c[0], -c[1]))] for a, b, c in zip(A, B, C)]
    for a, b in zip(L, L[1:]):
        for j in range(4): bm.faces.new((a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); K.add(P, bm, ic, 'crystal', flat=True)
    # 光る ひび（りょうめん）
    for z in (1, -1):
        h = lambda x, y: (x, y, z * (max(0, float(np.interp(y, [c[0] for c in C], [c[1] for c in C])) * (1 - abs(x) / max(.05, float(np.interp(y, [1.0, 1.5, 2.1, 2.5, 3.25], [.09, .2, .3, .23, .01]))))) + .006))
        for q in ([(.0, 1.3), (.05, 1.5), (-.03, 1.68), (.06, 1.88), (.0, 2.1), (.05, 2.35), (.0, 2.7)], [(-.03, 1.68), (-.12, 1.8), (-.15, 1.98)], [(.06, 1.88), (.15, 1.98), (.17, 2.15)], [(.0, 2.1), (-.1, 2.22), (-.12, 2.38)]): K.tube(P, [h(*p) for p in q], [.012] + [.016] * (len(q) - 2) + [.003], 1, neon=True, seg=4)
    for y in (-1.56, .62, -.8): K.tube(P, [(.07, y - .16, .045), (.09, y, .05), (.05, y + .14, .06)], [.003, .012, .003], 1, neon=True, seg=4)


GIRLS2 = {'icefx': (icefx, '6fe6ff'), 'melodyfx': (melodyfx, '74f0ff'), 'papillonfx': (papillonfx, 'd8ff5a'), 'mirrorfx': (mirrorfx, '8fe6ff'), 'papillon': (big(papillon), 'b88cff'), 'papillon2': (big(lambda K: papillon(K, PE)), '6ff0e6'), 'mirror': (big(mirror, 1.1, .5), '8fe6ff'), 'mirror2': (big(lambda K: mirror(K, ME), 1.1, .5), 'ffd84a')}
