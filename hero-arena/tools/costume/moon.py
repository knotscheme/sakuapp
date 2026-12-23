"""シーズンパスの 限定アバター「月影の忍」（シャドウ）。art の 設定画に あわせる。
moon … 変身中の 全身、g_moon … ふだんの 装備、moonfx … 刀・満月（2つに われる）。…g … 色ちがい「黒金」"""
from chars import *
from gear import mitt, cuff, boot, pad, belt, strap
from evo2 import sheet, T4

A = dict(nv=rgb('1a2440'), nv2=rgb('2e3c62'), dk=rgb('12151f'), dk2=rgb('262b3a'), wh=rgb('e9eef6'), wh2=rgb('9aa8c2'), rim=rgb('8d9ab4'), cl=rgb('eef1f7'), cl2=rgb('aab4c8'), ear=rgb('1c2747'), belt=rgb('c4ccda'), steel=rgb('dfeaf6'), saya=rgb('1c2747'), mn=rgb('d9ecfa'), mn2=rgb('8fb4d4'))
B = dict(nv=rgb('1d1d22'), nv2=rgb('33333a'), dk=rgb('0d0d10'), dk2=rgb('232329'), wh=rgb('26262c'), wh2=rgb('17171b'), rim=rgb('e2a42e'), cl=rgb('222228'), cl2=rgb('d99a28'), ear=rgb('e2a42e'), belt=rgb('d99a28'), steel=rgb('ffe39a'), saya=rgb('141417'), mn=rgb('ffe9ac'), mn2=rgb('d69a34'))
TR = lambda x, y, z, rx=0, ry=0, rz=0: Matrix.Translation((x, y, z)) @ Euler((math.radians(rx), math.radians(ry), math.radians(rz)), 'YXZ').to_matrix().to_4x4()


def armor(K, C, part, pts, M, th=.1):
    """白い 板 ＋ 銀（金）の ふち"""
    cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
    K.slab(part, [(cx + (x - cx) * 1.12, cy + (y - cy) * 1.12) for x, y in pts], th * .7, C['rim'], 'metal', M, bevel=.02)
    K.slab(part, pts, th * 1.5, lambda c, n: lerp(C['wh2'], C['wh'], n.y * .5 + .62), 'metal', M, bevel=.035)


def moonpts(r, k=.62, n=12):
    """三日月（口が 上）"""
    a0 = math.radians(20); out = [(-math.cos(a0 + (math.pi - 2 * a0) * -i / n - 0) * 0, 0) for i in range(0)]
    P = [(r * math.cos(t), r * math.sin(t)) for t in [math.radians(150 + 240 * i / n) for i in range(n + 1)]]
    a, b = P[0], P[-1]; c = (0, r * .34); R = math.hypot(a[0] - c[0], a[1] - c[1]); t0 = math.atan2(b[1] - c[1], b[0] - c[0]); t1 = math.atan2(a[1] - c[1], a[0] - c[0])
    if t1 > t0: t1 -= math.tau
    return P + [(c[0] + R * math.cos(t0 + (t1 - t0) * i / n), c[1] + R * math.sin(t0 + (t1 - t0) * i / n)) for i in range(1, n)]


