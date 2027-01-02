"""開発者の頭。人の頭の素体（art/base/human.npz）を、設定画の正面と横顔の目印に合わせて変形し、設定画の顔をそのまま貼る。
単位は主人公と同じ（1u = 1.70/905 m, x=本人の左, y=奥, z=上）。設定画 art/raw/kaihatsu_face_ref.png の 1px = Q"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B
from scipy.interpolate import RBFInterpolator as RBF
A = np.array; ROOT = B.ROOT; Q = .2137; CXF, CXS, YS, CXB = 327., 1100., -18., 1676.
fz = lambda py: 814+(428-A(py, float))*Q; fx = lambda px: (A(px, float)-CXF)*Q; fy = lambda px: (A(px, float)-CXS)*Q+YS      # 絵の px → 体の座標
bz = lambda py: 818-(A(py, float)-380)/4; bx = lambda px: (A(px, float)-380)/4
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
# 横顔の目印：(素体の絵の x, y, 設定画の x, y)
SIDE = A([(110, 152, 806, 240), (68, 265, 762, 368), (76, 300, 777, 418), (43, 395, 731, 512), (68, 425, 770, 546), (54, 462, 759, 586), (80, 477, 780, 603), (63, 490, 769, 624), (78, 515, 789, 650), (74, 540, 781, 690), (95, 567, 806, 722), (180, 577, 880, 747), (215, 612, 930, 772), (230, 690, 975, 880),
          (295, 304, 1105, 390), (258, 427, 1064, 568), (322, 345, 1145, 432), (265, 350, 1068, 460), (270, 80, 1050, 92), (420, 105, 1182, 128), (498, 185, 1262, 225), (514, 235, 1288, 330), (500, 330, 1278, 450), (428, 470, 1212, 610), (455, 640, 1238, 800), (90, 318, 812, 429), (150, 90, 890, 128)], float)
FRONT = A([(315, 318, 240, 429), (447, 318, 415, 429), (340, 326, 281, 435), (420, 326, 371, 435), (285, 316, 187, 435), (480, 316, 464, 435), (314, 308, 238, 414), (448, 308, 416, 414), (316, 328, 240, 442), (446, 328, 416, 442),
           (380, 395, 325, 510), (344, 408, 270, 527), (417, 408, 389, 527), (380, 422, 327, 549), (335, 477, 244, 608), (425, 477, 410, 607), (380, 476, 327, 598), (380, 458, 327, 578), (380, 502, 327, 636), (380, 558, 328, 733),
           (228, 380, 132, 490), (532, 380, 522, 490), (238, 456, 136, 588), (523, 456, 518, 588), (252, 496, 155, 648), (508, 496, 503, 648), (272, 528, 192, 698), (490, 528, 466, 698), (320, 552, 255, 726), (440, 552, 400, 726), (222, 300, 126, 380), (538, 300, 529, 380), (193, 320, 78, 440), (568, 320, 577, 436), (212, 418, 131, 576), (548, 418, 526, 576),
           (232, 190, 128, 220), (528, 190, 526, 220), (300, 98, 215, 110), (460, 98, 440, 110), (380, 82, 327, 92), (265, 560, 188, 760), (497, 560, 468, 760), (240, 620, 170, 860), (522, 620, 486, 860)], float)


def warp(P): return deep(warp0(P))


def warp0(P):
    s = A([(e[0]-380)/4 for e in SIDE]), bz(SIDE[:, 1]); t = fy(SIDE[:, 2]), fz(SIDE[:, 3]); f = RBF(np.stack(s, 1), np.stack(t, 1)-np.stack(s, 1), kernel='thin_plate_spline', smoothing=.4)
    X = P.copy(); lim = np.stack([np.clip(P[:, 1], -100, 60), np.clip(P[:, 2], 720, 900)], 1); X[:, 1:] += f(lim)
    s2 = np.stack([bx(FRONT[:, 0]), bz(FRONT[:, 1])], 1); y0 = A([-75.]*len(s2)); y0[32:36] = -20; y0[[20, 21, 22, 23, 30, 31, 36, 37]] = -35; y0[38:41] = -35; s3 = s2.copy(); s3[:, 1] += f(np.stack([y0, s2[:, 1]], 1))[:, 1]
    t2 = np.stack([fx(FRONT[:, 2]), fz(FRONT[:, 3])], 1); g = RBF(s3, t2-s3, kernel='thin_plate_spline', smoothing=.3); d = g(np.stack([X[:, 0], np.clip(X[:, 2], 735, 905)], 1)); fr = 1-ss(X[:, 1], -40, -8)*.75; X[:, 0] += d[:, 0]; X[:, 2] += d[:, 1]*fr; j = ss(X[:, 2], 738, 752)*(1-ss(X[:, 2], 758, 782))*ss(np.abs(X[:, 0]), 14, 30); X[:, 0] *= 1+.015*j; return X


# 奥行きの目印：（正面の絵の中心からの横の幅 px, 高さ py, 横の絵の px）。正面で見える点が、横顔のどこにあるか
DEEP = A([(84, 608, 831), (45, 604, 802), (62, 520, 814), (47, 496, 803), (52, 546, 796), (28, 536, 768), (75, 560, 825), (88, 582, 836), (138, 432, 869), (92, 414, 810), (92, 456, 825), (50, 437, 815), (148, 367, 867), (62, 362, 800),
         (80, 480, 825), (100, 480, 831), (120, 480, 838), (138, 480, 850), (100, 545, 834), (120, 545, 844), (138, 545, 861), (104, 600, 837), (120, 600, 846), (136, 600, 863)], float)      # 二行目は頬の丸み
EDGE = A([(0, 60), (380, 42.5), (430, 42), (490, 41.6), (560, 41.2), (588, 40.6), (620, 39), (648, 37), (680, 33.2), (698, 30), (720, 23.5), (740, 14)], float)


def front(X, T, x, z):
    """正面から見た、その場所の一番手前の面の y（面に真っすぐ当てて測る）"""
    a, b, c = [X[T[:, i]] for i in range(3)]; d = (b[:, 0]-a[:, 0])*(c[:, 2]-a[:, 2])-(c[:, 0]-a[:, 0])*(b[:, 2]-a[:, 2]); d = np.where(np.abs(d) < 1e-6, 1e-6, d); u = ((x-a[:, 0])*(c[:, 2]-a[:, 2])-(c[:, 0]-a[:, 0])*(z-a[:, 2]))/d; v = ((b[:, 0]-a[:, 0])*(z-a[:, 2])-(x-a[:, 0])*(b[:, 2]-a[:, 2]))/d
    m = (u >= -1e-6) & (v >= -1e-6) & (u+v <= 1+1e-6); return float((a[:, 1]+u*(b[:, 1]-a[:, 1])+v*(c[:, 1]-a[:, 1]))[m].min()) if m.any() else np.nan


def profile():
    """横の絵の、額からあごまでの輪郭：高さ py → 横の px"""
    im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(int); o = []
    for v in range(330, 731, 8):
        row = im[v, 690:1000]; i = np.flatnonzero((row.min(1) < 170) | (np.ptp(row, axis=1) > 45)); o.append((v, 690+i[0]+2))
    return A(o, float)


def tris(X): F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 735) & (np.abs(X[F][:, :, 0]).max(1) < 80)]; return np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]


def fit(X):
    """頬とあごの幅を、設定画の正面の輪郭にそろえる。高さごとの倍率を、一本のなだらかな曲線にして掛ける"""
    from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); zs = np.arange(738., 836, 2); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]; T = tris(X); C = X[T].reshape(-1, 3); c = (C[:, 1] < -14) & (C[:, 1] > -75) & (np.abs(C[:, 0]) < np.where(C[:, 2] > 783, 43, 60)); mx = A([np.abs(C[c & (np.abs(C[:, 2]-q) < 3.2), 0]).max(initial=1) for q in zs]); e = np.interp(428-(zs-814)/Q, EDGE[:, 0], EDGE[:, 1])+.8
    r = np.where(zs < 760, np.nan, e/mx); r = np.interp(zs, zs[np.isfinite(r)], r[np.isfinite(r)]); r = g1(np.clip(r, .8, 1.3), 3.5); k = np.interp(z, zs, r); w = ss(a/np.interp(z, zs, g1(mx, 2)), .3, .95)*ss(z, 736, 756)*(1-ss(z, 800, 826))*(1-ss(y, -30, 6)); X[:, 0] *= 1+(k-1)*w; return X


NECK = A([(738, 40, 13), (750, 37.5, 10.5), (762, 36, 8), (772, 37, 7.5), (782, 38, 9.5), (792, 39, 14)], float)      # 高さ・首の半幅・うなじの奥行き（後ろと横の絵から）


def neck(X):
    """首の太さと、うなじの線を、設定画の後ろ姿・横顔にそろえる"""
    from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 715) & (np.abs(X[F][:, :, 0]).max(1) < 80)]; Q4 = X[F]; C = np.concatenate([Q4.reshape(-1, 3), Q4.mean(1), (Q4+np.roll(Q4, 1, 1)).reshape(-1, 3)/2]); C = C[(C[:, 1] > -28) & (np.abs(C[:, 0]) < np.where(C[:, 2] > 768, 39, 60))]; zs = np.arange(736., 794, 2); W, Y = [], []
    for z in zs: c = C[np.abs(C[:, 2]-z) < 4]; W.append(np.abs(c[:, 0]).max(initial=0)); Y.append(c[np.abs(c[:, 0]) < 14, 1].max(initial=-28))
    W, Y = g1(A(W), 1.5), g1(A(Y), 1.5); tw, ty = np.interp(zs, NECK[:, 0], NECK[:, 1]), np.interp(zs, NECK[:, 0], NECK[:, 2]); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]; k = ss(z, 733, 742)*(1-ss(z, 778, 792))*(a < 39.5)
    kx = k*ss(y, -40, -20); X[:, 0] *= 1+(np.interp(z, zs, np.clip(tw/W, 1, 1.7))-1)*kx; b = -20.; X[:, 1] = np.where(y > b, b+(y-b)*(1+(np.interp(z, zs, np.clip((ty-b)/(Y-b), .8, 1.7))-1)*k), y); print('首の幅', W.round(0)[::4], '→', tw.round(0)[::4], 'うなじ', Y.round(0)[::4], '→', ty.round(0)[::4]); return X


def mild(X, it=22, st=7):
    """頬からあご・こめかみの面をなめらかにする。目・鼻・口・耳は動かさない"""
    F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 725)]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.bincount(E.ravel(), minlength=len(X)); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]
    low = ss(a, 17, 25)*(1-ss(z, 796, 804))*ss(z, 742, 750); up = ss(a, 31, 36)*ss(z, 796, 804)*(1-ss(z, 862, 875)); w = np.maximum(low, up)*(1-ss(y, -34, -22)*ss(z, 768, 776))*(1-ss(y, -14, 0))*(n > 2); X = X.copy()
    for _ in range(it):
        for l in (.6, -.52): q = np.zeros_like(X); np.add.at(q, E[:, 0], X[E[:, 1]]); np.add.at(q, E[:, 1], X[E[:, 0]]); X += ((q/np.maximum(n, 1)[:, None]-X)*(w*(l if _ >= st else abs(l)*.6))[:, None])*(n > 0)[:, None]
    return X


def deep(X):
    from scipy.interpolate import PchipInterpolator as PC; from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); T = tris(X); X0 = X.copy(); zs = np.arange(744., 884, 2); b = A([(front(X, T, 13., z)+front(X, T, -13., z))/2 for z in zs]); b = np.interp(zs, zs[np.isfinite(b)], b[np.isfinite(b)]); b = g1(b, 5.)
    d = X[:, 1]-np.interp(X[:, 2], zs, b); h = PC([-60, 0, 8, 24, 40, 70, 300], [-60, 0, 9.5, 32, 48, 71, 300]); w = ss(X[:, 2], 736, 750)*(1-ss(X[:, 2], 850, 884)); X[:, 1] += (h(np.clip(d, -60, 300))-d)*w*(.25+.75*ss(X[:, 2], 764, 796))      # 幅を広げた分、頬や額の丸みの奥行きも同じ割合で広げる
    G = [(d[0]*Q, float(fz(d[1])), float(fy(d[2]))) for d in DEEP]; PR = [(150, 905), (185, 868), (212, 846), (232, 830), (254, 808), (275, 795), (295, 783), (313, 774)]+[tuple(q) for q in profile() if not 588 < q[0] < 622]      # 唇の合わせ目は、口の中へ抜けるので測らない
    for it in range(4):      # 一度では合いきらないので、当てては寄せる
        M = [(0, float(fz(v)), float(fy(u))-front(X, T, 0., float(fz(v)))) for v, u in PR]; K = [(x, z, y-(front(X, T, x, z)+front(X, T, -x, z))/2) for x, z, y in G]
        print('奥行きのずれ(u)', [round(k[2], 1) for k in K], '真ん中', [round(m[2], 1) for m in M[::4]])
        n = len(K); K += [(x, m[1], m[2]) for m, (v, _) in zip(M, PR) for x in (14, 28) if v < 330 or v > 660 and x < 20]; K += [(x, float(fz(v)), 0) for x in (48, 60) for v in (150, 300, 450, 600, 740)]
        sm = [.1]*len(M)+[1.]*n+[4.]*(len(K)-n); K = A(M+K); ok = np.isfinite(K[:, 2]); K, sm = K[ok], A(sm)[ok]; o = K[:, 0] > 0; K = np.r_[K, K[o]*[-1, 1, 1]]; sm = np.r_[sm, sm[o]]; f = RBF(K[:, :2], K[:, 2], kernel='linear', smoothing=sm)
        d = np.clip(f(np.stack([X[:, 0], np.clip(X[:, 2], 742, 885)], 1)), -12, 32); w = (1-ss(X[:, 1], -52, -20))*ss(X[:, 2], 736, 760)*(1-ss(X[:, 2], 874, 896)); X[:, 1] += d*w
    from scipy.spatial import cKDTree
    m = np.flatnonzero((X0[:, 2] > 736) & (np.abs(X0[:, 0]) < 60) & (X0[:, 1] < 0)); D = (X-X0)[m, 1]; t = cKDTree(X0[m]*[1, .5, 1]); e_, q_ = t.query(X0[m]*[1, .5, 1], k=90); w = np.exp(-(e_/5.)**2/2); o = (D[q_]*w).sum(1)/w.sum(1); k = ss(np.abs(X0[m, 0]), 15, 24); X[m, 1] = X0[m, 1]+D*(1-k)+o*k      # 頬・こめかみの寄せ方はなだらかに
    X = lips(slope(chin(fit(oblique(neck(fit(mild(X, 10)))))))); a, z = np.abs(X[:, 0]), X[:, 2]; X[:, 0] *= 1-.075*ss(a, 7, 12)*(1-ss(a, 15.5, 22))*ss(z, 781, 786)*(1-ss(z, 798, 806))*(1-ss(X[:, 1], -78, -68)); return X      # 小鼻の幅


# 斜め（36°）から見た向こう側の輪郭：高さ → 画面の横位置（送ってもらった斜めの絵から）
OBL = A([(739, -42), (744, -47), (749, -51.8), (754, -56.2), (757, -58.4), (760, -60.5), (763, -62.9), (766, -65), (771.8, -67.5), (777.7, -68.2), (783.6, -68.8), (789.5, -69.1), (795.4, -69.2), (801.3, -69.2), (807.2, -68.9), (813.1, -68.6), (819, -69)])


def oblique(X):
    """斜めから見た頬とあごの輪郭を、斜めの絵に合わせる。目・小鼻・口の場所と、正面の幅・横顔の線は動かさない"""
    from scipy.ndimage import gaussian_filter1d as g1
    X = X.copy(); X0 = X.copy(); c, s = np.cos(np.radians(36)), np.sin(np.radians(36)); zz = np.arange(738, 840, 1.5); to = np.interp(zz, *OBL.T)
    F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 725)]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.maximum(np.bincount(E.ravel(), minlength=len(X)), 1)[:, None]
    a, z = np.abs(X0[:, 0]), X0[:, 2]; ok = (a < 46) & (X0[:, 1] < 0); hs = [758, 768, 798, 806, 836]; gate = ss(a, np.interp(z, hs, [2, 13, 13, 22, 24]), np.interp(z, hs, [22, 33, 34, 38, 38]))*(1-ss(X0[:, 1], -36, -12))*ss(z, 734, 742); amp = ss(zz, 738, 745)*(1-ss(zz, 806, 828))
    m0 = None; D = np.zeros((len(X), 2))
    for _ in range(12):
        for g in (-1, 1):
            h = ok & (g*X[:, 0] < 0); q = g*X[:, 0]*c+X[:, 1]*s; m = g1(A([q[h & (np.abs(z-k) < 2.4)].min() for k in zz]), 1); m0 = m if m0 is None else m0; d = g1((m0+(to-m0)*amp)-m, 1.5)
            w = ss(1-np.clip((q-np.interp(z, zz, m))/22, 0, 1), 0, 1)*h*gate*np.interp(z, zz, d)*.8; D[:, 0] += w*g*c; D[:, 1] += w*s
        for l in range(3):      # 動かす量そのものを、まわりとならす
            t = np.zeros_like(D); np.add.at(t, E[:, 0], D[E[:, 1]]); np.add.at(t, E[:, 1], D[E[:, 0]]); D += (t/n-D)*.6*ok[:, None]*(gate > 0)[:, None]
        X = X0.copy(); X[:, :2] += D
    print('斜めの輪郭のずれ', np.round((to-m)[(zz > 752) & (zz < 818)][::4], 1).tolist()); return X


def slope(X):
    """小鼻と口角のわきに、ゆるい傾きを付ける。平らなままだと、真横から見て正面の絵の影が細い線に縮む"""
    from scipy.ndimage import gaussian_filter as gf
    from scipy.interpolate import RegularGridInterpolator as RG
    X = X.copy(); T = tris(X); xs, zs = np.arange(12., 34, 2), np.arange(758., 818, 3); R = np.stack([[front(X, T, g*x, z) for z in zs] for x in xs for g in (1, -1)]).reshape(len(xs), 2, -1).mean(1); D = R.copy()
    for i in range(len(xs)-2, -1, -1): D[i] = np.minimum(D[i], D[i+1]-.75)
    d = np.clip(gf(D-R, (.6, 1.2)), -3, 0); d[-1] = 0; a, z = np.abs(X[:, 0]), X[:, 2]; k = RG((xs, zs), d, bounds_error=False, fill_value=0)(np.stack([np.clip(a, 12, 32), z], 1))
    X[:, 1] += k*ss(a, 13.5, 17.5)*(1-ss(a, 29, 32))*ss(z, 760, 768)*(1-ss(z, 800, 812))*(1-ss(X[:, 1], -58, -46)); return X


def chin(X):
    """あごの裏を、横の絵の線まで上げる"""
    X = X.copy(); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]; X[:, 2] += 3.2*ss(z, 737, 743)*(1-ss(z, 748, 757))*(1-ss(a, 22, 38))*(1-ss(y, -46, -30))*ss(y, -84, -72)
    F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 700)]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.maximum(np.bincount(E.ravel(), minlength=len(X)), 1)[:, None]; w = (ss(z, 722, 732)*(1-ss(z, 747, 753))*(1-ss(a, 30, 40))*(1-ss(y, -40, -28)))[:, None]
    for _ in range(14): t = np.zeros_like(X); np.add.at(t, E[:, 0], X[E[:, 1]]); np.add.at(t, E[:, 1], X[E[:, 0]]); X += (t/n-X)*.5*w      # のどとの境の角を丸める
    return X


def lips(X):
    """唇の合わせ目を、正面の絵の線の形に曲げる（真ん中が低く、山があって、口角へ下がる）"""
    X = X.copy(); t = fz(SEAM(X[:, 0]/Q+CXF))-776.9; a = np.abs(X[:, 0]); X[:, 2] += t*np.exp(-((X[:, 2]-776.9)/6.)**2)*(1-ss(a, 17, 26))*(X[:, 1] < -55); return X


def SEAM(u, c=[]):
    if not c: from scipy.ndimage import gaussian_filter1d as g1; L = cv2.GaussianBlur(cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(np.float32).sum(2), (0, 0), 1.2); c.append(g1(588+L[588:618, 242:413].argmin(0).astype(float), 4))
    return np.interp(u, np.arange(242, 413), c[0])


def head():
    """頭と首の網（四角形）と、体の網"""
    P, F, uv, UV, *_ = B.load(); V = B.rig()[0]; X = warp(P); k = ss(X[:, 2], 600, 640)[:, None]; k = k*(np.abs(P[:, 0]) < 70)[:, None]; return X*k+V*(1-k), F, V


def fill(im, ok, lv=9):
    """使えない所を、周りの色でなだらかに埋める（粗い絵から細かい絵へ）"""
    I, W = [im*ok[..., None]], [ok.astype(np.float32)]
    for _ in range(lv):
        if min(W[-1].shape) < 3: break
        I.append(cv2.pyrDown(I[-1])); W.append(cv2.pyrDown(W[-1]))
    o = I[-1]/(W[-1][..., None]+1e-6)
    for i, w in list(zip(I, W))[-2::-1]: u = cv2.resize(o, w.shape[::-1], interpolation=cv2.INTER_LINEAR); k = np.clip(w, 0, 1)[..., None]; o = np.where(w[..., None] > 1e-4, i/(w[..., None]+1e-6), 0)*k+u*(1-k)
    return o


class Face:
    """体の点と向き → 肌の色。正面の絵と横の絵を、向きで混ぜる"""
    def __init__(s):
        im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(np.float32); s.raw = im; h, w = im.shape[:2]; L = im.max(2); hsv = cv2.cvtColor(im.astype(np.uint8), cv2.COLOR_BGR2HSV).astype(np.float32); s.im = {}
        bg = ((L > 200) & (hsv[..., 1] < 42)).astype(np.uint8); n, lb = cv2.connectedComponents(bg); edge = np.unique(np.r_[lb[0], lb[-1, 640:740]]); bg = np.isin(lb, edge[edge > 0]); dark = L < 105; blue = (im[..., 0] > im[..., 2]+4) & (L < 150)
        for k, (x0, x1, seed) in dict(f=(0, 660, (110, 330)), s=(690, 1345, (150, 1150))).items():
            d = np.zeros_like(dark); d[:, x0:x1] = dark[:, x0:x1]; n, lb = cv2.connectedComponents((d & ~cv2.dilate(bg.astype(np.uint8), np.ones((9, 9))).astype(bool)).astype(np.uint8)); hair = lb == lb[seed]; keep = np.zeros_like(hair)
            if k == 'f': keep[395:650, 175:480] = 1; keep[330:395, 170:485] = 1
            else: _e = np.zeros(keep.shape, np.uint8); cv2.fillPoly(_e, [A([(1072, 415), (1085, 396), (1108, 389), (1128, 398), (1142, 424), (1146, 455), (1136, 492), (1118, 528), (1092, 560), (1066, 570), (1055, 560), (1056, 500), (1064, 470), (1070, 440)])], 1); keep |= _e > 0      # 眉・目・鼻・口・耳は、元の線のまま
            if k == 'f': hair[150:335, 135:515] |= L[150:335, 135:515] < 165; hair[180:470, :150] = 1; hair[180:470, 508:660] = 1
            if k == 's': keep[325:670, 700:880] |= ~bg[325:670, 700:880]      # 目・眉・鼻・口の線も、そのまま使う
            soft_ = np.zeros_like(hair)
            if k == 'f': soft_[150:400, 150:508] = 1      # 額にかかる毛先と、その影は、絵のまま肌にも写す
            else: soft_[330:640, 940:1075] = 1; soft_[215:445, 790:945] = 1      # もみあげの毛先も
            keep |= soft_; bad = cv2.dilate((hair & ~keep).astype(np.uint8), np.ones((15, 15) if k == 'f' else (13, 13))).astype(bool) & ~keep; bad |= cv2.dilate((bg | blue).astype(np.uint8), np.ones((13, 13) if k == 'f' else (17, 17))).astype(bool); bad[:, :x0] = 1; bad[:, x1:] = 1; bad[745:] = 1; bad[:120] = 1; w_ = np.clip(cv2.distanceTransform((~bad).astype(np.uint8), cv2.DIST_L2, 5)/(12 if k == 's' else 26), 0, 1)[..., None]; s.im[k] = im*w_+fill(im, ~bad)*(1-w_); s.low = getattr(s, 'low', {}); s.low[k] = cv2.GaussianBlur(s.im[k], (0, 0), 16); s.bad = getattr(s, 'bad', {}); s.bad[k] = bad
        # 横の絵の色を、高さごと・左右ごとに、正面の絵の頬の色へ寄せる
        g = lambda k, a, b: cv2.GaussianBlur(s.im[k][:, a:b].mean(1).astype(np.float32), (1, 0), sigmaX=.1, sigmaY=30)
        m = g('s', 890, 970); s.gain = [np.clip(g('f', a, b)/m, .93, 1.1) for a, b in ((160, 200), (454, 494))]

    def seam(s, u):
        """正面の絵の、唇の合わせ目の線：横 px → 高さ px"""
        if not hasattr(s, 'sl'): from scipy.ndimage import gaussian_filter1d as g1; L = cv2.GaussianBlur(s.raw.sum(2), (0, 0), 1.2); s.sl = g1(588+L[588:618, 242:413].argmin(0).astype(float), 4)
        return np.interp(u, np.arange(242, 413), s.sl)

    def at(s, k, u, v, im=None): im = im or s.im; from scipy.ndimage import map_coordinates as mc; return np.stack([mc(im[k][..., i], [v, u], order=1, mode='nearest') for i in range(3)], 1)

    def __call__(s, p, n):
        v = 428-(p[:, 2]-814)/Q; vf = v; f = s.at('f', p[:, 0]/Q+CXF, vf); d = s.at('s', (p[:, 1]-YS)/Q+CXS, v); ear = ss(np.abs(p[:, 0]), 40.5, 43)*ss(p[:, 1], -46, -38)
        vi = np.clip(v, 420, 690).astype(int); r = ss(p[:, 0], -12, 12)[:, None]; d = d*(s.gain[0][vi]*(1-r)+s.gain[1][vi]*r)
        a = np.abs(p[:, 0]); e = np.interp(v, [380, 430, 490, 588, 648, 698, 726, 740], [42, 41.7, 41.5, 40.5, 37, 29.5, 15, 6]); g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])); face = np.maximum((1-ss(a, 31, 34))*ss(p[:, 2], 802, 806)*(1-ss(p[:, 2], 833, 837)), (1-ss(a, 20, 23))*ss(p[:, 2], 758, 762)*(1-ss(p[:, 2], 783, 786))); face = np.maximum(face, (1-ss(a, 21, 27))*ss(a, 8, 12)*ss(p[:, 2], 776, 781)*(1-ss(p[:, 2], 798, 806))); ey = (1-ss(a, 28, 33))*ss(p[:, 2], 802, 806)*(1-ss(p[:, 2], 826, 836)); wg = ss(a, 9, 11.5)*(1-ss(a, 18, 24))*ss(p[:, 2], 780, 785)*(1-ss(p[:, 2], 802, 808)); rd = (1-ss(a, 8, 11))*ss(p[:, 2], 776, 782)*(1-ss(p[:, 2], 836, 846)); mo = (1-ss(a, 17, 20))*np.exp(-((v-605)/7)**4); ey = np.maximum.reduce([ey, wg, rd, mo]); zz = [745, 762, 768, 779, 783, 802, 807, 820, 826, 836, 850]; x0 = np.interp(p[:, 2], zz, [16, 17, 23, 23, 18, 18, 33, 33, 32, 32, 30]); x1 = np.interp(p[:, 2], zz, [26, 27, 34, 34, 28, 28, 40, 40, 40, 40, 40])      # 正面の絵を使うのは、この幅まで。外は横の絵（目尻・小鼻・口角も）
        k = ((1-ss(a, x0, x1))*(1-ear)*ss(-p[:, 1], 18, 32)*np.maximum(1-ss(g, 44, 62), (1-ss(a, 14, 17))*ss(p[:, 2], 764, 768)*(1-ss(p[:, 2], 781, 784))))[:, None]; q = np.clip(p[:, 1]-YS, None, 0)/Q+CXS; fl = s.at('f', p[:, 0]/Q+CXF, v, s.low); dl = s.at('s', (p[:, 1]-YS)/Q+CXS, v, s.low)*(s.gain[0][vi]*(1-r)+s.gain[1][vi]*r)
        w = ((1-ss(a, e-12, e-.5))*(1-ear)*ss(-p[:, 1], 14, 32)*(1-ss(g, 48, 86)))[:, None]; lo = dl*(1-w)+fl*w; un = (np.maximum(ss(-n[:, 2], .3, .6)*(1-ss(p[:, 2], 756, 764)), 1-ss(p[:, 2], 745, 751))*(p[:, 1] < -5))[:, None]; o = np.exp(np.log((d+2)/(dl+2))*(1-k)+np.log((f+2)/(fl+2))*k)*lo; ml = (np.exp(-((v-SEAM(p[:, 0]/Q+CXF))/2.2)**2)*(1-ss(a, 16, 19))*(p[:, 1] < -60)*.75)[:, None]; o = o*(1-ml)+A([[52, 56, 92.]])*ml; return o*(1-un)+(lo*.5+A([[96, 134, 190.]])*.5)*.93*un      # あごの裏は、輪郭線を写さず、なだらかな影だけ


def soft(X, r=3.2):
    """細かい凹凸をならした面の向き（どちらの絵を貼るかを決める）"""
    from scipy.spatial import cKDTree
    T = tris(X); n = np.cross(X[T[:, 1]]-X[T[:, 0]], X[T[:, 2]]-X[T[:, 0]]); c = X[T].mean(1); n = n*np.sign((n*(c-[0, -20, 805])).sum(1).mean()); t = cKDTree(c); o = np.tile([0, -1., 0], (len(X), 1)); m = np.flatnonzero(X[:, 2] > 735)
    for i, q in zip(m, t.query_ball_point(X[m], r)):
        if q: v = n[q].sum(0); o[i] = v/(np.linalg.norm(v)+1e-9)
    return o


def eyes(X, F):
    """まぶたの奥の、目の玉の前だけ。色は正面の絵から"""
    o = []; T = tris(X)
    for px in (238., 416.):
        cx, cz = float(fx(px)), float(fz(430)); g = np.sign(cx); a, b = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 7)); q = [front(X, T, cx+g*e, cz) for e in (-10.8, 10.8)]; l = np.mean([front(X, T, cx, cz+e) for e in (4.2, -4.2)]); t = (a*g+1)/2; m = (q[0]+q[1])/2-l; P = np.stack([cx+a*11.4, q[0]*(1-t)+q[1]*t-(m-.9)*(1-a*a)+2.*a*a+1.2*b*b+2.2*np.clip(-b, 0, 1)**2, cz+b*5.2], 2)
        i = np.arange(66).reshape(6, 11); q = np.arange(77).reshape(7, 11); f = np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:], q[1:, :-1]], 2).reshape(-1, 4); o.append((P.reshape(-1, 3), f))
    n = 25; X_ = np.linspace(-1, 1, n); m = (np.abs(X[:, 0]) < 3) & (np.abs(X[:, 2]-float(fz(606))) < 4) & (X[:, 1] < -70); y0 = X[m, 1].min(); a, b = np.meshgrid(X_, np.linspace(-1, 1, 4)); yy = A([np.nanmin([front(X, T, x*17.8, float(fz(607))+e) for e in (2.2, -2.2)]) for x in X_]); yy = np.where(np.isfinite(yy), yy, y0+12); P = np.stack([a*17.8, yy[None]+2.6+a*0, fz(SEAM(a*17.8/Q+CXF))+b*2.6], 2); q = np.arange(4*n).reshape(4, n); o.append((P.reshape(-1, 3), np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:], q[1:, :-1]], 2).reshape(-1, 4)))      # 唇の合わせ目の奥
    return o


# ── 髪：設定画の正面・横・後ろの輪郭をそのまま断面にした形。絵の毛流れと毛先を貼る ──────
C0 = A([0, -26., 838.])
VIEW = dict(f=(0, 660, CXF), s=(690, 1345, CXS), b=(1385, 2016, CXB))


def small(m, n=700):
    """毛の照りが抜けた、小さな穴を埋める"""
    k, lb, st, _ = cv2.connectedComponentsWithStats((~m.astype(bool)).astype(np.uint8), connectivity=4); return m.astype(bool) | ((st[lb, 4] < n) & (lb > 0))


def sil(k):
    """絵の背景でない所（跳ねた細い毛は除く）"""
    im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png'); x0, x1, _ = VIEW[k]; p = im[:, x0:x1].astype(int); m = ~((p.min(2) > 196) & (np.ptp(p, axis=2) < 30)); m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))); n, lb, st, _ = cv2.connectedComponentsWithStats(m); i = 1+np.argmax(st[1:, 4]); m = (lb == i).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (21, 21)))
    y = np.flatnonzero(m.any(1)); return y, A([np.flatnonzero(m[r])[0] for r in y])+x0, A([np.flatnonzero(m[r])[-1] for r in y])+x0


class Hair:
    NAPE = (765, 772)
    """断面：高さごとに、前後左右の端が三枚の絵の輪郭と一致する丸み"""
    def __init__(s):
        from scipy.ndimage import gaussian_filter1d as g
        yf, a, b = sil('f'); yb, c, d = sil('b'); ys, e, f = sil('s'); top = yf[0]; q = np.r_[0:4, 4:576:4]; P = {}
        r = lambda y, v, k: np.interp(q, (y-y[0])*k, v)
        L = np.maximum(r(yf, (b-CXF)*Q, 1), r(yb, (CXB-c)*Q, 1)*0-99); R = r(yf, (a-CXF)*Q, 1); low = ss(q, 440, 480); wb = np.interp(q, [440, 480, 520, 545, 575], [50, 48, 42, 40, 37.]); L, R = L*(1-low)+wb*low, R*(1-low)-wb*low; ks = (470.)/(470-(ys[0]-top)); F = r(ys, fy(e), ks); f = fy(f); f[ys > 622] = 9.8-.115*(ys[ys > 622]-622); B_ = r(ys, f, ks); s.z = fz(top+q); s.top = s.z[0]
        s.ks, s.ys0, s.yf0 = ks, ys[0], top; s.L, s.R, s.F, s.B = [g(v.astype(float), 1.2) for v in (L, R, F, B_)]
        im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(np.float32); s.im = im; lum = im.max(2); s.a = {}
        for k, (x0, x1, _) in VIEW.items(): p = im[:, x0:x1]; dk = ((p.max(2) < 118) & (np.ptp(p, axis=2) < 46) & ~((p[..., 0] > p[..., 2]+9))).astype(np.uint8); dk = cv2.morphologyEx(dk, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))); n, lb = cv2.connectedComponents(cv2.erode(dk, np.ones((3, 3)))); i = lb[dict(f=110, s=150, b=250)[k], dict(f=330, s=1150, b=1676)[k]-x0]; m = cv2.dilate((lb == i).astype(np.uint8), np.ones((3, 3))); m = np.where(lum[:, x0:x1] > 120, 0, m) if k != 'b' else m; from scipy import ndimage as ndi; m = ndi.binary_fill_holes(m) if k != 'f' else m; z_ = np.zeros_like(lum[:, x0:x1], bool); z_[190:330, 180:500] = 1; m = m | (z_ & (lum[:, x0:x1] < 128)) if k == 'f' else m; m = small(m); e_ = cv2.morphologyEx(np.pad(m.astype(np.uint8), 30, mode='edge'), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (19, 19) if k == 'f' else (9, 9)))[30:-30, 30:-30].astype(bool); m = e_ if k != 'b' else m; w = np.zeros(lum.shape, np.float32); w[:, x0:x1] = cv2.GaussianBlur(cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3) if k == 'f' else (7, 7))).astype(np.float32), (0, 0), 1.2 if k == 'b' else 4.5); w = w if k == 'b' else ss(w, .3, .7).astype(np.float32); w[dict(f=720, s=626, b=640)[k]:] = 0; s.a[k] = w

        s.hair = {}
        for k in VIEW: o = cv2.erode((s.a[k] > .6).astype(np.uint8), np.ones((3, 3))).astype(bool); w = np.clip(cv2.GaussianBlur(o.astype(np.float32), (0, 0), 1.), 0, 1)[..., None]*o[..., None]; s.hair[k] = im*w+fill(im, o)*.8*(1-w)
        q = np.arange(190, 470); H = A([np.r_[np.flatnonzero(s.a['s'][int(s.ys0+(v-s.yf0)/ks)] > .5), 9999][0] for v in q], float); ok = H < 1100; s.hz = fz(q); s.hy = g(fy(np.interp(q, q[ok], H[ok])), 5.)      # 横の絵の、髪の前の縁

    def ext(s, z): z = np.maximum(z, 766); return [np.interp(-z, -s.z, v) for v in (s.L, s.R, s.F, s.B)]
    def rad(s, d):
        """中心から向き d へ、輪郭の面までの長さ"""
        t = np.linspace(8, 100, 185); p = C0+d[:, None]*t[None, :, None]; L, R, F, B_ = s.ext(p[..., 2]); xc, yc = (L+R)/2, (F+B_)/2; g = (np.abs(p[..., 0]-xc)/((L-R)/2+1e-3))**2.25+(np.abs(p[..., 1]-yc)/((B_-F)/2+1e-3))**2.25+(p[..., 2] > s.top)*9+9*(np.abs(p[..., 0]) > 39)*(p[..., 1] < np.interp(-p[..., 2], -s.hz, s.hy))*(p[..., 2] > 805); i = np.argmax(g > 1, 1); i = np.where((g > 1).any(1), np.maximum(i, 1), 184); r = np.arange(len(d)); g0, g1 = g[r, i-1], np.minimum(g[r, i], 3); return t[i-1]+(t[i]-t[i-1])*np.clip((1-g0)/(g1-g0+1e-6), 0, 1)

    def uvs(s, p): p = p.copy(); t = ss(p[:, 2], 868, s.top+1); p[:, 2] -= 7*t; p[:, 0] *= 1-.05*t; v = 428-(p[:, 2]-814)/Q; vs = s.ys0+(v-s.yf0)/s.ks; return dict(f=(p[:, 0]/Q+CXF, v), s=((p[:, 1]-YS)/Q+CXS, vs), b=(CXB-p[:, 0]/Q, v))
    def mix(s, d, p, n=None): a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])) if n is not None else a; f = (1-ss(g, 48, 64))*(1-ss(a, 66, 78)); kb = ss(-p[:, 0], 0, 6)*(1-ss(-p[:, 0], 28, 42))*ss(p[:, 2], 826, 834)*(1-ss(a, 60, 72)); f = np.maximum(f, kb); b = ss(a, 118, 140); return dict(f=f, s=1-f-b, b=b)
    def alpha(s, p, d, n=None):
        from scipy.ndimage import map_coordinates as mc
        u, w = s.uvs(p), s.mix(d, p, n); g = {k: mc(s.a[k], [u[k][1], u[k][0]], order=1, mode='nearest') for k in 'fsb'}; a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); x_, v_ = u['f']; f = g['f']*(1-ss(v_, 425, 446)); us, vs = u['s']; e = np.maximum(f*w['f'], g['s']*(1-w['f'])); e = np.maximum(e, ss(np.abs(p[:, 0]), 40.5, 43)*ss(p[:, 1]-np.interp(-p[:, 2], -s.hz, s.hy), -5, -2)*(1-ss(v_, 415, 440))*(p[:, 1] < -30)*(n is not None)); e = np.maximum(e, ss(-p[:, 0], 31, 35)*ss(p[:, 2]+.9*np.minimum(-p[:, 0]-36, 0), 841, 850)*(p[:, 1] < -25)*(n is not None)); return np.where(p[:, 2] > 868, 1., (e*(1-w['b'])+g['b']*w['b'])*ss(p[:, 2], *s.NAPE))
    def color(s, p, d, n=None):
        from scipy.ndimage import map_coordinates as mc
        u, w = s.uvs(p), s.mix(d, p, n); k = mc(s.a['s'], [u['s'][1], u['s'][0]], order=1, mode='nearest')*1.; k = np.where((p[:, 1] < -30) & (p[:, 2] < 875), ss(k, .2, .8), 1); w = dict(f=w['f']+w['s']*(1-k), s=w['s']*k, b=w['b']); c = sum(w[k][:, None]*np.stack([mc(s.hair[k][..., i], [u[k][1], u[k][0]], order=1, mode='nearest') for i in range(3)], 1) for k in 'fsb'); return np.minimum(c, c[:, :1]*1.08+5)      # 肌の赤みが毛先へにじまないように

    def sink(s, X):
        """頭の骨は、髪の面より内側へ"""
        D = X-C0; r = np.linalg.norm(D, axis=1); d = D/r[:, None]; m = (X[:, 2] > 790) & (np.abs(X[:, 0]) < 60); o = X.copy(); q = s.rad(d[m]); fw = ss(-d[m][:, 1], .3, .55); k = ss(X[m, 2], 800, 850)*(1-fw)+ss(X[m, 2], 858, 888)*fw; o[m] = C0+d[m]*(np.minimum(r[m], (q-4.5)*k+r[m]*(1-k)))[:, None]; return o


def skullR(X):
    from scipy.spatial import cKDTree
    m = (X[:, 2] > 735) & (np.hypot(X[:, 0], X[:, 1]-0) < 74+ss(X[:, 2], 752, 775)*40-ss(-X[:, 2], -752, -740)*30) & ((np.abs(X[:, 0]) < 39.5) | (X[:, 2] > 835) | (X[:, 1] > -2) | (X[:, 1] < -34)); Y = X[m]-C0; r = np.linalg.norm(Y, axis=1); o = r > 30; t = cKDTree(Y[o]/r[o][:, None]); r = r[o]
    def f(d): e, i = t.query(d, k=8); w = np.exp(-(e/(e[:, 3:4]*.7+1e-4))**2)+1e-9; return (r[i]*w).sum(1)/w.sum(1)
    return f


def vn(P):
    """網の目の向き"""
    a = np.gradient(np.concatenate([P[-3:-1], P, P[1:3]]), axis=0)[2:-2]; b = np.gradient(P, axis=1); n = np.cross(b, a); n /= np.linalg.norm(n, axis=2, keepdims=True)+1e-9; n *= np.sign((n*(P-C0)).sum(2, keepdims=True)); return n


def cap(h, X, nb=120, nq=54):
    """髪の面。生え際の外は、毛先の形で透ける"""
    b = np.linspace(0, 2*np.pi, nb+1); q = np.radians(np.r_[np.linspace(1, 60, 20), np.linspace(62, 150, nq-20)]); d = np.stack([np.sin(b)[:, None]*np.sin(q), -np.cos(b)[:, None]*np.sin(q), np.cos(q)+b[:, None]*0], -1); D = d.reshape(-1, 3); r, sk = h.rad(D), skullR(X)(D); P = C0+D*r[:, None]
    from scipy import ndimage as ndi
    for _ in range(3):      # 絵は真っすぐ写す：出来た面の場所で、生え際と色を引き直す
        N = ndi.gaussian_filter(vn(P.reshape(nb+1, nq, 3)), (1.5, 1.5, 0)).reshape(-1, 3); a = h.alpha(P, D, N).reshape(nb+1, nq); hard = a > .5; ds = ndi.distance_transform_edt(np.pad(hard, ((20, 20), (0, 0)), mode='wrap'))[20:-20]; bang = ss(-D[:, 1], .5, .7)*(.42*ss(-P[:, 0], 6, 20)+.3*ss(P[:, 0], 18, 28))*ss(P[:, 2], 832, 838); lift = ss(ds.reshape(-1)-1.2, 0, np.where((np.abs(D[:, 0]) > .5) & (D[:, 1] < .35), 2.2, 5)); bang = bang*0; lim = ss(D[:, 2], -.45, .05)      # 生え際は肌へ寄り、奥ほど輪郭まで持ち上がる
        L = h.color(P, D, N).mean(1).reshape(nb+1, nq); L = np.pad(L, ((8, 8), (0, 0)), mode='wrap'); rel = (ndi.gaussian_filter(L, .8)-ndi.gaussian_filter(L, 5))[8:-8].reshape(-1); sd = 1.1+.9*ss(np.abs(D[:, 0]), .5, .7)*ss(-D[:, 1], -.1, .15); r2 = np.maximum(sk+sd, r)*lift+(sk+sd)*(1-lift); r2 = np.where((np.abs(D[:, 0]) > .55), np.minimum(r2, np.maximum(r+.3, sk+sd-.1)), r2); r2 = r2+np.clip(rel*.07, -1.2, 1.4)*lift
        fr = np.maximum(ss(-D[:, 1], .15, .4), ss(-P[:, 1], 14, 26)*(P[:, 2] > 804)); win = ss(-D[:, 0], -.30, -.12)*(1-ss(-D[:, 0], .56, .70))*ss(-D[:, 1], .38, .55); e_ = ds.reshape(-1); cl = sk+.9+win*(7.3+1.1*np.clip(e_, 0, 20))+np.clip(ds.reshape(-1)-.6, 0, 99)*1.2+.3*np.clip(ds.reshape(-1)-3, 0, 99)**2+60*(1-fr); r2 = np.minimum(r2, cl); e_ = ds.reshape(-1); r2 = np.maximum(r2, (sk+1.1)+np.minimum(np.maximum(sk+1.1, r)-sk-1.1, 7.+1.*np.clip(e_, 0, 20))*win*ss(e_, -4, 0))      # 前髪：毛先は額に付き、奥ほどふくらむ
        r2 = r2.reshape(nb+1, nq); r2[-1] = r2[0]; r2 = ndi.gaussian_filter(np.pad(r2, ((8, 8), (0, 0)), mode='wrap'), (.8, .6))[8:-8]; r3 = ndi.gaussian_filter(np.pad(r2, ((12, 12), (0, 0)), mode='wrap'), (3., 2.2))[12:-12]; Pk = P.reshape(nb+1, nq, 3); tk = ss(np.abs(Pk[..., 0]), 30, 40)*ss(-Pk[..., 1], 22, 34)*ss(Pk[..., 2], 806, 818); r2 = np.minimum(r2*(1-tk)+r3*tk, cl.reshape(nb+1, nq)+.4); V = C0+d*r2[..., None]; P = V.reshape(-1, 3)
    N = ndi.gaussian_filter(vn(P.reshape(nb+1, nq, 3)), (1.5, 1.5, 0)).reshape(-1, 3); a = h.alpha(P, D, N).reshape(nb+1, nq); V = P.reshape(nb+1, nq, 3); top = C0+A([0, 0, r2[:, 0].mean()+.15]); i, j = np.meshgrid(np.arange(nb), np.arange(nq-1), indexing='ij'); k = (i*nq+j).ravel(); near = ndi.maximum_filter(np.pad(a, ((4, 4), (0, 0)), mode='wrap'), 5)[4:-4]; ok = (near[:-1, :-1].ravel() > .03) & (V[:-1, :-1, 2].ravel() > 761)
    V[-1] = V[0]; Vs = V.copy(); V = temple(V, a); h.rim = rim(a, V, C0+D.reshape(nb+1, nq, 3)*sk.reshape(nb+1, nq, 1), d); k = k[ok]; F = np.concatenate([np.stack([k, k+1, k+nq+1], 1), np.stack([k, k+nq+1, k+nq], 1)]); V = np.r_[V.reshape(-1, 3), top[None]]; n = len(V)-1; F = np.r_[F, np.stack([np.full(nb, n), np.arange(nb)*nq, (np.arange(nb)+1)*nq], 1)]; dd = np.r_[D, [[0, 0, 1.]]]; return V, F, np.r_[Vs.reshape(-1, 3), top[None]], dd, np.r_[N, [[0, 0, 1.]]]


# 斜め（36°）から見た、向こう側の髪の輪郭：高さ → 画面の横位置
OBH = A([(806, -65.6), (812, -68.1), (819, -70.6), (826, -72.4), (832, -74), (839, -75.6), (845, -76.3), (849, -75.6), (855, -73.4), (862, -71.6)], float)


def temple(V, a):
    """こめかみの髪に厚みを付けて、斜めから見た髪の輪郭を設定画に合わせる（眉の下まで、顔のふちに沿わせる）"""
    from scipy import ndimage as ndi
    V = V.copy(); c, s = np.cos(np.radians(36)), np.sin(np.radians(36)); zz = np.arange(800, 866, 2.); to = np.interp(zz, *OBH.T); vis = a > .4; amp = ss(zz, 803, 812)*(1-ss(zz, 850, 864))*.12; Wd = A([np.abs(V[vis & (np.abs(V[..., 2]-z) < 3), 0]).max(initial=1) for z in zz])      # 正面の幅は越えない
    for _ in range(3):
        for g in (-1, 1):
            q = g*V[..., 0]*c+V[..., 1]*s; h = vis & (g*V[..., 0] < -10) & (V[..., 1] < 8); m = A([q[h & (np.abs(V[..., 2]-z) < 3)].min(initial=99) for z in zz]); ok = m < 90; m = np.interp(zz, zz[ok], m[ok]); d = ndi.gaussian_filter1d(np.clip(m-to, -3, 12)*amp, 1.)
            w = ss(1-np.clip((q-np.interp(V[..., 2], zz, m))/20, 0, 1), 0, 1)*(g*V[..., 0] < 0)*ss(V[..., 1], 14, -6)*np.interp(V[..., 2], zz, d)*.8; w = ndi.gaussian_filter(np.pad(w, ((8, 8), (0, 0)), mode='wrap'), (1, 1))[8:-8]; V[..., 0] -= w*g*c; V[..., 1] -= w*s; W_ = np.maximum(np.interp(V[..., 2], zz, Wd), 1); V[..., 0] = np.where(w > 1e-3, np.clip(V[..., 0], -W_, W_), V[..., 0])
    print('髪の輪郭のずれ', np.round((to-m)[4:26:3], 1).tolist()); V[-1] = V[0]; return V


def rim(a, V, K, d):
    """前髪の毛先の裏を、額まで閉じる帯。横やななめから見て、すき間ができないように"""
    from scipy.ndimage import gaussian_filter1d as g1; o = []; nb = len(a)-1
    for c in list(range(-26, 27)):
        i = c % nb; t = np.flatnonzero(a[i] > .45); j = int(t[-1]) if len(t) else 0
        if not 4 < j < a.shape[1]-3: o.append(None); continue
        f = np.clip((a[i, j]-.45)/(a[i, j]-a[i, j+1]+1e-6), 0, 1); L = lambda M, e: M[i, j]*(1-f)+M[i, j+1]*f if e == 0 else M[i, max(j-e, 0)]*(1-f)+M[i, max(j-e, 0)+1]*f
        o.append(np.stack([L(V, 0), L(V, 0)*.55+L(K, 1)*.45, L(K, 1)-(L(K, 1)-C0)*.012]))
    q = [i for i, e in enumerate(o) if e is not None]; P = np.stack([o[i] for i in q]); P[:, 1:] = g1(P[:, 1:], 1.6, axis=0, mode='nearest'); P[:, 0] = g1(P[:, 0], .6, axis=0, mode='nearest'); n = len(P); i, j = np.meshgrid(np.arange(n-1), np.arange(2), indexing='ij'); g_ = np.linalg.norm(P[:, 0]-P[:, 2], axis=1) < 22; m = ((np.linalg.norm(P[1:, 0]-P[:-1, 0], axis=1) < 18) & g_[1:] & g_[:-1])[i.ravel()]; k = (i*3+j).ravel()[m]; F = np.r_[np.stack([k, k+3, k+4], 1), np.stack([k, k+4, k+1], 1)]; return P.reshape(-1, 3), np.r_[F, F[:, ::-1]]


def under(h, p):
    """こめかみで、髪の下にのぞく肌を毛の色にしておく所"""
    return ss(np.abs(p[:, 0]), 38.4, 39.6)*ss(p[:, 1]-np.interp(-p[:, 2], -h.hz, h.hy), .5, 3)*(p[:, 1] < -28)*ss(p[:, 2], 808, 814)*(p[:, 2] < 880)


def strays(h):
    """てっぺんで跳ねる細い毛。設定画の正面・後ろの上の輪郭どおり"""
    out = []
    for a, b, c, w in (((4, -18, 0), (-4, -30, 7), (-17, -34, 5.5), 2.6), ((2, -12, 0), (-6, -20, 8), (-16, -20, 8.5), 2.2), ((-2, -8, 0), (9, -14, 6), (21, -20, 3), 2.8), ((0, 2, 0), (10, 8, 5.5), (22, 10, 1.5), 2.6), ((-1, 6, 0), (-10, 14, 5), (-23, 18, 0), 2.8), ((3, 8, 0), (3, 22, 4), (9, 34, -4), 2.4), ((-3, -22, 0), (6, -40, 5), (17, -52, 0), 2.4)):
        z0 = h.top-1.5; P = A([(p[0], p[1], p[2]) for p in (a, b, c)], float); t = np.linspace(0, 1, 9)[:, None]; C = (1-t)**2*P[0]+2*t*(1-t)*(P[1]+[0, 0, 2])+t*t*P[2]; d = np.c_[C[:, :2]-C0[:2], np.full(9, z0-C0[2])]; d /= np.linalg.norm(d, axis=1, keepdims=True); base = C0+d*h.rad(d)[:, None]; V = base+np.c_[np.zeros((9, 2)), C[:, 2]*.42-1.2*(1-t[:, 0])]; import kyubi_shape as KS; V = V+[0, 0, .8]; G, f, _, _ = KS.tube(V, w*np.interp(t[:, 0], [0, .3, .7, 1], [.7, .9, .5, .04])*.42, 5); out.append((G, f)); continue
    import kyubi_shape as KS      # 額のわき（本人の右）へ垂れる毛束。前髪の先から、こめかみのふちに沿って眉の高さまで
    for i, (y0, y1, y2, zt, w) in enumerate(((-66, -64.5, -61, 831, 1.6), (-62, -61, -54, 819, 2.6), (-59, -58, -53.5, 824, 1.9), (-56, -54, -48, 812, 2.8), (-52, -50.5, -46.5, 815, 2.1), (-48, -46.5, -42, 806, 2.6))):
        t = np.linspace(0, 1, 9)[:, None]; a, b, c = A([-31.5-i*.5, y0+2, 856-i*.8]), A([-44.2-.25*i, y1-.5, 842.]), A([-41.2-.15*i, y2, zt]); C = (1-t)**2*a+2*t*(1-t)*b+t*t*c; G, f, _, _ = KS.tube(C, w*np.interp(t[:, 0], [0, .35, .7, 1], [.8, 1, .7, .06]), 5); out.append((G, f))
    # 前髪の先の毛束（額の前へ流れ、先が細く落ちる）
    for x0, y0, x1, y1, x2, y2, zt, w in ((-9, -76, -15, -88, -20, -86, 846, 1.5), (-13, -75.5, -21, -87.5, -28.5, -83.5, 838, 2.6), (-17, -74, -24, -86, -29.5, -82, 841, 1.8), (-22, -72, -30, -82, -37, -75.5, 832, 2.7), (-28, -67, -36, -75, -39.5, -69, 836, 2.0)):
        t = np.linspace(0, 1, 9)[:, None]; C = (1-t)**2*A([x0, y0, 860.])+2*t*(1-t)*A([x1, y1, 854.])+t*t*A([x2, y2, zt]); G, f, _, _ = KS.tube(C, w*np.interp(t[:, 0], [0, .35, .7, 1], [.8, 1, .65, .05]), 5); out.append((G, f))
    return out


def locks(X):
    """前髪の束は、面の毛先と肌へ写した絵で足りるので、別に垂らさない（浮いて見えた）"""
    return []
