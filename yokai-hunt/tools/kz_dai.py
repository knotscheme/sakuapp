"""およう・屋台の飾りの、共通の道具。設計図（art/ref/kazari/名.jpg。前・横・後ろ・斜め）から、輪郭と目印を取り、形は横の絵の奥行きに合わせる。
単位は、設計図を 2.6 倍にした px。書き出しで m に直す。向き：u 右、v 下、奥行き d は手前へ＋"""
import bpy, math, os, sys, cv2, numpy as np
from mathutils import Vector, geometry
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); K = 2.6
def zu(n, x0, y0, x1, y1, K=K): a = cv2.imread(f'{R}/art/ref/kazari/{n}.jpg')[y0:y1, x0:x1]; b = cv2.resize(a, None, fx=K, fy=K, interpolation=cv2.INTER_LANCZOS4).astype(np.float32); return np.clip(b+.5*(b-cv2.GaussianBlur(b, (0, 0), 2.2)), 0, 255).astype(np.uint8)
def himo(w, h, c=(38, 34, 158)):      # 組紐の模様（つなぎ目なし）
    y, x = np.mgrid[:h, :w].astype(float); a = np.abs(((x/w*2+y/h*4) % 1)-.5)*2; b = np.abs(((x/w*2-y/h*4) % 1)-.5)*2; k = np.where((np.floor(x/w*4)+np.floor(y/h*8)) % 2 == 0, a, b); return np.clip(np.array(c)*(.62+.62*k)[..., None], 0, 255).astype(np.uint8)
def kinoji(w, h, c, r=.12): return np.clip(np.array(c, float)*(1+r*(np.linspace(1, -1, h)[:, None, None]))*np.ones((h, w, 1)), 0, 255).astype(np.uint8)
def rinkaku(m, n, k=9):      # 塗りの形から、なめらかな輪郭
    c = max(cv2.findContours(m.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0].astype(float); z = c[:, 0]+1j*c[:, 1]; w = np.exp(-np.linspace(-2, 2, k)**2); w /= w.sum(); z = np.convolve(np.r_[z[-(k//2):], z, z[:k//2]], w, 'valid'); s = np.r_[0, np.cumsum(abs(np.diff(np.r_[z, z[:1]])))]; q = np.linspace(0, s[-1], n+1)[:-1]; Z = np.r_[z, z[:1]]; return np.c_[np.interp(q, s, Z.real), np.interp(q, s, Z.imag)]
def ita(M, L, st, fd, bd, ft, bt, wall=None):      # 輪郭 L の板。fd・bd: 表と裏の奥行き、ft・bt: 絵の場所
    x0, y0 = L.min(0); x1, y1 = L.max(0); q = np.float32(L).reshape(-1, 1, 2); inn = [(x+(j % 2)*st/2, y) for j, y in enumerate(np.arange(y0, y1, st*.87)) for x in np.arange(x0, x1, st)]; inn = [p for p in inn if cv2.pointPolygonTest(q, tuple(map(float, p)), True) > st*.55]; v, F = cdt([L], inn); e = np.array([max(0, cv2.pointPolygonTest(q, tuple(map(float, p)), True)) for p in v]); a = np.c_[v, fd(v, e)]; b = np.c_[v, bd(v, e)]; M.add(a, F, ft(v)); M.add(b, F, bt(v), True); c = {}
    for f in F:
        for i in range(3): c[(f[i], f[(i+1) % 3])] = 1
    B = [g for g in c if (g[1], g[0]) not in c]; C = L.mean(0); T = ft(v+(C-v)*.03) if wall is None else np.tile(np.array(wall, float), (len(v), 1)); M.add([p for g in B for p in (a[g[0]], a[g[1]], b[g[1]], b[g[0]])], [(i*4, i*4+3, i*4+2, i*4+1) for i in range(len(B))], [t for g in B for t in (T[g[0]], T[g[1]], T[g[1]], T[g[0]])])
def tps(P, Z, lam=1e-3):      # 目印の奥行きを、なめらかにつなぐ
    P = np.array(P, float)/100; Z = np.array(Z, float); U = lambda r2: np.where(r2 > 0, r2*np.log(r2+1e-12)*.5, 0); n = len(P); r2 = ((P[:, None]-P[None])**2).sum(2); A = np.zeros((n+3, n+3)); A[:n, :n] = U(r2)+lam*np.eye(n); A[:n, n] = 1; A[:n, n+1:] = P; A[n:, :n] = A[:n, n:].T; w = np.linalg.solve(A, np.r_[Z, 0, 0, 0])
    return lambda Q: (lambda q: U(((q[:, None]-P[None])**2).sum(2))@w[:n]+w[n]+q@w[n+1:])(np.atleast_2d(np.array(Q, float))/100)
def curve(P, n, close=False):      # 点をなめらかに通る線（等しい間）
    P = np.array(P, float); Q = np.r_[P, P[:1]] if close else P; t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1)**.6)]
    from scipy.interpolate import CubicSpline
    c = CubicSpline(t, Q, bc_type='periodic' if close else 'natural'); X = c(np.linspace(0, t[-1], 600)); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=1))]; g = np.linspace(0, s[-1], n+1 if close else n); o = np.c_[[np.interp(g, s, X[:, i]) for i in range(X.shape[1])]].T; return o[:-1] if close else o
