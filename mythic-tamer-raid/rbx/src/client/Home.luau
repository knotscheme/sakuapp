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
local SPEED = 125 -- 街と同じ歩く速さ
local AY = 118 / 128 -- アバターの絵の足もとの高さ（街と同じ）
local VIEW_H = 380 -- 街と同じ：画面の縦に入るピクセル（キャラの大きさを街とそろえる）
-- アバターの絵（96×96 で表示）：まん中から足もとまで 40.5、こしは足もとから 13.5 上
local CY_STAND = -(AY - 0.5) * 96
-- 座る：xs＝座る所（家具のまん中から）、hip＝床からこしまでの高さ。もも（絵の 75〜80 ドット目）をぬいて、足を短く見せる（座った形）
-- 家具の絵と重ねた見本で決めた（scratchpad/seatprev.py）
local SEATS = {
	chair = { xs = { 0 }, hip = 17 },
	sofa = { xs = { -18, 18 }, hip = 17 },
	armchair = { xs = { 0 }, hip = 16 },
	stool = { xs = { 0 }, hip = 25 },
	bench = { xs = { -16, 16 }, hip = 18 },
	zabuton = { xs = { 0 }, hip = 8 },
	hsofa = { xs = { -14, 14 }, hip = 15 },
	bchair = { xs = { 0 }, hip = 20 },
	eggchair = { xs = { 0 }, hip = 32 },
	csofa = { xs = { -36, 0, 36 }, hip = 22 },
	oakchair = { xs = { 0 }, hip = 16 },
	bsofa = { xs = { -15, 15 }, hip = 17 },
	canechair = { xs = { 0 }, hip = 16 },
	lxsofa = { xs = { -18, 18 }, hip = 18 },
	lxchair = { xs = { 0 }, hip = 18 },
	cfsofa = { xs = { -18, 18 }, hip = 17 },
	cfchair = { xs = { 0 }, hip = 17 },
	ubsofa = { xs = { -18, 18 }, hip = 17 },
	ubchair = { xs = { -13 }, hip = 18 }, -- 左がいす・右はオットマン
	ubstool = { xs = { 0 }, hip = 28 },
	ubpchair = { xs = { 0 }, hip = 20 },
	toilet = { xs = { 0 }, hip = 17 },
	gtsofa = { xs = { -24, 24 }, hip = 21 },
	gtthrone = { xs = { 0 }, hip = 21 },
	bath = { xs = { -8 }, hip = 0 }, -- お風呂は BATHS で
	cauldron = { xs = { -5 }, hip = 0 },
	shellbath = { xs = { -8 }, hip = 0 },
	sbath = { xs = { 12 }, hip = 0 },
}
-- 寝る：絵を横にして、体ごとマットレスの上に（ふとんに埋めない）。家具の下のまん中から見た位置
-- お風呂：cy＝絵のまん中の高さ、cut＝ここから下は泡の中（あごの下）。泡の上に頭だけ出す（scratchpad/bp.py で合わせた）
local BATHS = {
	-- col・line＝泡の色（それぞれの絵の泡から取った色）
	bath = { cy = -66, cut = -51, col = Color3.fromRGB(232, 246, 250), line = Color3.fromRGB(190, 212, 222) },
	cauldron = { cy = -80, cut = -65, col = Color3.fromRGB(226, 196, 242), line = Color3.fromRGB(170, 135, 205) },
	shellbath = { cy = -60, cut = -45, col = Color3.fromRGB(250, 238, 236), line = Color3.fromRGB(226, 186, 190) },
	sbath = { cy = -62, cut = -47, col = Color3.fromRGB(236, 247, 250), line = Color3.fromRGB(194, 204, 213) },
}
local FOAM = { { -15, 2, 4 }, { -9, 0, 5 }, { -3, -1, 5 }, { 3, -1, 5 }, { 9, 0, 5 }, { 15, 2, 4 }, { -12, 4, 4 }, { 0, 3, 4 }, { 12, 4, 4 } }
local ON_BED = { -80, -130, 80, 20 }
local LIE = {
	bed = { c = Vector2.new(-10, -48), cf = Vector2.new(10, -48), clip = ON_BED },
	mbed = { c = Vector2.new(-4, -41), cf = Vector2.new(4, -41), clip = ON_BED },
	lxbed = { c = Vector2.new(-2, -49), cf = Vector2.new(2, -49), clip = ON_BED },
	wbed = { c = Vector2.new(-6, -45), cf = Vector2.new(6, -45), clip = ON_BED },
	cfbed = { c = Vector2.new(-4, -39), cf = Vector2.new(4, -39), clip = ON_BED },
	ubbed = { c = Vector2.new(-12, -40), cf = Vector2.new(12, -40), clip = ON_BED },
	-- up＝まくらが奥にある正面向きのベッド：絵は立てたまま、頭（あごまで）だけをまくらの上に。hx,hy＝頭のまん中
	sbed = { c = Vector2.new(-6, -36), cf = Vector2.new(6, -36), clip = ON_BED },
	pbed = { c = Vector2.new(-4, -38), cf = Vector2.new(4, -38), clip = ON_BED },
	gtbed = { c = Vector2.new(-10, -38), cf = Vector2.new(10, -38), clip = ON_BED },
	gtcoffin = { c = Vector2.new(-4, -32), cf = Vector2.new(4, -32), clip = { -80, -130, 80, -20 } }, -- 棺おけのふちから下はかくす
}
-- 使える家具に近づくと出るボタンの名前
local ACT_N = { sit = "すわる", lie = "ねる", bath = "おふろに入る", piano = "ひく", closet = "きがえる", chest = "模様替え" }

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
-- 部屋の中でペットをかくす（自分の設定。友だちの部屋でも同じ）
local function petHidden(): boolean
	local p = prof()
	return p ~= nil and p.home ~= nil and p.home.nopet == true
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
		table.insert(it, { v[1], v[2], v[3], v[4] == true, v[5] ~= false, if type(v[6]) == "string" then v[6] else nil })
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
		for j = 1, 6 do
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
-- 消えた絵（Home/<id>_off）があるか
local offOK: { [string]: boolean } = {}
local function hasOff(k: string): boolean
	if offOK[k] == nil then
		local ok, id = pcall(Sprite.content, "Home/" .. k .. "_off")
		offOK[k] = ok and id ~= nil and id ~= ""
	end
	return offOK[k]
end
local function itemImg(v): string
	local c = C.ITEMS[v[1]]
	if c and c.coffin and S and hasOff(v[1]) then
		-- 棺おけ：だれかが入っている間はふたを開ける
		local me = S.me
		if me and me.seat and S.lay.it[me.seat.i] == v then
			return v[1] .. "_off"
		end
		for _, o in S.others or {} do
			if o.seat and S.lay.it[o.seat.i] == v then
				return v[1] .. "_off"
			end
		end
	end
	if S and S.down and S.down[v] and hasOff(v[1]) then
		return v[1] .. "_off" -- くずれている人体模型
	end
	if c and (c.act == "toggle" or c.lid) and v[5] == false and hasOff(v[1]) then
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
-- th＝タイルの高さ（腰板のように上下にくり返せない壁紙は、壁の高さいっぱいに1段だけ）
local function tiles(parent: Frame, name: string, w: number, h: number, th: number?)
	local TH = th or TILE
	for ty = 0, h - 1, TH do
		for tx = 0, w - 1, TILE do
			local t = Sprite.new("Home/" .. name)
			t.ResampleMode = Enum.ResamplerMode.Default
			t.Size = UDim2.fromOffset(TILE, TH)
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
		o.base = p
		img.ZIndex = if c.rug then 20 else 100 + math.floor(v[3] + c.fd)
		if o.foot then
			o.foot.Position = UDim2.fromOffset(SIDE + v[2], fy0() + v[3])
			o.foot.Size = UDim2.fromOffset(c.fw, c.fd)
		end
		-- 家電：明かり（ついていれば後ろにやわらかい光）・画面（つけると映る）。絵の左上からの割合
		local on = v[5] ~= false
		o.on = on
		local fx = c.fx
		local function at(fx0: number, fy0: number): Vector2
			local fxx = if v[4] then 1 - fx0 else fx0
			return Vector2.new(p.X - o.w / 2 + o.w * fxx, p.Y - o.h + o.h * fy0)
		end
		o.at = at
		if o.glow and fx and fx.light then
			local q = at(fx.light[1], fx.light[2])
			o.glow.Visible = on
			o.glow.Position = UDim2.fromOffset(q.X, q.Y)
			o.glow.ZIndex = img.ZIndex - 1
		end
		if o.scr and fx and fx.screen then
			local a, b = at(fx.screen[1], fx.screen[2]), at(fx.screen[3], fx.screen[4])
			o.scr.Position = UDim2.fromOffset(math.min(a.X, b.X), a.Y)
			o.scr.Size = UDim2.fromOffset(math.abs(b.X - a.X), b.Y - a.Y)
			o.scr.ZIndex = img.ZIndex + 1
			o.scr.BackgroundColor3 = if on then Color3.new(1, 1, 1) else Color3.fromRGB(14, 16, 22)
			o.scrG.Enabled = on
			o.scr.BackgroundTransparency = if on then 0 else 0.15
			-- チャンネル：Roblox の画像・動画を画面に
			-- 部屋の主が設定した画像・動画（v[6]＝"i<ID>"・"v<ID>"）。なければチャンネル
			local cd = on and S.ch and C.TV_CH[S.ch[o.i] or 0] or nil
			local mk = if cd then (if cd.vid then "v" .. tostring(cd.vid) else "i" .. tostring(cd.img)) else nil
			if on and type(v[6]) == "string" then
				mk = v[6]
			end
			if mk then
				local id = tonumber(string.sub(mk, 2))
				cd = if string.sub(mk, 1, 1) == "v" then { vid = id } else { img = id }
			end
			if o.medK ~= mk then
				if o.med then
					o.med:Destroy()
					o.med = nil
				end
				o.medK = mk
				if cd and cd.vid then
					local vf = Instance.new("VideoFrame")
					vf.Video = "rbxassetid://" .. tostring(cd.vid)
					vf.Looped = true
					vf.Volume = 0.4
					vf.BackgroundTransparency = 1
					vf.Size = UDim2.fromScale(1, 1)
					vf.Parent = o.scr
					-- 読みこみが終わってから再生（すぐ Play すると映らないことがある）
					task.spawn(function()
						if not vf.IsLoaded then
							vf.Loaded:Wait()
						end
						if vf.Parent then
							vf:Play()
						end
					end)
					o.med = vf
				elseif cd and cd.img then
					local im = Instance.new("ImageLabel")
					im.Image = "rbxthumb://type=Asset&id=" .. tostring(cd.img) .. "&w=768&h=432"
					im.ScaleType = Enum.ScaleType.Crop
					im.BackgroundTransparency = 1
					im.Size = UDim2.fromScale(1, 1)
					im.Parent = o.scr
					o.med = im
				end
			end
			if o.med then
				o.med.ZIndex = o.scr.ZIndex
			end
		end
		o.dim = c.act == "toggle" and not on and not hasOff(v[1]) and fx ~= nil and fx.light ~= nil and not fx.mist -- 消すと暗くなるのはライトだけ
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
	img.ImageColor3 = if bad then Color3.fromRGB(255, 110, 110) elseif sel then Color3.fromRGB(255, 240, 170) elseif o.dim then Color3.fromRGB(165, 160, 175) else Color3.new(1, 1, 1)
	if o.foot then
		o.foot.Visible = S.edit and o.kind == "f"
		o.foot.BackgroundColor3 = if bad then UI.C.red elseif sel then Color3.fromRGB(90, 225, 120) else Color3.fromRGB(120, 200, 255)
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
		if o.scr then
			o.scr:Destroy()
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
		local fx = C.ITEMS[S.lay.it[i][1]] and C.ITEMS[S.lay.it[i][1]].fx
		if fx and fx.light then
			local g = Sprite.new("Misc/glow")
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.Size = UDim2.fromOffset(fx.light[3], math.floor(fx.light[3] * 0.9))
			g.ImageColor3 = fx.lightC or Color3.fromRGB(255, 200, 110)
			g.ImageTransparency = 0.35
			g.Parent = S.ents
			o.glow = g
		end
		if fx and fx.screen then
			-- テレビ・パソコンの画面：ついていると色がゆっくり変わる番組
			local f = UI.frame({ BorderSizePixel = 0, Parent = S.ents })
			local g = Instance.new("UIGradient")
			g.Parent = f
			o.scr, o.scrG = f, g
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

