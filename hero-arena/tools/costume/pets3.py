"""進化した ペット 6匹（slime2 wolf2 fire2 bee2 rabbit2 dragon2）。乗れる 大きな すがた。使い方: PYTHONPATH=bpyの場所 python3 pets3.py 出力フォルダ 名前"""
import sys; from petlib import *
out, who = sys.argv[1:3]; EB = (0, .86, .28, 1); F = lambda N: sm(.05, .35, N[:, 2])
box = lambda P, c, s: np.max(np.abs(P - A(*c)) - A(*s), axis=1)
GOLD = lambda P, N: mix(mix(C('ecb23c'), C('9a6218'), sm(.2, -.8, N[:, 1])), C('fff0a8'), sm(.45, .95, N[:, 1] * .55 + N[:, 2] * .6) * .85)
def crownf(c, R, H, tilt=0, n=6, th=.035, bob=.06):   # 王かん：外へ ひらく。先に 玉
    def f(P):
        q = rot(P, c, 'X', tilt) - A(*c); a = np.arctan2(q[:, 0], q[:, 2]); r = np.hypot(q[:, 0], q[:, 2]); h = H * (.42 + .52 * np.abs(((a / (2 * np.pi) * n) % 1) * 2 - 1) ** 1.3); d = np.maximum(np.abs(r - R - q[:, 1] * .16) - th, np.maximum(-q[:, 1] - H * .16, q[:, 1] - h))
        for i in range(n): t = i * 2 * math.pi / n; w = R + H * .16; d = np.minimum(d, ell(q, (w * math.sin(t), H * 1.0, w * math.cos(t)), (bob,) * 3))
        return np.minimum(d, np.hypot(r - R + H * .02, q[:, 1] + H * .12) - th * 1.6)
    return f
def jewels(c, R, y, n, size, tilt=0, a0=0):
    def f(P): q = rot(P, c, 'X', tilt) - A(*c); return np.min([ell(q, ((R + y * .16) * math.sin(a0 + i * 2 * math.pi / n), y, (R + y * .16) * math.cos(a0 + i * 2 * math.pi / n)), (size[0], size[1], size[0])) for i in range(n)], axis=0)
    return f
def facet(x, y, cx, cy, w, h, a):   # 絵の 水晶：(中か, 明るさ)
    c, s = math.cos(a), math.sin(a); X, Y = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c; e = np.maximum(np.abs(X) / w, np.abs(X) / w * .5 + np.abs(Y) / h); k = np.floor((np.arctan2(Y, X) + 7) / (np.pi / 3)) % 3
    return e, np.where(e < .5, .85, .25 + .28 * k)
if who == 'slime2':
    D, M, L_ = C('1c7f42'), C('3fb244'), C('a6ea58'); NK = (0, 1.5, 0)
    def body(P):
        a = np.arctan2(P[:, 0], P[:, 2]); k = 1 + .10 * np.sin(5 * a + .7) + .07 * np.sin(8 * a + 2); q = P / np.stack([k, np.ones(len(P)), k], 1)
        d = uni(.34, ell(P, (0, .86, 0), (.93, .9, .84)), ell(q, (0, .13, 0), (1.42, .17, 1.3))); 
        for t, y in ((.9, .5), (2.4, .62), (3.9, .5), (5.2, .66)): d = su(d, cone(P, (.72 * math.sin(t), y + .3, .66 * math.cos(t)), (1.12 * math.sin(t), .14, 1.04 * math.cos(t)), .14, .16), .16)
        return np.maximum(d, -P[:, 1])
    GM = [(-.52, .62, .1, .17, .35), (.48, .74, .13, .2, -.45), (-.3, .42, .06, .09, .2), (.62, 1.12, .08, .13, -.3), (-.66, 1.02, .07, .11, .4), (.1, .4, .05, .08, .5), (.8, .5, .07, .11, -.6)]
    def bodyc(P, N):
        x, y, z = P.T; f = N[:, 2]; g = mix(D, M, sm(-.8, .7, f)); g = mix(g, L_, np.exp(-((x / .5) ** 2 + ((y - .62) / .42) ** 2)) * sm(-.1, .5, f) * .95); g = mix(g, C('2a9a54'), sm(1.25, 1.75, y) * .5); g = mix(g, C('7ddc55'), sm(.34, .12, y) * .75)
        for cx, cy, w, h, a in GM:
            for sg in (1, -1):
                e, b = facet(x * sg, y, cx, cy, w, h, a); ok = (f * sg > .05) * (y > .2 + .25 * cy) * (np.abs(N[:, 1]) < .75); m = (1 - sm(.96, 1.04, e)) * ok; g = mix(g, C('14703c'), (1 - sm(1.04, 1.2, e)) * ok * .8); g = mix(g, mix(C('27a85a'), C('d9ffd0'), b), m)
        r = np.random.RandomState(3)
        for _ in range(26): cx, cy, s = r.uniform(-.85, .85), r.uniform(.2, 1.55), r.uniform(.018, .05); g = mix(g, C('b8f584'), disc(x, y, cx, cy, s, s, .12) * .7); g = mix(g, C('f8ffe8'), disc(x, y, cx - s * .3, cy + s * .35, s * .3, s * .3, .3))
        for cx, cy, a, b in ((-.42, 1.42, .17, .075), (-.68, 1.2, .045, .12), (.3, 1.55, .1, .04), (-1.0, .24, .12, .035), (.95, .26, .13, .035), (.2, .17, .16, .03)): g = mix(g, C('f4ffe6'), disc(x, y, cx, cy, a, b, .2) * (f > -.2) * .92)
        return g
    H = solid('Body', body, bodyc, 3200, .045, (0, 0, 0), '', 1.3, aok=.55)
    CC = (0, 1.72, 0); solid('Crown', crownf(CC, .54, .62, 0, 8, .04, .062), GOLD, 2600, .024, CC, 'Body', 1.1, ao=False)
    gc = lambda P, N: mix(mix(C('12803e'), C('3fd46c'), sm(-.3, .7, N[:, 1])), C('eaffea'), sm(.75, .95, N[:, 1] * .6 + N[:, 2] * .5))
    j1, j2 = jewels(CC, .575, .13, 8, (.055, .085)), jewels(CC, .59, .36, 8, (.035, .05), 0, math.pi / 8); solid('Jewels', lambda P: np.minimum(j1(P), j2(P)), gc, 1000, .02, CC, 'Crown', ao=False)
    def gems(P):
        d = 9
        for x, y, z, r, t in ((-.88, .8, .28, .1, .5), (.92, .72, .2, .11, -.6), (.3, 1.05, -.84, .1, .2), (-.4, .62, -.88, .12, -.3), (.98, .4, .75, .09, -.7), (-1.05, .36, .68, .1, .6)): q = np.abs(rot(P, (x, y, z), 'Z', math.degrees(t)) - A(x, y, z)); e = np.maximum((q[:, 0] + q[:, 1] * .55 + q[:, 2]) * .66 - r, np.maximum(q[:, 0], q[:, 2]) - r * .8); d = np.minimum(d, e)
        return d
    solid('Gems', gems, lambda P, N: mix(mix(C('1f9a4e'), C('8ff59a'), np.round((N[:, 0] * .5 + N[:, 1] * .8 + 1) * 2) / 4), C('ffffff'), sm(.85, .97, N[:, 1])), 700, .022, (0, 0, 0), 'Body', ao=False)
    solid('Orbs', lambda P: np.min([ell(P, c, (r,) * 3) for c, r in (((-1.2, 1.62, .1), .15), ((1.15, 1.86, -.1), .12), ((1.42, 1.2, .2), .1))], axis=0), lambda P, N: mix(mix(C('2fa24c'), C('9df26a'), sm(-.7, .7, N[:, 2])), C('ffffff'), sm(.93, .97, N @ (A(-.4, .6, .7) / 1.005))), 620, .024, (0, 1.4, 0), 'Body', ao=False)
    mesh('Core_N', *(lambda b: ([(.24 * math.cos(u) * math.cos(v), .62 + .24 * math.sin(v), .1 + .24 * math.sin(u) * math.cos(v)) for v in np.linspace(-1.5, 1.5, 9) for u in np.arange(14) * 2 * math.pi / 14], b))([(i * 14 + j, i * 14 + 14 + j, i * 14 + 14 + (j + 1) % 14, i * 14 + (j + 1) % 14) for i in range(8) for j in range(14)]), None, (0, 0, 0), 'Body', 1, True)
    def eyec(x, y):
        r = np.hypot(x, y); g = mix(C('0c1512'), C('2f6a4c'), sm(-.35, -.8, y) * (1 - sm(.7, .95, r)))
        for cx, cy, a, b in ((-.18, .42, .36, .26), (.3, .05, .17, .1)): g = mix(g, C('ffffff'), disc(x, y, cx, cy, a, b))
        return g
    face(H, [(.31, 1.2, .092, .165), (-.31, 1.2, .092, .165)], NK, 'Body', EB, eyec, wide=.13, arc=.08); build(out, who, 'd8ff5a')
