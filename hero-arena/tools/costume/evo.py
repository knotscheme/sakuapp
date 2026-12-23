"""進化アバター（名前の うしろに 2）。もとの 11体の 形を 土台に、色を いれかえて 新しい 部品を 足す。
beast2 … 白銀の獣王 / flame2 … 蒼炎の魔人 / shadow2 … 深紅の死神"""
from gear import *
import chars, gear


class swap:
    """もとの デザインの rgb('…') を よみかえる"""
    def __init__(s, m): s.m = m
    def __enter__(s):
        s.o = chars.rgb; f = lambda h: s.o(s.m.get(h, h)); chars.rgb = gear.rgb = f
    def __exit__(s, *a): chars.rgb = gear.rgb = s.o


GOLD, IRON, BONE = rgb('e2a42e'), rgb('1a1e2b'), rgb('d9ccb0')
yz = lambda x, y, z, roll=0, yaw=90, tilt=0: Matrix.Translation((x, y, z)) @ Euler((math.radians(tilt), math.radians(yaw), 0)).to_matrix().to_4x4() @ Matrix.Rotation(math.radians(roll), 4, 'Z')


def plate(K, part, pts, M, th=.12, c=IRON, rim=GOLD, grow=1.13):
    """ふちどりの ある 装甲"""
    cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    K.slab(part, [(cx + (x - cx) * grow, cy + (y - cy) * grow) for x, y in pts], th * .7, rim, 'metal', M, bevel=.025); K.slab(part, pts, th * 1.5, c, 'metal', M, bevel=.035)


# ============================================================ 白銀の獣王
SILVER = {'343a48': 'aab6ca', '4a5163': 'e4ebf6', '566079': 'eef3fb', '191c25': '39425a', '1d2029': '39425a', '1a4f66': '2a4f8c'}


def mane(K, ys, r, big=1, n=13):
    """金の たてがみ：くびの まわりから 後ろへ ながれる"""
    G0, G1 = rgb('f2b93a'), rgb('b8701a')
    for q, y in enumerate(ys):
        for i in range(n):
            a = math.radians(-20 + 220 * i / (n - 1)); b = V((math.cos(a) * (r + q * .1), y, .02 + math.sin(a) * (r * .72 + q * .06))); ln = (.5 + .16 * (i % 2)) * big * (1 + .35 * max(0, math.sin(a)))
            c = lambda p, nn, b=b, ln=ln: lerp(G0, G1, (p - b).length / ln * .9)
            K.horn(CHEST, b, b + V((math.cos(a) * ln * .75, .2 - q * .2, .16 + math.sin(a) * ln)), .19 * big, c, 'fur', seg=5, n=4, bend=(0, .1, 0))


