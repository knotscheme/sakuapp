"""コスチュームの 3D部品づくり（Blender の bpy を つかう）。座標は Roblox と おなじ：X=みぎ, Y=うえ, -Z=まえ、単位 スタッド"""
import bpy, bmesh, math, random
from mathutils import Vector as V, Matrix, Euler
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

# R15 の 標準の からだ（中心と 大きさ）
CENTER = {'Head': (0, 1.586, 0), 'UpperTorso': (0, .2, 0), 'LowerTorso': (0, -.8, 0), 'RightUpperArm': (1.5, .369, 0), 'RightLowerArm': (1.5, -.224, 0), 'RightHand': (1.5, -.85, 0),
          'RightUpperLeg': (.5, -1.421, 0), 'RightLowerLeg': (.5, -2.201, 0), 'RightFoot': (.5, -2.85, 0)}
SIZE = {'Head': (1.159, 1.182, 1.161), 'UpperTorso': (1.943, 1.698, 1.004), 'LowerTorso': (1.991, .401, 1.004), 'RightUpperArm': (1.001, 1.242, 1.002), 'RightLowerArm': (1.001, 1.118, 1.002),
        'RightHand': (.984, .316, 1.028), 'RightUpperLeg': (.993, 1.363, .973), 'RightLowerLeg': (.993, 1.301, .973), 'RightFoot': (1.009, .312, 1.001)}
JOINT = {'Head': (0, 1.05, 0), 'UpperTorso': (0, -.6, 0), 'RightUpperArm': (1, .79, 0), 'RightLowerArm': (1.5, .03, 0), 'RightHand': (1.5, -.74, 0),
         'RightUpperLeg': (.5, -.95, 0), 'RightLowerLeg': (.5, -1.83, 0), 'RightFoot': (.5, -2.77, 0)}
HEAD, CHEST, HIP, UA, LA, HAND, UL, LL, FOOT = CENTER.keys()
WING = 'RightWing'; CENTER[WING] = CENTER[CHEST]   # つばさ：むねに つくが、はばたく ので べつの 部品


def rgb(h):
    h = h.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c)