-- 人（自分・同じ部屋のほかの人）の絵を作る。ent.av＝アバターのキー、ent.n＝名前（ほかの人だけ頭の上に出す）
local function buildAv(ent)
	ent.root = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = S.ents })
	local shadow = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 10), Parent = ent.root })
	UI.corner(shadow, 100)
	ent.shadow = shadow
	-- 体はクリップの中（座ったときはこしから下、寝たときはふとんの下をかくす）
	ent.clip = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = ent.root })
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromOffset(96, 96)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.ZIndex = 2
	img.Parent = ent.clip
	ent.img = img
	-- 座ったときの足（ひざから下）。もも（こしの下 5 ドット）をぬいて、こしのすぐ下につなげる
	ent.clip2 = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, Visible = false, ZIndex = 2, Parent = ent.root })
	local img2 = Instance.new("ImageLabel")
	img2.BackgroundTransparency = 1
	img2.Size = UDim2.fromOffset(96, 96)
	img2.AnchorPoint = Vector2.new(0.5, 0.5)
	img2.ZIndex = 2
	img2.Parent = ent.clip2
	ent.img2, ent.img2f = img2, nil
	-- 座ったときの靴の裏（こちらに足を向けて座っている形）。assets/raw/home/soles_1x.png
	local so = Sprite.new("Home/soles")
	so.Size = UDim2.fromOffset(20, 9)
	so.AnchorPoint = Vector2.new(0.5, 0)
	so.ZIndex = 3
	so.Visible = false
	so.Parent = ent.root
	ent.soles = so
	-- 手に持つのみもの（Home/cup_<kind>）
	local cup = Instance.new("ImageLabel")
	cup.BackgroundTransparency = 1
	cup.AnchorPoint = Vector2.new(0.5, 0.5)
	cup.ZIndex = 4
	cup.Visible = false
	cup.Parent = ent.root
	ent.cup, ent.cupK = cup, nil
	ent.pose = nil
	if ent.av then
		Sprite.applyAvatar(img, ent.av, ent.flip, "i0")
		ent.pose, ent.pf = "i0", ent.flip
	end
	if ent.n then
		ent.tag = UI.text({ Text = tostring(ent.n), TextSize = 11, TextColor3 = Color3.fromRGB(255, 236, 170), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, -78), Size = UDim2.fromOffset(120, 14), ZIndex = 3, Parent = ent.root })
		UI.stroke(ent.tag, Color3.new(0, 0, 0), 1.5, 0.2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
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
	-- 部屋の外（画面のあまり）は黒ではなく、館の壁の色でうめる
	local OUT = 1200
	for _, r in { { -OUT, -OUT, OUT, RH + OUT * 2 }, { RW, -OUT, OUT, RH + OUT * 2 }, { 0, -OUT, RW, OUT }, { 0, RH, RW, OUT } } do
		local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(52, 36, 27), Position = UDim2.fromOffset(r[1], r[2]), Size = UDim2.fromOffset(r[3], r[4]), ZIndex = 1, Parent = room })
		-- 縦の板目（うすく）
		for x = 0, r[3] - 1, 24 do
			UI.frame({ BackgroundColor3 = Color3.fromRGB(40, 27, 20), Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 2, 1, 0), ZIndex = 1, Parent = f })
		end
	end
	-- 天井のふち
	UI.frame({ BackgroundColor3 = Color3.fromRGB(92, 64, 44), Size = UDim2.new(1, 0, 0, TOP), ZIndex = 3, Parent = room })
	-- 奥の壁
	local wall = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(SIDE, TOP), Size = UDim2.fromOffset(Z.w, C.WALL_H), ZIndex = 1, Parent = room })
	local wd = C.WALLS[h.wall or 1]
	tiles(wall, "wall_" .. (h.wall or 1), Z.w, C.WALL_H, if wd and wd.full then C.WALL_H else nil)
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
	me.av = S.ctx.av
	buildAv(me)
	-- 同じ部屋にいるほかの人
	for _, o in S.others or {} do
		buildAv(o)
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
local EDIT_TOP = 50
local PANEL_W = 214 -- 横長の画面：持ち物とボタンは右の縦の板に（部屋を縦いっぱいに見せる）
local function sideMode(): boolean
	return S.gui.AbsoluteSize.X >= 640
end
local function editBot(): number
	if sideMode() then
		return 0
	end
	return if S.drawer then 136 else 46
end
-- 模様替えで部屋を見せる所（画面の座標）
local function viewRect(): (number, number, number, number)
	local vs = S.gui.AbsoluteSize
	if sideMode() then
		return 0, 0, vs.X - PANEL_W, vs.Y
	end
	return 0, EDIT_TOP, vs.X, vs.Y - editBot()
end
local function layout()
	local gui = S.gui
	local vs = gui.AbsoluteSize
	local sc, x, y
	local Z = size()
	if S.edit then
		local x0, y0, x1, y1 = viewRect()
		local aw, ah = x1 - x0, y1 - y0
		-- fill（はじめ）：縦いっぱい／fit：部屋をまるごと／near：縦いっぱいの 1.5 倍。はみ出した所は何もない所をドラッグで動かす
		local fill = (ah - 12) / S.RH
		local fit = math.min(fill, (aw - 12) / S.RW)
		sc = if S.ez == "near" then fill * 1.5 elseif S.ez == "fit" then fit else fill
		local rw, rh = S.RW * sc, S.RH * sc
		if S.camX == nil or S.camSc ~= sc then
			local fx, fy = SIDE + S.me.x, fy0() + S.me.y - 40
			S.camX = x0 + aw / 2 - fx * sc
			S.camY = y0 + ah / 2 - fy * sc
		end
		-- ドラッグ中に家具を画面の端へ持っていくと、そちらへ動く
		if S.drag and S.dragP then
			local e = 44
			local dx = if S.dragP.X < x0 + e then 1 elseif S.dragP.X > x1 - e then -1 else 0
			local dy = if S.dragP.Y < y0 + e then 1 elseif S.dragP.Y > y1 - e then -1 else 0
			if dx ~= 0 or dy ~= 0 then
				S.camX += dx * 6
				S.camY += dy * 6
				S.dragMove = true
			end
		end
		x = if rw <= aw - 8 then x0 + (aw - rw) / 2 else math.clamp(S.camX, x1 - 4 - rw, x0 + 4)
		y = if rh <= ah - 8 then y0 + (ah - rh) / 2 else math.clamp(S.camY, y1 - 4 - rh, y0 + 4)
		S.camX, S.camY = x, y
	else
		-- ふだん：街と同じ大きさ（狭い部屋は横に合わせて少し大きく。最大 1.25 倍）。カメラは自分を追いかける
		local town = vs.Y / VIEW_H
		sc = math.clamp(vs.X / S.RW, town, town * 1.25)
		local rw, rh = S.RW * sc, S.RH * sc
		local px, py = S.me.x, S.me.y
		local fx, fy = SIDE + px, fy0() + py - 30
		local tx = if rw <= vs.X then (vs.X - rw) / 2 else math.clamp(vs.X / 2 - fx * sc, vs.X - rw, 0)
		local ty = if rh <= vs.Y then (vs.Y - rh) / 2 else math.clamp(vs.Y / 2 - fy * sc, vs.Y - rh, 0)
		if S.camX == nil or S.camSc ~= sc or S.camEdit then
			S.camX, S.camY = tx, ty
		else
			S.camX += (tx - S.camX) * 0.15
			S.camY += (ty - S.camY) * 0.15
		end
		x, y = S.camX, S.camY
	end
	S.camSc, S.camEdit = sc, S.edit
	S.scale = sc
	S.uiscale.Scale = sc
	S.room.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	local _ = Z
end

-- 寝ているときは目を閉じた顔（Av/face_zz_<瞳の色>。tools/make_sleep_face.py）
-- お風呂では帽子・マント・着ぐるみをぬぐ（首から下は泡の中なので、服は見えない）
local function avFor(me): string?
	if me.av and me.seat and me.seat.act == "lie" then
		local p = string.split(me.av, ",")
		if #p >= 5 then
			p[4] = "zz"
			return table.concat(p, ",")
		end
	end
	if me.av and me.seat and me.seat.act == "bath" then
		local p = string.split(me.av, ",")
		if #p >= 9 then
			if Sprite.KIGU[p[6]] then
				p[6] = "apprentice"
			end
			p[8], p[9] = "none", "none"
			return table.concat(p, ",")
		end
	end
	return me.av
end
local function setPose(me, pose: string)
	local k = avFor(me)
	if (me.pose ~= pose or me.pf ~= me.flip or me.avK ~= k) and k then
		me.pose, me.pf, me.avK = pose, me.flip, k
		Sprite.applyAvatar(me.img, k, me.flip, pose)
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

-- 同じ部屋にいるほかの人
local function applySt(o, st)
	if type(st) ~= "table" then
		return
	end
	o.tx, o.ty = tonumber(st.x) or o.tx, tonumber(st.y) or o.ty
	o.flip = st.f == true
	o.mv = st.m == true
	o.seat = if st.si then { i = st.si, act = st.sa, sx = st.sx } else nil
	o.hold = if st.h == "coffee" or st.h == "juice" then st.h else nil
	o.drink = st.d == true
end
local function addOther(inf)
	if type(inf) ~= "table" or not inf.u or inf.u == game:GetService("Players").LocalPlayer.UserId then
		return nil
	end
	local Z = size()
	local old = S.others[inf.u]
	if old and old.root then
		old.root:Destroy()
	end
	local o = { u = inf.u, n = inf.n or "?", av = inf.av, flip = false, x = Z.w / 2, y = Z.d - 12 }
	o.tx, o.ty = o.x, o.y
	applySt(o, inf.st)
	o.x, o.y = o.tx, o.ty
	S.others[inf.u] = o
	return o
end
-- ほかの人がその座る所を使っているか
local function seatTaken(i: number, sx: number?): boolean
	for _, o in S.others or {} do
		if o.seat and o.seat.i == i and (o.seat.act == "lie" or o.seat.act == "bath" or (o.seat.sx or 0) == (sx or 0)) then
			return true
		end
	end
	return false
end
-- 自分の場所を同じ部屋の人へ（変わったときだけ。0.1秒に1回まで）
local function sendPos(dt: number)
	if not S.sync then
		return
	end
	S.syncT = (S.syncT or 0) + dt
	if S.syncT < 0.1 then
		return
	end
	S.syncT = 0
	local me = S.me
	local st = { x = math.floor(me.x + 0.5), y = math.floor(me.y + 0.5), f = me.flip == true, m = me.moving == true }
	if me.seat then
		st.si, st.sa, st.sx = me.seat.i, me.seat.act, me.seat.sx
	end
	st.h, st.d = me.hold, me.drink == true
	local key = st.x .. "," .. st.y .. "," .. tostring(st.f) .. tostring(st.m) .. tostring(st.si) .. tostring(st.sx) .. tostring(st.h) .. tostring(st.d)
	if key ~= S.syncK then
		S.syncK = key
		S.sync:FireServer(st)
	end
end

-- 家電の動き（音符・風・湯気・画面）。部屋の絵の上に小さい絵を出して、動かしてから消す
local TS = game:GetService("TweenService")
local PROG = { -- テレビの番組（色の組み合わせ）
	{ Color3.fromRGB(90, 170, 255), Color3.fromRGB(140, 230, 160) },
	{ Color3.fromRGB(255, 150, 90), Color3.fromRGB(255, 220, 120) },
	{ Color3.fromRGB(170, 120, 255), Color3.fromRGB(255, 140, 200) },
	{ Color3.fromRGB(80, 200, 200), Color3.fromRGB(40, 90, 170) },
}
local function bit(o, p: Vector2, txt: string?, col: Color3, sz: number, to: Vector2, t: number)
	local g
	if txt then
		g = UI.text({ Text = txt, TextSize = sz, TextColor3 = col, Font = Enum.Font.GothamBold, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz * 2, sz * 2), Parent = S.ents })
		UI.stroke(g, Color3.fromRGB(40, 30, 50), 1).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	else
		g = UI.frame({ BackgroundColor3 = col, BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz, sz), Parent = S.ents })
		UI.corner(g, 99)
	end
	g.Position = UDim2.fromOffset(p.X, p.Y)
	g.ZIndex = o.img.ZIndex + 2
	local info = TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	TS:Create(g, info, { Position = UDim2.fromOffset(p.X + to.X, p.Y + to.Y) }):Play()
	if txt then
		TS:Create(g, info, { TextTransparency = 1 }):Play()
	else
		TS:Create(g, info, { BackgroundTransparency = 1, Size = UDim2.fromOffset(sz * 1.8, sz * 1.8) }):Play()
	end
	task.delay(t, function()
		g:Destroy()
	end)
	return g
