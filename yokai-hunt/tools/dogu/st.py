import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from preview_mob import *
from mob_rig import skel
for n,cl in dict(katashiro=['die'],gaki=['leap','eat','run'],kamaitachi=['walk','run','slash','whirl','die']).items():
    P,N,F,U,W,tex,nm,an,J=load(n); names=list(skel(n)[0]); E=np.unique(np.sort(np.r_[F[:,:2],F[:,1:],F[:,[0,2]]],axis=1),axis=0); L0=np.linalg.norm(P[E[:,0]]-P[E[:,1]],axis=1)
    for c in cl:
        best=np.zeros(len(E)); 
        for i in range(0,len(an[c+'_R']),2): V,_=posed(n,c,i); best=np.maximum(best,np.linalg.norm(V[E[:,0]]-V[E[:,1]],axis=1)-L0)
        o=np.argsort(-best)[:60]; from collections import Counter; k=Counter()
        for q in o: a,b=E[q]; k[(tuple(sorted({names[W[a].argmax()],names[W[b].argmax()]})),tuple((P[a]//40*40).astype(int)))]+=1
        print(n,c,best[o[0]].round(),k.most_common(4))
    if n=='katashiro': cv2.imwrite(f'{WK}/kh.jpg',np.hstack([draw((n,'idle',0,a,1000,1000,0,(0,0)))[60:460,300:700] for a in (0,-50,-90)]))
