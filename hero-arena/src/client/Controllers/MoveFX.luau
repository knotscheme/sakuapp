--!strict
-- わざごとの 見た目（タイプごとに ちがう 光・火・磁力）と 奥義の 大きな 演出。
-- 見た目だけ。当たりは サーバーが きめる。
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task -- 進化アバターの 色を ひきつぐ task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
-- かたづけ係：Debris は 1000こを こえると 古い ものから 消して しまう（派手な 奥義が とちゅうで 欠ける）ので つかわない
local Debris = {}
function Debris:AddItem(x: Instance, t: number)
	task.delay(t + 0.3, x.Destroy, x) -- 光が きえる まえに 消さない
end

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

-- crowd … いま どれくらい 部品が 出ているか（おおよそ）。こんで いる ときは のこす 長さと 細かさを へらす（スマホで おもく しない）
local crowd, crowdAt = 0, 0
local function busy(): number
	local now = Theme.real()
	crowd *= math.exp(-(now - crowdAt) / 0.5)
	crowdAt = now
	return math.clamp((crowd - 220) / 380, 0, 1) -- 0 すいている 〜 1 こんでいる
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
	p.Color = Theme.col(color)
	if shape then
		p.Shape = shape
	end
	p.Parent = folder
	Theme.keep(p)
	busy()
	crowd += 1
	return p
end

-- LINGER … 光が のこる 長さ。技の 速さは そのままで、動きは さきに おわり、色が ゆっくり きえる
local LINGER = 1.35
local function fade(p: BasePart, t: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local long = t * (LINGER - 0.75 * busy())
	goal.Transparency = nil
	if next(goal) then
		TweenService:Create(p, TweenInfo.new(t * 1.25, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	end
	TweenService:Create(p, TweenInfo.new(long, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(p, long + 0.05)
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
	em.Color = Theme.seq(opts.color or ColorSequence.new(Color3.new(1, 1, 1)))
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
	em.ZOffset = 0
	em.TimeScale = 1 / math.max(1, Theme.scale())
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
	l.Color = Theme.col(color)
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

-- 弱こうげきの スタイル名 → にている エフェクト（音・光は これを つかう）
local BASE: { [string]: string } = {
	hook = "punch", straightPow = "punch2", jabQuick = "punch", elbow = "punch2", knee = "kick",
	orbToss = "magic", orbToss2 = "magic2", starCall = "burst",
	haymaker = "punch2", backhand = "punch",
	whip = "slash", whip2 = "slash2", sweep = "kickSpin",
	stretch = "punch", stretch2 = "punch2", dropKick = "kick",
	highKick = "kick", sideKick = "kick", cycloneKick = "kickSpin",
	thrust = "punch", thrustUp = "punchUp", slideKick = "kick",
	ninjaCut = "slash", ninjaCut2 = "slash2", axeKick = "kick",
	beast1 = "slash", beast2 = "slash2", beast3 = "kickSpin", beastSide = "slash", beastUp = "slashUp", beastPounce = "dash",
	beastSpin = "spinClaw", beastSlam = "slam", beastRise = "slashUp", beastUlt = "ultBeast",
	downKick = "kick", diveSlam = "slam",
	diveClaw = "slam", diveComet = "burst", diveMagnet = "smash", diveThorn = "slam", diveRock = "slam", diveIcicle = "slam",
	diveBolt = "slam", diveSlime = "slam", diveDrill = "slam", divePlanet = "slam", diveShadow = "slam",
}
function MoveFX.base(fxName: string): string
	return BASE[fxName] or fxName
end
MoveFX._base = BASE

-- 当たりの 中心が あるわざ
function MoveFX.normal(fxName: string, c: Vector3, root: Vector3, facing: number, r: number, mv: any)
	local fn = NORMAL[fxName] or NORMAL[BASE[fxName] or ""]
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
	local pos = root.Position + Theme.back()
	ring(pos, 14, 2, color, t, 0.55)
	-- まわりから すいこむ つぶ
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local from = pos + Vector3.new(math.cos(a), math.sin(a), 0) * 9
		local s = part(Vector3.new(0.5, 0.5, 0.5), CFrame.new(from), color, Enum.PartType.Ball)
		TweenService:Create(s, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(pos), Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
		Debris:AddItem(s, t + 0.05)
	end
	local light = Instance.new("PointLight")
	light.Color = Theme.col(color)
	light.Range = 22
	light.Brightness = 5
	light.Parent = root
	Debris:AddItem(light, t + 0.6)
end

-- 奥義の まえの オーラ（時間停止の あいだ）
function MoveFX.ultAura(model: Model?, color: Color3, t: number)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local pos = root.Position + Theme.back()
	local white = Color3.new(1, 1, 1)
	-- からだが 光る
	local hl = Instance.new("Highlight")
	hl.FillColor = Theme.col(color)
	hl.OutlineColor = white
	hl.FillTransparency = 0.7
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	TweenService:Create(hl, TweenInfo.new(t + 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(hl, t + 0.6)
	-- 立ちのぼる オーラ
	local pe = Instance.new("ParticleEmitter")
	pe.Color = Theme.seq(ColorSequence.new(white, color))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.35, 0.6)
	pe.Speed = NumberRange.new(10, 18)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Rate = 140
	pe.TimeScale = 1 / math.max(1, Theme.scale())
	pe.LockedToPart = true
	pe.Parent = root
	task.delay(t, function()
		pe.Enabled = false
	end)
	Debris:AddItem(pe, t + 0.7)
	-- 足もとから はしら
	local pillar = part(Vector3.new(7, 0.5, 7), CFrame.new(pos - Vector3.new(0, 3, 0)), color, Enum.PartType.Cylinder)
	pillar.CFrame = CFrame.new(pos - Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Transparency = 0.6
	TweenService:Create(pillar, TweenInfo.new(t * 0.5, Enum.EasingStyle.Quad), { Size = Vector3.new(26, 6, 6), CFrame = CFrame.new(pos + Vector3.new(0, 8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 1 }):Play()
	Debris:AddItem(pillar, t * 0.5 + 0.05)
	-- どくどく 広がる わ
	for i = 0, 2 do
		task.delay(i * t / 3, function()
			ring(pos, 4, 16, i % 2 == 0 and color or white, t / 2.5, 0.5)
		end)
	end
	-- 火花
	for i = 0, 3 do
		task.delay(i * t / 4, function()
			sparks(pos, i % 2 == 0 and white or color, 10, 30, 0.9)
		end)
	end
	local light = Instance.new("PointLight")
	light.Color = Theme.col(color)
	light.Range = 26
	light.Brightness = 8
	light.Parent = root
	Debris:AddItem(light, t + 0.4)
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
		fire.Color = Theme.col(ORANGE)
		fire.SecondaryColor = Theme.col(YELLOW)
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

----------------------------------------------------------------- 新タイプ（エレメント）の エフェクト
local ELEM_COLOR = {
	goo = { rgb(110, 230, 60), rgb(215, 255, 110) },
	zap = { rgb(255, 230, 60), rgb(255, 255, 255) },
	vine = { rgb(80, 210, 90), rgb(255, 120, 190) },
	ice = { rgb(140, 220, 255), rgb(255, 255, 255) },
	rock = { rgb(150, 110, 80), rgb(255, 120, 30) },
	wind = { rgb(120, 255, 210), rgb(230, 255, 250) },
	cosmic = { rgb(160, 110, 255), rgb(255, 220, 120) },
	shadow = { rgb(170, 70, 255), rgb(20, 0, 40) },
}

-- とびちる かけら（いわ・こおり・ねばねば）
local function chunks(c: Vector3, n: number, size: number, color: Color3, mat: Enum.Material, spread: number, t: number, shape: Enum.PartType?, wedge: boolean?)
	for _ = 1, n do
		local d = Vector3.new((math.random() - 0.5) * 2, math.random() * 1.2 - 0.2, 0).Unit * spread * (0.5 + math.random() * 0.5)
		local sz = size * (0.6 + math.random() * 0.6)
		local p: BasePart
		if wedge then
			local w = Instance.new("WedgePart")
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CanTouch = false
			w.CastShadow = false
			w.Size = Vector3.new(sz * 0.5, sz * 1.6, sz * 0.5)
			w.CFrame = CFrame.new(c) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			w.Color = Theme.col(color)
			w.Material = mat
			w.Parent = folder
			p = w
		else
			p = part(Vector3.new(sz, sz, sz), CFrame.new(c) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), color, shape, mat)
		end
		fade(p, t, { CFrame = CFrame.new(c + d + Vector3.new(0, -spread * 0.3, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Size = p.Size * 0.3 })
	end
end

local ELEM: { [string]: (Vector3, Vector3, number, number, number) -> () } = {
	goo = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.goo[1], ELEM_COLOR.goo[2]
		chunks(c, math.floor(6 * k), 0.9 * k, A, Enum.Material.Glass, r * 1.6 * k, 0.45, Enum.PartType.Ball)
		local sp = disc(c, r * 1.2, A, 0.2)
		sp.Material = Enum.Material.Glass
		fade(sp, 0.4, { Size = Vector3.new(0.15, r * 3.2 * k, r * 3.2 * k) })
		emit(c, { color = cs(B, A), size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * k), NumberSequenceKeypoint.new(1, 0) }), speed = NumberRange.new(10, 30 * k), accel = Vector3.new(0, -40, 0) }, math.floor(14 * k))
	end,
	zap = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.zap[1], ELEM_COLOR.zap[2]
		for _ = 1, math.floor(4 * k) do
			local a = math.random() * math.pi * 2
			bolt(c, c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 2 * k, A, 5, 1.4, 0.16)
		end
		bolt(root + Vector3.new(0, 1, 0), c, B, 6, 1, 0.12)
		ring(c, r * 0.5, r * 2.6 * k, A, 0.22)
		sparks(c, A, math.floor(18 * k), 45, 0.8)
	end,
	vine = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.vine[1], ELEM_COLOR.vine[2]
		claws(c, r * 2 * k, f > 0 and -30 or 30, A, 0.35, 0.28)
		claws(c, r * 1.6 * k, f > 0 and 40 or -40, rgb(40, 150, 60), 0.28, 0.24)
		emit(c, { color = cs(A, rgb(40, 140, 50)), size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8 * k), NumberSequenceKeypoint.new(1, 0.3) }), speed = NumberRange.new(8, 25 * k), accel = Vector3.new(0, -15, 0), life = NumberRange.new(0.5, 0.9), light = 0.3 }, math.floor(16 * k))
		if k > 1 then
			ring(c, r * 0.5, r * 3 * k, B, 0.35)
		end
	end,
	ice = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.ice[1], ELEM_COLOR.ice[2]
		chunks(c, math.floor(7 * k), 0.8 * k, A, Enum.Material.Glass, r * 1.8 * k, 0.4, nil, true)
		ring(c, r * 0.5, r * 2.6 * k, A, 0.3)
		sparks(c, B, math.floor(16 * k), 30, 0.7)
		emit(c, { color = cs(B, A), size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }), speed = NumberRange.new(4, 12), life = NumberRange.new(0.6, 1), drag = 1 }, math.floor(20 * k))
	end,
	rock = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.rock[1], ELEM_COLOR.rock[2]
		chunks(c, math.floor(6 * k), 1.1 * k, A, Enum.Material.Slate, r * 1.6 * k, 0.5)
		ring(c + Vector3.new(0, -1, 0), r * 0.6, r * 3 * k, B, 0.3)
		smoke(c, math.floor(6 * k), 2 * k)
		sparks(c, B, math.floor(10 * k), 30, 0.7)
	end,
	wind = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.wind[1], ELEM_COLOR.wind[2]
		for i = 0, math.floor(2 * k) do
			task.delay(i * 0.04, function()
				local d = disc(c, r * (0.6 + i * 0.3), A, 0.4)
				d.Material = Enum.Material.ForceField
				fade(d, 0.3, { Size = Vector3.new(0.15, r * (2.6 + i) * k, r * (2.6 + i) * k) })
			end)
		end
		speedLines(c, f, B, math.floor(5 * k), 7 * k)
		claws(c, r * 1.8 * k, f > 0 and -60 or 60, B, 0.25, 0.22)
	end,
	cosmic = function(c, root, f, r, k)
		local A, B = ELEM_COLOR.cosmic[1], ELEM_COLOR.cosmic[2]
		-- 星の かけらと 小さな わく星の わ
		emit(c, { color = cs(Color3.new(1, 1, 1), A), size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * k), NumberSequenceKeypoint.new(1, 0) }), speed = NumberRange.new(10, 34 * k), life = NumberRange.new(0.3, 0.6) }, math.floor(22 * k))
		local d = disc(c, r * 0.8, rgb(30, 10, 70), 0.15)
		d.Material = Enum.Material.Glass
		fade(d, 0.35, { Size = Vector3.new(0.15, r * 2.6 * k, r * 2.6 * k) })
		ring(c, r * 0.5, r * 3 * k, A, 0.32)
		task.delay(0.05, function()
			ring(c, r * 0.4, r * 2.2 * k, B, 0.28, 0.35)
		end)
		for i = 1, math.floor(3 * k) do
			local a = i / (3 * k) * math.pi * 2
			local st = part(Vector3.new(0.5, 0.5, 0.5), CFrame.new(c), i % 2 == 0 and B or Color3.new(1, 1, 1), Enum.PartType.Ball)
			fade(st, 0.4, { CFrame = CFrame.new(c + Vector3.new(math.cos(a), math.sin(a), 0) * r * 1.8 * k), Size = Vector3.new(0.1, 0.1, 0.1) })
		end
	end,
	shadow = function(c, root, f, r, k)
		local A = ELEM_COLOR.shadow[1]
		claws(c, r * 2 * k, f > 0 and -35 or 35, rgb(40, 10, 60), 0.45, 0.3)
		claws(c, r * 1.8 * k, f > 0 and -35 or 35, A, 0.18, 0.25)
		emit(c, { texture = "rbxasset://textures/particles/smoke_main.dds", color = cs(rgb(60, 20, 90), rgb(10, 0, 20)), light = 0, size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * k), NumberSequenceKeypoint.new(1, 2.4 * k) }), transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }), speed = NumberRange.new(4, 14), life = NumberRange.new(0.4, 0.7) }, math.floor(10 * k))
		sparks(c, A, math.floor(14 * k), 35, 0.7)
	end,
}

