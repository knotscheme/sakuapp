import os,sys,json,subprocess; S=os.environ['S']; import kv; from kv import *
C=np.array([[-1.,0,0],[0,0,1],[0,1,0]]); h=1.70/905*3.2; need=set(t[0] for t in TB.values())-set(TB)|{'Hips','Chest','ThighL','ThighR','ShinL','ShinR'}
fr=[];py=[]; d=DG.Dangle(TB,B.J)
for c,N in (('run',60),('slash1',28),('heavy',50)):
    n=len(mv.A[c][0])
    for i in range(N):
        w,s,D,P=body(c,i%n); fr.append({b:[*(C@P[b]*h).tolist(),*(C@D[b]@C.T).ravel().tolist()] for b in need}); d.step(D,P,1/30); py.append({b:(C@d.x[b]*h).tolist() for b in TB})
rest={b:(C@np.array(B.J[b],float)*h).tolist() for b in need|{'HandL','HandR','ForearmL','ForearmR'}}
json.dump(dict(fr=fr,rest=rest),open(S+'/dl.json','w'))
open(S+'/dl.luau','w').write('''local fs,serde,rb,process=require("@lune/fs"),require("@lune/serde"),require("@lune/roblox"),require("@lune/process")
local R="/home/user/sakuapp/yokai-hunt/rbx/src/" local lu=require("@lune/luau")
local V,CF=rb.Vector3,rb.CFrame
local D=lu.load(fs.readFile(R.."shared/Dangles.luau"))()
local src=fs.readFile(R.."client/Dangle.luau"):gsub('require%(game.-%) :: any','_D :: any')
local Dg=lu.load(src,{environment={_D=D,Vector3=V,CFrame=CF}})()
local j=serde.decode("json",fs.readFile("'''+S+'''/dl.json")) local rest={} for k,v in j.rest do rest[k]=V.new(v[1],v[2],v[3]) end
local d=Dg.new("kyubi",rest,3.2) local out={}
for _,f in j.fr do local o={} d:step(1/30,CF.new(),function(n) return CF.new(table.unpack(f[n])) end,function(n,w) end) for _,q in d.list do o[q.name]={q.x.X,q.x.Y,q.x.Z} end table.insert(out,o) end
fs.writeFile("'''+S+'''/dl_out.json",serde.encode("json",out))''')
print(subprocess.run([S+'/lune/bin/lune','run',S+'/dl.luau'],capture_output=True,text=True).stderr[-1500:])
o=json.load(open(S+'/dl_out.json')); print({b:round(float(np.mean([np.linalg.norm(np.array(a[b])-np.array(q[b])) for a,q in zip(o,py)])*100/3.2),1) for b in TB},'cm 平均の差')
