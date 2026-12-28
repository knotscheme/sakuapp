"""着せ替え「裏衣」（六章を終えた人へ）。体と髪と顔布はナナシの素体、着る物は設定画（uragoromo_sheet / _upper / _parts）の寸法で作る。
x=本人の左, y=奥, z=上。正面の絵の (px, py) は ((px-296)*K, (718-py)*K)"""
import os
from scipy import ndimage as ndi
import numpy as np
import kyubi_shape as KS, nanashi_shape as NS
from kyubi_shape import A, nz, ss, grid, out, spline, tube, lathe, put, band, PARTS
from sculpt import pchip
KS.SPREAD = 0.; K = 1.355; CX, GY, BX = 296., 718., 1063.
P_ = lambda px, py: ((px-CX)*K, (GY-py)*K)
def add(name, V, F, U, wh, mat, w, tex='extra', **o): put(name, V, F, U, wh, mat=mat, tex=tex, w=w, **o)
def face(V, F, ax): n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]) @ A(ax, float); return F if n.sum() > 0 else F[:, ::-1]
def outc(V, F, C):
    """C: 点ごとの中心。そこから外を向く"""
    m = V[F].mean(1)-C[F].mean(1); return F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*m).sum() > 0 else F[:, ::-1]
def saw(t, seed, n, a, b=.35):
    """裂けた縁：とがった先と浅い切れ込みが不ぞろいに並ぶ。t: 0〜1"""
    h = np.random.default_rng(seed); x = np.linspace(0, 1, n)+np.r_[0, h.uniform(-.3, .3, n-2)/n, 0]; y = np.where(np.arange(n) % 2 == 0, 1., 0.)*h.uniform(.35, 1, n)-h.uniform(0, b, n); return a*np.interp(t, x, y)


# ---------------------------------------------------------------- 羽織の胴
def haori(x, z, sg, o=6.2):
    """羽織の表面。下の着物より o だけ外"""
    x, z = np.asarray(x, float), np.asarray(z, float); w = NS.v_(NS.TW, z)+o; d = NS.v_(NS.TF if sg < 0 else NS.TB, z)+o; y = d*np.clip(1-(np.abs(x)/w).clip(0, 1)**2.5, 0, 1)**(1/2.1); r = NS.ridge(x)+2.5; s = np.clip((r-z)/34, 0, 1); k = np.sqrt(np.clip(1-(1-s)**2, 0, 1)); y = sg*y*k+4*(1-k)
    return y+sg*(NS.fan(x, z, sg)+1.3*NS.cloth_fold(x, z, sg))*np.clip((r-z)/20, 0, 1)
XE = [(520, 72), (536, 76), (555, 77), (600, 73), (634, 68), (680, 58), (720, 49), (745, 45), (770, 44)]      # 前の合わせの縁
xe = lambda z: np.interp(z, *zip(*XE))
def build_haori():
    n, m = 49, 34; P = np.zeros((n, m, 3))
    for i, a in enumerate(np.linspace(-1, 1, n)):
        xt = a*99; zt = NS.ridge(xt)+2.5; z = 520+(zt-520)*np.linspace(0, 1, m); x = a*(NS.v_(NS.TW, z)+6.2); z = np.minimum(z, NS.ridge(x)+2.5); P[i] = np.stack([x, haori(x, z, 1), z], 1)
    P = NS.push2(P, 6.); V, F, U = grid(P, flip=True); put('torso_h_back', V, F, NS.arc(P), (560, 640), mat='kuro', w='torso')
    n = 17; P = np.zeros((n, m, 3))
    for i, a in enumerate(np.linspace(0, 1, n)):
        z = np.linspace(520, 772, m)
        for _ in range(3): x = xe(z)+(NS.v_(NS.TW, z)+6.2-xe(z))*a; z = 520+(NS.ridge(x[-1])+2.5-520)*np.linspace(0, 1, m); z = np.minimum(z, NS.ridge(x)+2.5)
        P[i] = np.stack([x, haori(x, z, -1), z], 1)
    P = NS.push2(P, 6.); V, F, U = grid(P); put('torso_h', V, face(V, F, (0, -1, 0)), NS.arc(P), (240, 640), mat='kuro', w='torso', mir=True)
    # 襟の縁：首の後ろから帯まで続く黒い帯
    f = lambda x, z, o: [x, float(haori(x, z, -1))-o, z]; zs = (728, 700, 668, 634, 600, 560, 524)
    a = [(0, 43, 750), (30, 36, 755), (52, 8, 756), (60, -18, 750)]+[f(xe(z)+19-5*(z < 640), z, 1.) for z in zs]; b = [(0, 24, 784), (22, 18, 785), (39, -6, 782), (45, -30, 768)]+[f(xe(z)-3, z, 2.) for z in zs]
    for sg in (1, -1): q, r = A(a)*[sg, 1, 1], A(b)*[sg, 1, 1]; band('heri_'+('L' if sg > 0 else 'R'), *((q, r) if sg > 0 else (r, q)), (70, 640), mat='kuro', n=48, across=4)
    for p in [p for p in PARTS if p['name'] in ('heri_L', 'heri_R')]:
        from sculpt import normals
        N = normals(p['V'], p['F'].astype(np.int32)); put(p['name']+'_u', p['V']-N*1.2, p['F'][:, ::-1], p['UV'], (40, 100), mat='darkhem', w='torso')


