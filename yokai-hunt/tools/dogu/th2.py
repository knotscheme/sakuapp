import sys,os; S=os.environ['S']; sys.path[:0]=[S,'tools']; import numpy as np,cv2, nanashi_shape as N; from sculpt import raster,normals; from scipy import ndimage as ndi
V,F,g=N.hakama(); parts=[(N.BV,N.BF,0),(V,F,1),(V*[-1,1,1],F[:,::-1],1)]
fr=cv2.imread('art/raw/hero_front.jpg').astype(float); sb=cv2.imread('art/raw/hero_sideback.jpg').astype(float)
VV=np.concatenate([p[0] for p in parts]); o=np.cumsum([0]+[len(p[0]) for p in parts]); FF=np.concatenate([p[1]+k for p,k in zip(parts,o)]).astype(np.int32); NN=np.concatenate([normals(p[0].astype(float),p[1].astype(np.int32)) for p in parts]); own=np.concatenate([np.full(len(p[0]),p[2]) for p in parts])
smp=lambda im,x,y: np.stack([ndi.map_coordinates(im[...,i],[y,x],order=1,mode='nearest') for i in range(3)],-1)
def draw(az,W=480,H=640,cz=330,sc=1.35):
    a=np.radians(az); R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); q=(VV-[0,0,cz])@R.T; _,at,fid=raster(np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float),q[:,1].astype(float),FF,np.c_[NN,VV,own].astype(float),W,H)
    n=at[...,:3]; n=n/(np.linalg.norm(n,axis=2,keepdims=True)+1e-9); p=at[...,3:6]; w=np.stack([np.clip(-n[...,1]-.1,0,1)**2,np.clip(np.abs(n[...,0])-.35,0,1)**2*1.3,np.clip(n[...,1]-.1,0,1)**2],-1)+1e-6; c=smp(fr,p[...,0]+384,975-p[...,2])*w[...,:1]+smp(sb,p[...,1]/1.332+308,737-p[...,2]/1.332)*w[...,1:2]+smp(sb,512+207-p[...,0]/1.338,727-p[...,2]/1.338)*w[...,2:]; c/=w.sum(-1,keepdims=True); hak=at[...,6:7]>.5
    c=np.where(hak,c*1.25,np.array([150,176,208.])); m=n@R.T; L=(.45+.62*np.clip(m@np.array([-.45,-.6,.66]),0,1)+.15*np.clip(m@np.array([.85,-.2,.3]),0,1))[...,None]; i=c*L; i[fid<0]=(200,206,206); return np.clip(i,0,255).astype(np.uint8)
cr=lambda im,cx,cy,k: cv2.resize(im[int(cy-237/k):int(cy+237/k),int(cx-178/k):int(cx+178/k)].astype(np.uint8),(480,640),interpolation=cv2.INTER_CUBIC)
cv2.imwrite(S+'/cmp.jpg',np.vstack([np.hstack([cr(fr,384,645,1.),cr(sb,308,737-330/1.332,1.332),cr(sb,512+207,727-330/1.338,1.338)]),np.hstack([draw(0),draw(-67),draw(180)])])); cv2.imwrite(S+'/cmp90.jpg',np.hstack([draw(-90),draw(-30)]))
