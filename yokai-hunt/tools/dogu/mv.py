# 動きの中の素体を並べる: mv.py out clip:frame[:az] ...
import os,sys,json,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=[S,'tools']; from bv import shade; import body_base as B, motion, struct
V,F,uv,UV,W,H=B.rig(); G=json.load(open('art/base/grips.json')); f=np.r_[F[:,[0,1,2]],F[:,[0,2,3]]].astype(np.int32); sk=B.Skin(V,W,H,G); R=motion.Rig('hero'); import pickle; CP=S+'/hero_all.pkl'; A=pickle.load(open(CP,'rb')) if os.path.exists(CP) else motion.ALL['hero'](); (os.path.exists(CP) or pickle.dump(A,open(CP,'wb')))
b=open('art/rbx/hero.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bn=b[28+n:]
def acc(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC3':3}[a['type']]; return np.frombuffer(bn,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*c,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,c)
def mesh(nm):
    p=[m for m in g['meshes'] if m['name']==nm][0]['primitives'][0]; P=acc(p['attributes']['POSITION'])*905/1.7; return P.astype(float), acc(p['indices']).reshape(-1,3).astype(np.int32)
wv,wf=mesh('M_Weapon'); sv,sf=mesh('M_Saya')
def frame(clip,i):
    S_=A[clip][0]; k=int(round(i*(len(S_)-1))) if isinstance(i,float) else i; q=None
    q=S_[k]; D,P=R.solve(q); D,P=dict(D),dict(P); sk.extra(D,P,*B.hands_for(q,G)); X=sk.skin(D,P)
    d=B.nz(R.d); e=B.nz(R.f-d*(R.f@d)); Mw=np.stack([e,d,np.cross(e,d)],1); w=wv@Mw.T+R.G; O,Bs=R.saya(q); Ms=np.stack([Bs[:,0],Bs[:,2],np.cross(Bs[:,0],Bs[:,2])],1); s=sv@Ms.T+O
    return X,w,s,q,D,P
if __name__=='__main__':
    R_=motion.Rig; o=[]
    for a in sys.argv[2:]:
        c,i,az,*z=a.split(':'); 
        X,w,s,q,D,P=frame(c,float(i)); T=np.r_[X,w,s]; Q=np.r_[f,wf+len(X),sf+len(X)+len(w)].astype(np.int32)
        if z: h=P[z[0] if len(z[0])>1 else 'Hand'+z[0]]; o.append(shade(T,Q,float(az),h+[0,-5,0],float(z[1]),480,560,float(z[2]) if len(z)>2 else 0))
        else: o.append(shade(T,Q,float(az),np.array([P['Hips'][0],P['Hips'][1],440]),.62,480,560,8))
    n=5; rows=[np.hstack(o[i:i+n]+[o[0]*0]*(n-len(o[i:i+n]))) for i in range(0,len(o),n)]; cv2.imwrite(S+'/'+sys.argv[1],np.vstack(rows))
