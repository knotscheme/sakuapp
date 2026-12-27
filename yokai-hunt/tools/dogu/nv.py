# 新しいナナシを実際の動きで: nv.py out clip:frame:az[:bone:scale[:el]] ...
import os,sys; S=os.environ['S']; av=sys.argv[:]; sys.path[:0]=[S,'tools']
import fcn; from fcn import *; import mv, body_base as B
rw=np.load(S+'/nanashi_rig.npz'); RW=rw['W']; V0,F0=k['V'].astype(float),k['F'].astype(np.int32)
_,iv=np.unique(np.round(V0,2),axis=0,return_inverse=True); iv=iv.ravel()
def nrm(X,F):
    n=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]); N=np.zeros((iv.max()+1,3)); [np.add.at(N,iv[F[:,j]],n) for j in range(3)]; N=N[iv]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; a=np.zeros_like(X); [np.add.at(a,F[:,j],n) for j in range(3)]; a/=np.linalg.norm(a,axis=1,keepdims=True)+1e-9; b=(a*N).sum(1)<.35; N[b]=a[b]; return N
def pose(c,i):
    X,w,s,q,D,P=mv.frame(c,i); return mv.sk.skin(D,P,V0,RW),w,s,D,P
gt=np.zeros((2048,8,3),np.uint8)+np.array([52,50,46],np.uint8); at2=np.hstack([atl,gt]); gx=atl.shape[1]+4
def show(c,i,az,bone=None,sc=.72,el=6,W=440,H=560):
    X,w,s,D,P=pose(c,i); V=np.r_[X,w,s]; F=np.r_[F0,mv.wf+len(X),mv.sf+len(X)+len(w)]; n2=np.zeros((len(V),3)); n2[:len(X)]=nrm(X,F0)
    for a_,f in ((len(X),mv.wf),(len(X)+len(w),mv.sf)): t=np.cross(V[f[:,1]+a_]-V[f[:,0]+a_],V[f[:,2]+a_]-V[f[:,0]+a_]); [np.add.at(n2,f[:,j]+a_,t) for j in range(3)]
    n2/=np.linalg.norm(n2,axis=1,keepdims=True)+1e-9; uv=np.r_[kuv,np.tile([gx,900.],(len(w)+len(s),1))]; o=P[bone] if bone else P['Hips']+[0,0,-40]; V=V-[o[0],o[1],0]
    return cv2.resize(draw(V,F,n2,uv,at2,az,o[2],sc*2,W*2,H*2,el),(W,H),interpolation=cv2.INTER_AREA)
if __name__=='__main__':
    o=[]
    for a in av[2:]:
        c,i,az,*z=a.split(':'); o.append(show(c,float(i),float(az),*( [z[0],float(z[1]),float(z[2]) if len(z)>2 else 0] if z else [])))
    n=4; cv2.imwrite(S+'/'+av[1],np.vstack([np.hstack(o[i:i+n]+[o[0]*0]*(n-len(o[i:i+n]))) for i in range(0,len(o),n)]))
