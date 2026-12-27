import sys; dz,gz,hp=map(float,sys.argv[1:4]); bb=sys.argv[4]; tm=sys.argv[5]; sys.argv=['x','oni']; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
s=open('/home/user/sakuapp/yokai-hunt/tools/motion.py').read(); h=(1-dz*dz)**.5
for a,b in (("(58, -170, -262), (-.04, -.84, -.54)",f"(58, -170, {gz}), (-.04, {-h}, {-dz})"),("(60, -166, -264), (-.04, -.84, -.54)",f"(60, -166, {gz-2}), (-.04, {-h}, {-dz})")):
    assert a in s; s=s.replace(a,b)
assert "Z*48*e" in s; s=s.replace("Z*48*e",f"Z*{hp}*e"); s=s.replace("(1.26, (18, 0, -6)), (1.42, (9, 0, -4)), (1.8, (12, 0, -4))",f"(1.24, ({bb}, 0, -6)), (1.42, ({bb}, 0, -4)), (1.8, ({bb}, 0, -4))").replace("(1.28, (58,",f"({tm}, (58,"); import types; m=types.ModuleType('motion'); m.__file__='/home/user/sakuapp/yokai-hunt/tools/motion.py'; sys.modules['motion']=m; exec(compile(s,m.__file__,'exec'),m.__dict__)
from preview_anim import *
st=ALL['oni']()['slam'][0]; print(dz,gz,[(i,round(float(pose_mesh(q)[2][:,2].min())/870*350)) for i,q in enumerate(st) if i in (36,37,38,39,40,41,42,44,48,55)],flush=True)
