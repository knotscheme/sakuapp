"""七章の妖怪を、三面図と同じ向きで上下に並べる（上が設計図、下が出来た形）。python tools/cmp7.py 名前 → $WORK/cmp_名前.jpg"""
import os, sys, cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import raster, ndi
from ch7_paint import CAM, ROOT; from ch8_paint import lift
W = os.environ['WORK']; n = sys.argv[1]; K = float(os.environ.get('K', 1.5)); d = np.load(f'{W}/tex7_{n}.npz'); S = np.load(f'{W}/sheets/{n}.npz'); g = float(S['ground']); P, N, F, U = d['P'].astype(float), d['N'].astype(float), d['F'], d['U'].astype(float)
tex = cv2.imread(f'{ROOT}/art/tex/{n}_color.jpg').astype(np.float32); nm = (cv2.imread(f'{ROOT}/art/tex/{n}_normal.png').astype(np.float32)/127.5-1)[..., ::-1]; T = tex.shape[0]; hi = int(P[:, 2].max()+30); wet = {'umibozu': 60, 'isonade': 26, 'bakegani': 26}.get(n, 5); top, bot = [], []
cams = [c for c in CAM[n] if not c[3]]
if len(sys.argv) > 2: cams = [(None, float(a), 0, 0, 1) for a in sys.argv[2:]]
for k, deg, cx, _, _ in cams:
    t = np.radians(deg); c, s = np.cos(t), np.sin(t)
    if k is None: w = int(np.abs(P[:, 0]*c+P[:, 1]*s).max()*2+60); cx = w/2
    else: im = S[k]; w = im.shape[1]
    uv = np.stack([(cx+P[:, 0]*c+P[:, 1]*s)*K, (hi-P[:, 2]-(lift(n, P[:, 1]*c-P[:, 0]*s, P[:, 2]) if k else 0))*K], 1); w2, h2 = int(w*K), int((hi+34)*K); zb, o, f = raster(uv, P[:, 1]*c-P[:, 0]*s, F, np.c_[U, N], w2, h2); m = f >= 0; q = o[m]; tc = [(1-q[:, 1])*T-.5, q[:, 0]*T-.5]
    col = np.stack([ndi.map_coordinates(tex[..., i], tc, order=1, mode='nearest') for i in range(3)], 1); de = np.stack([ndi.map_coordinates(nm[..., i], tc, order=1, mode='nearest') for i in range(2)], 1); v = q[:, 2:5]/(np.linalg.norm(q[:, 2:5], axis=1, keepdims=True)+1e-9); R = np.array([c, s, 0.]); C = np.array([s, -c, 0.]); L = R*-.4+C*.65+np.array([0, 0, .65]); H = L+C; H /= np.linalg.norm(H)
    l = np.clip(v@L, 0, 1)*(1-de[:, 0]*.35+de[:, 1]*.45); r = np.full((h2, w2, 3), 214., np.float32); r[m] = col*(.50+.62*l)[:, None]+(np.clip(v@H+de[:, 1]*.12, 0, 1)**22*wet)[:, None]; bot.append(np.clip(r, 0, 255).astype(np.uint8))
    if k: a = cv2.resize(im, None, fx=K, fy=K); y0 = int((g-hi)*K); a = a[max(0, y0):]; a = cv2.copyMakeBorder(a, max(0, -y0), 0, 0, 0, cv2.BORDER_REPLICATE)[:h2]; a = cv2.copyMakeBorder(a, 0, h2-len(a), 0, 0, cv2.BORDER_REPLICATE)[:, :w2]; top.append(a)
o = np.vstack([np.hstack(top), np.hstack(bot)]) if top else np.hstack(bot); cv2.imwrite(f'{W}/cmp_{n}{"_" if len(sys.argv) > 2 else ""}.jpg', o, [1, 90]); print(o.shape)
