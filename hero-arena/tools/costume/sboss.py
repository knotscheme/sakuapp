"""ストーリー ステージ7 せんようの ボス 13体。人の アバターに 見えない 形で つくる（右手・右足だけ。左は うらがえし）"""
from chars import *

R_ = math.radians
def T(x, y, z, rx=0, ry=0, rz=0): return Matrix.Translation((x, y, z)) @ Euler((R_(rx), R_(ry), R_(rz))).to_matrix().to_4x4()
def cyl(K, p, c, r, h, col, kind='metal', rot=None, r2=None, seg=16, bevel=.03, **k):
    """円柱（たて）。r2 … 上の 半径"""
    r2 = r if r2 is None else r2; bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=max(.001, r2), depth=h)
    bm.transform(T(*c, *(rot or (0, 0, 0))) @ Matrix.Rotation(-math.pi / 2, 4, 'X')); return K.add(p, bm, col, kind, bevel=bevel, seg=1, **k)
def bolts(K, p, L, r, col): [K.ball(p, c, r, col, 'metal', u=8, v=6) for c in L]


# ============================================================ 門番機バスティオン：石の 城門ゴーレム
def bastion(K):
    A, B, C, D = rgb('9a958a'), rgb('837d72'), rgb('6c665d'), rgb('3a3733'); I, I2 = rgb('34363c'), rgb('5a5e68'); G, W = rgb('b98a34'), rgb('6b4527'); N = rgb('23448c')
    br = lambda p, x, y, z, a, b, d, rot=None, bv=.05: K.box(p, (x, y, z), (a, b, d), (A, B, A, C)[K.rnd.randrange(4)], 'rock', rot=rot, bevel=bv, seg=1)
    def wall(p, x, y, z, w, h, d, nx, ny, bv=.035):   # レンガづみの かべ
        K.box(p, (x, y, z), (w * .96, h * .97, d * .94), D, 'rock', bevel=.02)
        for j in range(ny):
            off = .5 if j % 2 else 0
            for i in range(nx + (1 if off else 0)):
                l, r = max(0, i - off), min(nx, i + 1 - off)
                if r - l > .1: br(p, x - w / 2 + (l + r) / 2 * w / nx, y - h / 2 + (j + .5) * h / ny, z, (r - l) * w / nx * .95, h / ny * .92, d * (1 + K.rnd.random() * .05), None, bv)
    def battle(p, cx, y, cz, r, n, s):   # ギザギザの むね壁
        cyl(K, p, (cx, y - .1, cz), r * 1.06, .16, C, 'rock', seg=20)
        for i in range(n): a = 2 * math.pi * i / n; K.box(p, (cx + math.cos(a) * r * .9, y + s * .5, cz + math.sin(a) * r * .9), (s * .8, s, s * 1.1), A if i % 2 else B, 'rock', rot=(0, -math.degrees(a), 0), bevel=.03)
    # むね＝城門
    wall(CHEST, 0, .22, 0, 2.3, 2.0, 1.3, 5, 6)
    for i in range(9):   # アーチ
        a = math.pi * i / 8; K.box(CHEST, (math.cos(a) * .56, .34 + math.sin(a) * .56, -.68), (.24, .22, .26), A if i % 2 else C, 'rock', rot=(0, 0, math.degrees(a)), bevel=.03)
    for x in (1, -1):
        for y in (.1, -.18, -.46, -.7): K.box(CHEST, (x * .57, y, -.68), (.26, .25, .26), A if int(y * 10) % 2 else B, 'rock', bevel=.03)
    K.box(CHEST, (0, -.1, -.64), (.92, 1.3, .06), 1, bevel=.01, neon=True); K.ball(CHEST, (0, .38, -.64), (.46, .46, .03), 1, neon=True)
    for x in (-.32, -.11, .11, .32): K.box(CHEST, (x, .06, -.74), (.075, 1.62 - abs(x) * .7, .075), I, bevel=.015); K.horn(CHEST, (x, -.72, -.74), (x, -.95, -.74), .055, I2, 'metal')
    for y in (.5, .2, -.1, -.4): K.box(CHEST, (0, y, -.76), (.98, .07, .05), I2, bevel=.012); bolts(K, CHEST, [(x, y, -.79) for x in (-.32, -.11, .11, .32)], .035, G)
    battle(CHEST, 0, 1.28, .02, .62, 10, .22)
    K.box(CHEST, (0, .3, .72), (1.0, 1.5, .1), W, 'wood', bevel=.03); [K.box(CHEST, (0, y, .79), (1.1, .12, .06), I, bevel=.02) for y in (.8, .2, -.3)]
    for x in (1, -1):   # かた＝見はりの 塔
        cyl(K, CHEST, (x * 1.28, .82, 0), .52, .9, B, 'rock', seg=18, r2=.5)
        for j in range(3):
            for i in range(9): a = 2 * math.pi * (i + j * .5) / 9; K.box(CHEST, (x * 1.28 + math.cos(a) * .5, .52 + j * .28, math.sin(a) * .5), (.13, .25, .32), (A, B, C)[(i + j) % 3], 'rock', rot=(0, -math.degrees(a), 0), bevel=.025)
        battle(CHEST, x * 1.28, 1.36, 0, .56, 9, .22); K.box(CHEST, (x * 1.28, .86, -.55), (.11, .34, .06), 1, bevel=.01, neon=True)
        cyl(K, CHEST, (x * 1.28, 1.9, 0), .03, 1.0, I2, seg=6, bevel=0); K.slab(CHEST, [(0, 0), (x * .52, -.1), (x * .38, -.2), (x * .52, -.32), (0, -.4)][::x], .03, N, 'cloth', T(x * 1.29, 2.36, 0), bevel=.005); K.ball(CHEST, (x * 1.28, 2.42, 0), .06, G, 'metal')
    wall(HIP, 0, -.86, 0, 1.6, .56, 1.0, 4, 2); K.box(HIP, (0, -.86, -.54), (.4, .46, .1), I, bevel=.04); K.ball(HIP, (0, -.86, -.6), (.12, .12, .04), G, 'metal')
    # うで＝石の はしら＋鉄の わ、こぶしは 石づち
    for y in (.62, .24): cyl(K, UA, (1.56, y, 0), .37, .34, A if y > .5 else C, 'rock', seg=12)
    cyl(K, UA, (1.56, .43, 0), .4, .1, I, seg=16)
    wall(LA, 1.56, -.34, 0, .84, .98, .84, 2, 3)
    for y in (.06, -.76): K.box(LA, (1.56, y, 0), (.95, .13, .95), I, bevel=.03); bolts(K, LA, [(1.56 + a * .3, y, s * .49) for a in (-1, 0, 1) for s in (1, -1)] + [(1.56 + .49, y, a * .3) for a in (-1, 0, 1)], .045, G)
    wall(HAND, 1.54, -1.26, 0, .98, .74, 1.02, 2, 2, .06); [K.box(HAND, (1.1, -1.42, z), (.24, .34, .2), B, 'rock', bevel=.05) for z in (-.36, -.12, .12, .36)]; K.box(HAND, (1.54, -1.26, 0), (1.05, .13, 1.09), I, bevel=.03)
    wall(UL, .56, -1.42, 0, .84, .9, .9, 2, 3); wall(LL, .56, -2.3, 0, .92, .86, .96, 2, 3); K.box(LL, (.56, -1.9, 0), (1.0, .14, 1.04), I, bevel=.03); wall(FOOT, .56, -2.82, -.12, 1.08, .32, 1.3, 2, 1, .05)
    # かお＝かぶとの ような 小さな やぐら
    wall(HEAD, 0, 1.64, 0, .92, .74, .86, 3, 3); battle(HEAD, 0, 2.1, 0, .5, 8, .2)
    K.box(HEAD, (0, 1.7, -.45), (.72, .2, .1), rgb('121014'), bevel=.02)
    for x in (1, -1): K.box(HEAD, (x * .18, 1.7, -.5), (.2, .075, .05), 1, bevel=.01, rot=(0, 0, x * 10), neon=True); K.box(HEAD, (x * .22, 1.85, -.5), (.42, .11, .16), C, 'rock', rot=(0, 0, x * 13), bevel=.03)
    for x in (-.2, 0, .2): K.box(HEAD, (x, 1.43, -.47), (.06, .22, .06), I, bevel=.01)


# ============================================================ 雷帝テスラ：放電する 発電機ロボ
def tesla(K):
    M, L, D = rgb('46506a'), rgb('7f8ca8'), rgb('1c2030'); Y, Y2 = rgb('e0a81c'), rgb('a87412'); CU, CU2 = rgb('b8622c'), rgb('7d3b18'); W = rgb('d9dde6')
    def coil(p, c, r, h, n, rot=None):
        mt = T(*c, *(rot or (0, 0, 0)))
        cyl(K, p, c, r * .8, h, D, rot=rot, seg=14)
        for i in range(n): q = mt @ V((0, (-.5 + (i + .5) / n) * h, 0)); K.ring(p, q, r * .86, h / n * .46, CU if i % 2 else CU2, rot=rot, seg=16, rs=5)
    def tower(p, x, y, z, s, lean):
        rot = (0, 0, lean); m = T(x, y, z, 0, 0, lean); f = lambda h: tuple(m @ V((0, h * s, 0)))
        cyl(K, p, f(.06), .34 * s, .2 * s, Y, rot=rot); coil(p, f(.42), .22 * s, .52 * s, 5, rot)
        for i in range(3): cyl(K, p, f(.76 + i * .13), (.3 - i * .05) * s, .06 * s, W, rot=rot, seg=16)
        K.ball(p, f(1.26), .2 * s, 1, u=12, v=8, neon=True); K.ring(p, f(1.26), .27 * s, .04 * s, L, rot=rot, seg=16)
    # むね：よこに ねかせた 大きな コイル ＋ 光る 炉
    cyl(K, CHEST, (0, .26, 0), .82, 1.5, M, r2=.98, seg=20, bevel=.08); cyl(K, CHEST, (0, 1.04, 0), .86, .18, Y, seg=20, r2=.7); cyl(K, CHEST, (0, -.56, 0), .72, .16, Y, seg=20)
    for i in range(4): K.ring(CHEST, (0, -.3 + i * .15, 0), .88 + i * .02, .07, CU if i % 2 else CU2, seg=24)
    cyl(K, CHEST, (0, .5, -.82), .44, .3, D, rot=(90, 0, 0), seg=20); K.ring(CHEST, (0, .5, -.98), .42, .07, Y, rot=(90, 0, 0), seg=20); K.ball(CHEST, (0, .5, -.94), (.32, .32, .12), 1, u=16, neon=True)
    for i in range(6): a = math.pi * i / 3; K.box(CHEST, (math.cos(a) * .3, .5 + math.sin(a) * .3, -1.04), (.28, .055, .06), D, rot=(0, 0, math.degrees(a)), bevel=.01)
    for x in (1, -1):
        K.box(CHEST, (x * .66, .62, -.6), (.42, .56, .3), M, rot=(0, x * -34, 0), bevel=.06)
        for j in range(4): K.box(CHEST, (x * .72, .44 + j * .13, -.74), (.32, .05, .06), Y2 if j % 2 else D, rot=(0, x * -34, 0), bevel=.01)
        tower(CHEST, x * .98, .84, .05, 1.12, x * -22); tower(CHEST, x * .42, .92, .5, .84, x * -10)
        K.tube(CHEST, [(x * .5, -.4, .7), (x * 1.0, -.1, .8), (x * 1.0, .5, .66), (x * .7, .8, .5)], .09, D, 'metal', seg=8); K.tube(CHEST, [(x * .3, -.5, -.7), (x * .7, -.3, -.9), (x * .95, .1, -.72)], .06, Y2, 'metal', seg=8)
    cyl(K, HIP, (0, -.78, 0), .46, .4, D, seg=16); K.ring(HIP, (0, -.72, 0), .5, .08, CU, seg=18); K.box(HIP, (0, -1.0, 0), (1.1, .34, .74), M, bevel=.08); K.box(HIP, (0, -1.0, -.4), (.34, .3, .1), Y, bevel=.03)
    # うで：がいしの つながった うで ＋ 3本の 放電づめ
    K.ball(UA, (1.5, .7, 0), .4, M, 'metal'); K.ring(UA, (1.5, .7, 0), .4, .06, Y, rot=(0, 0, 90)); [cyl(K, UA, (1.52, .42 - i * .16, 0), .3 - (i % 2) * .08, .11, W if i % 2 == 0 else D, seg=14) for i in range(4)]
    K.ball(LA, (1.5, .02, 0), .25, D, 'metal'); coil(LA, (1.52, -.38, 0), .4, .62, 5); cyl(K, LA, (1.52, -.72, 0), .44, .14, Y, seg=16); cyl(K, LA, (1.52, -.05, 0), .42, .12, M, seg=16)
    cyl(K, HAND, (1.52, -.94, 0), .36, .3, M, seg=14)
    for i in range(3): a = 2 * math.pi * i / 3 + .5; c, s = math.cos(a), math.sin(a); K.tube(HAND, [(1.52 + c * .26, -1.0, s * .26), (1.52 + c * .58, -1.28, s * .58), (1.52 + c * .5, -1.62, s * .5), (1.52 + c * .2, -1.86, s * .2)], [.12, .13, .1, .03], L, 'metal', seg=6)
    K.ball(HAND, (1.52, -1.4, 0), .19, 1, neon=True)
    cyl(K, UL, (.54, -1.3, 0), .33, .7, D, seg=14); K.box(UL, (.6, -1.28, -.12), (.52, .62, .62), M, bevel=.09); K.ring(UL, (.54, -1.7, 0), .32, .07, CU)
    K.ball(LL, (.54, -1.92, 0), .27, Y, 'metal'); K.box(LL, (.55, -2.38, 0), (.66, .82, .74), M, bevel=.1, taper=.8); [K.box(LL, (.55, -2.2 - i * .16, -.38), (.4, .06, .05), Y2 if i % 2 else D, bevel=.01) for i in range(4)]
    K.box(FOOT, (.56, -2.86, -.14), (.86, .24, 1.24), D, bevel=.06); K.box(FOOT, (.56, -2.78, -.5), (.7, .2, .5), Y, bevel=.06)
    # かお：ガラスの ような 頭に 1つの 目、ひらいしんの 王冠
    cyl(K, HEAD, (0, 1.18, 0), .3, .3, D, seg=14); cyl(K, HEAD, (0, 1.42, 0), .5, .3, M, r2=.56, seg=18, bevel=.05); K.ball(HEAD, (0, 1.6, 0), (.55, .5, .55), D, 'metal', u=20, v=12)
    K.ring(HEAD, (0, 1.64, 0), .54, .07, Y, seg=22); K.ball(HEAD, (0, 1.68, -.46), (.22, .13, .12), 1, u=14, neon=True); K.ring(HEAD, (0, 1.68, -.5), .23, .05, L, rot=(90, 0, 0), seg=18)
    for i in range(7): a = math.pi * (i / 6); x, z = math.cos(a) * .46, -math.sin(a) * .42 + .04; h = .74 if i == 3 else .44 + .1 * (i % 2); K.horn(HEAD, (x, 1.86, z), (x * 1.5, 1.9 + h, z * 1.35), .075, Y, 'metal'); K.ball(HEAD, (x * 1.5, 1.9 + h, z * 1.35), .065, 1, u=8, v=6, neon=True)
    K.box(HEAD, (0, 1.34, -.5), (.44, .16, .1), L, bevel=.03); [K.box(HEAD, ((i - 2) * .08, 1.34, -.56), (.035, .13, .03), D, bevel=.005) for i in range(5)]


