import sys,cv2,numpy as np
P=np.float32((.72,.83,.88))*255; o=[]
for f in sys.argv[3:]:
    a=cv2.imread(f,-1).astype(np.float32); k=a[...,3:]/255; o.append(cv2.resize(a[...,:3]*k+P*(1-k),(480,384),interpolation=cv2.INTER_AREA))
c=int(sys.argv[2])
while len(o)%c:o.append(np.zeros_like(o[0]))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(o[i:i+c]) for i in range(0,len(o),c)]))
