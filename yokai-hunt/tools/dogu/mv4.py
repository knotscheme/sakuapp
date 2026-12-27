import sys,os; sys.path[:0]=['tools',os.environ['S']]; import numpy as np,cv2, mv2
r=[]
for g in (0,-60,-100,60,120,180): r.append(mv2.view(g,420,420,2.6,(-np.sin(np.radians(g))*-1*0+ (A:=np.array([[np.cos(np.radians(g)),-np.sin(np.radians(g))]])@np.array([246,-38]))[0]),385))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(r[:3]),np.hstack(r[3:])]))
