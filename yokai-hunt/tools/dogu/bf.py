import os,sys,numpy as np,cv2; S=os.environ['S']; sys.path.insert(0,S); from bv import shade
d=np.load(S+'/base_fit.npz'); V=d['V']; F=d['F']; f=np.r_[F[:,[0,1,2]],F[:,[0,2,3]]].astype(np.int32); h=np.load(S+'/hero_rig.npz'); 
cv2.imwrite(S+'/bv.jpg',np.hstack([shade(V,f,a,np.array([0,0,455.]),1.05,440,1000) for a in (0,40,90,180)]+[shade(h['P'].astype(float),h['F'].astype(np.int32),a,np.array([0,0,455.]),1.05,440,1000) for a in(0,90)]))
c=np.array([150,15,400.]); cv2.imwrite(S+'/hv.jpg',np.hstack([shade(V,f,a,np.array([0,-10,820.]),4,430,800) for a in (0,45,90)]+[shade(V,f,a,c,5,420,800) for a in(90,0,270,180)]))
