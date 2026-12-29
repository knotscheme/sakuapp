"""陽子の頭：人の頭の雛形を、顔の設計図（art/raw/yoko_head.jpg）の正面と横顔の目印へ合わせる"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y, body_base as B
from kaihatsu_head import front, tris, bx, bz, ss
from scipy.interpolate import RBFInterpolator as RBF, PchipInterpolator as PC
from scipy.ndimage import gaussian_filter1d as g1
A = np.array
# (雛形の絵 x, y, 設計図の x, y)
SIDE = A([(110, 150, 748, 172), (66, 262, 727, 232), (74, 300, 731, 255), (79, 322, 732, 268), (60, 360, 726, 287), (43, 397, 717.5, 305), (52, 415, 722, 314), (68, 425, 731, 319), (54, 462, 729, 330), (80, 477, 737, 338), (63, 490, 735.5, 343), (78, 515, 742, 351), (74, 540, 744, 361), (95, 567, 757, 371.5),
          (180, 575, 783, 367), (230, 525, 806, 346), (257, 430, 826, 316), (290, 303, 846, 261), (322, 345, 857, 283), (265, 350, 824, 288), (212, 612, 795, 381), (232, 690, 803, 402), (270, 80, 836, 146), (420, 105, 895, 172), (498, 185, 915, 208), (514, 240, 919, 240), (500, 330, 912, 290), (428, 470, 884, 350), (440, 580, 884, 388), (490, 670, 900, 420)], float)
_h = [(315, 318, 146, 270), (340, 326, 159.5, 276.5), (285, 316, 126, 270.5), (314, 308, 145, 262.5), (316, 328, 146, 279), (344, 408, 163.5, 311), (335, 477, 158.5, 338), (228, 380, 115.5, 292), (238, 456, 119, 322), (252, 496, 127, 340), (272, 528, 140, 354), (320, 556, 159, 367.5), (193, 322, 92, 274), (210, 418, 104, 306), (222, 290, 108, 240), (228, 190, 109, 200), (300, 98, 140, 160), (265, 575, 140, 374), (240, 612, 138, 392)]
FRONT = A(_h+[(760-a, b, 359-c, d) for a, b, c, d in _h]+[(380, 395, 179.5, 305), (380, 422, 179.5, 319), (380, 476, 179.5, 338), (380, 458, 179.5, 330.5), (380, 502, 179.5, 348), (380, 562, 179.5, 373), (380, 82, 179.5, 146), (380, 330, 179.5, 270)], float)
# 正面の絵の中心からの横 px, 高さ px, 横の絵の px：奥行きの目印
DEEP = [(20, 277, 744), (33, 263, 744.5), (33, 280, 748), (53, 270.5, 768), (16, 311, 738), (21, 338, 750), (40, 300, 757), (52, 300, 778), (30, 322, 750), (45, 335, 772), (30, 350, 757), (45, 350, 783), (20, 364, 757), (40, 252, 750), (54, 250, 772), (20, 250, 735)]
PROF = [(210, 729), (225, 727), (240, 728), (255, 731), (268, 732), (278, 729.5), (287, 726), (297, 720), (305, 717.5), (311, 720), (316, 727), (321, 731.5), (326, 730), (330, 729), (334, 731), (341, 735.5), (345, 737), (351, 742), (357, 742.5), (363, 744.5), (368, 749)]


def mild(X, F, it=16):
    """頬・こめかみ・額の面をならす。目・鼻・口・耳・横顔の線は動かさない"""
    F = F[X[F][:, :, 2].min(1) > 735]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.bincount(E.ravel(), minlength=len(X)); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]
    ez, mz, nz_ = Y.HZ(270.5), Y.HZ(338), Y.HZ(308); eye = 1-ss(np.hypot((a-20)/15, (z-ez)/8.5), 1, 1.45); lip = 1-ss(np.hypot(a/16.5, (z-mz)/8), 1, 1.35); nose = 1-ss(np.hypot(a/12, (z-nz_-6)/20), 1, 1.35); ear = ss(a, 41, 44)*ss(y, -22, -12)*ss(z, 796, 802)*(1-ss(z, 830, 836)); w = (1-np.maximum.reduce([eye, lip, nose, ear]))*ss(z, 748, 756)*(n > 2)*(1-((a < 1.5) & (y < -40))*.9); X = X.copy(); x0 = X[:, 0].copy()
    for _ in range(it):
        for l in (.62, -.5): q = np.zeros_like(X); np.add.at(q, E[:, 0], X[E[:, 1]]); np.add.at(q, E[:, 1], X[E[:, 0]]); X += (q/np.maximum(n, 1)[:, None]-X)*(w*l)[:, None]*(n > 0)[:, None]
    k = 1-ss(z, 800, 830); X[:, 0] = X[:, 0]*(1-k*.8)+x0*k*.8; return X      # あごの幅は設計図のまま


def head():
    P, F, uv, UV, *_ = B.load(); s = np.stack([bx(SIDE[:, 0]), bz(SIDE[:, 1])], 1); t = np.stack([Y.HY(SIDE[:, 2]), Y.HZ(SIDE[:, 3])], 1); f = RBF(s, t-s, kernel='thin_plate_spline', smoothing=.3); X = P.copy()
    X[:, 1:] += f(np.stack([np.clip(P[:, 1], -100, 60), np.clip(P[:, 2], 738, 900)], 1)); b = FRONT[:, :2]; y0 = np.full(len(b), -72.); a = np.abs(b[:, 0]-380); y0[a > 100] = -35; y0[a > 140] = -10; y0[b[:, 1] > 570] = -25
    s2 = np.stack([bx(b[:, 0]), bz(b[:, 1])], 1); s3 = s2.copy(); s3[:, 1] += f(np.stack([y0, s2[:, 1]], 1))[:, 1]; t2 = np.stack([Y.HX(FRONT[:, 2]), Y.HZ(FRONT[:, 3])], 1); g = RBF(s3, t2-s3, kernel='thin_plate_spline', smoothing=.2)
    d = g(np.stack([X[:, 0], np.clip(X[:, 2], 745, 905)], 1)); d[:, 0] = d[:, 0]; fr = 1-ss(X[:, 1], -40, -8)*.8; X[:, 0] += d[:, 0]; X[:, 2] += d[:, 1]*fr
    T = tris(X); K = [(o*Y.Q, float(Y.HZ(v)), float(Y.HY(u))) for o, v, u in DEEP]
    for it in range(4):
        m = [(0., float(Y.HZ(v)), float(Y.HY(u))-front(X, T, 0., float(Y.HZ(v)))) for v, u in PROF]; q = [(x, z, y-(front(X, T, x, z)+front(X, T, -x, z))/2) for x, z, y in K]
        if it in (0, 3): print('奥行きのずれ', [round(v[2], 1) for v in q], '真ん中', [round(v[2], 1) for v in m[::3]])
        R = A(m+q+[(x*sg, z, 0.) for x in (48, 60) for z in (750, 790, 830, 870) for sg in (1,)]); R = R[np.isfinite(R[:, 2])]; o = R[:, 0] > 0; R = np.r_[R, R[o]*[-1, 1, 1]]; h = RBF(R[:, :2], R[:, 2], kernel='linear', smoothing=1.2)
        d = np.clip(h(np.stack([X[:, 0], np.clip(X[:, 2], 755, 885)], 1)), -14, 14); X[:, 1] += d*(1-ss(X[:, 1], -46, -16))*ss(X[:, 2], 748, 764)*(1-ss(X[:, 2], 868, 892))
    X = mild(X, F); return X, F, uv, UV


if __name__ == '__main__':
    X, F, uv, UV = head(); np.savez(os.environ['WORK']+'/yoko_head0.npz', X=X, F=F)
