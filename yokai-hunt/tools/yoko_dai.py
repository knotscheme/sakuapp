"""陽子の人台（服屋のマネキン）：灰色の無地。服の寸法を合わせるための型で、ゲームには入れない・送らない。
もらった素体の絵（頭身は設計図と同じ 6.4）を測った幅。単位は体の縮尺（1 = 絵の .526px）"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_shape as M, yoko_sk as Y
from scipy.interpolate import PchipInterpolator as PC
from scipy.spatial import cKDTree
A = np.array; U = 905/476
# 胴：高さ・半幅・前・後ろ
DO = A([(752, 26, -10, 31), (741, 34, -11, 32), (732, 47, -15, 33), (722, 60, -21, 34), (706, 68, -29, 36), (686, 64, -38, 37), (664, 61, -43, 36), (642, 59.5, -44, 34), (618, 58.5, -39, 31), (595, 58, -34, 29), (578, 58.5, -32, 28), (556, 61, -32, 30), (530, 69, -33, 36), (500, 77, -34, 45), (470, 83, -33, 49), (446, 86, -31, 47), (424, 87, -28, 42)], float)
# 脚：高さ・中心・半幅・前・後ろ
AS = A([(446, 43, 43, -31, 47), (424, 44.5, 42.5, -31, 44), (400, 46, 41.5, -32, 40), (370, 46.5, 38.5, -32, 35), (340, 47, 34.5, -31, 31), (305, 47, 31, -28, 28), (276, 48, 28.5, -25, 27), (250, 48.5, 27.5, -21, 29), (225, 48.5, 27.8, -16, 34), (195, 48.5, 28.5, -12, 37), (165, 48, 26.5, -9, 37), (135, 47.5, 22, -6, 34), (105, 47, 18, -5, 30), (80, 47, 16.8, -5, 29), (62, 47, 17.5, -7, 30)], float)
# 腕：肩から手首への割合・腕に直角の半幅・奥行きの半分
UD = A([(0, 21, 23), (.1, 20, 22), (.25, 18, 20), (.42, 16.6, 18.5), (.5, 16, 17.5), (.6, 16.8, 17.5), (.75, 14.5, 15), (.9, 11.2, 12), (1, 10.2, 11.2)], float)
def loft(T, n, m=60, c=False):
    T = T[::-1]; z = np.linspace(T[0, 0], T[-1, 0], m); q = PC(T[:, 0], T)(z); a = np.linspace(-np.pi, np.pi, n); o = []
    for r in q: x, y = M.ring(a, *(r[2:] if c else r[1:]), 2.1); o.append(np.stack([x+(r[1] if c else 0), y, 0*x+r[0]], 1))
    return A(o)
def dai():
    J = [A(Y.P[k], float) for k in ('UpperArm', 'Forearm', 'Hand')]; L1, L2 = np.linalg.norm(J[1]-J[0]), np.linalg.norm(J[2]-J[1]); a = np.linspace(-np.pi, np.pi, 29); g = []
    for t in np.r_[-.105, -.10, -.09, -.075, -.055, -.03, np.linspace(0, 1, 46)]:
        d = t*(L1+L2); i = d > L1; p = J[1]+(J[2]-J[1])*(d-L1)/L2 if i else J[0]+(J[1]-J[0])*d/L1; k = np.clip((d-L1)/30+.5, 0, 1); q = (J[1]-J[0])/L1*(1-k)+(J[2]-J[1])/L2*k; q /= np.linalg.norm(q); rw, rd = PC(UD[:, 0], UD[:, 1:])(max(t, 0))*np.sqrt(max(1-(min(t, 0)/.105)**2, 0)); n = A([-q[2], 0, q[0]]); g.append(p+np.sin(a)[:, None]*n*rw+np.cos(a)[:, None]*A([0, -1., 0])*rd)
    L = AS.copy(); q = 1-(1-np.clip((L[:, 0]-250)/170, 0, 1)); L[:, 1] = L[:, 1]*q+(1-q)*A([-float(M.LEG(Y.GY-z/Y.K)[0])*Y.K for z in L[:, 0]]); L[:, 2] *= .88+.12*q      # 膝から下は設計図の立ち方と細さ
    return dict(do=loft(DO, 73, 90), ashi=loft(L, 33, 80, True), ude=A(g))
def suki(parts):
    """服と人台のすき間：部品ごとに（中央値・大きい方の1割）"""
    D = dai(); k = np.load(parts); nm = k['names'][k['part']]; V = k['V']; o = {}
    def sd(P, G):
        n = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1)); n /= np.linalg.norm(n, axis=2, keepdims=True)+1e-9; c = G.mean(1, keepdims=True); n *= np.sign((n*(G-c)).sum(2, keepdims=True)); d, i = cKDTree(G.reshape(-1, 3)).query(P); return ((P-G.reshape(-1, 3)[i])*n.reshape(-1, 3)[i]).sum(1)
    for p, g, lo, hi in (('torso', 'do', 545, 700), ('skirt', 'do', 430, 540), ('sleeve_L', 'ude', 480, 690), ('leg_L', 'ashi', 90, 290)):
        P = V[(nm == p) & (V[:, 2] > lo) & (V[:, 2] < hi)]; P = P[np.abs(P[:, 0]) > 0]
        for z0 in np.linspace(lo, hi, 5)[:-1]: q = P[(P[:, 2] >= z0) & (P[:, 2] < z0+(hi-lo)/4)]; s = sd(q, D[g]); o.setdefault(p, []).append((round(z0), round(float(np.median(s)), 1), round(float(s.min()), 1)))
    return o
if __name__ == '__main__':
    for k, v in suki(os.environ['WORK']+'/yoko_parts.npz').items(): print(k, v)
