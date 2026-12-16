--!strict
-- BOMB CLEANERS クライアント
-- 判定はサーバー。自分の移動だけ先に動かし、サーバーが確かめる（ずれたら戻される）
-- 表示：床は Texture、ほかはすべてドット絵（BillboardGui）。カメラは斜め上から固定
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local TS = game:GetService("TweenService")

local Config = require(RS:WaitForChild("Config"))
local Shared = RS:WaitForChild("Shared")
local Grid = require(Shared:WaitForChild("Grid"))
local Sprites = require(Shared:WaitForChild("Sprites")) :: any
local R, B, C = Config.Rule, Config.Board, Config.Colors
local T = B.TILE
local SS: { [string]: { any } } = Sprites.S
local IMG: { [string]: string } = Sprites.IMG
local SIN = math.sin(math.rad(Config.Camera.PITCH))

local me = Players.LocalPlayer
local pgui = me:WaitForChild("PlayerGui")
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

local function part(size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

------------------------------------------------------------------------
-- ドット絵（世界に立てる板）
------------------------------------------------------------------------
local anchorPart = part(Vector3.new(1, 1, 1), CFrame.new(), Color3.new(), workspace)
anchorPart.Name = "BC_Anchor"
anchorPart.Transparency = 1
local sprRoot = Instance.new("Folder")
sprRoot.Name = "BC_Sprites"
sprRoot.Parent = pgui

local function setImg(lbl: ImageLabel, name: string)
	local s = SS[name]
	if not s then
		return
	end
	lbl.Image = IMG[s[1]] or ""
	lbl.ImageRectOffset = Vector2.new(s[2], s[3])
	lbl.ImageRectSize = Vector2.new(s[4], s[5])
end

-- k：画素あたりのスタッド数。flat：床に寝かせた見え方（画面上でマスの中心に重なる）。fz：足元を手前へずらす量
type Spr = { bb: BillboardGui, img: ImageLabel, att: Attachment, name: string, k: number, w: number, h: number, ax: number, ay: number, flat: boolean, fz: number, sq: number? }

local function sprSet(o: Spr, name: string)
	if o.name == name then
		return
	end
	local s = SS[name]
	if not s then
		return
	end
	o.name = name
	setImg(o.img, name)
	if o.sq then
		-- 正方形の板にして、中の絵を回せるようにする（爆風）
		local sq = o.sq :: number
		o.w, o.h, o.ax, o.ay = sq, sq, 0.5, 0.5
		o.img.Size = UDim2.fromScale(1, s[5] / s[4])
	else
		o.w, o.h, o.ax, o.ay = s[4] * o.k, s[5] * o.k, s[6], s[7]
	end
	o.bb.Size = UDim2.fromScale(o.w, o.h)
end

local function newSpr(name: string, k: number, opt: { flat: boolean?, fz: number?, top: boolean?, sq: number?, z: number? }?): Spr
	local o = opt or {}
	local att = Instance.new("Attachment")
	att.Parent = anchorPart
	local bb = Instance.new("BillboardGui")
	bb.Adornee = att
	bb.LightInfluence = 0
	bb.MaxDistance = 100000
	bb.ResetOnSpawn = false
	bb.AlwaysOnTop = o.top == true
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	bb.Parent = sprRoot
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Parent = bb
	local s: Spr = { bb = bb, img = img, att = att, name = "", k = k, w = 1, h = 1, ax = 0.5, ay = 1, flat = o.flat == true, fz = o.fz or 0, sq = o.sq }
	sprSet(s, name)
	return s
end

local function sprAt(o: Spr, x: number, y: number, lift: number?)
	local l = lift or 0
	if o.flat then
		o.att.WorldPosition = Vector3.new(x * T, 0.05, y * T + o.h / 2 / SIN)
		o.bb.StudsOffset = Vector3.new(0, o.h / 2 + l, 0)
	else
		o.att.WorldPosition = Vector3.new(x * T, 0.05, y * T + o.fz)
		o.bb.StudsOffset = Vector3.new((0.5 - o.ax) * o.w, (o.ay - 0.5) * o.h + l, 0)
	end
end

local function sprKill(o: Spr?)
	if o then
		o.bb:Destroy()
		o.att:Destroy()
	end
end

-- 幅（スタッド）から k を出す
local function kForWidth(name: string, studs: number): number
	local s = SS[name]
	return if s then studs / s[4] else 0.05
end

-- 少しの間だけ出す絵（消えていく）
local function flash(name: string, x: number, y: number, k: number, dur: number, opt: { flat: boolean?, fz: number?, top: boolean?, sq: number? }?, grow: number?)
	local o = newSpr(name, k, opt)
	sprAt(o, x, y)
	local w0, h0 = o.w, o.h
	local g = grow or 1
	TS:Create(o.img, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
	if g ~= 1 then
		TS:Create(o.bb, TweenInfo.new(dur * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(w0 * g, h0 * g) }):Play()
	end
	task.delay(dur + 0.05, function()
		sprKill(o)
	end)
end

------------------------------------------------------------------------
-- 盤面
------------------------------------------------------------------------
local grid: { { number } } = {}
local cellSpr: { [number]: Spr } = {}
local bombs: { [number]: { spr: Spr, t0: number, t1: number } } = {}
local passOK: { [number]: boolean } = {}

local BOX_W = T * 1.0
local WALL_W = T * 1.04
local BOX_KINDS = { "box", "box", "box", "neonbox", "cardboard", "dumpster" }
local function boxName(x: number, y: number): string
	local h = (x * 7919 + y * 104729) % 97
	return BOX_KINDS[h % #BOX_KINDS + 1]
end

-- 床（盤面の下に大きな暗い土台、その上に市松模様の床）
local base = part(Vector3.new((B.W + 2) * T * 3, 1, (B.H + 2) * T * 3), CFrame.new(wpos((B.W + 1) / 2, (B.H + 1) / 2, -0.6)), Color3.fromRGB(14, 16, 34), workspace)
base.Name = "BC_Base"
base.Material = Enum.Material.SmoothPlastic
local floor = part(Vector3.new((B.W + 2) * T, 1, (B.H + 2) * T), CFrame.new(wpos((B.W + 1) / 2, (B.H + 1) / 2, -0.5)), Color3.new(1, 1, 1), workspace)
floor.Name = "BC_Floor"
do
	local tx = Instance.new("Texture")
	tx.Face = Enum.NormalId.Top
	tx.Texture = IMG.floor or ""
	tx.StudsPerTileU = T * 2
	tx.StudsPerTileV = T * 2
	tx.Parent = floor
end

local function newCell(x: number, y: number, v: number, edge: boolean): Spr?
	if v == Grid.WALL then
		local o = newSpr("hardLow", kForWidth("hardLow", WALL_W), { fz = T * 0.45 })
		if edge then
			o.img.ImageColor3 = Color3.fromRGB(150, 155, 185)
		end
		sprAt(o, x, y)
		return o
	elseif v == Grid.BOX then
		local nm = boxName(x, y)
		local o = newSpr(nm, kForWidth(nm, BOX_W), { fz = T * 0.45 })
		sprAt(o, x, y)
		return o
	end
	return nil
end

local function buildBoard(str: string)
	for _, o in cellSpr do
		sprKill(o)
	end
	cellSpr = {}
	world:ClearAllChildren()
	local W2 = B.W + 2
	for x = 0, B.W + 1 do
		grid[x] = {}
	end
	for y = 0, B.H + 1 do
		for x = 0, B.W + 1 do
			local i = y * W2 + x + 1
			local v = tonumber(string.sub(str, i, i)) or 0
			grid[x][y] = v
			local edge = x == 0 or y == 0 or x == B.W + 1 or y == B.H + 1
			local o = newCell(x, y, v, edge)
			if o then
				cellSpr[Grid.key(x, y)] = o
			end
		end
	end
end

-- 下からにゅっと出す
local function popUp(o: Spr, dur: number)
	local w, h = o.w, o.h
	o.bb.Size = UDim2.fromScale(w, h * 0.1)
	TS:Create(o.bb, TweenInfo.new(dur, Enum.EasingStyle.Back), { Size = UDim2.fromScale(w, h) }):Play()
end

-- 拾いもの（時限アイテム・ソウル）と、ソウルの予告の影
local ITEM_SPR: { [string]: string } = { fire = "fire", speed = "speed", bomb = "bombup", soul = "soul1" }
local itemSpr: { [number]: { spr: Spr, kind: string } } = {}
local warnSpr: { [number]: Spr } = {}
local function removeItem(k: number)
	if itemSpr[k] then
		sprKill(itemSpr[k].spr)
		itemSpr[k] = nil
	end
	if warnSpr[k] then
		sprKill(warnSpr[k])
		warnSpr[k] = nil
	end
end
local function addItem(x: number, y: number, kind: string)
	local k = Grid.key(x, y)
	removeItem(k)
	local nm = ITEM_SPR[kind] or "soul1"
	local o = newSpr(nm, kForWidth(nm, if kind == "soul" then T * 0.5 else T * 0.6), { fz = T * 0.3 })
	sprAt(o, x, y)
	popUp(o, 0.25)
	itemSpr[k] = { spr = o, kind = kind }
end
local function addWarn(x: number, y: number)
	local k = Grid.key(x, y)
	removeItem(k)
	local o = newSpr("shadow1", kForWidth("shadow1", T * 0.8), { flat = true })
	sprAt(o, x, y)
	warnSpr[k] = o
end
local function addBox(x: number, y: number)
	grid[x][y] = Grid.BOX
	local k = Grid.key(x, y)
	sprKill(cellSpr[k])
	local o = newCell(x, y, Grid.BOX, false) :: Spr
	cellSpr[k] = o
	popUp(o, 0.3)
end

-- 必殺技の演出：大きな星が広がる
local function burstFx(cx: number, cy: number, r: number)
	local n = r * 2 + 1
	flash("starburst", cx, cy, kForWidth("starburst", T * 1.2), 0.7, { flat = true, top = true }, n / 1.2)
end

------------------------------------------------------------------------
-- キャラ
------------------------------------------------------------------------
local CH_IDS = { "minato", "chloe", "rin", "serena" }
local CH_K = 0.047
local DIR_P = { "r_", "l_", "f_", "b_" }
type Av = {
	spr: Spr,
	ring: Spr,
	tag: BillboardGui,
	label: TextLabel,
	x: number,
	y: number,
	tx: number,
	ty: number,
	px: number,
	py: number,
	f: number,
	inv: boolean,
	down: boolean,
	downT: number,
	putT: number,
	walkT: number,
	moveT: number,
	team: number,
	char: number,
	hp: number,
	who: string,
}
local avs: { [number]: Av } = {}

local function newAv(): Av
	local s = newSpr("minato_f_idle1", CH_K, { fz = T * 0.2 })
	local ring = newSpr("ringRed", kForWidth("ringRed", T * 0.85), { flat = true })
	ring.img.ImageTransparency = 0.15
	local tag = Instance.new("BillboardGui")
	tag.Adornee = s.att
	tag.Size = UDim2.fromOffset(120, 30)
	tag.StudsOffset = Vector3.new(0, T * 1.55, 0)
	tag.AlwaysOnTop = true
	tag.LightInfluence = 0
	tag.MaxDistance = 100000
	tag.ResetOnSpawn = false
	tag.Parent = sprRoot
	local lb = Instance.new("TextLabel")
	lb.BackgroundTransparency = 1
	lb.Size = UDim2.fromScale(1, 1)
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 11
	lb.TextColor3 = Color3.new(1, 1, 1)
	lb.TextStrokeTransparency = 0.2
	lb.TextYAlignment = Enum.TextYAlignment.Bottom
	lb.Parent = tag
	return {
		spr = s,
		ring = ring,
		tag = tag,
		label = lb,
		x = 0,
		y = 0,
		tx = 0,
		ty = 0,
		px = 0,
		py = 0,
		f = 3,
		inv = false,
		down = false,
		downT = 0,
		putT = -10,
		walkT = 0,
		moveT = -10,
		team = 1,
		char = 1,
		hp = R.HP,
		who = "",
	}
end

local function killAv(a: Av)
	sprKill(a.spr)
	sprKill(a.ring)
	a.tag:Destroy()
end

local phase = "wait" -- 試合の様子（wait / ready / play / result）
local winTeam = -1

local function drawAv(a: Av, t: number, dt: number)
	local cid = CH_IDS[a.char] or "minato"
	-- 動いているか（少しの間は歩きのまま）
	local moved = math.abs(a.x - a.px) + math.abs(a.y - a.py)
	a.px, a.py = a.x, a.y
	if moved > 0.001 then
		a.moveT = t
		a.walkT += dt
	end
	local nm: string
	if a.down then
		local k = t - a.downT
		nm = if k < 0.5 then "faint1" elseif k < 1.2 then "faint2" else "faint3"
	elseif phase == "result" and winTeam == a.team then
		nm = if math.floor(t * 2.5) % 2 == 0 then "win1" else "win2"
	else
		local d = DIR_P[a.f] or "f_"
		if t - a.putT < 0.35 then
			nm = d .. (if t - a.putT < 0.15 then "put1" else "put2")
		elseif t - a.moveT < 0.12 then
			nm = d .. "walk" .. (math.floor(a.walkT * 9) % 4 + 1)
		else
			nm = d .. "idle" .. (math.floor(t * 2) % 2 + 1)
		end
	end
	sprSet(a.spr, cid .. "_" .. nm)
	sprAt(a.spr, a.x, a.y)
	sprAt(a.ring, a.x, a.y)
	sprSet(a.ring, if a.team == 2 then "ringBlue" else "ringRed")
	local blink = a.inv and (math.floor(t * 12) % 2 == 0)
	a.spr.img.ImageTransparency = if blink then 0.7 else 0
	local ch = Config.Characters[a.char] or Config.Characters[1]
	a.label.Text = if a.who ~= "" then a.who .. "\n" .. ch.name else ch.name
	a.label.TextColor3 = if a.team == 2 then Color3.fromRGB(120, 230, 255) else Color3.fromRGB(255, 150, 150)
end

-- 自分
local mine = { x = 1, y = 1, f = 3, ready = false, down = false, hp = R.HP, gauge = 0, char = Config.PLAYER_CHAR, team = 1 }
local buffEnd: { [string]: number } = {} -- 時限アイテムが切れる時刻（os.clock）
local myAv = newAv()
myAv.who = "あなた"
avs[me.UserId] = myAv

-- 爆弾
local BOMB_K = kForWidth("bomb2", T * 0.72)
local function killBomb(k: number)
	local b = bombs[k]
	if b then
		sprKill(b.spr)
		bombs[k] = nil
	end
end
local function addBomb(x: number, y: number, fuse: number)
	local k = Grid.key(x, y)
	killBomb(k)
	local o = newSpr("bomb1", BOMB_K, { fz = T * 0.25 })
	sprAt(o, x, y)
	bombs[k] = { spr = o, t0 = os.clock(), t1 = os.clock() + fuse }
	if Grid.overlaps(mine.x, mine.y, x, y) then
		passOK[k] = true
	end
end

-- 爆風：中心は十字、のびる先は帯、いちばん先は丸い先端（向きはとなりのマスから決める）
local function blastFx(cells: { { number } }, centers: { { number } }, dur: number)
	local set: { [number]: boolean } = {}
	for _, c in cells do
		set[Grid.key(c[1], c[2])] = true
	end
	local isC: { [number]: boolean } = {}
	for _, c in centers do
		isC[Grid.key(c[1], c[2])] = true
	end
	for _, c in cells do
		local x, y = c[1], c[2]
		local k = Grid.key(x, y)
		local L, Rr, U, D = set[Grid.key(x - 1, y)], set[Grid.key(x + 1, y)], set[Grid.key(x, y - 1)], set[Grid.key(x, y + 1)]
		local h = (L or Rr) and true or false
		local v = (U or D) and true or false
		local nm, rot = "blastC", 0
		if isC[k] or (h and v) then
			nm = "blastC"
		elseif h then
			if L and Rr then
				nm = "blastM"
			else
				nm, rot = "blastE", if Rr then 180 else 0
			end
		elseif v then
			if U and D then
				nm, rot = "blastM", 90
			else
				nm, rot = "blastE", if D then -90 else 90
			end
		end
		local o = newSpr(nm, 1, { flat = true, sq = T * 1.02 })
		o.img.Rotation = rot
		sprAt(o, x, y)
		TS:Create(o.img, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
		task.delay(dur + 0.05, function()
			sprKill(o)
		end)
	end
end

------------------------------------------------------------------------
-- HUD
------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BC_HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = pgui
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local joyGui = Instance.new("ScreenGui") -- スティックは画面の画素のまま
joyGui.Name = "BC_Joy"
joyGui.ResetOnSpawn = false
joyGui.IgnoreGuiInset = true
joyGui.Parent = pgui

local CREAM = Color3.fromRGB(255, 241, 201)
local NAVY = Color3.fromRGB(27, 31, 59)

local function uimg(name: string, parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.ScaleType = Enum.ScaleType.Fit
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	setImg(l, name)
	l.Parent = parent
	return l
end

local function utext(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Font = Enum.Font.GothamBlack
	l.TextSize = ts
	l.TextColor3 = col or CREAM
	l.TextStrokeColor3 = NAVY
	l.TextStrokeTransparency = 0
	l.Text = ""
	l.Parent = parent
	return l
end

-- 上のまん中：両チームの顔・撃破数・残り時間
local topBar = Instance.new("Frame")
topBar.BackgroundTransparency = 1
topBar.AnchorPoint = Vector2.new(0.5, 0)
topBar.Position = UDim2.new(0.5, 0, 0, 6)
topBar.Size = UDim2.fromOffset(600, 74)
topBar.Parent = gui

local timerImg = uimg("timer", topBar, UDim2.fromOffset(140, 76), UDim2.new(0.5, 0, 0, 0), Vector2.new(0.5, 0))
local timerTxt = utext(timerImg, UDim2.fromScale(0.8, 0.45), UDim2.fromScale(0.5, 0.66), 24, NAVY, Vector2.new(0.5, 0.5))
timerTxt.TextStrokeTransparency = 1
local koRed = utext(topBar, UDim2.fromOffset(50, 50), UDim2.new(0.5, -76, 0, 34), 34, Color3.fromRGB(255, 107, 107), Vector2.new(1, 0.5))
local koBlue = utext(topBar, UDim2.fromOffset(50, 50), UDim2.new(0.5, 76, 0, 34), 34, Color3.fromRGB(53, 214, 232), Vector2.new(0, 0.5))
koRed.Text, koBlue.Text = "0", "0"

type Slot = { frame: Frame, face: ImageLabel, ring: ImageLabel, hearts: { ImageLabel }, you: TextLabel }
local slots: { { Slot } } = { {}, {} }
for team = 1, 2 do
	for i = 1, Config.Match.TEAM_SIZE do
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(52, 70)
		local off = 132 + (i - 1) * 56
		f.Position = if team == 1 then UDim2.new(0.5, -off - 52, 0, 0) else UDim2.new(0.5, off, 0, 0)
		f.Parent = topBar
		local face = uimg("face_minato", f, UDim2.fromOffset(40, 40), UDim2.fromOffset(26, 26), Vector2.new(0.5, 0.5))
		Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
		face.BackgroundColor3 = NAVY
		face.BackgroundTransparency = 0
		local ring = uimg(if team == 1 then "faceRed" else "faceBlue", f, UDim2.fromOffset(52, 52), UDim2.fromOffset(0, 0))
		local hearts = {}
		for h = 1, R.HP do
			hearts[h] = uimg("heart", f, UDim2.fromOffset(16, 14), UDim2.fromOffset(2 + (h - 1) * 16, 54))
		end
		local you = utext(f, UDim2.fromOffset(52, 12), UDim2.fromOffset(26, -2), 11, Color3.fromRGB(255, 226, 92), Vector2.new(0.5, 0))
		you.Font = Enum.Font.GothamBold
		f.Visible = false
		slots[team][i] = { frame = f, face = face, ring = ring, hearts = hearts, you = you }
	end
end

local function drawSlots()
	local lists: { { Av } } = { {}, {} }
	local ids: { { number } } = { {}, {} }
	for uid, a in avs do
		local tm = if a.team == 2 then 2 else 1
		table.insert(ids[tm], uid)
	end
	for tm = 1, 2 do
		table.sort(ids[tm], function(p, q)
			return p > q
		end)
		for _, uid in ids[tm] do
			table.insert(lists[tm], avs[uid])
		end
		for i, sl in slots[tm] do
			local a = lists[tm][i]
			sl.frame.Visible = a ~= nil
			if a then
				setImg(sl.face, "face_" .. (CH_IDS[a.char] or "minato"))
				sl.face.ImageTransparency = if a.down then 0.55 else 0
				setImg(sl.ring, if a.down then "faceGray" elseif tm == 2 then "faceBlue" else "faceRed")
				for h, hi in sl.hearts do
					setImg(hi, if h <= a.hp then "heart" else "heartEmpty")
				end
				sl.you.Text = if a == myAv then "あなた" else ""
			end
		end
	end
end

-- まん中の大きい文字（READY / GO! / TIME UP / 結果）
local big = utext(gui, UDim2.fromOffset(600, 160), UDim2.fromScale(0.5, 0.45), 52, CREAM, Vector2.new(0.5, 0.5))
big.TextWrapped = true
big.Visible = false
local bigSeq = 0
local function showBig(txt: string, sec: number, size: number?)
	bigSeq += 1
	local my = bigSeq
	big.Text = txt
	big.TextSize = size or 52
	big.Visible = true
	local sc = big:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", big)
	sc.Scale = 1.6
	TS:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(sec, function()
		if bigSeq == my then
			big.Visible = false
		end
	end)
end

-- 右下：ハート・ゲージ・時限アイテム・ボタン
local pad = Instance.new("Frame")
pad.BackgroundTransparency = 1
pad.AnchorPoint = Vector2.new(1, 1)
pad.Position = UDim2.new(1, -14, 1, -14)
pad.Size = UDim2.fromOffset(250, 210)
pad.Parent = gui

local myHearts: { ImageLabel } = {}
for h = 1, R.HP do
	myHearts[h] = uimg("heart", pad, UDim2.fromOffset(30, 26), UDim2.fromOffset(40 + (h - 1) * 32, 0))
end
local gFrame = uimg("gaugeFrame", pad, UDim2.fromOffset(190, 42), UDim2.fromOffset(40, 30))
gFrame.ScaleType = Enum.ScaleType.Stretch
local gClip = Instance.new("Frame")
gClip.BackgroundTransparency = 1
gClip.ClipsDescendants = true
gClip.Position = UDim2.fromScale(0.04, 0.22)
gClip.Size = UDim2.fromScale(0, 0.58)
gClip.Parent = gFrame
local gFill = uimg("gaugeFill", gClip, UDim2.fromOffset(190 * 0.92, 42 * 0.58), UDim2.fromOffset(0, 0))
gFill.ScaleType = Enum.ScaleType.Stretch
local gGlow = uimg("gaugeFull", pad, UDim2.fromOffset(212, 62), UDim2.fromOffset(29, 20))
gGlow.ScaleType = Enum.ScaleType.Stretch
gGlow.Visible = false
uimg("starBadge", pad, UDim2.fromOffset(40, 40), UDim2.fromOffset(222, 31))

local buffRow = Instance.new("Frame")
buffRow.BackgroundTransparency = 1
buffRow.AnchorPoint = Vector2.new(1, 0)
buffRow.Position = UDim2.new(1, 0, 0, -44)
buffRow.Size = UDim2.fromOffset(240, 40)
buffRow.Parent = pad
local bl = Instance.new("UIListLayout")
bl.FillDirection = Enum.FillDirection.Horizontal
bl.HorizontalAlignment = Enum.HorizontalAlignment.Right
bl.Padding = UDim.new(0, 6)
bl.SortOrder = Enum.SortOrder.LayoutOrder
bl.Parent = buffRow
local buffIcons: { [string]: { f: Frame, t: TextLabel } } = {}
for i, id in Config.ITEM_ORDER do
	local f = Instance.new("Frame")
	f.LayoutOrder = i
	f.BackgroundColor3 = NAVY
	f.BackgroundTransparency = 0.25
	f.Size = UDim2.fromOffset(64, 38)
	f.Visible = false
	f.Parent = buffRow
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
	uimg(ITEM_SPR[id], f, UDim2.fromOffset(30, 30), UDim2.fromOffset(4, 4))
	local tl = utext(f, UDim2.fromOffset(28, 38), UDim2.fromOffset(34, 0), 18)
	buffIcons[id] = { f = f, t = tl }
end
local function drawBuffs(t: number)
	for id, b in buffIcons do
		local left = (buffEnd[id] or 0) - t
		b.f.Visible = left > 0 and not (left <= Config.ITEM_BLINK and math.floor(t * 6) % 2 == 0)
		if left > 0 then
			b.t.Text = tostring(math.ceil(left))
		end
	end
end

local function useSpecial()
	if mine.ready and not mine.down and mine.gauge >= Config.Gauge.MAX then
		ev:FireServer({ t = "special" })
	end
end

local function imgButton(name: string, size: number, pos: UDim2): ImageButton
	local b = Instance.new("ImageButton")
	b.BackgroundTransparency = 1
	b.ScaleType = Enum.ScaleType.Fit
	b.AnchorPoint = Vector2.new(1, 1)
	b.Size = UDim2.fromOffset(size, size)
	b.Position = pos
	setImg(b :: any, name)
	b.Parent = pad
	return b
end
local bombBtn = imgButton("btnBomb", 100, UDim2.new(1, 0, 1, 0))
local spBtn = imgButton("btnSp", 78, UDim2.new(1, -108, 1, -6))

local function drawHearts()
	for h, hi in myHearts do
		setImg(hi, if h <= mine.hp then "heart" else "heartEmpty")
	end
end
drawHearts()

local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
if not touch then
	local hint = utext(gui, UDim2.fromOffset(420, 20), UDim2.new(0.5, 0, 1, -8), 14, CREAM, Vector2.new(0.5, 1))
	hint.Font = Enum.Font.GothamBold
	hint.TextStrokeTransparency = 0.4
	hint.Text = "移動：WASD / 矢印　　爆弾：Space　　" .. Config.Special.NAME .. "：E"
end

-- 画面の大きさに合わせて HUD を縮める
local function fitHud()
	local vp = workspace.CurrentCamera.ViewportSize
	uiScale.Scale = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.55, 1.25)
end
fitHud()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHud)

------------------------------------------------------------------------
-- 入力
------------------------------------------------------------------------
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

local function press(b: ImageButton, on: string, off: string)
	setImg(b :: any, on)
	task.delay(0.12, function()
		setImg(b :: any, off)
	end)
end
bombBtn.Activated:Connect(function()
	press(bombBtn, "btnBombOn", "btnBomb")
	placeBomb()
end)
spBtn.Activated:Connect(function()
	useSpecial()
end)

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

-- スマホ：左半分のスティック（向きは4方向にまるめる）
if UIS.TouchEnabled then
	local joy = Instance.new("Frame")
	joy.BackgroundColor3 = Color3.new(1, 1, 1)
	joy.BackgroundTransparency = 0.8
	joy.AnchorPoint = Vector2.new(0.5, 0.5)
	joy.Size = UDim2.fromOffset(120, 120)
	joy.Visible = false
	joy.Parent = joyGui
	Instance.new("UICorner", joy).CornerRadius = UDim.new(1, 0)
	local knob = Instance.new("Frame")
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BackgroundTransparency = 0.35
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.fromOffset(50, 50)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.Parent = joy
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local jIn: InputObject? = nil
	local jO = Vector2.zero
	UIS.InputBegan:Connect(function(input, gp)
		if gp or input.UserInputType ~= Enum.UserInputType.Touch or jIn then
			return
		end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if p.X < joyGui.AbsoluteSize.X * 0.5 then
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

------------------------------------------------------------------------
-- カメラ：盤面全体が画面に入る距離を計算（斜め上から固定）
------------------------------------------------------------------------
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
	-- 縦：奥行きの見かけの高さ＋いちばん奥の壁の絵の高さ / 横：盤面の幅
	local needV = (Dd * math.sin(pitch) + T * 0.6) / 2 / (half * useH)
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

------------------------------------------------------------------------
-- サーバーから
------------------------------------------------------------------------
local function setCell(x: number, y: number, v: number)
	grid[x][y] = v
	local k = Grid.key(x, y)
	sprKill(cellSpr[k])
	cellSpr[k] = nil
end

ev.OnClientEvent:Connect(function(m)
	if type(m) ~= "table" then
		return
	end
	if m.t == "init" then
		for k in bombs do
			killBomb(k)
		end
		bombs, passOK = {}, {}
		for k in itemSpr do
			removeItem(k)
		end
		for k in warnSpr do
			removeItem(k)
		end
		buildBoard(m.grid)
		for _, b in m.bombs do
			addBomb(b[1], b[2], b[3])
		end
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
		local a = m.uid and avs[m.uid]
		if a then
			a.putT = os.clock()
		end
	elseif m.t == "boom" then
		for _, b in m.bombs do
			local k = Grid.key(b[1], b[2])
			killBomb(k)
			passOK[k] = nil
		end
		for _, b in m.boxes do
			local x, y = b[1], b[2]
			setCell(x, y, Grid.EMPTY)
			flash("boxBroken", x, y, kForWidth("boxBroken", T * 1.1), 0.45, { fz = T * 0.45 })
		end
		for _, d in m.drops do
			addItem(d[1], d[2], d[3])
		end
		blastFx(m.cells, m.bombs, m.dur)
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
		myAv.char, myAv.team = m.char, m.team
		drawHearts()
	elseif m.t == "ready" then
		phase = "ready"
		winTeam = -1
		showBig("READY", m.sec)
	elseif m.t == "go" then
		phase = "play"
		showBig("GO!", 1, 64)
	elseif m.t == "result" then
		phase = "result"
		winTeam = m.win
		local res = if m.win == 0 then "引き分け" elseif m.win == mine.team then "勝利！" else "敗北…"
		showBig("TIME UP\n" .. res .. "\n撃破 " .. m.ko[1] .. " - " .. m.ko[2], Config.Match.RESULT, 42)
	elseif m.t == "dawn" then
		showBig("夜明け", 1.2, 40)
		for _, c in m.add do
			local x, y = c[1], c[2]
			setCell(x, y, Grid.WALL)
			killBomb(Grid.key(x, y))
			removeItem(Grid.key(x, y))
			local o = newSpr("dawnwall", kForWidth("dawnwall", WALL_W), { fz = T * 0.45 })
			sprAt(o, x, y)
			popUp(o, 0.3)
			cellSpr[Grid.key(x, y)] = o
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
			drawHearts()
		end
		local a = avs[m.uid]
		if a then
			a.hp = m.hp
		end
	elseif m.t == "down" then
		if m.uid == me.UserId then
			mine.down = true
		end
		local a = avs[m.uid]
		if a and not a.down then
			a.down = true
			a.downT = os.clock()
		end
	end
end)

stateEv.OnClientEvent:Connect(function(list, info)
	if type(info) == "table" then
		phase = info[1]
		local sec = info[2]
		local warn = phase == "play" and sec <= Config.Match.DAWN_AT
		timerTxt.Text = if phase == "play" or phase == "ready" then string.format("%d:%02d", sec // 60, sec % 60) else "-:--"
		setImg(timerImg, if warn then "timerWarn" else "timer")
		timerTxt.TextColor3 = if warn then Color3.fromRGB(150, 20, 60) else NAVY
		koRed.Text, koBlue.Text = tostring(info[3]), tostring(info[4])
	end
	local seen = {}
	local t = os.clock()
	for _, s in list do
		local uid = s[1]
		seen[uid] = true
		local a = avs[uid]
		if not a then
			a = newAv()
			a.x, a.y = s[2], s[3]
			a.px, a.py = a.x, a.y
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
		a.hp = s[5]
		a.inv = s[6] == 1
		local dn = s[7] == 1
		if dn and not a.down then
			a.downT = t
		end
		a.down = dn
		a.team = s[9] or 1
		a.char = s[10] or 1
		if uid == me.UserId then
			mine.gauge = s[8] or 0
		end
	end
	drawHearts()
	for uid, a in avs do
		if not seen[uid] and uid ~= me.UserId then
			killAv(a)
			avs[uid] = nil
		end
	end
	drawSlots()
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

local FV = { Vector2.new(1, 0), Vector2.new(-1, 0), Vector2.new(0, 1), Vector2.new(0, -1) }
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
	-- キャラ
	for uid, a in avs do
		if uid == me.UserId then
			a.x, a.y, a.f = mine.x, mine.y, mine.f
		else
			local k = math.min(1, dt * 12)
			a.x += (a.tx - a.x) * k
			a.y += (a.ty - a.y) * k
		end
		drawAv(a, t, dt)
	end
	-- ゲージ・ボタン
	local full = mine.gauge >= Config.Gauge.MAX
	gClip.Size = UDim2.fromScale(0.92 * math.clamp(mine.gauge / Config.Gauge.MAX, 0, 1), 0.58)
	gGlow.Visible = full
	gGlow.ImageTransparency = if full then 0.15 + 0.25 * math.sin(t * 6) else 1
	setImg(spBtn :: any, if full then "btnSpFull" else "btnSp")
	drawBuffs(t)
	-- アイテムはふわふわ、ソウルは2コマ
	for k, it in itemSpr do
		local x, y = k % 100, k // 100
		if it.kind == "soul" then
			sprSet(it.spr, if math.floor(t * 3) % 2 == 0 then "soul1" else "soul2")
		end
		sprAt(it.spr, x, y, 0.35 + math.sin(t * 3 + k) * 0.35)
	end
	for k, o in warnSpr do
		sprSet(o, if math.floor(t * 4) % 2 == 0 then "shadow1" else "shadow2")
		sprAt(o, k % 100, k // 100)
	end
	-- 爆弾：火花がぱちぱち、最後の 0.5 秒は赤
	for k, b in bombs do
		local left = b.t1 - t
		local nm = if left <= R.RED_AT then "bombRed" else ("bomb" .. (math.floor((t - b.t0) * 6) % 3 + 1))
		sprSet(b.spr, nm)
		sprAt(b.spr, k % 100, k // 100)
	end
end)
