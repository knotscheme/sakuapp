import cv2,numpy as np,os,sys; S=os.environ['S']; fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg')
def crop(im,cx,z0,k,a0,a1,zl,zh,sc=4,sg=1):
    x0,x1=cx+a0/k,cx+a1/k; y0,y1=z0-zh/k,z0-zl/k; W,H=int((a1-a0)*sc),int((zh-zl)*sc); M=np.float32([[W/(x1-x0),0,-x0*W/(x1-x0)],[0,H/(y1-y0),-y0*H/(y1-y0)]]); o=cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_CUBIC)
    for a in range(int(np.ceil(a0/20)*20),int(a1),20): X=int((a-a0)*sc); cv2.line(o,(X,0),(X,H),(0,200,255) if a else (0,0,255),1); cv2.putText(o,str(a*sg),(X+2,12),0,.42,(255,0,0),1)
    for z in range(int(np.ceil(zl/20)*20),int(zh),20): Y=int((zh-z)*sc); cv2.line(o,(0,Y),(W,Y),(0,200,255),1); cv2.putText(o,str(z),(2,Y-2),0,.42,(255,0,0),1)
    return o
a=sys.argv; zl,zh,w,sc=float(a[1]),float(a[2]),float(a[3]),float(a[4])
v=dict(f=lambda:crop(fr,384,975,1,-w,w,zl,zh,sc),s=lambda:crop(sb,308,737,1.332,-w,w,zl,zh,sc),b=lambda:crop(sb,512+207,727,1.338,-w,w,zl,zh,sc,-1))
cv2.imwrite(S+'/gr.jpg',np.hstack([v[c]() for c in a[5]]))
