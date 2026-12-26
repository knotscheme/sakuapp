--!strict
-- 着せ替えのオーラ。九尾：九本の尾、体の周りの狐火、刃に付く狐火、首の鈴
-- 尾は Beam（曲がる帯）。先が遅れて付いてくるので、走ると後ろへ流れ、止まると開く
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Aura = {}
Aura.__index = Aura
local HOT, DEEP = Color3.fromRGB(150, 236, 240), Color3.fromRGB(70, 150, 214)
local id = function(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
-- 尾の開く向き（真上から左右へ、度）と長さ
local FAN = { { 0, 1.0 }, { 30, 1.04 }, { -30, 1.04 }, { 58, 1.08 }, { -58, 1.08 }, { 86, 1.06 }, { -86, 1.06 }, { 116, 0.92 }, { -116, 0.92 } }
local LEN = 1.24 * M
local STILL = { idle = true, walk = true, run = true, sit = true }
local function unit(v: Vector3, or_: Vector3): Vector3 return v.Magnitude > 1e-4 and v.Unit or or_ end

-- 狐火の粒。刃と、大狐に使う
function Aura.flame(): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom = id("fx_foxfire"), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot, true
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = 0, NumberRange.new(0.28, 0.55), NumberRange.new(0.5, 2.5), Vector2.new(60, 60), 2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.0), NumberSequenceKeypoint.new(0.3, 1.5), NumberSequenceKeypoint.new(1, 0.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission, e.LightInfluence, e.Acceleration = 0.9, 0, Vector3.new(0, 5, 0)
	return e
end
-- 大狐と狐の残像の尾。n: 本数, size: 狐の大きさ
function Aura.fan(n: number, size: number): any
	local o: any = { list = {}, t = math.random() * 9, host = Fx.spot(Vector3.zero) }
	local len = 0.95 * size * M
	o.host.CFrame = CFrame.identity
	for i = 1, n do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = o.host, o.host
		local q: any = { a0 = a0, a1 = a1, ang = math.rad(n == 1 and 0 or ((i - 1) / (n - 1) * 2 - 1) * (n > 4 and 104 or 46)), seed = i * 1.7, beams = {} }
		q.side = math.abs(q.ang) < 0.01 and 0.35 or math.sign(q.ang)
		for k = 1, 2 do
			local b = Instance.new("Beam")
			b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = id(k == 1 and "fx_tailglow" or "fx_tail"), Enum.TextureMode.Stretch, 1, 0
			b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments, b.LightInfluence, b.LightEmission, b.Brightness = a0, a1, true, 20, 0, k == 1 and 1 or 0.3, 1.4
			b.Width0, b.Width1 = len * 0.36, len * 0.24
			b.Transparency, b.Parent = NumberSequence.new(1), o.host
			q.beams[k] = b
		end
		o.list[i] = q
	end
	-- root: 尾の付け根, look: 進む向き, see: 濃さ, fold: 後ろへ流す量
	function o.step(root: Vector3, look: Vector3, dt: number, see: number, fold: number)
		o.t += dt
		local back, up = -unit(look * Vector3.new(1, 0, 1), Vector3.zAxis), Vector3.yAxis
		local right = back:Cross(up)
		for _, q in o.list do
			local a = q.ang + math.sin(o.t * 1.6 + q.seed) * 0.09
			local d = unit((right * math.sin(a) + up * math.cos(a) + back * 0.45):Lerp(back * 1.2 + right * math.sin(a) * 0.55 + up * (0.25 + 0.4 * math.cos(a)), fold), back)
			local side = unit(right * math.cos(a) - up * math.sin(a), right) * q.side
			local goal = root + d * len - side * len * (0.12 + 0.10 * math.sin(o.t * 2.1 + q.seed * 1.9))
			q.x = q.x and q.x:Lerp(goal, 1 - math.exp(-dt * 9)) or goal -- 先は遅れて付いてくる
			local r = q.x - root
			if r.Magnitude > len * 1.35 then q.x = root + r.Unit * len * 1.35 end
			q.a0.WorldCFrame = CFrame.lookAt(root, root + unit(d + side * 0.5, back)) * CFrame.Angles(0, math.pi / 2, 0)
			q.a1.WorldCFrame = CFrame.lookAt(q.x, q.x + unit(d * 0.6 - side * (0.9 + 0.35 * math.sin(o.t * 2.6 + q.seed)), back)) * CFrame.Angles(0, math.pi / 2, 0)
			for k, b in q.beams do
				b.CurveSize0, b.CurveSize1 = r.Magnitude * 0.44, r.Magnitude * 0.42
				b.Transparency = NumberSequence.new(1 - see * (k == 1 and 0.45 or 0.88))
			end
		end
	end
	function o.stop() o.host:Destroy() end
	return o
end

function Aura.new(p: any, skin: string): any
	if skin ~= "kyubi" then return nil end
	local self: any = setmetatable({ p = p, t = math.random() * 9, tails = {}, fires = {}, k = 1, fold = 0, vel = Vector3.zero, stride = 0, cut = 0 }, Aura)
	local host = Fx.spot(Vector3.zero)
	host.Name = "Aura"
	self.host = host
	for i, f in FAN do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = host, host
		local q: any = { a0 = a0, a1 = a1, ang = math.rad(f[1]), len = f[2] * LEN, side = f[1] == 0 and 0.35 or math.sign(f[1]), seed = i * 1.7 }
		local function beam(tex: string, w0: number, w1: number, light: number, z: number): Beam
			local b = Instance.new("Beam")
			b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = id(tex), Enum.TextureMode.Stretch, 1, 0
			b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 22
			b.Width0, b.Width1, b.LightEmission, b.LightInfluence, b.ZOffset = q.len * w0, q.len * w1, light, 0, z
			b.Parent = host
			return b
		end
		q.glow, q.fur = beam("fx_tailglow", 0.36, 0.26, 1, -0.05), beam("fx_tail", 0.33, 0.21, 0.25, 0)
		q.fur.Brightness, q.glow.Brightness = 1.25, 1.4
		self.tails[i] = q
	end
	for i = 1, 5 do -- 狐火
		local o = Fx.spot(Vector3.zero)
		local g = Instance.new("BillboardGui")
		g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(1, 1), 0, 1.7, 160
		local m = Instance.new("ImageLabel")
		m.BackgroundTransparency, m.Size, m.Image, m.ImageRectSize = 1, UDim2.fromScale(1, 1), id("fx_foxfire"), Vector2.new(256, 256)
		m.Parent, g.Parent = g, o
		self.fires[i] = { o = o, g = g, m = m, size = ({ 1.5, 1.15, 1.35, 0.95, 1.1 })[i] }
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = HOT, 11, 0.7, false, host
	self.lamp = l
	self.motes = Fx.embers(host, HOT, 5)
	self.motes.Size, self.motes.Speed = NumberSequence.new(0.16, 0), NumberRange.new(1, 4)
	host.Size = Vector3.new(4.5, 3, 2)
	-- 刃を走る狐火
	local e = Aura.flame()
	self.edge = Fx.spot(Vector3.zero)
	e.Parent = self.edge
	self.lick = e
	return self
end
local function bell(self: any, vol: number)
	local mine = (workspace.CurrentCamera.CFrame.Position - self.host.Position).Magnitude < 9 * M
	local s = Fx.sound("suzu" .. math.random(1, 3), self.host, vol * (mine and 1 or 0.45), 0.95 + math.random() * 0.1)
	s.RollOffMinDistance, s.RollOffMaxDistance = 9, 60
end
function Aura.step(self: any, dt: number, root: CFrame)
	local p = self.p
	if dt <= 0 then return end
	dt = math.min(dt, 0.06)
	self.t += dt
	local t = self.t
	local hip, chest = p:at("Hips").Position, p:at("Chest").Position
	local jump = not self.last or (root.Position - self.last).Magnitude > 6
	local v = jump and Vector3.zero or (root.Position - self.last) / dt
	self.last = root.Position
	self.vel = jump and Vector3.zero or self.vel:Lerp(v, 1 - math.exp(-dt * 8))
	local speed = self.vel.Magnitude / M
	-- 刀を抜いている間は、敵の合図を隠さないように、短く薄くする
	local fight = not STILL[p.name] and (p:at("Weapon").Position - p:at("HandR").Position).Magnitude < 0.24 * M
	local cam = workspace.CurrentCamera.CFrame.Position
	local far = (cam - root.Position).Magnitude
	local near = (cam - p:at("Head").Position).Magnitude < 1.1 * M -- 一人称
	self.k += ((fight and 0.62 or 1) - self.k) * (1 - math.exp(-dt * 5))
	self.fold += (math.clamp((speed - 1.2) / 4, 0, 1) - self.fold) * (1 - math.exp(-dt * 4))
	local see = near and 1 or 1 - (self.k - 0.62) / 0.38
	local on, rich = not near and far < 190, far < 80
	local back, right, up = -root.LookVector, root.RightVector, Vector3.yAxis
	local base = hip + back * 0.15 * M + up * 0.03 * M
	self.host.CFrame = CFrame.new(chest) * root.Rotation
	for _, q in self.tails do
		q.glow.Enabled, q.fur.Enabled = on and rich, on
		if not on then continue end
		-- ゆっくりした大きなうねりと、先だけの細かい揺れ
		local sway = math.sin(t * 1.15 + q.seed) * 0.085 + math.sin(t * 0.63 + q.seed * 2.3) * 0.05
		local a = q.ang * (1 - 0.42 * self.fold) + sway
		local fan = right * math.sin(a) + up * math.cos(a)
		local bow = back * (0.34 + 0.12 * math.sin(t * 0.9 + q.seed * 1.4))
		local d = unit(unit(fan + bow, up):Lerp(back * 0.9 + up * (0.12 + 0.30 * math.cos(q.ang)) + right * math.sin(q.ang) * 0.45, self.fold * 0.85), up)
		local len = q.len * self.k * (1 + 0.04 * math.sin(t * 1.7 + q.seed))
		local side = unit(right * math.cos(a) - up * math.sin(a), right) * q.side -- 尾の反る向き
		local goal = base + d * len - side * len * (0.10 + 0.09 * math.sin(t * 1.4 + q.seed * 1.9))
		if jump or not q.x then q.x, q.m, q.v, q.w = goal, base + d * len * 0.5, Vector3.zero, Vector3.zero end
		-- 中ほどはすぐ、先は遅れて付いてくる
		q.w = (q.w + ((base + d * len * 0.5) - q.m) * 95 * dt) * math.exp(-dt * 11); q.m += q.w * dt
		q.v = (q.v + (goal + (q.m - base - d * len * 0.5) * 0.9 - q.x) * 34 * dt) * math.exp(-dt * 6.5); q.x += q.v * dt
		local r = q.x - base
		if r.Magnitude > len * 1.15 then q.x = base + r.Unit * len * 1.15 elseif r.Magnitude < len * 0.45 then q.x = base + unit(r, d) * len * 0.45 end
		-- 地に潜らない
		local floor = root.Position.Y + 0.12 * M
		if q.x.Y < floor then q.x = Vector3.new(q.x.X, floor, q.x.Z) end
		local reach = (q.x - base).Magnitude
		local t0 = unit((q.m - base).Unit + side * (0.62 + 0.18 * math.sin(t * 1.2 + q.seed)) + back * 0.25, d)
		local curl = math.sin(t * 2.1 + q.seed * 2.7) * 0.34 + math.sin(t * 3.7 + q.seed) * 0.14
		local t1 = unit((q.x - q.m).Unit * 0.55 - side * (0.95 + curl) + up * 0.12, d)
		q.a0.WorldCFrame = CFrame.lookAt(base, base + t0) * CFrame.Angles(0, math.pi / 2, 0)
		q.a1.WorldCFrame = CFrame.lookAt(q.x, q.x + t1) * CFrame.Angles(0, math.pi / 2, 0)
		for _, b in { q.glow, q.fur } do b.CurveSize0, b.CurveSize1 = reach * 0.46, reach * 0.42 end
		local w = q.len * (0.55 + 0.45 * self.k)
		q.fur.Width0, q.fur.Width1, q.glow.Width0, q.glow.Width1 = w * 0.33, w * 0.21, w * 0.36, w * 0.26
		local pulse = 0.05 * math.sin(t * 2.3 + q.seed)
		if math.abs((q.see or 9) - see) > 0.01 or rich then q.see = see; q.fur.Transparency, q.glow.Transparency = NumberSequence.new(0.06 + 0.50 * see), NumberSequence.new(math.clamp(0.50 + 0.38 * see + pulse, 0, 1)) end
	end
	for i, f in self.fires do
		f.g.Enabled = on and (rich or i < 3)
		if not f.g.Enabled then continue end
		local a = t * 0.42 + i * math.pi * 0.4
		local r = (0.95 + 0.10 * math.sin(t * 0.8 + i * 2)) * M
		local want = root.Position + Vector3.new(math.cos(a) * r, (0.55 + 0.27 * i + 0.09 * math.sin(t * 1.3 + i * 1.9)) * M, math.sin(a) * r)
		f.x = (jump or not f.x) and want or f.x:Lerp(want, 1 - math.exp(-dt * 5)) -- 少し遅れて付いてくる
		f.o.Position = f.x
		local z = f.size * (0.55 + 0.45 * self.k) * (1 + 0.06 * math.sin(t * 5 + i))
		f.g.Size = UDim2.fromScale(z, z)
		local n = math.floor(t * 14 + i * 5) % 16
		f.m.ImageRectOffset, f.m.ImageTransparency = Vector2.new(n % 4 * 256, n // 4 * 256), 0.05 + 0.45 * see
	end
	self.lamp.Enabled, self.motes.Enabled = on, on and rich and not fight
	-- 太刀の速さで、刃に狐火が付く
	local w = p:at("Weapon")
	local tip = w * Vector3.new(0, 0.55 * M, 0)
	local sp = self.tip and (tip - self.tip).Magnitude / dt / M or 0
	self.tip = tip
	self.edge.Size = Vector3.new(0.15, 0.5 * M, 0.15)
	self.edge.CFrame = w * CFrame.new(0, 0.48 * M, 0)
	if fight and not near and sp > 8 and sp < 70 then
		self.cut += sp * dt * 9
		local n = math.floor(self.cut); self.cut -= n
		if n > 0 then self.lick:Emit(math.min(n, 5)) end
	end
	-- 鈴：走る間は数歩に一度だけ小さく、止まる時に一つ。戦いの間はもっと小さく
	if speed > 2.6 and p.name == "run" or fight and speed > 2.6 then
		self.stride += speed * dt
		self.ran = true
		if self.stride > 4.6 then self.stride = 0; bell(self, fight and 0.05 or 0.11) end
	elseif self.ran and speed < 0.8 then self.ran, self.stride = false, 2.5; bell(self, fight and 0.05 or 0.12) end
end
function Aura.destroy(self: any)
	self.host:Destroy(); self.edge:Destroy()
	for _, f in self.fires do f.o:Destroy() end
end
return Aura
