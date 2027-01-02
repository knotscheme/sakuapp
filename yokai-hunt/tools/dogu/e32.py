p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
# 真ん中で分け、根元をふくらませて、ゆるく後ろへ流す
r("l = lm*np.interp(t, [0, .3, .55, .8, 1], [1, 1.04, .96, .55, .07]); rr = np.interp(t, [0, .12, .3, .8, 1], [.975, .5+.5*r1, r1, r1*.995, .985])",
  "sd_ = np.sign(lm) if abs(lm) > .02 else 1.; l = lm*np.interp(t, [0, .3, .55, .8, 1], [1, 1.04, .96, .55, .07])+sd_*.30*np.exp(-(lm/.5)**2)*np.interp(t, [0, .12, .35, .6, .85, 1], [0, .55, 1, .8, .2, 0]); puff = .055*np.exp(-((abs(lm)-.75)/.6)**2)*np.interp(t, [0, .15, .4, .7, 1], [0, .8, 1, .4, 0]); rr = np.interp(t, [0, .12, .3, .8, 1], [.975, .5+.5*r1, r1, r1*.995, .985])+puff")
r("rg.uniform(w0, w1), .30, None, 'head', 13, .72, True, tip=.45, root=.12)","rg.uniform(w0, w1), .30, None, 'head', 13, .72, True, tip=.45, root=.12, wave=(0, .9, 1.8)[lay])")
r("((6, 62, 24, 4), (13, 104, 27, 6), (24, 106, 22, 6))","((4, 74, 25, 5), (11, 108, 28, 7), (22, 116, 25, 7), (33, 92, 20, 5))"); r("w = (3., 2., 1.5, .9, .7, .6)[i]","w = (3., 2.2, 1.6, 1.2, .9, .7, .6)[i]")
r("for i in range(nn):\n                w","for i in range(nn):\n                cur = rg.uniform(-3, 7)\n                w")
r("A([sg*(X+f*.4), y0-5+x0*.35, z0-l*.68])","A([sg*(X+f*.4-cur*.5), y0-5+x0*.35, z0-l*.68])"); r("(X+f*1.6+5+4*(i % 3))","(X+f*1.6+6+cur)")
r("    for _ in range(16):      # はね毛","    for _ in range(34):      # はね毛"); r("l = rg.uniform(10, 20); lock([p0","l = rg.uniform(12, 30); lock([p0")
r("5.4, 1.5, 'fore', 'himo_t')","4.6, 1.15, 'fore', 'himo_t')")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("> (74 if wrap == 2 else 130)","> (52 if wrap == 2 else 130)"); r("c = A([122, 148, 178.])*(c/m)","c = A([126, 148, 173.])*(c/m)")
r("    if mt == 'cord': fib","    if p['name'].startswith('himo_t'): return f((40, 50, 60))*(1+.2*noise(h, w, .8, 3))[..., None], .9, 0, None\n    if mt == 'cord': fib")
r("p.get('share') or p['name']; p['key'] = k","p.get('share') or p['name']; k = 'himo_t' if p['name'].startswith('himo_t') else k; p['key'] = k")
open(p,'w').write(s)
