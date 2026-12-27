import re,subprocess,cv2,numpy as np,sys
def tab(s): 
    s=s.split('map = {')[1]; return {a:tuple(map(int,b.split(',')[:3])) for a,b in re.findall(r'\["(.)"\] = \{ ([^}]*) \}',s)}
g=lambda c,p: subprocess.run(['git','show',f'{c}:yokai-hunt/{p}'],capture_output=True).stdout
T='灯里門狩支準'
rows=[]
new=tab(open('rbx/src/shared/Glyph.luau').read()); old=tab(g('cd022287~1','rbx/src/shared/Glyph.luau').decode())
for tb,src in ((new,'new'),(old,'old'),(new,'old')):
    r=[]
    for c in T:
        p,x,y=tb[c]; f=f'art/rbx/ui/type_m{p}.png'
        im=cv2.imdecode(np.frombuffer(open(f,'rb').read() if src=='new' else g('cd022287~1',f),np.uint8),-1); r.append(im[y:y+64,x:x+64,3])
    rows.append(np.hstack(r))
cv2.imwrite(f'{sys.argv[1]}/z.png',cv2.resize(np.vstack(rows),None,fx=1.5,fy=1.5)); print([(c,old[c],new[c]) for c in T])
