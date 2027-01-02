import os,sys; S=os.environ['S']; av=sys.argv[:]; sys.path[:0]=[S,'tools']
import nv; from nv import *; names=k['names']; fp=k['fpart']; o_=[]
for a in av[2:]:
    c,i,az,el,part=a.split(':'); X,w,s,D,P=pose(c,float(i)); m=np.flatnonzero([n.startswith(part) for n in names]); vs=np.isin(k['part'],m); 
    r=np.radians(float(az)); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); e=np.radians(float(el)); Q=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@R; o=(X[vs].min(0)+X[vs].max(0))/2; q=(X-o)@Q.T; W=H=600; sc=520/np.ptp(q[vs][:,[0,2]],axis=0).max()
    _,_,fid=raster(np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float),q[:,1].astype(float),F0,np.zeros((len(X),1)),W,H); t=q[F0]; g=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-9; im=np.zeros((H,W,3),np.uint8)+60; m=fid>=0; b=g[fid[m]]; c_=np.clip(-b[:,1],0,1)[:,None]*180+40; col=np.repeat(c_,3,1); col[b[:,1]>0]=(0,0,255); im[m]=col; o_.append(im)
cv2.imwrite(S+'/'+av[1],np.hstack(o_))
