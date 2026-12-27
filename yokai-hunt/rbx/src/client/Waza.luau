--!strict
-- 刀「轍」の火の車輪と、刀「八握」の地割れ・岩の爪
-- 轍：斬った所に二筋の轍が残り、溜め斬りで、火の車輪が轍をたどって駆け抜ける
-- 八握：斬った所の地が割れ、溜め斬りで、割れ目から岩の爪が一度に突き上がる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Waza = {}
local HOT, CORE, DEEP = Color3.fromRGB(255, 108, 40), Color3.fromRGB(255, 226, 176), Color3.fromRGB(110, 20, 8)
local AMBER, PALE, SOIL = Color3.fromRGB(255, 176, 64), Color3.fromRGB(255, 232, 178), Color3.fromRGB(70, 44, 20)
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function flat(v: Vector3): Vector3 v = Vector3.new(v.X, 0, v.Z); return v.Magnitude > 0.05 and v.Unit or Vector3.new(0, 0, -1) end
-- 足元の高さ。妖怪と人は数えない
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
local function ground(p: Vector3): Vector3
	local l = {}
	for _, q in game:GetService("Players"):GetPlayers() do if q.Character then table.insert(l, q.Character) end end
	rayP.FilterDescendantsInstances = l
	local r = workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -26, 0), rayP)
	return r and r.Position or p - Vector3.new(0, 1.0 * M, 0)
end
-- 地に貼る一枚の絵。turn: 向き, a: 明るさ
local function mat(name: string, p: Vector3, turn: number, w: number, l: number): any
	local o = Fx.spot(p)
	local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
	g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee = Enum.NormalId.Top, 0, 1.7, Vector2.new(512, 512), o
	i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img[name] or 0), 1
	i.Parent, g.Parent = g, o
	local s: any = { o = o }
	function s.set(k: number, a: number) -- k: 広がり
		o.Size = Vector3.new(math.max(0.1, w * k), 0.05, math.max(0.1, l * k))
		o.CFrame = CFrame.new(p + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, turn, 0)
		i.ImageTransparency = 1 - a
	end
	function s.wide(k: number, a: number) -- 幅はそのまま、奥へ伸びる
		o.Size = Vector3.new(w, 0.05, math.max(0.1, l * k))
		o.CFrame = CFrame.new(p + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, turn, 0)
		i.ImageTransparency = 1 - a
	end
	function s.drop() o:Destroy() end
	return s
end
-- 地に残る跡。kind: "fx_rut" 轍 / "fx_ware" 地割れ
local function mark(kind: string, at: Vector3, turn: number, w: number, l: number, sec: number): any
	local g = ground(at)
	local s = mat(kind, g + Vector3.new(0, math.random() * 0.03, 0), turn, w, l)
	local o: any = { at = at, low = g, on = true, turn = turn }
	local t, w_, was = 0, math.random() * 9, false
	local grow = kind == "fx_rut" and s.wide or s.set
	task.spawn(function()
		while t < sec and s.o.Parent do
			t += math.min(0.05, task.wait())
			if not o.on and not was then was = true; sec = math.min(sec, t + 0.45) end -- 使われたら、ひと息燃えて消える
			grow(0.25 + 0.75 * (1 - (1 - math.min(1, t / 0.22)) ^ 3), math.min(1, t / 0.06) * (1 - ease((t - sec + 0.45) / 0.45)) * (was and 1 or 0.80 + 0.20 * math.noise(t * 4, w_)))
		end
		o.on = false
		s.drop()
	end)
	function o.stop() o.on = false end
	return o
end
function Waza.rut(p: Vector3, sec: number): any
	local o = mark("fx_rut", p, math.random() * TAU, 0.95 * M, 2.7 * M, sec)
	Fx.dust(o.low, 0.4); Fx.motes("ember", o.low + Vector3.new(0, 0.4, 0), Vector3.yAxis, 0.4)
	return o
end
function Waza.ware(p: Vector3, sec: number, size: number?): any
	local z = (size or 2.5) * M
	local o = mark("fx_ware", p, math.random() * TAU, z, z, sec)
	Fx.dust(o.low, 0.5); Fx.rocks(o.low, 2, 0.45)
	return o
