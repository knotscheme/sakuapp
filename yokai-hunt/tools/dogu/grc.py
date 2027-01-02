# 紅蓮の見比べ（色つき） → grc_all / grc_all2 / grc_up / grc_lo.jpg
import os,sys,cv2,numpy as np; S=os.environ['S']; sys.path.insert(0,S); from sculpt import raster
base=open(S+'/sc2.py').read().split("w=sys.argv")[0].replace('shogatsu','guren').replace('KK=1.2966','KK=1.024')
base=base.replace("atl=np.hstack(T);","G_=np.hstack([cv2.imread(f'art/tex/guren_{t}_glow.png',0) for t in('body','extra')]); atl=np.hstack(T);").replace("im[on]=c*(.62+.62*g)[:,None]","e_=cv2.remap(G_,at[...,3].astype(np.float32),at[...,4].astype(np.float32),cv2.INTER_LINEAR)[on]/255.; im[on]=c*np.maximum(.62+.62*g,e_*1.05)[:,None]")
exec(base); f=cv2.imread('art/raw/guren_front.jpg'); sb=cv2.imread('art/raw/guren_sideback.jpg')
def cr(v,cz,sc,W,H,dx=0): sh,K,cx,gy=dict(f=(f,1.024,384,972),s=(sb,1.36,280,728),b=(sb,1.36,735,728))[v]; q=K*sc; m=np.float32([[q,0,W/2-cx*q],[0,q,H/2-(gy-cz/K)*q]]); return cv2.warpAffine(sh,m,(W,H),flags=cv2.INTER_CUBIC,borderMode=1)
W,H=560,1040; w=lambda n,L: cv2.imwrite(S+f'/grc_{n}.jpg',np.hstack(L)); a=(480,1.,W,H)
w('all',[cr('f',*a),new(0,*a),new(36,*a),new(-36,*a)]); w('all2',[cr('s',*a),new(90,*a),cr('b',*a),new(180,*a)])
a=(735,2.2,900,1000); w('up',[cr('f',*a),new(0,*a)]); w('up2',[cr('s',*a),new(90,*a)]); a=(420,2.2,900,1000); w('lo',[cr('f',*a),new(0,*a)]); w('lo2',[cr('b',*a),new(180,*a)])
