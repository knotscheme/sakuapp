"""閉じた形の面の向きを、外へそろえる。Roblox は裏の面を描かないので、逆だと中が透けて見える"""
import bmesh
def outward(o):
    bm = bmesh.new(); bm.from_mesh(o.data); key = lambda v: (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5)); E = {}; seen = set(); n = 0
    for f in bm.faces:
        k = [key(v) for v in f.verts]
        for a, b in zip(k, k[1:]+k[:1]): E.setdefault((a, b) if a < b else (b, a), []).append(f)
    N = {}
    for l in E.values():
        for f in l: N.setdefault(f, []).append(l)
    for f in bm.faces:
        if f in seen: continue
        st = [f]; seen.add(f); isl = []
        while st:
            g = st.pop(); isl.append(g)
            for l in N[g]:
                for h in l:
                    if h not in seen: seen.add(h); st.append(h)
        if not all(len(l) == 2 for g in isl for l in N[g]): continue      # 開いた面は、作った側が決める
        c = isl[0].calc_center_median(); v = sum((g.calc_center_median()-c).dot(g.normal)*g.calc_area() for g in isl)
        if v < 0: n += len(isl); bmesh.ops.reverse_faces(bm, faces=isl)
    if n: bm.to_mesh(o.data)
    bm.free(); return n
