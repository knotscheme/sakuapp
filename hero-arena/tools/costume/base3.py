"""初期キャラ 10体の 作り直し（第3世代）。選択画面の 絵 art/ch_*.png に よせる。
 * 筋肉や ひびを こまかく ほった もとの 形から、かるい 形へ「インクの 絵」を やきこむ（build.py の B3）
 * 手・うで・すね・足は ふだんの 装備（g_）と 変身後で おなじ 形"""
from chars import *
import base2
D_ = math.radians
leaf2, crack = base2.leaf2, base2.crack


# ================================================================ 彫刻の どうぐ
def sculpt(K, part, vox=.024, smooth=2, kind=None, keep=()):
    """いままでの 部品を こまかい ねんどに する（へらさない）"""
    L = [o for o in K.objs.get(part, []) if o not in keep and not o.get('done')]
    if not L: return
    rest = [o for o in K.objs[part] if o not in L]; kd = KDTree(sum(len(o.data.polygons) for o in L)); cols = []
    for o in L:
        at = o.data.color_attributes['Col'].data
        for p in o.data.polygons: kd.insert(p.center, len(cols)); cols.append(tuple(at[p.loop_indices[0]].color[:3]))
    kd.balance(); k = kind or L[0]['kind']; o = K.join(L); m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = vox
    if smooth: m = o.modifiers.new('s', 'SMOOTH'); m.factor = .5; m.iterations = smooth
    K.apply(o)
    for p in o.data.polygons: p.use_smooth = True
    K.paint(o, lambda c, n: cols[kd.find(c)[1]]); o['kind'] = k; o['done'] = 1; K.objs[part] = rest + [o]; return o


def mus(K, part, a, b, r, col, kind, flat=1, n=7, fat=1, bend=(0, 0, 0)):
    """つむの 形の 筋肉（a から b へ、まんなかが ふくらむ）"""
    a, b, m = V(a), V(b), V(bend); P = [a.lerp(b, i / n) + m * (4 * (i / n) * (1 - i / n)) for i in range(n + 1)]; return K.tube(part, P, [r * (.4 + .6 * math.sin(math.pi * (.06 + .88 * i / n)) ** (.75 / fat)) for i in range(n + 1)], col, kind, seg=12, flatz=flat)


def bod(K, col, kind, w=1, d=1, pec=1, waist=1, vox=.024, sj=None):
    """ひきしまった むね・せなか"""
    P = CHEST; b = lambda c, r, rot=None: K.ball(P, c, r, col, kind, rot=rot, u=20, v=14)
    K.loft(P, [(-.88, .46 * w * waist, .33 * d), (-.6, .52 * w * waist, .37 * d), (-.2, .62 * w, .4 * d), (.25, .78 * w, .43 * d), (.6, .86 * w, .42 * d), (.86, .6 * w, .34 * d), (1.02, .3, .3), (1.18, .25, .27)], col, kind, seg=24)
    for x in (1, -1):
        b((x * .43 * w, .56, -.3 * d), (.44 * w, .3, .26 * pec), (0, 0, x * -10)); b((x * .56 * w, .68, -.24 * d), (.4 * w, .2, .22 * pec), (0, 0, x * 14))
        mus(K, P, (x * .06, 1.02, -.24), (x * .92 * w, .92, -.08), .075, col, kind)                 # さこつ
        mus(K, P, (x * .12, 1.24, .1), (x * .95 * w, .86, .04), .21, col, kind); mus(K, P, (x * .2, 1.1, .22), (x * .3, .2, .36 * d), .24, col, kind)   # そうぼう筋
        b((x * .74 * w, .16, .08), (.22 * w, .58, .32 * d), (0, 0, x * -15)); b((x * .5 * w, .58, .3 * d), (.32 * w, .26, .2), (0, 0, x * 25)); b((x * .56 * w, .2, .26 * d), (.32 * w, .36, .2), (0, 0, x * -20))
        mus(K, P, (x * .13, .2, .4 * d), (x * .16, -.86, .3 * d), .13, col, kind)
        for i in range(4): mus(K, P, (x * (.84 - .05 * i) * w, .24 - .17 * i, -.02), (x * (.5 - .02 * i) * w, .08 - .17 * i, -.37 * d), .085, col, kind)   # わきの ぎざぎざ
        for i, y in enumerate((.12, -.13, -.38, -.66)): K.box(P, (x * .165 * w, y, (-.4 + .02 * i) * d), (.3 * w, .22 if i < 3 else .34, .2), col, kind, bevel=.075, seg=3)   # 腹筋
        mus(K, P, (x * .52 * w * waist, -.28, -.2 * d), (x * .34 * w * waist, -.9, -.26 * d), .14, col, kind)
    if sj:   # かたの つけね：うでと すきまなく つながる
        for x in (1, -1): b((x * sj * .86, .72, 0), (.26, .27, .32 * d)); mus(K, P, (x * .42 * w, .6, -.32 * d), (x * sj * 1.04, .68, -.1), .15, col, kind); mus(K, P, (x * .5 * w, .5, .32 * d), (x * sj * 1.04, .68, .1), .16, col, kind)
    sculpt(K, P, vox)


