import cv2,numpy as np
f=cv2.imread('art/raw/kyubi_front.jpg'); s=cv2.imread('art/raw/kyubi_sideback.jpg'); p=cv2.imread('art/raw/kyubi_parts.jpg'); h=cv2.imread('art/raw/kyubi_head.jpg'); S='/tmp/claude-0/s/610201669388/scratchpad/'
def g(im,x0,y0,k,st):
    im=cv2.resize(im,None,fx=k,fy=k,interpolation=3)
    for v in range(0,int(im.shape[1]/k),st): cv2.line(im,(v*k,0),(v*k,im.shape[0]),(0,0,255) if (x0+v)%50==0 else (200,200,120),1); cv2.putText(im,str(x0+v),(v*k,10),0,.38,(0,0,255),1)
    for v in range(0,int(im.shape[0]/k),st): cv2.line(im,(0,v*k),(im.shape[1],v*k),(0,0,255) if (y0+v)%50==0 else (200,200,120),1); cv2.putText(im,str(y0+v),(0,v*k+10),0,.38,(0,0,255),1)
    return im
def pad(a,H): return np.vstack([a,np.zeros((H-a.shape[0],a.shape[1],3),np.uint8)])
a=g(p[650:890,40:370],40,650,4,10); cv2.imwrite(S+'c1.jpg',a)
a=[g(f[20:250,300:500],300,20,4,10),g(s[20:250,140:310],140,20,4,10),g(s[20:250,640:800],640,20,4,10)]; H=max(q.shape[0] for q in a); cv2.imwrite(S+'c2.jpg',np.hstack([pad(q,H) for q in a]))
a=[g(f[900:1010,220:330],220,900,5,10),g(s[900:1010,130:300],130,900,5,10),g(s[900:1010,580:670],580,900,5,10)]; H=max(q.shape[0] for q in a); cv2.imwrite(S+'c3.jpg',np.hstack([pad(q,H) for q in a]))
