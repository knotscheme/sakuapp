p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("def comb(lm, r1, start=0.):","def comb(lm, r1, start=0., lc=None, end=1., lift=0., part=.13, wv=0.):")
r("sd_*.30*np.exp(-(lm/.5)**2)","sd_*part*np.exp(-(lm/.45)**2)"); r("puff = .055*","puff = .026*")
r("t = np.linspace(0, 1, 9); f = f0+(np.radians(207)-f0)*t;","t = np.linspace(0, end, 9); f = f0+(np.radians(207)-f0)*t;")
r("[0, .8, 1, .4, 0]); rr =","[0, .8, 1, .4, 0]); l = l+((lc-lm)*.75*np.exp(-((t-.5)/.26)**2) if lc is not None else 0)+wv*np.sin(t*7+lm*9)*t*(1-t)*4; rr =")
r("[.975, .5+.5*r1, r1, r1*.995, .985])+puff","[.975, .5+.5*r1, r1, r1*.995, .985])+puff+lift*np.clip((t/end-.55)/.45, 0, 1)**1.6")
i=s.index("    for lay, nb, w0, w1, r1 in ((0, 29,"); j=s.index("    for lay, nb, w0, w1, r1 in ((0, 9, 7, 8.5")
s=s[:i]+'''    for lm in np.linspace(-1.41, 1.41, 29): lock(comb(lm, 1.012+rg.uniform(-.006, .006), part=0), rg.uniform(6.2, 7.4), .30, None, 'head', 11, .72, True, tip=.45, root=.12)      # 地になる毛
    cl = np.r_[np.linspace(-1.36, -.12, 8), np.linspace(.12, 1.36, 8)]+rg.uniform(-.035, .035, 16)
    for ci, lc in enumerate(cl):      # 太い束。束の真ん中が高く、束と束の間は溝になる
        h = 1.045+rg.uniform(-.014, .022); wv = rg.uniform(-.035, .035)
        for i in range(8):
            d = rg.uniform(-.085, .085) if i else 0.; w = (5.6, 4.4, 3.6, 2.8, 2., 1.4, .9, .7)[i]*rg.uniform(.85, 1.15); cut = i in (2, 4, 5) or rg.random() < .2; e = rg.uniform(.50, .88) if cut else 1.; lock(comb(lc+d, h-.20*abs(d)+(.012 if i > 3 else 0), rg.uniform(-.02, .05+.05*i), lc, e, rg.uniform(.02, .085) if cut else 0., wv=wv+rg.uniform(-.012, .012)), w, .42, None, 'head', 12, .5 if cut else .72, True, tip=.03 if cut else .4, root=.10, wave=.8+.2*i)
    for i in range(22):      # 輪郭から浮く細い毛
        lm = rg.uniform(-1.3, 1.3); lock(comb(lm, 1.075+rg.uniform(0, .09), rg.uniform(0, .4), None, rg.uniform(.45, .95), rg.uniform(.03, .14), wv=rg.uniform(-.12, .12)), rg.uniform(.45, .85), .6, None, 'head', 11, .5, True, tip=.1, root=.2, wave=2.)
'''+s[j:]
r("lock(back(b, hairline(k)*(1-.02*lay)-(.08*rg.random() if lay else 0), .97,","lock(back(b, min(hairline(k)*(1-.02*lay)-(.08*rg.random() if lay else 0), 1.36 if 1.3 < k < 1.9 else 9), .97,")
r("w=bone, share='hair')\n    def snap","w=bone, share='hair')\n    def snap") if "w=bone, share='hair')\n    def snap" in s else None
# 結び髪：毛先を散らす
r("TIE+o*13+[0, 19, -L*.68], TIE+o*(7+5*lay)+[rg.uniform(-4, 4), 14, -L]]","TIE+o*(15+4*lay)+[0, 23, -L*.66], TIE+o*(16+9*lay)+[rg.uniform(-7, 7), 27+rg.uniform(-5, 12), -L*.92]]")
r("rg.uniform(w0, w1), .42, nz(A([-y, x, 0.])), 'hair', 9, .55, wave=1.5)","rg.uniform(w0, w1), .42, nz(A([-y, x, 0.])), 'hair', 9, .42, wave=2.6)")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("q = noise(h, w, .8, 40)*.5+noise(h, w, 2.2, 60)*.5; hi","q = noise(h, w, .8, 40)*.5+noise(h, w, 2.2, 60)*.6; tone = np.array([.72, 1.0, 1.35, .9])[np.minimum((u*4).astype(int), 3)]; hi")
r("(27+12*q+hi*(17+13*np.clip(q, -.5, 2)))*(1-","(27+15*q+hi*(22+20*np.clip(q, -.5, 2)))*tone*(1-"); r("9, 110); return np.stack([g*.98","7, 125); return np.stack([g*.98")
open(p,'w').write(s)
