"""初期キャラの 作り直し（第2世代）。選択画面の 絵 art/ch_*.png に よせる。
 * 質感は 'bark'（インクの ひび・木目）を build.py に 足した
 * 手と 足は ふだんの 装備（g_）と 変身後で おなじ 大きさ"""
from chars import *
D_ = math.radians
W0, W1, W2 = rgb('4a3524'), rgb('8a6a45'), rgb('b08a5a')          # 木（かげ・ふつう・ひかり）
V0, V1 = rgb('39492a'), rgb('6d8240')                              # ツル
L0, L1, LR = rgb('121c18'), rgb('3a5240'), rgb('8a3350')           # くろっぽい 葉・ふちの 赤
P0, P1 = rgb('b0087e'), rgb('ff3fce')                              # 花
GLOW = rgb('6dff3c')


def bk(c, n): return lerp(W0, W2, .55 + n.y * .28 - n.z * .12 + .16 * math.sin(c.x * 11 + c.z * 9))
def vn(c, n): return lerp(V0, V1, .5 + n.y * .45)


def leaf2(K, part, at, d, ln, w, c0=L0, c1=L1, tip=LR, curl=.25, roll=0, side=None, kind='leaf'):
    """そった 葉：まんなかに すじ、ふちは うすい"""
    a, d = V(at), V(d).normalized(); x = d.cross(V(side) if side else (V((0, 0, 1)) if abs(d.z) < .85 else V((0, 1, 0)))).normalized(); x = Matrix.Rotation(roll, 3, d) @ x; z = x.cross(d).normalized(); bm = bmesh.new(); R = []; n = 7
    for i in range(n + 1):
        t = i / n; hw = w * .5 * (math.sin(math.pi * min(1, t * .96 + .04) ** .72)) ** .85 if i < n else 0; p = a + d * ln * (t - curl * .25 * t * t) + z * ln * curl * t * t; hw = max(hw, .006); u = max(.006, .035 * (1 - t))
        R.append([bm.verts.new(q) for q in (p + x * hw - z * hw * .22, p + z * u, p - x * hw - z * hw * .22, p - z * (u + .012))])
    for A, B in zip(R, R[1:]):
        for j in range(4): bm.faces.new((A[j], A[(j + 1) % 4], B[(j + 1) % 4], B[j]))
    bm.faces.new(R[0]); bm.faces.new(R[-1])
    def f(c, n_):
        t = max(0, min(1, (c - a).dot(d) / ln)); e = abs((c - a).dot(x)) / (w * .5); q = lerp(c0, c1, .25 + .5 * e + .35 * (n_.dot(z) > 0)); return lerp(q, tip, max(0, t - .6) * 1.9 * (tip is not None)) if tip else q
    return K.add(part, bm, f, kind)


def twig(K, part, P, r, forks=(), leaves=()):
    """えだ：ふしの ある くだ ＋ わかれた 小えだ（t, 先）＋ 葉（t, むき）"""
    P = [V(p) for p in P]; n = len(P); K.tube(part, P, [r * (1 - .82 * i / (n - 1)) * (1.12 if i % 2 else .92) for i in range(n)], bk, 'bark', seg=6)
    at = lambda t: P[int(t * (n - 1))].lerp(P[min(n - 1, int(t * (n - 1)) + 1)], t * (n - 1) % 1)
    for t, q in forks: b = at(t); q = V(q); m = b.lerp(q, .5) + V((0, .05, 0)); K.tube(part, [b, m, q], [r * .5, r * .34, .008], bk, 'bark', seg=5)
    for t, d, ln in leaves: leaf2(K, part, at(t), d, ln, ln * .42, V0, V1, LR, .3)


