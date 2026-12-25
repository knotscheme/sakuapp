"""進化アバターの 作り直し：初期キャラ（b3_*）と おなじ 作り方で、絵 art/ev_*.png に よせる
magnet2 … グラビティ・コア / slime2 … ロイヤル・エメラルド / rock2 … マグマ・タイタン"""
from contextlib import contextmanager
from base3 import *
import base3, b3_a, b3_c
from b3_c import mg_fore, mg_hand, mg_shin, mg_foot, side
GD1, GD2, GD3 = rgb('b0761f'), rgb('ffcf55'), rgb('5a3608')
au = lambda c, n: lerp(GD1, GD2, n.y * .35 - n.z * .15 + .5)


@contextmanager
def pal(m, **k):
    old = {a: getattr(m, a) for a in k}
    for a, v in k.items(): setattr(m, a, v)
    try: yield
    finally:
        for a, v in old.items(): setattr(m, a, v)


def new(K, p, i, kind=None, M=None):
    """i ばんめ より あとに できた 部品の しつかん・いちを かえる"""
    for o in K.objs.get(p, [])[i:]:
        if kind: o['kind'] = kind
        if M: o.data.transform(M)
cnt = lambda K, p: len(K.objs.get(p, []))
def about(c, M): c = Matrix.Translation(V(c)); return c @ M @ c.inverted()
def rot(ax, a): return Matrix.Rotation(D_(a), 4, ax)
def gbolt(K, p, c, r, d=(0, 0, -1), col=None, kind='inkgold'):
    d = V(d).normalized(); c = V(c); K.tube(p, [c - d * r * .4, c + d * r * .5], r, au, kind, seg=8, bevel=r * .2)


# ================================================================ マグネット：グラビティ・コア
KM, KH, KD = rgb('24262e'), rgb('4a4f5c'), rgb('0a0b0f')
BLK = dict(MM=KM, MH=KH, MD=KD, bolt=gbolt); GLD = dict(MM=GD1, MH=GD2, MD=KD, bolt=gbolt)
kb = lambda c, n: lerp(KM, KH, n.y * .4 + .35); kd = lambda c, n: lerp(KD, rgb('2c2f39'), n.y * .4 + .3)


def band(K, p, y0, y1, a, b, cx=0, e=2.6, col=au, kind='inkgold', cz=0): return K.loft(p, [(y0, a, b, cx, cz, e), (y1, a, b, cx, cz, e)], col, kind, seg=30, sub=1, bevel=.018)
def nband(K, p, y, a, b, cx, h=.02, e=3): K.loft(p, [(y - h * .7, a, b, cx, 0, e), (y + h * .7, a, b, cx, 0, e)], 1, 'skin', seg=22, sub=1, neon=True)


def pauldron(K, s=1, c=(1.5, .82, 0), tilt=-15):
    """まるい 黒い 肩：金の ふち・ボルト・5本の 金の とげ"""
    i = cnt(K, UA); x, y, z = 0, 0, 0
    K.loft(UA, [(-.24, .5, .52), (-.02, .52, .54), (.18, .47, .49), (.33, .34, .36), (.42, .14, .15)], kb, 'inkm', seg=30); band(K, UA, -.31, -.13, .555, .575, e=2.2)
    K.tube(UA, [(-.31, .5 * math.sin(a) - .02, .52 * math.cos(a)) for a in [D_(t) for t in range(-20, 201, 20)]], .062, au, 'inkgold', seg=8); K.loft(UA, [(-.3, .42, .44), (-.42, .34, .36)], kd, 'inkm', seg=20)
    for q in (-1, 1):
        plate(K, UA, [(-.2, .13), (.2, .13), (.17, -.1), (0, -.24), (-.17, -.1)], .07, au, Matrix.Translation((.02, -.2, q * .575)), kind='inkgold', bevel=.02); K.tube(UA, [(.02, -.2, q * .56), (.02, -.2, q * .64)], .08, au, 'inkgold', seg=14, bevel=.015); K.box(UA, (.02, -.2, q * .645), (.11, .025, .02), KD, 'inkb', rot=(0, 0, 30), bevel=.004)
    for d, l, r in (((.38, 1, 0), .62, .135), ((1, .42, -.42), .44, .105), ((1, .42, .42), .44, .105), ((.1, .72, -.85), .36, .09), ((.1, .72, .85), .36, .09)):
        d = V(d).normalized(); K.tube(UA, [d * .42, d * .5], r * 1.25, au, 'inkgold', seg=12, bevel=.015); K.horn(UA, d * .46, d * (.5 + l), r, au, 'inkgold', n=3, seg=10)
    new(K, UA, i, None, Matrix.Translation(V(c)) @ rot('Z', tilt) @ Matrix.Scale(s, 4))


def backring(K, c=(0, 1.2, .98), R=1.12, yaw=24):
    """せなかに うく 大きな 黒い 輪（つぎめの ある 板）と むらさきの いなずま"""
    i, j = cnt(K, CHEST), len(K.neon.get(CHEST, [])); n = 12; K.ring(CHEST, (0, 0, 0), R, .1, KD, 'inkb', rot=(90, 0, 0), seg=36, rs=6)
    for m in range(n):
        a = math.tau * m / n; w = math.tau * R / n * .5; f = lambda r, t: (r * math.cos(t), r * math.sin(t)); h = math.pi / n * .93; Q = [f(R + .15, a - h), f(R + .165, a), f(R + .15, a + h), f(R - .14, a + h), f(R - .15, a), f(R - .14, a - h)]
        K.slab(CHEST, Q, .23, kb, 'inkm', bevel=.025); K.slab(CHEST, [f(R + .06, a - h * .5), f(R + .06, a + h * .5), f(R - .05, a + h * .5), f(R - .05, a - h * .5)], .26, kd, 'inkm', bevel=.015)
    q = random.Random(5)
    for a0, a1 in ((35, 80), (110, 160), (205, 240), (300, 335)):
        P = []
        for m in range(8): t = m / 7; a = D_(a0 + (a1 - a0) * (t + (q.uniform(-.05, .05) if 0 < m < 7 else 0))); r = R + (0, .1, .28, .16, .3, .05, .16, -.04)[m] + q.uniform(-.03, .03); P.append((r * math.cos(a), r * math.sin(a), -.17 + q.uniform(-.05, .02)))
        K.tube(CHEST, P, [.006, .022, .028, .03, .03, .028, .022, .004], 1, seg=4, neon=True)
    M = Matrix.Translation(V(c)) @ rot('Y', yaw); new(K, CHEST, i, None, M)
    for o in K.neon[CHEST][j:]: o.data.transform(M)


