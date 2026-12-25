"""イラストに 合わせた 作り直し その4：シーズンの 限定アバター「月影の忍」
moon / moong（黒金）… 変身後、g_moon / g_moong … ふだんの 装備"""
from base3 import *
import base3, b3_b
from b4 import cnt
from b5 import mk, T_, X_, RX, RY, RZ, sheet, inset, HEXP

# 色：A = 白銀、B = 黒金。WL いた（あかるい）, RIM いたの ふち, SU 黒い 肌着, NV 紺の 布, CL マフラー, ST 革
A = dict(k='A', wh=mk('aeb9cc', 'fbfcff', .42, .62), whk='inkw', rim=mk('232b3d', '76839b', .5, .42), rk='inkm', su=mk('101218', '333948', .5, .36), nv=mk('141d33', '34466c', .5, .4), nv2=mk('24314f', '4a5e88', .5, .45), cl=mk('8f9ab0', 'f7f9fd', .42, .66), clk='inkw', st=mk('26282f', '565a66', .4, .5), sash=mk('8d98ae', 'eef1f8', .4, .62), sk=mk('b9775c', 'f0b698', .4, .6), bolt=rgb('7a8498'), sole=rgb('11151f'), glow=rgb('58c4ff'), saya=rgb('17223c'))
B = dict(k='B', wh=mk('15161b', '5d616d', .55, .34), whk='inkm', rim=mk('8a5a16', 'ffcf5a', .5, .55), rk='inkgold', su=mk('0b0b0e', '2b2d35', .5, .34), nv=mk('0f1014', '34363f', .5, .4), nv2=mk('1c1d23', '484b56', .5, .45), cl=mk('111216', '4a4d58', .45, .5), clk='ink', st=mk('1a1a1f', '484a52', .4, .5), sash=mk('8a5a16', 'f4bf4a', .45, .5), sk=mk('b9775c', 'f0b698', .4, .6), bolt=rgb('e0a030'), sole=rgb('08080a'), glow=rgb('ffb52e'), saya=rgb('101014'))


def plt(K, C, p, P, M, th=.07, w=.035, up=.04, dome=None):
    """ふちの ある いた"""
    K.slab(p, P, th, C['rim'], C['rk'], M, bevel=.014, seg=1); K.slab(p, inset(P, w), th + up, C['wh'], C['whk'], M, bevel=.02, seg=2)


def curve(K, C, p, secs, arc, th=.05, w=.04, seg=20, sub=3, bolt=()):
    """体に そって まがる いた。secs … (y, rx, rz, cx, cz, n)。上下と よこに ふち"""
    s = [tuple(x) + (0, 0, 2.4)[len(x) - 3:] for x in secs]; r = sum(x[1] + x[2] for x in s) / 2 / len(s); da = math.degrees(w / r); d = 1 if s[0][0] > s[-1][0] else -1
    K.loft(p, s, C['rim'], C['rk'], seg=seg, sub=sub, arc=arc, th=th)
    def cut(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))
    q = s[:]; q[0] = cut(s[0], s[1], min(.45, w / max(.01, abs(s[0][0] - s[1][0])))); q[-1] = cut(s[-1], s[-2], min(.45, w / max(.01, abs(s[-1][0] - s[-2][0]))))
    K.loft(p, [(y, rx + .012, rz + .012, cx, cz, e) for y, rx, rz, cx, cz, e in q], C['wh'], C['whk'], seg=seg, sub=sub, arc=(arc[0] + da, arc[1] - da), th=th + .025)


def wraps(K, C, p, L, col=None):
    """布まき：ななめに まいた 帯。L … (y, rx, rz, cx, cz)"""
    for i, (y, rx, rz, cx, cz) in enumerate(L):
        n = 26; t = .05 * (-1) ** i; P = [(cx + math.cos(a) * rx, y + t * math.cos(a + .6), cz + math.sin(a) * rz) for a in [j / n * math.tau for j in range(n + 1)]]; K.tube(p, P, .052, col or C['nv2'], 'inkcl', seg=6, flatz=1.0)


