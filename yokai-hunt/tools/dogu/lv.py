import sys,os,numpy as np,cv2
from sculpt import raster,normals,ndi
# lv.py out.jpg az:el:cx:cy:cz:halfheight[:flags] ...
C=dict(Mask=(60,56,190),Jaw=(56,50,175),Brows=(70,170,215),Horn=(70,170,215),TeethU=(90,190,225),TeethD=(90,190,225),Eyes=(80,200,235),EarL=(50,50,50),EarR=(50,50,50),Throat=(20,20,20),Scalp=(110,140,160),Mane=(140,175,195),Shide=(240,240,240),Cloth=(90,120,60),Lining=(40,55,30),Neck=(60,80,40),Rope=(110,160,190),Bells=(70,170,215),Tail=(225,230,235),TailBase=(90,120,60))
V,F,K=[],[],[];b=0
for n in ('shishi','shishihead'):
    d=np.load(f'{os.environ["WORK"]}/mob_{n}_hi.npz',allow_pickle=True)
    for nm in d['names']:
        v,f=d['v_'+nm],d['f_'+nm]; k=str(nm); c=C.get(k,(60,60,180) if k.startswith('Paw') else (90,190,225) if k.startswith('Claw') else (170,195,210)); V.append(v);F.append(f+b);K.append(np.tile(c,(len(v),1)));b+=len(v)
V=np.vstack(V).astype(float);F=np.vstack(F).astype(np.int32);K=np.vstack(K).astype(float);N=np.zeros_like(V);N=normals(V,F)
q=[]
for a in sys.argv[2:]:
    p=a.split(':');az,el,cx,cy,cz,hh=map(float,p[:6]);W=int(p[6]) if len(p)>6 else 760;H=760
    t,e=np.radians(az),np.radians(el);R=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@np.array([[np.cos(t),-np.sin(t),0],[np.sin(t),np.cos(t),0],[0,0,1]])
    X=(V-[cx,cy,cz])@R.T;s=H/2/hh;uv=np.stack([W/2+X[:,0]*s,H/2-X[:,2]*s],1)
    A_=uv[F[:,1]]-uv[F[:,0]];B_=uv[F[:,2]]-uv[F[:,0]];fr=(A_[:,0]*B_[:,1]-A_[:,1]*B_[:,0])<0
    zb,o,f=raster(uv,X[:,1],F[fr],np.c_[N,K],W,H);m=f>=0;im=np.full((H,W,3),(70,68,64),float);n=o[m][:,:3];n/=np.linalg.norm(n,axis=1,keepdims=True)+1e-9
    n=n@R.T;l=np.clip(n@(np.array([-.45,-.65,.62])),0,1);r=np.clip(n@np.array([.7,.1,.4]),0,1);im[m]=o[m][:,3:]*(.28+.85*l+.18*r)[:,None];q.append(np.clip(im,0,255).astype(np.uint8))
cv2.imwrite(sys.argv[1],np.hstack(q))