def gcore(K, c, r):
    """むねの 金の 歯車と 光る たま"""
    x, y, z = c; K.tube(CHEST, [(x, y, z + .12), (x, y, z)], r * 1.55, au, 'inkgold', seg=26, bevel=.025); K.tube(CHEST, [(x, y, z), (x, y, z - .035)], r * 1.22, kd, 'inkm', seg=26, bevel=.01); K.ball(CHEST, (x, y, z - .03), (r, r, r * .45), 1, neon=True, u=18, v=10)
    for a in range(0, 360, 45): q = D_(a + 22.5); K.tube(CHEST, [(x + math.cos(q) * r * 1.4, y + math.sin(q) * r * 1.4, z + .05), (x + math.cos(q) * r * 2.0, y + math.sin(q) * r * 2.0, z + .07)], [r * .26, r * .17], au, 'inkgold', seg=6, bevel=.008)


def yoke(K, M, w=1.0, z=0):
    """首から むねの まんなかへ おりる 金の 帯（リベットつき）と うしろの 帯"""
    for x in (1, -1):
        X = M @ Matrix.Diagonal((x, 1, 1, 1)); plate(K, CHEST, [(.5 * w, .5), (.72 * w, .46), (.68 * w, .16), (.46 * w, -.08), (.12, -.22), (.12, -.06), (.36 * w, .06), (.5 * w, .24)], .1, au, X, kind='inkgold', bevel=.022)
        for q in ((.6, .38), (.58, .18), (.44, .02), (.26, -.09)): p = X @ V((q[0] * w, q[1], -.05)); gbolt(K, CHEST, p, .035)


def g2_fore(K, s=1):
    with pal(b3_c, **BLK): mg_fore(K, s)
    band(K, LA, -.72, -.58, .475 * s, .495 * s, 1.5, 3.2); band(K, LA, -.14, -.06, .415 * s, .435 * s, 1.5, 3); nband(K, LA, -.21, .47 * s, .49 * s, 1.5); nband(K, LA, -.53, .49 * s, .51 * s, 1.5, .014)
def g2_hand(K, s=1):
    i = cnt(K, HAND); n0 = len(K.neon.get(HAND, []))
    with pal(b3_c, **GLD): mg_hand(K, s)
    new(K, HAND, i, 'inkgold')
    for o in K.neon[HAND][n0:]: bpy.data.objects.remove(o)
    K.neon[HAND] = K.neon[HAND][:n0]; nband(K, HAND, -.8, .3 * s, .36 * s, 1.5, .02)
def g2_shin(K, s=1):
    with pal(b3_c, **BLK): mg_shin(K, s)
    M = lambda y, z: Matrix.Translation((.5, y, z * s)) @ Matrix.Scale(s, 4)
    plate(K, LL, [(-.17, .22), (.17, .22), (.25, .04), (.19, -.18), (0, -.26), (-.19, -.18), (-.25, .04)], .16, au, M(-1.86, -.33), kind='inkgold', bevel=.05); plate(K, LL, [(-.14, .04), (.14, .04), (.06, -.13), (0, -.17), (-.06, -.13)], .1, au, M(-2.16, -.35), kind='inkgold', bevel=.025)
    q = lambda x, y, z: (.5 + x * s, y, z * s); L = lambda P: K.vein(LL, [q(*p) for p in P], .02 * s, 1, seg=4, taper=False)
    L([(.24, -2.2, -.3), (.2, -2.4, -.36), (.24, -2.66, -.3)]); L([(-.24, -2.2, -.3), (-.2, -2.4, -.36), (-.24, -2.66, -.3)])
def g2_foot(K, s=1):
    with pal(b3_c, **BLK): mg_foot(K, s)
    K.loft(FOOT, [(-2.96, .32 * s, .27 * s, .5, -.47 * s, 3), (-2.82, .29 * s, .23 * s, .5, -.45 * s, 3), (-2.74, .22 * s, .15 * s, .5, -.4 * s, 3)], au, 'inkgold', seg=22, sub=1, bevel=.03)


