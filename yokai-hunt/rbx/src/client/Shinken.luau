--!strict
-- 伝説の四振り（神鳴・奈落・涙雨・家路）の、動く光と動く部品。絵は利用者の絵から切り抜いた物（tools/shin_fx.py）
-- Shinken.new：手に持った刀にまとう物（Puppet が毎コマ step を呼ぶ）。静かな時はかすかに、振ると流れ、当たると弾ける
-- slash / hit：太刀の絵と手応え　big：溜め斬りで放つ物　sen：奥義の場
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Forge = require(Shared.Forge)
local Swords = require(Shared.Swords) :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Kamigami = require(script.Parent:WaitForChild("Kamigami")) :: any -- 刀に宿る神
local Shinken = {}
Shinken.__index = Shinken
local num, rgb, TAU = NumberSequenceKeypoint.new, Color3.fromRGB, math.pi * 2
local WHITE = Color3.new(1, 1, 1)
local PETAL = rgb(206, 34, 52)
Shinken.list = { kaminari = true, naraku = true, namidaame = true, ieji = true } :: { [string]: boolean }
local LAMP = { kaminari = rgb(176, 160, 255), naraku = rgb(70, 170, 255), namidaame = rgb(255, 92, 104), ieji = rgb(255, 164, 72) } :: { [string]: Color3 }
local function id(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
local function unit(v: Vector3, o: Vector3): Vector3 return v.Magnitude > 1e-4 and v.Unit or o end
local function jig(k: number): number return (math.random() * 2 - 1) * k end
local function seq(...: number): NumberSequence local a, k = { ... }, {}; for i = 1, #a, 2 do table.insert(k, num(a[i], a[i + 1])) end; return NumberSequence.new(k) end
-- 毎コマ fn(t, dt) を呼ぶ。false を返すか、sec が過ぎたら終わる
local function run(sec: number, fn: (number, number) -> boolean?, done: (() -> ())?)
	task.spawn(function()
		local t = 0
		while t < sec do local dt = math.min(0.05, task.wait()); t += dt; if fn(math.min(t, sec), dt) == false then break end end
		if done then done() end
	end)
end

---------------------------------------------------------------- 粒
-- 花びら：十六枚の絵から一枚ずつ。つぶれたり開いたりして、ひらひら見える
local function petals(host: Instance, size: number, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom, e.FlipbookFramerate = id("fx_hanabira"), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Loop, true, NumberRange.new(0)
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Drag, e.Acceleration = rate, NumberRange.new(0.8, 1.7), NumberRange.new(0.3, 1.6), Vector2.new(180, 180), 1.6, Vector3.new(0, -3.4, 0)
	e.Size = NumberSequence.new({ num(0, 0.3 * size, 0.1 * size), num(0.15, size, 0.35 * size), num(0.8, 0.9 * size, 0.3 * size), num(1, 0) })
	e.Squash, e.Rotation, e.RotSpeed = seq(0, 0, 0.16, 1.1, 0.33, 0, 0.5, 1.2, 0.68, 0, 0.85, 1, 1, 0), NumberRange.new(0, 360), NumberRange.new(-170, 170)
	e.Transparency, e.LightEmission, e.LightInfluence, e.Brightness = seq(0, 0, 0.8, 0, 1, 1), 0.1, 0.35, 1.15
	e.Parent = host
	return e
end
-- 炎：一枚の炎を揺らした十六コマを、一度だけ流す
local function flames(host: Instance, blade: string, size: number, rate: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode = id("fx_hi_" .. blade), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.Drag = rate, NumberRange.new(0.34, 0.62), NumberRange.new(0.1, 0.9), Vector2.new(180, 180), Vector3.new(0, 7, 0), 1
	e.Size = NumberSequence.new({ num(0, 0.6 * size, 0.2 * size), num(0.5, size, 0.35 * size), num(1, 0.5 * size) })
	e.Rotation, e.RotSpeed = blade == "ieji" and NumberRange.new(0, 360) or NumberRange.new(-24, 24), NumberRange.new(-40, 40)
	e.Transparency, e.LightEmission, e.LightInfluence, e.Brightness = seq(0, 0.25, 0.6, 0.15, 1, 1), 0.55, 0, 1.25
	e.Parent = host
	return e
end
-- 細い雨
local function rain(host: Instance, rate: number, u: number): ParticleEmitter
	local e = Fx.embers(host, rgb(206, 222, 236), rate)
	e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration, e.Drag, e.Brightness = NumberRange.new(0.25, 0.5), NumberRange.new(0, 1), Vector2.new(180, 180), Vector3.new(0, -46, 0), 0, 1.2
	e.Size = NumberSequence.new(0.16 * u)
	return e
end
local function puff(p: Vector3, size: Vector3, sec: number): Part local o = Fx.spot(p, sec) :: Part; o.Size = size; return o end

---------------------------------------------------------------- 手に持った刀
local LOOSE = { Taiko = true, Wa = true, Cho = true, HaneU = true, HaneD = true, AbaU = true, AbaD = true, IwaA = true, IwaB = true, IwaC = true, IwaD = true, IwaE = true, IwaF = true, IwaG = true, IwaK = true }
-- 蝶番：部品の根元（m）と、閉じている時の角
local HINGE = { naraku = { HaneU = { 0.020, -0.050, 1.15 }, HaneD = { -0.020, -0.050, -1.15 }, AbaU = { 0.018, 0.010, 0.30 }, AbaD = { -0.018, 0.010, -0.30 } }, namidaame = { HaneU = { 0.020, -0.050, 1.25 }, HaneD = { -0.020, -0.050, -1.25 } } } :: any
local CHO = Vector3.new(-0.050, -0.072, 0) -- 提灯をつるす所
function Shinken.new(blade: string, size: number, rack: Instance?, model: Instance?): any
	local host = Fx.spot(Vector3.zero)
	host.Name, host.CFrame = "Shinken", CFrame.identity
	local bar = Fx.spot(Vector3.zero)
	bar.Size = Vector3.new(0.05, Forge.swords[blade].len * 0.8, 0.03) * size
	local self: any = setmetatable({ id = blade, host = host, bar = bar, m = size, len = Forge.swords[blade].len, t = math.random() * 9, open = 0, wild = 0, shake = 0, parts = {}, bolts = {}, strips = {}, turn = 0 }, Shinken)
	local u = size / M
	for n, b in Swords[blade] or {} do
		local o = LOOSE[n] and rack and rack:FindFirstChild(blade .. "_" .. n)
		if not o then continue end
		local p = (o :: any):Clone() :: BasePart
		p.Parent = model
		self.parts[n] = { p = p, at = Vector3.new(-b[1], b[3], b[2]), size = Vector3.new(b[4], b[6], b[5]) * size, n = n, v = Vector3.zero, r = jig(3) }
	end
	local function strip(w: number, bright: number): any
		local a, b, k = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = host, host
		k.Attachment0, k.Attachment1, k.FaceCamera, k.Segments = a, b, true, 12
		k.Texture, k.TextureMode, k.TextureLength, k.TextureSpeed = id("fx_ma_" .. blade), Enum.TextureMode.Wrap, 2.6 * u, 0
		k.Width0, k.Width1, k.Brightness, k.LightEmission, k.LightInfluence, k.Transparency, k.Enabled, k.Parent = w * size, w * size, bright, 0.6, 0, NumberSequence.new(1), false, host
		return { a = a, b = b, k = k, w = w, left = 0, gap = 0.2 }
	end
	if blade == "kaminari" then for i = 1, 4 do self.bolts[i] = strip(0.14, 2.2) end
	elseif blade ~= "namidaame" then for i = 1, 2 do local s = strip(i == 1 and 0.20 or 0.30, 1.4); s.k.TextureSpeed, s.k.TextureLength = (i == 1 and 2.2 or 3.4) * u, (i == 1 and 2.4 or 3.4) * u; self.strips[i] = s end end
	if blade == "naraku" or blade == "ieji" then self.fire = flames(bar, blade, (blade == "naraku" and 0.95 or 0.8) * u, 0) end
	if blade == "namidaame" then
		self.petal, self.rain = petals(bar, 0.34 * u, 0), rain(bar, 0, u)
		local s = strip(0.05, 1.2); s.k.Texture, s.k.TextureMode, s.k.TextureLength, s.k.Color = id("fx_line"), Enum.TextureMode.Stretch, 1, ColorSequence.new(rgb(255, 120, 126), rgb(214, 30, 48)); self.strips[1] = s -- 刃を伝う、赤い濡れ
	end
	self.spark = Fx.embers(bar, LAMP[blade], 0)
	self.spark.Size, self.spark.Speed = NumberSequence.new(0.13 * u, 0), NumberRange.new(0.6, 2.6)
	-- 切っ先の尾
	local q = Instance.new("Trail")
	self.t0, self.t1, self.tail = Instance.new("Attachment"), Instance.new("Attachment"), q
	self.t0.Parent, self.t1.Parent = host, host
	q.Attachment0, q.Attachment1, q.Lifetime, q.MinLength, q.FaceCamera, q.LightEmission, q.LightInfluence, q.Enabled = self.t0, self.t1, 0.22, 0.05, false, 0.7, 0, false
	if blade == "namidaame" then q.Color = ColorSequence.new(rgb(255, 196, 196), rgb(176, 16, 36)) else q.Texture, q.TextureMode, q.TextureLength = id("fx_ma_" .. blade), Enum.TextureMode.Stretch, 1 end
	q.Transparency, q.Parent = seq(0, 0.35, 0.4, 0.7, 1, 1), host
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = LAMP[blade], 10 * u, 0, false, bar
	self.lamp = g
	return self
end
-- 刃の上の点。k: 0 鍔 → 1 切っ先。四振りとも、先で棟の側へ反る
local function along(self: any, k: number): Vector3
	local y = (0.06 + (self.len - 0.07) * k)
	return Vector3.new(0.115 * math.max(0, k - 0.62) ^ 1.6 * 4.6 * (self.id == "kaminari" and 0.45 or 1), y, 0) * self.m
end
local function bow(self: any, s: any, w: CFrame, k0: number, k1: number) -- 帯を、刃の反りに沿わせる
	local p, q, r = along(self, k0), along(self, k1), along(self, k1 - 0.06)
	local d = unit(q - r, Vector3.yAxis)
	s.a.CFrame = w * CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2)
	s.b.CFrame = w * CFrame.new(q) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X))
	local c = (q - p).Magnitude * 0.34
	s.k.CurveSize0, s.k.CurveSize1 = c, c
