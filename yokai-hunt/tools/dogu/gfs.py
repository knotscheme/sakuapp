import json,sys,os,numpy as np,cv2
S=os.environ['S']; n=sys.argv[1]; A=json.load(open(f'{S}/h/fx_{n}.json')); W,H=720,420; U='/home/user/sakuapp/yokai-hunt/art/rbx/ui/'; T={}
def tex(q):
    k=q.split('@')[-1].split('/')[-1]
    if k not in T: im=cv2.imread(U+k+'.png',-1) if '@' in q else None; T[k]=None if im is None else im.astype(np.float32)/255
    return T[k]
def CF(c): return np.array(c[:3]),np.array(c[3:]).reshape(3,3)
def pic(i,z=256):      # 絵一枚（切り抜き・反転・グラデーション）
    t=tex(i['n'])
    if t is None: return None
    (ox,oy),(w,h)=i['off'],i['rs']; w=w or t.shape[1]; h=h or t.shape[0]; x0,x1=sorted((ox,ox+w)); y0,y1=sorted((oy,oy+h)); c=t[int(y0):int(y1),int(x0):int(x1)]
    if c.size==0: return None
    c=cv2.resize(c,(z,int(z*abs(h/w))),interpolation=cv2.INTER_AREA)
    if w<0: c=c[:,::-1]
    c=c.copy(); a=1-(i['t'] or 0); m=np.full(c.shape[:2],a,np.float32); g=i.get('gr')
    if g:
        r=np.radians(g['r']); y,x=np.mgrid[0:c.shape[0],0:c.shape[1]]; u=((x/(c.shape[1]-1)-.5)*np.cos(r)+(y/(c.shape[0]-1)-.5)*np.sin(r))+.5; K=np.array(g['k']); m=m*(1-np.interp(u,K[:,0],K[:,1]))
    c[...,3]*=m; c[...,:3]*=np.array(i['col'])[::-1]; return c
_U={}
def arm(b,D,cp,cR,f):
    if b['l']['Hips'][1]<-100 or b['see']<.03: return
    if not _U:
        import pickle; sys.argv=['x']; import oniude as O; M,T=pickle.load(open(f'{S}/oniude_m.pkl','rb')); _U.update(O=O,T=T,P={k:O.join(p) for k,p in M.items()})
    O=_U['O']; C=np.array([[-1.,0,0],[0,0,1],[0,1,0]]); h=3/745*b['z']; m=np.array(b['m']); Tt,Rr=m[:,:3],m[:,3:].reshape(-1,3,3); J=np.stack([O.J[n] for n in O.NAMES])@C.T*h; zb=np.full((H,W),1e9); im=np.zeros((H,W,4),np.float32); L=O.nz(np.array([.45,.75,-.4]))
    for k,(V,F,U,Wt) in _U['P'].items():
        v=np.einsum('ij,ijk->ik',Wt,np.einsum('jab,ijb->ija',Rr,(V@C.T*h)[:,None]-J)+Tt); n=O.normals(v,F); q=(v-cp)@cR; z=-q[:,2]; ok=(z[F]>.4).all(1); F=F[ok]; U=U[ok]
        if not len(F): continue
        uv=np.stack([W/2+q[:,0]*f/np.maximum(z,.1),H/2-q[:,1]*f/np.maximum(z,.1)],1)[F].reshape(-1,2); d,o,fid=O.raster(uv,z[F].reshape(-1),np.arange(len(F)*3).reshape(-1,3),np.c_[n[F].reshape(-1,3),U.reshape(-1,2)],W,H); g=(fid>=0)&(d<zb); zb[g]=d[g]; o=o[g].astype(float); nn=O.nz(o[:,:3]); tc,_,_,tg=_U['T'][k]; s=tc.shape[0]; X,Y=np.clip((o[:,3]*s).astype(int),0,s-1),np.clip((o[:,4]*s).astype(int),0,s-1); e=tg[Y,X,None]/255.; l=np.clip(np.abs(nn@L)*.8+.1,0,1)[:,None]; im[g,:3]=np.clip(tc[Y,X]/255.*(.42+.8*l+1.2*e),0,1); im[g,3]=b['see']
    if (im[...,3]>0).any(): D.append((float(np.median(zb[zb<1e8])),'u',im,None))
