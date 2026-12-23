"""進化アバター 残り 8体（evo.py の つづき）。もとの 形に 色の いれかえ ＋ 新しい 部品。g=True は ふだんの 装備（アバターの 上に つける）
magnet2 … グラビティ・コア / plant2 … 月下の森王 / rock2 … マグマ・タイタン / ice2 … 氷河の皇帝
volt2 … 紫電の雷神 / slime2 … ロイヤル・エメラルド / wind2 … 嵐の天空竜 / galaxy2 … 超新星"""
from evo import *

AU = rgb('e6ac38')
T4 = lambda x, y, z, rx=0, ry=0, rz=0: Matrix.Translation((x, y, z)) @ Euler([math.radians(a) for a in (rx, ry, rz)]).to_matrix().to_4x4()


def drop(K, *parts):
    for p in parts:
        for D in (K.objs, K.neon):
            for o in D.get(p, []): bpy.data.objects.remove(o)
            D[p] = []


def sheet(K, part, rows, col, kind, th=.05):
    """点の あみ → うすい 布や まく"""
    bm = bmesh.new(); R = [[bm.verts.new(q) for q in r] for r in rows]
    for a, b in zip(R, R[1:]):
        for j in range(len(a) - 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    o = K.add(part, bm, col, kind); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = th; K.apply(o); K.paint(o, col)


def bolt(K, part, M, s=1, th=.08):
    K.slab(part, [(x * s, y * s) for x, y in ((.16, .5), (-.26, -.06), (-.03, -.03), (-.16, -.5), (.26, .1), (.04, .07))], th, 1, 'metal', M, bevel=0, neon=True)


def collar(K, r, y, h, col, kind='metal'):
    """えりもとの 金の 輪"""
    K.ring(CHEST, (0, y, 0), r, h, col, kind, rot=(8, 0, 0), ry=.8, seg=26)


# ============================================================ マグネット：グラビティ・コア
GRAV = {'5b6370': '20202a', '98a2b0': 'e0a636', 'a4aebc': 'e0a636', '2a2e36': '101016', 'd8202c': '2b2140', '1f5fd8': '2b2140', 'eef2f6': 'ffd676', '434a56': '1a1a22'}


def d_magnet(K, g):
    k = 1.12 if g else 1; c = V((0, .75, 1.45)); blk = rgb('17161e')
    # せなかに うく 二重の 磁石の 輪（よこから 見ても 輪に 見える むき）
    for R, yaw, r in ((1.12 * k, 58, .13), (.8 * k, -38, .085)):
        K.ring(CHEST, c, R, r, blk, 'metal', rot=(90, yaw, 0), seg=40, rs=8); K.ring(CHEST, c, R * .87, r * .32, 1, neon=True, rot=(90, yaw, 0), seg=36, rs=5)
        M = T4(*c, 0, yaw, 0)
        for i in range(4 if R > 1 else 3):
            a = i * math.tau / (4 if R > 1 else 3) + .4; K.ball(CHEST, M @ V((math.cos(a) * R, math.sin(a) * R, 0)), (r * 1.75,) * 3, AU, 'metal', u=12, v=8)
    K.ball(CHEST, c, .3 * k, rgb('050308'), 'skin', u=16, v=12); K.ring(CHEST, c, .43 * k, .035, 1, neon=True, rot=(70, 20, 0), seg=26)
    # うかぶ 鉄の かけら
    for i in range(7): a = i * 2.4; K.rock(CHEST, c + V((math.cos(a) * 1.35, math.sin(a) * 1.3, (i % 3 - 1) * .4)), .09 + .03 * (i % 3), rgb('3a3844'), 'metal', npts=9)
    # 金の かんむりの つの
    for x in (1, -1):
        K.horn(HEAD, (x * .42 * k, 1.86, -.12), (x * .7 * k, 2.62 * (1.03 if g else 1), .2), .13, AU, 'metal', bend=(x * .2, 0, 0), n=6)
        K.horn(HEAD, (x * .5 * k, 1.66, .02), (x * .98 * k, 2.06, .36), .1, AU, 'metal', bend=(x * .08, -.06, 0), n=5)
    K.gem(HEAD, (0, 2.0, -.5 * k), (0, .9, -.18), .26, .1, 1, neon=True)
    # 肩の 金の とげ
    for i in range(3): K.horn(UA, (1.68, .92 - i * .1, (i - 1) * .3), (2.2 * (1.04 if g else 1), 1.4 - abs(i - 1) * .16, (i - 1) * .46), .14, AU, 'metal', bend=(.08, 0, 0))
    for z in (.22, -.22): K.vein(CHEST, [(z * 2.4, .85, -.6), (z * 1.5, .55, -.72), (z * 2.2, .15, -.62)], .045, 1)


# ============================================================ プラント：月下の森王
MOON = {'8a6238': 'e4dfd2', '553a20': '9a958c', '3f9a3a': '1c8d88', '7ed957': '7deed8', '2c7a34': '125f63', 'b23a56': 'f2fff9', 'c23a56': 'f2fff9', 'd8c79a': 'f2fff9', 'ff5fc0': '9fd4ff', 'ffb6e6': 'f4fbff', 'e0307a': '9fd4ff', 'ff9ccc': 'f4fbff', 'ffe14a': 'fff2b0', '8be060': '9ff5e4'}


def d_plant(K, g):
    k = 1.14 if g else 1; W, D = rgb('ece7da'), rgb('a29c92'); f = lambda c, n: lerp(D, W, .6 + n.y * .3 - .25 * abs(math.sin(c.x * 11 + c.y * 5)))
    for x in (1, -1):   # えだの つの
        P = [V(q) for q in ((x * .3 * k, 1.95, .0), (x * .62 * k, 2.3, .12), (x * .8 * k, 2.75, .2), (x * .74 * k, 3.2, .3))]; K.tube(HEAD, P, [.12, .1, .075, .012], f, 'wood', seg=7)
        for i, (t, d) in enumerate(((1, (.5, .22, -.12)), (1.6, (-.26, .5, .1)), (2.1, (.42, .4, .16)), (.5, (.3, .1, .3)))): a = P[int(t)].lerp(P[int(t) + 1], t % 1); K.horn(HEAD, a, a + V((x * d[0], d[1], d[2])), .055, f, 'wood', bend=(0, .06, 0), n=4, seg=5)
        for t in (1, 2): K.ball(HEAD, P[t] + V((x * .1, .1, -.05)), .055, 1, neon=True, u=8, v=6)
    # 三日月の ひたい
    Mo = T4(0, 2.06, -.5 * k, 14); ou = [(math.cos(a) * .26, math.sin(a) * .26) for a in [math.radians(200 + 14 * i) for i in range(11)]]; inn = [(math.cos(a) * .2, math.sin(a) * .2 + .1) for a in [math.radians(340 - 14 * i) for i in range(11)]]
    K.slab(HEAD, ou + inn, .08, 1, 'metal', Mo, bevel=0, neon=True)
    # 白木の 鎧
    for i in range(3): y = 1.0 - i * .22; r = (.48 + i * .055) * k; K.loft(UA, [(y + .13, r * .72, r * .74, 1.5 + i * .03, 0), (y, r, r, 1.53 + i * .03, 0), (y - .12, r * 1.05, r * 1.05, 1.55 + i * .03, 0)], f, 'wood', seg=14, sub=1)
    for i in range(4): a = -.9 + i * .6; K.horn(UA, (1.62 + math.cos(a) * .22, 1.0, math.sin(a) * .3), (1.9 + math.cos(a) * .4, 1.55 + .12 * (i % 2), math.sin(a) * .7), .09, rgb('f2fff9'), 'metal', bend=(.06, 0, 0), n=5)
    for x in (1, -1):
        K.slab(CHEST, [(.02, .28), (.6, .34), (.78, .06), (.5, -.28), (.05, -.42)][::x], .13, f, 'wood', T4(0, .5, -.6 * (1.02 if g else 1)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.04)
        K.vein(CHEST, [(x * .1, .1, -.75), (x * .3, .4, -.76), (x * .62, .6, -.74), (x * .75, .95, -.4)], .045, 1); K.vein(CHEST, [(x * .3, .4, -.76), (x * .5, .22, -.74)], .035, 1)
    K.gem(CHEST, (0, .34, -.66), (0, 0, -1), .24, .17, 1, neon=True, n=6)
    # 葉の マント
    L = 2.5 if g else 2.2; rows = []
    for i in range(11):
        t = i / 10; rows.append([(u * (.8 * k) * (1 + .35 * t), 1.0 - L * t * (1 - .16 * abs(math.sin(u * 8)) * t), .56 * k + .7 * t ** 1.3 - .16 * u * u + .06 * math.sin(u * 9) * t) for u in [j / 5 - 1 for j in range(11)]])
    sheet(K, CHEST, rows, lambda c, n: lerp(rgb('7deed8'), rgb('0f4f56'), (c.y + 1.4) * .5), 'leaf')
    for x, y in ((.45, .2), (-.45, -.1), (0, -.6), (.6, -.8), (-.62, -.75)): K.ball(CHEST, (x, y, .72 * k + (1 - y) * .3), .05, 1, neon=True, u=7, v=5)
    for y in (-.1, -.4): K.vein(LA, [(1.5, y + .15, -.48 * k), (1.85, y, -.42 * k), (2.0, y - .12, 0)], .04, 1)


# ============================================================ ロック：マグマ・タイタン
LAVA = {'a08c74': '332a29', '86735e': '272020', '6d5d4d': '1b1616', '33291f': '120e0e', '4a3826': '3a1a12', 'ffb52e': 'ff5a18', 'fff0a0': 'ffc04a'}


def d_rock(K, g):
    k = 1.14 if g else 1; B = rgb('241d1d'); hot = lambda c, n: lerp(rgb('ff4a10'), rgb('ffcf4a'), n.y * .5 + .3); rk = lambda y0: (lambda c, n: lerp(B, rgb('8a2a10'), (c.y - y0) * 1.5 - .3))
    # 肩の 火山
    K.loft(UA, [(.62, .66 * k, .68 * k, 1.62, 0), (.86, .56 * k, .58 * k, 1.64, 0), (1.12, .38 * k, .4 * k, 1.66, 0), (1.36, .27 * k, .28 * k, 1.68, 0)], rk(.75), 'rock', seg=11, sub=1, flat=True)
    K.loft(UA, [(1.2, .2 * k, .21 * k, 1.68, 0), (1.375, .22 * k, .23 * k, 1.68, 0)], 1, neon=True, seg=11, sub=1)
    for i in range(6): a = i * 1.047 + .3; K.gem(UA, (1.68 + math.cos(a) * .27 * k, 1.28, math.sin(a) * .28 * k), (math.cos(a) * .35, 1, math.sin(a) * .35), .28, .1, B, 'rock')
    for a in (-.6, -1.6, -2.6, 1.4): c, s = math.cos(a), math.sin(a); K.vein(UA, [(1.68 + c * .27 * k, 1.36, s * .28 * k), (1.66 + c * .45 * k, 1.08, s * .46 * k), (1.64 + c * .6 * k + .06, .84, s * .6 * k), (1.62 + c * .7 * k, .62, s * .7 * k)], .055, 1)
    # せなかの 岩の とげ
    for i, (x, y, l) in enumerate(((0, .85, 1.1), (.42, .7, .95), (-.42, .7, .95), (.25, .25, .85), (-.25, .25, .85), (0, -.15, .65))): K.gem(CHEST, (x * k, y, .42 * k), (x * .7, .75, .8), l, .2, rk(.9 + y * .6), 'rock')
    # むねの マグマの 割れ目
    z = -.78 if g else -.74
    for P in ([(0, .78, z + .1), (.1, .5, z), (-.06, .25, z), (.08, -.05, z), (0, -.4, z + .1)], [(.1, .5, z), (.42, .62, z + .04), (.75, .5, z + .2)], [(-.06, .25, z), (-.4, .38, z + .04), (-.74, .24, z + .2)], [(.08, -.05, z), (.45, -.16, z + .14)], [(.1, .5, z), (-.3, .72, z + .06)]): K.vein(CHEST, P, .06, 1)
    # つのと ひたい
    for x in (1, -1): K.tube(HEAD, [(x * .42 * k, 1.92, -.05), (x * .82 * k, 2.08, -.05), (x * 1.02 * k, 2.42, -.1), (x * .92 * k, 2.8, -.18)], [.17, .14, .1, .015], rk(1.9), 'rock', seg=7)
    for i in range(3): K.gem(HEAD, ((i - 1) * .24, 2.02, -.1 + abs(i - 1) * .08), ((i - 1) * .3, 1, .3), .46 - abs(i - 1) * .12, .12, rk(2.0), 'rock')
    # うで・すね
    for a in (.4, 1.9, 3.6, 5.2): c, s = math.cos(a), math.sin(a); R = .64 * k if g else .56; K.vein(LA, [(1.5 + c * R * .85, .05, s * R * .85), (1.5 + c * R + .04, -.25, s * R), (1.5 + c * R, -.5, s * R + .06), (1.5 + c * R * .9, -.78, s * R * .9)], .05, 1)
    z = -.66 if g else -.48; K.vein(LL, [(.4, -2.0, z), (.6, -2.25, z), (.44, -2.5, z), (.58, -2.75, z)], .055, 1)


# ============================================================ アイス：氷河の皇帝
GLACIER = {'1b2436': '0c1638', '33425e': '1b2f66', '8fdcff': '2f74e6', 'd8f5ff': 'c4e4ff', '5fb8e6': '8fd0ff', '26436e': '122358', 'e4f9ff': 'b4daff', 'cfe2f2': 'd9e6f6'}


def d_ice(K, g):
    k = 1.14 if g else 1; I0, I1, SV = rgb('2c66d8'), rgb('cfeaff'), rgb('dfeaf8'); ic = lambda c, n: lerp(I0, I1, .5 + n.y * .45 - n.z * .28 + n.x * .15)
    # かんむり
    r = .56 * k if g else .5; y = 2.0 if g else 1.98
    K.loft(HEAD, [(y - .07, r, r * 1.04), (y + .07, r * 1.03, r * 1.07)], SV, 'metal', seg=24, sub=1, bevel=.02)
    for i in range(9): a = math.radians(-90 + i * 40); K.gem(HEAD, (math.cos(a) * r, y + .04, math.sin(a) * r * 1.04), (math.cos(a) * .22, 1, math.sin(a) * .22), (.86, .5, .66, .46, .56)[min(i, 9 - i)] * k, .12, ic)
    K.gem(HEAD, (0, y, -r * 1.06), (0, 0, -1), .14, .11, 1, neon=True, n=6)
    # せなかの 巨大な 結晶（おうぎ）
    for i in range(7): a = math.radians(-66 + i * 22); l = (1.75 - abs(i - 3) * .2) * k; K.gem(CHEST, (math.sin(a) * .35, .62 + math.cos(a) * .12, .5 * k), (math.sin(a) * 1.0, math.cos(a) * .95 + .12, .72), l, .2, ic, n=6)
    for i in range(4): a = math.radians(-48 + i * 32); K.gem(CHEST, (math.sin(a) * .3, .4, .6 * k), (math.sin(a) * 1.0, .45, 1), 1.0 * k, .15, I1)
    # むねの 氷の よろいと 肩あて
    for x in (1, -1): K.slab(CHEST, [(.02, .3), (.62, .38), (.84, .06), (.5, -.3), (.04, -.5)][::x], .14, ic, 'crystal', T4(0, .5, -.62 * (1.02 if g else 1)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.03, seg=1); K.tube(CHEST, [(x * .04, .0, -.72), (x * .5, .2, -.72), (x * .84, .56, -.66), (x * .66, .88, -.62)], .035, SV, 'metal', seg=6)
    K.gem(CHEST, (0, .4, -.68), (0, 0, -1), .26, .2, 1, neon=True, n=6)
    for i in range(3): y1 = 1.0 - i * .22; R = (.5 + i * .055) * k; K.loft(UA, [(y1 + .13, R * .72, R * .74, 1.52 + i * .03, 0), (y1, R, R, 1.55 + i * .03, 0), (y1 - .11, R * 1.04, R * 1.04, 1.57 + i * .03, 0)], ic, 'crystal', seg=9, sub=1, flat=True); K.ring(UA, (1.57 + i * .03, y1 - .11, 0), R * 1.04, .035, SV, seg=20)
    for i, (z, l) in enumerate(((0, .85), (-.26, .62), (.26, .62))): K.gem(UA, (1.7, .98, z), (.7, 1, z * 1.6), l * k, .14, ic)
    # こしの 氷の ころも
    for i in range(9): a = math.radians(20 + i * 17.5); K.gem(HIP, (math.cos(a) * .72 * k, -.66, math.sin(a) * .5 * k), (math.cos(a) * .32, -1, math.sin(a) * .5), .95 + .16 * (i % 2), .15, ic)
    K.ring(HIP, (0, -.64, 0), .74 * k, .055, SV, ry=.72, seg=26)


# ============================================================ ボルト：紫電の雷神
RAIJIN = {'eef1f5': '1d1828', 'c3cad6': '0f0c16', 'ffc814': '7d36ea', '23262e': '0b0911', 'c8702c': 'e0a636'}


def d_volt(K, g):
    k = 1.14 if g else 1; BLK = rgb('17131f'); c = V((0, .95, 1.05 * k)); R = 1.42 * k; yaw = 30; M = T4(*c, 0, yaw, 0)
    # せなかの 雷の 輪と たいこ
    K.ring(CHEST, c, R, .06, AU, 'metal', rot=(90, yaw, 0), seg=44); K.ring(CHEST, c, R * .9, .03, 1, neon=True, rot=(90, yaw, 0), seg=40, rs=5)
    for i in range(7):
        a = math.radians(-36 + i * 42); q = M @ V((math.cos(a) * R, math.sin(a) * R, 0)); A = T4(0, 0, 0, 0, yaw, 0); d = A @ V((0, 0, 1))
        K.tube(CHEST, [q - d * .15, q - d * .05, q + d * .05, q + d * .15], [.19, .24, .24, .19], BLK, 'metal', seg=14)
        for s in (1, -1): K.ring(CHEST, q + d * .15 * s, .2, .035, AU, rot=(90, yaw, 0), seg=16, rs=5); K.ball(CHEST, q + d * .15 * s, (.12, .12, .05), 1, neon=True, rot=(0, yaw, 0), u=10, v=5)
    # 雷神の つの・さかだつ かみ
    for x in (1, -1): K.horn(HEAD, (x * .28 * k, 2.0, -.3), (x * .46 * k, 2.72, -.4), .13, AU, 'metal', bend=(x * .16, 0, 0), n=6)
    for i in range(6): a = math.radians(-60 + i * 24); K.horn(HEAD, (math.sin(a) * .26 * k, 2.0 + .06 * k, .14), (math.sin(a) * .8 * k, 2.72 - abs(i - 2.5) * .08, .62), .17, lambda p, n: lerp(rgb('4a1c9c'), rgb('d9b8ff'), (p.y - 2.05) * 1.5), 'fur', bend=(0, .1, 0), n=5, seg=5)
    # むねと 肩の いなずま
    bolt(K, CHEST, T4(0, .3, -.72 if g else -.7), .95)
    for x in (1, -1): K.tube(CHEST, [(x * .92, .86, -.42), (x * .5, .72, -.64), (x * .22, .52, -.7)], [.09, .08, .05], AU, 'metal', seg=6)
    for i in range(3): y = 1.0 - i * .22; r = (.48 + i * .055) * k; K.loft(UA, [(y + .13, r * .72, r * .74, 1.5 + i * .03, 0), (y, r, r, 1.53 + i * .03, 0), (y - .12, r * 1.05, r * 1.05, 1.55 + i * .03, 0)], BLK, 'metal', seg=18, sub=1); K.ring(UA, (1.55 + i * .03, y - .12, 0), r * 1.05, .035, AU, seg=22)
    for i, z in enumerate((-.3, 0, .3)): K.slab(UA, [(0, 0), (.2, .02), (.16, .3), (.34, .3), (.1, .86 - abs(z) * .8), (.14, .46), (-.02, .46)], .07, 1, 'metal', T4(1.72, .96, z), bevel=0, neon=True)
    bolt(K, LA, T4(1.5, -.36, -.62 * k if g else -.44), .5); bolt(K, LL, T4(.5, -2.4, -.64 if g else -.42), .5)
    # こしの 布（黒と むらさき）
    for x0 in (.3, -.3): sheet(K, HIP, [[(x0 + u * .24 * k * (1 + t * .3), -.66 - t * 1.2, -.5 * k - .1 * t + .03 * math.sin(u * 6 + t * 5)) for u in (-1, -.5, 0, .5, 1)] for t in [i / 6 for i in range(7)]], lambda p, n: lerp(rgb('7d36ea'), BLK, (p.y + 1.9) * 1.1), 'cloth')
    K.ring(HIP, (0, -.64, 0), .74 * k, .06, AU, ry=.72, seg=26)


# ============================================================ スライム：ロイヤル・エメラルド
EMERALD = {'2f8a1c': '06391f', '66d02e': '0d7a40', 'd6ffb0': '7ff0b0', '2a0a45': '05200f', '1c0630': '04180c'}


def d_slime(K, g):
    k = 1.12 if g else 1; RB = rgb('0fae5c')
    # 金の かんむり
    y, r = (2.62, .5) if g else (2.06, .42); K.loft(HEAD, [(y - .1, r, r), (y + .1, r * 1.06, r * 1.06)], AU, 'metal', seg=26, sub=1, bevel=.02)
    for i in range(8):
        a = i * math.tau / 8 - math.pi / 2; b = V((math.cos(a) * r * 1.04, y + .06, math.sin(a) * r * 1.04)); l = .42 if i % 2 == 0 else .26; K.horn(HEAD, b, b + V((math.cos(a) * .13, l, math.sin(a) * .13)), .13, AU, 'metal', n=3, seg=6); K.ball(HEAD, b + V((math.cos(a) * .13, l, math.sin(a) * .13)), .06, rgb('ffe9a8'), 'metal', u=9, v=6)
        K.gem(HEAD, V((math.cos(a) * r * 1.04, y, math.sin(a) * r * 1.04)), (math.cos(a), 0, math.sin(a)), .09, .075, 1 if i == 0 else RB, 'gem', neon=i == 0)
    # 金の 肩あて
    for i in range(3): y1 = 1.0 - i * .23; R = (.52 + i * .06) * k; K.loft(UA, [(y1 + .14, R * .7, R * .72, 1.5 + i * .03, 0), (y1, R, R, 1.53 + i * .03, 0), (y1 - .13, R * 1.06, R * 1.06, 1.55 + i * .03, 0)], AU if i != 1 else rgb('b67a1c'), 'metal', seg=20, sub=2)
    K.gem(UA, (1.95 * (1.04 if g else 1), .9, 0), (1, .5, 0), .26, .2, RB, 'gem', n=6)
    # 王の マント（ふちは 金）
    L = 2.6 if g else 2.35; us = [j / 5 - 1 for j in range(11)]; pt = lambda u, t: (u * .86 * k * (1 + .38 * t), 1.02 - L * t, (.72 if not g else .66) + .8 * t ** 1.3 - .18 * u * u + .06 * math.sin(u * 9) * t)
    sheet(K, CHEST, [[pt(u, i / 10) for u in us] for i in range(11)], lambda c, n: lerp(rgb('0d6a3c'), rgb('07331d'), (c.y + 1.6) * .4), 'cloth', .06)
    for P in ([pt(u, 1) for u in us], [pt(1, i / 8) for i in range(9)], [pt(-1, i / 8) for i in range(9)]): K.tube(CHEST, P, .06, AU, 'metal', seg=6)
    K.ring(CHEST, (0, 1.0, .02), .6 * k, .13, rgb('f3ead2'), 'fur', rot=(12, 0, 0), ry=.82, seg=24, rs=8)
    # くさりと 大きな エメラルド
    z = -.92 if not g else -.72
    for i in range(9): t = i / 8 * 2 - 1; K.ball(CHEST, (t * .55, .36 + .5 * t * t, z + .3 * t * t), .075, AU, 'metal', u=8, v=6)
    K.gem(CHEST, (0, .22, z - .02), (0, 0, -1), .2, .2, RB, 'gem', n=6); K.ring(CHEST, (0, .22, z), .2, .05, AU, rot=(90, 0, 0), seg=20)
    # からだの なかの 金の つぶ
    rn = K.rnd
    for p, n, c0 in ((HEAD, 8, (0, 1.6 if not g else 2.45, 0)), (LA, 9, (1.5, -.4, 0)), (LL, 8, (.5, -2.35, 0))) + (((CHEST, 14, (0, -.1, 0)), (UL, 7, (.5, -1.4, 0))) if not g else ()):
        if not K.objs.get(p): continue
        b = K.surf(p)
        for _ in range(n):
            d = V((rn.random() * 2 - 1, (rn.random() * 2 - 1) * .8, rn.random() * 2 - 1)).normalized(); h = b.ray_cast(V(c0) + d * 3, -d)
            if h[0]: K.ball(p, h[0], .035 + rn.random() * .035, rgb('ffd566'), 'metal', u=6, v=5)
    K.ring(LA, (1.5, -.02, 0), (.62 if g else .44), .08, AU, seg=24); K.ring(HIP, (0, -.62, 0), .84 * k, .08, AU, ry=.8, seg=28)


# ============================================================ ウインド：嵐の天空竜
DRAGON = {'263040': '16244e', '3e4c63': '2a4280', '1a212d': '0e1836', '35d6ae': '3c66c4', '5d6b80': 'bccadf', '7a8aa2': 'bccadf', '9ff5dd': 'cfe2ff', '4a3a2e': '8794b0', '5a4636': '8794b0', '2f3c50': '1a2b5c'}


def d_wind(K, g):
    k = 1.14 if g else 1; N, SV, MB = rgb('1a2b5c'), rgb('ccd8ea'), rgb('3558a8'); drop(K, WING)
    old = [o for o in K.objs[CHEST] if o['kind'] == 'cloth' and max(v.co.z for v in o.data.vertices) > 1.3]   # 長い えりまきの さきは つばさと ぶつかる
    K.objs[CHEST] = [o for o in K.objs[CHEST] if o not in old]; [bpy.data.objects.remove(o) for o in old]
    # 竜の つばさ（右だけ。左は うつす）
    h = V((.36, .4, .74)) if g else V((.28, .35, .6)); s = 1.12 if g else 1; el = h + V((.95, 1.25, .38)) * s; w = h + V((2.0, 1.75, .6)) * s; fs = [h + V(q) * s for q in ((2.85, .55, .95), (2.3, -.35, .95), (1.45, -.85, .8), (.5, -.8, .4))]
    K.tube(WING, [h, h.lerp(el, .5) + V((0, .08, 0)), el], [.2, .17, .14], N, 'metal', seg=9); K.tube(WING, [el, w], [.14, .1], N, 'metal', seg=9); K.ball(WING, el, .19, SV, 'metal', u=10, v=8); K.ball(WING, h, .24, SV, 'metal', u=10, v=8); K.horn(WING, w, w + V((.22, .55, -.1)), .1, SV, 'metal'); K.horn(WING, el, el + V((.02, .5, -.08)), .09, SV, 'metal')
    for q in fs[:3]: K.tube(WING, [w, w.lerp(q, .5) + V((.1, .1, 0)), q], [.085, .06, .012], SV, 'metal', seg=6)
    for i, (a, b) in enumerate(((fs[0], fs[1]), (fs[1], fs[2]), (fs[2], fs[3]))):
        rows = [[tuple(w.lerp(a.lerp(b, u), t * (1 - .16 * math.sin(math.pi * u) * t)) + V((0, 0, .05 * math.sin(math.pi * u)))) for u in (0, .25, .5, .75, 1)] for t in (0.02, .25, .5, .75, 1)]
        sheet(K, WING, rows, lambda c, n: lerp(rgb('6fa2f0'), rgb('1c357c'), (c.y - h.y + 1.0) * .45), 'leaf', .035)
    sheet(K, WING, [[tuple(w.lerp(fs[3], t).lerp(el.lerp(h, t), u)) for u in (0, .33, .66, 1)] for t in (.02, .33, .66, 1)], lambda c, n: lerp(rgb('6fa2f0'), rgb('1c357c'), (c.y - h.y + 1.0) * .45), 'leaf', .035)
    K.vein(WING, [w, w.lerp(fs[1], .5), fs[1]], .03, 1)
    # 竜の かぶと
    if g:
        for x in (1, -1): K.horn(HEAD, (x * .5, 1.98, .0), (x * .86, 2.72, .72), .16, SV, 'metal', bend=(x * .16, -.04, .12), n=7); K.horn(HEAD, (x * .6, 1.74, .1), (x * 1.0, 2.0, .8), .11, SV, 'metal', bend=(x * .06, -.08, 0)); K.slab(HEAD, [(-.05, .1), (.5, .22), (.44, .02), (.0, -.12)], .12, N, 'metal', T4(x * .1, 2.02, -.62, 0, 0 if x > 0 else 180, 0), bevel=.03)
        K.slab(HEAD, [(-.16, 0), (.16, 0), (.1, .3), (0, .56), (-.1, .3)], .12, SV, 'metal', T4(0, 2.0, -.62, 24), bevel=.03); K.gem(HEAD, (0, 2.12, -.7), (0, .2, -1), .1, .09, 1, neon=True)
    else:
        drop(K, HEAD); f = lambda c, n: lerp(rgb('0e1836'), rgb('2f4a90'), .45 + n.y * .35)
        K.loft(HEAD, [(.86, .32, .34), (1.3, .3, .34, 0, -.02), (1.5, .34, .38, 0, -.04)], f, 'metal'); K.ball(HEAD, (0, 1.66, 0), (.4, .37, .46), f, 'metal'); K.box(HEAD, (0, 1.62, -.56), (.44, .25, .64), f, 'metal', rot=(-6, 0, 0), bevel=.1); K.box(HEAD, (0, 1.4, -.46), (.36, .12, .58), SV, 'metal', rot=(8, 0, 0), bevel=.05)
        K.slab(HEAD, [(-.12, .3), (.12, .3), (.16, -.1), (0, -.4), (-.16, -.1)], .1, SV, 'metal', T4(0, 1.79, -.6, 78), bevel=.03)
        for x in (1, -1):
            K.horn(HEAD, (x * .12, 1.73, -.38), (x * .37, 1.88, -.22), .08, 1, neon=True, n=4); K.box(HEAD, (x * .22, 1.87, -.3), (.34, .1, .3), SV, rot=(0, x * -26, x * 24), bevel=.03); [K.horn(HEAD, (x * (.19 - i * .01), 1.52, -.8 + i * .15), (x * .19, 1.39, -.8 + i * .15), .034, rgb('f2f6ff'), 'metal') for i in range(4)]
            K.horn(HEAD, (x * .24, 1.92, .1), (x * .56, 2.55, .72), .15, SV, 'metal', bend=(x * .2, -.04, .12), n=7); K.horn(HEAD, (x * .36, 1.72, .16), (x * .82, 1.94, .68), .1, SV, 'metal', bend=(x * .06, -.08, 0)); K.horn(HEAD, (x * .32, 1.48, .1), (x * .6, 1.4, .56), .08, SV, 'metal')
        [K.gem(HEAD, (0, 1.96 - i * .15, -.05 + i * .13), (0, 1, .6 + i * .3), .38, .09, MB, 'metal') for i in range(5)]
        TL = [V(q) for q in ((0, -.95, .3), (0, -1.5, .8), (.12, -2.05, 1.3), (.05, -2.3, 1.95), (-.2, -2.1, 2.5))]; K.tube(HIP, TL, [.3, .25, .18, .11, .02], f, 'metal', seg=10); [K.gem(HIP, TL[i].lerp(TL[i + 1], t) + V((0, .14, 0)), (0, 1, .5), .28 - i * .04, .08, SV, 'metal') for i in range(4) for t in (.15, .65)]
    # うろこの よろい
    for i in range(3):
        for j in range(4 - i % 2): x = (j - (3 - i % 2) / 2) * .34; K.slab(CHEST, [(-.17, .16), (.17, .16), (.16, -.08), (0, -.24), (-.16, -.08)], .09, SV if (i + j) % 2 else MB, 'metal', T4(x, .78 - i * .26, -.6 * (1.03 if g else 1) + abs(x) * .14, 8, x * -20), bevel=.025)
    K.gem(CHEST, (0, .42, -.7), (0, 0, -1), .2, .15, 1, neon=True, n=6)
    for i in range(3): y = 1.0 - i * .22; r = (.48 + i * .055) * k; K.loft(UA, [(y + .13, r * .72, r * .74, 1.5 + i * .03, 0), (y, r, r, 1.53 + i * .03, 0), (y - .12, r * 1.05, r * 1.05, 1.55 + i * .03, 0)], SV if i % 2 == 0 else N, 'metal', seg=16, sub=1)
    for i in range(3): K.horn(UA, (1.7, .96, (i - 1) * .28), (2.12, 1.42 - abs(i - 1) * .12, (i - 1) * .4 + .3), .12, SV, 'metal', bend=(.06, .04, 0))


# ============================================================ ギャラクシー：超新星
NOVA = {'1c1c5a': '07070f', '5a2a9a': '2a2566', '4a3aa0': '1a1838', 'c8d2e2': '1f1d30', 'd2dbe8': '1f1d30', 'e8b13a': 'f0bc48', 'f07adc': 'fff2cc', 'b04ab0': 'f0bc48', 'ffd9f4': 'f0bc48', '5ab6ff': '2c2a4a', '2f7ad0': '12111f', 'ffb446': 'ffe08a', 'd9822a': 'd08a24'}


def d_galaxy(K, g):
    k = 1.14 if g else 1
    if g: drop(K, HEAD)   # もとの 小さな 輪は はずす
    # せなかの 超新星（長短の 光の すじ＋金の わく）
    c = V((0, .75, .92 * k)); M = T4(*c, 0, 32, 0); n = 24
    K.slab(CHEST, [((R := ((1.5 if i % 6 == 0 else 1.02 if i % 6 == 3 else .7) if i % 3 == 0 else .42) * k) * math.sin(i * math.tau / n), R * math.cos(i * math.tau / n)) for i in range(n)], .07, 1, 'metal', M, bevel=0, neon=True)
    K.slab(CHEST, [((R := (1.05 if i % 2 == 0 else .52) * k) * math.sin((i + .5) * math.tau / 16), R * math.cos((i + .5) * math.tau / 16)) for i in range(16)], .12, AU, 'metal', M, bevel=.02); K.ring(CHEST, c, .8 * k, .06, AU, rot=(90, 32, 0), seg=34); K.ball(CHEST, c, (.36 * k,) * 3, lambda p, q: lerp(rgb('0a0a16'), rgb('2a2660'), q.y * .5 + .4), 'star', u=18, v=12)
    # 頭を まわる 惑星の 輪
    y = 1.9 if g else 1.82; K.ring(HEAD, (0, y, 0), 1.06 * k, .1, AU, rot=(16, 0, 12), seg=44, ry=1); K.ring(HEAD, (0, y, 0), .88 * k, .035, 1, neon=True, rot=(16, 0, 12), seg=40, rs=5)
    # 肩・むねの 金の ふち
    for i in range(3): y1 = 1.0 - i * .22; r = (.5 + i * .055) * k; K.loft(UA, [(y1 + .13, r * .72, r * .74, 1.5 + i * .03, 0), (y1, r, r, 1.53 + i * .03, 0), (y1 - .12, r * 1.05, r * 1.05, 1.55 + i * .03, 0)], rgb('0e0d1c') if i != 1 else rgb('1c1940'), 'star', seg=20, sub=1); K.ring(UA, (1.55 + i * .03, y1 - .12, 0), r * 1.05, .04, AU, seg=24)
    for i in range(3): K.horn(UA, (1.7, 1.0, (i - 1) * .26), (2.1, 1.62 - abs(i - 1) * .2, (i - 1) * .44), .11, AU, 'metal', bend=(.1, 0, 0))
    for x in (1, -1): K.tube(CHEST, [(x * .06, .05, -.7), (x * .46, .25, -.72), (x * .86, .7, -.56), (x * .6, .95, -.45)], [.05, .06, .05, .03], AU, 'metal', seg=7)
    if not g:
        K.slab(CHEST, [((.34 if i % 2 == 0 else .1) * math.sin(i * math.pi / 4), (.34 if i % 2 == 0 else .1) * math.cos(i * math.pi / 4)) for i in range(8)], .12, 1, 'metal', T4(0, .42, -.68), bevel=0, neon=True)
        L = 2.3; sheet(K, CHEST, [[(u * .8 * (1 + .4 * t), .98 - L * t * (1 - .1 * abs(math.sin(u * 6)) * t), .5 + .75 * t ** 1.3 - .16 * u * u + .06 * math.sin(u * 9) * t) for u in [j / 5 - 1 for j in range(11)]] for t in [i / 10 for i in range(11)]], lambda p, q: lerp(rgb('2c2560'), rgb('08080f'), (p.y + 1.3) * .6), 'star')


def mk(base, deco, table, g):
    def fn(K):
        sl = gear.SL
        if table is EMERALD: gear.SL = rgb('0d7a40')
        with swap(table): base(K)
        gear.SL = sl; deco(K, g)
    return fn


NEW = {'magnet': (magnet, g_magnet, d_magnet, GRAV, 'b45cff'), 'plant': (plant, g_plant, d_plant, MOON, '86ffe6'), 'rock': (rock, g_rock, d_rock, LAVA, 'ff5a1e'), 'ice': (ice, g_ice, d_ice, GLACIER, 'bfeaff'),
       'volt': (volt, g_volt, d_volt, RAIJIN, 'd49cff'), 'slime': (slime, g_slime, d_slime, EMERALD, 'ffe07a'), 'wind': (wind, g_wind, d_wind, DRAGON, '7fd8ff'), 'galaxy': (galaxy, g_galaxy, d_galaxy, NOVA, 'fff3c8')}
EVO2 = {}
for n_, (b_, g_, d_, t_, c_) in NEW.items(): EVO2[n_ + '2'] = (mk(b_, d_, t_, False), c_); EVO2['g_' + n_ + '2'] = (mk(g_, d_, t_, True), c_)
