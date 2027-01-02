# kfilm.py part of : 九尾の動画の一部。揺れは動きをまたいで続ける
import os,sys; S=os.environ['S']; a_,b_=int(sys.argv[1]),int(sys.argv[2]); import kv; from kv import *
def uvof(nm): p=[m for m in mv.g['meshes'] if m['name']==nm][0]['primitives'][0]; i=p['attributes']['TEXCOORD_0']; a=mv.g['accessors'][i]; v=mv.g['bufferViews'][a['bufferView']]; return np.frombuffer(mv.bn,'<f4',a['count']*2,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,2)
wt=cv2.imread('art/rbx/hero_weapon_color.png'); w0=atl.shape[1]; tex=np.zeros((2048,w0+1024,3),np.uint8); tex[:,:w0]=atl; tex[:1024,w0:]=wt; wuv=np.r_[uvof('M_Weapon'),uvof('M_Saya')]*[1023,1023]+[w0,0]
SEQ=[('idle',1.6,-35,-30),('walk',2.2,-60,-75),('run',2.4,-75,-20),('run',1.6,140,175),('draw',1.4,-40,-25),('slash1',.95,-30,-20),('slash2',.95,-20,-35),('slash3',1.5,-35,-45),('dodge',.65,-60,-60),('heavy',1.9,-50,-30),('sheathe',2.2,-30,20)]
FR=[]
for c,sec,z0,z1 in SEQ:
    n=len(mv.A[c][0]); m=int(sec*30)
    for i in range(m): FR.append((c,i%n if mv.A[c][1] else min(i,n-1),z0+(z1-z0)*i/m))
dg=DG.Dangle(TB,B.J); W,H=540,720; os.makedirs(S+'/kfilm',exist_ok=True)
for fi,(c,i,az) in enumerate(FR):
    w,s,D,P=body(c,int(i))
    if fi==0: [dg.step(*[dict(q) for q in (D,P)],1/30) for _ in range(40)]
    dg.step(D,P,1/30,vel=VEL.get(c,(0,0,0)))
    if fi%b_!=a_: continue
    X=skin(D,P); V=np.r_[X,w,s]; F=np.r_[F0,mv.wf+len(X),mv.sf+len(X)+len(w)]; n2=np.zeros((len(V),3)); n2[:len(X)]=nrm(X,F0)
    for o0,f in ((len(X),mv.wf),(len(X)+len(w),mv.sf)): t=np.cross(V[f[:,1]+o0]-V[f[:,0]+o0],V[f[:,2]+o0]-V[f[:,0]+o0]); [np.add.at(n2,f[:,j]+o0,t) for j in range(3)]
    n2/=np.linalg.norm(n2,axis=1,keepdims=True)+1e-9; o=P['Hips']; V=V-[o[0],o[1],0]
    im=draw(V,F,n2,np.r_[kuv,wuv],tex,az,455,.66*1.5,int(W*1.5),int(H*1.5),7); cv2.imwrite(f'{S}/kfilm/{fi:04d}.png',cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA))
print(len(FR))
