"""開発者の着物。寸法は設定画（art/raw/kaihatsu_sheet.jpg）から。絵の 1px = K。x=本人の左, y=奥, z=上
src: 設定画の立ち姿での位置（袖だけは、腕を下ろした骨の姿と違うので別に持つ）"""
import numpy as np
from kyubi_shape import grid, out, spline, tube, nz
import nanashi_shape as NS, body_base as B
A = np.array; K = 1.31; CX, SX, BX, GY = 261., 678., 1084., 728.
X_ = lambda px: (px-CX)*K; Z_ = lambda py: (GY-py)*K
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
PARTS = []


def nod(V):
    """頭は胴の真上へ。絵の横顔では、頭の中心と胴の中心がそろっている（骨の土台の人は、頭が前へ出ている）"""
    V = A(V, float).copy(); V[:, 1] += 30*ss(V[:, 2], 690, 760); return V


def arm(V):
    """骨の姿の手を、設定画の腕の向きへ（下見用）"""
    V = A(V, float); g = np.where(V[:, :1] > 0, 1., -1.); W = V*np.c_[g, g*0+1, g*0+1]; s, a, b = A([104, 8, 704.]), A([148, 30, 440.]), A([198, -6, 466.]); u, v = nz(a-s), nz(b-s); c = np.cross(u, v); X = A([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]]); R = np.eye(3)+X+X@X/(1+u@v); return ((W-a)@R.T+b)*np.c_[g, g*0+1, g*0+1]


def put(name, V, F, U, mat='kon', w='torso', src=None, mir=False, wh=(300, 300), **o):
    V = A(V, float); src = V.copy() if src is None else A(src, float); PARTS.append(dict(name=name, V=V, F=A(F, int), UV=A(U, float), mat=mat, w=w, src=src, wh=wh, **o))
    if mir: PARTS.append(dict(name=name+'_R', V=V*[-1, 1, 1], F=A(F, int)[:, ::-1], UV=A(U, float), mat=mat, w=w, src=src*[-1, 1, 1], wh=wh, right=True, **o))


def tab(z, T): T = A(T, float); from scipy.interpolate import PchipInterpolator as P; return np.stack([P(T[:, 0], T[:, i])(np.clip(z, T[0, 0], T[-1, 0])) for i in range(1, T.shape[1])], -1)


# 高さ, 横の半幅, 前後の中心, 前後の半幅, 角ばり
TT = [(474, 93, 0, 82, 2.5), (488, 95, -1, 84, 2.5), (503, 101, -3, 89, 2.5), (525, 104, 1, 95, 2.4), (574, 104, 3, 91, 2.4), (638, 105, 11, 85, 2.4), (678, 107, 15, 70, 2.4), (694, 107, 17, 63, 2.4), (711, 100, 19, 55, 2.3), (724, 82, 19, 49, 2.2), (735, 60, 18.5, 43, 2.1), (744, 45, 18, 38, 2.05)]
TS = [(52, 107, -2, 76, 2.9), (59, 108, -2, 78, 2.9), (120, 107, -2, 78, 2.7), (200, 104, -1, 80, 2.7), (290, 105, 0, 83, 2.6), (360, 105, 2, 86, 2.6), (420, 101, 1, 84, 2.6), (446, 96, 0, 81, 2.6), (462, 93, 0, 80, 2.5)]


def ring(z, a, T):
    """a: 0=正面, 90°=本人の左"""
    w, c, d, e = np.moveaxis(tab(z, T), -1, 0); s, k = np.sin(a), np.cos(a); return np.stack([w*np.sign(s)*np.abs(s)**(2/e), c-d*np.sign(k)*np.abs(k)**(2/e), np.broadcast_to(z, s.shape)], -1)


def tsurf(x, z, sg=-1, T=TT):
    w, c, d, e = np.moveaxis(tab(A(z, float), T), -1, 0); q = np.clip(np.abs(A(x, float))/w, 0, .995); return c+sg*d*(1-q**e)**(1/e)


def folds(P, N, f): return P+N*f[..., None]


