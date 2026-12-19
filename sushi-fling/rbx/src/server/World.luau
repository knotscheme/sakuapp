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
local top: { { n: string, v: number, u: number? } } = {}
local srvBest: { [number]: { n: string, v: number, u: number? } } = {}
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

-- 板の 大きさに あわせて 字を 出す（つぶれない）
local function plate(p: BasePart, face: Enum.NormalId, text: string, col: Color3?)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -8, 1, -6)
	l.Position = UDim2.fromOffset(4, 3)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = col or Color3.new(0.1, 0.1, 0.1)
	l.Text = text
	l.Parent = sg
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

-- 面に模様をはる（白黒の絵に色をつける）
local function tex(p: BasePart, face: Enum.NormalId, name: string, col: Color3, tile: number)
	if not IMG[name] then
		return
	end
	local t = Instance.new("Texture")
	t.Texture = IMG[name]
	t.Face = face
	t.Color3 = col
	t.StudsPerTileU = tile
	t.StudsPerTileV = tile
	t.Parent = p
end
local PLAZA_X0, PLAZA_X1, PLAZA_Z = Cfg.PLAZA_W - 66, 5, Cfg.PLAZA_HZ + Cfg.PLOT_SIZE + 8
local function C3x(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function buildShop()
	local f = Instance.new("Folder")
	f.Name = "Shop"
	f.Parent = root
	local wood = Color3.fromRGB(196, 150, 100)
	-- 横長の 屋台（はば 18）。屋根の わくが 投げる 門に なる
	local HW = 9 -- 半分の はば
	part(Vector3.new(5, 4, HW * 2), CFrame.new(-2.5, 2, 0), wood, f)
	part(Vector3.new(5.4, 0.4, HW * 2 + 0.4), CFrame.new(-2.5, 4.2, 0), Color3.fromRGB(230, 200, 160), f)
	-- 柱と屋根
	for _, z in { -(HW - 0.7), HW - 0.7 } do
		part(Vector3.new(0.6, 10, 0.6), CFrame.new(-4.7, 5, z), wood, f)
		part(Vector3.new(0.6, 10, 0.6), CFrame.new(-0.3, 5, z), wood, f)
	end
	part(Vector3.new(7, 0.6, HW * 2 + 1.6), CFrame.new(-2.5, 10.2, 0) * CFrame.Angles(0, 0, math.rad(-8)), Color3.fromRGB(200, 50, 50), f)
	-- のれん（6 枚。まん中の 2 枚に「寿」「司」）
	for i = 0, 5 do
		local z = (i - 2.5) * 2.9
		local n = part(Vector3.new(0.15, 2.4, 2.6), CFrame.new(-0.2, 8.6, z), Color3.fromRGB(30, 50, 110), f)
		if i == 2 or i == 3 then
			label(n, Enum.NormalId.Right, if i == 2 then "司" else "寿", 60, Color3.new(1, 1, 1))
			label(n, Enum.NormalId.Left, if i == 2 then "寿" else "司", 60, Color3.new(1, 1, 1))
		end
	end
	-- 看板
	local sign = part(Vector3.new(0.4, 2.6, 13), CFrame.new(-2.5, 11.8, 0), Color3.fromRGB(250, 240, 220), f)
	plate(sign, Enum.NormalId.Right, "すし屋 とばし", Color3.fromRGB(40, 30, 25))
	plate(sign, Enum.NormalId.Left, "すし屋 とばし", Color3.fromRGB(40, 30, 25))
	-- 皿の上の寿司（かざり）
	local NETA = { Color3.fromRGB(210, 40, 60), Color3.fromRGB(250, 140, 90), Color3.fromRGB(255, 215, 90), Color3.fromRGB(210, 40, 60), Color3.fromRGB(250, 140, 90), Color3.fromRGB(240, 240, 230) }
	for i = 0, 5 do
		local z = (i - 2.5) * 2.7
		part(Vector3.new(0.15, 1.6, 1.6), CFrame.new(-1.6, 4.45, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), f, Enum.PartType.Cylinder)
		part(Vector3.new(1.1, 0.6, 0.7), CFrame.new(-1.6, 4.8, z), Color3.fromRGB(250, 250, 245), f)
		part(Vector3.new(1.3, 0.25, 0.8), CFrame.new(-1.6, 5.2, z), NETA[i + 1], f)
	end
	-- スポーン（まん中の通り。入ったら自分の陣地へ）
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = Vector3.new(8, 1, 8)
	sp.CFrame = CFrame.new(-30, 0.5, 0)
	sp.Color = Color3.fromRGB(240, 220, 180)
	sp.Material = Enum.Material.SmoothPlastic
	sp.Neutral = true
	sp.Duration = 0
	sp.Parent = f
	-- 広場の地面：まん中の通り＋左右に 3 つずつの陣地
	local floor = part(Vector3.new(PLAZA_X1 - PLAZA_X0, 1, PLAZA_Z * 2), CFrame.new((PLAZA_X0 + PLAZA_X1) / 2, -0.5, 0), Color3.fromRGB(150, 200, 110), f)
	floor.CanCollide = true
	tex(floor, Enum.NormalId.Top, "tx_top", Color3.fromRGB(150, 200, 110), 6)
	-- 広場の はし（x=5）と コースの はじまり（x=10）の あいだの すき間を うめる（下の 空が 見えないように）
	local gap = part(Vector3.new(7, 1, PLAZA_Z * 2), CFrame.new(7.5, -0.52, 0), Color3.fromRGB(150, 200, 110), f)
	gap.CanCollide = true
	tex(gap, Enum.NormalId.Top, "tx_top", Color3.fromRGB(150, 200, 110), 6)
	-- 広場の 石だたみ（6 つの 区画の 入口が ぜんぶ ここに 面する）
	local PW, PH = Cfg.PLAZA_W, Cfg.PLAZA_HZ
	local street = part(Vector3.new(PLAZA_X1 - 1 - PW, 0.2, PH * 2), CFrame.new((PLAZA_X1 - 1 + PW) / 2, 0.05, 0), Color3.fromRGB(225, 210, 180), f)
	street.CanCollide = true
	tex(street, Enum.NormalId.Top, "tx_road", Color3.fromRGB(225, 210, 180), 8)
	-- 広場の ふちの ちょうちん（区画の 入口の 前は あける）
	local function lantern(x: number, z: number)
		part(Vector3.new(0.4, 7, 0.4), CFrame.new(x, 3.5, z), Color3.fromRGB(110, 80, 55), f)
		local c = part(Vector3.new(1.6, 1.3, 1.3), CFrame.new(x, 6.6, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 70, 50), f, Enum.PartType.Cylinder)
		c.Material = Enum.Material.Neon
	end
	-- 区画の 手前には おかない：広場の かどと、区画どうしの すき間だけ
	for _, sd in { -1, 1 } do
		for _, x in { PW + 2, (Cfg.PLOTS[1].X + Cfg.PLOTS[3].X) / 2, Cfg.PLOTS[1].X + Cfg.PLOT_SIZE / 2 + 1, 3 } do
			lantern(x, sd * (PH - 1))
		end
	end
	lantern(PW + 1, 0)
	-- 見えない囲い
	for _, w in { { Vector3.new(1, 40, PLAZA_Z * 2 + 2), CFrame.new(5.5, 20, 0) }, { Vector3.new(1, 40, PLAZA_Z * 2 + 2), CFrame.new(PLAZA_X0 - 0.5, 20, 0) }, { Vector3.new(PLAZA_X1 - PLAZA_X0, 40, 1), CFrame.new((PLAZA_X0 + PLAZA_X1) / 2, 20, PLAZA_Z + 0.5) }, { Vector3.new(PLAZA_X1 - PLAZA_X0, 40, 1), CFrame.new((PLAZA_X0 + PLAZA_X1) / 2, 20, -PLAZA_Z - 0.5) } } do
		local wall = part(w[1], w[2], Color3.new(1, 1, 1), f)
		wall.Transparency = 1
		wall.CanCollide = true
	end
	local fence = Color3.fromRGB(170, 120, 75)
	for z = -PLAZA_Z + 1, PLAZA_Z - 1, 4 do
		if math.abs(z) > 5 then
			part(Vector3.new(0.6, 3, 0.6), CFrame.new(5.5, 1.5, z), fence, f)
		end
	end
	for _, sd in { -1, 1 } do
		part(Vector3.new(0.3, 0.4, PLAZA_Z - 5), CFrame.new(5.5, 2.4, sd * (PLAZA_Z + 5) / 2), fence, f)
		part(Vector3.new(0.3, 0.4, PLAZA_Z - 5), CFrame.new(5.5, 1.3, sd * (PLAZA_Z + 5) / 2), fence, f)
	end
end

-- ===== 陣地（6 人ぶん。通りの左右に 3 つずつ）=====
local PLOT_COL = { C3x(250, 225, 190), C3x(235, 215, 240), C3x(205, 230, 245), C3x(250, 235, 180), C3x(215, 240, 205), C3x(250, 210, 205) }
local NOREN_C = { C3x(40, 55, 110), C3x(170, 40, 40), C3x(60, 110, 70), C3x(200, 150, 50), C3x(110, 60, 120), C3x(230, 110, 40) }
local function buildPlots()
	local pf = Instance.new("Folder")
	pf.Name = "Plots"
	pf.Parent = root
	for i, c in Cfg.PLOTS do
		local f = Instance.new("Folder")
		f.Name = "p" .. i
		f:SetAttribute("Owner", 0)
		f.Parent = pf
		-- 区画の 中の 座標（+Z が 奥・-Z が 入口・+X が よこ）
		local base = Cfg.plotCF(i)
		local function L(x: number, y: number, z: number): CFrame
			return base * CFrame.new(x, y - c.Y, z)
		end
		local S = Cfg.PLOT_SIZE
		local g = part(Vector3.new(S, 0.3, S), L(0, 0.15, 0), PLOT_COL[i], f)
		g.CanCollide = true
		tex(g, Enum.NormalId.Top, "tx_top", PLOT_COL[i], 5)
		-- さく（広場がわは入口）
		local fence = Color3.fromRGB(170, 120, 75)
		local back = S / 2
		local front = -S / 2
		part(Vector3.new(S, 0.4, 0.3), L(0, 2.4, back), fence, f)
		part(Vector3.new(S, 0.4, 0.3), L(0, 1.3, back), fence, f)
		for _, dx in { -S / 2, S / 2 } do
			part(Vector3.new(0.3, 0.4, S), L(dx, 2.4, 0), fence, f)
			part(Vector3.new(0.3, 0.4, S), L(dx, 1.3, 0), fence, f)
		end
		for k = -S / 2, S / 2, 4 do
			part(Vector3.new(0.6, 3, 0.6), L(k, 1.5, back), fence, f)
			part(Vector3.new(0.6, 3, 0.6), L(-S / 2, 1.5, k), fence, f)
			part(Vector3.new(0.6, 3, 0.6), L(S / 2, 1.5, k), fence, f)
		end
		-- 入口の門と、店の名前の看板
		local red = Color3.fromRGB(200, 50, 40)
		for _, dx in { -7, 7 } do
			mat(part(Vector3.new(1.2, 11, 1.2), L(dx, 5.5, front), red, f), M_.SmoothPlastic, true)
		end
		mat(part(Vector3.new(18, 1.2, 1.6), L(0, 11.2, front), red, f), M_.SmoothPlastic, true)
		local sign = part(Vector3.new(11, 2.6, 0.5), L(0, 9, front), Color3.fromRGB(60, 40, 28), f)
		sign.Name = "Sign"
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front -- 広場がわ（ローカルの -Z）
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0
		sg.Parent = sign
		local l = Instance.new("TextLabel")
		l.Name = "T"
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(255, 225, 150)
		l.Text = "あき地"
		l.Parent = sg
		-- サイド棚（いちばん奥）：サイドメニューを ならべる
		do
			local shf = Instance.new("Folder")
			shf.Name = "Shelf"
			shf.Parent = f
			local sz = back - 7
			local wood = Color3.fromRGB(150, 98, 52)
			local SW = S - 6 -- 棚の はば
			-- 2 だん：手前の ひくい だん（1〜4）と おくの 高い だん（5〜8）。屋根は なし（特大でも かぶらない）
			local ctr = mat(part(Vector3.new(SW, 2.6, 3.4), L(0, 1.45, sz), wood, shf), M_.WoodPlanks, true)
			ctr.Name = "Counter"
			ctr.CanCollide = true
			mat(part(Vector3.new(SW + 1, 0.4, 3.8), L(0, 2.9, sz), Color3.fromRGB(215, 170, 115), shf), M_.Wood)
			local up = mat(part(Vector3.new(SW, 7.1, 3.4), L(0, 3.7, sz + 3.6), wood, shf), M_.WoodPlanks, true)
			up.Name = "Upper"
			up.CanCollide = true
			mat(part(Vector3.new(SW + 1, 0.4, 3.8), L(0, 7.4, sz + 3.6), Color3.fromRGB(215, 170, 115), shf), M_.Wood)
			mat(part(Vector3.new(SW + 1, 13, 0.5), L(0, 6.5, sz + 5.6), Color3.fromRGB(110, 70, 40), shf), M_.Wood)
			local sb = part(Vector3.new(12, 2, 0.4), L(0, 11.6, sz + 5.3), Color3.fromRGB(60, 40, 28), shf)
			sb.Name = "ShelfSign"
			label(sb, Enum.NormalId.Front, "サイド棚", 60)
			for n = 1, Cfg.SHELF_MAX do
				local col = (n - 1) % 4
				local hi = n > 4
				local x = (col - 1.5) * 9
				local y = if hi then 7.7 else 3.2
				local z = if hi then sz + 3.6 else sz
				local sp = part(Vector3.new(1, 0.2, 1), L(x, y, z), Color3.new(1, 1, 1), shf)
				sp.Name = "s" .. n
				sp.Transparency = 1
				sp.CanQuery = false
				-- 小さな おぼん
				local tr = mat(part(Vector3.new(6, 0.15, 3), L(x, y - 0.05, z), Color3.fromRGB(170, 40, 40), shf), M_.SmoothPlastic)
				tr.Name = "t" .. n
			end
			local pp = Instance.new("ProximityPrompt")
			pp.Name = "ShelfPrompt"
			pp.ActionText = "サイド棚"
			pp.ObjectText = "サイドメニューを ならべる"
			pp.KeyboardKeyCode = Enum.KeyCode.F
			pp.HoldDuration = 0
			pp.MaxActivationDistance = 12
			pp.RequiresLineOfSight = false
			pp.Parent = ctr
		end
		-- 展示台（門の 右よこ・柵の すぐ内がわ）：店で いちばん かせぐ 寿司を 広場に 見せびらかす（寿司は クライアントが のせる）
		do
			local stf = Instance.new("Folder")
			stf.Name = "Stand"
			stf.Parent = f
			local sx, sz2 = 16, front + 3.2
			local dark = Color3.fromRGB(110, 70, 40)
			mat(part(Vector3.new(12, 1, 5), L(sx, 0.8, sz2), dark, stf), M_.WoodPlanks, true).CanCollide = true
			mat(part(Vector3.new(9, 1.4, 4), L(sx, 2, sz2), Color3.fromRGB(240, 230, 210), stf), M_.Marble, true).CanCollide = true
			mat(part(Vector3.new(6, 1.6, 3.2), L(sx, 3.5, sz2), Color3.fromRGB(240, 230, 210), stf), M_.Marble, true).CanCollide = true
			local top = mat(part(Vector3.new(6.6, 0.4, 3.8), L(sx, 4.5, sz2), Color3.fromRGB(200, 50, 40), stf), M_.SmoothPlastic, true)
			top.CanCollide = true
			-- 金の ふち
			for _, dz in { -1, 1 } do
				local e = part(Vector3.new(9.2, 0.25, 0.25), L(sx, 2.75, sz2 + dz * 2.05), Color3.fromRGB(255, 205, 60), stf)
				e.Material = M_.Neon
			end
			local sp = part(Vector3.new(1, 0.2, 1), L(sx, 4.8, sz2), Color3.new(1, 1, 1), stf)
			sp.Name = "Spot"
			sp.Transparency = 1
			-- 光の 柱（色と 見える かどうかは クライアントが きめる）
			local beam = part(Vector3.new(70, 6, 6), L(sx, 4.8 + 35, sz2) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 230, 150), stf, Enum.PartType.Cylinder)
			beam.Name = "Beam"
			beam.Material = M_.Neon
			beam.Transparency = 0.78
			-- 正面（広場がわ）の 札
			local tg = part(Vector3.new(7, 1.2, 0.2), L(sx, 2, sz2 - 2.1), Color3.fromRGB(60, 40, 28), stf)
			plate(tg, Enum.NormalId.Front, "この店のイチオシ", Color3.fromRGB(255, 225, 150))
		end
		-- 下駄（入口に近い列から 1, 2, 3…）
		local gf = Instance.new("Folder")
		gf.Name = "Geta"
		gf.Parent = f
		for n = 1, Cfg.GETA_MAX do
			local col = (n - 1) % Cfg.GETA_COLS
			local row = (n - 1) // Cfg.GETA_COLS
			-- まん中に 通路（はば 5）：左 4 列 ・ 右 4 列
			local half = Cfg.GETA_COLS / 2
			local gx = (col - (Cfg.GETA_COLS - 1) / 2) * 4.8 + (if col < half then -2.5 else 2.5)
			local gz = front + 8 + row * 5
			local gp = mat(part(Vector3.new(4.2, 0.5, 2.4), L(gx, 1.35, gz), Color3.fromRGB(215, 170, 115), gf), M_.WoodPlanks, true)
			gp.Name = "g" .. n
			gp.CanQuery = true
			-- タップで置く（クライアントが自分の陣地の下駄だけ使う）
			local cd = Instance.new("ClickDetector")
			cd.MaxActivationDistance = 80
			cd.Parent = gp
			for _, dx in { -1.3, 1.3 } do
				mat(part(Vector3.new(0.5, 1.1, 2.2), L(gx + dx, 0.6, gz), Color3.fromRGB(150, 105, 65), gp), M_.Wood)
			end
		end
	end
