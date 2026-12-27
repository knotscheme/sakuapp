# 着物の全身：設定画と並べる（正面・横・後ろ・斜め）。腕も含め、袖は設定画の姿で
import os,sys; import kh5; from kh5 import *; import kaihatsu_shape as KM; from scipy.ndimage import map_coordinates as mc
SH=cv2.imread(KH.ROOT+'/art/raw/kaihatsu_sheet.jpg').astype(np.float32); K=KM.K
COL=dict(kon=(78,56,44),uchi=(38,30,27),inner=(46,34,28),hem=(60,44,36),obi=(48,46,50),tabi=(60,44,38),hanao=(44,34,30),ki=(120,170,205))
def samp(u,v): return np.stack([mc(SH[...,i],[v,u],order=1,mode='nearest') for i in range(3)],1)
def body(P,pose,az,c,half,px):
    V=np.concatenate([p['src'] if pose else p['V'] for p in P]); R_=np.concatenate([p['V'] for p in P]); SR=np.concatenate([p['src'] for p in P]); o=np.cumsum([0]+[len(p['V']) for p in P]); FA=np.concatenate([p['F']+a for p,a in zip(P,o)]).astype(np.int32); own=np.concatenate([np.full(len(p['F']),i) for i,p in enumerate(P)])
    _,iv=np.unique(np.round(V,2),axis=0,return_inverse=True); N0=normals(V,FA); 
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); s=px[1]/2/half; Y=(V-A(c))@R.T; uv=np.stack([px[0]/2+Y[:,0]*s,px[1]/2-Y[:,2]*s],1); d,at,fi=raster(uv,Y[:,1],FA,np.c_[SR,N0].astype(float),px[0],px[1]); on=fi>=0; a=at[on]; n=a[:,3:]/(np.linalg.norm(a[:,3:],axis=1,keepdims=True)+1e-9); back=(n@R.T)[:,1]>.1; q=own[fi[on]]; col=np.zeros((len(a),3))
    for i in np.unique(q): m=q==i; col[m]=A(COL[P[i]['mat']],float)
    l=A([-.45,-.65,.6]); l/=np.linalg.norm(l); return d,on,np.clip(col*(.75+.75*np.clip((n@R.T)@l,-.3,1))[:,None],0,255)*np.where(back,.0,1)[:,None]+back[:,None]*A([0,0,255.])
def full(P,pose,az,c=(0,0,470),half=500,px=(620,900)):
    global VV,FF
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); s=px[1]/2/half; im=np.full((px[1],px[0],3),200.); z=np.full((px[1],px[0]),1e9); Bf=F[~((np.abs(X[F][:,:,0]).max(1)>78)&(X[F][:,:,2].min(1)>495))]; Bf=Bf[((X[Bf][:,:,2].min(1)>680)&(np.abs(X[Bf][:,:,0]).max(1)<np.where(X[Bf][:,:,2].min(1)>775,99,40)))|((np.abs(X[Bf][:,:,0]).min(1)>100)&(X[Bf][:,:,2].min(1)>300))]; T=np.r_[Bf[:,[0,1,2]],Bf[:,[0,2,3]]].astype(np.int32)
    def lay(W,G,at):
        W=KM.nod(W); m=(W[:,2]<620); W[m]=KM.arm(W[m]) if pose else W[m]
        Y=(W-A(c))@R.T; uv=np.stack([px[0]/2+Y[:,0]*s,px[1]/2-Y[:,2]*s],1); return raster(uv,Y[:,1],G.astype(np.int32),at.astype(float),px[0],px[1])
    so=KH.soft(X); d,at,fi=lay(X,T,np.c_[X,so]); on=fi>=0; im[on]=f(at[on][:,:3],at[on][:,3:]); z[on]=d[on]
    if az<150:
        for p,q in KH.eyes(X,F): d,at,fi=lay(p,np.r_[q[:,[0,1,2]],q[:,[0,2,3]]],p); on=(fi>=0)&(d<z); im[on]=f(at[on],np.tile([0,-1.,0],(on.sum(),1))); z[on]=d[on]
    W=HH; d,at,fi=lay(W[:,:3],G,W); on=(fi>=0)&(d<z); a=at[on]; al=h.alpha(a[:,:3],a[:,6:9]/np.linalg.norm(a[:,6:9],axis=1,keepdims=True),a[:,9:12]); al=np.where(np.abs(a[:,9:12]).sum(1)<.1,1,al)*KH.ss(a[:,2],758,768); al=np.clip((al-.3)/.4,0,1)[:,None]; im[on]=im[on]*(1-al)+al*h.color(a[:,3:6],a[:,6:9]/np.linalg.norm(a[:,6:9],axis=1,keepdims=True),a[:,9:12])
    d,on,col=body(P,pose,az,c,half,px); k=on.copy(); k[on]=d[on]<z[on]; im[k]=col[k[on]]; return np.clip(im,0,255).astype(np.uint8)
def ref(cx,half=500,px=(620,900)): s=px[1]/2/half*KM.K; M=A([[s,0,px[0]/2-cx*s],[0,s,px[1]/2-(KM.GY-470/KM.K)*s]]); return cv2.warpAffine(SH.astype(np.uint8),M,px,flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
if __name__=='__main__':
    P=KM.everything(); P1=P; rows=[np.hstack([ref(KM.CX),ref(KM.SX),ref(KM.BX),full(P,0,35)]),np.hstack([full(P1,1,0),full(P1,1,90),full(P1,1,180),full(P,0,0)])]; cv2.imwrite(S+'/look5.jpg',cv2.resize(np.vstack(rows),None,fx=.8,fy=.8,interpolation=cv2.INTER_AREA))