def mask(K, C, s, o, z):
    """狐の 面。o … 中心の 高さ、z … 顔の まえ、s … 大きさ"""
    p = lambda x, y, d: (x * s, o + y * s, z + d * s); q = lambda *a: tuple(t * s for t in a); n0 = len(K.objs.get(HEAD, [])); keep = K.objs.get(HEAD, [])[:]; K.objs[HEAD] = []
    w = lambda c, n: lerp(C['wh2'], C['wh'], n.y * .5 + .7)
    K.ball(HEAD, p(0, .1, .2), q(.5, .46, .36), w, 'metal', u=22, v=14); K.ball(HEAD, p(0, -.16, .16), q(.4, .42, .36), w, 'metal', u=20, v=14)   # ひたい・ほほ
    K.ball(HEAD, p(0, -.3, -.02), q(.2, .24, .34), w, 'metal', rot=(-16, 0, 0)); K.ball(HEAD, p(0, -.16, -.1), q(.1, .22, .2), w, 'metal', rot=(-34, 0, 0)); K.ball(HEAD, p(0, -.5, .1), q(.2, .16, .24), w, 'metal')   # 鼻すじ・あご
    for x in (1, -1): K.ball(HEAD, p(x * .24, .14, -.08), q(.2, .07, .1), w, 'metal', rot=(0, 0, x * 24))   # まゆ
    K.fuse(HEAD, 1500, .026 * max(1, s), 2); face = K.objs[HEAD][0]; bv = K.surf(HEAD, 0)
    v = lambda *a, r=.03, c=C['ear']: K.vein(HEAD, [p(*t) for t in a], r * s, c, neon=False, bvh=bv, lift=.004, kind='suit')
    for x in (1, -1):
        # 目：切れ長の 形を 面の 上に はりつける（面の むきに あわせる）
        def almond(L, H, up):   # 目がしら（内）→ 目じり（外）が はね上がる
            n = 9; T = [i / n for i in range(n + 1)]; mid = lambda t: up * t * t
            return [(L * (t - .42), mid(t) + H * math.sin(math.pi * t) ** .8 * .62) for t in T] + [(L * (t - .42), mid(t) - H * math.sin(math.pi * t) ** .8 * .5) for t in T[::-1][1:-1]]
        E = [(almond(.52, .25, .17), .012, C['ear'], False), (almond(.36, .13, .1), .03, 1, True)]
        for pts, lift, col, ne in E:
            bm = bmesh.new(); vs = []
            for a, b in pts + [(0, .02)]:
                q0 = V(p(x * (.25 + a * .86), .02 + b, -1)); hit = bv.ray_cast(q0, V((0, 0, 1))); h = hit[0] or V(p(x * (.25 + a * .86), .02 + b, -.05)); vs.append(bm.verts.new((q0.x, q0.y, h.z - lift * s)))
            for i in range(len(pts)): bm.faces.new((vs[i], vs[(i + 1) % len(pts)], vs[-1]))
            r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:]); bmesh.ops.translate(bm, verts=[e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)], vec=(0, 0, .06 * s)); K.add(HEAD, bm, col, 'suit', flat=True, neon=ne)
        v((x * .47, -.1, 0), (x * .32, -.18, -.2), r=.03); v((x * .45, -.22, 0), (x * .28, -.29, -.2), r=.026)   # ほほの すじ
        # 耳
        M = TR(x * .33 * s, o + .46 * s, z + .2 * s, -8, x * -14, x * -13) @ Matrix.Diagonal((s, s, s, 1))
        K.slab(HEAD, [(-.19, -.12), (.19, -.12), (.15, .22), (.05, .78), (-.12, .26)], .15, w, 'metal', M, bevel=.045); K.slab(HEAD, [(-.1, -.04), (.1, -.04), (.08, .18), (.035, .56), (-.06, .2)], .19, C['ear'], 'suit', M, bevel=.02)
    K.ball(HEAD, p(0, -.27, -.36), q(.055, .04, .05), C['dk'], 'suit')
    M = TR(0, o + .3 * s, z - .13 * s, 18, 0, 0) @ Matrix.Diagonal((s, s, s, 1)); K.slab(HEAD, moonpts(.13), .07, C['rim'], 'metal', M, bevel=.012)
    K.objs[HEAD] = keep + K.objs[HEAD]


def shell(K, C, part, secs, arc, th=.09, rim=.045, seg=16, n=2.4, navy=False):
    """体に そって まがる 装甲：銀（金）の ふち ＋ 白い 板。secs … (y, rx, rz, cx, cz)"""
    q = [tuple(x) + (0, 0)[len(x) - 3:] if len(x) < 5 else tuple(x) for x in secs]; y0, y1 = q[0], q[-1]; d = 1 if y0[0] > y1[0] else -1
    ex = [(y0[0] + rim * d, *y0[1:])] + q[1:-1] + [(y1[0] - rim * d, *y1[1:])]; da = math.degrees(rim / max(.2, (y0[1] + y0[2]) / 2))
    K.loft(part, [(*x, n) for x in ex], C['rim'], 'metal', seg=seg, sub=2, arc=(arc[0] - da, arc[1] + da), th=th * .62)
    K.loft(part, [(*x, n) for x in q], (lambda c, nn: lerp(C['nv'], C['nv2'], nn.y * .45 + .5)) if navy else (lambda c, nn: lerp(C['wh2'], C['wh'], nn.y * .45 + .62)), 'metal', seg=seg, sub=2, arc=arc, th=th)