-- 新タイプの わざ（k … 1 = ふつう、1.5 = 強い、3 = 奥義）
function MoveFX.elem(elem: string, c: Vector3, root: Vector3, facing: number, r: number, k: number)
	local fn = ELEM[elem]
	if not fn then
		ring(c, r * 0.6, r * 2.4, Color3.new(1, 1, 1), 0.2)
		return
	end
	if k >= 3 then
		-- 奥義：3 回の 大波 ＋ 光の 柱
		local A = (ELEM_COLOR[elem] or { Color3.new(1, 1, 1) })[1]
		local col = part(Vector3.new(2, r * 1.2, r * 1.2), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90)), A, Enum.PartType.Cylinder, Enum.Material.Neon)
		col.Transparency = 0.3
		fade(col, 0.5, { Size = Vector3.new(40, r * 0.2, r * 0.2) })
		glowBall(c, r * 0.6, r * 2.6, A, 0.45, 0.25)
		for i = 0, 2 do
			task.delay(i * 0.12, function()
				fn(c + Vector3.new((math.random() - 0.5) * r, (math.random() - 0.5) * r * 0.6, 0), root, facing, r * 0.8, 2.2)
			end)
		end
	else
		fn(c, root, facing, r, k)
	end
end

MoveFX.ELEM_COLOR = ELEM_COLOR

----------------------------------------------------------------- 急降下（空中 下＋必殺）
-- タイプごとに ちがう ものへ 変身して おちる。
--  build … からだに ついてくる 部品（add(部品, こしからの いち)）
--  spin … 部品ぜんたいの 回転（いち → CFrame、秒）、trail … おちる とちゅう（0.03 秒ごと）、land … 地面に ついた とき
type Add = (BasePart, CFrame) -> ()
type Dive = {
	build: (Add, number) -> (),
	spin: ((number, number) -> CFrame)?,
	trail: ((Vector3, number) -> ())?,
	land: (Vector3, number) -> (),
	snd: { any },
}

local UP = CFrame.Angles(0, 0, math.rad(90)) -- 円柱を たてに

local function wedge(size: Vector3, color: Color3, mat: Enum.Material): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = false
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = false
	w.Size = size
	w.Color = Theme.col(color)
	w.Material = mat
	w.Parent = folder
	return w
end

-- 下むきに とがった 2まいの くさび（正面から 見て 三角）。top … 上の はしの まんなか
local function spikeDown(add: Add, top: Vector3, len: number, w: number, depth: number, color: Color3, mat: Enum.Material, tr: number?)
	for _, s in { 1, -1 } do
		local p = wedge(Vector3.new(depth, len, w / 2), color, mat)
		p.Transparency = tr or 0
		-- くさびの 直角の かどを 上・まんなかへ
		local cf = CFrame.fromMatrix(top + Vector3.new(s * w / 4, -len / 2, 0), Vector3.new(0, 0, -s), Vector3.new(0, -1, 0), Vector3.new(-s, 0, 0))
		add(p, cf)
	end
end

