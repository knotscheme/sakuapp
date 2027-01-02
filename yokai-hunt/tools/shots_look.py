"""図鑑の登場の映像（Yokai.luau の shots）を、ゲームと同じカメラの位置で下見する。各場面の始め・中・終わり。WORK=… python tools/shots_look.py 名 → $WORK/shots_名.jpg"""
import re, sys
from preview_mob import *
from mob_rig import skel
n = sys.argv[1]; W, H = 480, 270; Y = open(f'{ROOT}/rbx/src/shared/Yokai.luau').read(); q = re.search(r'\t%s = \{ name.*?shots = \{\n(.*?)\n\t\t\} \}' % n, Y, re.S).group(1); num = lambda s, k, d=0.: float(m.group(1)) if (m := re.search(r'\b%s = (-?[\d.]+)' % k, s)) else d; vec = lambda s, k: A([float(v) for v in re.search(k+r' = \{ ([^}]+) \}', s).group(1).split(',')])
P, N, F, U, Wt, tex, nm, an, J = load(n); names = [str(x) for x in an['names']]; hd, hp = names.index(sys.argv[2] if sys.argv[2:] else 'Head'), names.index('Hips'); top = P[Wt[:, hd] > .5][:, 2].max(); L = nz(A([-.45, -.65, .75])); rows = []; TS = tex.shape[0]
jt = lambda c, i, b: an[c+'_T'][i][b]
for s in q.split('\n'):
    c = re.search(r'clip = "(\w+)"', s).group(1); sec, stop = num(s, 'sec'), num(s, 'stop', 99); r = []; K = len(an[c+'_T'])
    for u in (.12, .5, .97):
        i = min(K-1, int(min(u*sec, stop)*30)); a = vec(s, 'from')+(vec(s, 'to')-vec(s, 'from'))*u*(2-u); e = A([-a[0]*top, -a[2]*top, max(a[1]*top, 40)]); aim = jt(c, i, hd)+A([0, 0, .5*(top-J[hd][2])]); aim = aim+(jt(c, i, hp)-aim)*.45 if 'name = true' in s else aim
        f = nz(aim-e); rt = nz(np.cross(f, A([0, 0, 1]))); up = np.cross(rt, f); th = np.radians(num(s, 'turn')); f, rt = f*np.cos(th)+rt*np.sin(th), rt*np.cos(th)-f*np.sin(th); k = H/2/np.tan(np.radians(num(s, 'fov', 46))/2)
        V, M = posed(n, c, i); d = V-e; z = np.maximum(d @ f, 1.); uv = np.stack([W/2+(d @ rt)/z*k, H/2-(d @ up)/z*k], 1); _, o, fc = raster(uv, z, F, np.c_[U, M], W, H); m = fc >= 0; o = o[m]; im = np.full((H, W, 3), (46, 44, 40), np.float32)
        col = np.stack([ndi.map_coordinates(tex[..., j], [(1-o[:, 1])*TS-.5, o[:, 0]*tex.shape[1]-.5], order=1, mode='nearest') for j in range(3)], 1); w = o[:, 2:5]/(np.linalg.norm(o[:, 2:5], axis=1, keepdims=True)+1e-9); im[m] = col*(.4+1.05*np.clip(w @ L, 0, 1))[:, None]; r.append(im.clip(0, 255).astype(np.uint8))
    rows.append(np.hstack(r))
cv2.imwrite(f'{WK}/shots_{n}.jpg', np.vstack(rows)); print(n, 'ok')
