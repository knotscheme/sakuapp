# 布の確認: 4方向の粘土絵
import sys,os; S=os.environ['S']; sys.path[:0]=[S,'tools']; import numpy as np,cv2; from sculpt import raster,normals
def show(parts,out,cz=450,sc=.95,W=460,H=900,azs=(0,40,90,180),el=0):
    V=np.concatenate([p[0] for p in parts]); o=np.cumsum([0]+[len(p[0]) for p in parts]); F=np.concatenate([p[1]+k for p,k in zip(parts,o)]).astype(np.int32); C=np.concatenate([np.tile(np.array(p[2],float),(len(p[0]),1)) if np.ndim(p[2])==1 else p[2] for p in parts]); N=np.concatenate([normals(p[0].astype(float),p[1].astype(np.int32)) for p in parts]); r=[]
    for az in azs:
        a=np.radians(az); R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); e=np.radians(el); R=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@R; q=(V-[0,0,cz])@R.T; n=N@R.T
        _,at,fid=raster(np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float),q[:,1].astype(float),F,np.c_[n,C].astype(float),W,H); m=at[...,:3]; m=m/(np.linalg.norm(m,axis=2,keepdims=True)+1e-9); m=np.where(m[...,1:2]>0.15,-m,m)
        i=at[...,3:]*(.22+.75*np.clip(m@np.array([-.55,-.5,.67]),0,1)+.18*np.clip(m@np.array([.85,-.2,.3]),0,1))[...,None]; i[fid<0]=60; r.append(np.clip(i,0,255).astype(np.uint8))
    cv2.imwrite(out,np.hstack(r))
