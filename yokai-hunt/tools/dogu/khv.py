import sys; sys.path.insert(0,'tools')
import numpy as np, cv2; from sculpt import raster, normals
A=np.array
def view(V,F,az,c,half,px=760,col=None,wire=False,cull=True):
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); X=(V-A(c))@R.T; s=px/2/half; uv=np.stack([px/2+X[:,0]*s,px/2-X[:,2]*s],1); f=F if F.shape[1]==3 else np.r_[F[:,[0,1,2]],F[:,[0,2,3]]]
    N=normals(V,f.astype(np.int32))@R.T; a=np.c_[N] if col is None else np.c_[N,col]; keep=(np.abs(uv[f].mean(1)-px/2)<px*.75).all(1); d,at,fi=raster(uv,X[:,1],f[keep].astype(np.int32),a,px,px); on=fi>=0; n=at[...,:3]; n=n/(np.linalg.norm(n,axis=2,keepdims=True)+1e-9); L=A([-.4,-.7,.6]);L=L/np.linalg.norm(L); sh=.38+.62*np.clip(n@L,0,1)+.1*np.clip(n@A([.8,-.3,.2]),0,1); im=np.full((px,px,3),200.); im[on]=(sh[...,None]*(A([185.,190,200]) if col is None else at[...,3:6]))[on]; return np.clip(im,0,255).astype(np.uint8)
def view2(V,F,az,c,half,fn,px=760):
    """場所と向きから色を出して描く"""
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); X=(V-A(c))@R.T; s=px/2/half; uv=np.stack([px/2+X[:,0]*s,px/2-X[:,2]*s],1); f=F if F.shape[1]==3 else np.r_[F[:,[0,1,2]],F[:,[0,2,3]]]
    N=normals(V,f.astype(np.int32)); keep=(np.abs(uv[f].mean(1)-px/2)<px*.75).all(1); d,at,fi=raster(uv,X[:,1],f[keep].astype(np.int32),np.c_[V,N].astype(float),px,px); on=fi>=0; n=at[on][:,3:6]; n=n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9); m=n@R.T; L=A([-.4,-.7,.6]);L=L/np.linalg.norm(L); sh=.72+.33*np.clip(m@L,0,1); im=np.full((px,px,3),200.); im[on]=sh[:,None]*fn(at[on][:,:3],n); return np.clip(im,0,255).astype(np.uint8)
