import sys,os,time; S=os.environ['S']; sys.path[:0]=[S,'tools']; import numpy as np, nanashi_shape as N; from dv import show; t=time.time()
V,F,g=N.hakama(); print(g,V.min(0),V.max(0)); np.savez(S+'/hk.npz',V=V,F=F); import cv2
D_=(88,90,92); show([(N.BV,N.BF,(150,176,208)),(V,F,D_),(V*[-1,1,1],F[:,::-1],D_)],S+'/dr.jpg',cz=330,sc=1.35,W=480,H=640,azs=(0,90,180))
fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg'); c=lambda im,cx,cy,k: cv2.resize(im[int(cy-237/k):int(cy+237/k),int(cx-178/k):int(cx+178/k)],(480,640),interpolation=cv2.INTER_CUBIC)
R=np.hstack([c(fr,384,645,1.),c(sb,308,737-330/1.332,1.332),c(sb,512+207,727-330/1.338,1.338)]); cv2.imwrite(S+'/cmp.jpg',np.vstack([R,cv2.imread(S+'/dr.jpg')]))
