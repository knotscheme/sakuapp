"""ビーストの 特別アバター「アヒルの着ぐるみ」。g_duck … ふだん（あたままで ぜんぶ おおう）、duck … 変身中の 全身（ニワトリの 着ぐるみ）"""
from chars import *
from evo2 import sheet

Y, Y2, OR, OR2, CR, BK, WH, PK, SK, RD, RD2 = [rgb(h) for h in ('ffdf70', 'eeb440', 'ff8a1e', 'dc6410', 'fff4d6', '17131a', 'ffffff', 'ff9a9a', '58b8ee', 'ef3434', 'b81c26')]
HW, HW2, BE = rgb('fffaf0'), rgb('dccfb8'), rgb('ffb81f')
soft = lambda a, b: (lambda c, n: lerp(a, b, n.y * .5 + .6))
yel, whi, ora = soft(Y2, Y), soft(HW2, HW), soft(OR2, OR)


def eye(K, x, y, r, droop=26):
    """小さな 垂れ目：外がわが 下がった 黒い だ円 と 小さな ひかり だけ（かざりは つけない）"""
    for s in (1, -1):
        d = .02; z = front(x, y); n = V(((z - front(x + d, y)) / d * -s * -1, 0, -1)); n.x = s * abs(n.x); n.normalize(); a = math.degrees(math.atan2(n.x, -n.z)); c = V((s * x, y, z))
        K.ball(HEAD, c, (r * 1.18, r * .84, r * .42), BK, 'skin', rot=(0, -a, s * -droop), u=20, v=14)
        K.ball(HEAD, c + n * r * .4 + V((-r * .22, r * .26, 0)), (r * .27, r * .27, r * .2), WH, 'skin', rot=(0, -a, 0), u=10, v=7)


def cheek(K, x, y, z, r, turn=34):
    for s in (1, -1): K.ball(HEAD, (s * x, y, z), (r, r * .66, r * .3), PK, 'plush', rot=(0, s * -turn, 0))


# あたま：たて長の ドーム（下は そのまま からだへ なだらかに つながる）。CY から 上が 丸い 屋根
CY, TOP, RX, RZ, LOW = 1.66, 1.3, 1.2, 1.08, .7


def wide(y):   # 高さごとの ふとさ（0〜1.07）
    return max(0, 1 - ((y - CY) / TOP) ** 2) ** .5 if y > CY else 1 - .1 * min(1, (CY - y) / .95) ** 2


def front(x, y):   # 顔の 面の z
    return .02 - RZ * max(.01, wide(y) ** 2 - (x / RX) ** 2) ** .5


def dome(K, col, hole=None, rim=None, th=.09):
    """hole … (高さ, よこ, たて) 顔の あな"""
    bm = bmesh.new(); R = []; n = 48; ys = [LOW - .02, LOW + .05] + [LOW + .14 + i * (CY - LOW - .14) / 11 for i in range(12)] + [CY + TOP * math.sin(math.radians(a)) for a in range(6, 90, 6)]
    for k, y in enumerate(ys):
        w = wide(y) * ((.86, .97)[k] if k < 2 else 1); R.append([bm.verts.new((math.cos(t) * RX * w, y, .02 + math.sin(t) * RZ * w)) for t in [i / n * math.tau for i in range(n)]])
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    t = bm.verts.new((0, CY + TOP, .02))
    for i in range(n): bm.faces.new((R[-1][i], R[-1][(i + 1) % n], t))
    if hole:
        o, a, b = hole; d = lambda v: ((v.co.x / a) ** 2 + ((v.co.y - o) / b) ** 2) ** .5
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < 0 and d(v) < 1], context='VERTS')
        for v in bm.verts:
            if v.is_boundary and v.co.z < 0 and v.co.y > LOW + .1: k = d(v); v.co.x /= k; v.co.y = o + (v.co.y - o) / k; v.co.z = front(v.co.x, v.co.y)
    else: bm.faces.new(R[0])
    h = K.add(HEAD, bm, col, 'plush')
    if hole:
        m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = th; K.apply(h); K.paint(h, col)
        P = [(math.cos(q) * a, o + math.sin(q) * b, front(math.cos(q) * a, o + math.sin(q) * b) - .01) for q in [math.radians(i * 10) for i in range(37)]]; K.tube(HEAD, P, .06, rim, 'plush', seg=8)