def halo(K, C, r, y, z):
    """せなかに うかぶ 大きな 光る 三日月（右あがりに かたむく）"""
    M = TR(0, y, z, 0, 0, 24); K.slab(CHEST, moonpts(r, n=26), .1, 1, 'metal', M, bevel=0, neon=True)
    P = moonpts(r * 1.07, n=26); K.tube(CHEST, [M @ V((a, b, .02)) for a, b in P[:27]], [.02] + [.05] * 25 + [.02], C['rim'], 'metal', seg=6)
    for a in (200, 235, 270, 305, 340):   # まわりの 小さな 飾り
        t = math.radians(a); K.slab(CHEST, [(0, .16), (.06, 0), (0, -.16), (-.06, 0)], .09, C['rim'], 'metal', M @ Matrix.Translation((math.cos(t) * r * 1.2, math.sin(t) * r * 1.2, 0)) @ Matrix.Rotation(t - math.pi / 2, 4, 'Z'), bevel=.015)


def ribbon(K, C, x0, y0, z0, ln, w, dy, ph, part=CHEST, side=0):
    """さきの やぶれた 長い 布"""
    rows = []; n = 20
    for i in range(n + 1):
        t = i / n; z = z0 + ln * t; yy = y0 + dy * t + .24 * math.sin(t * 6.2 + ph) * (.3 + t); x = x0 + side * t + .2 * math.sin(t * 4.6 + ph); h = w * (.62 + t * .75); row = []
        for j in range(7):
            u = j / 6 * 2 - 1; cut = max(0, t - .74) / .26; tooth = (.16, .5, .1, .62, .2, .42, .02)[j] * ln * .3 * cut; row.append(V((x + .1 * math.sin(u * 2.6 + t * 5), yy + u * h * .5 + .1 * t * u * u, z - tooth)))
        rows.append(row)
    f = lambda q, nn: lerp(C['cl'], C['cl2'], ((q.z - z0) / ln - .55) * 2.2 if C is B else (q.z - z0) / ln * .7 + .12 * math.sin(q.y * 14)); sheet(K, part, rows, f, 'cloth', .035)


def scarf(K, C, r, y, L, w):
    c = lambda q, n: lerp(C['cl2'], C['cl'], n.y * .55 + .7) if C is A else C['cl']
    for dy, dr, t, rx in ((-.02, 0, .15, 10), (-.17, .1, .15, 17), (.12, -.05, .11, 4), (-.3, .2, .1, 24)): K.ring(CHEST, (0, y + dy, -.03), r + dr, t, c, 'cloth', rot=(rx, 0, dy * 26), ry=.8, seg=26, rs=8)
    ribbon(K, C, .24, y, .42, L, w, 1.0, 0, side=.5); ribbon(K, C, -.22, y - .1, .42, L * .8, w * .86, .1, 2.0, side=-.4)


def saya(K, C, k, x, y, z):
    """左の こしの さや（刀の つかは moonfx の Hilt を のせる）"""
    M = Matrix.Translation((x, y, z)) @ SAYA.to_4x4() @ Matrix.Diagonal((k, k, k, 1)); p = lambda t: M @ V((bend(t), t, 0))
    K.tube(HIP, [p(t) for t in (.02, .5, 1, 1.5, 2, 2.42)], [.11 * k] * 5 + [.095 * k], C['saya'], 'metal', seg=10, flatz=.72)
    for t in (.06, 2.38): K.tube(HIP, [p(t - .09), p(t + .09)], .128 * k, C['rim'], 'metal', seg=10, flatz=.76)
    for t in (.42, .56): K.tube(HIP, [p(t - .05), p(t + .05)], .135 * k, C['nv2'] if C is A else C['rim'], 'cloth', seg=8, flatz=.8)


