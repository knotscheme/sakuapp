"""マント・マフラー・腰布を 何段かに 切りわける（ゲームの 中で 段ごとに おくれて ゆれる：ClothFX）。やきこみは そのまま つかう。
使い方: python3 cloth.py 出力フォルダ キャラ=もとの.blend …   → 出力/キャラ.glb（かえる 部品だけ）.json .blend"""
import bpy, bmesh, json, math, os, shutil, sys
from mathutils import Matrix, Vector as V
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))); QI = Q.inverted()
CEN = {'UpperTorso': V((0, .2, 0)), 'LowerTorso': V((0, -.8, 0))}


def kind(part, lo, hi):
    """この かたまりは ゆれる 布か → (しゅるい, 段の かず)"""
    w, h, d = hi - lo
    if part == 'UpperTorso':
        if d > 1.8 and w < 1 and h < 2: return 's', 6          # マフラーの はし
        if w > 2 and h > 2 and lo.z > .3 and hi.y < 1.2: return 'c', 7   # マント
    elif h > .82 and w < 1.45 and d < .5:
        if hi.z < -.3: return 'f', 3                           # まえの 布
        if lo.z > .3: return 'b', 4                            # うしろの 布・リボン
    return None


def islands(me):
    adj = [[] for _ in me.vertices]; seen = [False] * len(adj); out = []
    for e in me.edges: a, b = e.vertices; adj[a].append(b); adj[b].append(a)
    for i in range(len(adj)):
        if seen[i]: continue
        st, L = [i], []; seen[i] = True
        while st:
            v = st.pop(); L.append(v)
            for w in adj[v]:
                if not seen[w]: seen[w] = True; st.append(w)
        X = [me.vertices[v].co for v in L]; out.append((set(L), V([min(q[k] for q in X) for k in range(3)]), V([max(q[k] for q in X) for k in range(3)])))
    return out


def part_of(o, verts, nm):
    """verts だけの うつし"""
    n = o.copy(); n.data = o.data.copy(); n.name = n.data.name = nm; bpy.context.collection.objects.link(n)
    bm = bmesh.new(); bm.from_mesh(n.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in verts], context='VERTS'); bm.to_mesh(n.data); bm.free(); return n


def normals(n, src):
    """切り口で 影が かわらない よう、もとの むきを うつす"""
    m = n.modifiers.new('n', 'DATA_TRANSFER'); m.object = src; m.use_loop_data = True; m.data_types_loops = {'CUSTOM_NORMAL'}; m.loop_mapping = 'POLYINTERP_NEAREST'
    with bpy.context.temp_override(object=n, active_object=n, selected_objects=[n]): bpy.ops.object.modifier_apply(modifier=m.name)


