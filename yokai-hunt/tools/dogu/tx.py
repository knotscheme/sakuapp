import cv2,numpy as np,os
p='tools/hero_export.py'; s=open(p).read(); a="        cv2.imwrite(f'{OUT}/{name}{s}_{a}.{e}', im"
assert s.count(a)==1
s=s.replace(a,"""            if t == 'extra' and src == 'shogatsu':      # 獅子の漆と金：細かい片の間を同じ色で埋め、塗り物の一枚に見せる
                g = np.zeros((h, w), np.uint8); mt = k['mat'][k['part'][F[:, 0]]]
                for f in np.flatnonzero(A(tex)[k['part'][F[:, 0]]] == t): cv2.fillConvexPoly(g, np.round(uv[F[f]]*[w, h]).astype(np.int32), 255)
                g = cv2.dilate(g, np.ones((3, 3), np.uint8))
                for c, q in (((44, 50, 168), ('m_aka',)), ((60, 132, 178), ('m_kin',)), ((38, 40, 44), ('m_mimi',))):
                    P = uv[F[np.isin(mt, q)]].reshape(-1, 2)*[w, h]; x0, y0 = np.maximum(P.min(0).astype(int)-6, 0); x1, y1 = P.max(0).astype(int)+6; r = im[y0:y1, x0:x1]; r[g[y0:y1, x0:x1] == 0] = c
"""+a)
s=s.replace("(.1, .7, .6755, .6805))}.get(src","(.1, .7, .6755, .6805)), 'shogatsu': ((.452, .536, .310, .384), (.118, .192, .541, .592))}.get(src"); open(p,'w').write(s)
