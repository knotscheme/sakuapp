"""ヒロイン 3人の 2着目：黄金の女王蜂（bee）・彩光の聖女（glass）・月夜の歌姫（diva）。設計図 ④⑤⑥ に あわせる。
tex/ … 貼る 絵（バラ窓・翼・羽 は もらった イラスト、ほかは tileart.py）。'pic:なまえ:しつかん' で 頂点の 色を UV として つかう"""
from girls3 import *
import girls, girls2, json, os
SH = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex', 'shape.json')))
AG, AG2, AU, AUD = rgb('cfd6e2'), rgb('8b95aa'), rgb('e6ab3a'), rgb('9a6a1c')
silver = lambda c, n: lerp(rgb('6f7a92'), rgb('dfe5ef'), n.y * .45 + .56 - n.z * .25)


# ---------------------------------------------------------------- どうぐ
def picshape(K, part, name, i, M, k, o, bend=0, th=.04, cuts=5, kind='flame'):
    """絵を りんかくで 切りぬいた 板。o … 原点に する 絵の 点(u, v)、k … 絵 1まいの 大きさ"""
    P = SH[name][i]; bm = bmesh.new(); bm.faces.new([bm.verts.new((u, v, 0)) for u, v in P]); xs = [p[0] for p in P]
    for j in range(1, cuts + 1): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(min(xs) + (max(xs) - min(xs)) * j / (cuts + 1), 0, 0), plane_no=(1, 0, 0))
    bmesh.ops.triangulate(bm, faces=bm.faces); col = lambda p, n: (p.x, p.y, 1); ob = K.add(part, bm, col, f'pic:{name}:{kind}'); q = ob.modifiers.new('s', 'SOLIDIFY'); q.thickness = th / k; q.offset = 0; K.apply(ob)
    for f in ob.data.polygons: f.use_smooth = True
    K.paint(ob, col); w = max(xs) - min(xs)
    for v in ob.data.vertices: t = (v.co.x - o[0]) / w; v.co = V(((v.co.x - o[0]) * k, (v.co.y - o[1]) * k, v.co.z * k + bend * 4 * (t * t - t)))
    ob.data.transform(M); return ob


def cloth(K, part, name, kind, A, L, rx, rz, y, uv, n=24, m=6, fl=.5, wave=0, wn=8, th=.045, cz=0, trim=None, w=.018, tk='gold', side=False, back=0):
    """体を まく 布や 板。A=(はじまり, おわり) 度（0 みぎ・90 まえ）、L(t) … 長さ、fl … すその ひろがり、uv(t, s) … 絵の 点。name=None なら uv は 色"""
    rows, col = [], {}; bm = bmesh.new(); R = []
    for i in range(m + 1):
        s = i / m; row = []
        for j in range(n + 1):
            t = j / n; a = D(A[0] + (A[1] - A[0]) * t); l = L(t); q = 1 + fl * (s ** .9) * l + wave * s * math.sin(t * math.tau * wn); row.append(bm.verts.new((math.cos(a) * rx * q, y - l * s, cz - math.sin(a) * rz * q + back * s * max(0, -math.sin(a))))); col[(i, j)] = uv(t, s)
        R.append(row)
    lay = bm.loops.layers.float_color.new('Col')
    for i in range(m):
        for j in range(n):
            if abs(A[1] - A[0]) >= 359 and False: pass
            f = bm.faces.new((R[i][j], R[i][j + 1], R[i + 1][j + 1], R[i + 1][j]))
            for lp, key in zip(f.loops, ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))): lp[lay] = (*col[key][:3], 1) if len(col[key]) > 2 else (col[key][0] + 8, col[key][1] + (8 if name == 'hex' else 0), 1, 1)
    E_ = [V(v.co) for v in R[-1]]; S0, S1 = [V(r[0].co) for r in R], [V(r[-1].co) for r in R]
    me = bpy.data.meshes.new('m'); bm.normal_update(); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(ob); q = ob.modifiers.new('s', 'SOLIDIFY'); q.thickness = th; q.offset = 0; K.apply(ob)
    for f in ob.data.polygons: f.use_smooth = True
    ob['kind'] = f'pic:{name}:{kind}' if name else kind; K.objs.setdefault(part, []).append(ob)
    if trim: K.tube(part, (S0 if side else []) + (E_ if side else E_) + (S1[::-1] if side else []), w, trim, tk, seg=5)
    return E_


def wrap(K, part, name, kind, secs, k, cx=0, seg=28, sub=3, off=(0, 0), arc=None, th=.03, vs=1):
    """loft に 絵を まきつける。k … 1スタッドに 何まい"""
    ob = K.loft(part, secs, (1, 1, 1), kind, seg=seg, sub=sub, arc=arc, th=th); ob['kind'] = f'pic:{name}:{kind}'; me = ob.data; a = me.color_attributes['Col']; r = sum(s[1] + s[2] for s in secs) / len(secs) / 2
    for f in me.polygons:
        A = [math.atan2(-(me.vertices[me.loops[l].vertex_index].co.z), me.vertices[me.loops[l].vertex_index].co.x - cx) for l in f.loop_indices]; base = A[0]
        for l, q in zip(f.loop_indices, A):
            q = q + math.tau if q - base < -math.pi else q - math.tau if q - base > math.pi else q; a.data[l].color = (q * r * k + off[0] + 8, me.vertices[me.loops[l].vertex_index].co.y * k * vs + off[1] + 8, 1, 1)   # 負の 数は 0 に なる ので ずらす
    return ob


def picslab(K, part, P, name, k, M, th=.05, kind='gloss', trim=None, w=.014, tk='gold', off=(.5, .5), bevel=.012):
    """絵を はった 板（ふち つき）"""
    ob = K.slab(part, P, th, (1, 1, 1), kind, None, bevel=bevel, seg=1); ob['kind'] = f'pic:{name}:{kind}'; a = ob.data.color_attributes['Col']
    for f in ob.data.polygons:
        for l in f.loop_indices: v = ob.data.vertices[ob.data.loops[l].vertex_index].co; a.data[l].color = (v.x * k + off[0] + 8, v.y * k + off[1] + 8, 1, 1)
    ob.data.transform(M)
    if trim: K.tube(part, [M @ V((*q, -th / 2)) for q in P + P[:1]], w, trim, tk, seg=5)
    return ob


def star(r, q=.45): return [(math.sin(math.pi * i / 5) * r * (1 if i % 2 == 0 else q), math.cos(math.pi * i / 5) * r * (1 if i % 2 == 0 else q)) for i in range(10)]
def moonP(r, w=.62, n=14, d=.42): return [(math.cos(a) * r, math.sin(a) * r) for a in [D(50 + 260 * i / n) for i in range(n + 1)]] + [(d * r * .98 + math.cos(a) * r * w * 1.05, math.sin(a) * r * w * 1.16) for a in [D(292 - 224 * i / n) for i in range(1, n)]]


def ribbon(K, part, P, w, col, th=.03, name=None, up=V((0, 0, 1)), kind='cloth', tip=1.0):
    """たれる りぼん。P … まんなかの 線"""
    Q = smooth(P, 4); n = len(Q) - 1; bm = bmesh.new(); R = []; X = []
    for i, p in enumerate(Q):
        d = (Q[min(n, i + 1)] - Q[max(0, i - 1)]).normalized(); s = d.cross(up).normalized(); t = i / n; r = w * (.55 + (tip - .55) * t); R.append([bm.verts.new(p - s * r), bm.verts.new(p + V(up) * r * .16), bm.verts.new(p + s * r)]); X.append(t)
    e = bm.verts.new(Q[-1] - (Q[-1] - Q[-2]).normalized() * w * .5); lay = bm.loops.layers.float_color.new('Col')
    for i in range(n):
        for j in (0, 1):
            f = bm.faces.new((R[i][j], R[i][j + 1], R[i + 1][j + 1], R[i + 1][j]))
            for lp, (t, u) in zip(f.loops, ((X[i], j / 2), (X[i], j / 2 + .5), (X[i + 1], j / 2 + .5), (X[i + 1], j / 2))): lp[lay] = (u, 1 - t, 1, 1) if name else (*col, 1)
    me = bpy.data.meshes.new('m'); bm.verts.remove(e); bm.normal_update(); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(ob); q = ob.modifiers.new('s', 'SOLIDIFY'); q.thickness = th; q.offset = 0; K.apply(ob)
    for f in ob.data.polygons: f.use_smooth = True
    ob['kind'] = f'pic:{name}:{kind}' if name else kind; K.objs.setdefault(part, []).append(ob)


def bow(K, part, M, s, col, knot):
    """ふっくらした 大きな りぼん：むすび目から ひろがって、口が くぼむ"""
    for x in (1, -1):
        P = [(.02, .1, .1), (.12, .15, .12), (.3, .27, .19), (.5, .35, .21), (.64, .35, .17), (.7, .29, .12), (.66, .22, .08), (.5, .14, .05)]; ob = K.loft(part, [(y * s, rx * s, rz * s) for y, rx, rz in P], (1, 1, 1), 'cloth', seg=20, sub=2)
        K.paint(ob, lambda c, n: tuple(v * (.78 + .22 * math.cos(math.atan2(c.z, c.x) * 5)) * (.62 + .38 * min(1, c.y / s / .42)) for v in col(c, V((0, .6, 0))))); ob.data.transform(M @ Matrix.Rotation(D(-90 * x + 9 * x), 4, 'Z'))
    q = M @ V((0, 0, -.04 * s)); K.ball(part, q, (.13 * s, .16 * s, .15 * s), knot, 'cloth', u=14, v=9)


