"""オニ（鬼の 変異）：赤い 鬼の 面・黒い つの・太鼓の かたあて・しめなわ・虎がらの こしみの・金棒。設定画と art/ch_oni.png に あわせる。
oni … 変身中の 全身、g_oni … ふだんの 装備、…2 … 進化「黄金の鬼神」、onifx … 金棒（手に もつ）と わざに つかう 太鼓・鬼の 腕・三つ巴・岩"""
from chars import *
from gear import mitt, cuff, boot, belt, strap
from evo2 import sheet, T4
from chrono import skirt
RD, RD2, GO, G2, DK, BK, CR, RP, TY, IR = rgb('c4202c'), rgb('74101a'), rgb('dba63a'), rgb('9a6a1e'), rgb('23242a'), rgb('121216'), rgb('efe3c6'), rgb('d9c9a2'), rgb('e8a52a'), rgb('55555f')
red = lambda c, n: lerp(RD2, RD, n.y * .45 + .62)
D = math.radians


def smooth(P, m=6):
    P = [V(p) for p in P]; Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for j in range(m): t = j / m; Q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return Q + [P[-1]]


def rope(K, part, P, r=.09, col=RP, turn=2.6, m=6, seg=5):
    """ねじった 縄（3本より）"""
    Q = smooth(P, m); L = 0; up = V((0, 0, 1)); S = [[], [], []]
    for i, p in enumerate(Q):
        d = (Q[min(len(Q) - 1, i + 1)] - Q[max(0, i - 1)]).normalized(); L += (p - Q[max(0, i - 1)]).length
        if abs(d.dot(up)) > .95: up = V((1, 0, 0))
        x = d.cross(up).normalized(); up = x.cross(d).normalized()
        for k in range(3): a = L * turn / r * .5 + k * math.tau / 3; S[k].append(p + (x * math.cos(a) + up * math.sin(a)) * r * .5)
    for k in range(3): K.tube(part, S[k], r * .62, lerp(col, rgb('a8926a'), k * .28), 'cloth', seg=seg)


def tassel(K, part, c, s=1, col=RP):
    c = V(c); K.ball(part, c, (.075 * s, .075 * s, .075 * s), GO, 'metal', u=10, v=7); K.loft(part, [(c.y - .05 * s, .05 * s, .05 * s, c.x, c.z), (c.y - .16 * s, .075 * s, .07 * s, c.x, c.z), (c.y - .42 * s, .1 * s, .09 * s, c.x, c.z)], col, 'fur', seg=10, sub=1)


