"""着せ替え「初春の獅子」。体と髪と顔布はナナシの素体、上に着る物は設定画（shogatsu_sheet / _upper / _parts）の寸法で作る。
x=本人の左, y=奥, z=上。絵の (px, py) は ((px-259)*K, (733-py)*K)"""
from scipy import ndimage as ndi
import numpy as np
import kyubi_shape as KS, nanashi_shape as NS
from kyubi_shape import A, nz, ss, grid, out, spline, tube, lathe, put, band, PARTS
from sculpt import pchip
KS.SPREAD = 0.; K = 1.2966; CX, GY, BX = 259., 733., 1087.
P_ = lambda px, py: ((px-CX)*K, (GY-py)*K)
NS.fan = lambda x, z, sg: np.asarray(x, float)*0      # 襷は無いので、絞りのしわも無い
fy = lambda x, z, o=0.: float(NS.push(A([[x, float(NS.tsurf(x, z, -1)), z]]))[0, 1])-o
by = lambda x, z, o=0.: float(NS.tsurf(x, z, 1))+o
def add(name, V, F, U, wh, mat, w, tex='extra', **o): put(name, V, F, U, wh, mat=mat, tex=tex, w=w, **o)
def face(V, F, ax): n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]) @ A(ax, float); return F if n.sum() > 0 else F[:, ::-1]


# ---------------------------------------------------------------- 袖：先へ広がり、奥の下がり（たもと）が長い
T_ = [(0, 60, 4, 749), (.15, 97, 6, 741), (.30, 122, 10, 716), (.5, 157, 17, 664), (.75, 188, 22, 572), (1., 206, 25, 480)]
B_ = [(0, 80, 6, 650), (.15, 88, 10, 636), (.30, 92, 16, 622), (.5, 97, 34, 566), (.75, 107, 58, 474), (1., 117, 78, 386)]
def sleeve(s, th, grow=0.):
    """s: 肩0→袖口1, th: 0=外の縁, 90°=前, 180°=内の下がり, 270°=後ろ"""
    cv = lambda q: np.stack([pchip(A(q)[:, 0], A(q)[:, i])(np.clip(s, 0, 1)) for i in (1, 2, 3)], -1); T, B = cv(T_), cv(B_); w = np.interp(s, [0, .15, .30, .5, .75, 1], [28, 39, 44, 43, 46, 50]); wb = np.interp(s, [0, .15, .30, .5, .75, 1], [32, 43, 47, 42, 38, 36])
    g = (1-np.cos(th))/2; C = T+(B-T)*g[..., None]; p = np.sin(th); C[..., 1] -= np.sign(p)*np.abs(p)**.78*np.where(p > 0, w, wb)*(1-grow); C[..., 2] += ss(s, .55, 1.)*np.clip(p, 0, 1)**1.5*20
    if grow: M_ = (T+B)/2; C = C+(M_-C)*grow
    return C


def build_sleeves():
    n, m = 45, 32; th = np.linspace(0, 2*np.pi, n); s = np.linspace(0, 1, m); TH, S = np.meshgrid(th, s, indexing='ij'); P = sleeve(S, TH); N = nz(P-P[:-1].mean(0)[None])
    f = (1.7*np.sin(TH*4+S*5+.6)*ss(S, .2, .5)+2.6*np.sin(TH*3-S*9)*np.exp(-((S-.42)/.12)**2)+1.5*np.sin(TH*7+S*3)*ss(S, .5, 1.))*np.clip(np.abs(np.sin(TH))*1.8, 0, 1); P = P+N*f[..., None]; k = s < .62; P[:, k] = NS.push2(P[:, k]); P[-1] = P[0]
    V, F, U = grid(P); F = out(V, F); put('sleeve', V, F, NS.arc(P), (640, 620), w='sleeve', mir=True, frac=np.repeat((TH/np.pi)[..., None], 1, -1).reshape(-1, 1))
    c = P[:-1].mean(0)[None]; Q = P-N*2.6; j = 9; V, F, U = grid(Q[:, j:]); F = out(V, F)[:, ::-1]; put('sleeve_in', V, F, U, (200, 220), mat='inner', w='sleeve', mir=True)
    V, F, U = grid(np.stack([P[:, -1], (P[:, -1]+Q[:, -1])/2-[0, 0, 1.2], Q[:, -1]], 1)); put('sleeve_rim', V, face(V, F, (0, 0, -1)), U, (300, 10), mat='gold', w='sleeve', mir=True)
    # 二枚目：白い下着の袖が、袖口からわずかにのぞく
    s2 = np.linspace(.70, 1., 7); TH, S = np.meshgrid(th[::2], s2, indexing='ij'); Q = sleeve(S, TH, .085); Q[..., 2] -= 3.5*ss(S, .8, 1.); V, F, U = grid(Q); put('sleeve2', V, out(V, F), U, (300, 80), mat='shiro', w='sleeve', mir=True); c = Q[:-1].mean(0)[None]; Q2 = Q+(c-Q)*.05; V, F, U = grid(Q2); put('sleeve2_in', V, out(V, F)[:, ::-1], U, (60, 40), mat='inner', w='sleeve', mir=True); V, F, U = grid(np.stack([Q[:, -1], Q2[:, -1]], 1)); put('sleeve2_rim', V, face(V, F, (0, 0, -1)), U, (200, 8), mat='shiro', w='sleeve', mir=True)
    # 腕に沿う黒い袖。手首まで
    a, b = A([133, 35, 588.]), A([148.4, 29.6, 443.]); zs = np.linspace(0, 1, 20); R = NS.limb(a, b, zs, 22, lambda t, j: 3.4+1.1*np.sin(j*1.35+np.sin(t+j)*.9)+.6*np.sin(t*3+j), tilt=3); V, F, U = grid(R); put('ude', V, out(V, F), U, (260, 300), mat='dark', w='fore', mir=True)
    for j, k in ((0, 1), (-1, -1)): e = R[:, j]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.10, e+(c-e)*.40-[0, 0, k*7]], 1); V, F, U = grid(Q); put(f'ude_e{k}', V, face(V, F, (0, 0, k)), U, (160, 12), mat='darkhem', w='fore', mir=True)


