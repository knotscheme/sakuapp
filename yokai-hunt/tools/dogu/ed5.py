import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("    PR = profile()\n","    PR = [q for q in profile() if not 588 < q[0] < 622]      # 唇の合わせ目は、口の中へ抜けるので測らない\n")
r("np.ones((33, 33)","np.ones((19, 19)")
r("    def ext(s, z):","""        q = np.arange(190, 470); H = A([np.r_[np.flatnonzero(s.a['s'][int(s.ys0+(v-s.yf0)/ks)] > .5), 9999][0] for v in q], float); ok = H < 1100; s.hz = fz(q); s.hy = g(fy(np.interp(q, q[ok], H[ok])), 5.)      # 横の絵の、髪の前の縁

    def ext(s, z):""")
r("+(p[..., 2] > s.top)*9;","+(p[..., 2] > s.top)*9+9*(np.abs(p[..., 0]) > 39)*(p[..., 1] < np.interp(-p[..., 2], -s.hz, s.hy))*(p[..., 2] > 805);")
r("        a = h.alpha(P, D, N).reshape(nb+1, nq); hard" if 0 else "P = V.reshape(-1, 3)\n    N =","V[..., 1] -= 8*ss(-V[..., 0], 8, 24)*(1-ss(-V[..., 0], 33, 41))*ss(V[..., 2], 835, 842)*(1-ss(V[..., 2], 858, 880))*(V[..., 1] < -50); P = V.reshape(-1, 3)\n    N =")
open(p,'w').write(s)
