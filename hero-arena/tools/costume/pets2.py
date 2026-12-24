"""ペット 5匹（wolf fire bee rabbit dragon）。使い方: PYTHONPATH=bpyの場所 python3 pets2.py 出力フォルダ 名前"""
import sys; from petlib import *
out, who = sys.argv[1:3]; EB = (0, .86, .28, 1)
one = lambda c: lambda P, N: np.tile(C(c), (len(P), 1))
F = lambda N: sm(.05, .35, N[:, 2])   # まえを むいて いる ところ だけ
if who == 'wolf':
    G, W, K = C('b9c2cf'), C('f4f7fb'), C('414b62'); NK = (0, 1.12, .1)
    def head(P):
        q = mir(P); d = uni(.16, ell(q, (0, 1.5, .3), (.62, .54, .5)), ell(q, (.3, 1.32, .4), (.36, .3, .32)), ell(q, (0, 1.27, .74), (.23, .18, .25)))
        for a, b, r in (((.5, 1.42, .3), (.83, 1.36, .16), .14), ((.5, 1.28, .3), (.82, 1.14, .18), .15), ((.4, 1.16, .32), (.6, .95, .24), .15), ((.05, 1.95, .32), (.09, 2.13, .42), .1)): d = su(d, cone(q, a, b, r, .012), .07)
        return su(d, ell(q, (0, 1.36, .99), (.1, .075, .07)), .02)
    def headc(P, N):
        x, y, z = P.T; f = fur(P); g = mix(G, W, sm(1.42, 1.2, y + .25 * np.abs(x) * (z < .3) + (f - .5) * .12)); g = mix(g, W, np.maximum(disc(np.abs(x), y, .2, 1.78, .12, .06, .5), disc(np.abs(x), y, .2, 1.36, .3, .22, .4)) * F(N) * .9); g = mix(g, C('98a3b6'), sm(.55, .85, f) * .45); g = mix(g, K, sm(1.75, 2.1, y + (f - .5) * .2) * sm(.35, -.1, z) * .55)
        for i, k in ((-1, .95), (0, 1.15), (1, .95)): g = mix(g, C('8df0ff'), line(x, y, ((i * .115 + .045, 1.80 + .1 * k), (i * .115 + .0, 1.80), (i * .115 - .05, 1.80 - .12 * k)), .026) * F(N))
        g = mix(g, C('2a3040'), np.maximum(line(x, y, ((0, 1.29), (0, 1.22)), .012), np.maximum(line(x, y, ((0, 1.22), (.1, 1.175), (.2, 1.215)), .014), line(x, y, ((0, 1.22), (-.1, 1.175), (-.2, 1.215)), .014))) * (z > .6)); n = ell(P, (0, 1.36, .99), (.105, .08, .09)) < .012; g = np.where(n[:, None], C('20232d'), g); return mix(g, C('ffffff'), n * disc(x, y, -.03, 1.395, .035, .018, .4) * .85)
    H = solid('Head', head, headc, 2600, .035, NK, 'Body', 1.35)
    for s, n in ((1, 'EarL'), (-1, 'EarR')):
        def ear(P, s=s): q = P * A(s, 1, 1); f = flat(q, (.4, 1.9, .24), (1, 1, .5)); d = curve(f, ((.36, 1.84, .24), (.43, 2.08, .24), (.53, 2.42, .2)), (.25, .185, .015)); return ss(d * .7, curve(flat(q, (.4, 1.9, .33), (1, 1, .5)), ((.38, 1.86, .36), (.44, 2.08, .36), (.52, 2.32, .33)), (.15, .115, .01)), .03)
        def earc(P, N, s=s): x = P[:, 0] * s; f = fur(P); i = disc(x + .02 - (P[:, 1] - 2.05) * .2, P[:, 1], .43, 2.02, .14, .3, .3) * sm(.0, .3, N[:, 2]); g = mix(K, G, sm(2.12, 1.86, P[:, 1] + (f - .5) * .15)); g = mix(g, C('d9b9ba'), i); return mix(g, W, i * sm(.5, .7, f) * sm(2.15, 1.85, P[:, 1]))
        solid(n, ear, earc, 420, .03, (s * .38, 1.86, .24), 'Head')
    def body(P):
        q = mir(P); d = uni(.16, ell(q, (0, .74, -.2), (.4, .38, .6)), ell(q, (0, .88, .2), (.42, .42, .36)), ell(q, (.2, .62, -.52), (.26, .3, .3)))
        for a, b, r in (((.0, .9, .4), (.0, .56, .62), .17), ((.18, .92, .38), (.24, .62, .56), .16), ((.32, .98, .28), (.46, .74, .36), .15)): d = su(d, cone(q, a, b, r, .012), .06)
        return d
    fc = lambda P, N: (lambda f: mix(mix(mix(G, W, np.maximum(sm(.12, .4, P[:, 2] + (f - .5) * .15) * sm(1.3, .95, P[:, 1]), sm(.62, .42, P[:, 1]) * .8)), C('98a3b6'), sm(.55, .85, f) * .4), K, sm(.93, 1.12, P[:, 1] + (f - .5) * .12) * sm(.05, -.3, P[:, 2]) * .5))(fur(P))
    solid('Body', body, fc, 1800)
    def leg(s, z, back):
        c = (s * (.25 if back else .22), .5, z)
        def f(P): q = P - A(c[0], 0, z); return uni(.08, cone(q, (0, .52, 0), (0, .14, .02), .17 if back else .155, .12), ell(q, (0, .1, .08), (.16, .11, .21)))
        def col(P, N): x, z_ = P[:, 0] - c[0], P[:, 2] - z; g = mix(W, C('98a3b6'), sm(.6, .9, fur(P)) * .35); return mix(g, C('5b6478'), np.maximum(disc(np.abs(x), P[:, 1], .055, .09, .012, .07, .5), 0) * (z_ > .15))
        return f, col, (c[0], .55, z)
    for n, s, z, b in (('LegFL', 1, .24, 0), ('LegFR', -1, .24, 0), ('LegBL', 1, -.56, 1), ('LegBR', -1, -.56, 1)): f, c, h = leg(s, z, b); solid(n, f, c, 420, .03, h, 'Body')
    def tail(P): d = curve(P, ((0, .84, -.66), (0, .95, -1.0), (0, 1.3, -1.24), (0, 1.72, -1.1), (0, 1.95, -.86)), (.1, .2, .25, .17, .012)); return su(su(d, cone(P, (0, 1.3, -1.3), (0, 1.5, -1.6), .15, .012), .06), cone(P, (0, 1.6, -1.15), (0, 1.86, -1.34), .12, .012), .06)
    solid('Tail', tail, lambda P, N: (lambda f: mix(mix(G, W, sm(1.15, .9, P[:, 1]) * .7), K, sm(1.36, 1.44, P[:, 1] + np.sin(P[:, 0] * 25 + P[:, 2] * 19) * .06 + (f - .5) * .1)))(fur(P)), 900, .035, (0, .84, -.62), 'Body')
    face(H, [(.265, 1.52, .125, .15), (-.265, 1.52, .125, .15)], NK, 'Head', EB, eye('49b8f5', '12529c')); build(out, who)
