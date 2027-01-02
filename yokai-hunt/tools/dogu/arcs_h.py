import re,base64,numpy as np
from scipy.spatial.transform import Rotation as Ro
R='/home/user/sakuapp/yokai-hunt/rbx/src/shared/Motion/hero/'; t=open(R+'init.luau').read(); N=re.findall(r'"(\w+)"',t.split('rest')[0]); w=N.index('Weapon')
def tip(c):
    s=open(R+c+'.luau').read(); m=int(re.search(r'n = (\d+)',s)[1]); a=np.frombuffer(base64.b64decode(re.search(r'data = "([^"]+)"',s)[1]),'<i2').reshape(m,-1,7).astype(float); r=np.array([float(x) for x in re.search(r'root = \{([^}]*)',s)[1].split(',')]).reshape(-1,2)
    return a[:,w,:3]/4000+Ro.from_quat(a[:,w,3:]/32767).apply([0,.7,0]), r
for c,f,to in (('hatsuhi_1',.1,.6),('hatsuhi_2',.1,.6),('hatsuhi_3',.05,.75),('hatsuhi_4',.2,.9),('hataori_1',.1,.6)):
    p,r=tip(c); i=np.arange(int(f*30),int(to*30)+2); v=np.linalg.norm(np.diff(p,axis=0),axis=1)*30; k=v.argmax() 
    q=p[max(0,k-3):k+5]; d=q[-1]-q[0]; print(c,'peak',round(k/30,2),'v',v[i].round(0).tolist(),'right->',round(d[0],2),'up',round(d[1],2),'tilt',round(np.degrees(np.arctan2(d[1],d[0])),0), 'len',len(p)/30, 'root',(-r[min(len(r)-1,int(to*30))][1]).round(2))
print()
for c in ('hatsuhi_1','hatsuhi_2','hatsuhi_3','hatsuhi_4','kyubi_1','kyubi_3'):
    p,r=tip(c); print(c,[(round(k/30,2),*p[k].round(1)) for k in range(4,20)])
