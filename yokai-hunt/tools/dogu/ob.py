import numpy as np, cv2, os, kaihatsu_head as KH, body_base as B
im=cv2.imread('/root/.claude/uploads/0490e32e-e176-596a-9828-f0858354a60c/a765e251-image.png'); f=im.shape[1]/924; print(im.shape,f)
im=cv2.resize(im,(924,int(im.shape[0]/f)),interpolation=cv2.INTER_AREA); cv2.imwrite(os.environ['WORK']+'/naname.png',im)
hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); bg=(im.max(2)>200)&(hsv[...,1]<40)
L={y:int(np.flatnonzero(~bg[y,150:500])[0])+150 for y in range(830,1262,12)}; print(L)
k=(1103-875)/37.4; z=lambda y:813.6-(y-875)/k
X0,FQ,_=KH.head(); X=KH.Hair().sink(X0); T=KH.tris(X)
fr=lambda x,q:KH.front(X,T,float(x),float(q))
ex=[float(KH.fx(p)) for p in (238.,416.)]; mx=[float(KH.fx(p)) for p in (248,408)]
P=[(ex[0],fr(ex[0],813.6-6),813.6,243),(ex[1],fr(ex[1],813.6-6),813.6,432),(mx[0],fr(mx[0],775),776,262),(mx[1],fr(mx[1],775),776,432),(0,fr(0,795),795,300)]
for a in (30,34,38,42):
    c,s=np.cos(np.radians(a)),np.sin(np.radians(a)); q=[x*c+y*s for x,y,_,_ in P]; u=[p/k for *_,p in P]; o=np.array(u)-q; print(a,'ずれ',np.round(o-o[:2].mean(),1),'基準',o[:2].mean().round(2))
    if a in(34,38):
        o0=o[:4].mean(); m=X[:,2]>745
        for y in range(842,1262,36):
            i=np.abs(X[:,2]-z(y))<2.2; i&=(X[:,1]<20)&(np.abs(X[:,0])<48); print('  z',round(z(y),1),'絵',round(L[min(L,key=lambda t:abs(t-y))]/k-o0,1),'今',round((X[i,0]*c+X[i,1]*s).min(),1))
