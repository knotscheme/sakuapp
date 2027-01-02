import json,struct,sys,numpy as np
def load(p):
    d=open(p,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; g=json.loads(d[20:20+n]); b=d[28+n:]
    def acc(i):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]
        return np.frombuffer(b,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
    for q in g['nodes']:
        if 'mesh' in q:
            for p_ in g['meshes'][q['mesh']]['primitives']: V=acc(p_['attributes']['POSITION']); yield q['name'],np.stack([V[:,0],-V[:,2],V[:,1]],1),acc(p_['indices']).reshape(-1,3)
def hits(p,pre,x,y):
    out=[]
    for n,V,F in load(p):
        if not n.startswith(pre): continue
        T=V[F]; a,b,c=T[:,0],T[:,1],T[:,2]; d=(b[:,1]-c[:,1])*(a[:,0]-c[:,0])+(c[:,0]-b[:,0])*(a[:,1]-c[:,1]); d=np.where(abs(d)<1e-12,1e-12,d)
        u=((b[:,1]-c[:,1])*(x-c[:,0])+(c[:,0]-b[:,0])*(y-c[:,1]))/d; v=((c[:,1]-a[:,1])*(x-c[:,0])+(a[:,0]-c[:,0])*(y-c[:,1]))/d; k=(u>=0)&(v>=0)&(u+v<=1)
        out+=[(round(float(z),3),n) for z in (u*a[:,2]+v*b[:,2]+(1-u-v)*c[:,2])[k]]
    return sorted(set(out))
if __name__=='__main__': print(sys.argv[2:],hits(sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4])))
