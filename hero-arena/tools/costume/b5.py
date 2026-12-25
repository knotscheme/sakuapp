"""進化アバターの 作り直し その2：絵 art/ev_*.png に よせる
flame2 … 蒼炎の魔神 / beast2 … 金狼王 / ice2 … 氷の騎士王 / volt2 … 雷神"""
from base3 import *
import numpy as np
import base3, b3_a, b3_b, b3_c, b4
from b4 import pal, new, cnt, rot, au, gbolt, band, GD1, GD2, GD3
from b3_c import side
from b3_b import fire
T_ = lambda x, y, z: Matrix.Translation((x, y, z)); X_ = lambda x: Matrix.Diagonal((x, 1, 1, 1)); RX = lambda a: rot('X', a); RY = lambda a: rot('Y', a); RZ = lambda a: rot('Z', a)
def mk(a, b, k=.4, o=.4): a, b = rgb(a), rgb(b); return lambda c, n: lerp(a, b, n.y * k + o)
def inset(P, d):
    """多角形を d だけ 内がわへ"""
    n = len(P); A = sum(P[i][0] * P[(i + 1) % n][1] - P[(i + 1) % n][0] * P[i][1] for i in range(n)); s = 1 if A > 0 else -1; R = []
    for i in range(n):
        a, b, c = V((*P[i - 1], 0)), V((*P[i], 0)), V((*P[(i + 1) % n], 0)); u, v = (b - a).normalized(), (c - b).normalized(); n1, n2 = V((-u.y, u.x, 0)) * s, V((-v.y, v.x, 0)) * s; m = n1 + n2; m = m.normalized() if m.length > .01 else n1; q = b + m * d / max(.45, m.dot(n1)); R.append((q.x, q.y))
    return R
def gp(K, p, P, th, M, col, kind='inkm', w=.04, rim=au, rk='inkgold', up=.045, bevel=.022):
    """ふちどりの ある よろいの いた"""
    K.slab(p, P, th, rim, rk, M, bevel=.014, seg=1); return K.slab(p, inset(P, w), th + up, col, kind, M, bevel=bevel, seg=2)
def pad(K, s, c, tilt, col, kind, rim=au, rk='inkgold', n=3, spikes=(), r=.5, dome=.41, flat=1.0, step=.15, e=2.2, spk=None):
    """かさねた 肩よろい：まるい 上と、外へ ひらく 段"""
    i = cnt(K, UA); N0 = len(K.neon.get(UA, [])); K.loft(UA, [(-.04, r, r * 1.04, 0, 0, e), (.14, r * .95, r, 0, 0, e), (dome * .78, r * .7, r * .74, 0, 0, e), (dome, r * .3, r * .32, 0, 0, e)], col, kind, seg=28)
    for j in range(n):
        y = -.03 - step * j; q = r + .02 + .032 * j; x = .035 * j; K.loft(UA, [(y + .07, q - .06, q - .03, x, 0, e), (y - step * .9, q + .035, q + .06, x + .03, 0, e)], col, kind, seg=28, sub=1, bevel=.012)
        if rim: K.loft(UA, [(y - step * .9 - .03, q + .035, q + .06, x + .03, 0, e), (y - step * .9 + .03, q + .05, q + .075, x + .03, 0, e)], rim, rk, seg=28, sub=1, bevel=.014)
    for d, l, w in spikes: d = V(d).normalized(); b = V((d.x * r * .86, max(0, d.y) * dome * .9 if d.y > .3 else d.y * .3, d.z * r * .88)); K.tube(UA, [b - d * .04, b + d * .05], w * 1.25, spk[0] if spk else rim, spk[1] if spk else rk, seg=12, bevel=.012); K.horn(UA, b, b + d * l, w, spk[0] if spk else rim, spk[1] if spk else rk, n=4, seg=10, bend=(0, l * .08, 0))
    M = T_(*c) @ rot('Z', tilt) @ Matrix.Scale(s, 4); new(K, UA, i, None, M)
    return M
