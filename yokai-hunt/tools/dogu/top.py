import json,struct,numpy as np
b=open('art/rbx/shishi.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bn=b[28+n:]
def acc(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC3':3,'VEC2':2,'VEC4':4}[a['type']]; t={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]; return np.frombuffer(bn,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
T=[];N=[];BN=[]
nm=[g['nodes'][i]['name'] for i in g['skins'][0]['joints']]
for m in g['meshes']:
    p=m['primitives'][0]; P=acc(p['attributes']['POSITION']).astype(float); I=acc(p['indices']).reshape(-1,3); T.append(P[I]); N+= [m['name']]*len(I); J=acc(p['attributes']['JOINTS_0']); W=acc(p['attributes']['WEIGHTS_0']); BN+=[nm[J[q,W[q].argmax()]] for q in I[:,0]]
T=np.concatenate(T); N=np.array(N); BN=np.array(BN)
def ray(o,d): # axis-aligned: returns all hits along d (axis,sign)
    ax,sg=d; u,v=[i for i in range(3) if i!=ax]; A,B,C=T[:,0],T[:,1],T[:,2]
    f=lambda a,b,p:(b[:,u]-a[:,u])*(p[v]-a[:,v])-(b[:,v]-a[:,v])*(p[u]-a[:,u])
    w0,w1,w2=f(B,C,o),f(C,A,o),f(A,B,o); s=w0+w1+w2; ok=((w0>=0)&(w1>=0)&(w2>=0)|(w0<=0)&(w1<=0)&(w2<=0))&(abs(s)>1e-12)
    h=(w0*A[:,ax]+w1*B[:,ax]+w2*C[:,ax])[ok]/s[ok]; k=np.where(ok)[0]; o_=np.argsort(-h*sg); return h[o_],k[o_]
if __name__=='__main__':
    for z in np.arange(-1.15,.85,.07):
        r=[]
        for x in (.0,.08,.16,.24,.32):
            h,k=ray([x,0,z],(1,1)); r.append(f'{h[0]:.2f}{BN[k[0]]}' if len(h) else '--')
        print(round(z,2),r)
    print('side')
    for z in (-.36,.40,.5):
        for y in np.arange(.15,1.7,.17):
            h,k=ray([0,y,z],(0,1)); print(z,round(y,2),[f'{h[0]:.2f}{BN[k[0]]}'] if len(h) else '--',end=' ')
        print()
