# 獅子の体に登る名無しを、ゲームの位置のまま撮る: cl.py 番号
import os,sys,re,numpy as np
S=os.environ['S']; n=int(sys.argv[1]); sys.argv=['t','clm%d'%n]+(['--fast'] if len(sys.argv)<3 else [])
s=open('tools/tale_shot.py').read().split("exec(open(f'{D}/tale_scenes.py'")[0]; exec(compile(s,'tools/tale_shot.py','exec'))
L=[l for l in open(S+'/r/rd1.log',errors='ignore') if l.startswith('SNAP')]
SH=[('31.60','climb'),('32.93','climb'),('34.27','climb'),('36.27','idle'),('31.27','climb'),('33.60','climb')]
t,cl=SH[n]; l=[q for q in L if q.split()[1]==t][0]; w=l.split(); clip,e=w[2],float(w[3]); c=[float(v) for v in re.findall(r'-?[\d.]+(?:e-?\d+)?',l.split('CFrame(')[1])]
C=A([[-1,0,0],[0,0,1],[0,1,0.]]); p=C@A(c[:3])/3.2; Rm=C@A(c[3:12]).reshape(3,3)@C.T
import json as j
man('shishi',(0,0,0),(0,-1),clip=clip,u=0,s=12) if 0 else None
import preview_mob as pm; nn=len(pm.load('shishi')[7][clip+'_R']); man('shishi',(0,0,0),(0,-1),clip=clip,u=min(1,e*30/(nn-1)),s=12)
fr=(c[1]/3.2/1.165)%1; k='idle_0.2' if cl=='idle' else 'climb_'+min(('0.1','0.35','0.6','0.85'),key=lambda q:abs((float(q)-fr+.5)%1-.5))
z=np.load(f'{S}/hb_{k}.npz'); o=solid((z['V']@Rm.T),z['F'],z['U'],cv2.imread(S+'/hb_tex.png'),'hb',tuple(p),(0,-1))
print(t,clip,e,p,k); out=Rm@A([0,1,0.]); out=out if cl=='idle' else -out; out=-A(Rm@A([0,-1.,0]))
prim('plane',mat('g',(.10,.09,.08)),(0,0,0),(60,60,1)); sd=np.sign(p[0]) or 1
q=p+[0,0,.8]; cam=q+A([sd*3.6,-3.4,1.0]) if cl=='climb' else q+A([sd*3.2,-5.5,2.4])
lamp(tuple(q+A([sd*6,-7,8])),WARM if 0 else (1,.82,.62),4200,3,'AREA',tuple(q)); lamp(tuple(q+A([sd*5,6,4])),(.6,.75,1),1500,2,'AREA',tuple(q)); shoot(tuple(cam),tuple(q),52,(.10,.11,.13),ex=.5)
