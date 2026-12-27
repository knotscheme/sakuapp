import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/client/Climb.luau',
('local J = { up = 30, pull = 92, wind = 0.045 } -- 踏み切りの速さ、重さを減らす分（ふわりと跳ばせる）、沈み込みの秒数','local J = { up = 30, pull = 92, wind = 0.095, run = 0.035 } -- 踏み切りの速さ、重さを減らす分（ふわりと跳ばせる）、その場で沈み込む秒数、駆けながら踏み切る秒数\nlocal T0, T1 = 0.10, 0.66 -- 跳ぶ動きの、足が離れる時と着く時（tools/motion.py の JT0, JT1 と同じ）'),
('return a ~= nil and not a.land and a.t > J.wind + 0.02 end','return a ~= nil and not a.land and a.t > (a.wind or 0) + 0.02 end'),
('	self.air = { t = 0 }\n	Fx.sound("dodge", r, 0.35)','''	local v = r.AssemblyLinearVelocity
	local run = Vector3.new(v.X, 0, v.Z).Magnitude > 1.5 * M or h.MoveDirection.Magnitude > 0.5 and v.Magnitude > 0.8 * M -- 動いている時は、駆ける一歩のまま跳ぶ
	self.air = { t = 0, run = run, wind = run and J.run or J.wind }
	Fx.sound("dodge", r, run and 0.22 or 0.3)'''),
('		if not a.sent and a.t >= J.wind then','''		local v0 = r.AssemblyLinearVelocity
		a.vy, a.sp, a.go = v0.Y, Vector3.new(v0.X, 0, v0.Z).Magnitude / M, h.MoveDirection.Magnitude > 0.1
		if not a.sent and a.t >= a.wind then'''),
('			r.AssemblyLinearVelocity = Vector3.new(v.X, J.up, v.Z)\n			Fx.dust(r.Position - Vector3.new(0, FOOT - 0.1, 0), 0.7)\n','			r.AssemblyLinearVelocity = Vector3.new(v.X, J.up, v.Z)\n			a.vy = J.up\n'),
('			if a.land > 0.4 or a.land > 0.13 and h.MoveDirection.Magnitude > 0.1 then self.air = nil end','			if a.land > 0.44 or a.land > (a.run and not self.drawn and 0 or 0.1) and a.go then self.air = nil end'),
('				Fx.dust(r.Position - Vector3.new(0, FOOT - 0.1, 0), a.drop and 1.2 or 0.8)\n				Fx.sound("rustle", r, 0.6); Fx.sound(Fx.floor(r.Position), r, 0.7, 0.85)','				if a.drop or not a.go then Fx.dust(r.Position - Vector3.new(0, FOOT - 0.1, 0), a.drop and 0.6 or 0.16) end -- 土は、強く降りた時だけ立つ\n				Fx.sound("rustle", r, 0.45); Fx.sound(Fx.floor(r.Position), r, 0.7, 0.85)'),
('''		local t = a.land and 0.60 + a.land or math.min(0.5, a.t * 0.93)
		if drawn then return { name = "jump", time = t, yaw = 0, w = a.land and math.clamp(1 - (t - 0.8) / 0.2, 0, 1) or math.min(1, a.t / 0.05) }, true end
		p:play("jump", { fade = 0.07, speed = 0 })
		p.time = t
		return nil, true
''','''		self.drawn = drawn
		if not a.clip then -- 走りの、いま浮いている足から選ぶ。足が入れ替わらず、一歩が伸びたように見える
			local n = p.name
			local f = (n == "run" and p.time / 0.6 or n == "brisk" and p.time / 0.8 or p.legN == "run" and (p.legT or 0) / 0.6 or 0.8) % 1
			a.clip = a.run and (f >= 0.5 and "boundR" or "boundL") or "jump"
		end
		-- 上がる速さから、宙のどこにいるかを決める（高い所から落ちる時は、着く手前の形で待つ）
		a.u = math.max(a.u or 0, a.drop and math.clamp(a.t * 1.6, 0, 1) or a.t < (a.wind or 0) and 0 or math.clamp((J.up - (a.vy or 0)) / (2 * J.up), 0, 1))
		local t = a.t < (a.wind or 0) and T0 * a.t / a.wind or T0 + (T1 - T0) * a.u * 0.97
		if a.land then
			if a.run and a.go and not drawn then -- 着いた足から、そのまま駆け続ける
				local k = (a.sp or 0) > 3.7 and "run" or "brisk"
				p:play(k, { from = a.clip == "boundR" and 0 or k == "run" and 0.3 or 0.4, restart = true, fade = 0.1 })
				return nil, true
			end
			if a.clip ~= "jump" and not drawn then a.clip = "jump" end -- 駆けて跳んで、着いて止まる
			t = math.min(T1 + a.land, a.clip == "jump" and 1.1 or 0.76)
		end
		if drawn then return { name = a.clip, time = t, yaw = 0, w = a.land and math.clamp(1 - a.land / (a.go and 0.12 or 0.4), 0, 1) or math.min(1, a.t / 0.05) }, true end
		if p.name ~= a.clip then p:play(a.clip, { fade = a.land and 0.12 or a.run and 0.09 or 0.06, speed = 0 }) end
		p.time = t
		return nil, true
'''),
('		if vy > 16 then s.air = { t = J.wind } end\n	else\n		a.t += dt\n','		local v = q.AssemblyLinearVelocity\n		if vy > 16 then s.air = { t = 0, wind = 0, run = Vector3.new(v.X, 0, v.Z).Magnitude > 1.5 * M } end\n	else\n		a.t += dt\n		local v = q.AssemblyLinearVelocity\n		a.vy, a.sp = v.Y, Vector3.new(v.X, 0, v.Z).Magnitude / M\n		a.go = a.sp > 1\n'),
('		if a.land then a.land += dt; if a.land > 0.35 then s.air = nil end','		if a.land then a.land += dt; if a.land > (a.go and (a.run and not drawn and 0 or 0.1) or 0.4) then s.air = nil end'))
