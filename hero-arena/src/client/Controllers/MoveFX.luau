--!strict
-- わざごとの 見た目（タイプごとに ちがう 光・火・磁力）と 奥義の 大きな 演出。
-- 見た目だけ。当たりは サーバーが きめる。
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local MoveFX = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local CYAN = rgb(90, 235, 255)
local ORANGE = rgb(255, 140, 40)
local YELLOW = rgb(255, 230, 90)
local RED = rgb(255, 60, 70)
local BLUE = rgb(70, 150, 255)
local PURPLE = rgb(150, 60, 255)

local folder: Instance = workspace

function MoveFX.setFolder(f: Instance)
	folder = f
end

local function part(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	return p
end

local function fade(p: BasePart, t: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, t + 0.1)
end

-- カメラに むいた 円盤（X 軸の 円柱を Y で 90度）
local function disc(c: Vector3, d: number, color: Color3, tr: number?): Part
	local p = part(Vector3.new(0.15, d, d), CFrame.new(c) * CFrame.Angles(0, math.rad(90), 0), color, Enum.PartType.Cylinder)
	p.Transparency = tr or 0.2
	return p
end

-- わ（ふちだけ）：うすい 円盤を 2まい 重ねて、内がわを くらく 見せる かわりに すける ring
local function ring(c: Vector3, d0: number, d1: number, color: Color3, t: number, tr: number?)
	local p = disc(c, d0, color, tr or 0.25)
	p.Material = Enum.Material.ForceField
	fade(p, t, { Size = Vector3.new(0.15, d1, d1) })
	local q = disc(c + Vector3.new(0, 0, 0.05), d0 * 0.9, color, (tr or 0.25) + 0.3)
	fade(q, t * 0.8, { Size = Vector3.new(0.15, d1 * 0.95, d1 * 0.95) })
end

-- つぶの ばくはつ
local function emit(at: Vector3, opts: { [string]: any }, n: number)
	local p = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), Color3.new(1, 1, 1))
	p.Transparency = 1
	local em = Instance.new("ParticleEmitter")
	em.Texture = opts.texture or "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = opts.color or ColorSequence.new(Color3.new(1, 1, 1))
	em.LightEmission = opts.light or 1
	em.Size = opts.size or NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	em.Transparency = opts.transparency or NumberSequence.new(0)
	em.Speed = opts.speed or NumberRange.new(20, 40)
	em.Lifetime = opts.life or NumberRange.new(0.25, 0.5)
	em.SpreadAngle = opts.spread or Vector2.new(180, 180)
	em.Acceleration = opts.accel or Vector3.zero
	em.Drag = opts.drag or 3
	em.RotSpeed = NumberRange.new(-200, 200)
	em.Rate = 0
	em.ZOffset = 1
	em.Parent = p
	em:Emit(n)
	Debris:AddItem(p, 2)
end

local function cs(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

local function sparks(at: Vector3, color: Color3, n: number, speed: number, size: number)
	emit(at, { color = cs(Color3.new(1, 1, 1), color), speed = NumberRange.new(speed * 0.5, speed), size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) }) }, n)
end

local function fireBurst(at: Vector3, n: number, size: number, speed: number)
	emit(at, {
		texture = "rbxasset://textures/particles/fire_main.dds",
		color = ColorSequence.new({ ColorSequenceKeypoint.new(0, YELLOW), ColorSequenceKeypoint.new(0.5, ORANGE), ColorSequenceKeypoint.new(1, RED) }),
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 0.3) }),
		speed = NumberRange.new(speed * 0.4, speed),
		life = NumberRange.new(0.3, 0.6),
		accel = Vector3.new(0, 10, 0),
		drag = 4,
	}, n)
end

local function smoke(at: Vector3, n: number, size: number)
	emit(at, {
		texture = "rbxasset://textures/particles/smoke_main.dds",
		color = cs(rgb(90, 80, 90), rgb(40, 35, 45)),
		light = 0,
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 2.5) }),
		transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		speed = NumberRange.new(4, 12),
		life = NumberRange.new(0.8, 1.4),
		accel = Vector3.new(0, 5, 0),
	}, n)
