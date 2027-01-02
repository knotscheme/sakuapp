import numpy as np, kaihatsu_head as KH, sys
A=np.array; X=KH.head(); X=X[0] if isinstance(X,tuple) else X; h=KH.Hair()
V,F,P,D,N=KH.cap(h,X); nb,nq=120,54; g=lambda Q:Q[:-1].reshape(nb+1,nq,3); v,d,n=g(V),g(D),g(N); a=h.alpha(V[:-1],D[:-1],N[:-1]).reshape(nb+1,nq); sk=KH.skullR(X)(D[:-1]).reshape(nb+1,nq); r=np.linalg.norm(v-KH.C0,axis=-1); s=KH.C0+d*sk[...,None]
for c in range(-22,12,2):
    i=c%nb; j=np.flatnonzero(a[i]>.5)[-1]; print(c, j, 'edge',v[i,j].round(0),'gap',(r-sk)[i,j].round(1), 'up3',(r-sk)[i,max(j-3,0)].round(1),'skin',s[i,j].round(0), 'a', a[i,j-2:j+3].round(1))
