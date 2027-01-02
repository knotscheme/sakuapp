import json,struct,sys,numpy as np
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[20+n+8:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); T={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; x=np.frombuffer(bn,T,a['count']*c,o).reshape(a['count'],c); return x/255. if a.get('normalized') and T==np.uint8 else x/65535. if a.get('normalized') and T==np.uint16 else x
    return j,acc
for f in ('hero','kyubi'):
    j,acc=load(f'art/rbx/{f}.glb'); print(f,'skins',len(j['skins']),[len(s['joints']) for s in j['skins']],'nodes',len(j['nodes']))
    nm=[j['nodes'][i]['name'] for i in j['skins'][0]['joints']]; ibm=acc(j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    print([ (i,n) for i,n in enumerate(nm) if n in('HandL','Index1L','Pinky3L','Index1R','SodeL','FusaR','Head','FootL')])
    for n in j['nodes']:
        if 'mesh' not in n: continue
        for p in j['meshes'][n['mesh']]['primitives']:
            A=p['attributes']; J,W=acc(A['JOINTS_0']),acc(A['WEIGHTS_0']); V=acc(A['POSITION']); u=np.unique(J[W>0]); print(' ',n['name'],len(V),'used',len(u),'maxj',u.max(),'sum',W.sum(1).min().round(3),W.sum(1).max().round(3),[k for k in A], 'dtype',J.dtype, 'scale',n.get('scale'))
import json as J_
def Mq(n):
    t=np.array(n.get('translation',[0,0,0]));q=n.get('rotation',[0,0,0,1]);s=np.array(n.get('scale',[1,1,1]));x,y,z,w=q;R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]);M=np.eye(4);M[:3,:3]=R*s;M[:3,3]=t;return M
for f in ('hero','kyubi'):
    j,acc=load(f'art/rbx/{f}.glb'); par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}
    def world(i): M=Mq(j['nodes'][i]); return world(par[i])@M if i in par else M
    sk=j['skins'][0]; ibm=acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1); W={j['nodes'][i]['name']:world(i) for i in sk['joints']}
    e=[(round(float(np.abs(W[j['nodes'][i]['name']]@ibm[k]-np.eye(4)).max()),4),j['nodes'][i]['name']) for k,i in enumerate(sk['joints'])]; e.sort(reverse=True); print(f,e[:6])
    # 指の頂点が、指の骨の近くにあるか
    for n in j['nodes']:
        if 'mesh' not in n or not n['name'].startswith(('M_Body','M_Extra')): continue
        for p in j['meshes'][n['mesh']]['primitives']:
            A=p['attributes']; Jn,Wt,V=acc(A['JOINTS_0']),acc(A['WEIGHTS_0']),acc(A['POSITION']); nm=[j['nodes'][i]['name'] for i in sk['joints']]; top=Jn[np.arange(len(V)),Wt.argmax(1)]; r=[]
            for b in np.unique(top): m=top==b; r.append((round(float(np.linalg.norm(V[m]-W[nm[b]][:3,3],axis=1).max()),2),nm[b],int(m.sum())))
            r.sort(reverse=True); print(' ',n['name'],[q for q in r if q[1][:-1] in('Hand','Index1','Index2','Index3','Pinky3','Sode','SodeW','Wrist','FTwB')][:12])