def shard(K, part, at, up, out, w, h, th=.12, lean=.0, col=bk, jag=4, seed=0):
    """木の皮の いた：上の はしが ささくれて いる。up = のびる むき、out = おもて"""
    r = __import__('random').Random(seed * 7 + 3); up, o = V(up).normalized(), V(out).normalized(); o = (o - up * o.dot(up)).normalized(); x = up.cross(o).normalized(); M = Matrix.Translation(V(at)) @ Matrix((x, up, o)).transposed().to_4x4() @ Matrix.Rotation(lean, 4, 'X')
    pts = [(-w * .3, -h * .5), (w * .28, -h * .46), (w * .5, -h * .12), (w * .46, h * .18)]
    for i in range(jag): u = .46 - .92 * (i + .5) / jag; pts += [(w * (u + .1), h * (.3 + .2 * r.random())), (w * u, h * (.16 + .1 * r.random()))] if i else [(w * .36, h * (.42 + .1 * r.random())), (w * .24, h * .22)]
    pts += [(-w * .47, h * .3), (-w * .5, -h * .1)]; return K.slab(part, pts, th, col, 'bark', M, bevel=.03, seg=1)


def splint(K, part, at, d, ln, r=.07, bend=(0, .05, 0)): K.horn(part, at, V(at) + V(d).normalized() * ln, r, bk, 'bark', bend=bend, n=3, seg=5)


def crack(K, part, pts, r=.034, br=(), seed=1, j=.03):
    """光る ひび：ぎざぎざに おれて、とちゅうで 枝わかれ"""
    q = __import__('random').Random(seed); b = K.surf(part)
    def zig(P, r_):
        O = []
        for a, c in zip(P, P[1:]):
            a, c = V(a), V(c); n = max(1, round((c - a).length / .13))
            for i in range(n): O.append(a.lerp(c, i / n) + V([(q.random() - .5) * 2 * j for _ in range(3)]))
        O.append(V(P[-1])); K.vein(part, O, r_ * .62, 1, sub=1, bvh=b, seg=4, kind='skin')
    zig(pts, r)
    for i, e in br: zig([pts[i], *(e if isinstance(e[0], (tuple, list)) else [e])], r * .6)


def vine(K, part, cx, y0, y1, rx, rz, turns, th=.07, ph=0, thorn=True, twin=True, leaves=()):
    """2本よりの 太い ツルと 木の トゲ"""
    n = int(18 * turns) + 6; f = lambda t, o, e: V((cx + math.cos(ph + t * turns * math.tau) * (rx + o), y0 + (y1 - y0) * t + e, math.sin(ph + t * turns * math.tau) * (rz + o)))
    env = lambda i: th * (.4 + .6 * min(1, i / 4, (n - i) / 4)); tw = turns * 9
    for s in ((1, -1) if twin else (0,)): K.tube(part, [f(i / n, th * .55 * s * math.cos(i * tw / n * 2), th * .7 * s * math.sin(i * tw / n * 2)) for i in range(n + 1)], [env(i) * (.8 if twin else 1) for i in range(n + 1)], vn, 'vine', seg=5)
    if thorn:
        for i in range(3, n - 1, 5): p = f(i / n, th * .5, 0); d = V((p.x - cx, .12, p.z)).normalized(); K.horn(part, p, p + d * .2 + V((0, .07, 0)), .05, W2, 'bark', n=2, seg=4)
    for t, l in leaves: p = f(t, th, 0); leaf2(K, part, p, (p.x - cx, .5, p.z), l, l * .45, V0, V1, LR)


def lily(K, part, c, out, s=1):
    """ピンクの 大きな 花：とがった 花びら 6まい・おしべ・黒い 葉"""
    c, o = V(c), V(out).normalized(); u = o.orthogonal().normalized(); w = o.cross(u)
    for i in range(4): a = i * math.tau / 4 + .5; leaf2(K, part, c - o * .05, (u * math.cos(a) + w * math.sin(a)) + o * .12, .56 * s, .27 * s, L0, L1, None, .12, side=o)
    for i in range(6):
        a = i * math.tau / 6; d = u * math.cos(a) + w * math.sin(a); k = 1 if i % 2 else .9; leaf2(K, part, c + d * .03 + o * (.02 if i % 2 else .05), d + o * .5, .5 * s * k, .3 * s, P0, P1, rgb('ff9ae8'), -.5, side=o, kind='clean')
    for i in range(5): a = i * math.tau / 5 + .3; e = c + o * .3 * s + (u * math.cos(a) + w * math.sin(a)) * .1 * s; K.tube(part, [c, e], [.016, .012], rgb('ffe08a'), 'clean', seg=4); K.ball(part, e, .034 * s, rgb('ffc21f'), 'clean', u=6, v=4)


