import os; from khv import *; import kaihatsu_head as KH
S=os.environ['S']; X,F,V=KH.head(); np.savez(S+'/kh_x.npz',X=X,F=F); hf=F[(X[F][:,:,2].min(1)>700)&(np.abs(X[F][:,:,0]).max(1)<90)]
a=view(X,hf,0,(0,0,815),85); b=view(X,hf,90,(0,-40,815),85); im=cv2.imread('art/raw/kaihatsu_face_ref.png'); im=cv2.copyMakeBorder(im,300,300,300,300,cv2.BORDER_REPLICATE)
def crop(cx,cz): h=85/KH.Q; y=428-(cz-814)/KH.Q; return cv2.resize(im[int(y-h)+300:int(y+h)+300,int(cx-h)+300:int(cx+h)+300],(760,760))
f=crop(KH.CXF,815); s=crop((-40-KH.YS)/KH.Q+KH.CXS,815)
def edge(r): return cv2.Canny(cv2.GaussianBlur(r,(5,5),0),30,80)>0
o1=f.copy(); o1[edge(a)]=(0,255,0); o2=s.copy(); o2[edge(b)]=(0,255,0)
cv2.imwrite(S+'/look.jpg',cv2.resize(np.vstack([np.hstack([a,o1]),np.hstack([b,o2])]),None,fx=.85,fy=.85,interpolation=cv2.INTER_AREA))
