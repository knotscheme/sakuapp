"""進化アバターの 顔 その3"""
import face3
from face3 import *
from kit import *
import b3_a, b4, b5, b6
from face5 import fixd, nh, X
from chars import lerp


@reg('plant2')
def plant2(K):
    """白い 木の はだ・しわの ある 顔・青みどりの 目・葉の かみ・えだの 角"""
    s = Skull('plant2', shape(.37, .35, .3, .19, 2.5, 1.04), 'dcd6c8'); carve(s, 1.2); I = '2c2822'; R = random.Random(6)
    for i in range(70): a = R.random() * 180; y = 1.05 + R.random() * 1.0; l = .08 + .16 * R.random(); s.line([(a, y), (a + R.uniform(-3, 3), y + l * .5), (a + R.uniform(-4, 4), y + l)], .007, '8d8676' if i % 3 else '5c564a', 2)
    s.poly([(2, 1.76), (12, 1.77), (46, 1.92), (46, 1.83), (30, 1.75), (6, 1.68)], 'f6f2e6', a=.95, blur=.008); s.poly([(6, 1.7), (30, 1.76), (44, 1.81), (38, 1.6), (12, 1.57)], '4a5a4e', a=.9, blur=.014); s.line([(1, 1.7), (10, 1.7), (28, 1.765), (46, 1.865)], .024, I, 2)
    for x in (3, 9, 16, 24): s.line([(x * .5, 1.8), (x, 1.92), (x * 1.5, 2.06)], .012, I, 2, h=-.01)
    s.poly([(0, 1.7), (3, 1.7), (7, 1.51), (0, 1.48)], 'faf6ec', a=.9, blur=.008); s.line([(4, 1.68), (7, 1.56), (11, 1.5), (3, 1.475)], .011, I, 2); s.line([(12, 1.52), (21, 1.42), (20, 1.26)], .014, I, 2, h=-.01); s.line([(24, 1.56), (34, 1.48), (42, 1.54)], .01, I, 2)
    # とじた 口：への字に きゅっと むすぶ
    s.poly([(0, 1.36), (7, 1.365), (16, 1.32), (17, 1.295), (8, 1.32), (0, 1.315)], 'b3ab9b', a=.85, blur=.006); s.line([(0, 1.31), (8, 1.315), (16, 1.288), (20, 1.25)], .019, I, 2, h=-.012); s.poly([(0, 1.295), (8, 1.295), (13, 1.27), (8, 1.245), (0, 1.245)], 'f3eee0', a=.75, blur=.008); s.line([(0, 1.225), (9, 1.23), (13, 1.215)], .009, I, 2)
    G = [[(36, 1.62), (44, 1.5), (40, 1.38), (48, 1.24)], [(60, 1.9), (66, 1.7), (60, 1.5)]]
    for L in G: s.line(L, .04, '2fae9a', blur=.012, a=.8)
    s.line([(12, 1.66), (24, 1.69), (38, 1.75)], .08, '3fe0c4', blur=.022, a=.75); s.soft(.004); s.build(K, 'inkw'); s.eye(K, [(10, 1.67), (22, 1.72), (38, 1.765)], [(12, 1.635), (24, 1.643), (37, 1.705)], lift=.016)
    for L in G: s.eye(K, [(a + .9, y) for a, y in L], [(a - .9, y) for a, y in L], lift=.008, n=9, rows=1, sharp=True)
    i, _ = nh(K); o = K.loft(HEAD, [(.94, .21, .22), (1.12, .2, .21, 0, .02), (1.34, .22, .24, 0, .04)], b6.WB, 'inkw'); o['neck'] = 1
    b6.teal(K, 1.98, .37, .95, 46, .08); b6.antler(K, .92, 1.86, .26)
    for x in (1, -1):
        for q in ((.3, 1.62, .34), (.32, 1.46, .28)): K.horn(HEAD, (x * q[0], q[1], .02), (x * (q[0] + .24), q[1] + q[2] * .7, .16), .07, b6.WB, 'inkw', n=4, seg=6)
    fixd(K, i)