-- 地面から はえる トゲ
local function groundSpikes(at: Vector3, n: number, gap: number, h: number, color: Color3, mat: Enum.Material, tr: number?)
	for i = -n, n do
		task.delay(math.abs(i) * 0.03, function()
			local hh = h * (1 - math.abs(i) / (n + 1) * 0.6)
			local lean = CFrame.new(at + Vector3.new(i * gap, 0, 0)) * CFrame.Angles(0, 0, math.rad(-i * 9))
			for _, s in { 1, -1 } do
				local p = wedge(Vector3.new(0.9, 0.2, 0.55), color, mat)
				p.Transparency = tr or 0
				local rot = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0, s), Vector3.new(0, 1, 0), Vector3.new(-s, 0, 0))
				p.CFrame = lean * CFrame.new(s * 0.275, 0, 0) * rot
				TweenService:Create(p, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(0.9, hh, 0.55), CFrame = lean * CFrame.new(s * 0.275, hh / 2, 0) * rot }):Play()
				task.delay(0.3, function()
					fade(p, 0.3, { CFrame = p.CFrame + Vector3.new(0, -hh * 0.5, 0) })
				end)
				Debris:AddItem(p, 1.2)
			end
		end)
	end
end

-- 地面の ひび
local function cracks(at: Vector3, n: number, len: number, color: Color3)
	for i = 1, n do
		local d = i % 2 == 0 and 1 or -1
		local x, y = 0, 0.1
		for _ = 1, 3 do
			local nx = x + d * len / 3 * (0.7 + math.random() * 0.6)
			local ny = 0.1 + math.random() * 0.7 - (i > 2 and 0.8 or 0)
			local a, b = at + Vector3.new(x, y, 1.5), at + Vector3.new(nx, ny, 1.5)
			local s = part(Vector3.new(0.3, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color)
			fade(s, 0.7, {}, Enum.EasingStyle.Quint)
			x, y = nx, ny
		end
	end
end

local DIVE: { [string]: Dive } = {
	-- ビースト：青い ツメの 車輪
	diveClaw = {
		build = function(add, f)
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				local cf = CFrame.Angles(0, 0, a) * CFrame.new(3.1, 0, 0.6) * CFrame.Angles(0, 0, math.rad(55 * -f))
				add(part(Vector3.new(0.35, 2.6, 0.35), CFrame.identity, i % 2 == 0 and CYAN or Color3.new(1, 1, 1)), cf)
			end
			local d = disc(Vector3.zero, 6.4, CYAN, 0.7)
			d.Material = Enum.Material.ForceField
			add(d, CFrame.Angles(0, math.rad(90), 0))
		end,
		spin = function(t, f)
			return CFrame.Angles(0, 0, -f * t * 28)
		end,
		trail = function(pos, f)
			claws(pos, 4, 60 * -f, CYAN, 0.22, 0.16)
		end,
		land = function(at, f)
			claws(at + Vector3.new(0, 1.5, 0), 11, 35 * f, CYAN, 0.5, 0.35)
			claws(at + Vector3.new(0, 1.5, 0), 11, -35 * f, Color3.new(1, 1, 1), 0.35, 0.3)
			ring(at, 3, 15, CYAN, 0.35)
			sparks(at, CYAN, 34, 55, 1.1)
		end,
		snd = { "claw", 0.8, "heavy", 1 },
	},
	-- フレイム：もえる すい星
	diveComet = {
		build = function(add, _f)
			local core = part(Vector3.new(5.6, 5.6, 5.6), CFrame.identity, ORANGE, Enum.PartType.Ball)
			core.Transparency = 0.45
			local fire = Instance.new("Fire")
			fire.Size = 13
			fire.Heat = 25
			fire.Color = Theme.col(ORANGE)
			fire.SecondaryColor = Theme.col(YELLOW)
			fire.Parent = core
			add(core, CFrame.new(0, -0.8, 0))
			local tip = part(Vector3.new(3.4, 3.4, 3.4), CFrame.identity, YELLOW, Enum.PartType.Ball)
			tip.Transparency = 0.25
			add(tip, CFrame.new(0, -2.4, 0))
		end,
		trail = function(pos, _f)
			fireBurst(pos + Vector3.new(0, 2, 0), 5, 2.6, 8)
		end,
		land = function(at, _f)
			glowBall(at, 4, 13, YELLOW, 0.2, 0)
			glowBall(at, 6, 17, ORANGE, 0.42, 0.3)
			ring(at, 4, 22, ORANGE, 0.45)
			fireBurst(at, 55, 3, 45)
			smoke(at, 12, 3)
			for i = -3, 3 do
				if i ~= 0 then
					task.delay(math.abs(i) * 0.05, function()
						fireBurst(at + Vector3.new(i * 2.6, 0.4, 0), 9, 2.4, 14)
					end)
				end
			end
		end,
		snd = { "fire", 0.8, "fireHit", 0.8 },
	},
	-- マグネット：足の下に 大きな U字の 磁石
	diveMagnet = {
		build = function(add, _f)
			local steel = rgb(225, 230, 240)
			add(part(Vector3.new(6.4, 1.8, 2.2), CFrame.identity, RED, nil, Enum.Material.SmoothPlastic), CFrame.new(0, -3.4, 0))
			for _, s in { 1, -1 } do
				add(part(Vector3.new(1.9, 1.8, 2.2), CFrame.identity, s > 0 and BLUE or RED, nil, Enum.Material.SmoothPlastic), CFrame.new(s * 2.25, -5, 0))
				add(part(Vector3.new(1.95, 0.9, 2.25), CFrame.identity, steel, nil, Enum.Material.Metal), CFrame.new(s * 2.25, -6.2, 0))
			end
			add(part(Vector3.new(3.2, 1.85, 2.25), CFrame.identity, BLUE, nil, Enum.Material.SmoothPlastic), CFrame.new(1.62, -3.4, 0))
		end,
		trail = function(pos, _f)
			local p = pos + Vector3.new(0, -6.4, 0.5)
			bolt(p + Vector3.new(-2.2, 0, 0), p + Vector3.new(2.2, 0, 0), rgb(220, 230, 255), 5, 1.6, 0.1)
		end,
		land = function(at, _f)
			ring(at, 3, 20, RED, 0.4)
			task.delay(0.05, function()
				ring(at, 3, 16, BLUE, 0.4)
			end)
			for i = 1, 8 do
				local a = i / 8 * math.pi
				bolt(at, at + Vector3.new(math.cos(a), math.sin(a), 0) * 9, rgb(220, 230, 255), 6, 1.6, 0.2)
			end
			sparks(at, Color3.new(1, 1, 1), 30, 55, 1)
			smoke(at, 8, 2.4)
		end,
		snd = { "magnet", 0.8, "zap", 0.8 },
	},
	-- プラント：足が 長い トゲの ツルに なって つきささる
	diveThorn = {
		build = function(add, _f)
			local dark, green = rgb(40, 130, 55), rgb(85, 200, 90)
			-- ひざから 下が ツルに（上は 太く、先は 細い）
			for i = 0, 3 do
				local w = 1.7 - i * 0.3
				local c = part(Vector3.new(1.25, w, w), CFrame.identity, i % 2 == 0 and green or dark, Enum.PartType.Cylinder, Enum.Material.Grass)
				add(c, CFrame.new(0.15 * (i % 2 == 0 and 1 or -1), -2 - i * 1.15, 0.2) * UP)
				-- 横の トゲ
				local s = i % 2 == 0 and 1 or -1
				local th = wedge(Vector3.new(0.35, 0.55, 1), rgb(255, 120, 170), Enum.Material.SmoothPlastic)
				add(th, CFrame.new(s * (w / 2 + 0.35), -2 - i * 1.15, 0.4) * CFrame.Angles(0, math.rad(90 * s), 0))
			end
			spikeDown(add, Vector3.new(0, -5.9, 0.2), 3, 1.2, 0.9, rgb(200, 255, 140), Enum.Material.SmoothPlastic)
			-- こしの まわりの 葉
			for _, s in { 1, -1 } do
				local leaf = part(Vector3.new(2.2, 0.3, 1.2), CFrame.identity, green, Enum.PartType.Block, Enum.Material.Grass)
				add(leaf, CFrame.new(s * 1.3, -1.2, 0.2) * CFrame.Angles(0, 0, math.rad(35 * s)))
			end
		end,
		trail = function(pos, _f)
			emit(pos, { color = cs(rgb(120, 230, 110), rgb(40, 140, 50)), size = NumberSequence.new(0.6, 0.2), speed = NumberRange.new(3, 9), life = NumberRange.new(0.3, 0.6), light = 0.3 }, 3)
		end,
		land = function(at, _f)
			groundSpikes(at, 4, 1.7, 5, rgb(70, 180, 80), Enum.Material.Grass)
			cracks(at, 4, 6, rgb(90, 220, 90))
			emit(at, { color = cs(rgb(255, 150, 200), rgb(90, 200, 90)), size = NumberSequence.new(1, 0.3), speed = NumberRange.new(14, 34), accel = Vector3.new(0, -30, 0), life = NumberRange.new(0.5, 0.9), light = 0.3 }, 30)
		end,
		snd = { "claw", 0.7, "heavy", 1.15 },
	},
	-- ロック：石の かたまり
	diveRock = {
		build = function(add, _f)
			local stone = rgb(135, 105, 80)
			add(part(Vector3.new(7.4, 7.4, 7.4), CFrame.identity, stone, Enum.PartType.Ball, Enum.Material.Slate), CFrame.new(0, -0.4, 0))
			-- ごつごつ
			for i = 1, 9 do
				local a = i / 9 * math.pi * 2
				local sz = 2.1 + (i % 3) * 0.55
				local c = part(Vector3.new(sz, sz, sz), CFrame.identity, i % 2 == 0 and rgb(110, 85, 65) or rgb(155, 125, 95), nil, Enum.Material.Slate)
				add(c, CFrame.new(math.cos(a) * 2.9, -0.4 + math.sin(a) * 2.9, 0.9) * CFrame.Angles(i, i * 2, i * 3))
			end
			-- マグマの ひびわれ
			for i = 1, 4 do
				local m = part(Vector3.new(2.6, 0.3, 0.3), CFrame.identity, rgb(255, 130, 40))
				add(m, CFrame.new(math.cos(i * 1.7) * 1.3, -0.4 + math.sin(i * 1.7) * 1.4, 3.5) * CFrame.Angles(0, 0, i * 0.9))
			end
		end,
		spin = function(t, f)
			return CFrame.Angles(0, 0, -f * t * 5)
		end,
		trail = function(pos, _f)
			smoke(pos + Vector3.new(0, 3, 0), 1, 2)
		end,
		land = function(at, _f)
			local up = at + Vector3.new(0, 2, 0)
			chunks(up, 16, 2.1, rgb(135, 105, 80), Enum.Material.Slate, 10, 0.75)
			ring(at, 4, 24, rgb(255, 130, 40), 0.45)
			cracks(at, 4, 11, rgb(255, 130, 40))
			smoke(at, 20, 4)
			-- めくれあがる 地面
			for _, s in { 1, -1 } do
				for i = 1, 3 do
					local p = part(Vector3.new(1.8, 0.4, 2), CFrame.new(at + Vector3.new(s * (1.5 + i * 1.8), 0, 0)), rgb(120, 95, 75), nil, Enum.Material.Slate)
					local h = 4.2 - i
					TweenService:Create(p, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Size = Vector3.new(1.8, h, 2), CFrame = CFrame.new(at + Vector3.new(s * (1.5 + i * 1.8), h * 0.35, 0)) * CFrame.Angles(0, 0, math.rad(-s * 28)) }):Play()
					task.delay(0.35, function()
						fade(p, 0.35, { CFrame = p.CFrame + Vector3.new(0, -h, 0) })
					end)
				end
			end
		end,
		snd = { "boom", 0.8, "bigBoom", 0.8 },
	},
	-- アイス：からだを つつむ 大きな つらら
	diveIcicle = {
		build = function(add, _f)
			local ice, pale = rgb(130, 215, 255), rgb(225, 248, 255)
			add(part(Vector3.new(4, 4.6, 2.6), CFrame.identity, ice, nil, Enum.Material.Glass), CFrame.new(0, 0.8, 0))
			spikeDown(add, Vector3.new(0, -1.5, 0), 6, 4, 2.6, ice, Enum.Material.Glass, 0.25)
			spikeDown(add, Vector3.new(0, -1.5, 0.3), 5, 1.4, 2.7, pale, Enum.Material.Neon, 0.3)
			for _, s in { 1, -1 } do
				spikeDown(add, Vector3.new(s * 2.4, 1.6, 0), 4, 1.5, 1.6, pale, Enum.Material.Glass, 0.15)
			end
		end,
		trail = function(pos, _f)
			emit(pos + Vector3.new(0, 2, 0), { color = cs(Color3.new(1, 1, 1), rgb(140, 220, 255)), size = NumberSequence.new(0.7, 0), speed = NumberRange.new(2, 8), life = NumberRange.new(0.3, 0.7) }, 4)
		end,
		land = function(at, _f)
			groundSpikes(at, 4, 1.8, 6, rgb(150, 225, 255), Enum.Material.Glass, 0.15)
			chunks(at + Vector3.new(0, 2, 0), 14, 1.3, rgb(170, 230, 255), Enum.Material.Glass, 9, 0.6, nil, true)
			ring(at, 3, 18, rgb(140, 220, 255), 0.4)
			sparks(at, Color3.new(1, 1, 1), 30, 40, 0.9)
		end,
		snd = { "claw", 1.3, "heavy", 1.4 },
	},
	-- ボルト：からだが いなずまに
	diveBolt = {
		build = function(add, _f)
			local g = part(Vector3.new(3.4, 7, 3.4), CFrame.identity, rgb(255, 230, 60), Enum.PartType.Ball)
			g.Material = Enum.Material.ForceField
			add(g, CFrame.identity)
			-- ジグザグの 矢
			local pts = { Vector3.new(0.6, 5.5, 0.8), Vector3.new(-1.2, 2.2, 0.8), Vector3.new(0.9, 1.4, 0.8), Vector3.new(-0.8, -2, 0.8), Vector3.new(0.7, -2.6, 0.8), Vector3.new(0, -6, 0.8) }
			for i = 1, #pts - 1 do
				local a, b = pts[i], pts[i + 1]
				add(part(Vector3.new(0.6, 0.6, (b - a).Magnitude), CFrame.identity, i % 2 == 0 and Color3.new(1, 1, 1) or rgb(255, 230, 60)), CFrame.lookAt((a + b) / 2, b))
			end
		end,
		trail = function(pos, _f)
			bolt(pos + Vector3.new(0, 7, 0.5), pos, rgb(255, 235, 90), 5, 2.4, 0.16)
		end,
		land = function(at, _f)
			-- 空から 本物の 雷
			for i = -1, 1 do
				bolt(at + Vector3.new(i * 5, 34, 0.5), at, i == 0 and Color3.new(1, 1, 1) or rgb(255, 230, 60), 9, 4, 0.28)
			end
			for _, s in { 1, -1 } do
				bolt(at + Vector3.new(0, 0.5, 1), at + Vector3.new(s * 12, 0.5, 1), rgb(255, 230, 60), 7, 1.6, 0.25)
			end
			glowBall(at, 2, 9, Color3.new(1, 1, 0.8), 0.18, 0.1)
			sparks(at, rgb(255, 230, 60), 34, 70, 1)
		end,
		snd = { "zap", 1.2, "boom", 1.3 },
	},
	-- スライム：大きな しずく（すける）
	diveSlime = {
		build = function(add, _f)
			local goo = rgb(110, 230, 60)
			local b = part(Vector3.new(7.8, 7.8, 7.8), CFrame.identity, goo, Enum.PartType.Ball, Enum.Material.Glass)
			b.Transparency = 0.35
			add(b, CFrame.new(0, -0.4, 0))
			local top = part(Vector3.new(4, 4, 4), CFrame.identity, goo, Enum.PartType.Ball, Enum.Material.Glass)
			top.Transparency = 0.35
			add(top, CFrame.new(0, 3.2, 0))
			-- つや と あわ
			local sh = part(Vector3.new(1.5, 1.5, 1.5), CFrame.identity, Color3.new(1, 1, 1), Enum.PartType.Ball)
			sh.Transparency = 0.3
			add(sh, CFrame.new(-1.9, 1.4, 3))
			for i = 1, 4 do
				local s = 0.5 + i * 0.12
				add(part(Vector3.new(s, s, s), CFrame.identity, rgb(215, 255, 110), Enum.PartType.Ball), CFrame.new(math.cos(i * 2) * 2.2, math.sin(i * 2) * 2 - 0.6, 2.6))
			end
		end,
		trail = function(pos, _f)
			emit(pos + Vector3.new(0, 4, 0), { color = cs(rgb(215, 255, 110), rgb(110, 230, 60)), size = NumberSequence.new(1, 0), speed = NumberRange.new(3, 10), life = NumberRange.new(0.3, 0.6) }, 3)
		end,
		land = function(at, _f)
			-- べちゃっと ひろがって もどる
			local p = part(Vector3.new(7, 5, 4), CFrame.new(at + Vector3.new(0, 1.5, 0)), rgb(110, 230, 60), Enum.PartType.Block, Enum.Material.Glass)
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
			p.Transparency = 0.3
			TweenService:Create(p, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Size = Vector3.new(17, 1.6, 5), CFrame = CFrame.new(at + Vector3.new(0, 0.5, 0)) }):Play()
			task.delay(0.16, function()
				fade(p, 0.45, { Size = Vector3.new(9, 2.4, 4) })
			end)
			chunks(at + Vector3.new(0, 1, 0), 12, 1.3, rgb(110, 230, 60), Enum.Material.Glass, 9, 0.6, Enum.PartType.Ball)
			chunks(at + Vector3.new(0, 1, 0), 6, 0.9, rgb(215, 255, 110), Enum.Material.Glass, 8, 0.6, Enum.PartType.Ball)
			ring(at, 3, 16, rgb(110, 230, 60), 0.35)
		end,
		snd = { "punchSwing", 0.7, "pop", 0.6 },
	},
	-- ウインド：下へ とがった 竜巻の ドリル
	diveDrill = {
		build = function(add, _f)
			for i = 0, 6 do
				local d = 6.6 - i * 0.95
				local c = part(Vector3.new(0.7, d, d), CFrame.identity, i % 2 == 0 and rgb(120, 255, 210) or Color3.new(1, 1, 1), Enum.PartType.Cylinder)
				c.Material = Enum.Material.ForceField
				add(c, CFrame.new(math.sin(i * 1.3) * 0.35, 2.4 - i * 1.25, 0) * CFrame.Angles(0, 0, math.rad(8 * (i % 2 == 0 and 1 or -1))) * UP)
				-- まわる すじ
				local a = i * 1.1
				add(part(Vector3.new(0.3, 0.3, d * 0.7), CFrame.identity, rgb(230, 255, 250)), CFrame.new(0, 2.4 - i * 1.25, 0) * CFrame.Angles(0, a, 0) * CFrame.new(d / 2, 0, 0))
			end
		end,
		spin = function(t, _f)
			return CFrame.Angles(0, t * 34, 0)
		end,
		trail = function(pos, _f)
			ring(pos + Vector3.new(0, 2.5, 0), 3, 6.5, rgb(200, 255, 240), 0.22, 0.6)
		end,
		land = function(at, f)
			for i = 0, 3 do
				task.delay(i * 0.05, function()
					local c = part(Vector3.new(0.8, 3, 3), CFrame.new(at + Vector3.new(0, 0.6 + i * 1.6, 0)) * UP, rgb(120, 255, 210), Enum.PartType.Cylinder)
					c.Material = Enum.Material.ForceField
					fade(c, 0.45, { Size = Vector3.new(0.8, 12 + i * 3, 12 + i * 3) })
				end)
			end
			speedLines(at + Vector3.new(3, 2, 0), -1, rgb(230, 255, 250), 6, 9)
			speedLines(at + Vector3.new(-3, 2, 0), 1, rgb(230, 255, 250), 6, 9)
			smoke(at, 6, 2)
		end,
		snd = { "swing", 0.8, "boom", 1.4 },
	},
	-- ギャラクシー：わっかの ある わく星
	divePlanet = {
		build = function(add, _f)
			add(part(Vector3.new(6, 6, 6), CFrame.identity, rgb(120, 80, 230), Enum.PartType.Ball, Enum.Material.Marble), CFrame.new(0, -5.8, 0))
			-- もようの おび
			for i = -1, 1 do
				local d = i == 0 and 6.1 or 5.3
				add(part(Vector3.new(0.5, d, d), CFrame.identity, i == 0 and rgb(255, 190, 120) or rgb(180, 140, 255), Enum.PartType.Cylinder, Enum.Material.Marble), CFrame.new(0, -5.8 + i * 1.5, 0) * UP)
			end
			local rg = part(Vector3.new(0.25, 10, 10), CFrame.identity, rgb(255, 220, 120), Enum.PartType.Cylinder)
			rg.Transparency = 0.45
			add(rg, CFrame.new(0, -5.8, 0) * CFrame.Angles(math.rad(18), 0, math.rad(14)) * UP)
		end,
		trail = function(pos, _f)
			emit(pos + Vector3.new(0, -3, 1), { color = cs(Color3.new(1, 1, 1), rgb(160, 110, 255)), size = NumberSequence.new(1, 0), speed = NumberRange.new(4, 14), life = NumberRange.new(0.3, 0.7) }, 5)
		end,
		land = function(at, _f)
			local c = at + Vector3.new(0, 2, 0)
			local hole = part(Vector3.new(9, 9, 9), CFrame.new(c), rgb(25, 5, 60), Enum.PartType.Ball, Enum.Material.Glass)
			fade(hole, 0.4, { Size = Vector3.new(1, 1, 1) })
			chunks(c, 12, 1.8, rgb(120, 80, 230), Enum.Material.Marble, 11, 0.7)
			ring(c, 3, 22, rgb(160, 110, 255), 0.45)
			task.delay(0.06, function()
				ring(c, 3, 16, rgb(255, 220, 120), 0.4)
			end)
			sparks(c, rgb(255, 220, 120), 40, 60, 1.2)
		end,
		snd = { "magnet", 0.6, "bigBoom", 1.1 },
	},
	-- シャドウ：影の 刃。通った ところに 分身が のこる
	diveShadow = {
		build = function(add, _f)
			local ink, vio = rgb(35, 10, 60), rgb(170, 70, 255)
			spikeDown(add, Vector3.new(0, -1.2, 0.9), 6, 2, 0.5, vio, Enum.Material.Neon)
			spikeDown(add, Vector3.new(0, -1.4, 1.2), 5, 1.1, 0.5, ink, Enum.Material.SmoothPlastic)
			for _, s in { 1, -1 } do
				-- 後ろへ なびく 影
				add(part(Vector3.new(0.5, 5, 0.4), CFrame.identity, ink, nil, Enum.Material.SmoothPlastic), CFrame.new(s * 1.3, 2.6, 0) * CFrame.Angles(0, 0, math.rad(-10 * s)))
				add(part(Vector3.new(0.2, 4, 0.3), CFrame.identity, vio), CFrame.new(s * 1.7, 2.2, 0.2) * CFrame.Angles(0, 0, math.rad(-12 * s)))
			end
		end,
		trail = function(pos, _f)
			emit(pos, { texture = "rbxasset://textures/particles/smoke_main.dds", color = cs(rgb(70, 25, 110), rgb(10, 0, 20)), light = 0, size = NumberSequence.new(1.8, 3), transparency = NumberSequence.new(0.2, 1), speed = NumberRange.new(1, 5), life = NumberRange.new(0.3, 0.5) }, 3)
		end,
		land = function(at, _f)
			-- 影の 水たまりから 刃が つき出す
			local pool = part(Vector3.new(0.2, 4, 4), CFrame.new(at) * UP, rgb(20, 0, 40), Enum.PartType.Cylinder, Enum.Material.SmoothPlastic)
			fade(pool, 0.7, { Size = Vector3.new(0.2, 18, 18) }, Enum.EasingStyle.Quint)
			groundSpikes(at, 3, 2.3, 6.5, rgb(120, 40, 200), Enum.Material.Neon)
			sparks(at, rgb(170, 70, 255), 26, 45, 0.9)
		end,
		snd = { "claw", 1.1, "claw", 0.6 },
	},
}
MoveFX.DIVE = DIVE

