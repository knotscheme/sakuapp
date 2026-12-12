-- マイルーム（館の自分の部屋）。街の上に全面の画面をかぶせて出す（街は下で動いたまま。街の HUD はかくす）
-- 部屋の中の歩き・当たり判定はこの画面だけで計算する（ほかの人には見えない。友だちの部屋・同じ部屋に集まるのはあとの段階）
-- 配置は「模様替え」で動かして「完了」で保存（サーバーが持っている数・部屋の中・重なりを確かめる）。つける・消すは出るときにまとめて保存
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("Shared").Config.Home)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)

local M = {}
local S: any = nil -- 開いているあいだの様子

local SIDE, TOP, BOT = 14, 12, 16 -- 左右の壁の厚み・天井・手前のふち
local SPEED = 115
local AY = 118 / 128 -- アバターの絵の足もとの高さ（街と同じ）

--------------------------------------------------------------------------------
-- データ
local function prof()
	return S.ctx.prof()
end
local function home()
	if S and S.visit then
		return S.visit.h -- 友だちの部屋を見学中
	end
	local p = prof()
	return (p and p.home) or C.default()
end
local function furn(): { [string]: number }
	local p = prof()
	return (p and p.furn) or {}
end
local function size()
	return C.SIZES[home().lv] or C.SIZES[1]
end
local function copyLay()
	local h = home()
	local it, wi = {}, {}
	for _, v in h.it or {} do
		table.insert(it, { v[1], v[2], v[3], v[4] == true, v[5] ~= false })
	end
	for _, v in h.wi or {} do
		table.insert(wi, { v[1], v[2], v[3] })
	end
	return { it = it, wi = wi }
end
local function sameLay(a, b): boolean
	if #a.it ~= #b.it or #a.wi ~= #b.wi then
		return false
	end
	for i, v in a.it do
		local o = b.it[i]
		for j = 1, 5 do
			if v[j] ~= o[j] then
				return false
			end
		end
	end
	for i, v in a.wi do
		local o = b.wi[i]
		for j = 1, 3 do
			if v[j] ~= o[j] then
				return false
			end
		end
	end
	return true
end
-- 置いていない（しまってある）数
local function spare(k: string): number
	local n = furn()[k] or 0
	for _, v in S.lay.it do
		if v[1] == k then
			n -= 1
		end
	end
	for _, v in S.lay.wi do
		if v[1] == k then
			n -= 1
		end
	end
	return n
end

-- 絵の表示の大きさ（絵の半分）
local function dispSize(name: string): (number, number)
	local ok, _, w, h = pcall(Sprite.content, "Home/" .. name)
	if ok and w and w > 0 then
		return math.floor(w / 2 + 0.5), math.floor(h / 2 + 0.5)
	end
	return 40, 40
end
local function itemImg(v): string
	local c = C.ITEMS[v[1]]
	if c and c.act == "toggle" and v[5] == false then
		return v[1] .. "_off"
	end
	return v[1]
end

--------------------------------------------------------------------------------
-- 座標：部屋のフレームの中（左上が 0,0）
local function fy0(): number
	return TOP + C.WALL_H
end
local function floorPt(x: number, y: number): Vector2
	return Vector2.new(SIDE + x, fy0() + y)
end
local function wallPt(x: number, y: number): Vector2
	return Vector2.new(SIDE + x, TOP + C.WALL_H - y)
end
-- 画面の点 → 部屋のフレームの中
local function toRoom(p: Vector2): Vector2
	local r = S.room
	return (p - r.AbsolutePosition) / S.scale
end

local function walkable(x: number, y: number): boolean
	local Z = size()
	if x < 8 or x > Z.w - 8 or y < 4 or y > Z.d - 3 then
		return false
	end
	for _, v in S.lay.it do
		local c = C.ITEMS[v[1]]
		if c and not c.rug and not c.wall then
			if x > v[2] - 6 and x < v[2] + c.fw + 6 and y > v[3] - 2 and y < v[3] + c.fd + 3 then
				return false
			end
		end
	end
	return true
end

--------------------------------------------------------------------------------
-- 描く
-- 壁紙・床のタイル：絵は 256×256（tools/cut_home_tiles.py）、部屋では 128×128 で並べる
local TILE = 128
local function tiles(parent: Frame, name: string, w: number, h: number)
	for ty = 0, h - 1, TILE do
		for tx = 0, w - 1, TILE do
			local t = Sprite.new("Home/" .. name)
			t.ResampleMode = Enum.ResamplerMode.Default
			t.Size = UDim2.fromOffset(TILE, TILE)
			t.Position = UDim2.fromOffset(tx, ty)
			t.ZIndex = 1
			t.Parent = parent
		end
	end
end

local function valid(kind: string, i: number): boolean
	local Z = size()
	if kind == "f" then
		return C.fits(S.lay.it[i], S.lay.it, Z.w, Z.d, i)
	end
	return C.wfits(S.lay.wi[i], S.lay.wi, Z.w, i)
end

-- 家具1つの絵を置きなおす（場所・向き・つける消す・選択・置けないときの赤）
local function placeObj(o)
	local img = o.img
	if o.kind == "f" then
		local v = S.lay.it[o.i]
		local c = C.ITEMS[v[1]]
		local nm = itemImg(v)
		if o.nm ~= nm or o.fl ~= v[4] then
			o.nm, o.fl = nm, v[4]
			Sprite.apply(img, "Home/" .. nm, v[4])
			img.ResampleMode = Enum.ResamplerMode.Default
			local w, h = dispSize(nm)
			img.Size = UDim2.fromOffset(w, h)
			o.w, o.h = w, h
		end
		local p = floorPt(v[2] + c.fw / 2, v[3] + c.fd)
		img.Position = UDim2.fromOffset(p.X, p.Y)
		img.ZIndex = if c.rug then 20 else 100 + math.floor(v[3] + c.fd)
		if o.foot then
			o.foot.Position = UDim2.fromOffset(SIDE + v[2], fy0() + v[3])
			o.foot.Size = UDim2.fromOffset(c.fw, c.fd)
		end
		-- 明かり（スタンドライト・だんろ）：ついていれば後ろにやわらかい光
		if o.glow then
			o.glow.Visible = v[5] ~= false
			o.glow.Position = UDim2.fromOffset(p.X, p.Y - o.h * (if v[1] == "lamp" then 0.78 else 0.35))
			o.glow.ZIndex = img.ZIndex - 1
		end
	else
		local v = S.lay.wi[o.i]
		if o.nm ~= v[1] then
			o.nm = v[1]
			Sprite.apply(img, "Home/" .. v[1])
			img.ResampleMode = Enum.ResamplerMode.Default
			local s = C.WSIZE[v[1]]
			img.Size = UDim2.fromOffset(s[1], s[2])
			o.w, o.h = s[1], s[2]
		end
		local p = wallPt(v[2], v[3])
		img.Position = UDim2.fromOffset(p.X, p.Y)
	end
	local sel = S.edit and S.sel and S.sel.kind == o.kind and S.sel.i == o.i
	local bad = S.edit and not valid(o.kind, o.i)
	img.ImageColor3 = if bad then Color3.fromRGB(255, 110, 110) elseif sel then Color3.fromRGB(255, 240, 170) else Color3.new(1, 1, 1)
	if o.foot then
		o.foot.Visible = S.edit and o.kind == "f"
		o.foot.BackgroundColor3 = if bad then UI.C.red elseif sel then UI.C.on else Color3.fromRGB(120, 200, 255)
	end