def sheet(K, part, rows, col, kind='ink', th=.045):
    bm = bmesh.new(); R = [[bm.verts.new(p) for p in r] for r in rows]
    for a, b in zip(R, R[1:]):
        for j in range(len(a) - 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    o = K.add(part, bm, col, kind); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = th; m.offset = 0; K.apply(o); K.paint(o, col); return o
def cloth(K, part, w0, w1, y0, L, z0, dz, col, kind='ink', rag=0, back=0, n=12, m=10, seed=1, fold=.05, x0=0):
    """たれる 布。rag … すその やぶれ"""
    q = random.Random(seed); R = []; C = [q.uniform(0, rag) for _ in range(m + 1)]
    for i in range(n + 1):
        t = i / n; w = w0 + (w1 - w0) * t; R.append([(x0 + (j / m * 2 - 1) * w, y0 - L * (1 - C[j]) * t, z0 + dz * t + fold * math.sin(j / m * 11 + 1 + t * 2) * (.25 + t)) for j in range(m + 1)])
    return sheet(K, part, R, col, kind)
BOLT = [(.08, .3), (-.2, -.03), (-.02, -.03), (-.09, -.32), (.2, .06), (.02, .06)]
def bolt(K, p, M, s=1, th=.06): K.slab(p, [(x * s, y * s) for x, y in BOLT], th, 1, 'skin', M, bevel=0, neon=True)
def belt(K, y0, y1, w, d, col, kind, e=2.6, z=0): K.loft(HIP, [(y0, w, d, 0, z, e), (y1, w * .98, d * .98, 0, z, e)], col, kind, seg=30, sub=1, bevel=.018)
kz = lambda z, s: z * s - (.2 if s > 1.2 else 0)   # ふだんの 装備は その人の ズボンより 前へ
HEXP = [(-.13, .2), (.13, .2), (.2, .0), (.12, -.2), (-.12, -.2), (-.2, .0)]


# ================================================================ フレイム：蒼炎の魔神
BCOL = (rgb('e6fdff'), rgb('38c4ff'), rgb('1c3fd8')); DK = mk('0e0f12', '5a5f6b', .55, .27); DKR = mk('33363d', '8f94a0', .5, .4); DKB = mk('0b0c0f', '26282e')
def flamesheet(K, part, at_, d, ln, w, wide=None, curl=.12, seed=0, n=3, th=.5):
    """絵の ような 炎：うねる 舌が 根もとで つながった 形。ふちは あい色、中は 水色、しんは 白"""
    from skimage.measure import marching_cubes; q = random.Random(seed * 17 + 3); a, D = V(at_), V(d).normalized(); X = V(wide) if wide else D.cross(V((0, 0, 1)) if abs(D.z) < .85 else V((1, 0, 0))); X = (X - D * X.dot(D)).normalized(); Zx = X.cross(D).normalized(); sg = 1 if seed % 2 else -1; L = ln
    if Zx.dot(V((a.x if part in (CHEST, HEAD) else a.x - 1, 0, a.z + .01))) < 0: Zx = -Zx
    P, R = [], []
    def lick(x0, y0, h, r, lean, ph, amp):
        for k in range(26): t = k / 25; P.append((x0 + sg * (math.sin(t * 5.6 + ph) * amp * (.25 + t) + lean * t * t) * h, y0 + h * t)); R.append(r * ((.8 + .5 * math.sin(t / .4 * math.pi / 2)) if t < .4 else 1.3 * (1 - (t - .4) / .6) ** 1.45) + .002)
    lick(0, 0, L, w * .62, .16, q.random(), .14)
    for k in range(n - 1): z = 1 if k % 2 else -1; lick(z * sg * w * (.6 + .35 * (k // 2)), L * .03 * k, L * (.72 - .14 * k + .1 * q.random()), w * (.46 - .04 * k), z * .16, 1.2 + q.random() * 1.4, .15)
    if n > 1: lick(sg * w * .5, L * .4, L * .34, w * .22, .6, .4, .14)
    h = max(L / 46, .013); P, R = np.array(P), np.array(R); x = np.arange(P[:, 0].min() - w * 1.2, P[:, 0].max() + w * 1.2, h); y = np.arange(-w * 1.1, L * 1.06, h); XX, YY = np.meshgrid(x, y, indexing='ij'); f = (np.sqrt((XX[..., None] - P[:, 0]) ** 2 + (YY[..., None] - P[:, 1]) ** 2) - R).min(-1); dep = np.maximum(-f, 0); T = np.where(f < 0, .012 + th * dep, .012 - f * .4 - .004)
    z = np.arange(-6, 7) / 6 * (th * dep.max() + .03); F = np.abs(z)[None, None] - T[..., None]; F = np.maximum(F, f[..., None] * 1.0); vs, fs, _, _ = marching_cubes(F, 0, spacing=(h, h, z[1] - z[0])); bm = bmesh.new(); B = []; C = {}
    for v in vs:
        u, t = x[0] + v[0], y[0] + v[1]; i, j = min(len(x) - 1, round(v[0] / h)), min(len(y) - 1, round(v[1] / h)); p = a + X * u + D * t + Zx * (z[0] + v[2] + curl * L * (t / L) ** 2); e = dep[i, j] / w; m = e * (1.5 - 1.15 * t / L) + .07 * math.sin(u / w * 7 + t / w * 3 + seed); C[len(B)] = rgb('3a55e0') if e < .055 else lerp(rgb('2f92ff'), rgb('62dcff'), min(1, (m - .1) * 4)) if m < .35 else lerp(rgb('8fe6ff'), rgb('f4ffff'), min(1, (m - .35) * 2.6)); B.append(bm.verts.new(p))
    for p, r_, s_ in fs: bm.faces.new((B[p], B[s_], B[r_]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); K_ = {tuple(round(c, 5) for c in b.co): C[i] for i, b in enumerate(B)}; o = K.add(part, bm, lambda c, nn: K_.get(tuple(round(q, 5) for q in c), BCOL[1]), 'flame'); o['done'] = 1; return o
def bfire(K, part, at_, d, ln, w, bend=(0, 0, 0), cols=None, seed=0, flat=.42): flamesheet(K, part, at_, d, ln, w * 1.25, seed=seed)
def ringfire(K, p, cx, y, r, n, ln, w, d=(.55, 1, .45), ph=.4, seed=0):
    """手足を つつむ 炎：外がわに ひろがる"""
    for i in range(n): a = i * math.tau / n + ph; c, z = math.cos(a), math.sin(a); flamesheet(K, p, (cx + c * r, y, z * r * 1.05), (c * d[0], d[1], z * d[0] + d[2]), ln * (1 if i % 2 else .78), w, wide=(-z, 0, c), seed=seed + i, n=3)
def fis(K, part, P, r, br=(), sd=1, bvh=None):
    """光る ひび：まんなかが 太く、はしが ほそい。ふしで ふくらむ"""
    q = random.Random(sd); b = bvh or K.surf(part); O = []
    for a, c in zip(P, P[1:]):
        a, c = V(a), V(c); m = max(2, round((c - a).length / .1))
        for i in range(m): O.append(a.lerp(c, i / m) + V([(q.random() - .5) * .075 for _ in range(3)]))
    O.append(V(P[-1])); m = len(O) - 1; Q = []
    for p in O: h = b.find_nearest(p); Q.append(h[0] + h[1] * .006)
    K.tube(part, Q, [r * .5 * (.2 + .78 * math.sin(math.pi * (.08 + .84 * i / m)) ** 1.2) * (1.25 if i % 4 == 2 else .85) for i in range(m + 1)], 1, seg=5, neon=True)
    for k, *e in br: fis(K, part, [P[k], *e], r * .72, (), sd + 7 + k, b)
def spik(K, p, b, d, l, r): K.horn(p, b, V(b) + V(d).normalized() * l, r, DK, 'inkm', n=3, seg=8)
def f2_fore(K, s=1, big=0):
    with F2(): b3_b.farm(K, b3_b.fb, 'ink', 1.0 * s)
    for y, r in ((-.02, .3), (-.24, .31), (-.46, .285), (-.66, .26)): K.loft(LA, [(y - .1, r * s, r * 1.05 * s, 1.5, 0, 2.4), (y + .06, (r + .03) * s, (r + .045) * s, 1.5, 0, 2.4)], DK, 'inkm', seg=24, sub=1, bevel=.016)
    for y, z, l in ((.02, -.1, .3), (-.2, .06, .32), (-.42, -.06, .26)): spik(K, LA, (1.5 + .28 * s, y, z * s), (1, .75, z), l * s, .075 * s)
    fis(K, LA, [(1.35, .02, -.5), (1.6, -.22, -.6), (1.42, -.46, -.6), (1.55, -.74, -.5)], .034, [(1, (1.95, -.28, -.2)), (2, (1.1, -.56, -.3))], 3)
    ringfire(K, LA, 1.5, -.66, .27 * s, 4, .82 + .1 * big, .17 * s, (.5, 1, .35), seed=1)
def f2_hand(K, s=1):
    fist2(K, DK, 'ink', 1.18 * s); fis(K, HAND, [(1.75, -.86, -.2), (1.85, -1.05, .02), (1.85, -1.2, -.12)], .024, [(1, (1.85, -1.1, .3))], 7)
    ringfire(K, HAND, 1.5, -1.0, .3 * s, 4, .72, .17 * s, (.9, 1, .35), ph=1.2, seed=20)
def f2_shin(K, s=1, big=0):
    with F2(): calf(K, b3_b.fb, 'ink', 1.0 * s)
    M = lambda y, z: T_(.5, y, kz(z, s)) @ Matrix.Scale(s, 4)
    K.loft(LL, [(-2.02, .26 * s, .28 * s, .5, 0, 2.4), (-2.3, .27 * s, .29 * s, .5, .01, 2.4), (-2.72, .22 * s, .24 * s, .5, .01, 2.4)], DK, 'inkm', seg=24, sub=2, bevel=.014)
    gp(K, LL, [(-.2, .2), (0, .25), (.2, .2), (.23, -.04), (.12, -.24), (-.12, -.24), (-.23, -.04)], .15, M(-1.86, -.25), DK, 'inkm', .03, DKR, 'inkm', .03); gp(K, LL, [(-.12, .2), (.12, .2), (.15, -.16), (0, -.36), (-.15, -.16)], .1, M(-2.34, -.26), DK, 'inkm', .022, DKR, 'inkm', .02)
    for y, z in ((-2.1, .02), (-2.42, .06)): spik(K, LL, (.5 + .24 * s, y, z), (1, .6, .1), .26 * s, .065 * s)
    fis(K, LL, [(.45, -1.95, -.5), (.64, -2.2, -.5), (.42, -2.45, -.5), (.55, -2.8, -.4)], .03, [(1, (.95, -2.3, -.1)), (2, (.1, -2.55, -.2))], 8)
    for i, (x, z, l) in enumerate(((.2, .1, .8), (-.2, .12, .66), (0, .24, .95))): flamesheet(K, LL, (.5 + x * s, -2.66, z * s), (x * 1.6, 1, .45), l + .1 * big, .17 * s, wide=(.24 if x else 1, 0, .9 if x else 0), seed=i + 31)
def f2_foot(K, s=1):
    boot2(K, DK, 'inkm', 1.04 * s, rgb('0a0b0d'))
    flamesheet(K, FOOT, (.5, -2.8, .2 * s), (0, .7, 1), .5, .14, wide=(1, 0, 0), seed=50)
def F2(): return pal(b3_b, FB=rgb('121317'), FH=rgb('6a7080'), FO=rgb('2f8dff'), fire=bfire, hotc=lambda a, b: b3_b.fb, fl_fore=f2_fore, fl_hand=f2_hand, fl_shin=f2_shin, fl_foot=f2_foot, visor_face=None)
SPF = (((.35, 1, -.35), .42, .12), ((.5, 1, .35), .42, .12), ((1, .5, 0), .46, .125), ((.55, .5, -.9), .36, .1), ((.55, .5, .9), .36, .1), ((-.2, 1, 0), .34, .1))


@reg('flame2', '49d6ff', 33000)
def flame2(K):
    with F2():
        fb = b3_b.fb; bod(K, fb, 'ink', .84, .84, .84, .86, sj=.75); hip2(K, fb, 'ink', .84, .88); uarm(K, fb, 'ink', .98); thigh(K, fb, 'ink', 1.0); f2_fore(K); f2_hand(K, .98); f2_shin(K); f2_foot(K); b3_b.neck(K, fb, 'ink')
    # むねの 板：はがねの ような 大きい むね・われた 腹
    C = CHEST
    for x in (1, -1):
        K.slab(C, [(.02, .3), (.2, .38), (.56, .36), (.74, .16), (.68, -.1), (.42, -.24), (.16, -.2), (.02, -.08)], .14, DK, 'inkm', T_(0, .5, -.5) @ RY(x * -15) @ X_(x), bevel=.055)
        for y, w in ((.12, .27), (-.09, .25), (-.3, .22)): K.slab(C, [(.02, .08), (w, .09), (w + .03, -.03), (w - .05, -.1), (.02, -.09)], .1, DK, 'inkm', T_(0, y, -.42 - .02 * (y > 0)) @ RY(x * -12) @ X_(x), bevel=.035)
    c = lambda p, P, r=.03, br=(), sd=1: fis(K, p, P, r, br, sd)
    c(C, [(.06, .74, -.9), (.0, .52, -.9), (-.05, .3, -.9), (-.16, .12, -.9), (-.12, -.12, -.9), (-.26, -.4, -.9)], .046, [(1, (.2, .5, -.9)), (1, (-.14, .66, -.9)), (3, (.14, .06, -.9)), (4, (.08, -.2, -.9))], 3)
    c(C, [(-.62, .84, -.9), (-.44, .66, -.9), (-.5, .46, -.9), (-.36, .32, -.9)], .036, [(1, (-.2, .72, -.9)), (2, (-.72, .38, -.9))], 4); c(C, [(.72, .74, -.9), (.5, .64, -.9), (.44, .44, -.9), (.6, .3, -.9)], .034, [(1, (.34, .8, -.9)), (2, (.24, .36, -.9))], 5)
    c(C, [(-.6, .08, -.7), (-.46, -.08, -.8), (-.5, -.34, -.7)], .026, [(1, (-.28, -.02, -.9))], 6); c(C, [(.62, .02, -.7), (.42, -.12, -.8), (.36, -.42, -.7)], .026, [(1, (.2, -.0, -.9))], 7)
    c(C, [(.1, .9, .9), (-.04, .6, .9), (.08, .26, .9), (-.06, -.2, .9)], .042, [(1, (.6, .74, .9)), (1, (-.5, .5, .9)), (2, (.56, .2, .9)), (2, (-.4, .04, .9))], 8)
    c(UA, [(1.36, .56, -.7), (1.56, .32, -.7), (1.44, .1, -.7)], .034, [(1, (1.95, .3, -.3)), (1, (1.2, .3, -.6))], 33); c(UL, [(.6, -.95, -.7), (.72, -1.2, -.7), (.56, -1.5, -.7), (.62, -1.75, -.7)], .036, [(1, (.98, -1.3, -.3)), (2, (.3, -1.6, -.6))], 35); c(UL, [(1.1, -1.0, .1), (1.0, -1.35, .1), (1.0, -1.7, .1)], .028, [], 36)
    M = pad(K, 1.02, (1.47, .74, 0), -20, DK, 'inkm', DKR, 'inkm', 1, SPF, r=.47, step=.24, spk=(DK, 'inkm'))
    c(UA, [(1.3, .98, -.7), (1.58, .84, -.7), (1.5, .6, -.7)], .034, [(1, (1.9, .84, -.5))], 61)
    flamesheet(K, UA, (1.4, 1.04, .12), (.1, 1, .3), .95, .22, wide=(1, 0, 0), seed=91, n=4); flamesheet(K, UA, (1.62, .92, .22), (.5, 1, .4), .8, .19, wide=(1, 0, .4), seed=92)
    for x in (1, -1): flamesheet(K, C, (x * .5, .9, .3), (x * .45, 1, .6), 1.0, .22, wide=(1, 0, 0), seed=60 + x)
    flamesheet(K, C, (0, .9, .36), (0, 1, .75), 1.1, .26, wide=(1, 0, 0), seed=64, n=4); flamesheet(K, UL, (.82, -1.5, .12), (.5, 1, .5), .7, .16, wide=(.3, 0, 1), seed=80); flamesheet(K, UL, (.5, -1.45, .3), (0, 1, .7), .66, .16, wide=(1, 0, 0), seed=81)
    belt(K, -.74, -.54, .54, .41, DK, 'inkm'); 
    for y in (-.74, -.54): belt(K, y - .014, y + .014, .555, .425, DKR, 'inkm')
    gp(K, HIP, [(-.2, .13), (.2, .13), (.23, 0), (0, -.2), (-.23, 0)], .12, T_(0, -.64, -.42), DK, 'inkm', .03, DKR, 'inkm', .03); K.slab(HIP, [(-.13, .08), (.13, .08), (.15, 0), (0, -.13), (-.15, 0)], .1, 1, 'skin', T_(0, -.64, -.49), bevel=.01, neon=True)
    glowpaint(K, rgb('2f8dff'), .026, .5)


@reg('g_flame2', '49d6ff', 24000)
def g_flame2(K):
    f2_fore(K, 1.34, 1); f2_hand(K, 1.12); f2_shin(K, 1.42, 1); f2_foot(K, 1.32); C = CHEST
    pad(K, 1.16, (1.52, .84, 0), -14, DK, 'inkm', DKR, 'inkm', 1, SPF, step=.24, spk=(DK, 'inkm')); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), DKB, 'inkm', bevel=.06); fis(K, UA, [(1.2, 1.1, -.8), (1.6, .9, -.8), (1.4, .6, -.8)], .032, [(1, (2.0, .8, -.5))], 61)
    flamesheet(K, UA, (1.42, 1.24, .14), (.1, 1, .3), .95, .24, wide=(1, 0, 0), seed=91, n=4); flamesheet(K, UA, (1.7, 1.1, .22), (.5, 1, .4), .8, .2, wide=(1, 0, .4), seed=92)
    K.box(C, (0, .3, 0), (1.98, 1.2, 1.06), DKB, 'ink', bevel=.06)
    for x in (1, -1): plate(K, C, [(.03, .36), (.5, .42), (.92, .3), (.94, -.02), (.62, -.3), (.24, -.36), (.03, -.22)], .16, DK, T_(0, .5, -.56) @ X_(x), bevel=.06); [plate(K, C, [(.03, .1), (.4, .12), (.38, -.1), (.03, -.12)], .12, DK, T_(0, y, -.55) @ X_(x), bevel=.04) for y in (.02, -.22)]; plate(K, C, [(.05, .4), (.6, .44), (.94, .2), (.76, -.24), (.3, -.5), (.05, -.46)], .13, DK, T_(0, .48, .56) @ X_(x), bevel=.045)
    c = lambda P, r=.026, br=(), sd=1: fis(K, C, P, r, br, sd)
    c([(0, .78, -.8), (.04, .5, -.8), (-.04, .2, -.8), (.02, -.2, -.8)], .034, [(1, (.4, .34, -.8)), (1, (-.42, .4, -.8)), (2, (.4, .1, -.8))], 3); c([(.8, .7, -.8), (.55, .56, -.8), (.62, .3, -.8)], .03, [], 4); c([(-.78, .64, -.8), (-.5, .7, -.8), (-.3, .56, -.8)], .03, [], 5); c([(0, .8, .8), (.3, .5, .8), (-.1, .2, .8), (.1, -.2, .8)], .034, [(1, (.7, .6, .8)), (2, (-.6, .3, .8))], 6)
    for i, x in enumerate((-.62, 0, .62)): flamesheet(K, C, (x, .86, .5), (x * .5, 1, .7), 1.1 if i == 1 else .95, .25, wide=(1, 0, 0), seed=i + 70, n=4)
    belt(K, -.84, -.62, 1.05, .57, DK, 'inkm', 5); plate(K, HIP, [(-.26, .16), (.26, .16), (.3, 0), (0, -.26), (-.3, 0)], .14, DK, T_(0, -.72, -.6)); K.slab(HIP, [(-.17, .1), (.17, .1), (.2, 0), (0, -.17), (-.2, 0)], .1, 1, 'skin', T_(0, -.72, -.66), bevel=.01, neon=True)
    demonhorns(K, 1.12, 2.02, .4); K.loft(HEAD, [(1.92, .63, .64, 0, .02, 4), (2.08, .61, .62, 0, .02, 3.4), (2.22, .4, .42, 0, .04, 2.6), (2.27, .14, .16, 0, .05)], DK, 'inkm', seg=28); plate(K, HEAD, [(-.34, .1), (0, -.06), (.34, .1), (.3, .22), (0, .14), (-.3, .22)], .1, DK, T_(0, 2.0, -.63), bevel=.03); fis(K, HEAD, [(-.1, 2.24, -.8), (.04, 2.1, -.8), (-.02, 1.98, -.8)], .028, [], 9)
    for i, (x, y, z, l) in enumerate(((-.32, 2.16, .1, .7), (.32, 2.16, .1, .7), (0, 2.2, -.05, .85), (-.24, 2.1, .4, .8), (.24, 2.1, .4, .8), (0, 2.12, .45, .95))): flamesheet(K, HEAD, (x, y, z), (x * .9, 1, .5), l, .22, wide=(1, 0, 0), seed=i + 110, n=4)
    glowpaint(K, rgb('2f8dff'), .03, .5)


def demonhorns(K, k, y, x0, z=-.06):
    """ふしの ある まがった 黒い つの"""
    n0 = cnt(K, HEAD); H = mk('15161a', '5d6069', .4, .45)
    for x in (1, -1):
        Q = [V(p) for p in ((0, 0, 0), (.22, .0, -.03), (.42, .15, -.03), (.48, .42, .02), (.4, .68, .08), (.36, .86, .1), (.42, 1.04, .06))]; P = []
        for i in range(len(Q) - 1):
            a, b, c, d = Q[max(0, i - 1)], Q[i], Q[i + 1], Q[min(len(Q) - 1, i + 2)]
            for j in range(4): t = j / 4; P.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        P.append(Q[-1]); m = len(P) - 1; P = [V((x * (x0 + p.x * k), y + p.y * k, z + p.z * k)) for p in P]; R = [.135 * k * (1 - (i / m) ** 1.35) ** .85 * (1.05 if i % 2 == 0 else .97) + .004 for i in range(m + 1)]; K.tube(HEAD, P, R, H, 'inkp', seg=12)
        for i in range(0, m - 2, 2): d = (P[i + 1] - P[i]).normalized(); e = V((0, 1, 0)).rotation_difference(d).to_euler(); K.ring(HEAD, P[i], R[i] * 1.0, R[i] * .05, rgb('0b0c0e'), 'inkb', rot=[math.degrees(q) for q in e], seg=14, rs=5)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1


# ================================================================ ビースト：金狼王
WF = dict(BF=rgb('9c9ea4'), BG_=rgb('f0f0f0'), BD=rgb('7f8188'), CY=rgb('dff2ff')); KB = mk('15161b', '4d515d', .45, .34); GH = (rgb('d6942a'), rgb('f2bd48'), rgb('ffdf80'))
_bl = b3_a.blade
def W2(): return pal(b3_a, blade=lambda K, p, P, s, w, th, ly: _bl(K, p, P, s, w, th, (rgb('6f8fb8'), 1, rgb('ffffff'))), **WF)
def silver(K):
    """黒い 狼の 毛の しつかんを、白銀・金の 毛に かえる"""
    for p, L in K.objs.items():
        for o in L:
            if o['kind'] == 'inkfur': c = o.data.color_attributes['Col'].data[0].color; o['kind'] = 'inkgfur' if c[0] > c[2] * 1.6 else 'inksfur'
            elif o['kind'] == 'inkfur2': o['kind'] = 'inksfur2'
def gtuft(K, p, b, d, ln, r, bend=(0, 0, 0)): b3_a.tuft(K, p, b, d, ln, r, GH[K.rnd.randrange(3)], bend)
def w_fore(K, s=1):
    with W2(): farm(K, b3_a.bf, 'inkfur', .95 * s)
    g = lambda y, r: (y, r * s, (r + .025) * s, 1.5, 0, 2.5); K.loft(LA, [g(.0, .31), g(-.22, .335), g(-.5, .3), g(-.74, .27)], KB, 'inkm', seg=26, sub=2, bevel=.012)
    band(K, LA, -.03, .05, .345 * s, .37 * s, 1.5); band(K, LA, -.77, -.69, .295 * s, .32 * s, 1.5); band(K, LA, -.36, -.31, .335 * s, .36 * s, 1.5)
    gp(K, LA, [(-.17, .2), (.17, .2), (.2, .0), (.1, -.24), (-.1, -.24), (-.2, .0)], .06, side(1.5 + .325 * s, -.2, 0) @ Matrix.Scale(s, 4), KB, w=.035)
    for y, l, r in ((.0, .52, .115), (-.24, .36, .09), (-.46, .28, .075)): b = V((1.5 + .27 * s, y, .2 * s)); K.horn(LA, b, b + V((.62, .85, .3)).normalized() * l * s, r * s, au, 'inkgold', n=5, seg=9, bend=(.05, -.02, 0))
    b = K.surf(LA)
    for y in (-.1, -.28, -.52): slash(K, LA, [(1.28, y + .06, -.6), (1.55, y, -.6), (1.86, y - .02, -.4)], .045 * s, b)
def w_hand(K, s=1):
    with W2(): b3_a.bs_hand(K, s)
def w_shin(K, s=1):
    with W2(): calf(K, b3_a.bf, 'inkfur', 1.08 * s)
    M = lambda y, z: T_(.5, y, kz(z, s)) @ Matrix.Scale(s, 4); g = lambda y, r, z=.01: (y, r * s, (r + .02) * s, .5, z, 2.5)
    K.loft(LL, [g(-2.04, .27), g(-2.3, .28), g(-2.64, .23)], KB, 'inkm', seg=26, sub=2, bevel=.012); band(K, LL, -2.07, -2.0, .295 * s, .315 * s, .5); band(K, LL, -2.67, -2.6, .25 * s, .275 * s, .5)
    gp(K, LL, HEXP, .14, M(-1.84, -.25), KB); gp(K, LL, [(-.12, .26), (.12, .26), (.17, .06), (.09, -.3), (-.09, -.3), (-.17, .06)], .08, M(-2.34, -.27), KB)
def w_foot(K, s=1):
    with W2(): b3_a.bs_foot(K, s)
    for o in K.objs[FOOT]:
        if o['kind'] == 'clean': K.paint(o, rgb('e9e2cc'))
SPW = (((.15, 1, -.1), .56, .13), ((.62, 1, .3), .36, .1), ((1, .55, -.1), .44, .11))
def gem6(K, p, c, r): gp(K, p, [(r * 1.5 * math.cos(D_(a + 30)), r * 1.5 * math.sin(D_(a + 30))) for a in range(0, 360, 60)], .1, T_(*c), au, 'inkgold', .02); K.slab(p, [(r * math.cos(D_(a + 30)), r * math.sin(D_(a + 30))) for a in range(0, 360, 60)], .1, 1, 'skin', T_(c[0], c[1], c[2] - .045), bevel=.012, neon=True)
def gmane(K, k=1, dy=0):
    for r_, (y, rx, rz, ln, n) in enumerate(((1.2, .32, .3, .56, 18), (1.08, .46, .36, .58, 22), (.94, .58, .38, .54, 22))):
        for i in range(n):
            a = i * math.tau / n + r_ * .15; f = math.sin(a) < -.3; d = V((math.cos(a), -.35 if not f else -.8, math.sin(a) + .25)); gtuft(K, CHEST, (math.cos(a) * rx * k, y + dy - (.06 if f else 0), .04 + math.sin(a) * rz * k), d, ln * (.6 if f else 1.0), .13, (0, .05, 0))
    for i in range(10): t = i / 9; gtuft(K, CHEST, (.12 * (-1) ** i * k, .86 + dy - 1.1 * t, (.4 - .05 * t) * k + .04), (.35 * (-1) ** i, -.5, 1), .5 - .12 * t, .13, (0, .05, 0))


@reg('beast2', 'eaf8ff', 33000)
def beast2(K):
    with W2():
        bf = b3_a.bf; bod(K, bf, 'inkfur', .86, .9, .86, .86, sj=.76); hip2(K, bf, 'inkfur', .84, .9); uarm(K, bf, 'inkfur', .9, 1.44); thigh(K, bf, 'inkfur', .96); b3_a.tail2(K, 1.0)
        for D in (K.neon.get(HIP, []),): [bpy.data.objects.remove(o) for o in D]
        K.neon.pop(HIP, None)
    w_fore(K, .82); w_hand(K, .96); w_shin(K, .88); w_foot(K, 1.0)
    for o in K.objs[HIP]:
        if o['kind'] == 'inkfur': o['kind'] = 'inkfur'
    for x in (1, -1):   # むねの 黒い いた
        gp(K, CHEST, [(.1, .1), (.2, .3), (.62, .36), (.82, .12), (.74, -.16), (.42, -.24), (.14, -.12)], .1, T_(0, .52, -.55) @ RY(x * -12) @ X_(x), KB, up=.05)
    gem6(K, CHEST, (0, .5, -.64), .1)
    b = K.surf(CHEST, 0)
    for x in (1, -1): slash(K, CHEST, [(x * .72, .16, -.2), (x * .52, -.06, -.6), (x * .34, -.1, -.7)], .05, b); slash(K, CHEST, [(x * .62, -.06, -.3), (x * .46, -.26, -.6), (x * .32, -.28, -.6)], .042, b); slash(K, CHEST, [(x * .7, .2, .5), (x * .42, .02, .6), (x * .18, .06, .6)], .048, b)
    b = K.surf(UA); slash(K, UA, [(1.2, .3, -.5), (1.5, .2, -.5), (1.9, .24, -.1)], .055, b); slash(K, UA, [(1.3, .08, -.5), (1.6, .0, -.4), (1.86, .04, .0)], .045, b)
    b = K.surf(UL); slash(K, UL, [(.42, -1.06, -.6), (.75, -1.16, -.5), (1.0, -1.32, -.05)], .055, b); slash(K, UL, [(.46, -1.28, -.6), (.78, -1.38, -.4), (.98, -1.54, .0)], .05, b); slash(K, UL, [(.6, -1.5, -.5), (.82, -1.56, -.3), (.94, -1.7, .1)], .04, b)
    pad(K, .96, (1.46, .72, 0), -18, KB, 'inkm', n=3, spikes=SPW, r=.45); gmane(K)
    belt(K, -.72, -.56, .54, .4, au, 'inkgold'); gp(K, HIP, [(-.2, .12), (.2, .12), (.17, -.3), (0, -.56), (-.17, -.3)], .09, T_(0, -.76, -.42), KB); gp(K, HIP, [(-.2, .12), (.2, .12), (.15, -.26), (-.15, -.26)], .07, T_(0, -.76, .42), KB)
    silver(K); glowpaint(K, WF['CY'], .05, .4)


@reg('g_beast2', 'eaf8ff', 24000)
def g_beast2(K):
    w_fore(K, 1.24); w_hand(K, 1.12); w_shin(K, 1.34); w_foot(K, 1.3); C = CHEST
    pad(K, 1.14, (1.52, .84, 0), -14, KB, 'inkm', n=3, spikes=SPW); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), KB, 'inkm', bevel=.06)
    for x in (1, -1):
        gp(K, C, [(.12, .12), (.24, .34), (.7, .42), (.98, .26), (.96, -.08), (.62, -.3), (.18, -.2)], .13, T_(0, .5, -.57) @ X_(x), KB, w=.05); gp(K, C, [(.03, .4), (.6, .44), (.96, .24), (.78, -.2), (.03, -.36)], .11, T_(0, .48, .56) @ X_(x), KB, w=.05)
        with W2(): b3_a.ear(K, x, (.4, 2.06, .02), 1.25, (.1, -.25, -.22))
        for i in range(6): gtuft(K, HEAD, (x * (.1 + .09 * i), 2.08 - .03 * i, .0 + .03 * i), (x * .3, .8, .7), .4, .12)
    gem6(K, C, (0, .48, -.66), .14)
    for r_, (y, rx, rz, ln, n) in enumerate(((1.1, .72, .5, .42, 20), (.98, .9, .56, .46, 24))):
        for i in range(n): a = i * math.tau / n + r_ * .13; f = math.sin(a) < -.3; gtuft(K, C, (math.cos(a) * rx, y, math.sin(a) * rz), (math.cos(a) * .7, -.6 if f else -.4, math.sin(a) * .7), ln * (.75 if f else 1.1), .16, (math.cos(a) * .07, .03, math.sin(a) * .07))
    K.loft(C, [(.86, .92, .53, 0, 0, 4), (1.02, .78, .5, 0, 0, 3.4), (1.14, .56, .42, 0, 0, 2.8)], GH[1], 'inkwfur', seg=30)
    for i in range(16): a = D_(-10 + 200 * i / 15); gtuft(K, HEAD, (math.cos(a) * .55, 2.06 - .2 * (i % 3), math.sin(a) * .58), (math.cos(a) * .7, .3, math.sin(a) * .8), .42, .15)
    gp(K, HEAD, [(0, .26), (.13, .02), (0, -.2), (-.13, .02)], .1, T_(0, 2.1, -.64) @ RX(12), au, 'inkgold', .03, rk='inkgold'); K.loft(HEAD, [(1.92, .625, .635, 0, .0, 4), (2.02, .62, .63, 0, .0, 4)], KB, 'inkm', seg=30, sub=1, bevel=.015)
    belt(K, -.84, -.64, 1.05, .57, au, 'inkgold', 5); gp(K, HIP, [(-.28, .1), (.28, .1), (.24, -.34), (0, -.66), (-.24, -.34)], .1, T_(0, -.76, -.6), KB, w=.05)
    with W2(): b3_a.tail2(K, 1.05, 1.1); [bpy.data.objects.remove(o) for o in K.neon.get(HIP, [])]; K.neon.pop(HIP, None)
    silver(K); glowpaint(K, WF['CY'], .05, .4)


# ================================================================ アイス：氷の騎士王
NV = dict(IU=rgb('1b2a48'), IUH=rgb('3c5888')); ST = mk('27426f', '7ea6d0', .4, .42); STD = mk('16233d', '3b557f'); ICR = mk('8fc6e4', 'e9fbff', .4, .55); BRN = mk('3b2418', '7a5238')
ish, isp = b3_b.ish, b3_b.isp
NVC = mk('1b2a48', '3c5888', .4, .35)
def ip(K, p, P, th, M, w=.035, up=.045, col=None): return gp(K, p, P, th, M, col or ST, 'inkm', w, ICR, 'inkice', up)
def strap(K, p, y, r, cx, h=.05): K.loft(p, [(y - h, r, r * 1.05, cx, 0), (y + h, r, r * 1.05, cx, 0)], BRN, 'inkcl', seg=22, sub=1, bevel=.012)
def i2_fore(K, s=1):
    farm(K, NVC, 'ink', .86 * s); g = lambda y, r: (y, r * s, (r + .025) * s, 1.5, 0, 2.5); K.loft(LA, [g(.0, .29), g(-.3, .31), g(-.72, .26)], ST, 'inkm', seg=24, sub=2, bevel=.012)
    K.loft(LA, [g(-.76, .285), g(-.68, .29)], ICR, 'inkice', seg=24, sub=1, bevel=.014); M = side(1.5 + .31 * s, -.24, 0) @ Matrix.Scale(s, 4)
    ip(K, LA, [(-.17, .06), (-.13, .3), (-.05, .2), (0, .44), (.06, .22), (.13, .34), (.17, .06), (.13, -.34), (0, -.42), (-.13, -.34)], .08, M, .04)
    for y, z, d, l, w in ((.02, .0, (.35, 1, 0), .58, .12), (-.04, .17, (.5, 1, .3), .42, .09), (-.04, -.17, (.5, 1, -.3), .42, .09), (-.3, .1, (.9, .8, .2), .3, .08)): isp(K, LA, (1.5 + .28 * s, y, z * s), d, l * s, w * s)
def i2_hand(K, s=1): fist2(K, STD, 'ink', 1.14 * s); [K.box(HAND, (1.5 + .23 * s, -.8 - .3 * s, z * s), (.08 * s, .2 * s, .13 * s), ST, 'inkm', bevel=.03) for z in (-.25, -.085, .08, .235)]; ip(K, HAND, [(-.24, .12), (.24, .12), (.26, -.06), (0, -.16), (-.26, -.06)], .06, side(1.5 + .21 * s, -.8 - .06 * s, 0) @ Matrix.Scale(s, 4), .03)
def i2_shin(K, s=1):
    calf(K, NVC, 'ink', .9 * s); M = lambda y, z: T_(.5, y, kz(z, s)) @ Matrix.Scale(s, 4); g = lambda y, r, z=.01: (y, r * s, (r + .02) * s, .5, z, 2.5)
    K.loft(LL, [g(-2.0, .26), g(-2.3, .275), g(-2.72, .22)], ST, 'inkm', seg=24, sub=2, bevel=.012); K.loft(LL, [g(-2.76, .245), g(-2.68, .25)], ICR, 'inkice', seg=24, sub=1, bevel=.014)
    ip(K, LL, [(-.17, .2), (-.05, .24), (0, .32), (.05, .24), (.17, .2), (.23, .0), (.13, -.22), (0, -.3), (-.13, -.22), (-.23, .0)], .15, M(-1.84, -.24)); ip(K, LL, [(-.12, .2), (0, .12), (.12, .2), (.17, .06), (.1, -.32), (0, -.42), (-.1, -.32), (-.17, .06)], .1, M(-2.3, -.27))
    for x, y, z, d, l in ((0, -1.9, -.3, (0, 1, -.4), .3), (.24, -1.95, .0, (.6, 1, 0), .36), (.2, -2.2, .1, (.8, 1, .3), .28), (-.2, -2.05, .0, (-.5, 1, 0), .26)): isp(K, LL, (.5 + x * s, y, z * s), d, l * s, .075 * s)
def i2_foot(K, s=1):
    boot2(K, ST, 'inkm', 1.06 * s, rgb('0e1626'))
    for z, y in ((-.2, -2.7), (-.42, -2.78)): K.tube(FOOT, [(.5 - .24 * s, y - .12, z * s + .02), (.5, y, z * s - .02), (.5 + .24 * s, y - .12, z * s + .02)], [.03, .04, .03], ICR, 'inkice', seg=6)
def icepad(K, s, c, tilt):
    M = pad(K, s, c, tilt, ST, 'inkm', ICR, 'inkice', 2, r=.5, step=.17); i = cnt(K, UA)
    for (x, y, z), d, l, w in (((.02, .3, 0), (.1, 1, .05), .82, .17), ((.2, .26, -.16), (.5, 1, -.35), .56, .13), ((.2, .26, .18), (.5, 1, .35), .6, .13), ((-.18, .28, -.12), (-.3, 1, -.2), .42, .1), ((-.18, .28, .14), (-.25, 1, .3), .46, .1), ((.36, .12, 0), (1, .6, 0), .5, .13), ((.32, .08, -.28), (.8, .6, -.7), .4, .1), ((.32, .08, .28), (.8, .6, .7), .4, .1), ((0, .22, -.34), (0, .7, -.9), .34, .09), ((0, .22, .34), (0, .7, .9), .34, .09)): isp(K, UA, (x, y, z), d, l, w, 6)
    for q, r in (((.05, .24, 0), (.36, .16, .38)), ((.3, .1, 0), (.18, .16, .32))): ish(K, UA, q, r, 20)
    new(K, UA, i, None, M)
    i = cnt(K, UA); K.slab(UA, [(.15 * math.cos(D_(a)), .15 * math.sin(D_(a))) for a in range(0, 360, 60)], .1, ICR, 'inkice', T_(-.12, -.06, -.55), bevel=.02); K.slab(UA, [(.09 * math.cos(D_(a)), .09 * math.sin(D_(a))) for a in range(0, 360, 60)], .14, STD, 'inkm', T_(-.12, -.06, -.555), bevel=.02); new(K, UA, i, None, M)
def icegem(K, c, k=1):
    x, y, z = c; M = T_(x, y, z) @ Matrix.Scale(k, 4); ip(K, CHEST, [(0, .24), (.14, .08), (.12, -.12), (0, -.26), (-.12, -.12), (-.14, .08)], .08, M, .035); K.slab(CHEST, [(0, .16), (.08, .05), (.07, -.08), (0, -.17), (-.07, -.08), (-.08, .05)], .1, 1, 'skin', M @ T_(0, 0, -.04), bevel=.01, neon=True)
    for q in (1, -1):
        for P in ([(.12, .06, 0), (.24, .12, 0), (.32, .26, .01)], [(.14, -.02, 0), (.28, .0, .0), (.4, .1, .02)], [(.12, -.12, 0), (.22, -.16, 0), (.3, -.08, .01)]): K.tube(CHEST, [M @ V((q * a, b, d)) for a, b, d in P], [.034 * k, .036 * k, .006], ICR, 'inkice', seg=5)
def tasset(K, k, z, w, col, rim, rk, kind='inkm', n=3):
    """こしの 両わきを つつむ かさねた 板（下へ ひらく）"""
    for x in (1, -1):
        for a, ww in ((-52, w * 1.25), (-4, w * 1.3)):
            q = D_(a); o = V((math.cos(q) * x, 0, math.sin(q)))
            for j in range(n): c = V((o.x * (.57 + .045 * j) * k, -.78 - .155 * j, o.z * (.43 + .045 * j) * k)); gp(K, HIP, [(-ww, .12), (ww, .12), (ww * 1.06, -.08), (0, -.14), (-ww * 1.06, -.08)], .06, face(c, -(o + V((0, .22, 0)))) , col, kind, .028, rim, rk, .03)


@reg('ice2', 'cdf4ff', 33000)
def ice2(K):
    C = CHEST; u = NVC; bod(K, u, 'ink', .86, .88, .84, .86, sj=.76); hip2(K, u, 'ink', .86, .9); uarm(K, u, 'ink', .98); thigh(K, u, 'ink', 1.0)
    K.loft(C, [(-.32, .55, .42), (-.05, .62, .45), (.3, .76, .48), (.62, .84, .46), (.86, .62, .4), (.98, .46, .36)], ST, 'inkm', seg=28)
    for x in (1, -1): ip(K, C, [(.02, .34), (.3, .4), (.66, .36), (.8, .16), (.72, -.12), (.42, -.26), (.02, -.34)], .15, T_(0, .5, -.5) @ RY(x * -15) @ X_(x), .035, .04); ip(K, C, [(.05, .36), (.5, .4), (.76, .2), (.62, -.2), (.05, -.42)], .1, T_(0, .46, .42) @ RY(x * 12) @ X_(x), .035, .03)
    for i, y in enumerate((-.16, -.36, -.56)): ip(K, C, [(-.4 + .02 * i, .1), (0, .02), (.4 - .02 * i, .1), (.36 - .02 * i, -.06), (0, -.15), (-.36 + .02 * i, -.06)], .1, T_(0, y, -.4 + .015 * i), .03, .03)
    K.loft(C, [(.92, .48, .42, 0, 0), (1.1, .44, .4, 0, .02), (1.2, .4, .37, 0, .03)], ST, 'inkm', seg=26, arc=(-70, 250), th=.06); K.loft(C, [(1.17, .41, .38, 0, .03), (1.24, .4, .37, 0, .03)], ICR, 'inkice', seg=26, arc=(-70, 250), th=.08, sub=1); icegem(K, (0, .46, -.68), 1.05)
    for y, r in ((.18, .25), (-.02, .23)): strap(K, UA, y, r, 1.49)
    icepad(K, 1.0, (1.45, .74, 0), -17); strap(K, UL, -1.5, .285, .49); strap(K, UL, -1.62, .27, .49, .03)
    belt(K, -.72, -.57, .54, .41, BRN, 'inkcl'); [K.ball(HIP, (math.cos(D_(a)) * .54, -.645, math.sin(D_(a)) * .41), .04, ICR, 'inkice', u=8, v=6) for a in range(20, 380, 30)]
    tasset(K, 1, .4, .17, ST, ICR, 'inkice')
    c = lambda q, n: lerp(rgb('8fc6e4'), rgb('20365e'), (q.y + 1.9) * 1.1); cloth(K, HIP, .19, .24, -.7, 1.15, -.4, -.12, c, 'inkw', .28, seed=4); cloth(K, HIP, .3, .4, -.7, 1.0, .38, .16, c, 'inkw', .3, seed=6)
    for i in range(3): ip(K, HIP, [(-.18, .08), (0, .0), (.18, .08), (.18, -.08), (0, -.18), (-.18, -.08)], .07, T_(0, -.86 - .18 * i, -.45 - .02 * i), .03, .03)
    ish(K, HIP, (0, -.66, -.46), (.17, .19, .11), 18); [isp(K, HIP, (x * .1, -.6, -.46), (x, .8, -.1), .2, .06) for x in (1, -1)]
    i2_fore(K, .98); i2_hand(K, .98); i2_shin(K, .98); i2_foot(K, .98)


def icecrown(K, y, r, k=1, cz=0):
    n0 = cnt(K, HEAD); K.loft(HEAD, [(y - .07 * k, r, r * 1.08, 0, cz), (y + .06 * k, r * 1.03, r * 1.1, 0, cz)], ICR, 'inkice', seg=26, sub=1, bevel=.015)
    for i in range(14):
        a = D_(-90 + i * 360 / 14); q = 1.05 if i == 0 else .74 if i % 2 == 0 else .5; b = V((math.cos(a) * r, y, cz + math.sin(a) * r * 1.08)); M = at(b, (math.sin(a), 0, -math.cos(a)), (math.cos(a) * .12, 1, math.sin(a) * .12), (math.cos(a), 0, math.sin(a))); w = (.15 if q > .5 else .125) * k; K.slab(HEAD, [(-w, 0), (-w * .75, .16 * q * k), (0, .74 * q * k), (w * .75, .16 * q * k), (w, 0), (0, -.12 * k)], .09 * k, b3_b.ic, 'inkice', M, bevel=.022, seg=1)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1


@reg('g_ice2', 'cdf4ff', 24000)
def g_ice2(K):
    i2_fore(K, 1.4); i2_hand(K, 1.18); i2_shin(K, 1.46); i2_foot(K, 1.34); icepad(K, 1.16, (1.52, .84, 0), -13); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), STD, 'inkm', bevel=.06); C = CHEST
    K.box(C, (0, .2, 0), (1.99, 1.36, 1.06), STD, 'ink', bevel=.06)
    for x in (1, -1): plate(K, C, [(0, .4), (.5, .44), (.94, .34), (.96, .0), (.66, -.26), (0, -.4)], .16, ST, T_(0, .48, -.56) @ X_(x), bevel=.05); ip(K, C, [(.0, .06), (.5, .2), (.9, .52), (.98, .36), (.66, .0), (.34, -.14), (.0, -.2)], .12, T_(0, .16, -.6) @ X_(x), .035); ip(K, C, [(.03, .4), (.6, .44), (.96, .2), (.76, -.24), (.03, -.46)], .13, T_(0, .48, .56) @ X_(x), .05)
    for y in (-.16, -.36): ip(K, C, [(-.62, .1), (0, .02), (.62, .1), (.58, -.06), (0, -.15), (-.58, -.06)], .1, T_(0, y, -.57), .035)
    icegem(K, (0, .46, -.7), 1.3); belt(K, -.82, -.64, 1.05, .57, BRN, 'inkcl', 5); [K.ball(HIP, (x, -.73, -.58), .05, ICR, 'inkice', u=8, v=6) for x in (-.86, -.62, -.38, .38, .62, .86)]
    for x in (1, -1):
        for j in range(3): ip(K, HIP, [(-.24, .1), (.24, .1), (.26, -.1), (0, -.16), (-.26, -.1)], .08, T_(x * .62, -.9 - .17 * j, -.6 - .03 * j) @ RX(-8), .035)
    c = lambda q, n: lerp(rgb('8fc6e4'), rgb('20365e'), (q.y + 1.9) * 1.1); cloth(K, HIP, .24, .28, -.72, 1.05, -.6, -.08, c, 'inkw', .28, seed=4); [ip(K, HIP, [(-.22, .08), (0, .0), (.22, .08), (.22, -.08), (0, -.18), (-.22, -.08)], .07, T_(0, -.96 - .18 * i, -.65 - .01 * i), .03) for i in range(2)]; ish(K, HIP, (0, -.72, -.64), (.22, .22, .12), 18)
    K.loft(HEAD, [(1.3, .625, .635, 0, .03, 4), (1.7, .635, .645, 0, .02, 4), (1.96, .63, .64, 0, .02, 4), (2.12, .56, .58, 0, .03, 3.2), (2.26, .34, .36, 0, .05), (2.3, .1, .1, 0, .05)], ST, 'inkm', seg=28, arc=(142, 398), th=.05); K.loft(HEAD, [(1.92, .625, .635, 0, .02, 4), (2.12, .57, .59, 0, .03, 3.2), (2.26, .34, .36, 0, .05), (2.31, .1, .1, 0, .05)], ST, 'inkm', seg=28); icecrown(K, 2.0, .66, 1.1)


