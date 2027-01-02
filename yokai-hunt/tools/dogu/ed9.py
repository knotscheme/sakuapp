import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("PR = [q for q in profile() if not 588 < q[0] < 622]","PR = [(150, 905), (185, 868), (212, 846), (232, 830), (254, 808), (275, 795), (295, 783), (313, 774)]+[tuple(q) for q in profile() if not 588 < q[0] < 622]")
r("[(0, float(fz(v)), 0) for v in (130, 200, 260)]+","")
r("(60, 290, 806), (120, 290, 846), ","(60, 290, 800), (120, 290, 846), "); r("(60, 220, 822), (120, 225, 870)","(60, 225, 846), (120, 225, 884)")
r("-6, 24); w =","-6, 32); w ="); r("ss(X[:, 2], 868, 890))","ss(X[:, 2], 874, 896))")
# 色は広く、線は狭く混ぜる
r("im*w_+fill(im, ~bad)*(1-w_);","im*w_+fill(im, ~bad)*(1-w_); s.low = getattr(s, 'low', {}); s.low[k] = cv2.GaussianBlur(s.im[k], (0, 0), 16);")
r("    def at(s, k, u, v): from","    def at(s, k, u, v, im=None): im = im or s.im; from"); r("mc(s.im[k][..., i], [v, u]","mc(im[k][..., i], [v, u]")
r("return d*(1-k)+f*k","""q = np.clip(p[:, 1]-YS, None, 0)/Q+CXS; fl = s.at('f', p[:, 0]/Q+CXF, v, s.low); dl = s.at('s', (p[:, 1]-YS)/Q+CXS, v, s.low)*(s.gain[0][vi]*(1-r)+s.gain[1][vi]*r)
        w = ((1-ss(a, e-12, e-.5))*(1-ear)*ss(-p[:, 1], 14, 32)*(1-ss(g, 48, 86)))[:, None]; return np.exp(np.log((d+2)/(dl+2))*(1-k)+np.log((f+2)/(fl+2))*k)*(dl*(1-w)+fl*w)""")
r("k = ((1-ss(a, e-8, e-1.2))*(1-ear)*ss(-p[:, 1], 18, 32)*(1-ss(g, 42, 60)))[:, None];","face = np.maximum((1-ss(a, 31, 34))*ss(p[:, 2], 802, 806)*(1-ss(p[:, 2], 833, 837)), (1-ss(a, 20, 23))*ss(p[:, 2], 758, 762)*(1-ss(p[:, 2], 783, 786))); k = ((1-ss(a, e-8, e-1.2))*(1-ear)*ss(-p[:, 1], 18, 32)*np.maximum(1-ss(g, 52, 68), face))[:, None];")
r("np.maximum(g['s'], ss(us, 968, 984)*(1-ss(vs, 440, 470))*(us < 1040)*(vs > 250))","g['s']")
r("*A([.62, .6, .56])*(1-w)","*.8*(1-w)"); r("cv2.erode((s.a[k] > .5).astype(np.uint8), np.ones((3, 3)))","(s.a[k] > .5)")
open(p,'w').write(s)
