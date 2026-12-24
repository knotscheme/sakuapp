"""アイテムの エフェクトの 形（らせんの 帯・爆発・炎の 気・ひび・いなずま・六角の かべ など）。使い方: python3 itemfx.py 出力フォルダ"""
import os, random
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'items.py'), encoding='utf-8').read().split('# ---- 回復')[0])
rd = random.Random(5); pi = math.pi
def strip(pts, wdir, w, th, tdir):   # ふちが うすい 帯。w … はば（半分）、th … まん中の 厚み（半分）
    vs, n = [], len(pts)
    for i, p in enumerate(pts):
        p = V(p); a, b = V(wdir(i)), V(tdir(i)); vs += [tuple(p + a * w[i]), tuple(p + b * th), tuple(p - a * w[i]), tuple(p - b * th)]
    fs = [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for i in range(n - 1) for j in range(4)]
    return vs, fs + [(0, 1, 2, 3), tuple(n * 4 - 4 + j for j in range(4))]
# らせんの 帯（はしが 細い）
def helix(turn, n, wid, a0=0):
    P, A = [], []
    for i in range(n + 1): u = i / n; a = a0 + 2 * pi * turn * u; q = .82 + .18 * math.sin(pi * u); P.append((q * math.cos(a), -1 + 2 * u, q * math.sin(a))); A.append(a)
    return strip(P, lambda i: (-.25 * math.cos(A[i]), 1, -.25 * math.sin(A[i])), [wid * max(.001, math.sin(pi * i / n)) ** .8 for i in range(n + 1)], .025, lambda i: (math.cos(A[i]), 0, math.sin(A[i])))
B().add(*helix(1.5, 80, .17)).done('Swirl_N', True)
B().add(*helix(1.1, 64, .07)).add(*helix(1.1, 64, .05, 2.6)).done('Wisp_N', True)
# 筆で かいた ような わ（太さが かわる 3つの 弧）
def stroke(arcs, name):
    b = B()
    for a0, l, r, w in arcs:
        n = 40; A = [math.radians(a0 + l * i / n) for i in range(n + 1)]
        b.add(*strip([(r * math.cos(a), 0, r * math.sin(a)) for a in A], lambda i: (math.cos(A[i]), 0, math.sin(A[i])), [w * max(.001, math.sin(pi * (i / n) ** .7)) for i in range(n + 1)], .03, lambda i: (0, 1, 0)))
    b.done(name, True)
stroke([(0, 170, 1, .085), (120, 150, .93, .05), (215, 170, 1, .075), (20, 90, .88, .03)], 'Stroke_N')
# 気の ほのお：根もとが ふくらんで 先が まがる 舌が わに ならぶ
def tongue(a, r, h, w, lean):
    n = 12; P = []; R = []
    for i in range(n + 1):
        u = i / n; q = r * (1 + .16 * math.sin(u * pi)) - .1 * u; b = a + lean * u * u + .12 * math.sin(u * 5); P.append((q * math.cos(b), h * u, q * math.sin(b))); R.append(max(.004, w * (math.sin(pi * min(1, (u + .1) ** .62)) ** .9 + .02) * (1 - u) ** .25))
    return tube(P, R, 8)
b = B()
for i in range(11): a = 2 * pi * i / 11; b.add(*tongue(a, 1 + .06 * (i % 2), [1.9, 1.1, 1.55, .85][i % 4], .2 - .05 * (i % 2), .5 * (1 if i % 3 else -.6)))
b.done('Aura_N', True)
# 地面の ひび
b = B()
for i in range(8):
    a = 2 * pi * i / 8 + rd.uniform(-.2, .2); L = rd.uniform(.65, 1); n = 7; P = [(0, 0, 0)]; q = a
    for k in range(1, n + 1): q = a + rd.uniform(-.34, .34); r = L * k / n; P.append((r * math.cos(q), 0, r * math.sin(q)))
    def add(P, w):
        D = [(V(P[min(len(P) - 1, k + 1)]) - V(P[max(0, k - 1)])).normalized() for k in range(len(P))]
        b.add(*strip(P, lambda k: (-D[k].z, 0, D[k].x), [w * (1 - k / (len(P) - 1)) ** .8 + .002 for k in range(len(P))], .012, lambda k: (0, 1, 0)))
    add(P, .055)
    if i % 2 == 0:
        o = V(P[3]); q = a + rd.choice((-.8, .8)); add([tuple(o)] + [tuple(o + V((math.cos(q + rd.uniform(-.3, .3)), 0, math.sin(q + rd.uniform(-.3, .3)))) * .12 * k) for k in range(1, 4)], .03)
