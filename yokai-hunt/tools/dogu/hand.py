import sys; who=sys.argv[1]; L=[a.split(':') for a in sys.argv[3:]]; out=sys.argv[2]; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import preview_anim as V; from preview_anim import *
st=ALL[who](); im=[]
def crop(n,i,az,bone,r):
    q=st[n][0][int(i)]; big=2400; az=int(az); m=draw(q,az,big,big,q['hip'][:2]); D,Q=R.solve(q); a=np.radians(az); Rz=A([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]]); el=np.radians(8); Rx=A([[1,0,0],[0,np.cos(el),-np.sin(el)],[0,np.sin(el),np.cos(el)]]); s=big/(1180 if who=='hero' else 1260); cz=400 if who=='hero' else 440
    p=(Q[bone]-[*q['hip'][:2],cz])@(Rx@Rz).T; f=3600/(3600+p[1]); x=int(big/2+p[0]*s*f); y=int(big*.52-p[2]*s*f); r=int(r)
    m=np.pad(m,((r,r),(r,r),(0,0))); c=cv2.resize(m[y:y+2*r,x:x+2*r],(420,420),interpolation=3); cv2.putText(c,f'{n} {i} {az} {bone}',(6,20),0,.55,(150,255,150),2); return c
im=[crop(*l) for l in L]
while len(im)%4: im.append(im[0]*0)
cv2.imwrite(f'{WK}/{out}.jpg',np.vstack([np.hstack(im[k:k+4]) for k in range(0,len(im),4)]))
