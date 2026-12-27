import sys,os; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); S=os.environ['S']; sys.path.insert(0,S)
import numpy as np,cv2; from sculpt import raster,normals
def shade(V,F,az,c,sc,W,H,el=0):
    N=normals(V,F); r=np.radians(az); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); e=np.radians(el); X=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]]); M=X@R; q=(V-c)@M.T; n=N@M.T
    _,at,fid=raster(np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float),q[:,1].astype(float),F.astype(np.int32),n.astype(float),W,H)
    m=at/(np.linalg.norm(at,axis=2,keepdims=True)+1e-9); L=np.array([-.55,-.55,.63]); L2=np.array([.85,-.2,.2]); c_=(.2+.75*np.clip(m@L,0,1)+.15*np.clip(m@L2,0,1))[...,None]*np.array([188,200,212.]); o=np.zeros((H,W,3))+(70,66,60); o[fid>=0]=c_[fid>=0]; return np.clip(o,0,255).astype(np.uint8)
if __name__=='__main__':
    d=np.load(S+'/body_hi.npz'); m=lambda v,f:(v*[-1,1,1],f[:,::-1]); hr=m(d['hv'],d['hf']); 
    V=np.r_[d['bv'],d['hv'],hr[0]]; F=np.r_[d['bf'],d['hf']+len(d['bv']),hr[1]+len(d['bv'])+len(d['hv'])]
    n=normals(d['bv'],d['bf']); print('outward', (n*(d['bv']-[0,0,500]))[:,1].mean())
    cv2.imwrite(S+'/bv.jpg',np.hstack([shade(V,F,z,np.array([0,-5,455.]),1.05,440,1000) for z in (0,35,90,145,180)]))
    c=np.array([150,18,410.]); cv2.imwrite(S+'/hv.jpg',np.vstack([np.hstack([shade(d['hv'],d['hf'],z,c,3.6,430,620,el) for z in r]) for el,r in ((0,(0,60,90,150)),(0,(180,240,270,330)))]))
