--!strict
-- 刀「結灯」の灯籠：斬った所にともる灯り / 無双の間、まわりを巡る灯籠 / 奥義で夜空へ昇り、降りそそぐ三十一の灯籠
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Toro = {}
local HOT, CORE, AMBER = Color3.fromRGB(255, 170, 74), Color3.fromRGB(255, 240, 208), Color3.fromRGB(255, 142, 52)
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
-- 一つの灯籠。a: 明るさ（0〜1）
local function paper(size: number, lamp: boolean?): any
	local o = Fx.spot(Vector3.new(0, -500, 0))
	local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(size, size), 0, 1.5, 500
	i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_toro or 0), 1
	i.Parent, g.Parent = g, o
	local l: PointLight? = nil
	if lamp then
		local q = Instance.new("PointLight")
		q.Color, q.Range, q.Brightness, q.Shadows, q.Parent = HOT, 13, 0, false, o
		l = q
	end
	local s: any = { o = o, g = g, i = i, l = l, at = Vector3.zero }
	function s.set(p: Vector3, a: number, tilt: number?)
		s.at = p
		o.Position, i.ImageTransparency, i.Rotation = p, 1 - a, tilt or 0
		if l then l.Brightness = 1.5 * a end
	end
	function s.drop() o:Destroy() end
	return s
end
-- 斬った所に、小さな灯籠がともる。sec のあと、静かに消える
function Toro.light(p: Vector3, size: number, sec: number): any
	local s = paper(size)
	local o: any = { at = p, on = true, lit = true }
	local w, t = math.random() * 9, 0
	Fx.card(p, "glint", size * 1.2, math.random(0, 360), CORE, 0.22, 1.4, 2)
	task.spawn(function()
		while t < sec and o.on and s.o.Parent do
			local dt = math.min(0.05, task.wait())
			t += dt
			if not o.on then return end
			o.at = p + Vector3.new(math.sin(t * 1.1 + w) * 0.18, t * 0.10 + math.sin(t * 1.9 + w) * 0.12, 0)
			s.set(o.at, ease(t / 0.18) * (1 - ease((t - sec + 0.6) / 0.6)) * (0.90 + 0.10 * math.noise(t * 5, w)), math.sin(t * 1.4 + w) * 5)
		end
		if o.on then o.on = false; s.drop() end
	end)
	function o.stop(crash: boolean?)
		if not o.on then return end
		o.on = false
		if crash then Fx.motes("ember", o.at, Vector3.yAxis, 0.35) end
		s.drop()
	end
	-- 相手へ飛んで、爆ぜる
	function o.fly(to: Vector3, wait: number, side: number)
		if not o.on then return end
		o.on = false
		local a = o.at
		local d = (to - a)
		local bow = Vector3.new(-d.Z, 0, d.X)
		bow = (bow.Magnitude > 0.1 and bow.Unit or Vector3.xAxis) * side + Vector3.new(0, 1.4, 0)
		task.spawn(function()
			local k = 0
			if wait > 0 then task.wait(wait) end
			while k < 1 and s.o.Parent do
				k = math.min(1, k + math.min(0.05, task.wait()) / 0.16)
				local u = k * k
				s.set(a:Lerp(to, u) + bow * math.sin(u * math.pi) * 1.3, 1, side * 14)
			end
			s.drop()
			Fx.streak(a:Lerp(to, 0.35), to, 0.5, HOT, 0.16)
			Fx.motes("ember", to, Vector3.yAxis, 0.5)
		end)
	end
	return o
end
---------------------------------------------------------------- 無双：里灯り。六つの灯籠が巡り、太刀に合わせて前へ飛ぶ
local live: { [any]: any } = {}
local N = 6
function Toro.follow(key: any, on: boolean, cf: CFrame, dt: number)
	local a = live[key]
	if not a then
		if not on then return end
		a = { t = 0, a = 0, list = {} }
		for i = 1, N do a.list[i] = { s = paper(1.55, i % 3 == 1), act = nil } end
		live[key] = a
	end
	a.t += dt
	if a.hide then a.hide -= dt; if a.hide <= 0 then a.hide = nil end end
	a.a = math.clamp(a.a + (on and not a.hide and dt / 0.5 or -dt / 0.45), 0, 1)
	if not on and a.a <= 0 then Toro.drop(key) return end
	for i, q in a.list do
		local b = a.t * 1.15 + i * TAU / N
		local home = (cf * CFrame.new(math.cos(b) * 1.55 * M, (0.95 + 0.42 * math.sin(b * 2 + i)) * M, math.sin(b) * 0.95 * M + 0.35 * M)).Position
		local p, tilt = home, math.sin(a.t * 1.6 + i) * 6
		if q.act then
			local z = q.act
			z.t += dt
			local hit = (cf * CFrame.new(z.x * M, z.y * M, -2.1 * M)).Position
			if z.t < 0.38 then
				local u = math.clamp((z.t - 0.14) / 0.24, 0, 1) ^ 2
				p = home:Lerp(hit, u) + Vector3.new(0, math.sin(u * math.pi) * 1.6, 0)
				z.last = p
			else
				if not z.hit then
					z.hit = true
					Fx.motes("ember", hit, cf.LookVector, z.big and 1.1 or 0.7); Fx.card(hit, "burst", z.big and 6 or 4, math.random(0, 360), HOT, 0.2, 1.6, 2.4, true)
					Fx.sound("hi_tobu", hit, z.big and 0.7 or 0.45)
				end
				p = hit:Lerp(home, ease((z.t - 0.38) / 0.5))
				if z.t > 0.88 then q.act = nil end
			end
		end
		q.s.set(p, a.a * (0.92 + 0.08 * math.noise(a.t * 4, i * 7)), tilt)
	end