# ---------------------------------------------------------------- 袖：左は前腕まで、右は肘の上で裂けて生成りの裏が出る
SLV = dict(L=([(0, 60, 4, 751), (.2, 100, 6, 741), (.45, 134, 10, 700), (.7, 168, 18, 630), (1., 203, 26, 540)], [(0, 80, 6, 642), (.2, 89, 8, 630), (.45, 95, 14, 600), (.7, 99, 24, 556), (1., 104, 34, 508)], [30, 43, 47, 45, 50], [33, 46, 48, 44, 44]),
           R=([(0, 60, 4, 751), (.3, 102, 6, 742), (.55, 128, 9, 712), (.8, 149, 13, 664), (1., 166, 17, 622)], [(0, 80, 6, 642), (.3, 89, 8, 632), (.55, 93, 10, 616), (.8, 95, 13, 602), (1., 95, 17, 592)], [30, 43, 47, 49, 50], [33, 46, 50, 50, 49]),
           N=([(0, 60, 4, 747), (.3, 100, 6, 737), (.55, 138, 11, 672), (.8, 170, 17, 604), (1., 193, 22, 566)], [(0, 82, 6, 646), (.3, 90, 8, 634), (.55, 95, 14, 604), (.8, 96, 18, 584), (1., 95, 22, 562)], [26, 38, 44, 46, 47], [29, 41, 46, 47, 45]))
def sleeve(k, s, th, grow=0.):
    T_, B_, f, b = SLV[k]; q = [t[0] for t in T_]; cv = lambda L: np.stack([pchip(A(q), A(L)[:, i])(np.clip(s, 0, 1))+np.clip(A(s)-1, 0, 1)*(L[-1][i]-L[-2][i])/(q[-1]-q[-2]) for i in (1, 2, 3)], -1); T, B = cv(T_), cv(B_); w, wb = np.interp(s, q, f), np.interp(s, q, b); g = (1-np.cos(th))/2; C = T+(B-T)*g[..., None]; p = np.sin(th); C[..., 1] -= np.sign(p)*np.abs(p)**.8*np.where(p > 0, w, wb)
    if grow: C = C+((T+B)/2-C)*grow
    return C
def ragged(name, k, sg, s0, tear, mat, wmat, seed, n=57, m=32, off=0., grow=0.):
    th = np.linspace(0, 2*np.pi, n); t = np.linspace(0, 1, m); TH, S = np.meshgrid(th, s0+(1-s0)*t, indexing='ij'); e = tear(th/(2*np.pi)); e[-1] = e[0]; S = S+e[:, None]*ss(t, .55, 1.)[None]; P = sleeve(k, S, TH, grow); N = nz(P-P[:-1].mean(0)[None])
    f = (1.8*np.sin(TH*4+S*5+.6)*ss(S, .2, .5)+2.8*np.sin(TH*3-S*9)*np.exp(-((S-.45)/.13)**2)+1.9*np.sin(TH*7+S*3)*ss(S, .5, 1.))*np.clip(np.abs(np.sin(TH))*1.8+.25, 0, 1); P = P+N*(f+off)[..., None]; j = max(3, int(m*.6))
    if s0 == 0: P[:, :j] = NS.push2(P[:, :j], 4.)
    P[-1] = P[0]; V, F, U = grid(P); F = out(V, F); M_ = [sg, 1, 1]; fl = lambda F: F if sg > 0 else F[:, ::-1]; put(name, V*M_, fl(F), NS.arc(P), (620, 600) if s0 == 0 else (420, 260), mat=mat, w='sleeve'); j = m//3 if s0 == 0 else 0; Q = P-N*2.4
    V, F, U = grid(Q[:, j:]); put(name+'_in', V*M_, fl(out(V, F)[:, ::-1]), U, (240, 200), mat=wmat, w='sleeve'); R = np.stack([P[:, -1], Q[:, -1]], 1); V, F, U = grid(R); put(name+'_rim', V*M_, fl(face(V, F, (0, 0, -1))), U, (300, 8), mat=wmat if mat != 'kinari' else 'kinari_h', w='sleeve')