elif who == 'rabbit':
    B, B2, W, Y = C('2f3f86'), C('5a6cb8'), C('f3f5fb'), C('ffe89a'); NK = (0, .92, .22)
    def head(P): q = mir(P); return uni(.14, ell(q, (0, 1.24, .42), (.56, .5, .5)), ell(q, (.24, 1.08, .56), (.3, .25, .28)), ell(q, (.07, 1.06, .84), (.13, .1, .1)))
    def headc(P, N):
        x, y, z = P.T; g = mix(B, B2, sm(.5, .85, fur(P, 24, 6)) * .35); fr = F(N); g = mix(g, C('4a5cb0'), disc(np.abs(x), y, .1, 1.05, .2, .12, .6) * fr * .8)
        m = disc(x, y, 0, 1.56, .115, .115, .1) * (1 - disc(x, y, .055, 1.59, .095, .095, .1)); g = mix(g, C('ffd76a'), disc(x, y, -.01, 1.55, .2, .2, .9) * fr * .3); g = mix(g, Y, m * fr)
        for c in ((.42, .98, .06), (.5, 1.09, .03)): g = mix(g, Y, star(np.abs(x), y, *c, 4, .3) * fr)
        g = mix(g, C('8fa0dc'), disc(x, y, 0, 1.135, .05, .03, .3) * (z > .7)); return mix(g, C('131b45'), np.maximum(line(x, y, ((0, 1.1), (0, 1.06)), .01), np.maximum(line(x, y, ((0, 1.06), (.06, 1.025), (.13, 1.05)), .012), line(x, y, ((0, 1.06), (-.06, 1.025), (-.13, 1.05)), .012))) * (z > .7))
    H = solid('Head', head, headc, 2200, .035, NK, 'Body', 1.35)
    ERS = {'EarL': (((.2, 1.62, .34), (.28, 2.0, .28), (.4, 2.4, .2), (.5, 2.72, .12)), (.1, .17, .17, .03)), 'EarR': (((-.2, 1.62, .34), (-.3, 1.98, .3), (-.5, 2.2, .3), (-.78, 2.12, .36), (-.98, 1.86, .42)), (.1, .16, .17, .16, .03))}
    for n, (p, r) in ERS.items():
        def ear(P, p=p, r=r):
            c = (0, 1.7, .32); s = (1, 1, .42); q = flat(P, c, s); pp = [tuple(flat(A(*k)[None], c, s)[0]) for k in p]; d = curve(q, pp, r) * .6; p2 = [tuple(flat((A(*k) + A(0, 0, .085))[None], c, s)[0]) for k in p[1:]]; return ss(d, curve(q, p2, [max(.01, k * .62) for k in r[1:]]) * .6, .02)
        def earc(P, N, p=p, r=r): L = spline(p, 40); d = np.array([np.linalg.norm(P - k, axis=1) for k in L]); u = d.argmin(0) / (len(L) - 1); i = sm(.35, .7, N[:, 2]) * sm(.12, .4, u) * sm(1, .8, u) * sm(.13, .1, np.min([np.linalg.norm(P[:, :2] - k[:2], axis=1) for k in L], axis=0)); return mix(mix(B, C('b9c1d6'), sm(.72, .95, u) * .9), C('9fd6f2'), i)
        solid(n, ear, earc, 560, .03, p[0], 'Head')
    def body(P): q = mir(P); return uni(.16, ell(q, (0, .62, -.1), (.38, .36, .56)), ell(q, (0, .66, .2), (.33, .33, .3)), ell(q, (.18, .56, -.46), (.28, .33, .34)))
    def bodyc(P, N):
        x, y, z = P.T; g = mix(B, B2, sm(.5, .85, fur(P, 24, 6)) * .35); g = mix(g, C('5a6cb8'), sm(.3, .45, z) * sm(.85, .6, y) * .5); s = sm(.25, .5, np.abs(N[:, 0]))
        for a, b, r, n, k in ((-.4, .68, .1, 5, .45), (-.16, .78, .085, 4, .25), (-.62, .52, .06, 5, .45), (.04, .6, .05, 4, .25), (-.28, .5, .035, 4, .3), (-.62, .8, .045, 4, .25), (-.02, .84, .03, 4, .3), (.16, .72, .03, 4, .3)): g = mix(g, Y, star(z, y, a, b, r, n, k) * s)
        for a, b, r, n, k in ((.1, -.3, .07, 5, .45), (-.12, -.12, .05, 4, .25), (-.1, -.5, .05, 4, .25)): g = mix(g, Y, star(x, z, a, b, r, n, k) * sm(.75, .9, N[:, 1]))
        return g
    solid('Body', body, bodyc, 1500, .035, den=1.2)
    for s, a in ((1, 'L'), (-1, 'R')):
        ff = lambda P, s=s: (lambda q: uni(.06, cone(q, (0, .42, 0), (0, .12, .06), .13, .1), ell(q, (0, .085, .12), (.115, .09, .18))))(P - A(s * .19, 0, .24)); bf = lambda P, s=s: (lambda q: uni(.08, ell(q, (0, .34, .02), (.17, .28, .27)), ell(q, (0, .09, .2), (.13, .095, .32))))(P - A(s * .27, 0, -.5))
        pc = lambda x0, zt: lambda P, N: mix(mix(B, B2, sm(.5, .85, fur(P, 24, 6)) * .35), C('18214f'), disc(np.abs(P[:, 0] - x0), P[:, 1], .04, .08, .01, .06, .5) * (P[:, 2] > zt))
        solid('LegF' + a, ff, pc(s * .19, .44), 380, .03, (s * .19, .48, .22), 'Body'); solid('LegB' + a, bf, pc(s * .27, -.06), 460, .03, (s * .27, .46, -.5), 'Body')
    def tail(P): return ell(P, (0, .82, -.8), (.21, .21, .2)) + (noise(P, (9, 9, 9)) - .5) * .05
    solid('Tail', tail, lambda P, N: mix(W, C('c3cbe2'), sm(.45, .8, noise(P, (9, 9, 9))) * .7), 420, .03, (0, .78, -.66), 'Body')
    def bow(P):
        q = rot(P, (0, .93, .16), 'X', 18); r = np.hypot(np.hypot(q[:, 0] / .37, (q[:, 2] - .16) / .35) * .36 - .36, (q[:, 1] - .93)) - .035; m = mir(P)
        l = ss(ell(m, (.17, 1.17, -.24), (.17, .1, .07)), ell(m, (.19, 1.17, -.24), (.09, .045, .12)), .02); return uni(.03, r, ell(P, (0, 1.14, -.22), (.07, .065, .07)), l, curve(flat(m, (0, 1, -.3), (1, 1, 1)), ((.02, 1.12, -.24), (.13, 1.0, -.4), (.2, .97, -.58)), (.03, .04, .045)))
    solid('Ribbon', bow, lambda P, N: mix(W, C('b4bdd6'), sm(.5, .8, noise(P, (18, 6, 18))) * .5), 900, .022, NK, 'Body')
    face(H, [(.25, 1.28, .125, .145), (-.25, 1.28, .125, .145)], NK, 'Head', EB, eye('f2b93a', '7a4a08'), wide=.12); build(out, who)