b.done('Crack_N', True)
# いなずま（下が 0、上へ 1。えだ つき）
def zig(p, d, L, n, w0, amp):
    P = [V(p)]
    for k in range(1, n + 1): s = 1 if k % 2 else -1; P.append(V(p) + V(d) * L * k / n + V((d[1], -d[0], 0)) * s * amp * rd.uniform(.5, 1.1) * (k < n))
    return P, [w0 * (.35 + .65 * k / n) for k in range(n + 1)]
b = B()
def bolt(P, W):
    D = [(P[min(len(P) - 1, k + 1)] - P[max(0, k - 1)]).normalized() for k in range(len(P))]
    b.add(*strip(P, lambda k: (D[k].y, -D[k].x, 0), W, .02, lambda k: (0, 0, 1)))
P, W = zig((0, 0, 0), (0, 1, 0), 1, 9, .035, .06); bolt(P, W)
for k, s in ((3, 1), (5, -1), (7, 1)): Q, w = zig(tuple(P[k]), (s * .62, -.78, 0), .22, 4, .014, .025); bolt(Q, [x * (1 - i / 5) for i, x in enumerate(w)])
b.done('Bolt_N', True)
# 体に まとわりつく 小さな 電気
b = B(); P, W = zig((-.5, 0, 0), (1, 0, 0), 1, 7, .05, .13); bolt(P, [.05 * math.sin(pi * (i + .3) / 7.6) + .003 for i in range(8)]); b.done('Arc_N', True)
# もくもくした 爆発：谷が 明るい 黄色、ふくらみの 先が 赤ぐろい
def lumps(name, ramp, seed, sub=4):
    r = random.Random(seed); C = []
    while len(C) < 30:
        c = V((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized()
        if all(c.angle(o[0]) > .44 for o in C): C.append((c, r.uniform(.36, .52), r.uniform(.8, 1)))
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1)
    def rad(d): return .56 + max(0, max(k * .46 * math.sqrt(max(0, 1 - (d.angle(c) / w) ** 2)) for c, w, k in C))
    vs = [tuple(v.co.normalized() * rad(v.co.normalized())) for v in bm.verts]; fs = [tuple(v.index for v in f.verts) for f in bm.faces]; bm.free()
    def col(c, n):
        u = max(0, min(1, (c.length - .6) / .4)); k = u * (len(ramp) - 1); i = min(len(ramp) - 2, int(k)); t = round((k - i) * 5) / 5; return tuple(ramp[i][j] * (1 - t) + ramp[i + 1][j] * t for j in range(3))
    B().add(vs, fs, col).done(name)
lumps('Blast', [(1, .97, .7), (1, .84, .3), (1, .6, .12), (.95, .34, .08), (.66, .16, .07)], 3)
lumps('Puff', [(.3, .22, .26), (.42, .34, .38), (.56, .48, .5)], 8, 3)
# 六角の かべ：光る わく と 中
H = [(math.cos(pi / 6 + i * pi / 3), math.sin(pi / 6 + i * pi / 3)) for i in range(6)]
vs = [(x * k, y * k, z) for k, z in ((1, .03), (1, -.03), (.84, -.03), (.84, .03)) for x, y in H]
B().add(vs, [(a * 6 + i, a * 6 + (i + 1) % 6, (a + 1) % 4 * 6 + (i + 1) % 6, (a + 1) % 4 * 6 + i) for a in range(4) for i in range(6)]).done('Hex_N', True)
B().add(*slab([(x * .84, y * .84) for x, y in H], .02, .02)).done('Pane_N', True)
# 十字・光の つぶ・羽・ガラスの かけら・雲の 線
B().add(*slab(CROSS, .13, .05)).done('Plus_N', True)
n = 4; s4 = [((1 if i % 2 == 0 else .16) * math.cos(i * pi / 4), (1 if i % 2 == 0 else .16) * math.sin(i * pi / 4), 0) for i in range(8)]
B().add([(0, 0, .16), (0, 0, -.16)] + s4, [f for i in range(8) for f in ((0, 2 + i, 2 + (i + 1) % 8), (1, 2 + (i + 1) % 8, 2 + i))]).done('Glint_N', True)
b = B(); n = 16; P = [(.18 * math.sin(u * 2.6), -1 + 2 * u, .1 * math.sin(u * 3)) for u in [i / n for i in range(n + 1)]]
b.add(*strip(P, lambda i: (1, 0, 0), [.3 * (.12 if i < 3 else math.sin(pi * ((i - 2) / (n - 2)) ** .75) + .01) for i in range(n + 1)], .045, lambda i: (0, 0, 1)), lambda c, n: (1, 1, 1) if n.z > 0 else (.8, .87, 1)); b.add(*tube([(x, y, z + .03) for x, y, z in P[:-2]], .03, 6), (.72, .82, .98)); b.done('Feather')
n = 6; J = [(-.5, -.3), (.1, -.52), (.55, -.1), (.3, .5), (-.35, .42)]
B().add([(x, y, .25 - x * x * .8 + z) for z in (0, -.05) for x, y in J], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)]).done('Chip_N', True)
# カプセルの 上と 下（パカッと われる）
for s, nm in ((1, 'CapT'), (-1, 'CapB')):
    b = B(); b.add(*lathe([(.001, s * 1.62), (.5, s * 1.58), (.92, s * 1.38), (1.16, s * 1.1), (1.22, s * .98), (1.22, s * .84), (1.08, s * .84), (1.08, s * .96), (.001, s * 1.3)], 32), lambda c, n: GOLD if .9 < abs(c.y) < 1.06 and math.hypot(c.x, c.z) > 1.1 else (.3, .24, .46) if abs(c.y) < 1.3 else (.42, .34, .62))
    b.add(*lathe([(.18, s * 1.56), (.24, s * 1.7), (.16, s * 1.76), (.001, s * 1.76)], 16), GOLD).done(nm)
