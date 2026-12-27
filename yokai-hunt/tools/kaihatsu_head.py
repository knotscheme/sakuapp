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
    t2 = np.stack([fx(FRONT[:, 2]), fz(FRONT[:, 3])], 1); g = RBF(s3, t2-s3, kernel='thin_plate_spline', smoothing=.3); d = g(np.stack([X[:, 0], np.clip(X[:, 2], 735, 905)], 1)); fr = 1-ss(X[:, 1], -40, -8)*.75; X[:, 0] += d[:, 0]; X[:, 2] += d[:, 1]*fr; j = ss(X[:, 2], 738, 752)*(1-ss(X[:, 2], 758, 782))*ss(np.abs(X[:, 0]), 14, 30); X[:, 0] *= 1-.12*j; return X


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
            if k == 's': bg[330:480, 700:975] = 1; bg[470:660, 700:890] = 1      # 横の絵の目・鼻・口は使わない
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


# ── 髪：頭に沿った薄い殻と、流れに沿った房 ─────────────────────
C0 = A([0, -26., 838.])
HF = A([(40, 330), (118, 470), (126, 400), (134, 335), (152, 306), (200, 292), (250, 256), (285, 218), (322, 200), (396, 198), (436, 236), (468, 296), (506, 328), (521, 390), (528, 470), (640, 330), (560, 0), (60, 0)])      # 正面の絵で、髪のある所
HS = A([(880, 0), (872, 190), (905, 300), (952, 342), (985, 420), (998, 466), (1022, 462), (1040, 432), (1064, 404), (1090, 384), (1130, 386), (1154, 424), (1156, 520), (1150, 566), (1180, 604), (1232, 626), (1400, 626), (1400, 0)])      # 横の絵で
sdp = lambda P, u, v: np.array([cv2.pointPolygonTest(P.astype(np.float32).reshape(-1, 1, 2), (float(a), float(b)), True) for a, b in zip(np.ravel(u), np.ravel(v))])*Q


class Hair:
    def __init__(s, X, F):
        from scipy.spatial import cKDTree
        m = (X[:, 2] > 742) & (np.abs(X[:, 0]) < 43.6) & (X[:, 1] > -92) & ((np.abs(X[:, 0]) < 39.5) | (X[:, 2] > 832) | (X[:, 1] > -2) | (X[:, 1] < -34)); Y = X[m]-C0; r = np.linalg.norm(Y, axis=1); o = r > 30; s.r, s.d = r[o], Y[o]/r[o][:, None]; s.t = cKDTree(s.d)
        K = A([(0, 0, 1, 6.5), (0, .5, .85, 6.5), (0, 1, .3, 5.5), (0, 1, -.35, 5.), (0, .8, -.8, 3.), (1, 0, .1, 11.5), (.9, 0, .6, 11.), (.5, 0, .9, 7.5), (1, .3, -.3, 8.), (1, .6, 0, 9.), (1, -.35, 0, 11.), (1, -.4, -.35, 4.), (.6, .9, -.3, 6.), (0, -1, .7, 8.5), (.5, -.9, .55, 7.), (.85, -.6, .3, 7.5), (0, -.6, .9, 8.)]); K = np.r_[K, K*[-1, 1, 1, 1]]; K = K[np.unique(K[:, :3], axis=0, return_index=True)[1]]; k = K[:, :3]/np.linalg.norm(K[:, :3], axis=1, keepdims=True); s.th = RBF(k, K[:, 3], smoothing=.02)
    def skull(s, d): e, i = s.t.query(d, k=10); w = np.exp(-(e/(e[:, 3:4]*.7+1e-4))**2)+1e-9; return (s.r[i]*w).sum(1)/w.sum(1)
    def inside(s, d):
        """生え際からの距離（内側が正）"""
        p = C0+d*s.skull(d)[:, None]; v = 428-(p[:, 2]-814)/Q; f = sdp(HF, p[:, 0]/Q+CXF, v); g = sdp(HS, (p[:, 1]-YS)/Q+CXS, v); k = ss(np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])), 40, 62); return f*(1-k)+g*k
    def surf(s, d, lift=0.): d = d/np.linalg.norm(d, axis=1, keepdims=True); e = s.inside(d); return C0+d*(s.skull(d)+s.th(d)*(.10+.90*ss(e, -1, 11))+lift)[:, None]