def build_neck():
    """上着の打ち合わせの細い金の縁"""
    for n, sg in (('eri_L', 1), ('eri_R', 1)):
        p = next(q for q in PARTS if q['name'] == n); n_ = {'eri_L': 52, 'eri_R': 38}[n]; P = p['V'].reshape(5, n_, 3); e = P[0] if n == 'eri_L' else P[-1]
        L = e[(e[:, 2] < 752) | (e[:, 1] < 10)]; L = L[2:]; d_ = nz(L[-1]-L[-4]); L = L if L[-1][2] < 625 else np.r_[L, [L[-1]+d_*[1, .35, 1]*q_ for q_ in (6, 12, 18, 24)]]; V, F, U, l = tube(L-[0, 1.2, 0], 1.7, 5); add('eri_h', V, F, U, (16, 64), 'gold', 'torso', share='goldc', rep=l/60)


# ---------------------------------------------------------------- 帯と注連縄
def twist(name, C, r, w, n, m=14, pitch=62., share='shime'):
    """紅白の撚り縄。2本の太い糸"""
    C, L = spline(C, n); T = nz(np.gradient(C, axis=0)); N = np.zeros_like(C); v = A([0, 0, 1.]) if abs(T[0, 2]) < .8 else A([0, 1., 0]); N[0] = nz(np.cross(T[0], v))
    for i in range(1, n): N[i] = nz(N[i-1]-T[i]*(N[i-1] @ T[i]))
    B = np.cross(T, N); s = np.linspace(0, L, n); t = np.linspace(0, 2*np.pi, m+1); r = np.broadcast_to(r, n); R = np.zeros((m+1, n, 3))
    for i, a in enumerate(t): ph = a+s*2*np.pi/pitch; q = r*(.70+.30*np.abs(np.sin(a))**.8); R[i] = C+q[:, None]*(np.cos(ph)[:, None]*N+np.sin(ph)[:, None]*B)
    V, F, U = grid(R); cc = V[F].mean(1)-C[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*cc).sum() > 0 else F[:, ::-1]
    for e, o in ((0, -1), (n-1, 1)): c = len(V); V = np.r_[V, (C[e]+T[e]*o*r[e]*.4)[None]]; U = np.r_[U, [[.25, .5]]]; i = np.arange(m); q = np.stack([np.full(m, c), i*n+e, (i+1)*n+e], 1); F = np.r_[F, q if (np.cross(V[q[0, 1]]-V[q[0, 0]], V[q[0, 2]]-V[q[0, 0]]) @ T[e])*o > 0 else q[:, ::-1]]
    add(name, V, F, U, (128, 256), 'shime', w, share=share, rep=L/60); return C


def tassel(c, up, w, k=1.):
    q = [(.1, 4), (8.5, 3), (9.4, 0), (8.6, -3), (9.6, -5), (8.8, -8), (9.6, -10), (11.5, -18), (13.8, -30), (15.5, -44), (13.6, -45), (.1, -40)]; V, F, U = lathe(A(q)*k, 20, c, up, .045, 10); add('fusa', V, F, U, (128, 160), 'fusa', w, share='fusa')