def run(out, name, src):
    bpy.ops.wm.open_mainfile(filepath=src); final, info = [], []
    def note(o, part, **k):
        c = [v.co for v in o.data.vertices]; lo = V([min(q[i] for q in c) for i in range(3)]); hi = V([max(q[i] for q in c) for i in range(3)])
        final.append(o); info.append(dict(part=part, name=o.name, neon=False, tris=sum(len(p.vertices) - 2 for p in o.data.polygons), off=[round(x, 4) for x in (lo + hi) / 2 - CEN[part]], size=[round(x, 4) for x in hi - lo], **k))
    for part in CEN:
        o = bpy.data.objects.get(part)
        if not o: continue
        o.data.transform(QI); I = islands(o.data); C = [(k, a, b, L) for L, a, b in I if (k := kind(part, a, b))]
        if not C: o.data.transform(Q); continue
        L_ = []                       # おなじ ところの 布は ひとつに
        for (k, n), a, b, L in sorted(C, key=lambda c: -(c[2] - c[1]).length):
            for g in L_:
                if g[0] == k and all(min(b[i], g[3][i]) - max(a[i], g[2][i]) > .6 * (b[i] - a[i]) for i in (0, 1)) and k in 'fb': g[4] |= L; break
            else: L_.append([k, n, a, b, set(L)])
        used = set()
        for g in L_:                  # 布に のった ふち・もよう
            if g[0] in 'fb':
                for L, a, b in I:
                    if not L & g[4] and all(a[i] > g[2][i] - .06 and b[i] < g[3][i] + .06 for i in range(3)): g[4] |= L
            used |= g[4]
        for gi, (k, n, a, b, L) in enumerate(L_):
            id_ = f'{k}{gi}'; full = part_of(o, L, 'full'); vs = [v.co for v in full.data.vertices]
            ax = 2 if k == 's' else 1; s_ = 1 if k == 's' else -1; srt = sorted(vs, key=lambda q: q[ax] * s_); m_ = max(4, len(srt) // 12); r0 = sum(srt[:m_], V()) / m_; r1 = sum(srt[-m_:], V()) / m_
            d = r1 - r0; d.x = 0; d.normalize(); t = [v.dot(d) for v in vs]; t0, t1 = min(t), max(t); st = (t1 - t0) / n; ov = min(.09, st * .22); H = []
            for i in range(n + 1):    # 段の さかいめの まんなか
                bm = bmesh.new(); bm.from_mesh(full.data); p = d * (t0 + st * min(max(i, .02), n - .06)); r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=p, plane_no=d); c = [e for e in r['geom_cut'] if isinstance(e, bmesh.types.BMVert)]
                q = [sum((x.co for x in c), V())] if c else [p]; lo = V([min(x.co[j] for x in c) for j in range(3)]) if c else p; hi = V([max(x.co[j] for x in c) for j in range(3)]) if c else p; H.append((lo + hi) / 2); bm.free()
            if k in 'cf':             # すその やぶれで まんなかが よこに ずれない ように
                for h in H: h.x = H[0].x
            for i in range(n):
                u = part_of(full, set(range(len(full.data.vertices))), f'Cloth_{id_}_{i}'); bm = bmesh.new(); bm.from_mesh(u.data)
                for pl, sg in ((t0 + st * i - (ov if i else 1), -1), (t0 + st * (i + 1) + (0 if i < n - 1 else 1), 1)): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=d * pl, plane_no=d * sg, clear_outer=True)
                bm.to_mesh(u.data); bm.free(); normals(u, full)
                if not u.data.polygons: print('EMPTY', name, u.name); bpy.data.objects.remove(u); continue
                note(u, part, cloth=id_, seg=i, hinge=[round(x, 4) for x in H[i] - CEN[part]], tip=[round(x, 4) for x in H[i + 1] - CEN[part]])
            bpy.data.objects.remove(full); print(' ', name, part, id_, 'n', n, 'len', round(t1 - t0, 2), 'verts', len(L), 'dir', [round(x, 2) for x in d])
        keep = set(range(len(o.data.vertices))) - used; base = part_of(o, keep, part + '_tmp'); normals(base, o) if o.data.has_custom_normals else 0; bpy.data.objects.remove(o); base.name = base.data.name = part; note(base, part)
    bpy.ops.object.select_all(action='DESELECT')
    # 確認用の blend：ほかの 部品も そのまま
    for o in final: o.data.transform(Q); o.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=f'{out}/{name}.blend'); sd = os.path.dirname(src); J = json.load(open(src[:-5] + 'json')); new = {p['name']: p for p in info}
    J['pieces'] = [new.pop(p['name'], p) for p in J['pieces']] + list(new.values()); json.dump(J, open(f'{out}/{name}.json', 'w'), indent=0); shutil.copy(src[:-5] + 'png', f'{out}/{name}.png'); json.dump(info, open(f'{out}/{name}.cloth', 'w'), indent=0)
    for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); o.data.materials.clear()
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_apply=False, export_yup=True, export_animations=False); print(name, 'pieces', len(info), 'tris', sum(p['tris'] for p in info))


if __name__ == '__main__':
    for a in sys.argv[2:]: n, s = a.split('='); run(sys.argv[1], n, s)
