import sys,os; sys.path.insert(0,'tools'); import numpy as np,cv2; import preview_mob as P
L=[('idle',0,0,(0,0)),('idle',0,-40,(0,0)),('idle',0,-90,(0,0)),('idle',0,180,(0,0))] if len(sys.argv)<2 else [(sys.argv[1],int(i),float(sys.argv[2]),(0,0)) for i in sys.argv[3:]]
im=[P.draw(('kitsune',c,i,a,760,620,0.,at)) for c,i,a,at in L]
im=[x[0] if isinstance(x,tuple) else x for x in im]
r=[np.hstack(im[i:i+2]) for i in range(0,len(im),2)]; cv2.imwrite(os.environ['S']+'/fv.jpg',np.clip(np.vstack(r),0,255).astype(np.uint8))
A=cv2.imread(os.environ['S']+'/fv.jpg'); B=cv2.imread('art/raw/kitsune_sheet.jpg'); B=cv2.resize(B,(A.shape[1],int(768*A.shape[1]/1024))); cv2.imwrite(os.environ['S']+'/fvs.jpg',np.vstack([B[int(B.shape[0]*.25):int(B.shape[0]*.82)],A]))