@reg('magnet2', 'a78bff', 32000)
def magnet2(K):
    C = CHEST; B = lambda p, c, r, rot=None: K.ball(p, c, r, kb, 'inkm', rot=rot, u=20, v=14)
    K.loft(C, [(-.86, .56, .38), (-.5, .64, .42), (0, .76, .45), (.4, .88, .47), (.75, .9, .44), (.98, .6, .38)], kb, 'inkm', seg=26)
    for y in (-.13, -.35, -.57): K.loft(C, [(y - .018, .68 + .16 * (y + .57), .45), (y + .018, .69 + .16 * (y + .57), .455)], rgb('050608'), 'inkb', seg=28, sub=1)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1)); B(C, (x * .42, .5, -.34), (.46, .38, .24)); plate(K, C, [(.03, .34), (.4, .38), (.8, .3), (.86, .02), (.62, -.26), (.24, -.34), (.03, -.24)], .13, kb, Matrix.Translation((0, .46, -.55)) @ Euler((.06, x * -.2, 0)).to_matrix().to_4x4() @ X, bevel=.05)
        B(C, (x * .5, .5, .3), (.42, .42, .22)); plate(K, C, [(.05, .36), (.5, .4), (.8, .2), (.66, -.2), (.3, -.44), (.05, -.4)], .12, kb, Matrix.Translation((0, .5, .47)) @ Euler((0, x * .16, 0)).to_matrix().to_4x4() @ X, bevel=.045)
        for i, y in enumerate((-.02, -.24, -.46)): plate(K, C, [(.34, .1), (.62 - i * .03, .16), (.6 - i * .03, -.02), (.34, -.11)], .1, kb, Matrix.Translation((0, y, -.4)) @ Euler((0, x * -.42, 0)).to_matrix().to_4x4() @ X, bevel=.03)
        B(C, (x * .84, .74, -.04), (.36, .34, .42)); K.loft(C, [(.7, .3, .32, x * .82, 0), (.9, .22, .26, x * .74, 0)], kd, 'inkm', seg=16)
    for i, y in enumerate((.0, -.22, -.44, -.66)): K.slab(C, [(-.3 + i * .015, .1), (0, .06), (.3 - i * .015, .1), (.26 - i * .015, -.09), (0, -.13), (-.26 + i * .015, -.09)], .15, kb, 'inkm', Matrix.Translation((0, y, -.42 + i * .015)), bevel=.035); K.box(C, (0, y, .4 - .01 * i), (.6, .16, .12), kb, 'inkm', bevel=.035)
    K.loft(C, [(.8, .66, .52, 0, 0, 2.5), (1.0, .6, .5, 0, 0, 2.5), (1.12, .5, .45, 0, .02, 2.5)], kb, 'inkm', seg=30, sub=2, bevel=.02); K.loft(C, [(1.06, .54, .5, 0, .01, 2.5), (1.2, .5, .47, 0, .02, 2.5), (1.24, .41, .38, 0, .03, 2.5)], au, 'inkgold', seg=30, sub=2, bevel=.02)
    yoke(K, Matrix.Translation((0, .5, -.62)) @ Euler((.1, 0, 0)).to_matrix().to_4x4()); gcore(K, (0, .3, -.7), .135)
    for x in (1, -1):
        for L in ([(.3, .02, -.7), (.56, .12, -.6), (.74, .06, -.5)], [(.36, -.12, -.7), (.46, -.3, -.6), (.4, -.56, -.6), (.3, -.74, -.5)], [(.66, .72, -.7), (.76, .5, -.7), (.7, .3, -.7)], [(.12, .72, .8), (.4, .6, .8), (.62, .3, .7)], [(.3, -.1, .7), (.4, -.4, .6), (.26, -.7, .6)]): K.vein(C, [(x * a, b, c) for a, b, c in L], .02, 1, taper=False, seg=4)
    backring(K)
    # こし：金の バックル・ふともも
    K.loft(HIP, [(-1.26, .2, .24), (-1.1, .4, .34), (-.8, .56, .4), (-.5, .5, .37)], kd, 'inkm', seg=24); K.loft(HIP, [(-.72, .56, .42, 0, 0, 3), (-.56, .56, .42, 0, 0, 3)], kb, 'inkm', seg=28, sub=1, bevel=.025)
    plate(K, HIP, [(-.24, .09), (-.1, .13), (.1, .13), (.24, .09), (.2, -.09), (.08, -.14), (-.08, -.14), (-.2, -.09)], .12, au, Matrix.Translation((0, -.64, -.43)), kind='inkgold'); K.box(HIP, (0, -.64, -.5), (.14, .1, .04), au, 'inkgold', bevel=.015)
    K.slab(HIP, [(-.19, .16), (.19, .16), (.2, -.12), (.08, -.36), (-.08, -.36), (-.2, -.12)], .2, kb, 'inkm', Matrix.Translation((0, -.9, -.32)), bevel=.05); K.box(HIP, (0, -.92, .34), (.5, .4, .16), kb, 'inkm', bevel=.06)
    for x in (1, -1): plate(K, HIP, [(-.2, .18), (.2, .18), (.24, -.16), (0, -.3), (-.24, -.16)], .1, kb, side(x * .6, -.8, 0)); plate(K, HIP, [(-.06, .12), (.06, .1), (.05, -.1), (-.05, -.08)], .08, au, Matrix.Translation((x * .36, -.64, -.42)), kind='inkgold', bevel=.015)
    K.loft(UA, [(.98, .18, .2, 1.4, 0), (.8, .28, .3, 1.42, 0), (.4, .26, .28, 1.47, 0), (-.05, .24, .26, 1.5, 0), (-.18, .2, .22, 1.5, 0)], kd, 'inkm', seg=20)
    for i, (y, r) in enumerate(((.42, .4), (.2, .37), (.0, .33))): K.loft(UA, [(y - .1, r - .02, r, 1.47 + .015 * i, 0, 2.6), (y + .06, r, r + .02, 1.47 + .015 * i, 0, 2.6), (y + .1, r - .05, r - .03, 1.46 + .015 * i, 0, 2.6)], kb, 'inkm', seg=24, sub=2, bevel=.015)
    nband(K, UA, .1, .385, .405, 1.485, .018, 2.6); pauldron(K, 1.08, (1.5, .84, 0))
    K.loft(UL, [(-.84, .24, .26, .48, 0), (-1.2, .28, .3, .49, 0), (-1.7, .24, .26, .5, 0), (-1.92, .2, .22, .5, 0)], kd, 'inkm', seg=20); K.loft(UL, [(-.98, .33, .35, .5, 0, 3), (-1.2, .37, .39, .51, 0, 3), (-1.5, .34, .36, .5, 0, 3), (-1.68, .3, .32, .5, 0, 3)], kb, 'inkm', seg=26)
    plate(K, UL, [(-.17, .28), (.17, .28), (.2, .04), (.12, -.3), (-.12, -.3), (-.2, .04)], .09, kb, Matrix.Translation((.52, -1.32, -.375))); plate(K, UL, [(-.2, .3), (.2, .3), (.2, .08), (0, -.02), (-.2, .08)], .09, au, side(.88, -1.2, 0), kind='inkgold'); band(K, UL, -1.7, -1.6, .325, .345, .5, 3)
    K.vein(UL, [(.33, -1.0, -.6), (.34, -1.34, -.6), (.44, -1.48, -.6), (.6, -1.48, -.6), (.7, -1.34, -.6), (.71, -1.0, -.6)], .02, 1, taper=False, seg=4); K.vein(UL, [(.95, -1.36, -.16), (.95, -1.62, -.08)], .02, 1, taper=False, seg=4)
    g2_fore(K, .98); g2_hand(K, 1.14); g2_shin(K, 1.0); g2_foot(K, 1.04); 0