end
local function objOf(i: number)
	for _, o in S.objs or {} do
		if o.kind == "f" and o.i == i then
			return o
		end
	end
	return nil
end
local function useFx(i: number)
	local o = objOf(i)
	local v = S.lay.it[i]
	local c = v and C.ITEMS[v[1]]
	if o and o.base and c and c.fx and c.fx.crumble then
		-- 人体模型：ガタガタ → 下につぶれながら消える＋骨が飛びちる → 骨の山 → しばらくして立ち上がる
		if S.down and S.down[v] then
			return
		end
		S.down = S.down or setmetatable({}, { __mode = "k" })
		local b = o.base
		for n = 0, 5 do
			task.delay(n * 0.05, function()
				if S and o.img.Parent then
					o.img.Position = UDim2.fromOffset(b.X + (if n % 2 == 0 then 2 else -2), b.Y)
				end
			end)
		end
		task.delay(0.32, function()
			if not S or not o.img.Parent or S.lay.it[i] ~= v then
				return
			end
			local w, h = o.w or 30, o.h or 76
			local ghost = o.img:Clone()
			ghost:ClearAllChildren()
			ghost.Position = UDim2.fromOffset(b.X, b.Y)
			ghost.Parent = S.ents
			TS:Create(ghost, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(w * 1.15, h * 0.25), ImageTransparency = 1 }):Play()
			task.delay(0.34, function()
				ghost:Destroy()
			end)
			S.down[v] = true
			placeObj(o)
			o.img.ImageTransparency = 1
			TS:Create(o.img, TweenInfo.new(0.25), { ImageTransparency = 0 }):Play()
			-- 骨のかけらが左右に飛ぶ
			local bone = Color3.fromRGB(236, 222, 190)
			for n = 1, 7 do
				local dir = if n % 2 == 0 then 1 else -1
				bit(o, Vector2.new(b.X + math.random(-6, 6), b.Y - h * 0.45), nil, bone, math.random(3, 5), Vector2.new(dir * math.random(14, 30), h * 0.4 + math.random(-4, 4)), 0.45)
			end
			Audio.sfx("click")
			task.delay(5, function()
				if not S or not S.down or not S.down[v] then
					return
				end
				S.down[v] = nil
				if o.img.Parent and S.lay.it[i] == v then
					placeObj(o)
					local w2, h2 = o.w or w, o.h or h
					o.img.Size = UDim2.fromOffset(w2 * 1.1, h2 * 0.3)
					TS:Create(o.img, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(w2, h2) }):Play()
				end
			end)
		end)
	end
	if o and o.base and c and c.fx and c.fx.jolt then
		-- ガタガタっとゆれる（人体模型・ミミック・ガチャなど）
		local b = o.base
		for n = 0, 7 do
			task.delay(n * 0.05, function()
				if S and o.img.Parent then
					o.img.Position = if n == 7 then UDim2.fromOffset(b.X, b.Y) else UDim2.fromOffset(b.X + (if n % 2 == 0 then 2 else -2), b.Y - (if n < 3 then 2 else 0))
				end
			end)
		end
	end
	if not o or not o.at or not c or not c.fx or not c.fx.puff then
		return
	end
	local pf = c.fx.puff
	local p = o.at(pf[1], pf[2])
	local col = if pf.cold then Color3.fromRGB(200, 235, 255) else Color3.fromRGB(255, 255, 255)
	for n = 0, 5 do
		task.delay(n * 0.15, function()
			if S and o.img.Parent then
				bit(o, p + Vector2.new(math.random(-3, 3), 0), nil, col, 6, Vector2.new(math.random(-6, 6), if pf.cold then 14 else -22), 1.1)
			end
		end)
	end