end
function M.claimPlot(plr: Player)
	local w = root and root:FindFirstChild("Plots")
	if not w or plr:GetAttribute("Plot") then
		return
	end
	for i = 1, #Cfg.PLOTS do
		local f = w:FindFirstChild("p" .. i)
		if f and f:GetAttribute("Owner") == 0 then
			f:SetAttribute("Owner", plr.UserId)
			plr:SetAttribute("Plot", i)
			local sign = f:FindFirstChild("Sign")
			local sg = sign and sign:FindFirstChildOfClass("SurfaceGui")
			local l = sg and sg:FindFirstChild("T") :: TextLabel?
			if l then
				l.Text = plr.DisplayName .. "の店"
			end
			return
		end
	end
end
function M.releasePlot(plr: Player)
	local i = plr:GetAttribute("Plot")
	local w = root and root:FindFirstChild("Plots")
	local f = w and type(i) == "number" and w:FindFirstChild("p" .. i)
	if f and f:GetAttribute("Owner") == plr.UserId then
		f:SetAttribute("Owner", 0)
		local sign = f:FindFirstChild("Sign")
		local sg = sign and sign:FindFirstChildOfClass("SurfaceGui")
		local l = sg and sg:FindFirstChild("T") :: TextLabel?
		if l then
			l.Text = "あき地"
		end
	end
