from ks2 import *; import kaihatsu_head as KH
im=cv2.copyMakeBorder(cv2.imread('art/raw/kaihatsu_face_ref.png'),400,400,400,400,cv2.BORDER_REPLICATE); half=84; px=620; r=int(half/KH.Q); z=808; v=int(428-(z-814)/KH.Q)+400; u=int((-34-KH.YS)/KH.Q+KH.CXS)+400
g=cv2.resize(im[v-r:v+r,u-r:u+r],(px,px),interpolation=cv2.INTER_CUBIC); o=[g]
for a in (90,82,74,66,58):
    p=view(a,(0,-4,z),half,(px,px),False); cv2.putText(p,str(a),(20,50),0,1.4,(0,0,200),3); o.append(p)
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack(o[:3]),np.hstack(o[3:])]))