end

local function drawItems()
	for _, o in S.objs or {} do
		o.img:Destroy()
		if o.foot then
			o.foot:Destroy()
		end
		if o.glow then
			o.glow:Destroy()
		end
	end
	S.objs = {}
	for i, _ in S.lay.it do
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 1)
		img.Parent = S.ents
		local foot = UI.frame({ BackgroundTransparency = 0.6, ZIndex = 6, Parent = S.footL })
		local o = { kind = "f", i = i, img = img, foot = foot }
		local k = S.lay.it[i][1]
		if k == "lamp" or k == "fire" then
			local g = Sprite.new("Misc/glow")
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.Size = UDim2.fromOffset(if k == "lamp" then 90 else 130, if k == "lamp" then 90 else 110)
			g.ImageColor3 = Color3.fromRGB(255, 200, 110)
			g.ImageTransparency = 0.35
			g.Parent = S.ents
			o.glow = g
		end
		placeObj(o)
		table.insert(S.objs, o)
	end
	for i, _ in S.lay.wi do
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.ZIndex = 5
		img.Parent = S.wallL
		local o = { kind = "w", i = i, img = img }
		placeObj(o)
		table.insert(S.objs, o)
	end
end

local function refreshObjs()
	for _, o in S.objs do
		placeObj(o)
	end
end

local function drawRoom()
	if S.room then
		S.room:Destroy()
	end
	local Z = size()
	local h = home()
	local RW, RH = Z.w + SIDE * 2, TOP + C.WALL_H + Z.d + BOT
	S.RW, S.RH = RW, RH
	local room = UI.frame({ Name = "Room", BackgroundColor3 = Color3.fromRGB(58, 40, 30), Size = UDim2.fromOffset(RW, RH), ZIndex = 2, Parent = S.gui })
	UI.stroke(room, Color3.fromRGB(14, 10, 8), 3, 0)
	local sc = Instance.new("UIScale")
	sc.Parent = room
	S.room, S.uiscale = room, sc
	-- 天井のふち
	UI.frame({ BackgroundColor3 = Color3.fromRGB(92, 64, 44), Size = UDim2.new(1, 0, 0, TOP), ZIndex = 3, Parent = room })
	-- 奥の壁
	local wall = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(SIDE, TOP), Size = UDim2.fromOffset(Z.w, C.WALL_H), ZIndex = 1, Parent = room })
	tiles(wall, "wall_" .. (h.wall or 1), Z.w, C.WALL_H)
	-- 壁の下の幅木と、床へ落ちる影
	UI.frame({ BackgroundColor3 = Color3.fromRGB(96, 62, 38), Position = UDim2.fromOffset(SIDE, TOP + C.WALL_H - 7), Size = UDim2.fromOffset(Z.w, 7), ZIndex = 3, Parent = room })
	-- 床
	local floor = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(SIDE, fy0()), Size = UDim2.fromOffset(Z.w, Z.d), ZIndex = 1, Parent = room })
	tiles(floor, "floor_" .. (h.floor or 1), Z.w, Z.d)
	local sh = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Position = UDim2.fromOffset(SIDE, fy0()), Size = UDim2.fromOffset(Z.w, 14), ZIndex = 2, Parent = room })
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new(0.3, 1)
	g.Parent = sh
	-- 左右の壁（暗い）
	for _, x in { 0, SIDE + Z.w } do
		UI.frame({ BackgroundColor3 = Color3.fromRGB(70, 48, 34), Position = UDim2.fromOffset(x, TOP), Size = UDim2.fromOffset(SIDE, C.WALL_H + Z.d), ZIndex = 3, Parent = room })
	end
	-- 手前のふちと出口のマット（まん中）
	UI.frame({ BackgroundColor3 = Color3.fromRGB(80, 54, 38), Position = UDim2.fromOffset(0, fy0() + Z.d), Size = UDim2.fromOffset(RW, BOT), ZIndex = 3, Parent = room })
	local mat = UI.frame({ BackgroundColor3 = Color3.fromRGB(168, 70, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SIDE + Z.w / 2, fy0() + Z.d - 4), Size = UDim2.fromOffset(C.DOOR + 8, BOT + 2), ZIndex = 4, Parent = room })
	UI.corner(mat, 3)
	UI.text({ Text = "出口", TextSize = 9, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = mat })
	-- マス目（模様替えのときだけ）：床は CELL、壁は CELL*2 ごとに線
	local grid = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Visible = false, Parent = room })
	for x = 0, Z.w, C.CELL do
		local strong = x % (C.CELL * 4) == 0
		UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if strong then 0.72 else 0.88, Position = UDim2.fromOffset(SIDE + x, fy0()), Size = UDim2.fromOffset(1, Z.d), ZIndex = 4, Parent = grid })
	end
	for y = 0, Z.d, C.CELL do
		local strong = y % (C.CELL * 4) == 0
		UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = if strong then 0.72 else 0.88, Position = UDim2.fromOffset(SIDE, fy0() + y), Size = UDim2.fromOffset(Z.w, 1), ZIndex = 4, Parent = grid })
	end
	for x = 0, Z.w, C.CELL * 2 do
		UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, Position = UDim2.fromOffset(SIDE + x, TOP), Size = UDim2.fromOffset(1, C.WALL_H - 7), ZIndex = 4, Parent = grid })
	end
	for y = 0, C.WALL_H - 8, C.CELL * 2 do
		UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.85, Position = UDim2.fromOffset(SIDE, TOP + C.WALL_H - 7 - y), Size = UDim2.fromOffset(Z.w, 1), ZIndex = 4, Parent = grid })
	end
	-- ドアの前（置けない所）
	local dz = UI.frame({ BackgroundColor3 = UI.C.red, BackgroundTransparency = 0.75, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(SIDE + Z.w / 2, fy0() + Z.d), Size = UDim2.fromOffset(C.DOOR, C.DOOR_D), ZIndex = 4, Parent = grid })
	local _ = dz
	S.grid = grid
	-- 壁の家具・床の家具の当たり（模様替え）・家具と人
	S.wallL = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = room })
	S.footL = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = room })
	S.ents = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = room })
	S.objs = {}
	drawItems()
	-- 自分とペット
	local me = S.me
	me.root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = S.ents })
	local shadow = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 10), Parent = me.root })
	UI.corner(shadow, 100)
	me.shadow = shadow
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromOffset(96, 96)
	img.AnchorPoint = Vector2.new(0.5, AY)
	img.ZIndex = 2
	img.Parent = me.root
	me.img = img
	me.pose = nil
	if S.ctx.av then
		Sprite.applyAvatar(img, S.ctx.av, me.flip, "i0")
		me.pose, me.pf = "i0", me.flip
	end
	local pet = S.pet
	if pet then
		pet.root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = S.ents })
		local ps = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.72, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(28, 8), Parent = pet.root })
		UI.corner(ps, 100)
		local pi = Instance.new("ImageLabel")
		pi.BackgroundTransparency = 1
		pi.AnchorPoint = Vector2.new(0.5, 0.97)
		pi.ZIndex = 2
		pi.Parent = pet.root
		Sprite.apply(pi, "Mon/" .. pet.k, not pet.flip, pet.shiny)
		pi.Size = UDim2.fromOffset(pet.w, pet.h)
		pet.img, pet.pf = pi, pet.flip
		pet.zz = UI.text({ Text = "Zz", TextSize = 12, TextColor3 = Color3.fromRGB(200, 220, 255), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(10, -pet.h * 0.8), Size = UDim2.fromOffset(30, 14), Visible = false, ZIndex = 3, Parent = pet.root })
	end
	S.grid.Visible = S.edit