def build_obi():
    n, m = 65, 13; t = np.linspace(0, 2*np.pi, n); z = np.linspace(492, 540, m); TT, Z = np.meshgrid(t, z, indexing='ij'); v = (Z-492)/48; r = 2.4*np.abs(np.sin(v*np.pi*4+.3*np.sin(2*TT)+.4*np.sin(TT+1)))**.6*np.clip(np.minimum(v, 1-v)*9, 0, 1)
    c, s = np.cos(TT), np.sin(TT); q = (np.abs(c)**2.3+np.abs(s)**2.3)**(-1/2.3); ring = lambda r: (s*q*(89+r), np.where(c > 0, -(77+r)*c*q, -(55+r)*c*q)); X, Y = ring(r); P = np.stack([X, Y, Z], -1); V, F, U = grid(P); put('obi', V, out(V, F), U, (900, 130), mat='obi', w='hips')
    for j in (0, m-1): R = np.stack([P[:, j], P[:, j]*[.93, .93, 1], P[:, j]*[.80, .80, 1]+[0, 0, 4 if j == 0 else -4]], 1); V, F, U = grid(R); put(f'obi_e{j}', V, face(V, F, (0, 0, 1 if j else -1)), U, (300, 14), mat='obi_h', w='hips')
    f = lambda a, r: A([np.sign(np.sin(a))*1, 1])*0+A([np.sin(a), 0])*0      # 使わない
    def at(a, r): c, s = np.cos(a), np.sin(a); q = (abs(c)**2.3+abs(s)**2.3)**(-1/2.3); return s*q*(89+r), -(77+r)*c*q if c > 0 else -(55+r)*c*q
    # 腰の縄は、前と後ろの結び目の間を半周ずつ。横へ行くほど少し上がる
    for sg in (1, -1): a = np.linspace(.06, np.pi-.06, 15); twist('shime', [(sg*at(q, 9.5-7*np.sin(q))[0], at(q, 9.5-7*np.sin(q))[1], 512+5*np.sin(q)) for q in a], 10.8, 'hips', 46)
    for y0, d, nm in ((-88, -1, 'f'), (66, 1, 'b')):      # 結び目と、二本の垂れ
        for P, r in (([(-22, y0, 517), (-10, y0+d*8, 525), (4, y0+d*11, 515), (10, y0+d*7, 499), (2, y0, 490)], 9.5), ([(22, y0, 515), (12, y0+d*5, 497), (-3, y0+d*9, 494), (-10, y0+d*8, 508), (-2, y0+d*3, 522)], 9.5)): twist('musubi', P, r, 'hips', 13, 12)
        for sg in (1, -1): C = twist('tare', [(sg*10, y0+d*1, 500), (sg*22, y0+d*4, 486), (sg*(30 if d < 0 else 30), y0+d*4, 455), (sg*33, y0+d*3, 424), (sg*33, y0+d*2, 412)], [9]*16, f'tare_{nm}{"L" if sg > 0 else "R"}', 16, 12); tassel(C[-1], C[-3]-C[-1], f'tare_{nm}{"L" if sg > 0 else "R"}')
        for sg in (1, -1):      # 紙垂：四つ折りの板を、段ごとにずらす
            x, z = sg*(41 if d < 0 else 44), 497.; q = []
            for i in range(4):
                e = sg*(1 if i % 2 == 0 else 1); w_, h_, sl = 15.5, 21., 9.; x0 = x+sg*(3+7.*i); z0 = z-i*20.; o = d*(2.5 if i % 2 else 0); q.append(([x0-sg*w_*.2-w_*.5, y0+d*7+o, z0], [x0-sg*w_*.2+w_*.5, y0+d*7+o, z0+sg*-0]))
                a0, b0, c0, d0 = A([x0-w_*.5+3, y0+d*(5+i)+o, z0-1.5]), A([x0+w_*.5+3, y0+d*(5+i)+o, z0+5.5]), A([x0+w_*.5-3.5, y0+d*(5+i)+o, z0-h_+5]), A([x0-w_*.5-3.5, y0+d*(5+i)+o, z0-h_-2.5]); G = np.stack([np.stack([a0, d0]), np.stack([b0, c0])]); G = G if sg > 0 else np.stack([np.stack([b0*[1, 1, 1]-[0, 0, 7], c0*[1, 1, 1]+[7, 0, -7]]), np.stack([a0+[0, 0, 7], d0+[7, 0, 7]])])
                for th, fl in ((0, 0), (.9, 1)): V, F, U = grid(G+[0, -d*th, 0]); F = face(V, F, (0, d if not fl else -d, 0)); add('shide', V, F, U, (48, 64), 'kami', f'tare_{nm}{"L" if sg > 0 else "R"}', share='kami')
    # 左の腰の、茶色い細い房紐
    P = [(76, -40, 530), (78, -46, 516), (79, -48, 492), (80, -52, 450), (83, -55, 412)]; V, F, U, L = tube(spline(P, 14)[0], 3., 6); add('himo', V, F, U, (24, 160), 'himo', 'obif', share='himo', rep=L/60); V, F, U = lathe([(.1, 4), (4, 3), (4.4, -1), (3.6, -3), (5.4, -12), (5.8, -26), (.1, -23)], 10, P[-1], (0, 0, 1), .07, 5); add('himo_f', V, F, U, (48, 64), 'himof', 'obif', share='himof')


