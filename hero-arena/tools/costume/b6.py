"""進化アバターの 作り直し その3
plant2 … 月光樹の精 / wind2 … 蒼竜 / galaxy2 … 超新星 / shadow2 … 死神"""
from base3 import *
import base3, base2, b3_a, b3_b, b3_c, b4, b5
from b4 import pal, new, cnt, rot, au, band
from b5 import gp, pad, mk, T_, X_, RX, RY, RZ, sheet, cloth, belt, HEXP, inset
from b3_c import side
def wipe(K, p):
    for D in (K.objs, K.neon):
        for o in D.get(p, []): bpy.data.objects.remove(o)
        D.pop(p, None)


# ================================================================ プラント：月光樹の精
WB = mk('8d877c', 'f6f2e8', .4, .55)
def bluef(K, part, c, out, s=1):
    """青い 5まいの 花びら・きいろの しべ・葉"""
    def one(c, k, ph):
        o = V(out).normalized(); u = o.orthogonal().normalized(); w = o.cross(u)
        for i in range(5): a = i * math.tau / 5 + ph; d = u * math.cos(a) + w * math.sin(a); leaf2(K, part, c + d * .03 * k, d + o * .28, .34 * k, .33 * k, rgb('2f64c8'), rgb('9cd0ff'), rgb('d6ecff'), -.3, side=o, kind='clean')
        K.ball(part, c + o * .06 * k, .06 * k, rgb('ffcf3a'), 'clean', u=8, v=6)
        for i in range(5): a = i * math.tau / 5 + ph + .6; e = c + o * .15 * k + (u * math.cos(a) + w * math.sin(a)) * .09 * k; K.tube(part, [c, e], [.012, .016], rgb('ffe58a'), 'clean', seg=4)
    c, o = V(c), V(out).normalized(); u = o.orthogonal().normalized(); w = o.cross(u)
    for i in range(6): a = i * math.tau / 6 + .5; leaf2(K, part, c - o * .05, (u * math.cos(a) + w * math.sin(a)) + o * .1, .5 * s, .22 * s, rgb('0f4a4c'), rgb('2f9a90'), None, .12, side=o)
    for q, k, ph in (((0, 0), 1, 0), ((.3, .16), .8, .4), ((-.08, .34), .66, .9)): one(c + (u * q[0] + w * q[1]) * s + o * .04, s * k, ph)
def antler(K, k=1, y=1.95, x0=.24, z=-.02):
    n0 = cnt(K, HEAD)
    for x in (1, -1):
        q = lambda a, b, c: V((x * (x0 + a * k), y + b * k, z + c * k)); t = lambda P, r0, r1: K.tube(HEAD, [q(*p) for p in P], [r0 * k + (r1 - r0) * k * i / (len(P) - 1) for i in range(len(P))], WB, 'inkhorn' if 0 else 'inkw', seg=8)
        t([(0, 0, 0), (.16, .1, -.06), (.34, .28, -.04), (.38, .52, .04), (.5, .76, .1), (.52, 1.04, .1)], .085, .006); t([(.34, .28, -.04), (.56, .36, -.12), (.72, .56, -.14), (.76, .74, -.12)], .05, .005); t([(.38, .5, .04), (.22, .68, .04), (.22, .9, .06)], .04, .005); t([(.5, .74, .1), (.7, .86, .14), (.74, 1.04, .16)], .036, .005); t([(.6, .4, -.12), (.82, .42, -.18)], .028, .004)
        for p, d in (((.7, .54, -.14), (x, .2, -.2)), ((.6, .82, .12), (x * .6, .8, 0)), ((.24, .84, .05), (-x * .4, .9, 0))): leaf2(K, HEAD, q(*p), d, .2 * k, .1 * k, rgb('135a55'), rgb('4bc0ae'), None, .2)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1
