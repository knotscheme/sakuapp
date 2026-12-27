import sys,os; sys.path.insert(0,'tools'); import numpy as np,cv2,musume_shape as M
from sculpt import raster
S=os.environ['S']; P=M.everything(); COL=dict(skin=(170,200,235),hair=(50,50,55),cloth=(150,70,90),lining=(120,90,170),obi=(190,205,235),obiage=(170,150,235),himo=(150,80,120),uchi=(235,235,235),eri=(170,60,110),bow=(190,205,235),zori=(80,40,60),tabi=(240,240,240),hanao=(140,60,100),hand=(170,200,235))
def view(deg,W,H,sc,cx,z0,only=None):
    a=np.radians(deg); R=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); im=np.full((H,W,3),(58,58,54),np.float32); zb=np.full((H,W),1e9)
    for p in P:
        if 'V' not in p or (only and not p['name'].startswith(only)): continue
        V=p['V']@R.T; F=p['F']; n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); vis=n[:,1]<0
        vn=np.zeros_like(V); [np.add.at(vn,F[:,i],n) for i in range(3)]; vn/=np.linalg.norm(vn,axis=1,keepdims=True)+1e-9
        F=F[vis]; uv=np.stack([W/2+(V[:,0]-cx)*sc,H-(V[:,2]-z0)*sc],1); at=np.c_[vn,V[:,1]].astype(np.float32)
        z,o,f=raster(uv.astype(np.float32),V[:,1].astype(np.float32),F.astype(np.int32),at,W,H); m=(f>=0)&(z<zb); zb[m]=z[m]; l=np.clip(o[...,0]*-.4-o[...,1]*.7+o[...,2]*.45,0,1)*.75+.3; im[m]=(np.array(COL.get(p['mat'],(90,90,200)))*l[...,None])[m]
    return im.clip(0,255).astype(np.uint8)
if __name__=='__main__':
    print({p['name']:len(p['F']) for p in P if 'F' in p}, sum(len(p['F']) for p in P if 'F' in p))
    cv2.imwrite(S+'/look.jpg',np.hstack([view(d,480,700,.66,0,-10) for d in (0,36,90,180)]))
    cv2.imwrite(S+'/look2.jpg',np.hstack([view(d,480,520,2.1,c,790) for d,c in ((0,0),(36,-0),(90,0),(180,0))]))
