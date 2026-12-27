import os; exec(open(os.environ['S']+'/arcs.py').read().split("for c,f,to in")[0])
for c in ('kyubi_1','kyubi_2','kyubi_3','kyubi_4'):
    p,r=tip(c); print(c,np.round(np.linalg.norm(np.diff(p,axis=0),axis=1)*30,1)[:32].tolist())
