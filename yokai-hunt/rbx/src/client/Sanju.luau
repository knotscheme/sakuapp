--!strict
-- 刀「雲居」の技：猿・虎・蛇。太刀ごとに一つずつ憑き、溜め斬りで、溜まった物が同時に前へ走る。三つ揃うと、雷が落ちる
-- （溜まった物はサーバーが決めて "Heat" に入れる。1=猿 2=虎 4=蛇 の足し算。ここは姿だけ）
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local C, Assets = require(Shared.Config), require(Shared.Assets)
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Sanju = {}
local BOLT, CORE, TORA, KUMO = Color3.fromRGB(110, 196, 255), Color3.fromRGB(232, 246, 255), Color3.fromRGB(255, 140, 46), Color3.fromRGB(24, 26, 34)
local CELL = { Vector2.new(0, 0), Vector2.new(512, 0), Vector2.new(512, 512), Vector2.new(0, 512) } -- 猿・虎の爪・蛇・雷の枝
local HOT = { BOLT, TORA, BOLT }
local TAU = math.pi * 2
local live: { [any]: any } = {}
local function has(mask: number, i: number): boolean return bit32.band(mask, 2 ^ (i - 1)) ~= 0 end
-- 絵を一枚、宙に。flip: 左右を返す（蛇は左向きの絵）
local function face(i: number, size: number, bright: number, flip: boolean?): any
	local h = Fx.spot(Vector3.zero)
	local g, im = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(size, size), 0, bright, 400
	im.BackgroundTransparency, im.Size, im.AnchorPoint, im.Position = 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	im.Image, im.ImageTransparency = "rbxassetid://" .. tostring((Assets.img :: any).fx_nue or 0), 1
	im.ImageRectOffset, im.ImageRectSize = CELL[i] + Vector2.new(flip and 512 or 0, 0), Vector2.new(flip and -512 or 512, 512)
	im.Parent, g.Adornee, g.Parent = g, h, h
	return { h = h, g = g, im = im }