SAYA = Matrix(((0, 0, 1), (.8, -.6, 0), (.6, .8, 0)))   # 刃さき（+Y）→ うしろ 下、みね → 上
bend = lambda t: .13 * (max(0, t) / 2.5) ** 2 * 2.4   # そり（みねの ほうへ）


def katana(K, C):
    """刀（つばが 原点・さき = +Y・刃 = -X）"""
    n = 12; st = lambda c, nn: C['steel']; T = 2.5
    e = [(bend(T * i / n) - .1 * (1 if i < n else 0), T * i / n) for i in range(n)]; b = [(bend(T * i / n) + .07, T * i / n) for i in range(n - 1, -1, -1)]; tip = (bend(T) + .06, T + .16)
    K.slab('Blade', e + [tip] + b, .055, st, 'metal', T4(0, 0, 0), bevel=.012)
    e2 = [(x - .035, y) for x, y in e]; e3 = [(x + .035, y) for x, y in e][::-1]; K.slab('Edge', e2 + [(tip[0] - .02, tip[1] + .03)] + e3, .075, 1, 'metal', T4(0, 0, 0), bevel=0, neon=True)
    K.tube('Hilt', [(0, -.04, 0), (-.01, -.4, 0), (.0, -.82, 0)], [.085, .078, .085], C['nv'], 'cloth', seg=8, flatz=.72); K.tube('Hilt', [(0, -.8, 0), (.0, -.9, 0)], .1, C['rim'], 'metal', seg=8, flatz=.8)
    for i in range(6): K.box('Hilt', (0, -.16 - i * .115, 0), (.09, .09, .15), C['wh'] if C is A else C['rim'], 'cloth', rot=(0, 0, 45), bevel=.01, seg=1)
    K.tube('Hilt', [(0, -.045, 0), (0, .02, 0)], .2, C['rim'], 'metal', seg=16, flatz=.85)


def moonfx(K, C):
    """刀と、2つに われる 満月"""
    katana(K, C)
    # 満月（右上と 左下。クレーターの もよう）
    R = random.Random(5); cr = [(math.cos(a) * r, math.sin(a) * r, s) for a, r, s in [(R.random() * 6.28, R.random() ** .5 * .88, .07 + R.random() * .16) for _ in range(17)]]
    def mc(c, nn):
        d = 0
        for x, y, s in cr:
            q = math.hypot(c.x - x, c.y - y) / s; d = max(d, .75 if q < .72 else .15 if q < .9 else 0)
        return lerp(C['mn'], C['mn2'], d + .16 * math.sin(c.x * 5 + 1) * math.sin(c.y * 4 + 2) + .12)
    d = V((.62, .785, 0)).normalized(); nn = V((-d.y, d.x, 0))   # きれめの むき
    for part, s in (('MoonA', 1), ('MoonB', -1)):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=26, radius=1); bm.transform(Matrix.Diagonal((1, 1, .32, 1)))
        g = bm.verts[:] + bm.edges[:] + bm.faces[:]; r = bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0, 0, 0), plane_no=nn * -s, clear_outer=True); ed = [x for x in r['geom_cut'] if isinstance(x, bmesh.types.BMEdge)]; bmesh.ops.holes_fill(bm, edges=ed)
        K.add(part, bm, mc, 'skin')


def body(K, C):
    f = lambda c, n: lerp(C['dk'], C['dk2'], n.y * .4 + .4); nv = lambda c, n: lerp(C['nv'], C['nv2'], n.y * .4 + .35)
    return f, nv