-- 変身して おちる。startup … ためる 時間、active … 当たりの 時間。onLand … 地面に ついた とき（1回）
-- もどり値は とちゅうで やめる 関数
function MoveFX.dive(name: string, model: Model, facing: number, startup: number, active: number, onLand: ((Vector3) -> ())?): (() -> ())?
	local d = DIVE[name]
	local root0 = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not d or not root0 then
		return nil
	end
	local pieces: { { p: BasePart, off: CFrame, size: Vector3 } } = {}
	d.build(function(p, off)
		table.insert(pieces, { p = p, off = off, size = p.Size })
	end, facing)
	local t0 = os.clock()
	local lastTrail = 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, folder }
	params.RespectCanCollide = true
	local conn: RBXScriptConnection
	local done = false
	local function finish(quick: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		for _, q in pieces do
			for _, e in q.p:GetChildren() do
				if e:IsA("Fire") then
					e.Enabled = false
				end
			end
			if quick then
				q.p:Destroy()
			else
				fade(q.p, 0.18, { Size = q.p.Size * 0.4 })
			end
		end
	end
	local function step()
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local t = os.clock() - t0
		if not root or not model.Parent then
			finish(true)
			return
		end
		if t > startup + active + 0.45 then
			finish(false)
			return
		end
		local pos = root.Position
		-- ためで ぐんと 大きく なる
		local k = math.clamp(t / math.max(0.05, startup), 0.05, 1)
		k = 1 - (1 - k) ^ 3
		local base = CFrame.new(pos) * (d.spin and d.spin(t, facing) or CFrame.identity)
		for _, q in pieces do
			q.p.Size = q.size * k
			q.p.CFrame = base * CFrame.new(q.off.Position * k) * q.off.Rotation
		end
		if t < startup then
			return
		end
		if d.trail and t - lastTrail > 0.03 then
			lastTrail = t
			d.trail(pos, facing)
		end
		-- 地面（ほかの 人の 体は 地面に かぞえない）
		for _ = 1, 4 do
			local hitG = workspace:Raycast(pos, Vector3.new(0, -3.8, 0), params)
			if not hitG then
				break
			end
			local m = hitG.Instance:FindFirstAncestorOfClass("Model")
			if m and m:FindFirstChildOfClass("Humanoid") then
				params:AddToFilter(m)
			else
				finish(true)
				local at = hitG.Position + Vector3.new(0, 0.3, 0)
				d.land(at, facing)
				if onLand then
					onLand(at)
				end
				break
			end
		end
	end
	conn = game:GetService("RunService").Heartbeat:Connect(Theme.bind(function()
		local ok, err = pcall(step)
		if not ok then
			finish(true)
			warn("[DiveFX] " .. tostring(err))
		end
	end))
	step()
	return function()
		finish(false)
	end
end

----------------------------------------------------------------- 作りこんだ エフェクト（ビースト）
local WHITE = Color3.new(1, 1, 1)
local DEEP = rgb(30, 90, 255)

-- 三日月の 斬撃：a0 → a1（度）へ いっきに 走って、はしから 細く きえる
--  rx, ry … だ円の 大きさ、tilt … かたむき、w … いちばん 太い ところ
local function crescent(c: Vector3, rx: number, ry: number, tilt: number, a0: number, a1: number, w: number, color: Color3, sweep: number, t: number, coreCol: Color3?)
	local N = math.clamp(math.floor(math.max(rx, ry) * math.abs(a1 - a0) / 55), 12, 22)
	N = math.floor(N * (1 - 0.45 * busy()))
	local rot = CFrame.new(c) * CFrame.Angles(0, 0, math.rad(tilt))
	local function at(u: number): Vector3
		local a = math.rad(a0 + (a1 - a0) * u)
		return (rot * CFrame.new(math.cos(a) * rx, math.sin(a) * ry, 0)).Position
	end
	for i = 0, N - 1 do
		task.delay(sweep * i / N, function()
			local p0, p1 = at(i / N), at((i + 1) / N)
			local d = p1 - p0
			local cf = CFrame.new((p0 + p1) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X))
			local u = (i + 0.5) / N
			local fat = math.max(0.06, w * math.sin(math.pi * u ^ 1.35))
			local len = d.Magnitude * 1.18
			local life = t * (0.55 + 0.45 * u)
			local glow = part(Vector3.new(len, fat, 0.12), cf, color)
			glow.Transparency = 0.35
			fade(glow, life, { Size = Vector3.new(len, fat * 0.15, 0.12) }, Enum.EasingStyle.Cubic)
			local core = part(Vector3.new(len, fat * 0.42, 0.16), cf + Vector3.new(0, 0, 0.1), coreCol or WHITE)
			fade(core, life * 0.75, { Size = Vector3.new(len, 0.02, 0.16) }, Enum.EasingStyle.Cubic)
		end)
	end
