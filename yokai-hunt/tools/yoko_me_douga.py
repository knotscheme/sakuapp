"""瞬きと視線の動画（確認用）。使い方 WORK=… python tools/yoko_me_douga.py 出力.mp4 [並べる番号 全体の数]。左=正面、中=42度、右=68度"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, yoko_view as v, yoko_sk as Y, yoko_me as E
FPS = 30; N = 300; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def mabataki(t, T=(.9, 3.6, 3.95, 6.6, 8.9)):
    """閉じる .07秒・止まる .04秒・開く .16秒（開く方がゆっくり）。3.6秒の所は続けて2回"""
    return max([ss(t, q, q+.07)*(1-ss(t, q+.11, q+.27)) for q in T])
KEY = [(0, 0, 0), (1.6, 0, 0), (1.72, 12, 0), (3.4, 12, 0), (3.55, 0, 0), (4.6, 0, 0), (4.72, -12, 0), (6.4, -12, 0), (6.6, 0, 0), (7.2, 0, 6), (8., 0, 6), (8.15, 0, -8), (8.8, 0, -8), (9., 0, 0), (10, 0, 0)]      # 秒・左右・上下。目はすばやく動いて、止まる
def shisen(t): K = np.array(KEY, float); return np.interp(t, K[:, 0], K[:, 1]), np.interp(t, K[:, 0], K[:, 2])
if __name__ == '__main__':
    i0, n = int(sys.argv[2]), int(sys.argv[3]); s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); rig = E.load(); d = sys.argv[1]+'_f'; os.makedirs(d, exist_ok=True); C = {}
    for f in range(i0, N, n):
        t = f/FPS; b = round(float(mabataki(t)), 3); yw, pt = (round(float(x), 1) for x in shisen(t)); k = (b, yw, pt)
        if k not in C: o = E.pose(s.V, blink=b, yaw=yw, pitch=pt, rig=rig); C[k] = cv2.hconcat([s.shot(a, 5.2, 420, 460, float(Y.HZ(268)), c, V=o, aa=2) for a, c in ((0, 0.), (42, -8.), (68, -14.))])
        cv2.imwrite(f'{d}/{f:04d}.png', C[k])
