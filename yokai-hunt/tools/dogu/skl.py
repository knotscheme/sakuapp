import cv2,numpy as np
L=[]
for n in('uragoromo','guren'):
    a=cv2.imread(f'art/rbx/{n}_extra_color.jpg'); h=a.shape[0]; L.append(cv2.resize(a[:int(h*.56) if n=='guren' else int(h*.78),:int(h*.52)],(840,1140)))
cv2.imwrite('/tmp/claude-0/s/610201669388/scratchpad/x.jpg',np.hstack(L))
