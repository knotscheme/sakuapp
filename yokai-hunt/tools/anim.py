"""骨組みの計算（両手両足の位置決め）。動きの中身は motion.py。
座標は px（前=-y, 上=z, 本人の左=+x）。角度は度：x=前かがみ(+), y=横倒し, z=左を向く(+)。"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skeleton import SK
A = np.array; Z3 = np.array([0, 0, 1.]); nz = lambda v: v/(np.linalg.norm(v)+1e-9)


def eul(r):
    x, y, z = np.radians(r); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return A([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ A([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ A([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])


def frame(d, n):
    d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)


def ik(S, W, l1, l2, pole):
    v = W-S; L = np.linalg.norm(v); m = (l1+l2)*.995
    if L > m: v = v*m/L; L = m
    L = max(L, abs(l1-l2)+2); d = nz(v); a = (l1*l1-l2*l2+L*L)/(2*L); h = np.sqrt(max(l1*l1-a*a, 0)); p = nz(pole-d*(pole@d)); return S+d*a+p*h, S+d*L


class Rig:
    def __init__(s, who):
        s.who = who; s.B = SK[who]['bones']; s.names = list(s.B); s.par = {n: b[0] for n, b in s.B.items()}; s.j = {n: A(b[1], float) for n, b in s.B.items()}
        s.side = -1 if who == 'hero' else 1       # 武器を持つ手
        s.grip = (50, 15) if who == 'hero' else (84, 26); s.gap = 62 if who == 'hero' else 95; s.len = {}; s.mem = {}
        for k in 'LR':
            for a, b, c in (('UpperArm', 'Forearm', 'Hand'), ('Thigh', 'Shin', 'Foot')): s.len[a+k] = (np.linalg.norm(s.j[b+k]-s.j[a+k]), np.linalg.norm(s.j[c+k]-s.j[b+k]))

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
        G, d = A(p['grip'], float), nz(A(p['dir'], float)); two = float(p['two']); al, pn = s.grip; mk = 'L' if s.side > 0 else 'R'
        for k in 'LR': P['UpperArm'+k] = at('UpperArm'+k)
        for _ in range(40):      # 柄は両手の届く所まで引き寄せる
            mv = np.zeros(3)
            for k in 'LR':
                g = G if k == mk else G-d*s.gap; v = P['UpperArm'+k]-g; L = np.linalg.norm(v); lim = sum(s.len['UpperArm'+k])*.97+al*.35
                if L > lim: mv = mv+v/L*(L-lim)*(1 if k == mk else two)
            if np.linalg.norm(mv) < .3: break
            G = G+mv*.6
        ln = 385 if s.who == 'hero' else 425      # 武器の先を地面に埋めない
        if G[2]+d[2]*ln < 9: z = np.clip((9-G[2])/ln, -1, 1); h = nz(d*[1, 1, 0]); d = h*np.sqrt(1-z*z)+Z3*z
        for k in (mk, 'R' if mk == 'L' else 'L'):
            sg = 1 if k == 'L' else -1; U, Fo, H = 'UpperArm'+k, 'Forearm'+k, 'Hand'+k; main = k == mk; w = 1. if main else two; g = G if main else G-d*s.gap
            l1, l2 = s.len[U]; e0 = P[U]+nz(p['u'+k])*l1; free = e0+nz(p['a'+k])*l2; pole = D['Chest'] @ A([sg*p.get('elbow', .55), .45, -.8]); n1 = None
            if w > 0:
                # 手の甲の向き：肩から柄への向きを、武器と直角にしたもの。腕と武器が平行に近い時は、手首を前後に倒した側へ逃がす
                u = nz(g-P[U]); per = lambda v: v-d*(v@d); hv = nz(per(u)+per(D['Chest'] @ A([0, .45*-u[2], 0])+A([0, 0, -.05])))
                if 'hv'+k in p: hv = nz(per(p['hv'+k])); pole = p['el'+k]      # bake 済み
                for t in range(1 if 'hv'+k in p else 3):
                    Dh = frame(d, hv) @ frame(A([0., -1, 0]), A([0., 0, -1])).T; W = g-hv*al-Dh @ A([-sg*pn, 0, 0]); E, W1 = ik(P[U], W*w+free*(1-w), l1, l2, pole if 'hv'+k in p else pole*w+nz(e0-(P[U]+free)/2+1e-6)*(1-w))
                    if t < 2 and 'hv'+k not in p: hv = nz(hv+.45*per(nz(W1-E)))
            else: E, W1 = e0, free
            if w > 0: ax = nz(W1-P[U]); e = E-P[U]; s.mem['h0'+k] = hv; s.mem['e0'+k] = nz(e-ax*(e@ax))
            P[Fo], P[H] = E, W1; s.limb(D, P, U, Fo, H, E, W1, pole)
            if main: G = W1+Dh @ A([-sg*pn, 0, -al])
            Df = D[Fo] @ eul((0, 0, sg*-14)); D[H] = Dh if w > .99 else Df if w < .01 else frame(*(lambda M: (M[:, 0], M[:, 1]))(Dh*w+Df*(1-w)))
            F = 'Fingers'+k; P[F] = at(F); D[F] = D[H] @ eul((0, (p['curl'] if main else p['curl2']*(1-w)+p['curl']*w)*sg, 0))
        s.G, s.d = G, d
        if s.who == 'hero':
            for n in ('Cloth', 'Cloth2', 'Hair'): P[n] = at(n); D[n] = p[n] if n in p else D[s.par[n]]
        return D, P

    def limb(s, D, P, a, b, c, K, W, pole):
        j = s.j; n0 = np.cross(j[b]-j[a], j[c]-j[b]); n1 = np.cross(K-P[a], W-K); n1 = n1 if np.linalg.norm(n1) > 1 else np.cross(pole, W-K)
        D[a] = frame(K-P[a], n1) @ frame(j[b]-j[a], n0).T; D[b] = frame(W-K, n1) @ frame(j[c]-j[b], n0).T

    def bake(s, S, loop=False, sig=1.3):
        """手首と肘の向きを時間方向に続くように決め、姿勢に書き込む"""
        from scipy.ndimage import gaussian_filter1d as gs
        for q in S:
            for k in ('hvL', 'hvR', 'elL', 'elR'): q.pop(k, None)
        rec = []; s.mem = {}
        for q in (S): s.solve(q); rec.append(dict(s.mem))
        mode = 'wrap' if loop else 'nearest'
        for a, b in (('h0', 'hv'), ('e0', 'el')):
            for k in 'LR':
                ok = [i for i, r in enumerate(rec) if a+k in r]
                if not ok: continue
                V = np.array([rec[i if a+k in rec[i] else ok[0]][a+k] for i in range(len(S))]); V = gs(V, sig, axis=0, mode=mode)
                for q, v in zip(S, V): q[b+k] = nz(v)
        return S
