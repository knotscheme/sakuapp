import os,json,numpy as np; S=os.environ['S']; z=np.load(S+'/mh/base.npz'); j=json.load(open(S+'/mh/base.json')); V=z['V'].copy()
def t(k,w):
    a=np.load(S+'/mh/t/'+k.replace('/','__')+'.npz'); V[a['i']]+=a['v']*1e-3*w
t('macrodetails/asian-male-young',1)
for m,w in(('average',.35),('max',.65)): t(f'macrodetails/universal-male-young-{m}muscle-averageweight',w); t(f'macrodetails/proportions/male-young-{m}muscle-averageweight-idealproportions',w*.6)
t('chin/chin-bones-incr',.75); t('chin/chin-prominent-incr',.35); t('chin/chin-width-incr',.35)
for s in 'lr': t(f'cheek/{s}-cheek-volume-decr',.55); t(f'cheek/{s}-cheek-bones-incr',.5)
b=[i for i,m in enumerate(j['mat']) if m=='body']; k=np.isin(z['MT'],b); P=np.c_[V[:,0],-V[:,2],V[:,1]]; F=z['F'][k]; UV=z['UV'][k]
names=[n[:-8] for n in j['names'] if n.endswith('____head')]; W=z['W']; ix=[j['names'].index(n+'____head') for n in names]; print('残り', W.sum()-W[:,ix].sum())
JN=sorted(k_ for k_ in j['J']); jp=np.array([P[j['J'][n]].mean(0) for n in JN]); u,inv=np.unique(F,return_inverse=True); F2=inv.reshape(F.shape)
np.savez_compressed('art/base/human.npz',P=P[u].astype(np.float32),F=F2.astype(np.int32),UV=UV.astype(np.int32),uv=z['uv'].astype(np.float32),W=W[u][:,ix].astype(np.float32),names=names,jn=JN,jp=jp.astype(np.float32))
open('art/base/CREDIT.txt','w').write('human.npz: derived from the MakeHuman base mesh and targets (c) MakeHuman Team, makehumancommunity.org, released as CC0.\nTaken as data only from the packages "makehuman" 1.3.2 (PyPI) and "makehuman-data" 0.0.2 (npm).\n')
print(len(u),len(F2)); print([(n,jp[i].round(2).tolist()) for i,n in enumerate(JN) if n.endswith('____head') and '.R' not in n and not any(q in n for q in('oris','lev','ocul','ris','temp','spec','orb','tong'))])
