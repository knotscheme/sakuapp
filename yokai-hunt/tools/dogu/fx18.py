import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("(152-a)*.70-64","(152-a)*.98-74")
R("(-ear, .4*ear, 0), (-ear, -.4*ear, 0)","(-ear, .4*ear, 1.1*ear), (-ear, -.4*ear, -1.1*ear)")
R("(-ear, .3*ear+6*S_(-.03), 0)","(-ear, .3*ear+6*S_(-.03), 1.1*ear)"); R("(-ear, -.3*ear+6*S_(-.03), 0)","(-ear, -.3*ear+6*S_(-.03), -1.1*ear)")
R("(-24-4*c, 7, 0)","(-24-4*c, 7, 24)"); R("(-24-4*c, -7, 0)","(-24-4*c, -7, -24)")
open(f,'w').write(s)
f=S+'/roar.py'; s=open(f).read(); R("rx(-30)@ry(12*g_)","rz(33*g_)@rx(-30)@ry(12*g_)"); open(f,'w').write(s)
