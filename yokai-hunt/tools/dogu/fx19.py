import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
i=s.index("    from scipy.interpolate import PchipInterpolator\n    # しわ"); j=s.index("    D, bs = dress(s); o += [",i)
s=s[:i]+"    o += creases(s)\n"+s[j:]
R("o += [('Shiwa', join(fold), None), ('Miken', join(brow), None), ('Teeth'","o += [('Teeth'")
R("def build():",'''# ---- しわ：牙をむくと寄る皮。顔の皮と同じ絵を貼った薄い皮を、ふだんは下に沈めておき、口が開くと骨が浮かせる
WR = dict(Shiwa=([(392, 219, 414, 224, 440, 236), (382, 229, 404, 236, 432, 249), (372, 239, 392, 246, 418, 259), (404, 210, 420, 214, 446, 225)], 3.4), Miken=([(11, 172, 14, 190, 9, 208), (-11, 172, -14, 190, -9, 208), (0, 178, 0, 190, 0, 200), (-12, 213, 0, 210, 12, 213)], 3.1), Kuchi=([(352, 335, 372, 333, 374, 357), (356, 325, 384, 325, 383, 360), (364, 317, 395, 322, 392, 360)], 2.1))


def ridge(kind, a, b):
    """しわの山の高さ（0〜1）。a, b: その場所の絵の座標"""
    P, w = WR[kind]; h = np.zeros(np.shape(a)); t = np.linspace(0, 1, 41)
    for q in P:
        x = (1-t)**2*q[0]+2*t*(1-t)*q[2]+t*t*q[4]; y = (1-t)**2*q[1]+2*t*(1-t)*q[3]+t*t*q[5]; d = np.hypot(np.asarray(a)[..., None]-x, np.asarray(b)[..., None]-y); i = d.argmin(-1); h = np.maximum(h, np.exp(-(d.min(-1)/w)**2)*np.sin(np.pi*np.clip(.12+.80*t[i], 0, 1))**.6)
    return h


def creases(s):
    def sheet(nm, n, m, at, out, amp, edge=3.2):
        V = np.zeros((n, m, 3)); N = np.zeros((n, m, 3))
        for i in range(n):
            for j in range(m):
                (p, d, a, b) = at(i/(n-1), j/(m-1)); e = min(i, n-1-i, 1.6*j, 1.6*(m-1-j))/3.; e = 1-min(e, 1.); V[i, j] = lift(s, A(p, float), d, -out-edge*e+amp*ridge(nm, a, b)*(1-e)); N[i, j] = d
        T_ = []
        for i in range(n-1):
            for j in range(m-1): p = i*m+j; T_ += [(p, p+1, p+m+1), (p, p+m+1, p+m)]
        V, N, T_ = V.reshape(-1, 3), N.reshape(-1, 3), A(T_); nn = np.cross(V[T_[:, 1]]-V[T_[:, 0]], V[T_[:, 2]]-V[T_[:, 0]]); T_ = T_ if (nn*N[T_[:, 0]]).sum() > 0 else T_[:, ::-1]; return V, T_
    vz = lambda v: 707-(v-210)*1.06; uy = lambda u: (UV(u, 210)[0]-CX)*K
    def muz(i, j):
        u = 366+88*i; q = np.radians(-104+208*j); y = uy(u); c = (0, y, vz(ip(u, (366, 268), (400, 246), (454, 246)))); d = A([np.sin(q), -.18, np.cos(q)]); p = lift(s, A(c, float), d, 0); return c, d, u, 210+(707-p[2])/1.06
    def mik(i, j): v = 166+52*i; x = -27+54*j; return (x, -240, vz(v)), (0, -1, .12), x/1.0, v
    out = [('Shiwa', sheet('Shiwa', 26, 27, muz, 6.6, 5.0), None), ('Miken', sheet('Miken', 17, 17, mik, 7.6, 4.6), None)]; k = []
    for g in (1, -1):
        def kuc(i, j, g=g): q = np.radians(-150+215*i); r = 5+27*j; a, b = 361+r*np.cos(q), 346+r*np.sin(q); return (0, (a-CX)*K, (GY-b)*K), (g, 0, 0), a, b
        k.append(sheet('Kuchi', 23, 12, kuc, 6.8, 4.4))
    out.append(('Kuchi', join(k), None)); return out


def build():''')
i=s.index("k = np.isin(nm, ('Shiwa', 'Miken'));"); j=s.index("k = nm == 'Cheek'; e_",i); s=s[:i]+s[j:]
R("    body, jaw = nm == 'Body', nm == 'Jaw';","    body, jaw = np.isin(nm, ('Body', 'Shiwa', 'Miken', 'Kuchi')), nm == 'Jaw';")
i=s.index("k = nm == 'Cheek'; e_"); s=s[:i]+"""
    for q, a_, b_ in (('Shiwa', u, v), ('Miken', x, v), ('Kuchi', px, py)):      # 谷に影、山に光
        k = nm == q
        if k.any(): h_ = ridge(q, a_[k], b_[k]); w = WR[q][1]; near = np.max([np.exp(-((np.hypot(a_[k][:, None]-A([(1-t)**2*c[0]+2*t*(1-t)*c[2]+t*t*c[4] for t in np.linspace(0, 1, 21)]), b_[k][:, None]-A([(1-t)**2*c[1]+2*t*(1-t)*c[3]+t*t*c[5] for t in np.linspace(0, 1, 21)])).min(1)-w*1.55)/(w*.62))**2) for c in WR[q][0]], axis=0); col[k] *= (1-.62*near*(1-h_)+.05*h_)[:, None]
    """+s[i:]
R("    if part == 'Shiwa': return {'ShiwaL': (x > 0)*1., 'ShiwaR': (x <= 0)*1.}","    if part in ('Shiwa', 'Kuchi'): g = st((x+9)/18); return {'ShiwaL': g, 'ShiwaR': 1-g}")
R("(152-a)*.98-74","(152-a)*.86-69")
R("st((z-700)/58)","st((z-700)/58)*st((np.abs(x)-10)/26)")
R("1.1*ear), (-ear, -.4*ear, -1.1*ear)","1.*ear), (-ear, -.4*ear, -1.*ear)")
open(f,'w').write(s)
