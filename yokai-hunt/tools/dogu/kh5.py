import os,sys; from khv import *; import kaihatsu_head as KH
S=os.environ['S']; X,F,_=KH.head(); f=KH.Face(); h=KH.Hair(); X=h.sink(X); V,G,PS,DS,HN=KH.cap(h,X); print('髪の面',len(G))
hf=F[(X[F][:,:,2].min(1)>700)&(np.abs(X[F][:,:,0]).max(1)<90)]; hf=np.r_[hf[:,[0,1,2]],hf[:,[0,2,3]]]; z6=lambda n:np.zeros((n,6)); VV=[np.c_[X,KH.soft(X),np.zeros((len(X),3))]]; FF=[hf]; o=len(X)
for p,q in KH.eyes(X,F): FF.append(np.r_[q[:,[0,1,2]],q[:,[0,2,3]]]+o); VV.append(np.c_[p,np.tile([0,-1.,0],(len(p),1)),np.zeros((len(p),3))]); o+=len(p)
VV=np.concatenate(VV); FF=np.concatenate(FF).astype(np.int32); HH=np.c_[V,PS,DS,HN]
for v,g in KH.strays(h): d=v-KH.C0; d/=np.linalg.norm(d,axis=1,keepdims=True); G=np.r_[G,g+len(HH)]; HH=np.r_[HH,np.c_[v,KH.C0+d*h.rad(d)[:,None],d,d]]
for v,g in KH.locks(X): d=v-KH.C0; d/=np.linalg.norm(d,axis=1,keepdims=True); G=np.r_[G,g+len(HH)]; HH=np.r_[HH,np.c_[v,v,d,d*0]]
def layer(W,F_,R,c,s,px):
    Y=(W[:,:3]-A(c))@R.T; uv=np.stack([px/2+Y[:,0]*s,px/2-Y[:,2]*s],1); N=normals(W[:,:3],F_.astype(np.int32)); d,at,fi=raster(uv,Y[:,1],F_.astype(np.int32),np.c_[W[:,:3],N,W[:,3:]].astype(float),px,px); on=fi>=0; a=at[on]; n=a[:,3:6]/(np.linalg.norm(a[:,3:6],axis=1,keepdims=True)+1e-9); return d,on,a,n
def render(az,c,half,px=620):
    t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); s=px/2/half; l=A([-.4,-.7,.6]);l=l/np.linalg.norm(l); im=np.full((px,px,3),200.)
    d,on,a,n=layer(VV,FF,R,c,s,px); col=f(a[:,:3],a[:,6:9]); D=a[:,:3]-KH.C0; D/=np.linalg.norm(D,axis=1,keepdims=True); k=np.clip(h.alpha(a[:,:3],D),0,1)*(np.linalg.norm(a[:,:3]-KH.C0,axis=1)>0)*((np.abs(a[:,0])<40)|(a[:,2]>835))*(a[:,2]>778); k=np.maximum(k,KH.under(h,a[:,:3])); col=col*(1-k[:,None])+h.color(a[:,:3],D)*k[:,None]; im[on]=(.88+.17*np.clip((n@R.T)@l,0,1))[:,None]*col
    d2,o2,a,n=layer(HH,G.astype(np.int32),R,c,s,px); fr=((n@R.T)[:,1]<.05); fr2=(~fr)&(a[:,1]<-50); fr=fr|fr2; n=np.where(fr2[:,None],-n*.0,n); hn=a[:,12:15]; al=np.clip((h.alpha(a[:,6:9],a[:,9:12]/np.linalg.norm(a[:,9:12],axis=1,keepdims=True),hn)-.3)/.4,0,1)*fr; al=al*KH.ss(a[:,2],762,770); al=np.where(np.abs(hn).sum(1)<.1,fr*1.,al); dd=np.full((px,px),1e9); dd[on]=d[on]; v=d2[o2]<=dd[o2]+.2; al=(al*v)[:,None]; c2=h.color(a[:,6:9],a[:,9:12]/np.linalg.norm(a[:,9:12],axis=1,keepdims=True),hn)*(.86+.2*np.clip((n@R.T)@l,0,1))[:,None]; c2[fr2]=c2[fr2]*.55; im[o2]=im[o2]*(1-al)+c2*al; return np.clip(im,0,255).astype(np.uint8)
if __name__=='__main__': cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([render(a,(0,-35,820),80) for a in q]) for q in ((0,35),(90,180))]))
