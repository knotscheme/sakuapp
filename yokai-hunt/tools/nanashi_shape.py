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
HF = [(203, 48), (207, 60), (213, 70), (222, 80), (235, 92), (250, 99), (268, 103), (300, 102), (360, 97), (420, 90), (508, 80)]
HB = [(203, 48), (207, 58), (213, 68), (222, 76), (235, 85), (250, 90), (265, 86), (290, 81), (330, 77), (400, 70), (460, 66), (508, 60)]


def hakama(m=46):
    """片脚の筒。横の列は、ひだ1つを4つに割り、折り山に点を置く"""
    from sculpt import pchip
    pr = lambda t, z: pchip(A(t, float)[:, 0], A(t, float)[:, 1])(z); hz = np.r_[np.linspace(508, 275, 20), np.linspace(265, 203, m-20)]
    # ひだの線：腰での割合 → 膝下での割合（0=外, 1=前の内側 / 後ろも同じ）
    FL, BL = A([0, .20, .40, .60, .80, 1.]), A([0, .22, .45, .72, 1.]); hp = np.pi/2; P = np.zeros((0, m, 3)); cols = []
    for k in range(m):
        z = hz[k]; xo, xi, yf, yb = (float(pr(q, z)) for q in (HO, HI, HF, HB)); cx, rx = (xo+xi)/2, (xo-xi)/2; th = np.linspace(0, 2*np.pi, 1441); c, s_ = np.cos(th), np.sin(th); d = np.where(s_ > 0, yf-8, yb+8); up = ss(z, 300, 400); pw = np.where(c < 0, 2.7+3.5*up, 2.35)
        r = (np.abs(c)**pw+np.abs(s_)**pw)**(-1/pw); x, y = cx+c*r*rx, -8-s_*r*d; L = np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))]; Lf, Lb = L[720], L[-1]-L[720]; q = (508-z)/305; row, sw, li = [], [], []
        inr = np.interp(z, [203, 260, 320, 508], [.62, .66, .74, .70])      # 前の面が終わり、内ももへ回る所
        for side, G, tot, a0 in ((1, FL, Lf, 0), (-1, BL, Lb, 0)):
            u = [];
            for j, (a, b) in enumerate(zip(G[:-1], G[1:])):
                for f in (0, .05, .35, .70, .97): u.append(((a+(b-a)*f)*inr, f, j, len(G)-1))
            for f in np.linspace(0, 1, 6)[:-1]: u.append((inr+(1-inr)*f, None, 9, 0))
            u.append((1., None, 9, 0)); cols.append((side, u)) if k == 0 else 0
            for v, f, j, _ in (u[:-1] if side > 0 else u[::-1][:-1]): row.append(v*tot if side > 0 else L[-1]-v*tot); sw.append(0 if f is None or (j == 0 and f < .1) else [0, 1., .82, .5, .08][(0, .05, .35, .70, .97).index(f)]); li.append(j*2+(side < 0))
        row, sw, li = A(row), A(sw, float), A(li); X, Y = np.interp(row, L, x), np.interp(row, L, y); e = 3.; nx = np.interp(row+e, L, y, period=L[-1])-np.interp(row-e, L, y, period=L[-1]); ny = -(np.interp(row+e, L, x, period=L[-1])-np.interp(row-e, L, x, period=L[-1])); N = nz(np.stack([nx, ny], 1)); N *= np.sign((N*np.stack([X-cx, Y+8], 1)).sum(1, keepdims=True)+1e-9)
        amp = np.interp(z, [203, 214, 240, 275, 340, 430, 495, 508], [2., 5.5, 7.5, 7.5, 7., 6, 4.5, 2.5]); wob = 1.5*np.sin(z*.021+li*1.9)+.8*np.sin(z*.05+li*2.7+row*.02); D = (sw-.45)*amp+(wob*(sw > 0))*ss(q, 0, .2)
        ga = np.clip((236-z)/30, 0, 1); D = D+ga*1.6*np.sin(np.arange(len(row))*np.pi)      # 裾の細かい寄せ
        Q = np.stack([X+N[:, 0]*D, Y+N[:, 1]*D, np.full(len(row), z)+(1.8*np.sin(row*.045+1)+1.2*np.sin(row*.11))*np.clip((300-z)/60, 0, 1)], 1)
        if z > 318: k_ = X < 4; Q[k_, 0] = 0; Q[k_, 1] = Y[k_]; Q[:, 0] = np.maximum(Q[:, 0], 0)      # 股から上は、左右がつながる
        P = np.zeros((len(row), m, 3)) if k == 0 else P; P[:, k] = Q
    n = len(P); return P.reshape(-1, 3), tubeF(n, m), (n, m)
