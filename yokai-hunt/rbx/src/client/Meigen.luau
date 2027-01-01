--!strict
-- 刀「鳴弦」：刃のあいだを光の玉が先へ走り、先に着いた時に次の太刀を振ると、音が一つ重なる（数と合否はサーバーが決める）。溜め斬りで、重なった音を一度に放つ / 奥義は、相手を巡る五本の光の線
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Meigen = {}
local HOT, CORE, INK = Color3.fromRGB(104, 196, 255), Color3.fromRGB(236, 250, 255), Color3.fromRGB(12, 18, 32)
local HALF, TAU = Vector2.new(512, 512), math.pi * 2
local A = C.arts.mei
local TOP = A[1]
local GRIP = 0.066 -- Puppet と同じ、刀の握りのずれ
local OTO = { 1, 1.122, 1.26, 1.498, 1.682, 2, 2.245, 2.52, 2.997 } -- 五つの音でできた、昔ながらの音の並び
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
local function ring(size: number, bright: number, lamp: number?): any return Fx.pic("fx_meigen", Vector2.zero, HALF, Vector2.new(size, size), bright, lamp, HOT) end
local function note(size: number, i: number): any return Fx.pic("fx_meigen", i % 2 == 0 and Vector2.new(512, 0) or Vector2.new(0, 512), HALF, Vector2.new(size, size), 1.5) end
local function wave(size: number, bright: number): any return Fx.pic("fx_meigen", Vector2.new(512, 512), HALF, Vector2.new(size, size), bright) end
local function plate(): Part
	local p = Fx.spot(Vector3.new(0, -500, 0)) :: Part
	p.Name, p.Transparency, p.Material, p.Color, p.CastShadow = "Hikari", 1, Enum.Material.Neon, HOT, false
	return p