end

--------------------------------------------------------------------------------
-- 見た目の更新（毎フレーム）
local function layout()
	local gui = S.gui
	local vs = gui.AbsoluteSize
	local x, y, sc
	if S.edit then
		-- 模様替え：部屋をまるごと見せる（下に家具の列）
		local topH, botH = 52, 150
		local availH = math.max(120, vs.Y - topH - botH)
		local availW = vs.X - 20
		sc = math.clamp(availH / S.RH, 0.45, 1.8)
		if S.RW * sc > availW and sc > 0.7 then
			sc = math.max(0.7, availW / S.RW)
		end
		local rw = S.RW * sc
		if rw <= availW then
			x = (vs.X - rw) / 2
		else
			local fx = SIDE + S.me.x
			local o = S.sel
			local v = o and (if o.kind == "f" then S.lay.it[o.i] else S.lay.wi[o.i])
			if v then
				fx = SIDE + v[2]
			end
			x = math.clamp(vs.X / 2 - fx * sc, vs.X - 10 - rw, 10)
		end
		y = topH + (availH - S.RH * sc) / 2
		S.camX, S.camY = nil, nil
	else
		-- ふだん：床と壁の下のほうが画面いっぱいになるくらい大きく。カメラは自分を追いかける
		local Z = size()
		local viewH = Z.d + BOT + 96
		sc = math.clamp(vs.Y / viewH, 0.6, 3)
		local rw, rh = S.RW * sc, S.RH * sc
		local fx, fy = SIDE + S.me.x, fy0() + S.me.y - 30
		local tx = if rw <= vs.X then (vs.X - rw) / 2 else math.clamp(vs.X / 2 - fx * sc, vs.X - rw, 0)
		local ty = if rh <= vs.Y then (vs.Y - rh) / 2 else math.clamp(vs.Y / 2 - fy * sc, vs.Y - rh, 0)
		if S.camX == nil or S.camSc ~= sc then
			S.camX, S.camY = tx, ty
		else
			S.camX += (tx - S.camX) * 0.15
			S.camY += (ty - S.camY) * 0.15
		end
		S.camSc = sc
		x, y = S.camX, S.camY
	end
	S.scale = sc
	S.uiscale.Scale = sc
	S.room.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
end

local function setPose(me, pose: string)
	if (me.pose ~= pose or me.pf ~= me.flip) and S.ctx.av then
		me.pose, me.pf = pose, me.flip
		Sprite.applyAvatar(me.img, S.ctx.av, me.flip, pose)
	end
end

-- 家具の前（使うときに立つ所）
local function frontOf(v): Vector2
	local c = C.ITEMS[v[1]]
	return Vector2.new(v[2] + c.fw / 2, v[3] + c.fd + 7)
end

local function bubble(p: Vector2, txt: string)
	local b = UI.text({ Text = txt, TextSize = 13, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.1, BackgroundColor3 = UI.C.panel, ZIndex = 5000, Parent = S.ents })
	UI.corner(b, 6)
	UI.pad(b, 8, 0)
	task.delay(2.2, function()
		b:Destroy()
	end)
end

local function standUp()
	local me = S.me
	if me.seat then
		local v = S.lay.it[me.seat.i]
		if v then
			local f = frontOf(v)
			me.x, me.y = f.X, f.Y
		end
		me.seat = nil
		me.img.Rotation = 0
	end
end

-- 家具を使う（前まで歩いてから）
local function useItem(i: number)
	local v = S.lay.it[i]
	local c = v and C.ITEMS[v[1]]
	if not c then
		return
	end
	local me = S.me
	if c.act == "sit" or c.act == "lie" then
		me.seat = { i = i, act = c.act }
		me.tx, me.ty = nil, nil
		Audio.sfx("click")
	elseif c.act == "toggle" then
		v[5] = not (v[5] ~= false)
		refreshObjs()
		Audio.sfx("click")
	elseif S.visit and (c.act == "closet" or c.act == "chest") then
		S.ctx.toast("見学中は使えません")
	elseif c.act == "closet" then
		S.ctx.closet()
	elseif c.act == "pet" then
		if S.pet then
			if S.pet.bed == i then
				S.pet.bed = nil
			else
				S.pet.bed = i
				S.pet.sleep = false
			end
		else
			S.ctx.toast("ペットがいません")
		end
	elseif c.act == "chest" then
		M.editMode(true)
	end
end

