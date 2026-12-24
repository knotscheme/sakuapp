"""ペットの 造形の 道具：なめらかな かたまり（SDF）→ メッシュ → 立体の うえに 直接 絵を ぬる
むき：x 右, y 上, z 前。足もと y=0"""
import bpy, math, json, numpy as np
from mathutils import Matrix
from skimage.measure import marching_cubes
T = 1024
A = lambda *v: np.array(v, 'f8')
C = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def sm(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * np.asarray(t)[..., None]
def mir(P): Q = P.copy(); Q[:, 0] = np.abs(Q[:, 0]); return Q
# ---- かたち
def ell(P, c, r): q = P - A(*c); r = A(*r); k = np.linalg.norm(q / r, axis=1); g = np.linalg.norm(q / r ** 2, axis=1); return k * (k - 1) / np.maximum(g, 1e-6)
def cone(P, a, b, ra, rb): a, b = A(*a), A(*b); d = b - a; h = np.clip(((P - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(P - a - h[:, None] * d, axis=1) - (ra + (rb - ra) * h)
def su(a, b, k=.1): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def ss(a, b, k=.05): return -su(-a, b, k)   # a から b を けずる
def uni(k, *L):
    d = L[0]
    for q in L[1:]: d = su(d, q, k)
    return d
def spline(pts, n=8):
    p = [A(*q) for q in pts]; o = []
    for i in range(len(p) - 1):
        q = [p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]]
        for j in range(n): t = j / n; o.append(.5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t * t + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3))
    return o + [p[-1]]
def curve(P, pts, rad, n=6):
    q = spline([(*p, r) for p, r in zip(pts, rad)], n); return np.min([cone(P, a[:3], b[:3], max(a[3], .004), max(b[3], .004)) for a, b in zip(q, q[1:])], axis=0)
def rot(P, c, ax, deg):   # c を 中心に まわした 場所で はかる
    R = np.array(Matrix.Rotation(-math.radians(deg), 3, ax)); return (P - A(*c)) @ R.T + A(*c)
def flat(P, c, s): c = A(*c); return (P - c) / A(*s) + c   # つぶした かたち（だいたいの きょり）
# ---- もよう
_r = np.random.RandomState(7); _t = _r.rand(32, 32, 32)
def noise(P, f=(1, 1, 1)):
    q = P * A(*f); i = np.floor(q).astype(int); u = q - i; u = u * u * (3 - 2 * u); s = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): s = s + _t[(i[:, 0] + a) % 32, (i[:, 1] + b) % 32, (i[:, 2] + c) % 32] * np.abs(1 - a - u[:, 0]) * np.abs(1 - b - u[:, 1]) * np.abs(1 - c - u[:, 2])
    return s
def fur(P, f=26, l=5): return noise(P + noise(P, (3, 3, 3))[:, None] * .12, (f, l, f)) * .6 + noise(P, (f * 1.9, l * 1.8, f * 1.9)) * .4
def disc(x, y, cx, cy, rx, ry, e=.15): return 1 - sm(1 - e, 1 + e, np.hypot((x - cx) / rx, (y - cy) / ry))
def line(x, y, pts, w, e=.006):   # 折れ線（ふとさ w、はしは ほそい）
    m = np.zeros(len(x)); L = spline(pts, 8); n = len(L) - 1
    for i in range(n):
        a, b = L[i], L[i + 1]; d = b - a; h = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / max(d @ d, 1e-9), 0, 1); u = (i + h) / n; ww = w * (.35 + .65 * np.sin(np.pi * np.clip(u, .02, .98)) ** .6)
        m = np.maximum(m, 1 - sm(ww - e, ww + e, np.hypot(x - a[0] - h * d[0], y - a[1] - h * d[1])))
    return m
def star(x, y, cx, cy, r, n=5, inn=.45, a0=0):
    X, Y = x - cx, y - cy; a = (np.arctan2(X, Y) + a0) % (2 * np.pi / n); a = np.minimum(a, 2 * np.pi / n - a); d = np.hypot(X, Y); w = np.pi / n
    k = inn * math.sin(w) / (1 - inn * math.cos(w) + 1e-9); R = r * k * 1.0 / (np.sin(a) + k * np.cos(a) + 1e-9); return 1 - sm(R - .008, R + .008, d)
