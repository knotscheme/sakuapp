import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("[(392, 219, 414, 224, 440, 236), (382, 229, 404, 236, 432, 249), (372, 239, 392, 246, 418, 259), (404, 210, 420, 214, 446, 225)], 3.4","[(394, 220, 404, 224, 420, 238), (384, 229, 398, 235, 418, 251), (374, 239, 388, 245, 410, 262)], 3.2")
R("[(352, 335, 372, 333, 374, 357), (356, 325, 384, 325, 383, 360), (364, 317, 395, 322, 392, 360)], 2.1","[(350, 337, 369, 333, 373, 352), (352, 328, 378, 326, 381, 351)], 2.1")
i=s.index("    def sheet(nm, n, m, at"); j=s.index("        T_ = []\n        for i in range(n-1):\n            for j in range(m-1): p = i*m+j",i)
s=s[:i]+"""    rec = []
    def sheet(nm, n, m, at, out, amp):
        V = np.zeros((n, m, 3)); N = np.zeros((n, m, 3))
        for i in range(n):
            for j in range(m):
                (p, d, a, b) = at(i/(n-1), j/(m-1)); e = st(np.clip(min(i/n, 1-(i+1)/n, j/m, 1-(j+1)/m)*4.2, 0, 1)); V[i, j] = lift(s, A(p, float), d, -1.2+e*(1.9-out+amp*ridge(nm, a, b))); N[i, j] = d; rec.append((*V[i, j], e))
"""+s[j:]
R("u = 366+88*i; q = np.radians(-104+208*j)","u = 364+62*i; q = np.radians(-112+224*j)")
R("(366, 268), (400, 246), (454, 246)","(364, 270), (398, 248), (426, 250)")
R("26, 27, muz, 6.6, 5.0","24, 33, muz, 5.0, 3.8"); R("17, 17, mik, 7.6, 4.6","19, 19, mik, 5.0, 3.6"); R("23, 12, kuc, 6.8, 4.4","21, 13, kuc, 5.2, 3.6")
R("q = np.radians(-150+215*i); r = 5+27*j; a, b = 361","q = np.radians(-158+185*i); r = 3+24*j; a, b = 360")
R("out.append(('Kuchi', join(k), None)); return out","out.append(('Kuchi', join(k), None)); np.save(f'{os.environ[\"WORK\"]}/fox_crease.npy', A(rec)); return out")
R("def creases(s):","""def crease_e(p):
    from scipy.spatial import cKDTree
    c = np.load(f'{os.environ["WORK"]}/fox_crease.npy'); d, i = cKDTree(c[:, :3]).query(p, k=4); w = 1/(d+.05); return (c[i, 3]*w).sum(1)/w.sum(1)


def creases(s):""")
R("col[k] *= (1-.62*near*(1-h_)+.05*h_)[:, None]","col[k] *= (1-(.50*near*(1-h_)-.04*h_)*sm(.35, .9, crease_e(pos[k])))[:, None]")
R("if part == 'Miken': return {'Miken': one}","if part == 'Miken': e = crease_e(V); return {'Miken': e, 'Head': 1-e}")
R("g = st((x+9)/18); return {'ShiwaL': g, 'ShiwaR': 1-g}","g = st((x+9)/18); e = crease_e(V); return {'ShiwaL': g*e, 'ShiwaR': (1-g)*e, 'Head': 1-e}")
R("(-4.2*o, 0, 4.0*o)","(-3.2*o, 0, 3.0*o)"); R("(-4.2*o, 0, -4.0*o)","(-3.2*o, 0, -3.0*o)"); R("(3.0*o, 0, 0)","(2.0*o, 0, 0)")
open(f,'w').write(s)
f=S+'/roar.py'; s=open(f).read()
s=s.replace("rz(4.0)@rx(-4.2)","rz(3.0)@rx(-3.2)").replace("rz(-4.0)@rx(-4.2)","rz(-3.0)@rx(-3.2)").replace("rx(3.0)","rx(2.0)"); open(f,'w').write(s)
