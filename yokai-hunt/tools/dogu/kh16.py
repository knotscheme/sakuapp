import cv2,numpy as np
im=cv2.imread('art/raw/kaihatsu_face_ref.png'); 
def grid(x0,x1,y0,y1,k):
    o=cv2.resize(im[y0:y1,x0:x1],None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC)
    for x in range(-(-x0//20)*20,x1,20): cv2.line(o,((x-x0)*k,0),((x-x0)*k,o.shape[0]),(0,200,0) if x%100 else (0,0,255),1); cv2.putText(o,str(x),((x-x0)*k+2,12),0,.4,(255,0,0),1)
    for y in range(-(-y0//20)*20,y1,20): cv2.line(o,(0,(y-y0)*k),(o.shape[1],(y-y0)*k),(0,200,0) if y%100 else (0,0,255),1); cv2.putText(o,str(y),(2,(y-y0)*k-2),0,.4,(255,0,0),1)
    return o
import os; cv2.imwrite(os.environ['S']+'/look8.jpg',np.hstack([grid(190,470,360,700,3),grid(720,1000,360,700,3)]))