def build_sleeves():
    ragged('sleeve', 'L', 1, 0., lambda t: saw(t, 4, 29, .11, .5)-.03+.05*np.cos(t*2*np.pi), 'kuro', 'kurou', 4)
    ragged('sleeve_R', 'R', -1, 0., lambda t: saw(t, 7, 27, .08, .5)-.02, 'kuro', 'kurou', 7); ragged('rag_R', 'N', -1, .6, lambda t: saw(t, 12, 25, .20, .6)-.05+.07*np.cos(t*2*np.pi), 'kinari', 'kinari_u', 12, m=16)


# ---------------------------------------------------------------- 腰から下の裂け布
def tear(t, seed, a=1.):
    """太い切れ込みが二つ三つと、細かなほつれ"""
    h = np.random.default_rng(seed+50); k = h.integers(4, 6); x = np.r_[0, np.sort(h.uniform(.12, .88, k)), 1]; y = np.where((np.arange(k+2)+seed) % 2 == 0, h.uniform(.02, .07, k+2), -h.uniform(.02, .075, k+2)); return a*(np.interp(t, x, y)+h.uniform(-.05, .05)*(t-.5)*2+h.uniform(-.008, .008, len(t)))
WZ, HZ = 494., 140.
def ring_at(a, v):
    """腰の線から裾へ広がる面。a: 前から左回りの角（rad）, v: 0=腰, 1=裾"""
    c, s = np.cos(a), np.sin(a); e = 2.25; q = (np.abs(c)**e+np.abs(s)**e)**(-1/e); k = .86*v+.14*v*v; kf = v**.9; rx = 90+113*k; ry = np.where(c > 0, 80+58*kf, 58+96*kf); return np.stack([rx*s*q, -4-ry*c*q, WZ+(HZ-WZ)*v], -1)
#   腰での角の幅, 裾での角の幅, 裂け目の始まり, 裾の長さの差
STR = {'A': ((31, 63), (39, 53), .26, -4), 'B': ((62, 100), (77, 97), .34, 14), 'C': ((99, 140), (117, 139), .36, 2), 'D': ((139, 180), (143, 172), .34, -4)}
SPN = {}
def strip_grid(k, sg, n=13, m=26):
    (a0, a1), (b0, b1), v0, dl = STR[k]; seed = ord(k)+(9 if sg < 0 else 0); t = np.linspace(0, 1, n); v = np.linspace(0, 1, m); g = ss(v, v0-.12, 1.)**.8; lo, hi = np.interp(g, [0, 1], [a0, b0]), np.interp(g, [0, 1], [a1, b1]); L = 1+(dl/354 if sg > 0 else dl*.6/354)+tear(t, seed)
    P = np.zeros((n, m, 3))
    for i in range(n): vv = v*np.interp(v, [0, .72, 1], [1, 1, L[i]]); P[i] = ring_at(np.radians(lo+(hi-lo)*t[i]), vv)
    d = nz(P*[1, 1, 0]+[0, 4, 0]); u = t[:, None]; f = (5.5*(u-.5)*ss(v, .10, .5)[None]+4.5*np.sin(u*np.pi)*ss(v, .3, 1.)[None]+1.8*np.sin(u*9.4+seed+v*2.)*ss(v, .08, .5)[None]+2*np.sin(v*6+seed)*ss(v, .3, 1.)[None]+(k == 'B')*9*u*ss(v, .4, 1.)[None]*0+(k in 'AB')*(10*(u if k == 'B' else 1-u)-3)*ss(v, .35, 1.)[None]); P = P+d*f[..., None]; return P*[sg, 1, 1], d*[sg, 1, 1]