def tomoe(K, part, M, r, col=GO, neon=False, th=.05, rim=True, dt=10):
    """三つ巴（XY 平面）"""
    for k in range(3):
        O = [(.86 * math.cos(a), .86 * math.sin(a)) for a in [D(8 + 118 * i / 10) for i in range(11)][::10 // dt]]; I = []
        for i in range(0, 10, 10 // dt): a = D(126 - 118 * i / 10); w = .5 * (i / 9) ** 1.5; q = .86 - w - .015; I.append((q * math.cos(a), q * math.sin(a)))
        cap = [(.6 + .26 * math.cos(b), -.02 + .26 * math.sin(b) + .06) for b in [D(-170 + 160 * i / 6) for i in range(0, 7, 1 if dt > 5 else 2)]]
        K.slab(part, [(x * r, y * r) for x, y in O + I + cap], th, col, 'metal', M @ Matrix.Rotation(k * math.tau / 3, 4, 'Z'), bevel=0 if neon or dt < 10 else th * .25, seg=1, neon=neon)
    if rim: e = [math.degrees(a) for a in (M @ Matrix.Rotation(math.pi / 2, 4, 'X')).to_euler()]; K.ring(part, M @ V((0, 0, 0)), r, th * .8, col, rot=e, seg=30, rs=5, neon=neon)


def drum(K, part, M, r, h, side=(1,), mark=None, body=red, studs=14, ringh=True, seg=22, face=CR):
    """太鼓：じくは Z。side … 皮を はる むき"""
    z = lambda t: M @ V((0, 0, t * h / 2)); K.tube(part, [z(t) for t in (-1, -.6, 0, .6, 1)], [r * .94, r * 1.05, r * 1.1, r * 1.05, r * .94], body, 'wood', seg=seg)
    e = [math.degrees(a) for a in (M @ Matrix.Rotation(math.pi / 2, 4, 'X')).to_euler()]
    for s in (1, -1): K.ring(part, z(s * .78), r * 1.0, r * .1, GO, rot=e, seg=seg, rs=5)
    for s in side:
        K.tube(part, [z(s * .9), z(s * 1.1), z(s * 1.13)], [r * .97, r * .95, r * .8], face, 'cloth', seg=seg)
        for i in range(studs): a = i * math.tau / studs; K.ball(part, M @ V((math.cos(a) * r * 1.03, math.sin(a) * r * 1.03, s * h * .5)), r * .066, GO, 'metal', u=5, v=4)
        if mark: tomoe(K, part, M @ T4(0, 0, s * h * .59), r * .7, mark, th=r * .1, rim=False, dt=5 if seg < 20 else 10)
    if ringh:   # わの とって（まえ むき）
        for s in (1, -1): p = M @ V((s * r * 1.12, 0, 0)); K.ball(part, p, r * .13, GO, 'metal', u=8, v=6); K.ring(part, M @ V((s * r * 1.2, -r * .2, 0)), r * .17, r * .035, GO, rot=[math.degrees(a) for a in (M @ T4(0, 0, 0, 0, 0, 90)).to_euler()], seg=12, rs=5)


def onihorn(K, x0, y0, z0, r, sc=1, tip=None, side=(1, -1)):
    for x in side:
        P = smooth([(x * (x0 + a * sc), y0 + b * sc, z0 + c * sc) for a, b, c in ((0, 0, 0), (.2, .14, -.05), (.3, .44, -.04), (.22, .84, .02))], 5); n = len(P) - 1; top = P[-1].y
        K.tube(HEAD, P, [r * (1 - i / n) ** .65 + .012 for i in range(n + 1)], (lambda p, nn: lerp(BK, tip, ((p.y - y0) / (top - y0) - .4) * 1.8)) if tip else DK, 'metal', seg=10)
        for j in (2, 4, 6, 8): d = (P[j + 1] - P[j - 1]).normalized(); q = V((0, 1, 0)).rotation_difference(d).to_euler(); K.ring(HEAD, P[j], r * (1 - j / n) ** .65 * 1.02, .02 * sc, BK if not tip else rgb('2a1012'), rot=[math.degrees(a) for a in q], seg=12, rs=4)


def fangs(K, c, w, s=1, z=None):
    """口の なか：くらい 穴・歯・下から はえる 大きな きば"""
    x0, y0, z0 = c
    K.slab(HEAD, [(-w, .1 * s), (0, .15 * s), (w, .1 * s), (w * 1.05, -.06 * s), (w * .6, -.17 * s), (-w * .6, -.17 * s), (-w * 1.05, -.06 * s)], .06, rgb('180406'), 'suit', T4(x0, y0, z0), bevel=.01)
    for i in range(6): u = (i - 2.5) / 2.5; K.box(HEAD, (x0 + u * w * .62, y0 + .075 * s, z0 - .04), (w * .24, .075 * s, .05), CR, bevel=.012); K.box(HEAD, (x0 + u * w * .5, y0 - .12 * s, z0 - .04), (w * .2, .06 * s, .05), CR, bevel=.012)
    for x in (1, -1): K.horn(HEAD, (x0 + x * w * .92, y0 - .1 * s, z0 - .02), (x0 + x * w * 1.12, y0 + .24 * s, z0 - .12), .075 * s, CR, 'metal', bend=(x * .05, 0, -.03), n=5, seg=8); K.horn(HEAD, (x0 + x * w * .5, y0 + .1 * s, z0 - .03), (x0 + x * w * .5, y0 - .1 * s, z0 - .08), .04 * s, CR, 'metal', n=3, seg=6)


def stripes(K, o, F, col=BK, r=.05):
    """虎がら：布の 面に そった ギザギザの 黒い すじ。F(u, t) … 布の 点"""
    K.objs[HIP].append(K.objs[HIP].pop(K.objs[HIP].index(o))); b = K.surf(HIP, -1)
    for i in range(5):
        t = .12 + i * .185
        for u0, u1 in ((.06, .3), (.44, .7), (.84, 1)) if i % 2 else ((.0, .16), (.24, .5), (.62, .88)):
            P = [F(u0 + (u1 - u0) * j / 4, t + (.0, .06, .02, .07, -.01)[j]) for j in range(5)]; K.vein(HIP, P, r, col, neon=False, bvh=b, kind='cloth', sub=2, lift=.012, seg=4)


def tiger(K, y, rx, rz, L, front=True):
    for a0, a1, l0, l1 in ((-90, 66, 1.05, .8), (270, 114, 1.05, .8)):
        def at(u, t, a0=a0, a1=a1, l0=l0, l1=l1): a = D(a0 + (a1 - a0) * u); q = 1 + .4 * t; z = .09 * abs(math.sin(u * 9.5)) * t * t; return (math.cos(a) * rx * q, y - L * ((l0 + (l1 - l0) * u) * t - z), -math.sin(a) * rz * q)
        sheet(K, HIP, [[at(j / 12, i / 7) for j in range(13)] for i in range(8)], TY, 'fur', .07); o = K.objs[HIP][-1]; stripes(K, o, at)
        K.tube(HIP, [at(j / 12, 1) for j in range(13)], .05, rgb('ead9ae'), 'fur', seg=5)
    if front:   # 前だれ
        at = lambda u, t: ((u - .5) * .62 * (1 + .12 * t), y - L * 1.32 * t * (1 - .5 * abs(u - .5)), -rz - .1 - .16 * t)
        sheet(K, HIP, [[at(j / 8, i / 7) for j in range(9)] for i in range(8)], TY, 'fur', .08); o = K.objs[HIP][-1]; stripes(K, o, at, r=.042); K.tube(HIP, [at(j / 8, 1) for j in range(9)], .05, rgb('ead9ae'), 'fur', seg=5)


def spikes(K, part, L, r=.085, col=DK):
    for a, b in L: K.horn(part, a, b, r, col, 'metal', n=4, seg=7)


def bow(K, y, z, s=1, col=GO):
    """こしの 帯の むすび目"""
    K.ball(HIP, (0, y, z), (.13 * s, .12 * s, .09), col, 'cloth', u=12, v=8)
    for x in (1, -1): K.ball(HIP, (x * .22 * s, y + .03, z + .01), (.19 * s, .1 * s, .07), col, 'cloth', rot=(0, 0, x * 14), u=12, v=8); K.slab(HIP, [(-.07 * s, 0), (.07 * s, 0), (.13 * s, -.62 * s), (-.05 * s, -.56 * s)][::x], .06, col, 'cloth', T4(x * .1, y - .03, z - .04, 8, 0, x * 13) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.015, seg=1)


def club(K, part, c1=IR, c2=rgb('2c2c33'), sp=rgb('8a8a94'), grip=rgb('5a3a24'), ringc=DK):
    """金棒：にぎりが 原点、+Y が さき。長さ 1.2"""
    K.tube(part, [(0, y, 0) for y in (-.13, 0, .16, .3)], [.032, .034, .036, .04], grip, 'wood', seg=10)
    for i in range(9): K.ring(part, (0, -.1 + i * .043, 0), .037, .011, lerp(grip, BK, .3 + (i % 2) * .3), rot=(12, 0, 0), seg=10, rs=4)
    K.ring(part, (0, -.185, 0), .05, .018, ringc, rot=(0, 0, 90), seg=16, rs=6)
    f = lambda p, n: lerp(c2, c1, n.y * .3 + p.y * .7)
    K.loft(part, [(.27, .05, .05), (.31, .075, .075), (.35, .08, .08), (.95, .135, .135), (1.0, .125, .125), (1.02, .09, .09)], f, 'metal', seg=8, sub=1, bevel=.012)
    for y in (.33, .985): K.ring(part, (0, y, 0), .085 if y < .5 else .13, .014, sp, seg=16, rs=5)
    for j in range(5):
        for i in range(4): a = D(i * 90 + (j % 2) * 45 + 22.5); y = .43 + j * .118; q = .078 + (y - .35) * .088; d = V((math.cos(a), 0, math.sin(a))); K.horn(part, V((0, y, 0)) + d * q * .9, V((0, y, 0)) + d * (q + .075), .036, sp, 'metal', n=2, seg=6)


# ============================================================ 変身中の 全身
def oni(K):
    f = lambda c, n: lerp(BK, rgb('43454e'), n.y * .4 + .25)
    torso(K, f, 'suit', 1.08, 1.05); hips(K, f, 'suit', 1.04); arm(K, f, 'suit', 1.16, 1.12); leg(K, f, 'suit', 1.14, 1.04); fist(K, rgb('33353d'), 'suit', 1.18)
    # かお：赤い 鬼
    K.ball(HEAD, (0, 1.68, .04), (.47, .52, .52), red, 'skin', u=22, v=15); K.ball(HEAD, (0, 1.34, -.2), (.37, .3, .38), red, 'skin'); K.box(HEAD, (0, 1.16, -.34), (.46, .2, .34), red, 'skin', bevel=.08)
    for x in (1, -1):
        K.ball(HEAD, (x * .2, 1.86, -.42), (.22, .09, .13), red, 'skin', rot=(0, 0, x * 24)); K.ball(HEAD, (x * .27, 1.5, -.42), (.15, .1, .13), red, 'skin'); K.ball(HEAD, (x * .1, 1.52, -.54), (.09, .07, .1), red, 'skin')
        K.horn(HEAD, (x * .42, 1.66, .02), (x * .8, 1.96, .14), .13, red, 'skin', n=4, seg=7)
    K.ball(HEAD, (0, 1.6, -.52), (.1, .15, .13), red, 'skin'); K.fuse(HEAD, 1700, .028); K.loft(HEAD, [(.94, .27, .28), (1.22, .29, .32)], f, 'suit')
    b = K.surf(HEAD, 0)
    for x in (1, -1): K.vein(HEAD, [(x * .1, 1.7, -.7), (x * .22, 1.75, -.65), (x * .36, 1.83, -.5)], .052, 1, bvh=b, lift=.0); K.vein(HEAD, [(x * .05, 1.76, -.7), (x * .2, 1.84, -.65), (x * .4, 1.97, -.45)], .045, rgb('4a0a10'), neon=False, bvh=b, kind='skin')
    fangs(K, (0, 1.27, -.6), .23, .95); onihorn(K, .3, 2.02, -.16, .135, 1.02)
    for i in range(30):   # 黒い さかだった 髪
        a = D(-30 + 240 * (i % 10) / 9); y = 2.12 - (i // 10) * .24; q = .3 + (i // 10) * .1; p = V((math.cos(a) * q, y, .1 + math.sin(a) * q)); L = .5 + .16 * (i % 3) + (i // 10) * .1
        K.horn(HEAD, p, p + V((math.cos(a) * L * .55, .3 - (i // 10) * .16, .12 + max(0, math.sin(a)) * L * .8)), .15, lambda c, n: lerp(BK, rgb('3a3b46'), n.y * .5 + .2), 'fur', seg=5, n=4, bend=(0, .1, 0))
    # 赤い 胴よろい・金の 三つ巴
    K.loft(CHEST, [(-.02, .74, .54, 0, 0, 2.6), (.2, .92, .64, 0, -.03, 2.6), (.52, 1.06, .68, 0, -.02, 2.7), (.84, .88, .56, 0, 0, 2.6), (.96, .56, .44, 0, 0, 2.4)], red, 'metal', seg=30, sub=2, bevel=.03)
    for i, (y, w) in enumerate(((-.14, .74), (-.38, .68), (-.6, .62))): K.loft(CHEST, [(y + .13, w, .5 - i * .02, 0, 0, 2.6), (y, w * 1.03, .54 - i * .02, 0, 0, 2.6), (y - .1, w * .98, .5 - i * .02, 0, 0, 2.6)], red, 'metal', seg=28, sub=1, bevel=.025)
    for y, w, d in ((-.03, .75, .55), (.93, .62, .48)): K.loft(CHEST, [(y + .035, w, d, 0, 0, 2.6), (y - .035, w, d, 0, 0, 2.6)], GO, 'metal', seg=30, sub=1, bevel=.015)
    tomoe(K, CHEST, T4(.02, .46, -.72, 4), .24, GO, th=.06)
    b = K.surf(CHEST, 0)
    for x in (1, -1): K.vein(CHEST, [(x * .6, 1.0, -.3), (x * .4, 1.02, -.3), (x * .25, 1.1, -.25)], .024, 1, bvh=b)
    sash(K, .74, 1)
    # 太鼓の かたあて
    drum(K, UA, T4(1.7, .92, 0, 0, 90, 0) @ T4(0, 0, 0, 22), .54, .74, (1,)); K.loft(UA, [(.3, .46, .5, 1.52, 0, 3.4), (.2, .48, .52, 1.53, 0, 3.4)], GO, 'metal', seg=24, sub=1, bevel=.025)
    # こて：赤い いた と 黒い トゲ
    K.loft(LA, [(.06, .43, .45, 1.5, 0, 3), (-.36, .39, .42, 1.5, 0, 3), (-.78, .43, .45, 1.5, 0, 3)], red, 'metal', seg=22, bevel=.02)
    for y in (-.16, -.5): K.loft(LA, [(y + .06, .43, .46, 1.5, 0, 3), (y - .06, .43, .46, 1.5, 0, 3)], DK, 'suit', seg=22, sub=1, bevel=.02)
    K.slab(LA, [(-.26, .44), (.26, .44), (.3, 0), (.2, -.44), (-.2, -.44), (-.3, 0)], .1, red, 'metal', T4(1.94, -.36, 0, 0, 90), bevel=.03); spikes(K, LA, [((1.96, -.08 - i * .26, 0), (2.26, .04 - i * .26, 0)) for i in range(3)] + [((1.93, -.2 - i * .26, .2), (2.14, -.12 - i * .26, .32)) for i in range(2)] + [((1.93, -.2 - i * .26, -.2), (2.14, -.12 - i * .26, -.32)) for i in range(2)], .08)
    # 溶岩の すじ
    v = lambda p, *q, r=.026: K.vein(p, q, r, 1, bvh=K.surf(p, 0))
    v(UA, (1.85, .3, -.3), (1.6, .16, -.45), (1.75, -.02, -.3)); v(UA, (1.4, .3, -.4), (1.55, .1, -.45), (1.4, -.05, -.3))
    v(UL, (.8, -1.0, -.3), (.64, -1.24, -.5), (.8, -1.46, -.4), (.62, -1.72, -.4)); v(UL, (.3, -1.1, -.45), (.45, -1.3, -.5), (.32, -1.5, -.4)); v(UL, (.9, -1.1, .1), (.88, -1.4, .15), (.8, -1.6, .1))
    # すね・くつ
    K.slab(LL, [(-.24, .12), (0, .26), (.24, .12), (.24, -.14), (0, -.28), (-.24, -.14)], .2, DK, 'metal', T4(.5, -1.86, -.36, -4), bevel=.05); K.slab(LL, [(-.29, .14), (0, .32), (.29, .14), (.29, -.17), (0, -.34), (-.29, -.17)], .1, GO, 'metal', T4(.5, -1.86, -.33, -4), bevel=.02)
    K.loft(LL, [(-2.0, .36, .39, .5, .02, 2.8), (-2.2, .41, .44, .5, .04, 2.6), (-2.55, .33, .36, .5, .02, 2.6), (-2.76, .37, .4, .5, 0, 2.8)], lambda c, n: lerp(BK, rgb('4a4c56'), n.y * .4 + .35), 'metal', seg=20, bevel=.02)
    for y in (-2.02, -2.74): K.loft(LL, [(y + .04, .38, .41, .5, .01, 2.8), (y - .04, .38, .41, .5, .01, 2.8)], GO, 'metal', seg=22, sub=1, bevel=.015)
    K.slab(LL, [(-.04, .28), (.04, .28), (.04, -.3), (-.04, -.3)], .07, GO, 'metal', T4(.5, -2.36, -.42, 5), bevel=.015); shoe(K, lambda c, n: lerp(BK, rgb('4a4c56'), n.y * .4 + .35), 'metal', 1.14, sole=BK); K.box(FOOT, (.5, -2.74, -.34), (.5, .08, .14), GO, bevel=.03)
    # 虎がらの こしみの・帯
    K.loft(HIP, [(-.76, .74, .54, 0, 0, 3), (-.52, .72, .52, 0, 0, 3)], GO, 'cloth', seg=28, sub=1, bevel=.03); tiger(K, -.68, .78, .57, .78); rope(K, HIP, [(math.cos(a) * .79, -.64 + .03 * math.sin(a * 2), -math.sin(a) * .59) for a in [math.tau * i / 14 for i in range(15)]], .075, m=4); bow(K, -.64, -.66, 1)


def sash(K, w, s, z=.64):
    """しめなわ：右わき → 左かた → せなかで ばってん"""
    zf, zb = -z - .12, z
    rope(K, CHEST, [(-w * 1.02, .02, -.3), (-w * .7, .06, zf + .08), (-w * .1, .24, zf), (w * .42, .58, zf - .0), (w * .74, .9, zf + .22), (w * .78, 1.1, -.12), (w * .72, 1.06, .3), (w * .3, .7, zb), (-w * .4, .2, zb), (-w * .98, .0, .34), (-w * 1.06, .02, -.02), (-w * 1.02, .02, -.3)], .1 * s, m=5)
    rope(K, CHEST, [(-w * .74, 1.02, .3), (-w * .3, .72, zb + .1), (w * .4, .2, zb + .1), (w * 1.0, -.02, .3)], .1 * s, m=5)
    c = V((w * .56, .76, zf - .02)); K.ball(CHEST, c, .13 * s, RP, 'cloth', u=10, v=8)
    for x in (1, -1): K.ring(CHEST, c + V((x * .15 * s, .07, -.03)), .1 * s, .035 * s, RP, 'cloth', rot=(90, 0, x * 30), seg=14, rs=6); tassel(K, CHEST, c + V((x * .09 * s, -.24 * s, -.08)), s); K.tube(CHEST, [c, c + V((x * .09 * s, -.24 * s, -.08))], .03 * s, RP, 'cloth', seg=5)


# ============================================================ ふだんの 装備
def g_oni(K):
    # はんめん：目から 下を おおう 鬼の 面
    K.loft(HEAD, [(1.06, .5, .56, 0, 0, 3.4), (1.2, .6, .64, 0, 0, 3.6), (1.42, .64, .66, 0, 0, 3.8), (1.56, .62, .64, 0, 0, 3.8)], red, 'skin', seg=22, sub=2, arc=(8, 172), th=.07)
    K.ball(HEAD, (0, 1.54, -.7), (.13, .13, .15), red, 'skin'); K.box(HEAD, (0, 1.08, -.62), (.52, .2, .24), red, 'skin', bevel=.07)
    for x in (1, -1): K.ball(HEAD, (x * .13, 1.48, -.72), (.1, .08, .1), red, 'skin'); K.ball(HEAD, (x * .34, 1.5, -.64), (.2, .11, .12), red, 'skin', rot=(0, 0, x * 16)); K.horn(HEAD, (x * .6, 1.46, -.06), (x * .84, 1.82, .02), .15, red, 'skin', n=4, seg=7)
    K.fuse(HEAD, 1500, .032); b = K.surf(HEAD, 0); [K.vein(HEAD, [(x * .06, 1.62, -.8), (x * .3, 1.62, -.75), (x * .54, 1.66, -.5)], .03, RD2, neon=False, bvh=b, kind='skin') for x in (1, -1)]
    fangs(K, (0, 1.26, -.77), .28, 1.1); onihorn(K, .36, 2.02, -.3, .17, 1.1); K.loft(HEAD, [(1.98, .635, .645, 0, 0, 3), (2.08, .625, .635, 0, 0, 3)], DK, 'suit', seg=30, sub=1, bevel=.02)
    # どうよろい
    K.slab(CHEST, [(-.88, .5), (-.4, .6), (.4, .6), (.88, .5), (.92, .05), (.6, -.24), (0, -.34), (-.6, -.24), (-.92, .05)], .2, red, 'metal', T4(0, .4, -.55), bevel=.06); K.slab(CHEST, [(-.86, .46), (-.4, .56), (.4, .56), (.86, .46), (.88, .0), (.6, -.24), (-.6, -.24), (-.88, .0)], .16, red, 'metal', T4(0, .4, .55), bevel=.05)
    for i, y in enumerate((-.02, -.28)): K.slab(CHEST, [(-.8 + i * .06, .14), (.8 - i * .06, .14), (.74 - i * .06, -.12), (0, -.2), (-.74 + i * .06, -.12)], .13, red, 'metal', T4(0, y, -.55 + i * .01), bevel=.035)
    tomoe(K, CHEST, T4(-.02, .5, -.7), .27, GO, th=.06); sash(K, .86, 1.12, .66)
    # 太鼓の かた
    drum(K, UA, T4(1.82, .98, 0, 0, 90, 0) @ T4(0, 0, 0, 20), .62, .84, (1,)); K.loft(UA, [(.2, .62, .62, 1.52, 0, 4.5), (.32, .62, .62, 1.52, 0, 4.5)], GO, 'metal', seg=24, sub=1, bevel=.03)
    # こて・グローブ
    mitt(K, rgb('33353d'), 'suit', 1.08); cuff(K, -.84, .1, .58, .62, red, bevel=.03)
    for y in (-.14, -.44, -.74): K.loft(LA, [(y + .06, .65, .65, 1.5, 0, 5), (y - .06, .65, .65, 1.5, 0, 5)], DK, 'suit', seg=26, sub=1, bevel=.02)
    K.slab(LA, [(-.36, .5), (.36, .5), (.42, 0), (.28, -.5), (-.28, -.5), (-.42, 0)], .14, red, 'metal', T4(2.15, -.36, 0, 0, 90), bevel=.04); spikes(K, LA, [((2.2, -.04 - i * .3, 0), (2.56, .1 - i * .3, 0)) for i in range(3)] + [((2.18, -.18 - i * .3, z * .26), (2.44, -.08 - i * .3, z * .4)) for i in range(2) for z in (1, -1)], .1)
    # すね・くつ
    bt = lambda c, n: lerp(BK, rgb('4a4c56'), n.y * .4 + .35); boot(K, bt, 'metal', sole=BK)
    for y in (-2.12, -2.72): K.loft(LL, [(y + .05, .61, .61, .5, 0, 5), (y - .05, .61, .61, .5, 0, 5)], GO, 'metal', seg=26, sub=1, bevel=.02)
    K.slab(LL, [(-.34, .16), (0, .38), (.34, .16), (.34, -.18), (0, -.38), (-.34, -.18)], .12, GO, 'metal', T4(.5, -2.16, -.6), bevel=.03); K.slab(LL, [(-.27, .13), (0, .3), (.27, .13), (.27, -.15), (0, -.3), (-.27, -.15)], .2, bt, 'metal', T4(.5, -2.16, -.63), bevel=.05); K.box(FOOT, (.5, -2.74, -.56), (.86, .1, .18), GO, bevel=.04)
    # こし
    K.loft(HIP, [(-.86, 1.05, .58, 0, 0, 5), (-.6, 1.05, .58, 0, 0, 5)], GO, 'cloth', seg=32, sub=1, bevel=.04); tiger(K, -.8, 1.08, .6, .84); rope(K, HIP, [(math.cos(a) * 1.08 / max(abs(math.cos(a)), abs(math.sin(a)) * .9 + .1) ** .55, -.72, -math.sin(a) * .64) for a in [math.tau * i / 16 for i in range(17)]], .085, m=4); bow(K, -.72, -.74, 1.15)


# ============================================================ 進化：黄金の 鬼神
AU, A2, WT, CR2 = rgb('e2ad3c'), rgb('9c6a1c'), rgb('f1f0ee'), rgb('8e1a28')


def kijin(K, g):
    """g … ふだんの 装備（ひとまわり 大きい）"""
    k = 1.13 if g else 1; cr = lambda c, n: lerp(rgb('5c0f1a'), rgb('b02234'), n.y * .45 + .6)
    wt = lambda c, n: lerp(rgb('d4d8e2'), rgb('ffffff'), n.y * .5 + .6)
    # つの・白い 長い 髪
    if g: onihorn(K, .34, 2.0, -.32, .18, 1.3, rgb('d21c28')); K.loft(HEAD, [(1.96, .64, .65, 0, 0, 3), (2.1, .63, .64, 0, 0, 3)], GO, 'metal', seg=30, sub=1, bevel=.02); tomoe(K, HEAD, T4(0, 2.06, -.68), .17, 1, neon=True, th=.05); hy, hr = 1.95, .6
    else: onihorn(K, .27, 2.0, -.2, .14, 1.22, rgb('d21c28')); hy, hr = 1.98, .4
    for i in range(33):
        r_, j = divmod(i, 11); a = D(-12 + 204 * j / 10); q = hr + r_ * .03; p = V((math.cos(a) * q, hy - r_ * .2 + .12 * math.sin(a), .06 + math.sin(a) * q)); L = (1.5 + .3 * (i % 3) - r_ * .12) * (1 if .2 < math.sin(a) else .8); o = max(0, math.sin(a))
        K.tube(HEAD, smooth([p, p + V((math.cos(a) * .16, .06 - r_ * .04, .22 * o + .03)), p + V((math.cos(a) * .22, -.5 * L, .34 * o + .05)), p + V((math.cos(a) * .1 + .06 * math.sin(i * 7), -L, .3 * o + .02))], 4), [.13, .15, .16, .165, .16, .155, .15, .14, .12, .1, .07, .035, .0], wt, 'fur', seg=5)
    for x in (1, -1): K.tube(HEAD, smooth([(x * hr * .8, hy + .04, -.16), (x * (hr + .12), hy - .2, -.3), (x * (hr + .1), hy - .75, -.34), (x * (hr - .02), hy - 1.35, -.42)], 4), [.08, .11, .13, .13, .13, .12, .12, .11, .1, .08, .05, .03, .0], wt, 'fur', seg=6)
    K.ball(HEAD, (0, hy + .02, .12), (hr * 1.05, .3, hr * 1.02), wt, 'fur', u=18, v=10); K.ring(HEAD, (0, hy - .18, hr + .32), .13, .06, CR2, 'cloth', rot=(90, 0, 0), seg=14)
    # 太鼓の 輪（雷神の ように せなかに せおう）
    C = V((0, 1.55, .98 * k)); R = 1.36 * k
    pt = lambda a: C + V((math.cos(a) * R, math.sin(a) * R, 0)); K.tube(CHEST, [pt(D(-58 + 296 * i / 30)) for i in range(31)], .06, GO, 'metal', seg=7)
    for x in (1, -1): K.tube(CHEST, [pt(D(-58 if x > 0 else 238)), (x * .4, .3, .62 * k)], .06, GO, 'metal', seg=7)
    for i in range(7): a = D(-30 + 40 * i); drum(K, CHEST, T4(*pt(a)), .27 * k, .36 * k, (1, -1), rgb('d8203a'), cr, 8, False, 14, rgb('ecc468'))
    # かた：赤い 小札の 3まい
    for i in range(3):
        y = 1.02 - i * .27; r = (.5 if not g else .62) + i * .05
        K.loft(UA, [(y + .16, r * .66, r * .7, 1.46 + i * .05, 0, 3), (y, r, r, 1.52 + i * .06, 0, 3 if not g else 4), (y - .16, r * 1.08, r * 1.08, 1.56 + i * .06, 0, 3 if not g else 4)], cr, 'metal', seg=22, sub=1, bevel=.02); K.loft(UA, [(y - .12, r * 1.11, r * 1.11, 1.56 + i * .06, 0, 3 if not g else 4), (y - .19, r * 1.11, r * 1.11, 1.56 + i * .06, 0, 3 if not g else 4)], GO, 'metal', seg=22, sub=1, bevel=.012)
    zf = -(.6 if not g else .74); drum(K, UA, T4(1.34, .82, zf), .2 * k, .14, (-1,), rgb('d8203a'), cr, 8, False, 14, rgb('ecc468'))
    # しめなわの 帯と 紙垂
    rx, rz, y = (.8, .6, -.64) if not g else (1.1, .66, -.7); q = lambda a: (math.cos(a) * rx * (1 if not g else 1 / max(abs(math.cos(a)), abs(math.sin(a)) * .9 + .1) ** .5), y, -math.sin(a) * rz)
    K.loft(HIP, [(y - .13, rx * .95, rz * .92, 0, 0, 3 if not g else 5), (y + .13, rx * .95, rz * .92, 0, 0, 3 if not g else 5)], cr, 'cloth', seg=30, sub=1, bevel=.03); rope(K, HIP, [q(math.tau * i / 16) for i in range(17)], .13 * k, m=4)
    c = V((0, y, -rz - .1)); K.ball(HIP, c, (.17, .16, .12), RP, 'cloth', u=12, v=8); [K.ring(HIP, c + V((x * .17, .02, -.02)), .11, .05, RP, 'cloth', rot=(90, 0, x * 20), seg=14, rs=6) for x in (1, -1)]
    for x in (1, -1):
        for i in range(4): K.slab(HIP, [(-.09, .1), (.09, .06), (.09, -.1), (-.09, -.06)], .03, WT, 'cloth', T4(x * (.24 + i * .035) + (.05 if i % 2 else -.05), y - .2 - i * .16, -rz - .16 - i * .02, 6, 0, 28), bevel=.004, seg=1)
    # こしの 草ずり
    K.slab(HIP, [(-.3, 0), (.3, 0), (.36, -.86), (0, -1.08), (-.36, -.86)], .07, GO, 'metal', T4(0, y - .06, -rz - .03, 6), bevel=.02, seg=1); K.slab(HIP, [(-.25, 0), (.25, 0), (.3, -.81), (0, -1.0), (-.3, -.81)], .1, cr, 'cloth', T4(0, y - .06, -rz - .03, 6), bevel=.02, seg=1); K.slab(HIP, [(-.36, 0), (.36, 0), (.42, -.86), (-.42, -.86)], .08, cr, 'cloth', T4(0, y - .06, rz + .02, -8), bevel=.02, seg=1)
    for x in (1, -1):
        for i in range(3): w = .48 + i * .05; Mx = T4(x * (rx * .92 + .05 + i * .055), y - .2 - i * .27, 0, 0, 90, 0) @ T4(0, 0, 0, x * 13); K.slab(HIP, [(-w, .15), (w, .15), (w * 1.06, -.15), (-w * 1.06, -.15)], .09, cr, 'metal', Mx, bevel=.02, seg=1); K.slab(HIP, [(-w * 1.07, -.1), (w * 1.07, -.1), (w * 1.09, -.17), (-w * 1.09, -.17)], .12, GO, 'metal', Mx, bevel=.012, seg=1)


def oni2(K):
    f = lambda c, n: lerp(A2, AU, n.y * .45 + .62)
    torso(K, f, 'metal', 1.1, 1.08, pec=1.15, tris=2400); hips(K, f, 'metal', 1.04); arm(K, f, 'metal', 1.2, 1.14); leg(K, f, 'metal', 1.16, 1.06); fist(K, f, 'metal', 1.2)
    K.ball(HEAD, (0, 1.68, .02), (.44, .5, .5), f, 'metal', u=22, v=15); K.ball(HEAD, (0, 1.34, -.2), (.37, .3, .38), f, 'metal'); K.box(HEAD, (0, 1.15, -.34), (.46, .2, .34), f, 'metal', bevel=.08); K.ball(HEAD, (0, 1.6, -.52), (.1, .15, .13), f, 'metal')
    for x in (1, -1):
        K.ball(HEAD, (x * .2, 1.86, -.42), (.22, .09, .13), f, 'metal', rot=(0, 0, x * 24)); K.ball(HEAD, (x * .27, 1.5, -.42), (.15, .1, .13), f, 'metal'); K.ball(HEAD, (x * .1, 1.52, -.54), (.09, .07, .1), f, 'metal'); K.horn(HEAD, (x * .4, 1.62, .0), (x * .86, 1.94, .1), .15, f, 'metal', n=4, seg=7)
    K.fuse(HEAD, 1700, .028); K.loft(HEAD, [(.94, .28, .29), (1.22, .3, .33)], f, 'metal'); b = K.surf(HEAD, 0)
    for x in (1, -1): K.vein(HEAD, [(x * .1, 1.7, -.7), (x * .22, 1.75, -.65), (x * .36, 1.83, -.5)], .05, 1, bvh=b); K.vein(HEAD, [(x * .05, 1.77, -.7), (x * .2, 1.85, -.65), (x * .4, 1.96, -.45)], .04, A2, neon=False, bvh=b, kind='metal')
    fangs(K, (0, 1.27, -.6), .23, .95); kijin(K, False)
    v = lambda p, *q, r=.03: K.vein(p, q, r, 1, bvh=K.surf(p, 0))
    for x in (1, -1): tomoe(K, CHEST, T4(x * .46, .62, -.6, 14, x * -18), .22, 1, neon=True, th=.05); v(CHEST, (x * .8, .1, -.4), (x * .6, -.1, -.5), (x * .66, -.36, -.4), (x * .45, -.6, -.45)); v(CHEST, (x * .7, .7, .4), (x * .45, .4, .6), (x * .55, .1, .5), (x * .3, -.3, .5))
    v(UA, (1.85, .3, -.3), (1.6, .16, -.45), (1.75, -.02, -.3)); v(UL, (.8, -1.0, -.3), (.64, -1.24, -.5), (.8, -1.46, -.4), (.62, -1.72, -.4)); v(UL, (.9, -1.1, .1), (.88, -1.4, .15), (.8, -1.6, .1))
    K.loft(LA, [(.1, .45, .47, 1.5, 0, 3), (-.3, .4, .43, 1.5, 0, 3), (-.72, .43, .45, 1.5, 0, 3)], f, 'metal', seg=22, bevel=.02); K.slab(LA, [(-.28, .4), (0, .56), (.28, .4), (.22, -.36), (-.22, -.36)], .12, f, 'metal', T4(1.92, -.3, 0, 0, 90), bevel=.04); K.loft(LA, [(-.62, .46, .48, 1.5, 0, 3), (-.78, .46, .48, 1.5, 0, 3)], f, 'metal', seg=22, sub=1, bevel=.03); b = K.surf(LA, -3); K.vein(LA, [(1.7, .0, -.5), (1.45, -.2, -.5), (1.65, -.4, -.5), (1.5, -.58, -.5)], .03, 1, bvh=b)
    K.slab(LL, [(-.26, .14), (0, .27), (.26, .14), (.25, -.16), (0, -.28), (-.25, -.16)], .24, f, 'metal', T4(.5, -1.86, -.36, -4), bevel=.07)
    K.loft(LL, [(-2.0, .37, .4, .5, .02, 2.8), (-2.2, .43, .46, .5, .04, 2.6), (-2.55, .35, .38, .5, .02, 2.6), (-2.76, .4, .43, .5, 0, 2.8)], f, 'metal', seg=20, bevel=.02); b = K.surf(LL, -1); K.vein(LL, [(.7, -2.1, -.4), (.52, -2.28, -.5), (.68, -2.46, -.4), (.55, -2.64, -.4)], .028, 1, bvh=b)
    K.ball(FOOT, (.5, -2.84, -.08), (.27, .18, .4), f, 'metal'); K.box(FOOT, (.5, -2.92, -.06), (.54, .14, .7), f, 'metal', bevel=.05)
    for i in range(5): x = .28 + i * .11; z = -.5 + abs(i - 1) * .035; K.ball(FOOT, (x, -2.9, z), (.075, .085, .15), f, 'metal', u=10, v=7)
    K.fuse(FOOT, 700, .028, 2)
    for i in range(5): x = .28 + i * .11; z = -.63 + abs(i - 1) * .035; K.ball(FOOT, (x, -2.87, z), (.05, .035, .05), BK, 'metal', u=8, v=5)


def g_oni2(K):
    f = lambda c, n: lerp(A2, AU, n.y * .45 + .62)
    mitt(K, f, 'metal', 1.08); cuff(K, -.84, .1, .58, .62, f, bevel=.03); kijin(K, True)
    # 金の むね板（筋肉の かたち）
    for x in (1, -1): K.ball(CHEST, (x * .46, .54, -.5), (.5, .34, .15), f, 'metal', u=16, v=10); [K.box(CHEST, (x * .24, y, -.55), (.42, .24, .16), f, bevel=.07) for y in (.06, -.2, -.46)]
    tomoe(K, CHEST, T4(0, .5, -.7), .3, 1, neon=True, th=.05)
    K.slab(CHEST, [(-.88, .5), (.88, .5), (.9, .0), (.6, -.95), (-.6, -.95), (-.9, .0)], .12, f, 'metal', T4(0, .42, -.5), bevel=.04)
    for x in (1, -1): strap(K, x * .74, GO, .18, 'metal')
    for y in (.06, -.72): K.loft(LA, [(y + .1, .66, .66, 1.5, 0, 5), (y - .1, .66, .66, 1.5, 0, 5)], GO, 'metal', seg=26, sub=1, bevel=.035)
    K.slab(LA, [(-.38, .5), (0, .7), (.38, .5), (.3, -.42), (-.3, -.42)], .16, f, 'metal', T4(2.13, -.34, 0, 0, 90), bevel=.05); K.slab(LA, [(-.05, .4), (.05, .4), (.12, .1), (.03, .1), (.08, -.3), (-.08, .02), (.0, .02)], .1, 1, 'metal', T4(2.21, -.34, 0, 0, 90), bevel=0, neon=True)
    boot(K, f, 'metal', sole=A2)
    for y in (-2.12, -2.72): K.loft(LL, [(y + .07, .62, .62, .5, 0, 5), (y - .07, .62, .62, .5, 0, 5)], GO, 'metal', seg=26, sub=1, bevel=.025)
    K.slab(LL, [(-.34, .16), (0, .38), (.34, .16), (.34, -.18), (0, -.38), (-.34, -.18)], .2, f, 'metal', T4(.5, -2.2, -.6), bevel=.06); K.slab(LL, [(-.05, .2), (.06, .16), (.0, -.02), (.08, -.04), (-.04, -.24), (-.01, -.06), (-.08, -.04)], .1, 1, 'metal', T4(.5, -2.2, -.7), bevel=0, neon=True)


# ============================================================ わざに つかう 部品（まんなかが 原点）
def onifx(K):
    club(K, 'Club'); b = K.surf('Club', 11)
    for a in (30, 120, 210, 300):
        a = D(a); K.vein('Club', [(math.cos(a + .3) * .2, .44, math.sin(a + .3) * .2), (math.cos(a - .2) * .2, .56, math.sin(a - .2) * .2), (math.cos(a + .25) * .2, .7, math.sin(a + .25) * .2), (math.cos(a - .1) * .2, .86, math.sin(a - .1) * .2)], .013, 1, bvh=b)
    club(K, 'ClubG', rgb('c22436'), rgb('6c1020'), rgb('e6b648'), rgb('4a2c1c'), GO); K.horn('ClubG', (0, 1.0, 0), (0, 1.16, 0), .07, GO, 'metal', n=3, seg=8)
    drum(K, 'Drum', T4(0, 0, 0), .8, 1.0, (1, -1), BK, red, 18, True, 28)
    tomoe(K, 'Tomoe', T4(0, 0, 0), .84, 1, neon=True, th=.05); K.ring('Tomoe', (0, 0, 0), 1, .03, 1, rot=(90, 0, 0), seg=44, rs=5, neon=True)
    # 巨大な 鬼の 腕：にぎりこぶしが 原点、うでは -X へ、金棒は +Y へ
    sk = lambda c, n: lerp(RD2, rgb('d4262e'), n.y * .4 + .6)
    K.tube('Arm', smooth([(-.32, -.02, 0), (-.7, 0, 0), (-1.25, .04, 0), (-1.8, .02, 0), (-2.2, 0, 0)], 3), [.26, .3, .36, .42, .47, .5, .5, .46, .4, .36, .34, .32, .3], sk, 'skin', seg=16); K.ball('Arm', (-1.3, .16, .1), (.5, .36, .4), sk, 'skin'); K.ball('Arm', (-1.2, -.18, -.05), (.5, .3, .38), sk, 'skin')
    K.box('Arm', (-.12, 0, 0), (.5, .66, .56), sk, 'skin', bevel=.14)
    for i in range(4): y = .25 - i * .165; K.box('Arm', (.12, y, .12), (.34, .15, .42), sk, 'skin', bevel=.06); K.box('Arm', (.2, y, -.08), (.2, .15, .4), sk, 'skin', bevel=.06)
    K.box('Arm', (.02, .1, .3), (.2, .42, .2), sk, 'skin', rot=(0, 0, 24), bevel=.07); K.fuse('Arm', 1900, .034, 2)
    for x in (-.5, -1.9): K.tube('Arm', [(x - .09, 0, 0), (x + .09, 0, 0)], .36 if x > -1 else .48, GO, 'metal', seg=20, bevel=.02)
    for i in range(4): K.horn('Arm', (-.8 - i * .3, .32 + .1 * math.sin(i), 0), (-.9 - i * .3, .82 + .08 * math.sin(i), 0), .12, BK, 'metal', n=4, seg=7)
    b = K.surf('Arm', 0); K.vein('Arm', [(-.6, .1, .5), (-.9, -.08, .5), (-1.15, .12, .6), (-1.5, -.06, .5), (-1.75, .1, .5)], .035, 1, bvh=b); K.vein('Arm', [(-.75, -.15, .5), (-1.05, -.25, .5), (-1.3, -.12, .6)], .026, 1, bvh=b)
    K.rock('Rock', (0, 0, 0), (.62, .5, .5), rgb('6e5648'), npts=15, bevel=.03); K.rock('Slab', (0, 0, 0), (.95, .22, .6), rgb('5a463c'), npts=17, bevel=.03)


# ============================================================ 新ガチャの そうび：背中の 歯車・太鼓の わ・鬼の 角
def riftgear(K):
    G, G2, G3 = rgb('d2a440'), rgb('8a6220'), rgb('f0cf78'); m = lambda c, n: lerp(G2, G, .55 + n.y * .3 + n.z * .25)
    # 歯車（じくは Z、せなかの うしろ ＋Z）
    R = 1.28; K.ring('Gear', (0, 0, 0), R * .86, .17, m, rot=(90, 0, 0), seg=48, rs=8); K.ring('Gear', (0, 0, .1), R * .74, .05, G3, rot=(90, 0, 0), seg=44, rs=5); K.ring('Gear', (0, 0, 0), R * .3, .1, m, rot=(90, 0, 0), seg=26, rs=7)
    for i in range(12): a = math.tau * i / 12; K.box('Gear', (math.cos(a) * R * 1.02, math.sin(a) * R * 1.02, 0), (.34, .3, .26), m, 'metal', rot=(0, 0, math.degrees(a)), bevel=.04)
    for i in range(6): a = math.tau * (i + .5) / 6; K.box('Gear', (math.cos(a) * R * .56, math.sin(a) * R * .56, 0), (R * .46, .15, .13), m, 'metal', rot=(0, 0, math.degrees(a)), bevel=.03); K.ball('Gear', (math.cos(a) * R * .86, math.sin(a) * R * .86, .14), .055, G3, 'metal', u=8, v=6)
    K.ball('Gear', (0, 0, .06), (.2, .2, .16), G2, 'metal')
    for a, l, w in ((38, 1.42, .1), (-62, 1.0, .12)): K.slab('Gear', [(-w * .5, -.3), (w * .5, -.3), (w * .6, l * .62), (w * 1.6, l * .7), (0, l), (-w * 1.6, l * .7), (-w * .6, l * .62)], .09, 1, 'metal', T4(0, 0, .2, 0, 0, a), bevel=0, seg=1, neon=True)
    # 太鼓の わ
    P = [V((math.cos(D(a)) * 1.5, math.sin(D(a)) * 1.5 + .1, 0)) for a in range(-34, 215, 8)]; K.tube('Taiko', P, .06, G, 'metal', seg=7)
    for a in (-24, 33, 90, 147, 204): c = V((math.cos(D(a)) * 1.5, math.sin(D(a)) * 1.5 + .1, 0)); drum(K, 'Taiko', T4(c.x, c.y, 0, 0, 0, a - 90), .4, .42, (1, -1), BK, red, 8, False, 14)
    for x in (1, -1): K.tube('Taiko', [(x * .3, -.1, -.24), (x * .8, -.45, -.12), P[0 if x > 0 else -1]], .055, G, 'metal', seg=6)
    # 角つきの ひたいあて（頭の まんなかが 原点。頭は 1.2 の はば）
    K.tube('Horns', smooth([(-.66, .2, .1), (-.6, .24, -.4), (-.3, .26, -.64), (0, .24, -.7), (.3, .26, -.64), (.6, .24, -.4), (.66, .2, .1)], 4), .075, G, 'metal', seg=7)
    K.slab('Horns', [(-.34, .1), (-.16, .2), (0, .36), (.16, .2), (.34, .1), (.2, -.06), (0, -.2), (-.2, -.06)], .1, m, 'metal', T4(0, .28, -.7, 8), bevel=.03); K.gem('Horns', (0, .3, -.76), (0, 0, -1), .08, .09, rgb('c8202c'), n=6)
    for x in (1, -1):
        K.ring('Horns', (x * .5, .38, -.36), .2, .06, G, rot=(-24, 0, x * -36), seg=18, rs=6)
        Q = smooth([(x * .47, .34, -.35), (x * .72, .56, -.42), (x * .92, .88, -.42), (x * .86, 1.24, -.36), (x * .7, 1.5, -.3)], 5); K.tube('Horns', Q, [.19 * (1 - (i / (len(Q) - 1)) ** 1.5) + .008 for i in range(len(Q))], lambda c, n: lerp(rgb('1c181c'), rgb('5a4a48'), n.y * .4 + .4), 'metal', seg=9)
        [K.ring('Horns', Q[k], .19 * (1 - (k / (len(Q) - 1)) ** 1.5) + .012, .016, rgb('0e0c0e'), rot=(0, 0, x * (-50 + k * 9)), seg=12, rs=4) for k in (4, 7, 10)]


ONI = {'oni': (oni, 'ff7a24'), 'g_oni': (g_oni, 'ff7a24'), 'onifx': (onifx, 'ff7a24'), 'oni2': (oni2, 'ff6a1a'), 'g_oni2': (g_oni2, 'ff6a1a'), 'riftgear': (riftgear, '5fe6ff')}