def build_torso():
    n, m = 97, 40; a = np.linspace(-np.pi, np.pi, n); z = np.r_[474, 480, np.linspace(488, 744, m-2)]; AA, ZZ = np.meshgrid(a, z, indexing='ij'); P = ring(ZZ, AA, TT); N = nz(P-np.stack([P[..., 0]*0, P[..., 1]*0+8, P[..., 2]], -1))
    b = np.exp(-((ZZ-500)/22)**2); f = 1.9*b*np.sin(AA*11+1.3*np.sin(AA*3))+1.6*ss(ZZ, 640, 500)*np.sin(AA*5+ZZ*.035+.8*np.sin(AA*2))+1.7*np.exp(-((np.abs(np.sin(AA))-.86)/.12)**2)*ss(ZZ, 540, 640)*np.sin(ZZ*.09+np.abs(AA)*6)
    # 本人の左身頃が上：襟先から帯まで、重なりの段
    xe = np.interp(ZZ, [488, 603], [-84, -44]); st = (np.cos(AA) > .1)*ss(ZZ, 625, 590)*(ss(P[..., 0], xe-1.5, xe+1.5))*3.2; P = folds(P, N, f+st); P[-1] = P[0]; V, F, U = grid(P); F = out(V, F)
    c = V[F].mean(1); hole = (c[:, 1] < 6) & (c[:, 2] > 662+np.abs(c[:, 0]+2)*1.4+22*ss(np.abs(c[:, 0]), 26, 44)); put('torso', V, F[~hole], U, wh=(980, 420))
    V2 = (P-N*2.4)[:, 4:]; V, F, U = grid(V2); F = out(V, F)[:, ::-1]; c = V[F].mean(1); hole = (c[:, 1] < 6) & (c[:, 2] > 662+np.abs(c[:, 0]+2)*1.4+22*ss(np.abs(c[:, 0]), 26, 44)); put('torso_in', V, F[~hole], U, mat='inner', wh=(60, 60))


def on(x, z, o): return [x, float(tsurf(x, z))-o, z]


def strip(name, a, b, mat, off_in=2.6, n=46, w='torso', **o):
    """二本の縁の間の、厚みのある布の帯。a, b は体の外側の表面の点"""
    a, b = spline(a, n)[0], spline(b, n)[0]; t = np.linspace(0, 1, 5); P = a[None]+(b-a)[None]*t[:, None, None]; T = np.gradient((a+b)/2, axis=0); N = nz(np.cross(T, b-a)); N = N*np.sign((N*((a+b)/2-[0, 12, 0])*[1, 1, .0]).sum(1).mean()); P = P+N[None]*(4*(t*(1-t)))[:, None, None]*1.2
    Q = P-N[None]*off_in; R = np.concatenate([P, Q[::-1], P[:1]]); V, F, U = grid(R); F = out(V, F, 1); fc = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); g = (F.max(1) < 5*n); s = (fc[g]*np.tile(N, (len(F), 1))[F[:, 0] % n][g] if 0 else fc[g]*N[F[g, 0] % n]).sum(); F = F if s > 0 else F[:, ::-1]
    c = len(V); caps = []
    for e, sg in ((0, 1), (n-1, -1)): r = np.arange(10)*n+e; q = np.stack([np.full(8, r[0]), r[1:9], r[2:10]], 1); caps.append(q if (np.cross(V[q[2, 1]]-V[q[2, 0]], V[q[2, 2]]-V[q[2, 0]]) @ T[e])*-sg > 0 else q[:, ::-1])
    put(name, V, np.r_[F, *caps], U, mat=mat, w=w, wh=(90, 380), **o)


def build_yoke():
    """首の付け根から肩口まで。襟の下に隠れる当て布（肩に肌が出ないように）"""
    a = np.linspace(-np.pi, np.pi, 65); z = A([738, 743, 747, 750, 752.]); g = A([1.01, 1., .90, .78, .66]); r = ring(np.full(65, 743.), a, TT); P = np.stack([np.c_[r[:, 0]*k, 16+(r[:, 1]-16)*k, np.full(65, q)] for q, k in zip(z, g)], 1); V, F, U = grid(P); F = out(V, F); c = V[F].mean(1); put('yoke', V, F[~((c[:, 1] < 2) & (np.abs(c[:, 0]) < 40))], U, mat='kon', wh=(200, 40))


