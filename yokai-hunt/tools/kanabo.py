"""赤鬼の金棒（全長1.95m）。握りの中心が原点、先端が +Z。"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); rng = np.random.default_rng(2)
iron = pbr('kanabo', (.055, .046, .042), .85, .55); wrap = pbr('wrap', (.10, .065, .04), 0, .9); red = pbr('thread', (.30, .02, .018), 0, .8)
ring = lambda r, z, n=8, tw=0: [(r*math.cos(2*math.pi*i/n+tw), r*math.sin(2*math.pi*i/n+tw), z) for i in range(n)]
p = [sweep('Bar', [ring(r, z) for z, r in ((-.24, .034), (.18, .036), (.24, .046), (.55, .062), (1.1, .083), (1.60, .098), (1.66, .096), (1.71, .072))], iron, smooth=False)]
for z in (.24, .92, 1.52): p.append(sweep('Band', [ring(np.interp(z, (.24, 1.6), (.054, .106))*s, z+dz) for s, dz in ((.95, -.025), (1.04, -.02), (1.04, .02), (.95, .025))], iron, smooth=False))
for i in range(9):
    z = .62+i*.105
    if abs(z-.92) < .04: continue
    for k in range(8):
        a = 2*math.pi*(k+.5)/8; r = np.interp(z, (.55, 1.6), (.056, .091)); c = Vector((math.cos(a), math.sin(a), 0)); u = Vector((-math.sin(a), math.cos(a), 0)); L = .034*rng.uniform(.6, 1.15)
        p.append(sweep('Stud', [[Vector((0, 0, z))+c*(r+h)+(u*math.cos(t)+Vector((0, 0, 1))*math.sin(t))*q for t in (2*math.pi*j/6 for j in range(6))] for h, q in ((-.01, .021), (L*.55, .016), (L, .005))], iron))
p.append(sweep('Wrap', [ring(.039+.004*math.sin(j*2.1), -.20+j*.0125, 10) for j in range(31)], wrap)); p.append(sweep('Pommel', [ring(r, z, 10) for r, z in ((.02, -.285), (.05, -.27), (.05, -.235), (.034, -.22))], iron))
for j in range(3): p.append(sweep('Thread', [[Vector((.042*math.cos(a), .042*math.sin(a), .19+.01*j+.006*math.sin(a*2)))+Vector((.005*math.cos(t)*math.cos(a), .005*math.cos(t)*math.sin(a), .005*math.sin(t))) for t in (0, 2.1, 4.2)] for a in np.linspace(0, 6.283, 20)], red, cap=False))
import bmesh
for o in p:
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
print('三角形', tris(p)); export(p, f'{ROOT}/art/mesh/kanabo.glb'); bpy.ops.wm.save_as_mainfile(filepath=os.environ['WORK']+'/kanabo.blend')
