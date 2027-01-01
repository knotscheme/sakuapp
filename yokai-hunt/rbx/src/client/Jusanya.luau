--!strict
-- 刀「十三夜」：斬るたび、刃の十三の段が根元から一つずつ光り（数はサーバーが数える）、十三太刀目で、月の輪が走って大きく斬る。溜め斬りは、数を三つ進める / 奥義は、月へ上る十三の段
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Jusanya = {}
local HOT, CORE, INK = Color3.fromRGB(252, 190, 98), Color3.fromRGB(255, 248, 222), Color3.fromRGB(16, 16, 30)
local HALF, TAU = Vector2.new(512, 512), math.pi * 2
local TOP = C.arts.jusan[1]
local GRIP = 0.066 -- Puppet と同じ、刀の握りのずれ
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
local function moon(size: number, bright: number, lamp: number?): any return Fx.pic("fx_jusanya", Vector2.zero, HALF, Vector2.new(size, size), bright, lamp, HOT) end
local function ring(size: number, bright: number): any return Fx.pic("fx_jusanya", Vector2.new(512, 0), HALF, Vector2.new(size, size), bright) end
local function board(size: number, i: number): any return Fx.pic("fx_jusanya", Vector2.new(i % 2 * 512, 512), HALF, Vector2.new(size, size), 1.1) end
---------------------------------------------------------------- 刃の上の、十三の段の光
-- 段ごとの { 刃の側へのずれ, 柄からの遠さ, 長さ, 幅 }（m）。tools/swords.py の段の角から
local STEP = {
	{ -0.0122, 0.0832, 0.050, 0.024 }, { -0.0125, 0.1385, 0.050, 0.024 }, { -0.0127, 0.1935, 0.050, 0.024 }, { -0.0126, 0.2480, 0.050, 0.024 }, { -0.0136, 0.3030, 0.050, 0.025 }, { -0.0146, 0.3577, 0.050, 0.026 }, { -0.0177, 0.4120, 0.050, 0.026 },
	{ -0.0214, 0.4663, 0.050, 0.026 }, { -0.0263, 0.5210, 0.050, 0.026 }, { -0.0326, 0.5753, 0.050, 0.026 }, { -0.0395, 0.6295, 0.050, 0.026 }, { -0.0478, 0.6835, 0.050, 0.026 }, { -0.0580, 0.7420, 0.062, 0.020 },
}
local live: { [any]: any } = {}
local function plate(): Part
	local p = Fx.spot(Vector3.new(0, -500, 0)) :: Part
	p.Name, p.Transparency, p.Material, p.Color, p.CastShadow = "Hikari", 1, Enum.Material.Neon, HOT, false
	return p
end
function Jusanya.follow(key: any, n: number, pup: any, dt: number)
	local a = live[key]
	if not a then
		if n <= 0 then return end
		a = { n = 0, t = 0, list = {}, flash = 0 }
		live[key] = a
	end
	local w: CFrame = pup:at("Weapon")
	a.t += dt; a.flash = math.max(0, a.flash - dt / 0.5)
	if n > a.n then Fx.sound("kin", w.Position, 0.10 + 0.012 * n, 1.05 + n * 0.055) elseif n < a.n then a.flash = 1 end -- 上るほど、音も一段ずつ高い
	a.n = n
	local left, hid = false, pup.tucked == true
	for i = 1, TOP do
		local q = a.list[i]
		if i <= n and not q then q = { p = plate(), a = 0, new = 1 }; a.list[i] = q end
		if not q then continue end
		q.a = math.clamp(q.a + (i <= n and dt / 0.08 or -dt / (0.10 + i * 0.03)), 0, 1)
		q.new = math.max(0, q.new - dt / 0.30)
		if q.a <= 0 then q.p:Destroy(); a.list[i] = nil; continue end
		left = true
		local s, k = STEP[i], 1 + 0.9 * q.new + 0.6 * a.flash
		q.p.Size = Vector3.new(s[4] * (0.9 + 0.5 * q.new), s[3] * 0.94, 0.0165 * k) * M
		q.p.CFrame = hid and CFrame.new(0, -500, 0) or w * CFrame.new(Vector3.new(-s[1], s[2] + GRIP, 0) * M)
		q.p.Color = HOT:Lerp(CORE, math.max(q.new, a.flash, n >= TOP - 1 and 0.5 + 0.5 * math.sin(a.t * 14) or 0))
		q.p.Transparency = 1 - q.a * (0.62 + 0.38 * math.max(q.new, a.flash))
	end
	if not left and n <= 0 then live[key] = nil end
