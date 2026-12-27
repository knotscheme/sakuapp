"""刀の絵の、抜き身と鞘の間を詰める。python tools/sword_close.py [--look] 名前…
上の組（抜き身）と下の組（鞘）を分け、いちばん近い所が GAP になるまで鞘を寄せて、絵の真ん中へ置き直す。何度かけても同じ"""
import os, sys, cv2, numpy as np
A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art/rbx/ui'); GAP = 26
def split(a):
    m = (a > 12).astype(np.uint8); n, lb, st, ct = cv2.connectedComponentsWithStats(m, connectivity=8); big = sorted(range(1, n), key=lambda i: -st[i, 4])[:2]; big.sort(key=lambda i: ct[i][1]); T = [cv2.distanceTransform((lb != i).astype(np.uint8), cv2.DIST_L2, 5) for i in big]; return m*(T[0] <= T[1]), m*(T[1] < T[0])
def close(n):
    f = f'{A}/sword_{n}.png'; im = cv2.imread(f, -1); H, W = im.shape[:2]; up, lo = split(im[..., 3]); d = cv2.distanceTransform(1-up, cv2.DIST_L2, 5); ys, xs = np.nonzero(lo); s = 0
    while s < H and ys.min()-s > 0 and d[ys-s-1, xs].min() > GAP: s += 1
    g0 = d[ys, xs].min(); out = np.zeros_like(im); U = im*up[..., None]; Lo = im*lo[..., None]; M = np.float32([[1, 0, 0], [0, 1, -s]]); Lo = cv2.warpAffine(Lo, M, (W, H)); out = np.maximum(U, Lo); y = np.nonzero(out[..., 3].max(1))[0]; k = (H-(y[0]+y[-1]))//2; out = cv2.warpAffine(out, np.float32([[1, 0, 0], [0, 1, k]]), (W, H)); print(n, im.shape, '間', round(float(g0)), '寄せ', s); return f, out
if __name__ == '__main__':
    N = [a for a in sys.argv[1:] if a[0] != '-'] or sorted(q[6:-4] for q in os.listdir(A) if q.startswith('sword_')); o = []
    for n in N:
        f, im = close(n); a = im[..., 3:]/255.; o.append((im[..., :3]*a+np.array([34, 32, 30])*(1-a)).astype(np.uint8))
        if '--look' not in sys.argv: cv2.imwrite(f, im)
    c = 3; w = 620; o = [cv2.resize(q, (w, int(w*q.shape[0]/q.shape[1]))) for q in o]; o += [o[0]*0]*(-len(o) % c); cv2.imwrite(os.environ['S']+'/z.jpg', np.vstack([np.hstack(o[i:i+c]) for i in range(0, len(o), c)]))
