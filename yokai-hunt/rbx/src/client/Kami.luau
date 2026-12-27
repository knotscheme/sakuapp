--!strict
-- 刀「初日」：柄頭から垂れる長い白い髪（振ると尾を引いて舞う）と、刃文に沿って燃える朝焼けの光。Puppet が毎コマ呼ぶ
-- 髪は、節をつないだ一本の鎖を世界の中で解き、曲がる帯（Beam）を何枚か重ねて見せる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Forge = require(Shared.Forge)
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Kami = {}
Kami.__index = Kami
local HOT, GOLD, DEEP = Color3.fromRGB(255, 92, 44), Color3.fromRGB(255, 204, 112), Color3.fromRGB(206, 44, 26)
local ROOT = Vector3.new(0.036, -0.316, 0) -- 髪の結び目（m、刀の骨から）
local N, LONG = 7, 1.0 -- 節の数, 長さ m
-- 房。太さ, 長さの割合, 横へのずれ, 遅れ, 手前か奥か
local LOCKS = { { 0.25, 1.0, 0, 0, 0 }, { 0.21, 0.94, 0.05, 0.4, 0.04 }, { 0.20, 0.90, -0.05, 0.9, -0.04 }, { 0.13, 1.06, 0.085, 1.7, 0.08 }, { 0.13, 1.03, -0.085, 2.5, -0.08 }, { 0.10, 0.72, 0.11, 3.1, 0.12 } }
local function unit(v: Vector3, o: Vector3): Vector3 return v.Magnitude > 1e-4 and v.Unit or o end
function Kami.new(id: string, size: number): any
	local host = Fx.spot(Vector3.zero)
	host.Name, host.CFrame = "Kami", CFrame.identity
	local self: any = setmetatable({ host = host, m = size, len = Forge.swords[id].len, x = {}, was = {}, locks = {}, t = math.random() * 9, heat = 0, see = 0, lit = 0, wild = 0 }, Kami)
	local u = size / M
	for i, q in LOCKS do
		local a, b, k = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = host, host
		k.Attachment0, k.Attachment1, k.FaceCamera, k.Segments = a, b, true, 18
		k.Texture, k.TextureMode, k.TextureLength, k.TextureSpeed = "rbxassetid://" .. tostring(img[i % 2 == 0 and "fx_kami2" or "fx_kami"] or 0), Enum.TextureMode.Stretch, 1, 0
		k.Width0, k.Width1, k.LightEmission, k.LightInfluence, k.Brightness, k.ZOffset = q[1] * size, q[1] * size * (i > 3 and 0.8 or 1.1), 0, 1, 0.8, q[5] * u
		k.Parent = host
		self.locks[i] = { a = a, b = b, k = k, q = q }
	end
	-- 刃の熱
	self.a, self.b, self.beams = Instance.new("Attachment"), Instance.new("Attachment"), {}
	self.a.Parent, self.b.Parent = host, host
	for i, w in { 0.20, 0.055 } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments, b.Width0, b.Width1 = self.a, self.b, true, 1, w * u, w * 0.5 * u
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = "rbxassetid://" .. tostring(img.fx_tailglow or 0), Enum.TextureMode.Stretch, 1, 0
		b.Color, b.LightEmission, b.LightInfluence, b.Brightness, b.Enabled = ColorSequence.new(i == 1 and HOT or GOLD), 1, 0, 1, false
		b.Parent = host
		self.beams[i] = b
	end
	self.spark = Fx.spot(Vector3.zero)
	self.embers = Fx.embers(self.spark, HOT, 0)
	self.embers.Size, self.embers.Speed = NumberSequence.new(0.14 * u, 0), NumberRange.new(0.6, 2.4)
	self.spark.Size = Vector3.new(0.1, self.len * 0.8 * size, 0.1)
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(255, 150, 84), 9 * u, 0, false, self.spark
	self.lamp = g
	return self