def hip2(K, col, kind, w=1, d=1, vox=.026):
    K.loft(HIP, [(-1.32, .16 * w, .22 * d), (-1.2, .36 * w, .32 * d), (-.95, .56 * w, .39 * d), (-.68, .52 * w, .37 * d), (-.46, .46 * w, .33 * d)], col, kind, seg=24)
    for x in (1, -1): mus(K, HIP, (x * .56 * w, -.5, -.16 * d), (x * .08, -1.16, -.32 * d), .11, col, kind); K.ball(HIP, (x * .28 * w, -.96, .2 * d), (.3 * w, .27, .25 * d), col, kind); K.ball(HIP, (x * .46 * w, -.86, -.06), (.2 * w, .26, .26 * d), col, kind)
    K.ball(HIP, (0, -1.08, -.24 * d), (.17, .2, .16), col, kind); sculpt(K, HIP, vox)


def uarm(K, col, kind, s=1, cx=1.46, vox=.022):
    U = UA; X = lambda dx: cx + dx * s; K.ball(U, (1.34, .74, 0), (.27 * s, .28 * s, .3 * s), col, kind, u=18, v=14)
    K.loft(U, [(.9, .16 * s, .17 * s, cx - .06, 0), (.5, .22 * s, .22 * s, cx + .01, 0), (.05, .18 * s, .19 * s, 1.49, 0), (-.2, .15 * s, .16 * s, 1.5, 0)], col, kind)
    mus(K, U, (X(-.16), .96, -.12 * s), (X(.12), .3, -.2 * s), .2 * s, col, kind); mus(K, U, (X(-.02), 1.02, 0), (X(.2), .28, 0), .24 * s, col, kind, bend=(.1 * s, 0, 0)); mus(K, U, (X(-.16), .94, .14 * s), (X(.12), .3, .2 * s), .2 * s, col, kind)   # さんかく筋 3つ
    mus(K, U, (X(-.02), .52, -.13 * s), (1.5, -.16, -.12 * s), .185 * s, col, kind, fat=1.4); mus(K, U, (X(-.14), .5, -.02 * s), (1.45, -.16, -.06 * s), .14 * s, col, kind)
    mus(K, U, (X(.04), .5, .16 * s), (1.5, -.14, .14 * s), .19 * s, col, kind, fat=1.2); mus(K, U, (X(.14), .4, .04 * s), (1.56, -.12, .06 * s), .15 * s, col, kind); K.ball(U, (1.5, -.13, .02 * s), (.215 * s, .2, .235 * s), col, kind); sculpt(K, U, vox)


def farm(K, col, kind, s=1, vox=.022, done=True):
    K.ball(LA, (1.5, .02, .02 * s), (.22 * s, .2, .24 * s), col, kind)
    K.loft(LA, [(.18, .15 * s, .16 * s, 1.5, 0), (-.2, .22 * s, .24 * s, 1.5, 0), (-.6, .17 * s, .19 * s, 1.5, 0), (-.88, .15 * s, .18 * s, 1.5, 0)], col, kind)
    for a, r, y in ((-70, .16, .12), (-15, .17, .2), (40, .15, .14), (95, .15, .08), (150, .14, .08), (215, .15, .1)): a = D_(a); mus(K, LA, (1.5 + math.cos(a) * .13 * s, y, math.sin(a) * .14 * s), (1.5 + math.cos(a + .5) * .13 * s, -.8, math.sin(a + .5) * .15 * s), r * s, col, kind, bend=(math.cos(a) * .07 * s, .0, math.sin(a) * .07 * s), fat=.8)
    if done: sculpt(K, LA, vox)