def kingwolf(K):
    with swap(SILVER): beast(K)
    mane(K, (1.0, .82, .62), .5)
    for i in range(6): K.horn(HEAD, (0, 2.06 - i * .13, .1 + i * .09), (0, 2.5 - i * .16, .62 + i * .1), .16, rgb('f2b93a'), 'fur', seg=5, n=4, bend=(0, .06, 0))
    # かんむりの ような ひたいあて
    plate(K, HEAD, [(-.2, -.04), (0, -.16), (.2, -.04), (.13, .12), (0, .36), (-.13, .12)], Matrix.Translation((0, 1.93, -.4)) @ Euler((.5, 0, 0)).to_matrix().to_4x4(), .08)
    # 黒と 金の よろい
    for x in (1, -1):
        plate(K, CHEST, [(-.34, .2), (.3, .26), (.4, 0), (.1, -.24), (-.3, -.16)][::x] if x > 0 else [(.34, .2), (-.3, .26), (-.4, 0), (-.1, -.24), (.3, -.16)][::-1], Matrix.Translation((x * .46, .55, -.62)) @ Euler((.12, x * -.28, 0)).to_matrix().to_4x4(), .11)
    K.gem(CHEST, (0, .5, -.66), (0, 0, -1), .2, .14, 1, neon=True, n=6)
    for i in range(3): y = 1.02 - i * .24; r = .44 + i * .06; K.loft(UA, [(y + .14, r * .72, r * .76, 1.5 + i * .03, 0, 3), (y, r, r * 1.04, 1.53 + i * .03, 0, 3), (y - .14, r * 1.06, r * 1.1, 1.55 + i * .03, 0, 3)], IRON, 'metal', seg=20, sub=2); K.ring(UA, (1.55 + i * .03, y - .14, 0), r * 1.05, .04, GOLD, seg=24)
    for i in range(3): K.horn(UA, (1.75 - i * .1, 1.0 - i * .02, (i - 1) * .3), (2.2 - i * .12, 1.55 - abs(i - 1) * .16, (i - 1) * .46 + .16), .15, GOLD, 'metal', bend=(.08, 0, 0), n=5, seg=6)
    K.loft(LA, [(-.02, .44, .46, 1.5, 0), (-.35, .42, .44, 1.5, 0), (-.66, .34, .36, 1.5, 0)], IRON, 'metal', seg=18); K.ring(LA, (1.5, -.03, 0), .45, .05, GOLD, seg=22); K.ring(LA, (1.5, -.66, 0), .35, .05, GOLD, seg=20)
    for i in range(3): K.horn(LA, (1.62, -.1 - i * .19, .36), (1.72, .06 - i * .2, .9 - i * .1), .11, GOLD, 'metal', n=4, seg=5)
    for y in (-.22, -.44): K.vein(LA, [(1.1, y + .06, -.5), (1.6, y, -.5), (2.0, y - .08, -.1)], .05, 1)
    plate(K, LL, [(-.2, .3), (0, .46), (.2, .3), (.17, -.3), (0, -.48), (-.17, -.3)], Matrix.Translation((.5, -2.2, -.36)), .1)
    K.loft(HIP, [(-.84, .74, .5), (-.66, .72, .5)], IRON, 'metal', seg=26, sub=1); K.ring(HIP, (0, -.66, 0), .7, .05, GOLD, rot=(0, 0, 0), seg=26)
    plate(K, HIP, [(-.2, .1), (.2, .1), (.16, -.34), (0, -.52), (-.16, -.34)], Matrix.Translation((0, -.86, -.54)), .08)


def g_kingwolf(K):
    with swap(SILVER): g_beast(K)
    mane(K, (1.02, .84), .66, 1.12, 11)
    for i in range(3): y = 1.08 - i * .26; r = .54 + i * .055; K.loft(UA, [(y + .16, r * .74, r * .74, 1.48 + i * .03, 0, 4), (y, r, r, 1.5 + i * .03, 0, 4), (y - .15, r * 1.07, r * 1.07, 1.52 + i * .03, 0, 4)], IRON, 'metal', seg=24, sub=2); K.ring(UA, (1.52 + i * .03, y - .15, 0), r * 1.06, .05, GOLD, seg=26)
    for i in range(3): K.horn(UA, (1.78 - i * .08, 1.05, (i - 1) * .36), (2.34 - i * .1, 1.72 - abs(i - 1) * .18, (i - 1) * .55 + .2), .19, GOLD, 'metal', bend=(.1, 0, 0), n=5, seg=6)
    K.loft(LA, [(-.36, .72, .74, 1.52, 0, 3), (-.78, .64, .66, 1.5, 0, 3)], IRON, 'metal', seg=22, sub=2); K.ring(LA, (1.52, -.35, 0), .72, .06, GOLD, seg=26); K.ring(LA, (1.5, -.78, 0), .64, .06, GOLD, seg=26)
    for i in range(3): K.horn(LA, (1.6, .1 - i * .24, .56), (1.7, .34 - i * .24, 1.2 - i * .12), .15, GOLD, 'metal', n=4, seg=5)
    # むねの 紋章
    for x in (1, -1): K.tube(CHEST, [(x * .92, .95, -.5), (x * .5, .7, -.58), (x * .2, .48, -.62)], [.1, .1, .08], IRON, 'metal', seg=6)
    plate(K, CHEST, [(-.36, .22), (0, .34), (.36, .22), (.26, -.14), (0, -.42), (-.26, -.14)], Matrix.Translation((0, .42, -.6)), .14); K.gem(CHEST, (0, .42, -.68), (0, 0, -1), .22, .16, 1, neon=True, n=6)
    # ひたいの かんむり
    K.loft(HEAD, [(1.98, .635, .645, 0, 0, 2.4), (2.1, .63, .64, 0, 0, 2.4)], GOLD, 'metal', seg=30, sub=1)
    for x, h in ((0, .42), (.24, .26), (-.24, .26)): K.slab(HEAD, [(-.12, 0), (.12, 0), (0, h)], .1, GOLD, 'metal', Matrix.Translation((x, 2.06, -.62)), bevel=.02)
    belt(K, IRON, GOLD)
    plate(K, LL, [(-.26, .3), (0, .48), (.26, .3), (.2, -.24), (0, -.42), (-.2, -.24)], Matrix.Translation((.5, -2.36, -.62)), .12)


