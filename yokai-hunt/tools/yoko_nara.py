"""手で直した耳の前の束（yoko_blend.py modosu の結果 te_u.npz と、その時の yoko_final.npz を moto_final.npz に置いた場所を引数に）を、位置と傾きを残してならし、反対側へ写して tools/yoko_te.npz へ"""
import numpy as np,os,sys
from scipy.ndimage import gaussian_filter1d as gf
B=sys.argv[1]; d=np.load(B+'/moto_final.npz'); n=d['names'].astype(str); T=np.load(B+'/te_u.npz'); g=lambda k:d['V'][d['part']==np.flatnonzero(n==k)[0]].reshape(30,9,3)
a,b=g('fuda_ta1'),g('fuda_ta-1'); print('左右の差',np.abs(a-b*[-1,1,1]).max(0).max(0)); E=T['fuda_ta1'].reshape(30,9,3).astype(float)
e=np.linspace(-1,1,9); w=1-.5*np.abs(e); X=np.c_[np.ones(9),e]; C=np.linalg.lstsq(X*w[:,None],(E*w[None,:,None]).transpose(1,0,2).reshape(9,-1),rcond=None)[0]; L=(X@C).reshape(9,30,3).transpose(1,0,2)   # 横方向は、位置と傾きだけ残す
L=gf(L,2.6,axis=0,mode='nearest'); k=np.clip(np.arange(30)/6,0,1); k=k*k*(3-2*k); L*=k[:,None,None]   # 縦はなだらかに。生え際は動かさない
def fu(a):   # 元の道のうねりも、仕上がりの形でならす（上の6段は生え際なのでそのまま）
    G=a+(L if a[:,4,0].mean()>0 else L*[-1,1,1]); G=gf(G,.8,axis=1,mode='nearest')
    t=np.arange(30)/29.; q=np.polynomial.polynomial.polyfit(t,G.reshape(30,-1),6); H=np.polynomial.polynomial.polyval(t,q).T.reshape(G.shape); return G+(H-G)*k[:,None,None]
R2=fu(b); G=fu(a); q=np.diff(G[:,4],axis=0); q/=np.linalg.norm(q,axis=1)[:,None]; an=lambda G:np.degrees(np.arccos(np.clip((q[1:]*q[:-1]).sum(1),-1,1))).max(); print('折れ角の最大',an(G)); print('ならした後との差 平均',np.abs(L-E).mean().round(2),'動き最大',np.abs(L).max().round(1))
np.savez_compressed('tools/yoko_te.npz',fuda_ta1=(G-a).reshape(-1,3).astype(np.float32),**{'fuda_ta-1':(R2-b).reshape(-1,3).astype(np.float32)})
