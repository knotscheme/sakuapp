# 横顔どうし・正面どうしを、同じ枠・同じ縮尺で比べる（顔の前半分の拡大）
from ks2 import *; import kaihatsu_head as KH
im=cv2.copyMakeBorder(cv2.imread('art/raw/kaihatsu_face_ref.png'),400,400,400,400,cv2.BORDER_REPLICATE); half=48; px=640; r=int(half/KH.Q); z=795; v=int(428-(z-814)/KH.Q)+400
def sh(u): return cv2.resize(im[v-r:v+r,u-r:u+r],(px,px),interpolation=cv2.INTER_CUBIC)
yc=-62; vw=lambda a,c:view(a,c,half,(px,px),False)
s=sh(int((yc-KH.YS)/KH.Q+KH.CXS)+400); p=vw(90,(0,yc+30,z)); m=(np.abs(p.astype(int)-200).max(2)>4).astype(np.uint8); o=s.copy(); cv2.drawContours(o,cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],-1,(0,220,0),2)
W=lambda a:view(a,(0,-4,800),88,(px,px),False); r=int(88/KH.Q); v=int(428-(800-814)/KH.Q)+400; s2=sh(int((-34-KH.YS)/KH.Q+KH.CXS)+400); s3=sh(int(KH.CXB)+400); q=lambda a:vw(a,(0,-32,z))
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([s,p,o]),np.hstack([q(0),q(35),q(62)]),np.hstack([s2,W(90),W(140)]),np.hstack([s3,W(180),W(-90)])]))
