"""ナナシの普段着。素体（body_base）の上に、設定画の寸法の型紙から布を垂らして作る。x=本人の左, y=奥, z=上"""
import os, sys, pickle, numpy as np
from drape import Dist, drape
from kyubi_shape import A, nz, ss, grid, spline, tube, lathe
WORK = os.environ['WORK']; PX = lambda px, py: (px-384., 975.-py)      # 正面の絵 → (x, z)
_b = np.load(f'{WORK}/body_rig.npz'); BV = _b['V']; BF = np.r_[_b['F'][:, [0, 1, 2]], _b['F'][:, [0, 2, 3]]].astype(int)
def body(): return pickle.load(open(f'{WORK}/bodysd.pkl', 'rb'))


def tubeF(n, m, off=0):
    """閉じた筒 n×m の三角形（i=周, j=縦）。対角線は交互"""
    i, j = [q.ravel() for q in np.meshgrid(np.arange(n), np.arange(m-1), indexing='ij')]; k = (i+1) % n; a, b, c, d = i*m+j, k*m+j, k*m+j+1, i*m+j+1; e = (i+j) % 2 == 0
    return off+np.concatenate([np.stack([a, b, c], 1)[e], np.stack([a, c, d], 1)[e], np.stack([a, b, d], 1)[~e], np.stack([b, c, d], 1)[~e]])


def ring_len(n, m, wid, hgt):
    """筒の型紙：横は1周で閉じる。wid[j], hgt[j] は段ごとの幅と高さ"""
    u = np.repeat(np.arange(n), m); j = np.tile(np.arange(m), n)
    def f(E): a, b = E[:, 0], E[:, 1]; du = np.abs(u[a]-u[b]); du = np.minimum(du, n-du)/n*(wid[j[a]]+wid[j[b]])/2; return np.hypot(du, hgt[j[a]]-hgt[j[b]])
    return f


def calm(V, F, pin=(), it=3, a=.5):
    """計算の細かい震えだけをならす（縮まないように戻す）"""
    from scipy.sparse import coo_matrix
    from drape import edges
    E, _ = edges(F); n = len(V); M = coo_matrix((np.ones(2*len(E)), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (n, n)).tocsr(); M = M.multiply(1/np.maximum(M.sum(1), 1)).tocsr(); X = V.copy(); fr = np.ones((n, 1)); fr[np.asarray(pin, int)] = 0
    for _ in range(it): X = X+a*fr*(M @ X-X); X = X-(a*1.04)*fr*(M @ X-X)*.9
    return X


# 袴の輪郭。設定画の正面・横・後ろを高さごとに測った値（z, 値）
HO = [(203, 80), (207, 98), (213, 113), (222, 123), (235, 129), (250, 134.5), (265, 135), (280, 131), (310, 124), (340, 121.5), (370, 116.5), (400, 113), (430, 107), (460, 101), (490, 93), (508, 86)]
HI = [(203, 42), (207, 34), (213, 25), (222, 16), (235, 9.5), (265, 7.5), (285, 5), (305, 2), (320, 0), (508, 0)]
HF = [(203, 32), (207, 35), (213, 40), (222, 48), (235, 58), (250, 67), (265, 73), (280, 76), (300, 77), (360, 77), (400, 76), (430, 74), (460, 71), (508, 67)]
HB = [(203, 45), (207, 47), (213, 50), (222, 54), (235, 59), (250, 63), (265, 64), (280, 61), (300, 58), (360, 54), (400, 53), (430, 54), (460, 54), (508, 50)]      # 設定画の「横」は斜め 67° から見た絵なので、左右の脚のずれを引いた値


def hakama(m=46):
    """片脚の筒。横の列は、ひだ1つを4つに割り、折り山に点を置く"""
    from sculpt import pchip
    pr = lambda t, z: pchip(A(t, float)[:, 0], A(t, float)[:, 1])(z); hz = np.r_[np.linspace(508, 275, 20), np.linspace(265, 203, m-20)]
    # ひだの線：腰での割合 → 膝下での割合（0=外, 1=前の内側 / 後ろも同じ）
    FL, BL = A([0, .20, .40, .60, .80, 1.]), A([0, .22, .45, .72, 1.]); hp = np.pi/2; P = np.zeros((0, m, 3)); cols = []
    for k in range(m):
        z = hz[k]; xo, xi, yf, yb = (float(pr(q, z)) for q in (HO, HI, HF, HB)); cx, rx = (xo+xi)/2, (xo-xi)/2; th = np.linspace(0, 2*np.pi, 1441); c, s_ = np.cos(th), np.sin(th); d = np.where(s_ > 0, yf-6, yb+6); up = ss(z, 300, 400); pw = np.where(c < 0, 2.7+3.5*up, 2.35)
        r = (np.abs(c)**pw+np.abs(s_)**pw)**(-1/pw); x, y = cx+c*r*rx, -6-s_*r*d; L = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]; fy = d*np.clip(1-np.clip(x/xo, 0, 1)**2.6, 0, 1)**(1/2.2); uy = ss(z, 312, 350)*(x > xi+.6); y = -6-np.sign(s_)*(np.abs(y+6)*(1-uy)+fy*uy); L = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]; Lf, Lb = L[720], L[-1]-L[720]; q = (508-z)/305; row, sw, li, ins = [], [], [], []
        inr = np.interp(z, [203, 260, 320, 508], [.62, .66, .74, .70])      # 前の面が終わり、内ももへ回る所
        fi = [L[np.flatnonzero((x < xi+2) & (th < np.pi))[0]]/Lf, (L[-1]-L[np.flatnonzero((x < xi+2) & (th > np.pi))[-1]])/Lb]; uw = ss(z, 300, 350); inr2 = [inr*(1-uw)+v*uw for v in fi]
        for side, G, tot, a0 in ((1, FL, Lf, 0), (-1, BL, Lb, 0)):
            u = []; inr = inr2[side < 0]
            for j, (a, b) in enumerate(zip(G[:-1], G[1:])):
                for f in (0, .05, .35, .70, .97): u.append(((a+(b-a)*f)*inr, f, j, len(G)-1))
            for f in np.linspace(0, 1, 6)[:-1]: u.append((inr+(1-inr)*f, None, 9, 0))
            u.append((1., None, 9, 0)); cols.append((side, u)) if k == 0 else 0
            for v, f, j, _ in (u[:-1] if side > 0 else u[::-1][:-1]): row.append(v*tot if side > 0 else L[-1]-v*tot); ins.append(f is None); sw.append(0 if f is None or (j == 0 and f < .1) else [0, 1., .82, .5, .08][(0, .05, .35, .70, .97).index(f)]); li.append(j*2+(side < 0))
        row, sw, li = A(row), A(sw, float), A(li); X, Y = np.interp(row, L, x), np.interp(row, L, y); e = 3.; nx = np.interp(row+e, L, y, period=L[-1])-np.interp(row-e, L, y, period=L[-1]); ny = -(np.interp(row+e, L, x, period=L[-1])-np.interp(row-e, L, x, period=L[-1])); N = nz(np.stack([nx, ny], 1)); N *= np.sign((N*np.stack([X-cx, Y+6], 1)).sum(1, keepdims=True)+1e-9)
        amp = np.interp(z, [203, 214, 240, 275, 340, 430, 495, 508], [2., 5.5, 7.5, 7.5, 7., 6, 4.5, 2.5]); wob = 1.5*np.sin(z*.021+li*1.9)+.8*np.sin(z*.05+li*2.7+row*.02); D = (sw-.45)*amp+(wob*(sw > 0))*ss(q, 0, .2)
        ga = np.clip((236-z)/30, 0, 1); D = D+ga*1.6*np.sin(np.arange(len(row))*np.pi)      # 裾の細かい寄せ
        Q = np.stack([X+N[:, 0]*D, Y+N[:, 1]*D, np.full(len(row), z)+(1.8*np.sin(row*.045+1)+1.2*np.sin(row*.11))*np.clip((300-z)/60, 0, 1)], 1)
        if z > 318: k_ = A(ins); Q[k_, 0] = 0; Q[k_, 1] = Y[k_]; Q[:, 0] = np.maximum(Q[:, 0], 0)      # 股から上は、左右がつながる
        P = np.zeros((len(row), m, 3)) if k == 0 else P; P[:, k] = Q
    n = len(P); return P.reshape(-1, 3), tubeF(n, m), (n, m)


# ================================================================ 部品をまとめる
import kyubi_shape as KS
from kyubi_shape import put, band, PARTS, out
from sculpt import pchip, normals, Field, clean
UPX = (0, 0, 1.)
_sd = body()
def cast(c, d, off, sd=None, far=95., inner=False):
    """c から d の向きへ進み、体（や布）から off 離れる所"""
    sd = sd or _sd; c, d = np.broadcast_arrays(A(c, float), A(d, float)); t = np.arange(0, far, .8); P = c[..., None, :]+d[..., None, :]*t[:, None]; v = sd.at(P.reshape(-1, 3)).reshape(P.shape[:-1]); off = np.broadcast_to(off, v.shape[:-1])[..., None]
    ok = v < off; last = np.where(ok.any(-1), ok.shape[-1]-1-ok[..., ::-1].argmax(-1), 0) if not inner else np.where(ok[..., 0], (~ok).argmax(-1), 0); return c+d*t[np.minimum(last+1, len(t)-1)][..., None]


def limb(a, b, zs, n, off, far=60., tilt=0.):
    """手足のまわりの筒。軸 a→b の上の割合 zs で、体の表面から off(角度, 段) 離す"""
    a, b = A(a, float), A(b, float); d = nz(b-a); x = nz(np.cross(d, [0, 1., 0])); y = np.cross(d, x); th = np.linspace(0, 2*np.pi, n+1); R = np.zeros((n+1, len(zs), 3)); D = x*np.cos(th)[:, None]+y*np.sin(th)[:, None]
    for j, z in enumerate(zs): R[:, j] = cast(a+(b-a)*z+d*(tilt*np.sin(th))[:, None], D, off(th, j) if callable(off) else off, far=far, inner=True)
    return R


