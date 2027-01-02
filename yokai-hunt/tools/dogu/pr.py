import os,sys; S=os.environ['S']; sys.path[:0]=[S,'tools']; import fcn; from fcn import *; from collections import Counter
V,F=k['V'].astype(float),k['F'].astype(np.int32); r=np.radians(-67); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); q=(V-[0,0,815])@R.T; W,H=860,1000
xy=np.c_[W/2+q[:,0]*5,H/2-q[:,2]*5].astype(float); _,_,fid=raster(xy,q[:,1].astype(float),F,np.zeros((len(V),1)),W,H)
n=k['names']; fp=k['fpart']; c=Counter(n[fp[fid[870:990,110:240].ravel()]].tolist()); print(c)
nm=[x for x,_ in c.most_common(8)]; pal=np.random.default_rng(3).integers(40,255,(len(n)+1,3)); im=pal[np.where(fid>=0,fp[fid],-1)][840:1000,80:260].astype(np.uint8); cv2.imwrite(S+'/pr.jpg',cv2.resize(im,None,fx=5,fy=5,interpolation=0)); print({x:pal[list(n).index(x)].tolist() for x in nm})
