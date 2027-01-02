import sys; sys.path.insert(0,'.')
from motion import *
C=oni(); B=Body('oni'); R=B.R
for n in C:
    S=C[n][0]; g=[]
    for q in S: R.solve(q); g.append(np.r_[R.G,R.d,R.G[2]+R.d[2]*430,q['hip']])
    g=A(g); print(n,len(S),C[n][2]); print(g[::max(1,len(g)//6)].round(2))
