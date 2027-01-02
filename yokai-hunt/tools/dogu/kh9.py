# 斜めの形：上=素の頭 中=今の形（粘土） 下=今の絵つき。35°, 50°, -35°
import kh5; from kh5 import *; import body_base as B
def clay(X,az,c=(0,-35,806),half=72,px=520):
    T=KH.tris(X); t=np.radians(az); R=A([[np.cos(t),np.sin(t),0],[-np.sin(t),np.cos(t),0],[0,0,1]]); s=px/2/half; l=A([-.55,-.6,.6]);l=l/np.linalg.norm(l); im=np.full((px,px,3),200.); Y=(X-A(c))@R.T; uv=np.stack([px/2+Y[:,0]*s,px/2-Y[:,2]*s],1); N=normals(X,T.astype(np.int32)); d,at,fi=raster(uv,Y[:,1],T.astype(np.int32),N.astype(float),px,px); on=fi>=0; n=at[on]; n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9; im[on]=(60+150*np.clip((n@R.T)@l,0,1))[:,None]; return im.astype(np.uint8)
P=B.load()[0]; W=KH.warp0(P) if hasattr(KH,'warp0') else None
rows=[np.hstack([clay(q,a) for a in (35,55,-35)]) for q in ([P] + ([W] if W is not None else []) + [X])]
rows.append(np.hstack([render(a,(0,-35,806),72,520) for a in (35,55,-35)]))
cv2.imwrite(S+'/look3.jpg',np.vstack(rows))
