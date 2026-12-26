import sys,os; os.environ.setdefault('WORK',os.environ['S']); S=os.environ['S']; sys.path.insert(0,'tools'); import numpy as np,cv2; import preview_mob as P; from scipy import ndimage as ndi
A=np.array; nz=lambda v:v/np.linalg.norm(v,axis=-1,keepdims=True)
def view(c,i,az,el,W,H,s,at,dist=2200):
    p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune'); V,M=P.posed('kitsune',c,i); t,e=np.radians(az),np.radians(el); C=A([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@A([[np.cos(t),-np.sin(t),0],[np.sin(t),np.cos(t),0],[0,0,1]]); q=(V-A(at))@C.T; f=dist/(dist+q[:,1]); uv=np.stack([W/2+q[:,0]*s*f,H/2-q[:,2]*s*f],1); _,o,fid=P.raster(uv.astype(float),q[:,1].astype(float),F,np.c_[U,M].astype(float),W,H); m=fid>=0
    im=np.zeros((H,W,3),np.float32)+A([44,40,34]); y=np.mgrid[0:H,0:W][0]/H; im*=(1.2-.7*np.abs(y-.5))[...,None]; o=o[m]; col=np.stack([ndi.map_coordinates(tex[...,k],[(1-o[:,1])*tex.shape[0]-.5,o[:,0]*tex.shape[1]-.5],order=1,mode='nearest') for k in range(3)],1); n=nz(o[:,2:5])@C.T; L=nz(A([-.45,-.70,.62])); d=np.clip(n@L,0,1); lit=(.42+.16*n[:,2]+.72*d+.25*np.clip(n@nz(A([.9,.3,.4])),0,1)**2)[:,None]
    tail=o[:,0]*tex.shape[1]>tex.shape[0]; fire=np.clip((col[:,0]-col[:,2]-14)/40,0,1)*tail; g=np.zeros((H,W,3),np.float32); g[m]=col*fire[:,None]*A([1.15,1.0,.75]); im[m]=col*lit*(1-fire[:,None])+col*A([1.06,1.0,.94])*fire[:,None]
    im+=cv2.GaussianBlur(g,(0,0),W/60)*.34+cv2.GaussianBlur(g,(0,0),W/200)*.12; return np.clip(im,0,255).astype(np.uint8)
if __name__=='__main__':
    B=cv2.imread('art/raw/kitsune_look.jpg'); a=view('idle',0,22,17,1536,2048,1.36,(0,40,470),1700); a=cv2.resize(a,(768,1024),interpolation=cv2.INTER_AREA); cv2.imwrite(S+'/look.jpg',np.hstack([B,a]))
    R=cv2.imread('art/raw/kitsune_sheet.jpg')[190:610]; q=1.46; R=cv2.resize(R,None,fx=q,fy=q,interpolation=cv2.INTER_CUBIC); W=R.shape[1]; H=R.shape[0]; b=np.zeros_like(R)
    for x0,x1,cx,az in ((0,320,168.5,0),(310,745,482,-90),(700,1024,857,180)):
        w=int((x1-x0)*q); im=view('idle',0,az,0,w*2,H*2,q*2/2.66,(0,0,0),1e7); 
        im=view('idle',0,az,0,w*2,H*2,q*2/2.66,((0,0) if az!=-90 else (0,0))+((592-400)*2.66,),1e7); sh=((x0+x1)/2-cx)*q*2; im=cv2.warpAffine(im,np.float32([[1,0,-sh],[0,1,0]]),(w*2,H*2),borderValue=(34,40,44)); im=cv2.resize(im,(w,H),interpolation=cv2.INTER_AREA); a0=int(x0*q); keep=(im.astype(int).sum(2)>150)[...,None]; b[:,a0:a0+w]=np.where(keep,im[:,:b.shape[1]-a0],np.maximum(b[:,a0:a0+w],im[:,:b.shape[1]-a0]*0+30))
    cv2.imwrite(S+'/look2.jpg',np.vstack([R,b,cv2.addWeighted(R,.5,b,.5,0)]))
