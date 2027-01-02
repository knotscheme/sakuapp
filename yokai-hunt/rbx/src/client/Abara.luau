--!strict
-- 刀「無縁」の肋骨と鬼火。斬った所に鬼火が残り、溜め斬りで、地から肋骨が生えて相手を噛む
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Waza = require(script.Parent:WaitForChild("Waza")) :: any
local Fires = require(script.Parent:WaitForChild("Fires")) :: any
local Abara = {}
local HOT, CORE, DEEP = Color3.fromRGB(70, 232, 222), Color3.fromRGB(222, 255, 248), Color3.fromRGB(10, 66, 74)
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(a: number): Vector3 return Vector3.new(math.cos(a), 0, math.sin(a)) end
-- 斬った所に、青緑の鬼火が一つ浮かぶ
function Abara.fire(p: Vector3, sec: number, size: number?): any
	local h, g, i = Fx.spot(p), Instance.new("BillboardGui"), Instance.new("ImageLabel")
	local z = size or 2.6
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(z, z), 0, 2.2, 400
	i.BackgroundTransparency, i.Size, i.Image, i.ImageRectSize, i.ImageColor3, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_foxfire or 0), Vector2.new(256, 256), Color3.fromRGB(176, 255, 214), 1
	i.Parent, g.Parent = g, h
	local o: any = { at = p, on = true }
	local t, w = 0, math.random() * 9
	Fx.motes("foxfire", p, Vector3.yAxis, 0.35)
	task.spawn(function()
		while t < sec and o.on and h.Parent do
			t += math.min(0.05, task.wait())
			o.at = p + Vector3.new(math.sin(t * 1.3 + w) * 0.25, 0.3 + math.sin(t * 2.1 + w) * 0.18, math.cos(t * 1.1 + w) * 0.25)
			local f = math.floor(t * 14 + w * 3) % 16
			h.Position, i.ImageRectOffset, i.ImageTransparency = o.at, Vector2.new(f % 4 * 256, f // 4 * 256), 1 - ease(t / 0.15) * (1 - ease((t - sec + 0.5) / 0.5))
		end
		o.on = false
		h:Destroy()
	end)
	function o.stop() o.on = false end
	return o
end
-- 肋骨一本。p: 根元, inward: 先の向く方, h: 高さ, k: 太さ。はじめは外へ開いて立ち、shut(秒) で内へ閉じる
function Abara.rib(p: Vector3, inward: Vector3, h: number, k: number, sec: number): any
	local r = Fx.rib(p, inward, h, k)
	local o: any = { on = true, at = p }
	local t, shutAt, left, sink, up = 0, nil :: number?, 0.1, sec, 0.10 + math.random() * 0.03
	Fx.dust(p, 0.5)
	task.spawn(function()
		while r.o.Parent and t < sink + 0.45 do
			t += math.min(0.05, task.wait())
			local u = math.min(1, t / up)
			local rise = 1 - (1 - u) ^ 3 + math.sin(u * math.pi) * 0.08 -- 勢い余って、少し伸びる
			local lean = -0.30 + 0.02 * math.sin(t * 9 + p.X)
			if shutAt then local v = math.clamp((t - shutAt) / left, 0, 1); lean += (0.44 + 0.30) * v ^ 2.4 + (v >= 1 and 0.05 * math.sin((t - shutAt - left) * 46) * math.exp(-(t - shutAt - left) * 9) or 0) end
			r.set(lean, rise - ease((t - sink) / 0.45) * 1.06)
		end
		o.on = false
		r.o:Destroy()
	end)
	function o.shut(s: number) if not shutAt then shutAt, left = t, math.max(0.03, s) end end
	function o.drop(s: number?) sink = math.min(sink, t + (s or 0)) end
	function o.stop() o.on = false; r.o:Destroy() end
	return o
end
-- 相手を囲む肋骨の籠
local function cage(low: Vector3, n: number, r: number, h: number, k: number, sec: number, turn: number): { any }
	local l = {}
	for i = 1, n do local d = out(turn + i / n * TAU); l[i] = Abara.rib(low + d * r, -d, h * (0.92 + i % 3 * 0.07), k, sec) end
	return l
end
-- 溜め斬り：地から生えた肋骨が、口のように閉じる（当たるのは 0.24 秒後）
function Abara.bite(from: Vector3, to: Vector3, marks: { any }, mine: boolean)
	local n = #marks
	local low = Waza.ground(to)
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, -1)
	local at = {}
	for i, m in marks do at[i] = m.at; m.stop() end
	Fires.shoot(at, to, 0.24, 2.4)
	Fx.sound("hone_haeru", low, 1, 1)
	local l = cage(low, 6 + math.min(4, n // 2) * 1, (1.25 + n * 0.05) * M, (1.7 + n * 0.10) * M, 1 + n * 0.03, 0.85, math.atan2(d.Z, d.X) + 0.4)
	task.delay(0.13, function() for _, q in l do q.shut(0.11) end end)
	task.delay(0.24, function()
		local k = 0.65 + n * 0.09
		Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), HOT, 0.28, 1.8, 3, true); Fx.impact(to, d, k, HOT); Fx.motes("foxfire", to, Vector3.yAxis, 1 + n * 0.25)
		Fx.geyser(low, k, HOT, DEEP); Fx.dust(low, 1.6 * k); Fx.rocks(low, 2 + n // 2, 0.7 * k); Fx.hoop(low + Vector3.new(0, 0.3, 0), 1.5, 9 + n, 0.45, 0.7 * k, HOT)
		Fx.sound("hone_kamu", to, 1, 1.04 - n * 0.02); Fx.sound("cut_heavy", to, 0.8, 0.82)
		if mine then Fx.hit(math.min(1.7, 0.75 + n * 0.1)) end
	end)
end
-- 無双：がしゃどくろが打つたび、肋骨が二列、前へ走って閉じる
function Abara.march(low: Vector3, to: Vector3, f: Vector3, last: boolean)
	local side = f:Cross(Vector3.yAxis)
	for i = 0, last and 4 or 2 do
		task.delay(i * 0.035, function()
			for j = -1, 1, 2 do
				local q = Abara.rib(low + f * (i - 0.8) * 0.75 * M + side * j * (last and 1.15 or 0.95) * M, -side * j, (1.35 + i * 0.16 + (last and 0.35 or 0)) * M, 1.05, 0.55)
				task.delay(0.10, function() q.shut(0.09) end)
			end
		end)
	end
	Fx.impact(to, f, last and 1.5 or 1.0, HOT); Fx.geyser(low, last and 1.1 or 0.6, HOT, DEEP); Fx.dust(low, last and 2.2 or 1.3)
	Fx.sound("hone_kamu", to, last and 1 or 0.7, last and 0.85 or 1.1)
end
-- 奥義「骨塚」：斬るたびに、向かい合う肋骨が一組ずつ増えて、相手を囲む。止めで、いちどに閉じる
function Abara.pair(mid: Vector3, n: number): any
	local low = Waza.ground(mid)
	local a = n * (TAU / 14) * 3
	local l = {}
	for j = 0, 1 do local d = out(a + j * math.pi); l[j + 1] = Abara.rib(low + d * 2.7 * M, -d, (3.3 + n % 3 * 0.35) * M, 1.0, 9); Fx.geyser(low + d * 2.7 * M, 0.5, HOT, DEEP) end
	Fx.sound("hone_haeru", low, 0.6, 0.9 + n * 0.04)
	local o: any = {}
	function o.stop() for _, q in l do q.stop() end end
	function o.shut() for _, q in l do q.shut(0.12); q.drop(1.5) end end
	return o
end
function Abara.boom(low: Vector3, off: () -> boolean)
	local l = cage(low, 10, 1.7 * M, 2.4 * M, 1.1, 1.4, 0.3)
	task.delay(0.12, function() for _, q in l do q.shut(0.12) end end)
	for i = 1, 16 do task.delay(0.2 + i * 0.04, function() -- 弔われた火が、昇って消える
		if off() then return end
		local s = Abara.fire(low + out(i * 2.4) * (0.8 + i * 0.28) * M + Vector3.new(0, 1.2 + i % 4, 0), 1.6 + i % 3 * 0.3, 2.4 + i % 3)
		Fx.motes("foxfire", s.at, Vector3.yAxis, 0.7)
	end) end
end
return Abara