end
local function spark(self: any, s: any, w: CFrame, hot: number) -- 稲妻を一筋。刃の上から上へ、荒れるほど外まで跳ねる
	local k0 = math.random() * 0.7
	local k1 = math.min(1, k0 + 0.25 + math.random() * 0.5)
	local m = self.m
	local p, q = w * along(self, k0), w * along(self, k1)
	if hot > 0.3 and math.random() < 0.45 then q += (Vector3.new(jig(1), jig(1), jig(1)) * (0.15 + 0.4 * hot) - (self.move or Vector3.zero) * 0.016) * m end
	local d = unit(q - p, Vector3.yAxis)
	local cf = CFrame.lookAt(p, p + d) * CFrame.Angles(0, math.pi / 2, 0)
	s.a.CFrame, s.b.CFrame = cf * CFrame.Angles(0, jig(0.7), jig(0.7)), CFrame.new(q) * cf.Rotation * CFrame.Angles(0, jig(0.7), jig(0.7))
	local c = (q - p).Magnitude * 0.4
	s.k.CurveSize0, s.k.CurveSize1, s.k.TextureLength = c, c, (q - p).Magnitude * (0.7 + math.random())
	s.k:SetTextureOffset(math.random())
	local z = (0.09 + 0.10 * math.random()) * (1 + 0.9 * hot) * m
	s.k.Width0, s.k.Width1 = z, z
	s.left, s.full = 0.05 + math.random() * 0.06, 0.1
	s.k.Enabled = true