end
---------------------------------------------------------------- 火の車輪
-- size: 差し渡し(stud)。set(車軸の所, 進む向き, 転がった角(度), 明るさ)
local function wheel(size: number, lamp: boolean?): any
	local o = Fx.spot(Vector3.new(0, -500, 0))
	o.Size = Vector3.new(size, size, 0.05)
	local im = {}
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
		g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee = f, 0, 1.9, Vector2.new(768, 768), o
		i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_wa or 0), 1
		i.Parent, g.Parent = g, o
		table.insert(im, { i = i, w = f == Enum.NormalId.Front and 1 or -1 })
	end
	local fire = Fx.embers(o, HOT, 0)
	fire.SpreadAngle = Vector2.new(180, 180)
	if lamp then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = HOT, 16, 0, false, o
	end
	local light = o:FindFirstChildOfClass("PointLight")
	local s: any = { o = o, at = Vector3.zero }
	function s.set(p: Vector3, d: Vector3, roll: number, a: number)
		s.at = p
		o.CFrame = CFrame.lookAt(p, p + d:Cross(Vector3.yAxis))
		for _, q in im do q.i.Rotation, q.i.ImageTransparency = q.w * roll, 1 - a end
		fire.Rate = a > 0.3 and 34 or 0
		if light then (light :: PointLight).Brightness = 1.6 * a end
	end
	function s.drop() fire.Rate = 0; for _, q in im do q.i:Destroy() end; game:GetService("Debris"):AddItem(o, 1.5) end
	return s
end
-- 車輪が一つ、a から b を抜けて走る。hit: b に着くまでの秒
local function run(a: Vector3, b: Vector3, size: number, wait: number, hit: number, past: number, track: boolean?)
	local d = flat(b - a)
	local len = (Vector3.new(b.X, 0, b.Z) - Vector3.new(a.X, 0, a.Z)).Magnitude
	local v = len / hit
	local w = wheel(size, true)
	task.spawn(function()
		if wait > 0 then task.wait(wait) end
		local t, rut, puff = 0, 0, 0
		while t < hit + past and w.o.Parent do
			t += math.min(0.05, task.wait())
			local x = v * math.min(t, hit) + (t > hit and v * 0.72 * (t - hit) or 0) -- 当たると、少し鈍る
			local p = a + d * x
			p = Vector3.new(p.X, a.Y + (b.Y - a.Y) * math.min(1, x / math.max(len, 0.1)), p.Z)
			local hop = t > hit and math.abs(math.sin((t - hit) * 11)) * 0.7 * math.exp(-(t - hit) * 4) or 0
			w.set(p + Vector3.new(0, size * 0.33 + hop, 0), d, math.deg(x / (size * 0.33)), ease(t / 0.07) * (1 - ease((t - hit - past + 0.2) / 0.2)))
			if x > puff then puff = x + 3.2; Fx.geyser(p, 0.30, HOT, DEEP); Fx.dust(p, 0.6) end
			if track ~= false and x > rut then rut = x + 2.5 * M; mark("fx_rut", p + d * 1.2 * M + Vector3.new(0, 1, 0), math.atan2(-d.X, -d.Z), 0.62 * M, 2.7 * M, 1.5) end
		end
		w.drop()
	end)
end
-- 溜め斬り：刻んだ轍の数だけ大きな車輪が、使い手の後ろから相手を轢いていく（当たるのは 0.24 秒後）
function Waza.roll(from: Vector3, to: Vector3, marks: { any }, mine: boolean)
	local n = #marks
	local low = ground(to)
	local d = flat(to - from)
	local side = d:Cross(Vector3.yAxis)
	local a = Vector3.new(from.X, low.Y, from.Z) - d * 1.4 * M
	local many = n >= 6 and 3 or n >= 3 and 2 or 1
	for i = 1, many do
		local x = (i - (many + 1) / 2) * 1.05 * M
		run(a + side * x * 1.3 - d * (i % 2) * 1.5, low + side * x, (1.5 + n * 0.07 + (many == 3 and i == 2 and 0.4 or 0)) * M, 0, 0.24, 0.42)
	end
	for _, m in marks do m.stop(); task.delay(0.10, function() Fx.geyser(m.low, 0.5, HOT, DEEP) end) end
	Fx.sound("wa_hashiru", from, 1, 1)
	task.delay(0.24, function()
		local k = 0.65 + n * 0.09
		Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), HOT, 0.28, 1.8, 3, true); Fx.impact(to, d, k, HOT); Fx.motes("ember", to, d, 1.2 + n * 0.25)
		Fx.geyser(low, k, HOT, DEEP); Fx.dust(low, 1.6 * k); Fx.rocks(low, 2 + n // 2, 0.7 * k); Fx.hoop(low + Vector3.new(0, 0.3, 0), 1.5, 9 + n, 0.45, 0.7 * k, HOT)
		Fx.sound("wa_ataru", to, 1, 1.05 - n * 0.02); Fx.sound("cut_heavy", to, 0.8, 0.85)
		if mine then Fx.hit(math.min(1.6, 0.7 + n * 0.1)) end
	end)