# ============================================================ 蒼炎の魔人
AO = {'2a201d': '14161f', '46302a': '2d3242', '57281a': '15305c', '8c2a12': '14407e', 'd8481a': '2f86ec', '6e2010': '14264e', 'ff7a1a': '39b0ff', '5a2618': '1c2436', '201512': '0a0b12',
      'ffd62e': 'eafcff', 'ff7412': '35a6ff', 'd41c08': '1a30c8', '2c1d1a': '14161f', '7a2412': '12305e', 'c43c14': '2f86ec', '8a2c14': '1a4f96', 'f0b028': '9fb4cc'}
BL = (rgb('eafcff'), rgb('35a6ff'), rgb('1a30c8')); COAL = rgb('12141c')


def demonhorn(K, sc, x0, y0, z0, r):
    """まがった 魔人の つの：さきが 青く もえる"""
    for x in (1, -1):
        P = [V((x * (x0 + a * sc), y0 + b * sc, z0 + c * sc)) for a, b, c in ((0, 0, 0), (.26, .12, .04), (.46, .42, .1), (.44, .82, .12), (.26, 1.16, .02))]; Q = []
        for i in range(len(P) - 1): Q += [P[i].lerp(P[i + 1], t / 3) for t in range(3)]
        Q.append(P[-1]); n = len(Q) - 1; top = P[-1].y; cut = lambda p, nn, top=top, y0=y0: lerp(COAL, rgb('2f86ec'), ((p.y - y0) / (top - y0) - .45) * 1.5)
        K.tube(HEAD, Q, [r * (1 - i / n) ** .7 + .012 for i in range(n + 1)], cut, 'metal', seg=8)
        for j in (2, 4, 6): K.ring(HEAD, Q[j], r * (1 - j / n) ** .7 * 1.06, .022, rgb('9fb4cc'), rot=(20, 0, x * (-60 + j * 9)), seg=12, rs=4)


def bluedemon(K):
    with swap(AO): flame_(K)
    demonhorn(K, .95, .34, 1.9, -.1, .17)
    for i, (x, z, l) in enumerate(((0, .2, 1.25), (.2, .3, 1.0), (-.2, .3, 1.0), (0, .46, 1.0))): flame(K, HEAD, (x, 2.02 - (i == 3) * .15, z), (x * .5, .8, .85), l, .23, BL, (x * .3, .16, -.05))
    # こげた 重い よろい（割れ目から 青い 火）
    for x in (1, -1):
        for i in range(3): K.slab(CHEST, [(-.36 + i * .05, .13), (.36 - i * .05, .16), (.3 - i * .05, -.12), (-.28, -.15)], .12, COAL, 'rock', Matrix.Translation((x * (.47 - i * .06), .72 - i * .33, -.6 + i * .04)) @ Euler((.1, x * -.3, x * -.06)).to_matrix().to_4x4(), bevel=.04)
        for i in range(3): flame(K, CHEST, (x * (.22 + i * .26), .9 - i * .08, .4), (x * (.25 + i * .3), .75, .9), 1.05 - i * .1, .21, BL, (0, .12, 0))
    K.loft(UA, [(1.12, .26, .28, 1.5, 0), (.98, .5, .52, 1.54, 0), (.72, .58, .58, 1.58, 0), (.52, .54, .55, 1.6, 0)], COAL, 'rock', seg=9, flat=True)
    for i in range(4): a = i * 1.57 + .5; K.gem(UA, (1.6 + math.cos(a) * .3, .88, math.sin(a) * .3), (math.cos(a) * .6 + .35, 1, math.sin(a) * .7), .56, .13, COAL, 'rock')
    for i in range(3): flame(K, UA, (1.62 + (i - 1) * .18, .95, .1), ((i - 1) * .4 + .3, 1, .5), .85 + (i == 1) * .25, .17, BL)
    K.vein(UA, [(1.2, .95, -.4), (1.6, .78, -.6), (2.0, .62, -.3)], .05, 1)
    for i in range(3): K.gem(LA, (1.62, -.05 - i * .2, .28), (.25, .5, 1), .55 - i * .08, .13, COAL, 'rock')
    K.loft(HIP, [(-.86, .72, .5), (-.66, .7, .48)], COAL, 'metal', seg=26, sub=1); K.gem(HIP, (0, -.76, -.5), (0, 0, -1), .16, .15, 1, neon=True, n=6)


