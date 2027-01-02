"""こめかみから耳の髪を、設計図と同じ向きで大きく比べる（上=立体・下=設計図。22・28・42・68 度）。使い方 WORK=… python tools/yoko_komekami.py 出力.jpg"""
import sys, os; sys.path.insert(0, 'tools')
import numpy as np, cv2, yoko_view as v, yoko_clay as C
s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R = cv2.imread('art/raw/yoko_naname.jpg'); Z, W, H = 5., 580, 860; o = []; f = lambda i: np.clip(i.astype(float)*1.35+8, 0, 255).astype(np.uint8)
for i, ox in ((0, 109), (4, 109), (5, 106), (6, 106)): yaw, k, cx = C.cam(i, W, Z, ox); o.append(np.vstack([f(s.shot(yaw, k, W, H, C.zc(275), cx, aa=1)), f(C.ref(R, i, W, H, Z, ox, 275))]))
cv2.imwrite(sys.argv[1], np.hstack(o), [1, 92])
