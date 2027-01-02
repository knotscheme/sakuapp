"""設計図（正面と斜め 8 枚）の 468 点の目印から、顔の全面の立体を解く。人の顔の平均の立体（canonical）を弱い手がかりにする → $WORK/kao3d.npz
単位は頭の設計図の px。x 本人の左が +、v 高さ、d 奥行き（目の面 744 を 0、後ろが +）"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
L = os.environ['WORK']+'/../lm/'; k = np.load(L+'lm.npz'); CN = np.array([[float(q) for q in l.split()[1:4]] for l in open(L+'canon.obj') if l[:2] == 'v ']); pair = np.array([np.linalg.norm(CN*[-1, 1, 1]-p, axis=1).argmin() for p in CN]); s = 5*.87
def solve(names, yaw0, verb=True):
    U = {n: (k[n][:, :2]-500)/s for n in names}; c = CN*[1, -1, -1]; f = U[names[0]]; a = np.ptp(f[:, 1])/np.ptp(c[:, 1]); P = np.c_[f[:, 0]-f[:, 0].mean(), f[:, 1], (c[:, 2]-c[[33, 133, 263, 362], 2].mean())*a]; P0 = P.copy(); yaw = np.radians(np.array(yaw0, float)); pit = np.zeros(len(names)); far = P[:, 0] < -8
    W = np.array([np.where(far, 1-.9*min(1, abs(np.degrees(y))/45), 1) for y in yaw])
    for it in range(120):
        c0 = []
        for i, n in enumerate(names):      # 絵ごとの向きと位置
            x, v, d = P.T; w = W[i]
            for _ in range(3):
                cs, sn = np.cos(yaw[i]), np.sin(yaw[i]); px = x*cs+d*sn; r = U[n][:, 0]-px; J = np.c_[-x*sn+d*cs, np.ones(len(x))]; q = np.linalg.lstsq(J*w[:, None], r*w, rcond=None)[0]; yaw[i] += q[0]*(i > 0); tx = q[1]
            dp = d*np.cos(yaw[i])-x*np.sin(yaw[i]); ry = U[n][:, 1]-v; q = np.linalg.lstsq(np.c_[dp, np.ones(len(x))]*w[:, None], ry*w, rcond=None)[0]; pit[i] = q[0]*(i > 0); c0.append((tx, (ry-pit[i]*dp).dot(w)/w.sum()))
        A_, B_ = np.zeros((468, 2, 2)), np.zeros((468, 2)); vv = np.zeros(468); ws = np.zeros(468)
        for i, n in enumerate(names):
            a_ = np.array([np.cos(yaw[i]), np.sin(yaw[i])]); w = W[i]**2*(3 if i == 0 else 1); A_ += w[:, None, None]*np.outer(a_, a_); B_ += (w*(U[n][:, 0]-c0[i][0]))[:, None]*a_; dp = P[:, 2]*np.cos(yaw[i])-P[:, 0]*np.sin(yaw[i]); vv += w*(U[n][:, 1]-c0[i][1]-pit[i]*dp); ws += w
        A_ += np.eye(2)*[1e-6, .06]; B_[:, 1] += .06*P0[:, 2]; q = np.linalg.solve(A_, B_[..., None])[..., 0]; P = np.c_[q[:, 0], vv/ws, q[:, 1]]; P = (P+P[pair]*[-1, 1, 1])/2; P[:, 2] -= P[[33, 133, 263, 362], 2].mean()*0
    e = [np.sqrt(np.mean(((U[n][:, 0]-P[:, 0]*np.cos(yaw[i])-P[:, 2]*np.sin(yaw[i])-c0[i][0])*W[i])**2)).round(2) for i, n in enumerate(names)]
    if verb: print(names, 'yaw', np.degrees(yaw).round(1), 'ずれpx', e)
    return P, P0, yaw, c0
if __name__ == '__main__':
    P, P0, *_ = solve(['dF', 'd0', 'd1', 'd2', 'd3', 'd4', 'd5', 'd6', 'd7'], [0, 22, 24, 25, 26, 28, 42, 52, 65]); M, M0, *_ = solve(['mF', 'm0', 'm4', 'm5'], [0, 22, 28, 42])
    for t, i in dict(鼻先=1, 鼻根=168, 眉間=9, 鼻の付け根=2, 上唇=0, 下唇=17, あご先=152, 目尻=263, 目頭=362, 目上=386, 目下=374, 小鼻=278, 口角=291, 頬骨=280, 頬の下=425, 頬横=352, エラ=397, 耳前=454, 額=10, こめかみ=389, 眉尻=300).items(): print(t, '設計図', P[i].round(1), '平均の顔', P0[i][2].round(1), '今', M[i].round(1), '奥行きの差', (M[i][2]-P[i][2]).round(1))
    np.savez(os.environ['WORK']+'/kao3d.npz', P=P, P0=P0, M=M, pair=pair)
