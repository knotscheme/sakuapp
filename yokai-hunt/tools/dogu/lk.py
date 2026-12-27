import cv2,numpy as np
o=[]
for n in('hero_pc_kaihatsu','hero_mumei_shogatsu','sword_pc','sword_hyoka'):
    i=cv2.imread(f'art/rbx/ui/{n}.png',-1).astype(float); a=i[...,3:]/255; i=i[...,:3]*a+np.array([40,34,30])*(1-a); o.append(cv2.resize(i,(640,720) if 'hero' in n else (640,256)))
cv2.imwrite('/tmp/claude-0/s/610201669388/scratchpad/look.jpg',np.vstack([np.hstack(o[:2]),np.hstack(o[2:])]))
