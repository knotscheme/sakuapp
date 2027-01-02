# 開発者の姿絵と、パソコンの絵（背景なし）: python tools/pc_card.py → art/rbx/ui/hero_pc_kaihatsu.png, sword_pc.png
import os,sys; S=os.environ['S']; sys.path[:0]=[S,'tools']; sys.argv=['x']
import numpy as np,cv2,kd,pv
ks=kd.ks2
def cut(f,W,H): # 明るい地と暗い地で撮り、差から透け具合を出す
    a,b=[f(g).astype(np.float32) for g in(235.,20.)]; al=np.clip(1-(a-b).mean(2)/215.,0,1); c=np.clip((a-235*(1-al[...,None]))/np.maximum(al[...,None],.02),0,255)*al[...,None]
    c=cv2.resize(c,(W,H),interpolation=cv2.INTER_AREA); al=cv2.resize(al,(W,H),interpolation=cv2.INTER_AREA); return np.dstack([np.clip(c/np.maximum(al[...,None],.01),0,255),al*255]).astype(np.uint8)
D,P,q=kd.solve('pc_guard')[0]; X=kd.skin(D,P); ks.V,ks.N,ks.F,ks.uv,ks.tx=kd.add(X,kd.nrm(X),q); h=(P['Hips'][0],P['Hips'][1],470)
cv2.imwrite('art/rbx/ui/hero_pc_kaihatsu.png',cut(lambda g:ks.view(28.,h,500.,(1280,1440),False,bg=g),640,720))
def lap(g):
    im=pv.draw(np.radians(112),-32,24,(2400,1600),.36); return np.where((np.abs(im.astype(int)-205).max(2)<1)[...,None],g,im)
i=cut(lap,1000,400); y,x=np.nonzero(i[...,3]>9); k=min(960/(x.max()-x.min()),380/(y.max()-y.min())); c=i[y.min():y.max(),x.min():x.max()]
o=np.zeros((400,1000,4),np.uint8); c=cv2.resize(c,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)[:400,:1000]; t,l=(400-c.shape[0])//2,(1000-c.shape[1])//2; o[t:t+c.shape[0],l:l+c.shape[1]]=c; cv2.imwrite('art/rbx/ui/sword_pc.png',o)
