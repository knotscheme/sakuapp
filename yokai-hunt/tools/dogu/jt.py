import os,sys; S=os.environ['S']; import kv; from kv import *
d=DG.Dangle(TB,B.J); n=len(mv.A['run'][0]); np.set_printoptions(linewidth=200,suppress=True); print('n',n)
for i in range(60+n):
    w,s,D,P=body('run',i%n); h=P['Hips'].copy(); d.step(D,P,1/30)
    if i>=60: print(i%n,(P['HandL']-h).round().astype(int),(P['ForearmL']-h).round().astype(int),*[(d.x[q]-h).round().astype(int) for q in ('SodeL','SodeWL','SodeTL','FusaL')], 'roll',np.degrees(np.arccos(np.clip((np.trace(D['SodeL']@D['FTwAL'].T)-1)/2,-1,1))).round())
