import sys; a_=sys.argv[1:]; sys.argv=['x','honeonna','0','1','o']; S='/tmp/claude-0/s/610201669388/scratchpad'; sys.path[:0]=[S,'tools']
import fv,cv2,numpy as np
r=[]
for a in a_[2:]:
    q=a.split(':'); fv.z0,fv.half=float(q[0]),float(q[1]); fv.n=a_[0]; r.append(fv.go(float(q[2]),q[3] if len(q)>3 else None,int(q[4]) if len(q)>4 else 0))
k=int(np.ceil(len(r)/3)); r+=[r[0]*0]*(k*3-len(r)); cv2.imwrite(a_[1],np.vstack([np.hstack(r[i*3:i*3+3]) for i in range(k)]))