def teal(K, y, r, k=1, n=44, z=.06, seed=5, back=1):
    """あおみどりの 葉の かみ：こまかい 葉を かさねる"""
    n0 = cnt(K, HEAD); q = random.Random(seed); C = [rgb(c) for c in ('0e4a50', '17686a', '2a8f8a')]
    for i in range(n):
        a = i * 2.39996; e = ((i + .5) / n) ** .5; x, zz = math.cos(a) * r * e, math.sin(a) * r * e; d = V((x / r * .7, 1.0 - .3 * e, .35 + .5 * zz / r)); l = (.36 + .14 * q.random() + .1 * (1 - e)) * k; leaf2(K, HEAD, (x, y - .22 * e * e * r, z + zz), d, l, l * .46, C[0], C[1 + i % 2], None, .2, q.random() * 1.4 - .7)
    for i in range(int(26 * back)): a = D_(0 + 180 * ((i * .618) % 1)); h = y - .1 - .5 * k * (i / 26); leaf2(K, HEAD, (math.cos(a) * r * 1.0, h, z + math.sin(a) * r * 1.02), (math.cos(a) * .7, .25 - .5 * (i / 26), math.sin(a) * .8), .38 * k, .18 * k, C[0], C[1 + i % 2], None, .25, side=(math.cos(a), 0, math.sin(a)))
    for o in K.objs[HEAD][n0:]: o['fix'] = 1
def PL(): return pal(base2, W0=rgb('8a8478'), W1=rgb('cfc8ba'), W2=rgb('f3eee2'), V0=rgb('17493f'), V1=rgb('4aa588'), L0=rgb('0e4a50'), L1=rgb('2a8f8a'), LR=None, GLOW=rgb('45f0d0'), lily=bluef, hair=lambda *a, **k: None, vn=lambda c, n: lerp(rgb('17493f'), rgb('4fae92'), .5 + n.y * .45))
SPP = (((.1, 1, -.12), .62, .115), ((-.3, 1, .2), .46, .09), ((.55, 1, .12), .5, .1), ((.8, .9, -.3), .36, .08))
def barkpad(K, s, c, tilt):
    N = cnt(K, UA); M = pad(K, s, c, tilt, WB, 'inkw', mk('6d675c', 'b9b2a4'), 'inkw', 3, SPP, r=.46, spk=(WB, 'inkw')); i = cnt(K, UA)
    for m in range(18):   # 木目の みぞ
        a = m * math.tau / 18 + .1 * (m % 3); f = lambda r, y, o=0: (math.cos(a) * r + o, y, math.sin(a) * r * 1.05); K.tube(UA, [f(.44, .16), f(.475, .0), f(.545, -.14, .03)], [.008, .013, .01], rgb('6a6458'), 'inkb', seg=4)
    new(K, UA, i, None, M)
def ivy(K, p, cx, y0, y1, r, turns, ph=0, lv=5):
    n = 26; f = lambda t: V((cx + math.cos(ph + t * turns * math.tau) * r, y0 + (y1 - y0) * t, math.sin(ph + t * turns * math.tau) * r * 1.05)); K.tube(p, [f(i / n) for i in range(n + 1)], .03, mk('17493f', '4fae92', .4, .5), 'inkcl', seg=6)
    for i in range(lv): t = (i + .5) / lv; q = f(t); leaf2(K, p, q, (q.x - cx, .15 if i % 2 else -.2, q.z), .24, .13, rgb('135a55'), rgb('4bc0ae'), None, .2)
def heart(K, z, s=1, y=.5):
    P = [(0, .22), (.12, .12), (.12, -.1), (0, -.22), (-.12, -.1), (-.12, .12)]; P = [(a * s, b * s) for a, b in P]; K.slab(CHEST, [(a * 1.35, b * 1.3) for a, b in P], .1, mk('2b8f7e', '8df0dc'), 'inkjade', T_(0, y, z), bevel=.02); K.slab(CHEST, P, .12, 1, 'skin', T_(0, y, z - .03), bevel=.015, neon=True)


@reg('plant2', '6dffe0', 34000)
def plant2(K):
    with PL():
        base2.plant(K); wipe(K, HEAD); barkpad(K, .98, (1.44, .8, 0), -18); heart(K, -.62, .8, .56); ivy(K, LA, 1.5, -.05, -.7, .42, 2.2, 0, 6); ivy(K, LL, .5, -2.0, -2.75, .4, 2.0, 1, 5)
        n0 = cnt(K, HEAD); K.loft(HEAD, [(.94, .2, .22), (1.3, .2, .22)], WB, 'inkw')


