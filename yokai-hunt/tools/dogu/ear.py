import sys; sys.path.insert(0,'tools')
import nanashi_shape as M, numpy as np
V=M.BV
for z in range(770,880,8):
    k=(np.abs(V[:,2]-z)<4)&(V[:,0]>0); q=V[k]
    print(z,'xmax',q[:,0].max().round(1),'at y',q[q[:,0].argmax(),1].round(1),'| x at y:',{y:float(q[np.abs(q[:,1]-y)<5][:,0].max().round(1)) if (np.abs(q[:,1]-y)<5).any() else None for y in range(-60,45,10)})