end

-- ツメの あと（3本の 光る すじ）
local function claws(c: Vector3, len: number, angleDeg: number, color: Color3, width: number, t: number)
	for i = -1, 1 do
		local cf = CFrame.new(c) * CFrame.Angles(0, 0, math.rad(angleDeg)) * CFrame.new(0, i * width * 3.2, 0.3)
		local s = part(Vector3.new(len * 0.2, width, 0.2), cf, color)
		s.Transparency = 0.05
		TweenService:Create(s, TweenInfo.new(0.07, Enum.EasingStyle.Quad), { Size = Vector3.new(len, width, 0.2) }):Play()
		task.delay(0.07, function()
			fade(s, t, { Size = Vector3.new(len * 1.1, width * 0.2, 0.2) })
		end)
		local core = part(Vector3.new(len * 0.2, width * 0.35, 0.25), cf * CFrame.new(0, 0, 0.05), Color3.new(1, 1, 1))
		TweenService:Create(core, TweenInfo.new(0.07), { Size = Vector3.new(len * 0.95, width * 0.35, 0.25) }):Play()
		task.delay(0.07, function()
			fade(core, t * 0.8, {})
		end)
	end
end

-- いなずま（ジグザグの 線）
local function bolt(a: Vector3, b: Vector3, color: Color3, segs: number, jitter: number, t: number)
	local prev = a
	for i = 1, segs do
		local k = i / segs
		local nxt = a:Lerp(b, k)
		if i < segs then
			nxt += Vector3.new((math.random() - 0.5) * jitter, (math.random() - 0.5) * jitter, 0)
		end
		local mid = (prev + nxt) / 2
		local len = (nxt - prev).Magnitude
		if len > 0.05 then
			local s = part(Vector3.new(0.25, 0.25, len), CFrame.lookAt(mid, nxt), color)
			fade(s, t, { Size = Vector3.new(0.05, 0.05, len) })
		end
		prev = nxt
	end
end

-- スピード線（うしろに のこる）
local function speedLines(from: Vector3, facing: number, color: Color3, n: number, len: number)
	for _ = 1, n do
		local y = (math.random() - 0.5) * 5
		local c = from + Vector3.new(-facing * len * 0.5, y, 0.4)
		local s = part(Vector3.new(len, 0.18, 0.18), CFrame.new(c), color)
		s.Transparency = 0.2
		fade(s, 0.3, { Size = Vector3.new(len * 0.3, 0.05, 0.05), CFrame = CFrame.new(c + Vector3.new(-facing * len * 0.4, 0, 0)) })
	end
end

local function glowBall(c: Vector3, d0: number, d1: number, color: Color3, t: number, tr: number?)
	local b = part(Vector3.new(d0, d0, d0), CFrame.new(c), color, Enum.PartType.Ball)
	b.Transparency = tr or 0.1
	fade(b, t, { Size = Vector3.new(d1, d1, d1) })
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = d1 * 2
	l.Brightness = 3
	l.Parent = b
	return b
end

