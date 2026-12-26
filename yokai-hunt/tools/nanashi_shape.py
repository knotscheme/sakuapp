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
    c = FP[1 if sg < 0 else -1]; dx, dz = np.abs(x)-c[0], z-c[1]; r = np.hypot(dx, dz); a = np.arctan2(dz, dx); return np.sin(a*9+np.sin(a*3+sg)*1.2)*np.exp(-((r-22)/26)**2)*2.6+np.sin(a*5+1+sg)*np.exp(-((r-45)/30)**2)*1.6
def cloth_fold(x, z, sg):
    """帯の上のたるみと、斜めの引きしわ"""
    lo = ss(z, 640, 560)*ss(z, 528, 545); return 1.8*np.sin(x*.075+z*.085+sg)*lo+1.3*np.sin(x*.13-z*.05+2)*lo+1.0*np.sin(x*.06*sg+z*.035)*ss(z, 740, 690)


def build_torso():
    n, m = 49, 34; u = np.linspace(-1, 1, n)
    for sg, nm in ((-1, 'front'), (1, 'back')):
        P = np.zeros((n, m, 3))
        for i, a in enumerate(u):
            xt = a*97; zt = ridge(xt); z = 520+(zt-520)*np.linspace(0, 1, m); x = a*v_(TW, z); z = np.minimum(z, ridge(x)); y = torso(x, z, sg)
            if sg < 0: k = ss(np.interp(z, [668, 764], [0, 40])-np.abs(x), -2, 9)*(z > 668); y = y+k*16
            P[i] = np.stack([x, y+sg*(fan(x, z, sg)+cloth_fold(x, z, sg))*(np.abs(a) < .985)*np.clip((zt-z)/20, 0, 1), z], 1)
        V, F, U = grid(P, flip=sg > 0); put('torso_'+nm, V, F, U, (520, 640), w='torso')


# ---------------------------------------------------------------- 袖：s=0 は胴の中、1=袖口
SL = [(0., (62, 4, 742), (80, 6, 640), 38, 44), (.2, (97, 6, 733), (88, 8, 628), 40, 46), (.36, (118, 10, 719), (92, 10, 619), 42, 46), (.52, (133, 16, 686), (94, 12, 612), 45, 43), (.68, (146, 21, 654), (96, 14, 606), 47, 42), (.78, (156, 24, 633), (97, 15, 602), 46, 42), (.84, (154, 25, 613), (98, 16, 599), 44, 40), (.92, (166, 26, 594), (99, 17, 596), 42, 42), (1., (166, 27, 560), (101, 18, 590), 36, 38), (1.05, (159, 28, 552), (106, 19, 588), 29, 31), (1.09, (150, 29, 563), (112, 20, 592), 22, 25)]
def sleeve(s, th):
    q = A([[a, *t, *b, f, k] for a, t, b, f, k in SL]); v = pchip(q[:, 0], q[:, 1:])(s); T, B, f, k = v[..., :3], v[..., 3:6], v[..., 6], v[..., 7]; g = (1-np.cos(th))/2; C = T+(B-T)*g[..., None]; p = np.sin(th); C[..., 1] -= np.sign(p)*np.abs(p)**.8*np.where(p > 0, f, k); return C


def shell(name, P, wh, th=2.4, mat='cloth', w=None, mir=True, flip=False, inner=0, **o):
    """筒の布：外と、口から inner 段だけ裏を付ける"""
    V, F, U = grid(P, flip=flip); put(name, V, F, U, wh, mat=mat, w=w, mir=mir, **o)