end
---------------------------------------------------------------- 岩の爪
-- p: 根元, lean: 傾く向き, h: 高さ, w: 太さの割合。せり上がって、しばらく立ち、沈む
function Waza.claw(p: Vector3, lean: Vector3, h: number, w: number, sec: number)
	Fx.claw(p, lean, h, w, sec)
	Fx.geyser(p, 0.30 + h * 0.03, AMBER, SOIL)
end
-- 溜め斬り：割れ目の数だけ、岩の爪が相手を囲んで突き上がる（当たるのは 0.24 秒後）
function Waza.thrust(from: Vector3, to: Vector3, marks: { any }, mine: boolean)
	local n = #marks
	local low = ground(to)
	local d = flat(to - from)
	for _, m in marks do m.stop() end
	Waza.ware(to, 1.6, 3.0 + n * 0.22)
	Fx.sound("ji_naru", low, 0.9, 1.1)
	task.delay(0.16, function()
		for i = 1, math.max(2, n) do
			local a = i / math.max(2, n) * TAU + 0.4
			local o = Vector3.new(math.cos(a), 0, math.sin(a))
			local r = (0.85 + i % 3 * 0.28) * M
			task.delay(i * 0.010, function() Waza.claw(low + o * r, -o * 0.55, (1.25 + i % 3 * 0.38 + n * 0.05) * M, 1 + i % 2 * 0.25, 0.75) end)
		end
	end)
	task.delay(0.24, function()
		local k = 0.65 + n * 0.09
		Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), AMBER, 0.26, 1.7, 3, true); Fx.impact(to, Vector3.yAxis, k, AMBER)
		Fx.dust(low, 2 * k); Fx.rocks(low, 4 + n, 0.8 * k); Fx.fissure(low, d, 2.4 * M, 40 * M); Fx.hoop(low + Vector3.new(0, 0.3, 0), 1.5, 9 + n, 0.45, 0.7 * k, PALE)
		Fx.sound("ji_wareru", to, 1, 1.05 - n * 0.02); Fx.sound("cut_heavy", to, 0.8, 0.8)
		if mine then Fx.hit(math.min(1.7, 0.75 + n * 0.1)) end
	end)
end
---------------------------------------------------------------- 無双の一撃（姿は Spirit）
function Waza.tread(low: Vector3, to: Vector3, f: Vector3, last: boolean) -- 轍：車が打つたび、火の車輪が前へ転がり出る
	local side = f:Cross(Vector3.yAxis)
	for i = -1, 1, 2 do run(low - f * 2.0 * M + side * i * 0.8 * M, low + side * i * 0.55 * M, (last and 1.7 or 1.25) * M, 0, 0.16, last and 0.5 or 0.3, last) end
	Fx.geyser(low, last and 1.2 or 0.7, HOT, DEEP); Fx.impact(to, f, last and 1.5 or 1.0, HOT); Fx.dust(low, last and 2 or 1.2)
	Fx.sound("wa_ataru", to, last and 1 or 0.7, last and 0.85 or 1.05)
end
function Waza.stab(low: Vector3, to: Vector3, f: Vector3, last: boolean) -- 八握：脚が地を打つたび、岩の爪が前へ走る
	local side = f:Cross(Vector3.yAxis)
	Waza.ware(low + Vector3.new(0, 1, 0), 1.1, last and 4.2 or 2.8)
	for i = 0, last and 4 or 2 do
		task.delay(i * 0.04, function()
			for j = -1, 1, 2 do Waza.claw(low + f * (i - 0.6) * 0.8 * M + side * j * (0.5 + i * 0.18) * M, (f * 0.35 + side * j * 0.3), (1.0 + i * 0.24) * M, 1.1, 0.55) end
		end)
	end
	Fx.impact(to, Vector3.yAxis, last and 1.5 or 1.0, AMBER); Fx.dust(low, last and 2.2 or 1.3); Fx.rocks(low, last and 8 or 4, 0.8)
	Fx.sound("ji_wareru", to, last and 1 or 0.7, last and 0.85 or 1.1)