end
-- 陣地の入口（通りがわ）に立たせる
function M.toPlot(plr: Player)
	local i = plr:GetAttribute("Plot")
	local ch = plr.Character
	if type(i) ~= "number" or not ch then
		return
	end
	local b = Cfg.PLOT_BACK[i]
	local at = (Cfg.plotCF(i) * CFrame.new(0, 4, -Cfg.PLOT_SIZE / 2 + 3)).Position
	ch:PivotTo(CFrame.lookAt(at, at + b))
end
-- 屋台の前に立たせる（ワープボタン）
function M.toStall(plr: Player)
	local ch = plr.Character
	if not ch then
		return
	end
	local at = Vector3.new(-12, 4, 0)
	ch:PivotTo(CFrame.lookAt(at, at + Vector3.new(1, 0, 0)))
end


-- エリアごとの道と、道ばたの色（うしろから見て、境目で世界の色が変わる）
local C3 = Color3.fromRGB
local ROAD = { C3(232, 218, 190), C3(225, 205, 170), C3(120, 70, 50), C3(150, 150, 158), C3(250, 232, 180), C3(150, 120, 80), C3(165, 130, 90), C3(120, 85, 60), C3(210, 225, 240), C3(255, 245, 255), C3(40, 35, 80), C3(150, 150, 145) }
local SIDE = { C3(205, 180, 140), C3(190, 60, 50), C3(240, 190, 60), C3(60, 110, 170), C3(90, 190, 220), C3(40, 110, 50), C3(110, 170, 80), C3(230, 110, 40), C3(150, 190, 235), C3(250, 180, 220), C3(130, 90, 255), C3(220, 220, 210) }
local function span(i: number): (number, number)
	local x0 = if i == 1 then 10 else Cfg.AREAS[i].x
	local x1 = if Cfg.AREAS[i + 1] then Cfg.AREAS[i + 1].x else Cfg.END_X
	return x0, x1
end

local WALL = {
	{ C3(150, 110, 75), C3(110, 200, 80) },
	{ C3(200, 190, 175), C3(240, 235, 225) },
	{ C3(170, 60, 45), C3(240, 190, 60) },
	{ C3(120, 130, 145), C3(200, 205, 210) },
	{ C3(225, 195, 130), C3(245, 225, 165) },
	{ C3(90, 70, 50), C3(70, 150, 60) },
	{ C3(130, 100, 70), C3(110, 190, 80) },
	{ C3(140, 85, 60), C3(230, 120, 50) },
	{ C3(170, 190, 215), C3(250, 252, 255) },
	{ C3(240, 225, 245), C3(255, 255, 255) },
	{ C3(45, 35, 95), C3(130, 90, 255) },
	{ C3(150, 150, 145), C3(200, 200, 195) },
}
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

-- やしの木
local function palm(f: Instance, pos: Vector3, h: number, seed: number)
	local lean = (rnd(seed, 1) - 0.5) * 0.5
	for k = 0, 3 do
		local y = h * (k + 0.5) / 4
		mat(part(Vector3.new(1.2 - k * 0.1, h / 4 + 0.3, 1.2 - k * 0.1), CFrame.new(pos + Vector3.new(lean * y, y, 0)) * CFrame.Angles(0, 0, -lean), C3(150, 105, 65), f), M_.SmoothPlastic, true)
	end
	local top = pos + Vector3.new(lean * h, h, 0)
	for k = 1, 6 do
		local a = k * math.pi / 3 + rnd(seed, k) * 0.4
		local cf = CFrame.new(top) * CFrame.Angles(0, a, 0) * CFrame.new(h * 0.22, -0.6, 0) * CFrame.Angles(0, 0, -0.35)
		mat(part(Vector3.new(h * 0.5, 0.3, 1.8), cf, if k % 2 == 0 then C3(60, 160, 70) else C3(80, 185, 80), f), M_.SmoothPlastic, true)
	end
end
-- 竹
local function bamboo(f: Instance, pos: Vector3, h: number, seed: number)
	local tilt = (rnd(seed, 2) - 0.5) * 0.12
	local stalk = part(Vector3.new(0.8, h, 0.8), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(tilt, 0, tilt), C3(110, 175, 80), f)
	mat(stalk, M_.SmoothPlastic, true)
	for k = 1, 3 do
		blob(f, pos + Vector3.new((rnd(seed, k) - 0.5) * 3, h * (0.6 + k * 0.12), (rnd(seed, k + 3) - 0.5) * 3), Vector3.new(3, 1, 2), C3(80, 160, 70), seed + k)
	end
end
-- 色を指定できる木（もみじ・雪の松など）
local function colorTree(f: Instance, pos: Vector3, h: number, c1: Color3, c2: Color3, trunk: Color3?)
	local seed = math.floor(pos.X * 7 + pos.Z * 13)
	mat(part(Vector3.new(1.1, h * 0.6, 1.1), CFrame.new(pos + Vector3.new(0, h * 0.3, 0)), trunk or C3(120, 78, 50), f), M_.SmoothPlastic, true)
	local top = pos + Vector3.new(0, h * 0.6, 0)
	for k = 1, 5 do
		local o = Vector3.new((rnd(seed, k + 10) - 0.5) * h * 0.5, (rnd(seed, k + 20) - 0.3) * h * 0.3, (rnd(seed, k + 30) - 0.5) * h * 0.5)
		local s0 = h * (0.3 + rnd(seed, k + 40) * 0.15)
		blob(f, top + o, Vector3.new(s0, s0 * 0.8, s0), if k % 2 == 0 then c1 else c2, seed + k)
	end
end
local function snowPine(f: Instance, pos: Vector3, h: number)
	mat(part(Vector3.new(1, h * 0.3, 1), CFrame.new(pos + Vector3.new(0, h * 0.15, 0)), C3(110, 75, 50), f), M_.SmoothPlastic)
	for k = 0, 3 do
		local w = h * (0.6 - k * 0.13)
		local y = h * (0.25 + k * 0.2)
		mat(part(Vector3.new(w, h * 0.16, w), CFrame.new(pos + Vector3.new(0, y, 0)) * CFrame.Angles(0, k * 0.7, 0), C3(50, 120, 80), f), M_.SmoothPlastic, true)
		mat(part(Vector3.new(w * 0.8, h * 0.05, w * 0.8), CFrame.new(pos + Vector3.new(0, y + h * 0.09, 0)) * CFrame.Angles(0, k * 0.7, 0), C3(250, 252, 255), f), M_.SmoothPlastic)
	end
end
local function snowman(f: Instance, pos: Vector3)
	part(Vector3.new(4, 4, 4), CFrame.new(pos + Vector3.new(0, 2, 0)), C3(250, 252, 255), f, Enum.PartType.Ball)
	part(Vector3.new(2.8, 2.8, 2.8), CFrame.new(pos + Vector3.new(0, 5, 0)), C3(250, 252, 255), f, Enum.PartType.Ball)
	part(Vector3.new(1.6, 0.4, 0.4), CFrame.new(pos + Vector3.new(-1.4, 5, 0)), C3(240, 130, 40), f)
	mat(part(Vector3.new(2, 1.4, 2), CFrame.new(pos + Vector3.new(0, 6.8, 0)), C3(200, 50, 50), f), M_.SmoothPlastic)