@reg('g_plant2', '6dffe0', 26000)
def g_plant2(K):
    with PL():
        base2.g_plant(K); wipe(K, UA); wipe(K, HEAD); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), WB, 'inkw', bevel=.08); crack(K, UA, [(1.3, .7, -.8), (1.5, .5, -.8), (1.42, .3, -.8)], .03, [], 11); barkpad(K, 1.16, (1.5, .9, 0), -13); ivy(K, LA, 1.5, -.0, -.7, .6, 2.0, 0, 6)
        for s in (0, 1): K.tube(HEAD, [(math.cos(i / 24 * math.tau) * .655, 1.98 + .045 * math.sin(i * 1.3 + s * 3.14), math.sin(i / 24 * math.tau) * .655) for i in range(25)], .07, WB, 'inkw', seg=6)
        for i, x in enumerate((-.38, -.13, .13, .38)): base2.shard(K, HEAD, (x, 2.1, -.66 + abs(x) * .16), (x * .5, 1, .1), (x * .5, 0, -1), .28, .42 + .16 * (abs(x) < .2), .08, seed=i + 90)
        teal(K, 2.2, .54, 1.1, 46, .06); antler(K, 1.1, 2.1, .4); crack(K, HEAD, [(-.1, 2.24, -.8), (.02, 2.06, -.8), (-.02, 1.94, -.8)], .03, [], 15); heart(K, -.6, 1.1, .3); base2.halo(K)


# ================================================================ ウィング：蒼竜
DR0, DR1 = rgb('1f2c55'), rgb('5570ae'); dr = lambda c, n: lerp(DR0, DR1, n.y * .4 + .36); SIL = mk('7c8698', 'f0f4fa', .42, .55); LTH = mk('3a2618', '7d573a')
def sp(K, p, P, th, M, w=.03, up=.04): return gp(K, p, P, th, M, SIL, 'inkm', w, mk('4a5264', '8d97ab'), 'inkm', up)
def d_fore(K, s=1):
    farm(K, dr, 'ink', .92 * s); g = lambda y, r: (y, r * s, (r + .025) * s, 1.5, 0, 2.4); K.loft(LA, [g(-.18, .28), g(-.4, .29), g(-.74, .25)], SIL, 'inkm', seg=26, sub=2, bevel=.012)
    for y, r in ((-.2, .3), (-.72, .27)): band(K, LA, y - .03, y + .03, r * s, (r + .025) * s, 1.5, 2.4, mk('4a5264', '9aa4b8'), 'inkm')
    for y, r, a, b in ((-.02, .4, 14, 6), (-.26, .46, -12, 10), (-.5, .42, 10, -12)): K.ring(LA, (1.5, y, 0), r * s, .02 * s, 1, rot=(a, 0, b), seg=30, rs=5, neon=True)
    for y, l in ((.04, .34), (-.14, .26)): K.horn(LA, (1.54, y, .22 * s), (1.62, y + l * .7, .22 * s + l * .9), .075 * s, dr, 'ink', n=4, seg=6, bend=(0, -.05, .03))
def d_hand(K, s=1): claw2(K, dr, 'ink', rgb('e8ecf4'), 1.08 * s, .2, False, spread=1.0)
def d_shin(K, s=1):
    calf(K, dr, 'ink', .92 * s); M = lambda y, z: T_(.5, y, b5.kz(z, s)) @ Matrix.Scale(s, 4); g = lambda y, r, z=.01: (y, r * s, (r + .02) * s, .5, z, 2.4)
    K.loft(LL, [g(-2.06, .26), g(-2.3, .27), g(-2.7, .21)], SIL, 'inkm', seg=26, sub=2, bevel=.012); sp(K, LL, HEXP, .14, M(-1.84, -.25)); K.slab(LL, [(-.12, .26), (0, .16), (.12, .26), (.13, -.2), (0, -.36), (-.13, -.2)], .08, SIL, 'inkm', M(-2.34, -.25), bevel=.03)
    b = K.surf(LL); q = lambda x, y, z: (.5 + x * s, y, z * s); K.vein(LL, [q(-.3, -2.02, -.1), q(-.2, -2.1, -.5), q(0, -2.24, -.6), q(.2, -2.1, -.5), q(.3, -2.02, -.1)], .02 * s, 1, taper=False, seg=5, bvh=b); K.vein(LL, [q(.0, -2.26, -.6), q(.06, -2.45, -.6), q(-.02, -2.68, -.6)], .016 * s, 1, taper=False, seg=5, bvh=b)
