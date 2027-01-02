import sys,os; sys.path.insert(0,'tools'); n=sys.argv[1]; z0=float(sys.argv[2]); half=float(sys.argv[3]); out=sys.argv[4]
import preview_mob as p,numpy as np,cv2
from sculpt import raster,ndi
A=np.array; nz=lambda v:v/np.linalg.norm(v)
def go(az,clip=None,i=0,W=640,tx=True):
    P,N,F,U,Wt,tex,nm,an,J=p.load(n)
    V,M=(P.copy(),N.copy()) if clip is None else p.posed(n,clip,i)
    c0=A([0,0,z0]) if clip is None else A([*V[P[:,2]>z0-half][:,:2].mean(0),V[P[:,2]>z0-half][:,2].mean()])
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); X=(V-c0)@R.T; Q=M@R.T; s=W/2/half
    uv=np.stack([W/2+X[:,0]*s,W/2-X[:,2]*s],1); _,o,f=raster(uv,X[:,1],F,np.c_[U,Q],W,W); m=f>=0; o=o[m]; T=tex.shape[0]; tc=[(1-o[:,1])*T-.5,o[:,0]*tex.shape[1]-.5]
    col=np.stack([ndi.map_coordinates(tex[...,k],tc,order=1,mode='nearest') for k in range(3)],1) if tx else np.full((len(o),3),170.); q=o[:,2:5]; q/=np.linalg.norm(q,axis=1,keepdims=True)+1e-9
    im=np.full((W,W,3),52,np.float32); im[m]=col*(.42+.75*np.clip(q@nz(A([-.45,-.7,.6])),0,1))[:,None]; return np.clip(im,0,255).astype(np.uint8)
if __name__=='__main__':
    r=[np.hstack([go(a) for a in (0,-45,90)]),np.hstack([go(a,tx=False) for a in (0,-45,90)]),np.hstack([go(0,'idle',5),go(-20,'bow',30) if n=='sayo' else go(-20,'idle',30),go(0,'talk',10)])]
    s=cv2.imread(f'art/raw/{n}_sheet.jpg'); cv2.imwrite(out,cv2.resize(np.vstack(r),None,fx=.8,fy=.8,interpolation=cv2.INTER_AREA)); print(s.shape)