out=[]
for o in A:
    im=np.full((H,W,3),(46/255,38/255,34/255),np.float32); cp,cR=CF(o['cam']); f=H/2/np.tan(np.radians(o['fov'])/2)
    def pj(P): q=(np.atleast_2d(P)-cp)@cR; z=np.maximum(-q[:,2],.1); return np.c_[W/2+q[:,0]*f/z,H/2-q[:,1]*f/z],-q[:,2]
    gy=min([v[1] for b_ in o['bones'] for v in b_['l'].values()] or [0]); base=o['bones'][0]['l']['Hips'] if o['bones'] else [0,0,0]
    for k in range(-8,9):
        for a_,b_ in (((k*4,-32),(k*4,32)),((-32,k*4),(32,k*4))):
            P,z=pj(np.array([[base[0]+a_[0],gy,base[2]+a_[1]],[base[0]+b_[0],gy,base[2]+b_[1]]],float))
            if (z>.5).all(): cv2.line(im,*[tuple(int(np.clip(v,-9999,9999)) for v in q) for q in P],(64/255,54/255,50/255),1,cv2.LINE_AA)
    D=[]
    for q in o['bb']:
        if 'a' in q:
            P,z=pj(np.array([q['a'],q['b']],float))
            if (z>.5).all(): D.append((z.mean(),'b',P,(max(1,int((q['w'][0] or .1)*f/z[0]*.5)),q)))
        else:
            t,R=CF(q['cf'])
            if q['gui']:
                p=t+np.array(q['sw'])+cR@np.array(q['so']); P,z=pj(p[None])
                if z[0]>.5: D.append((z[0],'g',P[0],(q,f/z[0])))
            else:
                w,h=q['size'][0]/2,q['size'][1]/2; C=np.array([[-w,0,-h],[w,0,-h],[w,0,h],[-w,0,h]])@R.T+t; P,z=pj(C)      # 上の面。絵の上は -Z
                if (z>.5).all(): D.append((z.mean()+3,'s',P,q))
    for b_ in o['bones']:
        if b_['who']=='oniude': arm(b_,D,cp,cR,f); continue
        ks=list(b_['l']); P,z=pj(np.array([b_['l'][k] for k in ks])); D.append((z.mean(),'k',dict(zip(ks,P)),(b_['who'],f/max(1,z.mean()))))
    def put(G,M,add=.5):
        G=cv2.warpPerspective(G,M,(W,H)); a=np.clip(G[...,3:],0,1); im[:]=im*(1-a)+G[...,:3]*a+G[...,:3]*a*add*.35
    for z,k,P,q in sorted(D,key=lambda x:-x[0]):
        if k=='b':
            e=im.copy(); cv2.line(e,*[tuple(int(np.clip(v,-9999,9999)) for v in r) for r in P],tuple(float(v) for v in q[1]['c'][::-1]),min(q[0],60),cv2.LINE_AA); a=1-min(1,q[1]['t']); im[:]=im*(1-a)+e*a
        elif k=='u': im[:]=im*(1-P[...,3:])+P[...,:3]*P[...,3:]
        elif k=='k':
            who,s=q; col=(.8,.8,.8) if who=='hero' else (.3,.6,.7); r=max(2,int(.10*s*(3 if who!='hero' else 1)))
            for a_,b2 in (('Hips','Spine'),('Spine','Chest'),('Chest','Head'),('Chest','UpperArmL'),('UpperArmL','ForearmL'),('ForearmL','HandL'),('Chest','UpperArmR'),('UpperArmR','ForearmR'),('ForearmR','HandR'),('Hips','ThighL'),('ThighL','ShinL'),('ShinL','FootL'),('Hips','ThighR'),('ThighR','ShinR'),('ShinR','FootR'),('HandR','Weapon')):
                if a_ in P and b2 in P: cv2.line(im,tuple(P[a_].astype(int).tolist()),tuple(P[b2].astype(int).tolist()),col,max(2,r),cv2.LINE_AA)
            if 'Head' in P: cv2.circle(im,tuple(P['Head'].astype(int).tolist()),max(3,int(.35*s*(3 if who!='hero' else 1))),col,-1,cv2.LINE_AA)
        elif k=='g':
            g,s=q; bw,bh=g['size'][0]*s,g['size'][1]*s
            for i in sorted(g['im'],key=lambda x:x['z']):
                G=pic(i)
                if G is None: continue
                h,w=G.shape[:2]; sw,sh=i['size'][0]*bw,i['size'][1]*bh; x0=i['pos'][0]*bw-i['an'][0]*sw-bw/2; y0=i['pos'][1]*bh-i['an'][1]*sh-bh/2; cx,cy=x0+sw/2,y0+sh/2
                C=np.array([[-sw/2,-sh/2],[sw/2,-sh/2],[sw/2,sh/2],[-sw/2,sh/2]]); r=np.radians(i['rot']); C=C@np.array([[np.cos(r),np.sin(r)],[-np.sin(r),np.cos(r)]])+[cx,cy]; r=np.radians(i['hold']); C=C@np.array([[np.cos(r),np.sin(r)],[-np.sin(r),np.cos(r)]])+P
                put(G,cv2.getPerspectiveTransform(np.float32([[0,0],[w,0],[w,h],[0,h]]),np.float32(C)))
        elif k=='s':
            for i in q['im']:
                G=pic(i)
                if G is not None: h,w=G.shape[:2]; put(G,cv2.getPerspectiveTransform(np.float32([[0,0],[w,0],[w,h],[0,h]]),np.float32(P)))
    out.append(np.clip(im*255,0,255).astype(np.uint8))
k=4; out+=[out[0]*0]*(-len(out)%k); cv2.imwrite(f'{S}/h/fx_{n}.jpg',np.vstack([np.hstack(out[i:i+k]) for i in range(0,len(out),k)])); print(n,len(A))
