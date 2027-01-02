import numpy as np,sys,os
from collections import Counter,defaultdict
for w in ('hero','oni'):
    d=np.load(f'{os.environ["WORK"]}/{w}_rig.npz'); P=d['P'];F=d['F']; _,i=np.unique(P.round(2),axis=0,return_inverse=True); i=i.ravel(); Q=np.zeros((i.max()+1,3)); Q[i]=P; f=i[F]
    e=Counter(tuple(sorted(x)) for a,b in ((0,1),(1,2),(2,0)) for x in f[:,[a,b]]); be=[k for k,c in e.items() if c==1]; g=defaultdict(set)
    for a,b in be: g[a].add(b); g[b].add(a)
    seen=set(); print(w,'boundary edges',len(be))
    for s in list(g):
        if s in seen: continue
        st=[s]; c=[]
        while st:
            x=st.pop()
            if x in seen: continue
            seen.add(x); c.append(x); st+=g[x]
        q=Q[c]; 
        if len(c)>2 and np.ptp(q,0).max()>8: print(len(c),q.min(0).round(),q.max(0).round())