@reg('wind2')
def wind2(K):
    """蒼い 竜：うろこ・銀の つの・きば・ひれ"""
    from skimage.measure import marching_cubes; h = .0125; XX, Y, Z = np.meshgrid(np.arange(-.5, .5 + h, h), np.arange(.86, 2.2, h), np.arange(-1.0, .52, h), indexing='ij'); AX = np.abs(XX)
    def cap(a, b, ra, rb, fy=1.0):
        a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(((AX - a[0]) * d[0] + (Y - a[1]) * d[1] + (Z - a[2]) * d[2]) / (d @ d), 0, 1); return np.sqrt((AX - a[0] - d[0] * t) ** 2 + ((Y - a[1] - d[1] * t) / fy) ** 2 + (Z - a[2] - d[2] * t) ** 2) - (ra + (rb - ra) * t)
    def ell(c, r): q = np.sqrt(((AX - c[0]) / r[0]) ** 2 + ((Y - c[1]) / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2); return (q - 1) * min(r)
    def un(a, b, k): e = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - e) + a * e - k * e * (1 - e)
    def cut(a, b, k): return -un(-a, b, k)
    f = ell((0, 1.72, .06), (.3, .27, .36)); f = un(f, cap((0, 1.7, -.16), (0, 1.6, -.74), .2, .125, .82), .09); f = un(f, ell((.2, 1.58, .0), (.14, .17, .22)), .07); f = un(f, cap((.07, 1.8, -.4), (.3, 1.97, -.06), .055, .07), .035); f = un(f, cap((.05, 1.74, -.4), (.05, 1.68, -.74), .04, .035), .03); f = un(f, cap((.075, 1.68, -.76), (.075, 1.665, -.8), .05, .04), .03)
    f = cut(f, cap((.075, 1.665, -.88), (.085, 1.685, -.8), .022, .018), .015); f = cut(f, cap((.1, 1.735, -.42), (.25, 1.81, -.28), .046, .042), .03); f = un(f, cap((.09, 1.785, -.46), (.29, 1.885, -.24), .026, .028), .022); f = un(f, cap((.13, 1.545, -.3), (.1, 1.52, -.74), .05, .045), .04)
    j = cap((0, 1.42, -.06), (0, 1.2, -.6), .16, .095, .75); j = un(j, cap((.13, 1.43, -.1), (.08, 1.255, -.58), .045, .035), .03); f = un(f, j, .035); f = un(f, cap((0, 1.35, .14), (0, .9, .1), .25, .27), .1); f = cut(f, cap((0, 1.47, -.18), (0, 1.355, -.72), .105, .08, 1.3), .02)
    vs, fs, _, _ = marching_cubes(f, 0, spacing=(h, h, h)); vs += np.array([-.5, .86, -1.0]); bm = bmesh.new(); B = [bm.verts.new(v) for v in vs]
    for a, b, c in fs: bm.faces.new((B[a], B[c], B[b]))
    bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    # うろこ：たねの 点へ いちばん 近い 2点の 差で ふちを かく
    from scipy.spatial import cKDTree; bm.verts.ensure_lookup_table(); R = random.Random(4); Q = [v.co.copy() for v in bm.verts if v.co.x >= 0]; R.shuffle(Q); Q = Q[:5000]; S_ = []
    for q in Q:
        r = .034 + .03 * max(0, min(1, (q.z + .75) / .8))
        if all((q - p).length > r for p in S_): S_.append(q)
        if len(S_) > 900: break
    T = cKDTree(np.array(S_)); memo = {}; VV = [v.co.copy() for v in bm.verts]; D2, I2 = T.query(np.abs(np.array(VV) * [1, 0, 0]) + np.array(VV) * [0, 1, 1], k=2); QQ = {tuple(p): (D2[i], I2[i]) for i, p in enumerate(VV)}
    def col(p, n):
        k = tuple(p)
        if k in memo: return memo[k]
        q = V((abs(p.x), p.y, p.z)); tt = max(0, min(1, (-q.z - .18) / .54))
        if math.hypot(q.x, (q.y - 1.47 + .115 * tt) / 1.3) < .124 - .025 * tt and q.z < -.12: c = lerp_('2a070c', '8a2630', n.y * .5 + .3)
        else:
            d, _i = QQ[k] if k in QQ else T.query(q, k=2); e = max(0, min(1, (d[1] - d[0]) / .012)); w = max(0, min(1, (1.34 - q.y) * 6)) * (q.z < -.05); c = lerp(rgb('1d2c58'), rgb('6685c4'), max(0, min(1, n.y * .5 + .35 + .22 * ((_i[0] * 7 % 5) / 4 - .5)))); c = lerp(c, rgb('8aa3d4'), w * .4); c = tuple(v * (.3 + .7 * e) for v in c)
        memo[k] = c
        return c
    bm.normal_update(); CV = [col(v.co, v.normal) for v in bm.verts]   # 頂点の 色を さきに ぜんぶ きめる
    o = K.add(HEAD, bm, 1, 'inkfur2'); me = o.data; vi = np.empty(len(me.loops), 'i'); me.loops.foreach_get('vertex_index', vi); me.color_attributes['Col'].data.foreach_set('color', np.c_[np.array(CV)[vi], np.ones(len(vi))].astype('f4').ravel()); o['done'] = 1; o.data.set_sharp_from_angle(angle=math.pi)
    for x in (1, -1): K.tube(HEAD, [(x * .115, 1.733, -.425), (x * .15, 1.752, -.41), (x * .19, 1.773, -.38), (x * .23, 1.796, -.335), (x * .265, 1.82, -.285)], [.008, .03, .037, .031, .008], 1, seg=12, neon=True)
    IV = lambda c, n: lerp_('b8b4a8', 'ffffff', n.y * -.2 + .75); K.tube(HEAD, [(0, 1.38, -.2), (0, 1.35, -.42), (0, 1.31, -.64), (0, 1.33, -.74)], [.07, .07, .045, .01], rgb('c2505e'), 'clean', seg=10, flatz=.45)
    for x in (1, -1):
        for z, l, r, w in ((-.8, .08, .022, .03), (-.74, .19, .038, .085), (-.65, .08, .026, .11), (-.57, .1, .03, .12), (-.49, .08, .028, .126), (-.41, .08, .028, .13), (-.33, .06, .024, .13)): K.horn(HEAD, (x * w, 1.51, z), (x * w * 1.02, 1.51 - l, z - .012), r, IV, 'clean', n=3, seg=7, bend=(0, 0, -.012))
        for z, l, r, w, y in ((-.66, .06, .02, .03, 1.27), (-.61, .16, .034, .075, 1.26), (-.52, .07, .024, .09, 1.29), (-.44, .07, .024, .1, 1.32), (-.36, .06, .024, .11, 1.35)): K.horn(HEAD, (x * w, y, z), (x * w, y + l, z - .01), r, IV, 'clean', n=3, seg=7)
        for i, (y, z, l) in enumerate(((1.86, .1, .42), (1.7, .1, .46), (1.54, .08, .4), (1.4, .04, .3))): K.horn(HEAD, (x * .26, y, z), (x * (.26 + l * .75), y + l * (.45 - .22 * i), z + l * .7), .085, b6.dr, 'ink', n=4, seg=5, bend=(x * .03, 0, -.04))
        for z, y in ((-.2, 1.36), (-.36, 1.28)): K.horn(HEAD, (x * .15, y, z), (x * .27, y - .1, z + .08), .035, b6.SIL, 'inkm', n=3, seg=6)
    for i in range(6): K.horn(HEAD, (0, 1.95 - .03 * i * (i > 1), -.16 + .12 * i), (0, 2.2 - .05 * i * (i > 1), .0 + .16 * i), .075, b6.dr, 'ink', n=3, seg=5)
    for i in range(3): K.horn(HEAD, (0, 1.2 - .0 * i, -.6 + .12 * i), (0, 1.07 - .02 * i, -.62 + .12 * i), .035, b6.SIL, 'inkm', n=3, seg=6)
    for D in (K.objs, K.neon):
        for o in D[HEAD]:
            for v in o.data.vertices: k = max(0, min(1, (-.3 - v.co.z) / .3)); v.co.z = v.co.z if v.co.z > -.3 else -.3 + (v.co.z + .3) * .8; v.co.x *= 1.04 + .12 * k
    b6.dhorns(K, .92, 1.88, .2, -.02)


