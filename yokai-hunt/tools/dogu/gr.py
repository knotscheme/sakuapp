import cv2,sys,numpy as np
o=[cv2.imread(f) for f in sys.argv[2:]]; w=2
if len(o)%2: o.append(o[0]*0)
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(o[i:i+2]) for i in range(0,len(o),2)]))
