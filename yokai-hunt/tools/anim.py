"""骨組みの計算（両手両足の位置決め）。動きの中身は motion.py。
座標は px（前=-y, 上=z, 本人の左=+x）。角度は度：x=前かがみ(+), y=横倒し, z=左を向く(+)。"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skeleton import SK
A = np.array; Z3 = np.array([0, 0, 1.]); nz = lambda v: v/(np.linalg.norm(v)+1e-9)


def eul(r):
    x, y, z = np.radians(r); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return A([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ A([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ A([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])


mixv = lambda a, b, t: a*(1-t)+b*t


def nzr(v): return v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)


def frame(d, n):
    d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)


def ik(S, W, l1, l2, pole):
    v = W-S; L = np.linalg.norm(v); m = (l1+l2)*.995
    if L > m: v = v*m/L; L = m
    L = max(L, abs(l1-l2)+2); d = nz(v); a = (l1*l1-l2*l2+L*L)/(2*L); h = np.sqrt(max(l1*l1-a*a, 0)); p = nz(pole-d*(pole@d)); return S+d*a+p*h, S+d*L


def axis(u, a):
    K = A([[0, -u[2], u[1]], [u[2], 0, -u[0]], [-u[1], u[0], 0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K @ K


def rod(w, M):
    from scipy.spatial.transform import Rotation as Ro
    return Ro.from_rotvec(Ro.from_matrix(M).as_rotvec()*w).as_matrix()


def turnto(a, b):
    c = np.cross(a, b); s = np.linalg.norm(c); return axis(c/s, np.arctan2(s, a@b)) if s > 1e-6 else np.eye(3)


def swing(a, b, v):
    """a を b へ最短で向ける回転を v に掛ける（b, v は並びでもよい）"""
    c = np.cross(a, b); k = (a*b).sum(-1, keepdims=True); return v*k+np.cross(c, v)+c*(c*v).sum(-1, keepdims=True)/(1+k+1e-3)


def twist(M, ax):
    """回転 M のうち、軸 ax まわりのひねり"""
    from scipy.spatial.transform import Rotation as Ro
    q = Ro.from_matrix(M).as_quat(); a = 2*np.arctan2(q[:3]@ax, q[3]); return (a+np.pi) % (2*np.pi)-np.pi


# 鞘の置き方（腰の座標, 腰の付け根から）：口の位置, 鞘尻への向き, 刃の傾き（0=上, 90=外）。休み → 手を掛けた時 → 抜き切る時
SAYA = dict(rest=((62, -84, 22), (.40, .85, -.43), 8), ready=((66, -91, 21), (.62, .66, -.25), 90), out=((116, -62, 20), (.74, .20, -.42), 110))
PXM = 905/1.70; SR = .36**2/(2*.018)+.009; SC = A([.018-SR, 0, .36])*PXM; GRIP = A([0, 0, -.066])*PXM; OUT = .68/SR      # 反りの円の半径と中心, 柄を握る所, 抜き切る角度
REST = dict(two=0., pin=0., u=0., rdy=0., hold=1., lw=0., drag=0., bump=0., plant=0.)      # pin 刀が鞘にある / u 抜いた割合 / rdy 鞘を起こす / hold 利き手が柄を握る / lw 左手が鞘を握る / drag 先端を地面に預けて引きずる / bump 先端の跳ね / plant 先端を置いた場所から動かさない


HASUJI = float(os.environ.get('HASUJI', 36))      # 刃筋を通す強さ
CROSS = .40      # 二の腕が体の内側へ入ってよい限り（胸の横向きの成分）
class Rig:
    def __init__(s, who):
        s.who = who; s.B = SK[who]['bones']; s.names = list(s.B); s.par = {n: b[0] for n, b in s.B.items()}; s.j = {n: A(b[1], float) for n, b in s.B.items()}
        s.cut = True; s.side = -1 if who == 'hero' else 1       # 武器を持つ手
        s.hk = [n for n in s.names if n.startswith('Hk')]; s.gap = 60 if who == 'hero' else 95; s.wlen, s.wr = (385, 0) if who == 'hero' else (612, 38);      # 武器の先までの長さと、先の太さ
        s.tip = 7. if who == 'hero' else 5.; s.len = {}; s.mem = {}; s.open = 1; s.ew = 1.1; M, c, d = SK[who]['hand']; s.wl = d['wrist']; s.M = {'L': M, 'R': np.diag([-1, 1, 1]) @ M}
        s.body = (112, 112, 0, -4) if who == 'hero' else (138, 124, 0, -4)      # 手が入ってはいけない胴の楕円（左右, 前後, 中心）
        p0, p1 = np.meshgrid(np.radians(np.arange(0, 360, 9)), np.radians(np.arange(0, 360, 15)), indexing='ij'); s.grid = p0.ravel(), p1.ravel()
        for k in 'LR':
            for a, b, c in (('UpperArm', 'Forearm', 'Hand'), ('Thigh', 'Shin', 'Foot')): s.len[a+k] = (np.linalg.norm(s.j[b+k]-s.j[a+k]), np.linalg.norm(s.j[c+k]-s.j[b+k]))

    def saya(s, p):
        """鞘の口の位置と、向き（列：刃の側, 横, 鞘尻の向き）"""
        if 'lid' in p: return p['lid']
        r = np.clip(p.get('rdy', 0), 0, 1); u = np.clip(p.get('u', 0), 0, 1)*r; k = [A([*SAYA[n][0], *nz(A(SAYA[n][1], float)), SAYA[n][2]], float) for n in ('rest', 'ready', 'out')]; v = k[0]*(1-r)+k[1]*(r-u)+k[2]*u; d = nz(v[3:6]); e = nz(Z3-d*d[2]); o = np.cross(e, d); o = o if o[0] > 0 else -o; a = np.radians(v[6]); e = e*np.cos(a)+o*np.sin(a)
        R = p['Rh']; F = R @ np.stack([e, np.cross(d, e), d], 1)
        if 'sw' in p: F = turnto(F[:, 2], nz(F[:, 2]+p['sw']*(1-r)*(1-.8*np.clip(p.get('lw', 0), 0, 1)))) @ F      # 歩みに遅れて、鞘尻が揺れる
        return A(p['hip'], float)+R @ v[:3], F

    def sword(s, p):
        """鞘の中の刀：反りの円に沿って滑る → (握りの位置, 先への向き, 刃の向き)"""
        O, B = s.saya(p); a = -OUT*np.clip(p.get('u', 0), 0, 1.); Ry = A([[np.cos(a), 0, -np.sin(a)], [0, 1, 0], [np.sin(a), 0, np.cos(a)]]); return O+B @ (SC+Ry @ (GRIP-SC)), B @ Ry[:, 2], B @ Ry[:, 0]

    def tgt(s, q, k):
        """手 k が握る物：(位置, 親指側の向き, 度合い)"""
        if k == ('L' if s.side > 0 else 'R'): return A(q['grip'], float), nz(A(q['dir'], float)), q.get('hold', 1.)
        if q.get('lw', 0) > 0: O, B = s.saya(q); return O+B @ A([-.0012*PXM, 0, 30.]), -B[:, 2], q['lw']
        d = nz(A(q['dir'], float)); return q['grip']-d*s.gap, d, q['two']

    def solve(s, p):
        """姿勢 → 骨ごとの (回転の差分, 関節位置)。
        p: hip 腰の位置 / Rh Rs Rc Rk 腰・背・胸・頭の回転 / fL fR 足首の位置, FL FR 足の回転, kL kR 膝の向き
           uL aL uR aR 上腕と前腕の向き / grip dir 武器の握りと向き, w 武器の手, two もう片方の手を添える度合い"""
        j, D, P = s.j, {}, {}; P['Root'], D['Root'] = np.zeros(3), np.eye(3); P['Hips'], D['Hips'] = A(p['hip'], float), p['Rh']
        at = lambda n: P[s.par[n]]+D[s.par[n]] @ (j[n]-j[s.par[n]])
        P['Spine'] = at('Spine'); D['Spine'] = p['Rs']; P['Chest'] = at('Chest'); D['Chest'] = p['Rc']
        P['Neck'] = at('Neck'); D['Neck'] = p['Rn']; P['Head'] = at('Head'); D['Head'] = p['Rk']
        for k in 'LR':
            T, S, F = 'Thigh'+k, 'Shin'+k, 'Foot'+k; P[T] = at(T); f = A(p['f'+k], float); R = p['F'+k]
            low = min((R @ (A(s.B[F][2])-j[F]))[2], (R @ A([0, 26., 14-j[F][2]]))[2]); f[2] = max(f[2], 13-low)      # 爪先と踵を地面より上に
            K, W = ik(P[T], f, *s.len[T], p['k'+k]); P[S], P[F] = K, W; D[F] = R; s.limb(D, P, T, S, F, K, W, p['k'+k])
        for n in s.hk: P[n] = at(n)+p.get('hk', {}).get(n, 0); D[n] = D[s.par[n]]
        G, d = A(p['grip'], float), nz(A(p['dir'], float)); mk = 'L' if s.side > 0 else 'R'
        for k in 'LR': P['UpperArm'+k] = at('UpperArm'+k)
        for k in (mk, 'R' if mk == 'L' else 'L'):
            sg = 1 if k == 'L' else -1; U, Fo, H = 'UpperArm'+k, 'Forearm'+k, 'Hand'+k; main = k == mk; gt, dt, w = s.tgt(p, k); g, d_, w = (G, d, w) if main else (gt, dt, w) if p.get('lw', 0) > 0 else (G-d*s.gap, d, w)
            l1, l2 = s.len[U]; e0 = P[U]+nz(p['u'+k])*l1; free = e0+nz(p['a'+k])*l2; pole = e0-(P[U]+free)/2; pole = pole+D['Chest'] @ A([sg*.1, .25, -.2])*20
            if 'ov'+k in p:      # 手首の場所・手の向き・肘の向きを、じかに決める（パソコンを抱える、打つ）
                W0, Dh, el, m = p['ov'+k]; w = 1.; E, W1 = ik(P[U], A(W0, float)*m+free*(1-m), l1, l2, A(el, float)*m+nz(pole)*(1-m))
            elif w > 0:
                if 'hv'+k in p: f = nz(p['hv'+k]-d_*(p['hv'+k]@d_)); el = p['el'+k]
                else: f, el, s.viol = s.search(k, P[U], g, d_, D['Chest'], P['Chest'], s.mem.get(k))
                s.mem[k] = (f, el); Rw = s.hand(k, d_, f); W0 = g+Rw @ s.wl; E, W1 = ik(P[U], W0*w+free*(1-w), l1, l2, el*w+nz(pole)*(1-w)); Dh = Rw @ s.M[k].T
                if main:
                    s.f = f
                    if w > .99 and p.get('pin', 0) < .999: G = W1-Rw @ s.wl
            else: E, W1 = ik(P[U], free, l1, l2, pole)
            P[Fo], P[H] = E, W1; s.limb(D, P, U, Fo, H, E, W1, pole, D['Chest']); Df = D[Fo] @ eul((0, 0, sg*-14))
            if 'ov'+k in p: Dh = Df @ rod(p['ov'+k][3], Df.T @ Dh)
            D[H] = Dh if w > .99 else Df if w < .01 else Df @ rod(w, Df.T @ Dh)
            ax = nz(W1-E); tw = twist(D[H] @ D[Fo].T, ax); 
            for T, a in (('FTwA', 1/3), ('FTwB', 2/3), ('FTwist', 1.)): P[T+k] = at(T+k); D[T+k] = axis(ax, tw*a) @ D[Fo]
            # 肘は曲げの半分だけ回り、外へ少し張り出す。上腕のひねりは肩から肘へ少しずつ
            b_ = D[U].T @ D[Fo]; D['Elbow'+k] = D[U] @ rod(.5, b_); m_ = nz(E-P[U]); o_ = m_-ax; P['Elbow'+k] = E+o_*s.tip*.5
            r0 = nz(j[Fo]-j[U]); q0 = D['Chest'] @ r0; c_ = np.cross(q0, m_); s_ = np.linalg.norm(c_); sw_ = (axis(c_/s_, np.arctan2(s_, q0@m_)) if s_ > 1e-6 else np.eye(3)) @ D['Chest']; tu = twist(D[U] @ sw_.T, m_)
            for T, a in (('UTwA', 0.), ('UTwB', .5)): P[T+k] = P[U]; D[T+k] = axis(m_, tu*a) @ sw_
            c = p['curl2']*(1-w)+(p['curl'] if main else 78)*w; o = np.clip(1-c/78, 0, 1); o = 0 if w > .97 else max(o, 1.6*w*(1-w)); t = D[H] @ s.M[k][:, 2]*(1 if k == 'L' else -1)      # 開く時は、柄の軸まわりに指を起こす
            for n, a in (('Fingers', 48), ('Fingers2', 78), ('Thumb', 30)): pr = s.par[n+k]; P[n+k] = P[pr]+D[pr] @ (j[n+k]-j[pr]); D[n+k] = axis(t, np.radians(a*o)*s.open) @ D[pr]
        if p.get('pin', 0) > .999: G, d, s.f = s.sword(p)
        elif p.get('pin', 0) > 0: s.f = nz(mixv(s.f, s.sword(p)[2], p['pin']))
        s.G, s.d = G, d
        if s.who == 'hero':
            for n in ('Cloth', 'Cloth2', 'Hair'): P[n] = at(n); D[n] = p[n] if n in p else D[s.par[n]]
        return D, P

    def limb(s, D, P, a, b, c, K, W, pole, C=None):
        j = s.j; n0 = np.cross(j[b]-j[a], j[c]-j[b]); n1 = np.cross(K-P[a], W-K); n1 = n1 if np.linalg.norm(n1) > 1 else np.cross(pole, W-K)
        if C is not None: n1 = n1/np.prod(s.len[a])+.22*swing(C @ nz(j[b]-j[a]), nz(K-P[a]), C @ nz(n0))      # 肘がほぼ伸びた時に、腕が軸まわりに回ってしまわないように
        D[a] = frame(K-P[a], n1) @ frame(j[b]-j[a], n0).T; D[b] = frame(W-K, n1) @ frame(j[c]-j[b], n0).T

    def hand(s, k, d, f):
        """手の座標 (p, f, t) の向き。t=武器の先"""
        p = np.cross(f, d)*(1 if k == 'L' else -1); return np.stack([p, f, d], 1)

    def search(s, k, U, g, d, C, Cp, prev=None):
        """柄を握ったまま、手首・ひねり・肘が最も楽になる持ち方を探す → (拳の向き, 肘の向き, はみ出し)"""
        sg = 1 if k == 'L' else -1; l1, l2 = s.len['UpperArm'+k]; a0 = nz(np.cross(d, [.3, .5, .81])); b0 = np.cross(d, a0); ph, ps = s.grid; best = None; ps = ps-0
        for it in range(3):
            f = np.cos(ph)[:, None]*a0+np.sin(ph)[:, None]*b0; p = np.cross(f, d)*sg; W = g+p*s.wl[0]+f*s.wl[1]+d*s.wl[2]; v = W-U; L = np.linalg.norm(v, axis=1); far = np.maximum(L-(l1+l2)*.985, 0); u = v/L[:, None]; Lc = np.clip(L, abs(l1-l2)+4, (l1+l2)*.985)
            a = (l1*l1-l2*l2+Lc**2)/(2*Lc); h = np.sqrt(np.maximum(l1*l1-a*a, 0)); r = C @ A([sg*.55, .40, -.75]); e1 = r-u*(u@r)[:, None]; e1 /= np.linalg.norm(e1, axis=1, keepdims=True)+1e-6; e2 = np.cross(u, e1); q = np.cos(ps)[:, None]*e1+np.sin(ps)[:, None]*e2; E = U+u*a[:, None]+q*h[:, None]; W = U+u*Lc[:, None]
            fa = (W-E)/l2; flex = np.degrees(np.arcsin(np.clip((fa*p).sum(1), -1, 1))); fw = (fa*f).sum(1); dev = np.degrees(np.arcsin(np.clip(fa@d, -1, 1)))-29; n = np.cross(E-U, W-E); sn = np.linalg.norm(n, axis=1); n = n/(sn[:, None]+1e-6)*sg; pp = p-fa*(p*fa).sum(1)[:, None]; tw = np.degrees(np.arctan2((np.cross(n, pp)*fa).sum(1), (n*pp).sum(1))); st = np.clip(sn/(l1*l2)/.35, 0, 1)
            over = np.maximum(np.abs(flex)-42, 0)+np.maximum(dev-36, 0)+np.maximum(-32-dev, 0)+np.maximum(.22-fw, 0)*60; ot = np.maximum(np.abs(tw)-92, 0)*st
            j_ = s.j; u0 = j_['Forearm'+k]-j_['UpperArm'+k]; h0 = nz(np.cross(u0, j_['Hand'+k]-j_['Forearm'+k])); m_ = (E-U)/l1; hs = swing(C @ nz(u0), m_, np.broadcast_to(C @ h0, m_.shape)); nn = n*sg; tu = np.degrees(np.arctan2((np.cross(hs, nn)*m_).sum(1), (hs*nn).sum(1)))      # 上腕のひねり
            loc = (((E+W)/2-Cp) @ C)/A([s.body[0]*.90, s.body[1]*.82, 1e9]); lo2 = ((E-Cp) @ C)/A([s.body[0]*.80, s.body[1]*.70, 1e9]); ins = np.maximum(1-np.linalg.norm(loc[:, :2], axis=1), 0)+np.maximum(1-np.linalg.norm(lo2[:, :2], axis=1), 0)
            J = (flex/38)**2*.5+(np.where(dev > 0, dev/34, dev/28))**2*.5+(tw/75)**2*.9*st+s.ew*(1-np.cos(ps))+5*np.maximum(-.1-np.cos(ps), 0)+3.*np.maximum(((E-np.maximum(U[2], W[:, 2])[:, None])[:, 2])/l1+.12, 0)+(over/7)**2+over*.4+(ot/14)**2+(far/6)**2+ins*9+np.maximum((E-U)[:, 2]/l1, 0)*.6+(np.maximum(np.abs(tu)-60, 0)/14)**2*st+(np.maximum(m_ @ C[:, 0]*-sg-CROSS, 0)/.07)**2
            if getattr(s, 'full', False): return f, q, J
            if prev is not None: J = J+1.6*(1-f@prev[0])+.8*(1-q@prev[1])
            i = J.argmin(); best = (f[i], q[i], dict(over=over[i], twist=ot[i], far=far[i], ins=ins[i], dev=dev[i], flex=flex[i], tw=tw[i], fa=fa[i])); w = (.16, .045)[min(it, 1)]
            ph, ps = [ (c[i]+np.linspace(-w, w, 13)[ix]) for c, ix in ((ph, np.repeat(np.arange(13), 13)), (ps, np.tile(np.arange(13), 13)))]
        return best

    def base(s, p):
        """胸と肩の位置だけ求める"""
        j = s.j; H = A(p['hip'], float); S = H+p['Rh'] @ (j['Spine']-j['Hips']); C = S+p['Rs'] @ (j['Chest']-j['Spine']); return C, {k: C+p['Rc'] @ (j['UpperArm'+k]-j['Chest']) for k in 'LR'}, H

    def cands(s, k, U, g, d, C, Cp):
        """拳の向きごとに、最も楽な肘の位置とその無理の大きさ（つなぎの候補）"""
        s.full = True; f, q, J = s.search(k, U, g, d, C, Cp); s.full = False; nf = 40; J = J.reshape(nf, -1); b = J.argmin(1); ix = np.arange(nf)*J.shape[1]+b; return f[ix], q[ix], J.ravel()[ix]

    def hasuji(s, S, loop):
        """刃筋：刀が速く動いている間、刃を向けるべき方向と、その強さ。振り出しの少し前から向きを作る"""
        from scipy.ndimage import gaussian_filter1d as gs, maximum_filter1d as mx
        n = len(S); mode = 'wrap' if loop else 'nearest'
        if s.who != 'hero' or n < 3 or not s.cut: return np.zeros((n, 3)), np.zeros(n)
        G, d = A([q['grip'] for q in S], float), A([nz(A(q['dir'], float)) for q in S]); T = G+d*s.wlen*.6; v = (np.roll(T, -1, 0)-np.roll(T, 1, 0))/2
        if not loop: v[0], v[-1] = T[1]-T[0], T[-1]-T[-2]
        v = v-d*(v*d).sum(1, keepdims=True); sp = np.linalg.norm(v, axis=1); free = A([min(1, 2*(1-q.get('pin', 0)))*(q.get('hold', 1.) > .9) for q in S], float); top = (sp*free).max(); m = np.zeros((n, 3))
        if top < 100: return m, np.zeros(n)      # 斬っていない動き
        w = np.zeros(n); on = np.flatnonzero(sp*free > .30*top)
        for r in np.split(on, np.flatnonzero(np.diff(on) > 1)+1):      # 振りかぶりは縛らず、斬る振りだけ
            if len(r) and sp[r].max() > .66*top: w[r] = np.clip((sp[r]/top-.24)/.22, 0, 1)
        for i in range(n):      # 遅い所は、近くの速い所の向きを借りる
            j = np.arange(max(0, i-3), min(n, i+4)); g = w[j]**2*sp[j]*np.exp(-((j-i)/1.1)**2); x = (v[j]/(sp[j][:, None]+1e-6)*g[:, None]).sum(0); x = x-d[i]*(x@d[i]); L = np.linalg.norm(x); m[i] = x/L if L > 1e-6 else 0
        return m, gs(mx(w, 3, mode=mode), .8, mode=mode)*free

    def fit(s, k, U, g, d, f, C, Cp):
        """柄の位置 g・向き d・刃 f（並び）で握った時の、いちばん楽な肘での無理の大きさ"""
        sg = 1 if k == 'L' else -1; l1, l2 = s.len['UpperArm'+k]; p = np.cross(f, d)*sg; W = g+p*s.wl[0]+f*s.wl[1]+d*s.wl[2]; v = W-U; L = np.linalg.norm(v, axis=1); far = np.maximum(L-(l1+l2)*.985, 0); u = v/L[:, None]; Lc = np.clip(L, abs(l1-l2)+4, (l1+l2)*.985); a = (l1*l1-l2*l2+Lc**2)/(2*Lc); h = np.sqrt(np.maximum(l1*l1-a*a, 0))
        r = C @ A([sg*.55, .40, -.75]); e1 = nzr(r-u*(u@r)[:, None]); e2 = np.cross(u, e1); ps = np.radians(np.arange(-120, 121, 20)); q = np.cos(ps)[None, :, None]*e1[:, None]+np.sin(ps)[None, :, None]*e2[:, None]; E = U+(u*a[:, None])[:, None]+q*h[:, None, None]; W = (U+u*Lc[:, None])[:, None]
        fa = (W-E)/l2; p, f, d = p[:, None], f[:, None], d[:, None]; dot = lambda x, y: (x*y).sum(-1); lat = np.degrees(np.arcsin(np.clip(dot(fa, p), -1, 1))); fw = dot(fa, f); dev = np.degrees(np.arcsin(np.clip(dot(fa, d), -1, 1)))-29; n = np.cross(E-U, W-E); sn = np.linalg.norm(n, axis=-1); n = n/(sn[..., None]+1e-6)*sg; pp = p-fa*dot(p, fa)[..., None]; tw = np.degrees(np.arctan2(dot(np.cross(n, pp), fa), dot(n, pp))); st = np.clip(sn/(l1*l2)/.35, 0, 1)
        over = np.maximum(np.abs(lat)-40, 0)+np.maximum(dev-38, 0)+np.maximum(-32-dev, 0)+np.maximum(.22-fw, 0)*60; ot = np.maximum(np.abs(tw)-88, 0)*st; j_ = s.j; u0 = j_['Forearm'+k]-j_['UpperArm'+k]; h0 = nz(np.cross(u0, j_['Hand'+k]-j_['Forearm'+k])); m_ = (E-U)/l1; hs = swing(C @ nz(u0), m_, np.broadcast_to(C @ h0, m_.shape)); nn = n*sg; tu = np.degrees(np.arctan2(dot(np.cross(hs, nn), m_), dot(hs, nn)))
        lo = (((E+W)/2-Cp) @ C)/A([s.body[0]*.90, s.body[1]*.82, 1e9]); l2_ = ((E-Cp) @ C)/A([s.body[0]*.80, s.body[1]*.70, 1e9]); ins = np.maximum(1-np.linalg.norm(lo[..., :2], axis=-1), 0)+np.maximum(1-np.linalg.norm(l2_[..., :2], axis=-1), 0)
        J = (lat/36)**2*.5+(dev/34)**2*.4+(tw/75)**2*.8*st+.7*(1-np.cos(ps))+(over/7)**2+over*.4+(ot/14)**2+(far[:, None]/6)**2+ins*9+(np.maximum(np.abs(tu)-60, 0)/14)**2*st+2.*np.maximum((E-U)[..., 2]/l1-.35, 0)+(np.maximum(m_ @ C[:, 0]*-sg-CROSS, 0)/.07)**2; i = J.argmin(1); r_ = np.arange(len(i)); return J[r_, i], q[r_, i]

    def reach(s, S, loop):
        """刃筋を通したまま手首に無理が出ないよう、振っている間の拳の通り道と刀の傾きを直す"""
        from scipy.ndimage import gaussian_filter1d as gs
        mk = 'L' if s.side > 0 else 'R'; ok = 'R' if mk == 'L' else 'L'; g1 = A([-75., -50, -25, 0, 25, 50, 75]); D = np.stack(np.meshgrid(g1, g1, g1, indexing='ij'), -1).reshape(-1, 3); T_ = [(a, b) for a in (-.35, 0, .35) for b in (-.30, 0, .30)]
        ha, hw = s.hasuji(S, loop); idx = np.flatnonzero(hw > .04)
        if not len(idx): return
        for run in np.split(idx, np.flatnonzero(np.diff(idx) > 1)+1):
            Js, Ts = [], []
            for i in run:
                q = S[i]; Cp, U, _ = s.base(q); C = q['Rc']; g, d = A(q['grip'], float), nz(A(q['dir'], float)); e = ha[i]; J = np.zeros((len(T_), len(D)))
                hc = Cp+C @ (s.j['Neck']-s.j['Chest'])+q['Rn'] @ (s.j['Head']-s.j['Neck'])+q['Rk'] @ (A([0, 0, 824.])-s.j['Head']); hr = A([84., 104., 113.]); ts = np.linspace(-s.gap-34, s.wlen, 24)
                for j, (a, b) in enumerate(T_):      # a: 振りの面の中の傾き, b: 刃先の円の傾き（面を少し寝かせる）
                    d1 = nz(d+e*a); c = np.cross(d1, e); d1 = nz(d1+c*b); f1 = nz(e-d1*(e@d1)); G = g+D @ C.T+(d-d1)*s.wlen*.25; n = len(D); bd = lambda v: np.broadcast_to(v, (n, 3)); J[j] = s.fit(mk, U[mk], G, bd(d1), bd(f1), C, Cp)[0]+(a*a+b*b)*7
                    if q['two'] > .5 and q.get('lw', 0) <= 0: J[j] += s.fit(ok, U[ok], G-d1*s.gap, bd(d1), bd(f1), C, Cp)[0]
                    c_ = ((G-Cp) @ C)[:, :2]/A(s.body[:2]); J[j] += np.maximum(1.12-np.linalg.norm(c_, axis=1), 0)*30+(D**2).sum(1)/3600.
                    l = ((G[:, None]+d1*ts[None, :, None]-hc) @ q['Rk'])/hr; J[j] += np.maximum(1.08-np.linalg.norm(l, axis=2).min(1), 0)*60      # 刀の線は、頭を通らない
                Js.append(J.min(0)); Ts.append(J.argmin(0))
            K = ((D[:, None]-D[None])**2).sum(-1)/500.; n0 = (D**2).sum(1)/700.; cost = Js[0]*hw[run[0]]+n0; back = []
            for J, i in zip(Js[1:], run[1:]): t = cost[:, None]+K; j = t.argmin(0); back.append(j); cost = t[j, np.arange(len(j))]+J*hw[i]
            cost = cost+n0; j = cost.argmin(); o = [j]
            for b in back[::-1]: j = b[j]; o.append(j)
            o = o[::-1]; n = len(S); X, R_, w = np.zeros((n, 3)), np.zeros((n, 2)), np.zeros(n)
            for i, j, t in zip(run, o, Ts): X[i], R_[i], w[i] = D[j], T_[t[j]], hw[i]
            m = 'wrap' if loop else 'nearest'; wd = gs(w, 1.5, mode=m)+1e-3; X, R_ = [gs(v*w[:, None], 1.5, axis=0, mode=m)/wd[:, None] for v in (X, R_)]; a_ = np.clip(gs(w, 2.2, mode=m)*1.25, 0, 1)
            for i, q in enumerate(S):
                a_[i] *= 1-q.get('pin', 0)
                if a_[i] < .004: continue
                d = nz(A(q['dir'], float)); e = ha[i]; e = e if np.linalg.norm(e) > .5 else 0*d; d1 = nz(d+e*R_[i][0]*a_[i]); d1 = nz(d1+np.cross(d1, e)*R_[i][1]*a_[i]); q['grip'] = q['grip']+q['Rc'] @ X[i]*a_[i]+(d-d1)*s.wlen*.25; q['dir'] = d1

    def path(s, k, S, idx, loop):
        """候補を全コマ通してつなぎ、急に持ち替えない、無理の最も少ない並びを選ぶ"""
        mk = 'L' if s.side > 0 else 'R'; c = []; ha, hw = s.hasuji(S, loop)
        for i in idx: q = S[i]; s.ew = 1.1 if q['two'] > .3 else 3.; Cp, U, _ = s.base(q); g, d, _ = s.tgt(q, k); f, e, J = s.cands(k, U[k], g, d, q['Rc'], Cp); J = J+400*q['pin']*(1-f @ s.sword(q)[2]) if k == mk and q.get('pin', 0) > 0 else J; J = J+HASUJI*hw[i]*(1-f @ ha[i])*(k == mk or (q['two'] > .3 and q.get('lw', 0) <= 0)); L = q['Rc'] if S[0].get('spun') else np.eye(3); c.append((f @ L, e @ L, J))      # 体ごと回る技は、胸を基準に持ち方をつなぐ
        seq = list(range(len(c)))*(3 if loop else 1); cost = c[seq[0]][2]; back = []
        for a, b in zip(seq[:-1], seq[1:]): T = 26*(1-c[a][0] @ c[b][0].T)+12*(1-c[a][1] @ c[b][1].T)+cost[:, None]; j = T.argmin(0); back.append(j); cost = T[j, np.arange(len(j))]+c[b][2]
        j = cost.argmin(); o = [j]
        for b in back[::-1]: j = b[j]; o.append(j)
        o = o[::-1]; o = o[len(c):2*len(c)] if loop else o; return A([c[i][0][j] for i, j in enumerate(o)]), A([c[i][1][j] for i, j in enumerate(o)])

    def measure(s, k, U, g, d, f, el):
        """実際に腕を曲げてみた時の、手首・ひねり・届かなさ"""
        f = nz(f-d*(f@d)); l1, l2 = s.len['UpperArm'+k]; R = s.hand(k, d, f); W0 = g+R @ s.wl; E, W = ik(U, W0, l1, l2, el); fa = nz(W-E); sg = 1 if k == 'L' else -1; n = np.cross(E-U, W-E); st = np.clip(np.linalg.norm(n)/(l1*l2)/.35, 0, 1); n = nz(n)*sg; p = R[:, 0]; pp = p-fa*(p@fa)
        return dict(dev=np.degrees(np.arcsin(np.clip(fa@d, -1, 1)))-29, flex=np.degrees(np.arctan2(fa@p, fa@f)), tw=np.degrees(np.arctan2(np.cross(n, pp)@fa, n@pp))*st, fa=fa, pull=W-W0)

    def push(s, p):
        """手が胴に埋まらず、両手が届く所へ、柄を動かす"""
        C, U, H = s.base(p); G, d = A(p['grip'], float), nz(A(p['dir'], float)); two = p['two'] > .5; mk = 'L' if s.side > 0 else 'R'; ok = 'R' if mk == 'L' else 'L'; up = (C-H)/np.linalg.norm(C-H); F = p['Rc']
        hc = C+p['Rc'] @ (s.j['Neck']-s.j['Chest'])+p['Rn'] @ (s.j['Head']-s.j['Neck'])+p['Rk'] @ (A([0, 0, 824.])-s.j['Head']) if mk == 'R' and p.get('pin', 0) < .5 else None; hr = A([84., 104., 113.]); ts = np.linspace(-s.gap-34, s.wlen, 44)      # 頭。刀の線がここを通らないように
        for it in range(6):
            G0 = G
            for _ in range(12 if hc is not None else 0):
                l = (G+d*ts[:, None]-hc) @ p['Rk']/hr; m = np.linalg.norm(l, axis=1); i = m.argmin()
                if m[i] >= 1: break
                o = l[i]*hr+A([0, -14., 10.]); o = p['Rk'] @ o; o = nz(o-d*(o@d)); G = G+o*max((1-m[i])*70, 2.)
            for _ in range(8):
                mv = np.zeros(3)
                for q in ([G, G-d*s.gap, G-d*(s.gap+30)] if two else [G]):
                    c = H+up*np.clip((q-H)@up, -60, 260); l = (q-c) @ F; e = A([l[0]/s.body[0], l[1]/s.body[1]]); m = np.linalg.norm(e); hgt = (q-H)@up
                    if m < 1 and -140 < hgt < 235: o = A([l[0]/s.body[0]*.7, min(l[1]/s.body[1], -.12) if l[1] < 30 or two else l[1]/s.body[1], 0]); mv = mv+F @ (nz(o)*(1-m)*s.body[1]*.8)
                if np.linalg.norm(mv) < .5: break
                G = G+mv*.6
            for _ in range(8):      # 二の腕が胸を横切らないように、反対側へ伸ばす手は体の前へ出す
                mv = np.zeros(3)
                for k, q in ((mk, G), (ok, G-d*s.gap)):
                    if s.who == 'hero' and (k == mk and p.get('pin', 0) < .5 or k == ok and two and p.get('lw', 0) <= 0):
                        sg = 1 if k == 'L' else -1; l1 = s.len['UpperArm'+k][0]; l = (q-U[k]) @ F; m = -sg*l[0]/l1; need = np.clip((m-.35)/.65, 0, 1)*.98*l1+max(m-1.3, 0)*.5*l1; ov = max(m-1.52, 0)*l1; mv = mv+F @ A([sg*ov, min(0, -need-l[1]), 0])
                if np.linalg.norm(mv) < .5: break
                G = G+mv*.6
            for _ in range(10):
                mv = np.zeros(3)
                for k, q in ((mk, G), (ok, G-d*s.gap)):
                    if k == mk or two:
                        v = U[k]-q; L = np.linalg.norm(v); lim = sum(s.len['UpperArm'+k])*.96+np.linalg.norm(s.wl)*.45
                        if L > lim: mv = mv+v/L*(L-lim)
                if np.linalg.norm(mv) < .5: break
                G = G+mv*.55
            if np.linalg.norm(G-G0) < .5: break
        return G

    def ground(s, q):
        """引きずっている間は、先端が地面に触れる向きにする"""
        w = q.get('drag', 0.)
        if w > .001: d = nz(A(q['dir'], float)); z = np.clip((s.wr+q.get('bump', 0.)-q['grip'][2])/s.wlen, -.97, .5); h = nz(d*[1, 1, 0])*np.sqrt(1-z*z); q['dir'] = nz(mixv(d, h+Z3*z, w))

    def rest_pose(s, p):
        """止まった姿勢の持ち方を、落ち着くまで直しておく"""
        S = [dict(p) for _ in range(3)]; s.bake(S, False, 1., 12); return {k: v for k, v in S[1].items() if k[:2] not in ('hv', 'el')}

    def shoulders(s, S, mode):
        """空いた腕の肩のひねりを、人の可動域（60度）に収める。直した所は前後となじませる"""
        from scipy.ndimage import gaussian_filter1d as gs, maximum_filter1d as mx
        for k in 'LR':
            r = nz(s.j['Forearm'+k]-s.j['UpperArm'+k]); h = nz(np.cross(r, s.j['Hand'+k]-s.j['Forearm'+k])); o, c, w = [], [], []
            for q in S:
                m, a = nz(q['u'+k]), nz(q['a'+k]); C = q['Rc']; hs = nz(swing(C @ r, m, C @ h)); n = np.cross(m, a); t = np.arctan2(np.cross(hs, n)@m, hs@n) if np.linalg.norm(n) > .02 else 0.; x = np.clip(t, -1.05, 1.05)-t; b = axis(m, x) @ a
                x_ = (1 if k == 'L' else -1)*(C.T @ m)[0]
                if x_ < -CROSS and s.tgt(q, k)[2] < .99: mc = C.T @ m; mc[0] = -CROSS*(1 if k == 'L' else -1); mc[1] = min(mc[1], -.35); q['u'+k] = C @ nz(mc)
                if abs(t) > 2.: b = nz(m+.45*nz(np.cross(hs, m)))      # 肘が逆に折れている所は、軽く曲げた自然な形へ
                o.append(a); c.append(C.T @ b); w.append(min(1, abs(x)/.25)*(s.tgt(q, k)[2] < .99))
            if max(w) <= 0: continue
            w = gs(mx(A(w), 7, mode=mode), 2., mode=mode); c = gs(A(c), 3., axis=0, mode=mode)
            for q, a, b, e in zip(S, o, c, w): q['a'+k] = nz(mixv(a, q['Rc'] @ nz(b), min(1, e)))

    def bake(s, S, loop=False, sig=1.3, rounds=9):
        """動き全体を通して、武器の位置と向きを人の可動域に収め、手首と肘の向きを姿勢に書き込む"""
        from scipy.ndimage import gaussian_filter1d as gs
        mode = 'wrap' if loop else 'nearest'; mk = 'L' if s.side > 0 else 'R'; n = len(S); ln = s.wlen; lo = 9+s.wr*.8; w_ = max(sig, 1.6)
        if s.who == 'hero' and HASUJI > 0 and n > 3:
            for _ in range(3): s.reach(S, loop)
        s.shoulders(S, mode); free = A([1-q.get('pin', 0.) for q in S]); fr = np.sqrt(np.clip(free, 0, 1))*(free > .001)      # 鞘にある間の刀は動かさない
        for r in range(rounds):
            for q in S:
                if q.get('pin', 0) > .999: q['grip'], q['dir'], _ = s.sword(q)
            dG = A([(s.push(q)-q['grip'])*a if a > 0 else np.zeros(3) for q, a in zip(S, fr)]); dG = gs(dG, w_, axis=0, mode=mode)*(fr > 0)[:, None]
            for q, a in zip(S, dG): q['grip'] = q['grip']+a; q['dir'] = nz(q['dir']); s.ground(q)
            rot = np.zeros((n, 3)); mv = np.zeros((n, 3)); worst = 0
            for k in 'LR':
                idx = [i for i in range(n) if s.tgt(S[i], k)[2] > .004]
                if not idx: continue
                runs = np.split(idx, np.flatnonzero(np.diff(idx) > 1)+1)
                for run in runs:
                    f, el = s.path(k, S, run, loop and len(run) == n); m_ = mode if len(run) == n else 'nearest'; f, el = gs(f, sig, axis=0, mode=m_), gs(el, sig, axis=0, mode=m_)
                    for i, a, b in zip(run, f, el):
                        if S[0].get('spun'): a, b = S[i]['Rc'] @ a, S[i]['Rc'] @ b
                        q = S[i]; pin = q.get('pin', 0) if k == mk else 0; q['hv'+k], q['el'+k] = nz(mixv(a, s.sword(q)[2], pin) if pin > 0 else a), nz(b); _, U, _ = s.base(q); g, d, _ = s.tgt(q, k); v = s.measure(k, U[k], g, d, q['hv'+k], q['el'+k]); w = fr[i]*(1. if k == mk else .8*(q['two'] > .6 and q.get('lw', 0) <= 0))
                        x = max(v['dev']-37, 0)+min(v['dev']+34, 0); t = np.sign(v['tw'])*max(abs(v['tw'])-94, 0); rot[i] += w*(nz(np.cross(v['fa'], d))*np.radians(x)-v['fa']*np.radians(t)*.7); mv[i] += v['pull']*w*.5; worst = max(worst, abs(x)*w, abs(t)*w)
            for i, q in enumerate(S):      # 先端を地面に埋めない
                z = q['grip'][2]+q['dir'][2]*ln
                if z < lo and fr[i] > 0 and q.get('drag', 0) < .9: a = np.arcsin(np.clip((lo-q['grip'][2])/ln, -1, 1))-np.arcsin(np.clip(q['dir'][2], -1, 1)); rot[i] += nz(np.cross(q['dir'], Z3))*min(a, .6)*1.3; worst = max(worst, lo-z)
            if worst < 2 or r == rounds-1: break
            rot, mv = gs(rot, w_, axis=0, mode=mode), gs(mv, w_, axis=0, mode=mode)
            rot, mv = rot*((fr > 0)*A([1-q.get('plant', 0.) for q in S]))[:, None], mv*(fr > 0)[:, None]
            for q, a, b in zip(S, rot, mv): t = np.linalg.norm(a); q['dir'] = nz(axis(a/(t+1e-9), min(t, .5)) @ q['dir']); q['grip'] = q['grip']+b
        return S
