import os,sys; sys.path.insert(0,os.environ['S']); import fcn; from fcn import *
q=5.2; W,H=860,1000; cz=770
def cr(im,k_,px,py): m=np.float32([[k_,0,W/2-px*k_],[0,k_,H/2-py*k_]]); return cv2.warpAffine(im,m,(W,H),flags=cv2.INTER_CUBIC)
a_=cr(cv2.imread('art/raw/hero_front.jpg'),q,384,975-cz); c_=cr(cv2.imread('art/raw/hero_sideback.jpg'),1.338*q,719,727-cz/1.338)
def g(im):
    im=im.copy()
    for z in range(680,871,10): y=int(H/2-(z-cz)*q); cv2.line(im,(0,y),(W,y),(200,160,60) if z%50 else (0,0,255),1); cv2.putText(im,str(z),(2,y-2),0,.5,(0,0,255),1)
    for u in range(-80,81,10): x=int(W/2+u*q); cv2.line(im,(x,0),(x,H),(200,160,60) if u else (0,0,255),1); cv2.putText(im,str(u),(x+2,12),0,.45,(0,0,255),1)
    return im
f=g if not os.environ.get('PL') else (lambda x:x)
cv2.imwrite(S+'/fk.jpg',np.hstack([f(a_),f(cv2.resize(new(0,cz,q*2,W*2,H*2),(W,H),interpolation=cv2.INTER_AREA))])); cv2.imwrite(S+'/bk.jpg',np.hstack([f(c_),f(cv2.resize(new(180,cz,q*2,W*2,H*2),(W,H),interpolation=cv2.INTER_AREA))]))