def plump(K, col):
    """ぽてっと した まるい からだ・つるんと した みじかい 手足（アヒルと ニワトリで おなじ）"""
    K.loft(CHEST, [(1.05, .6, .55), (1.0, .9, .84), (.8, 1.03, .96, 0, .01), (.4, 1.08, 1.0), (-.1, 1.2, 1.1, 0, -.04), (-.65, 1.32, 1.2, 0, -.08), (-1.15, 1.24, 1.12, 0, -.07), (-1.55, .92, .82, 0, -.04), (-1.74, .4, .36, 0, -.02)], col, 'plush', seg=40, sub=3)
    K.loft(HIP, [(-1.58, .3, .3), (-1.5, .7, .62), (-1.1, 1.02, .9), (-.7, 1.02, .9), (-.5, .7, .6)], col, 'plush', seg=24)
    # うで：1まいの なめらかな つばさ（しずくの 形）。先だけ 3つの 丸い 羽に わかれる
    def pl(part, y, z, ln, w, t, lean=0, x=0): K.ball(part, (1.4 - y * .24 + z * .5 + x, y, z), (t, ln, w), col, 'plush', rot=(lean, 30, 14), u=26, v=18)
    pl(UA, .42, .0, .66, .4, .27, 4, -.04); pl(UA, .06, .05, .5, .46, .24)
    pl(LA, -.2, .06, .68, .53, .235); pl(LA, -.5, .1, .5, .54, .2)
    pl(HAND, -.82, .08, .46, .52, .19); pl(HAND, -1.08, .4, .4, .2, .15, -22); pl(HAND, -1.2, .1, .44, .2, .15, -8); pl(HAND, -1.18, -.2, .44, .2, .15, 5)
    for p, n in ((UA, 700), (LA, 800), (HAND, 1100)): K.fuse(p, n, .032, 6)
    # あし：ふとももから くるぶしまで 1本の つるんとした つつ（ひざの つぎ目を 見せない）
    K.loft(UL, [(-.9, .36, .38, .5, 0), (-1.1, .5, .53, .51, 0), (-1.6, .492, .522, .52, 0), (-2.02, .482, .512, .52, 0), (-2.2, .4, .43, .52, 0), (-2.32, .2, .22, .52, 0)], col, 'plush', seg=26)
    K.loft(LL, [(-1.6, .2, .22, .52, 0), (-1.72, .4, .43, .52, 0), (-1.9, .484, .514, .52, 0), (-2.1, .486, .516, .52, 0), (-2.5, .47, .5, .52, 0), (-2.72, .42, .45, .52, 0), (-2.82, .25, .27, .52, 0)], col, 'plush', seg=26)


def paddle(K, col, w=1):
    """ぺたぺた 歩く 大きめの 平たい 足。さきが 3つに ゆるく わかれる"""
    K.ball(FOOT, (.55, -2.84, .02), (.46, .17, .48), col, 'plush', u=24, v=12); K.ball(FOOT, (.6, -2.88, -.42), (.56 * w, .14, .62), col, 'plush', u=26, v=12)
    for x, z in ((-.35, -.84), (.02, -.98), (.38, -.82)): K.ball(FOOT, (.6 + x * w, -2.885, z), (.23 * w, .14, .24), col, 'plush')
    K.fuse(FOOT, 1000, .032, 4)


