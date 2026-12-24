"""対戦に おちて くる アイテム（ItemMeshes）と アイコンの 絵。使い方: PYTHONPATH=bpyの場所 python3 items.py 出力フォルダ
むき：x 右, y 上, z 手前。1つの アイテム＝ふつうの 部品 ＋ 光る 部品（_N）"""
import bpy, bmesh, math, json, sys, colorsys
from mathutils import Vector as V, Matrix
out = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True)
N = 16; pal = []
img = bpy.data.images.new('T_items', N * 8, N * 8)
def cell(c):
    c = tuple(round(max(0, min(1, x)), 2) for x in c)
    if c not in pal: pal.append(c)
    assert len(pal) <= N * N, len(pal); return pal.index(c)
def mat(n, tex):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .35
    if tex: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; t.interpolation = 'Closest'; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = b.inputs['Emission Color'].default_value = (1, .95, .6, 1); b.inputs['Emission Strength'].default_value = 1
    return m
skin, glow = mat('Skin', True), mat('Glow', False); final = []; pieces = []
class B:   # 1つの 形を つみあげる
    def __init__(s): s.v, s.f, s.c = [], [], []
    def add(s, vs, fs, col=(1, 1, 1), m=None):
        bm = bmesh.new(); q = [bm.verts.new(m @ V(v) if m else V(v)) for v in vs]
        for f in fs:
            try: bm.faces.new([q[k] for k in f])
            except ValueError: pass
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.verts.index_update(); k = len(s.v); bm.normal_update()
        s.v += [tuple(v.co) for v in bm.verts]
        for f in bm.faces: s.f.append(tuple(k + v.index for v in f.verts)); s.c.append(col(f.calc_center_median(), f.normal) if callable(col) else col)
        bm.free(); return s
    def done(s, name, neon=False):
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); me.materials.append(glow if neon else skin); me.update(); uv = me.uv_layers.new(name='UVMap')
        for p, c in zip(me.polygons, s.c):
            p.use_smooth = True
            if not neon:
                i = cell(c); u, w = (i % N + .5) / N, (i // N + .5) / N
                for l in p.loop_indices: uv.data[l].uv = (u, w)
        me.set_sharp_from_angle(angle=.7)
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); final.append(o)
        lo, hi = [V([f(q[i] for q in s.v) for i in range(3)]) for f in (min, max)]; mid = (lo + hi) / 2
        pieces.append(dict(part=name.split('_')[0], name=name, neon=neon, off=[round(x, 4) for x in mid], size=[round(x, 4) for x in hi - lo], tris=sum(len(p.vertices) - 2 for p in me.polygons)))
def lathe(prof, n):   # じくは Y。prof: (半径, y)
    vs = [(r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)) for r, y in prof for i in range(n)]
    return vs, [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(len(prof) - 1) for i in range(n)]
def ball(r, n=20, k=12, sy=1, sz=1): vs, fs = lathe([(max(.0001, r * math.sin(math.pi * i / k)), -r * sy * math.cos(math.pi * i / k)) for i in range(k + 1)], n); return [(x, y, z * sz) for x, y, z in vs], fs
def slab(pts, d, b=.08, dome=0):   # 形（XY の ふち、左まわり）を 厚み 2d に。b … かどの まるみ
    n = len(pts); c = V((sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n)); vs = []
    def ins(q):
        o = []
        for i, p in enumerate(pts):
            a, e = V(pts[i - 1]), V(pts[(i + 1) % n]); p = V(p); u, w = (p - a).normalized(), (e - p).normalized(); m = V((-(u + w).y, (u + w).x))
            m = m.normalized() if m.length > .01 else V((-u.y, u.x)); k = 1 / max(.45, m.dot(V((-u.y, u.x)))); o.append(p + m * q * k)
        return o
    L = [(b, -d), (b * .3, -d + b * .3), (0, -d + b), (0, d - b), (b * .3, d - b * .3), (b, d)]
    for q, z in L: vs += [(p.x, p.y, z) for p in ins(q)]
    fs = [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(5) for i in range(n)]
    for z, base in ((-d - dome, 0), (d + dome, 5 * n)):
        vs.append((c.x, c.y, z)); fs += [(base + i, base + (i + 1) % n, len(vs) - 1) for i in range(n)]
    return vs, fs
def tube(path, r, n=10):
    vs, fs = [], []; P = [V(p) for p in path]
    for i, p in enumerate(P):
        d = (P[min(len(P) - 1, i + 1)] - P[max(0, i - 1)]).normalized(); u = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); w = d.cross(u); q = r[i] if isinstance(r, list) else r
        vs += [tuple(p + (u * math.cos(2 * math.pi * j / n) + w * math.sin(2 * math.pi * j / n)) * q) for j in range(n)]
    for i in range(len(P) - 1): fs += [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for j in range(n)]
    return vs, fs + [tuple(range(n)), tuple(range(len(vs) - n, len(vs)))]