def halo(K):
    """光る ひびの まわりの 木を みどりに そめる"""
    for p, L in K.neon.items():
        Q = [o.matrix_world @ v.co for o in L for v in o.data.vertices]
        if not Q or p not in K.objs: continue
        kd = KDTree(len(Q)); [kd.insert(q, i) for i, q in enumerate(Q)]; kd.balance()
        for o in K.objs[p]:
            if o.get('kind') != 'bark': continue
            me = o.data; a = me.color_attributes['Col'].data; T = {}
            for v in me.vertices: e = kd.find(v.co)[2]; T[v.index] = math.exp(-(e / .07) ** 2) * .5
            for l in me.loops:
                t = T[l.vertex_index]
                if t > .02: a[l.index].color = (*lerp(a[l.index].color[:3], GLOW, t), 1)


def roothand(K, s=1, tris=1300):
    """ふしくれだった 根の 手（ふだんの 装備と 変身後で おなじ 大きさ）"""
    K.box(HAND, (1.5, -.98, 0), (.62 * s, .5, .86 * s), bk, 'bark', bevel=.17)
    for i, z in enumerate((-.34, -.115, .115, .34)):
        z *= s; L = (.92, 1.04, 1.0, .84)[i]; P = [V((1.52, -1.1, z)), V((1.7, -1.32, z * 1.2)), V((1.7, -1.62 * L ** .3, z * 1.42)), V((1.5, -1.98 * L ** .4, z * 1.5))]; K.tube(HAND, P, [.16 * s, .135 * s, .11 * s, .02], bk, 'bark', seg=7); K.ball(HAND, P[1], .155 * s, bk, 'bark', u=8, v=6); K.ball(HAND, P[2], .125 * s, bk, 'bark', u=8, v=6)
    P = [V((1.38, -.95, -.34 * s)), V((1.2, -1.2, -.56 * s)), V((1.16, -1.44, -.6 * s)), V((1.22, -1.68, -.56 * s))]; K.tube(HAND, P, [.17 * s, .14 * s, .11 * s, .02], bk, 'bark', seg=7); K.ball(HAND, P[1], .15 * s, bk, 'bark', u=8, v=6); K.fuse(HAND, tris, .03, 1)


def rootfoot(K, s=1, tris=1100):
    """根の 足：太い 指が 5本、地面を つかむ"""
    K.ball(FOOT, (.5, -2.76, .02), (.42 * s, .24, .46 * s), bk, 'bark')
    for x, z, r in ((-.36, -.66, .16), (-.13, -.8, .17), (.12, -.82, .165), (.36, -.68, .15), (.46, -.3, .12), (-.42, -.1, .1), (.06, .6, .15)):
        x *= s; z *= s; K.tube(FOOT, [(.5 + x * .45, -2.74, z * .35), (.5 + x * .9, -2.78, z * .72), (.5 + x * 1.05, -2.87, z * .93), (.5 + x * 1.1, -2.98, z * 1.08)], [r * 1.15, r * 1.1, r * .85, .03], bk, 'bark', seg=7)
    K.fuse(FOOT, tris, .035, 1)


def forearm(K, s=1, cuff=0):
    """ひじへ むかって ささくれる 木の うで"""
    K.loft(LA, [(.2, .3 * s, .3 * s, 1.5, 0), (.05, .42 * s, .43 * s, 1.52, 0), (-.25, .46 * s, .48 * s, 1.52, 0), (-.6, .36 * s, .39 * s, 1.5, 0), (-.84, .3 * s, .34 * s, 1.5, 0)], bk, 'bark', seg=20)
    for i in range(7): a = i * math.tau / 7 + .2; K.tube(LA, [(1.5 + math.cos(a) * .28 * s, -.82, math.sin(a) * .32 * s), (1.5 + math.cos(a + .25) * .42 * s, -.4, math.sin(a + .25) * .44 * s), (1.5 + math.cos(a + .5) * .4 * s, .06, math.sin(a + .5) * .41 * s)], [.07, .12, .08], bk, 'bark', seg=6)
    K.fuse(LA, 1100, .035, 1)
    for i, (a, y, l) in enumerate(((20, -.02, .46), (75, .06, .36), (140, .02, .42), (200, .06, .36), (255, .0, .42), (320, .06, .5))): a = D_(a); d = V((math.cos(a), 0, math.sin(a))); shard(K, LA, V((1.5, y - cuff, 0)) + d * (.47 * s + cuff * .16), d * .4 + V((0, 1, 0)), d, .36 * s, l * 1.5, .1, seed=i)
    for y, a, l in ((-.3, 10, .3), (-.52, 40, .26), (-.12, 60, .3)): a = D_(a); splint(K, LA, (1.5 + math.cos(a) * .4 * s, y, math.sin(a) * .42 * s), (math.cos(a), .9, math.sin(a)), l)
    crack(K, LA, [(1.42, .1 - cuff, -.6), (1.68, -.2, -.6), (1.5, -.48, -.6), (1.62, -.8, -.5)], .042, [(1, (2.0, -.1, -.4)), (2, (1.2, -.6, -.5))], 3); crack(K, LA, [(2.1, .05 - cuff, .1), (2.1, -.35 - cuff * .3, -.05), (2.0, -.75, .1)], .036, [(1, (2.0, -.5, .4))], 5); crack(K, LA, [(1.4, -cuff, .6), (1.6, -.45, .6), (1.5, -.75, .5)], .034, [], 6)


