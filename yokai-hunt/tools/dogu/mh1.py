import os,sys,json,numpy as np,cv2; S=os.environ['S']; sys.path.insert(0,S); from bv import shade
print(np.load(__import__('io').BytesIO(__import__('zipfile').ZipFile(S+'/mhdl/mh.whl').read('makehuman/data/targets.npz')))['targets.license'] if 0 else '')
z=np.load(S+'/mh/base.npz'); j=json.load(open(S+'/mh/base.json')); V=z['V'].copy()
def t(k,w): 
    a=np.load(S+'/mh/t/'+k.replace('/','__')+'.npz'); i=a['i']; V[i]+=a['v']*1e-3*w
t('macrodetails/asian-male-young',1); 
for m,w in(('average',.4),('max',.6)): t(f'macrodetails/universal-male-young-{m}muscle-averageweight',w); t(f'macrodetails/proportions/male-young-{m}muscle-averageweight-idealproportions',w*.6)
print(sorted(set(j['mat'][m] for m in z['MT']))[:12]); b=[i for i,m in enumerate(j['mat']) if m=='body']; F=z['F'][np.isin(z['MT'],b)]; print(len(F))
P=np.c_[V[:,0],-V[:,2],V[:,1]]; f=np.r_[F[:,[0,1,2]],F[:,[0,2,3]]].astype(np.int32); u=np.unique(f); print(P[u].min(0),P[u].max(0)); H=np.ptp(P[u][:,2]); P=(P-[0,0,P[u][:,2].min()])*905/H
np.savez(S+'/mh/m.npz',P=P,F=F)
cv2.imwrite(S+'/bv.jpg',np.hstack([shade(P,f,a,np.array([0,0,455.]),1.05,700 if a in(0,180) else 500,1000) for a in (0,40,90,180)])); cv2.imwrite(S+'/hv.jpg',np.hstack([shade(P,f,a,np.array([0,-10,820.]),4,560,900) for a in (0,45,90)]+[shade(P,f,a,P[u][P[u][:,0].argmax()]+[-45,0,45],6,500,900,e) for a,e in((0,0),(180,0),(90,0))]))