# ---------------------------------------------------------------- 胴
TW = [(520, 80), (533, 84), (541, 89), (555, 90), (572, 85), (600, 84), (630, 88), (665, 93), (700, 97), (760, 97)]
TF = [(520, 70), (533, 73), (543, 81), (556, 84), (580, 82), (640, 81), (670, 78), (700, 67), (725, 54), (745, 42), (762, 30)]
TB = [(520, 45), (533, 47), (543, 54), (556, 57), (580, 53), (620, 55), (660, 60), (690, 61), (715, 57), (738, 46), (752, 36), (766, 32)]
v_ = lambda t, z: pchip(A(t, float)[:, 0], A(t, float)[:, 1])(np.clip(z, t[0][0], t[-1][0]))
RX, RZ = A([0, 30, 42, 55, 75, 100, 118, 130]), A([768, 766, 760, 752, 746, 735, 724, 712.])
ridge = lambda x: np.interp(np.abs(x), RX, RZ)
def torso(x, z, sg):
    x, z = np.asarray(x, float), np.asarray(z, float); w = v_(TW, z); d = v_(TF if sg < 0 else TB, z); y = d*np.clip(1-(np.abs(x)/w).clip(0, 1)**2.5, 0, 1)**(1/2.1); s = np.clip((ridge(x)-z)/34, 0, 1); k = np.sqrt(np.clip(1-(1-s)**2, 0, 1)); return 6*(1-k)*0+sg*y*k+4*(1-k)
FP = {1: A([91, 632.]), -1: A([88, 618.])}      # 襷が布を絞る点（前・後ろ）
def fan(x, z, sg):
    """襷の下から放射状に走るしわ"""
    c = FP[1 if sg < 0 else -1]; dx, dz = np.abs(x)-c[0], z-c[1]; r = np.hypot(dx, dz); a = np.arctan2(dz, dx); return np.sin(a*6+np.sin(a*3+sg)*1.2)*np.exp(-((r-32)/24)**2)*2.8*ss(r, 8, 22)+np.sin(a*5+1+sg)*np.exp(-((r-45)/30)**2)*1.6
def cloth_fold(x, z, sg):
    """帯の上のたるみと、斜めの引きしわ"""
    lo = ss(z, 640, 560)*ss(z, 528, 545); return 1.8*np.sin(x*.075+z*.085+sg)*lo+1.3*np.sin(x*.13-z*.05+2)*lo+1.0*np.sin(x*.06*sg+z*.035)*ss(z, 740, 690)


def tsurf(x, z, sg):
    x, z = np.asarray(x, float), np.asarray(z, float); return torso(x, z, sg)+sg*(fan(x, z, sg)+cloth_fold(x, z, sg))*np.clip((ridge(x)-z)/20, 0, 1)
def push(V, off=2.6, it=4):
    """体より内側に入った布を外へ出す"""
    V = V.copy()
    for _ in range(it): d = _sd.at(V); k = d < off; V[k] += _sd.grad(V[k], 4.)*np.minimum(off-d[k], 8)[:, None]
    return V
def arc(P):
    """網の絵の座標を、実際の長さの割合で割り振る（急な面の絵が伸びないように）"""
    f = lambda ax: np.r_[0, np.cumsum(np.percentile(np.linalg.norm(np.diff(P, axis=ax), axis=-1), 75, axis=1-ax)+.05)]; a, b = f(0), f(1); return np.stack(np.meshgrid(a/a[-1], b/b[-1], indexing='ij'), -1).reshape(-1, 2)
def push2(P, off=2.6):
    """網（横 i, 縦 j）ごと外へ出し、出した量をなだらかにつなぐ"""
    from scipy import ndimage as ndi
    sh = P.shape; D = push(P.reshape(-1, 3), off).reshape(sh)-P; m = np.linalg.norm(D, axis=-1); D2 = np.stack([ndi.gaussian_filter(D[..., i], 1.6, mode='nearest') for i in range(3)], -1); k = ndi.gaussian_filter(ndi.maximum_filter(m, 5), 1.5); l = np.linalg.norm(D2, axis=-1); D2 = D2*(k/np.maximum(l, 1e-6)).clip(0, 2.2)[..., None]; return push((P+D2).reshape(-1, 3), off*.6, 2).reshape(sh)


def build_torso():
    n, m = 49, 34; u = np.linspace(-1, 1, n)
    for sg, nm in ((-1, 'front'), (1, 'back')):
        P = np.zeros((n, m, 3))
        for i, a in enumerate(u):
            xt = a*97; zt = ridge(xt); z = 520+(zt-520)*np.linspace(0, 1, m); x = a*v_(TW, z); z = np.minimum(z, ridge(x)); y = torso(x, z, sg)
            if sg < 0: k = ss(np.interp(z, [668, 764], [0, 40])-np.abs(x), -2, 9)*(z > 668); y = y+k*16
            P[i] = np.stack([x, y+sg*(fan(x, z, sg)+cloth_fold(x, z, sg))*(np.abs(a) < .985)*np.clip((zt-z)/20, 0, 1), z], 1)
        P = push2(P); V, F, U = grid(P, flip=sg > 0); U = arc(P)
        if sg < 0: q = V[F].mean(1); F = F[~((q[:, 2] > 668) & (np.abs(q[:, 0]) < np.interp(q[:, 2], [668, 684, 764], [2, 17, 47])))]      # 襟の奥は、肌を見せる
        put('torso_'+nm, V, F, U, (520, 640), w='torso')


# ---------------------------------------------------------------- 袖：s=0 は胴の中、1=袖口
SL = [(0., (60, 4, 749), (80, 6, 640), 26, 30), (.2, (97, 6, 740), (88, 8, 628), 37, 41), (.36, (117, 10, 719), (92, 10, 619), 42, 46), (.52, (133, 16, 686), (94, 12, 612), 45, 43), (.68, (146, 21, 654), (96, 14, 606), 47, 42), (.78, (156, 24, 633), (97, 15, 602), 46, 47), (.84, (156, 25, 613), (98, 16, 599), 44, 48), (.92, (166, 26, 594), (99, 17, 595), 42, 50), (1., (166, 27, 560), (101, 18, 588), 37, 45), (1.05, (159, 28, 552), (106, 19, 588), 29, 31), (1.09, (150, 29, 563), (112, 20, 592), 22, 25)]
def sleeve(s, th):
    q = A([[a, *t, *b, f, k] for a, t, b, f, k in SL]); v = pchip(q[:, 0], q[:, 1:])(s); T, B, f, k = v[..., :3], v[..., 3:6], v[..., 6], v[..., 7]; g = (1-np.cos(th))/2; C = T+(B-T)*g[..., None]; p = np.sin(th); C[..., 1] -= np.sign(p)*np.abs(p)**.8*np.where(p > 0, f, k); C[..., 1] -= np.sign(p)*(np.abs(p)**.45-np.abs(p)**.8)*np.where(p > 0, f, k)*ss(s, .55, .8)*.8; return C


def shell(name, P, wh, th=2.4, mat='cloth', w=None, mir=True, flip=False, inner=0, **o):
    """筒の布：外と、口から inner 段だけ裏を付ける"""
    V, F, U = grid(P, flip=flip); put(name, V, F, U, wh, mat=mat, w=w, mir=mir, **o)


def build_sleeves():
    n, m = 45, 34; th = np.linspace(0, 2*np.pi, n); s = np.r_[np.linspace(0, .9, m-10), np.linspace(.92, 1.09, 10)]; TH, S_ = np.meshgrid(th, s, indexing='ij'); P = sleeve(S_, TH); N = nz(P-P[:-1].mean(0)[None]); sg = np.where(np.sin(TH) > 0, -1, 1)
    f = fan(P[..., 0], P[..., 2], -1)*(sg < 0)+fan(P[..., 0], P[..., 2], 1)*(sg > 0); f = f*np.clip(np.abs(np.sin(TH))*2, 0, 1)*ss(S_, .05, .2)*ss(S_, 1.05, .9)+1.6*np.sin(TH*7+S_*5)*ss(S_, .7, .95)*ss(S_, 1.09, 1.)+1.5*np.sin(TH*3+S_*17)*ss(S_, .45, .8); P = P+N*f[..., None]
    P = push2(P); P[-1] = P[0]; V, F, U = grid(P); F = out(V, F)
    from scipy import ndimage as ndi
    Pc = P[:-1]; Pc = Pc*.35+.65*np.stack([ndi.gaussian_filter(Pc[..., i], (.9, .8), mode=('wrap', 'nearest')) for i in range(3)], -1); P = np.concatenate([Pc, Pc[:1]]); V = P.reshape(-1, 3); U = arc(P); put('sleeve', V, F, U, (620, 620), w='sleeve', mir=True)
    # 袖口の奥のふた：腕のまわりへ寄せて、中が見えないようにする
    e = P[:, -1]; c = A([133, 33, 578.]); R = np.stack([e+(c-e)*q-A([0, 0, 1])*(-10*q) for q in (0, .35, .62)], 1); V, F, U = grid(R); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('sleeve_cap', V, F, U, (120, 40), mat='inner', w='sleeve', mir=True)
    # 内側の黒い袖
    a, b = A([130, 31, 598.]), A([139, 34, 538.]); zs = np.linspace(0, 1, 12); R = limb(a, b, zs, 28, lambda t, j: 5.*min(1, .35+j/8)+1.5*np.sin(t*5+j*.9)*(j > 5)+1.3*(j > 8)-(j == 11)*1.5, tilt=5); V, F, U = grid(R); F = out(V, F); put('uchisode', V, F, U, (330, 170), mat='dark', w='upper', mir=True)
    e = R[:, -1]; c = e[:-1].mean(0); R2 = np.stack([e, e+(c-e)*.16+[0, 0, 1.5], e+(c-e)*.30+[0, 0, 14]], 1); V, F, U = grid(R2); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('uchisode_e', V, F, U, (160, 14), mat='darkhem', w='upper', mir=True)