def build_collar():
    """うなじは立ち、前で体に沿って重なる"""
    # 横の設定画の線：襟の上の縁はうなじから前へまっすぐ下り、首すじが見える
    oL = [(0, 54, 744), (36, 44, 745.5), (50, 16, 748), on(51, 727, 5), on(38, 700, 4.4), on(18, 662, 4), on(-1, 625, 3.6), on(-22, 588, 2.4)]; iL = [(0, 46, 771), (27, 36, 766.5), (37.5, 14, 758.5), (32, -8, 747), on(23, 720, 4.4), on(3, 687, 5), on(-22, 646, 4), on(-48, 604, 2.4)]
    oR = [(0, 54, 744), (36, 44, 745.5), (50, 16, 748), on(51, 727, 4.6), on(38, 700, 2.8), on(18, 662, 1.8), on(2, 632, 1.8)]; iR = [(0, 46, 771), (27, 36, 766.5), (37.5, 14, 758.5), (32, -8, 747), on(23, 720, 2.3), on(3, 687, 2.5), on(-14, 658, 2.5)]
    m = lambda L: [(-x, y, z) for x, y, z in L]; strip('eri_L', oL, iL, 'kon'); strip('eri_R', m(oR), m(iR), 'kon')
    # 下に着た濃い色の襟
    o2 = [(0, 44, 766), (26, 34.5, 761), (35.5, 13, 754), (30, -9, 742), on(26, 718, 1.8), on(6, 692, 1.7), on(-12, 668, 1.7)]; i2 = [(0, 43, 773), (24.5, 33.5, 768.5), (34.3, 12, 760.5), (28.5, -10, 749), on(18, 727, 2.), on(-3, 701, 2.), on(-22, 677, 2.)]
    strip('uchi_L', o2, i2, 'uchi', 1.8); strip('uchi_R', [(x, y+.8, z) for x, y, z in m(o2)], [(x, y+.8, z) for x, y, z in m(i2)], 'uchi', 1.8)


# ---------------------------------------------------------------- 袖。骨の姿の上下の線（R）と、設定画の上下の線（S）
RT = [(0, 45, 4, 742), (.15, 90, 6, 724), (.3, 112, 9, 700), (.5, 135, 15, 637), (.75, 163, 22, 550), (1, 190, 27, 468)]
RB = [(0, 70, 4, 640), (.15, 84, 8, 622), (.3, 94, 12, 600), (.5, 100, 28, 545), (.75, 106, 46, 455), (1, 114, 58, 372)]
ST = [(0, 45, 4, 742), (.15, 84, 6, 726), (.3, 112, 9, 698), (.5, 156, 12, 634), (.75, 200, 9, 556), (1, 236, 4, 490)]
SB = [(0, 70, 4, 640), (.15, 90, 8, 612), (.3, 95, 12, 580), (.5, 100, 20, 505), (.75, 112, 26, 425), (1, 143, 22, 376)]
def sleeve(s, th, T, Bt):
    t, b = tab(s, T), tab(s, Bt); g = ((1-np.cos(th))/2); C = t+(b-t)*g[..., None]; p = np.sin(th); w = np.interp(s, [0, .15, .3, .5, .75, 1], [36, 46, 53, 54, 50, 44]); wb = np.interp(s, [0, .15, .3, .5, .75, 1], [36, 50, 60, 62, 54, 44])
    C[..., 1] -= np.sign(p)*np.abs(p)**.75*np.where(p > 0, w, wb); return C


def build_sleeves():
    n, m = 49, 34; th = np.linspace(0, 2*np.pi, n); s = np.linspace(0, 1, m); TH, S = np.meshgrid(th, s, indexing='ij'); P, Q = sleeve(S, TH, RT, RB), sleeve(S, TH, ST, SB); N = nz(P-P[:-1].mean(0)[None]); k = np.clip(np.abs(np.sin(TH))*1.7, 0, 1)
    f = k*(2.2*np.sin(TH*3-S*8)*np.exp(-((S-.42)/.14)**2)+1.7*np.sin(TH*5+S*4)*ss(S, .5, 1)); P = folds(P, N, f); P[-1] = P[0]
    V, F, U = grid(P); F = out(V, F); put('sleeve', V, F, U, w='sleeve', src=Q.reshape(-1, 3), mir=True, wh=(620, 620))
    gi = 2.6+4.6*np.clip((.86-S)/.14, 0, 1)[..., None]; I = P-N*gi; QI = Q-nz(Q-Q[:-1].mean(0)[None])*gi; V, F, U = grid(I[:, 14:]); put('sleeve_in', V, out(V, F)[:, ::-1], U, mat='inner', w='sleeve', src=QI[:, 14:].reshape(-1, 3), mir=True, wh=(140, 140))
    E = np.stack([P[:, -1], (P[:, -1]+I[:, -1])/2+nz(P[:, -1]-P[:, -2])*1.3, I[:, -1]], 1); V, F, U = grid(E); d = nz(P[:, -1]-P[:, -2]).mean(0); q = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]).sum(0) @ d; put('sleeve_rim', V, F if q > 0 else F[:, ::-1], U, mat='hem', w='sleeve', src=np.stack([Q[:, -1], (Q[:, -1]+QI[:, -1])/2+nz(Q[:, -1]-Q[:, -2])*1.3, QI[:, -1]], 1).reshape(-1, 3), mir=True, wh=(200, 8))


