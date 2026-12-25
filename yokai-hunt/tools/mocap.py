"""実測の動きを読み、切り出し、正面を -y にそろえる。
既準の姿勢（直立）からの回転の差分にするので、体格の違う主人公や鬼にもそのまま移せる。"""
import os, numpy as np
from scipy.ndimage import gaussian_filter1d as gs
from scipy.spatial.transform import Rotation as Ro
DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art', 'mocap')
NM = 'Hips LeftUpLeg LeftLeg LeftFoot LeftToeBase RightUpLeg RightLeg RightFoot RightToeBase Spine Spine1 Spine2 LeftShoulder LeftArm LeftForeArm LeftHand RightShoulder RightArm RightForeArm RightHand Neck Head'.split()
I = {n: i for i, n in enumerate(NM)}; MIR = [I[n.replace('Left', '#').replace('Right', 'Left').replace('#', 'Right')] for n in NM]
_c = {}


def rz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])


def raw(f):
    if f not in _c: d = np.load(f'{DIR}/{f}.npz'); _c[f] = d['P'].astype(float), d['R'].astype(float)
    return _c[f]


def yaw_of(v): return np.arctan2(v[..., 0], -v[..., 1])     # v が -y を向くとき 0、+x へ回ると正


def base():
    """直立の基準：135_02 の立ち始め"""
    P, R = raw('135_02'); x = P[8, I['LeftUpLeg']]-P[8, I['RightUpLeg']]; f = np.cross(x, [0, 0, 1.]); return R[8], align(f)


def align(f):
    """f を -y へ向ける回転"""
    return rz(-np.pi/2-np.arctan2(f[1], f[0]))


def clip(f, a, b, ref=None, mirror=False, smooth=.7, turn=0, by='Head'):
    """a〜b を切り出す。ref: 正面を決めるコマ（頭の向き）。戻り値は m 単位の位置 P と、直立からの回転 D"""
    P, R = raw(f); R0, A0 = base(); P, R = P[a:b+1].copy(), R[a:b+1]; D = R @ R0.transpose(0, 2, 1) @ A0.T      # 基準の正面(-y)→今
    k = (ref if ref is not None else b)-a; h = D[k, I[by]] @ np.array([0, -1., 0]); A = rz(np.radians(turn)) @ align(h)
    o = P[0, I['Hips']]*[1, 1, 0]; P = (P-o) @ A.T; D = A @ D
    if mirror: M = np.diag([-1., 1, 1]); P = P[:, MIR] @ M; D = M @ D[:, MIR] @ M
    if smooth: P = gs(P, smooth, axis=0, mode='nearest')
    q = min(P[:, I['LeftToeBase'], 2].min(), P[:, I['RightToeBase'], 2].min()); P[..., 2] -= q-.012
    return P, D


if __name__ == '__main__':
    import sys
    f, a, b, r = sys.argv[1], *map(int, sys.argv[2:5]); P, D = clip(f, a, b, r)
    for t in range(0, len(P), max(1, len(P)//12)):
        w = lambda n: np.degrees(yaw_of(D[t, I[n]] @ np.array([0, -1., 0])))
        print(a+t, 'hip', P[t, 0].round(2), 'yaw h/c/hd', *(int(w(n)) for n in ('Hips', 'Spine2', 'Head')), 'Lf', P[t, I['LeftFoot']].round(2), 'Rf', P[t, I['RightFoot']].round(2), 'Rh', P[t, I['RightHand']].round(2), 'Lh', P[t, I['LeftHand']].round(2))