on = lambda x, z, off=3.: [x, float(push(A([[x, float(tsurf(x, z, -1)), z]]))[0, 1])-off, z]
def build_collar():
    a = [(0, 39, 750), (29, 32, 755), (49, 6, 755), (56, -20, 747), on(54, 728), on(49, 700), on(38, 672), on(21, 644), on(-2, 606), on(-22, 570), on(-34, 548), on(-39, 528)]
    b = [(0, 20, 779), (20, 14, 780), (34, -8, 777), (37.5, -30, 763), (32, -45, 747), on(21, 705, 2), on(9, 682, 2), on(-1, 667, 3), on(-26, 623, 3), on(-46, 585, 3), on(-58, 556, 3), on(-62, 528, 3)]
    band('eri_L', a, b, (90, 640), n=52)
    a = [(0, 39, 750), (-29, 32, 755), (-49, 6, 755), (-56, -20, 747), on(-54, 728, 1.6), on(-48, 700, 1.6), on(-35, 672, 1.6), on(-16, 640, 1.2)]; b = [(0, 20, 779), (-20, 14, 780), (-34, -8, 777), (-37.5, -30, 763), (-32, -45, 747), on(-21, 705, 1.2), on(-9, 682, 1.2), on(6, 652, .6)]; band('eri_R', A(b), A(a), (90, 420), n=38)
    for sg, d in ((1, 0.), (-1, 1.6)):
        a = A([(0, 21, 776), (21, 15, 777), (34.5, -7, 774), (36.5, -28, 759), (31.5, -41.5, 743), on(20, 702, -3), on(2, 676, -3)]); b = A([(0, 16, 783), (17, 10, 784), (31.5, -10, 779), (32.5, -31, 765), (26, -43, 749), on(6, 706, -4), on(-12, 684, -4)]); a[:, 1] += d; b[:, 1] += d; a, b = a*[sg, 1, 1], b*[sg, 1, 1]; band('uchi_'+('L' if sg > 0 else 'R'), *((a, b) if sg > 0 else (b, a)), (60, 320), mat='dark', n=30, across=3)

    for p in [p for p in PARTS if p['name'] in ('eri_L', 'eri_R', 'uchi_L', 'uchi_R')]:      # 襟の裏側
        N = normals(p['V'], p['F'].astype(np.int32)); put(p['name']+'_u', p['V']-N*.7, p['F'][:, ::-1], p['UV'], (40, 100), mat='inner' if p['name'][0] == 'e' else 'darkhem', w='torso')


# ---------------------------------------------------------------- 襷
def surf(only=('torso', 'sleeve')):
    from scipy.spatial import cKDTree
    Q = []
    for p in PARTS:
        if p['name'].startswith(only) and not p['name'].startswith('sleeve_cap'): V, F = p['V'], p['F']; a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; Q += [V, (a+b+c)/3, (a+b)/2, (b+c)/2, (a+c)/2]
    return cKDTree(np.concatenate(Q))
def strap(name, C, D, wid, tr, wh, body_, off=4.2, n=72, across=4, thick=3.4, w='tasuki'):
    """布のいちばん外の面に沿う帯。C: 通る点, D: その点での外向き"""
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(A(C, float), axis=0), axis=1))]; P, L = spline(C, n); D = nz(np.stack([pchip(d, A(D, float)[:, i])(np.linspace(0, d[-1], n)) for i in range(3)], 1)); t = np.arange(-26, 26, .8)
    T0 = nz(np.gradient(P, axis=0)); S0 = nz(np.cross(T0, D)); h = []
    for sd in (-.35, 0, .35): G = (P+S0*wid*sd)[:, None]+D[:, None]*t[None, :, None]; k = np.where(((P[:, 2] < 652) & (P[:, 1] < 42) & (np.abs(P[:, 0]) > 80))[:, None], body_.query(G.reshape(-1, 3))[0].reshape(n, -1), tr.query(G.reshape(-1, 3))[0].reshape(n, -1)) < off; h.append(np.where(k.any(1), t[len(t)-1-k[:, ::-1].argmax(1)], 0))
    from scipy import ndimage as ndi
    h = .35*np.max(h, 0)+.65*h[1]; h = np.maximum(ndi.gaussian_filter1d(ndi.maximum_filter1d(h, 5, mode='wrap'), 1.8, mode='wrap'), h*.6+.4*ndi.gaussian_filter1d(h, 2, mode='wrap')); q = P+D*h[:, None]; q[-1] = q[0]
    T = nz(np.gradient(q, axis=0)); T[0] = T[-1] = nz(T[0]+T[-1]); N = nz(D-(D*T).sum(1, keepdims=True)*T); Sd = np.cross(T, N); u = np.linspace(-1, 1, across+1); R = q[None]+Sd[None]*(u*wid/2)[:, None, None]+N[None]*(.8-1.6*u*u+.5*np.cos(u*7))[:, None, None]
    ring = np.concatenate([R, R[::-1]-N[None]*thick, R[:1]], 0); V, F, U = grid(ring); c = V[F].mean(1)-(q-N*thick/2)[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*c).sum() > 0 else F[:, ::-1]; put(name, V, F, np.c_[np.clip(U[:, 0]*(2*across+2)/across, 0, 1), U[:, 1]], wh, mat='red', w=w)
def build_tasuki():
    tr = surf(); tb = surf(('torso',)); back = lambda x, z: (x, float(tsurf(x, z, 1)), z); fr = lambda x, z: (x, float(tsurf(x, z, -1)), z)
    for sg in (1, -1):      # 前の肩 → 脇の下 → 背中で交わり → 反対の肩
        P = [((sg*62, -10, 750), (sg*.5, -.55, .8)), (fr(sg*73, 733), (sg*.2, -.9, .4)), (fr(sg*80, 706), (sg*.3, -1, .1)), ((sg*88, -56, 672), (sg*.35, -1, 0)), ((sg*92, -42, 640), (sg*.35, -1, 0)), ((sg*92, -22, 622), (sg*1., -.5, 0)), ((sg*92, 6, 616), (sg*1., 0, 0)), ((sg*89, 32, 619), (sg*.8, .7, 0)), (back(sg*74, 626), (sg*.2, 1, 0)), (back(sg*40, 650), (0, 1, 0)), (back(0, 686-sg*1.5), (0, 1, 0)), (back(-sg*37, 716), (0, 1, .1)), (back(-sg*60, 738), (-sg*.1, .8, .5)), ((-sg*62, 14, 751), (-sg*.5, .15, 1)), ((-sg*62, -10, 750), (-sg*.5, -.55, .8))]
        strap('tasuki'+('L' if sg > 0 else 'R'), [q[0] for q in P], [q[1] for q in P], 14.5, tr, (70, 760), tb, off=4.4 if sg > 0 else 6.4)
    c = A(fr(84, 684))-[-1, 14, 0]      # 左胸の結び：玉と、上へ立つ輪、下へ垂れる端
    V, F, U = lathe([(.1, 7.5), (6, 6.5), (7.4, 0), (6, -6.5), (.1, -7.5)], 10, c, (0.1, .1, 1)); put('musubi', V, F, U, (40, 30), mat='red', w='bow')
    for i, (P, w0, w1) in enumerate((([c+[0, 0, 3], c+[2, -4, 14], c+[6, -3, 26], c+[9, 1, 33]], 6, 15), ([c+[0, 1, 3], c+[0, 0, 16], c+[2, 1, 28], c+[5, 3, 33]], 6, 13), ([c+[0, -1, -3], c+[-1, -5, -16], c+[-3, -5, -30], c+[-2, -3, -45]], 6, 14), ([c+[0, 1, -3], c+[4, -1, -18], c+[5, 1, -32], c+[6, 2, -40]], 6, 12))):
        C, _ = spline(P, 9); q = np.linspace(0, 1, 9); T = nz(np.gradient(C, axis=0)); S0 = nz(np.cross(T, [0, 1., 0])); N = np.cross(T, S0); wd = np.interp(q, [0, .4, 1], [w0, w1*.8, w1])/2; t = np.linspace(-1, 1, 5); R = C[None]+S0[None]*wd[None, :, None]*t[:, None, None]+N[None]*(1.6*np.cos(t*5))[:, None, None]; ring = np.concatenate([R, R[::-1]+N[None]*2.4*np.sign(-N[:, 1].mean()+1e-9)*-1, R[:1]], 0); V, F, U = grid(ring); cc = V[F].mean(1)-(C+N*1.2)[F % 9].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*cc).sum() > 0 else F[:, ::-1]; put(f'bow{i}', V, F, np.c_[U[:, 0]*2 % 1.0001, U[:, 1]], (50, 90), mat='red', w='bow')