# ============================================================ 嵐の怪鳥 テンペスト
def tempest(K):
    A, B, C = rgb('22385c'), rgb('3a5c8c'), rgb('121c34'); S, S2 = rgb('9fc0dc'), rgb('e4eff8'); BK, BK2 = rgb('d99a2a'), rgb('8a5a12')
    f = lambda c, n: lerp(C, B, .45 + n.y * .3 - n.z * .35)
    def fea(p, b, tip, w, col, th=.045):   # 羽 1まい
        b, t = V(b), V(tip); d = t - b; L = d.length; y = d.normalized(); side = y.cross(V((0, 0, 1) if abs(y.z) < .85 else (1, 0, 0))).normalized(); nz = side.cross(y)
        m = Matrix((side, y, nz)).transposed().to_4x4(); m.translation = b
        K.slab(p, [(-.35 * w, 0), (.35 * w, 0), (.55 * w, L * .35), (.5 * w, L * .7), (.12 * w, L), (-.12 * w, L * .97), (-.5 * w, L * .72), (-.55 * w, L * .35)], th, col, 'cloth', m, bevel=.012, seg=1)
        K.tube(p, [b + nz * th * .5, b + d * .5 + nz * th * .55, b + d * .9 + nz * th * .5], [.022, .016, .006], S, seg=4)
    torso(K, f, 'fur', .92, 1.15, fat=.12, tris=1400)
    for j in range(5):   # むねの 羽毛
        for i in range(-2 + j // 3, 3 - j // 3): fea(CHEST, (i * .27 + (.13 if j % 2 else 0), .92 - j * .28, -.62 - .1 * (1 - abs(i) / 3)), (i * .3 + (.13 if j % 2 else 0), .42 - j * .28, -.72 - .06 * (2 - abs(i))), .32, S2 if j < 2 else S if j < 4 else B)
    for i in range(9): a = R_(-160 + i * 40); x, z = math.sin(a) * .5, -math.cos(a) * .44; fea(CHEST, (x, .84, z), (x * 2.0, 1.02 + .1 * (i % 2), z * 1.9), .3, S2 if i % 2 else S)
    for x in (1, -1):
        for i in range(5): fea(CHEST, (x * (.5 + i * .13), .92, .22), (x * (.95 + i * .2), 1.56 - i * .2, .72), .34, (A, B)[i % 2])
        for i in range(4): fea(CHEST, (x * .24 * (i + .4), .6 - i * .12, .5), (x * .3 * (i + .4), -.5 - i * .1, .92), .4, (A, C)[i % 2])
        K.tube(CHEST, [(x * .15, .1, -.95), (x * .38, .26, -.93), (x * .3, .02, -.95), (x * .56, .12, -.86)], [.035, .035, .035, .01], 1, neon=True, seg=5)
    hips(K, f, 'fur', 1.0, tris=420)
    for i in range(-3, 4): fea(HIP, (i * .1, -.92, .36), (i * .34, -2.2 + abs(i) * .12, 1.35 - abs(i) * .06), .36, (B, A, C, S)[abs(i)], .05)
    for i in range(-2, 3): fea(HIP, (i * .2, -.86, -.4), (i * .24, -1.5, -.54), .28, S if i % 2 else B)
    # うで＝つばさ
    arm(K, f, 'fur', 1, .82, tris=420)
    for i in range(5): fea(UA, (1.36 + i * .07, .8 - i * .2, .1), (1.92 + i * .1, .42 - i * .3, .62 + i * .1), .34, (A, B)[i % 2])
    for i in range(6): fea(LA, (1.62, .05 - i * .15, .08), (2.32 - i * .05, -.5 - i * .3, .8 + i * .08), .36, (A, B, S)[i % 3]); fea(LA, (1.66, .02 - i * .14, -.06), (2.05, -.36 - i * .17, .3), .28, (S, S2)[i % 2])
    for j in range(4):
        for i in range(5): a = R_(-100 + i * 50 + j * 25); x, z = math.sin(a), -math.cos(a); y = .86 - j * .24; fea(UA, (1.46 + x * .34, y, z * .36), (1.48 + x * .46, y - .5, z * .5), .3, (A, B, A, S)[j], .04)
    clawhand(K, BK2, 'skin', rgb('1a1a20'), ln=.42, s=.95, tris=600)
    for i in range(4): fea(HAND, (1.56, -.86, .08 + i * .03), (1.98 - i * .22, -2.3 - i * .1, .72 - i * .12), .34, (C, A, B, S)[i])
    K.loft(UL, [(-.8, .22, .22, .47, 0), (-1.0, .46, .52, .5, 0), (-1.4, .42, .46, .52, 0), (-1.8, .24, .24, .5, 0), (-1.96, .16, .16, .5, 0)], f, 'fur'); [fea(UL, (.5 + math.cos(a) * .36, -1.2, math.sin(a) * .4), (.5 + math.cos(a) * .4, -1.86, math.sin(a) * .44), .34, (A, B, S)[i % 3]) for i, a in enumerate([k * 1.05 for k in range(6)])]
    K.loft(LL, [(-1.75, .17, .17, .5, .02), (-2.1, .15, .15, .5, .12), (-2.5, .13, .13, .5, .1), (-2.85, .17, .17, .5, 0)], BK, 'skin', seg=10); [K.ring(LL, (.5, -1.98 - i * .16, .1), .155, .03, BK2, 'skin', seg=10) for i in range(5)]
    for a, l in ((0, .85), (-32, .74), (32, .74), (180, .55)): d = V((math.sin(R_(a)), 0, -math.cos(R_(a)))); b = V((.5, -2.84, 0)); K.tube(FOOT, [b, b + d * l * .5 + V((0, .06, 0)), b + d * l + V((0, -.04, 0))], [.14, .12, .1], BK, 'skin', seg=7); K.horn(FOOT, b + d * l + V((0, -.02, 0)), b + d * (l + .34) + V((0, -.13, 0)), .085, rgb('1a1a20'), 'metal', bend=(0, .06, 0))
    # かお：とさか・大きな くちばし
    K.ball(HEAD, (0, 1.62, .02), (.44, .46, .5), f, 'fur', u=18, v=12); K.loft(HEAD, [(.9, .3, .3), (1.3, .33, .34)], f, 'fur'); K.fuse(HEAD, 700, .035)
    K.loft(HEAD, [(0, .2, .2), (.34, .17, .19, 0, -.02), (.66, .1, .13, 0, -.07), (.92, .02, .03, 0, -.2)], BK, 'skin', seg=12).data.transform(T(0, 1.58, -.4, -96)); K.loft(HEAD, [(0, .16, .08), (.36, .1, .06), (.6, .02, .02)], BK2, 'skin', seg=10).data.transform(T(0, 1.42, -.38, -104))
    for x in (1, -1): K.ball(HEAD, (x * .3, 1.72, -.33), (.07, .085, .1), 1, neon=True); K.box(HEAD, (x * .28, 1.84, -.36), (.26, .08, .24), S2, 'cloth', rot=(0, x * -30, x * 22), bevel=.03); [fea(HEAD, (x * .34, 1.6 + i * .1, .1), (x * (.6 + i * .06), 1.62 + i * .24, .82), .24, (A, S, B)[i]) for i in range(3)]
    for i in range(6): fea(HEAD, (0, 1.95 - i * .06, -.26 + i * .13), (0, 2.75 - i * .16, .1 + i * .24), .26, (S2, B, S, B, A, C)[i])


# ============================================================ 朽ち木の主 ロットウッド
def rotwood(K):
    A, B, C, D = rgb('5a4632'), rgb('7a6248'), rgb('33271c'), rgb('14100c'); MO, MO2 = rgb('5e6b2c'), rgb('3c4a1e'); MU, MU2 = rgb('9a3a4e'), rgb('d8c9a8'); f = lambda c, n: lerp(C, B, .5 + n.y * .25 - n.z * .3)
    def branch(p, pts, r, tw=3, col=f):
        pts = [V(q) for q in pts]; n = len(pts); K.tube(p, pts, [r * (1 - i / (n - .4)) + .012 for i in range(n)], col, 'wood', seg=7)
        for i in range(tw): t = .35 + .55 * i / max(1, tw); k = min(n - 2, int(t * (n - 1))); b = pts[k].lerp(pts[k + 1], t * (n - 1) - k); d = (pts[k + 1] - pts[k]).normalized(); s = d.orthogonal().normalized(); s.rotate(Matrix.Rotation(i * 2.4 + r * 30, 3, d)); K.horn(p, b, b + d * r * 2.6 + s * r * (3.4 - i * .5), r * .42, col, 'wood', bend=s * r * .4, n=4, seg=5)
    def shroom(p, c, s, rot): m = T(*c, *rot); cyl(K, p, c, .06 * s, .2 * s, MU2, 'skin', rot=rot, seg=8, bevel=0); K.ball(p, tuple(m @ V((0, .12 * s, 0))), (.2 * s, .1 * s, .2 * s), MU, 'skin', rot=rot, u=12, v=7); bolts(K, p, [tuple(m @ V((math.cos(a) * .12 * s, .2 * s, math.sin(a) * .12 * s))) for a in (0, 2, 4)], .03 * s, MU2)
    # みき：ねじれた 根が あつまった 体
    K.loft(CHEST, [(-.9, .5, .42), (-.4, .62, .5), (.2, .86, .6), (.7, .92, .58), (1.05, .6, .46)], f, 'wood', seg=20)
    for i in range(14):
        a = 2 * math.pi * i / 14; q = lambda y, r, t: (math.cos(a + t) * r * 1.0, y, math.sin(a + t) * r * .68); K.tube(CHEST, [q(-.98, .56, -.2), q(-.4, .72, 0), q(.2, .94, .18), q(.72, .98, .32), q(1.1, .62, .4)], [.1, .13, .15, .13, .05], (A, B, C)[i % 3], 'wood', seg=6)
    K.ball(CHEST, (0, .18, -.62), (.34, .46, .16), D, 'wood', rot=(0, 0, 8)); K.ring(CHEST, (0, .18, -.68), .4, .1, B, 'wood', rot=(90, 0, 0), seg=14); K.ball(CHEST, (0, .14, -.7), (.17, .23, .1), 1, neon=True); [K.tube(CHEST, [(x * .3, .5, -.76), (x * .1, .2, -.84), (x * .16, -.14, -.78)], [.05, .04, .015], C, 'wood', seg=5) for x in (1, -1, -.2)]
    for x in (1, -1):
        branch(CHEST, [(x * .7, .8, .1), (x * 1.1, 1.3, .3), (x * 1.3, 1.9, .3), (x * 1.75, 2.35, .5)], .2, 5); branch(CHEST, [(x * .5, .9, .3), (x * .7, 1.5, .7), (x * .6, 2.1, 1.0)], .15, 4); branch(CHEST, [(x * .85, .7, -.1), (x * 1.5, 1.05, -.1), (x * 2.0, 1.5, -.3)], .13, 3)
        K.rock(CHEST, (x * .86, .84, 0), (.44, .32, .46), A, 'wood', npts=20); K.ball(CHEST, (x * .8, 1.05, .05), (.36, .14, .4), MO, 'leaf'); K.ball(CHEST, (x * .4, .7, -.56), (.2, .1, .08), MO2, 'leaf'); shroom(CHEST, (x * 1.06, .96, -.3), 1.5, (-30, 0, x * -40)); shroom(CHEST, (x * .82, 1.12, -.3), 1.0, (-20, 0, x * -10))
        K.vein(CHEST, [(x * .2, -.1, -.8), (x * .45, -.3, -.7), (x * .35, -.62, -.6)], .03, 1, lift=.02); K.vein(CHEST, [(x * .3, .4, -.8), (x * .6, .55, -.7), (x * .72, .3, -.6)], .03, 1, lift=.02)
    K.loft(HIP, [(-1.25, .4, .34), (-.95, .66, .46), (-.5, .54, .4)], f, 'wood'); [K.tube(HIP, [(math.cos(a) * .5, -.6, math.sin(a) * .36), (math.cos(a) * .66, -.95, math.sin(a) * .46), (math.cos(a) * .6, -1.5, math.sin(a) * .5)], [.12, .12, .02], (A, B, C)[i % 3], 'wood', seg=6) for i, a in enumerate([k * .7 for k in range(9)])]
    # うで：ふしくれだった えだ、手は 長い ゆび
    tw = lambda p, cx, y0, y1, r, n: [K.tube(p, [(cx + math.cos(2 * math.pi * i / n + t * 1.6) * r * (1 + .25 * math.sin(t * 6 + i)), y0 + (y1 - y0) * t, math.sin(2 * math.pi * i / n + t * 1.6) * r) for t in (0, .25, .5, .75, 1)], [r * .55, r * .72, r * .62, r * .7, r * .45], (A, B, C)[i % 3], 'wood', seg=6) for i in range(n)]
    tw(UA, 1.5, .9, -.2, .22, 5); branch(UA, [(1.66, .4, .1), (2.05, .6, .3), (2.3, 1.0, .4)], .1, 2); tw(LA, 1.52, .16, -.86, .26, 6); branch(LA, [(1.7, -.2, .1), (2.05, -.1, .3), (2.35, .25, .45)], .1, 3); K.ball(LA, (1.6, .0, .05), (.3, .14, .3), MO, 'leaf'); shroom(LA, (1.82, -.5, -.1), 1.1, (0, 0, -70)); K.vein(LA, [(1.4, 0, -.4), (1.6, -.3, -.4), (1.45, -.7, -.4)], .03, 1, lift=.03)
    K.rock(HAND, (1.52, -.98, 0), (.3, .24, .34), A, 'wood', npts=18)
    for z, l in ((-.3, .8), (-.1, 1.0), (.1, .96), (.3, .78)): K.tube(HAND, [(1.55, -1.0, z), (1.72, -1.3, z * 1.5), (1.6, -1.6 * l - .02, z * 1.8), (1.32, -1.95 * l, z * 1.9)], [.11, .09, .08, .012], B if z > 0 else A, 'wood', seg=6)
    K.tube(HAND, [(1.34, -.92, -.22), (1.1, -1.12, -.42), (1.06, -1.5, -.46)], [.11, .09, .012], C, 'wood', seg=6)
    tw(UL, .52, -.85, -1.95, .27, 6); tw(LL, .52, -1.78, -2.85, .27, 6); K.ball(LL, (.52, -1.9, -.2), (.26, .2, .16), MO, 'leaf')
    for i in range(7): a = R_(-150 + i * 50); K.tube(FOOT, [(.52, -2.72, 0), (.52 + math.sin(a) * .4, -2.8, -math.cos(a) * .42), (.52 + math.sin(a) * .72, -2.96, -math.cos(a) * .86)], [.17, .14, .02], (A, B, C)[i % 3], 'wood', seg=6)
    # かお：うろの 目と さけた 口、枯れ枝の つの
    K.loft(HEAD, [(1.0, .34, .32), (1.3, .44, .42), (1.7, .46, .44), (2.0, .36, .36), (2.16, .2, .22)], f, 'wood', seg=18); [K.tube(HEAD, [(math.cos(a) * .4, 1.0, math.sin(a) * .36), (math.cos(a + .2) * .47, 1.5, math.sin(a + .2) * .45), (math.cos(a + .4) * .34, 2.1, math.sin(a + .4) * .34)], [.05, .08, .03], (A, B, C)[i % 3], 'wood', seg=5) for i, a in enumerate([k * .57 + .3 for k in range(11)]) if not -2.35 < ((a + math.pi) % (2 * math.pi) - math.pi) < -.8]
    for x in (1, -1): K.ball(HEAD, (x * .19, 1.72, -.4), (.14, .13, .1), D, 'wood', rot=(0, 0, x * 24)); K.ball(HEAD, (x * .185, 1.71, -.47), (.075, .06, .05), 1, rot=(0, 0, x * 24), neon=True); K.tube(HEAD, [(x * .04, 1.8, -.48), (x * .22, 1.92, -.5), (x * .42, 1.9, -.34)], [.07, .09, .04], B, 'wood', seg=6); branch(HEAD, [(x * .26, 2.0, .02), (x * .55, 2.5, .08), (x * .5, 3.0, .02), (x * .8, 3.4, .1)], .13, 5)
    K.slab(HEAD, [(-.28, .04), (-.14, -.02), (-.05, .05), (.06, -.03), (.16, .04), (.28, .02), (.22, -.12), (.1, -.08), (0, -.18), (-.1, -.09), (-.2, -.14)], .14, D, 'wood', T(0, 1.42, -.42), bevel=.01); K.box(HEAD, (0, 1.38, -.42), (.3, .05, .1), 1, bevel=.01, neon=True); K.horn(HEAD, (0, 1.68, -.42), (0, 1.42, -.72), .09, A, 'wood')
    [K.tube(HEAD, [(x, 1.24, -.4), (x * 1.1, .96, -.5), (x * .8, .7 + abs(x), -.46)], [.05, .04, .01], MO if i % 2 else MO2, 'leaf', seg=5) for i, x in enumerate((-.24, -.12, 0, .12, .24))]


# ============================================================ スクラップ・キング：廃材の 巨人（両手に じしゃく）
def scrapking(K):
    R1, R2, R3 = rgb('8a4a26'), rgb('b0642e'), rgb('5c3520'); ST, ST2, D = rgb('78808a'), rgb('a8b0b8'), rgb('25272c'); Y, RD, BL, GR = rgb('d8a01e'), rgb('b02a24'), rgb('2f5f8c'), rgb('4a7a4a'); cs = [R1, R2, ST, R3, BL, ST2, GR, Y]; rn = K.rnd
    def plate(p, c, s, rot, col): K.box(p, c, s, col, rot=rot, bevel=.03, seg=1); m = T(*c, *rot); bolts(K, p, [tuple(m @ V((a * s[0] * .4, b * s[1] * .38, -s[2] * .55))) for a in (1, -1) for b in (1, -1)], .035, ST2)
    def gear(p, c, r, th, col, rot, n=10): cyl(K, p, c, r * .82, th, col, rot=rot, seg=16); m = T(*c, *rot); [K.box(p, tuple(m @ V((math.cos(a) * r * .9, 0, math.sin(a) * r * .9))), (r * .26, th * .95, r * .26), col, rot=[math.degrees(q) for q in (m @ Matrix.Rotation(-a, 4, 'Y')).to_euler()], bevel=.015, seg=1) for a in [2 * math.pi * i / n for i in range(n)]]; cyl(K, p, c, r * .34, th * 1.25, D, rot=rot, seg=12)
    def tire(p, c, r, w, rot): K.ring(p, c, r, w, rgb('17181b'), 'cloth', rot=rot, seg=20, rs=8, ry=1.25); cyl(K, p, c, r * .66, w * 1.5, ST, rot=rot, seg=14)
    # むね：スクラップの かたまり＋あかく もえる ろ
    K.loft(CHEST, [(-.9, .55, .46), (-.4, .82, .62), (.3, 1.02, .7), (.85, .98, .62), (1.1, .6, .48)], D, 'metal')
    for i, (x, y, z, a, b, rx, ry, rz) in enumerate([(-.62, .62, -.66, .74, .6, 6, 12, 8), (.64, .68, -.64, .7, .56, 4, -14, -10), (-.72, .02, -.56, .5, .62, -6, 24, -6), (.74, .06, -.56, .5, .66, -8, -26, 8), (-.3, -.55, -.6, .5, .42, -14, 8, 5), (.32, -.56, -.6, .48, .4, -14, -8, -9), (0, .98, -.52, .9, .3, 20, 0, 3), (.5, .5, .66, .7, .7, 0, 196, 6), (-.45, .3, .68, .74, .8, 0, 170, -7), (.1, -.5, .58, .8, .5, 10, 180, 4), (1.0, .4, 0, .8, .7, 0, -88, 4), (-1.0, .4, 0, .8, .7, 0, 88, -6)]): plate(CHEST, (x, y, z), (a, b, .12), (rx, ry, rz), cs[i % 8])
    cyl(K, CHEST, (0, .16, -.72), .36, .26, ST, rot=(90, 0, 0), seg=18); K.ball(CHEST, (0, .16, -.8), (.28, .28, .1), 1, neon=True); [K.box(CHEST, (0, .16 + i * .12, -.88), (.56, .045, .05), D, bevel=.01) for i in (-1, 0, 1)]
    tire(CHEST, (1.02, 1.0, .06), .42, .17, (0, 0, -34)); gear(CHEST, (-1.02, 1.02, 0), .5, .2, R2, (0, 0, 28)); gear(CHEST, (-.5, .86, .62), .4, .16, Y, (80, 0, 10)); K.box(CHEST, (.55, 1.12, .5), (.6, .5, .5), RD, rot=(10, 20, 12), bevel=.05)   # くるまの かけら
    for x, h in ((-.2, 1.0), (.12, .8), (.34, 1.12)): cyl(K, CHEST, (x, 1.1 + h / 2, .62), .1, h, ST if x < .2 else R1, rot=(12, 0, x * -20), seg=10); cyl(K, CHEST, (x - x * .1, 1.14 + h, .74), .13, .1, D, rot=(12, 0, x * -20), seg=10)
    K.tube(CHEST, [(.3, -.7, -.6), (.8, -.4, -.7), (.95, .2, -.66), (.7, .5, -.72)], .055, Y, 'cloth', seg=6); K.tube(CHEST, [(-.2, -.7, -.62), (-.6, -.6, -.7), (-.92, -.1, -.62)], .05, RD, 'cloth', seg=6)
    cyl(K, HIP, (0, -.86, 0), .5, .5, D, seg=14); plate(HIP, (0, -.92, -.46), (.66, .5, .12), (-6, 0, 3), Y); plate(HIP, (.5, -.96, 0), (.7, .5, .12), (0, -90, 6), R1); plate(HIP, (-.5, -.96, 0), (.7, .5, .12), (0, 90, -5), BL); [K.ring(HIP, (-.4 + i * .14, -1.12 - .1 * math.sin(i * .5), -.55), .08, .025, ST2, rot=(90 if i % 2 else 0, 0, 90), seg=10, rs=5) for i in range(7)]
    # うで：クレーンの アーム
    K.box(UA, (1.5, .34, 0), (.36, .96, .36), D, bevel=.03); plate(UA, (1.7, .42, 0), (.6, .9, .1), (0, -90, 4), R2); gear(UA, (1.56, .7, 0), .4, .56, ST, (90, 0, 0)); K.tube(UA, [(1.3, .8, -.24), (1.36, .3, -.36), (1.44, -.12, -.24)], .06, ST2, 'metal')
    cyl(K, LA, (1.5, .02, 0), .28, .7, Y, rot=(90, 0, 0), seg=14); K.box(LA, (1.53, -.38, 0), (.56, .76, .58), R1, bevel=.05); plate(LA, (1.84, -.36, 0), (.6, .66, .1), (0, -90, -4), ST); plate(LA, (1.53, -.36, -.33), (.5, .6, .1), (0, 0, 5), GR); K.tube(LA, [(1.3, .0, .3), (1.2, -.4, .42), (1.4, -.76, .3)], .05, RD, 'cloth')
    # 手＝大きな U字じしゃく
    cyl(K, HAND, (1.53, -.9, 0), .36, .24, D, seg=14); K.tube(HAND, [(1.53, -1.66, -.5), (1.53, -1.3, -.54), (1.53, -1.06, -.36), (1.53, -.98, 0), (1.53, -1.06, .36), (1.53, -1.3, .54), (1.53, -1.66, .5)], .23, RD, 'metal', seg=8)
    for z in (-.5, .5): K.box(HAND, (1.53, -1.8, z), (.46, .32, .44), ST2, bevel=.04); K.box(HAND, (1.53, -1.98, z), (.32, .06, .3), 1, bevel=.01, neon=True)
    K.box(UL, (.54, -1.36, 0), (.46, .9, .5), D, bevel=.04); plate(UL, (.54, -1.3, -.32), (.56, .7, .1), (3, 0, -4), BL); plate(UL, (.86, -1.34, 0), (.56, .74, .1), (0, -90, 3), R2); gear(LL, (.54, -1.92, 0), .32, .5, Y, (0, 0, 90)); K.box(LL, (.55, -2.34, 0), (.54, .84, .6), R3, bevel=.05); plate(LL, (.55, -2.32, -.36), (.6, .7, .1), (-4, 0, 3), ST); tire(LL, (.92, -2.44, 0), .27, .11, (0, 0, 90))
    K.box(FOOT, (.56, -2.84, -.14), (.9, .28, 1.3), ST, bevel=.06); K.box(FOOT, (.56, -2.76, -.6), (.94, .2, .36), Y, bevel=.04); [K.box(FOOT, (.56 + i * .24, -2.76, -.785), (.1, .21, .02), D, rot=(0, 0, 25), bevel=.002, seg=1) for i in (-1, 0, 1)]
    # かお：バケツの 頭＋王冠
    cyl(K, HEAD, (0, 1.2, 0), .26, .4, D, seg=12); cyl(K, HEAD, (0, 1.62, 0), .46, .8, R2, r2=.52, seg=18, bevel=.05); K.box(HEAD, (0, 1.36, -.32), (.72, .28, .4), ST, rot=(-6, 0, 0), bevel=.04)
    for i in range(6): K.box(HEAD, ((i - 2.5) * .11, 1.5, -.52), (.09, .13, .07), ST2, bevel=.01, seg=1); K.box(HEAD, ((i - 2.5) * .11, 1.38, -.53), (.09, .11, .07), Y if i == 4 else ST2, bevel=.01, seg=1)
    cyl(K, HEAD, (-.2, 1.76, -.47), .16, .14, D, rot=(90, 0, 0), seg=14); K.ball(HEAD, (-.2, 1.76, -.53), (.115, .115, .06), 1, neon=True); cyl(K, HEAD, (.21, 1.74, -.47), .12, .14, D, rot=(90, 0, 0), seg=12); K.ball(HEAD, (.21, 1.74, -.53), (.08, .08, .05), 1, neon=True); K.box(HEAD, (0, 1.92, -.5), (.86, .1, .14), R3, rot=(0, 0, -7), bevel=.03)
    cyl(K, HEAD, (0, 2.08, 0), .53, .16, Y, seg=18)
    for i in range(9): a = 2 * math.pi * i / 9 - math.pi / 2; x, z = math.cos(a) * .5, math.sin(a) * .5; K.box(HEAD, (x, 2.28, z), (.24, .42 + .12 * (i % 2 == 0), .07), Y if i % 3 else ST2, rot=(0, 90 - math.degrees(a), 0), taper=.25, bevel=.015, seg=1)


# ============================================================ 溶鉱炉メルトダウン
def meltdown(K):
    I, I2, I3, D = rgb('4a4644'), rgb('6e6864'), rgb('2e2a2a'), rgb('151212'); H, H2 = rgb('d0531a'), rgb('8c2c10'); BR = rgb('a8743a')
    band = lambda p, c, r, h=.1, rot=None: (cyl(K, p, c, r, h, I2, rot=rot, seg=22), bolts(K, p, [tuple(T(*c, *(rot or (0, 0, 0))) @ V((math.cos(a) * r, 0, math.sin(a) * r))) for a in [2 * math.pi * i / 12 for i in range(12)]], .042, BR))
    # 体＝まるい 炉
    K.loft(CHEST, [(-.96, .56, .5), (-.7, .9, .82), (-.1, 1.12, 1.02), (.5, 1.06, .96), (.95, .8, .72), (1.16, .56, .52)], lambda c, n: lerp(H2, I, .55 + c.y * .7), 'metal', seg=24)
    for y, r in ((-.62, .96), (.5, 1.09), (.98, .82)): band(CHEST, (0, y, 0), r * .97)
    K.ring(CHEST, (0, -.02, -.94), .56, .12, I2, rot=(90, 0, 0), seg=22); K.ball(CHEST, (0, -.02, -.9), (.52, .52, .16), 1, u=18, neon=True)
    for i in (-2, -1, 0, 1, 2): K.box(CHEST, (i * .19, -.02, -1.1), (.06, 1.02 - abs(i) * .2, .06), D, bevel=.012, seg=1)
    K.box(CHEST, (0, .16, -1.11), (1.0, .06, .05), D, bevel=.012, seg=1); K.box(CHEST, (0, -.2, -1.11), (1.0, .06, .05), D, bevel=.012, seg=1); bolts(K, CHEST, [(math.cos(a) * .56, -.02 + math.sin(a) * .56, -1.05) for a in [math.pi / 4 * i for i in range(8)]], .055, BR)
    for x in (1, -1):   # えんとつ・とけた 鉄の すじ
        for (a, z, h, r) in ((.62, .5, 1.5, .2), (1.02, .24, 1.05, .17)): K.tube(CHEST, [(x * a, .5, z), (x * (a + .1), 1.1, z + .06), (x * (a + .12), .9 + h, z + .08)], [r, r * .9, r], I3, 'metal', seg=12); cyl(K, CHEST, (x * (a + .12), .88 + h, z + .08), r * 1.25, .16, I2, seg=14); cyl(K, CHEST, (x * (a + .12), .97 + h, z + .08), r * .85, .05, 1, bevel=0, seg=14, neon=True); K.ring(CHEST, (x * (a + .11), 1.3, z + .07), r * 1.02, .04, BR, seg=14)
        K.vein(CHEST, [(x * .62, .2, -.9), (x * .86, .36, -.6), (x * .8, .76, -.5)], .05, 1, lift=.01); K.vein(CHEST, [(x * .55, -.34, -.9), (x * .84, -.46, -.6), (x * 1.06, -.2, -.1)], .05, 1, lift=.01); K.ball(CHEST, (x * 1.12, .76, 0), (.4, .34, .42), I2, 'metal'); K.ring(CHEST, (x * 1.16, .74, 0), .36, .06, BR, rot=(0, 0, 90), seg=16)
    cyl(K, HIP, (0, -.94, 0), .62, .46, I3, seg=18); band(HIP, (0, -.8, 0), .64); [K.vein(HIP, [(x, -.8, -.7), (x * 1.3, -1.0, -.7), (x, -1.16, -.6)], .04, 1, lift=.01) for x in (-.3, .3)]
    # うで：くみあわせた 鉄の つつ、手は とけた 鉄の バケツ・ハンマー
    cyl(K, UA, (1.54, .36, 0), .32, .96, I3, seg=14); band(UA, (1.54, .28, 0), .35); K.ball(LA, (1.54, .02, 0), .34, BR, 'metal'); K.loft(LA, [(.02, .3, .3, 1.54, 0), (-.3, .44, .44, 1.55, 0), (-.84, .52, .52, 1.56, 0)], I, 'metal', seg=16); band(LA, (1.56, -.72, 0), .52); [K.vein(LA, [(1.55 + math.cos(a) * .6, -.12, math.sin(a) * .6), (1.55 + math.cos(a + .3) * .6, -.4, math.sin(a + .3) * .6), (1.55 + math.cos(a) * .6, -.64, math.sin(a) * .6)], .045, 1, lift=.01) for a in (-1.6, .2, 1.8)]
    K.ball(HAND, (1.55, -1.2, 0), (.5, .42, .54), lambda c, n: lerp(H, I3, .5 - c.y - 1.2 if False else (.4 + n.y * .6)), 'metal', u=18, v=12); [K.box(HAND, (1.42, -1.46, z), (.62, .3, .22), I3, bevel=.07) for z in (-.36, -.12, .12, .36)]; [K.box(HAND, (1.42, -1.44, z), (.56, .22, .05), 1, bevel=.01, seg=1, neon=True) for z in (-.24, 0, .24)]; K.box(HAND, (1.12, -1.14, -.42), (.3, .42, .24), I3, rot=(0, 0, -16), bevel=.07)
    cyl(K, UL, (.56, -1.36, 0), .4, .86, I3, seg=16, r2=.46); band(UL, (.56, -1.3, 0), .45); K.ball(LL, (.56, -1.9, -.05), .34, BR, 'metal'); cyl(K, LL, (.56, -2.36, 0), .52, .84, I, seg=16, r2=.38); band(LL, (.56, -2.62, 0), .52); [K.vein(LL, [(.56 + math.cos(a) * .6, -2.02, math.sin(a) * .6), (.56 + math.cos(a + .25) * .6, -2.28, math.sin(a + .25) * .6), (.56 + math.cos(a) * .6, -2.5, math.sin(a) * .6)], .045, 1, lift=.01) for a in (-1.8, 0, 1.6)]
    K.box(FOOT, (.58, -2.84, -.16), (1.06, .3, 1.36), I3, bevel=.1); K.box(FOOT, (.58, -2.9, -.16), (1.1, .1, 1.4), 1, bevel=.02, seg=1, neon=True)
    # かお：あなの あいた 鉄かめん、頭の うえから とけた 鉄
    K.loft(HEAD, [(1.02, .4, .4), (1.24, .5, .5), (1.66, .52, .52), (2.02, .42, .44), (2.14, .36, .38)], I, 'metal', seg=20); cyl(K, HEAD, (0, 2.16, 0), .42, .14, I2, seg=20); cyl(K, HEAD, (0, 2.24, 0), .33, .05, 1, bevel=0, seg=18, neon=True)
    for x in (1, -1): K.slab(HEAD, [(x * .06, -.04), (x * .32, .1), (x * .3, -.08), (x * .1, -.12)][::x], .1, 1, 'metal', T(0, 1.72, -.52), bevel=.005, neon=True); K.box(HEAD, (x * .22, 1.9, -.46), (.42, .12, .2), I2, rot=(0, 0, x * 22), bevel=.03); K.horn(HEAD, (x * .42, 1.84, .05), (x * .82, 2.44, -.04), .17, I3, 'metal', bend=(x * .16, -.08, 0)); K.tube(HEAD, [(x * .24, 2.24, -.3), (x * .32, 2.08, -.48), (x * .36, 1.8, -.46)], [.07, .06, .02], 1, neon=True, seg=6)
    for i in range(5): K.slab(HEAD, [(-.05, 0), (.05, 0), (.035, -.24 + abs(i - 2) * .04), (-.035, -.24 + abs(i - 2) * .04)], .08, 1, 'metal', T((i - 2) * .125, 1.48, -.5), bevel=.004, neon=True)
    K.box(HEAD, (0, 1.22, -.4), (.66, .16, .26), I2, bevel=.05)


# ============================================================ ラピッド・ゼロ：機械の チーター
def rapidzero(K):
    Y, Y2, W, D, D2 = rgb('d69a1c'), rgb('a86f10'), rgb('e6e2d4'), rgb('191a20'), rgb('3a3e4a'); ST = rgb('8a929e'); rn = K.rnd
    def spots(p, L, r=.075): b = K.surf(p); [(lambda h, q: K.ball(p, tuple(h[0]), (q, q * .85, .014), D, 'cloth', rot=[math.degrees(a) for a in V((0, 0, 1)).rotation_difference(h[1]).to_euler()], u=9, v=5))(b.find_nearest(V(c)), r * (1.1 + rn.random() * .7)) for c in L]
    # ほそながい 体
    K.loft(CHEST, [(-.88, .36, .36), (-.6, .42, .42), (-.1, .6, .6, 0, -.06), (.4, .8, .7, 0, -.1), (.8, .7, .56), (1.06, .34, .4)], lambda c, n: lerp(Y, Y2, .5 - n.y * .5), 'metal', seg=18)
    K.slab(CHEST, [(-.34, .82), (.34, .82), (.44, .3), (.2, -.5), (0, -.66), (-.2, -.5), (-.44, .3)], .14, W, 'metal', T(0, 0, -.76, 4), bevel=.05)
    for y, w in ((.12, .5), (-.1, .42), (-.32, .32)): K.box(CHEST, (0, y, -.86 - y * .05), (w, .05, .06), D2, bevel=.012, seg=1)
    K.ball(CHEST, (0, .46, -.86), (.17, .17, .08), 1, neon=True); K.ring(CHEST, (0, .46, -.88), .19, .045, D, rot=(90, 0, 0), seg=16)
    for x in (1, -1):
        cyl(K, CHEST, (x * .42, .5, .82), .25, .95, D2, rot=(14, 0, x * 6), seg=16); cyl(K, CHEST, (x * .47, 0.02, .7), .3, .16, ST, rot=(14, 0, x * 6), seg=16); cyl(K, CHEST, (x * .47, -.06, .68), .22, .08, 1, rot=(14, 0, x * 6), seg=14, bevel=0, neon=True); K.horn(CHEST, (x * .36, .94, .94), (x * .3, 1.3, 1.02), .22, Y, 'metal')
        K.slab(CHEST, [(0, 0), (x * .3, .16), (x * .95, .74), (x * .5, .08), (x * .1, -.24)][::x], .06, D, 'metal', T(x * .5, .7, .72, 0, x * -30), bevel=.02); K.rock(CHEST, (x * .86, .72, 0), (.34, .3, .4), Y, 'metal', npts=18)
    spots(CHEST, [(x * a, y, z) for x in (1, -1) for a, y, z in ((.9, .2, -.1), (.8, -.1, .2), (.8, .3, .35), (.6, -.3, -.3), (.6, -.4, .2), (.75, .1, -.45), (.5, .9, .3), (.3, -.1, .6), (.9, .85, -.2), (1, .75, .15))])
    K.loft(HIP, [(-1.22, .3, .32), (-1.0, .56, .5), (-.7, .5, .46), (-.46, .36, .36)], Y, 'metal'); K.box(HIP, (0, -.86, -.46), (.4, .4, .1), W, bevel=.05); spots(HIP, [(x * .6, y, z) for x in (1, -1) for y, z in ((-.9, 0), (-.8, .3), (-1.05, -.3))])
    P = [V((0, -.9, .4)), V((0, -1.2, .9)), V((.1, -1.2, 1.4)), V((.2, -.8, 1.8)), V((.16, -.3, 1.95)), V((.05, .05, 1.8))]   # しっぽ
    for i in range(20): t = i / 20 * 5; k = int(t); c = P[k].lerp(P[min(5, k + 1)], t - k); K.ball(HIP, c, .125 - i * .0025, (D if i % 4 == 3 or i > 17 else Y), 'metal', u=9, v=6)
    # うで（つめの ある 前足）
    K.loft(UA, [(.95, .2, .2, 1.4, 0), (.6, .34, .36, 1.46, 0), (.1, .24, .26, 1.5, 0), (-.18, .18, .18, 1.5, 0)], Y, 'metal'); spots(UA, [(1.9, .6, 0), (1.8, .3, -.2), (1.8, .3, .2), (1.5, .5, -.5), (1.5, .4, .5)]); K.ball(LA, (1.5, .02, 0), .21, D2, 'metal'); K.loft(LA, [(.0, .18, .18, 1.5, 0), (-.25, .3, .32, 1.5, 0), (-.8, .22, .24, 1.5, 0)], Y, 'metal'); K.box(LA, (1.5, -.36, -.3), (.3, .6, .1), W, bevel=.04); K.slab(LA, [(0, 0), (.42, .5), (.1, -.42)], .06, D, 'metal', T(1.68, -.2, .1, 0, -40), bevel=.015); spots(LA, [(1.9, -.4, 0), (1.8, -.2, .3), (1.7, -.6, .3)], .06)
    clawhand(K, D2, 'metal', ST, ln=.46, s=.95, tris=700)
    # うしろ足（ネコの 足の まがり＋ジェットの ホイール）
    K.loft(UL, [(-.8, .26, .3, .48, 0), (-1.1, .42, .52, .52, 0), (-1.5, .34, .42, .52, -.08), (-1.92, .2, .22, .5, -.12)], Y, 'metal'); spots(UL, [(1.1, y, z) for y, z in ((-1.1, 0), (-1.3, -.3), (-1.3, .3), (-1.6, 0), (-1.55, -.4), (-1.0, .4))])
    K.ball(LL, (.5, -1.9, -.1), .23, D2, 'metal'); K.tube(LL, [(.5, -1.86, -.1), (.5, -2.2, .12), (.5, -2.42, .24)], [.2, .19, .15], Y, 'metal', seg=10); K.tube(LL, [(.5, -2.38, .26), (.5, -2.6, .12), (.5, -2.84, -.04)], [.16, .14, .15], D2, 'metal', seg=10); K.slab(LL, [(0, .2), (.5, .5), (.14, -.2)], .06, D, 'metal', T(.5, -2.3, .26, 0, -90), bevel=.015)
    K.box(FOOT, (.5, -2.84, -.2), (.5, .24, .84), Y, bevel=.09); [K.horn(FOOT, (.5 + i * .16, -2.84, -.58), (.5 + i * .18, -2.95, -.86), .075, ST, 'metal', bend=(0, .05, 0)) for i in (-1, 0, 1)]; K.box(FOOT, (.5, -2.97, -.16), (.36, .05, .66), 1, bevel=.01, seg=1, neon=True)
    # かお：チーター（なみだもよう）
    K.ball(HEAD, (0, 1.64, .02), (.42, .4, .48), Y, 'metal', u=18, v=12); K.loft(HEAD, [(.92, .24, .26), (1.35, .27, .3)], D2, 'metal'); K.box(HEAD, (0, 1.5, -.5), (.42, .3, .46), W, taper=.8, bevel=.1); K.box(HEAD, (0, 1.63, -.72), (.2, .12, .12), D, bevel=.04); K.box(HEAD, (0, 1.33, -.44), (.34, .1, .42), D2, bevel=.04)
    for x in (1, -1):
        K.horn(HEAD, (x * .08, 1.72, -.44), (x * .34, 1.84, -.32), .075, 1, neon=True, n=4, bend=(0, .02, -.04)); K.tube(HEAD, [(x * .1, 1.7, -.5), (x * .2, 1.56, -.62), (x * .24, 1.38, -.6)], [.04, .04, .025], D, 'metal'); K.ball(HEAD, (x * .33, 2.0, .06), (.17, .2, .09), Y2, 'metal', rot=(0, 0, x * -24)); K.ball(HEAD, (x * .33, 2.0, .0), (.1, .13, .07), D, 'metal', rot=(0, 0, x * -24)); [K.horn(HEAD, (x * .1, 1.42, -.72 + i * .1), (x * .1, 1.3, -.73 + i * .1), .03, W, 'metal') for i in range(2)]
        K.slab(HEAD, [(0, .1), (x * .16, .16), (x * .74, .3), (x * .2, -.04)][::x], .05, D, 'metal', T(x * .3, 1.68, .24, 0, x * -62), bevel=.012)
    K.slab(HEAD, [(-.1, 0), (.8, .3), (.5, .02), (.1, -.2)], .07, D, 'metal', T(0, 2.0, .06, 0, -90), bevel=.015); spots(HEAD, [(x * a, y, z) for x in (1, -1) for a, y, z in ((.5, 1.75, .2), (.45, 1.5, .1), (.14, 2.1, -.2), (.2, 2.0, .4), (.4, 1.9, .3))], .055)


# ============================================================ 雷雲クラゲ ミストラル
def mistral(K):
    P1, P2, P3 = rgb('5a6fb8'), rgb('9ab4ec'), rgb('2e3568'); CL, CL2 = rgb('6a7390'), rgb('aab4cc'); PK = rgb('b684e0'); f = lambda c, n: lerp(P3, P2, .45 + n.y * .5); rn = K.rnd
    def ten(p, pts, r, col=f, neon=False):
        q = [V(a) for a in pts]; pts = []
        for i in range(len(q) - 1):
            a, b, c, d = q[max(0, i - 1)], q[i], q[i + 1], q[min(len(q) - 1, i + 2)]
            pts += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for t in (0, .25, .5, .75)]
        pts.append(q[-1]); K.tube(p, pts, [r * (1 - .92 * i / (len(pts) - 1)) for i in range(len(pts))], col, 'goo', seg=6, neon=neon)
    def cloud(p, L, col): [K.ball(p, c, (r, r * .82, r), col if i % 3 else CL2, 'cloth', u=12, v=8) for i, (c, r) in enumerate(L)]
    # かさ＝頭（大きな ドーム）
    K.loft(HEAD, [(1.18, 1.1, 1.0), (1.26, 1.3, 1.2), (1.5, 1.28, 1.18), (1.95, 1.06, .98), (2.34, .66, .62), (2.54, .2, .2)], f, 'goo', seg=28)
    for i in range(16): a = 2 * math.pi * i / 16; K.ball(HEAD, (math.cos(a) * 1.22, 1.22, math.sin(a) * 1.12), (.2, .13, .2), P2 if i % 2 else PK, 'goo', u=9, v=6)
    for i in range(8): a = 2 * math.pi * (i + .5) / 8; K.vein(HEAD, [(math.cos(a) * 1.3, 1.42, math.sin(a) * 1.2), (math.cos(a + .1) * 1.0, 1.95, math.sin(a + .1) * .95), (math.cos(a) * .45, 2.5, math.sin(a) * .42)], .04, 1, lift=.015)
    for i in range(9): a = R_(-150 + i * 37); K.ball(HEAD, (math.sin(a) * .84, 2.0 + .2 * math.cos(i * 2.1), -math.cos(a) * .76), (.14, .1, .14), PK, 'goo', u=9, v=6)
    for x in (1, -1): K.ball(HEAD, (x * .42, 1.52, -1.02), (.22, .16, .16), P3, 'goo', rot=(0, x * -20, x * 18)); K.ball(HEAD, (x * .42, 1.52, -1.13), (.15, .09, .1), 1, rot=(0, x * -20, x * 18), neon=True)
    K.loft(HEAD, [(.95, .4, .36), (1.24, .7, .64)], P3, 'goo')
    # 体＝雷雲と 中で ひかる コア
    K.loft(CHEST, [(-.9, .3, .3), (-.4, .52, .46), (.3, .72, .62), (.8, .62, .54), (1.1, .42, .4)], f, 'goo', seg=20); K.ball(CHEST, (0, .24, -.52), (.3, .34, .2), 1, neon=True)
    cloud(CHEST, [((math.cos(a) * .92, .74 + .1 * math.sin(i * 2), math.sin(a) * .74), .34 + .07 * math.sin(i * 1.7)) for i, a in enumerate([2 * math.pi * k / 11 for k in range(11)])], CL); cloud(CHEST, [((x * 1.12, .62, .05), .4) for x in (1, -1)], CL2)
    for x in (1, -1): K.tube(CHEST, [(x * .72, .62, -.86), (x * .56, .36, -.8), (x * .74, .3, -.82), (x * .52, -.08, -.66)], [.06, .06, .05, .012], 1, neon=True, seg=5); [ten(CHEST, [(x * (.3 + i * .12), .5, .5), (x * (.6 + i * .2), 0, .9 + i * .1), (x * (.5 + i * .3), -.6, 1.0), (x * (.8 + i * .3), -1.2, 1.2 - i * .1), (x * (.6 + i * .35), -1.7, 1.1)], .13, PK if i % 2 else f) for i in range(3)]
    cloud(HIP, [((math.cos(a) * .5, -.8 + .06 * math.sin(i * 3), math.sin(a) * .42), .3) for i, a in enumerate([2 * math.pi * k / 8 for k in range(8)])], CL)
    for i in range(7): a = 2 * math.pi * i / 7; c, s = math.cos(a), math.sin(a); ten(HIP, [(c * .3, -.9, s * .26), (c * .5, -1.4, s * .44), (c * .34, -1.9, s * .3), (c * .55, -2.35, s * .5), (c * .4, -2.8, s * .4)], .14, (f, PK, P2)[i % 3])
    # うで：ふとい しょくしゅ（先が ひかる）
    K.loft(UA, [(.9, .2, .2, 1.4, 0), (.6, .32, .32, 1.44, 0), (.1, .26, .26, 1.52, 0), (-.2, .23, .23, 1.52, 0)], f, 'goo'); K.loft(LA, [(.15, .23, .23, 1.52, 0), (-.2, .28, .28, 1.52, 0), (-.8, .24, .24, 1.52, 0)], f, 'goo'); [K.ball(LA, (1.38, -.05 - i * .2, -.2), (.07, .07, .05), PK, 'goo', u=8, v=5) for i in range(4)]; [K.ring(LA, (1.52, -.12 - i * .26, 0), .27, .03, 1, seg=14, rs=5, neon=True) for i in range(3)]
    K.ball(HAND, (1.52, -.96, 0), (.32, .3, .34), P2, 'goo'); [ten(HAND, [(1.52, -1.0, 0), (1.52 + math.cos(a) * .4, -1.3, math.sin(a) * .42), (1.52 + math.cos(a) * .36, -1.7, math.sin(a) * .4), (1.52 + math.cos(a + .5) * .5, -2.0, math.sin(a + .5) * .5)], .13, (P2, PK)[i % 2]) for i, a in enumerate([k * 1.257 for k in range(5)])]; K.ball(HAND, (1.52, -1.3, 0), .16, 1, neon=True)
    # 足：しょくしゅ
    [ten(UL, [(.46, -.9, 0), (.46 + math.cos(a) * .22, -1.4, math.sin(a) * .24), (.48 + math.cos(a + .9) * .18, -2.0, math.sin(a + .9) * .2)], .2, (f, P2, PK)[i]) for i, a in enumerate((0, 2.1, 4.2))]; [ten(LL, [(.48, -1.75, 0), (.48 + math.cos(a) * .2, -2.2, math.sin(a) * .24), (.5 + math.cos(a + .8) * .24, -2.7, math.sin(a + .8) * .3)], .19, (PK, f, P2)[i]) for i, a in enumerate((.6, 2.7, 4.8))]
    [ten(FOOT, [(.5, -2.66, 0), (.5 + math.cos(a) * .24, -2.86, math.sin(a) * .28), (.5 + math.cos(a) * .52, -2.94, math.sin(a) * .62), (.5 + math.cos(a + .3) * .66, -2.8, math.sin(a + .3) * .8)], .14, (f, PK)[i % 2]) for i, a in enumerate([k * 1.047 for k in range(6)])]


