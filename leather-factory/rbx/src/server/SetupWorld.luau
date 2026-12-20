-- 世界を パーツだけで 組み立てる（Workspace が 空でも 動く）
-- もふもふの森（共有の 狩り場）・環状道路・工房×8・大口注文の ボード
-- 動物・お客さん・製品・ふわふわ銃の 見た目も ここで 作る
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Img = require(RS:WaitForChild("Shared"):WaitForChild("Img"))

local W = {}

local CREAM = Color3.fromRGB(255, 246, 225)
local NAVY = Color3.fromRGB(52, 36, 30)
local GOLD = Color3.fromRGB(255, 196, 64)
local WOOD = Color3.fromRGB(176, 122, 74)
local WOOD2 = Color3.fromRGB(120, 78, 46)
local GRASS = Color3.fromRGB(110, 178, 82)
local FONT = Enum.Font.GothamBlack

local rng = Random.new()

-- ================= 道具 =================
local function part(parent, name, size, cf, col, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
W.part = part

local function wedge(parent, name, size, cf, col, mat)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Parent = parent
	return p
end

-- 縦向きの 円柱（Roblox の 円柱は X軸 向きなので 回す）
local UPCYL = CFrame.Angles(0, 0, math.pi / 2)
local function cyl(parent, name, r, h, cf, col, mat)
	return part(parent, name, Vector3.new(h, r * 2, r * 2), cf * UPCYL, col, mat, Enum.PartType.Cylinder)
end
W.cyl = cyl

local function ball(parent, name, d, cf, col, mat)
	return part(parent, name, Vector3.new(d, d, d), cf, col, mat, Enum.PartType.Ball)
end

local function sGui(p, face, ppu)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppu or 30
	g.LightInfluence = 0.2
	g.Parent = p
	return g
end
W.sGui = sGui

local function label(parent, text, size, pos, col, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.Text = text
	l.TextScaled = true
	l.Font = font or FONT
	l.TextColor3 = col or CREAM
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = NAVY
	s.Parent = l
	l.Parent = parent
	return l
end
W.label = label

local function prompt(p, action, object, hold)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = hold or 0
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.Parent = p
	return pp
end
W.prompt = prompt

-- 部品を 1つの 根っこに 溶接して まとめて 動かせるように
local function weldAll(model, root)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
			d.CanTouch = false
		end
	end
end
W.weldAll = weldAll

-- 物理で なめらかに 動く 根っこ（位置と 向きを 目標に 合わせる）
local function mover(root, force)
	local a = Instance.new("Attachment")
	a.Name = "MoveAtt"
	a.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = a
	ap.MaxForce = force or 1e7
	ap.Responsiveness = 16
	ap.ApplyAtCenterOfMass = true
	ap.Position = root.Position
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a
	ao.MaxTorque = force or 1e7
	ao.Responsiveness = 14
	ao.CFrame = root.CFrame
	ao.Parent = root
	return ap, ao
end
W.mover = mover

local function sparkles(parent, col, rate)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = Img.fxSpark
	pe.Color = ColorSequence.new(col)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Rate = rate or 6
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = parent
	return pe
end
W.sparkles = sparkles

-- ================= 木・花 =================
local function tree(parent, pos, s)
	s = s or 1
	local m = Instance.new("Model")
	m.Name = "Tree"
	cyl(m, "Trunk", 1.1 * s, 9 * s, CFrame.new(pos + Vector3.new(0, 4.5 * s, 0)), WOOD2, Enum.Material.Wood)
	local greens = { Color3.fromRGB(70, 150, 70), Color3.fromRGB(90, 170, 80), Color3.fromRGB(60, 132, 74) }
	ball(m, "Leaf", 9 * s, CFrame.new(pos + Vector3.new(0, 11 * s, 0)), greens[rng:NextInteger(1, 3)], Enum.Material.Grass)
	ball(m, "Leaf", 6.5 * s, CFrame.new(pos + Vector3.new(2.6 * s, 9 * s, 1 * s)), greens[rng:NextInteger(1, 3)], Enum.Material.Grass)
	ball(m, "Leaf", 6 * s, CFrame.new(pos + Vector3.new(-2.4 * s, 9.6 * s, -1.4 * s)), greens[rng:NextInteger(1, 3)], Enum.Material.Grass)
	ball(m, "Leaf", 5 * s, CFrame.new(pos + Vector3.new(0.4 * s, 14.4 * s, 0.6 * s)), greens[rng:NextInteger(1, 3)], Enum.Material.Grass)
	m.Parent = parent
	return m
end

local FLOWER = { Color3.fromRGB(255, 120, 160), Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 140, 255), Color3.fromRGB(255, 150, 80) }

-- ================= 世界 =================
function W.buildWorld()
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	part(world, "Ground", Vector3.new(1000, 2, 1000), CFrame.new(0, -1, 0), GRASS, Enum.Material.Grass)
	-- 森の 地面（少し 明るい 円）
	part(world, "Meadow", Vector3.new(0.2, (Cfg.MEADOW_R + 8) * 2, (Cfg.MEADOW_R + 8) * 2), CFrame.new(0, 0.05, 0) * UPCYL, Color3.fromRGB(132, 196, 92), Enum.Material.Grass, Enum.PartType.Cylinder)

	-- 環状道路と 歩道
	local road = Instance.new("Folder")
	road.Name = "Road"
	road.Parent = world
	local N = 72
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local len = 2 * math.pi * Cfg.ROAD_R / N * 1.06
		local cf = CFrame.lookAt(dir * Cfg.ROAD_R + Vector3.new(0, 0.15, 0), dir * Cfg.ROAD_R + Vector3.new(0, 0.15, 0) + Vector3.new(-dir.Z, 0, dir.X))
		part(road, "Road", Vector3.new(Cfg.ROAD_W, 0.3, len), cf, Color3.fromRGB(86, 84, 96), Enum.Material.Asphalt)
		if i % 2 == 0 then
			part(road, "Line", Vector3.new(0.5, 0.32, len * 0.5), cf, Color3.fromRGB(250, 240, 200))
		end
		local len2 = 2 * math.pi * (Cfg.ROAD_R + Cfg.ROAD_W / 2 + 3.5) / N * 1.06
		local p2 = dir * (Cfg.ROAD_R + Cfg.ROAD_W / 2 + 3.5) + Vector3.new(0, 0.25, 0)
		part(road, "Walk", Vector3.new(7, 0.5, len2), CFrame.lookAt(p2, p2 + Vector3.new(-dir.Z, 0, dir.X)), i % 2 == 0 and Color3.fromRGB(236, 222, 196) or Color3.fromRGB(222, 206, 178), Enum.Material.Concrete)
		local len3 = 2 * math.pi * (Cfg.ROAD_R - Cfg.ROAD_W / 2 - 2) / N * 1.06
		local p3 = dir * (Cfg.ROAD_R - Cfg.ROAD_W / 2 - 2) + Vector3.new(0, 0.6, 0)
		part(road, "Curb", Vector3.new(1.2, 1.2, len3), CFrame.lookAt(p3, p3 + Vector3.new(-dir.Z, 0, dir.X)), Color3.fromRGB(250, 250, 250), Enum.Material.Concrete)
	end

	-- 森の 木（外周を ぐるっと）と 花
	local deco = Instance.new("Folder")
	deco.Name = "Nature"
	deco.Parent = world
	for i = 0, 37 do
		local a = i / 38 * math.pi * 2 + rng:NextNumber(-0.06, 0.06)
		local r = Cfg.MEADOW_R + rng:NextNumber(-2, 5)
		tree(deco, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), rng:NextNumber(0.9, 1.3))
	end
	for _, p in { Vector3.new(38, 0, 22), Vector3.new(-42, 0, -18), Vector3.new(-14, 0, 50), Vector3.new(20, 0, -48), Vector3.new(56, 0, -20), Vector3.new(-56, 0, 30) } do
		tree(deco, p * 1.5, 1.15)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.4
		tree(deco, Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(85, 100), rng:NextNumber(1, 1.3))
	end
	-- 工房の あいだにも 大きな木
	for i = 0, Cfg.SLOTS - 1 do
		local a = (i + 0.5) / Cfg.SLOTS * math.pi * 2
		tree(deco, Vector3.new(math.cos(a), 0, math.sin(a)) * (Cfg.PLOT_R - 6), 1.7)
		tree(deco, Vector3.new(math.cos(a), 0, math.sin(a)) * (Cfg.PLOT_R + 26), 1.4)
	end
	for _ = 1, 240 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = math.sqrt(rng:NextNumber(0.03, 1)) * (Cfg.MEADOW_R - 4)
		local p = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local f = ball(deco, "Flower", rng:NextNumber(0.7, 1.2), CFrame.new(p + Vector3.new(0, 0.6, 0)), FLOWER[rng:NextInteger(1, #FLOWER)], Enum.Material.SmoothPlastic)
		f.CanCollide = false
		local st = part(deco, "Stem", Vector3.new(0.2, 0.6, 0.2), CFrame.new(p + Vector3.new(0, 0.2, 0)), Color3.fromRGB(70, 140, 60))
		st.CanCollide = false
	end
	for _ = 1, 24 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(20, Cfg.MEADOW_R - 10)
		local s = rng:NextNumber(2, 4)
		ball(deco, "Rock", s, CFrame.new(math.cos(a) * r, s * 0.25, math.sin(a) * r), Color3.fromRGB(150, 150, 160), Enum.Material.Slate)
	end

	-- まん中：大口注文の あずまや
	local hub = Instance.new("Model")
	hub.Name = "OrderHub"
	hub.Parent = world
	cyl(hub, "Floor", 10, 1, CFrame.new(0, 0.5, 0), Color3.fromRGB(240, 226, 198), Enum.Material.WoodPlanks)
	cyl(hub, "FloorTrim", 10.4, 0.6, CFrame.new(0, 0.3, 0), WOOD2, Enum.Material.Wood)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		cyl(hub, "Post", 0.5, 11, CFrame.new(math.cos(a) * 8.5, 6, math.sin(a) * 8.5), CREAM, Enum.Material.Wood)
	end
	cyl(hub, "Roof", 11.5, 1.2, CFrame.new(0, 11.8, 0), Color3.fromRGB(200, 70, 60), Enum.Material.SmoothPlastic)
	cyl(hub, "Roof2", 8, 1.4, CFrame.new(0, 13, 0), Color3.fromRGB(230, 90, 76), Enum.Material.SmoothPlastic)
	cyl(hub, "Roof3", 4.5, 1.4, CFrame.new(0, 14.3, 0), Color3.fromRGB(200, 70, 60), Enum.Material.SmoothPlastic)
	ball(hub, "Top", 2.4, CFrame.new(0, 15.6, 0), GOLD, Enum.Material.Metal)
	local desk = part(hub, "Desk", Vector3.new(6, 3.6, 6), CFrame.new(0, 2.8, 0), WOOD, Enum.Material.WoodPlanks)
	part(hub, "DeskTop", Vector3.new(6.6, 0.4, 6.6), CFrame.new(0, 4.8, 0), WOOD2, Enum.Material.Wood)
	-- 箱の 山（納品物の 置き場）
	for i, o in { Vector3.new(-1.4, 5.6, -1.2), Vector3.new(1.3, 5.6, 0.9), Vector3.new(0, 6.9, 0) } do
		part(hub, "Box" .. i, Vector3.new(1.8, 1.4, 1.6), CFrame.new(o) * CFrame.Angles(0, i, 0), Color3.fromRGB(210, 160, 100), Enum.Material.Cardboard)
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "OrderBoard"
	-- 木より 高く、木に かくれない。大きさは 距離で 変わる（近くで 画面を ふさがない）
	bb.Size = UDim2.fromScale(26, 11.8)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 30, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 420
	bb.LightInfluence = 0
	bb.Parent = desk
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(70, 44, 32)
	bg.BackgroundTransparency = 0.05
	bg.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.12, 0)
	c.Parent = bg
	local s = Instance.new("UIStroke")
	s.Thickness = 4
	s.Color = GOLD
	s.Parent = bg
	label(bg, "📦 みんなで 大口注文", UDim2.fromScale(0.95, 0.23), UDim2.fromScale(0.025, 0.04), GOLD).Name = "Head"
	label(bg, "準備中…", UDim2.fromScale(0.95, 0.28), UDim2.fromScale(0.025, 0.28), CREAM).Name = "Body"
	local barBg = Instance.new("Frame")
	barBg.Name = "BarBg"
	barBg.Size = UDim2.fromScale(0.927, 0.147)
	barBg.Position = UDim2.fromScale(0.036, 0.6)
	barBg.BackgroundColor3 = Color3.fromRGB(40, 26, 20)
	barBg.Parent = bg
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(0.5, 0)
	c2.Parent = barBg
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Size = UDim2.fromScale(0, 1)
	bar.BackgroundColor3 = Color3.fromRGB(120, 220, 110)
	bar.Parent = barBg
	local c3 = Instance.new("UICorner")
	c3.CornerRadius = UDim.new(0.5, 0)
	c3.Parent = bar
	label(bg, "", UDim2.fromScale(0.95, 0.17), UDim2.fromScale(0.025, 0.79), CREAM).Name = "Foot"
	local pp = prompt(desk, "納品する", "大口注文")
	pp.Name = "OrderPrompt"

	-- 最初に 立つ 場所（すぐ 自分の 工房へ 運ぶ）
	local sp = Instance.new("SpawnLocation")
	sp.Name = "Spawn"
	sp.Anchored = true
	sp.Size = Vector3.new(8, 0.4, 8)
	sp.CFrame = CFrame.new(0, 1.2, -14)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Neutral = true
	sp.Duration = 0
	sp.Parent = world
	local dec = sp:FindFirstChildOfClass("Decal")
	if dec then
		dec:Destroy()
	end

	local creatures = Instance.new("Folder")
	creatures.Name = "Creatures"
	creatures.Parent = workspace
	local drops = Instance.new("Model") -- まとめて 白い ふちどりを つけるため Model
	drops.Name = "Drops"
	drops.Parent = workspace
	local npcs = Instance.new("Folder")
	npcs.Name = "Customers"
	npcs.Parent = workspace
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = workspace

	return { world = world, hub = hub, board = bb, orderPrompt = pp, creatures = creatures, drops = drops, npcs = npcs, plots = plots }
end

-- ================= 工房 =================
-- 工房の 向き：ローカル -Z が 道路（森）側。前の 端が z = -PLOT_D/2
function W.slotCF(slot)
	return Cfg.slotCF(slot)
end

local AWN = { Color3.fromRGB(200, 60, 56), Color3.fromRGB(255, 244, 226) }
local WALL = Color3.fromRGB(236, 222, 196)
local WALL2 = Color3.fromRGB(178, 104, 76)

--[[ 工房の 配置（上から 見た図。下が 道路）
	u = 左→右（0〜1）、v = 奥→手前（0〜1）
	左はしに 縦長の 革干し場、左奥に 染色・鞣し
	右に 建物：上の部屋＝工房（奥の壁に ミシン置き×3、右に 作業場×2）
	           下の部屋＝お店（左上に お金・レジ、左壁に 棚、右に 棚×3）
	建物の 前に テラス（看板・飾り・道具屋）
]]
function W.buildPlot(parent, slot, ownerName, ownerId)
	local cf, ang = W.slotCF(slot)
	local m = Instance.new("Model")
	m.Name = "Plot" .. slot
	m:SetAttribute("Slot", slot)
	m:SetAttribute("Owner", ownerId or 0)
	local PW, PD = Cfg.PLOT_W, Cfg.PLOT_D
	local function X(u)
		return -(u - 0.5) * PW
	end
	local function Z(v)
		return (0.5 - v) * PD
	end
	local function P(u, v, y)
		return cf * CFrame.new(X(u), y or 0, Z(v))
	end
	local function box(parent2, name, u0, u1, v0, v1, y0, h, col, mat)
		local sx = math.abs(X(u1) - X(u0))
		local sz = math.abs(Z(v1) - Z(v0))
		return part(parent2, name, Vector3.new(math.max(0.2, sx), h, math.max(0.2, sz)), cf * CFrame.new((X(u0) + X(u1)) / 2, y0 + h / 2, (Z(v0) + Z(v1)) / 2), col, mat)
	end
	local TU, TV = 1.2 / PW, 1.2 / PD -- 壁の あつさ
	local FY = 0.9 -- 床の 高さ

	-- ===== 地面・床 =====
	box(m, "Yard", 0, 1, 0, 1, 0, 0.6, Color3.fromRGB(206, 182, 136), Enum.Material.Ground)
	box(m, "Path", 0.1, 0.34, 0.25, 1, 0.6, 0.1, Color3.fromRGB(226, 210, 176), Enum.Material.Cobblestone)
	box(m, "WorkFloor", 0.36, 0.976, 0.037, 0.346, 0.6, 0.3, Color3.fromRGB(196, 150, 104), Enum.Material.WoodPlanks)
	box(m, "ShopFloor", 0.36, 0.976, 0.346, 0.773, 0.6, 0.3, Color3.fromRGB(246, 238, 222), Enum.Material.Marble)
	box(m, "Rug", 0.47, 0.66, 0.48, 0.7, FY, 0.08, Color3.fromRGB(190, 70, 70), Enum.Material.Fabric)
	box(m, "Terrace", 0.36, 0.976, 0.785, 0.975, 0.6, 0.3, Color3.fromRGB(222, 176, 120), Enum.Material.WoodPlanks)
	box(m, "Step", 0.36, 0.976, 0.975, 1.0, 0.2, 0.6, Color3.fromRGB(200, 190, 176), Enum.Material.Concrete)

	-- ===== 白い 柵（奥と 左右） =====
	local fence = Instance.new("Model")
	fence.Name = "Fence"
	fence.Parent = m
	local FC = Color3.fromRGB(250, 248, 240)
	box(fence, "RailB", 0, 1, 0, TV * 0.5, 2, 0.5, FC, Enum.Material.Wood)
	box(fence, "RailL", 0, TU * 0.5, 0, 1, 2, 0.5, FC, Enum.Material.Wood)
	box(fence, "RailR", 1 - TU * 0.5, 1, 0, 1, 2, 0.5, FC, Enum.Material.Wood)
	for i = 0, 16 do
		local u = i / 16
		box(fence, "Picket", u - 0.004, u + 0.004, 0, TV * 0.5, 0, 3.2, FC, Enum.Material.Wood)
	end
	for i = 0, 14 do
		local v = i / 14
		box(fence, "Picket", 0, TU * 0.5, v - 0.005, v + 0.005, 0, 3.2, FC, Enum.Material.Wood)
		box(fence, "Picket", 1 - TU * 0.5, 1, v - 0.005, v + 0.005, 0, 3.2, FC, Enum.Material.Wood)
	end

	-- ===== 建物の 壁 =====
	local WH = 16 -- 高めの 壁で 建物らしく
	local DH = 10 -- 入口の 高さ
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	walls.Parent = m
	local function wall(u0, u1, v0, v1, col)
		box(walls, "Wall", u0, u1, v0, v1, FY, WH, col or WALL, Enum.Material.Plaster)
		box(walls, "WallTop", u0 - TU * 0.2, u1 + TU * 0.2, v0 - TV * 0.2, v1 + TV * 0.2, FY + WH, 0.6, WALL2, Enum.Material.Wood)
	end
	wall(0.36, 0.976, 0.037, 0.037 + TV) -- 奥
	wall(0.976 - TU, 0.976, 0.037, 0.773) -- 右
	wall(0.36, 0.36 + TU, 0.037, 0.17) -- 左（工房の 入口の 上）
	wall(0.36, 0.36 + TU, 0.32, 0.773) -- 左（入口の 下〜お店）
	-- 工房と お店の あいだは しきらない（レジの うしろが ひらけて 広く 見える）
	-- お店の 正面：ガラス張りの ショーウィンドウ（外から 棚と 商品が 見える）
	local GLASS_Y0 = 2.6
	local FRAME = Color3.fromRGB(70, 44, 32)
	local function storefront(u0, u1)
		local v0, v1 = 0.773 - TV, 0.773
		box(walls, "Kick", u0, u1, v0, v1, FY, GLASS_Y0, FRAME, Enum.Material.WoodPlanks)
		box(walls, "Sill", u0 - 0.004, u1 + 0.004, v0 - TV * 0.3, v1 + TV * 0.6, FY + GLASS_Y0, 0.35, GOLD, Enum.Material.Wood)
		local g = box(walls, "ShopGlass", u0, u1, v0 + TV * 0.35, v1 - TV * 0.35, FY + GLASS_Y0, DH - GLASS_Y0, Color3.fromRGB(190, 230, 255), Enum.Material.Glass)
		g.Transparency = 0.7
		box(walls, "Transom", u0, u1, v0 - TV * 0.2, v1 + TV * 0.2, FY + DH, 0.5, FRAME, Enum.Material.Wood)
		-- 縦の 枠（窓わく）
		local n = math.max(2, math.floor((u1 - u0) * PW / 7))
		for i = 0, n do
			local u = u0 + (u1 - u0) * i / n
			box(walls, "Mullion", u - 0.004, u + 0.004, v0 - TV * 0.2, v1 + TV * 0.2, FY + GLASS_Y0, DH - GLASS_Y0, FRAME, Enum.Material.Wood)
		end
		-- 上は 看板壁
		box(walls, "Wall", u0, u1, v0, v1, FY + DH + 0.5, WH - DH - 0.5, WALL2, Enum.Material.Plaster)
		box(walls, "WallTop", u0 - TU * 0.2, u1 + TU * 0.2, v0 - TV * 0.2, v1 + TV * 0.2, FY + WH, 0.6, WALL2:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.Wood)
	end
	storefront(0.36, 0.58)
	storefront(0.68, 0.976)
	-- 入口の 両わきの 柱
	for _, u in { 0.58, 0.68 } do
		box(walls, "Pillar", u - 0.008, u + 0.008, 0.773 - TV * 1.3, 0.773 + TV * 0.4, FY, WH, FRAME, Enum.Material.Wood)
	end
	-- 入口の 上の はり
	box(walls, "Header", 0.58, 0.68, 0.773 - TV, 0.773, FY + DH, WH - DH, WALL2, Enum.Material.Plaster)
	box(walls, "Header", 0.36, 0.36 + TU, 0.17, 0.32, FY + DH, WH - DH, WALL, Enum.Material.Plaster)
	-- 窓（右の 壁）
	for _, v in { 0.15, 0.5, 0.66 } do
		local w = box(walls, "Window", 0.976 - TU * 1.1, 0.976 + TU * 0.1, v - 0.05, v + 0.05, FY + 4, 6, Color3.fromRGB(170, 220, 255), Enum.Material.Glass)
		w.Transparency = 0.35
	end
	-- 部屋の 名札
	local function plaque(text, u, v, rot)
		local p = part(m, "Plaque", Vector3.new(9, 2, 0.3), P(u, v, FY + DH + 1.6) * CFrame.Angles(0, rot or 0, 0), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
		label(sGui(p, Enum.NormalId.Front, 24), text, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)
		return p
	end
	plaque("🧵 工房", 0.36 - TU * 0.6, 0.245, -math.pi / 2) -- 外の 入口
	-- お店の 看板（入口の 上）
	local shopSign = part(m, "ShopSign", Vector3.new(30, 4.4, 0.6), P(0.63, 0.773 + TV * 0.8, FY + WH + 2.4), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
	part(m, "SignTrim", Vector3.new(31, 5.2, 0.4), P(0.63, 0.773 + TV * 0.4, FY + WH + 2.4), GOLD, Enum.Material.Metal)
	-- 看板の 上に 持ち主の アバターの 顔（丸い 金の わく）
	local badgeCF = P(0.63, 0.773 + TV * 0.6, FY + WH + 9.4)
	cyl(m, "AvatarRing", 4.3, 0.6, badgeCF * CFrame.Angles(math.pi / 2, 0, 0), GOLD, Enum.Material.Metal)
	cyl(m, "AvatarBack", 3.9, 0.7, badgeCF * CFrame.Angles(math.pi / 2, 0, 0), CREAM, Enum.Material.SmoothPlastic)
	part(m, "AvatarStem", Vector3.new(1.2, 1.4, 0.5), badgeCF * CFrame.new(0, -4.6, 0.2), GOLD, Enum.Material.Metal)
	local face = part(m, "AvatarFace", Vector3.new(7.6, 7.6, 0.2), badgeCF * CFrame.new(0, 0, -0.42), CREAM)
	face.Transparency = 1
	face.CanCollide = false
	local fg = sGui(face, Enum.NormalId.Front, 60)
	local im = Instance.new("ImageLabel")
	im.Name = "Avatar"
	im.BackgroundColor3 = CREAM
	im.Size = UDim2.fromScale(1, 1)
	im.Image = (ownerId and ownerId > 0) and ("rbxthumb://type=AvatarHeadShot&id=" .. ownerId .. "&w=420&h=420") or ""
	im.Parent = fg
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = im
	local nameL = label(sGui(shopSign, Enum.NormalId.Front, 22), (ownerName or "だれか") .. "の レザー工房", UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.03, 0.1), CREAM)
	nameL.Name = "Name"
	-- ひさし
	for i = 0, 7 do
		local u = 0.58 - 0.01 + i * 0.015
		local a = part(m, "Awning", Vector3.new(0.015 * PW, 0.3, 5), P(u, 0.773 + 2.6 / PD, FY + DH + 0.6) * CFrame.Angles(math.rad(20), 0, 0), AWN[i % 2 + 1], Enum.Material.Fabric)
		a.CanCollide = false
	end

	-- ===== ① 鞣し桶（左奥） =====
	local tub = cyl(m, "Tub", 4, 4.6, P(0.281, 0.105, FY + 2.3), Color3.fromRGB(150, 98, 56), Enum.Material.WoodPlanks)
	tub:SetAttribute("Station", "tan")
	for _, y in { 1.4, 3.8 } do
		cyl(m, "TubBand", 4.15, 0.5, P(0.281, 0.105, FY + y), Color3.fromRGB(90, 90, 100), Enum.Material.Metal)
	end
	local liquid = cyl(m, "TubLiquid", 3.6, 0.3, P(0.281, 0.105, FY + 4.5), Color3.fromRGB(150, 110, 60), Enum.Material.Glass)
	liquid.Transparency = 0.15
	local bub = Instance.new("ParticleEmitter")
	bub.Name = "Bubbles"
	bub.Texture = Img.tx_dot
	bub.Color = ColorSequence.new(Color3.fromRGB(230, 200, 150))
	bub.Size = NumberSequence.new(0.5, 0.1)
	bub.Lifetime = NumberRange.new(0.6, 1)
	bub.Speed = NumberRange.new(2, 4)
	bub.Rate = 18
	bub.Enabled = false
	bub.EmissionDirection = Enum.NormalId.Right
	bub.Parent = liquid
	part(m, "Paddle", Vector3.new(0.4, 6, 0.4), P(0.281 - 0.012, 0.105, FY + 5.5) * CFrame.Angles(0, 0, math.rad(20)), WOOD2, Enum.Material.Wood)
	local tanPP = prompt(tub, "ぬけがらを 入れる", "① 鞣し")
	tanPP.Name = "StationPrompt"

	-- ===== ② 染色（左奥） =====
	local vat = box(m, "DyeVat", 0.128, 0.208, 0.05, 0.16, FY, 3.2, Color3.fromRGB(120, 120, 130), Enum.Material.Metal)
	vat:SetAttribute("Station", "dye")
	local dyeLiquid = box(m, "DyeLiquid", 0.135, 0.201, 0.058, 0.152, FY + 3.2, 0.12, Color3.fromRGB(150, 96, 56), Enum.Material.Glass)
	dyeLiquid.Transparency = 0.1
	for i, c in Cfg.COLORS do
		local u = 0.125 + (i - 1) * 0.0145
		cyl(m, "Bucket" .. c.k, 0.6, 1, P(u, 0.18, FY + 0.5), Color3.fromRGB(210, 210, 220), Enum.Material.Metal)
		cyl(m, "Paint" .. c.k, 0.5, 0.1, P(u, 0.18, FY + 1.02), c.rgb, Enum.Material.SmoothPlastic)
	end
	local dyePP = prompt(vat, "色を えらんで 染める", "② 染色")
	dyePP.Name = "StationPrompt"

	-- ===== ③ 革干し場（左はしの 長い 物干し） =====
	local dry = Instance.new("Model")
	dry.Name = "DryRack"
	dry.Parent = m
	local du = 0.06
	local rackBase = box(dry, "RackBase", 0.034, 0.087, 0.176, 0.95, 0.6, 0.4, WOOD2, Enum.Material.Wood)
	rackBase:SetAttribute("Station", "dry")
	for i = 0, 6 do
		local v = 0.18 + i * (0.765 / 6)
		box(dry, "RackPost", du - 0.004, du + 0.004, v - 0.004, v + 0.004, FY, 8, WOOD, Enum.Material.Wood)
	end
	box(dry, "RackBar", du - 0.003, du + 0.003, 0.176, 0.95, FY + 7.6, 0.4, Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	local drySheets = Instance.new("Folder")
	drySheets.Name = "Sheets"
	drySheets.Parent = m
	local drySpots = {}
	for i = 1, 16 do
		local v = 0.2 + (i - 1) * (0.72 / 15)
		table.insert(drySpots, P(du, v, FY + 5.4))
	end
	local dryLabel = part(m, "DrySign", Vector3.new(0.3, 2, 8), P(du, 0.15, FY + 8.6), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
	label(sGui(dryLabel, Enum.NormalId.Left, 24), "③ 革干し場", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)
	label(sGui(dryLabel, Enum.NormalId.Right, 24), "③ 革干し場", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)

	-- ===== ④ 工房の 中：作業場×2・ミシン置き×3 =====
	local craftSlots = {}
	-- 動く 部品の しるし（画面が 作業中だけ 動かす）
	local function anim(p, kind, pivot, speed, amp)
		p:SetAttribute("Anim", kind)
		if pivot then
			p:SetAttribute("Pivot", pivot)
		end
		p:SetAttribute("Speed", speed or 1)
		p:SetAttribute("Amp", amp or 1)
		p.CanCollide = false
		return p
	end
	local IRON = Color3.fromRGB(45, 42, 48)
	local function bench(name, v)
		local bm = Instance.new("Model")
		bm.Name = name
		bm.Parent = m
		local top = box(bm, "Bench", 0.72, 0.95, v - 0.035, v + 0.035, FY + 3.4, 0.7, Color3.fromRGB(206, 160, 108), Enum.Material.WoodPlanks)
		top:SetAttribute("Station", "craft")
		box(bm, "TopEdge", 0.718, 0.952, v + 0.033, v + 0.037, FY + 3.3, 0.9, WOOD2, Enum.Material.Wood)
		for _, uu in { 0.73, 0.94 } do
			for _, dv in { -0.025, 0.025 } do
				box(bm, "Leg", uu - 0.005, uu + 0.005, v + dv - 0.005, v + dv + 0.005, FY, 3.4, WOOD2, Enum.Material.Wood)
			end
		end
		-- 下の 棚板と 革の 在庫
		box(bm, "LowShelf", 0.73, 0.94, v - 0.025, v + 0.025, FY + 0.8, 0.3, WOOD, Enum.Material.WoodPlanks)
		for i, col in { Color3.fromRGB(150, 90, 50), Color3.fromRGB(190, 60, 60), Color3.fromRGB(60, 90, 160), Color3.fromRGB(70, 130, 80) } do
			local cf = P(0.75 + i * 0.03, v, FY + 1.7) * CFrame.Angles(0, 0, math.pi / 2)
			cyl(bm, "LeatherRoll", 0.55, 4.2, cf * CFrame.Angles(math.pi / 2, 0, 0), col, Enum.Material.Leather)
		end
		-- 引き出し（手前）
		for i = 0, 2 do
			local u0 = 0.745 + i * 0.065
			box(bm, "Drawer", u0, u0 + 0.055, v + 0.035, v + 0.038, FY + 2.3, 0.95, Color3.fromRGB(180, 130, 82), Enum.Material.WoodPlanks)
			ball(bm, "Knob", 0.35, P(u0 + 0.0275, v + 0.04, FY + 2.78), GOLD, Enum.Material.Metal)
		end
		-- うしろの 道具かけ（穴あき板）と 道具
		local pb = math.max(v - 0.037, 0.053) -- 奥の 壁に めりこまない 位置
		box(bm, "Pegboard", 0.73, 0.94, pb, pb + 0.004, FY + 4.1, 5, Color3.fromRGB(226, 196, 150), Enum.Material.Wood)
		for i = 0, 9 do
			for j = 0, 3 do
				local u = 0.74 + i * 0.021
				part(bm, "Peg", Vector3.new(0.18, 0.18, 0.1), P(u, pb + 0.0045, FY + 4.7 + j * 1.15), WOOD2).CanCollide = false
			end
		end
		local hang = P(0.76, pb + 0.006, FY + 7.2)
		part(bm, "Ruler", Vector3.new(0.4, 3.4, 0.1), hang, Color3.fromRGB(230, 200, 80), Enum.Material.Metal)
		cyl(bm, "MalletHead", 0.45, 1.4, P(0.8, pb + 0.008, FY + 7.8) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 100, 60), Enum.Material.Wood)
		part(bm, "MalletStick", Vector3.new(0.2, 2.2, 0.2), P(0.8, pb + 0.008, FY + 6.6), WOOD2, Enum.Material.Wood)
		for _, sx in { -1, 1 } do
			part(bm, "Scissor", Vector3.new(0.18, 2, 0.08), P(0.845, pb + 0.007, FY + 6.9) * CFrame.Angles(0, 0, sx * 0.25), Color3.fromRGB(200, 205, 215), Enum.Material.Metal)
			cyl(bm, "ScissorRing", 0.3, 0.1, P(0.845 + sx * 0.006, pb + 0.007, FY + 5.8) * CFrame.Angles(math.pi / 2, 0, 0), Color3.fromRGB(240, 140, 60), Enum.Material.SmoothPlastic)
		end
		for i, col in { Color3.fromRGB(230, 80, 90), Color3.fromRGB(80, 150, 230), Color3.fromRGB(255, 210, 80) } do
			cyl(bm, "WallSpool", 0.35, 0.7, P(0.88 + i * 0.016, pb + 0.008, FY + 5.6), col, Enum.Material.Fabric)
		end
		-- 台の 上
		box(bm, "CutMat", 0.74, 0.82, v - 0.025, v + 0.025, FY + 4.1, 0.08, Color3.fromRGB(60, 120, 90), Enum.Material.SmoothPlastic)
		for i = 0, 4 do
			box(bm, "MatLine", 0.74 + i * 0.02, 0.741 + i * 0.02, v - 0.025, v + 0.025, FY + 4.18, 0.02, Color3.fromRGB(150, 210, 170), Enum.Material.SmoothPlastic)
		end
		-- 台の 上の ミシン（本体は 強化に 合わせて applyLevels が 作る）
		ball(bm, "Cushion", 1.1, P(0.835, v + 0.02, FY + 4.55), Color3.fromRGB(230, 80, 90), Enum.Material.Fabric)
		cyl(bm, "Jar", 0.55, 1.4, P(0.925, v + 0.012, FY + 4.8), Color3.fromRGB(200, 230, 240), Enum.Material.Glass).Transparency = 0.3
		for i = 1, 3 do
			part(bm, "Brush", Vector3.new(0.15, 1.8, 0.15), P(0.925 + (i - 2) * 0.002, v + 0.012, FY + 5.6) * CFrame.Angles(0, 0, (i - 2) * 0.25), WOOD2).CanCollide = false
		end
		-- ランプ
		cyl(bm, "LampBase", 0.6, 0.25, P(0.935, v - 0.022, FY + 4.2), IRON, Enum.Material.Metal)
		part(bm, "LampArm", Vector3.new(0.18, 3, 0.18), P(0.93, v - 0.02, FY + 5.7) * CFrame.Angles(0, 0, 0.35), IRON, Enum.Material.Metal)
		part(bm, "LampShade", Vector3.new(1.4, 0.7, 1.1), P(0.912, v - 0.012, FY + 7.1) * CFrame.Angles(0, 0, -0.4), Color3.fromRGB(60, 140, 100), Enum.Material.Metal)
		local bulb = ball(bm, "Bulb", 0.6, P(0.91, v - 0.012, FY + 6.7), Color3.fromRGB(255, 240, 190), Enum.Material.Neon)
		local pl = Instance.new("PointLight")
		pl.Range = 10
		pl.Brightness = 1.2
		pl.Color = Color3.fromRGB(255, 225, 170)
		pl.Parent = bulb
		-- 目打ち（作業中に とんとん 動く）
		local awl = part(bm, "Awl", Vector3.new(0.25, 1.6, 0.25), P(0.81, v + 0.01, FY + 5), Color3.fromRGB(150, 100, 60), Enum.Material.Wood)
		anim(awl, "bob", nil, 8, 0.5)
		local tip = part(bm, "AwlTip", Vector3.new(0.08, 0.7, 0.08), P(0.81, v + 0.01, FY + 3.95 + 0.2), Color3.fromRGB(210, 210, 220), Enum.Material.Metal)
		anim(tip, "bob", nil, 8, 0.5)
		local pp = prompt(top, "製品を 作る", "④ 作業場")
		pp.Name = "StationPrompt"
		return { model = bm, part = top, prompt = pp, spot = P(0.78, v, FY + 4.5), mc = P(0.875, v - 0.004, FY + 4.1), mtier = 0 }
	end

	local function machine(i, u)
		local mm = Instance.new("Model")
		mm.Name = "Mach" .. i
		mm.Parent = m
		-- ミシン台：木の 天板＋鉄の 脚＋足ふみ板
		local tbl = box(mm, "MTable", u - 0.04, u + 0.04, 0.045, 0.1, FY + 3, 0.4, Color3.fromRGB(176, 122, 74), Enum.Material.WoodPlanks)
		tbl:SetAttribute("Station", "craft")
		for _, du in { -0.034, 0.034 } do
			box(mm, "IronLeg", u + du - 0.003, u + du + 0.003, 0.05, 0.095, FY, 3, IRON, Enum.Material.Metal)
			box(mm, "IronFoot", u + du - 0.005, u + du + 0.005, 0.048, 0.097, FY, 0.4, IRON, Enum.Material.Metal)
			local x = P(u + du, 0.0725, FY + 1.5)
			part(mm, "IronX", Vector3.new(0.3, 3.4, 0.3), x * CFrame.Angles(0.75, 0, 0), IRON, Enum.Material.Metal).CanCollide = false
			part(mm, "IronX", Vector3.new(0.3, 3.4, 0.3), x * CFrame.Angles(-0.75, 0, 0), IRON, Enum.Material.Metal).CanCollide = false
		end
		box(mm, "Treadle", u - 0.02, u + 0.02, 0.06, 0.09, FY + 0.5, 0.25, IRON, Enum.Material.DiamondPlate)
		box(mm, "Apron", u - 0.038, u + 0.038, 0.097, 0.1, FY + 2.4, 0.6, Color3.fromRGB(150, 100, 60), Enum.Material.WoodPlanks)
		ball(mm, "Knob", 0.3, P(u, 0.101, FY + 2.7), GOLD, Enum.Material.Metal)
		local c = P(u, 0.072, FY + 3.4)
		-- まだ 使えない 台の しるし：かぎの 看板（ミシンを 買うと 消える）
		local plate = part(mm, "LockSign", Vector3.new(0.2, 0.2, 0.2), c * CFrame.new(0, 3.2, 0), Color3.new(1, 1, 1))
		plate.Transparency = 1
		plate.CanCollide = false
		local lbb = Instance.new("BillboardGui")
		lbb.Name = "LockBB"
		lbb.Size = UDim2.fromScale(7, 2.6)
		lbb.MaxDistance = 45
		lbb.LightInfluence = 0
		lbb.Parent = plate
		local lbg = Instance.new("Frame")
		lbg.Size = UDim2.fromScale(1, 1)
		lbg.BackgroundColor3 = Color3.fromRGB(70, 44, 32)
		lbg.BackgroundTransparency = 0.1
		lbg.Parent = lbb
		local lc = Instance.new("UICorner")
		lc.CornerRadius = UDim.new(0.2, 0)
		lc.Parent = lbg
		local ls = Instance.new("UIStroke")
		ls.Thickness = 2
		ls.Color = GOLD
		ls.Parent = lbg
		label(lbg, "🔒 ミシン台" .. i, UDim2.fromScale(0.9, 0.5), UDim2.fromScale(0.05, 0.04), GOLD)
		label(lbg, "道具屋で ミシンを Lv" .. i .. " に すると 使える", UDim2.fromScale(0.92, 0.38), UDim2.fromScale(0.04, 0.56), CREAM)
		local pp = prompt(tbl, "製品を 作る", "④ ミシン" .. i)
		pp.Name = "StationPrompt"
		return { model = mm, part = tbl, body = nil, c = c, tier = 0, plate = plate, prompt = pp, spot = c * CFrame.new(0.4, 0.9, -0.9) }
	end
	craftSlots[1] = bench("Bench1", 0.081)
	craftSlots[1].kind = "bench1"
	craftSlots[2] = bench("Bench2", 0.25)
	craftSlots[2].kind = "bench2"
	for i, u in { 0.405, 0.505, 0.61 } do
		craftSlots[2 + i] = machine(i, u)
		craftSlots[2 + i].kind = "mach" .. i
	end

	-- ===== ⑤ お店：お金・レジ =====
	local cash = box(m, "CashPad", 0.385, 0.46, 0.355, 0.405, FY, 0.4, GOLD, Enum.Material.Neon)
	cash.Transparency = 0.2
	local cashBase = box(m, "CashBase", 0.38, 0.465, 0.35, 0.41, 0.6, 0.35, Color3.fromRGB(120, 90, 30), Enum.Material.Metal)
	cashBase.CanCollide = true
	local pile = Instance.new("Model")
	pile.Name = "CoinPile"
	pile.Parent = m
	for i = 1, 6 do
		local c = cyl(pile, "Coin", 1.1, 0.35, P(0.405 + (i % 3) * 0.012, 0.37 + (i // 3) * 0.02, FY + 0.6 + (i % 2) * 0.4), GOLD, Enum.Material.Metal)
		c.CanCollide = false
	end
	local cashBB = Instance.new("BillboardGui")
	cashBB.Name = "CashBB"
	cashBB.Size = UDim2.fromScale(9, 3)
	cashBB.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	cashBB.MaxDistance = 60
	cashBB.LightInfluence = 0
	cashBB.Parent = cash
	local cashL = label(cashBB, "💰 0", UDim2.fromScale(1, 1), UDim2.new(), GOLD)
	cashL.Name = "Amount"
	local counter = box(m, "Register", 0.47, 0.574, 0.352, 0.405, FY, 3.6, Color3.fromRGB(170, 110, 70), Enum.Material.WoodPlanks)
	box(m, "CounterTop", 0.466, 0.578, 0.349, 0.409, FY + 3.6, 0.3, CREAM, Enum.Material.Marble)
	local reg = part(m, "Till", Vector3.new(2.6, 1.6, 2), P(0.522, 0.378, FY + 4.7), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	part(m, "TillScreen", Vector3.new(2, 0.9, 0.2), P(0.522, 0.392, FY + 5.9) * CFrame.Angles(math.rad(-15), 0, 0), Color3.fromRGB(120, 230, 160), Enum.Material.Neon)
	local regSign = part(m, "RegSign", Vector3.new(5, 1.4, 0.2), P(0.522, 0.409, FY + 2.4), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
	label(sGui(regSign, Enum.NormalId.Front, 30), "レジ", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)
	local cashPP = prompt(cash, "お金を 回収", "お金")
	cashPP.Name = "CashPrompt"
	cashPP.HoldDuration = 0

	-- ===== ⑥ 陳列棚（右に 3台・左の 壁に 1台、1台に 3つ） =====
	local stands = {}
	local shelfModels = {}
	local function shelf(name, u0, u1, v0, v1, faceRot, stopOff)
		local sm = Instance.new("Model")
		sm.Name = name
		sm.Parent = m
		local body = box(sm, "ShelfBody", u0, u1, v0, v1, FY, 3.2, WOOD, Enum.Material.WoodPlanks)
		box(sm, "ShelfTop", u0 - 0.003, u1 + 0.003, v0 - 0.004, v1 + 0.004, FY + 3.2, 0.3, CREAM, Enum.Material.Marble)
		local pp = prompt(body, "商品を 並べる", "陳列棚")
		pp.Name = "ShelfPrompt"
		pp.MaxActivationDistance = 14
		table.insert(shelfModels, { model = sm, prompt = pp, body = body })
		local long = math.abs(X(u1) - X(u0)) > math.abs(Z(v1) - Z(v0))
		for j = 1, 3 do
			local t = (j - 0.5) / 3
			local u = long and (u0 + (u1 - u0) * t) or (u0 + u1) / 2
			local v = long and (v0 + v1) / 2 or (v0 + (v1 - v0) * t)
			local spot = P(u, v, FY + 3.4) * CFrame.Angles(0, faceRot, 0)
			local stopP = (spot * CFrame.new(0, 0, -stopOff)).Position
			local tag = part(sm, "Tag", Vector3.new(2.6, 0.8, 0.15), spot * CFrame.new(0, -1.2, -((long and math.abs(Z(v1) - Z(v0)) or math.abs(X(u1) - X(u0))) / 2 + 0.1)), CREAM)
			local tl = label(sGui(tag, Enum.NormalId.Front, 40), "", UDim2.fromScale(0.96, 0.9), UDim2.fromScale(0.02, 0.05), Color3.fromRGB(60, 40, 30))
			tl.Name = "Price"
			tl:FindFirstChildOfClass("UIStroke"):Destroy()
			local lock = part(sm, "Lock", Vector3.new(2.2, 1.6, 2.2), spot * CFrame.new(0, 0.9, 0), Color3.fromRGB(90, 80, 80), Enum.Material.SmoothPlastic)
			lock.CanCollide = false
			label(sGui(lock, Enum.NormalId.Front, 30), "🔒", UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.05, 0.05), CREAM)
			table.insert(stands, { spot = spot, stop = CFrame.new(stopP.X, 0, stopP.Z), tag = tl, lock = lock, shelf = #shelfModels, aisleV = v })
		end
	end
	shelf("Shelf1", 0.692, 0.966, 0.377, 0.45, 0, 5.5)
	shelf("Shelf2", 0.692, 0.966, 0.536, 0.61, 0, 5.5)
	shelf("Shelf3", 0.692, 0.966, 0.697, 0.765, math.pi, 5.5)
	shelf("Shelf4", 0.37, 0.428, 0.45, 0.765, math.pi / 2, 5.5)

	-- ===== テラス：道具屋・いいね・飾り =====
	local kiosk = box(m, "Kiosk", 0.38, 0.44, 0.83, 0.88, FY, 3.6, Color3.fromRGB(90, 160, 220), Enum.Material.WoodPlanks)
	box(m, "KioskTop", 0.376, 0.444, 0.826, 0.884, FY + 3.6, 0.3, CREAM, Enum.Material.Wood)
	for i = 0, 2 do
		local a = box(m, "KioskRoof", 0.378 + i * 0.022, 0.4 + i * 0.022, 0.82, 0.89, FY + 7.4, 0.25, AWN[i % 2 + 1], Enum.Material.Fabric)
		a.CanCollide = false
	end
	for _, uu in { 0.382, 0.438 } do
		box(m, "KioskPost", uu - 0.003, uu + 0.003, 0.879, 0.885, FY + 3.6, 3.8, CREAM, Enum.Material.Wood)
	end
	local ks = part(m, "KioskSign", Vector3.new(5.4, 1.4, 0.3), P(0.41, 0.888, FY + 6.4), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
	label(sGui(ks, Enum.NormalId.Front, 30), "🔧 道具屋", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), GOLD)
	local shopPP = prompt(kiosk, "道具を 見る", "道具屋")
	shopPP.Name = "ShopPrompt"
	local likePost = box(m, "LikePost", 0.92, 0.95, 0.88, 0.915, FY, 3, Color3.fromRGB(255, 120, 160), Enum.Material.SmoothPlastic)
	ball(m, "LikeHeart", 2.4, P(0.935, 0.897, FY + 4.4), Color3.fromRGB(255, 80, 130), Enum.Material.Neon)
	local likeSign = part(m, "LikeSign", Vector3.new(5, 1.6, 0.3), P(0.935, 0.92, FY + 1.6), Color3.fromRGB(70, 44, 32), Enum.Material.Wood)
	local likeL = label(sGui(likeSign, Enum.NormalId.Front, 30), "♥ 0", UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1), Color3.fromRGB(255, 160, 190))
	likeL.Name = "Likes"
	local likePrompt = prompt(likePost, "いいね！", "このお店")
	likePrompt.Name = "LikePrompt"
	-- 飾り（植木鉢・ベンチ・ランプ）
	for _, u in { 0.5, 0.56, 0.8, 0.86 } do
		cyl(m, "Pot", 1, 1.4, P(u, 0.95, FY + 0.7), Color3.fromRGB(200, 110, 70), Enum.Material.Concrete)
		ball(m, "Bush", 2.4, P(u, 0.95, FY + 2.2), Color3.fromRGB(80, 160, 80), Enum.Material.Grass)
	end
	-- ベンチ：道路を ながめて すわる向き（背もたれは 建物がわ）
	box(m, "Bench", 0.7, 0.76, 0.86, 0.885, FY + 1.4, 0.4, WOOD, Enum.Material.WoodPlanks)
	box(m, "BenchBack", 0.7, 0.76, 0.855, 0.861, FY + 1.8, 1.8, WOOD, Enum.Material.WoodPlanks)
	for _, u in { 0.705, 0.755 } do
		for _, v in { 0.863, 0.882 } do
			box(m, "BenchLeg", u - 0.003, u + 0.003, v - 0.003, v + 0.003, FY, 1.4, Color3.fromRGB(70, 50, 40), Enum.Material.Metal)
		end
	end
	for _, u in { 0.37, 0.966 } do
		box(m, "LampPost", u - 0.003, u + 0.003, 0.965, 0.972, FY, 7, Color3.fromRGB(50, 50, 60), Enum.Material.Metal)
		local lamp = ball(m, "Lamp", 1.4, P(u, 0.968, FY + 7.4), Color3.fromRGB(255, 230, 160), Enum.Material.Neon)
		local pl = Instance.new("PointLight")
		pl.Range = 16
		pl.Brightness = 1.2
		pl.Color = Color3.fromRGB(255, 220, 160)
		pl.Parent = lamp
	end

	-- ===== ベルト（買うと 出る） =====
	local belts = {}
	local function belt(name, ua, va, ub, vb)
		local bm = Instance.new("Model")
		bm.Name = name
		local a = Vector3.new(X(ua), 0, Z(va))
		local b = Vector3.new(X(ub), 0, Z(vb))
		local d = b - a
		local len = d.Magnitude
		local mid = (a + b) / 2
		local bcf = cf * CFrame.new(mid.X, FY + 0.25, mid.Z) * CFrame.lookAt(Vector3.zero, d)
		local bp = part(bm, "Belt", Vector3.new(2.4, 0.4, len), bcf, Color3.fromRGB(50, 50, 58), Enum.Material.Rubber)
		bp.CanCollide = false
		for _, sx in { -1, 1 } do
			local r = part(bm, "Rail", Vector3.new(0.3, 0.6, len), bcf * CFrame.new(sx * 1.35, 0.1, 0), Color3.fromRGB(255, 200, 60), Enum.Material.Metal)
			r.CanCollide = false
		end
		local n = math.floor(len / 2.4)
		for i = 0, n - 1 do
			local z = -len / 2 + 1.2 + i * 2.4
			local c = wedge(bm, "Chev", Vector3.new(1.4, 0.06, 0.8), bcf * CFrame.new(0, 0.23, -z) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(255, 220, 90), Enum.Material.Neon)
			c.CanCollide = false
		end
		bm.Parent = m
		belts[name] = { model = bm }
		return bm
	end
	belt("belt0", 0.15, 0.2, 0.087, 0.2) -- 染色 → 干し場（いつも ある）
	belt("belt1", 0.281, 0.2, 0.19, 0.2) -- 鞣し → 染色
	belt("belt2", 0.087, 0.3, 0.7, 0.3) -- 干し場 → 作業場
	belt("belt3", 0.665, 0.29, 0.665, 0.42) -- 作業場 → お店

	-- ===== 見習いくん（買うと 出る） =====
	local appr = W.makePerson(Color3.fromRGB(90, 170, 230), Color3.fromRGB(255, 220, 180), true)
	appr.Name = "Apprentice"
	appr:PivotTo(P(0.33, 0.16, FY + 3.3) * CFrame.Angles(0, math.rad(-120), 0))
	local abb = Instance.new("BillboardGui")
	abb.Size = UDim2.fromScale(6, 1.6)
	abb.StudsOffset = Vector3.new(0, 4.4, 0)
	abb.MaxDistance = 60
	abb.Parent = appr.PrimaryPart
	label(abb, "見習いくん", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	appr.Parent = m

	-- ===== 店番さん（買うと レジの うしろに 立つ） =====
	local clerk = W.makePerson(Color3.fromRGB(240, 120, 150), Color3.fromRGB(240, 196, 150), true)
	clerk.Name = "Clerk"
	clerk:PivotTo(P(0.522, 0.325, FY + 3.3))
	local cbb = Instance.new("BillboardGui")
	cbb.Size = UDim2.fromScale(6, 1.6)
	cbb.StudsOffset = Vector3.new(0, 4.4, 0)
	cbb.MaxDistance = 60
	cbb.Parent = clerk.PrimaryPart
	label(cbb, "店番さん", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	clerk.Parent = m

	-- ===== 品出しさん（買うと 棚の そばに 立つ） =====
	local stocker = W.makePerson(Color3.fromRGB(90, 190, 140), Color3.fromRGB(240, 200, 165), true)
	stocker.Name = "Stocker"
	local kPos, kLook = P(0.83, 0.49, FY + 3.3), P(0.83, 0.42, FY + 3.3)
	stocker:PivotTo(CFrame.lookAt(kPos.Position, Vector3.new(kLook.Position.X, kPos.Position.Y, kLook.Position.Z)))
	local kbb = Instance.new("BillboardGui")
	kbb.Size = UDim2.fromScale(6, 1.6)
	kbb.StudsOffset = Vector3.new(0, 4.4, 0)
	kbb.MaxDistance = 60
	kbb.Parent = stocker.PrimaryPart
	label(kbb, "品出しさん", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	stocker.Parent = m

	-- ===== 染め職人（買うと 染色槽の 横に 立つ） =====
	local dyer = W.makePerson(Color3.fromRGB(120, 90, 200), Color3.fromRGB(250, 210, 175), true)
	dyer.Name = "Dyer"
	local dPos = P(0.236, 0.165, FY + 3.3)
	local dLook = P(0.168, 0.105, FY + 3.3)
	dyer:PivotTo(CFrame.lookAt(dPos.Position, Vector3.new(dLook.Position.X, dPos.Position.Y, dLook.Position.Z)))
	local dbb = Instance.new("BillboardGui")
	dbb.Size = UDim2.fromScale(6, 1.6)
	dbb.StudsOffset = Vector3.new(0, 4.4, 0)
	dbb.MaxDistance = 60
	dbb.Parent = dyer.PrimaryPart
	label(dbb, "染め職人", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	dyer.Parent = m

	-- ===== 革職人（買うと ミシンの 前に 立つ） =====
	local smith = W.makePerson(Color3.fromRGB(150, 95, 55), Color3.fromRGB(235, 190, 150), true)
	smith.Name = "Smith"
	local sPos = P(0.455, 0.15, FY + 3.3)
	local look = P(0.455, 0.072, FY + 3.3)
	smith:PivotTo(CFrame.lookAt(sPos.Position, Vector3.new(look.Position.X, sPos.Position.Y, look.Position.Z)))
	local sbb = Instance.new("BillboardGui")
	sbb.Size = UDim2.fromScale(6, 1.6)
	sbb.StudsOffset = Vector3.new(0, 4.4, 0)
	sbb.MaxDistance = 60
	sbb.Parent = smith.PrimaryPart
	label(sbb, "革職人", UDim2.fromScale(1, 1), UDim2.new(), CREAM)
	smith.Parent = m

	m.Parent = parent

	-- お客さんの 通り道（入口の 外 → 入口の 中）
	local doorOut = P(0.63, 0.82).Position
	local doorIn = P(0.63, 0.72).Position
	local front = P(0.63, 1.06).Position

	return {
		model = m,
		cf = cf,
		angle = ang,
		slot = slot,
		stands = stands,
		shelves = shelfModels,
		st = {
			tan = { part = tub, prompt = tanPP, fx = bub, liquid = liquid },
			dye = { part = vat, prompt = dyePP, liquid = dyeLiquid },
			dry = { part = rackBase, sheets = drySheets, spots = drySpots },
			craft = { slots = craftSlots },
		},
		cash = { pad = cash, label = cashL, prompt = cashPP, pile = pile },
		register = P(0.522, 0.45).Position,
		aisleU = 0.63,
		P = P,
		shopPrompt = shopPP,
		likePrompt = likePrompt,
		nameLabel = nameL,
		likeLabel = likeL,
		belts = belts,
		appr = appr,
		clerk = clerk,
		smith = smith,
		dyer = dyer,
		stocker = stocker,
		spawnCF = P(0.6, 0.88, 4),
		door = { out = doorOut, inn = doorIn, front = front },
		hidden = {},
	}
end

-- 見えなく する／戻す（モデルごと）
local function setShown(model, on, store)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if store[d] == nil then
				store[d] = { t = d.Transparency, c = d.CanCollide }
			end
			d.Transparency = on and store[d].t or 1
			d.CanCollide = on and store[d].c or false
		elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
			d.Enabled = on
		elseif d:IsA("ProximityPrompt") then
			d.Enabled = on
		end
	end
end

-- 作れる 台か（作業場①はいつも、②は 買ったら、ミシンは 台数ぶん）
function W.slotOwned(kind, up)
	if kind == "bench1" then
		return true
	elseif kind == "bench2" then
		return (up.bench2 or 0) > 0
	end
	local i = tonumber(string.sub(kind, 5))
	return (up.machine or 0) >= i
end

-- 強化に 合わせて 工房の 見た目を 変える
-- ミシンの 見た目（レベルで 4段階）
local MACH_TIER = {
	{ main = Color3.fromRGB(40, 110, 92), trim = Color3.fromRGB(230, 190, 90), mat = Enum.Material.SmoothPlastic, name = "クラシック" },
	{ main = Color3.fromRGB(110, 185, 235), trim = Color3.fromRGB(250, 250, 255), mat = Enum.Material.SmoothPlastic, name = "モダン" },
	{ main = Color3.fromRGB(190, 196, 208), trim = Color3.fromRGB(255, 140, 60), mat = Enum.Material.Metal, name = "プロ" },
	{ main = Color3.fromRGB(255, 205, 80), trim = Color3.fromRGB(255, 110, 160), mat = Enum.Material.Foil, name = "ゴールド" },
}
function W.machTier(lv)
	return lv >= 7 and 4 or lv >= 5 and 3 or lv >= 3 and 2 or 1
end
local function machineBody(parent, c, tier)
	local T = MACH_TIER[tier]
	local body = Instance.new("Model")
	body.Name = "Body"
	body:SetAttribute("Tier", tier)
	local function mp(name, size, off, col, mat, shape)
		local p = part(body, name, size, c * off, col, mat or T.mat, shape)
		p.CanCollide = false
		return p
	end
	local function anim(p, kind, pivot, speed, amp)
		p:SetAttribute("Anim", kind)
		if pivot then
			p:SetAttribute("Pivot", pivot)
		end
		p:SetAttribute("Speed", speed)
		p:SetAttribute("Amp", amp or 1)
		return p
	end
	local spd = 0.8 + tier * 0.35
	-- 台座と 本体（アームの 形）
	mp("MBed", Vector3.new(5.2, 0.5, 2.6), CFrame.new(0, 0.25, 0), T.main)
	mp("MBedTrim", Vector3.new(5.24, 0.12, 2.64), CFrame.new(0, 0.5, 0), T.trim, Enum.Material.Metal)
	mp("MNeedlePlate", Vector3.new(1, 0.06, 0.9), CFrame.new(1.7, 0.53, -0.2), Color3.fromRGB(220, 220, 230), Enum.Material.Metal)
	mp("MPillar", Vector3.new(1.2, 2.7, 1.5), CFrame.new(-1.85, 1.85, 0.3), T.main)
	mp("MArm", Vector3.new(4.2, 1.05, 1.4), CFrame.new(-0.2, 3.35, 0.3), T.main)
	mp("MArmRound", Vector3.new(1.4, 1.05, 1.05), CFrame.new(-2.3, 3.35, 0.3) * CFrame.Angles(0, math.pi / 2, 0), T.main, nil, Enum.PartType.Cylinder)
	mp("MHead", Vector3.new(1.1, 1.9, 1.35), CFrame.new(1.75, 2.7, 0.3), T.main)
	mp("MTrim", Vector3.new(4.22, 0.14, 1.42), CFrame.new(-0.2, 3.05, 0.3), T.trim, Enum.Material.Metal)
	mp("MTrim2", Vector3.new(4.22, 0.14, 1.42), CFrame.new(-0.2, 3.65, 0.3), T.trim, Enum.Material.Metal)
	mp("MFace", Vector3.new(0.9, 1.2, 0.06), CFrame.new(1.75, 2.75, -0.39), T.trim, Enum.Material.Metal)
	mp("MBadge", Vector3.new(1.4, 0.5, 0.06), CFrame.new(-0.2, 3.35, -0.42), T.trim, Enum.Material.Metal)
	-- 糸の 道
	mp("MTension", Vector3.new(0.35, 0.35, 0.35), CFrame.new(1.3, 3.1, -0.45), Color3.fromRGB(220, 220, 230), Enum.Material.Metal, Enum.PartType.Ball)
	mp("MThread", Vector3.new(0.05, 1.6, 0.05), CFrame.new(1.05, 3.6, -0.2) * CFrame.Angles(0, 0, 0.9), Color3.fromRGB(170, 120, 230), Enum.Material.Neon)
	-- 針・押さえ（上下に 動く）
	anim(mp("Needle", Vector3.new(0.16, 1.2, 0.16), CFrame.new(1.75, 1.35, -0.2), Color3.fromRGB(225, 225, 235), Enum.Material.Metal), "bob", nil, 14 * spd, 0.35)
	anim(mp("NeedleTip", Vector3.new(0.06, 0.4, 0.06), CFrame.new(1.75, 0.6, -0.2), Color3.fromRGB(250, 250, 255), Enum.Material.Metal), "bob", nil, 14 * spd, 0.35)
	mp("Foot", Vector3.new(0.55, 0.1, 0.5), CFrame.new(1.95, 0.6, -0.2), Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	-- 布（左右に 送られる）
	anim(mp("Fabric", Vector3.new(2.2, 0.06, 1.3), CFrame.new(1.1, 0.56, -0.3) * CFrame.Angles(0, 0.08, 0), Color3.fromRGB(170, 105, 60), Enum.Material.Leather), "slide", nil, 2 * spd, 0.25)
	-- はずみ車（回る）
	local wc = c * CFrame.new(-2.62, 3.0, 0.3)
	anim(mp("Wheel", Vector3.new(0.35, 1.7, 1.7), CFrame.new(-2.62, 3.0, 0.3), Color3.fromRGB(60, 60, 70), Enum.Material.Metal, Enum.PartType.Cylinder), "spin", wc, 10 * spd)
	anim(mp("WheelRim", Vector3.new(0.4, 1.8, 0.3), CFrame.new(-2.66, 3.0, 0.3), T.trim, Enum.Material.Metal), "spin", wc, 10 * spd)
	anim(mp("WheelKnob", Vector3.new(0.4, 0.25, 0.25), CFrame.new(-2.85, 3.6, 0.3), T.trim, Enum.Material.Metal), "spin", wc, 10 * spd)
	-- 糸巻き（回る）
	local sc = c * CFrame.new(0.6, 4.25, 0.3) * CFrame.Angles(0, 0, math.pi / 2)
	mp("SpoolPin", Vector3.new(0.12, 0.8, 0.12), CFrame.new(0.6, 4.1, 0.3), Color3.fromRGB(200, 200, 210), Enum.Material.Metal)
	anim(mp("Spool", Vector3.new(0.7, 0.75, 0.75), CFrame.new(0.6, 4.25, 0.3) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(170, 120, 230), Enum.Material.Fabric, Enum.PartType.Cylinder), "spin", sc, 6 * spd)
	anim(mp("SpoolCap", Vector3.new(0.1, 0.9, 0.9), CFrame.new(0.6, 4.62, 0.3) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(230, 200, 140), Enum.Material.Wood, Enum.PartType.Cylinder), "spin", sc, 6 * spd)
	-- 上の 段から 付く 飾り
	if tier >= 2 then
		local lamp = mp("MLamp", Vector3.new(0.5, 0.3, 0.5), CFrame.new(1.75, 1.72, -0.2), Color3.fromRGB(255, 245, 200), Enum.Material.Neon)
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Bottom
		l.Range = 6
		l.Brightness = 2
		l.Parent = lamp
	end
	if tier >= 3 then
		mp("MMotor", Vector3.new(0.9, 0.9, 1.2), CFrame.new(-1.85, 0.9, 0.9), Color3.fromRGB(70, 70, 80), Enum.Material.Metal)
		mp("MBelt", Vector3.new(0.12, 2.3, 0.12), CFrame.new(-2.5, 2, 0.9) * CFrame.Angles(0.4, 0, 0), Color3.fromRGB(40, 40, 40))
		mp("MPanel", Vector3.new(0.8, 0.5, 0.06), CFrame.new(-1.85, 2.2, -0.46), Color3.fromRGB(40, 50, 60), Enum.Material.Glass)
		mp("MLed", Vector3.new(0.15, 0.15, 0.08), CFrame.new(-1.6, 2.2, -0.5), Color3.fromRGB(90, 255, 120), Enum.Material.Neon)
	end
	if tier >= 4 then
		mp("MGem", Vector3.new(0.6, 0.6, 0.6), CFrame.new(-0.2, 3.35, -0.5) * CFrame.Angles(0.6, 0.6, 0), Color3.fromRGB(255, 80, 150), Enum.Material.Neon)
		for k = -1, 1, 2 do
			mp("MCrown", Vector3.new(0.3, 0.6, 0.3), CFrame.new(0.6 + k * 0.4, 4.9, 0.3), GOLD, Enum.Material.Foil)
		end
		sparkles(body:FindFirstChild("MArm"), Color3.fromRGB(255, 230, 140), 6)
	end
	body.Parent = parent
	return body
end

function W.applyLevels(plot, up)
	for k, b in plot.belts do
		setShown(b.model, k == "belt0" or (up[k] or 0) > 0, plot.hidden)
	end
	setShown(plot.appr, (up.appr or 0) > 0, plot.hidden)
	setShown(plot.clerk, (up.clerk or 0) > 0, plot.hidden)
	setShown(plot.smith, (up.smith or 0) > 0, plot.hidden)
	setShown(plot.dyer, (up.dyer or 0) > 0, plot.hidden)
	setShown(plot.stocker, (up.stocker or 0) > 0, plot.hidden)
	for _, s in plot.st.craft.slots do
		local own = W.slotOwned(s.kind, up)
		s.part:SetAttribute("Off", not own)
		if s.c then
			local tier = W.machTier(up.machine or 0)
			if own and s.tier ~= tier then
				if s.body then
					s.body:Destroy()
				end
				s.body = machineBody(s.model, s.c, tier)
				s.tier = tier
			end
			if s.body then
				setShown(s.body, own, plot.hidden)
			end
			-- 買う前は うすい ミシン（見本）と かぎの 看板
			if not own and not s.ghost then
				s.ghost = machineBody(s.model, s.c, 1)
				s.ghost.Name = "Ghost"
				for _, d in s.ghost:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 0.82
						d:SetAttribute("Anim", nil)
					end
				end
			end
			if s.ghost then
				setShown(s.ghost, not own, plot.hidden)
			end
			setShown(s.plate, not own, plot.hidden)
			s.prompt.Enabled = own
		end
		-- 作業台の 上の ミシン（作業台①は いつも 見える）
		if s.mc then
			local tier = W.machTier(up.machine or 0)
			if s.mtier ~= tier then
				if s.mbody then
					s.mbody:Destroy()
				end
				s.mbody = machineBody(s.model, s.mc, tier)
				s.mtier = tier
			end
		end
		if s.kind == "bench2" then
			setShown(s.model, own, plot.hidden)
			-- 買う前も 台は 置いておき、薄く 見せる
			if not own then
				for _, d in s.model:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 0.75
						d.CanCollide = false
					end
				end
			end
		end
	end
	local n = Cfg.shelves(up.shelf or 0)
	for i, s in plot.stands do
		local open = i <= n
		s.lock.Transparency = open and 1 or 0
		s.lock:FindFirstChildOfClass("SurfaceGui").Enabled = not open
	end
end

-- ================= 人（お客さん・見習い） =================
local SHIRTS = { Color3.fromRGB(255, 120, 120), Color3.fromRGB(120, 180, 255), Color3.fromRGB(255, 210, 90), Color3.fromRGB(140, 220, 140), Color3.fromRGB(200, 140, 255), Color3.fromRGB(255, 160, 210), Color3.fromRGB(90, 200, 200) }
local SKINS = { Color3.fromRGB(255, 220, 180), Color3.fromRGB(240, 196, 150), Color3.fromRGB(200, 150, 110), Color3.fromRGB(150, 104, 74) }
local HAIRS = { Color3.fromRGB(50, 36, 30), Color3.fromRGB(120, 80, 40), Color3.fromRGB(240, 200, 100), Color3.fromRGB(30, 30, 40), Color3.fromRGB(200, 90, 60) }

function W.makePerson(shirt, skin, apron)
	shirt = shirt or SHIRTS[rng:NextInteger(1, #SHIRTS)]
	skin = skin or SKINS[rng:NextInteger(1, #SKINS)]
	local m = Instance.new("Model")
	m.Name = "Person"
	local root = part(m, "Root", Vector3.new(2, 2.2, 1.2), CFrame.new(0, 0, 0), shirt, Enum.Material.SmoothPlastic)
	m.PrimaryPart = root
	part(m, "Head", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 2, 0), skin)
	part(m, "Hair", Vector3.new(1.8, 0.6, 1.8), CFrame.new(0, 2.95, 0.05), HAIRS[rng:NextInteger(1, #HAIRS)])
	part(m, "HairBack", Vector3.new(1.8, 1.2, 0.4), CFrame.new(0, 2.4, 0.8), HAIRS[rng:NextInteger(1, #HAIRS)])
	for _, sx in { -1, 1 } do
		part(m, "Eye", Vector3.new(0.25, 0.35, 0.1), CFrame.new(sx * 0.38, 2.1, -0.86), Color3.fromRGB(30, 20, 20))
		part(m, "Cheek", Vector3.new(0.35, 0.2, 0.1), CFrame.new(sx * 0.6, 1.75, -0.86), Color3.fromRGB(255, 150, 150))
		part(m, "Arm", Vector3.new(0.7, 2, 0.8), CFrame.new(sx * 1.38, 0.05, 0), shirt)
		part(m, "Hand", Vector3.new(0.6, 0.5, 0.7), CFrame.new(sx * 1.38, -1.15, 0), skin)
		part(m, "Leg", Vector3.new(0.85, 2, 0.95), CFrame.new(sx * 0.5, -2.1, 0), Color3.fromRGB(60, 70, 110))
		part(m, "Shoe", Vector3.new(0.9, 0.4, 1.2), CFrame.new(sx * 0.5, -3.1, -0.12), Color3.fromRGB(40, 30, 30))
	end
	part(m, "Mouth", Vector3.new(0.5, 0.12, 0.1), CFrame.new(0, 1.62, -0.86), Color3.fromRGB(150, 60, 60))
	if apron then
		part(m, "Apron", Vector3.new(1.7, 2.2, 0.2), CFrame.new(0, -0.3, -0.66), Color3.fromRGB(150, 100, 60), Enum.Material.Fabric)
		part(m, "Cap", Vector3.new(1.9, 0.5, 1.9), CFrame.new(0, 3.1, 0), Color3.fromRGB(255, 255, 255))
	elseif rng:NextNumber() < 0.5 then
		part(m, "Hat", Vector3.new(2.2, 0.3, 2.2), CFrame.new(0, 3.05, 0), SHIRTS[rng:NextInteger(1, #SHIRTS)])
		part(m, "HatTop", Vector3.new(1.5, 0.8, 1.5), CFrame.new(0, 3.5, 0), SHIRTS[rng:NextInteger(1, #SHIRTS)])
	end
	return m
end

-- ================= もふもふ（動物） =================
-- 目・ほっぺ
local function face(m, cf, s, eyeX, eyeY, z)
	for _, sx in { -1, 1 } do
		ball(m, "Eye", 0.7 * s, cf * CFrame.new(sx * eyeX * s, eyeY * s, z * s), Color3.fromRGB(25, 20, 30))
		ball(m, "Shine", 0.26 * s, cf * CFrame.new(sx * eyeX * s + 0.12 * s, eyeY * s + 0.14 * s, z * s - 0.3 * s), Color3.new(1, 1, 1), Enum.Material.Neon)
		ball(m, "Cheek", 0.6 * s, cf * CFrame.new(sx * (eyeX + 0.6) * s, (eyeY - 0.6) * s, (z + 0.1) * s), Color3.fromRGB(255, 150, 170))
	end
end

local function fluff(p)
	p:SetAttribute("Fluff", true)
	return p
end

-- kind ごとに 形を 作る。根っこ（Root）は 当たり判定も かねる
function W.makeCreature(kind, boss)
	local def = boss and Cfg.BOSS or Cfg.CREATURES[kind]
	local s = def.size
	local m = Instance.new("Model")
	m.Name = boss and "Boss" or kind
	local O = CFrame.new()
	local root
	local legH
	if kind == "hebi" then
		legH = 0
		root = part(m, "Root", Vector3.new(3, 2.4, 9) * s, O, Color3.new(), Enum.Material.SmoothPlastic)
		root.Transparency = 1
		for i = 0, 6 do
			local d = (2.4 - i * 0.22) * s
			local z = (-3.6 + i * 1.3) * s
			local x = math.sin(i * 1.1) * 0.7 * s
			ball(m, "Seg", d, O * CFrame.new(x, -1.2 * s + d / 2, z), Color3.fromRGB(150, 110, 220), Enum.Material.SmoothPlastic)
			if i < 6 then
				fluff(ball(m, "Scale", d * 0.55, O * CFrame.new(x, -1.2 * s + d * 0.95, z), Color3.fromRGB(220, 230, 255), Enum.Material.Foil))
			end
		end
		local hcf = O * CFrame.new(0, -0.1 * s, -4.6 * s)
		ball(m, "Head", 2.6 * s, hcf, Color3.fromRGB(170, 130, 235))
		face(m, hcf, s, 0.55, 0.3, -1.05)
		part(m, "Tongue", Vector3.new(0.3, 0.1, 1) * s, hcf * CFrame.new(0, -0.6 * s, -1.5 * s), Color3.fromRGB(255, 80, 110))
		fluff(sparkles(root, Color3.fromRGB(220, 230, 255), 8).Parent)
	elseif kind == "wani" then
		legH = 1.1 * s
		local bx, by, bz = 3.6 * s, 1.9 * s, 7 * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, Color3.fromRGB(80, 170, 90))
		local hcf = O * CFrame.new(0, 0.1 * s, -bz / 2 - 1.4 * s)
		part(m, "Head", Vector3.new(2.8, 1.5, 3) * s, hcf, Color3.fromRGB(90, 180, 100))
		part(m, "Snout", Vector3.new(2.2, 0.9, 1.6) * s, hcf * CFrame.new(0, -0.2 * s, -2 * s), Color3.fromRGB(90, 180, 100))
		part(m, "Belly", Vector3.new(bx * 0.8, 0.3 * s, bz * 0.9), O * CFrame.new(0, -by / 2, 0), Color3.fromRGB(240, 230, 170))
		for _, sx in { -1, 1 } do
			ball(m, "EyeBump", 1.2 * s, hcf * CFrame.new(sx * 0.7 * s, 0.8 * s, -0.4 * s), Color3.fromRGB(90, 180, 100))
		end
		face(m, hcf * CFrame.new(0, 0.9 * s, -0.4 * s), s, 0.7, 0.1, -0.5)
		part(m, "Tail", Vector3.new(1.6, 1.1, 4) * s, O * CFrame.new(0, -0.2 * s, bz / 2 + 1.8 * s) * CFrame.Angles(0.15, 0, 0), Color3.fromRGB(80, 170, 90))
		for i = 0, 5 do
			fluff(wedge(m, "Ridge", Vector3.new(0.5 * s, 0.8 * s, 1.2 * s), O * CFrame.new(0, by / 2 + 0.4 * s, (-2.8 + i * 1.2) * s), Color3.fromRGB(40, 110, 60)))
		end
		for i = 0, 7 do
			fluff(part(m, "Scale", Vector3.new(1, 0.2, 1) * s, O * CFrame.new((i % 2 == 0 and -0.9 or 0.9) * s, by / 2 + 0.05 * s, (-2.6 + i * 0.75) * s), Color3.fromRGB(60, 140, 70), Enum.Material.Slate))
		end
	elseif kind == "tokage" then
		-- ちびトカゲ：ぺたんこの 体・大きな 目・くるんと しっぽ
		legH = 0.45 * s
		local BODY, BELLY, SPOT = Color3.fromRGB(80, 205, 170), Color3.fromRGB(255, 240, 170), Color3.fromRGB(255, 140, 60)
		local bx, by, bz = 2 * s, 1.1 * s, 3.8 * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, BODY)
		part(m, "Belly", Vector3.new(bx * 0.8, 0.2 * s, bz * 0.85), O * CFrame.new(0, -by / 2, 0), BELLY)
		local hcf = O * CFrame.new(0, 0.15 * s, -bz / 2 - 0.85 * s)
		part(m, "Head", Vector3.new(1.9, 1.1, 1.8) * s, hcf, BODY)
		for _, sx in { -1, 1 } do
			ball(m, "EyeBump", 1.05 * s, hcf * CFrame.new(sx * 0.55 * s, 0.5 * s, -0.25 * s), BODY)
		end
		face(m, hcf * CFrame.new(0, 0.5 * s, -0.25 * s), s, 0.55, 0.05, -0.5)
		part(m, "Smile", Vector3.new(1.1, 0.08, 0.1) * s, hcf * CFrame.new(0, -0.25 * s, -0.92 * s), Color3.fromRGB(60, 40, 40))
		-- しっぽ（だんだん 細く・くるり）
		local tcf = O * CFrame.new(0, -0.1 * s, bz / 2)
		for i = 1, 4 do
			local w = (1.1 - i * 0.2) * s
			tcf = tcf * CFrame.Angles(0, 0.35, 0) * CFrame.new(0, 0, 0.75 * s)
			part(m, "Tail", Vector3.new(w, w * 0.8, 1.6 * s), tcf, BODY)
		end
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				part(m, "Leg", Vector3.new(1.2, 0.35, 0.4) * s, O * CFrame.new(sx * (bx / 2 + 0.35 * s), -by / 2 + 0.05 * s, sz * bz * 0.3) * CFrame.Angles(0, 0, sx * -0.45), BODY)
				ball(m, "Hoof", 0.55 * s, O * CFrame.new(sx * (bx / 2 + 0.85 * s), -by / 2 - 0.3 * s, sz * bz * 0.3), BELLY)
			end
		end
		-- せなかの もよう（ぬけがらに なる）
		for i = 0, 5 do
			fluff(ball(m, "Scale", (0.75 - (i % 2) * 0.15) * s, O * CFrame.new(((i % 2) * 2 - 1) * 0.45 * s, by / 2 + 0.05 * s, (-1.4 + i * 0.55) * s), SPOT, Enum.Material.Foil))
		end
		for i = 0, 4 do
			fluff(wedge(m, "Crest", Vector3.new(0.25 * s, 0.6 * s, 0.7 * s), O * CFrame.new(0, by / 2 + 0.3 * s, (-1.6 + i * 0.75) * s), Color3.fromRGB(255, 220, 90)))
		end
	elseif kind == "ei" then
		-- そらエイ：ひし形の ひれで 空を 泳ぐ
		legH = 0
		local TOP, UNDER, SPOT = Color3.fromRGB(110, 170, 235), Color3.fromRGB(245, 250, 255), Color3.fromRGB(255, 255, 255)
		local bx, by, bz = 2.6 * s, 0.9 * s, 4.4 * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, TOP)
		part(m, "Under", Vector3.new(bx * 0.95, 0.12 * s, bz * 0.95), O * CFrame.new(0, -by / 2, 0), UNDER)
		local Wd, Ln, th = 3.4 * s, 2.3 * s, 0.4 * s
		for _, sx in { -1, 1 } do
			local rz = CFrame.Angles(0, 0, -sx * math.pi / 2)
			local cx = sx * (bx / 2 + Wd / 2 - 0.05 * s)
			wedge(m, "Wing", Vector3.new(th, Wd, Ln), O * CFrame.new(cx, 0, -Ln / 2) * rz, TOP)
			wedge(m, "Wing", Vector3.new(th, Wd, Ln), O * CFrame.new(cx, 0, Ln / 2) * CFrame.Angles(math.pi, 0, 0) * rz, TOP)
		end
		local hcf = O * CFrame.new(0, 0.15 * s, -bz / 2 + 0.2 * s)
		face(m, hcf, s, 0.55, 0.2, -0.25)
		part(m, "Smile", Vector3.new(0.9, 0.08, 0.1) * s, O * CFrame.new(0, -0.15 * s, -bz / 2 - 0.02 * s), Color3.fromRGB(60, 50, 70))
		part(m, "Tail", Vector3.new(0.2, 0.2, 4.5) * s, O * CFrame.new(0, 0, bz / 2 + 2.2 * s), TOP)
		ball(m, "TailTip", 0.55 * s, O * CFrame.new(0, 0, bz / 2 + 4.5 * s), Color3.fromRGB(255, 150, 200), Enum.Material.Neon)
		-- ふわふわの 水玉（ぬけがらに なる）
		local spots = { { 0, -0.8 }, { 0, 1 }, { -2.2, -0.2 }, { 2.2, -0.2 }, { -3.6, 0.3 }, { 3.6, 0.3 }, { -1.5, 1.2 }, { 1.5, 1.2 } }
		for i, sp in spots do
			local r = (i <= 2 and 0.75 or 0.55) * s
			fluff(cyl(m, "Spot", r, 0.25 * s, O * CFrame.new(sp[1] * s, by / 2 + 0.05 * s, sp[2] * s), i % 3 == 0 and Color3.fromRGB(255, 200, 230) or SPOT, Enum.Material.Fabric))
		end
		fluff(sparkles(root, Color3.fromRGB(200, 230, 255), 6).Parent)
	elseif kind == "same" then
		-- そらザメ：空の 王者。でも 歯は ふわふわ
		legH = 0
		local BODY, BELLY = Color3.fromRGB(95, 130, 175), Color3.fromRGB(245, 248, 252)
		root = part(m, "Root", Vector3.new(2.6, 2.5, 6) * s, O, BODY)
		ball(m, "Nose", 2.6 * s, O * CFrame.new(0, 0, -3 * s), BODY)
		part(m, "Rear", Vector3.new(1.9, 1.9, 2.4) * s, O * CFrame.new(0, 0.1 * s, 3.9 * s), BODY)
		part(m, "TailBase", Vector3.new(1, 1.2, 1.8) * s, O * CFrame.new(0, 0.2 * s, 5.8 * s), BODY)
		part(m, "TailUp", Vector3.new(0.3, 2.8, 1.1) * s, O * CFrame.new(0, 1.35 * s, 6.9 * s) * CFrame.Angles(-0.6, 0, 0), BODY)
		part(m, "TailDown", Vector3.new(0.3, 1.7, 0.9) * s, O * CFrame.new(0, -0.65 * s, 6.7 * s) * CFrame.Angles(0.7, 0, 0), BODY)
		part(m, "Belly", Vector3.new(2.2, 0.3, 6.4) * s, O * CFrame.new(0, -1.15 * s, -0.4 * s), BELLY)
		ball(m, "Chin", 2.2 * s, O * CFrame.new(0, -0.35 * s, -3.15 * s), BELLY)
		wedge(m, "Dorsal", Vector3.new(0.35, 2, 2.2) * s, O * CFrame.new(0, 2.2 * s, 0.6 * s), BODY)
		for _, sx in { -1, 1 } do
			part(m, "Fin", Vector3.new(2.2, 0.25, 1.3) * s, O * CFrame.new(sx * 2 * s, -0.7 * s, -0.8 * s) * CFrame.Angles(0, sx * 0.5, sx * -0.35), BODY)
		end
		local hcf = O * CFrame.new(0, 0.35 * s, -3.3 * s)
		face(m, hcf, s, 0.8, 0.15, -0.95)
		part(m, "Mouth", Vector3.new(1.5, 0.3, 0.3) * s, O * CFrame.new(0, -0.55 * s, -4.15 * s), Color3.fromRGB(150, 60, 80))
		-- ふわふわの 歯と せなかの わたあめ（ぬけがらに なる）
		for i = -2, 2 do
			fluff(ball(m, "Tooth", 0.38 * s, O * CFrame.new(i * 0.3 * s, -0.35 * s, -4.25 * s), Color3.new(1, 1, 1), Enum.Material.Fabric))
		end
		for i = 0, 5 do
			fluff(ball(m, "Fur", (1.5 - i * 0.12) * s, O * CFrame.new(((i % 2) * 2 - 1) * 0.5 * s, 1.25 * s, (-2.4 + i * 1.1) * s), Color3.fromRGB(220, 235, 255), Enum.Material.Fabric))
		end
		fluff(sparkles(root, Color3.fromRGB(220, 240, 255), 6).Parent)
	elseif kind == "tyranno" then
		-- ティラもふ：大きな 頭・ちいさな 手・ふわふわの 歯
		local GR, BELLY, PLATE = Color3.fromRGB(110, 195, 120), Color3.fromRGB(250, 236, 180), Color3.fromRGB(255, 165, 80)
		local bx, by, bz = 3.6 * s, 3.6 * s, 5 * s
		legH = 2.6 * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, GR)
		part(m, "Belly", Vector3.new(bx * 0.8, by * 0.75, 0.2 * s), O * CFrame.new(0, -0.1 * by, -bz / 2 - 0.05 * s), BELLY)
		part(m, "Neck", Vector3.new(2.4, 2.6, 2) * s, O * CFrame.new(0, by * 0.45, -bz / 2 - 0.3 * s) * CFrame.Angles(-0.4, 0, 0), GR)
		local hcf = O * CFrame.new(0, by * 0.55 + 1.2 * s, -bz / 2 - 1.8 * s)
		part(m, "Head", Vector3.new(3.2, 2.4, 3.6) * s, hcf, GR)
		part(m, "Jaw", Vector3.new(2.8, 0.8, 3.2) * s, hcf * CFrame.new(0, -1.55 * s, -0.2 * s), BELLY)
		face(m, hcf * CFrame.new(0, 0.2 * s, 0), s, 0.9, 0.35, -1.85)
		for _, sx in { -1, 1 } do
			part(m, "Nostril", Vector3.new(0.25, 0.2, 0.1) * s, hcf * CFrame.new(sx * 0.5 * s, 0.6 * s, -1.82 * s), Color3.fromRGB(60, 110, 70))
			-- ちいさな 手
			local acf = O * CFrame.new(sx * (bx / 2 - 0.2 * s), -0.2 * s, -bz / 2 + 0.3 * s) * CFrame.Angles(-0.9, 0, 0)
			part(m, "Arm", Vector3.new(0.5, 1.3, 0.5) * s, acf, GR)
			ball(m, "Hand", 0.6 * s, acf * CFrame.new(0, -0.7 * s, 0), BELLY)
			-- 太い 足
			local lx = sx * (bx / 2 - 0.4 * s)
			part(m, "Thigh", Vector3.new(1.5, 2.4, 2) * s, O * CFrame.new(lx, -by / 2 + 0.3 * s, 0.7 * s), GR)
			part(m, "Leg", Vector3.new(1.1 * s, legH, 1.1 * s), O * CFrame.new(lx, -by / 2 - legH / 2 + 0.2 * s, 0.9 * s), GR)
			part(m, "Foot", Vector3.new(1.5, 0.5, 2.2) * s, O * CFrame.new(lx, -by / 2 - legH + 0.25 * s, 0.5 * s), Color3.fromRGB(80, 150, 90))
		end
		-- ふわふわの 歯（ぬけがらに なる）
		for i = -2, 2 do
			fluff(ball(m, "Tooth", 0.55 * s, hcf * CFrame.new(i * 0.55 * s, -1.2 * s, -1.75 * s), Color3.new(1, 1, 1), Enum.Material.Fabric))
		end
		-- しっぽ（だんだん 細く 下がる）
		for i = 1, 5 do
			local w = (2.8 - i * 0.42) * s
			part(m, "Tail", Vector3.new(w, w * 0.9, 1.9 * s), O * CFrame.new(0, -0.1 * s - i * 0.3 * s, bz / 2 + i * 1.4 * s - 0.6 * s) * CFrame.Angles(0.2, 0, 0), GR)
		end
		-- せなかの 板と えりまき（ぬけがらに なる）
		for i = 0, 7 do
			fluff(wedge(m, "Plate", Vector3.new(0.4 * s, 1.2 * s, 1.2 * s), O * CFrame.new(0, by / 2 + 0.55 * s - math.max(0, i - 4) * 0.4 * s, -bz / 2 + 0.6 * s + i * 1 * s), PLATE))
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			fluff(ball(m, "Fur", 1.2 * s, O * CFrame.new(math.cos(a) * 1.3 * s, by * 0.3 + math.sin(a) * 0.6 * s, -bz / 2 - 0.2 * s), BELLY, Enum.Material.Fabric))
		end
	elseif kind == "koi" then
		-- そらゴイ：赤と 白の えんぎもの
		legH = 0
		local W_, RD, FIN = Color3.fromRGB(252, 248, 242), Color3.fromRGB(240, 80, 60), Color3.fromRGB(255, 150, 110)
		root = part(m, "Root", Vector3.new(2.2, 2.2, 4.6) * s, O, W_)
		local hcf = O * CFrame.new(0, 0, -2.4 * s)
		ball(m, "Head", 2.3 * s, hcf, W_)
		face(m, hcf * CFrame.new(0, 0.1 * s, 0), s, 0.6, 0.25, -0.85)
		ball(m, "Mouth", 0.55 * s, hcf * CFrame.new(0, -0.35 * s, -1.05 * s), Color3.fromRGB(255, 150, 170))
		for _, sx in { -1, 1 } do
			part(m, "Whisker", Vector3.new(0.1, 0.1, 1.2) * s, hcf * CFrame.new(sx * 0.45 * s, -0.45 * s, -1.4 * s) * CFrame.Angles(0.3, sx * 0.5, 0), FIN)
			part(m, "Fin", Vector3.new(1.4, 0.15, 0.9) * s, O * CFrame.new(sx * 1.4 * s, -0.6 * s, -1.2 * s) * CFrame.Angles(0, sx * 0.4, sx * -0.4), FIN)
			part(m, "TailFin", Vector3.new(0.2, 2.2, 1.4) * s, O * CFrame.new(0, sx * 0.85 * s, 4.7 * s) * CFrame.Angles(sx * 0.65, 0, 0), FIN)
		end
		part(m, "Rear", Vector3.new(1.5, 1.6, 2) * s, O * CFrame.new(0, 0, 3.1 * s), W_)
		part(m, "Dorsal", Vector3.new(0.2, 1, 2.6) * s, O * CFrame.new(0, 1.5 * s, 0.2 * s), FIN)
		-- もようの ぶち（ぬけがらに なる）
		local spots = { { 0, 1.12, -1.2, 0.9 }, { 0, 1.12, 0.9, 0.8 }, { 1.12, 0.2, -0.3, 0.7 }, { -1.12, 0.1, 0.5, 0.75 }, { 0, 0.8, 2.9, 0.6 }, { 0, 1.05, -2.6, 0.55 } }
		for _, sp in spots do
			local cf = O * CFrame.new(sp[1] * s, sp[2] * s, sp[3] * s)
			if sp[1] ~= 0 then
				cf = cf * CFrame.Angles(0, 0, math.pi / 2)
			end
			fluff(cyl(m, "Spot", sp[4] * s, 0.22 * s, cf, RD, Enum.Material.Fabric))
		end
		fluff(sparkles(root, Color3.fromRGB(255, 200, 150), 5).Parent)
	elseif kind == "kurage" then
		-- そらクラゲ：ぷかぷか うかぶ まるい かさ
		legH = 0
		local CAP, IN = Color3.fromRGB(255, 175, 225), Color3.fromRGB(255, 230, 245)
		root = part(m, "Root", Vector3.new(3.4, 2.6, 3.4) * s, O, CAP)
		root.Transparency = 1
		local dome = ball(m, "Dome", 4 * s, O * CFrame.new(0, 0.3 * s, 0), CAP, Enum.Material.Glass)
		dome.Transparency = 0.2
		ball(m, "Inner", 2.4 * s, O * CFrame.new(0, 0.3 * s, 0), IN, Enum.Material.Neon)
		face(m, O * CFrame.new(0, 0, 0), s, 0.6, 0.15, -1.85)
		local PAST = { Color3.fromRGB(180, 230, 255), Color3.fromRGB(255, 240, 160), Color3.fromRGB(200, 180, 255), Color3.fromRGB(255, 200, 230) }
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			fluff(ball(m, "Frill", 1 * s, O * CFrame.new(math.cos(a) * 1.75 * s, -0.75 * s, math.sin(a) * 1.75 * s), PAST[i % 4 + 1], Enum.Material.Fabric))
		end
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.3
			local x, z = math.cos(a) * 0.9 * s, math.sin(a) * 0.9 * s
			part(m, "Tentacle", Vector3.new(0.25, 1.6, 0.25) * s, O * CFrame.new(x, -1.7 * s, z) * CFrame.Angles(0.15, 0, 0.1), IN)
			part(m, "Tentacle", Vector3.new(0.22, 1.5, 0.22) * s, O * CFrame.new(x, -3.1 * s, z + 0.15 * s) * CFrame.Angles(-0.2, 0, -0.1), PAST[i % 4 + 1])
		end
		fluff(sparkles(root, Color3.fromRGB(255, 220, 255), 6).Parent)
	elseif kind == "dragon" then
		-- もふドラゴン：伝説の 空の ぬし
		legH = 1.1 * s
		local BODY, BELLY, WING, HORN = Color3.fromRGB(110, 205, 180), Color3.fromRGB(255, 240, 200), Color3.fromRGB(255, 160, 205), Color3.fromRGB(255, 205, 80)
		local bx, by, bz = 3, 3, 5.4
		bx, by, bz = bx * s, by * s, bz * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, BODY)
		part(m, "Belly", Vector3.new(bx * 0.8, 0.25 * s, bz * 0.85), O * CFrame.new(0, -by / 2, 0), BELLY)
		part(m, "Neck", Vector3.new(1.6, 2.6, 1.6) * s, O * CFrame.new(0, by * 0.5 + 0.4 * s, -bz / 2) * CFrame.Angles(-0.5, 0, 0), BODY)
		local hcf = O * CFrame.new(0, by / 2 + 1.9 * s, -bz / 2 - 1.2 * s)
		part(m, "Head", Vector3.new(2.6, 2.2, 2.6) * s, hcf, BODY)
		part(m, "Snout", Vector3.new(1.8, 1.2, 1.6) * s, hcf * CFrame.new(0, -0.45 * s, -1.8 * s), BODY)
		face(m, hcf * CFrame.new(0, 0.2 * s, 0), s, 0.7, 0.3, -1.35)
		for _, sx in { -1, 1 } do
			part(m, "Nostril", Vector3.new(0.22, 0.2, 0.1) * s, hcf * CFrame.new(sx * 0.4 * s, -0.25 * s, -2.62 * s), Color3.fromRGB(60, 130, 110))
			part(m, "Horn", Vector3.new(0.35, 1.5, 0.35) * s, hcf * CFrame.new(sx * 0.7 * s, 1.5 * s, 0.6 * s) * CFrame.Angles(0.5, 0, sx * -0.25), HORN, Enum.Material.Metal)
			-- つばさ（ひし形）
			local Wd, Ln, th = 5 * s, 3.4 * s, 0.3 * s
			local rz = CFrame.Angles(0, 0, -sx * math.pi / 2)
			local base = O * CFrame.new(sx * (bx / 2 + Wd / 2 - 0.2 * s), by * 0.45, 0) * CFrame.Angles(0, 0, sx * 0.35)
			wedge(m, "Wing", Vector3.new(th, Wd, Ln), base * CFrame.new(0, 0, -Ln / 2) * rz, WING)
			wedge(m, "Wing", Vector3.new(th, Wd, Ln), base * CFrame.new(0, 0, Ln / 2) * CFrame.Angles(math.pi, 0, 0) * rz, WING)
			part(m, "WingBone", Vector3.new(Wd, 0.35 * s, 0.35 * s), base * CFrame.new(0, 0.15 * s, -0.1 * s), HORN, Enum.Material.Metal)
			for _, sz in { -1, 1 } do
				local lx, lz = sx * (bx / 2 - 0.5 * s), sz * (bz / 2 - 0.8 * s)
				part(m, "Leg", Vector3.new(0.9 * s, legH + 0.4 * s, 0.9 * s), O * CFrame.new(lx, -by / 2 - legH / 2 + 0.2 * s, lz), BODY)
				part(m, "Hoof", Vector3.new(1, 0.35, 1.1) * s, O * CFrame.new(lx, -by / 2 - legH + 0.18 * s, lz), BELLY)
			end
		end
		for i = 1, 5 do
			local w = (1.7 - i * 0.25) * s
			part(m, "Tail", Vector3.new(w, w, 1.6 * s), O * CFrame.new(0, -0.2 * s - i * 0.2 * s, bz / 2 + i * 1.3 * s - 0.5 * s), BODY)
		end
		ball(m, "TailTip", 1 * s, O * CFrame.new(0, -1.3 * s, bz / 2 + 7 * s), WING, Enum.Material.Neon)
		-- たてがみ・むなげ・せなかの とげ（ぬけがらに なる）
		for i = 0, 3 do
			fluff(ball(m, "Mane", 1.1 * s, hcf * CFrame.new(0, 1.1 * s - i * 0.7 * s, 1.2 * s + i * 0.5 * s), WING, Enum.Material.Fabric))
		end
		for i = 0, 2 do
			fluff(ball(m, "Fur", 1.4 * s, O * CFrame.new((i - 1) * 0.8 * s, 0, -bz / 2 - 0.2 * s), BELLY, Enum.Material.Fabric))
		end
		for i = 0, 5 do
			fluff(wedge(m, "Spike", Vector3.new(0.3 * s, 0.9 * s, 1 * s), O * CFrame.new(0, by / 2 + 0.4 * s, -bz / 2 + 1.2 * s + i * 0.85 * s), HORN))
		end
		fluff(sparkles(root, HORN, 12).Parent)
	elseif kind == "usagi" or kind == "shika" or kind == "inoshishi" or kind == "kuma" or kind == "zou" or kind == "yagi" or kind == "uma" or kind == "unicorn" or kind == "panda" or kind == "kitsune" then
		-- 新しい 4本足の もふもふ
		local SP = {
			usagi = { body = Color3.fromRGB(250, 244, 238), fur = Color3.fromRGB(255, 255, 255), acc = Color3.fromRGB(255, 170, 195), b = { 2.6, 2.4, 3 }, leg = 0.6, lw = 0.75, head = { 2.4, 2.2, 2 }, hy = 0.45, hz = 0.6, nf = 7, fd = { 1.2, 1.7 } },
			shika = { body = Color3.fromRGB(196, 134, 84), fur = Color3.fromRGB(242, 214, 168), acc = Color3.fromRGB(235, 195, 150), b = { 2.8, 2.8, 4.6 }, leg = 2.6, lw = 0.6, head = { 1.8, 1.8, 2 }, hy = 1.1, hz = 0.5, nf = 8, fd = { 1.3, 1.9 } },
			inoshishi = { body = Color3.fromRGB(112, 76, 54), fur = Color3.fromRGB(158, 112, 76), acc = Color3.fromRGB(245, 165, 155), b = { 3.4, 3, 4.8 }, leg = 1, lw = 0.85, head = { 2.6, 2.4, 2.2 }, hy = 0.15, hz = 0.9, nf = 10, fd = { 1.6, 2.2 } },
			kuma = { body = Color3.fromRGB(150, 100, 62), fur = Color3.fromRGB(188, 130, 82), acc = Color3.fromRGB(245, 215, 175), b = { 4.4, 4, 5.2 }, leg = 1.3, lw = 1.3, head = { 3, 2.8, 2.6 }, hy = 0.35, hz = 1, nf = 12, fd = { 2, 2.8 } },
			yagi = { body = Color3.fromRGB(240, 236, 226), fur = Color3.fromRGB(255, 255, 250), acc = Color3.fromRGB(255, 190, 200), b = { 2.8, 2.6, 4 }, leg = 1.7, lw = 0.6, head = { 1.8, 1.9, 2 }, hy = 0.7, hz = 0.6, nf = 9, fd = { 1.3, 1.8 } },
			uma = { body = Color3.fromRGB(175, 112, 70), fur = Color3.fromRGB(205, 150, 105), acc = Color3.fromRGB(245, 225, 200), b = { 3, 3, 5.4 }, leg = 3, lw = 0.7, head = { 1.6, 1.8, 2.6 }, hy = 1, hz = 0.6, nf = 5, fd = { 1.2, 1.7 } },
			unicorn = { body = Color3.fromRGB(252, 250, 255), fur = Color3.fromRGB(255, 240, 252), acc = Color3.fromRGB(255, 200, 225), b = { 3, 3, 5.2 }, leg = 2.6, lw = 0.65, head = { 1.6, 1.8, 2.5 }, hy = 1, hz = 0.6, nf = 6, fd = { 1.2, 1.7 }, legc = Color3.fromRGB(252, 250, 255) },
			panda = { body = Color3.fromRGB(250, 250, 248), fur = Color3.fromRGB(255, 255, 255), acc = Color3.fromRGB(40, 38, 44), b = { 4.2, 3.6, 4.8 }, leg = 1.2, lw = 1.3, head = { 3, 2.8, 2.6 }, hy = 0.35, hz = 1, nf = 11, fd = { 2, 2.7 }, legc = Color3.fromRGB(40, 38, 44) },
			kitsune = { body = Color3.fromRGB(240, 140, 60), fur = Color3.fromRGB(255, 185, 110), acc = Color3.fromRGB(255, 250, 240), b = { 2.4, 2.2, 3.6 }, leg = 1.4, lw = 0.55, head = { 2, 1.8, 1.8 }, hy = 0.5, hz = 0.6, nf = 6, fd = { 1.1, 1.5 }, legc = Color3.fromRGB(70, 45, 35) },
			zou = { body = Color3.fromRGB(168, 168, 194), fur = Color3.fromRGB(226, 226, 244), acc = Color3.fromRGB(255, 190, 210), b = { 5.6, 4.8, 7 }, leg = 2.4, lw = 1.8, head = { 3.6, 3.4, 3 }, hy = 0.3, hz = 1.4, nf = 14, fd = { 2.4, 3.2 } },
		}
		local sp = SP[kind]
		local bx, by, bz = sp.b[1] * s, sp.b[2] * s, sp.b[3] * s
		legH = sp.leg * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, sp.body)
		local hx, hy, hz = sp.head[1] * s, sp.head[2] * s, sp.head[3] * s
		local hcf = O * CFrame.new(0, by * sp.hy, -bz / 2 - sp.hz * s)
		if kind == "shika" or kind == "uma" or kind == "unicorn" then
			-- 首を のばして 頭を 高く
			part(m, "Neck", Vector3.new(1.2, 2.4, 1.2) * s, O * CFrame.new(0, by * 0.55, -bz / 2 + 0.2 * s) * CFrame.Angles(-0.35, 0, 0), sp.body)
			hcf = O * CFrame.new(0, by * 0.5 + 1.7 * s, -bz / 2 - 0.5 * s)
		end
		part(m, "Head", Vector3.new(hx, hy, hz), hcf, sp.body)
		if kind == "panda" then
			-- 目の まわりの くろい もよう
			for _, sx in { -1, 1 } do
				ball(m, "EyePatch", 1.15 * s, hcf * CFrame.new(sx * 0.7 * s, 0.2 * s, -hz / 2 + 0.25 * s), sp.acc)
			end
		end
		face(m, hcf, s, kind == "zou" and 0.85 or ((kind == "kuma" or kind == "panda") and 0.7 or 0.5), kind == "inoshishi" and 0.35 or 0.25, -hz / s * 0.5 - 0.03)
		local DARK = Color3.fromRGB(55, 40, 36)
		if kind == "usagi" then
			ball(m, "Nose", 0.45 * s, hcf * CFrame.new(0, -0.3 * s, -hz / 2 - 0.05 * s), sp.acc)
			for _, sx in { -1, 1 } do
				local ecf = hcf * CFrame.new(sx * 0.5 * s, hy / 2 + 1.05 * s, 0.2 * s) * CFrame.Angles(0.15, 0, sx * -0.14)
				part(m, "Ear", Vector3.new(0.65, 2.5, 0.35) * s, ecf, sp.body)
				part(m, "EarIn", Vector3.new(0.38, 2, 0.1) * s, ecf * CFrame.new(0, 0, -0.19 * s), sp.acc)
			end
			fluff(ball(m, "Fur", 1.2 * s, O * CFrame.new(0, 0.1 * s, bz / 2 + 0.35 * s), sp.fur, Enum.Material.Fabric))
		elseif kind == "shika" then
			part(m, "Muzzle", Vector3.new(1.2, 0.9, 0.9) * s, hcf * CFrame.new(0, -0.45 * s, -1.25 * s), sp.acc)
			ball(m, "Nose", 0.45 * s, hcf * CFrame.new(0, -0.3 * s, -1.72 * s), DARK)
			local FL = { Color3.fromRGB(255, 140, 180), Color3.fromRGB(255, 220, 90), Color3.fromRGB(170, 140, 255) }
			for _, sx in { -1, 1 } do
				part(m, "Ear", Vector3.new(1, 0.35, 0.6) * s, hcf * CFrame.new(sx * 1.15 * s, 0.55 * s, 0.2 * s) * CFrame.Angles(0, 0, sx * -0.35), sp.body)
				local base = hcf * CFrame.new(sx * 0.45 * s, hy / 2, 0.2 * s)
				local stem = base * CFrame.Angles(0, 0, sx * -0.4) * CFrame.new(0, 0.8 * s, 0)
				part(m, "Antler", Vector3.new(0.22, 1.7, 0.22) * s, stem, Color3.fromRGB(240, 220, 180))
				local top = stem * CFrame.new(0, 0.85 * s, 0)
				local t1 = top * CFrame.Angles(0, 0, sx * -0.7) * CFrame.new(0, 0.5 * s, 0)
				local t2 = top * CFrame.Angles(0.5, 0, sx * 0.25) * CFrame.new(0, 0.5 * s, 0)
				part(m, "Antler", Vector3.new(0.18, 1, 0.18) * s, t1, Color3.fromRGB(240, 220, 180))
				part(m, "Antler", Vector3.new(0.18, 1, 0.18) * s, t2, Color3.fromRGB(240, 220, 180))
				ball(m, "Flower", 0.55 * s, t1 * CFrame.new(0, 0.55 * s, 0), FL[(sx + 3) // 2], Enum.Material.SmoothPlastic)
				ball(m, "Flower", 0.5 * s, t2 * CFrame.new(0, 0.55 * s, 0), FL[3], Enum.Material.SmoothPlastic)
			end
			for i, o in { Vector3.new(1, 0.6, -1), Vector3.new(-1, 0.7, 0.4), Vector3.new(1, 0.5, 1.4), Vector3.new(-1, 0.4, -1.5) } do
				fluff(ball(m, "Spot" .. i, 0.6 * s, O * CFrame.new(o.X * bx * 0.47, o.Y * s, o.Z * s), Color3.new(1, 1, 1), Enum.Material.Fabric))
			end
			part(m, "Tail", Vector3.new(0.5, 0.7, 0.3) * s, O * CFrame.new(0, by * 0.3, bz / 2 + 0.15 * s), Color3.new(1, 1, 1))
		elseif kind == "inoshishi" then
			part(m, "Snout", Vector3.new(1.4, 1.1, 0.8) * s, hcf * CFrame.new(0, -0.35 * s, -hz / 2 - 0.35 * s), sp.acc)
			for _, sx in { -1, 1 } do
				part(m, "Nose", Vector3.new(0.25, 0.4, 0.1) * s, hcf * CFrame.new(sx * 0.3 * s, -0.35 * s, -hz / 2 - 0.76 * s), Color3.fromRGB(170, 80, 90))
				part(m, "Tusk", Vector3.new(0.25, 0.75, 0.25) * s, hcf * CFrame.new(sx * 0.75 * s, -0.55 * s, -hz / 2 - 0.3 * s) * CFrame.Angles(0.3, 0, sx * -0.4), Color3.fromRGB(255, 250, 235))
				wedge(m, "Ear", Vector3.new(0.3, 0.9, 0.8) * s, hcf * CFrame.new(sx * 0.95 * s, hy / 2 + 0.3 * s, 0.3 * s) * CFrame.Angles(0, math.pi, sx * 0.3), sp.body)
				-- うりぼうの しま
				for j = -1, 1 do
					fluff(part(m, "Stripe", Vector3.new(0.06 * s, 0.35 * s, bz * 0.75), O * CFrame.new(sx * (bx / 2 + 0.02 * s), j * 0.65 * s, 0), Color3.fromRGB(240, 215, 165)))
				end
			end
			for i = 0, 5 do
				fluff(ball(m, "Mane", 1.1 * s, O * CFrame.new(0, by / 2 + 0.2 * s, (-1.9 + i * 0.75) * s), Color3.fromRGB(80, 55, 40), Enum.Material.Fabric))
			end
			part(m, "Tail", Vector3.new(0.25, 1, 0.25) * s, O * CFrame.new(0, 0.3 * s, bz / 2 + 0.2 * s) * CFrame.Angles(0.5, 0, 0), sp.body)
		elseif kind == "kuma" then
			part(m, "Muzzle", Vector3.new(1.7, 1.1, 0.8) * s, hcf * CFrame.new(0, -0.5 * s, -hz / 2 - 0.3 * s), sp.acc)
			ball(m, "Nose", 0.65 * s, hcf * CFrame.new(0, -0.2 * s, -hz / 2 - 0.72 * s), DARK)
			for _, sx in { -1, 1 } do
				ball(m, "Ear", 1.15 * s, hcf * CFrame.new(sx * 1.2 * s, hy / 2 + 0.1 * s, 0.2 * s), sp.body)
				ball(m, "EarIn", 0.6 * s, hcf * CFrame.new(sx * 1.2 * s, hy / 2 + 0.1 * s, -0.25 * s), sp.acc)
			end
			part(m, "Chest", Vector3.new(bx * 0.55, by * 0.5, 0.15 * s), O * CFrame.new(0, -0.1 * by, -bz / 2 - 0.05 * s), sp.acc)
			ball(m, "Tail", 0.9 * s, O * CFrame.new(0, 0.2 * by, bz / 2 + 0.2 * s), sp.fur)
			-- はちみつの つぼ（くびから さげて いる）
			cyl(m, "HoneyPot", 0.55 * s, 0.9 * s, O * CFrame.new(0.9 * s, -0.25 * by, -bz / 2 - 0.4 * s), Color3.fromRGB(255, 190, 60), Enum.Material.SmoothPlastic)
		elseif kind == "zou" then
			for _, sx in { -1, 1 } do
				local ecf = hcf * CFrame.new(sx * (hx / 2 + 1.2 * s), 0.2 * s, 0.5 * s) * CFrame.Angles(0, sx * 0.35, 0)
				part(m, "Ear", Vector3.new(3, 3.4, 0.3) * s, ecf, sp.body)
				part(m, "EarIn", Vector3.new(2.2, 2.6, 0.1) * s, ecf * CFrame.new(0, 0, -0.2 * s), sp.acc)
				part(m, "Tusk", Vector3.new(0.35, 0.35, 1.3) * s, hcf * CFrame.new(sx * 0.75 * s, -1.1 * s, -hz / 2 - 0.4 * s) * CFrame.Angles(0.5, 0, 0), Color3.fromRGB(255, 252, 240))
			end
			-- はな（下へ のびて くるん）
			for i = 0, 4 do
				local d = (1.2 - i * 0.12) * s
				local y = -0.6 * s - i * 0.75 * s + (i == 4 and 0.45 * s or 0)
				local z = -hz / 2 - 0.4 * s - i * 0.18 * s - (i == 4 and 0.4 * s or 0)
				ball(m, "Trunk", d, hcf * CFrame.new(0, y, z), sp.body)
			end
			part(m, "Tail", Vector3.new(0.3, 1.8, 0.3) * s, O * CFrame.new(0, 0, bz / 2 + 0.2 * s) * CFrame.Angles(0.3, 0, 0), sp.body)
		elseif kind == "yagi" then
			part(m, "Muzzle", Vector3.new(1.1, 0.9, 0.8) * s, hcf * CFrame.new(0, -0.45 * s, -hz / 2 - 0.25 * s), sp.acc)
			part(m, "Beard", Vector3.new(0.4, 1, 0.4) * s, hcf * CFrame.new(0, -hy / 2 - 0.35 * s, -hz / 2 + 0.1 * s) * CFrame.Angles(0.25, 0, 0), sp.fur)
			for _, sx in { -1, 1 } do
				part(m, "Ear", Vector3.new(1, 0.3, 0.5) * s, hcf * CFrame.new(sx * 1.1 * s, 0.3 * s, 0.2 * s) * CFrame.Angles(0, 0, sx * 0.4), sp.body)
				local h1 = hcf * CFrame.new(sx * 0.45 * s, hy / 2 + 0.4 * s, 0.1 * s) * CFrame.Angles(0.5, 0, sx * -0.2)
				part(m, "Horn", Vector3.new(0.32, 1.1, 0.32) * s, h1, Color3.fromRGB(200, 180, 150))
				part(m, "Horn", Vector3.new(0.28, 0.9, 0.28) * s, h1 * CFrame.new(0, 0.5 * s, 0) * CFrame.Angles(0.9, 0, 0) * CFrame.new(0, 0.4 * s, 0), Color3.fromRGB(200, 180, 150))
			end
			part(m, "Tail", Vector3.new(0.4, 0.8, 0.3) * s, O * CFrame.new(0, by * 0.35, bz / 2 + 0.15 * s) * CFrame.Angles(-0.5, 0, 0), sp.fur)
		elseif kind == "uma" or kind == "unicorn" then
			part(m, "Muzzle", Vector3.new(1.3, 1, 1) * s, hcf * CFrame.new(0, -0.4 * s, -hz / 2 - 0.3 * s), sp.acc)
			for _, sx in { -1, 1 } do
				wedge(m, "Ear", Vector3.new(0.25, 0.8, 0.5) * s, hcf * CFrame.new(sx * 0.5 * s, hy / 2 + 0.35 * s, 0.6 * s), sp.body)
			end
			local MANE = kind == "uma" and { Color3.fromRGB(90, 55, 35) } or { Color3.fromRGB(255, 150, 190), Color3.fromRGB(255, 220, 120), Color3.fromRGB(150, 220, 255), Color3.fromRGB(200, 160, 255) }
			-- たてがみ（首に そって）としっぽ（ぬけがらに なる）
			local a = Vector3.new(0, by * 0.5, -bz / 2 + 0.9 * s)
			local b = (hcf * CFrame.new(0, hy * 0.5, 0.7 * s)).Position
			for i = 0, 4 do
				fluff(ball(m, "Mane", 1 * s, CFrame.new(a:Lerp(b, i / 4)) * CFrame.new(0, 0.2 * s, 0.25 * s), MANE[i % #MANE + 1], Enum.Material.Fabric))
			end
			for i = 0, 3 do
				fluff(ball(m, "TailFur", (1.1 - i * 0.12) * s, O * CFrame.new(0, by * 0.3 - i * 0.6 * s, bz / 2 + 0.4 * s + i * 0.3 * s), MANE[(i + 2) % #MANE + 1], Enum.Material.Fabric))
			end
			if kind == "uma" then
				part(m, "Blaze", Vector3.new(0.35, 1.2, 0.1) * s, hcf * CFrame.new(0, 0.2 * s, -hz / 2 - 0.03 * s), Color3.new(1, 1, 1))
			else
				-- 金の つの・小さな つばさ・きらきら
				local hc = hcf * CFrame.new(0, hy / 2 + 0.2 * s, -hz / 2 + 0.6 * s) * CFrame.Angles(-0.45, 0, 0)
				for i = 0, 2 do
					cyl(m, "Horn", (0.32 - i * 0.09) * s, 0.7 * s, hc * CFrame.new(0, (0.35 + i * 0.6) * s, 0), Color3.fromRGB(255, 215, 90), Enum.Material.Foil)
				end
				for _, sx in { -1, 1 } do
					local Wd, Ln = 2.4 * s, 1.8 * s
					local rz = CFrame.Angles(0, 0, -sx * math.pi / 2)
					local base = O * CFrame.new(sx * (bx / 2 + Wd / 2 - 0.2 * s), by * 0.4, -0.3 * s) * CFrame.Angles(0, 0, sx * 0.5)
					wedge(m, "Wing", Vector3.new(0.25 * s, Wd, Ln), base * CFrame.new(0, 0, -Ln / 2) * rz, Color3.fromRGB(255, 255, 255))
					wedge(m, "Wing", Vector3.new(0.25 * s, Wd, Ln), base * CFrame.new(0, 0, Ln / 2) * CFrame.Angles(math.pi, 0, 0) * rz, Color3.fromRGB(255, 235, 250))
				end
				fluff(sparkles(root, Color3.fromRGB(255, 220, 250), 10).Parent)
			end
		elseif kind == "panda" then
			part(m, "Muzzle", Vector3.new(1.6, 1, 0.7) * s, hcf * CFrame.new(0, -0.55 * s, -hz / 2 - 0.25 * s), sp.body)
			ball(m, "Nose", 0.6 * s, hcf * CFrame.new(0, -0.25 * s, -hz / 2 - 0.62 * s), sp.acc)
			for _, sx in { -1, 1 } do
				ball(m, "Ear", 1.15 * s, hcf * CFrame.new(sx * 1.2 * s, hy / 2 + 0.1 * s, 0.2 * s), sp.acc)
			end
			part(m, "Band", Vector3.new(bx + 0.1 * s, by * 0.5, 1.3 * s), O * CFrame.new(0, 0.05 * by, -bz * 0.2), sp.acc)
			-- ササ
			part(m, "Bamboo", Vector3.new(0.3, 0.3, 3) * s, hcf * CFrame.new(0.9 * s, -0.7 * s, -hz / 2 - 0.3 * s) * CFrame.Angles(0, 1.2, 0.3), Color3.fromRGB(110, 190, 90))
			wedge(m, "Leaf", Vector3.new(0.1, 0.5, 1.2) * s, hcf * CFrame.new(2.1 * s, -0.3 * s, -hz / 2 + 0.1 * s), Color3.fromRGB(90, 170, 70))
			ball(m, "Tail", 0.9 * s, O * CFrame.new(0, 0.2 * by, bz / 2 + 0.2 * s), sp.fur)
		elseif kind == "kitsune" then
			part(m, "Snout", Vector3.new(1, 0.8, 1.1) * s, hcf * CFrame.new(0, -0.35 * s, -hz / 2 - 0.45 * s), sp.acc)
			ball(m, "Nose", 0.4 * s, hcf * CFrame.new(0, -0.15 * s, -hz / 2 - 1.02 * s), Color3.fromRGB(50, 35, 30))
			for _, sx in { -1, 1 } do
				local ecf = hcf * CFrame.new(sx * 0.6 * s, hy / 2 + 0.55 * s, 0.1 * s) * CFrame.Angles(0, 0, sx * -0.2)
				wedge(m, "Ear", Vector3.new(0.3, 1.2, 0.9) * s, ecf * CFrame.Angles(0, math.pi / 2, 0), sp.body)
				wedge(m, "EarTip", Vector3.new(0.32, 0.45, 0.35) * s, ecf * CFrame.new(0, 0.42 * s, 0) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(60, 40, 35))
			end
			part(m, "Chest", Vector3.new(bx * 0.6, by * 0.5, 0.15 * s), O * CFrame.new(0, -0.05 * by, -bz / 2 - 0.05 * s), sp.acc)
			-- 大きな しっぽ（ぬけがらに なる）
			for i = 0, 3 do
				local d = (1.4 + i * 0.25) * s
				fluff(ball(m, "TailFur", d, O * CFrame.new(0, by * 0.2 + i * 0.55 * s, bz / 2 + 0.5 * s + i * 0.7 * s), i == 3 and sp.acc or sp.fur, Enum.Material.Fabric))
			end
		end
		-- 足
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local lx, lz = sx * (bx / 2 - sp.lw * 0.7 * s), sz * (bz / 2 - sp.lw * 0.9 * s)
				part(m, "Leg", Vector3.new(sp.lw * s, legH + 0.4 * s, sp.lw * s), O * CFrame.new(lx, -by / 2 - legH / 2 + 0.2 * s, lz), sp.legc or sp.body)
				part(m, "Hoof", Vector3.new(sp.lw * 1.1, 0.35, sp.lw * 1.1) * s, O * CFrame.new(lx, -by / 2 - legH + 0.18 * s, lz), kind == "zou" and Color3.fromRGB(240, 236, 226) or DARK)
			end
		end
		-- もふもふの 毛（ぬけがらに なる部分）
		for _ = 1, sp.nf do
			local fx = rng:NextNumber(-0.45, 0.45) * bx
			local fz = rng:NextNumber(-0.42, 0.42) * bz
			local fy = by * 0.42 + rng:NextNumber(-0.1, 0.2) * by
			fluff(ball(m, "Fur", rng:NextNumber(sp.fd[1], sp.fd[2]) * s, O * CFrame.new(fx, fy, fz), sp.fur, Enum.Material.Fabric))
		end
		for _, sx in { -1, 1 } do
			fluff(ball(m, "Fur", sp.fd[2] * 0.8 * s, O * CFrame.new(sx * bx * 0.46, 0, rng:NextNumber(-0.2, 0.2) * bz), sp.fur, Enum.Material.Fabric))
		end
		fluff(ball(m, "Fur", sp.fd[1] * 0.9 * s, hcf * CFrame.new(0, hy * 0.5, 0.1 * s), sp.fur, Enum.Material.Fabric))
	else
		-- 4本足の もふもふ（ぶたっこ・もふウシ・金色ヒツジ・ボス）
		local body, fur, accent
		local bx, by, bz
		if kind == "buta" then
			body, fur, accent = Color3.fromRGB(255, 176, 196), Color3.fromRGB(255, 214, 226), Color3.fromRGB(240, 130, 160)
			bx, by, bz = 3.8, 3, 4.4
			legH = 1.2
		elseif kind == "hitsuji" then
			body, fur, accent = Color3.fromRGB(90, 70, 60), Color3.fromRGB(255, 210, 80), Color3.fromRGB(70, 50, 40)
			bx, by, bz = 3.4, 2.8, 4.4
			legH = 1.8
		else
			body, fur, accent = Color3.fromRGB(255, 255, 250), Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 70, 50)
			bx, by, bz = 4.4, 3.6, 5.8
			legH = 1.8
			if boss then
				fur = Color3.fromRGB(255, 220, 110)
			end
		end
		bx, by, bz, legH = bx * s, by * s, bz * s, legH * s
		root = part(m, "Root", Vector3.new(bx, by, bz), O, body)
		local hcf = O * CFrame.new(0, by * 0.32, -bz / 2 - 0.9 * s)
		local hs = (kind == "buta" and 2.8 or 2.6) * s
		part(m, "Head", Vector3.new(hs * 1.05, hs, hs * 0.9), hcf, kind == "hitsuji" and body or root.Color)
		face(m, hcf, s, 0.62, 0.25, -hs / s * 0.45 - 0.05)
		if kind == "buta" then
			part(m, "Snout", Vector3.new(1.5, 1, 0.5) * s, hcf * CFrame.new(0, -0.45 * s, -1.4 * s), accent)
			for _, sx in { -1, 1 } do
				part(m, "Nose", Vector3.new(0.3, 0.4, 0.1) * s, hcf * CFrame.new(sx * 0.35 * s, -0.45 * s, -1.66 * s), Color3.fromRGB(180, 80, 110))
				wedge(m, "Ear", Vector3.new(0.3, 1, 0.9) * s, hcf * CFrame.new(sx * 0.9 * s, 1.6 * s, 0) * CFrame.Angles(0, math.pi / 2, sx * 0.3), accent)
			end
			part(m, "Tail", Vector3.new(0.4, 0.4, 0.8) * s, O * CFrame.new(0, 0.6 * s, bz / 2 + 0.3 * s) * CFrame.Angles(0.8, 0, 0), accent)
		else
			part(m, "Muzzle", Vector3.new(2, 1.1, 0.6) * s, hcf * CFrame.new(0, -0.6 * s, -1.25 * s), kind == "hitsuji" and Color3.fromRGB(70, 50, 40) or Color3.fromRGB(255, 190, 190))
			for _, sx in { -1, 1 } do
				part(m, "Ear", Vector3.new(1, 0.4, 0.6) * s, hcf * CFrame.new(sx * 1.6 * s, 0.6 * s, 0.1 * s) * CFrame.Angles(0, 0, sx * -0.3), kind == "hitsuji" and body or accent)
				if kind == "moo" then
					part(m, "Horn", Vector3.new(0.35, 0.9, 0.35) * s, hcf * CFrame.new(sx * 0.8 * s, 1.6 * s, 0.1 * s) * CFrame.Angles(0, 0, sx * -0.35), Color3.fromRGB(255, 230, 150))
				end
			end
			part(m, "Tail", Vector3.new(0.3, 1.8, 0.3) * s, O * CFrame.new(0, 0, bz / 2 + 0.2 * s) * CFrame.Angles(0.4, 0, 0), accent)
		end
		if kind == "moo" then
			for i, o in { Vector3.new(2.21, 0.3, -1), Vector3.new(-2.21, -0.2, 1.4), Vector3.new(2.21, -0.6, 1.6) } do
				part(m, "Spot" .. i, Vector3.new(0.05, 1.4, 1.8) * s, O * CFrame.new(o * s), accent)
			end
		end
		-- 足
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				part(m, "Leg", Vector3.new(0.9 * s, legH + 0.4 * s, 0.9 * s), O * CFrame.new(sx * (bx / 2 - 0.6 * s), -by / 2 - legH / 2 + 0.2 * s, sz * (bz / 2 - 0.8 * s)), kind == "hitsuji" and body or root.Color)
				part(m, "Hoof", Vector3.new(1, 0.4, 1) * s, O * CFrame.new(sx * (bx / 2 - 0.6 * s), -by / 2 - legH + 0.2 * s, sz * (bz / 2 - 0.8 * s)), Color3.fromRGB(80, 60, 50))
			end
		end
		-- もふもふの 毛（ぬけがらに なる部分）
		local nF = kind == "buta" and 7 or 12
		for i = 1, nF do
			local fx = rng:NextNumber(-0.45, 0.45) * bx
			local fz = rng:NextNumber(-0.42, 0.42) * bz
			local fy = by * 0.42 + rng:NextNumber(-0.1, 0.2) * by
			local d = (kind == "buta" and rng:NextNumber(1.2, 1.8) or rng:NextNumber(2, 2.9)) * s
			local mat = kind == "hitsuji" and Enum.Material.Neon or Enum.Material.Fabric
			if kind == "hitsuji" and i % 2 == 0 then
				mat = Enum.Material.Fabric
			end
			fluff(ball(m, "Fur", d, O * CFrame.new(fx, fy, fz), fur, mat))
		end
		if kind == "hitsuji" or kind == "moo" then
			for _, sx in { -1, 1 } do
				for j = -1, 1 do
					fluff(ball(m, "Fur", 2 * s, O * CFrame.new(sx * bx * 0.46, rng:NextNumber(-0.1, 0.25) * by, j * bz * 0.32), fur, kind == "hitsuji" and Enum.Material.Neon or Enum.Material.Fabric))
				end
			end
			fluff(ball(m, "Fur", 1.6 * s, hcf * CFrame.new(0, hs * 0.52, 0.2 * s), fur, Enum.Material.Fabric))
		end
		if kind == "hitsuji" then
			fluff(sparkles(root, Color3.fromRGB(255, 220, 120), 10).Parent)
		end
		if boss then
			-- 王冠
			local ccf = hcf * CFrame.new(0, hs * 0.75, 0)
			cyl(m, "Crown", 1.1 * s * 0.8, 0.9 * s * 0.6, ccf, GOLD, Enum.Material.Metal)
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2
				wedge(m, "CrownTip", Vector3.new(0.3, 0.9, 0.5) * s * 0.6, ccf * CFrame.new(math.cos(a) * 0.8 * s * 0.8, 0.6 * s * 0.6, math.sin(a) * 0.8 * s * 0.8), GOLD, Enum.Material.Metal)
			end
			sparkles(root, GOLD, 16)
			local l = Instance.new("PointLight")
			l.Color = GOLD
			l.Range = 24
			l.Brightness = 2
			l.Parent = root
		end
	end
	-- Fluff 印は Part に つける（sparkles の 親は root なので 消さない）
	root:SetAttribute("Fluff", nil)
	m.PrimaryPart = root
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Boss", boss or false)
	m:SetAttribute("FloorY", legH + root.Size.Y / 2)
	-- 体力バー
	local bb = Instance.new("BillboardGui")
	bb.Name = "HP"
	bb.Size = UDim2.fromOffset(boss and 220 or 110, boss and 46 or 30)
	bb.StudsOffsetWorldSpace = Vector3.new(0, root.Size.Y / 2 + (boss and 8 or 3.2), 0)
	bb.MaxDistance = boss and 150 or 90
	bb.LightInfluence = 0
	bb.Enabled = boss == true -- ふだんは かくす（うった 動物だけ 画面が 出す）
	bb.Parent = root
	local nm = label(bb, def.name, UDim2.new(1, 0, 0.55, 0), UDim2.new(), boss and GOLD or CREAM)
	nm.Name = "Title"
	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.Size = UDim2.new(1, 0, 0.35, 0)
	bg.Position = UDim2.fromScale(0, 0.62)
	bg.BackgroundColor3 = Color3.fromRGB(50, 30, 30)
	bg.Parent = bb
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = bg
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = boss and GOLD or Color3.fromRGB(120, 230, 120)
	fill.Parent = bg
	local cc2 = Instance.new("UICorner")
	cc2.CornerRadius = UDim.new(1, 0)
	cc2.Parent = fill
	weldAll(m, root)
	root.Anchored = false
	root.CanCollide = false
	root.CanTouch = false
	return m
end

-- ================= 製品・ぬけがら =================
local function matFor(v)
	if v == "c" or v == "g" then
		return Enum.Material.Foil
	elseif v == "e" then
		return Enum.Material.Pebble
	end
	return Enum.Material.Leather
end
W.matFor = matFor

-- 製品の 見た目（原点に 作るので PivotTo で 置く）
function W.makeProduct(prod, rank, v, col)
	local m = Instance.new("Model")
	m.Name = "Product"
	local c = Cfg.lookColor(v, col)
	local mat = matFor(v)
	local stitch = v == "g" and Color3.fromRGB(255, 250, 220) or Color3.fromRGB(255, 236, 190)
	local smat = v == "g" and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local root
	if prod == "kc" then
		root = part(m, "Body", Vector3.new(1.5, 2.1, 0.5), CFrame.new(), c, mat)
		part(m, "Flap", Vector3.new(1.52, 0.7, 0.54), CFrame.new(0, 0.75, 0), c:Lerp(Color3.new(0, 0, 0), 0.15), mat)
		cyl(m, "Snap", 0.18, 0.1, CFrame.new(0, 0.6, -0.3) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, Enum.Material.Metal)
		cyl(m, "Ring", 0.45, 0.15, CFrame.new(0, 1.35, 0), GOLD, Enum.Material.Metal)
		part(m, "Stitch", Vector3.new(1.2, 0.06, 0.56), CFrame.new(0, -0.8, 0), stitch, smat)
	elseif prod == "wl" then
		root = part(m, "Body", Vector3.new(2.8, 2, 0.55), CFrame.new(), c, mat)
		part(m, "Flap", Vector3.new(2.82, 0.9, 0.6), CFrame.new(0, 0.6, -0.02), c:Lerp(Color3.new(0, 0, 0), 0.15), mat)
		cyl(m, "Snap", 0.22, 0.1, CFrame.new(0, 0.3, -0.33) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, Enum.Material.Metal)
		part(m, "StitchT", Vector3.new(2.5, 0.06, 0.62), CFrame.new(0, 0.95, 0), stitch, smat)
		part(m, "StitchB", Vector3.new(2.5, 0.06, 0.62), CFrame.new(0, -0.85, 0), stitch, smat)
	elseif prod == "lw" then
		root = part(m, "Body", Vector3.new(3.8, 1.9, 0.55), CFrame.new(), c, mat)
		part(m, "Flap", Vector3.new(3.82, 1.1, 0.6), CFrame.new(0, 0.42, -0.02), c:Lerp(Color3.new(0, 0, 0), 0.15), mat)
		part(m, "Clasp", Vector3.new(0.5, 0.4, 0.1), CFrame.new(0, -0.05, -0.33), GOLD, Enum.Material.Metal)
		for _, y in { 0.9, -0.85 } do
			part(m, "Stitch", Vector3.new(3.5, 0.06, 0.62), CFrame.new(0, y, 0), stitch, smat)
		end
		part(m, "Zip", Vector3.new(0.08, 1.6, 0.62), CFrame.new(1.7, 0, 0), GOLD, Enum.Material.Metal)
	else
		root = part(m, "Body", Vector3.new(3.4, 2.6, 1.4), CFrame.new(), c, mat)
		part(m, "Bottom", Vector3.new(3.5, 0.3, 1.5), CFrame.new(0, -1.3, 0), c:Lerp(Color3.new(0, 0, 0), 0.3), mat)
		part(m, "Flap", Vector3.new(3.42, 1.2, 1.44), CFrame.new(0, 0.75, 0), c:Lerp(Color3.new(0, 0, 0), 0.12), mat)
		part(m, "Buckle", Vector3.new(0.6, 0.5, 0.1), CFrame.new(0, 0.3, -0.76), GOLD, Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			part(m, "HandleUp", Vector3.new(0.25, 1.6, 0.25), CFrame.new(sx * 1, 2, 0) * CFrame.Angles(0, 0, sx * -0.35), c:Lerp(Color3.new(0, 0, 0), 0.25), mat)
			cyl(m, "Rivet", 0.15, 0.1, CFrame.new(sx * 1.1, 1.2, -0.72) * CFrame.Angles(math.pi / 2, 0, 0), GOLD, Enum.Material.Metal)
		end
		part(m, "HandleTop", Vector3.new(1.4, 0.25, 0.25), CFrame.new(0, 2.75, 0), c:Lerp(Color3.new(0, 0, 0), 0.25), mat)
		part(m, "Stitch", Vector3.new(3.1, 0.06, 1.46), CFrame.new(0, 0.12, 0), stitch, smat)
	end
	m.PrimaryPart = root
	if v == "c" then
		root.Reflectance = 0.25
	end
	if rank >= 3 then
		sparkles(root, Cfg.RANKS[rank].col, rank == 4 and 10 or 4)
	end
	if rank == 4 or v == "g" then
		local l = Instance.new("PointLight")
		l.Color = rank == 4 and GOLD or Color3.fromRGB(255, 230, 150)
		l.Range = 10
		l.Brightness = 1.6
		l.Parent = root
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CastShadow = false
		end
	end
	return m
end

-- 地面に 落ちる ぬけがらの 箱
-- 落ちる ぬけがら：ぺたんと ひろがった 毛皮（四つ足・頭・しっぽの 形）
function W.makeHideBox(v)
	local m = Instance.new("Model")
	m.Name = "Hide"
	local col = ({ n = Color3.fromRGB(214, 170, 120), e = Color3.fromRGB(120, 190, 110), c = Color3.fromRGB(200, 210, 240), g = Color3.fromRGB(255, 210, 80) })[v]
	local mat = v == "c" and Enum.Material.Foil or Enum.Material.Fabric
	local edge = col:Lerp(Color3.fromRGB(80, 50, 30), 0.45)
	local root = part(m, "Hide", Vector3.new(2.6, 0.3, 2), CFrame.new(), col, mat)
	-- ふちどり（下に 一回り 大きい 濃い色）
	part(m, "Edge", Vector3.new(2.8, 0.2, 2.2), CFrame.new(0, -0.06, 0), edge, mat)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local cf = CFrame.new(sx * 1.35, 0, sz * 0.95) * CFrame.Angles(0, sx * sz * math.rad(35), 0)
			part(m, "Leg", Vector3.new(1.1, 0.28, 0.6), cf, col, mat)
			part(m, "LegEdge", Vector3.new(1.25, 0.18, 0.75), cf * CFrame.new(0, -0.06, 0), edge, mat)
		end
	end
	part(m, "Head", Vector3.new(0.8, 0.28, 1.1), CFrame.new(1.55, 0, 0), col, mat)
	part(m, "HeadEdge", Vector3.new(0.95, 0.18, 1.25), CFrame.new(1.55, -0.06, 0), edge, mat)
	part(m, "Tail", Vector3.new(0.8, 0.24, 0.3), CFrame.new(-1.65, 0, 0) * CFrame.Angles(0, math.rad(20), 0), edge, mat)
	-- ふわふわの 毛の かたまり
	local fur = v == "g" and GOLD or CREAM
	ball(m, "Puff", 0.8, CFrame.new(0.4, 0.25, 0.3), fur, Enum.Material.Fabric)
	ball(m, "Puff", 0.6, CFrame.new(-0.5, 0.22, -0.35), fur, Enum.Material.Fabric)
	ball(m, "Puff", 0.5, CFrame.new(-0.2, 0.2, 0.55), fur, Enum.Material.Fabric)
	m.PrimaryPart = root
	if v ~= "n" then
		sparkles(root, col, 8)
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = 10
		l.Parent = root
	end
	weldAll(m, root)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
	root.CanCollide = true
	root.Anchored = false
	return m
end

-- ================= 武器（銃ごとに 見た目が ちがう） =================
-- 変異：ふわふわの 毛が 光る・ふちどり・キラキラ
function W.mutate(m, mut, name)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Fluff") then
			d.Color = mut.col
			if mut.k == "crystal" then
				d.Material = Enum.Material.Glass
				d.Transparency = 0.2
				d.Reflectance = 0.3
			elseif mut.k == "shadow" then
				d.Color = Color3.fromRGB(70, 30, 120)
				d.Material = Enum.Material.Neon
			else
				d.Material = Enum.Material.Neon
			end
		end
	end
	local root = m.PrimaryPart
	local hl = Instance.new("Highlight")
	hl.FillTransparency = 0.85
	hl.FillColor = mut.col
	hl.OutlineColor = mut.col
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	sparkles(root, mut.col, 14)
	local l = Instance.new("PointLight")
	l.Color = mut.col
	l.Range = 14
	l.Brightness = 1.6
	l.Parent = root
	local bb = root:FindFirstChild("HP")
	local tl = bb and bb:FindFirstChild("Title")
	if tl then
		tl.Text = "✨" .. mut.name .. " " .. name
		tl.TextColor3 = mut.col
	end
	m:SetAttribute("Mutant", mut.k)
end

-- 図鑑の 見本（画面の ViewportFrame で 回して 見せる）
function W.buildDexModels()
	local f = Instance.new("Folder")
	f.Name = "DexModels"
	for _, k in Cfg.DEX_ORDER do
		local m = W.makeCreature(k == "boss" and "moo" or k, k == "boss")
		m.Name = k
		for _, d in m:GetDescendants() do
			if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		m:PivotTo(CFrame.new())
		m.Parent = f
	end
	-- 製品図鑑の 見本（P_製品）
	for _, pr in Cfg.PRODUCTS do
		local m = W.makeProduct(pr.k, 1, "n", "br")
		m.Name = "P_" .. pr.k
		for _, d in m:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("WeldConstraint") or d:IsA("BillboardGui") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		m:PivotTo(CFrame.new())
		m.Parent = f
	end
	f.Parent = RS
	return f
end

local GUN_LOOK = {
	fluff = function(gp, c)
		gp("Body", Vector3.new(0.9, 0.9, 2.4), CFrame.new(0, 0.7, -0.7), c)
		gp("Tank", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 1.45, -0.5), Color3.fromRGB(180, 230, 255), Enum.PartType.Ball, Enum.Material.Glass)
		gp("Barrel", Vector3.new(1.2, 0.6, 0.6), CFrame.new(0, 0.7, -2.3) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(250, 250, 250), Enum.PartType.Cylinder)
		gp("Puff", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 0.7, -2.95), CREAM, Enum.PartType.Ball, Enum.Material.Fabric)
		return -3.3
	end,
	bubble = function(gp, c)
		gp("Body", Vector3.new(1, 1, 2.2), CFrame.new(0, 0.75, -0.6), c)
		gp("BodyTop", Vector3.new(1.05, 0.3, 2.25), CFrame.new(0, 1.3, -0.6), Color3.fromRGB(250, 250, 255))
		gp("Tank", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.9, -0.3), Color3.fromRGB(170, 230, 255), Enum.PartType.Ball, Enum.Material.Glass).Transparency = 0.35
		gp("TankCap", Vector3.new(0.3, 0.6, 0.6), CFrame.new(0, 2.6, -0.3) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(250, 250, 255), Enum.PartType.Cylinder)
		gp("Barrel", Vector3.new(1.2, 0.7, 0.7), CFrame.new(0, 0.75, -2.2) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(250, 250, 255), Enum.PartType.Cylinder)
		gp("Bell", Vector3.new(0.35, 1.3, 1.3), CFrame.new(0, 0.75, -2.85) * CFrame.Angles(0, math.pi / 2, 0), c, Enum.PartType.Cylinder)
		for i, o in { Vector3.new(0.5, 1.2, -3.1), Vector3.new(-0.4, 1.5, -2.9), Vector3.new(0.2, 1.7, -3.3) } do
			gp("Bub" .. i, Vector3.new(0.35, 0.35, 0.35) * (1 + i * 0.2), CFrame.new(o), Color3.fromRGB(220, 245, 255), Enum.PartType.Ball, Enum.Material.Glass).Transparency = 0.3
		end
		return -3
	end,
	twin = function(gp, c)
		gp("Body", Vector3.new(1.4, 0.9, 2.3), CFrame.new(0, 0.7, -0.6), c)
		gp("Stripe", Vector3.new(1.45, 0.22, 2.32), CFrame.new(0, 0.85, -0.6), Color3.fromRGB(255, 160, 60))
		for _, sx in { -1, 1 } do
			gp("Barrel", Vector3.new(1.8, 0.5, 0.5), CFrame.new(sx * 0.4, 0.7, -2.4) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(250, 250, 250), Enum.PartType.Cylinder)
			gp("Ring", Vector3.new(0.2, 0.62, 0.62), CFrame.new(sx * 0.4, 0.7, -3.25) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 160, 60), Enum.PartType.Cylinder)
		end
		gp("Drum", Vector3.new(0.9, 1, 1), CFrame.new(0, 1.35, -0.4) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(250, 250, 250), Enum.PartType.Cylinder)
		gp("Puff", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 1.9, -0.4), CREAM, Enum.PartType.Ball, Enum.Material.Fabric)
		return -3.4
	end,
	net = function(gp, c)
		gp("Body", Vector3.new(0.7, 0.8, 2.6), CFrame.new(0, 0.7, -0.5), Color3.fromRGB(150, 100, 60), nil, Enum.Material.Wood)
		gp("Stock", Vector3.new(0.6, 1, 1.4), CFrame.new(0, 0.5, 1.2), Color3.fromRGB(150, 100, 60), nil, Enum.Material.Wood)
		gp("Barrel", Vector3.new(3.4, 0.38, 0.38), CFrame.new(0, 0.8, -3.2) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(60, 60, 70), Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Scope", Vector3.new(1.6, 0.45, 0.45), CFrame.new(0, 1.45, -0.8) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(40, 40, 50), Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Lens", Vector3.new(0.06, 0.4, 0.4), CFrame.new(0, 1.45, -1.62) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(120, 220, 255), Enum.PartType.Cylinder, Enum.Material.Neon)
		for _, z in { -0.5, -1.1 } do
			gp("Mount", Vector3.new(0.15, 0.4, 0.15), CFrame.new(0, 1.2, z), Color3.fromRGB(40, 40, 50), nil, Enum.Material.Metal)
		end
		gp("Net", Vector3.new(0.9, 1, 1), CFrame.new(0, 0.8, -5.2) * CFrame.Angles(0, math.pi / 2, 0), c, Enum.PartType.Cylinder, Enum.Material.Fabric)
		return -5.7
	end,
	cannon = function(gp, c)
		gp("Body", Vector3.new(2.4, 1.5, 1.5), CFrame.new(0, 1, -1.2) * CFrame.Angles(0, math.pi / 2, 0), c, Enum.PartType.Cylinder)
		gp("Muzzle", Vector3.new(0.4, 1.8, 1.8), CFrame.new(0, 1, -2.5) * CFrame.Angles(0, math.pi / 2, 0), GOLD, Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Back", Vector3.new(0.3, 1.6, 1.6), CFrame.new(0, 1, 0.05) * CFrame.Angles(0, math.pi / 2, 0), GOLD, Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Ammo", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1, -2.75), Color3.fromRGB(255, 220, 245), Enum.PartType.Ball, Enum.Material.Fabric)
		for _, sx in { -1, 1 } do
			gp("Band", Vector3.new(0.25, 1.56, 1.56), CFrame.new(0, 1, -0.6 + sx * 0.5) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(255, 240, 255), Enum.PartType.Cylinder)
		end
		return -3.2
	end,
	rainbow = function(gp, c)
		gp("Body", Vector3.new(1.3, 1.2, 2.2), CFrame.new(0, 0.85, -0.5), Color3.fromRGB(250, 250, 255))
		local RB = { Color3.fromRGB(255, 90, 110), Color3.fromRGB(255, 210, 70), Color3.fromRGB(90, 200, 255) }
		for i = 1, 3 do
			local a = (i - 1) / 3 * math.pi * 2
			local x, y = math.cos(a) * 0.38, 0.95 + math.sin(a) * 0.38
			gp("Barrel" .. i, Vector3.new(1.8, 0.42, 0.42), CFrame.new(x, y, -2.4) * CFrame.Angles(0, math.pi / 2, 0), RB[i], Enum.PartType.Cylinder, Enum.Material.Neon)
		end
		gp("Ring", Vector3.new(0.25, 1.5, 1.5), CFrame.new(0, 0.95, -1.6) * CFrame.Angles(0, math.pi / 2, 0), c, Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Gem", Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 1.6, -0.4) * CFrame.Angles(0.6, 0.6, 0), Color3.fromRGB(255, 120, 220), nil, Enum.Material.Neon)
		return -3.4
	end,
	star = function(gp, c)
		gp("Body", Vector3.new(1.3, 1.2, 2.6), CFrame.new(0, 0.85, -0.7), c, nil, Enum.Material.Foil)
		gp("Fin", Vector3.new(0.2, 1, 1.4), CFrame.new(0, 1.7, -0.2), Color3.fromRGB(255, 110, 160))
		gp("Barrel", Vector3.new(1.6, 0.7, 0.7), CFrame.new(0, 0.85, -2.6) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(250, 245, 255), Enum.PartType.Cylinder, Enum.Material.Metal)
		gp("Core", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 0.85, -3.55), Color3.fromRGB(255, 240, 150), Enum.PartType.Ball, Enum.Material.Neon)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			gp("Spike" .. i, Vector3.new(0.3, 0.9, 0.3), CFrame.new(0, 0.85, -3.55) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.6, 0), Color3.fromRGB(255, 220, 80), nil, Enum.Material.Neon)
		end
		return -3.9
	end,
}

function W.makeGun(key)
	local g = Cfg.GUN[key] or Cfg.GUNS[1]
	local col = g.col
	local tool = Instance.new("Tool")
	tool.Name = g.name
	tool:SetAttribute("LFGun", g.k)
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = g.name .. "：クリック／タップで もふもふを うつ"
	tool.TextureId = Img["gun_" .. g.k] or Img.icGun or "" -- 下の 持ちものバーに 絵を 出す
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = Vector3.new(0.6, 1.2, 0.7)
	h.Color = col:Lerp(Color3.new(0, 0, 0), 0.3)
	h.Material = Enum.Material.SmoothPlastic
	h.CanCollide = false
	h.Parent = tool
	local function gp(name, size, off, c, shape, mat)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = h.CFrame * off
		p.Color = c
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		local w = Instance.new("WeldConstraint")
		w.Part0 = h
		w.Part1 = p
		w.Parent = p
		p.Parent = tool
		return p
	end
	gp("Trig", Vector3.new(0.2, 0.4, 0.2), CFrame.new(0, 0.15, -0.35), GOLD)
	local tipZ = (GUN_LOOK[g.k] or GUN_LOOK.fluff)(gp, col)
	if g.k == "star" or g.k == "rainbow" then
		sparkles(tool:FindFirstChild("Body"), col, 4)
	end
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0.8, tipZ)
	tip.Parent = h
	-- 手の 持ち位置の 向き＝ハンドルの 向き。銃口（-Z）が そのまま 前を 向く
	tool.Grip = CFrame.new(0, -0.2, 0.1)
	return tool
end

return W