def d_foot(K, s=1):
    with pal(b3_a, BF=DR0, BG_=DR1, BD=rgb('121b40'), tuftring=lambda *a, **k: None): b3_a.bs_foot(K, s)
    for o in K.objs[FOOT]:
        if o['kind'] == 'clean': K.paint(o, rgb('e8ecf4'))
        elif o['kind'] == 'inkfur': o['kind'] = 'ink'
def batwing(K, k=1, h=(.26, .45, .5)):
    """竜の つばさ：うでの ほね・4本の ゆび・ふちの えぐれた まく"""
    h = V(h); s = k; P = lambda x, y, z: h + V((x, y, z)) * s; el, w = P(.62, 1.0, .3), P(1.35, 1.35, .42); fs = [P(2.5, 1.2, .7), P(2.25, .1, .75), P(1.6, -.62, .66), P(.85, -.8, .5)]; root = P(.05, -.35, .1); N = mk('1f2c55', '5570ae', .4, .4)
    for a, b, m, r0, r1 in ((h, el, (-.06, .1, 0), .13, .1), (el, w, (0, .1, 0), .1, .075)): K.tube(WING, [a, a.lerp(b, .5) + V(m) * s, b], [r0 * s, (r0 + r1) / 2 * s, r1 * s], N, 'ink', seg=10)
    K.ball(WING, h, .17 * s, N, 'ink'); K.ball(WING, el, .12 * s, N, 'ink'); K.ball(WING, w, .1 * s, N, 'ink'); K.horn(WING, el, el + V((-.04, .42, -.06)) * s, .075 * s, SIL, 'inkm', n=4, seg=8); K.horn(WING, w, w + V((.12, .34, -.06)) * s, .06 * s, SIL, 'inkm', n=4, seg=8)
    B = []
    for q, bow in zip(fs, ((.1, .22, 0), (.26, .16, 0), (.2, .1, 0), (.06, .06, 0))):
        L = [w.lerp(q, i / 8) + V(bow) * s * 4 * (i / 8) * (1 - i / 8) for i in range(9)]; B.append(L); K.tube(WING, L, [.06 * s * (1 - .8 * i / 8) for i in range(9)], N, 'ink', seg=7); K.horn(WING, q, q + (L[8] - L[7]).normalized() * .16 * s, .025 * s, SIL, 'inkm', n=2, seg=6)
    B.append([el.lerp(root, i / 8) for i in range(9)]); mc = lambda c, n: lerp(rgb('22356a'), rgb('5577b8'), .35 + .5 * abs(math.sin((c.x * 1.3 - c.y) * 5)) * .5 + (c.y - h.y) * .12)
    for a, b in zip(B, B[1:]):
        rows = []
        for i in range(9):
            t = i / 8; rows.append([tuple(a[i].lerp(b[i], u).lerp(w if b is not B[-1] else w.lerp(el, u), .26 * math.sin(math.pi * u) * t ** 2) + V((0, 0, .05 * s * math.sin(math.pi * u) * t))) for u in (0, .2, .4, .6, .8, 1)])
        sheet(K, WING, rows, mc, 'ink', .03)
