--!strict
-- 小人サイズで 遊ぶ 巨大コイン落としの 台と まわりの 景色を つくる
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

-- コイン・延べ棒・にじ玉・金のかたまり・宝箱
function M.coin(kind: string): BasePart
	local D, T = Cfg.COIN_D, Cfg.COIN_T
	local p = Instance.new("Part")
	p.Anchored = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Metal
	p.Color = GOLD
	p.CastShadow = true
	local dens, fric = Cfg.COIN_DENS, 0.35
	local light: Color3? = nil
	if kind == "bar" then
		p.Name = "Bar"
		p.Size = Vector3.new(D * 0.6, D * 0.36, D * 1.05)
		p.Color = Color3.fromRGB(255, 205, 60)
		p.Material = Enum.Material.Foil
		dens = 0.9
		light = GOLD
	elseif kind == "orb" then
		p.Name = "Orb"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(10, 10, 10)
		p.Material = Enum.Material.Glass
		p.Transparency = 0.15
		p.Color = PINK
		dens, fric = 0.5, 0.6
		light = PINK
	elseif kind == "nugget" then
		p.Name = "Nugget"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(15, 15, 15)
		p.Color = Color3.fromRGB(255, 186, 40)
		dens, fric = 0.6, 0.6
		light = GOLD
	elseif kind == "chest" then
		p.Name = "Chest"
		p.Size = Vector3.new(22, 14, 16)
		p.Color = Color3.fromRGB(150, 82, 40)
		p.Material = Enum.Material.WoodPlanks
		dens, fric = 0.55, 0.45
		light = GOLD
		-- 金の 帯と ふた（溶接して いっしょに 動く）
		local function band(size: Vector3, off: CFrame, col: Color3, mat: Enum.Material?)
			local b = Instance.new("Part")
			b.Size = size
			b.CFrame = off
			b.Color = col
			b.Material = mat or Enum.Material.Metal
			b.Massless = true
			b.CanCollide = false
			b.CanQuery = false
			b.CanTouch = false
			b:SetAttribute("Off", off)
			b.Parent = p
		end
		band(Vector3.new(23, 1.4, 16.6), CFrame.new(0, 3, 0), GOLD)
		band(Vector3.new(1.6, 14.6, 16.6), CFrame.new(-6, 0, 0), GOLD)
		band(Vector3.new(1.6, 14.6, 16.6), CFrame.new(6, 0, 0), GOLD)
		band(Vector3.new(3.4, 4, 0.6), CFrame.new(0, 1, -8.3), Color3.fromRGB(255, 230, 120))
		p:SetAttribute("Weld", true) -- 置いたあとに 帯の 位置を 合わせる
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
	if light then
		local l = Instance.new("PointLight")
		l.Color = light
		l.Range = 18
		l.Brightness = 1.5
		l.Parent = p
		local e = Instance.new("ParticleEmitter")
		e.Texture = Img.fxSpark
		e.Rate = 8
		e.Lifetime = NumberRange.new(0.5, 1)
		e.Speed = NumberRange.new(2, 5)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.4), NumberSequenceKeypoint.new(1, 0) })
		e.LightEmission = 1
		e.Color = ColorSequence.new(light)
		e.Parent = p
	end
	p:SetAttribute("K", kind)
	return p
end

-- 宝箱の 飾りを 本体に 合わせて 溶接する（本体を 置いて workspace に 入れてから 呼ぶ）
function M.placeDeco(p: BasePart)
	if not p:GetAttribute("Weld") then
		return
	end
	for _, b in p:GetChildren() do
		local off = b:GetAttribute("Off")
		if b:IsA("BasePart") and typeof(off) == "CFrame" then
			b.CFrame = p.CFrame * off
			local w = Instance.new("WeldConstraint")
			w.Part0 = p
			w.Part1 = b
			w.Parent = b
		end
	end
end

-- 立てて置く向き（円柱の軸を たてに）
M.FLAT = CFrame.Angles(0, 0, math.pi / 2)