end
-- w: 刀（鍔の所）, saya: 鞘, root: 足元, hit: 刃が止まっている（手応えの間）
function Shinken.step(self: any, dt: number, w: CFrame, saya: CFrame?, root: CFrame?, hit: boolean?)
	local m, b = self.m, self.id
	local u = m / M
	self.t += dt
	local t = self.t
	local bare = true
	if saya then
		local p = saya:PointToObjectSpace(w * Vector3.new(0, self.len * 0.6 * m, 0))
		bare = math.abs(p.X) > 0.07 * m or math.abs(p.Z) > 0.07 * m or p.Y < 0.04 * m
	end
	local was = self.open
	self.open += ((bare and 1 or 0) - self.open) * math.min(1, dt * (bare and 7 or 12))
	if dt <= 0 or not self.ready then self.open = bare and 1 or 0; self.ready = true end
	if bare and was < 0.2 and self.open >= 0.2 and not self.woke then -- 抜いた瞬間に、目を覚ます
		self.woke = true
		if self.petal then self.petal:Emit(14) end
		if self.fire then self.fire:Emit(8) end
		if b == "kaminari" then self.surge = 0.35 end
		Fx.sound(b == "kaminari" and "crack" or b == "naraku" and "ji_naru" or b == "namidaame" and "hana_saku" or "hi_tomoru", self.bar, 0.4, b == "kaminari" and 1.7 or 1.1)
	elseif not bare and self.open < 0.1 then self.woke = false end
	local tip = w * along(self, 1)
	local v = self.tip and dt > 0 and (tip - self.tip) / dt or Vector3.zero
	self.tip = tip
	local quick = v.Magnitude / m
	if quick > 90 then v, quick = Vector3.zero, 0 end
	self.move = v / m
	local want = bare and math.clamp((quick - 2.5) / 9, 0, 1) or 0
	self.wild += (want - self.wild) * math.min(1, dt * (want > self.wild and 26 or 5))
	local wild, open = self.wild, self.open
	if hit and not self.hitting then self.shake = 1; self.surge = 0.22; if self.petal then self.petal:Emit(6) end; if self.fire then self.fire:Emit(5) end end
	self.hitting = hit
	self.shake = math.max(0, self.shake - dt * 3.2)
	self.surge = math.max(0, (self.surge or 0) - dt)
	local cam = workspace.CurrentCamera
	local far = cam and (cam.CFrame.Position - w.Position).Magnitude or 0
	local on = far < 140
	local sh = self.shake * self.shake

	-- 動く部品
	self.turn += dt * ((b == "kaminari" and 0.55 or 1.3) + wild * (b == "kaminari" and 9 or 24) + sh * 6)
	for n, q in self.parts do
		local k = math.max(0.02, open)
		q.p.Size = q.size * k
		if open < 0.03 then q.p.CFrame = CFrame.new(0, -900, 0); q.x = nil continue end
		if n == "Taiko" or n == "Wa" then -- 太鼓の輪・車輪：刃のまわりを巡る。当たると震える
			q.p.CFrame = w * CFrame.new(q.at * m + Vector3.new(jig(1), jig(1), jig(1)) * 0.012 * m * sh) * CFrame.Angles(jig(0.07) * sh, self.turn, jig(0.07) * sh)
		elseif n == "Cho" then -- 提灯：ぶら下がり、遅れて揺れる
			local piv = w * (CHO * m)
			local L = (q.at - CHO).Magnitude * m
			if not q.x or (q.x - piv).Magnitude > 4 * L then q.x = piv - Vector3.new(0, L, 0); q.v = Vector3.zero end
			local h = math.min(dt, 0.05)
			if h > 0 then
				q.v = (q.v + (Vector3.new(0, -9.8 * m * 0.9, 0) + Vector3.new(math.sin(t * 1.3), 0, math.cos(t * 1.7)) * 0.5 * m) * h) * math.exp(-2.4 * h)
				local x = q.x + q.v * h
				local y = piv + unit(x - piv, -Vector3.yAxis) * L
				q.v = (y - q.x) / h
				if q.v.Magnitude > 9 * m then q.v = q.v.Unit * 9 * m end
				q.x = y
			end
			local up = -unit(q.x - piv, -Vector3.yAxis)
			local z = w.ZVector - up * w.ZVector:Dot(up)
			z = unit(z, unit(up:Cross(Vector3.xAxis), Vector3.zAxis))
			local cf = CFrame.fromMatrix(piv, up:Cross(z), up, z)
			local lean = math.atan2((q.at - CHO).X, -(q.at - CHO).Y)
			q.p.CFrame = cf * CFrame.Angles(0, 0, -lean) * CFrame.new((q.at - CHO) * m * k)
		elseif n == "IwaK" then q.p.CFrame = w * CFrame.new(q.at * m + Vector3.new(0, 0, math.sin(t * 1.1) * 0.004 * m)) * CFrame.Angles(0, 0, math.sin(t * 0.6) * 0.03 + jig(0.05) * sh)
		elseif string.sub(n, 1, 3) == "Iwa" then -- 岩の刃：地の底の力で浮き、振りに遅れて追う。当たると散って、また寄る
			local home = w * ((q.at + Vector3.new(q.at.X * (0.16 + 0.10 * math.sin(t * 1.3 + q.r)), math.sin(t * 1.7 + q.r) * 0.006, math.cos(t * 1.1 + q.r) * 0.007)) * m)
			if not q.x or (q.x - home).Magnitude > 2 * m then q.x, q.v = home, Vector3.zero end
			if hit and self.shake > 0.98 then q.v += (w:VectorToWorldSpace(Vector3.new(q.at.X > 0 and 1 or -1, jig(0.6), jig(1))) * 3.2) * m end
			for _ = 1, 3 do
				local h = math.min(dt, 0.05) / 3
				q.v += ((home - q.x) * 950 - q.v * 42) * h
				q.x += q.v * h
			end
			local off = q.x - home
			if off.Magnitude > 0.13 * m then q.x = home + off.Unit * 0.13 * m; off = q.x - home end
			local l = w:VectorToObjectSpace(off) / m
			q.p.CFrame = CFrame.new(q.x) * w.Rotation * CFrame.Angles(l.Z * 3.4, 0, -l.X * 3.4 + math.sin(t * 0.9 + q.r) * 0.05)
		else -- 翼・肋：抜くと開き、振ると風にあおられる
			local h = HINGE[b] and HINGE[b][n]
			if not h then continue end
			local rib = string.sub(n, 1, 3) == "Aba"
			local way = h[3] > 0 and 1 or -1
			local o = open < 0.999 and 1 - (1 - open) ^ 2 * math.cos(open * 7) or 1 -- 開ききる所で、少し行き過ぎる
			local a = h[3] * (1 - o) + way * (rib and 0.05 or 0.10) * math.sin(t * 1.5 + (rib and 1 or 0)) + way * wild * (rib and 0.16 or 0.34) + math.sin(t * 34) * 0.05 * wild + jig(0.08) * sh
			local c = Vector3.new(h[1], h[2], 0)
			q.p.CFrame = w * CFrame.new(c * m) * CFrame.Angles(0, 0, a) * CFrame.new((q.at - c) * m * k)
		end
	end

	-- 光
	self.bar.CFrame = w * CFrame.new(along(self, 0.5))
	local live = bare and on
	local f = 0.86 + 0.14 * math.sin(t * 21) * math.sin(t * 8.3)
	for i, s in self.bolts do
		s.left -= dt; s.gap -= dt
		if s.left <= 0 then s.k.Enabled = false else s.k.Transparency = NumberSequence.new({ num(0, 1), num(0.12, 1 - math.clamp(s.left / s.full * 1.6, 0, 1)), num(0.85, 1 - math.clamp(s.left / s.full * 1.6, 0, 1)), num(1, 1) }) end
		local hot = math.max(wild, self.surge > 0 and 1 or 0)
		if live and s.left <= 0 and s.gap <= 0 and (hot > 0.15 or i <= 2) then
			spark(self, s, w, hot)
			s.gap = hot > 0.15 and math.random() * 0.05 or 0.35 + math.random() * 1.1
		end
	end
	for i, s in self.strips do
		local a = b == "namidaame" and (0.45 + 0.5 * wild) or (i == 1 and 0.62 + 0.38 * wild or 0.9 * wild + 0.5 * (self.surge > 0 and 1 or 0))
		a = math.min(1, a) * open * f
		s.k.Enabled = on and a > 0.03
		if not s.k.Enabled then continue end
		bow(self, s, w, 0.02, 1)
		local z = s.w * (1 + 0.7 * wild) * m
		s.k.Width0, s.k.Width1 = z * 0.9, z * 0.7
		s.k.Transparency = NumberSequence.new({ num(0, 1), num(0.1, 1 - a), num(0.8, 1 - a), num(1, 1) })
	end
	if self.fire then self.fire.Rate = live and 5 + 46 * wild or 0 end
	if self.petal then self.petal.Rate, self.rain.Rate = live and 1.4 + 44 * wild or 0, live and 5 + 26 * wild or 0 end
	self.spark.Rate = live and far < 90 and (b == "namidaame" and 0 or 3 + 30 * wild) or 0
	self.t0.Position, self.t1.Position = tip, w * along(self, 0.84)
	self.tail.Enabled = live and quick > 6
	self.lamp.Brightness = open * (b == "kaminari" and 0.25 + (self.bolts[1].left > 0 and 1.3 or 0) + 1.0 * wild or f * (0.55 + 1.1 * wild))
end
function Shinken.hide(self: any, on: boolean)
	local to = not on and workspace or nil
	self.host.Parent, self.bar.Parent = to, to
end
function Shinken.destroy(self: any) self.host:Destroy(); self.bar:Destroy(); for _, q in self.parts do q.p:Destroy() end end

---------------------------------------------------------------- 絵
local CELL = Vector2.new(512, 512)
local AT = { hashira = Vector2.new(0, 0), atari = Vector2.new(512, 0), chi = Vector2.new(0, 512) }
local function pic(blade: string, what: string, size: number, lamp: number?): any return Fx.pic("fx_bu_" .. blade, (AT :: any)[what], CELL, Vector2.new(size, size), 1.9, lamp, LAMP[blade]) end
-- 地に貼る絵
local function mat(name: string, at: Vector2, cell: Vector2, p: Vector3, size: number): any
	local o = Fx.spot(p + Vector3.new(0, 0.08, 0)) :: Part
	local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
	g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee = Enum.NormalId.Top, 0, 1.7, Vector2.new(512, 512), o
	i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageTransparency = 1, UDim2.fromScale(1, 1), id(name), at, cell, 1
	i.Parent, g.Parent = g, o
	local s: any = { o = o, i = i }
	function s.set(k: number, a: number, turn: number) o.Size = Vector3.new(math.max(0.1, size * k), 0.05, math.max(0.1, size * k)); o.CFrame = CFrame.new(o.Position) * CFrame.Angles(0, turn, 0); i.ImageTransparency = 1 - math.clamp(a, 0, 1) end
	function s.drop() o:Destroy() end
	return s
