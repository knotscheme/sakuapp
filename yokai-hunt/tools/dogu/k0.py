import sys; sys.path.insert(0,'tools')
from skeleton import SK
for n,(p,a,b) in SK['hero']['bones'].items(): print(n,p,[round(v,1) for v in a],[round(v,1) for v in b],end=' | ')
print(SK['hero'].get('H'),SK['hero'].get('wrist'))
import cv2,numpy as np
f=cv2.imread('art/raw/kyubi_front.jpg'); s=cv2.imread('art/raw/kyubi_sideback.jpg'); print(f.shape,s.shape,cv2.imread('art/tex/hero_color.jpg').shape)
S='/tmp/claude-0/s/610201669388/scratchpad/'
cv2.imwrite(S+'a1.jpg',cv2.resize(f[0:560,80:690],None,fx=2,fy=2,interpolation=3)); cv2.imwrite(S+'a2.jpg',cv2.resize(s[0:560,450:1010],None,fx=2,fy=2,interpolation=3)); cv2.imwrite(S+'a3.jpg',cv2.resize(s[0:560,60:450],None,fx=2.4,fy=2.4,interpolation=3))