# ================================================================ ボルト：雷神
PU = mk('3a1f94', '9a7cff', .42, .42); PUD = mk('24135c', '5a3cc0'); VB = mk('131219', '3b3a48', .4, .32)
def vp(K, p, P, th, M, w=.035, up=.045, col=None): return gp(K, p, P, th, M, col or PU, 'inkm', w, au, 'inkgold', up)
def v2_fore(K, s=1):
    farm(K, VB, 'ink', .86 * s); g = lambda y, r: (y, r * s, (r + .025) * s, 1.5, 0, 2.4); K.loft(LA, [g(-.12, .3), g(-.4, .295), g(-.76, .25)], PU, 'inkm', seg=26, sub=2, bevel=.012); band(K, LA, -.16, -.03, .325 * s, .35 * s, 1.5, 2.4); band(K, LA, -.78, -.72, .27 * s, .295 * s, 1.5, 2.4); band(K, LA, -.5, -.47, .3 * s, .325 * s, 1.5, 2.4, VB, 'inkm')
    vp(K, LA, [(-.14, .22), (.14, .22), (.19, .04), (.1, -.2), (-.1, -.2), (-.19, .04)], .07, side(1.5 + .3 * s, -.4, 0) @ Matrix.Scale(s, 4)); bolt(K, LA, side(1.5 + .37 * s, -.4, 0) @ Matrix.Scale(s, 4), .56); bolt(K, LA, side(1.5 + .3 * s, .1, .04) @ RZ(-10) @ Matrix.Scale(s, 4), .8, .05)
