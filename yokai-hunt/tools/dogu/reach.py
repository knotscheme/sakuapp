# 立てる所が、全部つながっているか（入口から広げて、番号の付いた所の近くへ届くか）
import re,math,sys
s=open(sys.argv[1]).read()
def grab(k):
    i=s.index('\n'+k+' = {'); j=s.index('{',i); d=0
    for q in range(j,len(s)):
        d+={'{':1,'}':-1}.get(s[q],0)
        if d==0: return s[j:q+1]
def rows(t): return [[(float(x) if re.match(r'^-?[\d.e-]+$',x.strip()) else x.strip().strip('"')) for x in r.split(',') if x.strip()] for r in re.findall(r'\{([^{}]*)\}',t)]
sol,cl,co,h=rows(grab('solid')),rows(grab('clear')),rows(grab('corr')),rows(grab('high')); G=.4
def H(y):
    for a,b in zip(h,h[1:]):
        if a[0]<=y<=b[0]: return a[1]+(b[1]-a[1])*(y-a[0])/(b[0]-a[0])
def edge(x,y):
    d=min(math.hypot(x-c[0],y-c[1])-c[2] for c in cl)
    for c in co:
        ux,uy=c[2]-c[0],c[3]-c[1]; t=min(1,max(0,((x-c[0])*ux+(y-c[1])*uy)/(ux*ux+uy*uy))); d=min(d,math.hypot(x-c[0]-ux*t,y-c[1]-uy*t)-c[4])
    return d
memo={}
def ok(i,j):
    if (i,j) in memo: return memo[i,j]
    x,y=i*G,j*G; r=edge(x,y)<=-.3; z=H(y) if r else None; r=r and z is not None
    if r:
        for b in sol:
            if b[8]!='Floor' and b[2]-b[7]/2<z+1.7 and b[2]+b[7]/2>z+.7:
                q=math.radians(b[3]);dx,dy=x-b[0],y-b[1];u=dx*math.cos(q)+dy*math.sin(q);v=-dx*math.sin(q)+dy*math.cos(q)
                if abs(u)<b[5]/2+.28 and abs(v)<b[6]/2+.28: r=False;break
    memo[i,j]=r; return r
st=(0,round(cl[0][1]/G)); seen={st}; Q=[st]
for i,j in Q:
    for a,b in((1,0),(-1,0),(0,1),(0,-1)):
        n=(i+a,j+b)
        if n not in seen and ok(*n): seen.add(n); Q.append(n)
print('歩ける',len(seen))
p=grab('pt')
for k,x,y in re.findall(r'(\w+) = \{ (-?[\d.]+), (-?[\d.]+)',p): x,y=float(x),float(y); d=min(math.hypot(i*G-x,j*G-y) for i,j in seen); print(k,x,y,'届く' if d<2 else '★届かない',round(d,1))
