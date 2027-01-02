"""頬の色むらを取る：頬の横の紫がかった暗いしみと、眉の間のくすみを、まわりの明るい肌から作ったなめらかな色へ。細かい質感は残す。yoko_kubi_iro.py の後に一度だけ"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_view as v, yoko_head as H
from sculpt import raster
A = np.array; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); nm = A(s.names)[s.fp]; fn = f'{v.ROOT}/art/tex/yoko_face_color.jpg'; I = cv2.imread(fn).astype(np.float32); n = I.shape[0]
hd = nm == 'head'; u, iv = np.unique(s.F[hd], return_inverse=True); _, at, q = raster((s.uv[u]*n-.5).astype(float), np.zeros(len(u)), iv.reshape(-1, 3).astype(np.int32), np.c_[s.V[u], s.N[u]].astype(float), n, n); on = q >= 0; X = at[on][:, :3]; a, us, vv = H.pos(X); d = H.under(X); az = np.degrees(np.arctan2(np.abs(X[:, 0]), -(X[:, 1]-7))); c = I[on]
# 直す所：目・鼻・口・生え際・耳を避けた頬
me = np.hypot((a-37)/24, (vv-277)/17); W = ss(me, .95, 1.7)*ss(vv, 266, 284)*ss(a, 13, 42)*(1-ss(d, -4.5, -1.5))*(1-ss(us, 822, 834))*np.maximum(ss(np.hypot((a-10)/19, (vv-341)/20), 1., 1.9), 0)
ko = W
ok = (ko > .5) & (c.min(1) > 70); L = np.log(c+4); f = lambda z, y: np.stack([np.ones_like(z), z, y, z*z, z*y, y*y], 1); Zx, Yy = (az-50)/30, (vv-300)/40; B = f(Zx, Yy); t = np.zeros_like(L)
for sd in (X[:, 0] < 0, X[:, 0] >= 0):      # 左右は光の当たり方が違うので、別々に合わせる
    w = ok*sd*1.
    for _ in range(12):      # しみは外れとして軽く見る
        k = np.sqrt(w)[:, None]; C = np.linalg.lstsq((B*k)[::7], (L*k)[::7], rcond=None)[0]; r = (L-B @ C).mean(1); w = ok*sd/(1+np.exp(-(r+.03)/.015))+ok*sd*.03
    t[sd] = (B @ C)[sd]
t += .035*ss(d, -48, -14)[:, None]; o = np.zeros((n, n), np.float32); o[on] = (c.min(1) > 60); g = lambda x, q: cv2.GaussianBlur(x, (0, 0), q); LI = np.zeros((n, n, 3), np.float32); LI[on] = L; q_ = n/2048*9; lo = (g(LI*o[..., None], q_)/np.maximum(g(o, q_), .02)[..., None])[on]; G = np.zeros((n, n, 3), np.float32); G[on] = np.clip(t-lo, -.12, .2)*ko[:, None]
m2 = np.exp(-(a/13.)**4-((vv-258)/11.)**4); sk = (a < 26) & (np.abs(vv-240) < 7) & (c.min(1) > 100); t2 = np.log(np.median(c[sk], 0)+4) if sk.any() else 0; G[on] += np.clip(t2-lo, 0, .2)*m2[:, None]*.8
O = (I+4)*np.exp(G)-4; O = np.where(on[..., None], O, I); cv2.imwrite(fn, np.clip(O, 0, 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 95]); print('頬の色を直した点', int((ko > .5).sum()), '明るくした最大', float(G.max()), '頬の平均の差', (t-lo)[ko > .5].mean(0).round(3))