def g_duck(K):
    # あたまも ぜんぶ おおう（じぶんの 顔は 出ない）。ひらたい くちばし・小さな 垂れ目・ほっぺ
    dome(K, yel)
    z = front(0, 1.6); K.ball(HEAD, (0, 1.6, z - .05), (.36, .1, .27), ora, 'plush', rot=(-8, 0, 0), u=26, v=14); K.ball(HEAD, (0, 1.66, z + .0), (.18, .12, .19), ora, 'plush', u=20, v=12)
    K.ball(HEAD, (0, 1.52, z - .01), (.26, .07, .21), OR2, 'plush', u=20, v=10)
    eye(K, .6, 1.7, .1); cheek(K, .82, 1.47, front(.82, 1.47) + .02, .16, 46)
    for x, h, b in ((0, .34, -.14), (.1, .22, -.08), (-.1, .24, -.1)): K.tube(HEAD, [(x * .5, 2.86, .06), (x * 1.3, 2.93 + h * .5, .1), (x * 1.9, 2.93 + h * .86, .05), (x * 2, 2.93 + h, .05 + b)], [.13, .12, .09, .03], yel, 'plush', seg=10)
    plump(K, yel)
    for s in (1, -1): K.ball(CHEST, (s * .25, .66, -1.02), (.25, .18, .12), SK, 'plush', rot=(0, s * -14, s * 16), u=16, v=10)
    K.ball(CHEST, (0, .66, -1.07), (.1, .11, .1), rgb('3b96d0'), 'plush')
    # しっぽ：ぷりっと 上むきの しずく 1つ（からだから なめらかに 生える）
    B = [V((0, -1.08, .8)), V((0, -1.12, 1.55)), V((0, -.5, 1.62))]; P = [B[0] * (1 - t) ** 2 + B[1] * 2 * t * (1 - t) + B[2] * t * t for t in [i / 14 for i in range(15)]]
    K.tube(HIP, P, [.44 * max(.0, 1 - (i / 14) ** 2.2) ** .62 + .02 for i in range(15)], yel, 'plush', seg=22)
    paddle(K, ora)


def duck(K):
    # あたま：まんまるで 大きい。赤い とさか・小さな くちばし・ほっぺ
    dome(K, whi)
    for z, y, r in ((-.4, 2.9, .19), (-.06, 3.04, .26), (.32, 2.92, .2)): K.ball(HEAD, (0, y, z), (.18, r * 1.1, r), soft(RD2, RD), 'plush', u=18, v=12)
    z = front(0, 1.6); K.ball(HEAD, (0, 1.6, z - .03), (.18, .12, .2), soft(OR, BE), 'plush', rot=(12, 0, 0), u=20, v=12); K.ball(HEAD, (0, 1.53, z), (.12, .06, .14), OR2, 'plush', rot=(8, 0, 0))
    for s in (1, -1): K.ball(HEAD, (s * .065, 1.38, z - .0), (.085, .135, .07), soft(RD2, RD), 'plush', rot=(0, 0, s * 10))
    eye(K, .58, 1.68, .1); cheek(K, .8, 1.46, front(.8, 1.46) + .02, .16, 44)
    plump(K, whi)
    # くびの 赤い リボンと 金の すず
    P = [(math.cos(t) * 1.09, .7 + .07 * math.sin(t), math.sin(t) * 1.02) for t in [i / 40 * math.tau for i in range(41)]]; K.tube(CHEST, P, .075, soft(RD2, RD), 'plush', seg=8)
    K.ball(CHEST, (0, .52, -1.09), .15, BE, 'metal'); K.box(CHEST, (0, .48, -1.235), (.18, .03, .04), BK, 'skin', bevel=.01)
    # しっぽ：ふっくらした おしりから 丸い 羽が おうぎに ひらく
    K.ball(HIP, (0, -1.0, 1.02), (.56, .46, .42), whi, 'plush', rot=(-24, 0, 0), u=24, v=16)
    for a, l, z, c in ((0, 1.0, .0, RD), (34, .92, .05, rgb('2f9be0')), (-34, .92, .05, rgb('2f9be0')), (66, .8, .1, BE), (-66, .8, .1, BE)):
        q = math.radians(a); K.ball(HIP, (math.sin(q) * l * .55, -.92 + math.cos(q) * l * .62, 1.32 + z + math.cos(q) * .16), (.25, l * .6, .15), soft(tuple(v * .72 for v in c), c), 'plush', rot=(16, 0, -a), u=20, v=16)
    paddle(K, soft(OR, BE), .92)