elif who == 'wolf2':
    G, W, K, CY = C('bcc5d2'), C('f5f8fc'), C('46506a'), C('7fe9ff'); NK = (0, 1.66, .42)
    def head(P):
        q = mir(P); d = uni(.14, ell(q, (0, 2.22, .72), (.47, .43, .44)), ell(q, (.2, 2.08, .84), (.27, .25, .28)), ell(q, (0, 2.05, 1.16), (.2, .165, .33)))
        for a, b, r in (((.4, 2.14, .6), (.66, 1.98, .42), .13), ((.4, 2.0, .62), (.62, 1.78, .46), .14), ((.3, 1.88, .66), (.42, 1.62, .56), .14), ((.05, 2.6, .66), (.1, 2.78, .76), .09)): d = su(d, cone(q, a, b, r, .012), .06)
        return su(d, ell(q, (0, 2.13, 1.46), (.09, .068, .065)), .02)
    def headc(P, N):
        x, y, z = P.T; ax = np.abs(x); f = fur(P); g = mix(G, W, sm(2.2, 2.0, y + .2 * ax * (z < .7) + (f - .5) * .1)); g = mix(g, W, np.maximum(disc(ax, y, .19, 2.45, .11, .05, .5), sm(.95, 1.1, z) * sm(2.22, 2.12, y)) * .9); g = mix(g, C('98a3b6'), sm(.55, .85, f) * .4); g = mix(g, K, sm(2.42, 2.72, y + (f - .5) * .2) * sm(.75, .4, z) * .6)
        for i, k in ((-1, .9), (0, 1.15), (1, .9)): g = mix(g, CY, line(x, y, ((i * .11 + .04, 2.47 + .1 * k), (i * .11, 2.47), (i * .11 - .045, 2.47 - .1 * k)), .025) * F(N))
        for i in (0, 1): g = mix(g, CY, line(ax, y, ((.44, 2.12 - i * .1), (.36, 2.09 - i * .1), (.27, 2.1 - i * .1)), .02) * sm(-.2, .2, N[:, 2]))
        mo = 1.965 + .11 * sm(1.32, 1.02, z); g = mix(g, C('2a3040'), np.maximum((1 - sm(.008, .016, np.abs(y - mo))) * sm(1.0, 1.04, z), line(x, y, ((0, 2.07), (0, 1.97)), .01) * (z > 1.3))); n = ell(P, (0, 2.13, 1.46), (.095, .073, .085)) < .012; g = np.where(n[:, None], C('20232d'), g); return mix(g, C('ffffff'), n * disc(x, y, -.03, 2.16, .032, .017, .4) * .85)
    H = solid('Head', head, headc, 2600, .035, NK, 'Body', 1.25)
    for s, n in ((1, 'EarL'), (-1, 'EarR')):
        def ear(P, s=s): q = P * A(s, 1, 1); f = flat(q, (.34, 2.6, .56), (1, 1, .5)); d = curve(f, ((.27, 2.5, .56), (.33, 2.74, .56), (.41, 3.06, .52)), (.2, .15, .012)); return ss(d * .7, curve(flat(q, (.34, 2.6, .65), (1, 1, .5)), ((.29, 2.54, .68), (.34, 2.74, .68), (.40, 2.98, .65)), (.12, .09, .01)), .03)
        def earc(P, N, s=s): x = P[:, 0] * s; f = fur(P); i = disc(x + .02 - (P[:, 1] - 2.7) * .2, P[:, 1], .335, 2.7, .11, .25, .3) * sm(.0, .3, N[:, 2]); g = mix(K, G, sm(2.74, 2.5, P[:, 1] + (f - .5) * .15)); return mix(mix(g, C('d9b9ba'), i), W, i * sm(.5, .7, f) * sm(2.78, 2.52, P[:, 1]))
        solid(n, ear, earc, 420, .028, (s * .28, 2.5, .56), 'Head')
    def body(P):
        q = mir(P); d = uni(.18, ell(q, (0, 1.17, -.3), (.44, .43, .8)), ell(q, (0, 1.36, .32), (.49, .54, .44)), ell(q, (.2, 1.08, -.8), (.31, .4, .38)), cone(P, (0, 1.5, .34), (0, 1.95, .62), .38, .3))
        for a, b, r in (((0, 1.55, .66), (0, 1.05, .92), .2), ((.2, 1.6, .62), (.26, 1.16, .84), .19), ((.34, 1.66, .5), (.52, 1.3, .62), .17), ((.36, 1.8, .4), (.6, 1.56, .36), .15), ((.1, 1.3, .66), (.12, .82, .76), .16)): d = su(d, cone(q, a, b, r, .012), .06)
        return d
    def claws(z, y, c, k): return np.max([line(z, y, ((c[0] + i * .13 + .06, c[1] + .2 * k), (c[0] + i * .13, c[1]), (c[0] + i * .13 - .1, c[1] - .2 * k)), .033) for i in (-1, 0, 1)], axis=0)
    def fc(P, N): f = fur(P); x, y, z = P.T; g = mix(G, W, np.maximum(sm(.3, .6, z + (f - .5) * .15) * sm(2.0, 1.7, y), sm(1.0, .8, y) * .8)); g = mix(g, C('98a3b6'), sm(.55, .85, f) * .4); g = mix(g, K, sm(1.42, 1.6, y + (f - .5) * .12) * sm(.1, -.3, z) * .4); sd = sm(.35, .6, np.abs(N[:, 0])); return mix(g, CY, np.maximum(claws(z, y, (-.28, 1.26), 1), claws(z, y, (-.84, 1.12), .85)) * sd)
    solid('Body', body, fc, 2600)
    def leg(s, z, back):
        c = (s * (.27 if back else .25), .98, z)
        def f(P): q = P - A(c[0], 0, z); return uni(.08, cone(q, (0, 1.0, 0), (0, .5, -.06 if back else .02), .2 if back else .17, .12), cone(q, (0, .5, -.06 if back else .02), (0, .14, .02), .12, .11), ell(q, (0, .11, .09), (.165, .115, .22)))
        def col(P, N): x, z_ = P[:, 0] - c[0], P[:, 2] - z; y = P[:, 1]; g = mix(mix(W, G, sm(.6, .9, y)), C('98a3b6'), sm(.6, .9, fur(P)) * .35); g = mix(g, C('5b6478'), disc(np.abs(x), y, .055, .1, .012, .07, .5) * (z_ > .16)); return mix(g, CY, np.max([line(z_, y, ((.12, .66 - i * .11), (.0, .62 - i * .11), (-.1, .54 - i * .11)), .022) for i in (0, 1)], axis=0) * sm(.4, .6, N[:, 0] * s) * (0 if back else 1))
        return f, col, c
    for n, s, z, b in (('LegFL', 1, .38, 0), ('LegFR', -1, .38, 0), ('LegBL', 1, -.86, 1), ('LegBR', -1, -.86, 1)): f, c, h = leg(s, z, b); solid(n, f, c, 480, .032, h, 'Body')
    for n, s, k in (('Tail', 1, 1.0), ('TailB', -1, .86)):   # しっぽは 2本
        L = [(s * a, b * k + 1.24 * (1 - k), c * k - 1.0 * (1 - k)) for a, b, c in ((.04, 1.24, -1.02), (.14, 1.42, -1.34), (.24, 1.82, -1.56), (.26, 2.24, -1.5), (.2, 2.62, -1.28))]
        def tail(P, L=L, s=s): d = curve(P, L, (.1, .2, .27, .2, .012)); return su(su(d, cone(P, L[2], (L[2][0], L[2][1] + .34, L[2][2] - .34), .15, .012), .06), cone(P, L[3], (L[3][0] + s * .08, L[3][1] + .3, L[3][2] - .22), .12, .012), .06)
        solid(n, tail, lambda P, N, k=k: (lambda f: mix(mix(mix(G, W, sm(1.5, 1.2, P[:, 1]) * .7), C('98a3b6'), sm(.55, .85, f) * .4), K, sm(1.98 - (1 - k), 2.08 - (1 - k), P[:, 1] + np.sin(P[:, 0] * 25 + P[:, 2] * 19) * .07 + (f - .5) * .1)))(fur(P)), 900, .036, L[0], 'Body')
    def armor(P):   # 銀の かた当て＋むねの ベルト
        q = mir(P); pad = lambda c, r, t: np.maximum(np.maximum(ell(q, c, r), -ell(q, (c[0] - .06, c[1], c[2]), (r[0] - .02, r[1] - .03, r[2] - .03))), .3 - q[:, 0]); a = pad((.4, 1.5, .26), (.24, .33, .34), 0); b = pad((.42, 1.2, .24), (.2, .24, .27), 0); belt = np.maximum(np.abs(body(P) - .02) - .025, np.abs(P[:, 2] - .24 - (P[:, 1] - 1.3) * .1) - .06); r = np.min([ell(q, (.63 - abs(i) * .05, 1.5 + .22 * math.cos(i * 1.2), .26 + .24 * math.sin(i * 1.2)), (.035,) * 3) for i in (-1, 1, 2, -2)], axis=0); return np.minimum(np.minimum(np.minimum(a, b), belt), r)
    def armc(P, N): x, y, z = P.T; e = np.hypot((y - 1.5) / .33, (z - .26) / .34); g = mix(C('8b95a6'), C('eef3fa'), sm(-.4, .9, N[:, 1] * .7 + N[:, 2] * .3)); g = mix(g, C('4a5262'), (1 - sm(.0, .06, np.abs(e - .82))) * (np.abs(x) > .45) * .9); g = mix(g, C('4a5262'), (np.abs(x) < .5) * .35); return mix(g, CY, np.maximum(line(z, y, ((.16, 1.42), (.28, 1.46), (.3, 1.62), (.22, 1.7)), .024), line(z, y, ((.36, 1.4), (.4, 1.52), (.36, 1.62)), .02)) * (np.abs(x) > .5))
    solid('Armor', armor, armc, 1700, .026, (0, 1.4, .26), 'Body', ao=False)
    face(H, [(.215, 2.27, .112, .125), (-.215, 2.27, .112, .125)], NK, 'Head', EB, eye('49b8f5', '12529c'), wide=.11, tilt=.3); build(out, who)
