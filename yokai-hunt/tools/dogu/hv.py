# 吠える動きの動画の駒：hv.py 番目 全体（分担）
import os,sys; S=os.environ['S']; k,n=map(int,sys.argv[1:3]); sys.path[:0]=[S,'tools']; import look,cv2,numpy as np; from look import view,P,ndi; H=[]
os.makedirs(S+'/hv',exist_ok=True)
def draw(i):
    p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune')
    if not H: 
        ks=list(P.skel('kitsune')[0]); w=Wt[:,ks.index('Head')]>.9
        for j in range(82): V,_=P.posed('kitsune','howl',j); H.append(V[w].mean(0))
        h=np.array(H); H[:]=list(ndi.gaussian_filter1d(h,7,axis=0,mode='nearest'))
    h=H[min(i,81)]; a=view('howl',i,-42,7,640,720,.62,(0,20,440),2200); b=view('howl',i,-58,2,640,720,1.55,(h[0]*.5,h[1]-20,h[2]-55),2600); return np.hstack([a,b])
fr=[int(x) for x in sys.argv[3].split(',')] if len(sys.argv)>3 else range(k,82,n)
for i in fr: cv2.imwrite(f'{S}/hv/{i:03d}.png',draw(i))