end
-- 毎フレーム：ついている家電を動かす
local function fxTick(dt: number)
	S.fxT = (S.fxT or 0) + dt
	local t = S.fxT
	for _, o in S.objs or {} do
		local v = o.kind == "f" and S.lay.it[o.i]
		local c = v and C.ITEMS[v[1]]
		if c and c.coffin and o.nm ~= itemImg(v) then
			placeObj(o) -- 入った・出たときに、ふたの絵をかえる
		end
		local fx = c and c.fx
		if fx and o.at then
			if o.scr and o.on then
				local pr = PROG[math.floor(t / 4 + o.i) % #PROG + 1]
				o.scrG.Color = ColorSequence.new(pr[1], pr[2])
				o.scrG.Rotation = 90
				o.scrG.Offset = Vector2.new(0, math.sin(t * 1.3 + o.i) * 0.35)
			end
			if fx.roam and o.base then
				-- ロボット掃除機：置いた所のまわりをゆっくり回る（消すと元の場所）
				if o.on then
					o.roamT = (o.roamT or 0) + dt
					local rt = o.roamT
					local dx = math.sin(rt * 0.5) * 46
					o.img.Position = UDim2.fromOffset(o.base.X + dx, o.base.Y + math.sin(rt * 0.9) * 14)
					o.img.ImageTransparency = 0
				else
					o.roamT = nil
				end
			end
			if fx.shake and o.base and o.on then
				o.img.Position = UDim2.fromOffset(o.base.X + math.random(-1, 1), o.base.Y)
			end
			if fx.sway then
				o.img.Rotation = if o.on then math.sin(t * 1.6 + o.i) * 3 else 0
			end
			o.fxN = (o.fxN or 0) - dt
			if o.on and o.fxN <= 0 then
				if fx.notes then
					o.fxN = 0.9
					local p = o.at(fx.notes[1], fx.notes[2])
					local cols = { Color3.fromRGB(255, 220, 120), Color3.fromRGB(160, 220, 255), Color3.fromRGB(255, 170, 210) }
					bit(o, p, if math.random() < 0.5 then "♪" else "♫", cols[math.random(#cols)], 11, Vector2.new(math.random(-14, 14), -34), 1.8)
				elseif fx.mist then
					-- 加湿器：ついている間、上から水蒸気がふわっと出つづける
					o.fxN = 0.12
					local p = o.at(fx.mist[1], fx.mist[2])
					bit(o, p + Vector2.new(math.random(-2, 2), 0), nil, Color3.fromRGB(196, 222, 245), 8, Vector2.new(math.random(-8, 8), -40), 1.8)
				elseif fx.bubbles then
					o.fxN = 0.3
					local p = o.at(fx.bubbles[1], fx.bubbles[2])
					bit(o, p + Vector2.new(math.random(-6, 6), math.random(-4, 4)), nil, Color3.fromRGB(190, 230, 255), 4, Vector2.new(math.random(-4, 4), -10), 0.9)
				elseif fx.wind then
					o.fxN = 0.35
					local p = o.at(fx.wind[1], fx.wind[2])
					local dir = if math.sin(t * 1.6 + o.i) > 0 then 1 else -1
					bit(o, p + Vector2.new(0, math.random(-4, 4)), nil, Color3.fromRGB(225, 245, 255), 4, Vector2.new(dir * 26, math.random(-3, 6)), 0.8)
				else
					o.fxN = 1e9
				end
			end
		end
	end
end

-- ピアノ・オルガン：音符を家具の上に出す（自分がひいた・同じ部屋の人がひいた）
local function pianoNote(i: number, k: number)
	local o = objOf(i)
	if not o or not o.at then
		return
	end
	local Lounge = require(script.Parent.Lounge)
	local p = o.at(0.5, 0.1)
	bit(o, p + Vector2.new(math.random(-14, 14), 0), if math.random() < 0.5 then "♪" else "♫", Lounge.noteColor(k), 12, Vector2.new(math.random(-12, 12), -34), 1.4)
end
local function closePiano()
	if S and S.pianoI then
		S.pianoI = nil
		require(script.Parent.Lounge).closePiano()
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
	if c.lid and v[5] ~= false then
		-- トイレ：ふたが閉じていれば、まず開ける（v[5]＝false がふたの開いた絵 Home/<id>_off）
		if S.visit then
			S.ctx.toast("ふたが閉まっています")
			return
		end
		v[5] = false
		refreshObjs()
		Audio.sfx("click")
		if S.sync then
			S.sync:FireServer({ fx = i, on = false })
		end
		return
	end
	if c.act == "sit" or c.act == "lie" or c.act == "bath" then
		-- いちばん近い座る所
		local sx, bd = 0, math.huge
		for _, x0 in (SEATS[v[1]] or { xs = { 0 } }).xs do
			local x = if v[4] then -x0 else x0 -- 左右反転して置いた家具は座る所も反転
			local d = math.abs(v[2] + c.fw / 2 + x - me.x)
			if d < bd then
				sx, bd = x, d
			end
		end
		if seatTaken(i, sx) then
			S.ctx.toast("ほかの人が使っています")
			return
		end
		me.seat = { i = i, act = c.act, sx = sx }
		me.tx, me.ty = nil, nil
		if c.act == "lie" then
			me.flip = false
		end
		Audio.sfx("click")
	elseif c.act == "piano" then
		-- ラウンジのピアノと同じ鍵盤。音は同じ部屋の人にだけ
		local Lounge = require(script.Parent.Lounge)
		S.pianoI = i
		Lounge.openPiano({
			parent = S.gui,
			title = c.n,
			onKey = function(k)
				pianoNote(i, k)
				if S and S.sync then
					S.sync:FireServer({ fx = i, note = k })
				end
			end,
		})
		Audio.sfx("click")
	elseif c.act == "toggle" then
		v[5] = not (v[5] ~= false)
		refreshObjs()
		Audio.sfx("click")
		if S.sync then
			S.sync:FireServer({ fx = i, on = v[5] })
		end
	elseif c.act == "use" then
		useFx(i)
		Audio.sfx("click")
		if c.give then
			me.hold, me.sips, me.drinkT = c.give, 3, nil
		end
		if type(c.said) == "table" then
			S.ctx.toast(c.said[math.random(#c.said)])
		elseif c.said then
			S.ctx.toast(c.said)
		end
		if S.sync then
			S.sync:FireServer({ fx = i })
		end
	elseif S.visit and (c.act == "closet" or c.act == "chest") then
		S.ctx.toast("見学中は使えません")
	elseif c.act == "closet" then
		S.ctx.closet()
	elseif c.act == "pet" then
		if S.pet and petHidden() then
			S.ctx.toast("ペットをかくしています（へやの設定で出せます）")
		elseif S.pet then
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

local placePop: () -> () = function() end -- 下で中身を入れる
local moveSel: (Vector2) -> () = function(_) end

-- 近くの使える家具（前に立っているもの）。出口のマットの上なら "door"
-- 人を描く（毎フレーム）。ent.x・ent.y＝足もと、ent.seat＝{ i, act, sx }、ent.moving、ent.flip
local function placeAv(ent, dt: number)
	-- root＝足もと。座る・寝るときは家具の下のまん中
	local z = 100 + math.floor(ent.y)
	local px, py = ent.x, ent.y
	local cx, cy, rot = 0, CY_STAND, 0
	local clip = { -70, -130, 70, 20 }
	local legs = nil
	local soles = nil
	local foam = nil
	if ent.seat then
		local v = S.lay.it[ent.seat.i]
		local c = v and C.ITEMS[v[1]]
		if not c then
			ent.seat = nil
		else
			z = 100 + math.floor(v[3] + c.fd) + 1
			px, py = v[2] + c.fw / 2, v[3] + c.fd
			local L = LIE[v[1]]
			if ent.seat.act == "lie" and L and L.up then
				-- 頭のまん中（絵の 32 ドット目）をまくらに。あご（52 ドット目）から下はふとんの中
				cx = if v[4] then -L.hx else L.hx
				cy = L.hy + 16
				rot = 0
				clip = { cx - 40, cy - 52, cx + 40, cy + 4 }
			elseif ent.seat.act == "bath" then
				-- 泡の上に頭だけ。あごの下で切って、首のまわりに泡を重ねる
				local B = BATHS[v[1]] or BATHS.bath
				px += ent.seat.sx or 0
				cx, cy = 0, B.cy
				clip = { -70, -130, 70, B.cut }
				foam = B.cut
			elseif ent.seat.act == "lie" and L then
				local cc = if v[4] then L.cf else L.c
				cx, cy = cc.X, cc.Y
				rot = if v[4] then 90 else -90
				local k = L.clip
				clip = if v[4] then { -k[3], k[2], -k[1], k[4] } else k
			else
				local st = SEATS[v[1]] or { hip = 16 }
				px += ent.seat.sx or 0
				-- こし（絵の 75 ドット目）を座面に沈めて、下（もも・すね）は見せない。
				-- すねだけを座面の下に出すと、足が短く浮いて見えて不自然だった
				-- 上半身ともも（こしの下 6 ドット）を座面に。その下に靴の裏を見せる（足をこちらに向けて座る形）
				cx, cy = 0, -st.hip - 27
				clip = { -70, -130, 70, -st.hip }
				soles = -st.hip - 1
			end
		end
	end
	local fp = floorPt(px, py)
	ent.root.Position = UDim2.fromOffset(fp.X, fp.Y)
	ent.root.ZIndex = z
	ent.clip.Position = UDim2.fromOffset(clip[1], clip[2])
	ent.clip.Size = UDim2.fromOffset(clip[3] - clip[1], clip[4] - clip[2])
	ent.img.Position = UDim2.fromOffset(cx - clip[1], cy - clip[2])
	ent.img.Rotation = rot
	ent.clip2.Visible = legs ~= nil
	if ent.soles then
		ent.soles.Visible = soles ~= nil
		if soles then
			ent.soles.Position = UDim2.fromOffset(0, soles) -- root は座る所（家具のまん中＋sx）の床
		end
	end
	local fk = foam and ent.seat and S.lay.it[ent.seat.i] and S.lay.it[ent.seat.i][1]
	if foam and ent.foam and ent.foamK ~= fk then
		ent.foam:Destroy()
		ent.foam = nil
	end
	if foam and not ent.foam then
		local B = BATHS[fk] or BATHS.bath
		ent.foamK = fk
		local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), ZIndex = 3, Parent = ent.root })
		for _, b in FOAM do
			local r = b[3]
			local g = UI.frame({ BackgroundColor3 = B.col or Color3.fromRGB(250, 252, 255), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(b[1], b[2]), Size = UDim2.fromOffset(r * 2 + 1, r * 2 + 1), ZIndex = 3, Parent = f })
			UI.corner(g, 99)
			UI.stroke(g, B.line or Color3.fromRGB(176, 206, 230), 1, 0)
		end
		ent.foam = f
	end
	if ent.foam then
		ent.foam.Visible = foam ~= nil
		if foam then
			ent.foam.Position = UDim2.fromOffset(0, foam)
			-- 泡がときどき ぷくっと上がる
			ent.bubT = (ent.bubT or 0) - dt
			if ent.bubT <= 0 then
				ent.bubT = 0.5 + math.random() * 0.6
				local p = Vector2.new(fp.X + math.random(-18, 18), fp.Y + foam - 2)
				bit({ img = { ZIndex = z } }, p, nil, Color3.fromRGB(200, 232, 255), math.random(3, 6), Vector2.new(math.random(-4, 4), -16), 1.2)
			end
		end
	end
	if legs then
		if ent.img2f ~= ent.flip and ent.av then
			ent.img2f = ent.flip
			Sprite.applyAvatar(ent.img2, ent.av, ent.flip, "i0")
		end
		-- 絵の 80 ドット目から下（すね・くつ）を、こしの線のすぐ下に
		ent.clip2.Position = UDim2.fromOffset(-70, legs)
		ent.clip2.Size = UDim2.fromOffset(140, 17)
		ent.img2.Position = UDim2.fromOffset(70, 48 - 80)
	end
	ent.shadow.Visible = ent.seat == nil
	-- 手に持つのみもの：ふだんは前の手に。のむときは口もとへ。寝ているときはかくす
	local hk = if ent.hold and rot == 0 and not foam then ent.hold else nil
	ent.cup.Visible = hk ~= nil
	if hk then
		if ent.cupK ~= hk then
			ent.cupK = hk
			Sprite.apply(ent.cup, "Home/cup_" .. hk)
			ent.cup.ResampleMode = Enum.ResamplerMode.Pixelated
			local _, _, w, h = pcall(Sprite.content, "Home/cup_" .. hk)
			ent.cup.Size = UDim2.fromOffset(math.floor((tonumber(w) or 20) / 2), math.floor((tonumber(h) or 16) / 2))
		end
		local side = if ent.flip then -1 else 1
		local hx, hy = cx + side * 13, cy + 21
		if ent.drink then
			hx, hy = cx + side * 5, cy + 7
		end
		ent.cup.Position = UDim2.fromOffset(hx, hy)
		ent.cup.Rotation = if ent.drink then side * 35 else 0
	end
	if ent.moving then
		ent.t = (ent.t or 0) + dt
		setPose(ent, Sprite.WALK[1 + math.floor(ent.t / 0.05) % 8])
	else
		ent.t = 0
		setPose(ent, "i0")
	end
end

local function nearUse(): any
	local me = S.me
	local Z = size()
	if me.y > Z.d - 16 and math.abs(me.x - Z.w / 2) < C.DOOR / 2 + 8 then
		return "door"
	end
	local best, bd = nil, math.huge
	for i, v in S.lay.it do
		local c = C.ITEMS[v[1]]
		if c and c.act and (not S.visit or c.act == "sit" or c.act == "lie" or c.act == "bath" or c.act == "use" or c.act == "piano") then
			local ex = math.clamp(me.x, v[2], v[2] + c.fw)
			local dx = math.abs(me.x - ex)
			local dy = me.y - (v[3] + c.fd)
			if dx <= 16 and dy >= -6 and dy <= 30 then
				local d = dx + math.abs(dy - 8)
				if d < bd then
					best, bd = i, d
				end
			end
		end
	end
	return best
end

-- 右下の大きいボタン（近づくと出る）
local mkActBtn: any
local save: () -> boolean
-- 画面に映すもの：Roblox の画像（デカール）・動画の ID を入れる
local function screenDlg(i: number)
	local v = S.lay.it[i]
	if not v or S.dlg then
		return
	end
	local cur = if type(v[6]) == "string" then v[6] else ""
	local kind = if string.sub(cur, 1, 1) == "v" then "v" else "i"
	local dim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), ZIndex = 50, Parent = S.gui })
	S.dlg = dim
	local B = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 220), ZIndex = 51, Parent = dim })
	UI.corner(B, 12)
	UI.stroke(B, Color3.fromRGB(18, 10, 34), 2, 0)
	local function close()
		dim:Destroy()
		if S then
			S.dlg = nil
		end
	end
	UI.text({ Text = "がめんに映すもの", TextSize = 17, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 10), ZIndex = 52, Parent = B })
	UI.text({ Text = "Roblox にアップロードした画像（デカール）か動画の ID を入れてね", TextSize = 11, TextColor3 = UI.C.lav, TextWrapped = true, Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 34), ZIndex = 52, Parent = B })
	local tabs = {}
	local function paint()
		for k, b in tabs do
			b.BackgroundColor3 = if k == kind then Color3.fromRGB(90, 200, 120) else Color3.fromRGB(70, 64, 92)
		end
	end
	for n, t in { { "i", "画像" }, { "v", "動画" } } do
		local b = UI.button({ Text = t[2], TextSize = 14, Size = UDim2.fromOffset(90, 28), Position = UDim2.new(0.5, if n == 1 then -95 else 5, 0, 66), ZIndex = 52, Parent = B }, function()
			kind = t[1]
			paint()
		end)
		tabs[t[1]] = b
	end
	paint()
	local box = Instance.new("TextBox")
	box.PlaceholderText = "ID（数字）"
	box.Text = string.sub(cur, 2)
	box.ClearTextOnFocus = false
	box.Font = Enum.Font.GothamBold
	box.TextSize = 18
	box.TextColor3 = Color3.fromRGB(30, 30, 40)
	box.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
	box.BackgroundColor3 = Color3.new(1, 1, 1)
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Size = UDim2.fromOffset(300, 38)
	box.Position = UDim2.new(0.5, 0, 0, 102)
	box.ZIndex = 52
	box.Parent = B
	UI.corner(box, 8)
	local function apply(val: string?)
		local before = v[6]
		v[6] = val
		refreshObjs()
		task.spawn(function()
			if not save() then
				v[6] = before
				refreshObjs()
				S.ctx.toast("保存できませんでした")
			end
		end)
		close()
	end
	UI.btn(B, { text = "映す", kind = "green", ts = 15, size = UDim2.fromOffset(100, 36), anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, -110, 0, 158) }, function()
		local id = string.match(box.Text, "%d+")
		if not id or #id < 4 or #id > 20 then
			S.ctx.toast("ID（数字）を入れてね")
			return
		end
		apply(kind .. id)
	end).ZIndex = 52
	UI.btn(B, { text = "もとにもどす", kind = "gray", ts = 13, size = UDim2.fromOffset(100, 36), anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, 158) }, function()
		apply(nil)
	end).ZIndex = 52
	UI.btn(B, { text = "とじる", kind = "gold", ts = 13, size = UDim2.fromOffset(100, 36), anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 110, 0, 158) }, close).ZIndex = 52
end
-- テレビのチャンネル（C.TV_CH の番号。0＝いつもの色の番組）。send＝同じ部屋の人へ
local function setCh(i: number, ch: number, send: boolean)
	S.ch = S.ch or {}
	S.ch[i] = ch
	refreshObjs()
	if send and S.sync then
		S.sync:FireServer({ fx = i, ch = ch })
	end
end
local function updateAct()
	if not S.actBox then
		return
	end
	local me = S.me
	local key, label, target = nil, nil, nil
	-- ピアノからはなれたら鍵盤をしまう
	if S.pianoI and (S.edit or me.seat or nearUse() ~= S.pianoI) then
		closePiano()
	end
	if S.edit then
		key = nil
	elseif me.seat then
		key = nil -- 立つのは歩くか床をタップ（ボタンは出さない）
	else
		target = nearUse()
		if target == "door" then
			key, label = "door", "へやを出る"
		elseif target then
			local v = S.lay.it[target]
			local c = C.ITEMS[v[1]]
			if c.act == "toggle" then
				local tl = c.tl or { "つける", "けす" }
				label = if v[5] ~= false then tl[2] else tl[1]
			elseif c.act == "use" then
				label = c.use
			elseif c.act == "pet" then
				label = if S.pet and S.pet.bed == target then "ペットをおこす" else "ペットをねかせる"
			elseif c.lid and v[5] ~= false then
				label = if S.visit then nil else "ふたをあける"
			else
				label = c.actN or ACT_N[c.act]
			end
			key = label and (tostring(target) .. label)
		end
	end
	S.actI = target
	-- ボタンの一覧 { 名前, 押したとき }
	local btns = {}
	if label then
		table.insert(btns, { label, function()
			if S.actI == "door" then
				M.close()
			elseif S.actI then
				useItem(S.actI)
			end
		end })
	end
	-- トイレ：ふたが開いていれば「ふたをしめる」も
	local lv = target and target ~= "door" and S.lay.it[target]
	local lc = lv and C.ITEMS[lv[1]]
	if lc and lc.lid and lv[5] == false and not S.visit then
		table.insert(btns, { "ふたをしめる", function()
			local v = S.lay.it[target]
			if v then
				v[5] = true
				refreshObjs()
				Audio.sfx("click")
				if S.sync then
					S.sync:FireServer({ fx = target, on = true })
				end
			end
		end })
	end
	-- 画面のあるテレビ：ついていればチャンネルをかえる
	local tv = target and target ~= "door" and S.lay.it[target]
	local tc = tv and C.ITEMS[tv[1]]
	if tc and tc.fx and tc.fx.screen and tv[5] ~= false and #C.TV_CH > 0 and not S.visit then
		table.insert(btns, { "チャンネル", function()
			setCh(target, ((S.ch and S.ch[target] or 0) + 1) % (#C.TV_CH + 1), true)
		end })
	end
	-- 画面に映す画像・動画を自分で決める（部屋の主だけ）
	if tc and tc.fx and tc.fx.screen and not S.visit then
		table.insert(btns, { "がめん", function()
			screenDlg(target)
		end })
	end
	-- 手に持っているのみもの
	if me.hold and not me.drinkT and not S.edit then
		table.insert(btns, { "のむ", function()
			S.me.drinkT = 1.2
			Audio.sfx("click")
		end })
	end
	local names = {}
	for _, bt in btns do
		table.insert(names, bt[1])
	end
	key = if #btns > 0 then tostring(target) .. table.concat(names, "/") else nil
	if key == S.actK and (key ~= nil or #S.actBox:GetChildren() == 0) then
		return
	end
	S.actK = key
	for _, ch in S.actBox:GetChildren() do
		ch:Destroy()
	end
	if #btns == 0 then
		return
	end
	local row = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), ZIndex = 12, Parent = S.actBox })
	local ll = Instance.new("UIListLayout")
	ll.FillDirection = Enum.FillDirection.Horizontal
	ll.Padding = UDim.new(0, 6)
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Parent = row
	for n, bt in btns do
		mkActBtn(row, n, bt[1], bt[2])
	end
	UI.pop(S.actBox)
