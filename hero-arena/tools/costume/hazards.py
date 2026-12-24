"""ステージの 仕掛けの 形（牛・狼・歯車・金棒・手裏剣・プレス・つらら・看板・岩・いばら・水晶・電極・電熱線・矢じるし）。使い方: python3 hazards.py 出力フォルダ
むき：x 前, y 上, z 手前。足もと（または まん中）が 原点"""
import os, random
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'items.py'), encoding='utf-8').read().split('# ---- 回復')[0])
rd = random.Random(7); pi = math.pi; tau = 2 * pi
def S(x, y, z): return Matrix.Diagonal((x, y, z, 1))
def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
soft = lambda a, b=None, k=.62: (lambda c, n: tuple((b or shade(a, k))[i] + (a[i] - (b or shade(a, k))[i]) * round(max(0, min(1, n.y * .5 + .62)) * 4) / 4 for i in range(3)))
def blob(b, c, r, col, rot=None): m = T(c); m = m @ rot if rot else m; big = max(r) > 1; return b.add(*ball(1, 34 if big else 18, 24 if big else 12), col, m @ S(*r))
# ---- 牛（あばれ牛）
CR, BK, PK, HO, HF = rgb('fbf4e6'), rgb('2a2430'), rgb('f2a0a0'), rgb('ece0c0'), rgb('3a3038')
spots = [(V((.9, 3.1, .9)), .75), (V((-1.2, 3.0, .7)), .95), (V((-1.9, 2.3, .8)), .5), (V((.2, 2.2, 1.1)), .5), (V((-.4, 3.6, 0)), .6), (V((-.9, 2.9, -.9)), .8), (V((1.1, 2.6, -1)), .6)]
def cow(c, n):
    k = round((.72 + .28 * max(0, min(1, n.y * .5 + .7))) * 8) / 8
    return shade(BK if any((c - p).length < r for p, r in spots) else CR, k)
b = B(); blob(b, (-.9, 2.6, 0), (1.75, 1.15, 1.08), cow); blob(b, (.75, 2.85, 0), (1.35, 1.35, 1.15), cow); blob(b, (1.7, 3.05, 0), (.95, .85, .8), cow)
blob(b, (2.65, 2.65, 0), (.85, .72, .68), soft(BK), R(-24, 'Z')); blob(b, (3.3, 2.28, 0), (.48, .44, .54), soft(PK), R(-20, 'Z'))
for s in (1, -1):
    b.add(*tube([(2.5, 3.15, s * .5), (2.55, 3.3, s * 1.0), (2.85, 3.6, s * 1.32), (3.35, 3.95, s * 1.3)], [.24, .22, .15, .02], 10), lambda c, n: HO if c.x < 3 else HF)
    blob(b, (2.2, 3.05, s * .95), (.2, .16, .42), soft(BK), R(s * -24, 'X')); blob(b, (3.72, 2.32, s * .22), (.07, .11, .09), rgb('7a3038'))
    b.add(*slab([(-.26, -.05), (.24, -.14), (.24, .1), (-.26, .3)], .05, .03), BK, T((3.02, 3.1, s * .46)) @ R(s * 30, 'Y'))   # おこった まゆ
    blob(b, (3.0, 2.92, s * .5), (.16, .15, .1), WHITE); blob(b, (3.08, 2.91, s * .57), (.075, .1, .06), rgb('d02020'))
