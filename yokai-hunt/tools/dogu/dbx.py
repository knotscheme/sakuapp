import numpy as np, kaihatsu_head as KH
X=KH.head()[0]; T=KH.tris(X); print('横px / 正面からの幅px', list(range(30,150,10)))
for v in (450,470,490,510,530,550,570,590): print(v,[int(round((np.nanmean([KH.front(X,T,s*w*KH.Q,float(KH.fz(v))) for s in (1,-1)])-KH.YS)/KH.Q+KH.CXS)) for w in range(30,150,10)])