def thigh(K, col, kind, s=1, vox=.024):
    K.loft(UL, [(-.82, .2 * s, .22 * s, .47, 0), (-1.2, .28 * s, .3 * s, .48, 0), (-1.7, .22 * s, .24 * s, .5, 0), (-1.98, .17 * s, .19 * s, .5, 0)], col, kind)
    for a, b, r in (((.5, -.86, -.16), (.5, -1.84, -.14), .2), ((.68, -.92, -.08), (.62, -1.8, -.12), .2), ((.34, -1.15, -.12), (.4, -1.88, -.13), .18), ((.72, -1.0, .12), (.6, -1.86, .1), .18), ((.3, -.92, .04), (.4, -1.5, .06), .2), ((.42, -.95, .18), (.42, -1.9, .14), .2), ((.6, -.95, .2), (.58, -1.9, .13), .18)):
        q = lambda p: ((p[0] - .5) * s + .5, p[1], p[2] * s); mus(K, UL, q(a), q(b), r * s, col, kind, fat=1.1)
    K.ball(UL, (.5, -1.86, 0), (.23 * s, .2, .25 * s), col, kind)
    mus(K, UL, (.7 * s + .15 * (1 - s), -.84, -.2 * s), (.32, -1.8, -.1 * s), .07 * s, col, kind); sculpt(K, UL, vox)


def calf(K, col, kind, s=1, vox=.024, done=True):
    K.loft(LL, [(-1.72, .17 * s, .19 * s, .5, 0), (-2.1, .2 * s, .22 * s, .5, .02), (-2.6, .15 * s, .17 * s, .5, .02), (-2.92, .15 * s, .18 * s, .5, .01)], col, kind)
    q = lambda x, y, z: ((x - .5) * s + .5, y, z * s); K.ball(LL, (.5, -1.84, .02), (.22 * s, .2, .235 * s), col, kind)
    for a, b, r in (((.6, -1.78, .1), (.54, -2.62, .1), .17), ((.4, -1.78, .1), (.46, -2.55, .1), .165), ((.52, -1.9, -.14), (.5, -2.84, -.12), .11), ((.64, -1.9, -.02), (.58, -2.84, -.02), .13), ((.38, -2.0, -.04), (.42, -2.84, -.02), .11)): mus(K, LL, q(*a), q(*b), r * s, col, kind)
    K.box(LL, q(.5, -1.88, -.18), (.24 * s, .27, .16 * s), col, kind, bevel=.07); K.tube(LL, [q(.5, -2.5, .16), q(.5, -2.95, .13)], .06 * s, col, kind)
    if done: sculpt(K, LL, vox)


def fist2(K, col, kind, s=1, vox=.019, nail=None, done=True):
    """にぎりこぶし：ゆびの ふし・親ゆび まで"""
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s)
    K.loft(HAND, [(-.72, .17 * s, .2 * s, 1.5, 0), (-.84, .19 * s, .24 * s, 1.5, 0, 2.6), (-.8 - .3 * s, .19 * s, .33 * s, 1.52, 0, 3), (-.8 - .42 * s, .13 * s, .32 * s, 1.52, 0, 3)], col, kind, seg=20)
    for i, z in enumerate((-.25, -.085, .08, .235)):
        r = (.093, .1, .096, .084)[i] * s; e = (0, .02, .01, -.03)[i]
        K.tube(HAND, [o(.14, -.2, z * .85), o(.2, -.4 - e, z), o(.12, -.54 - e, z), o(-.06, -.56 - e, z), o(-.17, -.45 - e, z), o(-.16, -.3, z)], [r * .7, r * 1.02, r, r * .98, r * .95, r * .8], col, kind, seg=10); K.ball(HAND, o(.2, -.41 - e, z), r * 1.14, col, kind); K.ball(HAND, o(-.03, -.575 - e, z), r * 1.04, col, kind); mus(K, HAND, o(.16, -.02, z * .5), o(.2, -.38, z), .045 * s, col, kind)
        if nail: K.box(HAND, o(-.235, -.4 - e, z), (.05 * s, .1 * s, .1 * s), nail, kind, bevel=.02)
    K.tube(HAND, [o(.0, -.1, -.2), o(-.08, -.24, -.36), o(-.17, -.4, -.33), o(-.25, -.47, -.18), o(-.27, -.49, -.06)], [.1 * s, .115 * s, .1 * s, .092 * s, .07 * s], col, kind, seg=10); K.ball(HAND, o(-.17, -.41, -.33), .112 * s, col, kind)
    if done: sculpt(K, HAND, vox * max(.85, s ** .5), 1)


