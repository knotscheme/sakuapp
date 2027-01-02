import os,sys,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=[S,'tools']; import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True)); old=b['V'].copy(); b['V']=B.head(b['V0'],b['F']); np.savez(S+'/body_rig.npz',**b)
from bv import shade; f=np.r_[b['F'][:,[0,1,2]],b['F'][:,[0,2,3]]].astype(np.int32); c=np.array([0,-25,835.])
cv2.imwrite(S+'/bald.jpg',np.hstack([shade(v,f,a,c,3.2,430,560,0) for v in (old,b['V']) for a in (-90,0)]))
