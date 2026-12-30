# 斜めの設計図（art/raw/yoko_naname.jpg）と並べる：上=立体 中=設計図 下=設計図に立体の輪郭（緑）を重ねる → $WORK/naname.jpg
import sys,os; sys.path.insert(0,'tools'); import yoko_view as v, yoko_sk as Y, cv2, numpy as np
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R=cv2.imread('art/raw/yoko_naname.jpg'); Z=4.; q=1.45; W,H=640,880; o=[]
L=np.array([[-21.7,-40.7],[21.7,-40.7],[0,-61],[-13,-42],[13,-42]])      # 目・鼻・口の端（x, y）
P=[(0,20,[124,297,205,168,267]),(4,27,[110,281,179,151,247]),(5,37,[90,228,112,124,207]),(6,66,[None,156,54,None,150])]
for i,yaw,px in P:
    a=np.radians(yaw); X=L[:,0]*np.cos(a)+L[:,1]*np.sin(a); k=[j for j in range(5) if px[j] is not None]; c=np.mean([px[j]/3-X[j]*q for j in k]); print(i,yaw,[round(px[j]/3-X[j]*q-c,1) for j in k])
    cz=824.2-(125-127)/q; im=s.shot(yaw,q*Z,W,H,cz-0,(80-c)/q,aa=2); r=cv2.warpAffine(R[:,i*168:i*168+168],np.float32([[Z,0,W/2-80*Z],[0,Z,H/2-(180+125)*Z]]),(W,H),flags=cv2.INTER_CUBIC,borderValue=(228,)*3)
    g=cv2.Canny(cv2.GaussianBlur(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY),(0,0),2),25,60); ov=r.copy(); ov[g>0]=(0,230,0); o.append(np.vstack([im,r,ov]))
cv2.imwrite(os.environ['WORK']+'/naname.jpg',np.hstack(o))