class Kit:
    def __init__(s, seed=1):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s.objs = {}   # part -> [object]
        s.neon = {}
        s.rnd = random.Random(seed)

    # ---------- もと
    def add(s, part, bm, col, kind='skin', flat=False, neon=False, bevel=0, seg=1):
        me = bpy.data.meshes.new('m'); bm.normal_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(o)
        if bevel:
            m = o.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(32)
            s.apply(o)
        me = o.data
        for p in me.polygons: p.use_smooth = not flat
        if not flat: me.set_sharp_from_angle(angle=math.radians(38 if bevel else 62))
        o['kind'] = kind; s.paint(o, col)
        (s.neon if neon else s.objs).setdefault(part, []).append(o)
        return o

    def apply(s, o):
        dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = me

    def paint(s, o, col):
        me = o.data
        a = me.color_attributes.get('Col') or me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        for p in me.polygons:
            if callable(col) and p.use_smooth and not o.get('face'):   # なめらかな 面は 頂点ごと
                for li in p.loop_indices: v = me.vertices[me.loops[li].vertex_index]; a.data[li].color = (*col(v.co, v.normal)[:3], 1)
                continue
            c = col(p.center, p.normal) if callable(col) else (1, 1, 1) if col == 1 else col
            for li in p.loop_indices: a.data[li].color = (*c[:3], 1)

    # ---------- かたち
    def loft(s, part, secs, col, kind='skin', seg=18, sub=3, arc=None, th=0, **k):
        """secs: (y, rx, rz, cx, cz, n) の だんめんを なめらかに つなぐ。arc=(a0,a1) 度（0=みぎ, 90=まえ）で 板に なる"""
        secs = [tuple(x) + (0, 0, 2.0)[len(x) - 3:] if len(x) < 6 else tuple(x) for x in secs]
        rings = []
        for i in range(len(secs) - 1):
            p0, p1, p2, p3 = secs[max(0, i - 1)], secs[i], secs[i + 1], secs[min(len(secs) - 1, i + 2)]
            for j in range(sub):
                t = j / sub
                rings.append([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)])
        rings.append(list(secs[-1]))
        bm = bmesh.new(); full = arc is None; a0, a1 = arc or (0, 360); n = seg if full else seg + 1; R = []
        for y, rx, rz, cx, cz, e in rings:
            row = []
            for j in range(n):
                a = math.radians(a0 + (a1 - a0) * j / seg); c, sn = math.cos(a), math.sin(a)
                q = 2 / max(1.2, e); x = math.copysign(abs(c) ** q, c) * max(rx, .001); z = -math.copysign(abs(sn) ** q, sn) * max(rz, .001)
                row.append(bm.verts.new((cx + x, y, cz + z)))
            R.append(row)
        for a, b in zip(R, R[1:]):
            for j in range(seg if full else seg):
                bm.faces.new((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]))
        if full:
            bm.faces.new(R[0]); bm.faces.new(R[-1])
        elif th:
            bm.normal_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            c = V((0, 0, 0))
            f0 = bm.faces[:][len(bm.faces) // 2] if False else list(bm.faces)[len(bm.faces) // 2]
            mid = rings[len(rings) // 2]
            if f0.normal.dot(f0.calc_center_median() - V((mid[3], f0.calc_center_median().y, mid[4]))) < 0:
                for f in bm.faces: f.normal_flip()
            bm.normal_update(); vs = list(bm.verts); nm = {v: v.normal.copy() for v in vs}; up = {v: bm.verts.new(v.co + nm[v] * th) for v in vs}
            fs = list(bm.faces); bd = [e for e in bm.edges if len(e.link_faces) == 1]
            for f in fs: bm.faces.new([up[v] for v in f.verts])
            for e in bd:
                u, w = e.verts; bm.faces.new((u, w, up[w], up[u]))
            bm.verts.index_update()
        return s.add(part, bm, col, kind, **k)

    def ball(s, part, c, r, col, kind='skin', rot=None, u=14, v=9, **k):
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1)
        r = (r, r, r) if isinstance(r, (int, float)) else r
        M = Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*r, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'X')
        bm.transform(M); return s.add(part, bm, col, kind, **k)

    def box(s, part, c, size, col, kind='metal', rot=None, bevel=.04, seg=2, taper=1, **k):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            if v.co.y > 0: v.co.x *= taper; v.co.z *= taper
        M = Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*size, 1))
        bm.transform(M); return s.add(part, bm, col, kind, bevel=bevel, seg=seg, **k)

    def tube(s, part, pts, r, col, kind='skin', seg=6, flatz=1, **k):
        """pts を とおる くだ。r は 数か [数…]（先を 0 に すると とがる）"""
        pts = [V(p) for p in pts]; n = len(pts); rs = r if isinstance(r, (list, tuple)) else [r] * n
        bm = bmesh.new(); R = []; up = None
        for i, p in enumerate(pts):
            d = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
            if up is None: up = V((0, 0, 1)) if abs(d.z) < .8 else V((1, 0, 0))
            x = d.cross(up).normalized(); up = x.cross(d).normalized()
            R.append([bm.verts.new(p + (x * math.cos(a) + up * math.sin(a) * flatz) * max(.004, rs[i])) for a in [2 * math.pi * j / seg for j in range(seg)]])
        for a, b in zip(R, R[1:]):
            for j in range(seg): bm.faces.new((a[j], a[(j + 1) % seg], b[(j + 1) % seg], b[j]))
        bm.faces.new(R[0]); bm.faces.new(R[-1])
        return s.add(part, bm, col, kind, **k)

    def horn(s, part, base, tip, r, col, kind='skin', bend=(0, 0, 0), n=5, seg=6, tipr=.0, **k):
        a, b, m = V(base), V(tip), V(bend); P = []
        for i in range(n + 1):
            t = i / n; P.append(a.lerp(b, t) + m * (4 * t * (1 - t)))
        return s.tube(part, P, [r * (1 - t / n) ** .8 + tipr for t in range(n + 1)], col, kind, seg=seg, **k)

    def gem(s, part, base, d, ln, r, col, kind='crystal', n=5, neon=False):
        """とがった 結晶"""
        d = V(d).normalized(); u = d.orthogonal().normalized(); w = d.cross(u); b = V(base); bm = bmesh.new(); ph = s.rnd.random() * 6
        ring = lambda q, rr: [bm.verts.new(b + d * q + (u * math.cos(ph + 2 * math.pi * j / n) + w * math.sin(ph + 2 * math.pi * j / n)) * rr) for j in range(n)]
        A, B, T = ring(-ln * .12, r * .72), ring(ln * (.55 + s.rnd.random() * .15), r), bm.verts.new(b + d * ln + u * r * (s.rnd.random() - .5) * .7)
        for j in range(n): bm.faces.new((A[j], A[(j + 1) % n], B[(j + 1) % n], B[j])); bm.faces.new((B[j], B[(j + 1) % n], T))
        bm.faces.new(A); return s.add(part, bm, col, kind, flat=True, neon=neon)

    def rock(s, part, c, r, col, kind='rock', npts=16, bevel=.035, rot=None):
        bm = bmesh.new(); r = (r, r, r) if isinstance(r, (int, float)) else r; g = math.pi * (3 - 5 ** .5); ph = s.rnd.random() * 6
        for i in range(npts):
            y = 1 - 2 * (i + .5) / npts; q = (1 - y * y) ** .5; a = g * i + ph; v = V((math.cos(a) * q, y, math.sin(a) * q))
            v = V([math.copysign(abs(t) ** .72, t) for t in v]) * (.86 + s.rnd.random() * .26); bm.verts.new(v)
        h = bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[x for x in h['geom_interior'] if isinstance(x, bmesh.types.BMVert)], context='VERTS')
        bmesh.ops.dissolve_limit(bm, angle_limit=.28, verts=bm.verts, edges=bm.edges)
        M = Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Diagonal((*r, 1)); bm.transform(M)
        return s.add(part, bm, col, kind, bevel=bevel)

    def slab(s, part, pts, th, col, kind='metal', M=None, bevel=.03, seg=2, **k):
        """XY 平面の 多角形 pts を 厚み th の 板に。M で おく"""
        bm = bmesh.new(); A = [bm.verts.new((x, y, -th / 2)) for x, y in pts]; B = [bm.verts.new((x, y, th / 2)) for x, y in pts]; n = len(pts)
        bm.faces.new(A[::-1]); bm.faces.new(B)
        for j in range(n): bm.faces.new((A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]))
        if M: bm.transform(M)
        return s.add(part, bm, col, kind, bevel=bevel, seg=seg, **k)

    def ring(s, part, c, R, r, col, kind='metal', rot=None, seg=20, rs=6, ry=1, **k):
        bm = bmesh.new(); L = []
        for i in range(seg):
            a = 2 * math.pi * i / seg; L.append([bm.verts.new(((R + r * math.cos(b)) * math.cos(a), r * math.sin(b) * ry, (R + r * math.cos(b)) * math.sin(a))) for b in [2 * math.pi * j / rs for j in range(rs)]])
        for i in range(seg):
            for j in range(rs): bm.faces.new((L[i][j], L[i][(j + 1) % rs], L[(i + 1) % seg][(j + 1) % rs], L[(i + 1) % seg][j]))
        M = Matrix.Translation(V(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix()); bm.transform(M)
        return s.add(part, bm, col, kind, **k)

    # ---------- まとめる
    def fuse(s, part, tris=900, vox=.04, smooth=3, kind=None):
        """いままでの 部品を ねんどの ように 1つに なじませる"""
        L = s.objs.get(part, []);
        if not L: return
        kd_n = sum(len(o.data.polygons) for o in L); kd = KDTree(kd_n); cols = []
        for o in L:
            at = o.data.color_attributes['Col'].data
            for p in o.data.polygons: kd.insert(p.center, len(cols)); cols.append(tuple(at[p.loop_indices[0]].color[:3]))
        kd.balance(); k = kind or L[0]['kind']; o = s.join(L)
        m = o.modifiers.new('r', 'REMESH'); m.mode = 'VOXEL'; m.voxel_size = vox
        m = o.modifiers.new('s', 'SMOOTH'); m.factor = .5; m.iterations = smooth
        s.apply(o); n = len(o.data.polygons) * 2
        m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1, tris / n); m.use_symmetry = part in (HEAD, CHEST, HIP); m.symmetry_axis = 'X'
        s.apply(o)
        for p in o.data.polygons: p.use_smooth = True
        s.paint(o, lambda c, nn: cols[kd.find(c)[1]]); o['kind'] = k; s.objs[part] = [o]; return o

    def join(s, L):
        if len(L) == 1: return L[0]
        with bpy.context.temp_override(active_object=L[0], object=L[0], selected_objects=L, selected_editable_objects=L): bpy.ops.object.join()
        return L[0]

    def surf(s, part, idx=None):
        L = s.objs[part]; L = L if idx is None else [L[idx]]; vs, fs = [], []
        for o in L:
            b = len(vs); vs += [v.co.copy() for v in o.data.vertices]; fs += [[b + i for i in p.vertices] for p in o.data.polygons]
        return BVHTree.FromPolygons(vs, fs)

    def vein(s, part, pts, r, col, neon=True, lift=.0, sub=4, taper=True, kind='skin', bvh=None, seg=4):
        """体の 表面に そって はしる すじ（光る もよう）"""
        b = bvh or s.surf(part); P = []
        for i in range(len(pts) - 1):
            for j in range(sub): P.append(V(pts[i]).lerp(V(pts[i + 1]), j / sub))
        P.append(V(pts[-1])); Q = []
        for p in P:
            c, n, _, _ = b.find_nearest(p); Q.append(c + n * lift)
        m = len(Q) - 1; rs = [r * ((min(1, 4 * i / m, 4 * (m - i) / m) * .85 + .15) if taper else 1) for i in range(m + 1)]
        return s.tube(part, Q, rs, col, kind, seg=seg, neon=neon)
