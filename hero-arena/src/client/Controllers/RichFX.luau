--!strict
-- 10タイプの 作りこんだ エフェクト（ビーストは MoveFX の 中）。
-- 素材ごとの「部品」を 作って、わざに くみあわせる。見た目だけ。
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task -- 進化アバターの 色を ひきつぐ task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
local RunService = game:GetService("RunService")
-- かたづけ係：Debris は 1000こを こえると 古い ものから 消して しまう（派手な 奥義が とちゅうで 欠ける）ので つかわない
local Debris = {}
function Debris:AddItem(x: Instance, t: number)
	task.delay(t + 0.3, x.Destroy, x) -- 光が きえる まえに 消さない
end
local MoveFX = require(script.Parent:WaitForChild("MoveFX"))
local H = (MoveFX :: any)._h
local part, fade, disc, sparks, bolt, speedLines, chunks, wedge, crescent, limbTrail, floorAt, dust, halo, impactStar =
	H.part, H.fade, H.disc, H.sparks, H.bolt, H.speedLines, H.chunks, H.wedge, H.crescent, H.limbTrail, H.floorAt, H.dust, H.halo, H.impactStar
local HAND, FOOT = H.HAND, H.FOOT

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local Q, B, BI = Enum.EasingStyle.Quint, Enum.EasingStyle.Back, Enum.EasingStyle.Quad
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local MAT = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local rnd = math.random
local function r1(): number
	return rnd() * 2 - 1
end

local RichFX = {}

-- Blender で つくった 花・葉っぱ（tools/costume の fx）。k … 半径 1 の ときの 何ばいか
local FXM = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("FxMeshes")
local FXSET = FXM and FXM:FindFirstChild("fx")
-- 進化した プラントの 花：赤い 絵を はずして、月の 白と 青緑に
local MOONFLOWER: { [string]: Color3 } = { RoseInner = rgb(150, 190, 240), RoseMid = rgb(206, 226, 255), RoseOuter = rgb(240, 247, 255), RoseLeaf = rgb(28, 150, 140), Leaf = rgb(40, 180, 168), Petal = rgb(226, 238, 255) }
local function mesh(name: string, k: number, cf: CFrame): (BasePart?, Vector3)
	local t = FXSET and FXSET:FindFirstChild(name)
	if not t or not t:IsA("MeshPart") then
		return nil, Vector3.zero
	end
	local p = t:Clone()
	p.Anchored = true
	p.Size = t.Size * k
	p.CFrame = cf
	if Theme.now() == "plant" and MOONFLOWER[name] then
		p.TextureID = ""
		p.Color = MOONFLOWER[name]
	end
	p.Parent = H.folder()
	Theme.keep(p)
	return p, t.Size
end

-- タイプの 色 { メイン, サブ, こい色 }
local PAL: { [string]: { Color3 } } = {
	flame = { rgb(255, 140, 40), rgb(255, 225, 90), rgb(230, 40, 20) },
	magnet = { rgb(255, 60, 80), rgb(70, 140, 255), rgb(120, 126, 145) },
	plant = { rgb(90, 220, 90), rgb(255, 130, 180), rgb(36, 120, 50) },
	rock = { rgb(255, 170, 70), rgb(190, 150, 110), rgb(104, 92, 84) },
	ice = { rgb(150, 230, 255), WHITE, rgb(70, 150, 255) },
	volt = { rgb(255, 230, 60), WHITE, rgb(90, 160, 255) },
	slime = { rgb(110, 230, 60), rgb(215, 255, 110), rgb(28, 130, 40) },
	wind = { rgb(130, 255, 210), WHITE, rgb(40, 200, 160) },
	galaxy = { rgb(170, 130, 255), rgb(255, 225, 130), rgb(50, 20, 120) },
	shadow = { rgb(190, 70, 255), rgb(255, 60, 140), rgb(24, 6, 40) },
	chrono = { rgb(90, 225, 255), rgb(255, 205, 100), rgb(30, 110, 200) },
	oni = { rgb(255, 122, 36), rgb(255, 205, 90), rgb(200, 30, 34) },
	melody = { rgb(84, 226, 255), WHITE, rgb(40, 120, 240) },
	papillon = { rgb(180, 120, 255), rgb(206, 160, 255), rgb(90, 40, 190) },
	mirror = { rgb(170, 226, 255), WHITE, rgb(110, 170, 230) },
}

------------------------------------------------------------ 共通の 部品
local function rootPos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position + Theme.back() or b
end
local function limbPos(m: Model?, limb: string, b: Vector3): Vector3
	local r = m and m:FindFirstChild(limb) :: BasePart?
	return r and r.Position or b
end
local function every(n: number, gap: number, fn: (number) -> ())
	for i = 0, n - 1 do
		if i == 0 then
			fn(0)
		else
			task.delay(i * gap, fn, i)
		end
	end
end
local function grow(p: BasePart, t: number, goal: any, style: Enum.EasingStyle?)
	TweenService:Create(p, TweenInfo.new(t, style or B, Enum.EasingDirection.Out), goal):Play()
end
-- 斬撃（f で 左右を ひっくりかえす）
local function arc(c: Vector3, rx: number, ry: number, tilt: number, a0: number, a1: number, w: number, col: Color3, sweep: number, t: number, f: number, core: Color3?)
	if f < 0 then
		tilt, a0, a1 = -tilt, 180 - a0, 180 - a1
	end
	crescent(c, rx, ry, tilt, a0, a1, w, col, sweep, t, core)
end
-- だ円の 輪（ななめから 見た リング）
local function oval(c: Vector3, x0: number, y0: number, x1: number, y1: number, col: Color3, t: number, w: number?, tilt: number?)
	local N = 16
	local th = w or 0.2
	local base = CN(c) * A(0, 0, math.rad(tilt or 0))
	for i = 1, N do
		local a = i / N * math.pi * 2
		local ca, sa = math.cos(a), math.sin(a)
		local function at(x: number, y: number): CFrame
			return base * CN(ca * x, sa * y, sa * 0.6) * A(0, 0, math.atan2(ca * y, -sa * x))
		end
		local s = part(V((x0 + y0) * 0.21, th, 0.1), at(x0, y0), col)
		s.Transparency = 0.1
		local l = math.sqrt((sa * x1) ^ 2 + (ca * y1) ^ 2) * 2 * math.pi / N
		fade(s, t, { CFrame = at(x1, y1), Size = V(l * 1.05, 0.02, 0.1) }, Q)
	end
end
-- 三角の トゲ（ang … むき 90 = 上）
local function spike(at: Vector3, ang: number, len: number, w: number, col: Color3, mat: Enum.Material, tr: number, hold: number, delayT: number?)
	task.delay(delayT or 0, function()
		local lean = CN(at) * A(0, 0, math.rad(ang - 90))
		for _, s in { 1, -1 } do
			local p = wedge(V(w * 0.9, 0.1, w / 2), col, mat)
			p.Transparency = tr
			local rot = CFrame.fromMatrix(Vector3.zero, V(0, 0, s), V(0, 1, 0), V(-s, 0, 0))
			p.CFrame = lean * CN(s * w / 4, 0, 0) * rot
			grow(p, 0.09, { Size = V(w * 0.9, len, w / 2), CFrame = lean * CN(s * w / 4, len / 2, 0) * rot })
			task.delay(0.09 + hold, function()
				fade(p, 0.25, { Size = V(w * 0.2, len * 0.9, w / 8) })
			end)
			Debris:AddItem(p, hold + 0.6)
		end
	end)
end
-- なげあがって おちる かけら
local function toss(c: Vector3, n: number, size: number, col: Color3, mat: Enum.Material, vx: number, vy: number, t: number, shape: Enum.PartType?, fx: number?)
	local t0 = t
	for _ = 1, n do
		local s = size * (0.5 + rnd() * 0.8)
		local t = t0 * (0.65 + rnd() * 0.55)
		local p = part(V(s, s, s), CN(c) * A(rnd() * 6, rnd() * 6, 0), col, shape, mat)
		local dx = (fx or 0) * vx * (0.4 + rnd() * 0.8) + (fx and 0 or r1() * vx)
		local up = vy * (0.4 + rnd() * 0.7)
		local mid = c + V(dx * 0.5, up, 0)
		grow(p, t * 0.45, { CFrame = CN(mid) * A(rnd() * 6, rnd() * 6, 0) }, BI)
		task.delay(t * 0.45, function()
			local tw = TweenService:Create(p, TweenInfo.new(t * 0.55, BI, Enum.EasingDirection.In), { CFrame = CN(mid + V(dx * 0.5, -up - 1.5, 0)) * A(rnd() * 6, rnd() * 6, 0), Size = p.Size * 0.4, Transparency = 0.7 })
			tw:Play()
		end)
		Debris:AddItem(p, t + 0.02)
	end
end
local function trail(m: Model?, limb: string, job: string, mv: any, w: number?, foot: boolean?)
	local P = PAL[job]
	limbTrail(m, limb, w or 0.3, foot and FOOT or V(0, -0.3, 0), P[1], mv.Startup + mv.Active + 0.1, 0.16, mv.Startup * 0.8, P[3])
end

------------------------------------------------------------ 炎
local FIRE = { rgb(255, 250, 225), rgb(255, 235, 120), rgb(255, 170, 50), rgb(255, 90, 30), rgb(200, 30, 20) }
-- 炎：三角の 板では なく、やわらかい 炎の つぶを ふきだす。大きさと 色ごとに ふきだし口を 用意して つかいまわす
local HEAT: { [string]: number } = {}
for i, c in FIRE do
	HEAT[c:ToHex()] = i
end
local FIRE_COL = {
	ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 252, 230)), ColorSequenceKeypoint.new(0.35, rgb(255, 225, 110)), ColorSequenceKeypoint.new(1, rgb(255, 130, 30)) }),
	ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 245, 180)), ColorSequenceKeypoint.new(0.4, rgb(255, 185, 60)), ColorSequenceKeypoint.new(1, rgb(240, 80, 15)) }),
	ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 215, 110)), ColorSequenceKeypoint.new(0.4, rgb(255, 125, 30)), ColorSequenceKeypoint.new(1, rgb(190, 35, 8)) }),
	ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 160, 60)), ColorSequenceKeypoint.new(0.35, rgb(245, 75, 18)), ColorSequenceKeypoint.new(1, rgb(110, 14, 6)) }),
	ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 110, 40)), ColorSequenceKeypoint.new(0.35, rgb(205, 38, 14)), ColorSequenceKeypoint.new(1, rgb(60, 10, 8)) }),
}
local FIRE_W = { 0.6, 1, 1.6, 2.6, 4.2, 6.6 }
local pool: { [string]: { at: number, list: { ParticleEmitter } } } = {}
local poolFolder: Folder? = nil
local function firePuff(at: Vector3, v: Vector3, w: number, heat: number, t: number, z: number)
	local wi = #FIRE_W
	for i, x in FIRE_W do
		if w <= x * 1.25 then
			wi = i
			break
		end
	end
	local pf = poolFolder
	if not pf or not pf.Parent then
		pf = Instance.new("Folder")
		;(pf :: Folder).Name = "HA_FirePool"
		;(pf :: Folder).Parent = workspace
		poolFolder = pf
		pool = {}
	end
	local slowK = Theme.scale()
	local key = heat .. "/" .. wi .. (Theme.now() or "") .. (if slowK > 1.01 then "s" .. slowK else "")
	local slot = pool[key]
	if not slot then
		slot = { at = 0, list = {} }
		pool[key] = slot
	end
	slot.at = slot.at % 12 + 1 -- おなじ コマで つづけて 出しても 口が ずれない かず
	local em = slot.list[slot.at]
	if not em then
		local W = FIRE_W[wi]
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = V(1, 1, 1) * W * 0.3
		p.Parent = pf
		em = Instance.new("ParticleEmitter")
		em.Texture = "rbxasset://textures/particles/fire_main.dds"
		em.Color = Theme.seq(FIRE_COL[heat])
		em.LightEmission = 0.75
		em.LightInfluence = 0
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, W * 0.7), NumberSequenceKeypoint.new(0.3, W * 1.25), NumberSequenceKeypoint.new(1, W * 0.2) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.15, 0.05), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 1) })
		em.Rotation = NumberRange.new(-35, 35)
		em.RotSpeed = NumberRange.new(-90, 90)
		em.SpreadAngle = Vector2.new(13, 13)
		em.EmissionDirection = Enum.NormalId.Top
		em.Drag = 2.4
		em.Acceleration = V(0, 9, 0) -- 上へ ゆらゆら のぼる
		em.Rate = 0
		em.TimeScale = 1 / math.max(1, slowK)
		em.Parent = p
		slot.list[slot.at] = em
	end
	local life = math.clamp(t * 1.9, 0.3, 0.95)
	local sp = v.Magnitude * 1.5 / life
	em.ZOffset = 0.5 + z
	em.Lifetime = NumberRange.new(life * 0.6, life)
	em.Speed = NumberRange.new(sp * 0.25, sp)
	local d = v.Magnitude > 0.01 and v.Unit or V(0, 1, 0)
	;(em.Parent :: BasePart).CFrame = CN(at) * A(0, 0, math.atan2(d.Y, d.X) - math.pi / 2)
	em:Emit(w > 2 and 5 or 3)
end
-- 三角の したが のびる（炎・しぶき の もと）。at … 根もと、v … のびる むきと 長さ
local function tongue(at: Vector3, v: Vector3, w: number, col: Color3, t: number, z: number, drift: Vector3?, mat: Enum.Material?)
	local heat = HEAT[col:ToHex()]
	if heat then
		firePuff(at, v, w, heat, t, z)
		return
	end
	local len = math.max(0.3, v.Magnitude)
	local lean = CN(at + V(0, 0, z)) * A(0, 0, math.atan2(v.Y, v.X) - math.pi / 2)
	local go = drift or v * 0.35
	for _, s in { 1, -1 } do
		local p = wedge(V(0.3, len * 0.4, w / 2), col, mat or MAT.Neon)
		local rot = CFrame.fromMatrix(Vector3.zero, V(0, 0, s), V(0, 1, 0), V(-s, 0, 0))
		p.CFrame = lean * CN(s * w / 4, len * 0.2, 0) * rot
		grow(p, t * 0.35, { Size = V(0.3, len, w / 2), CFrame = lean * CN(s * w / 4, len / 2, 0) * rot }, Q)
		task.delay(t * 0.35, function()
			TweenService:Create(p, TweenInfo.new(t * 0.65, BI, Enum.EasingDirection.In), { Size = V(0.2, len * 0.55, 0.06), CFrame = (lean * CN(s * 0.03, len * 0.75, 0) * rot) + go, Transparency = 0.35 }):Play()
		end)
		Debris:AddItem(p, t + 0.02)
	end
end
-- ほのお 1つ：赤い 外がわ ＋ 黄色い しん。heat 1 = 白く あつい
local function lick(c: Vector3, s: number, go: Vector3, t: number, heat: number?)
	local h = heat or 2
	local d = go.Magnitude > 0.05 and go.Unit or V(0, 1, 0)
	d = (d + V(r1() * 0.25, 0.35 + r1() * 0.25, 0)).Unit
	local l = s * (1.5 + rnd() * 0.9)
	tongue(c - d * s * 0.4, d * l, s * 1.05, FIRE[rnd() < 0.5 and 4 or 3], t, 0, go * 0.6)
	tongue(c - d * s * 0.3, d * l * 0.6, s * 0.6, FIRE[h <= 1 and 1 or 2], t * 0.8, 0.25, go * 0.5)
end
local function flameArc(c: Vector3, rx: number, ry: number, tilt: number, a0: number, a1: number, w: number, f: number, sweep: number)
	arc(c, rx, ry, tilt, a0, a1, w * 0.3, FIRE[3], sweep, 0.2, f, FIRE[2])
	if f < 0 then
		tilt, a0, a1 = -tilt, 180 - a0, 180 - a1
	end
	local rot = CN(c) * A(0, 0, math.rad(tilt))
	for i = 1, 14 do
		task.delay(sweep * i / 14, function()
			local a = math.rad(a0 + (a1 - a0) * i / 14)
			local p = (rot * CN(math.cos(a) * rx, math.sin(a) * ry, r1() * 0.4)).Position
			lick(p, w * (0.6 + rnd() * 0.7), V(r1() * 0.8, 1 + rnd() * 1.8, 0), 0.26 + rnd() * 0.16, 2)
		end)
	end
end
local function explode(c: Vector3, r: number, smokeN: number?, k_: number?)
	-- まんなかから 炎の トゲが 3だんで ひらく（赤 → オレンジ → 黄 → 白）
	local a0 = rnd() * 6
	for k, L in { { 8, 1.9, FIRE[4], -0.2, 0.36 }, { 7, 1.4, FIRE[3], 0.05, 0.31 }, { 6, 0.9, FIRE[2], 0.3, 0.25 } } do
		local n: number, len: number = L[1] :: number, L[2] :: number
		for i = 1, n do
			local a = a0 + k * 0.3 + i / n * math.pi * 2 + r1() * 0.14
			local v = V(math.cos(a), math.sin(a), 0)
			tongue(c + v * r * 0.12, v * r * len * (0.75 + rnd() * 0.5), r * 0.72 * (1.15 - k * 0.12), L[3] :: Color3, (L[5] :: number) * (k_ or 1) * (0.85 + rnd() * 0.3), L[4] :: number, v * r * 0.5 + V(0, r * 0.35, 0))
		end
	end
	local core = part(V(r, r, r) * 1.1, CN(c + Theme.back(r * 0.7)), WHITE, BALL) -- 大きい ほど 奥へ（人を かくさない）
	fade(core, 0.12, { Size = V(r, r, r) * 0.5 }, Q)
	H.fireBurst(c, math.floor(8 + r * 7), r * 0.9, r * 12)
	for _ = 1, math.ceil((smokeN or 5) * 0.5) do
		local s = r * (0.4 + rnd() * 0.4)
		task.delay(0.12 + rnd() * 0.08, function()
			local p = part(V(s, s, s), CN(c + V(r1() * r, r1() * r * 0.6, -0.8)), rgb(60, 46, 44), BALL, MAT.SmoothPlastic)
			p.Transparency = 0.55
			fade(p, 0.5, { CFrame = p.CFrame + V(r1(), 2.5 + rnd() * 2, 0), Size = V(s, s, s) * 1.7 })
		end)
	end
	halo(c, r * 0.8, r * 4, FIRE[3], 0.3)
	toss(c, 7, 0.24, FIRE[2], MAT.Neon, r * 2.6, r * 1.3, 0.5)