local function step(dt: number)
	if not S then
		return
	end
	if S.ctx.scene() ~= "town" then
		M.close(true)
		return
	end
	layout()
	local me = S.me
	-- キーボード（WASD・矢印）
	local kv = Vector2.zero
	if not S.edit and not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then
			kv += Vector2.new(0, -1)
		end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then
			kv += Vector2.new(0, 1)
		end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then
			kv += Vector2.new(-1, 0)
		end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then
			kv += Vector2.new(1, 0)
		end
	end
	local spd = 1
	if kv.Magnitude == 0 and S.joyV and S.joyV.Magnitude > 0.2 and not S.edit then
		kv = S.joyV
		spd = math.min(1, kv.Magnitude)
	end
	-- 押したまま：指の方へ歩き続ける（街と同じ）
	if S.hold and not S.edit and kv.Magnitude == 0 then
		S.holdT = (S.holdT or 0) + dt
		if S.holdT > 0.12 then
			S.holdT = 0
			local rp = toRoom(S.holdP)
			local Z = size()
			me.tx, me.ty = math.clamp(rp.X - SIDE, 8, Z.w - 8), math.clamp(rp.Y - fy0(), 4, Z.d - 3)
			me.use, me.exit = nil, nil
		end
	end
	if kv.Magnitude > 0 then
		standUp()
		me.tx, me.ty, me.use, me.exit = nil, nil, nil, nil
		local q = Vector2.new(me.x, me.y) + kv.Unit * SPEED * spd * dt
		me.flip = kv.X > 0 or (kv.X == 0 and me.flip)
		if walkable(q.X, q.Y) then
			me.x, me.y = q.X, q.Y
		elseif walkable(q.X, me.y) then
			me.x = q.X
		elseif walkable(me.x, q.Y) then
			me.y = q.Y
		end
		me.moving = true
	elseif me.tx and not me.seat then
		local p = Vector2.new(me.x, me.y)
		local t = Vector2.new(me.tx, me.ty)
		local v = t - p
		local m = v.Magnitude
		local st = SPEED * dt
		if m <= 2 then
			me.tx, me.ty = nil, nil
			me.moving = false
		else
			local q = if m <= st then t else p + v.Unit * st
			if math.abs(v.X) > 1 then
				me.flip = v.X > 0
			end
			if walkable(q.X, q.Y) then
				me.x, me.y = q.X, q.Y
			elseif math.abs(v.X) > 0.5 and walkable(me.x + math.sign(v.X) * st, me.y) then
				me.x += math.sign(v.X) * st
			elseif math.abs(v.Y) > 0.5 and walkable(me.x, me.y + math.sign(v.Y) * st) then
				me.y += math.sign(v.Y) * st
			else
				me.tx, me.ty = nil, nil -- 進めない：ここで止まる
			end
			me.moving = me.tx ~= nil
		end
		if not me.tx then
			-- 着いた（止まった）：使う家具・出口
			if me.use then
				local i = me.use
				me.use = nil
				local v2 = S.lay.it[i]
				if v2 and (frontOf(v2) - Vector2.new(me.x, me.y)).Magnitude < 60 then
					useItem(i)
				end
			end
			if me.exit then
				me.exit = nil
				if (Vector2.new(me.x, me.y) - Vector2.new(size().w / 2, size().d - 6)).Magnitude < 30 then
					M.close()
					return
				end
			end
		end
	else
		me.moving = false
	end
	-- 自分を描く
	local lift, rot, z = 0, 0, 100 + math.floor(me.y)
	local px, py = me.x, me.y
	if me.seat then
		local v = S.lay.it[me.seat.i]
		local c = v and C.ITEMS[v[1]]
		if not c then
			me.seat = nil
		else
			z = 100 + math.floor(v[3] + c.fd) + 1
			if me.seat.act == "sit" then
				px, py = v[2] + c.fw / 2, v[3] + c.fd - 3
				lift = c.sy or 16
			else
				-- ベッド：まくらの方（反転していなければ左）に頭
				-- 絵の中心（足もとから 40 上）でまわるので、ふとんのまん中に体がくるように
				px, py = v[2] + c.fw / 2 + (if v[4] then 4 else -4), v[3] + c.fd - 2
				lift = -5
				rot = if v[4] then 90 else -90
			end
		end
	end
	local fp = floorPt(px, py)
	me.root.Position = UDim2.fromOffset(fp.X, fp.Y)
	me.root.ZIndex = z
	me.img.Position = UDim2.fromOffset(0, -lift)
	me.img.Rotation = rot
	me.shadow.Visible = me.seat == nil
	if me.moving then
		me.t = (me.t or 0) + dt
		setPose(me, Sprite.WALK[1 + math.floor(me.t / 0.05) % 8])
	else
		me.t = 0
		setPose(me, "i0")
	end
	-- ペット：ついてくる／ペットベッドで寝る
	local pet = S.pet
	if pet and pet.img then
		local tgt
		if pet.bed and S.lay.it[pet.bed] and S.lay.it[pet.bed][1] == "petbed" then
			local v = S.lay.it[pet.bed]
			local c = C.ITEMS.petbed
			tgt = Vector2.new(v[2] + c.fw / 2, v[3] + c.fd - 8)
		else
			pet.bed = nil
			tgt = Vector2.new(me.x + (if me.flip then -34 else 34), me.y + 2)
		end
		local p = Vector2.new(pet.x, pet.y)
		local v = tgt - p
		local m = v.Magnitude
		local far = if pet.bed then 1.5 else 26
		if m > far then
			local st = math.min(m, (if m > 120 then 200 else 100) * dt)
			p += v.Unit * st
			if math.abs(v.X) > 1 then
				pet.flip = v.X > 0
			end
			pet.sleep = false
		elseif pet.bed then
			pet.sleep = true
		end
		pet.x, pet.y = p.X, p.Y
		if pet.pf ~= pet.flip then
			pet.pf = pet.flip
			Sprite.apply(pet.img, "Mon/" .. pet.k, not pet.flip, pet.shiny)
		end
		local pp = floorPt(pet.x, pet.y)
		pet.root.Position = UDim2.fromOffset(pp.X, pp.Y)
		pet.root.ZIndex = if pet.sleep then 100 + math.floor(pet.y + 9) else 100 + math.floor(pet.y)
		pet.zz.Visible = pet.sleep == true
		-- 寝ているときは、ゆっくり息をする（少しつぶれる）
		local k = if pet.sleep then 1 + math.sin(os.clock() * 2.4) * 0.03 else 1
		pet.img.Size = UDim2.fromOffset(pet.w, pet.h * k)
	end
end