def cres(R, k=.8, d=.42, a=60, n=20):
    """三日月の 形：口が a 度の むき"""
    a = D_(a); ox, oy = math.cos(a) * R * d, math.sin(a) * R * d; q = R * k; D = R * d; h = math.acos((D * D + R * R - q * q) / (2 * D * R)); g = math.acos((D * D + q * q - R * R) / (2 * D * q))
    A_ = [a + h + (math.tau - 2 * h) * i / n for i in range(n + 1)]; B_ = [a + math.pi - g + 0 for _ in ()]; I = [a - (math.pi - g) - (math.tau - 2 * (math.pi - g)) * i / n for i in range(n + 1)]
    return [(math.cos(t) * R, math.sin(t) * R) for t in A_] + [(ox + math.cos(t) * q, oy + math.sin(t) * q) for t in I[1:-1]]


def ears(K, C, s, o, z, k=1):
    """狐の 耳：小さめの 三角。うちがわは 紺（金）"""
    for x in (1, -1):
        M = T_(x * .235 * s, o, z) @ RZ(x * -13) @ RY(x * -16) @ RX(-6) @ X_(x) @ Matrix.Scale(s, 4)
        K.slab(HEAD, [(-.14, -.12), (.14, -.14), (.125, .06), (.06, .35 * k), (.02, .33 * k), (-.1, .08)], .09, C['wh'], C['whk'], M, bevel=.025, seg=2)
        K.slab(HEAD, [(-.08, -.03), (.082, -.04), (.075, .06), (.04, .25 * k), (-.055, .07)], .115, C['nv'] if C['k'] == 'A' else C['rim'], 'ink' if C['k'] == 'A' else 'inkgold', M @ T_(0, 0, -.004), bevel=.01, seg=1)