# ---------------------------------------------------------------- 帯・縄
def build_obi():
    n, m = 65, 15; t = np.linspace(0, 2*np.pi, n); z = np.linspace(497, 538, m); TT, Z = np.meshgrid(t, z, indexing='ij'); v = (Z-497)/41; r = 2.8*np.abs(np.sin(v*np.pi*3+.5*np.sin(2*TT)+.7*np.sin(TT+1)))**.6*np.clip(np.minimum(v, 1-v)*9, 0, 1)+.9*np.sin(3*TT+v*6)
    c, s = np.cos(TT), np.sin(TT); q = (np.abs(c)**2.3+np.abs(s)**2.3)**(-1/2.3); X = s*q*(89+r); Y = np.where(c > 0, -(77+r)*c*q, -(55+r)*c*q)-0; Zt = Z+np.where(c > 0, -5*c*(v > .5)*(v-.5)*2, 0); P = np.stack([X, Y, Zt], -1); V, F, U = grid(P); F = out(V, F); put('obi', V, F, U, (900, 120), mat='dark', w='hips')
    for j in (0, m-1): R = np.stack([P[:, j], P[:, j]*[.93, .93, 1], P[:, j]*[.80, .80, 1]+[0, 0, 4 if j == 0 else -4]], 1); V, F, U = grid(R); nzv = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2].sum(); F = F if (nzv > 0) == (j > 0) else F[:, ::-1]; put(f'obi_e{j}', V, F, U, (300, 14), mat='darkhem', w='hips')
    s_ = Field((-26, -106, 482), (26, -62, 530), 1.5); s_.ell((0, -84, 506), (13, 8.5, 13.5), 3, mir=False); g = np.meshgrid(*[s_.lo[i]+s_.h*np.arange(s_.n[i]) for i in range(3)], indexing='ij'); s_.f += 1.2*np.sin(g[0]*.7+g[2]*.25); vv, f = clean(*s_.mesh(.3), 50); put('knot', vv, f, np.c_[(vv[:, 0]+26)/52, (vv[:, 2]-482)/48], (80, 80), mat='dark', w='obif', dec=300)
    cx = lambda *p: [(x, y, z) for x, y, z in p]      # 前の垂れ二本。先は破れている
    for i, (a, b) in enumerate(((cx((-9, -88, 503), (-20, -90, 480), (-27, -88, 445), (-37, -86, 418)), cx((1, -89, 499), (-9, -92, 478), (-14, -91, 445), (-23, -89, 409))), (cx((-1, -89, 501), (9, -92, 478), (17, -91, 445), (23, -89, 414)), cx((9, -88, 505), (20, -90, 482), (30, -88, 447), (42, -86, 420))))):
        n_ = 16; Pa, Pb = spline(a, n_)[0], spline(b, n_)[0]; t = np.linspace(0, 1, 6); R = Pa[None]+(Pb-Pa)[None]*t[:, None, None]; R[..., 1] -= (2.2*np.sin(t*np.pi))[:, None]; R[:, -1, 2] += A([0, -5, 3, -4, 5, -2]); ring = np.concatenate([R, R[::-1]+[0, 2.4, 0], R[:1]], 0); V, F, U = grid(ring); cc = V[F].mean(1)-((Pa+Pb)/2+[0, 1.2, 0])[F % n_].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*cc).sum() > 0 else F[:, ::-1]; e = np.arange(6)*n_+n_-1; e2 = (11-np.arange(6))*n_+n_-1; cap = np.concatenate([[[e[k], e[k+1], e2[k+1]], [e[k], e2[k+1], e2[k]]] for k in range(5)]); put(f'tail{i}', V, np.r_[F, cap, cap[:, ::-1]], np.c_[np.where(np.repeat(np.arange(13), n_) < 6, U[:, 0]*12/5, 1-(U[:, 0]*12-6)/5).clip(0, 1), U[:, 1]], (80, 240), mat='dark', w='obif')
    # 後ろの結び
    s_ = Field((-34, 40, 486), (34, 76, 542), 1.5); [s_.cap(p, q, 7, 7, 2.5, mir=False) for p, q in (((-22, 56, 503), (-3, 59, 528)), ((-11, 58, 501), (9, 60, 527)), ((1, 58, 501), (20, 57, 525)), ((-24, 54, 517), (24, 54, 512)))]; vv, f = clean(*s_.mesh(.3), 50); put('knot_b', vv, f, np.c_[(vv[:, 0]+34)/68, (vv[:, 2]-486)/56], (90, 80), mat='dark', w='hips', dec=320)
    fz = lambda x, z: float(np.interp(z, [400, 460, 508], [76, 71, 78]))*(1-(abs(x)/v_(HO, z))**2.6)**(1/2.2)
    L = [(x, -6-fz(x, z)-o, z) for x, z, o in ((57, 533, 4), (61, 520, 8), (67, 500, 7), (75, 478, 5), (76, 462, 5), (68, 455, 6), (60, 464, 6), (58, 482, 6), (62, 502, 8), (64, 524, 7))]; KS.rope('nawa', L, 2.7, 'obif', step=4.6, m=7)
    L = [(x, -6-fz(x, z)-o, z) for x, z, o in ((60, 532, 5), (68, 518, 9), (72, 498, 8), (76, 470, 6), (79, 440, 6), (81, 418, 7))]; C = KS.rope('nawa2', L, 2.5, 'obif', step=4.6, m=7); V, F, U = lathe([(.1, 3), (3.6, 2), (3.8, -2), (3.2, -4), (4.6, -14), (4.2, -20), (.1, -18)], 9, C[-1], (-.05, .05, 1), .10, 5); put('fusa', V, F, U, (60, 60), mat='tassel', tex='extra', w='obif', share='tassel')


# ---------------------------------------------------------------- 手甲・脛巻き
def wraps():
    a, b = A([139, 38, 533.]), A([148.5, 29, 446.]); m = 30; zs = np.linspace(0, 1, m); saw = lambda t, j: 3.2+1.8*(((zs[j]*6.2+t/(2*np.pi)) % 1))+.5*np.sin(t*4+j); R = limb(a, b, zs, 26, saw, tilt=4); R[:, 0, 2] += 2.5*np.sin(np.linspace(0, 2*np.pi, 27)*4); V, F, U = grid(R); F = out(V, F); put('tekko', V, F, U, (330, 300), mat='dark', w='fore', mir=True)
    for j, k in ((0, 1), (-1, -1)): e = R[:, j]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.12, e+(c-e)*.34-[0, 0, k*7]], 1); V, F, U = grid(Q); q = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2].sum(); F = F if (q > 0) == (k > 0) else F[:, ::-1]; put(f'tekko_e{k}', V, F, U, (160, 12), mat='darkhem', w='fore', mir=True)
    coil(a, b, [(.10, 1.0, .5), (.16, -1.6, .75), (.80, 1.2, .6), (.88, -.8, .5)], [(.16, .80, 1), (.16, .80, -1)], 4.6, 1.15, 'fore', 'himo_t')
    m = 40; zs2 = np.linspace(0, 1, m); a = np.linspace(0, 2*np.pi, 29); zz = 214-137*zs2; R = np.stack([shin(z, a, 1.6*((zs2[j]*8.4+a/(2*np.pi)) % 1)-.8+.4*np.sin(a*3+j*.7), 5*np.sin(a+.6)) for j, z in enumerate(zz)], 1)
    c_ = R[:-1].mean(0); fl = np.clip((zs2-.93)/.07, 0, 1); R += (R-c_)*(.10*fl)[None, :, None]; th = np.linspace(0, 1, 29); teeth = np.interp((th*9) % 1, [0, .35, .5, 1], [0, 1, .8, 0])*(5+3*np.sin(np.floor(th*9)*2.3)); teeth[-1] = teeth[0]; R[:, -1, 2] -= teeth; R[:, -2, 2] -= teeth*.4      # 破れた裾
    e = R[:, -1]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.09, e+(c-e)*.16+[0, 0, 12]], 1); V, F, U = grid(Q); k = Q.shape[1]; n_ = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); q = V[F].mean(1)-c; F = F if n_[:, 2].sum() < 0 else F[:, ::-1]; put('kyahan_e', V, F, U, (200, 14), mat='darkhem', w='shin', mir=True)
    V, F, U = grid(R); F = out(V, F); put('kyahan', V, F, U, (400, 520), mat='dark', w='shin', mir=True)
    for z, sl in ((203, 1.), (197.5, -1.2), (100, 1.4), (94.5, -1.2), (90, .8)):
        t = np.linspace(0, 2*np.pi, 25); P = shin(z, t, 1.5, sl*np.sin(t+z)); P[-1] = P[0]; V, F, U, L = tube(P, 1.7, 5, cap=False); put('himo_s', V, F, U, (24, 160), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=L/60)
    for z, x, ln in ((200, 1, 20), (97, -1, 17)):      # 結び目の切れ端
        p = shin(z, A([np.pi/2*x+.25]), 1.5)[0]
        for d in (-3, 4): V, F, U, L = tube(spline([p-[2*x, 0, 0], p+[4*x, 1, -3], p+[(6+d)*x, 2, -ln*.55], p+[(5+d)*x, 1, -ln]], 6)[0], [1.8, 2, 2, 1.8, 1.4, .6], 5); put('kire', V, F, U, (24, 60), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.4)


_SZ = [79, 87, 107, 134.5, 168, 197, 230]      # 脚絆の輪郭（設定画の正面と横から）
def shin(z, a, off=0., dz=0.):
    f = lambda v: float(np.interp(z, _SZ, v)); x0, x1 = f([62, 64, 61.8, 55.7, 47.3, 44.6, 44]), f([107, 104.9, 105.9, 106.6, 108.6, 109.3, 110]); u0, u1 = f([18.5, 20.5, 19.5, 12.7, 7.6, 4.2, 4]), f([64.5, 61.8, 61.8, 65.9, 70, 67.9, 68])
    xc, rx, uc, ru = (x0+x1)/2, (x1-x0)/2, (u0+u1)/2, (u1-u0)/2; yc = (uc-.39*xc)/.92; ry = np.sqrt(max(ru**2-(.39*rx)**2, 60))/.92; return np.stack([xc+(rx+off)*np.sin(a), yc-(ry+off)*np.cos(a), np.full(len(a), float(z))+dz], 1)


