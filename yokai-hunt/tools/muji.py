"""肌・口・赤い布を、絵の無い無地の網に分ける。送る質感の絵に、肌や赤の切れ端が一つも残らない（審査で、体の一部に見間違えられないように）。
rbx_mob.py から muji.wakeru(名, 網) で使う。色は server/World.luau の MUJI で付ける。書き出した後に muji.kesu(名, 残りの網) で、使わなくなった切れ端を絵から消す"""
import os, bpy, bmesh, cv2, numpy as np
from npc8_shape import P8
R_ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def wakeru(n, ms):
    im = cv2.GaussianBlur(cv2.imread(f'{R_}/art/tex/{n}_color.jpg'), (5, 5), 0).astype(float); T = im.shape[0]; out = []
    for o in ms:
        nm = o.name.split('.')[0]; u = np.empty(len(o.data.loops)*2); o.data.uv_layers.active.data.foreach_get('uv', u); q = u.reshape(-1, 3, 2); w = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4]], float); w /= w.sum(1, keepdims=True)
        p = np.einsum('kj,fjc->fkc', w, q); c = im[((1-p[..., 1])*T).astype(int).clip(0, T-1), (p[..., 0]*T).astype(int).clip(0, T-1)]; b, g, r = np.moveaxis(c, 2, 0)
        hada = ((r-b > 38) & (r > 118) & (r > g+14)).mean(1) >= .5; k = np.zeros(len(q), int)
        if nm in ('HandL', 'HandR'): k[:] = 1
        elif nm == 'Head': k[c.mean((1, 2)) > 88] = 1; X, Y, Z = np.moveaxis(np.array([(o.matrix_world @ f.center) for f in o.data.polygons])/P8[n]['H'], 1, 0); d = Z-P8[n]['mouth']; k[(k == 1) & ((X/13.5)**2+(d/2.7)**2 < 1) & (Y < -40)] = 2; print('頭', X.min(), X.max(), Y.min(), Y.max(), Z.min(), Z.max())
        elif nm in ('ArmL', 'ArmR'): k[hada] = 1
        elif nm == 'Body': k[hada & (np.array([(o.matrix_world @ f.center).z for f in o.data.polygons])/P8[n]['H'] > 740)] = 1      # 胸元
        elif nm == 'Obi': k[:] = 3
        print(nm, np.bincount(k, minlength=4)); out.append((o, k))
    parts = {}; keep = []
    for o, k in out:
        for i in (1, 2, 3):
            if not (k == i).any(): continue
            d = o.copy(); d.data = o.data.copy(); bpy.context.collection.objects.link(d); B = bmesh.new(); B.from_mesh(d.data); B.faces.ensure_lookup_table(); bmesh.ops.delete(B, geom=[B.faces[j] for j in np.nonzero(k != i)[0]], context='FACES'); B.to_mesh(d.data); B.free(); parts.setdefault(i, []).append(d)
        if (k == 0).any():
            B = bmesh.new(); B.from_mesh(o.data); B.faces.ensure_lookup_table(); bmesh.ops.delete(B, geom=[B.faces[j] for j in np.nonzero(k != 0)[0]], context='FACES'); B.to_mesh(o.data); B.free(); keep.append(o)
        else: bpy.data.objects.remove(o)
    r = []
    for i, l in parts.items():
        bpy.ops.object.select_all(action='DESELECT'); [x.select_set(True) for x in l]; bpy.context.view_layer.objects.active = l[0]
        if len(l) > 1: bpy.ops.object.join()
        x = bpy.context.view_layer.objects.active; x.name = x.data.name = ('', 'M_Hada', 'M_Kuchi', 'M_Aka')[i]; m = bpy.data.materials.new(x.name); x.data.materials.clear(); x.data.materials.append(m); print(x.name, len(x.data.polygons)); r.append(x)
    return keep, r
def kesu(n, obs):
    import kao_e; kao_e.nokosu(n, obs); f = f'{R_}/art/rbx/{n}_color.jpg'; c = cv2.imread(f).astype(np.float32); b, g, r = np.moveaxis(c, 2, 0)
    k = cv2.GaussianBlur((((r-b > 48) & (r-g > 31) & (r > 100)) | ((r-g > 26) & (r-b > 26))).astype(np.float32), (0, 0), 1.6); k = np.clip(k*2.4, 0, 1)[..., None]; y = c.mean(2, keepdims=True); c = c*(1-k)+np.minimum(y, 96)*np.float32([.86, .96, 1.06])*k      # 縁に残った肌・赤は、焦げ茶へ
    cv2.imwrite(f, c.clip(0, 255).astype(np.uint8), [1, 94])
