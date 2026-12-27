from ks2 import *
im=cv2.imread(S+'/naname.png')[400:1700]; k=6.096; h=1300/2/k
zc=813.6-(1050-875)/k; p=view(36,(0,-32,zc),h,(924,1300),False)
q=np.radians(36); 
import kaihatsu_head as KH
# 絵の輪郭を、目の位置でそろえて重ねる
o=99.8+30*np.sin(q)*0; c=p.copy()
bg=(im.max(2)>200)&(cv2.cvtColor(im,cv2.COLOR_BGR2HSV)[...,1]<40)
ref=[int(np.flatnonzero(~bg[y,150:500])[0])+150 for y in range(430,850)]; m=np.abs(p.astype(int)-200).max(2)>4; mine=[int(np.flatnonzero(m[y])[0]) for y in range(430,850)]
d=int(np.median(np.array(mine)-ref)); print('ずれ',d,(np.array(mine)-ref-d)[::30])
for y,x in zip(range(430,850),ref): cv2.circle(c,(x+d,y),1,(0,0,255),-1)
cv2.imwrite(S+'/look.jpg',np.hstack([im,p,c]))
