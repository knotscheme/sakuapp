"""パソコンを持つ手の形。板に触れて、食い込まない指の曲げを求める → art/base/pc_grips.json
plate: 下から支える / hook: 縁に指を掛けて抱える / type: 打つ。座標は手首が原点の (指先へ, 手のひらへ, 横)"""
import json, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import body_base as B
A = np.array; V_, _, _, _, W_, H = B.rig(); NM = B.NAMES; I = {n: i for i, n in enumerate(NM)}; FN = ('Index', 'Middle', 'Ring', 'Pinky'); J0 = A(B.J['HandL'], float); FILE = f'{B.ROOT}/art/base/pc_grips.json'
fb = [n for n in NM if n == 'HandL' or n[-1] == 'L' and n[:-2] in ('Thumb', *FN)]; m = W_[:, [I[n] for n in fb]].sum(1) > .6; vs, ws = V_[m], W_[m]; sk = B.Skin(vs, ws, H, json.load(open(f'{B.ROOT}/art/base/grips.json')))
F0 = B.nz(A(H.J['Middle'][0])-J0); N0 = A([-1., 0, 0]); N0 = B.nz(N0-F0*(N0 @ F0)); FR = np.stack([F0, N0, np.cross(F0, N0)], 1); dom = {n: ws[:, I[n]] > .5 for n in fb}
_E = {n: np.eye(3) for n in NM}; _P = {n: A(sk.rest(n), float) for n in NM}


def pts(g):
    """指の形 → 左手の点（手首から、休みの向き）"""
    D, P = dict(_E), dict(_P); sk.fingers(D, P, 'L', g); return sk.skin(D, P)-J0


loc = lambda g: pts(g) @ FR
THICK = 10.6      # パソコンの厚み（u）


def solve():
    from scipy.optimize import minimize
    h = float(np.percentile(loc({n: [0]*(5 if n == 'Thumb' else 4) for n in ('Thumb', *FN)})[dom['HandL']][:, 1], 99)); flat = {n: [0, 0, 0, 0] for n in FN}; flat['Thumb'] = [0]*5; G = {}
    def one(n, k, cost, x0): r = minimize(lambda q: cost(loc({**flat, n: list(q)}), q), x0, method='Nelder-Mead', options=dict(maxiter=260, xatol=.1, fatol=.02)); return [round(float(a), 2) for a in r.x]
    seg = lambda X, n, i: X[dom[f'{n}{i}L']]
    G['plate'] = {n: one(n, 4, lambda X, q: sum((lambda d: d*d*(4 if d > 0 else .12))(seg(X, n, i)[:, 1].max()-h+.3) for i in (1, 2, 3))+.04*q[0]**2+.004*(q**2).sum()+.2*sum(max(0, -8-a)**2 for a in q[2:]), [0, -8, -5, -5]) for n in FN}
    def thumb(X, q): t3, t2 = seg(X, 'Thumb', 3), seg(X, 'Thumb', 2); return 3*max(t3[:, 1].max()-h+.4, 0)**2+3*max(t2[:, 1].max()-h+.4, 0)**2+.0012*(q**2).sum()+.02*max(0, 10-(-t3[:, 2].mean()-20))**2
    G['plate']['Thumb'] = min((one('Thumb', 5, thumb, x) for x in ([0, -30, 0, 0, 0], [-30, 0, 0, 0, 0], [30, 0, 0, 0, 0], [0, 30, 0, 0, 0])), key=lambda q: thumb(loc({**flat, 'Thumb': q}), A(q)))
    G['hook'] = {n: [0, a, b, c] for n, (a, b, c) in dict(Index=(76, 16, 58), Middle=(80, 14, 58), Ring=(82, 12, 56), Pinky=(82, 6, 48)).items()}; G['hook']['Thumb'] = G['plate']['Thumb']
    G['type'] = dict(Thumb=[0, 0, 6, 8, 0], Index=[-3, 14, 30, 18], Middle=[0, 16, 34, 20], Ring=[3, 18, 32, 20], Pinky=[8, 16, 28, 18]); G['h'] = round(h, 2); json.dump(G, open(FILE, 'w')); return G


if __name__ == '__main__':
    G = solve()
    for k in ('plate', 'hook', 'type'):
        X = loc(G[k]); print(k, G[k]); print('  手のひら側の最も高い所', {n: X[dom[n]][:, 1].max().round(1) for n in fb}, 'h', G['h'])
    X = loc(G['hook']); q = np.any([dom[n] for n in fb if n[:5] != 'Thumb' and n != 'HandL'], 0); s = q & (X[:, 1] > G['h']) & (X[:, 1] < G['h']+THICK); print('縁の来る所', X[s][:, 0].min().round(1))
