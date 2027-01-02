def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/nanashi_rig.py',[
("    for nm in ('tasuki', 'bow'): m = K == nm; W[m] = near(V[m], V[s], Ws, k=16, r=10)",
"""    To = V[t]; Wt = W[t].copy(); Wt[:, arm] *= .35; Wt /= Wt.sum(1, keepdims=True); up = ss(z, 700, 748)[:, None]      # 襷：脇から下は胴だけに付き、肩の上だけ肩に付く
    for nm in ('tasuki', 'bow'): m = K == nm; W[m] = near(V[m], To, Wt, k=24, r=16)*(1-up[m])+near(V[m], V[s], Ws, k=16, r=10)*up[m]
    m = K == 'tasuki'; ix = np.full(len(V), -1); ix[m] = np.arange(m.sum()); W[m] = smooth(V[m], ix[F[m[F].all(1)]], W[m], 12)""")])
ed('tools/nanashi_make.py',[("[392, 410, 506], [0, 4, 19]","[436, 450, 506], [0, 4, 17]"),("(pos[:, 2] > 392))[:, None]","(pos[:, 2] > 434))[:, None]")])
s=open(__import__('os').environ['S']+'/nv.py').read().replace("bone=None,sc=.95","bone=None,sc=.72"); open(__import__('os').environ['S']+'/nv.py','w').write(s)