end
local function jet(m: Model?, limb: string, b: Vector3, dir: Vector3, dur: number, s: number)
	local n = math.max(3, math.floor(dur / 0.025))
	every(n, 0.025, function()
		local p = limbPos(m, limb, b)
		lick(p + dir * 0.6, s * (0.7 + rnd() * 0.5), dir * (2.4 + rnd() * 1.6) + V(r1() * 0.4, r1() * 0.4, 0), 0.2, 1)
	end)
end
local function firePillar(g: Vector3, h: number, w: number)
	-- 地面から ふきあがる 大きな 火ばしら（赤 → 黄の 3だん）
	for k = 1, 3 do
		for i = -1, 1 do
			task.delay((k - 1) * 0.03 + math.abs(i) * 0.02, function()
				local hh = h * (1.12 - k * 0.16 - math.abs(i) * 0.3) * (0.9 + rnd() * 0.2)
				tongue(g + V(i * w * 0.55, -0.2, 0), V(i * w * 0.3 + r1() * 0.4, hh, 0), w * (1.35 - k * 0.24), FIRE[5 - k], 0.42 - k * 0.03, k * 0.25 - 0.6, V(0, h * 0.25, 0))
			end)
		end
	end
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			lick(g + V(r1() * w, h * (0.25 + i * 0.25), 0.4), 0.8, V(r1(), 2.6, 0), 0.3, 2)
		end)
	end
	H.fireBurst(g + V(0, h * 0.3, 0), 14, w * 0.8, h * 2.4)
	oval(g + V(0, 0.2, 0.6), w * 0.6, 0.2, w * 2.4, 0.7, FIRE[2], 0.35)
end

------------------------------------------------------------ 磁力
local RED, BLUE, STEEL = PAL.magnet[1], PAL.magnet[2], rgb(130, 138, 156)
local function fieldLines(c: Vector3, r: number, t: number, out: boolean)
	for i = 1, 3 do
		task.delay((out and i or 3 - i) * 0.025, function()
			local k = i / 3
			crescent(c, r * (0.6 + k * 0.7), r * k, 0, 0, 180, 0.34, RED, 0.07, t, RED:Lerp(WHITE, 0.45))
			crescent(c, r * (0.6 + k * 0.7), r * k, 0, 0, -180, 0.34, BLUE, 0.07, t, BLUE:Lerp(WHITE, 0.45))
		end)
	end
end
-- 前に のびる 輪の トンネル
local function tunnel(b: Vector3, f: number, n: number, r0: number, r1_: number, gap: number, out: boolean)
	for i = 0, n - 1 do
		task.delay((out and i or n - 1 - i) * 0.028, function()
			local k = i / math.max(1, n - 1)
			local r = r0 + (r1_ - r0) * k
			local c = b + V(f * i * gap, 0, 0.3)
			local col = i % 2 == 0 and RED or BLUE
			if out then
				oval(c, r * 0.1, r * 0.4, r * 0.36, r * 1.15, col, 0.26, 0.26)
			else
				oval(c, r * 0.36, r * 1.15, r * 0.08, r * 0.3, col, 0.26, 0.26)
			end
		end)
	end
end
-- 鉄くず：とび出す / 吸いよせられる
local function scrap(c: Vector3, n: number, r: number, inward: boolean, t: number, dir: number?)
	for _ = 1, n do
		local a = rnd() * math.pi * 2
		local v = dir and V(dir * (0.5 + rnd() * 0.5), r1() * 0.5, 0) or V(math.cos(a), math.sin(a), 0)
		local far, near = c + v * r * (0.7 + rnd() * 0.5), c + v * 0.5
		local sz = V(0.35 + rnd() * 0.6, 0.14, 0.35 + rnd() * 0.4)
		local p = part(sz, CN(inward and far or near) * A(rnd() * 6, rnd() * 6, rnd() * 6), STEEL, nil, MAT.Metal)
		local tw = TweenInfo.new(t, BI, inward and Enum.EasingDirection.In or Enum.EasingDirection.Out)
		TweenService:Create(p, tw, { CFrame = CN(inward and near or far) * A(rnd() * 9, rnd() * 9, rnd() * 9) }):Play()
		task.delay(t, function()
			fade(p, 0.12, { Size = sz * 0.3 })
		end)
		Debris:AddItem(p, t + 0.3)
	end
end
local function magArcs(c: Vector3, r: number, n: number)
	for i = 1, n do
		local a = rnd() * math.pi * 2
		bolt(c, c + V(math.cos(a), math.sin(a), 0) * r, i % 2 == 0 and RED or BLUE, 4, 0.8, 0.13)
	end
end

------------------------------------------------------------ 植物
local LEAF, VINE, BARK = PAL.plant[1], rgb(52, 150, 62), PAL.plant[3]
-- ツル：a → b へ しなって のびて、もどる
local function vine(a: Vector3, b: Vector3, bend: number, w: number, reach: number, hold: number, thorn: boolean?)
	local N = 11
	local mid = (a + b) / 2 + V(0, bend, 0)
	local function at(u: number): Vector3
		return a * (1 - u) ^ 2 + mid * 2 * u * (1 - u) + b * u * u + V(0, math.sin(u * 9) * 0.18, 0)
	end
	for i = 0, N - 1 do
		task.delay(reach * i / N, function()
			local p0, p1 = at(i / N), at((i + 1) / N)
			local d = p1 - p0
			local cf = CN((p0 + p1) / 2) * A(0, 0, math.atan2(d.Y, d.X))
			local th = w * (1.1 - 0.75 * i / N)
			local s = part(V(d.Magnitude * 0.2, th, th), cf, i % 2 == 0 and VINE or VINE:Lerp(BARK, 0.35), CYL, MAT.SmoothPlastic)
			grow(s, 0.04, { Size = V(d.Magnitude * 1.25, th, th) }, BI)
			local edge = part(V(d.Magnitude * 1.1, th * 0.16, th * 0.16), cf + V(0, th * 0.22, th * 0.4), LEAF:Lerp(WHITE, 0.25), CYL, MAT.SmoothPlastic)
			fade(edge, hold + 0.1, {})
			if thorn and i % 2 == 1 then
				spike(cf.Position + V(0, 0, 0.1), rnd(50, 130), 0.9 * (1.2 - i / N * 0.6), 0.36, rgb(200, 60, 90), MAT.SmoothPlastic, 0, hold * 0.7)
			elseif i % 3 == 1 then
				local lf = mesh("Leaf", 0.95, cf * CN(0, th * 0.7, 0) * A(0, 0, 0.7))
				if lf then
					fade(lf, hold + 0.2, { Size = lf.Size * 0.3 }, Enum.EasingStyle.Quart)
				end
			end
			task.delay(hold + (N - i) * 0.008, function()
				fade(s, 0.13, { Size = V(d.Magnitude * 0.6, 0.03, 0.03) })
			end)
			Debris:AddItem(s, hold + 0.5)
		end)
	end
end
-- 葉っぱ・花びらが まう（col を わたすと 薔薇の 花びら）
local function leaves(c: Vector3, n: number, r: number, f: number?, col: Color3?)
	for i = 1, n do
		local a = rnd() * math.pi * 2
		local v = V(math.cos(a) + (f or 0) * 0.8, math.sin(a) * 0.8 + 0.3, r1() * 0.3)
		local s = 0.75 + rnd() * 0.5
		local cf = CN(c) * A(rnd() * 6, rnd() * 6, rnd() * 6)
		local p0, sz = mesh(col and "Petal" or "Leaf", s, cf)
		local p = p0 or part(V(s, s * 0.5, 0.06), cf, col or (i % 3 == 0 and rgb(190, 240, 90) or LEAF), nil, MAT.SmoothPlastic)
		local out = CN(c + v * r * (0.45 + rnd() * 0.6)) * A(rnd() * 5, rnd() * 5, rnd() * 6)
		grow(p, 0.22, { CFrame = out }, Enum.EasingStyle.Quart)
		-- ひらひら：左右に ゆれながら おちる
		local t2, sw = 0.28 + rnd() * 0.12, (rnd() < 0.5 and -1 or 1) * (0.5 + rnd() * 0.6)
		local mid = out * A(1.4 * sw, 0.8, 0.9 * sw) + V(sw, -0.7, 0)
		task.delay(0.22, function()
			TweenService:Create(p, TweenInfo.new(t2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = mid }):Play()
			task.delay(t2, function()
				local e = mid * A(-1.6 * sw, 0.7, -1.2 * sw) + V(-sw * 1.3, -1.1, 0)
				fade(p, 0.36, { CFrame = e, Size = (p0 and sz * s or p.Size) * 0.45 }, Enum.EasingStyle.Sine)
			end)
		end)
		Debris:AddItem(p, 1.3)
	end
end
-- 薔薇：まいた つぼみ → 中 → 外の 花びらが じゅんに ひらいて、さいごは 花びらに なって 散る
local ROSE = { { "RoseInner", 0.362, 0, -200 }, { "RoseMid", 0.187, 0.045, -130 }, { "RoseOuter", 0.04, 0.09, -80 }, { "RoseLeaf", -0.147, 0.12, 50 } }
local function flower(c: Vector3, r: number, hold: number, _col: Color3?)
	c += Theme.back(math.max(0, r - 3) * 0.45) -- 大きい 花ほど 奥へ
	local tilt = CN(c) * A(math.rad(-10), math.rad(r1() * 14), math.rad(r1() * 20))
	for _, L in ROSE do
		task.delay(L[3], function()
			local z, tw = L[2] :: number, math.rad(L[4] :: number)
			local p, sz = mesh(L[1] :: string, r * 0.16, tilt * A(0, 0, tw) * CN(0, 0, z * r * 0.2))
			if not p then
				return
			end
			grow(p, 0.2, { Size = sz * r, CFrame = tilt * CN(0, 0, z * r) }, B)
			-- ひらいた あとも すこし ふくらむ
			task.delay(0.2, function()
				grow(p, hold, { Size = sz * r * 1.07, CFrame = tilt * A(0, 0, math.rad(5)) * CN(0, 0, z * r) }, Enum.EasingStyle.Sine)
			end)
			task.delay(0.2 + hold - (L[3] :: number), function()
				fade(p, 0.2, { Size = sz * r * 1.35, CFrame = tilt * A(0, 0, math.rad(24)) * CN(0, 0, z * r) })
			end)
			Debris:AddItem(p, hold + 0.7)
		end)
	end
	task.delay(0.06, halo, c + V(0, 0, -0.3), r * 0.6, r * 2.8, rgb(255, 90, 130), 0.28)
	task.delay(0.2 + hold, function()
		leaves(c, math.floor(math.clamp(6 + r * 2.4, 7, 22)), r * 1.5, nil, WHITE)
	end)
end
local function roots(g: Vector3, f: number, n: number, len: number, h: number)
	for i = 1, n do
		local x = len * i / n
		task.delay(i * 0.016, function()
			vine(g + V(f * x, -0.3, r1() * 0.8), g + V(f * (x + 0.6 + rnd()), h * (0.7 + rnd() * 0.5), 0.3), h * 0.3 * r1(), 0.6, 0.07, 0.3, i % 2 == 0)
		end)
	end
end

------------------------------------------------------------ 岩
local function stone(): Color3
	local g0 = 96 + rnd(0, 34)
	return rgb(g0 + 10, g0, g0 - 10)
end
local function slabs(g: Vector3, f: number, len: number, n: number, h: number, glow: Color3?)
	for i = 1, n do
		local u = i / n
		task.delay(i * 0.018, function()
			for _ = 1, 2 do
				local x = f * (len * u + r1() * 0.5)
				spike(g + V(x, -0.4, -0.2 - rnd() * 1.6), 90 - f * (6 + rnd() * 26), h * (0.45 + 0.65 * math.sin(math.pi * math.min(1, u * 0.75 + 0.2))) * (0.7 + rnd() * 0.5), 0.9 + rnd() * 0.8, stone(), MAT.Slate, 0, 0.32 + rnd() * 0.12)
			end
			if glow then
				local p = part(V(len / n * 1.1, 0.22, 0.3), CN(g + V(f * len * u, 0.12, 1.2 + r1() * 0.3)) * A(0, 0, r1() * 0.2), glow)
				fade(p, 0.6, { Size = V(len / n, 0.02, 0.3) }, Q)
			end
		end)
	end
end
local function quake(g: Vector3, r: number)
	oval(g + V(0, 0.2, 0.8), r * 0.3, 0.12, r * 1.5, 0.5, rgb(240, 215, 180), 0.32, 0.4)
	dust(g, 1, 7, r * 0.3)
	dust(g, -1, 7, r * 0.3)
	toss(g + V(0, 0.3, -1.2), 9, 0.7, stone(), MAT.Slate, r * 0.8, r * 0.7, 0.65)
end
-- ゴツゴツの 大岩（まわした 岩を かさねる）
local function boulder(c: Vector3, s: number, t: number): BasePart
	local p = part(V(s, s * 0.9, s * 0.95), CN(c) * A(rnd() * 6, rnd() * 6, rnd() * 6), stone(), nil, MAT.Slate)
	for i = 1, 3 do
		local q = part(V(s, s, s) * (0.8 + rnd() * 0.2), p.CFrame * A(i, i * 2.1, i * 0.8), stone(), nil, MAT.Slate)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = p, q
		w.Parent = q
		q.Anchored = false
		q.Massless = true
		q.Parent = p
	end
	Debris:AddItem(p, t)
	return p
end

------------------------------------------------------------ 氷
local ICE, FROST, DEEPICE = PAL.ice[1], rgb(225, 248, 255), PAL.ice[3]
local function crystals(at: Vector3, ang: number, spread: number, n: number, len: number, w: number, hold: number)
	for i = 1, n do
		local k = n == 1 and 0 or (i - 1) / (n - 1) * 2 - 1
		local l = len * (1 - math.abs(k) * 0.45) * (0.85 + rnd() * 0.3)
		spike(at + V(k * w * 0.5, 0, r1() * 0.4), ang + k * spread, l, w, i % 2 == 0 and ICE or FROST, MAT.Glass, 0.15, hold, math.abs(k) * 0.03)
		spike(at + V(k * w * 0.5, 0, 0.55), ang + k * spread, l * 0.85, w * 0.22, WHITE, MAT.Neon, 0.1, hold * 0.6, math.abs(k) * 0.03)
	end
	-- くだける
	task.delay(hold + 0.12, function()
		local d = V(math.cos(math.rad(ang)), math.sin(math.rad(ang)), 0)
		chunks(at + d * len * 0.5, 7, 0.45, ICE, MAT.Glass, len * 0.6, 0.4, nil, true)
	end)
end
-- 雪の けっしょう
local function flake(c: Vector3, r: number, t: number, col: Color3?)
	local rot0 = rnd() * 60
	for i = 0, 5 do
		local a = math.rad(rot0 + i * 60)
		local dir = CN(c) * A(0, 0, a)
		local s = part(V(r * 0.2, 0.12, 0.1), dir * CN(r * 0.1, 0, 0), col or WHITE)
		local dir2 = CN(c) * A(0, 0, a + 0.5)
		grow(s, 0.08, { Size = V(r, 0.16, 0.1), CFrame = dir2 * CN(r / 2, 0, 0) })
		task.delay(0.08, function()
			fade(s, t, { CFrame = dir2 * A(0, 0, 0.4) * CN(r * 0.62, 0, 0), Size = V(r, 0.02, 0.1) })
		end)
		for _, k in { 1, -1 } do
			local b = part(V(0.1, 0.08, 0.1), dir2 * CN(r * 0.6, 0, 0), col or WHITE)
			grow(b, 0.1, { Size = V(r * 0.36, 0.12, 0.1), CFrame = dir2 * CN(r * 0.66, 0, 0) * A(0, 0, k * 0.9) * CN(r * 0.18, 0, 0) })
			task.delay(0.1, function()
				fade(b, t, { CFrame = b.CFrame })
			end)
			Debris:AddItem(b, t + 0.4)
		end
		Debris:AddItem(s, t + 0.4)
	end
end
local function mist(c: Vector3, n: number, r: number, f: number?)
	for _ = 1, n do
		local s = r * (0.25 + rnd() * 0.3)
		local p = part(V(s, s, s), CN(c + V(r1() * r * 0.4, r1() * r * 0.25, -0.5)), rgb(220, 240, 255), BALL, MAT.SmoothPlastic)
		p.Transparency = 0.72
		fade(p, 0.6 + rnd() * 0.3, { CFrame = p.CFrame + V((f or r1()) * r * (0.4 + rnd() * 0.6), r1() * 0.5, 0), Size = V(s, s, s) * 1.8 }, Enum.EasingStyle.Quart)
	end
end
local function snow(c: Vector3, n: number, r: number)
	for _ = 1, n do
		local p = part(V(0.16, 0.16, 0.08), CN(c + V(r1() * r, r1() * r * 0.7, r1())) * A(0, 0, rnd() * 6), WHITE)
		fade(p, 0.6 + rnd() * 0.5, { CFrame = p.CFrame * A(0, 0, 3) + V(r1() * 0.8, -1.4, 0) }, Enum.EasingStyle.Sine)
	end
end

------------------------------------------------------------ 雷
local YEL, VB = PAL.volt[1], PAL.volt[3]
-- 太い いなずま：色の ふち ＋ 白い しん。カクカク 折れて、2回 ピカッと する
local function zbolt(p: Vector3, q: Vector3, col: Color3, segs: number, jit: number, t: number, w_: number?)
	local w = w_ or 0.34
	for pass = 0, H.busy() > 0.5 and 0 or 1 do
		task.delay(pass * t * 0.55, function()
			local d = q - p
			local side = d.Magnitude > 0.05 and V(-d.Y, d.X, 0).Unit or V(0, 1, 0)
			local prev = p
			for i = 1, segs do
				local nx = p + d * (i / segs)
				if i < segs then
					nx += side * (i % 2 == 0 and 1 or -1) * jit * (0.35 + rnd() * 0.5)
				end
				local e = nx - prev
				local cf = CN((prev + nx) / 2) * A(0, 0, math.atan2(e.Y, e.X))
				local th = w * (1.15 - 0.6 * i / segs)
				local g0 = part(V(e.Magnitude + th * 0.6, th, 0.1), cf, col)
				fade(g0, t * 0.9, { Size = V(e.Magnitude, th * 0.2, 0.1) }, Enum.EasingStyle.Cubic)
				local k = part(V(e.Magnitude + th * 0.3, th * 0.45, 0.16), cf + V(0, 0, 0.12), WHITE)
				fade(k, t * 0.75, { Size = V(e.Magnitude, 0.02, 0.16) }, Enum.EasingStyle.Cubic)
				prev = nx
			end
		end)
	end