end
-- 小さく控えめに：うす暗い半透明の札に白い文字
mkActBtn = function(row, n: number, label: string, fn)
	local b = Instance.new("TextButton")
	b.LayoutOrder = n
	b.Text = label
	b.Font = UI.FONT
	b.TextSize = 12
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = false
	b.BackgroundColor3 = Color3.fromRGB(12, 10, 20)
	b.BackgroundTransparency = 0.45
	b.AutomaticSize = Enum.AutomaticSize.X
	b.Size = UDim2.fromOffset(0, 24)
	b.ZIndex = 12
	b.Parent = row
	UI.corner(b, 12)
	UI.pad(b, 10, 0)
	b.Activated:Connect(function()
		if not S or S.edit then
			return
		end
		UI.click()
		fn()
		if S then
			S.actK = nil
		end
	end)
end

-- 近づいたボタンを、使う家具（すわっている時・ドアの時は自分）の上に出す
local function placeAct()
	local box = S.actBox
	if not box or not S.room then
		return
	end
	if #box:GetChildren() == 0 then
		box.Visible = false
		return
	end
	local me = S.me
	local top
	local v = S.actI and S.actI ~= "door" and not me.seat and S.lay.it[S.actI]
	if v then
		local c = C.ITEMS[v[1]]
		local oh = 40
		for _, ob in S.objs or {} do
			if ob.kind == "f" and ob.i == S.actI then
				oh = ob.h
			end
		end
		local b = floorPt(v[2] + c.fw / 2, v[3] + c.fd)
		top = Vector2.new(b.X, b.Y - oh)
	else
		local b = floorPt(me.x, me.y)
		top = Vector2.new(b.X, b.Y - 100)
	end
	local ra, sc = S.room.AbsolutePosition, S.scale
	local ba = S.bar.AbsolutePosition
	local vs = S.gui.AbsoluteSize
	local x = math.clamp(ra.X + top.X * sc - ba.X, 56, vs.X - 56)
	local y = math.clamp(ra.Y + top.Y * sc - ba.Y - 4, 96, vs.Y - 8)
	box.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
	box.Visible = true
end

local function step(dt: number)
	if not S then
		return
	end
	if S.ctx.scene() ~= "town" then
		M.close(true)
		return
	end
	-- 着替えた（部屋のクローゼットから服屋を開いたときなど）：自分の絵を新しい見た目に。同じ部屋の人にも知らせる
	S.avT = (S.avT or 0) + dt
	if S.avT > 0.5 and S.ctx.myAv then
		S.avT = 0
		local nav = S.ctx.myAv()
		local me = S.me
		if nav and me and me.av and nav ~= me.av then
			me.av = nav
			me.pose, me.img2f = nil, nil
			if S.sync then
				S.sync:FireServer("reav")
			end
		end
	end
	layout()
	fxTick(dt)
	-- のんでいる（1回 1.2 秒。3回でなくなる）
	local me0 = S.me
	if me0 and me0.drinkT then
		me0.drinkT -= dt
		me0.drink = true
		if me0.drinkT <= 0 then
			me0.drinkT, me0.drink = nil, false
			me0.sips = (me0.sips or 1) - 1
			if me0.sips <= 0 then
				me0.hold = nil
				S.ctx.toast("ごちそうさま")
			end
			S.actK = nil
		end
	end
	if S.edit then
		if S.drag and S.dragMove and S.dragP then
			S.dragMove = false
			moveSel(toRoom(S.dragP))
		end
		placePop()
	end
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
	-- 座っているとき：左右だけなら向きを変える（立たない）。上下に入れると立って歩く
	if me.seat and me.seat.act == "sit" and kv.Magnitude > 0 and math.abs(kv.X) >= math.abs(kv.Y) then
		me.flip = kv.X < 0
		me.moving = false
		kv = Vector2.zero
	end
	if kv.Magnitude > 0 then
		standUp()
		me.tx, me.ty, me.use, me.exit = nil, nil, nil, nil
		local q = Vector2.new(me.x, me.y) + kv.Unit * SPEED * spd * dt
		me.flip = kv.X < 0 or (kv.X == 0 and me.flip) -- flip＝左向き（街と同じ）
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
				me.flip = v.X < 0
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
	placeAv(me, dt)
	-- 同じ部屋のほかの人：受け取った場所へなめらかに
	for _, o in S.others or {} do
		if o.root then
			local d = Vector2.new(o.tx - o.x, o.ty - o.y)
			local st = SPEED * 1.3 * dt
			if d.Magnitude > 120 then
				o.x, o.y = o.tx, o.ty
			elseif d.Magnitude > st then
				o.x += d.Unit.X * st
				o.y += d.Unit.Y * st
				o.moving = true
			else
				o.x, o.y = o.tx, o.ty
				o.moving = o.mv == true
			end
			placeAv(o, dt)
		end
	end
	-- ペット：ついてくる／ペットベッドで寝る
	local pet = S.pet
	if pet and pet.root then
		pet.root.Visible = not petHidden()
	end
	if pet and pet.img and not petHidden() then
		local tgt
		if pet.bed and S.lay.it[pet.bed] and S.lay.it[pet.bed][1] == "petbed" then
			local v = S.lay.it[pet.bed]
			local c = C.ITEMS.petbed
			tgt = Vector2.new(v[2] + c.fw / 2, v[3] + c.fd - 8)
		else
			pet.bed = nil
			tgt = Vector2.new(me.x + (if me.flip then 34 else -34), math.max(2, me.y - 8)) -- 主人の後ろ（少し奥。大きいモンスターでも自分がかくれない）
		end
		local p = Vector2.new(pet.x, pet.y)
		local v = tgt - p
		local m = v.Magnitude
		local far = if pet.bed then 1.5 else 26
		if m > far then
			local st = math.min(m, (if m > 120 then 200 else 100) * dt)
			p += v.Unit * st
			if math.abs(v.X) > 1 then
				pet.flip = v.X < 0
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
		-- ついてくるときは、いつも自分より奥に描く
		pet.root.ZIndex = if pet.sleep then 100 + math.floor(pet.y + 9) else math.min(100 + math.floor(pet.y), 99 + math.floor(me.y))
		pet.zz.Visible = pet.sleep == true
		-- 寝ているときは、ゆっくり息をする（少しつぶれる）
		local k = if pet.sleep then 1 + math.sin(os.clock() * 2.4) * 0.03 else 1
		pet.img.Size = UDim2.fromOffset(pet.w, pet.h * k)
	end
	updateAct()
	placeAct()
	sendPos(dt)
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
	-- ペットをタップ：かくすか聞く
	local pet = S.pet
	if pet and pet.img and not petHidden() and not S.visit then
		local b = floorPt(pet.x, pet.y)
		if math.abs(rp.X - b.X) * 2 < pet.w * 0.7 and rp.Y < b.Y + 4 and rp.Y > b.Y - pet.h * 0.9 then
			S.ctx.confirm("ペットをかくしますか？", "部屋の中だけかくします（へやの設定でいつでも出せます）", "かくす", function()
				M.setPet(false)
			end)
			return
		end
	end
	local kind, i = hitItem(rp, true)
	if kind == "w" and i then
		local v = S.lay.wi[i]
		if C.ITEMS[v[1]] and C.ITEMS[v[1]].act == "clock" then
			bubble(wallPt(v[2], v[3] + 24), "いまは " .. os.date("%H:%M"))
			Audio.sfx("click")
		end
		return
	end
	-- 家具をタップ：使わずに、家具の前まで歩くだけ（着くとボタンが出る。使うのはボタンで）
	if kind == "f" and i then
		local v = S.lay.it[i]
		if me.seat and me.seat.i == i then
			standUp()
			return
		end
		standUp()
		local f = frontOf(v)
		me.tx, me.ty = math.clamp(f.X, 8, size().w - 8), math.clamp(f.Y, 4, size().d - 3)
		me.use, me.exit = nil, nil
		return
	end
	standUp()
	local Z = size()
	local x, y = rp.X - SIDE, rp.Y - fy0()
	-- 出口のマット
	if y > Z.d - 8 and math.abs(x - Z.w / 2) < C.DOOR / 2 + 8 then
		me.tx, me.ty = Z.w / 2, Z.d - 6 -- 出るのは「へやを出る」ボタンで
		me.use, me.exit = nil, nil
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

moveSel = function(rp: Vector2)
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
			S.dragMoved = true
			refreshObjs()
		end
	else
		local v = S.lay.wi[d.i]
		local x, y = C.wsnap(v[1], rp.X - SIDE - d.off.X, TOP + C.WALL_H - rp.Y - d.off.Y, Z.w)
		if x ~= v[2] or y ~= v[3] then
			v[2], v[3] = x, y
			S.dragMoved = true
			refreshObjs()
		end
	end
end

-- もどす（1手前）のための記録
local function cloneLay(l)
	local it, wi = {}, {}
	for _, v in l.it do
		table.insert(it, table.clone(v))
	end
	for _, v in l.wi do
		table.insert(wi, table.clone(v))
	end
	return { it = it, wi = wi }
end
local function pushHist()
	S.hist = S.hist or {}
	table.insert(S.hist, cloneLay(S.lay))
	if #S.hist > 40 then
		table.remove(S.hist, 1)
	end
end

