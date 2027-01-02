from khv import *; import kaihatsu_head as KH, os
X,F,_=KH.head(); f=F[(X[F][:,:,2].min(1)>700)&(np.abs(X[F][:,:,0]).max(1)<75)]
def cl(az,c,half,px=560):
    T=np.r_[f[:,[0,1,2]],f[:,[0,2,3]]].astype(np.int32); t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); Y=(X-A(c))@R.T; s=px/2/half; q=np.stack([px/2+Y[:,0]*s,px/2-Y[:,2]*s],1); N=normals(X,T)@R.T; d,a,fi=raster(q,Y[:,1],T,N.astype(float),px,px); im=np.full((px,px,3),200.); on=fi>=0; n=a[on]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; l=A([-.6,-.4,.6]); l/=np.linalg.norm(l); im[on]=(60+170*np.clip(n@l*.6+.35,0,1))[:,None]; return im
cv2.imwrite(os.environ['S']+'/look8.jpg',np.vstack([np.hstack([cl(a,(0,-25,775),52) for a in q]) for q in((0,35,60),(90,120,180-35))]))
