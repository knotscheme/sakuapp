import sys; sys.path.insert(0,'.')
from motion import *
from anim import *
C=oni(); B=Body('oni'); R=B.R
for n in sys.argv[1:]:
    S=C[n][0]; print(n,C[n][2])
    for i,q in enumerate(S):
        if i%3 or not (n in ("idle","walk") or i<16 or 56<i<76): continue
        D,Pp=R.solve(q); m=R.measure('L',Pp['UpperArmL'],R.G,R.d,q['hvL'],q['elL']); hx=R.G-q['hip']
        # 足との近さ
        ax=R.G+R.d*np.linspace(0,612,40)[:,None]; leg=min(np.linalg.norm(ax[:,None]-(a+(b-a)*np.linspace(0,1,12)[:,None])[None],axis=2).min() for k in 'LR' for a,b in ((Pp['Thigh'+k],Pp['Shin'+k]),(Pp['Shin'+k],Pp['Foot'+k])))
        print(i,'g',hx.round(),R.G[2].round(),'d',R.d.round(2),'drag%.2f'%q['drag'],'dev%.0f flex%.0f tw%.0f leg%.0f'%(m['dev'],m['flex'],m['tw'],leg))