def crown(K, y=2.36, r=.36, h=.3, cz=.0, G=AU, N=10):
    K.ring(HEAD, (0, y, cz), r, .034, G, 'gold', seg=30, rs=7); K.ring(HEAD, (0, y + .075, cz), r * 1.02, .018, G, 'gold', seg=30, rs=6)
    for i in range(N):
        q = math.tau * i / N - math.pi / 2; l = h * (1.5 if i == 0 else 1.0 if i % 2 == 0 else .68); u = V((math.cos(q), 0, math.sin(q))); b = V((0, y + .04, cz)) + u * r; t = b + u * .07 + V((0, l, 0)); K.horn(HEAD, b, t, .06, G, 'gold', n=3, seg=6); K.ball(HEAD, t, .03, G, 'gold', u=8, v=6)
        if i % 2 == 0: K.ball(HEAD, b + u * .03 + V((0, .02, 0)), (.034, .034, .034), rgb('ff9a1c'), 'crystal', u=8, v=6)


def feelers(K, k=1):
    """ハチの 触角：太く おれて、先が ふくらむ"""
    for s in (1, -1):
        Q = smooth([(s * .2 * k, 2.3, -.3), (s * .27 * k, 2.62, -.42), (s * .42 * k, 2.74, -.5), (s * .6 * k, 2.66, -.56), (s * .72 * k, 2.5, -.6)], 5); n = len(Q); K.tube(HEAD, Q, [.026 + .026 * max(0, (i / n - .62) / .38) for i in range(n)], rgb('18151a'), 'gloss', seg=8); K.ball(HEAD, Q[-1], .05, rgb('18151a'), 'gloss', u=10, v=7)


def stinger(K, part, c, s=1, tilt=38):
    """ハチの おしり：金と 黒の しま"""
    M = T4(*c, tilt - 90); Y, B = rgb('f0ae28'), rgb('1a171c')
    P = [(-.12, .1), (.0, .27), (.22, .42), (.5, .47), (.78, .4), (1.02, .25), (1.2, .08), (1.24, .02)]; O = K.loft(part, [(-y * s, r * s, r * s) for y, r in P], B, 'gloss', seg=26, sub=5)
    def f(p, n): y = -p.y / s; k = math.sin(y * math.tau / .345 + .5); return lerp(B, Y, max(0, min(1, k * 6 + .5)))
    K.paint(O, f); O.data.transform(M); a, b = M @ V((0, -1.16 * s, 0)), M @ V((0, -1.5 * s, 0)); K.horn(part, a, b, .07 * s, B, 'gloss', n=4, seg=8)


# ============================================================ 女王蜂
BKB, BK2, TG = rgb('1d1b20'), rgb('0f0e12'), rgb('3a2822')
BH0, BH1, BT = rgb('ffdc8e'), rgb('dfa24c'), rgb('1a1416')
def bplate(K, part, secs, k=.95, cx=0, trim=True, arc=None, off=(0, 0), w=.017, bot=True, top=True):
    wrap(K, part, 'hex', 'gloss', secs, k, cx, arc=arc, off=off)
    for ok, q in ((bot, secs[0]), (top, secs[-1])):
        if ok and trim: y, rx, rz, x0, z0 = (tuple(q) + (0, 0))[:5]; a0, a1 = arc or (0, 360); K.tube(part, [(x0 + math.cos(D(a)) * rx, y, z0 - math.sin(D(a)) * rz) for a in [a0 + (a1 - a0) * i / 32 for i in range(33)]], w, AU, 'gold', seg=6)


def b_head(K):
    face(K, 'bee'); h = hcol(K, BH0, BH1, BT, .72, .32); cap(K, h)
    backhair(K, h, -.06, 11, .25, a0=84, wave=.05, out=.12)
    bangs(K, h, [(-64, 1.46, 1.0, 2), (-46, 1.6, 1.2, 6), (-28, 1.68, 1.25, 12), (-11, 1.7, 1.1, 14), (4, 1.62, .9, 6), (18, 1.76, 1.1, -14), (33, 1.66, 1.25, -10), (49, 1.58, 1.2, -4), (64, 1.46, 1.0, 0)], .185)
    for s in (1, -1):
        strand(K, [E(s * 62, 72, 1.05), E(s * 76, 34, 1.12), (s * .65, 1.55, -.24), (s * .67, 1.15, -.32), (s * .6, .82, -.44), (s * .66, .5, -.46), (s * .58, .22, -.44), (s * .66, .0, -.36)], .16, h, HR, th=.5, m=5, tipk=2.6); strand(K, [E(s * 78, 66, 1.05), (s * .69, 1.7, -.02), (s * .74, 1.2, -.04), (s * .84, .8, .02), (s * .8, .45, .06), (s * .95, .12, .12)], .18, h, HR, th=.5, m=5, tipk=2.6)
    hairdone(K, 8500, .016, smooth=4); crown(K); feelers(K)


def bee(K):
    leg = lambda c, n: lerp(TG, rgb('5c4238'), max(0, -n.z) * .6 + n.y * .2) if c.y > -1.3 else BKB
    slim(K, leg, arms=BKB); b_head(K)
    for o in K.objs[CHEST][:1]: K.paint(o, lambda c, n: rgb('2a2022') if c.y > .5 else BKB)
    for o in K.objs[HIP][:1]: K.paint(o, lambda c, n: BKB if abs(c.x) < .3 + max(0, c.y + 1.0) else leg(c, n))
    # 胸当て（ハチの巣もよう）と コルセット
    bplate(K, CHEST, [(.05, .425, .32, 0, -.03), (.18, .455, .365, 0, -.05), (.34, .48, .395, 0, -.057), (.5, .49, .35, 0, -.035), (.62, .485, .3, 0, -.02)], 1.15, top=False); b = K.surf(CHEST)
    for x in (1, -1): K.vein(CHEST, [(x * .0, .42, -.6), (x * .1, .56, -.55), (x * .24, .66, -.5), (x * .38, .64, -.4), (x * .47, .56, -.1)], .02, AU, neon=False, kind='gold', bvh=b, lift=.012, taper=False, seg=6, sub=5); K.vein(CHEST, [(x * .02, .02, -.5), (x * .2, .14, -.55), (x * .4, .08, -.4), (x * .46, .06, -.1)], .02, AU, neon=False, kind='gold', bvh=b, lift=.01, taper=False, seg=6, sub=5)
    K.slab(CHEST, [(-.16, .12), (0, .05), (.16, .12), (.1, -.06), (0, -.17), (-.1, -.06)], .05, AU, 'gold', T4(0, .06, -.375, -6), bevel=.015); K.slab(CHEST, [(0, .07), (.055, 0), (0, -.09), (-.055, 0)], .07, rgb('ffa21e'), 'crystal', T4(0, .03, -.385, -6), bevel=.01)
    plate(K, CHEST, [(-.62, .335, .245, 0, 0), (-.36, .32, .238, 0, 0), (-.12, .35, .262, 0, -.015), (.02, .41, .3, 0, -.03)], BKB, None); b2 = K.surf(CHEST)
    for x in (1, -1): K.vein(CHEST, [(x * .16, -.02, -.5), (x * .2, -.2, -.5), (x * .15, -.42, -.5), (x * .22, -.6, -.5)], .011, AU, neon=False, kind='gold', bvh=b2, lift=.004, taper=False); K.vein(CHEST, [(x * .3, -.0, -.3), (x * .29, -.3, -.3), (x * .31, -.6, -.3)], .011, AU, neon=False, kind='gold', bvh=b2, lift=.004, taper=False)
    # くびもと：しろい ファー（前は あける）と 宝石
    girls2.furcollar(K, dict(fur=(rgb('fffaf2'), rgb('d9cfc4'))), .9, .36, .27, 1.25)
    K.slab(CHEST, [(0, .1), (.085, .02), (.05, -.08), (-.05, -.08), (-.085, .02)], .06, AU, 'gold', T4(0, .8, -.3, -14), bevel=.015); K.slab(CHEST, [(0, .055), (.04, 0), (0, -.05), (-.04, 0)], .08, rgb('ffa21e'), 'crystal', T4(0, .8, -.31, -14), bevel=.008)
    # 肩：六角もようの まるい 板 ＋ 2まい、上に 琥珀
    for i, (dx, y, r) in enumerate(((0, .8, .25), (.05, .63, .23), (.07, .49, .205))):
        M = (0, 0, -20 - i * 5); ob = K.ball(UA, (AX + dx, y, 0), (r, .16 if i == 0 else .12, r * 1.06), (1, 1, 1), 'gloss', rot=M, u=26, v=14); ob['kind'] = 'pic:hex:gloss'; K.paint(ob, lambda c, n: ((c.x + c.z * .3) * 1.3 + 8, (c.y + c.z * .6) * 1.3 + 8, 1)); K.ring(UA, (AX + dx, y - .035, 0), r * .985, .018, AU, 'gold', rot=M, seg=30, rs=6)
    K.ball(UA, (AX + .13, .9, 0), (.085, .06, .1), rgb('ff9c18'), 'crystal', rot=(0, 0, -35), u=14, v=10); K.ring(UA, (AX + .125, .885, 0), .1, .016, AU, 'gold', rot=(0, 0, -35), seg=20, rs=6)
    plate(K, UA, [(.06, .125, .135, AX, 0), (.22, .14, .15, AX, 0), (.36, .145, .155, AX, 0)], BKB, AU, .013)
    # うで：ひじ当て・こて
    K.slab(LA, [(0, .16), (.09, .04), (.06, -.12), (0, -.18), (-.06, -.12), (-.09, .04)], .1, BKB, 'gloss', T4(AX + .1, .02, .1, 0, 130), bevel=.03); K.tube(LA, [T4(AX + .135, .02, .13, 0, 130) @ V((*q, 0)) for q in ((0, .16), (.09, .04), (.06, -.12), (0, -.18), (-.06, -.12), (-.09, .04), (0, .16))], .013, AU, 'gold', seg=5)
    bplate(K, LA, [(-.74, .1, .11, AX, 0), (-.5, .12, .13, AX, 0), (-.26, .145, .155, AX, 0), (-.12, .15, .16, AX, 0)], 1.4, AX, w=.014); b = K.surf(LA)
    for z in (-.09, .09): K.vein(LA, [(AX + .2, -.12, z), (AX + .2, -.42, z * .2), (AX + .16, -.72, z)], .011, AU, neon=False, kind='gold', bvh=b, lift=.004, taper=False)
    # 腰：左右に ひろがる 六角の 板（前は あく）
    plate(K, HIP, [(-.74, .42, .305, 0, 0), (-.6, .365, .26, 0, 0)], BKB, AU, .016, seg=30)
    for a0, a1 in ((-66, 58), (122, 246)):
        up = lambda t, r=(a0 < 0): t if r else 1 - t   # 0 … うしろ、1 … まえ
        L = lambda t: .36 + .4 * (1 - abs(up(t) - .55) / .55) ** .7; g = lambda t, s: (t * 1.5, -s * L(t) * 1.2); cloth(K, HIP, 'hex', 'gloss', (a0, a1), L, .41, .3, -.67, g, n=16, m=5, fl=.95, th=.05, trim=AU, w=.02, side=True)
        cloth(K, HIP, 'hex', 'gloss', (a0 + 14, a1 - 14), lambda t: .3 + .1 * math.sin(t * math.pi), .435, .325, -.65, lambda t, s: (t * 1.3 + .3, -s * .4), n=14, m=3, fl=1.25, th=.045, trim=AU, w=.017, side=True)
    for x in (1, -1): K.slab(HIP, [(0, .12), (.1, .02), (.03, -.13), (-.09, -.03)], .07, AU, 'gold', T4(x * .3, -.66, -.23, 0, -38 * x) @ Matrix.Diagonal((x, 1, 1, 1)), bevel=.02)
    K.slab(HIP, [(-.13, .1), (.13, .1), (.1, -.08), (0, -.26), (-.1, -.08)], .05, BKB, 'gloss', T4(0, -.7, -.3, 8), bevel=.015); K.tube(HIP, [T4(0, -.7, -.33, 8) @ V((*q, 0)) for q in ((-.13, .1), (-.1, -.08), (0, -.26), (.1, -.08), (.13, .1))], .015, AU, 'gold', seg=5)
    stinger(K, HIP, (0, -.86, .26), .92, 34)
    # あし：もも までの 黒い ブーツ・六角の ひざ
    bplate(K, UL, [(-1.74, .16, .176, LX, 0), (-1.55, .194, .214, LX, 0), (-1.34, .236, .26, LX, 0)], 1.3, LX, top=False, bot=False); K.tube(UL, [(LX + math.cos(a) * .241, -1.32 + .09 * math.sin(a), -math.sin(a) * .265) for a in [math.tau * i / 28 for i in range(29)]], .013, AU, 'gold', seg=6)
    kn = [(-.1, .13), (0, .2), (.1, .13), (.12, -.05), (0, -.2), (-.12, -.05)]; K.slab(LL, kn, .1, BKB, 'gloss', T4(.5, -1.85, -.14, -4), bevel=.035); K.tube(LL, [T4(.5, -1.85, -.195, -4) @ V((*q, 0)) for q in kn + kn[:1]], .014, AU, 'gold', seg=5); K.slab(LL, [(-.07, .06), (.07, .06), (0, -.17)], .06, AU, 'gold', T4(.5, -2.05, -.185, -4), bevel=.015)
    plate(K, LL, [(-2.74, .11, .126, .5, .02), (-2.52, .135, .155, .5, .03), (-2.24, .176, .2, .5, .035), (-2.02, .172, .19, .5, .03)], BKB, None); b = K.surf(LL)
    for x in (1, -1): K.vein(LL, [(.5 + x * .08, -2.12, -.3), (.5 + x * .1, -2.4, -.3), (.5 + x * .04, -2.7, -.3)], .01, AU, neon=False, kind='gold', bvh=b, lift=.004, taper=False)
    for y, r in ((-2.72, .13), (-2.83, .15)): K.ring(LL, (.5, y, .01), r, .016, AU, 'gold', rot=(10, 0, 0), seg=22, rs=6)
    heel(K, BKB, AU)
    # 羽（はばたく）
    H = T4(.1, .5, .36, 0, -16, 8); picshape(K, WING, 'bwing', 0, H, 2.75, (.085, .55), .22); picshape(K, WING, 'bwing', 1, H @ T4(0, -.12, .05, 0, -4, 3), 2.35, (.095, .37), .16)


