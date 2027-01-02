# 絵を貼った形を、設定画と並べて見る: mv2.py 出力 角度,.. [head]
import sys,os; sys.path.insert(0,'tools'); import numpy as np,cv2; from sculpt import raster; from scipy import ndimage as ndi
S=os.environ['S']; d=np.load(S+'/musume_x.npz'); ps=[(m,d[f'{i}_V'],d[f'{i}_F'],d[f'{i}_UV']) for i,m in enumerate(d['meta'])]
TX={k:cv2.imread('art/tex/musume_'+f,-1).astype(np.float32) for k,f in (('body','color.jpg'),('suso','suso_color.jpg'),('extra','extra_color.jpg'),('hair','hair_color.png'))}
def view(deg,W,H,sc,cx,z0,bg=(222,230,232),lit=.35):
    a=np.radians(deg); R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); im=np.full((H,W,3),bg,np.float32); zb=np.full((H,W),1e9)
    for m,V0,F,U in sorted(ps,key=lambda q:q[0][1]=='hair'):
        V=V0@R.T; n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); vn=np.zeros_like(V); [np.add.at(vn,F[:,i],n) for i in range(3)]; vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-9; F=F[n[:,1]<0]
        if not len(F): continue
        uv=np.stack([W/2+(V[:,0]-cx)*sc,H-(V[:,2]-z0)*sc],1); t=TX[m[1]]; T=t.shape[0]
        for _ in range(3 if m[1]=='hair' else 1):
            z,o,f=raster(uv.astype(np.float32),V[:,1].astype(np.float32),F.astype(np.int32),np.c_[vn,U].astype(np.float32),W,H); k=(f>=0)&(z<zb); y,x=np.nonzero(k); q=o[k]; c=np.stack([ndi.map_coordinates(t[...,i],[(1-q[:,4])*T-.5,q[:,3]*T-.5],order=1,mode='nearest') for i in range(t.shape[2])],1); l=1-lit+lit*1.5*np.clip(q[:,0]*-.3-q[:,1]*.75+q[:,2]*.4,0,1); A_=(c[:,3:]>128)*1. if t.shape[2]==4 else 1.
            im[y,x]=im[y,x]*(1-A_)+c[:,:3]*l[:,None]*A_; ok=(A_[:,0]>0) if t.shape[2]==4 else np.ones(len(y),bool); zb[y[ok],x[ok]]=z[k][ok]; break
    return im.clip(0,255).astype(np.uint8)
if __name__=='__main__':
    out,degs=sys.argv[1],[-float(q) for q in sys.argv[2].split(',')]; head='head' in sys.argv; sh=cv2.imread('art/raw/musume_naname.jpg' if head else 'art/raw/musume_sheet.jpg'); r=[]
    for g in degs:
        if head:
            c={0:190,36:519,90:826,180:1162}.get(int(abs(g))); a=np.radians(g); cy=(826-694)*.67-85; cx=-np.sin(a)*cy; v=view(g,540,700,2/.67,cx,1027.5-(505-172)*.67+0); r.append(np.vstack([cv2.resize(sh[155:505,c-135:c+135],(540,700)),v]) if c else v)
        else:
            c={0:260,90:690,180:1081}.get(int(abs(g))); v=view(g,560,1050,1.0,(690-676)*1.5*np.sin(np.radians(g))*-1 if 0 else (21. if abs(g)==90 else 0),-12); r.append(np.hstack([cv2.resize(sh[35:735,c-187:c+187],(560,1050)),v]) if c else v)
    cv2.imwrite(out,np.hstack(r))