----------------------------------------------------------------- ふつうの わざ
-- c … 当たりの 中心、root … 出した人の いち
local NORMAL: { [string]: (Vector3, Vector3, number, number, any) -> () } = {
	slash = function(c, root, f, r, mv)
		local big = mv.Heavy == true
		claws(c, r * (big and 2.6 or 1.9), f > 0 and -35 or 35, CYAN, big and 0.5 or 0.32, big and 0.3 or 0.2)
		sparks(c, CYAN, big and 30 or 14, big and 45 or 30, big and 1.1 or 0.7)
		if big then
			ring(c, r, r * 3.2, CYAN, 0.3)
		end
	end,
	slashUp = function(c, root, f, r, mv)
		claws(c, r * 2.2, 80 * f, CYAN, 0.38, 0.25)
		sparks(c + Vector3.new(0, 1, 0), CYAN, 18, 35, 0.8)
	end,
	dash = function(c, root, f, r, mv)
		speedLines(root, f, CYAN, 7, 10)
		claws(c, r * 2, f > 0 and -15 or 15, CYAN, 0.4, 0.25)
		sparks(c, rgb(200, 250, 255), 16, 35, 0.8)
	end,
	magic = function(c, root, f, r, mv)
		fireBurst(c, 14, 1.4, 14)
		glowBall(c, r * 0.6, r * 1.8, ORANGE, 0.2, 0.3)
	end,
	burst = function(c, root, f, r, mv)
		glowBall(c, r * 0.8, r * 3, YELLOW, 0.18, 0.05)
		glowBall(c, r * 1.2, r * 3.6, ORANGE, 0.35, 0.3)
		ring(c, r, r * 4.2, ORANGE, 0.35)
		fireBurst(c, 36, 2.4, 30)
		smoke(c, 8, 2)
	end,
	pillar = function(c, root, f, r, mv)
		local base = root + Vector3.new(0, -2, 0)
		for i = 0, 4 do
			task.delay(i * 0.03, function()
				fireBurst(base + Vector3.new(0, i * 3, 0), 8, 2, 12)
			end)
		end
		local col = part(Vector3.new(r * 1.4, 2, r * 1.4), CFrame.new(base + Vector3.new(0, 1, 0)), ORANGE, Enum.PartType.Cylinder)
		col.CFrame = CFrame.new(base + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
		col.Size = Vector3.new(2, r * 1.4, r * 1.4)
		col.Transparency = 0.2
		TweenService:Create(col, TweenInfo.new(0.12), { Size = Vector3.new(16, r * 1.4, r * 1.4), CFrame = CFrame.new(base + Vector3.new(0, 8, 0)) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
		task.delay(0.12, function()
			fade(col, 0.3, { Size = Vector3.new(18, r * 0.3, r * 0.3) })
		end)
	end,
	fireball = function(c, root, f, r, mv)
		fireBurst(root + Vector3.new(f * 2, 0.5, 0), 12, 1.6, 16)
		ring(root + Vector3.new(f * 2.5, 0.5, 0), 1, 5, ORANGE, 0.2)
	end,
	punch = function(c, root, f, r, mv)
		ring(c, r * 0.5, r * 2, f > 0 and RED or BLUE, 0.18)
		sparks(c, rgb(255, 120, 140), 10, 28, 0.6)
		bolt(c - Vector3.new(f * 1.5, 0.8, 0), c + Vector3.new(f * 1.5, 0.8, 0), rgb(200, 220, 255), 4, 1.2, 0.12)
	end,
	punchUp = function(c, root, f, r, mv)
		for i = 0, 2 do
			task.delay(i * 0.04, function()
				ring(c + Vector3.new(0, i * 1.6, 0), r * 0.6, r * 2, i % 2 == 0 and RED or BLUE, 0.22)
			end)
		end
		sparks(c, rgb(255, 200, 220), 14, 30, 0.7)
	end,
	repel = function(c, root, f, r, mv)
		ring(c, r * 0.6, r * 4, RED, 0.35)
		task.delay(0.05, function()
			ring(c, r * 0.6, r * 3.4, BLUE, 0.35)
		end)
		for _ = 1, 5 do
			local a = math.random() * math.pi * 2
			bolt(c, c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 2.2, rgb(220, 230, 255), 5, 1.4, 0.15)
		end
		sparks(c, rgb(255, 255, 255), 20, 45, 0.8)
	end,
	pull = function(c, root, f, r, mv)
		local d = r * 3.2
		local rg = disc(c, d, BLUE, 0.4)
		rg.Material = Enum.Material.ForceField
		fade(rg, 0.28, { Size = Vector3.new(0.15, 0.4, 0.4) })
		local rg2 = disc(c, d * 0.8, RED, 0.5)
		rg2.Material = Enum.Material.ForceField
		fade(rg2, 0.24, { Size = Vector3.new(0.15, 0.3, 0.3) })
		for _ = 1, 4 do
			local a = math.random() * math.pi * 2
			bolt(c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 1.6, root, rgb(160, 200, 255), 5, 1, 0.18)
		end
	end,
	------------------------------------------------ れんぞく わざ
	slash2 = function(c, root, f, r, mv)
		claws(c, r * 1.9, f > 0 and 40 or -40, rgb(150, 230, 255), 0.32, 0.2)
		sparks(c, CYAN, 16, 32, 0.7)
	end,
	kickSpin = function(c, root, f, r, mv)
		ring(c, r * 0.6, r * 2.8, CYAN, 0.25)
		claws(c, r * 2.2, 0, rgb(200, 250, 255), 0.3, 0.3)
		sparks(c, rgb(220, 250, 255), 22, 40, 0.8)
		speedLines(root, f, CYAN, 4, 6)
	end,
	spinClaw = function(c, root, f, r, mv)
		for i = 0, 3 do
			task.delay(i * 0.05, function()
				claws(c, r * 2.2, i * 45 * f, CYAN, 0.3, 0.25)
			end)
		end
		ring(c, r * 0.8, r * 3.2, CYAN, 0.35)
		sparks(c, CYAN, 30, 45, 1)
		speedLines(root, f, CYAN, 6, 9)
	end,
	slam = function(c, root, f, r, mv)
		local g = c + Vector3.new(0, -1.5, 0)
		claws(c + Vector3.new(0, 1, 0), r * 2.6, 85 * f, CYAN, 0.4, 0.35)
		ring(g, r, r * 4.6, CYAN, 0.4)
		ring(g, r * 0.5, r * 3, Color3.new(1, 1, 1), 0.25)
		for i = -2, 2 do
			local p = g + Vector3.new(i * r * 0.7, 0, 0)
			local sh = part(Vector3.new(1.2, 2.4, 1.2), CFrame.new(p) * CFrame.Angles(0, 0, math.rad(i * 12)), rgb(120, 200, 255))
			fade(sh, 0.35, { Size = Vector3.new(0.3, 5, 0.3), CFrame = CFrame.new(p + Vector3.new(0, 2.5, 0)) })
		end
		sparks(c, CYAN, 40, 55, 1.2)
		smoke(g, 10, 2.4)
	end,
	magic2 = function(c, root, f, r, mv)
		fireBurst(c + Vector3.new(0, 0.4, 0), 16, 1.5, 16)
		glowBall(c, r * 0.6, r * 2, YELLOW, 0.2, 0.3)
	end,
	flameKick = function(c, root, f, r, mv)
		fireBurst(c, 24, 2, 22)
		ring(c, r * 0.6, r * 3, ORANGE, 0.28)
		speedLines(root, f, ORANGE, 5, 7)
		glowBall(c, r * 0.7, r * 2.4, YELLOW, 0.22, 0.2)
	end,
	flameUpper = function(c, root, f, r, mv)
		for i = 0, 3 do
			task.delay(i * 0.035, function()
				fireBurst(c + Vector3.new(0, i * 2.2 - 1, 0), 10, 1.8, 14)
			end)
		end
		ring(c, r * 0.6, r * 3, ORANGE, 0.3)
		sparks(c, YELLOW, 20, 45, 0.9)
	end,
	bigBurst = function(c, root, f, r, mv)
		glowBall(c, r * 0.6, r * 3.8, YELLOW, 0.2, 0.0)
		glowBall(c, r * 1.2, r * 4.6, ORANGE, 0.42, 0.25)
		ring(c, r, r * 5.2, ORANGE, 0.4)
		task.delay(0.06, function()
			ring(c, r, r * 4, YELLOW, 0.35)
		end)
		fireBurst(c, 50, 3, 40)
		smoke(c, 12, 2.6)
	end,
	punch2 = function(c, root, f, r, mv)
		ring(c, r * 0.5, r * 2.4, f > 0 and BLUE or RED, 0.2)
		sparks(c, rgb(170, 200, 255), 14, 32, 0.7)
		bolt(c - Vector3.new(f * 2, -0.6, 0), c + Vector3.new(f * 1.5, -0.6, 0), rgb(220, 230, 255), 5, 1.4, 0.14)
	end,
	kick = function(c, root, f, r, mv)
		ring(c, r * 0.6, r * 2.8, RED, 0.22)
		task.delay(0.04, function()
			ring(c, r * 0.5, r * 2.4, BLUE, 0.22)
		end)
		sparks(c, rgb(255, 220, 230), 18, 40, 0.8)
		bolt(root, c, rgb(200, 220, 255), 5, 1.2, 0.14)
	end,
	smash = function(c, root, f, r, mv)
		local g = c + Vector3.new(0, -1, 0)
		ring(g, r, r * 4, RED, 0.35)
		task.delay(0.05, function()
			ring(g, r, r * 3.4, BLUE, 0.35)
		end)
		for _ = 1, 6 do
			local a = math.random() * math.pi
			bolt(g, g + Vector3.new(math.cos(a), math.sin(a), 0) * r * 2.4, rgb(220, 230, 255), 5, 1.4, 0.18)
		end
		sparks(c, rgb(255, 255, 255), 26, 50, 0.9)
		smoke(g, 6, 2)
	end,
	bigRepel = function(c, root, f, r, mv)
		local rg = disc(c, r * 4.5, RED, 0.3)
		rg.Material = Enum.Material.ForceField
		fade(rg, 0.4, { Size = Vector3.new(0.15, r * 9, r * 9) })
		for i = 0, 2 do
			task.delay(i * 0.05, function()
				ring(c, r * 0.6, r * (5 - i), i % 2 == 0 and RED or BLUE, 0.4)
			end)
		end
		for _ = 1, 9 do
			local a = math.random() * math.pi * 2
			bolt(c, c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 3, rgb(220, 230, 255), 6, 1.6, 0.2)
		end
		sparks(c, rgb(255, 255, 255), 36, 60, 1.1)
	end,
}

-- 当たりの 中心が あるわざ
function MoveFX.normal(fxName: string, c: Vector3, root: Vector3, facing: number, r: number, mv: any)
	local fn = NORMAL[fxName]
	if fn then
		fn(c, root, facing, r, mv)
	else
		ring(c, r * 0.6, r * 2.4, Color3.new(1, 1, 1), 0.2)
	end
end

----------------------------------------------------------------- 奥義
-- ためる（Startup の あいだ）：光が あつまる
function MoveFX.charge(model: Model?, color: Color3, t: number)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = root.Position
	glowBall(pos, 14, 2, color, t, 0.6)
	ring(pos, 18, 2, color, t, 0.3)
	-- まわりから すいこむ つぶ
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local from = pos + Vector3.new(math.cos(a), math.sin(a), 0) * 9
		local s = part(Vector3.new(0.5, 0.5, 0.5), CFrame.new(from), color, Enum.PartType.Ball)
		TweenService:Create(s, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(pos), Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
		Debris:AddItem(s, t + 0.05)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 22
	light.Brightness = 5
	light.Parent = root
	Debris:AddItem(light, t + 0.6)
end

local ULT: { [string]: (Vector3, Vector3, number, number) -> () } = {
	-- ビースト・ラッシュ：前へ つっこみ、X の 字に 5れんげき
	ultBeast = function(c, root, f, r)
		speedLines(root + Vector3.new(f * 6, 0, 0), f, CYAN, 14, 22)
		for i = 0, 4 do
			task.delay(i * 0.06, function()
				local at = c + Vector3.new(f * (i - 2) * 1.2, (math.random() - 0.5) * 2, 0)
				claws(at, r * 3.2, (i % 2 == 0 and -40 or 40), i == 4 and Color3.new(1, 1, 1) or CYAN, 0.55, 0.35)
				sparks(at, CYAN, 18, 50, 1.1)
			end)
		end
		task.delay(0.3, function()
			ring(c, r, r * 6, CYAN, 0.45)
			glowBall(c, r, r * 3.5, rgb(200, 250, 255), 0.3, 0.2)
			sparks(c, Color3.new(1, 1, 1), 50, 80, 1.6)
		end)
	end,
	-- メテオ・インフェルノ：空から 火の玉が おちて 大ばくはつ
	ultFlame = function(c, root, f, r)
		local sky = c + Vector3.new(-f * 10, 40, 0)
		local meteor = part(Vector3.new(6, 6, 6), CFrame.new(sky), ORANGE, Enum.PartType.Ball)
		local fire = Instance.new("Fire")
		fire.Size = 14
		fire.Heat = 20
		fire.Color = ORANGE
		fire.SecondaryColor = YELLOW
		fire.Parent = meteor
		TweenService:Create(meteor, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(c) }):Play()
		Debris:AddItem(meteor, 0.2)
		task.delay(0.18, function()
			glowBall(c, 4, r * 3.4, Color3.new(1, 1, 0.85), 0.25, 0)
			glowBall(c, 6, r * 4, ORANGE, 0.6, 0.25)
			ring(c, r, r * 6, ORANGE, 0.55)
			task.delay(0.08, function()
				ring(c, r, r * 7.5, RED, 0.6)
			end)
			fireBurst(c, 80, 4, 55)
			smoke(c, 20, 4)
			for i = -2, 2 do
				task.delay(math.abs(i) * 0.05, function()
					fireBurst(c + Vector3.new(i * 5, -1, 0), 14, 3, 25)
				end)
			end
		end)
	end,
	-- グラビティ・クラッシュ：ブラックホールで すいこんで、赤と青の 衝撃波
	ultMagnet = function(c, root, f, r)
		local hole = part(Vector3.new(r * 2.4, r * 2.4, r * 2.4), CFrame.new(c), rgb(20, 0, 40), Enum.PartType.Ball, Enum.Material.Glass)
		hole.Transparency = 0.15
		TweenService:Create(hole, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = Vector3.new(1, 1, 1) }):Play()
		Debris:AddItem(hole, 0.22)
		ring(c, r * 5, 1, PURPLE, 0.2, 0.2)
		for _ = 1, 8 do
			local a = math.random() * math.pi * 2
			bolt(c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 2, c, rgb(200, 160, 255), 6, 2, 0.2)
		end
		task.delay(0.2, function()
			glowBall(c, 2, r * 3, Color3.new(1, 1, 1), 0.25, 0)
			ring(c, r, r * 7, RED, 0.55)
			task.delay(0.07, function()
				ring(c, r, r * 6, BLUE, 0.55)
			end)
			task.delay(0.14, function()
				ring(c, r, r * 8, PURPLE, 0.6, 0.4)
			end)
			for _ = 1, 10 do
				local a = math.random() * math.pi * 2
				bolt(c, c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 3.2, rgb(220, 230, 255), 7, 2.4, 0.25)
			end
			sparks(c, rgb(255, 255, 255), 60, 90, 1.5)
		end)
	end,
}

function MoveFX.ult(fxName: string, c: Vector3, root: Vector3, facing: number, r: number)
	local fn = ULT[fxName]
	if fn then
		fn(c, root, facing, r)
	end
end

-- 当たった ときの タイプ別 火花
function MoveFX.hit(job: string?, pos: Vector3, heavy: boolean)
	if job == "beast" then
		claws(pos, heavy and 7 or 4.5, math.random(-50, 50), CYAN, heavy and 0.4 or 0.25, 0.18)
	elseif job == "flame" then
		fireBurst(pos, heavy and 30 or 12, heavy and 2.4 or 1.4, heavy and 35 or 20)
	elseif job == "magnet" then
		for _ = 1, heavy and 5 or 3 do
			local a = math.random() * math.pi * 2
			bolt(pos, pos + Vector3.new(math.cos(a), math.sin(a), 0) * (heavy and 6 or 3.5), rgb(220, 230, 255), 4, 1.2, 0.14)
		end
	end
end

return MoveFX
