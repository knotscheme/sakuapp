import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); from motion import *
w=sys.argv[1]; R=Rig(w); A_=ALL[w]()
for n in sys.argv[2:]:
    pr=None
    for i,q in enumerate(A_[n][0]):
        D,Q=R.solve(q); o=f'{n} {i} pin{q["pin"]:.2f} u{q["u"]:.2f} r{q["rdy"]:.2f} h{q["hold"]:.2f} lw{q["lw"]:.2f} two{q["two"]:.2f}'; bad=0
        for k in 'LR':
            g,d,t=R.tgt(q,k); fa=nz(Q['Hand'+k]-Q['Forearm'+k]); X_=D['Hand'+k]@R.M[k]; sg=1 if k=='L' else -1; fx=np.degrees(np.arctan2(fa@X_[:,0],fa@X_[:,1])); dv=np.degrees(np.arcsin(np.clip(fa@X_[:,2],-1,1)))-29; n_=nz(np.cross(Q['Forearm'+k]-Q['UpperArm'+k],fa))*sg; pp=X_[:,0]-fa*(X_[:,0]@fa); tw=np.degrees(np.arctan2(np.cross(n_,pp)@fa,n_@pp)); o+=f' | {k} w{t:.2f} dev{dv:.0f} fx{fx:.0f} tw{tw:.0f}'; bad|= t>.5 and (abs(fx)>58 or dv>40 or dv<-38 or abs(tw)>100)
        J=np.array([Q[b] for b in ('HandL','HandR','ForearmL','ForearmR')]); mv=0 if pr is None else np.abs(J-pr).max(); pr=J
        if bad or mv>70: print(o,'mv',round(mv))