def harness(K, w, z, zb, s=1, g=0):
    """むねに ×の かわ帯と 銀の 板・まんなかの 光る 石"""
    C = CHEST
    if g: b = None
    else: b = K.surf(C, 0)
    def st(P, r, col, kind):
        Q = []
        for a, c in zip(P, P[1:]):
            for i in range(6): Q.append(V(a).lerp(V(c), i / 6))
        Q.append(V(P[-1]))
        if b: Q = [(lambda h: h[0] + h[1] * .025)(b.find_nearest(q)) for q in Q]
        bm = bmesh.new(); R = []
        for i, q in enumerate(Q):
            d = (Q[min(len(Q) - 1, i + 1)] - Q[max(0, i - 1)]).normalized(); o = b.find_nearest(q)[1] if b else V((0, 0, -1 if q.z < 0 else 1)); x = d.cross(o).normalized(); R.append([bm.verts.new(v) for v in (q + x * r - o * .02, q + x * r + o * .03, q - x * r + o * .03, q - x * r - o * .02)])
        for A, B in zip(R, R[1:]):
            for j in range(4): bm.faces.new((A[j], A[(j + 1) % 4], B[(j + 1) % 4], B[j]))
        bm.faces.new(R[0]); bm.faces.new(R[-1]); K.add(C, bm, col, kind)
    for x in (1, -1): st([(x * .5 * w, 1.0, z * .7), (x * .3 * w, .66, z), (0, .36, z)], .075 * s, SIL, 'inkm'); st([(0, .36, z), (x * .4 * w, .02, z), (x * .74 * w, -.12, z * .5)], .07 * s, SIL, 'inkm'); st([(x * .5 * w, 1.0, -z * .7), (x * .2 * w, .5, zb), (0, .3, zb)], .075 * s, LTH, 'inkcl'); st([(0, .3, zb), (x * .4 * w, .0, zb), (x * .74 * w, -.12, zb * .5)], .07 * s, LTH, 'inkcl')
    if b:
        f = lambda x, y: (lambda r: r[0] if r[0] else V((x, y, z)))(b.ray_cast(V((x, y, -2)), V((0, 0, 1))))
        c = f(0, .36)
    else: c = V((0, .36, z)); f = lambda x, y: V((x, y, z))
    for x in (1, -1): q = f(x * .3 * w, .66); sp(K, C, [(.1 * math.cos(D_(a)) * s, .1 * math.sin(D_(a)) * s) for a in range(18, 378, 72)], .08, T_(q.x, q.y, q.z - .05), .02)
    H = [(.13 * math.cos(D_(a)) * s, .17 * math.sin(D_(a)) * s) for a in range(30, 390, 60)]; K.slab(C, [(a * 1.5, d * 1.45) for a, d in H], .1, SIL, 'inkm', T_(0, .36, c.z - .06), bevel=.025); K.slab(C, H, .12, 1, 'skin', T_(0, .36, c.z - .09), bevel=.02, neon=True)
SPD_ = (((.12, 1, -.12), .5, .13), ((1, .5, .0), .3, .11))


@reg('wind2', '86f4ff', 33000)
def wind2(K):
    bod(K, dr, 'ink', .86, .86, .84, .86, sj=.76); hip2(K, dr, 'ink', .84, .9); uarm(K, dr, 'ink', .92); thigh(K, dr, 'ink', .97); d_fore(K, .94); d_hand(K, .98); d_shin(K, .96); d_foot(K, 1.0); harness(K, 1.0, -.66, .5); batwing(K, 1.0)
    pad(K, .9, (1.46, .74, 0), -18, SIL, 'inkm', mk('4a5264', '9aa4b8'), 'inkm', 2, SPD_, r=.46, spk=(SIL, 'inkm')); belt(K, -.71, -.57, .53, .4, SIL, 'inkm'); sp(K, HIP, [(-.16, .09), (.16, .09), (.18, -.04), (0, -.14), (-.18, -.04)], .1, T_(0, -.64, -.41))
    K.loft(UL, [(-1.42, .285, .305, .49, 0), (-1.34, .29, .31, .49, 0)], LTH, 'inkcl', seg=22, sub=1, bevel=.012); K.box(UL, (.8, -1.2, -.04), (.12, .32, .22), LTH, 'inkcl', bevel=.03); K.box(UL, (.86, -1.1, -.04), (.04, .12, .23), mk('2a1a10', '5a3c26'), 'inkcl', bevel=.02)
    for i in range(5): K.horn(CHEST, (0, .86 - .3 * i, .42 - .03 * i), (0, 1.02 - .3 * i, .74 - .03 * i), .1, dr, 'ink', n=3, seg=5)


