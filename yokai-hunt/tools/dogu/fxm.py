import sys,re,base64,numpy as np
from scipy.spatial.transform import Rotation as Ro
R='/home/user/sakuapp/yokai-hunt/rbx/src/shared/Motion/kitsune/'
t=open(R+'init.luau').read(); N=re.findall(r'"(\w+)"',t.split('rest')[0]); rest=np.array([[float(x) for x in v.split(',')] for v in re.findall(r'\{(-?[\d.e-]+,-?[\d.e-]+,-?[\d.e-]+)\}',t)][:len(N)])
s=open(R+'bite.luau').read(); m=int(re.search(r'n = (\d+)',s)[1]); a=np.frombuffer(base64.b64decode(re.search(r'data = "([^"]+)"',s)[1]),'<i2').reshape(m,-1,7).astype(float); P=a[...,:3]/4000
r=np.array([float(x) for x in re.search(r'root = \{([^}]*)',s)[1].split(',')]).reshape(-1,2); print(P.shape,r.shape)
for f in range(0,85,6): print(f,'root',r[f].round(2),*[(k,(P[f,N.index(k)]).round(2).tolist()) for k in ('Hips','Head','Jaw','FPawL','HPawL')])