@reg('g_magnet2', 'a78bff', 23000)
def g_magnet2(K):
    g2_fore(K, 1.16); g2_hand(K, 1.22); g2_shin(K, 1.36); g2_foot(K, 1.28); pauldron(K, 1.16, (1.58, .86, 0))
    K.box(UA, (1.5, .5, 0), (1.06, .5, 1.06), kd, 'inkm', bevel=.06); C = CHEST; K.box(C, (0, .2, 0), (2.0, 1.3, 1.06), kd, 'inkm', bevel=.06)
    for x in (1, -1):
        X = Matrix.Diagonal((x, 1, 1, 1)); plate(K, C, [(.03, .38), (.5, .42), (.94, .34), (.98, .0), (.7, -.28), (.26, -.38), (.03, -.26)], .16, kb, Matrix.Translation((0, .5, -.58)) @ X, bevel=.05); plate(K, C, [(.05, .4), (.6, .44), (.94, .2), (.76, -.24), (.3, -.5), (.05, -.46)], .13, kb, Matrix.Translation((0, .48, .57)) @ X, bevel=.045)
        for y in (-.04, -.29): plate(K, C, [(.42, .1), (.94, .16), (.92, -.08), (.42, -.13)], .1, kb, Matrix.Translation((0, y, -.55)) @ X)
        for L in ([(.5, .1, -.9), (.62, -.1, -.9), (.56, -.36, -.9)], [(.72, .86, -.9), (.86, .6, -.9), (.78, .34, -.9)], [(.14, .8, .9), (.5, .6, .9), (.74, .26, .9)]): K.vein(C, [(x * a, b, c) for a, b, c in L], .024, 1, taper=False, seg=4)
    for y in (0, -.25): K.slab(C, [(-.36, .11), (0, .07), (.36, .11), (.32, -.1), (0, -.14), (-.32, -.1)], .14, kb, 'inkm', Matrix.Translation((0, y, -.56)), bevel=.035)
    yoke(K, Matrix.Translation((0, .52, -.68)), 1.12); gcore(K, (0, .3, -.76), .15); backring(K, (0, 1.2, 1.06), 1.16)
    K.loft(HIP, [(-.86, 1.05, .57, 0, 0, 5), (-.6, 1.05, .57, 0, 0, 5)], kb, 'inkm', seg=32, sub=1, bevel=.025); plate(K, HIP, [(-.3, .1), (-.12, .15), (.12, .15), (.3, .1), (.25, -.1), (.1, -.16), (-.1, -.16), (-.25, -.1)], .13, au, Matrix.Translation((0, -.73, -.6)), kind='inkgold')
    for x in (1, -1): plate(K, HIP, [(-.22, .2), (.22, .2), (.26, -.16), (0, -.3), (-.26, -.16)], .1, au, side(x * 1.08, -.86, 0), kind='inkgold')
    # 兜：ひたいと 耳あて（かおは 見える）
    H = HEAD; K.loft(H, [(1.9, .63, .64, 0, .02, 4), (2.1, .61, .62, 0, .02, 3.2), (2.26, .46, .48, 0, .03, 2.4), (2.33, .14, .16, 0, .04)], kb, 'inkm', seg=30); K.loft(H, [(1.4, .62, .63, 0, .08, 4), (1.94, .64, .65, 0, .05, 4)], kb, 'inkm', seg=22, arc=(172, 368), th=.05, sub=1)
    for x in (1, -1): K.slab(H, [(0, -.1), (.6, .1), (.62, .24), (0, .06)], .13, au, 'inkgold', Matrix.Translation((0, 1.92, -.64)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02); K.tube(H, [(x * .58, 1.66, .06), (x * .74, 1.66, .06)], .2, kb, 'inkm', seg=20, bevel=.03)
    ghorns(K, 1.36, 1.98, 1.7, -.02)
    0


def ghorns(K, k, y, y2, z):
    """金の つの 2くみ と ひたいの むらさきの 結晶"""
    H = HEAD; i = cnt(K, H)
    for x in (1, -1):
        P = [V((x * q[0] * k, y + q[1] * k, z)) for q in ((.3, 0), (.42, .06), (.55, .17), (.635, .33), (.64, .5), (.58, .66), (.5, .78))]; K.tube(H, P, [r * k for r in (.1, .105, .1, .088, .068, .042, .004)], au, 'inkgold', seg=12); K.tube(H, [P[0], P[0].lerp(P[1], .75)], .128 * k, au, 'inkgold', seg=14, bevel=.02)
        P = [V((x * q[0] * k, y2 + q[1] * k, z - q[2] * k)) for q in ((.34, 0, .0), (.46, .02, .02), (.58, .1, .04), (.67, .22, .06), (.72, .36, .06))]; K.tube(H, P, [r * k for r in (.075, .075, .062, .04, .004)], au, 'inkgold', seg=10); K.tube(H, [(x * .32 * k, y2, z), (x * .42 * k, y2, z)], .105 * k, kb, 'inkm', seg=14, bevel=.02)
    zf = -.475 * k if k > 1.2 else -.475; y0 = y - .04 if k <= 1.2 else y - .02; M = Matrix.Translation((0, y0, zf)) @ rot('X', 9 if k > 1.2 else 14) @ Matrix.Scale(k, 4)
    plate(K, H, [(0, -.17), (.085, -.04), (.075, .06), (-.075, .06), (-.085, -.04)], .07, au, M, kind='inkgold', bevel=.012)
    bm = bmesh.new(); q = [bm.verts.new(M @ V(p)) for p in ((0, -.13, -.03), (.075, .03, -.03), (0, .4, -.0), (-.075, .03, -.03), (0, .04, -.11), (0, .06, .05))]
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)): bm.faces.new((q[a], q[b], q[4])); bm.faces.new((q[b], q[a], q[5]))
    K.add(H, bm, 1, neon=True); K.neon[H][-1]['fix'] = 1
    for o in K.objs[H][i:]: o['fix'] = 1


# ================================================================ スライム：ロイヤル・エメラルド
EM = dict(GS=rgb('1d7436'), GH=rgb('46b25a'), GD=rgb('062a16')); FURW = lambda c, n: lerp(rgb('b9ad98'), rgb('fffdf4'), n.y * .4 + .55)
eg = lambda c, n: lerp(rgb('03401c'), rgb('2fcf74'), n.y * .4 - n.x * .2 - n.z * .05 + .3)


def emerald(K, p, c, r, M=None, dia=False):
    """八角の エメラルド（カット）"""
    M = Matrix.Translation(V(c)) @ (M or Matrix()); Q = [(-.55, 1.15), (.55, 1.15), (.9, .75), (.9, -.75), (.55, -1.15), (-.55, -1.15), (-.9, -.75), (-.9, .75)] if not dia else [(-.05, 1.3), (.05, 1.3), (.85, .05), (.85, -.05), (.05, -1.3), (-.05, -1.3), (-.85, -.05), (-.85, .05)]; bm = bmesh.new(); L = [[bm.verts.new(M @ V((x * r * k, y * r * k, z * r))) for x, y in Q] for k, z in ((.86, .2), (1, -.1), (.86, -.38), (.52, -.55))]
    for a, b in zip(L, L[1:]):
        for j in range(8): bm.faces.new((a[j], a[(j + 1) % 8], b[(j + 1) % 8], b[j]))
    bm.faces.new(L[0]); bm.faces.new(L[-1]); K.add(p, bm, eg, 'inkjade', flat=True); return M, Q


def crown(K, y, r, k=1, tilt=6, cz=0):
    """金の かんむり：たまの ついた 8本の 角・エメラルド"""
    H = HEAD; i = cnt(K, H); n = 8; bm = bmesh.new(); O = []; N_ = n * 4
    for j in range(N_):
        a = math.tau * j / N_ - math.pi / 2; t = abs((j / 4) % 1 - .5) * 2; h = (.17 + .27 * t ** 1.7) * k; f = 1 + .22 * h / k; O.append([bm.verts.new((math.cos(a) * R_, Y, math.sin(a) * R_)) for R_, Y in ((r, 0), (r * f, h), (r * f - .045 * k, h), (r - .045 * k, 0))])
    for a, b in zip(O, O[1:] + O[:1]):
        for m in range(4): bm.faces.new((a[m], a[(m + 1) % 4], b[(m + 1) % 4], b[m]))
    K.add(H, bm, au, 'inkgold', bevel=.008); K.ring(H, (0, .015, 0), r + .01, .032 * k, au, 'inkgold', seg=32, rs=8)
    for j in range(n):
        a = math.tau * j / n - math.pi / 2; h = .46 * k; f = r * (1 + .22 * .44) - .02; K.ball(H, (math.cos(a) * f, h, math.sin(a) * f), .058 * k, au, 'inkgold', u=12, v=8)
        for q, s in ((a, .062), (a + math.pi / n, .0)):
            if s: emerald(K, H, (math.cos(q) * r * 1.03, .14 * k, math.sin(q) * r * 1.03), s * k, rot('Y', -math.degrees(q) - 90) @ Matrix.Diagonal((1.05, 1.1, 1, 1)), True)
            else: K.ball(H, (math.cos(q) * r * 1.02, .09 * k, math.sin(q) * r * 1.02), .022 * k, au, 'inkgold', u=8, v=6)
    M = Matrix.Translation((0, y, cz)) @ rot('X', tilt) @ rot('Z', -4); new(K, H, i, None, M)
    for o in K.objs[H][i:]: o['fix'] = 1


