"""武器を配列で保存（プレビュー用）"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
for w in ('katana', 'kanabo', 'saya'):
    bpy.ops.wm.open_mainfile(filepath=f'{os.environ["WORK"]}/{w}.blend'); V, F, C, b = [], [], [], 0
    for o in bpy.data.objects:
        if o.type != 'MESH': continue
        m = o.data; m.calc_loop_triangles(); V.append(np.array([v.co for v in m.vertices])); F.append(np.array([t.vertices for t in m.loop_triangles])+b); b += len(m.vertices)
        q = np.array(m.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value[:3])**.4545*255
        if o.name.startswith('Blade'): c = np.tile([[165., 172, 180]], (len(m.vertices), 1)); x = V[-1][:, 0]; c[np.arange(len(c)) % 6 == 0] = 235
        else: c = np.tile(q[None], (len(m.vertices), 1))
        C.append(c)
    np.savez(f'{os.environ["WORK"]}/{w}_np.npz', V=np.concatenate(V), F=np.concatenate(F).astype(np.int32), C=np.concatenate(C))