def moon(K, C):
    f, nv = body(K, C)
    torso(K, f, 'suit', 1.0); hips(K, nv, 'cloth', 1.0); arm(K, f, 'suit', 1.0, 1.02); fist(K, C['dk'], 'suit', 1.1)
    # すそを しぼった はかま（ひだ）→ すねは 布まき
    K.loft(UL, [(-.8, .24, .26, .47, 0), (-.95, .42, .45, .48, 0), (-1.3, .45, .48, .52, 0), (-1.66, .52, .53, .56, 0), (-1.88, .53, .54, .56, 0), (-1.99, .42, .44, .53, 0), (-2.05, .26, .28, .5, 0)], nv, 'cloth', seg=20)
    for i in range(8): a = i * .785 + .3; K.tube(UL, [(.5 + math.cos(a) * .4, -1.1, math.sin(a) * .42), (.55 + math.cos(a) * .5, -1.6, math.sin(a) * .5), (.54 + math.cos(a) * .46, -1.95, math.sin(a) * .47)], [.02, .075, .05], nv, 'cloth', seg=5)
    K.fuse(UL, 900, .034)
    K.loft(LL, [(-1.72, .25, .25, .5, 0), (-1.9, .37, .39, .5, 0), (-2.1, .33, .35, .5, .02), (-2.5, .26, .28, .5, .03), (-2.84, .21, .23, .5, .02)], nv, 'cloth', seg=18); K.fuse(LL, 500, .035)
    for i in range(5): K.ring(LL, (.5, -2.24 - i * .125, .02), .315 - i * .02, .034, C['nv2'], 'cloth', rot=(6, 0, (-1) ** i * 8), seg=18, rs=5)
    shoe(K, C['nv'], 'cloth', 1.08, sole=C['dk']); shell(K, C, FOOT, [(-2.72, .24, .3, .5, -.14), (-2.84, .28, .44, .5, -.16)], (35, 145), .05, .025, 10)
    # 頭巾 と 狐の 面
    K.ball(HEAD, (0, 1.74, .1), (.52, .58, .52), nv, 'cloth', u=20, v=14); K.loft(HEAD, [(.94, .32, .32), (1.3, .44, .42, 0, .08)], nv, 'cloth'); K.horn(HEAD, (0, 2.1, .3), (0, 2.12, .84), .24, C['nv'], 'cloth', bend=(0, .1, 0), n=5, seg=7); K.fuse(HEAD, 700, .04)
    mask(K, C, 1.1, 1.72, -.36); K.ring(HEAD, (0, 1.8, .1), .535, .045, C['cl'] if C is A else C['rim'], 'cloth', seg=24, ry=1.6)
    for s, l in ((.5, 1.2), (-.4, .95)): K.tube(HEAD, [(s * .1, 1.82, .62), (s * .6, 1.9, .95), (s * .7, 1.7, 1.2), (s * 1.0, 1.74, .75 + l)], [.07, .1, .1, .02], C['cl'], 'cloth', seg=5)
    halo(K, C, 1.95, .95, 1.0); scarf(K, C, .42, 1.0, 3.3, .62)
    # むね：中央に 光る 三日月、はらは 3だんの 板
    shell(K, C, CHEST, [(.88, .56, .5), (.66, .84, .62), (.4, .84, .68), (.16, .68, .62), (.02, .5, .55)], (30, 150), .09, .05, 22); shell(K, C, CHEST, [(.7, .98, .5), (.3, .95, .54), (-.2, .74, .46), (-.42, .66, .44)], (-34, 26), .06, .035, 10, navy=True); shell(K, C, CHEST, [(.7, .98, .5), (.3, .95, .54), (-.2, .74, .46), (-.42, .66, .44)], (154, 214), .06, .035, 10, navy=True)
    shell(K, C, CHEST, [(.92, .6, .5), (.6, .9, .62), (.2, .84, .62), (-.3, .6, .5)], (212, 328), .08, .045, 18)
    K.slab(CHEST, moonpts(.25, n=16), .08, 1, 'metal', TR(0, .46, -.81, 3, 0, 0), bevel=0, neon=True); K.ring(CHEST, (0, .46, -.77), .31, .03, C['rim'], 'metal', rot=(93, 0, 0), seg=26)
    b = K.surf(CHEST)
    for x in (1, -1): K.vein(CHEST, [(x * .36, .42, -.8), (x * .6, .56, -.6), (x * .82, .72, -.36)], .026, 1, bvh=b, lift=.012); K.vein(CHEST, [(x * .2, .16, -.8), (x * .36, .14, -.7), (x * .56, .3, -.5)], .02, 1, bvh=b, lift=.012)
    # かた：3まい がさね ＋ はねあがる 刃
    for i in range(3): shell(K, C, UA, [(1.16 - i * .27, .3 + i * .17, .34 + i * .15, 1.52, 0), (1.02 - i * .27, .5 + i * .06, .54 + i * .05, 1.54, 0), (.76 - i * .27, .58 + i * .025, .6 + i * .02, 1.58, 0)], (-92, 92), .085, .04, 16, navy=i == 1)
    K.slab(UA, [(-.3, 0), (.26, 0), (.5, .56), (.16, .3), (-.1, .24)], .09, lambda c, n: C['wh'], 'metal', TR(1.86, 1.02, .02, 0, 90, 0) @ Matrix.Rotation(math.radians(-28), 4, 'X'), bevel=.03); K.slab(UA, [(-.2, .08), (.2, .08), (.44, .5), (.14, .24)], .11, 1, 'metal', TR(1.86, 1.02, .02, 0, 90, 0) @ Matrix.Rotation(math.radians(-28), 4, 'X') @ Matrix.Scale(.72, 4), bevel=0, neon=True)
    # うで：こて ＋ 刃の ひれ
    for i in range(5): K.ring(LA, (1.5, .08 - i * .17, 0), .335 - i * .018, .036, C['nv2'], 'cloth', rot=(7, 0, (-1) ** i * 7), seg=18, rs=5)
    shell(K, C, LA, [(.1, .4, .42, 1.5, 0), (-.2, .4, .42, 1.5, 0), (-.68, .29, .31, 1.5, 0)], (-74, 74), .08, .04, 14); K.vein(LA, [(2.1, .02, 0), (2.1, -.3, 0), (2.0, -.62, 0)], .034, 1, lift=.02)
    for i in range(2): K.slab(LA, [(0, .16), (.34, .34), (.1, -.14)], .06, C['rim'], 'metal', TR(1.62, -.12 - i * .28, .36, 0, -70, 0), bevel=.015)
    shell(K, C, HAND, [(-.88, .3, .3, 1.5, 0), (-1.12, .33, .35, 1.5, 0)], (-60, 60), .06, .03, 10)
    # 帯・まえだれ・こしの 板・ひざ・すね
    K.loft(HIP, [(-.88, .7, .52, 0, 0, 2.6), (-.7, .72, .54, 0, 0, 2.6), (-.5, .66, .5, 0, 0, 2.6)], C['belt'], 'cloth', seg=26); K.ring(HIP, (0, -.7, 0), .69, .075, C['cl'] if C is A else C['rim'], 'cloth', rot=(0, 0, 4), ry=1.2, seg=26)
    K.ball(HIP, (0, -.7, -.62), (.17, .15, .1), C['rim'], 'metal')
    for s, z, yaw in ((1, -.6, 0), (-1, .56, 0)):
        rows = [[V(((u * (.2 + .1 * t)), -.8 - (1.05 - (.0, .2, .05, .26, .02)[j] * (t > .9)) * t, z - s * .16 * t - .04 * math.cos(u * 6))) for j, u in enumerate((-1, -.5, 0, .5, 1))] for t in [i / 8 for i in range(9)]]; sheet(K, HIP, rows, lambda q, n: lerp(C['nv2'], C['nv'], (-.8 - q.y) * 1.1), 'cloth', .05)
    K.slab(HIP, moonpts(.13), .05, C['rim'], 'metal', TR(0, -1.2, -.73, -8), bevel=.01)
    for i in range(3): shell(K, C, UL, [(-.9 - i * .23, .46 + i * .055, .5 + i * .05, .54, 0), (-1.16 - i * .23, .53 + i * .055, .55 + i * .05, .56, 0)], (-58, 48), .07, .035, 12, navy=i == 1)
    shell(K, C, LL, [(-1.74, .3, .34, .5, -.02), (-1.92, .42, .46, .5, -.02), (-2.1, .34, .38, .5, 0)], (38, 142), .1, .035, 12)
    shell(K, C, LL, [(-2.06, .35, .37, .5, .02), (-2.4, .31, .34, .5, .02), (-2.76, .25, .28, .5, .02)], (24, 156), .08, .04, 14); K.vein(LL, [(.5, -2.12, -.6), (.5, -2.4, -.6), (.5, -2.7, -.5)], .034, 1, lift=.02)
    saya(K, C, .84, -.86, -.66, -.36)


