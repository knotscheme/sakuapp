# 道の確認：固い物と置物が、歩く道にかかっていないか
import re,math,numpy as np
t=open('rbx/src/shared/Stage7.luau').read()
P=lambda k:[[float(v) for v in r.split(',')] for r in re.findall(r'\{ ([^{}]+) \}',re.search(r'\n'+k+r' = \{(.*)\},',t).group(1))]
C,Q=P('clear'),P('corr')
def seg(x,y,a,b,c,e): u=max(0,min(1,((x-a)*(c-a)+(y-b)*(e-b))/((c-a)**2+(e-b)**2))); return math.hypot(x-a-u*(c-a),y-b-u*(e-b))
sd=lambda x,y:min(min(math.hypot(x-a,y-b)-r for a,b,r in C),min(seg(x,y,*q[:4])-q[4] for q in Q))
n=bad=m2=0
for r in re.findall(r'\{ ([^{}]+) \}',t[t.index('solid = {'):t.index('light = {')]):
    q=[v.strip(' "') for v in r.split(',')]
    if q[-1]=='Floor' or float(q[1])>150:continue
    x,y,z,yaw,tl,w,d,h=map(float,q[:8]); a=math.radians(yaw); n+=1
    m=min(sd(x+u*w/2*math.cos(a)-v*d/2*math.sin(a),y+u*w/2*math.sin(a)+v*d/2*math.cos(a)) for u in np.linspace(-1,1,9) for v in np.linspace(-1,1,9))
    if m<0: bad+=1; print('道にかかる',q[-1],x,y,round(m,2))
for l in re.findall(r'\{ "(\w+)", ([-\d.]+), ([-\d.]+)',t[t.index('list = {'):]):
    x,y=float(l[1]),float(l[2])
    if (x or y) and y<150 and l[0][:3] not in ('Tam', 'Miz', 'Fun') or l[0][:4]=='Fune' and l[0]!='FuneM':
        m2+=1
        if sd(x,y)<-.3: bad+=1; print('道の中',l,round(sd(x,y),2))
print('道の確認：固い物',n,'置物',m2,'不合格',bad)
