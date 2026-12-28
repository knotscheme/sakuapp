--!strict
-- 刀「紅蓮の刀」の炎：太刀の弧から炎が剥がれて走り、締めの一太刀で地が割れ、斬った所に溶けた傷が残って、溜め斬りで噴き上がる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local Homura = {}
local HOT, DEEP, CORE = Guren.HOT, Guren.DEEP, Guren.CORE
local INK = Color3.fromRGB(12, 8, 8)
local num = NumberSequenceKeypoint.new
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function flat(v: Vector3): Vector3 v = Vector3.new(v.X, 0, v.Z); return v.Magnitude > 0.05 and v.Unit or Vector3.new(0, 0, -1) end
local function out(a: number): Vector3 return Vector3.new(math.cos(a), 0, math.sin(a)) end
local function floor(p: Vector3): Vector3 -- 真下の地面
	local q = RaycastParams.new()
	q.FilterType, q.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { workspace:FindFirstChild("Fx") :: any }
	q.RespectCanCollide = true
	local h = workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), q)
	return h and Vector3.new(p.X, h.Position.Y, p.Z) or p - Vector3.new(0, 1.0 * M, 0)
end
Homura.floor = floor
-- 絵を一枚、宙に。返す look(濃さ, 大きさの割合, 開き 0〜1)
local function card(p: Vector3, name: string, size: number, turn: number, flip: boolean, life: number): (any, any)
	local o, g, i = Fx.spot(p, life), Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance, g.StudsOffset = UDim2.fromScale(size, size), 0, 1.7, 260, Vector3.new(0, 0, 1.2)
	i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize, i.Rotation, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img[name] or 0), Vector2.new(flip and 512 or 0, 0), Vector2.new(flip and -512 or 512, 512), turn, 1
	local u = Instance.new("UIGradient")
	u.Rotation = 90
	u.Parent, i.Parent, g.Parent = i, g, o
	local was = -1
	return o, function(see: number, k: number, open: number)
		i.ImageTransparency = 1 - see
		g.Size = UDim2.fromScale(size * k, size * k)
		if open ~= was then
			was = open
			u.Transparency = open >= 1 and NumberSequence.new(0) or NumberSequence.new({ num(0, 0), num(math.clamp(open, 0.001, 0.998), 0), num(math.clamp(open + 0.08, 0.002, 0.999), 1), num(1, 1) })
		end
	end
end
---------------------------------------------------------------- 太刀：弧に沿って、炎が次々に剥がれて走る。形は Fx.slash の弧と同じ
function Homura.wave(cf: CFrame, tilt: number, r: number, w: number, sec: number, back: boolean, k: number, floorY: number)
	local cam = workspace.CurrentCamera.CFrame
	if (cam.Position - cf.Position).Magnitude > 130 then return end
	local mid, s = cf.Position + cf.LookVector * 0.9, r * 2.1
	local tall, a = 0.5 * math.clamp(0.42 + w * 0.09, 0.45, 0.95), math.rad(tilt)
	local function at(u: number): Vector3
		local th = (u - 0.5) * math.pi
		local x, y = math.sin(th) * 0.475 * s, (0.65 - 1.16 + math.cos(th) * 1.06) * tall * s
		return cam.RightVector * (x * math.cos(a) - y * math.sin(a)) + cam.UpVector * (x * math.sin(a) + y * math.cos(a))
	end
	local n = math.floor(13 * k + 0.5)
	for i = 1, n do
		local u = 0.10 + 0.84 * (i - 0.5) / n
		task.delay(sec * 0.30 * u, function()
			local v, e = back and 1 - u or u, math.sin(math.pi * u) ^ 0.6
			local q = at(v)
			local run = at(v + (back and -0.04 or 0.04)) - q
			run = run.Magnitude > 0.01 and run.Unit or Vector3.xAxis
			local p = mid + q * 0.97
			if p.Y < floorY + 0.3 then return end -- 地の下は、燃えない
			local tip = (q.Unit * 0.75 - run * 0.85 + Vector3.new(0, 0.25, 0)).Unit -- 舌は、来た方へなびく
			Guren.blaze(p, (0.56 + 0.44 * u + 0.16 * math.random()) * e * k * M, 0.24 + 0.16 * u + 0.06 * math.random(), run * (0.30 + 0.30 * u) * M + q.Unit * 0.06 * M, tip)
		end)
	end
	task.delay(sec * 0.22, function() Fx.sparks(mid + at(back and 0.2 or 0.8), 0.35 * k) end) -- 振り抜いた先へ、火の粉
