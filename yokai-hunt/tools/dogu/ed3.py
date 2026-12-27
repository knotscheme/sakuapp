import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:50]); s=s.replace(a,b)
r("    def mix(s, d): a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); f = 1-ss(a, 56, 68); b = ss(a, 118, 140);","    def mix(s, d, p): a = np.degrees(np.arctan2(np.abs(d[:, 0]), -d[:, 1])); f = np.maximum(1-ss(a, 56, 68), (1-ss(np.abs(p[:, 0]), 49, 53))*ss(-p[:, 1], 33, 39)*(1-ss(p[:, 2], 845, 855))); b = ss(a, 118, 140);")
s=s.replace("s.mix(d)","s.mix(d, p)")
r("f = g['f']*(1-ss(v_, 405, 440))*(1-ss(np.abs(d[:, 0]*0+p[:, 0]), 44, 50)*ss(v_, 330, 372));","f = g['f']*(1-ss(v_, 425, 446));")
r("f*(1-ss(a, 57, 68))","f*w['f']")
r("hair[180:335, 135:515] |= L[180:335, 135:515] < 150","hair[150:335, 135:515] |= L[150:335, 135:515] < 165; hair[180:470, :150] = 1; hair[180:470, 508:660] = 1")
r("np.ones((27, 27)","np.ones((23, 23)"); r("(80 if k == 's' else 16)","(80 if k == 's' else 26)")
r("lift = ss(ds.reshape(-1)-1.2,","bang = ss(-D[:, 1], .55, .8)*ss(np.abs(P[:, 0]-10), 12, 24)*.55; lift = ss(ds.reshape(-1)-1.2,")
r("lim = ss(D[:, 2]","lift = np.maximum(lift, bang*ss(ds.reshape(-1), -3, 0)); lim = ss(D[:, 2]")
r("P = np.stack([a*19.5, y0+5.5+17*a**2,","yy = A([np.nanmin([front(X, T, x*19.5, float(fz(607))+e) for e in (2.2, -2.2)]) for x in X_]); yy = np.where(np.isfinite(yy), yy, y0+12); P = np.stack([a*19.5, yy[None]+2.2+a*0,")
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read(); s=s.replace("(.76+.29*","(.88+.17*").replace("(.78+.35*","(.86+.2*"); open(q,'w').write(s)
