# hair.py 段(2..5) from to step → $S/hair.jpg : 試し斬りの髪・刀を、ゲームの計算のまま描く
import os,re,sys,json,subprocess,numpy as np,cv2
S=os.environ['S']; R='/home/user/sakuapp/yokai-hunt/rbx/'; N,a,b,st=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
t=open(R+'tests/sim.luau').read()
hook='''shots.hair = function()
	rich(); G.open("forge"); G.pick(1); G.pick(13); local K = env.require(clientDir.Kami); local old, rows, n = K.step, {}, 0
	local function v(p) return { p.X, p.Y, p.Z } end
	G.try(); tick(0.5); local Tr = env.require(clientDir.Trial); Tr.show(({ "all", "slash", "heavy", "ougi", "musou" })[tonumber(process.env.N)])
	K.step = function(self, dt, w, saya, root)
		old(self, dt, w, saya, root); n += 1
		if n % 2 == 0 then
			local c = workspace_.CurrentCamera.CFrame
			local r = { n = n, cam = { v(c.Position), v(c.RightVector), v(c.UpVector), v(c.LookVector) }, w = { v(w.Position), v(w.UpVector), v(w.RightVector) }, root = v(root.Position), chain = {}, locks = {}, heat = self.heat, len = self.len * self.m, saya = saya and { v(saya.Position), v(saya.UpVector) } }
			for i, p in self.x do r.chain[i] = v(p) end
			for i, l in self.locks do if l.a.WorldCFrame then r.locks[i] = { a = v(l.a.WorldCFrame.Position), da = v(l.a.WorldCFrame.RightVector), b = v(l.b.WorldCFrame.Position), db = v(l.b.WorldCFrame.RightVector), c0 = l.k.CurveSize0, c1 = l.k.CurveSize1, w0 = l.k.Width0, w1 = l.k.Width1 } end end
			table.insert(rows, r)
		end
	end
	tick(9); fs.writeFile(process.env.OUT, serde.encode("json", rows)); print("エラー", errors, #rows); process.exit(0)
end
'''
ws='workspace' if 'workspace_' not in t else 'workspace_'
i=t.index('\t\tshots.trial = function()'); hook=hook.replace('workspace_', os.environ.get('WS','env.workspace')); open(R+'tests/sim_hair.luau','w').write(t[:i]+hook+t[i:])
p=subprocess.run([S+'/lune/bin/lune','run','tests/sim_hair.luau','1','30','1','village','touch','new'],cwd=R,env={**os.environ,'UI':'hair','N':N,'OUT':S+'/hair.json'},capture_output=True,text=True,errors='replace',timeout=100); os.remove(R+'tests/sim_hair.luau'); print((p.stdout+p.stderr)[-2500:])
D=json.load(open(S+'/hair.json')); print(len(D)); tex=[cv2.imread(f'{R}../art/rbx/ui/{n}.png',-1) for n in('fx_kami','fx_kami2')]; A=np.array; out=[]
for r in D[a:b:st]:
    W=400; im=np.full((W,W,3),(70,60,54),np.uint8).astype(np.float32); q0=A(r['root'])+[0,3,0]; c=q0+A([9.,2.5,-9.]); z=q0-c; z/=np.linalg.norm(z); x=np.cross(z,[0,1,0]); x/=np.linalg.norm(x); y=np.cross(x,z); f=W*.5/np.tan(np.radians(float(os.environ.get('FOV','40')))/2)
    P=lambda p:(lambda d:(W/2+d@x/(d@z)*f,W/2-d@y/(d@z)*f))(A(p)-c)
    q=A(r['root']); cv2.line(im,*[tuple(int(v) for v in P(q+[0,h,0])) for h in(0,5.0)],(120,110,100),14)
    o,u,s=[A(v) for v in r['w']]; cv2.line(im,*[tuple(int(v) for v in P(p)) for p in(o,o+u*r['len'])],(90,140,255),4); cv2.line(im,*[tuple(int(v) for v in P(p)) for p in(o,o-u*.29*3.2)],(20,20,160),6)
    for i,l in reversed(list(enumerate(r['locks']))):
        t_=np.linspace(0,1,24)[:,None]; p0,p3=A(l['a']),A(l['b']); p1=p0+A(l['da'])*l['c0']; p2=p3-A(l['db'])*l['c1']; B=(1-t_)**3*p0+3*(1-t_)**2*t_*p1+3*(1-t_)*t_**2*p2+t_**3*p3; T=np.gradient(B,axis=0); sd=np.cross(T,B-c); sd/=np.linalg.norm(sd,axis=1,keepdims=True)+1e-9; w=(l['w0']+(l['w1']-l['w0'])*t_)/2; U,V=[A([P(p) for p in B+k*sd*w],np.float32) for k in(1,-1)]; X=tex[1-(i+1)%2]; hh,ww=X.shape[:2]
        for k in range(23):
            src=A([[k/23*ww,0],[(k+1)/23*ww,0],[(k+1)/23*ww,hh],[k/23*ww,hh]],np.float32); dst=A([U[k],U[k+1],V[k+1],V[k]],np.float32)
            if not np.isfinite(dst).all() or abs(dst).max()>4000: continue
            H=cv2.getPerspectiveTransform(src,dst); m=np.zeros((W,W),np.uint8); cv2.fillConvexPoly(m,np.round(dst).astype(np.int32),1); I=cv2.warpPerspective(X,H,(W,W)); al=I[...,3:]/255.*m[...,None]; im=im*(1-al)+I[...,:3]*al
    im=im.astype(np.uint8); cv2.putText(im,f"{r['n']} h{r['heat']}",(8,24),0,.7,(255,255,255),1); out.append(im)
c=6; out+= [np.zeros_like(out[0])]*(-len(out)%c); cv2.imwrite(S+'/hair.jpg',np.vstack([np.hstack(out[i:i+c]) for i in range(0,len(out),c)]))