def duckfx(K):
    """わざの 部品：たまご（われる）・小さな ひよこ・羽・うきわ"""
    sh = lambda c, n: lerp(rgb('e9d3b0'), rgb('fff8ea'), n.y * .4 + .62) if (math.sin(c.x * 9 + 2) * math.sin(c.y * 8) * math.sin(c.z * 9 + 1)) < .55 else rgb('e8b98a')
    def egg(part, cut=0):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=36, v_segments=28, radius=1); bm.transform(Matrix.Rotation(math.pi / 2, 4, 'X'))
        if cut:
            z = lambda v: .06 + .15 * (1 - abs((math.atan2(v.co.z, v.co.x) / math.tau * 9) % 1 * 2 - 1) * 2)   # ぎざぎざ
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.co.y - z(v)) * cut < -.055], context='VERTS')
            for v in bm.verts:
                if v.is_boundary: v.co.y = z(v)
        for v in bm.verts: k = 1 - .2 * max(0, v.co.y); v.co.x *= .78 * k; v.co.z *= .78 * k; v.co.y *= 1.02
        h = K.add(part, bm, sh, 'plush')
        if cut: m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .07; K.apply(h); K.paint(h, sh)
    egg('Egg'); egg('EggA', -1); egg('EggB', 1)
    # 小さな ひよこ（おもちゃ みたいに まるい）
    P = 'Chick'; K.ball(P, (0, 0, 0), (.8, .74, .78), yel, 'plush', u=28, v=20); K.ball(P, (0, .5, -.06), (.66, .62, .62), yel, 'plush', u=28, v=20)
    for s in (1, -1): K.ball(P, (s * .27, .58, -.58), (.075, .085, .05), BK, 'skin', u=12, v=8); K.ball(P, (s * .4, .42, -.52), (.1, .07, .05), PK, 'plush', rot=(0, -s * 36, 0)); K.ball(P, (s * .8, .02, .04), (.13, .34, .3), yel, 'plush', rot=(20, 0, s * 24)); K.ball(P, (s * .3, -.72, -.14), (.22, .09, .3), ora, 'plush')
    K.ball(P, (0, .46, -.68), (.17, .075, .16), ora, 'plush'); K.ball(P, (0, .1, .78), (.16, .16, .22), yel, 'plush', rot=(-40, 0, 0)); K.ball(P, (0, 1.14, 0), (.06, .16, .06), yel, 'plush')
    # 羽
    for P, c0, c1 in (('Feather', rgb('ffd445'), rgb('fff3a8')), ('FeatherW', rgb('dfe8f4'), WH)):   # ふんわり まるい 羽（ひよこ・ニワトリ）
        col = lambda c, n, c0=c0, c1=c1: lerp(c0, c1, max(0, min(1, (c.y + .7) / 1.3)))
        K.loft(P, [(-.66, .03, .03, -.05, 0), (-.5, .2, .08, -.03, 0), (-.15, .36, .1, 0, 0), (.25, .37, .1, .04, 0), (.55, .29, .09, .1, 0), (.78, .17, .07, .19, 0), (.94, .03, .03, .3, 0)], col, 'plush', seg=22)
        for x, y, q in ((.27, -.36, -40), (-.27, -.3, 40)): K.ball(P, (x, y, 0), (.1, .2, .07), col, 'plush', rot=(0, 0, q), u=12, v=10)
        K.tube(P, [(-.2, -.98, 0), (-.08, -.66, 0), (0, 0, 0), (.06, .4, 0)], [.022, .034, .03, .012], rgb('fff6d8'), 'plush', seg=8)
    # うきわ（水玉）
    P = 'Ring'; K.ring(P, (0, 0, 0), 1, .27, SK, 'plush', seg=44, rs=14)
    for i in range(16):
        a = i / 16 * math.tau
        for u in ((.2, .18) if i % 2 else (.27, .0), (.13, -.23) if i % 2 else (.13, .235)): K.ball(P, (math.cos(a) * (1 + u[0]), u[1], math.sin(a) * (1 + u[0])), (.075, .075, .075), WH, 'plush', u=10, v=7)