def goldpad(K, s=1, c=(1.45, .7, 0), tilt=-24):
    """3まい かさねの 金の 肩あてと 緑の 宝石"""
    i = cnt(K, UA)
    for y, r in ((-.24, .66), (-.03, .59), (.17, .51)):   # 下の だんほど 外へ はりだす
        K.loft(UA, [(y - .13, r, r * 1.02, .02, 0, 2.4), (y + .06, r * .93, r * .95, .01, 0, 2.4), (y + .19, r * .74, r * .77, 0, 0, 2.4)], au, 'inkgold', seg=30, sub=2, bevel=.012); K.loft(UA, [(y - .16, r * 1.03, r * 1.05, .02, 0, 2.4), (y - .1, r * 1.035, r * 1.055, .02, 0, 2.4)], au, 'inkgold', seg=30, sub=1, bevel=.014); K.loft(UA, [(y - .2, r * .9, r * .92, .02, 0, 2.4), (y - .15, r * .95, r * .97, .02, 0, 2.4)], GD3, 'inkb', seg=24, sub=1)
    K.loft(UA, [(.26, .43, .46, -.02, 0, 2.4), (.4, .3, .33, -.02, 0, 2.2), (.45, .1, .12, -.02, 0)], au, 'inkgold', seg=26); emerald(K, UA, (.02, .46, 0), .15, rot('X', 90)); K.box(UA, (.02, .43, 0), (.32, .08, .4), au, 'inkgold', bevel=.03)
    new(K, UA, i, None, Matrix.Translation(V(c)) @ rot('Z', tilt) @ Matrix.Scale(s, 4))


def ermine(K, k=1, dy=0, dz=0):
    """白い 毛の えり：首の うしろから 肩の うちがわを とおって むねの 前へ"""
    q = random.Random(3); C = CHEST; b = K.surf(C); H = [(0, 1.14, .5), (.36, 1.12, .43), (.6, 1.05, .2), (.66, .97, -.08), (.62, .84, -.34), (.54, .68, -.52), (.46, .5, -.6), (.4, .34, -.62)]; H = [V((x, y, z)) for x, y, z in H]; R_ = []
    for i in range(len(H) - 1): R_ += [H[i].lerp(H[i + 1], t) for t in (0, .5)]
    R_.append(H[-1]); P = [V((-p.x, p.y, p.z)) for p in R_[:0:-1]] + R_; P = [V((p.x * k, p.y + dy, p.z * k + dz)) for p in P]; Q = []
    for p in P: c, n, _, _ = b.find_nearest(p); Q.append(c + n * .05 if (p - c).dot(n) < .05 else p)
    m = len(Q) - 1; e = lambda i: min(1, min(i, m - i) / 4); K.tube(C, Q, [k * (.03 + .13 * e(i)) for i in range(m + 1)], FURW, 'inkwfur', seg=12)
    for i in range(1, m):
        T = (Q[i + 1] - Q[i - 1]).normalized(); o = b.find_nearest(Q[i])[1]; o = (o - T * o.dot(T)).normalized(); s = T.cross(o); w = V((0, -1, 0)); r = .13 * e(i) * k
        for j in range(7):
            h = (j - 3) * .5 + q.uniform(-.15, .15); d = (o * math.cos(h) + s * math.sin(h)).normalized(); ln = (.17 + q.random() * .07) * k; a = Q[i] + T * q.uniform(-.05, .05) + d * r * .55; K.horn(C, a, a + d * ln * .75 + w * ln * .75 + T * q.uniform(-.05, .05), .07 * k, FURW, 'inkwfur', bend=d * .035, n=3, seg=5)


def pendant(K, k=1, z=-.62, y=.34, w=.34):
    """金の 玉の くさりと 大きな エメラルド"""
    C = CHEST; b = K.surf(C)
    for m in range(13):
        t = m / 12 * 2 - 1
        if abs(t) < .2: continue
        r = b.ray_cast(V((t * w * k, y + .2 + .42 * t * t, -3)), V((0, 0, 1)));
        if r[0]: K.ball(C, r[0] + V((0, 0, -.03)), .052 * k, au, 'inkgold', u=12, v=8)
    r = b.ray_cast(V((0, y, -3)), V((0, 0, 1))); z = r[0].z - .04; M, Q = emerald(K, C, (0, y, z - .02), .155 * k); K.slab(C, [(a * .155 * k * 1.28, c * .155 * k * 1.24) for a, c in Q], .07 * k, au, 'inkgold', Matrix.Translation((0, y, z + .02)), bevel=.018)


@reg('slime2', 'ffd84a', 31000)
def slime2(K):
    with pal(b3_c, **EM): b3_c.slime(K)
    for D in (K.objs, K.neon):
        for o in D.pop(HEAD, []): bpy.data.objects.remove(o)
    pendant(K, 1.05, y=.3); goldpad(K, .93, (1.5, .82, 0), -18); ermine(K, 1.0)


@reg('g_slime2', 'ffd84a', 24000)
def g_slime2(K):
    with pal(b3_c, **EM): b3_c.g_slime(K)
    pendant(K, 1.15, y=.42, w=.4); goldpad(K, 1.06, (1.56, .84, 0), -16); ermine(K, 1.12, .06); crown(K, 2.12, .58, 1.3, 0, .02)


# ================================================================ ロック：マグマ・タイタン
LA_, LB, LC, LD = rgb('6a6462'), rgb('524c4b'), rgb('3f3a3a'), rgb('0c0808')
LAV = dict(RA=LA_, RB=LB, RC=LC, RD=LD); lv = lambda c, n: lerp(LC, LA_, n.y * .4 - n.z * .12 + .42); LK = 'inklava'
def amb(K, p, b, d, l, w): K.gem(p, b, d, l, w, lambda q, n: lerp(rgb('c23a08'), rgb('ffb45a'), n.y * .4 + .3 - n.z * .3), 'inkgem', n=6)
def clus(K, p, b, d, k=1):
    d = V(d).normalized(); amb(K, p, b, d, .6 * k, .15 * k)
    for i in range(3): a = i * 2.2 + .4; s = d.orthogonal().normalized(); t = d.cross(s); o = s * math.cos(a) + t * math.sin(a); amb(K, p, V(b) + o * .15 * k, d + o * .55, (.36, .28, .32)[i] * k, (.1, .085, .09)[i] * k)