end

-- 3本ツメの 斬撃（まんなかが 大きく、外がわは 少し おくれる）
local function clawArc(c: Vector3, r: number, tilt: number, a0: number, a1: number, w: number, sweep: number, t: number, ratio: number?)
	local y = ratio or 0.62
	crescent(c, r, r * y, tilt, a0, a1, w, CYAN, sweep, t)
	task.delay(0.016, function()
		crescent(c, r * 0.76, r * 0.76 * y, tilt, a0 + (a1 - a0) * 0.06, a1 - (a1 - a0) * 0.1, w * 0.62, CYAN, sweep, t * 0.85)
		crescent(c, r * 1.22, r * 1.22 * y, tilt, a0 + (a1 - a0) * 0.12, a1 - (a1 - a0) * 0.06, w * 0.5, DEEP, sweep, t * 0.9)
	end)
end

-- 手足に ついてくる 光の おび
local function limbTrail(model: Model?, limb: string, half: number, tip: Vector3, color: Color3, dur: number, life: number, wait: number?, deep: Color3?)
	local p = model and model:FindFirstChild(limb) :: BasePart?
	if not p then
		return
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position = tip + Vector3.new(half, 0, 0)
	a1.Position = tip - Vector3.new(half, 0, 0)
	a0.Name, a1.Name = "HA_TrailA", "HA_TrailB"
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Color = Theme.seq(ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.3, color), ColorSequenceKeypoint.new(1, deep or DEEP) }))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	tr.LightEmission = 1
	life *= 2.2 -- 軌跡を 長めに のこす
	tr.Lifetime = life * Theme.scale()
	tr.MinLength = 0.05
	tr.FaceCamera = false
	-- ふりかぶりでは 出さない（ふる しゅんかんから）
	tr.Enabled = false
	tr.Parent = p
	task.delay(wait or 0, function()
		tr.Enabled = true
	end)
	task.delay(dur, function()
		tr.Enabled = false
	end)
	Debris:AddItem(tr, dur + life + 0.05)
	Debris:AddItem(a0, dur + life + 0.05)
	Debris:AddItem(a1, dur + life + 0.05)