def tail(K, C, x0, y0, z0, L, w, dy, ph, k=1, side=0):
    """風に なびく マフラーの はし：ひだと やぶれ。黒金は 先が 金"""
    bm = bmesh.new(); R = []; n = 24; m = 8; q = random.Random(int(ph * 10) + 3); TT = [q.uniform(0, 1) for _ in range(m + 1)]; TT[m // 2] = 0
    for i in range(n + 1):
        t = i / n; yy = y0 + dy * t + .17 * math.sin(t * 6 + ph) * (.35 + t); x = x0 + side * t + .15 * math.sin(t * 5 + ph); ww = w * (.62 + .62 * math.sin(math.pi * min(1, t * 1.05)) ** .8 * .8 + .1 * t); row = []
        for j in range(m + 1):
            u = j / m * 2 - 1; e = max(0, t - .7) / .3; row.append(bm.verts.new((x + .075 * math.sin(u * 5 + t * 3) + u * .1, yy + u * ww * .5 * (1 - .55 * e * e), z0 + L * t * (1 - .3 * TT[j] * e) )))
        R.append(row)
    for a, b in zip(R, R[1:]):
        for j in range(m): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    G0, G1 = rgb('b97a1e'), rgb('ffd566')
    def c(p, nn):
        b = C['cl'](p, V((0, .55 * math.sin(p.y * 24 / k + p.z * 3) + .35, 0)))
        return b if C['k'] == 'A' else lerp(b, lerp(G0, G1, .5 + .5 * math.sin(p.y * 22)), (((p.z - z0) / L) - .62) * 3.4)
    o = K.add(CHEST, bm, c, C['clk']); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .045; K.apply(o); K.paint(o, c)


def scarf(K, C, y=1.0, r=.36, z=.02, k=1, tl=1):
    """首に ゆったり まいた 白い マフラー：前に たれる ひだ"""
    bm = bmesh.new(); n, m = 44, 16; G = []   # なめらかな 1まい：うえから 外へ 広がり、前だけ ふかく たれる
    for i in range(m + 1):
        v = i / m; row = []
        for j in range(n):
            a = j / n * math.tau; f = max(0, -math.sin(a)); dr = f ** 1.8; rip = math.sin(v * math.pi * 4.4 + .9 * math.sin(a * 2 + .6) + .5 * math.cos(a)) * (.04 + .026 * dr) * k * min(1, v * 6)
            rr = r * (.86 + .78 * v ** .8 + .2 * dr * math.sin(v * 3)) + rip; yy = y + .17 - v * (.34 + .42 * dr) + .06 * math.sin(a) * (1 - v) + rip * .6; row.append(bm.verts.new((math.cos(a) * rr * (1.02 + .12 * v), yy, z + math.sin(a) * rr * (1 + .1 * dr))))
        G.append(row)
    for a, b in zip(G, G[1:]):
        for j in range(n): bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
    fold = lambda c, nn: C['cl'](c, V((0, nn.y * .9 + .1, 0))); o = K.add(CHEST, bm, fold, C['clk']); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .06; md.offset = -1; K.apply(o); K.paint(o, fold)
    K.ball(CHEST, (.1 * k, y - .02, z + r * 1.4), (.17 * k, .14 * k, .12 * k), C['cl'], C['clk'], u=14, v=10)
    tail(K, C, .14, y + .02, z + r * 1.15, 2.6 * tl, .5 * k, .62, 0, k, .3); tail(K, C, -.08, y - .02, z + r * 1.15, 2.15 * tl, .42 * k, .12, 1.9, k, -.25)


# 刀の さや（Mutation の SAYA と おなじ むき）：左の こし
SAYA = Matrix(((0, 0, 1), (.8, -.6, 0), (.6, .8, 0))); bend = lambda t: .13 * (max(0, t) / 2.5) ** 2 * 2.4
def saya(K, C, k, x, y, z):
    M = T_(x, y, z) @ SAYA.to_4x4() @ Matrix.Diagonal((k, k, k, 1)); p = lambda t: M @ V((bend(t), t, 0)); c = lambda q, n: lerp(C['saya'], (1, 1, 1), max(0, n.y) * .12)
    K.tube(HIP, [p(t) for t in (.02, .5, 1, 1.5, 2, 2.42)], [.1 * k] * 5 + [.085 * k], c, 'inkm', seg=12, flatz=.7)
    for t in (.06, 2.38): K.tube(HIP, [p(t - .08), p(t + .08)], .117 * k, C['rim'], C['rk'], seg=12, flatz=.74)
    for t in (.42, .56): K.tube(HIP, [p(t - .05), p(t + .05)], .122 * k, C['nv2'] if C['k'] == 'A' else C['rim'], 'inkcl', seg=10, flatz=.78)


# ---------------------------------------------------------------- 手足（ふだんの 装備と おなじ 形）
def fore(K, C, s=1):
    farm(K, C['su'], 'ink', .98 * s); wraps(K, C, LA, [(-.02 - .125 * i, (.262 - .014 * i) * s, (.285 - .016 * i) * s, 1.5, .01) for i in range(7)])
    # 白い こて：外がわ。上の 角が とがる
    curve(K, C, LA, [(.1, .3 * s, .32 * s, 1.5, 0), (-.14, .325 * s, .345 * s, 1.5, 0), (-.46, .285 * s, .305 * s, 1.5, 0), (-.78, .235 * s, .26 * s, 1.5, 0)], (-62, 62), .05 * s ** .5, .042, 12, 2)
    K.slab(LA, [(-.17 * s, 0), (.17 * s, 0), (.06 * s, .2), (-.06 * s, .2)], .05, C['wh'], C['whk'], T_(1.5 + .335 * s, .1, 0) @ RY(90) @ RX(8), bevel=.016)
    K.slab(LA, [(-.03, -.3), (.03, -.3), (.05, .1), (0, .2), (-.05, .1)], .03, C['rim'], C['rk'], T_(1.5 + .375 * s, -.28, 0) @ RY(90) @ RX(-7), bevel=.01)


def hand(K, C, s=1):
    """指だしの 手袋：にぎった こぶし、指の 先は 肌、甲に 白い いた"""
    o = lambda x, y, z: (1.5 + x * s, -.8 + y * s, z * s); G = C['nv']
    K.loft(HAND, [(-.72, .17 * s, .2 * s, 1.5, 0), (-.84, .19 * s, .24 * s, 1.5, 0, 2.6), (-.8 - .3 * s, .19 * s, .33 * s, 1.52, 0, 3), (-.8 - .42 * s, .13 * s, .32 * s, 1.52, 0, 3)], G, 'ink', seg=20); T = []
    for i, z in enumerate((-.25, -.085, .08, .235)):
        r = (.093, .1, .096, .084)[i] * s; e = (0, .02, .01, -.03)[i]; K.tube(HAND, [o(.14, -.2, z * .85), o(.2, -.4 - e, z), o(.14, -.52 - e, z)], [r * .8, r * 1.1, r * 1.1], G, 'ink', seg=10); K.ball(HAND, o(.2, -.41 - e, z), r * 1.16, G, 'ink'); T.append((i, z, r, e))
    K.tube(HAND, [o(.0, -.1, -.2), o(-.08, -.24, -.36), o(-.15, -.37, -.34)], [.1 * s, .118 * s, .108 * s], G, 'ink', seg=10); sculpt(K, HAND, .019 * max(.85, s ** .5), 1); g = K.objs[HAND][:]
    for i, z, r, e in T: K.tube(HAND, [o(.15, -.5 - e, z), o(.1, -.55 - e, z), o(-.06, -.56 - e, z), o(-.17, -.45 - e, z), o(-.16, -.3, z)], [r * .9, r * .96, r * .96, r * .92, r * .8], C['sk'], 'inkcl', seg=10); K.ball(HAND, o(-.03, -.575 - e, z), r * 1.0, C['sk'], 'inkcl')
    K.tube(HAND, [o(-.14, -.36, -.345), o(-.18, -.41, -.32), o(-.25, -.47, -.18), o(-.27, -.49, -.07)], [.09 * s, .1 * s, .088 * s, .068 * s], C['sk'], 'inkcl', seg=10)
    plt(K, C, HAND, [(-.24 * s, .1 * s), (.24 * s, .1 * s), (.27 * s, -.14 * s), (.14 * s, -.24 * s), (-.14 * s, -.24 * s), (-.27 * s, -.14 * s)], T_(*o(.225, -.12, 0)) @ RY(90) @ RX(-4), .06, .032 * s)
    wraps(K, C, HAND, [(-.76, .22 * s, .24 * s, 1.5, 0)])


def shin(K, C, s=1, knee=True):
    calf(K, C['su'], 'ink', 1.0 * s); wraps(K, C, LL, [(-2.02 - .13 * i, (.262 - .014 * i) * s, (.285 - .013 * i) * s, .5, .025) for i in range(7)])
    curve(K, C, LL, [(-2.02, .285 * s, .325 * s, .5, .0), (-2.2, .295 * s, .335 * s, .5, .0), (-2.5, .245 * s, .29 * s, .5, .0), (-2.8, .205 * s, .245 * s, .5, .0)], (24, 156), .05 * s ** .5, .042, 14, 2)
    K.slab(LL, [(-.025, -.3), (.025, -.3), (.045, .16), (0, .27), (-.045, .16)], .03, C['rim'], C['rk'], T_(.5, -2.42, -.345 * s) @ RX(-6), bevel=.01)
    if knee: kneep(K, C, s, LL, -1.9)
def kneep(K, C, s, p, y):
    """六角の ひざあて（まんなかが 高い）"""
    H_ = [(x * 1.3 * s ** .7, v * 1.35) for x, v in [(-.14, .2), (.14, .2), (.215, .02), (.12, -.22), (-.12, -.22), (-.215, .02)]]; z = -.4 * s ** .75 - .03; bm = bmesh.new(); O = [bm.verts.new((.5 + x, y + v, z + .1 * (abs(x) / .2) ** 2 * .7)) for x, v in H_]; I = [bm.verts.new((.5 + x * .5, y + v * .5, z - .1)) for x, v in H_]; B_ = [bm.verts.new((.5 + x, y + v, z + .16)) for x, v in H_]; n = 6
    for i in range(n): j = (i + 1) % n; bm.faces.new((O[i], O[j], I[j], I[i])); bm.faces.new((B_[i], B_[j], O[j], O[i]))
    bm.faces.new(I); bm.faces.new(B_); K.add(p, bm, C['wh'], C['whk'], bevel=.016, seg=2)
    P = [(.5 + x * 1.05, y + v * 1.05, z + .045 + .1 * (abs(x) / .2) ** 2 * .7) for x, v in H_]; K.tube(p, P + [P[0], P[1]], .028, C['rim'], C['rk'], seg=6)


def foot(K, C, s=1):
    """足袋と ぞうり：親ゆびの われめ と はなお"""
    boot2(K, C['nv'], 'ink', .98 * s, C['sole'], toe=1.1); b = K.surf(FOOT, 0); X = lambda x, y, z: (.5 + x * s, y, z * s)
    K.vein(FOOT, [X(.04, -2.8, -.7), X(.05, -2.72, -.46)], .022, C['su'], neon=False, bvh=b, kind='inkb')
    for a in ([X(.05, -2.74, -.5), X(-.12, -2.72, -.26), X(-.21, -2.86, .04)], [X(.05, -2.74, -.5), X(.14, -2.74, -.28), X(.22, -2.86, .02)]): K.vein(FOOT, a, .042, C['st'], neon=False, bvh=b, kind='inkcl', taper=False, lift=.012, seg=6)
    wraps(K, C, FOOT, [(-2.62, .2 * s, .225 * s, .5, .02 * s)])


# ---------------------------------------------------------------- 変身後
def moon(K, C):
    su, nv, wh = C['su'], C['nv'], C['wh']
    bod(K, su, 'ink', .84, .84, .84, .84, sj=.77); hip2(K, nv, 'ink', .86, .9); uarm(K, su, 'ink', .94)
    # ゆったりした 紺の はかま：ひざで しぼる、ひだ
    K.loft(UL, [(-.82, .22, .25, .47, 0), (-1.0, .35, .36, .5, 0), (-1.35, .4, .4, .54, 0), (-1.62, .41, .4, .55, .05), (-1.78, .37, .34, .53, .06), (-1.92, .27, .28, .5, .01), (-2.0, .2, .22, .5, .01)], nv, 'ink', seg=28)
    for a, r in ((20, .05), (75, .06), (118, .05), (165, .055), (215, .06), (262, .05), (318, .06)): a = D_(a); K.tube(UL, [(.47 + math.cos(a) * .2, -.98, math.sin(a) * .24), (.52 + math.cos(a + .25) * .37, -1.4, math.sin(a + .25) * .37), (.54 + math.cos(a + .1) * .385, -1.7, math.sin(a + .1) * .395), (.5 + math.cos(a) * .24, -1.93, math.sin(a) * .25)], [.012, r, r * 1.15, .02], nv, 'ink', seg=7)
    sculpt(K, UL, .024); fore(K, C); hand(K, C, .96); shin(K, C); foot(K, C); scarf(K, C, 1.07, .37, -.05, 1.1)
    # むね：左右の いた（たての あわせめ）＋ 下の おび
    for x in (1, -1):
        X = X_(x); M = T_(0, .53, -.43) @ RX(-7)
        def dome(P, col, kd, grow, dz):
            bm = bmesh.new(); m = 10; n = 10; G = []; Q = P
            for i in range(m + 1):
                row = []; v = i / m; yy = -.34 + .62 * v; x1 = np_i(yy, [(-.34, .34), (-.22, .6), (.0, .7), (.2, .66), (.28, .54)]) + grow; y_ = yy + grow * (1 if v > .9 else -1 if v < .1 else 0)
                for j in range(n + 1): u = j / n; xx = .012 - grow * .2 + (x1 - .012) * u; row.append(bm.verts.new((x * xx, .5 + y_, -(.40 + .125 * math.sin(math.pi * min(1, .12 + u * .8)) ** .8 * math.sin(math.pi * (.18 + .62 * v)) - .27 * u ** 2.6) - .05 - dz)))
                G.append(row)
            for a, b in zip(G, G[1:]):
                for j in range(n): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
            o = K.add(CHEST, bm, col, kd); 
            if x < 0: o.data.flip_normals()
            md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .07; md.offset = -1; K.apply(o); K.paint(o, col)
        dome(None, C['rim'], C['rk'], .035, -.012); dome(None, wh, C['whk'], 0, .03)
    b = K.surf(CHEST); ink = rgb('2a3346') if C['k'] == 'A' else rgb('050507')
    for L in ([(.62, .62, -.5), (.44, .5, -.6), (.3, .52, -.6)], [(.5, .72, -.5), (.42, .56, -.6)], [(-.66, .4, -.5), (-.5, .3, -.6), (-.4, .32, -.6)], [(-.3, .7, -.6), (-.42, .6, -.6)], [(.2, .26, -.6), (.34, .22, -.6), (.5, .28, -.5)]): K.vein(CHEST, L, .011, ink, neon=False, bvh=b, lift=.004, kind='inkb')
    curve(K, C, CHEST, [(.2, .6, .46, 0, .02, 2.4), (.04, .56, .47, 0, .02, 2.4), (-.1, .5, .43, 0, .02, 2.4)], (26, 154), .05, .035, 18, 2)
    K.slab(CHEST, [(-.14, .06), (.14, .06), (.09, -.1), (0, -.17), (-.09, -.1)], .06, wh, C['whk'], T_(0, -.08, -.47) @ RX(4), bevel=.02)
    curve(K, C, CHEST, [(.84, .54, .4, 0, .06, 2.4), (.5, .68, .47, 0, .06, 2.4), (.16, .58, .45, 0, .04, 2.4)], (210, 330), .05, .04, 18, 2)   # せなかの いた
    K.loft(CHEST, [(.12, .6, .42, 0, .02, 2.4), (.03, .585, .42, 0, .02, 2.4)], C['st'], 'inkcl', seg=30, sub=1, bevel=.015)   # わきの 革
    for x in (1, -1):
        K.box(CHEST, (x * .5, .075, -.2), (.11, .13, .06), C['bolt'], 'inkm', rot=(0, x * -58, 0), bevel=.015); K.tube(CHEST, [(x * .47, .78, -.33), (x * .5, .96, -.14), (x * .5, .98, .08), (x * .46, .82, .32)], .06, C['st'], 'inkcl', seg=6); K.slab(CHEST, [(-.07, .1), (.07, .1), (.07, -.05), (0, -.13), (-.07, -.05)], .06, C['st'], 'inkcl', T_(x * .44, .77, -.41) @ RY(x * 14) @ RX(-16), bevel=.012); K.ball(CHEST, (x * .44, .78, -.45), .024, C['bolt'], 'inkm', u=8, v=6)
        for y, w in ((-.2, 1), (-.45, .92)): K.vein(CHEST, [(x * .5 * w, y + .16, -.3), (x * .3 * w, y, -.45), (x * .1, y - .02, -.5)], .016, C['st'], neon=False, lift=.004, kind='inkcl')
    # かた：四角ばった まるい いた、2だん（ふち どり）
    for i, (dy, g) in enumerate(((-.2, .03), (0, 0))): curve(K, C, UA, [(1.06 + dy, .12 + g, .16 + g, 1.36, 0), (1.0 + dy, .3 + g, .34 + g, 1.4, 0, 2.8), (.84 + dy, .385 + g, .425 + g, 1.44, 0, 3.0), (.58 + dy, .4 + g, .44 + g, 1.47, 0, 3.0)], (-88, 88), .055, .045, 16, 2)
    for z in (-.3, .3): K.ball(UA, (1.8, .66, z), .032, C['bolt'], 'inkm', u=8, v=6)
    # 帯：白い さらし、むすびめ、こしの 左右の いた
    sashb(K, C, .53, .43, -.44, -.8, 2.4)
    for x in (1, -1):
        for i, (dy, k) in enumerate(((-.2, 1.0), (0, .92))): curve(K, C, HIP, [(-.62 + dy, .56, .42, 0, 0, 2.6), (-.78 + dy, .61, .47, 0, 0, 2.6), (-.98 + dy * .9, .64, .5, 0, 0, 2.6)], ((-40, 44) if x > 0 else (136, 220)), .045, .035, 8, 1)
        K.ball(HIP, (x * .55, -.72, -.32), .028, C['bolt'], 'inkm', u=8, v=6)
    cr = lambda x, l, r: K.slab(HIP, [(-.1, .04), (.1, .04), (.12, -l * .7), (.05, -l * .62), (0, -l), (-.07, -l * .7), (-.12, -l * .82)], .045, lambda c, n: C['sash'](c, V((0, .4 * math.sin(c.x * 30), 0))), 'inkw' if C['k'] == 'A' else 'inkcl', T_(x, -.72, .44) @ RZ(r) @ RX(-8), bevel=.01)
    cr(-.1, .72, 8); cr(.12, .6, -7)
    saya(K, C, .78, -.68, -.66, -.28); glowpaint(K, C['glow'], .06, .6)


def sashb(K, C, w, d, y0, y1, e):
    """さらしの 帯：ななめの ひだを 絵で かく"""
    f = lambda c, n: C['sash'](c, V((0, .75 * math.sin((c.y * 7 + c.x * .8) * 5.2) + .2, 0))); K.loft(HIP, [(y0, w * .97, d * .96, 0, 0, e), (y0 - .05, w, d, 0, 0, e), ((y0 + y1) / 2, w * 1.03, d * 1.05, 0, 0, e), (y1 + .05, w * 1.02, d * 1.03, 0, 0, e), (y1, w, d * .98, 0, 0, e)], f, 'inkw' if C['k'] == 'A' else 'inkcl', seg=36, sub=3)


def np_i(v, T):
    for (a, b), (c, d) in zip(T, T[1:]):
        if a <= v <= c: return b + (d - b) * (v - a) / (c - a)
    return T[0][1] if v < T[0][0] else T[-1][1]


# ---------------------------------------------------------------- ふだんの 装備（じぶんの 体・顔は 見える）
def g_moon(K, C):
    su, nv, wh = C['su'], C['nv'], C['wh']; fore(K, C, 1.42); hand(K, C, 1.16); shin(K, C, 1.48); foot(K, C, 1.36); scarf(K, C, 1.02, .52, .0, 1.25)
    for i, (dy, g) in enumerate(((-.22, .04), (0, 0))): curve(K, C, UA, [(1.18 + dy, .2 + g, .24 + g, 1.44, 0), (1.1 + dy, .46 + g, .5 + g, 1.47, 0, 3), (.88 + dy, .585 + g, .61 + g, 1.5, 0, 3.4), (.52 + dy, .6 + g, .625 + g, 1.52, 0, 3.4)], (-88, 88), .07, .055, 16, 2)
    for z in (-.42, .42): K.ball(UA, (2.06, .7, z), .045, C['bolt'], 'inkm', u=8, v=6)
    for x in (1, -1):
        X = X_(x); M = T_(0, .5, -.55) @ X
        plt(K, C, CHEST, [(.03, .32), (.74, .36), (.92, .14), (.84, -.14), (.56, -.34), (.03, -.22)], M, .12, .045, .05); K.slab(CHEST, [(.08, .2), (.62, .24), (.74, .1), (.68, -.1), (.5, -.22), (.08, -.13)], .06, wh, C['whk'], T_(0, .5, -.635) @ X, bevel=.028, seg=2)
        K.box(CHEST, (x * .66, .98, 0), (.24, .1, 1.12), C['st'], 'inkcl', bevel=.03); K.slab(CHEST, [(-.09, .13), (.09, .13), (.09, -.06), (0, -.16), (-.09, -.06)], .1, C['st'], 'inkcl', T_(x * .62, .8, -.63), bevel=.014); K.ball(CHEST, (x * .62, .82, -.69), .032, C['bolt'], 'inkm', u=8, v=6); K.box(CHEST, (x * .93, .06, -.42), (.12, .17, .3), C['bolt'], 'inkm', bevel=.02)
    curve(K, C, CHEST, [(.2, 1.0, .55, 0, 0, 5), (-.0, 1.0, .55, 0, 0, 5), (-.14, .98, .545, 0, 0, 5)], (40, 140), .08, .04, 18, 1)
    K.loft(CHEST, [(.13, 1.01, .545, 0, 0, 6), (0, 1.01, .545, 0, 0, 6)], C['st'], 'inkcl', seg=36, sub=1, bevel=.015)
    plt(K, C, CHEST, [(-.74, .4), (.74, .4), (.6, -.3), (.3, -.5), (-.3, -.5), (-.6, -.3)], T_(0, .46, .56), .1, .05, .04)
    sashb(K, C, 1.03, .555, -.6, -.95, 5)
    for x in (1, -1):
        for dy in (-.22, 0): curve(K, C, HIP, [(-.84 + dy, 1.05, .58, 0, 0, 5), (-1.0 + dy, 1.09, .61, 0, 0, 5), (-1.2 + dy * .9, 1.11, .62, 0, 0, 5)], ((-30, 40) if x > 0 else (140, 210)), .06, .04, 8, 1)
    for x, l, r in ((-.14, .9, 8), (.16, .74, -7)): K.slab(HIP, [(-.14, .04), (.14, .04), (.17, -l * .7), (.07, -l * .62), (0, -l), (-.1, -l * .7), (-.17, -l * .82)], .05, lambda c, n: C['sash'](c, V((0, .4 * math.sin(c.x * 30), 0))), 'inkw' if C['k'] == 'A' else 'inkcl', T_(x, -.86, .64) @ RZ(r) @ RX(-8), bevel=.012)
    saya(K, C, .95, -1.24, -.7, -.42)
    # 狐の 面は お祭りの ように あたまの 斜め上に ずらす（顔は 見える）。ひもは マフラーと おなじ 色
    K.loft(HEAD, [(1.95, .62, .635, 0, .02, 4), (2.06, .615, .63, 0, .02, 3.8)], C['nv'], 'ink', seg=30, sub=1, bevel=.012); K.objs[HEAD][-1].data.transform(T_(0, 2, 0) @ RZ(9) @ T_(0, -2, 0))
    mini(K, C, RY(-52) @ T_(0, 2.17, -.67) @ RX(30) @ RZ(-10) @ Matrix.Scale(.98, 4))
    for s_, l in ((.4, .75), (-.3, .55)): K.tube(HEAD, [(s_ * .1, 1.96, .64), (s_ * .5, 1.96, .85), (s_ * .7, 1.86, 1.0), (s_ * .95, 1.8, .7 + l)], [.05, .07, .07, .01], C['cl'], C['clk'], seg=6)
    glowpaint(K, C['glow'], .06, .6)


def mini(K, C, M):
    """ひたいの 狐面：あごの とがった 面・切れ長の 目・ひげの もよう・三日月"""
    n0, m0 = len(K.objs.get(HEAD, [])), len(K.neon.get(HEAD, [])); I_ = rgb('0c1220') if C['k'] == 'A' else rgb('e0a030'); ink = 'inkb' if C['k'] == 'A' else 'inkgold'
    g = lambda c, n: C['wh'](c, n); b = lambda c, r, rot=None: K.ball(HEAD, c, r, g, C['whk'], rot=rot, u=26, v=18)
    b((0, .1, .16), (.41, .35, .3)); b((0, -.12, .12), (.34, .32, .28)); b((0, -.32, .08), (.19, .19, .22)); b((0, -.17, -.06), (.085, .2, .12), (-24, 0, 0)); b((0, -.24, -.12), (.09, .07, .07))
    for x in (1, -1): b((x * .17, .13, -.08), (.15, .045, .06), (0, 0, x * 24)); b((x * .2, -.13, -.0), (.12, .1, .12))
    sculpt(K, HEAD, .014, 1, keep=[o for o in K.objs[HEAD][:n0]]); f = K.objs[HEAD][-1]; vs = [v.co.copy() for v in f.data.vertices]; bv = BVHTree.FromPolygons(vs, [list(p.vertices) for p in f.data.polygons])
    def on(x, y, l): h = bv.ray_cast(V((x, y, -2)), V((0, 0, 1)))[0]; return V((x, y, (h.z if h else .1) - l))
    def decal(P, l, col, kd, neon=False):
        for x in (1, -1):
            bm = bmesh.new(); U, D = P; n = 10; R = []
            for i in range(n + 1):
                t = i / n; a = [np_i(t, [(k / (len(U) - 1), p[j]) for k, p in enumerate(U)]) for j in (0, 1)]; d = [np_i(t, [(k / (len(D) - 1), p[j]) for k, p in enumerate(D)]) for j in (0, 1)]; R.append([bm.verts.new(on(x * (a[0] + (d[0] - a[0]) * q), a[1] + (d[1] - a[1]) * q, l)) for q in (0, .5, 1)])
            for p, q in zip(R, R[1:]):
                for j in range(2): bm.faces.new((p[j], q[j], q[j + 1], p[j + 1]))
            o = K.add(HEAD, bm, 1 if neon else col, kd, neon=neon)
            if sum(p.normal.z for p in o.data.polygons) > 0: o.data.flip_normals()
            if not neon: md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .012; md.offset = -1; K.apply(o); K.paint(o, col)
    decal(([(.05, -.04), (.16, .07), (.36, .19)], [(.06, -.09), (.2, -.035), (.36, .17)]), .008, I_, ink); decal(([(.085, -.03), (.17, .045), (.3, .13)], [(.1, -.055), (.2, -.01), (.3, .12)]), .02, 1, 'skin', True)
    for y in (-.1, -.19): decal(([(.39, y + .09), (.3, y + .0), (.17, y - .04)], [(.37, y + .035), (.29, y - .035), (.17, y - .045)]), .008, I_, ink)
    K.slab(HEAD, [(-.05, .025), (.05, .025), (.0, -.045)], .05, rgb('0c1220') if C['k'] == 'A' else I_, ink, T_(0, -.225, on(0, -.225, 0).z), bevel=.008)
    K.slab(HEAD, cres(.085), .05, C['rim'], C['rk'], T_(0, .23, on(0, .23, 0).z + .005) @ RX(16), bevel=.006)
    ears(K, C, .9, .33, .12)
    for o in K.objs[HEAD][n0:] + K.neon.get(HEAD, [])[m0:]: o.data.transform(M)


for n_, C_, c_ in (('moon', A, 'a9e4ff'), ('moong', B, 'ffcf4a')):
    reg(n_, c_, 30000)((lambda C: lambda K: moon(K, C))(C_)); reg('g_' + n_, c_, 23000)((lambda C: lambda K: g_moon(K, C))(C_)); base3.FORM[n_] = base3.form_(1.08, (.88, .8, .92), (.88, .84, .92), (.93, .97, .93), (.95, .99, .95), (.93, 1.34, .93), (.93, 1.34, .93), (.85, 1.42), .84)
