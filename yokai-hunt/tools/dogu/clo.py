import os,sys; S=os.environ['S']; sys.path.insert(0,S); import fcn; from fcn import *
i=list(k['names']).index('cloth'); m=k['part']==i; uv=kuv[m]; x0,y0=uv.min(0).astype(int); x1,y1=uv.max(0).astype(int); cv2.imwrite(S+'/clo.jpg',atl[y0:y1,x0:x1]); print(x1-x0,y1-y0)
f=cv2.imread('art/raw/hero_front.jpg')[90:250,320:450]; cv2.imwrite(S+'/clo2.jpg',cv2.resize(f,None,fx=5,fy=5))