@reg('g_wind2', '86f4ff', 25000)
def g_wind2(K):
    d_fore(K, 1.44); d_hand(K, 1.16); d_shin(K, 1.5); d_foot(K, 1.34); C = CHEST; K.box(C, (0, .2, 0), (1.98, 1.36, 1.05), dr, 'ink', bevel=.07)
    for x in (1, -1): K.ball(C, (x * .44, .5, -.5), (.42, .3, .12), dr, 'ink'); [K.ball(C, (x * .2, y, -.52), (.19, .12, .06), dr, 'ink') for y in (.02, -.22)]
    harness(K, 1.28, -.66, .56, 1.25, 1); batwing(K, 1.08, (.32, .5, .66)); pad(K, 1.16, (1.52, .84, 0), -13, SIL, 'inkm', mk('4a5264', '9aa4b8'), 'inkm', 3, SPD_, spk=(SIL, 'inkm')); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), dr, 'ink', bevel=.07)
    belt(K, -.84, -.62, 1.05, .57, SIL, 'inkm', 5); sp(K, HIP, [(-.26, .14), (.26, .14), (.28, -.06), (0, -.2), (-.28, -.06)], .12, T_(0, -.72, -.6)); K.box(HIP, (.72, -.92, -.58), (.36, .32, .16), LTH, 'inkcl', bevel=.05)
    K.loft(HEAD, [(1.92, .62, .63, 0, .02, 4), (2.08, .6, .61, 0, .02, 3.4), (2.24, .46, .48, 0, .04, 2.6), (2.31, .16, .18, 0, .05)], dr, 'ink', seg=28); K.loft(HEAD, [(1.9, .64, .65, 0, .02, 4), (2.0, .635, .645, 0, .02, 4)], SIL, 'inkm', seg=30, sub=1, bevel=.015); dhorns(K, 1.2, 2.06, .36, -.05)
    for i in range(6): K.horn(HEAD, (0, 2.26 - .02 * i * i, -.42 + .2 * i), (0, 2.6 - .04 * i * i, -.2 + .24 * i), .1, dr, 'ink', n=3, seg=5)
    for x in (1, -1): K.horn(HEAD, (x * .08, 1.98, -.66), (x * .36, 2.1, -.6), .055, 1, neon=True, n=4, seg=6); [K.horn(HEAD, (x * .6, 1.9 - .18 * i, .1), (x * (.95 - .06 * i), 2.06 - .24 * i, .5), .1, dr, 'ink', n=3, seg=5) for i in range(3)]
def dhorns(K, k, y, x0, z):
    n0 = cnt(K, HEAD)
    for x in (1, -1):
        Q = [V((x * (x0 + a * k), y + b * k, z + c * k)) for a, b, c in ((0, 0, 0), (.12, .14, .08), (.2, .34, .14), (.2, .56, .12), (.12, .76, .04))]; P = [Q[i].lerp(Q[i + 1], j / 3) for i in range(4) for j in range(3)] + [Q[-1]]; m = len(P) - 1; K.tube(HEAD, P, [.1 * k * (1 - (i / m) ** 1.6) * (1.1 if i % 2 == 0 else .94) + .004 for i in range(m + 1)], SIL, 'inkm', seg=10)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1


# ================================================================ ギャラクシー：超新星
GP_ = (((.05, 1, -.1), .6, .125), ((.55, 1, -.35), .4, .1), ((.6, 1, .3), .44, .1))
def GX(): return pal(b3_c, XS=rgb('1d1b52'), XH=rgb('4b3cb0'), XF=rgb('141430'), XFH=rgb('3a3a72'), GO_=rgb('ffcf55'), GOD=rgb('b0761f'), planets=saturn)
def saturn(K):
    q = __import__('chars').orbit; [q(K, i + 1, rgb('e0a94a'), rgb('9a6426'), rgb('ffdf9a'), r) for i, r in enumerate((.3, .26, .24))]
def star4(r, q): return [((r if i % 2 == 0 else q) * (1.15 if i % 4 == 0 else 1) * math.sin(i * math.pi / 4), (r if i % 2 == 0 else q) * (1.15 if i % 4 == 0 else 1) * math.cos(i * math.pi / 4)) for i in range(8)]
def gxpad(K, s, c, tilt):
    with GX(): M = pad(K, s, c, tilt, lambda c, n: lerp(b3_c.XS, b3_c.XH, n.y * .4 + .4), 'inkstar', n=3, spikes=GP_, r=.48); b3_c.star(K, UA, [M @ V(p) for p in ((-.1, .36, -.3), (.1, .26, -.42), (.24, .36, -.2), (.4, .16, -.1))], r=.012)
def vframe(K, w, z, s=1):
    for x in (1, -1): gp(K, CHEST, [(0, -.42), (.14, -.34), (.62 * w, -.02), (.74 * w, .32), (.62 * w, .3), (.52 * w, .06), (.1, -.22), (0, -.28)], .1, T_(0, .5, z) @ RY(x * (-14 if s == 1 else 0)) @ X_(x), au, 'inkgold', .02)
    K.slab(CHEST, star4(.3 * s, .085 * s), .1, 1, 'skin', T_(0, .44, z - .09), bevel=0, neon=True)
def halo2(K, y, R, r=.045):
    n0 = cnt(K, HEAD); K.ring(HEAD, (0, y, .05), R, r, lambda c, n: lerp(rgb('d08a20'), rgb('fff0b0'), n.y * .4 + .6), 'inkgold', rot=(-10, 0, 8), seg=44, rs=8)
    for o in K.objs[HEAD][n0:]: o['fix'] = 1


