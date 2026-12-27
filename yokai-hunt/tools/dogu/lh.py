import sys,os,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=[S,'tools']
import nanashi_shape as N; from bv import shade
N.PARTS.clear(); N.build_head(); N.build_hair(loose=True); ps=N.PARTS; b=np.load(S+'/body_rig.npz'); f=np.r_[b['F'][:,[0,1,2]],b['F'][:,[0,2,3]]]
V=[b['V']]+[p['V'] for p in ps]; o=np.cumsum([0]+[len(v) for v in V]); F=np.concatenate([f]+[p['F']+o[i+1] for i,p in enumerate(ps)]).astype(np.int32); V=np.concatenate(V); print(len(F),sorted({p['w'] for p in ps}), V[len(b['V']):,2].min())
cv2.imwrite(S+'/lh.jpg',np.hstack([shade(V,F,a,np.array([0,-10,810.]),2.4,430,560,0) for a in (0,-90,180,-60)]))