def build_skirt():
    for k in 'ABCD':
        for sg, q in ((1, 'L'), (-1, 'R')):
            P, d = strip_grid(k, sg); w = f'suso{k}{q}'; SPN[k+q] = (P, d); V, F, U = grid(P); D = d.reshape(-1, 3); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*D[F].mean(1)).sum() > 0 else F[:, ::-1]
            put(w, V, F, U, (250, 620), mat='suso', w=w); Q = P-d*2.; V, F2, U = grid(Q); put(w+'_in', V, F[:, ::-1], U, (180, 420), mat='shoji', w=w, tex='extra'); n, m = P.shape[:2]
            L = np.concatenate([P[0], P[1:, -1], P[-1, ::-1][1:]]); M = np.concatenate([Q[0], Q[1:, -1], Q[-1, ::-1][1:]]); V, F, U = grid(np.stack([L, M], 1)); c = P.mean((0, 1)); put(w+'_e', V, outc(V, F, np.tile(c, (len(V), 1))), U, (300, 8), mat='suso_h', w=w)
    # 前の長い生成りの垂れ。左へ流れて裾が裂ける
    n, m = 19, 30; t = np.linspace(0, 1, n); v = np.linspace(0, 1, m); z0, z1 = 494., 232.; P = np.zeros((n, m, 3)); L = 1+tear(t, 3, 1.1)-.02+.05*(t-.5)
    for i in range(n):
        vv = v*np.interp(v, [0, .72, 1], [1, 1, L[i]]); z = z0+(z1-z0)*vv; x = (np.interp(z, [232, 380, 494], [-8, -36, -47]))*(1-t[i])+np.interp(z, [232, 380, 494], [124, 92, 58])*t[i]+3*np.sin(z*.035+t[i]*3)*vv; fz = np.interp(z, [203, 265, 300, 400, 494], [66, 78, 80, 78, 72]); y = -6-fz*np.clip(1-(np.abs(x)/150)**2.6, 0, 1)**(1/2.2)-3.5-9*ss(vv, .25, 1.); yr = ring_at(np.pi, 0)[1]*0-4-(80+58*np.clip((WZ-z)/(WZ-HZ), 0, 1)**.9)*np.clip(1-(np.abs(x)/(90+113*np.clip((WZ-z)/(WZ-HZ), 0, 1)))**2.25, 0, 1)**(1/2.25)-7; y = np.where(x > 30, np.minimum(y, yr*ss(x, 30, 55)+y*(1-ss(x, 30, 55))), y); y -= 3.2*np.sin(t[i]*13+vv*3)*ss(vv, .05, .6)+1.5*np.sin(t[i]*27)*ss(vv, .1, .4); P[i] = np.stack([x, y, z], 1)
    SPN['mae'] = (P, np.tile([0, -1., 0], (n, m, 1))); V, F, U = grid(P); F = face(V, F, (0, -1, 0)); put('mae', V, F, U, (420, 700), mat='kinari', w='mae'); Q = P+[0, 2., 0]; V, _, U = grid(Q); put('mae_in', V, F[:, ::-1], U, (120, 200), mat='kinari_u', w='mae')
    L = np.concatenate([P[0], P[1:, -1], P[-1, ::-1][1:]]); M = np.concatenate([Q[0], Q[1:, -1], Q[-1, ::-1][1:]]); V, F, U = grid(np.stack([L, M], 1)); put('mae_e', V, outc(V, F, np.tile(P.mean((0, 1)), (len(V), 1))), U, (300, 8), mat='kinari_h', w='mae')


# ---------------------------------------------------------------- 帯と臙脂の組紐、鈴
def oat(a, r, z=0):
    c, s = np.cos(a), np.sin(a); q = (abs(c)**2.3+abs(s)**2.3)**(-1/2.3); return [s*q*(91+r), -(79+r)*c*q if c > 0 else -(58+r)*c*q, z]
def kumi(name, P, r, w, closed=False, step=5.4, **o):
    """二つ編みの太い紐"""
    n = max(6, int(spline(P, 60)[1]/step)); C, L = spline(P, n); V, F, U, _ = tube(C, r, 11, 3, .155*6/r, .34, cap=not closed); put(name, V, F, U, (64, 256), mat='kumi', tex='extra', w=w, share='kumi', rep=L/(r*8), **o); return C