def torus(R, r, n=32, k=8): return [((R + r * math.cos(b)) * math.cos(a), r * math.sin(b), (R + r * math.cos(b)) * math.sin(a)) for a in [2 * math.pi * i / n for i in range(n)] for b in [2 * math.pi * j / k for j in range(k)]], [(i * k + j, i * k + (j + 1) % k, (i + 1) % n * k + (j + 1) % k, (i + 1) % n * k + j) for i in range(n) for j in range(k)]
T = Matrix.Translation; R = lambda a, x: Matrix.Rotation(math.radians(a), 4, x)
GOLD, GOLD2, WHITE, DARK, STEEL, STEEL2 = (.98, .74, .2), (.8, .52, .1), (.95, .96, .98), (.13, .13, .19), (.66, .7, .78), (.4, .43, .52)
def shade(c, k): return tuple(min(1, x * k) for x in c)
def star(r, q=.45, n=5): return [((r if i % 2 == 0 else r * q) * math.cos(math.pi / 2 + math.pi * i / n), (r if i % 2 == 0 else r * q) * math.sin(math.pi / 2 + math.pi * i / n)) for i in range(2 * n)]
CROSS = [(-.13, -.4), (.13, -.4), (.13, -.13), (.4, -.13), (.4, .13), (.13, .13), (.13, .4), (-.13, .4), (-.13, .13), (-.4, .13), (-.4, -.13), (-.13, -.13)]
# ---- 回復ドリンク：まるい びん
b = B(); G = (.2, .8, .36)
b.add(*lathe([(.001, -1.0), (.5, -1.0), (.7, -.9), (.8, -.66), (.8, -.2), (.72, .1), (.5, .34), (.3, .46), (.27, .74)], 28), lambda c, n: shade(G, .72) if c.y < -.88 else (.62, .95, .66) if c.y > .3 else shade(G, 1.12 if c.y > -.1 else 1))
b.add(*lathe([(.27, .62), (.37, .62), (.37, .76), (.27, .76)], 24), WHITE).add(*lathe([(.24, .74), (.28, .78), (.3, 1.06), (.24, 1.12), (.001, 1.12)], 20), (.74, .5, .3))
b.add(*lathe([(.81, -.72), (.835, -.7), (.835, -.14), (.81, -.12)], 28), (.05, .42, .24))
b.add(*slab([(x * .62, y * .62) for x, y in CROSS], .07, .03), WHITE, T((0, -.42, .84))).add(*slab([(x * .62, y * .62) for x, y in CROSS], .07, .03), WHITE, T((0, -.42, -.84)))
b.done('heal')
# ---- パワーダンベル
b = B(); RED = (.9, .16, .14); X = R(90, 'Z')
b.add(*lathe([(.001, -1.12), (.15, -1.12), (.15, 1.12), (.001, 1.12)], 16), STEEL, X)
for s in (-1, 1):
    b.add(*lathe([(.15, s * .36), (.24, s * .36), (.24, s * .44), (.15, s * .44)], 18), STEEL2, X)
    for y, r, w in ((.6, .82, .15), (.88, .62, .12)):
        b.add(*lathe([(.12, s * y - w), (r - .1, s * y - w), (r, s * y - w + .08), (r, s * y + w - .08), (r - .1, s * y + w), (.12, s * y + w)], 8), lambda c, n, r=r: shade(RED, 1.0 if abs(n.x) > .8 else .72) if math.hypot(c.y, c.z) > r * .55 or abs(n.x) < .8 else shade(RED, 1.1), X)
    b.add(*lathe([(.1, s * 1.0), (.3, s * 1.0), (.3, s * 1.06), (.1, s * 1.06)], 18), GOLD, X)
for i in range(-3, 4): b.add(*lathe([(.15, i * .09 - .02), (.18, i * .09), (.15, i * .09 + .02)], 14), DARK, X)
b.done('power')
# ---- スピードシューズ：羽の ついた くつ
b = B(); BL, YL = (.16, .5, .96), (1, .82, .16)
def curve(p, k=4):
    o = []; n = len(p)
    for i in range(n):
        a, q, c, d = [V(p[(i + j) % n]) for j in (-1, 0, 1, 2)]
        for t in range(k): t /= k; o.append(tuple(.5 * (2 * q + (c - a) * t + (2 * a - 5 * q + 4 * c - d) * t * t + (3 * q - a - 3 * c + d) * t ** 3)))
    return o
