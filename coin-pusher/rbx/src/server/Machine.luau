--!strict
-- 巨大コイン落としの 台と まわりの 景色を つくる
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("Cfg"))
local Img = require(RS:WaitForChild("Shared"):WaitForChild("Img"))

local M = {}

local Y0, W, FRONT = Cfg.Y0, Cfg.W, Cfg.FRONT
local HW = W / 2

-- 色
local NAVY = Color3.fromRGB(38, 30, 84)
local NAVY2 = Color3.fromRGB(58, 46, 120)
local GOLD = Color3.fromRGB(255, 196, 48)
local GOLD2 = Color3.fromRGB(214, 150, 30)
local PINK = Color3.fromRGB(255, 92, 168)
local CYAN = Color3.fromRGB(70, 220, 255)
local CREAM = Color3.fromRGB(255, 246, 225)
local STEEL = Color3.fromRGB(196, 204, 218)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function deco(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

-- 角を丸めた見た目の板（ふちに 金の線）
local function trimBox(parent: Instance, name: string, size: Vector3, cf: CFrame, col: Color3)
	local p = part(parent, name, size, cf, col)
	local t = 0.35
	for _, s in { -1, 1 } do
		local e = part(parent, name .. "Trim", Vector3.new(size.X + 0.1, t, t), cf * CFrame.new(0, size.Y / 2 - t / 2, s * (size.Z / 2 - t / 2 + 0.06)), GOLD, Enum.Material.Metal)
		deco(e)
	end
	return p
end

local function neonLine(parent: Instance, a: Vector3, b: Vector3, col: Color3, th: number?): Part
	local d = (b - a).Magnitude
	local p = part(parent, "Neon", Vector3.new(th or 0.4, th or 0.4, d), CFrame.lookAt((a + b) / 2, b), col, Enum.Material.Neon)
	deco(p)
	return p
end

local function sGui(p: BasePart, face: Enum.NormalId, pps: number): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = pps
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.Parent = p
	return g
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, col: Color3, strokeCol: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Text = text
	l.TextColor3 = col
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = 6
	s.Color = strokeCol or NAVY
	s.Parent = l
	return l
end

-- 電球（クライアントが ピカピカさせる）
local function bulbs(parent: Instance, a: Vector3, b: Vector3, n: number, r: number)
	for i = 0, n - 1 do
		local p = a:Lerp(b, (i + 0.5) / n)
		local s = part(parent, "Bulb", Vector3.new(r, r, r), CFrame.new(p), CREAM, Enum.Material.Neon)
		s.Shape = Enum.PartType.Ball
		s:SetAttribute("I", i)
		deco(s)
	end
end

-- コイン・延べ棒・にじ玉・金のかたまり
function M.coin(kind: string): BasePart
	local D, T = Cfg.COIN_D, Cfg.COIN_T
	local p = Instance.new("Part")
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	p.Color = GOLD
	p.CastShadow = true
	local dens, fric = 3, 0.3
	if kind == "bar" then
		p.Name = "Bar"
		p.Size = Vector3.new(D * 0.62, 1.2, D * 1.05)
		p.Color = Color3.fromRGB(255, 205, 60)
		p.Material = Enum.Material.Foil
		dens = 4
		local l = Instance.new("PointLight")
		l.Color = GOLD
		l.Range = 8
		l.Brightness = 1.2
		l.Parent = p
	elseif kind == "orb" then
		p.Name = "Orb"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2.8, 2.8, 2.8)
		p.Material = Enum.Material.Glass
		p.Transparency = 0.15
		p.Color = PINK
		dens, fric = 2, 0.5
		local l = Instance.new("PointLight")
		l.Color = PINK
		l.Range = 12
		l.Brightness = 2
		l.Parent = p
	elseif kind == "nugget" then
		p.Name = "Nugget"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(4.4, 4.4, 4.4)
		p.Color = Color3.fromRGB(255, 186, 40)
		dens, fric = 3, 0.6
		local l = Instance.new("PointLight")
		l.Color = GOLD
		l.Range = 14
		l.Brightness = 2
		l.Parent = p
	else
		p.Name = "Coin"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(T, D, D)
		-- 両面に コインの 絵（刻印の かわり）
		for _, f in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local d = Instance.new("Decal")
			d.Texture = Img.icCoin
			d.Face = f
			d.Parent = p
		end
	end
	p.CustomPhysicalProperties = PhysicalProperties.new(dens, fric, 0.05, 1, 1)
	if kind ~= "coin" then
		local e = Instance.new("ParticleEmitter")
		e.Texture = Img.fxSpark
		e.Rate = 6
		e.Lifetime = NumberRange.new(0.4, 0.8)
		e.Speed = NumberRange.new(1, 2)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		e.LightEmission = 1
		e.Color = ColorSequence.new(kind == "orb" and PINK or GOLD)
		e.Parent = p
	end
	p:SetAttribute("K", kind)
	return p