end
function Toro.strike(key: any, step: number, last: boolean)
	local a = live[key]
	if not a or a.hide then return end
	for i, q in a.list do
		if last or i % 3 == step % 3 then q.act = { t = last and -0.03 * i or 0, x = (i - 3.5) * (last and 0.28 or 0.12), y = 0.35 + (i * 37 % 10) * 0.05, big = last } end
	end
end
function Toro.hide(key: any, sec: number) if live[key] then live[key].hide = sec end end
function Toro.drop(key: any)
	local a = live[key]
	if not a then return end
	for _, q in a.list do q.s.drop() end
	live[key] = nil
end
---------------------------------------------------------------- 奥義：斬るあいだ、地から三十一の灯籠が昇っていき、夜空でひと息ついて、いちどに降る
function Toro.new(mid: Vector3): any
	local o: any = { alive = true, t = 0, fall = nil }
	local low = mid - Vector3.new(0, 3, 0)
	local list: { any } = {}
	for i = 1, 31 do
		local a, r = i * 2.39996, (2.2 + 7.6 * math.sqrt(i / 31)) * M
		list[i] = { s = paper(2.0 + i % 4 * 0.35, i % 6 == 1), from = low + Vector3.new(math.cos(a) * r, 0.6, math.sin(a) * r), born = 0.05 + (i - 1) * 0.045, top = (4.2 + (i * 7 % 13) * 0.42) * M, w = i * 1.7, wait = (i * 11 % 31) / 31 * 0.26 }
	end
	function o.stop() if o.alive then o.alive = false; for _, q in list do q.s.drop() end end end
	local function where(q: any, t: number): Vector3
		local u = math.clamp((t - q.born) / 1.9, 0, 1)
		u = 1 - (1 - u) ^ 2.2
		return q.from + Vector3.new(math.sin(t * 0.9 + q.w) * 0.9 * u, q.top * u + math.sin(t * 1.5 + q.w) * 0.25, math.cos(t * 0.8 + q.w) * 0.9 * u)
	end
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			local left = 0
			for _, q in list do
				if q.gone then continue end
				left += 1
				local p = where(q, o.t)
				local a = ease((o.t - q.born) / 0.35)
				if o.fall then
					local k = (o.t - o.fall.at + 0.30 - q.wait) / 0.30 -- 当たる時に、最初の灯籠が届く
					if k > 0 then
						local u = math.min(1, k) ^ 2.2
						local goal = o.fall.low + Vector3.new(math.cos(q.w) * 1.1, 0.4 + (q.w % 3) * 0.6, math.sin(q.w) * 1.1) * M
						local n = p:Lerp(goal, u)
						if k >= 1 then
							q.gone = true
							q.s.drop()
							Fx.streak(p:Lerp(goal, 0.3), goal, 0.9, q.w % 2 < 1 and HOT or CORE, 0.24)
							Fx.motes("ember", goal, Vector3.yAxis, 0.9)
							continue
						end
						p = n
					end
				end
				q.s.set(p, a, math.sin(o.t * 1.3 + q.w) * 7)
			end
			if left == 0 then break end
		end
		o.stop()
	end)
	function o.rise(at: Vector3, _yaw: number, left: number)
		o.fall = { low = at, at = o.t + left }
		Fx.sound("furin", nil, 0.7, 0.8)
	end
	return o
end
-- 奥義のあと、小さな灯りが、地からゆっくり帰っていく
function Toro.home(low: Vector3, off: () -> boolean)
	for i = 1, 14 do
		task.delay(0.25 + i * 0.05, function()
			if off() then return end
			local a, r = i * 2.4, (1.2 + i * 0.32) * M
			local s, t, p = paper(1.1 + i % 3 * 0.25), 0, low + Vector3.new(math.cos(a) * r, 0.5, math.sin(a) * r)
			while t < 2.4 and s.o.Parent and not off() do
				t += math.min(0.05, task.wait())
				s.set(p + Vector3.new(math.sin(t * 1.2 + i) * 0.7, t * 3.4, 0), ease(t / 0.3) * (1 - ease((t - 1.6) / 0.8)), math.sin(t * 1.5 + i) * 7)
			end
			s.drop()
		end)
	end
end
Toro.AMBER = AMBER
return Toro