@reg('galaxy2')
def galaxy2(K):
    old = face3.Skull; new = lambda n, *a: old('galaxy2', *a)
    face3.Skull = new
    try: face3.galaxy(K)
    finally: face3.Skull = old
    i, _ = nh(K); b6.halo2(K, 2.36, .46); fixd(K, i)


@reg('shadow2')
def shadow2(K):
    """顔は まっくら。ふかい フードの おくで 赤い 目だけが 光る"""
    B = rgb('020202'); H = HEAD; K.loft(H, [(.94, .24, .24), (1.3, .26, .26)], B, 'inkb'); K.ball(H, (0, 1.58, .02), (.36, .46, .38), B, 'inkb', u=22, v=16)
    for x in (1, -1): K.slab(H, [(.045, -.04), (.12, -.055), (.215, .02), (.255, .1), (.17, .05), (.07, .012)], .05, 1, 'skin', Matrix.Translation((0, 1.6, -.37)) @ Euler((0, x * -.3, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((x, 1, 1, 1)), bevel=0, neon=True)
    A = (140, 400); S_ = [(1.0, .4, .42, 0, .05, 2.4), (1.25, .43, .47, 0, .02, 2.4), (1.55, .455, .52, 0, -.03, 2.3), (1.78, .44, .52, 0, -.04, 2.2), (1.96, .37, .45, 0, -.02, 2.1), (2.1, .22, .3, 0, .05), (2.15, .05, .08, 0, .1)]
    K.loft(H, S_, b6.HD, 'ink', seg=32, arc=A, th=.05); K.loft(H, [(1.8, .44, .53, 0, -.045, 2.2), (1.96, .375, .46, 0, -.02, 2.1), (2.1, .23, .31, 0, .05), (2.16, .05, .08, 0, .1)], b6.HD, 'ink', seg=32); K.horn(H, (0, 1.98, .24), (0, 2.08, .78), .24, b6.HD, 'ink', n=5, seg=9, bend=(0, .08, 0))
    for x in (1, -1):   # フードの ふち
        P = []
        for y, rx, rz, cx, cz, *e in S_[:4]: a = math.radians(40); P.append((x * math.cos(a) ** (2 / 2.3) * (rx + .03), y, cz - math.sin(a) ** (2 / 2.3) * (rz + .03)))
        P += [(x * .22, 1.84, -.56), (0, 1.88, -.6)]; K.tube(H, P, [.05, .06, .065, .06, .055, .05], b6.HD, 'ink', seg=8)
    fixd(K, 0, 0)


FIT.update(plant2=(1, 1.04, 1), wind2=(1, 1, 1), galaxy2=FIT['galaxy'], shadow2=(.84, .9, .82))