def lava(K, p, L, r=.034, X=1, lift=0):
    """枝わかれ する 溶岩の ひび"""
    b = K.surf(p); g = random.Random(len(L) * 7 + int(X))
    for m, P in enumerate(L):
        P = [V((q[0] * X, q[1], q[2])) for q in P]; Q = [P[0]]
        for a, c in zip(P, P[1:]):
            d = c - a; T = V((-d.y, d.x, 0)); Q += [a.lerp(c, t + g.uniform(-.07, .07)) + T * g.uniform(-.17, .17) for t in (.33, .67)] + [c]
        cx = {UA: 1.5, LA: 1.5, HAND: 1.5, UL: .5, LL: .5}.get(p)
        def hit(q):   # 前（うしろ）から まっすぐ／うで・足は まん中へ むかって あてる
            d = V((0, 0, -math.copysign(1, q.z))) if cx is None else V((cx - q.x, 0, -q.z)).normalized(); h = b.ray_cast(q - d * 2, d); return h[0] if h[0] else b.find_nearest(q)[0]
        Q = [hit(q) for q in Q]; n = len(Q) - 1; k = r * (1.0 if m == 0 else .72)
        K.tube(p, Q, [k * (.12 + .88 * (1 - (i / n)) ** .7) * g.uniform(.65, 1.25) if m else k * (.15 + .95 * math.sin(math.pi * (.12 + .84 * i / n))) * g.uniform(.7, 1.25) for i in range(n + 1)], 1, seg=4, neon=True)
def bl(K, p):
    def f(x, y, z, r, c=None, n=30, rot=None):
        with pal(b3_a, **LAV): o = b3_a.bould(K, p, (x, y, z), r, c, n, rot); o['kind'] = LK; return o
    return f
def lk(K, p, i): new(K, p, i, LK)


def l_fore(K, s=1):
    i = cnt(K, LA); farm(K, lv, LK, 1.3 * s); b = bl(K, LA); q = lambda x, y, z: (1.5 + x * s, y, z * s)
    b(*q(.27, -.2, .02), (.12 * s, .34, .2 * s), LB, 26); b(*q(.02, -.68, -.27), (.24 * s, .15, .1 * s), LA_, 22); b(*q(.24, -.66, .1), (.1 * s, .15, .2 * s), LB, 22)
    lava(K, LA, [[q(-.1, .02, -.6), q(.08, -.2, -.6), q(-.02, -.4, -.6), q(.1, -.62, -.6)], [q(.08, -.2, -.6), q(.3, -.34, -.5), q(.4, -.56, -.3)], [q(.5, .0, .2), q(.5, -.3, .3), q(.4, -.6, .3)], [q(-.1, -.1, .6), q(.06, -.34, .6), q(-.04, -.62, .6)]], .034 * s)
    amb(K, LA, q(.33, -.12, .08), (1, .75, .15), .42 * s, .115 * s); amb(K, LA, q(.35, -.36, -.05), (1, .6, -.3), .28 * s, .085 * s); amb(K, LA, q(.32, -.52, .14), (1, .5, .4), .22 * s, .07 * s)
def l_fist(K, s=1):
    i = cnt(K, HAND)
    with pal(b3_a, **LAV): b3_a.rk_fist(K, 1.24 * s)
    lk(K, HAND, i); q = lambda x, y, z: (1.5 + x * s, y, z * s); lava(K, HAND, [[q(.6, -.86, -.2), q(.6, -1.02, 0), q(.6, -1.16, -.22)], [q(.6, -1.02, 0), q(.6, -1.2, .2), q(.6, -1.34, .22)], [q(.1, -.9, -.8), q(.24, -1.06, -.8), q(.16, -1.24, -.8)]], .032 * s)
def l_shin(K, s=1):
    calf(K, lv, LK, 1.32 * s); b = bl(K, LL); q = lambda x, y, z: (.5 + x * s, y, z * s); b(*q(0, -1.88, -.27), (.23 * s, .22, .13 * s), LA_, 30); b(*q(0, -2.3, -.24), (.17 * s, .24, .1 * s), LB, 26); b(*q(.26, -2.7, 0), (.11 * s, .16, .2 * s), LB, 22); b(*q(-.26, -2.7, 0), (.11 * s, .16, .2 * s), LC, 22)
    lava(K, LL, [[q(.2, -2.0, -.6), q(.12, -2.2, -.6), q(.22, -2.44, -.6), q(.06, -2.6, -.6), q(.14, -2.82, -.6)], [q(-.24, -2.1, -.5), q(-.18, -2.4, -.5), q(-.26, -2.7, -.5)], [q(.1, -2.0, .6), q(-.04, -2.3, .6), q(.08, -2.6, .6)]], .032 * s); amb(K, LL, q(.3, -2.12, .02), (1, .7, .05), .34 * s, .1 * s)
def l_foot(K, s=1):
    i = cnt(K, FOOT)
    with pal(b3_a, **LAV): b3_a.rk_foot(K, 1.12 * s)
    lk(K, FOOT, i)
    for x, z in ((-.28, -.72), (0, -.79), (.27, -.72)): K.horn(FOOT, (.5 + x * 1.12 * s, -2.86, z * 1.05 * s), (.5 + x * 1.2 * s, -2.98, (z - .2) * 1.12 * s), .085 * s, rgb('17120f'), 'inkm', bend=(0, .03, 0), n=3, seg=7)