end
---------------------------------------------------------------- 締めの一太刀：地が割れ、溶岩の筋が前へ走って、炎の柱が立つ
function Homura.split(p: Vector3, f: Vector3, len: number, k: number)
	local d, g = flat(f), floor(p)
	local wide, keep = 0.56 * len * M, 1.5
	local o, sg, i, u = Fx.spot(g, keep + 0.3), Instance.new("SurfaceGui"), Instance.new("ImageLabel"), Instance.new("UIGradient")
	o.Name, o.Size = "Hibi", Vector3.new(wide, 0.05, len * M)
	o.CFrame = CFrame.lookAt(g, g + d) * CFrame.new(0, 0.03, -len * M / 2)
	sg.Face, sg.LightInfluence, sg.Brightness, sg.CanvasSize, sg.Adornee, sg.ZOffset = Enum.NormalId.Top, 0, 1.8, Vector2.new(512, 1024), o, 0.03
	i.BackgroundTransparency, i.Size, i.Image, i.ImageRectSize = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_hibi or 0), Vector2.new(512, 1024)
	u.Rotation, u.Transparency, u.Parent, i.Parent, sg.Parent = -90, NumberSequence.new(1), i, sg, o
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = HOT, 7 * len * 0.5, 0, false, o
	local side, n = d:Cross(Vector3.yAxis), math.floor(len * 2.2)
	local go = 0.24 -- 走りきるまでの秒
	for j = 1, n do task.delay(go * j / n, function()
		local q = j / n
		local at = g + d * len * M * (0.06 + 0.86 * q) + side * (j % 2 * 2 - 1) * 0.10 * M
		Guren.blaze(at, (0.62 + 0.55 * math.sin(math.pi * math.min(1, q * 0.9)) + 0.12 * math.random()) * k * M, 0.42 + 0.22 * math.random(), Vector3.new(0, 0.16 * M, 0) + d * 0.10 * M)
		if j % 3 == 1 then Fx.rocks(at, 2, 0.45 * k); Fx.geyser(at, 0.34 * k, HOT, DEEP) end
	end) end
	Fx.dust(g + d * 1.5, 0.7)
	task.spawn(function()
		local t = 0
		while t < keep do
			t += math.min(0.05, task.wait())
			local a = t / go
			if a < 1.1 then local h = math.clamp(a, 0.001, 0.90); u.Transparency = NumberSequence.new({ num(0, 0), num(h, 0), num(math.min(0.999, h + 0.09), 1), num(1, 1) }) elseif u.Enabled then u.Enabled = false end
			local v = 1 - ease((t - keep * 0.45) / (keep * 0.55))
			i.ImageTransparency = 1 - v
			i.ImageColor3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(120, 96, 96), ease((t - 0.4) / 0.9)) -- 冷えて、黒ずんでいく
			lamp.Brightness = 1.5 * v * math.min(1, a)
		end
	end)
