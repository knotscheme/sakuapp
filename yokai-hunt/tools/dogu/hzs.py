# 全部の太刀の、刃筋のずれと腕の無理のまとめ
import os,sys; S=os.environ['S']; sys.path[:0]=[S,'tools']; import mv, numpy as np, body_base as B
R=mv.R
for c,(P,l,_) in mv.A.items():
    ha,hw=R.hasuji(P,l); i_=np.flatnonzero(hw>.5)
    if not len(i_): continue
    o=[]; bad=[]
    for i in i_:
        q=P[i]; R.solve(q); d=B.nz(R.d); e=B.nz(R.f-d*(R.f@d)); o.append(np.degrees(np.arccos(np.clip(e@ha[i],-1,1)))); _,U,_=R.base(q)
        for k in 'RL':
            g,dd,h=R.tgt(q,k)
            if h<.5 or q.get('lw',0)>0: continue
            m=R.measure(k,U[k],np.asarray(g,float),dd,q['hv'+k],q['el'+k])
            if abs(m['dev'])>48 or abs(m['tw'])>115 or np.linalg.norm(m['pull'])>6: bad.append(f"{i}{k} dev{m['dev']:.0f} tw{m['tw']:.0f} 離れ{np.linalg.norm(m['pull']):.0f}")
    print(f"{c:18s} 平均{np.mean(o):.0f} 最大{max(o):.0f}  ", np.round(o).astype(int).tolist(), bad)
