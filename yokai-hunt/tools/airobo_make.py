"""奥義に現れる鎧武者のロボット。設計図 art/raw/airobo_sheet.jpg, airobo_parts.jpg, airobo_look.jpg
python tools/airobo_make.py → $WORK/mob_airobo.blend, art/tex/airobo_*。単位は設計図の px（前=-y, 上=z, 本人の左=+x）。
部品の名前の頭が、付く骨（例 'ShinL_guard' → ShinL）。硬い板なので、一つの部品は一本の骨だけに付く。"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, bmesh
PI = math.pi; A = np.array; T = 2048; G = np.random.default_rng(7); PARTS = {}
CX, SY, GZ = 271., 680., 727.      # 正面の中心、横の基準、地面
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((np.asarray(x, float)-a)/(b-a), 0, 1))
nz = lambda v: A(v, float)/(np.linalg.norm(v)+1e-9)
# 絵の割り付け（u0, v0, 一辺, 一辺に入る px）。v は下から
MAT = dict(iron=(0, .5, .5, 190.), gold=(.5, .75, .25, 90.), dark=(.75, .75, .25, 90.), brass=(.5, .5, .25, 60.), rope=(.75, .5, .125, 26.), glow=(.875, .5, .06, 60.), steel=(0, .25, .25, 120.), worn=(.25, .25, .25, 120.), ridge=(.5, .25, .25, 120.))


def noise(n, k, o=4, s=0):
    r = np.random.default_rng(s); f = np.zeros((n, n), np.float32); a = 1.
    for i in range(o):
        q = k*2**i
        if q > n: break
        g = r.random((q, q), np.float32); g = np.pad(g, 2, mode='wrap'); g = cv2.resize(g, None, fx=n/q, fy=n/q, interpolation=cv2.INTER_CUBIC); c = int(2*n/q); f += a*g[c:c+n, c:c+n]; a *= .55
    return (f-f.min())/(f.max()-f.min())


def textures():
    C = np.zeros((T, T, 3), np.float32); H = np.zeros((T, T), np.float32); R = np.full((T, T), .5, np.float32); hx = lambda s: A([int(s[i:i+2], 16) for i in (4, 2, 0)], np.float32)
    def put(k, c, h, r):
        u, v, w, _ = MAT[k]; n = int(w*T); x, y = int(u*T), int((1-v)*T)-n; C[y:y+n, x:x+n] = cv2.resize(c, (n, n)); H[y:y+n, x:x+n] = cv2.resize(h, (n, n)); R[y:y+n, x:x+n] = cv2.resize(r, (n, n))
    mix = lambda a, b, t: a*(1-t[..., None])+b*t[..., None]
    def scratch(n, m, s, lo, hi):
        r = np.random.default_rng(s); f = np.zeros((n, n), np.float32)
        for _ in range(m): x, y, a, l = r.uniform(0, n), r.uniform(0, n), r.normal(.7, .9), r.uniform(lo, hi); cv2.line(f, (int(x*16), int(y*16)), (int((x+math.cos(a)*l)*16), int((y+math.sin(a)*l)*16)), float(r.uniform(.25, 1)), 1, cv2.LINE_AA, 4)
        return f
    n = 1024; a, b, c = noise(n, 4, 6, 1), noise(n, 9, 6, 2), noise(n, 40, 4, 3); one = np.ones((n, n, 3), np.float32)
    I = mix(one*hx('20212a'), one*hx('393b49'), st(.30, .80, a)); I *= (.86+.28*c)[..., None]; I = mix(I, one*hx('6b6f82'), st(.66, .92, .6*b+.4*a)*.5); I = mix(I, one*hx('40352a'), st(.70, .90, noise(n, 6, 6, 9))*.55); s = scratch(n, 90, 4, 8, 70); I = mix(I, one*hx('9aa0b4'), s*.42); d = scratch(n, 60, 5, 6, 40); I = mix(I, one*hx('17171d'), d*.6); put('iron', I, .25*c+.12*b-s*.3-d*.4, .50+.16*b-.12*st(.6, .9, a))
    n = 512; a, b = noise(n, 5, 6, 11), noise(n, 24, 4, 12); one = np.ones((n, n, 3), np.float32)
    g = mix(one*hx('4b4232'), one*hx('8a7c5c'), st(.25, .75, a)); g = mix(g, one*hx('bcae88'), st(.62, .95, b)*.5); g = mix(g, one*hx('2f2820'), st(.72, .9, noise(n, 9, 5, 13))*.6); put('gold', g, .3*b, .42+.2*a)
    g = mix(one*hx('141418'), one*hx('2a2a32'), st(.2, .8, a))*(.8+.4*b)[..., None]; put('dark', g, .3*b, .62+.1*b)
    g = mix(one*hx('453f36'), one*hx('8d8068'), st(.25, .8, a))*(.85+.3*b)[..., None]; put('brass', g, .3*b, .42+.15*a)
    y, x = np.mgrid[0:256, 0:256]/256.; w = .5+.5*np.sin((x+y*.5)*2*PI*16); g = np.ones((256, 256, 3), np.float32)*hx('5b3a2c')*(.45+.75*w)[..., None]; put('rope', g.astype(np.float32), w.astype(np.float32), np.full((256, 256), .85, np.float32))
    put('glow', np.ones((64, 64, 3), np.float32)*hx('d6f2ff'), np.zeros((64, 64), np.float32), np.full((64, 64), .3, np.float32))
    a, b = noise(n, 3, 6, 21), noise(n, 60, 3, 22); one = np.ones((n, n, 3), np.float32); g = mix(one*hx('6f7885'), one*hx('aeb9c6'), st(.2, .8, a))*(.9+.2*b)[..., None]; put('steel', g, .15*b, .28+.1*a)
    g = mix(one*hx('5a513f'), one*hx('948662'), st(.25, .75, b)); g = mix(g, one*hx('4a4c5c'), st(.52, .72, noise(n, 7, 6, 23))*.9); put('worn', g, .3*b, .42+.1*b)
    g = mix(one*hx('30313d'), one*hx('5a5d6e'), st(.3, .8, b)); put('ridge', g, .3*b, .40+.1*b)
    gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0)/8, cv2.Sobel(H, cv2.CV_32F, 0, 1)/8; N = np.stack([-gx*5, gy*5, np.ones_like(gx)], 2); N = N/np.linalg.norm(N, axis=2, keepdims=True)*.5+.5
    cv2.imwrite(f'{ROOT}/art/tex/airobo_color.jpg', np.clip(C, 0, 255).astype(np.uint8), [1, 94]); cv2.imwrite(f'{ROOT}/art/tex/airobo_normal.png', (N[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(f'{ROOT}/art/tex/airobo_rough.jpg', (R*255).astype(np.uint8), [1, 92])


# ---- 形を作る道具
KEY = list(MAT); OUT = []


def mesh(name, V, F, mat='iron', edge=None, bev=1.2, mir=True, smooth=30, seg=1):
    """V, F を部品にする。edge: 角を落とした面の材（金の縁）。name に S があれば左右へ写す"""
    for s in (('L', 1), ('R', -1)) if mir else ((None, 1),):
        nm = name.replace('$', s[0] or ''); me = bpy.data.meshes.new(nm); me.from_pydata([(v[0]*s[1], v[1], v[2]) for v in V], [], [tuple(f) if s[1] > 0 else tuple(f)[::-1] for f in F]); b = bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b, verts=b.verts, dist=.02); bmesh.ops.recalc_face_normals(b, faces=b.faces) if all(e.is_manifold for e in b.edges) else None; b.to_mesh(me); b.free()
        for m in KEY: me.materials.append(bpy.data.materials.get('t_'+m) or bpy.data.materials.new('t_'+m))
        for p in me.polygons: p.material_index = KEY.index(mat); p.use_smooth = True
        o = bpy.data.objects.new(nm, me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o
        if bev: m = o.modifiers.new('b', 'BEVEL'); m.width = bev; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(26); m.material = KEY.index(edge or mat); m.use_clamp_overlap = True
        dg = bpy.context.evaluated_depsgraph_get(); m2 = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = m2; m2.name = nm
        b = bmesh.new(); b.from_mesh(m2); b.normal_update()
        for e in b.edges: e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(smooth))
        if bev and edge and edge != mat:      # 縁（直角に近い角）だけに金を残し、面の途中の稜は、擦れた鉄にする
            ei = KEY.index(edge); ri = KEY.index('ridge')
            for f in b.faces:
                if f.material_index == ei:
                    N_ = [g.normal for e in f.edges for g in e.link_faces if g is not f and g.material_index != ei]
                    if N_ and max([p.angle(q, 0) for i, p in enumerate(N_) for q in N_[i+1:]] or [9]) < math.radians(58): f.material_index = ri
        uv = b.loops.layers.uv.new('UVMap'); off = {}
        for f in b.faces:      # 面の向きごとに平らに写し、材の枠の中のどこかへ置く
            k = KEY[f.material_index]; u0, v0, w, px = MAT[k]; ax = int(np.argmax(np.abs(f.normal))); i, j = [(1, 2), (0, 2), (0, 1)][ax]; q = (k, ax, f.normal[ax] > 0)
            if q not in off: P = A([[l.vert.co[i], l.vert.co[j]] for g in b.faces if KEY[g.material_index] == k and int(np.argmax(np.abs(g.normal))) == ax for l in g.loops]); lo, sp = P.min(0), P.max(0)-P.min(0); sc = min(1., (px*.98)/max(sp.max(), 1e-6)); off[q] = lo, sc, G.uniform(0, 1, 2)*(px*.99-sp*sc)
            lo, sc, sh = off[q]
            for l in f.loops: t = (A([l.vert.co[i], l.vert.co[j]])-lo)*sc+sh; l[uv].uv = (u0+w*(.005+.99*t[0]/px), v0+w*(.005+.99*t[1]/px))
        b.to_mesh(m2); b.free(); OUT.append(o)


def loft(rings, cap=True):
    n = len(rings[0]); V = [p for r in rings for p in r]; F = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(len(rings)-1) for j in range(n)]
    if cap: F += [tuple(range(n))[::-1], tuple((len(rings)-1)*n+j for j in range(n))]
    return V, F


def shell(P, th, nrm=None):
    """格子の点 P[i][j] を、厚み th の板にする"""
    P = A(P, float); a, b = P.shape[:2]; du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9
    if nrm is not None and (N.reshape(-1, 3).mean(0) @ A(nrm, float)) < 0: N = -N
    V = [tuple(p) for p in P.reshape(-1, 3)]+[tuple(p) for p in (P-N*th).reshape(-1, 3)]; m = a*b; I = lambda i, j, k=0: i*b+j+k*m; F = [(I(i, j), I(i, j+1), I(i+1, j+1), I(i+1, j)) for i in range(a-1) for j in range(b-1)]; F += [f[::-1] for f in [tuple(q+m for q in f) for f in F]]
    e = [(i, 0) for i in range(a)]+[(a-1, j) for j in range(1, b)]+[(i, b-1) for i in range(a-2, -1, -1)]+[(0, j) for j in range(b-2, 0, -1)]
    for (i, j), (k, l) in zip(e, e[1:]+e[:1]): F.append((I(i, j), I(k, l), I(k, l, 1), I(i, j, 1))[::-1])
    return V, F


def basis(d, up=(0, 0, 1)): d = nz(d); a = np.cross(up, d); a = nz(a) if np.linalg.norm(a) > 1e-3 else A([1., 0, 0]); return a, np.cross(d, a), d
def cyl(name, p, q, r, mat='brass', n=16, edge=None, prof=None, bev=.6, **k):
    p, q = A(p, float), A(q, float); a, b, d = basis(q-p); L = np.linalg.norm(q-p); pr = prof or ((0, 1), (1, 1)); mesh(name, *loft([[tuple(p+d*L*t+(a*math.cos(2*PI*i/n)+b*math.sin(2*PI*i/n))*r*s) for i in range(n)] for t, s in pr]), mat, edge, bev, **k)
def hose(name, P, r, mat='dark', n=7, rib=0, **k):
    P = A(P, float); u = np.linspace(0, len(P)-1, max(5, len(P)*3)); from scipy.interpolate import CubicSpline; Q = CubicSpline(np.arange(len(P)), P)(u) if len(P) > 2 else P[0]+(P[-1]-P[0])*(u/u[-1])[:, None]; t = np.gradient(Q, axis=0); mesh(name, *loft([[tuple(q+(a*math.cos(2*PI*i/n)+b*math.sin(2*PI*i/n))*r*(1+rib*(j % 2))) for i in range(n)] for j, (q, (a, b, _)) in enumerate(zip(Q, (basis(v, (0, 1, .1)) for v in t)))]), mat, None, 0, smooth=60, **k)
def box(name, c, s, mat='iron', edge='worn', R=None, bev=1., taper=(1, 1), **k):
    c = A(c, float); M = np.eye(3) if R is None else R; V = [tuple(c+M @ (A([x*s[0]*(taper[0] if z > 0 else 1), y*s[1]*(taper[1] if z > 0 else 1), z*s[2]])/2)) for z in (-1, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; mesh(name, V, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat, edge, bev, **k)
def slab(name, Q, d, th, mat='iron', edge='gold', dome=0., bev=1.1, inset=.62, **k):
    """輪郭 Q（3次元の点の輪）の板。d: 外の向き、dome: 真ん中の盛り上がり"""
    Q = A(Q, float); d = nz(d); c = Q.mean(0); rr = [Q-d*th, Q]
    if dome: rr.append(c+(Q-c)*inset+d*dome)
    mesh(name, *loft([[tuple(p) for p in r] for r in rr]), mat, edge, bev, **k)
def disc(name, c, d, r, w=5., mat='brass', **k):      # 関節の丸い金具：輪と、真ん中の溝
    c, d = A(c, float), nz(d); cyl(name, c-d*w, c+d*w, r, mat, 20, 'gold', ((0, .92), (.12, 1), (.80, 1), (1, .90)), bev=.5, **k); cyl(name, c+d*w*.98, c+d*(w+1.3), r*.70, 'dark', 16, None, bev=0, **k); cyl(name, c+d*w, c+d*(w+1.9), r*.52, mat, 14, 'worn', bev=.4, **k); cyl(name, c+d*(w+1.8), c+d*(w+2.0), r*.36, 'dark', 12, None, bev=0, **k); cyl(name, c+d*w, c+d*(w+2.8), r*.24, mat, 10, 'gold', bev=.5, **k)
rx = lambda a: (lambda c, s: A([[1, 0, 0], [0, c, -s], [0, s, c]]))(math.cos(math.radians(a)), math.sin(math.radians(a)))
ry = lambda a: (lambda c, s: A([[c, 0, s], [0, 1, 0], [-s, 0, c]]))(math.cos(math.radians(a)), math.sin(math.radians(a)))
Z = lambda y: GZ-y      # 絵の高さ → z
F_ = lambda x, y, d: (x-CX, d, GZ-y)      # 正面図の点（本人の左は、絵の右）
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'airobo_parts.py')).read())
if __name__ == '__main__':
    reset(); textures(); build()
    n = {}
    for o in OUT: n.setdefault(o.name.split('.')[0].split('_')[0], []).append(o)
    for k, L in n.items():
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in L]; bpy.context.view_layer.objects.active = L[0]
        if len(L) > 1: bpy.ops.object.join()
        L[0].name = L[0].data.name = 'P_'+k
    mat = bpy.data.materials.new('airobo'); mat.use_nodes = True; nt = mat.node_tree; bs = nt.nodes['Principled BSDF']
    for fn, slot in (('color.jpg', 'Base Color'), ('rough.jpg', 'Roughness'), ('normal.png', 'Normal')):
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{ROOT}/art/tex/airobo_{fn}')
        if slot != 'Base Color': t.image.colorspace_settings.name = 'Non-Color'
        if slot == 'Normal': q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], bs.inputs[slot])
        else: nt.links.new(t.outputs[0], bs.inputs[slot])
    bs.inputs['Metallic'].default_value = .45; tot = 0
    for o in bpy.data.objects:
        if o.type == 'MESH':
            o.data.materials.clear(); o.data.materials.append(mat); [setattr(p, 'material_index', 0) for p in o.data.polygons]; o.data.calc_loop_triangles(); tot += len(o.data.loop_triangles)
    print('三角形', tot, {o.name: len(o.data.loop_triangles) for o in bpy.data.objects if o.type == 'MESH'}); bpy.ops.wm.save_as_mainfile(filepath=f'{os.environ["WORK"]}/mob_airobo.blend')
