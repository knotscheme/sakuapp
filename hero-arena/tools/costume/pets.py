"""ペットの モデル（PetMeshes）。使い方: PYTHONPATH=bpyの場所 python3 pets.py 出力フォルダ 名前
むき：x 右, y 上, z 前。足もとが y=0。_N … 光る 部品"""
import bpy, math, json, sys
import numpy as np
from mathutils import Vector as V, Matrix
out, who = sys.argv[1], sys.argv[2]; bpy.ops.wm.read_factory_settings(use_empty=True)
T = 1024; art = np.ones((T, T, 3), 'f4'); final, pieces = [], []
img = bpy.data.images.new('T_' + who, T, T)
def mat(n, tex):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .25
    if tex: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value = b.inputs['Emission Color'].default_value = (.85, 1, .4, 1); b.inputs['Emission Strength'].default_value = 1
    return m
skin, glow = mat('Skin', True), mat('Glow', False)
def grid(name, f, nu, nv, box=None, neon=False, close=True):
    """f(u, v) → 点。u は ひとまわり、v は 下から 上。box … 絵の ばしょ (x0, y0, x1, y1)"""
    vs = [tuple(f(i / nu, j / nv)) for j in range(nv + 1) for i in range(nu + (0 if close else 1))]; w = nu if close else nu + 1
    fs, uv = [], []
    for j in range(nv):
        for i in range(nu):
            fs.append((j * w + i, j * w + (i + 1) % w, (j + 1) * w + (i + 1) % w, (j + 1) * w + i)); uv.append([(i / nu, j / nv), ((i + 1) / nu, j / nv), ((i + 1) / nu, (j + 1) / nv), (i / nu, (j + 1) / nv)])
    return dict(name=name, v=vs, f=fs, uv=uv, box=box, neon=neon)
def join(name, L): 
    o = dict(name=name, v=[], f=[], uv=[], neon=L[0]['neon'], box=(0, 0, 1, 1))
    for g in L:
        k = len(o['v']); o['v'] += g['v']; o['f'] += [tuple(a + k for a in q) for q in g['f']]; b = g['box'] or (0, 0, 0, 0)
        o['uv'] += [[(b[0] + u * (b[2] - b[0]), b[1] + v * (b[3] - b[1])) for u, v in q] for q in g['uv']]
    return o
def done(g):
    me = bpy.data.meshes.new(g['name']); me.from_pydata(g['v'], [], g['f']); me.materials.append(glow if g['neon'] else skin); me.update(); uv = me.uv_layers.new(name='UVMap'); b = g['box'] or (0, 0, 0, 0)
    for p, q in zip(me.polygons, g['uv']):
        p.use_smooth = True
        for l, (u, v) in zip(p.loop_indices, q): uv.data[l].uv = (b[0] + u * (b[2] - b[0]), b[1] + v * (b[3] - b[1]))
    import bmesh; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(g['name'], me); bpy.context.collection.objects.link(o); final.append(o)
    lo, hi = [V([f(q[i] for q in g['v']) for i in range(3)]) for f in (min, max)]; mid = (lo + hi) / 2
    pieces.append(dict(part=g['name'].split('_')[0], name=g['name'], neon=g['neon'], off=[round(x, 4) for x in mid], size=[round(x, 4) for x in hi - lo], tris=sum(len(p.vertices) - 2 for p in me.polygons)))
def paint(box, fn):   # fn(u, v) → (h, w, 3)
    x0, y0, x1, y1 = [round(q * T) for q in box]; u, v = np.meshgrid((np.arange(x1 - x0) + .5) / (x1 - x0), (np.arange(y1 - y0) + .5) / (y1 - y0)); art[y0:y1, x0:x1] = fn(u, v).clip(0, 1)
C = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], 'f4')
def mix(a, b, t): return a + (b - a) * t[..., None]
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def spot(u, v, cu, cv, ru, rv, rot=0, e=.25):   # だ円（ふちは すこし ぼかす）。u は ひとまわり する
    d = (u - cu + .5) % 1 - .5; w = v - cv; c, s = math.cos(rot), math.sin(rot); a, b = d / ru, w / rv
    return 1 - sm(1 - e, 1 + e, np.hypot(a * c + b * s, -a * s + b * c))
def ball(name, c, r, box=None, neon=False, n=24, k=14):   # +z が u=.25
    return grid(name, lambda u, v: (c[0] + r[0] * math.cos(2 * math.pi * u) * math.sin(math.pi * max(1e-4, min(1 - 1e-4, v))), c[1] - r[1] * math.cos(math.pi * v), c[2] + r[2] * math.sin(2 * math.pi * u) * math.sin(math.pi * max(1e-4, min(1 - 1e-4, v)))), n, k, box, neon)

