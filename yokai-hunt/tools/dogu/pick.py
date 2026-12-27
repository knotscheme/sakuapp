import sys; who,n,i,az,bone,r=sys.argv[1:7]; pts=[tuple(map(int,a.split(','))) for a in sys.argv[7:]]; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import preview_anim as V_; from preview_anim import *
st=ALL[who](); q=st[n][0][int(i)]; az=int(az); r=int(r); big=2400
D,Q=R.solve(q); a=np.radians(az); Rz=A([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); el=np.radians(8); Rx=A([[1,0,0],[0,np.cos(el),-np.sin(el)],[0,np.sin(el),np.cos(el)]]); C=Rx@Rz
s=big/(1180 if who=='hero' else 1260); cz=400 if who=='hero' else 440
def cam(X): q_=(X-[*q['hip'][:2],cz])@C.T; f=3600/(3600+q_[:,1]); return np.stack([big/2+q_[:,0]*s*f,big*.52-q_[:,2]*s*f],1),q_[:,1]
c0=cam(Q[bone][None])[0][0].astype(int); V=pose_mesh(q)[0]; uv,z=cam(V); T=uv[F]; col=np.clip(tex,0,255)
for px in pts:
    p=c0-r+np.array(px)*2*r/420
    d=lambda a,b:(b[:,0]-a[:,0])*(p[1]-a[:,1])-(b[:,1]-a[:,1])*(p[0]-a[:,0])
    e=np.stack([d(T[:,1],T[:,2]),d(T[:,2],T[:,0]),d(T[:,0],T[:,1])],1); k=np.flatnonzero((e>=0).all(1)|(e<=0).all(1)); 
    if not len(k): print(px,'none'); continue
    b=e[k]/e[k].sum(1,keepdims=True); zz=(z[F[k]]*b).sum(1); j=np.nanargmin(zz); t=k[j]; u=(U[F[t]]*b[j][:,None]).sum(0); x=int(u[0]*2048); y=int((1-u[1])*2048); print(px,'tri',t,'rest',(P[F[t]]*b[j][:,None]).sum(0).round(),'uv px',x,y,'bgr',col[y,x].round(),[(V_.R.names[w],round(float(Wt[F[t][0],w]),2)) for w in np.argsort(-Wt[F[t][0]])[:3]], 'edge',[round(float(np.linalg.norm(P[F[t][a]]-P[F[t][a-1]])),1) for a in range(3)])