# ---------------------------------------------------------------- 首の縄と鈴
def neck_rope():
    f = lambda px, py, o: (P_(px, py)[0], fy(P_(px, py)[0], min(P_(px, py)[1], 742.), o), P_(px, py)[1])
    P = [(0, by(0, 722, 8), 720), (20, by(20, 724, 8), 724), (40, by(40, 732, 8), 735), (56, 32, 752), (64, 8, 764), (62, -20, 760), f(306, 180, 8), f(300, 200, 8), f(288, 219, 9), f(272, 226, 9), f(258, 228, 9), f(243, 225, 9), f(228, 214, 9), f(218, 196, 8), f(214, 180, 8), (-62, -20, 760), (-64, 8, 764), (-56, 32, 752), (-40, by(-40, 732, 8), 735), (-20, by(-20, 724, 8), 724), (0, by(0, 722, 8), 720)]
    KS.rope('neck', P, 5.4, 'neckrope', closed=True, step=4.6)
    for px, py, r in ((230, 232, 9.4), (259, 245, 13.), (288, 232, 9.4)):
        x, z = P_(px, py); y = fy(x, z)-r*.85-2; a = np.linspace(-np.pi/2+.02, np.pi/2-.02, 13); q = [(np.cos(t)*r*(1.07 if abs(t) < .16 else 1), np.sin(t)*r*.96) for t in a]; q[-1] = (.1, r*.96); V, F, U = lathe(q, 20, (x, y, z), (0, -.12, 1)); add('suzu', V, F, U, (512, 256), 'bell', 'neckrope', share='bell'); a = np.linspace(0, 2*np.pi, 11); V, F, U, _ = tube(np.stack([np.zeros(11)+x, y+3.6*np.cos(a), z+r+3.4+4.6*np.sin(a)], 1), 1.5, 5, cap=False); add('suzu_l', V, F, U, (16, 16), 'gold2', 'neckrope', share='knot')
    # 獅子頭と肩掛けをつなぐ細い紐
    P = [f(208, 210, 3), f(222, 207, 6), f(240, 203, 5), f(258, 198, 7), f(275, 193, 6), f(290, 187, 7)]; V, F, U, L = tube(spline(P, 22)[0], 2.2, 6); add('himo', V, F, U, (24, 160), 'himo', 'torso', share='himo', rep=L/60); V, F, U = lathe([(.1, 6), (5, 4.5), (6, 0), (5, -4.5), (.1, -6)], 10, P[-1], (1, 0, .4)); add('himo_k', V, F, U, (24, 24), 'himo', 'torso', share='himo', rep=.3)
    for dx in (-3, 5): Q = [P[-1], A(P[-1])+[dx, -3, -9], A(P[-1])+[dx*1.6, -2, -20]]; V, F, U, L = tube(spline(Q, 6)[0], 1.7, 5); add('himo', V, F, U, (24, 160), 'himo', 'torso', share='himo', rep=.4)


# ---------------------------------------------------------------- 肩掛け（唐草）
#   前の縁 → 肩 → 背中 → 右の縁、の順の縦の線。上は首の縄の下から
COLS = [
    [(44, None, 716), (56, None, 688), (76, None, 662), (104, -56, 640), (136, -47, 616), (168, -26, 584), (198, 14, 540), (221, 58, 490), (238, 88, 436)],
    [(57, -34, 748), (82, -26, 744), (108, -16, 734), (134, 0, 710), (158, 24, 668), (178, 52, 610), (196, 80, 546), (212, 104, 478), (225, 122, 408)],
    [(60, 6, 757), (82, 12, 752), (107, 24, 737), (128, 42, 706), (146, 64, 658), (160, 86, 598), (173, 104, 532), (184, 120, 462), (193, 134, 388)],
    [(50, 34, 744), (66, 44, 732), (84, 55, 710), (100, 68, 674), (112, 81, 626), (122, 94, 572), (131, 106, 512), (139, 118, 448), (146, 129, 378)],
    [(24, 56, 728), (36, 63, 714), (50, 70, 690), (64, 77, 654), (75, 85, 610), (84, 94, 560), (90, 103, 506), (94, 111, 450), (96, 119, 392)],
    [(-10, 62, 722), (-1, 67, 708), (12, 72, 684), (27, 77, 650), (40, 83, 610), (51, 90, 565), (60, 97, 518), (66, 104, 470), (70, 110, 424)],
    [(-42, 50, 728), (-34, 57, 712), (-22, 64, 688), (-6, 70, 656), (10, 75, 620), (24, 80, 580), (35, 86, 540), (43, 92, 500), (49, 97, 462)]]
