import os,sys; S=os.environ['S']; a_=sys.argv[1:]; import kv; from kv import *
nm=k['names'][k['part']]; f=k['F']; e=np.r_[f[:,:2],f[:,1:],f[:,[2,0]]]; e=e[np.isin(k['w'][k['part']][e[:,0]],['sleeve'])]; l0=np.linalg.norm(V0[e[:,0]]-V0[e[:,1]],axis=1)
for a in a_:
    c,i=a.split(':'); X,*_=pose(c,float(i)); l=np.linalg.norm(X[e[:,0]]-X[e[:,1]],axis=1); r=l-l0; o=np.argsort(-r)[:200]; print(a,'>30u',(r>30).sum()); seen=0
    for j in o[::33]: print(nm[e[j,0]],l0[j].round(),l[j].round(),V0[e[j,0]].round(),[(NM[q],RW[e[j,0],q].round(2)) for q in np.flatnonzero(RW[e[j,0]])],[(NM[q],RW[e[j,1],q].round(2)) for q in np.flatnonzero(RW[e[j,1]])])
