from kh5 import *; Q=KH.Q; im=cv2.copyMakeBorder(cv2.imread(KH.ROOT+'/art/raw/kaihatsu_face_ref.png'),300,300,300,300,cv2.BORDER_REPLICATE); half=48; px=700; r=int(half/Q); z=842; v=int(428-(z-814)/Q)+300
f=im[v-r:v+r,int(KH.CXF)+300-r:int(KH.CXF)+300+r]; yc=-35; u=int((yc-KH.YS)/Q+KH.CXS)+300; g=im[v-r:v+r,u-r:u+r]; c=(0,yc,z); q=lambda i:cv2.resize(i,(px,px),interpolation=cv2.INTER_CUBIC)
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([q(f),q(g),render(35,c,half,px)]),np.hstack([render(0,c,half,px),render(90,c,half,px),render(-35,c,half,px)])]))