end
---------------------------------------------------------------- 斬った跡：溶けた傷が宙に残り、脈を打って、滴る
function Homura.scar(p: Vector3, sec: number): any
	local size, turn = (0.62 + math.random() * 0.20) * M, math.random(-62, 62)
	local at = p + Vector3.new(math.random(-10, 10), math.random(-9, 11), math.random(-10, 10)) / 10 * 0.34 * M
	local host, look = card(at, "fx_kizu", size * 1.25, turn, math.random() < 0.5, sec + 0.6)
	local o: any = { at = at, on = true }
	local e = Guren.flame(0.55)
	e.Parent = host
	Fx.card(at, "glint", 2.4, turn, CORE, 0.16, 1.3, 2)
	local t, lick, a = 0, 0.1, math.random() * 6
	task.spawn(function()
		while o.on and t < sec do
			local dt = math.min(0.05, task.wait())
			t += dt; lick -= dt
			if not o.on then return end
			if lick <= 0 then lick = 0.34 + math.random() * 0.2; e:Emit(1) end
			look(0.94 * (1 - ease((t - sec + 0.7) / 0.7)) * (0.86 + 0.14 * math.sin(t * 7 + a)), 1.18 - 0.18 * ease(t / 0.12) + 0.03 * math.sin(t * 7 + a), t / 0.09)
		end
		if o.on then o.on = false; host:Destroy() end
	end)
	function o.stop() if o.on then o.on = false; host:Destroy() end end
	return o
end
-- 鬼の爪が、斜めに裂く。sec で消える
function Homura.claw(p: Vector3, size: number, turn: number, flip: boolean, sec: number)
	local _, look = card(p, "fx_tsume", size, turn, flip, sec + 0.2)
	task.spawn(function()
		local t = 0
		while t < sec do t += math.min(0.05, task.wait()); look(1 - ease((t - sec * 0.45) / (sec * 0.55)), 1 + 0.10 * ease(t / sec), t / 0.10) end
	end)
end
-- 溜め斬り：残った傷が裂けて炎が飛び、相手の足元から火の柱が噴き、鬼の爪が裂く（当たるのは 0.24 秒後）
function Homura.erupt(from: Vector3, to: Vector3, marks: { any }, mine: boolean)
	local n, d = #marks, flat(to - from)
	for i, m in marks do
		local a = m.at
		m.stop()
		Guren.blaze(a, (0.62 + math.random() * 0.2) * M, 0.34, (to - a) * 0.9)
		if i % 2 == 0 then Fx.sparks(a, 0.3) end
	end
	Fx.sound("honoo_hashiru", from, 0.9, 1.1)
	task.delay(0.24, function()
		local k = 0.65 + n * 0.09
		local g = floor(to)
		Homura.claw(to + d * -0.4, (1.35 + n * 0.10) * M, -8, false, 0.55)
		if n >= 6 then task.delay(0.07, function() Homura.claw(to + d * -0.4, (1.25 + n * 0.10) * M, 10, true, 0.55); Fx.sound("cut", to, 0.6, 0.75) end) end
		for i = 0, 6 do local a = i / 7 * math.pi * 2; Guren.blaze(g + out(a) * 0.40 * M, (0.95 + 0.35 * (i % 3)) * k * M, 0.42 + 0.05 * (i % 3), out(a) * 0.30 * M + Vector3.new(0, 0.12 * M, 0)) end
		for i = 1, 3 do task.delay(i * 0.045, Guren.blaze, g + Vector3.new(0, i * 0.52 * M * k, 0), (1.25 - i * 0.16) * k * M, 0.40, Vector3.new(0, 0.5 * M, 0)) end -- 噴き上がる柱
		Fx.geyser(g, 0.55 * k, HOT, DEEP); Fx.hoop(g + Vector3.new(0, 0.3, 0), 1.2, (5 + n * 0.9), 0.42, 0.9 * k, HOT); Fx.rocks(g, 3 + n // 2, 0.55)
		Fx.card(to, "burst", 5 + n * 0.8, math.random(0, 360), HOT, 0.24, 1.7, 2.8, true); Fx.card(to, "splat", 5 + n * 0.5, math.random(0, 360), INK, 0.42, 1.6, 1); Fx.impact(to, d, k, HOT)
		Fx.motes("ember", to, Vector3.yAxis, 1 + n * 0.2)
		Fx.sound("honoo_fuku", to, 1, 1.05 - n * 0.02); Fx.sound("cut_heavy", to, 0.9, 0.9)
		if mine then Fx.hit(math.min(1.6, 0.7 + n * 0.1)) end
	end)
end
return Homura
