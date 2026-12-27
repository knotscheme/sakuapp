import numpy as np,cv2,sys
W=sys.argv[1]
for who,zs in (('hero',range(450,710,20)),('oni',range(440,720,20))):
    d=np.load(f'{W}/{who}_rig.npz'); P=d['P'];F=d['F'];Wt=d['W'];nm=list(d['names']); col={'Chest':(200,200,200),'Spine':(150,150,150),'Hips':(110,110,110),'UpperArm':(60,60,255),'Forearm':(60,220,60),'FTwist':(255,160,60),'Hand':(255,60,255)}
    C=np.zeros((len(P),3)); 
    for n,c in col.items():
        for j,m in enumerate(nm):
            if m.rstrip('LR')==n or m==n: C+=Wt[:,j,None]*np.array(c)
    T=P[F]; ims=[]
    for z in list(zs)[:12]:
        im=np.zeros((330,480,3),np.uint8); s=T[...,2]-z; k=np.flatnonzero((s.min(1)<0)&(s.max(1)>0))
        for t in k:
            pts=[];cs=[]
            for a,b in ((0,1),(1,2),(2,0)):
                if s[t,a]*s[t,b]<0: u=s[t,a]/(s[t,a]-s[t,b]); pts.append(T[t,a]*(1-u)+T[t,b]*u); cs.append(C[F[t,a]]*(1-u)+C[F[t,b]]*u)
            if len(pts)==2: q=[(int(240+p[0]*1.05),int(165+p[1]*1.05)) for p in pts]; cv2.line(im,q[0],q[1],tuple(float(x) for x in (cs[0]+cs[1])/2),1,cv2.LINE_AA)
        cv2.putText(im,f'{who} z{z}',(6,18),0,.5,(255,255,255),1); ims.append(im)
    cv2.imwrite(f'{W}/sec_{who}.jpg',np.vstack([np.hstack(ims[i:i+4]) for i in range(0,12,4)]))
