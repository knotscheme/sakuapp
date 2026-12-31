"""陽子の髪の揺れ：髪を、頭に付いた「つながった短い骨」の列で動かす。式は tools/dangle.py・client/Dangle.luau と同じ形。
違いは三つ：①休みの形がすでに重力で垂れた形なので、重力は「頭が傾いた分だけ、戻る先を真下へ回す」形で効かせる ②体に当たる太さは、休みの時の離れまで（休みで押さない）③となりの列どうしを軽く引き合わせて、束が割れすぎないようにする"""
import numpy as np
from scipy.spatial import cKDTree
A = np.array; nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
Q = 0.60378; HZ = lambda v: 905-(np.asarray(v, float)-137)*Q; M = 532.      # 1m
WIND = 1.15; TARE_Y = (.75, .9, 1., 1., 1.); TARE = (.3, .6, .8, .92, 1.)      # 頭が傾いたり横を向いたりした時に、節ごとに、体の向きのまま真下へ垂れる割合（根元→先）
KUBI, ATAMA = A([0, 34., 702]), A([0, 14., 772])      # 首・頭の回る所
# 列：名前: (種類, 束の位置 s, 節の高さ（設計図の px）, 戻る強さ（根元→先）, 空気の抵抗, 振れの限り（度、根元→先）)
RETSU = {**{f'Ushi{i}': (0, s, (300, 372, 444, 520, 632), (210, 125, 85, 62), (8., 6.6, 5.6, 4.8), (26, 32, 38, 44)) for i, s in enumerate((-.82, -.42, 0., .42, .82))},
         **{f'Yoko{k}': (1, s, (330, 385, 437, 490, 540, 592), (260, 200, 150, 115, 90), (9., 8., 7., 6., 5.4), (22, 28, 34, 40, 44)) for k, s in (('R', -1), ('L', 1))},
         **{f'Hoho{k}': (2, s, (262, 325, 390), (190, 95), (8., 6.), (18, 32)) for k, s in (('R', -1), ('L', 1))},
         **{f'Mae{i}': (3, s, (214, 264), (420,), (11.,), (8,)) for i, s in enumerate((-.6, 0., .6))}}
TONARI = [(f'Ushi{i}', f'Ushi{i+1}') for i in range(4)]
HIMO = {'SageA': ('sage_a',), 'SageB': ('sage_b',), 'Suzu': ('suzu',)}
# 体の丸い形 (骨, 端, 端, 太さ)
CAP = [('Neck', (0, 30, 690), (0, 12, 775), 40.), ('Head', (0, -12, 815), (0, 18, 838), 47.)]


