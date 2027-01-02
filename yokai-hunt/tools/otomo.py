"""お供（豆狸・猫又）。形・絵・骨・重み・動き。形はユーザーの三面図の寸法から。単位は mob_shape.py と同じ（2倍にした絵の画素）。
色は三面図から写し、毛の筋だけ描き足す（二枚の絵の食い違いを、ぼかした色で受け、筋で締める）"""
import os, numpy as np
from dog import curve, field, tufts, st, LR
A = np.array
OTOMO = dict(mamedanuki=dict(CX=382, SY=330, BX=287, H=.80/1000, tex=2048, tris=19000, rough=.95),
             nekomata=dict(CX=367, SY=430, BX=222, H=.36/500, tex=2048, tris=19000, rough=.93))
WK = lambda: os.environ['WORK']
# ---------- 猫又の、二本の尾（一本は上へ、一本は下へ） ----------
TAIL = dict(A=[(6, 290, 436, 42), (18, 330, 424, 35), (30, 376, 448, 32), (40, 410, 516, 31), (46, 412, 600, 30), (50, 410, 675, 29), (56, 434, 722, 28), (62, 484, 738, 22), (64, 506, 736, 8)],
            B=[(-6, 296, 425, 44), (-22, 340, 370, 34), (-44, 366, 296, 31), (-70, 386, 226, 29), (-96, 414, 172, 28), (-116, 460, 142, 28), (-126, 506, 134, 22), (-128, 526, 134, 8)])
TANU = [(0, 150, 300, 40), (6, 190, 264, 52), (22, 236, 220, 61), (48, 280, 170, 61), (72, 312, 130, 47), (88, 332, 102, 12)]


def ground(s): s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32))


def eyes(s, E, T, at, rad, dep, sq=(1.15, .85)):
    """目のくぼみと眼球。at: (x, y の始まり, z)、向き"""
    ey = []
    for q in (1, -1):
        p = s.shoot((q*at[0], at[1], at[2]), (q*.10, -1, 0)); g = A([q*at[3], -(1-at[3]**2)**.5, 0]); ey.append((p, g))
        s.ell(p-g*1, (rad*sq[0], rad*.8, rad*sq[1]), 6, mir=False, sub=True)
    return ey


def lids(s, ey, rad, dep, a, b, tilt, up=0., th=2.6, top=1.):
    """まぶた：眼球を覆う皮を盛り、目の形（横長の杏仁形）にだけ開ける"""
    X, Y, Z = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True)
    for p, g in ey:
        q = np.sign(p[0]); c = p-g*dep; sd = np.cross(g, [0, 0, 1.])*-q; x, y, z = X-c[0], Y-c[1], Z-c[2]; r = np.sqrt(x*x+y*y+z*z); w = x*g[0]+y*g[1]+z*g[2]; u = x*sd[0]+y*sd[1]+z*sd[2]; v = z-up-tilt*u
        k = np.maximum(3.5-np.abs(s.f-(r-rad-th)), 0)/3.5; f = np.minimum(s.f, r-rad-th)-k*k*3.5/4; e = (np.sqrt((u/a)**2+(np.abs(v)/np.where(v > 0, b*top, b))**1.7)-1)*b; s.f = np.maximum(f, -np.maximum(np.maximum(e, rad-3.5-r), 4-w)).astype(np.float32)


def eyeball(ey, rad, dep):
    F_ = field(); p = A([q[0] for q in ey]); e = F_(p.min(0)-rad*2, p.max(0)+rad*2, 1.4)
    for a, g in ey: e.ell(a-g*dep, (rad, rad, rad), 1, mir=False)
    return e


def cord(s, R0, ax, lift, r, turns, bounds, h=2., amp=4., e1=(1, 0, 0)):
    """体に沿わせた二つ縒りの紐。R0 中心、ax 前へ向く軸"""
    from mob_shape import ndi
    F_ = field(); c = F_(*bounds, h); ax = A(ax, float); ax /= np.linalg.norm(ax); e1 = A(e1, float)/np.linalg.norm(e1); up = np.cross(e1, ax); up = up if up[2] > 0 else -up; ps = []
    N = 97; T = np.linspace(0, 2*np.pi, N)
    for t in T: v = e1*np.sin(t)+ax*np.cos(t); ps.append(np.linalg.norm(s.shoot(R0, v)-R0))
    ps = ndi.gaussian_filter1d(A(ps[:-1]), 2, mode='wrap'); ps = np.r_[ps, ps[0]]; M = N*3; t2 = np.linspace(0, 2*np.pi, M); w = np.interp(t2, T, ps)
    P = A([R0+(e1*np.sin(t)+ax*np.cos(t))*(q+lift) for t, q in zip(t2, w)])
    for k in (0, 1): a = t2*turns+k*np.pi; O = (P-R0)/np.linalg.norm(P-R0, axis=1)[:, None]; c.tube(np.c_[P+O*(amp*np.cos(a))[:, None]+up*(amp*np.sin(a))[:, None], np.full(M, r)], 2, 1, mir=False)
    return c, P


def claws(s, x, y, z, w, n, L, down=6, sp=16):
    """足の指と爪"""
    for q in (1, -1):
        for k in np.arange(n)-(n-1)/2:
            s.ell((q*(x+k*sp*w), y+abs(k)*6, z), (sp*.66*w, 20*w, 16*w), 4, mir=False)
            if L: s.tube([(q*(x+k*sp*1.04*w), y-14*w+abs(k)*6, z-1, 5), (q*(x+k*sp*1.08*w), y-14*w-L*.6+abs(k)*6, z-4, 3.6), (q*(x+k*sp*1.1*w), y-14*w-L+abs(k)*6, z-10, 1.2)], 1.5, 4, mir=False)


CAT_EYE = (23., 15.6)      # 眼球の半径と、奥へ沈める深さ


def neko_head(s):
    """猫の頭：広い頬、平たい顔、前へ出た額、短く細い鼻面。設計図の正面と横から測った"""
    E, T = s.ell, s.tube
    E((0, -222, 562), (102, 88, 74), 24, mir=False); E((0, -224, 516), (106, 66, 58), 26, mir=False); T([(0, -250, 592, 48), (0, -278, 562, 54)], 34, mir=False); E((0, -262, 484), (78, 56, 38), 26, mir=False)
    T([(0, -304, 546, 28), (0, -328, 522, 19), (0, -341, 507, 14)], 18, mir=False); E((0, -314, 484), (34, 34, 22), 12, mir=False); E((0, -290, 469), (48, 42, 24), 12, mir=False); E((0, -312, 463), (28, 28, 16), 12, mir=False); E((0, -308, 471), (35, 33, 14), 6, mir=False)      # 鼻筋・口まわりの土台・あご
    for q in (1, -1): E((q*17.5, -324, 484), (21, 28, 16.5), 5, mir=False); E((q*42, -298, 487), (30, 36, 23), 20, mir=False)      # ひげの付け根のふくらみ


def neko_face(s):
    """鼻・目・口。口は、下へ割れて横へ上がる ω の形"""
    E, T = s.ell, s.tube; T([(12.5, -346, 502, 5.), (0, -350, 502, 7.5)], 4); T([(0, -349, 500, 8.5), (0, -348, 490, 6)], 4, mir=False); E((13.5, -352, 497), (3.6, 5, 2.4), 1.5, sub=True)
    ey = eyes(s, E, T, (41, -240, 545, .46), 9, 0, (1.1, .9)); lids(s, ey, *CAT_EYE, 21., 15.8, .07, 0., top=.90)
    mo = [(0, 483), (0, 474), (10, 467), (19, 465), (27, 467)]; mo = [A([x, s.shoot((x, -250, z), (0, -1, 0))[1], z]) for x, z in mo]; T([(*q, 1.9) for q in mo], 2, 4, sub=True); return ey, mo


