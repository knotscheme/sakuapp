"""顔の奥行きを、六方向の設計図から一度に解く。
同じ向きで描いた立体と設計図の 468 点の差を、「設計図ごとの傾き・大きさ・位置」と「顔の点の前後のずれ（左右対称・なめらか）」に分ける。
python yoko_toku.py 目印.npz 出力.npz（目印は yoko_kao468.py。m=立体 r=設計図、描いた倍率 Z=4）"""
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_clay as C, yoko_sk as Y
from sculpt import raster
from scipy.spatial import cKDTree
A = np.array; L = np.load(sys.argv[1]); K = np.load(os.environ['WORK']+'/yoko_parts.npz'); nm = K['names'][K['part']].astype(str); h = np.isin(nm, ['head', 'eye_L', 'eye_R', 'mouth']); V = K['V'].astype(float); F = K['F'][h[K['F'][:, 0]]]
Z = 4.; W = 900; k0 = Z*C.SC; a = L['mF'][:, :2]; x = (a[:, 0]-W/2)/k0; z = float(Y.HZ(300))-(a[:, 1]-W/2)/k0
g = 4.; xy = np.c_[(V[:, 0]+90)*g, (910-V[:, 2])*g]; d, _, f = raster(xy.astype(float), V[:, 1].astype(float), F.astype(np.int32), np.zeros((len(V), 1)), 720, 1000); ix, iy = np.clip(((x+90)*g).round().astype(int), 0, 719), np.clip(((910-z)*g).round().astype(int), 0, 999); ok = f[iy, ix] >= 0; y = np.where(ok, d[iy, ix], np.nan)
vh = V[nm == 'head']; t = cKDTree(vh[:, [0, 2]]); bad = ~ok; y[bad] = vh[t.query(np.c_[x, z][bad])[1], 1]; P = np.c_[x, y, z]; n = len(P)
OV = A([10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]); mir = cKDTree(P*[1, .3, 1]).query(P*[-1, .3, 1])[1]; nb = cKDTree(P).query(P, 9)[1][:, 1:]
# 面の向き（見えている点だけ使う）
nr = np.zeros((n, 3))
for i in range(n): q = P[nb[i]]-P[i]; u, s, vt = np.linalg.svd(q-q.mean(0)); m = vt[2]; nr[i] = m*np.sign(m@(P[i]-A([0, 20, P[i, 2]])))
rows, rhs, names = [], [], ['0', '4', '5', '6', '7']; NP = 6; N = n+NP*len(names); c0 = A([0, -20, float(Y.HZ(300))])
for j, i in enumerate(names):
    yaw, k, cx = C.cam(int(i), W, Z, 40); r = np.radians(yaw); c, s = np.cos(r), np.sin(r); e = (L['r'+i][:, :2]-L['m'+i][:, :2])/k*[1, -1]; q = P-c0; xr = q[:, 0]*c+q[:, 1]*s; dp = -q[:, 0]*s+q[:, 1]*c; face = nr[:, 0]*-s*1+nr[:, 1]*c
    for m in range(n):
        w = np.clip((-face[m]-.05)/.35, 0, 1)*(.35 if m in OV else 1)/(1+(np.hypot(*e[m])/4)**2)*(.6 if i == '7' else 1)
        if w <= 0: continue
        R = np.zeros(N); R[m] = s; o = n+NP*j; R[o:o+NP] = [dp[m]/60, 0, q[m, 2]/60, xr[m]/60, 1, 0]; rows.append(R*w); rhs.append(e[m, 0]*w); R = np.zeros(N); R[o:o+NP] = [0, dp[m]/60, -xr[m]/60, q[m, 2]/60, 0, 1]; rows.append(R*w); rhs.append(e[m, 1]*w)
for m in range(n):
    R = np.zeros(N); R[m] = 1; R[nb[m]] -= 1/8; rows.append(R*4.); rhs.append(0); R = np.zeros(N); R[m] = .12; rows.append(R); rhs.append(0); R = np.zeros(N); R[m] = 1; R[mir[m]] -= 1; rows.append(R*3); rhs.append(0)
for j in range(NP*len(names)): R = np.zeros(N); R[n+j] = .3; rows.append(R); rhs.append(0)
S = np.linalg.lstsq(A(rows), A(rhs), rcond=None)[0]; D = S[:n]
for j, i in enumerate(names): p = S[n+NP*j:n+NP*(j+1)]; print('設計図', i, '傾き(度) 横%.1f 縦%.1f 首かしげ%.1f'%tuple(np.degrees(p[:3]/60)), '大きさ%+.3f'%(p[3]/60), '位置', (p[4:]/Y.Q).round(1))
for t_, q in {'目頭': [133, 362], '目尻': [33, 263], '目の上': [159, 386], '目の下': [145, 374], '眉': [105, 334], '眉尻': [70, 300], '眉間': [9], '鼻根': [168], '鼻先': [4], '小鼻': [98, 327], '上唇': [13], '口角': [61, 291], 'あご': [152], '頬骨': [116, 345], '頬': [205, 425], '頬の横': [123, 352], '口の横': [192, 416], 'エラ': [172, 397], '顎の脇': [150, 379], '耳前': [234, 454], 'こめかみ': [127, 356], '額': [151]}.items(): print(t_, '前後', (D[q].mean()/Y.Q).round(1), 'px（−が前へ）', end=' / ')
print()
# 足し込む表（左右をまとめた格子。前後のずれ px）を残す。yoko_head.py の oku() が読む
import json; fn = os.path.dirname(os.path.abspath(__file__))+'/yoko_oku.json'; old = json.load(open(fn)) if os.path.exists(fn) and '--mae' not in sys.argv else []
v_ = 137+(905-P[:, 2])/Y.Q; vis = nr@A([0, -1, 0]) > .12; q = [[round(abs(p[0])/Y.Q, 2), round(float(v), 2), round(float(e/Y.Q), 2)] for p, v, e, o in zip(P, v_, D, vis) if o]; json.dump(old+[q], open(fn, 'w')); print('重ねた回数', len(old)+1)
import pickle; pickle.dump({i: S[n+NP*j:n+NP*(j+1)] for j, i in enumerate(names)}, open(sys.argv[2], 'wb'))
