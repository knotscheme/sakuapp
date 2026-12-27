import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from motion import *
for w in ('hero','oni'):
    R=Rig(w)
    for n,(S,lp,v) in ALL[w]().items():
        o={}
        for i,q in enumerate(S):
            D,Q=R.solve(q)
            for k in 'LR':
                m=nz(Q['Forearm'+k]-Q['UpperArm'+k]); t=np.degrees(twist(D['UpperArm'+k]@D['UTwA'+k].T,m)); up=np.degrees(np.arccos(np.clip(m@(D['Chest']@nz(R.j['Forearm'+k]-R.j['UpperArm'+k])),-1,1))); o.setdefault(k,[]).append((round(t),round(up)))
        print(w,n,{k:(max(x,key=lambda a:abs(a[0])),max(abs((x[i+1][0]-x[i][0]+180)%360-180) for i in range(len(x)-1)), x[::max(1,len(x)//9)]) for k,x in o.items()},flush=True)