def neko():
    F_ = field(); r = np.random.default_rng(2); s = F_((-190, -400, -4), (190, 560, 790), 2.7); E, T = s.ell, s.tube; o = []
    # 胴
    E((0, -112, 366), (106, 122, 130), 30, mir=False); E((0, 25, 354), (100, 190, 148), 50, mir=False); E((0, 205, 370), (98, 126, 126), 50, mir=False); E((0, -128, 492), (72, 82, 62), 40, mir=False)
    T([(0, -120, 440, 100), (0, -178, 482, 92), (0, -216, 540, 86)], 40, mir=False)
    # 脚
    T([(66, -100, 380, 62), (68, -96, 290, 52), (62, -100, 200, 40), (58, -108, 110, 29), (57, -112, 60, 27), (57, -122, 28, 25)], 26)
    T([(52, 200, 400, 74), (72, 222, 310, 70), (84, 240, 240, 58), (89, 262, 188, 41), (90, 286, 142, 28), (89, 280, 90, 25), (89, 270, 48, 26)], 28)
    for x, y in ((57, -134), (89, 248)):
        s.ell((x, y, 22), (34, 38, 22), 10); claws(s, x, y-26, 18, 1., 4, 0, sp=15.5)
    # 頭
    neko_head(s)
    for q in (1, -1):
        s.tube([(q*60, -222, 596, 44), (q*76, -224, 626, 35), (q*90, -227, 654, 21), (q*101, -230, 676, 8)], 16, mir=False)
        s.tube([(q*70, -266, 604, 18), (q*82, -260, 628, 20), (q*93, -250, 652, 12), (q*101, -242, 670, 3)], 5, mir=False, sub=True)
    s.ell((119, -232, 646), (12, 30, 7), 2, mir=False, sub=True)      # 左耳の欠け
    for k in 'AB': T(TAIL[k], 16, mir=False)
    tuft = tufts(s)
    for q in (1, -1):
        for i in range(8): z = 330-i*18; p = s.shoot((q*78, 200, z), (q*(-.3+.35*(i % 3)), 1, 0)); tuft(p, (0, .4, -1), r.uniform(24, 32), 5, 10, .03)
        for i in range(6): y = -60+i*34; p = s.shoot((q*30, y, 330), (q*.2, 0, -1)); tuft(p, (0, .9, -.3), r.uniform(24, 34), 8, 13, .09)
    for i in range(16): p = s.shoot((0, -150, 420-i*9), ((-.6, 0, .6, -.3, .3)[i % 5], -1, -.05)); tuft(p, (0, .2, -1), r.uniform(30, 44), 6, 11, .05)
    # 顔の細かい所
    ey, mo = neko_face(s)
    ground(s); o.append(('Body', s, .90)); e = eyeball(ey, *CAT_EYE); o.append(('Eyes', e, .03)); o.append(('Whisk', whisk(s, True), None))
    c, P = cord(s, A([0, -178, 472.]), (0, -.76, -.65), 3., 4.5, 30, ((-150, -380, 340), (150, -20, 580)), 1.7, 2.8); k = P[np.argmin(P[:, 1]+P[:, 2])]; k = A([0, k[1], k[2]]); c.ell(k+[0, -4, -4], (10, 9, 11), 3, mir=False); c.tube([(*(k+[4, -4, -4]), 4), (*(k+[7, -6, -24]), 3.4)], 2, 3, mir=False); c.tube([(*(k+[-5, -4, -4]), 4), (*(k+[-9, -4, -17]), 3)], 2, 3, mir=False)
    o.append(('Collar', c, .05))
    # 欠けた染付の皿のかけら：平たい多角形
    q = A([(-28, -8), (-14, 8), (4, 14), (14, 6), (28, -4), (24, -34), (4, -60), (-20, -46), (-24, -30)], float); y0 = min(s.shoot((x, -150, k[2]-30+z), (0, -1, 0))[1] for x, z in q)-3; base = A([0, y0, k[2]-28]); V = [(*base+[x, d, z],) for d in (-3.5, 3.5) for x, z in q]+[tuple(base+[0, -5, -24]), tuple(base+[0, 3.5, -24])]; n = len(q); F = [(i, (i+1) % n, 2*n) for i in range(n)]+[((i+1) % n+n, i+n, 2*n+1) for i in range(n)]+[t for i in range(n) for t in ((i+n, (i+1) % n, i), (i+n, (i+1) % n+n, (i+1) % n))]
    V, F = outface(A(V, float), A(F)); o.append(('Shard', (V, F), None))
    save('nekomata', s, ey, mo, k=k, shard=base); return o


def outface(V, F):
    """閉じた小さな形の、面の向きを外へそろえる"""
    c = V.mean(0); N = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); return V, F[:, ::-1] if ((V[F].mean(1)-c)*N).sum() < 0 else F


def whisk(s, cat):
    """ひげ：細い毛を、頬から外へ"""
    from fox import sweep, join
    L = []
    for q in (1, -1):
        for i, (x, y, z, vx, vy, vz, l) in enumerate(((21, -330, 493, 1, .10, .26, 92), (26, -326, 488, 1, .16, .10, 104), (30, -320, 483, 1, .26, -.06, 100), (27, -318, 478, 1, .30, -.24, 82), (44, -286, 578, .55, .1, 1, 52)) if cat else ((22, -140, 828, 1, .28, .16, 62), (26, -134, 822, 1, .34, -.02, 74), (28, -126, 816, 1, .42, -.20, 66), (22, -130, 812, .9, .4, -.42, 50))):
            p = s.shoot((0, y, z), (q, 0, 0)) if i < 4 else s.shoot((q*x, y, z), (0, -.4, 1)); v = A([q*vx, vy, vz]); v = v/np.linalg.norm(v); t = np.linspace(0, 1, 6)[:, None]; P = p-v*3+v*l*t+A([0, .16, -.26 if i < 4 else .1])*l*t*t; L.append(sweep(P, A([1.25, 1.2, 1.05, .85, .6, .25])*(1 if i < 4 else .6), 4))
    return join(L)


def save(n, s, ey, mo, **k): np.savez(f'{WK()}/{n}_pts.npz', eye=A([p for p, _ in ey]), gaze=A([g for _, g in ey]), mouth=A(mo), f=s.f.astype(np.float16), lo=s.lo, h=s.h, **k)


def shell(P, th=5.):
    """(角度, 高さ) の格子を、厚みのある閉じた布にする。角度の方向はつながっている"""
    n, m = P.shape[:2]; N = np.cross(np.roll(P, -1, 0)-np.roll(P, 1, 0), np.gradient(P, axis=1)); N /= np.linalg.norm(N, axis=2, keepdims=True)+1e-9; c = P.mean((0, 1)); N *= np.sign(((P-c)*N)[..., :2].sum()); th_ = th*np.r_[np.ones(m-2), .8, .35][None, :, None]; Q = P-N*th_; V = np.r_[P.reshape(-1, 3), Q.reshape(-1, 3)]; I = lambda i, j, k=0: (i % n)*m+j+k*n*m; F = []
    for i in range(n):
        for j in range(m-1): a, b, c_, d = I(i, j), I(i+1, j), I(i+1, j+1), I(i, j+1); F += [(a, b, c_), (a, c_, d)]; a, b, c_, d = [q+n*m for q in (a, b, c_, d)]; F += [(a, c_, b), (a, d, c_)]
        for j, g in ((0, 1), (m-1, -1)): a, b, c_, d = I(i, j), I(i+1, j), I(i+1, j, 1), I(i, j, 1); t = [(a, c_, b), (a, d, c_)]; F += t if g > 0 else [q[::-1] for q in t]
    V, F = V, A(F); G = np.cross(V[F[:n, 1]]-V[F[:n, 0]], V[F[:n, 2]]-V[F[:n, 0]]); return V, F if (G*(V[F[:n]].mean(1)-A([*V.mean(0)[:2], 0]))[:, :3])[:, :2].sum() > 0 else F[:, ::-1]


