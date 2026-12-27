import sys; sys.path.insert(0,'.')
from preview_mob import *
n='kamaitachi';P,N,F,U,W,tex,nm,an,J=load(n); names=list(skel(n)[0]);E=np.unique(np.sort(np.r_[F[:,:2],F[:,1:],F[:,[0,2]]],axis=1),axis=0);L0=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)
for i in (14,16,18,34,36,38):
    V,_=posed(n,'whirl',i);d=np.linalg.norm(V[E[:,0]]-V[E[:,1]],axis=1)-L0;o=np.argsort(-d)[:400:80]
    print(i,round(np.percentile(d,99.9)*.26,1)); 
    for q in o[:3]:
        for v in E[q]: print('   ',P[v].round(),{names[k]:round(float(W[v,k]),2) for k in np.flatnonzero(W[v])})
