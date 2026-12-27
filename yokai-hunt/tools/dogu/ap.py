import json,os,sys; S=os.environ['S']; src=open(S+'/tp.py').read().split('OP=1.')[0] if 'OP=1.' in open(S+'/tp.py').read() else open(S+'/tp.py').read().split('\nO=np.array')[0]
exec(src); J=json.load(open(S+'/au.json')); fr={'idle':(10,60),'run':(125,60),'guard':(292,60)}; rows=[]
K=cv2.imread
def view(f,yaw,kf):
    global im
    im=np.ones((H,W,3),np.float32)*np.array([40,34,26]); s=300.; c,n=np.cos(yaw),np.sin(yaw)
    pr=lambda q:np.array([W/2-(q[0]*c-q[2]*n)*s,H*.93-q[1]*s]); dep=lambda q:(q[0]*n+q[2]*c)
    T_=sorted(f['tails'],key=lambda t:-dep(t['p'][3]))
    for t in T_:
        p=[pr(np.array(q)) for q in t['p']]; w=[x*s for x in t['w']]; op=.45 if f['mode']=='guard' else 1; beam(G,*p,w[0]*1.1,w[1]*1.15,.95,.45*op); beam(T,*p,w[0],w[1],.15,.9*op)
    if kf is not None:
        k=cv2.imread(S+'/kfilm/%04d.png'%kf).astype(np.float32); m=(np.abs(k-k[3,3]).sum(2)>14).astype(np.float32)[...,None]; im=im*(1-m)+k*m
    for i,q in enumerate(f['fires']):
        z=int(q[3]/3.2*s); x,y=(pr(np.array(q[:3]))-z/2).astype(int); g=cv2.resize(F[0:256,256*(i%4):256*(i%4)+256],(z,z),interpolation=cv2.INTER_AREA)
        if x<0 or y<0 or x+z>W or y+z>H: continue
        a=g[...,3:]/255; im[y:y+z,x:x+z]=im[y:y+z,x:x+z]*(1-a)+g[...,:3]*a
    return np.clip(im,0,255)
o=[]
for md,ys,kf in (('idle',(0,.6),(None,10)),('run',(1.1,2.6),(None,None)),('guard',(0,np.pi),(None,None))):
    L=[f for f in J if f['mode']==md]
    for j,(y,k) in enumerate(zip(ys,kf)): o.append(view(L[j%len(L)],y,k))
cv2.imwrite(S+'/a.jpg',np.hstack([cv2.resize(i,None,fx=.6,fy=.6) for i in o]))
