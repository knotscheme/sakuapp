import os,sys; S=os.environ['S']; sys.path[:0]=[S,'tools']; import mv, numpy as np
R=mv.R
from scipy.spatial import cKDTree
hd=np.flatnonzero(mv.W[:,[i for i,n in enumerate(mv.B.NAMES) if n.endswith('L') and n[:-1].rstrip('123') in ('Hand','Thumb','Index','Middle','Ring','Pinky')]].sum(1)>.6)
def pen(X,q):
    O,Bs=R.saya(q); l=(X[hd]-O)@Bs; k=(l[:,2]>2)&(l[:,2]<330); 
    if not k.any(): return 0
    from anim import SC
    r=np.hypot(l[k,0]-(0),l[k,1]); return max(0,(9.5-r).max())
for c in ('draw','sheathe','heavy','idle','walk','run','fallen','lift_cloth'):
    P=mv.A[c][0]; o=[]
    for i in range(0,len(P),1 if len(P)<90 else 6):
        X,w,s,q,D,_=mv.frame(c,i); o.append(f"{i}:{q.get('lw',0):.2f}/{pen(X,q):.0f}")
    print(c,[x for x in o if not x.endswith('/0')])
