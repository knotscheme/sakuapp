import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from motion import *
R=Rig(sys.argv[1]); C=ALL[sys.argv[1]](); mk='L' if R.side>0 else 'R'
for n in sys.argv[2:]:
    S=C[n][0]
    for i in range(0,len(S),2 if len(S)<80 else 4):
        q=S[i]; o=''
        for k in (mk,'R' if mk=='L' else 'L'):
            if k!=mk and q['two']<.6: continue
            c,U,_=R.base(q); v=R.measure(k,U[k],q['grip'] if k==mk else q['grip']-q['dir']*R.gap,q['dir'],q['hv'+k],q['el'+k]); o+=f" {k} dev{v['dev']:.0f} flex{v['flex']:.0f} tw{v['tw']:.0f} |"
        print(n,i,(B:=q['dir']).round(2),(q['grip']-c).round(),o)
