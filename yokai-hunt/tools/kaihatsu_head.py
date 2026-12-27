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


def warp(P):
    s = A([(e[0]-380)/4 for e in SIDE]), bz(SIDE[:, 1]); t = fy(SIDE[:, 2]), fz(SIDE[:, 3]); f = RBF(np.stack(s, 1), np.stack(t, 1)-np.stack(s, 1), kernel='thin_plate_spline', smoothing=.4)
    X = P.copy(); lim = np.stack([np.clip(P[:, 1], -100, 60), np.clip(P[:, 2], 720, 900)], 1); X[:, 1:] += f(lim)
    s2 = np.stack([bx(FRONT[:, 0]), bz(FRONT[:, 1])], 1); y0 = A([-75.]*len(s2)); y0[32:36] = -20; y0[[20, 21, 22, 23, 30, 31, 36, 37]] = -35; y0[38:41] = -35; s3 = s2.copy(); s3[:, 1] += f(np.stack([y0, s2[:, 1]], 1))[:, 1]
    t2 = np.stack([fx(FRONT[:, 2]), fz(FRONT[:, 3])], 1); g = RBF(s3, t2-s3, kernel='thin_plate_spline', smoothing=.3); d = g(np.stack([X[:, 0], np.clip(X[:, 2], 735, 905)], 1)); fr = 1-ss(X[:, 1], -40, -8)*.75; X[:, 0] += d[:, 0]; X[:, 2] += d[:, 1]*fr; j = ss(X[:, 2], 738, 752)*(1-ss(X[:, 2], 758, 782))*ss(np.abs(X[:, 0]), 14, 30); X[:, 0] *= 1+.015*j; return X


def head():
    """頭と首の網（四角形）と、体の網"""
    P, F, uv, UV, *_ = B.load(); V = B.rig()[0]; X = warp(P); k = ss(X[:, 2], 722, 752)[:, None]; k = k*(np.abs(P[:, 0]) < 70)[:, None]; return X*k+V*(1-k), F, V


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
            if k == 's': bg[330:480, 700:915] = 1; bg[470:660, 700:880] = 1      # 横の絵の目・鼻・口は使わない
            bad = cv2.dilate((hair & ~keep).astype(np.uint8), np.ones((41, 41) if k == 'f' else (27, 27))).astype(bool) & ~keep; bad |= cv2.dilate((bg | blue).astype(np.uint8), np.ones((31, 31))).astype(bool); bad[:, :x0] = 1; bad[:, x1:] = 1; bad[745:] = 1; bad[:180] = 1; w_ = np.clip(cv2.distanceTransform((~bad).astype(np.uint8), cv2.DIST_L2, 5)/(80 if k == 's' else 16), 0, 1)[..., None]; s.im[k] = im*w_+fill(im, ~bad)*(1-w_); s.bad = getattr(s, 'bad', {}); s.bad[k] = bad
        s.gain = s.im['f'][470:560, 150:190].reshape(-1, 3).mean(0)/s.im['s'][470:560, 900:960].reshape(-1, 3).mean(0)

    def at(s, k, u, v): from scipy.ndimage import map_coordinates as mc; return np.stack([mc(s.im[k][..., i], [v, u], order=1, mode='nearest') for i in range(3)], 1)

    def __call__(s, p, n):
        v = 428-(p[:, 2]-814)/Q; f = s.at('f', p[:, 0]/Q+CXF, v); d = s.at('s', (p[:, 1]-YS)/Q+CXS, v); ear = ss(np.abs(p[:, 0]), 40.5, 43)*ss(p[:, 1], -46, -38)
        d = d*s.gain; k = ((1-ss(np.abs(p[:, 0])+np.clip(p[:, 2]-835, 0, 12)*.2, np.interp(p[:, 2], [748, 756, 767, 780, 800], [6, 17, 25, 29.5, 31]), np.interp(p[:, 2], [748, 756, 767, 780, 800], [12, 24, 32, 37, 38.5])))*(1-ear)*ss(-p[:, 1], 28, 40))[:, None]; return d*(1-k)+f*k


def eyes(X, F):
    """まぶたの奥の、目の玉の前だけ。色は正面の絵から"""
    o = []
    for px in (238., 416.):
        cx, cz = float(fx(px)), float(fz(430)); m = (np.hypot((X[:, 0]-cx)/11, (X[:, 2]-cz)/4.5) < 1.1) & (X[:, 1] < -60); y0 = np.percentile(X[m, 1], 40); a, b = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 7)); P = np.stack([cx+a*12, y0+1.0+3.4*a*a+1.5*b*b+cx*a*np.sign(cx)*0, cz+b*6.5], 2)
        P[..., 1] += .10*np.clip((P[..., 0]-cx)*np.sign(cx), 0, 99)*1.6; i = np.arange(66).reshape(6, 11); q = np.arange(77).reshape(7, 11); f = np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:], q[1:, :-1]], 2).reshape(-1, 4); o.append((P.reshape(-1, 3), f))
    return o


