"""後ろ姿の髪の幅：八方向の設計図 yoko_head8.jpg の5枚目（真後ろ）と、高さごとに比べる。使い方 WORK=… python tools/yoko_haba.py"""
import os, sys; sys.path.insert(0, 'tools'); import yoko_view as v, cv2, numpy as np
s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R = cv2.imread('art/raw/yoko_head8.jpg'); Z = 3.; k = Z/1.0685; W, H = 600, 798
def span(m, j):
    i = np.flatnonzero(cv2.blur(m[max(j-2, 0):j+3].astype(np.float32), (7, 1)).mean(0) > .6); return (i[0], i[-1]) if len(i) else (0, 0)
hi = np.isin(s.fp, [i for i, n in enumerate(s.names) if n[:4] in ('hair', 'fuda')]); im = s.shot(180, k, W, H, 905-(383-257)*1.0685, 0, aa=1); r = cv2.warpAffine(R, np.float32([[Z, 0, W/2-763*Z], [0, Z, -250*Z]]), (W, H), flags=cv2.INTER_CUBIC); r[:, :int(W/2-91*Z)] = 228; r[:, int(W/2+93*Z):] = 228
for q in range(265, 500, 15):
    j = int((q-250)*Z); a, b = span(im.max(2) < 72, j), span(r.max(2) < 78, j); print('v', round(137+(q-257)*1.0685/.604), '立体の幅', a[1]-a[0], '設計図', b[1]-b[0], '左右', a, b)
