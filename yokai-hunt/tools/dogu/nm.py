# 凹凸と艶を入れた見本: nm.py [out] [parts] [src] → 正面・斜め・後ろの上下。kit_shot からも使う
import os,sys,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=[S,'tools']; from sculpt import raster
def atl(src): return [np.hstack([cv2.resize(cv2.imread(f'art/tex/{src}_{t}_{q}'),(2048,2048),interpolation=cv2.INTER_AREA) for t in('body','extra')]) for q in('color.jpg','normal.png','rough.png')]
def shade(V,F,N,uv,T,az,cz,sc,W,H,el=0,bg=(135,130,128)):
    a,e=np.radians(az),np.radians(el); r=np.array([np.cos(a),np.sin(a),0]); f=np.array([-np.sin(a),np.cos(a),0]); vd=f*np.cos(e)-np.array([0,0,1])*np.sin(e); up=np.cross(r,vd); q=V@r; z=V-[0,0,cz]; y=z@up; d=z@vd
    gn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F[gn@vd<0].astype(np.int32)
    e1,e2=V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]; u1,u2=uv[F[:,1]]-uv[F[:,0]],uv[F[:,2]]-uv[F[:,0]]; D=u1[:,0]*u2[:,1]-u1[:,1]*u2[:,0]; D=np.where(np.abs(D)<1e-6,1e-6,D)[:,None]; TX=(e1*u2[:,1:]-e2*u1[:,1:])/D; TY=(e2*u1[:,:1]-e1*u2[:,:1])/D
    _,at,fid=raster(np.c_[W/2+q*sc,H/2-y*sc].astype(float),d.astype(float),F,np.c_[N,uv].astype(float),W,H); on=fid>=0; im=np.full((H,W,3),bg,float); n=at[...,:3][on]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    sm=lambda t:cv2.remap(t,at[...,3].astype(np.float32),at[...,4].astype(np.float32),cv2.INTER_LINEAR)[on].astype(float); c,nm,ro=(sm(t) for t in T); nm=nm[:,::-1]/127.5-1; ro=np.clip(ro[:,0]/255,.2,1); fi=fid[on]; nl=lambda x:x/(np.linalg.norm(x,axis=1,keepdims=True)+1e-9); tx=nl(TX[fi]-n*(TX[fi]*n).sum(1)[:,None]); ty=nl(TY[fi]-n*(TY[fi]*n).sum(1)[:,None]); n=nl(n*np.maximum(nm[:,2:],.2)+tx*nm[:,:1]-ty*nm[:,1:2])
    o=np.zeros((on.sum(),3)); lin=(c/255)**2.2
    for L,I in ((r*-.55-vd*.55+up*.65,2.1),(r*.85+vd*.35+up*.3,.75)):
        L=L/np.linalg.norm(L); h=L-vd; h/=np.linalg.norm(h); nd=np.clip(n@L,0,1); al=ro**2; nh=np.clip(n@h,0,1); G=al**2/(np.pi*((nh**2*(al**2-1)+1)**2)); o+=I*nd[:,None]*(lin+(.035*np.minimum(G,6))[:,None])
    o+=lin*(.42+.25*(n@up))[:,None]; im[on]=np.clip(o,0,1)**(1/2.2)*255; return im,on
if __name__=='__main__':
    src='shogatsu'; k=np.load(f'{S}/{src}_parts.npz'); T=atl(src); off=np.array([0 if k['tex'][p]=='body' else 2048 for p in k['part']]); uv=np.c_[k['uv'][:,0]*2048+off,k['uv'][:,1]*2048]
    def v(az,cz,sc,W,H,cx=0): a=np.radians(az); return cv2.resize(shade(k['V']-[cx*np.cos(a),cx*np.sin(a),0],k['F'],k['N'],uv,T,az,cz,sc*2,W*2,H*2)[0].astype(np.uint8),(W,H),interpolation=cv2.INTER_AREA)
    KK=1.2966; im=cv2.imread('art/raw/shogatsu_sheet.jpg')
    def cr(px,cz,sc,W,H,cx=0): q=KK*sc; y=733-cz/KK; return cv2.warpAffine(im,np.float32([[q,0,W/2-(px+cx/KK)*q],[0,q,H/2-y*q]]),(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
    cv2.imwrite(S+'/nm1.jpg',np.vstack([np.hstack([cr(259,610,2.1,800,700),v(0,610,2.1,800,700)]),np.hstack([cr(259,300,2.1,800,700),v(0,300,2.1,800,700)])]))
    cv2.imwrite(S+'/nm2.jpg',np.hstack([v(40,440,1.05,520,1000),v(-40,440,1.05,520,1000),v(180,440,1.05,520,1000)]))
