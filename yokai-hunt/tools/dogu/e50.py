def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("lock(comb(lm, 1.075+rg.uniform(0, .09)","lock(comb(lm, 1.048+rg.uniform(0, .035)"),
("Q[-1] = (Q[-1][0]+sg*rg.uniform(0, 4), Q[-1][1]+rg.uniform(-3, 5), Q[-1][2]);","fl = rg.uniform(3, 13)*(1 if lay else .6); Q = [(x+sg*fl*g, y, z) for (x, y, z), g in zip(Q, (0, .10, .32, .65, 1.))]; Q[-1] = (Q[-1][0]+sg*rg.uniform(0, 5), Q[-1][1]+rg.uniform(-3, 5), Q[-1][2]);"),
("for lay, nb, w in ((0, 6, 4.6), (1, 7, 2.6), (2, 7, 1.1)):","for lay, nb, w in ((0, 7, 5.), (1, 9, 3.2), (2, 9, 1.4)):"),
])
ed('tools/nanashi_make.py',[
("np.clip((-Y-27)/7, 0, 1)*np.clip((X-4)/8, 0, 1)","np.clip((-Y-25)/5, 0, 1)*np.clip((X-4)/8, 0, 1)"),("np.exp(-np.maximum(jd-4, 0)/19)*ju","np.exp(-(np.maximum(jd-4, 0)/26)**1.5)*ju"),
])
