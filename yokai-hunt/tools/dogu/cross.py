# 二の腕が体の内側へ入りすぎていないか：全部の動きを調べる
import os,sys,pickle,numpy as np; S=os.environ['S']; sys.path[:0]=[S,'tools']; import motion
A=pickle.load(open(sys.argv[1] if len(sys.argv)>1 else S+'/hero_all.pkl','rb')); R=motion.Rig('hero'); nz=lambda v:v/np.linalg.norm(v)
print('長さ',R.len['UpperArmR'],'肩',R.j['UpperArmR']-R.j['Chest']); o=[]
for c,v in A.items():
    for i,q in enumerate(v[0]):
        D,P=R.solve(q)
        for k,sg in (('L',1),('R',-1)):
            m=q['Rc'].T@nz(P['Forearm'+k]-P['UpperArm'+k]); h=q['Rc'].T@(P['Hand'+k]-P['UpperArm'+k]); o.append((-sg*m[0],c,k,i,m.round(2),h.round(0)))
print('0.35超',sum(x[0]>.35 for x in o),'0.45超',sum(x[0]>.45 for x in o),'0.6超',sum(x[0]>.6 for x in o),'/',len(o))
b={}
for x in o:
    if x[0]>b.get((x[1],x[2]),(0,))[0]: b[x[1],x[2]]=x
for x in sorted(b.values(),key=lambda x:-x[0])[:45]: print(round(x[0],2),*x[1:])