elif who == 'bee':
    Y, Y2, K, W = C('ffd033'), C('f0a21c'), C('3a2618'), C('f7efe0'); NK = (0, 1.3, .1)
    def head(P): q = mir(P); return su(ell(q, (0, 1.55, .36), (.6, .55, .52)), ell(q, (.26, 1.42, .46), (.34, .3, .34)), .12)
    def headc(P, N):
        x, y, z = P.T; f = fur(P, 24, 6); g = mix(Y, Y2, sm(.5, .85, f) * .4); g = mix(g, C('ffe57a'), disc(x, y, 0, 1.7, .4, .3, .9) * .5); fr = F(N); g = mix(g, C('ff8a5c'), disc(np.abs(x), y, .4, 1.4, .11, .07, .7) * fr * .75);
        return mix(g, C('5a2c10'), line(x, y, ((-.11, 1.42), (0, 1.365), (.11, 1.42)), .017) * fr)
    H = solid('Head', head, headc, 2000, .035, NK, 'Body', 1.35)
    AX = A(0, -.42, -1); AX = AX / np.linalg.norm(AX)
    def body(P): q = rot(P, (0, 1.1, -.42), 'X', -24); return uni(.07, ell(q, (0, 1.1, -.45), (.52, .5, .68)), cone(q, (0, 1.1, -1.08), (0, 1.12, -1.36), .1, .012))
    def bodyc(P, N): t = (P - A(0, 1.1, -.42)) @ AX; f = fur(P, 24, 6); t = t + (f - .5) * .06; k = sm(-.06, .06, np.sin((t + .1) * 2 * np.pi / .42) * .16); g = mix(mix(Y, Y2, sm(.5, .85, f) * .5), mix(K, C('5d4128'), sm(.55, .85, f) * .5), k); return mix(g, K, sm(.6, .66, t))
    solid('Body', body, bodyc, 1500)
    def col(P):
        q = rot(P, (0, 1.24, .02), 'X', -20); a = np.arctan2(q[:, 0], q[:, 1] - 1.24); r = np.hypot(q[:, 0], q[:, 1] - 1.24); w = .045 * np.sin(a * 11) * np.sin(a * 5 + 1) ; return np.hypot(r - .4 - w, (q[:, 2] - .04) * .85) - .17 + (noise(P, (10, 10, 10)) - .5) * .07
    solid('Collar', col, lambda P, N: mix(W, C('cdb996'), sm(.45, .8, noise(P, (10, 10, 10)) * .5 + fur(P, 26, 6) * .5) * .8), 1500, .032, NK, 'Body')
    def ant(P): q = mir(P); return np.minimum(curve(q, ((.2, 1.98, .36), (.26, 2.25, .44), (.4, 2.42, .6)), (.028, .024, .022)), ell(q, (.42, 2.45, .63), (.085, .085, .085)))
    solid('Antenna', ant, lambda P, N: mix(K, C('8a6038'), sm(.2, .9, N[:, 1])), 620, .02, (0, 2.0, .36), 'Head', ao=False)
    def crown(P):
        c = A(0, 2.06, .2); q = rot(P, tuple(c), 'X', -10) - c; a = np.arctan2(q[:, 0], q[:, 2]); r = np.hypot(q[:, 0], q[:, 2]); h = .1 + .12 * np.abs(((a / (2 * np.pi) * 6) % 1) * 2 - 1); d = np.maximum(np.abs(r - .2 - q[:, 1] * .12) - .024, np.maximum(-q[:, 1] - .07, q[:, 1] - h))
        for i in range(6): t = i * math.pi / 3; d = np.minimum(d, ell(q, (.235 * math.sin(t), .24, .235 * math.cos(t)), (.036, .036, .036)))
        return np.minimum(d, np.hypot(r - .2, q[:, 1] + .05) - .036)
    solid('Crown', crown, lambda P, N: mix(C('f6b52a'), C('fff0a0'), sm(.3, .9, N[:, 1] * .6 + N[:, 2] * .5)), 1200, .018, (0, 2.0, .2), 'Head', ao=False)
    for s, a in ((1, 'L'), (-1, 'R')):
        def wingp(s, h, L, w, up, bk):
            R = lambda t: L * (1 / math.sqrt((math.cos(t) ** 2) + (math.sin(t) * L / w * .5) ** 2) if True else 0) * .5
            v, f = [], []; n, m = 28, 6
            for sd_ in (1, -1):
                k = len(v)
                for i in range(n):
                    t = 2 * math.pi * i / n
                    for j in range(m + 1): q = j / m; x = L * .5 + q * L * .5 * math.cos(t); y = q * w * math.sin(t) * (.55 + .45 * min(1, x / L * 1.5)); d = A(s * math.cos(up) * math.cos(bk), math.sin(up), -math.cos(up) * math.sin(bk)); e = A(-s * math.sin(up) * math.cos(bk), math.cos(up), math.sin(up) * math.sin(bk)); nn = np.cross(d, e); v.append(tuple(A(*h) + d * x + e * y + nn * (sd_ * .012 * (1 - q) + .06 * (x / L) ** 2 * s)))
                for i in range(n):
                    for j in range(m): q = (k + i * (m + 1) + j, k + i * (m + 1) + j + 1, k + (i + 1) % n * (m + 1) + j + 1, k + (i + 1) % n * (m + 1) + j); f.append(q if sd_ * s > 0 else q[::-1])
            return v, f, A(*h), L, w, d, e
        def wc(h, L, w, d, e):
            def g_(P, N):
                q = P - h; x, y = q @ d / L, q @ e / w; g = mix(C('ffe3a8'), C('ffb968'), sm(.9, .1, x)); r = np.hypot((x - .5) * 2, y / (.55 + .45 * np.minimum(1, x * 1.5))); m = sm(.88, .95, r)
                for a0 in (-.55, -.2, .15, .5): m = np.maximum(m, 1 - sm(.018, .035, np.abs(y - a0 * np.sin(np.clip(x, 0, 1) * 2.4) * 1.1)))
                for x0 in (.45, .68, .86): m = np.maximum(m, (1 - sm(.012, .022, np.abs(x - x0 - .05 * np.sin(y * 9)))) * .8)
                return mix(g, C('a8642a'), m * .8)
            return g_
        for nm, L, w, up, bk, h in (('Wing', 1.25, .34, .8, .75, (s * .16, 1.5, -.18)), ('Wing2', .85, .25, .28, .85, (s * .18, 1.42, -.24))): v, f, hh, LL, ww, d, e = wingp(s, h, L, w, up, bk); mesh(nm + a, v, f, wc(hh, LL, ww, d, e), h, 'Body')
        ar = lambda P, s=s: (lambda q: su(curve(q, ((.36, 1.1, .12), (.46, .98, .36), (.32, .92, .6)), (.085, .075, .06)), ell(q, (.28, .92, .64), (.095, .08, .09)), .04))(P * A(s, 1, 1)); solid('Arm' + a, ar, lambda P, N: mix(K, C('6d4c30'), sm(.2, .9, N[:, 1]) * .7), 420, .028, (s * .36, 1.1, .12), 'Body')
        lg = lambda P, s=s: (lambda q: su(curve(q, ((.2, .72, -.35), (.26, .52, -.3), (.24, .36, -.38)), (.08, .07, .055)), ell(q, (.24, .33, -.32), (.075, .06, .11)), .03))(P * A(s, 1, 1)); solid('Leg' + a, lg, lambda P, N: mix(K, C('6d4c30'), sm(.2, .9, N[:, 1]) * .7), 340, .028, (s * .2, .72, -.35), 'Body')
    hon = lambda P: su(ell(P, (0, .82, .74), (.29, .29, .26)), cone(P, (0, .98, .74), (0, 1.27, .74), .2, .015), .12)
    def honc(P, N): x, y = P[:, 0], P[:, 1]; g = mix(C('d97a08'), C('ffc22e'), sm(-.2, .9, N[:, 2])); g = mix(g, C('ffe27a'), disc(x, y, .06, .74, .14, .1, .8) * F(N)); g = mix(g, C('fffbe6'), np.maximum(disc(x, y, -.13, .95, .035, .09, .3), disc(x, y, -.17, .8, .02, .03, .3)) * F(N)); return g
    solid('Honey', hon, honc, 700, .03, (0, 1.0, .5), 'Body', 1.2)
    face(H, [(.25, 1.6, .115, .15), (-.25, 1.6, .115, .15)], NK, 'Head', EB, eye('6b3f1c', '1c0f08'), wide=.12); build(out, who, 'ffc22e')