# ============================================================ 聖女
def frame(K, part, P, M, w=.014, G=AU, z=-.03): K.tube(part, [M @ V((*q, z)) for q in P + P[:1]], w, G, 'gold', seg=5)
def halo(K, c, r=.56, tilt=14):
    M = T4(*c, tilt); n = 44; bm = bmesh.new(); lay = bm.loops.layers.float_color.new('Col'); R = [[bm.verts.new(M @ V((math.cos(math.tau * i / n) * q, 0, math.sin(math.tau * i / n) * q))) for q in (r * .74, r)] for i in range(n)]
    for i in range(n):
        f = bm.faces.new((R[i][0], R[i][1], R[(i + 1) % n][1], R[(i + 1) % n][0]))
        for lp, q in zip(f.loops, ((i / n, 0), (i / n, 1), ((i + 1) / n, 1), ((i + 1) / n, 0))): lp[lay] = (*q, 1, 1)
    me = bpy.data.meshes.new('m'); bm.normal_update(); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(ob); q = ob.modifiers.new('s', 'SOLIDIFY'); q.thickness = .035; q.offset = 0; q.use_rim = False; K.apply(ob); ob['kind'] = 'pic:halo:flame'; K.objs.setdefault(HEAD, []).append(ob)
    for q in (r * .74, r): K.ring(HEAD, c, q, .026, AG, 'gloss', rot=(tilt, 0, 0), seg=36, rs=6)


def s_head(K):
    face(K, 'glass'); C = (rgb('2f9ad0'), rgb('2fb87a'))
    def h(c, n):
        a = lerp(rgb('aab4c6'), rgb('f7f9fe'), n.y * .35 + .74 + .14 * math.sin(c.x * 23 + c.z * 17)); t = max(0, min(1, (1.42 - c.y) / .3)); return lerp(a, lerp(*C, .5 + .5 * math.sin(math.atan2(c.x, c.z) * 5 + c.y * 6)), t * .92)
    cap(K, h); backhair(K, h, 1.0, 11, .27, a0=74, k=1.13, out=.1)
    bangs(K, h, [(-64, 1.4, 1.0, 0), (-46, 1.6, 1.2, 4), (-28, 1.7, 1.3, 8), (-10, 1.72, 1.1, 10), (4, 1.66, .8, 4), (18, 1.74, 1.1, -10), (33, 1.68, 1.25, -8), (49, 1.58, 1.2, -4), (64, 1.4, 1.0, 0)], .185)
    for s in (1, -1):
        strand(K, [E(s * 62, 70, 1.05), E(s * 74, 34, 1.12), (s * .65, 1.6, -.24), (s * .655, 1.3, -.28), (s * .6, 1.08, -.34), (s * .52, .98, -.36)], .17, h, HR, th=.5, tipk=2.4); strand(K, [E(s * 80, 66, 1.05), (s * .7, 1.68, -.02), (s * .74, 1.3, -.02), (s * .72, 1.06, .0), (s * .62, .94, -.02)], .19, h, HR, th=.5, tipk=2.4)
    hairdone(K, 7000, .015, smooth=5); halo(K, (0, 2.86, .06))