FU, SUKI = (1., .7, .4), 2.5; SUKI_U = 6.      # 節の先と真ん中で体に当てる。体から離す分（束の厚み。休みでそれより近い所は、休みの近さまで）
OMOSA = 14000.      # 押されて横へ張った束を、重さで下ろす力
SOTO = -99.      # 横の髪を、休みでも体からこれだけ離す（着せ替えの厚い襟の上に乗せる時だけ）
if __import__('os').environ.get('FUKU') == 'kitsune': SOTO, SUKI = 4.5, 5.
LOW, KIZAMI = -28., .1      # 体の距離の表の、いちばん深い所と刻み
OYA = .18      # 親の節につられる割合。大きいと、肩で押された束が横へ伸びたまま浮く
suki = lambda q: SUKI_U if q[:4] == 'Ushi' else SUKI
def rot(k, t): k = nz(A(k, float)); t = np.radians(t); K = A([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*K @ K
def between(a, b):
    c = np.cross(a, b); s = np.linalg.norm(c); return np.eye(3) if s < 1e-9 else rot(c/s, np.degrees(np.arctan2(s, a @ b)))


class Karada:
    """体（胸・襟・袖・首の下）の外までの距離の表。7刻みの箱（左右は同じ）。ゲームにも同じ表を渡す"""
    H = 7.; O = A([0., -110, 520])
    def __init__(s, V, F, ok):
        import scipy.ndimage as ni; q = 2.5; lo = A([-170., -130, 500]); sh = (137, 121, 117); T = V[F[ok[F].all(1)]]; r = np.random.default_rng(1); ar = np.linalg.norm(np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]), axis=1); c = np.repeat(np.arange(len(T)), np.minimum(np.ceil(ar/2.).astype(int)+2, 400)); w = r.dirichlet((1, 1, 1), len(c)); P = np.einsum('ni,nij->nj', w, T[c]); i = np.round((P-lo)/q).astype(int); i = i[((i >= 0) & (i < sh)).all(1)]; g = np.zeros(sh, bool); g[tuple(i.T)] = 1; g |= g[::-1]
        g = ni.binary_dilation(g, iterations=2); g[:, :, 0] = 1; o = ni.binary_propagation(np.pad(np.zeros((sh[0]-2, sh[1]-2, 1), bool), ((1, 1), (1, 1), (sh[2]-1, 0)), constant_values=False) | (np.indices(sh)[0] == 0), mask=~g); o = ni.binary_dilation(o, iterations=2, mask=None); d = (ni.distance_transform_edt(o)-ni.distance_transform_edt(~o))*q
        X = np.stack(np.meshgrid(np.arange(24), np.arange(34), np.arange(39), indexing='ij'), -1)*s.H+s.O; s.g = np.round(ni.map_coordinates(d, ((X-lo)/q).reshape(-1, 3).T, order=1, mode='nearest').reshape(X.shape[:3]), 1); s.g = LOW+KIZAMI*np.round((np.clip(s.g, LOW, -LOW)-LOW)/KIZAMI)      # ゲームへ渡す表と同じ刻みにそろえる
    def at(s, p):
        """→ 距離, 外向き"""
        sg = -1. if p[0] < 0 else 1.; u = (A([abs(p[0]), p[1], p[2]])-s.O)/s.H
        if (u < 0).any() or (u > (22.9, 32.9, 37.9)).any(): return 99., None
        i = u.astype(int); f = u-i; c = s.g[i[0]:i[0]+2, i[1]:i[1]+2, i[2]:i[2]+2]; wx, wy, wz = A([1-f[0], f[0]]), A([1-f[1], f[1]]), A([1-f[2], f[2]]); d = np.einsum('ijk,i,j,k', c, wx, wy, wz); n = A([np.einsum('jk,j,k', c[1]-c[0], wy, wz)*sg, np.einsum('ik,i,k', c[:, 1]-c[:, 0], wx, wz), np.einsum('ij,i,j', c[:, :, 1]-c[:, :, 0], wx, wy)]); return d, nz(n)


