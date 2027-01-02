import imageio_ffmpeg as f, numpy as np, cv2, sys, os
w,fr=sys.argv[1],[int(x) for x in sys.argv[2].split(',')]; r=f.read_frames(f'../art/preview/{w}_motion.mp4'); m=next(r); W,H=m['size']; o={}
for i,b in enumerate(r):
    if i in fr: o[i]=np.frombuffer(b,np.uint8).reshape(H,W,3)[...,::-1]
c=max(0,(W-H)//2); t=[]
for i in fr: a=cv2.resize(o[i][:,c:W-c],None,fx=440/H,fy=440/H,interpolation=3); cv2.putText(a,str(i),(6,430),0,.6,(150,255,150),2); t.append(a)
while len(t)%4: t.append(t[0]*0)
cv2.imwrite(f'{os.environ["WORK"]}/vs_{w}.jpg',np.vstack([np.hstack(t[k:k+4]) for k in range(0,len(t),4)])); print(W,H,m['duration'])
