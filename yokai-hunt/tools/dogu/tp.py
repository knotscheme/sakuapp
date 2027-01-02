# ゲームの Beam と同じ三次曲線に貼って、設定画と比べる
import cv2,numpy as np,os,sys
S=os.environ['S'];U='/home/user/sakuapp/yokai-hunt/art/rbx/ui/'
T,G,F=[cv2.imread(U+n+'.png',-1).astype(np.float32) for n in ('fx_tail','fx_tailglow','fx_foxfire')]
bg=cv2.imread('/root/.claude/uploads/0490e32e-e176-596a-9828-f0858354a60c/5fd11dd9-image.png')[:,:,:3]
k=cv2.imread(S+'/kfilm/0010.png').astype(np.float32); H,W=k.shape[:2]; im=np.ones((H,W,3),np.float32)*np.array([40,34,26]); m=(np.abs(k-k[3,3]).sum(2)>14).astype(np.float32); m=cv2.GaussianBlur(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5))),(0,0),.7)[...,None]
PX=float(sys.argv[1]) if len(sys.argv)>1 else 330.
def beam(tex,p0,p1,p2,p3,w0,w1,add,op=1.):
    global im
    lc=np.zeros((H,W,3),np.float32); la=np.zeros((H,W,1),np.float32)
    n=60; t=np.linspace(0,1,n)[:,None]; c=(1-t)**3*p0+3*(1-t)**2*t*p1+3*(1-t)*t*t*p2+t**3*p3; d=np.gradient(c,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); nr=np.c_[-d[:,1],d[:,0]]; w=(w0+(w1-w0)*t)/2; A,B=c-nr*w,c+nr*w; h,wd=tex.shape[:2]
    for i in range(n-1):
        src=np.float32([[i/(n-1)*wd,0],[(i+1)/(n-1)*wd,0],[(i+1)/(n-1)*wd,h],[i/(n-1)*wd,h]]); dst=np.float32([A[i],A[i+1],B[i+1],B[i]]); M=cv2.getPerspectiveTransform(src,dst); x0,y0=np.maximum(dst.min(0).astype(int)-1,0); x1,y1=np.minimum(dst.max(0).astype(int)+2,[W,H])
        if x1<=x0 or y1<=y0: continue
        M=np.array([[1,0,-x0],[0,1,-y0],[0,0,1.]])@M; q=cv2.warpPerspective(tex,M,(x1-x0,y1-y0),flags=cv2.INTER_AREA); mk=np.zeros((y1-y0,x1-x0),np.uint8); cv2.fillConvexPoly(mk,((dst-[x0,y0])*16).round().astype(np.int32),255,cv2.LINE_8,4); a=q[...,3:]/255*(mk[...,None]>0); s_=a>la[y0:y1,x0:x1]; lc[y0:y1,x0:x1]=np.where(s_,q[...,:3],lc[y0:y1,x0:x1]); la[y0:y1,x0:x1]=np.maximum(a,la[y0:y1,x0:x1])
    la=la*op; im=im*(1-la*(1-add))+lc*la

O=np.array([W*.5,H*.53])
rng=np.random.default_rng(3)
L=[(-168,1.0),(-142,1.05),(-118,1.1),(168,.95),(142,.8),(-12,1.0),(-38,1.05),(-62,1.1),(12,.95),(38,.8)]; L=[(a,1.05-.0*abs(a)) for a in (-205,-180,-155,-130,-90,-50,-25,0,25)]
for a,l in L:
    r=np.radians(a); d=np.array([np.cos(r),np.sin(r)]); nn=np.array([-d[1],d[0]])*(1 if d[0]>=0 else -1); ln=PX*l; p3=O+d*ln+nn*ln*-.10; tg=d*.45+nn*-1.0*(1 if abs(a)<100 or 1 else 1); tg/=np.linalg.norm(tg); p1=O+(d+nn*.75)*ln*.46; p2=p3-tg*ln*.42
    beam(G,O,p1,p2,p3,ln*.44,ln*.32,.95,.42); beam(T,O,p1,p2,p3,ln*.40,ln*.27,.12,.86)
im=im*(1-m)+k*m
for i,(x,y,s) in enumerate(((.17,.25,80),(.12,.55,64),(.86,.62,70),(.80,.2,56),(.30,.82,46))):
    q=F[0:256,256*(i%4):256*(i%4)+256]; q=cv2.resize(q,(s,s),interpolation=cv2.INTER_AREA); a=q[...,3:]/255; x,y=int(x*W),int(y*H); im[y:y+s,x:x+s]=im[y:y+s,x:x+s]*(1-a*.2)+q[...,:3]*a
im=np.clip(im,0,255); r=cv2.resize(bg,(int(bg.shape[1]*H/bg.shape[0]),H)).astype(np.float32); a=T[...,3:]/255; t=cv2.resize(T[...,:3]*a+(1-a)*np.array([44,36,28]),(720,360)); t=np.vstack([t,cv2.resize(np.ones((10,10,3),np.float32)*30,(720,H-360))]); cv2.imwrite(S+'/a.jpg',np.hstack([im,r,t]))
