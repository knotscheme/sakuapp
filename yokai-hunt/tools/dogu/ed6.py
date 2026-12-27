import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("(48, 512, 806), (63, 520, 821), (28, 470, 776), (30, 520, 785), ","(50, 512, 808), (26, 470, 774), ")
r("K = np.r_[K, K[K[:, 0] > 0]*[-1, 1, 1]]; f = RBF(K[:, :2], K[:, 2], kernel='linear', smoothing=.05)","K = np.r_[K, K[K[:, 0] > 0]*[-1, 1, 1]]; f = RBF(K[:, :2], K[:, 2], kernel='linear', smoothing=np.where(K[:, 0] == 0, .1, 1.2))")
# 髪の絵から肌と背景を除き、毛の色だけで埋めておく（面の境で肌色の線が出ない）
r("        q = np.arange(190, 470); H =","""        s.hair = {}
        for k in VIEW: o = cv2.erode((s.a[k] > .5).astype(np.uint8), np.ones((3, 3))).astype(bool); w = np.clip(cv2.GaussianBlur(o.astype(np.float32), (0, 0), 1.), 0, 1)[..., None]*o[..., None]; s.hair[k] = im*w+fill(im, o)*(1-w)
        q = np.arange(190, 470); H =""")
r("mc(s.im[..., i], [u[k][1]","mc(s.hair[k][..., i], [u[k][1]")
r("return np.where(p[:, 2] > 868, 1.,","e = np.maximum(e, ss(np.abs(p[:, 0]), 40.5, 43)*ss(p[:, 1]-np.interp(-p[:, 2], -s.hz, s.hy), -5, -2)*(1-ss(v_, 415, 440))*(p[:, 1] < -30)); return np.where(p[:, 2] > 868, 1.,")
r("*(1-ss(-V[..., 0], 33, 41))","*(1-ss(-V[..., 0], 32, 46))")
open(p,'w').write(s)
