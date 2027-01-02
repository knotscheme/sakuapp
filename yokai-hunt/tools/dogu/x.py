import sys; sys.argv=['x']
import kvn as K, numpy as np
k=K.k; X,w,s,D,P=K.pose('dodge',0.4); V0=K.V0; F=K.F0; nm=[str(n) for n in k['names']]; c=np.isin(k['part'],[i for i,n in enumerate(nm) if n=='cape']); f=F[c[F[:,0]]]
L=lambda V: np.stack([np.linalg.norm(V[f[:,a]]-V[f[:,b]],axis=1) for a,b in((0,1),(1,2),(2,0))],1)
a,b=L(V0),L(X); r=(b/(a+1)).max(1); o=np.argsort(-r)[:6]; print(np.percentile(r,[50,90,99,100]))
for t in o: print(r[t].round(1)); [print('  ',V0[i].round(),X[i].round(),{K.NM[j]:round(float(K.RW[i,j]),2) for j in np.flatnonzero(K.RW[i]>.03)}) for i in f[t]]
g=k['cape_p']; print(np.linalg.norm(np.diff(g,axis=1),axis=2)[::8].round(0))
