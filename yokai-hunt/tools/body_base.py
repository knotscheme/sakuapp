"""ナナシの素体：人の形 → 主人公の骨格（tools/skeleton.py）に合わせ、指1本ずつと関節の間の骨まで重みを付ける。
どの服でも、この体の上に着せる。単位と骨の位置は主人公と同じ。x=本人の左, y=奥, z=上"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skeleton import SK
import hand as OH
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9); B = SK['hero']['bones']; J = {n: A(b[1], float) for n, b in B.items()}; J['HeadTop'] = A([0, -14., 893])
M, CEN = OH.rest('hero', B); DM = OH.dims('hero'); FN = ('Index', 'Middle', 'Ring', 'Pinky')
FING = [f'{n}{i}' for n in ('Thumb',)+FN for i in (1, 2, 3)]      # 指の骨。1=付け根
HALF = ('Sh', 'Hip', 'Knee', 'Wrist', 'Hiza')      # 関節の間で半分だけ曲がる骨（肘は前からある Elbow）
sm = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1))


def frame(d, n): d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)


def load():
    z = np.load(f'{ROOT}/art/base/human.npz'); P = z['P'].astype(float); jn = [str(s) for s in z['jn']]; jp = z['jp'].astype(float); s = 893/np.ptp(P[:, 2]); o = A([0, 0, P[:, 2].min()]); g = {n: (jp[i]-o)*s for i, n in enumerate(jn)}
    return (P-o)*s, z['F'], z['uv'], z['UV'], z['W'].astype(float), [str(n) for n in z['names']], g


def fit():
    """元の姿勢から、主人公の休みの姿勢へ。骨ごとの写し方を、重みで混ぜる"""
    P, F, uv, UV, W, names, g = load(); h = lambda n: g[n+'____head']; T = {}; I = np.eye(3)
    hip = (h('upperleg01.L')+h('upperleg01.R'))/2; top = P[P[:, 2].argmax()]
    def seg(a, b, A0, B0, n0, n1, cr=1.):      # 骨 a→b を A0→B0 へ。太さは cr 倍
        R0, R1 = frame(b-a, n0), frame(B0-A0, n1); k = np.linalg.norm(B0-A0)/np.linalg.norm(b-a); return R1 @ np.diag([k, cr, cr]) @ R0.T, a, A0
    # 胴：高さと前後だけを合わせる
    zs = A([0, hip[2], h('spine03')[2], h('spine01')[2], h('neck01')[2], h('head')[2], top[2]]); zt = A([0, J['ThighL'][2]+6, 566, 652, 752, 804, 893]); ys = A([h('foot.L')[1], hip[1], h('spine03')[1], h('spine01')[1], h('neck01')[1], h('head')[1], h('head')[1]]); yt = ys+A([0, 0, -4, -6, 3, 6, 6.])
    from scipy.interpolate import PchipInterpolator as pc; fz, fy = pc(zs, zt), pc(zs, yt-ys); trunk = np.c_[P[:, 0], P[:, 1]+fy(np.clip(P[:, 2], 0, top[2])), fz(np.clip(P[:, 2], 0, top[2]))]; jt = lambda p: A([p[0], p[1]+float(fy(p[2])), float(fz(p[2]))])
    for q, sg in (('L', 1), ('R', -1)):
        m = A([sg, 1, 1.]); j = lambda n: J[n+q]; f = lambda n: h(f'{n}.{q}')
        sh = j('UpperArm')-jt(f('upperarm01')); T[f'clavicle.{q}'] = ('t', sh*.45); T[f'shoulder01.{q}'] = ('t', sh)
        wr = f('wrist'); K = [f(f'finger{i}-1') for i in (2, 3, 4, 5)]
        pn = nz(np.cross(K[1]-wr, K[0]-K[3]))*sg      # 手のひらの向き
        th = f('finger1-3')-f('finger1-1'); hd = nz(K[1]*.5+K[2]*.5-wr); W0 = CEN+M @ DM['wrist']; HH = M @ OH.FWD; HW = M @ A([0, -OH.FWD[2], OH.FWD[1]]); PP = M @ A([1., 0, 0]); mm = np.diag(m); tl = np.radians(15); HH, HW = HH*np.cos(tl)-HW*np.sin(tl), HW*np.cos(tl)+HH*np.sin(tl)      # 握る時、手首は小指側へ少し傾く
        wd = nz(K[0]-K[3]); pn = pn if (np.cross(hd, wd)*sg @ pn) > 0 else -pn
        # 本物の手のひら側＝指が曲がっている側
        tip = f('finger3-3'); curl = (tip-K[1])-hd*((tip-K[1])@hd); pn = pn if pn @ curl > 0 else -pn
        R0 = np.stack([hd, nz(pn-hd*(pn@hd)), np.zeros(3)], 1); R0[:, 2] = np.cross(R0[:, 0], R0[:, 1]); R1 = np.stack([mm @ HH, mm @ PP, np.zeros(3)], 1); R1[:, 2] = np.cross(R1[:, 0], R1[:, 1])
        kh = .97; Th = (R1 @ np.diag([kh]*3) @ R0.T, K[1], mm @ (W0+HH*51-PP*6+HW*2.)); W1 = Th[0] @ (wr-K[1])+Th[2]; HANDS[q] = dict(T=Th, k=kh, side=float((R1 @ R0.T @ (K[0]-K[3])) @ (mm @ HW)))
        for n in names:
            if n.endswith('.'+q) and (n.startswith(('wrist', 'metacarpal', 'finger'))): T[n] = Th
        nA0 = pn; ua = seg(f('upperarm01'), f('lowerarm01'), j('UpperArm'), j('Forearm'), A([0, -1., .2]), A([0, -1., .1]), 1.03); T[f'upperarm01.{q}'] = T[f'upperarm02.{q}'] = ua
        fa0 = seg(f('lowerarm01'), wr, j('Forearm'), W1, A([0, -1., .2]), A([0, -1., .1]), 1.03); fa1 = seg(f('lowerarm01'), wr, j('Forearm'), W1, pn, mm @ PP, 1.03); T[f'lowerarm01.{q}'] = fa0; T[f'lowerarm02.{q}'] = fa1; ARM[q] = (fa0, fa1)
        T[f'upperleg01.{q}'] = T[f'upperleg02.{q}'] = seg(f('upperleg01')+[0, 0, 0], f('lowerleg01'), j('Thigh'), j('Shin'), A([0, -1., 0]), A([0, -1., 0]), 1.04); an = f('foot'); T[f'lowerleg01.{q}'] = T[f'lowerleg02.{q}'] = seg(f('lowerleg01'), an+[0, 0, 0], j('Shin'), A([j('Foot')[0], j('Foot')[1]+3, an[2]+6]), A([0, -1., 0]), A([0, -1., 0]), 1.05)
        tb = f('toe3-1'); d0 = (tb-an)*[1, 1, 0]; d1 = (A(B['Foot'+q][2])-j('Foot'))*[1, 1, 0]; Rf = np.stack([nz(d1), np.cross([0, 0, 1.], nz(d1)), [0, 0, 1.]], 1) @ np.stack([nz(d0), np.cross([0, 0, 1.], nz(d0)), [0, 0, 1.]], 1).T; ft = (Rf*1.02, A([an[0], an[1], 0]), A([j('Foot')[0], j('Foot')[1]+3, 1.]))
        for n in names:
            if n.endswith('.'+q) and n.startswith(('foot', 'toe')): T[n] = ft
    def ap(t, p):
        if t is None: return np.c_[p[:, 0], p[:, 1]+fy(np.clip(p[:, 2], 0, top[2])), fz(np.clip(p[:, 2], 0, top[2]))]
        if t[0] == 't' if isinstance(t[0], str) else False: return ap(None, p)+t[1]
        return (p-t[1]) @ t[0].T+t[2]
    out = np.zeros_like(P); W = W/W.sum(1, keepdims=True)
    # 前腕は、肘から手首へ少しずつねじって写す
    for i, n in enumerate(names):
        k = W[:, i] > 0
        if not k.any(): continue
        t = T.get(n); q = n[-1]
        if n.startswith('lowerarm'):
            a0, a1 = ARM[q]; u = np.clip(((P[k]-a0[1]) @ (h('wrist.'+q)-a0[1]))/((h('wrist.'+q)-a0[1])@(h('wrist.'+q)-a0[1])), 0, 1); from_ = ap(a0, P[k]); ax = nz(J['Hand'+q]-J['Forearm'+q]); R = a1[0] @ np.linalg.inv(a0[0]); w_ = twist_of(R, ax); X = from_-J['Forearm'+q]; an_ = (w_*sm(u*1.05))[:, None]; c, s = np.cos(an_), np.sin(an_); X = X*c+np.cross(ax, X)*s+ax*(X @ ax)[:, None]*(1-c); out[k] += W[k, i, None]*(X+J['Forearm'+q])
        else: out[k] += W[k, i, None]*ap(t, P[k])
    lr = relax(P, out, F, W, names); jf = {}
    for n, p in g.items():
        b = n.split('____')[0]; jf[n] = ap(T.get(b), p[None])[0]
    return out, F, uv, UV, W, names, jf
HANDS, ARM = {}, {}


def relax(P, X, F, W, names):
    """肩：腕を下ろした時のしわ寄せを、面の形を保つように解き直す（ARAP）"""
    import scipy.sparse as sp; from scipy.sparse.linalg import splu
    T = np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]; n = len(P); I_, J_, C_ = [], [], []
    for a, b, c in ((0, 1, 2), (1, 2, 0), (2, 0, 1)):
        u, v = P[T[:, a]]-P[T[:, c]], P[T[:, b]]-P[T[:, c]]; w = np.clip((u*v).sum(1)/(np.linalg.norm(np.cross(u, v), axis=1)+1e-6), .02, 5)*.5; I_ += [T[:, a], T[:, b]]; J_ += [T[:, b], T[:, a]]; C_ += [w, w]
    L = sp.coo_matrix((np.concatenate(C_), (np.concatenate(I_), np.concatenate(J_))), shape=(n, n)).tocsr(); i, j = L.nonzero(); w = np.asarray(L[i, j]).ravel(); arm = sum(W[:, k] for k, m in enumerate(names) if m.startswith(('upperarm', 'lowerarm', 'wrist', 'finger', 'metacarpal')))
    free = np.zeros(n, bool)
    for sg in (1, -1): d = np.linalg.norm((X-[104*sg, 4, 690])*[1, .8, .8], axis=1); free |= (d < 74) & (np.abs(X[:, 0]) > 34) & (X[:, 2] > 612)
    fx = ~free; D = sp.diags(np.asarray(L.sum(1)).ravel())-L; Dff = splu(D[free][:, free].tocsc()); Y = X.copy(); e0 = P[i]-P[j]
    for it in range(60):
        e1 = Y[i]-Y[j]; S_ = np.zeros((n, 3, 3)); np.add.at(S_, i, w[:, None, None]*e0[:, :, None]*e1[:, None, :]); U, _, Vt = np.linalg.svd(S_); R = np.einsum('nji,nkj->nik', Vt, U); neg = np.linalg.det(R) < 0; Vt[neg, 2] *= -1; R[neg] = np.einsum('nji,nkj->nik', Vt[neg], U[neg])
        b = np.zeros((n, 3)); np.add.at(b, i, (w/2)[:, None]*np.einsum('nij,nj->ni', R[i]+R[j], e0)); Y[free] = Dff.solve(b[free]-D[free][:, fx] @ Y[fx])
    X[:] = Y; return free


def twist_of(R, ax):
    v = nz(np.cross(ax, [0.31, .2, .93])); w = R @ v; w = nz(w-ax*(w@ax)); return np.arctan2(np.cross(v, w)@ax, v@w)


# ── 骨と重み ─────────────────────────────────────
NAMES = list(B)+[n+q for n in FING for q in 'LR']+[n+q for n in HALF for q in 'LR']; N_ = NAMES.index


def half(W, a, h, b, t):
    """a と b の境を、間の骨 h を通して曲げる。t: b の割合（重みの合計はそのまま）"""
    tot = W[:, a]+W[:, h]+W[:, b]; W[:, a] = tot*np.clip(1-2*t, 0, 1); W[:, h] = tot*(1-np.abs(1-2*t)); W[:, b] = tot*np.clip(2*t-1, 0, 1)


def soft(X, adj, k, it):
    for _ in range(it): X = np.where(k[:, None], X*.45+(adj @ X)*.55, X)
    return X


def adjacency(F, n):
    import scipy.sparse as sp
    e = np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]); G = sp.coo_matrix((np.ones(len(e)*2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(n, n)).tocsr(); G.data[:] = 1; return sp.diags(1/np.maximum(np.asarray(G.sum(1)).ravel(), 1)) @ G


def weights(V, W0, n0, F):
    ADJ = adjacency(F, len(V))
    W = np.zeros((len(V), len(NAMES))); tk = lambda *p: sum(W0[:, i] for i, n in enumerate(n0) if n.startswith(p)); q0 = lambda q, *p: sum((W0[:, i] for i, n in enumerate(n0) if n.endswith('.'+q) and n.startswith(p)), np.zeros(len(V)))
    W[:, N_('Hips')] = tk('root', 'pelvis', 'spine05'); W[:, N_('Spine')] = tk('spine04', 'spine03'); W[:, N_('Chest')] = tk('spine02', 'spine01', 'breast', 'clavicle', 'shoulder01'); W[:, N_('Neck')] = tk('neck')
    z = V[:, 2]
    for q in 'LR':
        ar, fo, hd = q0(q, 'upperarm'), q0(q, 'lowerarm'), q0(q, 'wrist', 'metacarpal'); fg = q0(q, 'finger'); u, e, w = J['UpperArm'+q], J['Forearm'+q], J['Hand'+q]
        tot = ar+fo+hd; at = lambda a, b: (V-a) @ (b-a)/((b-a)@(b-a)); n = nz(nz(e-u)+nz(w-e)); te = sm(((V-e) @ n)/54+.5); tw = sm(((V-w) @ nz(w-e))/26+.62)
        a = at(u, e); up = tot*(1-te)*(1-tw); k = [np.interp(a, [.0, .22, .55, .9], y) for y in ([1, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, 1])]
        for m, x in zip(('UTwA', 'UTwB', 'UpperArm'), k): W[:, N_(m+q)] = up*x
        b = np.clip(at(e, w), 0, 1); k = [np.interp(b, [.05, .33, .66, .95], np.eye(4)[i]) for i in range(4)]; lo = tot*te*(1-tw)
        for m, x in zip(('Forearm', 'FTwA', 'FTwB', 'FTwist'), k): W[:, N_(m+q)] = lo*x
        W[:, N_('Hand'+q)] = tot*tw
        # 肘と手首：境の外側から内側へ、間の骨を通す
        m = tot*(1-tw)*np.interp(te, [0, .5, 1], [0, 1, 0]); g = W[:, N_('UpperArm'+q)]+W[:, N_('UTwB'+q)]+W[:, N_('Forearm'+q)]+W[:, N_('FTwA'+q)]+1e-9; m = np.minimum(m, g); f_ = 1-m/g
        A_ = np.clip(1-2*te, 0, 1); B_ = np.clip(2*te-1, 0, 1); sc = tot*(1-tw)
        ua_ = W[:, [N_('UTwA'+q), N_('UTwB'+q), N_('UpperArm'+q)]]; fa_ = W[:, [N_(x+q) for x in ('Forearm', 'FTwA', 'FTwB', 'FTwist')]]; ua_ = ua_/(ua_.sum(1, keepdims=True)+1e-9)*(sc*A_)[:, None]; fa_ = fa_/(fa_.sum(1, keepdims=True)+1e-9)*(sc*B_)[:, None]; W[:, [N_('UTwA'+q), N_('UTwB'+q), N_('UpperArm'+q)]] = ua_; W[:, [N_(x+q) for x in ('Forearm', 'FTwA', 'FTwB', 'FTwist')]] = fa_; W[:, N_('Elbow'+q)] = sc*(1-np.abs(1-2*te))
        half(W, N_('FTwist'+q), N_('Wrist'+q), N_('Hand'+q), np.where(tw > .001, W[:, N_('Hand'+q)]/(W[:, N_('Hand'+q)]+W[:, N_('FTwist'+q)]+1e-9), 0))
        # 肩：胸と上腕の境
        ch, ua = N_('Chest'), N_('UTwA'+q); s_ = np.abs(V[:, 0]) > 40; s_ &= (V[:, 0] > 0) == (q == 'L'); t = np.where(s_, W[:, ua]/(W[:, ua]+W[:, ch]+1e-9), 0); t0 = W[:, ch].copy(); half(W, ch, N_('Sh'+q), ua, t); W[~s_, ch] = t0[~s_]
        # 指
        for i, nm in enumerate(('Thumb',)+FN):
            for j in (1, 2, 3): W[:, N_(f'{nm}{j}{q}')] = q0(q, f'finger{i+1}-{j}')
        # 脚
        th, sh, ft = q0(q, 'upperleg'), q0(q, 'lowerleg'), q0(q, 'foot', 'toe'); t_, k_, f_ = J['Thigh'+q], J['Shin'+q], J['Foot'+q]; tot = th+sh; n = nz(nz(k_-t_)+nz(f_-k_)); tn = sm(((V-k_-[0, 4, 0]) @ n)/72+.5); W[:, N_('Thigh'+q)] = tot*(1-tn); W[:, N_('Shin'+q)] = tot*tn; half(W, N_('Thigh'+q), N_('Knee'+q), N_('Shin'+q), tn); W[:, N_('Foot'+q)] = ft
        hp, ti = N_('Hips'), N_('Thigh'+q); s_ = (V[:, 0] > 0) == (q == 'L'); t = np.where(s_, W[:, ti]/(W[:, ti]+W[:, hp]+1e-9), 0); t0 = W[:, [hp, ti]].copy(); half(W, hp, N_('Hip'+q), ti, t); W[np.ix_(~s_, [hp, ti])] = t0[~s_]
    hx = [N_(n+q) for n in FING+['Hand'] for q in 'LR']; f = W[:, hx].sum(1) > .95; tt = W[:, hx].sum(1); W[:, hx] = soft(W[:, hx], ADJ, f, 3); W[f] *= (tt[f]/W[np.ix_(f, hx)].sum(1))[:, None]
    for q, sg in (('L', 1), ('R', -1)):      # 肩・股・肘・膝の境をならす
        for a, rd in (('UpperArm', 78), ('Thigh', 70), ('Forearm', 34), ('Shin', 40)):
            k = np.linalg.norm(V-J[a+q], axis=1) < rd; W[:] = soft(W, ADJ, k, 5 if a in ('UpperArm', 'Thigh') else 2)
    W[:, N_('Head')] = np.clip(1-W.sum(1), 0, 1); W[W < np.sort(W, 1)[:, -4][:, None]] = 0; return W/W.sum(1, keepdims=True)


# ── 指の曲げ ─────────────────────────────────────
def axang(ax, deg): a = np.radians(deg); K = A([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K @ K


class Hand5:
    """指の関節の位置と曲げの軸（左手。休みの姿勢の体の座標）"""
    def __init__(s, jf):
        s.J = {n: [jf[f'finger{i+1}-{j}.L____head'] for j in (1, 2, 3)]+[jf[f'finger{i+1}-3.L____tail']] for i, n in enumerate(('Thumb',)+FN)}; s.ax = {}; s.up = {}; PP, HH, HW = M[:, 0], M @ OH.FWD, M @ A([0, -OH.FWD[2], OH.FWD[1]])
        for n, P in s.J.items():
            d = nz(P[3]-P[0]); s.up[n] = nz(PP-d*(PP@d))
            if n != 'Thumb': s.ax[n] = nz(np.cross(d, PP))
            else: v = nz(np.cross(P[1]-P[0], P[3]-P[1])); s.ax[n] = v; s.t2 = nz(np.cross(v, nz(P[1]-P[0])))

    def fk(s, n, q):
        """q: (開き, 曲げ1, 曲げ2, 曲げ3)。親指は (内へ寄せる, 立てる, 曲げ2, 曲げ3, ひねり) → [(回転, 付け根の位置)]*3, 指先"""
        P = s.J[n]; ax = s.ax[n]
        if n == 'Thumb': R = axang(s.ax[n], q[1]) @ axang(s.t2, q[0]) @ axang(nz(P[1]-P[0]), q[4])
        else: R = axang(s.up[n], q[0]) @ axang(ax, q[1])
        out = [(R, P[0])]; p = P[0]
        for i in (1, 2): p = p+R @ (P[i]-P[i-1]); R = R @ axang(ax, q[i+1]); out.append((R, p))
        return out, p+R @ (P[3]-P[2])


def edist(x, a, b):      # 楕円の柱（柄）までの距離。x: 手の座標
    k0 = np.hypot(x[:, 0]/a, x[:, 1]/b)+1e-9; k1 = np.hypot(x[:, 0]/a**2, x[:, 1]/b**2)+1e-9; return k0*(k0-1)/k1
NAT = dict(Index=(42, 62), Middle=(52, 66), Ring=(60, 66), Pinky=(66, 68))      # 握った時に、無理のない曲がり


def solve(V, W, H5, a, b, want, thumb, seed):
    """指の腹が柄に触れるまで、1本ずつ曲げる。want: 指ごとの (開き, 締め具合)"""
    from scipy.optimize import minimize
    loc = lambda x: (x-CEN) @ M; res = {}; caps = []
    for n in ('Pinky', 'Ring', 'Middle', 'Index', 'Thumb'):
        ks = [np.flatnonzero(W[:, N_(f'{n}{j}L')] > .55) for j in (1, 2, 3)]; X = [V[k] for k in ks]; r = {'Thumb': 6.3, 'Pinky': 4.4}.get(n, 5.1); P = H5.J[n]
        def cost(q, full=False):
            T, tip = H5.fk(n, q); d = [edist(loc((x-P[j]) @ T[j][0].T+T[j][1]), a, b) for j, x in enumerate(X)]; mn = [v.min() for v in d]; pts = [t[1] for t in T]+[tip]
            if n == 'Thumb': tg = CEN+M @ A(thumb[0], float); c = 8*((mn[2]+.3)/2)**2+3*(max(mn[1]-1.5, 0)/3)**2+((tip-tg)@(tip-tg))/((thumb[1]*1.5)**2)+sum((max(-v-.7, 0)*2.2)**2 for v in mn)+((q[2]-20)/18)**2+((q[3]-26)/16)**2+(q[4]/22)**2+(max(-q[2], 0)/4)**2+(max(-q[3], 0)/4)**2+(max(q[3]-70, 0)/6)**2+(max(q[2]-60, 0)/6)**2+(q[0]/24)**2+(q[1]/20)**2+(max(abs(q[0])-38, 0)/4)**2+(max(abs(q[1])-30, 0)/4)**2
            else: sl = want[n][1]; c = 1.2*((mn[0]-.6-sl)/3)**2*(1 if mn[0] > 0 else .5)+4*((mn[1]+.35-sl)/2)**2+5*((mn[2]+.35-sl)/2)**2+sum((max(-v-.8, 0)*2.5)**2 for v in mn)+((q[0]-want[n][0])/7)**2+((q[3]-.62*q[2])/14)**2+((q[2]-NAT[n][1])/26)**2+((q[1]-NAT[n][0])/26)**2+(max(4.5-loc(tip[None])[0, 0], 0)/1.5)**2+(max(-loc(T[2][1][None])[0, 0]-1, 0)/1.5)**2+(max(q[1]-88, 0)/5)**2+(max(q[2]-108, 0)/5)**2+(max(q[3]-72, 0)/5)**2+(max(-q[3], 0)/3)**2+(max(-q[2], 0)/3)**2
            for pa, pr in caps:      # ほかの指とぶつからない
                for u in range(3):
                    for v in range(3): c += (max(pr[v]+r*.93-segd(pts[u], pts[u+1], pa[v], pa[v+1]), 0)/.9)**2
            return (mn, pts) if full else c
        best = min((minimize(cost, s0, method='Nelder-Mead', options=dict(maxiter=1500, xatol=.02, fatol=1e-4, initial_simplex=np.vstack([s0]+[A(s0, float)+np.eye(len(s0))[i]*14 for i in range(len(s0))]))) for s0 in seed[n == 'Thumb']), key=lambda o: o.fun); mn, pts = cost(best.x, True); caps.append((pts, [r*.96, r*.93, r*.86])); res[n] = best.x.round(2).tolist(); print(n, res[n], 'すき間', np.round(mn, 1), round(best.fun, 2))
    return res


def segd(a, b, c, d):
    u, v, w = b-a, d-c, a-c; A_, B_, C_, D_, E_ = u@u, u@v, v@v, u@w, v@w; den = A_*C_-B_*B_; s = np.clip((B_*E_-C_*D_)/den, 0, 1) if den > 1e-6 else 0; t = np.clip((B_*s+E_)/C_, 0, 1); s = np.clip((B_*t-D_)/A_, 0, 1); q = w+u*s-v*t; return np.sqrt(q@q)


SEED = ([(0, 55, 50, 30), (0, 75, 35, 20), (0, 30, 70, 40)], [(20, 10, 20, 30, 0), (-20, 10, 20, 30, 0), (30, -20, 10, 20, 0), (0, 30, 30, 30, 0), (45, 20, 20, 20, 0)])
RELAX = dict(Thumb=(0, 0, 8, 10, 0), Index=(-3, 8, 14, 7), Middle=(0, 14, 18, 10), Ring=(3, 19, 21, 12), Pinky=(9, 22, 23, 13))      # 力の抜けた手
FLAT = {n: (0,)*(5 if n == 'Thumb' else 4) for n in ('Thumb',)+FN}


def head(V, F):
    """頭を設定画に合わせる：前後を詰め、顎の角を上げて細くし、顎の線をはっきりさせる"""
    ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); V = V.copy(); x, y, z = V.T; k = ss(z, 750, 782)
    y2 = -15+(y+15)*(1-.13*k); s = np.sign(x); ax = np.abs(x); f = ss(-y2, 14, 24)      # 耳より前
    zj = np.interp(y2, [-72, -58, -40, -28, -18], [768, 770, 775, 780, 786]); d = zj-z      # 今の顎の線からの深さ
    raise_ = np.interp(y2, [-70, -55, -38, -24], [9., 12, 16.5, 14])*f*ss(z, 752, 774)*(1-ss(z, 786, 842)); nar = .11*f*ss(z, 758, 776)*(1-ss(z, 786, 824))
    under = 4.2*f*ss(d, 0, 7)*(1-ss(d, 12, 30))*ss(ax, 8, 22); V[:, 0] = s*np.maximum(ax*(1-nar)-under, 0); V[:, 1] = y2; V[:, 2] = z+raise_
    # 耳：外へ出た所を種にして、奥のくぼみまで網目づたいに広げ、耳ごと一つの塊として動かす（中が裂けない）
    n = len(ax); w = ((ax > 40.3) & (z > 794) & (z < 848) & (y > -34) & (y < 6)).astype(float); q4 = F[(np.abs(V[F].mean(1)-[0, -15, 820]) < [70, 45, 50]).all(1)]; E = np.concatenate([q4[:, [i, (i+1) % 4]] for i in range(4)]); E = np.r_[E, E[:, ::-1]]
    for _ in range(3): m = w.copy(); np.maximum.at(m, E[:, 0], w[E[:, 1]]); w = m
    cnt = np.maximum(np.bincount(E[:, 0], minlength=n), 1); core = w > .5
    for _ in range(22): w = np.where(core, 1, np.maximum(w, 0)*.35+.65*np.bincount(E[:, 0], w[E[:, 1]], n)/cnt)
    c = A([39., -17., 819.]); q = (np.c_[ax, y2, z]-c)*A([1.10, 1.30, 1.18])+c+A([0, 2., 11.]); q = np.c_[s*q[:, 0], q[:, 1:]]; V = V*(1-w[:, None])+q*w[:, None]; V[:, 1] -= 9.5*k      # 頭は首より前に出る
    # 顎の線：耳たぶの下の角から顎先へ。線のすぐ下で首へ引っ込める。首には、耳の後ろから鎖骨へ下りる筋
    ax, y, z = np.abs(V[:, 0]), V[:, 1], V[:, 2]; d = jawline(y)-z; on = ss(-y, 24, 32)*ss(ax, 6, 16); side = 1-w; V[:, 0] -= np.sign(V[:, 0])*np.minimum(9.5*on*ss(d, .5, 7)*(1-ss(d, 22, 48))*side, ax*.5); V[:, 0] += np.sign(V[:, 0])*1.6*on*np.exp(-((d+3)/4.5)**2)*side
    m = np.exp(-(neckline(y, z)/5.5)**2)*ss(z, 742, 752)*(1-ss(z, 792, 806))*(ax > 8); V[:, 0] += np.sign(V[:, 0])*2.6*m
    # 頭蓋：額を生え際まで立て、頭の上まで丸く張る（髪に頼らず、頭だけで人の形にする）
    c = A([0, -26, 838.]); d = V-c; r = np.linalg.norm(d, axis=1)+1e-6; u = d/r[:, None]; p = 2.35; t = ((np.abs(u)/[46., 52, 66])**p).sum(1)**(-1/p); k = ss(V[:, 2], 838, 862)*(1-w); return c+u*(r+np.maximum(t-r, 0)*k)[:, None]


def jawline(y): return np.interp(y, [-100, -80, -62, -48, -38, -33, -29], [768, 772, 779, 785.5, 792, 799, 810])
def neckline(y, z): return ((y+13)*.90-(z-805)*.43)      # 首の筋からの隔たり（負: 前）


def rig():
    V, F, uv, UV, W0, n0, jf = fit(); V = head(V, F); W = weights(V, W0, n0, F); return V, F, uv, UV, W, Hand5(jf)


class Skin:
    """骨の動き（anim.Rig.solve の答え）→ 指と、関節の間の骨を足して、肌の点を動かす"""
    def __init__(s, V, W, H5, G): s.V, s.W, s.H, s.G = V, W, H5, G; s.mir = np.diag([-1., 1, 1])

    def fingers(s, D, P, q, g):
        """g: 指の曲げの表。左右同じ表を使い、右は鏡写し"""
        m = np.eye(3) if q == 'L' else s.mir; h = 'Hand'+q
        for n in s.H.J:
            T, _ = s.H.fk(n, g[n])
            for i, (R, p) in enumerate(T): b = f'{n}{i+1}{q}'; D[b] = D[h] @ m @ R @ m; P[b] = P[h]+D[h] @ (m @ p-J[h])

    def extra(s, D, P, gl, gr):
        from anim import rod
        for q, g in (('L', gl), ('R', gr)):
            mid = lambda a, b, w=.5: D[a] @ rod(w, D[a].T @ D[b])
            D['Sh'+q] = mid('Chest', 'UTwA'+q); P['Sh'+q] = P['UpperArm'+q]; D['Hip'+q] = mid('Hips', 'Thigh'+q); P['Hip'+q] = P['Thigh'+q]
            a, b = nz(P['Shin'+q]-P['Thigh'+q]), nz(P['Foot'+q]-P['Shin'+q]); D['Knee'+q] = mid('Thigh'+q, 'Shin'+q); P['Knee'+q] = P['Shin'+q]+(a-b)*KNEE; D['Hiza'+q] = D['Knee'+q]; P['Hiza'+q] = P['Shin'+q]-(a-b)*HIZA; D['Wrist'+q] = mid('FTwist'+q, 'Hand'+q); P['Wrist'+q] = P['Hand'+q]; s.fingers(D, P, q, g)
        return D, P

    def skin(s, D, P, V=None, W=None, rest=None):
        V, W = (s.V, s.W) if V is None else (V, W); X = np.zeros_like(V)
        for i, n in enumerate(NAMES):
            k = np.flatnonzero(W[:, i] > 0)
            if len(k): X[k] += W[k, i, None]*((V[k]-s.rest(n)) @ D[n].T+P[n])
        return X

    def rest(s, n):
        if n in J: return J[n]
        q = n[-1]; b = n[:-1]
        if b in HALF: return J[dict(Sh='UpperArm', Hip='Thigh', Knee='Shin', Wrist='Hand', Hiza='Shin')[b]+q]
        p = s.H.J[b[:-1]][int(b[-1])-1]; return p if q == 'L' else s.mir @ p
KNEE = 1.5; HIZA = 16.      # 膝は少し前へ出し、袴の膝前の布は、曲げるほど脚へ寄せる


def lerpg(a, b, t): return {n: tuple(np.array(a[n], float)*(1-t)+np.array(b[n], float)*t) for n in a}


def grab(q): return float(sm((q.get('lw', 0)-.7)/.28))      # 鞘を握る指は、手が届いてから閉じ、離れる前に開く


def hands_for(q, G):
    """動きの1コマ → 左右の指の形"""
    lw = grab(q); t = q.get('two', 0); h = q.get('hold', 1.); return lerpg(lerpg(G['relax'], G['sup'], t), G['saya'], lw), lerpg(G['relax'], G['main'], h)


if __name__ == '__main__':
    import json
    V, F, uv, UV, W, H5 = rig(); np.savez(os.environ['S']+'/base_fit.npz', V=V, F=F); hd = W[:, N_('HandL')] > .5; d = edist((V[hd]-CEN) @ M, 7., 9.4); print('手のひらと柄のすき間', d.min().round(2), ((V[hd]-CEN) @ M)[d.argmin()].round(1))
    G = dict(relax=RELAX, flat=FLAT)
    for nm, a, b, want, th in (('main', 7., 9.4, dict(Index=(2, .9), Middle=(1, .1), Ring=(0, -.2), Pinky=(0, -.3)), ((12.5, -3, 14), 4)), ('sup', 7., 9.4, dict(Index=(2, .5), Middle=(1, 0), Ring=(0, -.2), Pinky=(0, -.3)), ((12.5, -3, 13), 4)), ('saya', 6.8, 10.4, dict(Index=(2, .5), Middle=(1, .2), Ring=(0, .1), Pinky=(0, .1)), ((4, -12, 31), 5))): print('──', nm); G[nm] = solve(V, W, H5, a, b, want, th, SEED)
    json.dump(G, open(f'{ROOT}/art/base/grips.json', 'w'))
