"""耳の下から首・えりの前を、設計図と同じ向きで比べる（上=立体・下=設計図。左から 正面・22・42・68・74 度）。使い方 WORK=… python tools/yoko_kubi.py 出力.jpg"""
import sys, os; sys.path.insert(0, 'tools')
import numpy as np, cv2, yoko_view as v, yoko_clay as C, yoko_sk as Y
s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R = cv2.imread('art/raw/yoko_naname.jpg'); h = cv2.imread('art/raw/yoko_head.jpg'); Z, W, H = 4.4, 560, 700; o = []; q = Z*C.SC*Y.Q
a = s.shot(0, q/Y.Q, W, H, float(Y.HZ(350)), 0, aa=2); r = cv2.warpAffine(h, np.float32([[q, 0, W/2-179.5*q], [0, q, H/2-350*q]]), (W, H), flags=cv2.INTER_CUBIC); o.append(np.vstack([a, r]))
for i, ox in ((0, 70), (5, 85), (6, 85), (7, 85)): yaw, k, cx = C.cam(i, W, Z, ox); o.append(np.vstack([s.shot(yaw, k, W, H, C.zc(370), cx, aa=2), C.ref(R, i, W, H, Z, ox, 370).astype(np.uint8)]))
cv2.imwrite(sys.argv[1], np.hstack(o), [1, 93])
