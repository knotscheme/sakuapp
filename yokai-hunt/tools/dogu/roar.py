# 吠え顔を、設定画の吠え顔と並べる
import os,sys; S=os.environ['S']; ANG=float(sys.argv[1]) if len(sys.argv)>1 else 45; sys.argv=sys.argv[:1]; exec(open(S+'/hd.py').read().split("# 拡大図")[0])
import fox; sk=P.skel('kitsune')[0]; ks=list(sk)
def rx(d): a=np.radians(d); return A([[1,0,0],[0,np.cos(a),-np.sin(a)],[0,np.sin(a),np.cos(a)]])
def rz(d): a=np.radians(d); return A([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])
def ry(d): a=np.radians(d); return A([[np.cos(a),0,np.sin(a)],[0,1,0],[-np.sin(a),0,np.cos(a)]])
def ro(n,c,i):
    p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune'); h=A(sk['Head'][1],float); T={k:(np.eye(3),np.zeros(3)) for k in ks}
    def loc(b,R_,par): o=A(sk[b][1],float); Rp,tp=T[par]; T[b]=(Rp@R_, Rp@(o-R_@o)+tp)
    loc_=None; n_=A(sk['Neck'][1],float); NR=rx(30); T['Neck']=(NR,n_-NR@n_); loc('Head',rx(-41.5),'Neck') if 0 else None; H=NR@rx(-41.5); T['Head']=(H,(NR@h+T['Neck'][1])-H@h); [T.__setitem__(k_,(NR@np.eye(3),T['Neck'][1])) for k_ in ('Suzu',)]; loc('Jaw',rx(ANG),'Head'); loc('Snout',rx(-9),'Head'); loc('ShiwaL',rz(4.0)@rx(-4.2),'Head'); loc('ShiwaR',rz(-4.0)@rx(-4.2),'Head'); loc('Miken',rx(-7.0),'Head'); loc('FangU',rx(-58),'Snout'); loc('FangD',rx(66),'Jaw'); [loc(e,rz(15*g_)@rx(-30)@ry(12*g_),'Head') for e,g_ in (('EarL',1),('EarR',-1))]
    V=np.zeros_like(p); M=np.zeros_like(p)
    for b,k in enumerate(ks):
        w=Wt[:,b,None]; V+=w*(p@T[k][0].T+T[k][1]); M+=w*(N@T[k][0].T)
    return V,M
P.posed=ro; at=(0,-360,610)
def w(az,el,d,s=2.45): return view('idle',0,az,el,720,760,s,at,d)
q=cv2.resize(cv2.getRectSubPix(R,(277,292),(795,215)),(720,760),interpolation=cv2.INTER_CUBIC)
cv2.imwrite(S+'/roar.jpg',np.vstack([np.hstack([q,w(-62,3,2600)]),np.hstack([w(-90,0,1e7),w(-12,-4,1700)])]))
