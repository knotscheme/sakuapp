--!strict
-- BOMB CLEANERS クライアント（フェーズ1：盤面の表示・カメラ・入力・自分の移動）
-- 判定はサーバー。自分の移動だけ先に動かし、サーバーが確かめる（ずれたら戻される）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Config = require(RS:WaitForChild("Config"))
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("Grid"))
local R, B, C = Config.Rule, Config.Board, Config.Colors
local T = B.TILE

local me = Players.LocalPlayer
local ev = RS:WaitForChild("BC") :: RemoteEvent
local posEv = RS:WaitForChild("BCPos") :: UnreliableRemoteEvent
local stateEv = RS:WaitForChild("BCState") :: UnreliableRemoteEvent

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCore("ResetButtonCallback", false)
end)

-- マス座標 → 世界の位置（y は手前ほど大きい）
local function wpos(x: number, y: number, h: number): Vector3
	return Vector3.new(x * T, h, y * T)
end

local world = Instance.new("Folder")
world.Name = "Board"
world.Parent = workspace

local function part(size: Vector3, cf: CFrame, color: Color3, parent: Instance, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

-- 盤面
local grid: { { number } } = {}
local cellParts: { [number]: Part } = {}
local bombs: { [number]: { part: Part, t0: number, t1: number } } = {}
local passOK: { [number]: boolean } = {}

local function buildBoard(str: string)
	world:ClearAllChildren()
	cellParts = {}
	local W2 = B.W + 2
	for x = 0, B.W + 1 do
		grid[x] = {}
	end
	for y = 0, B.H + 1 do
		for x = 0, B.W + 1 do
			local i = y * W2 + x + 1
			local v = tonumber(string.sub(str, i, i)) or 0
			grid[x][y] = v
			local col = if (x + y) % 2 == 0 then C.FloorA else C.FloorB
			part(Vector3.new(T, 1, T), CFrame.new(wpos(x, y, -0.5)), col, world)
			if v == Grid.WALL then
				local edge = x == 0 or y == 0 or x == B.W + 1 or y == B.H + 1
				local h = T * 0.9
				part(Vector3.new(T, h, T), CFrame.new(wpos(x, y, h / 2)), if edge then C.Wall else C.Hard, world)
			elseif v == Grid.BOX then
				local h = T * 0.8
				cellParts[Grid.key(x, y)] = part(Vector3.new(T * 0.86, h, T * 0.86), CFrame.new(wpos(x, y, h / 2)), C.Box, world)
			end
		end
	end
end

-- 拾いもの（時限アイテム・ソウル）と、ソウルの予告の影
local ITEM_COL: { [string]: Color3 } = { fire = C.ItemFire, speed = C.ItemSpeed, bomb = C.ItemBomb, soul = C.Soul }
local itemParts: { [number]: { part: Part, kind: string } } = {}
local warnParts: { [number]: Part } = {}
local function removeItem(k: number)
	if itemParts[k] then
		itemParts[k].part:Destroy()
		itemParts[k] = nil
	end
	if warnParts[k] then
		warnParts[k]:Destroy()
		warnParts[k] = nil
	end
end
local function addItem(x: number, y: number, kind: string)
	local k = Grid.key(x, y)
	removeItem(k)
	local soul = kind == "soul"
	local sz = if soul then T * 0.5 else T * 0.55
	local p = part(Vector3.new(sz, sz, sz), CFrame.new(wpos(x, y, T * 0.35)), ITEM_COL[kind] or C.Soul, world, if soul then Enum.PartType.Ball else Enum.PartType.Block)
	if soul or kind == "fire" then
		p.Material = Enum.Material.Neon
	end
	itemParts[k] = { part = p, kind = kind }
end
local function addWarn(x: number, y: number)
	local k = Grid.key(x, y)
	removeItem(k)
	local p = part(Vector3.new(0.2, T * 0.7, T * 0.7), CFrame.new(wpos(x, y, 0.1)) * CFrame.Angles(0, 0, math.rad(90)), C.SoulShadow, world, Enum.PartType.Cylinder)
	p.Transparency = 0.4
	warnParts[k] = p
end
local function addBox(x: number, y: number)
	grid[x][y] = Grid.BOX
	local k = Grid.key(x, y)
	if cellParts[k] then
		cellParts[k]:Destroy()
	end
	local h = T * 0.8
	local p = part(Vector3.new(T * 0.86, h, T * 0.86), CFrame.new(wpos(x, y, h / 2)), C.Box, world)
	cellParts[k] = p
	-- にゅっと出てくる
	p.Size = Vector3.new(T * 0.86, 0.2, T * 0.86)
	p.CFrame = CFrame.new(wpos(x, y, 0.1))
	game:GetService("TweenService"):Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = Vector3.new(T * 0.86, h, T * 0.86), CFrame = CFrame.new(wpos(x, y, h / 2)) }):Play()
