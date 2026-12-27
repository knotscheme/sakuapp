# 身支度の姿絵（着せ替え×刀）: kit.py <刀>... → art/rbx/ui/hero_<刀>_kyubi.png
import os,sys; S=os.environ['S']; BL=sys.argv[1:]; sys.argv=['kv']; sys.path[:0]=[S,'tools']; import kv; from kv import *; from rbx_glb import parts; import kc
OFF=0.066
SK=os.environ.get('SKIN','kyubi')
if SK=='hero':      # 普段着
    k=np.load(S+'/nanashi_parts.npz'); rw=np.load(S+'/nanashi_rig.npz'); print({q:rw[q].shape for q in rw.files},{q:k[q].shape for q in k.files}); atl=np.hstack([cv2.resize(cv2.imread(f'art/rbx/hero_{t}color.jpg'),(2048,2048)) for t in('','extra_')]); off=np.array([0 if k['tex'][q]=='body' else 2048 for q in k['part']]); kuv=np.c_[k['uv'][:,0]*2048+off,k['uv'][:,1]*2048]
    V0=k['V'].astype(float); F0=k['F'].astype(np.int32); RW=rw['W']; NM=[str(n) for n in rw['names']]; _,iv=np.unique(np.round(V0,1),axis=0,return_inverse=True); iv=iv.ravel(); kv.V0,kv.F0,kv.RW,kv.NM,kv.TB,kv.iv=V0,F0,RW,NM,{},iv
V0_,w0,s0,D,P=pose('guard',0)
if SK=='hero': V0_=kv.skin(D,P)
K=905/1.70
def fr(pts,ref): # 元の刀の頂点の並びから、回転と位置を求める
    a=np.c_[ref,np.ones(len(ref))]; M=np.linalg.lstsq(a,pts,rcond=None)[0]; return M
Mw,Ms=fr(w0,mv.wv),fr(s0,mv.sv)
nr=nrm(V0_,F0)
def vn(V,F):
    _,i=np.unique(V.round(2),axis=0,return_inverse=True); i=i.ravel(); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros((i.max()+1,3)); [np.add.at(N,i[F[:,j]],n) for j in range(3)]; N=N[i]; return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-9)
src=open(S+'/fc.py').read(); d2="def draw"+src.split("def draw")[1].split("if __name__")[0]; a="o=np.zeros((H,W,3))+(70,66,60); o[fid>=0]=c[fid>=0]; return np.clip(o,0,255).astype(np.uint8)"; assert a in d2
G=dict(vars(kc)); exec(d2.replace(a,"return np.dstack([c,(fid>=0)*255.])").replace("L=np.array([-.45,-.75,.55])","L=np.array([-.62,-.55,.50])").replace(".45+.6*",".30+.86*"),G)
for b in BL:
    if b=='mumei': pr=[(n,v,u,f) for n,v,u,f in parts('art/rbx/hero.glb') if n in('M_Weapon','M_Saya')]; pr=[('Sheath' if n=='M_Saya' else 'Blade',v,u,f) for n,v,u,f in pr]; tx='hero_weapon'
    else: pr=parts(f'art/rbx/sw_{b}.glb'); tx='sw_'+b
    t=[cv2.resize(cv2.imread(f'art/rbx/{tx}_{k}.png'),(2048,2048)).astype(np.float32) for k in('color','metal')]; t[0]=t[0]*(1-t[1]/255)+np.clip(t[0]*1.45+34,0,255)*t[1]/255
    A2=np.hstack([atl,np.clip(t[0],0,255).astype(np.uint8)]); ox=atl.shape[1]; Vs,Fs,Us,Ns=[V0_],[F0],[kuv],[nr]; o=len(V0_)
    for n,v,u,f in pr:
        v=np.asarray(v,float)[:,[0,2,1]]*[1,1,-1]*K; sh=n.startswith('Sheath')
        if b!='mumei' and not sh: v=v+[0,OFF*K,0]
        X=np.c_[v,np.ones(len(v))]@(Ms if sh else Mw); Vs.append(X); Fs.append(f.astype(np.int32)+o); Us.append(np.c_[np.clip(u[:,0],0,1)*2047+ox,np.clip(u[:,1],0,1)*2047]); Ns.append(vn(X,f)); o+=len(v)
    V,F,U,N=map(np.concatenate,(Vs,Fs,Us,Ns)); F=F.astype(np.int32); q=2; W,H=640*q,720*q
    im=G['draw'](V-[P['Hips'][0],P['Hips'][1],0],F,N,U,A2,-34,478,.71*q,W,H,8); al=im[...,3:]/255; c=cv2.resize(im[...,:3]*al,(640,720),interpolation=cv2.INTER_AREA); al=cv2.resize(al[...,0],(640,720),interpolation=cv2.INTER_AREA); c=c/np.maximum(al,1e-3)[...,None]; c[al<.02]=(20,24,34)
    cv2.imwrite(f'art/rbx/ui/hero_{b}{'' if SK=='hero' else '_'+SK}.png',np.dstack([np.clip(c*1.1,0,255),al*255]).astype(np.uint8)); print(b,np.array(np.nonzero(al>.1)).min(1),np.array(np.nonzero(al>.1)).max(1))