px = [0.0] * (N * 8 * N * 8 * 4)
for y in range(N * 8):
    for x in range(N * 8): i = y // 8 * N + x // 8; k = (y * N * 8 + x) * 4; px[k:k + 4] = [*(pal[i] if i < len(pal) else (1, 1, 1)), 1]
img.pixels = px; img.filepath_raw = f'{out}/itemfx.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon='ffffff', pieces=pieces), open(f'{out}/itemfx.json', 'w'), indent=0); print([(p['name'], p['tris'], [round(x, 2) for x in p['size']]) for p in pieces], len(pal))
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/itemfx.blend')
# 確認の 絵
sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.25, .28, .4, 1)
l = bpy.data.lights.new('s', 'SUN'); l.energy = 3; o = bpy.data.objects.new('s', l); o.rotation_euler = (.8, .15, .5); sc.collection.objects.link(o)
for i, q in enumerate(final): k = 2 / max(q.dimensions); q.scale = (k, k, k); c = V([sum(v.co[j] for v in q.data.vertices) / len(q.data.vertices) for j in range(3)]) * k; q.rotation_euler = (.5, 0, 0) if q.name in ('Stroke_N', 'Crack_N', 'Aura_N', 'Swirl_N', 'Wisp_N') else (0, 0, 0); q.location = V((i % 6 * 2.4, 0, -(i // 6) * 2.5)) - Matrix.Rotation(q.rotation_euler.x, 3, 'X') @ c
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 14.6; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (6, -20, -2.5); o.rotation_euler = (pi / 2, 0, 0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = 1200; sc.render.resolution_y = 640; sc.render.filepath = f'{out}/shot.png'; bpy.ops.render.render(write_still=True)
for q in final: q.scale = (1, 1, 1); q.location = (0, 0, 0); q.rotation_euler = (0, 0, 0); q.data.transform(Matrix.Rotation(pi, 4, 'Z')); q.select_set(True)
o.select_set(False)
bpy.ops.export_scene.gltf(filepath=f'{out}/itemfx.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
