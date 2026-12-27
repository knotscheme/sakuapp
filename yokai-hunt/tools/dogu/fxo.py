import numpy as np,cv2,os
S=os.environ['S']; d=np.load(S+'/mob_kitsune_hi.npz',allow_pickle=True); 0 and print({k:d[k].shape for k in d.files})
im=cv2.imread('/home/user/sakuapp/yokai-hunt/art/raw/kitsune_sheet.jpg'); K=3; im=cv2.resize(im,None,fx=K,fy=K,interpolation=cv2.INTER_CUBIC)
u=2.66
L=[(d['v_'+n],d['f_'+n]) for n in d['names'] if n[:4] in('Body','Tail')]; b=0; F=[]
for v,f in L: F.append(f+b); b+=len(v)
V=np.vstack([v for v,_ in L]); F=np.vstack(F)[::2]
def ov(h,cx,gy):
    p=np.c_[cx*K+h*K/u,(gy-V[:,2]/u)*K]; m=np.zeros(im.shape[:2],np.uint8); q=np.round(p*4).astype(np.int32)
    for t in F[::1]: cv2.fillConvexPoly(m,q[t],255,shift=2)
    c,_=cv2.findContours(m,cv2.RETR_LIST,cv2.CHAIN_APPROX_NONE); c=[k for k in c if len(k)>60]; cv2.drawContours(im,c,-1,(0,0,255),2)
ov(V[:,1],482,592); ov(-V[:,0],166,597); ov(V[:,0],857,592)
cv2.imwrite(S+'/fxo.jpg',cv2.resize(im[660:1820],None,fx=.6,fy=.6))
