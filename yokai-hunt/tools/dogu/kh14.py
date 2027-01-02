import sys; from ks2 import *; import kaihatsu_head as KH
im=cv2.copyMakeBorder(cv2.imread('art/raw/kaihatsu_face_ref.png'),300,300,300,300,cv2.BORDER_REPLICATE); half=62; px=760; r=int(half/KH.Q); z=828; v=int(428-(z-814)/KH.Q)+300; yc=-30; u=int((yc-KH.YS)/KH.Q+KH.CXS)+300; q=lambda i:cv2.resize(i,(px,px),interpolation=cv2.INTER_CUBIC)
g=q(im[v-r:v+r,u-r:u+r]); f=q(im[v-r:v+r,int(KH.CXF)+300-r:int(KH.CXF)+300+r]); w=lambda a:view(a,(0,0,z),half,(px,px),False); p=w(90); m=(np.abs(p.astype(int)-200).max(2)>4).astype(np.uint8); o=g.copy(); cv2.drawContours(o,cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],-1,(0,220,0),2)
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([g,p,o]),np.hstack([f,w(0),w(50)])]))
