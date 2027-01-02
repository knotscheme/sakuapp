# 獅子頭だけの見比べ → mk.jpg（上: 設定画, 下: 作った形）
import os,sys,numpy as np,cv2,time; S=os.environ['S']; sys.path[:0]=[S,'tools']; import shogatsu_mask as M; from sculpt import raster,normals
t=time.time(); P=M.build(); C=dict(kin2=(70,125,160),ha=(105,160,185),me=(84,150,180),kuro=(10,10,11),shita=(46,40,100),nawa=(72,116,146),himo=(84,112,130),fusa=(90,118,135),kuchi=(16,14,40)); V=[];N=[];F=[];Q=[];o=0
for n,v,f,u,m,d in P: nn=normals(v,f.astype(np.int32)); PK=dict(aka=('aka',''),mimi=('mimi',''),tsuno=('kin','n'),me=('kin','f')); c=M.gild(v,nn) if m=='kin' else M.paint(v,nn,*PK[m]) if m in PK else np.tile(np.array(C[m],float),(len(v),1)); V.append(v);N.append(nn);F.append(f+o);Q.append(c);o+=len(v)
V,N,Q=map(np.concatenate,(V,N,Q)); F=np.concatenate(F).astype(np.int32); print(len(F),round(time.time()-t,1))
def view(az,sc=2.6,W=780,H=880,cu=0):
    a=np.radians(az); r=np.array([np.cos(a),np.sin(a),0]); d=np.array([-np.sin(a),np.cos(a),0]); G=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); f=F[G@d<0]; k=1; xy=np.c_[W/2+(V@r-cu)*sc,H/2-(V[:,2]-160)*sc]; _,at,fid=raster(xy.astype(float),(V@d).astype(float),f,np.c_[N,Q].astype(float),W,H); on=fid>=0; im=np.full((H,W,3),(135,130,128),float); n=at[...,:3][on]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; L=r*-.45-d*.65+np.array([0,0,.62]); L/=np.linalg.norm(L); im[on]=at[...,3:][on]*(.62+.62*np.clip(n@L,0,1))[:,None]
    g=np.full((H,W,3),(135,130,128),float); g[on]=(np.array([150,150,152.])*(.25+.85*np.clip(n@L,0,1))[:,None]); return np.clip(im,0,255).astype(np.uint8),np.clip(g,0,255).astype(np.uint8)
p=cv2.imread('art/raw/shogatsu_parts.jpg'); cr=lambda cx: cv2.warpAffine(p,np.float32([[2.6,0,390-cx*2.6],[0,2.6,440-206*2.6]]),(780,880),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
a,g=view(0); b,h=view(47,cu=36); c,_=view(-47,cu=-36); d,e=view(110,cu=20)
cv2.imwrite(S+'/mk.jpg',np.vstack([np.hstack([cr(196),a,g]),np.hstack([cr(513),b,h])])); cv2.imwrite(S+'/mk2.jpg',np.hstack([c,d,e]))
