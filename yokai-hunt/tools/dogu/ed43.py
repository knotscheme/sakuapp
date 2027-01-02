import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/shared/Stage5.luau',("tea = { -3, 82.7 },","tea = { -3, 82.7 },\ncall = { 0, 107 },"))
ed('rbx/src/server/Quest.luau',('fight("honeonna", 0, 106)','fight("honeonna", 0, 111)'))
ed('rbx/src/client/Fx.luau',("-- 妖怪の最期：青い炎に包まれ","""-- 静かに舞い落ちる雪。host の広さから湧く
function Fx.snow(host: BasePart, size: Vector3, rate: number): ParticleEmitter
	host.Size = size
	local s = Instance.new("ParticleEmitter")
	s.Texture, s.Rate, s.Lifetime, s.Speed, s.EmissionDirection, s.SpreadAngle = SPARK, rate, NumberRange.new(5, 8), NumberRange.new(2.4, 4.6), Enum.NormalId.Bottom, Vector2.new(24, 24)
	s.Color, s.LightEmission, s.LightInfluence, s.Brightness = ColorSequence.new(Color3.fromRGB(232, 240, 248)), 0.35, 0.4, 1.2
	s.Size, s.Transparency, s.Acceleration, s.Shape, s.ShapeStyle = seq(0, 0.13, 0.5, 0.17, 1, 0.1), seq(0, 1, 0.1, 0.15, 0.85, 0.25, 1, 1), Vector3.new(0.35, -0.2, 0.2), Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	s.Parent = host
	return s
end
-- 吐き出す炎。芯は明るい黄、外は朱、先は煤になって消える
function Fx.flame(p: Vector3, dir: Vector3, k: number)
	burst(p, 6, { Texture = SMOKE, Lifetime = NumberRange.new(0.28, 0.6), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180), Drag = 1.6, Acceleration = dir * 74 * k + Vector3.new(0, 6, 0), Size = seq(0, 0.6 * k, 0.6, 2.7 * k, 1, 3.6 * k), Transparency = seq(0, 0.1, 0.5, 0.35, 1, 1), LightEmission = 0.95, LightInfluence = 0, Brightness = 2.2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 150)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 128, 44)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 26, 10)) }) })
	burst(p, 5, { Texture = SPARK, Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(3, 12), SpreadAngle = Vector2.new(60, 60), Drag = 1, Acceleration = dir * 60 * k + Vector3.new(0, 8, 0), Size = seq(0, 0.4, 1, 0), LightEmission = 1, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 190, 90)) })
end
-- 地に残って燃える、わだちの火
function Fx.scorch(p: Vector3, k: number)
	burst(p + Vector3.new(0, 0.2, 0), 7, { Texture = SMOKE, Lifetime = NumberRange.new(0.45, 1.0), Speed = NumberRange.new(3 * k, 9 * k), SpreadAngle = Vector2.new(16, 16), EmissionDirection = Enum.NormalId.Top, Drag = 2, Size = seq(0, 1.4 * k, 0.3, 1.9 * k, 1, 0.3), Transparency = seq(0, 0.15, 0.6, 0.35, 1, 1), LightEmission = 0.95, LightInfluence = 0, Brightness = 2, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 130)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 110, 36)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 20, 8)) }) })
	burst(p, 4, { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(5, 15), SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Top, Drag = 1.4, Size = seq(0, 0.4, 1, 0), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 170, 76)) })
end
-- 氷の花：地から、透きとおる結晶が束になって突き出し、割れて散る
local ICE, ICEHOT = Color3.fromRGB(176, 214, 240), Color3.fromRGB(226, 244, 255)
function Fx.bloom(p: Vector3, k: number, sec: number?)
	sec = sec or 0.9
	for i = 1, 5 do
		local r = bit("RockB") or Fx.spot(p)
		for _, o in r:GetChildren() do o:Destroy() end
		local a = i / 5 * 6.283 + rng:NextNumber(-0.4, 0.4)
		local h = (i == 1 and 4.4 or rng:NextNumber(2.2, 3.4)) * k
		r.Anchored, r.CanCollide, r.CastShadow, r.Material, r.Color, r.Transparency, r.Reflectance = true, false, false, Enum.Material.Glass, i % 2 == 0 and ICE or ICEHOT, 0.28, 0.08
		r.Size = Vector3.new(0.62 * k, h, 0.5 * k)
		local lean = i == 1 and rng:NextNumber(-0.12, 0.12) or rng:NextNumber(0.35, 0.62)
		local cf = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, h * 0.36, 0)
		r.CFrame = cf * CFrame.new(0, -h, 0)
		r.Parent = holder
		Tween:Create(r, TweenInfo.new(0.09 + i * 0.012, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
		task.delay(sec :: number, function() Tween:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, h * 0.9, 0.1) }):Play() end)
		Debris:AddItem(r, (sec :: number) + 0.4)
	end
	local g = Fx.spot(p + Vector3.new(0, 1, 0), 0.7)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = ICE, 13 * k, 2.6, g
	Tween:Create(l, TweenInfo.new(0.6), { Brightness = 0 }):Play()
	Fx.chill(p + Vector3.new(0, 0.8, 0), k)
end
-- 冷気と、細かな氷の粒
function Fx.chill(p: Vector3, k: number, dir: Vector3?)
	burst(p, 5 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = (dir or Vector3.zero) * 12 + Vector3.new(0, -2, 0), Size = seq(0, 0.7 * k, 1, 3.4 * k), Transparency = seq(0, 0.55, 0.5, 0.75, 1, 1), LightEmission = 0.35, LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(ICEHOT, ICE) })
	burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 1.1), Speed = NumberRange.new(5, 18), SpreadAngle = Vector2.new(180, 180), Drag = 2.4, Acceleration = (dir or Vector3.zero) * 9 + Vector3.new(0, -12, 0), Size = seq(0, 0.34, 0.6, 0.24, 1, 0), LightEmission = 0.8, LightInfluence = 0.1, Color = ColorSequence.new(ICEHOT, ICE) })
end
-- 地を走る霜の筋。通った所に、氷の花が咲いていく
function Fx.frost(p: Vector3, dir: Vector3, len: number, speed: number, k: number)
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		for d = 2.2, len, 2.6 do
			Fx.bloom(p + dir * d + side * rng:NextNumber(-0.4, 0.4), k * (0.6 + 0.4 * d / len), 0.55)
			Fx.sound("kin", p + dir * d, 0.12, 1.5 + rng:NextNumber(0, 0.4))
			task.wait(2.6 / speed)
		end
	end)
end
-- 妖怪の最期：青い炎に包まれ"""),
('	if Stage.n == 4 then return y > -70 and "step_wood" or "step" end\n','	if Stage.n == 4 then return y > -70 and "step_wood" or "step" end\n	if Stage.n == 5 then return y > 84.8 and "step_snow" or y > -88 and "step_wood" or "step" end\n'))
ed('rbx/src/client/Mobs.luau',
("	elseif h.kind == \"lines\" and m.def.attacks[m.plan.attack].wind then","""	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].ice then -- 撥のひと打ちが、霜の筋になって走る
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			Fx.frost(ground(at.X, at.Z), Vector3.new(lx, 0, lz), h.len * M, h.speed * M * m.plan.s, 0.75)
		end
		Fx.sound("sham" .. h.n % 3 + 1, m.spot, 1.2)
	elseif h.kind == "ring" and m.def.attacks[m.plan.attack].ice then
		for k = 1, 3 do task.delay((h.to - h.from) / m.plan.s * (k - 0.4) / 3, function()
			for i = 1, 4 + k * 3 do local a = i / (4 + k * 3) * 6.283 + k; Fx.bloom(ground(at.X, at.Z) + Vector3.new(math.cos(a), 0, math.sin(a)) * h.r * M * k / 3, 0.7 + 0.16 * k, 0.6) end
		end) end
		Fx.sound("sham3", m.spot, 1.4, 0.7); Fx.sound("break", at, 0.6, 1.4); Fx.hit(0.8)
	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].wind then"""),
("		if m.kind == \"tsuchigumo\" then -- 地にもぐって","""		if m.kind == "honeonna" and m.alive then -- 打掛を翻すと、姿が消える。足あとと、爪弾く音だけが残る
			local hid = o:GetAttribute("Veil") == true
			if hid ~= (m.veil == true) then
				m.veil = hid
				Fx.chill(m.cf.Position + Vector3.new(0, 2 * M, 0), hid and 3 or 4); Fx.sound("rustle", m.spot, 1.1, hid and 0.8 or 1.1)
				if not m.shell then m.shell = {}; for _, q in m.p.model:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 1 then table.insert(m.shell, q) end end end
			end
			local v = math.clamp((m.fade or 0) + (hid and dt / 0.45 or -dt / 0.22), 0, 1)
			if v ~= m.fade and m.shell then for _, q in m.shell do q.Transparency = v; q.CastShadow = v < 0.5 end end
			m.fade = v
			if hid then
				local gone = Vector3.new(m.cf.X - (m.fx or m.cf.X), 0, m.cf.Z - (m.fz or m.cf.Z)).Magnitude
				if not m.fx or gone > 1.15 * M then
					m.fx, m.fz, m.side = m.cf.X, m.cf.Z, -(m.side or 1)
					local q = Fx.spot(ground(m.cf.X, m.cf.Z) + m.cf.RightVector * 0.28 * M * m.side + Vector3.new(0, 0.04, 0), 5.5) :: any
					q.Size, q.CFrame, q.Color, q.Material, q.Transparency = Vector3.new(0.34 * M, 0.05, 0.72 * M), CFrame.new(q.Position) * m.cf.Rotation, Color3.fromRGB(92, 108, 132), Enum.Material.Snow, 0.1
					Fx.chill(q.Position + Vector3.new(0, 0.4, 0), 0.7); Fx.sound("step_snow", q.Position, 0.7, 0.8)
				end
				m.pl = (m.pl or 0.2) - dt
				if m.pl <= 0 then m.pl = 0.8 + math.random() * 0.5; Fx.sound("sham" .. math.random(1, 3), m.cf.Position + Vector3.new(0, 4, 0), 1.1, 0.96 + math.random() * 0.08) end
			else m.fx = nil end
		end
		local ab = m.plan.attack and m.def.attacks[m.plan.attack]
		if ab and ab.burn and m.alive and e > 1.12 and e < 2.1 then -- 朧車：燃える輪が、床に火のわだちを引く
			m.rut = (m.rut or 0) - dt
			if m.rut <= 0 then
				m.rut = 0.05
				for i = -1, 1, 2 do Fx.scorch(ground(m.cf.X, m.cf.Z) + m.cf.RightVector * i * 0.62 * (m.def.size or 1) * M, 1.3) end
				Fx.hit(0.25)
			end
		end
		if m.kind == "tsuchigumo" then -- 地にもぐって"""),
("		if a then for i, h in a.hits do","""		if a and a.fire and e > a.fire and e < a.fire + 0.72 and m.alive then -- 破れた口から噴く、朱の炎
			local dx, dz = Rules.dir(m.face)
			if not m.sprayed then m.sprayed = true; Fx.sound("musou", m.spot, 0.35, 1.7) end
			m.puff = (m.puff or 0) - dt
			if m.puff <= 0 then m.puff = 0.05; Fx.flame(m.p:at("Jaw").Position, Vector3.new(dx, -0.10, dz), 1.05) end
		end
		if a then for i, h in a.hits do"""),
("		if m.alive and m.top and not m.over then\n			local d = Vector3","		if m.alive and m.top and not m.over and not m.veil then\n			local d = Vector3"))