def fusa(c, up, w, k=1.): V, F, U = lathe(A([(.1, 5), (6.4, 4), (7.4, 0), (6.4, -4), (5.6, -6), (8, -13), (10.4, -25), (11.2, -36), (9., -37), (.1, -31)])*k, 18, c, up, .07, 9); add('fusa', V, F, U, (128, 160), 'fusa', w, share='fusa')
def build_obi():
    n, m = 65, 15; t = np.linspace(0, 2*np.pi, n); z = np.linspace(485, 539, m); TT, Z = np.meshgrid(t, z, indexing='ij'); v = (Z-485)/54; r = 2.6*np.abs(np.sin(v*np.pi*4+.4*np.sin(2*TT)+.6*np.sin(TT+1)))**.6*np.clip(np.minimum(v, 1-v)*9, 0, 1)+.8*np.sin(3*TT+v*6)
    c, s = np.cos(TT), np.sin(TT); q = (np.abs(c)**2.3+np.abs(s)**2.3)**(-1/2.3); P = np.stack([s*q*(91+r), np.where(c > 0, -(79+r)*c*q, -(58+r)*c*q), Z], -1); V, F, U = grid(P); put('obi', V, out(V, F), U, (900, 150), mat='kuro', w='hips')
    for j in (0, m-1): R = np.stack([P[:, j], P[:, j]*[.93, .93, 1], P[:, j]*[.78, .78, 1]+[0, 0, 4 if j == 0 else -4]], 1); V, F, U = grid(R); put(f'obi_e{j}', V, face(V, F, (0, 0, 1 if j else -1)), U, (300, 14), mat='darkhem', w='hips')
    a0 = .42; a = np.linspace(a0, a0+2*np.pi, 30)      # 三筋。左前の結び目へ集まり、後ろの結び目でも交わる
    hb = lambda x: np.exp(-((x-np.pi)/.32)**2); hf = lambda x: np.exp(-((np.minimum(x-a0, a0+2*np.pi-x))/.26)**2)
    for zf in (lambda x: 531-6*np.sin((x-a0)/2)-9*hf(x)-5*hb(x), lambda x: 513+9*np.cos((x-a0)*1.5+.4)-6*hf(x), lambda x: 501+5*np.sin((x-a0)/2)+8*hf(x)+10*hb(x)): kumi('kumi', [oat(x, 6.8, float(zf(x))) for x in a], 4.9, 'hips')
    kumi('kumi', [oat(3.3, 8, 512), oat(3.55, 8, 500), oat(3.95, 8.5, 488), oat(4.35, 8, 482), oat(4.62, 7.5, 488), oat(4.8, 7, 500)], 4.6, 'hips')      # 後ろの左へ垂れる一筋
    for x0, y0, d in ((39, float(oat(a0, 0)[1])-6, -1), (0, 65, 1)):      # 結び目
        for P in ([(-17, 0, 6), (-6, 7, 11), (7, 9, 4), (12, 7, -7), (2, 3, -12)], [(17, 0, 5), (8, 6, -6), (-5, 8, -10), (-13, 7, -1), (-6, 2, 10)], [(-14, 1, -8), (-2, 10, -1), (13, 3, 9)]): kumi('kmusubi', [(x0+x*(1 if d < 0 else 1.5), y0+d*y, 511+z) for x, y, z in P], 5., 'hips', step=4.6)
    fr = lambda x, z, o: (x, -6-float(np.interp(z, [332, 400, 494], [84, 82, 78]))*(1-(abs(x)/150)**2.6)**(1/2.2)-o, z)
    kumi('wa', [fr(37, 506, 12), fr(28, 484, 12), fr(24, 456, 12), fr(27, 437, 12), fr(36, 430, 12), fr(45, 438, 12), fr(48, 460, 12), fr(44, 484, 13), fr(40, 503, 14)], 4.4, 'wa', step=4.8)
    C = kumi('sage', [fr(42, 508, 14), fr(53, 492, 14), fr(57, 465, 14), fr(58, 425, 15), fr(61, 390, 17), fr(63, 368, 18)], 4.6, 'sage', step=5.2); fusa(C[-1], C[-3]-C[-1], 'sage')
    # 真鍮の大きな鈴
    r = 22.; x, z = 93., 457.; y = float(ring_at(np.radians(52), .11)[1])-r-3; a = np.linspace(-np.pi/2+.02, np.pi/2-.02, 19); q = [(np.cos(t)*r*(1.08 if abs(t) < .13 else 1), np.sin(t)*r) for t in a]; q[-1] = (.1, r); V, F, U = lathe(q, 30, (x, y, z), (.05, -.10, 1)); add('suzu', V, F, U, (640, 320), 'bell', 'suzu', share='bell')
    t = np.linspace(0, 2*np.pi, 15); V, F, U, L = tube(np.stack([x+5.5*np.sin(t), np.full(15, y), z+r+4-5.5*np.cos(t)], 1), 1.7, 6, cap=False); add('suzu_l', V, F, U, (32, 64), 'gold2', 'suzu', share='gold2'); kumi('himo_s2', [oat(1.0, 7, 503), oat(1.0, 13, 498), (x-1, y+8, 492), (x, y-1, z+r+8), (x+1, y+3, z+r+6), (x+1, y+13, 490)], 2.4, 'suzu', step=3.4)


