"""刃が鞘からはみ出していないかを測る。python tools/sword_fit.py 名
鞘の口〜石突きの間で、刃の点が鞘の底（+x）より下に出ていないか、横（y）で鞘の壁を破っていないか"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils.bvhtree import BVHTree
n = sys.argv[1]; reset(); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/rbx/sw_{n}.glb'); O = {o.name: o for o in bpy.data.objects if o.type == 'MESH'}
g = lambda o: np.array([o.matrix_world @ v.co for v in o.data.vertices]); B, H = g(O['Blade']), g(O['Sheath']); ax = int(np.argmax(np.ptp(H, 0)))
b = BVHTree.FromPolygons([tuple(p) for p in H], [tuple(f.vertices) for f in O['Sheath'].data.polygons]); w = [int(np.argmin(np.ptp(H, 0)))]; dn = [i for i in range(3) if i not in (ax, w[0])][0]; print('軸', ax, dn, w[0])
z0, z1 = H[:, ax].min()+.004, H[:, ax].max()-.03; P = B[(B[:, ax] > z0) & (B[:, ax] < z1)]; bad = {}
from mathutils import Vector
for name, i, sg in (('下', dn, 1), ('下(逆)', dn, -1)):      # 刃の点から下へ線を引き、鞘に当たらなければ、はみ出し
    d = Vector([0]*3); d[i] = sg; bad[name] = sum(b.ray_cast(Vector(p), d)[0] is None and b.ray_cast(Vector(p), -d)[0] is not None for p in P)      # 背の側には鞘があるのに、底の側に無い
E = [(e.vertices[0], e.vertices[1]) for e in O['Blade'].data.edges]; hit = []
for i, j in E:
    p, q = Vector(B[i]), Vector(B[j]); d = q-p
    if d.length > 1e-6:
        h = b.ray_cast(p, d.normalized(), d.length)[0]
        if h is not None: hit.append(tuple(round(float(c), 3) for c in h))
print(n, '点', len(P), '底から出た点', bad, '壁を破った辺', len(hit), hit[:12])
d = Vector([0]*3); d[dn] = 1; Q = [p for p in P if b.ray_cast(Vector(p), d)[0] is None and b.ray_cast(Vector(p), -d)[0] is not None]
for p in Q[:24]:      # その場所の鞘の、いちばん底の線との差
    k = np.abs(H[:, ax]-p[ax]) < .02; print('点', np.round(p, 3), '鞘の底', round(float(H[k, dn].max()), 3))
