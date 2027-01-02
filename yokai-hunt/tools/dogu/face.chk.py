# 顔が見えないか：全部の動きの数コマごとに、いろいろな角度から、顔（目・鼻・口の範囲）の肌が見える画素を数える
import os,sys,pickle; S=os.environ['S']; av=sys.argv[:]; sys.path[:0]=[S,'tools']
import nv; from nv import *
G=pickle.load(open(S+'/hero_all.pkl','rb')); names=sorted(G); a,b=int(av[1]),int(av[2]); names=names[a::b]
bi=k['part']==list(k['names']).index('skin'); R0=V0; face=bi&(R0[:,1]<-62)&(R0[:,2]>782)&(R0[:,2]<858); ff=face[F0].all(1); hd=(R0[:,2]>735)|np.isin(k['part'],[i for i,n in enumerate(k['names']) if n.startswith(('cloth','lock','kao'))]); fh=np.flatnonzero(hd[F0].any(1)); Fh=F0[fh]; isf=ff[fh]; W=H=170; sc=1.0; tot=0; out=[]
for c in names:
    n=len(G[c][0]); st=max(1,n//6)
    for i in range(0,n,st):
        X,w,s,D,P=pose(c,min(.999,i/n)); T=X[Fh]; NN=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); o=P['Head']+[0,0,30]; worst=0; wh=None
        hr=X
        for az in (-100,-60,-20,20,60,100):
            for el in (-30,10,45):
                r=np.radians(az); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); e=np.radians(el); Q=np.array([[1,0,0],[0,np.cos(e),-np.sin(e)],[0,np.sin(e),np.cos(e)]])@R; q=(X-o)@Q.T; u_=NN@Q[1]<=0; _,_,fid=raster(np.c_[W/2+q[:,0]*sc,H/2-q[:,2]*sc].astype(float),q[:,1].astype(float),Fh[u_].astype(np.int32),np.zeros((len(X),1)),W,H); v=isf[u_][fid[fid>=0]].sum()
                if v>worst: worst=v; wh=(az,el)
        if worst>15: out.append((int(worst),c,i,n,wh))
out.sort(reverse=True); [print('見',*o) for o in out[:12]]; print('済',len(names),'見えたコマ',len(out))