def v2_hand(K, s=1): fist2(K, PU, 'ink', 1.14 * s)
def v2_shin(K, s=1):
    calf(K, VB, 'ink', .92 * s); M = lambda y, z: T_(.5, y, kz(z, s)) @ Matrix.Scale(s, 4); g = lambda y, r, z=.01: (y, r * s, (r + .02) * s, .5, z, 2.4)
    K.loft(LL, [g(-2.06, .25), g(-2.28, .27), g(-2.52, .24)], PU, 'inkm', seg=24, sub=2, bevel=.012); K.loft(LL, [g(-2.6, .225), g(-2.78, .21)], PU, 'inkm', seg=24, sub=1, bevel=.014); vp(K, LL, HEXP, .14, M(-1.84, -.25)); K.slab(LL, [(-.13, .3), (.13, .3), (.15, -.05), (0, -.34), (-.15, -.05)], .1, PU, 'inkm', M(-2.3, -.24), bevel=.03); bolt(K, LL, M(-2.28, -.31), .72)
def v2_foot(K, s=1): boot2(K, VB, 'ink', 1.04 * s, rgb('0c0b10')); K.loft(FOOT, [(-2.72, .2 * s, .24 * s, .5, .0), (-2.6, .215 * s, .24 * s, .5, .02)], PU, 'inkm', seg=22, sub=1, bevel=.015); K.slab(FOOT, [(-.15, .12), (.15, .12), (.12, -.14), (-.12, -.14)], .06, PU, 'inkm', T_(.5, -2.72, -.3 * s) @ RX(-55) @ Matrix.Scale(s, 4), bevel=.02)
def drums(K, c, R, yaw=22, k=1):
    """せなかの 金の 輪と 5つの 雷だいこ"""
    i, j = cnt(K, CHEST), len(K.neon.get(CHEST, [])); K.ring(CHEST, (0, 0, 0), R, .075 * k, au, 'inkgold', rot=(90, 0, 0), seg=44, rs=8); K.ring(CHEST, (0, 0, -.06 * k), R, .02 * k, GD3, 'inkgold', rot=(90, 0, 0), seg=40, rs=4); q = random.Random(4); A = (-22, 34, 90, 146, 202); WD = mk('5a1f16', '9c4630')
    for a in A:
        a = D_(a); x, y = R * math.cos(a), R * math.sin(a); r = .27 * k; K.tube(CHEST, [(x, y, .17 * k), (x, y, .08 * k), (x, y, -.08 * k), (x, y, -.17 * k)], [r * .92, r, r, r * .92], WD, 'inkcl', seg=22)
        for z in (.15, -.15): K.ring(CHEST, (x, y, z * k), r * .93, .045 * k, au, 'inkgold', rot=(90, 0, 0), seg=24); [K.ball(CHEST, (x + math.cos(D_(b)) * r * .95, y + math.sin(D_(b)) * r * .95, z * 1.25 * k), .02 * k, GD2, 'inkgold', u=6, v=4) for b in range(0, 360, 45)]; bolt(K, CHEST, T_(x, y, z * 1.24 * k), .52 * k, .03)
    for a0, a1 in zip(A, A[1:]):
        P = []
        for m in range(8): t = m / 7; a = D_(a0 + 13 + (a1 - a0 - 26) * t); r = R + (.1, .24, .12, .3, .16, .28, .14, .08)[m] * k + q.uniform(-.02, .02); P.append((r * math.cos(a), r * math.sin(a), q.uniform(-.06, .02)))
        K.tube(CHEST, P, [.012, .024, .02, .026, .02, .024, .02, .01], 1, seg=4, neon=True)
    M = T_(*c) @ RY(yaw); new(K, CHEST, i, None, M); [o.data.transform(M) for o in K.neon[CHEST][j:]]
