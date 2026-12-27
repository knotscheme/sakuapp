import os; from khv import *; import kaihatsu_head as KH
S=os.environ['S']; d=np.load(S+'/kh_x.npz'); X,F=d['X'],d['F']; hf=F[(X[F][:,:,2].min(1)>700)&(np.abs(X[F][:,:,0]).max(1)<90)]; f=KH.Face(); cv2.imwrite(S+'/look2.jpg',np.vstack([np.clip(f.im['f'][:,:680],0,255),np.clip(f.im['s'][:,680:1360],0,255)]))
cv2.imwrite(S+'/look.jpg',np.vstack([np.hstack([view2(X,hf,a,(0,-40,815),78,f,620) for a in q]) for q in ((0,35),(90,-60))]))