end
-- 進む向きが、画面の右か左か
local function right(d: Vector3): boolean return d:Dot(workspace.CurrentCamera.CFrame.RightVector) > 0 end
-- 折れ曲がる稲妻。a → b
local function zig(a: Vector3, b: Vector3, w: number, bend: number, sec: number)
	local n = 9
	local h = Fx.spot(Vector3.zero, sec + 0.2)
	h.CFrame = CFrame.identity
	local at: { Attachment } = {}
	for i = 0, n do
		local o = Instance.new("Attachment")
		o.Position = (i == 0 and a or i == n and b) or a:Lerp(b, i / n) + Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 0.6, math.random() - 0.5) * bend
		o.Parent = h; at[i + 1] = o
	end
	for i = 1, n do for k = 1, 2 do -- 青い光の芯に、白い筋。継ぎ目で太さをそろえ、先へ細る
		local m = Instance.new("Beam")
		local z = k == 1 and w * 3 or w
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.LightEmission, m.LightInfluence = at[i], at[i + 1], true, 1, 1, 0
		m.Color, m.Transparency = ColorSequence.new(k == 1 and BOLT or CORE), NumberSequence.new(k == 1 and 0.55 or 0)
		m.Width0, m.Width1, m.Parent = z * (1 - 0.55 * (i - 1) / n), z * (1 - 0.55 * i / n), h
		Tween:Create(m, TweenInfo.new(sec, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play()
	end end
end
Sanju.zig = zig
-- 太刀を振る間、その獣の顔が刃に重なって、噛みつくように前へ出る。step: 1 猿 2 虎 3 蛇
function Sanju.swing(r: any, step: number, on: boolean)
	local look, side = r.CFrame.LookVector, r.CFrame.RightVector
	local k = on and 1.3 or 1
	local a, b
	if step == 1 then a, b = Vector3.new(0, 5.2, 0) + look * 3.0, Vector3.new(0, 0.3, 0) + look * 6.0 -- 上から叩き落とす
	elseif step == 2 then a, b = side * 3.6 + look * 4.4 + Vector3.new(0, 0.2, 0), side * -3.6 + look * 4.4 - Vector3.new(0, 0.6, 0) -- 横へ薙ぐ
	else a, b = look * 2.6 + Vector3.new(0, 0.9, 0), look * 9.2 + Vector3.new(0, 0.5, 0) end -- まっすぐ噛む
	local q = face(step, (step == 2 and 6.4 or 4.6) * k, 2.2, step == 3 and right(look))
	local from = r.Position
	if step == 2 then q.im.Rotation = 64 end
	task.spawn(function()
		local t, sec, puff = 0, 0.30, 0
		while t < sec and q.h.Parent do
			t += task.wait()
			local u = math.min(1, t / sec)
			local e = 1 - (1 - u) ^ 2.4
			q.h.Position = from + a:Lerp(b, e)
			q.im.ImageTransparency = u < 0.18 and 1 - u / 0.18 * 0.9 or 0.1 + 0.9 * math.max(0, (u - 0.5) / 0.5)
			q.im.Size = UDim2.fromScale(0.72 + 0.28 * e, 0.72 + 0.28 * e)
			if puff < 3 and u > puff * 0.25 then puff += 1; Fx.motes("soot", q.h.Position, look, 0.5) end
		end
		q.h:Destroy()
	end)
	if step == 3 then zig(from + a, from + b, 0.16 * k, 1.6, 0.26) end
end
-- 毎コマ。mask: 溜まっている獣, feet: 足元。体のまわりを、溜まった顔だけが巡る
function Sanju.follow(key: any, mask: number, chest: Vector3, dt: number)
	local a = live[key]
	if not a then
		if mask <= 0 then return end
		a = { t = 0, mask = 0, list = {} }
		live[key] = a
	end
	a.t += dt
	local left = false
	for i = 1, 3 do
		local q = a.list[i]
		if has(mask, i) and not q then
			q = face(i, i == 2 and 1.25 or 1.5, 1.6); q.see = 0; a.list[i] = q
			local l = Instance.new("PointLight")
			l.Color, l.Shadows, l.Range, l.Brightness, l.Parent = HOT[i], false, 9, 0, q.h
			q.l = l
			Fx.sound("hi_tomoru", chest, 0.25, 0.7 + i * 0.12)
			if mask == 7 then Fx.sound("bell", chest, 0.3, 0.6); Fx.card(chest, "ring", 6, 0, BOLT, 0.32, 2.2, 1.8) end -- 三つ、揃った
		end
		if q then
			local on = has(mask, i)
			q.see = math.clamp(q.see + (on and dt / 0.2 or -dt / 0.08), 0, 1)
			local w = a.t * (mask == 7 and 2.6 or 1.5) + i * TAU / 3
			q.h.Position = chest + Vector3.new(math.cos(w) * 3.3, 0.9 + math.sin(a.t * 2.3 + i) * 0.35, math.sin(w) * 3.3)
			q.im.ImageTransparency = 1 - q.see * (mask == 7 and 0.92 or 0.68)
			q.l.Brightness = 0.9 * q.see
			if not on and q.see <= 0 then q.h:Destroy(); a.list[i] = nil else left = true end
		end
	end
	a.mask = mask
	if mask == 7 and a.t > (a.zap or 0) then -- 揃っている間、顔から顔へ、細い稲妻が走る
		a.zap = a.t + 0.32 + math.random() * 0.3
		local i = math.random(1, 3)
		local p, q = a.list[i], a.list[i % 3 + 1]
		if p and q then zig(p.h.Position, q.h.Position, 0.07, 1.4, 0.2) end
	end
	if not left and mask <= 0 then live[key] = nil end
end
function Sanju.drop(key: any) local a = live[key]; if a then for _, q in a.list do q.h:Destroy() end; live[key] = nil end end
-- 走った跡。継ぎ目で切れない、太さの同じ光
local function tail(a: Vector3, b: Vector3, w: number, color: Color3, clear: number, sec: number)
	local h = Fx.spot(Vector3.zero, sec + 0.2)
	h.CFrame = CFrame.identity
	local u, v, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	u.Position, v.Position, u.Parent, v.Parent = a, b, h, h
	m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.LightEmission, m.LightInfluence = u, v, true, 1, 1, 0
	m.Color, m.Transparency, m.Width0, m.Width1, m.Parent = ColorSequence.new(color), NumberSequence.new(clear), w, w, h
	Tween:Create(m, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play()
end
-- 一つが前へ走る。猿は跳ね、虎は地を掃き、蛇はうねる
local function run(i: number, p: Vector3, f: Vector3, far: number, k: number, sec: number)
	local side = f:Cross(Vector3.yAxis)
	local q = face(i, ({ 6.2, 7.4, 6.0 })[i] * k, 2.4, i == 3 and right(f))
	local off = ({ -5.0, 0, 5.0 })[i] * k
	local low = p - Vector3.new(0, 2.6, 0)
	if i == 2 then q.im.Rotation = 24 end
	task.spawn(function()
		local t, n, was = 0, 0, p
		while t < sec + 0.16 and q.h.Parent do
			t += task.wait()
			local u = math.min(1, t / sec)
			local s = off + (i == 3 and math.sin(u * 9) * 1.7 or 0)
			local y = i == 1 and math.abs(math.sin(u * math.pi * 2)) * 3.4 or i == 2 and -0.5 or 0.2
			local now = p + f * (2.4 + (far - 2.4) * u) + side * s + Vector3.new(0, y, 0)
			q.h.Position = now
			q.im.ImageTransparency = t < 0.05 and 1 - t / 0.05 or t > sec and math.min(1, (t - sec) / 0.16) or 0
			local z = 0.7 + 0.3 * math.min(1, t / 0.1) + math.max(0, t - sec) * 2.4
			q.im.Size = UDim2.fromScale(z, z)
			if u * 7 >= n then -- 後ろへ、黒い雲と光を引く
				n += 1
				Fx.motes("soot", now, -f, 0.9 * k)
				if n > 1 then tail(was, now, 1.3 * k, HOT[i], 0.45, 0.28); tail(was, now, 0.4 * k, CORE, 0.1, 0.22) end
				if i == 2 then Fx.dust(low + f * (2.4 + (far - 2.4) * u), 0.5 * k); if n % 2 == 0 then Fx.motes("ember", now, f, 0.7) end end
				was = now
			end
		end
		q.h:Destroy()
	end)
end
-- 空から一筋。k: 強さ
function Sanju.bolt(p: Vector3, k: number)
	local low = Vector3.new(p.X, p.Y, p.Z)
	local top = low + Vector3.new(math.random(-4, 4), 7.5 * M * math.min(1.4, k), math.random(-4, 4))
	zig(top, low, 0.66 * k, 6.5, 0.36)
	for _ = 1, 2 do local a = top:Lerp(low, 0.3 + math.random() * 0.4); zig(a, a + Vector3.new(math.random(-7, 7), -5, math.random(-7, 7)), 0.2 * k, 2, 0.24) end
	Fx.card(low + Vector3.new(0, 1.4, 0), "burst", 10 * k, math.random(0, 360), CORE, 0.22, 1.7, 3.6, true)
	Fx.hoop(low + Vector3.new(0, 0.3, 0), 1, 11 * k, 0.4, 0.8 * k, BOLT)
	local h, l = Fx.spot(low + Vector3.new(0, 4, 0), 0.5), Instance.new("PointLight")
	l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = BOLT, false, 7 * k, 42 * k, h
	Tween:Create(l, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	-- 地に走る、雷の枝
	local o, g, im = Fx.spot(low + Vector3.new(0, 0.12, 0), 0.8), Instance.new("SurfaceGui"), Instance.new("ImageLabel")
	o.Size = Vector3.new(15 * k, 0.05, 15 * k)
	g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee = Enum.NormalId.Top, 0, 2.6, Vector2.new(512, 512), o
	im.BackgroundTransparency, im.Size, im.Rotation, im.Image, im.ImageRectOffset, im.ImageRectSize = 1, UDim2.fromScale(1, 1), math.random(0, 360), "rbxassetid://" .. tostring((Assets.img :: any).fx_nue or 0), CELL[4], Vector2.new(512, 512)
	im.Parent, g.Parent = g, o
	Tween:Create(im, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
	Fx.dust(low, 1.2 * k); Fx.rocks(low, math.floor(4 * k), 0.7 * k)
end
-- 溜め斬り：mask の獣が同時に走る。三つ揃っていれば、at（斬った相手の所）へ雷
function Sanju.go(p: Vector3, f: Vector3, mask: number, at: Vector3, mine: boolean)
	local a = C.arts.sanju
	local far, full = a[2] * M, mask == 7
	Fx.sound("swing_kumoi", p, 1, 0.75); Fx.sound("honoo_fuku", p, 0.35, 0.6)
	Fx.card(p, "splat", 10, math.random(0, 360), KUMO, 0.45, 1.8, 1); Fx.motes("soot", p, f, 2.2)
	for i = 1, 3 do if has(mask, i) then run(i, p, f, far, 1, 0.34); Fx.sound("cut", p, 0.5, 0.7 + i * 0.12) end end
	if not full then return end
	local low = Vector3.new(at.X, p.Y - 2.6, at.Z)
	task.delay(a[4] - 0.10, function() Fx.streak(low + Vector3.new(0, 7.5 * M, 0), low, 0.25, BOLT, 0.12) end) -- 落ちる所へ、先に細い筋
	task.delay(a[4], function()
		Sanju.bolt(low, 1)
		Fx.sound("break", low, 0.7, 0.62); Fx.sound("ji_wareru", low, 0.8, 1.2); Fx.sound("cut_heavy", low, 0.9, 0.85)
		if mine then Fx.hit(1.5); Fx.haptic(true) end
	end)
end
-- 奥義：頭の上に黒い雲が渦を巻き、中で稲光が走る。stop() で晴れる
function Sanju.sky(mid: Vector3): any
	local o: any = { on = true }
	local top = mid + Vector3.new(0, 15, 0)
	local h = Fx.spot(top, 9)
	h.Size = Vector3.new(34, 3, 34)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxassetid://" .. tostring((Assets.img :: any).p_smoke or 0), 34, NumberRange.new(1.4, 2.4), NumberRange.new(0.5, 2)
	e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Color, e.LightInfluence, e.LightEmission = ColorSequence.new(Color3.fromRGB(38, 41, 52)), 0.4, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 14) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Rotation, e.RotSpeed, e.Parent = NumberRange.new(0, 360), NumberRange.new(-14, 14), h
	e:Emit(26)
	local l = Instance.new("PointLight")
	l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = BOLT, false, 0, 60, h
	function o.stop() o.on = false; e.Enabled = false end
	task.spawn(function()
		local t, next_ = 0, 0.15
		while h.Parent and o.on do
			t += math.min(0.05, task.wait())
			l.Brightness *= 0.86
			if t > next_ then
				next_ = t + 0.16 + math.random() * 0.22; l.Brightness = 2.6
				local a = math.random() * TAU
				local d = Vector3.new(math.cos(a), 0, math.sin(a))
				zig(top + d * 11, top - d * 9 + Vector3.new(0, math.random(-2, 2), 0), 0.22, 4, 0.2)
			end
		end
		task.wait(2.4); h:Destroy()
	end)
	return o
end
-- 奥義の止め：三方から三つの獣が相手へ集まり、雷が立て続けに落ちる
function Sanju.boom(low: Vector3, off: () -> boolean)
	local mid = low + Vector3.new(0, 2.8, 0)
	for i = 1, 3 do local a = i * TAU / 3 + 0.5; local d = Vector3.new(math.cos(a), 0, math.sin(a)); run(i, mid - d * 15, d, 15, 1.7, 0.30) end
	Sanju.bolt(low, 2.0)
	for i = 1, 6 do task.delay(0.10 + i * 0.07, function()
		if off() then return end
		local a = i * 2.4
		Sanju.bolt(low + Vector3.new(math.cos(a), 0, math.sin(a)) * (5 + i * 1.3), 0.9)
		Fx.sound("break", low, 0.45, 0.6 + i * 0.05)
	end) end
end
return Sanju
