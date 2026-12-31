--!strict
-- 刀「迎え火」：斬った所に残る渦の狐火（溜め斬りで一度に燃え上がる）/ 無双の提灯行列（太刀に合わせて、火が列を走る）/ 奥義の大きな狐の面（目に火が入り、炎の輪が閉じる）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local Kitsunebi = require(script.Parent:WaitForChild("Kitsunebi")) :: any
local Mukaebi = {}
local HOT, DEEP, TINT = Kitsunebi.HOT, Kitsunebi.DEEP, Kitsunebi.TINT
local CORE, AMBER = Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 150, 70)
local CELL = { uzu = Vector2.new(0, 0), men = Vector2.new(512, 0), cho = Vector2.new(0, 512), me = Vector2.new(512, 512) } -- 渦の狐火・狐の面・赤い提灯・面の目の火
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
-- 宙に浮く絵。set(所, 明るさ, 傾き, 大きさの倍)
local function pic(cell: Vector2, size: number, bright: number, lamp: number?): any
	local o = Fx.spot(Vector3.new(0, -500, 0))
	local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(size, size), 0, bright, 500
	i.AnchorPoint, i.Position, i.BackgroundTransparency, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1, UDim2.fromScale(1, 1)
	i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageTransparency = "rbxassetid://" .. tostring(img.fx_mukae or 0), cell, Vector2.new(512, 512), 1
	i.Parent, g.Parent = g, o
	local l: PointLight? = nil
	if lamp then
		local q = Instance.new("PointLight")
		q.Color, q.Range, q.Brightness, q.Shadows, q.Parent = HOT, lamp, 0, false, o
		l = q
	end
	local s: any = { o = o, g = g, i = i, l = l, at = Vector3.zero }
	function s.set(p: Vector3, a: number, tilt: number?, k: number?)
		s.at = p
		o.Position, i.ImageTransparency, i.Rotation = p, 1 - math.clamp(a, 0, 1), tilt or 0
		if k then g.Size = UDim2.fromScale(size * k, size * k) end
		if l then l.Brightness = 1.6 * a end
	end
	function s.drop() o:Destroy() end
	return s
end
local function blaze(p: Vector3, m: number, sec: number, push: Vector3?, lean: Vector3?) Guren.blaze(p, m * M, sec, push, lean, TINT) end

---------------------------------------------------------------- 斬った所に残る、渦の狐火
-- 二枚の渦が逆の速さで回り、息をするように大きさが揺れる。sec のあと、細く巻いて消える
function Mukaebi.light(p: Vector3, size: number, sec: number): any
	local a, b = pic(CELL.uzu, size, 1.7, 10), pic(CELL.uzu, size * 0.62, 2.2)
	local o: any = { at = p, on = true }
	local w, t, lick = math.random() * 9, 0, 0.3
	Fx.card(p, "burst", size * 1.7, math.random(0, 360), HOT, 0.20, 1.6, 2.4, true)
	blaze(p - Vector3.new(0, 0.3 * M, 0), 0.62, 0.34)
	local function drop() a.drop(); b.drop() end
	task.spawn(function()
		while t < sec and o.on and a.o.Parent do
			local dt = math.min(0.05, task.wait())
			t += dt
			if not o.on then return end
			o.at = p + Vector3.new(math.sin(t * 1.3 + w) * 0.20, t * 0.12 + math.sin(t * 2.1 + w) * 0.14, math.cos(t * 1.1 + w) * 0.14)
			local born, gone = out(t / 0.24), ease((t - sec + 0.7) / 0.7)
			local see, k = born * (1 - gone), (0.35 + 0.65 * born) * (1 - 0.6 * gone) * (1 + 0.07 * math.sin(t * 5.2 + w))
			local spin = -t * 230 - 420 * (1 - born) - 260 * gone -- 出る時と消える時は、速く巻く
			a.set(o.at, see * 0.92, spin + w * 40, k); b.set(o.at, see, -spin * 0.6 + w * 70, k * (1 + 0.12 * math.sin(t * 7.3 + w)))
			if t > lick then lick = t + 0.5 + math.random() * 0.4; Fx.motes("ember", o.at, Vector3.yAxis, 0.18) end
		end
		if o.on then o.on = false; drop() end
	end)
	function o.stop(crash: boolean?)
		if not o.on then return end
		o.on = false
		if crash then blaze(o.at, 0.6, 0.3) end
		drop()
	end
	-- 燃え上がる前：その場で縮みながら、白くなるまで速く巻く → 火柱
	function o.go(wait: number, to: Vector3, big: boolean)
		if not o.on then return end
		o.on = false
		local from, u = o.at, 0
		task.spawn(function()
			if wait > 0 then task.wait(wait) end
			while u < 1 and a.o.Parent do
				u = math.min(1, u + math.min(0.05, task.wait()) / 0.13)
				local at = from:Lerp(to, 0.35 * u * u)
				a.set(at, 1, -u * u * 640, 1 - 0.45 * u); b.set(at, 1, u * u * 520, 1 + 0.7 * u)
			end
			local at = from:Lerp(to, 0.35)
			drop()
			Fx.card(at, "burst", 7, math.random(0, 360), HOT, 0.22, 1.8, 3, true); Fx.card(at, "ring", 3.2, 0, CORE, 0.30, 2.8, 1.8)
			for i = 0, big and 2 or 1 do blaze(at + Vector3.new(0, (i * 0.42 - 0.45) * M, 0), 1.35 - i * 0.28, 0.42 + i * 0.06, Vector3.new(0, 0.55 * M, 0)) end
			Fx.motes("ember", at, Vector3.yAxis, 1.1)
		end)
	end
	return o