def tanuki():
    from mob_shape import ndi
    F_ = field(); r = np.random.default_rng(6); s = F_((-300, -230, -4), (300, 370, 1016), 3.0); E, T = s.ell, s.tube; o = []
    # 胴：洋梨の腹
    E((0, 30, 640), (136, 130, 112), 40, mir=False); E((0, 20, 510), (152, 158, 150), 50, mir=False); E((0, 8, 385), (166, 168, 150), 50, mir=False); E((0, 28, 290), (168, 140, 104), 50, mir=False)
    T([(0, 32, 700, 122), (0, 24, 770, 112), (0, 12, 830, 104)], 40, mir=False)
    # 脚
    T([(96, 36, 300, 88), (106, 28, 220, 74), (104, 40, 150, 48), (92, 60, 96, 33), (92, 56, 58, 32), (100, 32, 34, 30)], 34)
    s.ell((110, -2, 24), (42, 50, 25), 14); claws(s, 112, -40, 17, 1., 5, 20, sp=17)
    # 腕
    T([(118, 30, 676, 62), (152, 30, 630, 56), (188, 28, 570, 47), (218, 18, 510, 40), (236, -6, 470, 30), (244, -28, 444, 27)], 24)
    s.ell((248, -40, 426), (32, 30, 32), 10)
    for q in (1, -1):
        for k in range(5):
            a = (k-2)*13; x, y = 250+a*.72, -52+abs(k-2)*5+(k-2)*3; s.tube([(q*(x-3), y+8, 419, 11), (q*x, y, 401, 10), (q*(x+1), y-3, 389, 8)], 4, 3, mir=False); s.tube([(q*(x+1), y-6, 389, 4.5), (q*(x+2), y-10, 377, 3.4), (q*(x+2), y-8, 365, 1.2)], 1.5, 3, mir=False)
    # 頭：丸い頬、短く細い鼻面、丸い耳
    E((0, 8, 880), (126, 116, 106), 26, mir=False); E((68, -6, 838), (72, 78, 58), 30); T([(0, -72, 862, 66), (0, -122, 838, 46), (0, -161, 830, 27)], 26, mir=False); T([(17, -128, 824, 25), (13, -153, 822, 20)], 10); E((0, -118, 810), (32, 44, 17), 10, mir=False)
    T([(26, -86, 916, 16), (62, -72, 908, 15)], 24)
    for q in (1, -1):
        s.tube([(q*72, 16, 920, 42), (q*88, 12, 948, 37), (q*97, 8, 970, 28), (q*101, 6, 986, 14)], 14, mir=False); s.tube([(q*90, -36, 956, 12), (q*95, -36, 963, 17), (q*99, -30, 975, 10)], 14, mir=False, sub=True)
    T(TANU, 26, mir=False)
    tuft = tufts(s); C = curve(TANU, 12); jobs = []
    for i in range(16, len(C)-6, 3):
        t = C[min(i+1, len(C)-1), :3]-C[i-1, :3]; t /= np.linalg.norm(t); a1 = np.cross(t, (1, 0, 0)); a1 /= np.linalg.norm(a1); a2 = np.cross(t, a1)
        for j in range(8): a = j*.785+i*.41; dr = a1*np.cos(a)+a2*np.sin(a); jobs.append((C[i, :3]+dr*C[i, 3]*.97, t, r.uniform(34, 48), r.uniform(9, 13), .10))
    for q in (1, -1):
        for i, (z, y) in enumerate(((800, -24), (812, 6), (828, -16), (842, 14), (858, -2), (874, 22), (890, 8))): p = s.shoot((0, y, z), (q, .06, 0)); jobs.append((p, (q*.2, .55, -.8), r.uniform(34, 46), 5, .04))      # 頬の毛
        for i in range(16): a = i*2.4; z = 330-i*9; p = s.shoot((q*96, 26, z), (q*.9, np.cos(a), 0)); jobs.append((p, (0, .15, -1), r.uniform(36, 52), 6, .02))      # もも
        for i in range(9): z = 640-i*22; p = s.shoot((q*(140+i*9), 30, z), (q, .5*np.cos(i*1.9), 0)); jobs.append((p, (q*.35, 0, -1), r.uniform(36, 50), 6, .05))      # 腕
        for i in range(12): z = 560-i*17; p = s.shoot((0, 10, z), (q, .8*np.cos(i*1.7), 0)); jobs.append((p, (0, .1, -1), r.uniform(34, 48), 5, .01))      # 脇腹
    for i in range(20): p = s.shoot((0, 20, 600-i*13), (np.sin(i*2.4)*.6, 1, 0)); jobs.append((p, (0, .1, -1), r.uniform(36, 50), 6, .02))      # 背
    for i in range(12): p = s.shoot((0, 10, 270-i*4), (np.sin(i*2.4)*.7, -1, -.3)); jobs.append((p, (0, .1, -1), r.uniform(32, 44), 6, .02))
    for p, v, L, w, l in jobs: tuft(p, v, L, w, 13 if w > 8 else 8, l, (0, 0, -.15))
    T([(11, -178, 836, 10), (0, -181, 834, 13)], 6); E((9, -191, 830), (5, 6, 4), 2.5, sub=True); ey = eyes(s, E, T, (37, -40, 879, .45), 13, 0, (1.2, .95)); lids(s, ey, 14.5, 8.6, 13.5, 10.2, -.12, 0.)
    mo = [(0, -180, 822), (0, -174, 810), (14, -166, 804), (28, -146, 804), (38, -118, 810), (42, -98, 818)]; mo = [A([p[0], s.shoot((p[0], -70, p[2]), (0, -1, 0))[1] if i < 4 else p[1], p[2]]) if i < 4 else s.shoot((0, p[1], p[2]), (1, 0, 0)) for i, p in enumerate(mo)]; T([(*q, 2.6) for q in mo], 2.5, 4, sub=True)
    ground(s); o.append(('Body', s, .80)); o.append(('Eyes', eyeball(ey, 14.5, 8.6), .03)); o.append(('Whisk', whisk(s, False), None))
    # 藍の布：肩に沿わせ、襟元で結ぶ
    N, M = 96, 13; T_ = np.linspace(0, 2*np.pi, N, endpoint=False); fold = lambda x: np.minimum(x, 2*np.pi-x); top = np.interp(fold(T_), (0, .35, .9, 1.57, 2.4, np.pi), (704, 736, 786, 806, 822, 826)); low = np.interp(fold(T_), (0, .3, .9, 1.5, 2.0, 2.5, 2.9, np.pi), (678, 682, 690, 694, 676, 636, 606, 596)); jag = (fold(T_) > 1.9)*(6*np.sin(T_*13)+4*np.sin(T_*29+1)-16*np.exp(-((f_:=fold(T_))-2.62)**2/.004)); low = ndi.gaussian_filter1d(low, 1, mode='wrap')+jag
    R = np.zeros((N, M)); Z = np.zeros((N, M)); ax = A([0, 14.])
    for i, t in enumerate(T_):
        for j in range(M): z = top[i]+(low[i]-top[i])*(j/(M-1)); Z[i, j] = z; q = s.shoot((*ax, z), (np.sin(t), -np.cos(t), 0)); R[i, j] = np.hypot(*(q[:2]-ax))
    R0_ = ndi.maximum_filter(R, (5, 3), mode=('wrap', 'nearest')); R = np.maximum.accumulate(ndi.gaussian_filter(R, (5., .8), mode=('wrap', 'nearest')), axis=1); v = np.linspace(0, 1, M)[None]; f_ = fold(T_)[:, None]
    R += 9+3.5*np.sin(np.pi*v)+6.5*np.sin(v*11-f_*2.4+.6)*np.sin(np.pi*np.clip(v*1.15, 0, 1))+3.5*np.sin(v*19+f_*1.7+1)*np.sin(np.pi*v); R = np.maximum(R, R0_+7); R[:, 0] -= 5
    P = np.stack([ax[0]+R*np.sin(T_)[:, None], ax[1]-R*np.cos(T_)[:, None], Z], 2); o.append(('Scarf', shell(P, 6.), None))
    from mob_shape import tube as strip
    kn = A([0, P[0, :, 1].min()-4, 692.]); c = F_((-60, kn[1]-50, 630), (60, kn[1]+40, 740), 2.0); c.ell(kn, (20, 15, 23), 4, R=None, mir=False); c.tube([(-15, kn[1]-4, 712, 7), (0, kn[1]-15, 694, 9), (12, kn[1]-6, 674, 7)], 3, 5, mir=False); c.tube([(18, kn[1]+3, 700, 14), (40, kn[1]+9, 706, 12)], 8, 4); o.append(('Knot', c, .035))
    chest = lambda x, z: s.shoot((x, 0, z), (0, -1, 0))[1]
    for nm, sg, x1, z1 in (('EndL', 1, 60, 552), ('EndR', -1, -50, 550)): L = [(sg*9, kn[1]-3, 684), (sg*20, min(kn[1]-8, chest(sg*20, 650)-10), 650), (x1*.75, chest(x1*.75, 612)-11, 612), (x1*.92, chest(x1*.92, 580)-10, 580), (x1, chest(x1, z1)-9, z1)]; o.append((nm, strip(L, (12, 21, 27, 29, 12), (7, 6, 5, 4, 1.5), (1, 0, 0), 10, 22), None))
    # 腰の縄と、曲げわっぱ
    c, Pb = cord(s, A([0, 10., 446]), (0, -1, -.12), 4, 7.2, 30, ((-230, -230, 370), (230, 250, 540)), 2.4, 4.4, (1, 0, -.17))
    c.f = c.f; o.append(('Rope', c, .075)); hang = s.shoot((0, 78, 380), (1, 0, 0)); hang = max(hang[0], s.shoot((0, 78, 330), (1, 0, 0))[0], s.shoot((0, 60, 420), (1, 0, 0))[0])
    B0 = A([hang+24, 62., 372]); yaw = np.radians(58); bx, by = A([np.cos(yaw), np.sin(yaw), 0]), A([-np.sin(yaw), np.cos(yaw), 0]); n = 28; a = np.linspace(0, 2*np.pi, n, endpoint=False); se = lambda c_, p=.62: np.sign(c_)*np.abs(c_)**p; sx, sy = se(np.cos(a)), se(np.sin(a)); V, F = [], []
    prof = [(0, -46), (.93, -46), (1, -42), (1, 10), (1.0, 10.5), (1.06, 10.5), (1.06, 40), (1.0, 45), (0, 46)]
    for u, z in prof: V += [tuple(B0+bx*(58*u*c_)+by*(37*u*d)+[0, 0, z]) for c_, d in zip(sx, sy)]
    for j in range(len(prof)-1):
        for i in range(n): p, q, u, w = j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i; F += ([(p, q, u)] if j == len(prof)-2 else [(p, u, w)] if j == 0 else [(p, q, u), (p, u, w)])
    o.append(('Box', outface(A(V), A(F)), None))
    # 握り飯：ふだんは箱の中。技の時だけ、骨が手もとへ運ぶ
    n = 30; a = np.linspace(0, 2*np.pi, n, endpoint=False); ro_ = np.array([min(26/max(np.cos(q-t_), .02) for t_ in (np.pi/6, np.pi*5/6, -np.pi/2)) for q in a]); ro_ = ndi.gaussian_filter1d(np.minimum(ro_, 40), 1.6, mode='wrap'); V, F = [], []
    prof = [(0, -19), (.5, -19.5), (.80, -18), (.95, -12), (1, 0), (.95, 12), (.80, 18), (.5, 19.5), (0, 19)]
    for u, d in prof: V += [tuple(B0+bx*(ro_[i]*u*np.cos(a[i]))+by*d+[0, 0, ro_[i]*u*np.sin(a[i])-4]) for i in range(n)]
    for j in range(len(prof)-1):
        for i in range(n): p, q, u, w = j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i; F += ([(p, q, u)] if j == len(prof)-2 else [(p, u, w)] if j == 0 else [(p, q, u), (p, u, w)])
    o.append(('Nigiri', outface(A(V), A(F)), None))
    c = F_(B0-[95, 95, 60], B0+[95, 95, 130], 2.0); loop = lambda d, w_, h0, h1, k: [tuple(B0+d*(w_*x)+[0, 0, z])+(3.6,) for x, z in ((-1, 0), (-1, h1), (-.7, h1+3), (.7, h1+3), (1, h1), (1, 0), (1, h0+4), (.8, h0-3), (-.8, h0-3), (-1, h0+4), (-1, 0))]
    for off in (-5, 5): c.tube([(p[0]+bx[0]*off, p[1]+bx[1]*off, p[2], p[3]) for p in loop(by, 40, -46, 46, 0)], 2, 3, mir=False); c.tube([(p[0]+by[0]*off, p[1]+by[1]*off, p[2], p[3]) for p in loop(bx, 61.5, -46, 46, 0)], 2, 3, mir=False)
    c.ell(B0+[0, 0, 53], (11, 11, 8), 3, mir=False)
    for u in (-1, 1): b_ = B0+bx*(62*u)+[0, 0, 28]; y_ = np.argmin(np.linalg.norm(Pb-(b_+[-20, 0, 60]), axis=1)); c.tube([(*b_, 4), (*(b_+[0, 0, 26]), 4), (*(Pb[y_]+[4, 0, -4]), 4.5), (*(Pb[y_]+[0, 0, 9]), 4.5)], 2, 5, mir=False)
    o.append(('Tie', c, .06)); save('mamedanuki', s, ey, mo, box=B0, bx=bx, by=by, kn=kn, rope=Pb); return o