# ============================================================ 星竜アストラル
def astral(K):
    N1, N2, N3 = rgb('2a2458'), rgb('4a3f94'), rgb('130f2c'); G, G2 = rgb('d8ae4a'), rgb('8f6a22'); C1 = rgb('8fd8ff'); f = lambda c, n: lerp(N3, N2, .4 + n.y * .3 - n.z * .35)
    def memb(p, pts, col, M): K.slab(p, pts, .035, col, 'star', M, bevel=.006, seg=1)
    torso(K, f, 'star', 1.0, 1.1, tris=1500)
    for i in range(7): y = .86 - i * .25; w = .46 - abs(i - 1) * .035; K.box(CHEST, (0, y, -.62 - .06 * math.sin(i * .7)), (w * 1.7, .22, .2), G if i % 2 else G2, 'metal', rot=(-8, 0, 0), bevel=.07)
    K.gem(CHEST, (0, .3, -.7), (0, 0, -1), .26, .2, 1, neon=True, n=6)
    for x in (1, -1):
        K.rock(CHEST, (x * .96, .8, 0), (.42, .3, .46), N2, 'star', npts=18); [K.horn(CHEST, (x * (.8 + i * .14), .98 - i * .08, -.16 + i * .16), (x * (1.1 + i * .22), 1.62 - i * .22, .1 + i * .3), .12, G, 'metal', bend=(x * .08, 0, 0)) for i in range(3)]
        # つばさ（右だけ 作る。左は うつす。体と べつの 部品なので はばたく）
        if x < 0: continue
        b = V((x * .42, .7, .5)); e = V((x * 1.25, 1.95, 1.05)); w = V((x * 2.5, 2.35, 1.3)); fs = [V((x * 3.0, .9, 1.7)), V((x * 2.35, .1, 1.7)), V((x * 1.6, -.4, 1.5))]
        K.tube(WING, [b, e, w], [.16, .13, .09], N2, 'star', seg=8); K.horn(WING, w, w + V((x * .2, .5, -.1)), .08, G, 'metal'); [K.tube(WING, [w, w.lerp(q, .5) + V((x * .12, .1, 0)), q], [.075, .055, .012], N2, 'star', seg=6) for q in fs]
        for a, c, d in ((w, fs[0], fs[1]), (w, fs[1], fs[2]), (w, fs[2], V((x * .5, -.1, .62))), (w, V((x * .5, -.1, .62)), b), (w, b, e)):
            m = c.lerp(d, .5).lerp(w, .16); bm = bmesh.new(); q = [bm.verts.new(v) for v in (a, c, m, d)]; bm.faces.new(q[:3]); bm.faces.new((q[0], q[2], q[3])); r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.03); K.add(WING, bm, lambda c_, n: lerp(rgb('5a3f9c'), rgb('2f7fc0'), .5 + c_.y * .3), 'flame', flat=True)
    hips(K, f, 'star', 1.02, tris=420); TL = [V((0, -.95, .3)), V((0, -1.5, .8)), V((.15, -2.1, 1.3)), V((.05, -2.4, 2.0)), V((-.3, -2.2, 2.6))]; K.tube(HIP, TL, [.36, .3, .22, .14, .03], f, 'star', seg=10); [K.gem(HIP, TL[k].lerp(TL[k + 1], t) + V((0, .16 + .1 * (1 - (k + t) / 4), 0)), (0, 1, .5), .3 - k * .04, .08, G, 'metal') for k in range(4) for t in (.15, .65)]
    arm(K, f, 'star', 1.0, 1.05, tris=520); [K.gem(LA, (1.72, -.05 - i * .24, .16), (.7, .3, .8), .42 - i * .06, .09, G, 'metal') for i in range(3)]; K.ring(LA, (1.5, -.62, 0), .27, .06, G, seg=16); clawhand(K, f, 'star', G, ln=.46, s=1.08, tris=700)
    K.loft(UL, [(-.8, .28, .3, .48, 0), (-1.1, .5, .56, .54, 0), (-1.55, .4, .46, .54, -.06), (-1.94, .22, .24, .5, -.1)], f, 'star'); K.tube(LL, [(.5, -1.8, -.1), (.5, -2.2, .12), (.5, -2.44, .22)], [.26, .25, .19], f, 'star', seg=10); K.tube(LL, [(.5, -2.38, .22), (.5, -2.84, -.02)], [.19, .2], f, 'star', seg=10); K.gem(LL, (.5, -1.9, -.3), (0, .8, -.6), .42, .13, G, 'metal'); K.gem(LL, (.5, -2.36, .34), (0, .2, 1), .4, .1, G, 'metal')
    K.ball(FOOT, (.5, -2.85, -.12), (.34, .2, .5), f, 'star'); [K.horn(FOOT, (.5 + i * .2, -2.86, -.46), (.5 + i * .25, -2.96, -.92), .1, G, 'metal', bend=(0, .07, 0)) for i in (-1, 0, 1)]; K.horn(FOOT, (.5, -2.86, .3), (.5, -2.95, .62), .08, G, 'metal')
    # かお：竜（ながい くち・つの・たてがみの 星）
    K.loft(HEAD, [(.86, .36, .36), (1.3, .34, .36, 0, -.04), (1.5, .36, .4, 0, -.06)], f, 'star'); K.ball(HEAD, (0, 1.66, -.02), (.4, .36, .46), f, 'star'); K.box(HEAD, (0, 1.62, -.62), (.46, .26, .72), f, 'star', rot=(-6, 0, 0), bevel=.11); K.box(HEAD, (0, 1.38, -.52), (.38, .13, .66), N2, 'star', rot=(8, 0, 0), bevel=.05); K.box(HEAD, (0, 1.49, -.56), (.34, .06, .6), 1, bevel=.01, seg=1, neon=True)
    for x in (1, -1):
        K.horn(HEAD, (x * .1, 1.74, -.42), (x * .36, 1.9, -.26), .085, 1, neon=True, n=4); K.box(HEAD, (x * .22, 1.88, -.34), (.34, .1, .3), G, rot=(0, x * -26, x * 24), bevel=.03); K.ball(HEAD, (x * .13, 1.74, -.94), (.07, .06, .07), N3, 'star'); [K.horn(HEAD, (x * (.2 - i * .01), 1.52, -.88 + i * .16), (x * .2, 1.38, -.88 + i * .16), .035, rgb('efe6d0'), 'metal') for i in range(4)]
        K.horn(HEAD, (x * .24, 1.94, .08), (x * .62, 2.7, .5), .15, G, 'metal', bend=(x * .22, -.06, .16)); K.horn(HEAD, (x * .36, 1.74, .16), (x * .92, 2.06, .5), .1, G, 'metal', bend=(x * .06, -.08, .06)); K.horn(HEAD, (x * .3, 1.4, -.02), (x * .62, 1.16, .3), .08, G2, 'metal')
    [K.gem(HEAD, (0, 1.98 - i * .14, -.14 + i * .14), (0, 1, .5 + i * .3), .46 - i * .04, .1, C1, 'crystal') for i in range(5)]