end
local function strike(top: Vector3, bot: Vector3, big: number)
	zbolt(top, bot, YEL, 9, 1.6 * big, 0.26, 1.1 * big)
	zbolt(top + V(1.4, 0, -0.2), bot, YEL, 8, 2 * big, 0.2, 0.5 * big)
	zbolt(top - V(1.6, 0, 0.2), bot, VB, 7, 2.4 * big, 0.22, 0.6 * big)
	local d = top - bot
	for i = 1, 3 do
		local s = bot + d * (0.25 * i)
		zbolt(s, s + V(r1() * 3 * big, -1.5 - rnd() * 2, 0), YEL, 4, 0.9, 0.2)
	end
	local fl = disc(bot + V(0, 0, 0.6), 2.2 * big, WHITE, 0)
	fade(fl, 0.08, { Size = V(0.15, 0.4, 0.4) })
	halo(bot, 0.8 * big, 5.5 * big, YEL, 0.22)
end
local function zaps(c: Vector3, r: number, n: number)
	for i = 1, n do
		local a = rnd() * math.pi * 2
		local s, e = V(math.cos(a), math.sin(a), 0) * r * 0.2, V(math.cos(a + r1() * 0.5), math.sin(a + r1() * 0.5), 0) * r * (0.7 + rnd() * 0.5)
		zbolt(c + s, c + e, i % 3 == 0 and VB or (i % 2 == 0 and WHITE or YEL), 4, 0.9, 0.17 + rnd() * 0.09)
	end
end
-- カクカクの 光の みち（いなずまダッシュ）
local function zigzag(b: Vector3, f: number, len: number)
	local p = b - V(f * 1, 0, 0)
	for i = 1, 6 do
		local q = b + V(-f * 1 + f * len * i / 6, (i % 2 == 0 and 1 or -1) * (0.8 + rnd() * 0.7), 0)
		if i == 6 then
			q = b + V(f * (len - 1), 0, 0)
		end
		local a, z = p, q
		task.delay(i * 0.012, function()
			local d = z - a
			local cf = CN((a + z) / 2) * A(0, 0, math.atan2(d.Y, d.X))
			local s = part(V(d.Magnitude * 1.08, 0.55, 0.2), cf, YEL)
			fade(s, 0.24, { Size = V(d.Magnitude, 0.03, 0.2) }, BI)
			local k = part(V(d.Magnitude * 1.05, 0.24, 0.26), cf, WHITE)
			fade(k, 0.18, { Size = V(d.Magnitude, 0.02, 0.2) }, BI)
		end)
		p = q
	end
end

------------------------------------------------------------ スライム
local GOO, PINK, GDEEP = PAL.slime[1], PAL.slime[2], PAL.slime[3]
local function blob(c: Vector3, s: number, go: Vector3, t: number, style: Enum.EasingStyle?)
	local p = part(V(s, s, s) * 0.3, CN(c), GOO, BALL, MAT.Glass)
	p.Transparency = 0.15
	grow(p, t * 0.45, { Size = V(s, s, s), CFrame = CN(c + go) }, style or Enum.EasingStyle.Elastic)
	local hi = part(V(s, s, s) * 0.1, CN(c + V(-s * 0.2, s * 0.22, s * 0.45)), WHITE, BALL)
	hi.Transparency = s > 2 and 1 or 0.2
	grow(hi, t * 0.45, { Size = V(s, s, s) * 0.2, CFrame = CN(c + go + V(-s * 0.2, s * 0.24, s * 0.42)) }, style or Enum.EasingStyle.Elastic)
	task.delay(t * 0.6, function()
		fade(p, t * 0.4, { Size = V(s, s, s) * 0.5, CFrame = CN(c + go - V(0, s * 0.4, 0)) })
		hi:Destroy()
	end)
	Debris:AddItem(p, t + 0.2)
	Debris:AddItem(hi, t + 0.2)
end
local function splat(c: Vector3, r: number, n: number, f: number?)
	-- ベチャッ：星がたに とびちって、先っぽが 玉に なる
	local a0 = rnd() * 6
	local N = 9
	for i = 1, N do
		local a = a0 + i / N * math.pi * 2 + r1() * 0.2
		local v = V(math.cos(a), math.sin(a), 0)
		local l = r * (i % 2 == 0 and 2 or 1.3) * (0.8 + rnd() * 0.5)
		tongue(c, v * l, r * 0.8, i % 3 == 0 and PINK or GOO, 0.36, i % 3 == 0 and -0.2 or 0, V(0, -0.5, 0), MAT.Glass)
		if i % 2 == 0 then
			blob(c + v * l * 0.4, r * 0.4, v * l * 0.65, 0.36, B)
		end
	end
	local p = part(V(r, r, r) * 0.6, CN(c), GOO, BALL, MAT.Glass)
	grow(p, 0.1, { Size = V(r, r, r) * 1.35 })
	task.delay(0.12, function()
		fade(p, 0.16, { Size = V(r, r, r) * 0.6 })
	end)
	toss(c, n, 0.5, GOO, MAT.Glass, r * 2.2, r * 1.1, 0.5, BALL, f)
	toss(c, math.floor(n / 2), 0.34, PINK, MAT.Neon, r * 2, r * 1.2, 0.45, BALL, f)
	halo(c, r * 0.6, r * 3, PINK, 0.3)
end
-- のびる うで：かた から こぶしの 先まで、1本の ゴムに 見えるように する。
-- 細長い たまを たくさん 重ねて（つぎめが 出ない）、太さは なめらかな 1本の 線で きめる。
-- 先は バネで うごかす：いまの 手の いちから のびて、行きすぎて、ぷるんと もとの 手へ もどる
local SKIN = rgb(60, 158, 66)
local armsOf: { [Model]: { [string]: () -> () } } = setmetatable({}, { __mode = "k" }) :: any
local GOOSET = FXM and FXM.Parent and FXM.Parent:FindFirstChild("GooFx")
GOOSET = GOOSET and GOOSET:FindFirstChild("goofx")
local function gooPart(name: string): BasePart
	local t = GOOSET and GOOSET:FindFirstChild(name)
	if t and t:IsA("MeshPart") then
		local p = t:Clone()
		p.TextureID = ""
		p.Material = MAT.SmoothPlastic
		p.Color = Theme.col(SKIN)
		p.Reflectance = 0.06
		p.Anchored = true
		p.Parent = H.folder()
		return p
	end
	local p = part(V(1, 1, 1), CFrame.identity, SKIN, BALL, MAT.SmoothPlastic)
	p.Reflectance = 0.06
	return p
end
local function gooArm(m: Model?, side: string, dur: number, st: number, act: number, reach: number, deg: number, delay_: number?)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local ua = m and m:FindFirstChild(side .. "UpperArm") :: BasePart?
	local hand = m and m:FindFirstChild(side .. "Hand") :: BasePart?
	if not m or not root or not ua or not hand then
		return
	end
	local arms = armsOf[m] or {}
	armsOf[m] = arms
	local id = side
	-- つづけて 出した ときは いまの いち・いきおいを ひきつぐ
	local from: { any }? = nil
	if arms[id] then
		from = (arms[id] :: any)()
	end
	local hidden: { BasePart } = {}
	local mut = m:FindFirstChild("Mutation")
	for _, d in (mut and mut:GetChildren() or {}) :: { Instance } do
		local key = d:GetAttribute("Part")
		if d:IsA("BasePart") and (key == side .. "UpperArm" or key == side .. "LowerArm" or key == side .. "Hand") then
			table.insert(hidden, d)
		end
	end
	for _, n in { "UpperArm", "LowerArm", "Hand" } do
		local d = m:FindFirstChild(side .. n)
		if d and d:IsA("BasePart") then
			table.insert(hidden, d)
		end
	end
	for _, d in hidden do
		d.LocalTransparencyModifier = 1
	end
	local N = 26
	local beads = {}
	for i = 1, N do
		beads[i] = gooPart("GooBall")
	end
	local fp = gooPart("GooFist")
	local fsz = if fp:IsA("MeshPart") then fp.Size else V(1.24, 1.2, 1.3)
	local gk = math.clamp(ua.Size.X, 0.72, 1.2) -- うでの 太さ（その人の 体に あわせる）
	fsz *= gk
	local function shoulder(): Vector3
		return (ua.CFrame * CN(0, ua.Size.Y * 0.32, 0)).Position
	end
	-- 根もとからの いち（体が うごいても ついて いく）
	local tip: Vector3 = if from then from[1] else hand.Position - shoulder()
	local vel: Vector3 = if from then from[2] else Vector3.zero
	local mid, mvel = tip * 0.5, vel * 0.5 -- まんなかは おくれて ついて くる（しなり）
	local grown = if from then from[3] else 1
	local t0 = os.clock() + (delay_ or 0)
	local last = os.clock()
	local conn: RBXScriptConnection? = nil
	local function stop(): { any }
		if conn then
			conn:Disconnect()
			conn = nil
		end
		arms[id] = nil
		for _, b in beads do
			b:Destroy()
		end
		fp:Destroy()
		for _, d in hidden do
			d.LocalTransparencyModifier = 0
		end
		return { tip, vel, grown }
	end
	arms[id] = stop :: any
	local tail = 0.16 -- わざが おわっても、手に もどりきるまで のこす
	local function step()
		local now = os.clock()
		local t = now - t0
		if t >= dur + tail or not m.Parent or not ua.Parent then
			stop()
			return
		end
		t = math.max(t, 0)
		local a = shoulder()
		local rot = root.CFrame.Rotation * A(math.rad(deg), 0, 0)
		local d = -rot.UpVector
		local home = hand.Position - a
		-- めあて：ひく → のばす → 手へ もどる
		local cock, back = st * 0.5, st + act + 0.05
		local goal, stiff, damp, size
		if t < cock then
			goal, stiff, damp, size = -d * 0.5 * gk + V(0, 0.15, 0), 34, 0.9, 1.15
		elseif t < back then
			goal, stiff, damp, size = d * reach, 46, 0.62, 1.65
		else
			goal, stiff, damp, size = home, 26, 0.78, 1
		end
		local dt = math.clamp(now - last, 0, 0.05)
		last = now
		local sub = math.max(1, math.ceil(dt / 0.004))
		local h = dt / sub
		for _ = 1, sub do
			vel += ((goal - tip) * stiff * stiff - vel * 2 * damp * stiff) * h
			tip += vel * h
			mvel += ((tip * 0.5 - mid) * 900 - mvel * 2 * 0.42 * 30) * h
			mid += mvel * h
		end
		grown += (size - grown) * (1 - math.exp(-dt * 22))
		-- さいごは 本物の 手に ぴったり かさねる
		local settle = math.clamp((t - dur) / tail, 0, 1)
		settle = settle * settle * (3 - 2 * settle)
		local tp = tip:Lerp(home, settle)
		local c = (mid * 2 - tp * 0.5):Lerp(tp * 0.5, 0.35 + settle * 0.65)
		local len = math.max(0.3, tp.Magnitude)
		local dirn = tp / len
		local k = 1 + (grown - 1) * (1 - settle)
		local fr = 0.5 * gk * k -- 手首の 太さ
		local thin = 0.5 * gk * math.clamp((1.9 / math.max(len, 1.9)) ^ 0.55, 0.45, 1)
		local r0 = 0.53 * gk
		local function rad(u: number): number
			local s1 = math.clamp(1 - u / 0.42, 0, 1)
			local s2 = math.clamp((u - 0.5) / 0.5, 0, 1)
			return thin + (r0 - thin) * s1 * s1 * (3 - 2 * s1) + (fr - thin) * s2 * s2 * (3 - 2 * s2)
		end
		local function at(u: number): Vector3
			return a + c * (2 * u * (1 - u)) + tp * (u * u)
		end
		local gap = len / (N - 1)
		for i = 1, N do
			local u = (i - 1) / (N - 1)
			local p = at(u)
			local x = at(math.min(1, u + 0.02)) - at(math.max(0, u - 0.02))
			x = x.Magnitude > 0.001 and x.Unit or dirn
			local y = math.abs(x.Y) > 0.98 and V(1, 0, 0) or V(0, 1, 0)
			local z = x:Cross(y).Unit
			local w = rad(u) * 2
			beads[i].Size = V(math.max(gap * 5, w * 0.95), w, w)
			beads[i].CFrame = CFrame.fromMatrix(p, x, z:Cross(x))
		end
		-- こぶし：手首（+Y）を うでの むきに ぴったり あわせる
		local e = tp - at(0.93) + a
		local yv = e.Magnitude > 0.001 and -e.Unit or -dirn
		local zref = root.CFrame.RightVector:Cross(yv)
		zref = zref.Magnitude > 0.05 and zref.Unit or root.CFrame.LookVector
		local fc = CFrame.fromMatrix(Vector3.zero, yv:Cross(zref).Unit, yv, zref)
		if settle > 0 then
			fc = fc:Lerp(hand.CFrame.Rotation, settle)
		end
		-- 速い ときは すすむ むきに のび、とまると つぶれる
		local sq = math.clamp(vel:Dot(dirn) / 160, -0.18, 0.25) * (1 - settle)
		fp.Size = fsz * V(k * (1 - sq * 0.5), k * (1 + sq), k * (1 - sq * 0.5))
		fp.CFrame = CN(a + tp) * fc * CN(0, -fsz.Y * k * 0.3, 0)
	end
	step()
	if (arms[id] :: any) == stop then
		conn = RunService.RenderStepped:Connect(Theme.bind(step))
	end
end
RichFX.gooArm = gooArm

------------------------------------------------------------ 風
local MINT, WDEEP = PAL.wind[1], PAL.wind[3]
local function tornado(g: Vector3, h: number, r0: number, r_: number, dur: number, f: number?)
	local n = 6
	local waves = math.max(1, math.floor(dur / 0.09))
	every(waves, 0.09, function(w)
		n = H.busy() > 0.5 and 3 or 6
		for i = 0, n - 1 do
			local k = i / (n - 1)
			local r = r0 + (r_ - r0) * k
			local a = w * 130 + i * 50
			crescent(g + V((f or 0) * w * 0.6 + math.sin(w + i * 0.7) * 0.25, h * k, 0.3), r, r * 0.26, math.sin(i * 2 + w) * 6, a, a + 200, 0.4 + k * 0.2, i % 3 == 0 and WHITE or MINT, 0.04, 0.2, WHITE)
		end
	end)
	oval(g + V(0, 0.15, 0.6), r0, 0.15, r_ * 1.7, 0.5, WHITE, 0.35)
end
-- 長い 風の すじ
local function gust(b: Vector3, f: number, len: number, n: number)
	n = math.ceil(n * (1 - 0.6 * H.busy()))
	for i = 1, n do
		task.delay(rnd() * 0.07, function()
			local y = r1() * 2.2
			local l = len * (0.6 + rnd() * 0.5)
			arc(b + V(f * l * 0.5, y, r1() * 0.5), l * 0.5, 0.35 + rnd() * 0.7, r1() * 6, 180, i % 2 == 0 and 10 or 350, 0.26, i % 3 == 0 and WHITE or MINT, 0.07, 0.26, f)
		end)
	end
end
local function airRings(b: Vector3, f: number, n: number, r: number, gap: number)
	every(n, 0.03, function(i)
		oval(b + V(f * i * gap, 0, 0.3), r * 0.12, r * 0.45, r * (0.24 + i * 0.05), r * (0.8 + i * 0.16), i % 2 == 0 and WHITE or MINT, 0.28, 0.24)
	end)
end

------------------------------------------------------------ 宇宙
local GAL, GOLD, NIGHT = PAL.galaxy[1], PAL.galaxy[2], PAL.galaxy[3]
-- キラッと ひかる 4つの とげの 星
local function star(c: Vector3, s: number, col: Color3, t: number, spin: number?)
	local a0 = (spin or 0.4) * 0.6 + r1() * 0.15
	for i = 0, 3 do
		local a = a0 + i * math.pi / 2
		tongue(c, V(math.cos(a), math.sin(a), 0) * s * (i % 2 == 0 and 1.15 or 0.95), s * 0.34, WHITE, t, 0.15, Vector3.zero)
		if s > 0.8 then
			local b = a + math.pi / 4
			tongue(c, V(math.cos(b), math.sin(b), 0) * s * 0.62, s * 0.34, col, t * 0.9, 0, Vector3.zero)
		end
	end
	if s > 0.8 then
		tongue(c, V(math.cos(a0), math.sin(a0), 0) * s * 0.7, s * 0.5, col, t, -0.1, Vector3.zero)
		tongue(c, V(-math.cos(a0), -math.sin(a0), 0) * s * 0.7, s * 0.5, col, t, -0.1, Vector3.zero)
	end
end
local function starDust(c: Vector3, n: number, r: number)
	for i = 1, n do
		local a = rnd() * math.pi * 2
		local d = rnd() * r
		task.delay(rnd() * 0.1, function()
			star(c + V(math.cos(a), math.sin(a), 0) * d, 0.3 + rnd() * 0.45, i % 2 == 0 and GOLD or GAL, 0.35)
		end)
	end
end
local function planet(c: Vector3, s: number, go: Vector3, t: number, col: Color3?)
	local p = part(V(s, s, s), CN(c), col or GAL, BALL, MAT.SmoothPlastic)
	local q = part(V(s, s, s) * 1.12, CN(c), col or GAL, BALL)
	q.Transparency = 0.7
	for _, d in { p, q } do
		TweenService:Create(d, TweenInfo.new(t, BI, Enum.EasingDirection.In), { CFrame = CN(c + go) }):Play()
		Debris:AddItem(d, t)
	end
	every(math.max(2, math.floor(t / 0.04)), 0.04, function()
		oval(p.Position, s * 0.95, s * 0.24, s * 0.9, s * 0.2, GOLD, 0.09, 0.16, 18)
	end)
