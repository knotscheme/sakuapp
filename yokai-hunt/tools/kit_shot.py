# 身支度の姿絵（着せ替え×刀）: SKIN=hero|kyubi|shogatsu python tools/kit_shot.py <刀>... → art/rbx/ui/hero_<刀>[_<着せ替え>].png
import os,sys; S=os.environ['S']; BL=sys.argv[1:]; SK=os.environ.get('SKIN','shogatsu'); SRC='nanashi' if SK=='hero' else SK; sys.path[:0]=[S,'tools']; sys.argv=['x']
src=open(S+'/kvs.py').read().split("if __name__=='__main__'")[0]; a="exec(open(S+'/sc2.py').read().split('W,H=560,960')[0].replace('w=sys.argv','w_=sys.argv'))"; assert a in src
base=open(S+'/sc2.py').read().split('W,H=560,960')[0].replace('w=sys.argv','w_=sys.argv').replace('shogatsu_parts',SRC+'_parts').replace('tex/shogatsu_','tex/'+SRC+'_')
src=src.replace(a,'exec(base)').replace('shogatsu_rig',SRC+'_rig').replace("DG.CAPS['shogatsu']",f"DG.CAPS.get('{SRC}',DG.CAP)")
if SK=='hero': src=src.replace('TB=KR.table(rw)','TB={}').replace("rw['V']","k['V']")
exec(src); from rbx_glb import parts
OFF=0.066; K=905/1.70
V0_,w0,s0,D,P=pose('guard',0); nr=nrm(V0_,F0)
def fr(pts,ref): return np.linalg.lstsq(np.c_[ref,np.ones(len(ref))],pts,rcond=None)[0]      # 元の刀の頂点の並びから、回転と位置を求める
Mw,Ms=fr(w0,mv.wv),fr(s0,mv.sv)
def vn(V,F):
    _,i=np.unique(V.round(2),axis=0,return_inverse=True); i=i.ravel(); n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros((i.max()+1,3)); [np.add.at(N,i[F[:,j]],n) for j in range(3)]; N=N[i]; return N/(np.linalg.norm(N,axis=1,keepdims=True)+1e-9)
import nm as NMS
BT=NMS.atl(SRC)
for b in BL:
    if b=='mumei': pr=[('Sheath' if n=='M_Saya' else 'Blade',v,u,f) for n,v,u,f in parts('art/rbx/hero.glb') if n in('M_Weapon','M_Saya')]; tx='hero_weapon'
    else: pr=parts(f'art/rbx/sw_{b}.glb'); tx='sw_'+b
    t=[cv2.resize(cv2.imread(f'art/rbx/{tx}_{q}.png'),(2048,2048)).astype(np.float32) for q in('color','metal')]; t[0]=t[0]*(1-t[1]/255)+np.clip(t[0]*1.45+34,0,255)*t[1]/255
    nr2=[cv2.imread(f'art/rbx/{tx}_{q}.png') for q in('normal','rough')]; T2=[np.hstack([BT[0],np.clip(t[0],0,255).astype(np.uint8)])]+[np.hstack([x,cv2.resize(y,(2048,2048)) if y is not None else np.full((2048,2048,3),d,np.uint8)]) for x,y,d in zip(BT[1:],nr2,((255,128,128),130))]; ox=atl.shape[1]; Vs,Fs,Us,Ns=[V0_],[F0],[kuv],[nr]; o=len(V0_)
    for n,v,u,f in pr:
        v=np.asarray(v,float)[:,[0,2,1]]*[1,1,-1]*K; sh=n.startswith('Sheath')
        if b!='mumei' and not sh: v=v+[0,OFF*K,0]
        X=np.c_[v,np.ones(len(v))]@(Ms if sh else Mw); f=f.astype(np.int32); Vs.append(X); Fs.append(f+o); Us.append(np.c_[np.clip(u[:,0],0,1)*2047+ox,np.clip(u[:,1],0,1)*2047]); Ns.append(vn(X,f)); o+=len(v)
    V,F,U,N=map(np.concatenate,(Vs,Fs,Us,Ns)); W,H=640,720
    im,on=NMS.shade(V-[P['Hips'][0],P['Hips'][1],0],F,N,U,T2,16 if SK=='shogatsu' else 34,478,1.42,W*2,H*2,8,(0,0,0)); im=np.dstack([im,on*255.]); al=im[...,3:]/255; c=cv2.resize(im[...,:3]*al,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(al[...,0],(W,H),interpolation=cv2.INTER_AREA); c=c/np.maximum(al,1e-3)[...,None]; c[al<.02]=(20,24,34)
    cv2.imwrite(f"{os.environ.get('OUTD','art/rbx/ui')}/hero_{b}{'' if SK=='hero' else '_'+SK}.png",np.dstack([np.clip(c,0,255),al*255]).astype(np.uint8)); print(b)
