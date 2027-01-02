# 動かして見る: mv3.py 出力 角度 clip:frame ...
import sys,os; sys.argv=[sys.argv[0]]+sys.argv[1:]; sys.path[:0]=['tools',os.environ['S']]; import numpy as np,cv2, mv2, musume_rig as R
from mob_rig import skel
B=skel('musume')[0]; N=list(B); J=np.array([B[k][1] for k in N]); a=np.load(os.environ['WORK']+'/musume_anim.npz'); O=[(m,V,F,U,R.weights(str(m[0]),V.astype(float))) for m,V,F,U in mv2.ps]
def at(c,f):
    D,T=a[c+'_R'][f].astype(float),a[c+'_T'][f].astype(float); T=T-[T[1][0]*0,0,0]; o=[]
    for m,V,F,U,W in O:
        q=sum(np.broadcast_to(w,len(V))[:,None]*((V-J[N.index(k)])@D[N.index(k)].T+T[N.index(k)]) for k,w in W.items()); s=sum(np.broadcast_to(w,len(V)) for w in W.values()); o.append((m,q/s[:,None],F,U))
    return o
r=[]
for deg in sys.argv[2].split(','):
    q=[]
    for g in sys.argv[3:]: c,f=g.split(':'); mv2.ps=at(c,int(f)%len(a[c+'_R'])); q.append(mv2.view(-float(deg),460,680,.62,0,-20))
    r.append(np.hstack(q))
cv2.imwrite(sys.argv[1],np.vstack(r))
