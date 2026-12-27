import numpy as np, cv2, os
W=os.environ['WORK']; im=cv2.imread(W+'/naname.png'); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); bg=(im.max(2)>185)&(h[...,1]<45); k=6.096; o0=(243/k+432/k)/2-0  # 目の真ん中(px/k)
z=np.load(W+'/kaihatsu_parts.npz'); n=list(z['names']); print(n); V=z['V'].copy(); c,s=np.cos(np.radians(36)),np.sin(np.radians(36))
E=np.concatenate([V[z['part']==n.index(e)] for e in ('eye0','eye1')]); so=(E[:,0]*c+E[:,1]*s).mean(); off=o0-so
for y in range(420,860,20):
    q=813.6-(y-875)/k; r=np.flatnonzero(~bg[y,60:800])+60; L=[]
    for g in ('hair','head'):
        ids=[i for i,m in enumerate(n) if g in m]; v=V[np.isin(z['part'],ids)]; m=np.abs(v[:,2]-q)<3; t=v[m,0]*c+v[m,1]*s; L.append((round(t.min(),1),round(t.max(),1)) if m.any() else None)
    print(round(q,1),'絵',round(r[0]/k-off,1),round(r[-1]/k-off,1),'髪',L[0],'頭',L[1])