end
-- 溜め斬り：残った渦が次々に巻き上がり、火の筋でつながって、一つの大きな炎になる（Swing の REEL から）
function Mukaebi.flare(from: Vector3, to: Vector3, list: { any }, mine: boolean)
	local n, low = #list, to - Vector3.new(0, 1.0 * M, 0)
	local k = 0.6 + n * 0.09
	Fx.sound("soul", from, 0.5, 0.8); Fx.sound("honoo_fuku", to, 0.6, 1.3)
	for i, h in list do
		local a = i / n * TAU
		h.go((i - 1) * 0.018, to + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.6 * M, i % 3 == 1)
		Fx.streak(h.at, list[i % n + 1].at, 0.45, i % 2 == 0 and CORE or HOT, 0.20)
	end
	task.delay(0.24, function() -- 傷が入る時（Main.server と同じ）
		Fx.hoop(low + Vector3.new(0, 0.3, 0), 1, 9 + 7 * k, 0.42, 1.1 * k, HOT); Fx.hoop(low + Vector3.new(0, 1.0, 0), 1, 6 + 4 * k, 0.34, 0.6 * k, CORE)
		Fx.card(to, "burst", 8 + n * 0.8, math.random(0, 360), CORE, 0.24, 1.8, 3.4, true)
		for i = 0, 2 do blaze(low + Vector3.new(0, i * 0.62 * M, 0), (2.5 - i * 0.55) * (0.55 + 0.45 * k), 0.5 + i * 0.07, Vector3.new(0, 0.7 * M, 0)) end
		for i = 1, 4 + n do local a = i / (4 + n) * TAU; local d = Vector3.new(math.cos(a), 0, math.sin(a)); blaze(low + d * 0.5 * M, 0.72 * k, 0.46, d * 0.95 * M * k, (d + Vector3.yAxis).Unit) end
		Fx.motes("ember", to, Vector3.yAxis, 1.4 + n * 0.2); Fx.impact(to, Vector3.yAxis, k, HOT); Fx.scorch(low, 0.8 * k)
		Fx.sound("honoo_wareru", to, 0.6, 1.05); Fx.sound("cut_heavy", to, 0.9, 1.0)
		if mine then Fx.hit(math.min(1.6, 0.7 + n * 0.1)) end
	end)
end