b.add([(x * 1, z, y) for x, y, z in torus(.26, .055, 24, 8)[0]], torus(.26, .055, 24, 8)[1], GOLD, T((3.75, 1.98, 0)) @ R(90, 'Y'))
b.add(*tube([(-2.5, 3.1, 0), (-3.0, 3.5, 0), (-3.5, 3.4, .1), (-3.9, 2.9, .2)], [.12, .09, .07, .07], 8), CR); blob(b, (-4.0, 2.7, .22), (.2, .34, .2), BK, R(-20, 'Z')); b.done('Bull')
b = B(); b.add(*tube([(0, 0, 0), (.05, -.8, 0), (-.05, -1.5, 0)], [.42, .27, .2], 12), soft(CR)); b.add(*lathe([(.001, -1.4), (.22, -1.4), (.27, -1.85), (.001, -1.85)], 12), HF, T((-.05, 0, 0))); b.done('BullLeg')
# ---- 狼
W1, W2 = rgb('3b4258'), rgb('7f8aa6')
fur = lambda c, n: soft(W2)(c, n) if c.y < 1.75 and n.y < .1 else soft(W1)(c, n)
b = B(); blob(b, (-.7, 2, 0), (1.35, .72, .62), fur); blob(b, (.6, 2.15, 0), (1.0, .92, .74), fur); blob(b, (1.45, 2.65, 0), (.62, .6, .5), fur, R(20, 'Z')); blob(b, (1.95, 2.9, 0), (.56, .47, .48), fur)
b.add(*tube([(2.1, 2.86, 0), (2.6, 2.74, 0), (2.92, 2.68, 0)], [.34, .23, .12], 12), soft(W2)); blob(b, (2.96, 2.76, 0), (.1, .09, .1), BK); b.add(*tube([(2.1, 2.58, 0), (2.5, 2.4, 0), (2.76, 2.4, 0)], [.2, .14, .07], 10), soft(W1))
for s in (1, -1):
    b.add([(-.18, 0, -.16), (.2, 0, -.14), (.0, 0, .16), (-.2, .72, 0)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)], W1, T((1.85, 3.2, s * .28)) @ R(s * -8, 'X'))
    for x in (2.45, 2.7): b.add([(-.06, 0, -.04), (.06, 0, -.04), (0, 0, .06), (0, -.2, 0)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)], WHITE, T((x, 2.66, s * .12)))
for i in range(9):   # せなかの 毛
    u = i / 8; x = 1.5 - u * 2.9; y = 3.05 - u * .5; b.add([(-.22, 0, -.2), (.24, 0, 0), (-.22, 0, .2), (-.55, .55 - .2 * u, 0)], [(0, 1, 2), (0, 1, 3), (1, 2, 3), (2, 0, 3)], W1, T((x, y - .12, 0)))
b.add(*tube([(-1.8, 2.1, 0), (-2.3, 2.35, 0), (-2.9, 2.5, 0), (-3.5, 2.4, 0)], [.18, .34, .36, .02], 12), fur); b.done('Wolf')
b = B()
for s in (1, -1): b.add(*slab([(-.13, 0), (.17, -.07), (.14, .05), (-.1, .12)], .03, .01), m=T((2.2, 2.98, s * .43)) @ R(s * 24, 'Y'))
b.done('Wolf_N', True)
b = B(); b.add(*tube([(0, 0, 0), (.1, -.65, 0), (-.08, -1.2, 0), (0, -1.75, 0)], [.32, .19, .12, .12], 10), soft(W1)); blob(b, (.1, -1.78, 0), (.24, .12, .17), W2); b.done('WolfLeg')
# ---- 歯車（じくは Z）。半径 1
def gear(n, r0, r1, d):
    p = []
    for i in range(n):
        for u, r in ((.0, r0), (.2, r0), (.3, r1), (.7, r1), (.8, r0)): a = tau * (i + u) / n; p.append((r * math.cos(a), r * math.sin(a)))
    return p
BR, BR2 = rgb('d9a03c'), rgb('8a5a20')
def ringslab(pts, hole, d):   # あなの あいた 板
    n = len(pts); vs = [(x, y, z) for z in (-d, d) for x, y in pts] + [(x * hole / math.hypot(x, y), y * hole / math.hypot(x, y), z) for z in (-d, d) for x, y in pts]; q = lambda k, i: k * n + i % n
    return vs, [f for i in range(n) for f in ((q(0, i), q(0, i + 1), q(1, i + 1), q(1, i)), (q(2, i), q(2, i + 1), q(3, i + 1), q(3, i)), (q(0, i), q(0, i + 1), q(2, i + 1), q(2, i)), (q(1, i), q(1, i + 1), q(3, i + 1), q(3, i)))]