end
-- 地に残る跡。広がって、しばらく燃えて消える
local function mark(blade: string, p: Vector3, size: number, sec: number)
	if blade == "namidaame" then return end
	local s, r = mat("fx_bu_" .. blade, AT.chi, CELL, p, size), math.random() * TAU
	run(sec, function(t) s.set(0.35 + 0.65 * out(t / 0.14), ease(t / 0.04) * (1 - ease((t - sec * 0.45) / (sec * 0.55))) * (blade == "kaminari" and (math.random() < 0.25 and 0.45 or 1) or 0.9 + 0.1 * math.sin(t * 30)), r + (blade == "ieji" and t * 4 or 0)) return end, s.drop)
end
-- 利用者の斬撃の絵を、刃の走る順に描き出す。左下 → 上を渡り → 右下へ。back: 右から左
local PIECE = { { 0, 0, 1024, 358 }, { 0, 356, 339, 220 }, { 337, 356, 687, 220 } }
function Shinken.paint(cf: CFrame, blade: string, tilt: number, r: number, sec: number, back: boolean?, bright: number?)
	local o = Fx.spot(cf.Position + cf.LookVector * 0.9, sec * 2 + 0.6)
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.Brightness, g.ClipsDescendants, g.Parent = UDim2.fromScale(r * 2.4, r * 2.4), 0, bright or 2, false, o
	local hold = Instance.new("Frame")
	hold.BackgroundTransparency, hold.AnchorPoint, hold.Position, hold.Parent = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), g
	local L = {}
	for n, q in PIECE do
		local i, k = Instance.new("ImageLabel"), Instance.new("UIGradient")
		i.BackgroundTransparency, i.Image = 1, id("fx_ken_" .. blade)
		i.ImageRectOffset, i.ImageRectSize = Vector2.new(back and q[1] + q[3] or q[1], q[2]), Vector2.new(back and -q[3] or q[3], q[4])
		local x = back and 1024 - q[1] - q[3] or q[1]
		i.Position, i.Size = UDim2.fromScale(x / 1024, 0.21875 + q[2] / 1024), UDim2.fromScale(q[3] / 1024, q[4] / 1024)
		k.Transparency, k.Parent, i.Parent = NumberSequence.new(1), i, hold
		L[n] = { i = i, k = k }
	end
	local function wipe(n: number, a: number, b: number, head: number, tail: number, rev: boolean) -- a〜b: 太刀の道のりの、どこからどこまでか
		local k = {}
		for j = 0, 8 do
			local u = j / 8
			local s = rev and 1 - u or u
			s = a + (b - a) * s
			local v = math.clamp((head - s) / 0.10, 0, 1) * (1 - math.clamp((tail - s) / 0.55, 0, 1))
			k[j + 1] = num(u, 1 - v)
		end
		L[n].k.Transparency = NumberSequence.new(k)
	end
	local way = back and -1 or 1
	run(sec * 1.6, function(t)
		local head = out(t / (sec * 0.5)) * 1.5
		local tail = math.max(0, (t - sec * 0.28) / (sec * 1.32)) * 1.55
		local lit = blade ~= "kaminari" and 0 or t > sec * 0.3 and (math.random() < 0.3 and 0.6 or 0) or 0 -- 雷は、消えぎわにまたたく
		for _, q in L do q.i.ImageTransparency = lit end
		wipe(1, 0.05, 0.78, head, tail, back == true); wipe(2, 0, 0.30, head, tail, back == true); wipe(3, 0.74, 1, head, tail, not back)
		local k = 0.93 + 0.13 * out(t / sec)
		hold.Size, hold.Rotation = UDim2.fromScale(k, k), -tilt + way * (-5 + 9 * out(t / sec))
		return
	end, function() o:Destroy() end)
end
Fx.paint = Shinken.paint
-- 太刀の道に、残り火・花びらを置いていく。cf: 体, tilt: 傾き
local function wake(blade: string, cf: CFrame, tilt: number, r: number, back: boolean?, k: number)
	local a0 = math.rad(tilt)
	for i = 0, 5 do task.delay(i * 0.018, function()
		local a = math.rad(20 + i * 28)
		local x, y = -math.cos(a) * (back and -1 or 1), math.sin(a) * 0.5
		local p = cf * Vector3.new((x * math.cos(a0) - y * math.sin(a0)) * r, (x * math.sin(a0) + y * math.cos(a0)) * r * 0.8 + 0.3, -2.2 - math.sin(a) * r * 0.35)
		local o = puff(p, Vector3.one * 0.9, 2)
		if blade == "namidaame" then petals(o, 0.42, 0):Emit(math.ceil(3 * k)); if i % 2 == 0 then rain(o, 0, 1):Emit(3) end
		elseif blade == "kaminari" then if i % 2 == 0 then Fx.streak(p, p + Vector3.new(jig(2.4), jig(2.4), jig(2.4)), 0.24, LAMP.kaminari, 0.12) end
		else flames(o, blade, 1.15 * k, 0):Emit(2) end
	end) end
end
-- 太刀を一つ放った（Swing.stroke の代わり）。arc: Styles の弧, k: 大きさの倍, sec: 残る秒
function Shinken.slash(r: BasePart, blade: string, arc: any, k: number, sec: number, last: boolean)
	local cf = r.CFrame * CFrame.new(0, 0.5, 0.4)
	local z = math.min(8, arc[2] * k) -- 大きすぎると、敵が見えない
	Shinken.paint(cf, blade, arc[1], z, math.min(0.34, sec), arc[4])
	wake(blade, r.CFrame, arc[1], z * 0.8, arc[4], last and 1.4 or 1)
	if not last then return end
	local look = r.CFrame.LookVector
	local low = r.Position - Vector3.new(0, 2.6, 0) + look * 5
	mark(blade, low, blade == "ieji" and 8 or 12, 1.1)
	if blade == "kaminari" then Shinken.bolt(low, 15, true)
	elseif blade == "naraku" then Fx.rocks(low, 6, 0.8); Shinken.pillar("naraku", low, 7, 0.7)
	elseif blade == "ieji" then Shinken.pillar("ieji", low, 7, 0.6)
	else petals(puff(low + Vector3.new(0, 2.5, 0), Vector3.new(5, 3, 5), 3), 0.5, 0):Emit(18) end
end
-- 落雷。p: 落ちる所, h: 高さ
function Shinken.bolt(p: Vector3, h: number, loud: boolean?)
	local s = pic("kaminari", "hashira", h, h * 1.6)
	if math.random() < 0.5 then s.i.ImageRectOffset, s.i.ImageRectSize = Vector2.new(512, 0), Vector2.new(-512, 512) end
	run(0.44, function(t) s.set(p + Vector3.new(0, h * 0.48, 0), t < 0.05 and 1 or t < 0.09 and 0.2 or t < 0.22 and 1 or 1 - ease((t - 0.22) / 0.22), 0, 1.02); return end, s.drop)
	local b = pic("kaminari", "atari", h * 0.55)
	local r = math.random(0, 360)
	run(0.24, function(t) b.set(p + Vector3.new(0, 0.9, 0), 1 - ease(t / 0.24), r, 0.5 + 0.6 * out(t / 0.1)); return end, b.drop)
	mark("kaminari", p, h * 0.6, 0.6)
	Fx.sparks(p + Vector3.new(0, 0.5, 0), 0.7)
	Fx.sound("crack", p, loud and 0.9 or 0.5, 1.2 + math.random() * 0.3); if loud then Fx.sound("slam", p, 0.5, 1.3) end
