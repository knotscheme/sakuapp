# film.py part of  : 新しいナナシの動画の一部を描く
import os,sys; S=os.environ['S']; a_,b_=int(sys.argv[1]),int(sys.argv[2]); sys.path[:0]=[S,'tools']
import nv; from nv import *; import motion
def uvof(nm): p=[m for m in mv.g['meshes'] if m['name']==nm][0]['primitives'][0]; i=p['attributes']['TEXCOORD_0']; a=mv.g['accessors'][i]; v=mv.g['bufferViews'][a['bufferView']]; return np.frombuffer(mv.bn,'<f4',a['count']*2,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,2)
wt=cv2.imread('art/rbx/hero_weapon_color.png'); w0=atl.shape[1]; tex=np.zeros((2048,w0+1024,3),np.uint8); tex[:,:w0]=atl; tex[:1024,w0:]=wt; wuv=np.r_[uvof('M_Weapon'),uvof('M_Saya')]*[1023,1023]+[w0,0]
SEQ=[('idle',.9,-35,-30),('walk',2.0,-60,-75),('run',2.4,-75,-20),('draw',1.4,-40,-25),('slash1',.95,-30,-20),('slash2',.95,-20,-35),('slash3',1.5,-35,-45),('dodge',.65,-60,-60),('heavy',1.9,-50,-30),('sheathe',2.2,-30,20)]
FR=[]
for c,sec,z0,z1 in SEQ:
    n=len(mv.A[c][0]); m=int(sec*30)
    for i in range(m): FR.append((c,i%n if mv.A[c][1] else min(i,n-1),z0+(z1-z0)*i/m))
W,H=540,720; yy=np.linspace(0,1,H)[:,None,None]; os.makedirs(S+'/film',exist_ok=True)
for fi in range(a_,len(FR),b_):
    c,i,az=FR[fi]; X,w,s,D,P=pose(c,int(i)); V=np.r_[X,w,s]; F=np.r_[F0,mv.wf+len(X),mv.sf+len(X)+len(w)]; n2=np.zeros((len(V),3)); n2[:len(X)]=nrm(X,F0)
    for o0,f in ((len(X),mv.wf),(len(X)+len(w),mv.sf)):
        t=np.cross(V[f[:,1]+o0]-V[f[:,0]+o0],V[f[:,2]+o0]-V[f[:,0]+o0]); [np.add.at(n2,f[:,j]+o0,t) for j in range(3)]
    n2/=np.linalg.norm(n2,axis=1,keepdims=True)+1e-9; o=P['Hips']; V=V-[o[0],o[1],0]
    im=draw(V,F,n2,np.r_[kuv,wuv],tex,az,455,.66*1.5,int(W*1.5),int(H*1.5),7); im=cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA); cv2.imwrite(f'{S}/film/{fi:04d}.png',im)
print(len(FR))