def shin(K, s=1, top=-1.86, cuff=0):
    K.loft(LL, [(top, .32 * s, .32 * s, .5, 0), (top - .16, .42 * s, .43 * s, .5, 0), (-2.35, .4 * s, .42 * s, .5, .03), (-2.65, .32 * s, .34 * s, .5, .02), (-2.86, .34 * s, .36 * s, .5, .0)], bk, 'bark', seg=20)
    for i in range(7): a = i * math.tau / 7; K.tube(LL, [(.5 + math.cos(a) * .36 * s, -2.86, math.sin(a) * .38 * s), (.5 + math.cos(a + .3) * .36 * s, -2.5, math.sin(a + .3) * .38 * s), (.5 + math.cos(a + .55) * .4 * s, top - .1, math.sin(a + .55) * .41 * s)], [.12, .09, .07], bk, 'bark', seg=6)
    K.ball(LL, (.5, top - .12 - cuff, -.36 * s), (.24 * s, .2, .14), bk, 'bark'); K.fuse(LL, 1000, .035, 1)
    for i, (a, l) in enumerate(((-90, .4), (-30, .34), (30, .4), (150, .4), (210, .34), (90, .38))): a = D_(a); d = V((math.cos(a), 0, math.sin(a))); shard(K, LL, V((.5, top - .02 - cuff, 0)) + d * (.42 * s + cuff * .2), d * .3 + V((0, 1, 0)), d, .34 * s, l * 1.4, .09, seed=i + 20)
    crack(K, LL, [(.6, top - .25 - cuff, -.6), (.42, -2.36, -.6), (.6, -2.55, -.6), (.48, -2.8, -.5)], .04, [(1, (.15, -2.42, -.4)), (2, (.9, -2.4, -.3))], 8); crack(K, LL, [(.6, top - .2, .6), (.42, -2.35, .6), (.55, -2.75, .5)], .032, [], 9)


def hair(K, y, r0, k=1, n=26, seed=4):
    """黒い 葉の かみ（うえ・うしろへ）と えだの 角"""
    q = __import__('random').Random(seed)
    for i in range(14):   # うしろ・よこ
        a = D_(-15 + 210 * (i % 7) / 6); z0 = i // 7; leaf2(K, HEAD, (math.cos(a) * r0 * .95, y - .2 - .3 * z0, .04 + math.sin(a) * r0 * 1.02), (math.cos(a) * .5, 1 - .25 * z0, math.sin(a) * .6 + .1), (.62 + .2 * q.random()) * k, .34 * k, L0, L1, LR if i % 3 == 0 else None, .3, q.random() * .6 - .3, side=(math.cos(a), 0, math.sin(a)))
    for i in range(n):
        a = i * 2.39996; rr = r0 * ((i + .5) / n) ** .5; x, z = math.cos(a) * rr, math.sin(a) * rr; d = V((x * 1.5 / r0 * .55, 1.15 - .5 * (rr / r0) ** 2, z / r0 * .6 + .28)); l = (.72 + .42 * q.random()) * k * (1.12 - .35 * rr / r0); leaf2(K, HEAD, (x, y - .2 * (rr / r0) ** 2 * r0, z + .04), d, l, l * .42, L0, L1 if i % 5 else V1, LR if i % 4 == 0 else None, .22, q.random() * 1.2 - .6)
    for x in (1, -1):
        b = x * r0 * .86; twig(K, HEAD, [(b * .8, y - .3, -.12), (b * 1.2, y + .02, -.1), (b * 1.42, y + .26, -.02), (b * 1.36, y + .5, .04), (b * 1.62, y + .78, .08)], .1 * k, [(.35, (b * 1.95, y + .22, -.1)), (.6, (b * 1.95, y + .56, .1)), (.78, (b * 1.2, y + .86, 0))], [(.5, (x, .6, -.2), .26), (.95, (x * .4, 1, 0), .24)])