# ============================================================ 月食の騎士 エクリプス
def eclipse(K):
    B1, B2, D = rgb('2c2f42'), rgb('565c7c'), rgb('0e0f18'); G, G2 = rgb('d9b04a'), rgb('8a6420'); S = rgb('c4cbe0'); f = lambda c, n: lerp(D, B2, .45 + n.y * .35 - n.z * .3 + n.x * .1)
    moon = lambda p, m, r, th, col, neon=False: K.slab(p, [(math.cos(a) * r, math.sin(a) * r) for a in [R_(50 + 260 * i / 16) for i in range(17)]] + [(r * .36 + math.cos(a) * r * .72, math.sin(a) * r * .78) for a in [R_(292 - 224 * i / 14) for i in range(15)]], th, col, 'metal', m, bevel=0 if neon else .012, seg=1, neon=neon)
    # うしろの 月食（大きな 輪）
    K.ring(CHEST, (0, .95, .84), 1.42, .075, G, rot=(90, 0, 0), seg=44); K.ring(CHEST, (0, .95, .84), 1.26, .05, 1, rot=(90, 0, 0), seg=44, neon=True); cyl(K, CHEST, (0, .95, .92), 1.22, .05, D, rot=(90, 0, 0), seg=40)
    for i in range(16): a = 2 * math.pi * i / 16; l = .56 if i % 2 == 0 else .3; K.gem(CHEST, (math.cos(a) * 1.44, .95 + math.sin(a) * 1.44, .84), (math.cos(a), math.sin(a), 0), l, .085, G if i % 2 == 0 else G2, 'metal', n=4)
    # よろい
    K.loft(CHEST, [(-.9, .46, .38), (-.55, .54, .44), (0, .78, .56), (.5, 1.0, .64), (.86, .84, .54), (1.08, .5, .4)], f, 'metal', seg=20); K.slab(CHEST, [(-.8, .72), (0, .92), (.8, .72), (.7, .2), (0, -.3), (-.7, .2)], .16, f, 'metal', T(0, 0, -.62, 6), bevel=.06); K.tube(CHEST, [(-.8, .72, -.74), (0, .92, -.76), (.8, .72, -.74)], .045, G, 'metal'); K.tube(CHEST, [(-.7, .2, -.72), (0, -.3, -.68), (.7, .2, -.72)], .045, G, 'metal'); moon(CHEST, T(.02, .36, -.78, 0, 180, 0), .3, .06, 1, True); K.ring(CHEST, (0, .36, -.76), .37, .04, G, rot=(90, 0, 0), seg=22)
    for j in range(3): K.box(CHEST, (0, -.38 - j * .2, -.44), (.84 - j * .08, .17, .14), f, rot=(10, 0, 0), bevel=.05)
    for x in (1, -1):
        for j in range(3): K.ball(CHEST, (x * (1.04 + j * .14), .92 - j * .2, 0), (.46 - j * .04, .2, .52 - j * .05), f, 'metal', rot=(0, 0, x * (-20 - j * 10))); K.ring(CHEST, (x * (1.05 + j * .14), .86 - j * .2, 0), .44 - j * .04, .03, G, rot=(0, 0, x * (-20 - j * 10)), seg=20, rs=5)
        moon(CHEST, T(x * 1.3, 1.36, -.02, 0, 0 if x < 0 else 180, 0) @ Matrix.Rotation(R_(-70), 4, 'Z'), .48, .09, G)
    n = 8; ed = [(1.0 - 2.0 * i / (2 * n), -2.7 + (.3 if i % 2 else 0)) for i in range(2 * n + 1)]; K.slab(CHEST, [(-.8, .92), (.8, .92)] + ed, .05, lambda c, n_: lerp(rgb('15121f'), rgb('4a2a6a'), .3 - c.y * .22), 'cloth', T(0, 0, .56, -10), bevel=.01, seg=1)
    K.loft(HIP, [(-1.2, .34, .34), (-.9, .6, .46), (-.5, .52, .4)], f, 'metal'); K.ring(HIP, (0, -.66, 0), .55, .07, G, seg=22)
    for a, w in ((0, .5), (58, .46), (-58, .46), (122, .46), (-122, .46), (180, .5)): m = T(0, 0, 0, 0, a, 0) @ T(0, -.72, -.5, 10); K.slab(HIP, [(-w / 2, 0), (w / 2, 0), (w * .6, -.62), (0, -.86), (-w * .6, -.62)], .08, f, 'metal', m, bevel=.03); K.tube(HIP, [m @ V((-w * .6, -.62, -.05)), m @ V((0, -.86, -.05)), m @ V((w * .6, -.62, -.05))], .03, G, 'metal', seg=5)
    K.loft(UA, [(.8, .32, .32, 1.46, 0), (.3, .3, .3, 1.5, 0), (-.18, .24, .24, 1.5, 0)], f, 'metal'); K.ring(UA, (1.5, .16, 0), .3, .035, G, seg=16); K.ball(LA, (1.5, .02, 0), .26, G, 'metal'); K.loft(LA, [(.05, .26, .26, 1.5, 0), (-.25, .35, .37, 1.52, 0), (-.84, .27, .28, 1.5, 0)], f, 'metal'); K.ring(LA, (1.5, -.74, 0), .29, .045, G, seg=16); moon(LA, T(1.86, -.3, 0, 0, 90, 0) @ Matrix.Rotation(R_(90), 4, 'Z'), .32, .07, G)
    fist(K, f, 'metal', 1.0, tris=700); K.box(HAND, (1.72, -1.0, 0), (.16, .3, .5), B2, bevel=.05)
    # 右手の 三日月の 刀（左にも うらがえしで つく ＝ 二刀）
    K.tube(HAND, [(1.42, -1.04, .5), (1.42, -1.04, -.5)], .07, G2, 'wood', seg=8); K.ball(HAND, (1.42, -1.04, .54), .1, G, 'metal'); moon(HAND, T(1.42, -1.04, -1.04, 0, 90, 0) @ Matrix.Rotation(R_(110), 4, 'Z'), .62, .07, S); moon(HAND, T(1.42, -1.04, -1.06, 0, 90, 0) @ Matrix.Rotation(R_(110), 4, 'Z') @ T(-.2, 0, 0) @ Matrix.Diagonal((.5, .7, 1, 1)), .62, .085, 1, True)
    K.loft(UL, [(-.8, .26, .26, .48, 0), (-1.1, .4, .42, .52, 0), (-1.8, .28, .3, .5, 0), (-1.95, .22, .22, .5, 0)], f, 'metal'); K.ball(LL, (.5, -1.88, -.14), (.25, .25, .2), G, 'metal'); K.loft(LL, [(-1.75, .24, .25, .5, 0), (-2.1, .35, .37, .5, .03), (-2.6, .27, .28, .5, 0), (-2.86, .3, .3, .5, 0)], f, 'metal'); K.gem(LL, (.5, -1.96, -.34), (0, 1, -.35), .5, .12, G, 'metal'); K.ring(LL, (.5, -2.66, 0), .3, .035, G, seg=16)
    K.ball(FOOT, (.5, -2.86, -.12), (.3, .18, .46), f, 'metal'); K.horn(FOOT, (.5, -2.86, -.42), (.5, -2.9, -.96), .17, B2, 'metal', bend=(0, .05, 0)); K.box(FOOT, (.5, -2.96, -.12), (.52, .07, .8), D, bevel=.02)
    # かぶと：まっくろな 中に 月の 目・三日月の つの
    K.loft(HEAD, [(1.0, .36, .36), (1.24, .48, .48), (1.66, .5, .52), (2.0, .38, .42), (2.2, .1, .14)], f, 'metal', seg=20); K.slab(HEAD, [(-.36, .16), (0, .24), (.36, .16), (.3, -.1), (.06, -.2), (.05, -.5), (-.05, -.5), (-.06, -.2), (-.3, -.1)], .12, D, 'metal', T(0, 1.7, -.5), bevel=.01, seg=1); [K.slab(HEAD, [(x * .06, -.04), (x * .28, .09), (x * .25, -.03), (x * .12, -.09)][::x], .08, 1, 'metal', T(0, 1.71, -.54), bevel=.004, neon=True) for x in (1, -1)]
    K.tube(HEAD, [(-.4, 1.86, -.4), (0, 1.98, -.56), (.4, 1.86, -.4)], .045, G, 'metal'); moon(HEAD, T(0, 2.52, -.3) @ Matrix.Rotation(R_(-90), 4, 'Z') @ Matrix.Diagonal((-1, 1, 1, 1)), .62, .09, G); K.gem(HEAD, (0, 2.06, -.44), (0, .3, -1), .2, .11, 1, neon=True); K.horn(HEAD, (0, 2.1, .1), (0, 1.5, 1.2), .15, rgb('5a2f86'), 'cloth', bend=(0, .5, .1))