end
function Jusanya.drop(key: any) local a = live[key]; if a then for _, q in a.list do q.p:Destroy() end; live[key] = nil end end
---------------------------------------------------------------- 十三太刀目：月の輪が走る
function Jusanya.wa(p: Vector3, f: Vector3, mine: boolean)
	local low, side = p - Vector3.new(0, 2.6, 0), f:Cross(Vector3.yAxis)
	local m, r = moon(8.6, 1.2, 34), ring(13, 1.9)
	local at = p + Vector3.new(0, 2.5 * M, 0) + f * 2 -- 相手と自分を隠さない高さ
	Fx.sound("swing_jusanya", p, 1, 0.72); Fx.sound("bell", p, 0.55, 0.9); Fx.sound("kin", p, 0.6, 1.5)
	Fx.card(at, "burst", 8, math.random(0, 360), HOT, 0.20, 1.5, 1.7, true)
	task.spawn(function() -- 頭の上に月が満ち、輪が、十三の段を回しながら開く
		local t = 0
		while t < 0.95 and m.o.Parent do
			t += math.min(0.05, task.wait())
			local a, g = out(t / 0.10) * (1 - ease((t - 0.5) / 0.45)), ease((t - 0.5) / 0.45)
			m.set(at, a, 0, 0.55 + 0.45 * out(t / 0.16) + 0.2 * g)
			r.set(at, a * 0.9, t * 300, 0.5 + 0.75 * out(t / 0.4))
		end
		m.drop(); r.drop()
	end)
	for i = 0, 5 do task.delay(i * 0.040, function() -- 弧が、地を滑るように前へ大きくなっていく
		local c = p + f * (2.5 + i * 4.4) + Vector3.new(0, 0.2 + i * 0.12, 0)
		Fx.slash(CFrame.lookAt(c, c + f), i % 2 == 0 and 8 or -12, 8.5 + i * 2.1, 3.6 + i * 0.35, i % 2 == 0 and HOT or CORE, 0.34, i % 2 == 1, INK, CORE, "fx_sl_jusanya")
		local w = side * (5 + i * 2.3)
		Fx.streak(c - w, c + w, 1.5 - i * 0.12, CORE, 0.30); Fx.streak(c - w * 1.15, c + w * 1.15, 3.2 - i * 0.25, HOT, 0.22)
		if i % 2 == 0 then Fx.dust(c - Vector3.new(0, 2.6, 0), 0.9); Fx.hoop(low + f * (2.5 + i * 4.4) + Vector3.new(0, 0.3, 0), 1.5, 11 + i * 2, 0.45, 0.9, HOT) end
		if i == 2 then Fx.sound("cut_heavy", c, 1, 0.82); Fx.sound("slam", c, 0.6, 1.1); if mine then Fx.hit(1.3) end end
	end) end
	for i = 1, 9 do task.delay(0.08 + i * 0.012, function() -- 床板の欠片が跳ねる
		local q, t, s = board(1.6 + i % 3 * 0.5, i), 0, side * (i - 5) * 1.5 + f * (6 + i * 5 % 11)
		while t < 0.7 and q.o.Parent do t += math.min(0.05, task.wait()); local u = t / 0.7; q.set(low + s * (0.7 + 0.5 * u) + Vector3.new(0, 1 + t * 15 - t * t * 20, 0), 1 - ease((u - 0.6) / 0.4), t * 420 * (i % 2 * 2 - 1) + i * 40) end
		q.drop()
	end) end