def g_plant(K):
    forearm(K, .98, .34); roothand(K, 1.0); shin(K, 1.04, -1.8, .42); rootfoot(K, 1.0)
    # かた：木の皮を かさねた かたあて。ささくれが 上と 外へ
    K.loft(UA, [(1.08, .16, .2, 1.46, 0, 3), (1.02, .5, .53, 1.49, 0, 6), (.76, .57, .58, 1.5, 0, 9), (.5, .56, .57, 1.5, 0, 9)], bk, 'bark', seg=22); K.fuse(UA, 620, .04, 1)
    for i, (a, y, w, h) in enumerate(((-55, .68, .5, .5), (0, .66, .56, .54), (55, .68, .5, .5), (-100, .64, .46, .44), (100, .64, .46, .44))): a = D_(a); d = V((math.cos(a), 0, math.sin(a))); shard(K, UA, V((1.5, y, 0)) + d * .56, d * .12 + V((0, 1, 0)), d, w, h, .08, seed=i + 40)
    for a, l in ((-45, .34), (5, .42), (50, .32)): a = D_(a); splint(K, UA, (1.46 + math.cos(a) * .34, .98, math.sin(a) * .36), (math.cos(a) * .3, 1, math.sin(a) * .5), l, .085)
    crack(K, UA, [(1.5, .95, -.7), (1.7, .72, -.7), (1.45, .48, -.7)], .04, [(1, (2.0, .7, -.4))], 11); crack(K, UA, [(2.2, .9, .1), (2.2, .6, -.05), (2.2, .45, .1)], .036, [], 12)
    # むね：右の かたから のびた 木の皮と、ななめの ツル（ふくは 見える）
    for i, (x, y, w, h, r_) in enumerate(((.72, .74, .5, .62, 0), (.36, .62, .42, .5, .1), (.74, .34, .4, .46, 0))): shard(K, CHEST, (x, y, -.56), (.25 - r_, 1, 0), (0, 0, -1), w, h, .11, seed=i + 60)
    K.box(CHEST, (.7, .55, -.52), (.42, .74, .08), bk, 'bark', bevel=.03); crack(K, CHEST, [(.82, .95, -.7), (.62, .66, -.7), (.78, .36, -.7)], .036, [(1, (.34, .56, -.7))], 13)
    def strand(P, th): 
        n = 26; C = [V(p) for p in P]; f = lambda t: C[int(t * (len(C) - 1))].lerp(C[min(len(C) - 1, int(t * (len(C) - 1)) + 1)], t * (len(C) - 1) % 1)
        for s in (1, -1): K.tube(CHEST, [f(i / n) + V((.045 * s * math.sin(i * .9), .055 * s * math.cos(i * .9), 0)) for i in range(n + 1)], th, vn, 'vine', seg=5)
        for i in range(2, 12): p = f(i / 13); K.horn(CHEST, p, p + V((.1 if i % 2 else -.1, .12 if i % 2 else -.1, -.1 if p.z < 0 else .1)), .042, W2, 'bark', n=2, seg=4)
    strand([(.9, 1.02, -.42), (.55, .74, -.62), (0, .16, -.57), (-.55, -.32, -.57), (-1.0, -.62, -.45)], .062); strand([(.9, 1.02, .42), (.45, .6, .57), (-.2, .05, .57), (-1.0, -.62, .45)], .062)
    lily(K, CHEST, (.84, 1.02, -.6), (.35, .6, -1), .86)
    # こし：ねじれた 根の おび、木の皮の 前だれ
    for s in (0, 1): K.tube(HIP, [(math.cos(i / 28 * math.tau) * (1.07 + .03 * math.sin(i * 1.1 + s * 3)), -.72 + .07 * math.sin(i * .9 + s * 3.14), math.sin(i / 28 * math.tau) * (.61 + .03 * math.cos(i * 1.1 + s * 3))) for i in range(29)], .085, vn if s else bk, 'vine' if s else 'bark', seg=6)
    for i, (x, h) in enumerate(((-.3, .44), (0, .62), (.3, .46))): shard(K, HIP, (x, -.95 - (h - .44) * .3, -.63), (x * .3, -1, -.08), (0, 0, -1), .34, h, .09, seed=i + 80)
    for i, (x, l) in enumerate(((-.62, .5), (.66, .62), (-.86, .36))): K.tube(HIP, [(x, -.78, -.6), (x * 1.04, -.98, -.64), (x * .98, -.78 - l, -.6)], [.05, .04, .012], vn, 'vine', seg=5); leaf2(K, HIP, (x, -.8 - l * .6, -.62), (.5 if i % 2 else -.5, -.6, -.4), .26, .13, V0, V1, LR)
    crack(K, HIP, [(0, -.8, -.75), (.04, -1.0, -.75), (-.02, -1.2, -.75)], .034, [], 14)
    # あたま：ひたいの ささくれと 黒い 葉の かんむり（かおは 見える）
    for s in (0, 1): K.tube(HEAD, [(math.cos(i / 24 * math.tau) * .655, 1.99 + .045 * math.sin(i * 1.3 + s * 3.14), math.sin(i / 24 * math.tau) * .655) for i in range(25)], .07, bk, 'bark', seg=6)
    for i, x in enumerate((-.38, -.13, .13, .38)): shard(K, HEAD, (x, 2.12, -.66 + abs(x) * .16), (x * .5, 1, .1), (x * .5, 0, -1), .28, .46 + .16 * (abs(x) < .2), .08, seed=i + 90)
    hair(K, 2.16, .56, 1.0, 24); crack(K, HEAD, [(-.1, 2.24, -.8), (.02, 2.06, -.8), (-.02, 1.94, -.8)], .03, [], 15)
    halo(K)


