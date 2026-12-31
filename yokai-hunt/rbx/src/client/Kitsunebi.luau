--!strict
-- 陽子の衣「妖狐・狐火」の火：赤い狐火（回るのは Aura）、足元の黒い煙、踏んだ跡にともる小さな火、袴の炎の柄の明るみ。避けると、体が炎にほどけ、離れた所で炎から戻る
-- 戦いの間は、敵の合図を隠さないように、煙と足跡の火を止める
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local Kitsunebi = {}
local HOT, DEEP = Color3.fromRGB(255, 78, 44), Color3.fromRGB(150, 16, 16)
Kitsunebi.HOT, Kitsunebi.DEEP = HOT, DEEP
local num = NumberSequenceKeypoint.new
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
-- カメラのすぐ前や、カメラと人の間に来た物は薄くする（画面をふさがない）。who: 隠したくない所
function Kitsunebi.clear(p: Vector3, near: number, who: Vector3?): number
	local c = workspace.CurrentCamera.CFrame.Position
	local v = p - c
	local a = ease((v.Magnitude - near) / near)
	if who then
		local w = who - c
		local n = math.max(w.Magnitude, 0.1)
		local u = v:Dot(w / n)
		if u < n + 1 then a *= 0.12 + 0.88 * ease(((v - w / n * u).Magnitude / math.max(u / n, 0.1) - 1.6) / 2.4) end
	end
	return a
end
-- 狐火を一つ。丸い芯が set の所に来る。step で燃える
function Kitsunebi.hi(size: number, bright: number, lamp: number?): any
	local s = Fx.pic("fx_mukaehi", Vector2.zero, Vector2.new(256, 256), Vector2.new(size, size), bright, lamp, HOT)
	local n, wait_ = math.random() * 16, 0
	s.up = 0.26
	function s.step(dt: number, speed: number?) n += dt * 18 * (speed or 1); wait_ += dt; if wait_ > 0.03 then wait_ = 0; s.frame(n) end end
	s.frame(n)
	return s
end
-- 噴き上がる炎：狐火の絵のまま、立ち上がって伸び、先から消える。p: 根元, m: 高さ(m), push: 昇る先, lean: 舌の先が向く方
local function blaze(p: Vector3, m: number, sec: number, push: Vector3?, lean: Vector3?)
	local size = m * M * 1.3
	local s = Fx.pic("fx_mukaehi", Vector2.zero, Vector2.new(256, 256), Vector2.new(size, size), 1.5)
	local n, t, tilt = math.random() * 16, 0, math.random(-7, 7)
	if lean then local c = workspace.CurrentCamera.CFrame; tilt += math.deg(math.atan2(lean:Dot(c.RightVector), lean:Dot(c.UpVector))) end
	s.up = 0.36
	task.spawn(function()
		while t < sec and s.o.Parent do
			local dt = math.min(0.05, task.wait())
			t += dt; n += dt * 24
			local u = math.min(1, t / sec)
			local k = 0.45 + 0.55 * out(u / 0.4)
			s.frame(n)
			s.set(p + (push or Vector3.zero) * out(u), (u < 0.12 and u / 0.12 or 1 - ease((u - 0.45) / 0.55)) * 0.96 * Kitsunebi.clear(p, math.max(4, size * 0.55)), tilt, k)
			s.g.Size = UDim2.fromScale(size * k * (1 - 0.35 * u), size * k * (1 + 0.30 * u)) -- 細く、長く伸びて消える
		end
		s.drop()
	end)
end
Kitsunebi.blaze = blaze
-- 刃に付く、赤い狐火の粒
function Kitsunebi.flame(size: number): ParticleEmitter
	local e = Guren.flame(size)
	e.Texture, e.Color = "rbxassetid://" .. tostring(img.fx_mukaehi or 0), ColorSequence.new(Color3.new(1, 1, 1))
	e.Size = NumberSequence.new({ num(0, 0.7 * size), num(0.35, 1.9 * size), num(1, 0.5 * size) })
	return e
