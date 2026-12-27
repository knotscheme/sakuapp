import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("-14*pull-44*go-12*over","-14*pull-26*go-10*over"); R("-9*pull+9*go+5*over","-9*pull+3*go+5*over"); R("8-20*pull+26*go+7*over","8-20*pull+16*go+7*over"); R("-12+34*pull-31*go-6*over","-12+30*pull-24*go-6*over")
open(f,'w').write(s)
f=S+'/hv.py'; s=open(f).read()
R("    a=view('howl',i,-40,6,640,720,.86,(0,-30,470),2200); b=view('howl',i,-62,3,640,720,1.75,(0,-430,560),2600)","""    p,N,F,U,Wt,tex,nm,an,J=P.load('kitsune')
    if not H: 
        ks=list(P.skel('kitsune')[0]); w=Wt[:,ks.index('Head')]>.9
        for j in range(82): V,_=P.posed('kitsune','howl',j); H.append(V[w].mean(0))
        h=np.array(H); H[:]=list(ndi.gaussian_filter1d(h,7,axis=0,mode='nearest'))
    h=H[min(i,81)]; a=view('howl',i,-42,7,640,720,.62,(0,20,440),2200); b=view('howl',i,-58,2,640,720,1.55,(h[0]*.5,h[1]-20,h[2]-55),2600)""")
R("from look import view","from look import view,P,ndi; H=[]")
open(f,'w').write(s)