CN, CM = 57, 27
def cape_grid():
    q = [[tuple(p) if p[1] is not None else (p[0], fy(p[0], p[2], 6.), p[2]) for p in c] for c in COLS]; from scipy.interpolate import CubicSpline
    C = np.stack([spline(c, CM)[0] for c in q]); u = np.linspace(0, 1, CN); P = CubicSpline(np.linspace(0, 1, len(q)), C, axis=0)(u); v = np.linspace(0, 1, CM)[None]; U = u[:, None]
    n = nz(np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))); n *= np.sign((n*(P-A([20, 0, 0])*1.)*[1, 1, 0]).sum(-1, keepdims=True)+1e-9)
    f = (6.5*np.sin(U*31+1.2+1.4*np.sin(v*2.2))+3.2*np.sin(U*54-v*3))*ss(v, .12, .9)+1.6*np.sin(U*17+v*7)*ss(v, .02, .25)*(1-v)      # 首元から放射に走るひだ
    P = P+n*(f+1.5)[..., None]; P = np.concatenate([NS.push2(P[:, :15], 5.), P[:, 15:]], 1); h = np.random.default_rng(8)      # 裂けた裾
    tk = np.interp(u, np.linspace(0, 1, 15), [-10, 22, -6, 14, 2, 34, -14, 10, 26, -8, 12, 30, -6, 16, -16]); fine = np.where(np.arange(CN) % 2 == 0, 7., -5.)+h.uniform(-4, 4, CN); l = np.linalg.norm(np.diff(P, axis=1), axis=2).sum(1); cut = 1-(tk+fine)/l; t = np.linspace(0, 1, CM)
    R = np.zeros_like(P)
    for i in range(CN): c_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[i], axis=0), axis=1))]/l[i]; s_ = t*np.interp(t, [0, .72, 1], [1, 1, cut[i]]); R[i] = np.stack([np.interp(np.clip(s_, 0, 1), c_, P[i, :, k])+(np.clip(s_-1, 0, 1)*l[i]*(P[i, -1, k]-P[i, -2, k])/np.linalg.norm(P[i, -1]-P[i, -2])) for k in range(3)], -1)
    return R, n


def over(P, off=5., it=6):
    """下の布（胴と左の袖）より外へ出す。押した量はなだらかにつなぐ"""
    from scipy.spatial import cKDTree; from scipy import ndimage as ndi; from sculpt import normals
    q = [p for p in PARTS if p['name'] in ('torso_front', 'torso_back', 'sleeve')]; V = np.concatenate([p['V'] for p in q]); N = np.concatenate([normals(p['V'], p['F'].astype(np.int32)) for p in q]); k = V[:, 0] > -60; V, N = V[k], N[k]; T = cKDTree(V); sh = P.shape
    for i in range(it):
        X = P.reshape(-1, 3); d, j = T.query(X, k=6); s = ((X[:, None]-V[j])*N[j]).sum(-1).min(1); m = np.clip(off-s, 0, 40)*(d[:, 0] < 48); D = (N[j].mean(1)*m[:, None]).reshape(sh); D2 = np.stack([ndi.gaussian_filter(D[..., c], 1.6, mode='nearest') for c in range(3)], -1); P = P+(D2*.8 if i < it-2 else D)
    return P


def build_cape():
    global CAPE; P, n = cape_grid(); P = over(P); CAPE = (P, n); V, F, U = grid(P); F = face(V, F, (.3, 1, .2)); put('cape', V, F, U, (760, 760), mat='cape', w='cape')
    Q = P-n*1.6; V, F, U2 = grid(Q); put('cape_in', V, face(V, F, (-.3, -1, -.2)), U2, (760, 760), mat='cape', w='cape', share='cape')
    L = np.concatenate([P[0], P[1:, -1], P[-1, ::-1][1:], P[::-1, 0][1:]]); M = np.concatenate([Q[0], Q[1:, -1], Q[-1, ::-1][1:], Q[::-1, 0][1:]]); V, F, U = grid(np.stack([L, M], 1)); c = np.r_[L, M].mean(0); put('cape_e', V, face(V, F, (0, 0, 0)) if 0 else (F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-c)).sum() > 0 else F[:, ::-1]), U, (300, 8), mat='cape_h', w='cape')
    # 首元の巻き込み：縄の下へ折り返した布の厚み
    C = [tuple(p) for p in P[:, 0]+n[:, 0]*0]; r = 5.; V, F, U, L = tube(spline(C, 34)[0]-[0, 0, 1.5], r, 8); add('cape_n', V, F, U, (48, 200), 'midori', 'cape', share='midori', rep=L/90)


