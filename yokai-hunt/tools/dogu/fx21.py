import os,re; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
def cut(a,b,new):
    global s; assert s.count(a)==1,a; i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
cut("# ---- しわ：牙をむくと寄る皮","def build():",'''# ---- しわ：牙をむくと寄る皮。細いすじを一本ずつ、口が開いた時の場所に置き、骨の動きの分だけ戻して皮の下に沈めておく
WR = [((347, 337.6), (337, 336.8), (328.5, 343.5)), ((353, 340.4), (341, 340), (332, 347.6)), ((358.5, 343.4), (347, 343), (337.5, 350)), ((358, 341.5), (369.5, 341), (371, 352)), ((362, 337.6), (375, 339.5), (377, 351))]
SHIWA = dict(ShiwaL=((0., -190., 600.), (-4.2, 0, 4.0)), ShiwaR=((0., -190., 600.), (-4.2, 0, -4.0)), Miken=((0., -200., 540.), (3.0, 0, 0)))


def creases(s):
    L, rec = [], []; SINK = 4.; SEC = ((-1, -.9, 1), (-.45, 1.3, .84), (-.08, .5, .40), (.45, 2.3, 1.0), (1, -.9, 1))      # 切り口（幅, 高さ, 明るさ）：谷のすじと、寄った皮の山
    def nrm(p): e = np.eye(3)*3; n = A([val(s, p+q)-val(s, p-q) for q in e]).ravel(); return n/np.linalg.norm(n)
    def slide(b, p): o, a = SHIWA[b]; return np.cross(np.radians(a), p-A(o))
    def strip(C, w, bone, amp=1.):
        m = len(C); C = A(C); T = np.gradient(C, axis=0); V = []
        for i in range(m):
            t = i/(m-1); e = np.sin(np.pi*(.03+.94*t))**.55; n = nrm(C[i]); a = np.cross(n, T[i]); a /= np.linalg.norm(a)
            for u, h, k in SEC:
                p = C[i]+a*u*w*e; n_ = nrm(p); p = p-n_*val(s, p).item(); h = h*amp*e-(1-e)*1.6; g = float(st(A((p[0]+9)/18))); B_ = {'Miken': 1.} if bone == 'Miken' else {'ShiwaL': g, 'ShiwaR': 1-g}
                d = sum(c*slide(b, p) for b, c in B_.items()); q = np.clip((h+SINK)/max(d @ n_, 1.), 0, 1); v = p+h*n_-q*d; V.append(v); rec.append((*v, *(q*B_.get(b, 0) for b in SHIWA), 1-(1-k)*e))
        F = [t for i in range(m-1) for j in range(4) for t in ((i*5+j, i*5+j+1, i*5+j+6), (i*5+j, i*5+j+6, i*5+j+5))]; V, F = A(V), A(F); n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])
        L.append((V, F if (n*A([nrm(V[i]) for i in F[:, 0]])).sum() > 0 else F[:, ::-1]))
    bez = lambda a, b, c, m: [(1-t)**2*A(a, float)+2*t*(1-t)*A(b, float)+t*t*A(c, float) for t in np.linspace(0, 1, m)]
    for g in (1, -1):
        for k, P in enumerate(WR): strip([lift(s, A(U3(*q)), (g*1., 0, .25), 0) for q in bez(*P, 13)], (5.2, 5.4, 4.6, 5.0, 4.2)[k], 'S')
        strip([lift(s, A([g*x, -240, (GY-y)*K]), (0, -1, .1), 0) for x, y in bez((15, 317), (19, 324), (9, 331), 12)], 5.0, 'Miken')
    for x, w in ((336.5, 4.4), (331.5, 4.6), (326.5, 4.0)):      # 鼻すじを横切るしわ
        c = A(U3(x+9, ip(x, (326, 345), (337, 338)))); strip([lift(s, c, (np.sin(a), -.5, np.cos(a)*.9), 0) for a in np.radians(np.linspace(-58, 58, 13))], w, 'S', .8)
    np.save(f'{os.environ["WORK"]}/fox_crease.npy', A(rec)); return [('Shiwa', join(L), None)]


def crease_at(p):
    from scipy.spatial import cKDTree
    c = np.load(f'{os.environ["WORK"]}/fox_crease.npy'); d, i = cKDTree(c[:, :3]).query(p, k=4); w = 1/(d+.02)**2; return (c[i, 3:]*w[..., None]).sum(1)/w.sum(1)[:, None]


''')
R("np.isin(nm, ('Body', 'Shiwa', 'Miken', 'Kuchi'))","np.isin(nm, ('Body', 'Shiwa'))")
cut("    for q, a_, b_ in (('Shiwa'","    k = nm == 'Cheek'; e_","    k = nm == 'Shiwa'\n    if k.any(): col[k] *= crease_at(pos[k])[:, 3:]\n")
cut("    if part == 'Miken': e =","    if part == 'Cheek': j","    if part == 'Shiwa': c = crease_at(V); return {**{b: c[:, i] for i, b in enumerate(SHIWA)}, 'Head': 1-c[:, :3].sum(1)}\n")
cut("B['ShiwaL'] = ","C = dog.curve","B.update({b: ('Head', o) for b, (o, _) in SHIWA.items()}); ") if "B['Miken'] = ('Head', (0., -200., 540.)); B['FangU']" in s else None
R("(-3.2*o, 0, 3.0*o)","(-4.2*o, 0, 4.0*o)"); R("(-3.2*o, 0, -3.0*o)","(-4.2*o, 0, -4.0*o)"); R("(2.0*o, 0, 0)","(3.0*o, 0, 0)")
R("1.1*ear)","-.5*ear)".replace('-','') ,2) if s.count("1.1*ear)")==2 else None
R("-ear, .4*ear, 1.*ear), (-ear, -.4*ear, -1.*ear)","-ear, .4*ear, .5*ear), (-ear, -.4*ear, -.5*ear)"); R("(-24-4*c, 7, 24)","(-24-4*c, 7, 12)"); R("(-24-4*c, -7, -24)","(-24-4*c, -7, -12)")
open(f,'w').write(s)
f=S+'/roar.py'; s=open(f).read()
s=s.replace("rz(3.0)@rx(-3.2)","rz(4.0)@rx(-4.2)").replace("rz(-3.0)@rx(-3.2)","rz(-4.0)@rx(-4.2)").replace("rx(2.0)","rx(3.0)").replace("rz(33*g_)","rz(15*g_)"); open(f,'w').write(s)