def cap(h, nb=72, nq=16):
    """殻：頭の天辺から、生え際まで"""
    b = np.linspace(0, 2*np.pi, nb, endpoint=False); q = np.radians(np.linspace(0, 166, 167)); D = lambda b, q: np.stack([np.sin(b)*np.sin(q), -np.cos(b)*np.sin(q), np.cos(q)+b*0], -1); e = h.inside(D(b[:, None], q[None]).reshape(-1, 3)).reshape(nb, -1); mx = A([q[np.argmax((e_ < 0) & (q > .35))] for e_ in e]); mx = np.where(mx < .3, 2.62, mx)
    for _ in range(2): mx = (np.roll(mx, 1)+2*mx+np.roll(mx, -1))/4
    t = np.linspace(0, 1, nq+1)[1:]; P = np.concatenate([h.surf(D(b, mx*u)) for u in t]); top = h.surf(A([[0, 0, 1.]])); V = np.r_[top, P]; I = lambda i, j: 1+i*nb+j % nb; F = [(0, I(0, j), I(0, j+1)) for j in range(nb)]+[f for i in range(nq-1) for j in range(nb) for f in ((I(i, j), I(i+1, j), I(i+1, j+1)), (I(i, j), I(i+1, j+1), I(i, j+1)))]
    return V, A(F), mx, b


# 毛の流れ：(向き x, y, z) → 進む向き。左右で分け目の側が違うので、正面は別々に置く
WH = nz_ = None
def flow():
    nz = lambda v: A(v, float)/np.linalg.norm(v); K = []
    both = [((1, .1, .75), (.75, .05, -.6)), ((1, -.2, .35), (.15, .35, -.95)), ((1, .2, .2), (.05, .45, -.9)), ((1, .5, .1), (-.05, .3, -1)), ((.8, 1, .0), (-.2, .1, -1)), ((1, .5, -.4), (-.1, .15, -1)), ((.7, 1, -.6), (-.35, -.05, -1)), ((1, -.45, -.1), (-.02, .28, -1)), ((1, -.4, -.35), (-.05, .25, -1)), ((.3, 1, -.7), (-.15, -.1, -1)), ((.3, 1, .3), (.1, .2, -1)), ((.4, .7, .8), (.5, .5, -.5)), ((.5, .3, 1), (.8, .1, -.3))]
    for a, b in both: K += [(a, b), ((-a[0], a[1], a[2]), (-b[0], b[1], b[2]))]
    K += [((0, 1, .4), (0, .2, -1)), ((0, .8, .9), (0, .6, -.6)), ((0, 1, -.6), (0, -.1, -1)), ((.05, .1, 1), (.1, -1, 0)), ((.1, -.5, .95), (.05, -1, -.3)),
          ((-.1, -.7, .75), (-.8, -.45, -.35)), ((-.35, -.85, .55), (-.85, -.2, -.6)), ((-.65, -.8, .4), (-.65, .15, -.75)), ((-.3, -.3, .95), (-.6, -.6, -.2)), ((-.7, -.4, .7), (-.6, .0, -.7)),      # 本人の右（絵の左）へ流れる前髪
          ((.3, -.75, .7), (.45, -.5, -.7)), ((.5, -.8, .45), (.45, -.1, -.95)), ((.7, -.7, .3), (.25, .2, -.95)), ((.35, -.3, .95), (.6, -.45, -.3)), ((.7, -.4, .7), (.6, .0, -.75))]
    k = A([nz(a) for a, _ in K]); v = A([nz(b) for _, b in K]); f = RBF(k, v, kernel='linear', smoothing=.02)
    def go(d): u = f(d); u -= d*(u*d).sum(1, keepdims=True); return u/(np.linalg.norm(u, axis=1, keepdims=True)+1e-9)
    return go