---------------------------------------------------------------- 無双：左右に並ぶ、赤い提灯の行列
local live: { [any]: any } = {}
local ROW = 6
local function row(i: number): (number, number) local side = i % 2 == 0 and 1 or -1; return side, (i + 1) // 2 end -- 右・左、前から何番目
function Mukaebi.follow(key: any, on: boolean, cf: CFrame, dt: number)
	local a = live[key]
	if not a then
		if not on then return end
		a = { t = 0, a = 0, step = 0, list = {}, cf = cf }
		for i = 1, ROW * 2 do a.list[i] = { s = pic(CELL.cho, 2.5, 1.35, i % 4 == 1 and 14 or nil), pop = 0, w = math.random() * 9 } end
		live[key] = a
	end
	a.t += dt
	if a.hide then a.hide -= dt; if a.hide <= 0 then a.hide = nil end end
	a.a = math.clamp(a.a + (on and not a.hide and dt / 0.9 or -dt / 0.5), 0, 1)
	if not on and a.a <= 0 then Mukaebi.drop(key) return end
	-- 列は、遅れて付いてくる。人が運んでいるように、一つずつ上下する
	local want = cf.Position
	local p = a.cf.Position:Lerp(want, 1 - math.exp(-dt * 3.2))
	a.cf = CFrame.new(p) * a.cf.Rotation:Lerp(cf.Rotation, 1 - math.exp(-dt * 2.2))
	for i, q in a.list do
		local side, n = row(i)
		local see = ease((a.a * (1 + 0.14 * ROW) - 0.14 * (n - 1))) -- 前から順に、灯りがともる
		local walk = math.abs(math.sin(a.t * 3.1 + n * 0.9 + (side > 0 and 0.5 or 0)))
		q.pop = math.max(0, q.pop - dt / 0.42)
		local x, z = side * (1.75 + 0.16 * n) * M, (1.7 - n * 1.05) * -M -- 行列は、本人の前から後ろへ。道を空けて、敵を隠さない
		local at = (a.cf * CFrame.new(x, (1.35 + 0.10 * walk + 0.05 * math.sin(a.t * 1.7 + q.w)) * M, z)).Position
		q.s.set(at, see * (0.88 + 0.08 * math.noise(a.t * 5, q.w) + 0.12 * q.pop), math.sin(a.t * 2.2 + q.w) * 5 + side * q.pop * 16, 1 + 0.28 * ease(q.pop))
		if q.act then
			q.act -= dt
			if q.act <= 0 then
				q.act = nil; q.pop = 1
				local low = Vector3.new(at.X, a.cf.Position.Y + 0.1, at.Z)
				blaze(low + Vector3.new(0, 0.1 * M, 0), q.big and 1.15 or 0.8, 0.42, nil, nil); Fx.motes("ember", at, Vector3.yAxis, 0.4)
				if q.last then Fx.streak(q.last, low, 0.55, HOT, 0.24) end
			end
		end
	end
end
-- 太刀が出るたび、火が列の後ろから前へ走り、先頭から相手へ飛び込む
function Mukaebi.strike(key: any, step: number, last: boolean)
	local a = live[key]
	if not a or a.hide or a.a < 0.4 then return end
	local cf = a.cf
	for i, q in a.list do
		local side, n = row(i)
		if not last and side ~= (step % 2 == 0 and 1 or -1) then continue end
		q.act, q.big = 0.02 + (ROW - n) * 0.035, last
		local p = a.list[i + 2]
		q.last = p and Vector3.new(p.s.at.X, cf.Position.Y + 0.1, p.s.at.Z) or nil
	end
	for _, side in last and { -1, 1 } or { step % 2 == 0 and 1 or -1 } do
		task.delay(0.02 + ROW * 0.035, function()
			if live[key] ~= a then return end
			local from = (cf * CFrame.new(side * 1.9 * M, 0.6 * M, -0.7 * M)).Position
			local to = (cf * CFrame.new(side * 0.15 * M, 0.95 * M, -2.2 * M)).Position
			Fx.streak(from, to, last and 1.5 or 1.0, HOT, 0.24); Fx.streak(from:Lerp(to, 0.2), to, 0.4, CORE, 0.18)
			blaze(to - Vector3.new(0, 0.4 * M, 0), last and 1.6 or 1.05, 0.36, Vector3.new(0, 0.4 * M, 0)); Fx.motes("ember", to, cf.LookVector, last and 1.2 or 0.7)
			Fx.sound("honoo_fuku", to, last and 0.5 or 0.28, last and 1.0 or 1.35)
		end)
	end
