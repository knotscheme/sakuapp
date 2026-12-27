# 顔だけ大きく：設定画／模型（正面・横顔ぜんぶ）
from kh5 import *; Q=KH.Q; im=cv2.imread(KH.ROOT+'/art/raw/kaihatsu_face_ref.png'); half=66; px=760; W=int(2*half/Q); R=[]
for az,cx,c in ((0,KH.CXF,(0,-20,806)),(90,KH.CXS+(-48+18)/Q,(0,-48,806))):
    cy=428-(c[2]-814)/Q; h=W//2; p=cv2.copyMakeBorder(im,400,400,400,400,cv2.BORDER_REPLICATE); x,y=int(cx)+400,int(cy)+400; a=cv2.resize(p[y-h:y+h,x-h:x+h],(px,px),interpolation=cv2.INTER_CUBIC); b=render(az,c,half,px); R.append(np.hstack([a,b]))
cv2.imwrite(S+'/look.jpg',np.vstack(R))
