import cv2,numpy as np,sys
w,a,b,st=sys.argv[1],*map(int,sys.argv[2:5]); c=cv2.VideoCapture(f'/home/user/sakuapp/yokai-hunt/art/preview/{w}_motion.mp4'); n=int(c.get(7)); print(w,n); f=[]
for i in range(n):
    ok,im=c.read()
    if a<=i<b and (i-a)%st==0: cv2.putText(im,str(i),(540,34),0,.9,(120,255,120),2); f.append(cv2.resize(im[:,40:600],(280,320),interpolation=3))
while len(f)%8: f.append(f[0]*0)
cv2.imwrite(sys.argv[5],np.vstack([np.hstack(f[k:k+8]) for k in range(0,len(f),8)]))