end

-- 足もとの 地面（なければ nil）
local function floorAt(pos: Vector3, model: Model?): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = model and { model, folder } or { folder }
	params.RespectCanCollide = true
	-- エフェクトは 奥へ ずらして いるので、足場は 本人の いる 面で しらべて、奥ゆきだけ もどす
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local off = Vector3.zero
	if root then
		local n = Theme.back(1)
		off = n * (pos - root.Position):Dot(n)
	end
	-- 足もとに いる ほかの 人の 体は 床に しない（土けむりが 頭の 高さに 出て しまう）
	for _ = 1, 4 do
		local h = workspace:Raycast(pos - off, Vector3.new(0, -4.6, 0), params)
		local who = h and h.Instance:FindFirstAncestorOfClass("Model")
		if who and who:FindFirstChildOfClass("Humanoid") then
			params:AddToFilter(who)
		else
			return h and h.Position + off or nil
		end
	end
	return nil
end

-- 土けむり：dir の むきへ 低く 流れる
local function dust(g: Vector3?, dir: number, n: number, size: number)
	if not g then
		return
	end
	for _ = 1, math.ceil(n * 0.6) do
		local s = size * (0.6 + math.random() * 0.7)
		local p = part(Vector3.new(s, s, s), CFrame.new(g + Vector3.new((math.random() - 0.5) * 1.6, s * 0.3, 0.4 + math.random())), rgb(214, 206, 194), Enum.PartType.Ball, Enum.Material.SmoothPlastic)
		p.Transparency = 0.68
		local go = Vector3.new(dir * (1.5 + math.random() * 3.4) + (math.random() - 0.5) * 2, 0.4 + math.random() * 1.3, 0)
		fade(p, 0.28 + math.random() * 0.25, { CFrame = p.CFrame + go, Size = p.Size * 1.9 }, Enum.EasingStyle.Quart)
	end
end

-- 細い 光の 輪（中は すける ので キャラを かくさない）
local function halo(c: Vector3, d0: number, d1: number, color: Color3, t: number)
	local N = 18
	local w = math.clamp(d1 * 0.035, 0.08, 0.3)
	for i = 1, N do
		local a = i / N * math.pi * 2
		local v = Vector3.new(math.cos(a), math.sin(a), 0)
		local rot = CFrame.Angles(0, 0, a + math.pi / 2)
		local s = part(Vector3.new(d0 * math.pi / N, w, 0.1), CFrame.new(c + v * d0 / 2) * rot, color)
		s.Transparency = 0.1
		fade(s, t, { CFrame = CFrame.new(c + v * d1 / 2) * rot, Size = Vector3.new(d1 * math.pi / N * 1.05, 0.02, 0.1) }, Enum.EasingStyle.Quart)
	end
end

-- 当たりの ほし：するどい 光の トゲが いっきに ひらく。dir の むきは 長い
local function impactStar(c: Vector3, size: number, color: Color3, dir: Vector3?, bare: boolean?)
	local base = dir and math.atan2(dir.Y, dir.X) or math.random() * math.pi
	for i = 0, 8 do
		local a = base + i / 9 * math.pi * 2 + (math.random() - 0.5) * 0.25
		local len = size * (i == 0 and 2.1 or (0.7 + math.random() * 0.6))
		local v = Vector3.new(math.cos(a), math.sin(a), 0)
		local w = size * (i == 0 and 0.2 or 0.11)
		local s = part(Vector3.new(len * 0.3, w, 0.15), CFrame.new(c + v * len * 0.2 + Vector3.new(0, 0, 1.4)) * CFrame.Angles(0, 0, a), i % 2 == 0 and WHITE or color)
		fade(s, 0.2, { Size = Vector3.new(len, 0.02, 0.15), CFrame = CFrame.new(c + v * len * 0.85 + Vector3.new(0, 0, 1.4)) * CFrame.Angles(0, 0, a) }, Enum.EasingStyle.Quint)
	end
	local fl = disc(c + Vector3.new(0, 0, 1.3), size * 0.75, WHITE, 0)
	fade(fl, 0.09, { Size = Vector3.new(0.15, size * 0.2, size * 0.2) })
	if not bare then
		halo(c + Vector3.new(0, 0, 1.2), size * 0.5, size * 2.6, color, 0.26)
	end
end

