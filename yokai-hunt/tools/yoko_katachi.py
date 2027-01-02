"""髪の形だけを、八方向の設計図に重ねて調べる。灰=両方 青=足りない（設計図だけ） 赤=はみ出し（立体だけ）。
使い方 WORK=… python tools/yoko_katachi.py 0|1 → $WORK/katachi_0.jpg と、高さごとの左右の端の差（設計図の画素。+ = 立体が外へ出ている）"""
import os, sys; sys.path.insert(0, 'tools'); import yoko_view as v, cv2, numpy as np
P = [(0,107.6,15,200),(30,281,202,374),(90,436.6,376,520),(135,595,520,668),(180,763,672,856),(225,937,858,1012),(270,1091,1012,1152),(330,1245,1154,1330)]
SK = {0: (78, 139, 446), 30: (232, 288, 452), 90: (376, 402, 448), 270: (1124, 1152, 448), 330: (1236, 1296, 452)}      # 黒いスカーフの所は数えない（左 右 上）
Z = 3.; k = Z/1.0685; W, H = 600, 798
def ref_mask(R, y, a, b):
    g = R.astype(np.float32); yy = np.arange(len(g))[:, None]; m = (g.max(2) < np.interp(yy, [400, 425], [84, 64])) & (g[..., 2]-g[..., 1] < 22); m = np.where(yy > 415, cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2))) > 0, m); m[:, :a] = m[:, b:] = 0; m[515:] = 0
    if y in SK: x0, x1, t = SK[y]; m[t:, x0:x1] = 0
    m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3))); n, l, s, _ = cv2.connectedComponentsWithStats(m, connectivity=8); return np.isin(l, [i for i in range(1, n) if s[i, 4] > 60 and s[i, 1] < 395])
def mono(s, y):
    im = {'kami': np.full((8, 8, 4), 255, np.float32)}; f0 = s.ft; s.ft = np.where(np.isin(s.fp, [i for i, n in enumerate(s.names) if n in ('hair', 'hair_in')]), 'kami', s.ft)
    for t in s.im: q = s.im[t].copy(); q[..., :3] = 255 if t == 'hair' else 0; im[t] = q
    o, om = s.im, getattr(s, '_mip', None); s.im = im; s.__dict__.pop('_mip', None); r = s.shot(y, k, W, H, 905-(383-257)*1.0685, 0, bg=0, aa=1, light=0.); s.im = o; s.ft = f0; s.__dict__.pop('_mip', None); return r[..., 0] > 110
def hashi(m, j):
    i = np.flatnonzero(m[max(j-2, 0):j+3].mean(0) > .5); return (i[0], i[-1]) if len(i) else None
def naiyo(s, R, y, c, a, b):
    mm = mono(s, y); rm = ref_mask(R, y, a, b); T = lambda c: cv2.warpAffine(rm.astype(np.float32), np.float32([[Z, 0, W/2-c*Z], [0, Z, -250*Z]]), (W, H), flags=cv2.INTER_LINEAR) > .5
    B = lambda m: m[int(12*Z):int(75*Z)]; c = max(np.arange(c-7, c+7.1, .5), key=lambda q: (B(mm) & B(T(q))).sum()/(B(mm) | B(T(q))).sum())      # 左右は、頭の所がいちばん重なる位置へ
    rr = T(c); mm = mm.copy()
    if y in SK: x0, x1, t = SK[y]; f = lambda x: int((x-c)*Z+W/2); mm[int((t-250)*Z):, max(f(x0), 0):max(f(x1), 0)] = 0
    return mm, rr, c
if __name__ == '__main__':
    s = v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R = cv2.imread('art/raw/yoko_head8.jpg'); o = []
    for y, c, a, b in P[int(sys.argv[1])*4:int(sys.argv[1])*4+4]:
        m, r, c = naiyo(s, R, y, c, a, b); im = np.full((H, W, 3), 245, np.uint8); im[m & r] = (120, 120, 120); im[r & ~m] = (235, 110, 30); im[m & ~r] = (40, 40, 235); cv2.putText(im, str(y), (8, 30), 0, 1, (0, 0, 0), 2)
        for q in range(260, 516, 20): cv2.putText(im, str(q), (560, int((q-250)*Z)+4), 0, .4, (0, 0, 0), 1); im[int((q-250)*Z), ::6] = 0
        o.append(im); L = []
        for q in range(260, 510, 10):
            e, f = hashi(m, int((q-250)*Z)), hashi(r, int((q-250)*Z)); L.append(f'{q}:{(f[0]-e[0])/Z:+.0f}/{(e[1]-f[1])/Z:+.0f}' if e and f else f'{q}:-')
        print(y, f'重なり {(m & r).sum()/(m | r).sum()*100:.0f}% 足りない {(r & ~m).sum()/r.sum()*100:.0f}% はみ出し {(m & ~r).sum()/r.sum()*100:.0f}% 中心 {c}', ' '.join(L))
    cv2.imwrite(os.environ['WORK']+f'/katachi_{sys.argv[1]}.jpg', np.hstack(o))
