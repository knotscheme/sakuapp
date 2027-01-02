import os,sys,pickle; S=os.environ['S']; sys.path[:0]=[S,'tools']; import mv, numpy as np
R=mv.R; mv.A.update(pickle.load(open(f'{S}/hw100.pkl','rb')))
for c,ii in (('slash3',(12,13,14,15,16,17)),('slash1',(8,10,12)),('slash2',(8,9,10,11,12))):
    s=mv.A[c][0]; ha,hw=R.hasuji(s,False)
    for i in ii:
        q=s[i]; Cp,U,_=R.base(q); L=[]
        for k in 'RL':
            g,d,_=R.tgt(q,k); g=np.asarray(g,float); s0=R.ew; R.ew=1.1; f,e,J=R.cands(k,U[k],g,d,q['Rc'],Cp); a=f@ha[i]; o=np.argsort(-a)[:1]; b=J.argmin()
            m=R.measure(k,U[k],g,d,f[o[0]],e[o[0]]); C=q['Rc']; L.append(f"{k}: 刃筋の持ち方 J{J[o[0]]:.1f} dev{m['dev']:.0f} flex{m['flex']:.0f} tw{m['tw']:.0f} 肘{(e[o[0]]@C).round(1)} / 最小J{J[b]:.1f} ずれ{np.degrees(np.arccos(np.clip(a[b],-1,1))):.0f} 握り{((g-U[k])@C).round()} ")
        print(c,i,'w%.1f'%hw[i],'刀',(np.asarray(q['dir'])@q['Rc']).round(2),'刃',(ha[i]@q['Rc']).round(2),*L)
