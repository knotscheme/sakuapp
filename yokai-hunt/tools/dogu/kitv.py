import sys,cv2,numpy as np,os
r=[]
for n in sys.argv[1:]:
    a=cv2.imread('art/rbx/ui/hero_'+n+'.png',-1).astype(float); k=a[...,3:]/255; r.append(a[...,:3]*k+np.array([44,46,52])*(1-k))
m=4; r+= [r[0]*0]*(-len(r)%m); cv2.imwrite(os.environ['S']+'/kitv.jpg',np.vstack([np.hstack(r[i:i+m]) for i in range(0,len(r),m)]))
