--!strict
-- 刀「夕鐘」：斬るたび、焼けた頁が身のまわりを巡り（八枚まで。数はサーバーが数える）、溜め斬りで下校の鐘が三度鳴って、輪が三重に広がる / 奥義は、夕焼けの校舎の影が立ち上がり、鐘が鳴る
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Yugane = {}
local HOT, CORE, DUSK, INK = Color3.fromRGB(255, 138, 58), Color3.fromRGB(255, 228, 164), Color3.fromRGB(196, 52, 34), Color3.fromRGB(24, 14, 20)
local TAU = math.pi * 2
local HALF = Vector2.new(512, 512)
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
local function bell(size: number, bright: number, lamp: number?): any return Fx.pic("fx_yugane", Vector2.new(0, 512), HALF, Vector2.new(size, size), bright, lamp, HOT) end
local function page(size: number): any return Fx.pic("fx_yugane", HALF, HALF, Vector2.new(size, size), 1.0) end
---------------------------------------------------------------- 身のまわりの頁
local live: { [any]: any } = {}
local TOP = C.arts.geko[1]
function Yugane.follow(key: any, n: number, chest: Vector3, dt: number)
	local a = live[key]
	if not a then
		if n <= 0 then return end
		a = { t = 0, n = 0, list = {} }
		live[key] = a
	end
	a.t += dt
	if n > a.n then Fx.sound("paper", chest, 0.3, 1.1 + n * 0.05); if n >= TOP then Fx.sound("bell", chest, 0.35, 0.9); Fx.hoop(chest - Vector3.new(0, 2.4, 0), 1.5, 8, 0.45, 0.5, HOT) end end
	a.n = n
	local left = false
	for i = 1, TOP do
		local q = a.list[i]
		if i <= n and not q then q = { s = page(1.15 + i % 3 * 0.12), a = 0, w = i * 2.4 }; a.list[i] = q end
		if q then
			q.a = math.clamp(q.a + (i <= n and dt / 0.22 or -dt / 0.12), 0, 1)
			local b = a.t * (n >= TOP and 2.2 or 1.35) + i * TAU / TOP
			-- 八枚が、低い所と高い所を交互に巡る。胸の前は空けて、敵を隠さない
			q.s.set(chest + Vector3.new(math.cos(b) * 1.0 * M, (i % 2 * 0.62 - 0.45 + 0.08 * math.sin(a.t * 2 + q.w)) * M, math.sin(b) * 1.0 * M), 0.88 * q.a, math.sin(a.t * 1.7 + q.w) * 24, 0.5 + 0.5 * out(q.a))
			if q.a <= 0 then q.s.drop(); a.list[i] = nil else left = true end
		end
	end
	if not left and n <= 0 then live[key] = nil end
end
function Yugane.drop(key: any) local a = live[key]; if a then for _, q in a.list do q.s.drop() end; live[key] = nil end end
---------------------------------------------------------------- 溜め斬り：下校の鐘
-- 頭の上で鐘が三度揺れ、そのたび輪が一つ、だんだん遠くまで広がる。n: 溜まっていた頁
function Yugane.geko(p: Vector3, f: Vector3, n: number, mine: boolean)
	local g = C.arts.geko
	local k, low = 0.6 + 0.4 * n / TOP, p - Vector3.new(0, 2.6, 0)
	local s, side = bell(6.4 * k, 1.25, 30), f:Cross(Vector3.yAxis)
	local top = p + Vector3.new(0, 1.75 * M, 0)
	Fx.sound("swing_yugane", p, 0.9, 0.8); Fx.card(top, "burst", 8 * k, math.random(0, 360), HOT, 0.26, 1.7, 2.6, true)
	task.spawn(function()
		local t = 0
		while t < 1.25 and s.o.Parent do
			t += math.min(0.05, task.wait())
			-- 揺れの端で鳴る：0.18 / 0.42 / 0.66
			local swing = math.sin((t - 0.06) * TAU / 0.48) * 26 * math.exp(-math.max(0, t - 0.7) * 2.2)
			s.set(top + Vector3.new(0, 0.35 * (1 - out(t / 0.2)), 0), out(t / 0.12) * (1 - ease((t - 0.85) / 0.4)), swing, 0.6 + 0.4 * out(t / 0.18))
		end
		s.drop()
	end)
	for i = 1, 3 do task.delay(g[4] + (i - 1) * g[5], function()
		local r = g[3] * M * (0.52 + 0.16 * i)
		Fx.sound("bell", p, 0.75 - i * 0.12, 0.62 + (i % 2) * 0.05); Fx.sound("cut_heavy", p, 0.5, 0.9)
		Fx.hoop(low + Vector3.new(0, 0.3, 0), 1.5, r, 0.46, 1.25 * k, i == 2 and CORE or HOT); Fx.hoop(top - Vector3.new(0, 0.5, 0), 1, r * 0.55, 0.34, 0.5 * k, CORE)
		for j = 1, 7 do -- 頁が、輪に乗って飛ぶ
			local a = (j + i * 0.33) / 7 * TAU
			local d = side * math.cos(a) + f * math.sin(a)
			local q, t = page(1.5), 0
			task.spawn(function() while t < 0.5 and q.o.Parent do t += math.min(0.05, task.wait()); local u = t / 0.5; q.set(low + d * r * out(u) + Vector3.new(0, 1.1 + math.sin(u * math.pi) * 1.3, 0), 1 - ease((u - 0.45) / 0.55), u * 320 + j * 50, 1 - 0.35 * u) end; q.drop() end)
		end
		Fx.motes("ember", p, Vector3.yAxis, 0.9 * k); if i == 1 then Fx.dust(low, 1.2 * k) end
		if mine then Fx.hit(0.35 + 0.08 * n) end
	end) end