def locks(h, mx, seed=7):
    """房：根元から流れに沿って伸びる、先の尖った帯。下の段から上の段へ重ねる"""
    rng = np.random.default_rng(seed); go = flow(); nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); nb = len(mx); bs = np.linspace(0, 2*np.pi, nb, endpoint=False); D = lambda b, q: A([np.sin(b)*np.sin(q), -np.cos(b)*np.sin(q), np.cos(q)]); R = []
    rows = [(.72, 34, 30, 10.5, .3), (.58, 34, 38, 12, .8), (.45, 32, 44, 13, 1.3), (.32, 28, 50, 13.5, 1.8), (.20, 20, 54, 13.5, 2.3), (.08, 12, 56, 13, 2.8)]
    for i, (u, n, L, w, o) in enumerate(rows):
        for j in range(n): b = 2*np.pi*(j+.5*(i % 2)+rng.uniform(-.22, .22))/n; R.append((b, u+rng.uniform(-.05, .05), L*rng.uniform(.85, 1.2), w*rng.uniform(.8, 1.2), o+rng.uniform(-.3, .5)))
    for j in range(44): b = 2*np.pi*(j+rng.uniform(-.3, .3))/44; R.append((b, .90+rng.uniform(-.03, .03), rng.uniform(9, 15), rng.uniform(4.5, 6.5), .5))      # 生え際の短い毛
    # 前髪と、頭の上で少し跳ねる毛
    for dg, u, L, w, o in ((-4, .60, 46, 9, 4.0), (-12, .70, 46, 8, 3.6), (-20, .76, 44, 7.5, 3.4), (-28, .80, 40, 7, 3.0), (-38, .80, 34, 6.5, 2.6), (-50, .82, 28, 6, 2.2), (6, .62, 32, 6.5, 4.0), (13, .72, 30, 5.2, 3.8), (19, .78, 32, 3.6, 3.6), (24, .80, 30, 3.0, 3.0), (31, .78, 28, 5, 2.6), (42, .80, 24, 5, 2.2), (-8, .84, 30, 6, 2.6), (-16, .90, 28, 5.5, 2.2), (-25, .92, 26, 5, 1.8), (-34, .92, 24, 5, 1.6), (-44, .92, 22, 5, 1.5), *[(a, .80, 24, 9, 1.0) for a in range(132, 230, 9)], *[(a, .90, 18, 8, .7) for a in range(136, 228, 8)]): R.append((np.radians(dg), u, L, w, o))
    out = []
    for b, u, L, w, o in R:
        q = np.interp(b % (2*np.pi), np.r_[bs, 2*np.pi], np.r_[mx, mx[0]])*u; d = D(b, q)[None]; m = 8; P = [d]; st = L/(m-1)
        for _ in range(m-1): v = go(d); d = d*62+v*st; d = d/np.linalg.norm(d); P.append(d)
        d = np.concatenate(P); t = np.linspace(0, 1, m); e = h.inside(d); over = np.clip(-e, 0, 40); C = h.surf(d, 0)+0; base = h.skull(d)+h.th(d)*(.35+.65*ss(e, -6, 11)); C = C0+d*(base+o*np.sin(np.pi*np.clip(t*.72+.05, 0, 1))+.9*t**3+.4)[:, None]
        if over.max() > (13 if np.cos(b) > -.4 else 20): continue      # 顔や首へ伸びすぎる毛は植えない
        T = np.gradient(C, axis=0); T = nz(T); N = nz(d-T*(d*T).sum(1, keepdims=True)); S_ = np.cross(T, N); wd = w*np.interp(t, [0, .25, .6, .85, 1], [.80, 1, .86, .46, .04])/2; z = A([-1, -.45, .1, .55, 1.]); hgt = w*.13
        V = np.stack([C+S_*(wd*a)[:, None]+N*((1-a*a)*hgt*np.interp(t, [0, .3, .8, 1], [.3, 1, .7, .1]))[:, None]-N*(abs(a) == 1)*.9 for a in z], 1); uv = np.stack(np.meshgrid(t, (z+1)/2, indexing='ij'), 2); i_ = np.arange(m*5).reshape(m, 5); f = np.concatenate([np.stack([i_[:-1, :-1], i_[1:, :-1], i_[1:, 1:]], 2).reshape(-1, 3), np.stack([i_[:-1, :-1], i_[1:, 1:], i_[:-1, 1:]], 2).reshape(-1, 3)])
        if (np.cross(V.reshape(-1, 3)[f[:, 1]]-V.reshape(-1, 3)[f[:, 0]], V.reshape(-1, 3)[f[:, 2]]-V.reshape(-1, 3)[f[:, 0]]).sum(0) @ N.mean(0)) < 0: f = f[:, ::-1]
        out.append((V.reshape(-1, 3), f, uv.reshape(-1, 2)))
    return out