end
---------------------------------------------------------------- 奥義：月へ上る十三の段
-- 相手の後ろの夜に、月と、そこへ上る十三の段が現れる。斬るたび段が下から光り、止めで、十三段目に月が落ちる
function Jusanya.dan(mid: Vector3): any
	local o: any = { alive = true, t = 0, lit = 0, hot = 0, ring = nil }
	local low = mid - Vector3.new(0, 2.8, 0)
	local m, w = moon(21, 1.15, 60), ring(30, 1.6)
	local dan = {}
	for i = 1, TOP do
		local p = Fx.spot(Vector3.new(0, -500, 0)) :: Part
		p.Name, p.Material, p.Color, p.CastShadow, p.Transparency = "DanIta", Enum.Material.Wood, Color3.fromRGB(74, 54, 38), false, 1
		local e = plate()
		dan[i] = { p = p, e = e, a = 0, new = 0 }
	end
	function o.stop() if o.alive then o.alive = false; m.drop(); w.drop(); for _, q in dan do q.p:Destroy(); q.e:Destroy() end end end
	function o.hand(n: number) o.hot = 1; o.lit = math.min(TOP - 1, n * 2); Fx.sound("kin", mid, 0.45, 1.0 + n * 0.10) end
	function o.rise(_: Vector3, _yaw: number, left: number) o.ring = { at = o.t, sec = math.max(0.2, left) }; o.lit = TOP; Fx.sound("bell", nil, 0.5, 0.7) end
	function o.boom() o.done = o.t end
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt; o.hot = math.max(0, o.hot - dt / 0.35)
			local c = workspace.CurrentCamera.CFrame.LookVector
			local flat = Vector3.new(c.X, 0, c.Z)
			flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, -1)
			local side = flat:Cross(Vector3.yAxis)
			local u = o.ring and math.clamp((o.t - o.ring.at) / o.ring.sec, 0, 1) or 0
			local gone = o.done and ease((o.t - o.done - 0.30) / 0.7) or 0
			local up = out(o.t / 1.1)
			-- 月は、止めの前に相手の真上へ寄って、大きくなる
			local sky = low + flat * (27 - 9 * ease(u)) - side * 5 * (1 - ease(u)) + Vector3.new(0, 17 - 7 * (1 - up) - 3 * ease(u), 0)
			m.set(sky, up * (1 - gone), 0, 0.85 + 0.45 * ease(u) + 0.06 * o.hot + 0.5 * gone)
			w.set(sky, up * (0.35 + 0.65 * math.max(o.hot, u)) * (1 - gone), o.t * 22 + 200 * ease(u), 0.9 + 0.45 * ease(u) + 0.4 * gone)
			for i, q in dan do
				local on, k = i <= o.lit, out((o.t - 0.10 - i * 0.05) / 0.35)
				if on and not q.on then q.on, q.new = true, 1 end
				q.new = math.max(0, q.new - dt / 0.4)
				q.a += ((on and 1 or 0) - q.a) * math.min(1, dt * 14)
				local f = (i - 1) / (TOP - 1)
				local at = low + flat * (9 + 15 * f) + side * (15 - 19 * f) + Vector3.new(0, 0.3 + 11.5 * f - 3 * (1 - k), 0)
				local cf = CFrame.lookAt(at, at + flat) * CFrame.Angles(0, -0.35, 0) + Vector3.new(0, gone * (3 + i * 0.7), 0)
				q.p.Size, q.p.CFrame, q.p.Transparency = Vector3.new(5.6, 0.42, 2.2), cf, 1 - k * (1 - gone)
				q.e.Size, q.e.CFrame = Vector3.new(5.7, 0.20 + 0.25 * q.new, 0.16), cf * CFrame.new(0, 0.16, 1.1)
				q.e.Color, q.e.Transparency = HOT:Lerp(CORE, 0.4 + 0.6 * q.new), 1 - q.a * k * (1 - gone)
			end
			if o.done and gone >= 1 then break end
		end
		o.stop()
	end)
	return o
end
-- 止め：月の輪が幾重にも広がり、十三の床板が、光りながら夜へ昇る
function Jusanya.boom(low: Vector3, mid: Vector3, off: () -> boolean)
	for i = 0, 3 do task.delay(i * 0.11, function()
		if off() then return end
		Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.5, 0), 2, 40 - i * 7, 0.9, 1.6 - i * 0.25, i % 2 == 0 and HOT or CORE)
		local r, t = ring(16 + i * 7, 1.8), 0
		if i == 0 then Fx.sound("bell", nil, 0.9, 0.6) end
		while t < 0.6 and r.o.Parent and not off() do t += math.min(0.05, task.wait()); r.set(mid + Vector3.new(0, 1, 0), 1 - ease((t - 0.15) / 0.45), t * 160 * (i % 2 * 2 - 1), 0.4 + 1.1 * out(t / 0.6)) end
		r.drop()
	end) end
	for i = 1, TOP do task.delay(0.06 + i * 0.030, function()
		if off() then return end
		local a, r = i / TOP * TAU * 2, (0.9 + i * 0.28) * M
		local q, t, p = board(2.6 + i % 3 * 0.5, i), 0, low + Vector3.new(math.cos(a) * r, 0.8, math.sin(a) * r)
		while t < 1.5 and q.o.Parent and not off() do
			t += math.min(0.05, task.wait())
			q.set(p + Vector3.new(math.sin(t * 2 + i) * 0.7, t * 9.5 - t * t * 1.8, math.cos(t * 1.7 + i) * 0.7), 1 - ease((t - 0.8) / 0.7), t * 90 * (i % 2 * 2 - 1) + i * 37, 1)
		end
		q.drop()
	end) end
end
return Jusanya
