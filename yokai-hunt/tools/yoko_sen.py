# 頭の外の線の差を数で：角度ごとに、頭の中心から放射状に（+ は立体が外）。設計図の線は、背景との差が続く所
import sys,os; sys.path.insert(0,'tools')
import numpy as np,cv2,yoko_view as v,yoko_clay as C,yoko_sk as Y
s=v.Scene(os.environ['WORK']+'/yoko_parts.npz'); R=cv2.imread('art/raw/yoko_naname.jpg'); h=cv2.imread('art/raw/yoko_head.jpg'); Z,W,H=3.4,560,640; q=Z*C.SC*Y.Q; nm=np.array(s.names)[s.fp]
keep=np.array([not n.startswith(('himo','wa_','suzu','fusa','sage','musubi','kan','knot')) for n in nm]); s.F,s.ft,s.fp=s.F[keep],s.ft[keep],s.fp[keep]
f=lambda cu,cv_:cv2.warpAffine(h,np.float32([[q,0,W/2-cu*q],[0,q,H/2-cv_*q]]),(W,H),flags=cv2.INTER_CUBIC,borderValue=(228,)*3)
L=[('0',0,q/Y.Q,float(Y.HZ(215)),0,f(179.5,215))]
for i in (0,5,6,7): yaw,k,cx=C.cam(i,W,Z,80); L.append((str(round(yaw)),yaw,k,C.zc(257),cx,C.ref(R,i,W,H,Z,80,257).astype(np.uint8)))
L.append(('82',82,q/Y.Q,float(Y.HZ(215)),float(Y.HY(808))*np.sin(np.radians(82)),f(808,215)))
A_=list(range(-90,91,10)); print('角度(左-90,上0)',A_); OUT=[]
for t,yaw,k,cz,cx,r in L:
    m=np.abs(s.shot(yaw,k,W,H,cz,cx,aa=1).astype(int)-228).max(2)>8; d=r.max(2)<130; c=(W/2,H/2-5); o=[]
    for a in A_:
        g=np.radians(a); rr=np.arange(60,330.); x=c[0]+rr*np.sin(g); y=c[1]-rr*np.cos(g); ok=(x>=0)&(x<W-1)&(y>=0)&(y<H-1); xi,yi=x[ok].astype(int),y[ok].astype(int); M=m[yi,xi]; D=cv2.blur(d[yi,xi].astype(np.float32)[None],(5,1)).ravel()>.7; edge=ok.sum(); a1=np.flatnonzero(M); b1=np.flatnonzero(D); o.append('--' if len(b1)==0 or len(a1)==0 or b1[-1]>edge-6 or a1[-1]>edge-6 else round(float(a1[-1]-b1[-1])/q,1))
    print(t.rjust(3),o); c_,s_=np.cos(np.radians(yaw)),np.sin(np.radians(yaw)); OUT+=[[float(np.sin(np.radians(a))*c_),float(np.sin(np.radians(a))*s_),float(np.cos(np.radians(a))),q_-.5,.5 if t=='82' else 1.] for a,q_ in zip(A_,o) if q_!='--']

# --tasu：いまの差を tools/yoko_sen.json に積む。yoko_make.py が、髪をその分だけ頭の中心から出し入れする
if '--tasu' in sys.argv:
    import json; fn='tools/yoko_sen.json'; old=json.load(open(fn)) if os.path.exists(fn) else []; json.dump(old+[OUT],open(fn,'w')); print('重ねた回数',len(old)+1)