--------------------------------------------------------------------------------
-- タップ
local function hitItem(rp: Vector2, onlyAct: boolean): (string?, number?)
	-- 壁の家具（上にある）
	for i = #S.lay.wi, 1, -1 do
		local v = S.lay.wi[i]
		local s = C.WSIZE[v[1]]
		local p = wallPt(v[2], v[3])
		if s and math.abs(rp.X - p.X) * 2 < s[1] and math.abs(rp.Y - p.Y) * 2 < s[2] then
			local c = C.ITEMS[v[1]]
			if not onlyAct or (c and c.act) then
				return "w", i
			end
		end
	end
	-- 床の家具：手前（下）にあるものから。ラグは最後
	local best, bz = nil, -math.huge
	for i, v in S.lay.it do
		local c = C.ITEMS[v[1]]
		local o = nil
		for _, ob in S.objs do
			if ob.kind == "f" and ob.i == i then
				o = ob
			end
		end
		if c and o and (not onlyAct or c.act) then
			local b = floorPt(v[2] + c.fw / 2, v[3] + c.fd)
			if math.abs(rp.X - b.X) * 2 < o.w and rp.Y < b.Y + 2 and rp.Y > b.Y - o.h then
				local z = if c.rug then -1 else v[3] + c.fd
				if z > bz then
					best, bz = i, z
				end
			end
		end
	end
	if best then
		return "f", best
	end
	return nil, nil
end

local function tapPlay(rp: Vector2)
	local me = S.me
	local kind, i = hitItem(rp, true)
	if kind == "w" and i then
		local v = S.lay.wi[i]
		if v[1] == "clock" then
			bubble(wallPt(v[2], v[3] + 24), "いまは " .. os.date("%H:%M"))
			Audio.sfx("click")
		end
		return
	end
	if kind == "f" and i then
		local v = S.lay.it[i]
		if me.seat and me.seat.i == i then
			standUp()
			return
		end
		standUp()
		local f = frontOf(v)
		-- 家具の前がふさがっていても、近くまで歩いて使う
		me.tx, me.ty = math.clamp(f.X, 8, size().w - 8), math.clamp(f.Y, 4, size().d - 3)
		me.use = i
		me.exit = nil
		return
	end
	standUp()
	local Z = size()
	local x, y = rp.X - SIDE, rp.Y - fy0()
	-- 出口のマット
	if y > Z.d - 8 and math.abs(x - Z.w / 2) < C.DOOR / 2 + 8 then
		me.tx, me.ty = Z.w / 2, Z.d - 6
		me.exit = true
		me.use = nil
		return
	end
	me.tx, me.ty = math.clamp(x, 8, Z.w - 8), math.clamp(y, 4, Z.d - 3)
	me.use, me.exit = nil, nil
	-- 歩いていく所に印（すぐ消える）
	local p = floorPt(me.tx, me.ty)
	local mk = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(4, 4), ZIndex = 6, Parent = S.footL })
	UI.corner(mk, 999)
	local st = UI.stroke(mk, UI.C.green, 2, 0)
	game:GetService("TweenService"):Create(mk, TweenInfo.new(0.45), { Size = UDim2.fromOffset(24, 14) }):Play()
	game:GetService("TweenService"):Create(st, TweenInfo.new(0.45), { Transparency = 1 }):Play()
	task.delay(0.5, function()
		mk:Destroy()
	end)
	return true
end

-- 模様替え：家具をつかむ・動かす
local function snapTo(v: number, g: number): number
	return math.floor(v / g + 0.5) * g
end

local function moveSel(rp: Vector2)
	local d = S.drag
	if not d then
		return
	end
	local Z = size()
	if d.kind == "f" then
		local v = S.lay.it[d.i]
		local c = C.ITEMS[v[1]]
		local x = math.clamp(snapTo(rp.X - SIDE - d.off.X, C.CELL), 0, Z.w - c.fw)
		local y = math.clamp(snapTo(rp.Y - fy0() - d.off.Y, C.CELL), 0, Z.d - c.fd)
		if x ~= v[2] or y ~= v[3] then
			v[2], v[3] = x, y
			refreshObjs()
		end
	else
		local v = S.lay.wi[d.i]
		local x, y = C.wsnap(v[1], rp.X - SIDE - d.off.X, TOP + C.WALL_H - rp.Y - d.off.Y, Z.w)
		if x ~= v[2] or y ~= v[3] then
			v[2], v[3] = x, y
			refreshObjs()
		end
	end
end

local function pressEdit(rp: Vector2, input: InputObject)
	local kind, i = hitItem(rp, false)
	if not kind or not i then
		S.sel = nil
		S.drag = nil
		refreshObjs()
		M.drawBar()
		return
	end
	S.sel = { kind = kind, i = i }
	if kind == "f" then
		local v = S.lay.it[i]
		S.drag = { kind = kind, i = i, off = Vector2.new(rp.X - SIDE - v[2], rp.Y - fy0() - v[3]), input = input }
	else
		local v = S.lay.wi[i]
		S.drag = { kind = kind, i = i, off = Vector2.new(rp.X - SIDE - v[2], TOP + C.WALL_H - rp.Y - v[3]), input = input }
	end
	refreshObjs()
	M.drawBar()
end

--------------------------------------------------------------------------------
-- 下のボタン・しまってある家具の列
local function clearBar()
	if S.bar then
		S.bar:Destroy()
	end
	S.bar = UI.frame({ Name = "Bar", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = S.gui })
	return S.bar
end

-- 空いている場所をさがして置く（まん中から近い順）
local function findSpot(k: string): (number?, number?)
	local Z = size()
	local c = C.ITEMS[k]
	if c.wall then
		local s = C.WSIZE[k]
		local best, bd = nil, math.huge
		for y = s[2] / 2, C.WALL_H - s[2] / 2, C.WCELL * 2 do
			for x = s[1] / 2, Z.w - s[1] / 2, C.WCELL * 2 do
				local x2, y2 = C.wsnap(k, x, y, Z.w)
				local e = { k, x2, y2 }
				if C.wfits(e, S.lay.wi, Z.w) then
					local dd = math.abs(x2 - Z.w / 2) + math.abs(y2 - C.WALL_H * 0.6) * 2
					if dd < bd then
						best, bd = e, dd
					end
				end
			end
		end
		if best then
			return best[2], best[3]
		end
		return nil, nil
	end
	local best, bd = nil, math.huge
	for y = 0, Z.d - c.fd, C.CELL do
		for x = 0, Z.w - c.fw, C.CELL do
			local e = { k, x, y, false, true }
			if C.fits(e, S.lay.it, Z.w, Z.d) then
				local dd = math.abs(x + c.fw / 2 - Z.w / 2) + math.abs(y + c.fd / 2 - Z.d / 2)
				if dd < bd then
					best, bd = e, dd
				end
			end
		end
	end
	if best then
		return best[2], best[3]
	end
	return nil, nil
end