function M.build()
	local root = Instance.new("Folder")
	root.Name = "Pusher"
	root.Parent = workspace
	local cab = Instance.new("Folder")
	cab.Name = "Cabinet"
	cab.Parent = root
	local BZ = -100 -- 台の いちばん奥

	-- 地面：夕方の おもちゃ広場
	local ground = part(root, "Ground", Vector3.new(900, 2, 900), CFrame.new(0, -1, 0), Color3.fromRGB(92, 72, 140), Enum.Material.SmoothPlastic)
	_ = ground
	for i = -4, 4 do
		for j = -4, 4 do
			if (i + j) % 2 == 0 then
				local t = part(root, "Tile", Vector3.new(60, 0.1, 60), CFrame.new(i * 60, 0.05, j * 60 - 20), Color3.fromRGB(110, 88, 168))
				deco(t)
			end
		end
	end

	-- 本体の 箱（下の台の 下）
	trimBox(cab, "Body", Vector3.new(W + 16, Y0 - 2, FRONT - BZ + 4), CFrame.new(0, (Y0 - 2) / 2, (FRONT + BZ) / 2), NAVY)
	for _, sx in { -1, 1 } do
		neonLine(cab, Vector3.new(sx * (HW + 8.1), 5, BZ), Vector3.new(sx * (HW + 8.1), 5, FRONT), PINK, 0.8)
		neonLine(cab, Vector3.new(sx * (HW + 8.1), 12, BZ), Vector3.new(sx * (HW + 8.1), 12, FRONT), CYAN, 0.8)
	end

	-- 下の台（押し台の下まで 続く）
	local floor = part(root, "Floor", Vector3.new(W + 4, 4, FRONT - BZ), CFrame.new(0, Y0 - 2, (FRONT + BZ) / 2), STEEL, Enum.Material.Metal)
	floor.CustomPhysicalProperties = PhysicalProperties.new(1, 0.35, 0.05, 1, 1)
	for k = 0, 6 do
		local s = part(root, "Stripe", Vector3.new(W, 0.05, 0.8), CFrame.new(0, Y0 + 0.03, -4 + k * 10), Color3.fromRGB(170, 178, 196))
		deco(s)
	end
	-- 「ここから 落とせ」の 矢印
	for k = -2, 2 do
		local a = part(root, "Arrow", Vector3.new(8, 0.06, 3), CFrame.new(k * 26, Y0 + 0.04, FRONT - 6) * CFrame.Angles(0, math.rad(45), 0), GOLD, Enum.Material.Neon)
		a.Transparency = 0.3
		deco(a)
		local b = part(root, "Arrow", Vector3.new(8, 0.06, 3), CFrame.new(k * 26, Y0 + 0.04, FRONT - 6) * CFrame.Angles(0, math.rad(-45), 0), GOLD, Enum.Material.Neon)
		b.Transparency = 0.3
		deco(b)
	end
	local lip = part(root, "Lip", Vector3.new(W + 4, 1, 1.4), CFrame.new(0, Y0 - 0.5, FRONT - 0.7), GOLD, Enum.Material.Metal)
	deco(lip)
	bulbs(root, Vector3.new(-HW, Y0 - 3, FRONT + 0.4), Vector3.new(HW, Y0 - 3, FRONT + 0.4), 34, 1.4)

	-- 左右の ガラス（小人が 落ちないように 高め）
	local GH = Cfg.GLASS_H
	for _, sx in { -1, 1 } do
		local g = part(root, "Glass", Vector3.new(2, GH, FRONT - BZ), CFrame.new(sx * (HW + 1), Y0 + GH / 2, (FRONT + BZ) / 2), Color3.fromRGB(200, 230, 255), Enum.Material.Glass)
		g.Transparency = 0.82
		g.CastShadow = false
		local rail = part(root, "GlassRail", Vector3.new(3, 1.4, FRONT - BZ + 1), CFrame.new(sx * (HW + 1), Y0 + GH + 0.7, (FRONT + BZ) / 2), GOLD, Enum.Material.Metal)
		deco(rail)
		bulbs(root, Vector3.new(sx * (HW + 1), Y0 + GH + 2, BZ + 10), Vector3.new(sx * (HW + 1), Y0 + GH + 2, FRONT), 24, 1.5)
	end

	-- 奥の壁（押し台は この下を くぐる）
	local wallBot = Y0 + Cfg.PUSH_H + 0.4
	local wallH = Cfg.WALL_TOP - wallBot
	local wallD = Cfg.BACK_WALL - BZ
	part(root, "BackWall", Vector3.new(W + 4, wallH, wallD), CFrame.new(0, wallBot + wallH / 2, BZ + wallD / 2), NAVY2)
	local wf = part(root, "WallFace", Vector3.new(W, wallH, 0.4), CFrame.new(0, wallBot + wallH / 2, Cfg.BACK_WALL + 0.1), NAVY2)
	deco(wf)
	local wg = sGui(wf, Enum.NormalId.Back, 6)
	local wbg = Instance.new("Frame")
	wbg.Size = UDim2.fromScale(1, 1)
	wbg.BorderSizePixel = 0
	wbg.BackgroundColor3 = NAVY2
	wbg.Parent = wg
	local wgr = Instance.new("UIGradient")
	wgr.Color = ColorSequence.new(Color3.fromRGB(110, 70, 200), Color3.fromRGB(40, 26, 100))
	wgr.Rotation = 90
	wgr.Parent = wbg
	local wl = label(wg, "★ みんなで おして みんなで もらう ★", UDim2.fromScale(0.7, 0.05), UDim2.fromScale(0.15, 0.93), GOLD)
	wl.Name = "Msg"
	local wedge = part(root, "WallEdge", Vector3.new(W + 4, 1.4, 1.6), CFrame.new(0, wallBot - 0.1, Cfg.BACK_WALL + 0.4), GOLD, Enum.Material.Metal)
	deco(wedge)
	bulbs(root, Vector3.new(-HW + 3, Cfg.WALL_TOP - 3, Cfg.BACK_WALL + 1), Vector3.new(HW - 3, Cfg.WALL_TOP - 3, Cfg.BACK_WALL + 1), 30, 1.6)

	-- 左右の 柱（ネオンと 星）
	for _, sx in { -1, 1 } do
		trimBox(cab, "Pillar", Vector3.new(10, Cfg.WALL_TOP + 8, 10), CFrame.new(sx * (HW + 7), (Cfg.WALL_TOP + 8) / 2, Cfg.BACK_WALL - 4), NAVY)
		neonLine(cab, Vector3.new(sx * (HW + 7), 4, Cfg.BACK_WALL + 1.1), Vector3.new(sx * (HW + 7), Cfg.WALL_TOP + 6, Cfg.BACK_WALL + 1.1), sx < 0 and PINK or CYAN, 1)
		local star = part(cab, "Star", Vector3.new(10, 10, 10), CFrame.new(sx * (HW + 7), Cfg.WALL_TOP + 16, Cfg.BACK_WALL - 4) * CFrame.Angles(0, 0, math.rad(45)), GOLD, Enum.Material.Neon)
		deco(star)
	end

	-- 看板（壁の いちばん上）
	local sign = part(cab, "Sign", Vector3.new(W, 12, 1), CFrame.new(0, Cfg.WALL_TOP - 9, Cfg.BACK_WALL + 0.5), NAVY)
	deco(sign)
	local sg = sGui(sign, Enum.NormalId.Back, 8)
	local t1 = label(sg, "小人になって 巨大コイン落とし！", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)
	t1.Name = "Title"

	-- コインが 出てくる 投入口（看板の 下）
	local chute = part(root, "Chute", Vector3.new(W - 8, 5, 8), CFrame.new(0, Cfg.WALL_TOP - 19, Cfg.BACK_WALL + 4), GOLD2, Enum.Material.Metal)
	deco(chute)
	for k = 0, 8 do
		local x = -HW + 12 + k * ((W - 24) / 8)
		local slot = part(root, "Slot", Vector3.new(12, 1.2, 4), CFrame.new(x, Cfg.WALL_TOP - 21.6, Cfg.BACK_WALL + 4), Color3.fromRGB(20, 12, 40))
		deco(slot)
	end

	-- 背面パネルの 大きな モニター（中身は 各プレイヤーの 画面側で 動かす）
	local MW = W - 24
	local MH = MW / 3.83
	local MY = Cfg.BALCONY_Y + 6 + MH / 2
	local MZ = Cfg.BACK_WALL + 0.5
	local mon = part(root, "Monitor", Vector3.new(MW, MH, 0.4), CFrame.new(0, MY, MZ), Color3.fromRGB(10, 6, 24))
	deco(mon)
	for _, e in { { 0, MH / 2 + 0.8, MW + 3, 1.6 }, { 0, -MH / 2 - 0.8, MW + 3, 1.6 }, { MW / 2 + 0.8, 0, 1.6, MH }, { -MW / 2 - 0.8, 0, 1.6, MH } } do
		local f = part(root, "MonFrame", Vector3.new(e[3], e[4], 1), CFrame.new(e[1], MY + e[2], MZ + 0.2), GOLD, Enum.Material.Metal)
		deco(f)
		local n = part(root, "Neon", Vector3.new(math.max(e[3] - 0.8, 0.4), math.max(e[4] - 0.8, 0.4), 0.4), CFrame.new(e[1], MY + e[2], MZ + 0.8), CYAN, Enum.Material.Neon)
		n.Name = "MonNeon"
		deco(n)
	end

	-- スタート台（壁から 出っぱる ベランダ。ここから 台へ 飛びおりる）
	local BY, BD = Cfg.BALCONY_Y, Cfg.BALCONY_D
	local BW = 44
	part(root, "Balcony", Vector3.new(BW, 2, BD), CFrame.new(0, BY - 1, Cfg.BACK_WALL + BD / 2), Color3.fromRGB(240, 220, 180), Enum.Material.WoodPlanks)
	local bt = part(root, "BalconyTrim", Vector3.new(BW + 0.4, 0.8, 0.8), CFrame.new(0, BY - 1.6, Cfg.BACK_WALL + BD), GOLD, Enum.Material.Metal)
	deco(bt)
	for _, sx in { -1, 1 } do
		part(root, "BalconyRail", Vector3.new(0.8, 3.4, BD), CFrame.new(sx * (BW / 2 - 0.4), BY + 1.7, Cfg.BACK_WALL + BD / 2), GOLD, Enum.Material.Metal)
		part(root, "BalconyRail", Vector3.new(BW / 2 - 8, 3.4, 0.8), CFrame.new(sx * (BW / 4 + 4), BY + 1.7, Cfg.BACK_WALL + BD - 0.4), GOLD, Enum.Material.Metal)
	end
	-- 柵に つけた 案内板（目の高さを ふさがないよう 低く）
	for _, sx in { -1, 1 } do
		local jp = part(root, "JumpSign", Vector3.new(BW / 2 - 9, 2.6, 0.3), CFrame.new(sx * (BW / 4 + 4), BY + 1.9, Cfg.BACK_WALL + BD - 1), PINK)
		deco(jp)
		local jg = sGui(jp, Enum.NormalId.Back, 20)
		label(jg, "↓ 飛びおりて GO！", UDim2.fromScale(0.96, 0.84), UDim2.fromScale(0.02, 0.08), CREAM)
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(14, 0.4, 6)
	spawn.CFrame = CFrame.new(0, BY + 0.2, Cfg.BACK_WALL + 4)
	spawn.Color = GOLD
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 0.3
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = root
	local dc = spawn:FindFirstChildOfClass("Decal")
	if dc then
		dc:Destroy()
	end

	-- 押し台（物理で うごかす：PrismaticConstraint の サーボ）
	local guide = part(root, "Guide", Vector3.new(1, 1, 1), CFrame.new(0, Y0 - 6, -60), NAVY)
	guide.Transparency = 1
	deco(guide)
	local pz = Cfg.PUSH_FRONT_IN - Cfg.PUSH_D / 2
	local pc = CFrame.new(0, Y0 + Cfg.PUSH_H / 2 + 0.1, pz)
	local pusher = part(root, "PusherBlock", Vector3.new(W - 2, Cfg.PUSH_H, Cfg.PUSH_D), pc, Color3.fromRGB(230, 236, 246), Enum.Material.Metal)
	pusher.Anchored = false
	pusher.CustomPhysicalProperties = PhysicalProperties.new(10, 0.5, 0, 1, 1)
	local function weldDeco(p: BasePart)
		p.Anchored = false
		p.Massless = true
		deco(p)
		local w = Instance.new("WeldConstraint")
		w.Part0 = pusher
		w.Part1 = p
		w.Parent = p
	end
	local band = part(pusher, "Band", Vector3.new(W - 2.4, 3, 0.4), pc * CFrame.new(0, 0, Cfg.PUSH_D / 2 + 0.15), PINK, Enum.Material.Neon)
	weldDeco(band)
	local edge = part(pusher, "Edge", Vector3.new(W - 2, 0.6, 1.2), pc * CFrame.new(0, Cfg.PUSH_H / 2 - 0.2, Cfg.PUSH_D / 2 - 0.5), GOLD, Enum.Material.Metal)
	weldDeco(edge)
	for k = -3, 3 do
		local ch = part(pusher, "Chevron", Vector3.new(6, 0.1, 2), pc * CFrame.new(k * 18, Cfg.PUSH_H / 2 + 0.06, Cfg.PUSH_D / 2 - 6) * CFrame.Angles(0, math.rad(35), 0), Color3.fromRGB(255, 170, 60))
		weldDeco(ch)
	end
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
	pr.ServoMaxForce = 1e12
	pr.Speed = Cfg.PUSH_SPEED
	pr.LimitsEnabled = true
	pr.LowerLimit = 0
	pr.UpperLimit = Cfg.PUSH_STROKE
	pr.TargetPosition = 0
	pr.Parent = pusher

	-- 受け皿（ふちから 落ちた コインを 集める）
	local trayCF = CFrame.new(0, Y0 - 13, FRONT + 13) * CFrame.Angles(math.rad(14), 0, 0)
	local tray = part(root, "Tray", Vector3.new(W + 6, 1.2, 28), trayCF, Color3.fromRGB(255, 214, 90), Enum.Material.Metal)
	_ = tray
	part(root, "TrayLip", Vector3.new(W + 10, 14, 2), CFrame.new(0, Y0 - 14, FRONT + 27), NAVY)
	local glow = part(root, "TrayGlow", Vector3.new(W, 0.4, 24), trayCF * CFrame.new(0, 0.8, 0), GOLD, Enum.Material.Neon)
	glow.Transparency = 0.55
	deco(glow)
	local tl = Instance.new("SurfaceLight")
	tl.Face = Enum.NormalId.Top
	tl.Color = GOLD
	tl.Brightness = 2
	tl.Range = 30
	tl.Parent = glow

	-- 手前の アーチ（台の上の 小人から 見える「ゴール」）
	local AZ = FRONT + 34
	for _, sx in { -1, 1 } do
		trimBox(cab, "Arch", Vector3.new(10, 70, 10), CFrame.new(sx * (HW + 4), 35, AZ), NAVY)
		neonLine(cab, Vector3.new(sx * (HW + 4), 4, AZ - 5.1), Vector3.new(sx * (HW + 4), 68, AZ - 5.1), sx < 0 and CYAN or PINK, 1)
		local star = part(cab, "Star", Vector3.new(9, 9, 9), CFrame.new(sx * (HW + 4), 78, AZ) * CFrame.Angles(0, 0, math.rad(45)), GOLD, Enum.Material.Neon)
		deco(star)
	end
	local goal = part(cab, "GoalSign", Vector3.new(W + 18, 16, 3), CFrame.new(0, 62, AZ), NAVY)
	local gg = sGui(goal, Enum.NormalId.Front, 8)
	local gbg = Instance.new("Frame")
	gbg.Size = UDim2.fromScale(1, 1)
	gbg.BorderSizePixel = 0
	gbg.BackgroundColor3 = NAVY
	gbg.Parent = gg
	local ggr = Instance.new("UIGradient")
	ggr.Color = ColorSequence.new(Color3.fromRGB(255, 120, 60), Color3.fromRGB(200, 40, 110))
	ggr.Rotation = 90
	ggr.Parent = gbg
	label(gg, "▼ ここに おとせ！ ▼", UDim2.fromScale(0.9, 0.78), UDim2.fromScale(0.05, 0.11), CREAM)
	bulbs(cab, Vector3.new(-HW - 8, 71, AZ - 1.8), Vector3.new(HW + 8, 71, AZ - 1.8), 36, 1.6)
	bulbs(cab, Vector3.new(-HW - 8, 53, AZ - 1.8), Vector3.new(HW + 8, 53, AZ - 1.8), 36, 1.6)

	-- まわりの 飾り：コインの塔と 光る 街灯
	for _, pos in { Vector3.new(-150, 0, -60), Vector3.new(150, 0, -60), Vector3.new(-160, 0, 60), Vector3.new(160, 0, 60) } do
		local h = 0
		for i = 1, 10 do
			local r = 18 - i * 0.9
			local c = part(root, "Tower", Vector3.new(3.4, r * 2, r * 2), CFrame.new(pos + Vector3.new(math.sin(i) * 1.4, h + 1.7, math.cos(i) * 1.4)) * M.FLAT, i % 3 == 0 and GOLD2 or GOLD, Enum.Material.Metal)
			c.Shape = Enum.PartType.Cylinder
			h += 3.4
		end
		local top = part(root, "Star", Vector3.new(7, 7, 7), CFrame.new(pos + Vector3.new(0, h + 6, 0)) * CFrame.Angles(0, 0, math.rad(45)), CREAM, Enum.Material.Neon)
		deco(top)
		local pl = Instance.new("PointLight")
		pl.Color = GOLD
		pl.Range = 40
		pl.Brightness = 1.5
		pl.Parent = top
	end
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 240, 0, math.sin(a) * 240 - 20)
		part(root, "Lamp", Vector3.new(2, 30, 2), CFrame.new(p + Vector3.new(0, 15, 0)), NAVY2)
		local b = part(root, "LampBall", Vector3.new(6, 6, 6), CFrame.new(p + Vector3.new(0, 32, 0)), i % 2 == 0 and PINK or CYAN, Enum.Material.Neon)
		b.Shape = Enum.PartType.Ball
		deco(b)
		local pl = Instance.new("PointLight")
		pl.Color = b.Color
		pl.Range = 40
		pl.Parent = b
	end

	local coins = Instance.new("Folder")
	coins.Name = "Coins"
	coins.Parent = root

	return {
		root = root,
		pusher = pusher :: BasePart,
		prism = pr,
		coins = coins,
		spawnCF = spawn.CFrame + Vector3.new(0, 4, 0),
	}
end

return M