b.add(*slab(curve([(-.95, -.62), (0, -.66), (.95, -.62), (1.08, -.42), (1, -.3), (0, -.34), (-.92, -.3), (-1.04, -.45)]), .44, .08), WHITE)
b.add(*slab(curve([(-.92, -.34), (0, -.36), (.98, -.34), (1.0, -.12), (.72, .08), (.3, .18), (.02, .44), (-.08, .8), (-.5, .82), (-.86, .78), (-.88, .2)]), .4, .14), lambda c, n: YL if c.x > .66 else shade(BL, .8) if c.x < -.62 and c.y < .3 else BL)
b.add(*slab(curve([(-.84, .74), (-.45, .76), (-.06, .74), (-.06, .9), (-.45, .92), (-.86, .92)]), .36, .08), YL)
for i in range(3): b.add(*tube([(.06 + i * .17, .42 - i * .13, z) for z in (-.3, -.15, 0, .15, .3)], .05, 8), WHITE)
for s in (-1, 1):
    for i, (l, a) in enumerate(((.95, 158), (.8, 178), (.62, 198))):
        b.add(*slab([(x * l, y) for x, y in curve([(0, -.1), (.5, -.16), (1, -.02), (.6, .13), (0, .12)], 3)], .06, .03), shade(WHITE, 1 - i * .06), T((-.42, .34 - i * .14, s * (.45 + i * .02))) @ R(s * 14, 'Y') @ R(a, 'Z'))
b.done('speed')
# ---- バリア：たて
b = B(); SH = curve([(0, 1.05), (.45, .86), (.86, .82), (.88, .2), (.62, -.5), (0, -1.08), (-.62, -.5), (-.88, .2), (-.86, .82), (-.45, .86)], 4)[::-1]; SH = SH[::-1]
b.add(*slab(SH, .16, .07), lambda c, n: GOLD if abs(n.z) < .9 or c.z < 0 else GOLD).add(*slab([(x * .8, y * .8 + .01) for x, y in SH], .2, .05, .1), lambda c, n: (.2, .52, .98) if c.x * (1 if c.y > 0 else -1) > 0 else (.12, .34, .82))
b.add(*slab([(x, y + .08) for x, y in star(.42, .5)], .38, .05), WHITE); b.done('shield')
# ---- ミュータント爆弾
b = B(); b.add(*ball(.86, 28, 16), lambda c, n: (.42, .44, .56) if n.dot(V((-.5, .7, .5)).normalized()) > .965 else (.24, .24, .33) if n.y > .2 else (.17, .17, .25))
b.add(*lathe([(.2, .74), (.34, .76), (.34, 1.0), (.26, 1.04), (.001, 1.04)], 20), STEEL2).add(*torus(.865, .07, 32, 8), (.95, .5, .12), R(90, 'X') @ R(0, 'Y'))
b.add(*tube([(0, 1.0, 0), (.04, 1.16, 0), (.16, 1.28, 0), (.32, 1.32, 0), (.46, 1.26, 0)], .06, 8), (.86, .72, .5))
b.add(*slab(star(.4, .5, 4), .08, .03), (.95, .5, .12), T((0, 0, .84))).add(*slab(star(.4, .5, 4), .08, .03), (.95, .5, .12), T((0, 0, -.84))); b.done('bomb')
B().add(*slab(star(.34, .4, 6), .1, .03), GOLD, T((.54, 1.26, 0))).done('bomb_N', True)
# ---- スロー時計
b = B(); PU, F = (.56, .26, .9), R(90, 'X')
b.add(*lathe([(.001, -.24), (.86, -.24), (.98, -.14), (.98, .14), (.86, .24), (.76, .24), (.76, .16), (.001, .16)], 36), lambda c, n: WHITE if abs(math.hypot(c.x, c.y)) < .76 and c.z > .1 else shade(PU, 1.0 if abs(n.z) < .5 else .82), F)
for i in range(12):
    a = math.pi / 6 * i; q = i % 3 == 0; b.add(*slab([(-.03 - .02 * q, -.09), (.03 + .02 * q, -.09), (.03 + .02 * q, .09), (-.03 - .02 * q, .09)], .03, .01), DARK if q else STEEL2, T((.6 * math.sin(a), .6 * math.cos(a), .19)) @ R(-math.degrees(a), 'Z'))
