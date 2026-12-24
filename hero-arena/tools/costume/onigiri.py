"""ロックの 特別アバター「なかみナイショおにぎり」。g_onigiri … ふだん（三角の おにぎり・のり・げた）、onigiri … 変身中（こんがり 焼けた 焼きおにぎり。具は わざで つかう）"""
from chars import *

RI, RI2, NO, NO2, BK, WH, PK, RD, RD2, WD, WD2 = [rgb(h) for h in ('fffaf0', 'ded3bd', '2c4636', '14241b', '17131a', 'ffffff', 'ffab8f', 'e8323c', 'a5141f', 'c98a4b', '8a5426')]
soft = lambda a, b: (lambda c, n: lerp(a, b, n.y * .5 + .6))
rice = lambda c, n: lerp(RI2, RI, max(0, min(1, n.y * .3 + .82 + c.y * .05)))
nori = lambda c, n: lerp(NO2, NO, .5 + .5 * math.sin(c.x * 23 + math.sin(c.y * 17) * 2) * math.sin(c.y * 19 + c.x * 5))
TA, TA2, TA3 = rgb('f2b65a'), rgb('bd6f22'), rgb('6e3510')
def toast(c, n):   # しょうゆの こげ目：ふちと まだらが こい
    k = .5 + .5 * math.sin(c.x * 3.1 + 1.3 * math.sin(c.y * 2.3)) * math.sin(c.y * 2.7 + c.z * 2)
    return lerp(lerp(TA, TA2, k * .7), TA3, max(0, min(.6, (abs(c.x) / WX(c.y) - .8) * 1.8)) if -1.6 < c.y < 2.6 else .2)
# 三角の りんかく：高さ → よこ はば・おくゆき
PR = [(-1.62, 1.0, .5), (-1.52, 1.4, .78), (-1.25, 1.74, .97), (-.85, 1.9, 1.06), (-.35, 1.88, 1.08), (.25, 1.74, 1.06), (.85, 1.56, 1.02), (1.4, 1.36, .97), (1.85, 1.15, .9), (2.2, .93, .81), (2.45, .7, .68), (2.6, .44, .48), (2.67, .1, .14)]
PW = 2.5   # 四角っぽさ（2＝だ円）


def prof(y, i):
    y = max(PR[0][0], min(PR[-1][0], y))
    for k in range(len(PR) - 1):
        a, b = PR[k], PR[k + 1]
        if y <= b[0]:
            p, q = PR[max(0, k - 1)], PR[min(len(PR) - 1, k + 2)]; h = b[0] - a[0]; t = (y - a[0]) / h; m0 = (b[i] - p[i]) / (b[0] - p[0]) * h; m1 = (q[i] - a[i]) / (q[0] - a[0]) * h
            return (2 * t ** 3 - 3 * t * t + 1) * a[i] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * b[i] + (t ** 3 - t * t) * m1


WX, DZ = lambda y: max(.02, prof(y, 1)), lambda y: max(.02, prof(y, 2))
def at(a, y, k=1):
    c, s = math.cos(a), math.sin(a); f = lambda v: math.copysign(abs(v) ** (2 / PW), v); return V((f(c) * WX(y) * k, y, f(s) * DZ(y) * k))
def front(x, y): return -DZ(y) * max(.001, 1 - abs(x / WX(y)) ** PW) ** (1 / PW)


