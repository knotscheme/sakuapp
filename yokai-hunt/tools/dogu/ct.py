import cv2,numpy as np,sys,os
S=os.environ['S']; I=[cv2.imread(f'{S}/clay_{n}.jpg') for n in sys.argv[1:]]; h=900; I=[cv2.resize(i,(int(i.shape[1]*h/i.shape[0]),h)) for i in I]; I=[i if k%1 else i for k,i in enumerate(I)]
w=max(i.shape[1] for i in I); I=[np.pad(i,((0,0),(0,w-i.shape[1]),(0,0))) for i in I]; cv2.imwrite(S+'/t.jpg',np.vstack(I[:3])); I[3:] and cv2.imwrite(S+'/t2.jpg',np.vstack(I[3:]))
