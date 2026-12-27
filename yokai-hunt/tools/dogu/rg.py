# 大きく： rg.py out clip:t:az:cx:cz:half …
import sys; sys.path.insert(0,'tools'); import preview_mob as P, numpy as np, cv2
from concurrent.futures import ProcessPoolExecutor
def one(a):
    c,t,az,cx,cz,h=a.split(':'); N,(lp,v),rt=P.info('airobo',c); i=min(N-1,round(float(t)*30)); G=1400; im=P.draw(('airobo',c,i,float(az),G,G,0,(0,0) if lp else tuple(rt[i]-rt[0]))); s=G/P.JA['airobo']; h=float(h)*s; y=G*.52-(float(cz)-P.JA['airobo']*.40)*s; x=G/2+float(cx)*s; return cv2.resize(im[int(max(0,y-h)):int(y+h),int(max(0,x-h)):int(x+h)],(620,620),interpolation=cv2.INTER_CUBIC)
if __name__=='__main__':
    with ProcessPoolExecutor(3) as e: L=list(e.map(one,sys.argv[2:]))
    cv2.imwrite(sys.argv[1],np.vstack([np.hstack(L[i:i+3]) for i in range(0,len(L),3)]))