def glass(K):
    WH, NV = rgb('e9ecf4'), rgb('26345e'); wt = lambda c, n: lerp(rgb('b9c0d2'), rgb('f8f9ff'), n.y * .3 + .7 - n.z * .15); m = 'gloss'
    slim(K, wt, 'cloth', arms=NV, akind='cloth', hand=lambda c, n: silver(c, n)); s_head(K); K.paint(K.objs[CHEST][0], lambda c, n: NV)
    # 胸当て：なめらかな 銀。えりもとに 色ガラス
    K.loft('Bust', [(.04, .42, .315, 0, -.03), (.2, .462, .36, 0, -.04), (.36, .49, .385, 0, -.045), (.54, .505, .335, 0, -.03), (.74, .49, .26), (.87, .41, .22)], silver, m, seg=32)
    for x in (1, -1): K.ball('Bust', (x * .19, .34, -.235), (.215, .2, .17), silver, m, u=24, v=16)
    K.fuse('Bust', 2200, .022, 9); K.objs[CHEST].append(K.objs.pop('Bust')[0]); b = K.surf(CHEST)
    P = [(-.3, .8), (.3, .8), (.2, .62), (0, .5), (-.2, .62)]; o0 = len(K.objs[CHEST]); girls2.panel(K, CHEST, b, P, (1, 1, 1), 'gloss', lift=.004, th=.02, trim=AU, w=.014); ob = K.objs[CHEST][o0]; ob['kind'] = 'pic:panel:gloss'; K.paint(ob, lambda c, n: (c.x * 1.6 + 8.5, c.y * 1.6 + 8, 1))
    K.slab(CHEST, [(0, .13), (.07, 0), (0, -.13), (-.07, 0)], .06, rgb('e8422e'), 'crystal', T4(0, .42, -.42, -2), bevel=.01); frame(K, CHEST, [(0, .15), (.085, 0), (0, -.15), (-.085, 0)], T4(0, .42, -.42, -2), .013)
    plate(K, CHEST, [(-.62, .345, .255, 0, 0), (-.5, .335, .25, 0, 0), (-.34, .322, .24, 0, 0), (-.14, .352, .265, 0, -.015), (.06, .42, .31, 0, -.03)], silver, None); b2 = K.surf(CHEST)
    for x in (1, -1): K.vein(CHEST, [(x * .02, -.05, -.5), (x * .16, -.2, -.5), (x * .2, -.42, -.5), (x * .17, -.62, -.5)], .009, AG2, neon=False, kind=m, bvh=b2, lift=.004, taper=False); K.vein(CHEST, [(x * .0, .06, -.5), (x * .2, .13, -.5), (x * .4, .08, -.4), (x * .45, .06, 0)], .013, AG, neon=False, kind=m, bvh=b, lift=.006, taper=False)
    plate(K, CHEST, [(.86, .235, .2, 0, 0), (.98, .19, .175, 0, 0), (1.08, .175, .168, 0, 0)], silver, AU, .013, bot=False); K.slab(CHEST, [(0, .1), (.055, 0), (0, -.1), (-.055, 0)], .05, AU, 'gold', T4(0, .3, .33, 0, 180), bevel=.01)
    # 肩：銀の 3まい、いちばん 上に 色ガラス
    for i, (dx, y, r) in enumerate(((0, .82, .25), (.055, .66, .235), (.075, .52, .21))):
        M = (0, 0, -20 - i * 5); K.ball(UA, (AX + dx, y, 0), (r, .15 if i == 0 else .115, r * 1.06), silver, m, rot=M, u=26, v=14); K.ring(UA, (AX + dx, y - .035, 0), r * .985, .014, AG2, m, rot=M, seg=30, rs=6)
    dP = [(-.1, .09), (.1, .09), (.14, -.03), (0, -.17), (-.14, -.03)]
    for ry, nm in ((-90, 'warm'), (-20, 'cool'), (-160, 'cool')): Q = T4(AX, .86, 0, 0, ry) @ T4(0, 0, -.235 if ry == -90 else -.225, 38); picslab(K, UA, dP, nm, 2.6, Q, .035, trim=AU, w=.012)
    plate(K, UA, [(.04, .125, .135, AX, 0), (.2, .142, .152, AX, 0), (.36, .15, .16, AX, 0)], silver, AG2, .01)
    # こて
    plate(K, LA, [(-.76, .1, .11, AX, 0), (-.5, .122, .132, AX, 0), (-.28, .155, .165, AX, 0), (-.14, .175, .185, AX, 0)], silver, AU, .013); K.ball(LA, (AX, .03, .05), (.135, .13, .14), silver, m, u=18, v=12); picslab(K, LA, [(0, .13), (.06, 0), (0, -.15), (-.06, 0)], 'cool', 3, T4(AX + .15, -.36, 0, 0, -90) @ T4(0, 0, 0, -6), .03, trim=AU, w=.01)
    # 腰：左右の 板（色ガラス）
    plate(K, HIP, [(-.76, .435, .315, 0, 0), (-.6, .37, .265, 0, 0)], silver, AU, .014, seg=30)
    pleats(K, -.68, .38, .27, .46, NV, rgb('4a62a8'), 14, .4)
    # まえだれ
    T_ = [(-.17, .06), (.17, .06), (.2, -.5), (0, -.74), (-.2, -.5)]; M = T4(0, -.68, -.345, 15); K.slab(HIP, T_, .04, WH, 'cloth', M, bevel=.01); frame(K, HIP, T_, M, .015); picslab(K, HIP, [(0, -.12), (.15, -.3), (.15, -.47), (0, -.65), (-.15, -.47), (-.15, -.3)], 'panel', 2.4, M @ T4(0, 0, -.03), .02, trim=AU, w=.01); K.slab(HIP, [(0, .1), (.07, 0), (0, -.1), (-.07, 0)], .07, rgb('e8422e'), 'crystal', T4(0, -.7, -.36), bevel=.01); frame(K, HIP, [(0, .12), (.085, 0), (0, -.12), (-.085, 0)], T4(0, -.7, -.36), .014)
    for x in (1, -1):
        for (rx, ry, y, l) in ((62, 0, -.7, .4), (100, 0, -.7, .42)):
            q = D(rx); M = T4(math.sin(q) * .5 * x, y, -math.cos(q) * .4) @ Matrix.Rotation(-q * x, 4, 'Y') @ T4(0, 0, 0, 24); P = [(-.17, .08), (.17, .08), (.21, -l * .55), (0, -l), (-.21, -l * .55)]; K.slab(HIP, P, .055, silver, m, M, bevel=.015); frame(K, HIP, P, M, .013, AG2, -.03); picslab(K, HIP, [(-.13, .0), (.13, .0), (.15, -l * .5), (0, -l * .82), (-.15, -l * .5)], 'cool', 2.6, M @ T4(0, 0, -.03), .02, trim=AU, w=.009)
    # うしろへ ひろがる 長い 布（前は あく）。すそに 色ガラスの おび
    Lc = lambda t: 1.55 - .1 * math.sin(t * math.pi); A = (-228, 48); ink = lambda t, s: (*lerp(rgb('b4bbd0'), WH, .45 + .5 * math.sin(t * 34) * s * .6 + .3 * (1 - s)), 1)
    cloth(K, HIP, None, 'cloth', A, lambda t: Lc(t) * .8, .45, .345, -.68, ink, n=46, m=6, fl=.62, wave=.03, wn=7, th=.03); fx = .42 * (1 + .62 * .8 * 1.5)
    bm_ = cloth  # すその おび
    def band():
        n = 46; bm = bmesh.new(); lay = bm.loops.layers.float_color.new('Col'); R = []
        for j in range(n + 1):
            t = j / n; a = D(A[0] + (A[1] - A[0]) * t); row = []
            for s in (.79, 1.0): l = Lc(t) * s; q = 1 + .62 * ((s / .8) ** .9) * Lc(t) * .8 + .03 * s / .8 * math.sin(t * math.tau * 7); row.append(bm.verts.new((math.cos(a) * .452 * q, -.68 - l, -math.sin(a) * .347 * q)))
            R.append(row)
        for j in range(n):
            f = bm.faces.new((R[j][0], R[j + 1][0], R[j + 1][1], R[j][1]))
            for lp, q in zip(f.loops, ((j / n * 4, 1), ((j + 1) / n * 4, 1), ((j + 1) / n * 4, 0), (j / n * 4, 0))): lp[lay] = (*q, 1, 1)
        up_, dn = [V(r[0].co) for r in R], [V(r[1].co) for r in R]; me = bpy.data.meshes.new('m'); bm.normal_update(); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(ob); q = ob.modifiers.new('s', 'SOLIDIFY'); q.thickness = .035; q.offset = 0; K.apply(ob); [setattr(f, 'use_smooth', True) for f in ob.data.polygons]; ob['kind'] = 'pic:hem:cloth'; K.objs[HIP].append(ob); K.tube(HIP, dn, .016, AU, 'gold', seg=5)
        for e in (0, -1): pass
    band()
    for a in A: a_ = D(a); K.tube(HIP, [(math.cos(a_) * .45 * (1 + .62 * (s / .8) ** .9 * Lc(0) * .8), -.68 - Lc(0) * s, -math.sin(a_) * .345 * (1 + .62 * (s / .8) ** .9 * Lc(0) * .8)) for s in (.02, .2, .4, .6, .8, 1)], .02, AU, 'gold', seg=5)
    # あし：白い タイツ ＋ 銀の すね当て
    kn = [(-.13, .1), (-.05, .15), (0, .3), (.05, .15), (.13, .1), (.13, -.08), (0, -.2), (-.13, -.08)]; K.slab(LL, kn, .1, silver, m, T4(.5, -1.82, -.145, -5), bevel=.03); K.tube(LL, [T4(.5, -1.82, -.2, -5) @ V((*q, 0)) for q in kn + kn[:1]], .011, AG2, m, seg=5)
    plate(K, LL, [(-2.74, .11, .126, .5, .02), (-2.52, .138, .158, .5, .03), (-2.24, .18, .205, .5, .035), (-2.0, .18, .2, .5, .03)], silver, AG2, .012); K.tube(LL, [(.5, -2.04, -.185), (.5, -2.3, -.18), (.5, -2.7, -.115)], .016, silver, m, seg=6); K.ring(LL, (.5, -2.76, .015), .135, .025, AG, m, rot=(8, 0, 0), seg=22, rs=6); heel(K, silver, AG, tk=m)
    # 色ガラスの 翼（はばたく）
    picshape(K, WING, 'gwing', 0, T4(.12, .28, .36, 0, -20, 0), 2.75, (.1, .245), .26, th=.055, cuts=6)


