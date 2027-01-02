import sys; sys.path[:0]=['tools']; import body_base as B, numpy as np
from motion import *
R=Rig('hero'); print(R.M['L'].round(2).tolist(), R.wl, R.len); 
for n in ('HandL','ForearmL','UpperArmL','Chest','Head','Hips','HandR'): print(n,R.j[n])
G=B.rig()[5]; print({k:[np.round(x,1).tolist() for x in v] for k,v in G.J.items()} if hasattr(G,'J') else '')