end
-- 火の柱（奈落）・寄せる波（家路）
function Shinken.pillar(blade: string, p: Vector3, h: number, sec: number)
	local s = blade == "naraku" and Fx.pic("fx_hi_naraku", Vector2.zero, Vector2.new(256, 256), Vector2.new(h, h), 1.9, h * 1.8, LAMP.naraku) or pic(blade, "hashira", h, h * 1.8)
	run(sec, function(t)
		local u = t / sec
		if blade == "naraku" then s.frame(2 + math.min(13, u * 14)) end
		s.set(p + Vector3.new(0, h * 0.5 * (0.35 + 0.65 * out(u * 4)) - 0.2, 0), ease(u * 12) * (1 - ease((u - 0.72) / 0.28)), blade == "ieji" and math.sin(u * 3) * 5 or 0, 0.55 + 0.5 * out(u * 4))
		return
	end, s.drop)
	flames(puff(p + Vector3.new(0, 0.6, 0), Vector3.new(h * 0.4, 0.6, h * 0.4), 2), blade, h * 0.26, 0):Emit(5)
end
-- 当たり
function Shinken.hit(blade: string, p: Vector3, side: Vector3, big: boolean)
	local z = big and 8.5 or 5
	if blade == "namidaame" then
		petals(puff(p, Vector3.one * 0.8, 3), big and 0.5 or 0.4, 0):Emit(big and 22 or 10)
		local e = petals(puff(p, Vector3.one * 0.5, 2), 0.34, 0)
		e.Speed, e.SpreadAngle, e.Drag, e.Lifetime, e.Acceleration = NumberRange.new(14, 30), Vector2.new(180, 180), 5, NumberRange.new(0.4, 0.9), side * 20
		e:Emit(big and 16 or 8); rain(puff(p, Vector3.one, 1), 0, 1.3):Emit(8)
		return
	end
	local s, r = pic(blade, "atari", z, z * 2), math.random(0, 360)
	run(big and 0.30 or 0.20, function(t) local u = t / (big and 0.30 or 0.20); s.set(p, 1 - ease((u - 0.25) / 0.75), r, 0.45 + 0.65 * out(u * 2.2)); return end, s.drop)
	if blade == "kaminari" then for _ = 1, big and 5 or 3 do local d = Vector3.new(jig(1), jig(1), jig(1)) * (big and 5 or 3); Fx.streak(p, p + d, 0.26, LAMP.kaminari, 0.14) end
	else flames(puff(p, Vector3.one * 1.4, 2), blade, big and 2.2 or 1.5, 0):Emit(big and 8 or 4); if blade == "naraku" and big then Fx.rocks(p - Vector3.new(0, 1.6, 0), 4, 0.5) end end
end

---------------------------------------------------------------- 溜め斬りで放つ物。p: 体の中心, f: 向き, n: こもった数（八で満ちる）
-- 転がる炎の輪
function Shinken.wheel(a: Vector3, b: Vector3, size: number, sec: number, done: (() -> ())?)
	local s = pic("ieji", "chi", size, size * 2)
	local fire = flames(puff(a, Vector3.one * size * 0.25, sec + 2), "ieji", size * 0.3, 60)
	local len, last = (b - a).Magnitude, 0
	local way = workspace.CurrentCamera.CFrame.RightVector:Dot(b - a) >= 0 and 1 or -1
	run(sec, function(t)
		local u = t / sec
		local p = a:Lerp(b, u) + Vector3.new(0, size * 0.42, 0);
		(fire.Parent :: BasePart).Position = p - Vector3.new(0, size * 0.25, 0)
		s.set(p, ease(u * 9), way * u * len / (size * 0.42) * 57.3 * 1.15, 0.6 + 0.4 * out(u * 5))
		if u * len - last > 2.6 then last = u * len; flames(puff(a:Lerp(b, u) + Vector3.new(0, 0.5, 0), Vector3.new(0.8, 0.2, 0.8), 1.6), "ieji", 1.5, 0):Emit(3) end
		return
	end, function() fire.Enabled = false; s.drop(); if done then done() end end)
end
local BIG: { [string]: (Vector3, Vector3, Vector3, number, number) -> () } = {
	kaminari = function(_, g, f, n, k) -- 前へ、八つの雷が順に落ちる
		local side = f:Cross(Vector3.yAxis)
		for i = 1, n do task.delay(i * 0.05, function() Shinken.bolt(g + f * (4 + i * 1.9) + side * (i % 2 * 2 - 1) * (1 + i * 0.95), (19 + i * 1.3) * k, i % 2 == 0) end) end
		Fx.sound("slam", g, 0.8, 0.9)
	end,
	naraku = function(p, g, f, n, k) -- 地が裂け、青い火の柱が前へ走る
		Fx.fissure(g, f, (8 + n * 1.6) * k, 90); Fx.sound("ji_wareru", p, 1, 0.9)
		local side = f:Cross(Vector3.yAxis)
		for i = 1, n do task.delay(i * 0.05, function()
			local q = g + f * (3 + i * 1.9) + side * (i % 2 * 2 - 1) * (0.8 + i * 0.85)
			Shinken.pillar("naraku", q, (9 + i * 1.2) * k, 0.9); mark("naraku", q, 9 * k, 1.5); Fx.rocks(q, 4, 0.8); Fx.dust(q, 0.7); Fx.sound("honoo_fuku", q, 0.5, 0.9 + i * 0.04)
		end) end
	end,
	namidaame = function(p, g, f, n, k) -- 花びらの渦が巻き、一息に開く
		local c = g + f * 7
		local o = puff(c, Vector3.new(1, 1, 1), 4)
		local e = petals(o, 0.55, 0)
		e.Speed, e.Lifetime = NumberRange.new(2, 11), NumberRange.new(0.7, 1.5)
		run(0.34, function(t)
			local u = t / 0.34
			for j = 0, 2 do local a = u * 11 + j * TAU / 3; local r = (1 + 7 * u) * k; o.Position = c + Vector3.new(math.cos(a) * r, 0.5 + u * 7 * k, math.sin(a) * r); e:Emit(math.ceil(n * 0.4)) end
			return
		end)
		for i = 0, 2 do task.delay(0.06 + i * 0.055, function() Shinken.paint(CFrame.lookAt(c + Vector3.new(0, 2.6, 0), c + Vector3.new(0, 2.6, 0) + f), "namidaame", i * 58 - 50, (6.5 + n * 0.35) * k, 0.34, i == 1) end) end
		task.delay(0.24, function() Shinken.hit("namidaame", c + Vector3.new(0, 2.4, 0), Vector3.yAxis, true) end)
		Fx.sound("hana_chiru", p, 0.8, 0.8); Fx.sound("splash", p, 0.4, 1.3)
	end,
	ieji = function(p, g, f, n, k) -- 炎の車輪が駆け抜け、着いた先で波が立つ
		Fx.sound("wa_hashiru", p, 1, 1)
		local b = g + f * (12 + n * 1.5)
		Shinken.wheel(g + f * 2.5, b, (6.5 + n * 0.5) * k, 0.42, function() Shinken.pillar("ieji", b, (12 + n * 1.1) * k, 0.9); mark("ieji", b, 12 * k, 0.9); Fx.sound("wa_ataru", b, 0.9, 1) end)
		for i = -1, 1, 2 do if n >= 8 then local s = f:Cross(Vector3.yAxis) * i; task.delay(0.07, function() Shinken.wheel(g + f * 2 + s * 2.4, b + s * 7, 5 * k, 0.36) end) end end
	end,
}
function Shinken.big(blade: string, p: Vector3, f: Vector3, n: number, mine: boolean)
	n = math.clamp(n, 1, 8)
	local fn = BIG[blade]
	if not fn then return end
	task.delay(0.16, function() -- 太刀の絵が薄れる所へ、かぶせる
		fn(p, p - Vector3.new(0, 2.6, 0), f, n, 0.76 + n * 0.03)
		if mine then Fx.hit(0.6 + n * 0.1) end
	end)
