import numpy as np,os
S=os.environ['S']; a=np.load(S+'/shogatsu_parts.npz'); b=np.load(S+'/uragoromo_parts.npz')
def pf(k,n):
    ns=[str(x) for x in k['names']]; i=ns.index(n); return k['fpart']==i
for n in sorted(set(map(str,a['names']))&set(map(str,b['names']))):
    fa,fb=pf(a,n),pf(b,n)
    ta=str(a['tex'][[str(x) for x in a['names']].index(n)])
    if ta!='extra' or fa.sum()!=fb.sum(): continue
    ua=a['uv'][a['F'][fa]].mean(1); ub=b['uv'][b['F'][fb]]; 
    for x0,x1,y0,y1 in ((.452,.536,.310,.384),(.118,.192,.541,.592)):
        m=(ua[:,0]>x0)&(ua[:,0]<x1)&(ua[:,1]>y0)&(ua[:,1]<y1)
        if m.sum()>5: q=ub[m].reshape(-1,2); print(n,m.sum(),len(m),q.min(0).round(4),q.max(0).round(4))