def build_skirt():
    n, m = 97, 44; a = np.linspace(-np.pi, np.pi, n); z = np.linspace(462, 54, m); AA, ZZ = np.meshgrid(a, z, indexing='ij'); P = ring(ZZ, AA, TS); N = nz(P*[1, 1, 0]); lo = ss(ZZ, 430, 120); fr = np.cos(AA) > 0
    f = 1.4*lo*np.sin(AA*6+.6*np.sin(ZZ*.01))+1.6*np.exp(-((ZZ-440)/26)**2)*np.sin(AA*9)+(~fr)*2.*np.exp(-((ZZ-300)/80)**2)*np.sin(ZZ*.045+np.abs(np.sin(AA))*4)
    xe = -74-6*ss(ZZ, 460, 60); st = (np.cos(AA) > .25)*ss(P[..., 0], xe-1.6, xe+1.6)*3.6-(np.cos(AA) > .2)*1.1*np.exp(-((P[..., 0]+9)/2.2)**2)-(~fr)*1.*np.exp(-(P[..., 0]/2.2)**2); P = folds(P, N, f+st); P[-1] = P[0]
    V, F, U = grid(P); F = out(V, F); put('skirt', V, F, U, w='skirt', wh=(980, 640)); I = P-N*2.8; V, F, U = grid(I[:, 8:]); put('skirt_in', V, out(V, F)[:, ::-1], U, mat='inner', w='skirt', wh=(100, 100)); V, F, U = grid(np.stack([P[:, -1], I[:, -1]], 1)); q = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2].sum(); put('skirt_rim', V, F if q < 0 else F[:, ::-1], U, mat='hem', w='skirt', wh=(300, 8))


def build_obi():
    n = 97; a = np.linspace(-np.pi, np.pi, n); z = A([433, 435, 437.5, 447, 455, 464, 472, 481, 488.5, 491, 493.]); AA, ZZ = np.meshgrid(a, z, indexing='ij'); g = A([-3.5, 3.4, 5.2, 5.6, 4.8, 6, 5.2, 5.8, 5.6, 4.2, -4]); P = ring(np.clip(ZZ, 440, 480), AA, [(440, 95, 0, 83, 2.6), (480, 95, 0, 84, 2.6)]); P[..., 2] = ZZ+1.2*np.sin(AA*2+.4)*(np.abs(ZZ-463) < 24); N = nz(P*[1, 1, 0]); P = folds(P, N, g[None]+.6*np.sin(AA*7+ZZ*.2)*(np.abs(ZZ-463) < 22)); P[-1] = P[0]; V, F, U = grid(P); put('obi', V, out(V, F), U, mat='obi', w='hips', wh=(900, 100))
    # 後ろの小さな結び：左右の羽根と、中の結び目
    y0 = float(tsurf(0, 470, 1))+6
    def pad(name, C, w, t, tw=0.):      # 芯の線に沿う、平たくふくらんだ布
        C, _ = spline(C, 12); T = nz(np.gradient(C, axis=0)); S_ = nz(np.cross(T, [0, 1., 0])); N = np.cross(S_, T); q = np.linspace(0, 2*np.pi, 17); w = np.interp(np.linspace(0, 1, 12), np.linspace(0, 1, len(w)), w); R = np.stack([C+S_*(w*np.sign(np.cos(p))*np.abs(np.cos(p))**.6)[:, None]+N*(t*np.sign(np.sin(p))*np.abs(np.sin(p))**.8) for p in q]); R[-1] = R[0]; V, F, U = grid(R); F = out(V, F); c = len(V); V = np.r_[V, C[[0, -1]]]; U = np.r_[U, [[.5, 0], [.5, 1]]]
        for e, o in ((0, 0), (11, 1)): i = np.arange(16); k = np.stack([np.full(16, c+o), i*12+e, (i+1)*12+e], 1); d = np.cross(V[k[:, 1]]-V[k[:, 0]], V[k[:, 2]]-V[k[:, 0]]).sum(0) @ T[e]*(1 if o else -1); F = np.r_[F, k if d > 0 else k[:, ::-1]]
        put(name, V, F, U, mat='obi', w='hips', wh=(140, 120))
    pad('musubi_a', [(3, y0+4, 482), (28, y0+8, 485), (56, y0+3, 487)], [10, 18, 19], 5); pad('musubi_b', [(-3, y0+4, 484), (-28, y0+8, 491), (-57, y0+3, 498)], [10, 17, 18], 5); pad('musubi_c', [(-8, y0+9, 503), (-4, y0+13, 486), (6, y0+12, 466), (12, y0+6, 450)], [20, 25, 19, 5], 5.5)
    pad('tare', [on(-88+22, 432, 3), on(-66, 416, 6), on(-68, 394, 7)] if 0 else [(X_(195), float(tsurf(X_(195), 440, -1, TS))-5, 440), (X_(194), float(tsurf(X_(194), 418, -1, TS))-7, 418), (X_(193), float(tsurf(X_(193), 394, -1, TS))-7, 393)], [9, 10, 11], 2.2); PARTS[-1]['mat'] = 'kon'