# ============================================================ ヌル・オメガ：Dr.ヌルの 最終形態（機械の うで 4本）
def nullomega(K):
    M, L, D = rgb('343842'), rgb('767f8e'), rgb('121318'); W, W2 = rgb('d8dce0'), rgb('a4abb4'); R = rgb('8c1c20'); Y = rgb('c8961e'); GLS = rgb('3f6f52'); f = lambda c, n: lerp(D, L, .4 + n.y * .35 - n.z * .28)
    # 体：ひびわれた 白衣ふうの 装甲＋中の のうみそカプセル
    K.loft(CHEST, [(-.9, .5, .44), (-.4, .68, .56), (.3, 1.04, .7), (.8, 1.06, .62), (1.08, .56, .46)], f, 'metal', seg=20)
    for x in (1, -1):
        K.slab(CHEST, [(x * .14, .92), (x * .86, .84), (x * 1.0, .3), (x * .7, -.4), (x * .5, -.95), (x * .3, -.3), (x * .42, .3)][::x], .14, W, 'metal', T(0, 0, -.7, 4, x * -8), bevel=.04); K.slab(CHEST, [(x * .14, .96), (x * .5, .9), (x * .52, .4), (x * .26, .56)][::x], .08, R, 'metal', T(0, 0, -.82, 6, x * -8), bevel=.02); K.rock(CHEST, (x * 1.02, .86, 0), (.46, .28, .5), W2, 'metal', npts=20); [K.gem(CHEST, (x * (1.06 + i * .14), 1.0 - i * .1, -.2 + i * .2), (x * .8, 1, 0), .5 - i * .08, .1, D, 'metal') for i in range(3)]
        K.tube(CHEST, [(x * .2, -.5, -.66), (x * .5, -.2, -.88), (x * .3, .1, -.9)], .05, R, 'cloth')
    [cyl(K, CHEST, (0, y, -.76), .28, .14, D, seg=16) for y in (-.24, .52)]; K.ball(CHEST, (0, .14, -.78), (.22, .36, .22), 1, neon=True); [K.ring(CHEST, (0, y, -.76), .25, .045, Y, seg=16) for y in (-.18, .46)]; [K.box(CHEST, (x, .14, -1.0), (.035, .6, .035), L, bevel=.008, seg=1) for x in (-.14, 0, .14)]
    K.box(CHEST, (0, .36, .74), (1.2, 1.2, .4), M, bevel=.1); [K.box(CHEST, (0, .74 - i * .22, .95), (.8, .06, .05), 1, bevel=.01, seg=1, neon=True) for i in range(4)]
    # せなかの 機械の うで 4本（上2＝レーザー、下2＝つめ）
    def link(p0, p1, r): K.tube(CHEST, [p0, p1], [r, r * .85], M, 'metal', seg=8); a, b = V(p0), V(p1); [K.ball(CHEST, a.lerp(b, t), r * 1.18, L if i % 2 else D, 'metal', u=10, v=7) for i, t in enumerate((.25, .5, .75))]
    for x in (1, -1):
        A, B, C, E = V((x * .5, .78, .84)), V((x * 1.4, 1.7, 1.15)), V((x * 2.1, 2.5, .6)), V((x * 2.0, 2.42, -.3)); K.ball(CHEST, A, .24, Y, 'metal'); link(A, B, .15); K.ball(CHEST, B, .22, Y, 'metal'); link(B, C, .13); K.ball(CHEST, C, .19, Y, 'metal'); K.tube(CHEST, [C, C.lerp(E, .5), E], [.16, .22, .2], M, 'metal', seg=10); K.ring(CHEST, E, .2, .05, R, rot=(84, 0, 0), seg=14); K.ball(CHEST, E + V((0, 0, -.03)), .15, 1, neon=True)
        A, B, C = V((x * .5, .0, .84)), V((x * 1.75, .1, 1.25)), V((x * 2.35, -.4, .45)); K.ball(CHEST, A, .24, Y, 'metal'); link(A, B, .15); K.ball(CHEST, B, .22, Y, 'metal'); link(B, C, .13); K.ball(CHEST, C, .22, D, 'metal'); [K.tube(CHEST, [C, C + V((x * math.cos(a) * .3, math.sin(a) * .3, -.24)), C + V((x * math.cos(a) * .24, math.sin(a) * .24, -.62)), C + V((0, 0, -.86))], [.1, .1, .075, .015], W2, 'metal', seg=6) for a in (.5, 2.6, 4.7)]
    cyl(K, HIP, (0, -.72, 0), .4, .5, D, seg=14); [K.ring(HIP, (0, -.58 - i * .13, 0), .4, .055, L if i % 2 else R, seg=16) for i in range(3)]; K.box(HIP, (0, -1.04, 0), (1.14, .3, .74), M, bevel=.08)
    for a in (-62, -30, 30, 62, 120, 180, -120): m = T(0, 0, 0, 0, a, 0) @ T(0, -.8, -.46, 12); K.slab(HIP, [(-.24, 0), (.24, 0), (.32, -1.3), (.1, -1.5 + .1 * (a % 4)), (0, -1.28), (-.14, -1.54), (-.3, -1.26)], .06, W, 'cloth', m, bevel=.012, seg=1)
    K.loft(UA, [(.86, .28, .28, 1.44, 0), (.5, .36, .36, 1.48, 0), (-.16, .24, .24, 1.5, 0)], f, 'metal'); K.box(UA, (1.8, .46, 0), (.22, .7, .56), W, bevel=.07); K.ball(LA, (1.5, .02, 0), .25, Y, 'metal'); K.loft(LA, [(.04, .24, .24, 1.5, 0), (-.3, .4, .42, 1.52, 0), (-.84, .33, .34, 1.5, 0)], f, 'metal'); K.box(LA, (1.92, -.36, 0), (.18, .72, .58), W, bevel=.06); [K.box(LA, (1.5, -.16 - i * .18, -.4), (.4, .06, .06), 1, bevel=.01, seg=1, neon=True) for i in range(4)]
    clawhand(K, f, 'metal', W2, ln=.56, s=1.15, tris=700); K.ball(HAND, (1.74, -.98, 0), (.08, .13, .13), 1, neon=True)
    K.loft(UL, [(-.8, .26, .26, .48, 0), (-1.2, .42, .44, .52, 0), (-1.9, .24, .26, .5, 0)], f, 'metal'); K.box(UL, (.56, -1.3, -.46), (.48, .6, .14), W2, bevel=.05); K.ball(LL, (.52, -1.9, 0), .27, Y, 'metal'); K.box(LL, (.52, -2.34, 0), (.6, .84, .66), M, bevel=.1, taper=.84); K.box(LL, (.52, -2.3, -.34), (.42, .7, .12), W, bevel=.05); K.box(LL, (.52, -2.3, -.42), (.07, .5, .04), 1, bevel=.01, seg=1, neon=True)
    K.box(FOOT, (.54, -2.84, -.16), (.74, .28, 1.14), D, bevel=.08); [K.horn(FOOT, (.54 + i * .24, -2.86, -.62), (.54 + i * .28, -2.95, -1.0), .11, W2, 'metal') for i in (-1, 0, 1)]
    # かお：のうみその すける ガラスの 頭・ひとつの 赤い レンズと 小さな 目
    cyl(K, HEAD, (0, 1.16, 0), .3, .4, D, seg=14); K.box(HEAD, (0, 1.42, -.06), (.78, .4, .8), W2, bevel=.12); K.box(HEAD, (0, 1.62, 0), (.96, .16, .96), M, bevel=.06); K.ball(HEAD, (0, 1.78, .02), (.5, .48, .5), GLS, 'goo', u=20, v=14)
    for i in range(9): a = i * .7; K.tube(HEAD, [(math.cos(a + t * .9) * .5 * math.sin(.5 + t * 1.0), 1.8 + math.cos(.5 + t * 1.0) * .5, .02 + math.sin(a + t * .9) * .5 * math.sin(.5 + t * 1.0)) for t in (0, .35, .7, 1)], [.05, .06, .06, .03], rgb('b8607a'), 'goo', seg=6)
    K.ball(HEAD, (0, 1.68, -.46), (.21, .21, .16), D, 'metal'); K.ring(HEAD, (0, 1.68, -.56), .19, .05, Y, rot=(90, 0, 0), seg=18); K.ball(HEAD, (0, 1.68, -.57), (.15, .15, .08), 1, neon=True); [K.ball(HEAD, (x * a, y, -.5), (r, r, .05), 1, u=8, v=6, neon=True) for x in (1, -1) for a, y, r in ((.32, 1.62, .065), (.3, 1.78, .045))]
    for i in range(7): K.box(HEAD, ((i - 3) * .09, 1.36, -.47), (.065, .2, .05), D, bevel=.01, seg=1)
    for x in (1, -1): K.horn(HEAD, (x * .46, 1.66, .06), (x * .98, 2.5, .16), .12, D, 'metal', bend=(x * .22, -.1, 0)); K.tube(HEAD, [(x * .4, 1.36, .1), (x * .62, 1.1, .3), (x * .4, .86, .5)], .06, R, 'cloth')


