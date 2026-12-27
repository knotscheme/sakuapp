# 形のデータだけを取り出す（プログラムは動かさない）
import tarfile,json,zipfile,io,os,numpy as np
S=os.environ['S']; t=tarfile.open(S+'/mhdl/mhd.tgz'); d=json.load(t.extractfile('package/public/data/models/human_full_size.json'))
V=np.array(d['vertices']).reshape(-1,3); uv=np.array(d['uvs'][0]).reshape(-1,2); F=[];UV=[];MT=[]; f=d['faces']; i=0
while i<len(f):
    b=f[i]; i+=1; assert b&1 and not b&~11,b; q=f[i:i+4]; i+=4; m=f[i]; i+=1; F.append(q); MT.append(m); UV.append(f[i:i+4]); i+=4
names=[x['name'] for x in d['bones']]; W=np.zeros((len(V),len(names))); si=np.array(d['skinIndices']).reshape(-1,4); sw=np.array(d['skinWeights']).reshape(-1,4)
for k in range(4): W[np.arange(len(V)),si[:,k]]+=sw[:,k]
mat=[m['DbgName'] for m in d['materials']]; T=zipfile.ZipFile(io.BytesIO(zipfile.ZipFile(S+'/mhdl/mh.whl').read('makehuman/data/targets.npz'))); n=T.namelist(); print(sorted({x.split('/')[1] for x in n})); print([x for x in n if ('macro' in x and 'male-young' in x and 'fe' not in x and 'index' in x)]); print([x[8:-10] for x in n if x.split('/')[1] in('ears','chin','hands','neck','cheek') and 'index' in x])
J={k:v for k,v in d['metadata']['joint_pos_idxs'].items()}
np.savez(S+'/mh/base.npz',V=V,F=np.array(F),UV=np.array(UV),uv=uv,MT=np.array(MT),W=W.astype(np.float32)); json.dump(dict(names=names,mat=mat,J=J),open(S+'/mh/base.json','w'))
def tg(k): 
    a=np.load(io.BytesIO(T.read('targets/'+k+'.index.npy')),allow_pickle=False); b=np.load(io.BytesIO(T.read('targets/'+k+'.vector.npy')),allow_pickle=False); return a,b
a,b=tg('macrodetails/asian-male-young'); print(a.dtype,a.max(),b.dtype,b.shape,np.abs(b).max(),V.min(0),V.max(0)); os.makedirs(S+'/mh/t',exist_ok=True)
for x in n:
    if x.endswith('.index.npy'): k=x[8:-10]; a,b=tg(k); np.savez(S+'/mh/t/'+k.replace('/','__')+'.npz',i=a,v=b)
from PIL import Image; m=[x for x in t.getmembers() if x.name.endswith('young_lightskinned_male_diffuse3.png')][0]; im=Image.open(io.BytesIO(t.extractfile(m).read())); im.load(); print(im.size); im.convert('RGB').save(S+'/mh/skin.png')
