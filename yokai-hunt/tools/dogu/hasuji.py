import sys,os; sys.path[:0]=[os.environ['S'],'tools']; import mv, numpy as np, body_base as B
wv=mv.wv
for y in np.linspace(wv[:,1].min(),wv[:,1].max(),9): k=abs(wv[:,1]-y)<12; s=wv[k]; print(round(y),len(s), s[:,0].min().round(1) if len(s) else 0, s[:,0].max().round(1) if len(s) else 0, 'thin at min/max', *[np.ptp(s[abs(s[:,0]-e)<1.2][:,2]).round(1) for e in ([s[:,0].min(),s[:,0].max()] if len(s) else [])])
def track(c):
    S_=mv.A[c][0]; o=[]
    for q in S_:
        D,P=mv.R.solve(q); d=B.nz(mv.R.d); e=B.nz(mv.R.f-d*(mv.R.f@d)); o.append((mv.R.G.copy(),d,e,mv.R.G+d*150,D['HandR'].copy()))
    return o
if __name__=='__main__':
    import pickle
    for p in ('slash','heavy',*[a for a in sys.argv[1:] if 0]): mv.A.update(pickle.load(open(f"{os.environ['S']}/hz_{p}.pkl",'rb')))
    for c in (sys.argv[1:] or [c for c in mv.A if any(t in c for t in ('slash','heavy','combo','ougi','cut','iai','dash'))]):
        o=track(c); T=np.array([x[3] for x in o]); v=np.gradient(T,axis=0); sp=np.linalg.norm(v,axis=1); r=[]
        for i in range(len(o)):
            d,e=o[i][1],o[i][2]; w=v[i]-d*(v[i]@d); n=np.cross(d,e); r.append(np.degrees(np.arctan2(w@n,w@e)))
        fast=sp>.35*sp.max(); print(c,len(o),'最速',int(sp.argmax()),'刃筋のずれ',[f'{i}:{r[i]:.0f}' for i in np.flatnonzero(fast)])