def g_bluedemon(K):
    with swap(AO): g_flame(K)
    demonhorn(K, 1.12, .46, 1.92, -.1, .21)
    for i in range(5): a = math.radians(-50 + 25 * i); flame(K, HEAD, (math.sin(a) * .3, 2.14, .16 + math.cos(a) * .22), (math.sin(a) * .7, .75, .8), .95 + (i == 2) * .4 - abs(i - 2) * .06, .2, BL, (0, .12, 0))
    for i in range(5): a = i * 1.257 + .3; K.gem(UA, (1.6 + math.cos(a) * .36, .95, math.sin(a) * .4), (math.cos(a) * .7 + .3, 1, math.sin(a) * .8), .62, .16, COAL, 'rock')
    for i in range(4): flame(K, UA, (1.6 + (i % 2) * .22, 1.02, -.24 + i * .16), (.35 + (i % 2) * .3, 1, .45), .85 + (i % 2) * .3, .19, BL)
    for x in (1, -1):   # せなかの 青い 炎の マント
        for i in range(4): flame(K, CHEST, (x * (.16 + i * .24), .95 - i * .08, .5), (x * (.2 + i * .25), .55 - i * .12, 1), 1.5 - i * .16, .25, BL, (0, .16, 0))
    for i in range(6): a = i * 1.047; flame(K, LA, (1.5 + math.cos(a) * .52, -.05, math.sin(a) * .52), (math.cos(a) * .4, 1, math.sin(a) * .4 + .2), .62 + (i % 2) * .2, .16, BL)
    for i in range(5): a = i * 1.257 + .2; flame(K, LL, (.5 + math.cos(a) * .48, -2.5, math.sin(a) * .48), (math.cos(a) * .35, 1, .4 + math.sin(a) * .3), .58 + (i % 2) * .16, .14, BL)


# ============================================================ 深紅の死神
AKA = {'1a1522': '130c11', '322842': '2b1c23', '7a3cc0': '8e1222', '5a2a86': '4c0b15', 'd78cff': 'ff9a6a', '8a2ee6': 'e01428', '2a0d4a': '34040a', 'c07aff': 'ff5a5a', '3a1660': '1e060a', '1f1829': '150d12', '3a2e4e': '33222a', '8a48d8': 'a01526', '2a0f48': '1a0508', '8c86a0': 'd9ccb0'}
BK, CR = rgb('130c11'), rgb('8e1222')


def cape(K, w, L, z0, back, th=.055):
    """すその やぶれた 1枚の マント"""
    bm = bmesh.new(); R = []; n, m = 14, 12
    for i in range(n + 1):
        t = i / n; row = []
        for j in range(m + 1):
            u = j / m * 2 - 1; cut = L * (1 - (.05 + .2 * abs(math.sin(j * 2.3 + .6))) * t ** 3); fold = .07 * math.sin(u * 9 + 1) * (.3 + t)
            row.append(bm.verts.new((u * w * (1 + .42 * t), 1.0 - cut * t - .1 * u * u * (1 - t), z0 - .22 * u * u * (1 - t) + back * t ** 1.4 + fold)))
        R.append(row)
    for a, b in zip(R, R[1:]):
        for j in range(m): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    c = lambda q, nn: lerp(BK, CR, (.3 - q.y) * .5); o = K.add(CHEST, bm, c, 'cloth'); q = o.modifiers.new('s', 'SOLIDIFY'); q.thickness = th; K.apply(o); K.paint(o, c)