def build_sleeves():
    n, m = 45, 34; th = np.linspace(0, 2*np.pi, n); s = np.r_[np.linspace(0, .9, m-10), np.linspace(.92, 1.09, 10)]; TH, S_ = np.meshgrid(th, s, indexing='ij'); P = sleeve(S_, TH); N = nz(P-P[:-1].mean(0)[None]); sg = np.where(np.sin(TH) > 0, -1, 1)
    f = fan(P[..., 0], P[..., 2], -1)*(sg < 0)+fan(P[..., 0], P[..., 2], 1)*(sg > 0); f = f*np.clip(np.abs(np.sin(TH))*2, 0, 1)*ss(S_, .05, .2)*ss(S_, 1.05, .9)+1.6*np.sin(TH*7+S_*5)*ss(S_, .7, .95)*ss(S_, 1.09, 1.)+1.5*np.sin(TH*3+S_*17)*ss(S_, .45, .8); P = P+N*f[..., None]
    V, F, U = grid(P); F = out(V, F); put('sleeve', V, F, U, (620, 620), w='sleeve', mir=True)
    # 袖口の奥のふた：腕のまわりへ寄せて、中が見えないようにする
    e = P[:, -1]; c = A([133, 33, 578.]); R = np.stack([e+(c-e)*q-A([0, 0, 1])*(-10*q) for q in (0, .35, .62)], 1); V, F, U = grid(R); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('sleeve_cap', V, F, U, (120, 40), mat='inner', w='sleeve', mir=True)
    # 内側の黒い袖
    a, b = A([128, 30, 612.]), A([139, 34, 538.]); zs = np.linspace(0, 1, 12); R = limb(a, b, zs, 28, lambda t, j: 5.5+1.5*np.sin(t*5+j*.9)*(j > 5)+1.3*(j > 8)-(j == 11)*1.5, tilt=5); V, F, U = grid(R); F = out(V, F); put('uchisode', V, F, U, (330, 170), mat='dark', w='upper', mir=True)
    e = R[:, -1]; c = e[:-1].mean(0); R2 = np.stack([e, e+(c-e)*.16+[0, 0, 1.5], e+(c-e)*.30+[0, 0, 14]], 1); V, F, U = grid(R2); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('uchisode_e', V, F, U, (160, 14), mat='darkhem', w='upper', mir=True)
    # 脇の下に垂れる袂の角
    q = [((86, 4, 624), (100, 14, 612)), ((86, 2, 596), (103, 14, 590)), ((85, 3, 566), (107, 16, 566)), ((87, 5, 543), (108, 18, 546)), ((94, 9, 527), (103, 14, 526))]; a_, b_ = [spline([k[i] for k in q], 12)[0] for i in (0, 1)]
    for dy, fl in ((-4.5, False), (4.5, True)):
        t = np.linspace(0, 1, 6); Q = a_[None]+(b_-a_)[None]*t[:, None, None]; Q[..., 1] += dy*np.sin(t*np.pi)[:, None]*2+dy*.25; V, F, U = grid(Q, flip=fl); put('tamoto'+('f' if dy < 0 else 'b'), V, F, U, (60, 210), w='torso', mir=True)


on = lambda x, z, off=3.: [x, float(torso(x, z, -1))-off, z]
def build_collar():
    a = [(0, 45, 750), (32, 36, 755), (53, 8, 753), (59, -20, 745), on(55, 727), on(49, 700), on(38, 672), on(21, 644), on(-2, 606), on(-22, 570), on(-34, 548), on(-39, 528)]
    b = [(0, 33, 771), (24, 25, 773), (38, 2, 769), (41, -22, 758), on(33, 738, 2), on(21, 705, 2), on(9, 682, 2), on(-1, 667, 3), on(-26, 623, 3), on(-46, 585, 3), on(-58, 556, 3), on(-62, 528, 3)]
    band('eri_L', a, b, (90, 640), n=52)
    a = [(0, 45, 750), (-32, 36, 755), (-53, 8, 753), (-59, -20, 745), on(-55, 727, 1.6), on(-48, 700, 1.6), on(-35, 672, 1.6), on(-16, 640, 1.2)]; b = [(0, 33, 771), (-24, 25, 773), (-38, 2, 769), (-41, -22, 758), on(-33, 738, 1.2), on(-21, 705, 1.2), on(-9, 682, 1.2), on(6, 652, .6)]; band('eri_R', A(b), A(a), (90, 420), n=38)
    for sg, d in ((1, -1.4), (-1, 0.)):
        a = A([(0, 34, 768), (25, 26, 769), (39, 2, 763), (41, -22, 750), on(34, 733, -3), on(20, 702, -3), on(2, 676, -3)]); b = A([(0, 27, 776), (20, 20, 777), (31, 0, 772), (33, -22, 760), on(25, 742, -4), on(6, 706, -4), on(-12, 684, -4)]); a[:, 1] += d; b[:, 1] += d; a, b = a*[sg, 1, 1], b*[sg, 1, 1]; band('uchi_'+('L' if sg > 0 else 'R'), *((a, b) if sg > 0 else (b, a)), (60, 320), mat='dark', n=30, across=3)


# ---------------------------------------------------------------- 襷
def surf(sg=-1, only=('torso', 'sleeve')):
    ps = [p for p in PARTS if p['name'].startswith(only) and not p['name'].endswith('cap')]; V = np.concatenate([p['V'] for p in ps]); o = np.cumsum([0]+[len(p['V']) for p in ps]); F = np.concatenate([p['F']+k for p, k in zip(ps, o)]); return Dist(V, F, (-190, -110, 500), (190, 110, 790), 2.5)
