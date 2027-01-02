import sys,cv2,numpy as np
S='/tmp/claude-0/s/610201669388/scratchpad/'; n=sys.argv[3:]; c=int(sys.argv[2]); I=[cv2.resize(cv2.imread(S+k),(900,510)) for k in n]
while len(I)%c: I.append(I[0]*0)
cv2.imwrite(S+sys.argv[1],np.vstack([np.hstack(I[i:i+c]) for i in range(0,len(I),c)]))