FO, FD, FT = A([79., 47, 0]), A([.28, -.96, 0]), A([.96, .28, 0])      # 足の座標：かかとの後ろ端、つま先の向き、外側の向き
def build_feet():
    """足袋・草履・紐。設定画：甲がなだらかに下がり、親指側が長い。鼻緒も紐も縄"""
    from sculpt import Field, clean
    from scipy import ndimage as ndi
    f = Field((42, -108, -2), (152, 62, 124), 1.5); ks = [4, 7, 13, 22, 36, 55, 75, 94, 108, 119, 128, 134, 138]
    W_, T_, H_ = [pchip(ks, v) for v in ([2, 10, 16, 18.8, 19.5, 19.8, 21.8, 24.6, 25.2, 24.4, 21.8, 17, 4], [0, 0, 0, 0, .4, 1., 1.6, 1.6, .8, -.6, -2.6, -4.6, -6], [16, 27, 40, 52, 58, 54, 45, 36, 30.5, 27, 23.5, 20, 13])]
    def foot(x, y, z):
        dx, dy = x-FO[0], y-FO[1]; q = dx*FD[0]+dy*FD[1]; t = dx*FT[0]+dy*FT[1]; sc = np.clip(q, 4, 138); w = W_(sc); h = H_(sc); tt = (t-T_(sc))/w; up = np.clip((z-14)/np.maximum(h-14, 3), 0, None); lo_ = np.clip((14-z)/7, 0, None)
        tt = tt*(1+.55*np.clip((z-20)/45, 0, 1)*np.clip((95-q)/50, 0, 1))      # 甲は上へ行くほど細い
        k = (np.abs(tt)**2.3+up**2.0+lo_**3)**(1/2.3); d = (k-1)*np.minimum(w, 14); return np.maximum(d, np.maximum(q-138, 4-q))
    f._put(foot, (42, -108, -2), (152, 62, 70), 6); f.cap((84.3, 9, 104), (84.8, 11.5, 62), 17, 20.6, 7, mir=False); f.cap((84.8, 12, 62), (85, 21, 34), 20, 17, 8, mir=False); f.ell((105.5, 13, 52), (4.5, 7, 7), 8, mir=False); f.ell((65, 8, 55), (4.5, 7, 7), 8, mir=False)
    g = np.meshgrid(*[f.lo[i]+f.h*np.arange(f.n[i]) for i in range(3)], indexing='ij', sparse=True); dx, dy = g[0]-FO[0], g[1]-FO[1]; q, t = dx*FD[0]+dy*FD[1], dx*FT[0]+dy*FT[1]; f.f += 7.5*np.exp(-((t+7+.05*(q-110))/1.7)**2)*np.clip((q-107)/8, 0, 1); f.f = np.maximum(np.maximum(f.f, 8.6-g[2]), g[2]-96); f.f = ndi.gaussian_filter(f.f, .6)
    v, fa = clean(*f.mesh(.3), 300); put('tabi', v, fa, np.zeros((len(v), 2)), (360, 360), mat='tabi', w='foot', mir=True, smart=True)
    at = lambda p: ndi.map_coordinates(f.f, ((p-f.lo)/f.h).T, order=1, mode='nearest')
    def on_(q, off):
        """足の面から off だけ外へ"""
        q = A(q, float).copy()
        for _ in range(7): g_ = np.stack([at(q+e)-at(q-e) for e in np.eye(3)*1.5], 1); g_ = nz(g_); q += g_*np.clip(off-at(q), -6, 6)[:, None]; q[:, 2] = np.maximum(q[:, 2], 8.5)
        return q
    st = lambda q, t, z: FO+FD*q+FT*t+A([0, 0, z])
    def cord(nm, pts, rad, n, w='foot', keep=(), smooth=1):
        P = spline(pts, n)[0]; Q = on_(P, rad*.55); m_ = np.ones(n); m_[list(keep)] = 0; Q = P+(Q-P)*m_[:, None]; Q[1:-1] = (Q[:-2]+4*Q[1:-1]+Q[2:])/6; V, F, U, L = tube(Q, rad, 6); put(nm, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/45)
    # 草履
    t = np.linspace(0, 2*np.pi, 41); q = 70.5-72.5*np.cos(t); sc = np.clip(q, 4.2, 137.8); wo = np.interp(q, [-2, 2, 10, 24, 50, 75, 98, 112, 124, 134, 140, 143], [0, 11, 18.5, 22.3, 22.6, 24.4, 28, 28.6, 26.6, 20.5, 12.5, 0]); L = np.stack([st(a, float(T_(b_))+np.sign(np.sin(u_))*w_, 0)[:2] for a, b_, u_, w_ in zip(q, sc, t, wo)]); L[-1] = L[0]
    c = L[:-1].mean(0); P = np.stack([np.c_[c+(L-c)*k, np.full(41, z)] for z, k in ((0, .0), (0, .955), (1.8, .99), (4.5, 1.), (7.4, .99), (9., .95), (9., .0))], 1); V, F, U = grid(P); F = out(V, F); put('zori', V, F, U, (420, 80), mat='zori', tex='extra', w='foot', mir=True)
    tp = st(109, -7, 31)      # 鼻緒：指の股から、甲の両脇へ
    cord('hanao', [tp, st(103, 3, 35), st(90, 15, 32), st(77, 22, 20), st(69, 24, 9.5)], 2.9, 11); cord('hanao', [tp, st(103, -14, 33), st(92, -19, 26), st(80, -21, 17), st(72, -22, 9.5)], 2.9, 10)
    V, F, U, l_ = tube(spline([tp+[0, 0, 2.5], st(113, -7.2, 24), st(113, -7.2, 9)], 5)[0], 2.9, 6); put('hanao', V, F, U, (24, 160), mat='cord', tex='extra', w='foot', mir=True, share='cord', rep=l_/45)
    kn = st(47, -2.5, 68)      # 足首の前の結び目
    for sg in (1, -1):
        e = 22.5 if sg > 0 else -20.5; cord('chi', [st(64, e, 9), st(62, e, 19), st(58, e*.99, 23.5), st(54, e*.98, 19), st(52, e*.97, 9)], 2.1, 9)      # 乳（わきの輪）
        cord('himo', [kn, st(52, sg*10, 57), st(56, sg*18, 40), st(59, e, 22)], 2., 8); cord('himo', [kn, st(46, sg*15, 55), st(48, sg*19, 38), st(55, e, 21)], 1.8, 8)
        cord('himo', [st(57, e, 21), st(40, sg*20.5, 26), st(20, sg*17, 38), st(8, sg*5, 46), st(9, -sg*7, 52), st(20, -sg*17, 60), st(33, -sg*20, 66)], 2., 15)
    a = np.linspace(0, 2*np.pi, 21)
    for z, rad in ((66.5, 2.2), (70.5, 2.1)): Q = np.stack([84.7+24*np.sin(a), 12-24*np.cos(a), z+1.1*np.sin(a*2+z)], 1); Q = on_(Q, 1.3); Q[:, 2] = z+1.1*np.sin(a*2+z); Q[-1] = Q[0]; V, F, U, L_ = tube(Q, rad, 6, cap=False); put('himo_a', V, F, U, (24, 160), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=L_/45)
    kq = on_(A([kn]), 2.)[0]; V, F, U = lathe([(.1, -5), (4.4, -3.8), (5.6, 0), (4.4, 3.8), (.1, 5)], 8, kq, nz(A([.6, -1, .2]))); put('himo_k', V, F, U, (24, 24), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.3)


def coil(a, b, rings, cross, off, r, w, name):
    """紐：輪と、たすき掛け"""
    d = nz(b-a); x = nz(np.cross(d, [0, 1., 0])); y = np.cross(d, x)
    for q, sl, _ in rings:
        t = np.linspace(0, 2*np.pi, 21); D = x*np.cos(t)[:, None]+y*np.sin(t)[:, None]; P = cast(a+(b-a)*q+d*(sl*np.sin(t+1))[:, None], D, off, far=60, inner=True); V, F, U, L = tube(P, r, 5, cap=False); put(name, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/60)
    for q0, q1, sg in cross:
        n = 40; q = np.linspace(q0, q1, n); t = sg*(np.linspace(0, 2*np.pi*1.5, n))+1.; D = x*np.cos(t)[:, None]+y*np.sin(t)[:, None]; P = cast(a+(b-a)*q[:, None], D, off+.3*sg, far=60, inner=True); V, F, U, L = tube(P, r*.9, 5); put(name, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/60)


def clothes():
    PARTS.clear(); V, F, (n, m) = hakama(); U = np.stack(np.meshgrid(np.arange(n)/n, np.linspace(0, 1, m), indexing='ij'), -1).reshape(-1, 2)
    P = V.reshape(n, m, 3); P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); U = arc(P); F = out(V, F); k = V[:, 2] > 330; V[k] = push(V[k], 2.2); V[:, 0] = np.maximum(V[:, 0], 0); put('hakama', V, F, U, (900, 640), mat='dark', w='hakama', mir=True)
    e = P[:, -1]; c = e[:-1].mean(0); R = np.stack([e, e+(c-e)*.10-[0, 0, 1], e+(c-e)*.25+[0, 0, 5]], 1); V, F, U = grid(R); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('hakama_e', V, F, U, (300, 14), mat='darkhem', w='hakama', mir=True)
    build_torso(); build_sleeves(); build_collar(); build_tasuki(); build_obi(); wraps(); build_feet(); build_head(); build_hair(); return PARTS


# ================================================================ 顔布・紐・髪
def build_head():
    n, m = 27, 25; u = np.linspace(-1, 1, n); t = np.r_[np.linspace(0, .13, 6), np.linspace(.13, 1, 20)[1:]]; UU, T = np.meshgrid(u, t, indexing='ij'); X = UU*(38.5+1.5*T)-.5
    Y = -86.5-2.5*T+37*np.abs(UU)**3.4*(1-.14*T)-2.6*np.sin(X*.09+T*1.5)*T**.7-1.1*np.sin(X*.23+1)*T; top = np.clip((.10-T)/.10, 0, 1); Y = Y-3.2*top**1.4-(1.2+.8*np.sin(X*.55))*top*(1-top)*2+5.5*ss(T, .24, .03)*(1-np.abs(UU)**3); Z = 864+4.*np.abs(UU)**2*(1-T)+1.0*np.sin(X*.09+1)*top-T*(120+1.3*np.sin(X*.13+1)+.7*np.sin(X*.37)-3.2*np.exp(-((X-24)/1.8)**2)); P = np.stack([X, Y, Z], -1)
    V, F, U = grid(P, flip=True); V = push(V, 3., 8); P = V.reshape(P.shape); put('cloth', V, F, U, (340, 505), w='cloth'); Q = P+A([0, 2., 0]); V, F, U = grid(Q[::2, ::2]); put('cloth_b', V, F, U, (60, 80), mat='inner', w='cloth')
    for i in (0, -1): V, F, U = grid(np.stack([P[i], Q[i]]), flip=i == -1); put(f'cloth_e{i}', V, F, U, (8, 60), mat='hem', w='cloth')
    # 布の上の端は折り返して、額にぴったり付ける。上から顔をのぞけない
    e = P[:, 0]; Lp = [e, e+[0, 1.2, 1.6]]; f = np.stack([np.where(np.abs(e[:, 0]) > 34, e[:, 0]*.93, e[:, 0]), np.full(n, -30.), e[:, 2]+4.], 1); yy = np.arange(-95, -25, .5)
    for i in range(n): d_ = _sd.at(np.c_[np.full(len(yy), f[i, 0]), yy, np.full(len(yy), f[i, 2])]); j_ = np.flatnonzero(d_ < -1.5); f[i, 1] = yy[j_[0]] if len(j_) else -34
    Lp += [Lp[1]*(1-q)+f*q+[0, 0, 1.6*np.sin(q*np.pi)] for q in (.35, .7, 1.)]; V, F, U = grid(np.stack(Lp, 1)); F = F if np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2].sum() > 0 else F[:, ::-1]; put('cloth_t', V, F, U, (200, 30), w='cloth')
    V, F, U = grid(np.stack([P[:, -1], Q[:, -1]], 1), flip=True); put('cloth_e2', V, F, U, (60, 8), mat='hem', w='cloth')
    from scipy.spatial import ConvexHull
    a = np.linspace(0, 2*np.pi, 90, False); hp = np.c_[np.sin(a)*(51.6+1.6*np.cos(a)), -26-62*np.cos(a)*np.where(np.cos(a) > 0, .92, .89)]; xc = np.linspace(-39, 39, 25); hp = np.r_[hp, np.c_[xc-.5, -84.5+33*np.abs(xc/39)**3.4]]; h = hp[ConvexHull(hp).vertices]; h = np.roll(h, -np.argmax(h[:, 1]), 0); h = np.r_[h, h[:1]]; l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(h, axis=0), axis=1))]; t = np.linspace(0, l[-1], 57); x, y = [np.interp(t, l, h[:, i]) for i in (0, 1)]; x[1:-1], y[1:-1] = [(q[:-2]+2*q[1:-1]+q[2:])/4 for q in (x, y)]; z = 856+10.5*(y+88)/124+1.2*np.sin(t/l[-1]*4*np.pi)
    for dz, r_ in ((0, 2.0), (3.6, 1.7)): V, F, U, L = tube(np.stack([x, y, z+dz], 1), r_, 6, cap=False); put('kao_h', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='kaocord', rep=L/60)
    V, F, U = lathe([(.1, -4.5), (4, -3.6), (5, 0), (4, 3.6), (.1, 4.5)], 8, (0, 37, 872), (1, 0, .1)); put('kao_k', V, F, U, (24, 24), mat='cord', tex='extra', w='head', share='cord', rep=.3)
    for q in ([(0, 37.5, 868.5), (-3, 43, 875), (0, 47, 877), (3, 43, 873), (0, 36.5, 867.5)], [(-1, 38.5, 866.5), (-7, 42, 855), (-12, 43.5, 843), (-14, 43.5, 836)], [(1, 38.5, 866.5), (7, 42, 856), (12, 43.5, 844), (14, 43.5, 837)], [(-1, 39.5, 866.5), (-5, 43, 852), (-8, 45, 837), (-11, 45, 824)], [(1, 39.5, 866.5), (5, 43, 851), (8, 45, 836), (10, 45, 822)]): V, F, U, L = tube(spline(q, 9)[0], 1.7, 5); put('kao_t', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='kaocord', rep=L/60)


