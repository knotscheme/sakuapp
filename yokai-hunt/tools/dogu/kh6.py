# 設定画と同じ縮尺で並べる：正面・横・後ろ
import os,sys; from kh5 import *; Q=KH.Q; im=cv2.imread(KH.ROOT+'/art/raw/kaihatsu_face_ref.png'); half=78; px=660; W=int(2*half/Q)
def ref(cx,cz=822):
    cy=428-(cz-814)/Q; h=W//2; p=cv2.copyMakeBorder(im,400,400,400,400,cv2.BORDER_REPLICATE); x,y=int(cx)+400,int(cy)+400; return cv2.resize(p[y-h:y+h,x-h:x+h],(px,px),interpolation=cv2.INTER_CUBIC)
R=[]
for az,cx,c in ((0,KH.CXF,(0,-20,822)),(90,KH.CXS+18/Q,(0,0,822)),(180,KH.CXB,(0,0,822))):
    a,b=ref(cx),render(az,c,half,px); m=(np.abs(b.astype(int)-200).max(2)>3).astype(np.uint8); cs=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0]; o=a.copy(); cv2.drawContours(o,cs,-1,(0,220,0),1); R.append(np.hstack([a,b,o]))
cv2.imwrite(S+'/look.jpg',cv2.resize(np.vstack(R),None,fx=.8,fy=.8,interpolation=cv2.INTER_AREA))