def duckwave(K):
    """水の 部品：しずく・水の かんむり・水柱・水の 弧・足あと"""
    A1, A2, A3 = rgb('2f8fe8'), rgb('63c4ff'), rgb('eefaff')
    def wat(lo, hi): return lambda c, n: lerp(lerp(A1, A2, min(1, max(0, (c.y - lo) / (hi - lo) * 1.7))), A3, max(0, min(1, (c.y - lo) / (hi - lo) * 2.2 - 1.15)) * .95 + max(0, n.y) * .1)
    def grid(part, f, nu, nv, col, wrap=True, thick=0):
        bm = bmesh.new(); V_ = [[bm.verts.new(f(i / nu, j / nv)) for i in range(nu + (0 if wrap else 1))] for j in range(nv + 1)]
        for j in range(nv):
            for i in range(nu): i2 = (i + 1) % nu if wrap else i + 1; bm.faces.new((V_[j][i], V_[j][i2], V_[j + 1][i2], V_[j + 1][i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); h = K.add(part, bm, col, 'plush')
        if thick: m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = thick; m.offset = 0; K.apply(h); K.paint(h, col)
        return h
    # しずく
    grid('Drop', lambda u, v: V((math.cos(u * math.tau) * .5 * math.sin(math.pi * v) * (1 - .55 * v), -.6 + 1.5 * v ** 1.15, math.sin(u * math.tau) * .5 * math.sin(math.pi * v) * (1 - .55 * v))), 16, 12, wat(-1.4, .9))
    # かんむり（高さ 1・はんけい 1）
    N = 11
    def tip(a): return .55 + .45 * abs(math.cos(a * N / 2)) ** 1.6 * (.75 + .25 * math.sin(a * 3 + 1))
    def cr(u, v):
        a = u * math.tau; h = tip(a) * v; r = .8 + .42 * v ** 1.6 + .03 * math.sin(a * N); return V((math.cos(a) * r, h, math.sin(a) * r))
    grid('Crown', cr, 99, 10, wat(0, .95), thick=.07)
    for i in range(N): a = i * math.tau / N; r = 1.27; K.ball('Crown', (math.cos(a) * r, tip(a) + .13, math.sin(a) * r), (.085, .1, .085), A3, 'plush', u=10, v=8)
    # 水柱（高さ 2・上が もこもこ）
    def pl(u, v):
        a = u * math.tau; r = (.62 - .3 * v + .06 * math.sin(a * 5 + v * 9)) if v < .72 else (.4 + .42 * math.sin((v - .72) / .28 * math.pi) ** .7 + .09 * math.sin(a * 6)) * (1 if v < .999 else 0); return V((math.cos(a) * r, 2 * v, math.sin(a) * r))
    grid('Pillar', pl, 40, 26, wat(-.2, 2))
    for i in range(6): a = i * 1.047 + .3; K.ball('Pillar', (math.cos(a) * .72, 1.72 + .12 * math.sin(i * 2.3), math.sin(a) * .72), (.24, .22, .24), A3, 'plush', u=14, v=10)
    # 水の 弧（XY めん・はんけい 1、右が 頭）
    def ar(u, v):
        a = math.radians(-105 + 210 * u); k = math.sin(math.pi * min(1, u * 1.02)) ** .7; w = .05 + .3 * k * (.4 + .6 * u); r = 1 - w * (1 - v) + .05 * math.sin(u * 40) * v * k; return V((math.cos(a) * r, math.sin(a) * r, 0))
    col = lambda c, n: lerp(lerp(A1, A2, max(0, (math.hypot(c.x, c.y) - .62) / .22)), A3, max(0, min(1, (math.hypot(c.x, c.y) - .87) / .09)))
    grid('Arc', ar, 60, 5, col, wrap=False, thick=.12)
    for i, (d, r, s) in enumerate(((112, 1.02, .07), (122, .96, .05), (100, 1.12, .06), (84, 1.13, .045), (60, 1.14, .05), (30, 1.13, .04))): K.ball('Arc', (math.cos(math.radians(d)) * r, math.sin(math.radians(d)) * r, 0), (s, s, s), A3, 'plush', u=10, v=7)
    # 水かきの 足あと（XY めん）
    P = 'Web'
    for d, l in ((-34, .95), (0, 1.12), (34, .95)):
        q = math.radians(d); K.ball(P, (math.sin(q) * l * .5, math.cos(q) * l * .5, 0), (.2, l * .56, .09), ora, 'plush', rot=(0, 0, -d)); K.ball(P, (math.sin(q) * l, math.cos(q) * l, 0), (.2, .2, .1), ora, 'plush', u=14, v=10)
    K.ball(P, (0, .34, 0), (.42, .5, .07), rgb('ffb052'), 'plush'); K.ball(P, (0, -.16, 0), (.24, .26, .09), ora, 'plush')


DUCK = {'g_duck': (g_duck, 'ffe98a'), 'duck': (duck, 'ffe98a'), 'duckfx': (duckfx, 'ffe98a'), 'duckwave': (duckwave, '63c4ff')}
