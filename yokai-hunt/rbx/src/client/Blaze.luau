--!strict
-- 九つ火の刃：鞘から出ている所だけ、青い狐火に燃える。納めると、火は鞘へ消える。Puppet が毎コマ呼ぶ
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Forge = require(Shared.Forge)
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Aura = require(script.Parent:WaitForChild("Aura")) :: any
local Blaze = {}
Blaze.__index = Blaze
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local HOT, CORE, DEEP = Color3.fromRGB(104, 220, 255), Color3.fromRGB(226, 252, 255), Color3.fromRGB(32, 96, 214)
local N, FROM = 8, 0.19 -- 火口の数, 鍔から刃の始まりまで m
local num = NumberSequenceKeypoint.new
function Blaze.new(id: string, size: number): any
	local red = id == "guren" -- 紅蓮：裂けて燃える赤い炎。九つ火より低く、刃のひびから漏れる
	local HOT, CORE, DEEP = red and Guren.HOT or HOT, red and Guren.CORE or CORE, red and Guren.DEEP or DEEP
	local host = Fx.spot(Vector3.zero)
	host.Name = "Blaze"
	local self: any = setmetatable({ host = host, len = Forge.swords[id].len - 0.02, list = {}, k = 0, lit = 0, m = size, see = 0 }, Blaze)
	local u = size / M
	for i = 1, N do
		local q = (i - 1) / (N - 1)
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, (FROM + (self.len - FROM) * q) * size, 0)
		local f = red and Guren.flame(1) or Aura.flame()
		local z = (red and 0.86 or 1) * (0.30 + 0.16 * math.sin(math.pi * (0.25 + 0.6 * q))) * u
		f.Size = NumberSequence.new({ num(0, 0.5 * z), num(0.3, 1.15 * z), num(0.7, 0.7 * z), num(1, 0.05) })
		if not red then f.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(0.4, HOT), ColorSequenceKeypoint.new(1, DEEP) }) end
		f.Lifetime, f.Speed, f.SpreadAngle = NumberRange.new(0.22, 0.46), NumberRange.new(0.1, 0.8), Vector2.new(25, 25)
		f.Acceleration, f.Brightness = Vector3.new(0, 8, 0), 1.0
		f.LightEmission, f.Transparency = 0.55, NumberSequence.new({ num(0, 0.55), num(0.3, 0.35), num(0.7, 0.55), num(1, 1) })
		f.Parent, at.Parent = at, host
		self.list[i] = { at = at, f = f, y = at.Position.Y, on = false }
	end
	-- 刃に沿う、白い熱
	self.a, self.b = Instance.new("Attachment"), Instance.new("Attachment")
	self.a.Parent, self.b.Parent = host, host
	self.beams = {}
	for i, w in { 0.24, 0.07 } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments, b.Width0, b.Width1 = self.a, self.b, true, 1, w * u, w * 0.55 * u
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = "rbxassetid://" .. tostring(img.fx_tailglow or 0), Enum.TextureMode.Stretch, 1, 0
		b.Color, b.LightEmission, b.LightInfluence, b.Brightness, b.Enabled = ColorSequence.new(i == 1 and HOT or CORE), 1, 0, i == 1 and 0.8 or 1.2, false
		b.Parent = host
		self.beams[i] = b
	end
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = HOT, 11 * u, 0, false, self.list[5].at
	self.lamp = g
	return self
end
-- w: 刀, saya: 鞘（納めた時、刀と同じ向き・同じ所に重なる）
function Blaze.step(self: any, dt: number, w: CFrame, saya: CFrame?)
	self.host.CFrame = w
	local m, top = self.m, nil :: any
	local low = nil :: any
	local n = 0
	for _, q in self.list do
		local out = true
		if saya then
			local p = saya:PointToObjectSpace(w * Vector3.new(0, q.y, 0))
			out = math.abs(p.X) > 0.07 * m or math.abs(p.Z) > 0.07 * m or p.Y < 0.04 * m
		end
		if out then n += 1; top = q; low = low or q end
		if out and not q.on and self.warm then q.f:Emit(2) end -- 抜けた所から、火がつく
		q.on = out
	end
	if n > 0 and self.lit == 0 and self.warm then Fx.sound("soul", self.host, 0.35, 1.7) end
	self.lit, self.warm = n, true
	self.see += ((n > 0 and 1 or 0) - self.see) * math.min(1, dt * 9)
	self.k += dt * 9
	local k = math.floor(self.k); self.k -= k
	if k > 0 and (w.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 110 then for _, q in self.list do if q.on then q.f:Emit(1) end end end
	if low then self.a.Position, self.b.Position = Vector3.new(0, low.y - 0.03 * m, 0), Vector3.new(0, top.y + 0.02 * m, 0) end
	self.t = (self.t or 0) + dt
	local f = 0.85 + 0.15 * math.sin(self.t * 23) * math.sin(self.t * 9.7)
	for i, b in self.beams do b.Enabled = n > 1; b.Transparency = NumberSequence.new(1 - self.see * f * (i == 1 and 0.30 or 0.38)) end
	self.lamp.Brightness = 0.9 * self.see * f * n / N
end
function Blaze.hide(self: any, on: boolean) self.host.Parent = not on and workspace or nil end
function Blaze.destroy(self: any) self.host:Destroy() end
return Blaze
