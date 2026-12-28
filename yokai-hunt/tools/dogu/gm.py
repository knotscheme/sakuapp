import sys; sys.path[:0]=['tools']
import numpy as np, cv2, time, guren_mask as M; from sculpt import raster, normals
t=time.time(); o=M.build(); print(len(o), sum(len(a[2]) for a in o), time.time()-t)
V=np.concatenate([a[1] for a in o]); of=np.cumsum([0]+[len(a[1]) for a in o]); F=np.concatenate([a[2]+k for a,k in zip(o,of)]).astype(np.int32); N=np.concatenate([normals(a[1],a[2].astype(np.int32)) for a in o]); m=np.concatenate([[a[4]]*len(a[1]) for a in o])
C=np.zeros((len(V),3)); 
for k,c in dict(ha=(150,185,205),mtsuno=(40,42,60),men2=(60,60,64),me=(40,130,255),kuchi=(12,12,18)).items(): C[m==k]=c
for k in ('men','mimi'): C[m==k]=M.paint(V[m==k],N[m==k],k)[0]
def view(az,s=4,W=520,H=960,clay=False):
    a=np.radians(az); r=np.array([np.cos(a),np.sin(a),0]); f=np.array([-np.sin(a),np.cos(a),0]); xy=np.c_[W/2+(V@r+(26 if az else 0))*s, 20+(245-V[:,2])*s]; _,at,fid=raster(xy,V@f,F,np.c_[N,C],W,H); im=np.full((H,W,3),205.); on=fid>=0; n=at[on][:,:3]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; L=-f*.7-r*.4+np.array([0,0,.6]); L/=np.linalg.norm(L); g=.45+.75*np.clip(n@L,0,1); im[on]=(np.full((on.sum(),3),130.) if clay else at[on][:,3:])*g[:,None]; return im
p=cv2.imread('art/raw/guren_parts.jpg'); r=lambda x0: cv2.resize(p[21:261,x0:x0+130+0],None,fx=4,fy=4,interpolation=2)
r1=cv2.resize(p[21:271,72-0:202],(520,1000))[:960]; r1=cv2.resize(p[21:261,50:224],None,fx=4,fy=4,interpolation=2); r2=cv2.resize(p[21:261,230:374],None,fx=4,fy=4,interpolation=2)
W=696; cv2.imwrite(sys.argv[1],cv2.resize(np.hstack([r1,view(0,4,W,960),view(0,4,W,960,True),r2,view(-66,4,W,960),view(-66,4,W,960,True)]),None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA))
