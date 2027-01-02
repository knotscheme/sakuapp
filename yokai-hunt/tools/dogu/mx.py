import sys; who='hero'; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from preview_anim import *; import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
nm=R.names; st=ALL[who](); a=Wt[:,[i for i,n in enumerate(nm) if n.startswith(('UpperArm','UTw','Elbow','Forearm','FTw'))]].sum(1)
mx_=(a>.1)&(a<.9); print('mixed',mx_.sum()); 
for lo in range(500,760,20):
    z=mx_&(P[:,2]>=lo)&(P[:,2]<lo+20); 
    if z.sum(): print(lo,z.sum(),'|x|',np.percentile(abs(P[z,0]),[0,25,50,75,100]).round(),'y',np.percentile(P[z,1],[0,50,100]).round())
E=np.r_[F[:,[0,1]],F[:,[1,2]]]; g=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(P),)*2); n,l=cc(g,False); c=np.bincount(l); print('parts',sorted(c)[::-1][:20])
def pose(q):
    D,Q=R.solve(q); return sum(Wt[:,j,None]*((P-R.j[b])@D[b].T+Q[b]) for j,b in enumerate(nm))
el=lambda X:np.stack([np.linalg.norm(X[F[:,i]]-X[F[:,(i+1)%3]],axis=1) for i in range(3)],1); e0=el(P)
cnt=np.zeros(len(F)); 
for n_,i in (('dodge',5),('parry',4),('slash3',8),('slash3',25),('slash2',17),('heavy',10),('draw',19)):
    X=pose(st[n_][0][i]); e=el(X); b=((e-e0>15)&(e>1.8*(e0+1))).any(1); cnt+=b; C=P[F[b]].mean(1); print(n_,i,'stretched',b.sum(),'max',(e-e0).max().round())
b=cnt>0; C=P[F[b]].mean(1); k=(C//[30,40,40]).astype(int); u,c=np.unique(k,axis=0,return_counts=True)
for o in np.argsort(-c)[:14]: print((u[o]*[30,40,40]).tolist(),c[o])
