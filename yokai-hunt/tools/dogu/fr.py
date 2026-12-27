import cv2,sys,numpy as np
v=cv2.VideoCapture(sys.argv[1]); n=int(v.get(7)); f=v.get(5); print(n,f,n/f,v.get(3),v.get(4))
out=[]; K=20; idx=set(int(n*i/K) for i in range(K)); i=0
while True:
    ok,a=v.read()
    if not ok: break
    if i in idx:
        h,w=a.shape[:2]; a=cv2.resize(a,(640,int(640*h/w))); cv2.putText(a,f'{i/f:.1f}',(5,25),0,.8,(0,255,255),2); out.append(a)
    i+=1
r=[np.hstack(out[k:k+4]) for k in range(0,len(out)//4*4,4)]
cv2.imwrite(sys.argv[2]+'1.jpg',np.vstack(r[:3])); cv2.imwrite(sys.argv[2]+'2.jpg',np.vstack(r[3:]))
