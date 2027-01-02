import sys; who='hero'; sys.argv=['x',who]; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
src=open('/tmp/claude-0/s/610201669388/scratchpad/arm.py').read(); exec(src[:src.index('for n,(S')].replace('who=sys.argv[1]','who="hero"'))
for k in 'LR':
    for l,ix,a,b in RG[k]:
        m=Wt[ix].mean(0); o=np.argsort(-m)[:6]; p,q=R.j[a+k],R.j[b+k]; r=P[ix]-p; ax=nz(q-p); r=r-np.outer(r@ax,ax)
        print(l+k,len(ix),{nm[j]:round(float(m[j]),2) for j in o if m[j]>.01},'offs',r.mean(0).round(),'dims',dims(P[ix],p,q).round(1))
for n,i in (('parry',4),('slash3',25),('slash3',8),('draw',19),('slash2',17)):
    q=st[n][0][i]; D,Q=R.solve(q); print(n,i,{k:(round(float(np.degrees(np.arccos(np.clip(nz(Q['Forearm'+k]-Q['UpperArm'+k])@nz(Q['Hand'+k]-Q['Forearm'+k]),-1,1)))))) for k in 'LR'})
