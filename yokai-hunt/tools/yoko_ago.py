import sys,os; sys.path.insert(0,'tools')
import numpy as np,cv2,yoko_view as v,yoko_clay as C,yoko_sk as Y
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R=cv2.imread('art/raw/yoko_naname.jpg'); h=cv2.imread('art/raw/yoko_head.jpg'); Z,W,H=8.,760,520; o=[]
a=s.shot(0,Z/Y.Q,W,H,float(Y.HZ(350)),0,aa=1); r=cv2.warpAffine(h,np.float32([[Z,0,W/2-179.5*Z],[0,Z,H/2-350*Z]]),(W,H),flags=cv2.INTER_CUBIC); o.append(np.vstack([a,r]))
for i,ox in ((0,60),(5,40)):
    yaw,k,cx=C.cam(i,W,Z,ox); a=s.shot(yaw,k,W,H,C.zc(375),cx,aa=1); o.append(np.vstack([a,C.ref(R,i,W,H,Z,ox,375).astype(np.uint8)]))
cv2.imwrite(sys.argv[1],np.hstack(o))