elif who == 'fire2':
    O, R, Y, W = C('ff8a1e'), C('e2351a'), C('ffd23c'), C('fff3a0'); NK = (0, 1.62, 0); fr3 = lambda P: sm(.05, .35, P)
    def body(P): return uni(.16, ell(P, (0, .98, 0), (.72, .72, .62)), ell(P, (0, 1.4, 0), (.5, .4, .42)), curve(P, ((0, .55, -.1), (.04, .2, -.45), (.2, .1, -.95), (.42, .3, -1.35), (.34, .62, -1.5), (.5, .98, -1.62)), (.42, .3, .2, .14, .08, .008)), curve(P, ((.22, .12, -.95), (.5, .06, -1.1), (.78, .24, -1.2)), (.14, .08, .008)))
    def bodyc(P, N):
        x, y, z = P.T; g = mix(O, C('f2621a'), sm(.2, -.6, N[:, 2]) * .7); g = mix(g, R, sm(.5, .1, y) * .7 * sm(.3, -.2, z)); g = mix(g, Y, sm(-.9, -1.5, z) * .75); g = mix(g, C('ffb347'), disc(x, y, -.3, 1.42, .25, .16, .9) * .7); fr = F(N)
        fl = lambda k: np.min([curve(np.stack([x, y, 0 * x], 1), [(a * k, .72 + (b - .72) * k, 0) for a, b in q], [w * k for w in rr], 8) for q, rr in ((((0, .82), (.05, 1.06), (-.04, 1.22), (.05, 1.42)), (.27, .18, .08, .005)), (((-.2, .78), (-.3, .98), (-.24, 1.1), (-.33, 1.26)), (.16, .1, .05, .005)), (((.2, .78), (.31, .96), (.25, 1.08), (.36, 1.22)), (.16, .1, .05, .005)))], axis=0)
        g = mix(g, C('ffc65a'), sm(.12, .0, fl(1.0)) * fr * .8); g = mix(g, C('4a86f0'), sm(.03, -.02, fl(1)) * fr); g = mix(g, C('8fd0ff'), sm(.03, -.03, fl(.78)) * fr); g = mix(g, C('ffffff'), sm(.04, -.03, fl(.5)) * fr); return g
    BD = solid('Body', body, bodyc, 2600, .04, (0, 0, 0), '', 1.25, aok=.45)
    def head(P): q = mir(P); return uni(.12, ell(P, (0, 2.06, .06), (.57, .5, .5)), ell(q, (.26, 1.92, .16), (.3, .27, .32)))
    def headc(P, N):
        x, y, z = P.T; ax = np.abs(x); fr = F(N); g = mix(O, C('f2621a'), sm(.15, -.6, N[:, 2]) * .8); g = mix(g, C('ffb347'), disc(x, y, -.12, 2.34, .3, .14, .9) * .7); g = mix(g, C('ff6a4a'), disc(ax, y, .38, 1.93, .09, .05, .5) * fr * .7)
        mt = np.array(((-.17, 1.845), (0, 1.80), (.2, 1.87))); m = sm(1.86, 1.85, y - .06 * x) * sm(1.755 + .0, 1.77, y + .9 * np.maximum(0, .05 - .0 * x) * 0 - 1.6 * (x - .02) ** 2) * (ax < .22); g = mix(g, C('fffaf0'), m * fr); g = mix(g, C('5a1410'), np.maximum(line(x, y, ((-.2, 1.85), (0, 1.845), (.22, 1.885)), .013), line(x, y, ((-.2, 1.85), (0, 1.765), (.14, 1.79), (.22, 1.885)), .013)) * fr)
        return mix(g, C('8a2a10'), line(ax, y, ((.1, 2.21), (.2, 2.26), (.34, 2.345)), .026) * fr)
    H = solid('Head', head, headc, 2000, .035, NK, 'Body', 1.3, aok=.5)
    def hair(P):
        d = None
        for p, r in ((((0, 2.36, -.1), (.08, 2.66, -.2), (.02, 2.88, -.4), (.2, 3.12, -.62)), (.4, .3, .17, .008)), (((-.28, 2.3, .06), (-.36, 2.56, .02), (-.28, 2.74, -.1), (-.38, 2.96, -.2)), (.24, .17, .1, .008)), (((.3, 2.32, .02), (.52, 2.56, -.08), (.56, 2.76, -.26), (.82, 2.98, -.36)), (.27, .2, .11, .008)), (((0, 2.2, -.36), (.1, 2.4, -.66), (.06, 2.5, -.92), (.24, 2.72, -1.2)), (.38, .27, .15, .008)), (((.36, 2.04, -.2), (.6, 2.16, -.42), (.68, 2.22, -.64), (.92, 2.42, -.8)), (.24, .17, .1, .008)), (((-.38, 2.06, -.2), (-.58, 2.2, -.42), (-.56, 2.3, -.64), (-.74, 2.52, -.82)), (.24, .16, .09, .008)), (((-.02, 2.5, .28), (-.1, 2.68, .3), (.04, 2.78, .22), (.02, 2.98, .16)), (.19, .14, .08, .008)), (((.0, 1.86, -.42), (.06, 1.8, -.7), (.0, 1.86, -.9), (.12, 1.98, -1.12)), (.26, .17, .09, .008)), (((0.16, 2.5, 0.2), (0.3, 2.7, 0.16), (0.26, 2.86, 0.04), (0.44, 3.06, -0.04)), (.15, .11, .06, .008)), (((-0.18, 2.5, 0.14), (-0.24, 2.74, 0.06), (-0.12, 2.92, -0.04), (-0.18, 3.16, -0.14)), (.16, .11, .06, .008)), (((0.2, 2.44, -0.3), (0.36, 2.7, -0.5), (0.36, 2.86, -0.7), (0.58, 3.04, -0.92)), (.22, .15, .08, .008)), (((-0.2, 2.42, -0.32), (-0.28, 2.66, -0.54), (-0.22, 2.8, -0.76), (-0.34, 3.0, -0.98)), (.2, .14, .08, .008)), (((0.42, 2.24, 0.12), (0.62, 2.34, 0.08), (0.68, 2.46, -0.02), (0.86, 2.6, -0.06)), (.14, .1, .055, .008))): c = curve(P, p, r); d = c if d is None else su(d, c, .06)
        return ss(d, ell(P, (0, 1.98, .5), (.5, .43, .42)), .05)
    def flc(c, a, b): return lambda P, N: (lambda t: mix(mix(mix(Y, O, sm(.05, .4, t)), R, sm(.5, .9, t)), W, sm(.15, -.1, t) * .5))((np.linalg.norm((P - A(*c)) * A(.8, 1, 1), axis=1) - a) / (b - a) + (noise(P, (6.5, 2.6, 6.5)) - .5) * .85)
    solid('Flame', hair, flc((0, 2.0, 0), .36, 1.1), 3000, .036, (0, 2.3, -.1), 'Head', aok=.2)
    for s, a, L, h in ((1, 'L', ((.56, 1.36, 0), (.98, 1.2, .02), (.9, .9, .34)), (.84, .84, .44)), (-1, 'R', ((-.56, 1.36, 0), (-.94, 1.22, .22), (-1.14, 1.42, .5)), (-1.18, 1.52, .58))):
        w = [L[1][i] * .3 + L[2][i] * .7 for i in range(3)]; ax_ = A(*L[2]) - A(*L[1]); ax_ = ax_ / np.linalg.norm(ax_); u1 = np.cross(ax_, A(0, .3, 1)); u1 /= np.linalg.norm(u1); u2 = np.cross(ax_, u1); BP = [A(*w) + .15 * (u1 * math.cos(t) + u2 * math.sin(t)) for t in np.arange(8) * math.pi / 4]
        bead = lambda P, BP=BP: np.min([box(P, c, (.045,) * 3) * .8 for c in BP], axis=0); fing = [(h[0] + i * .085, h[1] + (.09 if s < 0 else -.07), h[2] + .05 - abs(i) * .02) for i in (-1, 0, 1)]
        def am(P, L=L, h=h, fing=fing): return uni(.05, curve(P, L, (.18, .14, .12)), ell(P, h, (.15, .12, .13)), *[ell(P, c, (.055, .07, .055)) for c in fing])
        solid('Arm' + a, lambda P, am=am, bead=bead: np.minimum(am(P), bead(P)), lambda P, N, bead=bead, am=am: np.where((bead(P) < am(P))[:, None], mix(C('2a2326'), C('75696c'), sm(.3, .9, N[:, 1])), mix(O, C('ffb347'), sm(.2, .9, N[:, 1]) * .6)), 1000, .026, L[0], 'Body', aok=.4)
    def hf(P): return su(su(curve(P, ((-1.2, 1.74, .58), (-1.26, 1.98, .56), (-1.17, 2.18, .56), (-1.24, 2.46, .56)), (.2, .19, .1, .008)), curve(P, ((-1.3, 1.78, .58), (-1.42, 1.98, .56), (-1.38, 2.2, .56)), (.13, .09, .008)), .05), curve(P, ((-1.08, 1.78, .58), (-.99, 1.94, .56), (-1.04, 2.12, .56)), (.12, .08, .008)), .05)
    solid('HandFireR', hf, lambda P, N: mix(flc((-1.2, 1.72, .7), .05, .62)(P, N), W, disc(P[:, 0], P[:, 1], -1.2, 1.76, .13, .16, .9) * F(N)), 620, .028, (-1.2, 1.66, .56), 'ArmR', aok=.2)
    face(H, [(.215, 2.09, .088, .115), (-.215, 2.09, .088, .115)], NK, 'Head', EB, eye('8a4a20', '2a0f08'), wide=.1, arc=.06); build(out, who, 'ffd23c')