for a, l, w in ((-55, .5, .05), (65, .36, .07)): b.add(*slab([(-w, -.08), (w, -.08), (w * .5, l), (-w * .5, l)], .03, .01), (.92, .2, .3) if l > .4 else DARK, T((0, 0, .24)) @ R(a, 'Z'))
b.add(*ball(.1, 12, 8), GOLD, T((0, 0, .24))).add(*lathe([(.12, .94), (.12, 1.1), (.24, 1.1), (.26, 1.16), (.26, 1.3), (.2, 1.36), (.001, 1.36)], 18), GOLD)
for s in (-1, 1): b.add(*lathe([(.08, .94), (.08, 1.08), (.14, 1.08), (.14, 1.2), (.001, 1.2)], 12), GOLD, R(s * 34, 'Z'))
b.done('slow')
# ---- 奥義チャージ：金の いなずま
BOLT = [(.12, 1.12), (-.62, -.08), (-.12, -.08), (-.3, -1.12), (.62, .22), (.1, .22), (.46, 1.12)]
b = B(); b.add(*torus(.94, .09, 40, 8), (.98, .5, .12), R(90, 'X')).add(*slab(BOLT, .24, .1), lambda c, n: (1, .84, .24) if n.z > .5 or n.z < -.5 else (.86, .5, .06))
for i in range(4): b.add(*ball(.15, 12, 8), (.92, .22, .14), T((.94 * math.cos(math.pi / 4 + i * math.pi / 2), .94 * math.sin(math.pi / 4 + i * math.pi / 2), 0)))
b.done('charge')
# ---- 虹色カプセル
b = B(); cap = [(max(.001, .74 * math.sin(math.pi / 2 * i / 8)), -.62 - .74 * math.cos(math.pi / 2 * i / 8)) for i in range(9)]; prof = cap + [(.74, -.62 + 1.24 * i / 8) for i in range(1, 8)] + [(r, -y) for r, y in cap[::-1]]
b.add(*lathe(prof, 36), lambda c, n: colorsys.hsv_to_rgb(round(((c.y * .3 + math.atan2(c.z, c.x) / (2 * math.pi)) % 1) * 18) / 18 % 1, .62, 1))
for y in (-.62, .62): b.add(*torus(.76, .08, 36, 8), GOLD, T((0, y, 0)))
b.done('rainbow')
b = B()
for z in (.76, -.76): b.add(*slab(star(.46, .48), .06, .02), WHITE, T((0, 0, z)))
b.done('rainbow_N', True)
# ---- いれもの：上下の わく・ガラス・足もとの わ・われた かけら
b = B(); K = .36
for s in (-1, 1):
    b.add(*lathe([(.001, s * 1.62), (.5, s * 1.58), (.92, s * 1.38), (1.16, s * 1.1), (1.22, s * .98), (1.22, s * .84), (1.08, s * .84), (1.08, s * .96), (.001, s * 1.3)], 32), lambda c, n: GOLD if .9 < abs(c.y) < 1.06 and math.hypot(c.x, c.z) > 1.1 else (.3, .24, .46) if abs(c.y) < 1.3 else (.42, .34, .62))
    b.add(*lathe([(.18, s * 1.56), (.24, s * 1.7), (.16, s * 1.76), (.001, s * 1.76)], 16), GOLD)
b.done('Cap')
B().add(*lathe([(1.1, -.9 + 1.8 * i / 6) for i in range(7)], 32), WHITE).done('Glass_N', True)
B().add(*torus(1, .045, 48, 6), WHITE).done('Ring_N', True)
B().add(*slab([(-.3, -.26), (.34, -.2), (.06, .36)], .04, .015), WHITE).done('Shard_N', True)
px = [0.0] * (N * 8 * N * 8 * 4)
for y in range(N * 8):
    for x in range(N * 8): i = y // 8 * N + x // 8; k = (y * N * 8 + x) * 4; px[k:k + 4] = [*(pal[i] if i < len(pal) else (1, 1, 1)), 1]
img.pixels = px; img.filepath_raw = f'{out}/items.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon='fff2b0', pieces=pieces), open(f'{out}/items.json', 'w'), indent=0); print([(p['name'], p['tris'], p['size']) for p in pieces], len(pal))
# アイコン（すける 絵）
sc = bpy.context.scene; Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.62, .62, .72, 1)
for e, r in ((3.2, (.8, .15, .5)), (1.4, (1.2, 0, -2.2))): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = .3; o = bpy.data.objects.new('s', l); o.rotation_euler = r; sc.collection.objects.link(o)
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 2.9; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); o.location = (0, -10, 0); o.rotation_euler = (math.pi / 2, 0, 0); sc.camera = o
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = 256
ROT = dict(heal=(.12, .14, .2), power=(.3, .5, .5), speed=(.12, 0, -.35), shield=(.05, 0, .35), bomb=(.12, -.1, .25), slow=(.08, .1, .35), charge=(.05, .06, .35), rainbow=(.1, .42, .2))
for k, r in ROT.items():
    for o in final: o.hide_render = o.name.split('_')[0] != k; o.rotation_euler = r; o.location.z = {'bomb': -.18, 'slow': -.14}.get(k, 0)
    sc.render.filepath = f'{out}/i_{k}.png'; bpy.ops.render.render(write_still=True)
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.location = (0, 0, 0); o.rotation_euler = (0, 0, 0); o.hide_render = False
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/items.blend')
for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/items.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
