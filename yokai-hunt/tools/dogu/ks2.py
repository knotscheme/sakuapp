# 焼き込んだ実物。面の裏は描かない（ゲームと同じ）。view(az,c,half,px)
import os,sys,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=['tools']; from sculpt import raster; import kaihatsu_shape as KM; from scipy.ndimage import map_coordinates as mc
A=np.array; k=dict(np.load(S+'/kaihatsu_parts.npz')); V,F,uv,N=k['V'],k['F'],k['uv'],k['N']; tx=k['tex'][k['fpart']]; nm=k['names'][k['part']]
TX={t:cv2.imread(f'art/tex/kaihatsu_{t}_color.'+('png' if t=='hair' else 'jpg'),-1).astype(np.float32) for t in('body','extra','hair')}; NM={t:cv2.imread(f'art/tex/kaihatsu_{t}_normal.png')[...,::-1].astype(np.float32)/127.5-1 for t in TX}
SV=V.copy(); m=np.char.startswith(nm,'sleeve'); SV[m]=k['src'][m]; m=nm=='hand'; SV[m]=KM.arm(V[m])
def view(az,c,half,px,sheet=True,bg=200.):
    P=SV if sheet else V; t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); s=px[1]/2/half; Y=(P-A(c))@R.T; q=np.stack([px[0]/2+Y[:,0]*s,px[1]/2-Y[:,2]*s],1); fn=np.cross(Y[F[:,1]]-Y[F[:,0]],Y[F[:,2]]-Y[F[:,0]]); vis=fn[:,1]<0; im=np.full((px[1],px[0],3),float(bg)); z=np.full((px[1],px[0]),1e9)
    e1,e2=V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]
    hf=F[vis&(tx=='hair')]; H=TX['hair']; w=A([[1/3]*3,[.8,.1,.1],[.1,.8,.1],[.1,.1,.8]]); al_=np.stack([mc(H[...,3],[(uv[hf]*k[:,None]).sum(1)[:,1]*H.shape[0]-.5,(uv[hf]*k[:,None]).sum(1)[:,0]*H.shape[1]-.5],order=1,mode='nearest') for k in w],1)/255; full=al_.min(1)>.6; some=al_.max(1)>.05
    for ts in (('body','extra')+(('pc',) if 'pc' in TX else ()),('hair1','hair2')):
        for t0 in ts:
            tt=t0[:4] if t0[:4]=='hair' else t0; f=F[vis&(tx==tt)] if tt!='hair' else hf[full if t0=='hair1' else some]; d,at,fi=raster(q,Y[:,1],f.astype(np.int32),np.c_[uv,N].astype(float),px[0],px[1]); on=(fi>=0)&(d<z+.0); a=at[on]; T=TX[tt]; u=[np.clip(a[:,1],0,1)*T.shape[0]-.5,np.clip(a[:,0],0,1)*T.shape[1]-.5]; col=np.stack([mc(T[...,i],u,order=1,mode='nearest') for i in range(T.shape[2])],1); n=a[:,2:]; n=n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
            b=np.stack([mc(NM[tt][...,i],u,order=1,mode='nearest') for i in range(2)],1); tg=np.cross(A([0,0,1.]),n); tg/=np.linalg.norm(tg,axis=1,keepdims=True)+1e-6; n=n+tg*b[:,:1]+np.cross(n,tg)*b[:,1:]; n=(n/np.linalg.norm(n,axis=1,keepdims=True))@R.T; l=A([-.45,-.65,.6]); l/=np.linalg.norm(l); sh=.80+.42*np.clip(n@l,-.3,1); al=np.clip(col[:,3:4]/255,0,1) if T.shape[2]>3 else np.ones((len(col),1)); im[on]=im[on]*(1-al)+al*col[:,:3]*sh[:,None]
            if tt!='hair': z[on]=d[on]
    return np.clip(im,0,255).astype(np.uint8)
def ref(cx,half,px,zc=470): SH=cv2.imread('art/raw/kaihatsu_sheet.jpg'); s=px[1]/2/half*KM.K; M=A([[s,0,px[0]/2-cx*s],[0,s,px[1]/2-(KM.GY-zc/KM.K)*s]]); return cv2.warpAffine(SH,M,px,flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
if __name__=='__main__':
    if len(sys.argv)<2:
      p=(480,700); C=(0,0,470); cv2.imwrite(S+'/look6.jpg',np.vstack([np.hstack([ref(x,490,p) for x in(KM.CX,KM.SX,KM.BX)]+[view(35,C,490,p)]),np.hstack([view(a,C,490,p) for a in(0,90,180,-35)])]))
    p=(640,640); C=(0,0,800); cv2.imwrite(S+'/look7.jpg',np.vstack([np.hstack([view(a,C,92,p,False) for a in q]) for q in((0,35,-35),(90,70,-90))]))
