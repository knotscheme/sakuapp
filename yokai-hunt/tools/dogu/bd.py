import sys,os,numpy as np; sys.path.insert(0,'tools')
import fox; from mob_shape import clean
f=os.environ['S']+'/mob_kitsune_hi.npz'; t=fox.tails; fox.tails=lambda *a:[]; P=fox.build(); o={'names':[p[0] for p in P]}
for nm,s,w in P: v,q=s if isinstance(s,tuple) else clean(*s.mesh(.5),60); o['v_'+nm],o['f_'+nm],o['w_'+nm]=v,q,-1. if w is None else w
np.savez(os.environ['S']+'/fxb.npz',**o)