elif who == 'bee2':
    Y, Y2, K, W, K2 = C('ffd033'), C('f0a21c'), C('3a2618'), C('f7efe0'), C('5d4128'); NK = (0, 1.66, .3)
    def head(P): q = mir(P); return su(ell(q, (0, 2.0, .5), (.57, .53, .5)), ell(q, (.25, 1.87, .6), (.32, .29, .33)), .12)
    def headc(P, N):   # 黒い 頭に、ハート形の 黄色い 顔
        x, y, z = P.T; ax = np.abs(x); f = fur(P, 24, 6); hd = mix(K, K2, sm(.5, .85, f) * .8); m = np.maximum(disc(ax, y, .235, 2.05, .275, .28, .08), disc(x, y, 0, 1.82, .44, .27, .08)) ; m = np.where(z > .45, m * sm(-.1, .15, N[:, 2]), 0); g = mix(hd, mix(Y, Y2, sm(.5, .85, f) * .35), m); fr = F(N); g = mix(g, C('ff9a6a'), disc(ax, y, .4, 1.83, .1, .06, .6) * fr * .7)
        g = mix(g, C('3a2010'), line(ax, y, ((.1, 2.17), (.22, 2.225), (.36, 2.31)), .022) * fr); return mix(g, C('5a2c10'), np.maximum(np.maximum(line(x, y, ((0, 1.83), (.06, 1.79), (.13, 1.82)), .013), line(x, y, ((0, 1.83), (-.06, 1.79), (-.13, 1.82)), .013)), disc(x, y, 0, 1.87, .03, .018, .3)) * fr)
    H = solid('Head', head, headc, 2200, .035, NK, 'Body', 1.3)
    ab = lambda P: rot(P, (0, 1.1, -.6), 'X', -14); AX = np.array(Matrix.Rotation(math.radians(-14), 3, 'X')) @ A(0, 0, -1)
    def body(P): q = ab(P); return uni(.08, ell(q, (0, 1.1, -.72), (.64, .62, .86)), cone(q, (0, 1.1, -1.5), (0, 1.12, -1.85), .12, .012), ell(P, (0, 1.36, .12), (.46, .44, .42)))
    def bodyc(P, N): t = (P - A(0, 1.1, -.6)) @ AX; f = fur(P, 22, 6); t = t + (f - .5) * .07; k = sm(-.06, .06, np.sin((t + .12) * 2 * np.pi / .5) * .16); g = mix(mix(Y, Y2, sm(.5, .85, f) * .5), mix(K, K2, sm(.55, .85, f) * .6), k); return mix(g, K, np.maximum(sm(.74, .82, t), sm(-.3, -.36, t)))
    solid('Body', body, bodyc, 2400, .04)
    def col(P): q = rot(P, (0, 1.62, .26), 'X', -16); a = np.arctan2(q[:, 0], q[:, 2] - .24); r = np.hypot(q[:, 0], q[:, 2] - .24); w = .05 * np.sin(a * 11) * np.sin(a * 5 + 1); return np.hypot(r - .42 - w, (q[:, 1] - 1.6) * .9) - .17 + (noise(P, (10, 10, 10)) - .5) * .08
    solid('Collar', col, lambda P, N: mix(W, C('cdb996'), sm(.45, .8, noise(P, (10, 10, 10)) * .5 + fur(P, 26, 6) * .5) * .8), 1700, .034, NK, 'Body')
    BK = C('26232b')
    def armor(P):   # 黒と 金の よろい
        q = mir(P); ch = np.maximum(np.maximum(ell(P, (0, 1.34, .14), (.53, .5, .49)), -ell(P, (0, 1.34, .1), (.47, .45, .43))), np.maximum(P[:, 1] - 1.56, -.05 - P[:, 2] * 1)); p = 9
        for i, (c, r) in enumerate((((.56, 1.5, .16), (.25, .2, .27)), ((.63, 1.34, .16), (.23, .17, .25)))): p = np.minimum(p, np.maximum(ell(q, c, r), c[1] - .09 - q[:, 1]))
        return np.minimum(ch, p)
    def armc(P, N):
        x, y, z = P.T; ax = np.abs(x); g = mix(BK, C('77727f'), sm(.35, .95, N[:, 1] * .7 + N[:, 2] * .35) * .8); e1 = np.abs(y - 1.41 - 0 * z); pad = ax > .5; t = np.where(pad, np.maximum(1 - sm(.018, .03, np.abs(y - 1.435)), 1 - sm(.018, .03, np.abs(y - 1.275))), 0); front = (z > .3) & ~pad; t = np.maximum(t, front * np.maximum(1 - sm(.014, .026, np.abs(ax - .06 - (1.56 - y) * .5)), 1 - sm(.014, .026, np.abs(y - 1.05 - .4 * ax)))); t = np.maximum(t, front * star(x, y, 0, 1.36, .1, 4, .4)); t = np.maximum(t, pad * line(z, y, ((.02, 1.54), (.12, 1.6), (.22, 1.56), (.32, 1.62)), .018)); return mix(g, mix(C('d9962a'), C('ffe9a0'), sm(.2, .9, N[:, 1] * .5 + N[:, 2] * .5)), t)
    solid('Armor', armor, armc, 1800, .026, (0, 1.4, .1), 'Body', ao=False)
    solid('Antenna', lambda P: (lambda q: np.minimum(curve(q, ((.2, 2.42, .5), (.3, 2.72, .56), (.46, 2.86, .76)), (.032, .027, .025)), ell(q, (.49, 2.88, .8), (.09, .09, .09))))(mir(P)), lambda P, N: mix(K, C('8a6038'), sm(.2, .9, N[:, 1])), 620, .02, (0, 2.42, .5), 'Head', ao=False)
    CC = (0, 2.5, .36); solid('Crown', crownf(CC, .24, .32, -8, 6, .022, .036), GOLD, 1300, .018, CC, 'Head', ao=False)
    for s, a in ((1, 'L'), (-1, 'R')):
        for nm, L, w, up, bk, h in (('Wing', 1.75, .46, .72, .7, (s * .2, 1.62, -.12)), ('Wing2', 1.15, .32, .2, .8, (s * .22, 1.5, -.2))): v, f, hh, LL, ww, d, e = wingp(s, h, L, w, up, bk); mesh(nm + a, v, f, wc(hh, LL, ww, d, e), h, 'Body')
        ar = lambda P, s=s: (lambda q: su(curve(q, ((.52, 1.36, .2), (.6, 1.08, .52), (.24 if s > 0 else .14, 1.02 if s > 0 else 1.1, .88 if s > 0 else .96)), (.13, .12, .095)), ell(q, (.2 if s > 0 else .08, 1.02 if s > 0 else 1.12, .92 if s > 0 else 1.0), (.12, .11, .11)), .04))(P * A(s, 1, 1))
        def arc(P, N): x, y, z = P.T; g = mix(K, C('6d4c30'), sm(.2, .9, N[:, 1]) * .7); m = (z > .42) & (z < .8); g = np.where(m[:, None], mix(BK, C('77727f'), sm(.35, .95, N[:, 1]) * .8), g); return mix(g, C('e2aa3a'), np.maximum(1 - sm(.015, .025, np.abs(z - .43)), 1 - sm(.015, .025, np.abs(z - .79))))
        solid('Arm' + a, ar, arc, 620, .028, (s * .52, 1.36, .2), 'Body')
        lg = lambda P, s=s: (lambda q: su(curve(q, ((.26, .72, -.5), (.34, .46, -.42), (.3, .2, -.52)), (.13, .1, .07)), ell(q, (.3, .15, -.44), (.09, .075, .15)), .03))(P * A(s, 1, 1)); solid('Leg' + a, lg, lambda P, N: mix(K, C('6d4c30'), sm(.2, .9, N[:, 1]) * .7), 420, .03, (s * .26, .74, -.5), 'Body')
    h0, h1 = A(.16, .98, .9), A(-.12, 1.14, 1.02); D_ = (h1 - h0) / np.linalg.norm(h1 - h0); UP = np.cross(D_, A(0, 0, 1)); UP /= np.linalg.norm(UP); NN = np.cross(D_, UP)
    def sw(P):   # 金の 剣（よこに かまえる）
        q = P - h0; t, u, n = q @ D_, q @ UP, q @ NN; grip = np.maximum(np.hypot(u, n) - .045, np.abs(t - .16) - .26); pom = ell(np.stack([t, u, n], 1), (-.13, 0, 0), (.07,) * 3); gd = np.maximum(np.maximum(np.abs(t - .46 - .25 * np.abs(u)) - .045, np.abs(u) - .24), np.abs(n) - .055); w = .115 * (1 - sm(1.3, 1.72, t) * .98) + .02 * sm(1.0, 1.3, t); bl = np.maximum(np.maximum(np.abs(u) + np.abs(n) * 2.2 - w, .46 - t), t - 1.72); return np.minimum(np.minimum(grip, pom), np.minimum(gd, bl * .7))
    def swc(P, N): q = P - h0; t, u = q @ D_, q @ UP; g = GOLD(P, N); b = t > .52; g = np.where(b[:, None], mix(C('ffc83c'), C('fff6c0'), sm(-.3, .8, N @ UP)), g); g = mix(g, C('fffdf0'), b * (1 - sm(.008, .02, np.abs(u))) * .9); return np.where(((t > -.06) & (t < .4))[:, None], C('4a2f1c'), g)
    solid('Sword', sw, swc, 1500, .013, tuple(h0), 'Body', ao=False)
    face(H, [(.235, 2.03, .12, .15), (-.235, 2.03, .12, .15)], NK, 'Head', EB, eye('6b3f1c', '1c0f08'), wide=.12); build(out, who, 'ffc22e')