local function pressEdit(rp: Vector2, input: InputObject)
	local kind, i = hitItem(rp, false)
	if not kind or not i then
		-- 何もない所：選ぶのをやめて、ドラッグで画面を動かす
		local had = S.sel ~= nil
		S.sel = nil
		S.drag = nil
		S.pan = { input = input, p0 = Vector2.new(input.Position.X, input.Position.Y), c0 = Vector2.new(S.camX or 0, S.camY or 0) }
		refreshObjs()
		if had then
			M.drawBar()
		end
		return
	end
	pushHist()
	S.dragMoved = false
	S.drawer = false -- 家具を動かすときは引き出しをしまって部屋を広く見せる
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
local function findSpot(k: string, tx: number?, ty: number?): (number?, number?)
	local Z = size()
	tx = tx or Z.w / 2
	ty = ty or Z.d / 2
	local c = C.ITEMS[k]
	if c.wall then
		local s = C.WSIZE[k]
		local best, bd = nil, math.huge
		for y = s[2] / 2, C.WALL_H - s[2] / 2, C.WCELL * 2 do
			for x = s[1] / 2, Z.w - s[1] / 2, C.WCELL * 2 do
				local x2, y2 = C.wsnap(k, x, y, Z.w)
				local e = { k, x2, y2 }
				if C.wfits(e, S.lay.wi, Z.w) then
					local dd = math.abs(x2 - tx) + math.abs(y2 - C.WALL_H * 0.6) * 2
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
				local dd = math.abs(x + c.fw / 2 - tx) + math.abs(y + c.fd / 2 - ty)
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
	-- いま見ている所のまん中の近く
	local x0, y0, x1, y1 = viewRect()
	local cp = toRoom(Vector2.new((x0 + x1) / 2, (y0 + y1) / 2))
	local x, y = findSpot(k, cp.X - SIDE, cp.Y - fy0())
	if not x then
		S.ctx.toast("置ける場所がありません")
		return
	end
	pushHist()
	if C.ITEMS[k].wall then
		table.insert(S.lay.wi, { k, x, y })
		S.sel = { kind = "w", i = #S.lay.wi }
	else
		table.insert(S.lay.it, { k, x, y, false, true })
		S.sel = { kind = "f", i = #S.lay.it }
	end
	S.drawer = false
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

save = function(): boolean
	if S.visit or sameLay(S.lay, copyLay()) then
		return true
	end
	local res = S.ctx.act("home", "save", { S.lay })
	return res ~= nil and res.ok == true
end

-- 選んだ家具の上に出す操作ボタン（反転・しまう・OK）の場所を毎フレーム合わせる
placePop = function()
	local pop = S.pop
	local sel = S.sel
	if not pop then
		return
	end
	local v = sel and (if sel.kind == "f" then S.lay.it[sel.i] else S.lay.wi[sel.i])
	if not v or S.drag then
		pop.Visible = false
		return
	end
	local top, bot
	if sel.kind == "f" then
		local c = C.ITEMS[v[1]]
		local o
		for _, ob in S.objs do
			if ob.kind == "f" and ob.i == sel.i then
				o = ob
			end
		end
		local b = floorPt(v[2] + c.fw / 2, v[3] + c.fd)
		top, bot = Vector2.new(b.X, b.Y - (if o then o.h else 40)), b
	else
		local s = C.WSIZE[v[1]]
		local p = wallPt(v[2], v[3])
		top, bot = Vector2.new(p.X, p.Y - s[2] / 2), Vector2.new(p.X, p.Y + s[2] / 2)
	end
	local ra, sc = S.room.AbsolutePosition, S.scale
	local x0, y0, x1, y1 = viewRect()
	local w, h = pop.AbsoluteSize.X, pop.AbsoluteSize.Y
	local x = ra.X + top.X * sc
	local y = ra.Y + top.Y * sc - 8 - h
	if y < y0 + 4 then
		y = ra.Y + bot.Y * sc + 8 -- 上に入らないときは下に
	end
	x = math.clamp(x - w / 2, x0 + 6, x1 - w - 6)
	y = math.clamp(y, y0 + 4, y1 - h - 4)
	pop.Position = UDim2.fromOffset(x, y)
	pop.Visible = true
end

-- 模様替えの操作ボタン：白い線のアイコン（Icon/ed_*）＋小さい文字。平らで角の丸いボタン
local ED_COL = { green = Color3.fromRGB(64, 178, 96), red = Color3.fromRGB(214, 72, 72), sub = Color3.fromRGB(70, 82, 150), gray = Color3.fromRGB(62, 60, 82) }
local function ibtn(parent: Instance, ic: string, label: string?, col: string, w: number, h: number, fn, dis: boolean?)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = not dis
	b.BorderSizePixel = 0
	b.BackgroundColor3 = ED_COL[if dis then "gray" else col] or ED_COL.sub
	b.Size = UDim2.fromOffset(w, h)
	b.ZIndex = 21
	b.Parent = parent
	UI.corner(b, if label then 8 else 999)
	local isz = if label then math.min(22, h - 18) else math.floor(h * 0.58)
	local im = Sprite.new("Icon/" .. ic)
	im.ResampleMode = Enum.ResamplerMode.Default
	im.AnchorPoint = Vector2.new(0.5, 0.5)
	im.Size = UDim2.fromOffset(isz, isz)
	im.Position = if label then UDim2.new(0.5, 0, 0, 3 + isz / 2) else UDim2.fromScale(0.5, 0.5)
	im.ImageTransparency = if dis then 0.6 else 0
	im.ZIndex = 22
	im.Parent = b
	if label then
		local t = UI.text({ Text = label, TextSize = 10, TextColor3 = if dis then Color3.fromRGB(150, 146, 170) else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -2, 0, 12), ZIndex = 22, Parent = b })
		t.TextStrokeTransparency = 1
	end
	if fn and not dis then
		b.Activated:Connect(function()
			UI.pop(b)
			UI.click()
			fn()
		end)
	end
	return b
end

local DRAWER_TABS = C.CATS -- { キー, 名前, 短い名前 }
local function tabOf(k: string): string
	local c = C.ITEMS[k]
	return c.cat or (if c.crane then "plush" elseif c.wall then "wall" else "deco")
end

function M.drawBar()
	if not S then
		return
	end
	local bar = clearBar()
	S.pop, S.actBox, S.actK, S.edUI = nil, nil, nil, nil
	local insX = 14
	pcall(function()
		local r = game:GetService("GuiService").TopbarInset
		if r and r.Min.X > 0 then
			insX = r.Min.X + 8
		end
	end)
	if UIS.TouchEnabled then
		insX = math.max(insX, 236) -- スマホの左上（Roblox のボタン）にかからないように
	end
	if not S.edit then
		-- ふだん：左上に木の看板（部屋の名前・いいね）、右上にスタンプ・出る、右下に丸いアイコンのボタン
		local likes = if S.visit then S.visit.likes else (home().likes or 0)
		local plate = UI.frame({ BackgroundColor3 = Color3.fromRGB(138, 88, 46), Position = UDim2.fromOffset(insX, 8), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 11, Parent = bar })
		UI.corner(plate, 6)
		UI.stroke(plate, Color3.fromRGB(58, 34, 14), 2, 0)
		local pg = Instance.new("UIGradient")
		pg.Color = ColorSequence.new(Color3.fromRGB(255, 236, 200), Color3.fromRGB(196, 150, 110))
		pg.Rotation = 90
		pg.Parent = plate
		local pp = Instance.new("UIPadding")
		pp.PaddingLeft = UDim.new(0, 10)
		pp.PaddingRight = UDim.new(0, 10)
		pp.Parent = plate
		local pl = Instance.new("UIListLayout")
		pl.FillDirection = Enum.FillDirection.Horizontal
		pl.VerticalAlignment = Enum.VerticalAlignment.Center
		pl.Padding = UDim.new(0, 6)
		pl.SortOrder = Enum.SortOrder.LayoutOrder
		pl.Parent = plate
		local nm = UI.text({ Text = (if S.visit then S.visit.n else (S.ctx.name or "")) .. " のへや", TextSize = 14, TextColor3 = Color3.fromRGB(255, 248, 230), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 1, ZIndex = 12, Parent = plate })
		UI.stroke(nm, Color3.fromRGB(58, 34, 14), 2, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		local hi = Sprite.new("Icon/room_heart")
		hi.Size = UDim2.fromOffset(18, 16)
		hi.LayoutOrder = 2
		hi.ZIndex = 12
		hi.Parent = plate
		local lk = UI.text({ Text = tostring(likes), TextSize = 14, TextColor3 = Color3.fromRGB(255, 248, 230), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 20), LayoutOrder = 3, ZIndex = 12, Parent = plate })
		UI.stroke(lk, Color3.fromRGB(58, 34, 14), 2, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		-- 丸いアイコンのボタン（下に小さく名前）
		local function iconBtn(icon: string, label: string, pos: UDim2, fn: () -> (), dim: boolean?): GuiObject
			local b = Instance.new("TextButton")
			b.Text = ""
			b.AutoButtonColor = false
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = pos
			b.Size = UDim2.fromOffset(42, 42)
			b.BackgroundColor3 = if dim then Color3.fromRGB(150, 140, 130) else Color3.fromRGB(255, 244, 222)
			b.ZIndex = 11
			b.Parent = bar
			UI.corner(b, 999)
			UI.stroke(b, Color3.fromRGB(58, 34, 14), 2, 0)
			local im = Sprite.new(icon)
			im.ScaleType = Enum.ScaleType.Fit
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Position = UDim2.fromScale(0.5, 0.5)
			im.Size = UDim2.fromOffset(28, 28)
			im.ZIndex = 12
			im.Parent = b
			local t = UI.text({ Text = label, TextSize = 10, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.fromOffset(70, 14), ZIndex = 12, Parent = b })
			UI.stroke(t, Color3.fromRGB(30, 20, 10), 2, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			b.Activated:Connect(function()
				UI.pop(b)
				fn()
			end)
			return b
		end
		iconBtn("Icon/door", "出る", UDim2.new(1, -10, 0, 6), function()
			M.close()
		end)
		iconBtn("Icon/talk", "スタンプ", UDim2.new(1, -60, 0, 6), function()
			if S.ctx.stamp then
				S.ctx.stamp()
			end
		end)
		-- おへやめぐり：部屋の中から、ほかの人の部屋・自分の部屋へそのまま移動
		iconBtn("Icon/menu_room", "おへやめぐり", UDim2.new(1, -110, 0, 6), function()
			local Lounge = require(script.Parent.Lounge)
			local me = game:GetService("Players").LocalPlayer.UserId
			Lounge.visitList(S.ctx, {
				cur = if S.visit then S.visit.u else me,
				home = if S.visit then function()
					M.hop(nil, nil)
				end else nil,
				go = function(u, n)
					M.hop(u, n)
				end,
			})
		end)
		-- 近づくと家具の上に出るボタン（すわる・ねる・つける…）。場所は毎フレーム placeAct
		S.actBox = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(96, 40), Visible = false, ZIndex = 12, Parent = bar })
		if S.visit then
			local v = S.visit
			iconBtn("Icon/room_heart", if v.liked then "いいね済み" else "いいね", UDim2.new(1, -12, 1, -62), function()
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
			end, v.liked)
			return
		end
		iconBtn("Icon/room_gear", "へやの設定", UDim2.new(1, -12, 1, -62), function()
			M.style()
		end)
		iconBtn("Icon/room_sofa", "家具屋", UDim2.new(1, -62, 1, -62), function()
			M.shop()
		end)
		iconBtn("Icon/room_roller", "模様替え", UDim2.new(1, -112, 1, -62), function()
			M.editMode(true)
		end)
		return
	end
	------------------------------------------------------------------
	-- 模様替え
	local nh = S.hist and #S.hist or 0
	-- 表示の大きさ：縦いっぱい → 全体 → 拡大 → 縦いっぱい
	local ZNEXT = { fill = "fit", fit = "near", near = "fill" }
	local ZNAME = { fill = "縦いっぱい", fit = "全体", near = "拡大" }
	local zLabel = ZNAME[ZNEXT[S.ez or "fill"]]
	local function onZoom()
		S.ez = ZNEXT[S.ez or "fill"]
		S.camX = nil
		M.drawBar()
	end
	local function onUndo()
		if not S.hist or #S.hist == 0 then
			return
		end
		S.lay = table.remove(S.hist)
		S.sel = nil
		drawItems()
		M.drawBar()
	end
	local function onCancel()
		S.lay = copyLay()
		S.base = copyLay()
		S.sel = nil
		drawItems()
		M.editMode(false)
	end
	local function onSave()
		if invalidCount() > 0 then
			S.ctx.toast("赤い家具が置けない場所にあります")
			return
		end
		if save() then
			S.lay = copyLay()
			S.base = copyLay()
			drawItems()
			S.ctx.toast("保存しました")
			M.editMode(false)
		end
	end
	local function cards(sf: ScrollingFrame, cw: number)
		local any = false
		for n, k in C.ALL do
			local cnt = spare(k)
			if cnt > 0 and tabOf(k) == S.dtab then
				any = true
				local cell = UI.card(sf, { order = n, art = function(f)
					local w, h = dispSize(k)
					local sc = math.min((cw - 10) / w, 36 / h, 1.4)
					local im = Sprite.new("Home/" .. k)
					im.ResampleMode = Enum.ResamplerMode.Default
					im.AnchorPoint = Vector2.new(0.5, 0.5)
					im.Position = UDim2.fromScale(0.5, 0.5)
					im.Size = UDim2.fromOffset(w * sc, h * sc)
					im.Parent = f
				end, artH = 40, name = C.ITEMS[k].n, badge = "×" .. cnt, bcol = UI.C.ok }, function()
					putOut(k)
				end)
				cell.Size = UDim2.fromOffset(cw, 70)
			end
		end
		if not any then
			UI.text({ Text = "しまってある家具はありません\n（家具屋で買えます）", TextSize = 13, TextColor3 = UI.C.lav, TextWrapped = true, Size = UDim2.new(1, -8, 0, 60), Parent = sf })
		end
	end
	S.dtab = S.dtab or "seat"
	local function tabCount(t: string): number
		local cnt = 0
		for _, k in C.ALL do
			if tabOf(k) == t then
				cnt += math.max(0, spare(k))
			end
		end
		return cnt
	end
	if sideMode() then
		-- 横長の画面：右に縦の板（ボタン・タブ・持ち物）。部屋は左に縦いっぱい
		local pn = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 12, 28), BackgroundTransparency = 0.04, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, PANEL_W, 1, 0), ZIndex = 10, Parent = bar })
		UI.stroke(pn, Color3.fromRGB(70, 56, 110), 2, 0)
		S.edUI = { pn }
		-- 上：保存・やめる・もどす・大きさ（アイコンのボタンを1列に）
		local row = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 44), ZIndex = 11, Parent = pn })
		UI.hlist(row, 5)
		local iw = math.floor((PANEL_W - 16 - 15) / 4)
		ibtn(row, "ed_save", "保存", "green", iw, 44, onSave).LayoutOrder = 1
		ibtn(row, "ed_close", "やめる", "gray", iw, 44, onCancel).LayoutOrder = 2
		ibtn(row, "ed_undo", "もどす", "sub", iw, 44, onUndo, nh == 0).LayoutOrder = 3
		ibtn(row, "ed_zoom", zLabel, "sub", iw, 44, onZoom).LayoutOrder = 4
		local tw = math.floor((PANEL_W - 16 - 3 * 4) / 4)
		for n, t in DRAWER_TABS do
			local cnt = tabCount(t[1])
			local col, rw = (n - 1) % 4, (n - 1) // 4
			local on = S.dtab == t[1]
			local tb = Instance.new("TextButton")
			tb.Text = t[3]
			tb.Font = Enum.Font.GothamBold
			tb.TextSize = if #t[3] > 12 then 9 else 11
			tb.TextColor3 = if on then Color3.fromRGB(40, 28, 8) elseif cnt > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(140, 136, 160)
			tb.BackgroundColor3 = if on then Color3.fromRGB(255, 200, 80) elseif cnt > 0 then Color3.fromRGB(56, 62, 120) else Color3.fromRGB(40, 38, 58)
			tb.BorderSizePixel = 0
			tb.Size = UDim2.fromOffset(tw, 24)
			tb.Position = UDim2.fromOffset(8 + col * (tw + 4), 60 + rw * 28)
			tb.ZIndex = 11
			tb.Parent = pn
			UI.corner(tb, 6)
			tb.Activated:Connect(function()
				UI.click()
				S.dtab = t[1]
				M.drawBar()
			end)
		end
		local sfY = 60 + math.ceil(#DRAWER_TABS / 4) * 28 + 4 -- タブの段の下から
		local sf = Instance.new("ScrollingFrame")
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.Position = UDim2.fromOffset(8, sfY)
		sf.Size = UDim2.new(1, -12, 1, -sfY - 6)
		sf.ScrollingDirection = Enum.ScrollingDirection.Y
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.CanvasSize = UDim2.new()
		sf.ScrollBarThickness = 4
		sf.ZIndex = 11
		sf.Parent = pn
		local cw = math.floor((PANEL_W - 30) / 3)
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(cw, 70)
		gl.CellPadding = UDim2.fromOffset(6, 6)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = sf
		cards(sf, cw)
		-- 操作のヒント（部屋の下）
		if not S.sel then
			UI.text({ Text = "家具をドラッグで動かす／タップで反転・しまう", TextSize = 12, TextColor3 = UI.C.lav, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0, (S.gui.AbsoluteSize.X - PANEL_W) / 2, 1, -4), Size = UDim2.fromOffset(360, 18), ZIndex = 11, Parent = bar }).TextStrokeTransparency = 0.3
		end
	else
		local tb = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.25, Size = UDim2.new(1, 0, 0, EDIT_TOP), ZIndex = 10, Parent = bar })
		UI.text({ Text = "模様替え", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(insX, 0), Size = UDim2.fromOffset(100, EDIT_TOP), ZIndex = 11, Parent = tb })
		local right = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(0, 42), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 11, Parent = tb })
		local hl = UI.hlist(right, 6)
		hl.HorizontalAlignment = Enum.HorizontalAlignment.Right
		local nh = S.hist and #S.hist or 0
		ibtn(right, "ed_zoom", zLabel, "sub", 52, 42, onZoom).LayoutOrder = 1
		ibtn(right, "ed_undo", "もどす", "sub", 52, 42, onUndo, nh == 0).LayoutOrder = 2
		ibtn(right, "ed_close", "やめる", "gray", 52, 42, onCancel).LayoutOrder = 3
		ibtn(right, "ed_save", "保存", "green", 52, 42, onSave).LayoutOrder = 4
		S.edUI = { tb }
	end
	-- 選んだ家具の操作（家具のすぐ上に出る）
	local sel = S.sel
	local sv = sel and (if sel.kind == "f" then S.lay.it[sel.i] else S.lay.wi[sel.i])
	if sv then
		local pop = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.25, Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Visible = false, ZIndex = 20, Parent = bar })
		UI.corner(pop, 999)
		UI.pad(pop, 4, 4)
		UI.hlist(pop, 6, true)
		if sel.kind == "f" then
			ibtn(pop, "ed_flip", nil, "sub", 32, 32, function()
				pushHist()
				sv[4] = not sv[4]
				refreshObjs()
				M.drawBar()
			end).LayoutOrder = 1
		end
		ibtn(pop, "ed_store", nil, "red", 32, 32, function()
			pushHist()
			if sel.kind == "f" then
				table.remove(S.lay.it, sel.i)
			else
				table.remove(S.lay.wi, sel.i)
			end
			S.sel = nil
			drawItems()
			M.drawBar()
		end).LayoutOrder = 2
		ibtn(pop, "ed_ok", nil, "green", 32, 32, function()
			S.sel = nil
			refreshObjs()
			M.drawBar()
		end).LayoutOrder = 3
		table.insert(S.edUI, pop)
		S.pop = pop
	end
	if sideMode() then
		return
	end
	-- 下の引き出し（持ち物）
	local dh = editBot()
	local dr = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, dh), ZIndex = 10, Parent = bar })
	table.insert(S.edUI, dr)
	local tabsRow = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 0, 36), ZIndex = 11, Parent = dr })
	UI.hlist(tabsRow, 6)
	S.dtab = S.dtab or "seat"
	for n, t in DRAWER_TABS do
		local cnt = 0
		for _, k in C.ALL do
			if tabOf(k) == t[1] then
				cnt += math.max(0, spare(k))
			end
		end
		UI.btn(tabsRow, { text = t[3] .. " " .. cnt, kind = if S.drawer and S.dtab == t[1] then "gold" elseif cnt > 0 then "sub" else "gray", ts = 11, size = UDim2.fromOffset(if #t[3] > 12 then 84 else 66, 34), order = n }, function()
			if S.drawer and S.dtab == t[1] then
				S.drawer = false
			else
				S.drawer, S.dtab = true, t[1]
			end
			M.drawBar()
		end).ZIndex = 12
	end
	if S.drawer then
		UI.btn(tabsRow, { text = "とじる", kind = "gray", ts = 13, size = UDim2.fromOffset(70, 34), order = 9 }, function()
			S.drawer = false
			M.drawBar()
		end).ZIndex = 12
		local sf = Instance.new("ScrollingFrame")
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.Position = UDim2.fromOffset(8, 44)
		sf.Size = UDim2.new(1, -16, 1, -48)
		sf.ScrollingDirection = Enum.ScrollingDirection.X
		sf.AutomaticCanvasSize = Enum.AutomaticSize.X
		sf.CanvasSize = UDim2.new()
		sf.ScrollBarThickness = 4
		sf.ZIndex = 11
		sf.Parent = dr
		UI.hlist(sf, 8)
		local any = false
		for n, k in C.ALL do
			local cnt = spare(k)
			if cnt > 0 and tabOf(k) == S.dtab then
				any = true
				local cell = UI.card(sf, { order = n, art = function(f)
					local w, h = dispSize(k)
					local sc = math.min(64 / w, 46 / h, 1.4)
					local im = Sprite.new("Home/" .. k)
					im.ResampleMode = Enum.ResamplerMode.Default
					im.AnchorPoint = Vector2.new(0.5, 0.5)
					im.Position = UDim2.fromScale(0.5, 0.5)
					im.Size = UDim2.fromOffset(w * sc, h * sc)
					im.Parent = f
				end, artH = 52, name = C.ITEMS[k].n, badge = "×" .. cnt, bcol = UI.C.ok }, function()
					putOut(k)
				end)
				cell.Size = UDim2.fromOffset(92, 84)
			end
		end
		if not any then
			UI.text({ Text = "しまってある家具はありません（家具屋で買えます）", TextSize = 13, TextColor3 = UI.C.lav, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 80), Parent = sf })
		end
	elseif not sv then
		UI.text({ Text = "家具をドラッグで動かす　何もない所をドラッグで画面を動かす", TextSize = 12, TextColor3 = UI.C.lav, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -dh - 4), Size = UDim2.new(1, 0, 0, 18), ZIndex = 11, Parent = bar })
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
		S.hist = {}
		S.drawer = true
		S.ez = "fill"
	end
	S.edit = on
	S.sel = nil
	S.camX = nil
	if S.pad then
		S.pad.Visible = not on
	end
	-- 家具の番号が変わるので、ペットベッド・座っている所は忘れる
	S.me.seat = nil
	if S.pet then
		S.pet.bed = nil
	end
	S.drag, S.pan = nil, nil
	if S.grid then
		S.grid.Visible = on
	end
	refreshObjs()
	M.drawBar()