elif who == 'dragon':
    B, B2, CR, GO, CW = C('2f9fa8'), C('1c6f80'), C('f7e6bd'), C('d9a23a'), C('f2dfb4'); NK = (0, 1.18, .02)
    def scale(P, f=8.0):   # うろこ（まるい 線）
        u, v = np.arctan2(P[:, 0], P[:, 2] + .001) * 5.5, P[:, 1] * f; r = np.floor(v); u = u + (r % 2) * .5; a = (u % 1) - .5; b = v - r; return (1 - sm(.03, .09, np.abs(np.hypot(a, b * .7) - .45))) * sm(.45, .65, noise(P, (3.2, 3.2, 3.2)))
    def head(P): q = mir(P); return uni(.09, ell(q, (0, 1.69, .16), (.54, .48, .47)), ell(q, (0, 1.4, .46), (.41, .2, .32)), ell(q, (.3, 1.45, .3), (.26, .2, .27)), ell(q, (.11, 1.51, .7), (.09, .06, .07)))
    def headc(P, N):
        x, y, z = P.T; g = mix(B, B2, scale(P) * .45); g = mix(g, C('62c7c4'), sm(.6, .85, noise(P, (4, 4, 4))) * .35); mo = 1.385 + .5 * np.abs(x) ** 1.6; jaw = sm(mo + .008, mo - .008, y) * sm(.1, .2, z); g = mix(g, CR, jaw); fr = sm(-.1, .1, N[:, 2])
        g = mix(g, C('123c47'), (1 - sm(.012, .024, np.abs(y - mo))) * (z > .3) * sm(.46, .4, np.abs(x))); g = mix(g, C('124652'), disc(np.abs(x), y, .1, 1.525, .03, .02, .3) * (z > .7)); g = mix(g, C('ff9a70'), disc(np.abs(x), y, .43, 1.55, .08, .042, .6) * fr * .45); return mix(g, C('124652'), line(np.abs(x), y, ((.2, 1.955), (.27, 1.975), (.34, 1.95)), .013) * F(N) * .45)
    H = solid('Head', head, headc, 2300, .035, NK, 'Body', 1.35)
    def horn(P):
        q = mir(P); d = curve(q, ((.27, 2.02, .08), (.37, 2.22, -.02), (.42, 2.42, -.02), (.4, 2.58, .1)), (.12, .095, .06, .008))
        for a, b, r in (((0, 2.1, .3), (0, 2.27, .33), .065), ((0, 2.12, .1), (0, 2.35, .04), .08), ((0, 2.06, -.1), (0, 2.26, -.22), .075), ((0, 1.92, -.25), (0, 2.06, -.42), .07), ((0, 1.7, -.32), (0, 1.8, -.5), .06)): d = np.minimum(d, cone(q, a, b, r, .01))
        return d
    gold = lambda P, N: mix(mix(GO, C('8a5a18'), sm(.55, .8, np.sin(P[:, 1] * 62 + np.abs(P[:, 0]) * 20) * .5 + .5) * .55), C('ffe9a0'), sm(.4, .95, N[:, 1] * .5 + N[:, 2] * .6) * .7)
    solid('Horns', horn, gold, 900, .025, NK, 'Head')
    def bat(s, h, up, bk, L, a0, a1, tips):   # とがった 先を つなぐ まく
        d = A(s * math.cos(bk) * math.cos(up), math.sin(up), -math.sin(bk) * math.cos(up)); e = A(-s * math.cos(bk) * math.sin(up), math.cos(up), math.sin(bk) * math.sin(up)); nn = np.cross(d, e)
        def R(a): t = (a - a0) / (a1 - a0) * tips; k = t - math.floor(t); i = min(tips, math.floor(t)); ln = 1 - .13 * (t); return L * ln * (1 - .17 * math.sin(math.pi * k))
        def pl(x, y, th): r = math.hypot(x, y); return tuple(A(*h) + d * x + e * y + nn * (th + s * .16 * L * (r / L) ** 2))
        def cl(P, N):
            q = P - A(*h); x, y = q @ d, q @ e; r = np.hypot(x, y); a = np.arctan2(y, x); t = (a - a0) / (a1 - a0) * tips; k = np.abs(t - np.round(t)); b = 1 - sm(.024, .036, k / tips * abs(a1 - a0) * r); g = mix(CW, C('cfa874'), sm(.2, 1, r / L) * .35 + (1 - sm(.01, .02, np.abs(k - .25) / tips * abs(a1 - a0) * r)) * .25); return mix(g, B, np.maximum(b, sm(.1, .04, r)))
        return fan(h, R, a0, a1, pl, tips * 9, 6), cl
    def wing(s, h, bk=.42, K=1.22):   # コウモリの つばさ：うで → 手首（ツメ）→ 3本の 指。あいだに まく（イラストの 形）
        d, nn = A(s * math.cos(bk), 0, -math.sin(bk)), A(s * math.sin(bk), 0, math.cos(bk)); W = A(.46, .33); q2 = lambda a, c, b, t: a * (1 - t) ** 2 + 2 * c * t * (1 - t) + b * t * t
        tips = [A(1.06, .02), A(.80, -.16), A(.46, -.29)]; bow = [A(.86, .30), A(.72, .10), A(.50, .02)]; T = np.linspace(0, 1, 10); root = A(.06, -.24)
        fing = [np.array([q2(W, b, t, k) for k in T]) for t, b in zip(tips, bow)]; arm = np.array([q2(A(0, 0), A(.2, .30), W, k) for k in T]); side = np.array([q2(W, A(.22, .1), root, k) for k in T])
        pl = lambda x, y, th: tuple(A(*h) + K * (d * x + A(0, 1, 0) * y + nn * (th - .10 * (x / .9) ** 2 + .05 * math.sin(min(1, max(0, x)) * 3)))); v, f = [], []; M = 8; cv = [*fing, side]
        for u in (1, -1):
            for n in range(4):
                g0, g1 = (cv[n], cv[n + 1]) if n < 3 else (side, arm[::-1]); k = len(v)
                for i in range(10):
                    for m in range(M + 1):
                        r, w = i / 9, m / M; p = g0[i] * (1 - w) + g1[i] * w; p = p + (W - p) * (.20 if n < 3 else 0) * math.sin(math.pi * w) * r ** 2; v.append(pl(p[0], p[1], u * .008))
                for i in range(9):
                    for m in range(M): q = (k + i * (M + 1) + m, k + (i + 1) * (M + 1) + m, k + (i + 1) * (M + 1) + m + 1, k + i * (M + 1) + m + 1); f.append(q if u * s > 0 else q[::-1])
        def tube(L, r0, r1, bend=0):
            k = len(v); n = len(L); z = [math.cos(j * math.pi / 3) for j in range(6)]; y = [math.sin(j * math.pi / 3) for j in range(6)]
            for i, p in enumerate(L):
                t = L[min(n - 1, i + 1)] - L[max(0, i - 1)]; t = t / np.linalg.norm(t); r = r0 + (r1 - r0) * i / (n - 1)
                for j in range(6): v.append(pl(p[0] - t[1] * y[j] * r, p[1] + t[0] * y[j] * r, z[j] * r))
            for i in range(n - 1):
                for j in range(6): q = (k + i * 6 + j, k + i * 6 + (j + 1) % 6, k + i * 6 + 6 + (j + 1) % 6, k + i * 6 + 6 + j); f.append(q if s < 0 else q[::-1])
        tube(arm, .062, .046); claw = np.array([q2(W + A(-.02, -.02), W + A(.0, .1), W + A(.07, .19), k) for k in np.linspace(0, 1, 7)]); tube(claw, .05, .004)
        for g in fing: tube(g[::2], .036, .008)
        def cl(P, N):
            q = (P - A(*h)) / K; x, y = q @ d, q[:, 1]; X = np.stack([x, y], 1); far = lambda L: np.min([np.linalg.norm(X - p, axis=1) for p in L], axis=0); fine = lambda L: np.array([L[int(i)] * (1 - i % 1) + L[min(len(L) - 1, int(i) + 1)] * (i % 1) for i in np.linspace(0, len(L) - 1, 60)])
            rr = np.linalg.norm(X - W, axis=1); b = np.maximum(1 - sm(.056, .066, far(fine(arm))), np.max([1 - sm(.040 - .026 * np.clip(rr / .65, 0, 1), .050 - .028 * np.clip(rr / .65, 0, 1), far(fine(g))) for g in fing], axis=0)); g = mix(CW, C('d9b27c'), sm(.15, .6, rr) * .45); g = mix(g, C('c79c64'), (1 - sm(.006, .014, far(fine(side)))) * .5); g = mix(g, B, b)
            return mix(g, GO, (y > W[1] + .045) * (1 - sm(.05, .06, far(fine(claw)))))
        return v, f, cl
    for s, a in ((1, 'L'), (-1, 'R')):
        h = (s * .2, 1.0, -.26); v, f, cl = wing(s, h); mesh('Wing' + a, v, f, cl, h, 'Body', 1.1); h = (s * .47, 1.7, .08); (v, f), cl = bat(s, h, 0, .5, .46, .85, -.6, 3)
        if s < 0: f = [q[::-1] for q in f]
        mesh('EarFin' + a, v, f, cl, h, 'Head', 1.1)
        am = lambda P, s=s: (lambda q: uni(.05, curve(q, ((.32, 1.0, .02), (.5, .8, .06), (.44, .62, .26)), (.13, .11, .085)), ell(q, (.42, .6, .3), (.1, .085, .1))))(P * A(s, 1, 1)); solid('Arm' + a, am, lambda P, N, s=s: mix(B, B2, scale(P, 10) * .4), 420, .03, (s * .32, 1.0, .02), 'Body')
        def lg(P, s=s):
            q = P * A(s, 1, 1); return uni(.08, ell(q, (.3, .36, 0), (.21, .28, .24)), ell(q, (.31, .1, .1), (.17, .11, .25)))
        def cw(P, s=s): q = P * A(s, 1, 1); return np.min([cone(q, (.31 + i * .1, .08, .3), (.31 + i * .115, .05, .44), .05, .01) for i in (-1, 0, 1)], axis=0)
        solid('Leg' + a, lambda P, s=s, lg=lg, cw=cw: np.minimum(lg(P), cw(P)), lambda P, N, cw=cw: np.where((cw(P) < .012)[:, None], GO, mix(B, B2, scale(P, 9) * .4)), 700, .028, (s * .28, .45, 0), 'Body')
    def body(P): q = mir(P); return uni(.14, ell(q, (0, .72, .02), (.43, .46, .38)), ell(q, (0, 1.05, .0), (.31, .32, .27)))
    def bodyc(P, N): x, y, z = P.T; w = .3 - .1 * sm(.7, 1.2, y); g = mix(B, B2, scale(P, 9) * .4); m = sm(w + .02, w - .02, np.abs(x)) * sm(0, .1, z); g = mix(g, CR, m); return mix(g, C('b98f52'), m * np.max([1 - sm(.008, .02, np.abs(y - k + .25 * x * x)) for k in (.42, .56, .7, .84, .98)], axis=0) * .7)
    solid('Body', body, bodyc, 1100, den=1.1)
    def tail(P):
        L = ((0, .45, -.28), (0, .28, -.65), (0, .3, -1.05), (0, .6, -1.35), (0, .98, -1.4)); d = curve(P, L, (.23, .18, .14, .09, .03))
        for q, u in ((spline(L, 6)[k], k) for k in (4, 8, 12, 16)): d = np.minimum(d, cone(P, tuple(q + A(0, .08, 0)), tuple(q + A(0, .3 - u * .006, -.1)), .06, .01))
        for dx, dy, dz in ((0, .24, .06), (.14, .12, 0), (-.14, .12, 0)): d = np.minimum(d, cone(P, (0, .94, -1.4), (dx, .94 + dy, -1.4 + dz), .05, .01))
        return d
    TL = np.array(spline(((0, .45, -.28), (0, .28, -.65), (0, .3, -1.05), (0, .6, -1.35), (0, .98, -1.4)), 6)); TR = np.array([q[0] for q in spline([(k, 0, 0) for k in (.23, .18, .14, .09, .03)], 6)])
    def tailc(P, N): d = np.array([np.linalg.norm(P - k, axis=1) - r for k, r in zip(TL, TR)]); o = d.min(0); g = mix(mix(B, B2, sm(.6, .8, np.sin(P[:, 2] * 34) * .5 + .5) * .3), CR, sm(-.35, -.7, N[:, 1]) * sm(.1, .2, -P[:, 2])); return np.where((o > .035)[:, None], GO, g)
    solid('Tail', tail, tailc, 1000, .03, (0, .45, -.25), 'Body')
    # むねの 宝石：金の わくに はめた 六角の 青い 石（あごから はなす。しずくに 見えない ように）
    GY, GZ = .80, .385; hexd = lambda P, w, h: (lambda x, y: np.maximum(x - w, (x * h * .42 + y * w - w * h) / math.hypot(h * .42, w)))(np.abs(P[:, 0]), np.abs(P[:, 1] - GY))
    solid('Bezel', lambda P: np.maximum(hexd(P, .125, .175), np.abs(P[:, 2] - GZ) - .035), lambda P, N: mix(GO, C('ffe9a0'), sm(.2, .9, N[:, 1])), 260, .012, NK, 'Body', 1.3, ao=False)
    def gem(P): e = hexd(P, .092, .138); return np.maximum(e, (P[:, 2] - GZ - .07) * .8 + np.maximum(e + .045, 0) * .75)
    def gemc(P, N):
        x, y = P[:, 0], P[:, 1] - GY; e = hexd(P, .092, .138); t = sm(-.043, -.047, e); a = np.arctan2(y, x); g = mix(C('1f6fd0'), C('5cc4ff'), (np.floor((a + 7) / (np.pi / 3)) % 2)); g = mix(g, C('0f4fa8'), sm(.0, -.1, y) * .45); g = mix(g, mix(C('49b4ff'), C('c9f3ff'), sm(-.06, .08, y + x * .6)), t); return mix(g, C('ffffff'), disc(x, y, -.03, .055, .016, .022, .3))
    solid('Crystal', lambda P: np.maximum(gem(P), GZ - .06 - P[:, 2]), gemc, 260, .010, NK, 'Body', 2.2, ao=False)
    face(H, [(.255, 1.73, .12, .145), (-.255, 1.73, .12, .145)], NK, 'Head', EB, eye('f4b52c', '8a4c08'), wide=.125, tilt=.25); build(out, who, '9fe8ff')