if who == 'slime':
    P = [(0, .02), (.6, 0), (.93, .02), (.95, .08), (.8, .15), (.7, .25), (.715, .42), (.765, .62), (.785, .82), (.77, 1.02), (.715, 1.22), (.62, 1.42), (.5, 1.61), (.385, 1.78), (.285, 1.94), (.21, 2.08), (.16, 2.2), (.13, 2.3), (.11, 2.38), (.07, 2.44), (.001, 2.465)]
    # 背ぼね：上へ いくほど うしろへ まがる
    SP = [(0, 0, 0)]
    for q in range(1, 251):
        y = q * .01; th = 1.95 * max(0, (y - 1.15) / 1.3) ** 1.7; SP.append((SP[-1][0] + .01 * math.cos(th), SP[-1][1] - .01 * math.sin(th), th))
    L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1] + math.dist(a, b))
    def at(s):
        s *= L[-1]; i = next((i for i in range(1, len(L)) if L[i] >= s - 1e-9), len(L) - 1); t = (s - L[i - 1]) / (L[i] - L[i - 1]); q = [P[max(0, min(len(P) - 1, k))] for k in (i - 2, i - 1, i, i + 1)]
        return [.5 * (2 * q[1][k] + (q[2][k] - q[0][k]) * t + (2 * q[0][k] - 5 * q[1][k] + 4 * q[2][k] - q[3][k]) * t * t + (3 * q[1][k] - q[0][k] - 3 * q[2][k] + q[3][k]) * t ** 3) for k in (0, 1)]
    def body(u, v):
        r, y = at(v); r = max(r, .001); a = 2 * math.pi * u; k = max(0, 1 - y / .24)   # 足もとは なみうって ひろがる
        r *= 1 + k * (.1 * math.sin(3 * a + .6) + .07 * math.sin(5 * a + 2)) + .008 * math.sin(4 * a + y * 5)
        # 先は うしろへ くるんと まがる
        q = y * 100; k0 = min(249, int(q)); f = q - k0; cy, cz, th = [SP[k0][n] + (SP[k0 + 1][n] - SP[k0][n]) * f for n in range(3)]
        X, Z = r * math.cos(a), r * math.sin(a)
        return (X, cy + Z * math.sin(th), cz + Z * math.cos(th) * (.94 if y > .2 else 1))
    BB = (0, .25, 1, 1)
    done(grid('Body', body, 44, 40, BB))
    def skinp(u, v):
        f = np.cos(2 * np.pi * (u - .25)); y = v; g = mix(C('2f9a55'), C('8fd94a'), sm(-.75, .75, f)); g = mix(g, C('3aa36a'), sm(.52, .3, y) * .55); g = mix(g, C('b6ee6a'), spot(u, v, .25, .60, .2, .2, 0, .9) * .75); g = mix(g, C('46b86a'), sm(.86, 1, y) * .45)
        g = mix(g, C('8be04e'), sm(.3, .24, y) * .8); g = mix(g, C('d6ff7a'), spot(u, v, .25, .38, .11, .1, 0, .95) * .9)
        for cu, cv, r in ((.12, .5, .012), (.1, .56, .008), (.36, .5, .011), (.39, .42, .013), (.14, .4, .014), (.33, .58, .007), (.02, .46, .012), (.95, .6, .009), (.5, .55, .012), (.55, .45, .009), (.7, .5, .012), (.8, .42, .009), (.62, .63, .008), (.86, .66, .01)):   # あわ
            g = mix(g, C('2c8a4c'), spot(u, v, cu, cv, r, r * 1.9, 0, .2) * .65); g = mix(g, C('a5e86a'), spot(u, v, cu, cv, r * .74, r * 1.35, 0, .2)); g = mix(g, C('ffffff'), spot(u, v, cu - r * .25, cv + r * .6, r * .28, r * .42, 0, .3))
        for cu, cv, a, b, r in ((.40, .74, .045, .022, -.5), (.445, .70, .014, .013, 0), (.05, .55, .012, .06, .1), (.055, .44, .009, .02, 0), (.47, .5, .01, .055, 0), (.62, .76, .03, .02, .4), (.8, .72, .035, .02, -.4), (.88, .5, .01, .05, 0), (.25, .9, .05, .012, 0)):   # つや
            g = mix(g, C('f4ffe6'), spot(u, v, cu, cv, a, b, r, .15) * .92)
        for cu in (.145, .355): g = mix(g, C('5fbf45'), spot(u, v, cu, .468, .026, .012, 0, .6) * .7)   # ほっぺ
        for rr, col, al in ((1.5, 'd2ff6e', .75), (.8, 'f6ffa6', .9)): g = mix(g, C(col), spot(u, v, .25, .37, .058 * rr, .068 * rr, 0, .98) * al)   # 光る 核（輪かくを つけると 口に 見える）
        return g
    paint(BB, skinp)
    # 目：からだの 表に うすく のせる
    from mathutils.bvhtree import BVHTree
    bvh = BVHTree.FromPolygons([tuple(v.co) for v in final[0].data.vertices], [tuple(f.vertices) for f in final[0].data.polygons])
    def front(x, y): return bvh.ray_cast(V((x, y, 5)), V((0, 0, -1)))[0].z
    def eye(cx, box):
        def f(u, v):
            a = 2 * math.pi * u; s = math.sin(math.pi / 2 * v); X, Y = cx + .088 * s * math.cos(a), .98 + .17 * s * math.sin(a); z = front(X, Y) + .008 + .03 * math.cos(math.pi / 2 * v)
            return (X, Y, z)
        return grid('Eyes', f, 22, 6, box)
    EB = (0, 0, .24, .24); done(join('Eyes', [eye(-.27, EB), eye(.27, EB)]))
    def eyep(u, v):
        r = np.sin(np.pi / 2 * v); x, y = r * np.cos(2 * np.pi * u), r * np.sin(2 * np.pi * u); g = mix(C('0c1512'), C('2f6a4c'), sm(-.35, -.8, y) * (1 - sm(.7, .95, r)))
        for cx, cy, a, b in ((-.18, .42, .34, .27), (.32, .08, .16, .1)): g = mix(g, C('ffffff'), 1 - sm(.85, 1.15, np.hypot((x - cx) / a, (y - cy) / b)))
        return g
    paint(EB, eyep)
    # わらった 目・ねている 目：弓なりの 線
    def arc(cx, up, box):
        def f(u, v):
            t = v * 2 - 1; X = cx + .125 * t; Y = .97 + up * (.075 * (1 - t * t)) ; z = front(X, Y); r = .028 * math.sqrt(max(.02, 1 - t ** 6)); a = 2 * math.pi * u
            return (X, Y + r * math.cos(a), z + r * math.sin(a))
        return grid('x', f, 8, 14, box)
    DK = (.26, .02, .3, .06); paint(DK, lambda u, v: np.ones((*u.shape, 3), 'f4') * C('10201a')); done(join('Happy', [arc(-.27, 1, DK), arc(.27, 1, DK)])); done(join('Sleep', [arc(-.27, -1, DK), arc(.27, -1, DK)]))
    done(ball('Core_N', (0, .5, .12), (.26, .26, .26), None, True)); NEON = 'd8ff5a'
    WB = (.32, .02, .5, .2); paint(WB, lambda u, v: mix(np.ones((*u.shape, 3), 'f4') * C('7fd64a'), C('f4ffe6'), spot(u, v, .32, .66, .09, .12, 0, .2))); done(ball('Drop', (0, 0, 0), (.5, .5, .5), WB, False, 14, 9))
    BX = (.52, .02, .7, .2); paint(BX, lambda u, v: mix(np.ones((*u.shape, 3), 'f4') * C('c9f7d0'), C('ffffff'), np.maximum(spot(u, v, .33, .7, .08, .09, 0, .2), spot(u, v, .22, .32, .04, .05, 0, .2)))); done(ball('Bubble', (0, 0, 0), (.5, .5, .5), BX, False, 24, 14))
    def heart(u, v):
        a = 2 * math.pi * u; b = math.pi * v; x = .5 * math.sin(a) ** 3; y = (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 32; s = math.sin(b); return (x * s ** .7 if s > 0 else 0, (y + .06) * s ** .7 if s > 0 else 0, -.16 * math.cos(b))
    HB = (.72, .02, .9, .2); paint(HB, lambda u, v: mix(np.ones((*u.shape, 3), 'f4') * C('f0423c'), C('ffd9c8'), spot(u, v, .88, .72, .035, .07, 0, .3))); done(grid('Heart', heart, 32, 10, HB))
px = np.ones((T, T, 4), 'f4'); px[..., :3] = art; img.pixels.foreach_set(px.ravel()); img.filepath_raw = f'{out}/{who}.png'; img.file_format = 'PNG'; img.save()
json.dump(dict(neon=NEON, pieces=pieces), open(f'{out}/{who}.json', 'w'), indent=0); print([(p['name'], p['tris'], p['size'], p['off']) for p in pieces])
bpy.ops.object.select_all(action='DESELECT'); Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
for o in final: o.data.transform(Q)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/{who}.blend')
# 見本
sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .6, .7, 1)
for e, r in ((3, (.8, .15, .5)), (1.2, (1.2, 0, -2.2))): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = .3; o = bpy.data.objects.new('s', l); o.rotation_euler = r; sc.collection.objects.link(o)
c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 2.9; cam = bpy.data.objects.new('c', c); sc.collection.objects.link(cam); sc.camera = cam
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = 400
EX = ('Drop', 'Bubble', 'Heart', 'Happy', 'Sleep')
for o in final: o.hide_render = o.name.split('.')[0] in EX
for i, a in enumerate((0, 35, 90, 200)):
    a = math.radians(a); cam.location = (10 * math.sin(a), -10 * math.cos(a), 2.6); cam.rotation_euler = (math.pi / 2 - .15, 0, a); sc.render.filepath = f'{out}/v{i}.png'; bpy.ops.render.render(write_still=True)
for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.hide_render = False; o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/{who}.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
