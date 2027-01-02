def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_shape.py',[
("return min(y, c) if z < 872 else y","w_ = 1-ss(abs(x), 35.5, 42); return y+(min(y, c)-y)*w_ if z < 872 else y"),
("(41, 822)], 6., 7, 3.5)","(41, 822)], 4.6, 6, 3.)"),("(43, 842), (50, 812)], 8., 7, 4.)","(44, 842), (50, 812)], 6.5, 7, 3.)"),
("lock(comb(lm, 1.012+rg.uniform(-.006, .006), part=0)","lock(comb(lm, 1.012+rg.uniform(-.006, .006), .09 if abs(lm) < .85 else 0., part=0)"),
("[[0, 0], [1, 1], [1, 1], [1, 1], [1, 1], [2, 3]]","[[0, 0], [1, 1], [1, 1], [1, 1], [.7, 1], [.8, 3]]"),
])
