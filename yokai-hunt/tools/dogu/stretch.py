import sys; who=sys.argv[1]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); sys.argv=['x',who]
from preview_anim import *
from collections import Counter
st=ALL[who]()
el=lambda V:np.stack([np.linalg.norm(V[F[:,a]]-V[F[:,b]],axis=1) for a,b in((0,1),(1,2),(2,0))],1)
e0=el(P); tot=np.zeros(len(F),bool)
for n,(S,_,_) in st.items():
    w=0;c=0
    for i in np.linspace(0,len(S)-1,6).astype(int):
        e=el(pose_mesh(S[i])[0]); b=((e-e0)>25).any(1)&((e/(e0+1)).max(1)>2.5); c=max(c,b.sum()); tot|=b; w=max(w,(e-e0).max())
    print(n,'伸び最大',round(w),'px 裂け面',c)
print('合計',tot.sum(),'/',len(F))
k=Counter()
for f in np.where(tot)[0]: k[tuple(sorted({R.names[Wt[v].argmax()] for v in F[f]}))]+=1
print(k.most_common(14))
np.save(f'{WK}/bad_{who}.npy',np.where(tot)[0]); c=P[F[tot]].mean(1); print(np.percentile(np.abs(c[:,0]),[5,50,95]).round(),np.percentile(c[:,2],[5,50,95]).round())