def strap(name, C, wid, sd, wh, off=3.2, n=60, mat='red', across=4, thick=4., w='tasuki', wdir=None):
    """布の表面に沿う帯。C: 通る点, wid: 幅"""
    P, _ = spline(C, n); q = P.copy()
    for _ in range(3): d = sd.at(q); g = sd.grad(q, 3.); q = q+g*(off-d)[:, None]; q[1:-1] = q[1:-1]*.5+(q[:-2]+q[2:])*.25
    N = sd.grad(q, 7.); N[1:-1] = nz(N[1:-1]*.4+(N[:-2]+N[2:])*.3); T = nz(np.gradient(q, axis=0)); Sd = nz(np.cross(T, N)); t = np.linspace(-1, 1, across+1); R = q[None]+Sd[None]*(t*wid/2)[:, None, None]+N[None]*(.6-1.4*t*t+.5*np.cos(t*7))[:, None, None]
    ring = np.concatenate([R, (R[::-1]-N[None]*thick)], 0); ring = np.concatenate([ring, ring[:1]], 0); V, F, U = grid(ring); F = out(V, F) if False else F; c = V[F].mean(1)-q[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*c).sum() > 0 else F[:, ::-1]; U = np.c_[np.clip(U[:, 0]*(2*across+2)/across, 0, 1), U[:, 1]]; put(name, V, F, U, wh, mat=mat, w=w); return q
def build_tasuki():
    sd = surf(); back = lambda x, z: (x, float(torso(x, z, 1)), z); fr = lambda x, z: (x, float(torso(x, z, -1)), z)
    for sg in (1, -1):      # 前の肩 → 脇の下 → 背中で交わり → 反対の肩
        P = [(sg*60, -14, 750), fr(sg*71, 735), fr(sg*79, 706), fr(sg*85, 672), (sg*91, -30, 640), (sg*94, -10, 618), (sg*94, 14, 611), (sg*89, 34, 614), back(sg*72, 624), back(sg*40, 650), back(0, 686-sg*1.5), back(-sg*34, 717), back(-sg*56, 742), (-sg*62, 14, 752), (-sg*60, -14, 750)]
        strap('tasuki'+('L' if sg > 0 else 'R'), P, 14.5, sd, (70, 760), off=3.4 if sg > 0 else 5.2, n=72)
    c = A(fr(83, 684))-[0, 9, 0]      # 左胸の結び：玉と、上へ立つ輪、下へ垂れる端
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
    s_ = Field((-34, 40, 486), (34, 76, 542), 1.5); [s_.cap(p, q, 7, 7, 2.5, mir=False) for p, q in (((-18, 59, 505), (4, 62, 526)), ((-8, 60, 503), (14, 62, 524)), ((-2, 58, 528), (20, 57, 520)))]; vv, f = clean(*s_.mesh(.3), 50); put('knot_b', vv, f, np.c_[(vv[:, 0]+34)/68, (vv[:, 2]-486)/56], (90, 80), mat='dark', w='hips', dec=320)
    fz = lambda x, z: float(np.interp(z, [400, 460, 508], [76, 71, 78]))*(1-(abs(x)/v_(HO, z))**2.6)**(1/2.2)
    L = [(x, -6-fz(x, z)-o, z) for x, z, o in ((57, 533, 4), (61, 520, 8), (67, 500, 7), (75, 478, 5), (76, 462, 5), (68, 455, 6), (60, 464, 6), (58, 482, 6), (62, 502, 8), (64, 524, 7))]; KS.rope('nawa', L, 2.7, 'obif', step=4.6, m=7)
    L = [(x, -6-fz(x, z)-o, z) for x, z, o in ((60, 532, 5), (68, 518, 9), (72, 498, 8), (76, 470, 6), (79, 440, 6), (81, 418, 7))]; C = KS.rope('nawa2', L, 2.5, 'obif', step=4.6, m=7); V, F, U = lathe([(.1, 3), (3.6, 2), (3.8, -2), (3.2, -4), (4.6, -14), (4.2, -20), (.1, -18)], 9, C[-1], (-.05, .05, 1), .10, 5); put('fusa', V, F, U, (60, 60), mat='tassel', tex='extra', w='obif', share='tassel')


