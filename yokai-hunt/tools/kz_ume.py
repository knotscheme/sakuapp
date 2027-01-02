"""黒猫の頭巾の絵：模型で使っていない所（顔の穴の中など）を無地の布の色で埋める。kz_nekozukin.py の後に必ずかける。python tools/kz_ume.py"""
import json,struct,cv2,numpy as np
b=open('art/rbx/kz_nekozukin.glb','rb').read();L=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+L]);B=b[28+L:]
def acc(i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];n={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']];return np.frombuffer(B,{5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],a['count']*n,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
im=cv2.imread('art/rbx/kz_nekozukin_color.jpg');h,w=im.shape[:2];m=np.zeros((h,w),np.uint8)
for q in j['meshes']:
    for p in q['primitives']:
        U=acc(p['attributes']['TEXCOORD_0'])*[w,h];F=acc(p['indices']).reshape(-1,3)
        for t in U[F]: cv2.fillConvexPoly(m,np.int32(np.round(t)),255)
m2=cv2.dilate(m,np.ones((9,9),np.uint8))
o=im.copy();o[m2==0]=(44,46,48);cv2.imwrite('art/rbx/kz_nekozukin_color.jpg', o, [1, 94])
