# 九尾の刀：連撃と奥義の動画。act.py 番目 分担数 [駒,駒,...]
import os,sys; S=os.environ['S']; os.environ.setdefault('WORK',S); a_,b_=int(sys.argv[1]),int(sys.argv[2]); ONLY=[int(x) for x in sys.argv[3].split(',')] if len(sys.argv)>3 else None
import struct,json,math; import kv; from kv import *
import preview_mob as P; from sculpt import raster
from scipy.interpolate import CubicSpline
cv2.setNumThreads(1); A=np.array; nz=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-9); U=905/1.7; ez=lambda u:(lambda q:q*q*(3-2*q))(min(1,max(0,u)))
# ---- 刀
b=open('art/rbx/sw_kyubi.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bn=b[28+n:]
def acc(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; return np.frombuffer(bn,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
M={m['name']:m['primitives'][0] for m in g['meshes']}; get=lambda k:(acc(M[k]['attributes']['POSITION'])*U,acc(M[k]['indices']).reshape(-1,3).astype(np.int32),acc(M[k]['attributes']['TEXCOORD_0']))
(bv,bf,bu),(shv,shf,shu)=get('Blade'),get('Sheath'); mv.wv=np.r_[bv,[[0,.06*U,0],[0,.72*U,0]]].astype(float); mv.wf=bf; mv.sv=shv.astype(float); mv.sf=shf
sw=cv2.imread('art/rbx/sw_kyubi_color.png').astype(np.float32); SW=sw.shape[0]; swuv=np.r_[bu,[[0,0],[0,0]],shu]*(SW-1); swf=np.r_[bf,shf+len(bv)+2]
half=lambda t:cv2.resize(t,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); HA=[atl.astype(np.float32)]; HA.append(half(HA[0])); HA.append(half(HA[1]))
def hero(c,i,dg,vel=(0,0,0)): w,s,D,Q=body(c,i); dg.step(D,Q,1/30,vel=vel); return w,s,D,Q
SEQ=[]      # (場面, 主の動き, 駒, 狐(動き,駒,見え,位置y), 牛鬼(動き,駒,残り), その場面の秒)
for i in range(18): SEQ.append(('A','kyubi_guard',i,('idle',i,1,0),('idle',i,1)))
for c,m,f,h in (('kyubi_1',14,'claw',.64),('kyubi_2',13,'snap',.60),('kyubi_3',13,'claw',.64),('kyubi_4',52,'tail',.74)):
    sp={'claw':1.5,'snap':1.4,'tail':1.7}[f]; a=max(0,h-.38*sp)*30; L={'claw':48,'snap':45,'tail':51}[f]
    for i in range(m): q=a+i*sp; SEQ.append(('A',c,i,(f,int(q),1,1-ez((i-26)/14)) if q<L else ('idle',int(i*1)%150,1,0),('hit',min(3+(i-11 if i>=11 else i+3),20),1) if (i>=11 or f!='claw' or len(SEQ)>40) else ('idle',18+i,1)))
for i in range(10): SEQ.append(('B1','kyubi_guard',i,('howl',0,ez((i-34)/14)*.0,1500),('idle',i,1)))
for i in range(66): SEQ.append(('B2','kyubi_guard',(48+i)%102,('howl',i,ez(i/14),1500),('idle',(48+i)%144,1)))
L0=-2650
for i in range(8,45): 
    k=i-(44-16); SEQ.append(('B3','kyubi_4' if k>=0 else 'kyubi_guard',max(k,0) if k>=0 else (114+i)%102,('bite',i,1,1500),('idle',(114+i)%144,1)))
for i in range(7): SEQ.append(('B4','kyubi_4',17+i,('bite',45,1,1500),('hit',2+i//4,1)))
for i in range(80): SEQ.append(('B4','kyubi_4',min(24+i,70),('bite',min(45+i,84),1-ez((i-38)/36),1500),('die',min(int(i*1.1),120),1-ez((i-10)/34))))
NF=len(SEQ); st={}; [st.setdefault(q[0],i) for i,q in enumerate(SEQ)]
if __name__=='__main__' and a_==0 and not ONLY: print(NF,NF/30,st)
# ---- 主の動きを通して解く
dg=DG.Dangle(TB,B.J); HB=[]; TIP=[]; TL=[]; tx=None; FAN=((0,1.0),(30,1.04),(-30,1.04),(58,1.08),(-58,1.08),(86,1.06),(-86,1.06),(116,.92),(-116,.92))
JP=[]; OF=A([0,1081.,0]); from scipy.spatial.transform import Rotation as Ro
def bodyq(q,fi):
    w,s,D,Q=body(q[1],int(q[2])); D,Q=dict(D),{k:A(v,float) for k,v in Q.items()}
    if q[0][0]=='B' and q[1]=='kyubi_4': w=w+OF; s=s+OF; Q={k:v+OF for k,v in Q.items()}
    return w,s,D,Q
def mix(a,b,u):      # 構えから次の動きへ、なめらかに渡す
    D={}
    for k in b[2]: r=Ro.from_matrix(a[2][k]); D[k]=(r*Ro.from_rotvec((r.inv()*Ro.from_matrix(b[2][k])).as_rotvec()*u)).as_matrix()
    return a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u,D,{k:a[3][k]+(b[3][k]-a[3][k])*u for k in b[3]}
for fi,q in enumerate(SEQ):
    if fi in (0,st['B1']):
        w,s,D,Q=body(q[1],int(q[2])); [dg.step(dict(D),dict(Q),1/30) for _ in range(40)]; tx=None
    w,s,D,Q=bodyq(q,fi)
    if q[0]=='B3' and q[1]=='kyubi_4' and q[2]<8: w,s,D,Q=mix(bodyq(SEQ[fi-q[2]-1],fi),(w,s,D,Q),ez((q[2]+1)/9))
    dg.step(D,Q,1/30); HB.append((w[:-2],s,D,Q)); TIP.append(w[-2:]); r=A(Q['Hips'],float)+[0,70,40]; o=[]
    for k,(an,ln) in enumerate(FAN):
        a=math.radians(an)+.09*math.sin(fi/30*1.6+k*1.7); d=nz(A([math.sin(a),.55,math.cos(a)*.95+.12])); sd=nz(A([math.cos(a),0,-math.sin(a)]))*(np.sign(a) if an else .35); go=r+(d-sd*(.14+.10*math.sin(fi/30*2.1+k*1.9)))*650*ln; o.append((go,d,sd))
    tx=[x[0] for x in o] if tx is None else [p+(x[0]-p)*(1-math.exp(-9/30)) for p,x in zip(tx,o)]; TL.append((r,[(t.copy(),x[1],x[2]) for t,x in zip(tx,o)]))
TIP=A(TIP)
# ---- 素材
rd=lambda f:cv2.imread(f'art/rbx/ui/{f}.png',-1).astype(np.float32)/255; FF,TT,TG,HT=rd('fx_foxfire'),rd('fx_tail'),rd('fx_tailglow'),rd('fx_hit')[:512,:512] ; TT[...,:3]*=1; GR=cv2.imread('art/rbx/ground_color.jpg').astype(np.float32); GR=cv2.resize(GR,(1024,1024),interpolation=cv2.INTER_AREA)
MB={}
def mob(n,c,i): 
    p,N,F,uv,Wt,tex,nm,an,J=P.load(n)
    if n not in MB: a=np.stack([uv[:,0]*tex.shape[1]-.5,(1-uv[:,1])*tex.shape[0]-.5],1); MB[n]=(a,[tex,half(tex)])
    V,N=P.posed(n,c,i); return V,N,F,*MB[n]
def TIPS9(V):
    p,N,F,uv,Wt,tex,nm,an,J=P.load('kitsune'); g=np.load(S+'/kitsune_rig.npz',allow_pickle=True); o=[]
    n_=[str(x) for x in np.load(S+'/kitsune_anim.npz')['names']]
    for i in range(9): q=np.flatnonzero(Wt[:,n_.index(f'Q{i}c')]>.8); q=q[np.argsort(-np.linalg.norm(p[q]-J[n_.index(f'Q{i}a')],axis=1))[:60]]; o.append(V[q].mean(0))
    return o
rng=np.random.default_rng(5); TR=[]
while len(TR)<70:
    p=A([rng.uniform(-11000,11000),rng.uniform(-13000,11000)]); 
    if np.hypot(p[0],(p[1]+1000)*.8)>4300: TR.append((p,rng.uniform(60,210),rng.uniform(-.11,.11)))
W,H=1920,1080; FOG=A([58,46,36.]); LK=nz(A([.55,-.62,.72])); CY=A([255,226,150.])
# ---- 火の粉
PT=[]; add=lambda t,p,v,l,s: PT.append((t,A(p,float),A(v,float),l,s,int(rng.integers(16)),rng.uniform(-.3,.3)))
FX=6.7; FA=2.87; fy=lambda q,i:3000+(L0+3105*2-1500-3000)*ez((i-26)/14) if q=='bite' else 3000
for fi in range(1,NF):
    if SEQ[fi][0]!=SEQ[fi-1][0] and SEQ[fi][0] in('B1',): continue
    v=(TIP[fi]-TIP[fi-1])*30; sp=np.linalg.norm(v[1])/U
    if sp>5 and SEQ[fi][:1]==SEQ[fi-1][:1]:
        for _ in range(int(sp*.5)): a,u=rng.random(),rng.uniform(.25,1.05); add(fi/30-a/30,TIP[fi][0]*(1-u)+TIP[fi][1]*u-v[1]*a/30*u,v[1]*.10+rng.normal(0,90,3)+[0,0,140],rng.uniform(.3,.7),rng.uniform(45,130))
for fi in range(1,NF):
    if TIP[fi].ndim==2 and SEQ[fi][0]!='B1':
        v=(TIP[fi]-TIP[fi-1])*30 if SEQ[fi][0]==SEQ[fi-1][0] else TIP[fi]*0
        for _ in range(13): a,u=rng.random(),rng.uniform(.0,1.02); add((fi-a)/30,TIP[fi][0]*(1-u)+TIP[fi][1]*u-(v[0]*(1-u)+v[1]*u)*a/30,(v[0]*(1-u)+v[1]*u)*.05+[0,0,260]+rng.normal(0,40,3),rng.uniform(.18,.42),rng.uniform(70,135))
b2,b3,b4=st['B2'],st['B3'],st['B4']; HIT=A([0,L0,1350.])
for i in range(150): a=rng.uniform(0,6.28); r=rng.uniform(150,900); add((b2-6)/30+rng.uniform(0,1.8),(r*math.cos(a),1500+r*math.sin(a)*1.6-300,rng.uniform(0,300)),(0,0,rng.uniform(500,1500)),rng.uniform(.5,1.1),rng.uniform(90,230))
for i in range(300): d=nz(rng.normal(0,1,3)*[1,1,.8]); d[2]=abs(d[2])*.9; add(b4/30+rng.uniform(0,.09),HIT+d*200,d*rng.uniform(700,5200),rng.uniform(.4,1.15),rng.uniform(140,480))
for i in range(260): add((b4+17+rng.uniform(0,34))/30,(rng.normal(0,520),L0+rng.normal(0,700),rng.uniform(0,1300)),(0,0,rng.uniform(350,1100)),rng.uniform(.5,1.1),rng.uniform(120,360))
for i in range(46):
    for _ in range(9): u=i/46*16; y_=fy('bite',28+u)-300+rng.normal(0,250); add((b3+20+u)/30,(rng.normal(0,260),y_+500,rng.uniform(1300,2700)*(.55+.45*math.sin(min(1,u/16)*3.0))),(0,900,rng.uniform(-50,300)),rng.uniform(.35,.7),rng.uniform(90,260))
for i in range(420): u=rng.random(); add((b4+40+40*(1-u)+rng.uniform(-2,8))/30,(rng.normal(0,420+700*u),fy('bite',42)-1200+3600*u,rng.uniform(200,1500+1200*u)),(rng.normal(0,120),rng.normal(0,120),rng.uniform(300,900)),rng.uniform(.6,1.3),rng.uniform(110,330))
# ---- 筆
class Cam:
    def __init__(c,e,at,fov): c.e=A(e,float); f=nz(A(at,float)-c.e); r=nz(np.cross(f,[0,0,1.])); c.R=np.stack([r,np.cross(r,f),f]); c.k=W/2/math.tan(math.radians(fov)/2)
    def p(c,V): q=(V-c.e)@c.R.T; z=np.maximum(q[:,2],1.); return np.stack([W/2+q[:,0]/z*c.k,H/2-q[:,1]/z*c.k],1),q[:,2]
def foxat(fi,V,N):
    fx=SEQ[fi][3]
    if SEQ[fi][0]!='A': return V*FX+[0,fy(fx[0],fx[1]),0],N
    a=-.75*fx[3]; R=A([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]]); y=np.mean([HB[max(0,min(st['B1']-1,fi+d))][3]['Hips'][1] for d in range(-10,4)]); return V*FA@R.T+[1650,y+320,0],N@R.T
HITS=[]; HK={}
for i_,q_ in enumerate(SEQ):
    if q_[0]=='A' and q_[1] in ('kyubi_1','kyubi_2','kyubi_3','kyubi_4') and q_[2]==11: HITS.append(i_); HK[i_]=q_[3][0]
EN=lambda: A([0,HB[st['B1']-1][3]['Hips'][1]-2500,0.])
def cam(fi):
    if SEQ[fi][0]=='A':
        y=np.mean([HB[max(0,min(st['B1']-1,fi+d))][3]['Hips'][1] for d in range(-8,9)]); sh=22*sum(math.exp(-(fi-h)/4) for h in HITS if h<=fi); r=np.random.default_rng(fi); n=r.normal(0,1,3)*sh; u=fi/st['B1']; return Cam(A([-1700+300*u,y+3500-250*u,900.])+n,A([420,y-900,1330.])+n*.5,68)
    q=SEQ[fi]; k=fi-st[q[0]]; u=k/max(1,sum(x[0]==q[0] for x in SEQ)-1); o=HB[fi][3]['Hips']; sh=0
    if q[0]=='A':
        t=k/30; y=np.interp(t,[0,.55,2.0,2.6,4.2],[0,-60,-900,-1350,-1480]); a=math.radians(np.interp(t,[0,1.4,2.4,4.2],[-48,-66,-52,-40])); d=np.interp(t,[0,.5,1.6,2.6,4.2],[2150,2350,2600,2500,1950]); e=A([math.sin(a)*d,y-math.cos(a)*d,np.interp(t,[0,2,4],[520,430,330])]); at=A([0,y,530.]); f=46
        if k in range(76,84): sh=16
    elif q[0]=='B1': a=math.radians(-34+12*u); d=1500-280*u; e=A([math.sin(a)*d,-math.cos(a)*d,430-40*u]); at=A([0,0,520+40*u]); f=46
    elif q[0]=='B2': e=A([-1900+340*u,-3500+360*ez(u),240]); at=A([60,700,2350+140*ez(u*2)]); f=74; sh=15*ez((k-15)/3)*(1-ez((k-44)/12))
    elif q[0]=='B3': fz=np.interp(q[3][1],[8,24,30,35,40,45],[0,0,700,900,420,60]); e=A([-7600,-1750-900*u,430.]); at=A([0,np.interp(u,[0,.5,1],[-250,-500,-1750]),2000.+fz*1.5]); f=78+6*fz/900
    else: j=max(0,k-7); a=ez(j/70); e=A([-7000+900*a,-5200+500*a,480+60*a]); at=A([0,-1100+100*a,1900.]); f=70; sh=55*math.exp(-k/6)
    r=np.random.default_rng(fi); e=e+r.normal(0,1,3)*sh; at=at+r.normal(0,1,3)*sh*.6; return Cam(e,at,f)
def warp(L,img,x,y,s,ang,gain,col=None,zc=0,zb=None):
    h=img.shape[0]; R=int(s*.75)+2; x0,x1,y0,y1=max(0,int(x)-R),min(W,int(x)+R),max(0,int(y)-R),min(H,int(y)+R)
    if x1<=x0 or y1<=y0 or s<2: return
    k=s/h; c_,s_=math.cos(ang)*k,math.sin(ang)*k; m=np.float32([[c_,-s_,x-x0-c_*h/2+s_*h/2],[s_,c_,y-y0-s_*h/2-c_*h/2]]); q=cv2.warpAffine(img,m,(x1-x0,y1-y0),flags=cv2.INTER_AREA if k<1 else cv2.INTER_LINEAR); a=q[...,3:]*gain
    if zb is not None: a=a*np.clip((zb[y0:y1,x0:x1,None]-zc)/90+1,0,1)
    L[y0:y1,x0:x1]+=(q[...,:3] if col is None else col/255)*a*255
nst=np.random.default_rng(2).random(64); str_=lambda v:np.interp(v*63,np.arange(64),nst)
def ribbon(C,G,zb,fn):
    """G: (n,m,3) の帯。fn(u,v) -> 色と濃さ"""
    n,m=G.shape[:2]; uv,z=C.p(G.reshape(-1,3)); i,j=np.mgrid[0:n-1,0:m-1]; a=(i*m+j).ravel(); F=np.r_[np.c_[a,a+1,a+m+1],np.c_[a,a+m+1,a+m]].astype(np.int32); F=F[(z[F]>40).all(1)]
    if not len(F): return None
    u,v=np.mgrid[0:n,0:m]; zz,o,fid=raster(uv,z,F,np.c_[u.ravel()/(n-1),v.ravel()/(m-1)].astype(float),W,H); k=(fid>=0)&(zz<zb+25); return k,fn(o[k][:,0],o[k][:,1])
def frame(fi):
    q=SEQ[fi]; sc,hc,hi,fx,ox=q; T=fi/30; k=fi-st[sc]; C=cam(fi); w,s,D,Q=HB[fi]; X=skin(D,Q); MS=[]; LT=[]
    X2=np.r_[w,s]; sn=np.zeros_like(np.r_[w,[[0,0,0]]*2,s]); ws=np.r_[w,[w[0]]*2,s]; t=np.cross(ws[swf[:,1]]-ws[swf[:,0]],ws[swf[:,2]]-ws[swf[:,0]]); [np.add.at(sn,swf[:,j],t) for j in range(3)]
    lv=1 if sc in('A','B1') else 2
    MS.append((X,nrm(X,F0),F0,kuv/2**lv,HA[lv],0,1.)); MS.append((ws,nz(sn),swf,swuv,sw,0,1.))
    if fx and fx[2]>.01:
        V,N,F,uv,tx=mob('kitsune',fx[0],fx[1]); V,N=foxat(fi,V,N); MS.append((V,N,F,uv,tx[0],1,fx[2]))
    if ox and ox[2]>.01:
        V,N,F,uv,tx=mob('ushioni',ox[0],ox[1]); V=V*A([-1,-1,1])*2.35+([0,L0-250,0] if sc!='A' else EN()); N=N*A([-1,-1,1]); MS.append((V,N,F,uv,tx[0],2,ox[2]))
    # 地面と霧
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); ray=np.stack([(xx-W/2)/C.k,(H/2-yy)/C.k,np.ones_like(xx)],-1)@C.R.astype(np.float32); zg=np.where(ray[...,2]<-1e-4,-C.e[2]/np.minimum(ray[...,2],-1e-4),1e9).astype(np.float32); zb=np.minimum(zg,60000.); gp=C.e[:2]+ray[...,:2]*zb[...,None]
    al=cv2.remap(GR,(gp[...,0]*1024/1500%1023).astype(np.float32),(gp[...,1]*1024/1500%1023).astype(np.float32),cv2.INTER_LINEAR)*.62; nm=np.zeros((H,W,3),np.float32); nm[...,2]=1; em=np.zeros((H,W,3),np.float32); al[zg>50000]=0
    sh=np.zeros((400,400),np.float32); o0=A([gp[H*3//4,W//2,0],Q['Hips'][1]-900])
    for m in MS: 
        v=m[0]; x=(v[:,:2]-v[:,2:]*LK[:2]/LK[2]-o0)/22+200; h_=np.histogram2d(x[:,1],x[:,0],bins=400,range=((0,400),(0,400)))[0]; h_=cv2.GaussianBlur((h_>0).astype(np.float32)*m[6],(0,0),1.6 if m[5]==0 else 3.5); sh=np.maximum(sh,h_)
    sg=cv2.remap(np.clip(sh*1.35,0,1),((gp[...,0]-o0[0])/22+200).astype(np.float32),((gp[...,1]-o0[1])/22+200).astype(np.float32),cv2.INTER_LINEAR); al*=(1-.72*sg*(zg<50000))[...,None]
    dz=np.linalg.norm(A([0,-900,600])-C.e)
    for p,r,l in sorted(TR,key=lambda t:-((np.r_[t[0],0]-C.e)@C.R[2])):
        b0=np.r_[p,-50.]; b1=np.r_[p[0]+l*9000,p[1],9000.]; uv,z=C.p(A([b0,b1])); 
        if z[0]<max(1800,dz*.95) or z[1]<50: continue
        a0,a1=r*C.k/z[0],r*.6*C.k/z[1]; pl=np.int32([[uv[0,0]-a0,uv[0,1]],[uv[0,0]+a0,uv[0,1]],[uv[1,0]+a1,uv[1,1]],[uv[1,0]-a1,uv[1,1]]])
        x0,x1=max(0,pl[:,0].min()),min(W,pl[:,0].max()+1)
        if x1<=x0: continue
        mk=np.zeros((H,x1-x0),np.uint8); cv2.fillConvexPoly(mk,pl-[x0,0],1,cv2.LINE_8); m=(mk>0)&(zb[:,x0:x1]>z[0]); zb[:,x0:x1][m]=z[0]; c=al[:,x0:x1]; yy_=np.nonzero(m)[0]; c[m]=(A([34,34,33.])*(.55+.45*np.interp((np.nonzero(m)[1]*1.7+x0)%37,np.arange(37),nst[:37]))[:,None]); e=nm[:,x0:x1]; e[m]=(C.R[0]*(-.3))-C.R[2]*.8
    ns=cv2.resize(np.random.default_rng(9).random((150,266)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)
    for V,N,F,uv,tx,kd,see in MS:
        px,z=C.p(V); F=F[(z[F]>60).all(1)]; zz,o,fid=raster(px,z,F,np.c_[uv,N].astype(float),W,H); m=(fid>=0)&(zz<zb)
        if see<1: bn=ns*.45+.05+.45*np.clip(1-(C.e[2]+ray[...,2]*zz)/(3300 if kd==1 else 1500),0,1); m&=bn<see; ed=m&(bn>see-.05)
        if not m.any(): continue
        a=o[m]; c=np.empty((len(a),3),np.float32); u_=a[:,0].astype(np.float32); v_=a[:,1].astype(np.float32); n_=len(u_); r_=int(np.ceil(n_/30000)); pu=np.zeros(r_*30000,np.float32); pv=pu.copy(); pu[:n_]=u_; pv[:n_]=v_; c=cv2.remap(tx,pu.reshape(r_,30000),pv.reshape(r_,30000),cv2.INTER_LINEAR).reshape(-1,3)[:n_]
        zb[m]=zz[m]; al[m]=c; nm[m]=nz(a[:,2:5]); em[m]=0
        if kd==1: tl=a[:,0]>tx.shape[0]; fr=np.clip((c[:,0]-c[:,2]-14)/40,0,1)*tl; em[m]=c*fr[:,None]*A([1.05,.95,.75])*.8; rim=(1-np.abs(nm[m]@C.R[2]))**3; em[m]+=CY*(rim*.30)[:,None]
        if see<1: em[ed]+=CY*1.0
    wp=C.e+ray*zb[...,None]; fs=[]
    # 光
    if sc[0]=='B':
        N9=9 if sc!='B1' else min(9,max(0,(k-4)//4+1)); go=ez((k-0)/6) if sc=='B3' else 0
        for j in range(N9):
            if sc=='B4': break
            a=j/9*6.283+T*.8; r=560*(1+.5*go); p=A([math.cos(a)*r,math.sin(a)*r,560+60*math.sin(T*2+j)])+[0,Q['Hips'][1] if hc!='kyubi_guard' else 0,0]; age=(k-4-j*4) if sc=='B1' else 99; g_=(1+1.6*math.exp(-age/4))*(1-go); 
            if g_>.02: fs.append((p,105*min(1,.4+age/6),min(g_,1.4)*.62,(j*5+fi//2)%16,0)); LT.append((p,.085*g_,420))
    if sc=='B2': LT.append((A([0,900,1200.]),(.16+.16*ez((k-14)/3)),2600))
    if sc=='B4': pass
    if sc=='B3': LT.append((A([-1300,fy(fx[0],fx[1])-300,1500+900*ez((fx[1]-26)/8)]),.17+.10*ez((fx[1]-26)/5),2400))
    if sc=='B4': LT.append((HIT+[0,0,300],2.6*math.exp(-k/7)+.16*(1-ez((k-20)/50)),2200))
    LT.append((TIP[fi][1],.22 if sc=='A' or hc!='kyubi_guard' else .06,480))
    for j,(p,g_,sz,c_,r_) in enumerate([(p,g,s_,c,r) for p,s_,g,c,r in fs]): pass
    for (t0,p,v,l,s_,c_,r_) in PT:
        a=T-t0
        if 0<=a<l: 
            if (fi<st['B1'])!=(t0<st['B1']/30): continue
            u=a/l; fs.append((p+v*(1-math.exp(-2.4*a))/2.4+[0,0,60*a],s_*(1.1-.75*u),min(1,a/.05)*(1-u)**.8*(.34 if sc=="A" else .50),(c_+int(a*22))%16,r_))
    d1=np.clip(nm@LK,0,1); d2=np.clip(nm@nz(A([-.75,.55,.25])),0,1); lit=(.30+.10*nm[...,2:3])*A([1.12,1.0,.92])+d1[...,None]*A([.80,.78,.76])+(d2**1.5)[...,None]*A([.42,.34,.24])
    for p,g_,rr in LT:
        v=p-wp; d=np.linalg.norm(v,axis=-1); lit+=((g_/(1+(d/rr)**2)**1.5)*(.45+.55*np.clip((v*nm).sum(-1)/(d+1),0,1)))[...,None]*A([1.5,1.15,.55])
    im=al*lit+em; f=np.exp(-np.maximum(zb-1500,0)/(4200 if sc=='A' or sc=='B1' else 6800))[...,None]; hz=np.exp(-((yy-H*.62)/(H*.42))**2)[...,None]; im=im*f+(FOG*(.45+.75*hz))*(1-f)
    if sc=='B2': im+=CY*(.16*ez(k/14)*np.exp(-(((xx-W/2)/(W*.34))**2+((yy-H*.42)/(H*.5))**2)))[...,None]*(1-f**.5)*1.6
    # 主の九つの光の尾
    ad=np.zeros((H,W,3),np.float32); r,tl=TL[fi]; vw=C.R[2]
    for x,d,sd in tl:
        t=np.linspace(0,1,14)[:,None]; ln=np.linalg.norm(x-r); p1=r+nz(d+sd*.5)*ln*.44; p2=x-nz(d*.6-sd*.95)*ln*.40; cv=(1-t)**3*r+3*(1-t)**2*t*p1+3*(1-t)*t*t*p2+t**3*x; tg=np.gradient(cv,axis=0); sd_=nz(np.cross(tg,cv-C.e)); G=cv[:,None]+sd_[:,None]*(np.linspace(-.5,.5,5)*ln*.36)[None,:,None]
        for tx,g_,ad_ in ((TG,.34,1),(TT,.80,0)):
            def fn(u,v): i=(np.clip(v,0,1)*511).astype(int); j=(np.clip(u,0,1)*1023).astype(int); return tx[i,j]
            R_=ribbon(C,G,zb,fn)
            if R_ is None: continue
            m,c=R_; a=c[:,3:]*g_; im[m]=im[m]*(1-a*.8*(1-ad_))+c[:,:3]*255*a*(1.0 if ad_ else 1.1)
    # 太刀筋
    n0=0 if fi<st['B1'] else st['B1']; n0=max([n0]+[j for j in JP if j<=fi]); hs=np.arange(max(n0,fi-6),fi+1)
    if len(hs)>3 and hc!='kyubi_guard' and not(sc=='B4' and 0<k<7 and False):
        cs=CubicSpline(hs,TIP[hs].reshape(len(hs),-1)); tt=np.linspace(fi,max(hs[0],fi-5),44); g_=cs(tt).reshape(-1,2,3); sp=np.linalg.norm(cs(tt,1).reshape(-1,2,3)[:,1],axis=1)*30/U; wt=np.clip((sp-5)/6,0,1)
        if wt.max()>.05:
            bs,tp=g_[:,0],g_[:,1]; tp=tp+(tp-bs)*.07; v=np.linspace(0,1,12)[None,:,None]; G=bs[:,None]*(1-v)+tp[:,None]*v; G=G*1.0
            def fn(u,v): u,v=np.clip(u,0,1),np.clip(v,0,1); e=np.interp(u,np.linspace(0,1,44),wt)*(1-u)**1.3*np.clip(u/.05,0,1)**.5; br=np.clip((str_(v)-u*.75)*3.2,0,1); return e*(1.0*np.exp(-((v-.95)/.045)**2)+.62*v**2.6*br), e*np.exp(-((v-.95)/.022)**2)*1.1+e*v**5*br*.22
            R_=ribbon(C,G,zb,fn)
            if R_: m,(a,c)=R_; ad[m]+=(CY*A([1,.92,.72]))*a[:,None]*1.15+A([255,255,255.])*c[:,None]*.75
    if sc=='A':
        E_=EN()+[0,500,1150]
        for h in HITS:
            d_=fi-h; kd=HK[h]
            if kd=='claw' and -1<=d_<8:
                gr=ez((d_+2)/3.); fdz=(1-max(0,d_)/8)**1.5
                for o in (-1,0,1):
                    t=np.linspace(-1.25,1.25,40); sg=1 if h==HITS[0] else -1; ex=A([math.cos(-.75),0,math.sin(-.75)]); ey=A([math.sin(.75),0,math.cos(.75)]); c_=E_+ex*o*430+A([0,300,0]); cv=c_+ey*(np.sin(t)*2000)[:,None]+A([0,1,0])*((-np.cos(t)+.3)*900)[:,None]+ex*(np.cos(t)*260)[:,None]; wd=np.sin((t+1.25)/2.5*math.pi)**.7*(230 if o==0 else 170); sd_=nz(np.cross(np.gradient(cv,axis=0),cv-C.e)); G=cv[:,None]+sd_[:,None]*(np.linspace(-.5,.5,9)[None]*wd[:,None])[...,None]
                    def fn(u,v,o=o): u=np.clip(u,0,1); v=np.clip(v,0,1); e=np.clip((gr*1.15-(1-u))*9,0,1)*fdz; q=np.abs(v-.5)*2; return e*np.exp(-(q/.75)**2)*(.75+.5*str_(v)), e*np.exp(-(q/.28)**2)
                    R_=ribbon(C,G,zb+4000,fn)
                    if R_: m,(a,c)=R_; ad[m]+=CY*a[:,None]*1.2+A([255,255,255.])*c[:,None]
                px,z=C.p(E_[None]); warp(ad,HT,px[0,0],px[0,1],C.k*(1200+1500*ez((d_+1)/5))/z[0],.4*h,1.1*fdz,CY)
            if kd=='snap' and 0<=d_<9:
                px,z=C.p((E_+[200,350,0])[None]); f_=(1-d_/9)**1.3; warp(ad,HT,px[0,0],px[0,1],C.k*(1400+2600*ez(d_/6))/z[0],.9,1.7*f_,CY); warp(ad,HT,px[0,0],px[0,1],C.k*(800+1400*ez(d_/6))/z[0],2.1,1.5*f_,A([255,255,255.]))
            if kd=='tail' and -6<=d_<16:
                if d_<2:
                    V9,_=foxat(h-6,*[x for x in mob('kitsune','tail',SEQ[h-6][3][1])[:2]]); tip9=TIPS9(V9)
                    for i in range(9):
                        u=np.clip((d_+6-i*.45)/4.6,0,1)
                        if 0<u<1: p=tip9[i]*(1-u*u)+(E_+A([(i%3-1)*420,200,(i//3-1)*420]))*u*u+[0,0,520*math.sin(u*3.14)]; fs.append((p,330,1.1,(i*5+fi)%16,0)); fs.append((p-(E_-tip9[i])*.05,220,.6,(i*3+fi)%16,0)); LT.append((p,.10,700))
                else:
                    f_=(1-(d_-2)/14); px,z=C.p(E_[None]); warp(ad,HT,px[0,0],px[0,1],C.k*(1500+3600*ez((d_-1)/8))/z[0],.2,1.8*f_**1.4,CY)
                    for i in range(16): a_9=i*2.4; p=E_+A([math.cos(a_9)*900*((i%5)/5+.3),300+math.sin(a_9)*500,-900+d_*(90+i*17)]); fs.append((p,360*f_+60,.7*f_,(i*3+fi)%16,0))
    if sc=='B4':        # 噛み砕いた瞬間
        px,z=C.p(HIT[None]); u=k/12; 
        if u<1: warp(ad,HT,px[0,0],px[0,1],C.k*(1500+3800*ez(u*1.4))/z[0],.3,2.2*(1-u)**1.2,CY); warp(ad,HT,px[0,0],px[0,1],C.k*(900+2400*ez(u*1.6))/z[0],1.4,2.*(1-u)**1.4,A([255,255,255.]))
        rr=300+3600*(1-math.exp(-k/7)); d=np.hypot(gp[...,0],gp[...,1]-L0); m=zg<=zb+1; ad+=(CY*(np.exp(-((d-rr)/(120+k*7))**2)*m*max(0,1-k/24)*1.1)[...,None])
    if sc=='B2': rr=200+3000*(1-math.exp(-max(0,k-15)/9)); d=np.hypot(gp[...,0],gp[...,1]-900); ad+=CY*(np.exp(-((d-rr)/170)**2)*(zg<=zb+1)*ez((k-15)/2)*max(0,1-(k-15)/26)*.6)[...,None]
    for p,s_,g_,c_,r_ in fs:
        uv,z=C.p(p[None]); 
        if z[0]<150: continue
        warp(ad,FF[(c_//4)*256:(c_//4+1)*256,(c_%4)*256:(c_%4+1)*256],uv[0,0],uv[0,1],s_*2.1*C.k/z[0],r_,g_,None,z[0],zb)
    im=im+ad; sm=cv2.resize(np.clip(ad*1.0+np.maximum(im-205,0)*.5+em*.35,0,700),(W//4,H//4),interpolation=cv2.INTER_AREA); im+=cv2.resize(cv2.GaussianBlur(sm,(0,0),6)*.40+cv2.GaussianBlur(sm,(0,0),26)*.30,(W,H),interpolation=cv2.INTER_LINEAR)
    if sc=='B4' and k<4: im=im*(1-(.55,.35,.15,.05)[k])+A([255,250,235.])*(.55,.35,.15,.05)[k]
    im*=(1-.34*(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/2)[...,None]; im=np.where(im>190,190+65*(1-np.exp(-(im-190)/65)),im)
    fd=min(1,(fi-(st['B1'] if sc[0]=='B' else 0)+1)/8 if sc in('A','B1') else 1, (NF-fi)/14, (st['B1']-fi)/7 if sc=='A' else 1); im*=fd
    im=cv2.resize(np.clip(im,0,255).astype(np.uint8),(1280,720),interpolation=cv2.INTER_AREA); return im
os.makedirs(S+'/act2',exist_ok=True)
for fi in (ONLY[a_::b_] if ONLY else range(a_,NF,b_)): cv2.imwrite(f'{S}/act2/{fi:04d}.png',frame(fi))