end
function Mukaebi.hide(key: any, sec: number) if live[key] then live[key].hide = sec end end
function Mukaebi.drop(key: any)
	local a = live[key]
	if not a then return end
	for _, q in a.list do q.s.drop() end
	live[key] = nil
end

---------------------------------------------------------------- 奥義
-- 火が輪に並び、斬るたび一つずつ灯る。その後ろの夜に、大きな狐の面が浮かび、目に火が入る。止めと同時に、輪が閉じる
local RING, FAR = 16, 6.6
function Mukaebi.new(mid: Vector3): any
	local o: any = { alive = true, t = 0, lit = 0, eye = 0, eyeTo = 0, shut = nil }
	local low = mid - Vector3.new(0, 2.8, 0)
	local face, eye, glare = pic(CELL.men, 23, 1.05, 60), pic(CELL.me, 23, 2.6), pic(CELL.me, 23, 1.6)
	face.g.AlwaysOnTop, eye.g.AlwaysOnTop = false, false
	local fire: { any } = {}
	for i = 1, RING do local a = i / RING * TAU; fire[i] = { d = Vector3.new(math.cos(a), 0, math.sin(a)), s = pic(CELL.uzu, 1.9, 1.8, i % 4 == 0 and 12 or nil), w = i * 1.7, a = 0, tick = 0.1 * (i % 5) } end
	Fx.hoop(low + Vector3.new(0, 0.3, 0), 1, FAR * M, 0.7, 1.2, HOT)
	function o.stop() if o.alive then o.alive = false; face.drop(); eye.drop(); glare.drop(); for _, q in fire do q.s.drop() end end end
	-- 一太刀ごと：輪の火が、向かい合って灯る
	function o.hand(n: number)
		o.lit = math.min(RING, o.lit + 3); o.eyeTo = math.min(0.55, 0.12 * n)
		local q = fire[(n * 5) % RING + 1]
		Fx.streak(low + q.d * FAR * M + Vector3.new(0, 0.4 * M, 0), mid, 0.8, n % 2 == 0 and CORE or HOT, 0.22); blaze(mid - Vector3.new(0, 0.5 * M, 0), 1.3, 0.36, Vector3.new(0, 0.4 * M, 0))
		Fx.sound("hi_tomoru", mid, 0.5, 0.8 + n * 0.06)
	end
	-- 止めの前：残らず灯り、面の目が燃え、輪が閉じはじめる
	function o.rise(_: Vector3, _yaw: number, left: number)
		o.lit, o.eyeTo, o.shut = RING, 1, { at = o.t, sec = math.max(0.2, left) }
		Fx.sound("suzu", nil, 0.8, 0.62); Fx.sound("roar_kitsune", nil, 0.55, 0.62)
	end
	function o.boom() o.done = o.t end
	task.spawn(function()
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			local cam = workspace.CurrentCamera.CFrame
			local flat = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z)
			flat = flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, -1)
			o.eye += (o.eyeTo - o.eye) * (1 - math.exp(-dt * 9))
			local u = o.shut and math.clamp((o.t - o.shut.at) / o.shut.sec, 0, 1) or 0
			local gone = o.done and ease((o.t - o.done - 0.10) / 0.55) or 0
			-- 面は、いつも画面の奥。暗がりから少しずつ現れ、止めへ向かって、のしかかるように近づく
			local at = low + flat * (15 - 6.5 * ease(u)) + Vector3.new(0, 12.6 - 1.6 * ease(u) + 0.3 * math.sin(o.t * 1.4), 0)
			local see = ease((o.t - 0.25) / 1.0) * (0.50 + 0.42 * o.eye) * (1 - gone)
			local k = 0.86 + 0.16 * out(o.t / 1.6) + 0.34 * ease(u) + 0.5 * gone
			local tilt = math.sin(o.t * 0.9) * 2.2 - 5 * (1 - ease(u))
			face.set(at, see, tilt, k)
			face.i.ImageColor3 = Color3.fromRGB(255, 176, 150):Lerp(Color3.fromRGB(255, 236, 224), o.eye) -- 下からの火で赤い
			local near = at - cam.LookVector * 0.5
			local flick = 0.90 + 0.10 * math.noise(o.t * 11, 3)
			eye.set(near, o.eye * flick * (1 - gone), tilt, k); glare.set(near - cam.LookVector * 0.3, 0.55 * math.max(0, o.eye - 0.4) / 0.6 * flick * (1 - gone), tilt, k * (1.05 + 0.03 * math.sin(o.t * 17)))
			-- 炎の輪
			local r = FAR * M * (1 - 0.93 * u ^ 2.6)
			for i, q in fire do
				local want = (i * 7) % RING + 1 <= o.lit and 1 or 0
				if want > 0 and q.a == 0 and o.done == nil then q.a = 0.01; blaze(low + q.d * r, 1.0, 0.4) end
				q.a = math.clamp(q.a + (want > 0 and q.a > 0 and dt / 0.22 or 0), 0, 1)
				local b = o.t * (0.35 + 2.6 * u * u)
				local d = Vector3.new(q.d.X * math.cos(b) - q.d.Z * math.sin(b), 0, q.d.X * math.sin(b) + q.d.Z * math.cos(b))
				local p = low + d * r + Vector3.new(0, (0.42 + 0.12 * math.sin(o.t * 3 + q.w)) * M, 0)
				q.s.set(p, q.a * (1 - (o.done and 1 or 0)), -o.t * 260 + q.w * 40, 1 + 0.3 * u)
				q.tick -= dt
				if q.a > 0.5 and not o.done and q.tick <= 0 then q.tick = u > 0 and 0.11 or 0.30; blaze(p - Vector3.new(0, 0.34 * M, 0), 0.95 + 0.35 * u, 0.36, nil, u > 0 and (Vector3.yAxis - d * 0.5).Unit or nil) end -- 閉じる時は、舌が内へなびく
			end
			if o.done and gone >= 1 then break end
		end
		o.stop()
	end)
	return o