end

-- 必殺技の演出：5×5 のマスが光って広がる
local function burstFx(cx: number, cy: number, r: number)
	local n = r * 2 + 1
	local p = part(Vector3.new(T * 0.6, T * 0.3, T * 0.6), CFrame.new(wpos(cx, cy, T * 0.2)), C.Burst, world)
	p.Material = Enum.Material.Neon
	p.Transparency = 0.2
	local TS = game:GetService("TweenService")
	TS:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(T * n, T * 0.3, T * n) }):Play()
	TS:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(0.65, function()
		p:Destroy()
	end)
end

-- キャラ（仮パーツ：体＋向きの印＋足元のチームリング）
type Av = { body: Part, nose: Part, ring: Part, x: number, y: number, tx: number, ty: number, f: number, inv: boolean, down: boolean, team: number, char: number, label: TextLabel, who: string }
local avs: { [number]: Av } = {}
local avFolder = Instance.new("Folder")
avFolder.Name = "Avatars"
avFolder.Parent = workspace

local function newAv(): Av
	local body = part(Vector3.new(T * 0.55, T * 0.95, T * 0.55), CFrame.new(), C.Minato, avFolder)
	local nose = part(Vector3.new(T * 0.2, T * 0.2, T * 0.2), CFrame.new(), Color3.new(1, 1, 1), avFolder)
	local ring = part(Vector3.new(0.2, T * 0.85, T * 0.85), CFrame.new(), C.RingRed, avFolder, Enum.PartType.Cylinder)
	ring.Transparency = 0.3
	-- 頭の上にキャラ名
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 30)
	bb.StudsOffset = Vector3.new(0, T * 0.75, 0)
	bb.AlwaysOnTop = true
	bb.Adornee = body
	bb.Parent = body
	local lb = Instance.new("TextLabel")
	lb.BackgroundTransparency = 1
	lb.Size = UDim2.fromScale(1, 1)
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 11
	lb.TextColor3 = Color3.new(1, 1, 1)
	lb.TextStrokeTransparency = 0.3
	lb.Parent = bb
	return { body = body, nose = nose, ring = ring, x = 0, y = 0, tx = 0, ty = 0, f = 3, inv = false, down = false, team = 1, char = 1, label = lb, who = "" }
end

