import cv2,numpy as np
o=[]
for n,e in (('tata6','jpg'),('te6','jpg'),('nuno6','png')):
    a=cv2.imread(f'art/rbx/{n}_color.{e}',-1)
    if a.shape[2]==4: a=(a[...,:3]*(a[...,3:]/255.)+np.array([60,90,30])*(1-a[...,3:]/255.)).astype(np.uint8)
    o.append(cv2.resize(a,(700,1000)))
cv2.imwrite('/tmp/claude-0/s/610201669388/scratchpad/t.jpg',np.hstack(o))
