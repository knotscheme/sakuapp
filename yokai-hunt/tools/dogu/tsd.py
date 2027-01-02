import sys,os,pickle,time; sys.path[:0]=['tools']; import numpy as np, drape as D; S=os.environ['S']; t=time.time()
b=np.load(S+'/body_rig.npz'); F=b['F']; f=np.r_[F[:,[0,1,2]],F[:,[0,2,3]]].astype(int); V=b['V']
s=D.Dist(V,f,(-200,-130,-10),(200,120,920),3.); pickle.dump(s,open(S+'/bodysd.pkl','wb')); print(time.time()-t, s.d.shape, s.at(np.array([[0,-10,600.],[0,-100,600],[70,0,300],[0,0,100]])), np.abs(s.at(V)).max(), np.abs(s.at(V)).mean())