end
---------------------------------------------------------------- 奥義：夕焼けの校舎の影
-- 相手の後ろの夜に、校舎の影が地から立ち上がる。斬るたび窓が燃え、止めで鐘が鳴る
function Yugane.school(mid: Vector3): any
	local o: any = { alive = true, t = 0, hot = 0, ring = nil }
	local low = mid - Vector3.new(0, 2.8, 0)
	local house = Fx.pic("fx_yugane", Vector2.zero, Vector2.new(1024, 512), Vector2.new(58, 29), 1.0, 60, HOT)
	local s = bell(9, 1.3)
	local leaf = {}
	for i = 1, 12 do leaf[i] = { s = page(1.7 + i % 3 * 0.3), w = i * 1.9, r = (2.2 + i % 4 * 0.9) * M } end
	function o.stop() if o.alive then o.alive = false; house.drop(); s.drop(); for _, q in leaf do q.s.drop() end end end
	function o.hand(n: number) o.hot = 1; Fx.sound("bell", mid, 0.22, 1.3 + n * 0.03) end
	function o.rise(_: Vector3, _yaw: number, left: number) o.ring = { at = o.t, sec = math.max(0.2, left) }; Fx.sound("creak", nil, 0.6, 0.6) end
	function o.boom() o.done = o.t end
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			o.hot = math.max(0, o.hot - dt / 0.35)
			local c = workspace.CurrentCamera.CFrame.LookVector
			local flat = Vector3.new(c.X, 0, c.Z)
			flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, -1)
			local up, u = out((o.t - 0.15) / 1.3), o.ring and math.clamp((o.t - o.ring.at) / o.ring.sec, 0, 1) or 0
			local gone = o.done and ease((o.t - o.done - 0.35) / 0.8) or 0
			house.set(low + flat * (24 - 6 * ease(u)) + Vector3.new(0, 12.2 - 13 * (1 - up), 0), up * (0.74 + 0.16 * o.hot + 0.1 * u) * (1 - gone), 0, 0.92 + 0.16 * ease(u) + 0.10 * gone)
			house.g.Brightness = 0.9 + 0.5 * o.hot + 0.4 * u
			-- 鐘は、止めの前に頭の上へ下りてきて、大きく振りかぶる
			local after = o.done and o.t - o.done or 0
			local swing = o.done and -34 * math.cos(after * TAU / 0.62) * math.exp(-after * 1.8) or 34 * ease(u)
			s.set(low + flat * 3.5 + Vector3.new(0, 14.5 - 3.5 * out(u), 0), (u > 0 and out(u / 0.3) or 0) * (1 - gone), swing, 0.8 + 0.3 * u)
			for i, q in leaf do
				local b = o.t * (0.8 + 1.6 * u) + q.w
				q.s.set(low + Vector3.new(math.cos(b) * q.r * (1 - 0.6 * u), 1.4 + (i * 5 % 7) * 1.1 + math.sin(o.t * 1.8 + q.w) * 0.5, math.sin(b) * q.r * (1 - 0.6 * u)), ease((o.t - i * 0.07) / 0.3) * 0.9 * (1 - gone), math.sin(o.t * 1.5 + q.w) * 40)
			end
			if o.done and gone >= 1 then break end
		end
		o.stop()
	end)
	return o
end
-- 止め：鐘が一つ鳴り、夕焼けの輪が幾重にも広がって、頁が燃えながら夜へ昇る
function Yugane.boom(low: Vector3, mid: Vector3, off: () -> boolean)
	for i = 0, 4 do task.delay(i * 0.13, function()
		if off() then return end
		Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.5, 0), 2, 38 - i * 5, 0.9, 1.5 - i * 0.2, i % 2 == 0 and HOT or CORE); Fx.hoop(mid + Vector3.new(0, 5, 0), 1, 20 - i * 2, 0.7, 0.7, DUSK)
		if i < 3 then Fx.sound("bell", nil, 0.95 - i * 0.28, 0.5 + i * 0.02) end
	end) end
	for i = 1, 20 do task.delay(0.10 + i * 0.025, function()
		if off() then return end
		local a, r = i * 2.4, (0.8 + i * 0.22) * M
		local q, t, p = page(1.6 + i % 3 * 0.4), 0, low + Vector3.new(math.cos(a) * r, 1, math.sin(a) * r)
		while t < 1.7 and q.o.Parent and not off() do
			t += math.min(0.05, task.wait())
			q.set(p + Vector3.new(math.sin(t * 2 + i) * 1.0, t * 8.5 - t * t * 1.6, math.cos(t * 1.7 + i) * 0.8), 1 - ease((t - 0.9) / 0.8), t * 130 * (i % 2 * 2 - 1) + i * 40, 1 - 0.3 * t / 1.7)
			if i % 4 == 0 and t < 1 and math.random() < 0.08 then Fx.motes("ember", q.at, Vector3.yAxis, 0.25) end
		end
		q.drop()
	end) end
end
Yugane.INK = INK
return Yugane
