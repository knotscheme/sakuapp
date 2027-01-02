import re
exec(open('/tmp/claude-0/s/610201669388/scratchpad/e_m2.py').read().split("ed('tools/musume_shape.py'")[0])
ed('rbx/src/client/Girl.luau',('Fx.sound("chime", nil, 0.5)','Fx.sound("kin", nil, 0.45); Hud.got({ [k] = n })'))
V='rbx/src/client/Village.luau'
ed(V,('Puppet = Puppet, Act = Act })\n','Puppet = Puppet, Act = Act })\n	local Girl = (require(script.Parent:WaitForChild("Girl")) :: any)({ Hud = Hud, Fx = Fx, Act = Act })\n'),
('NAME = { kaihatsu = "開発者",','NAME = { musume = "女の子", kaihatsu = "開発者",'),('kotaro = 1.5, shiro = 1.0','kotaro = 1.5, musume = 1.4, shiro = 1.0'),
('	local BEATS: { [string]: { any } } = {\n','	local BEATS: { [string]: { any } } = {\n		musume = (require(Shared.Girl) :: any).beat, -- 広場を、行ったり来たり\n'),
('		if n == "kaihatsu" then\n			talking = n','		if n == "musume" then\n			if talking == n then return end\n			talking = n\n			f.p:play("talk", { fade = 0.3, restart = true })\n			Girl.talk(f, function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)\n			return\n		end\n		if n == "kaihatsu" then\n			talking = n'),
('then Dev.reply(s)\n','then Dev.reply(s)\n		elseif k == "girl" and typeof(s) == "string" and typeof(lv) == "number" then Girl.reply(s, lv)\n'))
s=open(V).read(); print(re.findall(r'local Shared[^\n]*',s)[:2], 'local talking' in s, s.index('local Girl')<s.index('local BEATS'))
ed('rbx/src/server/Village.luau',('gift: number? } } = {}','gift: number?, girl: number? } } = {}\n	local Girl = require(Shared.Girl)'),
('		if name == "tell" and (what == "sayo_told"','		if name == "girl" then -- 花の着物の女の子：十五分に一度、拾った物を一つ\n			local now = os.clock()\n			if now - (f.girl or -9) < 0.5 then return end\n			f.girl = now\n			local r = rootOf(p)\n			if not r then return end\n			local o = World.at(0, 0, 0)\n			if Girl.far(-(r.Position.X - o.X) / M, (r.Position.Z - o.Z) / M) > 6 then return end\n			local left = Save.girl(p, os.time())\n			if left > 0 then Fx:FireClient(p, "girl", "wait", left) return end\n			local k, n = Girl.pick(rng, Stage.done(p:GetAttribute("Cleared")))\n			Save.give(p, { [k] = n })\n			task.spawn(Save.flush, p)\n			Fx:FireClient(p, "girl", k, n)\n			return\n		end\n		if name == "tell" and (what == "sayo_told"'))
ed('rbx/src/server/Save.luau',('-- 取引\n','-- 女の子の贈り物：次にもらえるまでの秒を返す。0 なら、いま受け取った事として時刻を書く\nfunction Save.girl(p: Player, now: number): number\n	local b = books[p]\n	if not b or not b.ok then return 60 end\n	local left = (tonumber(b.d.use.girl) or 0) + Girl.wait - now\n	if left > 0 then return math.min(left, Girl.wait) end\n	add(p, { use = { girl = tostring(now) } })\n	return 0\nend\n-- 取引\n'),
('local Codes = require(script.Parent.Codes)\n','local Codes = require(script.Parent.Codes)\nlocal Girl = require(game:GetService("ReplicatedStorage").Shared.Girl)\n'))
ed('rbx/src/server/World.luau',('"sumi", "shiro", "itono", "tanmonoya" } do','"sumi", "shiro", "itono", "tanmonoya", "musume" } do'))
ed('rbx/src/shared/Village.luau',('npc = { tomori','npc = { musume = { -1.5, 6.6, 0, 2 }, tomori'))
s=open('tools/rbx_village.py').read(); s=s.replace("kaihatsu=(-15.7, -10.2, -11, -11.1))","kaihatsu=(-15.7, -10.2, -11, -11.1), musume=(-1.5, 6.6, 0, 2))",1).replace("kaihatsu=1.78)[n]","kaihatsu=1.78, musume=1.2)[n]",1); open('tools/rbx_village.py','w').write(s)
s=open('rbx/tests/sim.luau').read(); s=s.replace('for _, n in { "airobo", "kaihatsu",','for _, n in { "musume", "airobo", "kaihatsu",',1)
a='			Act.OnServerEvent.fire(player, "equip", "blade", "mumei"); r.CFrame = was; tick(0.5)\n		end\n'; assert s.count(a)==1
s=s.replace(a,a+'''		do -- 女の子の、十五分に一度の贈り物
			local r, G9 = root(), env.require(shared.Girl); local was = r.CFrame; local n0, w0 = 0, 0
			local cn = RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, a, b) if k == "girl" then if a == "wait" then w0 = b else n0 += b end end end)
			r.CFrame = CF.new(-15 * 3.2, 2.9, 30 * 3.2); tick(0.6); Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("女の子から離れた所では、もらえない", n0 == 0 and w0 == 0)
			r.CFrame = CF.new(-(G9.beat[1][1] + 1) * 3.2, 2.9, G9.beat[1][2] * 3.2); tick(0.6)
			Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("女の子が、品物をくれる", n0 > 0, n0)
			local was0 = n0; Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("二度目は、十五分待つ", n0 == was0 and w0 > 800 and w0 <= 900, w0)
			for i = 1, 300 do local k, c = G9.pick(Random.new(i), i % 7); if not env.require(shared.Forge).items[k] or c < 1 then ok("女の子の品", false, k) end end
			for i, a in G9.beat do local b = G9.beat[i % #G9.beat + 1]; for t = 0, 1, 0.1 do local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t; for _, s in env.require(shared.Village).solid do local c, q = math.cos(math.rad(s[3])), math.sin(math.rad(s[3])); local dx, dy = x - s[1], y - s[2]; if math.abs(dx * c + dy * q) < s[4] / 2 + 0.2 and math.abs(-dx * q + dy * c) < s[5] / 2 + 0.2 then ok("女の子の道に、物がある", false, `{i} {x} {y}`) end end end end
			cn:Disconnect(); r.CFrame = was; tick(4.5)
		end
''',1); open('rbx/tests/sim.luau','w').write(s)