elif who == 'fire':
    O, R, Y, W = C('ff8a1e'), C('e2351a'), C('ffd23c'), C('fff3a0'); NK = (0, .9, 0)
    BD = lambda P: su(ell(P, (0, .98, 0), (.66, .7, .58)), ell(P, (0, 1.4, 0), (.46, .46, .42)), .2)
    def body(P): return su(BD(P), curve(P, ((0, .55, 0), (.05, .24, -.04), (.26, .06, -.06), (.48, .16, -.04)), (.36, .2, .1, .01)), .16)
    def bodyc(P, N):
        x, y, z = P.T; g = mix(O, C('f2621a'), sm(.15, -.6, N[:, 2]) * .8); g = mix(g, R, sm(.42, .12, y) * .8); g = mix(g, C('ffb347'), disc(x, y, -.16, 1.45, .3, .2, .9) * .7); fr = F(N); wv = .06 * np.sin(x * 16 + 1) + .05 * np.sin(x * 27)
        fl = lambda k: np.min([curve(np.stack([x, y, 0 * x], 1), [(a * k, .62 + (b - .62) * k, 0) for a, b in q], [w * k for w in rr], 8) for q, rr in ((((0, .7), (.03, .9), (-.05, 1.05), (.04, 1.17)), (.27, .18, .07, .005)), (((-.2, .66), (-.27, .84), (-.22, .95), (-.31, 1.08)), (.16, .1, .05, .005)), (((.2, .66), (.28, .82), (.22, .92), (.33, 1.04)), (.16, .1, .05, .005)))], axis=0)
        g = mix(g, Y, sm(.03, -.02, fl(1)) * fr); g = mix(g, C('ffe680'), sm(.04, -.04, fl(.72)) * fr); g = mix(g, W, disc(x, y, 0, .68, .16, .13, .7) * fr); g = mix(g, C('ff7a6a'), disc(np.abs(x), y, .37, 1.24, .08, .045, .3) * fr * .85)
        m = disc(x, y, 0, 1.235, .09, .085, .1) * sm(1.245, 1.232, y); g = mix(g, C('5a1410'), m * fr); g = mix(g, C('ff8a70'), m * disc(x, y, 0, 1.165, .05, .035, .3) * fr); g = mix(g, C('5a1410'), line(x, y, ((-.13, 1.265), (-.07, 1.232), (0, 1.248), (.07, 1.232), (.13, 1.265)), .012) * fr); return mix(g, C('fff6dc'), np.maximum(disc(x, y, -.38, 1.5, .04, .07, .3), disc(x, y, -.43, 1.38, .018, .025, .3)) * fr * .9)
    H = solid('Body', body, bodyc, 2300, .035, den=1.25, aok=.5)
    def hair(P):
        d = 9
        for p, r in ((((0, 1.62, -.05), (.05, 1.98, -.06), (-.06, 2.28, -.04), (.1, 2.62, 0), (.06, 2.86, .02)), (.36, .26, .16, .08, .008)), (((.26, 1.6, -.02), (.42, 1.86, -.02), (.4, 2.1, 0), (.56, 2.34, .02)), (.24, .15, .09, .008)), (((-.26, 1.58, -.02), (-.44, 1.8, -.02), (-.42, 2.04, .02), (-.6, 2.24, .02)), (.24, .16, .09, .008)), (((0, 1.55, -.3), (.06, 1.85, -.44), (-.02, 2.1, -.44), (.08, 2.36, -.56)), (.28, .19, .11, .008)), (((-.08, 1.72, .22), (-.2, 1.92, .26), (-.12, 2.1, .22), (-.22, 2.32, .2)), (.16, .13, .08, .008)), (((.16, 1.72, .2), (.26, 1.9, .24), (.18, 2.04, .22), (.28, 2.2, .2)), (.14, .11, .07, .008))): d = np.minimum(d, 9) if isinstance(d, int) else d; c = curve(P, p, r); d = c if isinstance(d, int) else su(d, c, .06)
        return ss(d, ell(P, (0, 1.3, .42), (.44, .42, .36)), .05)
    flc = lambda y0, y1: lambda P, N: (lambda t: mix(mix(mix(Y, O, sm(.05, .4, t)), R, sm(.45, .85, t)), W, sm(.12, -.1, t) * .5))((P[:, 1] - y0) / (y1 - y0) + (noise(P, (5, 2.2, 5)) - .5) * .55 - sm(.2, .9, N[:, 2]) * .12)
    solid('Flame', hair, flc(1.55, 2.6), 2200, .034, (0, 1.6, -.05), 'Body', aok=.22)
    for s, a in ((1, 'L'), (-1, 'R')):
        def am(P, s=s): q = P * A(s, 1, 1); return uni(.05, curve(q, ((.5, 1.08, .06), (.72, 1.1, .12), (.86, 1.3, .16)), (.15, .115, .085)), ell(q, (.88, 1.38, .18), (.12, .11, .1)), *[ell(q, (.88 + i * .075, 1.48 - abs(i) * .02, .2), (.045, .06, .05)) for i in (-1, 0, 1)])
        solid('Arm' + a, am, lambda P, N: mix(O, C('ffb347'), sm(.2, .9, N[:, 1]) * .6), 560, .028, (s * .5, 1.08, .06), 'Body', aok=.5)
        def hf(P, s=s): q = P * A(s, 1, 1); return su(curve(q, ((.9, 1.42, .06), (1.0, 1.62, .04), (.9, 1.8, .05), (.99, 2.02, .06)), (.15, .13, .07, .008)), curve(q, ((.84, 1.42, .06), (.76, 1.6, .05), (.78, 1.78, .05)), (.1, .06, .008)), .05)
        solid('HandFire' + a, hf, flc(1.4, 1.95), 460, .028, (s * .9, 1.42, .06), 'Arm' + a, aok=.2)
    face(H, [(.22, 1.37, .085, .115), (-.22, 1.37, .085, .115)], NK, 'Body', EB, eye('8a4a20', '2a0f08'), wide=.1, arc=.06); build(out, who, 'ffd23c')
elif who == 'fx':   # みんなで つかう ハート
    ht = lambda P: (lambda q: su(cone(q, (.2, .22, 0), (0, -.24, 0), .24, .09), cone(q * A(-1, 1, 1), (.2, .22, 0), (0, -.24, 0), .24, .09), .05) * .8)(flat(P, (0, 0, 0), (1, 1, .62)))
    solid('Heart', ht, lambda P, N: mix(mix(C('f0413a'), C('c9242c'), sm(-.05, -.5, P[:, 1])), C('ffe3d6'), disc(P[:, 0], P[:, 1], -.24, .3, .07, .1, .3) * sm(0, .3, N[:, 2])), 420, .035); build(out, who)