local FV = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
local function drawAv(a: Av, t: number)
	local p = wpos(a.x, a.y, 0)
	local blink = a.inv and (math.floor(t * 12) % 2 == 0)
	local tr = if blink then 0.75 else 0
	if a.down then
		-- 気絶：横にたおれて回る
		a.body.CFrame = CFrame.new(p + Vector3.new(0, T * 0.3, 0)) * CFrame.Angles(0, t * 6, math.rad(80))
	else
		a.body.CFrame = CFrame.new(p + Vector3.new(0, T * 0.475, 0))
	end
	local fv = FV[a.f] or FV[3]
	a.nose.CFrame = CFrame.new(p + Vector3.new(fv.X * T * 0.3, T * 0.7, fv.Y * T * 0.3))
	a.ring.CFrame = CFrame.new(p + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
	a.ring.Color = if a.team == 2 then C.RingBlue else C.RingRed
	local ch = Config.Characters[a.char] or Config.Characters[1]
	a.body.Color = ch.color
	a.label.Text = if a.who ~= "" then a.who .. "\n" .. ch.name else ch.name
	a.label.TextColor3 = if a.team == 2 then C.RingBlue else Color3.fromRGB(255, 140, 140)
	a.body.Transparency = tr
	a.nose.Transparency = if a.down then 1 else tr
end

-- 自分
local mine = { x = 1, y = 1, f = 3, ready = false, down = false, hp = R.HP, gauge = 0, char = Config.PLAYER_CHAR, team = 1 }
local phase = "wait" -- 試合の様子（wait / ready / play / result）
local buffEnd: { [string]: number } = {} -- 時限アイテムが切れる時刻（os.clock）
local myAv = newAv()
myAv.who = "あなた"
avs[me.UserId] = myAv

-- 爆弾
local function addBomb(x: number, y: number, fuse: number)
	local k = Grid.key(x, y)
	if bombs[k] then
		bombs[k].part:Destroy()
	end
	local p = part(Vector3.new(T * 0.7, T * 0.7, T * 0.7), CFrame.new(wpos(x, y, T * 0.35)), C.Bomb, world, Enum.PartType.Ball)
	bombs[k] = { part = p, t0 = os.clock(), t1 = os.clock() + fuse }
	if Grid.overlaps(mine.x, mine.y, x, y) then
		passOK[k] = true
	end
end

local function blastFx(cells: { { number } }, dur: number)
	for _, c in cells do
		local p = part(Vector3.new(T * 0.92, T * 0.5, T * 0.92), CFrame.new(wpos(c[1], c[2], T * 0.25)), C.Blast, world)
		p.Material = Enum.Material.Neon
		local core = part(Vector3.new(T * 0.5, T * 0.55, T * 0.5), CFrame.new(wpos(c[1], c[2], T * 0.28)), C.BlastCore, world)
		core.Material = Enum.Material.Neon
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < dur do
				local k = (os.clock() - t0) / dur
				p.Transparency = k * 0.8
				core.Transparency = k * 0.8
				task.wait()
			end
			p:Destroy()
			core:Destroy()
		end)
	end
end

-- HUD（仮）
local gui = Instance.new("ScreenGui")
gui.Name = "BC_HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = me:WaitForChild("PlayerGui")

local hpLabel = Instance.new("TextLabel")
hpLabel.BackgroundColor3 = Color3.fromRGB(27, 31, 59)
hpLabel.BackgroundTransparency = 0.2
hpLabel.TextColor3 = Color3.fromRGB(255, 241, 201)
hpLabel.Font = Enum.Font.GothamBold
hpLabel.TextSize = 18
hpLabel.Size = UDim2.fromOffset(150, 34)
hpLabel.Position = UDim2.fromOffset(12, 12)
hpLabel.Parent = gui
Instance.new("UICorner", hpLabel).CornerRadius = UDim.new(0, 8)
local function drawHp()
	local ch = Config.Characters[mine.char] or Config.Characters[1]
	hpLabel.Text = ch.name .. "  HP " .. mine.hp .. " / " .. R.HP
end
drawHp()

-- 残り時間と撃破数（上のまん中）
local top = Instance.new("TextLabel")
top.BackgroundColor3 = Color3.fromRGB(27, 31, 59)
top.BackgroundTransparency = 0.2
top.TextColor3 = Color3.fromRGB(255, 241, 201)
top.Font = Enum.Font.GothamBold
top.TextSize = 18
top.RichText = true
top.AnchorPoint = Vector2.new(0.5, 0)
top.Position = UDim2.new(0.5, 0, 0, 8)
top.Size = UDim2.fromOffset(260, 34)
top.Parent = gui
Instance.new("UICorner", top).CornerRadius = UDim.new(0, 8)

-- まん中の大きい文字（READY / GO! / TIME UP / 結果）
local big = Instance.new("TextLabel")
big.BackgroundTransparency = 1
big.TextColor3 = Color3.fromRGB(255, 241, 201)
big.TextStrokeColor3 = Color3.fromRGB(27, 31, 59)
big.TextStrokeTransparency = 0
big.Font = Enum.Font.GothamBlack
big.TextSize = 48
big.AnchorPoint = Vector2.new(0.5, 0.5)
big.Position = UDim2.fromScale(0.5, 0.42)
big.Size = UDim2.fromOffset(600, 140)
big.TextWrapped = true
big.Visible = false
big.Parent = gui
local bigSeq = 0
local function showBig(txt: string, sec: number, size: number?)
	bigSeq += 1
	local my = bigSeq
	big.Text = txt
	big.TextSize = size or 48
	big.Visible = true
	task.delay(sec, function()
		if bigSeq == my then
			big.Visible = false
		end
	end)
end

