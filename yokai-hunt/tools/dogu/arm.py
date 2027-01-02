# 腕の輪切りの太さが、元の形からどれだけ変わったか／肘の向きの急な回転
import sys; who=sys.argv[1]; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import preview_anim as V_; from preview_anim import *
st=ALL[who](); nm=R.names
def rings(k):
    o=[]
    for a,b,us in (('UpperArm','Forearm',(.35,.55,.75,.92)),('Forearm','Hand',(.08,.25,.45,.65,.85))):
        p,q=R.j[a+k],R.j[b+k]; ax=nz(q-p); L=np.linalg.norm(q-p); w=Wt[:,[nm.index(n+k) for n in ('UpperArm','UTwA','UTwB','Elbow','Forearm','FTwA','FTwB','FTwist')]].sum(1)>.5; t=(P-p)@ax/L; r=np.linalg.norm(P-p-np.outer(t*L,ax),axis=1)
        for u in us:
            i=np.flatnonzero(w&(abs(t-u)<.05)&(r<70)); o.append((a[:5]+str(u),i,a,b))
    return o
def dims(X,p,q):
    ax=nz(q-p); Y=X-X.mean(0); Y=Y-np.outer(Y@ax,ax); s=np.linalg.svd(Y,compute_uv=False)/len(Y)**.5; return s[:2]
RG={k:rings(k) for k in 'LR'}
for n,(S,lp,v) in st.items():
    worst={}; sw=0; E0=None
    for i,q in enumerate(S):
        D,Q=R.solve(q); V=np.zeros_like(P)
        for j,b in enumerate(nm):
            z=Wt[:,j]>0; V[z]+=Wt[z,j,None]*((P[z]-R.j[b])@D[b].T+Q[b])
        for k in 'LR':
            for l,ix,a,b in RG[k]:
                if len(ix)<6: continue
                d0=dims(P[ix],R.j[a+k],R.j[b+k]); d1=dims(V[ix],Q[a+k],Q[b+k]); x=d1/d0
                for y in (x[0],x[1]):
                    if l+k not in worst or abs(np.log(y))>abs(np.log(worst[l+k][0])): worst[l+k]=(y,i)
    print(who,n,' '.join(f'{k}:{v[0]:.2f}@{v[1]}' for k,v in worst.items() if not .85<v[0]<1.18),flush=True)