# ============================================================ 歌姫
DN, DJ, DS, DB = rgb('27356e'), rgb('1a1a24'), rgb('d9e0ee'), rgb('5557b0')
def d_head(K):
    face(K, 'diva'); n0, n1, tip = rgb('3b4678'), rgb('1b2146'), rgb('dfe5f6'); h = hcol(K, n0, n1); cap(K, h); backhair(K, h, 1.12, 9, .26, k=1.08)
    bangs(K, h, [(-64, 1.42, 1.0, 0), (-46, 1.6, 1.2, 4), (-27, 1.68, 1.3, 9), (-9, 1.7, 1.15, 12), (6, 1.64, .8, 6), (20, 1.76, 1.1, -12), (34, 1.68, 1.3, -10), (49, 1.58, 1.2, -4), (64, 1.42, 1.0, 0)], .185)
    for s in (1, -1): strand(K, [E(s * 62, 70, 1.05), E(s * 74, 34, 1.1), (s * .635, 1.6, -.26), (s * .635, 1.3, -.3), (s * .59, 1.02, -.36), (s * .5, .84, -.4)], .14, h, HR, th=.45, tipk=2.4)
    hairdone(K, 6000, .0145, smooth=5)
    strand(K, [(0, 2.36, .0), (-.06, 2.62, .02), (.06, 2.82, .0), (.26, 2.78, -.04), (.3, 2.66, -.06)], .055, h, m=5)   # アホ毛
    g = hcol(K, n0, n1, tip, .95, -.15)
    for s in (1, -1):   # 長い ツインテール：高く むすんで、まっすぐ 下へ、先は 銀
        b = V((s * .52, 2.14, .14)); K.ring(HEAD, b + V((s * .05, .02, 0)), .12, .05, DN, 'gloss', rot=(0, 0, 62 * s), seg=18, rs=7); K.ring(HEAD, b + V((s * .085, .035, 0)), .105, .016, DS, 'gloss', rot=(0, 0, 62 * s), seg=18, rs=5)
        for dx, dz, w, L, cu in ((0, 0, .24, 0, .1), (.14, .06, .2, .12, .22), (-.1, .1, .2, .06, .02), (.06, -.12, .19, .22, .16), (.2, .0, .15, .4, .3), (-.12, -.05, .15, .34, -.06), (.02, .18, .17, .2, .12)):
            P = [b, (s * (.74 + dx * .5), 2.24, .16 + dz * .6), (s * (.95 + dx), 1.98, .2 + dz), (s * (1.02 + dx * 1.2), 1.45, .22 + dz * 1.2), (s * (1.02 + dx * 1.4), .85, .22 + dz * 1.3), (s * (1.08 + dx * 1.6), .3 + L * .5, .24 + dz * 1.3), (s * (1.0 + dx * 1.7 + cu * .4), -.15 + L * .7, .24 + dz * 1.4), (s * (1.12 + dx * 1.7 + cu), -.42 + L, .24 + dz * 1.4)]; strand(K, P, w * 1.08, g, HR, c=(s * 1.02, .9, .24), m=5, tipk=2.6, th=.6)
        hairdone(K, 3300, .022)
        for x, y, z, r in ((1.2, .42, -.06, .05), (1.02, .02, -.08, .04), (1.24, -.02, .0, .045), (1.0, .7, -.06, .035)): K.slab(HEAD, star(r), .02, (1, 1, 1), 'clean', T4(s * x, y, z, 0, s * -14, 12), bevel=0)
        # 銀の ヘッドホン
        K.tube(HEAD, [(s * .55, 1.62, .04), (s * .69, 1.62, .04)], [.21, .19], DS, 'gloss', seg=22); K.ring(HEAD, (s * .69, 1.62, .04), .17, .03, rgb('f4f7ff'), 'gloss', rot=(0, 0, 90), seg=22, rs=7); K.slab(HEAD, moonP(.1), .03, DN, 'gloss', T4(s * .715, 1.62, .04, 0, 90), bevel=.004)
    K.tube(HEAD, [(math.cos(D(t)) * .69, 1.74 + math.sin(D(t)) * .72, .04) for t in range(6, 175, 8)], .03, DS, 'gloss', seg=8, flatz=1.6)
    K.tube(HEAD, smooth([(-.66, 1.52, -.06), (-.63, 1.3, -.34), (-.42, 1.2, -.55)], 5), .018, DS, 'gloss', seg=6); K.ball(HEAD, (-.38, 1.195, -.575), (.055, .042, .048), rgb('2a2c3a'), 'gloss', u=10, v=7)
    M = T4(.45, 2.05, -.47, -14, -38, 20); K.slab(HEAD, moonP(.21), .06, rgb('eef2fb'), 'gloss', M, bevel=.012); K.slab(HEAD, star(.055), .05, AU, 'gold', M @ T4(.05, 0, 0), bevel=.005)


def toggles(K, part, b, ys, w=.17, r=.036, z=-.3):
    """星の ボタンと 銀の ひも"""
    for y in ys:
        q = girls2.rayz(b, 0, y)[0]; K.tube(part, [girls2.rayz(b, w * i / 4, y)[0] - V((0, 0, .02)) for i in range(-4, 5)], .012, DS, 'gloss', seg=5)
        for x in (1, -1): p = girls2.rayz(b, x * w, y)[0]; K.slab(part, star(r), .03, rgb('f0f4ff'), 'gloss', Matrix.Translation(p - V((0, 0, .03))) @ T4(0, 0, 0, 0, -x * 18), bevel=.004)


def diva(K):
    TI = lambda c, n: lerp(rgb('2a1f24'), rgb('4e3c40'), max(0, -n.z) * .7); m = 'gloss'; slim(K, DJ, 'cloth', arms=DJ, akind='cloth', hand=rgb('f2f4fb')); d_head(K)
    for p in (HIP, UL, LL):
        for o in K.objs[p]: K.paint(o, TI)
    # ジャケット（黒）と ベスト（紺）
    K.loft('Bust', [(-.62, .355, .265), (-.36, .335, .25), (-.12, .36, .272, 0, -.015), (.12, .42, .325, 0, -.035), (.34, .465, .36, 0, -.045), (.56, .48, .315, 0, -.02), (.74, .475, .245), (.87, .4, .205)], DN, 'cloth', seg=32)
    for x in (1, -1): K.ball('Bust', (x * .18, .33, -.21), (.2, .19, .16), DN, 'cloth', u=20, v=14)
    K.fuse('Bust', 2200, .022, 7); ob = K.objs.pop('Bust')[0]; K.objs[CHEST].append(ob)
    K.paint(ob, lambda c, n: DJ if c.z > -.03 or abs(c.x) > .2 + .12 * max(0, .3 - abs(c.y - .5)) * (c.y > .3) + (.0 if c.y > 0 else .04) else rgb('eef1fa') if c.y > .5 and abs(c.x) < (c.y - .5) * .62 else lerp(rgb('31438c'), DN, .5 + c.y * .4)); b = K.surf(CHEST)
    toggles(K, CHEST, b, (.12, -.1, -.32)); K.vein(CHEST, [(0, .46, -.6), (0, .0, -.5), (0, -.62, -.5)], .01, DS, neon=False, kind=m, bvh=b, lift=.004, taper=False)
    # えり：シャツ・ネクタイ・ラペル（銀の ふち）
    plate(K, CHEST, [(.88, .22, .195, 0, 0), (1.06, .18, .172, 0, 0)], rgb('f4f6ff'), None, kind='cloth')
    for x in (1, -1):
        ob = K.slab(CHEST, [(0, .02), (x * .15, .07), (x * .19, -.07), (x * .07, -.13)], .03, rgb('ffffff'), 'cloth', T4(x * .012, .93, -.245, -22), bevel=.008)
        P = [(x * .13, .84), (x * .3, .8), (x * .4, .6), (x * .31, .55), (x * .33, .47), (x * .04, .2)]; girls2.panel(K, CHEST, b, P, DN, 'cloth', lift=.01, th=.025, trim=DS, tk=m, w=.013); K.vein(CHEST, [(x * .12, .4, -.6), (x * .2, .52, -.6), (x * .19, .64, -.6), (x * .27, .72, -.6)], .008, DS, neon=False, kind=m, bvh=K.surf(CHEST), lift=.004)
        K.tube(CHEST, smooth([(x * .47, .74, -.16), (x * .42, .5, -.36), (x * .3, .4, -.44), (x * .24, .46, -.44)], 4), .012, DS, m, seg=5)
    K.slab(CHEST, [(-.06, .06), (.06, .06), (.09, -.2), (0, -.3), (-.09, -.2)], .045, rgb('3a50a4'), 'cloth', T4(0, .8, -.3, -14), bevel=.012); K.slab(CHEST, [(0, .055), (.05, 0), (0, -.055), (-.05, 0)], .06, DS, m, T4(0, .84, -.31, -14), bevel=.01)
    K.tube(CHEST, [(math.cos(a) * .362, -.6 - .05 * max(0, math.sin(a)), -math.sin(a) * .272) for a in [math.tau * i / 30 for i in range(31)]], .016, DS, m, seg=6)
    # 肩章：銀の 板と ふさ
    K.box(UA, (AX - .02, .92, 0), (.36, .07, .34), rgb('e6ebf6'), m, rot=(0, 0, -14), bevel=.03); K.ring(UA, (AX + .01, .9, 0), .2, .022, DS, m, rot=(0, 0, -14), seg=26, rs=6)
    for i in range(15): a = D(-112 + 224 * i / 14); p = V((AX + .02 + math.cos(a) * .2, .87 - math.cos(a) * .05, math.sin(a) * .2)); K.tube(UA, [p, p + V((math.cos(a) * .035, -.1, math.sin(a) * .035)), p + V((math.cos(a) * .035, -.21, math.sin(a) * .035))], [.026, .024, .018], rgb('cdd5e6'), m, seg=5)
    K.ball(UA, (AX, .8, 0), (.185, .16, .195), DJ, 'cloth', u=18, v=12)
    L = 'LeftUpperArm'; q = [(-x, y, z) for x, y, z in ((AX, .42, 0),)][0]; K.loft(L, [(.24, .165, .175, -AX, 0), (.48, .17, .18, -AX, 0)], DN, 'cloth', seg=22, sub=1)
    for y in (.245, .475): K.ring(L, (-AX, y, 0), .17, .014, DS, m, seg=22, rs=5, ry=1)
    K.slab(L, moonP(.075), .03, rgb('f0f4ff'), m, T4(-AX - .175, .36, 0, 0, 90), bevel=.004)
    # そで口：銀の ししゅう・白い 手袋
    plate(K, LA, [(-.78, .15, .16, AX, 0), (-.62, .155, .165, AX, 0), (-.5, .145, .155, AX, 0)], rgb('eef1fa'), DS, .014, kind='cloth'); b = K.surf(LA)
    for i in range(8): a = math.tau * i / 8; K.ball(LA, (AX + math.cos(a) * .158, -.64, math.sin(a) * .168), .018, DS, m, u=6, v=5)
    # スカート：星もよう ＋ うすむらさき青の フリル
    K.tube(HIP, [(math.cos(a) * .375, -.62, -math.sin(a) * .275) for a in [math.tau * i / 30 for i in range(31)]], .03, DJ, 'cloth', seg=6)
    cloth(K, HIP, None, 'cloth', (0, 360), lambda t: .74, .4, .3, -.62, lambda t, s: (*lerp(rgb('2c2f70'), DB, s * 1.3 - .35 + .25 * math.sin(t * math.tau * 26)), 1), n=104, m=5, fl=1.36, wave=.06, wn=26, th=.02)
    cloth(K, HIP, 'skirt', 'cloth', (0, 360), lambda t: .6, .385, .285, -.6, lambda t, s: (t * 3, 1 - s), n=88, m=6, fl=1.72, wave=.055, wn=11, th=.03, trim=DS, w=.013, tk=m)
    for x in (1, -1): K.tube(HIP, smooth([(x * .3, -.68, -.27), (x * .5, -.92, -.36), (x * .66, -.9, -.14), (x * .52, -.7, .1)], 5), .014, DS, m, seg=5)
    # 大きな 銀の りぼん：うしろと 左こし
    sl = lambda c, n: lerp(rgb('8f9cc0'), rgb('f2f5ff'), n.y * .4 + .6)
    bow(K, HIP, T4(0, -.6, .44, 0, 180), .92, sl, rgb('c8d0e6')); bow(K, HIP, T4(.32, -.66, -.36, 0, -34), .56, sl, rgb('c8d0e6'))
    for x in (1, -1): ribbon(K, HIP, [(x * .06, -.66, .5), (x * .34, -1.0, .72), (x * .62, -1.5, .74), (x * .84, -2.05, .66)], .2, DS, name='glit', kind='cloth', tip=1.15); 
    ribbon(K, HIP, [(.32, -.7, -.42), (.4, -.95, -.58), (.44, -1.2, -.66)], .09, DS, name='glit', tip=1.1); ribbon(K, HIP, [(.38, -.7, -.38), (.58, -.95, -.5), (.68, -1.15, -.52)], .08, DS, name='glit', tip=1.1)
    # ブーツ：おりかえし・三日月
    K.loft(LL, [(-2.86, .13, .15, .5, .02), (-2.6, .135, .155, .5, .025), (-2.42, .15, .172, .5, .03)], DN, m, seg=22); K.loft(LL, [(-2.55, .2, .22, .5, .03), (-2.46, .205, .225, .5, .03), (-2.34, .175, .195, .5, .03)], rgb('32428a'), m, seg=24); K.ring(LL, (.5, -2.545, .03), .205, .016, DS, m, seg=24, rs=6, ry=1); K.slab(LL, moonP(.1), .035, rgb('f0f4ff'), m, T4(.5, -2.62, -.2, 6) @ T4(0, 0, 0, 0, 0, 200), bevel=.006)
    heel(K, DN, DS, tk=m)


