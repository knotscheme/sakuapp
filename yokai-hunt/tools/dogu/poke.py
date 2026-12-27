# 腕の肌が袖の外へ出ていないか：袖に覆われているはずの肌の点が、どの向きからも見えるかを数える
import os,sys; S=os.environ['S']; cl=sys.argv[1:]; import kv; from kv import *
nm=k['names'][k['part']]; f=k['F']; sk=(nm=='skin')&(np.abs(V0[:,0])>80); hand=np.array([n[:-1] in B.FING or n.startswith(('Hand','Wrist')) for n in NM]); sk&=RW[:,hand].sum(1)<.35; fs=sk[f].all(1); print('肌の面',fs.sum())
for c in cl:
    sim=solve(c); o=[]
    for i in range(0,len(mv.A[c][0]),max(1,len(mv.A[c][0])//8)):
        X,w,s,D,P=pose(c,i); t=0
        for az in range(0,360,60):
            r=np.radians(az); R=np.array([[np.cos(r),-np.sin(r),0],[np.sin(r),np.cos(r),0],[0,0,1]]); q=(X-P['Hips'])@R.T; _,_,fi=raster(np.c_[250+q[:,0]*.6,250-q[:,2]*.6].astype(float),q[:,1].astype(float),F0,np.zeros((len(X),1)),500,500); t+=int(fs[fi[fi>=0]].sum())
        o.append(t)
    print(c,o)
