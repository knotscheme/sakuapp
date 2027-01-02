# 九尾を実際の動きで: kv.py out clip:frame:az[:bone:scale[:el]] ...
import os,sys; S=os.environ['S']; os.environ.setdefault('WORK',S); av=sys.argv[:]; sys.path[:0]=[S,'tools']
sys.argv=['x']; exec(open(S+'/sc2.py').read().split('W,H=560,960')[0].replace('w=sys.argv','w_=sys.argv')); import mv, body_base as B, dangle as DG, shogatsu_rig as KR
rw=np.load(S+'/shogatsu_rig.npz'); RW=rw['W']; V0,F0=rw['V'].astype(float),k['F'].astype(np.int32); NM=[str(n) for n in rw['names']]; TB=KR.table(rw)
for n,t in TB.items(): B.J[n]=np.array(t[1],float)
_,iv=np.unique(np.c_[np.round(V0,1),np.repeat(0,len(V0))],axis=0,return_inverse=True); iv=iv.ravel()
def nrm(X,F):
    n=np.cross(X[F[:,1]]-X[F[:,0]],X[F[:,2]]-X[F[:,0]]); N=np.zeros((iv.max()+1,3)); [np.add.at(N,iv[F[:,j]],n) for j in range(3)]; N=N[iv]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9; a=np.zeros((len(X),3)); [np.add.at(a,F[:,j],n) for j in range(3)]; a/=np.linalg.norm(a,axis=1,keepdims=True)+1e-9; b=(a*N).sum(1)<.35; N[b]=a[b]; return N
FPS=30; SIM={}; VEL=dict(run=(0,-2550,0),walk=(0,-680,0))
def body(c,i): X,w,s,q,D,P=mv.frame(c,i); return w,s,D,P
def solve(c):
    """クリップの頭から揺れを積む"""
    if c in SIM: return SIM[c]
    n=len(mv.A[c][0]); lp=mv.A[c][1]; seq=(list(range(n))*(2 if n<60 else 1) if lp else [0]*25)+list(range(n)); d=DG.Dangle(TB,B.J,DG.CAPS['shogatsu']); out={}
    for i in seq: w,s,D,P=body(c,i); d.step(D,P,1/FPS,vel=VEL.get(c,(0,0,0))); out[i]=(w,s,D,P)
    SIM[c]=out; return out
def skin(D,P):
    X=np.zeros_like(V0)
    for i,n in enumerate(NM):
        q=np.flatnonzero(RW[:,i]>0)
        if len(q): X[q]+=RW[q,i,None]*((V0[q]-(mv.sk.rest(n) if n not in TB else B.J[n]))@D[n].T+P[n])
    return X
def pose(c,i): n=len(mv.A[c][0]); i=int(round(i*(n-1))) if isinstance(i,float) else i%n; w,s,D,P=solve(c)[i]; return skin(D,P),w,s,D,P
gt=np.zeros((2048,8,3),np.uint8)+np.array([52,50,46],np.uint8); at2=np.hstack([atl,gt]); gx=atl.shape[1]+4
def show(c,i,az,bone=None,sc=.66,el=6,W=440,H=560):
    X,w,s,D,P=pose(c,i); V=np.r_[X,w,s]; F=np.r_[F0,mv.wf+len(X),mv.sf+len(X)+len(w)]; n2=np.zeros((len(V),3)); n2[:len(X)]=nrm(X,F0)
    for a_,f in ((len(X),mv.wf),(len(X)+len(w),mv.sf)): t=np.cross(V[f[:,1]+a_]-V[f[:,0]+a_],V[f[:,2]+a_]-V[f[:,0]+a_]); [np.add.at(n2,f[:,j]+a_,t) for j in range(3)]
    n2/=np.linalg.norm(n2,axis=1,keepdims=True)+1e-9; uv=np.r_[kuv,np.tile([gx,900.],(len(w)+len(s),1))]; o=P[bone] if bone else P['Hips']+[0,0,-20]; V=V-[o[0],o[1],0]
    return cv2.resize(draw(V,F,n2,uv,at2,az,o[2],sc*2,W*2,H*2,el),(W,H),interpolation=cv2.INTER_AREA)
import nm as NMS; _B=NMS.atl('shogatsu'); _T=[at2]+[np.hstack([b,np.full((2048,at2.shape[1]-b.shape[1],3),d,np.uint8)]) for b,d in zip(_B[1:],((255,128,128),120))]
def draw(V,F,N,uv,atl,az,cz,sc,W,H,el=0): return NMS.shade(V,F,N,uv,_T,az,cz,sc,W,H,el)[0].astype(np.uint8)
if __name__=='__main__':
    o=[]
    for a in av[2:]:
        c,i,az,*z=a.split(':'); o.append(show(c,float(i),float(az),*( [z[0],float(z[1]),float(z[2]) if len(z)>2 else 0] if z else [])))
    n=4; cv2.imwrite(S+'/'+av[1],np.vstack([np.hstack(o[i:i+n]+[o[0]*0]*(n-len(o[i:i+n]))) for i in range(0,len(o),n)]))