brass = lambda c, n: BR2 if abs(n.z) < .5 else (BR if math.hypot(c.x, c.y) > .74 else shade(BR, .85))
b = B(); b.add(*ringslab(gear(14, .84, 1, 0), .66, .13), brass); b.add(*ringslab([(.72 * math.cos(tau * i / 40), .72 * math.sin(tau * i / 40)) for i in range(40)], .62, .18), shade(BR, 1.1))
for i in range(6): b.add(*slab([(.12, -.06), (.68, -.09), (.68, .09), (.12, .06)], .07, .02), shade(BR, .8), R(60 * i, 'Z'))
b.add([(x, z, y) for x, y, z in lathe([(.001, -.24), (.2, -.24), (.24, -.2), (.24, .2), (.2, .24), (.001, .24)], 24)[0]], lathe([(0, 0)] * 6, 24)[1], STEEL2)
for i in range(6): a = tau * (i + .5) / 6; b.add(*ball(.045, 8, 6), STEEL, T((.74 * math.cos(a), .74 * math.sin(a), .15)))
b.done('Gear')
# ---- 金棒：先が 下（0）、上へ 4
IR, IR2 = rgb('4a4a58'), rgb('9aa0b4'); b = B()
b.add(*lathe([(.001, 0), (.5, .02), (.62, .14), (.6, .4), (.5, 1.6), (.4, 2.5), (.3, 2.62), (.001, 2.62)], 8), lambda c, n: IR if n.y > -.5 else shade(IR, .7))
for y in (.12, 1.3, 2.4): r = .64 - y * .09; b.add(*lathe([(r - .06, y), (r + .05, y), (r + .05, y + .16), (r - .06, y + .16)], 24), GOLD2)
for k in range(5):
    for i in range(8):
        a = tau * (i + .5 * (k % 2)) / 8; y = .5 + k * .42 + (.1 if k > 1 else 0); r = .6 - y * .085; m = T((r * math.cos(a), y, r * math.sin(a))) @ Matrix.Rotation(-a, 4, 'Y'); b.add([(-.05, .11, .11), (-.05, .11, -.11), (-.05, -.11, -.11), (-.05, -.11, .11), (.2, 0, 0)], [(0, 1, 2, 3), (0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], IR2, m)
b.add(*tube([(0, 2.6, 0), (0, 3.7, 0)], .19, 12), lambda c, n: rgb('c02428') if int(c.y * 9) % 2 else rgb('8c1218')); b.add(*lathe([(.001, 3.66), (.3, 3.66), (.32, 3.8), (.24, 3.92), (.001, 3.94)], 16), GOLD); b.done('Kanabo')
# ---- 手裏剣
P = []
for i in range(4):
    for r, a in ((1, 0), (.36, 30), (.27, 45), (.3, 62)): t = math.radians(90 * i + a); P.append((r * math.cos(t), r * math.sin(t)))
b = B(); vs, fs = ringslab(P, .12, .035); b.add(vs, fs, lambda c, n: rgb('565b72') if (math.degrees(math.atan2(c.y, c.x)) % 90) < 30 else rgb('2c2f42')); b.done('Shuriken')
b = B()
for i in range(4): b.add(*slab([(.36, .02), (1.02, -.012), (1.02, .02), (.5, .13)], .045, .006), m=R(90 * i, 'Z'))
b.done('Shuriken_N', True)
# ---- プレス機：下の 面が 0
YL = rgb('ffc21a'); b = B()
b.add(*slab([(-2, 0), (2, 0), (2, 1.0), (1.7, 1.5), (-1.7, 1.5), (-2, 1.0)], 1.5, .12), lambda c, n: soft(STEEL2)(c, n))
for i in range(8): b.add([(x, y, z) for z in (1.49, 1.56) for x, y in ((-1.9 + i * .475, .12), (-1.66 + i * .475, .12), (-1.36 + i * .475, .62), (-1.6 + i * .475, .62))], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], YL)
b.add(*slab([(-1.92, .1), (1.92, .1), (1.92, .64), (-1.92, .64)], 1.52, .02), BK)
b.add(*lathe([(.001, 1.45), (.62, 1.45), (.62, 1.8), (.42, 1.9), (.42, 9), (.001, 9)], 20), lambda c, n: soft(STEEL)(c, n))
for s in (1, -1): b.add(*lathe([(.2, 1.4), (.2, 3.2), (.13, 3.3), (.13, 9)], 12), STEEL2, T((s * 1.3, 0, 0)))
b.done('Press')
# ---- つらら：先が 下（0）、上 4
def spike(name, L, r0, col, n=7, seed=1, neon=False, up=False):
    q = random.Random(seed); b = B(); K = 6; vs = []
    for k in range(K + 1):
        u = k / K; w = r0 * (u ** .8 if not up else (1 - u) ** .8) + .001; o = (q.uniform(-.08, .08) * r0, q.uniform(-.08, .08) * r0)
        vs += [((w * q.uniform(.82, 1.1)) * math.cos(tau * i / n) + o[0], L * u, (w * q.uniform(.82, 1.1)) * math.sin(tau * i / n) + o[1]) for i in range(n)]
    b.add(vs, [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(K) for i in range(n)] + [tuple(range(n)), tuple(K * n + i for i in range(n))], col); return b
