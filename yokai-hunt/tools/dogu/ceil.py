# 各ボスの居場所で、頭上に何mの空きがあるか
import json,struct,numpy as np,math,sys
S='/tmp/claude-0/s/610201669388/scratchpad'
def glb(f):
    b=open(f,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+l]); B=b[28+l:]; o={}
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC3':3,'VEC2':2,'VEC4':4}[a['type']]; t={5123:'<u2',5125:'<u4',5126:'<f4',5121:'u1'}[a['componentType']]
        return np.frombuffer(B,t,a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    for nd in g['nodes']:
        if 'mesh' not in nd: continue
        for p in g['meshes'][nd['mesh']]['primitives']: o.setdefault(nd['name'],[]).append((acc(p['attributes']['POSITION']).astype(float),acc(p['indices']).reshape(-1,3).astype(int),nd))
    return o
for n,pts in {2:[],3:[],4:[(0,40),(4,36),(-6,46),(0,48),(0,30),(0,150),(6,146),(-6,156),(8,150),(0,160),(0,140),(0,82)]}.items():
    if not pts: continue
    d=json.load(open(f'{S}/tj/Stage{n}.json')); G=glb(f'art/rbx/stage{n}.glb'); k=list(G)[0]; print(n,len(G),k,G[k][0][0].min(0),G[k][0][0].max(0),d['mesh'].get(k))
    T=[]
    for q in d['list']:
        for m in d['set'].get(q[0],[q[0]]):
            for V,F,nd in G.get(m,[]):
                P=np.stack([-V[:,0],V[:,2]*1,V[:,1]],1) if 0 else np.stack([-V[:,0],-V[:,2],V[:,1]],1)
                P=P*q[6]+0; b=d['mesh'][m]; T.append((m,q,P,F,b))
    m,q,P,F,b=T[0]; print(m,q,b,P.min(0),P.max(0))
    json.dump(0,open(S+'/x.json','w'))
