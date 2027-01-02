import os,sys,pickle; S=os.environ['S']; sys.path[:0]=[S,'tools']; import mv, numpy as np; from anim import *
R=mv.R; mv.A.update(pickle.load(open(f'{S}/hw100.pkl','rb')))
for c,i,k in (('slash3',14,'R'),('slash3',16,'R'),('slash3',16,'L'),('slash1',10,'R'),('slash1',10,'L')):
    s=mv.A[c][0]; ha,hw=R.hasuji(s,False); q=s[i]; Cp,Us,_=R.base(q); U=Us[k]; C=q['Rc']; g,d,_=R.tgt(q,k); g=np.asarray(g,float); f=ha[i]; sg=1 if k=='L' else -1; l1,l2=R.len['UpperArm'+k]
    print(c,i,k,'U',((U-Cp)@C).round(),'g',((g-Cp)@C).round(), 'len',l1.round(),l2.round())
    for a in range(-180,180,30):
        Rw=R.hand(k,d,f); W0=g+Rw@R.wl; v=nz(W0-U); r=C@A([sg*.55,.40,-.75]); e1=nz(r-v*(r@v)); e2=np.cross(v,e1); el=np.cos(np.radians(a))*e1+np.sin(np.radians(a))*e2
        m=R.measure(k,U,g,d,f,el); E,W=ik(U,W0,l1,l2,el); u0=R.j['Forearm'+k]-R.j['UpperArm'+k]; h0=nz(np.cross(u0,R.j['Hand'+k]-R.j['Forearm'+k])); m_=(E-U)/l1; hs=swing(C@nz(u0),m_,C@h0); nn=nz(np.cross(E-U,W-E)); tu=np.degrees(np.arctan2(np.cross(hs,nn)@m_,hs@nn)); lo=((E+W)/2-Cp)@C/A([112*.9,112*.82,1e9]); l2_=(E-Cp)@C/A([112*.8,112*.7,1e9]); print(f"  肘{((E-U)@C).round()} dev{m['dev']:.0f} flex{m['flex']:.0f} tw{m['tw']:.0f} 上腕{tu:.0f} 胴{max(1-np.linalg.norm(lo[:2]),0):.2f}/{max(1-np.linalg.norm(l2_[:2]),0):.2f}")