IC = [rgb(h) for h in ('e9fbff', 'b7e9fb', '7fcbf0', '4f9fdc')]
ice = lambda c, n: IC[int((n.x * 7 + n.z * 5 + 40) * 1.7) % 4]
a, d = spike('', 4, .75, ice, 7, 3), spike('', 2.4, .42, ice, 6, 5); a.add(d.v, d.f, ice, T((.72, 1.6, .1))).done('Icicle')
# ---- 水晶の むれ：根もとが 0
VI = [rgb(h) for h in ('e8c8ff', 'bf86ff', '8d4be6', '5d28b4')]; b = B(); c_ = B()
for x, z, L, r, a, e in ((0, 0, 5, .72, 0, 0), (.85, .1, 3.5, .52, -20, 6), (-.9, 0, 3.9, .55, 18, -5), (.35, .7, 2.6, .42, -9, 20), (-.45, .65, 2.2, .38, 14, 22), (1.45, -.2, 2.1, .36, -38, 0), (-1.5, .1, 2.2, .38, 36, 0)):
    n = 6; vs = [(r * .8 * math.cos(tau * i / n), 0, r * .8 * math.sin(tau * i / n)) for i in range(n)] + [(r * math.cos(tau * i / n), L * .72, r * math.sin(tau * i / n)) for i in range(n)] + [(r * .12, L, 0)]
    b.add(vs, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)], (lambda s0: lambda c, n: VI[int(abs(n.x * 5 + n.z * 3 + n.y * 2 + s0) * 1.9) % 4])(rd.random() * 9), T((x, -.4, z)) @ R(a, 'Z') @ R(e, 'X'))
b.done('Geode')
# ---- いばら：地面から まき上がる 太い つる（0〜5）
GR, GR2, TH = rgb('4f9a3a'), rgb('2f6a2c'), rgb('d8506a'); b = B()
for ph, L, R0, w in ((0, 5.2, .42, .42), (2.2, 4.2, .62, .32), (4.3, 3.6, .75, .26)):
    n = 34; Q = [((R0 * (1 - .75 * i / n)) * math.cos(ph + 5.2 * i / n), -.5 + (L + .5) * i / n, (R0 * (1 - .75 * i / n)) * math.sin(ph + 5.2 * i / n)) for i in range(n + 1)]
    b.add(*tube(Q, [w * (1 - .96 * (i / n) ** 1.6) + .01 for i in range(n + 1)], 10), lambda c, n: GR2 if n.y < -.05 else GR)
    for i in range(4, n - 3, 3):
        a = i * 2.4; p = V(Q[i]); d = V((math.cos(a), .35, math.sin(a))).normalized(); w2 = w * (1 - .96 * (i / n) ** 1.6); u = d.cross(V((0, 1, 0))).normalized(); v = d.cross(u); r = .13; b.add([tuple(p + d * w2 * .7 + (u * math.cos(k * tau / 4) + v * math.sin(k * tau / 4)) * r) for k in range(4)] + [tuple(p + d * (w2 + .42))], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], TH)
b.done('Thorn')
# ---- 大岩（半径 1）と 光る ひび
def rock(seed):
    q = random.Random(seed); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1); C = [V((q.gauss(0, 1), q.gauss(0, 1), q.gauss(0, 1))).normalized() for _ in range(17)]; D = [q.uniform(.8, .95) for _ in C]
    vs = [tuple(v.co * min(1.04, min(k / max(.01, v.co.normalized().dot(c)) if v.co.normalized().dot(c) > .5 else 9 for c, k in zip(C, D)))) for v in bm.verts]; fs = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free(); return vs, fs
