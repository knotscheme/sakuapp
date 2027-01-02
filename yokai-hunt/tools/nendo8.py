"""八章の妖怪の粘土の姿を、設計図と同じ向きで上下に並べる（色を塗る前の、形の確かめ）。python tools/nendo8.py 名前 [角度…] → $WORK/nendo_名前.jpg"""
import os, sys, cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import raster, normals
from ch7_shape import CH7; from ch7_paint import CAM
W = os.environ['WORK']; n = sys.argv[1]; d = np.load(f'{W}/mob_{n}_hi.npz'); S = np.load(f'{W}/sheets/{n}.npz'); g = int(S['ground']); g_ = np.random.default_rng(3); PAL = {}
V, F, C, k = [], [], [], 0
for nm in d['names']: v, f = d['v_'+nm], d['f_'+nm]; V.append(v); F.append(f+k); C.append(np.tile(PAL.setdefault(nm.rstrip('LR'), np.array([205, 205, 205.])+g_.uniform(-45, 35, 3)), (len(v), 1))); k += len(v)
V, F, C = np.concatenate(V).astype(float), np.concatenate(F).astype(np.int32), np.concatenate(C); N = normals(V, F); top, bot = [], []
cams = [(c[0], c[1], c[2]) for c in CAM[n] if not c[3]] if len(sys.argv) < 3 else [(None, float(a), 380) for a in sys.argv[2:]]
for v, deg, cx in cams:
    t = np.radians(deg); c, s = np.cos(t), np.sin(t); w = S[v].shape[1] if v else 760; uv = np.stack([cx+V[:, 0]*c+V[:, 1]*s, 1000-V[:, 2]], 1); zb, o, fid = raster(uv, V[:, 1]*c-V[:, 0]*s, F, np.c_[N, C], w, 1030); l = np.array([c, s, 0])*-.4+np.array([s, -c, 0])*.65+np.array([0, 0, .65]); im = o[..., 3:]*(.32+.72*np.clip(o[..., :3]@l, 0, 1))[..., None]; im[fid < 0] = 60; bot.append(im)
    if v: q = np.full((1030, w, 3), 214, np.uint8); a = S[v]; y = 1000-g; b = a[max(0, -y):max(0, -y)+1030-max(0, y)]; q[max(0, y):max(0, y)+len(b)] = b; top.append(q)
o = np.vstack([np.hstack(top), np.hstack(bot)]) if top else np.hstack(bot); cv2.imwrite(f'{W}/nendo_{n}{"" if top else "_"}.jpg', o); print(o.shape)
