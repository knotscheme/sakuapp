import numpy as np, os; from sculpt import raster
z=np.load(os.environ['WORK']+'/kaihatsu_parts.npz'); n=list(z['names']); ids=[n.index(k) for k in('head','eye2')]; f=np.isin(z['fpart'],ids); F=z['F'][f]; V=z['V']; fp=z['fpart'][f]
uv=np.c_[(V[:,0]+13)*10,(790-V[:,2])*10]; _,a,fi=raster(uv.astype(float),V[:,1].astype(float),F.astype(np.int32),np.c_[V,z['uv']].astype(float),260,260)
for y in range(118,152,4): print(y,[(n[fp[fi[y,x]]][:4],round(a[y,x,1],1),*np.round(a[y,x,3:5]*2048).astype(int)) for x in (60,130,160,190,210)])