def g_moon(K, C):
    f, nv = body(K, C); sq = lambda *a: (a[0], a[1], a[1], 1.5, 0)
    mitt(K, C['dk2'], 'suit', .98); shell(K, C, HAND, [(-.76, .56, .58, 1.5, 0), (-1.2, .54, .58, 1.5, 0)], (-52, 52), .09, .045, 12, 5)
    cuff(K, -.84, .16, .57, .6, nv, 'cloth')
    for i in range(6): K.ring(LA, (1.5, .1 - i * .17, 0), .6, .05, C['nv2'], 'cloth', rot=(6, 0, (-1) ** i * 6), seg=24)
    shell(K, C, LA, [sq(.2, .66), sq(-.3, .64), sq(-.82, .6)], (-66, 66), .11, .05, 16, 5); K.vein(LA, [(2.5, .1, 0), (2.4, -.3, 0), (2.4, -.76, 0)], .055, 1, lift=.03)
    for i in range(2): K.slab(LA, [(0, .2), (.42, .46), (.12, -.18)], .09, C['rim'], 'metal', TR(1.8, -.06 - i * .36, .6, 0, -70, 0), bevel=.02)
    for i in range(3): shell(K, C, UA, [(1.3 - i * .3, .3 + i * .2, .36 + i * .18, 1.5, 0), (1.14 - i * .3, .58 + i * .06, .62 + i * .05, 1.52, 0), (.84 - i * .3, .68 + i * .03, .7 + i * .025, 1.55, 0)], (-96, 96), .1, .05, 18, 3, navy=i == 1)
    MM = TR(1.98, 1.14, .02, 0, 90, 0) @ Matrix.Rotation(math.radians(-30), 4, 'X') @ Matrix.Scale(1.3, 4)
    K.slab(UA, [(-.3, 0), (.26, 0), (.5, .56), (.16, .3), (-.1, .24)], .09, lambda c, n: C['wh'], 'metal', MM, bevel=.03); K.slab(UA, [(-.2, .08), (.2, .08), (.44, .5), (.14, .24)], .11, 1, 'metal', MM @ Matrix.Scale(.72, 4), bevel=0, neon=True)
    halo(K, C, 1.95, .8, 1.12); scarf(K, C, .6, 1.04, 3.3, .7)
    shell(K, C, CHEST, [(.86, .86, .56), (.6, .96, .62), (.25, .94, .64), (-.12, .74, .6)], (32, 148), .13, .055, 24, 4)
    for i in range(2): shell(K, C, CHEST, [(-.2 - i * .2, .98, .575), (-.38 - i * .2, .98, .565)], (40, 140), .09 + i * .015, .03, 14, 4, navy=True)
    shell(K, C, CHEST, [(.86, .9, .56), (.5, 1.02, .6), (-.3, .96, .56)], (214, 326), .1, .05, 20, 4)
    K.slab(CHEST, moonpts(.3, n=16), .1, 1, 'metal', TR(0, .36, -.8, 0, 0, 0), bevel=0, neon=True); K.ring(CHEST, (0, .36, -.75), .37, .04, C['rim'], 'metal', rot=(90, 0, 0), seg=26)
    b = K.surf(CHEST)
    for x in (1, -1): strap(K, x * .8, C['dk2'], .17); K.vein(CHEST, [(x * .42, .4, -.9), (x * .66, .52, -.8), (x * .86, .7, -.5)], .034, 1, bvh=b, lift=.015)
    # 狐の 面は ひたいに あげて、じぶんの 顔が 見える
    K.loft(HEAD, [(1.92, .64, .65, 0, 0, 2.4), (2.08, .63, .64, 0, 0, 2.4)], C['cl'] if C is A else C['rim'], 'cloth', seg=30, sub=1)
    tilt = TR(0, 2.4, -.46, 24, 0, 0); pre = K.objs.get(HEAD, [])[:]; npre = K.neon.get(HEAD, [])[:]; K.objs[HEAD] = []; K.neon[HEAD] = []
    mask(K, C, .98, 0, 0)
    for L in (K.objs[HEAD], K.neon[HEAD]):
        for o in L: o.data.transform(tilt)
    K.objs[HEAD] = pre + K.objs[HEAD]; K.neon[HEAD] = npre + K.neon[HEAD]
    for s, l in ((.4, 1.1), (-.35, .85)): K.tube(HEAD, [(s * .1, 1.98, .62), (s * .5, 2.02, .95), (s * .6, 1.86, 1.2), (s * .9, 1.92, .7 + l)], [.09, .12, .11, .02], C['cl'], 'cloth', seg=5)
    belt(K, C['belt'], C['rim'], 'cloth', .24)
    for s, z in ((1, -.62), (-1, .6)):
        rows = [[V(((u * (.3 + .1 * t)), -.8 - (.95 - (.0, .2, .05, .26, .02)[j] * (t > .9)) * t, z - s * .16 * t)) for j, u in enumerate((-1, -.5, 0, .5, 1))] for t in [i / 8 for i in range(9)]]; sheet(K, HIP, rows, lambda q, n: lerp(C['nv2'], C['nv'], (-.8 - q.y) * 1.1), 'cloth', .06)
    boot(K, nv, 'cloth', sole=C['dk'])
    for y in (-2.12, -2.32, -2.52, -2.7): K.ring(LL, (.5, y, 0), .575, .05, C['nv2'], 'cloth', rot=(5, 0, -6), seg=24)
    shell(K, C, LL, [(-1.98, .6, .64, .5, 0), (-2.4, .6, .62, .5, 0), (-2.76, .58, .6, .5, 0)], (30, 150), .11, .05, 16, 5); K.vein(LL, [(.5, -2.08, -.9), (.5, -2.4, -.9), (.5, -2.68, -.9)], .05, 1, lift=.03)
    saya(K, C, .95, -1.24, -.7, -.42)


