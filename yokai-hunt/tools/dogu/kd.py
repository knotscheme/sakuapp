# 開発者を実際の動きで: kd.py out clip:frac:az[:bone:half] ...
import os,sys; av=sys.argv[:]; sys.argv=['x','1']; S=os.environ['S']; sys.path[:0]=[S,'tools']
import numpy as np,cv2, ks2, mv, body_base as B, dangle as DG, kaihatsu_rig as KR
r=np.load(S+'/kaihatsu_rig.npz'); W,V0=r['W'],r['V'].astype(float); NM=[str(n) for n in r['names']]; TB=KR.table(r); F0=ks2.F
for n,t in TB.items(): B.J[n]=np.array(t[1],float)
import pickle, pv; mv.A.update(pickle.load(open(S+'/pc.pkl','rb'))); PC=pv.load(); ks2.TX['pc']=pv.TX; ks2.NM['pc']=np.zeros((8,8,3),np.float32); SIM={}; Q0=mv.R
VEL={'run':(0,-2550,0),'walk':(0,-680,0),'brisk':(0,-1200,0)}
PCG=__import__('json').load(open('art/base/pc_grips.json'))
def hands(D,P,q):
    if 'pc' in q: mv.sk.fingers(D,P,'L',PCG['hook' if q['lw']>.5 else 'plate']); mv.sk.fingers(D,P,'R',mv.G['relax'] if q['hold']<.01 else B.lerpg(mv.G['relax'],PCG['type'],q['hold']))

def solve(c):
    if c in SIM: return SIM[c]
    n=len(mv.A[c][0]); lp=mv.A[c][1]; seq=(list(range(n))*(2 if n<60 else 1) if lp else [0]*25)+list(range(n)); d=DG.Dangle(TB,B.J,DG.CAPS['kaihatsu']); o={}
    for i in seq: X,w,s,q,D,P=mv.frame(c,i); hands(D,P,q); d.step(D,P,1/30,vel=VEL.get(c.split('_')[-1],(0,0,0))); o[i]=(D,P,q)
    SIM[c]=o; return o
def skin(D,P):
    X=np.zeros_like(V0)
    for i,n in enumerate(NM):
        q=np.flatnonzero(W[:,i]>0)
        if len(q): X[q]+=W[q,i,None]*((V0[q]-(mv.sk.rest(n) if n not in TB else B.J[n]))@D[n].T+P[n])
    return X
_,iv=np.unique(np.round(V0,1),axis=0,return_inverse=True); iv=iv.ravel()
def nrm(X):
    F=F0; n=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]); N=np.zeros((iv.max()+1,3)); [np.add.at(N,iv[F[:,j]],n) for j in range(3)]; N=N[iv]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; a=np.zeros((len(X),3)); [np.add.at(a,F[:,j],n) for j in range(3)]; a/=np.linalg.norm(a,axis=1,keepdims=True)+1e-9; b=(a*N).sum(1)<.35; N[b]=a[b]; return N
def add(X,N,q):
    V,NN,F,U,T=[X],[N],[F0],[UV0],[TX0]; b=len(X)
    if 'pc' in q:
        for n,k in (('Blade','pc'),('Sheath','lid')): O,M=q[k]; v,f,nn,uv=PC[n]; V.append(v*905/1.7@M.T+O); NN.append(nn@M.T); F.append(f+b); U.append(uv); T.append(np.full(len(f),'pc')); b+=len(v)
    return np.concatenate(V),np.concatenate(NN),np.concatenate(F),np.concatenate(U),np.concatenate(T)
UV0,TX0=ks2.uv,ks2.tx.astype('<U5')
o=[]
if __name__=='__main__':
    for a in av[2:]:
        c,i,az,*z=a.split(':'); n=len(mv.A[c][0]); D,P,q=solve(c)[int(round(float(i)*(n-1)))]; X=skin(D,P); ks2.V,ks2.N,ks2.F,ks2.uv,ks2.tx=add(X,nrm(X),q); h=P[z[0]] if z else P['Hips']+[0,0,-20]; o.append(ks2.view(float(az),tuple(h),float(z[1]) if z else 500,(480,640),False))
    o+=[o[0]*0]*(-len(o)%4); cv2.imwrite(av[1],np.vstack([np.hstack(o[i:i+4]) for i in range(0,len(o),4)]))