end

--------------------------------------------------------------------------------
-- 家具屋
function M.shop(tab: string?)
	local ctx = S.ctx
	tab = tab or S.shopTab or "seat"
	S.shopTab = tab
	local _, body = ctx.open("家具屋", 640, 420)
	local tabs = {}
	for _, t in C.CATS do
		if t[1] ~= "plush" then
			table.insert(tabs, { t[1], t[3] }) -- タブが多いので短い名前
		end
	end
	UI.tabs(body, tabs, tab, function(k)
		M.shop(k)
	end)
	local area = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), Parent = body })
	local sf = UI.scroll(area, UDim2.fromScale(1, 1))
	UI.grid(sf, 5, 118, 6)
	for n, k in C.ORDER do
		local c = C.ITEMS[k]
		if tabOf(k) ~= tab then
			continue
		end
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
		end, artH = 60, name = c.n, foot = if c.gem then { "gem", c.gem } else { "coin", c.price }, badge = if have > 0 then "×" .. have else nil, bcol = UI.C.ok }, function()
			if have >= C.MAX_OWN then
				ctx.toast("これ以上は持てません")
				return
			end
			ctx.confirm("家具を買いますか？", c.n .. (if c.wall then "（壁にかける）" else "") .. " ×1", "購入する", function()
				local res = ctx.act("home", "buy", { k, 1 })
				if res and res.ok and S then
					ctx.toast(c.n .. " を買いました（模様替えで置けます）")
					M.shop(tab)
				end
			end, { price = if c.gem then { "gem", c.gem } else { "coin", c.price } })
		end)
	end
end

