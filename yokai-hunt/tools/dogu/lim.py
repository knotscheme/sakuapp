import os,sys; S=os.environ['S']; import kv; from kv import *
c='run'; n=len(mv.A[c][0]); d=DG.Dangle(TB,B.J); down=np.array([0,0,-1.])
for i in range(3*n):
    w,s,D,P=body(c,i%n); d.step(D,P,1/30,vel=VEL['run'])
    if i>=2*n and i%2==0: print(i%n,*[f"{b}:{np.degrees(np.arccos(np.clip(DG.nz(d.x[b]-P[b])@down,-1,1))):.0f}" for b in ('SodeR','SodeWR','SodeTR','SodeER','FusaR')], 'fore',int(np.degrees(np.arccos(DG.nz(P['HandR']-P['ForearmR'])@down))))
