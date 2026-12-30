"""斜めの設計図の、顔の明るさと色の付き方（目のくぼみ・鼻すじ・頬・あごの影）を、顔の絵へ写す。yoko_make.py の後に一度だけ動かす
立体を設計図と同じ向きで描き、設計図 ÷ 立体 の比をぼかして（線や目は動かさず、広い影だけ）、見えている面へ戻す"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_view as v, yoko_clay as C, yoko_sk as Y
from sculpt import raster; from scipy.spatial import cKDTree
A = np.array; ROOT = v.ROOT; Z, W, H = 4., 640, 640; s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R = cv2.imread(ROOT+'/art/raw/yoko_naname.jpg'); hd = np.isin(s.fp, [i for i, n in enumerate(s.names) if n in ('head', 'neck') or n[:4] == 'eye_'])
skin = lambda i: ((i[..., 2] > 118) & (i[..., 2]-i[..., 0] > 12) & (i[..., 1]-i[..., 0] > 2) & (i[..., 2]-i[..., 1] < 58)).astype(np.float32); P, Q_ = [], []
for i in (0, 4, 5, 6):
    yaw, k, cx = C.cam(i, W, Z); cz = C.zc(325); im = s.shot(yaw, k, W, H, cz, cx, aa=1, light=0.).astype(np.float32); d = C.ref(R, i, W, H, Z, 80, 325).astype(np.float32); m = cv2.erode(skin(im)*skin(d), np.ones((7, 7)))
    a = np.radians(yaw); c, q = np.cos(a), np.sin(a); xy = np.c_[(s.V[:, 0]*c+s.V[:, 1]*q-cx)*k+W/2, H/2-(s.V[:, 2]-cz)*k]; dp = -s.V[:, 0]*q+s.V[:, 1]*c; F = s.F[s.ft != 'hair']; z, at, f = raster(xy.astype(float), dp.astype(float), F.astype(np.int32), np.c_[s.V, s.N].astype(float), W, H); vis = (f >= 0) & hd[s.ft != 'hair'][np.maximum(f, 0)]; m *= vis
    b = lambda x: cv2.GaussianBlur(x, (0, 0), 4.2*Z*.87); w = b(m); r = b(np.log((d+6)/(im+6))*m[..., None])/np.maximum(w, 1e-3)[..., None]; g = (m > 0) & (w > .3); g[::1, ::2] = 0; g[::2] = 0; P.append(at[g][:, :3]); fc = -(at[g][:, 3]*-q+at[g][:, 4]*c); Q_.append(np.c_[r[g], w[g]*np.clip(fc, .05, 1)**2]); print(i, '影のずれの平均', np.abs(r[g]).mean().round(3))
P, Q_ = np.concatenate(P).astype(float), np.concatenate(Q_); P = np.r_[P, P*[-1, 1, 1]]; Q_ = np.r_[Q_*[1, 1, 1, 1.], Q_*[1, 1, 1, .8]]      # 左右のどちらから見ても同じになるよう、両側へ
T = cKDTree(P); u, iv = np.unique(s.F[hd], return_inverse=True); d, j = T.query(s.V[u], k=60, distance_upper_bound=14); ok = np.isfinite(d); j = np.where(ok, j, 0); w = np.where(ok, Q_[j, 3]*np.exp(-(d/5.)**2), 0); L = (Q_[j, :3]*w[..., None]).sum(1)/np.maximum(w.sum(1), 1e-6)[:, None]; co = np.clip(w.sum(1)/1.5, 0, 1); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); ax_ = np.abs(s.V[u][:, 0])/Y.Q; vh_ = 137+(905-s.V[u][:, 2])/Y.Q; yo_ = np.maximum(ss(ax_, 47, 56), (1-ss(vh_, 240, 249))*1.)[:, None]; L = np.where(L.mean(1, keepdims=True) < 0, L*(1-yo_), L*(1-.6*yo_))      # 顔の横とおでこの端は、設計図の髪の影や透けた縁が混じって黒ずむので、暗さを写さない
L = np.clip(L, -.22, .22)*(co*.9*(1-ss(s.V[u][:, 1], float(Y.HY(772)), float(Y.HY(792))))*(1-ss(-s.V[u][:, 2], -float(Y.HZ(366)), -float(Y.HZ(380)))))[:, None]      # 髪と首は絵に隠れて比べられないので、顔だけ
fn = f'{ROOT}/art/tex/yoko_face_color.jpg'; I = cv2.imread(fn).astype(np.float32); n = I.shape[0]; _, at, f = raster((s.uv[u]*n-.5).astype(float), np.zeros(len(u)), iv.reshape(-1, 3).astype(np.int32), np.c_[L, L].astype(float), n, n); on = f >= 0; G = np.zeros((n, n, 3), np.float32); G[on] = at[on][:, :3]
o = on.astype(np.float32); G = np.where(on[..., None], G, cv2.GaussianBlur(G, (0, 0), 4)/np.maximum(cv2.GaussianBlur(o, (0, 0), 4), .05)[..., None]*(cv2.GaussianBlur(o, (0, 0), 4) > .05)[..., None]); cv2.imwrite(fn, np.clip((I+6)*np.exp(G)-6, 0, 255), [cv2.IMWRITE_JPEG_QUALITY, 95])