elif who == 'rabbit2':
    B, B2, W, Y = C('2f3f86'), C('5a6cb8'), C('f3f5fb'), C('ffe89a'); NK = (0, 1.42, .06); fu = lambda P: mix(B, B2, sm(.5, .85, fur(P, 24, 6)) * .35)
    def head(P): q = mir(P); return uni(.14, ell(q, (0, 1.86, .12), (.54, .48, .47)), ell(q, (.23, 1.7, .26), (.29, .24, .27)), ell(q, (.07, 1.68, .53), (.13, .1, .1)))
    def headc(P, N):
        x, y, z = P.T; ax = np.abs(x); g = fu(P); fr = F(N); g = mix(g, C('4a5cb0'), disc(ax, y, .1, 1.67, .2, .12, .6) * fr * .8); m = disc(x, y, 0, 2.15, .125, .125, .1) * (1 - disc(x, y, .06, 2.185, .1, .1, .1)); g = mix(g, C('ffd76a'), disc(x, y, -.01, 2.14, .22, .22, .9) * fr * .4); g = mix(g, C('fff0b0'), m * fr)
        for cx, cy, r in ((.42, 1.6, .07), (.33, 2.12, .035), (.5, 1.76, .035), (-.4, 1.56, .05), (-.36, 2.16, .04), (.2, 1.52, .03)): g = mix(g, Y, star(x, y, cx, cy, r, 4, .28) * fr)
        g = mix(g, C('8fa0dc'), disc(x, y, 0, 1.755, .05, .03, .3) * (z > .4)); return mix(g, C('131b45'), np.maximum(np.maximum(line(x, y, ((0, 1.72), (0, 1.68)), .01), line(ax, y, ((0, 1.68), (.06, 1.645), (.13, 1.67)), .012)), line(ax, y, ((.355, 1.96), (.42, 2.0), (.46, 2.05)), .013)) * (z > .2))
    H = solid('Head', head, headc, 2300, .035, NK, 'Body', 1.35)
    ERS = {'EarL': (((.2, 2.22, .06), (.3, 2.6, .02), (.46, 2.86, .02), (.74, 2.86, .1), (.94, 2.62, .16)), (.1, .18, .19, .17, .03)), 'EarR': (((-.2, 2.22, .06), (-.3, 2.6, .0), (-.44, 3.0, -.04), (-.56, 3.36, -.1)), (.1, .19, .19, .03))}
    for n, (p, r) in ERS.items():
        def ear(P, p=p, r=r):
            c = (0, 2.3, .05); s = (1, 1, .42); q = flat(P, c, s); pp = [tuple(flat(A(*k)[None], c, s)[0]) for k in p]; d = curve(q, pp, r) * .6; p2 = [tuple(flat((A(*k) + A(0, 0, .09))[None], c, s)[0]) for k in p[1:]]; return ss(d, curve(q, p2, [max(.01, k * .62) for k in r[1:]]) * .6, .02)
        def earc(P, N, p=p): L = spline(p, 40); d = np.array([np.linalg.norm(P - k, axis=1) for k in L]); u = d.argmin(0) / (len(L) - 1); i = sm(.35, .7, N[:, 2]) * sm(.12, .4, u) * sm(1, .8, u) * sm(.14, .11, np.min([np.linalg.norm(P[:, :2] - k[:2], axis=1) for k in L], axis=0)); g = mix(mix(B, C('b9c1d6'), sm(.72, .95, u) * .9), C('9fd6f2'), i); return mix(g, Y, np.max([star(P[:, 0], P[:, 1], *q, 4, .28) for q in ((-.36, 2.5, .04), (.24, 2.42, .04), (.82, 2.72, .04), (-.5, 3.1, .035))], axis=0) * (1 - i))
        solid(n, ear, earc, 640, .032, p[0], 'Head', box=((-1.9, 0, -2), (1.9, 3.6, 2)))
    def ering(P):   # 星の 耳かざり
        d = 9
        for cx, cy, z in ((-.27, 2.3, .13), (.33, 2.34, .13)): x, y = P[:, 0] - cx, P[:, 1] - cy; d = np.minimum(d, np.maximum(np.abs(np.hypot(x, y - .14) - .045) - .012, np.abs(P[:, 2] - z) - .014)); d = np.minimum(d, np.maximum(np.maximum(np.abs(x) - .009, np.abs(y - .02) - .07), np.abs(P[:, 2] - z) - .01)); a = (np.arctan2(x, y + .11) % (2 * np.pi / 5)); a = np.minimum(a, 2 * np.pi / 5 - a); rr = np.hypot(x, y + .11); d = np.minimum(d, np.maximum(rr * np.cos(a) * .5 + rr * np.sin(a) * .9 - .05, np.abs(P[:, 2] - z) - .02))
        return d
    solid('Earring', ering, lambda P, N: mix(C('b9c3dc'), C('ffffff'), sm(0, .8, N[:, 1] + N[:, 2])), 700, .011, (0, 2.42, .2), 'Head', ao=False)
    def body(P): q = mir(P); return uni(.14, ell(q, (0, .86, -.04), (.45, .5, .4)), ell(q, (0, 1.2, .0), (.34, .32, .3)))
    def bodyc(P, N): x, y, z = P.T; g = mix(fu(P), C('4658a6'), disc(x, y, 0, .9, .3, .4, .8) * F(N) * .8); return mix(g, Y, np.max([star(x, y, *q, 4, .28) for q in ((-.2, 1.02, .05), (.22, .8, .06), (.05, .66, .035), (-.3, .72, .04), (.3, 1.05, .035))], axis=0) * (np.abs(N[:, 2]) > .3))
    solid('Body', body, bodyc, 1200, .035, den=1.1)
    for s, a in ((1, 'L'), (-1, 'R')):
        hand = (.6, 1.06, .3) if s > 0 else (.26, .66, .5)
        ff = lambda P, s=s, hand=hand: (lambda q: su(curve(q, ((.3, 1.2, .1), (.46, .98, .26), hand), (.13, .11, .09)), ell(q, hand, (.11, .1, .12)), .04))(P * A(s, 1, 1))
        def bf(P, s=s): q = P * A(s, 1, 1); return uni(.08, ell(q, (.3, .6, .22), (.22, .24, .32)), cone(q, (.33, .5, .42), (.36, .34, .76), .15, .1), ell(rot(q, (.37, .36, .86), 'X', -20), (.37, .38, .88), (.135, .23, .1)))
        def bc(P, N, s=s): x, y, z = P[:, 0] * s, P[:, 1], P[:, 2]; g = fu(P); fr = sm(.3, .5, N[:, 2]) * (z > .8); g = mix(g, C('8f9ad0'), np.maximum(disc(x, y, .37, .31, .065, .055, .2), np.max([disc(x, y, .37 + i * .07, .46 - abs(i) * .02, .028, .035, .2) for i in (-1, 0, 1)], axis=0)) * fr); return mix(g, Y, star(x, y, .3, .66, .06, 4, .28) * F(N) * (z < .7))
        solid('LegF' + a, ff, lambda P, N: fu(P), 420, .03, (s * .3, 1.2, .1), 'Body'); solid('LegB' + a, bf, bc, 620, .03, (s * .28, .6, .1), 'Body')
    solid('Tail', lambda P: ell(P, (0, .62, -.52), (.2, .2, .19)) + (noise(P, (9, 9, 9)) - .5) * .05, lambda P, N: mix(W, C('c3cbe2'), sm(.45, .8, noise(P, (9, 9, 9))) * .7), 420, .03, (0, .6, -.4), 'Body')
    # 星空の マント：えりもと → うしろへ ひろがる
    v, f = [], []; n, m = 26, 12
    for u in (1, -1):
        k = len(v)
        for i in range(n + 1):
            t = i / n * 2 - 1; th = t * 1.75
            for j in range(m + 1): q = j / m; r = .35 + .85 * q ** 1.15 + .06 * q * math.sin(t * 13); x = r * math.sin(th) * (1 + .12 * q); z = -r * math.cos(th) * (.72 - .12 * q) - .02 + .1 * (1 - q); y = 1.42 - 1.08 * q + .16 * q * t * t + .05 * q * math.sin(t * 13 + 1); v.append((x * (1 + u * .012), y, z * (1 + u * .012) + (0 if abs(t) < .9 else 0)))
        for i in range(n):
            for j in range(m): q = (k + i * (m + 1) + j, k + i * (m + 1) + j + 1, k + (i + 1) * (m + 1) + j + 1, k + (i + 1) * (m + 1) + j); f.append(q if u < 0 else q[::-1])
    r_ = np.random.RandomState(5); ST = [(r_.uniform(-1.7, 1.7), r_.uniform(.4, 1.35), r_.uniform(.015, .05)) for _ in range(46)]
    def capec(P, N): th = np.arctan2(P[:, 0], -P[:, 2]); y = P[:, 1]; g = mix(C('1c2660'), C('2f3f9a'), sm(.4, 1.3, y)); n_ = noise(P, (3, 3, 3)); g = mix(g, C('5a5ad0'), sm(.55, .8, n_) * .7); g = mix(g, C('4fb0e0'), sm(.62, .8, noise(P + 5, (4, 4, 4))) * .6); g = mix(g, C('e8f0ff'), np.max([star(th, y, a, b, c, 4, .3) for a, b, c in ST], axis=0)); return mix(g, C('c9d6ff'), sm(.055, .03, np.abs(y - 1.42 + 1.08 - .16 * (th / 1.75) ** 2)) * .5)
    mesh('Cape', v, f, capec, (0, 1.42, -.2), 'Body')
    def bow(P): q = rot(P, (0, 1.42, 0), 'X', 10); r = np.hypot(np.hypot(q[:, 0] / .36, q[:, 2] / .34) * .35 - .35, q[:, 1] - 1.42) - .06; m_ = mir(P); return uni(.03, r, ss(ell(m_, (.16, 1.36, .4), (.15, .09, .05)), ell(m_, (.17, 1.36, .43), (.08, .04, .06)), .02), curve(m_, ((.03, 1.32, .42), (.08, 1.18, .46), (.14, 1.02, .46)), (.028, .036, .04)))
    solid('Ribbon', bow, lambda P, N: np.where((P[:, 2] > .33)[:, None], mix(W, C('b4bdd6'), sm(.5, .8, noise(P, (18, 6, 18))) * .5), mix(C('26327a'), C('5566c0'), sm(.2, .9, N[:, 1]))), 1200, .022, NK, 'Body')
    solid('Brooch', lambda P: (lambda x, y: (lambda a, r: np.maximum(r * np.cos(np.minimum(a, 2 * np.pi / 5 - a)) * .5 + r * np.sin(np.minimum(a, 2 * np.pi / 5 - a)) * .9 - .06, np.abs(P[:, 2] - .46) - .03))(np.arctan2(x, y) % (2 * np.pi / 5), np.hypot(x, y)))(P[:, 0], P[:, 1] - 1.38), lambda P, N: mix(C('c9d3ea'), C('ffffff'), sm(0, .8, N[:, 1] + N[:, 2])), 200, .012, NK, 'Body', ao=False)
    v = [((1.42 + .1 * math.cos(b)) * math.sin(a), 1.6 + (1.42 + .1 * math.cos(b)) * math.cos(a), -.06 + .1 * math.sin(b)) for a in np.arange(56) * math.pi / 28 for b in np.arange(10) * math.pi / 5]
    mesh('Ring_N', v, [(i * 10 + j, i * 10 + (j + 1) % 10, (i + 1) % 56 * 10 + (j + 1) % 10, (i + 1) % 56 * 10 + j) for i in range(56) for j in range(10)], None, (0, 1.6, -.06), '', 1, True)
    face(H, [(.245, 1.88, .12, .145), (-.245, 1.88, .12, .145)], NK, 'Head', EB, eye('f2b93a', '7a4a08'), wide=.12); build(out, who, 'ffe89a')