def hairline(k):
    """生え際の高さ（頭のてっぺんからの角度）。k: 正面0 → 後ろπ。真っすぐな縁にせず、細かく揺らす"""
    k = np.asarray(k, float); return np.interp(k, [0, .35, .7, 1.0, 1.2, 1.45, 1.62, 1.8, 2.1, 3.2], [.93, .97, 1.14, 1.40, 1.44, 1.38, 1.36, 1.62, 2.00, 2.20])+.022*np.sin(k*23)+.014*np.sin(k*51+1)
def hair_depth(P):
    """生え際からの深さ（正: 髪の中、負: 肌の側）"""
    d = (P-A([0, -26, 838.]))/A([49., 57., 67.5]); d = d/np.linalg.norm(d, axis=1, keepdims=True); return hairline(np.abs(np.arctan2(d[:, 0], -d[:, 1])))-np.arccos(np.clip(d[:, 2], -1, 1))
def side_x(y, z, off=1.):
    """頭の横で、肌のいちばん外の x"""
    x = np.arange(62, 12, -.5); d = _sd.at(np.c_[x, np.full(len(x), y), np.full(len(x), z)]); i = np.flatnonzero(d < off); return x[i[0]] if len(i) else 12.


def build_hair(loose=False):
    """loose: 結ばずに背中へ下ろした髪"""
    rg = np.random.default_rng(11); c0 = A([0, -26, 838.]); R0 = A([49., 58.5, 67.5]); TIE = A([0, 32., 798.]); TD = nz(A([0, .90, -.436])); TU = A([0, .436, .90])      # 結び目の場所と、髪が抜けていく向き
    def shell_(b, q, r=1.): return c0+A([np.sin(q)*np.sin(b)*R0[0], -np.sin(q)*np.cos(b)*57., np.cos(q)*R0[2]])*r
    a = np.linspace(0, 2*np.pi, 41); G = np.zeros((41, 13, 3))
    for i, b in enumerate(a): k = abs((b+np.pi) % (2*np.pi)-np.pi); G[i] = [shell_(b, q, .985) for q in np.linspace(0, hairline(k)-.10, 13)]
    V, F, U = grid(G); F = out(V, F); e = np.tile(np.linspace(0, 1, 13), 41); D_ = _sd.at(V); sink = np.clip(D_-2.6+2.2*np.clip((e-.75)/.25, 0, 1), 0, 14); V = V-_sd.grad(V, 4.)*sink[:, None]; V = push(V, .5, 6); put('hair_cap', V, F, U, (256, 256), mat='hair', w='head', share='hair')
    def lock(P, w, th, side, bone, m=9, taper=.6, surf=False, wave=0., tip=.03, root=.6):
        C, L = spline(P, m); q = np.linspace(0, 1, m); T = nz(np.gradient(C, axis=0)); S = np.cross(nz((C-c0)/R0**2), T) if surf else side-(T*side).sum(1, keepdims=True)*T; S = nz(S); C = C+S*(wave*np.sin(q*6.3+rg.random()*6)*q)[:, None]; N = np.cross(T, S); ww = w*np.interp(q, [0, .10, taper, 1], [root, 1, .9, tip])
        O = nz((C-c0)/R0**2) if surf else N*0; dp = O*(ww**2/80)[:, None]; R = np.stack([C-S*ww[:, None]-dp, C+(O if surf else N)*(ww*th*(.6 if surf else 1))[:, None], C+S*ww[:, None]-dp]+([] if surf else [C-N*(ww*th*.5)[:, None], C-S*ww[:, None]])); V, F, U = grid(R); tc = O[F % m].mean(1) if surf else V[F].mean(1)-C[F % m].mean(1)
        F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*tc).sum() > 0 else F[:, ::-1]; o = rg.integers(0, 4)/4; U = np.c_[o+.01+U[:, 0]*.23, U[:, 1]]; put('lock', V, F, U, (256, 256), mat='hair', w=bone, share='hair')
    def snap(Q, off):
        """肌の上へ吸いつける"""
        Q = Q.copy()
        for _ in range(8): Q += _sd.grad(Q, 4.)*np.clip(off-_sd.at(Q), -5, 5)[:, None]
        return Q
    def gather(Q, o):
        """毛の終わりを、結び紐の輪の中へなめらかに通す。o: 輪の中での位置の向き"""
        o = nz(o)*rg.uniform(4.5, 7.6); e = TIE+A([o[0], 0, 0])+TU*o[2]; n = len(Q); Q = Q.copy(); Q[-1] = e+TD*2; Q[-2] = Q[-2]*.35+(e-TD*9+TU*1.5)*.65; Q[-3] = Q[-3]*.8+(e-TD*20+TU*8)*.2; return Q
    def back(b, q, r0, r1, sway=0.):
        """生え際から頭の丸みに沿って、結び目まで"""
        p = nz((shell_(b, q)-c0)/R0); r1 = r1-.03*(abs(b) < .15); e = nz((TIE-c0)/R0); om = np.arccos(np.clip(p @ e, -1, 1)); t = np.linspace(0, 1, 7); v = (np.sin((1-t)*om)[:, None]*p+np.sin(t*om)[:, None]*e)/np.sin(om); up = np.sin(t*np.pi)[:, None]*A([np.sign(b)*.10*(abs(b) > .9), 0, .16*(abs(b) > .8)])*(abs(b) < 2.2); v = nz(v+up); r = np.interp(t, [0, .2, .75, 1], [r0, r1, r1*.985, .97]); Q = c0+v*R0*r[:, None]; Sk = snap(Q, .6); Q = Q+(Sk-Q)*np.array([1, .62, .25, 0, 0, 0, 0])[:, None]; return gather(Q, A([np.sign(b)*np.sin(min(abs(b), 3.0)), 0, -.55-.45*(abs(b) > 2)]))
    def comb(lm, r1, start=0., lc=None, end=1., lift=0., part=.13, wv=0.):
        """前の生え際から、頭の上を櫛で梳いたように後ろの結び目へ。lm: 真ん中からの横の角度"""
        ph = np.radians(np.arange(0, 150, 1.)); g = lambda l, f: c0+np.stack([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1)*A([49., 57., 67.5]); q = g(np.full(len(ph), lm), ph); k = np.flatnonzero(hair_depth(q) > start); f0 = ph[k[0]] if len(k) else 1.2
        t = np.linspace(0, end, 9); f = f0+(np.radians(207)-f0)*t; sd_ = np.sign(lm) if abs(lm) > .02 else 1.; l = lm*np.interp(t, [0, .3, .55, .8, 1], [1, 1.04, .96, .55, .07])+sd_*part*np.exp(-(lm/.45)**2)*np.interp(t, [0, .12, .35, .6, .85, 1], [0, .55, 1, .8, .2, 0]); puff = .026*np.exp(-((abs(lm)-.75)/.6)**2)*np.interp(t, [0, .15, .4, .7, 1], [0, .8, 1, .4, 0]); l = l+((lc-lm)*.75*np.exp(-((t-.5)/.26)**2) if lc is not None else 0)+wv*np.sin(t*7+lm*9)*t*(1-t)*4; rr = np.interp(t, [0, .12, .3, .8, 1], [.975 if start < .06 else 1.01, .5+.5*r1, r1, r1*.995, .985])+puff+.05*np.interp(t, [0, .05, .12, .22, .42], [0, .65, 1, .7, 0])*np.exp(-(lm/.95)**4)+lift*np.clip((t/end-.55)/.45, 0, 1)**1.6; P = c0+(g(l, f)-c0)*rr[:, None]; Sk = snap(P, .6); P = P+(Sk-P)*np.array([1, .4, .06, 0, 0, 0, 0, 0, 0])[:, None]*(start < .06); return P if end < 1 else gather(P, A([np.sin(lm), 0, .25+.75*np.cos(lm)]))
    if loose:
        def fall(lm, r1, start, ze, sp=1.08, wv=0., out_=0.):
            """前の生え際から頭の上を越えて、首の後ろへまっすぐ落ちる"""
            ph = np.radians(np.arange(0, 175, 1.)); g = lambda l, f: c0+np.stack([np.sin(l)*np.ones_like(f), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1)*A([49., 57., 67.5]); k = np.flatnonzero(hair_depth(g(lm, ph)) > start); f0 = ph[k[0]] if len(k) else 1.2; t = np.linspace(0, 1, 8); f = f0+(np.radians(188)-f0)*t; l = lm*np.interp(t, [0, .3, .6, 1], [1, 1.02, .98, .92])+.11*np.sign(lm)*np.exp(-(lm/.45)**2)*np.sin(t*np.pi); r = np.interp(t, [0, .12, .3, 1], [.99, .5+.5*r1, r1, r1])
            P = c0+(np.stack([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)], -1))*A([49., 58.5, 67.5])*r[:, None]; P = P+(snap(P, .6)-P)*np.array([1, .4, .06, 0, 0, 0, 0, 0])[:, None]*(start < .06); e = P[-1]; q = np.linspace(0, 1, 6)[1:]; D = np.stack([e[0]*(1+(sp-1)*q)+wv*np.sin(q*4+lm*7)*q, e[1]+(2+out_)*q-9*q*q*(abs(lm) < .9), e[2]+(ze-e[2])*q], -1); return np.r_[P, D]
        for i, lm in enumerate(np.linspace(-1.36, 1.36, 27)): lock(fall(lm, 1.012, .09 if abs(lm) < .85 else 0., 772-10*np.cos(lm*1.3)-24*np.exp(-(lm/.6)**2)+rg.uniform(-5, 5)), rg.uniform(6.4, 7.6), .30, None, 'loose', 15, .72, True, tip=.08, root=.12)      # 地になる毛（短め）
        for lay, n_, r1, zb in ((0, 15, 1.028, 744), (1, 12, 1.045, 758)):      # 房。根元は広く、先で一本に寄る
            for ci, lc in enumerate(np.linspace(-1.34, 1.34, n_)+rg.uniform(-.05, .05, n_)):
                mid = np.cos(lc*1.15); ze = zb-32*max(mid, 0)**1.5+rg.uniform(-13, 13); wv = rg.uniform(-4.5, 4.5); sp = rg.uniform(1.0, 1.16)+.10*abs(np.sin(lc)); ou = rg.uniform(0, 7); tipx = None; ph, am = rg.uniform(0, 6.3), rg.uniform(5, 10)
                for i in range(8):
                    d = rg.uniform(-.11, .11)*(i > 0); P = fall(lc+d, r1-.12*abs(d)+(.010 if i > 4 else 0), rg.uniform(-.02, .05+.06*i), ze+(rg.uniform(-3, 20) if i else 0), sp, wv+rg.uniform(-1.5, 1.5), ou+rg.uniform(-2, 2)); u = np.linspace(0, 1, len(P))
                    if i == 0: tipx = P[-1].copy()
                    P[:, 0] += am*np.cos(lc)*np.sin(u*10+ph)*ss(u, .42, .95); P[:, 1] += am*np.sin(lc)*np.sin(u*10+ph)*ss(u, .42, .95); k = ss(u, .55, 1.)*.88; P[:, 0] += (tipx[0]+rg.uniform(-3, 3)-P[-1, 0])*k; P[:, 1] += (tipx[1]+rg.uniform(-3, 3)-P[-1, 1])*k; e = np.clip((u-.72)/.28, 0, 1)**2; o = nz(A([np.sin(lc), .8*np.cos(lc), 0])); P += o*(e*(4+ou*2.2))[:, None]; P[:, 2] += e*ou*.9      # 先は外へはねる
                    lock(P, (6., 4.8, 3.8, 3., 2.2, 1.5, 1., .8)[i]*rg.uniform(.85, 1.15), .34, None, 'loose', 18, .74 if i < 3 else .5, True, tip=.03, root=.10, wave=1.4+.4*i)
        for sg in (1, -1):      # 横から後ろへ下りて、肩の上ではねる毛
            for lay, nb, w in ((0, 9, 5.2), (1, 12, 3.4), (2, 14, 1.4)):
                for i in range(nb):
                    b = 1.45+1.55*(i+rg.uniform(.1, .9))/nb; q0 = rg.uniform(.95, 1.25); r = 1.03+.02*lay; p = [shell_(sg*b, q, r) for q in (q0, 1.45, 1.75)]; e = p[-1]; ze = 754-18*(b-1.45)/1.55+rg.uniform(-14, 20); fl = rg.uniform(1.0, 1.2); kick = rg.uniform(1, 12)*(lay > 0)
                    lock(p+[A([e[0]*(1+(fl-1)*u)+sg*kick*u**3+sg*3*np.sin(u*5+i), e[1]+(3+kick*.4)*u*np.sign(e[1]-5), e[2]+(ze-e[2])*u]) for u in (.3, .55, .8, 1.)], w*rg.uniform(.85, 1.15), .33, None, 'loose', 14, .5, True, tip=.03, root=.15, wave=1.8)
        for i in range(16):      # 輪郭から浮く細い毛
            lm = rg.uniform(-1.3, 1.3); lock(fall(lm, 1.06+rg.uniform(0, .04), rg.uniform(.07, .5), 752+rg.uniform(-26, 26), 1.12, rg.uniform(-9, 9), rg.uniform(2, 12)), rg.uniform(.45, .85), .6, None, 'loose', 16, .5, True, tip=.1, root=.2, wave=3.)
    for lm in np.linspace(-1.41, 1.41, 0 if loose else 29): lock(comb(lm, 1.012+rg.uniform(-.006, .006), .09 if abs(lm) < .85 else 0., part=0), rg.uniform(6.2, 7.4), .30, None, 'head', 11, .72, True, tip=.45, root=.12)      # 地になる毛
    cl = [] if loose else np.r_[np.linspace(-1.36, -.12, 8), np.linspace(.12, 1.36, 8)]+rg.uniform(-.035, .035, 16)
    for ci, lc in enumerate(cl):      # 太い束。束の真ん中が高く、束と束の間は溝になる
        h = 1.032+rg.uniform(-.008, .008); wv = rg.uniform(-.035, .035)
        for i in (0, 1, 3, 5, 6):
            d = rg.uniform(-.085, .085) if i else 0.; w = (5.6, 4.4, 3.6, 2.8, 2., 1.4, .9, .7)[i]*rg.uniform(.85, 1.15); cut = i in (2, 4, 5) or rg.random() < .2; e = rg.uniform(.50, .88) if cut else 1.; lock(comb(lc+d, h-.20*abs(d)+(.012 if i > 3 else 0), rg.uniform(-.02, .05+.05*i), lc, e, rg.uniform(.0, .028) if cut else 0., wv=wv+rg.uniform(-.012, .012)), w, .32, None, 'head', 12, .5 if cut else .72, True, tip=.03 if cut else .4, root=.10, wave=.8+.2*i)
    # 分け目から左右へ弧を描いて、こめかみの上を通り、縄の下を後ろへ流れる毛
    def sweep(sg, s0, dr, r, end, wv):
        f0 = np.radians(37+38*s0); x0 = .035+.05*dr; f1 = np.radians(25+76*s0+6*dr); l1 = np.radians(66-20*s0); f2 = np.radians(64+74*s0+8*dr); l2 = np.radians(80-34*s0); f3 = np.radians(150+22*s0); l3 = np.radians(70-34*s0)
        g = lambda l, f: A([np.sin(l), -np.cos(l)*np.cos(f), np.cos(l)*np.sin(f)]); K = [g(x0, f0), g(.36, f0-.02), g(np.radians(44-14*s0), f0*.48+f1*.52), g(l1, f1*.75+f2*.25), g(l2, f2), g((l2+l3)/2+.05, (f2+f3)/2), g(l3, f3)]
        C, _ = spline(np.stack(K), 11); C = nz(C); t = np.linspace(0, 1, 11); C = C[:]; rr = np.interp(t, [0, .10, .24, .5, .8, 1], [1.0, r+.035, r+.055, r+.02, r, .99])+wv*np.sin(t*8+s0*20)*t*(1-t)+.15*np.clip(-C[:, 1], 0, 1)**1.5*np.interp(t, [0, .06, .16, 1], [0, .5, 1, 1])*np.clip(C[:, 2]*2.2, 0, 1)
        P = c0+C*A([sg*49., 57., 67.5])*rr[:, None]; n = max(5, int(round(11*end))); return P[:n]
    for sg in (1, -1):
        for ci in range(8):
            s0 = (ci+rg.uniform(.3, .7))/8; r = 1.045+rg.uniform(-.006, .010)
            for i in range(7):
                dr = rg.uniform(-1, 1)*.55 if i else 0.; end = rg.uniform(.55, .85) if i in (2, 4, 6) else 1.; lock(sweep(sg, min(1, max(0, s0+dr*.05)), dr, r-.018*abs(dr)+(.012 if i > 3 else 0), end, rg.uniform(-.03, .03)), (6.4, 5., 4., 3., 2., 1.3, .8)[i]*rg.uniform(.85, 1.15), .34, None, 'head', 13, .6, True, tip=.05 if end < 1 else .3, root=.12, wave=.8+.15*i)
    for i in range(18):      # うなじ：結び目の下と両脇から、襟へ落ちる毛
        for lay, w in ((0, 5.2), (1, 2.6), (2, 1.2)):
            b = np.radians(-74+148*(i+rg.uniform(.1, .9))/18); D = A([np.sin(b), np.cos(b)*.95, 0]); z0, z1 = 822-6*np.cos(b)+rg.uniform(-3, 3), 770-5*abs(np.sin(b))+rg.uniform(-8, 9)-(4 if lay == 2 else 0); Q = np.stack([A([0, -8, z])+D*27 for z in np.linspace(z0, z1, 5)]); Q = snap(Q, 1.); Q = Q+D*(np.array([1.6, 3.4, 4.6, 6.4, 9.+rg.uniform(-1, 3.5)])+1.1*lay)[:, None]; lock(Q, w*rg.uniform(.85, 1.15), .3, A([np.cos(b), -np.sin(b), 0]), 'head', 7, .55, False, wave=1., tip=.03, root=.35)
    for i in range(0 if loose else 12):      # 輪郭から浮く細い毛
        lm = rg.uniform(-1.3, 1.3); lock(comb(lm, 1.048+rg.uniform(0, .035), rg.uniform(.07, .4), None, rg.uniform(.45, .95), rg.uniform(.02, .07), wv=rg.uniform(-.12, .12)), rg.uniform(.45, .85), .6, None, 'head', 11, .5, True, tip=.1, root=.2, wave=2.)
    for lay, nb, w0, w1, r1 in ((0, 9, 7, 8.5, 1.03), (1, 11, 3.5, 5.5, 1.05), (2, 8, 1.2, 2.2, 1.065))*(not loose):      # うなじから結び目へ
        for b in np.concatenate([np.linspace(1.84, 2.95, nb), -np.linspace(1.84, 2.95, nb)])+rg.uniform(-.04, .04, 2*nb)*(lay > 0): k = abs(b); lock(back(b, min(hairline(k)*(1-.02*lay)-(.08*rg.random() if lay else 0), 1.30 if 1.3 < k < 1.85 else 9), .97, r1+rg.uniform(-.008, .01)), rg.uniform(w0, w1), .30, None, 'head', 8, .72, True, tip=.35, root=.12)
    for dz in (-3.2, 0, 3.2)*(not loose): t = np.linspace(0, 2*np.pi, 17); V, F, U, L = tube(TIE+TD*(dz+.7*np.sin(t+dz))[:, None]+A([1, 0, 0])*(9.4*np.cos(t))[:, None]+TU*(9.*np.sin(t))[:, None], 1.9, 6, cap=False); put('yui', V, F, U, (24, 160), mat='cord', tex='extra', w='head', share='yuicord', rep=L/60)
    for lay, nb, w0, w1 in ((0, 9, 7.5, 9.5), (1, 13, 4.5, 6.5), (2, 12, 1.4, 2.6))*(not loose):      # 尻尾
        for i in range(nb):
            t = 2*np.pi*(i+rg.random()*.5)/nb; f = (.55, 1., 1.35)[lay]*rg.uniform(.8, 1.2); x, y = np.cos(t)*f, np.sin(t)*f; L = rg.uniform(66, 88) if lay < 2 else rg.uniform(54, 96); o = A([x, y*.8, 0]); o = A([x, 0, 0])+TU*y; q_ = A([x, y*.8, 0]); lock([TIE-TD*7+o*4.5, TIE+o*6.2, TIE+TD*11+o*10.5, TIE+A([0, 27, -20])+(o+q_)*(8.8, 8.4, 7.4)[lay], TIE+A([0, 40, -L*.56])+q_*((15, 20, 17)[lay]), TIE+q_*((6, 9, 13)[lay])+[rg.uniform(-7, 7), 48+rg.uniform(-10, 18), -L*.97]], rg.uniform(w0, w1)*1.18, .42, nz(A([-y, x, 0.])), 'hair', 12, .42, wave=2.4)
    for sg in (1, -1):      # 生え際から、顔布の両脇へ落ちる長い毛
        def fy(x, z, off):      # 前から見た位置 → 頭と布の外側の奥行き
            a_ = 1.08+off/60; q = 1-(x/(49*a_))**2-(max(z-838, 0)/(67.5*a_))**2; y = -26-57*a_*np.sqrt(max(q, .02)); c = -86.5+37*min(1, abs(x)/39)**3.4-3-off*.5; w_ = 1-ss(abs(x), 35.5, 42); return y+(min(y, c)-y)*w_ if z < 872 else y
        # 設定画の正面で測った線（x, z）。分け目から額の上を越え、こめかみの脇へ落ちる
        FR = [([(3, 883), (11, 887), (20, 880), (25, 866), (26, 850), (24, 829)], 2.6, 4, 2.5),
              ([(3, 885), (14, 889), (27, 881), (34, 864), (37, 845), (41, 822)], 4.6, 6, 3.),
              ([(3, 890), (18, 893), (32, 882), (39, 864), (44, 842), (50, 812)], 6.5, 7, 3.),
              ([(4, 896), (22, 897), (38, 884), (46, 864), (49, 838), (57, 803)], 7., 6, 5.),
              ([(36, 872), (43, 862), (45, 842), (43, 828), (43, 816), (45, 800)], 4.4, 5, 1.)]
        for Pt, w0, nn, sp in FR:
            Pt = A(Pt, float); Pt = Pt+rg.uniform(-1.2, 1.2, Pt.shape)*[[0, 0], [1, 1], [1, 1], [1, 1], [.7, 1], [.8, 3]]
            for i in range(nn):
                o = rg.uniform(-1, 1)*(i > 0); k = np.linspace(0, 1, 6); Q = Pt+np.c_[o*w0*.62*np.interp(k, [0, .3, .7, 1], [.3, 1, .8, 1.3]), -o*w0*.5*np.interp(k, [0, .3, .6, 1], [.5, 1, .3, 0])]; cut = 1. if i < 2 else rg.uniform(.72, 1.05); e = Q[-1]*cut+Q[-2]*(1-cut) if cut < 1 else Q[-1]+(Q[-1]-Q[-2])*(cut-1); Q[-1] = e+[rg.uniform(-1, 5)*(i > 1), 0]
                P = [(sg*x, fy(x, z, (sp+.5*i)*np.interp(m_, [0, 1, 2, 5], [.0, .7, 1, 1.])), z) for m_, (x, z) in enumerate(Q)]; P[0] = tuple(snap(A([P[0]]), .3)[0]); lock(P, (w0*.62, w0*.42, w0*.30, w0*.22, 1.1, .75, .5)[i], .40, A([1., .3*sg, -.25]), 'hairs', 14, .50, wave=.6+.25*i, tip=.02, root=.35)
        # もみあげ：耳の前の肌から生え、顎へ向かって細くなる
        def onskin(pts, lift):
            Q, px = [], None
            for n_, (y, z) in enumerate(pts): x = side_x(y, z, .8)+lift*min(1, n_/2); x = x if px is None else max(x, px-3.2); px = x; Q.append((sg*x, y, z))
            return Q
        for lay, nb, w in ((0, 7, 4.2), (1, 8, 2.6), (2, 8, 1.1)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = -58+21*t; z0 = 872-6*t+rg.uniform(-3, 3); zb = (802-10*np.sin(t*np.pi)+16*(1-t))+rg.uniform(-5, 7)-(8 if lay == 2 else 0); y1 = -48+11.5*t+rg.uniform(-2, 2); f = np.array([0, .22, .5, .78, 1.])
                lock(onskin([(y0+(y1-y0)*a**.8+1.5*np.sin(a*3), z0+(zb-z0)*a) for a in f], .5+.9*lay), w*rg.uniform(.85, 1.15), .28, None, 'head', 9, .5, True, wave=.8, tip=.02, root=.25)
        # 耳の上：こめかみから耳のふちにかぶさって、耳の後ろへ流れる毛。地肌を残さない
        for lay, nb, w in ((0, 8, 5.4), (1, 9, 3.4), (2, 8, 1.4)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = -50+20*t; z0 = 879-8*t+rg.uniform(-2, 2); ov = 856-5*t+rg.uniform(-1.5, 1.5); en = 826-26*t+rg.uniform(-6, 6)
                Q = onskin([(y0, z0), (-39+7*t, ov+9), (-25+7*t, ov+4), (-9+7*t, ov-1), (1+8*t, (ov+en)/2-1), (5+8*t+rg.uniform(-3, 4), en)], 1.6+1.1*lay); lock(Q, w*rg.uniform(.85, 1.15), .32, None, 'head', 11, .6, True, wave=1., tip=.03, root=.2)
        # 耳の後ろから首すじへ落ちる毛
        for lay, nb, w in ((0, 7, 5.), (1, 9, 3.2), (2, 9, 1.4)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = -10+27*t; z0 = 856-rg.uniform(0, 6); zb = 776-10*np.sin(t*3)+rg.uniform(-7, 8); y1 = -8+24*t+rg.uniform(-3, 3); f = np.array([0, .25, .5, .78, 1.])
                Q = onskin([(y0+(y1-y0)*a, z0+(zb-z0)*a) for a in f], 1.2+1.1*lay); fl = rg.uniform(3, 13)*(1 if lay else .6); Q = [(x+sg*fl*g, y, z) for (x, y, z), g in zip(Q, (0, .10, .32, .65, 1.))]; Q[-1] = (Q[-1][0]+sg*rg.uniform(0, 5), Q[-1][1]+rg.uniform(-3, 5), Q[-1][2]); lock(Q, w*rg.uniform(.85, 1.15), .3, None, 'head', 9, .55, True, wave=1., tip=.02, root=.3)
        for i in range(15):      # 耳の後ろから外へはねる、ほつれ毛
            t = rg.random(); z0 = rg.uniform(834, 858); y0 = -4+22*t; zb = rg.uniform(764, 822); fl = rg.uniform(7, 19); x0 = side_x(y0, z0, .8)+2; k = np.linspace(0, 1, 5); y1 = y0+rg.uniform(-6, 8); kick = rg.uniform(0, 7)
            lock([(sg*(x0+fl*a**1.5), y0+(y1-y0)*a, z0+(zb-z0)*a+kick*max(0, a-.7)**1.2*2) for a in k], rg.uniform(.8, 2.6), .4, A([.4*sg, 1., 0]), 'hairs', 9, .45, wave=1.6, tip=.02, root=.3)
        for i in range(34):      # 生え際の産毛。太さも向きも揃えない
            b = sg*rg.uniform(.05, 1.35); q = hairline(abs(b))+rg.uniform(-.05, .035); p0 = shell_(b, q, 1.); p1 = shell_(b*(1.02+.10*rg.random()), q-rg.uniform(.10, .22), 1.); g = push(np.stack([p0, (p0+p1)/2, p1]), .5, 8); d = _sd.at(g); g = g-_sd.grad(g, 4.)*np.clip(d-A([.3, .9, 1.6]), 0, 9)[:, None]; lock(g, rg.uniform(.35, .75), .4, None, 'head', 4, .5, True, tip=.3, root=.05)
    for _ in range(0):      # はね毛
        b = rg.uniform(-2.9, 2.9); p0 = shell_(b, rg.uniform(.3, 1.2), 1.03); o = nz((p0-c0)/R0); t = nz(np.cross(o, nz(rg.normal(0, 1, 3)))); l = rg.uniform(12, 20); lock([p0, p0+t*l*.5+o*1.5, p0+t*l+o*1.-A([0, 0, 2])], .9, .5, np.cross(o, t), 'head', 5, .5)


def visible(every=False, m=0., c=None):
    """服の下に隠れる肌の面は作らない。見える所と、のりしろだけ残す"""
    """every: どの衣装かで見える所ぜんぶ, m: のりしろの広げ方"""
    c = BV[BF].mean(1) if c is None else c; x, y, z = np.abs(c[:, 0]), c[:, 1], c[:, 2]; arm = x > np.interp(z, [430, 560, 640], [96, 104, 95]); return (z > 742-m) | ((z > 672-m) & (x < 46+m) & (y < 0)) | (arm & (z < 575+m) & (z > 505-m)) | ((x > 100) & (z < 462+m) & (z > 330)) | (every & arm & (z < 622) & (z > 330))


def _joints():
    """指の関節の位置と、骨の向き（左手）"""
    import body_base as B
    H = B.rig()[-1]; o = {}
    for n, q in H.J.items():
        q = A(q, float)
        for i in range(1 if n != 'Thumb' else 1, len(q)): o[f'{n}{i}'] = (q[i], nz(q[i]-q[i-1]))
    return o
