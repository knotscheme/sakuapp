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
local Stats = require(Shared:WaitForChild("Stats"))
local R, B = Config.Rule, Config.Board
local T = B.TILE
local SS: { [string]: { any } } = Sprites.S
local IMG: { [string]: string } = Sprites.IMG
local SIN = math.sin(math.rad(Config.Camera.PITCH))

local me = Players.LocalPlayer
-- ロード画面（ReplicatedFirst の部品を使う）
local LoadUI = require(game:GetService("ReplicatedFirst"):WaitForChild("Loading"):WaitForChild("LoadUI")) :: any
local tpLoad: ScreenGui? = nil
-- サーバー移動のあいだ出すロード画面（移った先でも同じ絵を出す）
local function showTpLoad(kind: string)
	if tpLoad then
		tpLoad:Destroy()
	end
	local g = LoadUI.make(kind)
	g.Parent = me:WaitForChild("PlayerGui")
	tpLoad = g
	pcall(function()
		game:GetService("TeleportService"):SetTeleportGui(g)
	end)
	task.delay(30, function()
		if tpLoad == g then
			g:Destroy()
			tpLoad = nil
		end
	end)
end
-- 音（効果音・BGM。自作のチップチューン）
local SND = require(Shared:WaitForChild("Sounds")) :: any
local sndGrp = Instance.new("SoundGroup")
sndGrp.Name = "BC_Sound"
sndGrp.Volume = 0.6
sndGrp.Parent = game:GetService("SoundService")
local sfxLast: { [string]: number } = {}
local vols = { bgm = 1, se = 1 } -- 設定の音量（0〜1）
-- 試合の音（ホーム画面にいるときは、ほかの人の試合の音は鳴らさない）
local MATCH_SND = { sfx_boom = true, sfx_down = true, sfx_full = true, sfx_go = true, sfx_hit = true, sfx_item = true, sfx_put = true, sfx_special = true, sfx_wall = true }
local atHome: () -> boolean = function()
	return false
end
local function sfx(name: string, vol: number?)
	local id = SND[name]
	if not id then
		return
	end
	if MATCH_SND[name] and atHome() then
		return
	end
	local now = os.clock()
	if now - (sfxLast[name] or 0) < 0.06 then
		return -- 同じ音が一度にたくさん鳴らないように
	end
	sfxLast[name] = now
	local snd = Instance.new("Sound")
	snd.SoundId = id
	snd.Volume = (vol or 0.7) * vols.se
	snd.SoundGroup = sndGrp
	snd.Parent = sndGrp
	snd:Play()
	snd.Ended:Once(function()
		snd:Destroy()
	end)
	task.delay(8, function()
		if snd.Parent then
			snd:Destroy()
		end
	end)
end
local bgm = Instance.new("Sound")
bgm.Looped = true
bgm.Volume = 0.35
bgm.SoundGroup = sndGrp
bgm.Parent = sndGrp
local bgmName = ""
local function playBgm(name: string)
	if name == bgmName then
		return
	end
	bgmName = name
	bgm:Stop()
	if name ~= "" and SND[name] then
		bgm.SoundId = SND[name]
		bgm:Play()
	end
end
local muted = false
local openPanelRef: (string) -> () = function() end
local onBoard: (any) -> () = function() end
local muteHome: (Instance) -> () = function() end

local function hideTpLoad()
	if tpLoad then
		tpLoad:Destroy()
		tpLoad = nil
	end
end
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
		-- 1枚絵（アトラスに入れていない大きめの絵）はそのまま使う
		if IMG[name] then
			lbl.Image = IMG[name]
			lbl.ImageRectOffset = Vector2.zero
			lbl.ImageRectSize = Vector2.zero
		end
		return
	end
	lbl.Image = IMG[s[1]] or ""
	lbl.ImageRectOffset = Vector2.new(s[2], s[3])
	lbl.ImageRectSize = Vector2.new(s[4], s[5])
end

-- 文字スタンプの一覧（2列。絵があれば絵、なければ文字）。えらぶとサーバーへ送って閉じる
local stampImgW = function(i: number, h: number): number
	local s = SS["stamp" .. i]
	if s then
		return math.floor(h * s[4] / s[5])
	end
	return 0
end
local function makeStampPick(parent: Instance, pos: UDim2, anchor: Vector2, tName: string?): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.fromRGB(20, 28, 60)
	f.BackgroundTransparency = 0.15
	f.AnchorPoint = anchor
	f.Position = pos
	local rows = math.ceil(#Config.Stamps / 2)
	f.Size = UDim2.fromOffset(2 * 150 + 3 * 6, rows * 52 + (rows + 1) * 6)
	f.Visible = false
	f.ZIndex = 20
	f.Parent = parent
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
	local fs = Instance.new("UIStroke")
	fs.Color = Color3.fromRGB(255, 210, 30)
	fs.Thickness = 2
	fs.Parent = f
	for i, txt in Config.Stamps do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		local b = Instance.new("ImageButton")
		b.BackgroundColor3 = Color3.fromRGB(255, 252, 235)
		b.BackgroundTransparency = 0.9
		b.Size = UDim2.fromOffset(150, 52)
		b.Position = UDim2.fromOffset(6 + col * 156, 6 + row * 58)
		b.ScaleType = Enum.ScaleType.Fit
		b.ZIndex = 21
		b.Parent = f
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
		if SS["stamp" .. i] then
			setImg(b :: any, "stamp" .. i)
		else
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Size = UDim2.fromScale(1, 1)
			l.Font = Enum.Font.GothamBlack
			l.TextSize = 16
			l.TextColor3 = Color3.fromRGB(255, 252, 235)
			l.Text = txt
			l.ZIndex = 22
			l.Parent = b
		end
		b.Activated:Connect(function()
			ev:FireServer({ t = tName or "stamp", i = i })
			f.Visible = false
		end)
	end
	return f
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
local bombs: { [number]: { spr: Spr, glow: Spr, t0: number, t1: number, pre: string, mv: { any }? } } = {}
local passOK: { [number]: boolean } = {}

local BOX_W = T * 1.0
local WALL_W = T * 1.04
-- 章ごとの見た目（1：路地裏、2：地下ゲームセンター）。サーバーの init で届く
local boardTheme = 1
local BOX_KINDS = { { "box", "box", "box", "neonbox", "cardboard", "dumpster" }, { "toybox", "partsbox", "crtstack", "toybox", "partsbox", "box" }, { "cargocrate", "barrels", "sacks", "cargocrate", "sacks", "box" }, { "luggage", "gifts", "flowers", "luggage", "gifts", "box" }, { "pctower", "cablecart", "partsboxes", "pctower", "partsboxes", "box" }, { "trunk", "books", "frames", "trunk", "books", "box" }, { "tarpcrate", "cones", "cases", "tarpcrate", "cases", "box" } }
local function boxName(x: number, y: number): string
	local h = (x * 7919 + y * 104729) % 97
	local kinds = BOX_KINDS[boardTheme] or BOX_KINDS[1]
	return kinds[h % #kinds + 1]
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
		local wn = if edge then "hardLow" elseif boardTheme == 2 then "arcade" elseif boardTheme == 3 then "container" elseif boardTheme == 4 then "pillar" elseif boardTheme == 5 then "rack" elseif boardTheme == 6 then "bookcase" elseif boardTheme == 7 then "barrier" else "hardLow"
		local o = newSpr(wn, kForWidth(wn, WALL_W), { fz = T * 0.45 })
		if edge then
			o.img.ImageColor3 = if boardTheme == 2 then Color3.fromRGB(150, 120, 190) elseif boardTheme == 3 then Color3.fromRGB(120, 150, 170) elseif boardTheme == 4 then Color3.fromRGB(190, 160, 150) elseif boardTheme == 5 then Color3.fromRGB(130, 160, 200) elseif boardTheme == 6 then Color3.fromRGB(170, 140, 120) elseif boardTheme == 7 then Color3.fromRGB(150, 150, 160) else Color3.fromRGB(150, 155, 185)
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
	local ftx = floor:FindFirstChildOfClass("Texture")
	if ftx then
		ftx.Texture = IMG[if boardTheme >= 2 then "floor" .. boardTheme else "floor"] or IMG.floor or ""
	end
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
local ITEM_SPR: { [string]: string } = { fire = "fire", speed = "speed", bomb = "bombup", soul = "soul1", glove = "itGlove", kick = "itKick", star = "itStar" }
-- 新しいアイテムの絵がまだないときの代わり（色を変えて区別）
local ITEM_ALT: { [string]: { any } } = { glove = { "bombup", Color3.fromRGB(120, 255, 140) }, kick = { "speed", Color3.fromRGB(255, 150, 60) }, star = { "starBadge", Color3.new(1, 1, 1) } }
local function itemImg(kind: string): (string, Color3?)
	local nm = ITEM_SPR[kind] or "soul1"
	if not SS[nm] and ITEM_ALT[kind] then
		return ITEM_ALT[kind][1], ITEM_ALT[kind][2]
	end
	return nm, nil
end
local itemSpr: { [number]: { spr: Spr, kind: string, glow: Spr?, spark: number? } } = {}
local warnSpr: { [number]: Spr } = {}
local function removeItem(k: number)
	if itemSpr[k] then
		sprKill(itemSpr[k].spr)
		sprKill(itemSpr[k].glow)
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
	local nm, tint = itemImg(kind)
	local o = newSpr(nm, kForWidth(nm, if kind == "soul" then T * 0.5 else T * 0.6), { fz = T * 0.3 })
	if tint then
		o.img.ImageColor3 = tint
	end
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
local CH_IDS
local avs: { [number]: Av }
local newAv
local killAv
local phase
local winTeam
local hideAv
local drawAv
local mine
local buffEnd: { [string]: number }
local myXb = 0 -- ボム数アップの数
local myStk: { [string]: number } = {} -- 重ねたアイテムの数
-- 強化ボード：bsp 速さ、dash うさぎの足（この時刻まで速い）、open/draw ボード画面（下で作る）
local BX = { bsp = 0, dash = 0, open = function(_c: string) end, draw = function() end, gOpen = function() end, gRes = function(_m: any) end, gDraw = function() end, pr = false, today = 0, gTabFree = nil :: TextLabel?, homeSnd = nil :: ImageLabel?, pz = nil :: any, stPick = function(_st: any) end, stJoin = function(_t: string, _a: () -> ()) end, actFace = {} :: { [string]: { number } } }
local myAv
local myArrow: BillboardGui? -- 自分の頭の上の矢印
local killBomb
local addBomb
local blastFx
do
	-- キャラ
	------------------------------------------------------------------------
	CH_IDS = {}
	for i, ch in Config.Characters do
		CH_IDS[i] = ch.id
	end
	local CH_K = 0.068 -- キャラを大きめに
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
		maxHp: number,
		who: string,
		hidden: boolean,
		ek: string?, -- ストーリーの敵
		skin: string?, -- 着ているスキンの絵の名前
	}
	avs = {}

	newAv = function(): Av
		local s = newSpr("minato_f_idle1", CH_K, { fz = T * 0.2 })
		local ring = newSpr("ringRed", kForWidth("ringRed", T * 0.85), { flat = true })
		ring.img.ImageTransparency = 0.15
		local tag = Instance.new("BillboardGui")
		tag.Adornee = s.att
		tag.Size = UDim2.fromOffset(120, 30)
		tag.StudsOffset = Vector3.new(0, T * 2.15, 0)
		tag.AlwaysOnTop = true
		tag.LightInfluence = 0
		tag.MaxDistance = 100000
		tag.ResetOnSpawn = false
		tag.Parent = sprRoot
		local lb = Instance.new("TextLabel")
		lb.BackgroundTransparency = 1
		lb.Size = UDim2.fromScale(1, 1)
		lb.Font = Enum.Font.GothamBold
		lb.TextSize = 12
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
			maxHp = R.HP,
			who = "",
			hidden = false,
		}
	end

	killAv = function(a: Av)
		sprKill(a.spr)
		sprKill(a.ring)
		a.tag:Destroy()
	end

	phase = "wait" -- 試合の様子（wait / ready / play / result）
	winTeam = -1

	hideAv = function(a: Av, on: boolean)
		a.hidden = on
		a.spr.bb.Enabled = not on
		a.ring.bb.Enabled = not on
		a.tag.Enabled = not on
		if a == myAv and myArrow then
			myArrow.Enabled = not on
		end
	end

	drawAv = function(a: Av, t: number, dt: number)
		if a.hidden then
			return
		end
		local cid = a.ek or a.skin or CH_IDS[a.char] or "minato"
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
		if a == myAv then
			-- 自分の足元は金色の輪（ふわっと光る）
			sprSet(a.ring, "ringYellow")
			a.ring.img.ImageTransparency = 0.25 * math.abs(math.sin(t * 4))
		else
			sprSet(a.ring, if a.team == 2 then "ringBlue" else "ringRed")
		end
		local blink = a.inv and (math.floor(t * 12) % 2 == 0)
		a.spr.img.ImageTransparency = if blink then 0.7 else 0
		local ch = Config.Characters[a.char] or Config.Characters[1]
		if a.ek then
			a.label.Text = (Config.Enemies[a.ek] or {}).name or ""
		else
			a.label.Text = if a.who ~= "" and a.who ~= "CPU" then a.who .. "\n" .. ch.name else ch.name
		end
		a.label.TextColor3 = if a.team == 2 then Color3.fromRGB(120, 230, 255) else Color3.fromRGB(255, 150, 150)
		if a == myAv then
			-- 自分：名前を黄色で大きく、頭の上に上下にゆれる矢印
			a.label.Text = "あなた"
			a.label.TextColor3 = Color3.fromRGB(255, 220, 40)
			a.label.TextSize = 17
			a.label.Font = Enum.Font.GothamBlack
			if myArrow then
				myArrow.StudsOffset = Vector3.new(0, T * (2.75 + 0.18 * math.abs(math.sin(t * 5))), 0)
				myArrow.Enabled = not a.down
			end
		end
	end

	-- 自分
	mine = { x = 1, y = 1, f = 3, ready = false, down = false, hp = R.HP, gauge = 0, char = Config.PLAYER_CHAR, team = 1, lv = 1, maxHp = R.HP, sp = "burst", coins = 0, inMatch = false }
	buffEnd = {} -- 時限アイテムが切れる時刻（os.clock）
	myAv = newAv()
	myAv.who = "あなた"
	myArrow = Instance.new("BillboardGui")
	myArrow.Adornee = myAv.spr.att
	myArrow.Size = UDim2.fromOffset(40, 30)
	myArrow.StudsOffset = Vector3.new(0, T * 2.75, 0)
	myArrow.AlwaysOnTop = true
	myArrow.LightInfluence = 0
	myArrow.MaxDistance = 100000
	myArrow.ResetOnSpawn = false
	myArrow.Parent = sprRoot
	do
		local ar = Instance.new("TextLabel")
		ar.BackgroundTransparency = 1
		ar.Size = UDim2.fromScale(1, 1)
		ar.Font = Enum.Font.GothamBlack
		ar.TextSize = 28
		ar.Text = "▼"
		ar.TextColor3 = Color3.fromRGB(255, 220, 40)
		ar.TextStrokeTransparency = 0
		ar.TextStrokeColor3 = Color3.fromRGB(40, 20, 0)
		ar.Parent = myArrow
	end
	avs[me.UserId] = myAv
	hideAv(myAv, true)

	-- 爆弾
	local BOMB_K = kForWidth("bomb2", T * 0.72)
	killBomb = function(k: number)
		local b = bombs[k]
		if b then
			sprKill(b.spr)
			sprKill(b.glow)
			bombs[k] = nil
		end
	end
	addBomb = function(x: number, y: number, fuse: number, sk: string?, big: boolean?, fx: number?, fy: number?)
		local k = Grid.key(x, y)
		killBomb(k)
		-- 足元の光（見やすくするため。爆発が近いと赤く速く点滅）
		local gl = newSpr("oSePillar", kForWidth("oSePillar", T * (if big then 1.9 else 0.95)), { flat = true })
		gl.img.ImageColor3 = Color3.fromRGB(255, 200, 90)
		gl.bb.Enabled = false -- 足元の膜は出さない（ボムは赤くなる絵で知らせる）
		sprAt(gl, x, y)
		local pre = if sk and sk ~= "" and SS["bomb_" .. sk .. "1"] then "bomb_" .. sk else "bomb"
		local o = newSpr(pre .. "1", BOMB_K * (if big then 2 else 1), { fz = T * 0.25 })
		sprAt(o, x, y)
		bombs[k] = { spr = o, glow = gl, t0 = os.clock(), t1 = os.clock() + fuse, pre = pre }
		if fx and fy and (fx ~= x or fy ~= y) then
			-- 投げた：放物線で飛んでくる
			bombs[k].mv = { fx, fy, x, y, os.clock(), 0.35, true }
		end
		if Grid.overlaps(mine.x, mine.y, x, y) then
			passOK[k] = true
		end
	end

	-- 爆風：中心は十字、のびる先は帯、いちばん先は丸い先端（向きはとなりのマスから決める）
	blastFx = function(cells: { { any } }, centers: { { number } }, dur: number)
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
			local bsk = c[3]
			if type(bsk) == "string" and bsk ~= "" and SS[nm .. "_" .. bsk] then
				nm = nm .. "_" .. bsk
				-- 飛び散る粒（中心だけ）
				if isC[k] and SS["pt_" .. bsk] then
					for pi = 1, 5 do
						local ang = pi * 1.2566 + math.random() * 0.6
						local d = 0.6 + math.random() * 0.5
						local pk = kForWidth("pt_" .. bsk, T * 0.32)
						local po = newSpr("pt_" .. bsk, pk, { fz = T * 0.3 })
						sprAt(po, x, y)
						po.img.Rotation = math.random(0, 359)
						local tx, ty = x + math.cos(ang) * d, y + math.sin(ang) * d
						local t0 = os.clock()
						task.spawn(function()
							while os.clock() - t0 < 0.55 and po.bb.Parent do
								local q = (os.clock() - t0) / 0.55
								sprAt(po, x + (tx - x) * q, y + (ty - y) * q)
								po.img.ImageTransparency = q * q
								task.wait()
							end
							sprKill(po)
						end)
					end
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
end
local gui
local uiScale
local CREAM
local NAVY
local uimg
local utext
local topBar
local timerImg
local timerTxt
local koRed
local koBlue
local slots: { { Slot } }
local drawSlots
local showBig
local gClip
local gGlow
local bl
local drawBuffs
local spBtn
local drawHearts
local curDir
do
	-- HUD
	------------------------------------------------------------------------
	gui = Instance.new("ScreenGui")
	gui.Name = "BC_HUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = pgui
	uiScale = Instance.new("UIScale")
	uiScale.Parent = gui
	local joyGui = Instance.new("ScreenGui") -- スティックは画面の画素のまま
	joyGui.Name = "BC_Joy"
	joyGui.ResetOnSpawn = false
	joyGui.IgnoreGuiInset = true
	joyGui.Parent = pgui

	CREAM = Color3.fromRGB(255, 241, 201)
	NAVY = Color3.fromRGB(27, 31, 59)

	uimg = function(name: string, parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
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

	utext = function(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?): TextLabel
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
	topBar = Instance.new("Frame")
	topBar.BackgroundTransparency = 1
	topBar.AnchorPoint = Vector2.new(0.5, 0)
	topBar.Position = UDim2.new(0.5, 0, 0, 6)
	topBar.Size = UDim2.fromOffset(600, 74)
	topBar.Parent = gui
	local topScale = Instance.new("UIScale")
	topScale.Scale = 0.8 -- 盤面を大きく見せるため、上の顔の列は少し小さく
	topScale.Parent = topBar

	timerImg = uimg("timer", topBar, UDim2.fromOffset(140, 76), UDim2.new(0.5, 0, 0, 0), Vector2.new(0.5, 0))
	timerTxt = utext(timerImg, UDim2.fromScale(0.8, 0.45), UDim2.fromScale(0.5, 0.66), 24, NAVY, Vector2.new(0.5, 0.5))
	timerTxt.TextStrokeTransparency = 1
	koRed = utext(topBar, UDim2.fromOffset(50, 50), UDim2.new(0.5, -76, 0, 34), 34, Color3.fromRGB(255, 107, 107), Vector2.new(1, 0.5))
	koBlue = utext(topBar, UDim2.fromOffset(50, 50), UDim2.new(0.5, 76, 0, 34), 34, Color3.fromRGB(53, 214, 232), Vector2.new(0, 0.5))
	koRed.Text, koBlue.Text = "0", "0"

	type Slot = { frame: Frame, face: ImageLabel, ring: ImageLabel, hearts: { ImageLabel }, you: TextLabel }
	slots = { {}, {} }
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
			for h = 1, 5 do
				hearts[h] = uimg("heart", f, UDim2.fromOffset(11, 10), UDim2.fromOffset(1 + (h - 1) * 10.2, 55))
			end
			local you = utext(f, UDim2.fromOffset(52, 12), UDim2.fromOffset(26, -2), 11, Color3.fromRGB(255, 226, 92), Vector2.new(0.5, 0))
			you.Font = Enum.Font.GothamBold
			f.Visible = false
			slots[team][i] = { frame = f, face = face, ring = ring, hearts = hearts, you = you }
		end
	end

	drawSlots = function()
		local lists: { { Av } } = { {}, {} }
		local ids: { { number } } = { {}, {} }
		for uid, a in avs do
			if not a.hidden then
				local tm = if a.team == 2 then 2 else 1
				table.insert(ids[tm], uid)
			end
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
					setImg(sl.face, "face_" .. (a.ek or a.skin or CH_IDS[a.char] or "minato"))
					sl.face.ImageTransparency = if a.down then 0.55 else 0
					setImg(sl.ring, if a.down then "faceGray" elseif tm == 2 then "faceBlue" else "faceRed")
					for h, hi in sl.hearts do
						hi.Visible = h <= a.maxHp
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
	showBig = function(txt: string, sec: number, size: number?)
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
	for h = 1, 5 do
		myHearts[h] = uimg("heart", pad, UDim2.fromOffset(30, 26), UDim2.fromOffset(40 + (h - 1) * 32, 0))
	end
	local gFrame = uimg("gaugeFrame", pad, UDim2.fromOffset(190, 42), UDim2.fromOffset(40, 30))
	gFrame.ScaleType = Enum.ScaleType.Stretch
	gClip = Instance.new("Frame")
	gClip.BackgroundTransparency = 1
	gClip.ClipsDescendants = true
	gClip.Position = UDim2.fromScale(0.04, 0.22)
	gClip.Size = UDim2.fromScale(0, 0.58)
	gClip.Parent = gFrame
	local gFill = uimg("gaugeFill", gClip, UDim2.fromOffset(190 * 0.92, 42 * 0.58), UDim2.fromOffset(0, 0))
	gFill.ScaleType = Enum.ScaleType.Stretch
	-- 絵のゲージは右が空いた形なので、明るい部分だけを使って端までのばす（満タンで端までうまる）
	local gr = SS.gaugeFill
	if gr then
		gFill.ImageRectOffset = Vector2.new(gr[2] + 56, gr[3] + 2)
		gFill.ImageRectSize = Vector2.new(92, gr[5] - 4)
	end
	-- 満タンの光は枠のうしろに（中の絵が見えないように）
	gGlow = uimg("gaugeFull", pad, UDim2.fromOffset(212, 62), UDim2.fromOffset(29, 20))
	gGlow.ScaleType = Enum.ScaleType.Stretch
	gGlow.Visible = false
	gGlow.ZIndex = 1
	gFrame.ZIndex = 2
	gClip.ZIndex = 3
	gFill.ZIndex = 3
	local gBadge = uimg("starBadge", pad, UDim2.fromOffset(40, 40), UDim2.fromOffset(222, 31))
	gBadge.ZIndex = 4

	local buffRow = Instance.new("Frame")
	buffRow.BackgroundTransparency = 1
	buffRow.AnchorPoint = Vector2.new(1, 0)
	buffRow.Position = UDim2.new(1, 0, 0, -44)
	buffRow.Size = UDim2.fromOffset(240, 40)
	buffRow.Parent = pad
	bl = Instance.new("UIListLayout")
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
		f.Size = UDim2.fromOffset(70, 38)
		f.Visible = false
		f.Parent = buffRow
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
		local inm, itint = itemImg(id)
		local ic = uimg(inm, f, UDim2.fromOffset(30, 30), UDim2.fromOffset(4, 4))
		if itint then
			ic.ImageColor3 = itint
		end
		local tl = utext(f, UDim2.fromOffset(34, 38), UDim2.fromOffset(34, 0), 16)
		buffIcons[id] = { f = f, t = tl }
	end
	drawBuffs = function(t: number)
		for id, b in buffIcons do
			if id == "bomb" then
				b.f.Visible = myXb > 0
				b.t.Text = "+" .. myXb
				continue
			end
			local left = (buffEnd[id] or 0) - t
			b.f.Visible = left > 0 and not (left <= Config.ITEM_BLINK and math.floor(t * 6) % 2 == 0)
			if left > 0 then
				local n = myStk[id] or 1
				b.t.Text = tostring(math.ceil(left)) .. (if n > 1 then "×" .. n else "")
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
	spBtn = imgButton("btnSp", 78, UDim2.new(1, -108, 1, -6))

	drawHearts = function()
		for h, hi in myHearts do
			hi.Visible = h <= mine.maxHp
			setImg(hi, if h <= mine.hp then "heart" else "heartEmpty")
		end
	end
	drawHearts()

	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	if not touch then
		local hint = utext(gui, UDim2.fromOffset(420, 20), UDim2.new(0.5, 0, 1, -8), 14, CREAM, Vector2.new(0.5, 1))
		hint.Font = Enum.Font.GothamBold
		hint.TextStrokeTransparency = 0.4
		hint.Text = "移動：WASD / 矢印　　爆弾：Space　　" .. "奥義：E"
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

	curDir = function(): number
		if stickDir ~= 0 then
			return stickDir
		end
		local k = held[#held]
		return if k then keyDir[k] else 0
	end

	------------------------------------------------------------------------
end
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
	local Dd = (B.H + 1) * T * Config.Camera.MARGIN -- 外壁は上下半分ずつ見切れてよい
	local half = math.tan(math.rad(Config.Camera.FOV) / 2)
	local useH = 1 - Config.Camera.HUD_TOP
	-- 縦：奥行きの見かけの高さ＋いちばん奥の壁の絵の高さ / 横：盤面の幅
	local needV = (Dd * math.sin(pitch) + T * 0.35) / 2 / (half * useH)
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
------------------------------------------------------------------------
local homeBtn
local rewardTxt
local homeGui
atHome = function()
	return homeGui ~= nil and homeGui.Enabled
end
local prof: any
local storyModeRef: () -> boolean
-- 協力レイド：いまのレイドID（レイド用サーバーのときだけ）・ボスの uid・届いた知らせを処理する関数
local coopRaid: string? = nil
local coopBossUid = 0
local onCoopQ: (any) -> () = function() end
local onCoopMsg: (any) -> () = function() end
local bossBarUpd: (any) -> () = function() end
local onStoryQs: (any) -> () = function() end
local askBox: (string, string, string, string, () -> (), () -> ()) -> () -- はい／いいえ の確認（チーム画面の入れかえなど）
local drawCoins: () -> ()
local treasureFx
local YEL = Color3.fromRGB(255, 210, 30)
local homeBtnMake
local card
local hroot
local actImg
local hui
do
	-- お宝・コイン・ホーム画面（フェーズ6）
	------------------------------------------------------------------------
	-- 試合中の左上：ホームへ戻るボタンとコイン
	homeBtn = Instance.new("ImageButton")
	homeBtn.BackgroundTransparency = 1
	homeBtn.ScaleType = Enum.ScaleType.Fit
	homeBtn.Size = UDim2.fromOffset(50, 50)
	homeBtn.Position = UDim2.fromOffset(10, 64)
	setImg(homeBtn :: any, "dHome")
	homeBtn.Parent = gui
	-- 音のオン・オフ（試合中はホームボタンの右、ホームでは右上）
	local muteBtns: { ImageButton } = {}
	local function drawMute()
		for _, b in muteBtns do
			b.ImageTransparency = if muted then 0.55 else 0
		end
		sndGrp.Volume = if muted then 0 else 0.6
		if BX.homeSnd then
			setImg(BX.homeSnd, if muted then "gSndOff" else "gSnd")
		end
	end
	local function muteBtn(parent: Instance, size: number, pos: UDim2, anchor: Vector2)
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.ScaleType = Enum.ScaleType.Fit
		b.Size = UDim2.fromOffset(size, size)
		b.Position = pos
		b.AnchorPoint = anchor
		setImg(b :: any, "btnMute")
		b.Parent = parent
		b.Activated:Connect(function()
			muted = not muted
			drawMute()
		end)
		table.insert(muteBtns, b)
	end
	muteBtn(homeBtn, 44, UDim2.new(1, 8, 0.5, 0), Vector2.new(0, 0.5))
	-- 文字スタンプ（ボタンで一覧を開いて、えらぶと頭の上に出る）
	local stBtn = Instance.new("ImageButton")
	stBtn.BackgroundTransparency = 1
	stBtn.ScaleType = Enum.ScaleType.Fit
	stBtn.Size = UDim2.fromOffset(44, 44)
	stBtn.AnchorPoint = Vector2.new(0, 0.5)
	stBtn.Position = UDim2.new(1, 60, 0.5, 0)
	setImg(stBtn :: any, "btnChat")
	stBtn.Parent = homeBtn
	local stList = makeStampPick(gui, UDim2.fromOffset(10, 176), Vector2.new(0, 0))
	stBtn.Activated:Connect(function()
		stList.Visible = not stList.Visible
	end)
	muteHome = function(parent: Instance)
		-- ホームの右上：白い四角に黒ふちの小さなボタン（下のメニューとそろえる）
		local function sq(x: number, glyph: string, onTap: () -> ()): ImageLabel
			local b = Instance.new("TextButton")
			b.Text = ""
			b.AutoButtonColor = true
			b.BackgroundColor3 = Color3.fromRGB(246, 241, 228)
			b.Size = UDim2.fromOffset(42, 42)
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, x, 0, 12)
			b.Parent = parent
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
			local st = Instance.new("UIStroke")
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Color = Color3.new(0, 0, 0)
			st.Thickness = 3
			st.Parent = b
			local g = uimg(glyph, b, UDim2.fromOffset(28, 28), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.5)
				onTap()
			end)
			return g
		end
		BX.homeSnd = sq(-16, "gSnd", function()
			muted = not muted
			drawMute()
		end)
		sq(-66, "gGear", function()
			openPanelRef("settings")
		end)
		drawMute()
	end
	local coinPlate = uimg("coinPlate", gui, UDim2.fromOffset(130, 50), UDim2.fromOffset(10, 118))
	local coinTxt = utext(coinPlate, UDim2.fromScale(0.62, 0.8), UDim2.fromScale(0.34, 0.1), 18)
	coinTxt.TextXAlignment = Enum.TextXAlignment.Left

	-- 結果のコイン
	rewardTxt = utext(gui, UDim2.fromOffset(600, 40), UDim2.fromScale(0.5, 0.66), 24, Color3.fromRGB(255, 226, 92), Vector2.new(0.5, 0.5))
	rewardTxt.Visible = false

	homeGui = Instance.new("ScreenGui")
	homeGui.Name = "BC_Home"
	homeGui.ResetOnSpawn = false
	homeGui.IgnoreGuiInset = true
	homeGui.DisplayOrder = 10
	homeGui.Parent = pgui

	prof = nil -- サーバーから届いたセーブデータ
	storyModeRef = function()
		return false
	end
	drawCoins = function() end

	treasureFx = function(x: number, y: number, kind: string, n: number, isMe: boolean)
		local o = newSpr(kind, kForWidth(kind, T * 0.55), { fz = T * 0.3, top = true })
		sprAt(o, x, y, 0.5)
		local lb: TextLabel? = nil
		if isMe then
			mine.coins += n
			drawCoins()
			local tb = Instance.new("BillboardGui")
			tb.Adornee = o.att
			tb.Size = UDim2.fromOffset(60, 24)
			tb.AlwaysOnTop = true
			tb.LightInfluence = 0
			tb.MaxDistance = 100000
			tb.Parent = o.bb
			local l = utext(tb, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 18, Color3.fromRGB(255, 226, 92))
			l.Text = "+" .. n
			lb = l
		end
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 0.9 do
				local k = (os.clock() - t0) / 0.9
				sprAt(o, x, y, 0.5 + k * 3)
				o.img.ImageTransparency = math.max(0, k - 0.5) * 2
				if lb then
					local tb = lb.Parent :: BillboardGui
					tb.StudsOffset = o.bb.StudsOffset + Vector3.new(0, o.h * 0.6, 0)
					lb.TextTransparency = math.max(0, k - 0.6) * 2.5
					lb.TextStrokeTransparency = lb.TextTransparency
				end
				task.wait()
			end
			sprKill(o)
		end)
	end

	-- 共通の部品
	YEL = Color3.fromRGB(255, 210, 30)
	homeBtnMake = function(parent: Instance, text: string, size: UDim2, pos: UDim2, anchor: Vector2?): (ImageButton, TextLabel)
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.ScaleType = Enum.ScaleType.Stretch
		b.Size = size
		b.Position = pos
		b.AnchorPoint = anchor or Vector2.zero
		setImg(b :: any, "dBtn")
		b.Parent = parent
		b.Activated:Connect(function()
			sfx("sfx_tap", 0.5)
		end)
		local l = utext(b, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.5, 0.5), 16, CREAM, Vector2.new(0.5, 0.5))
		l.TextScaled = true
		l.Text = text
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = 20
		c.Parent = l
		return b, l
	end
	card = function(parent: Instance, size: UDim2, pos: UDim2): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = NAVY
		f.BackgroundTransparency = 0.12
		f.Size = size
		f.Position = pos
		f.Parent = parent
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
		if SS.resPanel then
			-- 金の角のパネルの絵（9分割でのばす）
			f.BackgroundTransparency = 1
			local pnl = uimg("resPanel", f, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
			pnl.ScaleType = Enum.ScaleType.Slice
			pnl.SliceCenter = Rect.new(56, 56, SS.resPanel[4] - 56, SS.resPanel[5] - 56)
			pnl.SliceScale = 0.5
			pnl.ZIndex = 1
		else
			local st = Instance.new("UIStroke")
			st.Color = YEL
			st.Thickness = 2
			st.Parent = f
		end
		return f
	end

	-- 画面
	hroot = Instance.new("Frame")
	hroot.BackgroundColor3 = YEL
	hroot.Size = UDim2.fromScale(1, 1)
	hroot.Parent = homeGui
	local bgImg = Instance.new("ImageLabel")
	bgImg.BackgroundTransparency = 1
	bgImg.Image = IMG.home_bg or ""
	bgImg.ScaleType = Enum.ScaleType.Crop
	bgImg.Size = UDim2.fromScale(1, 1)
	bgImg.Parent = hroot
	actImg = Instance.new("ImageLabel")
	actImg.BackgroundTransparency = 1
	actImg.ScaleType = Enum.ScaleType.Fit
	actImg.AnchorPoint = Vector2.new(0.5, 1)
	actImg.Position = UDim2.fromScale(0.64, 1.04)
	actImg.Size = UDim2.fromScale(0.56, 1) -- 画面に収まる最大（足元だけタブの裏へ）
	actImg.Parent = hroot

	hui = Instance.new("Frame") -- ボタン類（UIScale で縮める）
	hui.BackgroundTransparency = 1
	hui.Size = UDim2.fromScale(1, 1)
	hui.Parent = hroot
	local hScale = Instance.new("UIScale")
	hScale.Parent = hui
	muteHome(hui)
	local placeTopLeft: () -> () = function() end
	local function fitHome()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.55, 1.25)
		hScale.Scale = sc
		placeTopLeft()
		-- UIScale で中身が大きく/小さくなるので、枠は逆に割って画面いっぱいにする
		hui.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitHome()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHome)

	-- 上：左にランクの札、右にコイン・ダイヤの白い板（下のメニューと同じマンガ風）
	local hCoin = Instance.new("Frame")
	hCoin.BackgroundTransparency = 1
	hCoin.Size = UDim2.fromOffset(440, 62)
	hCoin.Position = UDim2.fromOffset(14, 10)
	hCoin.Parent = hui
	local DARK = Color3.fromRGB(25, 25, 25)
	-- 白いななめの板：中身は左から「コイン ＋ ／ ダイヤ ＋」を詰めてならべ、板の長さも中身に合わせる
	local topBarImg = uimg("tabPlate", hCoin, UDim2.fromOffset(0, 42), UDim2.fromOffset(46, 4))
	topBarImg.ScaleType = Enum.ScaleType.Stretch
	topBarImg.AutomaticSize = Enum.AutomaticSize.X
	do
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 26)
		pad.PaddingRight = UDim.new(0, 30)
		pad.PaddingBottom = UDim.new(0, 4)
		pad.Parent = topBarImg
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Horizontal
		lay.VerticalAlignment = Enum.VerticalAlignment.Center
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Padding = UDim.new(0, 4)
		lay.Parent = topBarImg
	end
	local order = 0
	local function put(g: GuiObject)
		order += 1
		g.LayoutOrder = order
	end
	local function money(icon: string): TextLabel
		local ic = uimg(icon, topBarImg, UDim2.fromOffset(30, 30), UDim2.new())
		put(ic)
		local t = utext(topBarImg, UDim2.fromOffset(0, 26), UDim2.new(), 20, DARK)
		t.AutomaticSize = Enum.AutomaticSize.X
		t.TextStrokeTransparency = 1
		put(t)
		local plus = Instance.new("ImageButton")
		plus.BackgroundTransparency = 1
		plus.ScaleType = Enum.ScaleType.Fit
		plus.Size = UDim2.fromOffset(26, 26)
		setImg(plus :: any, "dPlus")
		plus.Parent = topBarImg
		put(plus)
		plus.Activated:Connect(function()
			openPanelRef("shop")
		end)
		return t
	end
	local hCoinTxt = money("dCoin")
	local slash = utext(topBarImg, UDim2.fromOffset(22, 34), UDim2.new(), 28, DARK)
	slash.TextStrokeTransparency = 1
	slash.Text = "/"
	put(slash)
	local hDiaTxt = money("icDia")
	placeTopLeft = function()
		local GS = game:GetService("GuiService")
		local ins = GS.TopbarInset
		local left = if ins.Max.X > 0 then ins.Min.X else 260
		local h = if ins.Max.Y > 0 then ins.Max.Y else 58
		-- 試合中：ロブロックスのボタンの下に縦にならべる（HUD は UIScale で縮むので割り戻す）
		local us = math.max(uiScale.Scale, 0.01)
		local gy = gui.AbsolutePosition.Y
		homeBtn.Position = UDim2.fromOffset(10 / us, (h + 6 - gy) / us)
		coinPlate.Position = UDim2.fromOffset(10 / us, (h + 6 - gy) / us + 54)
		-- 上の顔の列：ロブロックスのボタンにかかるなら右へずらす
		local center = gui.AbsolutePosition.X + gui.AbsoluteSize.X / 2
		local half = topBar.Size.X.Offset / 2 * us * 0.8
		local over = (left + 8) - (center - half)
		local room = (gui.AbsolutePosition.X + gui.AbsoluteSize.X) - (center + half) - 4
		local shift = math.clamp(over, 0, math.max(0, room))
		topBar.Position = UDim2.new(0.5, shift / us, 0, 6)
		-- ホーム：ボタンの右に（UIScale の分を割り戻す）
		local sc = math.max(hScale.Scale, 0.01)
		hCoin.Position = UDim2.fromOffset((left + 8) / sc, 4 / sc)
	end
	placeTopLeft()
	game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(placeTopLeft)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		task.defer(placeTopLeft)
	end)
	task.delay(1, placeTopLeft)
	-- リーダーランク：左の四角い札（上に RANK、大きな数字、下に細いゲージ）
	local rkPlate = Instance.new("Frame")
	rkPlate.BackgroundColor3 = Color3.fromRGB(246, 241, 228)
	rkPlate.Size = UDim2.fromOffset(50, 50)
	rkPlate.Position = UDim2.fromOffset(0, 0)
	rkPlate.ZIndex = 2
	rkPlate.Parent = hCoin
	Instance.new("UICorner", rkPlate).CornerRadius = UDim.new(0, 4)
	do
		local st = Instance.new("UIStroke")
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Color = Color3.new(0, 0, 0)
		st.Thickness = 3
		st.Parent = rkPlate
		local top = Instance.new("Frame")
		top.BackgroundColor3 = Color3.new(0, 0, 0)
		top.BorderSizePixel = 0
		top.Size = UDim2.new(1, 0, 0, 13)
		top.ZIndex = 2
		top.Parent = rkPlate
		local tl = utext(top, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 11, YEL)
		tl.TextStrokeTransparency = 1
		tl.ZIndex = 3
		tl.Text = "RANK"
	end
	local rkTxt = utext(rkPlate, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 13), 22, DARK)
	rkTxt.TextStrokeTransparency = 1
	rkTxt.ZIndex = 3
	local rkBar = Instance.new("Frame")
	rkBar.BackgroundColor3 = Color3.fromRGB(200, 192, 170)
	rkBar.BorderSizePixel = 0
	rkBar.Size = UDim2.new(1, -12, 0, 6)
	rkBar.Position = UDim2.new(0, 6, 1, -10)
	rkBar.ZIndex = 3
	rkBar.Parent = rkPlate
	Instance.new("UICorner", rkBar).CornerRadius = UDim.new(1, 0)
	local rkFill = Instance.new("Frame")
	rkFill.BackgroundColor3 = Color3.fromRGB(235, 150, 20)
	rkFill.BorderSizePixel = 0
	rkFill.Size = UDim2.fromScale(0, 1)
	rkFill.ZIndex = 3
	rkFill.Parent = rkBar
	Instance.new("UICorner", rkFill).CornerRadius = UDim.new(1, 0)
	drawCoins = function()
		local s = tostring(mine.coins)
		hCoinTxt.Text = s
		coinTxt.Text = s
		hDiaTxt.Text = tostring((prof and prof.dia) or 0)
		local rk = prof and prof.rk
		if rk then
			local need = Config.Rank.NEED_BASE + (rk.lv - 1) * Config.Rank.NEED_STEP
			rkTxt.Text = tostring(rk.lv)
			rkFill.Size = UDim2.fromScale(math.clamp(rk.xp / need, 0, 1), 1)
		else
			rkTxt.Text = "-"
		end
	end
	drawCoins()

end
local showTab: (string) -> ()
local pHome
local sub
local toast: (string) -> ()
local row
local btnState
local drawHome
local openHome
do
	-- 下：タブ
	local pages: { [string]: Frame } = {}
	local tabBtns: { [string]: ImageButton } = {}
	local curTab = "home"
	local TABS = { { "home", "ホーム", "mHome" }, { "plaza", "広場", "mPlaza" }, { "char", "キャラ", "mChar" }, { "story", "ストーリー", "mStory" }, { "battle", "対戦", "mBattle" }, { "gacha", "ガチャ", "mGacha" }, { "shop", "ショップ", "mShop" }, { "hideout", "アジト", "mHideout" } }
	-- マンガ風のななめの板をならべる（えらんでいるタブは黄色で少し上に出る）
	local tabBar = Instance.new("Frame")
	tabBar.BackgroundTransparency = 1
	tabBar.AnchorPoint = Vector2.new(0.5, 1)
	tabBar.Position = UDim2.new(0.5, 0, 1, -6)
	tabBar.Size = UDim2.fromOffset(#TABS * 100 + 10, 76)
	tabBar.Parent = hui
	showTab = function() end
	for i, tb in TABS do
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.ScaleType = Enum.ScaleType.Stretch
		b.Size = UDim2.fromOffset(106, 56)
		b.Position = UDim2.fromOffset((i - 1) * 100, 20)
		setImg(b :: any, "tabPlate")
		b.Parent = tabBar
		-- アイコンは板の上に少しはみ出す（どれも同じ箱・下そろえ）
		local ic = uimg(tb[3], b, UDim2.fromOffset(46, 38), UDim2.new(0.5, 0, 0, -12), Vector2.new(0.5, 0))
		ic.ZIndex = 2
		ic.Name = "ic"
		ic.ImageColor3 = Color3.fromRGB(246, 241, 228) -- 中の白は板の色に合わせる（黒い線はそのまま）
		local l = utext(b, UDim2.new(1, -16, 0, 18), UDim2.new(0.5, -2, 0, 28), 14, Color3.fromRGB(25, 25, 25), Vector2.new(0.5, 0))
		l.TextStrokeTransparency = 1
		l.ZIndex = 2
		l.Text = tb[2]
		if tb[1] == "gacha" then
			-- ガチャは目立たせる：アイコンがはねる・キラキラ・無料のときは赤い札
			TS:Create(ic, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, -17), Rotation = 8 }):Play()
			local sp = uimg("gfSpark", b, UDim2.fromOffset(22, 22), UDim2.new(1, -14, 0, 2), Vector2.new(0.5, 0.5))
			sp.ZIndex = 3
			TS:Create(sp, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(10, 10), Rotation = 90 }):Play()
			local ft = Instance.new("TextLabel")
			ft.BackgroundColor3 = Color3.fromRGB(230, 40, 60)
			ft.Size = UDim2.fromOffset(44, 20)
			ft.AnchorPoint = Vector2.new(0.5, 0.5)
			ft.Position = UDim2.new(0, 18, 0, 2)
			ft.Font = Enum.Font.GothamBlack
			ft.TextSize = 12
			ft.TextColor3 = Color3.new(1, 1, 1)
			ft.Text = "無料"
			ft.ZIndex = 5
			ft.Visible = false
			ft.Parent = b
			Instance.new("UICorner", ft).CornerRadius = UDim.new(0, 8)
			TS:Create(ft, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromOffset(50, 23) }):Play()
			BX.gTabFree = ft
		end
		tabBtns[tb[1]] = b
		b.Activated:Connect(function()
			if tb[1] == "gacha" then
				BX.gOpen()
				return
			end
			showTab(tb[1])
		end)
	end

	local function page(name: string): Frame
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.new(1, 0, 1, -100)
		f.Position = UDim2.fromOffset(0, 70)
		f.Visible = false
		f.Parent = hui
		pages[name] = f
		return f
	end

	-- ホーム：大きな「対戦スタート」
	pHome = page("home")
	-- ボタンのわくの内側に絵を入れて、下を暗くして文字を読みやすくする
	BX.btnArt = function(b: GuiObject, img: string, l: number, t: number, r: number, bt: number, inner: Color3?)
		local clip = Instance.new("Frame")
		clip.BackgroundColor3 = Color3.fromRGB(20, 16, 44)
		clip.ClipsDescendants = true
		clip.Position = UDim2.fromOffset(l, t)
		clip.Size = UDim2.new(1, -l - r, 1, -t - bt)
		clip.ZIndex = 1
		clip.Parent = b
		Instance.new("UICorner", clip).CornerRadius = UDim.new(0, 8)
		-- マンガ風のふち：外は黒、内側に細い線（下のメニューとそろえる）
		local os = Instance.new("UIStroke")
		os.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		os.Color = Color3.new(0, 0, 0)
		os.Thickness = 4
		os.Parent = clip
		local a = Instance.new("ImageLabel")
		a.BackgroundTransparency = 1
		a.ScaleType = Enum.ScaleType.Crop
		a.Image = IMG[img] or ""
		a.Size = UDim2.fromScale(1, 1)
		a.ZIndex = 1
		a.Parent = clip
		local sh = Instance.new("Frame")
		sh.BackgroundColor3 = Color3.new(0, 0, 0)
		sh.BorderSizePixel = 0
		sh.Size = UDim2.fromScale(1, 1)
		sh.ZIndex = 1
		sh.Parent = clip
		local gr = Instance.new("UIGradient")
		gr.Rotation = 90
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 0.15) })
		gr.Parent = sh
		local il = Instance.new("Frame")
		il.BackgroundTransparency = 1
		il.Position = UDim2.fromOffset(4, 4)
		il.Size = UDim2.new(1, -8, 1, -8)
		il.ZIndex = 2
		il.Parent = clip
		Instance.new("UICorner", il).CornerRadius = UDim.new(0, 5)
		local is = Instance.new("UIStroke")
		is.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		is.Color = inner or Color3.new(1, 1, 1)
		is.Thickness = 2
		is.Transparency = 0.15
		is.Parent = il
	end
	local startBtn = Instance.new("ImageButton")
	startBtn.BackgroundTransparency = 1
	startBtn.ScaleType = Enum.ScaleType.Stretch
	startBtn.Size = UDim2.fromOffset(340, 116)
	startBtn.Position = UDim2.new(0, 24, 0.33, -24)
	startBtn.Parent = pHome
	BX.btnArt(startBtn, "hb_battle", 0, 0, 0, 0, YEL)
	local sl = utext(startBtn, UDim2.new(1, -40, 0.3, 0), UDim2.new(0, 16, 0.64, 0), 34, YEL, Vector2.new(0, 0.5))
	sl.ZIndex = 3
	sl.TextXAlignment = Enum.TextXAlignment.Left
	sl.TextScaled = true
	local slc = Instance.new("UITextSizeConstraint")
	slc.MaxTextSize = 34
	slc.Parent = sl
	sl.Text = "チーム対戦"
	-- 説明はボタンの中に小さく
	sub = utext(startBtn, UDim2.new(1, -40, 0.15, 0), UDim2.new(0, 16, 0.87, 0), 13, CREAM, Vector2.new(0, 0.5))
	sub.ZIndex = 3
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextScaled = true
	local subc = Instance.new("UITextSizeConstraint")
	subc.MaxTextSize = 13
	subc.Parent = sub
	sub.Text = "オンラインで3対3　3分　撃破数で勝負"
	-- 名前の札（黄色い背景でも読めるように、暗い札の上にのせる）
	local namePlate = Instance.new("ImageLabel")
	namePlate.BackgroundTransparency = 1
	namePlate.ScaleType = Enum.ScaleType.Stretch
	namePlate.Size = UDim2.fromOffset(340, 64)
	namePlate.Position = UDim2.new(0, 24, 0.33, -96)
	setImg(namePlate, "dPlate")
	namePlate.Parent = pHome
	local hName = utext(namePlate, UDim2.new(1, -80, 0, 28), UDim2.fromOffset(34, 7), 22, Color3.new(1, 1, 1))
	hName.TextXAlignment = Enum.TextXAlignment.Left
	hName.TextScaled = true
	local hnc = Instance.new("UITextSizeConstraint")
	hnc.MaxTextSize = 22
	hnc.Parent = hName
	local hLv = utext(namePlate, UDim2.new(1, -80, 0, 20), UDim2.fromOffset(34, 35), 13, YEL)
	hLv.TextScaled = true
	local hLvC = Instance.new("UITextSizeConstraint")
	hLvC.MaxTextSize = 13
	hLvC.Parent = hLv
	-- 下の小さい四角ボタン2つ（ストーリー・協力レイド）
	local function tile(x: number, frame: string, icon: string, title: string, col: Color3): (ImageButton, TextLabel)
		-- icon はボタンの絵（hb_～）
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.ScaleType = Enum.ScaleType.Stretch
		b.Size = UDim2.fromOffset(166, 108)
		b.Position = UDim2.new(0, x, 0.33, 102)
		b.Parent = pHome
		-- ふちの内側（上下左右 約13）におさめる。英語など長い文字は自動で小さくなる
		BX.btnArt(b, icon, 0, 0, 0, 0, if frame == "dTileGold" then YEL else nil)
		local t = utext(b, UDim2.new(1, -20, 0, 22), UDim2.new(0.5, 0, 1, -44), 20, col, Vector2.new(0.5, 0))
		t.ZIndex = 3
		t.TextScaled = true
		local tc = Instance.new("UITextSizeConstraint")
		tc.MaxTextSize = 20
		tc.Parent = t
		t.Text = title
		local d = utext(b, UDim2.new(1, -20, 0, 15), UDim2.new(0.5, 0, 1, -21), 12, CREAM, Vector2.new(0.5, 0))
		d.ZIndex = 3
		d.TextScaled = true
		local dc = Instance.new("UITextSizeConstraint")
		dc.MaxTextSize = 12
		dc.Parent = d
		b.Activated:Connect(function()
			sfx("sfx_tap", 0.5)
		end)
		return b, d
	end
	-- つづきから（使用中のキャラの編の、次のステージ）
	local contBtn, contL = tile(24, "dTile", "hb_story", "ストーリー", CREAM)
	-- 協力レイド（みんなでボスをたおす）
	local raidBtn, raidL = tile(198, "dTileGold", "hb_raid", "協力レイド", YEL)
	raidL.Text = "みんなでボス討伐"
	local contStage: string? = nil
	local storyDiff = 1 -- ストーリーの難しさ（1 ノーマル・2 ハード・3 ベリーハード）
	local contWho = "minato" -- つづきの編のキャラ（ストーリーのないキャラを使っているときはミナト）

	-- キャラをタップすると一言
	local TALK = {
		minato = { "今日も現場、がんばろうね！", "足の速さなら、だれにも負けないよ！", "借金返すまで、休んでられないんだから！", "リーダー、次はどこ行く？" },
		chloe = { "準備は整っているわ。いつでもどうぞ。", "爆弾の配置は、計算がすべてよ。", "……学園のみんなには内緒よ？", "リーダー、判断が遅いわ。" },
		rin = { "新しいボム、試してみたいな。", "導火線、もうちょっと短くできるかも……。", "ここなら、ちょっと安心できるんだ。", "リーダー、この部品どこで拾ったの？" },
		serena = { "あら、何か用かしら？", "現場はね、片付けるついでに拾うものよ。", "焦らないの。いい仕事は余裕から生まれるわ。", "ふふ、少しはあなたを信用してあげる。" },
		hanachan = { "はなちん、きょうもがんばる！", "ピンクのヒョウさん、いっしょに走ろ！", "おやつのあとで、おそうじする〜！", "リーダー、はなちんのこと見てた？" },
		sanen = { "ぴょん！　今日もはねていくよ！", "この髪？　気合いで立ててるの。", "ボムをよけるのは、ジャンプが一番！", "リーダー、にんじん持ってない？" },
		nqserena = { "今夜のわたしは、女王さまよ。", "月の下なら、どんな現場もステージになるわ。", "王冠？　ちゃんと自分で磨いているの。", "リーダー、エスコートはまかせたわ。" },
		kaito = { "お届けものは、時間どおりに。", "夜の街なら、どの道も知ってる。", "このマフラー？　風を感じるためさ。", "リーダー、次の配達先はどこ？" },
		surao = { "……あ、音楽聞いてた。なに？", "ボムは、けるとよく飛ぶんだよね。", "頭の芽？　水やりはしなくていいよ。", "リーダー、ナイスパス待ってるよ。" },
	}
	local talkBtn = Instance.new("TextButton")
	talkBtn.Text = ""
	talkBtn.BackgroundTransparency = 1
	talkBtn.AnchorPoint = Vector2.new(0.5, 0.5)
	talkBtn.Position = UDim2.fromScale(0.66, 0.45)
	talkBtn.Size = UDim2.fromScale(0.36, 0.66)
	talkBtn.Parent = hroot
	local bubble = Instance.new("Frame")
	bubble.BackgroundColor3 = Color3.new(1, 1, 1)
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.Position = UDim2.fromScale(0.62, 0.8) -- 顔や上のバーにかぶらないよう、下のタブの少し上
	bubble.Size = UDim2.fromOffset(300, 54)
	bubble.Visible = false
	bubble.Parent = hroot
	Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 16)
	local bst = Instance.new("UIStroke")
	bst.Color = NAVY
	bst.Thickness = 3
	bst.Parent = bubble
	local bubbleL = utext(bubble, UDim2.new(1, -20, 1, -8), UDim2.fromScale(0.5, 0.5), 18, NAVY, Vector2.new(0.5, 0.5))
	bubbleL.TextStrokeTransparency = 1
	bubbleL.TextWrapped = true
	bubbleL.Font = Enum.Font.GothamBold
	local talkSeq, talkLast = 0, 0
	hLv.TextXAlignment = Enum.TextXAlignment.Left

	toast = function() end
	local function goPlay()
		ev:FireServer({ t = "play" })
		homeGui.Enabled = false
		-- 対戦のロード画面（チーム画面に入る前に見せる）
		local lg = LoadUI.make("vs")
		lg.Parent = pgui
		task.delay(2.2, function()
			LoadUI.fadeOut(lg, 0.4)
		end)
	end
	startBtn.Activated:Connect(goPlay)
	raidBtn.Activated:Connect(function()
		showTab("raid")
	end)
	contBtn.Activated:Connect(function()
		if contWho == "" then
			toast("このキャラのストーリーはありません。ストーリー画面でほかのキャラの編を遊べます")
			showTab("story")
		elseif contStage and prof then
			ev:FireServer({ t = "story", c = contStage, w = contWho, d = storyDiff })
			showTpLoad("story")
			toast("現場へ移動中…")
		end
	end)
	talkBtn.Activated:Connect(function()
		if not prof then
			return
		end
		local list = TALK[prof.sel] or TALK.minato
		local k = math.random(1, #list)
		if k == talkLast and #list > 1 then
			k = k % #list + 1
		end
		talkLast = k
		bubbleL.Text = list[k]
		bubble.Visible = true
		talkSeq += 1
		local my = talkSeq
		task.delay(3, function()
			if talkSeq == my then
				bubble.Visible = false
			end
		end)
	end)

	-- ストーリー（準備中）
	local pStory = page("story")
	-- 見出しは暗い帯の上に（黄色い背景でも読めるように）
	local stHeadBg = Instance.new("Frame")
	stHeadBg.BackgroundColor3 = NAVY
	stHeadBg.BackgroundTransparency = 0.15
	stHeadBg.AnchorPoint = Vector2.new(0.5, 0)
	stHeadBg.Position = UDim2.new(0.5, 0, 0, 2)
	stHeadBg.Size = UDim2.fromOffset(600, 38)
	stHeadBg.Parent = pStory
	Instance.new("UICorner", stHeadBg).CornerRadius = UDim.new(0, 12)
	local stHead = utext(pStory, UDim2.fromOffset(580, 34), UDim2.new(0.5, 0, 0, 4), 24, CREAM, Vector2.new(0.5, 0))
	stHead.Text = "第1章　ネオンの路地裏（ミナト編）"
	type SCard = { f: Frame, l: TextLabel, b: ImageButton, bl: TextLabel, gi: number, mb: ImageButton, mbl: TextLabel, bg: ImageLabel, foe: ImageLabel, shade: Frame, frame: ImageLabel, lock: ImageLabel, boss: ImageLabel, stars: { ImageLabel }, id: TextLabel, info: TextLabel }
	local storyCh = 0 -- 見ている章（0 なら「つづき」の章）
	local NCH = #Config.Chapters
	local stCards: { SCard } = {}
	-- 難しさ（敵の数）を選ぶ
	local diffBtns: { { b: ImageButton, l: TextLabel } } = {}
	local function drawDiff()
		for i, d in diffBtns do
			setImg(d.b :: any, if i == storyDiff then "dBtnOn" else "dBtn")
		end
	end
	for i, dc in Config.StoryDiff do
		local b, l = homeBtnMake(pStory, dc.name, UDim2.fromOffset(96, 40), UDim2.new(0.5, 132 + (i - 1) * 100, 0, 50))
		l.TextSize = 15
		b.Activated:Connect(function()
			storyDiff = i
			drawDiff()
			toast(dc.name .. "：敵 " .. dc.n .. " 人" .. (if dc.coin > 1 then "　コイン ×" .. dc.coin else ""))
		end)
		diffBtns[i] = { b = b, l = l }
	end
	drawDiff()
	local storyWho = "" -- ストーリーで選んでいるキャラ（空なら使用中のキャラ）
	local drawHomeRef: () -> () = function() end
	-- キャラ選び（だれの編を遊ぶか）
	type SPick = { b: ImageButton, face: ImageLabel, st: UIStroke }
	local stPicks: { SPick } = {}
	for i, c in Config.Characters do
		if c.noStory then
			continue
		end
		local b = Instance.new("ImageButton")
		b.AutoButtonColor = false
		b.BackgroundColor3 = NAVY
		b.BackgroundTransparency = 0.1
		b.Size = UDim2.fromOffset(56, 56)
		b.AnchorPoint = Vector2.new(0.5, 0)
		b.Position = UDim2.new(0.5, (i - 2.5) * 66, 0, 42)
		b.Parent = pStory
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = YEL
		st.Parent = b
		local face = uimg("face_" .. c.id, b, UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
		b.Activated:Connect(function()
			if prof and not prof.own[c.id] then
				toast(c.name .. "は" .. (if c.unlock and c.unlock.gacha then "ガチャで手に入ります" else (if c.unlock then c.unlock.text else "ストーリーをクリア") .. "すると仲間になります"))
				return
			end
			storyWho = c.id
			storyCh = 0
			drawHomeRef()
		end)
		stPicks[i] = { b = b, face = face, st = st }
	end
	local function curWho(): string
		if not prof then
			return "minato"
		end
		local function storyOk(id: string): boolean
			local ci = Stats.charIndex(id)
			return prof ~= nil and prof.own[id] == true and ci ~= nil and not Config.Characters[ci].noStory
		end
		if storyWho ~= "" and storyOk(storyWho) then
			return storyWho
		end
		return if storyOk(prof.sel) then prof.sel else "minato"
	end
	local function skey(who: string, id: string): string
		return if who == "minato" then id else who .. ":" .. id
	end
	-- 章の切りかえ（左右の矢印）
	local chArrows: { { b: ImageButton, l: TextLabel } } = {}
	for k, dir in { -1, 1 } do
		local ab, abl = homeBtnMake(pStory, if dir < 0 then "<" else ">", UDim2.fromOffset(44, 36), UDim2.new(0.5, dir * 330, 0, 2), Vector2.new(0.5, 0))
		ab.Activated:Connect(function()
			if ab.Active then
				storyCh = math.clamp(storyCh + dir, 1, NCH)
				drawHomeRef()
			end
		end)
		chArrows[k] = { b = ab, l = abl }
	end
	-- ステージカード（縦長。上の窓に章の絵と敵の顔、下に説明とボタン）
	local CW, CH = 160, 238
	for i = 1, 3 do
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(CW, CH)
		f.Position = UDim2.new(0.5, -114 + (i - 2) * 168, 0, 104)
		f.AnchorPoint = Vector2.new(0.5, 0)
		f.Parent = pStory
		-- 窓の中（枠の下に置く）
		local win = Instance.new("Frame")
		win.BackgroundColor3 = Color3.fromRGB(20, 18, 40)
		win.ClipsDescendants = true
		win.Position = UDim2.fromScale(0.1, 0.07)
		win.Size = UDim2.fromScale(0.8, 0.44)
		win.ZIndex = 1
		win.Parent = f
		local bgImg = Instance.new("ImageLabel")
		bgImg.BackgroundTransparency = 1
		bgImg.ScaleType = Enum.ScaleType.Crop
		bgImg.Size = UDim2.fromScale(1, 1)
		bgImg.ZIndex = 1
		bgImg.Parent = win
		local foe = uimg("por_thug_normal", win, UDim2.fromScale(0.62, 0.95), UDim2.fromScale(1.02, 1.04), Vector2.new(1, 1))
		foe.ZIndex = 2
		local shade = Instance.new("Frame")
		shade.BackgroundColor3 = Color3.new(0, 0, 0)
		shade.BackgroundTransparency = 0.45
		shade.Size = UDim2.fromScale(1, 1)
		shade.ZIndex = 3
		shade.Parent = win
		local frame = uimg("stCard", f, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		frame.ScaleType = Enum.ScaleType.Stretch
		frame.ZIndex = 4
		local lock = uimg("stLock", f, UDim2.fromOffset(48, 64), UDim2.fromScale(0.5, 0.29), Vector2.new(0.5, 0.5))
		lock.ZIndex = 6
		local boss = uimg("stBoss", f, UDim2.fromOffset(38, 38), UDim2.fromOffset(4, 4))
		boss.ZIndex = 6
		-- 星（取った数）
		local stars: { ImageLabel } = {}
		for k = 1, 3 do
			local e = uimg("resStarEmpty", f, UDim2.fromOffset(20, 20), UDim2.new(0.1, 3 + (k - 1) * 21, 0.51, -24))
			e.ZIndex = 5
			local full = uimg("resStar", e, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
			full.ZIndex = 6
			stars[k] = full
		end
		-- 帯の上にステージ番号
		local idL = utext(f, UDim2.new(1, -30, 0, 24), UDim2.new(0.5, 0, 0.565, 0), 20, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
		idL.ZIndex = 6
		-- 下のパネル：説明・報酬・ボタン
		local l = utext(f, UDim2.new(1, -30, 0, 15), UDim2.new(0.5, 0, 0, 150), 12, CREAM, Vector2.new(0.5, 0))
		l.ZIndex = 6
		local info = utext(f, UDim2.new(1, -30, 0, 13), UDim2.new(0.5, 0, 0, 166), 11, YEL, Vector2.new(0.5, 0))
		info.ZIndex = 6
		-- あそぶ：押すと「ひとりで／仲間を集める」をえらぶ
		local b, bl = homeBtnMake(f, "あそぶ", UDim2.fromOffset(120, 30), UDim2.new(0.5, 0, 0, 183), Vector2.new(0.5, 0))
		b.ZIndex = 6
		bl.ZIndex = 7
		b.Activated:Connect(function()
			local st = Config.Story[stCards[i].gi]
			if b.Active and st then
				BX.stPick(st)
			end
		end)
		local mb, mbl = b, bl
		stCards[i] = { f = f, l = l, b = b, bl = bl, gi = i, mb = mb, mbl = mbl, bg = bgImg, foe = foe, shade = shade, frame = frame, lock = lock, boss = boss, stars = stars, id = idL, info = info }
	end

	do
		-- あそび方をえらぶ（ひとりで／仲間を集める）。募集への参加もここから（使うキャラを選べる）
		local g = Instance.new("ScreenGui")
		g.Name = "BC_StPick"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 15
		g.Enabled = false
		g.Parent = pgui
		local dim = Instance.new("TextButton")
		dim.Text = ""
		dim.AutoButtonColor = false
		dim.BackgroundColor3 = Color3.new(0, 0, 0)
		dim.BackgroundTransparency = 0.45
		dim.Size = UDim2.fromScale(1, 1)
		dim.Parent = g
		local box = card(g, UDim2.fromOffset(540, 360), UDim2.fromScale(0.5, 0.5))
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		local us = Instance.new("UIScale")
		us.Parent = box
		local function fit()
			local vp = workspace.CurrentCamera.ViewportSize
			us.Scale = math.clamp(math.min(vp.X / 700, vp.Y / 460), 0.6, 1.3)
		end
		fit()
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
		local ttl = utext(box, UDim2.new(1, -30, 0, 28), UDim2.new(0.5, 0, 0, 14), 20, YEL, Vector2.new(0.5, 0))
		local sub = utext(box, UDim2.new(1, -30, 0, 18), UDim2.new(0.5, 0, 0, 44), 14, CREAM, Vector2.new(0.5, 0))
		-- 使うキャラ（仲間として参加するとき）
		local useT = utext(box, UDim2.fromOffset(110, 44), UDim2.new(0, 20, 0, 72), 13, CREAM)
		useT.TextXAlignment = Enum.TextXAlignment.Left
		useT.TextWrapped = true
		useT.Text = "使うキャラ\n（仲間のとき）"
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, -140, 0, 48)
		row.Position = UDim2.fromOffset(128, 70)
		row.Parent = box
		local ll = Instance.new("UIListLayout")
		ll.FillDirection = Enum.FillDirection.Horizontal
		ll.Padding = UDim.new(0, 4)
		ll.VerticalAlignment = Enum.VerticalAlignment.Center
		ll.Parent = row
		local function drawRow()
			for _, ch in row:GetChildren() do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
			-- 持っている数で顔の大きさを決める（はみ出さないように）
			local n = 0
			for _, c in Config.Characters do
				if prof and prof.own[c.id] then
					n += 1
				end
			end
			local fs = math.clamp(math.floor((392 - (n - 1) * 4) / math.max(n, 1)), 24, 42)
			for _, c in Config.Characters do
				if prof and prof.own[c.id] then
					local fb = Instance.new("ImageButton")
					fb.AutoButtonColor = false
					fb.BackgroundColor3 = NAVY
					fb.Size = UDim2.fromOffset(fs, fs)
					fb.Parent = row
					Instance.new("UICorner", fb).CornerRadius = UDim.new(1, 0)
					local stc = Instance.new("UIStroke")
					stc.Thickness = if prof.sel == c.id then 3 else 1
					stc.Color = if prof.sel == c.id then YEL else Color3.fromRGB(90, 90, 130)
					stc.Parent = fb
					local fc = uimg("face_" .. c.id, fb, UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
					Instance.new("UICorner", fc).CornerRadius = UDim.new(1, 0)
					fb.Activated:Connect(function()
						if prof then
							prof.sel = c.id
							ev:FireServer({ t = "sel", c = c.id })
							toast("使うキャラ：" .. c.name)
							drawRow()
						end
					end)
				end
			end
		end
		local cur: any = nil
		local join: any = nil
		local function opt(y: number, name: string, desc: string, act: () -> ()): (ImageButton, TextLabel, TextLabel)
			local ob, ol = homeBtnMake(box, name, UDim2.fromOffset(170, 54), UDim2.new(0, 24, 0, y))
			ol.TextSize = 20
			local d = utext(box, UDim2.fromOffset(276, 54), UDim2.new(0, 204, 0, y), 13, CREAM)
			d.TextXAlignment = Enum.TextXAlignment.Left
			d.TextWrapped = true
			d.Text = desc
			ob.Activated:Connect(function()
				g.Enabled = false
				act()
			end)
			return ob, ol, d
		end
		local soloB, _, soloD = opt(132, "ひとりで", "すぐに始まります。主人公はこの編のキャラです。", function()
			if cur then
				ev:FireServer({ t = "story", c = cur.id, w = curWho(), d = storyDiff })
				showTpLoad("story")
				toast("現場へ移動中…")
			end
		end)
		local _, grpL, grpD = opt(196, "仲間を集める", "", function()
			if join then
				join()
			elseif cur then
				ev:FireServer({ t = "storyQ", c = cur.id, w = curWho(), d = storyDiff })
			end
		end)
		local hint = utext(box, UDim2.new(1, -30, 0, 18), UDim2.new(0.5, 0, 0, 262), 12, Color3.fromRGB(170, 176, 220), Vector2.new(0.5, 0))
		local cb = homeBtnMake(box, "もどる", UDim2.fromOffset(130, 40), UDim2.new(0.5, 0, 1, -16), Vector2.new(0.5, 1))
		cb.Activated:Connect(function()
			g.Enabled = false
		end)
		dim.Activated:Connect(function()
			g.Enabled = false
		end)
		-- 自分のステージ：ひとりで／仲間を集める
		BX.stPick = function(st: any)
			cur, join = st, nil
			local ci = Stats.charIndex(curWho()) or 1
			local dn = Config.StoryDiff[storyDiff]
			ttl.Text = st.id .. "　" .. st.sub
			sub.Text = Config.Characters[ci].name .. "編　" .. (if dn then dn.name else "")
			soloB.Visible, soloD.Visible = true, true
			grpL.Text = "仲間を集める"
			grpD.Text = "最大" .. Config.Coop.MAX .. "人。そろうか " .. Config.Coop.QUEUE_WAIT .. " 秒で出発（そろわなくても出発）。集めた人は主人公、来てくれた人は上で選んだキャラです。"
			hint.Text = "ほかの人の募集は、右の「募集中」からタップで参加できます"
			drawRow()
			g.Enabled = true
		end
		-- 人の募集に参加：使うキャラを選んでから
		BX.stJoin = function(text: string, act: () -> ())
			cur, join = nil, act
			ttl.Text = "募集に参加"
			sub.Text = text
			soloB.Visible, soloD.Visible = false, false
			grpL.Text = "参加する"
			grpD.Text = "上で選んだキャラで参加します（主人公と同じキャラのときは別のキャラになります）。"
			hint.Text = ""
			drawRow()
			g.Enabled = true
		end
	end
	-- みんなで：自分の募集の様子と、募集中のストーリーの一覧
	local sBar = card(pStory, UDim2.fromOffset(240, 70), UDim2.new(0.5, 142, 0, 104))
	sBar.Visible = false
	local sTxt = utext(sBar, UDim2.new(1, -16, 0, 30), UDim2.fromOffset(8, 4), 14)
	sTxt.TextWrapped = true
	sTxt.TextXAlignment = Enum.TextXAlignment.Left
	sTxt.TextScaled = true
	local sCancel = homeBtnMake(sBar, "やめる", UDim2.fromOffset(100, 28), UDim2.new(0.5, 0, 1, -6), Vector2.new(0.5, 1))
	sCancel.Activated:Connect(function()
		ev:FireServer({ t = "coopCancel" })
	end)
	local sListT = utext(pStory, UDim2.fromOffset(240, 20), UDim2.new(0.5, 142, 0, 184), 13, YEL)
	sListT.Text = "募集中（タップで参加）"
	sListT.Visible = false
	-- 右の募集欄が出ていないときは、カードを真ん中に寄せる
	local function layStory()
		local side = sBar.Visible or sListT.Visible
		for i, sc in stCards do
			sc.f.Position = UDim2.new(0.5, (if side then -114 else 0) + (i - 2) * 168, 0, 104)
		end
	end
	sBar:GetPropertyChangedSignal("Visible"):Connect(layStory)
	sListT:GetPropertyChangedSignal("Visible"):Connect(layStory)
	layStory()
	type SQRow = { b: ImageButton, l: TextLabel, stage: string, who: string, d: number, run: number }
	local sRows: { SQRow } = {}
	for i = 1, 3 do
		local b, l = homeBtnMake(pStory, "", UDim2.fromOffset(240, 34), UDim2.new(0.5, 142, 0, 206 + (i - 1) * 38))
		b.Visible = false
		local row: SQRow = { b = b, l = l, stage = "", who = "minato", d = 1, run = 0 }
		b.Activated:Connect(function()
			if row.run > 0 then
				local id = row.run
				BX.stJoin(row.l.Text, function()
					ev:FireServer({ t = "storyRun", id = id })
					showTpLoad("story")
				end)
			elseif row.stage ~= "" then
				local c, w, d = row.stage, row.who, row.d
				BX.stJoin(row.l.Text, function()
					ev:FireServer({ t = "storyQ", c = c, w = w, d = d })
				end)
			end
		end)
		sRows[i] = row
	end
	local sQueued: string? = nil
	onStoryQs = function(list: any)
		local n = 0
		for _, e in (list or {}) do
			if n >= 3 then
				break
			end
			if e.k ~= sQueued then
				n += 1
				local r = sRows[n]
				local ci = Stats.charIndex(e.who or "minato") or 1
				r.stage, r.who, r.d, r.run = e.stage, e.who or "minato", e.d or 1, e.run or 0
				local dn = Config.StoryDiff[e.d or 1]
				r.l.Text = (if e.run then "途中参加　" else "参加　") .. Config.Characters[ci].name .. "編 " .. e.stage .. "　" .. (if dn then dn.name .. "　" else "") .. e.n .. "/" .. Config.Coop.MAX .. "人"
				r.b.Visible = true
			end
		end
		for i = n + 1, 3 do
			sRows[i].b.Visible = false
			sRows[i].stage = ""
			sRows[i].run = 0
		end
		sListT.Visible = n > 0
	end

	-- キャラ：4人のカード（使う・強化）
	local pChar = page("char")
	type CCard = { f: Frame, face: ImageLabel, art: ImageLabel, rib: ImageLabel, name: TextLabel, lv: TextLabel, trait: TextLabel, use: ImageButton, useL: TextLabel, up: ImageButton, upL: TextLabel, sk: ImageButton, skL: TextLabel, bd: ImageButton, bdL: TextLabel }
	-- スキン：キャラが着ているスキンの絵の名前（なければ nil）
	local function skinSpr(cid: string): string?
		local want = prof and prof.sk and prof.sk[cid]
		for _, sk in Config.Skins do
			if sk.id == want and sk.char == cid and prof.sku and prof.sku[sk.id] then
				return sk.spr
			end
		end
		return nil
	end
	local cCards: { CCard } = {}
	-- アクション絵の顔の位置（fx, fy：絵の中の顔の中心 0〜1、hf：顔の高さ ÷ 絵の高さ、ar：横 ÷ 縦）
	local ACT_FACE: { [string]: { number } } = {
		minato = { 0.47, 0.18, 0.2, 818 / 687 },
		minatokimono = { 0.38, 0.19, 0.19, 757 / 713 },
		chloe = { 0.56, 0.2, 0.17, 706 / 740 },
		chloegoth = { 0.36, 0.22, 0.17, 427 / 695 },
		rin = { 0.55, 0.18, 0.17, 551 / 696 },
		rinchina = { 0.56, 0.18, 0.15, 380 / 690 },
		serena = { 0.37, 0.15, 0.15, 824 / 710 },
		serenathief = { 0.34, 0.2, 0.13, 764 / 725 },
		hanachan = { 0.48, 0.27, 0.3, 672 / 687 },
		surao = { 0.5, 0.25, 0.2, 740 / 1024 },
		sanen = { 0.47, 0.3, 0.2, 0.75 },
		nqserena = { 0.6, 0.22, 0.15, 993 / 802 },
		kaito = { 0.5, 0.11, 0.17, 714 / 1024 },
	}
	BX.actFace = ACT_FACE
	-- 顔が窓の上のほう（リボンにかからない所）に、同じくらいの大きさで出るように置く
	local function placeAct(a: ImageLabel, id: string)
		local fdat = ACT_FACE[id] or { 0.5, 0.2, 0.18, 1 }
		-- 窓が高いとき（大きい画面）は少し大きく
		local wy = (a.Parent :: GuiObject).AbsoluteSize.Y
		local k = if wy > 150 then math.min(wy / 150, 1.5) else 1
		local h = 62 * k / fdat[3]
		a.Size = UDim2.fromOffset(h * fdat[4], h)
		a.AnchorPoint = Vector2.new(fdat[1], fdat[2])
		a.Position = UDim2.new(0.5, 0, 0, 56 * k)
		a:SetAttribute("act", id)
	end
	-- カードは横にスクロール（入りきるときは真ん中にそろえる）
	local cScroll = Instance.new("ScrollingFrame")
	cScroll.BackgroundTransparency = 1
	cScroll.BorderSizePixel = 0
	cScroll.Position = UDim2.fromOffset(12, 0)
	cScroll.Size = UDim2.new(1, -24, 1, -64)
	cScroll.ScrollingDirection = Enum.ScrollingDirection.X
	cScroll.CanvasSize = UDim2.new()
	cScroll.ScrollBarThickness = 0
	cScroll.ElasticBehavior = Enum.ElasticBehavior.Always
	cScroll.Parent = pChar
	-- 並べ方は自分で計算する（入りきるときは真ん中、入らないときは左はしから）
	local cFrames: { Frame } = {}
	local function layChars()
		local hs = hui:FindFirstChildOfClass("UIScale")
		local sc = math.max(if hs then hs.Scale else 1, 0.01) -- AbsoluteSize は縮んだあとの大きさなので割り戻す
		local w, h = cScroll.AbsoluteSize.X / sc, cScroll.AbsoluteSize.Y / sc
		local n = #cFrames
		local total = n * 168 + (n - 1) * 6
		local x0 = if total < w then math.floor((w - total) / 2) else 0
		local ch = math.clamp(h - 6, 240, 400)
		for i, f in cFrames do
			f.Size = UDim2.fromOffset(168, ch)
			f.Position = UDim2.fromOffset(x0 + (i - 1) * 174, 4)
		end
		cScroll.CanvasSize = UDim2.fromOffset(math.max(total, w), 0)
	end
	cScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(layChars)
	do
		local hs = hui:FindFirstChildOfClass("UIScale")
		if hs then
			hs:GetPropertyChangedSignal("Scale"):Connect(layChars)
		end
	end
	for i, c in Config.Characters do
		local CWD = 168
		-- 下のタブまで使う（小さい画面でも 296 より小さくしない）
		local f = card(cScroll, UDim2.fromOffset(CWD, 296), UDim2.fromOffset(0, 0))
		table.insert(cFrames, f)
		layChars()
		-- 上の窓：章の夜景の上に立ち絵（上半身が見える）
		local win = Instance.new("Frame")
		win.BackgroundColor3 = Color3.fromRGB(20, 18, 40)
		win.ClipsDescendants = true
		win.Position = UDim2.fromOffset(12, 12)
		win.Size = UDim2.new(1, -24, 1, -146)
		win.Parent = f
		Instance.new("UICorner", win).CornerRadius = UDim.new(0, 10)
		local wbg = Instance.new("ImageLabel")
		wbg.BackgroundTransparency = 1
		wbg.ScaleType = Enum.ScaleType.Crop
		wbg.Image = IMG["bg_ch" .. math.min(i * 2 - 1, 7) .. "_night"] or ""
		wbg.ImageColor3 = Color3.fromRGB(150, 150, 190)
		wbg.Size = UDim2.fromScale(1, 1)
		wbg.Parent = win
		local art = Instance.new("ImageLabel")
		art.BackgroundTransparency = 1
		art.ScaleType = Enum.ScaleType.Stretch
		art.Parent = win
		win:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local id = art:GetAttribute("act")
			if type(id) == "string" then
				placeAct(art, id)
			end
		end)
		-- 小さい顔（まだ仲間でないときのシルエット用に残す）
		local face = uimg("face_" .. c.id, f, UDim2.fromOffset(1, 1), UDim2.fromOffset(0, 0))
		face.Visible = false
		-- 名前はリボンの上
		local rib = uimg("resRibbonGray", f, UDim2.fromOffset(CWD - 4, 64), UDim2.new(0.5, 0, 1, -162), Vector2.new(0.5, 0))
		rib.ZIndex = 3
		local nm = utext(rib, UDim2.new(0.6, 0, 0.5, 0), UDim2.fromScale(0.5, 0.42), 20, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
		nm.ZIndex = 4
		nm.Text = c.name
		local lv = utext(f, UDim2.new(1, 0, 0, 20), UDim2.new(0, 0, 1, -106), 15, YEL)
		local tr = utext(f, UDim2.new(1, -24, 0, 32), UDim2.new(0, 12, 1, -87), 12)
		tr.TextWrapped = true
		local bw = (CWD - 28) / 2
		local use, useL = homeBtnMake(f, "使う", UDim2.fromOffset(bw, 36), UDim2.new(0, 12, 1, -48))
		local up, upL = homeBtnMake(f, "強化", UDim2.fromOffset(bw, 36), UDim2.new(1, -12 - bw, 1, -48))
		use.Activated:Connect(function()
			ev:FireServer({ t = "sel", c = c.id })
		end)
		up.Activated:Connect(function()
			ev:FireServer({ t = "up", c = c.id })
		end)
		-- 着がえ（押すたびに いつもの服 → 持っているスキン → … と切りかえ）
		-- 右はしに丸いアイコンを縦にならべる（顔にかからないように）
		local function rBtn(img: string, y: number): ImageButton
			local b = Instance.new("ImageButton")
			b.BackgroundTransparency = 1
			b.ScaleType = Enum.ScaleType.Fit
			b.Size = UDim2.fromOffset(38, 38)
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, -8, 0, y)
			b.ZIndex = 5
			setImg(b :: any, img)
			b.Parent = f
			return b
		end
		local sk = rBtn("btnSkin", 12)
		local skL = Instance.new("TextLabel") -- 名前は出さない（切りかえたときにお知らせ）
		local mySkins = {}
		for _, s2 in Config.Skins do
			if s2.char == c.id then
				table.insert(mySkins, s2)
			end
		end
		sk.Activated:Connect(function()
			if not prof then
				return
			end
			local opts = { "" }
			for _, s2 in mySkins do
				if prof.sku and prof.sku[s2.id] then
					table.insert(opts, s2.id)
				end
			end
			if #opts == 1 then
				local s2 = mySkins[1]
				toast("スキン「" .. s2.name .. "」は" .. s2.unlock.text .. "すると手に入ります")
				return
			end
			local cur = (prof.sk and prof.sk[c.id]) or ""
			local nxt = opts[1]
			for oi, o in opts do
				if o == cur then
					nxt = opts[oi % #opts + 1]
				end
			end
			prof.sk = prof.sk or {}
			prof.sk[c.id] = if nxt == "" then nil else nxt
			ev:FireServer({ t = "skin", c = c.id, k = nxt })
			local snm = "いつもの服"
			for _, s2 in mySkins do
				if s2.id == nxt then
					snm = s2.name
				end
			end
			toast("着がえ：" .. snm)
			drawHomeRef()
		end)
		-- 強化ボード（着がえの下）
		local bdB = rBtn("btnBoard", 54)
		local bdL = Instance.new("TextLabel")
		-- のこりポイントは左上の小さな赤丸
		local bdN = Instance.new("TextLabel")
		bdN.BackgroundColor3 = Color3.fromRGB(225, 40, 50)
		bdN.Size = UDim2.fromOffset(20, 20)
		bdN.AnchorPoint = Vector2.new(0.5, 0.5)
		bdN.Position = UDim2.new(0, 4, 0, 4)
		bdN.Font = Enum.Font.GothamBlack
		bdN.TextSize = 12
		bdN.TextColor3 = Color3.new(1, 1, 1)
		bdN.ZIndex = 7
		bdN.Visible = false
		bdN.Name = "bdN"
		bdN.Parent = bdB
		Instance.new("UICorner", bdN).CornerRadius = UDim.new(1, 0)
		bdB.Activated:Connect(function()
			BX.open(c.id)
		end)
		cCards[i] = { f = f, face = face, art = art, rib = rib, name = nm, lv = lv, trait = tr, use = use, useL = useL, up = up, upL = upL, sk = sk, skL = skL, bd = bdB, bdL = bdL }
	end

	-- アジト：雇う・必殺技
	local pHide = page("hideout")
	-- 1枚のパネルに「キャラ1人＝1行」（仲間の状態と奥義）。人数が増えたらスクロール
	local hideBox = card(pHide, UDim2.fromOffset(800, 330), UDim2.new(0.5, 0, 0, 34))
	hideBox.AnchorPoint = Vector2.new(0.5, 0)
	local hideRib = uimg("resRibbon", hideBox, UDim2.fromOffset(270, 90), UDim2.new(0.5, 0, 0, -44), Vector2.new(0.5, 0))
	hideRib.ScaleType = Enum.ScaleType.Stretch
	hideRib.ZIndex = 3
	local hideTitle = utext(hideRib, UDim2.new(0.62, 0, 0, 30), UDim2.new(0.5, 0, 0, 30), 20, NAVY, Vector2.new(0.5, 0.5))
	hideTitle.TextStrokeTransparency = 1
	hideTitle.ZIndex = 4
	hideTitle.Text = "仲間と奥義"
	local hideList = Instance.new("ScrollingFrame")
	hideList.BackgroundTransparency = 1
	hideList.BorderSizePixel = 0
	hideList.Position = UDim2.fromOffset(18, 40)
	hideList.Size = UDim2.new(1, -36, 1, -56)
	hideList.CanvasSize = UDim2.new()
	hideList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	hideList.ScrollBarThickness = 6
	hideList.ScrollBarImageColor3 = YEL
	hideList.ScrollingDirection = Enum.ScrollingDirection.Y
	hideList.Parent = hideBox
	local hll = Instance.new("UIListLayout")
	hll.Padding = UDim.new(0, 6)
	hll.SortOrder = Enum.SortOrder.LayoutOrder
	hll.Parent = hideList
	type HRow = { f: Frame, l: TextLabel, b: ImageButton, bl: TextLabel, lock: ImageLabel? }
	local hireRows: { [number]: HRow } = {}
	local spRows: { HRow } = {}
	for i, c in Config.Characters do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.fromRGB(14, 12, 34)
		f.BackgroundTransparency = 0.35
		f.Size = UDim2.new(1, -10, 0, 74)
		f.LayoutOrder = i
		f.Parent = hideList
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
		local fc = uimg("face_" .. c.id, f, UDim2.fromOffset(58, 58), UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5))
		Instance.new("UICorner", fc).CornerRadius = UDim.new(1, 0)
		local fs = Instance.new("UIStroke")
		fs.Color = YEL
		fs.Thickness = 2
		fs.Parent = fc
		-- 左：名前・持ち味・仲間になる条件
		local l = utext(f, UDim2.fromOffset(196, 66), UDim2.new(0, 76, 0.5, 0), 14, CREAM, Vector2.new(0, 0.5))
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextWrapped = true
		l.RichText = true
		-- まん中：加入ずみ／鍵
		local b, bl = homeBtnMake(f, "", UDim2.fromOffset(100, 34), UDim2.new(0, 330, 0.5, 0), Vector2.new(0.5, 0.5))
		local lock = uimg("stLock", f, UDim2.fromOffset(28, 38), UDim2.new(0, 330, 0.5, 0), Vector2.new(0.5, 0.5))
		b.Activated:Connect(function()
			if not (prof and prof.own[c.id]) then
				toast(c.name .. "は" .. (if c.unlock and c.unlock.gacha then "ガチャで手に入ります" else (if c.unlock then c.unlock.text else "ストーリーをクリア") .. "すると仲間になります"))
			end
		end)
		local sep = Instance.new("Frame")
		sep.BackgroundColor3 = YEL
		sep.BackgroundTransparency = 0.6
		sep.BorderSizePixel = 0
		sep.Position = UDim2.new(0, 392, 0.15, 0)
		sep.Size = UDim2.new(0, 2, 0.7, 0)
		sep.Parent = f
		-- 右：奥義
		local O = Config.Ougi[c.id]
		local sl = utext(f, UDim2.new(1, -414, 0, 66), UDim2.new(0, 404, 0.5, 0), 14, CREAM, Vector2.new(0, 0.5))
		sl.TextXAlignment = Enum.TextXAlignment.Left
		sl.TextWrapped = true
		sl.RichText = true
		sl.Text = "<font color=\"#FFD21E\"><b>奥義　" .. (if O then O.name else "") .. "</b></font>\n" .. (if O then O.desc else "")
		hireRows[i] = { f = f, l = l, b = b, bl = bl, lock = lock }
		spRows[i] = { f = f, l = sl, b = b, bl = bl }
	end

	-- on：押せる。sel：いま選ばれている（金色に光る）。どちらでもなければ灰色（押せない）
	btnState = function(b: ImageButton, l: TextLabel, text: string, on: boolean, sel: boolean?)
		l.Text = text
		b.Active = on
		b.AutoButtonColor = on
		setImg(b :: any, if sel then "dBtnOn" else "dBtn")
		b.ImageColor3 = if on or sel then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 140)
		l.TextTransparency = if on or sel then 0 else 0.4
	end

	-- ショップ：ボムの着せかえ（コインで買う・つける）
	local pShop = page("shop")
	local shopRib = uimg("resRibbon", pShop, UDim2.fromOffset(340, 60), UDim2.new(0.5, 0, 0, -8), Vector2.new(0.5, 0))
	shopRib.ScaleType = Enum.ScaleType.Stretch
	local shopTitle = utext(shopRib, UDim2.new(0.7, 0, 0, 22), UDim2.new(0.5, 0, 0, 20), 14, NAVY, Vector2.new(0.5, 0.5))
	shopTitle.TextStrokeTransparency = 1
	shopTitle.Text = "ボムの着せかえ（爆風の色も変わる）"
	type BCard = { b: ImageButton, bl: TextLabel, price: TextLabel, id: string, tile: ImageLabel, glow: ImageLabel, coin: ImageLabel }
	local bCards: { BCard } = {}
	-- ボムが増えても入るように、たてにスクロール
	local shopScroll = Instance.new("ScrollingFrame")
	shopScroll.BackgroundTransparency = 1
	shopScroll.BorderSizePixel = 0
	shopScroll.AnchorPoint = Vector2.new(0.5, 0)
	shopScroll.Position = UDim2.new(0.5, 0, 0, 50)
	shopScroll.Size = UDim2.new(0, 800, 1, -116)
	shopScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	shopScroll.CanvasSize = UDim2.new()
	shopScroll.ScrollBarThickness = 6
	shopScroll.ScrollBarImageColor3 = YEL
	shopScroll.Parent = pShop
	local bList = { { id = "", name = "いつものボム", price = 0 } }
	for _, b in Config.BombSkins do
		table.insert(bList, b)
	end
	for i, bk in bList do
		local col, rw = (i - 1) % 4, (i - 1) // 4
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(190, 150)
		f.Position = UDim2.fromOffset(4 + col * 198, rw * 155)
		f.Parent = shopScroll
		shopScroll.CanvasSize = UDim2.fromOffset(0, rw * 155 + 154)
		local tile = uimg("dTile", f, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		tile.ScaleType = Enum.ScaleType.Slice
		tile.SliceCenter = Rect.new(40, 40, 171, 106)
		tile.SliceScale = 0.7
		tile.ZIndex = 1
		-- うしろの光（つけているボムだけ回る）
		local glow = uimg("resBurst", f, UDim2.fromOffset(110, 110), UDim2.new(0.5, 0, 0, 38), Vector2.new(0.5, 0.5))
		glow.ImageTransparency = 0.35
		glow.Visible = false
		local bomb = uimg(if bk.id == "" then "bomb2" else "bomb_" .. bk.id .. (if bk.gacha then "1" else "2"), f, UDim2.fromOffset(62, 62), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
		bomb.ZIndex = 2
		local nm = utext(f, UDim2.new(1, -30, 0, 20), UDim2.new(0.5, 0, 0, 70), 15, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
		nm.Text = bk.name
		local pr = utext(f, UDim2.new(1, -30, 0, 17), UDim2.new(0.5, 0, 0, 90), 13, YEL, Vector2.new(0.5, 0))
		local coin = uimg("dCoin", f, UDim2.fromOffset(16, 16), UDim2.new(0.5, -40, 0, 90.5), Vector2.new(0.5, 0))
		coin.Visible = false
		local b, bl = homeBtnMake(f, "", UDim2.fromOffset(120, 32), UDim2.new(0.5, 0, 1, -10), Vector2.new(0.5, 1))
		local id, price, name = bk.id, bk.price, bk.name
		b.Activated:Connect(function()
			if not prof then
				return
			end
			prof.bsu = prof.bsu or {}
			if id == "" or prof.bsu[id] then
				if (prof.bs or "") ~= id then
					prof.bs = id
					ev:FireServer({ t = "bombSkin", k = id })
					toast(name .. "をつけた")
				end
			elseif bk.code or bk.gacha then
				toast(if bk.gacha then "ガチャで手に入ります" else "プレゼントのコードで手に入ります")
			elseif prof.coins >= price then
				ev:FireServer({ t = "buyBomb", k = id })
				toast(name .. "を買った！")
			else
				toast("コインが足りません（あと " .. (price - prof.coins) .. "）")
			end
		end)
		table.insert(bCards, { b = b, bl = bl, price = pr, id = id, tile = tile, glow = glow, coin = coin })
	end
	RunService.Heartbeat:Connect(function(dt)
		if pShop.Visible then
			for _, bc in bCards do
				if bc.glow.Visible then
					bc.glow.Rotation = (bc.glow.Rotation + dt * 30) % 360
				end
			end
		end
	end)
	local function drawShop()
		if not prof then
			return
		end
		local bsu = prof.bsu or {}
		local cur = prof.bs or ""
		for _, bc in bCards do
			local own = bc.id == "" or bsu[bc.id] == true
			local bk = nil
			for _, b in Config.BombSkins do
				if b.id == bc.id then
					bk = b
				end
			end
			local codeOnly = bk ~= nil and (bk.code ~= nil or bk.gacha == true)
			bc.price.Text = if own then "持っている" elseif codeOnly then (if bk and bk.gacha then "ガチャ限定" else "コード限定") else (if bk then tostring(bk.price) else "")
			bc.price.TextColor3 = if own then Color3.fromRGB(150, 230, 255) else YEL
			bc.coin.Visible = not own and not codeOnly
			setImg(bc.tile, if cur == bc.id then "dTileGold" else "dTile")
			bc.glow.Visible = cur == bc.id
			if cur == bc.id then
				btnState(bc.b, bc.bl, "つけている", false, true)
			elseif own then
				btnState(bc.b, bc.bl, "つける", true)
			elseif codeOnly then
				btnState(bc.b, bc.bl, if bk and bk.gacha then "ガチャで入手" else "コードで入手", false)
			else
				btnState(bc.b, bc.bl, "買う", prof.coins >= (if bk then bk.price else 0))
			end
		end
	end

	-- 協力レイドのページ
	local pRaid = page("raid")
	-- 見出し（リボン）と、ひとことの説明
	local raidRib = uimg("resRibbon", pRaid, UDim2.fromOffset(240, 58), UDim2.new(0.5, 0, 0, 0), Vector2.new(0.5, 0))
	raidRib.ScaleType = Enum.ScaleType.Stretch
	local raidTitle = utext(raidRib, UDim2.new(0.66, 0, 0, 22), UDim2.new(0.5, 0, 0, 20), 16, NAVY, Vector2.new(0.5, 0.5))
	raidTitle.TextStrokeTransparency = 1
	raidTitle.Text = "協力レイド"
	local raidSub = utext(pRaid, UDim2.fromOffset(600, 18), UDim2.new(0.5, 0, 0, 58), 13, CREAM, Vector2.new(0.5, 0))
	raidSub.Text = "最大3人でボスをたおしてコインをかせごう（足りない分は CPU が味方）"
	local raidBack = homeBtnMake(pRaid, "もどる", UDim2.fromOffset(90, 34), UDim2.new(0, 12, 0, 12))
	raidBack.Activated:Connect(function()
		showTab("home")
	end)
	type RCard = { b: ImageButton, bl: TextLabel, sub: TextLabel, r: any, shade: Frame, lock: ImageLabel, foe: ImageLabel }
	local rCards: { RCard } = {}
	local queued: string? = nil
	local openOf: { [string]: boolean } = {}
	-- ボスのカード（ストーリーのカードと同じ枠）を横にならべる。多いときは横にスクロール
	local rList = Instance.new("ScrollingFrame")
	rList.BackgroundTransparency = 1
	rList.BorderSizePixel = 0
	rList.AnchorPoint = Vector2.new(0.5, 0)
	rList.Position = UDim2.new(0.5, 0, 0, 82)
	rList.Size = UDim2.fromOffset(900, 282)
	rList.CanvasSize = UDim2.new()
	rList.AutomaticCanvasSize = Enum.AutomaticSize.X
	rList.ScrollingDirection = Enum.ScrollingDirection.X
	rList.ScrollBarThickness = 6
	rList.ScrollBarImageColor3 = YEL
	rList.Parent = pRaid
	local rll = Instance.new("UIListLayout")
	rll.FillDirection = Enum.FillDirection.Horizontal
	rll.Padding = UDim.new(0, 12)
	rll.SortOrder = Enum.SortOrder.LayoutOrder
	rll.Parent = rList
	for i, r in Config.Coop.Raids do
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(180, 270)
		f.LayoutOrder = i
		f.Parent = rList
		local win = Instance.new("Frame")
		win.BackgroundColor3 = Color3.fromRGB(20, 18, 40)
		win.ClipsDescendants = true
		win.Position = UDim2.fromScale(0.1, 0.07)
		win.Size = UDim2.fromScale(0.8, 0.44)
		win.Parent = f
		local bgI = Instance.new("ImageLabel")
		bgI.BackgroundTransparency = 1
		bgI.ScaleType = Enum.ScaleType.Crop
		bgI.Image = IMG["bg_ch" .. r.ch .. "_night"] or ""
		bgI.Size = UDim2.fromScale(1, 1)
		bgI.Parent = win
		local foe = uimg("por_" .. r.boss .. "_normal", win, UDim2.fromScale(0.95, 1.0), UDim2.fromScale(0.5, 1.03), Vector2.new(0.5, 1))
		local shade = Instance.new("Frame")
		shade.BackgroundColor3 = Color3.new(0, 0, 0)
		shade.BackgroundTransparency = 0.45
		shade.Size = UDim2.fromScale(1, 1)
		shade.Parent = win
		local frame = uimg("stCardBoss", f, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		frame.ScaleType = Enum.ScaleType.Stretch
		local lock = uimg("stLock", f, UDim2.fromOffset(50, 66), UDim2.fromScale(0.5, 0.29), Vector2.new(0.5, 0.5))
		-- 帯：第何章
		local chL = utext(f, UDim2.new(1, -30, 0, 24), UDim2.new(0.5, 0, 0.565, 0), 20, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
		chL.Text = "第" .. r.ch .. "章"
		-- 下のパネル：ボスの名前・報酬・説明・ボタン
		local en = Config.Enemies[r.boss]
		local nm = utext(f, UDim2.new(1, -34, 0, 18), UDim2.new(0.5, 0, 0, 170), 15, CREAM, Vector2.new(0.5, 0))
		nm.Text = if en then en.name else ""
		local rwd = utext(f, UDim2.new(1, -34, 0, 17), UDim2.new(0.5, 0, 0, 189), 15, YEL, Vector2.new(0.5, 0))
		rwd.Text = r.coins .. " コイン"
		local sub = utext(f, UDim2.new(1, -34, 0, 14), UDim2.new(0.5, 0, 0, 207), 11, Color3.fromRGB(200, 204, 240), Vector2.new(0.5, 0))
		local b, bl = homeBtnMake(f, "", UDim2.fromOffset(130, 30), UDim2.new(0.5, 0, 0, 224), Vector2.new(0.5, 0))
		local rid = r.id
		b.Activated:Connect(function()
			if queued == rid then
				ev:FireServer({ t = "coopCancel" })
				return
			end
			if not openOf[rid] then
				toast(if r.need then "ストーリー " .. r.need .. " をクリアすると参加できます" else "読み込み中です。少し待ってください")
				return
			end
			ev:FireServer({ t = "coopQ", r = rid })
			onCoopQ({ r = rid, n = 1, sec = Config.Coop.QUEUE_WAIT })
		end)
		table.insert(rCards, { b = b, bl = bl, sub = sub, r = r, shade = shade, lock = lock, foe = foe })
	end
	local qBar = card(pRaid, UDim2.fromOffset(520, 44), UDim2.new(0.5, 0, 0, 368))
	qBar.AnchorPoint = Vector2.new(0.5, 0)
	qBar.Visible = false
	local qTxt = utext(qBar, UDim2.new(1, -150, 1, 0), UDim2.fromOffset(14, 0), 17)
	qTxt.TextXAlignment = Enum.TextXAlignment.Left
	local qCancel = homeBtnMake(qBar, "やめる", UDim2.fromOffset(110, 34), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
	qCancel.Activated:Connect(function()
		ev:FireServer({ t = "coopCancel" })
	end)
	local function raidOpenC(r: any): boolean
		if not prof then
			return false
		end
		if not r.need then
			return true
		end
		for _, ch in Config.Characters do
			local key = if ch.id == "minato" then r.need else ch.id .. ":" .. r.need
			if prof.st[key] then
				return true
			end
		end
		return false
	end
	local function drawRaid()
		for _, rc in rCards do
			local open = raidOpenC(rc.r)
			openOf[rc.r.id] = open
			rc.shade.Visible = not open
			rc.lock.Visible = not open
			rc.foe.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(40, 40, 60)
			if queued == rc.r.id then
				btnState(rc.b, rc.bl, "募集をやめる", true, true)
				rc.sub.Text = "仲間を募集中…"
			elseif open then
				btnState(rc.b, rc.bl, if queued then "こちらに変える" else "参加する", true)
				rc.sub.Text = "撃破ごとに +" .. Config.Coop.KO_COINS .. " コイン"
			else
				btnState(rc.b, rc.bl, "ロック", false)
				rc.sub.Text = if rc.r.need then "ストーリー " .. rc.r.need .. " クリアで解放" else "読み込み中…"
			end
		end
	end
	onCoopQ = function(m: any)
		local isStory = type(m.r) == "string" and string.sub(m.r, 1, 2) == "s:"
		if m.r == "" or m.r == nil then
			queued = nil
			qBar.Visible = false
			sQueued = nil
			sBar.Visible = false
		elseif isStory then
			sQueued = m.r
			sBar.Visible = true
			queued = nil
			qBar.Visible = false
			if m.go then
				sTxt.Text = "出発！　現場へ移動中…"
				showTpLoad("story")
			else
				local ci = Stats.charIndex(m.who or "minato") or 1
				sTxt.Text = string.format("%s編 %s　仲間を募集中　%d/%d人\nあと %d 秒で出発", Config.Characters[ci].name, m.stage or "", m.n or 1, Config.Coop.MAX, m.sec or 0)
			end
		else
			sQueued = nil
			sBar.Visible = false
			queued = m.r
			qBar.Visible = true
			if m.go then
				qTxt.Text = "出発！　レイドへ移動中…"
				showTpLoad("raid")
			else
				qTxt.Text = string.format("仲間を募集中　%d/%d人　あと %d 秒で出発", m.n or 1, Config.Coop.MAX, m.sec or 0)
			end
		end
		drawRaid()
	end

	drawHome = function()
		drawShop()
		drawRaid()
		if not prof then
			hName.Text = "読み込み中…"
			return
		end
		mine.coins = prof.coins
		drawCoins()
		local sel = Stats.charIndex(prof.sel) or 1
		local sc = Config.Characters[sel]
		local slv = prof.lv[sc.id] or 1
		local ssp = skinSpr(sc.id)
		actImg.Image = (if ssp then IMG["act_" .. ssp] else nil) or IMG["act_" .. sc.id] or ""
		actImg.Position = UDim2.fromScale(if sc.id == "serena" then 0.61 else 0.64, 1.04) -- セレナは右のボタンとかぶらないよう左へ
		hName.Text = sc.name
		local spName = if Config.Ougi[sc.id] then Config.Ougi[sc.id].name else ""
		hLv.Text = string.format("Lv%d　HP%d　奥義：%s", slv, Stats.maxHp(slv), spName)
		-- つづきから
		contStage = nil
		contWho = if sc.noStory then "" else sc.id
		for _, st in Config.Story do
			local key = if sc.id == "minato" then st.id else sc.id .. ":" .. st.id
			if not prof.st[key] then
				contStage = st.id
				break
			end
		end
		contL.Text = if sc.noStory then "ストーリーはありません" elseif contStage then contStage .. "　" .. sc.name .. "編" else sc.name .. "編 完結！"
		local best = 1
		for i, c in Config.Characters do
			local cc = cCards[i]
			local own = prof.own[c.id] == true
			local lv = prof.lv[c.id] or 1
			if own then
				best = math.max(best, Stats.tier(lv))
			end
			cc.face.ImageTransparency = if own then 0 else 0.6
			local csp = skinSpr(c.id)
			setImg(cc.face :: any, "face_" .. (csp or c.id))
			local aid = if csp and IMG["act_" .. csp] then csp else c.id
			cc.art.Image = IMG["act_" .. aid] or ""
			placeAct(cc.art, aid)
			cc.art.ImageColor3 = if own then Color3.new(1, 1, 1) else Color3.fromRGB(30, 30, 50)
			setImg(cc.rib, if own and prof.sel == c.id then "resRibbon" else "resRibbonGray")
			local hasSk = false
			local cskn = "いつもの服"
			for _, s2 in Config.Skins do
				hasSk = hasSk or s2.char == c.id
				if csp and s2.spr == csp then
					cskn = s2.name
				end
			end
			cc.sk.Visible = own and hasSk
			cc.skL.Text = cskn
			cc.lv.Text = if own then string.format("Lv%d / Tier%d", lv, Stats.tier(lv)) else "まだ仲間ではない"
			cc.trait.Text = c.trait .. "\n" .. Stats.traitText(i, lv)
			cc.use.Visible, cc.up.Visible = own, own
			cc.bd.Visible = own
			if own then
				local bpt = (prof.bp and prof.bp[c.id]) or Config.Upg.START_PT
				local bn = cc.bd:FindFirstChild("bdN") :: TextLabel?
				if bn then
					bn.Visible = bpt > 0
					bn.Text = tostring(math.min(bpt, 99))
				end
			end
			if own then
				btnState(cc.use, cc.useL, if prof.sel == c.id then "使用中" else "使う", prof.sel ~= c.id, prof.sel == c.id)
				local cost = Config.Progress.UP_COST[lv]
				if lv >= Config.Progress.MAX_LV or not cost then
					btnState(cc.up, cc.upL, "最大", false)
				else
					btnState(cc.up, cc.upL, "強化 " .. cost, prof.coins >= cost)
				end
			end
		end
		for i, r in hireRows do
			local c = Config.Characters[i]
			local own = prof.own[c.id] == true
			r.l.Text = "<b>" .. c.name .. "</b>\n" .. c.trait
			r.b.Visible = own
			if r.lock then
				r.lock.Visible = not own
			end
			if own then
				btnState(r.b, r.bl, "加入ずみ", false, true)
			else
				r.l.Text ..= "\n<font color=\"#FFD21E\">" .. (if c.unlock then c.unlock.text else "") .. (if c.unlock and c.unlock.gacha then "" else "で仲間に") .. "</font>"
			end
		end
		local who = curWho()
		local wci = Stats.charIndex(who) or 1
		-- 見る章：決めていなければ、まだクリアしていない最初のステージの章
		if storyCh == 0 then
			storyCh = NCH
			for _, st in Config.Story do
				if not (prof.st and prof.st[skey(who, st.id)]) then
					storyCh = st.ch or 1
					break
				end
			end
		end
		local idxs = {}
		for gi, st in Config.Story do
			if (st.ch or 1) == storyCh then
				table.insert(idxs, gi)
			end
		end
		local starTotal, starCh = 0, 0
		for _, st in Config.Story do
			local rec = prof.st and prof.st[skey(who, st.id)]
			starTotal += if rec then rec.s or 1 else 0
			if rec and (st.ch or 1) == storyCh then
				starCh += rec.s or 1
			end
		end
		local chn = Config.Chapters[storyCh] and Config.Chapters[storyCh].name or ""
		stHead.Text = "第" .. storyCh .. "章　" .. chn .. "（" .. Config.Characters[wci].name .. "編）　★" .. starCh .. "/" .. (#idxs * 3) .. "　合計★" .. starTotal
		btnState(chArrows[1].b, chArrows[1].l, "<", storyCh > 1)
		btnState(chArrows[2].b, chArrows[2].l, ">", storyCh < NCH)
		for i, c in Config.Characters do
			local pk = stPicks[i]
			if pk then -- ストーリーのないキャラ（はなちん）はならんでいない
				local own = prof.own[c.id] == true
				pk.face.ImageTransparency = if own then 0 else 0.6
				pk.st.Enabled = c.id == who
			end
		end
		for ci, sc2 in stCards do
			local i = idxs[ci]
			local st = i and Config.Story[i]
			sc2.f.Visible = st ~= nil
			if not st then
				continue
			end
			sc2.gi = i
			local rec = prof.st and prof.st[skey(who, st.id)]
			local open = i == 1 or (prof.st and prof.st[skey(who, Config.Story[i - 1].id)] ~= nil)
			local isBoss = st.boss ~= nil
			sc2.bg.Image = IMG["bg_ch" .. (st.ch or 1) .. "_night"] or ""
			local fk = st.boss or (st.enemies and st.enemies[1]) or "thug"
			setImg(sc2.foe, "por_" .. fk .. "_normal")
			setImg(sc2.frame, if isBoss then "stCardBoss" else "stCard")
			sc2.boss.Visible = isBoss
			sc2.shade.Visible = not open
			sc2.lock.Visible = not open
			sc2.foe.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.fromRGB(40, 40, 60)
			local ns = if rec then rec.s or 1 else 0
			for k, full in sc2.stars do
				full.Visible = k <= ns
				local holder = full.Parent :: ImageLabel
				holder.Visible = open
			end
			sc2.id.Text = st.id
			sc2.l.Text = st.sub
			if rec then
				sc2.info.Text = "ベスト " .. rec.best
				sc2.info.TextColor3 = YEL
			elseif not open then
				sc2.info.Text = "ひとつ前をクリアで解放"
				sc2.info.TextColor3 = Color3.fromRGB(200, 204, 240)
			elseif isBoss then
				sc2.info.Text = "制限時間 " .. math.floor(st.time * Config.StoryEase.TIME) .. "秒　報酬 " .. st.coins
				sc2.info.TextColor3 = Color3.fromRGB(255, 120, 120)
			else
				sc2.info.Text = "初回クリア " .. st.coins .. " コイン"
				sc2.info.TextColor3 = YEL
			end
			btnState(sc2.b, sc2.bl, if open then "あそぶ" else "ロック", open)
		end
		for i, c in Config.Characters do
			local r = spRows[i]
			if r then
				r.l.TextTransparency = if prof.own[c.id] or i == 1 then 0 else 0.45
			end
		end
	end

	showTab = function(name: string)
		-- 募集中にほかのページへ行ったら、募集をやめる（勝手に出発しないように）
		if name ~= curTab and ((curTab == "raid" and queued) or (curTab == "story" and sQueued)) then
			ev:FireServer({ t = "coopCancel" })
			queued, sQueued = nil, nil
			qBar.Visible = false
			sBar.Visible = false
			toast("ページをはなれたので、募集をやめました")
		end
		if name == "battle" then
			goPlay()
			return
		end
		if name == "plaza" then
			homeGui.Enabled = false
			BX.pz.enter()
			return
		end
		curTab = name
		for n, f in pages do
			f.Visible = n == name
		end
		for n, b in tabBtns do
			setImg(b :: any, if n == name then "tabPlateOn" else "tabPlate")
			local ic = b:FindFirstChild("ic") :: ImageLabel?
			if ic then
				ic.ImageColor3 = if n == name then Color3.fromRGB(255, 212, 30) else Color3.fromRGB(246, 241, 228)
			end
			b.Position = UDim2.fromOffset(b.Position.X.Offset, if n == name then 14 else 20)
		end
		actImg.Visible = name == "home"
		talkBtn.Visible = name == "home"
		bubble.Visible = false
		drawHome()
	end
	drawHomeRef = drawHome
	-- 広場（べつのモジュール）
	BX.pz = require(script:WaitForChild("Plaza"))
	BX.pz.init({
		ev = ev, IMG = IMG, SS = SS, newSpr = newSpr, sprSet = sprSet, sprKill = sprKill, kForWidth = kForWidth,
		setImg = setImg, utext = utext, homeBtnMake = homeBtnMake, sfx = sfx, toast = toast, stampImgW = stampImgW,
		Config = Config, placeCamera = placeCamera, pgui = pgui,
		stampPick = function(p: Instance, pos: UDim2, a: Vector2)
			return makeStampPick(p, pos, a, "pzSt")
		end,
		getC = function(): string
			local c = (prof and prof.sel) or "minato"
			return skinSpr(c) or c
		end,
		onExit = function()
			homeGui.Enabled = true
			showTab("home")
		end,
	})
	showTab("home")

	openHome = function()
		homeGui.Enabled = true
		rewardTxt.Visible = false
		showTab("home")
	end
end
do
	-- 確認ダイアログ
	local cfGui = Instance.new("ScreenGui")
	cfGui.Name = "BC_Confirm"
	cfGui.ResetOnSpawn = false
	cfGui.IgnoreGuiInset = true
	cfGui.DisplayOrder = 25
	cfGui.Enabled = false
	cfGui.Parent = pgui
	local cfBg = Instance.new("TextButton") -- うしろを押せないように
	cfBg.Text = ""
	cfBg.AutoButtonColor = false
	cfBg.BackgroundColor3 = Color3.new(0, 0, 0)
	cfBg.BackgroundTransparency = 0.45
	cfBg.Size = UDim2.fromScale(1, 1)
	cfBg.Parent = cfGui
	local cfUi = Instance.new("Frame")
	cfUi.BackgroundTransparency = 1
	cfUi.Size = UDim2.fromScale(1, 1)
	cfUi.Parent = cfBg
	local cfScale = Instance.new("UIScale")
	cfScale.Parent = cfUi
	local function fitCf()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 820, vp.Y / 500), 0.5, 1.3)
		cfScale.Scale = sc
		cfUi.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitCf()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitCf)
	local cfCard = card(cfUi, UDim2.fromOffset(440, 230), UDim2.fromScale(0.5, 0.5))
	cfCard.AnchorPoint = Vector2.new(0.5, 0.5)
	local cfTitle = utext(cfCard, UDim2.new(1, -20, 0, 34), UDim2.new(0.5, 0, 0, 18), 24, YEL, Vector2.new(0.5, 0))
	local cfBody = utext(cfCard, UDim2.new(1, -40, 0, 80), UDim2.new(0.5, 0, 0, 58), 16, CREAM, Vector2.new(0.5, 0))
	cfBody.TextWrapped = true
	cfBody.Font = Enum.Font.GothamBold
	local cfYes, cfYesL = homeBtnMake(cfCard, "抜ける", UDim2.fromOffset(170, 52), UDim2.new(0.5, -10, 1, -18), Vector2.new(1, 1))
	local cfNo, cfNoL = homeBtnMake(cfCard, "続ける", UDim2.fromOffset(170, 52), UDim2.new(0.5, 10, 1, -18), Vector2.new(0, 1))
	local cfAct: (() -> ())? = nil
	local cfNoAct: (() -> ())? = nil
	local function confirmBox(title: string, body: string, yes: string, act: () -> ())
		cfTitle.Text = title
		cfBody.Text = body
		cfYesL.Text = yes
		cfNoL.Text = "続ける"
		cfAct = act
		cfNoAct = nil
		cfGui.Enabled = true
	end
	askBox = function(title: string, body: string, yes: string, no: string, act: () -> (), noAct: () -> ())
		confirmBox(title, body, yes, act)
		cfNoL.Text = no
		cfNoAct = noAct
	end
	cfYes.Activated:Connect(function()
		cfGui.Enabled = false
		local a = cfAct
		cfAct = nil
		cfNoAct = nil
		if a then
			a()
		end
	end)
	cfNo.Activated:Connect(function()
		cfGui.Enabled = false
		cfAct = nil
		local n = cfNoAct
		cfNoAct = nil
		if n then
			n()
		end
	end)

	local function leaveNow()
		ev:FireServer({ t = "home" })
		openHome()
		if storyModeRef() then
			showTpLoad("start")
		end
	end
	homeBtn.Activated:Connect(function()
		local fighting = phase == "play" or phase == "ready"
		if coopRaid and fighting then
			confirmBox("レイドを抜けますか？", "抜けるとホームに戻ります。\nこの回の討伐報酬はもらえません。", "抜ける", leaveNow)
		elseif storyModeRef() and fighting then
			confirmBox("リタイアしますか？", "このステージは失敗になり、クリア報酬はもらえません。\n拾ったお宝のコインはそのままです。", "リタイア", leaveNow)
		elseif fighting then
			confirmBox("試合を抜けますか？", "抜けている間、あなたの枠には CPU が入ります。\n試合が終わる前に「チーム対戦」で戻れば、続きから参加できます。\n戻らなければ、勝敗と撃破のコインはもらえません。", "抜ける", leaveNow)
		else
			leaveNow()
		end
	end)

	------------------------------------------------------------------------
end
-- 強化ボード（キャラごと）：六角形のマスを、まん中から となりへ開けていく
------------------------------------------------------------------------
do
	local bdGui = Instance.new("ScreenGui")
	bdGui.Name = "BC_Board"
	bdGui.ResetOnSpawn = false
	bdGui.IgnoreGuiInset = true
	bdGui.DisplayOrder = 13
	bdGui.Enabled = false
	bdGui.Parent = pgui
	local bg = Instance.new("ImageLabel")
	bg.BackgroundColor3 = NAVY
	bg.ScaleType = Enum.ScaleType.Crop
	bg.Image = IMG["bd_bg"] or ""
	bg.Size = UDim2.fromScale(1, 1)
	bg.Parent = bdGui
	local ui = Instance.new("Frame")
	ui.BackgroundTransparency = 1
	ui.AnchorPoint = Vector2.new(0.5, 0.5)
	ui.Position = UDim2.fromScale(0.5, 0.5)
	ui.Size = UDim2.fromOffset(820, 500)
	ui.Parent = bg
	local usc = Instance.new("UIScale")
	usc.Parent = ui
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		usc.Scale = math.clamp(math.min(vp.X / 840, vp.Y / 510), 0.4, 1.6)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	-- 左上はロブロックスのメニューがあるので、題は真ん中に
	local title = utext(ui, UDim2.fromOffset(460, 32), UDim2.new(0.5, -40, 0, 6), 24, YEL, Vector2.new(0.5, 0))
	local ptL = utext(ui, UDim2.fromOffset(560, 22), UDim2.new(0.5, -40, 0, 38), 15, CREAM, Vector2.new(0.5, 0))
	local close = homeBtnMake(ui, "とじる", UDim2.fromOffset(120, 46), UDim2.new(1, -10, 0, 8), Vector2.new(1, 0))
	close.Activated:Connect(function()
		bdGui.Enabled = false
	end)

	-- 右：えらんだマスの説明
	local side = Instance.new("Frame")
	side.BackgroundColor3 = NAVY
	side.BackgroundTransparency = 0.15
	side.Size = UDim2.fromOffset(270, 400)
	side.Position = UDim2.new(1, -10, 0, 64)
	side.AnchorPoint = Vector2.new(1, 0)
	side.Parent = ui
	Instance.new("UICorner", side).CornerRadius = UDim.new(0, 14)
	local sst = Instance.new("UIStroke")
	sst.Color = YEL
	sst.Thickness = 2
	sst.Parent = side
	local sIc = uimg("biSpd", side, UDim2.fromOffset(64, 64), UDim2.new(0.5, 0, 0, 12), Vector2.new(0.5, 0))
	local sName = utext(side, UDim2.new(1, -20, 0, 26), UDim2.new(0.5, 0, 0, 82), 20, YEL, Vector2.new(0.5, 0))
	local sDesc = utext(side, UDim2.new(1, -24, 0, 52), UDim2.new(0.5, 0, 0, 110), 15, CREAM, Vector2.new(0.5, 0))
	sDesc.TextWrapped = true
	local sNeed = utext(side, UDim2.new(1, -24, 0, 20), UDim2.new(0.5, 0, 0, 164), 14, CREAM, Vector2.new(0.5, 0))
	local sBtn, sBtnL = homeBtnMake(side, "開ける", UDim2.fromOffset(180, 46), UDim2.new(0.5, 0, 0, 190), Vector2.new(0.5, 0))
	local sTot = utext(side, UDim2.new(1, -24, 0, 150), UDim2.new(0.5, 0, 0, 244), 13, CREAM, Vector2.new(0.5, 0))
	sTot.TextWrapped = true
	sTot.TextYAlignment = Enum.TextYAlignment.Top
	sTot.RichText = true
	local sHint = utext(side, UDim2.new(1, -20, 0, 34), UDim2.new(0.5, 0, 1, -8), 12, Color3.fromRGB(170, 175, 210), Vector2.new(0.5, 1))
	sHint.TextWrapped = true
	sHint.Text = "ポイントは対戦で +1〜2、ストーリーのクリアで +2〜3"

	-- 左：ボード
	local area = Instance.new("Frame")
	area.BackgroundTransparency = 1
	area.Size = UDim2.fromOffset(530, 430)
	area.Position = UDim2.fromOffset(10, 66)
	area.Parent = ui
	local HS = 41 -- 六角形の大きさ（中心から角まで）
	local CX, CY = 265, 215
	local function hexPos(q: number, r: number): (number, number)
		return CX + HS * math.sqrt(3) * (q + r / 2), CY + HS * 1.5 * r
	end

	local cid = "minato"
	local sel = 0
	local nodeUi: { [number]: { b: ImageButton, fr: ImageLabel, ic: ImageLabel, lk: ImageLabel } } = {}
	local lines: { { f: Frame, a: number, b: number } } = {}
	local lastOwned: { [string]: boolean } = {}
	local built = ""

	local function owned(): { [string]: boolean }
		return (prof and prof.bn and prof.bn[cid]) or {}
	end
	local function points(): number
		return (prof and prof.bp and prof.bp[cid]) or Config.Upg.START_PT
	end
	local function myLv(): number
		return (prof and prof.lv and prof.lv[cid]) or 1
	end

	local function build()
		area:ClearAllChildren()
		nodeUi, lines = {}, {}
		local L = Stats.bNodes(cid)
		-- 線（となりどうし）
		for i, a in L do
			for j, b in L do
				if j > i and Stats.bAdj(a, b) then
					local ax, ay = hexPos(a.q, a.r)
					local bx, by = hexPos(b.q, b.r)
					local f = Instance.new("Frame")
					f.BorderSizePixel = 0
					f.AnchorPoint = Vector2.new(0.5, 0.5)
					f.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
					f.Size = UDim2.fromOffset(math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2), 6)
					f.Rotation = math.deg(math.atan2(by - ay, bx - ax))
					f.ZIndex = 1
					f.Parent = area
					table.insert(lines, { f = f, a = i, b = j })
				end
			end
		end
		for id, nd in L do
			local x, y = hexPos(nd.q, nd.r)
			local w = if nd.big or id == 1 then 78 else 66
			local b = Instance.new("ImageButton")
			b.BackgroundTransparency = 1
			b.Image = ""
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Position = UDim2.fromOffset(x, y)
			b.Size = UDim2.fromOffset(w, w * 1.15)
			b.ZIndex = 2
			b.Parent = area
			local fr = uimg("bdLock", b, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			fr.ZIndex = 2
			local icn = if id == 1 then "face_" .. cid else nd.ic
			local ic = uimg(icn, b, UDim2.fromScale(0.62, 0.62), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			ic.ZIndex = 3
			local lk = uimg("bdPad", b, UDim2.fromScale(0.34, 0.34), UDim2.fromScale(0.78, 0.8), Vector2.new(0.5, 0.5))
			lk.ZIndex = 4
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.4)
				sel = id
				BX.draw()
			end)
			nodeUi[id] = { b = b, fr = fr, ic = ic, lk = lk }
		end
		built = cid
	end

	local function spark(id: number)
		local n = nodeUi[id]
		if not n then
			return
		end
		local sp = uimg("bdSpark", area, UDim2.fromOffset(40, 40), n.b.Position, Vector2.new(0.5, 0.5))
		sp.ZIndex = 6
		TS:Create(sp, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(130, 130), Rotation = 90 }):Play()
		TS:Create(sp, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25), { ImageTransparency = 1 }):Play()
		task.delay(0.8, function()
			sp:Destroy()
		end)
		local sc = Instance.new("UIScale")
		sc.Scale = 1.35
		sc.Parent = n.b
		TS:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.4, function()
			sc:Destroy()
		end)
		sfx("sfx_tap", 0.8)
	end

	BX.draw = function()
		if homeGui and not homeGui.Enabled then
			bdGui.Enabled = false -- 試合に入ったら閉じる
		end
		if not bdGui.Enabled or not prof then
			return
		end
		if built ~= cid then
			build()
		end
		local L = Stats.bNodes(cid)
		local own = owned()
		local pt, lv = points(), myLv()
		local ci = Stats.charIndex(cid) or 1
		local ch = Config.Characters[ci]
		title.Text = ch.name .. " の強化ボード"
		ptL.Text = string.format("強化ポイント %d　／　キャラ Lv%d", pt, lv)
		local function isOwn(id: number): boolean
			return id == 1 or own[tostring(id)] == true
		end
		-- 新しく開いたマスはキラッと
		for k in own do
			if not lastOwned[k] then
				spark(tonumber(k) or 0)
			end
		end
		lastOwned = table.clone(own)
		for _, ln in lines do
			local oa, ob = isOwn(ln.a), isOwn(ln.b)
			ln.f.BackgroundColor3 = if oa and ob then Color3.fromRGB(255, 226, 120) elseif oa or ob then Color3.fromRGB(150, 150, 190) else Color3.fromRGB(70, 70, 110)
			ln.f.BackgroundTransparency = if oa or ob then 0 else 0.4
		end
		if sel == 0 or not L[sel] then
			sel = 1
			for id, nd in L do
				if not isOwn(id) and Stats.bOpen(cid, own, id) and lv >= nd.lv then
					sel = id
					break
				end
			end
		end
		for id, n in nodeUi do
			local nd = L[id]
			local o = isOwn(id)
			local adj = not o and Stats.bOpen(cid, own, id)
			local can = adj and lv >= nd.lv
			setImg(n.fr, if o then (if nd.big then "bdBig" else "bdOwn") elseif can then "bdCan" else "bdLock")
			n.fr.ImageTransparency = if o or adj then 0 else 0.35
			n.ic.ImageTransparency = if o then 0 elseif adj then 0.15 else 0.6
			n.ic.ImageColor3 = if o or adj then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 150)
			n.lk.Visible = not o and nd.lv > lv
			n.b.ZIndex = if id == sel then 5 else 2
			local st = n.b:FindFirstChild("sel")
			if id == sel and not st then
				local ring = uimg("bdCan", n.b, UDim2.fromScale(1.18, 1.18), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
				ring.Name = "sel"
				ring.ImageTransparency = 0.3
				ring.ZIndex = 1
			elseif id ~= sel and st then
				st:Destroy()
			end
		end
		-- 説明
		local nd = L[sel]
		setImg(sIc, if sel == 1 then "face_" .. cid else nd.ic)
		sName.Text = nd.n .. (if nd.big then "（大）" else "")
		sDesc.Text = nd.desc
		if sel == 1 then
			sNeed.Text = ""
			btnState(sBtn, sBtnL, "スタート", false, true)
		elseif isOwn(sel) then
			sNeed.Text = ""
			btnState(sBtn, sBtnL, "開けた", false, true)
		else
			sNeed.Text = string.format("ポイント %d　／　キャラ Lv%d から", nd.cost, nd.lv)
			local adj = Stats.bOpen(cid, own, sel)
			if not adj then
				btnState(sBtn, sBtnL, "となりを先に", false)
			elseif lv < nd.lv then
				btnState(sBtn, sBtnL, "Lv" .. nd.lv .. " で開く", false)
			elseif pt < nd.cost then
				btnState(sBtn, sBtnL, "ポイントが足りない", false)
			else
				btnState(sBtn, sBtnL, "開ける（" .. nd.cost .. "）", true)
			end
		end
		-- 合計
		local bf = prof.bf and prof.bf[cid]
		local t = Stats.board(cid, own, false, bf)
		local tv = Stats.board(cid, own, true, bf)
		local rows = {}
		for _, k in { "spd", "fuse", "gauge", "item", "irate", "inv", "blast", "bomb", "hp", "gstart" } do
			if t[k] > 0 then
				local kd = Config.Upg.KIND[k]
				local a = string.format(kd.fmt, if kd.pct then math.floor(t[k] * 100 + 0.5) else t[k])
				if tv[k] < t[k] then
					local b2 = if kd.pct then math.floor(tv[k] * 100 + 0.5) .. "%" else tostring(tv[k])
					a ..= "<font color=\"#9AA0C8\">（対戦 " .. b2 .. "）</font>"
				end
				table.insert(rows, a)
			end
		end
		if t.sp then
			table.insert(rows, (Config.Upg.SP[cid] or Config.Upg.SP.minato).n)
		end
		local ou = Config.Upg.OU[cid] or Config.Upg.OU.minato
		for _, k in { "o1", "o2" } do
			if t[k] then
				local a = "奥義：" .. ou[k].n
				if not tv[k] then
					a ..= "<font color=\"#9AA0C8\">（対戦では効かない）</font>"
				end
				table.insert(rows, a)
			end
		end
		sTot.Text = "<font color=\"#FFD21E\">いまの強化</font>\n" .. (if #rows > 0 then table.concat(rows, "\n") else "まだなし")
	end
	sBtn.Activated:Connect(function()
		if sel > 1 then
			ev:FireServer({ t = "bdOpen", c = cid, n = sel })
		end
	end)
	BX.open = function(c: string)
		cid = c
		sel = 0
		lastOwned = table.clone(owned())
		bdGui.Enabled = true
		BX.draw()
	end
end

------------------------------------------------------------------------
-- ガチャ（チケット・ダイヤで引く。ピックアップ・ステップアップ・無料・天井・メダル交換・演出つき）
-- レジスタが足りなくならないように、中身はぜんぶ関数の中
------------------------------------------------------------------------
do
	local function buildGacha()
		local GA = Config.Gacha
		local PURP = Color3.fromRGB(200, 120, 255)
		local CYAN = Color3.fromRGB(120, 230, 255)
		local gGui = Instance.new("ScreenGui")
		gGui.Name = "BC_Gacha"
		gGui.ResetOnSpawn = false
		gGui.IgnoreGuiInset = true
		gGui.DisplayOrder = 13
		gGui.Enabled = false
		gGui.Parent = pgui
		local bg = Instance.new("ImageLabel")
		bg.BackgroundColor3 = NAVY
		bg.ScaleType = Enum.ScaleType.Crop
		bg.Image = IMG["g_bg"] or ""
		bg.Size = UDim2.fromScale(1, 1)
		bg.Parent = gGui
		local bgJp = Instance.new("ImageLabel")
		bgJp.BackgroundTransparency = 1
		bgJp.ScaleType = Enum.ScaleType.Crop
		bgJp.Image = IMG["g_bg_jp"] or ""
		bgJp.ImageTransparency = 1
		bgJp.Size = UDim2.fromScale(1, 1)
		bgJp.Parent = bg
		local dimBg = Instance.new("Frame")
		dimBg.BackgroundColor3 = Color3.fromRGB(8, 8, 25)
		dimBg.BackgroundTransparency = 0.45
		dimBg.Size = UDim2.fromScale(1, 1)
		dimBg.Parent = bg
		-- メニューはほかの画面と同じ黄色い背景（演出のときだけ夜空にする）
		local mbg = Instance.new("ImageLabel")
		mbg.BackgroundColor3 = YEL
		mbg.ScaleType = Enum.ScaleType.Crop
		mbg.Image = IMG.home_bg or ""
		mbg.Size = UDim2.fromScale(1, 1)
		mbg.Parent = bg
		local function scaled(parent: Instance): Frame
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = UDim2.fromOffset(820, 500)
			f.Parent = parent
			local sc = Instance.new("UIScale")
			sc.Parent = f
			local function fit()
				local vp = workspace.CurrentCamera.ViewportSize
				sc.Scale = math.clamp(math.min(vp.X / 840, vp.Y / 510), 0.4, 1.6)
			end
			fit()
			workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
			return f
		end
		local ui = scaled(bg)
		do
			-- 横長の画面では左右の空きをなくす：はばを広げて、左の列は左、右の列は右、まん中はまん中に
			local usc = ui:FindFirstChildOfClass("UIScale") :: UIScale
			local function widen()
				local vp = workspace.CurrentCamera.ViewportSize
				ui.Size = UDim2.fromOffset(math.clamp(vp.X / math.max(usc.Scale, 0.01) - 24, 820, 1040), 500)
			end
			widen()
			usc:GetPropertyChangedSignal("Scale"):Connect(widen)
			workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(widen)
		end
		-- ホームと同じわく（むらさき・金）を、角をくずさずにのばす
		local function tileImg(name: string, parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
			local t = uimg(name, parent, size, pos, anchor)
			t.ScaleType = Enum.ScaleType.Slice
			t.SliceCenter = Rect.new(40, 40, 171, 106)
			t.SliceScale = 0.7
			return t
		end

		local function poolOf(id: string): any
			for _, x in GA.POOL do
				if x.id == id then
					return x
				end
			end
			return nil
		end
		local function rareCol(r: number): Color3
			return (GA.RARE[math.clamp(r, 1, 4)]).c
		end
		local function iconOf(id: string): string
			local g = poolOf(id)
			if not g then
				return "coin"
			elseif g.kind == "char" then
				return "face_" .. g.id
			elseif g.kind == "bomb" then
				-- ガチャのボムは 1枚目がふつうの形（2枚目はつぶれた形）
				return if SS["bomb_" .. g.id .. "1"] then "bomb_" .. g.id .. "1" else "bomb2"
			elseif g.kind == "bpt" then
				return "biGauge"
			end
			return "coin"
		end
		local function txt(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?): TextLabel
			local l = utext(parent, size, pos, ts, col, anchor)
			l.RichText = true
			return l
		end
		local function imgBtn(name: string, parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): ImageButton
			local b = Instance.new("ImageButton")
			b.BackgroundTransparency = 1
			b.ScaleType = Enum.ScaleType.Stretch
			b.Size = size
			b.Position = pos
			b.AnchorPoint = anchor or Vector2.zero
			setImg(b :: any, name)
			b.Parent = parent
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.5)
			end)
			return b
		end
		local function spark(parent: Instance, x: number, y: number, s: number, z: number?)
			local p = uimg("gfSpark", parent, UDim2.fromOffset(s, s), UDim2.fromOffset(x, y), Vector2.new(0.5, 0.5))
			p.ZIndex = z or 6
			p.ImageTransparency = 1
			TS:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), { ImageTransparency = 0, Rotation = 45 }):Play()
			task.delay(1.05, function()
				p:Destroy()
			end)
		end

		-- ===== 上：題・持っているもの・とじる =====
		local rib = uimg("resRibbon", ui, UDim2.fromOffset(240, 56), UDim2.new(0, 260, 0, -4), Vector2.new(0.5, 0))
		rib.ScaleType = Enum.ScaleType.Stretch
		local ribT = txt(rib, UDim2.new(0.7, 0, 0, 24), UDim2.new(0.5, 0, 0, 20), 18, NAVY, Vector2.new(0.5, 0.5))
		ribT.TextStrokeTransparency = 1
		ribT.Text = "<b>ガチャ</b>"
		local bars = {}
		for i, d in { { "gBar2", "icDia" }, { "gBar1", "icTicket" } } do
			local b = uimg(d[1], ui, UDim2.fromOffset(150, 40), UDim2.new(1, -410 + (i - 1) * 158, 0, 8))
			b.ScaleType = Enum.ScaleType.Stretch
			local ic = uimg(d[2], b, UDim2.fromOffset(34, 34), UDim2.new(0, 2, 0.5, 0), Vector2.new(0, 0.5))
			ic.ZIndex = 2
			local l = txt(b, UDim2.new(1, -44, 1, 0), UDim2.new(1, -10, 0.5, 0), 18, Color3.new(1, 1, 1), Vector2.new(1, 0.5))
			l.TextXAlignment = Enum.TextXAlignment.Right
			bars[i] = l
		end
		local close = homeBtnMake(ui, "もどる", UDim2.fromOffset(100, 40), UDim2.new(1, -6, 0, 8), Vector2.new(1, 0))
		-- 履歴・提供割合は小さな札（紺に金のふち）
		BX.chip = function(parent: Instance, text: string, w: number, pos: UDim2): TextButton
			local b = Instance.new("TextButton")
			b.AutoButtonColor = true
			b.BackgroundColor3 = Color3.fromRGB(34, 26, 72)
			b.Size = UDim2.fromOffset(w, 26)
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = pos
			b.Font = Enum.Font.GothamBlack
			b.TextSize = 13
			b.TextColor3 = CREAM
			b.Text = text
			b.Parent = parent
			Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
			local st = Instance.new("UIStroke")
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Color = YEL
			st.Thickness = 2
			st.Parent = b
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.5)
			end)
			return b
		end
		local bHist = BX.chip(ui, "履歴", 64, UDim2.new(1, -92, 0, 56))
		local bRate = BX.chip(ui, "提供割合", 82, UDim2.new(1, -6, 0, 56))

		-- ===== 左：ガチャの種類（タブ） =====
		local TABS = { { id = "pick", n = "ナイトクイーン\nガチャ" }, { id = "step", n = "ステップアップ\nガチャ" } }
		local tab = "pick"
		local tabUi = {}
		for i, t in TABS do
			local b = Instance.new("ImageButton")
			b.BackgroundColor3 = Color3.fromRGB(30, 22, 60)
			b.Size = UDim2.fromOffset(140, 80)
			b.Position = UDim2.fromOffset(8, 80 + (i - 1) * 90)
			b.Image = (if t.id == "step" then IMG["g_kv_step"] else IMG["g_kv"]) or IMG["act_nqserena"] or ""
			b.ScaleType = Enum.ScaleType.Crop
			b.ImageTransparency = 0
			b.ClipsDescendants = true
			b.Parent = ui
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Parent = b
			local sh = Instance.new("Frame")
			sh.BackgroundColor3 = Color3.new(0, 0, 0)
			sh.BackgroundTransparency = 0.45
			sh.Size = UDim2.new(1, 0, 0.55, 0)
			sh.Position = UDim2.fromScale(0, 0.45)
			sh.Parent = b
			local l = txt(b, UDim2.new(1, -8, 0.55, 0), UDim2.new(0.5, 0, 1, -2), 15, Color3.new(1, 1, 1), Vector2.new(0.5, 1))
			l.Text = "<b>" .. t.n .. "</b>"
			l.ZIndex = 2
			tabUi[t.id] = { b = b, st = st }
		end
		-- 交換所（メダル）
		local exPlate = Instance.new("ImageButton")
		exPlate.BackgroundTransparency = 1
		exPlate.ScaleType = Enum.ScaleType.Stretch
		exPlate.Size = UDim2.fromOffset(140, 44)
		exPlate.Position = UDim2.fromOffset(8, 262)
		setImg(exPlate :: any, "gBar3")
		exPlate.Parent = ui
		uimg("icMedal", exPlate, UDim2.fromOffset(32, 32), UDim2.new(0, 4, 0.5, 0), Vector2.new(0, 0.5)).ZIndex = 2
		local exL = txt(exPlate, UDim2.new(1, -42, 1, 0), UDim2.new(1, -12, 0.5, 0), 15, Color3.new(1, 1, 1), Vector2.new(1, 0.5))
		exL.TextXAlignment = Enum.TextXAlignment.Right
		-- フクロウの店長（ときどきしゃべる）
		local owl = Instance.new("ImageButton")
		owl.BackgroundTransparency = 1
		owl.ScaleType = Enum.ScaleType.Fit
		owl.Size = UDim2.fromOffset(110, 120)
		owl.AnchorPoint = Vector2.new(0.5, 1)
		owl.Position = UDim2.fromOffset(78, 496)
		setImg(owl :: any, "gOwl1")
		owl.Parent = ui
		local bub = Instance.new("Frame")
		bub.BackgroundColor3 = CREAM
		bub.Size = UDim2.fromOffset(150, 56)
		bub.AnchorPoint = Vector2.new(0.5, 1)
		bub.Position = UDim2.fromOffset(84, 380)
		bub.Visible = false
		bub.Parent = ui
		Instance.new("UICorner", bub).CornerRadius = UDim.new(0, 12)
		local bubL = txt(bub, UDim2.new(1, -12, 1, -8), UDim2.fromScale(0.5, 0.5), 14, NAVY, Vector2.new(0.5, 0.5))
		bubL.TextWrapped = true
		bubL.TextStrokeTransparency = 1
		local LINES = { "ホッホー、いらっしゃい。", "今夜は月がきれいですな。", "大当たりは女王さまですぞ。", "10回ひけばレア以上が出ますぞ。", "メダルをためて交換もできますぞ。", "1日1回、無料で引けますぞ。" }
		local owlBusy = false
		local function owlSay(s: string, frame: string?)
			bubL.Text = s
			bub.Visible = true
			setImg(owl :: any, frame or "gOwl1")
			local my = os.clock()
			bub:SetAttribute("t", my)
			task.delay(3.2, function()
				if bub:GetAttribute("t") == my then
					bub.Visible = false
					if not owlBusy then
						setImg(owl :: any, "gOwl1")
					end
				end
			end)
		end
		owl.Activated:Connect(function()
			sfx("sfx_tap", 0.5)
			owlSay(LINES[math.random(1, #LINES)], "gOwl4")
		end)

		-- ===== まん中：ピックアップの絵 =====
		local kvF = Instance.new("Frame")
		kvF.BackgroundColor3 = Color3.fromRGB(20, 14, 45)
		kvF.Size = UDim2.new(1, -454, 0, 276) -- 広い画面ではまん中の絵を横に広げる
		kvF.Position = UDim2.fromOffset(173, 84)
		kvF.ClipsDescendants = true
		kvF.Parent = ui
		local kv = Instance.new("ImageLabel")
		kv.BackgroundTransparency = 1
		kv.ScaleType = Enum.ScaleType.Crop
		kv.Image = IMG["g_kv"] or IMG["act_nqserena"] or ""
		kv.AnchorPoint = Vector2.new(0.5, 0.5)
		kv.Position = UDim2.fromScale(0.5, 0.5)
		kv.Size = UDim2.fromScale(1, 1)
		kv.ZIndex = 2
		kv.Parent = kvF
		do
			-- 横に長いわくでは、絵を横はばに合わせて上を見せる（頭が切れないように。足もとは下の帯で隠れる）
			local function fitKv()
				local w, h = kvF.AbsoluteSize.X, kvF.AbsoluteSize.Y
				if h <= 0 then
					return
				end
				local ih = w * 756 / 1008
				if ih > h then
					local u = kvF.Size.Y.Offset / h -- 画面の点 → UI の大きさ（UIScale の分）
					kv.AnchorPoint = Vector2.new(0.5, 0)
					kv.Size = UDim2.new(1, 0, 0, ih * u)
					kv.Position = UDim2.new(0.5, 0, 0, -(ih - h) * 0.12 * u)
				else
					kv.AnchorPoint = Vector2.new(0.5, 0.5)
					kv.Size = UDim2.fromScale(1, 1)
					kv.Position = UDim2.fromScale(0.5, 0.5)
				end
			end
			kvF:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitKv)
			task.defer(fitKv)
			local ks = Instance.new("UIScale")
			ks.Parent = kv
			TS:Create(ks, TweenInfo.new(7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.04 }):Play()
		end
		local frame = tileImg("dTileGold", ui, UDim2.new(1, -426, 0, 304), UDim2.fromOffset(159, 70))
		frame.ZIndex = 1
		kvF.ZIndex = 2
		kvF.BackgroundTransparency = 1
		Instance.new("UICorner", kvF).CornerRadius = UDim.new(0, 8)
		local strip = Instance.new("Frame")
		strip.BackgroundColor3 = Color3.new(0, 0, 0)
		strip.BackgroundTransparency = 0.35
		strip.BorderSizePixel = 0
		strip.Size = UDim2.new(1, 0, 0, 58)
		strip.Position = UDim2.new(0, 0, 1, -58)
		strip.ZIndex = 3
		strip.Parent = kvF
		local sg = Instance.new("UIGradient")
		sg.Transparency = NumberSequence.new(0.6, 0)
		sg.Rotation = 90
		sg.Parent = strip
		local kvName = txt(kvF, UDim2.new(1, -24, 0, 26), UDim2.new(0, 14, 1, -54), 20, YEL)
		kvName.ZIndex = 4
		kvName.TextXAlignment = Enum.TextXAlignment.Left
		local kvBadge = txt(ui, UDim2.fromOffset(150, 30), UDim2.fromOffset(186, 98), 16, Color3.new(1, 1, 1))
		kvBadge.ZIndex = 4
		kvBadge.BackgroundColor3 = Color3.fromRGB(120, 50, 180)
		kvBadge.BackgroundTransparency = 0.1
		Instance.new("UICorner", kvBadge).CornerRadius = UDim.new(0, 8)
		local kvInfo = txt(kvF, UDim2.new(1, -24, 0, 22), UDim2.new(0, 14, 1, -26), 14, Color3.new(1, 1, 1))
		kvInfo.ZIndex = 4
		kvInfo.TextXAlignment = Enum.TextXAlignment.Left
		task.spawn(function()
			while true do
				task.wait(0.35)
				if gGui.Enabled then
					spark(ui, math.random(190, ui.Size.X.Offset - 300), math.random(100, 330), math.random(14, 30), 4)
				end
			end
		end)
		-- 出るものの一覧（タップでくわしく）
		local lineup = Instance.new("Frame")
		lineup.BackgroundColor3 = NAVY
		lineup.BackgroundTransparency = 0.05
		lineup.Size = UDim2.new(1, -426, 0, 80)
		lineup.Position = UDim2.fromOffset(159, 384)
		lineup.Parent = ui
		Instance.new("UICorner", lineup).CornerRadius = UDim.new(0, 12)
		local lus = Instance.new("UIStroke")
		lus.Color = Color3.fromRGB(110, 80, 170)
		lus.Thickness = 3
		lus.Parent = lineup
		local luL = txt(lineup, UDim2.fromOffset(84, 70), UDim2.fromOffset(6, 5), 14, CREAM)
		luL.Text = "<b>出るもの</b>\nタップで\nくわしく"
		local previewOpen: (string) -> () = function(_id: string) end
		do
			-- 出るものは、ならびの右側にひとしく広げる（広い画面でも左に寄らない）
			local n = 0
			for _, g in GA.POOL do
				if g.rare >= 2 then
					n += 1
				end
			end
			local row = Instance.new("Frame")
			row.BackgroundTransparency = 1
			row.Position = UDim2.fromOffset(90, 0)
			row.Size = UDim2.new(1, -96, 1, 0)
			row.Parent = lineup
			local i = 0
			for _, g in GA.POOL do
				if g.rare >= 2 then
					i += 1
					local b = imgBtn("gfr" .. g.rare, row, UDim2.fromOffset(52, 66), UDim2.new((i - 0.5) / math.max(n, 1), 0, 0, 7))
					b.AnchorPoint = Vector2.new(0.5, 0)
					local ic = uimg(iconOf(g.id), b, UDim2.fromOffset(38, 38), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5))
					ic.ZIndex = 2
					if g.soon then
						ic.ImageTransparency = 0.6
					end
					b.Activated:Connect(function()
						previewOpen(g.id)
					end)
				end
			end
		end

		-- ===== 右：説明・ボタン =====
		local side = tileImg("dTile", ui, UDim2.fromOffset(262, 256), UDim2.new(1, -4, 0, 96), Vector2.new(1, 0))
		local sideT = txt(side, UDim2.new(1, -30, 0, 24), UDim2.new(0.5, 0, 0, 16), 17, YEL, Vector2.new(0.5, 0))
		local sideB = Instance.new("Frame")
		sideB.BackgroundTransparency = 1
		sideB.Size = UDim2.new(1, -36, 1, -60)
		sideB.Position = UDim2.fromOffset(18, 46)
		sideB.Parent = side
		-- ピックアップ用の中身
		local pickB = txt(sideB, UDim2.fromScale(1, 0.62), UDim2.new(), 14, CREAM)
		pickB.TextWrapped = true
		pickB.TextXAlignment = Enum.TextXAlignment.Left
		pickB.TextYAlignment = Enum.TextYAlignment.Top
		local pityL = txt(sideB, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0.64, 0), 14, PURP)
		pityL.TextXAlignment = Enum.TextXAlignment.Left
		local pityBg = Instance.new("Frame")
		pityBg.BackgroundColor3 = Color3.fromRGB(30, 25, 60)
		pityBg.Size = UDim2.new(1, -30, 0, 12)
		pityBg.Position = UDim2.new(0, 0, 0.64, 22)
		pityBg.Parent = sideB
		Instance.new("UICorner", pityBg).CornerRadius = UDim.new(1, 0)
		local pityFill = Instance.new("Frame")
		pityFill.BackgroundColor3 = PURP
		pityFill.Size = UDim2.fromScale(0, 1)
		pityFill.Parent = pityBg
		Instance.new("UICorner", pityFill).CornerRadius = UDim.new(1, 0)
		local pityCrown = uimg("gfCrown", sideB, UDim2.fromOffset(28, 24), UDim2.new(1, 0, 0.64, 28), Vector2.new(1, 0.5))
		pityCrown.ZIndex = 2
		-- ステップアップ用の中身
		local stepRows = {}
		for i, st in GA.STEP do
			local f = Instance.new("Frame")
			f.BackgroundColor3 = Color3.fromRGB(40, 30, 80)
			f.Size = UDim2.new(1, 0, 0, 34)
			f.Position = UDim2.fromOffset(0, (i - 1) * 38)
			f.Parent = sideB
			Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
			local s2 = Instance.new("UIStroke")
			s2.Color = YEL
			s2.Thickness = 2
			s2.Parent = f
			local n = txt(f, UDim2.fromOffset(46, 34), UDim2.new(), 13, YEL)
			n.Text = "<b>STEP\n" .. i .. "</b>"
			n.TextSize = 12
			local d = txt(f, UDim2.new(1, -50, 1, 0), UDim2.fromOffset(48, 0), 12, Color3.new(1, 1, 1))
			d.TextXAlignment = Enum.TextXAlignment.Left
			d.TextWrapped = true
			d.Text = "10回　ダイヤ" .. st.cost .. "\n<font color=\"#FFD21E\">" .. st.note .. "</font>"
			stepRows[i] = { f = f, s = s2 }
		end
		-- 引くボタン
		local btnF = Instance.new("Frame")
		btnF.BackgroundTransparency = 1
		btnF.Size = UDim2.fromOffset(262, 150)
		btnF.Position = UDim2.new(1, -4, 0, 360)
		btnF.AnchorPoint = Vector2.new(1, 0)
		btnF.Parent = ui
		local pbs: { any } = {}
		local function pullBtn(img: string, x: number, y: number, w: number, kind: string, n: number): any
			local b = imgBtn(img, btnF, UDim2.fromOffset(w, 52), UDim2.fromOffset(x, y))
			local l = txt(b, UDim2.new(1, -16, 1, -8), UDim2.fromScale(0.5, 0.5), 17, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
			l.ZIndex = 2
			local sc = Instance.new("UIScale")
			sc.Parent = b
			local r = { b = b, l = l, kind = kind, n = n, sc = sc, on = false }
			table.insert(pbs, r)
			return r
		end
		local pT1 = pullBtn("gBtnT1", 0, 0, 127, "tk", 1)
		local pT10 = pullBtn("gBtnT10", 135, 0, 127, "tk", 10)
		local pD1 = pullBtn("gBtnD1", 0, 58, 127, "dia", 1)
		local pD10 = pullBtn("gBtnD10", 135, 58, 127, "dia", 10)
		local pStep = pullBtn("gBtnD10", 0, 30, 262, "step", 10)
		local tenBadge = txt(btnF, UDim2.fromOffset(262, 22), UDim2.fromOffset(131, 116), 13, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
		tenBadge.BackgroundColor3 = NAVY
		tenBadge.BackgroundTransparency = 0.1
		Instance.new("UICorner", tenBadge).CornerRadius = UDim.new(1, 0)
		tenBadge.Text = "10回引くと<font color=\"#FFD21E\"><b>レア以上が1つ確定</b></font>"
		local freeTag = txt(btnF, UDim2.fromOffset(112, 24), UDim2.fromOffset(4, -14), 15, Color3.new(1, 1, 1))
		freeTag.BackgroundColor3 = Color3.fromRGB(230, 40, 60)
		freeTag.BackgroundTransparency = 0
		freeTag.ZIndex = 5
		Instance.new("UICorner", freeTag).CornerRadius = UDim.new(0, 8)
		freeTag.Text = "<b>1日1回無料</b>"
		-- 10回ボタンは、ゆっくり大きく小さく
		for _, r in { pT10, pD10, pStep } do
			TS:Create(r.sc, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.04 }):Play()
		end

		-- ===== ポップアップ（提供割合・履歴・交換所・くわしく） =====
		local pop = Instance.new("TextButton")
		pop.Text = ""
		pop.AutoButtonColor = false
		pop.BackgroundColor3 = Color3.new(0, 0, 0)
		pop.BackgroundTransparency = 0.4
		pop.Size = UDim2.fromScale(1, 1)
		pop.Visible = false
		pop.ZIndex = 20
		pop.Parent = bg
		local popUi = scaled(pop)
		local popP = tileImg("dTile", popUi, UDim2.fromOffset(480, 380), UDim2.new(0.5, 0, 0.5, 14), Vector2.new(0.5, 0.5))
		popP.ZIndex = 21
		local popT = txt(popP, UDim2.new(1, -40, 0, 26), UDim2.new(0.5, 0, 0, 16), 18, YEL, Vector2.new(0.5, 0))
		popT.ZIndex = 22
		local popC = Instance.new("ScrollingFrame")
		popC.BackgroundTransparency = 1
		popC.BorderSizePixel = 0
		popC.Size = UDim2.new(1, -40, 1, -104)
		popC.Position = UDim2.fromOffset(20, 46)
		popC.ScrollBarThickness = 6
		popC.ScrollBarImageColor3 = YEL
		popC.CanvasSize = UDim2.new()
		popC.ZIndex = 22
		popC.Parent = popP
		local popX, popXL = homeBtnMake(popP, "もどる", UDim2.fromOffset(130, 40), UDim2.new(0.5, 0, 1, -12), Vector2.new(0.5, 1))
		popX.ZIndex = 23
		popXL.ZIndex = 24
		popX.Activated:Connect(function()
			pop.Visible = false
		end)
		local function popOpen(title: string)
			popT.Text = "<b>" .. title .. "</b>"
			popT.TextSize = 18
			popT.TextColor3 = YEL
			popP.Size = UDim2.fromOffset(480, 380)
			popC:ClearAllChildren()
			popC.CanvasPosition = Vector2.zero
			pop.Visible = true
		end
		local function popRow(y: number, h: number): Frame
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Size = UDim2.new(1, -10, 0, h)
			f.Position = UDim2.fromOffset(0, y)
			f.ZIndex = 22
			f.Parent = popC
			popC.CanvasSize = UDim2.fromOffset(0, y + h + 6)
			return f
		end
		local function zAll(f: Instance)
			for _, d in f:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = if d:GetAttribute("bg") then 22 else 23
				end
			end
		end
		local function rateText(): { { any } }
			local sum, soonW = 0, 0
			for _, g in GA.POOL do
				sum += g.w
				if g.soon then
					soonW += g.w
				end
			end
			local out = {}
			for _, g in GA.POOL do
				local w = g.w + (if g.id == GA.SOON_TO then soonW else 0)
				table.insert(out, { g, if g.soon then "近日追加" else string.format("%.1f%%", w / sum * 100) })
			end
			return out
		end
		-- 一覧の1行：交互にうすい帯をしく
		local function stripe(f: Frame, i: number)
			local b = Instance.new("Frame")
			b.BackgroundColor3 = Color3.new(1, 1, 1)
			b.BackgroundTransparency = if i % 2 == 0 then 0.94 else 0.98
			b.BorderSizePixel = 0
			b.Size = UDim2.fromScale(1, 1)
			b:SetAttribute("bg", true)
			b.Parent = f
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
		end
		local function rareHead(y: number, rr: number, right: string): number
			local f = popRow(y, 28)
			local b = Instance.new("Frame")
			b.BackgroundColor3 = rareCol(rr)
			b.BackgroundTransparency = 0.25
			b.BorderSizePixel = 0
			b.Size = UDim2.fromScale(1, 1)
			b:SetAttribute("bg", true)
			b.Parent = f
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
			local l = txt(f, UDim2.new(0.6, 0, 1, 0), UDim2.fromOffset(10, 0), 15, Color3.new(1, 1, 1))
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Text = "<b>" .. (GA.RARE[rr]).n .. "</b>"
			local r = txt(f, UDim2.new(0.4, -10, 1, 0), UDim2.new(1, -10, 0, 0), 15, Color3.new(1, 1, 1), Vector2.new(1, 0))
			r.TextXAlignment = Enum.TextXAlignment.Right
			r.Text = "<b>" .. right .. "</b>"
			zAll(f)
			return y + 32
		end
		bRate.Activated:Connect(function()
			popOpen("提供割合")
			local rows = rateText()
			local tot = {}
			for _, rr in rows do
				local g = rr[1]
				tot[g.rare] = (tot[g.rare] or 0) + (tonumber(string.match(rr[2], "[%d%.]+")) or 0)
			end
			local y = 0
			for rare = 4, 1, -1 do
				if tot[rare] then
					y = rareHead(y, rare, string.format("合計 %.1f%%", tot[rare]))
					local i = 0
					for _, rr in rows do
						local g = rr[1]
						if g.rare == rare then
							i += 1
							local f = popRow(y, 36)
							stripe(f, i)
							uimg(iconOf(g.id), f, UDim2.fromOffset(30, 30), UDim2.fromOffset(8, 3))
							local a = txt(f, UDim2.new(1, -140, 1, 0), UDim2.fromOffset(46, 0), 15, Color3.new(1, 1, 1))
							a.TextXAlignment = Enum.TextXAlignment.Left
							a.Text = "<b>" .. g.name .. "</b>"
							local pl = txt(f, UDim2.fromOffset(90, 36), UDim2.new(1, -10, 0, 0), 15, YEL, Vector2.new(1, 0))
							pl.TextXAlignment = Enum.TextXAlignment.Right
							pl.Text = "<b>" .. rr[2] .. "</b>"
							zAll(f)
							y += 38
						end
					end
					y += 6
				end
			end
			local f = popRow(y + 2, 110)
			local n = txt(f, UDim2.fromScale(1, 1), UDim2.new(), 13, CREAM)
			n.TextWrapped = true
			n.TextXAlignment = Enum.TextXAlignment.Left
			n.TextYAlignment = Enum.TextYAlignment.Top
			n.Text = "・10回引くと、10回目はレア以上が確定（ステップアップは各ステップの確定も）\n・" .. GA.PITY .. "回引くと大当たりが確定（大当たりが出たら0から）\n・持っているキャラは強化ポイント +" .. GA.DUP_PT .. "、ボムは " .. GA.DUP_COINS .. "コインに\n・ステップ3は大当たりの確率が2倍"
			zAll(f)
		end)
		bHist.Activated:Connect(function()
			local h = (prof and prof.gh) or {}
			popOpen("引いた記録（新しい順・" .. #h .. "件）")
			local y = 0
			if #h == 0 then
				local f = popRow(0, 60)
				local l = txt(f, UDim2.fromScale(1, 1), UDim2.new(), 15, CREAM)
				l.Text = "まだありません"
				zAll(f)
			end
			for i, e in h do
				local g = poolOf(e.id)
				local rr = math.clamp(e.r or 1, 1, 4)
				local f = popRow(y, 34)
				stripe(f, i)
				local no = txt(f, UDim2.fromOffset(30, 34), UDim2.fromOffset(4, 0), 12, Color3.fromRGB(150, 155, 190))
				no.Text = tostring(i)
				uimg(iconOf(e.id), f, UDim2.fromOffset(28, 28), UDim2.fromOffset(38, 3))
				local a = txt(f, UDim2.new(1, -190, 1, 0), UDim2.fromOffset(74, 0), 15, if rr >= 3 then rareCol(rr) else Color3.new(1, 1, 1))
				a.TextXAlignment = Enum.TextXAlignment.Left
				a.Text = "<b>" .. (if g then g.name else e.id) .. "</b>"
				local tag = txt(f, UDim2.fromOffset(100, 22), UDim2.new(1, -8, 0.5, 0), 12, Color3.new(1, 1, 1), Vector2.new(1, 0.5))
				tag.BackgroundColor3 = rareCol(rr)
				tag.BackgroundTransparency = 0.3
				tag.Text = "<b>" .. (GA.RARE[rr]).n .. "</b>"
				Instance.new("UICorner", tag).CornerRadius = UDim.new(1, 0)
				zAll(f)
				y += 36
			end
		end)
		local exRows: { any } = {}
		local function exDraw()
			if #exRows > 0 and string.find(popT.Text, "交換所", 1, true) then
				popT.Text = "<b>交換所（メダル " .. ((prof and prof.gm) or 0) .. "枚）</b>"
			end
			for _, r in exRows do
				local g = poolOf(r.id)
				local have = g and ((g.kind == "char" and prof.own and prof.own[g.id]) or (g.kind == "bomb" and prof.bsu and prof.bsu[g.id]))
				if g and g.soon then
					btnState(r.b, r.l, "近日追加", false)
				elseif have then
					btnState(r.b, r.l, "持っている", false, true)
				else
					btnState(r.b, r.l, r.cost .. "枚で交換", (prof.gm or 0) >= r.cost)
				end
				r.b.ZIndex = 23
				r.l.ZIndex = 24
			end
		end
		exPlate.Activated:Connect(function()
			sfx("sfx_tap", 0.5)
			popOpen("交換所（メダル " .. ((prof and prof.gm) or 0) .. "枚）")
			exRows = {}
			local y = 0
			for i, e in GA.MEDAL_EX do
				local g = poolOf(e.id)
				local rr = if g then math.clamp(g.rare, 1, 4) else 1
				local f = popRow(y, 46)
				stripe(f, i)
				uimg(iconOf(e.id), f, UDim2.fromOffset(38, 38), UDim2.fromOffset(6, 4))
				local a = txt(f, UDim2.new(1, -210, 0, 22), UDim2.fromOffset(52, 3), 15, if rr >= 3 then rareCol(rr) else Color3.new(1, 1, 1))
				a.TextXAlignment = Enum.TextXAlignment.Left
				a.Text = "<b>" .. (if g then g.name else e.id) .. "</b>"
				local r2 = txt(f, UDim2.new(1, -210, 0, 16), UDim2.fromOffset(52, 25), 12, rareCol(rr))
				r2.TextXAlignment = Enum.TextXAlignment.Left
				r2.Text = (GA.RARE[rr]).n .. (if g and g.kind == "char" then "・キャラ" elseif g and g.kind == "bomb" then "・ボム" else "")
				local b, l = homeBtnMake(f, "", UDim2.fromOffset(138, 38), UDim2.new(1, -4, 0.5, 0), Vector2.new(1, 0.5))
				b.Activated:Connect(function()
					if b.Active then
						ev:FireServer({ t = "gachaEx", id = e.id })
					end
				end)
				zAll(f)
				table.insert(exRows, { b = b, l = l, id = e.id, cost = e.cost })
				y += 48
			end
			local f = popRow(y + 4, 36)
			local n = txt(f, UDim2.fromScale(1, 1), UDim2.new(), 13, CREAM)
			n.TextWrapped = true
			n.Text = "メダルはガチャを1回引くごとに1枚もらえます"
			zAll(f)
			exDraw()
		end)
		previewOpen = function(id: string)
			local g = poolOf(id)
			if not g then
				return
			end
			popOpen(g.name)
			-- くわしくは大きめの画面で、文字も大きく
			popP.Size = UDim2.fromOffset(660, 420)
			popT.TextSize = 24
			popT.TextColor3 = rareCol(g.rare)
			local f = popRow(0, 310)
			local rc = rareCol(g.rare)
			local have = (g.kind == "char" and prof and prof.own and prof.own[g.id]) or (g.kind == "bomb" and prof and prof.bsu and prof.bsu[g.id])
			-- 左：絵の台（レアの色のグラデーション＋うしろの光）
			local panel = Instance.new("Frame")
			panel.BackgroundColor3 = Color3.new(1, 1, 1)
			panel.Size = UDim2.fromOffset(240, 304)
			panel.Position = UDim2.fromOffset(0, 2)
			panel.ClipsDescendants = true
			panel:SetAttribute("bg", true)
			panel.Parent = f
			Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
			local pg = Instance.new("UIGradient")
			pg.Color = ColorSequence.new(rc:Lerp(Color3.new(0, 0, 0), 0.25), Color3.fromRGB(22, 16, 46))
			pg.Rotation = 90
			pg.Parent = panel
			local ps = Instance.new("UIStroke")
			ps.Color = rc
			ps.Thickness = 3
			ps.Parent = panel
			local glow = Instance.new("ImageLabel")
			glow.BackgroundTransparency = 1
			glow.Image = IMG["g_rays"] or ""
			glow.ImageTransparency = 0.55
			glow.Size = UDim2.fromOffset(420, 420)
			glow.AnchorPoint = Vector2.new(0.5, 0.5)
			glow.Position = UDim2.fromOffset(120, 110)
			glow:SetAttribute("bg", true)
			glow.Parent = panel
			-- 右：札と説明のカード
			local RX, RW = 256, 344
			local function pill(text: string, col: Color3, x: number, w: number)
				local l = txt(f, UDim2.fromOffset(w, 28), UDim2.fromOffset(x, 2), 15, Color3.new(1, 1, 1))
				l.BackgroundColor3 = col
				l.BackgroundTransparency = 0
				l.Text = "<b>" .. text .. "</b>"
				Instance.new("UICorner", l).CornerRadius = UDim.new(1, 0)
				local st = Instance.new("UIStroke")
				st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				st.Color = Color3.new(1, 1, 1)
				st.Transparency = 0.5
				st.Parent = l
			end
			pill((GA.RARE[g.rare]).n, rc, RX, 118)
			pill(if g.soon then "近日追加" elseif have then "持っている" else "まだ持っていない", if have then Color3.fromRGB(50, 150, 80) else Color3.fromRGB(80, 80, 110), RX + 126, 150)
			local y = 42
			local function sec(head: string, col: Color3, body: string, h: number)
				local c = Instance.new("Frame")
				c.BackgroundColor3 = Color3.fromRGB(14, 10, 34)
				c.BackgroundTransparency = 0.25
				c.Size = UDim2.fromOffset(RW, h)
				c.Position = UDim2.fromOffset(RX, y)
				c:SetAttribute("bg", true)
				c.Parent = f
				Instance.new("UICorner", c).CornerRadius = UDim.new(0, 10)
				local bar = Instance.new("Frame")
				bar.BackgroundColor3 = col
				bar.BorderSizePixel = 0
				bar.Size = UDim2.new(0, 5, 1, -16)
				bar.Position = UDim2.fromOffset(8, 8)
				bar.Parent = c
				Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
				local hd = txt(c, UDim2.new(1, -28, 0, 22), UDim2.fromOffset(20, 6), 16, col)
				hd.TextXAlignment = Enum.TextXAlignment.Left
				hd.Text = "<b>" .. head .. "</b>"
				local bd = txt(c, UDim2.new(1, -30, 1, -32), UDim2.fromOffset(20, 28), 15, CREAM)
				bd.TextWrapped = true
				bd.TextXAlignment = Enum.TextXAlignment.Left
				bd.TextYAlignment = Enum.TextYAlignment.Top
				bd.Text = body
				y += h + 8
			end
			if g.kind == "char" then
				-- 上半身（顔が大きく見えるように）
				local a = Instance.new("ImageLabel")
				a.BackgroundTransparency = 1
				a.Image = IMG["act_" .. g.id] or ""
				local UB: { [string]: { number } } = { nqserena = { 0.6, 0.2, 640 }, kaito = { 0.52, 0.12, 740 } }
				local fd = BX.actFace[g.id] or { 0.5, 0.2, 0.18, 1 }
				local ub = UB[g.id] or { fd[1], fd[2], 95 / fd[3] }
				a.Size = UDim2.fromOffset(ub[3] * fd[4], ub[3])
				a.AnchorPoint = Vector2.new(ub[1], ub[2])
				a.Position = UDim2.fromOffset(120, 104)
				a.Parent = panel
				local ci = Stats.charIndex(g.id)
				local c = ci and Config.Characters[ci]
				local O = Config.Ougi[g.id]
				local SP = Config.Upg and Config.Upg.SP and Config.Upg.SP[g.id]
				sec("とくちょう", Color3.fromRGB(140, 230, 255), if c then c.trait else "", 58)
				sec("奥義　" .. (if O then O.name else ""), YEL, if O then O.desc else "", if SP then 106 else 160)
				if SP then
					sec("とくべつ　" .. SP.n, Color3.fromRGB(200, 120, 255), SP.desc, 74)
				end
			else
				local bi = uimg(iconOf(g.id), panel, UDim2.fromOffset(170, 170), UDim2.fromOffset(120, 120), Vector2.new(0.5, 0.5))
				bi.ScaleType = Enum.ScaleType.Fit
				local bt0 = txt(panel, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -40), 17, YEL)
				bt0.Text = "<b>ボムの着せかえ</b>"
				sec("せつめい", Color3.fromRGB(140, 230, 255), "つけると、ボムの見た目と爆風の色が変わる", 74)
				if SS["blastC_" .. g.id] then
					local bb = Instance.new("Frame")
					bb.BackgroundColor3 = Color3.fromRGB(14, 10, 34)
					bb.BackgroundTransparency = 0.25
					bb.Size = UDim2.fromOffset(RW, 304 - y)
					bb.Position = UDim2.fromOffset(RX, y)
					bb:SetAttribute("bg", true)
					bb.Parent = f
					Instance.new("UICorner", bb).CornerRadius = UDim.new(0, 10)
					uimg("blastC_" .. g.id, bb, UDim2.fromOffset(130, 130), UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
					local bt = txt(bb, UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 1, -30), 15, YEL)
					bt.Text = "<b>爆風の色</b>"
				end
			end
			zAll(f)
		end

		-- ===== 引く =====
		local stage: Frame
		local busy = false
		for _, r in pbs do
			r.b.Activated:Connect(function()
				if busy or not prof or not r.on or (stage and stage.Visible) then
					return
				end
				busy = true
				task.delay(4, function()
					busy = false
				end)
				local pay = r.kind
				if r.kind == "tk" and r.n == 1 and GA.FREE_DAILY and prof.gf ~= BX.today then
					pay = "free"
				end
				ev:FireServer({ t = "gacha", n = r.n, pay = pay })
			end)
		end
		for id, t in tabUi do
			t.b.Activated:Connect(function()
				sfx("sfx_tap", 0.5)
				tab = id
				BX.gDraw()
			end)
		end
		close.Activated:Connect(function()
			gGui.Enabled = false
		end)

		-- ===== 演出のステージ =====
		stage = Instance.new("Frame")
		stage.BackgroundTransparency = 1
		stage.Size = UDim2.fromScale(1, 1)
		stage.Visible = false
		stage.ZIndex = 30
		stage.Parent = bg
		stage:GetPropertyChangedSignal("Visible"):Connect(function()
			mbg.Visible = not stage.Visible
			ui.Visible = not stage.Visible -- 演出中はメニューを消して、夜空だけにする
		end)
		local dim = Instance.new("Frame")
		dim.BackgroundColor3 = Color3.new(0, 0, 0)
		dim.BackgroundTransparency = 0.35
		dim.Size = UDim2.fromScale(1, 1)
		dim.Parent = stage
		local barT = Instance.new("Frame")
		barT.BackgroundColor3 = Color3.new(0, 0, 0)
		barT.BorderSizePixel = 0
		barT.Size = UDim2.fromScale(1, 0.12)
		barT.Parent = stage
		local barB = barT:Clone()
		barB.AnchorPoint = Vector2.new(0, 1)
		barB.Position = UDim2.fromScale(0, 1)
		barB.Parent = stage
		local sUi = scaled(stage)
		-- 後ろの光：なめらかな放射の光をゆっくり回す
		local rays = Instance.new("ImageLabel")
		rays.BackgroundTransparency = 1
		rays.Image = IMG["g_rays"] or ""
		rays.AnchorPoint = Vector2.new(0.5, 0.5)
		rays.Size = UDim2.fromOffset(560, 560)
		rays.Position = UDim2.fromOffset(410, 260)
		rays.ImageTransparency = 0.15
		rays.ZIndex = 2
		rays.Visible = false
		rays.Parent = sUi
		TS:Create(rays, TweenInfo.new(14, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
		local mach = uimg("gmM1", sUi, UDim2.fromOffset(190, 260), UDim2.fromOffset(410, 330), Vector2.new(0.5, 1))
		mach.ZIndex = 3
		local sOwl = uimg("gOwl1", sUi, UDim2.fromOffset(110, 120), UDim2.fromOffset(590, 330), Vector2.new(0.5, 1))
		sOwl.ZIndex = 3
		local cap = uimg("gcC1", sUi, UDim2.fromOffset(110, 110), UDim2.fromOffset(410, 260), Vector2.new(0.5, 0.5))
		cap.ZIndex = 6
		cap.Visible = false
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(1, 1)
		row.ZIndex = 5
		row.Parent = sUi
		local sil = Instance.new("ImageLabel")
		sil.BackgroundTransparency = 1
		sil.ScaleType = Enum.ScaleType.Fit
		sil.Image = IMG["g_sil2"] or IMG["g_sil"] or ""
		sil.Size = UDim2.fromOffset(520, 420)
		sil.AnchorPoint = Vector2.new(0.5, 0.5)
		sil.Position = UDim2.fromOffset(1300, 250)
		sil.ZIndex = 8
		sil.Parent = sUi
		local banner = txt(sUi, UDim2.fromOffset(800, 64), UDim2.fromOffset(410, 70), 30, YEL, Vector2.new(0.5, 0.5))
		banner.ZIndex = 12
		banner.TextStrokeTransparency = 0
		local bsc = Instance.new("UIScale")
		bsc.Parent = banner
		-- 太いゴシックの文字の絵（ある言葉だけ）。白い字なので、色は ImageColor3 でつける
		local SAYT = require(Shared:WaitForChild("SayText")) :: any
		local bImg = Instance.new("ImageLabel")
		bImg.BackgroundTransparency = 1
		bImg.AnchorPoint = Vector2.new(0.5, 0.5)
		bImg.ScaleType = Enum.ScaleType.Fit
		bImg.Size = UDim2.fromScale(0.5, 0.6)
		bImg.Position = UDim2.fromScale(0.5, 0.5)
		bImg.ZIndex = 13
		bImg.Visible = false
		bImg.Parent = banner
		banner:GetPropertyChangedSignal("Text"):Connect(function()
			if banner.Text == "" then
				bImg.Visible = false
			end
		end)
		local fx = Instance.new("Frame")
		fx.BackgroundTransparency = 1
		fx.Size = UDim2.fromScale(1, 1)
		fx.ZIndex = 10
		fx.Parent = sUi
		local cards = Instance.new("Frame")
		cards.BackgroundTransparency = 1
		cards.Size = UDim2.fromScale(1, 1)
		cards.ZIndex = 15
		cards.Parent = sUi
		local rAct = Instance.new("ImageLabel")
		rAct.BackgroundTransparency = 1
		rAct.ScaleType = Enum.ScaleType.Fit
		rAct.Size = UDim2.fromOffset(560, 400)
		rAct.AnchorPoint = Vector2.new(0.5, 0.5)
		rAct.Position = UDim2.fromOffset(410, 230)
		rAct.ZIndex = 14
		rAct.Visible = false
		rAct.Parent = sUi
		local flash = Instance.new("Frame")
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 1
		flash.Size = UDim2.fromScale(1, 1)
		flash.ZIndex = 40
		flash.Parent = stage
		local skip, skipL = homeBtnMake(sUi, "スキップ", UDim2.fromOffset(120, 42), UDim2.new(1, -6, 1, -6), Vector2.new(1, 1))
		skip.ZIndex = 20
		skipL.ZIndex = 21
		local okB, okL = homeBtnMake(sUi, "OK", UDim2.fromOffset(130, 44), UDim2.new(1, -6, 1, -6), Vector2.new(1, 1))
		okB.ZIndex = 20
		okL.ZIndex = 21

		local function tw(o: Instance, t: number, props: any, st: Enum.EasingStyle?, dir: Enum.EasingDirection?)
			local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
			x:Play()
			return x
		end
		local function doFlash(t: number)
			flash.BackgroundTransparency = 0
			tw(flash, t, { BackgroundTransparency = 1 })
		end
		local function say(s: string, col: Color3?)
			local nm = SAYT[s]
			banner.Text = "<b>" .. s .. "</b>"
			banner.TextColor3 = col or YEL
			banner.TextTransparency = if nm and SS[nm] then 1 else 0
			banner.TextStrokeTransparency = if nm and SS[nm] then 1 else 0
			if nm and SS[nm] then
				setImg(bImg, nm)
				bImg.ImageColor3 = col or YEL
				bImg.Visible = true
			else
				bImg.Visible = false
			end
			bsc.Scale = 0.3
			tw(bsc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		local function spray(name: string, n: number, cx: number, cy: number, dist: number, size: number, dur: number)
			for _ = 1, n do
				local a = math.random() * math.pi * 2
				local d = dist * (0.4 + math.random() * 0.6)
				local p = uimg(name, fx, UDim2.fromOffset(size, size), UDim2.fromOffset(cx, cy), Vector2.new(0.5, 0.5))
				p.ZIndex = 10
				p.Rotation = math.random(0, 359)
				tw(p, dur, { Position = UDim2.fromOffset(cx + math.cos(a) * d, cy + math.sin(a) * d), ImageTransparency = 1, Rotation = p.Rotation + math.random(-120, 120) })
				task.delay(dur, function()
					p:Destroy()
				end)
			end
		end
		local function ring(cx: number, cy: number, col: Color3?)
			local p = uimg("gfRing", fx, UDim2.fromOffset(60, 60), UDim2.fromOffset(cx, cy), Vector2.new(0.5, 0.5))
			p.ZIndex = 9
			if col then
				p.ImageColor3 = col
			end
			tw(p, 0.5, { Size = UDim2.fromOffset(360, 360), ImageTransparency = 1 })
			task.delay(0.5, function()
				p:Destroy()
			end)
		end
		local function stars(n: number)
			for i = 1, n do
				task.delay(i * 0.18, function()
					local x0 = math.random(500, 900)
					local p = uimg("gfShoot", fx, UDim2.fromOffset(90, 90), UDim2.fromOffset(x0, -40), Vector2.new(0.5, 0.5))
					p.ZIndex = 9
					tw(p, 0.7, { Position = UDim2.fromOffset(x0 - 420, 380), ImageTransparency = 0.6 }, Enum.EasingStyle.Linear)
					task.delay(0.7, function()
						p:Destroy()
					end)
				end)
			end
			sfx("sfx_g_whoosh", 0.7)
			sfx("sfx_item", 0.4)
		end
		local function capImg(c: number, st: string): string
			return "gc" .. st .. tostring(c)
		end

		local gen = 0
		local queue: { any } = {}
		local mode = "cards" -- 演出のあとの段階
		local topNew: any = nil
		local function showCards()
			mode = "cards"
			skip.Visible = false
			okB.Visible = true
			rAct.Visible = false
			cap.Visible = false
			mach.Visible = false
			sOwl.Visible = false
			rays.Visible = false
			row:ClearAllChildren()
			banner.Text = ""
			cards:ClearAllChildren()
			local n = #queue
			local cols = math.min(n, 5)
			local rows = math.ceil(n / 5)
			-- 題（上の黒い帯の上）
			local hd = uimg("resRibbon", cards, UDim2.fromOffset(250, 58), UDim2.fromOffset(410, 30), Vector2.new(0.5, 0.5))
			hd.ScaleType = Enum.ScaleType.Stretch
			hd.ZIndex = 15
			local hdL = txt(hd, UDim2.new(0.7, 0, 0, 24), UDim2.new(0.5, 0, 0, 22), 18, NAVY, Vector2.new(0.5, 0.5))
			hdL.TextStrokeTransparency = 1
			hdL.Text = "<b>ガチャ結果</b>"
			hdL.ZIndex = 16
			local CW, CH, GX, GY = 116, 156, 128, 166
			for i, it in queue do
				local c, r = (i - 1) % 5, (i - 1) // 5
				local rr = math.clamp(it.rare or 1, 1, 4)
				local x, y = 410 + (c - (cols - 1) / 2) * GX, 252 + (r - (rows - 1) / 2) * GY
				local f = uimg("gfr" .. rr, cards, UDim2.fromOffset(CW, CH), UDim2.fromOffset(x, y), Vector2.new(0.5, 0.5))
				f.ScaleType = Enum.ScaleType.Stretch
				f.ZIndex = 15
				local ic = uimg(iconOf(it.id), f, UDim2.fromOffset(64, 64), UDim2.new(0.5, 0, 0, 18), Vector2.new(0.5, 0))
				ic.ZIndex = 16
				local rl = txt(f, UDim2.new(1, -16, 0, 16), UDim2.new(0.5, 0, 0, 84), 13, rareCol(rr), Vector2.new(0.5, 0))
				rl.Text = "<b>" .. (GA.RARE[rr]).n .. "</b>"
				rl.ZIndex = 16
				local nl = txt(f, UDim2.new(1, -18, 0, 20), UDim2.new(0.5, 0, 0, 101), 15, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
				nl.TextScaled = true
				local nlc = Instance.new("UITextSizeConstraint")
				nlc.MaxTextSize = 15
				nlc.Parent = nl
				nl.Text = "<b>" .. (it.name or "") .. "</b>"
				nl.ZIndex = 16
				local gl = txt(f, UDim2.new(1, -18, 0, 28), UDim2.new(0.5, 0, 0, 122), 11, CREAM, Vector2.new(0.5, 0))
				gl.TextWrapped = true
				gl.Text = it.got or ""
				gl.ZIndex = 16
				if it.got == "仲間になった！" or it.got == "手に入れた！" then
					local nw = txt(f, UDim2.fromOffset(46, 20), UDim2.fromOffset(-4, -6), 13, Color3.new(1, 1, 1))
					nw.BackgroundColor3 = Color3.fromRGB(230, 40, 60)
					nw.BackgroundTransparency = 0
					nw.Text = "<b>NEW</b>"
					nw.ZIndex = 17
					nw.Rotation = -10
					Instance.new("UICorner", nw).CornerRadius = UDim.new(0, 6)
				end
				local sc = Instance.new("UIScale")
				sc.Scale = 0
				sc.Parent = f
				task.delay(0.05 * i, function()
					tw(sc, 0.3, { Scale = if n == 1 then 1.5 else 1 }, Enum.EasingStyle.Back)
					if rr >= 3 then
						spray("gfSpark", 5, f.Position.X.Offset, f.Position.Y.Offset, 90, 24, 0.6)
					end
				end)
			end
			sfx("sfx_g_card", 0.8)
			for i = 2, math.min(#queue, 10) do
				task.delay(0.05 * i, function()
					sfx("sfx_g_card", 0.5)
				end)
			end
		end
		local function showNew()
			-- 新しく仲間になったキャラは大きく
			mode = "new"
			cards:ClearAllChildren()
			cap.Visible = false
			mach.Visible = false
			row:ClearAllChildren()
			rAct.Image = IMG["act_" .. topNew.id] or ""
			rAct.Visible = true
			rAct.Size = UDim2.fromOffset(100, 70)
			rAct.Position = UDim2.fromOffset(410, 215)
			tw(rAct, 0.5, { Size = UDim2.fromOffset(500, 360) }, Enum.EasingStyle.Back)
			rays.Visible = true
			rays.Size = UDim2.fromOffset(900, 900)
			rays.Position = UDim2.fromOffset(410, 230)
			rays.ImageColor3 = rareCol(topNew.rare)
			say(topNew.name .. " が仲間に！", rareCol(topNew.rare))
			banner.Position = UDim2.fromOffset(410, 440)
			spray(if topNew.rare >= 4 then "gfPetal" else "gfConf", 18, 410, 230, 380, 60, 1.4)
			sfx("sfx_g_fanfare", 0.9)
			sfx("sfx_g_shine", 0.6)
			okB.Visible = true
			skip.Visible = false
		end
		local function finish()
			if topNew and mode ~= "new" and mode ~= "cards" then
				showNew()
			else
				showCards()
			end
		end
		skip.Activated:Connect(function()
			gen += 1
			flash.BackgroundTransparency = 1
			sil.Position = UDim2.fromOffset(1300, 250)
			if topNew then
				showNew()
			else
				showCards()
			end
		end)
		okB.Activated:Connect(function()
			if mode == "new" then
				banner.Position = UDim2.fromOffset(410, 70)
				showCards()
			else
				stage.Visible = false
				tw(bgJp, 0.6, { ImageTransparency = 1 })
				setImg(owl :: any, "gOwl1")
				BX.gDraw()
			end
		end)

		local function play(list: { any }, quick: boolean?)
			gen += 1
			local my = gen
			queue = list
			mode = "anim"
			topNew = nil
			local best, bestI = 0, 1
			for i, it in list do
				if (it.rare or 1) > best then
					best, bestI = it.rare or 1, i
				end
				local g = poolOf(it.id)
				if g and g.kind == "char" and (it.rare or 1) >= 3 and string.sub(it.got or "", 1, 3) ~= "持っ" and IMG["act_" .. it.id] then
					if not topNew or it.rare > topNew.rare then
						topNew = it
					end
				end
			end
			stage.Visible = true
			cards:ClearAllChildren()
			row:ClearAllChildren()
			fx:ClearAllChildren()
			rAct.Visible = false
			okB.Visible = false
			skip.Visible = true
			banner.Text = ""
			banner.Position = UDim2.fromOffset(410, 70)
			if quick then
				finish()
				return
			end
			local function W(t: number): boolean
				task.wait(t)
				return gen == my
			end
			-- どの演出を出すか（確定演出はうそをつかない。ヒントはときどきハズレ）
			local jp = best >= 4
			local F = {
				moon = best >= 3 and math.random() < (if jp then 0.6 else 0.35),
				royal = jp and math.random() < 0.45,
				sil = jp and math.random() < 0.5,
				kaito = best >= 3 and math.random() < 0.25,
				stars = (best >= 3 and math.random() < 0.6) or math.random() < 0.12,
				hint = (best >= 3 and math.random() < 0.6) or math.random() < 0.15,
				rainbow = jp and math.random() < 0.3,
			}
			if jp and not (F.moon or F.royal or F.sil or F.rainbow) then
				F.moon = true
			end
			local cEnd = if F.rainbow then 5 else best
			local cStart = cEnd
			if not F.rainbow and best >= 2 and math.random() < 0.55 then
				cStart = math.max(1, best - (if best >= 3 and math.random() < 0.35 then 2 else 1))
			end
			local fake = cStart == cEnd and cEnd < 4 and math.random() < 0.25

			-- 1. 暗くなって、帯が入る
			dim.BackgroundTransparency = 1
			tw(dim, 0.3, { BackgroundTransparency = 0.35 })
			barT.Position = UDim2.fromScale(0, -0.12)
			barB.Position = UDim2.fromScale(0, 1.12)
			tw(barT, 0.3, { Position = UDim2.fromScale(0, 0) })
			tw(barB, 0.3, { Position = UDim2.fromScale(0, 1) })
			mach.Visible = true
			setImg(mach, "gmM1")
			mach.Position = UDim2.fromOffset(410, 330)
			sOwl.Visible = true
			setImg(sOwl, if F.hint then "gOwl3" else "gOwl1")
			cap.Visible = false
			rays.Visible = false
			sfx("sfx_ready", 0.7)
			if F.hint then
				say("！？", Color3.new(1, 1, 1))
				sfx("sfx_hit", 0.6)
			end
			if F.moon then
				tw(bgJp, 0.8, { ImageTransparency = 0 })
			end
			if not W(0.7) then
				return
			end
			banner.Text = ""
			if F.stars then
				stars(5)
				if not W(0.9) then
					return
				end
			end
			-- 2. ハンドルを回す
			setImg(sOwl, "gOwl2")
			for k = 1, 2 do
				for _, nm in { "gmM2", "gmM3", "gmM1" } do
					setImg(mach, if F.royal and k == 2 then "gmMR" else nm)
					if nm == "gmM2" then
						sfx("sfx_g_crank", 0.8)
					end
					if not W(0.16) then
						return
					end
				end
				if F.royal and k == 1 then
					doFlash(0.5)
					setImg(mach, "gmMR")
					ring(410, 200, PURP)
					spray("gfSpark", 10, 410, 160, 200, 34, 0.8)
					local cr = uimg("gfCrown", fx, UDim2.fromOffset(40, 34), UDim2.fromOffset(410, 70), Vector2.new(0.5, 0.5))
					cr.ZIndex = 9
					tw(cr, 0.6, { Size = UDim2.fromOffset(120, 100), ImageTransparency = 1 }, Enum.EasingStyle.Back)
					say("王冠マシン！", PURP)
					sfx("sfx_g_shine", 0.9)
					if not W(0.9) then
						return
					end
					banner.Text = ""
				end
			end
			-- 3. カプセルが出る（10回なら並べる）
			if #list > 1 then
				for i, it in list do
					if i ~= bestI then
						local c = math.clamp(it.rare or 1, 1, 4)
						local x = 110 + ((if i < bestI then i else i - 1) - 1) * 66
						local p = uimg(capImg(c, "C"), row, UDim2.fromOffset(56, 56), UDim2.fromOffset(410, 300), Vector2.new(0.5, 0.5))
						p.ZIndex = 5
						p:SetAttribute("c", c)
						tw(p, 0.25, { Position = UDim2.fromOffset(if x >= 340 then x + 140 else x, 430) }, Enum.EasingStyle.Bounce)
						sfx("sfx_put", 0.4)
						if not W(0.08) then
							return
						end
					end
				end
				if not W(0.3) then
					return
				end
				-- ほかのカプセルを順に開ける
				for _, p in row:GetChildren() do
					if p:IsA("ImageLabel") then
						local c = p:GetAttribute("c") :: number
						setImg(p, capImg(c, "O"))
						spray("gfSpark", 3, p.Position.X.Offset, p.Position.Y.Offset, 40, 18, 0.4)
						sfx("sfx_g_pop", 0.45)
						if not W(0.1) then
							return
						end
					end
				end
			end
			-- 本命のカプセル：マシンから、またはカイトが届ける
			cap.Visible = true
			setImg(cap, capImg(cStart, "C"))
			cap.Size = UDim2.fromOffset(80, 80)
			cap.Rotation = 0
			if F.kaito then
				say("お届けものです！", CYAN)
				local bike = uimg("oKaBike1", fx, UDim2.fromOffset(150, 205), UDim2.fromOffset(-120, 300), Vector2.new(0.5, 0.5))
				bike.ZIndex = 7
				cap.Position = UDim2.fromOffset(-120, 250)
				tw(bike, 0.8, { Position = UDim2.fromOffset(410, 300) }, Enum.EasingStyle.Linear)
				tw(cap, 0.8, { Position = UDim2.fromOffset(410, 240) }, Enum.EasingStyle.Linear)
				for i = 1, 8 do
					setImg(bike, if i % 2 == 0 then "oKaBike1" else "oKaBike2")
					if not W(0.1) then
						return
					end
				end
				tw(bike, 0.6, { Position = UDim2.fromOffset(1000, 300) }, Enum.EasingStyle.Linear)
				tw(cap, 0.3, { Position = UDim2.fromOffset(410, 260) }, Enum.EasingStyle.Bounce)
				sfx("sfx_put", 0.7)
				if not W(0.6) then
					return
				end
				banner.Text = ""
			else
				cap.Position = UDim2.fromOffset(450, 300)
				tw(cap, 0.45, { Position = UDim2.fromOffset(410, 260) }, Enum.EasingStyle.Bounce)
				sfx("sfx_put", 0.7)
				if not W(0.6) then
					return
				end
			end
			-- 4. 大きく見せる
			tw(cap, 0.4, { Size = UDim2.fromOffset(170, 170) }, Enum.EasingStyle.Back)
			tw(mach, 0.4, { Position = UDim2.fromOffset(410, 820) })
			if cEnd == 5 then
				rays.Visible = true
				rays.Size = UDim2.fromOffset(560, 560)
				rays.Position = UDim2.fromOffset(410, 260)
				rays.ImageColor3 = Color3.new(1, 1, 1)
				say("！！！", Color3.fromRGB(255, 150, 220))
				spray("gfConf", 12, 410, 260, 260, 50, 1)
				sfx("sfx_g_shine", 0.9)
			end
			if not W(0.6) then
				return
			end
			-- 5. ひびが入って、色が上がる
			local c = cStart
			local function shake(n: number)
				for i = 1, n do
					tw(cap, 0.06, { Rotation = if i % 2 == 0 then 10 else -10 })
					task.wait(0.07)
				end
				tw(cap, 0.06, { Rotation = 0 })
			end
			while c < cEnd do
				setImg(cap, capImg(c, "K"))
				sfx("sfx_g_crack", 0.8)
				shake(6)
				if not W(0.35) then
					return
				end
				c += 1
				doFlash(0.4)
				setImg(cap, capImg(c, "C"))
				ring(410, 260, rareCol(math.min(c, 4)))
				spray("gfSpark", 8, 410, 260, 150, 30, 0.6)
				setImg(sOwl, "gOwl3")
				sfx("sfx_g_shine", 0.8)
				if not W(0.55) then
					return
				end
			end
			if fake then
				setImg(cap, capImg(c, "K"))
				shake(6)
				if not W(0.3) then
					return
				end
				setImg(cap, capImg(c, "C"))
				say("……", Color3.new(1, 1, 1))
				if not W(0.6) then
					return
				end
				banner.Text = ""
			end
			-- 6. シルエットのカットイン（大当たり確定）
			if F.sil then
				tw(dim, 0.2, { BackgroundTransparency = 0.1 })
				sil.Position = UDim2.fromOffset(1300, 250)
				tw(sil, 0.35, { Position = UDim2.fromOffset(410, 250) }, Enum.EasingStyle.Back)
				sfx("sfx_g_whoosh", 1)
				if not W(0.4) then
					return
				end
				say("確定！", Color3.fromRGB(255, 220, 80))
				sfx("sfx_g_shine", 1)
				spray("gfPetal", 14, 410, 250, 360, 50, 1.2)
				if not W(1.3) then
					return
				end
				tw(sil, 0.3, { Position = UDim2.fromOffset(-500, 250) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tw(dim, 0.3, { BackgroundTransparency = 0.35 })
				banner.Text = ""
				if not W(0.35) then
					return
				end
			end
			-- 7. 開ける（スーパーレア以上はドラムロールでためる）
			setImg(cap, capImg(cEnd, "K"))
			if cEnd >= 3 then
				sfx("sfx_g_drum", 0.9)
				for _ = 1, 3 do
					shake(4)
					if not W(0.3) then
						return
					end
				end
			end
			shake(8)
			if not W(0.25) then
				return
			end
			doFlash(if cEnd >= 3 then 0.8 else 0.4)
			setImg(cap, capImg(cEnd, "O"))
			sfx("sfx_g_pop", 0.9)
			rays.Visible = cEnd >= 2
			rays.ImageColor3 = if cEnd == 5 then Color3.new(1, 1, 1) else rareCol(math.min(cEnd, 4))
			rays.Size = UDim2.fromOffset(680, 680)
			rays.Position = UDim2.fromOffset(410, 260)
			ring(410, 260, rareCol(math.min(cEnd, 4)))
			if cEnd >= 2 then
				spray("gfConf", 10, 410, 240, 300, 50, 1)
			end
			if cEnd >= 3 then
				local b = uimg("gfBurst", fx, UDim2.fromOffset(80, 80), UDim2.fromOffset(410, 240), Vector2.new(0.5, 0.5))
				b.ZIndex = 9
				tw(b, 0.6, { Size = UDim2.fromOffset(420, 420), ImageTransparency = 1, Rotation = 90 })
				sfx("sfx_boom", 0.6)
			end
			if cEnd >= 4 then
				spray("gfPetal", 16, 410, 240, 380, 56, 1.3)
			end
			setImg(sOwl, ({ "gOwl5", "gOwl4", "gOwl4", "gOwl6", "gOwl6" })[cEnd])
			if cEnd >= 4 then
				sfx("sfx_g_fanfare", 0.9)
			elseif cEnd >= 2 then
				sfx("sfx_g_shine", 0.8)
			else
				sfx("sfx_coin", 0.7)
			end
			local it = list[bestI]
			say((it.name or "") .. "！", rareCol(math.min(cEnd, 4)))
			if not W(if cEnd >= 3 then 1.4 else 0.9) then
				return
			end
			finish()
		end

		BX.gRes = function(m: any)
			busy = false
			gGui.Enabled = true
			pop.Visible = false
			play(m.list or {}, m.ex == true)
		end
		BX.gDraw = function()
			if not prof then
				return
			end
			if gGui.Enabled and not homeGui.Enabled then
				gGui.Enabled = false
			end
			bars[1].Text = tostring(prof.dia or 0)
			bars[2].Text = tostring(prof.gt or 0)
			exL.Text = "交換所　<font color=\"#FFD21E\">" .. (prof.gm or 0) .. "</font>"
			for id, t in tabUi do
				t.st.Color = if id == tab then YEL else Color3.fromRGB(90, 80, 140)
				t.b.ImageTransparency = if id == tab then 0 else 0.45
			end
			local gp = prof.gp or 0
			local left = math.max(1, GA.PITY - gp)
			local isPick = tab == "pick"
			pickB.Visible, pityL.Visible, pityBg.Visible, pityCrown.Visible = isPick, isPick, isPick, isPick
			for _, r in stepRows do
				r.f.Visible = not isPick
			end
			pT1.b.Visible, pT10.b.Visible, pD1.b.Visible, pD10.b.Visible = isPick, isPick, isPick, isPick
			pStep.b.Visible = not isPick
			tenBadge.Visible = isPick
			local free = GA.FREE_DAILY and prof.gf ~= BX.today
			freeTag.Visible = isPick and free
			kvBadge.Text = if isPick then "<b>ピックアップ</b>" else "<b>ステップアップ</b>"
			kv.Image = if isPick then (IMG["g_kv"] or IMG["act_nqserena"] or "") else (IMG["g_kv_step"] or IMG["g_kv"] or IMG["act_nqserena"] or "")
			kvName.Text = "<b>大当たり：クイーンセレナ</b>"
			if isPick then
				sideT.Text = "<b>ナイトクイーン・ガチャ</b>"
				pickB.Text = "大当たりの<font color=\"#C878FF\"><b>クイーンセレナ</b></font>と、スーパーレアの<font color=\"#FFD21E\"><b>カイト</b></font>が出る！\n\n・10回引くとレア以上1つ確定\n・1日1回、無料で1回引ける"
				pityL.Text = "大当たり確定まで あと <b>" .. left .. "</b> 回"
				pityFill.Size = UDim2.fromScale(math.clamp(gp / GA.PITY, 0, 1), 1)
				kvInfo.Text = "<b>常設</b>　" .. GA.PITY .. "回で大当たり確定"
			else
				sideT.Text = "<b>ステップアップ（今：STEP " .. (prof.su or 1) .. "）</b>"
				kvInfo.Text = "<b>ステップ5で大当たり確定！</b>"
				for i, r in stepRows do
					local cur = i == (prof.su or 1)
					r.f.BackgroundColor3 = if cur then Color3.fromRGB(110, 60, 170) else Color3.fromRGB(40, 30, 80)
					r.s.Enabled = cur
					r.f.BackgroundTransparency = if i < (prof.su or 1) then 0.5 else 0
				end
			end
			local function setB(r: any, text: string, on: boolean)
				r.l.Text = text
				r.on = on
				r.b.ImageColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 140)
			end
			if free then
				setB(pT1, "<b>無料で1回</b>", true)
			else
				setB(pT1, "<b>1回</b>  <font size=\"12\">チケット" .. GA.TK1 .. "</font>", (prof.gt or 0) >= GA.TK1)
			end
			setB(pT10, "<b>10回</b>  <font size=\"12\">チケット" .. GA.TK10 .. "</font>", (prof.gt or 0) >= GA.TK10)
			if BX.pr then
				setB(pD1, "<font size=\"12\">この地域では使えません</font>", false)
				setB(pD10, "<font size=\"12\">この地域では使えません</font>", false)
				setB(pStep, "<font size=\"12\">この地域では使えません</font>", false)
			else
				setB(pD1, "<b>1回</b>  <font size=\"12\">ダイヤ" .. GA.DIA1 .. "</font>", (prof.dia or 0) >= GA.DIA1)
				setB(pD10, "<b>10回</b>  <font size=\"12\">ダイヤ" .. GA.DIA10 .. "</font>", (prof.dia or 0) >= GA.DIA10)
				local st = GA.STEP[prof.su or 1] or GA.STEP[1]
				setB(pStep, "<b>STEP" .. (prof.su or 1) .. "　10回引く</b>  <font size=\"12\">ダイヤ" .. st.cost .. "</font>", (prof.dia or 0) >= st.cost)
			end
			if pop.Visible and #exRows > 0 then
				exDraw()
			end
		end
		BX.gOpen = function()
			pop.Visible = false
			stage.Visible = false
			gGui.Enabled = true
			BX.gDraw()
			owlSay(LINES[math.random(1, #LINES)])
		end
		-- ときどきフクロウがしゃべる
		task.spawn(function()
			while true do
				task.wait(math.random(7, 11))
				if gGui.Enabled and not stage.Visible and not pop.Visible then
					owlSay(LINES[math.random(1, #LINES)])
				end
			end
		end)
	end
	buildGacha()
end

local onData
local onReward
do
	-- ミッション・プレゼント（ログインボーナス）・お知らせ
	------------------------------------------------------------------------
	local srvToday = 0
	local pnGui = Instance.new("ScreenGui")
	pnGui.Name = "BC_Panel"
	pnGui.ResetOnSpawn = false
	pnGui.IgnoreGuiInset = true
	pnGui.DisplayOrder = 14
	pnGui.Enabled = false
	pnGui.Parent = pgui
	local pnBg = Instance.new("TextButton")
	pnBg.Text = ""
	pnBg.AutoButtonColor = false
	pnBg.BackgroundColor3 = Color3.new(0, 0, 0)
	pnBg.BackgroundTransparency = 0.45
	pnBg.Size = UDim2.fromScale(1, 1)
	pnBg.Parent = pnGui
	local pnUi = Instance.new("Frame")
	pnUi.BackgroundTransparency = 1
	pnUi.Size = UDim2.fromScale(1, 1)
	pnUi.Parent = pnBg
	local pnScale = Instance.new("UIScale")
	pnScale.Parent = pnUi
	local function fitPn()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 820, vp.Y / 500), 0.5, 1.3)
		pnScale.Scale = sc
		pnUi.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitPn()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitPn)
	local pnCard = card(pnUi, UDim2.fromOffset(600, 400), UDim2.fromScale(0.5, 0.5))
	pnCard.AnchorPoint = Vector2.new(0.5, 0.5)
	local pnTitle = utext(pnCard, UDim2.new(1, -120, 0, 34), UDim2.new(0.5, 0, 0, 12), 24, YEL, Vector2.new(0.5, 0))
	local pnClose = homeBtnMake(pnCard, "閉じる", UDim2.fromOffset(110, 40), UDim2.new(1, -12, 0, 10), Vector2.new(1, 0))
	local pnList = Instance.new("ScrollingFrame")
	pnList.BackgroundTransparency = 1
	pnList.BorderSizePixel = 0
	pnList.Size = UDim2.new(1, -28, 1, -70)
	pnList.Position = UDim2.fromOffset(14, 58)
	pnList.ScrollBarThickness = 6
	pnList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	pnList.CanvasSize = UDim2.new()
	pnList.Parent = pnCard
	local pnLay = Instance.new("UIListLayout")
	pnLay.Padding = UDim.new(0, 8)
	pnLay.SortOrder = Enum.SortOrder.LayoutOrder
	pnLay.Parent = pnList
	local pnKind = ""
	local boardData: any = nil -- ランキング（サーバーから）
	pnClose.Activated:Connect(function()
		pnGui.Enabled = false
		pnKind = ""
	end)

	local function pnRow(order: number, h: number): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.fromRGB(45, 50, 90)
		f.Size = UDim2.new(1, -10, 0, h)
		f.LayoutOrder = order
		f.Parent = pnList
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
		return f
	end

	local function missionReady(): boolean
		if not prof or not prof.dm then
			return false
		end
		local fresh = prof.dm.day ~= srvToday
		for _, m in Config.Daily.missions(srvToday) do
			local c = if fresh then 0 else (prof.dm.c[m.key] or 0)
			if c >= m.n and not (not fresh and prof.dm.got[m.id]) then
				return true
			end
		end
		return false
	end
	local function achHave(a: any): number
		if not prof then
			return 0
		end
		if a.key == "stars" then
			local n = 0
			for _, rec in prof.st do
				n += rec.s or 1
			end
			return n
		elseif a.key == "hire" then
			local n = 0
			for _ in prof.own do
				n += 1
			end
			return n
		end
		return (prof.ac and prof.ac[a.key]) or 0
	end
	local function achReady(): boolean
		if not prof or not prof.ag then
			return false
		end
		for _, a in Config.Achievements do
			if not prof.ag[a.id] and achHave(a) >= a.n then
				return true
			end
		end
		return false
	end
	local function loginReady(): boolean
		return prof ~= nil and prof.lb ~= nil and prof.lb.day ~= srvToday and srvToday > 0
	end

	local function drawPanel()
		if not pnGui.Enabled or not prof then
			return
		end
		for _, ch in pnList:GetChildren() do
			if ch:IsA("Frame") then
				ch:Destroy()
			end
		end
		if pnKind == "mission" then
			pnTitle.Text = "デイリーミッション"
			local fresh = prof.dm.day ~= srvToday
			for i, m in Config.Daily.missions(srvToday) do
				local c = if fresh then 0 else (prof.dm.c[m.key] or 0)
				local got = not fresh and prof.dm.got[m.id] == true
				local f = pnRow(i, 64)
				local l = utext(f, UDim2.new(1, -170, 1, 0), UDim2.fromOffset(14, 0), 17)
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.RichText = true
				l.Text = m.name .. "\n<font color=\"#FFD21E\" size=\"14\">" .. math.min(c, m.n) .. " / " .. m.n .. "　報酬 " .. m.coins .. "コイン</font>"
				local b, bl = homeBtnMake(f, "", UDim2.fromOffset(140, 44), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
				if got then
					btnState(b, bl, "受け取り済み", false)
				elseif c >= m.n then
					btnState(b, bl, "受け取る", true)
				else
					btnState(b, bl, "まだ", false)
				end
				b.Activated:Connect(function()
					if b.Active then
						ev:FireServer({ t = "mclaim", c = m.id })
					end
				end)
			end
			local f = pnRow(99, 30)
			f.BackgroundTransparency = 1
			local l = utext(f, UDim2.fromScale(1, 1), UDim2.new(), 14, CREAM)
			l.Text = "毎日 日本時間の0時に新しくなります"
		elseif pnKind == "gift" then
			pnTitle.Text = "ログインボーナス"
			local n = prof.lb.n
			local ready = loginReady()
			local f = pnRow(1, 150)
			f.BackgroundTransparency = 1
			local grid = Instance.new("UIGridLayout")
			grid.CellSize = UDim2.fromOffset(72, 120)
			grid.CellPadding = UDim2.fromOffset(8, 0)
			grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
			grid.Parent = f
			local nextN = n % #Config.Daily.LOGIN + 1
			for d, coins in Config.Daily.LOGIN do
				local cell = Instance.new("Frame")
				cell.BackgroundColor3 = Color3.fromRGB(45, 50, 90)
				cell.Parent = f
				Instance.new("UICorner", cell).CornerRadius = UDim.new(0, 10)
				local stc = Instance.new("UIStroke")
				stc.Color = YEL
				stc.Thickness = 3
				stc.Enabled = ready and d == nextN
				stc.Parent = cell
				local dl = utext(cell, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 6), 14)
				dl.Text = d .. "日目"
				uimg("dCoin", cell, UDim2.fromOffset(44, 44), UDim2.new(0.5, 0, 0, 32), Vector2.new(0.5, 0))
				local cl = utext(cell, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 82), 16, YEL)
				cl.Text = tostring(coins)
				local done = if ready then d < nextN else d <= n
				if done then
					cell.BackgroundTransparency = 0.5
					cl.Text = "済"
				end
			end
			local f2 = pnRow(2, 70)
			f2.BackgroundTransparency = 1
			local b, bl = homeBtnMake(f2, "", UDim2.fromOffset(220, 52), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
			if ready then
				btnState(b, bl, nextN .. "日目を受け取る", true)
			else
				btnState(b, bl, "今日は受け取り済み", false)
			end
			b.Activated:Connect(function()
				if b.Active then
					ev:FireServer({ t = "login" })
				end
			end)
			-- プレゼントコード
			local f3 = pnRow(3, 64)
			local cl3 = utext(f3, UDim2.fromOffset(110, 44), UDim2.new(0, 12, 0.5, 0), 15, YEL, Vector2.new(0, 0.5))
			cl3.Text = "コード入力"
			local box = Instance.new("TextBox")
			box.Font = Enum.Font.GothamBold
			box.TextSize = 18
			box.TextColor3 = Color3.fromRGB(20, 20, 40)
			box.PlaceholderText = "コードを入れてね"
			box.PlaceholderColor3 = Color3.fromRGB(120, 120, 140)
			box.Text = ""
			box.ClearTextOnFocus = false
			box.BackgroundColor3 = Color3.fromRGB(245, 240, 225)
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = UDim2.new(0, 124, 0.5, 0)
			box.Size = UDim2.new(1, -124 - 140, 0, 40)
			box:SetAttribute("noFit", true)
			box.Parent = f3
			Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
			local cb, cbl = homeBtnMake(f3, "受け取る", UDim2.fromOffset(120, 44), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
			btnState(cb, cbl, "受け取る", true)
			cb.Activated:Connect(function()
				if box.Text ~= "" then
					ev:FireServer({ t = "code", code = box.Text })
				end
			end)
		elseif pnKind == "ach" then
			pnTitle.Text = "実績"
			for i, a in Config.Achievements do
				local have = achHave(a)
				local got = prof.ag and prof.ag[a.id] == true
				local f = pnRow(i, 64)
				local l = utext(f, UDim2.new(1, -170, 1, 0), UDim2.fromOffset(14, 0), 17)
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.RichText = true
				l.Text = a.name .. "\n<font color=\"#FFD21E\" size=\"14\">" .. math.min(have, a.n) .. " / " .. a.n .. "　報酬 " .. a.coins .. "コイン</font>"
				local b, bl = homeBtnMake(f, "", UDim2.fromOffset(140, 44), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
				if got then
					btnState(b, bl, "受け取り済み", false)
				elseif have >= a.n then
					btnState(b, bl, "受け取る", true)
				else
					btnState(b, bl, "まだ", false)
				end
				b.Activated:Connect(function()
					if b.Active then
						ev:FireServer({ t = "aclaim", c = a.id })
					end
				end)
			end
		elseif pnKind == "shop" then
			pnTitle.Text = "ショップ"
			local SH = Config.Shop
			local MPS = game:GetService("MarketplaceService")
			local isVip = me:GetAttribute("BC_VIP") == true
			local function item(order: number, title: string, desc: string, label: string, on: boolean, buy: () -> ())
				local f = pnRow(order, 72)
				local l = utext(f, UDim2.new(1, -170, 1, 0), UDim2.fromOffset(14, 0), 17)
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextWrapped = true
				l.RichText = true
				l.Text = "<b>" .. title .. "</b>\n<font color=\"#FFD21E\" size=\"13\">" .. desc .. "</font>"
				local b, bl = homeBtnMake(f, "", UDim2.fromOffset(140, 46), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
				btnState(b, bl, label, on)
				b.Activated:Connect(function()
					if b.Active then
						buy()
					end
				end)
			end
			item(1, SH.VIP.name, SH.VIP.desc, if isVip then "持っています" elseif SH.VIP.id == 0 then "準備中" else "R$ " .. SH.VIP.rb, not isVip and SH.VIP.id ~= 0, function()
				MPS:PromptGamePassPurchase(me, SH.VIP.id)
			end)
			if not prof.sb then
				item(2, SH.STARTER.name, SH.STARTER.desc, if SH.STARTER.id == 0 then "準備中" else "R$ " .. SH.STARTER.rb, SH.STARTER.id ~= 0, function()
					MPS:PromptProductPurchase(me, SH.STARTER.id)
				end)
			end
			for i, pk in SH.PACKS do
				local d = pk.coins .. "コイン" .. (if pk.bonus > 0 then "　＋おまけ " .. pk.bonus else "")
				item(2 + i, pk.name, d, if pk.id == 0 then "準備中" else "R$ " .. pk.rb, pk.id ~= 0, function()
					MPS:PromptProductPurchase(me, pk.id)
				end)
			end
			if not BX.pr then
				for i, pk in SH.DIA_PACKS do
					local d = pk.dia .. "ダイヤ（ガチャ用）" .. (if pk.bonus > 0 then "　＋おまけ " .. pk.bonus else "")
					item(10 + i, pk.name, d, if pk.id == 0 then "準備中" else "R$ " .. pk.rb, pk.id ~= 0, function()
						MPS:PromptProductPurchase(me, pk.id)
					end)
				end
			end
			if me.UserId == game.CreatorId and game.CreatorType == Enum.CreatorType.User then
				item(50, "テスト用（持ち主だけ）", "コイン +5000・ダイヤ +3000・チケット +10", "もらう", true, function()
					ev:FireServer({ t = "testCoins" })
				end)
			end
			local nf = pnRow(60, 40)
			nf.BackgroundTransparency = 1
			local nl = utext(nf, UDim2.fromScale(1, 1), UDim2.new(), 13, CREAM)
			nl.TextWrapped = true
			nl.Text = "買えるのはコイン・ダイヤ・VIPです。ガチャの確率はガチャ画面に出ています。キャラの強化には上限があるので、だれでも遊んで追いつけます。"
		elseif pnKind == "board" then
			pnTitle.Text = "週間ランキング"
			local f0 = pnRow(0, 30)
			f0.BackgroundTransparency = 1
			local l0 = utext(f0, UDim2.fromScale(1, 1), UDim2.new(), 15, CREAM)
			l0.RichText = true
			if not boardData then
				l0.Text = "読み込み中…"
			else
				l0.Text = "あなたの今週　撃破 <font color=\"#FFD21E\">" .. boardData.my.ko .. "</font>　勝利 <font color=\"#FFD21E\">" .. boardData.my.win .. "</font>　（対戦だけ・月曜0時に新しくなります）"
				for k, it in { { "ko", "撃破ランキング", "撃破" }, { "win", "勝利ランキング", "勝利" } } do
					local hf = pnRow(k * 100, 30)
					hf.BackgroundTransparency = 1
					local hl = utext(hf, UDim2.fromScale(1, 1), UDim2.fromOffset(6, 0), 19, YEL)
					hl.TextXAlignment = Enum.TextXAlignment.Left
					hl.Text = it[2]
					local list = boardData[it[1]] or {}
					if #list == 0 then
						local ef = pnRow(k * 100 + 1, 34)
						local el = utext(ef, UDim2.fromScale(1, 1), UDim2.new(), 15, CREAM)
						el.Text = "まだ記録がありません"
					end
					for j, e in list do
						if j > 10 then
							break
						end
						local rf = pnRow(k * 100 + j, 36)
						if e.uid == me.UserId then
							rf.BackgroundColor3 = Color3.fromRGB(110, 90, 30)
						end
						local rl = utext(rf, UDim2.fromOffset(50, 36), UDim2.fromOffset(8, 0), 18, if j <= 3 then YEL else CREAM)
						rl.Text = j .. "位"
						-- ロブロックスのアバターの顔
						local av = Instance.new("ImageLabel")
						av.BackgroundColor3 = Color3.fromRGB(60, 64, 110)
						av.Size = UDim2.fromOffset(30, 30)
						av.AnchorPoint = Vector2.new(0, 0.5)
						av.Position = UDim2.new(0, 62, 0.5, 0)
						av.Image = if type(e.uid) == "number" and e.uid > 0 then "rbxthumb://type=AvatarHeadShot&id=" .. e.uid .. "&w=150&h=150" else ""
						av.Parent = rf
						Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
						local avs = Instance.new("UIStroke")
						avs.Thickness = 2
						avs.Color = if j <= 3 then YEL else Color3.fromRGB(120, 124, 170)
						avs.Parent = av
						local nl = utext(rf, UDim2.new(1, -240, 1, 0), UDim2.fromOffset(102, 0), 17)
						nl.TextXAlignment = Enum.TextXAlignment.Left
						nl.TextTruncate = Enum.TextTruncate.AtEnd
						nl.Text = e.name
						local vl = utext(rf, UDim2.fromOffset(120, 36), UDim2.new(1, -10, 0, 0), 17, YEL, Vector2.new(1, 0))
						vl.TextXAlignment = Enum.TextXAlignment.Right
						vl.Text = it[3] .. " " .. e.n
					end
				end
			end
		elseif pnKind == "settings" then
			pnTitle.Text = "設定"
			for i, it in { { "bgm", "BGM の音量" }, { "se", "効果音の音量" } } do
				local f = pnRow(i, 64)
				local l = utext(f, UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(14, 0), 18)
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.Text = it[2]
				local v = math.floor(vols[it[1]] * 10 + 0.5)
				local vl = utext(f, UDim2.fromOffset(60, 44), UDim2.new(1, -90, 0.5, 0), 24, YEL, Vector2.new(0.5, 0.5))
				vl.Text = tostring(v)
				local minus, ml = homeBtnMake(f, "－", UDim2.fromOffset(56, 44), UDim2.new(1, -130, 0.5, 0), Vector2.new(1, 0.5))
				local plus, pl = homeBtnMake(f, "＋", UDim2.fromOffset(56, 44), UDim2.new(1, -4, 0.5, 0), Vector2.new(1, 0.5))
				btnState(minus, ml, "－", v > 0)
				btnState(plus, pl, "＋", v < 10)
				local function set(n: number)
					vols[it[1]] = math.clamp(n, 0, 10) / 10
					bgm.Volume = 0.35 * vols.bgm
					if prof then
						prof.cfg = { b = math.floor(vols.bgm * 10 + 0.5), s = math.floor(vols.se * 10 + 0.5) }
						ev:FireServer({ t = "cfg", b = prof.cfg.b, s = prof.cfg.s })
					end
					sfx("sfx_tap", 0.7)
					drawPanel()
				end
				minus.Activated:Connect(function()
					set(v - 1)
				end)
				plus.Activated:Connect(function()
					set(v + 1)
				end)
			end
			local f = pnRow(3, 64)
			local l = utext(f, UDim2.new(1, -220, 1, 0), UDim2.fromOffset(14, 0), 18)
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Text = "チュートリアル"
			local b, bl = homeBtnMake(f, "", UDim2.fromOffset(200, 44), UDim2.new(1, -10, 0.5, 0), Vector2.new(1, 0.5))
			btnState(b, bl, "次の試合でもう一度", prof.tut == true)
			b.Activated:Connect(function()
				if b.Active then
					ev:FireServer({ t = "tutReset" })
					toast("次の試合でチュートリアルが出ます")
				end
			end)
		elseif pnKind == "news" then
			pnTitle.Text = "お知らせ"
			for i, nw in Config.News do
				local f = pnRow(i, 96)
				local l = utext(f, UDim2.new(1, -24, 1, -12), UDim2.fromOffset(12, 6), 15)
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.TextYAlignment = Enum.TextYAlignment.Top
				l.TextWrapped = true
				l.RichText = true
				l.Font = Enum.Font.GothamBold
				l.Text = "<font color=\"#FFD21E\">" .. nw.date .. "　" .. nw.title .. "</font>\n" .. nw.body
			end
		end
	end
	local function openPanel(kind: string)
		pnKind = kind
		if kind == "board" then
			ev:FireServer({ t = "board" })
		end
		pnGui.Enabled = true
		drawPanel()
	end
	openPanelRef = openPanel
	onBoard = function(m: any)
		boardData = m
		drawPanel()
	end

	-- ホームの右：ミッション・プレゼント・お知らせ
	type SideB = { b: ImageButton, dot: ImageLabel }
	local sideBtns: { [string]: SideB } = {}
	for i, it in { { "mission", "dMission", "ミッション" }, { "gift", "dGift", "プレゼント" }, { "ach", "dRank", "実績" }, { "board", "dFlame", "ランキング" }, { "news", "dNews", "お知らせ" } } do
		local b = Instance.new("ImageButton")
		b.BackgroundTransparency = 1
		b.ScaleType = Enum.ScaleType.Fit
		b.Size = UDim2.fromOffset(54, 54)
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, -22, 0, (i - 1) * 72)
		setImg(b :: any, it[2])
		b.Parent = pHome
		local l = utext(b, UDim2.new(1, 30, 0, 18), UDim2.new(0.5, 0, 1, 0), 13, CREAM, Vector2.new(0.5, 0))
		l.Text = it[3]
		local dot = uimg("dDot", b, UDim2.fromOffset(20, 20), UDim2.new(1, 2, 0, -2), Vector2.new(1, 0))
		dot.Visible = false
		b.Activated:Connect(function()
			openPanel(it[1])
		end)
		sideBtns[it[1]] = { b = b, dot = dot }
	end
	local function drawSide()
		sideBtns.mission.dot.Visible = missionReady()
		sideBtns.gift.dot.Visible = loginReady()
		sideBtns.ach.dot.Visible = achReady()
	end

	onData = function(d: any, inMatch: boolean, td: number?)
		me:SetAttribute("BC_Ready", true) -- スタートのロード画面を閉じる合図
		prof = d
		if d.cfg then
			vols.bgm = math.clamp(d.cfg.b or 10, 0, 10) / 10
			vols.se = math.clamp(d.cfg.s or 10, 0, 10) / 10
			bgm.Volume = 0.35 * vols.bgm
		end
		mine.inMatch = inMatch
		if td then
			srvToday = td
		end
		drawHome()
		BX.draw()
		BX.gDraw()
		drawSide()
		drawPanel()
	end

	onReward = function(m: any)
		local parts = { "勝敗 " .. m.base }
		if m.koCoins > 0 then
			table.insert(parts, "撃破 " .. m.koCoins)
		end
		if m.treasure > 0 then
			table.insert(parts, "お宝 " .. m.treasure)
		end
		rewardTxt.Text = "コイン +" .. m.total .. "（" .. table.concat(parts, "・") .. "）"
		rewardTxt.Visible = true
		task.delay(Config.Match.RESULT, function()
			rewardTxt.Visible = false
		end)
	end

	------------------------------------------------------------------------
end
local _
local onMode
local onStoryResult
local _
local setCell
do
	-- ストーリー（フェーズ7）：会話・結果
	------------------------------------------------------------------------
	local Script = require(Shared:WaitForChild("StoryScript")) :: any
	local storyMode = false
	local storyStage = ""
	local storyHero = "minato" -- 今のストーリーの主人公

	-- 短いお知らせ
	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "BC_Toast"
	toastGui.ResetOnSpawn = false
	toastGui.IgnoreGuiInset = true
	toastGui.DisplayOrder = 30
	toastGui.Parent = pgui
	-- 画面の下のほう（タブの上）に、黒い帯で出す（文字とかぶらないように）
	local toastL = Instance.new("TextLabel")
	toastL.AnchorPoint = Vector2.new(0.5, 1)
	toastL.Position = UDim2.fromScale(0.5, 0.8)
	toastL.Size = UDim2.fromOffset(0, 40)
	toastL.AutomaticSize = Enum.AutomaticSize.X
	toastL.BackgroundColor3 = NAVY
	toastL.BackgroundTransparency = 0.1
	toastL.Font = Enum.Font.GothamBlack
	toastL.TextSize = 18
	toastL.TextColor3 = CREAM
	toastL.Text = ""
	toastL.Parent = toastGui
	Instance.new("UICorner", toastL).CornerRadius = UDim.new(1, 0)
	local tpad = Instance.new("UIPadding")
	tpad.PaddingLeft = UDim.new(0, 22)
	tpad.PaddingRight = UDim.new(0, 22)
	tpad.Parent = toastL
	local tst = Instance.new("UIStroke")
	tst.Color = YEL
	tst.Thickness = 2
	tst.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tst.Parent = toastL
	toastL.Visible = false
	local toastSeq = 0
	toast = function(text: string)
		toastSeq += 1
		local my = toastSeq
		toastL.Text = text
		toastL.Visible = true
		task.delay(3, function()
			if toastSeq == my then
				toastL.Visible = false
			end
		end)
	end

	local dlgGui = Instance.new("ScreenGui")
	dlgGui.Name = "BC_Story"
	dlgGui.ResetOnSpawn = false
	dlgGui.IgnoreGuiInset = true
	dlgGui.DisplayOrder = 20
	dlgGui.Enabled = false
	dlgGui.Parent = pgui
	local dBg = Instance.new("ImageLabel")
	dBg.BackgroundColor3 = NAVY
	dBg.ScaleType = Enum.ScaleType.Crop
	dBg.Size = UDim2.fromScale(1, 1)
	dBg.Parent = dlgGui
	local dShade = Instance.new("Frame")
	dShade.BackgroundColor3 = Color3.new(0, 0, 0)
	dShade.BackgroundTransparency = 0.6
	dShade.Size = UDim2.fromScale(1, 1)
	dShade.Parent = dlgGui
	local dLeft = Instance.new("ImageLabel")
	dLeft.BackgroundTransparency = 1
	dLeft.ScaleType = Enum.ScaleType.Fit
	dLeft.AnchorPoint = Vector2.new(0, 1)
	dLeft.Position = UDim2.new(0.02, 0, 0.74, 0) -- 上半身アップ（右の敵と同じ大きさ）
	dLeft.Size = UDim2.fromScale(0.34, 0.6)
	dLeft.Parent = dlgGui
	local dRight = Instance.new("ImageLabel")
	dRight.BackgroundTransparency = 1
	dRight.ScaleType = Enum.ScaleType.Fit
	dRight.AnchorPoint = Vector2.new(1, 1)
	dRight.Position = UDim2.new(0.98, 0, 0.74, 0)
	dRight.Size = UDim2.fromScale(0.34, 0.6)
	dRight.Parent = dlgGui
	local dUi = Instance.new("Frame")
	dUi.BackgroundTransparency = 1
	dUi.Size = UDim2.fromScale(1, 1)
	dUi.Parent = dlgGui
	local dScale = Instance.new("UIScale")
	dScale.Parent = dUi
	local function fitDlg()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.55, 1.25)
		dScale.Scale = sc
		dUi.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitDlg()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitDlg)
	local dBox = card(dUi, UDim2.new(1, -40, 0, 168), UDim2.new(0, 20, 1, -178))
	local dName = utext(dBox, UDim2.fromOffset(320, 36), UDim2.fromOffset(20, 8), 28, YEL)
	dName.TextXAlignment = Enum.TextXAlignment.Left
	local dText = utext(dBox, UDim2.new(1, -48, 1, -56), UDim2.fromOffset(20, 46), 28)
	dText.Font = Enum.Font.GothamBold
	dText.TextXAlignment = Enum.TextXAlignment.Left
	dText.TextYAlignment = Enum.TextYAlignment.Top
	dText.TextWrapped = true
	dText.TextStrokeTransparency = 0.6
	local dNext = utext(dBox, UDim2.fromOffset(40, 24), UDim2.new(1, -44, 1, -28), 18, YEL)
	dNext.Text = "▼"
	local dSkip = homeBtnMake(dUi, "スキップ", UDim2.fromOffset(120, 44), UDim2.new(1, -16, 0, 12), Vector2.new(1, 0))
	local dTap = Instance.new("TextButton")
	dTap.BackgroundTransparency = 1
	dTap.Text = ""
	dTap.Size = UDim2.fromScale(1, 1)
	dTap.ZIndex = 0
	dTap.Parent = dlgGui

	local dlgSeq = 0
	-- lines を順に見せる。終わったら done
	local function runDialogue(lines: { any }, bg: string, enemy: string, done: () -> ())
		dlgSeq += 1
		local my = dlgSeq
		dBg.Image = IMG[bg] or ""
		dlgGui.Enabled = true
		local i = 0
		local typing = false
		local full = ""
		local conns: { RBXScriptConnection } = {}
		local finished = false
		local function finish()
			if finished then
				return
			end
			finished = true
			for _, c in conns do
				c:Disconnect()
			end
			dlgGui.Enabled = false
			done()
		end
		local function show()
			i += 1
			local ln = lines[i]
			if not ln or dlgSeq ~= my then
				finish()
				return
			end
			local who, face, text = ln[1], ln[2], ln[3]
			local isMe = who == storyHero
			dName.Text = Script.names[who] or who
			if isMe then
				setImg(dLeft, "por_" .. storyHero .. "_" .. face)
			else
				setImg(dRight, "por_" .. who .. "_" .. face)
			end
			dLeft.ImageColor3 = if isMe then Color3.new(1, 1, 1) else Color3.fromRGB(120, 120, 140)
			dRight.ImageColor3 = if isMe then Color3.fromRGB(120, 120, 140) else Color3.new(1, 1, 1)
			full = text
			dText.Text = text
			dText.MaxVisibleGraphemes = 0
			typing = true
			task.spawn(function()
				local n = utf8.len(text) or #text
				for k = 1, n do
					if not typing or dlgSeq ~= my then
						break
					end
					dText.MaxVisibleGraphemes = k
					task.wait(0.03)
				end
				dText.MaxVisibleGraphemes = -1
				typing = false
			end)
		end
		-- 最初の立ち絵
		setImg(dLeft, "por_" .. storyHero .. "_normal")
		setImg(dRight, "por_" .. enemy .. "_normal")
		table.insert(conns, dTap.Activated:Connect(function()
			if typing then
				typing = false
				dText.MaxVisibleGraphemes = -1
			else
				show()
			end
		end))
		table.insert(conns, dSkip.Activated:Connect(finish))
		show()
		local _ = full
	end

	-- 結果パネル
	local resGui = Instance.new("ScreenGui")
	resGui.Name = "BC_Result"
	resGui.ResetOnSpawn = false
	resGui.IgnoreGuiInset = true
	resGui.DisplayOrder = 15
	resGui.Enabled = false
	resGui.Parent = pgui
	local rUi = Instance.new("Frame")
	rUi.BackgroundColor3 = Color3.new(0, 0, 0)
	rUi.BackgroundTransparency = 0.45
	rUi.Size = UDim2.fromScale(1, 1)
	rUi.Parent = resGui
	local rScale = Instance.new("UIScale")
	rScale.Parent = rUi
	local function fitRes()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.55, 1.25)
		rScale.Scale = sc
		rUi.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitRes()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitRes)
	-- 左：主人公の絵（クリアは明るく、失敗は暗く）
	local rBurst = uimg("resBurst", rUi, UDim2.fromOffset(560, 560), UDim2.new(0.27, 0, 0.5, 0), Vector2.new(0.5, 0.5))
	rBurst.Visible = false
	local rArt = Instance.new("ImageLabel")
	rArt.BackgroundTransparency = 1
	rArt.ScaleType = Enum.ScaleType.Fit
	rArt.AnchorPoint = Vector2.new(0.5, 1)
	rArt.Position = UDim2.new(0.27, 0, 1, 0)
	rArt.Size = UDim2.fromScale(0.5, 0.95)
	rArt.Parent = rUi
	local rCard = card(rUi, UDim2.fromOffset(470, 400), UDim2.fromScale(0.68, 0.5))
	rCard.AnchorPoint = Vector2.new(0.5, 0.5)
	-- パネルの絵（9分割でのばす）
	local rPnl = rCard:FindFirstChildOfClass("ImageLabel")
	if rPnl then
		rPnl.SliceScale = 1
	end
	-- タイトルはリボンの上
	local rRib = uimg("resRibbon", rCard, UDim2.fromOffset(380, 126), UDim2.new(0.5, 0, 0, -48), Vector2.new(0.5, 0))
	rRib.ZIndex = 2
	local rTitle = utext(rCard, UDim2.fromOffset(260, 56), UDim2.new(0.5, 0, 0, -30), 40, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
	rTitle.ZIndex = 3
	-- 星（ひとつずつポンと出る）
	type RStar = { full: ImageLabel, sc: UIScale, box: ImageLabel }
	local rStars: { RStar } = {}
	for i = 1, 3 do
		local box = uimg("resStarEmpty", rCard, UDim2.fromOffset(70, 70), UDim2.new(0.5, (i - 2) * 84, 0, 106), Vector2.new(0.5, 0.5))
		local full = uimg("resStar", box, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		local sc = Instance.new("UIScale")
		sc.Parent = full
		rStars[i] = { full = full, sc = sc, box = box }
	end
	-- コイン（数字が増えていく）
	local rCoinRow = Instance.new("Frame")
	rCoinRow.BackgroundColor3 = Color3.fromRGB(20, 18, 50)
	rCoinRow.BackgroundTransparency = 0.2
	rCoinRow.AnchorPoint = Vector2.new(0.5, 0)
	rCoinRow.Position = UDim2.new(0.5, 0, 1, -128)
	rCoinRow.Size = UDim2.fromOffset(300, 54)
	rCoinRow.Parent = rCard
	Instance.new("UICorner", rCoinRow).CornerRadius = UDim.new(1, 0)
	uimg("dCoin", rCoinRow, UDim2.fromOffset(46, 46), UDim2.new(0, 6, 0.5, 0), Vector2.new(0, 0.5))
	local rCoinL = utext(rCoinRow, UDim2.new(1, -64, 1, 0), UDim2.fromOffset(58, 0), 32, YEL)
	local rBody = utext(rCard, UDim2.new(1, -40, 0, 122), UDim2.fromOffset(20, 146), 17)
	rBody.Font = Enum.Font.GothamBold
	rBody.RichText = true
	rBody.TextYAlignment = Enum.TextYAlignment.Top
	rBody.LineHeight = 1.25
	local rNext, rNextL = homeBtnMake(rCard, "次のステージへ", UDim2.fromOffset(140, 46), UDim2.new(0, 14, 1, -60))
	local rRetry = homeBtnMake(rCard, "もう一度", UDim2.fromOffset(140, 46), UDim2.new(0.5, 0, 1, -60), Vector2.new(0.5, 0))
	local rMap, rMapL = homeBtnMake(rCard, "マップに戻る", UDim2.fromOffset(140, 46), UDim2.new(1, -154, 1, -60))
	_ = rNextL

	local function enemyOfStage(id: string): string
		local sc = (Script[storyHero] or Script.minato)[id]
		return if sc then sc.enemy else "thug"
	end

	local function preDialogue(id: string)
		resGui.Enabled = false
		homeGui.Enabled = false
		local sc = (Script[storyHero] or Script.minato)[id]
		if not sc then
			ev:FireServer({ t = "storyGo" })
			return
		end
		runDialogue(sc.pre, sc.bg, sc.enemy, function()
			ev:FireServer({ t = "storyGo" })
		end)
	end

	local function fmtTime(sec: number): string
		return string.format("%d:%02d", sec // 60, sec % 60)
	end

	local resSeq = 0
	RunService.RenderStepped:Connect(function(dt)
		if rBurst.Visible and resGui.Enabled then
			rBurst.Rotation = (rBurst.Rotation + dt * 12) % 360
		end
	end)
	local function myCharId(): string
		local c = Config.Characters[mine.char or 1]
		return if c then c.id else "minato"
	end
	-- 共通の見せ方：絵・タイトル・星・コイン
	local function resIntro(clear: boolean, art: string, stars: number?, coins: number)
		resSeq += 1
		local my = resSeq
		setImg(rRib, if clear then "resRibbon" else "resRibbonGray")
		rTitle.TextColor3 = Color3.new(1, 1, 1)
		rBurst.Visible = clear
		rArt.Image = IMG["act_" .. art] or IMG.act_minato or ""
		rArt.ImageColor3 = if clear then Color3.new(1, 1, 1) else Color3.fromRGB(110, 110, 150)
		rArt.Position = UDim2.new(0.12, 0, 1, 0)
		rArt.ImageTransparency = 1
		TS:Create(rArt, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Position = UDim2.new(0.27, 0, 1, 0), ImageTransparency = 0 }):Play()
		rCard.Position = UDim2.fromScale(0.68, 0.56)
		TS:Create(rCard, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.68, 0.5) }):Play()
		local ns = stars or 0
		for i, rs in rStars do
			rs.box.Visible = stars ~= nil
			rs.full.Visible = false
			local sc = rs.sc
			sc.Scale = 1
			if i <= ns then
				task.delay(0.35 + i * 0.3, function()
					if resSeq ~= my then
						return
					end
					rs.full.Visible = true
					sc.Scale = 1.8
					TS:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
					sfx("sfx_item", 0.6)
				end)
			end
		end
		rBody.Position = UDim2.fromOffset(20, if stars ~= nil then 146 else 90)
		rCoinL.Text = "+0"
		local nv = Instance.new("NumberValue")
		nv.Changed:Connect(function(v)
			if resSeq == my then
				rCoinL.Text = "+" .. math.floor(v)
			end
		end)
		task.delay(0.4 + ns * 0.3, function()
			TS:Create(nv, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Value = coins }):Play()
			if coins > 0 then
				sfx("sfx_coin", 0.6)
			end
			task.delay(1, function()
				nv:Destroy()
			end)
		end)
	end

	local function showResult(m: any)
		rTitle.Text = if m.clear then "クリア！" else "失敗…"
		local lines = {}
		if m.clear then
			table.insert(lines, "<font size=\"14\" color=\"#9AA0C8\">★1 クリア　★2 ノーダメージ　★3 制限時間の半分以内</font>")
			table.insert(lines, "クリアタイム　" .. fmtTime(m.time) .. "　ボーナス　HP +" .. m.hpBonus .. "　時間 +" .. m.timeBonus)
			table.insert(lines, "<font color=\"#FFD21E\">スコア　" .. m.score .. "</font>　（ベスト " .. m.best .. "）")
			if m.first then
				table.insert(lines, "<font color=\"#7CFF8A\">初回クリアボーナス！</font>")
			end
			if m.norec then
				table.insert(lines, "<font color=\"#9AA0C8\" size=\"15\">このキャラを持っていないので、記録と★は付きません（コインはもらえます）</font>")
			end
			for _, nm in (m.unlocked or {}) do
				table.insert(lines, "<font color=\"#7CFF8A\">" .. nm .. "</font>")
			end
			for _, sg in (m.starGain or {}) do
				table.insert(lines, "<font color=\"#FFD21E\">星" .. sg.n .. "個の報酬　+" .. sg.coins .. "コイン</font>")
			end
		else
			local hc = Config.Characters[Stats.charIndex(storyHero) or 1]
			table.insert(lines, hc.name .. "が目を回してしまった……")
			table.insert(lines, "強化してから、もう一度ためそう")
		end
		if m.treasure and m.treasure > 0 then
			table.insert(lines, "お宝コイン　+" .. m.treasure)
		end
		rBody.Text = table.concat(lines, "\n")
		rNext.Visible = m.nxt ~= nil
		rMapL.Text = "マップに戻る"
		resGui.Enabled = true
		resIntro(m.clear, myCharId(), if m.clear then m.stars or 0 else nil, (m.coins or 0) + (m.treasure or 0))
	end

	local lastNxt: string? = nil
	rNext.Activated:Connect(function()
		if lastNxt then
			resGui.Enabled = false
			ev:FireServer({ t = "storyNext" })
		end
	end)
	rRetry.Activated:Connect(function()
		resGui.Enabled = false
		ev:FireServer({ t = "storyRetry" })
	end)
	rMap.Activated:Connect(function()
		resGui.Enabled = false
		ev:FireServer({ t = "home" })
		showTpLoad("start")
		homeGui.Enabled = true
		showTab(if coopRaid then "home" else "story")
	end)

	-- 協力レイド：ボスの体力バー
	local bossGui = Instance.new("ScreenGui")
	bossGui.Name = "BC_Boss"
	bossGui.ResetOnSpawn = false
	bossGui.IgnoreGuiInset = true
	bossGui.DisplayOrder = 4
	bossGui.Enabled = false
	bossGui.Parent = pgui
	local bossBg = Instance.new("Frame")
	bossBg.BackgroundColor3 = NAVY
	bossBg.BackgroundTransparency = 0.15
	bossBg.AnchorPoint = Vector2.new(0.5, 0)
	bossBg.Position = UDim2.new(0.5, 0, 0, 70)
	bossBg.Size = UDim2.fromOffset(340, 26)
	bossBg.Parent = bossGui
	Instance.new("UICorner", bossBg).CornerRadius = UDim.new(0, 8)
	local bossSt = Instance.new("UIStroke")
	bossSt.Color = YEL
	bossSt.Thickness = 2
	bossSt.Parent = bossBg
	local bossFill = Instance.new("Frame")
	bossFill.BackgroundColor3 = Color3.fromRGB(230, 50, 80)
	bossFill.BorderSizePixel = 0
	bossFill.Size = UDim2.fromScale(1, 1)
	bossFill.Parent = bossBg
	Instance.new("UICorner", bossFill).CornerRadius = UDim.new(0, 8)
	local bossTxt = utext(bossBg, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 15)
	bossTxt.ZIndex = 2
	bossBarUpd = function(s: any)
		local hp, mx = math.max(0, s[5] or 0), math.max(1, s[11] or 1)
		local en = type(s[12]) == "string" and Config.Enemies[s[12]]
		bossFill.Size = UDim2.fromScale(math.clamp(hp / mx, 0, 1), 1)
		bossTxt.Text = (if en then en.name else "ボス") .. "　" .. hp .. " / " .. mx
		bossGui.Enabled = phase == "play" or phase == "ready"
	end

	local function showCoop(m: any)
		rTitle.Text = if m.clear then "討伐成功！" else "時間切れ…"
		local lines = {}
		if m.clear then
			table.insert(lines, "みんなでボスをたおした！")
		else
			table.insert(lines, "ボスに与えたダメージ　" .. (m.dmg or 0) .. "%")
		end
		table.insert(lines, "討伐の報酬　+" .. (m.base or 0))
		table.insert(lines, "撃破 " .. (m.ko or 0) .. " 体　+" .. (m.koCoins or 0))
		if m.vip then
			table.insert(lines, "<font color=\"#FFD21E\">VIP ボーナスつき</font>")
		end
		if m.treasure and m.treasure > 0 then
			table.insert(lines, "お宝コイン　+" .. m.treasure)
		end
		rBody.Text = table.concat(lines, "\n")
		rNext.Visible = false
		rMapL.Text = "ホームへ"
		resGui.Enabled = true
		resIntro(m.clear, myCharId(), nil, (m.coins or 0) + (m.treasure or 0))
	end
	onCoopMsg = function(m: any)
		if m.t == "coopBoss" then
			coopBossUid = m.uid
		elseif m.t == "ready" then
			if coopRaid then
				resGui.Enabled = false
			end
		elseif m.t == "coopResult" then
			bossGui.Enabled = false
			playBgm("")
			sfx(if m.clear then "sfx_win" else "sfx_lose", 0.7)
			phase = "result"
			winTeam = if m.clear then 1 else 2
			task.delay(1.6, function()
				showCoop(m)
			end)
		end
	end

	storyModeRef = function()
		return storyMode
	end
	onMode = function(m: any)
		me:SetAttribute("BC_Ready", true)
		storyMode = m.story == true
		storyStage = m.stage
		if type(m.who) == "string" and Script[m.who] then
			storyHero = m.who
		end
		if type(m.coop) == "string" then
			-- 協力レイド：会話はなし。仲間がそろうと始まる
			coopRaid = m.coop
			coopBossUid = if type(m.boss) == "number" then m.boss else 0
			resGui.Enabled = false
			homeGui.Enabled = false
			if phase == "wait" or phase == "" then
				toast("仲間を待っています…")
			end
		elseif storyMode and m.late then
			-- 途中参加：会話はとばしてすぐ戦う
			resGui.Enabled = false
			homeGui.Enabled = false
			toast("途中から参加しました！")
		elseif storyMode then
			preDialogue(m.stage)
		end
	end

	onStoryResult = function(m: any)
		lastNxt = m.nxt
		playBgm("")
		sfx(if m.clear then "sfx_win" else "sfx_lose", 0.7)
		phase = "result"
		winTeam = if m.clear then 1 else 2
		task.delay(1.6, function()
			local sc = (Script[storyHero] or Script.minato)[m.stage]
			if m.clear and sc then
				runDialogue(sc.post, sc.bgAfter, sc.enemy, function()
					showResult(m)
				end)
			else
				showResult(m)
			end
		end)
	end
	_ = enemyOfStage

	setCell = function(x: number, y: number, v: number)
		grid[x][y] = v
		local k = Grid.key(x, y)
		sprKill(cellSpr[k])
		cellSpr[k] = nil
	end

	------------------------------------------------------------------------
end
local teamGui
local lastLobby: any
local teamStamp: (number, number) -> boolean = function()
	return false
end
local drawTeam
do
	-- チーム画面（試合の前）
	------------------------------------------------------------------------
	teamGui = Instance.new("ScreenGui")
	teamGui.Name = "BC_Team"
	teamGui.ResetOnSpawn = false
	teamGui.IgnoreGuiInset = true
	teamGui.DisplayOrder = 12
	teamGui.Enabled = false
	teamGui.Parent = pgui
	local tBg = Instance.new("Frame")
	tBg.BackgroundColor3 = NAVY
	tBg.BackgroundTransparency = 0.2
	tBg.Size = UDim2.fromScale(1, 1)
	tBg.Parent = teamGui
	local tUi = Instance.new("Frame")
	tUi.BackgroundTransparency = 1
	tUi.Size = UDim2.fromScale(1, 1)
	tUi.Parent = tBg
	local tScale = Instance.new("UIScale")
	tScale.Parent = tUi
	local function fitTeam()
		local vp = workspace.CurrentCamera.ViewportSize
		local sc = math.clamp(math.min(vp.X / 820, vp.Y / 500), 0.5, 1.3)
		tScale.Scale = sc
		tUi.Size = UDim2.fromScale(1 / sc, 1 / sc)
	end
	fitTeam()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitTeam)

	local tTitle = utext(tUi, UDim2.fromOffset(400, 36), UDim2.new(0.5, 0, 0, 14), 28, YEL, Vector2.new(0.5, 0))
	tTitle.Text = "チーム編成"
	local tRule = utext(tUi, UDim2.fromOffset(700, 22), UDim2.new(0.5, 0, 0, 380), 17, CREAM, Vector2.new(0.5, 0))
	tRule.RichText = true
	local tTime = utext(tUi, UDim2.fromOffset(760, 24), UDim2.new(0.5, 0, 0, 52), 18, CREAM, Vector2.new(0.5, 0))
	local tHint = utext(tUi, UDim2.fromOffset(600, 20), UDim2.new(0.5, 0, 1, -86), 14, CREAM, Vector2.new(0.5, 0))
	tHint.Text = "CPU の枠をタップで移動　人の枠をタップで入れかえのお願い　自分の枠か「キャラ変更」でキャラを変える"
	tHint.Position = UDim2.new(0.5, 0, 0, 404)
	local vs = utext(tUi, UDim2.fromOffset(80, 60), UDim2.new(0.5, 0, 0, 80 + 147), 40, YEL, Vector2.new(0.5, 0.5))
	vs.Text = "VS"
	if SS.tmVs then
		-- 文字は絵の上にのせる（絵に文字は入れない）
		local vi = uimg("tmVs", tUi, UDim2.fromOffset(150, 118), UDim2.new(0, 0, 0, 0), Vector2.new(0.5, 0.5))
		vi.Position = UDim2.new(0.5, 0, 0, 80 + 147)
		vi.ZIndex = 0
		vs.ZIndex = 2
	end

	type TSlot = { b: ImageButton, st: UIStroke, ring: ImageLabel, face: ImageLabel, name: TextLabel, sub: TextLabel, stat: TextLabel, you: TextLabel, bgi: ImageLabel?, ok: ImageLabel }
	local tSlots: { TSlot } = {}
	local openPick: () -> () = function() end -- キャラ選びの窓（下で作る）
	local RED = Color3.fromRGB(255, 107, 107)
	local BLUE = Color3.fromRGB(90, 200, 255)
	for slot = 1, Config.Match.TEAM_SIZE * 2 do
		local team = if slot <= Config.Match.TEAM_SIZE then 1 else 2
		local row = (slot - 1) % Config.Match.TEAM_SIZE
		local b = Instance.new("ImageButton")
		b.AutoButtonColor = false
		b.BackgroundColor3 = if team == 1 then Color3.fromRGB(70, 30, 50) else Color3.fromRGB(25, 45, 80)
		b.BackgroundTransparency = 0.1
		b.Size = UDim2.fromOffset(286, 94)
		b.AnchorPoint = Vector2.new(if team == 1 then 1 else 0, 0)
		b.Position = UDim2.new(0.5, if team == 1 then -66 else 66, 0, 80 + row * 100)
		b.Parent = tUi
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 14)
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = if team == 1 then RED else BLUE
		st.Parent = b
		local bgi: ImageLabel? = nil
		local frameName = if team == 1 then "tmSlotRed" else "tmSlotBlue"
		if SS[frameName] then
			b.BackgroundTransparency = 1
			st.Enabled = false
			local im = uimg(frameName, b, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
			im.ScaleType = Enum.ScaleType.Stretch
			bgi = im
		end
		local face = uimg("face_minato", b, UDim2.fromOffset(58, 58), UDim2.fromOffset(52, 52), Vector2.new(0.5, 0.5))
		local ring = uimg(if team == 1 then "faceRed" else "faceBlue", b, UDim2.fromOffset(74, 74), UDim2.fromOffset(52, 52), Vector2.new(0.5, 0.5))
		ring.Visible = bgi == nil -- 枠の絵に丸があるときは使わない
		local name = utext(b, UDim2.fromOffset(170, 28), UDim2.fromOffset(100, 14), 20)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		local sub = utext(b, UDim2.fromOffset(170, 20), UDim2.fromOffset(100, 44), 15, YEL)
		sub.TextXAlignment = Enum.TextXAlignment.Left
		local stat = utext(b, UDim2.fromOffset(120, 20), UDim2.new(1, -48, 1, -32), 14, CREAM, Vector2.new(1, 0))
		local ok = uimg("tmNo", b, UDim2.fromOffset(28, 28), UDim2.new(1, -16, 1, -36), Vector2.new(1, 0))
		stat.TextXAlignment = Enum.TextXAlignment.Right
		local you = utext(b, UDim2.fromOffset(60, 18), UDim2.new(1, -26, 0, 14), 13, YEL, Vector2.new(1, 0))
		you.Text = "あなた"
		you.Visible = false
		b.Activated:Connect(function()
			if you.Visible then
				openPick() -- 自分の枠：キャラを変える
				return
			end
			ev:FireServer({ t = "slot", s = slot })
		end)
		tSlots[slot] = { b = b, st = st, ring = ring, face = face, name = name, sub = sub, stat = stat, you = you, bgi = bgi, ok = ok }
	end

	-- キャラを変える：ボタン1つ → 一覧の窓（人数が増えてもスクロールで選べる）
	local pickBtn, pickBtnL = homeBtnMake(tUi, "キャラ変更", UDim2.fromOffset(150, 54), UDim2.new(0.5, -164, 1, -16), Vector2.new(1, 1))
	pickBtnL.Position = UDim2.new(0.5, 22, 0.5, 0)
	pickBtnL.Size = UDim2.new(1, -70, 0.7, 0)
	local pickFace = uimg("face_minato", pickBtn, UDim2.fromOffset(42, 42), UDim2.new(0, 10, 0.5, 0), Vector2.new(0, 0.5))
	Instance.new("UICorner", pickFace).CornerRadius = UDim.new(1, 0)
	local pickWin = Instance.new("TextButton") -- うしろを押すと閉じる
	pickWin.Text = ""
	pickWin.AutoButtonColor = false
	pickWin.BackgroundColor3 = Color3.new(0, 0, 0)
	pickWin.BackgroundTransparency = 0.45
	pickWin.Size = UDim2.fromScale(1, 1)
	pickWin.ZIndex = 20
	pickWin.Visible = false
	pickWin.Parent = tUi
	local pickCard = card(pickWin, UDim2.fromOffset(620, 260), UDim2.fromScale(0.5, 0.5))
	pickCard.AnchorPoint = Vector2.new(0.5, 0.5)
	pickCard.Active = true
	local pickTitle = utext(pickCard, UDim2.new(1, -120, 0, 30), UDim2.fromOffset(24, 14), 20, YEL)
	pickTitle.TextXAlignment = Enum.TextXAlignment.Left
	pickTitle.Text = "使うキャラを選ぶ"
	local pickClose = homeBtnMake(pickCard, "とじる", UDim2.fromOffset(100, 36), UDim2.new(1, -18, 0, 12), Vector2.new(1, 0))
	local pickList = Instance.new("ScrollingFrame")
	pickList.BackgroundTransparency = 1
	pickList.BorderSizePixel = 0
	pickList.Position = UDim2.fromOffset(20, 56)
	pickList.Size = UDim2.new(1, -40, 1, -72)
	pickList.CanvasSize = UDim2.new()
	pickList.AutomaticCanvasSize = Enum.AutomaticSize.X
	pickList.ScrollingDirection = Enum.ScrollingDirection.X
	pickList.ScrollBarThickness = 6
	pickList.ScrollBarImageColor3 = YEL
	pickList.Parent = pickCard
	local pgl = Instance.new("UIListLayout")
	pgl.FillDirection = Enum.FillDirection.Horizontal
	pgl.Padding = UDim.new(0, 10)
	pgl.SortOrder = Enum.SortOrder.LayoutOrder
	pgl.Parent = pickList
	openPick = function()
		pickWin.Visible = true
	end
	pickBtn.Activated:Connect(openPick)
	pickClose.Activated:Connect(function()
		pickWin.Visible = false
	end)
	pickWin.Activated:Connect(function()
		pickWin.Visible = false
	end)
	local pickBtns: { [string]: { b: ImageButton, st: UIStroke } } = {}
	for i, c in Config.Characters do
		local b = Instance.new("ImageButton")
		b.AutoButtonColor = false
		b.BackgroundColor3 = NAVY
		b.Size = UDim2.fromOffset(100, 168)
		b.LayoutOrder = i
		b.Parent = pickList
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = YEL
		st.Parent = b
		local f = uimg("face_" .. c.id, b, UDim2.fromOffset(80, 80), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0))
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		local nl = utext(b, UDim2.new(1, -8, 0, 22), UDim2.new(0.5, 0, 0, 96), 16, CREAM, Vector2.new(0.5, 0))
		nl.Text = c.name
		local tl = utext(b, UDim2.new(1, -10, 0, 40), UDim2.new(0.5, 0, 0, 120), 11, YEL, Vector2.new(0.5, 0))
		tl.TextWrapped = true
		tl.Text = c.trait
		b.Activated:Connect(function()
			if prof and not prof.own[c.id] then
				toast(c.name .. "は" .. (if c.unlock and c.unlock.gacha then "ガチャで手に入ります" else (if c.unlock then c.unlock.text else "ストーリーをクリア") .. "すると仲間になります"))
				return
			end
			sfx("sfx_tap", 0.5)
			ev:FireServer({ t = "pick", c = c.id })
			pickWin.Visible = false
		end)
		pickBtns[c.id] = { b = b, st = st }
	end
	-- 窓の中身は、ほかの画面より手前に出す
	for _, d in pickWin:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex += 20
		end
	end

	-- 友だちを招待（Roblox の招待画面）
	local tInv = homeBtnMake(tUi, "友だちを招待", UDim2.fromOffset(170, 44), UDim2.new(1, -16, 0, 14), Vector2.new(1, 0))
	tInv.Activated:Connect(function()
		task.spawn(function()
			local SS2 = game:GetService("SocialService")
			local okC, can = pcall(function()
				return SS2:CanSendGameInviteAsync(me)
			end)
			if okC and can then
				pcall(function()
					SS2:PromptGameInvite(me)
				end)
			else
				toast("この端末では招待を送れません")
			end
		end)
	end)
	local tReady, tReadyL = homeBtnMake(tUi, "準備OK", UDim2.fromOffset(200, 54), UDim2.new(0.5, 10, 1, -16), Vector2.new(0, 1))
	local tBack = homeBtnMake(tUi, "もどる", UDim2.fromOffset(140, 54), UDim2.new(0.5, -10, 1, -16), Vector2.new(1, 1))
	local myRdy = false
	tReady.Activated:Connect(function()
		ev:FireServer({ t = "rdy" })
	end)
	-- リーダーだけ：強制スタート
	local tForce, tForceL = homeBtnMake(tUi, "強制スタート", UDim2.fromOffset(160, 54), UDim2.new(0.5, 220, 1, -16), Vector2.new(0, 1))
	tForceL.TextSize = 16
	tForce.Visible = false
	tForce.Activated:Connect(function()
		ev:FireServer({ t = "forceStart" })
	end)
	-- スタンプ（チーム画面）
	local tStBtn = Instance.new("ImageButton")
	tStBtn.BackgroundTransparency = 1
	tStBtn.ScaleType = Enum.ScaleType.Fit
	tStBtn.Size = UDim2.fromOffset(50, 50)
	tStBtn.AnchorPoint = Vector2.new(1, 1)
	tStBtn.Position = UDim2.new(0.5, -320, 1, -18)
	setImg(tStBtn :: any, "btnChat")
	tStBtn.Parent = tUi
	local tStList = makeStampPick(tUi, UDim2.new(0.5, -170, 1, -78), Vector2.new(0, 1))
	tStList.Position = UDim2.new(0.5, -370, 1, -76)
	tStBtn.Activated:Connect(function()
		tStList.Visible = not tStList.Visible
	end)
	local tBubbles: { [number]: Instance } = {}
	teamStamp = function(uid: number, i: number): boolean
		if not teamGui.Enabled or not lastLobby then
			return false
		end
		local ts: any = nil
		for slot, d in lastLobby.slots do
			if d.uid == uid then
				ts = tSlots[tonumber(slot) or 0]
			end
		end
		if not ts then
			return false
		end
		if tBubbles[uid] then
			tBubbles[uid]:Destroy()
		end
		local h = 56
		local w = stampImgW(i, h)
		local o: GuiObject
		if w > 0 then
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.Size = UDim2.fromOffset(w, h)
			setImg(im, "stamp" .. i)
			o = im
		else
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromOffset(0, 34)
			l.AutomaticSize = Enum.AutomaticSize.X
			l.BackgroundColor3 = Color3.fromRGB(255, 252, 235)
			l.Font = Enum.Font.GothamBlack
			l.TextSize = 18
			l.TextColor3 = NAVY
			l.Text = "  " .. Config.Stamps[i] .. "  "
			Instance.new("UICorner", l).CornerRadius = UDim.new(1, 0)
			o = l
		end
		o.AnchorPoint = Vector2.new(0.5, 0.5)
		o.Position = UDim2.new(0.62, 0, 0, 4)
		o.ZIndex = 30
		o.Parent = ts.b
		local sc = Instance.new("UIScale")
		sc.Scale = 0.3
		sc.Parent = o
		TS:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		tBubbles[uid] = o
		sfx("sfx_tap", if uid == me.UserId then 0.6 else 0.35)
		task.delay(2.2, function()
			if tBubbles[uid] == o then
				tBubbles[uid] = nil
			end
			o:Destroy()
		end)
		return true
	end

	lastLobby = nil
	drawTeam = function()
		local m = lastLobby
		if not m then
			return
		end
		local rl = Config.Rules[m.rule or 1]
		if rl then
			tRule.Text = "ルール：<font color=\"#FFD21E\">" .. rl.name .. "</font>　" .. rl.desc
		end
		local inIt = false
		for slot, d in m.slots do
			if d.uid == me.UserId then
				inIt = true
				myRdy = d.r
			end
		end
		teamGui.Enabled = inIt and phase == "lobby" and not homeGui.Enabled
		if not teamGui.Enabled then
			return
		end
		local auto = m.auto or 0
		local autoS = string.format("%d:%02d", auto // 60, auto % 60)
		if (m.sec or -1) >= 0 then
			tTime.Text = "開始まで " .. m.sec .. " 秒"
		elseif m.wait and #m.wait > 0 then
			tTime.Text = "ホームにいます：" .. table.concat(m.wait, "、") .. "（来るまで待ちます／" .. autoS .. " で自動スタート）"
		else
			tTime.Text = "全員が「準備OK」でスタート（" .. autoS .. " で自動スタート）"
		end
		tForce.Visible = m.leader == me.UserId and (m.sec or -1) < 0
		for slot, ts in tSlots do
			local d = m.slots[slot] or m.slots[tostring(slot)]
			local team = if slot <= Config.Match.TEAM_SIZE then 1 else 2
			if d then
				local ci = Stats.charIndex(d.c) or 1
				local ch = Config.Characters[ci]
				setImg(ts.face, "face_" .. d.c)
				local human = d.uid ~= 0
				local isMe = d.uid == me.UserId
				ts.name.Text = if human then d.n else "CPU"
				ts.sub.Text = ch.name .. (if human then "  Lv" .. (d.lv or 1) else "")
				ts.you.Visible = isMe
				if human then
					ts.stat.Text = if d.r then "準備OK" else "準備中…"
					ts.stat.TextColor3 = if d.r then Color3.fromRGB(120, 255, 140) else CREAM
					setImg(ts.ok, if d.r then "tmOk" else "tmNo")
					ts.ok.Visible = true
				else
					ts.stat.Text = "タップで入る"
					ts.stat.TextColor3 = CREAM
					ts.ok.Visible = false
				end
				ts.face.ImageTransparency = if human then 0 else 0.35
				ts.st.Color = if isMe then YEL elseif team == 1 then RED else BLUE
				ts.st.Thickness = if isMe then 4 else 3
				ts.st.Enabled = ts.bgi == nil or isMe -- 自分の枠は黄色でかこむ
			end
		end
		tReadyL.Text = if myRdy then "準備OKを解除" else "準備OK"
		local myC = ""
		for _, d in m.slots do
			if d.uid == me.UserId then
				myC = d.c
			end
		end
		if myC ~= "" then
			setImg(pickFace, "face_" .. myC)
		end
		for id, pb in pickBtns do
			local own = prof ~= nil and prof.own[id] == true
			pb.st.Enabled = id == myC
			pb.b.BackgroundTransparency = if own then 0 else 0.5
			local f = pb.b:FindFirstChildOfClass("ImageLabel")
			if f then
				f.ImageTransparency = if own then 0 else 0.6
			end
		end
		setImg(tReady :: any, if myRdy then "dBtnOn" else "dBtn")
	end
	tBack.Activated:Connect(function()
		ev:FireServer({ t = "home" })
		teamGui.Enabled = false
		openHome()
	end)

end
------------------------------------------------------------------------
-- 奥義：カットイン（キャラのアクション絵）と、キャラごとの盤面演出
------------------------------------------------------------------------
local ougiStart: (any) -> ()
local ougiFx: (any) -> ()
do
	-- 画面のゆれ
	local shakeEnd, shakeAmp = 0, 0
	local shakeConn: RBXScriptConnection? = nil
	local shakeBase: CFrame = cam.CFrame
	local function shakeCam(amp: number, dur: number)
		local t = os.clock()
		if not shakeConn then
			shakeBase = cam.CFrame
			shakeConn = RunService.RenderStepped:Connect(function()
				local now = os.clock()
				if now >= shakeEnd then
					cam.CFrame = shakeBase
					if shakeConn then
						shakeConn:Disconnect()
						shakeConn = nil
					end
					shakeAmp = 0
					return
				end
				local k = shakeAmp * (shakeEnd - now) / math.max(dur, 0.01)
				cam.CFrame = shakeBase * CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
			end)
		end
		shakeEnd = math.max(shakeEnd, t + dur)
		shakeAmp = math.max(shakeAmp, amp)
	end

	local function tw(o: Instance, sec: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
		local t = TS:Create(o, TweenInfo.new(sec, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
		t:Play()
		return t
	end

	-- カットイン（約0.8秒）
	local function cutIn(k: string, mineSide: boolean, sk: string?)
		local O = Config.Ougi[k]
		if not O then
			return
		end
		local col: Color3 = O.color
		local g = Instance.new("ScreenGui")
		g.Name = "BC_Ougi"
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.None
		g.DisplayOrder = 40
		g.ResetOnSpawn = false
		g.Parent = pgui
		-- 白いフラッシュ → 暗転
		local fl = Instance.new("Frame")
		fl.BorderSizePixel = 0
		fl.BackgroundColor3 = Color3.new(1, 1, 1)
		fl.Size = UDim2.fromScale(1, 1)
		fl.ZIndex = 1
		fl.Parent = g
		tw(fl, 0.18, { BackgroundTransparency = 1 })
		local dim = Instance.new("Frame")
		dim.BorderSizePixel = 0
		dim.BackgroundColor3 = Color3.fromRGB(10, 10, 30)
		dim.BackgroundTransparency = 1
		dim.Size = UDim2.fromScale(1, 1)
		dim.ZIndex = 0
		dim.Parent = g
		tw(dim, 0.12, { BackgroundTransparency = 0.7 }) -- 盤面が見えるように、暗くしすぎない
		local bandH = if mineSide then 0.4 else 0.3 -- 相手の奥義は少し小さく
		-- 斜めの帯（キャラの色＋黄色の背景グラフィック）
		local band = Instance.new("Frame")
		band.BorderSizePixel = 0
		band.AnchorPoint = Vector2.new(0.5, 0.5)
		band.Position = UDim2.fromScale(0.5, 0.52)
		band.Size = UDim2.fromScale(1.6, 0)
		band.Rotation = if mineSide then -7 else 7
		band.BackgroundColor3 = col
		band.BackgroundTransparency = 0.35
		band.ZIndex = 2
		band.Parent = g
		local bg = Instance.new("ImageLabel")
		bg.BackgroundTransparency = 1
		bg.Image = IMG.home_bg or ""
		bg.ScaleType = Enum.ScaleType.Crop
		bg.ImageTransparency = 0.65
		bg.Size = UDim2.fromScale(1, 1)
		bg.ZIndex = 2
		bg.Parent = band
		for _, yy in { 0, 1 } do
			local edge = Instance.new("Frame")
			edge.BorderSizePixel = 0
			edge.BackgroundColor3 = Color3.new(1, 1, 1)
			edge.AnchorPoint = Vector2.new(0, 0.5)
			edge.Position = UDim2.fromScale(0, yy)
			edge.Size = UDim2.new(1, 0, 0, 6)
			edge.ZIndex = 3
			edge.Parent = band
		end
		tw(band, 0.16, { Size = UDim2.fromScale(1.6, bandH) }, Enum.EasingStyle.Back)
		-- 集中線（帯の中を走る白い線）
		local lines = Instance.new("Frame")
		lines.BackgroundTransparency = 1
		lines.Size = UDim2.fromScale(1, 1)
		lines.ClipsDescendants = true
		lines.ZIndex = 3
		lines.Parent = band
		local alive = true
		task.spawn(function()
			while alive do
				for _ = 1, 3 do
					local ln = Instance.new("Frame")
					ln.BorderSizePixel = 0
					ln.BackgroundColor3 = Color3.new(1, 1, 1)
					ln.BackgroundTransparency = 0.45
					ln.AnchorPoint = Vector2.new(0, 0.5)
					ln.Size = UDim2.new(0.12 + math.random() * 0.25, 0, 0, math.random(3, 9))
					ln.Position = UDim2.fromScale(if mineSide then 1.05 else -0.4, math.random())
					ln.ZIndex = 3
					ln.Parent = lines
					local t = tw(ln, 0.22, { Position = UDim2.fromScale(if mineSide then -0.4 else 1.05, ln.Position.Y.Scale) }, Enum.EasingStyle.Linear)
					t.Completed:Once(function()
						ln:Destroy()
					end)
				end
				task.wait(0.03)
			end
		end)
		-- アクション絵（色の残像つき）
		local function art(z: number): ImageLabel
			local a = Instance.new("ImageLabel")
			a.BackgroundTransparency = 1
			a.Image = (if sk then IMG["act_" .. sk] else nil) or IMG["act_" .. k] or ""
			a.ScaleType = Enum.ScaleType.Fit
			a.AnchorPoint = Vector2.new(0.5, 0.5)
			a.Size = UDim2.fromScale(0.62, 1.05 * bandH / 0.5)
			a.Position = UDim2.fromScale(if mineSide then 1.4 else -0.4, 0.5)
			a.ZIndex = z
			a.Parent = g
			return a
		end
		local ghost = art(4)
		ghost.ImageColor3 = col
		ghost.ImageTransparency = 0.35
		local hero = art(5)
		local x1 = if mineSide then 0.64 else 0.36
		local x2 = if mineSide then 0.6 else 0.4
		tw(hero, 0.16, { Position = UDim2.fromScale(x1, 0.5) })
		tw(ghost, 0.22, { Position = UDim2.fromScale(x1 + (if mineSide then 0.03 else -0.03), 0.5) })
		task.delay(0.16, function()
			local k2 = bandH / 0.5
			tw(hero, 0.5, { Position = UDim2.fromScale(x2, 0.5), Size = UDim2.fromScale(0.66, 1.12 * k2) }, Enum.EasingStyle.Linear)
			tw(ghost, 0.5, { Position = UDim2.fromScale(x2 + (if mineSide then 0.05 else -0.05), 0.5), Size = UDim2.fromScale(0.72, 1.2 * k2), ImageTransparency = 0.7 }, Enum.EasingStyle.Linear)
		end)
		-- 奥義名
		local nm = Instance.new("TextLabel")
		nm.BackgroundTransparency = 1
		nm.Font = Enum.Font.GothamBlack
		nm.Text = O.name
		nm.TextScaled = true
		nm.TextColor3 = Color3.new(1, 1, 1)
		nm.TextXAlignment = if mineSide then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right
		nm.AnchorPoint = Vector2.new(if mineSide then 0 else 1, 0.5)
		nm.Size = UDim2.fromScale(0.5, 0.13)
		nm.Position = UDim2.fromScale(if mineSide then -0.6 else 1.6, 0.56)
		nm.ZIndex = 6
		nm.Parent = g
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(20, 20, 50)
		st.Thickness = 5
		st.Parent = nm
		local gr = Instance.new("UIGradient")
		gr.Color = ColorSequence.new(Color3.new(1, 1, 1), col:Lerp(Color3.new(1, 1, 1), 0.35))
		gr.Rotation = 90
		gr.Parent = nm
		local sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamBlack
		sub.Text = "奥義"
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(255, 210, 30)
		sub.TextXAlignment = nm.TextXAlignment
		sub.AnchorPoint = nm.AnchorPoint
		sub.Size = UDim2.fromScale(0.2, 0.07)
		sub.Position = UDim2.fromScale(if mineSide then -0.6 else 1.6, 0.44)
		sub.ZIndex = 6
		sub.Parent = g
		local st2 = Instance.new("UIStroke")
		st2.Color = Color3.fromRGB(20, 20, 50)
		st2.Thickness = 3
		st2.Parent = sub
		local nx = if mineSide then 0.05 else 0.95
		task.delay(0.08, function()
			tw(sub, 0.14, { Position = UDim2.fromScale(nx, 0.44) }, Enum.EasingStyle.Back)
			tw(nm, 0.16, { Position = UDim2.fromScale(nx, 0.56) }, Enum.EasingStyle.Back)
		end)
		-- 終わり：全部まとめて抜けていく
		task.delay(0.62, function()
			tw(hero, 0.16, { Position = UDim2.fromScale(x2 + (if mineSide then -1 else 1), 0.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw(ghost, 0.16, { ImageTransparency = 1 })
			tw(nm, 0.14, { TextTransparency = 1 })
			tw(st, 0.14, { Transparency = 1 })
			tw(sub, 0.14, { TextTransparency = 1 })
			tw(st2, 0.14, { Transparency = 1 })
			tw(band, 0.16, { Size = UDim2.fromScale(1.6, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw(dim, 0.2, { BackgroundTransparency = 1 })
			task.delay(0.22, function()
				alive = false
				g:Destroy()
			end)
		end)
	end

	local function avPos(uid: number): (number?, number?)
		local a = avs[uid]
		if a then
			return a.x, a.y
		end
		return nil, nil
	end

	-- ためのオーラ（発動まで足元が光る）
	local AURA = { minato = "oMiSpark", chloe = "oChCircle", rin = "oRiMark", serena = "oSeCircle", hanachan = "oHaPaw", surao = "oSuSpark", sanen = "oSaPaw", nqserena = "oNqMoon", kaito = "oKaTrail" }
	ougiStart = function(m: any)
		sfx("sfx_full", 0.8)
		sfx("sfx_special", 0.6)
		local x, y = avPos(m.uid)
		if x and y then
			local nm = AURA[m.k] or "starburst"
			flash(nm, x, y, kForWidth(nm, T * 1.6), Config.OUGI_WAIT, { flat = true }, 1.6)
		end
		if Config.Ougi[m.k] then
			cutIn(m.k, m.team == mine.team, if type(m.sk) == "string" then m.sk else nil)
		end
	end

	local function rotOf(dx: number, dy: number): number
		if dx < 0 then
			return 180
		elseif dy > 0 then
			return 90
		elseif dy < 0 then
			return -90
		end
		return 0
	end

	ougiFx = function(m: any)
		local k = m.k
		if k == "guard" then
			-- ロイヤルガード：1回だけダメージをふせいだ
			local gx, gy = avPos(m.uid)
			if gx and gy then
				flash("oNqBurst", gx, gy, kForWidth("oNqBurst", T * 1.4), 0.5, { top = true }, 1.4)
				flash("oNqCrown", gx, gy - 0.6, kForWidth("oNqCrown", T * 0.6), 0.6, { top = true }, 1.2)
			end
			sfx("sfx_item", 0.7)
			return
		end
		sfx("sfx_special", 0.9)
		if k == "minato" then
			-- 星の軌跡と、通り道の連続爆発
			local c = m.cells
			local dx, dy = 0, 0
			if #c >= 2 then
				dx, dy = c[2][1] - c[1][1], c[2][2] - c[1][2]
			end
			local trail = newSpr("oMiTrail", 1, { flat = true, top = true, sq = T * 1.6 })
			trail.img.Rotation = rotOf(dx, dy)
			sprAt(trail, c[1][1], c[1][2])
			local last = c[#c]
			TS:Create(trail.att, TweenInfo.new(0.15), { WorldPosition = Vector3.new(last[1] * T, 0.05, last[2] * T + trail.h / 2 / SIN) }):Play()
			TS:Create(trail.img, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
			task.delay(0.4, function()
				sprKill(trail)
			end)
			for i, cc in c do
				task.delay(0.04 * i, function()
					flash("oMiBoom", cc[1], cc[2], kForWidth("oMiBoom", T * 1.3), 0.45, { flat = true, top = true }, 1.4)
					flash("oMiSpark", cc[1], cc[2], kForWidth("oMiSpark", T * 0.9), 0.6, { top = true }, 1.3)
					if i % 2 == 0 then
						sfx("sfx_boom", 0.5)
					end
				end)
			end
			task.delay(0.04 * #c + 0.05, function()
				flash("oMiStar", last[1], last[2], kForWidth("oMiStar", T * 1.2), 0.6, { flat = true, top = true }, 2.2)
				shakeCam(0.9, 0.35)
			end)
		elseif k == "chloe" then
			-- 十字の光線（中心から外へのびる）
			local cx, cy = m.x, m.y
			flash("oChCircle", cx, cy, kForWidth("oChCircle", T * 1.5), 0.9, { flat = true }, 2.5)
			flash("oChCross", cx, cy, kForWidth("oChCross", T * 1.6), 0.7, { flat = true, top = true }, 1.6)
			local far: { [string]: number } = {}
			for _, cc in m.cells do
				local ddx, ddy = cc[1] - cx, cc[2] - cy
				local dk = (if ddx > 0 then "r" elseif ddx < 0 then "l" elseif ddy > 0 then "d" elseif ddy < 0 then "u" else "")
				local dist = math.abs(ddx) + math.abs(ddy)
				if dk ~= "" and dist > (far[dk] or 0) then
					far[dk] = dist
				end
			end
			for _, cc in m.cells do
				local ddx, ddy = cc[1] - cx, cc[2] - cy
				local dist = math.abs(ddx) + math.abs(ddy)
				if dist > 0 then
					local dk = (if ddx > 0 then "r" elseif ddx < 0 then "l" elseif ddy > 0 then "d" else "u")
					local isEnd = dist == far[dk]
					task.delay(0.018 * dist, function()
						local nm = if isEnd then "oChEnd" else "oChBeam"
						local o = newSpr(nm, 1, { flat = true, top = true, sq = T * 1.04 })
						o.img.Rotation = rotOf(math.sign(ddx), math.sign(ddy))
						sprAt(o, cc[1], cc[2])
						TS:Create(o.img, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
						task.delay(0.6, function()
							sprKill(o)
						end)
					end)
				end
			end
			sfx("sfx_boom", 0.8)
			shakeCam(1.2, 0.45)
		elseif k == "rin" then
			-- メカボムがふってきて、少しあとに爆発
			local d = m.delay or 1
			for i, cc in m.cells do
				task.delay(0.05 * i, function()
					local mk = newSpr("oRiMark", kForWidth("oRiMark", T * 1.0), { flat = true })
					sprAt(mk, cc[1], cc[2])
					local b = newSpr("oRiBomb1", kForWidth("oRiBomb1", T * 0.95), { fz = T * 0.25 })
					sprAt(b, cc[1], cc[2], T * 4)
					local off = b.bb.StudsOffset
					TS:Create(b.bb, TweenInfo.new(0.25, Enum.EasingStyle.Bounce), { StudsOffset = off - Vector3.new(0, T * 4, 0) }):Play()
					task.delay(math.max(0.1, d - 0.05 * i - 0.35), function()
						sprSet(b, "oRiBomb2")
					end)
					task.delay(math.max(0.15, d - 0.05 * i), function()
						sprKill(b)
						sprKill(mk)
						flash("oRiBoom", cc[1], cc[2], kForWidth("oRiBoom", T * 1.5), 0.5, { flat = true, top = true }, 1.5)
					end)
				end)
			end
			task.delay(d, function()
				shakeCam(1.0, 0.4)
			end)
		elseif k == "hanachan" or k == "sanen" then
			local P = if k == "sanen" then "oSa" else "oHa"
			-- ピンクのヒョウが走りぬける（足あとが残る）・当たった敵にひっかき
			local c = m.cells
			local d = ({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } })[m.f or 1] or { 1, 0 }
			local left = d[1] < 0
			local fr = if left then "L" else ""
			local sx, sy = c[1][1] - d[1] * 2, c[1][2] - d[2] * 2
			local last = c[#c]
			local ex, ey = last[1] + d[1] * 2, last[2] + d[2] * 2
			local cat = newSpr(P .. "Run1" .. fr, kForWidth(P .. "Run1", T * 2.2), { fz = T * 0.2 })
			sprAt(cat, sx, sy)
			local dist = math.abs(ex - sx) + math.abs(ey - sy)
			local dur = math.clamp(dist * 0.045, 0.35, 0.8)
			TS:Create(cat.att, TweenInfo.new(dur, Enum.EasingStyle.Linear), { WorldPosition = Vector3.new(ex * T, 0.05, ey * T + cat.fz) }):Play()
			local run = true
			task.spawn(function()
				local n = 0
				while run do
					n += 1
					sprSet(cat, (if n % 2 == 0 then P .. "Run1" else P .. "Run2") .. fr)
					task.wait(0.07)
				end
			end)
			task.delay(dur, function()
				run = false
				sprKill(cat)
			end)
			for i, cc in c do
				task.delay(dur * (i + 1) / (#c + 4), function()
					local paw = newSpr(P .. "Paw", kForWidth(P .. "Paw", T * 0.55), { flat = true })
					sprAt(paw, cc[1], cc[2])
					paw.img.Rotation = rotOf(d[1], d[2]) + 90 + (if i % 2 == 0 then 12 else -12)
					task.delay(0.5, function()
						TS:Create(paw.img, TweenInfo.new(0.6), { ImageTransparency = 1 }):Play()
					end)
					task.delay(1.15, function()
						sprKill(paw)
					end)
				end)
			end
			for _, h in (m.hits or {}) do
				local hx, hy = h[1], h[2]
				local along = math.abs((hx - sx) * d[1] + (hy - sy) * d[2])
				task.delay(math.clamp(along / math.max(dist, 1), 0, 1) * dur, function()
					flash(P .. "Claw", hx, hy, kForWidth(P .. "Claw", T * 1.4), 0.5, { top = true }, 1.4)
					sfx("sfx_boom", 0.5)
				end)
			end
			task.delay(dur * 0.5, function()
				shakeCam(0.8, 0.3)
			end)
		elseif k == "kaito" then
			-- 自転車で走りぬけ、通り道に配達ボックスを置いていく（爆発は boom で出る）
			local c = m.cells or {}
			local dx, dy = m.dx or 1, m.dy or 0
			local fr = if dx < 0 then "L" else ""
			local sx, sy = m.x - dx, m.y - dy
			local last = c[#c] or { m.x + dx, m.y + dy }
			local ex, ey = last[1] + dx * 2, last[2] + dy * 2
			local bike = newSpr("oKaBike1" .. fr, kForWidth("oKaBike1", T * 1.9), { fz = T * 0.2 })
			sprAt(bike, sx, sy)
			local dist = math.abs(ex - sx) + math.abs(ey - sy)
			local dur = math.clamp(dist * 0.04, 0.3, 0.7)
			TS:Create(bike.att, TweenInfo.new(dur, Enum.EasingStyle.Linear), { WorldPosition = Vector3.new(ex * T, 0.05, ey * T + bike.fz) }):Play()
			local run = true
			task.spawn(function()
				local n = 0
				local t0 = os.clock()
				while run do
					n += 1
					sprSet(bike, (if n % 2 == 0 then "oKaBike1" else "oKaBike2") .. fr)
					local q = math.clamp((os.clock() - t0) / dur, 0, 1)
					local tx, ty = sx + (ex - sx) * q - dx * 0.8, sy + (ey - sy) * q - dy * 0.8
					local tr = newSpr("oKaTrail" .. fr, kForWidth("oKaTrail", T * 1.3), { fz = T * 0.4 })
					if dy ~= 0 then
						tr.img.Rotation = if dy > 0 then 90 else -90
					end
					sprAt(tr, tx, ty)
					TS:Create(tr.img, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
					task.delay(0.32, function()
						sprKill(tr)
					end)
					task.wait(0.07)
				end
			end)
			task.delay(dur, function()
				run = false
				sprKill(bike)
			end)
			local dl = m.delay or 1
			for _, dp in (m.drops or {}) do
				local along = math.abs((dp[1] - sx) * dx + (dp[2] - sy) * dy)
				local tIn = math.clamp(along / math.max(dist, 1), 0, 1) * dur
				task.delay(tIn, function()
					local box = newSpr("oKaBox", kForWidth("oKaBox", T * 0.85), { fz = T * 0.2 })
					sprAt(box, dp[1], dp[2])
					sfx("sfx_put", 0.6)
					task.delay(math.max(0.1, dl - tIn - 0.3), function()
						if box.img.Parent then
							TS:Create(box.img, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 3, true), { ImageColor3 = Color3.fromRGB(255, 120, 120) }):Play()
						end
					end)
					task.delay(math.max(0.15, dl - tIn), function()
						sprKill(box)
					end)
				end)
			end
			task.delay(dl, function()
				shakeCam(1.0, 0.4)
			end)
		elseif k == "nqserena" then
			-- 敵の足元に王冠の影 → 王冠が落ちてきて、はじける
			local d = m.delay or 1
			local w = 1 + 2 * (m.r or 0)
			for i, cc in (m.cells or {}) do
				local mk = newSpr("oNqMark", kForWidth("oNqMark", T * 1.05 * w), { flat = true })
				sprAt(mk, cc[1], cc[2])
				local cr = newSpr("oNqCrown", kForWidth("oNqCrown", T * 0.9 * math.min(w, 2)), { fz = T * 0.25 })
				sprAt(cr, cc[1], cc[2], T * 5)
				local off = cr.bb.StudsOffset
				TS:Create(cr.bb, TweenInfo.new(d, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { StudsOffset = off - Vector3.new(0, T * 5, 0) }):Play()
				task.delay(d, function()
					sprKill(cr)
					sprKill(mk)
					flash("oNqBurst", cc[1], cc[2], kForWidth("oNqBurst", T * 1.5 * math.min(w, 2.4)), 0.55, { top = true }, 1.5)
					if i == 1 then
						sfx("sfx_boom", 0.8)
					end
				end)
			end
			task.delay(d, function()
				shakeCam(1.0, 0.4)
			end)
		elseif k == "surao" then
			-- 燃えるボールをけって、止まったところで 3×3 の爆発
			local d = ({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } })[m.f or 1] or { 1, 0 }
			local sx, sy, ex, ey = m.x, m.y, m.ex or m.x, m.ey or m.y
			local fly = m.fly or 0.3
			flash("oSuFire", sx, sy, kForWidth("oSuFire", T * 1.1), 0.3, { top = true }, 1.2)
			local ball = newSpr("oSuShot", kForWidth("oSuShot", T * 1.9), { flat = true, top = true })
			ball.img.Rotation = rotOf(d[1], d[2])
			sprAt(ball, sx, sy)
			local off = ball.att.WorldPosition - Vector3.new(sx * T, 0, sy * T)
			TS:Create(ball.att, TweenInfo.new(fly, Enum.EasingStyle.Linear), { WorldPosition = Vector3.new(ex * T, 0, ey * T) + off }):Play()
			task.delay(fly, function()
				sprKill(ball)
				flash("oSuBoom", ex, ey, kForWidth("oSuBoom", T * 3.2), 0.55, { top = true }, 1.3)
				for _, cc in (m.cells or {}) do
					flash("blastC_soccer", cc[1], cc[2], kForWidth("blastC_soccer", T * 1.05), 0.35, { flat = true }, 1.1)
				end
				for i = 1, 3 do
					flash("oSuSpark", ex + (math.random() - 0.5) * 2.4, ey + (math.random() - 0.5) * 2.4, kForWidth("oSuSpark", T * 0.8), 0.6, { top = true }, 1.3)
				end
				sfx("sfx_boom", 0.8)
				shakeCam(1.0, 0.35)
			end)
		elseif k == "serena" then
			-- 金の魔法陣 → 光の柱、箱は金に変わってこわれる
			local cx, cy, r = m.x, m.y, m.r or 2
			local size = T * (r * 2 + 1)
			local circ = newSpr("oSeCircle", kForWidth("oSeCircle", size), { flat = true })
			sprAt(circ, cx, cy)
			circ.img.ImageTransparency = 1
			TS:Create(circ.img, TweenInfo.new(0.2), { ImageTransparency = 0 }):Play()
			TS:Create(circ.img, TweenInfo.new(1.4, Enum.EasingStyle.Linear), { Rotation = 120 }):Play()
			task.delay(0.9, function()
				TS:Create(circ.img, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
			end)
			task.delay(1.45, function()
				sprKill(circ)
			end)
			task.delay(0.2, function()
				flash("oSePillar", cx, cy, kForWidth("oSePillar", size * 0.9), 0.8, { flat = true, top = true }, 1.3)
				sfx("sfx_boom", 0.7)
				shakeCam(1.0, 0.4)
			end)
			for _, bx in (m.boxes or {}) do
				local x, y = bx[1], bx[2]
				setCell(x, y, Grid.EMPTY)
				local gb = newSpr("oSeBox", kForWidth("oSeBox", T * 1.0), { fz = T * 0.45 })
				sprAt(gb, x, y)
				task.delay(0.35, function()
					TS:Create(gb.img, TweenInfo.new(0.25), { ImageTransparency = 1 }):Play()
					flash("oSeSpark", x, y, kForWidth("oSeSpark", T * 1.2), 0.7, { top = true }, 1.4)
					task.delay(0.3, function()
						sprKill(gb)
					end)
				end)
			end
			task.delay(0.4, function()
				for _, dd in (m.drops or {}) do
					addItem(dd[1], dd[2], dd[3])
				end
				sfx("sfx_coin", 0.7)
			end)
		end
	end
end

------------------------------------------------------------------------
-- 対戦の結果画面（勝敗・MVP・チームごとの撃破・もらったコイン）
------------------------------------------------------------------------
local vsResult: (any) -> ()
local vsReward: (any) -> ()
do
	local g = Instance.new("ScreenGui")
	g.Name = "BC_VsResult"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 16
	g.Enabled = false
	g.Parent = pgui
	local dim = Instance.new("Frame")
	dim.BorderSizePixel = 0
	dim.BackgroundColor3 = Color3.fromRGB(12, 12, 32)
	dim.BackgroundTransparency = 0.2
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = g
	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(900, 500)
	root.Parent = g
	local sc = Instance.new("UIScale")
	sc.Parent = root
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.X / 940, vp.Y / 520), 0.4, 1.4)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local function lbl(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3, anchor: Vector2?): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextSize = ts
		l.TextColor3 = col
		l.TextStrokeTransparency = 0.3
		l.RichText = true
		l.Size = size
		l.Position = pos
		l.AnchorPoint = anchor or Vector2.new(0, 0)
		l.Text = ""
		l.Parent = parent
		return l
	end

	-- 上：勝敗
	local head = lbl(root, UDim2.fromOffset(600, 70), UDim2.new(0.5, 0, 0, 0), 60, YEL, Vector2.new(0.5, 0))
	local score = lbl(root, UDim2.fromOffset(600, 34), UDim2.new(0.5, 0, 0, 70), 28, CREAM, Vector2.new(0.5, 0))
	-- 左：MVP
	local mvpArt = Instance.new("ImageLabel")
	mvpArt.BackgroundTransparency = 1
	mvpArt.ScaleType = Enum.ScaleType.Fit
	mvpArt.AnchorPoint = Vector2.new(0.5, 1)
	mvpArt.Position = UDim2.new(0, 190, 1, -40)
	mvpArt.Size = UDim2.fromOffset(380, 360)
	mvpArt.Parent = root
	local mvpTag = lbl(root, UDim2.fromOffset(160, 50), UDim2.new(0, 40, 0, 110), 44, YEL)
	mvpTag.Text = "MVP"
	mvpTag.TextXAlignment = Enum.TextXAlignment.Left
	local mvpName = lbl(root, UDim2.fromOffset(360, 30), UDim2.new(0, 190, 1, -38), 22, CREAM, Vector2.new(0.5, 0))
	-- 右：チームの表
	type RRow = { f: Frame, face: ImageLabel, name: TextLabel, ko: TextLabel, star: ImageLabel }
	local rows: { [number]: { RRow } } = { {}, {} }
	for team = 1, 2 do
		local box = Instance.new("Frame")
		box.BackgroundColor3 = if team == 1 then Color3.fromRGB(120, 30, 45) else Color3.fromRGB(25, 70, 130)
		box.BackgroundTransparency = 0.15
		box.Position = UDim2.new(0, 400, 0, 118 + (team - 1) * 178)
		box.Size = UDim2.fromOffset(480, 166)
		box.Parent = root
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
		local st = Instance.new("UIStroke")
		st.Color = if team == 1 then Color3.fromRGB(255, 107, 107) else Color3.fromRGB(53, 214, 232)
		st.Thickness = 3
		st.Parent = box
		for i = 1, Config.Match.TEAM_SIZE do
			local f = Instance.new("Frame")
			f.BackgroundColor3 = YEL
			f.BackgroundTransparency = 1
			f.Position = UDim2.fromOffset(8, 6 + (i - 1) * 52)
			f.Size = UDim2.new(1, -16, 0, 50)
			f.Parent = box
			Instance.new("UICorner", f).CornerRadius = UDim.new(0, 10)
			local face = Instance.new("ImageLabel")
			face.BackgroundColor3 = NAVY
			face.Size = UDim2.fromOffset(42, 42)
			face.Position = UDim2.fromOffset(4, 4)
			face.Parent = f
			Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
			local nm = lbl(f, UDim2.new(1, -190, 1, 0), UDim2.fromOffset(56, 0), 22, CREAM)
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			local ko = lbl(f, UDim2.fromOffset(120, 50), UDim2.new(1, -124, 0, 0), 24, CREAM)
			ko.TextXAlignment = Enum.TextXAlignment.Right
			local star = Instance.new("ImageLabel")
			star.BackgroundTransparency = 1
			setImg(star, "starBadge")
			star.Size = UDim2.fromOffset(30, 30)
			star.Position = UDim2.new(1, -170, 0.5, -15)
			star.Visible = false
			star.Parent = f
			rows[team][i] = { f = f, face = face, name = nm, ko = ko, star = star }
		end
	end
	-- 下：もらったコイン
	local coinL = lbl(root, UDim2.fromOffset(500, 34), UDim2.new(0, 640, 1, -40), 24, YEL, Vector2.new(0.5, 0))

	local seq = 0
	vsResult = function(m: any)
		seq += 1
		local my = seq
		local res = if m.win == 0 then "引き分け" elseif m.win == mine.team then "勝利！" else "敗北…"
		head.Text = res
		head.TextColor3 = if m.win == 0 then CREAM elseif m.win == mine.team then YEL else Color3.fromRGB(170, 180, 220)
		score.Text = '<font color="#FF6B6B">' .. m.ko[1] .. '</font>  撃破  <font color="#35D6E8">' .. m.ko[2] .. "</font>"
		coinL.Text = ""
		local n = { 0, 0 }
		for _, r in rows do
			for _, rr in r do
				rr.f.Visible = false
			end
		end
		for _, e in (m.list or {}) do
			local t = e.team
			if t == 1 or t == 2 then
				n[t] += 1
				local rr = rows[t][n[t]]
				if rr then
					rr.f.Visible = true
					-- 人は Roblox のアバターの顔、CPU はキャラの顔
					if e.uid > 0 and not e.cpu then
						rr.face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. e.uid .. "&w=150&h=150"
						rr.face.ImageRectOffset = Vector2.zero
						rr.face.ImageRectSize = Vector2.zero
					else
						rr.face.Image = ""
						setImg(rr.face, "face_" .. e.c)
					end
					rr.name.Text = e.n
					rr.ko.Text = "撃破 " .. e.ko
					rr.star.Visible = e.uid == m.mvp
					rr.f.BackgroundTransparency = if e.uid == me.UserId then 0.7 else 1
				end
				if e.uid == m.mvp then
					mvpArt.Image = IMG["act_" .. e.c] or ""
					mvpName.Text = e.n .. "　撃破 " .. e.ko
				end
			end
		end
		g.Enabled = true
		-- 出てくる動き
		root.Position = UDim2.fromScale(0.5, 0.56)
		TS:Create(root, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		mvpArt.Position = UDim2.new(0, 60, 1, -40)
		mvpArt.ImageTransparency = 1
		TS:Create(mvpArt, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Position = UDim2.new(0, 190, 1, -40), ImageTransparency = 0 }):Play()
		task.spawn(function()
			local t0 = os.clock()
			while seq == my and g.Enabled do
				-- 時間が来たか、ホームへ戻った・次の試合に入ったら閉じる
				if os.clock() - t0 > math.max(1, Config.Match.RESULT - 1.4) or homeGui.Enabled or phase ~= "result" then
					g.Enabled = false
					break
				end
				task.wait(0.2)
			end
		end)
	end
	vsReward = function(m: any)
		local parts = { "勝敗 " .. m.base }
		if m.koCoins > 0 then
			table.insert(parts, "撃破 " .. m.koCoins)
		end
		if m.treasure > 0 then
			table.insert(parts, "お宝 " .. m.treasure)
		end
		coinL.Text = "コイン +" .. m.total .. "（" .. table.concat(parts, "・") .. (if m.vip then "・VIP 1.5倍" else "") .. "）"
	end
end

------------------------------------------------------------------------
-- はじめてのチュートリアル（最初の試合で、上に短い案内を順番に出す）
------------------------------------------------------------------------
local tutEvent: (string, any?) -> ()
do
	local done = true -- データが来るまでは出さない
	local step = 0
	local stepT = 0
	local sx, sy = 0, 0
	local g = Instance.new("ScreenGui")
	g.Name = "BC_Tutorial"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 14
	g.Enabled = false
	g.Parent = pgui
	local box = Instance.new("TextLabel")
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = UDim2.new(0.5, 0, 0, 96)
	box.Size = UDim2.fromOffset(0, 46)
	box.AutomaticSize = Enum.AutomaticSize.X
	box.BackgroundColor3 = NAVY
	box.BackgroundTransparency = 0.08
	box.Font = Enum.Font.GothamBlack
	box.TextSize = 20
	box.TextColor3 = CREAM
	box.RichText = true
	box.Text = ""
	box.Parent = g
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 14)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 22)
	pad.PaddingRight = UDim.new(0, 22)
	pad.Parent = box
	local st = Instance.new("UIStroke")
	st.Color = YEL
	st.Thickness = 3
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = box
	local sc = Instance.new("UIScale")
	sc.Parent = box
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.X / 900, vp.Y / 520), 0.6, 1.3)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local TEXT = {
		if touch then "左の十字キーで移動しよう" else "WASD か 矢印キーで移動しよう",
		if touch then "右下の<font color=\"#FFD21E\">爆弾ボタン</font>で爆弾を置こう" else "<font color=\"#FFD21E\">Space</font>で爆弾を置こう",
		"爆風は十字にのびる。すぐ離れよう！　箱をこわすとアイテムが出るよ",
		if touch then "ゲージが満タン！　<font color=\"#FFD21E\">星ボタン</font>で奥義を出そう" else "ゲージが満タン！　<font color=\"#FFD21E\">E</font>で奥義を出そう",
		"相手を多く撃破したチームの勝ち！　がんばって！",
	}
	local function show(n: number)
		step = n
		stepT = os.clock()
		if n > #TEXT then
			g.Enabled = false
			if not done then
				done = true
				ev:FireServer({ t = "tutDone" })
			end
			return
		end
		box.Text = if n == 5 and storyModeRef() then "敵を全員たおせばクリア！　がんばって！" else TEXT[n]
		g.Enabled = n ~= 4 -- 4 はゲージが満タンになってから出す
		box.Position = UDim2.new(0.5, 0, 0, 80)
		TS:Create(box, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 96) }):Play()
		sfx("sfx_tap", 0.6)
	end

	tutEvent = function(kind: string, arg: any?)
		if kind == "data" then
			if type(arg) == "table" then
				done = arg.tut == true
			end
			return
		end
		if done or step == 0 then
			return
		end
		if kind == "bomb" and step == 2 then
			show(3)
		elseif kind == "ougi" and step == 4 then
			show(5)
		end
	end

	RunService.Heartbeat:Connect(function()
		local playing = phase == "play" and mine.ready
		if done or not playing then
			if g.Enabled and (done or phase ~= "play") then
				g.Enabled = false
			end
			if phase ~= "play" and step > 0 and step <= 5 and not done then
				step = 0 -- 試合が終わったら、次の試合で最初から
			end
			return
		end
		local t = os.clock()
		if step == 0 then
			sx, sy = mine.x, mine.y
			show(1)
		elseif step == 1 then
			if math.abs(mine.x - sx) + math.abs(mine.y - sy) >= 2 then
				show(2)
			end
		elseif step == 3 then
			if t - stepT > 4.5 then
				show(4)
			end
		elseif step == 4 then
			if not g.Enabled and mine.gauge >= Config.Gauge.MAX then
				g.Enabled = true
				stepT = t
			elseif g.Enabled and t - stepT > 12 then
				show(5)
			elseif not g.Enabled and t - stepT > 60 then
				show(5) -- ゲージがなかなかたまらないときは先へ
			end
		elseif step == 5 then
			if t - stepT > 4 then
				show(6)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 文字スタンプの吹き出し（頭の上に2秒）
------------------------------------------------------------------------
local showStamp: (number, number) -> ()
do
	local bubbles: { [number]: BillboardGui } = {}
	showStamp = function(uid: number, i: number)
		local txt = Config.Stamps[i]
		if not txt or teamStamp(uid, i) then
			return
		end
		local a = avs[uid]
		if not a then
			return
		end
		if bubbles[uid] then
			bubbles[uid]:Destroy()
		end
		local bb = Instance.new("BillboardGui")
		bb.Adornee = a.spr.att
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.MaxDistance = 100000
		bb.Size = UDim2.fromOffset(170, 40)
		bb.StudsOffset = Vector3.new(0, a.spr.h + T * 0.9, 0)
		bb.Parent = sprRoot
		local iw = stampImgW(i, 56)
		if iw > 0 then
			bb.Size = UDim2.fromOffset(iw, 56)
			local im = Instance.new("ImageLabel")
			im.BackgroundTransparency = 1
			im.Size = UDim2.fromScale(1, 1)
			setImg(im, "stamp" .. i)
			im.Parent = bb
			local isc = Instance.new("UIScale")
			isc.Scale = 0.3
			isc.Parent = im
			TS:Create(isc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			bubbles[uid] = bb
			sfx("sfx_tap", if uid == me.UserId then 0.6 else 0.35)
			task.delay(2.2, function()
				if bubbles[uid] == bb then
					bubbles[uid] = nil
				end
				bb:Destroy()
			end)
			return
		end
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromOffset(0, 34)
		l.AutomaticSize = Enum.AutomaticSize.X
		l.BackgroundColor3 = Color3.fromRGB(255, 252, 235)
		l.Font = Enum.Font.GothamBlack
		l.TextSize = 17
		l.TextColor3 = NAVY
		l.Text = txt
		l.Parent = bb
		Instance.new("UICorner", l).CornerRadius = UDim.new(1, 0)
		local pd = Instance.new("UIPadding")
		pd.PaddingLeft = UDim.new(0, 12)
		pd.PaddingRight = UDim.new(0, 12)
		pd.Parent = l
		local st = Instance.new("UIStroke")
		st.Color = NAVY
		st.Thickness = 2
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		st.Parent = l
		local sc = Instance.new("UIScale")
		sc.Scale = 0.3
		sc.Parent = l
		TS:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		bubbles[uid] = bb
		sfx("sfx_tap", if uid == me.UserId then 0.6 else 0.35)
		task.delay(2.2, function()
			if bubbles[uid] == bb then
				bubbles[uid] = nil
			end
			bb:Destroy()
		end)
	end
end

ev.OnClientEvent:Connect(function(m)
	if type(m) ~= "table" then
		return
	end
	if type(m.t) == "string" and m.t:sub(1, 2) == "pz" then
		if BX.pz then
			BX.pz.msg(m)
		end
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
		boardTheme = if type(m.theme) == "number" then m.theme else 1
		buildBoard(m.grid)
		for _, b in m.bombs do
			addBomb(b[1], b[2], b[3], if type(b[4]) == "string" then b[4] else nil, b[5] == true)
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
		addBomb(m.x, m.y, m.fuse, if type(m.sk) == "string" then m.sk else nil, m.big == true, m.fx, m.fy)
		if m.uid == me.UserId then
			tutEvent("bomb")
		end
		sfx("sfx_put", if m.uid == me.UserId then 0.7 else 0.35)
		local a = m.uid and avs[m.uid]
		if a then
			a.putT = os.clock()
		end
	elseif m.t == "bmove" then
		-- ボムが動いた（手ぶくろで投げた・キックで転がした）
		local fk, tk = Grid.key(m.fx, m.fy), Grid.key(m.tx, m.ty)
		local b = bombs[fk]
		if b then
			bombs[fk] = nil
			killBomb(tk)
			bombs[tk] = b
			b.t1 = os.clock() + (m.fuse or 1)
			b.mv = { m.fx, m.fy, m.tx, m.ty, os.clock(), m.dur or 0.3, m.arc == true }
			passOK[fk] = nil
			if Grid.overlaps(mine.x, mine.y, m.tx, m.ty) then
				passOK[tk] = true
			end
			sfx("sfx_put", 0.5)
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
		sfx("sfx_boom", 0.8)
		for _, tr in (m.treasures or {}) do
			treasureFx(tr[1], tr[2], tr[3], tr[4], tr[5] == me.UserId)
			if tr[5] == me.UserId then
				sfx("sfx_coin", 0.7)
			end
		end
	elseif m.t == "item" then
		addItem(m.x, m.y, m.kind)
	elseif m.t == "take" then
		removeItem(Grid.key(m.x, m.y))
		if m.uid == me.UserId then
			sfx("sfx_item", 0.7)
			local hint = ({ glove = "手ぶくろ！　ボムボタンで足元か前のボムを投げる", kick = "キック！　ボムに向かって歩くとける", star = "スター！　大きいボムを5マス先へ投げる（5×5で爆発）" })[m.kind or ""]
			if hint then
				toast(hint)
			end
		end
	elseif m.t == "soulWarn" then
		addWarn(m.x, m.y)
	elseif m.t == "boxes" then
		for _, c in m.add do
			addBox(c[1], c[2])
		end
	elseif m.t == "ougiStart" then
		-- ホーム画面にいるときは、ほかの人の試合の奥義は出さない
		if not homeGui.Enabled then
			ougiStart(m)
			if m.uid == me.UserId then
				tutEvent("ougi")
			end
		end
	elseif m.t == "ougi" then
		if not homeGui.Enabled then
			ougiFx(m)
		end
	elseif m.t == "guard" then
		if not homeGui.Enabled then
			ougiFx({ k = "guard", uid = m.uid })
		end
	elseif m.t == "gachaRes" then
		BX.gRes(m)
	elseif m.t == "burst" then
		if not homeGui.Enabled then
			burstFx(m.x, m.y, m.r)
		end
		sfx("sfx_special", 0.8)
	elseif m.t == "line" then
		blastFx(m.cells, {}, 0.5)
		sfx("sfx_special", 0.8)
	elseif m.t == "rain" then
		sfx("sfx_special", 0.8)
		for _, h in m.hits do
			flash("starburst", h[1], h[2], kForWidth("starburst", T * 1.4), 0.6, { flat = true, top = true }, 1.3)
		end
	elseif m.t == "data" then
		BX.pr = m.pr == true
		BX.today = m.today or 0
		if BX.gTabFree and m.d then
			BX.gTabFree.Visible = Config.Gacha.FREE_DAILY and m.d.gf ~= BX.today and not m.inMatch
		end
		onData(m.d, m.inMatch, m.today)
		tutEvent("data", m.d)
	elseif m.t == "reward" then
		vsReward(m)
		if (m.bpt or 0) > 0 then
			toast("強化ポイント +" .. m.bpt)
		end
	elseif m.t == "mode" then
		onMode(m)
	elseif m.t == "storyResult" then
		onStoryResult(m)
		if (m.bpt or 0) > 0 then
			toast("強化ポイント +" .. m.bpt)
		end
	elseif m.t == "coopBoss" or m.t == "coopResult" then
		onCoopMsg(m)
	elseif m.t == "coopQ" then
		onCoopQ(m)
	elseif m.t == "sQs" then
		onStoryQs(m.list)
	elseif m.t == "rankUp" then
		sfx("sfx_full", 0.7)
		toast("リーダーランクが " .. m.lv .. " に上がった！　+" .. m.coins .. "コイン")
	elseif m.t == "codeRes" then
		if m.ok then
			sfx("sfx_coin", 0.8)
			toast(m.text)
		else
			toast(m.text)
		end
	elseif m.t == "toast" then
		hideTpLoad() -- 移動に失敗したとき
		toast(m.text)
	elseif m.t == "you" then
		mine.char, mine.team = m.char, m.team
		mine.lv, mine.maxHp, mine.sp = m.lv or 1, m.maxHp or R.HP, m.sp or "burst"
		myAv.char, myAv.team, myAv.maxHp = m.char, m.team, mine.maxHp
		drawHearts()
	elseif m.t == "board" then
		onBoard(m)
	elseif m.t == "stamp" then
		showStamp(m.uid, m.i)
	elseif m.t == "swapAsk" then
		local from = m.from
		askBox("入れかえのお願い", (m.n or "") .. " さんが、あなたの枠と入れかえたいそうです。\n入れかえると、チームや位置が交代します。", "入れかえる", "断る", function()
			ev:FireServer({ t = "swapOk", from = from })
		end, function()
			ev:FireServer({ t = "swapNo", from = from })
		end)
	elseif m.t == "lobby" then
		phase = "lobby"
		lastLobby = m
		drawTeam()
	elseif m.t == "ready" then
		teamGui.Enabled = false
		onCoopMsg(m)
		if not storyModeRef() then
			-- 対戦のロード画面を少しだけ見せる
			local lg = LoadUI.make("vs")
			lg.Parent = pgui
			task.delay(2, function()
				LoadUI.fadeOut(lg, 0.4)
			end)
		end
		phase = "ready"
		winTeam = -1
		local rl = Config.Rules[m.rule or 1]
		showBig(if rl and not storyModeRef() then rl.name .. "\nREADY" else "READY", m.sec)
		sfx("sfx_ready", 0.6)
	elseif m.t == "go" then
		phase = "play"
		showBig("GO!", 1, 64)
		sfx("sfx_go", 0.6)
	elseif m.t == "result" then
		phase = "result"
		winTeam = m.win
		local res = if m.win == 0 then "引き分け" elseif m.win == mine.team then "勝利！" else "敗北…"
		playBgm("")
		sfx(if m.win == mine.team then "sfx_win" else "sfx_lose", 0.7)
		showBig("TIME UP\n" .. res, 1.3, 48)
		task.delay(1.3, function()
			if phase == "result" then
				vsResult(m)
			end
		end)
	elseif m.t == "dawn" then
		showBig("夜明け", 1.2, 40)
		sfx("sfx_wall", 0.8)
		for _, c in m.add do
			local x, y = c[1], c[2]
			setCell(x, y, Grid.WALL)
			killBomb(Grid.key(x, y))
			removeItem(Grid.key(x, y))
			local dn = if boardTheme == 2 then "arcade" elseif boardTheme == 3 then "container" elseif boardTheme == 4 then "pillar" elseif boardTheme == 5 then "rack" elseif boardTheme == 6 then "bookcase" elseif boardTheme == 7 then "barrier" else "dawnwall"
			local o = newSpr(dn, kForWidth(dn, WALL_W), { fz = T * 0.45 })
			sprAt(o, x, y)
			popUp(o, 0.3)
			cellSpr[Grid.key(x, y)] = o
		end
	elseif m.t == "buffs" then
		local t = os.clock()
		buffEnd = {}
		myXb = m.xb or 0
		myStk = if type(m.s) == "table" then m.s else {}
		BX.bsp = if type(m.bsp) == "number" then m.bsp else 0
		BX.dash = t + (if type(m.dash) == "number" then m.dash else 0)
		for id, left in m.b do
			buffEnd[id] = t + left
		end
	elseif m.t == "hit" then
		if m.uid == me.UserId then
			sfx("sfx_hit", 0.7)
			mine.hp = m.hp
			drawHearts()
		end
		local a = avs[m.uid]
		if a then
			a.hp = m.hp
		end
	elseif m.t == "down" then
		sfx("sfx_down", if m.uid == me.UserId then 0.8 else 0.45)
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
		if phase ~= "lobby" and teamGui.Enabled then
			teamGui.Enabled = false
		end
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
				a.who = if pl then pl.DisplayName .. (if pl:GetAttribute("BC_VIP") then " VIP" else "") else ""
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
		a.maxHp = s[11] or R.HP
		if a.hidden then
			hideAv(a, false)
			a.x, a.y, a.px, a.py = s[2], s[3], s[2], s[3]
		end
		a.inv = s[6] == 1
		local dn = s[7] == 1
		if dn and not a.down then
			a.downT = t
		end
		a.down = dn
		a.team = s[9] or 1
		a.char = s[10] or 1
		a.ek = if type(s[12]) == "string" then s[12] else nil
		a.skin = if type(s[13]) == "string" then s[13] else nil
		if uid == coopBossUid and coopRaid then
			bossBarUpd(s)
		end
		if uid == me.UserId then
			mine.gauge = s[8] or 0
		end
	end
	drawHearts()
	for uid, a in avs do
		if not seen[uid] then
			if uid == me.UserId then
				if not a.hidden then
					hideAv(a, true)
				end
				mine.ready = false
			else
				killAv(a)
				avs[uid] = nil
			end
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
local kickT = 0 -- 次にけってよい時刻
local sendT = 0
local lx, ly, lf = -1, -1, -1
local wasFull = false
RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	dt = math.min(dt, 0.1)
	-- 自分の移動
	if mine.ready and not mine.down and phase == "play" then
		local d = curDir()
		if d ~= 0 then
			local v = FV[d]
			mine.f = d
			local si = Config.Items.speed
			local mul = (Stats.speed(mine.char, mine.lv) + BX.bsp) * (if (buffEnd.speed or 0) > t then si.mul + si.mulStk * math.max(0, (myStk.speed or 1) - 1) else 1) * (if BX.dash > t then 1.3 else 1)
			local ox, oy = mine.x, mine.y
			mine.x, mine.y = Grid.step(mine.x, mine.y, v.X, v.Y, R.SPEED * mul * dt, blocked)
			-- キック：ボムに向かって歩いて止まったら、ける
			if (buffEnd.kick or 0) > t and t > kickT and math.abs(mine.x - ox) + math.abs(mine.y - oy) < 0.001 then
				local ax, ay = Grid.round(mine.x + v.X * 0.6), Grid.round(mine.y + v.Y * 0.6)
				local ak = Grid.key(ax, ay)
				if bombs[ak] and not passOK[ak] and (ax ~= Grid.round(mine.x) or ay ~= Grid.round(mine.y)) then
					kickT = t + 0.3
					ev:FireServer({ t = "kick", x = ax, y = ay })
				end
			end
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
	if full and not wasFull and phase == "play" then
		sfx("sfx_full", 0.6)
	end
	wasFull = full
	-- BGM：ストーリー／ホーム／試合
	local want = if phase == "result" then "" elseif storyModeRef() then "bgm_story" elseif BX.pz and BX.pz.isOn() then (if SND["bgm_plaza"] then "bgm_plaza" else "bgm_home") elseif homeGui.Enabled or phase == "lobby" or phase == "wait" then "bgm_home" else "bgm_battle"
	if not (phase == "result" and bgmName == "") then
		playBgm(want)
	end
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
		-- 大きめにふわふわ上下（光は下で点滅）
		local up = math.sin(t * 3.2 + k)
		sprAt(it.spr, x, y, T * 0.18 + up * T * 0.14)
		-- ときどきキランと光る（アイテムそのものに星のきらめき）
		if it.kind ~= "soul" then
			if not it.spark then
				it.spark = t + math.random() * 1.2
			elseif t >= it.spark then
				it.spark = t + 1.1 + math.random() * 0.6
				local sx, sy = x + 0.22 + (math.random() - 0.5) * 0.2, y - 0.3 + (math.random() - 0.5) * 0.2
				flash("oSuSpark", sx, sy, kForWidth("oSuSpark", T * 0.42), 0.45, { top = true }, 1.4)
			end
		end
	end
	for k, o in warnSpr do
		sprSet(o, if math.floor(t * 4) % 2 == 0 then "shadow1" else "shadow2")
		sprAt(o, k % 100, k // 100)
	end
	-- 爆弾：火花がぱちぱち、最後の 0.5 秒は赤
	for k, b in bombs do
		local left = b.t1 - t
		local nm = b.pre .. (if left <= R.RED_AT then "Red" else tostring(math.floor((t - b.t0) * 6) % 3 + 1))
		sprSet(b.spr, nm)
		local bx, by = k % 100, k // 100
		local lift = 0
		local mv = b.mv
		if mv then
			-- 動いているとちゅう（投げは山なり）
			local q = math.clamp((t - mv[5]) / math.max(mv[6], 0.01), 0, 1)
			bx, by = mv[1] + (mv[3] - mv[1]) * q, mv[2] + (mv[4] - mv[2]) * q
			if mv[7] then
				lift = math.sin(q * math.pi) * T * 1.6
			end
			if q >= 1 then
				b.mv = nil
			end
		end
		sprAt(b.spr, bx, by, lift)
		sprAt(b.glow, bx, by)
		local red = left <= R.RED_AT
		local wave = 0.5 + 0.5 * math.sin((t - b.t0) * (if red then 22 else 7))
		b.glow.img.ImageTransparency = (if red then 0.35 else 0.55) + wave * 0.3 -- うすく（爆弾が見えるように）
		b.glow.img.ImageColor3 = if red then Color3.fromRGB(255, 70, 50) else Color3.fromRGB(255, 200, 90)
	end
end)

-- 長い文字（自動翻訳の英語など）でもはみ出さないように：
-- 画面の文字はすべて「枠に入らないときだけ小さくする」（いつもの大きさが上限）
-- RichText（色や大きさを文字の中で変えているもの）と、大きさが自動の文字はそのまま
do
	local function fit(o: Instance)
		if not (o:IsA("TextLabel") or o:IsA("TextButton")) then
			return
		end
		local t = o :: TextLabel
		-- キャラの頭の上の名前など（世界に置く札）は対象外
		if t:FindFirstAncestorWhichIsA("BillboardGui") or t:FindFirstAncestorWhichIsA("SurfaceGui") then
			return
		end
		if t.RichText or t.TextScaled or t.AutomaticSize ~= Enum.AutomaticSize.None or t:GetAttribute("noFit") then
			return
		end
		local c = t:FindFirstChildOfClass("UITextSizeConstraint")
		if not c then
			c = Instance.new("UITextSizeConstraint")
			c.Parent = t
		end
		local cc = c :: UITextSizeConstraint
		cc.MaxTextSize = math.max(1, t.TextSize)
		cc.MinTextSize = math.min(8, cc.MaxTextSize)
		t.TextScaled = true
		-- あとで大きさを変えたときは上限も合わせる
		t:GetPropertyChangedSignal("TextSize"):Connect(function()
			cc.MaxTextSize = math.max(1, t.TextSize)
		end)
	end
	for _, o in pgui:GetDescendants() do
		fit(o)
	end
	pgui.DescendantAdded:Connect(function(o)
		task.defer(fit, o) -- 文字の設定が終わってから
	end)
end