def build_feet():
    """紺の足袋（主人公の足の形）に、木の下駄"""
    q = list(NS.PARTS); NS.PARTS.clear(); NS.build_feet(); R = list(NS.PARTS); NS.PARTS[:] = q; up = lambda V: np.c_[V[:, :2], np.interp(V[:, 2], [0, 8.6, 60, 104, 400], [23, 31.2, 67, 104, 400])]
    for p in R:
        n = p['name'].replace('_R', '')
        if n in ('tabi',): V = up(p['V']); PARTS.append(dict(name=p['name'], V=V, F=p['F'], UV=p['UV'], mat='tabi', w='foot', src=V, wh=(200, 200), right=p.get('right', False)))
        if n in ('hanao',): V = up(p['V']); PARTS.append(dict(name=p['name'], V=V, F=p['F'], UV=p['UV'], mat='hanao', w='foot', src=V, wh=(60, 120), right=p.get('right', False)))
    O, D, T = [A(NS.FO, float), A(NS.FD, float), A(NS.FT, float)]; O = O*[1, 1, 0]
    a = np.linspace(0, 2*np.pi, 41); L0, L1, W0, W1 = -8., 147., 30., 35.; e = 3.4; l = (L0+L1)/2+(L1-L0)/2*np.sign(np.cos(a))*np.abs(np.cos(a))**(2/e); w = np.interp(l, [L0, L1], [W0, W1])*np.sign(np.sin(a))*np.abs(np.sin(a))**(2/e)
    E = [(0, 20), (.96, 19.5), (1, 21), (1, 30), (.97, 31.4), (0, 31.6)]; c = O+D*(L0+L1)/2; P = np.stack([np.stack([O+D*(l[i]*k+(L0+L1)/2*(1-k))+T*w[i]*k+[0, 0, z] for k, z in E]) for i in range(41)]); V, F, U = grid(P); put('geta', V, out(V, F), np.stack([(P[..., 0]*D[0]+P[..., 1]*D[1]).ravel()/130 % 1, (P[..., 0]*T[0]+P[..., 1]*T[1]).ravel()/70 % 1], 1), mat='ki', w='foot', mir=True, wh=(260, 140))
    for i, (u0, u1) in enumerate(((20, 44), (90, 114))):
        q = [(u0, -28, 21), (u1, -28, 21), (u1, 28, 21), (u0, 28, 21), (u0+2, -31, 0), (u1-1, -31, 0), (u1-1, 31, 0), (u0+2, 31, 0)]; C = A([O+D*x+T*y+[0, 0, z] for x, y, z in q]); f = [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]; V = np.concatenate([C[list(g)] for g in f]); F = np.concatenate([[[4*j, 4*j+1, 4*j+2], [4*j, 4*j+2, 4*j+3]] for j in range(5)]); m = V[F].mean(1)-C.mean(0); nn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); F[(m*nn).sum(1) < 0] = F[(m*nn).sum(1) < 0][:, ::-1]; put(f'ha{i}', V, F, np.tile([[0, 0], [1, 0], [1, .5], [0, .5]], (5, 1)), mat='ki', w='foot', mir=True, wh=(120, 90))


def everything():
    PARTS.clear(); build_torso(); build_yoke(); build_collar(); build_sleeves(); build_skirt(); build_obi(); n = len(PARTS); build_feet()
    for p in PARTS[n:]: d = [9. if p.get('right') else -9., 0, 0]; p['V'] = p['V']+d; p['src'] = p['src']+d      # 足は絵の幅に寄せる
    return PARTS


if __name__ == '__main__':
    for p in everything(): print(p['name'], len(p['F']), p['V'].min(0).round().tolist(), p['V'].max(0).round().tolist())