# ---------------------------------------------------------------- 脛当て
def over_plate(P, o):
    """紐の点を、赤い板の外側まで押し出す"""
    Q = np.concatenate([p['V'] for p in PARTS if p['name'] in ('sune', 'hiza', 'ura_s')])-A([84, 22, 0]); p = P-A([84, 22, 0]); qa, qr, pa, pr = np.arctan2(Q[:, 1], Q[:, 0]), np.hypot(Q[:, 0], Q[:, 1]), np.arctan2(p[:, 1], p[:, 0]), np.hypot(p[:, 0], p[:, 1]); r = pr.copy()
    for i in range(len(p)): m = (np.abs((qa-pa[i]+np.pi) % (2*np.pi)-np.pi) < .20) & (np.abs(Q[:, 2]-p[i, 2]) < 6); r[i] = max(pr[i], qr[m].max()+o if m.any() else 0)
    r = np.maximum(r, ndi.gaussian_filter1d(r, .8, mode='wrap' if len(r) > 4 else 'nearest')); return np.c_[p[:, :2]*(r/pr)[:, None], p[:, 2]]+A([84, 22, 0])


def build_shin():
    m = 22; zz = np.linspace(214, 70, 28); a = np.linspace(0, 2*np.pi, 27); R = np.stack([NS.shin(z, a, .7*np.sin(z*.55+np.sin(a)*.8)-.6) for z in zz], 1); R[-1] = R[0]; V, F, U = grid(R); put('kyahan', V, out(V, F), U, (300, 400), mat='dark', w='shin', mir=True)
    e = R[:, -1]; c = e[:-1].mean(0); V, F, U = grid(np.stack([e, e+(c-e)*.3+[0, 0, 5]], 1)); put('kyahan_e', V, face(V, F, (0, 0, -1)), U, (200, 14), mat='darkhem', w='shin', mir=True)
    # 赤い板：前から外と内へ、脚の半分あまりを包む。膝の丸い当ては別の板
    def plate(nm, z0, z1, wid, off, m, n=17, th=3.2, wh=(260, 420), a0=0.):
        zs = np.linspace(z0, z1, m); t = np.linspace(-1, 1, n); G = np.stack([NS.shin(min(z, 214), t*wid(q)+.12+a0, -1.5)+0 for z, q in zip(zs, np.linspace(0, 1, m))], 1); G[..., 2] = zs[None]; c = G.mean(0); d = nz((G-A([84, 22, 0]))*[1, 1, 0]); O = G+d*off(t[:, None], np.linspace(0, 1, m)[None])[..., None]; I_ = O-d*th
        ring = np.concatenate([O, I_[::-1], O[:1]], 0); V, F, U = grid(ring); u = np.repeat(np.r_[np.arange(n), np.arange(n)[::-1], 0]/(n-1), m); cc = V[F].mean(1)-((O+I_)/2).mean((0,)).repeat(1, 0)[F % m].mean(1)
        F = out(V, F) if 0 else (F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*nz(cc)).sum() > 0 else F[:, ::-1]); k = (np.arange(len(F)) % ((n*2)*(m-1)))//(m-1) >= n; put(nm, V, F, np.c_[u, U[:, 1]], wh, mat='shu', w='shin', mir=True)
        for j, s in ((0, 1), (m-1, -1)): V, F, U = grid(np.stack([O[:, j], I_[:, j]], 1)); put(nm+f'_c{j}', V, face(V, F, (0, 0, s)), U, (120, 8), mat='shu_h', w='shin', mir=True)
    rib = lambda t, q: 2.6+1.2*np.abs(np.cos(t*np.pi*2.5))**.6+2.4*np.exp(-((q-.02)/.05)**2)+2.8*np.exp(-((q-.98)/.045)**2)
    plate('sune', 190, 76, lambda q: 1.02-.08*q, rib, 18); plate('ura_s', 184, 128, lambda q: .92, lambda t, q: 2.4+4.*np.sqrt(np.clip(1-t*t*.9, 0, 1)), 9, 13, wh=(200, 180), a0=np.pi); plate('hiza', 217, 178, lambda q: .76*np.sqrt(np.clip(1-(max(0, .5-q)/.54)**2, .05, 1)), lambda t, q: 4.4+19*ss(217-39*np.clip(q, 0, 1), 174, 212)+5*np.sqrt(np.clip(1-t*t*.96, 0, 1))*np.sin(np.clip(q*.86+.12, 0, 1)*np.pi)**.7, 13, 15, wh=(240, 160))
    for z, sl in ((188, .8), (182.5, -.8), (100, 1.), (94.5, -1.)):
        t = np.linspace(0, 2*np.pi, 25); P = NS.shin(z, t, 0, sl*np.sin(t+z)); d = nz((P-A([84, 22, 0]))*[1, 1, 0]); fr = np.clip((np.cos(t-.12)+.12)*3, 0, 1); P = P+d*(1.4+2.6*fr)[:, None]; P = over_plate(P, 2.4); P[-1] = P[0]; V, F, U, L = tube(P, 1.9, 6, cap=False); add('himo_s', V, F, U, (24, 160), 'kawa', 'shin', mir=True, share='kawa', rep=L/60)
    for z, x in ((185, .9), (97, .9)):      # 前の結び
        p = over_plate(NS.shin(z, A([x*.35]), 4.), 3.5)[0]; V, F, U = lathe([(.1, 4.4), (3.8, 3.2), (4.6, 0), (3.8, -3.2), (.1, -4.4)], 8, p, (1, 0, .1)); add('kawa_k', V, F, U, (24, 24), 'kawa', 'shin', mir=True, share='kawa', rep=.3)
        for dx, l in ((-7, 13), (6, 16)): V, F, U, L = tube(spline([p, p+[dx*.6, -2.5, 1.], p+[dx, -2, -l*.5], p+[dx*.9, 0, -l]], 6)[0], 1.6, 5); add('kawa_t', V, F, U, (24, 60), 'kawa', 'shin', mir=True, share='kawa', rep=.4)