end
local function meteor(from: Vector3, to: Vector3, s: number, t: number)
	local p = part(V(s, s, s), CN(from), rgb(255, 240, 200), BALL)
	TweenService:Create(p, TweenInfo.new(t, BI, Enum.EasingDirection.In), { CFrame = CN(to) }):Play()
	Debris:AddItem(p, t)
	local d = to - from
	every(7, t / 7, function(i)
		local k = (i / 7) ^ 2
		local at = from + d * k
		local tl = part(V(s * 2.6, s * 0.7, 0.2), CN(at) * A(0, 0, math.atan2(d.Y, d.X)), i % 2 == 0 and GAL or GOLD)
		tl.Transparency = 0.2
		fade(tl, 0.25, { Size = V(s * 1.6, 0.04, 0.2) })
	end)
	task.delay(t, function()
		star(to, s * 1.7, GOLD, 0.3)
		halo(to, s, s * 4.5, GAL, 0.3)
		toss(to, 6, 0.35, GOLD, MAT.Neon, s * 3, s * 1.6, 0.5)
	end)
end
local function blackHole(c: Vector3, r: number, t: number)
	c += Theme.back(math.max(0, r - 2) * 0.7)
	local p = part(V(r, r, r) * 0.2, CN(c), rgb(8, 2, 20), BALL, MAT.SmoothPlastic)
	grow(p, 0.15, { Size = V(r, r, r) })
	task.delay(t, function()
		fade(p, 0.12, { Size = V(0.1, 0.1, 0.1) })
	end)
	Debris:AddItem(p, t + 0.3)
	every(math.max(2, math.floor(t / 0.06)), 0.06, function(i)
		crescent(c + V(0, 0, 0.3), r * 1.25, r * 0.36, 16, i * 95, i * 95 + 190, 0.4, i % 2 == 0 and GAL or GOLD, 0.04, 0.16)
		for _ = 1, 3 do
			local a = rnd() * math.pi * 2
			local v = V(math.cos(a), math.sin(a), 0)
			local s = part(V(1.3, 0.1, 0.1), CN(c + v * r * 2.4) * A(0, 0, a), rnd() < 0.5 and GOLD or WHITE)
			TweenService:Create(s, TweenInfo.new(0.2, BI, Enum.EasingDirection.In), { CFrame = CN(c + v * r * 0.5) * A(0, 0, a + 1), Size = V(0.2, 0.04, 0.1) }):Play()
			Debris:AddItem(s, 0.2)
		end
	end)
end

------------------------------------------------------------ 影
local VIO, MAG, INK = PAL.shadow[1], PAL.shadow[2], PAL.shadow[3]
local function darkCut(c: Vector3, rx: number, ry: number, tilt: number, a0: number, a1: number, w: number, f: number, sweep: number?, t: number?)
	arc(c, rx, ry, tilt, a0, a1, w, VIO, sweep or 0.045, t or 0.24, f, INK)
	task.delay(0.02, function()
		arc(c + V(0, 0, 0.15), rx * 1.08, ry * 1.08, tilt, a0, a1, w * 0.22, MAG, sweep or 0.045, (t or 0.24) * 0.8, f, WHITE)
	end)
end
local function ink(c: Vector3, n: number, s: number, up: number?)
	for i = 1, n do
		local z = s * (0.5 + rnd() * 0.7)
		local p = part(V(z, z, z), CN(c + V(r1() * s, r1() * s * 0.6, -0.4)), i % 3 == 0 and rgb(70, 20, 110) or INK, BALL, MAT.SmoothPlastic)
		p.Transparency = 0.15
		fade(p, 0.35 + rnd() * 0.25, { CFrame = p.CFrame + V(r1() * s * 1.3, (up or 0.6) + rnd() * s, 0), Size = V(z, z, z) * 0.35 }, Enum.EasingStyle.Quart)
	end
end
-- 一直線の 斬撃（すれちがい斬り）
local function slashLine(c: Vector3, len: number, ang: number, w: number, t: number)
	local cf = CN(c) * A(0, 0, math.rad(ang))
	for i, d in { { VIO, w }, { INK, w * 0.6 }, { WHITE, w * 0.14 } } do
		local p = part(V(len * 0.1, d[2] :: number, 0.1 + i * 0.05), cf, d[1] :: Color3)
		grow(p, 0.05, { Size = V(len, d[2] :: number, 0.1 + i * 0.05) }, Q)
		task.delay(0.06, function()
			fade(p, t, { Size = V(len * 1.1, 0.02, 0.1) }, BI)
		end)
		Debris:AddItem(p, t + 0.2)
	end
end
local function clone(m: Model?, off: Vector3, t: number, al: number?)
	MoveFX.afterimage(m, rgb(120, 40, 200), off, t, al or 0.45)
end
local function eyes(c: Vector3, s: number)
	for _, k in { 1, -1 } do
		local p = part(V(s * 0.9, 0.05, 0.1), CN(c + V(k * s * 0.7, 0, 1)) * A(0, 0, k * 0.35), MAG)
		grow(p, 0.08, { Size = V(s * 0.9, s * 0.3, 0.1) }, B)
		task.delay(0.22, function()
			fade(p, 0.15, { Size = V(s * 1.4, 0.02, 0.1) })
		end)
		Debris:AddItem(p, 0.6)
	end
end

------------------------------------------------------------ わざ ごとの くみあわせ
type Hit = (Model?, Vector3, Vector3, number, number, any) -> ()
type Pre = (Model?, Vector3, number, any) -> ()
local R: { [string]: any } = (MoveFX :: any).RICH
local function def(name: string, pre: Pre?, hit: Hit)
	R[name] = { pre = pre, hit = hit }
end
local function tr(job: string, limb: string, foot: boolean?): Pre
	return function(m, _b, _f, mv)
		trail(m, limb, job, mv, foot and 0.34 or 0.3, foot)
	end
end

-- フレイム
def("flame1", tr("flame", "RightHand"), function(m, c, b, f, r, _)
	explode(c + V(f * 0.5, 0, -0.4), r * 0.5, 2, 0.75)
	speedLines(b, f, FIRE[3], 3, 5)
end)
def("flame2", tr("flame", "LeftHand"), function(m, c, b, f, r, _)
	flameArc(c - V(f * 1.2, 0.2, 0), r * 1.2, r * 1.1, 0, -80, 70, 1.1, f, 0.05)
	toss(c, 6, 0.24, FIRE[2], MAT.Neon, 3, 3, 0.5)
end)
def("flame3", function(m, b, f, mv)
	trail(m, "RightFoot", "flame", mv, 0.4, true)
	task.delay(mv.Startup * 0.7, function()
		jet(m, "RightFoot", b, V(-f, -0.25, 0), mv.Active + 0.12, 1.1)
	end)
end, function(m, c, b, f, r, _)
	explode(c, r * 0.8, 4)
	arc(c - V(f * 0.8, 0, 0), r * 1.3, r * 1.3, 0, 80, -80, 0.8, FIRE[3], 0.05, 0.22, f, FIRE[2])
end)
def("flameSide", function(m, b, f, mv)
	-- 手の 中に 火の玉が ふくらむ
	every(6, mv.Startup / 7, function(i)
		local p = limbPos(m, "RightHand", b)
		local s = 0.6 + i * 0.28
		local q = part(V(s, s, s), CN(p), FIRE[2], BALL)
		fade(q, 0.08, { Size = V(s, s, s) * 1.2 })
		lick(p + V(r1() * 1.6, r1() * 1.6, 0), 0.5, V(0, 0.4, 0), 0.15, 2)
	end)
end, function(m, c, b, f, r, _)
	for i = 0, 5 do
		task.delay(i * 0.018, function()
			local p = b + V(f * (1.6 + i * 1.15), 0.4, 0)
			for _ = 1, 4 do
				lick(p + V(0, r1() * (0.4 + i * 0.24), 0), 1.1 + i * 0.32, V(f * (1.8 + rnd() * 2), r1() * (0.5 + i * 0.25), 0), 0.3, 1 + math.floor(i / 3))
			end
		end)
	end
	oval(b + V(f * 2, 0.4, 0.4), 0.3, 0.8, 1.2, 4, FIRE[2], 0.26, 0.4)
	task.delay(0.07, explode, c + V(f * 1, 0, 0), r * 0.95, 7)
	dust(floorAt(b, m), -f, 9, 1)
end)
def("flameUp", nil, function(m, c, b, f, r, _)
	firePillar(floorAt(b, m) or (b - V(0, 2.8, 0)), 9, r * 0.75)
end)
def("flameSp1", tr("flame", "RightHand"), function(m, c, b, f, r, _)
	local p = b + V(f * 2, 0.8, 0.4)
	oval(p, 0.2, 0.6, 0.8, 2.4, FIRE[2], 0.22, 0.34)
	for _ = 1, 4 do
		lick(p, 0.5, V(f * rnd() * 2, r1() * 2.4, 0), 0.2, 2)
	end
	dust(floorAt(b, m), -f, 4, 0.8)
end)
def("flameSp2", function(m, b, f, mv)
	trail(m, "RightHand", "flame", mv, 0.45)
	dust(floorAt(b, m), 0, 6, 0.8)
end, function(m, c, b, f, r, mv)
	every(5, mv.Active / 4, function(i)
		local p = rootPos(m, b) + V(f * 0.5, -1.4 + i * 1.1, 0.3)
		flameArc(p, 2.1 - i * 0.16, 0.7, 12, i % 2 == 0 and 200 or -20, i % 2 == 0 and -20 or 200, 1, f, 0.04)
	end)
	jet(m, "RightHand", b, V(0, 1, 0), mv.Active + 0.1, 1.2)
end)
def("flameSp3", function(m, b, f, mv)
	-- まわりの 熱を すいこむ
	every(10, mv.Startup / 12, function()
		local a = rnd() * math.pi * 2
		local p = rootPos(m, b) + V(math.cos(a), math.sin(a), 0) * 5
		local q = part(V(0.6, 0.6, 0.6), CN(p), FIRE[rnd(2, 4)], BALL)
		TweenService:Create(q, TweenInfo.new(0.14, BI, Enum.EasingDirection.In), { CFrame = CN(rootPos(m, b)), Size = V(0.1, 0.1, 0.1) }):Play()
		Debris:AddItem(q, 0.14)
	end)
end, function(m, c, b, f, r, _)
	explode(b + V(f * 1.2, 0.6, 0), r * 0.9, 8)
	-- まわりへ つぎつぎに ゆうばく（1コマに かためない）
	for i = 0, 4 do
		task.delay(0.05 + i * 0.035, function()
			local a = i * 2.4 + 0.3
			explode(b + V(f * 1.2 + math.cos(a) * r * 0.9, 0.6 + math.sin(a) * r * 0.7, 0), r * 0.4, 1)
		end)
	end
	local g = floorAt(b, m)
	if g then
		oval(g + V(0, 0.2, 0.8), 1, 0.2, r * 2.2, 0.8, FIRE[2], 0.35, 0.4)
		dust(g, 1, 7, 1.2)
		dust(g, -1, 7, 1.2)
	end
end)
-- 空中 落下：炎の すい星
do
	local D = MoveFX._h.DIVE.diveComet
	D.build = function(add, _f)
		for k = 1, 3 do
			local col = FIRE[5 - k]
			for i = -2, 2 do
				local len = (7.4 - math.abs(i) * 1.7) * (1.2 - k * 0.2)
				local w = 2.5 - k * 0.45
				local lean = CN(i * (1.15 - k * 0.12), -3.2 + math.abs(i) * 0.75 + k * 0.15, k * 0.3 - 0.9) * A(0, 0, math.rad(i * 5))
				for _, sd in { 1, -1 } do
					local rot = CFrame.fromMatrix(Vector3.zero, V(0, 0, sd), V(0, 1, 0), V(-sd, 0, 0))
					add(wedge(V(0.3, len, w / 2), col, MAT.Neon), lean * CN(sd * w / 4, len / 2, 0) * rot)
				end
			end
		end
		local nose = part(V(4.4, 4.4, 4.4), CFrame.identity, FIRE[3], BALL)
		add(nose, CN(0, -2.3, -1.2))
		local hot = part(V(2.6, 2.6, 2.6), CFrame.identity, FIRE[2], BALL)
		add(hot, CN(0, -3, 0.2))
	end
	D.spin = function(t, _f)
		return A(0, 0, math.sin(t * 46) * 0.06)
	end
	D.trail = function(pos, _f)
		lick(pos + V(r1() * 1.6, 3, -0.6), 1.7, V(r1(), 3.4, 0), 0.3, 2)
	end
	D.land = function(at, _f)
		explode(at + V(0, 1.2, 0), 3.4, 7)
		for i = -4, 4 do
			if i ~= 0 then
				task.delay(math.abs(i) * 0.045, function()
					local h = 6.4 - math.abs(i) * 0.9
					tongue(at + V(i * 1.9, -0.3, 0), V(i * 0.25, h, 0), 1.9, FIRE[4], 0.42, 0, V(0, 1.4, 0))
					tongue(at + V(i * 1.9, -0.3, 0), V(i * 0.2, h * 0.62, 0), 1.2, FIRE[2], 0.36, 0.3, V(0, 1, 0))
				end)
			end
		end
		oval(at + V(0, 0.1, 0.8), 1, 0.2, 9, 1, FIRE[2], 0.36, 0.5)
	end
end
def("flameRise", nil, function(m, c, b, f, r, mv)
	explode((floorAt(b, m) or b - V(0, 2, 0)) + V(0, 0.6, 0), 1.7, 5)
	jet(m, "RightHand", b, V(0.12, -1, 0), 0.42, 1.2)
	jet(m, "LeftHand", b, V(-0.12, -1, 0), 0.42, 1.2)
end)

-- マグネット
def("magnet1", tr("magnet", "RightHand"), function(m, c, b, f, r, _)
	fieldLines(c, r * 0.8, 0.2, true)
	magArcs(c, 2.2, 3)
end)
def("magnet2", tr("magnet", "LeftHand"), function(m, c, b, f, r, _)
	tunnel(b + V(f * 1.6, 0.5, 0), f, 4, 1.4, 2.4, 0.9, true)
	scrap(c, 5, 3.4, false, 0.18, f)
end)
def("magnet3", tr("magnet", "RightFoot", true), function(m, c, b, f, r, _)
	oval(c, 0.4, 1, 1.4, 4, RED, 0.28, 0.4)
	oval(c + V(f * 0.8, 0, 0), 0.3, 0.8, 1.1, 3, BLUE, 0.28, 0.4)
	scrap(c, 9, 4.5, false, 0.22, f)
	magArcs(c, 3.2, 5)
end)
def("magnetSide", function(m, b, f, mv)
	scrap(b + V(f * 1.4, 0.4, 0), 12, 6, true, mv.Startup * 0.85)
	every(4, mv.Startup / 5, function()
		bolt(limbPos(m, "RightHand", b), limbPos(m, "LeftHand", b) + V(0, 1.2, 0), rnd() < 0.5 and RED or BLUE, 4, 0.7, 0.07)
	end)
end, function(m, c, b, f, r, _)
	tunnel(b + V(f * 1.6, 0.5, 0), f, 7, 1.6, 4.4, 1, true)
	scrap(b + V(f * 1.5, 0.5, 0), 14, 9, false, 0.28, f)
	fieldLines(c, r * 1.1, 0.28, true)
	magArcs(c, 4, 6)
	dust(floorAt(b, m), -f, 10, 1)
end)
def("magnetUp", tr("magnet", "RightHand"), function(m, c, b, f, r, _)
	every(5, 0.03, function(i)
		oval(b + V(f * 0.8, -1.6 + i * 1.5, 0.3), 0.5, 0.15, 2.4 - i * 0.2, 0.6, i % 2 == 0 and RED or BLUE, 0.26, 0.28)
	end)
	scrap(c, 6, 3, false, 0.25)
end)
def("magnetSp1", nil, function(m, c, b, f, r, mv)
	tunnel(b + V(f * 2, 0.5, 0), f, 8, 1, 4, 1.25, false)
	scrap(b + V(f * 1.6, 0.5, 0), 14, 9, true, mv.Active + 0.06, f)
	every(4, 0.045, function()
		bolt(limbPos(m, "RightHand", b), c + V(r1() * 2, r1() * 2, 0), BLUE, 7, 1, 0.1)
	end)
end)
def("magnetSp2", function(m, b, f, mv)
	trail(m, "RightHand", "magnet", mv, 0.5)
	-- 頭の上で 鉄の ハンマーに なる
	scrap(b + V(0, 4, 0), 12, 5, true, mv.Startup * 0.8)
end, function(m, c, b, f, r, _)
	arc(b + V(f * 0.4, 0.8, 0.5), r * 1.25, r * 1.25, 0, 115, -40, 1.2, RED, 0.045, 0.28, f)
	arc(b + V(f * 0.4, 0.8, 0.4), r * 1.45, r * 1.45, 0, 115, -40, 0.5, BLUE, 0.05, 0.3, f)
	task.delay(0.045, function()
		local g = floorAt(b + V(f * 2, 0, 0), m)
		if g then
			quake(g + V(f, 0, 0), 4)
		end
		scrap(c, 12, 5, false, 0.28)
		magArcs(c, 4, 6)
	end)
end)
def("magnetSp3", function(m, b, f, mv)
	scrap(b, 16, 7, true, mv.Startup * 0.85)
	fieldLines(b, 3.4, mv.Startup * 0.6, false)
end, function(m, c, b, f, r, _)
	local p = b + V(f * 0.8, 0.5, 0)
	halo(p, 1.5, r * 3.2, RED, 0.34)
	task.delay(0.05, halo, p, 1.2, r * 2.6, BLUE, 0.34)
	fieldLines(p, r * 1.15, 0.34, true)
	scrap(p, 22, r * 2, false, 0.32)
	magArcs(p, r * 1.4, 9)
	impactStar(p, 2.4, WHITE)
	local g = floorAt(b, m)
	dust(g, 1, 8, 1.2)
	dust(g, -1, 8, 1.2)
end)
def("magnetRise", tr("magnet", "RightHand"), function(m, c, b, f, r, mv)
	every(6, 0.05, function(i)
		oval(rootPos(m, b) - V(0, 1.6, 0), 1.6, 0.45, 0.6, 0.16, i % 2 == 0 and RED or BLUE, 0.3, 0.3)
	end)
	scrap(b - V(0, 1.5, 0), 8, 3, false, 0.25)
end)