def body(K, part, y0, y1, col, cut=None, ny=26, k=1):
    bm = bmesh.new(); n = 56; R = []
    for j in range(ny + 1):
        y = y0 + (y1 - y0) * j / ny; e = k
        R.append([bm.verts.new(at(i / n * math.tau, y + (cut(i / n * math.tau) if cut and j == ny else 0), e)) for i in range(n)])
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(R[0][::-1]); bm.faces.new(R[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return K.add(part, bm, col, 'plush')


def grains(K, part, y0, y1, num, col, seed, skip=None):
    """ごはん粒：ひょうめんに 半分 うまった 小さな つぶ"""
    import random; r = random.Random(seed); done = []
    for _ in range(num * 14):
        if len(done) >= num: break
        y = r.uniform(y0, y1)
        if r.random() > (WX(y) + .15) / 1.9: continue
        p = at(r.uniform(0, math.tau), y)
        if (skip and skip(p)) or any((p - q).length < .24 for q in done): continue
        done.append(p); n = V((p.x / WX(y) ** 2, .28, p.z / DZ(y) ** 2)).normalized(); a = math.degrees(math.atan2(n.x, -n.z))
        K.ball(part, p - n * .034, (.056, .11, .056), col, 'plush', rot=(0, -a, r.uniform(-80, 80)), u=8, v=6)


def eye(K, x, y, r, droop=20):
    for s in (1, -1):
        z = front(x, y); K.ball(HEAD, (s * x, y, z), (r * 1.1, r * .92, r * .42), BK, 'skin', rot=(0, -s * 14, s * -droop), u=20, v=14)
        K.ball(HEAD, (s * x - r * .2, y + r * .28, z - r * .36), (r * .27, r * .27, r * .16), WH, 'skin', u=10, v=7)


def face(K, mad):
    ex, ey = .56, 1.5; eye(K, ex, ey, .105)
    for s in (1, -1): K.ball(HEAD, (s * .88, 1.25, front(.88, 1.25) + .02), (.17, .11, .05), PK if not mad else rgb('ff7d5a'), 'plush', rot=(0, -s * 26, 0))
    # ひみつを まもる 口：ぎゅっと「へ」。変身中は きりっと した まゆ
    if mad:
        for q in (1, -1): K.tube(HEAD, [(q * (ex - .17), ey + .19, front(ex - .17, ey + .19) - .01), (q * (ex + .15), ey + .31, front(ex + .15, ey + .31) - .01)], [.04, .034], BK, 'skin', seg=8)
    if True:
        P = [(x, 1.33 - abs(x) ** 1.4 * .5, front(x, 1.3) - .015) for x in [i / 8 * .17 for i in range(-8, 9)]]; K.tube(HEAD, P, [.012 + .022 * (1 - (i / 8 - 1) ** 2) ** .5 for i in range(17)], BK, 'skin', seg=8)


def patch(K, y0, y1, w, col):
    """のり：おなかを したから まく 四角い シート（前と 後ろ・おしりの 下で つながる）"""
    bm = bmesh.new(); nx = 14; L = []
    ys = [y1 - (y1 - y0) * j / 14 for j in range(15)]
    path = [(y, -1) for y in ys] + [(y, 1) for y in ys[::-1]]
    for y, s in path:
        L.append([bm.verts.new((x + .015 * math.sin(y * 9) * (abs(x) / w), y - (.05 if y <= y0 + .01 else 0), s * (-front(x, y) + .035))) for x in [w * (i / nx * 2 - 1) for i in range(nx + 1)]])
    for a, b in zip(L, L[1:]):
        for i in range(nx): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); h = K.add(CHEST, bm, col, 'plush'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .05; m.offset = 0; K.apply(h); K.paint(h, col)


def limbs(K, col):
    # うで：ごはんの ちいさな ぷっくり（にぎりこぶし）
    K.loft(UA, [(.72, .16, .18, 1.5, 0), (.56, .3, .32, 1.62, 0), (.2, .34, .35, 1.76, 0), (-.1, .32, .33, 1.82, 0), (-.24, .2, .2, 1.84, 0)], col, 'plush', seg=22)
    K.loft(LA, [(.12, .2, .2, 1.8, 0), (-.02, .32, .33, 1.82, 0), (-.4, .34, .35, 1.84, -.02), (-.6, .3, .31, 1.84, -.03), (-.7, .18, .18, 1.84, -.03)], col, 'plush', seg=22)
    K.ball(HAND, (1.84, -.84, -.05), (.4, .39, .42), col, 'plush', u=26, v=18); K.ball(HAND, (1.54, -.76, -.26), (.15, .2, .17), col, 'plush', rot=(0, 0, 24))
    K.fuse(HAND, 900, .03, 4)
    # あし：ひざの つぎ目を 見せない 短い つつ ＋ げた
    K.loft(UL, [(-1.0, .3, .34, .62, 0), (-1.2, .44, .47, .63, 0), (-1.7, .43, .46, .63, 0), (-2.05, .42, .45, .63, 0), (-2.2, .34, .37, .63, 0), (-2.3, .18, .2, .63, 0)], col, 'plush', seg=24)
    K.loft(LL, [(-1.65, .18, .2, .63, 0), (-1.78, .36, .39, .63, 0), (-1.95, .424, .454, .63, 0), (-2.35, .42, .46, .63, -.02), (-2.52, .34, .38, .63, -.02)], col, 'plush', seg=24)


def geta(K, col, wood):
    K.ball(FOOT, (.63, -2.52, -.14), (.44, .2, .6), col, 'plush', u=26, v=14)
    K.box(FOOT, (.63, -2.72, -.14), (.98, .13, 1.44), wood, 'wood', bevel=.06)
    for z in (-.5, .24): K.box(FOOT, (.63, -2.89, z), (.9, .26, .17), wood, 'wood', bevel=.03)
    for s in (1, -1): K.tube(FOOT, [(.63, -2.62, -.68), (.63 + s * .2, -2.36, -.46), (.63 + s * .42, -2.5, -.06), (.63 + s * .44, -2.66, .08)], [.05, .07, .07, .05], soft(RD2, RD), 'plush', seg=10)


def g_onigiri(K):
    body(K, HEAD, .74, 2.67, rice); body(K, CHEST, -1.62, 1.0, rice, k=.992); body(K, HIP, -1.5, -.6, rice, ny=8, k=.93)
    keep = lambda p: p.z < 0 and abs(p.x) < 1.02 and 1.0 < p.y < 1.9
    grains(K, HEAD, .85, 2.55, 80, rice, 3, keep); grains(K, CHEST, -1.4, .66, 110, rice, 5, lambda p: abs(p.x) < .84)
    face(K, False); patch(K, -1.62, .42, .78, nori)
    limbs(K, rice); geta(K, rice, soft(WD2, WD))


def onigiri(K):
    # こんがり 焼けた からだ（のり なし）
    body(K, HEAD, .74, 2.67, toast); body(K, CHEST, -1.62, 1.0, toast, k=.992); body(K, HIP, -1.5, -.6, toast, ny=8, k=.93)
    keep = lambda p: p.z < 0 and abs(p.x) < 1.02 and 1.0 < p.y < 1.9
    grains(K, HEAD, .85, 2.55, 80, toast, 3, keep); grains(K, CHEST, -1.4, .66, 125, toast, 5)
    face(K, True)
    # やきあみの あと：前と 後ろに ななめ 3本
    for s in (1, -1):
        for y in (-1.0, -.5, 0):
            P = [(x, y + x * .22, s * (front(x, y + x * .22) + .012)) for x in [i / 12 * 1.12 for i in range(-12, 13)]]; K.tube(CHEST, P, [.012 + .062 * (1 - (i / 12 - 1) ** 2) ** .5 for i in range(25)], TA3, 'plush', seg=8)
    limbs(K, toast); geta(K, toast, soft(rgb('3a2416'), rgb('6a4326')))



def onigirifx(K):
    """わざの 部品：具（うめ・さけ・こんぶ・ツナ缶）・のり・ごはん粒・げた・炭・やき網・巨大な 焼きおにぎり"""
    global HEAD
    # うめぼし：しわしわの まる
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=56, v_segments=40, radius=1)
    w = lambda p: math.sin(p.x * 5 + 2.2 * math.sin(p.y * 3.1 + p.z * 2)) * math.sin(p.y * 6 + 1.8 * math.sin(p.x * 3 + p.z * 4))
    for v in bm.verts: q = w(v.co); v.co *= 1 - .1 * max(0, q) ** .6 + .03 * q; v.co.y *= .9
    K.add('Ume', bm, lambda c, n: lerp(rgb('e2414a'), rgb('8e1420'), max(0, min(1, (1 - c.length) * 7))), 'plush')
    # やきざけの 切り身：もち手（下）が 原点、上へ 2.4
    O = [(-.16, 0), (.2, .02), (.42, .5), (.6, 1.1), (.62, 1.7), (.42, 2.2), (.02, 2.42), (-.3, 2.2), (-.42, 1.6), (-.42, .9), (-.32, .35)]
    P = []
    for i in range(len(O)):
        a, b, c, d = [O[(i + j) % len(O)] for j in (-1, 0, 1, 2)]
        for t in (0, .25, .5, .75): P.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    cx, cy = .08, 1.2; bm = bmesh.new(); L = []
    for z, e in ((-.2, .0), (-.2, .3), (-.2, .6), (-.2, .84), (-.15, .95), (0, 1), (.15, .95), (.2, .84), (.2, .6), (.2, .3), (.2, .0)):
        L.append([bm.verts.new((cx + (x - cx) * max(e, .02), cy + (y - cy) * max(e, .02), z)) for x, y in P])
    for a, b in zip(L, L[1:]):
        for i in range(len(P)): bm.faces.new((a[i], a[(i + 1) % len(P)], b[(i + 1) % len(P)], b[i]))
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    def sal(c, n):
        if c.x > .13 + .42 * math.sin(max(0, min(1, c.y / 2.35)) * math.pi) - .1 + .02 * math.sin(c.y * 20): return lerp(rgb('5a6672'), rgb('c4ced6'), .5 + .5 * math.sin(c.y * 17 + c.x * 9))   # 皮
        s = abs(math.sin((c.y * 1.0 + abs(c.x + .02) * 1.1) * 7.5)); m = rgb('ffe0c4') if s < .2 or abs(c.x + .02) < .025 else lerp(rgb('ff9a5e'), rgb('f27a3e'), s); return lerp(m, rgb('a5521f'), .55 if math.sin(c.y * 3 + c.x * 5) > .82 else 0)
    K.add('Salmon', bm, sal, 'plush')
    # むすび こんぶ／ムチの こんぶ（XY めんの 弧、はんけい 1）
    ko = lambda c, n: lerp(rgb('1d2b18'), rgb('5c7a35'), .4 + .35 * math.sin(c.x * 11 + c.y * 13) + .25 * n.y)
    for s in (1, -1):
        bm = bmesh.new(); G = [[bm.verts.new((s * (.12 + .95 * u), (.14 + .36 * u) * v + .05 * math.sin(u * 8 + v), .1 * math.sin(u * 6 + v * 2) * s)) for v in (-1, -.5, 0, .5, 1)] for u in [i / 10 for i in range(11)]]
        for a, b in zip(G, G[1:]):
            for i in range(4): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        h = K.add('Kombu', bm, ko, 'plush'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .09; m.offset = 0; K.apply(h); K.paint(h, ko)
    K.ball('Kombu', (0, 0, 0), (.27, .33, .24), ko, 'plush', rot=(0, 0, 14)); K.ring('Kombu', (0, 0, 0), .24, .09, ko, 'plush', rot=(0, 0, 76), seg=20, rs=8)
    bm = bmesh.new(); G = []
    for i in range(73):
        u = i / 72; a = math.radians(-105 + 210 * u); k = math.sin(math.pi * min(1, .06 + u * .94)) ** .5; w = .05 + .15 * k
        G.append([bm.verts.new((math.cos(a) * (1 + w * v + .04 * math.sin(u * 46) * abs(v)), math.sin(a) * (1 + w * v + .04 * math.sin(u * 46) * abs(v)), .07 * math.sin(u * 40 + v * 1.5) * abs(v))) for v in (-1, -.5, 0, .5, 1)])
    for a, b in zip(G, G[1:]):
        for i in range(4): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    h = K.add('Whip', bm, ko, 'plush'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .07; m.offset = 0; K.apply(h); K.paint(h, ko)
    # ツナ缶：ふたが カメラの ほう（-Z と +Z）
    gold, blue = soft(rgb('c98f2e'), rgb('ffe08a')), rgb('2f7fd6')
    def disc(part, r, z0, z1, col, n=40):
        bm = bmesh.new(); a, b = [[bm.verts.new((math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r, z)) for i in range(n)] for z in (z0, z1)]
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(a); bm.faces.new(b); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); return K.add(part, bm, col, 'plush')
    disc('Can', .96, -.36, .36, lambda c, n: blue if abs(c.z) < .24 else rgb('ffffff')); disc('Can', .9, -.4, .4, gold)
    for s in (1, -1):
        K.ring('Can', (0, 0, s * .37), .95, .07, gold, 'plush', seg=40, rs=8, rot=(90, 0, 0)); K.ring('Can', (0, 0, s * .4), .72, .025, gold, 'plush', seg=36, rs=6, rot=(90, 0, 0))
        K.ball('Can', (-.05, 0, s * .4), (.4, .2, .07), blue, 'plush'); K.ball('Can', (-.18, .05, s * .46), (.045, .045, .03), WH, 'plush', u=10, v=7)   # 魚の しるし
        for q in (1, -1): K.ball('Can', (.42, q * .1, s * .4), (.17, .08, .05), blue, 'plush', rot=(0, 0, q * 42))
    # のり 1まい（ひらひら）
    bm = bmesh.new(); G = [[bm.verts.new((x * 1.0, y * .8 + .012 * math.sin(x * 31), .16 * math.sin(x * 2.6 + y) + .06 * math.sin(y * 5))) for x in [i / 9 - 1 for i in range(19)]] for y in [i / 7 - 1 for i in range(15)]]
    for a, b in zip(G, G[1:]):
        for i in range(18): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    h = K.add('Nori', bm, nori, 'plush'); m = h.modifiers.new('s', 'SOLIDIFY'); m.thickness = .06; m.offset = 0; K.apply(h); K.paint(h, nori)
    # ごはん粒
    K.ball('Grain', (0, 0, 0), (.42, .8, .42), rice, 'plush', u=16, v=12); K.ball('GrainT', (0, 0, 0), (.42, .8, .42), lambda c, n: lerp(TA2, TA, n.y * .4 + .6), 'plush', u=16, v=12)
    # げたの うら（XY めん・上が つま先）
    def box(part, c, s, col, bev=.06):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = V((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=3, affect='EDGES'); bmesh.ops.translate(bm, verts=bm.verts, vec=V(c)); K.add(part, bm, col, 'plush')
    wd = lambda c, n: lerp(WD2, WD, .55 + .3 * math.sin(c.x * 22 + math.sin(c.y * 3) * 2) + .2 * n.y)
    box('Geta', (0, 0, 0), (1.1, 2.1, .2), wd, .09)
    for s in (1, -1):
        for y in (.45, -.5): box('Geta', (0, y, s * .24), (1.0, .28, .34), wd)
    # 炭：かどばった 黒に、赤い ひび
    import random; r = random.Random(4); bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1)
    for v in bm.verts: v.co = V((v.co.x * .9, v.co.y * .72, v.co.z * .8)) * r.uniform(.84, 1.1)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
    K.add('Coal', bm, lambda c, n: rgb('ff8a2a') if abs(math.sin(c.x * 4 + 1.7 * math.sin(c.y * 4 + c.z * 2))) < .2 else lerp(rgb('241a1a'), rgb('6a2a1a'), n.y * -.5 + .3), 'skin')
    # やき網（XY めん・はんけい 1）
    K.ring('Net', (0, 0, 0), 1, .045, soft(rgb('5a4a48'), rgb('a59a96')), 'plush', seg=64, rs=8, rot=(90, 0, 0))
    for i in range(-6, 7):
        x = i / 7; l = math.sqrt(1 - x * x)
        for q in (0, 1): K.tube('Net', [((x, y * l, .02), (y * l, x, -.02))[q] for y in (-1, 0, 1)], .017, soft(rgb('5a4a48'), rgb('a59a96')), 'plush', seg=6)
    # 空から おちる 巨大な 焼きおにぎり（顔つき）
    old = HEAD; HEAD = 'Big'; body(K, 'Big', -1.62, 2.67, toast, ny=40); face(K, True); grains(K, 'Big', -1.3, 2.5, 90, toast, 7, lambda p: p.z < 0 and abs(p.x) < 1.02 and 1.0 < p.y < 1.9)
    for y in (-1.0, -.5, 0):
        Q = [(x, y + x * .22, front(x, y + x * .22) - .012) for x in [i / 12 * 1.12 for i in range(-12, 13)]]; K.tube('Big', Q, [.012 + .062 * (1 - (i / 12 - 1) ** 2) ** .5 for i in range(25)], TA3, 'plush', seg=8)
    HEAD = old


ONIGIRI = {'g_onigiri': (g_onigiri, 'ffdf9a'), 'onigiri': (onigiri, 'ffb04a'), 'onigirifx': (onigirifx, 'ffdf9a')}
