# 神の頭だけを大きく見る（S=作業場）： python tools/kami_atama.py 刀 zの下 zの上 部品…
import os,sys,cv2,json,struct,numpy as np
S=os.environ['S'];sys.path.insert(0,'tools');import sculpt as sc
k=sys.argv[1];z0,z1=float(sys.argv[2]),float(sys.argv[3]);want=sys.argv[4:]
b=open(f'art/rbx/kami_{k}.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
def ac(i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];c={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']];t={5126:'f4',5123:'u2',5125:'u4'}[a['componentType']]
    return np.frombuffer(B,t,a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
V,F,U,N,o=[],[],[],[],0
for nd in j['nodes']:
    if nd['name'].split('_',1)[1] not in want: continue
    for p in j['meshes'][nd['mesh']]['primitives']:
        q=p['attributes'];v=ac(q['POSITION'])*100;v=np.stack([v[:,0],-v[:,2],v[:,1]],1);m=ac(q['NORMAL']);m=np.stack([m[:,0],-m[:,2],m[:,1]],1);V.append(v);N.append(m);U.append(ac(q['TEXCOORD_0']));F.append(ac(p['indices']).reshape(-1,3).astype(np.int32)+o);o+=len(v)
V,F,U,N=map(np.vstack,(V,F,U,N));tex=cv2.imread(f'art/rbx/kami_{k}_color.png');R=[];H=700;s=H/(z1-z0)
for d in (0,25,50,90,-90,-40):
    a=np.radians(d);M=np.array([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]);v,n=V@M.T,N@M.T;W=600
    Z,at,f=sc.raster(np.stack([W/2+v[:,0]*s,(z1-v[:,2])*s],1).astype(np.float64),v[:,1].astype(np.float64),F,np.hstack([U,n]),W,H)
    c=cv2.remap(tex,(at[...,0]*1024-.5).astype(np.float32),(at[...,1]*1024-.5).astype(np.float32),cv2.INTER_LINEAR);n=at[...,2:];l=np.clip(n@(np.array([-.35,-.75,.55])),0,1)[...,None]*.6+.62
    R.append(np.where(f[...,None]>=0,np.clip(c*l,0,255),70).astype(np.uint8))
cv2.imwrite(f'{S}/tw/atama_{k}.jpg',np.vstack([np.hstack(R[:3]),np.hstack(R[3:])]))