# ============================================================ 時計塔の巨人 タイムベル：ふるい 時計塔＋鐘
def timebell(K):
    M1, M2, M3 = rgb('5a2f22'), rgb('7d4630'), rgb('341a14'); V1, V2 = rgb('3f7f70'), rgb('2a574e'); G, G2 = rgb('c99a3c'), rgb('7f5a1e'); IV, D, ST = rgb('e4d6b4'), rgb('15121a'), rgb('8a8494'); f = lambda c, n: lerp(M3, M2, .45 + n.y * .3 - n.z * .3)
    def disc(p, c, r, h, col, z=True, **k): cyl(K, p, c, r, h, col, rot=(90, 0, 0) if z else (0, 0, 90), seg=k.pop('seg', 28), **k)
    def gear(p, c, r, col, n=10, th=.12, rot=(90, 0, 0)):
        m = T(*c, *rot); cyl(K, p, c, r * .82, th, col, rot=rot, seg=22, bevel=.015)
        for i in range(n): a = 2 * math.pi * i / n; q = m @ T(math.cos(a) * r * .9, 0, math.sin(a) * r * .9, 0, -math.degrees(a), 0); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.transform(q @ Matrix.Diagonal((r * .3, th, r * .26, 1))); K.add(p, bm, col, 'metal', bevel=.012, seg=1)
        cyl(K, p, c, r * .3, th * 1.5, G2, rot=rot, seg=12)
    def bell(p, c, s, col=G, neon=True, tilt=(0, 0, 0)):   # 口が 下の 鐘
        m = T(*c, *tilt); prof = [(.5, .1), (.46, .26), (.3, .36), (0, .42), (-.28, .5), (-.44, .64), (-.52, .68)]
        for i in range(len(prof) - 1):
            (y0, r0), (y1, r1) = prof[i], prof[i + 1]; bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=i == 0, segments=22, radius1=r1 * s, radius2=r0 * s, depth=(y0 - y1) * s); bm.transform(m @ T(0, (y0 + y1) / 2 * s, 0) @ Matrix.Rotation(-math.pi / 2, 4, 'X')); K.add(p, bm, lambda c_, n: lerp(G2, G, .55 + n.y * .3 - n.z * .35), 'metal')
        o = lambda y: tuple(m @ V((0, y * s, 0))); K.ring(p, o(-.5), .67 * s, .06 * s, G2, rot=tilt, seg=24); K.ring(p, o(.02), .43 * s, .035 * s, G2, rot=tilt, seg=22); cyl(K, p, o(-.47), .6 * s, .03, D, rot=tilt, seg=22, bevel=0)
        if neon: cyl(K, p, o(-.5), .5 * s, .03, 1, rot=tilt, seg=22, bevel=0, neon=True); K.ball(p, o(-.62), (.2 * s,) * 3, G2, 'metal')
    # 塔の 体
    K.box(CHEST, (0, .02, 0), (1.72, 1.9, 1.14), f, 'wood', bevel=.05)
    for y, w, h in ((-.92, 1.96, .16), (.98, 2.06, .18), (1.12, 1.8, .12)): K.box(CHEST, (0, y, 0), (w, h, w * .68), M1 if h > .13 else G, 'metal', bevel=.035)
    for x in (1, -1):
        for z in (1, -1): cyl(K, CHEST, (x * .84, .02, z * .54), .13, 1.76, G, seg=12); [K.ring(CHEST, (x * .84, y, z * .54), .14, .035, G2, seg=12, rs=5) for y in (-.6, 0, .6)]
        K.box(CHEST, (x * 1.06, .74, 0), (.62, .3, .86), M1, 'wood', rot=(0, 0, x * -10), bevel=.05); K.box(CHEST, (x * 1.12, .94, 0), (.66, .1, .94), G, rot=(0, 0, x * -10), bevel=.025)
        cyl(K, CHEST, (x * 1.18, 1.32, 0), .36, .66, V1, r2=.03, seg=4, rot=(0, 45, 0), kind='metal', bevel=.02); K.ball(CHEST, (x * 1.18, 1.7, 0), .07, G, 'metal'); [K.box(CHEST, (x * .87, y, -.0), (.03, .34, .3), 1, bevel=.01, seg=1, neon=True) for y in (-.35, .25)]
    # むねの 大時計
    disc(CHEST, (0, .16, -.62), .78, .14, G, bevel=.03); disc(CHEST, (0, .16, -.67), .68, .12, IV, bevel=.01); K.ring(CHEST, (0, .16, -.735), .67, .045, G2, rot=(90, 0, 0), seg=30)
    for i in range(12): a = 2 * math.pi * i / 12; l = .17 if i % 3 == 0 else .1; K.box(CHEST, (math.cos(a) * .53, .16 + math.sin(a) * .53, -.735), (l, .06 if i % 3 == 0 else .04, .03), D, rot=(0, 0, math.degrees(a)), bevel=.004, seg=1)
    hand = lambda a, l, w: K.slab(CHEST, [(-w, -.1), (w, -.1), (w * 1.2, l * .6), (w * 2.4, l * .7), (0, l), (-w * 2.4, l * .7), (-w * 1.2, l * .6)], .05, 1, 'metal', T(0, .16, -.775, 0, 0, a), bevel=0, seg=1, neon=True)
    hand(52, .4, .04); hand(-38, .56, .03); disc(CHEST, (0, .16, -.79), .09, .07, G, seg=14)
    K.tube(CHEST, [(-.5, .62, -.745), (-.28, .42, -.75), (-.36, .24, -.75), (-.12, .02, -.75)], .016, D, 'cloth', seg=4); K.tube(CHEST, [(-.28, .42, -.75), (-.1, .5, -.75)], .012, D, 'cloth', seg=4)   # ひび
    # せなか：大歯車
    gear(CHEST, (.5, .5, .78), .95, G2, 14, .16); gear(CHEST, (-.72, -.1, .72), .62, ST, 11, .14); gear(CHEST, (-.62, 1.0, .82), .46, G, 9, .12); K.box(CHEST, (0, .1, .62), (1.1, 1.3, .2), M3, 'wood', bevel=.03)
    # こし：ふりこの まど
    K.box(HIP, (0, -.86, 0), (1.2, .66, .84), f, 'wood', bevel=.04); K.box(HIP, (0, -.84, -.42), (.78, .5, .04), D, bevel=.01); K.box(HIP, (0, -1.16, 0), (1.36, .12, .98), G, bevel=.03)
    for x in (1, -1): K.box(HIP, (x * .42, -.84, -.44), (.07, .56, .07), G, bevel=.012)
    K.tube(HIP, [(.1, -.6, -.47), (-.1, -.98, -.5)], .025, G, 'metal', seg=6); disc(HIP, (-.12, -1.0, -.5), .17, .06, 1, seg=18, bevel=0, neon=True); K.ring(HIP, (-.12, -1.0, -.51), .18, .03, G, rot=(90, 0, 0), seg=18, rs=5)
    # うで：くさりと 歯車、手は 大きな 鐘
    K.box(UA, (1.5, .36, 0), (.4, .92, .4), M3, 'wood', bevel=.05); disc(UA, (1.5, .72, 0), .34, .52, G, False, seg=18); gear(UA, (1.78, .72, 0), .32, G2, 9, .1, (0, 0, 90)); K.box(UA, (1.5, .1, 0), (.5, .1, .5), G, bevel=.02)
    disc(LA, (1.5, .02, 0), .24, .56, ST, False, seg=16); K.box(LA, (1.5, -.38, 0), (.5, .72, .5), f, 'wood', bevel=.05)
    for y in (-.12, -.68): K.box(LA, (1.5, y, 0), (.6, .1, .6), G, bevel=.02)
    K.box(LA, (1.76, -.4, 0), (.04, .34, .26), 1, bevel=.005, seg=1, neon=True); K.tube(LA, [(1.5 + math.cos(a * .8) * .33, -.1 - a * .075, math.sin(a * .8) * .33) for a in range(9)], .04, ST, 'metal', seg=5)
    disc(HAND, (1.5, -.9, 0), .16, .4, ST, False, seg=12); bell(HAND, (1.5, -1.42, 0), 1.0)
    # 足：石の 柱
    K.box(UL, (.52, -1.36, 0), (.46, .86, .5), M3, 'wood', bevel=.05); [K.box(UL, (.52, y, 0), (.56, .1, .6), G, bevel=.02) for y in (-1.12, -1.6)]
    disc(LL, (.52, -1.88, 0), .27, .54, G, False, seg=18); K.box(LL, (.52, -2.34, 0), (.6, .84, .62), f, 'wood', bevel=.05, taper=.82); K.box(LL, (.52, -2.3, -.33), (.24, .44, .04), 1, bevel=.005, seg=1, neon=True); [K.box(LL, (.52, y, -.345), (.3, .04, .04), G, bevel=.005, seg=1) for y in (-2.08, -2.3, -2.52)]
    K.box(FOOT, (.54, -2.76, -.06), (.8, .2, .98), M1, 'wood', bevel=.05); K.box(FOOT, (.54, -2.9, -.1), (.94, .16, 1.18), G2, bevel=.04)
    # 頭：鐘つき堂。鐘の なかで 目が ひかる
    K.box(HEAD, (0, 1.24, 0), (1.06, .16, 1.0), M1, 'wood', bevel=.04); K.box(HEAD, (0, 1.36, 0), (.94, .1, .9), G, bevel=.02); K.box(HEAD, (0, 1.68, .06), (.74, .62, .6), D, 'cloth', bevel=.05)
    for x in (1, -1):
        for z in (1, -1): cyl(K, HEAD, (x * .41, 1.68, z * .38), .075, .6, IV, seg=10, kind='wood')
        K.slab(HEAD, [(x * .05, -.05), (x * .27, .1), (x * .27, -.06), (x * .12, -.11)][::x], .08, 1, 'metal', T(0, 1.7, -.28), bevel=0, seg=1, neon=True)
    K.box(HEAD, (0, 2.0, 0), (1.12, .12, 1.06), G, bevel=.03); cyl(K, HEAD, (0, 2.42, 0), .84, .78, lambda c, n: lerp(V2, V1, .55 + n.y * .5 - n.z * .3), r2=.08, seg=4, rot=(0, 45, 0), bevel=.03); K.tube(HEAD, [(0, 2.76, 0), (0, 3.16, 0)], [.06, .015], G, 'metal', seg=6); K.ball(HEAD, (0, 2.84, 0), .1, G, 'metal')
    for i in range(3): K.box(HEAD, (0, 2.2 + i * .19, -.52 + i * .135), (.98 - i * .3, .035, .05), G2, rot=(38, 0, 0), bevel=.005, seg=1)
    bell(HEAD, (0, 1.5, -.36), .26, neon=False)