end
---------------------------------------------------------------- 刃のあいだの、拍の玉と、重なった音
-- 刃のすき間の真ん中（柄からの遠さ m → 刃の側へのずれ m）。tools/swords.py の meigen の形から
local function gap(z: number): number return z < 0.42 and 0.003 - 0.012 * z or -0.002 - 0.155 * (z - 0.42) end
local function spot(z: number, off: number): CFrame return CFrame.new(Vector3.new(-(gap(z) + off), z + GRIP, 0) * M) end
local live: { [any]: any } = {}
function Meigen.follow(key: any, n: number, pup: any, dt: number)
	local a = live[key]
	local slash = (C.slash :: any)[pup.name or ""]
	local mine = slash ~= nil and slash.of == "meigen"
	if not a then
		if n <= 0 and not mine then return end
		a = { n = 0, t = 0, list = {}, flash = 0, time = 9, at = -9, tama = plate() }
		live[key] = a
	end
	local w: CFrame = pup:at("Weapon")
	local hid = pup.tucked == true
	a.t += dt; a.flash = math.max(0, a.flash - dt / 0.45)
	if mine and (pup.name ~= a.name or pup.time < a.time - 0.02) then a.at, a.name = a.t, pup.name end -- 新しい太刀が始まった
	a.time = pup.time
	if n > a.n then Fx.sound("suzu", w.Position, 0.16 + 0.02 * n, OTO[math.min(#OTO, n)]); a.flash = math.max(a.flash, 0.5) elseif n < a.n then a.flash = 1; if not pup.hibiki then Fx.sound("kin", w.Position, 0.16, 0.5) end end
	a.n = n
	-- 拍の玉：根元から先へ走り、いまだという間だけ、先で白く大きく光る
	local s = mine and slash or a.name and (C.slash :: any)[a.name]
	local u = s and (a.t - a.at) / (s.cancel + (A[5] + A[6]) / 2) or 9
	local now = s ~= nil and a.t - a.at >= s.cancel + A[5] and a.t - a.at <= s.cancel + A[6]
	local tama = a.tama
	if s and u < 1.6 and (now or a.t - a.at < s.cancel + A[6]) and not hid then
		local z = 0.13 + 0.50 * math.min(1, u) ^ 1.2
		tama.Size = (now and Vector3.new(0.052, 0.085, 0.030) or Vector3.new(0.020, 0.060, 0.016)) * M
		tama.CFrame = w * spot(z, 0)
		tama.Color, tama.Transparency = now and CORE or HOT, now and 0 or 0.25
		if now and not a.hit then a.hit = true; a.ring = { t = 0, o = ring(2.6, 1.6) } end
	else tama.Transparency = 1; tama.CFrame = CFrame.new(0, -500, 0) end
	if not now then a.hit = false end
	if a.ring then
		local r = a.ring
		r.t += dt
		r.o.set((w * spot(0.63, 0)).Position, 1 - ease(r.t / 0.26), r.t * 200, 0.35 + 0.9 * out(r.t / 0.26))
		if r.t > 0.26 then r.o.drop(); a.ring = nil end
	end
	-- 重なった音：刃のすき間に、波の形に灯る
	local left = false
	for i = 1, TOP do
		local q = a.list[i]
		if i <= n and not q then q = { p = plate(), a = 0, new = 1 }; a.list[i] = q end
		if not q then continue end
		q.a = math.clamp(q.a + (i <= n and dt / 0.08 or -dt / 0.16), 0, 1); q.new = math.max(0, q.new - dt / 0.30)
		if q.a <= 0 then q.p:Destroy(); a.list[i] = nil; continue end
		left = true
		local z = 0.115 + 0.060 * i
		local sway = 0.0085 * math.sin(i * 1.9 + a.t * 9)
		q.p.Size = Vector3.new(0.010 + 0.014 * q.new, 0.052, 0.013 + 0.012 * math.max(q.new, a.flash)) * M
		q.p.CFrame = hid and CFrame.new(0, -500, 0) or w * spot(z, sway) * CFrame.Angles(0, 0, 0.5 * math.cos(i * 1.9 + a.t * 9))
		q.p.Color = HOT:Lerp(CORE, math.max(q.new, a.flash, n >= TOP and 0.5 + 0.5 * math.sin(a.t * 13) or 0))
		q.p.Transparency = 1 - q.a * (0.70 + 0.30 * math.max(q.new, a.flash))
	end
	if not left and n <= 0 and a.t - a.at > 1.6 then Meigen.drop(key) end
end
function Meigen.drop(key: any)
	local a = live[key]
	if not a then return end
	for _, q in a.list do q.p:Destroy() end
	a.tama:Destroy()
	if a.ring then a.ring.o.drop() end
	live[key] = nil
end
---------------------------------------------------------------- 溜め斬り：重なった音を、一度に放つ
function Meigen.hibiki(p: Vector3, f: Vector3, n: number, mine: boolean)
	local low, k = p - Vector3.new(0, 2.6, 0), math.clamp(n / TOP, 0.15, 1)
	local far = A[3] * M
	Fx.sound("swing_meigen", p, 1, 0.75); Fx.sound("bell", p, 0.35 + 0.35 * k, 1.5)
	for i = 1, math.min(n, 5) do task.delay((i - 1) * 0.045, function() Fx.sound("suzu", p, 0.5, OTO[i * 2 - 1] * 0.75) end) end
	Fx.card(p, "burst", 6 + 5 * k, math.random(0, 360), HOT, 0.22, 1.5, 1.7, true)
	for i = 0, 1 + math.floor(3 * k) do task.delay(0.12 + i * 0.075, function() -- 輪が、次々に地を走る
		Fx.hoop(low + Vector3.new(0, 0.3 + i * 0.35, 0), 1.5, far * (1.06 - i * 0.12), 0.42, 1.5 - i * 0.22, i % 2 == 0 and CORE or HOT)
		if i == 0 then Fx.dust(low, 1.2 + k); if mine then Fx.hit(0.7 + 0.8 * k) end end
	end) end
	for i = 0, 2 do task.spawn(function() -- 五本の弦が、震えながら開く
		local q, t, g = wave(10 + 8 * k, 2.0), 0, i * 60
		while t < 0.55 and q.o.Parent do t += math.min(0.05, task.wait()); q.set(p + Vector3.new(0, 0.4, 0), 1 - ease((t - 0.18) / 0.37), g + math.sin(t * 50 + i) * 5, 0.5 + 0.9 * out(t / 0.5)) end
		q.drop()
	end) end
	for i = 1, n do task.spawn(function() -- 音符が、輪に乗って飛ぶ
		local a = (i + 0.3) / n * TAU
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local q, t = note(2.2 + 0.8 * (i % 3) * 0.5, i), -0.06 * (i % 3)
		while t < 0.8 and q.o.Parent do
			t += math.min(0.05, task.wait())
			if t > 0 then local u = t / 0.8; q.set(low + d * (2 + (far - 2) * out(u)) + Vector3.new(0, 1.4 + 3.2 * u + 0.7 * math.sin(u * 9 + i), 0), 1 - ease((u - 0.55) / 0.45), 14 * math.sin(t * 11 + i)) end
		end
		q.drop()
	end) end
	Fx.slash(CFrame.lookAt(p + f * 3, p + f * 4), 10, 9 + 4 * k, 4, HOT, 0.36, false, INK, CORE, "fx_sl_meigen")
end
---------------------------------------------------------------- 奥義：相手を巡る、五本の光の線
-- 五本の線が相手のまわりを巡り、斬るたび音符が一つずつ灯る。止めの前に線が締まり、張りつめて、弾ける
function Meigen.sen(mid: Vector3): any
	local o: any = { alive = true, t = 0, lit = 0, hot = 0 }
	local low = mid - Vector3.new(0, 2.8, 0)
	local N, SEG = 5, 38
	local line, tama = {}, {}
	for i = 1, N do line[i] = {}; for j = 1, SEG do line[i][j] = plate() end end
	for i = 1, 12 do tama[i] = { q = note(4.6, i), a = 0, new = 0 } end
	local w = ring(30, 1.5, 46)
	function o.stop() if o.alive then o.alive = false; w.drop(); for _, l in line do for _, p in l do p:Destroy() end end; for _, q in tama do q.q.drop() end end end
	function o.hand(n: number) o.hot = 1; o.lit = math.min(12, n * 2); Fx.sound("suzu", mid, 0.7, OTO[math.clamp(n, 1, #OTO)] * 0.75) end
	function o.rise(_: Vector3, _yaw: number, left: number) o.ring = { at = o.t, sec = math.max(0.2, left) }; o.lit = 12; Fx.sound("bell", nil, 0.5, 1.5) end
	function o.boom() o.done = o.t end
	local function at(i: number, a: number, r: number, shake: number): Vector3 -- i 本目の線の、向き a の所。波打ちながら巡る
		return low + Vector3.new(math.cos(a) * r, 3.2 + (i - 3) * 1.25 + 1.9 * math.sin(a * 2 + o.t * 1.1) + shake * math.sin(a * 5 + i) * math.sin(o.t * 46 + i * 2), math.sin(a) * r)
	end
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt; o.hot = math.max(0, o.hot - dt / 0.35)
			local u = o.ring and math.clamp((o.t - o.ring.at) / o.ring.sec, 0, 1) or 0
			local gone = o.done and ease((o.t - o.done) / 0.5) or 0
			local r = 15.5 - 7 * ease(u) + 26 * gone
			local shake = 0.10 + 0.55 * o.hot + 0.9 * u
			local eye = workspace.CurrentCamera.CFrame.Position
			for i, l in line do for j, p in l do
				local grow = math.clamp(o.t * 2.4 * SEG / 2 - j - i * 1.5, 0, 1) -- 線が、端から引かれていく
				local a = (j - 1) / SEG * TAU + o.t * 0.35 + 2.2 * ease(u)
				local b = a + TAU / SEG
				local x, y = at(i, a, r, shake), at(i, b, r, shake)
				local wide = math.clamp((x - eye).Magnitude * 0.0036, 0.02, 0.13) * (1 + 0.7 * o.hot + 0.6 * u) -- 目の前の線が、太く見えすぎないように
				p.Size = Vector3.new(wide, wide, (y - x).Magnitude * 1.03)
				p.CFrame = CFrame.lookAt((x + y) / 2, y)
				p.Color, p.Transparency = HOT:Lerp(CORE, math.max(o.hot, u) * 0.85), 1 - grow * (1 - gone) * (0.78 + 0.22 * o.hot)
			end end
			for i, q in tama do
				local on = i <= o.lit
				if on and not q.on then q.on, q.new = true, 1 end
				q.new = math.max(0, q.new - dt / 0.4)
				q.a += ((on and 1 or 0) - q.a) * math.min(1, dt * 14)
				local a = i / 12 * TAU + o.t * 0.35 + 2.2 * ease(u)
				q.q.set(at(1 + i * 2 % 5, a, r - 0.3, shake) + Vector3.new(0, 0.9, 0), q.a * (1 - gone), 8 * math.sin(o.t * 5 + i), 0.8 + 0.7 * q.new + 0.2 * u)
			end
			w.set(mid, (0.25 + 0.75 * math.max(o.hot, u)) * (1 - gone), o.t * 30, 0.7 + 0.25 * o.hot - 0.3 * ease(u) + 0.9 * gone)
			if o.done and gone >= 1 then break end
		end
		o.stop()
	end)
	return o
end
-- 止め：音の輪が幾重にも広がり、音符が夜へ昇る
function Meigen.boom(low: Vector3, mid: Vector3, off: () -> boolean)
	for i = 0, 4 do task.delay(i * 0.09, function()
		if off() then return end
		Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.6, 0), 2, 42 - i * 6, 0.85, 1.6 - i * 0.2, i % 2 == 0 and CORE or HOT)
		Fx.sound("suzu", nil, 0.5, OTO[1 + i * 2] * 0.5)
		local r, t = i % 2 == 0 and ring(18 + i * 6, 1.9) or wave(30 + i * 5, 2.1), 0
		while t < 0.6 and r.o.Parent and not off() do t += math.min(0.05, task.wait()); r.set(mid + Vector3.new(0, 1, 0), 1 - ease((t - 0.15) / 0.45), i % 2 == 0 and t * 120 or i * 25 + 6 * math.sin(t * 60), 0.4 + 1.1 * out(t / 0.6)) end
		r.drop()
	end) end
	for i = 1, 12 do task.delay(0.05 + i * 0.03, function()
		if off() then return end
		local a, r = i / 12 * TAU * 2, (0.9 + i * 0.28) * M
		local q, t, p = note(3.4 + i % 3 * 0.9, i), 0, low + Vector3.new(math.cos(a) * r, 0.8, math.sin(a) * r)
		while t < 1.5 and q.o.Parent and not off() do
			t += math.min(0.05, task.wait())
			q.set(p + Vector3.new(math.sin(t * 2.6 + i) * 1.1, t * 9.5 - t * t * 1.8, math.cos(t * 2.1 + i) * 1.1), 1 - ease((t - 0.8) / 0.7), 16 * math.sin(t * 6 + i), 1)
		end
		q.drop()
	end) end
end
return Meigen