def claw2(K, col, kind, cl, s=1, ln=.5, neon=False, tufts=None, spread=1.0, vox=.019):
    """ひらいた ツメの 手：ふしの めだつ ゆび"""
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s); C = []
    K.loft(HAND, [(-.72, .15 * s, .19 * s, 1.5, 0), (-.8 - .1 * s, .17 * s, .25 * s, 1.5, 0, 2.5), (-.8 - .34 * s, .14 * s, .33 * s, 1.52, 0, 3), (-.8 - .42 * s, .1 * s, .3 * s, 1.53, 0, 3)], col, kind, seg=20)
    for i, z in enumerate((-.26, -.09, .09, .26)):
        L = (.94, 1.06, 1.02, .84)[i]; r = .085 * s; a, b, c, d = o(.05, -.32, z), o(.17, -.4 - .16 * L, z * 1.35 * spread), o(.13, -.44 - .34 * L, z * 1.6 * spread), o(-.02, -.46 - .5 * L, z * 1.75 * spread)
        K.tube(HAND, [a, b, c, d], [r, r * .95, r * .82, r * .66], col, kind, seg=10); K.ball(HAND, a, r * 1.2, col, kind); K.ball(HAND, b, r * 1.2, col, kind); K.ball(HAND, c, r * 1.06, col, kind); mus(K, HAND, o(.1, -.05, z * .5), o(.13, -.36, z), .05 * s, col, kind); C.append((V(d), V(o(-.19, -.46 - .5 * L - ln * L, z * 1.95 * spread)), V((.05 * s, 0, 0)), r))
    a, b, c = o(-.05, -.12, -.2), o(-.15, -.28, -.42), o(-.24, -.44, -.46); K.tube(HAND, [a, b, c], [.1 * s, .095 * s, .07 * s], col, kind, seg=10); K.ball(HAND, b, .108 * s, col, kind); C.append((V(c), V(o(-.42, -.46 - ln * .75, -.42)), V((-.0, 0, -.04)), .08 * s))
    sculpt(K, HAND, vox * max(.85, s ** .5), 1)
    for a, t, m, r in C: K.horn(HAND, a, t, r * .95, 1 if neon else cl, 'clean', bend=m, n=5, seg=7, neon=neon)
    return C


def boot2(K, col, kind, s=1, sole=None, vox=.022, toe=1, done=True):
    K.loft(FOOT, [(-2.98, .23 * s, .44 * s, .5, -.16 * s, 2.8), (-2.86, .24 * s, .46 * s, .5, -.16 * s, 2.6), (-2.76, .21 * s, .34 * s, .5, -.08 * s, 2.3), (-2.62, .175 * s, .2 * s, .5, .02 * s), (-2.55, .17 * s, .19 * s, .5, .02 * s)], col, kind, seg=24); K.ball(FOOT, (.5, -2.86, -.4 * s), (.22 * s, .13, .24 * s * toe), col, kind); K.ball(FOOT, (.5, -2.84, .16 * s), (.18 * s, .14, .16 * s), col, kind)
    if done: sculpt(K, FOOT, vox, 1)
    if sole: K.loft(FOOT, [(-3.01, .25 * s, .49 * s, .5, -.17 * s, 2.8), (-2.94, .265 * s, .51 * s, .5, -.17 * s, 2.8)], sole, 'inkm', seg=28, sub=1)