def vpad(K, s, c, tilt):
    n = len(K.neon.get(UA, [])); M = pad(K, s, c, tilt, PU, 'inkm', n=3, r=.47); K.box(UA, (0, 0, 0), (.01, .01, .01), VB, 'inkm', bevel=0); K.objs[UA].pop()
    for x, z, r_, k in ((.02, -.08, 12, .85), (.2, .16, -14, .7)): bolt(K, UA, M @ T_(x, .56, z) @ RZ(r_) @ RY(30), k, .06)
    for q in (1, -1): K.tube(UA, [M @ V((-.2, -.2, q * .5)), M @ V((-.2, -.2, q * .62))], .07 * s, au, 'inkgold', seg=14, bevel=.02)
def vhair(K, y, r, k=1, z=.0, n=22, seed=3):
    """さかだつ むらさきの かみ：うしろへ ながれる たば"""
    n0 = cnt(K, HEAD); q = random.Random(seed); c = lambda p, nn: lerp(rgb('3b2391'), rgb('a78dff'), (p.y - y) / k * .9 + nn.y * .3 + .2)
    for i in range(n):
        a = i * 2.39996; e = ((i + .5) / n) ** .5; x, zz = math.cos(a) * r * e, math.sin(a) * r * e; d = V((x / r * .55, 1.05 - .35 * e, .5 + .4 * zz / r)); l = (.62 + .28 * q.random() - .12 * e) * k; b = V((x, y - .2 * e * e * r, z + zz)); K.horn(HEAD, b, b + d.normalized() * l, .15 * k, c, 'inkp', n=6, seg=6, bend=(x * .2, .1 * k, -.08 * k))
    for o in K.objs[HEAD][n0:]: o['fix'] = 1
