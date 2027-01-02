import cv2,numpy as np
f=cv2.imread('art/raw/kyubi_front.jpg'); s=cv2.imread('art/raw/kyubi_sideback.jpg'); S='/tmp/claude-0/s/610201669388/scratchpad/'
def g(im,x0,y0,k):
    im=cv2.resize(im,None,fx=k,fy=k,interpolation=3)
    for v in range(0,im.shape[1],int(50*k)): cv2.putText(im,str(x0+int(v/k)),(v,12),0,.4,(0,0,255),1); cv2.line(im,(v,14),(v,22),(0,0,255),1)
    for v in range(0,im.shape[0],int(50*k)): cv2.putText(im,str(y0+int(v/k)),(0,v+10),0,.4,(0,0,255),1)
    return im
cv2.imwrite(S+'b1.jpg',g(f[430:1024,150:620],150,430,2)); cv2.imwrite(S+'b2.jpg',g(s[430:1024,500:960],500,430,2)); cv2.imwrite(S+'b3.jpg',g(s[430:1024,100:420],100,430,2))