end
---------------------------------------------------------------- 奥義
-- 轍「朧月夜行」：低く大きな朧月が昇り、二つの火の車輪が相手のまわりを駆けて、輪の轍を焼き付ける。止めで、内へ締まる
function Waza.orbit(mid: Vector3): any
	local o: any = { alive = true, t = 0 }
	local low = ground(mid)
	local r0 = 2.9 * M
	local w = { wheel(1.9 * M, true), wheel(1.9 * M) }
	local h, g, i = Fx.spot(mid + Vector3.new(0, 5.2 * M, 0)), Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(5.4 * M, 5.4 * M), 0, 1.15, 600
	i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_tsuki or 0), 1
	i.Parent, g.Parent = g, h
	local ruts, step = {}, 0
	function o.stop()
		if not o.alive then return end
		o.alive = false
		for _, q in w do q.drop() end
		for _, q in ruts do q.stop() end
		h:Destroy()
	end
	function o.shut(left: number) o.fall = { at = o.t, left = left } end -- 止め：外へ抜けて、駆け去る
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			local a = o.t * 4.6
			local see = ease(o.t / 0.3)
			local r = r0 * (1 + 0.5 * (1 - ease(o.t / 0.5)))
			if o.fall then
				local u = (o.t - o.fall.at) / o.fall.left
				r = r0 * (1 - 0.62 * ease(u))
				if u >= 1 then see *= 1 - ease((u - 1) * o.fall.left / 0.25); if see <= 0 then break end end
			end
			h.Position = mid + Vector3.new(0, (3.6 + 1.9 * ease(o.t / 1.4)) * M, 0)
			i.ImageTransparency = 1 - 0.94 * ease(o.t / 0.8) * (o.fall and 1 - ease((o.t - o.fall.at - o.fall.left - 0.5) / 0.7) or 1)
			for k, q in w do
				local b = a + (k - 1) * math.pi
				local out = Vector3.new(math.cos(b), 0, math.sin(b))
				q.set(low + out * r + Vector3.new(0, 1.9 * M * 0.33, 0), Vector3.new(-math.sin(b), 0, math.cos(b)), math.deg(a * r / (1.9 * M * 0.33)), see)
			end
			if not o.fall and a > step then -- 輪になった轍
				step += TAU / 16
				local b = step
				table.insert(ruts, mark("fx_rut", low + Vector3.new(math.cos(b), 0, math.sin(b)) * r + Vector3.new(0, 1, 0), -b, 0.62 * M, 1.7 * M, 4.5))
				if #ruts % 3 == 0 then Fx.geyser(w[1].at - Vector3.new(0, 1.9 * M * 0.33, 0), 0.35, HOT, DEEP) end
				if #ruts > 40 then table.remove(ruts, 1).stop() end
				if #ruts % 5 == 1 then Fx.sound("wa_hashiru", w[1].at, 0.35, 1.2) end
			end
		end
		o.stop()
	end)
	return o
end
-- 八握「八握脛」：斬るたびに、足元の割れ目が広がっていく
function Waza.split(mid: Vector3, n: number): any
	local low = ground(mid)
	local a = n * 2.4
	local p = low + Vector3.new(math.cos(a), 1, math.sin(a)) * Vector3.new(1, 1, 1) * (0.4 + n * 0.22) * M
	Fx.sound("ji_naru", low, 0.5, 0.9 + n * 0.03)
	Fx.geyser(low + Vector3.new(math.cos(a), 0, math.sin(a)) * (0.5 + n * 0.25) * M, 0.45, AMBER, SOIL)
	return mark("fx_ware", Vector3.new(p.X, low.Y + 1, p.Z), a, (2.4 + n * 0.55) * M, (2.4 + n * 0.55) * M, 5)
end
-- 奥義の爆ぜ方
function Waza.boomRut(low: Vector3, off: () -> boolean) -- 八方へ、車輪が火を引いて駆け去る
	for k = 0, 7 do
		local b = k * TAU / 8 + 0.2
		local d = Vector3.new(math.cos(b), 0, math.sin(b))
		task.delay(k % 2 * 0.07, function() if not off() then run(low + d * 0.6 * M, low + d * 5 * M, (k % 2 == 0 and 2.3 or 1.6) * M, 0, 0.42, 0.45) end end)
	end
end
function Waza.boomWare(low: Vector3, off: () -> boolean) -- 八つの岩の脚が、まわりから立って、内へ閉じる
	Waza.ware(low + Vector3.new(0, 1, 0), 2.6, 9)
	for k = 0, 7 do
		local b = k * TAU / 8
		local d = Vector3.new(math.cos(b), 0, math.sin(b))
		task.delay(0.03 + k * 0.018, function() if not off() then Waza.claw(low + d * 2.6 * M, -d * 0.85, 4.8 * M, 1.15, 1.5); Fx.fissure(low + d * 2.4 * M, d, 3.4 * M, 46 * M) end end)
		task.delay(0.22 + k * 0.02, function() if not off() then local e = Vector3.new(math.cos(b + 0.39), 0, math.sin(b + 0.39)); Waza.claw(low + e * 1.5 * M, -e * 0.4, 2.6 * M, 1.2, 1.1) end end)
	end
end
Waza.ground = ground
return Waza