end

-- 立てて置く向き（円柱の軸を たてに）
M.FLAT = CFrame.Angles(0, 0, math.pi / 2)

-- 発射台（プレイヤーごと）
function M.launcher(parent: Instance, slot: number, col: Color3, name: string): Model
	local m = Instance.new("Model")
	m.Name = "Launcher" .. slot
	local x = -HW + 4 + (slot - 1) * ((W - 8) / 7)
	local base = CFrame.new(x, Cfg.LAUNCH_Y - 1.6, Cfg.LAUNCH_Z + 1.6) * CFrame.Angles(0, math.pi, 0)
	-- 台座（プレイヤーの色）
	local body = part(m, "Body", Vector3.new(2.6, 1, 2.6), base * CFrame.new(0, 0.5, 0), col, Enum.Material.SmoothPlastic)
	deco(body)
	local cap = part(m, "Cap", Vector3.new(1.8, 2.4, 2.4), base * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, math.pi / 2), CREAM)
	cap.Shape = Enum.PartType.Ball
	deco(cap)
	-- 奥へ 上向きに のびる 金の筒（コインの出口）
	local tube = part(m, "Tube", Vector3.new(2.4, 1.5, 1.5), base * CFrame.new(0, 1.9, 1.1) * CFrame.Angles(math.rad(-35), 0, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal)
	tube.Shape = Enum.PartType.Cylinder
	deco(tube)
	local ring = part(m, "Ring", Vector3.new(0.35, 1.8, 1.8), base * CFrame.new(0, 2.6, 2.1) * CFrame.Angles(math.rad(-35), 0, 0) * CFrame.Angles(0, math.rad(90), 0), col, Enum.Material.Neon)
	ring.Shape = Enum.PartType.Cylinder
	deco(ring)
	m.PrimaryPart = body
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(8, 1.6)
	bb.StudsOffset = Vector3.new(0, -2.2, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 120
	bb.Adornee = body
	bb.Parent = body
	local l = label(bb, name, UDim2.fromScale(1, 1), UDim2.new(), CREAM, col:Lerp(Color3.new(0, 0, 0), 0.5))
	l.Name = "Name"
	m:SetAttribute("Slot", slot)
	m.Parent = parent
	return m
end

function M.build()
	local root = Instance.new("Folder")
	root.Name = "Pusher"
	root.Parent = workspace
	local cab = Instance.new("Folder")
	cab.Name = "Cabinet"
	cab.Parent = root

	-- 地面：夕方の おもちゃ広場
	local ground = part(root, "Ground", Vector3.new(420, 2, 420), CFrame.new(0, -1, 0), Color3.fromRGB(92, 72, 140), Enum.Material.SmoothPlastic)
	for i = -4, 4 do
		for j = -4, 4 do
			if (i + j) % 2 == 0 then
				local t = part(root, "Tile", Vector3.new(24, 0.1, 24), CFrame.new(i * 24, 0.05, j * 24 - 10), Color3.fromRGB(110, 88, 168))
				deco(t)
			end
		end
	end
	ground.CanQuery = true

	-- 本体の 箱（下の台の 下）
	trimBox(cab, "Body", Vector3.new(W + 6, Y0 - 2, FRONT + 34), CFrame.new(0, (Y0 - 2) / 2, (FRONT - 34) / 2), NAVY)
	for _, sx in { -1, 1 } do
		-- 側面の ネオン
		neonLine(cab, Vector3.new(sx * (HW + 3.1), 3, -33), Vector3.new(sx * (HW + 3.1), 3, FRONT), PINK, 0.35)
		neonLine(cab, Vector3.new(sx * (HW + 3.1), 7, -33), Vector3.new(sx * (HW + 3.1), 7, FRONT), CYAN, 0.35)
	end

	-- 下の台（押し台の下まで 続く）
	local floor = part(root, "Floor", Vector3.new(W + 2, 2, FRONT + 32), CFrame.new(0, Y0 - 1, (FRONT - 32) / 2), STEEL, Enum.Material.Metal)
	floor.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0.05, 1, 1)
	-- 台の上の 模様（ゆるい しま）
	for k = 0, 4 do
		local z = -2 + k * 4.5
		local s = part(root, "Stripe", Vector3.new(W, 0.02, 0.25), CFrame.new(0, Y0 + 0.01, z), Color3.fromRGB(170, 178, 196))
		deco(s)
	end
	-- 手前のふち：金の 縁どり
	local lip = part(root, "Lip", Vector3.new(W + 2, 0.4, 0.6), CFrame.new(0, Y0 - 0.2, FRONT - 0.3), GOLD, Enum.Material.Metal)
	deco(lip)
	bulbs(root, Vector3.new(-HW, Y0 - 1.4, FRONT + 0.2), Vector3.new(HW, Y0 - 1.4, FRONT + 0.2), 22, 0.55)

	-- 左右の ガラス
	for _, sx in { -1, 1 } do
		local g = part(root, "Glass", Vector3.new(1, 11, FRONT + 32), CFrame.new(sx * (HW + 0.5), Y0 + 5.5, (FRONT - 32) / 2), Color3.fromRGB(200, 230, 255), Enum.Material.Glass)
		g.Transparency = 0.75
		g.CastShadow = false
		local rail = part(root, "GlassRail", Vector3.new(1.4, 0.6, FRONT + 32.4), CFrame.new(sx * (HW + 0.5), Y0 + 11.2, (FRONT - 32) / 2), GOLD, Enum.Material.Metal)
		deco(rail)
		bulbs(root, Vector3.new(sx * (HW + 0.5), Y0 + 11.8, -30), Vector3.new(sx * (HW + 0.5), Y0 + 11.8, FRONT), 16, 0.6)
	end

	-- 奥の壁（押し台は この下を くぐる）
	local wallH = Cfg.WALL_TOP - (Y0 + Cfg.PUSH_H + 0.2)
	local wallD = 18
	local wall = part(root, "BackWall", Vector3.new(W, wallH, wallD), CFrame.new(0, Cfg.WALL_TOP - wallH / 2, Cfg.BACK_WALL - wallD / 2), NAVY2)
	local wf = part(root, "WallFace", Vector3.new(W, wallH, 0.2), CFrame.new(0, Cfg.WALL_TOP - wallH / 2, Cfg.BACK_WALL + 0.05), NAVY2)
	deco(wf)
	local wg = sGui(wf, Enum.NormalId.Back, 20)
	local wbg = Instance.new("Frame")
	wbg.Size = UDim2.fromScale(1, 1)
	wbg.BorderSizePixel = 0
	wbg.BackgroundColor3 = NAVY2
	wbg.Parent = wg
	local wgr = Instance.new("UIGradient")
	wgr.Color = ColorSequence.new(Color3.fromRGB(110, 70, 200), Color3.fromRGB(40, 26, 100))
	wgr.Rotation = 90
	wgr.Parent = wbg
	local wl = label(wg, "★ みんなで おして みんなで もらう ★", UDim2.fromScale(0.8, 0.12), UDim2.fromScale(0.1, 0.84), GOLD)
	wl.Name = "Msg"
	local wtop = part(root, "WallTop", Vector3.new(W + 1, 0.4, wallD + 0.6), CFrame.new(0, Cfg.WALL_TOP + 0.2, Cfg.BACK_WALL - wallD / 2), NAVY)
	wtop.CanCollide = true
	local wedge = part(root, "WallEdge", Vector3.new(W + 1, 0.5, 0.6), CFrame.new(0, Cfg.WALL_TOP + 0.25, Cfg.BACK_WALL + 0.1), GOLD, Enum.Material.Metal)
	deco(wedge)
	bulbs(root, Vector3.new(-HW + 1, Cfg.WALL_TOP - 0.8, Cfg.BACK_WALL + 0.4), Vector3.new(HW - 1, Cfg.WALL_TOP - 0.8, Cfg.BACK_WALL + 0.4), 24, 0.6)
	-- 発射台の レール
	local rail = part(root, "Rail", Vector3.new(W + 4, 0.8, 1.2), CFrame.new(0, Cfg.LAUNCH_Y - 1.9, Cfg.LAUNCH_Z + 1.6), GOLD, Enum.Material.Metal)
	deco(rail)
	_ = wall

	-- 一番奥の 背板
	trimBox(cab, "BackBoard", Vector3.new(W + 6, Cfg.WALL_TOP + 1 - Y0, 2), CFrame.new(0, (Cfg.WALL_TOP + 1 + Y0) / 2, -33), NAVY)

	-- 押し台（物理で うごかす：PrismaticConstraint の サーボ）
	local guide = part(root, "Guide", Vector3.new(1, 1, 1), CFrame.new(0, Y0 - 3, -20), NAVY)
	guide.Transparency = 1
	deco(guide)
	local pz = Cfg.PUSH_FRONT_IN - Cfg.PUSH_D / 2
	local pc = CFrame.new(0, Y0 + Cfg.PUSH_H / 2 + 0.05, pz)
	local pusher = part(root, "PusherBlock", Vector3.new(W - 1, Cfg.PUSH_H, Cfg.PUSH_D), pc, Color3.fromRGB(230, 236, 246), Enum.Material.Metal)
	pusher.Anchored = false
	pusher.CustomPhysicalProperties = PhysicalProperties.new(8, 0.55, 0, 1, 1)
	-- 押し台の 前の面：ピンクの 帯と 金のふち（溶接して いっしょに動く）
	local function weldDeco(p: BasePart)
		p.Anchored = false
		p.Massless = true
		deco(p)
		local w = Instance.new("WeldConstraint")
		w.Part0 = pusher
		w.Part1 = p
		w.Parent = p
	end
	local band = part(pusher, "Band", Vector3.new(W - 1.2, 1.4, 0.2), pc * CFrame.new(0, 0, Cfg.PUSH_D / 2 + 0.06), PINK, Enum.Material.Neon)
	weldDeco(band)
	local edge = part(pusher, "Edge", Vector3.new(W - 1, 0.3, 0.5), pc * CFrame.new(0, Cfg.PUSH_H / 2 - 0.1, Cfg.PUSH_D / 2 - 0.2), GOLD, Enum.Material.Metal)
	weldDeco(edge)
	local a0 = Instance.new("Attachment")
	a0.Name = "A0"
	a0.Parent = guide
	a0.WorldCFrame = CFrame.fromMatrix(pc.Position, Vector3.zAxis, Vector3.yAxis)
	local a1 = Instance.new("Attachment")
	a1.Name = "A1"
	a1.Parent = pusher
	a1.WorldCFrame = a0.WorldCFrame
	local pr = Instance.new("PrismaticConstraint")
	pr.Attachment0 = a0
	pr.Attachment1 = a1
	pr.ActuatorType = Enum.ActuatorType.Servo
	pr.ServoMaxForce = 1e9
	pr.Speed = Cfg.PUSH_SPEED
	pr.LimitsEnabled = true
	pr.LowerLimit = 0
	pr.UpperLimit = Cfg.PUSH_STROKE
	pr.TargetPosition = 0
	pr.Parent = pusher

	-- 受け皿（ふちから 落ちた コインを 集める）
	local trayCF = CFrame.new(0, Y0 - 4, FRONT + 4) * CFrame.Angles(math.rad(20), 0, 0)
	local tray = part(root, "Tray", Vector3.new(W + 2, 0.6, 9), trayCF, Color3.fromRGB(255, 214, 90), Enum.Material.Metal)
	tray.CanCollide = true
	local trayLip = part(root, "TrayLip", Vector3.new(W + 4, 4, 1), CFrame.new(0, Y0 - 4.5, FRONT + 8.6), NAVY)
	_ = trayLip
	local glow = part(root, "TrayGlow", Vector3.new(W, 0.2, 7), trayCF * CFrame.new(0, 0.4, 0), GOLD, Enum.Material.Neon)
	glow.Transparency = 0.55
	deco(glow)
	local tl = Instance.new("SurfaceLight")
	tl.Face = Enum.NormalId.Top
	tl.Color = GOLD
	tl.Brightness = 2
	tl.Range = 12
	tl.Parent = glow
	local fx = part(root, "TrayFx", Vector3.new(W, 1, 1), CFrame.new(0, Y0 - 3, FRONT + 4), GOLD)
	fx.Transparency = 1
	deco(fx)
	local sp = Instance.new("ParticleEmitter")
	sp.Name = "Burst"
	sp.Texture = Img.fxSpark
	sp.Rate = 0
	sp.Lifetime = NumberRange.new(0.5, 1)
	sp.Speed = NumberRange.new(8, 16)
	sp.SpreadAngle = Vector2.new(30, 30)
	sp.EmissionDirection = Enum.NormalId.Top
	sp.Acceleration = Vector3.new(0, -30, 0)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0) })
	sp.LightEmission = 1
	sp.Color = ColorSequence.new(GOLD, CREAM)
	sp.Parent = fx

	-- 正面の アーチ（看板と 大なだれゲージ）：プレイヤーの方（-Z）を むく
	local AZ = -36
	for _, sx in { -1, 1 } do
		local col = trimBox(cab, "Pillar", Vector3.new(6, 48, 6), CFrame.new(sx * (HW + 6), 24, AZ), NAVY)
		_ = col
		neonLine(cab, Vector3.new(sx * (HW + 6), 2, AZ + 3.1), Vector3.new(sx * (HW + 6), 46, AZ + 3.1), sx < 0 and PINK or CYAN, 0.5)
		local star = part(cab, "Star", Vector3.new(5, 5, 5), CFrame.new(sx * (HW + 6), 51, AZ) * CFrame.Angles(0, 0, math.rad(45)), GOLD, Enum.Material.Neon)
		star.Name = "Star"
		deco(star)
	end
	local sign = part(cab, "Sign", Vector3.new(W + 18, 12, 2), CFrame.new(0, 38, AZ), NAVY)
	local sg = sGui(sign, Enum.NormalId.Back, 16)
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = NAVY
	bg.BorderSizePixel = 0
	bg.Parent = sg
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(90, 60, 170), Color3.fromRGB(40, 24, 96))
	grad.Rotation = 90
	grad.Parent = bg
	local t1 = label(sg, "みんなで 巨大コイン落とし！", UDim2.fromScale(0.92, 0.62), UDim2.fromScale(0.04, 0.12), GOLD)
	t1.Name = "Title"
	local t2 = label(sg, "おとして・おして・みんなで もらおう", UDim2.fromScale(0.7, 0.2), UDim2.fromScale(0.15, 0.74), CREAM)
	_ = t2
	bulbs(cab, Vector3.new(-HW - 9, 44.4, AZ + 1.2), Vector3.new(HW + 9, 44.4, AZ + 1.2), 30, 0.7)
	bulbs(cab, Vector3.new(-HW - 9, 31.6, AZ + 1.2), Vector3.new(HW + 9, 31.6, AZ + 1.2), 30, 0.7)

	-- ゲージ板
	local gp = part(cab, "GaugeBoard", Vector3.new(W - 6, 5, 0.4), CFrame.new(0, Cfg.WALL_TOP - 4.5, Cfg.BACK_WALL + 0.3), NAVY)
	deco(gp)
	local gg = sGui(gp, Enum.NormalId.Back, 16)
	gg.Name = "Gauge"
	local gl = label(gg, "大なだれゲージ", UDim2.fromScale(0.26, 0.7), UDim2.fromScale(0.015, 0.15), CREAM)
	gl.Name = "Lbl"
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = Color3.fromRGB(20, 14, 50)
	track.Size = UDim2.fromScale(0.68, 0.56)
	track.Position = UDim2.fromScale(0.29, 0.22)
	track.Parent = gg
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0.5, 0)
	tc.Parent = track
	local ts = Instance.new("UIStroke")
	ts.Color = GOLD
	ts.Thickness = 4
	ts.Parent = track
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = track
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0.5, 0)
	fc.Parent = fill
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new(Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 230, 90))
	fg.Parent = fill
	local pct = label(track, "0%", UDim2.fromScale(1, 0.9), UDim2.fromScale(0, 0.05), CREAM)
	pct.Name = "Pct"

	-- ぐるっと 囲む 観客デッキ（プレイヤーが 立つ 奥側）
	local deck = Instance.new("Folder")
	deck.Name = "Deck"
	deck.Parent = root
	-- 手前の 観客デッキ（受け皿の 前）
	local DY = 4
	local DZ = FRONT + 19
	trimBox(deck, "Stage", Vector3.new(W + 20, DY, 16), CFrame.new(0, DY / 2, DZ), NAVY2)
	part(deck, "StageTop", Vector3.new(W + 20, 0.4, 16), CFrame.new(0, DY + 0.2, DZ), Color3.fromRGB(240, 220, 180), Enum.Material.WoodPlanks)
	for i = 0, 3 do
		local h = DY * (i + 1) / 5
		part(deck, "Step", Vector3.new(16, h, 2), CFrame.new(0, h / 2, DZ + 8 + 2 * (4 - i) - 1), Color3.fromRGB(240, 220, 180), Enum.Material.WoodPlanks)
	end
	local railTop = part(deck, "Handrail", Vector3.new(W + 20, 0.5, 0.5), CFrame.new(0, DY + 3.2, DZ - 7.7), GOLD, Enum.Material.Metal)
	_ = railTop
	for i = 0, 8 do
		local x = -HW - 10 + (W + 20) * i / 8
		part(deck, "Post", Vector3.new(0.4, 3, 0.4), CFrame.new(x, DY + 1.7, DZ - 7.7), GOLD, Enum.Material.Metal)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.4, 6)
	spawn.CFrame = CFrame.new(0, DY + 0.4, DZ + 2)
	spawn.Color = GOLD
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 0.3
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = deck
	local dc = spawn:FindFirstChildOfClass("Decal")
	if dc then
		dc:Destroy()
	end

	-- まわりの 飾り：コインの塔と 光る柱
	for _, pos in { Vector3.new(-62, 0, -20), Vector3.new(62, 0, -20), Vector3.new(-66, 0, 24), Vector3.new(66, 0, 24) } do
		local h = 0
		for i = 1, 9 do
			local r = 7 - i * 0.35
			local c = part(root, "Tower", Vector3.new(1.4, r * 2, r * 2), CFrame.new(pos + Vector3.new(math.sin(i) * 0.6, h + 0.7, math.cos(i) * 0.6)) * M.FLAT, i % 3 == 0 and GOLD2 or GOLD, Enum.Material.Metal)
			c.Shape = Enum.PartType.Cylinder
			h += 1.4
		end
		local top = part(root, "TowerStar", Vector3.new(3, 3, 3), CFrame.new(pos + Vector3.new(0, h + 3, 0)) * CFrame.Angles(0, 0, math.rad(45)), CREAM, Enum.Material.Neon)
		top.Name = "Star"
		deco(top)
		local pl = Instance.new("PointLight")
		pl.Color = GOLD
		pl.Range = 24
		pl.Brightness = 1.5
		pl.Parent = top
	end
	-- 外周の 街灯
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 100, 0, math.sin(a) * 100 - 10)
		part(root, "Lamp", Vector3.new(0.8, 14, 0.8), CFrame.new(p + Vector3.new(0, 7, 0)), NAVY2)
		local b = part(root, "LampBall", Vector3.new(2.4, 2.4, 2.4), CFrame.new(p + Vector3.new(0, 15, 0)), i % 2 == 0 and PINK or CYAN, Enum.Material.Neon)
		b.Shape = Enum.PartType.Ball
		deco(b)
		local pl = Instance.new("PointLight")
		pl.Color = b.Color
		pl.Range = 20
		pl.Parent = b
	end

	local coins = Instance.new("Folder")
	coins.Name = "Coins"
	coins.Parent = root
	local launchers = Instance.new("Folder")
	launchers.Name = "Launchers"
	launchers.Parent = root

	return {
		root = root,
		pusher = pusher :: BasePart,
		prism = pr,
		coins = coins,
		launchers = launchers,
		trayFx = sp,
	}
end

return M
