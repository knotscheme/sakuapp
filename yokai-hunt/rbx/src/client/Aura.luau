--!strict
-- 着せ替えのオーラ。九尾：九本の尾、体の周りの狐火、刃に付く狐火、首の鈴。初春の獅子：金の火の粉と、首の鈴だけ。裏衣：背に浮かぶ六枚の障子と、紙の火の粉と、腰の鈴。紅蓮：燃える足跡と火の粉と、刃の炎（鈴は無い）
-- 尾は Beam（曲がる帯）。先が遅れて付いてくるので、走ると後ろへ流れ、止まると開く
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Shoji = require(script.Parent:WaitForChild("Shoji")) :: any
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local Kitsunebi = require(script.Parent:WaitForChild("Kitsunebi")) :: any -- 陽子の「妖狐・狐火」
local Aura = {}
Aura.__index = Aura
local HOT, DEEP = Color3.fromRGB(150, 236, 240), Color3.fromRGB(70, 150, 214)
local GOLD = Color3.fromRGB(255, 190, 96)
local id = function(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
-- 尾の開く向き（真上から左右へ、度）と長さ
local FAN = { { 0, 1.0 }, { 30, 1.04 }, { -30, 1.04 }, { 58, 1.08 }, { -58, 1.08 }, { 86, 1.06 }, { -86, 1.06 }, { 116, 0.92 }, { -116, 0.92 } }
local LEN = 1.24 * M
local STILL = { idle = true, walk = true, run = true, sit = true }
local function unit(v: Vector3, or_: Vector3): Vector3 return v.Magnitude > 1e-4 and v.Unit or or_ end

-- 狐火の粒。刃と、狐の尾に使う
function Aura.flame(): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom = id("fx_foxfire"), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot, true
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = 0, NumberRange.new(0.28, 0.55), NumberRange.new(0.5, 2.5), Vector2.new(60, 60), 2
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.0), NumberSequenceKeypoint.new(0.3, 1.5), NumberSequenceKeypoint.new(1, 0.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.LightEmission, e.LightInfluence, e.Acceleration = 0.9, 0, Vector3.new(0, 5, 0)
	return e
end
function Aura.new(p: any, skin: string): any
	if skin ~= "kyubi" and skin ~= "shogatsu" and skin ~= "uragoromo" and skin ~= "guren" and skin ~= "kitsunebi" then return nil end
	local fox, red = skin == "kyubi", skin == "kitsunebi"
	local self: any = setmetatable({ p = p, t = math.random() * 9, fox = fox, tails = {}, fires = {}, k = 1, fold = 0, vel = Vector3.zero, stride = 0, cut = 0 }, Aura)
	local host = Fx.spot(Vector3.zero)
	host.Name = "Aura"
	self.host = host
	for i, f in fox and FAN or {} do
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
	for i = 1, (fox or red) and 5 or 0 do -- 狐火（陽子は赤）
		local o = Fx.spot(Vector3.zero)
		local g = Instance.new("BillboardGui")
		g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(1, 1), 0, 1.7, 160
		local m = Instance.new("ImageLabel")
		m.BackgroundTransparency, m.Size, m.Image, m.ImageRectSize = 1, UDim2.fromScale(1, 1), id(red and "fx_honoo" or "fx_foxfire"), Vector2.new(256, 256)
		if red then m.ImageColor3 = Kitsunebi.TINT end
		m.Parent, g.Parent = g, o
		self.fires[i] = { o = o, g = g, m = m, size = ({ 1.5, 1.15, 1.35, 0.95, 1.1 })[i] }
	end
	local l = Instance.new("PointLight")
	local fire = skin == "guren" or red
	local warm = red and Kitsunebi or Guren
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = fox and HOT or fire and warm.HOT or GOLD, 11, fox and 0.7 or fire and 0.55 or 0.22, false, host
	self.lamp = l
	self.motes = Fx.embers(host, fox and HOT or fire and warm.HOT or GOLD, (fox or fire) and 5 or 2.5)
	self.motes.Size, self.motes.Speed = NumberSequence.new(0.16, 0), NumberRange.new(1, 4)
	host.Size = Vector3.new(4.5, 3, 2)
	-- 刃を走る狐火
	local e = fire and warm.flame(1.05) or Aura.flame()
	self.edge = Fx.spot(Vector3.zero)
	if skin == "uragoromo" then self.doors = Shoji.wear() end
	if fire then self.fire = warm.wear(p) end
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
	if (self.fox or self.fire) and fight and not near and sp > 8 and sp < 70 then
		self.cut += sp * dt * 9
		local n = math.floor(self.cut); self.cut -= n
		if n > 0 then self.lick:Emit(math.min(n, self.fire and 7 or 5)) end
	end
	if self.doors then self.doors.step(dt, root, near and 0 or 1, far, fight and sp > 9 and sp < 70, jump) end
	if self.fire then self.fire.step(dt, root, on, rich, fight, speed, jump); self.lamp.Brightness = self.fire.glow; return end
	-- 鈴：走る間は数歩に一度だけ小さく、止まる時に一つ。戦いの間はもっと小さく
	if speed > 2.6 and p.name == "run" or fight and speed > 2.6 then
		self.stride += speed * dt
		self.ran = true
		if self.stride > 4.6 then self.stride = 0; bell(self, fight and 0.05 or 0.11) end
	elseif self.ran and speed < 0.8 then self.ran, self.stride = false, 2.5; bell(self, fight and 0.05 or 0.12) end
end
function Aura.hide(self: any, on: boolean)
	self.last = nil -- 戻った時に、遠くから尾が流れて来ないように
	self.host.Parent, self.edge.Parent = not on and workspace or nil, not on and workspace or nil
	if self.doors then self.doors.hide(on) end
	if self.fire then self.fire.hide(on) end
	for _, f in self.fires do f.o.Parent = not on and workspace or nil end
end
function Aura.destroy(self: any)
	self.host:Destroy(); self.edge:Destroy()
	if self.doors then self.doors.drop() end
	if self.fire then self.fire.drop() end
	for _, f in self.fires do f.o:Destroy() end
end
return Aura