# ---------------------------------------------------------------- 手甲・脛巻き
def wraps():
    a, b = A([139, 38, 533.]), A([148.5, 29, 446.]); m = 30; zs = np.linspace(0, 1, m); saw = lambda t, j: 3.2+1.8*(((zs[j]*6.2+t/(2*np.pi)) % 1))+.5*np.sin(t*4+j); R = limb(a, b, zs, 26, saw, tilt=4); R[:, 0, 2] += 2.5*np.sin(np.linspace(0, 2*np.pi, 27)*4); V, F, U = grid(R); F = out(V, F); put('tekko', V, F, U, (330, 300), mat='dark', w='fore', mir=True)
    for j, k in ((0, 1), (-1, -1)): e = R[:, j]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.12, e+(c-e)*.34-[0, 0, k*7]], 1); V, F, U = grid(Q); q = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2].sum(); F = F if (q > 0) == (k > 0) else F[:, ::-1]; put(f'tekko_e{k}', V, F, U, (160, 12), mat='darkhem', w='fore', mir=True)
    coil(a, b, [(.10, 1.0, .5), (.16, -1.6, .75), (.80, 1.2, .6), (.88, -.8, .5)], [(.16, .80, 1), (.16, .80, -1)], 5.4, 1.5, 'fore', 'himo_t')
    a, b = A([78.5, 8, 214.]), A([88.5, 14, 52.]); m = 44; zs2 = np.linspace(0, 1, m); saw = lambda t, j: 3.4+2.2*(((zs2[j]*8.4+t/(2*np.pi)) % 1))+.5*np.sin(t*3+j*.7); R = limb(a, b, zs2, 28, saw, tilt=6); V, F, U = grid(R); F = out(V, F); put('kyahan', V, F, U, (400, 520), mat='dark', w='shin', mir=True)
    coil(a, b, [(.055, .5, .5), (.10, -.6, .55), (.80, .8, .5), (.86, -.6, .5)], [(.12, .80, 1), (.12, .80, -1)], 6.2, 1.9, 'shin', 'himo_s')
    for z, x, ln in ((.085, 1, 20),): c = a+(b-a)*z; p = cast(c, A([1., .2, 0]), 7., inner=True); [put('kire', *(lambda q: (q[0], q[1], q[2]))(tube(spline([p, p+[5, 1, -6], p+[7+d, 2, -ln*.6], p+[5+d, 1, -ln]], 6)[0], [1.8, 2, 2, 1.8, 1.4, .6], 5)), (24, 60), mat='cord', tex='extra', w='shin', mir=True, share='cord', rep=.4) for d in (-3, 4)]


def coil(a, b, rings, cross, off, r, w, name):
    """紐：輪と、たすき掛け"""
    d = nz(b-a); x = nz(np.cross(d, [0, 1., 0])); y = np.cross(d, x)
    for q, sl, _ in rings:
        t = np.linspace(0, 2*np.pi, 21); D = x*np.cos(t)[:, None]+y*np.sin(t)[:, None]; P = cast(a+(b-a)*q+d*(sl*np.sin(t+1))[:, None], D, off, far=60, inner=True); V, F, U, L = tube(P, r, 5, cap=False); put(name, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/60)
    for q0, q1, sg in cross:
        n = 40; q = np.linspace(q0, q1, n); t = sg*(np.linspace(0, 2*np.pi*1.5, n))+1.; D = x*np.cos(t)[:, None]+y*np.sin(t)[:, None]; P = cast(a+(b-a)*q[:, None], D, off+.3*sg, far=60, inner=True); V, F, U, L = tube(P, r*.9, 5); put(name, V, F, U, (24, 160), mat='cord', tex='extra', w=w, mir=True, share='cord', rep=L/60)


def clothes():
    PARTS.clear(); V, F, (n, m) = hakama(); U = np.stack(np.meshgrid(np.arange(n)/n, np.linspace(0, 1, m), indexing='ij'), -1).reshape(-1, 2)
    P = V.reshape(n, m, 3); P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); F = out(V, F); put('hakama', V, F, U, (900, 640), mat='dark', w='hakama', mir=True)
    e = P[:, -1]; c = e[:-1].mean(0); R = np.stack([e, e+(c-e)*.10-[0, 0, 1], e+(c-e)*.25+[0, 0, 5]], 1); V, F, U = grid(R); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])[:, 2]).sum() < 0 else F[:, ::-1]; put('hakama_e', V, F, U, (300, 14), mat='darkhem', w='hakama', mir=True)
    build_torso(); build_sleeves(); build_collar(); build_tasuki(); build_obi(); wraps(); KS.build_feet(); return PARTS
