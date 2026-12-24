"""ビーストの 特別アバター「アヒルの着ぐるみ」。g_duck … ふだん（じぶんの 顔が 見える フード）、duck … 変身中の 全身（ニワトリの 着ぐるみ）"""
from chars import *
from evo2 import sheet

Y, Y2, OR, OR2, CR, BK, WH, PK, SK, RD, RD2 = [rgb(h) for h in ('ffd23a', 'f0a81c', 'ff8a1e', 'dc6410', 'fff4d6', '17131a', 'ffffff', 'ff9a9a', '58b8ee', 'ef3434', 'b81c26')]
HW, HW2, BE = rgb('fffaf0'), rgb('dccfb8'), rgb('ffb81f')
soft = lambda a, b: (lambda c, n: lerp(a, b, n.y * .5 + .6))
yel, whi, ora = soft(Y2, Y), soft(HW2, HW), soft(OR2, OR)


def eye(K, x, y, z, r, lid, turn=14, droop=17):
    """小さな 垂れ目：外がわが 下がった 黒い だ円 ＋ 白い ひかり ＋ うすい まぶた"""
    for s in (1, -1):
        n = V((s * math.sin(math.radians(turn)), .1, -math.cos(math.radians(turn)))); t = V((math.cos(math.radians(turn)), 0, s * math.sin(math.radians(turn)))); c = V((s * x, y, z))
        K.ball(HEAD, c, (r * 1.08, r, r * .55), BK, 'skin', rot=(0, s * -turn, s * -droop), u=18, v=12)
        K.ball(HEAD, c + n * r * .46 - t * r * .28 + V((0, r * .22, 0)), (r * .27, r * .27, r * .16), WH, 'skin', rot=(0, s * -turn, 0))
        K.ball(HEAD, c + V((s * r * .16, r * .98, 0)) - n * r * .12, (r * 1.3, r * .34, r * .56), lid, 'cloth', rot=(0, s * -turn, s * -droop * 1.15), u=16, v=10)


def cheek(K, x, y, z, r, turn=34):
    for s in (1, -1): K.ball(HEAD, (s * x, y, z), (r, r * .66, r * .3), PK, 'cloth', rot=(0, s * -turn, 0))