end
-- お祭りの屋台
local function yatai(f: Instance, pos: Vector3, i: number)
	local cols = { C3(220, 60, 50), C3(250, 180, 40), C3(60, 120, 200), C3(240, 110, 160) }
	local c = cols[(i % #cols) + 1]
	mat(part(Vector3.new(8, 3, 4), CFrame.new(pos + Vector3.new(0, 1.5, 0)), WOOD2, f), M_.SmoothPlastic, true)
	for _, dx in { -3.6, 3.6 } do
		part(Vector3.new(0.4, 7, 0.4), CFrame.new(pos + Vector3.new(dx, 3.5, 0)), WOOD, f)
	end
	mat(part(Vector3.new(9, 0.5, 5), CFrame.new(pos + Vector3.new(0, 7, 0)), c, f), M_.SmoothPlastic, true)
	for k = -3, 3 do
		mat(part(Vector3.new(1.2, 1.4, 0.1), CFrame.new(pos + Vector3.new(k * 1.25, 6.1, -2.5)), if k % 2 == 0 then c else C3(255, 250, 240), f), M_.SmoothPlastic)
	end
	chochin(f, pos + Vector3.new(-3.6, 5.4, -2.6), C3(255, 120, 60))
end
-- 湯けむり
local function steam(f: Instance, pos: Vector3)
	local p = part(Vector3.new(1, 1, 1), CFrame.new(pos), C3(255, 255, 255), f)
	p.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(2, 3.5)
	pe.Rate = 4
	pe.Speed = NumberRange.new(2, 4)
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Parent = p
end
-- 光る星のかけら
local function crystal(f: Instance, pos: Vector3, s0: number, col: Color3, seed: number)
	local r = CFrame.Angles(rnd(seed, 1) * 0.6, rnd(seed, 2) * 6.3, rnd(seed, 3) * 0.6)
	mat(part(Vector3.new(s0 * 0.5, s0 * 1.6, s0 * 0.5), CFrame.new(pos + Vector3.new(0, s0 * 0.7, 0)) * r, col, f), M_.Neon)
end

-- ===== 谷の道：高い壁で外をかくし、ステージの世界だけを見せる =====
local WALL_H = 16 -- 壁の高さ
local WALL_IN = 28 -- 壁の内がわ（道の中心からの距離。広い谷）
local function face(sd: number): Enum.NormalId
	return if sd < 0 then Enum.NormalId.Back else Enum.NormalId.Front
end
local function buildGround()
	local f = Instance.new("Folder")
	f.Name = "Ground"
	f.Parent = root
	for i, a in Cfg.AREAS do
		local x0, x1 = span(i)
		local cx, w = (x0 + x1) / 2, x1 - x0
		local wb, wt = WALL[i][1], WALL[i][2]
		-- 谷の底
		local floor = mat(part(Vector3.new(w, 1, WALL_IN * 2 + 2), CFrame.new(cx, -0.5, 0), SIDE[i] or SIDE[1], f), M_.SmoothPlastic)
		floor.CanCollide = true
		tex(floor, Enum.NormalId.Top, "tx_top", SIDE[i] or SIDE[1], 6)
		local road = mat(part(Vector3.new(w, 0.2, 16), CFrame.new(cx, 0.05, 0), ROAD[i] or ROAD[1], f), M_.SmoothPlastic)
		road.CanCollide = true
		tex(road, Enum.NormalId.Top, "tx_road", ROAD[i] or ROAD[1], 8)
		-- 道ばたの低いへり
		for _, z in { -9.5, 9.5 } do
			local b = part(Vector3.new(w, 1, 1), CFrame.new(cx, 0.5, z), wt, f)
			mat(b, if a.name == "天の川" then M_.Neon else M_.SmoothPlastic)
		end
		-- 壁の上の地面（外の景色のかわり。上から見ても すき間が出ないように）
		-- 入口（店のすぐ先）は 段々に高くなる丘にする
		local RAMP = 110
		local gx0 = if i == 1 then RAMP else x0
		local gw = x1 - gx0
		local dk = Color3.new(wt.R * 0.88, wt.G * 0.88, wt.B * 0.88)
		for _, sd in { -1, 1 } do
			local g = mat(part(Vector3.new(gw, 1, 160), CFrame.new((gx0 + x1) / 2, WALL_H - 0.5, sd * (WALL_IN + 6 + 80)), dk, f), M_.SmoothPlastic)
			tex(g, Enum.NormalId.Top, "tx_top", dk, 6)
		end
		-- 壁の上の でこぼこのブロックの丘（空との境目を にぎやかに）
		local hx = gx0 + 6
		local hn = 0
		while hx < x1 - 6 do
			hn += 1
			for _, sd in { -1, 1 } do
				local r1, r2, r3 = rnd(i * 500 + hn, sd + 11), rnd(i * 500 + hn, sd + 13), rnd(i * 500 + hn, sd + 15)
				local hh = 3 + math.floor(r1 * 5) * 3
				local hz = WALL_IN + 22 + r2 * 70
				local hw = 10 + r3 * 14
				local col = Color3.new(wb.R * (0.85 + r2 * 0.2), wb.G * (0.85 + r2 * 0.2), wb.B * (0.85 + r2 * 0.2))
				local b = mat(part(Vector3.new(hw, hh, hw), CFrame.new(hx, WALL_H + hh / 2 - 0.5, sd * hz), col, f), M_.SmoothPlastic, true)
				tex(b, Enum.NormalId.Front, "tx_block", col, 5)
				tex(b, Enum.NormalId.Back, "tx_block", col, 5)
				tex(b, Enum.NormalId.Left, "tx_block", col, 5)
				local tp = mat(part(Vector3.new(hw + 0.6, 1.2, hw + 0.6), CFrame.new(hx, WALL_H + hh + 0.1, sd * hz), wt, f), if a.name == "天の川" then M_.Neon else M_.SmoothPlastic)
				tex(tp, Enum.NormalId.Top, "tx_top", wt, 5)
			end
			hx += 40
		end
		-- 高いブロックの壁（でこぼこ）
		local xx = x0
		local n = 0
		while xx < x1 do
			n += 1
			local bw = math.min(12, x1 - xx)
			-- 入口の段々：店から遠ざかるほど高く
			local ramp = if i == 1 and xx < 110 then math.clamp((xx - 10) / 100, 0.15, 1) else 1
			for _, sd in { -1, 1 } do
				local h = math.floor((WALL_H + math.floor(rnd(i * 1000 + n, sd + 2) * 3) * 2) * ramp / 2 + 0.5) * 2
				local cx2 = xx + bw / 2
				local shade = 0.9 + rnd(n, sd + 7) * 0.2
				local col = Color3.new(math.min(1, wb.R * shade), math.min(1, wb.G * shade), math.min(1, wb.B * shade))
				-- 内がわが少し前に出た段（2 段）で 谷らしく
				local step = if rnd(i * 77 + n, sd + 5) < 0.5 then 1.2 else 0
				local wp = mat(part(Vector3.new(bw, h, 6), CFrame.new(cx2, h / 2, sd * (WALL_IN + 3 - step / 2)), col, f), M_.SmoothPlastic, true)
				wp.Size = Vector3.new(bw, h, 6 + step)
				tex(wp, face(sd), "tx_block", col, 5)
				tex(wp, face(-sd), "tx_block", col, 5)
				tex(wp, Enum.NormalId.Left, "tx_block", col, 5)
				tex(wp, Enum.NormalId.Right, "tx_block", col, 5)
				if ramp < 1 then
					-- 段々の丘：壁の外がわも同じ高さで うめる
					local hill = mat(part(Vector3.new(bw, h, 160), CFrame.new(cx2, h / 2, sd * (WALL_IN + 6 + 80)), col, f), M_.SmoothPlastic, true)
					tex(hill, Enum.NormalId.Left, "tx_block", col, 5)
					local ht = mat(part(Vector3.new(bw, 1.2, 160), CFrame.new(cx2, h + 0.4, sd * (WALL_IN + 6 + 80)), wt, f), M_.SmoothPlastic)
					tex(ht, Enum.NormalId.Top, "tx_top", wt, 5)
					tex(ht, Enum.NormalId.Left, "tx_top", wt, 5)
				end
				local tp = mat(part(Vector3.new(bw, 1.2, 6.6 + step), CFrame.new(cx2, h + 0.4, sd * (WALL_IN + 3 - step / 2)), wt, f), if a.name == "天の川" then M_.Neon else M_.SmoothPlastic)
				tex(tp, Enum.NormalId.Top, "tx_top", wt, 5)
				tex(tp, face(sd), "tx_top", wt, 5)
			end
			xx += bw
		end
		-- 壁の足もとの 低い段（ブロックの段々）
		local lx = x0 + 2
		local ln = 0
		while lx < x1 - 4 do
			ln += 1
			for _, sd in { -1, 1 } do
				local r1, r2 = rnd(i * 300 + ln, sd + 21), rnd(i * 300 + ln, sd + 23)
				if r1 < 0.7 and a.name ~= "商店街" then
					local lh = 2 + math.floor(r2 * 3) * 2
					local ld = 3 + math.floor(r1 * 4) * 1.5
					local col = Color3.new(wb.R * 0.95, wb.G * 0.95, wb.B * 0.95)
					local b = mat(part(Vector3.new(9, lh, ld), CFrame.new(lx + 4.5, lh / 2, sd * (WALL_IN - ld / 2)), col, f), M_.SmoothPlastic, true)
					tex(b, face(sd), "tx_block", col, 5)
					local tp = mat(part(Vector3.new(9, 0.8, ld + 0.3), CFrame.new(lx + 4.5, lh + 0.3, sd * (WALL_IN - ld / 2)), wt, f), if a.name == "天の川" then M_.Neon else M_.SmoothPlastic)
					tex(tp, Enum.NormalId.Top, "tx_top", wt, 5)
				end
			end
			lx += 9
		end
	end
	-- 道のまん中の線
	for x = 12, Cfg.END_X, 24 do
		part(Vector3.new(5, 0.22, 0.5), CFrame.new(x, 0.08, 0), Color3.fromRGB(245, 245, 235), f)
	end
	-- きょりの看板（100m ごと）
	for x = 200, Cfg.END_X, 200 do
		mat(part(Vector3.new(0.4, 4, 0.4), CFrame.new(x, 2, -9.3), Color3.fromRGB(110, 80, 55), f), M_.Wood)
		local b = mat(part(Vector3.new(0.3, 1.8, 4), CFrame.new(x, 4.6, -9.3), if x % 1000 == 0 then Color3.fromRGB(255, 210, 40) else Color3.fromRGB(245, 235, 215), f), M_.Wood)
		label(b, Enum.NormalId.Right, x .. "m", 70)
		label(b, Enum.NormalId.Left, x .. "m", 70)
	end
end

-- ===== ステージの小物：壁の上のふち・壁の面・谷の中 =====
local function buildStage()
	local f = Instance.new("Folder")
	f.Name = "Sides"
	f.Parent = root
	local Y = WALL_H
	local RZ = WALL_IN + 8 -- 壁の上のふち（道から見える位置）
	local IZ = 15 -- 谷の中（道と壁のあいだ）
	local seed = 0
	local function each(ai: number, step: number, fn: (number, number, number) -> ())
		local x0, x1 = span(ai)
		-- コースを のばしたぶん 少し まばらに（部品の数を おさえる）
		step *= 1.5
		local x = x0 + step / 2
		while x < x1 - 2 do
			seed += 1
			for _, sd in { -1, 1 } do
				fn(x + (rnd(seed, sd + 3) - 0.5) * step * 0.4, sd, seed)
			end
			x += step
		end
	end
	local function onWall(x: number, sd: number, y: number, size: Vector3, col: Color3, m: Enum.Material?): BasePart
		return mat(part(size, CFrame.new(x, y, sd * (WALL_IN - size.Z / 2 + 0.05)), col, f), m or M_.SmoothPlastic)
	end
	-- 1 店の前：土と草の谷、ふちに桜と松、道ばたに石どうろう
	each(1, 20, function(x, sd, s)
		-- 入口の段々の丘の上にも乗るように
		local yy = Y * math.clamp((x - 10) / 100, 0.15, 1)
		if s % 2 == 0 then
			tree(f, Vector3.new(x, yy, sd * (RZ + rnd(s, 1) * 6)), 12 + rnd(s, 2) * 5, "sakura")
		else
			tree(f, Vector3.new(x, yy, sd * (RZ + rnd(s, 1) * 6)), 11 + rnd(s, 2) * 4, "pine")
		end
	end)
	each(1, 45, function(x, sd)
		tourou(f, Vector3.new(x, 0, sd * IZ))
	end)
	-- 2 商店街：壁が店先（のれん・ちょうちん・看板）、ふちに屋根の列
	each(2, 13, function(x, sd, s)
		onWall(x, sd, 3.5, Vector3.new(7, 7, 0.3), Color3.fromRGB(30, 22, 18))
		local nc = NOREN[(s % #NOREN) + 1]
		for k = -1, 1 do
			onWall(x + k * 2.2, sd, 5.6, Vector3.new(2, 2.6, 0.5), nc, M_.Fabric)
		end
		local sg = onWall(x, sd, 9.5, Vector3.new(7.5, 2, 0.6), Color3.fromRGB(60, 40, 28), M_.Wood)
		label(sg, face(sd), SIGNS[(s % #SIGNS) + 1], 64, Color3.fromRGB(255, 235, 190))
		chochin(f, Vector3.new(x - 4.6, 7.5, sd * (WALL_IN - 1)))
		onWall(x, sd, 12, Vector3.new(13, 0.8, 1.2), ROOF)
		roof(f, x, sd * (RZ + 2), Y, 12.5, 10)
	end)
	-- 3 お祭り通り：赤い壁にちょうちんの列、鳥居のアーチ、ふちに屋台とのぼり
	each(3, 6, function(x, sd, s)
		chochin(f, Vector3.new(x, 14 + (s % 2) * 0.6, sd * (WALL_IN - 0.9)), if s % 3 == 0 then Color3.fromRGB(255, 200, 80) else nil)
	end)
	each(3, 24, function(x, sd, s)
		yatai(f, Vector3.new(x, Y, sd * (RZ + 3)), s)
		local c = if s % 2 == 0 then Color3.fromRGB(230, 60, 50) else Color3.fromRGB(250, 200, 60)
		mat(part(Vector3.new(0.3, 10, 0.3), CFrame.new(x + 6, Y + 5, sd * (RZ - 2)), WOOD, f), M_.Wood)
		mat(part(Vector3.new(2.4, 7, 0.15), CFrame.new(x + 7.2, Y + 6, sd * (RZ - 2)), c, f), M_.Fabric)
	end)
	do
		local x0, x1 = span(3)
		for x = x0 + 30, x1 - 10, 70 do
			local red = Color3.fromRGB(215, 50, 40)
			for _, z in { -WALL_IN + 1, WALL_IN - 1 } do
				mat(part(Vector3.new(1.4, 17, 1.4), CFrame.new(x, 8.5, z), red, f), M_.SmoothPlastic, true)
			end
			mat(part(Vector3.new(1.8, 1.4, WALL_IN * 2 + 2), CFrame.new(x, 17.2, 0), red, f), M_.SmoothPlastic, true)
			mat(part(Vector3.new(1.2, 1, WALL_IN * 2 - 2), CFrame.new(x, 15, 0), red, f), M_.SmoothPlastic)
			part(Vector3.new(1.9, 0.5, WALL_IN * 2 + 3), CFrame.new(x, 18.1, 0), Color3.fromRGB(40, 30, 30), f)
		end
	end
	-- 4 港：コンクリの壁に青い線、ふちにコンテナと灯台、道ばたにロープの柱
	each(4, 9, function(x, sd)
		onWall(x, sd, 5, Vector3.new(9.1, 1.4, 0.3), Color3.fromRGB(50, 110, 190))
		onWall(x, sd, 6.4, Vector3.new(9.1, 0.5, 0.3), Color3.fromRGB(245, 245, 245))
	end)
	each(4, 16, function(x, sd, s)
		local cols = { Color3.fromRGB(220, 80, 60), Color3.fromRGB(60, 130, 200), Color3.fromRGB(240, 180, 50), Color3.fromRGB(70, 160, 90) }
		local n = 1 + math.floor(rnd(s, 4) * 3)
		for k = 0, n - 1 do
			local c = mat(part(Vector3.new(12, 5, 5.5), CFrame.new(x + (k % 2) * 1.5, Y + 2.5 + k * 5, sd * (RZ + 1)), cols[((s + k) % #cols) + 1], f), M_.SmoothPlastic, true)
			tex(c, face(sd), "tx_block", c.Color, 2.5)
		end
	end)
	each(4, 20, function(x, sd)
		mat(part(Vector3.new(1.6, 1.2, 1.6), CFrame.new(x, 0.6, sd * IZ), Color3.fromRGB(60, 60, 70), f, Enum.PartType.Cylinder), M_.SmoothPlastic).CFrame = CFrame.new(x, 0.8, sd * IZ) * CFrame.Angles(0, 0, math.rad(90))
	end)
	-- 5 砂浜：砂の壁、ふちにやしの木、道ばたにビーチボールとパラソル
	each(5, 16, function(x, sd, s)
		palm(f, Vector3.new(x, Y, sd * (RZ + rnd(s, 2) * 5)), 13 + rnd(s, 3) * 5, s)
	end)
	each(5, 30, function(x, sd, s)
		local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(60, 150, 230), Color3.fromRGB(250, 200, 40) }
		if s % 2 == 0 then
			part(Vector3.new(1.6, 1.6, 1.6), CFrame.new(x, 0.8, sd * IZ), cols[(s % 3) + 1], f, Enum.PartType.Ball)
		else
			part(Vector3.new(0.25, 5, 0.25), CFrame.new(x, 2.5, sd * IZ), Color3.fromRGB(245, 245, 245), f)
			mat(part(Vector3.new(0.4, 5, 5), CFrame.new(x, 5, sd * IZ) * CFrame.Angles(0, 0, math.rad(90)), cols[(s % 3) + 1], f, Enum.PartType.Cylinder), M_.SmoothPlastic, true)
		end
	end)
	-- 6 竹林：みどりの壁、ふちに竹がびっしり、道ばたにも竹
	each(6, 5, function(x, sd, s)
		bamboo(f, Vector3.new(x, Y, sd * (RZ - 3 + rnd(s, 5) * 8)), 16 + rnd(s, 6) * 10, s)
	end)
	each(6, 14, function(x, sd, s)
		local h = 10 + rnd(s, 7) * 8
		mat(part(Vector3.new(0.6, h, 0.6), CFrame.new(x, h / 2, sd * IZ), Color3.fromRGB(120, 185, 85), f), M_.SmoothPlastic, true)
	end)
	-- 7 山の上：岩の壁、ふちに松と岩、道ばたに岩
	each(7, 15, function(x, sd, s)
		if s % 3 == 0 then
			rock(f, Vector3.new(x, Y, sd * (RZ + 2)), 5 + rnd(s, 2) * 3, s)
		else
			tree(f, Vector3.new(x, Y, sd * (RZ + rnd(s, 1) * 6)), 12 + rnd(s, 2) * 6, "pine")
		end
	end)
	each(7, 28, function(x, sd, s)
		rock(f, Vector3.new(x, 0, sd * IZ), 2 + rnd(s, 3) * 1.5, s + 5)
	end)
	-- 8 温泉郷：木の壁、ふちにもみじと湯けむり、道ばたに石どうろう
	each(8, 16, function(x, sd, s)
		colorTree(f, Vector3.new(x, Y, sd * (RZ + rnd(s, 1) * 6)), 12 + rnd(s, 2) * 5, Color3.fromRGB(235, 90, 40), Color3.fromRGB(250, 160, 50))
		if s % 3 == 0 then
			steam(f, Vector3.new(x + 6, Y + 1, sd * (RZ + 1)))
		end
	end)
	each(8, 12, function(x, sd)
		onWall(x, sd, 9, Vector3.new(12.1, 0.6, 0.4), Color3.fromRGB(70, 45, 30))
	end)
	each(8, 40, function(x, sd)
		tourou(f, Vector3.new(x, 0, sd * IZ))
	end)
	-- 9 雪山：青白い壁、ふちに雪の松、道ばたに雪だるま
	each(9, 14, function(x, sd, s)
		snowPine(f, Vector3.new(x, Y, sd * (RZ + rnd(s, 1) * 6)), 12 + rnd(s, 2) * 6)
	end)
	each(9, 60, function(x, sd)
		snowman(f, Vector3.new(x, 0, sd * IZ))
	end)
	-- 10 雲の上：パステルの壁、ふちに大きな雲、道ばたに小さな雲
	each(10, 12, function(x, sd, s)
		for k = 1, 3 do
			local r = 5 + rnd(s, k) * 5
			part(Vector3.new(r, r * 0.8, r), CFrame.new(x + (k - 2) * 4, Y + r * 0.25, sd * (RZ + rnd(s, k + 3) * 5)), if k == 2 then Color3.fromRGB(255, 225, 240) else Color3.new(1, 1, 1), f, Enum.PartType.Ball)
		end
	end)
	each(10, 22, function(x, sd, s)
		part(Vector3.new(3, 2, 3), CFrame.new(x, 1, sd * IZ), Color3.new(1, 1, 1), f, Enum.PartType.Ball)
		part(Vector3.new(2.2, 1.6, 2.2), CFrame.new(x + 1.6, 1.2, sd * IZ), Color3.fromRGB(255, 230, 245), f, Enum.PartType.Ball)
		local _ = s
	end)
	-- 11 天の川：夜の壁に光る線、ふちと道ばたに光る石
	each(11, 10, function(x, sd, s)
		local c = if s % 2 == 0 then Color3.fromRGB(150, 110, 255) else Color3.fromRGB(90, 220, 255)
		onWall(x, sd, 3 + rnd(s, 1) * 9, Vector3.new(0.5, 4 + rnd(s, 2) * 5, 0.3), c, M_.Neon)
		crystal(f, Vector3.new(x, Y, sd * (RZ + rnd(s, 3) * 6)), 3 + rnd(s, 4) * 3, c, s)
	end)
	each(11, 18, function(x, sd, s)
		crystal(f, Vector3.new(x, 0, sd * IZ), 1.5 + rnd(s, 5), Color3.fromRGB(200, 150, 255), s + 3)
	end)
	-- 12 月：灰色の壁、ふちに岩とクレーター、道ばたに小石
	each(12, 14, function(x, sd, s)
		blob(f, Vector3.new(x, Y + 1, sd * (RZ + rnd(s, 1) * 6)), Vector3.new(6, 4, 5) * (0.7 + rnd(s, 2) * 0.6), Color3.fromRGB(175, 175, 170), s)
		if s % 4 == 0 then
			part(Vector3.new(0.4, 7, 7), CFrame.new(x + 5, Y + 0.05, sd * (RZ + 3)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(130, 130, 128), f, Enum.PartType.Cylinder)
		end
	end)
	each(12, 20, function(x, sd, s)
		blob(f, Vector3.new(x, 0.6, sd * IZ), Vector3.new(2, 1.2, 1.6), Color3.fromRGB(140, 140, 138), s + 9)
	end)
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
	m:SetAttribute("AvId", av.id)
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
	-- 遊んでいる本人（同じサーバーにいる人）は お客さんにしない
	if seen[id] or Players:GetPlayerByUserId(id) then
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
	-- 自分のアバターは 入れない（フレンドだけ）
	-- すでに お客さんになっていたら ほかの人に 着せかえる
	for i = #pool, 1, -1 do
		if pool[i].id == plr.UserId then
			table.remove(pool, i)
		end
	end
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
	-- この人の アバターを着ている お客さんは 着せかえる（だれもいなければ 四角のお客さんに もどす）
	do
		local f = root:FindFirstChild("Cust")
		if f then
			for i = 1, #Cfg.CUST_X do
				local m = f:FindFirstChild("c" .. i)
				if m and m:GetAttribute("AvId") == plr.UserId then
					m:SetAttribute("AvId", nil)
					if #pool > 0 then
						table.insert(dressQ, i)
					else
						local old = m:FindFirstChild("Av")
						if old then
							old:Destroy()
						end
					end
				end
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

local boardRows: { { f: Frame, ic: ImageLabel, rk: TextLabel, nm: TextLabel, v: TextLabel } } = {}
local boardSrvL: TextLabel? = nil
local function buildBoard()
	-- 出発エリア（屋台の 南）。木の 高札（こうさつ）ふうの 番付。広場の ほう（-X）を 向く（Back の 面が -X）
	local f = Instance.new("Folder")
	f.Name = "Board"
	f.Parent = root
	local BC = CFrame.new(-10, 12, -42) * CFrame.Angles(0, math.rad(-90), 0)
	local wood, dark = C3x(150, 100, 60), C3x(95, 60, 35)
	local b = part(Vector3.new(18, 16, 0.5), BC, C3x(250, 242, 220), f)
	b.CanCollide = true
	for _, e in { { Vector3.new(19.4, 0.8, 0.9), CFrame.new(0, 8.4, 0) }, { Vector3.new(19.4, 0.8, 0.9), CFrame.new(0, -8.4, 0) }, { Vector3.new(0.8, 17.6, 0.9), CFrame.new(-9.3, 0, 0) }, { Vector3.new(0.8, 17.6, 0.9), CFrame.new(9.3, 0, 0) } } do
		mat(part(e[1], BC * e[2], wood, f), M_.Wood, true)
	end
	for _, dx in { -10.4, 10.4 } do
		mat(part(Vector3.new(1.4, 24, 1.4), BC * CFrame.new(dx, 0, 0), dark, f), M_.Wood, true).CanCollide = true
	end
	for _, sd in { -1, 1 } do
		mat(part(Vector3.new(24, 0.6, 3.2), BC * CFrame.new(0, 12.2, sd * 1.3) * CFrame.Angles(sd * math.rad(28), 0, 0), C3x(70, 70, 85), f), M_.Slate, true)
	end
	mat(part(Vector3.new(24.4, 0.7, 0.7), BC * CFrame.new(0, 12.9, 0), C3x(200, 50, 40), f), M_.SmoothPlastic, true)
	for _, dx in { -10.4, 10.4 } do
		local c = part(Vector3.new(1.4, 1.2, 1.2), BC * CFrame.new(dx, 10.2, -1.2) * CFrame.Angles(0, 0, math.rad(90)), C3x(235, 70, 50), f, Enum.PartType.Cylinder)
		c.Material = M_.Neon
	end
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(540, 480)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.LightInfluence = 0
	sg.Parent = b
	local function tl(par: Instance, sz: UDim2, pos: UDim2, ts: number, col: Color3, xa: Enum.TextXAlignment?): TextLabel
		local l = Instance.new("TextLabel")
		l.Size = sz
		l.Position = pos
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextSize = ts
		l.TextColor3 = col
		l.TextXAlignment = xa or Enum.TextXAlignment.Center
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = ""
		l.Parent = par
		return l
	end
	local ttl = tl(sg, UDim2.new(1, 0, 0, 60), UDim2.new(), 36, C3x(255, 235, 170))
	ttl.BackgroundTransparency = 0
	ttl.BackgroundColor3 = C3x(190, 40, 35)
	ttl.BorderSizePixel = 0
	ttl.Text = "とばし番付　最長きょり"
	local function row(y: number, h: number)
		local fr = Instance.new("Frame")
		fr.Size = UDim2.new(1, -24, 0, h - 4)
		fr.Position = UDim2.fromOffset(12, y)
		fr.BackgroundColor3 = C3x(240, 225, 195)
		fr.BorderSizePixel = 0
		fr.Visible = false
		fr.Parent = sg
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0, 10)
		cr.Parent = fr
		local rk = tl(fr, UDim2.fromOffset(h - 8, h - 8), UDim2.fromOffset(4, 2), math.floor(h * 0.5), C3x(255, 255, 255))
		rk.BackgroundTransparency = 0
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0.5, 0)
		rc.Parent = rk
		local ic = Instance.new("ImageLabel")
		ic.Size = UDim2.fromOffset(h - 8, h - 8)
		ic.Position = UDim2.fromOffset(h + 2, 2)
		ic.BackgroundColor3 = C3x(255, 255, 255)
		ic.BorderSizePixel = 0
		ic.Parent = fr
		local icr = Instance.new("UICorner")
		icr.CornerRadius = UDim.new(0.5, 0)
		icr.Parent = ic
		local nm = tl(fr, UDim2.new(1, -(2 * h + 150), 1, 0), UDim2.fromOffset(2 * h + 8, 0), math.floor(h * 0.52), C3x(70, 40, 25), Enum.TextXAlignment.Left)
		local v = tl(fr, UDim2.new(0, 140, 1, 0), UDim2.new(1, -148, 0, 0), math.floor(h * 0.52), C3x(190, 40, 35), Enum.TextXAlignment.Right)
		table.insert(boardRows, { f = fr, ic = ic, rk = rk, nm = nm, v = v })
	end
	for k = 0, 4 do
		row(68 + k * 52, 52)
	end
	local sl = tl(sg, UDim2.new(1, -24, 0, 30), UDim2.fromOffset(16, 330), 24, C3x(190, 40, 35), Enum.TextXAlignment.Left)
	sl.Text = "このサーバー"
	boardSrvL = sl
	for k = 0, 2 do
		row(362 + k * 38, 38)
	end
	boardTxt = ttl
end

local function drawBoard()
	if not boardTxt then
		return
	end
	local MED = { C3x(215, 160, 30), C3x(150, 150, 165), C3x(185, 105, 60) }
	local function put(r: any, rank: number, e: { n: string, v: number, u: number? }?)
		if not r then
			return
		end
		r.f.Visible = e ~= nil
		if not e then
			return
		end
		r.rk.Text = tostring(rank)
		r.rk.BackgroundColor3 = MED[rank] or C3x(120, 90, 60)
		r.ic.Image = if e.u then "rbxthumb://type=AvatarHeadShot&id=" .. e.u .. "&w=150&h=150" else ""
		r.nm.Text = e.n
		r.v.Text = math.floor(e.v) .. " m"
	end
	for k = 1, 5 do
		put(boardRows[k], k, top[k])
	end
	local list = {}
	for _, e in srvBest do
		table.insert(list, e)
	end
	table.sort(list, function(a, b)
		return a.v > b.v
	end)
	for k = 1, 3 do
		put(boardRows[5 + k], k, list[k])
	end
	if boardSrvL then
		boardSrvL.Visible = #list > 0
	end
	if #top == 0 and boardRows[1] then
		boardRows[1].f.Visible = true
		boardRows[1].rk.Text = "-"
		boardRows[1].ic.Image = ""
		boardRows[1].nm.Text = "まだ記録がありません"
		boardRows[1].v.Text = ""
	end
end


-- お店の 人（板前さん）。cf は 足もと・正面が LookVector。coat＝上着、band＝はちまき（hat なら 白い コック帽）
local function keeper(f: Instance, cf: CFrame, coat: Color3, band: Color3, hat: boolean?)
	local m = Instance.new("Model")
	m.Name = "Keeper"
	m.Parent = f
	local skin = C3x(250, 215, 180)
	local function pc(sz: Vector3, o: CFrame, col: Color3, shape: Enum.PartType?): Part
		local p = part(sz, cf * o, col, m, shape)
		p.CastShadow = true
		return p
	end
	for _, dx in { -0.5, 0.5 } do
		pc(Vector3.new(0.9, 2.2, 0.9), CFrame.new(dx, 1.5, 0), C3x(45, 45, 60))
	end
	pc(Vector3.new(2.1, 2.3, 1.1), CFrame.new(0, 3.75, 0), coat)
	-- 前かけ と おび
	pc(Vector3.new(1.7, 1.8, 0.15), CFrame.new(0, 3, -0.6), C3x(40, 55, 110))
	pc(Vector3.new(2.15, 0.35, 1.15), CFrame.new(0, 3.1, 0), band)
	-- うで（カウンターに 手を ついて 前に）
	for _, dx in { -1.45, 1.45 } do
		pc(Vector3.new(0.8, 2.1, 0.8), CFrame.new(dx, 3.9, -0.35) * CFrame.Angles(math.rad(25), 0, 0), coat)
		pc(Vector3.new(0.7, 0.7, 0.7), CFrame.new(dx, 2.95, -0.8), skin)
	end
	local head = pc(Vector3.new(1.7, 1.6, 1.6), CFrame.new(0, 5.75, 0), skin)
	_ = head
	-- 顔（目・口・ほっぺ）
	for _, dx in { -0.38, 0.38 } do
		pc(Vector3.new(0.22, 0.34, 0.06), CFrame.new(dx, 5.85, -0.81), C3x(40, 25, 20))
		pc(Vector3.new(0.3, 0.18, 0.05), CFrame.new(dx * 1.55, 5.45, -0.81), C3x(250, 160, 160))
	end
	pc(Vector3.new(0.5, 0.12, 0.06), CFrame.new(0, 5.35, -0.81), C3x(150, 60, 50))
	pc(Vector3.new(1.75, 0.35, 1.7), CFrame.new(0, 6.6, 0), C3x(40, 30, 25)) -- かみ
	if hat then
		pc(Vector3.new(1.5, 1.4, 1.5), CFrame.new(0, 7.3, 0), C3x(250, 250, 250))
		pc(Vector3.new(1.9, 0.6, 1.9), CFrame.new(0, 8.1, 0), C3x(250, 250, 250), Enum.PartType.Ball)
	else
		pc(Vector3.new(1.8, 0.4, 1.75), CFrame.new(0, 6.25, 0), band)
		pc(Vector3.new(0.4, 0.5, 0.3), CFrame.new(0.5, 6.25, 0.95) * CFrame.Angles(0, 0, math.rad(30)), band)
	end
end

-- 薬味屋（みんなで使うお店。投げる屋台の近く、通りの左側）
local function buildYakumi()
	local f = Instance.new("Folder")
	f.Name = "Yakumi"
	f.Parent = root
	local C = Vector3.new(-10, 0, 23) -- 出発エリア（屋台の 北）から 広場（-X）を 向く
	local wood = Color3.fromRGB(150, 100, 60)
	local B0 = CFrame.new(C) * CFrame.Angles(0, math.rad(90), 0)
	local function at(x: number, y: number, z: number): CFrame
		return B0 * CFrame.new(x, y, z)
	end
	-- 床・カウンター
	part(Vector3.new(14, 0.4, 9), at(0, 0.2, 1), Color3.fromRGB(205, 180, 140), f)
	local counter = part(Vector3.new(12, 3.6, 2.2), at(0, 1.8, -2), wood, f)
	counter.CanCollide = true
	part(Vector3.new(12.4, 0.4, 2.6), at(0, 3.8, -2), Color3.fromRGB(235, 210, 170), f)
	-- 柱と屋根（みどり）
	for _, x in { -6.2, 6.2 } do
		for _, z in { -3, 4.5 } do
			local pl = part(Vector3.new(0.7, 10, 0.7), at(x, 5, z), wood, f)
			pl.CanCollide = true
		end
	end
	part(Vector3.new(14.6, 0.7, 10), at(0, 10.4, 0.8) * CFrame.Angles(math.rad(8), 0, 0), Color3.fromRGB(70, 140, 70), f)
	-- のれん（みどり 4 枚）
	for i = 0, 3 do
		part(Vector3.new(2.6, 2.4, 0.15), at(-4.2 + i * 2.8, 8.6, -3.1), Color3.fromRGB(50, 120, 60), f)
	end
	-- 看板（文字が つぶれないように スタッドあたりのピクセルで）
	local sign = part(Vector3.new(9, 2.4, 0.4), at(0, 12.2, -3.2), Color3.fromRGB(250, 240, 220), f)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = sign
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(40, 90, 40)
	l.Text = "薬味屋"
	l.Parent = sg
	local sg2 = sg:Clone()
	sg2.Face = Enum.NormalId.Back
	sg2.Parent = sign
	-- たなの つぼ（いろいろな薬味）
	for i, y in Cfg.YAKUMI do
		local x = -5 + (i - 1) * (10 / (#Cfg.YAKUMI - 1))
		part(Vector3.new(1.1, 1.2, 1.1), at(x, 4.6, -2), y.col, f, Enum.PartType.Cylinder).CFrame = at(x, 4.6, -2) * CFrame.Angles(0, 0, math.rad(90))
	end
	keeper(f, at(0, 0.4, 1.4), C3x(250, 250, 245), C3x(60, 140, 70))
	-- 話しかける
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "YakumiPrompt"
	pp.ActionText = "薬味を見る"
	pp.ObjectText = "薬味屋"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = counter
end

-- 強化屋（みんなで使うお店。薬味屋の 向かい、通りの右側）
local function buildUpgrade()
	local f = Instance.new("Folder")
	f.Name = "Upgrade"
	f.Parent = root
	local C = Vector3.new(-10, 0, -23) -- 出発エリア（屋台の 南）から 広場（-X）を 向く
	local wood = Color3.fromRGB(150, 100, 60)
	-- 薬味屋の 鏡うつし（前 ＝ ローカルの +Z ＝ 広場がわ）
	local B0 = CFrame.new(C) * CFrame.Angles(0, math.rad(-90), 0)
	local function at(x: number, y: number, z: number): CFrame
		return B0 * CFrame.new(x, y, -z)
	end
	part(Vector3.new(14, 0.4, 9), at(0, 0.2, 1), Color3.fromRGB(205, 180, 140), f)
	local counter = part(Vector3.new(12, 3.6, 2.2), at(0, 1.8, -2), wood, f)
	counter.CanCollide = true
	part(Vector3.new(12.4, 0.4, 2.6), at(0, 3.8, -2), Color3.fromRGB(235, 210, 170), f)
	for _, x in { -6.2, 6.2 } do
		for _, z in { -3, 4.5 } do
			part(Vector3.new(0.7, 10, 0.7), at(x, 5, z), wood, f).CanCollide = true
		end
	end
	-- 屋根（あか）とのれん（こん）
	part(Vector3.new(14.6, 0.7, 10), B0 * CFrame.new(0, 10.4, -0.8) * CFrame.Angles(math.rad(-8), 0, 0), Color3.fromRGB(200, 60, 45), f)
	for i = 0, 3 do
		part(Vector3.new(2.6, 2.4, 0.15), at(-4.2 + i * 2.8, 8.6, -3.1), Color3.fromRGB(40, 55, 110), f)
	end
	local sign = part(Vector3.new(9, 2.4, 0.4), at(0, 12.2, -3.2), Color3.fromRGB(250, 240, 220), f)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0
		sg.Parent = sign
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(170, 40, 30)
		l.Text = "板前道場"
		l.Parent = sg
	end
	-- カウンターの上：鉄アレイ・わさび・下駄
	local dark = Color3.fromRGB(50, 50, 60)
	local bar = part(Vector3.new(2.4, 0.25, 0.25), at(-4, 4.4, -2), Color3.fromRGB(170, 170, 180), f)
	_ = bar
	for _, dx in { -1.1, 1.1 } do
		part(Vector3.new(0.5, 1, 1), at(-4 + dx, 4.4, -2), dark, f, Enum.PartType.Cylinder)
	end
	part(Vector3.new(1.2, 1.4, 1.2), at(0, 4.7, -2), Color3.fromRGB(120, 200, 70), f, Enum.PartType.Ball)
	part(Vector3.new(2.4, 0.4, 1.3), at(4, 4.7, -2), Color3.fromRGB(215, 170, 115), f)
	for _, dx in { -0.7, 0.7 } do
		part(Vector3.new(0.3, 0.6, 1.2), at(4 + dx, 4.3, -2), Color3.fromRGB(150, 105, 65), f)
	end
	keeper(f, at(0, 0.4, 1.4) * CFrame.Angles(0, math.pi, 0), C3x(250, 250, 245), C3x(200, 40, 40))
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "UpPrompt"
	pp.ActionText = "修業する"
	pp.ObjectText = "板前道場"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = counter
end

-- 買取屋（みんなで使うお店）：寿司・サイドを 売って コインに。通りの いちばん奥（海がわ）で 町の ほう（+X）を 向く
local function buildKaitori()
	local f = Instance.new("Folder")
	f.Name = "Kaitori"
	f.Parent = root
	local base = CFrame.new(-10, 0, 41) * CFrame.Angles(0, math.rad(90), 0) -- 出発エリアの 北。前（-Z）が 広場（-X）を 向く
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local wood = Color3.fromRGB(150, 100, 60)
	part(Vector3.new(16, 0.4, 10), at(0, 0.2, 1), Color3.fromRGB(205, 180, 140), f)
	local counter = part(Vector3.new(14, 3.6, 2.2), at(0, 1.8, -2), wood, f)
	counter.CanCollide = true
	part(Vector3.new(14.4, 0.4, 2.6), at(0, 3.8, -2), Color3.fromRGB(235, 210, 170), f)
	for _, x in { -7.2, 7.2 } do
		for _, z in { -3, 4.5 } do
			part(Vector3.new(0.7, 10, 0.7), at(x, 5, z), wood, f).CanCollide = true
		end
	end
	-- 屋根（金）と のれん（むらさき）
	part(Vector3.new(16.6, 0.7, 10), at(0, 10.4, 0.8) * CFrame.Angles(math.rad(8), 0, 0), Color3.fromRGB(235, 180, 40), f)
	for i = 0, 4 do
		part(Vector3.new(2.6, 2.4, 0.15), at(-5.6 + i * 2.8, 8.6, -3.1), Color3.fromRGB(110, 50, 130), f)
	end
	-- 大きな 看板
	local sign = part(Vector3.new(12, 3.2, 0.4), at(0, 12.6, -3.2), Color3.fromRGB(250, 240, 220), f)
	for _, fc in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = fc
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40
		sg.LightInfluence = 0
		sg.Parent = sign
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = Color3.fromRGB(120, 60, 140)
		l.Text = "寿司問屋"
		l.Parent = sg
	end
	-- カウンターの上：コインの山と そろばん
	for i = 0, 5 do
		local c = part(Vector3.new(0.3, 1.2, 1.2), at(-4 + (i % 3) * 0.5, 4.2 + math.floor(i / 3) * 0.3, -2 + (i % 2) * 0.3), Color3.fromRGB(255, 205, 50), f, Enum.PartType.Cylinder)
		c.CFrame = at(-4 + (i % 3) * 0.5, 4.2 + math.floor(i / 3) * 0.3, -2 + (i % 2) * 0.3) * CFrame.Angles(0, 0, math.rad(90))
		c.Material = Enum.Material.Metal
	end
	part(Vector3.new(3, 0.3, 1.4), at(3, 4.2, -2), Color3.fromRGB(110, 70, 40), f)
	keeper(f, at(0, 0.4, 1.6), C3x(40, 55, 110), C3x(240, 200, 60))
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "SellPrompt"
	pp.ActionText = "問屋に おろす"
	pp.ObjectText = "寿司問屋"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = counter
end

-- 広場の まん中の 大きな木（もみの木。かざりと 星つき）
local function buildTree()
	local f = Instance.new("Folder")
	f.Name = "PlazaTree"
	f.Parent = root
	local cx, cz = (Cfg.PLOTS[3].X - Cfg.PLOT_SIZE / 2 + Cfg.PLOTS[1].X + Cfg.PLOT_SIZE / 2) / 2, 0 -- 区画に かこまれた 所の まん中
	local c = Vector3.new(cx, 0, cz)
	-- 丸い 花だん
	mat(part(Vector3.new(1.2, 14, 14), CFrame.new(cx, 0.6, cz) * CFrame.Angles(0, 0, math.rad(90)), C3x(150, 110, 80), f, Enum.PartType.Cylinder), M_.Brick, true).CanCollide = true
	mat(part(Vector3.new(1.3, 12.4, 12.4), CFrame.new(cx, 0.62, cz) * CFrame.Angles(0, 0, math.rad(90)), C3x(90, 160, 70), f, Enum.PartType.Cylinder), M_.Grass)
	local tr = mat(part(Vector3.new(2.2, 7, 2.2), CFrame.new(cx, 4.5, cz), C3x(110, 72, 45), f), M_.Wood, true)
	tr.CanCollide = true
	-- 葉：下から 5 だん（少しずつ まわして もみの木らしく）
	local H = 30
	local g1, g2 = C3x(40, 120, 65), C3x(30, 100, 55)
	local orn = { C3x(230, 50, 50), C3x(250, 200, 60), C3x(80, 150, 240), C3x(250, 250, 250), C3x(230, 110, 200) }
	local n = 0
	for k = 0, 4 do
		local w = 13 - k * 2.4
		local y = 7 + k * 4.4
		for r = 0, 1 do
			local lf = mat(part(Vector3.new(w, 3.6, w), CFrame.new(cx, y, cz) * CFrame.Angles(0, k * 0.5 + r * math.rad(45), 0), if r == 0 then g1 else g2, f), M_.SmoothPlastic, true)
			lf.CanCollide = k == 0
		end
		-- かざりの 玉（光る）
		local m = 6 + (4 - k) * 2
		for j = 1, m do
			n += 1
			local a = j / m * math.pi * 2 + k
			local rr = w * 0.5 + 0.3
			local b = part(Vector3.new(1, 1, 1), CFrame.new(cx + math.cos(a) * rr, y - 1.4, cz + math.sin(a) * rr), orn[n % #orn + 1], f, Enum.PartType.Ball)
			b.Name = "Orn"
		end
	end
	-- てっぺんの 星
	local star = part(Vector3.new(0.6, 3.2, 3.2), CFrame.new(cx, H + 2, cz) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.rad(45), 0, 0), C3x(255, 220, 80), f)
	star.Material = M_.Neon
	local s2 = part(Vector3.new(0.6, 3.2, 3.2), CFrame.new(cx, H + 2, cz) * CFrame.Angles(0, math.rad(90), 0), C3x(255, 220, 80), f)
	s2.Material = M_.Neon
	local pl = Instance.new("PointLight")
	pl.Color = C3x(255, 220, 120)
	pl.Range = 24
	pl.Brightness = 2
	pl.Parent = star
	-- クリスマスの あいだだけ 飾りが 光って ちかちか（ふだんは 光らない ただの玉）
	task.spawn(function()
		local orns: { BasePart } = {}
		for _, d in f:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Orn" then
				table.insert(orns, d)
			end
		end
		local tick0 = 0
		while f.Parent do
			local on = Cfg.isXmas(os.time())
			tick0 += 1
			for i, b in orns do
				b.Material = if on and (i + tick0) % 3 ~= 0 then M_.Neon else M_.SmoothPlastic
			end
			star.Material = if on then M_.Neon else M_.SmoothPlastic
			s2.Material = star.Material
			pl.Enabled = on
			task.wait(if on then 0.8 else 30)
		end
	end)
	-- 木の まわりの ベンチ（4 つ）
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local p = c + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10)
		local cf = CFrame.lookAt(p, c) * CFrame.Angles(0, 0, 0)
		mat(part(Vector3.new(5, 0.5, 1.6), cf * CFrame.new(0, 1.4, 0), C3x(160, 105, 60), f), M_.WoodPlanks, true).CanCollide = true
		for _, dx in { -2, 2 } do
			mat(part(Vector3.new(0.5, 1.2, 1.4), cf * CFrame.new(dx, 0.6, 0), C3x(90, 60, 40), f), M_.Wood)
		end
	end
end
function M.build()
	local f = Instance.new("Folder")
	f.Name = "SF_World"
	f.Parent = workspace
	root = f
	-- どれかが失敗しても、ほかとゲームは動くように
	for _, step in { { "ground", buildGround }, { "shop", buildShop }, { "yakumi", buildYakumi }, { "upgrade", buildUpgrade }, { "kaitori", buildKaitori }, { "plots", buildPlots }, { "sides", buildStage }, { "bouncers", buildBouncers }, { "customers", buildCustomers }, { "tree", buildTree }, { "board", buildBoard }, { "draw", drawBoard } } do
		local ok, err = pcall(step[2] :: () -> ())
		if not ok then
			warn("[SF] build " .. (step[1] :: string) .. " failed: " .. tostring(err))
		end
	end
	-- 陣地：入ったら空いている陣地をもらって、そこに立つ
	local function hook(plr: Player)
		M.claimPlot(plr)
		plr.CharacterAdded:Connect(function()
			task.wait(0.2)
			M.toPlot(plr)
		end)
		if plr.Character then
			M.toPlot(plr)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, plr in Players:GetPlayers() do
		task.spawn(hook, plr)
	end
	Players.PlayerRemoving:Connect(M.releasePlot)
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
	srvBest[plr.UserId] = { n = plr.DisplayName, v = v, u = plr.UserId }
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
			table.insert(list, { n = names[uid], v = e.value, u = uid })
		end
	end
	top = list
	drawBoard()
end

return M