@reg('galaxy2', 'dff6ff', 31000)
def galaxy2(K):
    with GX(): b3_c.galaxy(K)
    wipe(K, UA)
    with GX(): uarm(K, b3_c.xs, 'inkstar', 1.0); b3_c.star(K, UA, [(1.3, .3, -.5), (1.6, .2, -.5), (1.5, -.08, -.4)])
    gxpad(K, .98, (1.46, .74, 0), -18); vframe(K, .92, -.52)


@reg('g_galaxy2', 'dff6ff', 24000)
def g_galaxy2(K):
    with GX(): b3_c.g_galaxy(K); wipe(K, UA); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), b3_c.xs, 'inkstar', bevel=.07)
    gxpad(K, 1.16, (1.52, .84, 0), -13); vframe(K, 1.26, -.62, 1.25); halo2(K, 2.62, .56, .055)


# ================================================================ シャドウ：死神
BN = mk('a89a7c', 'f6eed8', .4, .52); HD = mk('0d0c10', '38353f', .42, .32); REDC = rgb('ff2a22'); no = lambda *a, **k: None
def sh2_hand(K, s=1):
    """黒い 手ぶくろの こぶし：関節に 赤い ひび"""
    fist2(K, HD, 'ink', 1.12 * s); b5.fis(K, HAND, [(1.8, -.84, -.3), (1.9, -1.0, -.1), (1.84, -1.16, -.2)], .034, [(1, (1.9, -1.02, .3))], 5)
def SH(sc=None): return pal(b3_b, sh_hand=sh2_hand, SB=rgb('111014'), SBH=rgb('2c2a32'), SP=rgb('8a1f26'), SPD=rgb('2a0a0e'), SG=REDC, fire=no, **({'scarf': sc} if sc else {}))
def bonepad(K, s, c, tilt):
    M = pad(K, s, c, tilt, BN, 'inkw', BN, 'inkw', n=2, r=.48, step=.12, dome=.38); i = cnt(K, UA)
    for P in ([(-.1, .38, -.22), (.05, .3, -.36), (.0, .16, -.5), (.1, .02, -.54)], [(.3, .3, -.14), (.42, .14, -.18), (.52, -.04, -.1)], [(.1, .36, .2), (.2, .2, .42), (.14, .0, .52)]): K.tube(UA, P, [.006, .014, .012, .005][:len(P)], rgb('4a4032'), 'inkb', seg=5)
    new(K, UA, i, None, M)
def boneguard(K, s=1):
    """うでの 外がわの 骨の あて（長い あな・とげ）"""
    M = side(1.5 + .27 * s, -.34, 0) @ Matrix.Scale(s, 4)
    for x in (1, -1): K.slab(LA, [(.0, .3), (.1, .34), (.2, .5), (.2, .2), (.12, .06), (.12, -.18), (.24, -.3), (.16, -.4), (.0, -.34), (.0, -.24), (.06, -.18), (.06, .18), (.0, .24)], .12, BN, 'inkw', M @ X_(x), bevel=.025)
    for y in (.02, -.28): K.horn(LA, (1.5 + .2 * s, y, .16 * s), (1.5 + .52 * s, y + .22, .32 * s), .055 * s, BN, 'inkw', n=3, seg=6)
    for y in (-.04, -.68): K.loft(LA, [(y - .035, .245 * s, .265 * s, 1.5, 0), (y + .035, .245 * s, .265 * s, 1.5, 0)], mk('2a1a16', '5a3a30'), 'inkcl', seg=22, sub=1, bevel=.01)
def shinbone(K, s=1):
    for y, z, l in ((-1.94, -.2, .36), (-2.16, .02, .28), (-2.42, .06, .24)): K.horn(LL, (.5 + (.12 if z < -.1 else .2) * s, y, z * s), (.5 + (.18 if z < -.1 else .42) * s, y + l, (z - .1) * s), .06 * s, BN, 'inkw', n=3, seg=6)
    K.slab(LL, [(-.14, .22), (.0, .3), (.14, .22), (.15, -.1), (0, -.5), (-.15, -.1)], .08, HD, 'inkm', T_(.5, -2.16, b5.kz(-.24, s)) @ Matrix.Scale(s, 4), bevel=.03)
