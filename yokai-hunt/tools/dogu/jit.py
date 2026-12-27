# 揺れの骨が細かく震えていないか：先の点の加速度の符号が毎コマ入れ替わる量
import os,sys; S=os.environ['S']; import kv; from kv import *
for c in ('idle','walk','run','guard'):
    d=DG.Dangle(TB,B.J); L={n:[] for n in TB}; n=len(mv.A[c][0])
    for i in range(90+60):
        w,s,D,P=body(c,i%n); h=P['Hips'].copy(); d.step(D,P,1/30)
        if i>=60: [L[q].append(d.x[q]-h) for q in TB]
    print(c,{q:round(float(np.abs(np.diff(np.array(L[q]),4,axis=0)).mean()),1) for q in ('SodeL','SodeR','SodeTL','SodeTR','FusaL','FusaR','Tare2L','Suzu')})
