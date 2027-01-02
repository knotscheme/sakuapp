"""あごの線の下から首の横の色：設計図（68度）の首の色で塗り直す。頭と首の二つの絵の境目と、色合わせのまだらを消す。yoko_iro.py の後に一度だけ"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_view as v, yoko_sk as Y, yoko_head as H
from sculpt import raster
A = np.array; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); nm = A(s.names)[s.fp]; fn = f'{v.ROOT}/art/tex/yoko_face_color.jpg'; I = cv2.imread(fn).astype(np.float32); n = I.shape[0]; W = np.zeros((n, n), np.float32); G = np.zeros((n, n, 3), np.float32)
hd = np.isin(nm, ['head', 'neck', 'mune']); u, iv = np.unique(s.F[hd], return_inverse=True); _, at, q = raster((s.uv[u]*n-.5).astype(float), np.zeros(len(u)), iv.reshape(-1, 3).astype(np.int32), s.V[u].astype(float), n, n); on = q >= 0; X = at[on]
a, us, vv = H.pos(X); d = H.under(X); k = ss(d, -.4, 1.2)*ss(vv, 311, 316)*(1-ss(vv, 384, 410))*(X[:, 1] < 40)
LIT, KAGE = A([163., 178., 203.]), A([1.18, 1.06, .80])
mae = 1-ss(us, 796, 836)      # あごの下の前寄り：影は、あごの線から首へ一続きに薄れる（間に明るい帯があると二重あごに見える）
f = .23*(1-.45*mae)*np.exp(-((d-.5)/1.7)**2)+(.15+.15*mae)*np.exp(-(np.maximum(d-1, 0)/(9.+17*mae))**1.5)+.10*np.exp(-(np.maximum(vv-312, 0)/7.)**2)*ss(us, 818, 830)+.10*(1-ss(a, 20, 33))*(1-ss(vv, 372, 398)); f = f+.07*np.exp(-((us-(838-.52*(vv-330)))/5.)**2)*ss(vv, 335, 350)+.06*ss(us, 836, 852)      # 最後の二つ：耳の後ろから鎖骨へ下りる筋のくぼみと、うなじ側の暗さ
G[on] = LIT*(1-f[:, None]*KAGE); W[on] = k; o = on.astype(np.float32); w = np.where(on, W, 0); O = I*(1-w[..., None])+G*w[..., None]; b = ~on & (cv2.dilate(o, np.ones((9, 9))) > 0); t = cv2.GaussianBlur(O*o[..., None], (0, 0), 2.5)/np.maximum(cv2.GaussianBlur(o, (0, 0), 2.5), 1e-3)[..., None]; near = cv2.dilate(w, np.ones((9, 9)))[..., None]; O = np.where(b[..., None], O*(1-near)+t*near, O); cv2.imwrite(fn, np.clip(O, 0, 255), [cv2.IMWRITE_JPEG_QUALITY, 95]); print('首の横を塗った点', int((w > .5).sum()))
