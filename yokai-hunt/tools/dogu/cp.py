import numpy as np,sys,cv2
d=np.load('/tmp/claude-0/s/610201669388/scratchpad/hero_rig.npz'); P,F,W,nm=d['P'].astype(float),d['F'],d['W'],list(d['names'])
a=W[:,[i for i,n in enumerate(nm) if n.startswith(('UpperArm','UTw','Elbow','Forearm','FTw'))]].sum(1); T=P[F]; n=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); ar=np.linalg.norm(n,axis=1)/2
im=np.full((560,1600,3),30,np.uint8)
for s,sg in enumerate((1,-1)):
    on=(np.abs(T[:,:,0]*sg-95.5)<.3).all(1)&(T[:,:,2].mean(1)>510)&(T[:,:,2].mean(1)<680)
    for t,lab in ((0,'torso'),(1,'arm')):
        for m,nl in ((1,'out'),(-1,'in')):
            k=on&((a[F].mean(1)>.5)==bool(t))&(n[:,0]*sg*m>0); print(sg,lab,nl,k.sum(),ar[k].sum().round())
            for q in T[k]: cv2.polylines(im,[np.stack([s*800+t*400+200+q[:,1]*2.6,(700-q[:,2])*2.9],1).astype(np.int32)],True,(0,200,0) if m>0 else (60,60,255),1)
cv2.imwrite('/tmp/claude-0/s/610201669388/scratchpad/cp.jpg',im)
