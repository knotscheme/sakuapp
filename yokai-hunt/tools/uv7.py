"""小物の多い妖怪の、絵の割り付け。肌は紙面の上 3/4 を一人で使い、縄・藻・貝などの小片は、似た大きさどうしで同じ場所を分け合う。make_mob.py から使う"""
import os, bpy, numpy as np
from mathutils import Matrix
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
DENS = dict(umibozu=dict(Rope=1., Net=.55, Chain=.9, Weed=.75, Barn=1.5, Hole=.5, Float=.8, Plank=1.1, Water=.62, Foam=.6)); GRP = dict(Rope=26, Net=8, Chain=4, Weed=30, Barn=9, Hole=2, Float=4, Plank=10, Water=22, Foam=5); LOW = .34
TILE = dict(Rope=[(.004+i*.098, .003, .094, .094) for i in range(3)], Plank=[(.300+i*.233, .003, .229, .094) for i in range(3)]); FLOOR = .100      # 一番下の帯：縄と板の、繰り返し巻く絵。(左, 下, 幅, 高さ)


def smart(objs, margin):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=margin, area_weight=.2); bpy.ops.object.mode_set(mode='OBJECT')


def read(o):
    me = o.data; me.calc_loop_triangles(); L = len(me.loops); u = np.empty(L*2, np.float32); me.uv_layers[0].data.foreach_get('uv', u); vi = np.empty(L, np.int32); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); t = np.empty(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get('loops', t); return u.reshape(-1, 2).astype(float), vi, co.reshape(-1, 3), t.reshape(-1, 3)


write = lambda o, u: o.data.uv_layers[0].data.foreach_set('uv', u.astype(np.float32).ravel())


def layout(n, objs):
    Z = np.load(f'{os.environ["WORK"]}/umi_tile.npz')
    for o in [o for o in objs if o.name in TILE]:      # 縄は、周り→横・長さ→縦。板は、周り→縦・長さ→横
        q, k = Z[o.name], Z[o.name+'K']; B = np.array(TILE[o.name])[k]; q = q if o.name == 'Rope' else q[:, ::-1]
        if not o.data.uv_layers: o.data.uv_layers.new()
        assert len(q) == len(o.data.loops), (o.name, len(q), len(o.data.loops)); write(o, B[:, :2]+q*B[:, 2:])
    D = DENS[n]; skin = [o for o in objs if o.name not in D]; prop = [o for o in objs if o.name in D and o.name not in TILE]; big = {o.name: q for o in skin for q in [dict(Head=1.5, Lid=1.5, Eye=1.3, Lantern=1.35, Glass=1.1).get(o.name)] if q}      # 顔と灯籠は、細かく描く（割り付けの間だけ大きくする）
    for o in skin:
        if o.name in big: o.data.transform(Matrix.Scale(big[o.name], 4))
    smart(skin, .0035)
    for o in skin:
        if o.name in big: o.data.transform(Matrix.Scale(1/big[o.name], 4))
    for o in skin: u = read(o)[0]; u[:, 1] = LOW+.004+u[:, 1]*(1-LOW-.004); write(o, u)
    R = []      # 型の四角：(幅, 高さ, [(部品, 頂点, 正規化した座標)])
    for o in prop:
        smart([o], .0); u, vi, co, t = read(o); key = np.unique(np.c_[vi, np.round(u*8192)], axis=0, return_inverse=True)[1].ravel(); e = np.r_[np.c_[key[t[:, 0]], key[t[:, 1]]], np.c_[key[t[:, 1]], key[t[:, 2]]]]; m = key.max()+1; lab = connected_components(coo_matrix((np.ones(len(e)), e.T), shape=(m, m)))[1][key]; k = lab.max()+1
        a3 = np.linalg.norm(np.cross(co[vi[t[:, 1]]]-co[vi[t[:, 0]]], co[vi[t[:, 2]]]-co[vi[t[:, 0]]]), axis=1).sum(); q = u[t]; d1, d2 = q[:, 1]-q[:, 0], q[:, 2]-q[:, 0]; a2 = np.abs(d1[:, 0]*d2[:, 1]-d1[:, 1]*d2[:, 0]).sum(); u = u*np.sqrt(a3/a2)      # 妖怪の寸法に戻す
        lo = np.full((k, 2), 1e9); hi = -lo; np.minimum.at(lo, lab, u); np.maximum.at(hi, lab, u); w = hi-lo; flip = w[:, 1] > w[:, 0]; u = u-lo[lab]; u[flip[lab]] = u[flip[lab]][:, ::-1]*[1, 1]; w[flip] = w[flip][:, ::-1]; w = np.maximum(w, .3); g = np.log(w); C = g[np.argsort(g.sum(1))[np.linspace(0, k-1, min(GRP[o.name], k)).astype(int)]]
        big = np.argsort(-w.prod(1))[:max(1, GRP[o.name]//4)]; C[:len(big)] = g[big]
        for _ in range(25): c = np.argmin(((g[:, None]-C[None])**2).sum(2), 1); C = np.array([g[c == j].mean(0) if (c == j).any() else C[j] for j in range(len(C))])
        out = np.zeros_like(u)
        for j in np.unique(c):
            wj = np.exp(C[j]); i = np.flatnonzero(c[lab] == j); out[i] = u[i]/w[lab[i]]; R.append([*(wj*D[o.name]), o, i])
        o['uv7'] = 0; prop_uv[o.name] = out
    R.sort(key=lambda r: -r[1])
    def pack(s, pad=3/2048):      # 棚に並べる
        x = y = h = 0.; P = []
        for w, v, *_ in R:
            w, v = max(w*s, 2/2048)+pad, max(v*s, 2/2048)+pad
            if w > 1: return None
            if x+w > 1: x, y, h = 0., y+h, 0.
            if y+v > LOW-FLOOR: return None
            P.append((x+pad/2, y+FLOOR+pad/2, w-pad, v-pad)); x += w; h = max(h, v)
        return P
    a, b = 0., .02
    for _ in range(30): s = (a+b)/2; a, b = (s, b) if pack(s) else (a, s)
    for (x, y, w, v), (_, _, o, i) in zip(pack(a), R): q = prop_uv[o.name]; q[i] = q[i]*[w, v]+[x, y]
    for o in prop: write(o, prop_uv[o.name])
    [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active = objs[0]; print('割り付け：型', len(R), '小物の細かさ', round(a*1024, 2), '画素/単位')


prop_uv = {}