# ============================================================ ふだんの 装備
def g_bee(K):
    a = BKB; G = AU
    crown(K, 2.42, .42, .3, 0); feelers(K, 1.15)
    K.objs.setdefault(HEAD, [])
    for x in (1, -1):
        P = [(x * .04, .74), (x * .4, .9), (x * .95, .8), (x * .92, .3), (x * .5, .08), (x * .04, .18)]; picslab(K, CHEST, P, 'hex', .8, T4(0, 0, -.55), .16, trim=G, w=.03, bevel=.05); K.box(CHEST, (x * .72, 1.02, 0), (.46, .12, 1.24), a, 'gloss', bevel=.05)
        P = [(x * .02, .1), (x * .5, .0), (x * .84, .16), (x * .72, -.4), (x * .02, -.72)]; K.slab(CHEST, P, .12, a, 'gloss', T4(0, 0, -.54), bevel=.04); K.tube(CHEST, [(*q, -.61) for q in P[1:]], .024, G, 'gold', seg=5)
    K.gem(CHEST, (0, .34, -.62), (0, 0, -1), .26, .15, rgb('ffa21e'), 'crystal', n=6); K.ring(CHEST, (0, .34, -.64), .17, .035, G, 'gold', rot=(90, 0, 0), seg=6, rs=6); picslab(K, CHEST, [(-.94, .9), (.94, .9), (.6, -.3), (0, -.6), (-.6, -.3)], 'hex', .8, T4(0, 0, .55), .14, trim=None, bevel=.05)
    girls2.furcollar(K, dict(fur=(rgb('fffaf2'), rgb('d9cfc4'))), 1.06, .62, .5, 1.5)
    for i, (y0, y1, r) in enumerate(((.66, 1.16, .68), (.42, .82, .7))): wrap(K, UA, 'hex', 'gloss', [(y0, r, r, 1.55, 0, 3.4), ((y0 + y1) / 2, r * .98, r * .98, 1.54, 0, 3.2), (y1 - .1, r * .8, r * .8, 1.5, 0, 3), (y1, r * .4, r * .4, 1.46, 0, 3)], .8, 1.55); K.loft(UA, [(y0 - .04, r + .02, r + .02, 1.55, 0, 3.4), (y0 + .04, r + .02, r + .02, 1.55, 0, 3.4)], G, 'gold', seg=26, sub=1, bevel=.02)
    K.ball(UA, (1.78, 1.02, 0), (.2, .13, .22), rgb('ff9c18'), 'crystal', rot=(0, 0, -28), u=14, v=9)
    mitt(K, a, 'gloss', .98); wrap(K, LA, 'hex', 'gloss', [(-.78, .59, .59, 1.5, 0, 6), (-.4, .6, .6, 1.5, 0, 6), (.04, .62, .62, 1.5, 0, 6)], .8, 1.5); ringy(K, LA, (.02, -.76), .64, 1.5, G)
    for a0, a1 in ((-68, 60), (120, 248)):
        up = lambda t, r=(a0 < 0): t if r else 1 - t; L = lambda t: .34 + .42 * (1 - abs(up(t) - .55) / .55) ** .7; cloth(K, HIP, 'hex', 'gloss', (a0, a1), L, 1.08, .64, -.68, lambda t, s: (t * 2.2, -s * L(t)), n=16, m=4, fl=.42, th=.08, trim=G, w=.034, side=True)
    belt(K, a, G, 'gloss'); stinger(K, HIP, (0, -.84, .5), 1.12, 34)
    boot(K, a, 'gloss', sole=G); ringy(K, LL, (-2.08, -2.66), .605, .5, G); kn = [(-.26, .2), (0, .38), (.26, .2), (.26, -.14), (0, -.36), (-.26, -.14)]; picslab(K, LL, kn, 'hexa', .9, T4(.5, -2.26, -.6), .1, trim=G, w=.03, bevel=.03); K.box(FOOT, (.5, -2.78, -.7), (.9, .2, .36), G, 'gold', bevel=.09)
    H = T4(.3, .5, .72, 0, -16, 8); picshape(K, WING, 'bwing', 0, H, 2.6, (.085, .55), .22, th=.05); picshape(K, WING, 'bwing', 1, H @ T4(0, -.14, .05, 0, -4, 3), 2.2, (.095, .37), .16, th=.05)


def g_glass(K):
    G = AU; m = 'gloss'; halo(K, (0, 2.98, 0), .62)
    P = [(-.96, .84), (-.4, .96), (.4, .96), (.96, .84), (.92, .24), (.5, -.04), (0, .06), (-.5, -.04), (-.92, .24)]; K.slab(CHEST, P, .18, silver, m, T4(0, 0, -.56), bevel=.07); K.tube(CHEST, [(x, y, -.655) for x, y in P[4:] + P[:1]], .026, G, 'gold', seg=5); K.slab(CHEST, [(-.62, -.02), (0, .06), (.62, -.02), (.46, -.5), (0, -.8), (-.46, -.5)], .13, silver, m, T4(0, 0, -.55), bevel=.045)
    picslab(K, CHEST, [(-.6, .88), (.6, .88), (.42, .56), (0, .28), (-.42, .56)], 'panel', .85, T4(0, 0, -.655), .04, trim=G, w=.026); K.slab(CHEST, [(0, .17), (.1, 0), (0, -.17), (-.1, 0)], .1, rgb('e8422e'), 'crystal', T4(0, .2, -.66), bevel=.02); picslab(K, CHEST, [(0, -.12), (.16, -.34), (0, -.62), (-.16, -.34)], 'cool', 1.4, T4(0, 0, -.63), .04, trim=G, w=.02)
    K.slab(CHEST, [(-.94, .92), (.94, .92), (.7, -.3), (-.7, -.3)], .14, silver, m, T4(0, 0, .55), bevel=.05)
    for x in (1, -1): K.box(CHEST, (x * .72, 1.02, 0), (.46, .12, 1.24), silver, m, bevel=.05)
    for y0, y1, r in ((.64, 1.16, .68), (.4, .8, .7)): K.loft(UA, [(y0, r, r, 1.55, 0, 3.4), ((y0 + y1) / 2, r * .98, r * .98, 1.54, 0, 3.2), (y1 - .1, r * .8, r * .8, 1.5, 0, 3), (y1, r * .4, r * .4, 1.46, 0, 3)], silver, m, seg=26); K.loft(UA, [(y0 - .03, r + .02, r + .02, 1.55, 0, 3.4), (y0 + .03, r + .02, r + .02, 1.55, 0, 3.4)], G, 'gold', seg=26, sub=1, bevel=.02)
    dP = [(-.27, .22), (.27, .22), (.34, -.06), (0, -.34), (-.34, -.06)]
    for ry, nm in ((-90, 'warm'), (0, 'cool'), (180, 'cool')): picslab(K, UA, dP, nm, 1.1, T4(1.55, .9, 0, 0, ry) @ T4(0, 0, -.66, 12), .05, trim=G, w=.026)
    mitt(K, silver, m, .98); cuff(K, -.8, .04, .55, .58, silver, m, bevel=.05); ringy(K, LA, (.02, -.76), .63, 1.5, G); picslab(K, LA, [(0, .3), (.18, 0), (0, -.32), (-.18, 0)], 'cool', 1.4, T4(2.12, -.36, 0, 0, -90), .06, trim=G, w=.024)
    belt(K, silver, G, m); WH = rgb('e9ecf4'); A = (-226, 46); cloth(K, HIP, None, 'cloth', A, lambda t: 1.1, 1.06, .62, -.72, lambda t, s: (*lerp(rgb('b4bbd0'), WH, .5 + .4 * math.sin(t * 34) * s + .3 * (1 - s)), 1), n=40, m=4, fl=.3, wave=.02, wn=7, th=.05); cloth(K, HIP, 'hem', 'cloth', A, lambda t: .3, 1.06 * 1.33, .62 * 1.33, -1.8, lambda t, s: (t * 5, 1 - s), n=40, m=1, fl=.2, wave=.0, th=.06, trim=G, w=.03, side=True)
    T_ = [(-.3, .06), (.3, .06), (.34, -.6), (0, -.9), (-.34, -.6)]; M = T4(0, -.74, -.66, 8); K.slab(HIP, T_, .06, WH, 'cloth', M, bevel=.015); frame(K, HIP, T_, M, .026, G, -.035); picslab(K, HIP, [(0, -.08), (.26, -.34), (.26, -.56), (0, -.78), (-.26, -.56), (-.26, -.34)], 'panel', 1.3, M @ T4(0, 0, -.045), .03, trim=G, w=.018)
    boot(K, silver, m, sole=AG2); ringy(K, LL, (-2.08, -2.68), .605, .5, G); K.slab(LL, [(-.28, .16), (0, .46), (.28, .16), (.3, -.14), (0, -.4), (-.3, -.14)], .16, silver, m, T4(.5, -2.18, -.6), bevel=.06); K.box(FOOT, (.5, -2.78, -.7), (.9, .2, .36), AG, m, bevel=.09)
    picshape(K, WING, 'gwing', 0, T4(.3, .25, .72, 0, -18, 0), 2.6, (.1, .245), .26, th=.07, cuts=6)


