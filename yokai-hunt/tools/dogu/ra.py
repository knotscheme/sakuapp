# ra.py out clip az t t t ... 
import sys,os; sys.path.insert(0,'tools'); import preview_mob as P, numpy as np, cv2
from concurrent.futures import ProcessPoolExecutor
if __name__=='__main__':
    out,c,az=sys.argv[1],sys.argv[2],float(sys.argv[3]); N,(lp,v),rt=P.info('airobo',c); J=[('airobo',c,min(N-1,round(float(t)*30)),az,440,440,0,(0,0) if lp else tuple(rt[min(N-1,round(float(t)*30))]-rt[0])) for t in sys.argv[4:]]
    with ProcessPoolExecutor(3) as e: L=list(e.map(P.draw,J))
    cv2.imwrite(out,np.vstack([np.hstack(L[i:i+4]) for i in range(0,len(L),4)]))