def build(n): return neko() if n == 'nekomata' else tanuki()


def flow(n, pos, nor):
    """毛の流れ：背は後ろへ、首と胸は下へ、尾は先へ、顔は鼻から外へ"""
    from scipy.spatial import cKDTree
    cat = n == 'nekomata'; x, y, z = pos.T; ax = np.abs(x); sm = lambda a, b, v: st((v-a)/(b-a)); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; tl = tail_at(n, pos)
    C = [curve(A(TAIL[k]), 10) for k in 'AB'] if cat else [curve(A(TANU), 12)]; fl = np.zeros_like(pos)
    if cat:
        fl += [0, .95, -.30]; fl = mix(fl, A([[0, .35, -.94]]), sm(-60, -190, y)*sm(300, 420, z)); fl = mix(fl, A([[0, .15, -.99]]), sm(290, 200, z)); nose = A([0, -366, 512]); hd = sm(-150, -215, y)*sm(470, 520, z)
    else:
        fl += [0, .10, -.99]; arm = sm(150, 185, ax)*sm(330, 380, z)*sm(700, 640, z); fl = mix(fl, np.c_[np.sign(x)*.42, -.1+0*x, -.9+0*x], arm); nose = A([0, -190, 846]); hd = sm(780, 812, z)
    aw = pos-nose; aw /= np.linalg.norm(aw, axis=1)[:, None]+1e-6; fl = mix(fl, aw, hd); td = np.full(len(pos), 1e9)
    for c_ in C: dd, ii = cKDTree(c_[:, :3]).query(pos); t_ = np.gradient(c_[:, :3], axis=0); t_ /= np.linalg.norm(t_, axis=1)[:, None]; k_ = (dd < c_[ii, 3]*1.5) & (tl > .2); fl[k_] = (t_[ii]+.35*(pos-c_[ii, :3])/45)[k_]; td = np.minimum(td, dd)
    fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6; return fl


def tail_at(n, pos): x, y, z = pos.T; return st((y-300)/50)*(z > 120) if n == 'nekomata' else st((y-165)/35)*st((330-z)/40)


def lock(P, V, N, L, w, lift, bend, th=.26, side=0.):
    """先の尖った一房。根元は皮の下に沈め、腹がふくらみ、先が少し浮く → 点, 三角形, 先への割合, 横"""
    V = V/np.linalg.norm(V); S_ = np.cross(V, N); S_ /= np.linalg.norm(S_); o, u = [], []
    for t, r, h in ((0, .75, -.40), (.30, 1., .16), (1, .03, .0)):
        c = P+V*L*t+N*(L*lift*t+w*h)+(bend+S_*side)*L*t*t
        for a in (-1, 0, 1): o.append(c+S_*w*r*a+N*w*r*(th if a == 0 else -.10)); u.append((t, a))
    o = A(o); f = np.vstack([[(j*3+k, j*3+k+1, (j+1)*3+k+1), (j*3+k, (j+1)*3+k+1, (j+1)*3+k)] for j in range(2) for k in range(2)]); q = np.cross(o[f[:, 1]]-o[f[:, 0]], o[f[:, 2]]-o[f[:, 0]]); return o, np.where((q @ N < 0)[:, None], f[:, ::-1], f)