def build_feet():
    for p in KS.borrow(lambda N: N.build_feet): PARTS.append(p)


def build_head():
    """顔布の二本の紐は前だけ。こめかみから後ろは幅のある黒い布を結ぶ"""
    zc = lambda y: 861.+2*(y+88)/124; sm = lambda t, a, b: ss(np.abs(t-.5), a, b)
    q, t = KS.ringpath(1.2); w = 2.2+7.2*sm(t, .15, .30)-2.6*sm(t, .42, .5); k = (np.abs(t-.5) > .145); i0 = np.flatnonzero(~k); Z = np.linspace(-1, 1, 5); o = nz(q-A([0, -26.])); q2 = q+o*(4.2*sm(t, .17, .30))[:, None]
    P = np.stack([np.c_[q2+o*(1.3*(1-v*v)-.7*np.cos(v*5)), zc(q[:, 1])-2+v*w] for v in Z], 1)
    for a, b in ((0, i0[0]+1), (i0[-1], len(t))): V, F, U = grid(P[a:b]); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, :2]*(V[F].mean(1)[:, :2]-A([0, -26.]))).sum() > 0 else F[:, ::-1]; put('hachi', V, F, U, (300, 50), mat='hachi', w='head', share='hachi')
    q, t = KS.ringpath(1.4); C = np.c_[q, zc(q[:, 1])]; f = np.abs(t-.5) < .24
    for dz, r, mt in ((-6.8, 2.1, 'kuroh'), (0., 2.3, 'shiroh')): V, F, U, L = tube(C[f]+[0, 0, dz], r, 6); add('kao_h', V, F, U, (24, 160), mt, 'head', share=mt, rep=L/60)
    KY = float(KS.ringpath(7.)[0][0, 1]); KZ = float(zc(KY)); V, F, U = lathe([(.1, -11), (6, -9.5), (8.4, -4), (7.6, 0), (8.4, 4), (6, 9.5), (.1, 11)], 12, (0, KY+2, KZ-2), (.1, .1, 1)); put('hachi_k', V, F, U, (60, 50), mat='hachi', w='head')
    for i, (a, b) in enumerate((([(-1, 0, 1), (9, 6, -16), (18, 10, -36), (24, 10, -58)], [(5, 0, 2), (18, 6, -14), (33, 10, -34), (44, 10, -50)]), ([(-5, 0, 2), (-15, 6, -14), (-23, 10, -38), (-30, 10, -62)], [(1, 0, 1), (-5, 6, -18), (-9, 10, -42), (-12, 10, -72)]))):      # 結びの端。先は斜めに裁つ
        a, b = [[(x, KY+2+y, KZ-4+z) for x, y, z in c] for c in (a, b)]; band(f'hachi_t{i}', a, b, (60, 170), mat='hachi', n=12, w='hair', across=4, bulge=1.6); Pa, Pb = spline(a, 12)[0], spline(b, 12)[0]; V, F, U = grid(np.stack([Pa, Pb])+[0, -2.2, 0]); put(f'hachi_t{i}b', V, face(V, F, (0, -1, 0)), U, (30, 60), mat='hachi', w='hair')