-- 地面を 走る 3本の さけめ
local function fissure(g: Vector3, f: number, len: number)
	for lane = -1, 1 do
		local x, y = 0.6, 0
		for i = 1, 6 do
			local nx = x + len / 6
			local ny = (math.random() - 0.5) * 0.5
			local a, b = g + Vector3.new(f * x, 0.15 + y, 1 + lane * 1.5), g + Vector3.new(f * nx, 0.15 + ny, 1 + lane * 1.5)
			local u = i / 6
			task.delay(i * 0.014, function()
				local s = part(Vector3.new(0.5 * (1.15 - u), 0.5 * (1.15 - u), (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), lane == 0 and WHITE or CYAN)
				fade(s, 0.55, { Size = Vector3.new(0.04, 0.04, s.Size.Z) }, Enum.EasingStyle.Quint)
				if lane == 0 then
					-- めくれあがる 岩と 光の 柱
					local h = (2.6 - u * 1.5) * (0.8 + math.random() * 0.5)
					for _ = 1, 2 do
						local rh = h * (0.5 + math.random() * 0.8)
						local wd = 0.5 + math.random() * 0.9
						local g0 = 90 + math.random(0, 34)
						local at = b + Vector3.new((math.random() - 0.5) * 1.6, 0, -0.4 - math.random() * 1.8)
						local cf = CFrame.new(at + Vector3.new(0, rh * 0.3, 0)) * CFrame.Angles(math.rad(math.random(-14, 14)), math.random() * math.pi * 2, 0) * CFrame.Angles(0, 0, math.rad(math.random(-24, 24)))
						local rk = wedge(Vector3.new(wd, rh * 0.2, wd * 1.3), rgb(g0, g0 + 8, g0 + 24), Enum.Material.Slate)
						rk.CFrame = cf - Vector3.new(0, rh * 0.5, 0)
						TweenService:Create(rk, TweenInfo.new(0.09, Enum.EasingStyle.Back), { Size = Vector3.new(wd, rh, wd * 1.3), CFrame = cf }):Play()
						task.delay(0.3 + math.random() * 0.15, function()
							fade(rk :: any, 0.25, { CFrame = cf - Vector3.new(0, rh, 0) })
						end)
						Debris:AddItem(rk, 1.2)
					end
					local col = part(Vector3.new(0.35, h, 0.3), CFrame.new(b + Vector3.new(0, h / 2, 0)), CYAN)
					fade(col, 0.3, { Size = Vector3.new(0.04, h * 2.2, 0.3), CFrame = CFrame.new(b + Vector3.new(0, h, 0)) })
				end
			end)
			x, y = nx, ny
		end
	end
end

local HAND = Vector3.new(0, -0.35, -1.5)
local FOOT = Vector3.new(0, 0, -0.5)
local GHOST = rgb(70, 170, 255)

-- pre … ふりかぶりの はじめ、hit … 当たりが 出る しゅんかん（c … 当たりの 中心、b … 体の いち）
type Rich = { pre: ((Model?, Vector3, number, any) -> ())?, hit: (Model?, Vector3, Vector3, number, number, any) -> () }
local RICH: { [string]: Rich } = {
	beast1 = {
		pre = function(m, _b, _f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.06, 0.14, mv.Startup * 0.8)
		end,
		hit = function(m, c, b, f, r, _mv)
			clawArc(c + Vector3.new(-f * 0.9, 0.2, 0.4), r * 1.35, -28 * f, f > 0 and 112 or 68, f > 0 and -72 or 252, 0.8, 0.05, 0.2)
			dust(floorAt(b, m), -f, 4, 0.7)
		end,
	},
	beast2 = {
		pre = function(m, _b, _f, mv)
			limbTrail(m, "LeftHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.06, 0.14, mv.Startup * 0.8)
		end,
		hit = function(m, c, b, f, r, _mv)
			clawArc(c + Vector3.new(-f * 0.9, 0.3, 0.4), r * 1.4, 26 * f, f > 0 and -84 or 264, f > 0 and 100 or 80, 0.85, 0.05, 0.2)
			dust(floorAt(b, m), -f, 4, 0.7)
		end,
	},
	beast3 = {
		pre = function(m, b, f, mv)
			limbTrail(m, "RightFoot", 0.3, FOOT, CYAN, mv.Startup + mv.Active + 0.12, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), -f, 6, 0.8)
		end,
		hit = function(_m, c, b, f, r, _mv)
			-- 体の まわりを 回る 大きな わ（つぶれた だ円）
			crescent(b + Vector3.new(f * 1, 0.9, 0.4), r * 1.75, r * 0.5, 8 * f, f > 0 and -200 or 380, f > 0 and 20 or 160, 0.95, CYAN, 0.07, 0.26)
			crescent(b + Vector3.new(f * 1, 0.9, 0.3), r * 2.05, r * 0.66, 8 * f, f > 0 and -190 or 370, f > 0 and 10 or 170, 0.45, DEEP, 0.08, 0.3)
			sparks(c, CYAN, 16, 40, 0.8)
		end,
	},
	beastSide = {
		pre = function(m, b, f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.12, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), f, 4, 0.6)
			-- ためる ツメに 光が あつまる
			local h = m and m:FindFirstChild("RightHand") :: BasePart?
			for i = 1, 6 do
				task.delay(i * mv.Startup * 0.11, function()
					if not h then
						return
					end
					local a = math.random() * math.pi * 2
					local to = h.Position
					local s = part(Vector3.new(1.4, 0.1, 0.1), CFrame.new(to + Vector3.new(math.cos(a), math.sin(a), 0) * 2.6) * CFrame.Angles(0, 0, a), i % 2 == 0 and WHITE or CYAN)
					fade(s, 0.1, { CFrame = CFrame.new(to) * CFrame.Angles(0, 0, a), Size = Vector3.new(0.2, 0.05, 0.05) })
				end)
			end
		end,
		hit = function(m, c, b, f, r, _mv)
			MoveFX.afterimage(m, GHOST, Vector3.new(-f * 1.4, 0, -0.4), 0.22, 0.6)
			clawArc(c + Vector3.new(-f * 1, 0.4, 0.5), r * 1.4, -32 * f, f > 0 and 124 or 56, f > 0 and -84 or 264, 1.5, 0.06, 0.34)
			speedLines(b, f, CYAN, 6, 11)
			local g = floorAt(b, m)
			dust(g, -f, 9, 1)
			sparks(c, CYAN, 26, 50, 1)
		end,
	},
	beastUp = {
		pre = function(m, _b, _f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.08, 0.14, mv.Startup * 0.8)
		end,
		hit = function(m, _c, b, f, r, _mv)
			clawArc(b + Vector3.new(f * 0.2, 1.8, 0.5), r * 1.35, 90, f > 0 and -120 or 120, f > 0 and 70 or -70, 1.05, 0.06, 0.28, 0.75)
			dust(floorAt(b, m), 0, 8, 0.8)
		end,
	},
	beastPounce = {
		pre = function(m, b, f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.1, 0.14, mv.Startup * 0.8)
			limbTrail(m, "LeftHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.1, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), -f, 5, 0.6)
		end,
		hit = function(m, _c, b, f, r, mv)
			-- けった 地面の 輪
			local back = b - Vector3.new(f * 2, 0, 0)
			local g = floorAt(back, m)
			dust(g, -f, 12, 1.1)
			for i = 0, 2 do
				local x = part(Vector3.new(0.2, 2.4, 2.4), CFrame.new(back + Vector3.new(f * i * 1.3, -0.2, 0)) * CFrame.Angles(0, math.rad(24 * f), 0), WHITE, Enum.PartType.Cylinder)
				x.Material = Enum.Material.ForceField
				fade(x, 0.24 + i * 0.05, { Size = Vector3.new(0.2, 7 - i * 1.4, 7 - i * 1.4) }, Enum.EasingStyle.Quint)
			end
			speedLines(b, f, CYAN, 8, 12)
			for i = 0, 2 do
				task.delay(i * 0.045, function()
					MoveFX.afterimage(m, GHOST, Vector3.new(-f * 0.8, 0, -0.4), 0.22, 0.62)
				end)
			end
			-- とどいた ところで 両手を とじる（X の 斬撃）
			task.delay(mv.Active * 0.55, function()
				local rt = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
				local p = (rt and rt.Position + Theme.back() or b) + Vector3.new(f * 3, 0.4, 0.6)
				crescent(p, r * 1.2, r * 0.45, -42 * f, f > 0 and 160 or 20, f > 0 and 0 or 180, 0.8, CYAN, 0.04, 0.22)
				crescent(p, r * 1.2, r * 0.45, 42 * f, f > 0 and -160 or -20, f > 0 and 0 or -180, 0.8, CYAN, 0.04, 0.22)
			end)
		end,
	},
	beastSpin = {
		pre = function(m, b, _f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.1, 0.14, mv.Startup * 0.8)
			limbTrail(m, "LeftHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.1, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), 0, 6, 0.7)
		end,
		hit = function(m, _c, b, f, r, mv)
			for i = 0, 3 do
				task.delay(i * mv.Active / 4, function()
					local rt = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
					local p = (rt and rt.Position + Theme.back() or b) + Vector3.new(f * 0.8, 0.2 + i * 0.5, 0.4)
					local s = i % 2 == 0
					crescent(p, r * (1.25 + i * 0.12), r * 0.36, s and 9 or -9, s and 200 or -20, s and -20 or 200, 0.85, CYAN, 0.045, 0.2)
					crescent(p, r * (1.5 + i * 0.12), r * 0.46, s and -6 or 6, s and 190 or -10, s and -10 or 190, 0.35, DEEP, 0.05, 0.22)
					dust(floorAt(p, m), s and 1 or -1, 3, 0.8)
				end)
			end
			sparks(b, CYAN, 22, 45, 0.9)
		end,
	},
	beastSlam = {
		pre = function(m, b, _f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.05, 0.14, mv.Startup * 0.8)
			limbTrail(m, "LeftHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.05, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), 0, 8, 0.8)
		end,
		hit = function(m, c, b, f, r, _mv)
			-- 落ちてくる ツメの 光
			crescent(b + Vector3.new(f * 0.6, 0.8, 0.5), r * 1.1, r * 1.1, 0, f > 0 and 110 or 70, f > 0 and -40 or 220, 1.3, CYAN, 0.045, 0.3)
			task.delay(0.045, function()
				local g = floorAt(b + Vector3.new(f * 1.5, 0, 0), m)
				if not g then
					sparks(c, CYAN, 30, 50, 1)
					return
				end
				local at = g + Vector3.new(f * 1.2, 0, 0)
				fissure(at, f, 9)
				impactStar(at + Vector3.new(0, 0.6, 0), 3.2, CYAN, Vector3.new(f * 0.3, 1, 0))
				dust(g, 1, 9, 1.3)
				dust(g, -1, 9, 1.3)
				chunks(at + Vector3.new(0, 0.6, 0), 9, 0.7, rgb(110, 118, 134), Enum.Material.Slate, 7, 0.6)
			end)
		end,
	},
	beastRise = {
		pre = function(m, b, _f, mv)
			limbTrail(m, "RightHand", 0.26, HAND, CYAN, mv.Startup + mv.Active + 0.1, 0.14, mv.Startup * 0.8)
			dust(floorAt(b, m), 0, 12, 1)
		end,
		hit = function(m, _c, b, f, r, mv)
			halo(b - Vector3.new(0, 2.2, 0), 2, 9, WHITE, 0.25)
			for i = 0, 4 do
				task.delay(i * mv.Active / 5, function()
					local rt = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
					local p = (rt and rt.Position + Theme.back() or b) + Vector3.new(0, 0.6, 0.4)
					local s = i % 2 == 0
					crescent(p, r * (0.95 - i * 0.08), r * 0.3, 16 * f, s and 200 or -20, s and -20 or 200, 0.6, CYAN, 0.04, 0.22)
				end)
			end
		end,
	},
}
MoveFX.RICH = RICH

-- 奥義の はじまり：ほえる（光を すいこんで → 声の 波が 3つ ひろがる）
function MoveFX.roar(m: Model?, f: number, t: number)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local p = root.Position + Theme.back()
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2 + math.random() * 0.3
		local v = Vector3.new(math.cos(a), math.sin(a), 0)
		local rot = CFrame.Angles(0, 0, a)
		local s = part(Vector3.new(2.4, 0.14, 0.12), CFrame.new(p + v * (7 + math.random() * 3)) * rot, i % 3 == 0 and WHITE or CYAN)
		s.Transparency = 0.4
		TweenService:Create(s, TweenInfo.new(t * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(p + v * 0.8) * rot, Size = Vector3.new(0.3, 0.05, 0.12) }):Play()
		Debris:AddItem(s, t * 0.55)
	end
	task.delay(t * 0.6, function()
		p = root.Position + Theme.back()
		local g = floorAt(p, m)
		for i = 0, 2 do
			task.delay(i * 0.05, function()
				halo(p + Vector3.new(f * 1.2, 1.2, 0.6), 1.5, 10 - i * 2, i == 0 and WHITE or CYAN, 0.3)
			end)
		end
		dust(g, 1, 7, 1)
		dust(g, -1, 7, 1)
		if g then
			chunks(g + Vector3.new(0, 0.4, 0), 7, 0.45, rgb(110, 118, 134), Enum.Material.Slate, 5, 0.5)
		end
	end)
	local light = Instance.new("PointLight")
	light.Color = Theme.col(CYAN)
	light.Range = 22
	light.Brightness = 5
	light.Parent = root
	Debris:AddItem(light, t + 0.6)
end

-- 奥義の しめ：画面を さく 大きな X
function MoveFX.beastFinish(m: Model?, c: Vector3, b: Vector3, f: number, r: number)
	MoveFX.afterimage(m, GHOST, Vector3.new(-f * 3, 0, -0.5), 0.35, 0.72)
	clawArc(c + Vector3.new(-f * 1, 0, 0.8), r * 1.25, -38 * f, f > 0 and 130 or 50, f > 0 and -90 or 270, 2.2, 0.06, 0.5, 0.42)
	task.delay(0.07, function()
		clawArc(c + Vector3.new(-f * 1, 0, 0.9), r * 1.25, 38 * f, f > 0 and -130 or 310, f > 0 and 90 or 90, 2.2, 0.06, 0.5, 0.42)
	end)
	task.delay(0.13, function()
		impactStar(c, r * 1.2, CYAN, Vector3.new(f, 0.4, 0))
		halo(c, r * 0.6, r * 3, WHITE, 0.3)
		halo(c, r * 0.5, r * 3.8, CYAN, 0.45)
		sparks(c, WHITE, 50, 85, 1.5)
		local g = floorAt(b, m)
		if g then
			fissure(g, f, 14)
			dust(g, -f, 14, 1.4)
			dust(g, f, 10, 1.4)
		end
	end)
	speedLines(b, f, CYAN, 12, 20)
end

-- 影の 分身（その しゅんかんの すがたを 黒むらさきで のこし、すこし ずらして きえる）
function MoveFX.afterimage(model: Model?, color: Color3, offset: Vector3, t: number, alpha: number?)
	if not model then
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 0.9 and d.Size.Magnitude < 6 then
			if d:IsA("MeshPart") and d:GetAttribute("Part") then
				-- 3D コスチューム：おなじ 形の 残像（光る もようは いらない）
				if d.Material ~= Enum.Material.Neon and d.Name ~= "HA_Orbit" then
					local g = d:Clone()
					g:ClearAllChildren()
					g.TextureID = ""
					g.Material = Enum.Material.Neon
					g.Color = Theme.col(color)
					g.Anchored = true
					g.Transparency = alpha or 0.45
					g.CFrame += Theme.back(1.6) -- からだに かぶせない
					g.Parent = folder
					Theme.keep(g)
					fade(g, t, { CFrame = d.CFrame + offset + Theme.back(1.6) })
				end
				continue
			end
			local p = part(d.Size, d.CFrame + Theme.back(1.6), color, nil, Enum.Material.Neon)
			if d:IsA("Part") then
				p.Shape = d.Shape
			end
			p.Transparency = alpha or 0.45
			fade(p, t, { CFrame = d.CFrame + offset + Theme.back(1.6) })
		end
	end
end

-- 当たった ときの タイプ別 火花
function MoveFX.hit(job: string?, pos: Vector3, heavy: boolean, dir: Vector3?)
	if job == "beast" then
		impactStar(pos, heavy and 3.4 or 1.9, CYAN, dir)
		-- 飛ぶ むきへ 抜ける 光の すじ
		if dir then
			for _ = 1, heavy and 7 or 3 do
				local a = math.atan2(dir.Y, dir.X) + (math.random() - 0.5) * 0.7
				local v = Vector3.new(math.cos(a), math.sin(a), 0)
				local l = (heavy and 4 or 2.2) * (0.6 + math.random() * 0.8)
				local s = part(Vector3.new(l, 0.16, 0.12), CFrame.new(pos + v * l * 0.4 + Vector3.new(0, 0, 1.2)) * CFrame.Angles(0, 0, a), math.random() < 0.5 and WHITE or CYAN)
				fade(s, 0.24, { CFrame = CFrame.new(pos + v * l * 2.4 + Vector3.new(0, 0, 1.2)) * CFrame.Angles(0, 0, a), Size = Vector3.new(l * 0.3, 0.02, 0.12) }, Enum.EasingStyle.Quart)
			end
		end
	elseif job == "flame" then
		fireBurst(pos, heavy and 30 or 12, heavy and 2.4 or 1.4, heavy and 35 or 20)
	elseif job == "magnet" then
		for _ = 1, heavy and 5 or 3 do
			local a = math.random() * math.pi * 2
			bolt(pos, pos + Vector3.new(math.cos(a), math.sin(a), 0) * (heavy and 6 or 3.5), rgb(220, 230, 255), 4, 1.2, 0.14)
		end	elseif job and ELEM[job] then
		ELEM[job](pos, pos, 1, heavy and 2.4 or 1.6, heavy and 1.2 or 0.7)
	end
end

-- RichFX（ほかの 10タイプ）が つかう 部品
MoveFX._h = {
	busy = busy,
	folder = function(): Instance
		return folder
	end,
	part = part, fade = fade, disc = disc, sparks = sparks, fireBurst = fireBurst, bolt = bolt, speedLines = speedLines, chunks = chunks, wedge = wedge,
	crescent = crescent, limbTrail = limbTrail, floorAt = floorAt, dust = dust, halo = halo, impactStar = impactStar, HAND = HAND, FOOT = FOOT, DIVE = DIVE,
}

return MoveFX