RK = [rgb(h) for h in ('a89a88', '8b7d6e', '6f6358', '978877')]
b = B(); b.add(*rock(4), lambda c, n: RK[int(abs(n.x * 3.1 + n.y * 5 + n.z * 2.3 + 9)) % 4]); b.done('Rock')
b = B()
for i in range(7):
    a = rd.uniform(0, tau); e = rd.uniform(-1, 1); d = V((math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e))); q = []
    for k in range(6): q.append(tuple(d * .985)); d = (d + V((rd.uniform(-.3, .3), rd.uniform(-.3, .3), rd.uniform(-.3, .3)))).normalized()
    b.add(*tube(q, [.012, .05, .06, .05, .04, .008], 6))
b.done('Rock_N', True)
# ---- スライムの 噴水：高さ 10。ねじれた 柱 と、かさの ように ひらいて たれる 先
PR = [(1.75, 0, 0), (1.5, .25, 0), (1.12, .8, 0), (.95, 1.8, 0), (.88, 3.4, 0), (.86, 5, 0), (.92, 6.6, 0), (1.08, 7.7, .1), (1.45, 8.5, .25), (1.95, 8.85, .5), (2.4, 8.7, .85), (2.62, 8.15, 1), (2.6, 7.5, 1), (2.42, 7.0, 1), (2.2, 6.9, 1), (2.05, 7.3, .8), (1.7, 8.0, .4), (.9, 7.9, 0), (.01, 7.8, 0)]
TP = [(2.05, 8.9), (1.5, 9.35), (.95, 9.75), (.45, 9.95), (.01, 10)]
def goo(prof, n=48, lob=9):
    vs = []
    for k, (r, y, m) in enumerate(prof):
        for i in range(n):
            a = tau * i / n; w = math.cos(lob * a + .6 * math.sin(3 * a)); tw = .1 * math.cos(4 * a + y * .9) * (1 - m); q = r * (1 + tw + .1 * w * m); yy = y - (m > .8) * max(0, -w) * -1.1 * (y < 8.4) - (m > .8) * max(0, w) * 1.3 * (y < 8.4)
            vs.append((q * math.cos(a), yy, q * math.sin(a)))
    return vs, [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(len(prof) - 1) for i in range(n)]
G1, G2, G3 = rgb('9cf05a'), rgb('52b828'), rgb('2f8a1c')
gcol = lambda c, n: tuple((lambda t: (G3[i] + (G2[i] - G3[i]) * min(1, t * 2)) if t < .5 else G2[i] + (G1[i] - G2[i]) * (t * 2 - 1))(round(max(0, min(1, n.y * .34 + n.z * .3 - n.x * .18 + .5)) * 6) / 6) for i in range(3))
b = B(); b.add(*goo(PR), gcol); b.add(*goo([(2.3, 8.55, 0)] + [(r, y, 0) for r, y in TP], 48), gcol); b.done('Geyser')
b = B(); b.add(*ball(1, 18, 12), gcol); b.done('GooDrop')
# ---- 電極（テスラコイル）：0〜4
b = B(); b.add(*lathe([(.001, 0), (1.0, 0), (1.0, .28), (.8, .42), (.5, .5), (.42, .6), (.42, 2.6), (.001, 2.6)], 24), lambda c, n: soft(STEEL2)(c, n) if c.y < .56 else rgb('b8622a') if int(c.y * 14) % 2 else rgb('7e3d18')); b.add(*lathe([(.0, .18), (1.03, .1), (1.03, .22), (.0, .24)], 24), YL)
for y, r in ((2.6, .5), (2.95, .36)): b.add(*lathe([(.001, y), (r, y), (r + .06, y + .1), (r, y + .2), (.001, y + .2)], 20), STEEL)
b.add(*tube([(0, 2.7, 0), (0, 3.4, 0)], .15, 10), STEEL2); b.done('Tesla')
b = B(); b.add(*[(lambda v, f: ([(x, y + 3.55, z) for x, y, z in v], f))(*torus(.48, .2, 28, 12))][0]); b.add(*ball(.24, 14, 10), m=T((0, 3.6, 0))); b.done('Tesla_N', True)
# ---- 電熱線：床に ねる ジグザグ（x −1〜1, z −1〜1）
b = B(); n = 9; Q = []
for i in range(n):
    x = -.94 + 1.88 * i / (n - 1); s = 1 if i % 2 else -1
    for k in range(5): a = pi * k / 4; Q.append((x + (k / 4 - .5) * .1, 0, s * (.86 + .08 * math.sin(a))))
