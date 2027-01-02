import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("            if k == 's': bg[330:480, 700:915] = 1; bg[470:660, 700:880] = 1      # 横の絵の目・鼻・口は使わない\n","            if k == 's': keep[325:670, 700:880] |= ~bg[325:670, 700:880]      # 目・眉・鼻・口の線も、そのまま使う\n")
r("np.ones((19, 19) if k == 'f' else (17, 17))","np.ones((19, 19) if k == 'f' else (13, 13))")
r("(80 if k == 's' else 26)","(12 if k == 's' else 26)")
r("k = ((1-ss(a, e-8, e-1.2))*(1-ear)*ss(-p[:, 1], 18, 32))[:, None]","g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])); k = ((1-ss(a, e-8, e-1.2))*(1-ear)*ss(-p[:, 1], 18, 32)*(1-ss(g, 42, 60)))[:, None]")
r("def eyes(X, F):",'''def soft(X, r=3.2):
    """細かい凹凸をならした面の向き（どちらの絵を貼るかを決める）"""
    from scipy.spatial import cKDTree
    T = tris(X); n = np.cross(X[T[:, 1]]-X[T[:, 0]], X[T[:, 2]]-X[T[:, 0]]); c = X[T].mean(1); n = n*np.sign((n*(c-[0, -20, 805])).sum(1).mean()); t = cKDTree(c); o = np.tile([0, -1., 0], (len(X), 1)); m = np.flatnonzero(X[:, 2] > 735)
    for i, q in zip(m, t.query_ball_point(X[m], r)):
        if q: v = n[q].sum(0); o[i] = v/(np.linalg.norm(v)+1e-9)
    return o


def eyes(X, F):''')
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read()
r("VV=[np.c_[X,z6(len(X))]]","VV=[np.c_[X,KH.soft(X),np.zeros((len(X),3))]]"); r("VV.append(np.c_[p,z6(len(p))])","VV.append(np.c_[p,np.tile([0,-1.,0],(len(p),1)),np.zeros((len(p),3))])")
r("col=f(a[:,:3],n)","col=f(a[:,:3],a[:,6:9])")
open(q,'w').write(s)