def neck(K, col, kind, s=1): K.loft(HEAD, [(.94, .22 * s, .23 * s), (1.12, .2 * s, .21 * s, 0, .02), (1.34, .22 * s, .24 * s, 0, .02)], col, kind)


def glowpaint(K, col, r=.07, k=.6, kinds=None):
    """光る 線の まわりを そめる（やきこむ 絵に 光が にじむ）"""
    for p, L in K.neon.items():
        Q = [v.co.copy() for o in L for v in o.data.vertices]
        if not Q or p not in K.objs: continue
        kd = KDTree(len(Q)); [kd.insert(q, i) for i, q in enumerate(Q)]; kd.balance()
        for o in K.objs[p]:
            if o['kind'][:4] == 'cyl:': continue
            me = o.data; a = me.color_attributes['Col'].data; T = [math.exp(-(kd.find(v.co)[2] / r) ** 2) * k for v in me.vertices]
            for l in me.loops:
                t = T[l.vertex_index]
                if t > .02: a[l.index].color = (*lerp(a[l.index].color[:3], col, t), 1)


def slash(K, part, pts, w, bvh=None, lift=.012, seg=5, n=12):
    """筆の いきおいの ある 光る しま（まんなかが 太く、先が ほそい）"""
    b = bvh or K.surf(part); C = [V(p) for p in pts]; Q = []
    for i in range(n + 1):
        t = i / n * (len(C) - 1); j = min(len(C) - 2, int(t)); u = t - j; a0, a1, a2, a3 = C[max(0, j - 1)], C[j], C[j + 1], C[min(len(C) - 1, j + 2)]; p = .5 * (2 * a1 + (a2 - a0) * u + (2 * a0 - 5 * a1 + 4 * a2 - a3) * u * u + (3 * a1 - a0 - 3 * a2 + a3) * u ** 3); c, nn, _, _ = b.find_nearest(p); Q.append((c + nn * lift, nn))
    for _ in range(2): Q = [Q[0]] + [((Q[i - 1][0] + 2 * Q[i][0] + Q[i + 1][0]) / 4, (Q[i - 1][1] + 2 * Q[i][1] + Q[i + 1][1]).normalized()) for i in range(1, n)] + [Q[n]]
    bm = bmesh.new(); R = []
    for i, (p, nn) in enumerate(Q):
        d = (Q[min(n, i + 1)][0] - Q[max(0, i - 1)][0]).normalized(); x = nn.cross(d).normalized(); t = i / n; h = max(.004, w * math.sin(math.pi * t ** .7) ** .9 * (.9 + .2 * (i % 4 == 1)))
        R.append([bm.verts.new(q) for q in (p + x * h - nn * .03, p + nn * .012, p - x * h - nn * .03, p - nn * .05)])
    for a, c in zip(R, R[1:]):
        for j in range(4): bm.faces.new((a[j], a[(j + 1) % 4], c[(j + 1) % 4], c[j]))
    bm.faces.new(R[0]); bm.faces.new(R[-1]); return K.add(part, bm, 1, 'skin', neon=True)


def plate(K, part, pts, th, col, M, kind='inkm', dome=0, bevel=.03, inset=None):
    """多角形の いた。dome … まるく ふくらませる"""
    o = K.slab(part, pts, th, col, kind, M, bevel=bevel, seg=2); return o


def at(c, x, y, z):
    """x, y, z の むきと 原点で 行列に"""
    return Matrix.Translation(V(c)) @ Matrix((V(x), V(y), V(z))).transposed().to_4x4()


def face(c, out, up=(0, 1, 0)):
    o = V(out).normalized(); u = V(up); u = (u - o * u.dot(o)).normalized(); return at(c, u.cross(o), u, o)