local function putOut(k: string)
	if spare(k) <= 0 then
		return
	end
	if #S.lay.it + #S.lay.wi >= C.MAX_ITEMS then
		S.ctx.toast("部屋に置けるのは " .. C.MAX_ITEMS .. " 個までです")
		return
	end
	local x, y = findSpot(k)
	if not x then
		S.ctx.toast("置ける場所がありません")
		return
	end
	if C.ITEMS[k].wall then
		table.insert(S.lay.wi, { k, x, y })
		S.sel = { kind = "w", i = #S.lay.wi }
	else
		table.insert(S.lay.it, { k, x, y, false, true })
		S.sel = { kind = "f", i = #S.lay.it }
	end
	drawItems()
	M.drawBar()
	Audio.sfx("click")
end

local function invalidCount(): number
	local n = 0
	for i in S.lay.it do
		if not valid("f", i) then
			n += 1
		end
	end
	for i in S.lay.wi do
		if not valid("w", i) then
			n += 1
		end
	end
	return n
end

local function save(): boolean
	if S.visit or sameLay(S.lay, copyLay()) then
		return true
	end
	local res = S.ctx.act("home", "save", { S.lay })
	return res ~= nil and res.ok == true
end

function M.drawBar()
	if not S then
		return
	end
	local bar = clearBar()
	-- 上：タイトルと出るボタン
	local tb = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = if S.edit then 0.35 else 1, Size = UDim2.new(1, 0, 0, 44), ZIndex = 10, Parent = bar })
	-- 左上の Roblox のボタンにかからない所から
	local insX = 14
	pcall(function()
		local r = game:GetService("GuiService").TopbarInset
		if r and r.Min.X > 0 then
			insX = r.Min.X + 8
		end
	end)
	local likes = if S.visit then S.visit.likes else (home().likes or 0)
	UI.text({ Text = if S.edit then "模様替え" else (if S.visit then S.visit.n else (S.ctx.name or "")) .. " のへや　いいね " .. tostring(likes), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(insX, 0), Size = UDim2.new(0.6, -insX, 1, 0), ZIndex = 11, Parent = tb })
	if S.edit then
		UI.btn(tb, { text = "完了", kind = "green", ts = 14, size = UDim2.fromOffset(78, 32), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5) }, function()
			local bad = invalidCount()
			if bad > 0 then
				S.ctx.toast("赤い家具が置けない場所にあります")
				return
			end
			if save() then
				-- サーバーで並べなおした順にそろえる（奥から）
				S.lay = copyLay()
				S.base = copyLay()
				drawItems()
				M.editMode(false)
			end
		end).ZIndex = 11
		UI.btn(tb, { text = "やめる", kind = "gray", ts = 13, size = UDim2.fromOffset(70, 32), pos = UDim2.new(1, -92, 0.5, 0), anchor = Vector2.new(1, 0.5) }, function()
			S.lay = copyLay()
			S.base = copyLay()
			S.sel = nil
			drawItems()
			M.editMode(false)
		end)
	else
		UI.btn(tb, { text = "出る", kind = "red", ts = 14, size = UDim2.fromOffset(70, 32), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5) }, function()
			M.close()
		end)
	end
	if S.visit then
		-- 見学中：いいねだけ（同じ人には1日1回）
		local v = S.visit
		local lb = UI.btn(bar, { text = if v.liked then "いいねしました" else "いいね", kind = if v.liked then "gray" else "gold", dis = v.liked, ts = 15, size = UDim2.fromOffset(150, 42), pos = UDim2.new(1, -12, 1, -12), anchor = Vector2.new(1, 1) }, function()
			if v.liked then
				return
			end
			local res = S.ctx.act("home", "like")
			if res and res.ok then
				v.liked = true
				v.likes = res.likes or (v.likes + 1)
				Audio.sfx("coin")
				S.ctx.toast(v.n .. " さんの部屋にいいねしました")
				M.drawBar()
			elseif res and res.err == "今日はもういいねしました" then
				v.liked = true
				M.drawBar()
			end
		end)
		lb.ZIndex = 11
		return
	end
	if not S.edit then
		-- 右下にたてに並べる（部屋を広く見せる）
		local row = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(120, 3 * 40 + 2 * 6), ZIndex = 10, Parent = bar })
		UI.vlist(row, 6)
		local b1 = UI.btn(row, { text = "模様替え", kind = "gold", ts = 14, size = UDim2.fromOffset(120, 40), order = 1 }, function()
			M.editMode(true)
		end)
		local b2 = UI.btn(row, { text = "家具屋", kind = "sub", ts = 14, size = UDim2.fromOffset(120, 40), order = 2 }, function()
			M.shop()
		end)
		local b3 = UI.btn(row, { text = "へやの設定", kind = "sub", ts = 14, size = UDim2.fromOffset(120, 40), order = 3 }, function()
			M.style()
		end)
		local _ = { b1, b2, b3 }
		return
	end
	-- 模様替え：選んだ家具の操作
	local selRow = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -98), Size = UDim2.fromOffset(340, 40), ZIndex = 10, Parent = bar })
	UI.hlist(selRow, 8, true)
	local sel = S.sel
	local sv = sel and (if sel.kind == "f" then S.lay.it[sel.i] else S.lay.wi[sel.i])
	if sv then
		UI.text({ Text = C.ITEMS[sv[1]].n, TextSize = 13, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), LayoutOrder = 0, Parent = selRow })
		if sel.kind == "f" then
			UI.btn(selRow, { text = "反転", kind = "sub", ts = 13, size = UDim2.fromOffset(70, 36), order = 1 }, function()
				sv[4] = not sv[4]
				refreshObjs()
			end)
		end
		UI.btn(selRow, { text = "しまう", kind = "red", ts = 13, size = UDim2.fromOffset(76, 36), order = 2 }, function()
			if sel.kind == "f" then
				table.remove(S.lay.it, sel.i)
			else
				table.remove(S.lay.wi, sel.i)
			end
			S.sel = nil
			drawItems()
			M.drawBar()
		end)
	else
		UI.text({ Text = "家具をドラッグで動かす／下から出す", TextSize = 12, TextColor3 = UI.C.lav, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), Parent = selRow })
	end
	-- しまってある家具の列（横にスクロール）
	local tray = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 92), ZIndex = 10, Parent = bar })
	local sf = Instance.new("ScrollingFrame")
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = UDim2.new(1, -16, 1, -8)
	sf.Position = UDim2.fromOffset(8, 4)
	sf.ScrollingDirection = Enum.ScrollingDirection.X
	sf.AutomaticCanvasSize = Enum.AutomaticSize.X
	sf.CanvasSize = UDim2.new()
	sf.ScrollBarThickness = 4
	sf.ZIndex = 11
	sf.Parent = tray
	UI.hlist(sf, 6)
	local any = false
	for n, k in C.ALL do
		local cnt = spare(k)
		if cnt > 0 then
			any = true
			local cell = UI.card(sf, { order = n, art = function(f)
				local w, h = dispSize(k)
				local sc = math.min(56 / w, 44 / h, 1)
				local im = Sprite.new("Home/" .. k)
				im.ResampleMode = Enum.ResamplerMode.Default
				im.AnchorPoint = Vector2.new(0.5, 0.5)
				im.Position = UDim2.fromScale(0.5, 0.5)
				im.Size = UDim2.fromOffset(w * sc, h * sc)
				im.Parent = f
			end, artH = 48, name = C.ITEMS[k].n, badge = "×" .. cnt, bcol = UI.C.ok }, function()
				putOut(k)
			end)
			cell.Size = UDim2.fromOffset(78, 82)
		end
	end
	if not any then
		UI.text({ Text = "しまってある家具はありません（家具屋で買えます）", TextSize = 12, TextColor3 = UI.C.lav, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 80), Parent = sf })
	end
