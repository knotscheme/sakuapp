p='tools/swords.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("au = lambda c: (c[..., 2]-c[..., 0] > 22) & (c.mean(-1) > 42) & (c[..., 1]-c[..., 0] > 10)","au = lambda c: (c[..., 1] > .66*c[..., 2]) & (c[..., 1]-c[..., 0] > 14) & (c.mean(-1) > 40)")
r("C('8f2a22')*(.62","C('841d17')*(.62")
i=s.index("    for i in range(N):\n        a = r.uniform(0, 2*PI); k = r.random()**.5"); j=s.index("#KAMI>")
s=s[:i]+"""    for i in range(N):      # 太い束を芯に、細い毛を外へ
        big = i < N*.45; stray = i > N*.90; a = r.uniform(0, 2*PI); k = r.random()**.5*(.80 if big else 1.); L_ = r.uniform(.80, 1.) if big else r.uniform(.45, 1.); u = np.linspace(0, L_, 34); P = Bz(G, u); sp = .009+.050*np.sin(PI*np.clip(u/1.04, 0, 1))**.8; T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; nn = np.stack([T[:, 2], T[:, 1]*0, -T[:, 0]], 1); ph = a+r.uniform(-.7, .7)
        off = k*math.cos(a)*sp+.016*u*np.sin(u*10+ph*.6)+(.030 if stray else .012)*(u/L_)**3*r.normal(); P = P+nn*off[:, None]+np.array([0, 1, 0])*(k*math.sin(a)*sp*.55+.010*u*np.cos(u*13+ph))[:, None]; w = r.uniform(.0050, .0092) if big else .0010 if stray else r.uniform(.0018, .0036)
        s.tube([tuple(p) for p in P], lambda q: w*min(1, .42+q*2.2)*(1-q**2.4)**.9+.0002, 'hair', 6 if big else 4, .7, bend=False)
"""+s[j:]
r("(-.27, 0, -.40), (-.40, 0, -.22), (-.330, 0, .02), (-.375, 0, .20), (-.320, 0, .42)","(-.27, 0, -.40), (-.43, 0, -.22), (-.345, 0, .02), (-.400, 0, .20), (-.350, 0, .44)")
r("N=190","N=300"); r("(1.46, .20, .02)","(1.46, .20, .04)")
open(p,'w').write(s)
