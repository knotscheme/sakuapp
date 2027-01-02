import cv2,os,numpy as np; S=os.environ['S']; os.chdir('/home/user/sakuapp/yokai-hunt')
fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg')
def c(im,x0,x1,y0,y1,h=620): q=im[int(y0):int(y1),int(x0):int(x1)]; k=h/q.shape[0]; return cv2.resize(q,None,fx=k,fy=k,interpolation=cv2.INTER_CUBIC)
f=lambda x0,x1,z0,z1: c(fr,x0+384,x1+384,975-z1,975-z0)
g=lambda u0,u1,z0,z1: c(sb,u0/1.332+308,u1/1.332+308,737-z1/1.332,737-z0/1.332)
b=lambda x0,x1,z0,z1: c(sb,719-x1/1.338,719-x0/1.338,727-z1/1.338,727-z0/1.338)
def lab(im,t): cv2.putText(im,t,(5,25),0,.8,(0,0,255),2); return im
cv2.imwrite(S+'/s1.jpg',np.hstack([lab(f(30,160,-10,120),'x30-160 z-10-120'),lab(g(-70,110,-10,120),'u-70-110'),lab(b(30,160,-10,120),'back')]))
cv2.imwrite(S+'/s2.jpg',np.hstack([lab(f(95,190,430,590),'x95-190 z430-590'),lab(g(20,110,430,590),'u20-110'),lab(b(95,190,430,590),'back'),lab(f(30,130,60,270),'z60-270'),lab(g(-30,95,60,270),''),lab(b(30,130,60,270),'')]))