def hood(K, c, r, o, a, b, col, rim, th=.09):
    """丸い フード。o … 顔の あなの 高さ、a・b … あなの よこ・たて（半分）"""
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=28, radius=1); bm.transform(Matrix.Translation(V(c)) @ Matrix.Diagonal((*r, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    d = lambda v: ((v.co.x - 0) / a) ** 2 + ((v.co.y - o) / b) ** 2
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.co.z < c[2] and d(v) < 1) or v.co.y < 1.06], context='VERTS')
    # あなの ふちを なめらかな だ円に よせる
    for v in bm.verts:
        if v.is_boundary and v.co.z < c[2] and v.co.y > 1.1:
            k = d(v) ** .5; v.co.x /= k; v.co.y = o + (v.co.y - o) / k; q = 1 - (v.co.x / r[0]) ** 2 - ((v.co.y - c[1]) / r[1]) ** 2; v.co.z = c[2] - r[2] * max(.02, q) ** .5
    h = K.add(HEAD, bm, col, 'cloth'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = th; K.apply(h); K.paint(h, col)
    P = []
    for i in range(37):
        t = math.radians(i * 10); x, y = math.cos(t) * a, o + math.sin(t) * b; q = 1 - (x / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2; P.append((x, y, c[2] - r[2] * max(.02, q) ** .5 - .01))
    K.tube(HEAD, P, .065, rim, 'cloth', seg=8)


def plump(K, col, belly):
    """ぽてっと した 下ぶくれの からだ・みじかい うで・もこもこの あし（アヒルと ニワトリで おなじ）"""
    K.loft(CHEST, [(1.12, .4, .38), (.98, .66, .6), (.62, .9, .8, 0, -.02), (.15, 1.1, .98, 0, -.05), (-.35, 1.24, 1.1, 0, -.08), (-.8, 1.27, 1.12, 0, -.08), (-1.05, 1.2, 1.05, 0, -.06)], col, 'cloth', seg=36, sub=3)
    K.ball(CHEST, (0, -.22, -.56), (.9, .86, .68), belly, 'cloth', rot=(6, 0, 0), u=36, v=22)
    K.loft(HIP, [(-1.62, .3, .3), (-1.56, .66, .58), (-1.36, 1.0, .88, 0, -.02), (-1.05, 1.18, 1.03, 0, -.05), (-.7, 1.2, 1.06, 0, -.06)], col, 'cloth', seg=36, sub=3)
    # うで：つけね から さき まで まるい つばさ（少し ひらく）
    K.loft(UA, [(1.0, .2, .24, 1.12, 0), (.88, .36, .42, 1.2, 0), (.5, .43, .5, 1.4, 0), (.08, .43, .5, 1.56, 0), (-.16, .36, .42, 1.62, 0)], col, 'cloth', seg=22)
    K.loft(LA, [(.2, .3, .36, 1.55, 0), (.05, .42, .5, 1.6, 0), (-.35, .46, .56, 1.68, 0), (-.72, .43, .52, 1.72, 0), (-.9, .3, .38, 1.72, 0)], col, 'cloth', seg=22)
    K.ball(HAND, (1.72, -.94, 0), (.36, .36, .47), col, 'cloth')
    for z, l in ((-.27, .27), (0, .36), (.27, .27)): K.ball(HAND, (1.72, -1.12 - l * .3, z), (.24, l, .2), col, 'cloth', rot=(z * -34, 0, 0))
    K.ball(HAND, (1.4, -1.0, -.34), (.15, .25, .16), col, 'cloth', rot=(18, 0, -22)); K.fuse(HAND, 900, .034, 4)
    K.loft(UL, [(-.9, .34, .36, .5, 0), (-1.1, .52, .56, .53, 0), (-1.6, .56, .6, .57, 0), (-1.95, .5, .54, .57, 0), (-2.08, .34, .38, .56, 0)], col, 'cloth', seg=22)
    K.loft(LL, [(-1.76, .4, .42, .56, 0), (-2.0, .53, .56, .57, 0), (-2.3, .53, .56, .57, 0), (-2.55, .42, .45, .56, 0), (-2.62, .26, .28, .56, 0)], col, 'cloth', seg=22)


def paddle(K, col, web=True):
    """まるい 足。web … 水かき（アヒル）、なければ 3本ゆび（ニワトリ）"""
    K.loft(LL, [(-2.5, .23, .23, .56, 0), (-2.86, .25, .25, .56, 0)], col, 'cloth')
    K.ball(FOOT, (.56, -2.82, .02), (.32, .22, .34), col, 'cloth')
    if web:
        K.ball(FOOT, (.58, -2.9, -.42), (.5, .12, .6), col, 'cloth', u=24, v=12)
        for x, z in ((-.3, -.82), (0, -.96), (.3, -.82)): K.ball(FOOT, (.58 + x, -2.9, z), (.19, .13, .2), col, 'cloth'); K.tube(FOOT, [(.57, -2.76, -.1), (.58 + x * .6, -2.79, -.5), (.58 + x, -2.86, z)], [.12, .09, .08], col, 'cloth', seg=8)
    else:
        for x, z in ((-.32, -.56), (0, -.78), (.32, -.56)): K.tube(FOOT, [(.56, -2.84, 0), (.56 + x * .6, -2.85, z * .55), (.56 + x, -2.88, z)], [.2, .19, .17], col, 'cloth', seg=10); K.ball(FOOT, (.56 + x, -2.88, z), (.18, .14, .19), col, 'cloth')
        K.ball(FOOT, (.56, -2.88, .36), (.15, .13, .2), col, 'cloth')
    K.fuse(FOOT, 1100, .03, 3)


def g_duck(K):
    # フード：上に くちばしと 目。じぶんの 顔は あなから 見える
    c, r = (0, 1.92, .1), (1.14, 1.06, 1.0)
    hood(K, c, r, 1.56, .62, .47, yel, CR)
    K.ball(HEAD, (0, 2.2, -.98), (.5, .13, .36), ora, 'cloth', rot=(-10, 0, 0), u=26, v=14); K.ball(HEAD, (0, 2.27, -.86), (.27, .17, .26), ora, 'cloth', u=20, v=12)
    K.ball(HEAD, (0, 2.09, -.93), (.38, .09, .28), OR2, 'cloth', u=20, v=10)
    for s in (1, -1): K.ball(HEAD, (s * .08, 2.4, -.98), (.03, .02, .04), OR2, 'cloth')
    eye(K, .56, 2.35, -.71, .135, yel, 30); cheek(K, .84, 2.08, -.56, .19, 54)
    for x, h, b in ((0, .46, -.2), (.11, .32, -.12), (-.11, .34, -.14)): K.tube(HEAD, [(x * .5, 2.88, .08), (x * 1.3, 2.9 + h * .5, .12), (x * 1.9, 2.9 + h * .86, .06), (x * 2, 2.9 + h, .06 + b)], [.13, .12, .09, .03], yel, 'cloth', seg=10)
    plump(K, yel, soft(rgb('ead9b0'), CR))
    K.ring(CHEST, (0, 1.02, 0), .64, .15, soft(rgb('ead9b0'), CR), 'cloth', seg=30, rs=8)
    for s in (1, -1): K.ball(CHEST, (s * .27, .74, -.88), (.27, .2, .12), SK, 'cloth', rot=(0, s * -14, s * 16), u=16, v=10)
    K.ball(CHEST, (0, .74, -.93), (.11, .12, .1), rgb('3b96d0'), 'cloth')
    # しっぽ：ぷりっと 上むき
    K.ball(HIP, (0, -.82, .98), (.5, .4, .42), yel, 'cloth', rot=(-20, 0, 0))
    for x, h in ((0, .46), (.2, .3), (-.2, .3)): K.tube(HIP, [(x, -.8, 1.05), (x * 1.3, -.66 + h * .4, 1.34), (x * 1.5, -.7 + h, 1.46), (x * 1.5, -.62 + h * 1.25, 1.42)], [.26, .22, .14, .05], yel, 'cloth', seg=10)
    paddle(K, ora)


def duck(K):
    # あたま：まんまるで 大きい。赤い とさか・小さな くちばし・ほっぺ
    K.ball(HEAD, (0, 1.95, .02), (1.12, 1.02, 1.0), whi, 'cloth', u=36, v=24)
    for z, y, r in ((-.44, 2.92, .22), (-.06, 3.04, .3), (.36, 2.92, .23)): K.ball(HEAD, (0, y, z), (.19, r * 1.1, r), soft(RD2, RD), 'cloth', u=18, v=12)
    K.ball(HEAD, (0, 1.88, -1.02), (.27, .17, .28), soft(OR, BE), 'cloth', rot=(12, 0, 0), u=20, v=12); K.ball(HEAD, (0, 1.76, -.96), (.19, .1, .22), OR2, 'cloth', rot=(8, 0, 0))
    for s in (1, -1): K.ball(HEAD, (s * .1, 1.54, -.96), (.13, .2, .1), soft(RD2, RD), 'cloth', rot=(0, 0, s * 10))
    eye(K, .52, 2.0, -.85, .135, whi, 28); cheek(K, .74, 1.74, -.74, .2, 44)
    plump(K, whi, soft(rgb('ecd6a2'), rgb('fff0c6')))
    # えりの 赤い スカーフと 金の すず
    K.ring(CHEST, (0, 1.0, 0), .68, .17, soft(RD2, RD), 'cloth', seg=30, rs=8, rot=(4, 0, 0)); K.ball(CHEST, (0, .84, -.86), .17, BE, 'metal'); K.box(CHEST, (0, .8, -1.02), (.2, .035, .05), BK, 'skin', bevel=.01)
    # せなかの ファスナー
    b = K.surf(CHEST, 0); K.vein(CHEST, [(0, .8, 1), (0, .3, 1.2), (0, -.2, 1.3), (0, -.9, 1.3)], .045, rgb('9aa0ac'), neon=False, bvh=b, lift=.0, kind='metal', taper=False)
    # しっぽ：まるい 羽が ふんわり
    for x, h, l, c in ((0, 1.25, .62, RD), (.3, .98, .7, rgb('2f9be0')), (-.3, .98, .7, rgb('2f9be0')), (.5, .58, .72, BE), (-.5, .58, .72, BE)):
        P = [V((x * .3, -.85, .9)).lerp(V((x * 1.5, -.85 + h, .95 + l)), t / 7) + V((0, .16 * math.sin(t / 7 * 3.14), .1 * math.sin(t / 7 * 3.14))) for t in range(8)]
        K.tube(HIP, P, [.16, .2, .24, .27, .28, .25, .18, .05], soft(tuple(v * .62 for v in c), c), 'cloth', seg=12, flatz=.62)
    paddle(K, soft(OR, BE), False)


DUCK = {'g_duck': (g_duck, 'ffe98a'), 'duck': (duck, 'ffe98a')}