-- プラント
def("plant1", nil, function(m, c, b, f, r, _)
	vine(b + V(f * 1.4, 0.8, 0), c + V(f * r * 0.7, -0.3, 0), 1.8, 0.42, 0.045, 0.1)
	arc(c - V(f * 1.6, 0, 0), r * 1.4, r * 0.9, -10, 95, -55, 0.45, LEAF, 0.05, 0.2, f)
	leaves(c + V(f, 0, 0), 5, 2, f)
end)
def("plant2", nil, function(m, c, b, f, r, _)
	vine(b + V(f * 1.4, 0.4, 0), c + V(f * r * 0.6, 0.9, 0), -2, 0.42, 0.045, 0.1)
	arc(c - V(f * 1.6, 0, 0), r * 1.4, r * 0.95, 10, -75, 85, 0.45, LEAF, 0.05, 0.2, f)
	leaves(c + V(f, 0, 0), 5, 2, f)
end)
def("plant3", tr("plant", "RightFoot", true), function(m, c, b, f, r, _)
	local p = b + V(f * 0.6, -1.2, 0.4)
	arc(p, r * 1.4, r * 0.42, 4, -200, 20, 0.8, LEAF, 0.06, 0.26, f)
	arc(p, r * 1.65, r * 0.55, 4, -190, 10, 0.35, PAL.plant[2], 0.07, 0.28, f)
	leaves(c, 14, 3, f)
	dust(floorAt(b, m), f, 5, 0.8)
end)
def("plantSide", function(m, b, f, mv)
	leaves(b + V(-f, 1.5, 0), 5, 2)
end, function(m, c, b, f, r, _)
	vine(b + V(f * 1.2, 1, 0), c + V(f * r * 0.8, -1, 0), 4.2, 0.75, 0.05, 0.22, true)
	arc(b + V(f * 1.8, 0.6, 0.4), r * 1.5, r * 1.2, 0, 125, -40, 0.7, LEAF, 0.055, 0.28, f)
	task.delay(0.055, function()
		flower(c + V(f * 1.2, 0, 0.6), 2.1, 0.16)
		leaves(c + V(f, 0, 0), 14, 4, nil, rgb(240, 60, 100))
		dust(floorAt(c, m), f, 7, 1)
	end)
end)
def("plantUp", nil, function(m, c, b, f, r, _)
	local g = floorAt(b, m) or b - V(0, 2.8, 0)
	for i = -1, 1 do
		vine(g + V(f * 0.8 + i * 1.1, -0.3, 0), g + V(f * 0.8 + i * 0.5, 8.6 - math.abs(i) * 1.4, 0.2), 0, 0.72, 0.08, 0.22, true)
	end
	task.delay(0.07, flower, g + V(f * 0.8, 8.4, 0.6), 1.7, 0.2)
	leaves(c, 8, 3)
	dust(g, 0, 6, 0.8)
end)
def("plantSp1", nil, function(m, c, b, f, r, mv)
	local h = b + V(f * 1.6, 0.6, 0)
	vine(h, c + V(f * 2, 0.8, 0), 2.6, 0.5, 0.06, mv.Active + 0.06)
	vine(h, c + V(f * 2, -0.8, 0), -1.6, 0.42, 0.06, mv.Active + 0.06)
	task.delay(0.06, function()
		oval(c + V(f * 1.4, 0, 0.3), 0.8, 2.2, 0.3, 0.9, LEAF, 0.3, 0.45)
		leaves(c, 7, 2, -f)
	end)
end)
def("plantSp2", nil, function(m, c, b, f, r, mv)
	every(5, mv.Active / 5, function(i)
		local p = rootPos(m, b) + V(f * 0.4, -0.6 + i * 0.5, 0.4)
		local s = i % 2 == 0
		crescent(p, r * 1.3, r * 0.4, s and 8 or -8, s and 200 or -20, s and -20 or 200, 0.6, LEAF, 0.045, 0.22)
		crescent(p, r * 1.55, r * 0.5, s and -8 or 8, s and 190 or -10, s and -10 or 190, 0.3, PAL.plant[2], 0.05, 0.24)
		leaves(p, 5, r, nil, i % 2 == 0 and PAL.plant[2] or nil)
	end)
	for i = 1, 6 do
		local a = i / 6 * 360
		spike(b + V(f * 0.4 + math.cos(math.rad(a)) * r * 0.8, 0.3 + math.sin(math.rad(a)) * r * 0.3, 0.3), a, 1.5, 0.45, rgb(220, 60, 100), MAT.SmoothPlastic, 0, 0.12, i * 0.02)
	end
end)
def("plantSp3", function(m, b, f, mv)
	leaves(b, 6, 2.4)
end, function(m, c, b, f, r, _)
	local p = b + V(f * 1.8, 0.8, 0.2)
	flower(p + V(0, 0.4, -1.4), r * 0.95, 0.36)
	halo(p, 1.5, r * 3, PAL.plant[2], 0.36)
	leaves(p, 24, r * 1.4, nil, nil)
	leaves(p, 10, r * 1.5, nil, PAL.plant[2])
	local g = floorAt(b, m)
	if g then
		roots(g, f, 4, 7, 2.6)
		roots(g, -f, 2, 3.5, 2)
	end
end)
def("plantRise", nil, function(m, c, b, f, r, mv)
	vine(b + V(0, 1.6, 0), b + V(f * 1.2, 11, 0), 0, 0.5, 0.05, 0.3)
	leaves(b, 10, 2.6)
	dust(floorAt(b, m), 0, 7, 0.9)
end)

-- ロック
def("rock1", tr("rock", "RightHand"), function(m, c, b, f, r, _)
	chunks(c, 7, 0.75, stone(), MAT.Slate, 3.4, 0.4)
	arc(c - V(f * 1.4, 0, 0), r * 1.2, r * 0.8, 0, 90, -70, 0.9, PAL.rock[2], 0.06, 0.22, f)
	oval(c, 0.3, 0.8, 1, 2.8, PAL.rock[1], 0.24, 0.34)
	dust(floorAt(b, m), -f, 6, 1)
end)
def("rock2", tr("rock", "RightHand"), function(m, c, b, f, r, _)
	chunks(c, 7, 0.75, stone(), MAT.Slate, 3.4, 0.4)
	arc(c - V(f * 1.4, 0, 0), r * 1.3, r * 0.55, 6, -160, 40, 0.95, PAL.rock[2], 0.06, 0.24, f)
	dust(floorAt(b, m), f, 6, 1)
end)
def("rock3", function(m, b, f, mv)
	trail(m, "RightHand", "rock", mv, 0.5)
	-- 頭の上に 大岩
	local p = boulder(b + V(-f * 0.6, 1.5, -0.6), 2.1, mv.Startup + 0.05)
	grow(p, mv.Startup, { CFrame = CN(b + V(-f * 0.3, 4.6, 0.2)) * A(1, 1, 0) }, BI)
end, function(m, c, b, f, r, _)
	arc(b + V(f * 0.4, 0.8, 0.4), r * 1.3, r * 1.3, 0, 115, -40, 1.5, PAL.rock[2], 0.05, 0.28, f)
	task.delay(0.04, function()
		local g = floorAt(b + V(f * 1.8, 0, 0), m)
		if g then
			quake(g + V(f, 0, 0), 4.6)
			slabs(g + V(f, 0, 0), f, 2.5, 3, 1.9, PAL.rock[1])
		end
		chunks(c - V(0, 1, 0), 12, 1, stone(), MAT.Slate, 5, 0.5)
	end)
end)
def("rockSide", function(m, b, f, mv)
	every(4, mv.Startup / 4, function()
		dust(floorAt(b, m), -f, 3, 0.9)
	end)
end, function(m, c, b, f, r, mv)
	-- 体の 前に 岩の たて
	every(4, mv.Active / 4, function()
		local p = rootPos(m, b)
		dust(floorAt(p, m), -f, 5, 1.2)
		toss(p - V(f, 1.6, 0), 3, 0.6, stone(), MAT.Slate, 3, 2.6, 0.5, nil, -f)
	end)
	task.delay(mv.Active * 0.4, function()
		local p = rootPos(m, b) + V(f * 2.2, 0.2, 0.3)
		for i = -2, 2 do
			spike(p + V(-f * 0.4, i * 0.55, 0), (f > 0 and 0 or 180) + i * 16 * f, 2 - math.abs(i) * 0.3, 1.1, stone(), MAT.Slate, 0, 0.16)
		end
		oval(p + V(f, 0, 0), 0.5, 1.4, 1.5, 4.6, PAL.rock[1], 0.28, 0.45)
		chunks(p, 10, 0.9, stone(), MAT.Slate, 4.4, 0.45)
	end)
	speedLines(b, f, PAL.rock[2], 5, 9)
end)
def("rockUp", tr("rock", "RightHand"), function(m, c, b, f, r, _)
	local g = floorAt(b + V(f * 1.2, 0, 0), m)
	if g then
		spike(g + V(f * 0.9, -0.4, 0), 90, 7.2, 2.6, stone(), MAT.Slate, 0, 0.26)
		spike(g + V(f * 2, -0.4, -0.3), 76, 4.4, 1.8, stone(), MAT.Slate, 0, 0.24, 0.02)
		spike(g + V(-f * 0.2, -0.4, -0.3), 104, 4, 1.7, stone(), MAT.Slate, 0, 0.24, 0.02)
		quake(g + V(f, 0, 0), 3.4)
	else
		chunks(c, 12, 0.9, stone(), MAT.Slate, 4, 0.45)
	end
end)
def("rockSp1", function(m, b, f, mv)
	local g = floorAt(b, m)
	if g then
		quake(g + V(f * 0.6, 0, 0), 2)
		local p = boulder(g + V(f * 0.6, 0.2, 0.3), 2.8, mv.Startup)
		grow(p, mv.Startup * 0.85, { CFrame = CN(b + V(-f * 0.4, 4.3, 0.3)) * A(1, 2, 1) }, BI)
	end
end, function(m, c, b, f, r, _)
	oval(b + V(f * 2, 1.2, 0.3), 0.3, 0.8, 1, 3, PAL.rock[2], 0.24, 0.34)
	chunks(b + V(f * 1.6, 1.4, 0), 6, 0.5, stone(), MAT.Slate, 2.6, 0.4)
	dust(floorAt(b, m), -f, 7, 1)
end)
def("rockSp2", tr("rock", "RightHand"), function(m, c, b, f, r, _)
	task.delay(0.03, function()
		local g = floorAt(b + V(f * 1.6, 0, 0), m) or (b + V(f * 1.6, -2.8, 0))
		quake(g + V(f * 0.8, 0, 0), 5)
		slabs(g + V(f * 0.8, 0, 0), f, 5, 5, 3, PAL.rock[1])
		slabs(g + V(f * 0.8, 0, 0), -f, 3, 3, 2, PAL.rock[1])
		impactStar(g + V(f * 0.8, 0.6, 0), 2.6, PAL.rock[1], V(0, 1, 0))
	end)
end)
def("rockSp3", function(m, b, f, mv)
	every(5, mv.Startup / 6, function()
		toss((floorAt(b, m) or b) + V(r1() * 3, 0.2, 0.3), 2, 0.4, stone(), MAT.Slate, 0.4, 1.4, 0.4)
	end)
end, function(m, c, b, f, r, _)
	local g = floorAt(b + V(f, 0, 0), m) or (b + V(f, -2.8, 0))
	quake(g, 7)
	slabs(g, f, 11, 9, 4.2, PAL.rock[1])
	slabs(g, -f, 4.5, 4, 2.4, PAL.rock[1])
	task.delay(0.08, function()
		-- われめから マグマ
		for i = 1, 5 do
			local p = part(V(0.5, 0.4, 0.4), CN(g + V(f * i * 1.9, 0.2, 0.9)), rgb(255, 120, 40))
			fade(p, 0.4, { Size = V(0.08, 6.5 - i * 0.7, 0.3), CFrame = p.CFrame + V(0, 3 - i * 0.3, 0) }, Q)
			toss(g + V(f * i * 1.9, 0.4, 0.7), 2, 0.4, rgb(255, 150, 50), MAT.Neon, 1.4, 3, 0.6)
		end
	end)
	impactStar(g + V(0, 0.6, 0), 3.4, PAL.rock[1], V(f * 0.4, 1, 0))
end)
def("rockRise", nil, function(m, c, b, f, r, mv)
	local g = floorAt(b, m) or b - V(0, 2.6, 0)
	quake(g, 4)
	for i = -2, 2 do
		spike(g + V(i * 1.1, -0.3, 0), 90 - i * 10, 3.4 - math.abs(i) * 0.6, 1.4, stone(), MAT.Slate, 0, 0.24, math.abs(i) * 0.02)
	end
	every(7, 0.045, function()
		local p = rootPos(m, b) - V(0, 2.4, 0)
		lick(p, 1.6, V(r1() * 0.6, -2.4, 0), 0.32, 3)
		toss(p, 2, 0.4, rgb(255, 150, 50), MAT.Neon, 1.6, 0.8, 0.45)
	end)
end)

-- アイス
local function slideFrost(m: Model?, b: Vector3, f: number, len: number)
	local g = floorAt(b, m)
	if g then
		local p = part(V(0.5, 0.08, 1.6), CN(g + V(0, 0.06, 0.4)), ICE, nil, MAT.Glass)
		p.Transparency = 0.2
		grow(p, 0.16, { Size = V(len, 0.08, 1.6), CFrame = CN(g + V(f * len / 2, 0.06, 0.4)) }, Q)
		task.delay(0.35, function()
			fade(p, 0.35, {})
		end)
		Debris:AddItem(p, 1)
		for i = 1, 4 do
			spike(g + V(f * len * i / 5, 0, 0.9), 90 + r1() * 24, 0.8 + rnd() * 0.5, 0.36, FROST, MAT.Glass, 0.1, 0.2, i * 0.025)
		end
	end
end
def("ice1", tr("ice", "RightHand"), function(m, c, b, f, r, _)
	local an = f > 0 and 0 or 180
	spike(b + V(f * 2.2, 0.5, 0.3), an, 4.2, 0.8, ICE, MAT.Glass, 0.1, 0.1)
	spike(b + V(f * 2.2, 0.5, 0.75), an, 4, 0.22, WHITE, MAT.Neon, 0, 0.06)
	oval(b + V(f * 2.6, 0.5, 0.3), 0.15, 0.4, 0.5, 1.7, FROST, 0.2)
	snow(c, 7, 1.6)
end)
def("ice2", tr("ice", "RightHand"), function(m, c, b, f, r, _)
	local an = f > 0 and 52 or 128
	spike(b + V(f * 1.6, 0.4, 0.3), an, 4.8, 0.9, ICE, MAT.Glass, 0.1, 0.1)
	spike(b + V(f * 1.6, 0.4, 0.75), an, 4.6, 0.24, WHITE, MAT.Neon, 0, 0.06)
	arc(b + V(f * 1.2, 0, 0.3), r * 1.3, r * 1.3, 0, -30, 80, 0.35, ICE, 0.05, 0.24, f)
	snow(c, 7, 1.6)
end)
def("ice3", function(m, b, f, mv)
	trail(m, "RightFoot", "ice", mv, 0.4, true)
	slideFrost(m, b, f, 6)
end, function(m, c, b, f, r, _)
	local g = floorAt(c, m)
	if g then
		crystals(g + V(f * 0.8, -0.2, 0), f > 0 and 60 or 120, 26, 4, 3.4, 0.9, 0.16)
	end
	arc(b + V(f, -1.4, 0.4), r * 1.4, r * 0.4, 0, -170, 30, 0.55, ICE, 0.05, 0.24, f)
	mist(c - V(0, 1.4, 0), 7, 2.6, f)
end)
def("iceSide", function(m, b, f, mv)
	slideFrost(m, b - V(f * 1.5, 0, 0), f, 4)
	snow(b, 10, 3)
end, function(m, c, b, f, r, _)
	flake(b + V(f * 2.4, 0.6, 0.8), 2.2, 0.35)
	for i = 0, 3 do
		task.delay(i * 0.022, function()
			crystals(b + V(f * (2.4 + i * 1.5), 0.4, 0), f > 0 and 0 or 180, 40, 3, 2.6 + i * 0.4, 0.8 + i * 0.12, 0.2)
		end)
	end
	mist(b + V(f * 4, 0, 0), 12, 4, f)
	oval(b + V(f * 2.4, 0.5, 0.3), 0.3, 0.8, 1, 3.4, ICE, 0.28, 0.35)
end)
def("iceUp", nil, function(m, c, b, f, r, _)
	local g = floorAt(b, m) or b - V(0, 2.8, 0)
	crystals(g - V(0, 0.4, 0), 90, 16, 5, 9.5, 1.5, 0.26)
	flake(g + V(0, 9.4, 0.8), 1.9, 0.35)
	mist(g + V(0, 0.6, 0), 8, 3.4)
	snow(c, 14, 3)
end)
def("iceSp1", tr("ice", "RightHand"), function(m, c, b, f, r, _)
	flake(b + V(f * 2, 0.7, 0.7), 1.6, 0.3)
	mist(b + V(f * 2, 0.5, 0), 5, 1.8, f)
end)
def("iceSp2", nil, function(m, c, b, f, r, mv)
	every(5, mv.Active / 4, function(i)
		local p = rootPos(m, b) + V(0, -1.6 + i * 1.1, 0.4)
		crescent(p, 2.4 - i * 0.2, 0.7, 10 * f, i * 80, i * 80 + 230, 0.5, i % 2 == 0 and ICE or FROST, 0.045, 0.26)
		snow(p, 4, 2)
	end)
	task.delay(mv.Active, function()
		flake(rootPos(m, b) + V(0, 2.8, 0.8), 2.4, 0.4)
	end)
	local g = floorAt(b, m)
	if g then
		crystals(g, 90, 44, 5, 2.4, 0.8, 0.2)
	end
end)
def("iceSp3", function(m, b, f, mv)
	flake(b + V(0, 3.6, 0.6), 1.8, mv.Startup * 0.6)
	snow(b + V(f * 2, 1, 0), 14, 4)
end, function(m, c, b, f, r, _)
	flake(c + V(0, 0.2, 0.9), r * 1.15, 0.5)
	flake(c + V(0, 0.2, 0.7), r * 0.7, 0.42, ICE)
	halo(c, 1, r * 3, FROST, 0.4)
	mist(c, 18, r * 1.4, f)
	snow(c, 30, r * 1.3)
	for i = 1, 8 do
		local a = i / 8 * 360
		task.delay(0.03 + rnd() * 0.05, function()
			spike(c + V(math.cos(math.rad(a)), math.sin(math.rad(a)), 0) * r * 0.55, a, 2 + rnd(), 0.7, i % 2 == 0 and ICE or FROST, MAT.Glass, 0.1, 0.24)
		end)
	end
end)
def("iceRise", nil, function(m, c, b, f, r, mv)
	local g = floorAt(b, m)
	if g then
		crystals(g, 90, 40, 5, 3, 0.9, 0.2)
	end
	every(7, 0.05, function(i)
		local p = rootPos(m, b)
		crescent(p - V(0, 1, -0.4), 1.7, 0.45, 8, i * 100, i * 100 + 230, 0.3, i % 2 == 0 and ICE or WHITE, 0.04, 0.24)
		snow(p, 3, 1.6)
	end)
end)

