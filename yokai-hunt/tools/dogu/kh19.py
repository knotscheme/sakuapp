# 襟まわり：横と正面を、全身の設定画と同じ縮尺で
from ks2 import *
p=(760,620); h=125; z=735; o=[ref(KM.SX,h,p,z),view(90,(0,0,z),h,p),ref(KM.CX,h,p,z),view(0,(0,0,z),h,p)]
m=(np.abs(o[1].astype(int)-200).max(2)>4).astype(np.uint8); q=o[0].copy(); cv2.drawContours(q,cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0],-1,(0,220,0),2)
cv2.imwrite(S+'/look8.jpg',np.vstack([np.hstack([o[0],o[1],q]),np.hstack([o[2],o[3],view(-40,(0,0,z),h,p)])]))