def volcano(K, s=1, c=(1.5, .82, 0), tilt=-16):
    """王冠の ような 岩の 肩：岩の 板の あいだから 溶岩が あふれる"""
    i, j = cnt(K, UA), len(K.neon.get(UA, [])); b = bl(K, UA); n = 7
    K.loft(UA, [(-.4, .3, .32), (-.2, .43, .45), (.2, .38, .4), (.3, .3, .32)], LD, 'inkb', seg=18); K.loft(UA, [(.2, .35, .37), (.33, .28, .3), (.36, .1, .1)], 1, 'skin', seg=14, neon=True)
    for m in range(n):
        a = math.tau * m / n + .25; x, z = math.cos(a), math.sin(a); h = .1 * (m % 2); w = .2; T = V((-z, 0, x)); O_ = V((x, .16, z)).normalized(); U = O_.cross(T) if O_.cross(T).y > 0 else T.cross(O_)
        M = Matrix.Translation((x * .44, -.02, z * .46)) @ Matrix((T, U, T.cross(U))).transposed().to_4x4(); K.slab(UA, [(-w * .9, -.34), (w * .9, -.34), (w * 1.08, .0), (w * .74, .36 + h), (w * .2, .46 + h), (-w * .6, .4 + h), (-w * 1.05, .02)], .2, (lambda t: (lambda c_, n_: lerp(LC, t, n_.y * .4 + .5)))((LA_, LB)[m % 2]), LK, M, bevel=.035)
        a += math.pi / n; x, z = math.cos(a), math.sin(a); K.tube(UA, [(x * .4, .34, z * .42), (x * .49, .16, z * .51), (x * .5, -.06, z * .52), (x * .44, -.3, z * .46)], [.05, .042, .036, .012], 1, seg=5, neon=True)
    clus(K, UA, (.06, .28, 0), (.3, 1, 0), 1.15); amb(K, UA, (.42, .1, .2), (1, .6, .5), .36, .1); amb(K, UA, (.42, .1, -.22), (1, .6, -.5), .32, .09); amb(K, UA, (-.12, .3, .2), (-.2, 1, .5), .34, .1)
    M = Matrix.Translation(V(c)) @ rot('Z', tilt) @ Matrix.Scale(s, 4); new(K, UA, i, None, M)
    for o in K.neon[UA][j:]: o.data.transform(M)


CRACK = [[(0, .86, -1), (.05, .66, -1), (-.03, .48, -1), (.05, .28, -1), (-.03, .06, -1), (.03, -.16, -1), (-.04, -.4, -1)], [(-.02, .5, -1), (.2, .62, -1), (.42, .56, -1), (.62, .72, -.8)], [(-.02, .5, -1), (-.22, .58, -1), (-.4, .46, -1), (-.66, .56, -.8)], [(.05, .28, -1), (.24, .22, -1), (.44, .28, -1), (.6, .14, -.8)], [(.05, .28, -1), (-.2, .2, -1), (-.36, .26, -1), (-.56, .1, -.8)], [(-.03, .06, -1), (-.2, -.1, -1), (-.32, -.3, -.8)], [(.03, -.16, -1), (.2, -.28, -1), (.3, -.52, -.8)], [(.42, .56, -1), (.5, .4, -1)], [(-.4, .46, -1), (-.46, .3, -1)]]


def bighorns(K, k=1, y=1.9, x0=.3, z=.0):
    H = HEAD; i = cnt(K, H); hc = lambda c, n: lerp(rgb('2a1210'), rgb('7c3b33'), (c.y - y) * .7 / k + n.y * .25 + .2)
    for x in (1, -1):
        P = [V((x * (x0 + q[0] * k), y + q[1] * k, z + q[2] * k)) for q in ((0, 0, 0), (.16, -.02, 0), (.32, .03, -.02), (.45, .16, -.05), (.5, .34, -.08), (.47, .54, -.1), (.39, .74, -.1))]; K.tube(H, P, [r * k for r in (.145, .15, .135, .115, .088, .052, .004)], hc, 'inkhorn', seg=9)
        K.slab(H, [(-.17, .14), (.0, .18), (.17, .14), (.19, -.1), (.05, -.2), (-.12, -.17)], .1 * k, lv, LK, Matrix.Translation(P[0]) @ rot('Y', 90) @ Matrix.Scale(k, 4), bevel=.025)
    for o in K.objs[H][i:]: o['fix'] = 1


def crest(K, y=1.98, z=-.3, k=1, R=.36, h=.82):
    """ひたいから 頭に ならぶ 岩の とげ"""
    H = HEAD; i = cnt(K, H)
    for a, dy, up, l, r in ((0, -.2, .75, .3, .1), (26, -.16, .75, .24, .085), (-26, -.16, .75, .24, .085), (13, -.06, 1.1, .32, .1), (-13, -.06, 1.1, .32, .1), (0, .06, 2.2, .5, .135), (40, -.03, 1.0, .34, .1), (-40, -.03, 1.0, .34, .1), (27, .08, 1.6, .4, .115), (-27, .08, 1.6, .4, .115), (66, .03, 1.0, .34, .11), (-66, .03, 1.0, .34, .11), (180, .02, 1.1, .4, .14), (140, .04, 1.1, .36, .13), (-140, .04, 1.1, .36, .13), (102, .04, 1.1, .34, .12), (-102, .04, 1.1, .34, .12), (180, -.2, .6, .34, .13), (150, -.2, .6, .3, .12), (-150, -.2, .6, .3, .12)):
        q = D_(a); d = V((math.sin(q), 0, -math.cos(q))); w = R * (1 if dy < 0 else (1 - (dy / .3) ** 2) ** .5); B_ = V((0, y + dy * k, z)) + d * (w - .05) - V((0, .1 * k, 0)); u = (d * .5 + V((0, up, 0))).normalized(); T = V((math.cos(q), 0, math.sin(q))); N = u.cross(T); N = N if N.dot(d) > 0 else -N
        bm = bmesh.new(); v = [bm.verts.new(B_ + p) for p in (V((0, 0, 0)) + N * r * .9 * k, T * r * k + u * l * .3 * k, -T * r * k + u * l * .3 * k, u * l * k * .35 + N * r * .85 * k, -N * r * .6 * k + u * l * .2 * k, u * l * 1.15 * h * k)]
        for f in ((0, 1, 3), (0, 3, 2), (3, 1, 5), (3, 5, 2), (1, 4, 5), (4, 2, 5), (0, 4, 1), (0, 2, 4)): bm.faces.new([v[j] for j in f])
        K.add(H, bm, lv, LK, flat=True)
    for o in K.objs[H][i:]: o['fix'] = 1