# 体の わりあい（Mutation.FORMS と おなじ）：（部品の のびちぢみ, かたの はば, 足の つけねの はば）
def form_(h, ut, lt, ua, la, ul, ll, sh, hp): return ({'Head': (h, h, h), 'UpperTorso': ut, 'LowerTorso': lt, 'UpperArm': ua, 'LowerArm': la, 'UpperLeg': ul, 'LowerLeg': ll}, sh, hp)
# sh = (むねの がわの 関節, うでの がわの 関節)：うでの がわは さんかく筋の まんなか。ここが 外に はなれると かたが はずれて 見える
SLIMF = form_(1.12, (.86, .8, .9), (.88, .84, .92), (.93, .96, .93), (.95, .98, .95), (.94, 1.34, .94), (.94, 1.34, .94), (.84, 1.42), .84)
BULK = form_(1.08, (1.23, .87, 1.14), (.94, .86, .96), (.98, .98, .98), (1.0, 1.02, 1.0), (.98, 1.2, .98), (1.0, 1.2, 1.0), (1.07, 1.4), 1.0)
SMALLH = form_(.97, (.86, .8, .9), (.88, .84, .92), (.93, .96, .93), (.95, .98, .95), (.94, 1.34, .94), (.94, 1.34, .94), (.84, 1.42), .84)
FORM = dict(flame=SLIMF, ice=SMALLH, volt=SMALLH, wind=SLIMF, shadow=SLIMF, galaxy=form_(1.08, (.98, .82, .96), (.9, .85, .94), (.95, .96, .95), (.97, .98, .97), (.96, 1.32, .96), (.96, 1.32, .96), (.88, 1.4), .88),
            beast=form_(1.1, (.97, .82, .94), (.88, .86, .92), (.93, 1.02, .93), (.95, 1.08, .95), (.94, 1.32, .94), (.94, 1.32, .94), (.82, 1.42), .84), magnet=BULK,
            rock=form_(1.0, (1.17, .89, 1.08), (.98, .86, .98), (1.0, 1.0, 1.0), (1.03, 1.06, 1.03), (.98, 1.18, .98), (1.0, 1.16, 1.0), (1.04, 1.34), 1.04), slime=form_(1.06, (1.14, .86, 1.16), (1.1, .92, 1.14), (1.14, .96, 1.14), (1.14, 1.0, 1.14), (1.2, 1.08, 1.2), (1.18, 1.06, 1.18), (1.04, 1.36), 1.14))
FORM.update(magnet2=BULK, slime2=FORM['slime'], rock2=form_(1.0, (1.26, .92, 1.18), (1.02, .86, 1.04), (1.08, 1.02, 1.08), (1.1, 1.08, 1.1), (1.04, 1.16, 1.04), (1.06, 1.14, 1.06), (1.1, 1.34), 1.08))
FORM.update(plant2=form_(1.0, (.9, .83, .96), (.9, .86, .94), (.92, .98, .92), (.93, 1.0, .93), (.8, 1.32, .8), (.8, 1.32, .8), (.86, 1.4), .84), wind2=SLIMF, shadow2=SLIMF, galaxy2=form_(1.06, (1.0, .83, .97), (.92, .85, .95), (.96, .97, .96), (.98, .99, .98), (.97, 1.31, .97), (.97, 1.31, .97), (.89, 1.4), .89), flame2=form_(1.06, (1.04, .84, 1.02), (.92, .86, .94), (.98, 1.0, .98), (1.0, 1.02, 1.0), (.98, 1.3, .98), (.98, 1.3, .98), (.92, 1.4), .92),
            ice2=form_(1.02, (1.02, .84, 1.0), (.94, .86, .94), (.98, .98, .98), (1.0, 1.0, 1.0), (.98, 1.3, .98), (.98, 1.3, .98), (.9, 1.4), .92),
            volt2=form_(1.0, (.94, .82, .94), (.9, .85, .92), (.95, .98, .95), (.97, 1.0, .97), (.95, 1.33, .95), (.95, 1.33, .95), (.86, 1.4), .86),
            beast2=form_(1.1, (1.0, .83, .97), (.9, .86, .94), (.95, 1.02, .95), (.97, 1.08, .97), (.95, 1.32, .95), (.95, 1.32, .95), (.85, 1.42), .85))
B3 = {}
DARK = {}
def reg(name, col, tris):
    def f(fn): B3[name] = (fn, col, tris); return fn
    return f


import importlib
for m_ in ('b3_a', 'b3_b', 'b3_c', 'b4', 'b5', 'b6', 'b7'):
    try: importlib.import_module(m_)
    except ModuleNotFoundError as e:
        if e.name != m_: raise
BASE3 = {k: v[:2] for k, v in B3.items()}