# ---------------------------------------------------------------- 左肩：壊れた障子の板を五段に重ねた肩当て
def guard():
    c0, c1 = A([138, 4, 752.]), A([189, 8, 634.]); ax = nz(c1-c0); n_ = A([-ax[2], 0, ax[0]]); LN = np.linalg.norm(c1-c0); RY, RD, PH = 66., 74., np.radians(70)
    def pt(s, t, o): ph = A(t)*PH; o = A(o, float); return c0+ax*(A(s)[..., None])+n_*((-RD*(1-np.cos(ph))+o*np.cos(ph))[..., None])+A([0, 1., 0])*(((RY+o)*np.sin(ph))[..., None])
    def slab(nm, s0, s1, t0, t1, o0, o1, th, mat, nt=3, wh=(40, 40), jag0=0., jag1=0., share=None, tilt=0.):
        """板：s0〜s1（上から下）, t0〜t1（前→後ろ）, o0〜o1（上と下の浮き）"""
        t = np.linspace(t0, t1, nt); S = np.stack([np.full(nt, s0)-jag0, np.full(nt, s1)+jag1], 1).astype(float); T = np.stack([t, t+tilt], 1); O = np.stack([np.full(nt, o0), np.full(nt, o1)], 1).astype(float); a, b = pt(S, T, O), pt(S, T, O-th); q = nt*2; V = np.r_[a.reshape(-1, 3), b.reshape(-1, 3)]; F = []; U = np.r_[np.c_[np.repeat(np.linspace(0, 1, nt), 2), np.tile([0, 1.], nt)]]; U = np.r_[U, U]
        for i in range(nt-1): e, f, g, h = i*2, i*2+1, i*2+3, i*2+2; F += [[e, f, g], [e, g, h], [q+e, q+g, q+f], [q+e, q+h, q+g], [e, h, q+h], [e, q+h, q+e], [f, q+f, q+g], [f, q+g, g]]
        i = 0; F += [[0, q, q+1], [0, q+1, 1]]; e = (nt-1)*2; F += [[e, e+1, q+e+1], [e, q+e+1, q+e]]; F = A(F); C = np.tile(V.mean(0), (len(V), 1)); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-V.mean(0))).sum() > 0 else F[:, ::-1]; add(nm, V, F, U, wh, mat, 'kata', share=share or nm)
    h = np.random.default_rng(6); H = LN/5
    for k in range(5):
        s0, s1 = k*H-(4 if k else 0), (k+1)*H+1.5; o0, o1 = 1.5, 7.5+(1.5 if k == 4 else 0); W = .90+.028*k
        # 紙（灯りの色）と、その裏の板
        nt = 13; hole = np.zeros(nt); slab(f'kami{k}', s0+3, s1-3, -W+.03, W-.03, o0-.6, o1-1.6, 1.4, 'gkami', nt, (300, 74)); slab(f'ita{k}', s0+1, s1-1, -W+.02, W-.02, o0-3, o1-4, 1.6, 'gki', 9, (160, 50), share='gita')
        for a, b, th in ((s0, s0+6.2, 3.6), (s1-(8 if k == 4 else 6.), s1, 4.4)): e = lambda s: o0+(o1-o0)*(s-s0)/(s1-s0)+1.2; slab('san', a, b, -W-.045, W+.045, e(a), e(b), th, 'gki', 11, (180, 20), share='gsan')
        e = lambda s: o0+(o1-o0)*(s-s0)/(s1-s0)+.5; slab('sanm', (s0+s1)/2-.9, (s0+s1)/2+.9, -W, W, e((s0+s1)/2), e((s0+s1)/2), 2.2, 'gki', 11, (180, 20), share='gsan')
        for i, t in enumerate(np.linspace(-W, W, 8)): br = h.random() < .28 and 0 < i < 7; wd = .05 if i in (0, 7) else .021; slab('ko', s0+(0 if wd > .03 else 2), s1-(0 if wd > .03 else 2)-(9 if br else 0), t-wd, t+wd, e(s0+2), e(s1-2), 2.4, 'gki', 2, (20, 60), share='gko', tilt=h.uniform(-.015, .015))
        if k:      # 段の境で折れて跳ねた桟
            for t in h.uniform(-W*.75, W*.75, 3): l = h.uniform(5, 11); slab('hane', s0+2-l, s0+5, t-.05, t+.05, o0+7+h.uniform(0, 3), o0+3, 2., 'gki', 2, (20, 60), share='gko', tilt=h.uniform(-.06, .06))
    for i, t in enumerate(np.linspace(-.86, .86, 7)):      # 上の、割れた板の並び
        L = [23, 13, 27, 17, 22, 12, 24][i]; w = .135; tl = [.05, -.03, .02, .06, -.05, .03, -.05][i]; slab('ware', -L, 4, t-w, t+w, 5., 3.6, 4.2, 'gki', 4, (60, 90), share=f'ware{i}', jag0=A([[-4, 13, 3, -12], [-10, -1, 14, -3], [-2, 15, -3, -13], [-13, -4, 5, 13]][i % 4], float), tilt=-tl)
    # 首側へつなぐ、臙脂の紐
    for t in (-.55, .5): kumi('katahimo', [pt(6., t, -3.), pt(2., t*.8, -9.)+[-8, 0, 0], (96, t*26+2, 758)], 2.3, 'kata', step=3.6)