# ── 髪：設定画の正面・横・後ろの輪郭をそのまま断面にした形。絵の毛流れと毛先を貼る ──────
C0 = A([0, -26., 838.])
VIEW = dict(f=(0, 660, CXF), s=(690, 1345, CXS), b=(1385, 2016, CXB))


def sil(k):
    """絵の背景でない所（跳ねた細い毛は除く）"""
    im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png'); x0, x1, _ = VIEW[k]; p = im[:, x0:x1].astype(int); m = ~((p.min(2) > 196) & (np.ptp(p, axis=2) < 30)); m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5))); n, lb, st, _ = cv2.connectedComponentsWithStats(m); i = 1+np.argmax(st[1:, 4]); m = (lb == i).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (21, 21)))
    y = np.flatnonzero(m.any(1)); return y, A([np.flatnonzero(m[r])[0] for r in y])+x0, A([np.flatnonzero(m[r])[-1] for r in y])+x0


class Hair:
    NAPE = (760, 770)
    """断面：高さごとに、前後左右の端が三枚の絵の輪郭と一致する丸み"""
    def __init__(s):
        from scipy.ndimage import gaussian_filter1d as g
        yf, a, b = sil('f'); yb, c, d = sil('b'); ys, e, f = sil('s'); top = yf[0]; q = np.r_[0:4, 4:470:4]; P = {}
        r = lambda y, v, k: np.interp(q, (y-y[0])*k, v)
        L = np.maximum(r(yf, (b-CXF)*Q, 1), r(yb, (CXB-c)*Q, 1)*0-99); R = r(yf, (a-CXF)*Q, 1); ks = (470.)/(470-(ys[0]-top)); F = r(ys, fy(e), ks); B_ = r(ys, fy(f), ks); s.z = fz(top+q); s.top = s.z[0]
        s.ks, s.ys0, s.yf0 = ks, ys[0], top; s.L, s.R, s.F, s.B = [g(v.astype(float), 1.2) for v in (L, R, F, B_)]
        im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(np.float32); s.im = im; lum = im.max(2); s.a = {}
        for k, (x0, x1, _) in VIEW.items(): p = im[:, x0:x1]; dk = ((p.max(2) < 118) & (np.ptp(p, axis=2) < 46) & ~((p[..., 0] > p[..., 2]+9))).astype(np.uint8); dk = cv2.morphologyEx(dk, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))); n, lb = cv2.connectedComponents(cv2.erode(dk, np.ones((3, 3)))); i = lb[dict(f=110, s=150, b=250)[k], dict(f=330, s=1150, b=1676)[k]-x0]; m = cv2.dilate((lb == i).astype(np.uint8), np.ones((3, 3))); m = np.where(lum[:, x0:x1] > 120, 0, m) if k != 'b' else m; w = np.zeros(lum.shape, np.float32); w[:, x0:x1] = cv2.GaussianBlur(cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7))).astype(np.float32), (0, 0), 1.2); s.a[k] = w

    def ext(s, z): z = np.maximum(z, 758); return [np.interp(-z, -s.z, v) for v in (s.L, s.R, s.F, s.B)]
    def rad(s, d):
        """中心から向き d へ、輪郭の面までの長さ"""
        t = np.linspace(8, 100, 185); p = C0+d[:, None]*t[None, :, None]; L, R, F, B_ = s.ext(p[..., 2]); xc, yc = (L+R)/2, (F+B_)/2; g = (np.abs(p[..., 0]-xc)/((L-R)/2+1e-3))**2.25+(np.abs(p[..., 1]-yc)/((B_-F)/2+1e-3))**2.25+(p[..., 2] > s.top)*9; i = np.argmax(g > 1, 1); i = np.where((g > 1).any(1), np.maximum(i, 1), 184); r = np.arange(len(d)); g0, g1 = g[r, i-1], np.minimum(g[r, i], 3); return t[i-1]+(t[i]-t[i-1])*np.clip((1-g0)/(g1-g0+1e-6), 0, 1)

    def uvs(s, p): p = p.copy(); t = ss(p[:, 2], 868, s.top+1); p[:, 2] -= 7*t; p[:, 0] *= 1-.05*t; v = 428-(p[:, 2]-814)/Q; vs = s.ys0+(v-s.yf0)/s.ks; return dict(f=(p[:, 0]/Q+CXF, v), s=((p[:, 1]-YS)/Q+CXS, vs), b=(CXB-p[:, 0]/Q, v))
    def mix(s, d): a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); f = 1-ss(a, 44, 58); b = ss(a, 118, 140); return dict(f=f, s=1-f-b, b=b)
    def alpha(s, p, d):
        from scipy.ndimage import map_coordinates as mc
        u, w = s.uvs(p), s.mix(d); g = {k: mc(s.a[k], [u[k][1], u[k][0]], order=1, mode='nearest') for k in 'fsb'}; a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); x_, v_ = u['f']; f = g['f']*(1-ss(v_, 405, 440))*(1-ss(np.abs(d[:, 0]*0+p[:, 0]), 44, 50)*ss(v_, 330, 372)); us, vs = u['s']; e = np.maximum(f*(1-ss(a, 58, 70)), np.maximum(g['s'], ss(us, 968, 984)*(1-ss(vs, 440, 470))*(us < 1040)*(vs > 250))*ss(a, 40, 52)); return np.where(p[:, 2] > 868, 1., (e*(1-w['b'])+g['b']*w['b'])*ss(p[:, 2], *s.NAPE))
    def color(s, p, d):
        from scipy.ndimage import map_coordinates as mc
        u, w = s.uvs(p), s.mix(d); return sum(w[k][:, None]*np.stack([mc(s.im[..., i], [u[k][1], u[k][0]], order=1, mode='nearest') for i in range(3)], 1) for k in 'fsb')

    def sink(s, X):
        """頭の骨は、髪の面より内側へ"""
        D = X-C0; r = np.linalg.norm(D, axis=1); d = D/r[:, None]; m = (X[:, 2] > 790) & (np.abs(X[:, 0]) < 60); o = X.copy(); q = s.rad(d[m]); k = ss(X[m, 2], 800, 850); o[m] = C0+d[m]*(np.minimum(r[m], (q-4.5)*k+r[m]*(1-k)))[:, None]; return o