end

---------------------------------------------------------------- 溜めている間（Fx.charge の代わり。伝説の刀でなければ、ふつうの溜め）
function Shinken.tame(blade: string): any
	local o = Fx.charge()
	if not Shinken.list[blade] then return o end
	local set, stop, col = o.set, o.stop, LAMP[blade]
	local low = puff(Vector3.zero, Vector3.new(5, 0.4, 5), 30)
	local g = blade ~= "namidaame" and mat("fx_bu_" .. blade, AT.chi, CELL, Vector3.zero, 11) or nil
	local fire = (blade == "naraku" or blade == "ieji") and flames(low, blade, 1.1, 0) or nil
	local petal = blade == "namidaame" and petals(low, 0.42, 0) or nil
	if petal then petal.Acceleration, petal.Drag, petal.Lifetime = Vector3.new(0, 5, 0), 0.4, NumberRange.new(0.7, 1.2) end
	local was, at, next_ = os.clock(), 0, 0
	o.f.Enabled = false
	function o.set(pos: Vector3, tip: Vector3, v: number, lv: number)
		set(pos, tip, v, lv)
		local now = os.clock()
		local dt = math.min(0.05, now - was); was = now
		at += dt * (1.2 + 5 * v) * (blade == "ieji" and 1 or 0.25)
		o.e.Color, o.l.Color = ColorSequence.new(col:Lerp(WHITE, 0.25 + 0.12 * lv)), col
		local y = pos - Vector3.new(0, 2.55, 0)
		low.Position = y + Vector3.new(0, 0.3, 0)
		if g then g.o.Position = y + Vector3.new(0, 0.08, 0); g.set(0.35 + 0.35 * v + 0.12 * lv, math.min(1, v * 4) * (0.45 + 0.18 * lv) * (blade == "kaminari" and 0.6 + 0.4 * math.random() or 1), at) end
		if fire then low.Size = Vector3.new(2 + 4 * v, 0.4, 2 + 4 * v); fire.Rate = 8 + 20 * v + 12 * lv end
		if petal then -- 花びらが、足元から巻き上がる
			local a = at * 9; local r = 3.4 - 1.2 * v
			low.Size, low.Position = Vector3.one * 0.6, y + Vector3.new(math.cos(a) * r, 0.5 + (a * 0.35 % 1) * 3.4, math.sin(a) * r); petal.Rate = 18 + 34 * v + 12 * lv
		end
		next_ -= dt
		if blade == "kaminari" and next_ <= 0 then -- 地から刀へ、雷が集まる
			next_ = 0.16 - 0.10 * v
			local a, r = math.random() * TAU, 2.5 + math.random() * 3
			local p = y + Vector3.new(math.cos(a) * r, 0.1, math.sin(a) * r)
			local m = p:Lerp(tip, 0.5) + Vector3.new(jig(0.9), jig(0.9), jig(0.9))
			Fx.streak(p, m, 0.08, col, 0.12); Fx.streak(m, tip, 0.14, col, 0.14)
		elseif blade == "naraku" and next_ <= 0 and lv > 0 then next_ = 0.5; Fx.rocks(y, 2, 0.35) end
	end
	function o.stop()
		if not o.alive then return end
		stop()
		if g then g.drop() end
		if fire then fire.Enabled = false end
		if petal then petal.Enabled = false end
		game:GetService("Debris"):AddItem(low, 1.5)
	end
	return o
end

---------------------------------------------------------------- 奥義の場。mid: 相手の胸。{ stop, hand(n), rise(足元, 向き, 当たるまで), boom() }
local function back(mid: Vector3, far: number): Vector3 -- 相手の向こう側（カメラから見て）
	local c = workspace.CurrentCamera.CFrame
	local d = (mid - c.Position) * Vector3.new(1, 0, 1)
	return mid + unit(d, c.LookVector) * far