end
-- w: 刀, saya: 鞘, root: 足元（地と体に、髪を潜らせない）
function Kami.step(self: any, dt: number, w: CFrame, saya: CFrame?, root: CFrame?)
	local m, seg = self.m, LONG * self.m / N
	local piv = w * (ROOT * m)
	local x, was = self.x, self.was
	if not x[1] or (piv - x[1]).Magnitude > 7 * (m / M) then
		for i = 1, N + 1 do x[i] = piv - Vector3.new(0, seg * (i - 1), 0); was[i] = x[i] end
	end
	self.t += dt
	local t = self.t
	if dt > 0 then
		dt = math.min(dt, 0.05)
		local v = (piv - x[1]).Magnitude / dt / m
		self.wild += (math.clamp(v / 5, 0, 1) - self.wild) * math.min(1, dt * (v / 5 > self.wild and 14 or 3))
		local sub = 2
		local h = dt / sub
		local old = x[1]
		for s = 1, sub do
			x[1] = old:Lerp(piv, s / sub)
			local drag = math.exp(-(2.6 - 1.2 * self.wild) * h)
			for i = 2, N + 1 do
				local p = x[i]
				local sway = Vector3.new(math.sin(t * 1.3 + i * 0.7), 0, math.cos(t * 1.1 + i * 0.8)) * 0.5 * m
				local vel = (p - was[i]) / (self.h or h) * drag
				if vel.Magnitude > 16 * m then vel = vel.Unit * 16 * m end
				was[i] = p
				x[i] = p + (vel + (Vector3.new(0, -9.8 * m * 0.5, 0) + sway) * h) * h
			end
			self.h = h
			for _ = 1, 3 do
				for i = 2, N + 1 do
					local d = unit(x[i] - x[i - 1], -Vector3.yAxis)
					if i == 2 then x[i] = x[1] + d * seg else local e = (x[i] - x[i - 1]).Magnitude - seg; x[i - 1] += d * e * (i == 3 and 0 or 0.5); x[i] -= d * e * (i == 3 and 1 or 0.5) end
				end
			end
			if root then
				local o, floor = root.Position, root.Position.Y + 0.05 * m
				for i = 2, N + 1 do
					local p = x[i]
					if p.Y < floor then p = Vector3.new(p.X, floor, p.Z); was[i] = was[i]:Lerp(p, 0.3) end
					local e = Vector3.new(p.X - o.X, 0, p.Z - o.Z)
					if p.Y < o.Y + 1.45 * m and e.Magnitude < 0.20 * m then local k = unit(e, root.RightVector) * 0.20 * m; p = Vector3.new(o.X + k.X, p.Y, o.Z + k.Z) end
					x[i] = p
				end
			end
		end
	end
	local cam = workspace.CurrentCamera.CFrame
	local far = (cam.Position - piv).Magnitude
	local on = far < 220
	-- 帯の向き：根元の向き・まん中のふくらみ・先の向きを、鎖から取る
	local d0, d1 = unit(x[2] - x[1], -Vector3.yAxis), unit(x[N + 1] - x[N - 1], -Vector3.yAxis)
	local side = unit(d1:Cross(cam.LookVector), cam.RightVector)
	local chord = (x[N + 1] - x[1]).Magnitude
	local reach = math.clamp(chord * 0.38, LONG * m * 0.08, LONG * m * 0.36)
	local warm = math.clamp(self.heat / 8, 0, 1)
	for i, l in self.locks do
		local q = l.q
		l.k.Enabled = on and (far < 90 or i <= 3)
		if not l.k.Enabled then continue end
		local wave = math.sin(t * 1.7 + q[4] * 2) * 0.03 + math.sin(t * 6.3 + q[4]) * 0.05 * self.wild
		local a = unit(d0 + side * q[3] * 2.2, d0)
		local tip = x[1]:Lerp(x[N + 1], q[2]) + side * (q[3] * (1 + self.wild) + wave) * m
		local b = unit(d1 + side * (q[3] * 3 + wave * 5), d1)
		l.a.WorldCFrame = CFrame.lookAt(x[1], x[1] + a) * CFrame.Angles(0, math.pi / 2, 0)
		l.b.WorldCFrame = CFrame.lookAt(tip, tip + b) * CFrame.Angles(0, math.pi / 2, 0)
		l.k.CurveSize0, l.k.CurveSize1 = reach, reach
		-- 熱がこもるほど、先から朱に焼ける
		local c = Color3.fromRGB(226, 220, 208)
		l.k.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c), ColorSequenceKeypoint.new(math.clamp(0.75 - 0.6 * warm, 0.05, 0.95), c:Lerp(Color3.fromRGB(255, 186, 150), warm)), ColorSequenceKeypoint.new(1, c:Lerp(Color3.fromRGB(255, 96, 56), warm)) })
		l.k.LightEmission, l.k.LightInfluence = 0.55 * warm, 1 - 0.7 * warm
	end
	-- 刃：鞘から抜けている間だけ燃える
	local out = true
	if saya then
		local p = saya:PointToObjectSpace(w * Vector3.new(0, self.len * 0.6 * m, 0))
		out = math.abs(p.X) > 0.07 * m or math.abs(p.Z) > 0.07 * m or p.Y < 0.04 * m
	end
	self.lit = out and 1 or 0
	self.see += ((out and 1 or 0) - self.see) * math.min(1, dt * 8)
	local f = 0.88 + 0.12 * math.sin(t * 7.1) * math.sin(t * 3.3)
	self.a.WorldPosition, self.b.WorldPosition = w * (Vector3.new(-0.010, 0.05, 0) * m), w * (Vector3.new(0.085, self.len - 0.03, 0) * m)
	for i, b in self.beams do b.Enabled = on and self.see > 0.03; b.Transparency = NumberSequence.new(1 - self.see * f * ((i == 1 and 0.20 or 0.26) + 0.42 * warm)) end
	self.spark.CFrame = w * CFrame.new(0.02 * m, self.len * 0.5 * m, 0)
	self.embers.Rate = out and far < 90 and 5 + 26 * warm or 0
	self.lamp.Brightness = self.see * f * (0.45 + 1.1 * warm)
end
function Kami.hide(self: any, on: boolean) self.host.Parent, self.spark.Parent = not on and workspace or nil, not on and workspace or nil end
function Kami.destroy(self: any) self.host:Destroy(); self.spark:Destroy() end
return Kami