elif who == 'dragon2':
    B, B2, CR, GO = C('2f9fa8'), C('1c6f80'), C('f7e6bd'), C('d9a23a'); NK = (0, 1.72, .3); BX = ((-1.9, -.4, -2.9), (1.9, 3.5, 2))
    def scale(P, f=8.0): u, v = np.arctan2(P[:, 0], P[:, 2] + .001) * 5.5, P[:, 1] * f; r = np.floor(v); u = u + (r % 2) * .5; a = (u % 1) - .5; b = v - r; return (1 - sm(.03, .09, np.abs(np.hypot(a, b * .7) - .45))) * sm(.45, .65, noise(P, (3.2, 3.2, 3.2)))
    def head(P): q = mir(P); return uni(.1, ell(q, (0, 2.36, .58), (.4, .36, .42)), ell(q, (0, 2.2, 1.0), (.27, .17, .36)), ell(q, (.2, 2.2, .72), (.2, .18, .26)), ell(q, (.09, 2.33, 1.26), (.08, .055, .07)), cone(q, (.2, 2.52, .74), (.3, 2.6, .5), .09, .05), cone(P, (0, 2.2, .4), (0, 1.8, .28), .26, .28))
    def headc(P, N):
        x, y, z = P.T; ax = np.abs(x); g = mix(B, B2, scale(P) * .45); g = mix(g, C('62c7c4'), sm(.6, .85, noise(P, (4, 4, 4))) * .35); mo = 2.125 + .13 * sm(1.2, .74, z); g = mix(g, CR, sm(mo + .008, mo - .008, y) * sm(.3, .42, z + (2.1 - y) * .6) * sm(.34, .26, ax)); g = mix(g, C('123c47'), (1 - sm(.011, .022, np.abs(y - mo))) * (z > .66) * sm(.4, .34, ax)); g = mix(g, C('124652'), disc(ax, y, .085, 2.35, .028, .02, .3) * (z > 1.2)); return mix(g, C('124652'), line(ax, z, ((.14, .92), (.24, .84), (.33, .68)), .012) * sm(.0, .5, N[:, 1]) * (y > 2.45) * .45)
    H = solid('Head', head, headc, 2400, .035, NK, 'Body', 1.35)
    def horn(P):
        q = mir(P); d = curve(q, ((.2, 2.6, .42), (.36, 2.82, .24), (.44, 3.02, .1), (.38, 3.26, .12)), (.12, .1, .066, .008))
        for a, b, r in (((0, 2.66, .68), (0, 2.82, .66), .055), ((0, 2.68, .46), (0, 2.92, .36), .07), ((0, 2.6, .26), (0, 2.8, .08), .07), ((0, 2.36, .16), (0, 2.5, -.06), .065), ((0, 2.1, .06), (0, 2.22, -.16), .06), ((.34, 2.3, .36), (.62, 2.36, .12), .065), ((.34, 2.14, .4), (.56, 2.1, .18), .055), ((.24, 2.0, .4), (.4, 1.9, .24), .05)): d = np.minimum(d, cone(q, a, b, r, .01))
        return d
    gold = lambda P, N: mix(mix(GO, C('8a5a18'), sm(.55, .8, np.sin(P[:, 1] * 55 + np.abs(P[:, 0]) * 20) * .5 + .5) * .5), C('ffe9a0'), sm(.4, .95, N[:, 1] * .5 + N[:, 2] * .6) * .7)
    solid('Horns', horn, gold, 1200, .025, NK, 'Head', box=BX)
    def body(P): q = mir(P); return uni(.16, ell(rot(P, (0, 1.4, .06), 'X', 35), (0, 1.4, .06), (.42, .5, .4)), ell(rot(P, (0, .96, -.3), 'X', 40), (0, .96, -.3), (.4, .5, .4)), cone(P, (0, 1.6, .2), (0, 1.94, .32), .34, .26))
    def bodyc(P, N):
        x, y, z = P.T; w = .25; u = y * .8 + z * -.35; fr = sm(-.05, .1, z * .75 - (y - 1.2) * .55 + .12); m = sm(w + .02, w - .02, np.abs(x)) * sm(.05, .25, N[:, 2] * .8 - N[:, 1] * .45); g = mix(B, B2, scale(P, 9) * .4); g = mix(g, C('62c7c4'), sm(.6, .85, noise(P, (4, 4, 4))) * .3); g = mix(g, CR, m); return mix(g, C('b98f52'), m * (1 - sm(.012, .03, np.abs(((u + .25 * x * x) * 6.2) % 1 - .5) / 6.2 * 2)) * .75)
    solid('Body', body, bodyc, 1700, den=1.1)
    TP = ((0, .8, -.6), (0, .5, -1.0), (0, .3, -1.5), (0, .42, -2.02), (0, .86, -2.3), (0, 1.28, -2.18)); TW = (.31, .24, .175, .125, .08, .025)
    def tail(P):
        d = curve(P, TP, TW); SL = spline(TP, 6)
        for k in range(2, 28, 4): q = SL[k]; t = SL[min(k + 1, 30)] - SL[k - 1]; t = t / np.linalg.norm(t); nn = A(0, -t[2], t[1]); rr = np.interp(k / 6, range(6), TW); d = np.minimum(d, cone(P, tuple(q + nn * rr * .7), tuple(q + nn * (rr + .2 - k * .003) + t * .1), .06, .01))
        for dx, dy, dz in ((0, .3, .02), (.17, .16, -.02), (-.17, .16, -.02), (0, .12, -.2)): d = np.minimum(d, cone(P, (0, 1.24, -2.19), (dx, 1.24 + dy, -2.19 + dz), .055, .01))
        return d
    TL = np.array(spline(TP, 6)); TR = np.array([q[0] for q in spline([(k, 0, 0) for k in TW], 6)])
    def tailc(P, N): D_ = np.array([np.linalg.norm(P - k, axis=1) - r for k, r in zip(TL, TR)]); o = D_.min(0); g = mix(mix(B, B2, scale(P, 9) * .4), CR, sm(-.35, -.7, N[:, 1]) * (P[:, 2] > -1.95)); return np.where((o > .035)[:, None], GO, g)
    solid('Tail', tail, tailc, 1500, .034, TP[0], 'Body', box=BX)
    solid('Spikes', lambda P: np.min([cone(P, a, b, .075, .01) for a, b in (((0, 1.86, .0), (0, 2.0, -.22)), ((0, 1.62, -.24), (0, 1.78, -.46)), ((0, 1.3, -.5), (0, 1.44, -.74)), ((0, 1.0, -.66), (0, 1.1, -.92)))], axis=0), gold, 300, .024, (0, 1.4, -.3), 'Body', ao=False)
    for s, a in ((1, 'L'), (-1, 'R')):
        h = (s * .26, 1.62, -.16); v, f, cl = wing(s, h, .34, 2.0, C('6fdcf2'), C('38b6d8'), B, GO, 'e2fcff'); mesh('Wing' + a, v, f, cl, h, 'Body', 1.1)
        am = lambda P, s=s: (lambda q: np.minimum(uni(.05, curve(q, ((.36, 1.42, .26), (.56, 1.16, .34), (.46, 1.04, .64)), (.15, .12, .085)), ell(q, (.45, 1.02, .7), (.1, .085, .1))), np.min([cone(q, (.45 + i * .06, 1.0, .76), (.45 + i * .075, .92, .88), .035, .008) for i in (-1, 0, 1)], axis=0)))(P * A(s, 1, 1))
        ac = lambda P, N: np.where(((P[:, 2] > .79) & (P[:, 1] < 1.0))[:, None], GO, mix(B, B2, scale(P, 10) * .4)); solid('Arm' + a, am, ac, 560, .028, (s * .36, 1.42, .26), 'Body')
        def lg(P, s=s): q = P * A(s, 1, 1); return uni(.08, ell(q, (.36, .82, -.16), (.23, .34, .29)), cone(q, (.38, .66, -.02), (.4, .34, -.1), .16, .1), ell(q, (.4, .24, .02), (.14, .1, .22)))
        def cw(P, s=s): q = P * A(s, 1, 1); return np.min([cone(q, (.4 + i * .085, .22, .18), (.4 + i * .1, .15, .33), .045, .01) for i in (-1, 0, 1)], axis=0)
        solid('Leg' + a, lambda P, lg=lg, cw=cw: np.minimum(lg(P), cw(P)), lambda P, N, cw=cw: np.where((cw(P) < .012)[:, None], GO, mix(B, B2, scale(P, 9) * .4)), 760, .03, (s * .34, .96, -.24), 'Body')
    GC = A(0, 1.36, .5); TI = lambda P: rot(P, tuple(GC), 'X', 25) - GC
    def hexd(P, w, h): q = np.abs(TI(P)); x, y = q[:, 0], q[:, 1]; return np.maximum(x - w, (x * h * .42 + y * w - w * h) / math.hypot(h * .42, w))
    solid('Bezel', lambda P: np.maximum(hexd(P, .12, .22), np.abs(TI(P)[:, 2]) - .05), lambda P, N: mix(GO, C('ffe9a0'), sm(.2, .9, N[:, 1])), 260, .013, NK, 'Body', 1.3, ao=False)
    def gem(P): e = hexd(P, .09, .185); return np.maximum(e, (TI(P)[:, 2] - .085) * .8 + np.maximum(e + .045, 0) * .75)
    def gemc(P, N): q = TI(P); x, y = q[:, 0], q[:, 1]; e = hexd(P, .09, .185); t = sm(-.043, -.047, e); a = np.arctan2(y, x); g = mix(C('3aa0e8'), C('9fe8ff'), (np.floor((a + 7) / (np.pi / 3)) % 2)); g = mix(g, mix(C('7fd8ff'), C('ecfdff'), sm(-.08, .1, y + x * .6)), t); return mix(g, C('ffffff'), disc(x, y, -.03, .07, .018, .026, .3))
    solid('Crystal', lambda P: np.maximum(gem(P), -.06 - TI(P)[:, 2]), gemc, 260, .011, NK, 'Body', 2.0, ao=False)
    face(H, [(.215, 2.42, .1, .125), (-.215, 2.42, .1, .125)], NK, 'Head', EB, eye('f4b52c', '8a4c08'), wide=.1, tilt=.3); build(out, who, '9fe8ff')
