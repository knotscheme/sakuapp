import sys; sys.path.insert(0,'tools'); n=sys.argv[1]
import preview_mob as p, numpy as np, cv2, os
from concurrent.futures import ThreadPoolExecutor
S=os.environ['S']; p.load(n)
o=p.posed; p.posed=lambda n_,c,i: (lambda L:(L[0].copy(),L[1].copy()))(p.load(n_)) if REST else o(n_,c,i)
def go(az,H=620): return p.draw((n,'idle',5,az,H,H,0,(0,0)))
REST=True; A_=[go(a) for a in (0,90,180)]
REST=False; B_=[go(a) for a in (0,-40,60)]
s=cv2.imread(f'art/raw/{n}_sheet.jpg')
C=[cv2.resize(x,None,fx=2.6,fy=2.6)[k:k+620,500:1120] for x,k in zip([go(a,620) for a in (0,-45,90)],(120,)*3)]
REST=True; D_=[cv2.resize(go(a,1400)[a0:a0+520,440:960],(620,620)) for a,a0 in ((0,170),(60,170),(180,170))]
cv2.imwrite(S+'/z.jpg',np.vstack([np.hstack(A_),np.hstack(B_),np.hstack(D_)]))
