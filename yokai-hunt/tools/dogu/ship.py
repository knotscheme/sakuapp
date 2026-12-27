# 出荷する glb そのものを、エンジンが出した骨の姿勢で動かして描く
import os,sys; S=os.environ['S']; f0=sys.argv[1]; src=open(S+'/glb.py').read().split("for f in ('hero'")[0]; exec(src)
sys.argv=['kv']; sys.path[:0]=[S,'tools']; import kv; from kv import *
j,acc=load(f'art/rbx/{f0}.glb'); sk=j['skins'][0]; nm=[j['nodes'][i]['name'] for i in sk['joints']]; ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
Vs,Fs,Us,Js,Ws=[],[],[],[],[]; o=0
for n in j['nodes']:
    if 'mesh' not in n: continue
    for p in j['meshes'][n['mesh']]['primitives']:
        A=p['attributes']; V=acc(A['POSITION']); Vs.append(V); Fs.append(acc(p['indices']).reshape(-1,3).astype(int)+o); u=acc(A['TEXCOORD_0']).copy(); mt=j['materials'][p['material']]['name']; T=2048
        u=np.c_[(u[:,0]%1)*T+(T if mt.startswith('extra') else 0),(u[:,1]%1)*T] if mt.startswith(('body','extra')) else np.tile([gx,900.],(len(V),1)); Us.append(u); Js.append(acc(A['JOINTS_0'])); Ws.append(acc(A['WEIGHTS_0'])); o+=len(V)
V,F,U,J_,W=map(np.concatenate,(Vs,Fs,Us,Js,Ws)); print(atl.shape,len(V)); L=np.einsum('kij,nj->nki',ibm,np.c_[V,np.ones(len(V))]) if 0 else None
r=[]
for l in open(S+'/pose.txt'):
    if not l.startswith('POSE'): continue
    _,c,b=l.split(' ',2); M={}
    for q in b.strip().split(';'):
        k_,v=q.split('='); v=[float(x) for x in v.split(',')]; m=np.eye(4); m[:3,:3]=np.array(v[3:]).reshape(3,3); m[:3,3]=np.array(v[:3])/3.2; M[k_]=m
    miss={n for i,n in enumerate(nm) if n not in M and (W[J_==i]>0).any()}; print("欠け",miss)
    X=np.zeros((len(V),3)); H4=np.c_[V,np.ones(len(V))]
    for a in range(4):
        T_=np.array([M.get(n,np.zeros((4,4)))@ibm[i] for i,n in enumerate(nm)])[J_[:,a]]; X+=W[:,a,None]*np.einsum('nij,nj->ni',T_,H4)[:,:3]
    P=np.c_[-X[:,0],X[:,2],X[:,1]]*905/1.70   # 画面用: x=体の左, 前=-y, 上=z
    print(c,P.min(0).round(),P.max(0).round())
    fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); _,iv2=np.unique(P.round(1),axis=0,return_inverse=True); iv2=iv2.ravel(); N=np.zeros((iv2.max()+1,3)); [np.add.at(N,iv2[F[:,t]],fn) for t in range(3)]; N=N[iv2]; N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9
    r.append(np.hstack([cv2.resize(draw(P.copy(),F,N,U,at2,az,440,.8*2,880,1120,6),(440,560),interpolation=cv2.INTER_AREA) for az in (0,45,90,180)]))
cv2.imwrite(S+'/ship.jpg',np.vstack(r))
