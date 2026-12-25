--!strict
-- 音・火花・土煙・墨・画面の揺れ
local RS, Tween, Debris, SoundService = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("Debris"), game:GetService("SoundService")
local Shared = RS:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Fx = { shake = 0, kick = Vector3.zero }
local holder = Instance.new("Folder")
holder.Name = "Fx"
holder.Parent = workspace
local SMOKE, SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"
local rng = Random.new()

function Fx.sound(name: string, at: any?, vol: number?, pitch: number?, loop: boolean?): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(Assets.snd[name] or 0)
	s.Volume, s.PlaybackSpeed, s.Looped = vol or 0.8, (pitch or 1) * (loop and 1 or rng:NextNumber(0.95, 1.05)), loop or false
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 190
	local host: Instance = SoundService
	if typeof(at) == "Vector3" then
		local p = Fx.spot(at, 8)
		host = p
	elseif typeof(at) == "Instance" then
		host = at
	end
	s.Parent = host
	s:Play()
	if not loop then Debris:AddItem(s, 9) end
	return s
end
function Fx.spot(p: Vector3, life: number?): Part
	local o = Instance.new("Part")
	o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.Transparency, o.Size, o.Position, o.CastShadow = true, false, false, false, 1, Vector3.one * 0.2, p, false
	o.Parent = holder
	if life then Debris:AddItem(o, life) end
	return o
end
local seq = function(...): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function burst(p: Vector3, n: number, o: { [string]: any })
	local s = Fx.spot(p, 5)
	local e = Instance.new("ParticleEmitter")
	e.Rate, e.Enabled = 0, false
	for k, v in o do (e :: any)[k] = v end
	e.Parent = s
	e:Emit(n)
end
function Fx.sparks(p: Vector3, k: number?)
	k = k or 1
	burst(p, 34 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.18, 0.55), Speed = NumberRange.new(14, 46), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -70, 0), Drag = 3, Size = seq(0, 0.55, 1, 0.05), Color = ColorSequence.new(Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 120, 30)), LightEmission = 1, Brightness = 6, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(0, 1.6, 1, 1.6) })
	local s = Fx.spot(p, 0.4)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 190, 110), 22, 7 * k
	l.Parent = s
	Tween:Create(l, TweenInfo.new(0.28), { Brightness = 0 }):Play()
end
-- 血は描かない。斬った所から墨と黒い霧、火の粉が散る
function Fx.ink(p: Vector3, dir: Vector3, k: number?)
	k = k or 1
	burst(p, 16 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.35, 0.9), Speed = NumberRange.new(4, 20), SpreadAngle = Vector2.new(70, 70), Drag = 5, Acceleration = Vector3.new(0, 5, 0) + dir * 12, Size = seq(0, 0.5, 0.4, 1.5 * k, 1, 2.2 * k), Transparency = seq(0, 0.15, 0.5, 0.5, 1, 1), Color = ColorSequence.new(Color3.fromRGB(10, 9, 12)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90) })
	burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 1.1), Speed = NumberRange.new(5, 16), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 6, 0), Size = seq(0, 0.28, 1, 0), Color = ColorSequence.new(Color3.fromRGB(255, 110, 40)), LightEmission = 1, Brightness = 3 })
