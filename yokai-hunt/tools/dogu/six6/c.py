exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('rbx/src/client/Main.client.luau'); r('if Hud.note then Note.close() elseif','if Hud.note then Note.shut() elseif'); r.save()
r=F('rbx/src/client/Mobs.luau')
r('''	elseif h.kind == "ring" and m.def.attacks[m.plan.attack].ice then''','''	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].souls then -- 口から吐く、青い人魂。地を這って走る
		local from = m.p:at("Head").Position
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			local dir = Vector3.new(lx, 0, lz)
			local sec = h.len / h.speed / m.plan.s
			local o = Fx.spot(from, sec + 0.9)
			Fx.aura(o, Color3.fromRGB(150, 214, 240), Color3.fromRGB(40, 90, 150)); local e = Fx.embers(o, Color3.fromRGB(130, 200, 235), 60)
			local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(120, 190, 225), 16, 2.4, false, o
			local a, b = ground(at.X, at.Z) + dir * 1.6 * M + Vector3.new(0, 1.9, 0), ground(at.X, at.Z) + dir * h.len * M + Vector3.new(0, 1.9, 0)
			Tween:Create(o, TweenInfo.new(sec * 0.16, Enum.EasingStyle.Linear), { Position = a }):Play()
			task.delay(sec * 0.16, function() Tween:Create(o, TweenInfo.new(sec * 0.84, Enum.EasingStyle.Linear), { Position = b }):Play() end)
			task.delay(sec, function() e.Rate = 0; Tween:Create(g, TweenInfo.new(0.5), { Brightness = 0 }):Play() end)
		end
		Fx.sound("rustle", m.spot, 0.9, 0.7)
	elseif h.kind == "ring" and m.def.attacks[m.plan.attack].ice then''')
r.save()