# ---- 部品
parts = []
def solid(name, f, col, tris=900, res=.035, hinge=(0, 0, 0), up='', den=1, neon=False, ao=True, aok=1, box=((-1.9, -.3, -2.1), (1.9, 3.2, 2))):
    lo, hi = A(*box[0]), A(*box[1])
    def grid(lo, hi, r): n = np.ceil((hi - lo) / r).astype(int) + 1; g = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * r for i in range(3)], indexing='ij'), -1); return g.reshape(-1, 3), n
    g, n = grid(lo, hi, .1); d = f(g); q = g[d < .1]; lo, hi = q.min(0) - .12, q.max(0) + .12; g, n = grid(lo, hi, res); d = f(g).reshape(n); v, t, _, _ = marching_cubes(d, 0); v = v * res + lo
    parts.append(dict(name=name, v=v, f=t, tris=tris, sdf=f if ao else None, col=col, hinge=hinge, up=up, den=den, neon=neon, uv=None, aok=aok)); return f
def mesh(name, v, f, col, hinge=(0, 0, 0), up='', den=1, neon=False, uv=None, two=False): parts.append(dict(name=name, v=np.array(v, 'f8'), f=f, tris=0, sdf=None, col=col, hinge=hinge, up=up, den=den, neon=neon, uv=uv))
def fan(hinge, R, a0, a1, place, n=26, m=7, th=.014):
    """つばさ：つけねから 角度 a0→a1、長さ R(a)。place(x, y, 裏表) → 点"""
    v, f = [], []
    for s in (1, -1):
        k = len(v)
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            for j in range(m + 1): r = R(a) * j / m; v.append(place(r * math.cos(a), r * math.sin(a), s * th * (1 - .85 * j / m)))
        for i in range(n):
            for j in range(m): q = (k + i * (m + 1) + j, k + i * (m + 1) + j + 1, k + (i + 1) * (m + 1) + j + 1, k + (i + 1) * (m + 1) + j); f.append(q if s > 0 else q[::-1])
    return v, f
def face(sdf, L, hinge, up, box, cols, wide=.13, arc=.07, ey=0, low=.0, tilt=None):
    """目：L = [(cx, cy, rx, ry)]。Eyes / Happy / Sleep。cols(x, y, しるし) → 色（x, y は 目の 中の -1..1）"""
    def front(x, y):
        z = np.full(len(x), 1.9)
        for _ in range(70): z = z - np.maximum(sdf(np.stack([x, y, z], 1)), 0) * .8
        return z
    v, f, uv, inf = [], [], [], []
    for n, (cx, cy, rx, ry) in enumerate(L):
        k = len(v); N, M = 28, 7; a = np.linspace(0, 2 * np.pi, N, False); X, Y, B = [cx], [cy], [0]
        for j in range(1, M + 1): s = math.sin(math.pi / 2 * j / M); X += list(cx + rx * s * np.cos(a)); Y += list(cy + ry * s * np.sin(a)); B += [s] * N
        X, Y, B = map(np.array, (X, Y, B)); z = front(X, Y)
        if tilt is not None:   # 坂に そって のびない ように、平らな 丸い 目に する（かたむきは tilt まで）
            M3 = np.stack([X - cx, Y - cy, np.ones(len(X))], 1); q = np.linalg.lstsq(M3, z, rcond=None)[0]; q[1] = np.clip(q[1], -tilt, tilt); pl = M3 @ q; z = pl + np.quantile(z - pl, .8)
        z = z + .004 + .032 * np.sqrt(1 - B ** 2); v += list(np.stack([X, Y, z], 1))
        w = (box[2] - box[0]) / len(L); uv += [(box[0] + w * (n + .5 + .47 * (x - cx) / rx), box[1] + (box[3] - box[1]) * (.5 + .47 * (y - cy) / ry)) for x, y in zip(X, Y)]
        for i in range(N): f.append((k, k + 1 + i, k + 1 + (i + 1) % N)); f += [(k + 1 + (j - 1) * N + i, k + 1 + j * N + i, k + 1 + j * N + (i + 1) % N, k + 1 + (j - 1) * N + (i + 1) % N) for j in range(1, M)]
    def eyec(P, N):
        i = np.argmin([np.abs(P[:, 0] - q[0]) for q in L], axis=0); q = A(*L)[i] if False else np.array(L)[i]; return cols((P[:, 0] - q[:, 0]) / q[:, 2], (P[:, 1] - q[:, 1]) / q[:, 3])
    mesh('Eyes', v, f, eyec, hinge, up, uv=uv)
    for nm, sg in (('Happy', 1), ('Sleep', -1)):
        v, f = [], []
        for cx, cy, rx, ry in L:
            k = len(v); n = 14; t = np.linspace(-1, 1, n + 1); X = cx + wide * t; Y = cy + ey + sg * arc * (1 - t * t) - (low if sg < 0 else 0); z = front(X, Y) + .004; a = np.arange(8) * np.pi / 4
            for i in range(n + 1): r = .026 * math.sqrt(max(.03, 1 - t[i] ** 6)); v += [(X[i], Y[i] + r * math.cos(q), z[i] + r * math.sin(q)) for q in a]
            f += [(k + i * 8 + j, k + i * 8 + (j + 1) % 8, k + i * 8 + 8 + (j + 1) % 8, k + i * 8 + 8 + j) for i in range(n) for j in range(8)]
        mesh(nm, v, f, lambda P, N: np.tile(C('1a1714'), (len(P), 1)), hinge, up)
