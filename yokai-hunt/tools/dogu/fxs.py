import json,sys,os,numpy as np,cv2,struct
S=os.environ['S']; n=sys.argv[1]; A=json.load(open(f'{S}/h/fx_{n}.json')); W,H=720,420; U='/home/user/sakuapp/yokai-hunt/art/rbx/'
rd=lambda f:cv2.imread(U+'ui/'+f+'.png',-1).astype(np.float32); SH,TE=rd('fx_shoji'),rd('fx_te'); SH=cv2.resize(SH,(512,1024)); TE=cv2.resize(TE,(1024,1024))
FF=rd('fx_foxfire') if os.path.exists(U+'ui/fx_foxfire.png') else None
b=open(U+'abara.glb','rb').read(); L=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+L]); bn=b[28+L:]; p=g['meshes'][0]['primitives'][0]
def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; return np.frombuffer(bn,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*{'SCALAR':1,'VEC3':3}[a['type']],v.get('byteOffset',0)+a.get('byteOffset',0))
RV=acc(p['attributes']['POSITION']).reshape(-1,3).astype(float)*(-1,1,-1); RI=acc(p['indices']).reshape(-1,3); c0,c1=RV.min(0),RV.max(0); print('rib box',c0,c1) if n[-1]=='!' else 0; RV=(RV-(c0+c1)/2)/(c1-c0)
def CF(c): return np.array(c[:3]),np.array(c[3:]).reshape(3,3)
def lay(im,rgb,a): im[:]=im*(1-a[...,None])+rgb*a[...,None]
out=[]
for o in A:
    im=np.full((H,W,3),(46,38,34),np.float32); cp,cR=CF(o['cam']); f=H/2/np.tan(np.radians(o['fov'])/2)
    def pj(P): q=(np.atleast_2d(P)-cp)@cR; z=np.maximum(-q[:,2],.1); return np.c_[W/2+q[:,0]*f/z,H/2-q[:,1]*f/z],-q[:,2]
    gy=min([v[1] for b_ in o['bones'] for v in b_['l'].values()] or [0]); 
    for k in range(-8,9):
        for a_,b_ in (((k*4,-32),(k*4,32)),((-32,k*4),(32,k*4))):
            base=o['bones'][0]['l']['Hips'] if o['bones'] else [0,0,0]; P,z=pj(np.array([[base[0]+a_[0],gy,base[2]+a_[1]],[base[0]+b_[0],gy,base[2]+b_[1]]],float)); 
            if (z>.5).all(): cv2.line(im,*[tuple(int(np.clip(v,-9999,9999)) for v in q) for q in P],(64,54,50),1,cv2.LINE_AA)
    D=[]
    for q in o['parts']:
        t,R=CF(q['cf']); s=np.array(q['size'])
        if q.get('rib'):
            V=(RV*s)@R.T+t; P,z=pj(V); T=V[RI]; N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
            for k in range(len(RI)):
                if (z[RI[k]]>.5).all() and N[k]@(cp-T[k,0])>0: D.append((z[RI[k]].mean(),'t',P[RI[k]],.35+.65*abs(N[k]@np.array([.4,.8,.45]))))
        else:
            sg=-1 if 'Front' in q['face'] else 1; nrm=R[:,2]*sg
            if nrm@(cp-t)<=0: continue
            w,h=s/2; C=np.array([[-sg*0+(-w if sg>0 else w),h,0],[(w if sg>0 else -w),h,0],[(w if sg>0 else -w),-h,0],[(-w if sg>0 else w),-h,0]])@R.T+t; P,z=pj(C)
            if (z>.5).all(): D.append((z.mean(),'p',P,q))
    for q in o['bb']:
        if 'a' in q:
            P,z=pj(np.array([q['a'],q['b']],float)); 
            if (z>.5).all(): D.append((z.mean(),'b',P,(max(1,int((q['w'][0] or .1)*f/z[0]*.5)),q['col'])))
        else:
            P,z=pj(np.array([q['p']],float)); 
            if z[0]>.5: D.append((z[0],'i',P[0],(q,q['size']*f/z[0])))
    for b_ in o['bones']:
        ks=list(b_['l']); P,z=pj(np.array([b_['l'][k] for k in ks])); d=dict(zip(ks,P)); D.append((z.mean(),'k',d,(b_['who'],f/max(1,z.mean()))))
    for z,k,P,q in sorted(D,key=lambda x:-x[0]):
        if k=='t': cv2.fillConvexPoly(im,(P*16).astype(np.int32),tuple(float(v)*q for v in (150,190,205)),cv2.LINE_AA,4)
        elif k=='b': cv2.line(im,*[tuple(int(np.clip(v,-9999,9999)) for v in r) for r in P],(10,8,8) if q[1]=='' else (90,120,150),min(q[0],60),cv2.LINE_AA)
        elif k=='k':
            who,s=q; col={'hero':(210,210,210)}.get(who,(200,190,90)); r=max(2,int(.10*s*(3 if who!='hero' else 1)))
            for a_,b2 in (('Hips','Spine'),('Spine','Chest'),('Chest','Head'),('Chest','UpperArmL'),('UpperArmL','ForearmL'),('ForearmL','HandL'),('Chest','UpperArmR'),('UpperArmR','ForearmR'),('ForearmR','HandR'),('Hips','ThighL'),('ThighL','ShinL'),('ShinL','FootL'),('Hips','ThighR'),('ThighR','ShinR'),('ShinR','FootR'),('HandR','Weapon')):
                if a_ in P and b2 in P: cv2.line(im,tuple(P[a_].astype(int)),tuple(P[b2].astype(int)),col,max(2,r),cv2.LINE_AA)
            if 'Head' in P: cv2.circle(im,tuple(P['Head'].astype(int)),max(3,int(.35*s*(3 if who!='hero' else 1))),col,-1,cv2.LINE_AA)
        elif k=='i':
            i,s=q; ox,oy=map(int,i['off']); r=int(i['rs']); s=max(4,min(900,s))
            if r==512: T=TE[oy:oy+512,ox:ox+512]
            elif r==256 and FF is not None: T=FF[oy:oy+256,ox:ox+256]
            else: continue
            M=cv2.getRotationMatrix2D((r/2,r/2),-i['rot'],s/r); M[:,2]+=P-r/2; G=cv2.warpAffine(T,M,(W,H)); lay(im,G[...,:3]*((.9,1,.7) if r==256 else (1,1,1)),G[...,3]/255*(1-(i.get('t') or 0)))
        else:
            cw,ch=map(int,q['canvas']); C=np.zeros((ch,cw,4),np.float32)
            for i in sorted(q['im'],key=lambda x:x['z']):
                ox,oy=map(int,i['off']); w,h=map(int,i['rs'])
                if i['z']==1: G=SH[oy:oy+h,ox:ox+w].copy(); G=cv2.resize(G,(cw,ch)); G[...,:3]*=np.array(i['col'] or [1,1,1])[::-1]; C=G; C[...,3]*=1-(i.get('t') or 0)
                else:
                    T=TE[oy:oy+512,ox:ox+512]; s=i['size'][0]/512; M=cv2.getRotationMatrix2D((256,256),-i['rot'],s); M[:,2]+=np.array(i['pos'])-256; G=cv2.warpAffine(T,M,(cw,ch)); a=(G[...,3]/255*(1-(i.get('t') or 0)))[...,None]; C[...,:3]=C[...,:3]*(1-a)+G[...,:3]*a
            M=cv2.getPerspectiveTransform(np.float32([[0,0],[cw,0],[cw,ch],[0,ch]]),np.float32(P)); G=cv2.warpPerspective(C,M,(W,H)); lay(im,G[...,:3],np.clip(G[...,3]/255,0,1))
    out.append(np.clip(im,0,255).astype(np.uint8))
k=4; out+=[out[0]*0]*(-len(out)%k); cv2.imwrite(f'{S}/h/fx_{n}.jpg',np.vstack([np.hstack(out[i:i+k]) for i in range(0,len(out),k)])); print(n,len(A))