def scythe(K, x, y, z, sc=1, yaw=62, part=CHEST):
    """せなかの 大鎌（よこから 見ても 形が わかる むき）"""
    M = yz(x, y, z, 0, yaw, 0) @ Matrix.Rotation(math.radians(16), 4, 'Z') @ Matrix.Diagonal((sc, sc, sc, 1)); p = lambda a, b: M @ V((a, b, 0))
    K.tube(part, [p(.1, -2.0), p(-.06, -1.0), p(.05, 0), p(-.03, 1.0), p(.04, 1.75)], .075 * sc, rgb('2a1a1c'), 'wood', seg=7)
    for b in (-1.95, -.5, .5, 1.55): K.ring(part, p(0, b), .1 * sc, .035 * sc, BONE, seg=10, rs=5)
    K.rock(part, p(.04, 1.7), .2 * sc, BONE, 'metal', npts=14)
    out = [(.05, 1.88), (-.5, 1.98), (-1.1, 1.82), (-1.62, 1.4), (-1.98, .72)]; inn = [(-1.52, 1.1), (-1.02, 1.42), (-.48, 1.54), (.05, 1.5)]
    K.slab(part, out + inn, .09, rgb('33242a'), 'metal', M, bevel=.02)
    e = [(-1.98, .72), (-1.52, 1.1), (-1.02, 1.42), (-.48, 1.54), (.0, 1.5)]
    K.slab(part, e + [(-.48, 1.65), (-1.05, 1.54), (-1.56, 1.22)], .125, 1, 'metal', M, bevel=0, neon=True)
    K.horn(part, p(.1, 1.72), p(.62, 1.95), .11 * sc, BONE, 'metal', bend=(0, .04, 0), n=4, seg=6)


def evofx(K):
    """わざで ふりまわす 大鎌（ひとつだけ）"""
    scythe(K, 0, 0, 0, 1, 0, 'Scythe')


def reaper(K):
    with swap(AKA): shadow(K)
    old = [o for o in K.objs[CHEST] if o['kind'] == 'cloth' and max(v.co.z for v in o.data.vertices) > 1]   # もとの 長い えりまきは はずす
    K.objs[CHEST] = [o for o in K.objs[CHEST] if o not in old]
    for o in old: bpy.data.objects.remove(o)
    # がいこつの 面
    K.slab(HEAD, [(-.3, .34), (0, .42), (.3, .34), (.38, .08), (.3, -.12), (.2, -.16), (.17, -.4), (0, -.46), (-.17, -.4), (-.2, -.16), (-.3, -.12), (-.38, .08)], .16, BONE, 'metal', Matrix.Translation((0, 1.68, -.44)) @ Euler((.06, 0, 0)).to_matrix().to_4x4(), bevel=.05)
    for x in (1, -1): K.slab(HEAD, [(-.13, .02), (.0, .1), (.13, .07), (.1, -.08), (-.06, -.1)][::x], .19, rgb('0a0508'), 'skin', Matrix.Translation((x * .17, 1.7, -.45)) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.01)
    K.slab(HEAD, [(-.05, -.05), (.05, -.05), (0, .08)], .2, rgb('0a0508'), 'skin', Matrix.Translation((0, 1.52, -.45)), bevel=.01)
    for i in range(5): K.box(HEAD, ((i - 2) * .062, 1.36, -.55), (.045, .13, .04), rgb('f4ecd8'), 'metal', bevel=.01)
    eyes(K, .17, 1.7, -.56, .075, .3, .06)
    # フード と ぼろぼろの マント
    f = lambda c, n: lerp(BK, rgb('2b1c23'), n.y * .4 + .3)
    K.loft(HEAD, [(1.02, .5, .5, 0, .06), (1.35, .56, .58, 0, .04), (1.75, .56, .6, 0, .02), (2.1, .42, .48, 0, .04), (2.3, .16, .24, 0, .12)], f, 'cloth', seg=22, arc=(125, 415), th=.06)
    K.horn(HEAD, (0, 2.2, .16), (0, 2.2, .86), .2, BK, 'cloth', bend=(0, .1, 0), n=5, seg=7)
    cape(K, .82, 3.0, .5, .72)
    # ほねの よろい
    for x in (1, -1):
        for i in range(4): y = .62 - i * .2; K.tube(CHEST, [(x * .06, y - .05, -.66 + i * .015), (x * .38, y + .02, -.68 + i * .02), (x * (.72 - i * .05), y + .1, -.44)], [.05, .06, .03], BONE, 'metal', seg=6)
    K.tube(CHEST, [(0, .78, -.62), (0, .3, -.7), (0, -.12, -.66)], [.07, .08, .05], BONE, 'metal', seg=6)
    for i in range(3): K.horn(UA, (1.6, .95 - i * .15, (i - 1) * .22), (2.14 - i * .08, 1.42 - i * .24, (i - 1) * .34 + .1), .15, BONE, 'metal', bend=(.06, .1, 0), n=6, seg=6)
    K.loft(UA, [(1.08, .24, .26, 1.5, 0), (.94, .46, .48, 1.54, 0), (.66, .5, .52, 1.58, 0)], BONE, 'metal', seg=16)
    for i in range(3): K.ring(LA, (1.5, -.05 - i * .2, 0), .35 - i * .03, .045, BONE, seg=18)
    K.ball(HIP, (0, -.68, -.5), (.17, .17, .1), BONE, 'metal')
    scythe(K, .1, .55, 1.0, 1.25, 78)