-- ボルト
def("volt1", tr("volt", "RightHand"), function(m, c, b, f, r, _)
	zbolt(b + V(f * 0.8, 0.6, 0.2), c + V(f * 1.2, 0, 0.2), YEL, 5, 0.7, 0.18, 0.5)
	zaps(c, 1.8, 4)
end)
def("volt2", nil, function(m, c, b, f, r, _)
	arc(c - V(f * 1.2, 0, 0), r * 1.1, r * 0.7, 0, 110, -60, 0.5, YEL, 0.03, 0.15, f)
	zaps(c, 2, 5)
end)
def("volt3", function(m, b, f, mv)
	trail(m, "RightLowerLeg", "volt", mv, 0.4, true)
end, function(m, c, b, f, r, _)
	zigzag(b - V(f * 2, 0.8, 0), f, 6)
	zaps(c, 3, 8)
	oval(c, 0.2, 0.7, 1, 3, YEL, 0.2, 0.3)
end)
def("voltSide", function(m, b, f, mv)
	every(5, mv.Startup / 5, function()
		zaps(rootPos(m, b), 2.4, 2)
	end)
end, function(m, c, b, f, r, mv)
	zigzag(b, f, 12)
	speedLines(b, f, YEL, 7, 12)
	airRings(b - V(f * 1, 0, 0), f, 3, 2.4, 2.6)
	every(4, mv.Active / 4, function()
		local p = rootPos(m, b)
		MoveFX.afterimage(m, YEL, V(-f * 0.6, 0, -0.4), 0.14, 0.6)
		zaps(p + V(f * 1.6, 0, 0.3), 2.6, 3)
	end)
end)
def("voltUp", tr("volt", "RightHand"), function(m, c, b, f, r, _)
	strike(b + V(f * 1, 9.5, 0), b + V(f * 1, -1.6, 0), 0.8)
	zaps(c, 2.8, 5)
end)
def("voltSp1", function(m, b, f, mv)
	zaps(b, 2, 3)
end, function(m, c, b, f, r, mv)
	zigzag(b, f, 10.5)
	every(4, mv.Active / 4, function()
		MoveFX.afterimage(m, YEL, V(-f * 0.4, r1() * 0.6, -0.4), 0.13, 0.62)
		zaps(rootPos(m, b), 2, 2)
	end)
end)
def("voltSp2", nil, function(m, c, b, f, r, mv)
	every(5, mv.Active / 5, function(i)
		local p = rootPos(m, b) + V(0, 0.5, 0.3)
		crescent(p, r * 0.8, r * 0.24, r1() * 12, i * 110, i * 110 + 230, 0.5, YEL, 0.03, 0.14)
		for k = 0, 2 do
			local a = i * 0.9 + k / 3 * math.pi * 2
			zbolt(p, p + V(math.cos(a) * r, math.sin(a) * r * 0.6, 0), k == 0 and VB or YEL, 6, 1.1, 0.16, 0.42)
		end
	end)
	halo(b, r * 0.5, r * 2, YEL, 0.25)
end)
def("voltSp3", function(m, b, f, mv)
	-- 指さきへ 空から 光が あつまる
	every(5, mv.Startup / 6, function()
		local h = limbPos(m, "RightHand", b)
		zbolt(h + V(r1() * 2.5, 5, 0), h, rnd() < 0.5 and YEL or VB, 5, 0.9, 0.13)
	end)
end, function(m, c, b, f, r, _)
	local g = floorAt(b + V(f * 3, 0, 0), m) or (b + V(f * 3, -2.8, 0))
	strike(g + V(f * 1.5, 24, 0), g, 1.6)
	task.delay(0.05, strike, g + V(-f * 1.5, 22, 0), g + V(f * 1.6, 0, 0), 1)
	for s = -1, 1, 2 do
		zbolt(g + V(0, 0.2, 0.6), g + V(s * 6.5, 0.3, 0.6), YEL, 8, 0.9, 0.3, 0.5)
		zbolt(g + V(0, 0.2, 0.6), g + V(s * 5, 0.2, 0.9), WHITE, 7, 0.5, 0.16)
	end
	impactStar(g + V(0, 0.8, 0), 3, YEL, V(0, 1, 0))
	toss(g, 9, 0.5, rgb(80, 78, 90), MAT.Slate, 5, 3.6, 0.55)
end)
def("voltCharge", function(m, b, f, mv)
	zaps(b, 2.4, 4)
end, function(m, c, b, f, r, _)
	zaps(b + V(f * 0.8, 0.5, 0.3), r * 1.6, 16)
	halo(b, 1, r * 2.8, YEL, 0.26)
	halo(b, 0.6, r * 2.1, VB, 0.22)
	impactStar(b + V(f * 0.8, 0.5, 0), 2.6, YEL)
end)
-- 空中 落下：太い いなずまに なって おちる
MoveFX._h.DIVE.diveBolt.trail = function(pos, _f)
	zbolt(pos + V(r1() * 1.2, 7, 0.4), pos - V(0, 2, 0), rnd() < 0.5 and YEL or VB, 5, 1.4, 0.18, 0.6)
end
MoveFX._h.DIVE.diveBolt.land = function(at, _f)
	strike(at + V(0, 30, 0), at, 1.3)
	task.delay(0.09, function()
		for _, sd in { 1, -1 } do
			zbolt(at + V(sd * 7, 26, 0), at + V(sd * 5, 0, 0), sd > 0 and YEL or VB, 8, 1.6, 0.22, 0.6)
		end
	end)
	for _, sd in { 1, -1 } do
		zbolt(at + V(0, 0.5, 0.8), at + V(sd * 12, 0.5, 0.8), YEL, 9, 0.9, 0.3, 0.5)
	end
	zaps(at + V(0, 1.4, 0.4), 4.5, 7)
	halo(at + V(0, 1, 0.6), 2, 11, YEL, 0.28)
	toss(at + V(0, 0.4, 0), 8, 0.45, rgb(50, 46, 60), MAT.Slate, 6, 5, 0.6)
end
def("voltRise", nil, function(m, c, b, f, r, mv)
	local g = floorAt(b, m) or b - V(0, 2.8, 0)
	strike(g + V(0, 15, 0), g, 1)
	every(5, 0.04, function()
		MoveFX.afterimage(m, YEL, V(0, -0.8, -0.4), 0.14, 0.62)
	end)
end)

-- スライム
def("slime1", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + mv.Active + 0.24, mv.Startup, mv.Active, 6.4, 90)
end, function(m, c, b, f, r, _)
	splat(c + V(f * 1.7, 0, -0.3), 0.8, 5, f)
end)
def("slime2", function(m, _b, _f, mv)
	gooArm(m, "Left", mv.Startup + mv.Active + 0.26, mv.Startup, mv.Active, 7.4, 91)
end, function(m, c, b, f, r, _)
	splat(c + V(f * 1.8, 0, -0.3), 0.85, 5, f)
end)
def("slime3", nil, function(m, c, b, f, r, _)
	splat(c, 1.5, 10, f)
	for i = 0, 2 do
		oval(c + V(-f * i * 0.7, 0, 0.3), 0.3, 0.9, 0.9 - i * 0.15, 2.8 - i * 0.5, i % 2 == 0 and PINK or GOO, 0.3, 0.4)
	end
end)
def("slimeSide", nil, function(m, c, b, f, r, _)
	local g = floorAt(b + V(f * 1.6, 0, 0), m) or b + V(f * 1.6, -2.8, 0)
	for i = -3, 3 do
		blob(g + V(f * 1 + i * 0.4, 0.3, 0.2), 1.7 - math.abs(i) * 0.16, V(i * 0.9, 0.3, 0), 0.5)
	end
	toss(g + V(f, 0.6, 0.4), 14, 0.6, GOO, MAT.Glass, 6, 4, 0.7, BALL)
	oval(g + V(f, 0.2, 0.7), 1, 0.2, 6, 0.8, PINK, 0.36, 0.4)
end)
def("slimeUp", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + mv.Active + 0.26, mv.Startup, mv.Active, 6.6, 172)
	gooArm(m, "Left", mv.Startup + mv.Active + 0.26, mv.Startup, mv.Active, 6.6, 168)
end, function(m, c, b, f, r, _)
	splat(b + V(f * 0.8, 5.2, 0.3), 1.2, 8)
	every(4, 0.03, function(i)
		blob(b + V(f * 0.8, -1.6 + i * 1.6, 0), 1.5 - i * 0.16, V(0, 0.9, 0), 0.36)
	end)
end)
def("slimeSp1", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + 0.3, mv.Startup, 0.04, 4.2, 88)
end, function(m, c, b, f, r, _)
	splat(b + V(f * 2.6, 0.6, 0.3), 0.8, 5, f)
end)
def("slimeSp2", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + mv.Active + 0.26, mv.Startup, mv.Active, 11.4, 93)
	gooArm(m, "Left", mv.Startup + mv.Active + 0.26, mv.Startup, mv.Active, 11.4, 87)
end, function(m, c, b, f, r, mv)
	task.delay(0.05, splat, c, 1.3, 7, -f)
	every(4, 0.05, function(i)
		oval(b + V(f * (7.5 - i * 1.5), 0.5, 0.3), 0.8, 1.8, 0.3, 0.7, PINK, 0.22, 0.3)
	end)
end)
def("slimeSp3", function(m, b, f, mv)
	blob(b - V(0, 2, 0), 2, V(0, 0, 0), mv.Startup)
end, function(m, c, b, f, r, _)
	-- おおきな ゼリーが ボヨンと ふくらむ
	local p = b + V(f * 1.6, 0.4, -0.8)
	local q = part(V(1.5, 1.5, 1.5), CN(p), GOO, BALL, MAT.Glass)
	q.Transparency = 0.25
	TweenService:Create(q, TweenInfo.new(0.55, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = V(r, r, r) * 1.9 }):Play()
	local hi = part(V(0.5, 0.5, 0.5), CN(p + V(-r * 0.4, r * 0.5, r * 0.75)), WHITE, BALL)
	hi.Transparency = 0.55
	grow(hi, 0.3, { Size = V(r, r, r) * 0.17 })
	task.delay(0.34, function()
		fade(q, 0.12, { Size = V(r, r, r) * 2.3 })
		fade(hi, 0.1, {})
		toss(p, 16, 0.6, GOO, MAT.Glass, r * 2.2, r * 1.1, 0.6, BALL)
	end)
	Debris:AddItem(q, 0.7)
	Debris:AddItem(hi, 0.7)
	halo(p + V(0, 0, 1), r, r * 3.4, PINK, 0.34)
	halo(p + V(0, 0, 1), r * 0.7, r * 2.7, GOO, 0.4)
	dust(floorAt(b, m), 0, 8, 1)
end)
-- 空中 落下の 着地：ベチャッと ひろがる
MoveFX._h.DIVE.diveSlime.land = function(at, _f)
	splat(at + V(0, 0.8, 0.4), 2.6, 16)
	for i = -4, 4 do
		task.delay(math.abs(i) * 0.03, function()
			local k = 1 - math.abs(i) / 6
			blob(at + V(i * 1.1, 0.1, 0), 3 * k, V(i * 0.45, 0.3 * k, 0), 0.7)
		end)
	end
	for i = 1, 7 do
		local a = math.rad(20 + i * 17.5)
		tongue(at + V(math.cos(a) * 1.4, -0.1, -0.3), V(math.cos(a), math.sin(a), 0) * (4.4 + rnd() * 1.8), 1.7, i % 3 == 0 and PINK or GOO, 0.42, 0, V(math.cos(a), -1, 0), MAT.Glass)
	end
	oval(at + V(0, 0.1, 0.8), 1.2, 0.25, 8, 1.1, PINK, 0.36, 0.5)
end
def("slimeRise", nil, function(m, c, b, f, r, mv)
	local g = floorAt(b, m) or b - V(0, 2.8, 0)
	-- トランポリン
	for i = -2, 2 do
		blob(g + V(i * 0.9, 0.2, 0.1), 1.6 - math.abs(i) * 0.25, V(i * 0.3, 0.2, 0), 0.55)
	end
	toss(g + V(0, 0.4, 0.3), 9, 0.5, GOO, MAT.Glass, 3.4, 3.4, 0.6, BALL)
	oval(g + V(0, 0.4, 0.6), 1, 0.3, 4.4, 1, PINK, 0.34, 0.4)
	every(5, 0.05, function()
		local p = rootPos(m, b) - V(0, 2.4, 0)
		blob(p, 0.9, V(r1() * 0.4, -0.5, 0), 0.3, B)
	end)
end)

-- ウィンド
def("wind1", tr("wind", "RightFoot", true), function(m, c, b, f, r, _)
	arc(b + V(f * 0.8, 0.6, 0.4), r * 1.35, r * 1.35, 0, -65, 75, 0.6, MINT, 0.045, 0.22, f)
	arc(b + V(f * 0.8, 0.6, 0.3), r * 1.6, r * 1.6, 0, -50, 70, 0.25, WHITE, 0.05, 0.24, f)
end)
def("wind2", tr("wind", "RightFoot", true), function(m, c, b, f, r, _)
	arc(b + V(f * 0.6, 0.4, 0.4), r * 1.5, r * 0.4, 6, 200, -15, 0.6, MINT, 0.05, 0.22, f)
	gust(b + V(f * 1.6, 0.4, 0), f, 5, 4)
end)
def("wind3", tr("wind", "RightFoot", true), function(m, c, b, f, r, mv)
	every(4, mv.Active / 4, function(i)
		local p = rootPos(m, b) + V(f * 0.8, 0.6 + i * 0.3, 0.4)
		crescent(p, r * (1.2 + i * 0.12), r * 0.36, i % 2 == 0 and 8 or -8, i * 120, i * 120 + 240, 0.6, i % 2 == 0 and MINT or WHITE, 0.045, 0.24)
	end)
	gust(c, f, 5, 5)
	dust(floorAt(b, m), 0, 5, 0.9)
end)
def("windSide", function(m, b, f, mv)
	every(4, mv.Startup / 4, function(i)
		crescent(rootPos(m, b) + V(0, 0.2, 0.4), 2, 0.55, 6, i * 120, i * 120 + 220, 0.3, WHITE, 0.04, 0.16)
	end)
end, function(m, c, b, f, r, _)
	airRings(b + V(f * 1.6, 0.5, 0), f, 6, 3.4, 1.3)
	gust(b + V(f * 1.4, 0.4, 0), f, 11, 10)
	-- 横むきの たつまき
	for i = 0, 5 do
		task.delay(i * 0.02, function()
			local a = i * 70
			crescent(b + V(f * (2 + i * 1.2), 0.5, 0.4), 0.5 + i * 0.1, 1 + i * 0.36, 0, a, a + 220, 0.34, i % 2 == 0 and MINT or WHITE, 0.04, 0.24)
		end)
	end
	dust(floorAt(b, m), f, 10, 1.1)
end)
def("windUp", tr("wind", "RightFoot", true), function(m, c, b, f, r, _)
	arc(b + V(0, 1.6, 0.4), r * 1.3, r * 1.45, 0, -70, 200, 0.8, MINT, 0.08, 0.26, f)
	arc(b + V(0, 1.6, 0.3), r * 1.55, r * 1.7, 0, -50, 180, 0.3, WHITE, 0.09, 0.28, f)
	tornado(floorAt(b, m) or b - V(0, 2.6, 0), 6, 0.7, 2, 0.14)
end)
def("windSp1", nil, function(m, c, b, f, r, _)
	-- 風の かべ
	for i = 0, 3 do
		task.delay(i * 0.03, function()
			arc(b + V(f * (1.4 + i * 1.1), 0.4, 0.4), 1.2 + i * 0.2, 3 + i * 0.35, 0, -85, 85, 0.6, i % 2 == 0 and MINT or WHITE, 0.05, 0.28, f)
		end)
	end
	gust(b + V(f * 1.6, 0.4, 0), f, 8, 7)
	dust(floorAt(b, m), f, 8, 1)
end)
def("windSp2", tr("wind", "RightFoot", true), function(m, c, b, f, r, _)
	arc(b + V(f * 0.8, 0.6, 0.4), 3, 3.2, 0, 80, -60, 0.6, MINT, 0.045, 0.22, f)
	gust(b + V(f * 1.6, 0.5, 0), f, 4, 3)
end)
def("windSp3", function(m, b, f, mv)
	tornado(floorAt(b, m) or b - V(0, 2.8, 0), 6.5, 1, 2.8, mv.Startup)
end, function(m, c, b, f, r, _)
	airRings(b + V(f * 1.4, 0.6, 0), f, 4, 3, 1.2)
	gust(b + V(f * 1.4, 0.4, 0), f, 8, 7)
	dust(floorAt(b, m), f, 10, 1.2)
end)
def("windRise", nil, function(m, c, b, f, r, mv)
	local g = floorAt(b, m) or b - V(0, 2.8, 0)
	tornado(g, 8, 0.8, 2.4, 0.28)
	dust(g, 1, 6, 1)
	dust(g, -1, 6, 1)
	every(5, 0.05, function(i)
		oval(rootPos(m, b) - V(0, 2, -0.4), 1.4, 0.4, 0.5, 0.14, i % 2 == 0 and WHITE or MINT, 0.26, 0.24)
	end)
end)

