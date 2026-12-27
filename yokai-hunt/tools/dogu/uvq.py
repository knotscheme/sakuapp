import body_base as B, numpy as np, cv2, os
P,F,uv,UV,W,names,g=B.load(); print(P.shape,F.shape,np.shape(uv),np.shape(UV),type(uv)); 
h=P[F][:,:,2].min(1)>738; U=np.asarray(UV); print(U.min(),U.max()); uu=np.asarray(uv); 
im=np.full((1000,1000,3),255,np.uint8)
q=(uu[U] if U.ndim==2 and U.dtype.kind=='i' else U if U.ndim==3 else uu[F])
for i,c in enumerate(q): cv2.polylines(im,[np.int32([[a*1000,(1-b)*1000] for a,b in c])],True,(0,0,220) if h[i] else (180,180,180))
cv2.imwrite(os.environ['S']+'/uv.png',im); k=np.load(os.environ['S']+'/common.npz'); print({n:k[n].shape for n in k.files})