def skullR(X):
    from scipy.spatial import cKDTree
    m = (X[:, 2] > 735) & (np.hypot(X[:, 0], X[:, 1]-0) < 74+ss(X[:, 2], 752, 775)*40-ss(-X[:, 2], -752, -740)*30) & ((np.abs(X[:, 0]) < 39.5) | (X[:, 2] > 835) | (X[:, 1] > -2) | (X[:, 1] < -34)); Y = X[m]-C0; r = np.linalg.norm(Y, axis=1); o = r > 30; t = cKDTree(Y[o]/r[o][:, None]); r = r[o]
    def f(d): e, i = t.query(d, k=8); w = np.exp(-(e/(e[:, 3:4]*.7+1e-4))**2)+1e-9; return (r[i]*w).sum(1)/w.sum(1)
    return f


def cap(h, X, nb=120, nq=54):
    """髪の面。生え際の外は、毛先の形で透ける"""
    b = np.linspace(0, 2*np.pi, nb+1); q = np.radians(np.r_[np.linspace(1, 60, 20), np.linspace(62, 150, nq-20)]); d = np.stack([np.sin(b)[:, None]*np.sin(q), -np.cos(b)[:, None]*np.sin(q), np.cos(q)+b[:, None]*0], -1); D = d.reshape(-1, 3); r, sk = h.rad(D), skullR(X)(D); P = C0+D*r[:, None]
    from scipy import ndimage as ndi
    a = h.alpha(P, D).reshape(nb+1, nq); hard = a > .5; ds = ndi.distance_transform_edt(np.pad(hard, ((20, 20), (0, 0)), mode='wrap'))[20:-20]; lift = ss(ds.reshape(-1), 0, np.where((np.abs(D[:, 0]) > .5) & (D[:, 1] < .35), 2.2, 5)); lim = ss(D[:, 2], -.45, .05)      # 生え際は肌へ寄り、奥ほど輪郭まで持ち上がる
    L = h.color(P, D).mean(1).reshape(nb+1, nq); L = np.pad(L, ((8, 8), (0, 0)), mode='wrap'); rel = (ndi.gaussian_filter(L, .8)-ndi.gaussian_filter(L, 5))[8:-8].reshape(-1); r2 = np.maximum(sk+1.1, r)*lift+(sk+1.1)*(1-lift); r2 = np.where((np.abs(D[:, 0]) > .55), np.minimum(r2, np.maximum(r+.3, sk+1.)), r2); r2 = r2+np.clip(rel*.07, -1.2, 1.4)*lift
    r2 = r2.reshape(nb+1, nq); r2[-1] = r2[0]; r2 = ndi.gaussian_filter(np.pad(r2, ((8, 8), (0, 0)), mode='wrap'), (.8, .6))[8:-8]; V = C0+d*r2[..., None]; top = C0+A([0, 0, r2[:, 0].mean()+.15]); i, j = np.meshgrid(np.arange(nb), np.arange(nq-1), indexing='ij'); k = (i*nq+j).ravel(); near = ndi.maximum_filter(np.pad(a, ((4, 4), (0, 0)), mode='wrap'), 5)[4:-4]; ok = (near[:-1, :-1].ravel() > .03) & (V[:-1, :-1, 2].ravel() > 761)
    k = k[ok]; F = np.concatenate([np.stack([k, k+1, k+nq+1], 1), np.stack([k, k+nq+1, k+nq], 1)]); V = np.r_[V.reshape(-1, 3), top[None]]; n = len(V)-1; F = np.r_[F, np.stack([np.full(nb, n), np.arange(nb)*nq, (np.arange(nb)+1)*nq], 1)]; dd = np.r_[D, [[0, 0, 1.]]]; return V, F, C0+dd*np.r_[r, h.rad(A([[0, 0, 1.]]))][:, None], dd