-- ギャラクシー
def("galaxy1", nil, function(m, c, b, f, r, _)
	local h = limbPos(m, "RightHand", b)
	planet(h, 0.9, c + V(f * 0.8, 0, 0) - h, 0.09)
	task.delay(0.08, star, c + V(f * 0.8, 0, 0.5), 1.7, GOLD, 0.26)
	starDust(c, 4, 1.8)
end)
def("galaxy2", nil, function(m, c, b, f, r, _)
	local h = limbPos(m, "LeftHand", b)
	planet(h, 1, c + V(f * 0.9, 0.3, 0) - h, 0.09, rgb(255, 150, 200))
	task.delay(0.08, star, c + V(f * 0.9, 0.3, 0.5), 1.8, GAL, 0.26)
	starDust(c, 4, 1.8)
end)
def("galaxy3", function(m, b, f, mv)
	star(b + V(f * 0.6, 5, 0.5), 1, GOLD, mv.Startup + 0.05)
end, function(m, c, b, f, r, _)
	meteor(c + V(-f * 4.5, 9, 0), c, 1.5, 0.09)
	task.delay(0.09, starDust, c, 7, 2.6)
end)
def("galaxySide", function(m, b, f, mv)
	-- もとの 場所に ワープの 穴
	blackHole(b + V(0, 0.3, -0.6), 2.1, mv.Startup + 0.05)
	MoveFX.afterimage(m, GAL, V(0, 0, -0.4), mv.Startup + 0.1, 0.55)
end, function(m, c, b, f, r, mv)
	starDust(b - V(f * 2.5, 0, 0), 7, 3)
	speedLines(b, f, GAL, 6, 12)
	task.delay(mv.Active * 0.45, function()
		local p = rootPos(m, b) + V(f * 2.3, 0.4, 0.4)
		oval(p, 0.4, 1, 1.3, 4.2, GAL, 0.3, 0.4)
		star(p + V(f * 0.6, 0, 0.4), 2.8, GOLD, 0.32)
		starDust(p, 7, 3)
	end)
end)
def("galaxyUp", nil, function(m, c, b, f, r, _)
	every(5, 0.028, function(i)
		star(b + V(f * 0.8 + r1() * 0.5, 0.5 + i * 1.5, 0.4), 1 + i * 0.2, i % 2 == 0 and GOLD or GAL, 0.3)
	end)
	arc(b + V(0, 1.6, 0.3), 2.2, 4.2, -8, -60, 100, 0.7, GAL, 0.06, 0.28, f)
	oval(b + V(f * 0.8, 6, 0.4), 0.8, 0.3, 3, 1, GOLD, 0.3)
end)
def("galaxySp1", nil, function(m, c, b, f, r, _)
	oval(b + V(f * 2, 0.6, 0.4), 0.3, 0.8, 0.9, 2.8, GAL, 0.28, 0.34)
	starDust(b + V(f * 2, 0.6, 0.4), 6, 2)
end)
def("galaxySp2", nil, function(m, c, b, f, r, _)
	star(b + V(f * 2.2, 0.8, 0.5), 1.6, GOLD, 0.24)
	speedLines(b + V(f, 0.5, 0), f, GOLD, 4, 6)
end)
def("galaxySp3", function(m, b, f, mv)
	-- 頭の上で 星が 育つ
	local q = part(V(0.4, 0.4, 0.4), CN(b + V(0, 5, 0)), rgb(255, 240, 200), BALL)
	TweenService:Create(q, TweenInfo.new(mv.Startup, BI, Enum.EasingDirection.In), { Size = V(4, 4, 4), CFrame = CN(b + V(-f * 0.4, 6.8, 0)) }):Play()
	Debris:AddItem(q, mv.Startup)
	starDust(b + V(0, 6, 0.4), 9, 3.4)
	oval(b + V(0, 6, 0.6), 5, 1.4, 1, 0.3, GOLD, mv.Startup, 0.3, 14)
end, function(m, c, b, f, r, _)
	oval(b + V(f * 2, 2, 0.4), 0.6, 1.6, 1.6, 5, GOLD, 0.32, 0.5)
	starDust(b + V(f * 2, 2, 0.4), 10, 3.6)
end)
def("galaxyRise", nil, function(m, c, b, f, r, mv)
	blackHole(floorAt(b, m) and (floorAt(b, m) :: Vector3) + V(0, 0.8, -0.4) or b, 1.7, 0.22)
	every(7, 0.05, function(i)
		star(rootPos(m, b) + V(r1() * 1.4, -1.6, 0.3), 0.7 + rnd() * 0.5, i % 2 == 0 and GOLD or GAL, 0.4)
	end)
end)

-- シャドウ
def("shadow1", tr("shadow", "RightHand"), function(m, c, b, f, r, _)
	darkCut(c - V(f * 1.4, 0.1, -0.3), r * 1.5, r * 0.55, -8, 150, -40, 0.7, f)
	ink(b, 4, 0.8)
end)
def("shadow2", tr("shadow", "RightHand"), function(m, c, b, f, r, _)
	darkCut(c - V(f * 1.3, 0, -0.3), r * 1.35, r * 1.2, 14, -80, 95, 0.75, f)
	ink(b, 4, 0.8)
end)
def("shadow3", function(m, b, f, mv)
	trail(m, "RightFoot", "shadow", mv, 0.4, true)
	ink(b, 6, 1)
end, function(m, c, b, f, r, _)
	darkCut(b + V(f * 0.8, 1, 0.4), r * 1.35, r * 1.5, 0, 125, -45, 1, f, 0.05, 0.28)
	clone(m, V(-f * 1.2, 1.2, -0.5), 0.24)
	ink(c - V(0, 1.4, 0), 7, 1)
end)
def("shadowSide", function(m, b, f, mv)
	ink(b - V(0, 1.6, 0), 8, 1.2)
	task.delay(mv.Startup * 0.4, eyes, b + V(f * 0.8, 0.6, 0.8), 0.7)
end, function(m, c, b, f, r, mv)
	slashLine(b + V(f * 4, 0.1, 0.4), 12, 0, 0.9, 0.24)
	every(3, 0.03, function(i)
		clone(m, V(-f * (1 + i), 0, -0.4), 0.24, 0.5)
	end)
	task.delay(mv.Active * 0.5, function()
		local p = rootPos(m, b) + V(f * 3, 0, 0.3)
		for i = -2, 2 do
			spike(p, (f > 0 and 0 or 180) + i * 13, 3.6 - math.abs(i) * 0.7, 0.6, i == 0 and VIO or INK, MAT.Neon, 0.05, 0.1)
		end
		ink(p, 7, 1.2)
	end)
end)
def("shadowUp", tr("shadow", "RightHand"), function(m, c, b, f, r, _)
	darkCut(b + V(f * 0.3, 1.8, 0.4), r * 1.2, r * 1.6, 0, -75, 130, 0.95, f, 0.06, 0.28)
	local g = floorAt(b, m)
	if g then
		for i = -1, 1 do
			spike(g + V(f * 0.8 + i * 1, -0.2, 0), 90 - i * 10, 4.4 - math.abs(i), 0.8, INK, MAT.SmoothPlastic, 0.05, 0.16, math.abs(i) * 0.02)
			spike(g + V(f * 0.8 + i * 1, -0.2, -0.3), 90 - i * 10, 4.8 - math.abs(i), 1.1, VIO, MAT.Neon, 0.35, 0.12, math.abs(i) * 0.02)
		end
	end
end)
def("shadowSp1", function(m, b, f, mv)
	ink(b, 9, 1.4)
	clone(m, V(0, 0, -0.4), 0.3, 0.35)
end, function(m, c, b, f, r, mv)
	-- かけぬけた あとから おくれて 斬撃が 出る
	speedLines(b, f, VIO, 5, 12)
	task.delay(mv.Active * 0.8, function()
		local p = (b + rootPos(m, b)) / 2
		slashLine(p + V(f * 1.4, 0.4, 0.5), 11, 9 * f, 0.7, 0.22)
		task.delay(0.05, slashLine, p + V(f * 1.4, 0, 0.6), 10, -14 * f, 0.6, 0.22)
		ink(p, 9, 1.6)
	end)
end)
def("shadowSp2", nil, function(m, c, b, f, r, mv)
	-- 分身が 左右から いっしょに まわる
	for _, k in { 1, -1 } do
		clone(m, V(k * 2.6, 0, -0.6), mv.Active + 0.14, 0.3)
	end
	every(5, mv.Active / 5, function(i)
		local p = rootPos(m, b) + V(f * 0.6, -0.4 + i * 0.35, 0.4)
		local s = i % 2 == 0
		darkCut(p, r * 1.3, r * 0.4, s and 8 or -8, s and 200 or -20, s and -20 or 200, 0.75, 1, 0.045, 0.2)
	end)
	ink(b, 9, 1.8)
end)
def("shadowSp3", function(m, b, f, mv)
	ink(b - V(0, 1.8, 0), 12, 1.4, 0.2)
end, function(m, c, b, f, r, _)
	for k = -1, 1 do
		task.delay(math.abs(k) * 0.015, function()
			darkCut(c + V(k * 0.9 - f * 0.4, 0.8, 0.5), r * 1.3, r * 0.42, -58, 165, 15, 0.7, f, 0.045, 0.3)
			darkCut(c + V(k * 0.9 - f * 0.4, 0.8, 0.5), r * 1.3, r * 0.42, 58, 15, 165, 0.7, f, 0.045, 0.3)
		end)
	end
	task.delay(0.06, function()
		local g = floorAt(c, m)
		if g then
			for i = -3, 3 do
				spike(g + V(i * 1.1, -0.2, -0.2), 90 - i * 9, 3.6 - math.abs(i) * 0.6, 0.9, i % 2 == 0 and INK or rgb(70, 20, 120), MAT.SmoothPlastic, 0, 0.26, math.abs(i) * 0.018)
				spike(g + V(i * 1.1, -0.2, -0.5), 90 - i * 9, 4 - math.abs(i) * 0.6, 1.15, VIO, MAT.Neon, 0.4, 0.2, math.abs(i) * 0.018)
			end
		end
		ink(c, 12, 2)
		eyes(c + V(0, 2.4, 0.8), 1.3)
	end)
end)
def("shadowRise", nil, function(m, c, b, f, r, mv)
	ink(b - V(0, 1, 0), 14, 1.6, 1)
	clone(m, V(0, -1, -0.4), 0.4, 0.3)
	every(5, 0.05, function(i)
		local p = rootPos(m, b)
		crescent(p, 1.5, 0.45, 10, i * 110, i * 110 + 230, 0.45, VIO, 0.04, 0.2, INK)
		ink(p - V(0, 1.4, 0), 2, 0.8)
	end)
end)

------------------------------------------------------------ 奥義：pre（はじまり）・wave（れんだ）・fin（しめ）
type Ult = { melee: boolean?, pre: (Model?, Vector3, number, number) -> (), wave: (Model?, Vector3, number, number, number) -> (), fin: (Model?, Vector3, Vector3, number, number) -> () }
local U: { [string]: Ult } = {}
MoveFX.ULTS = U
local function gather(m: Model?, b: Vector3, job: string, t: number, r: number)
	local P = PAL[job]
	for i = 1, 18 do
		task.delay(rnd() * t * 0.4, function()
			local a = i / 18 * math.pi * 2
			local v = V(math.cos(a), math.sin(a), 0)
			local s = part(V(2.2, 0.16, 0.12), CN(b + v * r) * A(0, 0, a), i % 3 == 0 and WHITE or P[1 + i % 2])
			TweenService:Create(s, TweenInfo.new(t * 0.5, BI, Enum.EasingDirection.In), { CFrame = CN(rootPos(m, b) + v * 0.6) * A(0, 0, a + 0.8), Size = V(0.3, 0.05, 0.1) }):Play()
			Debris:AddItem(s, t * 0.5)
		end)
	end
	task.delay(t * 0.75, function()
		local p = rootPos(m, b)
		halo(p, 1.5, 11, P[1], 0.32)
		halo(p, 1, 8, P[2], 0.3)
	end)
end
local function ground(m: Model?, p: Vector3): Vector3
	return floorAt(p + V(0, 1.5, 0), m) or floorAt(p, m) or p - V(0, 3, 0)
end

-- UltShow（奥義の 大演出）が つかう 部品
;(MoveFX :: any)._r = { FIRE = FIRE, tongue = tongue, oval = oval, arc = arc, spike = spike, toss = toss, explode = explode, firePillar = firePillar, fieldLines = fieldLines, scrap = scrap, magArcs = magArcs, vine = vine, leaves = leaves, flower = flower, slabs = slabs, quake = quake, boulder = boulder, crystals = crystals, flake = flake, snow = snow, zbolt = zbolt, strike = strike, blob = blob, splat = splat, tornado = tornado, gust = gust, airRings = airRings, star = star, starDust = starDust, meteor = meteor, blackHole = blackHole, ink = ink, eyes = eyes, ground = ground, dust = dust }

