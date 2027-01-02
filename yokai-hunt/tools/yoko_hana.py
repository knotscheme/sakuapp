import sys,os; sys.path.insert(0,'tools')
import numpy as np,cv2,yoko_view as v,yoko_clay as C
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R=cv2.imread('art/raw/yoko_naname.jpg'); Z,W,H=9.,760,620; o=[]
for i,ox in ((0,70),(5,45),(6,40)):
    yaw,k,cx=C.cam(i,W,Z,ox); a=s.shot(yaw,k,W,H,C.zc(338),cx,aa=1); o.append(np.vstack([a,C.ref(R,i,W,H,Z,ox,338).astype(np.uint8)]))
cv2.imwrite(sys.argv[1],np.hstack(o))