def cdt(loops, inner):      # 輪郭（一つ目が外、ほかは穴）と中の点から、三角の網
    V, E = [], []
    for l in loops: k = len(V); V += [Vector(p) for p in l]; E += [(k+i, k+(i+1) % len(l)) for i in range(len(l))]
    V += [Vector(p) for p in inner]; o = geometry.delaunay_2d_cdt(V, E, [], 0, 1e-5); v = np.array([tuple(p) for p in o[0]]); C = np.array([v[list(f)].mean(0) for f in o[2]]); ok = np.ones(len(C), bool)
    for i, l in enumerate(loops): q = np.float32(l).reshape(-1, 1, 2); s = np.array([cv2.pointPolygonTest(q, tuple(map(float, c)), False) > 0 for c in C]); ok &= s if i == 0 else ~s
    return v, [tuple(f) for f, k in zip(o[2], ok) if k]
class Kumi:      # 網をためて、一つにする
    def __init__(s): s.V, s.F, s.T = [], [], []
    def add(s, V, F, T, flip=False):      # T: 点ごとの絵の場所（px）
        n = len(s.V); s.V += [tuple(map(float, v)) for v in V]; s.F += [tuple(i+n for i in (f[::-1] if flip else f)) for f in F]; s.T += [tuple(map(float, t)) for t in T]
    def tube(s, P, r, box, n=7, tw=26., cap=True):      # 紐。box: 絵の中の、紐の模様の四角。長さに沿って繰り返す
        P = np.array(P, float); m = len(P); r = np.broadcast_to(np.array(r, float), (m,)); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]+1e-9; u = np.cross(d[0], (0, 0, 1) if abs(d[0][2]) < .9 else (1, 0, 0)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]/tw; V, T = [], []
        for i in range(m):
            u = u-d[i]*np.dot(u, d[i]); u /= np.linalg.norm(u)+1e-9; w = np.cross(d[i], u); q = L[i] % 2; q = q if q <= 1 else 2-q
            for a in range(n+1): t = a/n*2*math.pi; V.append(P[i]+r[i]*(u*math.cos(t)+w*math.sin(t))); T.append((box[0]+(box[2]-box[0])*(.05+.9*a/n), box[1]+(box[3]-box[1])*(.05+.9*q)))
        F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(m-1) for i in range(n)]
        if cap: F += [tuple(range(n))[::-1], tuple((m-1)*(n+1)+i for i in range(n))]
        s.add(V, F, T)
    def tama(s, c, r, tc, tr, n=14, m=9, sq=1.):      # 玉。絵は前から写す
        V, T, F = [], [], []
        for j in range(m+1):
            a = math.pi*j/m
            for i in range(n): t = i*2*math.pi/n; q = np.array((math.sin(a)*math.cos(t), math.cos(a)*sq, math.sin(a)*math.sin(t))); V.append(np.array(c)+r*q); T.append((tc[0]+q[0]*tr*.93, tc[1]+q[1]*tr*.93))
        F = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(m) for i in range(n)]; s.add(V, F, T)
    def make(s, name, tex, k, out=None, o0=(0, 0, 0), sharp=48):      # (u, v, d) px → m：x=u, y=-d（手前が -y）, z=-v
        H, W = tex.shape[:2]; A = (np.array(s.V)-np.array(o0))*k; me = bpy.data.meshes.new(name); me.from_pydata(np.c_[A[:, 0], -A[:, 2], -A[:, 1]].tolist(), [], s.F); uv = me.uv_layers.new()
        for p in me.polygons:
            for li in p.loop_indices: t = s.T[me.loops[li].vertex_index]; uv.data[li].uv = (t[0]/W, 1-t[1]/H)
        import bmesh; bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5) if 0 else None; bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_area() < 1e-12], context='FACES'); bm.to_mesh(me)
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(sharp)); me.validate(); [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.select_set(True); bpy.context.view_layer.objects.active = o
        out = out or f'{R}/art/rbx/kz_{name}'; cv2.imwrite(out+'_color.jpg', tex, [1, 94]); bpy.ops.export_scene.gltf(filepath=out+'.glb', use_selection=True, export_materials='NONE', export_animations=False); lo, hi = np.array(o.bound_box).min(0), np.array(o.bound_box).max(0); print(name, '三角形', sum(len(p.vertices)-2 for p in me.polygons), '大きさ', (hi-lo).round(3)); return o
def nobasu(im, mask, n=40):      # 輪郭の外へ、色をのばす（縁に地の色が出ないように）
    im = im.astype(np.float32); m = mask.astype(np.float32); o = im*m[..., None]; w = m.copy()
    for _ in range(n): b = cv2.blur(o, (5, 5)); q = cv2.blur(w, (5, 5)); g = (w < .5) & (q > 1e-3); o[g] = b[g]/q[g][:, None]; w[g] = 1
    return np.clip(o, 0, 255).astype(np.uint8)
def kara(M, P, hole, na, ts, box, rim, th, inner, kiri=None):
    """殻：P(a, t)→(u, v, d)。a: 向き（0 が正面、-π〜π）、t: 上からの割合 0〜1。hole: (a, t) の輪（顔の出る口）。外・内・縁を作る。box: 焼いた絵の場所、rim・inner: 縁と内の色の場所"""
    ka = na/(2*math.pi); H = ts*1.; A = lambda q: np.c_[q[:, 0]*ka, q[:, 1]*H]; b = [(-math.pi+2*math.pi*i/na, 0) for i in range(na)]+[(math.pi, i/ts) for i in range(ts)]+[(math.pi-2*math.pi*i/na, 1) for i in range(na)][:na//2-1 if kiri else na]+([(kiri[0], 1)]+[(kiri[0], 1-(1-kiri[1])*i/6) for i in range(1, 7)]+[(-kiri[0], kiri[1]+(1-kiri[1])*i/6) for i in range(7)]+[(math.pi-2*math.pi*i/na, 1) for i in range(na//2+2, na)] if kiri else [])+[(-math.pi, 1-i/ts) for i in range(ts)]; L = A(np.array(b)); ho = [A(np.array(h)) for h in hole]
    inn = [(x-na/2+(y % 2)*.5, y) for y in range(1, ts) for x in range(1, na)]; inn = [q for q in inn if not (kiri and abs(q[0]) < kiri[0]*ka+.5 and q[1] > kiri[1]*H-.5) and all(cv2.pointPolygonTest(np.float32(h).reshape(-1, 1, 2), tuple(map(float, q)), True) < -.45 for h in ho)]; v, F = cdt([L]+ho, inn); a, t = v[:, 0]/ka, np.clip(v[:, 1]/H, 0, 1)
    X = P(a, t); e = 1e-3; da, dt = P(a+e, t)-P(a-e, t), P(a, np.clip(t+e, 0, 1))-P(a, np.clip(t-e, 0, 1)); n = np.cross(da, dt); l = np.linalg.norm(n, axis=1); c = X-X.mean(0); n = np.where((l > 1e-9)[:, None], n/np.maximum(l, 1e-9)[:, None], c/np.linalg.norm(c, axis=1)[:, None]); n *= np.sign((n*c).sum(1).mean()); I = X-n*th
    f0 = F[len(F)//2]; g = np.cross(X[f0[1]]-X[f0[0]], X[f0[2]]-X[f0[0]]); fl = False      # 面の向きは、最後にそろえる
    Y = lambda p: np.c_[p[:, 0], -p[:, 2], -p[:, 1]]; s = np.mean([np.dot(np.cross(Y(X)[f[1]]-Y(X)[f[0]], Y(X)[f[2]]-Y(X)[f[0]]), Y(n)[f[0]]) for f in F[::7]]) > 0
    T = np.c_[box[0]+(a/(2*math.pi)+.5)*(box[2]-box[0]), box[1]+t*(box[3]-box[1])]; M.add(X, F, T, not s); M.add(I, F, np.tile(np.array(inner, float), (len(X), 1))+np.c_[np.sin(a*3)*8, t*16-8], s); w = {}
    for f in F:
        for i in range(3): w[(f[i], f[(i+1) % 3])] = 1
    B = [g for g in w if (g[1], g[0]) not in w and not (abs(abs(a[g[0]])-math.pi) < 1e-3 and abs(abs(a[g[1]])-math.pi) < 1e-3) and t[g[0]]+t[g[1]] > .01]; M.add([p for g in B for p in (X[g[0]], X[g[1]], I[g[1]], I[g[0]])], [((i*4, i*4+3, i*4+2, i*4+1) if s else (i*4, i*4+1, i*4+2, i*4+3)) for i in range(len(B))], [rim]*(4*len(B)))
def yaku(P, W, H, views, p=5, muki=None):
    """殻の絵を、前・横・後ろの設計図から焼く。views: (絵, 使える所, 場所を出す式, 向き)。向きの合う絵ほど強く"""
    a, t = np.meshgrid(((np.arange(W)+.5)/W-.5)*2*math.pi, (np.arange(H)+.5)/H); a, t = a.ravel(), t.ravel(); X = P(a, t); e = 2e-3; n = np.cross(P(a+e, t)-P(a-e, t), P(a, np.clip(t+e, 0, 1))-P(a, np.clip(t-e, 0, 1))); n /= np.linalg.norm(n, axis=1)[:, None]+1e-9; n *= np.sign((n*(X-X.mean(0))).sum(1))[:, None]; O, Q = 0, 1e-6
    for im, ok, xy, d in views:
        q = np.float32(xy(X)).reshape(H, W, 2); c = cv2.remap(nobasu(im, ok, 30), q[..., 0], q[..., 1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).reshape(-1, 3).astype(float); k = cv2.remap(cv2.GaussianBlur(ok.astype(np.float32), (0, 0), 3), q[..., 0], q[..., 1], cv2.INTER_LINEAR).ravel(); w = (np.clip(d(n), 0, 1)**p+1e-5 if muki is None else muki(d(None), a)+1e-5)*(.0006+k**4); O = O+c*w[:, None]; Q = Q+w
    return np.clip(O/Q[:, None], 0, 255).reshape(H, W, 3).astype(np.uint8)
def chigau(im, k=14): return np.abs(im.astype(int)-218).max(2) > k
def look(o, tex, out, views=((0, 0), (90, 0), (180, 0), (32, 4)), res=(400, 460), z=None, k=1.08):      # 設計図と同じ並びの確かめの絵
    m = bpy.data.materials.new('t'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .75; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(tex); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color']); o.data.materials.clear(); o.data.materials.append(m)
    s = bpy.context.scene; w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.7, .7, .7, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .75; l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 1.3; l.data.angle = .3; s.collection.objects.link(l)
    B = np.array([o.matrix_world @ Vector(c) for c in o.bound_box]); C = (B.min(0)+B.max(0))/2; H = (B.max(0)-B.min(0))[2]; s.render.engine = 'CYCLES'; s.cycles.samples = 16; s.view_settings.view_transform = 'Standard'; s.render.resolution_x, s.render.resolution_y = res; c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = (z or H)*k*max(1, res[0]/res[1]); I = []
    for i, (a, e) in enumerate(views):
        a, e = math.radians(a), math.radians(e); d = Vector((math.sin(a)*math.cos(e), -math.cos(a)*math.cos(e), math.sin(e))); c.location = Vector(C)+d*3; c.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); l.rotation_euler = (d+Vector((-.5*math.cos(a), -.5*math.sin(a), .9))).to_track_quat('Z', 'Y').to_euler(); s.render.filepath = f'{out}_{i}.png'; bpy.ops.render.render(write_still=True); I.append(cv2.imread(f'{out}_{i}.png'))
    return np.hstack(I)