U.flameUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "flame", t, 9)
		firePillar(ground(m, b), 7, 1.6)
	end,
	-- いん石が ふってくる
	wave = function(m, b, f, r, i)
		local g = ground(m, b)
		local to = g + V((i % 2 == 0 and 1 or -1) * (2 + rnd() * r * 0.55), 0.8, 0)
		local from = to + V(-f * 5, 15, 0)
		local p = part(V(2, 2, 2), CN(from), rgb(80, 40, 34), BALL, MAT.Slate)
		TweenService:Create(p, TweenInfo.new(0.13, BI, Enum.EasingDirection.In), { CFrame = CN(to) }):Play()
		Debris:AddItem(p, 0.13)
		every(4, 0.032, function(k)
			tongue(p.Position, V(-f * 2.6, 7.6, 0), 2.2, FIRE[k % 2 == 0 and 4 or 3], 0.24, -0.3, V(0, 1, 0))
			tongue(p.Position, V(-f * 1.5, 4.6, 0), 1.3, FIRE[2], 0.2, 0, V(0, 1, 0))
		end)
		task.delay(0.13, explode, to, 2.4, 3)
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b) + V(f * 1.5, 0, 0)
		explode(g + V(0, 2, 0), 4.6, 10)
		for i = -3, 3 do
			task.delay(math.abs(i) * 0.045, firePillar, g + V(i * 2.8, 0, -0.4), 13 - math.abs(i) * 2.2, 2.1)
		end
		halo(g + V(0, 2, 0), 3, 24, FIRE[2], 0.45)
		dust(g, 1, 10, 1.6)
		dust(g, -1, 10, 1.6)
	end,
}
U.magnetUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "magnet", t, 9)
		scrap(b + V(0, 2, 0), 18, 11, true, t * 0.9)
	end,
	wave = function(m, b, f, r, i)
		local p = b + V(0, 2, 0)
		if i % 2 == 0 then
			-- ぎゅっと あつめる
			fieldLines(p, r * 0.7, 0.22, false)
			scrap(p, 14, r, true, 0.17)
			halo(p, r * 2, 2, BLUE, 0.2)
		else
			fieldLines(p, r * 0.8, 0.24, true)
			scrap(p, 14, r, false, 0.2)
			halo(p, 2, r * 1.9, RED, 0.24)
		end
		magArcs(p, r * 0.6, 5)
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b) + V(f * 1.5, 0, 0)
		-- 鉄くずの かたまりが おちて はじける
		local p = part(V(5, 5, 5), CN(g + V(0, 9, 0)), STEEL, BALL, MAT.Metal)
		TweenService:Create(p, TweenInfo.new(0.09, BI, Enum.EasingDirection.In), { CFrame = CN(g + V(0, 1.5, 0)) }):Play()
		Debris:AddItem(p, 0.1)
		task.delay(0.09, function()
			quake(g, 8)
			scrap(g + V(0, 1.5, 0), 34, r * 1.2, false, 0.4)
			fieldLines(g + V(0, 2, 0), r * 0.85, 0.42, true)
			magArcs(g + V(0, 1.5, 0), r, 12)
			impactStar(g + V(0, 1.6, 0), 5, WHITE, V(f, 0.6, 0))
			halo(g + V(0, 2, 0), 2, 24, RED, 0.42)
			halo(g + V(0, 2, 0), 2, 18, BLUE, 0.46)
		end)
	end,
}
U.plantUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "plant", t, 8)
		leaves(b, 16, 4)
	end,
	wave = function(m, b, f, r, i)
		local g = ground(m, b)
		for k = 0, 2 do
			local x = (k - 1) * r * 0.55 + r1() * 1.4
			vine(g + V(x, -0.4, r1() * 0.5), g + V(x + r1() * 2, 6 + rnd() * 3, 0.3), 0, 0.85, 0.08, 0.26, true)
			dust(g + V(x, 0, 0), 0, 2, 0.8)
		end
		leaves(g + V(0, 3, 0), 9, r * 0.8, nil, i % 2 == 0 and PAL.plant[2] or nil)
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b)
		flower(g + V(f * 1, 5, -3.4), 5.6, 0.6)
		flower(g + V(f * 7, 2.4, -1), 2.2, 0.5)
		flower(g + V(-f * 5.4, 2.2, -1), 2, 0.5)
		for i = -3, 3 do
			vine(g + V(i * 1.5, -0.3, 0), g + V(i * 2.4, 6 - math.abs(i) * 0.7, 0), r1() * 2, 0.9, 0.09, 0.45, true)
		end
		halo(g + V(f, 5, 0), 3, 22, PAL.plant[2], 0.5)
		leaves(g + V(f, 5, 0), 40, r * 1.1, nil, PAL.plant[2])
		leaves(g + V(f, 5, 0), 20, r)
	end,
}
U.rockUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "rock", t, 8)
		task.delay(t * 0.85, quake, ground(m, b), 6)
	end,
	wave = function(m, b, f, r, i)
		local g = ground(m, b)
		local s = i % 2 == 0 and f or -f
		quake(g + V(s * 1.5, 0, 0), 4)
		slabs(g + V(s * 1.2, 0, 0), s, r * 0.75, 5, 3.4, PAL.rock[1])
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b) + V(f, 0, 0)
		local p = boulder(g + V(0, 15, -2), 6.8, 0.2)
		TweenService:Create(p, TweenInfo.new(0.1, BI, Enum.EasingDirection.In), { CFrame = CN(g + V(0, 2.5, -2)) * A(1.4, 2.6, 0) }):Play()
		Debris:AddItem(p, 0.11)
		task.delay(0.1, function()
			quake(g, 11)
			chunks(g + V(0, 2.5, 0), 26, 1.8, stone(), MAT.Slate, 10, 0.75)
			slabs(g, 1, 12, 9, 5.4, PAL.rock[1])
			slabs(g, -1, 12, 9, 5.4, PAL.rock[1])
			explode(g + V(0, 1.4, 0), 3, 8)
			halo(g + V(0, 2, 0), 3, 26, PAL.rock[1], 0.45)
		end)
	end,
}
U.iceUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "ice", t, 9)
		flake(b + V(0, 1, -0.6), 5, t * 0.7, ICE)
	end,
	wave = function(m, b, f, r, i)
		local g = ground(m, b)
		for k = 0, 2 do
			local x = (k - 1) * r * 0.5 + r1() * 1.5
			crystals(g + V(x, -0.3, 0), 90 + r1() * 12, 26, 3, 4.6, 1.1, 0.24)
		end
		flake(b + V(r1() * r * 0.6, 2 + rnd() * 3, 0.6), 1.8 + rnd(), 0.35)
		snow(b + V(0, 2, 0), 16, r * 0.8)
		mist(g + V(0, 0.8, 0), 8, r * 0.7)
	end,
	-- ぜんぶ こおって → 指パッチンで くだける
	fin = function(m, c, b, f, r)
		local g = ground(m, b)
		for i = -4, 4 do
			if i ~= 0 then
				crystals(g + V(i * 2.1, -0.4, -0.4), 90 - i * 7, 14, 3, 9 - math.abs(i) * 1.1, 1.7, 0.2)
			end
		end
		flake(g + V(0, 5, -1), 7.5, 0.6)
		task.delay(0.24, function()
			halo(g + V(0, 4, 0), 2, 26, WHITE, 0.45)
			chunks(g + V(f * 2, 3.5, 0), 36, 1, ICE, MAT.Glass, 11, 0.7, nil, true)
			snow(g + V(0, 4, 0), 40, r)
			mist(g + V(0, 2, 0), 16, r)
			impactStar(g + V(f * 2, 3, 0), 4.5, ICE)
		end)
	end,
}
U.voltUlt = {
	melee = true,
	pre = function(m, b, f, t)
		gather(m, b, "volt", t, 8)
		every(5, t / 6, function()
			zaps(rootPos(m, b), 3.4, 4)
		end)
	end,
	wave = function(m, b, f, r, i)
		zigzag(b - V(f * 3, r1() * 1.5, 0), f, 8)
		MoveFX.afterimage(m, YEL, V(-f * 2, r1() * 1.5, -0.5), 0.2, 0.55)
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b) + V(f * 3.5, 0, 0)
		strike(g + V(0, 28, 0), g, 2.6)
		for i = 1, 4 do
			task.delay(i * 0.035, function()
				strike(g + V(r1() * 5, 24, 0), g + V((i % 2 == 0 and 1 or -1) * i * 1.5, 0, 0), 1.1)
			end)
		end
		for s = -1, 1, 2 do
			zbolt(g + V(0, 0.3, 0.6), g + V(s * 11, 0.4, 0.6), YEL, 11, 1.2, 0.36, 0.7)
		end
		impactStar(g + V(0, 1.4, 0), 5.4, YEL, V(0, 1, 0))
		halo(g + V(0, 1.6, 0), 2, 20, YEL, 0.36)
		toss(g, 16, 0.7, rgb(80, 78, 90), MAT.Slate, 9, 6, 0.7)
	end,
}
U.slimeUlt = {
	melee = true,
	pre = function(m, b, f, t)
		gather(m, b, "slime", t, 8)
		blob(b - V(0, 1.8, 0.4), 4, V(0, 0, 0), t)
	end,
	wave = function(m, b, f, r, i)
		-- 左右 こうごに もりあがる 波（うでも のびる）
		gooArm(m, "Right", 0.21, 0.05, 0.05, 8.5, i % 2 == 0 and 92 or 120)
		gooArm(m, "Left", 0.21, 0.05, 0.05, 8.5, i % 2 == 0 and -92 or -120)
		local g = ground(m, b)
		local s = i % 2 == 0 and f or -f
		for k = 1, 6 do
			task.delay(k * 0.02, function()
				local h = math.sin(k / 6 * math.pi) * 2.2
				blob(g + V(s * k * r / 6.5, -0.4, 0.1), 2.4 + h * 0.5, V(s * 0.5, 0.8 + h, 0), 0.42)
			end)
		end
		toss(g + V(s * r * 0.5, 2.5, 0.4), 8, 0.6, PINK, MAT.Neon, 5, 3, 0.55, BALL)
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b)
		for k = -6, 6 do
			task.delay(math.abs(k) * 0.022, function()
				local h = 5.4 - math.abs(k) * 0.6
				blob(g + V(k * 1.7, -0.6, -0.4), 3.6, V(k * 0.4, h, 0), 0.7)
				blob(g + V(k * 1.7, -0.6, 0), 3, V(k * 0.3, h * 0.45, 0), 0.75)
			end)
		end
		toss(g + V(0, 4, 0.4), 30, 0.9, GOO, MAT.Glass, 13, 7, 0.95, BALL)
		toss(g + V(0, 4, 0.4), 14, 0.5, PINK, MAT.Neon, 12, 8, 0.85, BALL)
		halo(g + V(0, 2, 0), 3, 24, PINK, 0.45)
	end,
}
U.windUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "wind", t, 9)
		gust(b, f, 8, 6)
	end,
	wave = function(m, b, f, r, i)
		tornado(ground(m, b), 9, 1.2, 4.4, 0.2)
		for k = 1, 3 do
			arc(b + V(r1() * r * 0.5, 1 + r1() * 2.5, 0.5), 2.6, 1.1, rnd(-60, 60), 160, 20, 0.45, k % 2 == 0 and WHITE or MINT, 0.05, 0.22, k % 2 == 0 and 1 or -1)
		end
		leaves(b, 5, r * 0.6, nil, rgb(170, 240, 190))
	end,
	fin = function(m, c, b, f, r)
		local g = ground(m, b) + V(f, 0, 0)
		arc(g + V(-f * 1.5, 3.5, 0.6), 6.5, 6.5, 0, 125, -45, 1.7, MINT, 0.06, 0.4, f)
		tornado(g, 14, 2, 7, 0.36)
		halo(g + V(0, 3, 0), 3, 26, WHITE, 0.45)
		gust(g + V(0, 3, 0), 1, 13, 8)
		gust(g + V(0, 3, 0), -1, 13, 8)
		dust(g, 1, 12, 1.6)
		dust(g, -1, 12, 1.6)
	end,
}
U.galaxyUlt = {
	pre = function(m, b, f, t)
		gather(m, b, "galaxy", t, 9)
		starDust(b + V(0, 2, 0), 14, 6)
	end,
	wave = function(m, b, f, r, i)
		local p = b + V(0, 3, -0.6)
		if i == 0 then
			blackHole(b + V(f * 3.4, 3.4, -1), 4, 1.05)
		end
		-- わく星が まわりを まわる
		local a = i * 1.4
		planet(p + V(math.cos(a) * r * 0.8, math.sin(a) * 1.6, 1), 1.6, V(-math.cos(a) * r * 1.4, -math.sin(a) * 2.6, 0), 0.2, i % 2 == 0 and GAL or rgb(255, 150, 200))
		oval(p, r * 0.8, 2, r * 0.9, 2.4, GOLD, 0.26, 0.2, 10)
		starDust(p, 6, r * 0.8)
	end,
	fin = function(m, c, b, f, r)
		local p = b + V(f * 1.5, 2.6, 0)
		local w = part(V(2, 2, 2), CN(p), WHITE, BALL)
		fade(w, 0.2, { Size = V(13, 13, 13) }, Q)
		star(p + V(0, 0, 0.8), 9, GOLD, 0.6, 0.5)
		for i = 0, 2 do
			task.delay(i * 0.06, function()
				halo(p, 2, 26 - i * 5, i == 1 and GOLD or GAL, 0.5)
				oval(p, 2, 0.6, 14 - i * 2, 3.4, i == 1 and GAL or GOLD, 0.5, 0.4, 16)
			end)
		end
		starDust(p, 26, r)
		toss(p, 20, 0.5, GOLD, MAT.Neon, 13, 7, 0.9)
	end,
}
U.shadowUlt = {
	melee = true,
	pre = function(m, b, f, t)
		gather(m, b, "shadow", t, 8)
		ink(b, 16, 2.4)
		task.delay(t * 0.5, eyes, b + V(0, 4.4, 0.8), 2)
	end,
	wave = function(m, b, f, r, i)
		-- 分身が 四方から
		local s = i % 2 == 0 and 1 or -1
		clone(m, V(s * 3.4, i % 3 == 0 and 2 or 0, -0.5), 0.26, 0.28)
		slashLine(b + V(f * 3 + r1(), 0.6 + r1(), 0.7), 9, rnd(-50, 50), 0.55, 0.18)
		ink(b + V(f * 3, 0, 0), 5, 1.4)
	end,
	fin = function(m, c, b, f, r)
		local p = b + V(f * 3.6, 0.8, 0.8)
		slashLine(p, 26, 6 * f, 1.4, 0.34)
		task.delay(0.12, function()
			for i = 1, 7 do
				task.delay(i * 0.018, slashLine, p + V(r1() * 3, r1() * 2, 0.2), 13, i * 26 + rnd(-9, 9), 0.6, 0.28)
			end
		end)
		task.delay(0.26, function()
			if Theme.moon() then
				return
			end
			ink(p, 26, 4)
			impactStar(p, 5, VIO, V(f, 0.4, 0))
			halo(p, 2, 22, VIO, 0.42)
			halo(p, 2, 15, MAG, 0.38)
			eyes(p + V(0, 5, 0), 3)
			local g = ground(m, p)
			for i = -4, 4 do
				spike(g + V(i * 1.7, -0.3, -0.4), 90 - i * 7, 6.4 - math.abs(i) * 0.9, 1.3, i % 2 == 0 and INK or rgb(70, 20, 120), MAT.SmoothPlastic, 0, 0.34, math.abs(i) * 0.02)
			end
		end)
	end,
}

------------------------------------------------------------ 当たりの 火花
local IMPACT: { [string]: (Vector3, number, number) -> () } = {
	flame = function(c, k, f)
		for _ = 1, math.floor(5 * k) do
			lick(c, 0.9 * k, V(f * rnd() * 2.4, r1() * 1.8 + 0.6, 0), 0.26, 2)
		end
		toss(c, math.floor(4 * k), 0.22, FIRE[2], MAT.Neon, 4 * k, 2.4, 0.45, nil, f)
	end,
	magnet = function(c, k, f)
		magArcs(c, 2 * k, math.floor(3 * k))
		scrap(c, math.floor(4 * k), 3 * k, false, 0.2, f)
	end,
	plant = function(c, k, f)
		leaves(c, math.floor(6 * k), 2.2 * k, f)
		if k > 1.3 then
			flower(c + V(0, 0, 0.8), 1.3, 0.12)
		end
	end,
	rock = function(c, k, f)
		toss(c, math.floor(6 * k), 0.6 * k, stone(), MAT.Slate, 4 * k, 2.4 * k, 0.5, nil, f)
	end,
	ice = function(c, k, f)
		chunks(c, math.floor(6 * k), 0.5 * k, ICE, MAT.Glass, 2.6 * k, 0.36, nil, true)
		if k > 1.3 then
			flake(c + V(0, 0, 0.9), 1.7, 0.3)
		end
	end,
	volt = function(c, k, _)
		zaps(c, 2.3 * k, math.floor(5 * k))
	end,
	slime = function(c, k, f)
		toss(c, math.floor(7 * k), 0.45 * k, GOO, MAT.Glass, 4 * k, 2.4, 0.5, BALL, f)
		oval(c, 0.4, 0.9, 1 * k, 2.4 * k, PINK, 0.26, 0.3)
	end,
	wind = function(c, k, f)
		airRings(c, f, 2, 2 * k, 0.8)
		gust(c, f, 3.4 * k, math.floor(3 * k))
	end,
	galaxy = function(c, k, _)
		star(c + V(0, 0, 0.9), 1.7 * k, GOLD, 0.26)
		starDust(c, math.floor(4 * k), 2 * k)
	end,
	shadow = function(c, k, f)
		slashLine(c + V(0, 0, 0.9), 4.4 * k, rnd(-60, 60), 0.35 * k, 0.16)
		ink(c, math.floor(4 * k), 0.9 * k)
	end,
}
MoveFX.IMPACT = function(job: string?, c: Vector3, heavy: boolean, dir: Vector3?): boolean
	local fn = job and IMPACT[job]
	if not job or not fn then
		return false
	end
	local f = (dir and dir.X < 0) and -1 or 1
	impactStar(c, heavy and 3 or 1.7, PAL[job][1], dir)
	fn(c, heavy and 1.7 or 1, f)
	return true
end

------------------------------------------------------------ とび道具：とんで いる あいだ 尾を ひく
local TAIL: { [string]: (Vector3, number, number, number) -> () } = {
	flame = function(p, r, f, _)
		lick(p + V(0, r1() * 0.4, 0), r * 1.1, V(-f * 1.4, r1() * 0.5 + 0.4, 0), 0.24, 2)
	end,
	rock = function(p, r, f, i)
		dust(p, -f, 1, 0.8)
		if i % 2 == 0 then
			toss(p, 1, 0.4, stone(), MAT.Slate, 1.5, 0.8, 0.4, nil, -f)
		end
	end,
	ice = function(p, r, f, i)
		snow(p, 2, 0.6)
		if i % 3 == 0 then
			mist(p, 1, 1.4, -f)
		end
	end,
	slime = function(p, r, f, _)
		toss(p, 1, 0.45, GOO, MAT.Glass, 1, 0.4, 0.4, BALL, -f)
	end,
	wind = function(p, r, f, i)
		crescent(p, r * 0.9, r * 1.1, 0, i * 100, i * 100 + 230, 0.36, i % 2 == 0 and MINT or WHITE, 0.03, 0.16)
	end,
	galaxy = function(p, r, f, i)
		star(p - V(f * 0.6, r1() * r * 0.5, 0), 0.4 + rnd() * 0.4, i % 2 == 0 and GOLD or GAL, 0.3)
	end,
}
RichFX.IMPACT, RichFX.TAIL = IMPACT, TAIL
-- ほかの ファイル（ClockFX など）で つくる 玉の 見た目
RichFX.BODY = {} :: { [string]: (BasePart, any, number) -> () }
-- 玉の 見た目を 作りなおす（p … 当たりの 玉。見えない 芯に する）
function RichFX.proj(job: string, p: BasePart, info: any)
	local tail = TAIL[job]
	if not tail then
		return
	end
	local f = info.vel.X < 0 and -1 or 1
	local r = info.r
	local function add(size: Vector3, off: CFrame, col: Color3, shape: Enum.PartType?, mat: Enum.Material?, alpha: number?): Part
		local q = part(size, p.CFrame * off, col, shape, mat)
		q.Transparency = alpha or 0
		q.Anchored = false
		q.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = p, q
		w.Parent = q
		q.Parent = p
		return q
	end
	for _, d in p:GetChildren() do
		if d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("BasePart") then
			d:Destroy()
		end
	end
	if RichFX.BODY[job] then
		RichFX.BODY[job](p, info, f)
	elseif job == "flame" then
		p.Color, p.Material = Theme.col(FIRE[3]), MAT.Neon
		add(V(r, r, r) * 0.95, CN(f * r * 0.12, 0, 0.35), WHITE, BALL)
	elseif job == "rock" then
		p.Color, p.Material = stone(), MAT.Slate
		for i = 1, 4 do
			add(V(r, r, r) * 0.95, A(i, i * 2, i * 0.7), stone(), nil, MAT.Slate)
		end
	elseif job == "ice" then
		p.Transparency = 1
		local an = f > 0 and 0 or math.pi
		add(V(r * 2.4, r * 0.42, r * 0.42), A(0, 0, an) * A(math.rad(45), 0, 0), ICE, nil, MAT.Glass, 0.1)
		add(V(r * 1.5, r * 0.7, r * 0.7), A(0, 0, an) * CN(-r * 0.3, 0, 0) * A(math.rad(45), 0, 0), FROST, nil, MAT.Glass, 0.1)
		add(V(r * 2.6, 0.12, 0.6), CN(0, 0, 0.3), WHITE)
	elseif job == "slime" then
		p.Color, p.Material, p.Transparency = GOO, MAT.Glass, 0.1
		add(V(r, r, r) * 0.34, CN(-r * 0.28, r * 0.34, r * 0.5), WHITE, BALL, nil, 0.1)
		add(V(r, r, r) * 0.7, CN(0, -r * 0.1, -r * 0.1), GDEEP, BALL, MAT.SmoothPlastic, 0.3)
	elseif job == "wind" then
		p.Transparency = 1
	elseif job == "galaxy" then
		p.Color, p.Material = info.r > 2.5 and rgb(255, 235, 170) or GAL, info.r > 2.5 and MAT.Neon or MAT.SmoothPlastic
		add(V(r, r, r) * 1.65, CN(), GAL, BALL, nil, 0.75)
		local N = 18
		for i = 1, N do
			local function rp(k: number): Vector3
				local w = k / N * math.pi * 2
				return A(0, 0, 0.3):VectorToWorldSpace(V(math.cos(w) * r * 1.35, math.sin(w) * r * 0.32, -math.sin(w) * r * 0.75))
			end
			local p0, p1 = rp(i), rp(i + 1)
			add(V(0.18, 0.18, (p1 - p0).Magnitude * 1.15), CFrame.lookAt((p0 + p1) / 2, p1), GOLD)
		end
	end
	task.spawn(function()
		for i = 0, 60 do
			if not p.Parent then
				break
			end
			tail(p.Position, r, f, i)
			task.wait(0.035)
		end
	end)
end
-- 玉が 当たって / 消えて はじける
function RichFX.projEnd(job: string, c: Vector3, r: number): boolean
	if job == "flame" then
		explode(c, r * 0.8, 3)
	elseif job == "wind" then
		halo(c, r * 0.6, r * 3, MINT, 0.26)
		gust(c, 1, 3, 3)
		gust(c, -1, 3, 3)
	elseif job == "slime" then
		splat(c, r * 0.7, 6)
	elseif IMPACT[job] then
		IMPACT[job](c, r > 2.5 and 2 or 1.3, 1)
		halo(c, r * 0.6, r * 3, PAL[job][1], 0.26)
	else
		return false
	end
	return true
end

-- 音は これまでの わざの 名前で えらぶ
for _, job in { "flame", "magnet", "plant", "rock", "ice", "volt", "slime", "wind", "galaxy", "shadow", "chrono", "oni" } do
	for name, b in ({
		["1"] = "punch", ["2"] = "punch2", ["3"] = "kick", Side = "smash", Up = "punchUp", Sp1 = "smash", Sp2 = "smash", Sp3 = "smash", Rise = "punchUp",
	}) do
		(MoveFX :: any)._base[job .. name] = job == "flame" and ({ ["1"] = "magic", ["2"] = "magic2", ["3"] = "flameKick", Sp1 = "fireball", Up = "pillar", Sp3 = "bigBurst" } :: any)[name] or (job == "flame" and "burst" or b)
	end
	(MoveFX :: any)._base[job .. "Ult"] = "ultFlame"
end
(MoveFX :: any)._base.voltCharge = "punch"

return RichFX
