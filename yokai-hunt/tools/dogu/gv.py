import os,sys,json,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=[S,'tools']; from bv import shade; import body_base as B
V,F,uv,UV,W,H=B.rig(); G=json.load(open('art/base/grips.json')); f=np.r_[F[:,[0,1,2]],F[:,[0,2,3]]].astype(np.int32); A=np.array
def pose(g):
    X=V*0; done=np.zeros(len(V)); 
    for n in H.J:
        T,_=H.fk(n,g[n])
        for j in range(3): k=B.N_(f'{n}{j+1}L'); X+=W[:,k,None]*((V-H.J[n][j])@T[j][0].T+T[j][1]); done+=W[:,k]
    return X+(1-done)[:,None]*V
def cyl(a,b,t0,t1):
    th=np.linspace(0,2*np.pi,25)[:-1]; c=np.stack([a*np.cos(th),b*np.sin(th)],1); P=np.r_[np.c_[c,np.full(24,t0)],np.c_[c,np.full(24,t1)]]@B.M.T+B.CEN; q=[]
    for i in range(24): j=(i+1)%24; q+=[[i,j,24+j],[i,24+j,24+i]]
    return P,A(q)
k=(W[:,[B.N_(x+'L') for x in ('Hand','Wrist','FTwist','FTwB','FTwA')+tuple(B.FING)]].sum(1)>.5); ff=f[k[f].all(1)]; rows=[]
def view(X,ff,ex,az,el,c,sc=5.2,w=430,h=470):
    P,q=X,ff
    if ex: a,b=ex; P=np.r_[X,a]; q=np.r_[ff,b+len(X)]
    return shade(P,q.astype(np.int32),az,c,sc,w,h,el)
for n in sys.argv[1:] or ['relax','main','sup','saya']:
    X=pose(G[n]); ex=None if n=='relax' else cyl(*((7,9.4) if n!='saya' else (6.8,10.4)),-55,22 if n!='saya' else 40); c=B.CEN+A([0,0,-4]); rows.append(np.hstack([view(X,ff,ex,az,el,c) for az,el in((90,0),(0,0),(270,0),(0,75),(200,0))]))
cv2.imwrite(S+'/gv.jpg',np.vstack(rows))
