import os,sys,pickle; S=os.environ['S']; sys.path[:0]=[S,'tools']; import hasuji as Z, mv, numpy as np
R=mv.R
for tag in sys.argv[1:]:
    mv.A.update(pickle.load(open(f'{S}/{tag}.pkl','rb'))); print('##',tag)
    for c in ('slash1','slash2','slash3','heavy'):
        o=Z.track(c); T=np.array([x[3] for x in o]); v=np.gradient(T,axis=0); sp=np.linalg.norm(v,axis=1); L=[]
        for i,q in enumerate(mv.A[c][0]):
            if sp[i]<.35*sp.max() or q.get('pin',0)>.5: continue
            d,e=o[i][1],o[i][2]; w=v[i]-d*(v[i]@d); a=np.degrees(np.arctan2(w@np.cross(d,e),w@e)); _,U,_=R.base(q); t=[]
            for k in 'RL':
                g,dd,h=R.tgt(q,k)
                if h<.5: continue
                m=R.measure(k,U[k],np.asarray(g,float),dd,q['hv'+k],q['el'+k]); t.append(f"{k}:手首{m['dev']:.0f}/{m['flex']:.0f} ひねり{m['tw']:.0f} 離れ{np.linalg.norm(m['pull']):.0f}")
            L.append(f"{i}:ずれ{a:.0f} {' '.join(t)}")
        print(c,' | '.join(L))