def g_diva(K):
    m = 'gloss'; DS2 = rgb('cdd5e6'); sl = lambda c, n: lerp(rgb('8f9cc0'), rgb('f2f5ff'), n.y * .4 + .6)
    K.tube(HEAD, [(math.cos(D(t)) * .74, 1.84 + math.sin(D(t)) * .7, 0) for t in range(4, 177, 8)], .055, DS, m, seg=8, flatz=1.6)
    for s in (1, -1): K.tube(HEAD, [(s * .58, 1.62, 0), (s * .78, 1.62, 0)], [.3, .27], DS, m, seg=24); K.ring(HEAD, (s * .78, 1.62, 0), .24, .045, rgb('f4f7ff'), m, rot=(0, 0, 90), seg=24, rs=7); K.slab(HEAD, moonP(.15), .05, DN, m, T4(s * .81, 1.62, 0, 0, 90), bevel=.006)
    K.tube(HEAD, smooth([(-.76, 1.46, -.1), (-.76, 1.2, -.42), (-.48, 1.1, -.7)], 5), .028, DS, m, seg=6); K.ball(HEAD, (-.44, 1.09, -.73), (.085, .065, .075), rgb('2a2c3a'), m, u=12, v=8)
    M = T4(.55, 2.24, -.42, -8, -30, 20); K.slab(HEAD, moonP(.28), .09, rgb('eef2fb'), m, M, bevel=.02); K.slab(HEAD, star(.1), .09, AU, 'gold', M @ T4(.08, 0, 0), bevel=.01)
    for x in (1, -1):
        P = [(x * .98, .92), (x * .52, .98), (x * .22, .1), (x * .3, -.3), (x * .98, -.2)]; K.slab(CHEST, P, .16, DJ, 'cloth', T4(0, 0, -.55), bevel=.05); K.slab(CHEST, [(x * .6, .96), (x * .34, .98), (x * .08, .3), (x * .3, .2), (x * .74, .62), (x * .56, .68)], .1, DN, 'cloth', T4(0, 0, -.62), bevel=.02); K.tube(CHEST, [(x * .34, .98, -.68), (x * .08, .3, -.68), (x * .3, .2, -.68), (x * .74, .62, -.68), (x * .56, .68, -.68), (x * .6, .96, -.68)], .022, DS, m, seg=5); K.box(CHEST, (x * .72, 1.02, 0), (.46, .12, 1.24), DJ, 'cloth', bevel=.05); K.tube(CHEST, smooth([(x * .92, .78, -.66), (x * .8, .34, -.72), (x * .46, .3, -.72)], 5), .022, DS, m, seg=5)
    K.slab(CHEST, [(-.34, .5), (.34, .5), (.36, -.4), (0, -.62), (-.36, -.4)], .1, rgb('31438c'), 'cloth', T4(0, 0, -.53), bevel=.03)
    for y in (.12, -.1, -.32):
        K.tube(CHEST, [(-.22, y, -.6), (.22, y, -.6)], .022, DS, m, seg=5)
        for x in (1, -1): K.slab(CHEST, star(.07), .05, rgb('f0f4ff'), m, T4(x * .22, y, -.62), bevel=.006)
    K.slab(CHEST, [(-.09, .1), (.09, .1), (.14, -.32), (0, -.48), (-.14, -.32)], .07, rgb('3a50a4'), 'cloth', T4(0, .74, -.68), bevel=.02); K.slab(CHEST, star(.1), .08, DS, m, T4(0, .82, -.72), bevel=.01); K.slab(CHEST, [(-.98, .92), (.98, .92), (.9, -.2), (-.9, -.2)], .14, DJ, 'cloth', T4(0, 0, .56), bevel=.05)
    K.loft(UA, [(.9, .66, .66, 1.53, 0, 3.4), (1.04, .6, .6, 1.52, 0, 3.2), (1.12, .36, .36, 1.48, 0, 3)], rgb('e6ebf6'), m, seg=26); K.loft(UA, [(.84, .7, .7, 1.53, 0, 3.4), (.94, .7, .7, 1.53, 0, 3.4)], DS2, m, seg=26, sub=1, bevel=.02)
    for i in range(20): a = D(-126 + 252 * i / 19); p = V((1.53 + math.cos(a) * .66, .86, math.sin(a) * .66)); K.tube(UA, [p, p + V((math.cos(a) * .05, -.36, math.sin(a) * .05))], [.075, .055], DS2, m, seg=5)
    L = 'LeftUpperArm'; K.loft(L, [(.0, .58, .58, -1.5, 0, 5), (.26, .58, .58, -1.5, 0, 5)], DN, 'cloth', seg=24, sub=1); K.slab(L, moonP(.13), .05, rgb('f0f4ff'), m, T4(-2.1, .13, 0, 0, 90), bevel=.006)
    mitt(K, rgb('f2f4fb'), 'cloth', .98); cuff(K, -.8, .02, .56, .6, DJ, 'cloth', bevel=.05); K.loft(LA, [(-.82, .62, .62, 1.5, 0, 5), (-.5, .66, .66, 1.5, 0, 5)], rgb('eef1fa'), 'cloth', seg=26, sub=1, bevel=.03); ringy(K, LA, (-.5, -.78), .665, 1.5, DS, m, .03)
    cloth(K, HIP, None, 'cloth', (0, 360), lambda t: .84, 1.05, .6, -.7, lambda t, s: (*lerp(rgb('2c2f70'), DB, s * 1.3 - .35 + .25 * math.sin(t * math.tau * 28)), 1), n=112, m=3, fl=.42, wave=.035, wn=28, th=.03); cloth(K, HIP, 'skirt', 'cloth', (0, 360), lambda t: .7, 1.03, .59, -.68, lambda t, s: (t * 5, 1 - s), n=84, m=4, fl=.55, wave=.03, wn=14, th=.04, trim=DS, w=.022, tk=m); belt(K, DJ, DS, 'cloth')
    bow(K, HIP, T4(0, -.68, .82, 0, 180), 1.5, sl, rgb('c8d0e6')); bow(K, HIP, T4(.66, -.72, -.72, 0, -12), .85, sl, rgb('c8d0e6'))
    for x in (1, -1): ribbon(K, HIP, [(x * .1, -.76, .9), (x * .5, -1.1, 1.12), (x * .86, -1.6, 1.14), (x * 1.08, -2.15, 1.05)], .3, DS, name='glit', tip=1.15, th=.05)
    boot(K, DN, m, sole=DS); K.loft(LL, [(-2.34, .66, .66, .5, 0, 5), (-2.06, .7, .7, .5, 0, 5)], rgb('32428a'), m, seg=26, sub=1, bevel=.03); ringy(K, LL, (-2.32,), .69, .5, DS, m, .03); K.slab(LL, moonP(.2), .07, rgb('f0f4ff'), m, T4(.5, -2.58, -.62) @ T4(0, 0, 0, 0, 0, 200), bevel=.01); K.box(FOOT, (.5, -2.78, -.7), (.9, .2, .36), DS, m, bevel=.09)


# ============================================================ 武器と わざの 部品
def beesword(K, P='Rapier'):
    G = AU; bl = lambda c, n: lerp(rgb('e8a520'), rgb('fff2b4'), .5 + n.x * .5 + (c.y - 1) * .15); K.slab(P, [(-.075, .3), (.075, .3), (.07, 1.75), (0, 2.25), (-.07, 1.75)], .05, bl, 'gold', bevel=.024); K.slab(P, [(-.02, .34), (.02, .34), (.012, 1.8), (-.012, 1.8)], .062, 1, bevel=0, neon=True); K.slab(P, [(-.12, .24), (.12, .24), (.07, .5), (0, .66), (-.07, .5)], .09, G, 'gold', bevel=.02)
    K.tube(P, [(0, -.3, 0), (0, .14, 0)], .05, rgb('4a2a18'), 'gloss', seg=12); K.ball(P, (0, -.36, 0), .075, G, 'gold', u=12, v=8); K.horn(P, (0, -.36, 0), (0, -.52, 0), .05, G, 'gold', n=2, seg=8)
    for i in range(5): K.ring(P, (0, -.24 + i * .08, 0), .052, .01, G, 'gold', seg=12, rs=4)
    for x in (1, -1): K.tube(P, [(0, .2, 0), (x * .22, .2, 0), (x * .4, .24, 0)], [.05, .04, .03], G, 'gold', seg=8); K.gem(P, (x * .4, .24, 0), (x, .1, 0), .13, .055, G, 'gold', n=6); K.ring(P, (x * .13, .33, 0), .09, .02, G, 'gold', rot=(90, 0, 0), seg=18, rs=6)
    K.tube(P, smooth([(.14, .18, 0), (.3, .02, 0), (.26, -.2, 0), (.06, -.33, 0)], 5), .024, G, 'gold', seg=7); K.slab(P, [(math.cos(D(60 * i)) * .1, .2 + math.sin(D(60 * i)) * .1) for i in range(6)], .13, rgb('ffa21e'), 'crystal', bevel=.012)


