import os,sys; S=os.environ['S']; sys.path[:0]=[S,'tools']; import look,cv2,numpy as np; from look import view,P
p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune'); ks=list(P.skel('kitsune')[0]); w=(Wt[:,ks.index('EarL')]+Wt[:,ks.index('EarR')])>.5
o=[]
for i in (0,34):
    V,_=P.posed('kitsune','howl',i); h=V[w].mean(0); o.append(np.hstack([view('howl',i,az,el,460,520,2.3,(h[0]+dx,h[1],h[2]-20),1e7) for az,el,dx in ((-60,5,0),(0,5,0),(-90,3,0),(150,15,0))]))
cv2.imwrite(S+'/er.jpg',np.vstack(o))