end
local function smoke(host: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode = "rbxassetid://" .. tostring(img.p_smoke or 0), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = 6, NumberRange.new(1.1, 1.9), NumberRange.new(0.6, 1.8), Vector2.new(70, 70), 1.5
	e.Size = NumberSequence.new({ num(0, 0.5), num(1, 2.6) })
	e.Transparency = NumberSequence.new({ num(0, 1), num(0.25, 0.55), num(1, 1) })
	e.Color, e.LightInfluence, e.Acceleration = ColorSequence.new(Color3.fromRGB(20, 12, 14)), 0.4, Vector3.new(0, 1.1, 0)
	e.Rotation, e.RotSpeed, e.Parent = NumberRange.new(0, 360), NumberRange.new(-30, 30), host
	return e
end
-- 身に着けている間の火。呼び方は Guren.wear と同じ
function Kitsunebi.wear(p: any): any
	local s: any = { feet = {}, t = math.random() * 9, beat = 0, glow = 0.6 }
	local low = Fx.spot(Vector3.new(0, -500, 0))
	low.Name, low.Size = "Kemuri", Vector3.new(0.7 * M, 0.1, 0.7 * M)
	local mist = smoke(low)
	-- 裾の灯り：袴の炎の柄が、ゆっくり明るむ
	local hem = Instance.new("PointLight")
	hem.Color, hem.Range, hem.Brightness, hem.Shadows, hem.Parent = HOT, 5, 0, false, low
	function s.step(dt: number, root: CFrame, see: boolean, rich: boolean, fight: boolean, speed: number, jump: boolean)
		s.t += dt
		s.beat += dt * (fight and 2.6 or 1.2)
		s.glow = (fight and 0.7 or 0.6) + 0.16 * math.sin(s.beat) + 0.05 * math.sin(s.t * 6.1)
		low.CFrame = root * CFrame.new(0, 0.12 * M, 0)
		mist.Enabled = see and rich and not fight
		hem.Enabled = see and rich
		hem.Brightness = 0.5 + 0.35 * math.sin(s.beat)
		for k, n in { "FootL", "FootR" } do
			local f = p:at(n).Position
			local y = root:PointToObjectSpace(f).Y / M
			local down = s.feet[k]
			if jump or down == nil then s.feet[k] = y < 0.17; continue end
			if down and y > 0.20 then s.feet[k] = false
			elseif not down and y < 0.165 then
				s.feet[k] = true
				if see and rich and not fight and speed > 0.6 then blaze(Vector3.new(f.X, root.Position.Y + 0.05, f.Z), speed > 2.6 and 0.46 or 0.36, 0.95) end
			end
		end
	end
	function s.hide(on: boolean) low.Parent = not on and workspace or nil end
	function s.drop() low:Destroy() end
	return s
end
local function column(at: Vector3, tall: number, n: number, sec: number)
	for i = 1, n do
		local a, h = math.random() * 6.28, (i - 0.5) / n
		blaze(at + Vector3.new(math.cos(a) * 0.20 * M, h * tall * 0.75, math.sin(a) * 0.20 * M), 0.95 - 0.35 * h, sec * (0.8 + 0.4 * math.random()), Vector3.new(0, 0.14 * M, 0))
	end
end
-- 避け：いた所で炎にほどけ、離れた所で炎から戻る。無敵の長さは誰とも同じ（見た目だけ）
function Kitsunebi.slip(p: Vector3, dir: Vector3, puppet: any?)
	column(p, 1.35 * M, 8, 0.42)
	Fx.hoop(p + Vector3.new(0, 0.25, 0), 0.15 * M, 0.8 * M, 0.32, 1.0, DEEP)
	Fx.sound("soul", Fx.spot(p, 2), 0.32, 1.12)
	local model = puppet and puppet.model
	if not model then return end
	task.spawn(function()
		local parts, t, back = {}, 0, false
		for _, o in model:GetDescendants() do if o:IsA("BasePart") then table.insert(parts, o) end end
		if parts[1] and parts[1].LocalTransparencyModifier > 0.9 then return end -- 一人称で、もともと見えていない
		while t < 0.34 and model.Parent do
			t += math.min(0.05, task.wait())
			local gone = math.clamp(t / 0.06, 0, 1) * (1 - math.clamp((t - 0.20) / 0.12, 0, 1))
			for _, o in parts do (o :: any).LocalTransparencyModifier = gone end
			if t > 0.17 and not back then back = true; column((puppet.root :: CFrame).Position, 1.35 * M, 7, 0.36) end
		end
		for _, o in parts do (o :: any).LocalTransparencyModifier = 0 end
	end)
end
return Kitsunebi