def eye(iris, dark, rim='14110f'):
    def f(x, y):
        r = np.hypot(x, y); g = np.tile(C(rim), (len(x), 1)); i = 1 - sm(.80, .88, r); g = mix(g, mix(C(dark), C(iris), sm(.55, -.75, y)), i); g = mix(g, C('0b0a0c'), 1 - sm(.44, .54, np.hypot(x, y * .9 - .02))); g = mix(g, np.minimum(1, C(iris) * 1.25 + .12), disc(x, y, .1, -.62, .42, .15, .5) * .8)
        for cx, cy, a, b in ((-.26, .4, .3, .25), (.3, -.2, .13, .1)): g = mix(g, C('ffffff'), disc(x, y, cx, cy, a, b))
        return g
    return f
# ---- はね（進化の すがたで つかう）
def wing(s, h, bk=.42, K=1.22, CW=C('f2dfb4'), CD=C('d9b27c'), B=C('2f9fa8'), GO=C('d9a23a'), vein=None):   # コウモリの つばさ：うで → 手首（ツメ）→ 3本の 指。あいだに まく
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
        rr = np.linalg.norm(X - W, axis=1); b = np.maximum(1 - sm(.056, .066, far(fine(arm))), np.max([1 - sm(.040 - .026 * np.clip(rr / .65, 0, 1), .050 - .028 * np.clip(rr / .65, 0, 1), far(fine(g))) for g in fing], axis=0)); g = mix(CW, CD, sm(.15, .6, rr) * .45); g = mix(g, C('c79c64'), (1 - sm(.006, .014, far(fine(side)))) * .5); g = mix(g, C(vein), np.maximum((1 - sm(.0, .035, np.abs(noise(P, (5.5, 5.5, 5.5)) - .5))) * .9, 0) * sm(.05, .3, rr)) if vein else g; g = mix(g, B, b)
        return mix(g, GO, (y > W[1] + .045) * (1 - sm(.05, .06, far(fine(claw)))))
    return v, f, cl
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
# ---- しあげ
def build(out, who, neon='ffffff', bodyao=.18):
    bpy.ops.wm.read_factory_settings(use_empty=True); obs = []
    img = bpy.data.images.new('T_' + who, T, T)
    def mat(n, tex):
        m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .5
        if tex: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
        else: b.inputs['Base Color'].default_value = b.inputs['Emission Color'].default_value = (*(C(neon) ** 2.2), 1); b.inputs['Emission Strength'].default_value = 1
        return m
    skin, glow = mat('Skin', True), mat('Glow', False)
    for p in parts:
        me = bpy.data.meshes.new(p['name']); me.from_pydata([tuple(q) for q in p['v']], [], [tuple(int(i) for i in q) for q in p['f']]); me.update(); o = bpy.data.objects.new(p['name'], me); bpy.context.collection.objects.link(o)
        if p['tris'] and len(me.polygons) > p['tris']:
            s = o.modifiers.new('s', 'SMOOTH'); s.iterations = 2; s.factor = .4; d = o.modifiers.new('d', 'DECIMATE'); d.ratio = p['tris'] / len(me.polygons); me2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me2; me2.name = p['name']
        me = o.data; me.materials.clear(); me.materials.append(glow if p['neon'] else skin); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); obs.append(o); p['o'] = o
    bpy.ops.object.select_all(action='DESELECT'); sel = [p for p in parts if p['uv'] is None and not p['neon']]
    for p in sel: p['o'].select_set(True); p['o'].data.transform(Matrix.Scale(p['den'], 4)); bpy.context.view_layer.objects.active = p['o']
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=.004, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    for p in sel: p['o'].data.transform(Matrix.Scale(1 / p['den'], 4))
    for p in parts:
        me = p['o'].data
        if p in sel:
            uv = me.uv_layers.active; q = np.empty(len(me.loops) * 2, 'f4'); uv.data.foreach_get('uv', q); q = q.reshape(-1, 2); q[:, 1] *= .84; uv.data.foreach_set('uv', q.ravel())
        else:
            uv = me.uv_layers.new(name='UVMap')
            if p['uv'] is not None:
                for l in me.loops: uv.data[l.index].uv = p['uv'][l.vertex_index]
    # 立体の 位置から 色を ぬる
    art = np.zeros((T, T, 3)); has = np.zeros((T, T), bool); sd = [p['sdf'] for p in parts if p['sdf']]
    D = lambda P: np.min([f(P) for f in sd], axis=0)
    for p in parts:
        if p['neon']: continue
        me = p['o'].data; me.calc_loop_triangles(); V = np.array([v.co for v in me.vertices]); N = np.array([v.normal for v in me.vertices]); uv = np.array([d.uv for d in me.uv_layers.active.data]) * T - .5; I, W, PP, NN = [], [], [], []
        for t in me.loop_triangles:
            a, b, c = uv[list(t.loops)]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1; X, Y = np.meshgrid(np.arange(max(x0, 0), min(x1, T)), np.arange(max(y0, 0), min(y1, T))); X, Y = X.ravel(), Y.ravel(); d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9: continue
            u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d; v = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d; w = 1 - u - v; m = (u > -.02) & (v > -.02) & (w > -.02); B = np.stack([u[m], v[m], w[m]], 1); I.append(np.stack([Y[m], X[m]], 1)); PP.append(B @ V[list(t.vertices)]); NN.append(B @ N[list(t.vertices)])
        I, P, Nn = np.concatenate(I), np.concatenate(PP), np.concatenate(NN); Nn /= np.maximum(np.linalg.norm(Nn, axis=1), 1e-6)[:, None]; g = p['col'](P, Nn)
        if p['sdf']:
            ao = np.clip(D(P + Nn * bodyao) / bodyao, 0, 1); k = .55 + .45 * sm(0, .85, ao) ; k *= .86 + .14 * sm(-.9, .2, Nn[:, 1]); k = 1 - (1 - k) * p['aok']; g = g * (k[:, None] ** A(1.0, .95, .82)); g = mix(g, np.minimum(1, g * 1.12 + .04), sm(.35, .95, Nn[:, 1] * .8 + Nn[:, 2] * .35) * .6)
        art[I[:, 0], I[:, 1]] = g.clip(0, 1); has[I[:, 0], I[:, 1]] = True
    for _ in range(10):   # つぎ目が 出ない ように ふちを のばす
        s = np.zeros_like(art); n = np.zeros((T, T))
        for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)): s += np.roll(art * has[..., None], d, ax); n += np.roll(has, d, ax)
        k = ~has & (n > 0); art[k] = s[k] / n[k][:, None]; has |= k
    art[~has] = art[has].mean(0); px = np.ones((T, T, 4), 'f4'); px[..., :3] = art; img.pixels.foreach_set(px.ravel()); img.filepath_raw = f'{out}/{who}.png'; img.file_format = 'PNG'; img.save(); P = []
    for p in parts:
        me = p['o'].data; q = np.array([v.co for v in me.vertices]); lo, hi = q.min(0), q.max(0); P.append(dict(part=p['name'].split('_')[0], name=p['name'], neon=p['neon'], off=[round(float(x), 4) for x in (lo + hi) / 2], size=[round(float(x), 4) for x in hi - lo], tris=sum(len(f.vertices) - 2 for f in me.polygons), hinge=list(p['hinge']), up=p['up']))
    json.dump(dict(neon=neon, pieces=P), open(f'{out}/{who}.json', 'w'), indent=0); print([(p['name'], p['tris']) for p in P], 'TOTAL', sum(p['tris'] for p in P))
    Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for o in obs: o.data.transform(Q)
    bpy.ops.wm.save_as_mainfile(filepath=f'{out}/{who}.blend')
    sc = bpy.context.scene; w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.62, .66, .74, 1)
    for e, r in ((2.6, (.8, .15, .5)), (1, (1.2, 0, -2.2))): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = .3; o = bpy.data.objects.new('s', l); o.rotation_euler = r; sc.collection.objects.link(o)
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 3.3; cam = bpy.data.objects.new('c', c); sc.collection.objects.link(cam); sc.camera = cam
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = 400
    for o in obs: o.hide_render = o.name.split('.')[0] in ('Happy', 'Sleep')
    for i, a in enumerate((0, 40, 90, 205)):
        a = math.radians(a); cam.location = (10 * math.sin(a), -10 * math.cos(a), 2.7); cam.rotation_euler = (math.pi / 2 - .15, 0, a); sc.render.filepath = f'{out}/{who}_v{i}.png'; bpy.ops.render.render(write_still=True)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.hide_render = False; o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{who}.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
