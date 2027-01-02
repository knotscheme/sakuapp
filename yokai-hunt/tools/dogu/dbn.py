import numpy as np, kaihatsu_head as KH, kaihatsu_shape as M
h=KH.Hair(); X=KH.head()[0]; X=h.sink(X)
for z in range(830,725,-7):
    i=np.abs(X[:,2]-z)<3.5; j=i&(np.abs(X[:,0])<8); e=h.ext(np.array([float(z)])); print(z,'髪の後ろ',round(float(e[3][0]),1),'右左',round(float(e[0][0]),1),'首の後ろ',X[j,1].max().round(1) if j.any() else None,'首の幅',np.abs(X[i&(X[:,1]>0)][:,0]).max().round(1) if (i&(X[:,1]>0)).any() else None)