def vhorns(K, y, x0, z, k=1):
    n0 = cnt(K, HEAD)
    for x in (1, -1): K.tube(HEAD, [(x * x0, y, z + .06), (x * (x0 + .02), y, z)], .13 * k, au, 'inkgold', seg=14, bevel=.02); P = [V((x * (x0 + a * k), y + b * k, z + c * k)) for a, b, c in ((0, 0, 0), (.09, .02, -.1), (.2, .12, -.16), (.25, .3, -.16), (.22, .5, -.1), (.13, .68, -.02))]; K.tube(HEAD, P, [.1 * k, .105 * k, .095 * k, .075 * k, .045 * k, .004], au, 'inkgold', seg=10)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1


@reg('volt2', 'f0eaff', 33000)
def volt2(K):
    C = CHEST; bod(K, VB, 'ink', .84, .84, .8, .86, sj=.75); hip2(K, VB, 'ink', .84, .88); uarm(K, VB, 'ink', .94); thigh(K, VB, 'ink', .98)
    # むらさきの むねあて（筋肉の かたち）と 金の いなずま
    i = cnt(K, C)
    for x in (1, -1):
        K.ball(C, (x * .34, .52, -.32), (.36, .3, .22), PU, 'ink', u=20, v=14); [K.box(C, (x * .16, y, -.4), (.28, .2, .16), PU, 'ink', bevel=.06, seg=3) for y in (.14, -.1, -.34)]; K.ball(C, (x * .42, .1, -.28), (.16, .34, .16), PU, 'ink', rot=(0, 0, x * -16))
    L = K.objs[C][i:]; rest = K.objs[C][:i]; K.objs[C] = L; sculpt(K, C, .022); K.objs[C] = rest + K.objs[C]
    b = K.surf(C)
    for x in (1, -1):
        K.vein(C, [(x * .06, .86, -.7), (x * .4, .86, -.6), (x * .68, .62, -.6), (x * .62, .3, -.7), (x * .5, -.0, -.7), (x * .4, -.3, -.7), (x * .34, -.56, -.6)], .024, au, neon=False, taper=False, kind='inkgold', bvh=b, seg=5); K.slab(C, [(.3, .16), (.0, .1), (.08, .02), (-.18, -.1), (.12, -.04), (.06, .04)], .05, au, 'inkgold', T_(x * .52, .7, -.57) @ RY(-x * 24) @ X_(x), bevel=.01)
        K.vein(C, [(x * .74, .3, -.3), (x * .6, -.1, -.4), (x * .5, -.6, -.4)], .02, au, neon=False, taper=False, kind='inkgold', bvh=b, seg=5); K.vein(C, [(x * .1, .95, .6), (x * .5, .6, .6), (x * .4, .1, .6), (x * .2, -.6, .5)], .02, au, neon=False, taper=False, kind='inkgold', bvh=b, seg=5)
    bolt(K, C, T_(0, .24, -.62), 1.25, .08); K.loft(C, [(.9, .5, .4, 0, 0), (1.06, .38, .34, 0, .02), (1.14, .34, .32, 0, .02)], VB, 'ink', seg=24); drums(K, (0, 1.24, .92), 1.24)
    vpad(K, .98, (1.45, .74, 0), -18); band(K, UA, -.12, -.02, .245, .265, 1.5, 2, PU, 'inkm')
    belt(K, -.72, -.56, .53, .4, PU, 'inkm'); belt(K, -.66, -.62, .545, .415, au, 'inkgold'); vp(K, HIP, [(-.18, .08), (-.1, .13), (.1, .13), (.18, .08), (.18, -.08), (.1, -.13), (-.1, -.13), (-.18, -.08)], .12, T_(0, -.64, -.42), .03)
    tasset(K, 1, .36, .18, PU, au, 'inkgold'); cl = lambda q, n: lerp(rgb('24135c'), rgb('8364f0'), .5 + n.z * -.2 + .4 * math.sin(q.x * 30)); cloth(K, HIP, .2, .3, -.7, 1.0, -.4, -.12, cl, 'ink', .1, seed=2, fold=.06); cloth(K, HIP, .24, .34, -.7, .9, .38, .14, cl, 'ink', .1, seed=3, fold=.06)
    v2_fore(K, .96); v2_hand(K, .98); v2_shin(K, .98); v2_foot(K, .98)


