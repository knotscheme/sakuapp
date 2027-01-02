import os; from khv import *; import kaihatsu_head as KH
S=os.environ['S']; d=np.load(S+'/kh_x.npz'); X,F=d['X'],d['F']; f=KH.Face(); h=KH.Hair(X,F); V,G,mx,b=KH.cap(h); print(np.degrees(mx).round().tolist()); 
hf=F[(X[F][:,:,2].min(1)>700)&(np.abs(X[F][:,:,0]).max(1)<90)]; hf=np.r_[hf[:,[0,1,2]],hf[:,[0,2,3]]]; VV=[X]; FF=[hf]; o=len(X)
for p,q in KH.eyes(X,F): FF.append(np.r_[q[:,[0,1,2]],q[:,[0,2,3]]]+o); VV.append(p); o+=len(p)
FF.append(G+o); VV.append(V); VV=np.concatenate(VV); FF=np.concatenate(FF)
import scipy.spatial as sp; T=sp.cKDTree(V)
def col(p,n): c=f(p,n); k=T.query(p)[0]<3.2; e=T.query(p)[0]; c[(e<3.0)&(h.inside((p-KH.C0)/np.linalg.norm(p-KH.C0,axis=1,keepdims=True))>-1)]=(48,46,46); return c
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([view2(VV,FF,a,(0,-35,820),82,col,620) for a in q]) for q in ((0,35),(90,180))]))