def ribs(K, w, z, s=1):
    C = CHEST; b = K.surf(C) if s == 1 else None; f = (lambda p: (lambda h: h[0] + h[1] * .03)(b.find_nearest(V(p)))) if b else (lambda p: V((p[0], p[1], z)) if abs(p[0]) < .8 * w else V((p[0], p[1], z * .84)))
    for x in (1, -1):
        for i, (y, l) in enumerate(((.74, .74), (.52, .78), (.3, .74), (.1, .66), (-.08, .52))):
            P = [f((x * a * w, y + dy, z)) for a, dy in ((.05, -.04), (l * .3, .02), (l * .62, .06), (l * .92, .0), (l * 1.02, -.09))]; K.tube(C, P, [.045 * s, .05 * s, .055 * s, .045 * s, .012], BN, 'inkw', seg=8)
        K.tube(C, [f((x * a * w, y, z)) for a, y in ((.05, .86), (.4, .98), (.72, .92))], [.045 * s, .05 * s, .03 * s], BN, 'inkw', seg=8)
    K.tube(C, [f((0, y, z)) for y in (.92, .66, .4, .1, -.14, -.3)], [.09 * s, .06 * s, .07 * s, .055 * s, .075 * s, .01], BN, 'inkw', seg=8)
def rcape(K, w0, w1, y0, L, z0, dz, seed=3):
    c = lambda p, n: lerp(rgb('100e12'), rgb('38353f'), .3 + .5 * abs(math.sin(p.x * 9)) * .7) if n.z > 0 else lerp(rgb('2c070a'), rgb('8f1f24'), .35 + .5 * abs(math.sin(p.x * 9)) * .8 - .1 * (p.y - .5)); cloth(K, CHEST, w0, w1, y0, L, z0, dz, c, 'ink', .42, n=16, m=20, seed=seed, fold=.1)


@reg('shadow2', 'ff3b30', 31000)
def shadow2(K):
    with SH(lambda *a: None): b3_b.shadow(K)
    with SH(): b3_b.scarf(K, 1.0, 1.02, .36)
    bonepad(K, .94, (1.44, .78, 0), -20); ribs(K, 1.0, -.66); boneguard(K, .98); shinbone(K, .96); rcape(K, .62, 1.25, .96, 3.5, .46, .7); belt(K, -.7, -.58, .52, .39, mk('1c1416', '4a3032'), 'inkcl')


@reg('g_shadow2', 'ff3b30', 24000)
def g_shadow2(K):
    with SH(lambda *a: None): b3_b.g_shadow(K); wipe(K, UA); wipe(K, HEAD); K.box(UA, (1.5, .64, 0), (1.06, .78, 1.06), b3_b.sb, 'ink', bevel=.07); crack(K, UA, [(1.3, .6, -.8), (1.5, .45, -.8), (1.4, .28, -.8)], .028, [(1, (1.9, .5, -.6))], 3)
    with SH(): b3_b.scarf(K, 1.2, 1.02, .54)
    bonepad(K, 1.14, (1.5, .88, 0), -14); ribs(K, 1.16, -.68, 1.35); boneguard(K, 1.5); shinbone(K, 1.42); rcape(K, .84, 1.35, 1.0, 3.0, .6, .8, 5)
    K.loft(HEAD, [(1.16, .6, .62, 0, .08, 3.4), (1.5, .64, .66, 0, .05, 3.6), (1.96, .645, .655, 0, .03, 3.4), (2.14, .56, .6, 0, .05, 3), (2.3, .3, .36, 0, .1), (2.34, .06, .08, 0, .12)], HD, 'ink', seg=28, arc=(142, 398), th=.06); K.loft(HEAD, [(1.98, .64, .68, 0, -.01, 3.4), (2.14, .55, .6, 0, .02, 3), (2.3, .3, .36, 0, .08), (2.36, .05, .07, 0, .12)], HD, 'ink', seg=28); K.horn(HEAD, (0, 2.2, .3), (0, 2.3, .95), .24, HD, 'ink', n=5, seg=8, bend=(0, .1, 0))
    for x in (1, -1): K.horn(HEAD, (x * .08, 2.02, -.7), (x * .32, 2.1, -.64), .05, 1, neon=True, n=4, seg=6)
    glowpaint(K, REDC, .05, .6)