# ---------------------------------------------------------------- 頭：前は細い二本の紐、後ろは白い布を結ぶ。顔布の裾は裂けている
def build_head():
    zc = lambda y: 861.+2*(y+88)/124; sm = lambda t, a, b: ss(np.abs(t-.5), a, b)
    q, t = KS.ringpath(1.2); w = 2.0+3.6*sm(t, .20, .36); k = np.abs(t-.5) > .145; i0 = np.flatnonzero(~k); Z = np.linspace(-1, 1, 5); o = nz(q-A([0, -26.])); q2 = q+o*(4.2*sm(t, .17, .30))[:, None]; P = np.stack([np.c_[q2+o*(1.3*(1-v*v)-.7*np.cos(v*5)), zc(q[:, 1])-2+v*w] for v in Z], 1)
    for a, b in ((0, i0[0]+1), (i0[-1], len(t))): V, F, U = grid(P[a:b]); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, :2]*(V[F].mean(1)[:, :2]-A([0, -26.]))).sum() > 0 else F[:, ::-1]; put('hachi', V, F, U, (300, 50), mat='shiro', w='head', share='hachi')
    q, t = KS.ringpath(1.4); C = np.c_[q, zc(q[:, 1])]; f = np.abs(t-.5) < .24
    for dz, r, mt in ((-5.6, 1.9, 'kuroh'), (0., 2.3, 'shiroh')): V, F, U, L = tube(C[f]+[0, 0, dz], r, 6); add('kao_h', V, F, U, (24, 160), mt, 'head', share=mt, rep=L/60)
    KY = float(KS.ringpath(7.)[0][0, 1]); KZ = float(zc(KY)); V, F, U = lathe([(.1, -8), (5, -7), (7.2, -3), (6.6, 0), (7.2, 3), (5, 7), (.1, 8)], 12, (0, KY+2, KZ-2), (.1, .1, 1)); put('hachi_k', V, F, U, (60, 50), mat='shiro', w='head')
    bands = [([(-3, 0, 1), (-9, 6, -12), (-17, 10, -40), (-27, 11, -78)], [(3, 0, 2), (-1, 6, -14), (-5, 10, -42), (-13, 11, -72)]), ([(-3, 0, 2), (2, 6, -14), (6, 10, -40), (12, 11, -70)], [(3, 0, 1), (10, 6, -12), (17, 10, -38), (26, 11, -78)]),      # 垂れ二本
             ([(-2, 0, 4), (-10, 4, 10), (-21, 4, 9), (-27, 2, 2)], [(-2, 0, -3), (-10, 5, -5), (-20, 5, -7), (-27, 3, -3)]), ([(27, 2, 2), (21, 4, 9), (10, 4, 10), (2, 0, 4)], [(27, 3, -3), (20, 5, -7), (10, 5, -5), (2, 0, -3)])]      # 蝶結びの輪
    for i, (a, b) in enumerate(bands):
        a, b = [[(x, KY+3+y, KZ-3+z) for x, y, z in c] for c in (a, b)]; band(f'hachi_t{i}', a, b, (60, 170), mat='shiro', n=12, w='hair' if i < 2 else 'head', across=4, bulge=1.6); p = PARTS[-1]; Pa, Pb = spline(a, 12)[0], spline(b, 12)[0]; V, F, U = grid(np.stack([Pa, Pb])+[0, -2.2, 0]); put(f'hachi_t{i}b', V, face(V, F, (0, -1, 0)), U, (30, 60), mat='shiro', w='hair' if i < 2 else 'head')
    for p in PARTS:      # 顔布の裾：不ぞろいに裂ける。短くはせず、下へだけ伸ばす
        if p['name'].startswith('cloth') and p['name'] != 'cloth_t': V = p['V']; V[:, 2] -= (saw(np.clip((V[:, 0]+41)/82, 0, 1), 22, 13, 15., .1))*ss(-V[:, 2], -768, -744)