# ============================================================ 大蜘蛛の あやかし ツチグモ：せなかから 6本の 足
def tsuchigumo(K):
    B1, B2, B3 = rgb('241a34'), rgb('54407a'), rgb('0f0b18'); Y, Y2 = rgb('d9a72a'), rgb('8a6212'); IV, IV2 = rgb('efe2c4'), rgb('a88f66'); R, R2 = rgb('8e1f2e'), rgb('571220'); RP = rgb('d8c79a'); f = lambda c, n: lerp(B3, B2, .42 + n.y * .34 - n.z * .32)
    torso(K, f, 'suit', 1.02, 1.05, tris=1500)
    # むねの 甲
    for i, (y, w) in enumerate(((.62, 1.3), (.28, 1.16), (-.04, .94), (-.34, .78))): K.slab(CHEST, [(-w / 2, .14), (0, .2), (w / 2, .14), (w * .42, -.16), (0, -.24), (-w * .42, -.16)], .13, f, 'metal', T(0, y, -.6 + abs(i - 1) * .025, 6 - i * 6), bevel=.045)
    K.slab(CHEST, [(0, .26), (.2, 0), (0, -.26), (-.2, 0)], .08, 1, 'metal', T(0, .42, -.73, 5), bevel=.01, seg=1, neon=True); K.tube(CHEST, [(0, .74, -.72), (.27, .42, -.74), (0, .1, -.72), (-.27, .42, -.74), (0, .74, -.72)], .035, Y, 'metal', seg=6)
    # 大きな はら（せなか）：しまと ひかる もよう
    ab = V((0, -.12, 1.5)); K.ball(CHEST, ab, (.98, .92, 1.08), lambda c, n: (Y if abs(math.sin((c.z - .5) * 4.6)) > .84 and n.y > -.5 else lerp(B3, B2, .4 + n.y * .3)), 'fur', u=30, v=20); K.ball(CHEST, (0, .1, .6), (.42, .4, .4), f, 'suit')
    for sx in (1, -1): K.slab(CHEST, [(0, .05 * sx), (.3, .42 * sx), (-.3, .42 * sx)][::sx], .06, 1, 'metal', T(0, .72, 1.75, -78), bevel=0, seg=1, neon=True)
    [K.ball(CHEST, (x * .6, .52, z), (.13, .1, .13), 1, u=10, v=7, neon=True) for x in (1, -1) for z in (1.0, 1.42, 1.86)]
    [K.horn(CHEST, (x * .14, -.2, 2.5), (x * .3, -.1, 2.9), .1, B1, 'suit') for x in (1, -1)]
    # せなかの 足 6本：上へ あがって 前へ おりる
    for x in (1, -1):
        for a, b, c, d in (((.36, .72, .5), (1.35, 2.0, .7), (2.2, 2.3, .1), (2.6, 1.0, -.75)), ((.42, .5, .62), (1.7, 1.45, 1.15), (2.7, 1.5, .8), (3.15, .0, .2)), ((.42, .2, .68), (1.6, .75, 1.6), (2.5, .5, 1.7), (2.95, -1.1, 1.3))):
            P = [V((x * p[0], p[1], p[2])) for p in (a, b, c, d)]
            K.tube(CHEST, [P[0], P[0].lerp(P[1], .5) + V((0, .06, 0)), P[1]], [.15, .2, .15], f, 'metal', seg=9); K.ball(CHEST, P[1], .17, Y, 'metal', u=12, v=8); K.tube(CHEST, [P[1], P[1].lerp(P[2], .5) + V((0, .06, 0)), P[2]], [.12, .17, .12], f, 'metal', seg=9); K.ball(CHEST, P[2], .14, Y, 'metal', u=12, v=8); K.horn(CHEST, P[2], P[3], .13, B1, 'metal', bend=(x * .16, .1, 0), n=6, seg=7)
            q = P[2].lerp(P[3], .72) + V((x * .13, .05, 0)); K.horn(CHEST, q, P[3] + V((0, -.16, 0)), .062, 1, neon=True, bend=(x * .04, 0, 0)); [K.horn(CHEST, P[1].lerp(P[2], t), P[1].lerp(P[2], t) + V((x * .06, .32, .05)), .05, Y, 'metal', n=3, seg=5) for t in (.3, .6)]
    # 肩の 甲・しめなわ・やぶれた 着物
    for x in (1, -1): K.ball(CHEST, (x * 1.06, .84, 0), (.42, .26, .48), f, 'metal', rot=(0, 0, x * -22)); [K.horn(CHEST, (x * (.9 + i * .16), 1.02 - i * .07, -.2 + i * .18), (x * (1.02 + i * .26), 1.46 - i * .16, -.2 + i * .26), .09, IV, 'metal', bend=(x * .05, 0, 0)) for i in range(3)]
    hips(K, f, 'suit', 1.02, tris=420); K.ring(HIP, (0, -.62, 0), .62, .11, RP, 'cloth', seg=26); [K.ring(HIP, (math.cos(a) * .62, -.62, math.sin(a) * .62), .115, .03, IV2, 'cloth', rot=(90, -math.degrees(a) + 24, 0), seg=9, rs=4) for a in [2 * math.pi * i / 16 for i in range(16)]]
    for a, w, l in ((0, .52, 1.0), (52, .5, .86), (-52, .5, .92), (110, .5, .9), (-110, .5, .82), (180, .56, .96)):
        m = T(0, 0, 0, 0, a, 0) @ T(0, -.7, -.5, 9); K.slab(HIP, [(-w / 2, 0), (w / 2, 0), (w * .62, -l * .86), (w * .3, -l * .7), (w * .1, -l), (-w * .16, -l * .74), (-w * .4, -l * .97), (-w * .58, -l * .7)], .06, lambda c, n: lerp(R2, R, .9 + (c.y + .8) * .6), 'cloth', m, bevel=.012, seg=1)
    [K.slab(HIP, [(0, 0), (.13, -.08), (.02, -.16), (.13, -.26), (0, -.42), (.04, -.26), (-.09, -.18), (.03, -.08)], .02, IV, 'cloth', T(x, -.72, -.72, 6), bevel=.003, seg=1) for x in (-.26, .22)]
    # うで：甲と つめ
    arm(K, f, 'suit', 1.0, 1.02, tris=520); K.loft(LA, [(.02, .3, .3, 1.52, 0), (-.28, .42, .42, 1.55, 0), (-.8, .3, .32, 1.52, 0)], f, 'metal', seg=14); [K.gem(LA, (1.86, -.06 - i * .24, .06), (.8, .45, .3), .4 - i * .06, .09, Y, 'metal') for i in range(3)]; K.ring(LA, (1.52, -.72, 0), .32, .05, Y, seg=16); clawhand(K, f, 'suit', IV, ln=.6, s=1.18, tris=700)
    # 足
    K.loft(UL, [(-.8, .28, .3, .48, 0), (-1.15, .48, .52, .54, 0), (-1.6, .36, .4, .53, -.05), (-1.94, .22, .24, .5, -.08)], f, 'metal'); K.ball(LL, (.5, -1.88, -.14), (.24, .22, .22), Y, 'metal'); K.loft(LL, [(-1.76, .22, .24, .5, -.04), (-2.1, .34, .36, .5, .04), (-2.6, .22, .24, .5, .04), (-2.86, .22, .23, .5, 0)], f, 'metal'); K.gem(LL, (.5, -2.0, -.3), (0, 1, -.5), .44, .1, Y, 'metal'); K.ring(LL, (.5, -2.62, .03), .25, .05, RP, 'cloth', seg=16)
    K.ball(FOOT, (.5, -2.85, -.1), (.32, .2, .44), f, 'suit'); [K.horn(FOOT, (.5 + i * .2, -2.84, -.4), (.5 + i * .27, -2.95, -.92), .1, IV, 'metal', bend=(0, .08, 0)) for i in (-1, 0, 1)]
    # 顔：クモの 目 8つ・大あご・ひたいの 甲と 白い かみ
    K.loft(HEAD, [(.92, .3, .3), (1.2, .42, .44), (1.6, .5, .52), (1.96, .42, .46), (2.16, .2, .24)], f, 'suit', seg=20); K.ball(HEAD, (0, 1.36, -.34), (.34, .24, .28), B1, 'suit')
    for x in (1, -1):
        K.ball(HEAD, (x * .19, 1.62, -.47), (.135, .12, .08), 1, rot=(0, x * -12, x * 18), neon=True); K.box(HEAD, (x * .22, 1.78, -.46), (.36, .09, .18), Y, rot=(0, x * -16, x * 24), bevel=.025)
        [K.ball(HEAD, (x * a, y, z), (r, r, .05), 1, u=10, v=7, neon=True) for a, y, z, r in ((.38, 1.7, -.36, .062), (.36, 1.52, -.37, .055), (.1, 1.45, -.56, .045))]
        K.tube(HEAD, [(x * .2, 1.36, -.44), (x * .36, 1.2, -.64), (x * .3, 1.06, -.78)], [.12, .13, .09], B1, 'metal', seg=8); K.horn(HEAD, (x * .3, 1.08, -.76), (x * .06, .84, -.9), .085, IV, 'metal', bend=(x * .1, -.02, -.04))
        K.horn(HEAD, (x * .28, 2.0, -.2), (x * .52, 2.76, -.04), .13, Y, 'metal', bend=(x * .16, 0, -.08)); K.horn(HEAD, (x * .44, 1.8, -.06), (x * .94, 2.2, .1), .09, Y2, 'metal', bend=(x * .04, -.1, 0))
        [K.tube(HEAD, [(x * (.2 + i * .1), 2.02 - i * .12, .1 + i * .05), (x * (.36 + i * .14), 1.9 - i * .14, .5), (x * (.42 + i * .16), 1.3 - i * .1, .72), (x * (.36 + i * .18), .75, .62 + i * .04)], [.1, .13, .1, .015], lerp(IV, IV2, .25 + i * .2), 'fur', seg=6) for i in range(3)]
    K.slab(HEAD, [(-.3, .06), (0, .26), (.3, .06), (.16, -.08), (0, -.2), (-.16, -.08)], .1, R, 'metal', T(0, 1.92, -.44, 18), bevel=.025); K.ball(HEAD, (0, 1.95, -.52), (.07, .07, .05), 1, u=10, v=7, neon=True); [K.tube(HEAD, [(x, 2.08, .1), (x * 1.4, 2.0, .56), (x * 1.5, 1.2, .8), (x, .6, .72)], [.1, .14, .12, .015], IV, 'fur', seg=6) for x in (-.12, .12)]