@reg('rock2', 'ff7a1c', 34000)
def rock2(K):
    """初期ロックと おなじ 大きな 岩の かたまりの 体（もっと 太く）に、溶岩の ひびと 火山の 肩"""
    with pal(b3_a, **LAV, amber=amb, cluster=lambda *a, **k: None, glowpaint=lambda *a: None): b3_a.rock(K)
    for D in (K.objs, K.neon):
        for o in D.pop(HEAD, []): bpy.data.objects.remove(o)
    for L in K.objs.values():
        for o in L:
            if o['kind'] == 'inkrock': o['kind'] = LK
    C = CHEST; b = bl(K, C)   # 首から 肩へ もりあがる 岩・ぶあつい むね
    for x in (1, -1): b(x * .4, 1.12, .12, (.36, .22, .34), LB, 34, (0, 0, x * -24)); b(x * .42, .5, -.5, (.44, .33, .2), LA_, 40, (0, 0, x * -8)); b(x * .86, .32, .06, (.2, .4, .36), LC, 28, (0, 0, x * -14))
    lava(K, C, CRACK, .062); lava(K, C, [[(.1, .9, 1), (.3, .6, 1), (.16, .3, 1), (.3, 0, 1), (.14, -.4, 1)], [(.3, .6, 1), (.62, .5, 1)], [(-.2, .8, 1), (-.4, .5, 1), (-.26, .16, 1), (-.42, -.2, 1)]], .04)
    for x in (1, -1): lava(K, C, [[(.78, .3, -1), (.7, .06, -1), (.6, -.16, -1), (.54, -.44, -1)]], .034, x); clus(K, C, (x * .46, 1.08, .3), (x * .3, 1, .4), .95)
    amb(K, C, (.1, .85, .55), (.1, .6, 1), .4, .11); amb(K, C, (-.14, .5, .58), (-.1, .5, 1), .34, .1)
    for x in (1, -1): lava(K, HIP, [[(.14, -.62, -1), (.26, -.84, -1), (.18, -1.0, -1)]], .03, x)
    volcano(K, 1.2, (1.5, .84, 0), -14); lava(K, UA, [[(1.5, .3, -.9), (1.6, .14, -.9), (1.5, -.08, -.9)], [(2.4, .3, .1), (2.4, .12, -.06), (2.4, -.08, .06)]], .036)
    lava(K, LA, [[(1.4, .06, -.9), (1.58, -.2, -.9), (1.46, -.42, -.9), (1.6, -.7, -.9)], [(1.58, -.2, -.9), (1.8, -.34, -.7), (1.9, -.6, -.5)], [(2.3, .1, .2), (2.3, -.3, .3), (2.2, -.66, .2)], [(1.4, .0, .9), (1.56, -.3, .9), (1.44, -.64, .9)]], .044)
    for q, d, l, w in (((1.9, -.02, .08), (1, .8, .1), .5, .14), ((1.94, -.3, -.12), (1, .6, -.3), .36, .11), ((1.9, -.5, .18), (1, .5, .4), .3, .09)): amb(K, LA, q, d, l, w)
    lava(K, HAND, [[(2.4, -.86, -.24), (2.4, -1.04, 0), (2.4, -1.22, -.26)], [(2.4, -1.04, 0), (2.4, -1.26, .24), (2.4, -1.44, .26)], [(1.6, -.94, -1), (1.74, -1.12, -1), (1.66, -1.34, -1)]], .04)
    lava(K, UL, [[(.4, -1.0, -.9), (.58, -1.2, -.9), (.46, -1.42, -.9), (.62, -1.7, -.9)], [(.58, -1.2, -.9), (.78, -1.32, -.7), (.88, -1.54, -.5)], [(.5, -1.1, .9), (.64, -1.4, .9), (.5, -1.7, .9)]], .042); amb(K, UL, (.86, -1.18, 0), (1, .8, 0), .42, .12); amb(K, UL, (.86, -1.38, .14), (1, .6, .4), .28, .09)
    lava(K, LL, [[(.7, -2.0, -.9), (.6, -2.2, -.9), (.72, -2.44, -.9), (.56, -2.62, -.9), (.64, -2.84, -.9)], [(.28, -2.1, -.7), (.34, -2.4, -.7), (.26, -2.7, -.7)], [(.6, -2.0, .9), (.46, -2.3, .9), (.58, -2.6, .9)]], .038)
    for x, z in ((-.28, -.76), (0, -.83), (.27, -.76)): K.horn(FOOT, (.5 + x * 1.16, -2.86, z), (.5 + x * 1.24, -2.98, z - .24), .09, rgb('17120f'), 'inkm', bend=(0, .03, 0), n=3, seg=7)
    glowpaint(K, rgb('f04a0c'), .05, .8)


@reg('g_rock2', 'ff7a1c', 24000)
def g_rock2(K):
    l_fore(K, 1.24); l_fist(K, 1.08); l_shin(K, 1.34); l_foot(K, 1.14); volcano(K, 1.2, (1.6, .9, 0)); K.box(UA, (1.51, .62, 0), (1.08, .5, 1.08), LD, 'inkb', bevel=.1)
    C = CHEST; b = bl(K, C); K.box(C, (0, .4, 0), (2.0, 1.26, 1.08), LD, 'inkb', bevel=.08)
    for x in (1, -1): b(x * .44, .56, -.5, (.46, .34, .16), LA_, 40, (0, 0, x * -8)); b(x * .84, .5, -.46, (.18, .28, .16), LB, 26); b(x * .2, .1, -.52, (.2, .13, .1), LA_, 22); b(x * .2, -.12, -.52, (.19, .12, .09), LB, 22); b(x * .6, .06, -.5, (.24, .22, .11), LC, 24); b(x * .4, .56, .52, (.46, .42, .15), LB, 34); b(x * .5, .06, .5, (.42, .24, .12), LC, 26); b(x * .6, .98, 0, (.34, .13, .5), LC, 28); b(x * .99, .3, 0, (.09, .4, .4), LB, 24)
    lava(K, C, [[(q[0] * 1.1, q[1], q[2]) for q in P] for P in CRACK], .046); clus(K, C, (.5, 1.02, .3), (.3, 1, .4), .8); clus(K, C, (-.5, 1.02, .3), (-.3, 1, .4), .8)
    b = bl(K, HIP); K.loft(HIP, [(-.92, 1.02, .56, 0, 0, 5), (-.62, 1.02, .56, 0, 0, 5)], LD, 'inkb', seg=28, sub=1)
    for i in range(14): a = i * math.tau / 14; b(math.cos(a) * .98, -.74, math.sin(a) * .54, (.22, .16, .16), None, 20)
    b(0, -.84, -.6, (.28, .22, .12), LA_, 28); lava(K, HIP, [[(-.7, -.68, -1), (-.4, -.8, -1), (-.2, -.7, -1)], [(.7, -.68, -1), (.4, -.8, -1), (.2, -.7, -1)]], .034)
    b = bl(K, HEAD)   # ひたいと ほおの 岩（かおは 見える）
    for i in range(9): a = math.radians(-20 - 140 * i / 8); b(math.cos(a) * .6, 2.06 + .03 * (i % 2), math.sin(a) * .6, (.17, .14, .13), (LA_, LB)[i % 2], 22, (0, -math.degrees(a) - 90, 0))
    for i in range(8): a = math.radians(20 + 140 * i / 7); b(math.cos(a) * .6, 1.98 - .1 * (i % 2), math.sin(a) * .58, (.19, .24, .15), (LB, LC)[i % 2], 22, (0, -math.degrees(a) - 90, 0))
    for x in (1, -1): b(x * .6, 1.6, .08, (.12, .3, .26), LB, 24)
    crest(K, 2.14, .02, 1.25, .58); bighorns(K, 1.3, 1.98, .54, -.02); glowpaint(K, rgb('f04a0c'), .05, .8)
