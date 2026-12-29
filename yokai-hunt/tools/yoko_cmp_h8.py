# 八方向の設計図と並べる：h8.py 0|1 → 上=立体 下=設計図（向きごと）
import sys,os; sys.path.insert(0,'tools'); import yoko_view as v, cv2, numpy as np
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); D=os.environ['WORK']+'/'; R=cv2.imread('art/raw/yoko_head8.jpg'); g=R.max(2)<70
P=[(0,107.6,15,200),(30,281,202,374),(90,436.6,376,520),(135,595,520,668),(180,763,672,856),(225,937,858,1012),(270,1091,1012,1152),(330,1245,1154,1330)]; i=int(sys.argv[1]); Z=3.; k=Z/1.0685; W,H=600,798; o=[]
for y,c,a,b in P[i*4:i*4+4]:
    im=s.shot(y,k,W,H,905-(383-257)*1.0685,0,aa=2)
    if y%90: # 髪の両端をそろえる
        m=im.max(2)<75; f=lambda M,j,x0,x1:np.nonzero(M[j,x0:x1])[0][[0,-1]].mean()+x0; j=lambda q:int((q-250)*Z); d=np.mean([f(m,j(q),0,W) for q in (285,295,305)]); e=np.mean([f(g,q,a,b) for q in (285,295,305)]); c=e-(d-W/2)/Z
    r=cv2.warpAffine(R,np.float32([[Z,0,W/2-c*Z],[0,Z,-250*Z]]),(W,H),flags=cv2.INTER_CUBIC); q=np.arange(W)/Z+c-W/2/Z; r[:,(q<a-1)|(q>b)]=228; o.append(np.vstack([im,r]))
cv2.imwrite(D+f'h8_{i}.jpg',np.hstack(o))
