"""頭の外の線を、描き直さずに何回も合わせる：yoko_parts.npz の髪を動かしては測り、yoko_sen.json に積む分を決める。使い方 WORK=… python tools/yoko_sen_toku.py [回数]。後で yoko_make.py から作り直す"""
import os, sys, json; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(ROOT); sys.path.insert(0, 'tools')
import numpy as np, cv2, yoko_view as v, yoko_clay as C, yoko_sk as Y
from scipy.interpolate import RBFInterpolator as RBF
A = np.array; Q = Y.Q; nz = lambda x: x/np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1e-9); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); K = np.load(os.environ['WORK']+'/yoko_parts.npz'); pn = K['names'][K['part']].astype(str); mv = np.char.startswith(pn, 'fuda') | np.char.startswith(pn, 'hair') | (pn == 'bangs')
nm = A(s.names)[s.fp].astype(str); keep = np.isin(nm, np.unique(pn[mv])) | (nm == 'head'); s.F, s.ft, s.fp = s.F[keep], s.ft[keep], s.fp[keep]; CC = A([0., float(Y.HY(785)), float(Y.HZ(222))])
R = cv2.imread('art/raw/yoko_naname.jpg'); h = cv2.imread('art/raw/yoko_head.jpg'); Z, W, H = 3.4, 560, 640; q = Z*C.SC*Q; f = lambda cu, cv_: cv2.warpAffine(h, np.float32([[q, 0, W/2-cu*q], [0, q, H/2-cv_*q]]), (W, H), flags=cv2.INTER_CUBIC, borderValue=(228,)*3)
L = [(0, q/Q, float(Y.HZ(215)), 0, f(179.5, 215), 1.)]
for i in (0, 5, 6, 7): yaw, k, cx = C.cam(i, W, Z, 80); L.append((yaw, k, C.zc(257), cx, C.ref(R, i, W, H, Z, 80, 257).astype(np.uint8), .8))
L.append((82, q/Q, float(Y.HZ(215)), float(Y.HY(808))*np.sin(np.radians(82)), f(808, 215), .5)); AN = np.arange(-85, 86, 5)


def measure():
    out, D = [], []
    for yaw, k, cz, cx, r, wt in L:
        a = np.radians(yaw); P = (s.V-[0, 0, cz]) @ A([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1]]).T; m = np.abs(s.shot(yaw, k, W, H, cz, cx, aa=1).astype(int)-228).max(2) > 8; d = cv2.blur((r.max(2) < 130).astype(np.float32), (3, 3)) > .6; xy = np.c_[(P[:, 0]-cx)*k+W/2, H/2-P[:, 2]*k]; hv = np.flatnonzero(mv); o = []
        for g in AN:
            t = np.radians(g); rr = np.arange(60, 330.); x, y = W/2+rr*np.sin(t), H/2-5-rr*np.cos(t); ok = (x >= 0) & (x < W-1) & (y >= 0) & (y < H-1); xi, yi = x[ok].astype(int), y[ok].astype(int); a1, b1 = np.flatnonzero(m[yi, xi]), np.flatnonzero(d[yi, xi])
            if not len(a1) or not len(b1) or max(a1[-1], b1[-1]) > ok.sum()-6: o.append(np.nan); continue
            e = (a1[-1]-b1[-1])/q; o.append(e); c = A([xi[a1[-1]], yi[a1[-1]]]); w = hv[np.argsort(((xy[hv]-c)**2).sum(1))[:3]]; p = s.V[w].mean(0)-CC; D.append([*(p/np.linalg.norm(p)), e, wt])      # 輪郭を作っている点そのものの向きに、差を覚えさせる
        out.append(o)
    return A(out), A(D)


fn = 'tools/yoko_sen.json'; J = json.load(open(fn)) if os.path.exists(fn) else []; best = None
for it in range(int(sys.argv[1]) if len(sys.argv) > 1 else 5):
    O, D = measure(); e = np.nanmean(np.abs(O)); print(it, '平均', round(e, 2), '最大', round(np.nanmax(np.abs(O)), 1), '角度ごと', np.nanmean(np.abs(O), 1).round(2))
    if best is None or e < best[0]: best = (e, list(J))
    D[:, 3] *= .7; D = D.round(4); J.append(D.tolist()); q2 = np.r_[D, D*[-1, 1, 1, 1, 1]]; g = RBF(q2[:, :3], np.clip(q2[:, 3], -3.5, 3.5)*q2[:, 4], kernel='linear', smoothing=.25, neighbors=60); d = s.V[mv]-CC; k = 1-ss(137+(905-s.V[mv][:, 2])/Q, 232, 262); s.V[mv] -= nz(d)*(g(nz(d))*k*Q)[:, None]
O, D = measure(); e = np.nanmean(np.abs(O)); print('最後', round(e, 2), '最大', round(np.nanmax(np.abs(O)), 1)); best = (e, J) if e < best[0] else best; json.dump(best[1], open(fn, 'w')); print('採った回数', len(best[1]), '平均', round(best[0], 2))
