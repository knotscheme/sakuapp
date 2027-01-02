# 狐の顔だけを、拡大図と並べる（休みの姿勢）
import sys,os; sys.path[:0]=[os.environ['S'],'tools']; import look; from look import *
P_=P.posed
def rest(n,c,i):
    p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune'); return p,N
P.posed=rest
at=(0,-330,690); s=1/1.02*2
R=cv2.imread('art/raw/kitsune_parts.jpg'); W=[]
def v(az,el,d=1700,W=760,H=800,s=s): return view('idle',0,az,el,W,H,s,at,d)
a=v(0,0,1e7); b=v(-90,0,1e7); c=v(-38,6); d=v(35,22); e=v(-60,4); f=v(0,25)
# 拡大図：正面 180,210 が中心、横 452,210
q=lambda x,y,k: cv2.resize(cv2.getRectSubPix(R,(380,400),(x,y)),None,fx=2,fy=2,interpolation=cv2.INTER_CUBIC)
g=lambda i:i
top=np.hstack([q(180,215,2),a,q(500,215,2),b]); bot=np.hstack([c,d,e,f]); o=np.vstack([top,bot]); cv2.imwrite(S+'/hd.jpg',cv2.resize(o,None,fx=.6,fy=.6,interpolation=cv2.INTER_AREA))
