# パソコンだけの見本
import os,sys,json,struct,numpy as np,cv2; S=os.environ['S']; sys.path[:0]=['tools']; from sculpt import raster
A=np.array
def load(f='art/rbx/sw_pc.glb'):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); bn=b[28+n:]; o={}
    def acc(i): a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; return np.frombuffer(bn,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*c,v.get('byteOffset',0)).reshape(-1,c)
    for m in g['meshes']: p=m['primitives'][0]; at=p['attributes']; f=lambda v:np.c_[v[:,0],-v[:,2],v[:,1]].astype(float); o[m['name']]=(f(acc(at['POSITION'])),acc(p['indices']).reshape(-1,3).astype(np.int32),f(acc(at['NORMAL'])),acc(at['TEXCOORD_0']).astype(float))
    return o
TX=cv2.imread('art/rbx/sw_pc_color.png').astype(np.float32)
def rz(a): c,s=np.cos(a),np.sin(a); return A([[c,-s,0],[s,c,0],[0,0,1]])
def draw(op,az,el,px=(700,480),half=.22):
    o=load(); im=np.full((px[1],px[0],3),205.); z=np.full((px[1],px[0]),1e9); Q=A([[0,0,-1.],[-1,0,0],[0,1,0]])      # x手前→-Y, y上→Z, z→X
    a,e=np.radians(az),np.radians(el); r=A([np.cos(a),np.sin(a),0]); f=A([-np.sin(a)*np.cos(e),np.cos(a)*np.cos(e),-np.sin(e)]); u=np.cross(r,f)
    for n,(V,F,N,uv) in o.items():
        Rr=Q@(rz(op) if n=='Sheath' else np.eye(3)); V=V@Rr.T; N=N@Rr.T; V=V-[0,-.1,.06]; gn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); F=F[gn@f<0]; s=px[0]/2/half; q=np.c_[px[0]/2+V@r*s,px[1]/2-V@u*s]; d,at,fi=raster(q,V@f,F,np.c_[uv,N],px[0],px[1]); on=(fi>=0)&(d<z); c=cv2.remap(TX,(at[...,0]*1024-.5).astype(np.float32),(at[...,1]*1024-.5).astype(np.float32),cv2.INTER_LINEAR)[on]; L=A([-.4,-.6,.7]); L/=np.linalg.norm(L); g=np.clip(at[...,2:][on]@L,0,1); im[on]=c*(.8+.6*g)[:,None]; z[on]=d[on]
    return np.clip(im,0,255).astype(np.uint8)
if __name__=='__main__':
    o=np.radians(112); cv2.imwrite(S+'/look9.jpg',np.vstack([np.hstack([draw(0,35,38),draw(0,90,4)]),np.hstack([draw(o,-30,28),draw(o,90,4)])]))
