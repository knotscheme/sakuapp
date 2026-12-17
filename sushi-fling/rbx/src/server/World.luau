--!strict
-- 町を部品で組む（道・屋台・かさ・お客さん・きょりの看板・ランキングの板）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("Cfg"))
local IMG = require(RS:WaitForChild("Shared"):WaitForChild("Img"))

local M = {}
local YELLOW = Color3.fromRGB(255, 210, 40)
local root: Folder
local boardTxt: TextLabel? = nil
local top: { { n: string, v: number } } = {}
local srvBest: { [number]: { n: string, v: number } } = {}
local names: { [number]: string } = {}

local function part(size: Vector3, cf: CFrame, color: Color3, parent: Instance?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent or root
	return p
end

-- 決まった乱数（毎回同じ町になる）
local function rnd(i: number, k: number): number
	local v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
	return v - math.floor(v)
end

local function label(p: BasePart, face: Enum.NormalId, text: string, size: number, col: Color3?, bg: Color3?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.CanvasSize = Vector2.new(200, 100)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.LightInfluence = 0
	sg.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = if bg then 0 else 1
	l.BackgroundColor3 = bg or Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBlack
	l.TextSize = size
	l.TextColor3 = col or Color3.new(0.1, 0.1, 0.1)
	l.Text = text
	l.Parent = sg
end

local function buildShop()
	local f = Instance.new("Folder")
	f.Name = "Shop"
	f.Parent = root
	local wood = Color3.fromRGB(196, 150, 100)
	-- カウンター
	part(Vector3.new(5, 4, 9), CFrame.new(-2.5, 2, 0), wood, f)
	part(Vector3.new(5.4, 0.4, 9.4), CFrame.new(-2.5, 4.2, 0), Color3.fromRGB(230, 200, 160), f)
	-- 柱と屋根
	for _, z in { -4.3, 4.3 } do
		part(Vector3.new(0.6, 10, 0.6), CFrame.new(-4.7, 5, z), wood, f)
		part(Vector3.new(0.6, 10, 0.6), CFrame.new(-0.3, 5, z), wood, f)
	end
	part(Vector3.new(7, 0.6, 10.6), CFrame.new(-2.5, 10.2, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color3.fromRGB(200, 50, 50), f)
	-- のれん（3枚）
	for i = -1, 1 do
		local n = part(Vector3.new(0.15, 2.4, 2.6), CFrame.new(-0.2, 8.6, i * 2.9), Color3.fromRGB(30, 50, 110), f)
		if i == 0 then
			label(n, Enum.NormalId.Right, "寿司", 60, Color3.new(1, 1, 1))
		end
	end
	-- 看板
	local sign = part(Vector3.new(0.4, 2.6, 8), CFrame.new(-2.5, 11.8, 0), Color3.fromRGB(250, 240, 220), f)
	label(sign, Enum.NormalId.Right, "すし屋 とばし", 46)
	label(sign, Enum.NormalId.Left, "すし屋 とばし", 46)
	-- 皿の上の寿司（かざり）
	for i = -1, 1 do
		part(Vector3.new(0.15, 1.6, 1.6), CFrame.new(-1.6, 4.45, i * 2.4) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), f, Enum.PartType.Cylinder)
		part(Vector3.new(1.1, 0.6, 0.7), CFrame.new(-1.6, 4.8, i * 2.4), Color3.fromRGB(250, 250, 245), f)
		part(Vector3.new(1.3, 0.25, 0.8), CFrame.new(-1.6, 5.2, i * 2.4), if i == 0 then Color3.fromRGB(250, 140, 90) else Color3.fromRGB(210, 40, 60), f)
	end
	-- スポーン
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = Vector3.new(8, 1, 8)
	sp.CFrame = CFrame.new(-12, 0.5, 10)
	sp.Color = Color3.fromRGB(240, 220, 180)
	sp.Material = Enum.Material.SmoothPlastic
	sp.Neutral = true
	sp.Duration = 0
	sp.Parent = f
	-- 足場（スポーンのまわり）
	local floor = part(Vector3.new(60, 1, 60), CFrame.new(-20, -0.5, 0), Color3.fromRGB(225, 205, 170), f)
	floor.CanCollide = true
	-- 素材（木・瓦・石だたみ）
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local c = d.Color
			if c == wood or c == Color3.fromRGB(230, 200, 160) then
				d.CastShadow = true
			elseif c == Color3.fromRGB(200, 50, 50) then
				d.CastShadow = true
			elseif c == Color3.fromRGB(30, 50, 110) then
			end
		end
	end
	floor.Color = Color3.fromRGB(235, 222, 195)
	-- 囲い：道や町には入れない（見えない壁＋木のさく）
	for _, w in { { Vector3.new(1, 30, 62), CFrame.new(5.5, 15, 0) }, { Vector3.new(1, 30, 62), CFrame.new(-50.5, 15, 0) }, { Vector3.new(58, 30, 1), CFrame.new(-22, 15, 30.5) }, { Vector3.new(58, 30, 1), CFrame.new(-22, 15, -30.5) } } do
		local wall = part(w[1], w[2], Color3.new(1, 1, 1), f)
		wall.Transparency = 1
		wall.CanCollide = true
	end
	local fence = Color3.fromRGB(170, 120, 75)
	for z = -29, 29, 4 do
		if math.abs(z) > 5 then
			part(Vector3.new(0.6, 3, 0.6), CFrame.new(5.5, 1.5, z), fence, f)
		end
	end
	for _, z in { -17.5, 17.5 } do
		part(Vector3.new(0.3, 0.4, 24), CFrame.new(5.5, 2.4, z), fence, f)
		part(Vector3.new(0.3, 0.4, 24), CFrame.new(5.5, 1.3, z), fence, f)
	end
	for x = -48, 4, 4 do
		for _, z in { -30.5, 30.5 } do
			part(Vector3.new(0.6, 3, 0.6), CFrame.new(x, 1.5, z), fence, f)
		end
	end
	for _, z in { -30.5, 30.5 } do
		part(Vector3.new(54, 0.4, 0.3), CFrame.new(-22, 2.4, z), fence, f)
	end
end

local M_ = Enum.Material
local XS = Cfg.XS
local function mat(p: BasePart, m: Enum.Material, shadow: boolean?): BasePart
	-- 明るい低ポリ風：光る物以外はつるっとした単色
	p.Material = if m == M_.Neon or m == M_.ForceField then m else M_.SmoothPlastic
	if shadow then
		p.CastShadow = true
	end
	return p
end

local function buildGround()
	local f = Instance.new("Folder")
	f.Name = "Ground"
	f.Parent = root
	local endX = 3400 * XS
	local gm = { M_.Grass, M_.Cobblestone, M_.Concrete, M_.Grass, M_.SmoothPlastic, M_.Slate }
	local rm = { M_.Asphalt, M_.Asphalt, M_.Asphalt, M_.Ground, M_.Glass, M_.Slate }
	local rc = { Color3.fromRGB(232, 218, 190), Color3.fromRGB(232, 218, 190), Color3.fromRGB(165, 165, 170), Color3.fromRGB(150, 115, 80), Color3.fromRGB(230, 236, 255), Color3.fromRGB(150, 150, 145) }
	for i, a in Cfg.AREAS do
		local x0 = if i == 1 then 10 else a.x
		local x1 = if Cfg.AREAS[i + 1] then Cfg.AREAS[i + 1].x else endX
		local cx = (x0 + x1) / 2
		if a.name == "港" then
			-- 道のまわりだけ岸壁、両側は本物の水
			mat(part(Vector3.new(x1 - x0, 6, 40), CFrame.new(cx, -3, 0), a.ground, f), M_.Concrete).CanCollide = true
			for _, z in { -20.5, 20.5 } do
				mat(part(Vector3.new(x1 - x0, 1, 1), CFrame.new(cx, 0.4, z), Color3.fromRGB(230, 225, 215), f), M_.Concrete)
			end
			workspace.Terrain:FillBlock(CFrame.new(cx, -5, 0), Vector3.new(x1 - x0 + 40, 9, 600), M_.Water)
		else
			local g = mat(part(Vector3.new(x1 - x0, 1, 600), CFrame.new(cx, -0.5, 0), a.ground, f), gm[i])
			g.CanCollide = true
		end
		-- 道（エリアごとに素材をかえる）
		mat(part(Vector3.new(x1 - x0, 0.2, 16), CFrame.new(cx, 0.05, 0), rc[i], f), rm[i]).CanCollide = true
		if i <= 3 then
			-- 石の歩道
			for _, z in { -11, 11 } do
				mat(part(Vector3.new(x1 - x0, 0.35, 6), CFrame.new(cx, 0.12, z), Color3.fromRGB(242, 236, 222), f), M_.Slate)
			end
		end
	end
	workspace.Terrain.WaterColor = Color3.fromRGB(40, 140, 190)
	workspace.Terrain.WaterTransparency = 0.6
	workspace.Terrain.WaterWaveSize = 0.3
	workspace.Terrain.WaterReflectance = 0.6
	for x = 12, 900 * XS, 14 do
		part(Vector3.new(5, 0.22, 0.5), CFrame.new(x, 0.08, 0), Color3.fromRGB(245, 245, 235), f)
	end
	-- きょりの看板（50m ごと）
	for x = 100, endX, 100 do
		mat(part(Vector3.new(0.4, 4, 0.4), CFrame.new(x, 2, -9.5), Color3.fromRGB(110, 80, 55), f), M_.Wood)
		local b = mat(part(Vector3.new(0.3, 1.8, 4), CFrame.new(x, 4.6, -9.5), if x % 1000 == 0 then Color3.fromRGB(255, 210, 40) else Color3.fromRGB(245, 235, 215), f), M_.Wood)
		label(b, Enum.NormalId.Right, x .. "m", 70)
		label(b, Enum.NormalId.Left, x .. "m", 70)
	end
end

-- ===== 和風の家（町家）=====
local SIGNS = { "寿司", "団子", "茶", "うどん", "そば", "天ぷら", "和菓子", "おにぎり", "たい焼き", "みそ", "せんべい", "甘味" }
local NOREN = { Color3.fromRGB(40, 55, 110), Color3.fromRGB(170, 40, 40), Color3.fromRGB(200, 150, 50), Color3.fromRGB(60, 110, 70), Color3.fromRGB(110, 60, 120) }
local ROOF = Color3.fromRGB(62, 66, 80)
local WOOD = Color3.fromRGB(98, 66, 44)
local WOOD2 = Color3.fromRGB(140, 95, 60)

-- 屋根（切妻）：中心 c、幅 w（x）、奥行 d（z）、ふもとの高さ y
local function roof(f: Instance, cx: number, cz: number, y: number, w: number, d: number, col: Color3?)
	local rise = d * 0.28
	local ang = math.atan2(rise, d / 2)
	local len = math.sqrt((d / 2) ^ 2 + rise ^ 2) + 1.2
	for _, sd in { -1, 1 } do
		local cf = CFrame.new(cx, y + rise / 2, cz + sd * d / 4) * CFrame.Angles(sd * ang, 0, 0)
		mat(part(Vector3.new(w + 1.4, 0.6, len), cf, col or ROOF, f), M_.ClayRoofTiles, true)
	end
	mat(part(Vector3.new(w + 1.6, 0.7, 0.7), CFrame.new(cx, y + rise + 0.2, cz), Color3.fromRGB(45, 48, 58), f), M_.Slate)
end

local function chochin(f: Instance, pos: Vector3, col: Color3?)
	local c = col or Color3.fromRGB(235, 70, 50)
	mat(part(Vector3.new(1.7, 1.3, 1.3), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), c, f, Enum.PartType.Cylinder), M_.Neon)
	part(Vector3.new(0.25, 1.0, 1.0), CFrame.new(pos + Vector3.new(0, 0.95, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 30), f, Enum.PartType.Cylinder)
	part(Vector3.new(0.25, 1.0, 1.0), CFrame.new(pos + Vector3.new(0, -0.95, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 30, 30), f, Enum.PartType.Cylinder)
end

local function machiya(f: Instance, x: number, side: number, w: number, two: boolean, i: number)
	local d = 12
	local zf = side * 40 -- 道に向いた正面
	local zc = zf + side * d / 2
	local inward = -side -- 道の方向
	local h1 = 7
	local h2 = if two then 6 else 0
	-- 1 階（木）
	mat(part(Vector3.new(w, h1, d), CFrame.new(x, h1 / 2, zc), WOOD, f), M_.WoodPlanks, true)
	-- 格子
	local n = math.floor(w * 0.35 / 0.7)
	for k = 0, n do
		mat(part(Vector3.new(0.22, h1 - 2, 0.25), CFrame.new(x - w * 0.42 + k * 0.7, (h1 - 2) / 2 + 0.6, zf + inward * 0.2), WOOD2, f), M_.Wood)
	end
	-- 入口とのれん
	local dx = x + w * 0.22
	part(Vector3.new(w * 0.34, h1 - 1.8, 0.1), CFrame.new(dx, (h1 - 1.8) / 2, zf + inward * 0.06), Color3.fromRGB(30, 22, 18), f)
	local nc = NOREN[(i % #NOREN) + 1]
	for k = -1, 1 do
		mat(part(Vector3.new(w * 0.1, 2, 0.08), CFrame.new(dx + k * w * 0.11, h1 - 2.4, zf + inward * 0.25), nc, f), M_.Fabric)
	end
	-- 1 階のひさし
	local ang = math.rad(18)
	mat(part(Vector3.new(w + 0.8, 0.4, 3.2), CFrame.new(x, h1 + 0.2, zf + inward * 1.4) * CFrame.Angles(inward * ang, 0, 0), ROOF, f), M_.ClayRoofTiles, true)
	-- ちょうちん
	chochin(f, Vector3.new(dx - w * 0.3, h1 - 1.4, zf + inward * 1.6))
	if two then
		-- 2 階（しっくい）
		mat(part(Vector3.new(w - 0.6, h2, d - 1), CFrame.new(x, h1 + h2 / 2, zc + side * 0.5), Color3.fromRGB(238, 228, 205), f), M_.SmoothPlastic, true)
		-- 2 階のまど（格子）
		part(Vector3.new(w * 0.5, h2 * 0.42, 0.15), CFrame.new(x, h1 + h2 * 0.5, zf + side * 0.5 + inward * 0.05), Color3.fromRGB(70, 50, 35), f)
		for k = 0, 4 do
			mat(part(Vector3.new(0.18, h2 * 0.42, 0.22), CFrame.new(x - w * 0.22 + k * w * 0.11, h1 + h2 * 0.5, zf + side * 0.5 + inward * 0.12), WOOD2, f), M_.Wood)
		end
		-- 看板
		local sg = mat(part(Vector3.new(w * 0.55, 1.6, 0.3), CFrame.new(x, h1 + 1.3, zf + inward * 0.3), Color3.fromRGB(60, 40, 28), f), M_.Wood)
		label(sg, if side < 0 then Enum.NormalId.Back else Enum.NormalId.Front, SIGNS[(i % #SIGNS) + 1], 64, Color3.fromRGB(255, 235, 190))
		roof(f, x, zc + side * 0.5, h1 + h2, w - 0.6, d - 1)
	else
		roof(f, x, zc, h1, w, d)
	end
end

-- 松・桜（低ポリ：角ばったブロックを回して重ねる）
local function blob(f: Instance, pos: Vector3, sz: Vector3, col: Color3, seed: number)
	local r = CFrame.Angles(rnd(seed, 1) * 1.2, rnd(seed, 2) * 6.3, rnd(seed, 3) * 1.2)
	mat(part(sz, CFrame.new(pos) * r, col, f), M_.SmoothPlastic, true)
end
local function tree(f: Instance, pos: Vector3, h: number, kind: string)
	local seed = math.floor(pos.X * 7 + pos.Z * 13)
	local lean = (rnd(seed, 4) - 0.5) * 0.3
	local trunk = part(Vector3.new(1.1, h * 0.6, 1.1), CFrame.new(pos + Vector3.new(0, h * 0.3, 0)) * CFrame.Angles(0, 0, lean), Color3.fromRGB(120, 78, 50), f)
	mat(trunk, M_.SmoothPlastic, true)
	local top = pos + Vector3.new(-math.sin(lean) * h * 0.6, h * 0.6, 0)
	if kind == "sakura" then
		local c1, c2 = Color3.fromRGB(255, 170, 200), Color3.fromRGB(250, 140, 180)
		for k = 1, 6 do
			local o = Vector3.new((rnd(seed, k + 10) - 0.5) * h * 0.55, (rnd(seed, k + 20) - 0.3) * h * 0.3, (rnd(seed, k + 30) - 0.5) * h * 0.55)
			local s0 = h * (0.3 + rnd(seed, k + 40) * 0.15)
			blob(f, top + o, Vector3.new(s0, s0 * 0.8, s0), if k % 2 == 0 then c1 else c2, seed + k)
		end
	else
		-- 松：平たい葉のかたまりを段に
		local g1, g2 = Color3.fromRGB(60, 150, 70), Color3.fromRGB(45, 125, 60)
		for k = 0, 2 do
			local w = h * (0.55 - k * 0.12)
			local o = Vector3.new((rnd(seed, k + 50) - 0.5) * h * 0.3, -h * 0.12 + k * h * 0.16, (rnd(seed, k + 60) - 0.5) * h * 0.3)
			local cf = CFrame.new(top + o) * CFrame.Angles(0, rnd(seed, k + 70) * 6.3, (rnd(seed, k + 80) - 0.5) * 0.25)
			mat(part(Vector3.new(w, h * 0.09, w * 0.8), cf, if k % 2 == 0 then g1 else g2, f), M_.SmoothPlastic, true)
		end
	end
end

-- 低ポリの岩（灰色に こけの緑）
local function rock(f: Instance, pos: Vector3, s0: number, seed: number)
	blob(f, pos + Vector3.new(0, s0 * 0.25, 0), Vector3.new(s0, s0 * 0.6, s0 * 0.8), Color3.fromRGB(165, 165, 160), seed)
	local r = CFrame.Angles(0, rnd(seed, 2) * 6.3, 0)
	mat(part(Vector3.new(s0 * 0.75, s0 * 0.15, s0 * 0.6), CFrame.new(pos + Vector3.new(0, s0 * 0.52, 0)) * r * CFrame.Angles(0.15, 0, 0.1), Color3.fromRGB(110, 190, 80), f), M_.SmoothPlastic)
end

-- 石どうろう
local function tourou(f: Instance, pos: Vector3)
	local st = Color3.fromRGB(175, 172, 165)
	mat(part(Vector3.new(1.4, 2.4, 1.4), CFrame.new(pos + Vector3.new(0, 1.2, 0)), st, f), M_.Slate)
	mat(part(Vector3.new(1.6, 1.3, 1.6), CFrame.new(pos + Vector3.new(0, 3.05, 0)), Color3.fromRGB(255, 225, 150), f), M_.Neon)
	mat(part(Vector3.new(2.6, 0.6, 2.6), CFrame.new(pos + Vector3.new(0, 4, 0)), st, f), M_.Slate, true)
	mat(part(Vector3.new(0.8, 0.6, 0.8), CFrame.new(pos + Vector3.new(0, 4.6, 0)), st, f), M_.Slate)
end

-- 五重塔・お城など（何段も重ねる）
local function tower(f: Instance, pos: Vector3, base: number, floors: number, wall: Color3, roofCol: Color3, fh: number)
	for k = 0, floors - 1 do
		local w = base * (1 - k * 0.12)
		local y = pos.Y + k * fh
		mat(part(Vector3.new(w * 0.78, fh, w * 0.78), CFrame.new(pos.X, y + fh / 2, pos.Z), wall, f), M_.WoodPlanks, true)
		mat(part(Vector3.new(w * 1.15, 0.8, w * 1.15), CFrame.new(pos.X, y + fh - 0.2, pos.Z), roofCol, f), M_.Slate, true)
	end
	local top = pos.Y + floors * fh
	mat(part(Vector3.new(0.6, fh * 1.4, 0.6), CFrame.new(pos.X, top + fh * 0.7, pos.Z), Color3.fromRGB(210, 170, 60), f), M_.Metal)
end

local function buildSides()
	local f = Instance.new("Folder")
	f.Name = "Sides"
	f.Parent = root
	local i = 0
	-- 店の前〜商店街：町家がならぶ
	for side = -1, 1, 2 do
		local x = 18
		while x < 445 * XS do
			i += 1
			local w = 11 + math.floor(rnd(i, 2) * 5)
			local inStreet = x >= 150 * XS
			if not inStreet and rnd(i, 7) < 0.35 then
				-- 店の前はところどころ 庭（松と石どうろう）
				tree(f, Vector3.new(x + w / 2, 0, side * 46), 10 + rnd(i, 3) * 5, "pine")
				tourou(f, Vector3.new(x + w / 2 + 3, 0, side * 41))
			else
				machiya(f, x + w / 2, side, w, inStreet or rnd(i, 3) < 0.4, i)
			end
			x += w + 0.4
		end
	end
	-- 家のうしろに桜と松、草地に岩（明るい低ポリの庭）
	for x = 20, 440 * XS, 22 do
		local k = math.floor(x)
		for side = -1, 1, 2 do
			tree(f, Vector3.new(x + rnd(k, side + 3) * 10, 0, side * (60 + rnd(k, side + 5) * 14)), 13 + rnd(k, 6) * 7, if rnd(k, side + 8) < 0.6 then "sakura" else "pine")
		end
		if rnd(k, 11) < 0.5 then
			rock(f, Vector3.new(x + 6, 0, -(54 + rnd(k, 12) * 6)), 3 + rnd(k, 13) * 3, k)
		end
	end
	for k = 1, 8 do
		rock(f, Vector3.new((950 + k * 60) * XS, 0, -(28 + rnd(k, 14) * 30)), 4 + rnd(k, 15) * 5, k + 900)
	end
	-- 道の奥がわ（カメラに映る側）に石どうろうの街灯
	for x = 30, 440 * XS, 28 do
		tourou(f, Vector3.new(x, 0.3, -15))
	end
	-- 商店街の入口アーチ
	for _, z in { -16, 16 } do
		mat(part(Vector3.new(1.2, 20, 1.2), CFrame.new(165 * XS, 10, z), Color3.fromRGB(60, 45, 35), f), M_.Wood)
	end
	local arch = mat(part(Vector3.new(2, 3.2, 34), CFrame.new(165 * XS, 19, 0), Color3.fromRGB(180, 40, 40), f), M_.Wood, true)
	label(arch, Enum.NormalId.Left, "すし通り商店街", 40, Color3.fromRGB(255, 230, 150))
	label(arch, Enum.NormalId.Right, "すし通り商店街", 40, Color3.fromRGB(255, 230, 150))
	for z = -14, 14, 4 do
		chochin(f, Vector3.new(165 * XS, 16.6, z), Color3.fromRGB(250, 220, 120))
	end

	-- 港：灯台・大きな船・倉庫・木箱・カモメの止まるくい
	for x = 460 * XS, 890 * XS, 18 do
		i += 1
		for side = -1, 1, 2 do
			if rnd(i, side + 3) < 0.5 then
				mat(part(Vector3.new(3, 3, 3), CFrame.new(x, 1.5, side * 16), Color3.fromRGB(170, 120, 70), f), M_.WoodPlanks, true)
			else
				mat(part(Vector3.new(0.8, 3, 0.8), CFrame.new(x, 1.5, side * 19.5), Color3.fromRGB(90, 70, 50), f), M_.Wood)
			end
		end
	end
	-- 灯台（白と赤）
	local lh = Vector3.new(640 * XS, 0, -90)
	mat(part(Vector3.new(30, 6, 30), CFrame.new(lh + Vector3.new(0, 1, 0)), Color3.fromRGB(150, 145, 135), f), M_.Rock, true)
	for k = 0, 7 do
		local c = if k % 2 == 0 then Color3.fromRGB(245, 245, 240) else Color3.fromRGB(215, 55, 50)
		local w = 10 - k * 0.6
		mat(part(Vector3.new(5, w, w), CFrame.new(lh + Vector3.new(0, 6.5 + k * 5, 0)) * CFrame.Angles(0, 0, math.rad(90)), c, f, Enum.PartType.Cylinder), M_.SmoothPlastic, true)
	end
	mat(part(Vector3.new(4, 5, 5), CFrame.new(lh + Vector3.new(0, 46.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 240, 170), f, Enum.PartType.Cylinder), M_.Neon)
	mat(part(Vector3.new(7, 2, 7), CFrame.new(lh + Vector3.new(0, 50, 0)), Color3.fromRGB(215, 55, 50), f), M_.SmoothPlastic)
	-- 大きな船
	local sp = Vector3.new(790 * XS, 0, -75)
	mat(part(Vector3.new(60, 8, 14), CFrame.new(sp + Vector3.new(0, 2, 0)), Color3.fromRGB(240, 240, 240), f), M_.SmoothPlastic, true)
	mat(part(Vector3.new(60.2, 2, 14.2), CFrame.new(sp + Vector3.new(0, -1, 0)), Color3.fromRGB(190, 50, 45), f), M_.SmoothPlastic)
	mat(part(Vector3.new(18, 8, 10), CFrame.new(sp + Vector3.new(10, 10, 0)), Color3.fromRGB(250, 250, 250), f), M_.SmoothPlastic, true)
	mat(part(Vector3.new(16, 1.5, 10.2), CFrame.new(sp + Vector3.new(10, 9, 0)), Color3.fromRGB(60, 120, 180), f), M_.Glass)
	mat(part(Vector3.new(4, 9, 4), CFrame.new(sp + Vector3.new(4, 18, 0)), Color3.fromRGB(230, 70, 50), f, Enum.PartType.Cylinder), M_.SmoothPlastic).CFrame = CFrame.new(sp + Vector3.new(4, 18, 0)) * CFrame.Angles(0, 0, math.rad(90))
	-- 倉庫
	for k = 0, 7 do
		local wx = 480 * XS + k * 100
		mat(part(Vector3.new(30, 12, 18), CFrame.new(wx, 6, 34), Color3.fromHSV(0.55 + k * 0.03, 0.3, 0.75), f), M_.CorrugatedSteel, true)
		roof(f, wx, 34, 12, 30, 18, Color3.fromRGB(150, 70, 60))
	end

	-- 山の上：松と桜、五重塔、遠くの大きな山
	for x = 905 * XS, 1495 * XS, 16 do
		i += 1
		for side = -1, 1, 2 do
			tree(f, Vector3.new(x + rnd(i, side) * 8, 0, side * (34 + rnd(i, 5) * 30)), 10 + rnd(i, 3) * 10, if rnd(i, 9) < 0.45 then "sakura" else "pine")
		end
	end
	tower(f, Vector3.new(1200 * XS, 0, -80), 18, 5, Color3.fromRGB(190, 60, 45), ROOF, 9)
	for k = 0, 5 do
		tourou(f, Vector3.new(1200 * XS - 30 + k * 12, 0, -50))
	end
	mat(part(Vector3.new(700, 520, 700), CFrame.new(1250 * XS, -170, -650), Color3.fromRGB(110, 130, 160), f, Enum.PartType.Ball), M_.Slate)
	mat(part(Vector3.new(240, 240, 240), CFrame.new(1250 * XS, -15, -650), Color3.fromRGB(250, 250, 255), f, Enum.PartType.Ball), M_.Snow)

	-- 雲の上：雲のかたまり、雲のお城
	for x = 1510 * XS, 2290 * XS, 22 do
		i += 1
		for side = -1, 1, 2 do
			local z = side * (30 + rnd(i, side + 4) * 40)
			for k = 1, 4 do
				local sz = 8 + rnd(i, k) * 10
				mat(part(Vector3.new(sz, sz * 0.7, sz), CFrame.new(x + k * 4, rnd(i, k + 5) * 3, z + math.sin(k) * 4), Color3.new(1, 1, 1), f, Enum.PartType.Ball), M_.SmoothPlastic)
			end
		end
	end
	local cp = Vector3.new(1900 * XS, 0, -95)
	for k = 1, 8 do
		local sz = 30 + rnd(k, 2) * 20
		mat(part(Vector3.new(sz, sz * 0.6, sz), CFrame.new(cp + Vector3.new(math.sin(k) * 20, 2, math.cos(k) * 15)), Color3.new(1, 1, 1), f, Enum.PartType.Ball), M_.SmoothPlastic)
	end
	tower(f, cp + Vector3.new(0, 10, 0), 30, 4, Color3.fromRGB(250, 248, 240), Color3.fromRGB(70, 110, 160), 10)
	for _, o in { Vector3.new(-16, 0, 0), Vector3.new(16, 0, 0) } do
		mat(part(Vector3.new(2, 3, 2), CFrame.new(cp + o + Vector3.new(0, 52, 0)), Color3.fromRGB(240, 200, 60), f), M_.Metal)
	end

	-- 月：くぼみ、地球、うさぎのもちつき屋台
	for x = 2310 * XS, 3380 * XS, 24 do
		i += 1
		for side = -1, 1, 2 do
			local r0 = 8 + rnd(i, 2) * 14
			local cz = side * (24 + rnd(i, 3) * 60)
			mat(part(Vector3.new(0.4, r0 + 3, r0 + 3), CFrame.new(x, 0.05, cz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(175, 175, 168), f, Enum.PartType.Cylinder), M_.Slate)
			mat(part(Vector3.new(0.45, r0, r0), CFrame.new(x, 0.06, cz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(140, 140, 135), f, Enum.PartType.Cylinder), M_.Slate)
		end
	end
	mat(part(Vector3.new(240, 240, 240), CFrame.new(2900 * XS, 260, -900), Color3.fromRGB(60, 120, 210), f, Enum.PartType.Ball), M_.SmoothPlastic)
	mat(part(Vector3.new(120, 60, 200), CFrame.new(2880 * XS, 300, -820), Color3.fromRGB(80, 170, 90), f, Enum.PartType.Ball), M_.SmoothPlastic)
	local mp = Vector3.new(2600 * XS, 0, -40)
	mat(part(Vector3.new(4, 3, 4), CFrame.new(mp + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(140, 95, 60), f, Enum.PartType.Cylinder), M_.WoodPlanks).CFrame = CFrame.new(mp + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	mat(part(Vector3.new(3, 1, 3), CFrame.new(mp + Vector3.new(0, 3.2, 0)), Color3.new(1, 1, 1), f, Enum.PartType.Ball), M_.SmoothPlastic)
	for _, o in { -4, 4 } do
		-- うさぎ（白い玉と耳）
		local b = mp + Vector3.new(o, 0, 0)
		part(Vector3.new(3, 3.4, 3), CFrame.new(b + Vector3.new(0, 1.7, 0)), Color3.new(1, 1, 1), f, Enum.PartType.Ball)
		part(Vector3.new(2.4, 2.4, 2.4), CFrame.new(b + Vector3.new(0, 4.2, 0)), Color3.new(1, 1, 1), f, Enum.PartType.Ball)
		for _, e in { -0.5, 0.5 } do
			part(Vector3.new(0.5, 2.2, 0.8), CFrame.new(b + Vector3.new(e, 6.2, 0)) * CFrame.Angles(0, 0, e * 0.4), Color3.fromRGB(255, 220, 225), f)
		end
	end
	roof(f, mp.X, mp.Z, 9, 14, 8, Color3.fromRGB(200, 60, 60))
	for _, o in { Vector3.new(-6.5, 0, -3.5), Vector3.new(6.5, 0, -3.5), Vector3.new(-6.5, 0, 3.5), Vector3.new(6.5, 0, 3.5) } do
		mat(part(Vector3.new(0.6, 9, 0.6), CFrame.new(mp + o + Vector3.new(0, 4.5, 0)), WOOD, f), M_.Wood)
	end
end

local function buildBouncers()
	local f = Instance.new("Folder")
	f.Name = "Bouncers"
	f.Parent = root
	for i, x in Cfg.BOUNCERS do
		part(Vector3.new(0.4, Cfg.BOUNCE_H, 0.4), CFrame.new(x, Cfg.BOUNCE_H / 2, 0), Color3.fromRGB(240, 240, 240), f)
		local top = part(Vector3.new(0.8, Cfg.BOUNCE_R * 3, Cfg.BOUNCE_R * 3), CFrame.new(x, Cfg.BOUNCE_H, 0) * CFrame.Angles(0, 0, math.rad(90)), if i % 2 == 0 then Color3.fromRGB(240, 80, 80) else Color3.fromRGB(250, 190, 40), f, Enum.PartType.Cylinder)
		top.Name = "b" .. i
		part(Vector3.new(0.82, Cfg.BOUNCE_R * 1.5, Cfg.BOUNCE_R * 1.5), CFrame.new(x, Cfg.BOUNCE_H + 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), f, Enum.PartType.Cylinder)
	end
end

-- エリアのゲート（クライアントが、開けた人には見えなくする）
local function buildGates()
	local f = Instance.new("Folder")
	f.Name = "Gates"
	f.Parent = root
	for i, a in Cfg.AREAS do
		if i >= 2 then
			local g = Instance.new("Model")
			g.Name = "g" .. i
			g.Parent = f
			local red = Color3.fromRGB(215, 50, 40)
			for _, z in { -11, 11 } do
				part(Vector3.new(1.6, 26, 1.6), CFrame.new(a.x, 13, z), red, g, Enum.PartType.Cylinder).CFrame = CFrame.new(a.x, 13, z) * CFrame.Angles(0, 0, math.rad(90))
			end
			part(Vector3.new(2, 1.6, 28), CFrame.new(a.x, 25.5, 0), red, g)
			part(Vector3.new(1.6, 1.2, 25), CFrame.new(a.x, 22, 0), red, g)
			local sign = part(Vector3.new(0.6, 3.6, 9), CFrame.new(a.x, 23.8, 0), Color3.fromRGB(30, 30, 40), g)
			label(sign, Enum.NormalId.Left, a.name, 70, YELLOW)
			label(sign, Enum.NormalId.Right, a.name, 70, YELLOW)
			-- 空の上までとどく赤いかべ（寿司は高さに関係なくここで止まる）
			local bar = part(Vector3.new(0.4, 600, 40), CFrame.new(a.x, 300, 0), Color3.fromRGB(255, 70, 70), g)
			bar.Name = "Barrier"
			bar.Material = Enum.Material.ForceField
			bar.Transparency = 0.1
			local wb = Instance.new("BillboardGui")
			wb.Size = UDim2.fromOffset(260, 80)
			wb.StudsOffset = Vector3.new(0, -260, 0)
			wb.MaxDistance = 500
			wb.LightInfluence = 0
			wb.Parent = bar
			local wl = Instance.new("TextLabel")
			wl.Size = UDim2.fromScale(1, 1)
			wl.BackgroundTransparency = 1
			wl.Font = Enum.Font.GothamBlack
			wl.TextSize = 20
			wl.TextColor3 = Color3.fromRGB(255, 90, 80)
			wl.TextStrokeTransparency = 0
			wl.Text = a.name .. "のゲート"
			wl.Parent = wb
			local lk = part(Vector3.new(0.5, 4, 4), CFrame.new(a.x - 0.3, 12, 0), Color3.fromRGB(240, 200, 60), g)
			lk.Name = "Lock"
			label(lk, Enum.NormalId.Left, Cfg.GATE_COST[i] .. "", 50, Color3.new(0.1, 0.1, 0.1))
		end
	end
end

local function buildCustomers()
	local f = Instance.new("Folder")
	f.Name = "Cust"
	f.Parent = root
	for i, x in Cfg.CUST_X do
		local who = Cfg.custWho(i)
		local m = Instance.new("Model")
		m.Name = "c" .. i
		m.Parent = f
		local body = part(Vector3.new(1.4, 3, 2), CFrame.new(x, 1.5, 0), who.c, m)
		body.Name = "Body"
		-- アバターを着るまでは見せない
		body.Transparency = 1
		-- 頭：見えない玉に、カメラを向く顔の絵
		local head = part(Vector3.new(2.4, 2.4, 2.4), CFrame.new(x, 4.3, 0), who.c, m, Enum.PartType.Ball)
		head.Name = "Head"
		head.Transparency = 1
		m.PrimaryPart = head
		local fb = Instance.new("BillboardGui")
		fb.Name = "FaceBB"
		fb.Size = UDim2.fromScale(3.4, 3.4)
		fb.LightInfluence = 0
		fb.MaxDistance = 400
		fb.Adornee = head
		fb.Parent = head
		local fi = Instance.new("ImageLabel")
		fi.Name = "Face"
		fi.BackgroundTransparency = 1
		fi.Size = UDim2.fromScale(1, 1)
		fi.ScaleType = Enum.ScaleType.Fit
		fi.Image = IMG["cu" .. who.f] or ""
		fi.Parent = fb
		fb.Enabled = false
		local bb = Instance.new("BillboardGui")
		bb.Name = "NameBB"
		bb.Enabled = false
		bb.Size = UDim2.fromOffset(120, 22)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.MaxDistance = 70
		bb.LightInfluence = 0
		bb.Adornee = head
		bb.Parent = head
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBold
		l.TextSize = 14
		l.TextColor3 = Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.3
		l.Name = "L"
		l.Text = who.n
		l.Parent = bb
	end
end

-- ===== お客さんを Roblox アバターにする =====
-- サーバーにいる人とそのフレンドのアバターを、お客さんに着せる
type Av = { id: number, n: string, d: HumanoidDescription }
local pool: { Av } = {}
local seen: { [number]: boolean } = {}
local dressQ: { number } = {}
local dressing = false

local function getDesc(id: number): HumanoidDescription?
	local ok, d = pcall(function()
		return Players:GetHumanoidDescriptionFromUserId(id)
	end)
	return if ok then d else nil
end

local function dress(i: number, av: Av)
	local f = root:FindFirstChild("Cust")
	local m = f and f:FindFirstChild("c" .. i)
	if not m then
		return
	end
	local ok, ch = pcall(function()
		return Players:CreateHumanoidModelFromDescription(av.d, Enum.HumanoidRigType.R15)
	end)
	if not ok or not ch then
		return
	end
	local old = m:FindFirstChild("Av")
	if old then
		old:Destroy()
	end
	ch.Name = "Av"
	-- 頭だけ別に読み込まれて消えないよう、まとめて送る
	ch.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.RequiresNeck = false
		hum.BreakJointsOnDeath = false
	end
	for _, d in ch:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local x = Cfg.CUST_X[i]
	-- お店（手前）の方を向いて、足を地面に
	-- 体の大きさは置いてから決まるので、先に置いてから足の高さを合わせる
	ch:PivotTo(CFrame.lookAt(Vector3.new(x, 50, 0), Vector3.new(x - 1, 50, 1.2)))
	ch.Parent = m
	task.wait()
	local hrp = ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hum and hrp then
		local y = hum.HipHeight + hrp.Size.Y / 2
		ch.PrimaryPart = hrp
		hrp.CFrame = CFrame.lookAt(Vector3.new(x, y, 0), Vector3.new(x - 1, y, 1.2))
	else
		local cf, size = ch:GetBoundingBox()
		ch:PivotTo(ch:GetPivot() + Vector3.new(0, -(cf.Position.Y - size.Y / 2), 0))
	end
	local body = m:FindFirstChild("Body") :: BasePart?
	if body then
		body.Transparency = 1
	end
	local head = m:FindFirstChild("Head") :: BasePart?
	local ah = ch:FindFirstChild("Head") :: BasePart?
	if head then
		local fb = head:FindFirstChild("FaceBB") :: BillboardGui?
		if fb then
			fb.Enabled = false
		end
		if ah then
			head.CFrame = CFrame.new(x, ah.Position.Y, 0)
		end
		local nb = head:FindFirstChild("NameBB") :: BillboardGui?
		if nb then
			nb.Enabled = true
		end
		local l = nb and nb:FindFirstChild("L") :: TextLabel?
		if l then
			l.Text = av.n
		end
	end
	m:SetAttribute("N", av.n)
end

local function runDress()
	if dressing then
		return
	end
	dressing = true
	task.spawn(function()
		while #dressQ > 0 and #pool > 0 do
			local i = table.remove(dressQ, 1) :: number
			-- 新しく来た人ほど多めに出る
			local av = pool[((i * 7) % #pool) + 1]
			dress(i, av)
			task.wait(0.05)
		end
		dressing = false
	end)
end

local function addAv(id: number, n: string): boolean
	if seen[id] then
		return false
	end
	seen[id] = true
	local d = getDesc(id)
	if not d then
		return false
	end
	table.insert(pool, { id = id, n = n, d = d })
	return true
end

local function onJoin(plr: Player)
	local first = #pool == 0
	addAv(plr.UserId, plr.DisplayName)
	-- フレンド（最大 20 人）
	local ok, pages = pcall(function()
		return Players:GetFriendsAsync(plr.UserId)
	end)
	if ok and pages then
		local cnt = 0
		for _, fr in (pages :: FriendPages):GetCurrentPage() do
			if cnt >= 20 then
				break
			end
			if addAv(fr.Id, fr.DisplayName) then
				cnt += 1
			end
		end
	end
	if #pool == 0 then
		-- アバターが読めなかったときだけ、四角のお客さんを出す
		local f = root:FindFirstChild("Cust")
		if f then
			for _, m in f:GetChildren() do
				if not m:FindFirstChild("Av") then
					local body = m:FindFirstChild("Body") :: BasePart?
					local head = m:FindFirstChild("Head")
					if body then
						body.Transparency = 0
					end
					for _, n in { "FaceBB", "NameBB" } do
						local g = head and head:FindFirstChild(n) :: BillboardGui?
						if g then
							g.Enabled = true
						end
					end
				end
			end
		end
		return
	end
	if first then
		-- 店に近いお客さんから順に着せる
		for i = 1, #Cfg.CUST_X do
			table.insert(dressQ, i)
		end
	else
		-- あとから来た人：何人かを着替えさせる
		for i = 1, #Cfg.CUST_X, 4 do
			table.insert(dressQ, i)
		end
	end
	runDress()
end

local function buildBoard()
	local b = part(Vector3.new(16, 12, 0.6), CFrame.new(-22, 7, -14), Color3.fromRGB(40, 30, 25))
	b.CanCollide = true
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(480, 360)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.LightInfluence = 0
	sg.Parent = b
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -20, 1, -20)
	l.Position = UDim2.fromOffset(10, 10)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextSize = 22
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Top
	l.RichText = true
	l.Text = "読み込み中…"
	l.Parent = sg
	boardTxt = l
	for _, p in { 5, -5 } do
		local leg = part(Vector3.new(0.6, 2, 0.6), CFrame.new(-22 + p, 0.5, -14), Color3.fromRGB(40, 30, 25))
		_ = leg
	end
end

local function drawBoard()
	if not boardTxt then
		return
	end
	local s = "<font color=\"#FFD21E\" size=\"28\">最長きょり ランキング</font>\n"
	if #top == 0 then
		s ..= "まだ記録がありません\n"
	end
	for i, e in top do
		s ..= i .. ".  " .. e.n .. "　" .. e.v .. " m\n"
	end
	local list = {}
	for _, e in srvBest do
		table.insert(list, e)
	end
	table.sort(list, function(a, b)
		return a.v > b.v
	end)
	s ..= "\n<font color=\"#7CE0FF\">このサーバー</font>\n"
	for i = 1, math.min(3, #list) do
		s ..= i .. ".  " .. list[i].n .. "　" .. math.floor(list[i].v) .. " m\n"
	end
	boardTxt.Text = s
end

function M.build()
	local f = Instance.new("Folder")
	f.Name = "SF_World"
	f.Parent = workspace
	root = f
	-- どれかが失敗しても、ほかとゲームは動くように
	for _, step in { { "ground", buildGround }, { "shop", buildShop }, { "sides", buildSides }, { "bouncers", buildBouncers }, { "gates", buildGates }, { "customers", buildCustomers }, { "board", buildBoard }, { "draw", drawBoard } } do
		local ok, err = pcall(step[2] :: () -> ())
		if not ok then
			warn("[SF] build " .. (step[1] :: string) .. " failed: " .. tostring(err))
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, plr in Players:GetPlayers() do
		task.spawn(onJoin, plr)
	end
	Players.PlayerRemoving:Connect(function(plr)
		srvBest[plr.UserId] = nil
		drawBoard()
	end)
end

function M.topList(): { { n: string, v: number } }
	return top
end

function M.serverBest(plr: Player, v: number)
	srvBest[plr.UserId] = { n = plr.DisplayName, v = v }
	drawBoard()
end

function M.refreshTop(store: OrderedDataStore)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return
	end
	local list = {}
	for _, e in (pages :: DataStorePages):GetCurrentPage() do
		local uid = tonumber(e.key)
		if uid then
			if not names[uid] then
				local ok2, n = pcall(function()
					return Players:GetNameFromUserIdAsync(uid)
				end)
				names[uid] = if ok2 and n then n else "???"
			end
			table.insert(list, { n = names[uid], v = e.value })
		end
	end
	top = list
	drawBoard()
end

return M