end

function M.editMode(on: boolean)
	if not S or (on and S.visit) then
		return
	end
	if on and not S.edit then
		S.me.tx, S.me.ty, S.me.use = nil, nil, nil
		S.hold, S.joyIn, S.joyV = nil, nil, nil
		if S.joy then
			S.joy.Visible = false
		end
		standUp()
	end
	S.edit = on
	S.sel = nil
	-- 家具の番号が変わるので、ペットベッド・座っている所は忘れる
	S.me.seat = nil
	if S.me.img then
		S.me.img.Rotation = 0
	end
	if S.pet then
		S.pet.bed = nil
	end
	S.drag = nil
	if S.grid then
		S.grid.Visible = on
	end
	refreshObjs()
	M.drawBar()
end

--------------------------------------------------------------------------------
-- 家具屋
function M.shop()
	local ctx = S.ctx
	local _, body = ctx.open("家具屋", 640, 420)
	local sf = UI.scroll(body, UDim2.fromScale(1, 1))
	UI.grid(sf, 5, 118, 6)
	for n, k in C.ORDER do
		local c = C.ITEMS[k]
		local have = furn()[k] or 0
		UI.card(sf, { order = n, art = function(f)
			local w, h = dispSize(k)
			local sc = math.min(70 / w, 56 / h, 1.4)
			local im = Sprite.new("Home/" .. k)
			im.ResampleMode = Enum.ResamplerMode.Default
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Position = UDim2.fromScale(0.5, 0.5)
			im.Size = UDim2.fromOffset(w * sc, h * sc)
			im.Parent = f
		end, artH = 60, name = c.n, foot = { "coin", c.price }, badge = if have > 0 then "×" .. have else nil, bcol = UI.C.ok }, function()
			if have >= C.MAX_OWN then
				ctx.toast("これ以上は持てません")
				return
			end
			ctx.confirm("家具を買いますか？", c.n .. (if c.wall then "（壁にかける）" else "") .. " ×1", "購入する", function()
				local res = ctx.act("home", "buy", { k, 1 })
				if res and res.ok and S then
					ctx.toast(c.n .. " を買いました（模様替えで置けます）")
					M.shop()
				end
			end, { price = { "coin", c.price } })
		end)
	end
end

-- 壁紙・床・BGM・広さ
function M.style(tab: string?)
	local ctx = S.ctx
	tab = tab or "wall"
	local _, body = ctx.open("へやの設定", 600, 400)
	UI.tabs(body, { { "wall", "壁紙" }, { "floor", "床" }, { "bgm", "BGM" }, { "size", "広さ" } }, tab, function(k)
		M.style(k)
	end)
	local area = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), Parent = body })
	local h = home()
	if tab == "wall" or tab == "floor" then
		local list = if tab == "wall" then C.WALLS else C.FLOORS
		local own = (if tab == "wall" then h.ownW else h.ownF) or {}
		local cur = if tab == "wall" then h.wall else h.floor
		local sf = UI.scroll(area, UDim2.fromScale(1, 1))
		UI.grid(sf, 4, 112, 8)
		for i, s in list do
			local mine = own[tostring(i)] or own[i] or s.price == 0
			UI.card(sf, { order = i, on = cur == i, art = function(f)
				local t = Sprite.new("Home/" .. tab .. "_" .. i)
				t.ResampleMode = Enum.ResamplerMode.Default
				t.AnchorPoint = Vector2.new(0.5, 0.5)
				t.Position = UDim2.fromScale(0.5, 0.5)
				t.Size = UDim2.fromOffset(56, 56)
				t.Parent = f
				UI.corner(t, 4)
			end, artH = 60, name = s.n, foot = if cur == i then "使用中" elseif mine then "持っている" else { "coin", s.price } }, function()
				if cur == i then
					return
				end
				local function go()
					local res = ctx.act("home", "style", { tab, i })
					if res and res.ok and S then
						drawRoom()
						M.style(tab)
					end
				end
				if mine then
					go()
				else
					ctx.confirm((if tab == "wall" then "壁紙" else "床") .. "を買いますか？", s.n, "購入する", go, { price = { "coin", s.price } })
				end
			end)
		end
	elseif tab == "bgm" then
		local sf = UI.scroll(area, UDim2.fromScale(1, 1))
		UI.grid(sf, 3, 44, 8)
		for i, b in C.BGMS do
			local on = (h.bgm or "town") == b.k
			local bt = UI.btn(sf, { text = b.n, kind = if on then "gold" else "sub", ts = 14, order = i }, function()
				local res = ctx.act("home", "bgm", { b.k })
				if res and res.ok and S then
					Audio.bgm(b.k)
					M.style("bgm")
				end
			end)
			local _ = bt
		end
	else
		local lv = h.lv or 1
		local Z = C.SIZES[lv]
		UI.text({ Text = "いまの広さ：Lv" .. lv .. "（" .. Z.w .. "×" .. Z.d .. "）", TextSize = 16, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 10), Parent = area })
		local nx = C.SIZES[lv + 1]
		if nx then
			UI.text({ Text = "次の広さ：Lv" .. (lv + 1) .. "（" .. nx.w .. "×" .. nx.d .. "）", TextSize = 14, TextColor3 = UI.C.lav, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 46), Parent = area })
			UI.btn(area, { text = "広げる", kind = "gold", ts = 16, price = { "coin", nx.cost }, size = UDim2.fromOffset(220, 46), pos = UDim2.new(0.5, 0, 0, 90), anchor = Vector2.new(0.5, 0) }, function()
				ctx.confirm("部屋を広げますか？", "Lv" .. (lv + 1) .. "（" .. nx.w .. "×" .. nx.d .. "）", "広げる", function()
					-- 先に、つけた・消したを保存（広げると家具の場所がサーバーでずれるので、そのあとで読みなおす）
					save()
					local res = ctx.act("home", "expand")
					if res and res.ok and S then
						S.lay = copyLay()
						S.base = copyLay()
						local Z2 = size()
						S.me.x, S.me.y = Z2.w / 2, Z2.d - 12
						S.me.tx, S.me.ty, S.me.seat = nil, nil, nil
						if S.pet then
							S.pet.x, S.pet.y, S.pet.bed = Z2.w / 2 - 30, Z2.d - 10, nil
						end
						drawRoom()
						M.style("size")
					end
				end, { price = { "coin", nx.cost } })
			end)
		else
			UI.text({ Text = "いちばん広い部屋です", TextSize = 14, TextColor3 = UI.C.on, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 50), Parent = area })
		end
	end
