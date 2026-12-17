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

local function buildGround()
	local f = Instance.new("Folder")
	f.Name = "Ground"
	f.Parent = root
	local endX = 3400
	for i, a in Cfg.AREAS do
		local x0 = if i == 1 then 10 else a.x
		local x1 = if Cfg.AREAS[i + 1] then Cfg.AREAS[i + 1].x else endX
		local g = part(Vector3.new(x1 - x0, 1, 240), CFrame.new((x0 + x1) / 2, -0.5, 0), a.ground, f)
		g.CanCollide = true
		if a.name == "港" then
			-- 道の両側は海
			for _, z in { -70, 70 } do
				local w = part(Vector3.new(x1 - x0, 1, 100), CFrame.new((x0 + x1) / 2, -0.4, z), Color3.fromRGB(60, 150, 210), f)
				w.Material = Enum.Material.Glass
				w.Transparency = 0.15
			end
		end
	end
	-- 道
	local road = part(Vector3.new(endX + 20, 0.2, 16), CFrame.new(endX / 2, 0.05, 0), Color3.fromRGB(90, 90, 100), f)
	road.CanCollide = true
	for x = 12, endX, 14 do
		part(Vector3.new(5, 0.22, 0.5), CFrame.new(x, 0.08, 0), Color3.fromRGB(245, 245, 235), f)
	end
	-- きょりの看板（50m ごと）
	for x = 50, endX, 50 do
		local post = part(Vector3.new(0.4, 4, 0.4), CFrame.new(x, 2, -9.5), Color3.fromRGB(240, 240, 240), f)
		_ = post
		local b = part(Vector3.new(0.3, 1.8, 4), CFrame.new(x, 4.6, -9.5), if x % 500 == 0 then Color3.fromRGB(255, 210, 40) else Color3.new(1, 1, 1), f)
		label(b, Enum.NormalId.Right, x .. "m", 70)
		label(b, Enum.NormalId.Left, x .. "m", 70)
	end
end

local function buildSides()
	local f = Instance.new("Folder")
	f.Name = "Sides"
	f.Parent = root
	local i = 0
	for x = 24, 2600, 20 do
		local a = Cfg.areaAt(x)
		for side = -1, 1, 2 do
			i += 1
			local z = side * (44 + rnd(i, 1) * 10) -- カメラ（z = 25 あたり）より外に
			if a.name == "店の前" or a.name == "商店街" then
				local w, h, d = 12 + rnd(i, 2) * 6, 10 + rnd(i, 3) * (if a.name == "商店街" then 14 else 8), 10
				local col = Color3.fromHSV(rnd(i, 4), 0.25 + rnd(i, 5) * 0.2, 0.85 + rnd(i, 6) * 0.1)
				part(Vector3.new(w, h, d), CFrame.new(x, h / 2, z + side * 2), col, f)
				-- 窓
				part(Vector3.new(w * 0.7, h * 0.25, 0.2), CFrame.new(x, h * 0.62, z + side * 2 - side * 5.05), Color3.fromRGB(150, 200, 240), f)
				if a.name == "商店街" then
					-- 日よけ
					local aw = part(Vector3.new(w * 0.9, 0.3, 3), CFrame.new(x, 4.2, z + side * 2 - side * 6.4) * CFrame.Angles(math.rad(side * 15), 0, 0), if i % 2 == 0 then Color3.fromRGB(220, 60, 60) else Color3.fromRGB(60, 140, 90), f)
					_ = aw
				end
			elseif a.name == "港" then
				if i % 3 == 0 then
					-- 小さな船
					part(Vector3.new(10, 2, 4), CFrame.new(x, 0.6, side * 50), Color3.fromRGB(240, 240, 240), f)
					part(Vector3.new(0.4, 6, 0.4), CFrame.new(x, 4, side * 50), Color3.fromRGB(120, 90, 60), f)
				else
					-- 木箱
					part(Vector3.new(3, 3, 3), CFrame.new(x, 1.5, side * 12), Color3.fromRGB(170, 120, 70), f)
				end
			elseif a.name == "山の上" then
				-- 木
				local h = 8 + rnd(i, 3) * 8
				part(Vector3.new(1.2, h * 0.4, 1.2), CFrame.new(x, h * 0.2, z), Color3.fromRGB(110, 80, 50), f)
				part(Vector3.new(h * 0.6, h * 0.6, h * 0.6), CFrame.new(x, h * 0.6, z), Color3.fromRGB(60, 140, 70), f, Enum.PartType.Ball)
			elseif a.name == "雲の上" then
				for k = 1, 3 do
					local s = 6 + rnd(i, k) * 6
					part(Vector3.new(s, s, s), CFrame.new(x + k * 3, 1 + rnd(i, k + 5) * 3, z), Color3.new(1, 1, 1), f, Enum.PartType.Ball)
				end
			else
				-- 月：くぼみ
				part(Vector3.new(0.3, 8 + rnd(i, 2) * 6, 8 + rnd(i, 2) * 6), CFrame.new(x, 0.02, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(160, 160, 150), f, Enum.PartType.Cylinder)
			end
		end
	end
end

local function buildBouncers()
	local f = Instance.new("Folder")
	f.Name = "Bouncers"
	f.Parent = root
	for i, x in Cfg.BOUNCERS do
		part(Vector3.new(0.4, Cfg.BOUNCE_H, 0.4), CFrame.new(x, Cfg.BOUNCE_H / 2, 0), Color3.fromRGB(240, 240, 240), f)
		local top = part(Vector3.new(0.8, Cfg.BOUNCE_R * 2.2, Cfg.BOUNCE_R * 2.2), CFrame.new(x, Cfg.BOUNCE_H, 0) * CFrame.Angles(0, 0, math.rad(90)), if i % 2 == 0 then Color3.fromRGB(240, 80, 80) else Color3.fromRGB(250, 190, 40), f, Enum.PartType.Cylinder)
		top.Name = "b" .. i
		part(Vector3.new(0.82, Cfg.BOUNCE_R * 1.1, Cfg.BOUNCE_R * 1.1), CFrame.new(x, Cfg.BOUNCE_H + 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(1, 1, 1), f, Enum.PartType.Cylinder)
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
			wb.MaxDistance = 1500
			wb.LightInfluence = 0
			wb.Parent = bar
			local wl = Instance.new("TextLabel")
			wl.Size = UDim2.fromScale(1, 1)
			wl.BackgroundTransparency = 1
			wl.Font = Enum.Font.GothamBlack
			wl.TextSize = 24
			wl.TextColor3 = Color3.fromRGB(255, 90, 80)
			wl.TextStrokeTransparency = 0
			wl.Text = "ここから先は" .. a.name .. "\nゲートを開けると行ける"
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
	buildGround()
	buildShop()
	buildSides()
	buildBouncers()
	buildGates()
	buildCustomers()
	buildBoard()
	drawBoard()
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