@reg('g_volt2', 'f0eaff', 25000)
def g_volt2(K):
    v2_fore(K, 1.42); v2_hand(K, 1.2); v2_shin(K, 1.5); v2_foot(K, 1.34); C = CHEST; vpad(K, 1.16, (1.52, .84, 0), -13); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), VB, 'ink', bevel=.06)
    K.box(C, (0, .2, 0), (1.99, 1.36, 1.05), VB, 'ink', bevel=.05)
    for x in (1, -1):
        vp(K, C, [(.0, .42), (.44, .46), (.86, .24), (.78, -.14), (.5, -.3), (.0, -.34)], .13, T_(0, .46, -.55) @ X_(x), .04); vp(K, C, [(.04, .1), (.46, .13), (.4, -.12), (.04, -.14)], .1, T_(0, -.04, -.55) @ X_(x), .03); vp(K, C, [(.04, .1), (.4, .1), (.34, -.12), (.04, -.14)], .1, T_(0, -.3, -.55) @ X_(x), .03)
        K.slab(C, [(.3, .16), (.0, .1), (.08, .02), (-.18, -.1), (.12, -.04), (.06, .04)], .05, au, 'inkgold', T_(x * .58, .68, -.65) @ X_(x), bevel=.01); vp(K, C, [(.03, .4), (.6, .44), (.94, .2), (.76, -.24), (.03, -.46)], .12, T_(0, .46, .55) @ X_(x), .05)
        for j in range(3): vp(K, HIP, [(-.24, .1), (.24, .1), (.26, -.1), (0, -.16), (-.26, -.1)], .08, T_(x * .62, -.9 - .17 * j, -.6 - .03 * j) @ RX(-8), .035)
    bolt(K, C, T_(0, .3, -.66), 1.5, .08); drums(K, (0, 1.26, 1.0), 1.3, 22, 1.05)
    belt(K, -.84, -.62, 1.05, .57, PU, 'inkm', 5); belt(K, -.75, -.7, 1.07, .59, au, 'inkgold', 5); vp(K, HIP, [(-.26, .1), (-.14, .17), (.14, .17), (.26, .1), (.26, -.1), (.14, -.17), (-.14, -.17), (-.26, -.1)], .13, T_(0, -.73, -.6), .04)
    cl = lambda q, n: lerp(rgb('24135c'), rgb('8364f0'), .5 + n.z * -.2 + .4 * math.sin(q.x * 30)); cloth(K, HIP, .24, .32, -.74, .95, -.6, -.1, cl, 'ink', .1, seed=2, fold=.05)
    K.loft(HEAD, [(1.9, .63, .64, 0, .02, 4), (2.02, .625, .635, 0, .02, 4)], PU, 'inkm', seg=30, sub=1, bevel=.015); K.loft(HEAD, [(1.945, .645, .655, 0, .0, 4), (1.985, .645, .655, 0, .0, 4)], 1, 'skin', seg=20, arc=(25, 155), th=.03, sub=1, neon=True); vhair(K, 2.12, .5, 1.05, .06, 24); vhorns(K, 2.04, .34, -.62, 1.05)
    for x in (1, -1): K.tube(HEAD, [(x * .58, 1.66, .02), (x * .7, 1.66, .02)], .16, au, 'inkgold', seg=20, bevel=.03)
