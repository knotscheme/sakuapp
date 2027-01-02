import sys; sys.path.insert(0,'tools'); import preview_mob as P, cv2, numpy as np
from concurrent.futures import ProcessPoolExecutor
Q=dict(claw=(0,6,11,14,17,19,21,26,34,42),snap=(0,6,10,13,16,18,20,23,28,38),tail=(0,6,11,15,18,20,22,25,31,42))
if __name__=='__main__':
    P.JA['kitsune']=2100; az=float(sys.argv[1]); rows=[]
    with ProcessPoolExecutor(3) as e:
        for c in sys.argv[2:]: r=np.hstack(list(e.map(P.draw,[('kitsune',c,i,az,330,330,0,(0,-150)) for i in Q[c]]))); cv2.putText(r,c,(8,24),0,.8,(255,255,255),2); rows+=[r[:,:1650],r[:,1650:]]
    cv2.imwrite(sys.argv[0][:-6]+'fs3.jpg',np.vstack(rows))