-- スキルゲージ
local gBack = Instance.new("Frame")
gBack.BackgroundColor3 = Color3.fromRGB(27, 31, 59)
gBack.BackgroundTransparency = 0.2
gBack.Position = UDim2.fromOffset(12, 52)
gBack.Size = UDim2.fromOffset(150, 14)
gBack.Parent = gui
Instance.new("UICorner", gBack).CornerRadius = UDim.new(0, 7)
local gFill = Instance.new("Frame")
gFill.BackgroundColor3 = C.Gauge
gFill.BorderSizePixel = 0
gFill.Size = UDim2.fromScale(0, 1)
gFill.Parent = gBack
Instance.new("UICorner", gFill).CornerRadius = UDim.new(0, 7)

-- 時限アイテムのアイコン（残り秒。切れる3秒前から点滅）
local buffRow = Instance.new("Frame")
buffRow.BackgroundTransparency = 1
buffRow.Position = UDim2.fromOffset(12, 72)
buffRow.Size = UDim2.fromOffset(200, 30)
buffRow.Parent = gui
local bl = Instance.new("UIListLayout")
bl.FillDirection = Enum.FillDirection.Horizontal
bl.Padding = UDim.new(0, 6)
bl.SortOrder = Enum.SortOrder.LayoutOrder
bl.Parent = buffRow
local buffIcons: { [string]: TextLabel } = {}
local BUFF_SHORT = { fire = "火力", speed = "速さ", bomb = "ボム" }
for i, id in Config.ITEM_ORDER do
	local l = Instance.new("TextLabel")
	l.LayoutOrder = i
	l.BackgroundColor3 = ITEM_COL[id]
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 12
	l.Size = UDim2.fromOffset(58, 28)
	l.Visible = false
	l.Parent = buffRow
	Instance.new("UICorner", l).CornerRadius = UDim.new(0, 6)
	buffIcons[id] = l
end
local function drawBuffs(t: number)
	for id, l in buffIcons do
		local left = (buffEnd[id] or 0) - t
		l.Visible = left > 0 and not (left <= Config.ITEM_BLINK and math.floor(t * 6) % 2 == 0)
		if left > 0 then
			l.Text = BUFF_SHORT[id] .. " " .. math.ceil(left)
		end
	end
end

local function useSpecial()
	if mine.ready and not mine.down and mine.gauge >= Config.Gauge.MAX then
		ev:FireServer({ t = "special" })
	end
end

local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
if not touch then
	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(255, 241, 201)
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 14
	hint.Text = "移動：WASD / 矢印　　爆弾：Space　　" .. Config.Special.NAME .. "：E"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -8)
	hint.Size = UDim2.fromOffset(400, 20)
	hint.Parent = gui
end

-- 入力
local keyDir: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.D] = 1,
	[Enum.KeyCode.Right] = 1,
	[Enum.KeyCode.A] = 2,
	[Enum.KeyCode.Left] = 2,
	[Enum.KeyCode.S] = 3,
	[Enum.KeyCode.Down] = 3,
	[Enum.KeyCode.W] = 4,
	[Enum.KeyCode.Up] = 4,
}
local held: { Enum.KeyCode } = {} -- 押した順（あとに押した向きが勝つ）
local stickDir = 0

local function placeBomb()
	if mine.ready and not mine.down then
		ev:FireServer({ t = "bomb", x = mine.x, y = mine.y })
	end
end

UIS.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if keyDir[input.KeyCode] then
		table.insert(held, input.KeyCode)
	elseif input.KeyCode == Enum.KeyCode.Space then
		placeBomb()
	elseif input.KeyCode == Enum.KeyCode.E then
		useSpecial()
	end
end)
UIS.InputEnded:Connect(function(input)
	for i = #held, 1, -1 do
		if held[i] == input.KeyCode then
			table.remove(held, i)
		end
	end
end)