def plant(K):
    # 細く ひきしまった 体：すじの たばと 木の皮の いた
    torso(K, bk, 'bark', .97, 1, tris=2400, pec=1.2); hips(K, bk, 'bark', .92, 800)
    for x in (1, -1):
        for i, (px, py, w, h, u) in enumerate(((.4, .52, .62, .46, .5), (.19, .06, .28, .28, 0), (.18, -.22, .27, .27, 0), (.17, -.5, .25, .26, 0))): shard(K, CHEST, (x * px, py, -.545 + .03 * i + (0 if i else -.03)), (x * (.35 if not i else .06), 1, .1 if i else -.12), (x * .28, 0, -1), w, h, .09, seed=i * 3 + (x > 0))
        for i, (y, l) in enumerate(((.18, .5), (-.06, .46), (-.3, .42))): shard(K, CHEST, (x * (.62 - .04 * i), y, -.3), (x * .55, 1, 0), (x, 0, -.8), .3, l, .09, seed=i + 7 + (x > 0) * 5)
        for i, y in enumerate((.72, .4, .05, -.3)): shard(K, CHEST, (x * .34, y, .53 - .04 * i), (x * .4, 1, 0), (0, 0, 1), .46, .46, .09, seed=i + 17)
        for p in ((.86, .98, .1), (.6, 1.06, .2), (1.02, .8, .1)): splint(K, CHEST, (x * p[0] * .85, p[1] - .08, p[2]), (x * .5, 1, .15), .42, .085)
        K.tube(CHEST, [(x * .2, 1.2, -.2), (x * .34, .96, -.36), (x * .72, .82, -.4), (x * .92, .55, -.3)], [.06, .075, .07, .03], vn, 'vine', seg=6); K.tube(CHEST, [(x * .66, .3, .1), (x * .6, -.1, -.16), (x * .42, -.5, -.3), (x * .4, -.86, -.26)], [.04, .07, .07, .05], vn, 'vine', seg=6); K.tube(CHEST, [(x * .72, .1, .2), (x * .6, -.3, .02), (x * .5, -.8, -.1)], [.03, .06, .05], vn, 'vine', seg=6)
        K.tube(HIP, [(x * .5, -.5, -.3), (x * .4, -.8, -.44), (x * .24, -1.05, -.42), (x * .12, -1.28, -.3)], [.05, .075, .07, .03], vn, 'vine', seg=6); K.tube(HIP, [(x * .62, -.55, -.1), (x * .6, -.85, -.28), (x * .42, -1.1, -.36)], [.04, .07, .03], vn, 'vine', seg=6); shard(K, HIP, (x * .62, -.72, -.1), (x * .4, 1, 0), (x, 0, -.35), .44, .52, .1, seed=30 + x)
    shard(K, HIP, (0, -.82, -.46), (0, -1, -.05), (0, 0, -1), .42, .6, .1, seed=31)
    crack(K, CHEST, [(.02, .8, -.7), (-.02, .5, -.7), (.03, .2, -.7), (-.02, -.1, -.7), (.03, -.45, -.7), (0, -.8, -.6)], .056, [(0, [(.2, .92, -.7), (.5, .94, -.5)]), (0, [(-.2, .92, -.7), (-.5, .94, -.5)]), (3, (.3, -.05, -.6)), (4, (-.34, -.4, -.6))], 21)
    crack(K, CHEST, [(.74, .3, -.5), (.6, .1, -.6), (.62, -.12, -.6)], .034, [(1, (.4, .02, -.7))], 22); crack(K, CHEST, [(-.76, .22, -.5), (-.58, .0, -.6), (-.5, -.3, -.6), (-.42, -.6, -.5)], .034, [(2, (-.3, -.2, -.7))], 23); crack(K, CHEST, [(-.3, .62, -.7), (-.5, .5, -.7), (-.74, .56, -.5)], .03, [], 27)
    crack(K, CHEST, [(0, .9, .7), (.04, .4, .7), (-.04, -.1, .7), (0, -.7, .6)], .042, [(1, (.5, .6, .6)), (1, (-.5, .1, .6))], 24)
    # うで・あし
    K.loft(UA, [(1.0, .14, .14, 1.36, 0), (.86, .31, .32, 1.4, 0), (.55, .32, .35, 1.45, 0), (.15, .24, .26, 1.49, 0), (-.18, .19, .2, 1.5, 0)], bk, 'bark')
    for i in range(6): a = i * math.tau / 6 + .4; K.tube(UA, [(1.42 + math.cos(a) * .24, .88, math.sin(a) * .26), (1.47 + math.cos(a + .4) * .28, .45, math.sin(a + .4) * .31), (1.5 + math.cos(a + .8) * .19, -.12, math.sin(a + .8) * .2)], [.08, .1, .05], bk, 'bark', seg=6)
    K.fuse(UA, 1000, .035, 1)
    for i, (a, y, h) in enumerate(((-70, .72, .5), (-10, .74, .6), (50, .72, .52), (110, .7, .5))): a = D_(a); d = V((math.cos(a), 0, math.sin(a))); shard(K, UA, V((1.45, y, 0)) + d * .34, d * .5 + V((0, 1, 0)), d, .42, h, .1, seed=i + 50)
    crack(K, UA, [(1.4, .8, -.6), (1.62, .5, -.6), (1.42, .2, -.6), (1.55, -.1, -.5)], .038, [(1, (1.95, .42, -.3)), (2, (1.2, .1, -.4))], 25); K.tube(UA, [(1.2, .75, -.32), (1.6, .42, -.46), (1.86, .1, -.12), (1.6, -.12, .3)], [.03, .05, .05, .02], vn, 'vine', seg=5)
    forearm(K, .74); roothand(K, .9)
    K.loft(UL, [(-.82, .22, .22, .46, 0), (-.98, .36, .39, .46, 0), (-1.3, .35, .39, .49, 0), (-1.68, .25, .28, .5, 0), (-1.96, .19, .21, .5, 0)], bk, 'bark')
    for i in range(7): a = i * math.tau / 7; K.tube(UL, [(.46 + math.cos(a) * .28, -.95, math.sin(a) * .3), (.49 + math.cos(a + .4) * .31, -1.35, math.sin(a + .4) * .35), (.5 + math.cos(a + .8) * .19, -1.85, math.sin(a + .8) * .21)], [.08, .11, .05], bk, 'bark', seg=6)
    K.fuse(UL, 1000, .037, 1)
    for i, (a, y, h) in enumerate(((-75, -1.2, .7), (-10, -1.25, .74), (60, -1.3, .6))): a = D_(a); d = V((math.cos(a), 0, math.sin(a))); shard(K, UL, V((.49, y, 0)) + d * .35, d * .1 + V((0, 1, 0)), d, .42, h, .09, seed=i + 70)
    crack(K, UL, [(.4, -1.0, -.7), (.62, -1.3, -.7), (.4, -1.6, -.6), (.55, -1.85, -.5)], .042, [(1, (.95, -1.4, -.3)), (2, (.15, -1.7, -.3))], 26); K.tube(UL, [(.2, -1.0, -.38), (.5, -1.4, -.5), (.86, -1.7, -.12)], [.04, .055, .02], vn, 'vine', seg=5)
    shin(K, .74); rootfoot(K, .88)
    # かお：ほお骨の はった 木の 面
    H = HEAD; K.loft(H, [(.94, .24, .25), (1.3, .25, .27)], bk, 'bark'); K.ball(H, (0, 1.72, .03), (.43, .5, .48), bk, 'bark', u=20, v=14); K.loft(H, [(1.12, .15, .13, 0, -.27, 3), (1.24, .25, .24, 0, -.21, 3), (1.46, .35, .36, 0, -.11, 2.6), (1.7, .4, .4, 0, -.06, 2.4)], bk, 'bark')
    for x in (1, -1): K.box(H, (x * .27, 1.5, -.37), (.2, .13, .16), bk, 'bark', rot=(0, x * -34, x * 26), bevel=.05); K.box(H, (x * .2, 1.78, -.45), (.34, .11, .16), bk, 'bark', rot=(8, x * -16, x * 21), bevel=.045)
    K.box(H, (0, 1.57, -.49), (.11, .3, .13), bk, 'bark', rot=(-8, 0, 0), bevel=.045); K.box(H, (0, 1.36, -.43), (.27, .07, .08), bk, 'bark', bevel=.03); K.box(H, (0, 1.2, -.38), (.24, .13, .1), bk, 'bark', bevel=.04); K.fuse(H, 2000, .026, 1)
    for i, (x, h, y) in enumerate(((-.24, .5, 2.04), (0, .66, 2.08), (.24, .54, 2.04))): shard(K, H, (x, y, -.4 + abs(x) * .2), (x * .4, 1, .22), (x * .7, 0, -1), .27, h, .1, seed=i + 100)
    for x in (1, -1): shard(K, H, (x * .4, 1.72, -.12), (x * .25, 1, .1), (x, 0, -.4), .34, .74, .09, seed=110 + x); splint(K, H, (x * .38, 1.4, -.1), (x * .8, .8, .3), .34, .07)
    for x in (1, -1): K.horn(H, (x * .09, 1.655, -.515), (x * .32, 1.725, -.42), .046, 1, neon=True, n=4, seg=6, bend=(0, -.018, -.02))
    K.box(H, (0, 1.29, -.47), (.25, .035, .05), 1, bevel=.01, seg=1, neon=True)
    hair(K, 2.12, .42, 1.02, 26); crack(K, H, [(.02, 2.16, -.7), (-.03, 1.98, -.7), (.02, 1.84, -.7)], .026, [], 27); crack(K, H, [(.4, 1.62, -.4), (.36, 1.46, -.4)], .022, [], 28); crack(K, H, [(-.4, 1.6, -.4), (-.37, 1.4, -.4)], .022, [], 29)
    lily(K, CHEST, (.78, .98, -.42), (.35, .6, -1), .82)
    twig(K, CHEST, [(-.8, .92, .1), (-.92, 1.2, .12), (-.86, 1.42, .16)], .05, [(.5, (-1.12, 1.36, .1))], [(.9, (-.4, 1, 0), .28), (.6, (-1, .6, 0), .24)])
    halo(K)


BASE2 = {'plant': (plant, '6dff3c'), 'g_plant': (g_plant, '6dff3c')}