def coat(n, co, tri, uv, W, other, tris):
    """体じゅうに、一房ずつ立てる毛束。絵は体と同じ物を、同じ場所から取る。付け根の骨に丸ごと従うので、曲げても伸びない
    co: 体の点, tri: 三角形（点の番号）, uv: 三角形ごとの絵の座標 (m,3,2), W: 点ごとの骨の重み, other: ほかの部品の点"""
    from scipy.spatial import cKDTree
    from scipy import ndimage as ndi
    cat = n == 'nekomata'; r = np.random.default_rng(21); a, b, c = co[tri[:, 0]], co[tri[:, 1]], co[tri[:, 2]]; ar = np.linalg.norm(np.cross(b-a, c-a), axis=1); fn = np.cross(b-a, c-a)/(ar[:, None]+1e-9); vn = np.zeros_like(co); [np.add.at(vn, tri[:, k], fn*ar[:, None]) for k in range(3)]; vn /= np.linalg.norm(vn, axis=1)[:, None]+1e-9
    m = 90000; fi = r.choice(len(tri), m, p=ar/ar.sum()); q = r.uniform(0, 1, (m, 2)); q = np.where(q.sum(1, keepdims=True) > 1, 1-q, q); ba = np.c_[1-q.sum(1), q]; p = np.einsum('ij,ijk->ik', ba, co[tri[fi]]); nn = np.einsum('ij,ijk->ik', ba, vn[tri[fi]]); nn /= np.linalg.norm(nn, axis=1)[:, None]+1e-9
    x, y, z = p.T; ax = np.abs(x); tl = tail_at(n, p) > .5; L = np.zeros(m); w = np.zeros(m); li = np.full(m, .05); Z = np.load(f'{WK()}/{n}_pts.npz'); fv, lo, h = Z['f'].astype(np.float32), Z['lo'], float(Z['h']); deep = ndi.map_coordinates(fv, ((p+nn*26-lo)/h).T, order=1, mode='nearest') < 13      # 腋や股の奥には生やさない
    def put(k, l, wi, lf=.05): L[k], w[k], li[k] = l, wi, lf
    if cat:
        head = (y < -165) & (z > 470+np.clip(-190-y, 0, 40)); put(~tl, 40, 4.6, .035); put((z < 330) & ~tl, 27, 3.8, .02); put(z < 80, 0, 0); put((y < -110) & (z > 300) & (z < 480) & (nn[:, 1] < .1), 50, 5.2, .06); put((nn[:, 2] < -.5) & (z > 180) & (z < 330) & ~tl, 42, 4.8, .07); put(tl, 36, 4.8, .07); put(head, 24, 3.4, .035); put(head & (y < -262), 0, 0); put((z > 612) & (y < -150), 0, 0); put(head & (ax > 72) & (z < 545) & (y > -262), 34, 4., .09); put((y < -262) & (z > 430), 0, 0); put((z > 584) & (y < -150) & (nn[:, 1] < .35), 0, 0)      # 耳の内側へは、毛を出さない
    else:
        head = z > 775; arm = (ax > 150) & (z > 440) & (z < 700); put(~tl, 64, 7.2, .035); put(arm, 48, 5.6, .03); put((z < 210) & ~tl, 34, 4.8, .02); put((z < 80) | (ax > 214) & (z < 482) & (z > 330), 0, 0); put(tl, 78, 9., .09); put(head, 32, 4.4, .035); put(head & (y < -44), 0, 0); put(head & (z > 908) & (ax > 56), 0, 0); put(head & (ax > 84) & (z < 880) & (y > -44), 42, 4.6, .04)
    ok = (L > 0) & ~deep & (cKDTree(other).query(p)[0] > (9 if cat else 17)); id_ = np.flatnonzero(ok); near = []; tr = {}; keep = []      # 詰め過ぎない間隔で散らす
    G = 34.
    for i in id_:
        g_ = tuple((p[i]//G).astype(int)); d = max(L[i]*.27, w[i]*1.5); bad = False
        for e in np.ndindex(3, 3, 3):
            for j in tr.get((g_[0]+e[0]-1, g_[1]+e[1]-1, g_[2]+e[2]-1), ()):
                if (p[i]-p[j]) @ (p[i]-p[j]) < d*d: bad = True; break
            if bad: break
        if not bad: tr.setdefault(g_, []).append(i); keep.append(i)
    keep = A(keep)[:tris//8]; fl = flow(n, p[keep], nn[keep]); V, F, U, Wt = [], [], [], []; e1, e2 = b-a, c-a
    for j, i in enumerate(keep):
        k_ = r.uniform(.8, 1.25); v = fl[j]+r.normal(0, .11, 3); v = v-nn[i]*(v @ nn[i]); o, f = lock(p[i], v, nn[i], L[i]*k_, w[i]*r.uniform(.85, 1.2), li[i], A([0, 0, -.05]), side=r.normal(0, .13)); t = fi[i]; d = o-p[i]; g11, g12, g22 = e1[t] @ e1[t], e1[t] @ e2[t], e2[t] @ e2[t]; D = g11*g22-g12*g12+1e-9; d1, d2 = d @ e1[t], d @ e2[t]; J = np.stack([(g22*d1-g12*d2)/D, (g11*d2-g12*d1)/D], 1) @ np.stack([uv[t, 1]-uv[t, 0], uv[t, 2]-uv[t, 0]]); l_ = np.linalg.norm(J, axis=1).max(); J = J*min(1, .016/(l_+1e-9)); V.append(o); F.append(f+9*j); U.append(ba[i] @ uv[t]+J); Wt.append(np.repeat((ba[i] @ W[tri[t]])[None], 9, 0))
    import cv2
    im = cv2.GaussianBlur(cv2.imread(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), f'art/tex/{n}_color.jpg')), (0, 0), 2.).astype(float); T = im.shape[0]
    for j, u_ in enumerate(U):      # 絵の切れ目をまたいで、ほかの所の色を拾った房は、根元の色だけを使う
        px = im[np.clip(((1-u_[:, 1])*T).astype(int), 0, T-1), np.clip((u_[:, 0]*T).astype(int), 0, T-1)]; c0 = ba[keep[j]] @ uv[fi[keep[j]]]
        if np.abs(px-im[int((1-c0[1])*T) % T, int(c0[0]*T) % T]).max() > 34: U[j] = c0+(u_-c0)*.08
    print(n, '毛束', len(keep)); return np.vstack(V), np.vstack(F), np.clip(np.vstack(U), 0, 1), np.vstack(Wt)


HGT = None
# ---------- 絵 ----------
def _tri(vol, p): from scipy import ndimage as ndi; return ndi.map_coordinates(vol, p.T % 127, order=1, mode='wrap')


def paint(n, nmz, pos, nor, P, F, I, names, S):
    """三面図の色を、向きごとに写して混ぜ、ならした色の上に、毛の流れに沿った筋を描く。P F I: 網の頂点・面・部品の番号"""
    from sculpt import raster, ndi
    from scipy.spatial import cKDTree
    import cv2
    c = OTOMO[n]; g = S['ground']; Z = np.load(f'{WK()}/{n}_pts.npz'); fv, lo, h = Z['f'].astype(np.float32), Z['lo'], float(Z['h']); x, y, z = pos.T; ax = np.abs(x); cat = n == 'nekomata'; sm = lambda a, b, v: st((v-a)/(b-a)); mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; B = nmz == 'Body'; idx = {k: i for i, k in enumerate(names)}; pid = A([idx[k] for k in nmz])
    acc = np.zeros((len(pos), 3)); wt = np.zeros(len(pos)); tl = sm(300, 350, y)*(z > 120) if cat else sm(165, 200, y)*sm(330, 290, z)
    for v, k in (('front', 'front'), ('left', 'side'), ('right', 'side'), ('back', 'back')):
        q = {'front': lambda p: (p[:, 0]+c['CX'], p[:, 1]), 'left': lambda p: (p[:, 1]+c['SY'], -p[:, 0]), 'right': lambda p: (p[:, 1]+c['SY'], p[:, 0]), 'back': lambda p: (c['BX']-p[:, 0], -p[:, 1])}[v]
        im, m = S[k].astype(np.float32), S['m_'+k]; H, W = m.shape; u0, d0 = q(P.astype(float)); zb, _, fid = raster(np.stack([u0, g-P[:, 2]], 1).astype(float), d0.astype(float), F, np.zeros((len(P), 1)), W, H); part = np.where(fid >= 0, I[F[np.maximum(fid, 0), 0]].round(), -1)
        near = np.ones((H, W), bool)
        u, d = q(pos); py = g-z; at = lambda M, o=1: ndi.map_coordinates(M, [py, u], order=o, mode='nearest'); vis = np.clip(1-(d-at(ndi.minimum_filter(zb, 3))-6)/6, 0, 1); f = np.clip({'front': -nor[:, 1], 'back': nor[:, 1], 'left': nor[:, 0], 'right': -nor[:, 0]}[v], 0, 1)
        clean = np.ones(len(pos))
        for i in range(len(names)):      # ほかの部品のふちの近くは、写さない
            o = (part >= 0) & (part != i); k_ = pid == i; r_ = 13 if names[i] == 'Body' else 3; clean[k_] = ndi.map_coordinates((ndi.distance_transform_edt(~o) > r_).astype(np.float32), [py[k_], u[k_]], order=1, mode='nearest')
        e = 7; m2 = ndi.binary_erosion(m, iterations=e); ii = ndi.distance_transform_edt(~m2, return_distances=False, return_indices=True); bad = ndi.binary_dilation(ndi.binary_opening((im[..., 0]-im[..., 2] > 9) & m, iterations=1), iterations=7)      # 藍の布と紐
        if not cat:
            x0, x1 = dict(front=(428, 600), side=(330, 490), back=(66, 204))[k]; bad[int(g)-498:int(g)-306, x0:x1] = True; bad[int(g)-160:] |= ndi.binary_dilation(im.mean(2) > 128, iterations=4)[int(g)-160:]
        im = im[tuple(ii)]; su = u.copy()
        side = v in ('left', 'right')
        if cat and side: su += 22*sm(260, 180, z)*(y < 60)+8*sm(260, 180, z)*(y > 60)      # 絵の手前の脚に合わせる
        if not cat and side: su += 6*sm(200, 120, z)
        w = np.clip((f-.12)/.88, 0, 1)**2.4*vis*clean
        if cat:
            if v == 'front': w *= np.where(tl > .3, 0, 1)*np.where((y > -60) & (z > 60), .02, 1)
            if v == 'back': w *= np.where(tl > .3, 0, 1)*np.where((y < 60) & (z < 520), .02, 1)*np.where((y > 200) & (z < 420) & (z > 150), .05, 1)
            if side: w *= 1-.98*sm(-225, -275, y)*sm(445, 460, z)*sm(.3, .5, np.abs(nor[:, 1]))*np.where((z < 215) & ((x > 0) != (v == 'left')), .1, 1)*np.where((nor[:, 1] < -.3) & (z < 460) & (y < -150), .25, 1)
        else:
            if v == 'front': w *= np.where(tl > .3, 0, 1)*np.where((y > 60), .05, 1)
            if v == 'back': w *= np.where(tl > .3, .0, 1)*np.where((z < 330) & (y > 60) & (x < 40), .05, 1)*np.where((z < 250), .2, 1)
            if side: arm = B & (ax < 172) & (z > 380) & (z < 690) & (y > -95) & (y < 118); w *= np.where(arm, .002, 1)*np.where((y < -50) & (z > 795) & False, .02, 1)*(1-.98*sm(-20, -80, y)*sm(785, 805, z)*sm(.3, .55, np.abs(nor[:, 1])))*np.where((z < 210) & (y < 150) & (nor[:, 1] < -.2), .3, 1)
            w *= np.where(B & (v == 'front') & (ax > 150) & (z > 380) & (z < 690) & (nor[:, 1] > -.3), .1, 1)
        if v == 'front': hd_ = B*(sm(-205, -235, y)*sm(478, 492, z) if cat else sm(25, -15, y)*sm(790, 806, z))*(1-(tl > .3)); w = np.maximum(w, 1.6*hd_*np.clip((f-.05)/.40, 0, 1)*vis*clean)      # 顔は、正面の絵を優先
        w = np.where(B, w*np.clip(1-ndi.map_coordinates(bad.astype(np.float32), [py, su], order=1, mode='nearest')*2, 0, 1), w)
        acc += np.stack([ndi.map_coordinates(im[..., i], [py, su], order=1, mode='nearest') for i in range(3)], 1)*w[:, None]; wt += w
    TC = [curve(A(TAIL[k]), 10) for k in 'AB'] if cat else [curve(A(TANU), 12)]; im = S['side'].astype(np.float32); m2 = ndi.binary_erosion(S['m_side'], iterations=8); ii = ndi.distance_transform_edt(~m2, return_distances=False, return_indices=True); im = im[tuple(ii)]
    for c_ in TC:      # 尾は、横の絵の芯に沿って巻き付ける
        dd, i_ = cKDTree(c_[:, :3]).query(pos); t_ = np.gradient(c_[:, 1:3], axis=0); t_ /= np.linalg.norm(t_, axis=1)[:, None]; o_ = pos-c_[i_, :3]; lat = o_[:, 1]*-t_[i_, 1]+o_[:, 2]*t_[i_, 0]; al = o_[:, 1]*t_[i_, 0]+o_[:, 2]*t_[i_, 1]; ph = np.arctan2(lat, np.abs(o_[:, 0])+1e-6)/1.571*c_[i_, 3]*.55; q_ = c_[i_, 1:3]+t_[i_]*al[:, None]+np.c_[-t_[i_, 1], t_[i_, 0]]*ph[:, None]; k_ = tl*np.clip((c_[i_, 3]*1.6-dd)/10, 0, 1)*B; acc *= (1-k_)[:, None]; wt *= 1-k_; acc += np.stack([ndi.map_coordinates(im[..., i], [g-q_[:, 1], q_[:, 0]+c['SY']], order=1, mode='nearest') for i in range(3)], 1)*k_[:, None]; wt += k_
    raw = acc/np.maximum(wt, 1e-6)[:, None]; good = wt > .02
    for i in range(len(names)):      # 見えない所は、同じ部品の近い所から
        k_ = np.flatnonzero((pid == i) & ~good); gi = np.flatnonzero((pid == i) & good)
        if len(k_) and len(gi): gi = gi[::max(1, len(gi)//60000)]; _, ii = cKDTree(np.c_[pos[gi], nor[gi]*22]).query(np.c_[pos[k_], nor[k_]*22], k=8); raw[k_] = raw[gi][ii].mean(1)
    # 毛の流れ
    fl = flow(n, pos, nor); fl = fl+.26*np.sin(pos @ A([.053, .073, .036]))[:, None]*np.cross(nor, fl)
    r = np.random.default_rng(3); vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); K = 1.25 if cat else 1.5
    def lic(p, L, m=11): q = sum(_tri(vol, (pos+fl*t)/p) for t in np.linspace(-L/2, L/2, m)); return q/q.std()
    a, b, e = lic(1.5*K, 22*K), lic(3.4*K, 40*K), lic(12*K, 60*K)
    # ならした色：毛の向きへずらして拾うと、色の境目が毛先の形になる
    cell = 4.; p0 = pos.min(0)-20; sh = np.ceil((pos.max(0)+20-p0)/cell).astype(int)+1; col = raw.copy()
    for i, nm in enumerate(names):
        k_ = pid == i
        if nm not in ('Body', 'Scarf', 'Knot', 'EndL', 'EndR'): continue
        acc = [ndi.gaussian_filter(np.bincount(np.ravel_multi_index(((pos[k_]-p0)/cell).round().astype(int).T, sh), w_, minlength=int(np.prod(sh))).reshape(sh).astype(np.float32), 1.1) for w_ in (np.ones(k_.sum()), *raw[k_].T)]
        q = pos[k_]+(fl[k_]*(b[k_]*7*K+a[k_]*3)[:, None] if nm == 'Body' else 0); D = [ndi.map_coordinates(v_, ((q-p0)/cell).T, order=1, mode='nearest') for v_ in acc]; low = np.stack(D[1:], 1)/np.maximum(D[0], 1e-4)[:, None]; low = np.where(D[0][:, None] > 1e-3, low, raw[k_]); dt = np.clip((raw[k_].mean(1)+8)/(low.mean(1)+8), .55, 1.6)**np.where(good[k_], .55 if nm == 'Body' else .9, 0); col[k_] = low*dt[:, None]
    ao = np.zeros(len(pos))
    for t, w in ((6, .3), (16, .35), (40, .35)): ao += w*np.clip(ndi.map_coordinates(fv, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    global HGT; HGT = np.where(B, .55*b+.30*e+.30*a, 0)*(1-.55*(sm(-262, -290, y)*(z > 470) if cat else sm(-60, -110, y)*sm(790, 810, z)))
    lum = col.mean(1); L_ = np.clip(lum/150, .25, 1); body = col*(1+(.075*a+.075*b+.035*e)*(1.35-.6*L_))[:, None]*(1-.42*np.clip(1-ao, 0, 1))[:, None]
    ink = np.clip((-a-1.3)/.9, 0, 1)*np.clip(.55-.4*b, .1, .9); hi = np.clip((a-1.35)/.9, 0, 1)*np.clip(.5+.4*b, .1, .9); body = mix(body, body*.42, ink*.42); body = mix(body, body*1.25+18, hi*.55); col = np.where(B[:, None], body, col)
    ey, gz, mu = Z['eye'], Z['gaze'], Z['mouth']; ln = lambda p, r0, r1=1.6: np.clip((r0-p)/r1, 0, 1)
    if cat:
        wz = B*sm(-262, -290, y)*np.clip(1.6-np.hypot(ax/40, (z-472)/23)*1.0, 0, .85); col = mix(col, A([204, 212, 218])*(.70+.34*np.clip(ao, 0, 1)+.045*a+.03*b)[:, None], np.clip(wz*1.12, 0, .95))
        hdq = np.sqrt((x/104)**2+((y+230)/96)**2+((z-556)/78)**2); es = sm(1.05, 1.16, hdq)*sm(590, 612, z)*(ax > 40); ear = B & (es > 0) & (y > -300) & (y < -120); E_ = A([np.interp(z, (598, 620, 640, 656, 672), v_) for v_ in ((68, 78, 88, 95, 101), (12, 19, 18, 12, 4))]); hol = ear*np.clip((E_[1]-np.abs(ax-E_[0]))/6, 0, 1)*np.clip((-nor[:, 1]-.05)*4, 0, 1); pk = A([112, 128, 172])*(.62+.5*np.clip(ao, 0, 1)+.05*a)[:, None]; dk = A([50, 54, 60])*(1+.12*a+.10*b)[:, None]
        col = mix(col, dk, ear*es*(1-hol)*.55); hol = hol*es; col = mix(col, pk, hol*.9); wh = hol*np.clip((np.abs(ax-E_[0]+E_[1]*.55)*-1+7)/6, 0, 1)*np.clip(.5+.6*a, 0, 1); col = mix(col, A([[150, 160, 176.]]), wh*.5)
        lu_ = col.mean(1); k_ = B*(y < -215)*np.clip((z-499)/6, 0, 1)*np.clip((545-z)/8, 0, 1)*np.clip((ax-24)/8, 0, 1); col = col*(1-k_*(1-np.minimum(1, 66/np.maximum(lu_, 1))))[:, None]      # ひげの写り込みを消す
        fs = B*(y < -215)*sm(556, 576, z)*sm(646, 618, z); fan = ax/(11+np.clip(z-560, 0, 90)*.42)+.05*b; st_ = np.maximum(np.exp(-((fan-.42)/.17)**2), np.maximum(np.exp(-((fan-1.15)/.20)**2), np.exp(-((fan-2.)/.24)**2)*.7)); col = mix(col, A([[34, 37, 40.]]), fs*st_*.62); col = mix(col, A([[112, 118, 124.]]), fs*np.clip(1-st_*1.6, 0, 1)*(fan < 2.2)*.28)      # 額の縞
        for (xa, za), (xb, zb), w_ in (((70, 553), (112, 548), 3.6), ((66, 526), (112, 512), 4.2), ((58, 506), (108, 490), 3.8)): t_ = np.clip((ax-xa)/(xb-xa), 0, 1); zc = za+(zb-za)*t_+4*np.sin(t_*3); col = mix(col, A([[36, 39, 42.]]), B*(y < -170)*np.exp(-((z-zc)/(w_*(1.2-.5*t_)))**2)*np.clip((ax-xa)/8, 0, 1)*.6)      # 頬の縞
        ns = B*np.clip((np.interp(z, (479, 484, 501, 506, 509), (0, 4, 16.5, 14, 0))-ax)/2+.5, 0, 1)*(y < -330)*(z > 479)*(z < 508); col = mix(col, A([92, 98, 134])*(.8+.4*np.clip(nor[:, 2], 0, 1))[:, None], ns); col = mix(col, A([[52, 46, 58.]]), B*np.exp(-((ax-12)/3.6)**2-((z-495)/2.6)**2)*(y < -330)*.9)
        for i in range(12): q = A([19+(i % 4)*7, 494-(i//4)*7+(i % 4)*1.5]); col = mix(col, A([[70, 74, 82.]]), np.exp(-((ax-q[0])/1.5)**2-((z-q[1])/1.5)**2)*(y < -300)*B*.3)
    else:
        hdq = np.sqrt((x/126)**2+((y-8)/116)**2+((z-880)/106)**2); es = sm(1.02, 1.12, hdq)*sm(905, 925, z)*(ax > 50); ear = B & (es > 0); E_ = A([np.interp(z, (915, 930, 952, 973, 988), v_) for v_ in ((84, 87, 94, 99, 101), (2, 12, 23, 18, 6))]); hol = ear*np.clip((E_[1]-np.abs(ax-E_[0]))/6, 0, 1)*np.clip((-nor[:, 1]-.0)*4, 0, 1); hol = hol*es; col = mix(col, A([40, 46, 52])*(1+.12*a)[:, None], ear*es*(1-hol)*np.clip(.55+.5*nor[:, 1]+sm(955, 985, z)*.4, 0, .9)); col = mix(col, A([152, 180, 206])*(.86+.34*np.clip(ao, 0, 1)+.09*a+.07*b)[:, None], hol*.9)
        mu_ = (ax-60)*.94-(z-866)*.34; mv_ = (z-866)*.94+(ax-60)*.34; ms = B*np.clip((1.12-np.hypot(mu_/44, mv_/23)+.10*b)*3.2, 0, 1)*sm(-20, -44, y+np.clip(ax-70, 0, 40)*-.8)*(z > 820); col = mix(col, A([44, 52, 62])*(1+.13*a+.12*b)[:, None], ms*.78)      # 目のまわりの、黒い隈
        ns = B*np.clip((1.05-np.hypot(ax/20, (z-833)/15.5))*6, 0, 1)*(y < -160); col = mix(col, A([38, 38, 42])*(.75+.9*np.clip(nor[:, 2]-.2, 0, 1)+.05*a)[:, None], ns); col = mix(col, A([[12, 12, 14.]]), B*np.exp(-((ax-9)/4.6)**2-((z-829)/3.8)**2)*(y < -172))
        for i in range(12): q = A([20+(i % 4)*7, 826-(i//4)*7+(i % 4)*1.5]); col = mix(col, A([[44, 48, 56.]]), np.exp(-((ax-q[0])/1.6)**2-((z-q[1])/1.6)**2)*(y < -110)*B*.65)
    mm = curve(np.c_[mu, np.ones(len(mu))], 12)[:, :3]; dm = np.where(y < -300, cKDTree(mm[:, ::2]).query(np.c_[ax, z])[0], 99) if cat else cKDTree(mm).query(np.c_[ax, y, z])[0]; col = mix(col, A([[34, 36, 44.]]), ln(dm, 2.7 if cat else 4.8, 1.8 if cat else 2.4)*B*(np.clip((40-ax)/14, 0, .85) if cat else .9))
    near2 = lambda q, u, v: np.clip(1.25-np.hypot((u+6)/34, (v-17)/17), 0, 1)*(np.linalg.norm(q, axis=1) < 60)
    for p, gg in zip(ey, gz):      # 目のふち
        q = pos-p; s_ = np.sign(p[0]); near = (np.linalg.norm(q, axis=1) < 46) & B; uu = (q @ np.cross(gg, [0, 0, 1.]))*-s_; vv = q[:, 2]-(.07 if cat else -.12)*uu; d = np.hypot(uu/(20.5 if cat else 15.5), vv/(np.where(vv > 0, 15., 16.6) if cat else 12));
        if cat: col = mix(col, A([[84, 90, 96.]])*(1+.16*a+.10*b)[:, None], near2(q, uu, vv)*B*.34); e_ = B*np.clip(1.5-np.hypot((np.abs(q[:, 0]+s_*17))/17, (q[:, 2]+24)/13), 0, 1)*near; lu_ = col.mean(1); col = col*(1-e_*(1-np.minimum(1, 58/np.maximum(lu_, 1))))[:, None]      # 目の上と目頭：しわに見える暗い筋を、明るい毛でならす
        col = mix(col, A([[20, 22, 26.]]), np.clip((1.14-d)/.2, 0, 1)*near); col = mix(col, A([[122, 130, 140.]]) if cat else A([[62, 70, 80.]]), np.exp(-((d-1.42)/.13)**2)*near*np.clip(-vv/8+.4, 0, 1)*.6)
    k_ = nmz == 'Eyes'; R0, D0 = CAT_EYE if cat else (14.5, 8.6)
    for p, gg in zip(ey, gz):
        m = np.flatnonzero(k_ & (np.sign(x) == np.sign(p[0]))); q = pos[m]-(p-gg*D0); q /= np.linalg.norm(q, axis=1)[:, None]; g2 = gg*[.55, 1, 1]; g2 /= np.linalg.norm(g2); an = np.degrees(np.arccos(np.clip(q @ g2, -1, 1))); sd = np.cross(g2, [0, 0, 1.]); sd /= np.linalg.norm(sd); up = np.cross(sd, g2); u_, v_ = np.degrees(q @ sd), np.degrees(q @ up)
        if cat:      # 明るい琥珀の目と、ふっくらした縦長の瞳（細い線は、にらんで見える。真ん丸は、犬や人に見える）
            c_ = A([96, 158, 190])*(1-.30*sm(36, 54, an)+.05*np.sin(np.arctan2(v_, u_)*23)*sm(14, 26, an))[:, None]; c_ = mix(c_, A([[112, 190, 214.]]), np.clip((-v_+4)/34, 0, 1)*np.exp(-((an-30)/12)**2)*.6); c_ = mix(c_, A([[44, 92, 140.]]), np.exp(-(np.maximum(np.hypot(u_/18.5, v_/28)-1, 0)/.32)**2)*.45); c_ = mix(c_, A([[10, 11, 13.]]), np.clip((1.05-np.hypot(u_/18.5, v_/28))*6, 0, 1)); c_ = mix(c_, A([[16, 22, 30.]]), np.clip((an-52)/5, 0, 1)); c_ *= (1-.40*np.clip((v_-12)/22, 0, 1))[:, None]
        else: c_ = mix(np.zeros((len(m), 3))+[20, 32, 50], A([[9, 10, 13.]]), np.clip((22-an)/4, 0, 1)); c_ = mix(c_, A([[14, 18, 26.]]), np.clip((an-42)/8, 0, 1)); c_ += np.clip(-v_/40, 0, 1)[:, None]*A([10, 18, 28])*((an > 23) & (an < 44))[:, None]
        sd_ = np.sign(p[0]); lid = v_-(-.07 if cat else .18)*u_*sd_*-1; k2 = np.clip((lid-(37 if cat else 19))/4, 0, 1); k3 = np.clip((-v_-(38 if cat else 24))/5, 0, 1); c_ = mix(c_, A([[13, 14, 15.]]) if cat else A([[34, 37, 42.]]), np.maximum(k2, k3))
        hl = g2+A([-.18, 0, .32]); hl /= np.linalg.norm(hl); col[m] = mix(c_, A([[238, 242, 242.]]), np.clip(((12 if cat else 8.5)-np.degrees(np.arccos(np.clip(q @ hl, -1, 1))))/3, 0, 1))
        if cat: h2 = g2+A([.22, 0, -.24]); h2 /= np.linalg.norm(h2); col[m] = mix(col[m], A([[150, 178, 196.]]), np.clip((7-np.degrees(np.arccos(np.clip(q @ h2, -1, 1))))/5, 0, 1)*.5)      # 下の、やわらかい照り返し
    k_ = nmz == 'Whisk'; col[k_] = A([196, 200, 204]) if cat else A([120, 132, 144])
    if cat:
        k_ = nmz == 'Collar'; fr = _tri(vol, pos/1.8); col[k_] = (A([92, 79, 68])*(.55+.45*np.clip(nor[:, 2]*.5+.6, 0, 1)+.10*fr+.16*np.sin(np.arctan2(x, -(y+178))*52+z*.3))[:, None])[k_]
        k_ = nmz == 'Shard'; q = pos-Z['shard']; sk = np.zeros(len(pos)); u_, v_ = q[:, 0], q[:, 2]
        for i in range(4): t = u_*.8+v_*.6-(-22+i*7)+3*np.sin((u_-v_)*.18+i); sk = np.maximum(sk, np.clip((1.9-np.abs(t))/1.3, 0, 1)*sm(-24, -14, u_*.7-v_*.4))      # 染付の波
        cl = np.clip((13-np.hypot(u_-9, v_+16))/2.5, 0, 1)*np.clip(np.abs(np.hypot(u_-9, v_+16) % 6-3)-1, 0, 1); e_ = np.exp(-((v_-4+u_*.3)/3)**2)*.0; cc = A([222, 228, 228])*(.92+.04*fr)[:, None]; cc = mix(cc, A([[158, 116, 74.]]), np.clip(sk+cl, 0, 1)*.85); cc = mix(cc, A([[150, 158, 164.]]), (np.abs(nor[:, 1]) < .75)*.8); col[k_] = cc[k_]
    else:
        fr = _tri(vol, pos/2.1); wv = np.sin(pos @ A([1.1, .4, 0]))*np.sin(z*1.15); cl = np.isin(nmz, ('Scarf', 'Knot', 'EndL', 'EndR')); base = col[cl]; bl = np.clip((base[:, 0]-base[:, 2]-6)/14, 0, 1); lu = base.mean(1); fix = A([112, 93, 73])*(np.clip(lu, 40, 140)/93)[:, None]; base = mix(fix, base, bl); col[cl] = base*(1+.05*fr[cl]+.05*wv[cl])[:, None]*(1-.40*np.clip(1-ao[cl]*1.0, 0, 1)*.6)[:, None]
        inn = cl & (nmz == 'Scarf') & ((nor[:, :2]*(pos[:, :2]-[0, 14])).sum(1) < 0); col[inn] *= .45
        k_ = nmz == 'Rope'; t = np.arctan2(x, -(y-10)); s_ = .5+.5*np.sin(t*60+z*.55); col[k_] = (A([78, 112, 140])*(.52+.42*s_+.12*fr+.18*np.clip(nor[:, 2], -1, 1))[:, None])[k_]
        k_ = nmz == 'Tie'; col[k_] = (A([86, 122, 150])*(.66+.14*fr+.25*np.clip(nor[:, 2], -1, 1)+.12*np.sin((x+y+z)*.9))[:, None])[k_]
        k_ = nmz == 'Nigiri'; q = pos-Z['box']+[0, 0, 4.]; u_ = q @ Z['bx']; gn = _tri(vol, pos/3.2); nori = (np.abs(u_) < 12.5) & (q[:, 2] < 6); w_ = A([206, 224, 232])*(.92+.16*gn)[:, None]; w_[nori] = (A([30, 38, 34])*(.8+.5*_tri(vol, pos/2.))[:, None])[nori]; col[k_] = w_[k_]
        k_ = nmz == 'Box'; q = pos-Z['box']; gr = _tri(vol, np.c_[(q @ Z['bx'])/38, (q @ Z['by'])/38, q[:, 2]/2.0])+.5*_tri(vol, np.c_[(q @ Z['bx'])/60, (q @ Z['by'])/60, q[:, 2]/5.0]); top = nor[:, 2] > .7; g2 = _tri(vol, np.c_[(q @ Z['bx'])/40, (q @ Z['by'])/2.2, 0*x]); w_ = A([104, 156, 196])*(.86+.07*np.where(top, g2, gr)+.10*nor[:, 2])[:, None]; w_ *= (1-.45*np.exp(-((q[:, 2]-9)/2.2)**2)-.25*np.exp(-((q[:, 2]+44)/3)**2)-.2*sm(-20, -46, q[:, 2]))[:, None]; col[k_] = w_[k_]
    return np.clip(col, 0, 255)