def moongear(K, C):
    """パスの ごほうび：Swords = せなかの 交差した 双刀と 銀の 三日月の 輪、Fox = 頭の よこに かける 狐の 面"""
    def take(key):
        o, n = K.objs.pop(key, []), K.neon.pop(key, []); return o, n
    def put(dst, L, M):
        for box, src in ((K.objs, L[0]), (K.neon, L[1])):
            for o in src: o.data.transform(M); box.setdefault(dst, []).append(o)
    for sx in (1, -1):
        katana(K, C); M = TR(sx * .7, 1.0, .2 + sx * .07, 0, 0, sx * -36 + 180) @ Matrix.Scale(.82, 4)
        if sx < 0: M = M @ Matrix.Rotation(math.pi, 4, 'Y')
        for k in ('Blade', 'Edge', 'Hilt'): put('Swords', take(k), M)
    ring = TR(0, .1, -.02); K.slab('Swords', moonpts(1.2, n=28), .1, C['rim'], 'metal', ring, bevel=.02); K.slab('Swords', moonpts(1.05, n=28), .13, 1, 'metal', ring, bevel=0, neon=True)
    mask(K, C, .84, 0, 0); put('Fox', take(HEAD), TR(-.66, .2, -.12, 0, 66, 0) @ Matrix.Rotation(math.radians(12), 4, 'Z'))
    K.ring('Fox', (0, .16, 0), .655, .045, C['nv'], 'cloth', seg=30, rot=(0, 0, -8), ry=1.3)
    for dx in (.0, .16): K.tube('Fox', [(-.5 + dx, .1, .52), (-.62 + dx, -.2, .62), (-.6 + dx, -.52, .6)], [.05, .035, .06], C['nv'], 'cloth', seg=6)


g_ = lambda fn, C: (lambda K: fn(K, C))
MOON = {'moongear': (g_(moongear, A), 'c6eeff'), 'moon': (g_(moon, A), 'a9e4ff'), 'g_moon': (g_(g_moon, A), 'a9e4ff'), 'moonfx': (g_(moonfx, A), 'c6eeff'), 'moong': (g_(moon, B), 'ffcf4a'), 'g_moong': (g_(g_moon, B), 'ffcf4a'), 'moongfx': (g_(moonfx, B), 'ffd766')}
