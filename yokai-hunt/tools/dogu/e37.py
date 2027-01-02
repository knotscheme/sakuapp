p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("n, m = 27, 21; u = np.linspace(-1, 1, n); t = np.linspace(0, 1, m);","n, m = 27, 25; u = np.linspace(-1, 1, n); t = np.r_[np.linspace(0, .13, 6), np.linspace(.13, 1, 20)[1:]];")
r("Z = 862-T*(116+","top = np.clip((.10-T)/.10, 0, 1); Y = Y-3.2*top**1.4-(1.2+.8*np.sin(X*.55))*top*(1-top)*2; Z = 871.5+1.0*np.sin(X*.09+1)*top-T*(125.5+")
r("(340, 470), w='cloth')","(340, 505), w='cloth')")
open(p,'w').write(s)
