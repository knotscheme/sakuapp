--!strict
-- 刀「返り灯」の灯り。斬るたび、体のまわりを巡る灯台の光が強くなり、溜め斬りで、ひと巡りして四方を斬る（数はサーバーが数える。ここは姿だけ）
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared").Config)
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Kaeri = {}
local HOT, CORE, SEA = Color3.fromRGB(255, 164, 62), Color3.fromRGB(255, 236, 184), Color3.fromRGB(120, 178, 198)
local TAU = math.pi * 2
local TOP = C.arts.meguri[1]
local live: { [any]: any } = {}
local function out(a: number): Vector3 return Vector3.new(-math.sin(a), 0, -math.cos(a)) end
-- 一筋の光。根元は細く、先で広がって消える
local function ray(host: Part): any
	local a, b, r = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = host, host
	r.Attachment0, r.Attachment1, r.FaceCamera, r.Segments, r.LightEmission, r.LightInfluence = a, b, true, 1, 0.8, 0
	r.Color = ColorSequence.new(CORE, HOT)
	r.Parent = host
	return { a = a, b = b, r = r }
end
local function aim(q: any, from: Vector3, dir: Vector3, len: number, wide: number, see: number)
	q.a.WorldPosition, q.b.WorldPosition = from + dir * 0.5, from + dir * len
	q.r.Width0, q.r.Width1 = wide * 0.10, wide
	q.r.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - see), NumberSequenceKeypoint.new(0.6, 1 - see * 0.45), NumberSequenceKeypoint.new(1, 1) })
end
-- 毎コマ。n: こもった灯り（八で満ちる）, chest: 胸の位置
function Kaeri.follow(key: any, n: number, chest: Vector3, dt: number)
	local a = live[key]
	if not a then
		if n <= 0 then return end
		local h = Fx.spot(chest)
		local l = Instance.new("PointLight")
		l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = HOT, false, 0, 8, h
		a = { host = h, lamp = l, list = { ray(h), ray(h) }, t = 0, n = 0, k = 0 }
		live[key] = a
	end
	a.t += dt
	if n > a.n then -- 灯りが一つ強くなる
		Fx.card(chest, "glint", 3 + n * 0.5, math.random(0, 90), CORE, 0.24, 1.6, 2, true)
		if n >= TOP then Fx.sound("bell", chest, 0.35, 1.5); Fx.hoop(chest - Vector3.new(0, 2.4, 0), 1.5, 9, 0.45, 0.6, HOT) elseif n % 2 == 0 then Fx.sound("hi_tomoru", chest, 0.3, 0.9 + n * 0.05) end
	end
	a.n = n
	a.k += (n / TOP - a.k) * (1 - math.exp(-dt * (n > 0 and 9 or 16)))
	if n <= 0 and a.k < 0.03 then a.host:Destroy(); live[key] = nil return end
	a.host.Position = chest
	a.lamp.Brightness, a.lamp.Range = 0.4 + 1.5 * a.k, 9 + 17 * a.k
	for i, q in a.list do aim(q, chest, out(a.t * (1.1 + 0.9 * a.k) + i * math.pi), (1.3 + 2.5 * a.k) * M, (0.35 + 1.0 * a.k) * M, 0.16 + 0.46 * a.k) end
end
function Kaeri.drop(key: any) local a = live[key]; if a then a.host:Destroy(); live[key] = nil end end
-- 溜め斬り：灯台の光が、一周する。f: はじめに向く方, sec: 一周の秒
function Kaeri.meguri(p: Vector3, f: Vector3, n: number, mine: boolean)
	local k, far, sec = 0.5 + 0.5 * n / TOP, C.arts.meguri[3] * M, 0.46
	local h, l = Fx.spot(p, 1.6), Instance.new("PointLight")
	l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = CORE, false, 3 * k, 46 * k, h
	local fan = {}
	for i = 1, 9 do fan[i] = ray(h) end -- 一筋の光と、後を引く残り
	local at, low = math.atan2(-f.X, -f.Z), p - Vector3.new(0, 2.6, 0)
	Fx.sound("swing_kaeribi", p, 1, 0.7); Fx.sound("hi_tobu", p, 0.8, 0.6); Fx.sound("bell", p, 0.5 * k, 0.8)
	Fx.card(p, "burst", 9 * k, math.random(0, 360), CORE, 0.26, 1.7, 3, true)
	task.spawn(function()
		local t, next_ = 0, 0
		while t < sec + 0.24 and h.Parent do
			t += math.min(0.05, task.wait())
			local u = math.min(1, t / sec)
			local turn = TAU * (1 - (1 - u) ^ 1.6)
			local fade = 1 - math.clamp((t - sec) / 0.24, 0, 1)
			for i, q in fan do
				local lag = (i - 1) * 0.115
				local see = (i == 1 and 0.95 or 0.60 * (1 - i / 11)) * k * fade * (turn > lag and 1 or 0)
				aim(q, p, out(at + math.max(0, turn - lag)), far * (0.55 + 0.45 * math.min(1, t / 0.1)) * (i == 1 and 1 or 0.96), (i == 1 and 2.0 or 2.5) * M * k, see)
			end
			l.Brightness = 3 * k * fade
			while next_ < 10 and turn >= next_ / 10 * TAU do -- 光の通った所から、波しぶきと灯が立つ
				local d = out(at + next_ / 10 * TAU) * far * (next_ % 2 == 0 and 0.55 or 0.80)
				Fx.motes("ember", p + d, out(at + next_ / 10 * TAU + 1.4), 0.9 * k); Fx.geyser(low + d, (0.5 + next_ % 2 * 0.2) * k, next_ % 2 == 0 and HOT or SEA, Color3.fromRGB(24, 58, 78))
				next_ += 1
			end
		end
		h:Destroy()
	end)
	task.delay(0.30, function()
		Fx.hoop(low + Vector3.new(0, 0.4, 0), 3, far, 0.5, 1.1 * k, CORE); Fx.hoop(low + Vector3.new(0, 0.8, 0), 2, far * 0.72, 0.6, 0.8 * k, SEA); Fx.dust(low, 1.5 * k)
		Fx.sound("cut_heavy", p, 0.95 * k, 0.88); Fx.sound("splash", p, 0.8 * k, 0.75)
		if mine then Fx.hit(0.6 + n * 0.1) end
	end)
end
-- 奥義：夜の海の上を、灯台の光が巡りつづける。stop() で消える
function Kaeri.tower(mid: Vector3): any
	local o: any = { on = true }
	local top = mid + Vector3.new(0, 9, 0)
	local h = Fx.spot(top, 9)
	local list = { ray(h), ray(h) }
	local l = Instance.new("PointLight")
	l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = HOT, false, 1.6, 50, h
	function o.stop() o.on = false end
	task.spawn(function()
		local t, a = 0, 0
		while h.Parent and a >= 0 do
			local dt = math.min(0.05, task.wait())
			t += dt
			a = o.on and math.min(1, a + dt / 0.4) or a - dt / 0.35
			for i, q in list do aim(q, top, (out(t * 2.2 + i * math.pi) - Vector3.new(0, 0.32, 0)).Unit, 11 * M, 3.4 * M, 0.55 * math.max(0, a)) end
			l.Brightness = 1.6 * math.max(0, a)
		end
		h:Destroy()
	end)
	return o
end
return Kaeri