end
-- 止め：閉じた輪が、花のように開く火柱になる。面は火の中へほどけ、提灯が一つずつ夜へ帰る
function Mukaebi.boom(low: Vector3, mid: Vector3, off: () -> boolean)
	for i = 0, 3 do task.delay(i * 0.04, function() if not off() then blaze(low + Vector3.new(0, i * 1.25 * M, 0), 4.4 - i * 0.7, 0.62 + i * 0.08, Vector3.new(0, 1.1 * M, 0)) end end) end
	for ring = 1, 3 do
		local n = 6 + ring * 4
		task.delay(0.05 + ring * 0.07, function()
			if off() then return end
			for i = 1, n do local a = i / n * TAU + ring * 0.4; local d = Vector3.new(math.cos(a), 0, math.sin(a)); blaze(low + d * ring * 1.35 * M, 1.9 - ring * 0.25, 0.55, d * 1.0 * M, (Vector3.yAxis + d * 0.45).Unit) end
			Fx.sound("honoo_fuku", mid, 0.5, 1.1 - ring * 0.12)
		end)
	end
	for i = 1, 12 do task.delay(0.45 + i * 0.05, function()
		if off() then return end
		local a, r = i * 2.4, (1.6 + i * 0.30) * M
		local s, t, p = pic(CELL.cho, 1.9 + i % 3 * 0.35, 1.3), 0, low + Vector3.new(math.cos(a) * r, 0.9 * M, math.sin(a) * r)
		while t < 2.2 and s.o.Parent and not off() do
			t += math.min(0.05, task.wait())
			s.set(p + Vector3.new(math.sin(t * 1.2 + i) * 0.7, t * t * 1.5 + t * 1.4, 0), ease(t / 0.3) * (1 - ease((t - 1.4) / 0.8)), math.sin(t * 1.7 + i) * 7)
		end
		s.drop()
	end) end
end
Mukaebi.AMBER = AMBER
Mukaebi.DEEP = DEEP
return Mukaebi