def minibee(K, P='Bee', k=1):
    """小さな ハチ（-Z が まえ）"""
    Y, B = rgb('f6b62e'), rgb('1a171c'); s = lambda c, n: Y if math.sin((c.z - .1 * k) * 15 / k) > -.15 else B; K.ball(P, (0, 0, .28 * k), (.19 * k, .19 * k, .34 * k), s, 'gloss', u=16, v=14); K.ball(P, (0, .02 * k, -.12 * k), (.17 * k, .17 * k, .17 * k), Y, 'fur', u=12, v=8); K.ball(P, (0, .02 * k, -.34 * k), (.14 * k, .13 * k, .11 * k), B, 'gloss', u=12, v=8); K.horn(P, (0, -.02, .58 * k), (0, -.04 * k, .78 * k), .035 * k, B, 'gloss', n=2, seg=6)
    for x in (1, -1): K.ball(P, (x * .09 * k, .04 * k, -.4 * k), (.05 * k, .06 * k, .04 * k), rgb('ffe9b0'), 'gloss', u=8, v=6); K.tube(P, [(x * .05 * k, .12 * k, -.38 * k), (x * .12 * k, .24 * k, -.48 * k)], .014 * k, B, 'gloss', seg=5); picshape(K, P, 'bwing', 0, T4(0, .14 * k, -.04 * k, -62) @ Matrix.Diagonal((x, 1, 1, 1)) @ T4(0, 0, 0, 0, 0, -14), .78 * k, (.085, .55), .0, th=.02, cuts=1)


def comb(K, P='Comb'):
    """ハチの巣の 板：六角の へや 7つ"""
    for i, (x, y) in enumerate([(0, 0)] + [(math.cos(D(30 + 60 * j)) * .74, math.sin(D(30 + 60 * j)) * .74) for j in range(6)]):
        H = [(x + math.cos(D(60 * j)) * .4, y + math.sin(D(60 * j)) * .4) for j in range(6)]; K.slab(P, [(x + (a - x) * .92, y + (b - y) * .92) for a, b in H], .1, rgb('ff9d14') if i % 2 else rgb('ffc23a'), 'crystal', T4(0, 0, .04), bevel=.0); K.tube(P, [(a, b, 0) for a, b in H + H[:1]], .065, rgb('d08a1c'), 'gold', seg=5)


def beefx(K): beesword(K); minibee(K); comb(K); picshape(K, 'WingU', 'bwing', 0, T4(0, 0, 0), 2.2, (.085, .55), .1); K.loft('Drop', [(-.3, .02, .02), (-.27, .14, .14), (-.12, .28, .28), (.06, .29, .29), (.24, .2, .2), (.42, .1, .1), (.62, .035, .035), (.76, .005, .005)], rgb('ffb020'), 'crystal', seg=16)


def glassfx(K):
    P = 'Dagger'; g = lambda c, n: lerp(rgb('2f86e4'), rgb('e4fbff'), (c.y - .3) * .4 + n.x * .4 + .35); S_ = [(-.13, .22), (.13, .22), (.1, .5), (.13, .8), (.1, 1.45), (0, 1.9), (-.1, 1.45), (-.13, .8), (-.1, .5)]; K.slab(P, S_, .1, g, 'crystal', bevel=.045, seg=1); K.slab(P, [(0, .3), (.03, .8), (0, 1.55), (-.03, .8)], .115, 1, bevel=0, neon=True)
    K.tube(P, [(0, -.3, 0), (0, .12, 0)], .05, rgb('26345e'), 'gloss', seg=12); K.gem(P, (0, -.28, 0), (0, -1, 0), .24, .08, rgb('8fd8ff'), 'crystal', n=6); K.slab(P, [(-.36, .14), (-.24, .22), (0, .2), (.24, .22), (.36, .14), (.24, .06), (0, .02), (-.24, .06)], .12, silver, 'gloss', bevel=.025); K.slab(P, [(0, .2), (.06, .12), (0, .03), (-.06, .12)], .15, rgb('4fb4ff'), 'crystal', bevel=.01)
    # 盾：もらった バラ窓の 絵
    P = 'Shield'; k = 2.02; picshape(K, P, 'rose', 0, T4(0, 0, 0), k, (.4985, .499), 0, th=.12, cuts=7); K.ring(P, (0, 0, 0), .945, .055, AG, 'gloss', rot=(90, 0, 0), seg=56, rs=8)
    for v in K.objs[P][0].data.vertices: r = math.hypot(v.co.x, v.co.y); v.co.z += .16 * r * r - .08
    K.tube(P, [(0, 0, .1), (0, 0, .13)], .86, rgb('6d7890'), 'gloss', seg=36); K.tube(P, [(0, -.26, .2), (0, .26, .2)], .04, rgb('26345e'), 'gloss', seg=8); [K.tube(P, [(0, y, .1), (0, y, .2)], .035, rgb('26345e'), 'gloss', seg=8) for y in (.26, -.26)]
    for n_, (a, b) in dict(ShardB=('2f7ce0', 'bfe6ff'), ShardG=('1fa866', 'c0f8d4'), ShardY=('e8a41c', 'fff0b0'), ShardR=('d8332e', 'ffc0a8')).items():
        q = lambda c, n, a=rgb(a), b=rgb(b): lerp(a, b, .4 + n.x * .5 + c.y * .25); Q = [(0, .62), (.24, .2), (.16, -.34), (-.05, -.6), (-.24, -.1), (-.16, .32)]; K.slab(n_, Q, .09, q, 'crystal', bevel=.03, seg=1); K.tube(n_, [(x, y, 0) for x, y in Q + Q[:1]], .022, rgb('232c44'), 'gloss', seg=5)
    picshape(K, 'Rose', 'rose', 0, T4(0, 0, 0), 2.0, (.4985, .499), 0, th=.05, cuts=3)


def divafx(K):
    P = 'Spear'; S1, S2 = rgb('dde4f0'), rgb('9ba8c4'); s = lambda c, n: lerp(S2, rgb('fbfcff'), .55 + n.x * .35 - n.z * .2); K.tube(P, [(0, -1.7, 0), (0, 1.12, 0)], .042, s, 'gloss', seg=12); K.horn(P, (0, -1.7, 0), (0, -2.1, 0), .075, s, 'gloss', n=3, seg=8)
    for y, r, h in ((-1.62, .06, .06), (-.7, .06, .08), (.5, .058, .05), (.98, .065, .12)): K.tube(P, [(0, y - h, 0), (0, y + h, 0)], r, S2, 'gloss', seg=14)
    M_ = [(math.cos(a) * .52, 1.5 + math.sin(a) * .52) for a in [D(38 - 256 * i / 20) for i in range(21)]]; I_ = [(.1 + math.cos(a) * .4, 1.52 + math.sin(a) * .41) for a in [D(-206 + 238 * i / 18) for i in range(1, 18)]]; K.slab(P, [(-x, y) for x, y in M_ + I_], .07, s, 'gloss', bevel=.022)
    K.loft(P, [(1.1, .06, .06), (1.18, .17, .17), (1.3, .2, .2), (1.56, .2, .2), (1.74, .15, .15), (1.8, .06, .06)], rgb('8894b0'), 'gloss', seg=20, sub=3)
    for i in range(6): K.ring(P, (0, 1.24 + i * .085, 0), .195 if i < 4 else .175, .014, S1, 'gloss', seg=22, rs=5)
    for a in range(0, 360, 45): c, z = math.cos(D(a)), math.sin(D(a)); K.tube(P, [(c * .17, 1.18, z * .17), (c * .21, 1.4, z * .21), (c * .2, 1.58, z * .2), (c * .13, 1.77, z * .13)], .014, S1, 'gloss', seg=5)
    K.ring(P, (0, 1.42, 0), .212, .03, S1, 'gloss', seg=24, rs=6); K.slab(P, star(.07), .05, 1, 'gloss', T4(0, .84, -.06), bevel=0, neon=True); K.slab(P, star(.07), .05, 1, 'gloss', T4(0, .84, .06), bevel=0, neon=True)
    K.slab('Star', star(.55, .5), .16, 1, bevel=.03, neon=True); K.slab('Moon', moonP(.7), .16, 1, bevel=.04, neon=True); bow(K, 'Bow', T4(0, 0, 0), 1.6, lambda c, n: lerp(rgb('8f9cc0'), rgb('f2f5ff'), n.y * .4 + .6), rgb('c8d0e6'))
    G2_ = rgb('20233a'); spk(K, 'Speaker', T4(0, 0, 0), .62, rim=S1, neon=True, d=.2, cap_=S1, cone=rgb('2c3a72')); K.box('Speaker', (0, 0, .22), (1.5, 1.6, .5), G2_, bevel=.06); spk(K, 'Speaker', T4(0, .62, -.06), .14, rim=S1, cap_=S1, d=.05)


FACES4 = {
    'bee': dict(line='3a1f14', i0='7a3c06', i1='e8982a', i2='ffe28a', brow='b8823a', skin='ffe3cf'),
    'glass': dict(line='2b3350', i0='1c55b0', i1='58b2f6', i2='d8f6ff', brow='a4adc2', skin='ffe8dc', shade='efb6a4', blush='ffa09c'),
    'diva': dict(line='1c1c34', i0='a85a08', i1='f8bc34', i2='fff0a0', brow='323a66', mouth='open', skin='ffe2d0'),
}
girlface.FACES.update(FACES4)
girls.FAT.setdefault('LeftUpperArm', (-AX, *girls.FAT[UA][1:]))
G4 = {'bee': (big(bee), 'ffb52a'), 'glass': (big(glass), '8fdcff'), 'diva': (big(diva), 'cfe4ff'), 'g_bee': (g_bee, 'ffb52a'), 'g_glass': (g_glass, '8fdcff'), 'g_diva': (g_diva, 'cfe4ff'), 'beefx': (beefx, 'ffcf4a'), 'glassfx': (glassfx, '9fe4ff'), 'divafx': (divafx, 'dcecff')}