-- 部屋の中でペットを出す（on）・かくす。保存される
function M.setPet(on: boolean)
	if not S or S.visit then
		return
	end
	local res = S.ctx.act("home", "pet", { on })
	if res and res.ok and S then
		if S.pet and not on then
			S.pet.bed, S.pet.sleep = nil, false
		end
		S.ctx.toast(if on then "ペットを出しました" else "ペットをかくしました（へやの設定で出せます）")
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
	-- ペットを出す・かくす（どのタブでも右上に見える）
	local hidP = petHidden()
	UI.btn(body, { text = if hidP then "ペットを出す" else "ペットをかくす", kind = if hidP then "gold" else "sub", ts = 13, size = UDim2.fromOffset(130, 28), pos = UDim2.new(1, 0, 0, -1), anchor = Vector2.new(1, 0) }, function()
		M.setPet(hidP)
		M.style(tab)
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
--------------------------------------------------------------------------------
-- 開く・閉じる
-- visitUid＝友だちの部屋を見学（見るだけ・いいねできる）。なし＝自分の部屋
-- 移動中の画面（部屋の絵ができるまで、うしろの街やレイドの絵を見せない）
local function loadingCover(txt: string)
	local g = Instance.new("ScreenGui")
	g.Name = "RoomLoading"
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None
	g.ResetOnSpawn = false
	g.DisplayOrder = 6
	g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local f = Instance.new("TextButton")
	f.Text = ""
	f.AutoButtonColor = false
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromRGB(20, 16, 26)
	f.Size = UDim2.fromScale(1, 1)
	f.Parent = g
	-- 館の廊下の絵（画面いっぱいに、はみ出す所は切る）
	local bgi = Sprite.new("HallBg/bg")
	bgi.ResampleMode = Enum.ResamplerMode.Default
	local vs = g.AbsoluteSize
	local sc = math.max(vs.X / 1024, vs.Y / 576, 0.1)
	bgi.AnchorPoint = Vector2.new(0.5, 0.5)
	bgi.Position = UDim2.fromScale(0.5, 0.5)
	bgi.Size = UDim2.fromOffset(1024 * sc, 576 * sc)
	bgi.Parent = f
	local band = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 54), ZIndex = 2, Parent = f })
	local t = UI.text({ Text = txt, TextSize = 20, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 0, 30), ZIndex = 3, Parent = f })
	local dots = 0
	task.spawn(function()
		while g.Parent do
			dots = dots % 3 + 1
			t.Text = txt .. string.rep(".", dots)
			task.wait(0.35)
		end
	end)
	return function()
		if not g.Parent then
			return
		end
		local TS = game:GetService("TweenService")
		TS:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TS:Create(bgi, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		TS:Create(band, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TS:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.32, function()
			g:Destroy()
		end)
	end
end

function M.open(ctx, visitUid: number?, visitName: string?)
	if S then
		return
	end
	S = { ctx = ctx, opening = true, scale = 1 }
	local done = loadingCover(if visitUid then (if visitName then visitName .. "さんのお家に移動中" else "お友だちのお家に移動中") else "マイルームに移動中")
	local res = if visitUid then ctx.act("home", "visit", visitUid) else ctx.act("home", "in")
	if not res or not res.ok then
		S = nil
		done()
		return
	end
	if visitUid then
		local h = res.h or {}
		h.it = h.it or {}
		h.wi = h.wi or {}
		S.visit = { u = visitUid, h = h, n = res.n or "?", liked = res.liked == true, likes = tonumber(h.likes) or 0 }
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
	S.others = {}
	for _, inf in res.mates or {} do
		addOther(inf)
	end
	drawRoom()
	M.drawBar()
	ctx.townHud.Visible = false
	task.delay(0.25, done) -- 部屋の絵が出てから、移動中の画面を消す
	Audio.bgm(home().bgm or "town")
	-- タップ（背景のボタンが部屋の下にもあるので、ここで部屋の座標に直す）
	S.conns = {}
	-- 同じ部屋の人の出入り・場所・模様替え
	local sync = RS:WaitForChild("Remotes"):FindFirstChild("RoomSync")
	if sync then
		S.sync = sync
		table.insert(S.conns, sync.OnClientEvent:Connect(function(kind, a, b)
			if not S or not S.others then
				return
			end
			if kind == "join" then
				local o = addOther(a)
				if o and S.ents then
					buildAv(o)
				end
				S.syncK = nil -- 入ってきた人に自分の場所を送りなおす
			elseif kind == "pos" then
				local o = S.others[a]
				if o then
					applySt(o, b)
				end
			elseif kind == "fx" and type(b) == "table" and not S.edit then
				-- 同じ部屋の人が家電を使った・つけた／消した
				local i = tonumber(b.i)
				local v = i and S.lay.it[i]
				local c = v and C.ITEMS[v[1]]
				if c and c.act == "piano" and tonumber(b.note) then
					local k = tonumber(b.note) :: number
					local Lounge = require(script.Parent.Lounge)
					if k >= 1 and k <= Lounge.NOTES then
						Lounge.playNote(k)
						pianoNote(i, k)
					end
				elseif c and c.act == "toggle" and tonumber(b.ch) then
					setCh(i, tonumber(b.ch) :: number, false)
				elseif c and (c.act == "toggle" or c.lid) and type(b.on) == "boolean" then
					v[5] = b.on
					refreshObjs()
				elseif c and c.act == "use" then
					useFx(i)
				end
			elseif kind == "leave" then
				local o = S.others[a]
				if o and o.root then
					o.root:Destroy()
				end
				S.others[a] = nil
			elseif kind == "lay" and S.visit and type(a) == "table" then
				-- 部屋の主が模様替えした
				a.it, a.wi = a.it or {}, a.wi or {}
				S.visit.h = a
				S.visit.likes = tonumber(a.likes) or S.visit.likes
				S.me.seat = nil
				S.lay = copyLay()
				S.base = copyLay()
				drawRoom()
				M.drawBar()
			end
		end))
	end
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	local function press(input: InputObject, onPad: boolean)
		if not S or not isPress(input) then
			return
		end
		local sp = Vector2.new(input.Position.X, input.Position.Y)
		local rp = toRoom(sp)
		if S.edit then
			-- 模様替えの板・ボタンの上（ボタンのふちなど）を押したときは、部屋の操作にしない（ボタンが反応しない原因になる）
			for _, g in S.edUI or {} do
				if g.Parent and g.Visible then
					local a, z = g.AbsolutePosition, g.AbsoluteSize
					if sp.X >= a.X - 4 and sp.X <= a.X + z.X + 4 and sp.Y >= a.Y - 4 and sp.Y <= a.Y + z.Y + 4 then
						return
					end
				end
			end
			pressEdit(rp, input)
			S.dragP = sp
			return
		end
		-- 画面の左側（スティックの場所）をさわった：壁の時計いがいはスティック（街と同じ）
		if onPad and input.UserInputType == Enum.UserInputType.Touch and not S.joyIn and hitItem(rp, true) ~= "w" then
			S.joyIn, S.joyO, S.joyV = input, sp, Vector2.zero
			S.joy.Position = UDim2.fromOffset(sp.X, sp.Y)
			S.knob.Position = UDim2.fromScale(0.5, 0.5)
			S.joy.Visible = true
			return
		end
		if S.joyIn then
			return
		end
		if tapPlay(rp) then
			S.hold, S.holdP, S.holdT = input, sp, 0
		end
	end
	table.insert(S.conns, bg.InputBegan:Connect(function(input)
		press(input, false)
	end))
	-- 左側のスティック用の板（部屋より上。家具の絵などにさえぎられないように）
	local pad = Instance.new("TextButton")
	pad.Text = ""
	pad.AutoButtonColor = false
	pad.BackgroundTransparency = 1
	pad.Size = UDim2.new(0.45, 0, 1, 0)
	pad.ZIndex = 9
	pad.Parent = gui
	S.pad = pad
	table.insert(S.conns, pad.InputBegan:Connect(function(input)
		press(input, true)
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
		local p = Vector2.new(input.Position.X, input.Position.Y)
		local mouse = input.UserInputType == Enum.UserInputType.MouseMovement
		if S.joyIn and input == S.joyIn then
			local d = p - S.joyO
			if d.Magnitude > 50 then
				d = d.Unit * 50
			end
			S.joyV = d / 50
			S.knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
			return
		end
		if S.hold and (input == S.hold or (mouse and S.hold.UserInputType == Enum.UserInputType.MouseButton1)) then
			S.holdP = p
		end
		local d = S.drag
		if d and (input == d.input or (mouse and d.input.UserInputType == Enum.UserInputType.MouseButton1)) then
			S.dragP = p
			moveSel(toRoom(p))
		end
		local pn = S.pan
		if pn and (input == pn.input or (mouse and pn.input.UserInputType == Enum.UserInputType.MouseButton1)) then
			local c = pn.c0 + (p - pn.p0)
			S.camX, S.camY = c.X, c.Y
		end
	end))
	table.insert(S.conns, UIS.InputEnded:Connect(function(input)
		if not S then
			return
		end
		local mouseUp = input.UserInputType == Enum.UserInputType.MouseButton1
		if S.joyIn and input == S.joyIn then
			S.joyIn, S.joyV = nil, nil
			S.joy.Visible = false
		end
		if S.hold and (input == S.hold or mouseUp) then
			S.hold = nil
		end
		if S.pan and (input == S.pan.input or mouseUp) then
			S.pan = nil
		end
		local d = S.drag
		if d and (input == d.input or mouseUp) then
			S.drag, S.dragP = nil, nil
			-- 動かさなかった（タップだけ）ときは記録を消す
			if not S.dragMoved and S.hist and #S.hist > 0 then
				table.remove(S.hist)
			end
			refreshObjs()
			M.drawBar()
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
-- 部屋から部屋へ（街にもどらずに）。uid＝nil なら自分の部屋
function M.hop(uid: number?, name: string?)
	if not S or S.closing then
		return
	end
	local ctx = S.ctx
	local done = loadingCover(if uid then (if name then name .. "さんのお家に移動中" else "お友だちのお家に移動中") else "マイルームに移動中")
	if not S.visit then
		if S.edit and invalidCount() > 0 then
			S.lay = copyLay()
		end
		pcall(save)
	end
	M.close(true)
	M.open(ctx, uid, name)
	if not S then
		ctx.act("home", "out") -- 入れなかったときは街（ラウンジ）へ
	end
	task.delay(0.3, done)
end

function M.close(noAct: boolean?)
	if not S or S.closing then
		return
	end
	S.closing = true
	closePiano()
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

-- スタンプ・チャットの吹き出し（部屋の中にいる人なら、その人の頭の上に出して true）
function M.bubble(uid: number, text: string, stamp: boolean?, si: number?): boolean
	if not S or not S.me or not S.me.root then
		return false
	end
	local ent = if uid == game:GetService("Players").LocalPlayer.UserId then S.me else (S.others and S.others[uid])
	if not ent or not ent.root or not ent.root.Parent then
		return false
	end
	if ent.bub then
		ent.bub:Destroy()
	end
	local obj
	local sk = if si then "Stamp/stamp_" .. si else nil
	if sk and Sprite.content(sk) then
		local im = Sprite.new(sk)
		im.ScaleType = Enum.ScaleType.Fit
		im.ResampleMode = Enum.ResamplerMode.Default
		im.AnchorPoint = Vector2.new(0.5, 1)
		im.Size = UDim2.fromOffset(60, 60)
		im.Position = UDim2.fromOffset(0, -82)
		im.ZIndex = 20
		im.Parent = ent.root
		obj = im
	else
		local b = UI.text({ Text = text, TextSize = if stamp then 12 else 11, TextWrapped = true, TextColor3 = Color3.fromRGB(40, 30, 60), BackgroundTransparency = 0, BackgroundColor3 = if stamp then Color3.fromRGB(255, 244, 200) else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, -84), ZIndex = 20, Parent = ent.root })
		UI.noStroke(b)
		local ts = game:GetService("TextService"):GetTextSize(text, b.TextSize, b.Font, Vector2.new(140, 1000))
		b.Size = UDim2.fromOffset(math.ceil(ts.X) + 14, math.min(math.ceil(ts.Y) + 8, 160))
		UI.corner(b, 7)
		UI.stroke(b, if stamp then UI.C.gold else Color3.fromRGB(150, 140, 190), 1.5, 0)
		UI.pad(b, 6, 3)
		obj = b
	end
	UI.pop(obj)
	ent.bub = obj
	task.delay(if stamp then 3.5 else 5, function()
		if obj.Parent then
			obj:Destroy()
		end
	end)
	return true
end

function M.isOpen(): boolean
	return S ~= nil
end

return M