b.add(*tube(Q, .045, 8)); b.done('Coil_N', True)
# ---- ネオン看板：まん中が 原点（いなずまの マーク）
b = B(); BOX = [(-2.2, -1.3), (2.2, -1.3), (2.2, 1.3), (-2.2, 1.3)]; b.add(*slab(BOX, .3, .14), soft(rgb('2b2546')))
for x in (-1.5, 1.5): b.add(*tube([(x, 1.2, 0), (x, 2.0, 0)], .09, 8), STEEL2)
b.done('Sign')
b = B(); bd = [(-2.02, -1.12), (2.02, -1.12), (2.02, 1.12), (-2.02, 1.12)]; b.add(*tube([(x, y, .34) for x, y in bd + bd[:1]], .07, 8)); b.add(*slab([(-.15, -.95), (.62, .16), (.12, .16), (.42, .95), (-.55, -.06), (-.05, -.06)], .06, .03), m=T((0, 0, .36)))
for s in (1, -1):
    for y in (-.5, 0, .5): b.add(*tube([(s * 1.0, y, .34), (s * 1.65, y, .34)], .06, 8))
b.done('Sign_N', True)
# ---- 矢じるし（床の 予告）：x むき、XZ に ねる
b = B(); b.add([(x, z, -y) for x, y, z in slab([(-.5, -.8), (.0, -.8), (.55, 0), (.0, .8), (-.5, .8), (.05, 0)], .05, .02)[0]], slab([(-.5, -.8), (.0, -.8), (.55, 0), (.0, .8), (-.5, .8), (.05, 0)], .05, .02)[1]); b.done('Arrow_N', True)
px = [0.0] * (N * 8 * N * 8 * 4)
for y in range(N * 8):
    for x in range(N * 8): i = y // 8 * N + x // 8; k = (y * N * 8 + x) * 4; px[k:k + 4] = [*(pal[i] if i < len(pal) else (1, 1, 1)), 1]
img.pixels = px; img.filepath_raw = f'{out}/hazards.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon='ffffff', pieces=pieces), open(f'{out}/hazards.json', 'w'), indent=0); print([(p['name'], p['tris'], [round(x, 2) for x in p['size']]) for p in pieces], len(pal))
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/hazards.blend')
sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.3, .33, .45, 1)
l = bpy.data.lights.new('s', 'SUN'); l.energy = 3; o = bpy.data.objects.new('s', l); o.rotation_euler = (.8, .15, .5); sc.collection.objects.link(o)
for i, q in enumerate(final): k = 2 / max(q.dimensions); q.scale = (k, k, k); c = V([sum(v.co[j] for v in q.data.vertices) / len(q.data.vertices) for j in range(3)]) * k; q.rotation_euler = (.9, 0, 0) if q.name in ('Coil_N', 'Arrow_N') else (.15, 0, .5) if q.name in ('Bull', 'Wolf', 'Wolf_N', 'Press', 'Sign', 'Sign_N') else (0, 0, .2); q.location = V((i % 7 * 2.3, 0, -(i // 7) * 2.4)) - q.rotation_euler.to_matrix() @ c
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 16.4; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (6.9, -20, -2.4); o.rotation_euler = (pi / 2, 0, 0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = 1500; sc.render.resolution_y = 720; sc.render.filepath = f'{out}/shot.png'; bpy.ops.render.render(write_still=True)
for q in final: q.scale = (1, 1, 1); q.location = (0, 0, 0); q.rotation_euler = (0, 0, 0); q.data.transform(Matrix.Rotation(pi, 4, 'Z')); q.select_set(True)
o.select_set(False)
bpy.ops.export_scene.gltf(filepath=f'{out}/hazards.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