MEN = {}      # 間引く前の獅子頭の面の向き
def shoulder():
    import shogatsu_mask as M
    from sculpt import normals
    for n, V, F, U, mat, dec in M.build():
        if mat in ('aka', 'kin', 'mimi', 'tsuno', 'me'): MEN.setdefault(mat, []).append(np.c_[V, normals(V, F.astype(np.int32))])
        W = M.place(V); c = A(M.place(A([[0., 0, 0], [1., 0, 0], [0, 1., 0], [0, 0, 1.]]))); hand = np.linalg.det(c[1:]-c[0]); F = F if hand > 0 else F[:, ::-1]
        wh = {'men': (1150, 1150), 'mimi': (300, 300), 'kin': (560, 560), 'tsuno': (110, 220), 'me': (120, 90), 'hachi': (48, 200), 'ha': (40, 64), 'shita': (80, 80), 'kuchi': (24, 160)}.get(n, (32, 32)); o = dict(smart=True, share=f'm_{n}{len(PARTS)}') if dec else dict(share='m_'+n); put('m_'+n, W, F, U, wh, mat='m_'+mat, tex='extra', w='men', **(dict(dec=dec) if dec else {}), **o)


def everything():
    PARTS.clear(); V, F, (n, m) = NS.hakama(); P = V.reshape(n, m, 3); P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); F = out(V, F); k = V[:, 2] > 330; V[k] = NS.push(V[k], 2.2); V[:, 0] = np.maximum(V[:, 0], 0); put('hakama', V, F, NS.arc(P), (1000, 760), w='hakama', mat='nishiki', mir=True)
    e = P[:, -1]; c = e[:-1].mean(0); V, F, U = grid(np.stack([e, e+(c-e)*.10-[0, 0, 1], e+(c-e)*.25+[0, 0, 5]], 1)); put('hakama_e', V, face(V, F, (0, 0, -1)), U, (300, 14), mat='darkhem', w='hakama', mir=True)
    NS.build_torso(); [p.update(mat='nishiki') for p in PARTS if p['name'].startswith('torso')]; build_sleeves(); [p.update(mat='nishiki') for p in PARTS if p['name'] in ('sleeve', 'sleeve_R')]
    NS.build_collar()
    
    for V in [q['V'] for q in PARTS if q['name'] in ('sleeve_R', 'sleeve_in_R')]: V[:, 0] += 13*ss(V[:, 2], 590, 625)*ss(-V[:, 2], -735, -700)*ss(-V[:, 0], 118, 150)      # 右の袖は、獅子頭の中へ入らないように細く
    for p in PARTS:
        if p['name'][:5] in ('eri_L', 'eri_R'): p['mat'] = 'kuro' if p['mat'] == 'cloth' else 'darkhem'
        if p['name'][:5] == 'uchi_': p['mat'] = 'shiro'
    build_neck(); build_obi(); build_shin(); build_feet(); KS.common()
    for p in PARTS:
        if p['name'] == 'skin': V = p['V']; m = (np.abs(V[:, 0]) > 78) & (V[:, 2] < 660); V[m, 1] += 15*ss(V[m, 2], 478, 520); p['F'] = p['F'][~((np.abs(V[p['F']][..., 0]).min(1) > 78) & (V[p['F']][..., 2].min(1) > 456) & (V[p['F']][..., 2].max(1) < 660))]      # 袖の中の腕は、黒い袖が形を持つ
    b = np.linspace(-2.02, 2.02, 27)+np.pi; zz = np.linspace(858, 752, 12); H = np.stack([np.stack([(47+3*ss(-zz, -800, -755))*np.sin(b_)*np.ones(12), -26-(54+8*ss(-zz, -800, -755))*np.cos(b_)*(1-.10*ss(-zz, -800, -755)), zz], 1) for b_ in b]); V, F, U = grid(H); c = A([0, -26, 0]); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-c)*[1, 1, 0]).sum() < 0 else F[:, ::-1]; add('ura_k', V, F, U, (128, 128), 'hair', 'loose', share='hair')      # 下ろした髪の内側。首のわきから向こうが透けないように
    x = np.linspace(-34, 34, 9); z = np.linspace(646, 716, 6); G = np.stack([np.stack([np.full(6, a), [fy(a, min(q, 742))+9+.12*abs(a) for q in z], z], 1) for a in x]); V, F, U = grid(G); put('mune', V, face(V, F, (0, -1, 0)), U, (60, 60), mat='hada', w='torso')
    neck_rope(); build_cape(); build_head(); KS.build_hair(); shoulder(); return PARTS
