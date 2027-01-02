$S/venv/bin/python -c "
import cv2,numpy as np,os,sys
S=os.environ['S'];n=sys.argv[1]
def f(p):
    a=cv2.imread(p,-1); k=a[...,3:]/255.; return (a[...,:3]*k+np.array([72,66,60])*(1-k)).astype(np.uint8)
a=f('art/rbx/ui/sword_%s.png'%n); b=f(S+'/sw_%s_z.png'%n); t=cv2.imread('art/rbx/sw_%s_color.png'%n)[:512]
cv2.imwrite(S+'/z.jpg',np.vstack([cv2.resize(a,(1300,520)),cv2.resize(b,(1300,1040)),cv2.resize(t,(1300,560))]))" $1
