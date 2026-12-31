"""祭り場の大太鼓の音を、計算だけで作る。python tools/taiko_oto.py 出力先 → taiko.ogg と見本 taiko_mihon.m4a"""
import numpy as np, subprocess, sys
from scipy.signal import butter, sosfilt, fftconvolve
SR=44100; S=(sys.argv[1] if len(sys.argv)>1 else '.')+'/'; R=np.random.default_rng(7)
def bp(x,a,b,o=2): return sosfilt(butter(o,(a,b),'band',fs=SR,output='sos'),x)
def lp(x,a,o=2): return sosfilt(butter(o,a,fs=SR,output='sos'),x)
def hp(x,a,o=2): return sosfilt(butter(o,a,'high',fs=SR,output='sos'),x)
def don(f=82,s=2.6,v=1.,hard=1.):
    t=np.arange(int(s*SR))/SR; y=np.zeros_like(t)
    # 皮の振動：基音は打った直後だけ少し高く、すぐ落ち着く。二枚の皮で、わずかなうなり
    g=1+.16*np.exp(-t*26)+.03*np.exp(-t*5)
    for r,a,d in ((1,.62,3.),(1.018,.30,2.6),(1.59,.80,4.6),(2.14,.85,6),(2.30,.55,7),(2.65,.55,8.5),(2.92,.42,9.5),(3.16,.40,11),(3.50,.34,13),(4.06,.28,15),(4.6,.22,18),(5.2,.18,21),(6.1,.13,25),(7.2,.10,30)):
        y+=a*np.exp(-t*d)*np.sin(2*np.pi*np.cumsum(f*r*(1+(g-1)*(.9 if r<1.1 else .5)))/SR+R.random()*.6)
    n=R.standard_normal(len(t))
    y+=4.2*bp(n,190,460)*np.exp(-t*24)            # 胴（くり抜いた木）の鳴り
    y+=2.6*hard*bp(n,500,1500)*np.exp(-t*60)     # 皮をばちが打つ「ど」の頭
    y+=1.1*hard*bp(n,1800,4200)*np.exp(-t*190)   # 木のばちの、短い当たり
    y*=np.minimum(t/.0012,1); y=np.tanh(.8*v*y)/1.2; return y
def room(x,s=1.5,wet=.24,cut=2600):
    t=np.arange(int(s*SR))/SR; h=lp(R.standard_normal(len(t)),cut)*np.exp(-t*4.6)*np.minimum(t/.012,1); h/=np.sqrt((h**2).sum()); w=fftconvolve(np.r_[x,np.zeros(len(t))],h)[:len(x)+len(t)]; o=np.r_[x,np.zeros(len(t))]+wet*w; f=int(.3*SR); o[-f:]*=np.linspace(1,0,f); return o
def out(n,x,p=.93):
    x=hp(x,32); x=x/np.abs(x).max()*p; i=(np.stack([x,x],1)*32767).astype('<i2').tobytes(); subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis' if n.endswith('ogg') else 'aac','-q:a','5',n],input=i,check=True); return x
if __name__=='__main__':
    d=out(S+'taiko.ogg',room(don())); print(len(d)/SR)
    # 聞いてもらう見本：間を置いた三打 → 右左の連打 → 締めの一打
    ev=[(0,1,1.),(1.1,1,1.),(2.2,1,1.)]+[(3.4+i*.24,.55+.4*i/10,1.05 if i%2 else 1.1) for i in range(11)]+[(6.3,1,1.),(6.62,1,.98)]
    m=np.zeros(int(9.5*SR))
    for a,v,p in ev: q=d[(np.arange(int(len(d)/p))*p).astype(int).clip(0,len(d)-1)]; k=int(a*SR); q=q[:len(m)-k]; m[k:k+len(q)]+=v*q
    m=np.tanh(m*.8); out(S+'taiko_mihon.m4a',m,.9)
    o=lambda x:round(20*np.log10(np.sqrt((x[:SR//2]**2).mean())),1); print('全体',o(d),'スマホ相当(200Hz以上)',o(hp(d,200,4)))
    F=np.abs(np.fft.rfft(d[:SR]))**2; fr=np.fft.rfftfreq(SR,1/SR); print({f'{a}-{b}':round(float(F[(fr>=a)&(fr<b)].sum()/F.sum()),3) for a,b in((30,90),(90,200),(200,500),(500,1500),(1500,6000))})
