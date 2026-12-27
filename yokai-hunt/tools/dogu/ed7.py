import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
r("*(1-ss(v_, 415, 440))*(p[:, 1] < -30))","*(1-ss(v_, 415, 440))*(p[:, 1] < -30)*(n is not None))")
r("+fill(im, o)*(1-w)","+fill(im, o)*A([.62, .6, .56])*(1-w)")
r("-= 8*ss(-V[..., 0], 8, 24)*(1-ss(-V[..., 0], 32, 46))","-= 7*ss(-V[..., 0], 6, 24)*(1-ss(-V[..., 0], 28, 54))")
r("V[..., 1] < -50)","1-ss(V[..., 1], -56, -40))")
open(p,'w').write(s)
