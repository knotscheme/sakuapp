import os,sys; a=sys.argv[:]; sys.argv=['x','o']; exec(open(os.environ['S']+'/kd.py').read().split("if __name__")[0]); import pathlib
c,az,out=a[1],float(a[2]),a[3]; pathlib.Path(out).mkdir(exist_ok=True); s=solve(c); n=len(mv.A[c][0])
if c=='kaihatsu_run': ids=list(range(n))
else: ids=list(range(0,n,1))[:int(a[4]) if len(a)>4 else None]
for j,i in enumerate(ids): D,P,q=s[i]; X=skin(D,P); ks2.V,ks2.N,ks2.F,ks2.uv,ks2.tx=add(X,nrm(X),q); cv2.imwrite(f'{out}/{j:03d}.jpg',ks2.view(az,(P['Hips'][0],P['Hips'][1],470),440,(480,540),False))
