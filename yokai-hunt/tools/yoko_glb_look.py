"""書き出した陽子（art/rbx/yoko.glb と絵）を、ゲームと同じ描き方で見る：裏は描かない・髪は模型ごとに遠い順、中は並べた順のまま。python tools/yoko_glb_look.py 出力.jpg"""
import json, os, struct, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import raster
import yoko_view as VW
A = np.array; ROOT = VW.ROOT; nz = VW.nz; b = open(ROOT+'/art/rbx/yoko.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20+n]); bn = b[28+n:]
def acc(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(bn, {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']], a['count']*c, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, c)
M = []; im = {}
for t in ('body', 'face', 'extra', 'hair'): e = 'png' if t == 'hair' else 'jpg'; im[t] = cv2.imread(f'{ROOT}/art/rbx/yoko{"" if t == "body" else "_"+t}_color.{e}', -1).astype(np.float32)
for m in g['meshes']:
    if 'Weapon' in m['name'] or 'Saya' in m['name']: continue
    p = m['primitives'][0]; q = p['attributes']; f = lambda x: np.c_[x[:, 0], -x[:, 2], x[:, 1]].astype(float); M.append((m['name'], f(acc(q['POSITION']))*532, f(acc(q['NORMAL'])), acc(q['TEXCOORD_0']).astype(float), acc(p['indices']).reshape(-1, 3).astype(np.int64)))
mip = [im['hair']]
for _ in range(4): p = mip[-1].copy(); p[..., :3] *= p[..., 3:]/255+1e-3; q = cv2.resize(p, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); q[..., :3] /= q[..., 3:]/255+1e-3; mip.append(np.ascontiguousarray(q))
mip = tuple(np.ascontiguousarray(x.astype(np.float32)) for x in mip)
def shot(yaw, k, w, h, cz, aa=2, light=.35):
    k, W, H = k*aa, w*aa, h*aa; a = np.radians(yaw); c, q = np.cos(a), np.sin(a); R = A([[c, q, 0], [-q, c, 0], [0, 0, 1]]); out = np.full((H, W, 3), 228, np.float32); zb = np.full((H, W), 1e9); late = []
    for nm, V, N, uv, F in M:
        P, Q = (V-[0, 0, cz]) @ R.T, N @ R.T; fn = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); F = F[fn[:, 1] < 0]; xy = np.c_[P[:, 0]*k+W/2+.00137, H/2-P[:, 2]*k+.00171]; d = P[:, 1]
        if 'Hair' in nm: late.append((-(d.min()+d.max())/2, nm, xy, d, uv, Q, F)); continue
        t = 'face' if 'Face' in nm else 'extra' if 'Extra' in nm else 'body'; z, r, f = raster(xy, d, F.astype(np.int32), np.c_[uv, Q], W, H); m = (f >= 0) & (z < zb); T = im[t].shape[0]; s = cv2.remap(im[t], (r[..., 0]*T).astype(np.float32), (r[..., 1]*T).astype(np.float32), cv2.INTER_LINEAR); n_ = nz(r[..., 2:5].astype(float)); s = s*(1-light+light*(.45+.85*np.clip(-n_[..., 1]*.7+n_[..., 2]*.45-n_[..., 0]*.3, 0, 1)))[..., None]; out[m] = s[m]; zb = np.where(m, z, zb)
    for _, nm, xy, d, uv, Q, F in sorted(late, key=lambda x: x[0]): VW.blend(out, zb, xy, d, uv, Q, F, mip, light)
    return cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)
if __name__ == '__main__':
    s = VW.Scene(os.environ['WORK']+'/yoko_final.npz'); Y = (0, 35, 90, 145, 180); hd = [np.hstack([shot(y, 2.6, 380, 560, 760) for y in Y]), np.hstack([s.shot(y, 2.6, 380, 560, 760) for y in Y])]; cv2.imwrite(sys.argv[1], np.vstack(hd))
