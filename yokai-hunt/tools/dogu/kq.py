import cv2,numpy as np,os
S=os.environ['S']; g=lambda a:(a[...,:3]*(a[...,3:]/255.)+134*(1-a[...,3:]/255.)).astype(np.uint8)
a=g(cv2.imread('art/rbx/ui/sword_kyubi.png',-1)); b=g(cv2.imread(S+'/sw_kyubi_z.png',-1)); w=1024
f=lambda i:cv2.resize(i,(w,int(i.shape[0]*w/i.shape[1])))
r=cv2.imread('art/raw/kyubi_sword.jpg'); t=cv2.imread(S+'/kyubi_saya.png')
cv2.imwrite(S+'/kq.jpg',np.hstack([np.vstack([r,f(t)]),np.vstack([f(a),b if 0 else cv2.resize(b,(w,r.shape[0]+256-f(a).shape[0]))])]))