end
function Fx.dust(p: Vector3, k: number?)
	k = k or 1
	burst(p + Vector3.new(0, 0.3, 0), 18 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.8, 2.0), Speed = NumberRange.new(6 * k, 20 * k), SpreadAngle = Vector2.new(82, 82), Drag = 4, Acceleration = Vector3.new(0, 1.5, 0), Size = seq(0, 1.4, 1, 6 * k), Transparency = seq(0, 0.45, 0.4, 0.7, 1, 1), Color = ColorSequence.new(Color3.fromRGB(96, 88, 76)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
end
local function bit(name: string): BasePart?
	local m = RS:FindFirstChild("Models")
	local b = m and m:FindFirstChild("Bits")
	local s = b and b:FindFirstChild(name)
	return s and s:Clone() :: BasePart
end
function Fx.rocks(p: Vector3, n: number, k: number)
	for _ = 1, n do
		local r = bit("RockB") or Fx.spot(p)
		local a, s = rng:NextNumber(0, 6.28), rng:NextNumber(0.25, 0.8) * k
		r.Anchored, r.CanCollide, r.CollisionGroup, r.Size, r.Transparency = false, true, "Default", Vector3.new(1.2, 1, 0.8) * s, 0
		r.CFrame = CFrame.new(p + Vector3.new(math.cos(a), 0.8, math.sin(a)) * rng:NextNumber(0.5, 2.5)) * CFrame.Angles(a, a * 2, 0)
		r.Parent = holder
		r.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 14, rng:NextNumber(16, 38), math.sin(a) * 14) * k
		r.AssemblyAngularVelocity = rng:NextUnitVector() * 12
		Debris:AddItem(r, 2.6)
	end
end
-- 地割れ：走る裂け目に沿って、岩がせり上がり、沈む
function Fx.fissure(p: Vector3, dir: Vector3, len: number, speed: number)
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		for d = 1.5, len, 2.1 do
			local q = p + dir * d + side * rng:NextNumber(-0.7, 0.7)
			local r = bit("RockB") or Fx.spot(q)
			r.Anchored, r.CanCollide, r.Size, r.Transparency = true, false, Vector3.new(rng:NextNumber(1.2, 2.2), rng:NextNumber(2, 3.8), rng:NextNumber(1, 2)), 0
			local cf = CFrame.new(q) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5))
			r.CFrame = cf - Vector3.new(0, 2.6, 0)
			r.Parent = holder
			Tween:Create(r, TweenInfo.new(0.10, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
			task.delay(0.9, function() Tween:Create(r, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = cf - Vector3.new(0, 4, 0) }):Play() end)
			Debris:AddItem(r, 1.9)
			Fx.dust(q, 0.6)
			task.wait(2.1 / speed)
		end
	end)
end
function Fx.ring(p: Vector3, r: number, sec: number)
	for i = 1, 20 do
		local a = i / 20 * 6.283
		local v = Vector3.new(math.cos(a), 0, math.sin(a))
		task.delay(sec * 0.25, Fx.dust, p + v * r * 0.35, 0.5)
		task.delay(sec * 0.7, Fx.dust, p + v * r * 0.75, 0.6)
	end
end
-- 祓いの後：紙の人形になって舞い上がる
function Fx.papers(p: Vector3, n: number)
	for i = 1, n do
		task.delay(i * 0.018, function()
			local h = bit("Hito0") or Fx.spot(p)
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.3, 3.4)
			h.Anchored, h.CanCollide, h.Transparency = true, false, 0
			h.Size *= rng:NextNumber(1.1, 2.2)
			local cf = CFrame.new(p + Vector3.new(math.cos(a) * r, rng:NextNumber(0.5, 9), math.sin(a) * r)) * CFrame.Angles(a, a * 3, a * 2)
			h.CFrame = cf
			h.Parent = holder
			local t = rng:NextNumber(3.5, 7)
			Tween:Create(h, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { CFrame = cf * CFrame.Angles(a * 2, a * 4, a) + Vector3.new(math.cos(a + 1) * 12, rng:NextNumber(14, 34), math.sin(a + 1) * 12), Transparency = 1 }):Play()
			Debris:AddItem(h, t)
		end)
	end
end
function Fx.trail(len: number, color: Color3, life: number): any
	local p = Fx.spot(Vector3.zero)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime, t.MinLength, t.LightInfluence, t.LightEmission = a, b, life, 0.05, 0.4, 0.3
	t.Color, t.Transparency, t.Enabled, t.FaceCamera = ColorSequence.new(color), seq(0, 0.45, 1, 1), false, false
	t.Parent = p
	return { part = p, a = a, b = b, trail = t }
