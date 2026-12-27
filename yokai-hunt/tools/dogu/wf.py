import sys; sys.path.insert(0,'.')
from motion import *
from anim import *
C=oni(); R=Body('oni').R
for n in ('sweep','slam'):
    for i,p in enumerate(C[n][0]):
        D,Q=R.solve(p); fa=nz(Q['HandL']-Q['ForearmL']); X_=D['HandL']@R.M['L']; fx=np.degrees(np.arctan2(fa@X_[:,0],fa@X_[:,1])); dv=np.degrees(np.arcsin(np.clip(fa@X_[:,2],-1,1)))-29; a=Q['ForearmL']-Q['UpperArmL']; m=np.cross(a,fa); tw=0; el=np.degrees(np.arccos(nz(a)@fa))
        if np.linalg.norm(m)>.35*R.len['UpperArmL'][0]: m=nz(m); pp=X_[:,0]-fa*(X_[:,0]@fa); tw=np.degrees(np.arctan2(np.cross(m,pp)@fa,m@pp))
        if n=='slam' and 8<i<19 or abs(fx)>61 or abs(tw)>104 or not -39<dv<41: print(n,i,'fx%.1f dv%.1f tw%.1f el%.0f'%(fx,dv,tw,el))