# ---------------------------------------------------------------- 腕：右は影に染まった黒い腕
def arms():
    import os; k = np.load(os.environ['WORK']+'/common.npz'); T = 2048; V, F, N = k['skV'].copy(), k['skF'], k['skN']; r = k['r_skin']
    for q, sg in (('L', 1), ('R', -1)):
        c = V[F].mean(1); f = F[(V[F][..., 0].min(1)*sg > 78 if sg > 0 else V[F][..., 0].max(1) < -78) & (V[F][..., 2].max(1) < 655)]; f = f[~((V[f][..., 2].min(1) > 456) & (V[f][..., 2].max(1) < 520))] if sg > 0 else f; u, inv = np.unique(f, return_inverse=True); uv = (k['skuv'][u]*T-r[:2]-.5)/(r[2:]-1)
        PARTS.append(dict(name='ude'+q, V=V[u], F=inv.reshape(f.shape).astype(int), UV=uv, wh=tuple(int(v) for v in r[2:]), mat='copy' if sg > 0 else 'kage', tex='extra' if sg > 0 else 'body', w='body', N0=N[u], bi=k['bi'][u], **(dict(share='n_skin', src=tuple(int(v) for v in r)) if sg > 0 else {})))


def everything():
    PARTS.clear(); V, F, (n, m) = NS.hakama(); P = V.reshape(n, m, 3); P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); F = out(V, F); k = V[:, 2] > 330; V[k] = NS.push(V[k], 2.2); V[:, 0] = np.maximum(V[:, 0], 0); put('hakama', V, F, NS.arc(P), (900, 700), w='hakama', mat='hakama', mir=True)
    e = P[:, -1]; c = e[:-1].mean(0); V, F, U = grid(np.stack([e, e+(c-e)*.10-[0, 0, 1], e+(c-e)*.25+[0, 0, 5]], 1)); put('hakama_e', V, face(V, F, (0, 0, -1)), U, (300, 14), mat='darkhem', w='hakama', mir=True)
    NS.build_torso(); PARTS[:] = [p for p in PARTS if p['name'] != 'torso_back']; [p.update(mat='kinari', F=p['F'][np.abs(p['V'][p['F']][..., 0]).min(1) < xe(p['V'][p['F']][..., 2].mean(1))+6]) for p in PARTS if p['name'] == 'torso_front'];      # 羽織の下に隠れる脇は作らない
    NS.build_collar()
    for p in PARTS:
        if p['name'] in ('eri_L', 'eri_R'): p['mat'] = 'kinari'
        if p['name'] in ('eri_L_u', 'eri_R_u'): p['mat'] = 'kinari_u'
        if p['name'] in ('uchi_L', 'uchi_R'): p['mat'] = 'hai'
    build_haori(); build_sleeves(); NS.build_tasuki(); [p.update(mat='enji') for p in PARTS if p['mat'] == 'red']; build_skirt(); build_obi()
    NS.wraps(); PARTS[:] = [p for p in PARTS if not (p.get('right') and p['w'] == 'fore')]
    for p in KS.borrow(lambda N: N.build_feet): PARTS.append(p)
    KS.common()
    for p in PARTS:      # 手と腕は別に作る。共通の部品からは首と頭だけ
        if p['name'] == 'skin': p['F'] = p['F'][~(np.abs(p['V'][p['F']][..., 0]).min(1) > 78)]
    arms()
    b = np.linspace(-2.02, 2.02, 27)+np.pi; zz = np.linspace(858, 752, 12); H = np.stack([np.stack([(47+3*ss(-zz, -800, -755))*np.sin(b_)*np.ones(12), -26-(54+8*ss(-zz, -800, -755))*np.cos(b_)*(1-.10*ss(-zz, -800, -755)), zz], 1) for b_ in b]); V, F, U = grid(H); c = A([0, -26, 0]); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-c)*[1, 1, 0]).sum() < 0 else F[:, ::-1]; add('ura_k', V, F, U, (128, 128), 'hair', 'loose', share='hair')
    build_head(); KS.build_hair(); guard(); return PARTS
