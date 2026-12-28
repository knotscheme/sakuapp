--!strict
-- 紅蓮の衣の火：踏んだ跡が燃え、角と肩から火の粉が立ち、鎧のひびが脈を打つ。避けると、炎の輪が地を走る
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Guren = {}
local HOT, DEEP, CORE = Color3.fromRGB(255, 132, 48), Color3.fromRGB(196, 34, 14), Color3.fromRGB(255, 226, 168)
Guren.HOT, Guren.DEEP, Guren.CORE = HOT, DEEP, CORE
local U = 1.70 / 905 * M -- 設計の一目盛
local num = NumberSequenceKeypoint.new
local function id(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
-- 裂けた炎の粒
function Guren.flame(size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.FlipbookStartRandom = id("fx_honoo"), Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot, true
	e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Drag = 0, NumberRange.new(0.26, 0.5), NumberRange.new(0.4, 2.2), Vector2.new(40, 40), 2
	e.Size = NumberSequence.new({ num(0, 0.5 * size), num(0.35, 1.25 * size), num(1, 0.3 * size) })
	e.Transparency = NumberSequence.new({ num(0, 0.25), num(0.6, 0.35), num(1, 1) })
	e.LightEmission, e.LightInfluence, e.Acceleration = 0.7, 0, Vector3.new(0, 6, 0)
	return e
end
-- 立ちのぼる炎を一つ。sec で消える
local function blaze(p: Vector3, size: number, sec: number, push: Vector3?, lean: Vector3?) -- lean: 舌の先が向く方（なければ真上）
	local o, g, m = Fx.spot(p, sec + 0.3), Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(size, size), 0, 1.5, 220
	g.StudsOffsetWorldSpace = (lean or Vector3.yAxis) * size * 0.34
	if lean then local c = workspace.CurrentCamera.CFrame; m.Rotation = math.deg(math.atan2(lean:Dot(c.RightVector), lean:Dot(c.UpVector))) end
	m.BackgroundTransparency, m.Size, m.Image, m.ImageRectSize, m.ImageTransparency = 1, UDim2.fromScale(1, 1), id("fx_honoo"), Vector2.new(256, 256), 1
	m.Parent, g.Parent = g, o
	local t, seed = 0, math.random(0, 15)
	task.spawn(function()
		while t < sec do
			t += math.min(0.05, task.wait())
			local n = (math.floor(t * 20) + seed) % 16
			local k = ease(t / 0.08) * (1 - ease((t - sec * 0.45) / (sec * 0.55)))
			m.ImageRectOffset, m.ImageTransparency = Vector2.new(n % 4 * 256, n // 4 * 256), 1 - 0.95 * k
			local z = size * (0.55 + 0.45 * k)
			g.Size = UDim2.fromScale(z * 1.25, z)
			if push then o.Position = p + push * (1 - (1 - math.min(1, t / 0.34)) ^ 2) end -- 走る火
		end
	end)
end
Guren.blaze = blaze
-- 避けた時：足元から炎の輪が広がり、いた所に炎が残る
function Guren.ring(p: Vector3, dir: Vector3)
	local v = Vector3.new(dir.X, 0, dir.Z)
	v = v.Magnitude > 0.1 and v.Unit or Vector3.new(0, 0, -1)
	local low = p + Vector3.new(0, 0.25, 0)
	Fx.hoop(low, 0.3 * M, 1.35 * M, 0.40, 1.6, DEEP)
	-- 炎を隙間なく重ねて、続いた火の壁にする。外へ押し広がる
	local turn = math.random() * 6
	for i = 1, 22 do
		local a = i / 22 * math.pi * 2 + turn
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tall = 0.5 + 0.22 * math.sin(a * 3 + turn) + 0.12 * math.random()
		blaze(p + out * 0.45 * M, tall * M, 0.44 + 0.16 * math.random(), out * 0.62 * M)
	end
	for i = 1, 3 do task.delay(0.05 * i, blaze, p + v * i * 0.42 * M, (0.50 - 0.07 * i) * M, 0.5, nil) end -- 走り抜けた筋
	Fx.sparks(p + Vector3.new(0, 1.2, 0), 0.45)
	Fx.sound("soul", Fx.spot(p, 2), 0.35, 0.72)
end
-- 燃える足跡は使い回す
local function print_(): any
	local o = Fx.spot(Vector3.new(0, -500, 0))
	o.Name, o.Size = "Ato", Vector3.new(0.27 * M, 0.05, 0.27 * M)
	local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
	g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee, g.ZOffset = Enum.NormalId.Top, 0, 1.7, Vector2.new(256, 256), o, 0.02
	i.BackgroundTransparency, i.Size, i.Image, i.ImageRectSize, i.ImageTransparency = 1, UDim2.fromScale(1, 1), id("fx_ato"), Vector2.new(512, 512), 1
	i.Parent, g.Parent = g, o
	local e = Guren.flame(0.75)
	e.EmissionDirection, e.Parent = Enum.NormalId.Top, o
	return { o = o, i = i, e = e, t = 9 }
end
local LIFE = 1.9
-- 身に着けている間の火。step(dt, root, 見えるか, 近いか, 戦いの最中か, 速さ m/s)
function Guren.wear(p: any): any
	local s: any = { list = {}, feet = {}, next = 1, t = math.random() * 9, skins = {} }
	for i = 1, 8 do s.list[i] = print_() end
	s.tips = {}
	for k, q in { { "Head", 52 }, { "Head", -52 }, { "UpperArmL", 0 }, { "UpperArmR", 0 } } do
		local o = Fx.spot(Vector3.new(0, -500, 0))
		o.Size = k < 3 and Vector3.one * 0.15 or Vector3.new(0.7, 0.4, 0.8)
		local e = Fx.embers(o, k < 3 and CORE or HOT, k < 3 and 3 or 2.2)
		e.Size, e.Speed, e.Lifetime = NumberSequence.new(k < 3 and 0.13 or 0.17, 0), NumberRange.new(0.6, 2.6), NumberRange.new(0.5, 1.2)
		s.tips[k] = { o = o, e = e, bone = q[1], x = q[2] }
	end
	for _, o in p.model and p.model:GetDescendants() or {} do if o:IsA("SurfaceAppearance") then table.insert(s.skins, o) end end
	function s.step(dt: number, root: CFrame, see: boolean, rich: boolean, fight: boolean, speed: number, jump: boolean)
		s.t += dt
		-- ひびの脈：ゆっくり明るみ、斬り結ぶ間は速く強い
		s.beat = (s.beat or 0) + dt * (fight and 4.2 or 1.7)
		if rich then
			local k = (fight and 2.7 or 1.9) + 0.65 * math.sin(s.beat) + 0.2 * math.sin(s.t * 7.3)
			for _, o in s.skins do (o :: any).EmissiveStrength = k end
		end
		for k, q in s.tips do
			q.o.CFrame = p:at(q.bone) * CFrame.new(k < 3 and Vector3.new(q.x, 176, 80) * U * Vector3.new(1, 1, -1) or Vector3.new(0, 0.05 * M, 0))
			q.e.Enabled = see and rich and not (fight and k > 2)
		end
		-- 足が地に着いた時に、跡を残す
		for k, n in { "FootL", "FootR" } do
			local f = p:at(n).Position
			local y = root:PointToObjectSpace(f).Y / M
			local low = s.feet[k]
			if jump or low == nil then s.feet[k] = y < 0.17; continue end
			if low and y > 0.20 then s.feet[k] = false
			elseif not low and y < 0.165 then
				s.feet[k] = true
				if see and speed > 0.6 then
					local q = s.list[s.next]
					s.next = s.next % #s.list + 1
					local floor = Vector3.new(f.X, root.Position.Y, f.Z)
					local v = root.LookVector
					q.t = 0
					q.o.CFrame = CFrame.lookAt(floor + v * 0.05 * M + Vector3.new(0, 0.03, 0), floor + v * (1 + 0.05 * M) + Vector3.new(0, 0.03, 0))
					q.i.ImageRectOffset = Vector2.new(k == 1 and 0 or 512, 0)
					if rich and not fight then q.e:Emit(speed > 2.6 and 3 or 2) end
				end
			end
		end
		for _, q in s.list do
			if q.t < LIFE then
				q.t += dt
				q.i.ImageTransparency = see and 1 - 0.95 * ease(q.t / 0.05) * (1 - ease((q.t - LIFE * 0.35) / (LIFE * 0.65))) or 1
			end
		end
	end
	function s.hide(on: boolean)
		local at = not on and workspace or nil
		for _, q in s.list do q.o.Parent = at end
		for _, q in s.tips do q.o.Parent = at end
	end
	function s.drop() for _, q in s.list do q.o:Destroy() end; for _, q in s.tips do q.o:Destroy() end end
	return s
end
return Guren
