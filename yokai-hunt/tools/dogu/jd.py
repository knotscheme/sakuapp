# 1振りだけ作り、太刀ごとに 可動域の超過 と 起きた秒 を出す
import os,sys; os.environ['STY']=sys.argv[1]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import motion; from motion import *; import styles
B=Body('hero'); g0=B.arm(B.take('135_02',984,994,ref=990,mirror=True),[(0,(-6,-118,-152),(.02,-.76,.62),1)],.35)[-1]; g0=B.R.rest_pose(g0)
C=styles.styles(B,g0); R=B.R
for n,(S,lp,v) in C.items():
    if n.endswith('guard') and len(sys.argv)<3: continue
    R.bake(S,lp,**getattr(styles,'BAKE',{})); Q=[]; ev={}; J=[]; TU={}
    def up(k,x,i,lim):
        if x>lim: a=ev.setdefault(k,[0,[]]); a[0]=max(a[0],x); a[1].append(i)
    for i,p in enumerate(S):
        R.mem={} if i==0 else R.mem; D,P=R.solve(p); J.append([P[b] for b in R.names if not b.startswith(('Cloth','Hair'))])
        for k in 'LR':
            sg=1 if k=='L' else -1; w=R.tgt(p,k)[2]
            m_=nz(P['Forearm'+k]-P['UpperArm'+k]); tu=np.degrees(twist(D['UpperArm'+k]@D['UTwA'+k].T,m_)); up('肩'+k,abs(tu),i,80); a=tu-TU.get(k,tu); up('肩急変'+k,abs((a+180)%360-180),i,28); TU[k]=tu
            fa=nz(P['Hand'+k]-P['Forearm'+k]); up('肘'+k,np.degrees(np.arccos(np.clip(m_@fa,-1,1))),i,146)
            if w>.99:
                X_=D['Hand'+k]@R.M[k]; fx=np.degrees(np.arctan2(fa@X_[:,0],fa@X_[:,1])); dv=np.degrees(np.arcsin(np.clip(fa@X_[:,2],-1,1)))-29; up('手首曲'+k,abs(fx)-55,i,0); up('手首横'+k,max(dv-40,-dv-38),i,0)
                q=np.cross(P['Forearm'+k]-P['UpperArm'+k],fa)
                if np.linalg.norm(q)>.35*R.len['UpperArm'+k][0]: q=nz(q)*sg; pp=X_[:,0]-fa*(X_[:,0]@fa); up('ひねり'+k,abs(np.degrees(np.arctan2(np.cross(q,pp)@fa,q@pp)))-100,i,0)
    J=np.array(J); a=np.linalg.norm(np.diff(J,2,axis=0),axis=2).max(1)*SK['hero']['H']*100
    for i,x in enumerate(a): up('急変',x,i+1,28)
    print(n.ljust(16),f'{len(S)/30:.2f}s','  '.join(f"{k} {a:.0f}@{b[0]/30:.2f}-{b[-1]/30:.2f}" for k,(a,b) in ev.items()) or '○')
