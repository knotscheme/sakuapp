# 絵の中の点が、どの部品か: who.py clip:i:az:bone:scale x,y x,y ...
import os,sys; S=os.environ['S']; a_=sys.argv[1:]; import kv; from kv import *
c,i,az,b,sc=a_[0].split(':'); sc=float(sc); X,w,s,D,P=pose(c,float(i)); r=np.radians(float(az)); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); q=(X-P[b])@R.T
z,_,fi=raster(np.c_[220+q[:,0]*sc,280-q[:,2]*sc].astype(float),q[:,1].astype(float),F0,np.zeros((len(X),1)),440,560)
for t in a_[1:]:
    x,y=map(int,t.split(',')); L=[]
    for dx in (-3,0,3):
        f=fi[y,x+dx]; L.append((k['names'][k['fpart'][f]],V0[F0[f]].mean(0).round().tolist()) if f>=0 else None)
    print(t,L)