end
-- 斬撃の光：三日月形の帯が、刀の走る向きに現れて消える
-- cf: 中心と向き, tilt: 傾き(度) 0=横 90=縦, r: 大きさ, w: 太さ, back: 逆向きに走る
function Fx.slash(cf: CFrame, tilt: number, r: number, w: number, color: Color3, sec: number, back: boolean?)
	local p = Fx.spot(cf.Position, sec + 0.3)
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(tilt))
	local function at(pos: Vector3, x: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.CFrame = CFrame.fromMatrix(pos, x, Vector3.yAxis)
		a.Parent = p
		return a
	end
	local k = back and -1 or 1
	local a0, a1, a2 = at(Vector3.new(-r * k, 0, r * 0.25), Vector3.new(0, 0, -1)), at(Vector3.new(0, 0, -r), Vector3.new(k, 0, 0)), at(Vector3.new(r * k, 0, r * 0.25), Vector3.new(0, 0, 1))
	local bs = {}
	for i = 1, 2 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = i == 1 and a0 or a1, i == 1 and a1 or a2
		b.CurveSize0, b.CurveSize1, b.Segments, b.FaceCamera = r * 0.6, r * 0.6, 14, true
		b.Width0, b.Width1 = i == 1 and 0.05 or w, i == 1 and w or 0.05
		b.LightEmission, b.LightInfluence, b.Color, b.Transparency = 1, 0, ColorSequence.new(color), NumberSequence.new(1)
		b.Parent = p
		bs[i] = b
	end
	task.spawn(function()
		local t = 0
		while t < sec do
			t += task.wait()
			local head = math.min(1, t / (sec * 0.35)) * 1.15
			local gone = math.max(0, (t - sec * 0.3) / (sec * 0.7))
			for i, b in bs do
				local f = function(u: number): number
					local s = (i - 1 + u) / 2
					if s > head then return 1 end
					return math.clamp(0.05 + gone * (1.6 - s * 0.7), 0, 1)
				end
				b.Transparency = seq(0, f(0), 0.25, f(0.25), 0.5, f(0.5), 0.75, f(0.75), 1, f(1))
			end
		end
		p:Destroy()
	end)
end
-- 斬り口に走る、まっすぐな光
function Fx.streak(a: Vector3, b: Vector3, w: number, color: Color3, sec: number)
	local p = Fx.spot(Vector3.zero, sec + 0.2)
	p.CFrame = CFrame.identity
	local at = {}
	for i, q in { a, a:Lerp(b, 0.5), b } do at[i] = Instance.new("Attachment"); at[i].Position = q; at[i].Parent = p end
	for i = 1, 2 do
		local m = Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments = at[i], at[i + 1], true, 1
		m.LightEmission, m.LightInfluence, m.Color, m.Transparency = 1, 0, ColorSequence.new(color), NumberSequence.new(0.05)
		m.Width0, m.Width1 = i == 1 and 0 or w, i == 1 and w or 0
		m.Parent = p
		Tween:Create(m, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play()
	end
end
-- 無双の間、体から立ちのぼる気
function Fx.aura(host: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = SMOKE, 26, NumberRange.new(0.4, 0.9), NumberRange.new(3, 9), Vector2.new(18, 18)
	e.Color, e.LightEmission, e.LightInfluence = ColorSequence.new(Color3.fromRGB(255, 96, 60), Color3.fromRGB(120, 10, 10)), 0.9, 0
	e.Size, e.Transparency = seq(0, 1.1, 1, 2.6), seq(0, 1, 0.2, 0.72, 1, 1)
	e.Parent = host
	return e
end
Fx.zoom = 0
function Fx.hit(k: number) Fx.shake = math.max(Fx.shake, k); Fx.zoom = math.max(Fx.zoom, k * 4.5) end
return Fx