# ============================================================ 九尾の黒狐：満月を ぬすんだ 化け狐の おさ（目は 金、しっぽの 先は 青い 狐火）
def kyubi(K):
    B1, B2, B3 = rgb('1a1c28'), rgb('474c66'), rgb('0a0b12'); S, S2 = rgb('c9d0e2'), rgb('7d86a2'); G, G2 = rgb('dca63a'), rgb('8a6018'); R, R2 = rgb('b3202a'), rgb('6e1018'); RP, RP2 = rgb('dccfa6'), rgb('a08c5c'); f = lambda c, n: lerp(B3, B2, .4 + n.y * .34 - n.z * .3); lac = lambda c, n: lerp(rgb('101118'), rgb('3a3f58'), .4 + n.y * .5 - n.z * .3)
    def cat(P, m=5):   # なめらかな 線
        P = [V(p) for p in P]; Q = []
        for i in range(len(P) - 1):
            a, b, c, d = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
            for j in range(m): t = j / m; Q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        return Q + [P[-1]]
    torso(K, f, 'fur', 1.0, 1.02, tris=1500)
    # むなげ（銀）
    for r, (y, w, z, n) in enumerate(((.86, .5, -.42, 6), (.56, .44, -.56, 5), (.26, .32, -.56, 4), (-.02, .2, -.52, 3))):
        for i in range(n): x = (i / (n - 1) * 2 - 1) * w; K.horn(CHEST, (x, y + .1, z + abs(x) * .22), (x * .82, y - .42, z - .1 + abs(x) * .2), .17, lerp(S2, S, .9 - r * .1 - abs(x) * .5), 'fur', bend=(0, 0, -.12), n=4, seg=6)
    # しめなわ と 金の すず・しで
    ro = [V((math.cos(a) * .74, 1.04 - .34 * max(0, -math.sin(a)) + .1 * max(0, math.sin(a)), math.sin(a) * .62 - .04)) for a in [2 * math.pi * i / 40 for i in range(41)]]
    for ph in (0, math.pi): K.tube(CHEST, [p + V((math.cos(2 * math.pi * i / 40) * math.cos(i * 1.1 + ph), math.sin(i * 1.1 + ph), math.sin(2 * math.pi * i / 40) * math.cos(i * 1.1 + ph))) * .075 for i, p in enumerate(ro)], .1, RP if ph else lerp(RP, RP2, .45), 'cloth', seg=7)
    K.ball(CHEST, (0, .42, -.86), (.24, .23, .22), G, 'metal', u=18, v=12); K.ring(CHEST, (0, .42, -.86), .235, .03, G2, seg=20); K.box(CHEST, (0, .29, -1.05), (.05, .16, .06), B3, bevel=.01); K.ring(CHEST, (0, .66, -.84), .07, .025, G2, rot=(90, 0, 0), seg=10)
    [K.slab(CHEST, [(0, 0), (.14, -.08), (.02, -.17), (.14, -.27), (-.01, -.46), (.04, -.27), (-.1, -.18), (.03, -.08)][::1], .025, rgb('f0f0f4'), 'cloth', T(x, .66 + abs(x) * .16, -.8 + abs(x) * .16, 6), bevel=.003, seg=1) for x in (-.36, .32)]
    # かたの 大そで：黒うるし 4だん、金の ふち
    for x in (1, -1):
        K.horn(CHEST, (x * 1.12, 1.12, .1), (x * 1.72, 1.86, .24), .12, G, 'metal', bend=(x * .14, -.06, 0)); K.horn(CHEST, (x * .96, 1.14, .24), (x * 1.24, 1.66, .5), .09, G2, 'metal', bend=(x * .06, 0, 0))
    # こし：赤い おびと 前だれ、金の かざり
    hips(K, f, 'fur', 1.0, tris=420); K.loft(HIP, [(-.8, .62, .52), (-.66, .64, .54), (-.5, .6, .5)], R, 'cloth', seg=22); K.ring(HIP, (0, -.66, 0), .63, .04, G, seg=24, ry=1)
    for a, w, l in ((0, .56, 1.12), (56, .5, .74), (-56, .5, .74), (104, .46, .8), (-104, .46, .8)):
        m = T(0, 0, 0, 0, a, 0) @ T(0, -.72, -.52, 10); c0 = R if a == 0 else None; K.slab(HIP, [(-w / 2, 0), (w / 2, 0), (w * .6, -l * .8), (0, -l), (-w * .6, -l * .8)], .07, (lambda c, n: lerp(R2, R, .95 + (c.y + .9) * .6)) if c0 else lac, 'cloth' if c0 else 'metal', m, bevel=.02); K.tube(HIP, [m @ V((-w * .6, -l * .8, -.04)), m @ V((0, -l, -.04)), m @ V((w * .6, -l * .8, -.04))], .032, G, 'metal', seg=5)
    K.slab(HIP, [(math.cos(t) * .2 * (1 if i % 2 else .82), math.sin(t) * .2 * (1 if i % 2 else .82)) for i, t in enumerate([2 * math.pi * i / 16 for i in range(16)])], .07, G, 'metal', T(0, -.66, -.62), bevel=.012, seg=1); K.ball(HIP, (0, -.66, -.66), (.09, .09, .05), R, 'metal')
    # しっぽ 9本：せなかへ おうぎに ひろがり、先は 狐火
    for i in range(9):
        t = (i - 4) / 4; a = R_(t * 98); L = 1.0 - .1 * abs(t) + (.05 if i % 2 else -.04); sx, sy = math.sin(a), math.cos(a); zz = .16 * (i % 2)
        P = cat([(sx * .14, -.74, .34), (sx * .52, -.72 + sy * .32, .92 + zz), (sx * 1.36 * L, -.6 + sy * 1.4 * L, 1.36 + zz), (sx * 2.2 * L, -.5 + sy * 2.36 * L, 1.24 + zz), (sx * 2.72 * L + t * .2, -.44 + sy * 3.02 * L + .1, .98 + zz), (sx * 2.82 * L + t * .5, -.3 + sy * 3.5 * L + .22, .74 + zz)], 4)
        n = len(P); rr = lambda u: .1 + .27 * math.sin(math.pi * min(1, u * 1.02) ** 1.25) ** .8; k = 15
        K.tube(HIP, P[:k + 1], [rr(q / (n - 1)) for q in range(k + 1)], lambda c, nn: lerp(lerp(B3, B2, .34 + nn.y * .3 - nn.z * .22), rgb('6f8fd0'), max(0, (V((c.x, c.y + .7, 0)).length - 1.7) / 1.9) ** 1.6), 'fur', seg=11)
        for q, sd in ((8, 1), (10, -1), (12, 1), (13, -1)): d = (P[q + 1] - P[q]).normalized(); o = d.cross(V((0, 0, 1))).normalized() * sd; b = P[q] + o * rr(q / (n - 1)) * .78; K.horn(HIP, b, b + d * .52 + o * .16, .1, B1, 'fur', n=4, seg=5)
        e, d = P[k], (P[k + 1] - P[k - 1]).normalized(); u = d.orthogonal().normalized(); w = d.cross(u)
        for j in range(6): h = 2 * math.pi * j / 6; o = u * math.cos(h) + w * math.sin(h); K.horn(HIP, e - d * .16 + o * rr(.75) * .72, e + d * .3 + o * rr(.75) * .98, .1, B1, 'fur', n=3, seg=5)
        K.tube(HIP, [e - d * .1] + P[k:], [.14] + [.27, .25, .2, .13, .07, .01][:n - k], 1, seg=8, neon=True)
        for sd in (1, -1): o = d.cross(V((0, 0, 1))).normalized() * sd; K.horn(HIP, e + d * .1 + o * .14, e + d * .56 + o * .34, .1, 1, neon=True, bend=tuple(o * .06), n=4, seg=6)
    # うで・ながい つめ
    arm(K, f, 'fur', 1.0, 1.05, tris=520); [K.horn(LA, (1.72, -.1 - i * .2, .12), (1.98, -.34 - i * .2, .3), .12, B1, 'fur', n=3) for i in range(3)]; K.loft(LA, [(-.14, .34, .36, 1.5, 0), (-.4, .37, .39, 1.51, 0), (-.78, .29, .3, 1.5, 0)], lac, 'metal', seg=16)
    for y, r in ((-.14, .35), (-.78, .3)): K.ring(LA, (1.5, y, 0), r, .04, G, seg=18)
    K.gem(LA, (1.83, -.44, -.06), (1, .2, -.2), .16, .11, R, 'metal', n=6); clawhand(K, f, 'fur', G, ln=.58, s=1.18, tris=700)
    for j, (sx, sy, rz) in enumerate(((1.5, 1.1, 68), (1.86, .92, 38), (2.0, .66, 14), (2.05, .4, 6))):
        m = T(sx, sy, 0, 0, 0, rz) @ T(0, 0, 0, 0, 90, 0); w = .5 + j * .03; K.slab(UA, [(-w, .15), (w, .15), (w + .04, -.15), (-w - .04, -.15)], .08, lac, 'metal', m, bevel=.025); K.tube(UA, [m @ V((z, -.15, .02)) for z in (-w - .04, 0, w + .04)], .04, G, 'metal', seg=6); [K.box(UA, tuple(m @ V((z, .02, .05))), (.05, .2, .09), R, 'cloth', rot=(0, 0, rz), bevel=.008) for z in (-.3, 0, .3)]
    # けものの 足
    leg(K, f, 'fur', 1.08, 1.0, tris=560); K.loft(LL, [(-1.98, .31, .33, .5, .02), (-2.2, .35, .37, .5, .02), (-2.62, .27, .29, .5, .02)], lac, 'metal', seg=16); K.ring(LL, (.5, -2.0, .02), .32, .04, G, seg=18); K.ring(LL, (.5, -2.62, .02), .28, .04, G, seg=18); K.gem(LL, (.5, -2.04, -.28), (0, 1, -.5), .4, .1, G, 'metal'); [K.horn(LL, (.5 + x, -2.3, .3), (.5 + x * 1.6, -2.0, .62), .1, B1, 'fur', n=3) for x in (-.12, .12)]
    K.ball(FOOT, (.5, -2.84, -.14), (.32, .19, .46), f, 'fur'); [(K.ball(FOOT, (.5 + i * .19, -2.86, -.5), (.12, .12, .16), f, 'fur', u=10, v=7), K.horn(FOOT, (.5 + i * .2, -2.84, -.6), (.5 + i * .23, -2.97, -.92), .07, G, 'metal', bend=(0, .06, 0))) for i in (-1, 0, 1)]
    # 顔：とがった 鼻づら・大きな 耳・金の 目・赤い くまどり・金の きば
    K.ball(HEAD, (0, 1.68, 0), (.52, .47, .5), f, 'fur', u=20, v=14)
    for x in (1, -1): K.ball(HEAD, (x * .28, 1.52, -.2), (.3, .24, .32), f, 'fur', rot=(0, x * 20, x * 10)); K.tube(HEAD, [(x * .26, 1.86, -.02), (x * .38, 2.24, .02), (x * .5, 2.62, .04)], [.27, .22, .08], f, 'fur', seg=10, flatz=.6)
    K.tube(HEAD, [(0, 1.62, -.3), (0, 1.55, -.62), (0, 1.5, -.92), (0, 1.5, -1.1)], [.33, .235, .16, .1], f, 'fur', seg=14, flatz=.86); K.fuse(HEAD, 1500, .032, 2)
    K.ball(HEAD, (0, 1.55, -1.14), (.1, .075, .07), B3, 'metal', u=12, v=8); K.tube(HEAD, [(0, 1.36, -.28), (0, 1.29, -.6), (0, 1.31, -.9)], [.22, .15, .06], S2, 'fur', seg=10, flatz=.55)
    for x in (1, -1):
        K.slab(HEAD, [(x * .3, 1.98), (x * .49, 2.02), (x * .5, 2.56)][::x], .04, R2, 'cloth', T(0, 0, -.13, 0), bevel=.008, seg=1); K.horn(HEAD, (x * .47, 2.5, .04), (x * .56, 2.92, .1), .1, B1, 'fur', n=4)
        K.slab(HEAD, [(x * .08, -.06), (x * .22, -.075), (x * .4, .1), (x * .2, .065)][::x], .1, 1, 'metal', T(0, 1.72, -.44, 0, 0, 0), bevel=.004, seg=1, neon=True)
        for q in ([(x * .06, 1.88, -.5), (x * .24, 1.88, -.46), (x * .48, 2.02, -.2)], [(x * .3, 1.62, -.46), (x * .44, 1.6, -.34), (x * .6, 1.7, -.08)], [(x * .24, 1.52, -.56), (x * .42, 1.46, -.4), (x * .58, 1.46, -.12)]): K.tube(HEAD, cat(q, 3), [.02, .05, .06, .06, .05, .035, .008], R, 'cloth', seg=6)
        [K.horn(HEAD, (x * .42, 1.62 - i * .16, -.02 + i * .06), (x * (.94 - i * .08), 1.5 - i * .26, .22 + i * .06), .15, lerp(B1, S2, i * .3), 'fur', bend=(x * .04, .06, 0), n=4) for i in range(3)]
        K.horn(HEAD, (x * .11, 1.42, -.92), (x * .12, 1.1, -.98), .055, G, 'metal', bend=(0, 0, -.05)); K.horn(HEAD, (x * .16, 1.42, -.7), (x * .17, 1.25, -.72), .04, G, 'metal', n=3)
    K.slab(HEAD, [(0, .2), (.1, 0), (0, -.17), (-.1, 0)], .06, R, 'metal', T(0, 1.98, -.45, 28), bevel=.012, seg=1); [K.horn(HEAD, (x * .1, 2.02 - i * .06, .2 + i * .14), (x * .22, 1.9 - i * .3, .86 + i * .06), .18, B1, 'fur', bend=(0, .16, 0)) for x in (1, 0, -1) for i in range(3)]


SBOSS = {'bastion': (bastion, 'ff9a2e'), 'tesla': (tesla, '8fdcff'), 'tempest': (tempest, '7ff0ff'), 'rotwood': (rotwood, 'c8ff3a'), 'scrapking': (scrapking, 'ffb52e'), 'meltdown': (meltdown, 'ff7a1a'),
         'rapidzero': (rapidzero, '4ff0ff'), 'mistral': (mistral, 'fff27a'), 'astral': (astral, 'a8f0ff'), 'eclipse': (eclipse, 'ffd56a'), 'nullomega': (nullomega, 'ff2f3a'),
         'timebell': (timebell, '7dffc0'), 'tsuchigumo': (tsuchigumo, 'c86bff'), 'kyubi': (kyubi, '4aa0ff')}
