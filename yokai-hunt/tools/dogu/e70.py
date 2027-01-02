def ed(p,*R):
    s=open(p).read()
    for a,b in R: assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
    open(p,'w').write(s)
