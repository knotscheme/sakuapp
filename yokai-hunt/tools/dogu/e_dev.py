W={}
def ed(f,*rs):
    s=W.get(f) or open(f).read()
    for a,b in rs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    W[f]=s
ed('shared/Config.luau',('C.village = {','C.group = 341221787 -- コミュニティ。入った人は、里の開発者から結灯をもらえる\nC.village = {'))
ed('server/Village.luau',('	local rng = Random.new()\n','	local rng = Random.new()\n	local GROUP = C.group\n'),('ready: boolean, at: number, forged: number? }','ready: boolean, at: number, forged: number?, gift: number? }'))
ed('client/Village.luau',
 ('	local NAME = { tanmonoya','	local Dev = (require(script.Parent:WaitForChild("Dev")) :: any)({ at = at, Hud = Hud, Fx = Fx, Puppet = Puppet, Act = Act })\n	local NAME = { kaihatsu = "開発者", tanmonoya'),
 ('		local p = Puppet.new(n)\n		p:play(n == "rokurota" and "work" or "idle")\n','		local dev = n == "kaihatsu"\n		local p = dev and Dev.make() or Puppet.new(n)\n		local rest = n == "rokurota" and "work" or dev and "pc_guard" or "idle"\n		p:play(rest)\n'),
 ('yaw = home, rest = n == "rokurota" and "work" or "idle", n = 0','yaw = home, rest = rest, n = 0'),
 ('		if n == "tanmonoya" and not f.chat then\n','		if n == "kaihatsu" then\n			talking = n\n			f.p:play("talk", { fade = 0.35 })\n			Dev.talk(f, function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)\n			return\n		end\n		if n == "tanmonoya" and not f.chat then\n'),
 ('		elseif k == "tell" and typeof(s)','		elseif k == "gift" and typeof(s) == "string" then Dev.reply(s)\n		elseif k == "tell" and typeof(s)'),
 ('	for n in folk do meet(n) end\n','	for n in folk do meet(n) end\n	table.insert(LOOK, Dev.look)\n'))
for f,s in W.items(): open(f,'w').write(s)