end
local function burst(name: string, size: Vector2, cell: Vector2): any return Fx.pic(name, Vector2.zero, cell, size, 1.9, 40) end
local SEN: { [string]: (any, Vector3, Vector3) -> any } = {
	kaminari = function(o, mid, low) -- 雷雲と、八つの太鼓の輪。一打ごとに雷が落ち、八打目に一本になる
		local s = Fx.pic("fx_og_kaminari", Vector2.zero, Vector2.new(0, 0), Vector2.new(33, 33), 1.5, 44, LAMP.kaminari)
		local lit, turn, hot = 0, 0, 0
		run(12, function(t, dt)
			if not o.alive then return false end
			turn += dt * (10 + 70 * hot); hot = math.max(0, hot - dt * 2.6)
			local a = ease(t / 0.35) * (o.out and 1 - ease((t - o.out) / 0.7) or 1)
			if a <= 0 then return false end
			o.time = t
			s.set(back(mid, 13) + Vector3.new(0, 6.5, 0), a * (0.72 + 0.28 * hot), turn, (0.86 + 0.14 * out(t / 0.5)) * (1 + 0.04 * hot) * (o.close or 1))
			return
		end, s.drop)
		function o.hand(n: number)
			lit, hot = n, 1
			local a = n * 2.4
			Shinken.bolt(low + Vector3.new(math.cos(a), 0, math.sin(a)) * (3 + n % 3 * 1.6), 24, true)
			local c = workspace.CurrentCamera.CFrame
			local b = math.rad(n * 45 + turn)
			local p = s.at + (c.RightVector * math.sin(b) + c.UpVector * math.cos(b)) * 10.8 -- 鳴った太鼓
			Fx.card(p, "ring", 7, 0, LAMP.kaminari, 0.35, 2.2, 3); Fx.card(p, "burst", 8, math.random(0, 360), WHITE, 0.16, 1.4, 4)
			Fx.sound("taiko", mid, 1, 0.9 + n * 0.02)
		end
		function o.rise(_: Vector3, _: number, left: number) -- 雲が締まり、音が遠のく
			run(left, function(t) if not o.alive then return false end; o.close = 1 - 0.22 * ease(t / left); hot = math.max(hot, t / left); return end)
		end
		function o.boom()
			o.close, hot, o.out = 1.12, 1.6, (o.time or 0) + 0.5
			for i = 0, 4 do task.delay(i * 0.035, function() if o.alive then Shinken.bolt(low + Vector3.new(jig(1.4), 0, jig(1.4)), 52 - i * 3, i == 0) end end) end
			for i = 1, 8 do task.delay(0.05 + i * 0.03, function() local a = i / 8 * TAU; if o.alive then Shinken.bolt(low + Vector3.new(math.cos(a), 0, math.sin(a)) * 11, 20) end end) end
			mark("kaminari", low, 40, 1.8)
		end
	end,
	naraku = function(o, mid, low) -- 足元が割れて火が漏れ、地の底から肋骨の檻がせり上がる
		local g = mat("fx_bu_naraku", AT.chi, CELL, low, 30)
		local r = math.random() * TAU
		run(12, function(t) if not o.alive then return false end; o.time = t; local a = o.out and 1 - ease((t - o.out) / 1.2) or 1; if a <= 0 then return false end; g.set(0.3 + 0.7 * out(t / 0.9), ease(t / 0.2) * a * (0.88 + 0.12 * math.sin(t * 17)), r); return end, g.drop)
		function o.hand(n: number)
			local a = n * 2.4
			local q = low + Vector3.new(math.cos(a), 0, math.sin(a)) * (4 + n % 2 * 2.5)
			Shinken.pillar("naraku", q, 9 + n % 3 * 2, 0.9); Fx.rocks(q, 5, 0.9); Fx.fissure(low, Vector3.new(math.cos(a), 0, math.sin(a)), 14, 70); Fx.sound("ji_naru", mid, 0.8, 0.8 + n * 0.03)
		end
		local H = 15 -- 後ろに立つ底守の胸から上が、檻の上に見える高さ
		local s = Fx.pic("fx_og_naraku", Vector2.zero, Vector2.new(0, 0), Vector2.new(H * 0.75, H), 1.6, 40, LAMP.naraku)
		function o.rise(_: Vector3, _: number, left: number)
			Fx.sound("hone_haeru", nil, 1, 0.7); Fx.dust(low, 2.4)
			local up = math.min(0.5, left * 0.6)
			run(9, function(t, _)
				if not o.alive then return false end
				local u = out(t / up)
				local x = o.broke and o.broke() or 0
				s.set(low + Vector3.new(0, H * (u - 0.52), 0) + Vector3.new(jig(1), jig(1), jig(1)) * (t < up and 0.25 or x > 0 and 0.5 or 0), ease(t / 0.08) * (1 - ease(x / 0.28)), 0, 1 + 0.35 * out(x / 0.3))
				return x < 0.3
			end, s.drop)
		end
		function o.boom()
			local at = os.clock()
			o.broke = function() return os.clock() - at end
			o.out = (o.time or 0) + 0.5
			for i = 0, 9 do task.delay(i * 0.02, function() if o.alive then local a = i / 10 * TAU; Shinken.pillar("naraku", low + Vector3.new(math.cos(a), 0, math.sin(a)) * (6 + i % 2 * 4), 13, 1.0) end end) end
			local b = pic("naraku", "atari", 34, 50)
			run(0.5, function(t) b.set(mid, 1 - ease((t - 0.14) / 0.36), 20, 0.4 + 0.75 * out(t / 0.16)); return end, b.drop)
			Fx.rocks(low, 16, 1.6); Fx.dust(low, 3); Fx.sound("hone_kamu", nil, 1, 0.8)
		end
	end,
	namidaame = function(o, mid, low) -- 雨と花びらが宙で止まり、音が消える。納刀の音で、時が動く
		local L = {}
		for i = 1, 34 do
			local a, e, d = math.random() * TAU, jig(1), 4 + math.random() * 11
			local p = mid + Vector3.new(math.cos(a) * d, e * 6 + 1.5, math.sin(a) * d)
			if p.Y < low.Y + 0.6 then p = Vector3.new(p.X, low.Y + 0.6 + math.random() * 3, p.Z) end
			local z = 0.55 + math.random() * 0.7
			local c = math.random(0, 15)
			local s = Fx.pic("fx_hanabira", Vector2.new(c % 4 * 256, c // 4 * 256), Vector2.new(256, 256), Vector2.new(z, z), 1.2)
			L[i] = { s = s, p = p, r = math.random(0, 360), w = jig(16), v = Vector3.new(0, -2.6, 0) + Vector3.new(jig(1), 0, jig(1)) }
		end
		local drops = {}
		for i = 1, 26 do local a, d = math.random() * TAU, 3 + math.random() * 12; drops[i] = mid + Vector3.new(math.cos(a) * d, jig(6) + 2.5, math.sin(a) * d) end
		local still = {}
		for i, p in drops do -- 止まった雨粒
			local q, m = Fx.spot(p), Instance.new("Beam")
			q.CFrame = CFrame.new(p)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Position, b.Position, a.Parent, b.Parent = Vector3.new(0, 0.35, 0), Vector3.new(0, -0.35, 0), q, q
			m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.Width0, m.Width1, m.LightEmission, m.LightInfluence = a, b, true, 1, 0.01, 0.07, 0.8, 0
			m.Color, m.Transparency, m.Parent = ColorSequence.new(rgb(226, 236, 246)), NumberSequence.new(0.35), q
			still[i] = q
		end
		run(12, function(t, dt)
			if not o.alive then return false end
			o.time = t
			local u = o.out and t - o.out or nil
			local k = u and 1 or 0.10 + 0.9 * (1 - ease(t / 0.3)) -- 時の速さ
			for i, q in L do
				if u and not q.go then q.go = true; q.v = unit(q.p - mid, Vector3.yAxis) * (16 + math.random() * 22) + Vector3.new(0, 7, 0); q.w *= 16 end
				if u then q.v = q.v * math.exp(-2.2 * dt) + Vector3.new(0, -5 * dt, 0) end
				q.p += q.v * dt * k; q.r += q.w * dt * k
				q.s.set(q.p, ease(t / 0.15) * (u and 1 - ease((u - 0.8) / 0.7) or 1), q.r)
			end
			for _, q in still do q.Position += Vector3.new(0, -46 * dt * (u and 1 or k * 0.06), 0) end
			return not (u and u > 1.5)
		end, function() for _, q in L do q.s.drop() end; for _, q in still do q:Destroy() end end)
		function o.hand(n: number) -- 止まった世界に、赤い筋だけが増えていく
			local c, a = workspace.CurrentCamera.CFrame, math.rad(n * 67 % 180 - 90)
			local d = c.RightVector * math.cos(a) + c.UpVector * math.sin(a)
			Fx.string(mid - d * 9, mid + d * 9, 0.13, n % 2 == 0 and rgb(255, 214, 214) or rgb(255, 60, 76), 4)
			Fx.sound("kin", mid, 0.16, 1.8 + n * 0.05)
		end
		function o.rise(_: Vector3, _: number, _: number) end
		function o.boom()
			o.out = o.time or 0
			Fx.sound("sheathe", nil, 1, 1); Fx.sound("hana_chiru", nil, 1, 0.7)
			local s = Fx.pic("fx_og_namidaame", Vector2.zero, Vector2.new(0, 0), Vector2.new(36, 27), 1.6, 46, LAMP.namidaame)
			run(1.6, function(t) if not o.alive then return false end; s.set(mid + Vector3.new(0, 1.5, 0), ease(t / 0.05) * (1 - ease((t - 0.75) / 0.8)), -14 + 16 * out(t / 1.2), 0.25 + 0.75 * out(t / 0.32) + 0.10 * t); return end, s.drop)
			for i = 0, 5 do task.delay(0.04 + i * 0.05, function() if o.alive then Shinken.paint(CFrame.new(mid, mid + workspace.CurrentCamera.CFrame.LookVector), "namidaame", i * 61, 13, 0.5, i % 2 == 0) end end) end
			local e = petals(puff(mid, Vector3.new(6, 6, 6), 5), 0.8, 0)
			e.Speed, e.Lifetime, e.Drag = NumberRange.new(10, 34), NumberRange.new(1.2, 2.6), 2.4
			e:Emit(90)
		end
	end,
	ieji = function(o, mid, low) -- 夜道に提灯が灯り、敵まで道ができる。炎の車輪が駆け、百の灯が波になる
		local c = workspace.CurrentCamera.CFrame
		local way = unit((c.Position - mid) * Vector3.new(1, 0, 1), Vector3.zAxis)
		local side = way:Cross(Vector3.yAxis)
		local L = {}
		for i = 1, 16 do
			local j, e = (i - 1) // 2, i % 2 * 2 - 1
			local s = Fx.pic("fx_chochin", Vector2.zero, Vector2.new(0, 0), Vector2.new(1.5, 2.25), 1.7, i % 4 < 2 and 13 or nil, LAMP.ieji)
			L[i] = { s = s, p = low + way * (15 - j * 4.6) + side * e * (4.6 + (j % 2) * 0.8) + Vector3.new(0, 3.4 + (i * 7 % 5) * 0.35, 0), j = j, r = math.random() * TAU }
		end
		run(12, function(t, dt)
			if not o.alive then return false end
			o.time = t
			local u = o.out and t - o.out or nil
			for _, q in L do
				if q.on then q.a = math.min(1, (q.a or 0) + dt * 7) end
				if u then q.p += (Vector3.new(0, 9, 0) - way * 14 + side * math.sin(q.r) * 4) * dt * (0.4 + u) end
				q.s.set(q.p + Vector3.new(0, math.sin(t * 1.8 + q.r) * 0.12, 0), (q.a or 0) * (u and 1 - ease((u - 0.5) / 0.8) or 1) * (0.93 + 0.07 * math.sin(t * 13 + q.r)), math.sin(t * 1.4 + q.r) * 5, 0.7 + 0.3 * out(q.a or 0))
			end
			return not (u and u > 1.4)
		end, function() for _, q in L do q.s.drop() end end)
		function o.hand(n: number)
			for _, q in L do if q.j == n - 1 or n >= 6 and q.j >= n - 1 then q.on = true; Fx.card(q.p, "glint", 4, 0, LAMP.ieji, 0.25, 1.4, 2.4) end end
			Fx.sound("hi_tomoru", mid, 0.9, 0.9 + n * 0.05); Shinken.pillar("ieji", low + Vector3.new(jig(4), 0, jig(4)), 7, 0.6)
		end
		function o.rise(_: Vector3, _: number, left: number)
			for _, q in L do q.on = true end
			Fx.sound("wa_hashiru", nil, 1, 0.85)
			local go = math.min(left, 0.8) -- 寄っていた視点が引いてから、転がって来る
			task.delay(left - go, function() if o.alive then Shinken.wheel(low + way * 15 - side * 2, low, 15, go) end end)
		end
		function o.boom()
			o.out = o.time or 0
			local cam = workspace.CurrentCamera.CFrame
			local r = cam.RightVector * Vector3.new(1, 0, 1)
			for j = 0, 1 do
				local s = Fx.pic("fx_og_ieji", Vector2.zero, Vector2.new(0, 0), j == 0 and Vector2.new(52, 29) or Vector2.new(40, 22), 1.7, 50, LAMP.ieji)
				run(1.5, function(t) -- 左から押し寄せ、のしかかって、崩れる
					if not o.alive then return false end
					local u = out(t / 0.6)
					s.set((j == 0 and back(mid, 4) or mid) + r * (-20 + 22 * u - j * 7) + Vector3.new(0, 5 + 4 * math.sin(u * 2.6) - j * 3, 0), ease(t / 0.07) * (1 - ease((t - 0.8) / 0.7)) * (j == 0 and 1 or 0.85), -6 + 14 * u, 0.7 + 0.5 * u)
					return
				end, s.drop)
			end
			for i = 0, 7 do task.delay(i * 0.04, function() if o.alive then Shinken.pillar("ieji", low + r * (-14 + i * 4) + Vector3.new(0, 0, jig(4)), 11, 0.9) end end) end
			flames(puff(mid, Vector3.new(16, 6, 16), 3), "ieji", 3.4, 0):Emit(34)
			mark("ieji", low, 34, 1.5); Fx.sound("honoo_wareru", nil, 1, 0.8); Fx.sound("surge", nil, 0.8, 0.9)
		end
	end,
}
function Shinken.sen(blade: string, mid: Vector3, low: Vector3): any
	local o: any = { alive = true }
	function o.stop() o.alive = false end
	SEN[blade](o, mid, low)
	-- 最後に、刀の神が相手の後ろへ立つ
	local rise, stop = o.rise, o.stop
	local god
	function o.stop() stop(); if god then god.stop() end end
	function o.rise(a: Vector3, b: number, left: number)
		rise(a, b, left)
		local c = workspace.CurrentCamera.CFrame
		god = Kamigami.new(blade, low, unit((c.Position - mid) * Vector3.new(1, 0, 1), Vector3.zAxis))
		if not god then return end
		god.rise(left)
		if left > 1.6 then -- 現れる時の気配と、目の光
			local b = god.base
			local function near(i: number, r: number): Vector3 local x = i * 2.4; return b + Vector3.new(math.cos(x), 0, math.sin(x)) * r end
			if blade == "kaminari" then for i = 0, 5 do task.delay(i * 0.13, function() if o.alive then Shinken.bolt(near(i, 5 + i % 2 * 3), 34, i % 2 == 0) end end) end; Fx.sound("taiko", nil, 1, 0.5)
			elseif blade == "naraku" then for i = 0, 6 do task.delay(i * 0.12, function() if o.alive then Shinken.pillar("naraku", near(i, 6 + i % 2 * 3), 15, 1.2); Fx.rocks(near(i, 5), 4, 1.1) end end) end; Fx.sound("ji_naru", nil, 1, 0.55)
			elseif blade == "namidaame" then local e = petals(puff(b + Vector3.new(0, 10, 0), Vector3.new(16, 18, 6), 4), 0.9, 0); e.Speed, e.Lifetime, e.Drag = NumberRange.new(1, 5), NumberRange.new(1.8, 3.0), 1; e:Emit(70); Fx.sound("hana_saku", nil, 1, 0.6)
			else for i = 0, 6 do task.delay(i * 0.12, function() if o.alive then Shinken.pillar("ieji", near(i, 6 + i % 2 * 3), 12, 1.0) end end) end; Fx.sound("honoo_wareru", nil, 0.7, 0.6) end
			task.delay(1.2, function()
				if not o.alive or not god.alive then return end
				local e = god.point("Head", 0, -40, 398)
				Fx.card(e, "glint", 16, 0, LAMP[blade], 0.55, 1.5, 3, true); Fx.card(e, "ring", 6, 0, LAMP[blade], 0.6, 4.5, 1.4)
				Fx.sound("kin", nil, 0.7, 0.5); Fx.shake = math.max(Fx.shake, blade == "namidaame" and 0.1 or 0.6)
			end)
		end
		if blade == "namidaame" then -- 閉じた目から、涙が一粒。触れた時に、花が開く
			task.delay(left * 0.45, function()
				if not o.alive or not god.alive then return end
				local from, fall = god.point("Head", 9, -34, 400), left * 0.55
				local s = Fx.pic("p_hanabira", Vector2.zero, Vector2.zero, Vector2.new(0.01, 0.01), 1)
				s.drop()
				local q = Fx.spot(from, fall + 0.4)
				local l = Instance.new("PointLight"); l.Color, l.Range, l.Brightness, l.Parent = rgb(226, 236, 255), 12, 3, q
				run(fall, function(t) local p = from:Lerp(mid, (t / fall) ^ 2); Fx.streak(p + Vector3.new(0, 1.5, 0), p, 0.42, rgb(232, 242, 255), 0.10); q.CFrame = CFrame.new(p); return o.alive end)
			end)
		elseif blade == "ieji" then Fx.sound("hi_tomoru", mid, 1, 0.7)
		elseif blade == "kaminari" then task.delay(left * 0.5, function() if o.alive then Fx.sound("taiko", nil, 1, 0.6) end end) end
	end
	return o
end
return Shinken
