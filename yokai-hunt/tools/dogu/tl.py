import sys,os,numpy as np; sys.path.insert(0,'tools')
import fox; from mob_shape import clean
f=os.environ['S']+'/mob_kitsune_hi.npz'; d={}; P=fox.build(1)
for nm,s,w in P: v,q=clean(*s.mesh(.5),60); d['v_'+nm],d['f_'+nm],d['w_'+nm]=v,q,w
d['names']=[p[0] for p in P]
np.savez(os.environ['S']+'/fxt.npz',**d)