end

--------------------------------------------------------------------------------
-- 開く・閉じる
-- visitUid＝友だちの部屋を見学（見るだけ・いいねできる）。なし＝自分の部屋
function M.open(ctx, visitUid: number?)
	if S then
		return
	end
	S = { ctx = ctx, opening = true, scale = 1 }
	local res = if visitUid then ctx.act("home", "visit", visitUid) else ctx.act("home", "in")
	if not res or not res.ok then
		S = nil
		return
	end
	if visitUid then
		local h = res.h or {}
		h.it = h.it or {}
		h.wi = h.wi or {}
		S.visit = { h = h, n = res.n or "?", liked = res.liked == true, likes = tonumber(h.likes) or 0 }
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MyRoom"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4 -- 街（0）より上、HUD（5：お知らせ・確認の窓・パネル）より下
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	S.gui = gui
	-- 背景（街をかくして、タップを下に通さない）
	local bg = Instance.new("TextButton")
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.fromRGB(20, 16, 26)
	bg.Size = UDim2.fromScale(1, 1)
	bg.ZIndex = 1
	bg.Parent = gui
	S.bg = bg
	S.lay = copyLay()
	S.base = copyLay()
	local Z = size()
	S.me = { x = Z.w / 2, y = Z.d - 12, flip = false }
	if ctx.pet then
		local w, h = ctx.monSize(ctx.pet)
		S.pet = { k = ctx.pet, shiny = ctx.ps, x = Z.w / 2 - 30, y = Z.d - 10, flip = false, w = w, h = h }
	end
	S.edit = false
	drawRoom()
	M.drawBar()
	ctx.townHud.Visible = false
	Audio.bgm(home().bgm or "town")
	-- タップ（背景のボタンが部屋の下にもあるので、ここで部屋の座標に直す）
	S.conns = {}
	table.insert(S.conns, bg.InputBegan:Connect(function(input)
		if not S or (input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch) then
			return
		end
		local sp = Vector2.new(input.Position.X, input.Position.Y)
		local rp = toRoom(sp)
		if S.edit then
			pressEdit(rp, input)
			return
		end
		-- 画面の左側をさわると、その場所にスティック（街と同じ）。家具をさわったときは使う
		if input.UserInputType == Enum.UserInputType.Touch and not S.joyIn and sp.X < gui.AbsoluteSize.X * 0.45 and not hitItem(rp, true) then
			S.joyIn, S.joyO, S.joyV = input, sp, Vector2.zero
			S.joy.Position = UDim2.fromOffset(sp.X, sp.Y)
			S.knob.Position = UDim2.fromScale(0.5, 0.5)
			S.joy.Visible = true
			standUp()
			S.me.tx, S.me.ty, S.me.use, S.me.exit = nil, nil, nil, nil
			return
		end
		if S.joyIn then
			return
		end
		if tapPlay(rp) then
			S.hold, S.holdP, S.holdT = input, sp, 0
		end
	end))
	-- スティック
	local joy = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(120, 120), Visible = false, ZIndex = 60, Parent = gui })
	UI.corner(joy, 999)
	UI.stroke(joy, Color3.new(1, 1, 1), 2, 0.5)
	S.knob = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(50, 50), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 61, Parent = joy })
	UI.corner(S.knob, 999)
	S.joy = joy
	table.insert(S.conns, UIS.InputChanged:Connect(function(input)
		if not S then
			return
		end
		if S.joyIn and input == S.joyIn then
			local d = Vector2.new(input.Position.X, input.Position.Y) - S.joyO
			if d.Magnitude > 50 then
				d = d.Unit * 50
			end
			S.joyV = d / 50
			S.knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
		elseif S.hold and (input == S.hold or (input.UserInputType == Enum.UserInputType.MouseMovement and S.hold.UserInputType == Enum.UserInputType.MouseButton1)) then
			S.holdP = Vector2.new(input.Position.X, input.Position.Y)
		end
	end))
	table.insert(S.conns, UIS.InputEnded:Connect(function(input)
		if not S then
			return
		end
		if S.joyIn and input == S.joyIn then
			S.joyIn, S.joyV = nil, nil
			S.joy.Visible = false
		end
		if S.hold and (input == S.hold or input.UserInputType == Enum.UserInputType.MouseButton1) then
			S.hold = nil
		end
	end))
	table.insert(S.conns, UIS.InputChanged:Connect(function(input)
		local d = S and S.drag
		if not d then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == d.input) then
			moveSel(toRoom(Vector2.new(input.Position.X, input.Position.Y)))
		end
	end))
	table.insert(S.conns, UIS.InputEnded:Connect(function(input)
		local d = S and S.drag
		if d and (input.UserInputType == Enum.UserInputType.MouseButton1 or input == d.input) then
			S.drag = nil
			refreshObjs()
		end
	end))
	table.insert(S.conns, RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn("[MTR] home step", err)
		end
	end))
	S.opening = false
end

-- noAct＝バトルが始まったなどで、サーバーに「出る」を送らない
function M.close(noAct: boolean?)
	if not S or S.closing then
		return
	end
	S.closing = true
	local ctx = S.ctx
	if not noAct then
		-- 模様替えの途中で置けない家具があるときは、模様替えの前にもどす
		if S.edit and invalidCount() > 0 then
			S.lay = copyLay()
		end
		pcall(save)
		ctx.act("home", "out")
	end
	for _, c in S.conns or {} do
		c:Disconnect()
	end
	if S.gui then
		S.gui:Destroy()
	end
	S = nil
	ctx.townHud.Visible = ctx.scene() == "town"
	if ctx.scene() == "town" then
		Audio.bgm("town")
	end
end

function M.isOpen(): boolean
	return S ~= nil
end

return M
