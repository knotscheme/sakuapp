# 使い方: full.py 向き(0/1/2) → その向きの 立体|設計図|重ね(緑=立体の輪郭)
import sys,os; sys.path.insert(0,'tools'); import yoko_view as v, yoko_sk as Y, cv2, numpy as np
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); D=os.environ['WORK']+'/'
v.calm(s); i=int(sys.argv[1]); y,c=((0,337),(90,672),(180,1016))[i]; k,w,h,cz=1.7,(860,560,860)[i],1580,452
a=s.shot(y,k,w,h,cz,aa=2); b=v.ref('yoko_sheet.jpg',Y.K,c,719-cz/Y.K,k,w,h); t=s.shot(y,k,w,h,cz,aa=1,bg=0,light=0); m=(cv2.GaussianBlur(t,(0,0),1).max(2)>4).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((7,7))); ov=b.copy(); cs,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); cv2.drawContours(ov,cs,-1,(0,220,0),2)
cv2.imwrite(D+f'full{i}.jpg',np.hstack([a,b,ov]))
