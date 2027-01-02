import sys,time; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); import anim; from motion import *
rg=np.random.default_rng(int(sys.argv[1])); B=Body('hero'); R=B.R; R.ew=1.1; tk=B.take
g0=tk('135_02',984,994,ref=990,mirror=True)[-1]; i0=tk('135_02',8,14,ref=8)[0]
yg=np.degrees(M.yaw_of(g0['Rc']@-Y)); yi=np.degrees(M.yaw_of(i0['Rc']@-Y)); 
def J(q,k):
    g,d,w=R.tgt(q,k); C,U,_=R.base(q); R.full=True; f,e,c=R.search(k,U[k],g,d,q['Rc'],C); R.full=False
    if k=='R': c=c+60*np.maximum(.97-f@R.sword(q)[2],0)
    return c.min()
def cost(x,det=False):
    anim.SAYA=dict(rest=(x[0:3],x[3:6],8),ready=(x[6:9],x[9:12],x[12]),out=(x[13:16],x[16:19],x[19])); o=[]
    for u,r,a,m in ((0,0,0,0),(0,1,.1,.3),(.3,1,.4,.55),(.65,1,.75,.75),(1,1,1,1)):
        q=dict(i0); 
        for K in ROT: q[K]=mix(i0[K],g0[K],m)
        q['hip']=i0['hip']*(1-m)+g0['hip']*m; T=M.rz(np.radians(x[20]*a)); q['Rc']=T@q['Rc']; q['Rs']=M.rz(np.radians(x[20]*a*.5))@q['Rs']; q['Rh']=M.rz(np.radians(x[21]*a))@q['Rh']; q.update(pin=1.,u=u,rdy=r,hold=1.,lw=1.); q['grip'],q['dir'],_=R.sword(q)
        o.append((0 if r==0 else J(q,'R'),J(q,'L')))
    pr=(((x-x0)/sc)**2).sum()*.12; return o if det else sum(min(a,60) for p in o for a in p)+pr
A_=anim.SAYA; x0=np.r_[A_['rest'][0],A_['rest'][1],A_['ready'][0],A_['ready'][1],A_['ready'][2],A_['out'][0],A_['out'][1],A_['out'][2],-22,-8].astype(float)
sc=np.r_[8,8,8,.08,.08,.08,12,12,12,.2,.2,.2,25,16,16,14,.25,.25,.25,25,14,10]
x=x0.copy(); c=cost(x); c0=c; t=time.time(); s=1.
while time.time()-t<50:
    y=x+sc*s*rg.normal(0,.5,len(x))*(rg.random(len(x))<.35); v=cost(y)
    if v<c: x,c=y,v; s=min(1.3,s*1.1)
    else: s=max(.15,s*.985)
print(yg,yi,round(c0,1),'->',round(c,2),x.round(2).tolist(),[(round(a,1),round(b,1)) for a,b in cost(x,True)])
