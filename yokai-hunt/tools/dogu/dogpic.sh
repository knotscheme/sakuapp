bash $S/npc.sh shiro > $S/n_shiro.log 2>&1; grep -a "NG\|不合格" $S/n_shiro.log
$S/venv/bin/python -c "
import cv2,numpy as np
S='$S'
a=cv2.imread(S+'/clay_shiro.jpg')[200:]; b=cv2.imread(S+'/tex_shiro.jpg')[120:]; I=[cv2.resize(i,None,fx=1600/i.shape[1],fy=1600/i.shape[1]) for i in (a,b)]; m=cv2.imread(S+'/mobsheet_shiro.jpg'); I+=[cv2.resize(np.hstack([m[270*r:270*r+270,270*k:270*k+270] for r,k in ((1,1),(1,4),(2,0),(2,3),(3,3),(4,3))]),(1600,267))]
cv2.imwrite(S+'/t.jpg',np.vstack(I))"