-- スマホ：左半分のスティック（向きは4方向にまるめる）と右下の爆弾ボタン
if UIS.TouchEnabled then
	local joy = Instance.new("Frame")
	joy.BackgroundColor3 = Color3.new(1, 1, 1)
	joy.BackgroundTransparency = 0.8
	joy.AnchorPoint = Vector2.new(0.5, 0.5)
	joy.Size = UDim2.fromOffset(120, 120)
	joy.Visible = false
	joy.Parent = gui
	Instance.new("UICorner", joy).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame")
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BackgroundTransparency = 0.35
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(50, 50)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.Parent = joy
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local btn = Instance.new("TextButton")
	btn.Text = "ボム"
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 22
	btn.TextColor3 = Color3.fromRGB(255, 241, 201)
	btn.BackgroundColor3 = Color3.fromRGB(58, 46, 92)
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, -24, 1, -24)
	btn.Size = UDim2.fromOffset(96, 96)
	btn.Parent = gui
	Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
	btn.Activated:Connect(placeBomb)

	local sp = Instance.new("TextButton")
	sp.Name = "Special"
	sp.Text = "必殺"
	sp.Font = Enum.Font.GothamBold
	sp.TextSize = 18
	sp.TextColor3 = Color3.fromRGB(255, 241, 201)
	sp.BackgroundColor3 = Color3.fromRGB(58, 46, 92)
	sp.AnchorPoint = Vector2.new(1, 1)
	sp.Position = UDim2.new(1, -132, 1, -40)
	sp.Size = UDim2.fromOffset(72, 72)
	sp.Parent = gui
	Instance.new("UICorner", sp).CornerRadius = UDim.new(1, 0)
	sp.Activated:Connect(useSpecial)

	local jIn: InputObject? = nil
	local jO = Vector2.zero
	UIS.InputBegan:Connect(function(input, gp)
		if gp or input.UserInputType ~= Enum.UserInputType.Touch or jIn then
			return
		end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if p.X < gui.AbsoluteSize.X * 0.5 then
			jIn, jO = input, p
			joy.Position = UDim2.fromOffset(p.X, p.Y)
			knob.Position = UDim2.fromScale(0.5, 0.5)
			joy.Visible = true
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if input ~= jIn then
			return
		end
		local d = Vector2.new(input.Position.X, input.Position.Y) - jO
		if d.Magnitude > 50 then
			d = d.Unit * 50
		end
		knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
		if d.Magnitude < 15 then
			stickDir = 0
		elseif math.abs(d.X) > math.abs(d.Y) then
			stickDir = if d.X > 0 then 1 else 2
		else
			stickDir = if d.Y > 0 then 3 else 4
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input == jIn then
			jIn = nil
			stickDir = 0
			joy.Visible = false
		end
	end)
end

