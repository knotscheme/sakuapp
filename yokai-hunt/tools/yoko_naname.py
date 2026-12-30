"""斜めの設計図（art/raw/yoko_naname.jpg）から測った目印。高さと横は正面の絵のまま、奥行きだけを合わせる
VIEW: 絵の番目 → (向き 度, 絵の中の中心 px)。目・鼻・口・耳の位置を全部の絵で満たす向きを解いた値。SC: 頭の設計図 1px あたりの、斜めの絵の px"""
import numpy as np, yoko_sk as Y
A = np.array; VIEW = {0: (21.7, 70.6), 4: (27.9, 64.1), 5: (41.9, 51.7), 6: (52.4, 35.5)}; SC = .87; V = lambda y: 270.5+(y-305.)/SC
# 奥の頬の輪郭：絵の y → 番目ごとの x
RIM = {0: [(312, 26), (320, 27), (330, 29), (340, 32), (350, 36), (360, 42), (370, 48), (380, 57), (385, 62)], 4: [(312, 25.5), (320, 26), (330, 27), (340, 29), (350, 32.5), (360, 38), (370, 44), (380, 52), (385, 57)], 5: [(316, 22.5), (322, 24), (330, 25), (340, 27), (350, 30), (360, 34), (370, 39), (380, 45), (385, 49)]}
# 目印：正面の横 px, 高さ px, 奥行き（横の絵の px）
MARK = [(53, 270.5, 756), (33.5, 263, 745.5), (33.5, 279, 748), (20, 276, 742.5), (21, 338, 750.5)]


def rim(X, F, i, y):
    """その高さで、奥の側へ一番張り出した点"""
    a = np.radians(VIEW[i][0]); z = float(Y.HZ(V(y))); E = np.concatenate([F[:, [k, (k+1) % 4]] for k in range(4)]); p, q = X[E[:, 0]], X[E[:, 1]]; m = (p[:, 2]-z)*(q[:, 2]-z) < 0; p, q = p[m], q[m]; t = ((z-p[:, 2])/(q[:, 2]-p[:, 2]))[:, None]; r = p+(q-p)*t; r = r[r[:, 1] < 8]; u = r[:, 0]*np.cos(a)+(r[:, 1]-float(Y.HY(744)))*np.sin(a); j = u.argmin(); return r[j], VIEW[i][1]+SC*u[j]/Y.Q


def fit(X, F, it=9):
    """正面から見た形は変えず、奥行きだけを動かして、斜めの絵の目印と頬の輪郭へ合わせる"""
    from kaihatsu_head import front, tris, ss; from scipy.interpolate import RBFInterpolator as RBF; X = X.copy(); T = tris(X); Q = Y.Q; w = lambda y: 1-ss(y, 0, 16)
    for n in range(it):
        R = []
        for i in RIM:
            sn = SC*np.sin(np.radians(VIEW[i][0]))
            for y, x in RIM[i]:
                r, u = rim(X, F, i, y)
                if abs(r[0]) > 6*Q: R.append((abs(r[0]), r[2], np.clip((x-u)/sn*Q, -5, 5)*(1.4 if i == 5 else 1.)/1.13))
        for x, v, u in MARK: z = float(Y.HZ(v)); R.append((x*Q, z, float(Y.HY(u))-(front(X, T, x*Q, z)+front(X, T, -x*Q, z))/2))
        R = A(R); R = R[np.isfinite(R[:, 2])]; m = A([(0, float(Y.HZ(v)), 0) for v in range(200, 376, 7)]+[(x*Q, float(Y.HZ(v)), 0) for x, v in ((10, 300), (10, 312), (9, 332), (10, 338), (10, 346), (14, 370), (20, 225), (40, 225), (62, 225), (74, 225), (74, 270), (74, 300), (52, 375))]); D = np.r_[R, m, m*[-1, 1, 1], R*[-1, 1, 1]]; h = RBF(D[:, :2], D[:, 2], kernel='linear', smoothing=3.)
        X[:, 1] += .7*np.clip(h(np.c_[X[:, 0], np.clip(X[:, 2], 755, 890)]), -5, 5)*w(X[:, 1])*ss(X[:, 2], 744, 760)
    print('斜めの頬のずれ', {i: [round(rim(X, F, i, y)[1]-x, 1) for y, x in RIM[i]] for i in RIM}); return X


def bone(X):
    """468 点の目印（yoko_oku.py）で測った、設計図との残りの差（横・高さ・奥行き）を直す。tools/yoko_kao3d.json に測った回ごとの表"""
    import json, os; from scipy.interpolate import RBFInterpolator as RBF; from kaihatsu_head import ss; f = os.path.dirname(os.path.abspath(__file__))+'/yoko_kao3d.json'; X = X.copy()
    for J in (json.load(open(f)) if os.path.exists(f) else []):
        J = A(J); q = np.c_[J[:, 0], J[:, 1]+276.2]; e = A([(x, v) for x in (-80, -40, 0, 40, 80) for v in (190, 215, 392, 410)]+[(s*80, v) for s in (-1, 1) for v in (250, 290, 330, 360)], float); h = RBF(np.r_[q, e], np.r_[J[:, 3:], np.zeros((len(e), 3))], kernel='linear', smoothing=6.); x, v = X[:, 0]/Y.Q, 137+(905-X[:, 2])/Y.Q; d = h(np.c_[np.clip(x, -80, 80), np.clip(v, 190, 410)])*(ss(v, 205, 235)*(1-ss(v, 376, 392))*(1-ss(X[:, 1], -4, 14)))[:, None]
        d2 = d*0; T_ = np.linalg.norm; from scipy.spatial import cKDTree; j = cKDTree(np.c_[X[:, 0], X[:, 1], X[:, 2]]).query(X*[-1, 1, 1])[1]; d2 = (d+d[j]*[-1, 1, 1])/2; X += np.c_[d2[:, 0]*Y.Q, d2[:, 2]*Y.Q, -d2[:, 1]*Y.Q]
    return X


if __name__ == '__main__':
    import os; k = np.load(os.environ['WORK']+'/yoko_head0.npz'); X, F = k['X'], k['F']
    for i in RIM: print(i, [(y, round(rim(X, F, i, y)[1]-x, 1), *(rim(X, F, i, y)[0][:2]/Y.Q).round(0)) for y, x in RIM[i]])
    # 横の髪の束の道
    for y, xs in ((250, (114, 100, 80)), (270, (117, 103, 84)), (290, (121, 106, 87)), (310, (124, 108, 88.5)), (330, (125, 110, 90)), (350, (125.5, 112.5, 92)), (370, (121.5, 114, 92)), (385, (117, 113, 91))):
        M = A([[SC*np.cos(np.radians(VIEW[i][0])), SC*np.sin(np.radians(VIEW[i][0]))] for i in (4, 5, 6)]); s, e = np.linalg.lstsq(M, A(xs)-[VIEW[i][1] for i in (4, 5, 6)], rcond=None)[:2]; print('束', round(V(y)), 'x', s[0].round(1), 'u', (744+s[1]).round(1), 'ずれ', (M@s-A(xs)+[VIEW[i][1] for i in (4, 5, 6)]).round(1))