def g_reaper(K):
    old = gear.tail; gear.tail = lambda *a, **k: None
    with swap(AKA): g_shadow(K)
    gear.tail = old
    f = lambda c, n: lerp(BK, rgb('33222a'), n.y * .4 + .3)
    # ほねの 肩（がいこつ）
    K.ball(UA, (1.72, .98, 0), (.4, .34, .42), BONE, 'metal'); K.ball(UA, (1.86, .78, 0), (.3, .2, .3), BONE, 'metal')
    for z in (.17, -.17): K.ball(UA, (2.08, .98, z), (.08, .11, .1), rgb('0a0508'), 'skin'); K.ball(UA, (2.12, .98, z), .055, 1, neon=True, u=8, v=6)
    for i in range(3): K.horn(UA, (1.62, 1.2 - i * .02, (i - 1) * .28), (1.95 + (i == 1) * .1, 1.85 - abs(i - 1) * .22, (i - 1) * .5 + .15), .14, BONE, 'metal', bend=(-.06, .04, 0), n=6, seg=6)
    # むねの あばら
    K.tube(CHEST, [(0, .76, -.58), (0, .2, -.6), (0, -.3, -.58)], [.09, .1, .06], BONE, 'metal', seg=6)
    for x in (1, -1):
        for i in range(4): y = .62 - i * .24; K.tube(CHEST, [(x * .06, y - .06, -.6), (x * .45, y, -.62), (x * (.86 - i * .07), y + .1, -.54)], [.065, .075, .04], BONE, 'metal', seg=6)
    # つの と ひたいの がいこつ
    for x in (1, -1): K.horn(HEAD, (x * .52, 2.02, -.2), (x * .74, 2.72, .3), .15, BONE, 'metal', bend=(x * .2, .06, 0), n=7, seg=7)
    # 黒い マント
    cape(K, .98, 3.25, .62, .8, .07)
    scythe(K, .1, .6, 1.2, 1.3, 78)


EVO = {'evofx': (evofx, 'ff2a3c'), 'beast2': (kingwolf, 'a9dcff'), 'flame2': (bluedemon, '7fe4ff'), 'shadow2': (reaper, 'ff2a3c'), 'g_beast2': (g_kingwolf, 'a9dcff'), 'g_flame2': (g_bluedemon, '7fe4ff'), 'g_shadow2': (g_reaper, 'ff2a3c')}