class Kami:
    def __init__(s, npz):
        k = np.load(npz); s.V0, s.N0, pt = k['V'].astype(float), k['N'].astype(float), k['part']; nm, wn = k['names'].astype(str), k['w'].astype(str)[pt]; h = k['hang']; V = s.V0; n = len(V); part = nm[pt]; h = np.where((np.char.startswith(part, 'matsuge'))[:, None], -1., h)
        s.bone = ['Chest', 'Neck', 'Head']; s.up, s.a, s.b, s.k, s.c, s.lim = {}, {}, {}, {}, {}, {}; W = {}
        # あごに近い首の肌は、頭と一緒に動かす（離れると、すき間と段が二重あごに見える）
        z = V[:, 2]; onhead = np.isin(wn, ['head', 'hair', 'himo', 'suzu', 'wa', 'sage_a', 'sage_b']) & (part != 'neck'); nk = (part == 'neck') | (wn == 'neck'); u1, u2 = ss(z, 690, 722), ss(z, 742, 782); hd = part == 'head'; dj = np.full(n, 99.); dj[nk] = cKDTree(V[hd]).query(V[nk])[0]; u2 = np.maximum(u2, 1-ss(dj, 5, 30)); W['Head'] = np.where(onhead, 1., np.where(nk, u2, 0)); W['Neck'] = np.where(nk, u1*(1-u2), 0); W['Chest'] = 1-W['Head']-W['Neck']; vv = 137+(905-z)/Q; s.group = {}
        for kind in (0, 1, 2, 3):
            m = h[:, 0] == kind; cs = [(q, *RETSU[q][1:]) for q in RETSU if RETSU[q][0] == kind]; S_ = A([c[1] for c in cs]); sv = np.clip(h[:, 1], S_[0], S_[-1]); hat = [np.interp(sv, S_, np.eye(len(S_))[i]) for i in range(len(S_))]; hat = [ss(q, 0, 1) for q in hat]; tot = sum(hat)
            for i, (q, sc, yb, ks, c_, lm) in enumerate(cs):
                P = []
                for y in yb:
                    for wd in (9, 16, 30, 60):
                        g = m & (np.abs(vv-y) < wd) & (hat[i] > .5)
                        if g.sum() > 5: break
                    P.append(np.r_[V[g][:, :2].mean(0), HZ(y)] if g.any() else P[-1]+(P[-1]-P[-2]))
                P = A(P); at = hat[i]/tot*m; L = len(yb)-1; e = np.zeros((L, n))      # 節の前後で、なめらかに受け渡す
                hj = [ss(vv, yb[j]-(.12 if j == 0 else .5)*(yb[j]-yb[j-1] if j else yb[1]-yb[0]), yb[j]+(.75 if j == 0 else .5)*(yb[j+1]-yb[j])) for j in range(L)]
                for j in range(L): e[j] = hj[j]-(hj[j+1] if j+1 < L else 0)
                W['Head'] = W['Head']-at*hj[0]
                for j in range(L):
                    nn = f'{q}_{j}'; s.bone.append(nn); s.up[nn] = f'{q}_{j-1}' if j else 'Head'; s.a[nn], s.b[nn] = P[j], P[j+1]; s.k[nn], s.c[nn], s.lim[nn] = ks[j], c_[j], lm[j]; W[nn] = at*np.maximum(e[j], 0)
        for q, ps in HIMO.items():      # 組紐の垂れと鈴
            m = np.isin(wn, ps); v = V[m]; top, bot = v[v[:, 2] > v[:, 2].max()-3].mean(0), v[v[:, 2] < v[:, 2].min()+3].mean(0); s.bone.append(q); s.up[q] = 'Head'; s.a[q], s.b[q] = top, bot; s.k[q], s.c[q], s.lim[q] = (70, 3.4, 55) if q != 'Suzu' else (150, 3., 35); g = np.where(m, ss(top[2]-z, 0, 6), 0); W[q] = g; W['Head'] = W['Head']-g
        s.hair = list(s.up); s.W = np.stack([W[q] for q in s.bone]).clip(0); s.W /= s.W.sum(0); s.x, s.v, s.p = {}, {}, {}; s.root0 = None; s.clock = 0.
        s.free = {q: [np.linalg.norm(s.b[q]-s.near(A(a, float), A(b, float), s.b[q])) for _, a, b, r in CAP] for q in s.hair}
        s.kd = Karada(V, k['F'], np.isin(wn, ['torso', 'collar', 'sleeve']) | (part == 'neck') | (part == 'mune')); s.lim_ = {q: [max(min(s.kd.at(s.a[q]+(s.b[q]-s.a[q])*f)[0]-.3, suki(q)), SOTO if q[:4] == 'Yoko' and q[-1] != '0' else -99.) for f in FU] for q in s.hair}
        s.J = {'Chest': A([0, 0, 0.]), 'Neck': KUBI, 'Head': ATAMA, **{q: s.a[q] for q in s.hair}}

    @staticmethod
    def near(a, b, y): e = b-a; return a+e*np.clip((y-a) @ e/(e @ e), 0, 1)

    def step(s, dt, Rk, Ra, root=(0, 0, 0), Rb=None, vel=(0, 0, 0), sub=3):
        """Rk, Ra: 首と頭の回り（親から見て）、root: 体の動き、vel: 走る速さ（m/s）。→ 骨ごとの (回り, 位置)"""
        root, vel = A(root, float), A(vel, float); Rb = np.eye(3) if Rb is None else Rb; T = {'Chest': (Rb, root)}; R = Rb @ Rk; T['Neck'] = (R, root+Rb @ KUBI); R2 = R @ Ra; T['Head'] = (R2, T['Neck'][1]+R @ (ATAMA-KUBI)); s.clock += dt; h = dt/sub
        caps = [(T[b][1]+T[b][0] @ (A(a, float)-s.J[b]), T[b][1]+T[b][0] @ (A(c, float)-s.J[b]), r) for b, a, c, r in CAP]; yw = np.degrees(np.arctan2(Rb[1, 0], Rb[0, 0])); Rm = rot((0, 0, 1), yw) @ R2.T; an = np.degrees(np.arccos(np.clip((np.trace(Rm)-1)/2, -1, 1))); ax_ = A([Rm[2, 1]-Rm[1, 2], Rm[0, 2]-Rm[2, 0], Rm[1, 0]-Rm[0, 1]])      # 頭の向き → 体の向きのまま真下へ垂れた向き
        for i, q in enumerate(s.hair):
            Ru, Pu = T[s.up[q]]; piv = Pu+Ru @ (s.a[q]-s.J[s.up[q]]); L = s.b[q]-s.a[q]; l = np.linalg.norm(L); lv = 0 if q[:3] == 'Mae' else int(q[-1]) if q[-1].isdigit() else 4; hr = nz((rot(ax_, an*(TARE_Y if q[:4] == 'Yoko' else TARE)[lv]) if an > .01 else np.eye(3)) @ R2 @ L); of = OYA if lv else .5; r = nz(of*nz(Ru @ L)+(1-of)*hr)      # 休みの向き：親の節と、頭の向きの間
            if q not in s.x: s.x[q], s.v[q], s.p[q] = piv+r*l, np.zeros(3), piv
            fl = 1+.55*np.sin(s.clock*7.3+i*.9)+.3*np.sin(s.clock*12.1+i*2.1); F = -vel*M*WIND*fl-A([0, 0, OMOSA*max(0., .97-nz(s.x[q]-s.p[q]) @ hr)]); x, v, p0 = s.x[q], s.v[q], s.p[q]; ca = np.cos(np.radians(s.lim[q]))
            for j in range(sub):
                p = p0+(piv-p0)*(j+1)/sub; v = (v+(F+(p+r*l-x)*s.k[q])*h)*np.exp(-s.c[q]*h); d = nz(x+v*h-p); u = d @ hr
                if u < ca: d = hr*ca+nz(d-hr*u)*np.sqrt(1-ca*ca)
                y = p+d*l
                for (a, b, rr), fr in zip(caps, s.free[q]):
                    c = s.near(a, b, y); w = y-c; g = np.linalg.norm(w); rr = min(rr, fr*.985)
                    if g < rr: y = p+nz(y+w/(g+1e-6)*(rr-g)-p)*l
                for fu, lm in zip(FU, s.lim_[q]):
                    e = p+(y-p)*fu; g, n = s.kd.at(Rb.T @ (e-root))
                    lm = min(suki(q), lm+.3*np.linalg.norm(Rb.T @ (e-root)-s.a[q]-(s.b[q]-s.a[q])*fu))      # 休みの所から動いた分だけ、体から離す
                    if g < lm: y = p+nz(y+Rb @ n*(lm-g)/fu-p)*l
                nv = (y-x)/h; m0, m1 = np.linalg.norm(nv), np.linalg.norm(v); v = nv*min(1, (m1+1e-6)/(m0+1e-6)); x = y
            s.x[q], s.v[q], s.p[q] = x, v, piv; T[q] = (between(nz(R2 @ L), nz(x-piv)) @ R2, piv)
        for a, b in TONARI:      # となりの列と軽く引き合う
            for j in range(4):
                p, q = f'{a}_{j}', f'{b}_{j}'; e = (s.x[p]-s.x[q])-R2 @ (s.b[p]-s.b[q]); s.x[p] = s.x[p]-e*.06; s.x[q] = s.x[q]+e*.06
        return T

    def skin(s, T, root=(0, 0, 0)):
        """→ 点, 法線（体の動き root は引いて、画面の真ん中に置く）"""
        R = np.stack([T[q][0] for q in s.bone]); t = np.stack([T[q][1]-T[q][0] @ s.J[q] for q in s.bone]); Mx = np.einsum('bn,bij->nij', s.W, R); return np.einsum('nij,nj->ni', Mx, s.V0)+s.W.T @ t-A(root, float), nz(np.einsum('nij,nj->ni', Mx, s.N0))
