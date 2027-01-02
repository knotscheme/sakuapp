# 横どうし（上）・正面どうし・斜め。設定画と同じ、影の弱い見え方で
from ks2 import *; import kaihatsu_head as KH
im=cv2.copyMakeBorder(cv2.imread('art/raw/kaihatsu_face_ref.png'),400,400,400,400,cv2.BORDER_REPLICATE); half=52; px=800; r=int(half/KH.Q); z=798; v=int(428-(z-814)/KH.Q)+400
sh=lambda u:cv2.resize(im[v-r:v+r,u-r:u+r],(px,px),interpolation=cv2.INTER_CUBIC); w=lambda a,y=-32:view(a,(0,y,z),half,(px,px),False)
u=cv2.imread('/root/.claude/uploads/0490e32e-e176-596a-9828-f0858354a60c/1a76c196-image.png'); u=u[int(.36*u.shape[0]):]; u=cv2.resize(u,(px,int(u.shape[0]*px/u.shape[1])))[:px]
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([sh(int((-62-KH.YS)/KH.Q+KH.CXS)+400),w(90),sh(int(KH.CXF)+400)]),np.hstack([w(0),w(38),u])]))
