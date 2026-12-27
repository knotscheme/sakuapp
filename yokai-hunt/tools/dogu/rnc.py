import cv2,numpy as np,os; S=os.environ['S']; F=[cv2.imread(f'{S}/rn/{i:02d}.png') for i in range(12)]; r=np.random.default_rng(2); G=[(r.uniform(0,1100),r.uniform(468,535),r.uniform(.5,1)) for _ in range(46)]; v=224*.52; n=0; os.makedirs(S+'/rn/o',exist_ok=True)
def put(i,x,b):
    global n; im=F[i].copy(); g=np.zeros_like(im)
    for a,y,s in G: q=int((a+x)%1100)-70; cv2.line(g,(q,int(y)),(q+int(b),int(y)),(int(110*s),int(120*s),int(105*s)),2,cv2.LINE_AA)
    m=(im.astype(int).sum(2)<170)[...,None]; im=np.where(m,np.maximum(im,g),im); cv2.imwrite(f'{S}/rn/o/{n:04d}.png',im); n+=1
x=0
for t in range(72): put(t%12,x,60); x+=v
for t in range(24):
    for h in range(3): put(t%12,x,22); x+=v/3
cv2.imwrite(S+'/st.jpg',np.vstack([np.hstack([cv2.resize(F[i],(640,360)) for i in range(k,k+3)]) for k in (0,3,6,9)]))