local function curDir(): number
	if stickDir ~= 0 then
		return stickDir
	end
	local k = held[#held]
	return if k then keyDir[k] else 0
end

-- カメラ：盤面全体が画面に入る距離を計算（斜め上から固定）
local cam = workspace.CurrentCamera
local function placeCamera()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = Config.Camera.FOV
	local vp = cam.ViewportSize
	local aspect = math.max(vp.X, 1) / math.max(vp.Y, 1)
	local pitch = math.rad(Config.Camera.PITCH)
	local Wd = (B.W + 2) * T * Config.Camera.MARGIN
	local Dd = (B.H + 2) * T * Config.Camera.MARGIN
	local half = math.tan(math.rad(Config.Camera.FOV) / 2)
	local useH = 1 - Config.Camera.HUD_TOP
	-- 縦：奥行きの見かけの高さ＋壁の高さ / 横：盤面の幅
	local needV = (Dd * math.sin(pitch) + T * math.cos(pitch)) / 2 / (half * useH)
	local needH = Wd / 2 / (half * aspect)
	local dist = math.max(needV, needH)
	local center = wpos((B.W + 1) / 2, (B.H + 1) / 2, 0)
	local dir = Vector3.new(0, math.sin(pitch), math.cos(pitch))
	local pos = center + dir * dist
	-- HUD の分だけ少し下へずらす
	local shift = Vector3.new(0, 0, -1) * (Config.Camera.HUD_TOP * half * dist)
	cam.CFrame = CFrame.lookAt(pos + shift, center + shift)
end
placeCamera()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(placeCamera)

-- サーバーから
ev.OnClientEvent:Connect(function(m)
	if type(m) ~= "table" then
		return
	end
	if m.t == "init" then
		for _, b in bombs do
			b.part:Destroy()
		end
		bombs, passOK = {}, {}
		buildBoard(m.grid)
		for _, b in m.bombs do
			addBomb(b[1], b[2], b[3])
		end
		itemParts, warnParts = {}, {}
		for _, it in m.items do
			addItem(it[1], it[2], it[3])
		end
		for _, w in m.warn do
			addWarn(w[1], w[2])
		end
	elseif m.t == "warp" then
		mine.x, mine.y, mine.f = m.x, m.y, m.f
		mine.ready = true
		passOK = {}
		for k in bombs do
			if Grid.overlaps(mine.x, mine.y, k % 100, k // 100) then
				passOK[k] = true
			end
		end
	elseif m.t == "bomb" then
		addBomb(m.x, m.y, m.fuse)
	elseif m.t == "boom" then
		for _, b in m.bombs do
			local k = Grid.key(b[1], b[2])
			if bombs[k] then
				bombs[k].part:Destroy()
				bombs[k] = nil
			end
			passOK[k] = nil
		end
		for _, b in m.boxes do
			grid[b[1]][b[2]] = Grid.EMPTY
			local k = Grid.key(b[1], b[2])
			if cellParts[k] then
				cellParts[k]:Destroy()
				cellParts[k] = nil
			end
		end
		for _, d in m.drops do
			addItem(d[1], d[2], d[3])
		end
		blastFx(m.cells, m.dur)
	elseif m.t == "item" then
		addItem(m.x, m.y, m.kind)
	elseif m.t == "take" then
		removeItem(Grid.key(m.x, m.y))
	elseif m.t == "soulWarn" then
		addWarn(m.x, m.y)
	elseif m.t == "boxes" then
		for _, c in m.add do
			addBox(c[1], c[2])
		end
	elseif m.t == "burst" then
		burstFx(m.x, m.y, m.r)
	elseif m.t == "you" then
		mine.char, mine.team = m.char, m.team
		drawHp()
		hpLabel.BackgroundColor3 = if mine.team == 2 then Color3.fromRGB(20, 70, 90) else Color3.fromRGB(90, 24, 36)
	elseif m.t == "ready" then
		phase = "ready"
		showBig("READY", m.sec)
	elseif m.t == "go" then
		phase = "play"
		showBig("GO!", 1)
	elseif m.t == "result" then
		phase = "result"
		local res = if m.win == 0 then "引き分け" elseif m.win == mine.team then "勝利！" else "敗北…"
		showBig("TIME UP\n" .. res .. "\n撃破 " .. m.ko[1] .. " - " .. m.ko[2], Config.Match.RESULT, 40)
	elseif m.t == "dawn" then
		showBig("夜明け", 1.2, 36)
		for _, c in m.add do
			local x, y = c[1], c[2]
			grid[x][y] = Grid.WALL
			local k = Grid.key(x, y)
			if cellParts[k] then
				cellParts[k]:Destroy()
				cellParts[k] = nil
			end
			if bombs[k] then
				bombs[k].part:Destroy()
				bombs[k] = nil
			end
			removeItem(k)
			local h = T * 0.9
			local w = part(Vector3.new(T, h, T), CFrame.new(wpos(x, y, h / 2)), C.Dawn, world)
			w.Size = Vector3.new(T, 0.2, T)
			w.CFrame = CFrame.new(wpos(x, y, 0.1))
			game:GetService("TweenService"):Create(w, TweenInfo.new(0.3), { Size = Vector3.new(T, h, T), CFrame = CFrame.new(wpos(x, y, h / 2)) }):Play()
		end
	elseif m.t == "buffs" then
		local t = os.clock()
		buffEnd = {}
		for id, left in m.b do
			buffEnd[id] = t + left
		end
	elseif m.t == "hit" then
		if m.uid == me.UserId then
			mine.hp = m.hp
			drawHp()
		end
	elseif m.t == "down" then
		if m.uid == me.UserId then
			mine.down = true
		end
	end
end)

stateEv.OnClientEvent:Connect(function(list, info)
	if type(info) == "table" then
		phase = info[1]
		local sec = info[2]
		local tm = string.format("%d:%02d", sec // 60, sec % 60)
		if phase == "play" and sec <= Config.Match.DAWN_AT then
			tm = '<font color="#FF4F9A">' .. tm .. "</font>"
		elseif phase ~= "play" then
			tm = "-:--"
		end
		top.Text = '<font color="#FF6B6B">' .. info[3] .. "</font>  " .. tm .. '  <font color="#35D6E8">' .. info[4] .. "</font>"
	end
	local seen = {}
	for _, s in list do
		local uid = s[1]
		seen[uid] = true
		local a = avs[uid]
		if not a then
			a = newAv()
			a.x, a.y = s[2], s[3]
			-- 人は名前、CPU は「CPU」
			if uid > 0 then
				local pl = Players:GetPlayerByUserId(uid)
				a.who = if pl then pl.DisplayName else ""
			else
				a.who = "CPU"
			end
			avs[uid] = a
		end
		a.tx, a.ty = s[2], s[3]
		if uid ~= me.UserId then
			a.f = s[4]
		else
			mine.hp = s[5]
			mine.down = s[7] == 1
		end
		a.inv = s[6] == 1
		a.down = s[7] == 1
		a.team = s[9] or 1
		a.char = s[10] or 1
		if uid == me.UserId then
			mine.gauge = s[8] or 0
		end
	end
	drawHp()
	for uid, a in avs do
		if not seen[uid] and uid ~= me.UserId then
			a.body:Destroy()
			a.nose:Destroy()
			a.ring:Destroy()
			avs[uid] = nil
		end
	end
end)

local function blocked(cx: number, cy: number): boolean
	local col = grid[cx]
	local v = col and col[cy]
	if v == nil or v ~= Grid.EMPTY then
		return true
	end
	local k = Grid.key(cx, cy)
	-- 爆弾は、今その爆弾と少しでも重なっていれば通れる
	return bombs[k] ~= nil and not passOK[k] and not Grid.overlaps(mine.x, mine.y, cx, cy)
end

local sendT = 0
local lx, ly, lf = -1, -1, -1
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	dt = math.min(dt, 0.1)
	-- 自分の移動
	if mine.ready and not mine.down and phase == "play" then
		local d = curDir()
		if d ~= 0 then
			local v = FV[d]
			mine.f = d
			local mul = (Config.Characters[mine.char].speed or 1) * (if (buffEnd.speed or 0) > t then Config.Items.speed.mul else 1)
			mine.x, mine.y = Grid.step(mine.x, mine.y, v.X, v.Y, R.SPEED * mul * dt, blocked)
		end
		for k in passOK do
			if not bombs[k] or not Grid.overlaps(mine.x, mine.y, k % 100, k // 100) then
				passOK[k] = nil
			end
		end
		sendT += dt
		if sendT >= 1 / Config.Net.SEND_HZ and (mine.x ~= lx or mine.y ~= ly or mine.f ~= lf) then
			sendT = 0
			lx, ly, lf = mine.x, mine.y, mine.f
			posEv:FireServer(mine.x, mine.y, mine.f)
		end
	end
	-- 表示
	for uid, a in avs do
		if uid == me.UserId then
			a.x, a.y, a.f = mine.x, mine.y, mine.f
		else
			local k = math.min(1, dt * 12)
			a.x += (a.tx - a.x) * k
			a.y += (a.ty - a.y) * k
		end
		drawAv(a, t)
	end
	-- ゲージ・アイテム
	local full = mine.gauge >= Config.Gauge.MAX
	gFill.Size = UDim2.fromScale(math.clamp(mine.gauge / Config.Gauge.MAX, 0, 1), 1)
	gFill.BackgroundColor3 = if full and math.floor(t * 4) % 2 == 0 then C.GaugeFull else C.Gauge
	local spb = gui:FindFirstChild("Special") :: TextButton?
	if spb then
		spb.BackgroundColor3 = if full then C.GaugeFull else Color3.fromRGB(58, 46, 92)
	end
	drawBuffs(t)
	-- ソウル・アイテムはふわふわ
	for k, it in itemParts do
		local x, y = k % 100, k // 100
		local bob = if it.kind == "soul" then math.sin(t * 3 + k) * 0.4 else 0
		it.part.CFrame = CFrame.new(wpos(x, y, T * 0.35 + bob)) * CFrame.Angles(0, t * 1.5, 0)
	end
	-- 爆弾：ドクンドクンとふくらみ、最後の 0.5 秒は赤
	for _, b in bombs do
		local left = b.t1 - t
		local s = 1 + 0.08 * math.sin((t - b.t0) * 10)
		b.part.Size = Vector3.new(T * 0.7, T * 0.7, T * 0.7) * s
		b.part.Color = if left <= R.RED_AT then C.BombRed else C.Bomb
	end
end)
