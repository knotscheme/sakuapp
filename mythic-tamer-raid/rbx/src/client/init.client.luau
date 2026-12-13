-- クライアントの入口：絵を出す・タップで動く・HUD・バトルの操作
-- 結果はぜんぶサーバーが決める。ここは見せるだけ
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monsters = require(Shared.Config.Monsters)
local Skills = require(Shared.Config.Skills)
local G = require(Shared.Config.Game)
local F = require(Shared.Formulas)
local Fountain = require(Shared.Config.Fountain)
local MQ = require(Shared.Config.MainQuest)
local mqName, mqFill, mqNum, mqRew, mqCard -- 街のメインクエストの札
-- mqChips・mqIdx は RV に（ローカルの数の上限）
local Dungeons = require(Shared.Config.Dungeons)
local Story = require(Shared.Config.Story)
-- レイドのもの（ローカル変数の数の上限 200 をこえないよう、1つの表にまとめる）
local TownMap = require(Shared.Config.TownMap)
local RV = { BEAT = 60 / 138, mqIdx = -1, extra = {}, R = require(Shared.Config.Raid), on = false, gate = { 1640, 330 }, viewH = 680, npc = { x = 1770, y = 400, n = "メダル商人ギル", av = "3,h3,2,f9,1,blazer,0,crown,cloak,beast" } } -- gate：レイドの門の足もと（サーバーの BLOCK と同じ）
local Bal = require(Shared.Config.Balance)
local Daily = require(Shared.Config.Daily)
local Sprite = require(script.Sprite)
-- アップロードした絵（アトラス）を先に読む。ダンジョンの地面は入るときに読む
Sprite.warm({ "Town", "Av", "Icon", "Fx", "Misc", "Mon", "Class" })
-- 技・WARNING・奥義カットインの絵は置きっぱなしにして、出したときに荒く見えないようにする
task.spawn(Sprite.keep, { "FxSheet", "Warn" })
local UI = require(script.UI)
local Panels = require(script.Panels)
local Fx = require(script.Fx)
local Audio = require(script.Audio)
local Hatch = require(script.Hatch)
local Tutorial = require(script.Tutorial)
local tutLayer: () -> Instance -- 下で入れる（チュートリアルのカードを出す場所）
UI.onClick = function()
	Audio.sfx("click")
end
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local R = {}
for _, n in { "Profile", "State", "Result", "Rooms", "Notice", "Move", "Focus", "Spell", "Ougi", "Item", "Switch", "ReturnTown", "Act", "Room", "Vote", "Dash", "Rank", "Afk", "Err", "TryFx", "Admin", "Rain", "Cont", "Pick", "Auto", "Talk" } do
	R[n] = Remotes:WaitForChild(n)
end
-- エラーはサーバーへ（同じものは1回だけ）
local reportErr
do
	local errSent = {}
	reportErr = function(msg, tr)
		msg = tostring(msg)
		if not errSent[msg] then
			errSent[msg] = true
			warn(msg)
			R.Err:FireServer(msg, tr or "")
		end
	end
end
game:GetService("ScriptContext").Error:Connect(reportErr)

local player = Players.LocalPlayer
local myId = player.UserId
local pgui = player:WaitForChild("PlayerGui")

-- いらない Roblox の標準 UI を消す（チャットは残す）
for _, t in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(t, false)
	end)
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local ELC = {}
for k, v in G.EL do
	ELC[k] = hex(v.c)
end

--------------------------------------------------------------------------------
-- 状態
local profile = nil
local profVer = 0
local timeOffset = 0
local resumeTried = false
local canSave = false
local rooms = nil
local scene = ""
local sceneKey = ""
local lastState = nil
local function now(): number
	return os.time() + timeOffset
end

--------------------------------------------------------------------------------
-- ワールド（地面とキャラ）。Map の中は「ワールドのピクセル」で置いて、UIScale で拡大する
local world = Instance.new("ScreenGui")
world.Name = "World"
world.IgnoreGuiInset = true
world.ScreenInsets = Enum.ScreenInsets.None
world.ResetOnSpawn = false
world.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
world.DisplayOrder = 0
world.Parent = pgui

local view = UI.frame({ Name = "View", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 20, 28), ClipsDescendants = true, Parent = world })
local map = UI.frame({ Name = "Map", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = view })
local mapScale = Instance.new("UIScale")
mapScale.Parent = map
local ground = UI.frame({ Name = "Ground", BackgroundTransparency = 1, ZIndex = 1, Parent = map })
-- オーラは地面の上・キャラの下（人やふきだしにかぶらないように）
local auraLayer = UI.frame({ Name = "Aura", BackgroundTransparency = 1, ZIndex = 2, Parent = map })
-- レイドの予兆（赤い範囲）：地面の上・キャラの下
RV.zoneLayer = UI.frame({ Name = "Zones", BackgroundTransparency = 1, ZIndex = 2, Parent = map })
local actorsLayer = UI.frame({ Name = "Actors", BackgroundTransparency = 1, ZIndex = 3, Parent = map })
local fxLayer = UI.frame({ Name = "Fx", BackgroundTransparency = 1, ZIndex = 4, Parent = map })
-- ふきだし：キャラやエフェクトより上（人にかぶって読めなくならないように）
local talkLayer = UI.frame({ Name = "Talk", BackgroundTransparency = 1, ZIndex = 5, Parent = map })
local cutLayer = UI.frame({ Name = "CutIn", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Parent = view })
Fx.init(fxLayer, cutLayer)
-- 画面のゆれ（試作の shake）
local shakeAmt, shakeT = 0, 0
local function shake(a: number, t: number)
	if a >= shakeAmt or shakeT <= 0 then
		shakeAmt, shakeT = a, t
	end
end
Fx.onShake = shake
Fx.onSfx = function(n)
	Audio.sfx(n, 0, 0.5)
end
local tint = UI.frame({ Name = "Tint", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = view })
local hit = Instance.new("TextButton")
hit.Name = "Hit"
hit.Text = ""
hit.BackgroundTransparency = 1
hit.AutoButtonColor = false
hit.Size = UDim2.fromScale(1, 1)
hit.ZIndex = 50
hit.Parent = view

local BOUNDS = {
	town = { x0 = -640, x1 = 1920, y0 = 0, y1 = 1080 }, -- x<0 は訓練場、x>1280 はレイドの門の広場、y>720 はストーリーの門の広場
	battle = { x0 = -768, x1 = 768, y0 = -512, y1 = 512 },
	raid = { x0 = -735, x1 = 735, y0 = -390, y1 = 290 }, -- レイド：たては全部見える（ボスの頭〜手前の床）
}
local VIEW_H = 380 -- 画面の縦に入るワールドのピクセル
local battleN = 1 -- バトルの人数（多いほどカメラを引く）
local viewH = VIEW_H
local cam = Vector2.new(640, 330)
local s = 1

local loading = UI.text({ Text = "", TextSize = 22, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 0.45), ZIndex = 60, Parent = view })

local function clearChildren(f: Instance)
	for _, c in f:GetChildren() do
		if not c:IsA("UIScale") then
			c:Destroy()
		end
	end
end

-- 拾えるもの（宝箱・プレゼント）の「キラン」：ときどき角で星が光る。絵が消えたら止まる
local function addGlint(l: GuiObject)
	local g = Sprite.new("Icon/glint")
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Size = UDim2.fromOffset(0, 0)
	g.ZIndex = l.ZIndex + 1
	g.Parent = l
	task.spawn(function()
		task.wait(math.random() * 1.5)
		while g.Parent and l.Parent do
			g.Position = UDim2.new(0.55 + math.random() * 0.3, 0, 0.1 + math.random() * 0.3, 0)
			g.Rotation = 0
			UI.tween(g, 0.18, { Size = UDim2.fromOffset(20, 20), Rotation = 45 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.wait(0.2)
			UI.tween(g, 0.28, { Size = UDim2.fromOffset(0, 0), Rotation = 90 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(1.2 + math.random() * 1.2)
		end
	end)
	return g
end

local chestImgs = {}
local giftImgs = {} -- クリスマスのプレゼント（[id] = 絵）
local GATE = { id = "gate", n = "ダンジョン入口", r = { 560, 20, 160, 150 } }
-- 街の人（試作の townNpcs と同じ）：お店は 建物 → 店員 → 看板。店員・看板をタップでお店が開く
local NPCN = { upgrade = "鍛冶屋のガンツ", bait = "餌屋のポポ", equip = "司書のミレイ", cloth = "仕立て屋のリリ", hair = "美容師のカミラ", clinic = "先生のノア", fusion = "錬金術師ゼノ", class = "館長オルド" }
local NPCIC = { upgrade = "hammer", bait = "bait_normal", equip = "book_novice", cloth = "shirt", hair = "scissor", clinic = "mirror", fusion = "swirl", class = "paw" }
local NPCAV = { upgrade = "3,h1,0,f2,1,fighter,0,none,none,novice", bait = "0,h2,7,f4,3,apprentice,0,flower,none,novice", equip = "4,h6,9,f5,2,wizard,0,witch,none,star", cloth = "1,h9,4,f6,4,maid,0,beret,none,novice", hair = "2,h5,11,f1,5,blazer,0,none,none,novice", clinic = "0,h3,1,f10,0,knight,0,none,none,sage", fusion = "5,h7,8,f7,2,ninja,0,horns,cloak,dark", class = "1,h4,6,f3,1,miko,0,crown,hero,beast" }
-- 噴水のまわりは2人まで。立っているだけで、タップするとランダムにしゃべる
local FOLK = {
	{ x = 778, y = 398, n = "ミナ", av = "4,h2,10,f6,5,apprentice,0,flower,none,novice" },
	{ x = 232, y = 430, n = "ソラ", av = "0,h1,5,f2,0,knight,0,feather,hero,novice" },
	{ x = 1050, y = 436, n = "ココ", av = "3,h9,0,f8,3,maid,0,none,none,novice" },
}
-- 野生のモンスター：草むらでじっとしている
local WILD = { { 150, 360, "slime_Grass" }, { 250, 352, "rabbit_Grass" }, { 1110, 376, "turtle_Water" }, { 548, 540, "mushroom_Grass" }, { 800, 586, "beetle_Fire" } }
-- 訓練場（街の左・x<0）のダミー：{ x, 足もとの y, 絵の番号（1 わら・2 よろい・3 丸太ゴーレム） }。石の台（中心 -340,440）の上
-- 顔ハメパネルの穴の後ろに立つ足もと（サーバーの PHOTO.slots と同じ。tools/photopanel_cut.py の穴の中心から。実機で顔の中心が穴の中心にくる高さ）
RV.PHOTO_SLOTS = { { 930, 921 }, { 987, 933 }, { 1042, 939 }, { 1107, 929 } }
local TRAIN_DUMMY = { { -415, 458, 1 }, { -340, 440, 3 }, { -265, 458, 2 } }
local TALK = { "10WAVEごとにボスが出るんだって。", "ボスを倒すとたまごが出るよ！", "深いWAVEのボスほど、いいたまごを落とすらしい。", "みんなでWAVEスキップにチェックすると、敵が早く出てくるよ。", "金のたまご、いつか孵してみたいなあ。", "噴水の水、きれいでしょ？", "餌の店の木の実、回復にべんりだよ。", "魔導書を変えると、モンスターがぐっと強くなるよ。", "クラスの館でクラスロールができるよ。英雄の心を宿すと、その力が使えるようになるよ。", "色ちがいのモンスターを見たことある？", "強化の鍛冶屋さん、腕はたしかだよ。", "モンスターはドラッグで編成を入れかえられるよ。", "ハードはきびしいけど、レアなたまごが出やすいんだ。", "服屋の新作、かわいかったなあ。" }
local townHits = {} -- { p = 立つ場所, lbl = ボタンの字, far = 届く距離, fn = function }（近くで「話す」ボタン）
local RANK_BOARD = { 722, 612 } -- ランキングボードの足もと（噴水の右下、下の道のそば）
local OPENERS -- お店を開く関数（下で入れる）
local function sign(x: number, y: number, txt: string)
	-- 木の看板（Misc/sign 42×46 を1.1倍）。足もとが (x, y)
	local K = 1.1
	local l = Sprite.new("Misc/sign")
	l.Size = UDim2.fromOffset(42 * K, 46 * K)
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Position = UDim2.fromOffset(x, y)
	l.ZIndex = 3
	l.Parent = ground
	UI.text({ Text = txt, TextSize = 7, TextColor3 = Color3.fromRGB(255, 246, 220), Size = UDim2.new(1, 0, 0, 10), Position = UDim2.fromOffset(0, 16 * K - 5), ZIndex = 4, Parent = l })
	return l
end
local function buildGround(sc: string, did: string?)
	clearChildren(ground)
	if RV.front then
		RV.front:Destroy()
		RV.front = nil
	end
	if RV.lum then
		RV.lum:Destroy()
		RV.lum = nil
	end
	if RV.gboard then
		RV.gboard:Destroy()
		RV.gboard = nil
	end
	if RV.photo then
		RV.photo:Destroy()
		RV.photo = nil
	end
	for _, f in RV.extra do
		f:Destroy()
	end
	RV.extra = {}
	chestImgs = {}
	RV.chpK = nil
	giftImgs = {}
	loading.Text = "読み込み中…"
	if sc == "town" then
		-- 街の絵は 2560×1080：左の 640（x=-640〜0）が訓練場、右の 640（x=1280〜1920）がレイドの門の広場、下の 360（y=720〜1080）がストーリーの門の広場（tools/extend_town.py）
		for j = 0, 2 do
			for i = 0, 3 do
				local l = Sprite.new("Town/town_" .. i .. "_" .. j)
				l.Size = UDim2.fromOffset(640, 360)
				l.Position = UDim2.fromOffset((i - 1) * 640, j * 360)
				l.Parent = ground
				task.wait()
			end
		end
		-- お店：店員の頭の上にお店のアイコン、すぐ右に看板（「ショップ」は「店」）
		townHits = {}
		for _, f in G.FAC do
			local x, y = f.r[1] + 112, f.r[2] + 170
			local bub = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(x, y - 82), ZIndex = 6, Parent = ground })
			UI.corner(bub, 5)
			UI.stroke(bub, Color3.fromRGB(6, 8, 15), 2, 0)
			local ic = Sprite.new("Icon/" .. NPCIC[f.id])
			ic.Size = UDim2.fromOffset(16, 16)
			ic.AnchorPoint = Vector2.new(0.5, 0.5)
			ic.Position = UDim2.fromScale(0.5, 0.5)
			ic.ZIndex = 7
			ic.Parent = bub
			game:GetService("TweenService"):Create(bub, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(x, y - 86) }):Play()
			UI.text({ Text = NPCN[f.id], TextSize = 8, Size = UDim2.fromOffset(100, 10), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, y + 2), ZIndex = 6, Parent = ground })
			sign(x + 46, y + 2, (string.gsub(f.n, "ショップ", "店")))
			local id = f.id
			table.insert(townHits, { p = Vector2.new(x, y), lbl = "話す", who = NPCN[f.id], ic = "Icon/" .. NPCIC[f.id], my = -104, fn = function() OPENERS[id]() end })
		end
		sign(700, 200, "ダンジョン入口")
		sign(-60, 232, "訓練場")
		sign(1425, 232, "レイドの門") -- 門（左はし x≈1490）と街灯のすぐ左
		sign(700, 760, "ストーリーの門")
		-- ストーリーの門（下の広場のまん中。絵の足もと x=640, y=1045）。門の下に立つと「入る」。札に「ストーリー」
		do
			-- 門の絵は地面に置き（床の石だたみの上をキャラが歩ける）、柱と上のアーチだけを切り出してキャラの層に重ねる：
			-- 柱は足もと（1040）で、アーチは柱の奥（975）で重ねる＝柱のうしろ・門の奥にいるときだけ隠れる。街を出るとき RV.extra と一緒に消える
			local GX, GY = 640, 1045
			local ok, _, gw, gh = pcall(Sprite.content, "Misc/storygate")
			if ok and gw and gw > 0 then
				local l = Sprite.new("Misc/storygate")
				l.Size = UDim2.fromOffset(gw, gh)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(GX, GY)
				l.ZIndex = 3
				l.Parent = ground
				local x0, y0 = GX - gw / 2, GY - gh
				-- 絵の中の四角（x, y, w, h）を切り出してキャラの層へ（tools の storygate.png 260×241 で、左の柱 0〜80・右の柱 184〜260・アーチ 0〜100）
				local function part(rx: number, ry: number, rw: number, rh: number, z: number)
					local f = UI.frame({ Name = "StoryGatePart", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromOffset(rw, rh), Position = UDim2.fromOffset(x0 + rx, y0 + ry), ZIndex = z, Parent = actorsLayer })
					local c = Sprite.new("Misc/storygate")
					c.Size = UDim2.fromOffset(gw, gh)
					c.Position = UDim2.fromOffset(-rx, -ry)
					c.Parent = f
					table.insert(RV.extra, f)
					return f
				end
				part(0, 0, 80, 218, 2000 + 1014) -- 柱の根もと（絵の y≈210＝ワールド 1014）より手前に立つ人は柱の前に出る
				part(184, 0, gw - 184, 218, 2000 + 1014)
				local arch = part(0, 0, gw, 100, 2000 + 975)
				UI.text({ Text = "ストーリー", TextSize = 10, TextColor3 = Color3.fromRGB(255, 236, 190), Size = UDim2.fromOffset(100, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(GX - x0, 881 - y0), ZIndex = 2, Parent = arch })
			end
			table.insert(townHits, { p = Vector2.new(640, 1000), lbl = "入る", who = "ストーリーの門", ic = "Icon/book_grass", my = -60, far = 110, fn = function()
				Panels.story()
			end })
		end
		-- 門の左：案内役の妖精ルミナ（話すと、次のステージを教えてストーリーを開く）
		do
			local LX, LY = 455, 1030
			local holder = UI.frame({ Name = "Lumina", BackgroundTransparency = 1, ZIndex = 2000 + LY, Parent = actorsLayer })
			RV.lum = holder
			local ok, _, lw, lh = pcall(Sprite.content, "Icon/lumina_big")
			if ok and lw and lw > 0 then
				local k = 70 / lh
				local l = Sprite.new("Icon/lumina_big")
				l.Size = UDim2.fromOffset(lw * k, 70)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(LX, LY)
				l.Parent = holder
				game:GetService("TweenService"):Create(l, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(LX, LY - 5) }):Play()
			end
			local bub = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(LX, LY - 82), ZIndex = 6, Parent = ground })
			UI.corner(bub, 5)
			UI.stroke(bub, Color3.fromRGB(6, 8, 15), 2, 0)
			local bic = Sprite.new("Icon/book_grass")
			bic.Size = UDim2.fromOffset(16, 16)
			bic.AnchorPoint = Vector2.new(0.5, 0.5)
			bic.Position = UDim2.fromScale(0.5, 0.5)
			bic.ZIndex = 7
			bic.Parent = bub
			game:GetService("TweenService"):Create(bub, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(LX, LY - 86) }):Play()
			UI.text({ Text = "妖精ルミナ", TextSize = 8, Size = UDim2.fromOffset(100, 10), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(LX, LY + 2), ZIndex = 6, Parent = ground })
			-- 次に遊ぶステージ（開いていて ★0 の最初）。なければ ★3 になっていない最初
			local function stOf()
				return ((profile and profile.story) or {}).st or {}
			end
			local function nextStage(): (string?, string?)
				local st = stOf()
				local firstNot3 = nil
				for ch, C in Story.CH do
					for i, sd in C.st do
						local key = Story.key(ch, i)
						local open_ = if i == 1 then ch == 1 or (st[Story.key(ch - 1, #Story.CH[ch - 1].st)] or 0) > 0 else (st[Story.key(ch, i - 1)] or 0) > 0
						if open_ and (st[key] or 0) == 0 then
							return key, sd.n
						end
						if open_ and (st[key] or 0) < 3 and not firstNot3 then
							firstNot3 = { key, sd.n }
						end
					end
				end
				if firstNot3 then
					return firstNot3[1], firstNot3[2]
				end
				return nil, nil
			end
			local say = nil
			table.insert(townHits, { p = Vector2.new(LX, LY), lbl = "話す", who = "妖精ルミナ", ic = "Icon/book_grass", my = -104, fn = function()
				local key, nm = nextStage()
				local st = stOf()
				local txt = if key and (st[key] or 0) == 0 then "次は " .. key .. "「" .. nm .. "」だよ！いっしょに行こう！"
					elseif key then key .. "「" .. nm .. "」で ★3 をねらってみない？"
					else "ぜんぶ ★3！すごいよ、テイマーさん！"
				if say then
					say:Destroy()
				end
				local b = UI.text({ Text = txt, TextSize = 9, TextWrapped = true, TextColor3 = Color3.fromRGB(42, 36, 64), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(150, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(LX, LY - 76), ZIndex = 8, Parent = talkLayer })
				UI.pad(b, 6, 4)
				UI.corner(b, 5)
				UI.stroke(b, Color3.fromRGB(6, 8, 15), 2, 0)
				UI.pop(b)
				say = b
				task.delay(1.2, function()
					if b.Parent then
						Panels.story()
					end
				end)
				task.delay(3.8, function()
					if b.Parent then
						b:Destroy()
					end
				end)
			end })
			-- （★の合計の立て札は、何の数字か伝わらないので置かない。★はストーリー画面で見られる）
		end
		-- 雪合戦（門の左の空き地）：中にいると「雪玉を投げる」。近くのほかの人をねらう（サーバーの SNOW と同じ広さ）
		do
			local SNOW = { -430, 770, 480, 1050 }
			table.insert(townHits, { p = Vector2.new((SNOW[1] + SNOW[3]) / 2, (SNOW[2] + SNOW[4]) / 2), lbl = "雪玉を投げる", who = "雪合戦", ic = "Misc/snowball", my = -150, zone = SNOW, quiet = true, hold = true, fn = function()
				local pw = RV.holdPow()
				RV.holdT = nil
				RV.snowAct(pw)
			end })
			-- 広場の看板
			sign(-180, 790, "雪合戦")
			sign(268, 790, "雪合戦")
		end
		-- 顔ハメパネル（門の右の広場）：前で「顔を入れる」と、空いている穴の後ろに立つ（キャラの層で足もとの y で重ねる＝顔だけ見える）。穴の後ろで「撮影」
		do
			local PX, PY = 1015, 985 -- サーバーの PHOTO と同じ
			local SLOTS = RV.PHOTO_SLOTS
			if RV.photo then
				RV.photo:Destroy()
			end
			local hold = UI.frame({ Name = "PhotoPanel", BackgroundTransparency = 1, ZIndex = 2000 + PY, Parent = actorsLayer })
			RV.photo = hold
			local ok, _, pw, ph = pcall(Sprite.content, "Misc/photopanel")
			if ok and pw and pw > 0 then
				local l = Sprite.new("Misc/photopanel")
				l.Size = UDim2.fromOffset(pw, ph)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(PX, PY)
				l.Parent = hold
			end
			-- 「撮影」は穴にぴったり入っているときだけ（far 5）。自分で裏へ歩いたときは「顔を入れる」で穴に合わせる
			table.insert(townHits, { p = Vector2.new(PX, PY + 26), lbl = "顔を入れる", who = "顔ハメパネル", ic = "Icon/talk", my = -60, far = 160, fn = function()
				RV.photoAct("join")
			end })
			for _, sl in SLOTS do
				table.insert(townHits, { p = Vector2.new(sl[1], sl[2]), lbl = "撮影", who = "顔ハメパネル", ic = "Icon/talk", my = 100, far = 5, fn = function()
					RV.photoAct("snap")
				end })
			end
		end
		-- 館（顔ハメパネルの右）：ドアの前で「入る」とマイルーム（client/Home.luau）
		do
			local HC = require(Shared.Config.Home)
			local MS = HC.MANSION
			if RV.mansion then
				RV.mansion:Destroy()
			end
			local oldNote = actorsLayer:FindFirstChild("MansionNote")
			if oldNote then
				oldNote:Destroy()
			end
			local ok, _, mw, mh = pcall(Sprite.content, "Misc/mansion")
			if ok and mw and mw > 0 then
				local l = Sprite.new("Misc/mansion")
				l.Name = "Mansion"
				l.Size = UDim2.fromOffset(mw, mh)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(MS.x, MS.y)
				l.ZIndex = 2000 + MS.z
				l.Parent = actorsLayer
				RV.mansion = l
			end
			sign(MS.door[1] + 120, MS.y + 18, "マイルーム")
			table.insert(townHits, { p = Vector2.new(MS.door[1], MS.door[2]), lbl = "入る", who = "マイルームの館", ic = "Icon/talk", my = -70, far = 90, fn = function()
				-- 館のドア → ラウンジ（client/Lounge.luau）。部屋へはラウンジのエレベーターから
				task.spawn(function()
					local ok, res = pcall(function()
						return R.Act:InvokeServer("home", "lobby")
					end)
					if ok and res and res.err then
						RV.homeCtx().toast(res.err)
					end
				end)
			end })
			-- ラウンジ（街の右の外）
			RV.Lounge = RV.Lounge or require(script.Lounge)
			local lc = RV.homeCtx()
			lc.ground, lc.actors, lc.hits = ground, actorsLayer, townHits
			lc.invoke = function(...)
				return R.Act:InvokeServer(...)
			end
			lc.openHome = function()
				RV.Home = RV.Home or require(script.Home)
				RV.Home.open(RV.homeCtx())
			end
			lc.visitHome = function(uid, name)
				RV.Home = RV.Home or require(script.Home)
				RV.Home.open(RV.homeCtx(), uid, name)
			end
			RV.Lounge.build(lc)
		end
		-- レイドの門（絵の足もとが RV.gate）。前に立つと「入る」
		do
			local ok, _, gw, gh = pcall(Sprite.content, "Misc/raidgate")
			if ok and gw and gw > 0 then
				local l = Sprite.new("Misc/raidgate")
				l.Size = UDim2.fromOffset(gw, gh)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(RV.gate[1], RV.gate[2])
				l.ZIndex = 3
				l.Parent = ground
			end
			UI.text({ Text = "レイド", TextSize = 9, TextColor3 = UI.C.gold, Size = UDim2.fromOffset(100, 12), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(RV.gate[1] - 40, RV.gate[2] + 2), ZIndex = 6, Parent = ground })
			table.insert(townHits, { p = Vector2.new(RV.gate[1] - 40, RV.gate[2] - 10), lbl = "入る", who = "レイドの門", ic = "Icon/sword", my = -60, far = 120, fn = function()
				Panels.raid()
			end })
			-- 門の右下：メダル交換所の店員（お店の店員と同じ：頭の上にアイコン、名前、右に看板）
			local N = RV.npc
			local bub = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(N.x, N.y - 82), ZIndex = 6, Parent = ground })
			UI.corner(bub, 5)
			UI.stroke(bub, Color3.fromRGB(6, 8, 15), 2, 0)
			local mic = Sprite.new("Icon/medal_raid")
			mic.Size = UDim2.fromOffset(16, 16)
			mic.AnchorPoint = Vector2.new(0.5, 0.5)
			mic.Position = UDim2.fromScale(0.5, 0.5)
			mic.ZIndex = 7
			mic.Parent = bub
			game:GetService("TweenService"):Create(bub, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(N.x, N.y - 86) }):Play()
			UI.text({ Text = N.n, TextSize = 8, Size = UDim2.fromOffset(100, 10), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(N.x, N.y + 2), ZIndex = 6, Parent = ground })
			sign(N.x + 46, N.y + 2, "メダル交換所")
			table.insert(townHits, { p = Vector2.new(N.x, N.y), lbl = "話す", who = N.n, ic = "Icon/medal_raid", my = -104, fn = function()
				Panels.raidShop()
			end })
		end
		-- ランキングボード（噴水の右下・道のそば）。タップでランキング
		do
			local bx, by = RANK_BOARD[1], RANK_BOARD[2]
			local ok, _, bw, bh = pcall(Sprite.content, "Misc/rankboard")
			if ok and bw and bw > 0 then
				local l = Sprite.new("Misc/rankboard")
				l.Size = UDim2.fromOffset(bw, bh)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(bx, by)
				l.ZIndex = 3
				l.Parent = ground
			else
				local l = sign(bx, by, "ランキング")
				l.Size = UDim2.fromOffset(42 * 1.5, 46 * 1.5)
			end
			local bub = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 220, 90), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(bx, by - 92), ZIndex = 6, Parent = ground })
			UI.corner(bub, 5)
			UI.stroke(bub, Color3.fromRGB(6, 8, 15), 2, 0)
			local tr = Sprite.new("Icon/trophy")
			tr.Size = UDim2.fromOffset(16, 16)
			tr.AnchorPoint = Vector2.new(0.5, 0.5)
			tr.Position = UDim2.fromScale(0.5, 0.5)
			tr.ZIndex = 7
			tr.Parent = bub
			game:GetService("TweenService"):Create(bub, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(bx, by - 96) }):Play()
			UI.text({ Text = "ランキング", TextSize = 8, Size = UDim2.fromOffset(100, 10), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(bx, by + 2), ZIndex = 6, Parent = ground })
			table.insert(townHits, { p = Vector2.new(bx, by), lbl = "見る", who = "ランキング", ic = "Icon/trophy", my = -124, fn = function() Panels.rank() end })
		end
		-- 噴水ルーレット（噴水のまわりで「回す」）
		table.insert(townHits, { p = Vector2.new(640, 418), lbl = "回す", who = "噴水ルーレット", ic = "Icon/coin", my = -70, far = 118, fn = function() Panels.fountain() end })
		table.insert(townHits, { p = Vector2.new(GATE.r[1] + GATE.r[3] / 2, GATE.r[2] + GATE.r[4] + 10), lbl = "入る", who = "ダンジョン", ic = "Icon/sword", my = -50, far = 100, fn = function() OPENERS.gate() end })
		-- 住人：名前と、タップでしゃべるふきだし
		-- ガチャの看板（噴水の左。前は住人のハルがいた場所）：開催中のガチャのバナーを順に映す。タップでガチャ
		do
			local Shop = require(Shared.Config.Shop)
			local bx, by = 420, 410 -- サーバーの BLOCK（ガチャの看板）と同じ
			-- 看板はキャラの層に置いて、足もとの y で重ねる（キャラは 2000+y）＝看板より奥に立つと後ろに隠れる。街を出るとき RV.gboard と一緒に消える
			if RV.gboard then
				RV.gboard:Destroy()
			end
			local hold = UI.frame({ Name = "GachaBoard", BackgroundTransparency = 1, ZIndex = 2000 + by, Parent = actorsLayer })
			RV.gboard = hold
			-- 枠の絵（Misc/gachaboard）があれば、その中の画面（GBS＝絵の中の x, y, w, h）にバナーを映す。なければ仮の枠
			local GBS = { 10, 28, 130, 70 } -- tools/gachaboard_cut.py の出力
			local ok, _, bw, bh = pcall(Sprite.content, "Misc/gachaboard")
			local K = 0.62
			local scr
			if ok and bw and bw > 0 and GBS[3] > 0 then
				local l = Sprite.new("Misc/gachaboard")
				l.Size = UDim2.fromOffset(bw * K, bh * K)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(bx, by)
				l.ZIndex = 3
				l.Parent = hold
				-- 画面は枠のうしろ（同じ階層で ZIndex を下に）に置く。上にかかるリボンが手前に見える
				local x0, y0 = bx - bw * K / 2, by - bh * K
				scr = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), ClipsDescendants = true, Size = UDim2.fromOffset(GBS[3] * K + 2, GBS[4] * K + 2), Position = UDim2.fromOffset(x0 + GBS[1] * K - 1, y0 + GBS[2] * K - 1), ZIndex = 2, Parent = hold })
			else
				scr = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(80, 44), Position = UDim2.fromOffset(bx, by - 20), ZIndex = 3, Parent = hold })
				UI.stroke(scr, Color3.fromRGB(92, 56, 26), 2, 0)
			end
			-- バナー1枚：ガチャ画面と同じ絵（Panels.gachaArt）を大きめに描いて縮める＋名前
			local REFW = 580
			local sw, sh = scr.Size.X.Offset, scr.Size.Y.Offset
			local pages = {}
			for _, k in Shop.ORDER do
				local GC = Shop.GACHAS[k]
				if GC then
					local pg = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = scr })
					local art = Panels.gachaArt(pg, GC, REFW, REFW * sh / sw)
					local us = Instance.new("UIScale")
					us.Scale = sw / REFW
					us.Parent = art
					local t = UI.text({ Text = GC.name, TextSize = 7, TextColor3 = Color3.fromRGB(255, 226, 120), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -4, 0, 9), Position = UDim2.fromOffset(3, 2), ZIndex = 6, Parent = pg })
					t.TextStrokeTransparency = 0.2
					pg.Visible = #pages == 0
					table.insert(pages, { pg = pg, k = k })
				end
			end
			local cur = 1
			-- 4秒ごとに次のガチャへ（横にすべって切りかわる）
			if #pages > 1 then
				task.spawn(function()
					while scr.Parent do
						task.wait(4)
						if not scr.Parent then
							break
						end
						local a = pages[cur]
						cur = cur % #pages + 1
						local b = pages[cur]
						b.pg.Position = UDim2.fromScale(1, 0)
						b.pg.Visible = true
						local ti = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
						game:GetService("TweenService"):Create(a.pg, ti, { Position = UDim2.fromScale(-1, 0) }):Play()
						game:GetService("TweenService"):Create(b.pg, ti, { Position = UDim2.fromScale(0, 0) }):Play()
						task.delay(0.5, function()
							if pages[cur] ~= a then
								a.pg.Visible = false
							end
						end)
					end
				end)
			end
			-- 頭の上でゆれるチケットのアイコン（ランキングボードと同じ）
			local top = if GBS[3] > 0 and ok and bw then by - bh * K - 4 else by - 20 - 44 - 4
			local bub = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 220, 90), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(bx, top), ZIndex = 6, Parent = hold })
			UI.corner(bub, 5)
			UI.stroke(bub, Color3.fromRGB(6, 8, 15), 2, 0)
			local tk = Sprite.new("Icon/ticket_shinryu")
			tk.Size = UDim2.fromOffset(16, 16)
			tk.AnchorPoint = Vector2.new(0.5, 0.5)
			tk.Position = UDim2.fromScale(0.5, 0.5)
			tk.ZIndex = 7
			tk.Parent = bub
			game:GetService("TweenService"):Create(bub, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(bx, top - 4) }):Play()
			table.insert(townHits, { p = Vector2.new(bx, by + 14), lbl = "引く", who = "ガチャ", ic = "Icon/ticket_shinryu", my = -80, fn = function()
				Panels.gacha(pages[cur] and pages[cur].k)
			end })
		end
		for _, n in FOLK do
			UI.text({ Text = n.n, TextSize = 8, Size = UDim2.fromOffset(60, 10), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(n.x, n.y + 2), ZIndex = 6, Parent = ground })
			local last, gen = 0, 0
			table.insert(townHits, { p = Vector2.new(n.x, n.y), lbl = "話す", who = n.n, ic = "Icon/talk", my = -100, fn = function()
				local k
				repeat
					k = math.random(1, #TALK)
				until k ~= last or #TALK < 2
				last = k
				if n.say then
					n.say:Destroy()
				end
				gen += 1
				local my = gen
				local b = UI.text({ Text = TALK[k], TextSize = 9, TextWrapped = true, TextColor3 = Color3.fromRGB(42, 36, 64), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(140, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(n.x, n.y - 76), ZIndex = 8, Parent = talkLayer })
				UI.pad(b, 6, 4)
				UI.corner(b, 5)
				UI.stroke(b, Color3.fromRGB(6, 8, 15), 2, 0)
				UI.pop(b)
				n.say = b
				task.delay(3.8, function()
					if gen == my and b.Parent then
						b:Destroy()
						n.say = nil
					end
				end)
			end })
		end
	elseif did == "Raid" then
		-- レイド：1枚の背景（上が奈落、下が床）。奈落のふち（絵の上から53%）が y=0
		for _, d in Dungeons do
			Sprite.release("Arena" .. d.id .. "/")
		end
		local l = Sprite.new("RaidBg/bg")
		l.Size = UDim2.fromOffset(1536, 858)
		l.Position = UDim2.fromOffset(-768, -455)
		l.Parent = ground
		-- ボスの前：紫のもや＋手前の床のふち（RaidBg/fg）。ボス（2000+y）とプレイヤー（y≧70）のあいだに重ねて、奈落から上半身を出しているように見せる
		do
			local front = UI.frame({ Name = "RaidFront", BackgroundTransparency = 1, ZIndex = 2056, Parent = actorsLayer })
			RV.front = front
			-- もやは左右もぼかす（CanvasGroup の横のグラデーション＋中のフレームの縦のグラデーション）
			local cg = Instance.new("CanvasGroup")
			cg.BackgroundTransparency = 1
			cg.Size = UDim2.fromOffset(720, 120)
			cg.Position = UDim2.fromOffset(-360, -140)
			cg.ZIndex = 1
			cg.Parent = front
			local hg = Instance.new("UIGradient")
			hg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) })
			hg.Parent = cg
			local mist = UI.frame({ BackgroundColor3 = Color3.fromRGB(60, 30, 110), Size = UDim2.fromScale(1, 1), Parent = cg })
			local mg = Instance.new("UIGradient")
			mg.Rotation = 90
			mg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 0.3) })
			mg.Parent = mist
			local ok, _, fw, fh = pcall(Sprite.content, "RaidBg/fg")
			if ok and fw and fw > 0 then
				local fg = Sprite.new("RaidBg/fg")
				fg.Size = UDim2.fromOffset(fw * 1.5, fh * 1.5)
				fg.Position = UDim2.fromOffset(-768 + 290 * 1.5, -455 + 200 * 1.5)
				fg.ZIndex = 2
				fg.Parent = front
			end
		end
		-- 絵の外（上と下）は暗く
		UI.frame({ BackgroundColor3 = Color3.fromRGB(8, 6, 16), Size = UDim2.fromOffset(1800, 400), Position = UDim2.fromOffset(-900, -855), Parent = ground })
		UI.frame({ BackgroundColor3 = Color3.fromRGB(8, 6, 16), Size = UDim2.fromOffset(1800, 400), Position = UDim2.fromOffset(-900, 403), Parent = ground })
	elseif did and string.sub(did, 1, 2) == "S:" then
		-- ストーリー：ダンジョンの地面（1536 幅）を横につなげる。1つおきに左右反転して、道がつながるようにする
		Sprite.release("RaidBg/")
		local dun, sk = string.match(did, "^S:([^:]+):(.+)$")
		for _, d in Dungeons do
			Sprite.release("Arena" .. d.id .. "/")
			if d.id ~= dun then
				Sprite.release("Story" .. d.id .. "/")
			end
		end
		local ch, si = string.match(sk or "", "^(%d+)%-(%d+)$")
		local sd = if sk == "P" then Story.PRO elseif Story.CH[tonumber(ch) or 1] then Story.CH[tonumber(ch) or 1].st[tonumber(si) or 1] else nil
		local len = if sd then Story.len(sd) else Story.SW * 3
		-- ストーリー専用の横スクロールの地面（tools/make_story_map.py。横12枚でくり返し、台は無し）
		local cols = math.ceil((len + 700) / 256)
		for k = 0, cols - 1 do
			for j = 0, 3 do
				local l = Sprite.new("Story" .. dun .. "/s" .. (k % 12) .. "_" .. j)
				l.Size = UDim2.fromOffset(257, 257)
				l.Position = UDim2.fromOffset(Story.X0 + k * 256, (j - 2) * 256)
				l.Parent = ground
			end
			task.wait()
		end
		-- 宝箱はサーバーがランダムに置く（snapshot の chp を見て、あとから置く）
	else
		Sprite.release("RaidBg/")
		for _, d in Dungeons do
			Sprite.release("Story" .. d.id .. "/")
			if d.id ~= did then
				Sprite.release("Arena" .. d.id .. "/")
			end
		end
		for i = -3, 2 do
			for j = -2, 1 do
				local nm = string.gsub("a" .. i .. "_" .. j, "%-", "m")
				local l = Sprite.new("Arena" .. did .. "/" .. nm)
				l.Size = UDim2.fromOffset(257, 257) -- 1px 重ねて継ぎ目を消す
				l.Position = UDim2.fromOffset(i * 256, j * 256)
				l.Parent = ground
				task.wait()
			end
		end
		for _, d in Dungeons do
			if d.id == did then
				for k, c in d.chests do
					local l = Sprite.new("Icon/chest")
					local _, w, h = Sprite.content("Icon/chest")
					l.Size = UDim2.fromOffset(w, h)
					l.AnchorPoint = Vector2.new(0.5, 1)
					l.Position = UDim2.fromOffset(c[1], c[2])
					l.ZIndex = 2
					l.Parent = ground
					chestImgs[k] = { l = l, open = false, gl = addGlint(l) }
				end
			end
		end
	end
	-- 地面の絵を先に読みこむ。弱い端末では大きな絵が読めずに黒いままのことがあるので、読めていない絵は何回か読みなおす
	local imgs = {}
	for _, c in ground:GetChildren() do
		if c:IsA("ImageLabel") and c.Image ~= "" then
			table.insert(imgs, c)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(imgs)
	end)
	loading.Text = ""
	task.spawn(function()
		for _ = 1, 6 do
			task.wait(3)
			local miss = 0
			for _, c in imgs do
				if c.Parent == ground and not c.IsLoaded then
					miss += 1
					local id = c.Image
					c.Image = ""
					task.defer(function()
						c.Image = id
					end)
				end
			end
			if miss == 0 then
				break
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- キャラ（主人公・モンスター・敵）
local actors = {}

local function monSize(k: string): (number, number)
	local _, w, h = Sprite.content("Mon/" .. k)
	if w == 0 then
		return 40, 40
	end
	local v = Monsters[k]
	local r = (v and not v.boss and G.RAR[v.r or "Common"]) and ({ Common = 0.92, Rare = 0.96, Epic = 1, Legendary = 1.04, Mythic = 1.08, Ultra = 1 })[v.r] or 1
	return w * r, h * r
end

-- レア度のオーラ（試作の RFX と同じ）：後ろのやわらかい光・キラキラの粒（レジェンド以上は上へのぼる）・ウルトラは足元の輪
local RFX = {
	Rare = { iv = 1.1, pc = { "#bfe6ff", "#ffffff" } },
	Epic = { gl = { "#b06aff" }, gs = 3, iv = 0.55, pc = { "#d6a8ff", "#ffffff" } },
	Legendary = { gl = { "#ffb02e" }, gs = 4, iv = 0.3, pc = { "#ffd84a", "#fff2b0", "#ffffff" }, up = true },
	Mythic = { gl = { "#ff5ab0", "#8ad8ff", "#fff27a" }, gs = 4, iv = 0.2, pc = { "#ff8ad0", "#8ad8ff", "#fff27a", "#ffffff" }, up = true, pulse = true },
	Ultra = { gl = { "#ff3a3a" }, gs = 5, iv = 0.11, pc = { "#ff5a3a", "#ffd84a", "#ffffff" }, up = true, pulse = true, ring = true },
}
local function hexC(h: string): Color3
	return Color3.fromRGB(tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16))
end
local function addAura(a, dw: number, dh: number, rk: string?)
	local v = Monsters[a.opts.k]
	-- rk="Evil"：ストーリーの中ボス・ボスの足元の邪悪な紫の炎（ウルトラのオーラの色ちがい）
	local f = if rk then { gl = true } else v and not v.boss and RFX[v.r or "Common"]
	if not f or not v then
		return
	end
	a.rfx = { f = f, w = dw, h = dh, tm = math.random() * (f.iv or 1) } -- 邪悪なオーラ（Evil）は iv がない。ここで止まると、ボスが毎回作りなおされて絵が帯のように残っていた
	-- エピック以上：描きおこしのオーラ（足元の輪＋のぼる光。8コマをゆっくりループ、少し透かして目立ちすぎないように）
	if f.gl then
		local g = Instance.new("ImageLabel")
		g.BackgroundTransparency = 1
		g.AnchorPoint = Vector2.new(0.5, 0.8)
		-- 輪の幅は足元くらい（大きいモンスターでも大きくしすぎない）。輪は絵の幅の約65%
		local ring = if rk then math.clamp(dw * 0.8, 70, 170) else math.clamp(dw * 0.75, 48, 84)
		local w = ring / 0.65
		g.Size = UDim2.fromOffset(w, w * 102 / 120)
		g.Position = UDim2.fromOffset(a.x, a.y + 2)
		g.ImageTransparency = if rk then 0.15 elseif v.r == "Ultra" then 0.45 else 0.3
		g.Parent = auraLayer
		a.root.Destroying:Connect(function()
			g:Destroy()
		end)
		a.rfx.aura, a.rfx.ar, a.rfx.fr = g, rk or v.r, -1
	end
end
local function stepAura(a, dt: number)
	local x = a.rfx
	if not x then
		return
	end
	local f = x.f
	if x.aura then
		x.aura.Position = UDim2.fromOffset(a.x, a.y + 2)
		x.aura.Visible = a.root.Visible
		local fr = math.floor(a.t / 0.16) % 8
		if fr ~= x.fr then
			x.fr = fr
			Sprite.apply(x.aura, "Aura/aura_" .. x.ar .. "_" .. fr)
		end
		return -- 粒は絵の中にあるので出さない
	end
	x.tm -= dt
	if x.tm > 0 then
		return
	end
	x.tm = f.iv * (0.7 + math.random() * 0.6)
	local s = if f.up and math.random() < 0.4 then 3 else 2
	local px, py = (math.random() - 0.5) * x.w * 0.75, -math.random() * x.h * 0.8 - 2
	local d = UI.frame({ BackgroundColor3 = hexC(f.pc[math.random(1, #f.pc)]), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s, s), Position = UDim2.fromOffset(px, py), ZIndex = 3, Parent = a.root })
	if f.up then
		local rise = 18 + math.random() * 16
		UI.tween(d, 0.9, { Position = UDim2.fromOffset(px, py - rise), BackgroundTransparency = 1 })
		task.delay(0.95, function()
			d:Destroy()
		end)
	else
		d.Size = UDim2.fromOffset(0, 0)
		UI.tween(d, 0.3, { Size = UDim2.fromOffset(s * 1.6, s * 1.6) })
		task.delay(0.3, function()
			if d.Parent then
				UI.tween(d, 0.3, { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 })
			end
		end)
		task.delay(0.65, function()
			d:Destroy()
		end)
	end
end

-- プレイヤーの頭の上の札：1行目 [クラスのアイコン][最高WAVE]、2行目 名前
local function setTag(a)
	if a.name then
		a.name:Destroy()
		a.name = nil
	end
	local o = a.opts
	local box = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, a.tagTop or -78), Size = UDim2.fromOffset(140, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 5, Parent = a.root })
	local vl = Instance.new("UIListLayout")
	vl.FillDirection = Enum.FillDirection.Vertical
	vl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	vl.SortOrder = Enum.SortOrder.LayoutOrder
	vl.Padding = UDim.new(0, 1)
	vl.Parent = box
	-- オートプレイ中：いちばん上にぐるぐる（回る）
	if o.au then
		local sw = Sprite.new("Icon/auto_spin")
		sw.Size = UDim2.fromOffset(18, 18)
		sw.LayoutOrder = -1
		sw.ZIndex = 5
		sw.Parent = box
		task.spawn(function()
			while sw.Parent do
				sw.Rotation = (sw.Rotation + task.wait() * 240) % 360
			end
		end)
	end
	-- 称号（ストーリーの実績）：名前の上に金色の小さな字
	if o.ti then
		UI.text({ Text = "《" .. o.ti .. "》", TextSize = 8, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 10), LayoutOrder = 0, ZIndex = 5, Parent = box })
	end
	local hasIc = o.c ~= nil and Sprite.content("Class/icon_" .. o.c) ~= nil
	if hasIc or (o.bw or 0) > 0 or o.vip or o.adm then
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 14), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 1, ZIndex = 5, Parent = box })
		UI.hlist(row, 2, true)
		if hasIc then
			local ic = Sprite.new("Class/icon_" .. o.c)
			ic.Size = UDim2.fromOffset(14, 14)
			ic.ZIndex = 5
			ic.LayoutOrder = 1
			ic.Parent = row
		end
		if o.adm and Sprite.content("Icon/admin_badge") then
			-- 管理者：VIP と同じ形の札（tools/admin_cut.py）
			local ad = Sprite.new("Icon/admin_badge")
			ad.Size = UDim2.fromOffset(39, 12)
			ad.LayoutOrder = -1
			ad.ZIndex = 5
			ad.Parent = row
		end
		if o.vip and not o.adm then
			-- VIP のパス：金の札（tools/vip_cut.py）。管理者は管理者の札だけ
			local v = Sprite.new("Icon/vip_badge")
			v.Size = UDim2.fromOffset(27, 12)
			v.LayoutOrder = 0
			v.ZIndex = 5
			v.Parent = row
		end
		if (o.bw or 0) > 0 then
			local w = UI.text({ Text = "W" .. o.bw, TextSize = 9, TextColor3 = Color3.fromRGB(255, 216, 74), BackgroundTransparency = 0.25, BackgroundColor3 = Color3.fromRGB(20, 14, 40), Size = UDim2.fromOffset(0, 12), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, ZIndex = 5, Parent = row })
			UI.corner(w, 3)
			UI.pad(w, 3, 0)
		end
	end
	local nm = UI.text({ Text = o.name or "", TextSize = 10, Size = UDim2.new(1, 0, 0, 13), LayoutOrder = 2, ZIndex = 5, Parent = box })
	if type(o.adm) == "string" and string.match(o.adm, "^#%x%x%x%x%x%x$") then
		nm.TextColor3 = hex(o.adm) -- 管理者ごとの名前の色
	end
	a.name = box
end

local function newActor(key: string, kind: string, opts)
	local root = UI.frame({ Name = key, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Position = UDim2.fromOffset(opts.x or 0, opts.y or 0), Parent = actorsLayer })
	root:SetAttribute("Actor", true)
	root:SetAttribute("T0", os.clock()) -- 作っている途中（1秒以内）は掃除しない
	local shadow = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Parent = root })
	UI.corner(shadow, 100)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.ZIndex = 2
	img.Parent = root
	local dw, dh, ay
	if kind == "player" then
		Sprite.applyAvatar(img, opts.av, false, "i0")
		dw, dh, ay = 96, 96, 118 / 128
		-- 歩きのこまを先に作っておく（初めて歩いたときに固まらないように）
		task.spawn(function()
			for _, f in { false, true } do
				for _, ps in { "i1", "p1", "p2", "n1", "n2" } do
					task.wait()
					if not img.Parent then
						return
					end
					Sprite.avatar(opts.av, f, ps)
				end
			end
		end)
	elseif kind == "enemy" and RV.R.B[opts.k] then
		-- レイドのボス：上半身の大きな絵。足もと（絵の下のはし）が y
		Sprite.apply(img, "Raid/" .. opts.k)
		local _, w, h = Sprite.content("Raid/" .. opts.k)
		w, h = math.max(w, 1), math.max(h, 1)
		-- 高さでそろえる（ボスごとに絵の縦横の比がちがうので、頭の位置を同じにする）。横に広い絵は幅 600 まで
		dh = 400
		dw = math.min(600, dh * w / h)
		dh = dw * h / w
		ay = 1
		shadow.Visible = false
	else
		Sprite.apply(img, "Mon/" .. opts.k, true, opts.shiny) -- 絵はもともと左向き。a.flip＝false（右向き）のときは反転して出す
		dw, dh = monSize(opts.k)
		-- 敵のボスは1.5倍で出して迫力を出す（試作と同じ）
		if kind == "enemy" and (opts.boss or (Monsters[opts.k] and Monsters[opts.k].boss)) then
			dw, dh = dw * 1.5, dh * 1.5
		end
		ay = 0.97
	end
	img.Size = UDim2.fromOffset(dw, dh)
	img.AnchorPoint = Vector2.new(0.5, ay)
	shadow.Size = UDim2.fromOffset(math.min(dw * 0.5, 96), math.max(5, math.min(dw * 0.5, 96) * 0.3))
	shadow.ZIndex = 1
	local a = { key = key, root = root, img = img, x = opts.x, y = opts.y, tx = opts.x, ty = opts.y, flip = false, kind = kind, seen = true, moving = 0, opts = opts, dh = dh * ay, pose = "i0", t = math.random() * 5, boss = kind ~= "player" and Monsters[opts.k] ~= nil and Monsters[opts.k].boss == true, raid = kind == "enemy" and RV.R.B[opts.k] ~= nil }
	local top = -(dh * ay) - 4
	if kind == "player" then
		top = -78
	end
	if opts.barCol then
		local bar, fill = UI.bar(root, { Size = UDim2.fromOffset(math.clamp(dw * 0.42, 22, 52), 3), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, top), ZIndex = 3 }, opts.barCol)
		fill.ZIndex = 4
		UI.corner(bar, 2)
		UI.corner(fill, 2)
		UI.stroke(bar, Color3.fromRGB(11, 8, 20), 1, 0)
		a.bar, a.fill = bar, fill
		top -= 5
	end
	if opts.name then
		if kind == "player" then
			-- 頭の上：[クラスのアイコン] 名前 [最高WAVE]
			a.tagTop = top
			setTag(a)
		else
			a.name = UI.text({ Text = opts.name, TextSize = 10, Size = UDim2.fromOffset(140, 13), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, top), ZIndex = 5, Parent = root })
		end
	end
	if kind == "mon" then
		addAura(a, dw, dh * ay)
		local ok = Fx.ORN[opts.k]
		if ok then
			-- からだのまん中あたりを回る（ハデスの青い魂・アリスの光）
			Fx.ornament(root, root, 1, 3, ok, 0, -dh * ay * 0.5, dw * 0.46, dh * 0.1, dw / 110)
		end
	elseif opts.evil then
		addAura(a, dw, dh * ay, "Evil")
	end
	-- 色違いの絵を作るあいだ（画像の読みこみ）に次の状態が届くと、同じキャラがもう1体作られる。
	-- あとから作った方を捨てないと、捨てられた方が画面の真ん中に動かないまま残る
	local ex = actors[key]
	if ex and ex ~= a then
		root:Destroy()
		return ex
	end
	actors[key] = a
	return a
end

local function setFlip(a, flip: boolean)
	if a.raid then
		return -- レイドのボスは正面の絵
	end
	if a.flip ~= flip then
		a.flip = flip
		if a.kind == "player" then
			Sprite.applyAvatar(a.img, a.opts.av, flip, a.pose)
		else
			Sprite.apply(a.img, "Mon/" .. a.opts.k, not flip, a.opts.shiny)
		end
	end
end

local function clearActors()
	for _, a in actors do
		a.root:Destroy()
	end
	actors = {}
	Fx.clear()
	clearChildren(fxLayer)
	clearChildren(talkLayer)
	clearChildren(cutLayer)
end

--------------------------------------------------------------------------------
-- 演出
local function floatText(x: number, y: number, txt: string, col: Color3, size: number, rise: number?)
	local t = UI.text({ Text = txt, TextColor3 = col, TextSize = size, Size = UDim2.fromOffset(160, size + 4), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x + math.random(-6, 6), y), ZIndex = 5, Parent = fxLayer })
	UI.tween(t, 0.7, { Position = UDim2.fromOffset(x, y - (rise or 30)) })
	task.delay(0.6, function()
		UI.tween(t, 0.25, { TextTransparency = 1 })
		local st = t:FindFirstChildOfClass("UIStroke")
		if st then
			UI.tween(st, 0.25, { Transparency = 1 })
		end
	end)
	task.delay(0.9, function()
		t:Destroy()
	end)
end

local function burst(x: number, y: number, col: Color3, r: number, th: number?)
	local c = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(4, 4), Parent = fxLayer })
	UI.corner(c, 999)
	local st = UI.stroke(c, col, th or 3, 0)
	UI.tween(c, 0.45, { Size = UDim2.fromOffset(r * 2, r * 2 * 0.6) })
	UI.tween(st, 0.45, { Transparency = 1 })
	task.delay(0.5, function()
		c:Destroy()
	end)
end

local function sparks(x: number, y: number, col: Color3, n: number, d: number)
	for _ = 1, n do
		local p = UI.frame({ BackgroundColor3 = if math.random() < 0.5 then col else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(4, 4), ZIndex = 4, Parent = fxLayer })
		local a = math.random() * math.pi * 2
		local r = d * (0.5 + math.random() * 0.5)
		UI.tween(p, 0.45, { Position = UDim2.fromOffset(x + math.cos(a) * r, y + math.sin(a) * r * 0.7), BackgroundTransparency = 1 })
		task.delay(0.5, function()
			p:Destroy()
		end)
	end
end

local function flashScreen(col: Color3, alpha: number, t: number)
	tint.BackgroundColor3 = col
	tint.BackgroundTransparency = 1 - alpha
	UI.tween(tint, t, { BackgroundTransparency = 1 })
end

--------------------------------------------------------------------------------
-- HUD
local hud = Instance.new("ScreenGui")
hud.Name = "HUD"
hud.ResetOnSpawn = false
hud.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hud.DisplayOrder = 5
hud.Parent = pgui

local root = UI.frame({ Name = "Root", BackgroundTransparency = 1, Parent = hud })
local uiScale = Instance.new("UIScale")
uiScale.Parent = root
local W, H = 800, 420
local function fitHud()
	local abs = hud.AbsoluteSize
	if abs.X < 10 then
		return
	end
	-- パソコン（タッチなし）は画面が大きく近くで見るので、UIを小さめに（高さ 600 を基準・最大 1.4 倍）。スマホは高さ 420 基準
	local pc = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
	local k = if pc then math.clamp(abs.Y / 600, 0.62, 1.4) else math.clamp(abs.Y / 420, 0.62, 1.8)
	uiScale.Scale = k
	W, H = abs.X / k, abs.Y / k
	root.Size = UDim2.fromOffset(W, H)
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHud)
fitHud()

local function layer(name: string): Frame
	return UI.frame({ Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })
end
local townHud = layer("Town")
local battleHud = layer("Battle")
local modalLayer = layer("Modal")
modalLayer.ZIndex = 20
local confirmLayer = layer("Confirm")
confirmLayer.ZIndex = 40
local confirmFn: any = nil -- 下で confirm を入れる（先に作るボタンから呼ぶため）
townHud.Visible = false
battleHud.Visible = false

-- 左上：プロフィール
local prof = UI.frame({ Size = UDim2.fromOffset(220, 58), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 0.15, Parent = townHud })
UI.corner(prof, 12)
UI.stroke(prof, Color3.new(0, 0, 0), 2, 0.4)
local lvText = UI.text({ Text = "Lv 1", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(56, 22), Position = UDim2.fromOffset(10, 4), TextColor3 = UI.C.gold, Parent = prof })
UI.text({ Text = player.DisplayName, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(150, 22), Position = UDim2.fromOffset(66, 4), TextTruncate = Enum.TextTruncate.AtEnd, Parent = prof })
local clsText = UI.text({ Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 14), Position = UDim2.fromOffset(10, 26), Parent = prof })
local _, expFill = UI.bar(prof, { Size = UDim2.fromOffset(200, 7), Position = UDim2.fromOffset(10, 44) }, UI.C.green)
-- 街ではレベル・名前の札は出さない（スマホで Roblox のボタンと重なるため。レベルはステータスの窓で見られる）
prof.Visible = false

-- 右上：コイン・ダイヤ
-- コイン・ダイヤは画面の右上（Roblox のボタンと同じ高さの段）に置く
local topGui = Instance.new("ScreenGui")
topGui.Name = "TopRight"
topGui.ResetOnSpawn = false
topGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
topGui.DisplayOrder = 6
topGui.Enabled = false
topGui.Parent = pgui
local money = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(188, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Parent = topGui }) -- ダイヤの＋が右にはみ出すので少し内側
do
	local ms = Instance.new("UIScale")
	ms.Parent = money
	local function sync()
		ms.Scale = uiScale.Scale
		topGui.Enabled = townHud.Visible
	end
	uiScale:GetPropertyChangedSignal("Scale"):Connect(sync)
	townHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end
local function pill(x: number, icon: string, col: Color3)
	local p = UI.frame({ Size = UDim2.fromOffset(90, 26), Position = UDim2.fromOffset(x, 0), BackgroundColor3 = UI.C.win2, BackgroundTransparency = 0.1, Parent = money })
	UI.corner(p, 6)
	UI.stroke(p, Color3.fromRGB(6, 8, 18), 2.5, 0)
	local ic = Sprite.new("Icon/" .. icon)
	ic.Size = UDim2.fromOffset(18, 18)
	ic.Position = UDim2.fromOffset(5, 4)
	ic.Parent = p
	return UI.text({ Text = "0", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(60, 26), Position = UDim2.fromOffset(24, 0), TextColor3 = col, Parent = p })
end
local coinText = pill(0, "coin", UI.C.gold)
local gemText = pill(98, "gem", UI.C.gem)
gemText.Size = UDim2.fromOffset(50, 26) -- 右はしの＋と重ならないように
-- ダイヤの札を押すとダイヤショップ（右はしの＋）
do
	local p = gemText.Parent :: Frame
	local plus = UI.text({ Text = "+", TextSize = 18, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(80, 174, 58), ZIndex = 3, Parent = p })
	UI.corner(plus, 10)
	UI.stroke(plus, Color3.fromRGB(18, 10, 34), 2, 0)
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.new(1, 12, 1, 0)
	hit.ZIndex = 4
	hit.Parent = p
	hit.Activated:Connect(function()
		Panels.gemShop()
	end)
end
local saveNote = UI.text({ Text = "", TextSize = 10, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(300, 12), Position = UDim2.new(1, -78, 0, 58), Parent = townHud }) -- 右はしの管理ボタンの左
-- ショップ：右上のメニューの下に大きめのボタン。限定パックの絵が数秒ごとに跳ねて、上に「限定 残りN日」
local shopBtn = UI.button({ Text = "", Size = UDim2.fromOffset(68, 74), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 116), BackgroundColor3 = Color3.new(1, 1, 1), Parent = townHud }, function()
	Panels.gemShop("pack")
end)
do
	for _, c in shopBtn:GetChildren() do
		if c:IsA("UIStroke") or c.Name == "Hi" then
			c:Destroy()
		end
	end
	UI.grad(shopBtn, Color3.fromRGB(90, 52, 150), Color3.fromRGB(40, 22, 80))
	UI.corner(shopBtn, 12)
	UI.stroke(shopBtn, Color3.fromRGB(255, 216, 74), 2.5, 0)
	local art = Sprite.new("Icon/pack_xmas26")
	art.Size = UDim2.fromOffset(50, 50)
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.new(0.5, 0, 0, 3)
	art.ZIndex = 2
	art.Parent = shopBtn
	local lb = UI.text({ Text = "ショップ", TextSize = 12, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -18), ZIndex = 3, Parent = shopBtn })
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(6, 8, 15)
	ts.Thickness = 1.5
	ts.Parent = lb
	local tag = UI.text({ Text = "", TextSize = 9, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 0), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, ZIndex = 4, Parent = shopBtn })
	UI.corner(tag, 7)
	UI.pad(tag, 5, 0)
	UI.stroke(tag, Color3.new(0, 0, 0), 1.5, 0)
	task.spawn(function()
		local SC = require(Shared.Config.Shop)
		while shopBtn.Parent do
			-- いま売っている限定パックがあれば、残り日数（買った人にも出す）
			local lim
			for _, p in SC.PACKS do
				if p.till and SC.packOpen(p) then
					lim = p
				end
			end
			if lim then
				local y, m, dd = string.match(lim.till, "(%d+)-(%d+)-(%d+)")
				-- 日本時間 23:59 ＝ 世界時 14:59
				local endT = DateTime.fromUniversalTime(tonumber(y) :: number, tonumber(m) :: number, tonumber(dd) :: number, 14, 59, 59).UnixTimestamp
				local left = math.max(0, math.ceil((endT - os.time()) / 86400))
				tag.Text = "限定 残り" .. left .. "日"
				tag.Visible = true
			else
				tag.Visible = false
			end
			-- ぴょんと跳ねる
			UI.tween(art, 0.15, { Position = UDim2.new(0.5, 0, 0, -6) })
			task.wait(0.16)
			UI.tween(art, 0.25, { Position = UDim2.new(0.5, 0, 0, 3) })
			task.wait(3.5)
		end
	end)
end
-- コミュニティの参加特典：ショップの下。受け取ったら消える。未参加なら参加の確認を出してから受け取る
do
	local G = require(Shared.Config.Shop).GROUP
	local busy = false
	local grpBtn
	-- 参加して受け取る（ボタンと、おすすめの窓の両方から）。受け取れたら true
	RV.grpJoin = function(): (boolean, string?)
		if busy then
			return false, "確認しています…"
		end
		busy = true
		local inG = false
		pcall(function()
			inG = player:IsInGroup(G.id)
		end)
		if not inG then
			pcall(function()
				game:GetService("GroupService"):PromptJoinAsync(G.id)
			end)
			pcall(function()
				inG = player:IsInGroup(G.id)
			end)
		end
		local r = R.Act:InvokeServer("grp")
		busy = false
		if r and r.ok then
			toast("参加特典：ダイヤ" .. G.gems .. "・共通チケット" .. G.any .. "枚・虹のたまごをゲット！", "Icon/gem")
			grpBtn.Visible = false
			-- そのあと：お気に入りの確認（報酬なし）と、高評価のお願い
			task.delay(2.5, function()
				pcall(function()
					game:GetService("AvatarEditorService"):PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true)
				end)
			end)
			task.delay(6, function()
				toast("楽しかったら、ゲームページで高評価（いいね）もおねがいします！")
			end)
			return true
		end
		return false, if r and r.err then r.err else "通信がうまくいきませんでした。もう一度押してね"
	end
	grpBtn = UI.button({ Text = "", Visible = false, Size = UDim2.fromOffset(68, 74), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 200), BackgroundColor3 = Color3.new(1, 1, 1), Parent = townHud }, function()
		Panels.grpOffer()
	end)
	-- 街のボタンから直接ではなく、いつも特典の窓を開く（理由が窓に出る）
	for _, c in grpBtn:GetChildren() do
		if c:IsA("UIStroke") or c.Name == "Hi" then
			c:Destroy()
		end
	end
	UI.grad(grpBtn, Color3.fromRGB(40, 120, 90), Color3.fromRGB(16, 60, 44))
	UI.corner(grpBtn, 12)
	UI.stroke(grpBtn, Color3.fromRGB(255, 216, 74), 2, 0)
	local ic = Sprite.new("Icon/gem")
	ic.Size = UDim2.fromOffset(44, 44)
	ic.AnchorPoint = Vector2.new(0.5, 0)
	ic.Position = UDim2.new(0.5, 0, 0, 6)
	ic.ZIndex = 2
	ic.Parent = grpBtn
	local lb = UI.text({ Text = "参加特典", TextSize = 12, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -18), ZIndex = 3, Parent = grpBtn })
	UI.stroke(lb, Color3.fromRGB(6, 8, 15), 1.5, 0)
	local free = UI.text({ Text = "無料", TextSize = 9, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 0, 0), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, ZIndex = 4, Parent = grpBtn })
	UI.corner(free, 7)
	UI.pad(free, 5, 0)
	UI.stroke(free, Color3.new(0, 0, 0), 1.5, 0)
	-- 目立たせる：ダイヤがぴょんと跳ねる
	task.spawn(function()
		while grpBtn.Parent do
			grpBtn.Visible = profile ~= nil and not profile.grp
			if grpBtn.Visible then
				UI.tween(ic, 0.15, { Position = UDim2.new(0.5, 0, 0, -4) })
				task.wait(0.16)
				UI.tween(ic, 0.25, { Position = UDim2.new(0.5, 0, 0, 6) })
			end
			task.wait(2.2)
		end
	end)
end
-- お知らせ（ベル）：イベント告知・アップデート・参加特典・パック。入ったときの窓は RV.inboxPick の1枚だけ、同じものは1日1回
do
	local News = require(Shared.Config.News)
	local SC = require(Shared.Config.Shop)
	RV.today = function(): number
		return math.floor((now() + 9 * 3600) / 86400) -- 日本時間の日付
	end
	RV.seenToday = function(k: string): boolean
		return profile ~= nil and type(profile.pop) == "table" and profile.pop[k] == RV.today()
	end
	RV.markSeen = function(k: string)
		if not profile then
			return
		end
		profile.pop = if type(profile.pop) == "table" then profile.pop else {}
		profile.pop[k] = RV.today()
		task.spawn(function()
			pcall(function()
				R.Act:InvokeServer("pop", k)
			end)
		end)
	end
	-- いま出せるお知らせ（大事な順）。soon：開始24時間前から終わるまで
	RV.inbox = function()
		local l = {}
		local pd = profile
		if not pd then
			return l
		end
		local t = now()
		for _, ev in News do
			if t < ev.t1 then
				table.insert(l, { k = "ev_" .. ev.id, n = ev.title, sub = if t >= ev.t0 then "開催中！" else ev.when, ic = "Icon/bell", live = t >= ev.t0, soon = t >= ev.t0 - 86400, open = function()
					Panels.news(ev, now())
				end })
			end
		end
		table.insert(l, { k = "upd", n = "アップデートのお知らせ", sub = "新しくなったところ", ic = "Icon/note", fresh = pd.seenVer ~= SC.VERSION, open = function()
			Panels.update()
		end })
		if SC.GROUP and not pd.grp then
			table.insert(l, { k = "grp", n = "公式コミュニティ 参加特典", sub = "無料でダイヤ" .. SC.GROUP.gems .. "など", ic = "Icon/gem", open = function()
				Panels.grpOffer()
			end })
		end
		for _, p in SC.PACKS do
			local got = pd.bought and pd.bought[p.key]
			local ok = p.id ~= 0 and not got and (if p.till then SC.packOpen(p) else (pd.lv or 1) >= 3)
			if ok then
				table.insert(l, { k = "pk_" .. p.key, n = p.n, sub = p.tag or "おすすめ", ic = p.ic, open = function()
					Panels.offer(p.key)
				end })
			end
		end
		return l
	end
	-- 入ったときに出す1枚：近いイベント → アップデート → 参加特典 → パック（今日まだ見ていないもの）
	RV.inboxPick = function()
		for _, it in RV.inbox() do
			local want = if string.sub(it.k, 1, 3) == "ev_" then it.soon elseif it.k == "upd" then it.fresh else true
			if want and not RV.seenToday(it.k) then
				return it
			end
		end
		return nil
	end
	-- 未読：今日まだ見ていないもの（アップデートは新しいときだけ）
	RV.unread = function(): number
		local n = 0
		for _, it in RV.inbox() do
			if (it.k ~= "upd" or it.fresh) and not RV.seenToday(it.k) then
				n += 1
			end
		end
		return n
	end
	-- ベルのボタン：右上のコインの左（コイン・ダイヤの札と同じ形）。絵は assets/icons_svg/bell_ui.svg
	-- 黒い四角の地はなし。ベルの絵そのものを札と同じ高さ（30px）で置く
	local bell = UI.button({ Text = "", Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(-36, -2), BackgroundTransparency = 1, Parent = money }, function()
		Panels.inbox(RV.inbox(), RV.seenToday, function(it)
			RV.markSeen(it.k)
			it.open()
		end)
	end)
	for _, c in bell:GetChildren() do
		if c:IsA("UIStroke") or c:IsA("UIGradient") or c:IsA("UICorner") or c.Name == "Hi" or c.Name == "Lip" then
			c:Destroy()
		end
	end
	local bic = Sprite.new("Icon/bell_ui")
	bic.Size = UDim2.fromScale(1, 1)
	bic.AnchorPoint = Vector2.new(0.5, 0.5)
	bic.Position = UDim2.fromScale(0.5, 0.5)
	bic.ZIndex = 2
	bic.Parent = bell
	local dot = UI.text({ Text = "", TextSize = 9, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -2, 0, 2), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, Visible = false, ZIndex = 4, Parent = bell })
	UI.corner(dot, 7)
	UI.stroke(dot, Color3.new(1, 1, 1), 1, 0)
	local live = { Visible = false } -- 開催中は赤い点に「!」
	task.spawn(function()
		while bell.Parent do
			local n = RV.unread()
			dot.Visible = n > 0
			dot.Text = tostring(n)
			local on = false
			for _, it in RV.inbox() do
				if it.live then
					on = true
				end
			end
			live.Visible = on
			if on and n == 0 then
				dot.Visible = true
				dot.Text = "!"
			end
			if n > 0 or on then
				-- ゆらす（気づいてもらう）
				UI.tween(bic, 0.1, { Rotation = 14 })
				task.wait(0.1)
				UI.tween(bic, 0.2, { Rotation = -14 })
				task.wait(0.2)
				UI.tween(bic, 0.1, { Rotation = 0 })
			end
			task.wait(3)
		end
	end)
end
local roomBtn = UI.button({ Text = "ルームにいます", TextSize = 14, Visible = false, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(150, 30), Position = UDim2.new(1, -8, 0, 78), BackgroundColor3 = UI.C.red, Parent = townHud }, function()
	Panels.room()
end)


-- 左：ドック（バッグ・たまご・図鑑・イベント・クラス）／右下：編成・出撃・強化のバー／右：デイリークエストの札
local eggBadge, evBadge, dexBadge
local tutT = {} -- チュートリアルで指すボタン
local qTitle, qRows
do
	local function badge(b)
		local t = UI.text({ Text = "", TextSize = 10, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(18, 16), Position = UDim2.new(1, 5, 0, -5), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, Visible = false, ZIndex = 3, Parent = b })
		UI.corner(t, 10)
		UI.stroke(t, Color3.new(0, 0, 0), 2, 0)
		return t
	end
	local items = {
		-- よく使う順：イベント・ガチャ → 育てる（たまご・図鑑・バッグ・クラス）→ 遊び方
		{ "gift", "イベント", Color3.fromRGB(230, 150, 40), function() Panels.event() end },
		{ "ticket_shinryu", "ガチャ", Color3.fromRGB(58, 42, 138), function() Panels.gacha() end },
		-- たまご⇔図鑑、ストーリー⇔遊び方は同じ窓のタブで切りかえ（Panels の GROUPS）
		{ "Misc/egg_gold", "たまご", Color3.fromRGB(232, 96, 168), function() Panels.eggs() end },
		{ "bag", "バッグ", Color3.fromRGB(70, 140, 240), function() Panels.bag() end },
		{ "menu_class", "クラス", Color3.fromRGB(60, 170, 170), function() Panels.classShop() end },
		{ "book_grass", "ストーリー", Color3.fromRGB(110, 210, 100), function() Panels.storyMenu() end },
		{ "menu_room", "マイルーム", Color3.fromRGB(240, 140, 170), function()
			-- どこからでも館のラウンジへ（部屋へはラウンジのエレベーターから）
			if scene ~= "town" then
				return
			end
			-- ラウンジの中では「街へ」（館の前にもどる）
			local me = actors["p" .. myId]
			local inL = me and RV.Lounge and RV.Lounge.inLounge(me.x)
			task.spawn(function()
				local ok, res = pcall(function()
					return R.Act:InvokeServer("home", if inL then "exit" else "lobby", "menu")
				end)
				if ok and res and res.err then
					RV.homeCtx().toast(res.err)
				end
			end)
		end },
	}
	-- ボタン：濃い紺の板（ほかの窓と同じ）に太い黒ぶち。上に色の帯、アイコンは大きめ、文字はふちどり
	local BW_, BH_, GAP = 46, 42, 4 -- 8つ並ぶので小さめ
	-- 右上（コイン・ダイヤの下）に横一列。左はしのつまみで右へ隠せる
	local RW = #items * (BW_ + GAP) - GAP
	local menuBox = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(RW + 34, BH_ + 10), Position = UDim2.new(1, -2, 0, -4), ClipsDescendants = true, Parent = townHud })
	local col = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(RW, BH_), Position = UDim2.fromOffset(26, 8), Parent = menuBox })
	local menuShown = true
	local mtab
	mtab = UI.button({ Text = ">", TextSize = 16, Size = UDim2.fromOffset(22, BH_), Position = UDim2.fromOffset(0, 8), BackgroundColor3 = Color3.fromRGB(38, 50, 92), Parent = menuBox }, function()
		menuShown = not menuShown
		mtab.Text = if menuShown then ">" else "<"
		UI.tween(col, 0.25, { Position = UDim2.fromOffset(if menuShown then 26 else RW + 40, 8) })
		UI.tween(mtab, 0.25, { Position = UDim2.fromOffset(if menuShown then 0 else RW + 10, 8) })
	end)
	for i, it in items do
		local b = UI.button({ Text = "", Size = UDim2.fromOffset(BW_, BH_), Position = UDim2.fromOffset((i - 1) * (BW_ + GAP), 0), BackgroundColor3 = Color3.new(1, 1, 1), Parent = col }, it[4])
		local gacha = it[2] == "ガチャ"
		tutT[it[2]] = b
		if gacha then
			UI.grad(b, Color3.fromRGB(70, 48, 150), Color3.fromRGB(30, 20, 80))
		else
			UI.grad(b, Color3.fromRGB(38, 50, 92), Color3.fromRGB(20, 26, 52))
		end
		for _, c in b:GetChildren() do
			if c:IsA("UIStroke") or c.Name == "Hi" then
				c:Destroy()
			end
		end
		UI.corner(b, 8)
		UI.stroke(b, Color3.fromRGB(6, 8, 15), 3, 0)
		-- 内側の細い光のふち
		local inner = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2), Parent = b })
		UI.corner(inner, 6)
		UI.stroke(inner, Color3.fromRGB(90, 106, 170), 1, 0.35)
		-- 上の色の帯（ボタンごとの色）
		local band = UI.frame({ BackgroundColor3 = it[3], Size = UDim2.new(1, -8, 0, 4), Position = UDim2.fromOffset(4, 4), Parent = b })
		UI.corner(band, 2)
		local ic = Sprite.new(if string.find(it[1], "/") then it[1] else "Icon/" .. it[1])
		ic.Size = UDim2.fromOffset(23, 23)
		ic.AnchorPoint = Vector2.new(0.5, 0)
		ic.Position = UDim2.new(0.5, 0, 0, 6)
		ic.Parent = b
		local lt = UI.text({ Text = it[2], TextSize = if utf8.len(it[2]) >= 5 then 8 else 10, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 28), Parent = b })
		local ts = Instance.new("UIStroke")
		ts.Color = Color3.fromRGB(6, 8, 15)
		ts.Thickness = 1.5
		ts.Parent = lt
		if gacha then
			-- ガチャは金色のふちで目立たせる
			for _, c in b:GetChildren() do
				if c:IsA("UIStroke") then
					c.Color = Color3.fromRGB(255, 216, 74)
					c.Thickness = 2.5
				end
			end
		end
		if it[2] == "マイルーム" then
			-- ラウンジにいるあいだは「街へ」に変わる
			local inL = false
			RunService.Heartbeat:Connect(function()
				local me = actors["p" .. myId]
				local now = scene == "town" and me ~= nil and RV.Lounge ~= nil and RV.Lounge.inLounge(me.x)
				if now ~= inL then
					inL = now
					lt.Text = if now then "街へ" else "マイルーム"
					lt.TextSize = if now then 10 else 8
					local k = "Icon/menu_town"
					local okT, _, tw = pcall(Sprite.content, k)
					if not (okT and tw and tw > 0) then
						k = "Icon/fountain" -- 街のアイコンの絵がまだないとき
					end
					Sprite.apply(ic :: any, if now then k else "Icon/menu_room")
				end
			end)
		end
		if it[2] == "たまご" then
			eggBadge = badge(b)
			-- 図鑑の新着は同じボタンの左上に
			dexBadge = badge(b)
			dexBadge.AnchorPoint = Vector2.new(0, 0)
			dexBadge.Position = UDim2.fromOffset(-5, -5)
			dexBadge.BackgroundColor3 = Color3.fromRGB(146, 96, 228)
			tutT["図鑑"] = b
		elseif it[2] == "イベント" then
			evBadge = badge(b)
		end
	end
	-- 右下：編成・出撃・強化（描きおこしの横長ボタン Icon/tb_*、元絵 assets/raw/town_btns2.jpg。押しているあいだは tb_*_on。
	-- 左に絵、右の空いた所に名前。出撃がいちばん大きい。下をそろえて横一列）
	local bb = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(309, 68), Position = UDim2.new(1, -10, 1, -8), Parent = townHud })
	local defs = {
		{ "tb_team", "編成", 92, 50, function() Panels.status() end },
		{ "tb_go", "出撃", 113, 68, function()
			-- 最初の案内のあいだはダンジョンへ直行（えらぶ画面は出さない）
			if Tutorial.active then
				Panels.gate()
			else
				Panels.sortie()
			end
		end },
		{ "tb_up", "強化", 92, 50, function() Panels.upgrade() end },
	}
	local x = 0
	for _, d in defs do
		local w, h = d[3], d[4]
		local big = d[2] == "出撃"
		local b = Instance.new("ImageButton")
		b.Name = "TownBtn_" .. d[2]
		b.BackgroundTransparency = 1
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, 68 - h)
		Sprite.apply(b :: any, "Icon/" .. d[1])
		b.Parent = bb
		tutT[d[2]] = b
		local tx = UI.text({ Text = d[2], TextSize = if big then 22 else 17, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0.5, 0, 0.6, 0), Position = UDim2.new(0.69, 0, 0.5, 0), ZIndex = 2, Parent = b })
		UI.stroke(tx, Color3.fromRGB(10, 8, 20), 2, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual -- 文字のフチ（Border だと黒い四角になる）
		local function look(down: boolean)
			Sprite.apply(b :: any, "Icon/" .. d[1] .. (if down then "_on" else ""))
			tx.Position = UDim2.new(0.69, 0, 0.5, if down then 1 else 0)
			tx.TextColor3 = if down then Color3.fromRGB(200, 200, 215) else Color3.new(1, 1, 1)
		end
		b.MouseButton1Down:Connect(function()
			look(true)
		end)
		b.MouseButton1Up:Connect(function()
			look(false)
		end)
		b.MouseLeave:Connect(function()
			look(false)
		end)
		b.Activated:Connect(function()
			look(false)
			UI.pop(b)
			UI.click()
			d[5]()
		end)
		x += w + 6
	end
	-- 右：デイリークエストの札（3つ全部。押すとイベントのクエストを開く）。左のつまみで右に隠せる
	local CW_, CH_ = 186, 26 + #Daily.QUESTS * 28
	local holder = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(CW_ + 22, CH_), Position = UDim2.new(0, 10, 0, 6), Parent = townHud })
	-- Roblox のボタン（左上）の段より下に置く
	local GuiService = game:GetService("GuiService")
	local qy = 6
	local shown = true
	local function placeQ()
		local tb = GuiService.TopbarInset
		local k = math.max(uiScale.Scale, 0.01)
		-- AbsolutePosition は Roblox の上の帯（GuiInset）の下からの座標、TopbarInset は画面のいちばん上からの座標なので、そろえてから引く
		local gi = GuiService:GetGuiInset()
		qy = math.max(6, (tb.Max.Y - (hud.AbsolutePosition.Y + gi.Y)) / k + 6)
		holder.Position = UDim2.new(0, if shown then 10 else -CW_ + 6, 0, qy)
	end
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeQ)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(placeQ)
	task.defer(placeQ)
	local qc = UI.button({ Text = "", AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(CW_, CH_), Position = UDim2.new(0, 0, 0, 0), BackgroundColor3 = Color3.fromRGB(11, 15, 34), BackgroundTransparency = 0.12, Parent = holder }, function()
		Panels.event("quest")
	end)
	UI.stroke(qc, Color3.fromRGB(6, 8, 15), 3, 0)
	tutT.daily = qc
	qTitle = UI.text({ Text = "デイリークエスト", TextSize = 12, TextColor3 = Color3.fromRGB(255, 229, 138), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(8, 4), Parent = qc })
	qRows = {}
	for i = 1, #Daily.QUESTS do
		local y = 22 + (i - 1) * 28
		local name = UI.text({ Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -86, 0, 14), Position = UDim2.fromOffset(8, y), Parent = qc })
		local rew = UI.text({ Text = "", TextSize = 10, TextColor3 = Color3.fromRGB(122, 224, 106), TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(76, 14), Position = UDim2.new(1, -84, 0, y), Parent = qc })
		local bg, fill = UI.bar(qc, { Size = UDim2.new(1, -16, 0, 11), Position = UDim2.fromOffset(8, y + 16) }, UI.C.green)
		local num = UI.text({ Text = "", TextSize = 9, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = bg })
		qRows[i] = { name = name, rew = rew, fill = fill, num = num }
	end
	-- ストーリークエストの札（デイリーとサブクエストのあいだ）。次に遊ぶステージ。全部クリアしたら消して、サブクエストを上につめる
	local SQH = 56
	local sq = UI.button({ Name = "tut_sq", Text = "", Size = UDim2.fromOffset(CW_, SQH), Position = UDim2.fromOffset(0, CH_ + 6), BackgroundColor3 = Color3.fromRGB(16, 40, 30), BackgroundTransparency = 0.12, Parent = holder }, function()
		local c, s = Story.next(Story.fix({ story = profile and profile.story }))
		Panels.story(c, s)
	end)
	UI.stroke(sq, Color3.fromRGB(120, 220, 120), 2, 0.2)
	UI.text({ Text = "ストーリークエスト", TextSize = 11, TextColor3 = Color3.fromRGB(140, 235, 130), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 3), Parent = sq })
	RV.sq = {
		card = sq,
		rew = UI.text({ Text = "", TextSize = 10, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(100, 14), Position = UDim2.new(1, -108, 0, 3), Parent = sq }),
		name = UI.text({ Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 19), Parent = sq }),
		goal = UI.text({ Text = "", TextSize = 9, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -16, 0, 12), Position = UDim2.fromOffset(8, 37), Parent = sq }),
		holder = holder,
		y0 = CH_ + 6,
		h = SQH + 6,
		w = CW_ + 22,
	}
	-- メインクエストの札（ストーリーの下）。押すとイベントのメインクエストを開く
	holder.Size = UDim2.fromOffset(CW_ + 22, CH_ + 6 + SQH + 6 + 74)
	local mc = UI.button({ Text = "", Size = UDim2.fromOffset(CW_, 74), Position = UDim2.fromOffset(0, CH_ + 6 + SQH + 6), BackgroundColor3 = Color3.fromRGB(40, 22, 60), BackgroundTransparency = 0.12, Parent = holder }, function()
		Panels.event("main")
	end)
	RV.sq.mc = mc
	UI.stroke(mc, Color3.fromRGB(255, 200, 80), 2, 0.2)
	mqCard = mc
	UI.text({ Text = "サブクエスト", TextSize = 11, TextColor3 = Color3.fromRGB(255, 200, 80), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 3), Parent = mc })
	mqRew = UI.text({ Text = "", TextSize = 10, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(90, 14), Position = UDim2.new(1, -98, 0, 3), Parent = mc })
	mqName = UI.text({ Text = "", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -16, 0, 14), Position = UDim2.fromOffset(8, 19), Parent = mc })
	local mbg
	mbg, mqFill = UI.bar(mc, { Size = UDim2.new(1, -16, 0, 11), Position = UDim2.fromOffset(8, 37) }, UI.C.gold)
	mqNum = UI.text({ Text = "", TextSize = 9, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = mbg })
	-- つまみ（押すと札が左にすべって隠れる／出てくる）
	local tab
	tab = UI.button({ Text = "<", TextSize = 16, Size = UDim2.fromOffset(22, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(38, 50, 92), Parent = holder }, function()
		shown = not shown
		tab.Text = if shown then "<" else ">"
		UI.tween(holder, 0.25, { Position = UDim2.new(0, if shown then 10 else -CW_ + 6, 0, qy) })
	end)
end

-- ダッシュボタン（右下・編成／餌の列の上）。1回押すとオン、もう1回でオフ（PC は Shift でも切りかえ）。
-- 下のバーがスタミナ（サーバーから届く）。空になると普通の速さ、満タンに戻るとまたダッシュ
-- （do ～ end でかこむ：いちばん外のローカル変数が多すぎるとスクリプトが動かなくなるため）
do
local dashOn, dashSt, dashTired = false, 1, false
-- スタンプ・オート・ダッシュは同じ形の四角いボタンの絵（Icon/btn_*、オンのときは金色の btn_*_on）。58px・下に小さく名前
local dashBox = UI.frame({ Name = "Dash", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(58, 74), Position = UDim2.new(1, -12, 1, -92), Visible = false, Parent = root })
local dashBtn = Instance.new("ImageButton")
dashBtn.Name = "DashBtn"
dashBtn.BackgroundTransparency = 1
dashBtn.Size = UDim2.fromOffset(58, 58)
Sprite.apply(dashBtn :: any, "Icon/btn_dash")
dashBtn.Parent = dashBox
local dashChip = UI.text({ Text = "OFF", TextSize = 9, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(28, 13), Position = UDim2.new(1, 4, 0, -6), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(70, 76, 100), ZIndex = 3, Parent = dashBtn })
UI.corner(dashChip, 6)
-- スタミナのバーはボタンの中の下のふちに細く重ねる（名前がボタンのすぐ下に来て、オート・スタンプとそろう）
local dashBarBg, dashFill = UI.bar(dashBtn, { Size = UDim2.new(1, -16, 0, 4), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7), ZIndex = 3 }, Color3.fromRGB(110, 220, 255))
UI.stroke(dashBarBg, Color3.fromRGB(6, 8, 15), 1, 0)
local dashTx = UI.text({ Text = "ダッシュ", TextSize = 10, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 13), Position = UDim2.new(0.5, 0, 0, 59), Parent = dashBox })
local dashShown = ""
local function paintDash()
	local active = dashOn and not dashTired
	local img = if active then "Icon/btn_dash_on" else "Icon/btn_dash"
	if img ~= dashShown then
		dashShown = img
		Sprite.apply(dashBtn :: any, img)
	end
	dashBtn.ImageTransparency = if dashOn and dashTired then 0.35 else 0
	dashChip.Text = if not dashOn then "OFF" elseif dashTired then "休憩" else "ON"
	dashChip.BackgroundColor3 = if not dashOn then Color3.fromRGB(70, 76, 100) elseif dashTired then Color3.fromRGB(220, 90, 80) else Color3.fromRGB(60, 190, 90)
	dashTx.TextColor3 = if active then Color3.fromRGB(255, 214, 90) else UI.C.lav
	dashFill.Size = UDim2.fromScale(math.clamp(dashSt, 0, 1), 1)
	dashFill.BackgroundColor3 = if dashTired then Color3.fromRGB(255, 110, 100) elseif dashSt < 0.25 then Color3.fromRGB(255, 190, 80) else Color3.fromRGB(110, 220, 255)
	RV.dashOn = active -- 街の移動を手元で先に動かすときの速さに使う
end
local function toggleDash()
	dashOn = not dashOn
	R.Dash:FireServer(dashOn)
	paintDash()
end
dashBtn.Activated:Connect(toggleDash)
UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and (input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift) then
		toggleDash()
	end
end)
R.Dash.OnClientEvent:Connect(function(on, st, tired)
	dashOn, dashSt, dashTired = on == true, tonumber(st) or 1, tired == true
	paintDash()
end)
paintDash()
RunService.Heartbeat:Connect(function()
	dashBox.Visible = (townHud.Visible or battleHud.Visible) and #modalLayer:GetChildren() == 0
end)
end

-- 「話す」ボタン（ダッシュの左）：街で店員・住人・ランキング・門・噴水の近くに行くと出る。PC は E キーでも
-- 金色のボタンに「相手のアイコン＋話す／見る…＋相手の名前」。相手の頭の上にも「！」のふきだしが出て、だれと話すかわかる
do
	local talkNow = nil
	local talkBtn = UI.btn(root, { text = "", kind = "gold", size = UDim2.fromOffset(150, 58), anchor = Vector2.new(1, 1), pos = UDim2.new(1, -92, 1, -96) }, function()
		if talkNow then
			talkNow.fn()
		end
	end)
	talkBtn.Name = "Talk"
	-- 長押し（hold のあるもの＝雪合戦）：押している間、頭の上の雪玉が大きくなる。離すと投げる（RV.holdT から力を出す）
	talkBtn.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) and talkNow and talkNow.hold and not RV.holdT then
			local t0 = os.clock()
			RV.holdT = t0
			task.spawn(function()
				R.Act:InvokeServer("snowHold")
			end)
			RV.holdBall(myId, function()
				if RV.holdT ~= t0 then
					return nil
				end
				return RV.holdPow()
			end)
		end
	end)
	talkBtn.Visible = false
	local icWell = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(42, 42), Position = UDim2.new(0, 7, 0.5, 0), ZIndex = talkBtn.ZIndex + 1, Parent = talkBtn })
	UI.corner(icWell, 999)
	UI.stroke(icWell, Color3.fromRGB(74, 42, 8), 2, 0)
	local icImg = nil
	local icEmo = UI.text({ Text = "", TextSize = 22, Size = UDim2.fromScale(1, 1), ZIndex = talkBtn.ZIndex + 2, Parent = icWell })
	local talkLbl = UI.text({ Text = "話す", TextSize = 18, TextColor3 = Color3.fromRGB(74, 42, 8), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -58, 0, 22), Position = UDim2.fromOffset(54, 7), ZIndex = talkBtn.ZIndex + 1, Parent = talkBtn })
	local talkWho = UI.text({ Text = "", TextSize = 10, TextColor3 = Color3.fromRGB(110, 66, 14), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -58, 0, 14), Position = UDim2.fromOffset(54, 33), ZIndex = talkBtn.ZIndex + 1, Parent = talkBtn })
	for _, l in { talkLbl, talkWho } do
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			st:Destroy()
		end
	end
	local keyHint = UI.text({ Text = "E", TextSize = 10, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, 4, 0, -6), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(40, 48, 80), ZIndex = talkBtn.ZIndex + 3, Visible = not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled), Parent = talkBtn })
	UI.corner(keyHint, 4)
	-- 相手の頭の上のふきだし（「！」がぴょこぴょこ）
	local mark = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(26, 26), Visible = false, ZIndex = 9, Parent = talkLayer })
	UI.corner(mark, 8)
	UI.stroke(mark, Color3.fromRGB(6, 8, 15), 2, 0)
	local mt = UI.text({ Text = "!", TextSize = 18, TextColor3 = Color3.fromRGB(240, 150, 30), Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = mark })
	local mst = mt:FindFirstChildOfClass("UIStroke")
	if mst then
		mst:Destroy()
	end
	local tail = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), Position = UDim2.new(0.5, 0, 1, 0), Rotation = 45, ZIndex = 8, Parent = mark })
	UI.stroke(tail, Color3.fromRGB(6, 8, 15), 2, 0)
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.E and talkBtn.Visible and talkNow then
			if not talkNow.quiet then
				Audio.sfx("click")
			end
			talkNow.fn()
		end
	end)
	RunService.Heartbeat:Connect(function()
		local best = nil
		local me = actors["p" .. myId]
		if scene == "town" and me and townHud.Visible and #modalLayer:GetChildren() == 0 then
			local bd = math.huge
			local mp = Vector2.new(me.x, me.y)
			for _, h in townHits do
				-- zone＝その四角の中ならどこでも（近くのほかの相手が先）
				local z = h.zone
				local d = if z then (if mp.X > z[1] and mp.X < z[3] and mp.Y > z[2] and mp.Y < z[4] then 69 else math.huge) else (h.p - mp).Magnitude
				if d < (h.far or 70) and d < bd then
					best, bd = h, d
				end
			end
		end
		if best then
			mark.Position = UDim2.fromOffset(best.p.X, best.p.Y + (best.my or -100) + math.floor(math.sin(os.clock() * 6) * 3 + 0.5))
		end
		if best ~= talkNow then
			talkNow = best
			talkBtn:SetAttribute("quiet", best ~= nil and best.quiet == true)
			mark.Visible = best ~= nil and not best.zone
			if best then
				talkLbl.Text = best.lbl
				talkWho.Text = best.who or ""
				if icImg then
					icImg:Destroy()
					icImg = nil
				end
				icEmo.Text = best.emo or ""
				if best.ic then
					icImg = Sprite.new(best.ic)
					icImg.Size = UDim2.fromOffset(30, 30)
					icImg.AnchorPoint = Vector2.new(0.5, 0.5)
					icImg.Position = UDim2.fromScale(0.5, 0.5)
					icImg.ResampleMode = Enum.ResamplerMode.Default
					icImg.ZIndex = talkBtn.ZIndex + 2
					icImg.Parent = icWell
				end
				if not talkBtn.Visible then
					talkBtn.Visible = true
					UI.pop(talkBtn)
				end
				UI.pop(mark)
			else
				talkBtn.Visible = false
			end
		end
	end)
end

-- バトル HUD
-- 上のバー（WAVE・スキップ・街へ戻る）は画面のいちばん上の段（Roblox のボタンと同じ高さ）に置く
local battleTop = Instance.new("ScreenGui")
battleTop.Name = "BattleTop"
battleTop.ResetOnSpawn = false
battleTop.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
battleTop.DisplayOrder = 6
battleTop.Enabled = false
battleTop.Parent = pgui
local wavePanel = UI.frame({ AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(280, 64), Position = UDim2.new(0.5, 0, 0, 2), BackgroundTransparency = 0.2, Parent = battleTop })
local topBtns = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(268, 34), Position = UDim2.new(1, -4, 0, 2), Parent = battleTop })
do
	local s1, s2 = Instance.new("UIScale"), Instance.new("UIScale")
	s1.Parent = wavePanel
	s2.Parent = topBtns
	-- WAVEの板は、左（Roblox のボタンの右）から右のボタンの手前までの、空いている所のまん中に置く。せまいときは小さくする
	local function sync()
		local k = uiScale.Scale
		s2.Scale = k
		local W = battleTop.AbsoluteSize.X
		local free = W - (268 * k + 4) - 8
		s1.Scale = math.max(0.5, math.min(k, (free - 8) / 280))
		wavePanel.Position = UDim2.fromOffset(math.max(free / 2, 140 * s1.Scale + 4), 2)
		battleTop.Enabled = battleHud.Visible
	end
	battleTop:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(sync)
	battleHud:GetPropertyChangedSignal("Visible"):Connect(sync)
	sync()
end
UI.corner(wavePanel, 8)
UI.stroke(wavePanel, Color3.fromRGB(6, 8, 18), 3, 0.1)
local dunText = UI.text({ Text = "", TextSize = 11, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 3), Parent = wavePanel })
local waveText = UI.text({ Text = "", TextSize = 17, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 17), Parent = wavePanel })
local fevLabel = UI.text({ Text = "協力フィーバー", TextSize = 10, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 12), Position = UDim2.fromOffset(0, 40), Parent = wavePanel })
local fevBg, fevFill = UI.bar(wavePanel, { Size = UDim2.new(1, -24, 0, 7), Position = UDim2.fromOffset(12, 53) }, UI.C.gold)
UI.button({ Name = "tut_quit", Text = "街へ戻る", TextSize = 13, Size = UDim2.fromOffset(90, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.fromRGB(90, 96, 120), Parent = topBtns }, function()
	confirmFn("バトルをやめて街へ戻りますか？", "ここまでのコイン・EXP・たまごを受け取って、リザルトを見てから街へ戻ります。", "街へ戻る", function()
		R.ReturnTown:FireServer("quit")
	end, { kind = "red" })
end)
-- WAVEスキップ：全員がチェックすると敵の出てくる速さだけが×2（タイマー・動きはそのまま）
local myVote = false
local voteBtn
voteBtn = UI.button({ Text = "□ WAVEスキップ", TextSize = 13, Size = UDim2.fromOffset(170, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -98, 0, 0), BackgroundColor3 = Color3.fromRGB(40, 52, 96), Parent = topBtns }, function()
	myVote = not myVote
	R.Vote:FireServer(myVote)
end)

-- レイド：上のまん中にボスの大きなHPバーとブレイクゲージ。床には予兆の赤い範囲
do
	-- ボスのHPバーは上の板（wavePanel）の中、協力フィーバーの段の代わりに入れる（画面のまん中に出すとボスの顔がかくれていた）
	local raidBox = UI.frame({ Name = "RaidBoss", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 36), Visible = false, ZIndex = 3, Parent = wavePanel })
	local raidName = UI.text({ Text = "", Visible = false, Size = UDim2.fromOffset(1, 1), Parent = raidBox }) -- 名前は板の1段目（dunText）に出す
	local raidBg, raidFill = UI.bar(raidBox, { Size = UDim2.new(1, -24, 0, 12), Position = UDim2.fromOffset(12, 2) }, Color3.fromRGB(235, 60, 60))
	local raidPct = UI.text({ Text = "", TextSize = 10, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = raidBg })
	UI.stroke(raidPct, Color3.fromRGB(10, 8, 20), 1.5, 0).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	local raidBrkLbl = UI.text({ Text = "ブレイク", TextSize = 9, TextColor3 = Color3.fromRGB(106, 208, 255), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(96, 12), Position = UDim2.fromOffset(12, 17), Parent = raidBox })
	local _, raidBrk = UI.bar(raidBox, { Size = UDim2.new(1, -116, 0, 5), Position = UDim2.fromOffset(104, 21) }, Color3.fromRGB(106, 208, 255))
	local zoneF = {}
	-- いまのレイドのボスの属性と色（黄金竜は光の演出を金色で）
	RV.el = function(): string
		if RV.inStory then
			return "Dark" -- ストーリーの中ボス・ボスの攻撃は闇の色
		end
		local B = RV.k and RV.R.B[RV.k]
		return (B and B.el) or "Light"
	end
	RV.col = function(): Color3
		if RV.inStory then
			return ELC.Dark or UI.C.gold
		end
		local B = RV.k and RV.R.B[RV.k]
		if B and not B.el then
			return UI.C.gold
		end
		return ELC[(B and B.el) or "Light"] or UI.C.gold
	end
	RV.hud = function(st, e)
		local rd = st.rd
		raidBox.Visible = rd ~= nil and e ~= nil
		-- レイドのときは協力フィーバーの段をかくして、ボスのHPを出す。板も少し高くする
		fevLabel.Visible = not raidBox.Visible
		fevBg.Visible = not raidBox.Visible
		wavePanel.Size = UDim2.fromOffset(280, if raidBox.Visible then 74 else 64)
		RV.inStory = st.sg ~= nil
		RV.sn = st.sn or 1
		local zs = (rd and rd.z) or (st.sg and st.sg.z)
		if not rd and not zs then
			for id, f in zoneF do
				f.f:Destroy()
				zoneF[id] = nil
			end
			return
		end
		if rd and e then
			RV.k = e.k
			local B = RV.R.B[e.k]
			raidName.Text = (if B then B.n else "") .. (if B and B.el then "　" .. G.EL[B.el].n .. "属性" else "")
			local r = math.clamp(e.hp / math.max(1, e.mh), 0, 1)
			raidPct.Text = string.format("%.1f%%", r * 100)
			raidFill.Size = UDim2.fromScale(r, 1)
			raidBrk.Size = UDim2.fromScale(if rd.brk then 1 else (rd.bg or 0) / 100, 1)
			raidBrkLbl.Text = if rd.brk then "BREAK!!　のこり" .. rd.brk .. "秒" else "ブレイク " .. (rd.bg or 0) .. "%"
		end
		-- 予兆の範囲：{ id, 形, x, y, a, b, のこり% }。時間がたつほど中の赤が広がる
		local alive = {}
		for _, z in zs or {} do
			local id = z[1]
			alive[id] = true
			local zf = zoneF[id]
			if not zf then
				local circ = z[2] == "c"
				local sz = if circ then UDim2.fromOffset(z[5] * 2, z[5] * 2) else UDim2.fromOffset(z[5], z[6])
				local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 40, 40), BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(z[3], z[4]), Size = sz, ZIndex = 1, Parent = RV.zoneLayer })
				UI.stroke(f, Color3.fromRGB(255, 70, 70), 2, 0.1)
				local inner = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 50, 30), BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0), ZIndex = 2, Parent = f })
				if circ then
					UI.corner(f, 1000)
					UI.corner(inner, 1000)
				end
				zf = { f = f, inner = inner }
				zoneF[id] = zf
			end
			local p = 1 - (z[7] or 0) / 100
			zf.inner.Size = UDim2.fromScale(p, p)
		end
		for id, zf in zoneF do
			if not alive[id] then
				zf.f:Destroy()
				zoneF[id] = nil
			end
		end
	end
end

-- WAVEスキップの下：ここまでのドロップ（コイン・ダイヤ・たまご・チケット）
local dropPanel = UI.frame({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -74, 0, 40), Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0.25, Parent = topBtns })
UI.corner(dropPanel, 6)
UI.stroke(dropPanel, Color3.fromRGB(6, 8, 18), 2, 0.1)
UI.pad(dropPanel, 6, 0)
local dropSig = ""
-- 拾ったアイテム：その場でアイコンがぽんと出て、自分が拾ったものはドロップ表示へ吸いこまれる
local baitBar: Frame? = nil -- 右下の餌の欄（あとで作る）。餌は拾うとここへ吸いこまれる
local function lootFly(x: number, y: number, icon: string, txt: string, mine: boolean)
	local gui = dropPanel:FindFirstAncestorWhichIsA("ScreenGui")
	if not gui or not ground then
		return
	end
	local p = Instance.new("Frame")
	p.Size = UDim2.fromOffset(0, 0)
	p.Position = UDim2.fromOffset(x, y)
	p.Parent = ground
	local at = p.AbsolutePosition - gui.AbsolutePosition
	p:Destroy()
	local hold = Instance.new("Frame")
	hold.BackgroundTransparency = 1
	hold.AnchorPoint = Vector2.new(0.5, 0.5)
	hold.Size = UDim2.fromOffset(0, 0)
	hold.Position = UDim2.fromOffset(at.X, at.Y)
	hold.ZIndex = 50
	hold.Parent = gui
	local ic = Sprite.new(icon)
	ic.AnchorPoint = Vector2.new(0.5, 0.5)
	ic.Position = UDim2.fromScale(0.5, 0.5)
	ic.Size = UDim2.fromOffset(0, 0)
	ic.ZIndex = 52
	ic.Parent = hold
	local glow = Sprite.new("Icon/glint")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromOffset(0, 0)
	glow.ZIndex = 51
	glow.Parent = hold
	local t = UI.text({ Text = txt, TextSize = 15, TextColor3 = UI.C.gold, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(0, 18), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 53, Parent = hold })
	UI.tween(ic, 0.3, { Size = UDim2.fromOffset(40, 40) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	UI.tween(glow, 0.3, { Size = UDim2.fromOffset(70, 70), Rotation = 45 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	UI.tween(hold, 0.3, { Position = UDim2.fromOffset(at.X, at.Y - 30) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Audio.sfx("coin", 0.1)
	task.delay(0.3, function()
		UI.tween(glow, 0.3, { Size = UDim2.fromOffset(0, 0), Rotation = 90 })
	end)
	task.delay(0.75, function()
		if not hold.Parent then
			return
		end
		t:Destroy()
		if mine and dropPanel.Visible and dropPanel.AbsoluteSize.X > 0 then
			-- ドロップ表示の左はし（コインの所）へ
			local to = dropPanel.AbsolutePosition - gui.AbsolutePosition + Vector2.new(16, dropPanel.AbsoluteSize.Y / 2)
			if string.sub(icon, 1, 10) == "Icon/bait_" and baitBar and baitBar.AbsoluteSize.X > 0 then
				to = baitBar.AbsolutePosition - gui.AbsolutePosition + baitBar.AbsoluteSize / 2
			end
			UI.tween(hold, 0.5, { Position = UDim2.fromOffset(to.X, to.Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			UI.tween(ic, 0.5, { Size = UDim2.fromOffset(18, 18) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.5, function()
				hold:Destroy()
				UI.pop(if string.sub(icon, 1, 10) == "Icon/bait_" and baitBar then baitBar else dropPanel)
				Audio.sfx("coin", 0.1)
			end)
		else
			UI.tween(hold, 0.4, { Position = UDim2.fromOffset(at.X, at.Y - 60) })
			UI.tween(ic, 0.4, { ImageTransparency = 1 })
			task.delay(0.4, function()
				hold:Destroy()
			end)
		end
	end)
end
local function refreshDrops(dr)
	if not dr then
		return
	end
	local cnt, order = {}, {}
	for _, r in dr.e or {} do
		if not cnt[r] then
			table.insert(order, r)
		end
		cnt[r] = (cnt[r] or 0) + 1
	end
	RV.ecoDr = dr -- 省エネ画面に出す
	local sig = dr.c .. "|" .. dr.g .. "|" .. dr.t .. "|" .. table.concat(dr.e or {}, ",")
	if sig == dropSig then
		return
	end
	dropSig = sig
	clearChildren(dropPanel)
	UI.pad(dropPanel, 6, 0)
	UI.hlist(dropPanel, 6)
	local n = 0
	local function chip(icon: string, txt: string, col: Color3)
		n += 1
		local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = n, Parent = dropPanel })
		UI.hlist(f, 2)
		local ic = Sprite.new(icon)
		ic.Size = UDim2.fromOffset(18, 18)
		ic.LayoutOrder = 1
		ic.Parent = f
		UI.text({ Text = txt, TextSize = 12, TextColor3 = col, Size = UDim2.fromOffset(0, 24), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2, Parent = f })
	end
	chip("Icon/coin", Panels.fmt(dr.c), UI.C.gold)
	if dr.g > 0 then
		chip("Icon/gem", Panels.fmt(dr.g), UI.C.gem)
	end
	local RANKS = { "white", "silver", "gold", "red", "pink", "rainbow" }
	for _, r in RANKS do
		if cnt[r] then
			chip("Misc/egg_" .. r, "×" .. cnt[r], UI.C.text)
		end
	end
	if dr.t > 0 then
		chip("Icon/ticket_xmas", "×" .. dr.t, Color3.fromRGB(255, 150, 200))
	end
end

-- 省エネモード：放置するときに。画面をほぼ黒にして、バトルの絵（ワールド）は描かない。
-- 自分の顔・Lv・仲間・WAVE・HP・ここまでのドロップだけを出す。もどるときは下のつまみを右へスライド
do
	local UIS = game:GetService("UserInputService")
	local TS = game:GetService("TweenService")
	local ecoBtn = Instance.new("TextButton")
	ecoBtn.Name = "EcoBtn"
	ecoBtn.Text = ""
	ecoBtn.AutoButtonColor = true
	ecoBtn.BorderSizePixel = 0
	ecoBtn.BackgroundColor3 = Color3.fromRGB(44, 52, 92)
	ecoBtn.AnchorPoint = Vector2.new(1, 0)
	ecoBtn.Position = UDim2.new(1, 0, 0, 40)
	ecoBtn.Size = UDim2.fromOffset(68, 24)
	ecoBtn.Parent = topBtns
	UI.corner(ecoBtn, 6)
	UI.stroke(ecoBtn, Color3.fromRGB(6, 8, 18), 2, 0.1)
	local mi = Sprite.new("Icon/eco_moon")
	mi.ResampleMode = Enum.ResamplerMode.Default
	mi.Size = UDim2.fromOffset(16, 16)
	mi.AnchorPoint = Vector2.new(0, 0.5)
	mi.Position = UDim2.new(0, 5, 0.5, 0)
	mi.Parent = ecoBtn
	UI.text({ Text = "省エネ", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(23, 0), Size = UDim2.new(1, -24, 1, 0), Parent = ecoBtn })

	local gui = Instance.new("ScreenGui")
	gui.Name = "Eco"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.Enabled = false
	gui.Parent = pgui
	-- うしろをかくして、タップを下に通さない（さわると文字が少し明るくなる）
	local bg = Instance.new("TextButton")
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.BorderSizePixel = 0
	bg.BackgroundColor3 = Color3.fromRGB(4, 4, 8)
	bg.Size = UDim2.fromScale(1, 1)
	bg.Parent = gui
	local box = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 300), Parent = bg })
	local sc = Instance.new("UIScale")
	sc.Parent = box
	local dimmers = {}
	local function dimText(t)
		table.insert(dimmers, t)
		return t
	end
	-- 自分の顔・Lv
	local face = Instance.new("ImageLabel")
	face.BackgroundColor3 = Color3.fromRGB(30, 30, 44)
	face.BorderSizePixel = 0
	face.Size = UDim2.fromOffset(52, 52)
	face.Position = UDim2.fromOffset(40, 0)
	face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. myId .. "&w=150&h=150"
	face.ImageTransparency = 0.25
	face.Parent = box
	UI.corner(face, 999)
	local nameT = dimText(UI.text({ Text = "", TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(102, 4), Size = UDim2.fromOffset(200, 20), Parent = box }))
	local partyF = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(102, 26), Size = UDim2.fromOffset(200, 26), Parent = box })
	UI.hlist(partyF, 4)
	local dunT = dimText(UI.text({ Text = "", TextSize = 12, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 16), Parent = box }))
	local waveT = dimText(UI.text({ Text = "", TextSize = 22, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 28), Parent = box }))
	local hpBg, hpF = UI.bar(box, { Size = UDim2.new(1, -60, 0, 8), Position = UDim2.fromOffset(30, 122) }, Color3.fromRGB(60, 170, 90))
	local hpT = dimText(UI.text({ Text = "", TextSize = 12, Position = UDim2.fromOffset(0, 132), Size = UDim2.new(1, 0, 0, 16), Parent = box }))
	local dropT = dimText(UI.text({ Text = "", TextSize = 13, TextColor3 = Color3.fromRGB(220, 190, 110), RichText = true, Position = UDim2.fromOffset(0, 158), Size = UDim2.new(1, 0, 0, 36), TextWrapped = true, Parent = box }))
	-- スライドでもどる
	local track = UI.frame({ BackgroundColor3 = Color3.fromRGB(26, 26, 38), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 220), Size = UDim2.fromOffset(280, 50), Parent = box })
	UI.corner(track, 999)
	UI.stroke(track, Color3.fromRGB(70, 70, 96), 1.5, 0.2)
	local hint = dimText(UI.text({ Text = "スライドでもどる", TextSize = 13, TextColor3 = Color3.fromRGB(150, 150, 175), Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(18, 0), Parent = track }))
	local knob = Instance.new("TextButton")
	knob.Text = ""
	knob.AutoButtonColor = false
	knob.BorderSizePixel = 0
	knob.BackgroundColor3 = Color3.fromRGB(86, 96, 160)
	knob.Size = UDim2.fromOffset(42, 42)
	knob.Position = UDim2.fromOffset(4, 4)
	knob.ZIndex = 3
	knob.Parent = track
	UI.corner(knob, 999)
	local ar = Sprite.new("Icon/eco_arrow")
	ar.ResampleMode = Enum.ResamplerMode.Default
	ar.AnchorPoint = Vector2.new(0.5, 0.5)
	ar.Position = UDim2.fromScale(0.5, 0.5)
	ar.Size = UDim2.fromOffset(22, 22)
	ar.ZIndex = 4
	ar.Parent = knob
	local MAXX = 280 - 46
	local on, drag, dragX0, knobX0 = false, nil, 0, 4
	local offT = nil -- バトルの外に出た時刻（オートの次のバトル待ち）
	local t0 = 0
	local function setOn(v: boolean)
		if on == v then
			return
		end
		on = v
		gui.Enabled = v
		view.Visible = not v -- バトルの絵を描かない（いちばんの省エネ）
		pcall(function()
			RunService:Set3dRenderingEnabled(not v)
		end)
		knob.Position = UDim2.fromOffset(4, 4)
		drag = nil
		if v then
			t0 = os.clock()
			-- 仲間のアイコン
			clearChildren(partyF)
			UI.hlist(partyF, 4)
			for i, uid in (profile and profile.party) or {} do
				for _, m in profile.mons do
					if m.uid == uid then
						local ic = Sprite.new("Mon/" .. m.id, false, m.shiny)
						ic.Size = UDim2.fromOffset(26, 26)
						ic.ImageTransparency = 0.3
						ic.LayoutOrder = i
						ic.Parent = partyF
					end
				end
			end
		end
	end
	RV.ecoOff = function()
		setOn(false)
	end
	ecoBtn.Activated:Connect(function()
		UI.click()
		setOn(true)
	end)
	bg.Activated:Connect(function()
		for _, t in dimmers do
			t.TextTransparency = 0
			TS:Create(t, TweenInfo.new(1.2), { TextTransparency = 0.35 }):Play()
		end
	end)
	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			drag, dragX0, knobX0 = input, input.Position.X, knob.Position.X.Offset
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not drag then
			return
		end
		if input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
			local dx = (input.Position.X - dragX0) / math.max(0.1, sc.Scale)
			knob.Position = UDim2.fromOffset(math.clamp(knobX0 + dx, 4, MAXX), 4)
			hint.TextTransparency = math.clamp((knob.Position.X.Offset - 4) / 120, 0, 1)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if not drag then
			return
		end
		if input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1) then
			drag = nil
			if knob.Position.X.Offset >= MAXX - 8 then
				setOn(false)
			else
				TS:Create(knob, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(4, 4) }):Play()
				hint.TextTransparency = 0.35
			end
		end
	end)
	-- 15分なにもさわらなかったら、バトル中は自動で省エネに入る
	local lastIn = os.clock()
	UIS.InputBegan:Connect(function()
		lastIn = os.clock()
	end)
	UIS.InputChanged:Connect(function(input)
		-- マウスを動かす・指でなぞるだけでも「さわった」（スマホの傾きなどは数えない）
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			lastIn = os.clock()
		end
	end)
	-- 0.5秒ごとに中身を書きかえる。文字は少しずつ動かして画面の焼きつきをふせぐ
	task.spawn(function()
		while true do
			task.wait(0.5)
			if not on and scene == "battle" and os.clock() - lastIn >= 15 * 60 then
				lastIn = os.clock()
				setOn(true)
			end
			if on then
				if scene ~= "battle" then
					-- バトルが終わった：オートで「次へ・くり返し」のときは、次のバトルが始まるまで（30秒まで）省エネのまま待つ。
					-- それ以外（オートで止める・手で街へ）はすぐ消す
					local A = profile and profile.auto
					local autoGo = type(A) == "table" and A.on and (A.af == "next" or A.af == "repeat")
					offT = offT or os.clock()
					if not autoGo or os.clock() - offT > 30 then
						offT = nil
						setOn(false)
					else
						dunT.Text = ""
						waveT.Text = "次のバトルを待っています"
					end
					continue
				end
				offT = nil
				local vs = gui.AbsoluteSize
				sc.Scale = math.clamp(math.min(vs.X / 520, vs.Y / 360), 0.7, 1.6)
				local tt = os.clock() - t0
				box.Position = UDim2.new(0.5, math.floor(math.sin(tt / 40) * 24), 0.5, math.floor(math.cos(tt / 53) * 18))
				nameT.Text = player.DisplayName .. "　Lv " .. ((profile and profile.lv) or 1)
				dunT.Text = dunText.Text
				waveT.Text = waveText.Text
				local h = RV.ecoHp
				if h then
					hpF.Size = UDim2.fromScale(math.clamp(h[1] / math.max(1, h[2]), 0, 1), 1)
					hpT.Text = "HP " .. Panels.fmt(math.max(0, h[1])) .. " / " .. Panels.fmt(h[2])
				end
				local dr = RV.ecoDr
				if dr then
					local ne = #(dr.e or {})
					dropT.Text = "ここまでのドロップ　コイン " .. Panels.fmt(dr.c) .. (if (dr.g or 0) > 0 then "　ダイヤ " .. Panels.fmt(dr.g) else "") .. (if ne > 0 then "　たまご ×" .. ne else "")
				end
			end
		end
	end)
	for _, t in dimmers do
		t.TextTransparency = 0.35
	end
end

-- 左下：自分（HP・魔導書ゲージ・パーティ）
local myCard = UI.frame({ Size = UDim2.fromOffset(300, 112), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), BackgroundTransparency = 0.2, Parent = battleHud })
UI.corner(myCard, 8)
UI.stroke(myCard, Color3.fromRGB(6, 8, 18), 3, 0.1)
local hpLabel = UI.text({ Text = "HP", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 14), Position = UDim2.fromOffset(10, 4), Parent = myCard })
local _, hpFill = UI.bar(myCard, { Size = UDim2.fromOffset(200, 9), Position = UDim2.fromOffset(10, 20) }, UI.C.green)
local gaugeLabel = UI.text({ Text = "魔導書ゲージ", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 14), Position = UDim2.fromOffset(10, 32), Parent = myCard })
local _, gaugeFill = UI.bar(myCard, { Size = UDim2.fromOffset(200, 7), Position = UDim2.fromOffset(10, 47) }, Color3.fromRGB(170, 110, 255))
local spellUntil, spellDesc = 0, "" -- 自分の秘術が効いている間（ボタンに残り秒数を出す）
local spellBtn = UI.button({ Name = "tut_spell", Text = "魔導書", TextSize = 14, Size = UDim2.fromOffset(74, 50), Position = UDim2.fromOffset(218, 4), BackgroundColor3 = UI.C.panel, Parent = myCard }, function()
	R.Spell:FireServer()
end)
local partyRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(282, 48), Position = UDim2.fromOffset(10, 60), Parent = myCard })
-- 左下の上：今かかっている効果（魔導書・エサ・奥義）。アイコン・名前・内容・のこり秒と、へっていくバー
local buffRow = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(300, 44), Position = UDim2.new(0, 8, 1, -126), Parent = battleHud })
UI.hlist(buffRow, 6)
local buffChips = {}
-- ストーリーのバフのカード（ステージのあいだずっと）：効果の上に小さく「アイコン・名前・合計」
buffChips.sr = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(300, 34), Position = UDim2.new(0, 8, 1, -126), Parent = battleHud })
UI.hlist(buffChips.sr, 4)
buffChips.sk = ""
local function refreshBuffs(bf, sc)
	bf = bf or {}
	-- sc：もらったカードの id（同じカードはまとめて合計を出す。回復・ゲージはその場だけなので出さない）
	local cnt, ord = {}, {}
	for _, id in sc or {} do
		local cd = Story.CARDI[id]
		if cd and cd.k ~= "heal" and cd.k ~= "gauge" then
			if not cnt[id] then
				table.insert(ord, id)
			end
			cnt[id] = (cnt[id] or 0) + 1
		end
	end
	local sk = ""
	for _, id in ord do
		sk ..= id .. cnt[id] .. ","
	end
	if sk ~= buffChips.sk then
		buffChips.sk = sk
		for _, c in buffChips.sr:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for i, id in ord do
			local cd = Story.CARDI[id]
			local v = cd.v * cnt[id]
			if cd.k == "dr" then
				v = math.min(0.6, v)
			end
			local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 16, 40), BackgroundTransparency = 0.15, Size = UDim2.fromOffset(94, 32), LayoutOrder = i, Parent = buffChips.sr })
			UI.corner(f, 7)
			UI.stroke(f, cd.c, 1.5, 0.1)
			local img = Sprite.new(cd.i)
			img.Size = UDim2.fromOffset(24, 24)
			img.Position = UDim2.fromOffset(4, 4)
			img.Parent = f
			UI.text({ Text = cd.n, TextSize = 9, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromOffset(62, 12), Position = UDim2.fromOffset(30, 3), Parent = f })
			UI.text({ Text = (if cd.k == "dr" then "-" else "+") .. math.floor(v * 100 + 0.5) .. "%", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(62, 14), Position = UDim2.fromOffset(30, 15), Parent = f })
			UI.pop(f)
		end
	end
	-- 時間のある効果が出ているときは、その上にずらす
	buffChips.sr.Position = UDim2.new(0, 8, 1, if #bf > 0 then -174 else -126)
	for i, x in bf do
		local c = buffChips[i]
		if not c or c.ic ~= x[2] then
			if c then
				c.f:Destroy()
			end
			local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 16, 40), BackgroundTransparency = 0.15, Size = UDim2.fromOffset(146, 42), LayoutOrder = i, Parent = buffRow })
			UI.corner(f, 8)
			UI.stroke(f, UI.C.gold, 1.5, 0.2)
			local img = Sprite.new(x[2])
			img.Size = UDim2.fromOffset(30, 30)
			img.Position = UDim2.fromOffset(5, 4)
			img.Parent = f
			local nm = UI.text({ Text = "", TextSize = 11, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.fromOffset(104, 14), Position = UDim2.fromOffset(38, 3), Parent = f })
			local ds = UI.text({ Text = "", TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(104, 13), Position = UDim2.fromOffset(38, 17), Parent = f })
			local _, fill = UI.bar(f, { Size = UDim2.fromOffset(136, 4), Position = UDim2.fromOffset(5, 35) }, Color3.fromRGB(255, 210, 90))
			c = { f = f, ic = x[2], nm = nm, ds = ds, fill = fill }
			buffChips[i] = c
			UI.pop(f)
		end
		c.nm.Text = x[1]
		c.ds.Text = x[5] .. "　のこり" .. math.ceil(x[3]) .. "秒"
		c.fill.Size = UDim2.fromScale(math.clamp(x[3] / math.max(0.1, x[4]), 0, 1), 1)
		c.f.BackgroundColor3 = if x[3] <= 3 then Color3.fromRGB(70, 20, 30) else Color3.fromRGB(20, 16, 40)
	end
	for i = #bf + 1, #buffChips do
		buffChips[i].f:Destroy()
		buffChips[i] = nil
	end
end
local downText = UI.text({ Text = "", TextSize = 20, TextColor3 = UI.C.red, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.3), Visible = false, Parent = battleHud })
local banner = UI.text({ Text = "", TextSize = 36, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromScale(0, 0.24), TextTransparency = 1, Parent = root })
local bannerSub = UI.text({ Text = "", TextSize = 15, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0.24, 46), TextTransparency = 1, Parent = root })

-- 右下：餌
local itemBar = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(8 * 50, 58), Position = UDim2.new(1, -8, 1, -8), Parent = battleHud })
baitBar = itemBar
local itemBtns = {}
local BAIT_ORDER = { "normal", "good", "super", "Fire", "Water", "Grass", "Light", "Dark" }

local bannerId = 0
local function showBanner(txt: string, sub: string?, col: Color3?)
	bannerId += 1
	local my = bannerId
	banner.Text = txt
	banner.TextColor3 = col or UI.C.gold
	banner.TextTransparency = 0
	bannerSub.Text = sub or ""
	bannerSub.TextTransparency = 0
	for _, l in { banner, bannerSub } do
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			st.Transparency = 0.2
		end
	end
	UI.pop(banner)
	task.delay(1.4, function()
		if bannerId == my then
			for _, l in { banner, bannerSub } do
				UI.tween(l, 0.4, { TextTransparency = 1 })
				local st = l:FindFirstChildOfClass("UIStroke")
				if st then
					UI.tween(st, 0.4, { Transparency = 1 })
				end
			end
		end
	end)
end

-- トースト
local toastLabel = UI.text({ Text = "", TextSize = 15, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(380, 32), Position = UDim2.new(0.5, 0, 0, 74), BackgroundTransparency = 0.15, BackgroundColor3 = UI.C.panel, Visible = false, ZIndex = 40, Parent = root })
UI.corner(toastLabel, 10)
local toastId = 0
local toastIc: ImageLabel? = nil
local function toast(txt: string, ic: string?)
	toastId += 1
	local my = toastId
	toastLabel.Text = txt
	if toastIc then
		toastIc:Destroy()
		toastIc = nil
	end
	if ic then
		-- 文字の左にアイコン（絵文字は使わない）
		local w = game:GetService("TextService"):GetTextSize(txt, 15, toastLabel.Font, Vector2.new(2000, 40)).X
		local t = Sprite.new(ic)
		t.Size = UDim2.fromOffset(22, 22)
		t.ResampleMode = Enum.ResamplerMode.Default
		t.AnchorPoint = Vector2.new(1, 0.5)
		t.Position = UDim2.new(0.5, -math.min(w, 360) / 2 - 4, 0.5, 0)
		t.ZIndex = toastLabel.ZIndex + 1
		t.Parent = toastLabel
		toastIc = t
	end
	toastLabel.Visible = true
	UI.pop(toastLabel)
	task.delay(2.2, function()
		if toastId == my then
			toastLabel.Visible = false
		end
	end)
end
local storyHud
do
	-- ストーリー：画面クリアでバフのカードを3枚。1枚えらぶと、全員そろったところで次の画面へ自動で進む
	local pkDim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), Visible = false, ZIndex = 29, Parent = battleHud })
	local pkBox = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(500, 250), Position = UDim2.fromScale(0.5, 0.47), Visible = false, ZIndex = 30, Parent = battleHud })
	local pkTitle = UI.text({ Text = "", TextSize = 20, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 26), ZIndex = 31, Parent = pkBox })
	local pkRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 220), Position = UDim2.fromOffset(0, 34), ZIndex = 31, Parent = pkBox })
	UI.hlist(pkRow, 14, true)
	local pkKey, pkCards, pkBusy = "", {}, false
	local function pkDraw(pk)
		local key = table.concat(pk.o, ",")
		if key ~= pkKey then
			pkKey = key
			pkBusy = false
			for _, c in pkCards do
				c:Destroy()
			end
			pkCards = {}
			for i, id in pk.o do
				local cd = Story.CARDI[id]
				if not cd then
					continue
				end
				local c = Instance.new("TextButton")
				c.Text = ""
				c.AutoButtonColor = true
				c.BorderSizePixel = 0
				c.BackgroundColor3 = Color3.fromRGB(24, 20, 44)
				c.Size = UDim2.fromOffset(146, 204)
				c.ClipsDescendants = true
				c.LayoutOrder = i
				c.ZIndex = 32
				c.Parent = pkRow
				UI.corner(c, 8)
				UI.stroke(c, cd.c, 3, 0)
				-- 上：カードの絵（Card/<id>。正方形を上下少し切って出す）
				local art = Sprite.new("Card/" .. id)
				art.Size = UDim2.new(1, 0, 0, 134)
				art.ScaleType = Enum.ScaleType.Crop
				art.ZIndex = 32
				art.Parent = c
				UI.corner(art, 8)
				UI.text({ Text = cd.n, TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 138), ZIndex = 33, Parent = c })
				UI.text({ Text = cd.d, TextSize = 13, TextWrapped = true, Size = UDim2.new(1, -12, 0, 36), Position = UDim2.fromOffset(6, 164), ZIndex = 33, Parent = c })
				-- 端末によっては Activated が来ない（指が少し動くと取り消される）ので、さわった時に決める
				local function choose()
					if pkBusy or (lastState and lastState.me and lastState.me.pk and lastState.me.pk.c) then
						return
					end
					pkBusy = true
					UI.pop(c)
					Audio.sfx("pon")
					local my = pkKey
					task.delay(3, function()
						-- 返事が来ないまま：もう一度えらべるように
						if pkKey == my and not (lastState and lastState.me and lastState.me.pk and lastState.me.pk.c) then
							pkBusy = false
						end
					end)
					local ok, res = pcall(function()
						return R.Pick:InvokeServer(i)
					end)
					if not ok or (res and res.err) then
						pkBusy = false
						toast(if ok then res.err else "もう一度タップしてね")
					end
				end
				c.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
						choose()
					end
				end)
				c.Activated:Connect(choose)
				pkCards[i] = c
				c.Name = "tut_card" .. i
			end
		end
		for i, c in pkCards do
			local off = pk.c ~= nil and pk.c ~= i
			c.BackgroundTransparency = if off then 0.55 else 0
			for _, d in c:GetDescendants() do
				if d:IsA("ImageLabel") then
					d.ImageTransparency = if off then 0.6 else 0
				elseif d:IsA("TextLabel") then
					d.TextTransparency = if off then 0.6 else 0
				end
			end
			c.Size = UDim2.fromOffset(if pk.c == i then 154 else 146, if pk.c == i then 212 else 204)
		end
		if pk.c then
			pkTitle.Text = if pk.w > 0 then "ほかの人を待っています（あと " .. pk.w .. " 人）　" .. pk.t .. " 秒" else "次の画面へ！"
		else
			pkTitle.Text = "バフのカードを1枚えらぼう　" .. pk.t .. " 秒"
		end
	end
	-- ストーリー：全員倒れたらコンティニュー（ダイヤでその画面から全員復活）
	local contBox = UI.frame({ BackgroundColor3 = Color3.fromRGB(14, 10, 30), BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(340, 170), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = 40, Parent = battleHud })
	UI.corner(contBox, 12)
	UI.stroke(contBox, UI.C.gold, 2, 0.2)
	UI.text({ Text = "全滅…", TextSize = 24, TextColor3 = UI.C.red, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 10), ZIndex = 41, Parent = contBox })
	local contMsg = UI.text({ Text = "", TextSize = 13, TextWrapped = true, Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 44), ZIndex = 41, Parent = contBox })
	local contRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -20, 0, 40), Position = UDim2.new(0, 10, 1, -54), ZIndex = 41, Parent = contBox })
	UI.hlist(contRow, 10, true)
	local contBusy = false
	local contBtn = UI.btn(contRow, { text = "コンティニュー", kind = "green", size = UDim2.fromOffset(170, 40), order = 1 }, function()
		if contBusy then
			return
		end
		contBusy = true
		local res = R.Cont:InvokeServer()
		contBusy = false
		if res and res.err then
			toast(res.err)
		end
	end)
	UI.btn(contRow, { text = "あきらめる", kind = "sub", size = UDim2.fromOffset(120, 40), order = 2 }, function()
		contBox.Visible = false
		R.ReturnTown:FireServer(nil)
	end)
	-- バトル中：上のパネルの下に、このステージの目的
	local goalLbl = UI.text({ Text = "", TextSize = 12, TextColor3 = UI.C.gold, BackgroundTransparency = 0.3, BackgroundColor3 = Color3.fromRGB(16, 12, 34), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, 20), AutomaticSize = Enum.AutomaticSize.X, Position = UDim2.new(0.5, 0, 1, 4), Visible = false, Parent = wavePanel })
	UI.pad(goalLbl, 10, 0)
	UI.corner(goalLbl, 6)
	-- 中ボス・ボスの画面になったら、ルミナが左上で一言（3.5秒）
	local say = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 14, 40), BackgroundTransparency = 0.1, Size = UDim2.fromOffset(300, 58), Position = UDim2.fromOffset(10, 96), Visible = false, ZIndex = 20, Parent = battleHud })
	UI.corner(say, 10)
	UI.stroke(say, Color3.fromRGB(150, 230, 130), 2, 0)
	local sayIc = Sprite.new("Icon/lumina_face")
	sayIc.Size = UDim2.fromOffset(46, 46)
	sayIc.Position = UDim2.fromOffset(6, 6)
	sayIc.ZIndex = 21
	sayIc.Parent = say
	local sayTx = UI.text({ Text = "", TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -64, 1, -8), Position = UDim2.fromOffset(58, 4), ZIndex = 21, Parent = say })
	local sayKey, sayN = "", 0
	local function luminaSay(t: string)
		sayN += 1
		local my = sayN
		sayTx.Text = t
		say.Visible = true
		UI.pop(say)
		task.delay(3.5, function()
			if sayN == my then
				say.Visible = false
			end
		end)
	end
	storyHud = function(st)
		local sg = st.sg
		if not sg then
			sayKey = ""
			say.Visible = false
		end
		local gk = sg and string.match(tostring(st.did or ""), "^S:[^:]*:(%d+%-%d+)$")
		local gc, gs = string.match(gk or "", "^(%d+)%-(%d+)$")
		local gsd = gc and Story.CH[tonumber(gc)] and Story.CH[tonumber(gc)].st[tonumber(gs)]
		goalLbl.Visible = gsd ~= nil and gsd.goal ~= nil and not st.over
		goalLbl.Text = if gsd and gsd.goal then "目的：" .. gsd.goal else ""
		local sk = (gk or "") .. ":" .. tostring(sg and sg.i or 0)
		if gsd and sg and sk ~= sayKey then
			sayKey = sk
			local sc = gsd.scr[sg.i]
			if sc and sc.say then
				luminaSay(sc.say)
			elseif sc and sc.boss then
				luminaSay("ボスだよ！ 魔導書のゲージをためて、一気にいこう！")
			elseif sc and sc.el then
				luminaSay("大きい子が来る！ みんなで集中して攻撃して！")
			end
		end
		local pk = st.me and st.me.pk
		local pkWas = pkBox.Visible
		pkBox.Visible = pk ~= nil and sg ~= nil and sg.ct == nil and not st.over
		pkDim.Visible = pkBox.Visible
		if pkBox.Visible and not pkWas and RV.autoBox then
			RV.autoBox.Visible = false -- オートの設定がカードにかぶらないように閉じる
		end
		if pk and pkBox.Visible then
			pkDraw(pk)
		end
		contBox.Visible = sg ~= nil and sg.ct ~= nil and not st.over
		if sg and sg.ct then
			contMsg.Text = "ダイヤ " .. (sg.cc or 0) .. " でコンティニュー（この画面から全員復活）\n残り " .. sg.ct .. " 秒"
			local _ = contBtn
		end
	end
end

-- オート：右下の小さなボタン。タップで設定（オンオフ・移動・カード・魔導書・エサ・クリアのあと）
do
	local DEF = { on = false, ou = true, mv = true, cd = true, sp = true, hl = true, bt = false, af = "stop" }
	local function cur()
		local A = table.clone(DEF)
		local p = profile and profile.auto
		if type(p) == "table" then
			for k, v in p do
				A[k] = v
			end
		end
		return A
	end
	local function send(A)
		if profile then
			profile.auto = A
		end
		R.Auto:FireServer(A)
	end
	-- ボタンはオートの絵（青い四角に矢印2本）。下に小さく「AUTO」／オンのときは「ON」
	local autoBtn = Instance.new("ImageButton")
	autoBtn.Name = "AutoBtn"
	autoBtn.BackgroundTransparency = 1
	autoBtn.AnchorPoint = Vector2.new(1, 1)
	autoBtn.Size = UDim2.fromOffset(58, 58)
	autoBtn.Position = UDim2.new(1, -82, 1, -108)
	Sprite.apply(autoBtn :: any, "Icon/btn_auto")
	local autoShown = "Icon/btn_auto"
	autoBtn.Parent = battleHud
	local aRing = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 4, 1, 4), Position = UDim2.fromOffset(-2, -2), Visible = false, Parent = autoBtn })
	UI.corner(aRing, 6)
	UI.stroke(aRing, Color3.fromRGB(120, 255, 140), 2, 0)
	local aTx = UI.text({ Text = "AUTO", TextSize = 10, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 13), Position = UDim2.new(0.5, 0, 1, 1), Parent = autoBtn })
	local box = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 12, 34), BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(280, 296), Position = UDim2.new(1, -82, 1, -172), Visible = false, Active = true, ZIndex = 45, Parent = battleHud })
	RV.autoBox = box
	UI.corner(box, 10)
	UI.stroke(box, UI.C.gold, 2, 0.2)
	local function draw()
		for _, c in box:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local A = cur()
		UI.text({ Text = "オートの設定", TextSize = 15, TextColor3 = UI.C.gold, Size = UDim2.new(1, -40, 0, 26), Position = UDim2.fromOffset(12, 6), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 46, Parent = box })
		UI.button({ Text = "×", TextSize = 16, Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -32, 0, 6), BackgroundColor3 = UI.C.red, ZIndex = 46, Parent = box }, function()
			box.Visible = false
		end)
		local y = 38
		local function row(key: string, label: string, big: boolean?)
			local on = A[key] == true
			UI.text({ Text = label, TextSize = if big then 14 else 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(180, 26), Position = UDim2.fromOffset(12, y), ZIndex = 46, Parent = box })
			UI.button({ Text = if on then "ON" else "OFF", TextSize = 12, Size = UDim2.fromOffset(62, 24), Position = UDim2.new(1, -74, 0, y + 1), BackgroundColor3 = if on then UI.C.green else Color3.fromRGB(70, 66, 90), ZIndex = 46, Parent = box }, function()
				A[key] = not on
				send(A)
				draw()
			end)
			y += if big then 34 else 28
		end
		local story = RV.storyOn == true
		row("on", "オートプレイ", true)
		row("ou", "奥義も自動で使う") -- OFF：オートプレイ中でも奥義はボタンで
		row("mv", "敵に近づいて戦う")
		if story then
			row("cd", "バフのカードをえらぶ") -- カードはストーリーだけ
		end
		row("sp", "魔導書を使う")
		row("hl", "回復のエサ（HP40%以下）")
		row("bt", "攻撃のエサを使う")
		-- ダンジョン：クリア後の設定はいらないので、窓を短くする
		box.Size = UDim2.fromOffset(280, if story then 296 else y + 10)
		if not story then
			return
		end
		UI.text({ Text = "ストーリーのクリア後", TextSize = 11, TextColor3 = UI.C.lav, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(250, 16), Position = UDim2.fromOffset(12, y + 2), ZIndex = 46, Parent = box })
		y += 20
		local AF = { { "stop", "とめる" }, { "repeat", "くり返す" }, { "next", "次へ進む" } }
		for i, o in AF do
			local on = A.af == o[1]
			UI.button({ Text = o[2], TextSize = 11, TextScaled = false, Size = UDim2.fromOffset(82, 32), Position = UDim2.fromOffset(12 + (i - 1) * 86, y), BackgroundColor3 = if on then UI.C.green else Color3.fromRGB(70, 66, 90), ZIndex = 46, Parent = box }, function()
				A.af = o[1]
				send(A)
				draw()
			end)
		end
	end
	autoBtn.Activated:Connect(function()
		UI.click()
		box.Visible = not box.Visible
		if box.Visible then
			draw()
		end
	end)
	-- ボタンの見た目：オンのときは緑で、ぐるぐるが回る
	local lastMode = ""
	task.spawn(function()
		while true do
			local dt = task.wait()
			local on = profile ~= nil and type(profile.auto) == "table" and profile.auto.on == true
			-- オートのボタンはストーリーとダンジョン（レイドはなし）。モードが変わったら設定の窓は閉じる
			autoBtn.Visible = RV.autoOk == true
			local mode = if RV.storyOn then "s" elseif RV.autoOk then "d" else "x"
			if mode ~= lastMode then
				lastMode = mode
				box.Visible = false
			end
			aRing.Visible = false
			local aImg = if on then "Icon/btn_auto_on" else "Icon/btn_auto"
			if aImg ~= autoShown then
				autoShown = aImg
				Sprite.apply(autoBtn :: any, aImg)
			end
			aTx.Text = if on then "AUTO ON" else "AUTO"
			aTx.TextColor3 = if on then Color3.fromRGB(255, 214, 90) else UI.C.lav
			if on then
				-- オン：ふちが少し明るくなったり暗くなったり
				local st = aRing:FindFirstChildOfClass("UIStroke")
				if st then
					st.Transparency = 0.3 + 0.3 * math.sin(os.clock() * 4)
				end
			end
			local _ = dt
		end
	end)
end

--------------------------------------------------------------------------------
-- 窓（画面からはみ出さない大きさにする）
local modal: Frame? = nil
local modalOnClose: (() -> ())? = nil
local function closeModal()
	if modal then
		modal:Destroy()
		modal = nil
	end
	local f = modalOnClose
	modalOnClose = nil
	if f then
		f()
	end
end
local walletBox: Frame? = nil
local function walletDraw()
	local wb = walletBox
	if not (wb and wb.Parent and profile) then
		return
	end
	for _, c in wb:GetChildren() do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	for i, k in { "coin", "gem" } do
		local pill = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.25, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), LayoutOrder = i, Parent = wb })
		UI.corner(pill, 11)
		UI.stroke(pill, Color3.new(1, 1, 1), 1, 0.9)
		UI.pad(pill, 6, 0, 9, 0)
		local pf = UI.price(pill, k, if k == "coin" then profile.coins else profile.gems, 12)
		pf.Position = UDim2.fromOffset(0, 2)
	end
end
local function openModal(title: string, wantW: number, wantH: number, onClose: (() -> ())?): (Frame, Frame, number, number)
	closeModal()
	local shade = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), Active = true, Parent = modalLayer })
	modal = shade
	modalOnClose = onClose
	local w = math.min(wantW, W - 16)
	local h = math.min(wantH + 54, H - 12)
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, UI.C.win, UI.C.win2)
	UI.corner(box, 8)
	-- ドット絵っぽい窓：黒い太ふち＋内側の明るいふち＋タイトルの帯
	UI.stroke(box, Color3.fromRGB(6, 8, 18), 3, 0)
	local rim = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), ZIndex = 0, Parent = box })
	UI.corner(rim, 6)
	UI.stroke(rim, UI.C.rim, 2, 0.35)
	local tbar = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, -10, 0, 36), Position = UDim2.fromOffset(5, 5), ZIndex = 0, Parent = box })
	UI.grad(tbar, UI.C.bar, UI.C.bar2)
	UI.corner(tbar, 5)
	UI.frame({ BackgroundColor3 = Color3.fromRGB(6, 8, 18), BackgroundTransparency = 0.3, Size = UDim2.new(1, 0, 0, 3), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Parent = tbar })
	UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, Size = UDim2.new(1, -10, 0, 2), Position = UDim2.fromOffset(5, 3), Parent = tbar })
	UI.text({ Text = title, TextSize = 19, Size = UDim2.new(1, -250, 0, 32), Position = UDim2.fromOffset(16, 6), TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = box })
	-- 右上：赤い四角の閉じるボタン
	local x = Instance.new("TextButton")
	x.Name = "tut_close"
	x.Text = "×"
	x.Font = UI.FONT
	x.TextSize = 26
	x.TextColor3 = Color3.new(1, 1, 1)
	x.BackgroundColor3 = Color3.fromRGB(226, 64, 64)
	x.Size = UDim2.fromOffset(32, 30)
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -8, 0, 7)
	x.Parent = box
	UI.corner(x, 5)
	UI.stroke(x, Color3.fromRGB(6, 8, 18), 2.5, 0)
	UI.bevel(x, nil, 4)
	local xs = Instance.new("UIStroke")
	xs.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	xs.Thickness = 1.5
	xs.Parent = x
	x.Activated:Connect(UI.click)
	x.Activated:Connect(closeModal)
	local wb = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -50, 0, 11), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), Parent = box })
	UI.hlist(wb, 6)
	walletBox = wb
	walletDraw()
	local body = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, -54), Position = UDim2.fromOffset(12, 47), Parent = box })
	-- 閉じるボタンの当たり判定を大きく（見た目より広い透明なボタンを上にかぶせる。スマホで押しやすく）
	local xh = Instance.new("TextButton")
	xh.Name = "CloseHit"
	xh.Text = ""
	xh.BackgroundTransparency = 1
	xh.AnchorPoint = Vector2.new(1, 0)
	xh.Size = UDim2.fromOffset(64, 50)
	xh.Position = UDim2.new(1, 6, 0, -6)
	xh.ZIndex = 30
	xh.Parent = box
	xh.Activated:Connect(UI.click)
	xh.Activated:Connect(closeModal)
	UI.pop(box)
	return box, body, w - 24, h - 54
end

-- 確認（ワンクッション）。opts = { kind = "gold"|"red"|"sub", price = {"coin"|"gem", n} }
local confirmBox: Frame? = nil
local function confirm(title: string, msg: string?, okText: string, onOk: () -> (), opts)
	opts = opts or {}
	if confirmBox then
		confirmBox:Destroy()
	end
	local shade = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), Active = true, Parent = confirmLayer })
	confirmBox = shade
	local function close()
		if confirmBox == shade then
			confirmBox = nil
		end
		shade:Destroy()
	end
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(340, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.new(1, 1, 1), Parent = shade })
	UI.grad(box, UI.C.win, UI.C.win2)
	UI.corner(box, 8)
	UI.stroke(box, Color3.fromRGB(6, 8, 18), 3, 0)
	UI.pad(box, 18, 16)
	local l = UI.vlist(box, 10)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UI.text({ Text = title, TextSize = 16, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 1, Parent = box })
	if msg and msg ~= "" then
		UI.text({ Text = msg, RichText = true, TextSize = 12, TextColor3 = UI.C.lav, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 14), LayoutOrder = 2, Parent = box })
	end
	if opts.price then
		local pr = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.4, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), LayoutOrder = 3, Parent = box })
		UI.corner(pr, 13)
		UI.pad(pr, 12, 0)
		local pf = UI.price(pr, opts.price[1], opts.price[2], 15)
		pf.Position = UDim2.fromOffset(0, 3)
	end
	local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 4, Parent = box })
	UI.btn(row, { text = "やめる", kind = "sub", ts = 13, size = UDim2.new(0.4, -4, 1, 0) }, close)
	UI.btn(row, { text = okText, kind = opts.kind or "gold", ts = 14, size = UDim2.new(0.6, -4, 1, 0), pos = UDim2.new(0.4, 4, 0, 0) }, function()
		close()
		onOk()
	end)
	UI.pop(box)
end
confirmFn = confirm
-- 確認の窓と同じ層に、暗い幕を1枚出す（クラスロールの結果など）
local function overlay()
	if confirmBox then
		confirmBox:Destroy()
	end
	local shade = UI.frame({ BackgroundColor3 = Color3.fromRGB(11, 8, 20), BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), Active = true, Parent = confirmLayer })
	confirmBox = shade
	return shade, function()
		if confirmBox == shade then
			confirmBox = nil
		end
		shade:Destroy()
	end
end

--------------------------------------------------------------------------------
-- サーバーへのお願い
local function act(action: string, a, b)
	local v = profVer
	local res = R.Act:InvokeServer(action, a, b)
	if not res then
		toast("うまくいきませんでした")
		return nil
	end
	if res.err then
		toast(res.err)
		return res
	end
	local t0 = os.clock()
	while profVer == v and os.clock() - t0 < 1.5 do
		task.wait()
	end
	Panels.refresh()
	return res
end
-- マイルーム（client/Home.luau）にわたすもの。自分の見た目・ペットは、入る前の街の様子から（部屋にいるあいだは街の一覧に出ない）
RV.homeCtx = function()
	local me = nil
	if lastState and lastState.scene == "town" then
		for _, p in lastState.pl do
			if p.u == myId then
				me = p
			end
		end
	end
	return {
		act = act,
		prof = function()
			return profile
		end,
		toast = toast,
		confirm = confirm,
		townHud = townHud,
		scene = function()
			return scene
		end,
		av = me and me.av,
		-- いまの自分の見た目（部屋の中で着替えたとき用）
		myAv = function()
			return profile and profile.av and Panels.avKey(profile.av, profile.weapon)
		end,
		pet = me and me.pet,
		ps = me and me.ps,
		name = player.DisplayName,
		closet = function()
			OPENERS.cloth()
		end,
		monSize = monSize,
		open = openModal,
		close = closeModal,
		stamp = function()
			if RV.stampOpen then
				RV.stampOpen()
			end
		end,
	}
end
-- 雪合戦：向いている方（だれもいないとき）をつけて投げる
-- ためている雪玉を、その人の頭の上に出す（自分も、まわりの人も）。pw() が nil を返すか4秒たつと消える
RV.holdBall = function(uid: number, pw: () -> number?)
	local ball = Sprite.new("Misc/snowball")
	ball.AnchorPoint = Vector2.new(0.5, 1)
	ball.ZIndex = 4000
	ball.Size = UDim2.fromOffset(0, 0)
	ball.Parent = actorsLayer
	local t0 = os.clock()
	local cn
	cn = RunService.Heartbeat:Connect(function()
		local a = actors["p" .. uid]
		local p = pw()
		if p == nil or not a or os.clock() - t0 > 4 then
			cn:Disconnect()
			ball:Destroy()
			if uid == myId and os.clock() - t0 > 4 then
				RV.holdT = nil
			end
			return
		end
		local sz = math.floor(14 * (1 + 1.6 * p) + 0.5)
		ball.Size = UDim2.fromOffset(sz, sz)
		-- いっぱいまでためたら少しふるえる
		local sh = if p >= 1 then (math.floor(os.clock() * 30) % 2) * 2 - 1 else 0
		ball.Position = UDim2.fromOffset(a.x + sh, a.y - 98)
	end)
end
RV.otherHold = {} -- ほかの人がためはじめた時刻（投げたら消す）
-- 長押しの力（0〜1）：0.15秒より長く押すとたまりはじめ、1.2秒でいっぱい
RV.holdPow = function(): number
	if not RV.holdT then
		return 0
	end
	return math.clamp((os.clock() - RV.holdT - 0.15) / 1.05, 0, 1)
end
RV.snowAct = function(pw: number?)
	local me = actors["p" .. myId]
	task.spawn(function()
		local res = R.Act:InvokeServer("snow", if me and me.flip then -1 else 1, pw or 0)
		if res and res.err then
			toast(res.err)
		end
	end)
end
-- 顔ハメパネル（街の広場）。join＝空いている穴へ、snap＝撮影（まわりのみんなに 3・2・1）
RV.photoAct = function(op: string)
	task.spawn(function()
		local res = R.Act:InvokeServer("photo", op)
		if res and res.err then
			toast(res.err)
		end
	end)
end
local function roomOp(op: string, ...)
	local res = R.Room:InvokeServer(op, ...)
	if res and res.err then
		toast(res.err)
	end
	return res
end

Panels.init({
	prof = function()
		return profile
	end,
	act = act,
	room = roomOp,
	rooms = function()
		return rooms
	end,
	toast = toast,
	confirm = confirm,
	overlay = overlay,
	stamp = function()
		if RV.stampOpen then
			RV.stampOpen()
		end
	end,
	grpJoin = function(): (boolean, string?)
		if RV.grpJoin then
			return RV.grpJoin()
		end
		return false, nil
	end,
	open = openModal,
	close = closeModal,
	now = now,
	myId = myId,
	rank = function(cat, bk, weekly)
		local ok, res = pcall(function()
			return R.Rank:InvokeServer(cat, bk, weekly)
		end)
		return if ok then res else { err = "読みこめませんでした" }
	end,
	banner = showBanner,
	-- オート：ストーリーのリザルトから、街へもどってすぐ次の出撃（ひとりのルームを作って出撃）
	autoStory = function(ch: number, st: number)
		R.ReturnTown:FireServer(nil)
		task.spawn(function()
			for _ = 1, 50 do
				if scene == "town" then
					break
				end
				task.wait(0.1)
			end
			task.wait(0.4)
			local r = R.Room:InvokeServer("story", ch, st, 1)
			if not (r and r.ok) then
				toast((r and r.err) or "出撃できませんでした")
				return
			end
			R.Room:InvokeServer("ready", true)
			local r2 = R.Room:InvokeServer("start")
			if r2 and r2.err then
				toast(r2.err)
			end
		end)
	end,
	-- ストーリーのオート（協力）：ルームに残って、全員が同じステージをたのんだらみんなで出撃。そろわなければ20秒でひとりで出撃
	autoStoryTeam = function(ch: number, st: number)
		R.ReturnTown:FireServer("room")
		task.spawn(function()
			for _ = 1, 50 do
				if scene == "town" then
					break
				end
				task.wait(0.1)
			end
			task.wait(0.3)
			local r = R.Room:InvokeServer("autoNext", ch, st)
			if r and r.ok then
				toast("仲間を待っています（そろったらみんなで出撃）")
				for _ = 1, 200 do
					if scene ~= "town" then
						return
					end
					task.wait(0.1)
				end
				if scene ~= "town" then
					return
				end
				toast("そろわなかったので、ひとりで出撃します")
			end
			R.Room:InvokeServer("leave")
			local r2 = R.Room:InvokeServer("story", ch, st, 1)
			if not (r2 and r2.ok) then
				toast((r2 and r2.err) or "出撃できませんでした")
				return
			end
			R.Room:InvokeServer("ready", true)
			local r3 = R.Room:InvokeServer("start")
			if r3 and r3.err then
				toast(r3.err)
			end
		end)
	end,
	returnTown = function(stay)
		R.ReturnTown:FireServer(if stay == "story" then nil else stay)
		if stay == "story" then
			-- ストーリーのリザルトから：街にもどったらステージをえらぶ画面
			task.delay(1.2, function()
				if scene == "town" then
					Panels.story()
				end
			end)
		elseif stay == "room" then
			task.delay(0.8, function()
				if rooms and rooms.mine then
					Panels.room()
				end
			end)
		end
	end,
})

-- チュートリアル：見たいもの（今の画面・開いている窓・WAVE など）と、指すボタン
tutLayer = function()
	return root
end
Tutorial.init({
	root = root,
	scale = function()
		return math.max(uiScale.Scale, 0.01)
	end,
	prof = function()
		return profile
	end,
	scene = function()
		return scene
	end,
	panel = function()
		return Panels.current
	end,
	wave = function()
		return (lastState and lastState.wave) or 0
	end,
	talking = function()
		return Panels.talking == true
	end,
	coop = function()
		return Panels.lastCoop == true
	end,
	-- ストーリー：バフのカードが出ている（えらんだら c が入る）
	pick = function()
		return lastState and lastState.me and lastState.me.pk
	end,
	hatchBusy = function()
		return Hatch.busy()
	end,
	confirmOpen = function()
		return confirmBox ~= nil
	end,
	act = act,
	-- 指すボタンを名前で探す（"hud:出撃" は街のボタン、ほかは画面の中から）。見えているものだけ
	find = function(k: string)
		local b
		if string.sub(k, 1, 4) == "hud:" then
			b = tutT[string.sub(k, 5)]
		else
			b = hud:FindFirstChild(k, true) or battleTop:FindFirstChild(k, true)
		end
		if not (b and b:IsA("GuiObject")) then
			return nil
		end
		local g: Instance? = b
		while g and g:IsA("GuiObject") do
			if not g.Visible then
				return nil
			end
			g = g.Parent
		end
		local sg = b:FindFirstAncestorOfClass("ScreenGui")
		if sg and not sg.Enabled then
			return nil
		end
		return b
	end,
	toast = toast,
	confirm = confirm,
})

--------------------------------------------------------------------------------
-- プロフィール
local function refreshProfile()
	if not profile then
		return
	end
	lvText.Text = "Lv " .. profile.lv
	local C = G.CL[profile.cls] or G.CL.BeastTamer
	clsText.Text = C.n .. "の心"
	clsText.TextColor3 = hex(C.c)
	expFill.Size = UDim2.fromScale(math.clamp(profile.exp / Bal.expNext(profile.lv), 0, 1), 1)
	coinText.Text = Panels.fmt(profile.coins)
	gemText.Text = tostring(profile.gems)
	walletDraw()
	saveNote.Text = if canSave then "" else "セーブ：オフ（Studio の API アクセスがオフ）"
	local ready = 0
	for _, e in profile.eggs do
		local l = Panels.eggLeft(e)
		if l and l <= 0 then
			ready += 1
		end
	end
	eggBadge.Visible = ready > 0
	eggBadge.Text = tostring(ready)
	-- イベント：受け取れる数とクエストの札
	local ev = Daily.count(profile)
	do
		local _, _, ok = MQ.cur(profile, Monsters)
		if ok then
			ev += 1
		end
	end
	ev += Panels.achReady(profile) -- ストーリーの実績（受け取れるもの）
	evBadge.Visible = ev > 0
	evBadge.Text = tostring(ev)
	-- 図鑑：ダイヤを受け取れる体数
	local dn = Daily.dexReady(profile, Monsters)
	dexBadge.Visible = dn > 0
	dexBadge.Text = tostring(dn)
	local q = profile.q
	local done = 0
	for i, x in Daily.QUESTS do
		local row = qRows[i]
		if not row then
			continue
		end
		local cur = math.min(x[3], q[x[1]] or 0)
		local got = q.got[x[1]] == true
		if got then
			done += 1
		end
		row.name.Text = x[2]
		row.name.TextColor3 = if got then UI.C.sub else Color3.new(1, 1, 1)
		row.fill.Size = UDim2.fromScale(cur / x[3], 1)
		row.fill.BackgroundColor3 = if got then Color3.fromRGB(90, 96, 120) elseif cur >= x[3] then UI.C.gold else UI.C.green
		row.num.Text = cur .. " / " .. x[3]
		row.rew.Text = if got then "受取済み" elseif cur >= x[3] then "受け取れる！" else (if x[4] == "coin" then Panels.fmt(x[5]) .. "コイン" else "ダイヤ" .. x[5])
		row.rew.TextColor3 = if got then UI.C.sub elseif cur >= x[3] then UI.C.gold else Color3.fromRGB(122, 224, 106)
	end
	qTitle.Text = "デイリークエスト  " .. done .. "/" .. #Daily.QUESTS
	-- ストーリークエスト：次のステージ。全部クリアなら札を消してサブクエストをつめる
	if RV.sq then
		local Q = RV.sq
		local c, i = Story.next(Story.fix({ story = profile and profile.story }))
		local sd = c and Story.CH[c].st[i]
		Q.card.Visible = sd ~= nil
		if sd then
			Q.name.Text = Story.key(c, i) .. " " .. sd.n
			Q.goal.Text = if sd.goal then "目的：" .. sd.goal else ""
			Q.rew.Text = if sd.rw then MQ.rwText(sd.rw) else ""
		end
		local dy = if sd then Q.h else 0
		Q.mc.Position = UDim2.fromOffset(0, Q.y0 + dy)
		Q.holder.Size = UDim2.fromOffset(Q.w, Q.y0 + dy + 74)
	end
	if mqName then
		local mq, p, ok = MQ.cur(profile, Monsters)
		if mq then
			mqName.Text = mq.ch .. "-" .. mq.i .. " " .. mq.n .. "：" .. mq.d
			mqFill.Size = UDim2.fromScale(math.clamp(p / mq.goal, 0, 1), 1)
			mqNum.Text = math.min(p, mq.goal) .. " / " .. mq.goal
			mqRew.Text = if ok then "受け取れる！" else ""
			-- 報酬のアイコンと個数（クエストが変わったら作り直す）
			if RV.mqIdx ~= (profile.mq or 0) then
				RV.mqIdx = profile.mq or 0
				if RV.mqChips then
					RV.mqChips:Destroy()
				end
				RV.mqChips = Panels.rwChips(mqCard, mq.rw, 13, { Position = UDim2.fromOffset(8, 52) })
			end
		else
			if RV.mqChips then
				RV.mqChips:Destroy()
				RV.mqChips = nil
			end
			mqName.Text = "すべてクリア！"
			mqFill.Size = UDim2.fromScale(1, 1)
			mqNum.Text = ""
			mqRew.Text = ""
		end
	end
end

RV.updShown = false
RV.offerShown = false -- おすすめパック・VIP のお知らせ（入ったときに1回）
RV.tutWaiting = false
-- 放置の続き（rs＝d.resume）：街に着いたら、同じストーリーのステージ／同じダンジョンに出撃
RV.resumeGo = function(rs, head: string)
	if type(rs) ~= "table" then
		return
	end
	task.spawn(function()
		for _ = 1, 120 do
			if scene == "town" then
				break
			end
			task.wait(0.5)
		end
		task.wait(1.5)
		if scene ~= "town" then
			return
		end
		local sc, ss = string.match(tostring(rs.s or ""), "^(%d+)%-(%d+)$")
		local r1
		if type(rs.pt) == "table" then
			-- チームで入り直した：ホストのルームにみんなで集まって、そろったら出撃（サーバーが始める）
			toast("チームのみんなで入り直しました。そろったら続きから再開します")
			for _ = 1, 15 do
				local r = R.Room:InvokeServer("party", rs)
				if r and r.ok then
					return
				end
				if not (r and r.wait) then
					break
				end
				task.wait(2)
			end
			toast("仲間がそろわなかったので、ひとりで再開します")
		end
		if sc then
			-- ストーリー：同じステージに出撃（ダンジョンにならないように）
			toast(head .. "ストーリー " .. rs.s .. " を再開します")
			r1 = R.Room:InvokeServer("story", tonumber(sc), tonumber(ss), 1)
		elseif rs.d then
			toast(head .. "WAVE " .. tostring(rs.w or 1) .. " から再開します")
			r1 = R.Room:InvokeServer("create", rs.d, rs.diff, 1, 1)
		end
		if r1 and r1.ok then
			R.Room:InvokeServer("ready", true)
			R.Room:InvokeServer("start")
		end
	end)
end
R.Profile.OnClientEvent:Connect(function(d, serverTime, cs)
	profile = d
	profVer += 1
	timeOffset = serverTime - os.time()
	canSave = cs
	-- 放置の入り直しのあと：同じダンジョンに自動で出撃（サーバーが続きのWAVEから始める）
	local rs = d.resume
	if not resumeTried and type(rs) == "table" and serverTime - (rs.t or 0) < 600 then
		resumeTried = true
		RV.resumeGo(rs, "放置中のため入り直しました。")
	end
	refreshProfile()
	if Panels.current and Panels.current ~= "result" and Panels.current ~= "room" and Panels.current ~= "gate" then
		Panels.refresh()
	end
	-- アップデートのお知らせ：新しいバージョンで初めて入ったとき（ほかの窓が閉じてから）
	-- はじめての人：チュートリアル（街に着いてから）
	if d.tut ~= 99 and not Tutorial.active and not RV.tutWaiting then
		RV.tutWaiting = true
		task.spawn(function()
			for _ = 1, 600 do
				if scene == "town" and not modal then
					break
				end
				task.wait(0.5)
			end
			task.wait(1)
			RV.tutWaiting = false
			if profile and profile.tut ~= 99 then
				Tutorial.start()
			end
		end)
	end
	if d.tut == 99 and (d.memNew or not d.pro or not d.made) then
		Tutorial.memWatch() -- 記憶のかけらの回想（Tutorial.luau）
	end
	-- 入ったときに1回：VIP の効果のお知らせと、まだ買っていないおすすめパック（お知らせの窓のあと）
	if not RV.offerShown and d.tut == 99 then
		RV.offerShown = true
		task.spawn(function()
			local SC = require(Shared.Config.Shop)
			task.wait(6)
			for _ = 1, 180 do
				if scene == "town" and not modal and not Panels.current then
					break
				end
				task.wait(1)
			end
			local pd = profile
			if not pd or scene ~= "town" or modal or Panels.current then
				return
			end
			if SC.has(pd, "vip") then
				toast("VIP特典が効いています：バトルのコイン・経験値2倍／放置報酬2倍", "Icon/pass_vip")
			end
			-- 入ったときの窓は1枚だけ。同じものは1日1回。出さなかったものは右上のベル（お知らせ）に入っている
			local it = RV.inboxPick()
			if it then
				RV.markSeen(it.k)
				it.open()
			end
		end)
	end
	if false and not RV.updShown and d.tut == 99 and d.seenVer ~= require(Shared.Config.Shop).VERSION then -- 入ったときの窓は RV.inboxPick にまとめた
		RV.updShown = true
		task.spawn(function()
			task.wait(3)
			for _ = 1, 120 do
				if scene == "town" and not modal then
					Panels.update()
					return
				end
				task.wait(1)
			end
		end)
	end
end)

R.Rooms.OnClientEvent:Connect(function(v)
	rooms = v
	roomBtn.Visible = v.mine ~= nil
	Panels.onRooms()
end)

-- 噴水にコインを投げる（だれかが噴水ルーレットを回した）：放物線でとんで、水しぶき
-- 当たりのふきだし（頭の上に、絵と名前。3.5秒ついていく）
local function prizeBubble(a, info)
	local pz = Fountain.prizes[info.i]
	if not pz then
		return
	end
	local name = pz.t
	local art = pz.art
	if pz.k == "mon" then
		name = (Monsters[Fountain.mon] or { n = "限定モンスター" }).n .. (if info.shiny then "（色違い）" else "")
	elseif pz.k == "egg" and info.el and G.EL[info.el] then
		name = G.EL[info.el].n .. "の" .. pz.t
	elseif pz.b == "elem" and info.b then
		art = "Icon/bait_" .. info.b
		name = (G.BAITS[info.b] and G.BAITS[info.b].n) or pz.t
	end
	local rare = info.i <= 4
	local b = UI.frame({ BackgroundColor3 = if pz.big then Color3.fromRGB(255, 220, 110) elseif rare then Color3.fromRGB(255, 244, 200) else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 8, Parent = talkLayer })
	UI.corner(b, 8)
	UI.stroke(b, if pz.big then Color3.fromRGB(255, 120, 60) else Color3.fromRGB(6, 8, 15), 2, 0)
	UI.pad(b, 4, 2)
	UI.hlist(b, 3)
	local ic = Sprite.new(art, false, info.shiny)
	ic.Size = UDim2.fromOffset(if pz.big then 30 else 22, if pz.big then 30 else 22)
	ic.ZIndex = 9
	ic.LayoutOrder = 1
	ic.Parent = b
	local tx = UI.text({ Text = name .. "！", TextSize = 10, TextColor3 = Color3.fromRGB(42, 36, 64), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), ZIndex = 9, LayoutOrder = 2, Parent = b })
	local st = tx:FindFirstChildOfClass("UIStroke")
	if st then
		st:Destroy()
	end
	UI.pop(b)
	if pz.big then
		burst(a.x, a.y - 40, UI.C.gold, 60)
		sparks(a.x, a.y - 50, UI.C.gold, 14, 50)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not b.Parent or os.clock() - t0 > 3.5 or not a.root.Parent then
			conn:Disconnect()
			b:Destroy()
			return
		end
		b.Position = UDim2.fromOffset(a.x, a.y + (a.tagTop or -78) - 20)
	end)
end

-- 当たりが噴水から現れる：水しぶきの柱が立ち、当たりの絵がぽーんと飛び出して、回した人のところへ飛んでいく → 頭の上にふきだし
local function ftEmerge(a, info)
	local pz = Fountain.prizes[info.i]
	if not pz then
		return
	end
	local fx, fy = 640, 404
	local rare = info.i <= 4
	-- 水柱
	Fx.sheet("hit_water", fx, fy + 6, if rare then 190 else 140, 0.6, { g = true })
	burst(fx, fy, Color3.fromRGB(150, 220, 255), 40, 3)
	sparks(fx, fy - 20, Color3.fromRGB(120, 200, 255), 12, 46)
	Audio.sfx("jump", 0, 0.6)
	if rare then
		burst(fx, fy - 30, UI.C.gold, 70, 4)
		sparks(fx, fy - 40, UI.C.gold, 16, 70)
	end
	local art = pz.art
	if pz.b == "elem" and info.b then
		art = "Icon/bait_" .. info.b
	end
	local sz = if pz.big then 60 else 34
	local img = Sprite.new(art, false, info.shiny)
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Size = UDim2.fromOffset(sz, sz)
	img.ZIndex = 7
	if not pz.big then
		img.ResampleMode = Enum.ResamplerMode.Default
	end
	img.Parent = fxLayer
	-- うしろの光
	local gl = UI.frame({ BackgroundColor3 = if rare then Color3.fromRGB(255, 230, 120) else Color3.fromRGB(210, 245, 255), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(sz + 16, sz + 16), ZIndex = 6, Parent = fxLayer })
	UI.corner(gl, 999)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local x, y
		if t < 0.45 then
			-- 噴水からぽーんと飛び出す
			local p = t / 0.45
			x, y = fx, fy - 10 - 90 * (1 - (1 - p) ^ 2)
		elseif t < 1.15 then
			-- 上でくるくる光る
			x, y = fx, fy - 100 + math.sin((t - 0.45) * 8) * 4
		else
			-- 回した人の頭へ飛んでいく
			local p = math.min(1, (t - 1.15) / 0.45)
			local hx, hy = a.x, a.y + (a.tagTop or -78) - 10
			x = fx + (hx - fx) * p
			y = (fy - 100) + (hy - (fy - 100)) * p - 60 * 4 * p * (1 - p)
			img.Size = UDim2.fromOffset(sz * (1 - 0.5 * p), sz * (1 - 0.5 * p))
			gl.BackgroundTransparency = 0.45 + 0.55 * p
			if p >= 1 then
				conn:Disconnect()
				img:Destroy()
				gl:Destroy()
				sparks(hx, hy, if rare then UI.C.gold else Color3.fromRGB(200, 240, 255), 8, 26)
				Audio.sfx("coin", 0, 0.5)
				prizeBubble(a, info)
				return
			end
		end
		img.Position = UDim2.fromOffset(x, y)
		img.Rotation = if t < 1.15 then math.sin(t * 6) * 10 else 0
		gl.Position = img.Position
		gl.Rotation = t * 90
		if not a.root.Parent then
			conn:Disconnect()
			img:Destroy()
			gl:Destroy()
		end
	end)
end

local function tossCoins(uid: number, n: number, info)
	if scene ~= "town" then
		return
	end
	local a = actors["p" .. uid]
	if not a then
		return
	end
	-- 当たりが噴水から現れる（みんなに見える）。ほかの人は投げおわった少しあと（ルーレットが回るころ）、
	-- 自分はルーレットの窓を閉じてから（先に見えると結果がわかってしまうので）
	if info then
		task.spawn(function()
			task.wait(0.55 + math.min(n, 5) * 0.12 + (if uid == myId then 1.2 else 2.2))
			if uid == myId then
				local t0 = os.clock()
				while (#modalLayer:GetChildren() > 0 or Panels.current ~= nil) and os.clock() - t0 < 60 do
					task.wait(0.2)
				end
				task.wait(0.3)
			end
			if scene == "town" and a.root.Parent then
				ftEmerge(a, info)
			end
		end)
	end
	local left = a.x > 640
	for k = 1, math.clamp(n, 1, 5) do
		task.delay((k - 1) * 0.12, function()
			local x0, y0 = a.x + (if left then -10 else 10), a.y - 44
			local x1, y1 = 640 + math.random(-34, 34), 404 + math.random(-12, 10)
			local c = Sprite.new("Icon/coin")
			c.Size = UDim2.fromOffset(16, 16)
			c.ResampleMode = Enum.ResamplerMode.Default
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.ZIndex = 6
			c.Parent = fxLayer
			local t0, T = os.clock(), 0.55
			local h = 70
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = math.min(1, (os.clock() - t0) / T)
				c.Position = UDim2.fromOffset(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - h * 4 * t * (1 - t))
				c.Rotation = t * 540
				if t >= 1 then
					conn:Disconnect()
					c:Destroy()
					burst(x1, y1, Color3.fromRGB(150, 220, 255), 16, 2)
					sparks(x1, y1 - 4, Color3.fromRGB(120, 200, 255), 6, 18)
					if k == 1 then
						Audio.sfx("coin", 0, 0.6)
						if uid == myId then
							floatText(x1, y1 - 16, "ちゃりん♪", Color3.fromRGB(255, 230, 120), 13, 22)
						end
					end
				end
			end)
		end)
	end
end

-- Roblox は20分なにもしないと切断する。放置ゲームなので、その少し前に保存して同じゲームに入り直す
-- （Idled は放置と判定されて約2分後から30秒ごとに来る。t はそこからの秒数）
do
	local sent = false
	player.Idled:Connect(function(t)
		if sent or t < 12 * 60 then
			return
		end
		sent = true
		toast("放置が長いので、いったん入り直して続きから再開します")
		task.delay(3, function()
			R.Afk:FireServer()
		end)
		-- サーバーは4回まで試す。それでもだめなら、しばらくしてもう一度
		task.delay(120, function()
			sent = false
		end)
	end)
end

--------------------------------------------------------------------------------
-- 管理者イベント：落とし物（コイン・ダイヤ・虹のたまご）を街で拾う／バフ／拡声器／全ワールドの声（管理者だけ）
do
	local DN = { coin = "金貨", gem = "ダイヤ", egg = "虹のたまご" }
	local BN = { exp = "経験値2倍", st = "ステータス2倍", coin = "コイン2倍" }
	local ICON = { coin = "Icon/coin", gem = "Icon/gem", egg = "Misc/egg_rainbow" }
	local drops: { [number]: { img: ImageLabel, x: number, y: number, t0: number } } = {}
	local endT, kinds, got, song = 0, nil, 0, "party1" -- song：パーティーの曲（Audio.bgm の場面名。管理者がえらぶ／ID を入れたときは「id:番号」）
	local buffEnd: { [string]: number } = {}
	-- 画面のいちばん上のまん中（Roblox のボタンとベルのあいだ）：まん中にいる自分の名前やふきだしにかぶらないように
	local bar = UI.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.fromRGB(20, 14, 40), BackgroundTransparency = 0.15, Visible = false, ZIndex = 8, Parent = root })
	UI.corner(bar, 10)
	UI.stroke(bar, UI.C.gold, 2, 0.2)
	UI.pad(bar, 14, 0)
	local barT = UI.text({ Text = "", TextSize = 13, TextColor3 = UI.C.gold, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 9, Parent = bar })
	local function clearDrops()
		for id, d in drops do
			d.img:Destroy()
			drops[id] = nil
		end
	end
	local function addDrop(id: number, x: number, y: number, k: string, fall: boolean)
		if drops[id] or scene ~= "town" then
			return
		end
		local im = Sprite.new(ICON[k] or "Icon/coin")
		im.AnchorPoint = Vector2.new(0.5, 1)
		im.Size = if k == "egg" then UDim2.fromOffset(30, 30) else UDim2.fromOffset(26, 26)
		im.ZIndex = 3
		im.Position = UDim2.fromOffset(x, if fall then y - 240 else y)
		im.Parent = auraLayer
		drops[id] = { img = im, x = x, y = y, t0 = os.clock() + (if fall then 0.55 else 0) }
		if fall then
			game:GetService("TweenService"):Create(im, TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x, y) }):Play()
		end
	end
	local function setBuffs(b)
		table.clear(buffEnd)
		for k, left in b or {} do
			buffEnd[k] = os.clock() + left
		end
	end
	R.Rain.OnClientEvent:Connect(function(cmd, a, b, c, d)
		if cmd == "start" or cmd == "sync" then
			if a.kinds then
				kinds = a.kinds
				endT = os.clock() + (a.left or 0)
				song = if tonumber(a.sid) then "id:" .. math.floor(a.sid) else "party" .. math.clamp(tonumber(a.song) or 1, 1, 3)
			end
			setBuffs(a.buffs)
			if cmd == "start" then
				got = 0
				local names = {}
				for _, k in a.kinds or {} do
					table.insert(names, DN[k])
				end
				local bn = {}
				for k in a.buffs or {} do
					table.insert(bn, BN[k])
				end
				local head = if #names > 0 then table.concat(names, "・") .. "の雨！" else "イベント開始！"
				local sub = if #names > 0 then "街に落ちてくるものに近づいて拾おう！" else ""
				if #bn > 0 then
					sub = sub .. (if sub ~= "" then "　" else "") .. table.concat(bn, "・") .. "（バトル）"
				end
				showBanner(head, sub, UI.C.gold)
				Audio.sfx("fanfare", 0.4)
			end
			for _, dr in a.drops or {} do
				addDrop(dr[1], dr[2], dr[3], dr[4], false)
			end
		elseif cmd == "drop" then
			for _, dr in a do
				addDrop(dr[1], dr[2], dr[3], dr[4], true)
			end
		elseif cmd == "take" then
			local dr = drops[a]
			drops[a] = nil
			if dr then
				local im = dr.img
				UI.tween(im, 0.25, { Position = UDim2.fromOffset(dr.x, dr.y - 30), ImageTransparency = 1 })
				task.delay(0.3, function()
					im:Destroy()
				end)
				if b == myId then
					got += 1
					local txt = if c == "gem" then "ダイヤ +" .. tostring(d) elseif c == "egg" then "虹のたまご！" else "コイン +" .. tostring(d)
					floatText(dr.x, dr.y - 30, txt, if c == "gem" then UI.C.gem else UI.C.gold, if c == "egg" then 18 else 15, 34)
					Audio.sfx(if c == "egg" then "fanfare" else "coin", 0.35)
				end
			end
		elseif cmd == "song" and tonumber(a) then
			song = "id:" .. math.floor(a) -- イベント中に管理者が曲を変えた（パーティー中なら、すぐ切りかわる）
		elseif cmd == "eggfull" then
			toast("たまごがいっぱいで拾えません（孵化させてね）")
		elseif cmd == "end" then
			kinds = nil
			clearDrops()
		elseif cmd == "stop" then
			kinds = nil
			clearDrops()
			toast("落とし物のイベントは終わりました（バフは時間まで続きます）")
		end
	end)
	-- 落とし物の雨のあいだの街：パーティーの曲と、クラブのようなライト。
	-- （関数の中に入れる：外の関数のローカル変数が 200 をこえるとスクリプトが動かなくなるため）
	task.spawn(function()
	-- 目が疲れないように、点滅はさせない：光はゆっくり（4〜7秒で1往復）ゆれて、明るさもゆっくり変わるだけ
	-- 暗くする：街の地面・建物（ground）の上に暗いネイビーをかける（乗算に近い見え方）。人・落とし物・ライトは暗くしない
	-- ground は街に入るたびに作り直される（中身が消える）ので、消えていたら作り直す
	local groundDark: Frame? = nil
	local function darkOn(on: boolean)
		if on and not (groundDark and groundDark.Parent) then
			groundDark = UI.frame({ Name = "PartyDark", BackgroundColor3 = Color3.fromRGB(6, 10, 38), BackgroundTransparency = 0.3, Size = UDim2.fromOffset(9000, 9000), Position = UDim2.fromOffset(-4500, -4500), ZIndex = 50, Parent = ground })
		end
		if groundDark then
			groundDark.Visible = on
		end
	end
	-- ライトは画面のいちばん上から差す：上の Roblox のボタンの帯も含めた画面全体（view）に置く（キャラ・落とし物の上、ボタンなど HUD の下）
	local party = UI.frame({ Name = "PartyLights", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Visible = false, Parent = view })
	-- 光の絵（assets/raw/party_lights2.jpg を tools/cut_party_lights.py で切り出し）：4種類×4色を全部使う
	local function light(name: string, flip: boolean?): ImageLabel
		local im = Sprite.new("Fx/" .. name, flip)
		im.ResampleMode = Enum.ResamplerMode.Default
		im.ScaleType = Enum.ScaleType.Stretch
		im.ZIndex = 0
		return im
	end
	-- まっすぐの光：上から下へ。根もと（絵の上のはし）を中心に左右へゆれる（入れ物を回し、絵はその下半分に置く）
	local beams = {}
	for i = 1, 4 do
		local hold = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 170, 1.9, 0), Position = UDim2.new(0.2 + (i - 1) * 0.2, 0, 0, -14), ZIndex = 0, Parent = party })
		local im = light("party_beam_" .. i)
		im.Size = UDim2.fromScale(1, 0.5)
		im.Position = UDim2.fromScale(0, 0.5)
		im.Parent = hold
		beams[i] = { hold = hold, img = im }
	end
	-- ななめの光：左上の角から2色（左右反転）、右上の角から2色
	local angles = {}
	for i = 1, 4 do
		local left = i <= 2
		local im = light("party_angle_" .. i, left)
		im.AnchorPoint = Vector2.new(if left then 0 else 1, 0)
		im.Size = UDim2.new(0.42, 0, 0.62, 0)
		im.Position = UDim2.new(if left then (i - 1) * 0.1 else 1 - (i - 3) * 0.1, 0, 0, -16)
		im.Parent = party
		angles[i] = im
	end
	-- 床の光の輪：ゆっくりただよう
	local rings = {}
	for i = 1, 4 do
		local im = light("party_ring_" .. i)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(190, 100)
		im.Parent = party
		rings[i] = im
	end
	-- ぼけた光の粒：下から上へゆっくりのぼる
	local bokeh = {}
	for i = 1, 6 do
		local im = light("party_bokeh_" .. ((i - 1) % 4 + 1))
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(150, 82)
		im.Parent = party
		bokeh[i] = im
	end
	local partyOn = false
	RunService.RenderStepped:Connect(function()
		local want = kinds ~= nil and endT > os.clock() and scene == "town"
		if want and partyOn and not RV.preview and Audio.current() ~= song then
			-- イベントの途中で別の曲で始め直したとき・ほかの曲に切りかわってしまったとき（試聴のあとなど）は、パーティーの曲にもどす
			Audio.bgm(song)
		end
		if want ~= partyOn then
			partyOn = want
			party.Visible = want
			RV.party = want -- キャラが拍に合わせてノる（動きのところで見る）
			if want then
				Audio.bgm(song) -- えらばれた1曲をイベントが終わるまでくり返す
			elseif scene == "town" then
				Audio.bgm("town") -- 街にいるまま終わったら、ふだんの曲にもどす（街を出たときはバトルの曲のまま）
			end
		end
		if not partyOn then
			if groundDark and groundDark.Visible then
				darkOn(false)
			end
			return
		end
		darkOn(true)
		local t = os.clock()
		local LK = 0.6 -- ライト全体の濃さ（1＝絵のまま）。比べた3案から「6割」に決めた
		for i, bm in beams do
			bm.hold.Rotation = math.sin(t * (0.9 + i * 0.15) + i * 1.7) * 22
			-- 明るさもゆっくり（約6秒で1回）息をするように変える。点滅はしない
			bm.img.ImageTransparency = 1 - LK * (0.88 - 0.18 * (0.5 + 0.5 * math.sin(t * 1.05 + i * 1.3)))
		end
		for i, im in angles do
			im.Rotation = math.sin(t * 0.6 + i * 1.9) * 7
			im.ImageTransparency = 1 - LK * (0.8 - 0.25 * (0.5 + 0.5 * math.sin(t * 0.75 + i * 2.3)))
		end
		for i, im in rings do
			im.Position = UDim2.new(0.5 + math.sin(t * 0.3 * (1 + i * 0.2) + i * 2.1) * 0.38, 0, 0.66 + math.cos(t * 0.27 * (1 + i * 0.15) + i) * 0.18, 0)
			im.ImageTransparency = 1 - LK * (0.9 - 0.2 * (0.5 + 0.5 * math.sin(t * 0.8 + i)))
		end
		for i, im in bokeh do
			local u = (t * 0.045 + i / 6) % 1 -- 約22秒で下から上へ
			im.Position = UDim2.new(((i * 0.37) % 1) * 0.84 + 0.08 + math.sin(t * 0.5 + i) * 0.04, 0, 1.05 - u * 1.1, 0)
			im.ImageTransparency = 1 - LK * (0.85 - 0.6 * math.max(0, math.abs(u - 0.5) * 2 - 0.4) / 0.6)
		end
	end)
	end)
	-- 街にもどったら、いまの様子をもらう。街を出たら消す
	local lastScene = ""
	RunService.Heartbeat:Connect(function()
		if scene ~= lastScene then
			lastScene = scene
			clearDrops()
			if scene == "town" then
				R.Rain:FireServer("sync")
			end
		end
		local now = os.clock()
		for id, dr in drops do
			if now > dr.t0 then
				dr.img.Position = UDim2.fromOffset(dr.x, dr.y - 3 - math.sin(now * 4 + id) * 3)
			end
		end
		local parts = {}
		local function mmss(t)
			return string.format("%d:%02d", math.floor(t / 60), math.floor(t % 60))
		end
		if kinds and endT > now and scene == "town" then
			local names = {}
			for _, k in kinds do
				table.insert(names, DN[k])
			end
			table.insert(parts, table.concat(names, "・") .. "の雨 " .. mmss(endT - now) .. "　拾った " .. got)
		end
		for k, t in buffEnd do
			if t > now then
				table.insert(parts, BN[k] .. " " .. mmss(t - now))
			end
		end
		bar.Visible = #parts > 0 and (scene == "town" or scene == "battle")
		if bar.Visible then
			barT.Text = table.concat(parts, "　｜　")
		end
	end)

	-- 管理者だけ：イベントの設定・拡声器・全ワールドの声
	local chatLog = {}
	local chatList: ScrollingFrame? = nil
	RV.chatN = 0
	local function chatLine(m, parent)
		RV.chatN += 1
		local l = UI.text({ Text = string.format("[%s] %s：%s", tostring(m.s), tostring(m.n), tostring(m.t)), TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = -RV.chatN, Parent = parent })
		return l
	end
	local openAdmin
	local function openChat()
		local _, body = openModal("全ワールドの声（管理者だけに見えます）", 600, 360)
		UI.text({ Text = "[サーバー] 名前：発言　（新しい順・最新100件）", TextSize = 11, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -100, 0, 16), Position = UDim2.fromOffset(0, 8), Parent = body })
		-- 管理者イベントの画面へもどる
		UI.btn(body, { text = "もどる", kind = "sub", ts = 13, size = UDim2.fromOffset(92, 32), anchor = Vector2.new(1, 0), pos = UDim2.new(1, 0, 0, 0) }, function()
			openAdmin()
		end)
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -38), UDim2.fromOffset(0, 38))
		UI.vlist(sf, 4)
		chatList = sf
		for _, m in chatLog do
			chatLine(m, sf)
		end
	end
	local cfg = { song = 1, sid = nil :: number?, drops = { coin = true }, buffs = {}, max = 100, min = 5, cv = nil, gv = nil, col = { "#ffd84a", "#ff6a6a", "#ff9a3d", "#7ae06a", "#6ad0ff", "#d08aff", "#ff9ad8", "#ffffff" } } -- col：管理者の色（サーバーと同じ）
	RV.amOwner = false
	local adminL = nil -- 持ち主だけ：管理者の一覧（サーバーから）
	RV.adminOpen = false
	-- 管理者の画面：上のタブでページを切りかえる（RV.admTab）。ページごとにスクロール
	RV.ADM_TABS = { { "live", "ライブ" }, { "bgm", "BGM" }, { "say", "お知らせ" }, { "sched", "予約" }, { "gift", "プレゼント" }, { "adm", "管理者" } }
	openAdmin = function()
		local _, body, bw, bh = openModal("管理者（全サーバー）", 640, 380)
		local tab = RV.admTab or "live"
		-- タブ
		local tabs = {}
		for _, t in RV.ADM_TABS do
			if t[1] ~= "adm" or RV.amOwner then
				table.insert(tabs, t)
			end
		end
		local tw = math.floor((bw - 6 * (#tabs - 1)) / #tabs)
		for i, t in tabs do
			local on = t[1] == tab
			UI.btn(body, { text = t[2], kind = if on then "gold" else "sub", ts = 13, size = UDim2.fromOffset(tw, 34), pos = UDim2.fromOffset((i - 1) * (tw + 6), 0) }, function()
				if RV.admTab ~= t[1] then
					RV.admTab = t[1]
					RV.admScroll = nil
					openAdmin()
				end
			end)
		end
		local sf = UI.scroll(body, UDim2.new(1, 0, 1, -42), UDim2.fromOffset(0, 42))
		-- ボタンを押して作り直したときは、スクロールの位置をそのままにする（上へもどらないように）
		local keep = if RV.admClosed and os.clock() - RV.admClosed < 0.3 then RV.admScroll else nil
		sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			RV.admScroll = sf.CanvasPosition
		end)
		if keep then
			task.defer(function()
				sf.CanvasPosition = keep
			end)
		end
		local W = bw - 12
		local function label(t, y)
			UI.text({ Text = t, TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, y - 2), Parent = sf })
		end
		local function note(t, y)
			UI.text({ Text = t, TextSize = 12, TextColor3 = UI.C.mute, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, y), Parent = sf })
		end
		local function toggles(y, list, set)
			local w = math.floor((W - 16) / 3)
			for i, it in list do
				local on = set[it[1]] == true
				UI.btn(sf, { text = (if on then "● " else "") .. it[2], kind = if on then "gold" else "sub", ts = 13, size = UDim2.fromOffset(w, 40), pos = UDim2.fromOffset(((i - 1) % 3) * (w + 8), y + math.floor((i - 1) / 3) * 46) }, function()
					set[it[1]] = if on then nil else true
					openAdmin()
				end)
			end
		end
		local function box(x, y, w, val, ph, onSet)
			local b = Instance.new("TextBox")
			b.PlaceholderText = ph
			b.Text = tostring(val or "")
			b.ClearTextOnFocus = false
			b.Font = Enum.Font.GothamBold
			b.TextSize = 16
			b.TextColor3 = Color3.fromRGB(30, 30, 40)
			b.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
			b.BackgroundColor3 = Color3.new(1, 1, 1)
			b.Size = UDim2.fromOffset(w, 40)
			b.Position = UDim2.fromOffset(x, y)
			b.Parent = sf
			UI.corner(b, 8)
			if onSet then
				b:GetPropertyChangedSignal("Text"):Connect(function()
					onSet(b.Text)
				end)
			end
			return b
		end
		local songs = require(Shared.Config.Audio).partySongs
		cfg.sid = cfg.sid or songs[1][2]
		local function songName(sid)
			for _, it in songs do
				if it[2] == sid then
					return it[1]
				end
			end
			return "ID " .. tostring(sid)
		end
		local y = 0
		if tab == "live" then
			-- ライブ：いますぐ全サーバーで、落とし物の雨とバフ
			label("落とす物（街に降らせる・いくつでも）", 0)
			toggles(18, { { "coin", "コイン" }, { "gem", "ダイヤ" }, { "egg", "虹のたまご" } }, cfg.drops)
			label("バフ（バトルで効く・いくつでも）", 66)
			toggles(84, { { "exp", "経験値2倍" }, { "st", "ステータス2倍" }, { "coin", "コイン2倍" } }, cfg.buffs)
			label("街に落ちている最大の数（1〜200）", 132)
			box(0, 150, math.floor(W / 2) - 8, cfg.max, "100", function(t)
				cfg.max = tonumber(t) or cfg.max
			end)
			UI.text({ Text = "時間（分・1〜60）", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, 0, 0, 18), Position = UDim2.new(0.5, 0, 0, 130), Parent = sf })
			box(math.floor(W / 2), 150, math.floor(W / 2), cfg.min, "5", function(t)
				cfg.min = tonumber(t) or cfg.min
			end)
			label("コイン1個の量（空欄＝300〜1500のランダム）", 200)
			box(0, 218, math.floor(W / 2) - 8, cfg.cv, "ランダム", function(t)
				cfg.cv = tonumber(t)
			end)
			UI.text({ Text = "ダイヤ1個の量（空欄＝1か5）", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, 0, 0, 18), Position = UDim2.new(0.5, 0, 0, 198), Parent = sf })
			box(math.floor(W / 2), 218, math.floor(W / 2), cfg.gv, "ランダム", function(t)
				cfg.gv = tonumber(t)
			end)
			note("流す曲：" .. songName(cfg.sid) .. "（「BGM」タブで変えられます）", 266)
			local hw = math.floor((W - 8) / 2)
			UI.btn(sf, { text = "全サーバーで開始", kind = "green", ts = 15, size = UDim2.fromOffset(hw, 46), pos = UDim2.fromOffset(0, 300) }, function()
				local dl, bl = {}, {}
				for k in cfg.drops do
					table.insert(dl, k)
				end
				for k in cfg.buffs do
					table.insert(bl, k)
				end
				if #dl == 0 and #bl == 0 then
					toast("落とす物かバフを1つ以上えらんでね")
					return
				end
				local mn = math.clamp(math.floor(tonumber(cfg.min) or 5), 1, 60)
				R.Admin:FireServer("ev", { drops = dl, buffs = bl, max = math.clamp(math.floor(tonumber(cfg.max) or 100), 1, 200), min = mn, cv = tonumber(cfg.cv), gv = tonumber(cfg.gv), song = cfg.song, sid = cfg.sid })
				RV.preview = nil -- 試聴中に始めたら、試聴をやめてそのままパーティーの曲へ（もとの曲にもどさない）
				closeModal()
				toast("イベントを始めます（" .. mn .. "分）")
			end)
			UI.btn(sf, { text = "落とし物をやめる", kind = "red", ts = 13, size = UDim2.fromOffset(hw, 46), pos = UDim2.fromOffset(hw + 8, 300) }, function()
				R.Admin:FireServer("stop")
				closeModal()
			end)
			y = 352
		elseif tab == "bgm" then
			-- BGM：パーティーの曲（落とし物があるあいだ街で流す・1曲をくり返す）。候補は Config/Audio の partySongs
			label("パーティーの曲（落とし物のあいだ街で流す）", 0)
			local w = math.floor((W - 16) / 3)
			local inList = false
			for i, it in songs do
				local on = cfg.sid == it[2]
				inList = inList or on
				UI.btn(sf, { text = (if on then "● " else "") .. it[1], kind = if on then "gold" else "sub", ts = 12, size = UDim2.fromOffset(w, 40), pos = UDim2.fromOffset(((i - 1) % 3) * (w + 8), 18 + math.floor((i - 1) / 3) * 46) }, function()
					cfg.sid = it[2]
					if RV.preview then
						Audio.bgm("id:" .. it[2]) -- 試聴中なら、えらんだ曲に切りかえる
					end
					openAdmin()
				end)
			end
			local yy = 18 + math.ceil(#songs / 3) * 46 + 4
			-- 自分でさがした曲：Creator Store の公開オーディオの ID を入れると、それを流す
			local pw = math.min(150, math.floor((W - 16) / 3))
			box(0, yy, W - pw * 2 - 16, if inList then nil else cfg.sid, "ほかの曲のID（Creator Store）", function(t)
				local n = tonumber(string.match(t, "%d+"))
				cfg.sid = if n and n > 0 then math.floor(n) else songs[1][2]
			end)
			-- イベント中に曲だけ変える（全サーバー・落とし物やバフはそのまま）
			UI.btn(sf, { text = "曲だけ変える", kind = "gold", ts = 12, size = UDim2.fromOffset(pw, 40), pos = UDim2.fromOffset(W - pw * 2 - 8, yy) }, function()
				R.Admin:FireServer("song", cfg.sid)
				if RV.preview then
					Audio.bgm(RV.preview)
					RV.preview = nil
				end
				toast("イベント中の曲を変えました（イベント中でなければ何も起きません）")
				openAdmin()
			end)
			-- 試聴：自分にだけ聞こえる（ほかの人には流れない）。止める・画面を閉じると、もとの曲にもどる
			UI.btn(sf, { text = if RV.preview then "試聴を止める" else "試聴（自分だけ）", kind = if RV.preview then "red" else "green", ts = 12, size = UDim2.fromOffset(pw, 40), pos = UDim2.fromOffset(W - pw, yy) }, function()
				if RV.preview then
					Audio.bgm(RV.preview)
					RV.preview = nil
				else
					RV.preview = Audio.current()
					Audio.bgm("id:" .. cfg.sid)
				end
				openAdmin()
			end)
			note("ここでえらんだ曲が、「ライブ」の開始と「予約」で使われます。", yy + 48)
			y = yy + 84
		elseif tab == "say" then
			label("拡声器（全員の画面に大きく出す・120字まで）", 0)
			local sb = box(0, 18, W - 104, "", "みんなに伝えること")
			UI.btn(sf, { text = "拡声器", kind = "gold", ts = 13, size = UDim2.fromOffset(96, 40), pos = UDim2.fromOffset(W - 96, 18) }, function()
				if sb.Text == "" then
					return
				end
				R.Admin:FireServer("say", sb.Text)
				closeModal()
				toast("拡声器で送りました")
			end)
			UI.btn(sf, { text = "全ワールドの声を見る（" .. #chatLog .. "）", kind = "sub", ts = 13, size = UDim2.fromOffset(W, 42), pos = UDim2.fromOffset(0, 70) }, function()
				openChat()
			end)
			y = 120
		elseif tab == "sched" or tab == "gift" then
			y = (if RV.admPage then RV.admPage(tab, sf, W, { label = label, note = note, box = box, toggles = toggles, songName = songName, cfg = cfg, songs = songs }) else 0)
		elseif tab == "adm" and RV.amOwner then
			-- 持ち主だけ：管理者（フレンドなど）を追加・削除
			label("管理者を追加（持ち主だけ）：ユーザー名かユーザーID", 0)
			local ab = box(0, 18, W - 104, "", "@ユーザー名 または ID")
			UI.btn(sf, { text = "追加", kind = "green", ts = 13, size = UDim2.fromOffset(96, 40), pos = UDim2.fromOffset(W - 96, 18) }, function()
				if ab.Text ~= "" then
					R.Admin:FireServer("addAdmin", ab.Text)
				end
			end)
			y = 66
			if not adminL then
				R.Admin:FireServer("listAdmins")
			end
			for _, it in adminL or {} do
				local ic = it.c or cfg.col[1]
				local nt = UI.text({ Text = it.n .. "（" .. it.id .. "）", TextSize = 13, TextColor3 = hex(ic), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -110, 0, 34), Position = UDim2.fromOffset(0, y), Parent = sf })
				nt.TextTruncate = Enum.TextTruncate.AtEnd
				UI.btn(sf, { text = "外す", kind = "red", ts = 12, size = UDim2.fromOffset(96, 34), pos = UDim2.fromOffset(W - 96, y) }, function()
					R.Admin:FireServer("delAdmin", it.id)
				end)
				-- 名前と拡声器の色（タップで変える）
				for ci, c in cfg.col do
					local sw = UI.button({ Text = "", BackgroundColor3 = hex(c), Size = UDim2.fromOffset(26, 22), Position = UDim2.fromOffset((ci - 1) * 32, y + 38), Parent = sf }, function()
						R.Admin:FireServer("admColor", { id = it.id, c = c })
					end)
					UI.corner(sw, 6)
					if c == ic then
						UI.stroke(sw, Color3.new(1, 1, 1), 3, 0)
					end
				end
				y += 70
			end
			if adminL and #adminL == 0 then
				UI.text({ Text = "（まだいません）", TextSize = 12, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, y), Parent = sf })
				y += 24
			end
		end
		UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 8), Position = UDim2.fromOffset(0, y), Parent = sf })
		RV.adminOpen = true
		sf.AncestryChanged:Connect(function()
			if not sf.Parent then
				RV.adminOpen = false
				RV.admClosed = os.clock()
				-- 管理者画面を閉じたら試聴をやめて、もとの曲にもどす（作り直しのときはすぐ開き直るので何もしない）
				task.delay(0.3, function()
					if not RV.adminOpen and RV.preview then
						Audio.bgm(RV.preview)
						RV.preview = nil
					end
				end)
			end
		end)
	end
	RV.openAdmin = function()
		openAdmin()
	end
	-- 拡声器：画面の上にしばらく大きく出す。いくつも来たら順番に（重ならないように）。Robloxのチャットにも出す
	local SAY = { q = {}, busy = false } -- ローカルの数の上限があるので1つの表に
	SAY.next = function()
		local q = table.remove(SAY.q, 1)
		if not q then
			SAY.busy = false
			return
		end
		SAY.busy = true
		SAY.show(q[1], q[2], q[3], q[4])
	end
	SAY.show = function(a, who, uid, col)
		local mc = if type(col) == "string" and string.match(col, "^#%x%x%x%x%x%x$") then hex(col) else UI.C.gold
		local done = SAY.next
		-- 拡声器：画面の上にしばらく大きく出す
		if type(a) == "string" then
			-- 目立つ音：「ピンポーン」を2回（高い音→低い音）
			for i, nm in { "pin", "pon", "pin", "pon" } do
				task.delay((i - 1) * 0.32, function()
					Audio.sfx(nm, 0)
				end)
			end
			-- ふきだし：左にアイコン、右に「〇〇より」と文（左そろえ）。横はばは 440 まで
			local f = UI.frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(440, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(26, 14, 46), BackgroundTransparency = 0.08, ZIndex = 40, Parent = hud })
			UI.corner(f, 12)
			UI.stroke(f, mc, 2, 0)
			UI.pad(f, 10, 8)
			local hasIc = typeof(uid) == "number"
			local tx = if hasIc then 50 else 0
			if hasIc then
				local hs = Instance.new("ImageLabel")
				hs.BackgroundColor3 = Color3.fromRGB(30, 36, 64)
				hs.Size = UDim2.fromOffset(40, 40)
				hs.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=48&h=48"
				hs.ZIndex = 42
				hs.Parent = f
				UI.corner(hs, 20)
				UI.stroke(hs, mc, 2, 0)
			end
			UI.text({ Text = (if type(who) == "string" then who else "管理者") .. "より", TextSize = 12, TextColor3 = mc, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -tx, 0, 16), Position = UDim2.fromOffset(tx, 0), ZIndex = 42, Parent = f })
			UI.text({ Text = a, TextSize = 17, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -tx, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(tx, 18), ZIndex = 41, Parent = f })
			UI.pop(f)
			task.delay(7, function()
				UI.tween(f, 0.4, { BackgroundTransparency = 1 })
				for _, c in f:GetDescendants() do
					if c:IsA("TextLabel") then
						UI.tween(c, 0.4, { TextTransparency = 1 })
					elseif c:IsA("UIStroke") then
						UI.tween(c, 0.4, { Transparency = 1 })
					end
				end
				task.delay(0.45, function()
					f:Destroy()
					done()
				end)
			end)
		end
	end
	SAY.chat = function(a, who)
		pcall(function()
			local TCS = game:GetService("TextChatService")
			local ch = TCS:FindFirstChild("TextChannels") and TCS.TextChannels:FindFirstChild("RBXGeneral")
			if ch then
				(ch :: any):DisplaySystemMessage("【拡声器】" .. (if type(who) == "string" then who else "管理者") .. "：" .. a)
			end
		end)
	end
	R.Admin.OnClientEvent:Connect(function(cmd, a, who, uid, col)
		if cmd == "say" then
			if type(a) == "string" then
				SAY.chat(a, who)
				table.insert(SAY.q, { a, who, uid, col })
				if not SAY.busy then
					SAY.next()
				end
			end
		elseif cmd == "chat" and type(a) == "table" then
			table.insert(chatLog, 1, a)
			if #chatLog > 100 then
				table.remove(chatLog)
			end
			if chatList and chatList.Parent then
				chatLine(a, chatList)
			end
		elseif cmd == "admins" and type(a) == "table" then
			adminL = a
			if RV.adminOpen then
				openAdmin()
			end
		elseif cmd == "msg" and type(a) == "string" then
			toast(a)
		elseif cmd == "revoke" then
			local ab = townHud:FindFirstChild("AdminBtn")
			if ab then
				ab:Destroy()
			end
			if RV.adminOpen then
				closeModal()
			end
		elseif cmd == "ok" and a == true then
			RV.amOwner = true
		end
		if cmd == "ok" and not townHud:FindFirstChild("AdminBtn") then
			-- ダッシュボタンの上
			local ab = UI.btn(townHud, { text = "管理", kind = "sub", ts = 11, size = UDim2.fromOffset(60, 24), anchor = Vector2.new(1, 0), pos = UDim2.new(1, -10, 0, 52) }, function() -- 右上のメニューの下、右はしに小さく・管理者だけ
				openAdmin()
			end)
			ab.Name = "AdminBtn"
		end
	end)
	-- 予約（カレンダー）とプレゼントのページ。日時は日本時間で表示・入力する（サーバーは unix 時刻）
	RV.sch = { list = {}, off = 0, loaded = false, edit = nil, ym = nil, day = nil, del = nil }
	R.Admin.OnClientEvent:Connect(function(cmd, list, now)
		if cmd == "sched" and type(list) == "table" then
			RV.sch.list = list
			RV.sch.loaded = true
			if typeof(now) == "number" then
				RV.sch.off = now - os.time()
			end
			if RV.adminOpen and (RV.admTab == "sched" or RV.admTab == "gift") then
				openAdmin()
			end
		end
	end)
	RV.admPage = function(tab, sf, W, h)
		local S = RV.sch
		local JST = 9 * 3600
		local function jst(t)
			return os.date("!*t", t + JST)
		end
		local function fromJ(y, m, d, hh, mi)
			while m > 12 do
				m -= 12
				y += 1
			end
			while m < 1 do
				m += 12
				y -= 1
			end
			return DateTime.fromUniversalTime(y, m, d, hh or 0, mi or 0, 0).UnixTimestamp - JST
		end
		local now = os.time() + S.off
		local tn = jst(now)
		S.ym = S.ym or { tn.year, tn.month }
		S.day = S.day or { tn.year, tn.month, tn.day }
		local DN = { coin = "コイン", gem = "ダイヤ", egg = "虹のたまご" }
		local BN = { exp = "経験値2倍", st = "ステータス2倍", coin = "コイン2倍" }
		local TN = { any = "共通チケット", shinryu = "神竜祭チケット", xmas = "クリスマスチケット" }
		local EN = { white = "白", silver = "銀", gold = "金", red = "赤", pink = "ピンク", rainbow = "虹" }
		local EO = { "white", "silver", "gold", "red", "pink", "rainbow" }
		local function giftText(g)
			if not g then
				return "なし"
			end
			local p = {}
			if (g.coins or 0) > 0 then
				table.insert(p, "コイン" .. g.coins)
			end
			if (g.gems or 0) > 0 then
				table.insert(p, "ダイヤ" .. g.gems)
			end
			for k, v in g.tix or {} do
				if v > 0 then
					table.insert(p, TN[k] .. v)
				end
			end
			for _, r in EO do
				local v = (g.eggs or {})[r] or 0
				if v > 0 then
					table.insert(p, EN[r] .. "たまご" .. v)
				end
			end
			for _, m in g.mons or {} do
				local M = Monsters[m.id]
				table.insert(p, (if m.shiny then "色違い" else "") .. (M and M.n or m.id))
			end
			return if #p > 0 then table.concat(p, "・") else "なし"
		end
		local function summary(it)
			local p = {}
			if #(it.drops or {}) > 0 then
				local n = {}
				for _, k in it.drops do
					table.insert(n, DN[k])
				end
				table.insert(p, table.concat(n, "・") .. "の雨")
			end
			for _, k in it.buffs or {} do
				table.insert(p, BN[k])
			end
			if it.gift then
				table.insert(p, "プレゼント：" .. giftText(it.gift))
			end
			if it.note then
				table.insert(p, "「" .. it.note .. "」" .. (if it.say then "（拡声器）" else ""))
			end
			return if #p > 0 then table.concat(p, "　") else "（中身なし）"
		end
		-- その日（日本時間）にある予約（くり返しは始めた日から毎日）
		local function onDay(y, m, d)
			local d0 = fromJ(y, m, d)
			local out = {}
			for _, it in S.list do
				if it.rep then
					if it.t < d0 + 86400 then
						local tj = jst(it.t)
						table.insert(out, { it = it, st = fromJ(y, m, d, tj.hour, tj.min) })
					end
				elseif it.t >= d0 and it.t < d0 + 86400 then
					table.insert(out, { it = it, st = it.t })
				end
			end
			table.sort(out, function(a, b)
				return a.st < b.st
			end)
			return out
		end
		local function newDraft(src)
			local base = src or { t = fromJ(S.day[1], S.day[2], S.day[3], 20, 0), min = 30, drops = {}, buffs = {}, max = 100, sid = h.cfg.sid }
			local tj = jst(base.t)
			local dset, bset = {}, {}
			for _, k in base.drops or {} do
				dset[k] = true
			end
			for _, k in base.buffs or {} do
				bset[k] = true
			end
			local g = base.gift or {}
			return {
				id = if src then src.id else nil,
				y = tj.year, m = tj.month, d = tj.day, hh = tj.hour, mi = tj.min,
				min = base.min or 30, rep = base.rep, note = base.note, say = base.say, endNote = base.endNote,
				drops = dset, buffs = bset, max = base.max or 100, cv = base.cv, gv = base.gv, sid = base.sid,
				gift = { coins = g.coins, gems = g.gems, tix = table.clone(g.tix or {}), eggs = table.clone(g.eggs or {}), mons = table.clone(g.mons or {}) },
			}
		end
		if not S.loaded then
			R.Admin:FireServer("schedList")
		end
		local y = 0
		if tab == "gift" then
			-- プレゼント：編集中の予約にわたす物をえらぶ
			local E = S.edit
			if not E then
				h.note("予約の編集画面の「プレゼントをえらぶ」から開くと、ここでわたす物を決められます。", 0)
				UI.btn(sf, { text = "予約へ", kind = "gold", ts = 13, size = UDim2.fromOffset(140, 40), pos = UDim2.fromOffset(0, 40) }, function()
					RV.admTab = "sched"
					openAdmin()
				end)
				return 90
			end
			local g = E.gift
			UI.btn(sf, { text = "← 予約の編集にもどる", kind = "gold", ts = 13, size = UDim2.fromOffset(220, 38), pos = UDim2.fromOffset(0, 0) }, function()
				RV.admTab = "sched"
				openAdmin()
			end)
			h.note("いまの中身：" .. giftText(g), 44)
			h.label("コイン", 84)
			h.box(0, 102, math.floor(W / 2) - 6, g.coins, "0", function(t)
				g.coins = tonumber(t)
			end)
			UI.text({ Text = "ダイヤ", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.5, 0, 0, 18), Position = UDim2.new(0.5, 0, 0, 82), Parent = sf })
			h.box(math.floor(W / 2), 102, math.floor(W / 2), g.gems, "0", function(t)
				g.gems = tonumber(t)
			end)
			h.label("チケット", 152)
			local tw = math.floor((W - 16) / 3)
			for i, k in { "any", "shinryu", "xmas" } do
				local x = (i - 1) * (tw + 8)
				local ic = Sprite.new("Icon/ticket_" .. k)
				ic.ScaleType = Enum.ScaleType.Fit
				ic.Size = UDim2.fromOffset(34, 34)
				ic.Position = UDim2.fromOffset(x, 173)
				ic.Parent = sf
				h.box(x + 38, 170, tw - 38, g.tix[k], TN[k], function(t)
					g.tix[k] = tonumber(t)
				end)
			end
			h.label("たまご（個数）", 220)
			for i, r in EO do
				local x = ((i - 1) % 3) * (tw + 8)
				local yy = 238 + math.floor((i - 1) / 3) * 46
				local ic = Sprite.new("Misc/egg_" .. r)
				ic.ScaleType = Enum.ScaleType.Fit
				ic.Size = UDim2.fromOffset(34, 34)
				ic.Position = UDim2.fromOffset(x, yy + 3)
				ic.Parent = sf
				h.box(x + 38, yy, tw - 38, g.eggs[r], EN[r] .. "のたまご", function(t)
					g.eggs[r] = tonumber(t)
				end)
			end
			-- モンスター：えらんだ子（押すと外す）と、レア度ごとの一覧（押すと足す・10体まで）
			y = 338
			h.label("モンスター（" .. #g.mons .. "/10・押すと外す）", y)
			y += 20
			for i, m in g.mons do
				local b = Instance.new("ImageButton")
				b.BackgroundColor3 = Color3.fromRGB(40, 34, 70)
				b.Size = UDim2.fromOffset(52, 52)
				b.Position = UDim2.fromOffset(((i - 1) % 10) * 58, y + math.floor((i - 1) / 10) * 58)
				b.Parent = sf
				UI.corner(b, 8)
				if m.shiny then
					UI.stroke(b, UI.C.gold, 2, 0)
				end
				local im = Sprite.new("Mon/" .. m.id, false, m.shiny)
				im.ScaleType = Enum.ScaleType.Fit
				im.Size = UDim2.fromScale(1, 1)
				im.Parent = b
				b.Activated:Connect(function()
					table.remove(g.mons, i)
					openAdmin()
				end)
			end
			y += math.max(1, math.ceil(#g.mons / 10)) * 58 + 4
			local RS = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Ultra" }
			S.rar = S.rar or "Legendary"
			local rw = math.floor((W - 5 * 6) / 6)
			for i, r in RS do
				UI.btn(sf, { text = r, kind = if S.rar == r then "gold" else "sub", ts = 11, size = UDim2.fromOffset(rw, 32), pos = UDim2.fromOffset((i - 1) * (rw + 6), y) }, function()
					S.rar = r
					openAdmin()
				end)
			end
			y += 38
			UI.btn(sf, { text = (if S.shiny then "● " else "") .. "色違いで足す", kind = if S.shiny then "gold" else "sub", ts = 12, size = UDim2.fromOffset(160, 32), pos = UDim2.fromOffset(0, y) }, function()
				S.shiny = not S.shiny
				openAdmin()
			end)
			y += 38
			local ids = {}
			for id, M in Monsters do
				if M.r == S.rar then
					table.insert(ids, id)
				end
			end
			table.sort(ids, function(a, b)
				return (Monsters[a].no or 0) < (Monsters[b].no or 0)
			end)
			local cols = math.max(1, math.floor((W + 6) / 70))
			for i, id in ids do
				local M = Monsters[id]
				local b = Instance.new("ImageButton")
				b.BackgroundColor3 = Color3.fromRGB(30, 26, 54)
				b.Size = UDim2.fromOffset(64, 78)
				b.Position = UDim2.fromOffset(((i - 1) % cols) * 70, y + math.floor((i - 1) / cols) * 84)
				b.Parent = sf
				UI.corner(b, 8)
				local im = Sprite.new("Mon/" .. id, false, S.shiny)
				im.ScaleType = Enum.ScaleType.Fit
				im.Size = UDim2.fromOffset(56, 56)
				im.Position = UDim2.fromOffset(4, 2)
				im.Parent = b
				local t = UI.text({ Text = M.n, TextSize = 9, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -18), Parent = b })
				t.TextScaled = true
				b.Activated:Connect(function()
					if #g.mons >= 10 then
						toast("モンスターは10体までです")
						return
					end
					table.insert(g.mons, { id = id, shiny = S.shiny or nil })
					openAdmin()
				end)
			end
			return y + math.ceil(#ids / cols) * 84 + 8
		end
		-- 予約：編集中なら入力の画面
		local E = S.edit
		if E then
			h.label("日付と時刻（日本時間）", 0)
			local bw5 = math.floor((W - 4 * 6) / 5)
			for i, f in { { "y", "年" }, { "m", "月" }, { "d", "日" }, { "hh", "時" }, { "mi", "分" } } do
				h.box((i - 1) * (bw5 + 6), 18, bw5, E[f[1]], f[2], function(t)
					E[f[1]] = tonumber(t)
				end)
			end
			h.label("長さ（分・1〜1440）", 68)
			h.box(0, 86, math.floor(W / 2) - 6, E.min, "30", function(t)
				E.min = tonumber(t)
			end)
			UI.btn(sf, { text = (if E.rep then "● " else "") .. "毎日くり返す", kind = if E.rep then "gold" else "sub", ts = 13, size = UDim2.fromOffset(math.floor(W / 2), 40), pos = UDim2.fromOffset(math.floor(W / 2), 86) }, function()
				E.rep = not E.rep or nil
				openAdmin()
			end)
			h.label("コメント（受け取りの窓・拡声器に出す・240字まで）", 136)
			h.box(0, 154, W - 170, E.note, "例：クリスマスイベント開催！", function(t)
				E.note = if t ~= "" then t else nil
			end)
			UI.btn(sf, { text = (if E.say then "● " else "") .. "拡声器でも流す", kind = if E.say then "gold" else "sub", ts = 12, size = UDim2.fromOffset(162, 40), pos = UDim2.fromOffset(W - 162, 154) }, function()
				E.say = not E.say or nil
				openAdmin()
			end)
			h.label("落とす物（街に降らせる）", 204)
			h.toggles(222, { { "coin", "コイン" }, { "gem", "ダイヤ" }, { "egg", "虹のたまご" } }, E.drops)
			h.label("バフ", 270)
			h.toggles(288, { { "exp", "経験値2倍" }, { "st", "ステータス2倍" }, { "coin", "コイン2倍" } }, E.buffs)
			-- 最大の数・コイン1個の量・ダイヤ1個の量（空欄＝ランダム）
			local w3 = math.floor((W - 12) / 3)
			h.label("最大の数（1〜200）", 336)
			UI.text({ Text = "コイン1個の量", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(w3, 18), Position = UDim2.fromOffset(w3 + 6, 334), Parent = sf })
			UI.text({ Text = "ダイヤ1個の量", TextSize = 15, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(w3, 18), Position = UDim2.fromOffset(2 * (w3 + 6), 334), Parent = sf })
			h.box(0, 354, w3, E.max, "100", function(t)
				E.max = tonumber(t)
			end)
			h.box(w3 + 6, 354, w3, E.cv, "ランダム(300〜1500)", function(t)
				E.cv = tonumber(t)
			end)
			h.box(2 * (w3 + 6), 354, w3, E.gv, "ランダム(1か5)", function(t)
				E.gv = tonumber(t)
			end)
			h.note("曲：" .. (if E.sid then h.songName(E.sid) else "いつもの曲") .. "（雨のあいだ流す）", 402)
			UI.btn(sf, { text = "BGMタブの曲にする", kind = "sub", ts = 12, size = UDim2.fromOffset(180, 36), pos = UDim2.fromOffset(W - 180, 398) }, function()
				E.sid = h.cfg.sid
				toast("曲：" .. h.songName(E.sid))
				openAdmin()
			end)
			h.label("終わりのメッセージ（終わったときに拡声器で流す・空欄＝なし）", 446)
			h.box(0, 464, W, E.endNote, "例：参加ありがとう！またね！", function(t)
				E.endNote = if t ~= "" then t else nil
			end)
			h.label("プレゼント（時間内にゲームにいた人へ・1人1回）", 514)
			h.note(giftText(E.gift), 532)
			UI.btn(sf, { text = "プレゼントをえらぶ", kind = "gold", ts = 13, size = UDim2.fromOffset(200, 40), pos = UDim2.fromOffset(W - 200, 514) }, function()
				RV.admTab = "gift"
				RV.admScroll = nil
				openAdmin()
			end)
			local hw = math.floor((W - 8) / 2)
			UI.btn(sf, { text = "保存する", kind = "green", ts = 15, size = UDim2.fromOffset(hw, 46), pos = UDim2.fromOffset(0, 572) }, function()
				local ok, t = pcall(fromJ, math.floor(E.y or 0), math.floor(E.m or 0), math.floor(E.d or 0), math.floor(E.hh or 0), math.floor(E.mi or 0))
				if not ok or not E.y or E.y < 2025 or not E.d or E.d < 1 or E.d > 31 or (E.hh or 0) > 23 or (E.mi or 0) > 59 then
					toast("日付か時刻がおかしいです")
					return
				end
				local dl, bl = {}, {}
				for k in E.drops do
					table.insert(dl, k)
				end
				for k in E.buffs do
					table.insert(bl, k)
				end
				R.Admin:FireServer("schedSave", { id = E.id, t = t, min = math.clamp(math.floor(E.min or 30), 1, 1440), rep = if E.rep then "day" else nil, note = E.note, say = E.say, endNote = E.endNote, drops = dl, buffs = bl, max = E.max, cv = E.cv, gv = E.gv, sid = E.sid, gift = E.gift })
				S.edit = nil
				S.day = { E.y, E.m, E.d }
				S.ym = { E.y, E.m }
				openAdmin()
			end)
			UI.btn(sf, { text = "やめる", kind = "red", ts = 14, size = UDim2.fromOffset(hw, 46), pos = UDim2.fromOffset(hw + 8, 572) }, function()
				S.edit = nil
				openAdmin()
			end)
			return 628
		end
		-- カレンダー
		local Y, M = S.ym[1], S.ym[2]
		UI.btn(sf, { text = "<", kind = "sub", ts = 16, size = UDim2.fromOffset(44, 34), pos = UDim2.fromOffset(0, 0) }, function()
			S.ym = if M == 1 then { Y - 1, 12 } else { Y, M - 1 }
			openAdmin()
		end)
		UI.text({ Text = Y .. "年" .. M .. "月", TextSize = 18, Size = UDim2.fromOffset(W - 200, 34), Position = UDim2.fromOffset(50, 0), Parent = sf })
		UI.btn(sf, { text = ">", kind = "sub", ts = 16, size = UDim2.fromOffset(44, 34), pos = UDim2.fromOffset(W - 144, 0) }, function()
			S.ym = if M == 12 then { Y + 1, 1 } else { Y, M + 1 }
			openAdmin()
		end)
		UI.btn(sf, { text = "今日", kind = "gold", ts = 13, size = UDim2.fromOffset(90, 34), pos = UDim2.fromOffset(W - 90, 0) }, function()
			S.ym = { tn.year, tn.month }
			S.day = { tn.year, tn.month, tn.day }
			openAdmin()
		end)
		local cw = math.floor((W - 6 * 4) / 7)
		for i, wd in { "日", "月", "火", "水", "木", "金", "土" } do
			UI.text({ Text = wd, TextSize = 12, TextColor3 = if i == 1 then Color3.fromRGB(255, 120, 120) elseif i == 7 then Color3.fromRGB(120, 180, 255) else UI.C.mute, Size = UDim2.fromOffset(cw, 18), Position = UDim2.fromOffset((i - 1) * (cw + 4), 40), Parent = sf })
		end
		local first = jst(fromJ(Y, M, 1)).wday
		local days = jst(fromJ(Y, M + 1, 1) - 86400).day
		local rows = math.ceil((first - 1 + days) / 7)
		for d = 1, days do
			local k = first - 1 + d - 1
			local cx, cy = (k % 7) * (cw + 4), 60 + math.floor(k / 7) * 44
			local n = #onDay(Y, M, d)
			local selD = S.day[1] == Y and S.day[2] == M and S.day[3] == d
			local today = tn.year == Y and tn.month == M and tn.day == d
			local b = UI.btn(sf, { text = tostring(d), kind = if selD then "gold" else "sub", ts = 14, size = UDim2.fromOffset(cw, 40), pos = UDim2.fromOffset(cx, cy) }, function()
				S.day = { Y, M, d }
				openAdmin()
			end)
			if today then
				UI.stroke(b, Color3.fromRGB(120, 255, 160), 2, 0)
			end
			if n > 0 then
				UI.badge(b, tostring(n), Color3.fromRGB(255, 90, 90))
			end
		end
		y = 60 + rows * 44 + 8
		-- えらんだ日の予約
		local sy, sm, sd = S.day[1], S.day[2], S.day[3]
		h.label(sm .. "月" .. sd .. "日の予約（日本時間）", y)
		UI.btn(sf, { text = "＋ この日に予約を追加", kind = "green", ts = 13, size = UDim2.fromOffset(210, 34), pos = UDim2.fromOffset(W - 210, y - 6) }, function()
			S.edit = newDraft(nil)
			RV.admScroll = nil
			openAdmin()
		end)
		y += 34
		local L = onDay(sy, sm, sd)
		if not S.loaded then
			h.note("読みこみ中…", y)
			y += 30
		elseif #L == 0 then
			h.note("この日の予約はありません", y)
			y += 30
		end
		for _, e in L do
			local it = e.it
			local tj = jst(e.st)
			local live = now >= e.st and now < e.st + it.min * 60
			local card = UI.frame({ BackgroundColor3 = if live then Color3.fromRGB(40, 70, 50) else Color3.fromRGB(34, 30, 62), Size = UDim2.fromOffset(W, 78), Position = UDim2.fromOffset(0, y), Parent = sf })
			UI.corner(card, 8)
			UI.text({ Text = string.format("%02d:%02d〜　%d分", tj.hour, tj.min, it.min) .. (if it.rep then "　毎日" else "") .. (if live then "　開催中" else ""), TextSize = 14, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -250, 0, 20), Position = UDim2.fromOffset(10, 6), Parent = card })
			local st = UI.text({ Text = summary(it), TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -250, 0, 46), Position = UDim2.fromOffset(10, 28), Parent = card })
			st.TextTruncate = Enum.TextTruncate.AtEnd
			UI.btn(card, { text = "編集", kind = "gold", ts = 12, size = UDim2.fromOffset(70, 34), pos = UDim2.new(1, -236, 0, 22) }, function()
				S.edit = newDraft(it)
				RV.admScroll = nil
				openAdmin()
			end)
			UI.btn(card, { text = "コピー", kind = "sub", ts = 12, size = UDim2.fromOffset(70, 34), pos = UDim2.new(1, -160, 0, 22) }, function()
				-- 同じ中身で新しい予約（日時はこの日の同じ時刻）
				local dft = newDraft(it)
				dft.id = nil
				dft.y, dft.m, dft.d = sy, sm, sd
				S.edit = dft
				RV.admScroll = nil
				openAdmin()
			end)
			local arm = S.del == it.id
			UI.btn(card, { text = if arm then "本当に消す" else "削除", kind = "red", ts = 12, size = UDim2.fromOffset(78, 34), pos = UDim2.new(1, -84, 0, 22) }, function()
				if arm then
					S.del = nil
					R.Admin:FireServer("schedDel", it.id)
				else
					S.del = it.id
					openAdmin()
				end
			end)
			y += 84
		end
		return y + 4
	end
	-- プレゼントを受け取ったとき：光の中に「イベントでゲットしました！」と、もらった物の絵
	R.Notice.OnClientEvent:Connect(function(kind, a)
		if kind ~= "gift" or type(a) ~= "table" or type(a.gift) ~= "table" then
			return
		end
		local g = a.gift
		local items = {}
		if (g.coins or 0) > 0 then
			table.insert(items, { "Icon/coin", "コイン ×" .. UI.fmt(g.coins) })
		end
		if (g.gems or 0) > 0 then
			table.insert(items, { "Icon/gem", "ダイヤ ×" .. UI.fmt(g.gems) })
		end
		local TN = { any = "共通チケット", shinryu = "神竜祭チケット", xmas = "クリスマスチケット" }
		for k, v in g.tix or {} do
			if v > 0 and TN[k] then
				table.insert(items, { "Icon/ticket_" .. k, TN[k] .. " ×" .. v })
			end
		end
		local EN = { white = "白", silver = "銀", gold = "金", red = "赤", pink = "ピンク", rainbow = "虹" }
		for _, r in { "white", "silver", "gold", "red", "pink", "rainbow" } do
			local v = (g.eggs or {})[r] or 0
			if v > 0 then
				table.insert(items, { "Misc/egg_" .. r, EN[r] .. "のたまご ×" .. v })
			end
		end
		for _, m in g.mons or {} do
			local M = Monsters[m.id]
			table.insert(items, { "Mon/" .. m.id, (if m.shiny then "色違い " else "") .. (M and M.n or m.id), m.shiny })
		end
		task.delay(0.5, function()
			-- ほかの窓（放置の報酬など）が開いていたら、閉じるまで待つ（最大60秒）
			local w0 = os.clock()
			while modal and os.clock() - w0 < 60 do
				task.wait(0.5)
			end
			local cols = math.min(4, math.max(1, #items))
			local rowsN = math.ceil(#items / cols)
			local _, body, bw, bh = openModal("イベントプレゼント", 520, 150 + rowsN * 110)
			body.ClipsDescendants = true
			local rays = Sprite.new("Fx/up_rays")
			rays.AnchorPoint = Vector2.new(0.5, 0.5)
			rays.Size = UDim2.fromOffset(700, 700)
			rays.Position = UDim2.new(0.5, 0, 0, 120)
			rays.ImageColor3 = Color3.fromRGB(255, 220, 120)
			rays.ImageTransparency = 0.75
			rays.ZIndex = 0
			rays.Parent = body
			local c
			c = RunService.Heartbeat:Connect(function()
				if not rays.Parent then
					c:Disconnect()
					return
				end
				rays.Rotation = (os.clock() * 12) % 360
			end)
			local t = UI.text({ Text = "イベントでゲットしました！", TextSize = 24, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 4), ZIndex = 3, Parent = body })
			UI.pop(t)
			if type(a.note) == "string" then
				UI.text({ Text = a.note, TextSize = 14, TextWrapped = true, Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 36), ZIndex = 3, Parent = body })
			end
			local cw = math.floor((bw - 10 * (cols - 1)) / cols)
			for i, it in items do
				local x = ((i - 1) % cols) * (cw + 10)
				local yy = 80 + math.floor((i - 1) / cols) * 110
				local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 24, 56), BackgroundTransparency = 0.2, Size = UDim2.fromOffset(cw, 100), Position = UDim2.fromOffset(x, yy), ZIndex = 2, Parent = body })
				UI.corner(f, 10)
				UI.stroke(f, if it[3] then UI.C.gold else Color3.fromRGB(120, 110, 180), 2, 0)
				local im = Sprite.new(it[1], false, it[3])
				im.ScaleType = Enum.ScaleType.Fit
				im.AnchorPoint = Vector2.new(0.5, 0)
				im.Size = UDim2.fromOffset(64, 64)
				im.Position = UDim2.new(0.5, 0, 0, 6)
				im.ZIndex = 3
				im.Parent = f
				local l = UI.text({ Text = it[2], TextSize = 12, TextWrapped = true, Size = UDim2.new(1, -6, 0, 26), Position = UDim2.new(0, 3, 1, -28), ZIndex = 3, Parent = f })
				l.TextScaled = true
				f.Visible = false
				task.delay(0.15 * i, function()
					f.Visible = true
					UI.pop(f)
					Audio.sfx("coin", 0)
				end)
			end
			Audio.sfx("fanfare", 0)
			UI.btn(body, { text = "OK", kind = "green", ts = 16, size = UDim2.fromOffset(160, 42), anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -4) }, function()
				closeModal()
			end)
		end)
	end)
	R.Admin:FireServer("check")
end

-- ふきだし：スタンプ（チームの人だけ）と、Robloxのチャット（キャラの頭の上・ルームのカードの上）
do
	local Stamps = require(Shared.Config.Stamps)
	local function bubble(uid: number, text: string, stamp: boolean?, si: number?)
		-- マイルームの中：部屋の人の頭の上に出す
		if RV.Home and RV.Home.isOpen() and RV.Home.bubble(uid, text, stamp, si) then
			return
		end
		local inRoom = Panels.roomBubble(uid, text, stamp, si)
		-- ルームの窓で押したスタンプは、ルームのカードの上だけに出す（街のキャラの頭の上には出さない）
		if stamp and inRoom then
			return
		end
		local a = actors["p" .. tostring(uid)]
		if not a or not a.root.Parent then
			return
		end
		if a.bub then
			a.bub:Destroy()
		end
		-- スタンプの絵（tools/stamp_cut.py）：頭の上にポンと出る
		local sk = if si then "Stamp/stamp_" .. si else nil
		if sk and Sprite.content(sk) then
			local im = Sprite.new(sk)
			im.ScaleType = Enum.ScaleType.Fit
			im.ResampleMode = Enum.ResamplerMode.Default
			im.AnchorPoint = Vector2.new(0.5, 1)
			im.Size = UDim2.fromOffset(84, 84)
			im.Position = UDim2.fromOffset(0, -96)
			im.ZIndex = 20
			im.Parent = a.root
			UI.pop(im)
			a.bub = im
			task.delay(3.5, function()
				if im.Parent then
					UI.tween(im, 0.3, { ImageTransparency = 1 })
					task.delay(0.32, function()
						im:Destroy()
					end)
				end
			end)
			return
		end
		local b = UI.text({ Text = text, TextSize = if stamp then 14 else 12, TextWrapped = true, TextColor3 = Color3.fromRGB(40, 30, 60), BackgroundTransparency = 0, BackgroundColor3 = if stamp then Color3.fromRGB(255, 244, 200) else Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, -100), ZIndex = 20, Parent = a.root })
		UI.noStroke(b)
		-- 幅0から自動で広げると、折り返しで1文字ずつの幅に決まってしまう（1文字しか見えない）。文の大きさを測って決める
		local ts = game:GetService("TextService"):GetTextSize(text, b.TextSize, b.Font, Vector2.new(166, 1000))
		b.Size = UDim2.fromOffset(math.ceil(ts.X) + 16, math.min(math.ceil(ts.Y) + 10, 200))
		UI.corner(b, 8)
		UI.stroke(b, if stamp then UI.C.gold else Color3.fromRGB(150, 140, 190), 2, 0)
		UI.pad(b, 7, 4)
		UI.pop(b)
		a.bub = b
		task.delay(if stamp then 3.5 else 5, function()
			if b.Parent then
				UI.tween(b, 0.3, { BackgroundTransparency = 1, TextTransparency = 1 })
				task.delay(0.32, function()
					b:Destroy()
				end)
			end
		end)
	end
	R.Talk.OnClientEvent:Connect(function(uid, i)
		local t = Stamps[i]
		if typeof(uid) == "number" and t then
			bubble(uid, t, true, i)
		end
	end)
	-- Robloxのチャット（フィルターずみの文）
	local TCS = game:GetService("TextChatService")
	TCS.MessageReceived:Connect(function(msg: TextChatMessage)
		local src = msg.TextSource
		if src and msg.Text ~= "" then
			bubble(src.UserId, msg.Text, false)
		end
	end)
	-- スタンプをえらぶ窓（ルームの窓より上に出す）
	local sl = layer("Stamp")
	sl.ZIndex = 30
	local box = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 12, 34), BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(1, -150, 1, -150), Visible = false, Active = true, Parent = sl })
	UI.corner(box, 10)
	UI.stroke(box, UI.C.gold, 2, 0)
	UI.pad(box, 8, 8)
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(66, 66)
	gl.CellPadding = UDim2.fromOffset(6, 6)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = box
	local lastT = 0
	for i, t in Stamps do
		local sk = "Stamp/stamp_" .. i
		local hasArt = Sprite.content(sk) ~= nil
		local b = UI.button({ Text = if hasArt then "" else t, TextSize = 10, TextWrapped = true, BackgroundColor3 = Color3.fromRGB(40, 30, 70), BackgroundTransparency = 0.3, TextColor3 = Color3.fromRGB(255, 244, 200), LayoutOrder = i, Parent = box }, function()
			box.Visible = false
			if os.clock() - lastT < 1.2 then
				return
			end
			lastT = os.clock()
			R.Talk:FireServer(i)
		end)
		UI.corner(b, 8)
		if hasArt then
			local im = Sprite.new(sk)
			im.ScaleType = Enum.ScaleType.Fit
			im.ResampleMode = Enum.ResamplerMode.Default
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Position = UDim2.fromScale(0.5, 0.5)
			im.Size = UDim2.new(1, -4, 1, -4)
			im.Parent = b
		end
	end
	RV.stampOpen = function()
		box.Visible = not box.Visible
		-- ルームの窓のときはまんなか下、バトルのときはスタンプボタンの上
		if RV.Home and RV.Home.isOpen() then
			-- マイルーム：右上のスタンプボタンの下
			box.AnchorPoint = Vector2.new(1, 0)
			box.Position = UDim2.new(1, -10, 0, 80)
		elseif Panels.current ~= nil then
			box.AnchorPoint = Vector2.new(0.5, 1)
			box.Position = UDim2.new(0.5, 0, 1, -70)
		else
			box.AnchorPoint = Vector2.new(1, 1)
			box.Position = UDim2.new(1, -152, 1, -172)
		end
	end
	-- バトルのスタンプボタン（2人以上の協力バトルだけ。オートボタンの左）
	local sb = Instance.new("ImageButton")
	sb.Name = "StampBtn"
	sb.BackgroundTransparency = 1
	sb.AnchorPoint = Vector2.new(1, 1)
	sb.Size = UDim2.fromOffset(58, 58)
	sb.Position = UDim2.new(1, -152, 1, -108)
	sb.Visible = false
	Sprite.apply(sb :: any, "Icon/btn_stamp")
	local sbShown = "Icon/btn_stamp"
	sb.Parent = battleHud
	UI.text({ Text = "スタンプ", TextSize = 10, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(60, 13), Position = UDim2.new(0.5, 0, 1, 1), Parent = sb })
	sb.Activated:Connect(function()
		RV.stampOpen()
	end)
	RunService.Heartbeat:Connect(function()
		local on = scene == "battle" and (RV.sn or 1) >= 2
		sb.Visible = on
		-- オートのボタンがないとき（レイド）は、空いた所につめてダッシュのとなりに置く
		local sx = if RV.autoOk == true then -152 else -82
		if sb.Position.X.Offset ~= sx then
			sb.Position = UDim2.new(1, sx, 1, -108)
			box.Position = UDim2.new(1, sx, 1, -172)
		end
		-- スタンプの窓が開いている間は金色のボタン
		local sImg = if box.Visible then "Icon/btn_stamp_on" else "Icon/btn_stamp"
		if sImg ~= sbShown then
			sbShown = sImg
			Sprite.apply(sb :: any, sImg)
		end
		-- バトル・パネル・マイルームのどれでもないときは閉じる
		if box.Visible and not on and Panels.current == nil and not (RV.Home and RV.Home.isOpen()) then
			box.Visible = false
		end
	end)
end

R.Notice.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "piano" and RV.Lounge then
		RV.Lounge.note(a, b)
		return
	end
	if kind == "roomlike" then
		if a == "" then
			-- いない間についたいいね
			toast("いない間に、部屋にいいねが " .. tostring(c) .. " こつきました（いいね " .. tostring(b) .. "）")
		else
			toast(tostring(a) .. " さんがあなたの部屋にいいねしました（いいね " .. tostring(b) .. "）")
		end
		return
	end
	if kind == "snowHold" and scene == "town" then
		local uid = tonumber(a)
		if uid then
			local t0 = os.clock()
			RV.otherHold[uid] = t0
			RV.holdBall(uid, function()
				if RV.otherHold[uid] ~= t0 then
					return nil
				end
				return math.clamp((os.clock() - t0 - 0.15) / 1.05, 0, 1)
			end)
		end
		return
	end
	if kind == "snow" and type(a) == "table" and scene == "town" then
		RV.otherHold[a.u] = nil
		-- 雪玉：投げた人の手もとから、山なりに飛んで、当たったら雪がはじける＋相手がぶるっとする
		local th = actors["p" .. tostring(a.u)]
		Audio.sfx("snowThrow")
		local function kk(ac, kind: string, dx: number, dy: number)
			local l = math.max(1, math.sqrt(dx * dx + dy * dy))
			ac.kick = { t = 0, dur = if kind == "lunge" then 0.24 else 0.3, dx = dx / l, dy = dy / l, kind = kind }
		end
		if th then
			kk(th, "lunge", a.tx - a.fx, a.ty - a.fy)
		end
		local big = tonumber(a.big) or 0
		local bs = math.floor(14 * (1 + 1.6 * big) + 0.5)
		local ball = Sprite.new("Misc/snowball")
		ball.Size = UDim2.fromOffset(bs, bs)
		ball.AnchorPoint = Vector2.new(0.5, 0.5)
		ball.ZIndex = 4000
		ball.Parent = actorsLayer
		local fx, fy, tx, ty = a.fx, a.fy - 40, a.tx, a.ty - 40
		local dur = math.clamp(math.sqrt((tx - fx) ^ 2 + (ty - fy) ^ 2) / 420, 0.25, 0.6)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < dur and ball.Parent do
				local p = (os.clock() - t0) / dur
				ball.Position = UDim2.fromOffset(fx + (tx - fx) * p, fy + (ty - fy) * p - math.sin(p * math.pi) * 36)
				ball.Rotation = p * 360
				task.wait()
			end
			ball:Destroy()
			Fx.sheet("xm_hit", tx, ty + 8, 56 * (1 + big), 0.5, { g = true })
			if a.hit then
				local tg = actors["p" .. tostring(a.hit)]
				if tg then
					kk(tg, "snow", tx - fx, ty - fy)
					if a.fall then
						task.delay(0.25, function()
							Audio.sfx("snowFall")
						end)
						-- すべって転ぶ：投げられた向きへすべって横になり、少しして起きあがる
						tg.fall = { t = 0, dur = 1.9, dx = if tx >= fx then 1 else -1 }
						local t = UI.text({ Text = "すってーん！", TextSize = 11, TextColor3 = Color3.fromRGB(255, 255, 255), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(100, 14), Position = UDim2.fromOffset(tx, ty - 70), ZIndex = 4001, Parent = actorsLayer })
						t.TextStrokeTransparency = 0
						t.TextStrokeColor3 = Color3.fromRGB(40, 70, 120)
						game:GetService("TweenService"):Create(t, TweenInfo.new(1.2), { Position = UDim2.fromOffset(tx, ty - 90), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
						task.delay(1.3, function()
							t:Destroy()
						end)
					end
				end
				Audio.sfx("snowHit")
				if a.n then
					local t = UI.text({ Text = "ヒット！ " .. a.n, TextSize = 10, TextColor3 = Color3.fromRGB(180, 220, 255), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(90, 14), Position = UDim2.fromOffset(a.fx, a.fy - 100), ZIndex = 4001, Parent = actorsLayer })
					t.TextStrokeTransparency = 0
					game:GetService("TweenService"):Create(t, TweenInfo.new(1.1), { Position = UDim2.fromOffset(a.fx, a.fy - 124), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
					task.delay(1.2, function()
						t:Destroy()
					end)
				end
			end
		end)
		return
	end
	if kind == "snap" then
		-- 撮影：3・2・1 のあと白く光って、少しのあいだ画面のボタンを消す（そのあいだにスクショ）
		task.spawn(function()
			local sg = Instance.new("ScreenGui")
			sg.Name = "PhotoSnap"
			sg.IgnoreGuiInset = true
			sg.DisplayOrder = 50
			sg.Parent = hud.Parent
			local who = UI.text({ Text = tostring(a) .. " さんが撮影します！", TextSize = 18, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(400, 24), Position = UDim2.new(0.5, 0, 0, 70), Parent = sg })
			who.TextStrokeTransparency = 0.2
			for n = 3, 1, -1 do
				local t = UI.text({ Text = tostring(n), TextSize = 90, TextColor3 = Color3.fromRGB(255, 226, 120), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(200, 110), Position = UDim2.fromScale(0.5, 0.42), Parent = sg })
				t.TextStrokeTransparency = 0
				UI.pop(t)
				Audio.sfx("click")
				task.wait(0.8)
				t:Destroy()
			end
			who:Destroy()
			local was = hud.Enabled
			hud.Enabled = false
			-- ボタン類を消した画面を Roblox のキャプチャで撮って、端末のギャラリー（写真）に保存するかを聞く
			task.wait(0.1)
			pcall(function()
				local CS = game:GetService("CaptureService")
				CS:CaptureScreenshot(function(id)
					pcall(function()
						CS:PromptSaveCapturesToGallery({ id }, function() end)
					end)
				end)
			end)
			task.wait(0.15)
			local fl = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(1, 1), Parent = sg })
			Audio.sfx("pon")
			game:GetService("TweenService"):Create(fl, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			task.wait(2.5)
			hud.Enabled = was
			sg:Destroy()
		end)
		return
	end
	if kind == "plan" then
		Panels.planGo(a, b == true)
		return
	end
	if kind == "afkFail" then
		if type(a) == "table" then
			RV.resumeGo(a, "入り直せなかったので、このまま")
		else
			toast("入り直しがうまくいきませんでした。少ししてからもう一度ためします")
		end
		return
	end
	if kind == "toss" then
		tossCoins(a, b, c)
		return
	end
	if kind == "ftWin" then
		task.delay(2.5, function()
			toast(tostring(a) .. " さんが噴水ルーレットで限定モンスター「" .. (Monsters[Fountain.mon] or { n = "?" }).n .. "」" .. (if b then "（色違い）" else "") .. "をゲット！", "Icon/fountain")
		end)
		return
	end
	if kind == "afkParty" then
		toast("放置が長いので、チームのみんなで入り直します（そろって続きから再開）")
		return
	end
	if kind == "grpGot" then
		-- だれかが公式コミュニティの特典を受け取った（にぎわい）
		toast(tostring(a) .. " さんが公式コミュニティに参加して特典をゲット！", "Icon/gem")
		return
	end
	if kind == "pass" or kind == "pack" then
		local SC = require(Shared.Config.Shop)
		for _, p in (if kind == "pass" then SC.PASSES else SC.PACKS) do
			if p.key == a then
				toast("「" .. p.n .. "」を受け取った！ ありがとうございます", p.ic or "Icon/gift")
			end
		end
		Audio.sfx("fanfare")
		Panels.refresh()
		return
	end
	if kind == "gems" then
		toast(Panels.fmt(a) .. " ダイヤを受け取った！ ありがとうございます", "Icon/gem")
		Audio.sfx("fanfare")
		Panels.refresh()
		return
	end
	if kind == "idle" then
		task.delay(1.5, function()
			if scene == "town" and not modal then
				Panels.idle(a, b, c)
			else
				toast("放置中に " .. Panels.fmt(a) .. " コインを集めました")
			end
		end)
	end
end)

-- 次のバトルが始まったら、前のリザルト（ファンファーレの途中など）は出さない
RV.battleGen = 0
R.Result.OnClientEvent:Connect(function(res)
	if res.pro then
		-- 序章のおわり：リザルトの代わりに霧の主の呪い → 街へ
		local PR = require(script.Prologue)
		PR.sceneFn = function()
			return scene
		end
		task.spawn(PR.curse, function()
			R.ReturnTown:FireServer(nil)
		end)
		return
	end
	Audio.sfx("fanfare")
	myVote = false
	local gen = RV.battleGen
	if res.raid then
		local nm = RV.R.B[res.raid] and RV.R.B[res.raid].n or ""
		if res.clear then
			showBanner("レイドクリア！", nm .. " を倒した！", UI.C.gold)
			flashScreen(UI.C.gold, 0.4, 0.6)
		else
			showBanner(if res.quit then "撤退" else "時間切れ…", nm .. " の残りHP " .. math.floor((res.f1 or 0) * 1000 + 0.5) / 10 .. "%（今日はここから再開）", UI.C.red)
		end
	elseif res.clear then
		-- ストーリー・ダンジョンは、このあとのファンファーレの画面で見せる
		flashScreen(UI.C.gold, 0.4, 0.6)
	end
	task.delay(if res.raid then 1.2 else 0.8, function()
		if gen ~= RV.battleGen then
			return
		end
		if res.raid and res.clear then
			-- レイドクリア：先に宝箱を開ける演出
			Panels.raidChest(res, function()
				Panels.result(res)
			end)
		elseif res.story then
			-- ストーリー：ボスのあとの会話 → リザルト → 実績の達成
			local function after()
				if gen ~= RV.battleGen then
					return
				end
				Panels.result(res)
				for i, n in res.ach or {} do
					task.delay(1 + i * 2.4, function()
						showBanner("実績達成！", n .. "（ストーリーの「実績・称号」で受け取れます）", UI.C.gold)
					end)
				end
			end
			local ch, si = string.match(res.story, "^(%d+)%-(%d+)$")
			local sd = Story.CH[tonumber(ch) or 1] and Story.CH[tonumber(ch) or 1].st[tonumber(si) or 1]
			local A = profile and profile.auto
			local autoGo = type(A) == "table" and A.on and A.af ~= "stop"
			Panels.fanfare(res, function()
				if gen ~= RV.battleGen then
					return
				end
				if res.clear and sd and sd.after and not autoGo then
					Panels.talk(sd.after, after, { ch = tonumber(ch) or 1, st = tonumber(si) or 1, after = true })
				else
					after()
				end
			end)
		else
			Panels.fanfare(res, function()
				if gen ~= RV.battleGen then
					return
				end
				Panels.result(res)
			end)
		end
	end)
end)

--------------------------------------------------------------------------------
-- 画面の切りかえ
local switching = false
local xmasBgm = false -- クリスマスのダンジョンはクリスマスの曲
local function setScene(sc: string, did: string?)
	local key = sc .. (did or "")
	if sceneKey == key then
		return
	end
	sceneKey = key
	scene = sc
	RV.on = sc == "battle" and did == "Raid"
	xmasBgm = did == "Xmas"
	Audio.bgm(if sc == "battle" then (if xmasBgm then "xmas" else "battle") else "town")
	switching = true
	if Panels.current ~= "room" or sc == "battle" then
		closeModal()
	end
	if sc == "battle" then
		-- 前のバトルのファンファーレ・リザルトが残らないように（チームのオートで次へ進んだときなど）
		RV.battleGen += 1
		if confirmBox then
			confirmBox:Destroy()
			confirmBox = nil
		end
	end
	clearActors()
	townHud.Visible = sc == "town"
	battleHud.Visible = sc == "battle"
	tint.BackgroundTransparency = 1
	-- 読み込みの幕：地面を作り終えて、カメラが落ちつくまで隠す（変な位置の地面が見えないように）
	local cv = RV.cover
	if not cv then
		cv = UI.frame({ Name = "LoadCover", BackgroundColor3 = Color3.fromRGB(11, 8, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), ZIndex = 90, Active = true, Parent = root })
		local spin = Sprite.new("Icon/auto_spin")
		spin.Name = "Spin"
		spin.AnchorPoint = Vector2.new(0.5, 0.5)
		spin.Size = UDim2.fromOffset(40, 40)
		spin.Position = UDim2.new(0.5, 0, 0.5, -16)
		spin.ZIndex = 91
		spin.Parent = cv
		UI.text({ Name = "Txt", Text = "読み込み中…", TextSize = 16, Size = UDim2.fromOffset(300, 22), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 14), ZIndex = 91, Parent = cv })
		task.spawn(function()
			while cv.Parent do
				local dt = task.wait()
				if cv.Visible then
					spin.Rotation = (spin.Rotation + dt * 240) % 360
				end
			end
		end)
		RV.cover = cv
	end
	RV.coverN = (RV.coverN or 0) + 1
	local myCover = RV.coverN
	cv.Visible = true
	cv.BackgroundTransparency = 0
	RV.sbx0, RV.sbx1 = nil, nil
	buildGround(sc, did)
	switching = false
	task.delay(0.5, function()
		if RV.coverN ~= myCover then
			return
		end
		UI.tween(cv, 0.3, { BackgroundTransparency = 1 })
		for _, c in cv:GetChildren() do
			if c:IsA("ImageLabel") then
				UI.tween(c, 0.3, { ImageTransparency = 1 })
			elseif c:IsA("TextLabel") then
				UI.tween(c, 0.3, { TextTransparency = 1 })
			end
		end
		task.wait(0.3)
		if RV.coverN == myCover then
			cv.Visible = false
			for _, c in cv:GetChildren() do
				if c:IsA("ImageLabel") then
					c.ImageTransparency = 0
				elseif c:IsA("TextLabel") then
					c.TextTransparency = 0
				end
			end
		end
	end)
end

-- パーティ（バトル）：タップで交代
local partyIcons = {}
local function refreshParty(me)
	if not profile then
		return
	end
	local list = {}
	for _, uid in profile.party do
		for _, m in profile.mons do
			if m.uid == uid then
				table.insert(list, m)
			end
		end
	end
	for i, m in list do
		local ic = partyIcons[i]
		if not ic or ic.uid ~= m.uid then
			if ic then
				ic.f:Destroy()
			end
			local f = UI.cell({ Size = UDim2.fromOffset(52, 46), Position = UDim2.fromOffset((i - 1) * 56, 0), Parent = partyRow }, function()
				R.Switch:FireServer(i)
			end)
			local img = Sprite.new("Mon/" .. m.id, false, m.shiny)
			img.Size = UDim2.fromOffset(40, 40)
			img.Position = UDim2.fromOffset(6, 3)
			img.Parent = f
			UI.text({ Text = "Lv" .. (m.lv or 1), TextSize = 10, TextColor3 = UI.C.gold, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(40, 12), Position = UDim2.new(1, -2, 1, -1), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = f })
			ic = { f = f, uid = m.uid }
			partyIcons[i] = ic
		end
		UI.select(ic.f, me and me.lead == i)
		ic.f.BackgroundTransparency = if me and me.lead ~= i and (me.sw or 0) > 0 then 0.6 else 0
	end
	for i = #list + 1, #partyIcons do
		partyIcons[i].f:Destroy()
		partyIcons[i] = nil
	end
end

local function refreshItems(me)
	if not profile then
		return
	end
	for i, k in BAIT_ORDER do
		local n = profile.baits[k] or 0
		local b = itemBtns[k]
		if not b then
			local f = UI.cell({ Size = UDim2.fromOffset(46, 56), Position = UDim2.fromOffset((i - 1) * 50, 0), Parent = itemBar }, function()
				R.Item:FireServer(k)
			end)
			local ic = Sprite.new("Icon/bait_" .. k)
			ic.Size = UDim2.fromOffset(34, 34)
			ic.Position = UDim2.fromOffset(6, 2)
			ic.Parent = f
			local t = UI.text({ Text = "", TextSize = 12, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 38), Parent = f })
			local cdv = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 3, Parent = f })
			UI.corner(cdv, 10)
			b = { f = f, t = t, cd = cdv }
			itemBtns[k] = b
		end
		b.t.Text = "×" .. n
		b.f.Visible = n > 0 or k == "normal" or k == "good" or k == "super"
		b.cd.Size = UDim2.fromScale(1, math.clamp((me and me.cd or 0) / 6, 0, 1))
	end
	-- 持っているものだけ詰めて並べる
	local x = 0
	for _, k in BAIT_ORDER do
		local b = itemBtns[k]
		if b.f.Visible then
			b.f.Position = UDim2.fromOffset(x, 0)
			x += 50
		end
	end
	itemBar.Size = UDim2.fromOffset(math.max(x, 50), 58)
end

local projectiles = {}
-- キャラを少し動かす：攻撃するモンスターは一度うしろに引いてから前へ、当たった敵は押されて赤く光る
local function kick(a, kind: string, dx: number, dy: number)
	if not a then
		return
	end
	local l = math.max(1, math.sqrt(dx * dx + dy * dy))
	a.kick = { t = 0, dur = if kind == "lunge" then 0.24 else 0.22, dx = dx / l, dy = dy / l, kind = kind }
end

local function monAt(x: number, y: number)
	local best, bd = nil, 40
	for _, a in actors do
		if a.kind == "mon" then
			local d = math.abs(a.x - x) + math.abs(a.y - y)
			if d < bd then
				best, bd = a, d
			end
		end
	end
	return best
end

local function shot(x: number, y: number, eid: number, el: string?, big: any?)
	local tgt = actors["e" .. eid]
	local sec = if typeof(big) == "string" then big else nil -- シークレットの技（当たったら専用の演出）
	local isBig = big == 1 or sec ~= nil
	local holder, step, e = Fx.missile(x, y, el, isBig)
	local tx, ty = x, y
	if tgt then
		tx, ty = tgt.x, tgt.y - tgt.dh * 0.45
	end
	local T = math.max(0.12, math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2) / 460)
	local ma = monAt(x, y + 26)
	if ma and ma.moving < 0.5 then
		-- 撃つ瞬間に敵の方を向く（サーバーの向きが届くまで固定）。歩いているときは進む向きのまま
		setFlip(ma, tx < ma.x)
		ma.faceHold = os.clock() + 0.6
	end
	kick(ma, "lunge", tx - x, ty - y)
	-- 撃った瞬間の光（敵の方へ少し出したところ）
	local ang = math.deg(math.atan2(ty - y, tx - x))
	Fx.muzzle(x + math.cos(math.rad(ang)) * 8, y + math.sin(math.rad(ang)) * 8, e, ang, isBig)
	table.insert(projectiles, { p = holder, step = step, sx = x, sy = y, tx = tx, ty = ty, eid = eid, t = 0, T = T, el = el, big = isBig, sec = sec })
end

-- その位置にいる敵（数字を頭の上に出すため）
local function enemyAt(x: number, y: number)
	local best, bd = nil, 40
	for k, a in actors do
		if a.kind == "enemy" then
			local d = math.abs(a.x - x) + math.abs(a.y - y)
			if d < bd then
				best, bd = a, d
			end
		end
	end
	return best
end

local function ownerOf(c): (number?, string?, boolean)
	-- 奥義の c は「userId|モンスター|色違い」
	if type(c) == "string" then
		local u, k, sh = string.match(c, "^(%d+)|([^|]*)|?(%d?)$")
		return tonumber(u), k, sh == "1"
	end
	return tonumber(c), nil, false
end

local function applyFx(list)
	for _, e in list do
		local kind, x, y, a, b, c = e[1], e[2], e[3], e[4], e[5], e[6]
		if kind == "dmg" then
			local big = b == 2
			local crit = b == 1
			local ea = enemyAt(x, y)
			local h = if ea then ea.dh else 40
			-- 連打（同じ敵に短い間に続けて当たる）は、数字を上へ積んで重ならないように
			local up = 0
			if ea then
				local now = os.clock()
				if ea.dmgT and now - ea.dmgT < 0.45 then
					ea.dmgN = math.min((ea.dmgN or 0) + 1, 4)
				else
					ea.dmgN = 0
				end
				ea.dmgT = now
				up = ea.dmgN * 18
			end
			Fx.dmg(x + math.random(-5, 5), y - h * 0.75 - up, a, if big then "big" elseif crit then "crit" else "n", c ~= nil and c ~= false)
			Fx.parts(x, y - h * 0.35, c or nil, if big or crit then 8 else 3, if big or crit then 60 else 30)
			if crit and not big then
				shake(2, 0.12)
			end
			Audio.sfx(if big then "boom" elseif crit then "crit" else "hit", if big or crit then 0.08 else 0.07)
		elseif kind == "hurt" then
			Fx.dmg(x + math.random(-4, 4), y - 70, a, "hurt")
			Audio.sfx("hurt", 0.15)
		elseif kind == "heal" then
			floatText(x, y - 64, "+" .. tostring(a) .. "%", Color3.fromRGB(140, 255, 130), 14)
		elseif kind == "loot" then
			-- c がマイナスなら本人だけに見せる（宝箱は人ごと）
			if type(c) == "number" and (c >= 0 or c == -myId) then
				lootFly(x, y, a, b, c == myId or c == -myId)
			end
		elseif kind == "txt" then
			if not b or b == myId then
				floatText(x, y, tostring(a), UI.C.gold, 13, 20)
				Audio.sfx("coin", 0.1)
			end
		elseif kind == "kill" then
			burst(x, y - 14, if a == 1 then UI.C.gold else (ELC[b or ""] or Color3.new(1, 1, 1)), if a == 1 then 140 else 34)
			sparks(x, y - 14, ELC[b or ""] or Color3.new(1, 1, 1), if a == 1 then 24 else 8, if a == 1 then 140 else 50)
			Audio.sfx(if a == 1 then "boom" else "kill", 0.08)
		elseif kind == "aoe" then
			Fx.blast(x, y - 10, b or nil, a or 60)
			Audio.sfx("boom", 0.1)
		elseif kind == "field" then
			-- 範囲技（スノウリリスのダイヤモンドダスト）：大きな吹雪→範囲の敵ごとに氷の柱が立って砕ける
			local r = (type(b) == "number" and b) or 160
			Fx.field(a, x, y, r, c)
			shake(3, 0.3)
			task.delay(0.45, function()
				local n = 0
				for _, ac in actors do
					if ac.kind == "enemy" and n < 14 and math.abs(ac.x - x) < r and math.abs(ac.y - y) < r then
						n += 1
						local ex, ey = ac.x, ac.y
						task.delay(n * 0.035, function()
							Fx.secWaza(a, ex, ey)
						end)
					end
				end
			end)
		elseif kind == "claws" then
			-- 全体技（はなちんのピンクのひっかき）：画面中の敵ごとに、ピンクのツメあとが順番に走る
			local r = (type(b) == "number" and b) or 360
			shake(3, 0.25)
			task.delay(0.25, function()
				local n = 0
				for _, ac in actors do
					if ac.kind == "enemy" and n < 18 and math.abs(ac.x - x) < r and math.abs(ac.y - y) < 230 then
						n += 1
						local ex, ey = ac.x, ac.y
						task.delay(n * 0.04, function()
							Fx.secWaza(a, ex, ey)
						end)
					end
				end
			end)
		elseif kind == "beam" then
			local len = math.sqrt(a * a + b * b)
			if len > 0 then
				Fx.beam(x, y, a / len, b / len, len, c or nil)
			end
		elseif kind == "waza" then
			local ma, md = nil, 40
			for _, ac in actors do
				local d = math.abs(ac.x - x) + math.abs(ac.y - y)
				if ac.kind == "mon" and d < md then
					ma, md = ac, d
				end
			end
			Fx.skillName(x, y - (if ma then ma.dh * 0.9 else 40) - 10, tostring(a), b or nil)
			Fx.charge(x, y, b or nil, if ma then ma.img else nil)
			Audio.sfx("skill", 0.1)
		elseif kind == "ougi" then
			local uid, mk, shiny = ownerOf(c)
			Audio.sfx("ougi", 0.2)
			local el = b or nil
			local col = ELC[el or ""] or UI.C.gold
			local pre = false
			local function go()
				if not pre then
					flashScreen(col, 0.45, 0.5)
					shake(8, 0.6)
				end
				-- 描きおこしの奥義：画面に見えている敵それぞれに属性の大技
				local list = {}
				for _, ac in actors do
					if ac.kind == "enemy" and math.abs(ac.x - cam.X) < 520 and math.abs(ac.y - cam.Y) < 320 then
						table.insert(list, { x = ac.x, y = ac.y, dh = ac.dh })
					end
				end
				if #list == 0 then
					table.insert(list, { x = x, y = y, dh = 40 })
				end
				local sec = mk and Skills[mk] and Skills[mk].sec
				if sec then
					-- シークレットの専用奥義
					local al = {}
					for _, ac in actors do
						if ac.kind == "player" or ac.kind == "mon" then
							table.insert(al, { x = ac.x, y = ac.y })
						end
					end
					if string.sub(sec, 1, 3) == "rd_" then
						-- レイド限定キャラ：もとになったレイドボスが上半身だけ現れて大技
						Fx.raidUlt(string.sub(sec, 4), list, cam.X, cam.Y, function()
							shake(4, 0.12)
						end, view)
						return
					end
					if mk and Fx.PRE[mk] and not pre then
						-- ガチャ限定キャラ：本人が光の中に大きく現れてから大技
						pre = true
						task.delay(Fx.monUlt(mk, el or "Light", Monsters[mk] and Monsters[mk].n or ""), go)
						return
					end
					if sec == "hana" then
						flashScreen(Color3.fromRGB(255, 170, 215), 0.7, 3.4)
					elseif sec == "lilith" then
						flashScreen(Color3.fromRGB(220, 244, 255), 0.75, 2.2)
					elseif sec == "nocturne" then
						flashScreen(Color3.fromRGB(42, 10, 58), 0.6, 1.4)
					elseif sec == "volk" then
						flashScreen(Color3.fromRGB(120, 20, 0), 0.55, 3.0)
					elseif sec == "alicia" then
						flashScreen(Color3.fromRGB(255, 246, 200), 0.75, 2.6)
					elseif sec == "hades" or sec == "cerb" then
						flashScreen(Color3.fromRGB(40, 10, 70), 0.6, 2.0)
					elseif sec == "alice" or sec == "cind" then
						flashScreen(Color3.fromRGB(255, 220, 240), 0.7, 2.2)
					elseif sec == "ruria" then
						flashScreen(Color3.fromRGB(190, 240, 255), 0.7, 2.4)
						Fx.flood(0.85, view, shake)
					else
						flashScreen(Color3.fromRGB(255, 240, 192), 0.6, 1.2)
					end
					Fx.secUlt(sec, list, cam.X, cam.Y, x, y, al, function()
						shake(4, 0.12)
					end)
				else
					Fx.storm(el, list, cam.X, cam.Y, function()
						shake(3, 0.1)
					end)
				end
			end
			if uid == myId and mk and Monsters[mk] then
				local d = Fx.cutIn({ rar = Monsters[mk].r, el = el, tag = "奥義", sub = Monsters[mk].n, name = tostring(a), mon = mk, shiny = shiny })
				task.delay(d, go)
			else
				Fx.skillName(x, y - 70, tostring(a), el, "奥義")
				local sk = mk and Skills[mk] and Skills[mk].sec
				if sk and (string.sub(sk, 1, 3) == "rd_" or Fx.PRE[mk]) then
					-- レイド限定キャラ：ほかの人もカットインと同じ長さだけ待つ（ダメージの数字が大技のあとに出るように）
					task.delay(2.4, go)
				else
					go()
				end
			end
		elseif kind == "spell" then
			if c == myId then
				-- 何が起きたかわかるように、秘術の効果（説明文）を出し、ボタンに残り時間を出す
				local sp
				for _, v in G.SPELL do
					if v.n == tostring(a) then
						sp = v
					end
				end
				showBanner("魔導書の秘術：" .. tostring(a), if sp then sp.d else nil, hex(b))
				spellUntil, spellDesc = os.clock() + ((sp and sp.t) or 10), if sp then "攻撃×" .. sp.m else ""
				for _, ac in actors do
					if ac.kind == "mon" and ac.opts and math.abs(ac.x - x) < 600 then
						floatText(ac.x, ac.y - 70, "攻撃UP！", hex(b), 14, 16)
					end
				end
			else
				floatText(x, y - 84, "魔導書：" .. tostring(a), hex(b), 14, 18)
			end
			flashScreen(hex(b), if c == myId then 0.4 else 0.15, 0.4)
			Audio.sfx("ougi", 0.2)
			burst(x, y - 30, hex(b), if c == myId then 180 else 110, 5)
			-- 強化のオーラ（描きおこし）：使った人と、味方のモンスター
			Fx.sheet("buff", x, y + 6, if c == myId then 110 else 80, 0.76, { g = true })
			for _, ac in actors do
				if ac.kind == "mon" and math.abs(ac.x - x) < 600 then
					Fx.sheet("buff", ac.x, ac.y + 6, math.max(70, ac.dh * 1.7), 0.72, { g = true })
				end
			end
		elseif kind == "stage" then
			Audio.sfx("wave")
			showBanner(tostring(a), tostring(b))
		elseif kind == "scr" then
			Audio.sfx("wave")
			showBanner(tostring(a) .. "-" .. tostring(b), "敵をすべて倒して進もう")
		elseif kind == "warn" then
			-- ストーリーの中ボス（a＝1）・ラスボス（a＝2）の前の警告アニメ
			Fx.warn(a)
			Audio.sfx(if a >= 2 then "w_alarm_big" else "w_alarm") -- 警告音「ビーン、ビーン」（tools/make_sfx.py）
			if a >= 2 then
				shake(6, 0.5)
				Audio.sfx("boom", 0.6)
				task.delay(0.9, function()
					shake(12, 0.6)
					Audio.sfx("boom")
				end)
			end
		elseif kind == "pguide" then
			Tutorial.proGuide(tostring(a))
		elseif kind == "sgo" then
			Audio.sfx("pon")
			showBanner("CLEAR!", nil, UI.C.green)
		elseif kind == "fever" then
			showBanner("UNISON FEVER!!", "20秒間 攻撃力×3", UI.C.gold)
			Audio.sfx("fanfare")
			flashScreen(UI.C.gold, 0.35, 0.4)
		elseif kind == "wave" then
			Audio.sfx("wave")
			if c then
				Audio.bgm(if xmasBgm then "xmasBoss" else "boss")
				showBanner(if lastState and lastState.sg then "BOSS" else "WAVE " .. tostring(a) .. "  BOSS", b or nil, UI.C.red)
			else
				if a % 10 == 1 and a > 1 then
					Audio.bgm(if xmasBgm then "xmas" else "battle")
				end
				local wt, ws = "WAVE " .. tostring(a), b or (lastState and lastState.dn) or ""
				task.delay(math.max(0, (Fx.cutInUntil or 0) - os.clock()), function()
					showBanner(wt, ws)
				end)
			end
		elseif kind == "egg" then
			if b == myId then
				local Eggs = require(Shared.Config.Eggs)
				showBanner((Eggs.def[a] and Eggs.def[a].n or "たまご") .. " ドロップ！", "ボス撃破", UI.C.gold)
				Audio.sfx("fanfare")
			end
			burst(x, y - 30, UI.C.gold, 160, 5)
		elseif kind == "rstart" then
			-- 登場：画面が暗くなって奈落からせり上がる（actor の born を見て下から出る）
			Audio.sfx("wave")
			Audio.bgm(if xmasBgm then "xmasBoss" else "boss")
			local col = RV.col()
			flashScreen(Color3.fromRGB(20, 0, 40), 0.7, 1.2)
			shake(8, 1.4)
			for _, ac in actors do
				if ac.raid then
					ac.born = os.clock()
				end
			end
			task.delay(0.9, function()
				flashScreen(col, 0.55, 0.5)
				Fx.sheet("secret_burst", x, y - 180, 520, 0.9)
				Fx.ring(x, y - 120, 260, col, 4)
				sparks(x, y - 200, col, 40, 260)
				showBanner("レイドボス出現！", tostring(a), UI.C.red)
				Audio.sfx("boom")
			end)
		elseif kind == "rcast" then
			-- 攻撃の構え：ボスのまわりに属性の光が集まって、うなる
			local col = RV.col()
			local el = RV.el()
			shake(if a == 1 then 6 else 4, 0.5)
			flashScreen(col, if a == 1 then 0.3 else 0.18, 0.35)
			Fx.sheet("charge", x, y - 200, if a == 1 then 420 else 340, 0.7)
			Fx.parts(x, y - 220, el, 24, 160, 1)
			sparks(x, y - 210, col, 18, 200)
			for _, ac in actors do
				if ac.raid then
					kick(ac, "lunge", 0, 1)
				end
			end
			Audio.sfx("ougi", 0.12)
		elseif kind == "zhit" then
			-- 予兆の範囲に攻撃が落ちる：形ごとにド派手な演出（属性の色）
			local col = RV.col()
			local el = RV.el()
			local low = string.lower(el)
			local f = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 245, 230), BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = if a == "c" then UDim2.fromOffset(b * 2, b * 2) else UDim2.fromOffset(b, c), ZIndex = 1, Parent = RV.zoneLayer })
			if a == "c" then
				UI.corner(f, 1000)
			end
			UI.tween(f, 0.45, { BackgroundTransparency = 1 })
			task.delay(0.5, function()
				f:Destroy()
			end)
			if a == "c" then
				-- 隕石：空から光の柱が落ちて大爆発
				local beam = UI.frame({ BackgroundColor3 = col, BackgroundTransparency = 0.2, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, y - 420), Size = UDim2.fromOffset(b * 0.5, 120), ZIndex = 2, Parent = fxLayer })
				UI.corner(beam, 1000)
				UI.tween(beam, 0.12, { Position = UDim2.fromOffset(x, y) })
				task.delay(0.12, function()
					beam:Destroy()
					Fx.sheet("hit_" .. low, x, y - b * 0.4, b * 3, 0.5)
					Fx.blast(x, y, el, b * 1.2)
					Fx.ringC(x, y, col, b * 1.6, 0.5)
					burst(x, y - 10, col, b * 1.8, 5)
					sparks(x, y - 10, col, 14, b * 2)
				end)
				shake(5, 0.25)
			elseif c > b then
				-- 叩きつけ：縦の帯に、上から順に属性の大爆発が連なる
				local n = math.max(3, math.floor(c / 70))
				for i = 0, n - 1 do
					local yy = y - c / 2 + (i + 0.5) * c / n
					task.delay(i * 0.035, function()
						Fx.sig(x + math.random(-20, 20), yy, el, 1.3)
						burst(x, yy, col, b * 0.9, 4)
					end)
				end
				Fx.sheet("ult_" .. low, x, y, math.max(b * 2.4, 320), 0.6)
				shake(9, 0.35)
				flashScreen(col, 0.3, 0.3)
			else
				-- なぎはらい：横の帯を左から右へ、属性の波が走る
				local n = math.max(6, math.floor(b / 110))
				for i = 0, n - 1 do
					local xx = x - b / 2 + (i + 0.5) * b / n
					task.delay(i * 0.04, function()
						Fx.sig(xx, y + math.random(-15, 15), el, 1.1)
						sparks(xx, y, col, 6, 90)
					end)
				end
				shake(7, 0.5)
				flashScreen(col, 0.25, 0.4)
			end
			Audio.sfx("boom", 0.06)
		elseif kind == "charge" then
			showBanner("大技チャージ！", "5秒以内に " .. Panels.fmt(a) .. " ダメージでブレイク", UI.C.red)
		elseif kind == "break" then
			if RV.on then
				shake(8, 0.6)
				Fx.sheet("secret_burst", x, y - 180, 460, 0.8)
				Fx.ring(x, y - 160, 240, Color3.fromRGB(106, 208, 255), 4)
				sparks(x, y - 180, Color3.fromRGB(106, 208, 255), 40, 280)
			end
			showBanner("BREAK!!", "8秒間 被ダメージ×2", Color3.fromRGB(106, 208, 255))
			Audio.sfx("crit")
			flashScreen(Color3.fromRGB(106, 208, 255), 0.35, 0.3)
		elseif kind == "bigatk" then
			showBanner("大技！", nil, UI.C.red)
			Audio.sfx("boom")
			flashScreen(UI.C.red, 0.45, 0.5)
			burst(x, y, UI.C.red, 260, 6)
			if RV.on then
				-- レイドの全体攻撃：画面じゅうに属性の究極の爆発
				local el = RV.el()
				local col = RV.col()
				shake(14, 1.2)
				flashScreen(col, 0.7, 0.9)
				for i = 1, 9 do
					task.delay(i * 0.07, function()
						local px, py = math.random(-560, 560), math.random(60, 260)
						Fx.sheet("ult_" .. string.lower(el), px, py - 40, 300, 0.7)
						burst(px, py, col, 120, 5)
					end)
				end
			end
		elseif kind == "revive" then
			floatText(x, y - 60, "復活！", Color3.fromRGB(140, 255, 130), 15)
			burst(x, y - 20, UI.C.green, 40)
		elseif kind == "down" then
			floatText(x, y - 70, "ダウン…", UI.C.sub, 14)
		elseif kind == "spawn" then
			burst(x, y - 10, Color3.fromRGB(180, 120, 255), if a == 1 then 90 else 22)
		elseif kind == "shot" then
			shot(x, y, a, b, c)
		elseif kind == "frz" then
			-- こおった敵：水色にして、こおりが解けたら戻す
			local ea = actors["e" .. tostring(a)]
			if ea and ea.img then
				ea.img.ImageColor3 = Color3.fromRGB(150, 220, 255)
				floatText(x, y - 50, "こおった！", Color3.fromRGB(190, 240, 255), 13, 18)
				task.delay(tonumber(b) or 4, function()
					if ea.img and ea.img.Parent then
						ea.img.ImageColor3 = Color3.new(1, 1, 1)
					end
				end)
			end
		elseif kind == "eatk" then
			local ea = actors["e" .. tostring(a)]
			if ea then
				if math.abs(x - ea.x) > 2 then
					setFlip(ea, x < ea.x) -- 攻撃する相手の方を向く（flip＝左向き）
					ea.faceHold = os.clock() + 0.5
				end
				kick(ea, "lunge", x - ea.x, y - ea.y)
			end
			-- クリスマスの敵：ボスは吹雪の大技、ザコは雪玉
			if b == "krampus" then
				Fx.sheet("xm_krampus", x, y + 30, 240, 1.1, { g = true })
				shake(4, 0.25)
			elseif type(b) == "string" and b:sub(1, 3) == "xe_" then
				Fx.sheet("xm_hit", x, y + 8, 64, 0.6, { g = true })
			end
		end
	end
end

-- 訓練場：先頭（リーダー）のモンスターのスキル・技・奥義を、ダミーに試せる。
-- 見せるだけ（演出だけサーバー経由で街のほかの人にも見せる）なので、報酬・ゲージ・デイリーは変わらない。弾・奥義の演出はバトルと同じ applyFx を使う
do
	local TRAIN_X = -20 -- これより左にいると訓練のボタンが出る
	local nextT = 0
	-- 演出は自分の画面に出して、サーバー経由で街のほかの人にも見せる
	local showFx = applyFx
	local function applyFx(list)
		showFx(list)
		-- 途中の nil は送るとそこで切れるので false にして送り、受けた側で nil にもどす
		local out = {}
		for i, e in list do
			local r = {}
			for j = 1, 6 do
				r[j] = if e[j] == nil then false else e[j]
			end
			out[i] = r
		end
		R.TryFx:FireServer(out)
	end
	R.TryFx.OnClientEvent:Connect(function(list)
		if scene ~= "town" or type(list) ~= "table" then
			return
		end
		-- 自分が訓練場にいないときは見せない
		local me = actors["p" .. myId]
		if not me or me.x > 40 or me.y > 690 then
			return
		end
		for _, e in list do
			for j = 1, 6 do
				if e[j] == false then
					e[j] = nil
				end
			end
		end
		showFx(list)
	end)
	local function lead()
		if not profile then
			return nil, 0
		end
		local party = {}
		for _, uid in profile.party or {} do
			for _, m in profile.mons or {} do
				if m.uid == uid then
					table.insert(party, m)
					break
				end
			end
		end
		if not party[1] then
			return nil, 0
		end
		return party[1], F.leadAtk(party, 1, profile.cls, profile.weapon, profile.up and profile.up.atk)
	end
	local function dummies(m)
		local l = {}
		for i = 1, #TRAIN_DUMMY do
			local a = actors["etd" .. i]
			if a then
				table.insert(l, a)
			end
		end
		table.sort(l, function(a, b)
			return (a.x - m.x) ^ 2 + (a.y - m.y) ^ 2 < (b.x - m.x) ^ 2 + (b.y - m.y) ^ 2
		end)
		return l
	end
	local function dmgAt(a, v, delay, el, big)
		task.delay(delay, function()
			if a.root.Parent then
				-- ダミーは属性なし（「効果ばつぐん」は出さない）。奥義だけ大きい数字
				applyFx({ { "dmg", a.x, a.y, math.max(1, math.floor(v * (0.9 + math.random() * 0.2) + 0.5)), if big then 2 else 0, nil } })
			end
		end)
	end
	-- 弾を1発（バトルと同じ速さ 460px/秒。当たったときにダメージの数字）
	local function fire(m, t, v, el, sec, delay)
		task.delay(delay or 0, function()
			if not (t.root.Parent and m.root.Parent) then
				return
			end
			applyFx({ { "shot", m.x, m.y - 26, string.sub(t.key, 2), el, sec or 1 } })
			local T = math.max(0.12, math.sqrt((t.x - m.x) ^ 2 + (t.y - t.dh * 0.45 - (m.y - 26)) ^ 2) / 460)
			dmgAt(t, v, T, el)
		end)
		return (delay or 0) + 0.3
	end
	local function use(kind: string)
		if os.clock() < nextT then
			return
		end
		local L, atk = lead()
		local m = actors["pet" .. myId]
		local me = actors["p" .. myId]
		if not (L and m and me) then
			toast("先頭のモンスターがいません（編成で先頭にセットしてね）")
			return
		end
		local SK = Skills[L.id]
		local el = Monsters[L.id] and Monsters[L.id].el or nil
		local ds = dummies(m)
		if not SK or #ds == 0 then
			return
		end
		local e = ds[1]
		if kind == "sk" then
			-- スキル（いつも効いている力）：説明を出して、ふつうの攻撃を3発
			nextT = os.clock() + (if SK.na then 1.8 else 1.2)
			showBanner("スキル：" .. tostring(SK.sk and SK.sk[1] or ""), SK.sk and SK.sk[2] or nil, ELC[el or ""])
			local NA = SK.na
			for i = 1, 3 do
				local t = ds[(i - 1) % #ds + 1]
				local dl = (i - 1) * 0.5
				if NA and NA.combo then
					-- ハデス：同じ相手に連打
					for j = 1, NA.combo do
						fire(m, t, atk * NA.m, el, 0, dl + (j - 1) * 0.16)
					end
				elseif NA and NA.multi then
					-- アリス：当たった所ではじけて、まわりの multi 体まで
					fire(m, t, atk * NA.m, el, 1, dl)
					local r = NA.r or 170
					local T = dl + math.max(0.12, math.sqrt((t.x - m.x) ^ 2 + (t.y - t.dh * 0.45 - (m.y - 26)) ^ 2) / 460)
					task.delay(T, function()
						applyFx({ { "aoe", t.x, t.y, r, el } })
					end)
					local n = 1
					for _, o in ds do
						if o ~= t and n < NA.multi and math.sqrt((o.x - t.x) ^ 2 + (o.y - t.y) ^ 2) < r then
							n += 1
							dmgAt(o, atk * NA.m, T + 0.03, el)
						end
					end
				else
					fire(m, t, atk, el, 0, (i - 1) * 0.3)
				end
			end
		elseif kind == "wz" then
			local W = SK.wz
			if not W then
				return
			end
			nextT = os.clock() + 1.4
			applyFx({ { "waza", m.x, m.y, W.n, el } })
			local v = atk * (W.m or 2)
			local sec = SK.sec
			if W.t == "multi" then
				for i = 1, math.min(W.k, #ds) do
					fire(m, ds[i], v, el, sec, 0.22)
				end
			elseif W.t == "volley" then
				for i = 1, W.k do
					fire(m, e, v, el, sec, 0.22 + (i - 1) * 0.14)
				end
			elseif W.t == "aoe" then
				local r = if W.r > 0 then W.r else W.k
				fire(m, e, v, el, sec, 0.22)
				local T = 0.22 + math.sqrt((e.x - m.x) ^ 2 + (e.y - m.y) ^ 2) / 460
				task.delay(T, function()
					applyFx({ { "aoe", e.x, e.y, r, el } })
				end)
				for i = 2, #ds do
					if math.sqrt((ds[i].x - e.x) ^ 2 + (ds[i].y - e.y) ^ 2) < r + 40 then
						dmgAt(ds[i], v * 0.7, T + 0.05, el)
					end
				end
			elseif W.t == "field" then
				applyFx({ { "field", e.x, e.y, sec or "", W.r, el } })
				for i, t in ds do
					dmgAt(t, v, 0.45 + i * 0.035, el)
				end
			elseif W.t == "all" then
				applyFx({ { "claws", me.x, me.y, sec or "", 360, el } })
				for i, t in ds do
					dmgAt(t, v, 0.3 + i * 0.04, el)
				end
			elseif W.t == "line" then
				local dx, dy = e.x - m.x, e.y - m.y
				local l = math.max(1, math.sqrt(dx * dx + dy * dy))
				applyFx({ { "beam", m.x, m.y - 24, math.floor(dx / l * 320), math.floor(dy / l * 320), el } })
				dmgAt(e, v, 0.22, el)
			else
				fire(m, e, v, el, sec, 0.22)
			end
		elseif kind == "ou" then
			local O = SK.ou
			if not O then
				return
			end
			applyFx({ { "ougi", m.x, m.y, O.n, el, myId .. "|" .. L.id .. "|" .. (if L.shiny then "1" else "0") } })
			local d0 = math.max(0, (Fx.cutInUntil or 0) - os.clock())
			-- レイドキャラの奥義は「ボス召喚→消える→大技」のあとに数字を出す
			if SK.sec and string.sub(SK.sec, 1, 3) == "rd_" then
				d0 += 3.3
			elseif Fx.PRE[L.id] then
				-- ガチャ限定キャラ：本人が現れる演出（2.3秒）＋大技が当たるまで
				d0 += if L.id == "sr_volkaiser" then 2.3 else 2.55
			end
			nextT = os.clock() + d0 + 2.5
			for i, t in ds do
				dmgAt(t, atk * (O.m or 5), d0 + 0.5 + i * 0.12, el, true)
			end
			task.delay(d0 + 0.6, function()
				if O.heal then
					applyFx({ { "heal", me.x, me.y, math.floor(O.heal * 100) } })
				end
				if O.coin then
					floatText(me.x, me.y - 90, (O.coinTx or "真夜中ボーナス！") .. "コイン×" .. O.coin .. "（バトルで）", UI.C.gold, 13, 20)
				end
			end)
		end
	end
	-- ボタン：「話す」ボタンと同じ所（ダッシュの左・下のボタンの上）。訓練場にいるときだけ
	local box = UI.frame({ Name = "Train", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(372, 96), Position = UDim2.new(1, -92, 1, -96), BackgroundTransparency = 0.15, Visible = false, Parent = root })
	UI.corner(box, 12)
	UI.stroke(box, UI.C.gold, 2, 0.3)
	local title = UI.text({ Text = "訓練場", TextSize = 13, TextColor3 = UI.C.gold, Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 5), Parent = box })
	local bs = {}
	for i, k in { { "sk", "スキル", "sub" }, { "wz", "技", "green" }, { "ou", "奥義", "gold" } } do
		bs[k[1]] = UI.btn(box, { text = k[2], kind = k[3], ts = 12, size = UDim2.fromOffset(112, 60), pos = UDim2.fromOffset(8 + (i - 1) * 120, 28) }, function()
			use(k[1])
		end)
	end
	local lastK = nil
	RunService.Heartbeat:Connect(function()
		local me = actors["p" .. myId]
		local on = scene == "town" and townHud.Visible and me ~= nil and me.x < TRAIN_X and me.y < 690 and #modalLayer:GetChildren() == 0 -- 下（y≧690）は雪合戦の広場
		if on ~= box.Visible then
			box.Visible = on
			if on then
				UI.pop(box)
			end
		end
		if on then
			local L = lead()
			local k = L and L.id
			if k ~= lastK then
				lastK = k
				local SK = k and Skills[k]
				local mn = k and Monsters[k]
				title.Text = if mn then "訓練場　リーダー：" .. mn.n else "訓練場　（編成の先頭のモンスターで試せます）"
				-- ボタンの文字（2行目に名前。長い名前は折り返す）
				local function setTxt(b, t)
					local l = b:FindFirstChild("Ct") and b.Ct:FindFirstChildOfClass("TextLabel")
					if l then
						l.AutomaticSize = Enum.AutomaticSize.None
						l.Size = UDim2.new(0, 104, 1, 0)
						l.TextWrapped = true
						l.TextSize = 11
						l.Text = t
					end
				end
				setTxt(bs.sk, "スキル\n" .. (if SK and SK.sk then SK.sk[1] else "－"))
				setTxt(bs.wz, "技\n" .. (if SK and SK.wz then SK.wz.n else "－"))
				setTxt(bs.ou, "奥義\n" .. (if SK and SK.ou then SK.ou.n else "－"))
			end
		end
	end)
end

-- 街のスティック移動は手元で先に動かす（サーバーの返事を待つと通信が遅いとき反応が悪い）
-- on：先読み中、x,y：手元の場所、sx,sy：サーバーの最新の場所、rel：指を離した時刻（サーバーが追いつくまで待つ）
local pred = { on = false, x = 0, y = 0, sx = 0, sy = 0, rel = 0 }

local function syncActor(key: string, kind: string, x: number, y: number, opts)
	local a = actors[key]
	if a and kind == "player" and (a.opts.c ~= opts.c or a.opts.bw ~= opts.bw or a.opts.name ~= opts.name or a.opts.ti ~= opts.ti or a.opts.au ~= opts.au or a.opts.vip ~= opts.vip or a.opts.adm ~= opts.adm) then
		a.opts.c, a.opts.bw, a.opts.name, a.opts.ti, a.opts.au, a.opts.vip, a.opts.adm = opts.c, opts.bw, opts.name, opts.ti, opts.au, opts.vip, opts.adm
		setTag(a)
	end
	if a and kind == "player" and a.opts.av ~= opts.av then
		a.root:Destroy()
		actors[key] = nil
		a = nil
	end
	if a and not a.root.Parent then
		actors[key] = nil -- 作っている途中で消された（下の掃除）：作りなおす
		a = nil
	end
	if not a then
		opts.x, opts.y = x, y
		local ok, r = pcall(newActor, key, kind, opts)
		if not ok then
			local D = _G.MTRdbg
			if D then
				D.last = "newActor " .. key .. ": " .. tostring(r)
			end
			error(r)
		end
		a = r
	end
	if key == "p" .. myId and pred.on then
		-- 自分の場所は手元で先に動かしている（スティック）：サーバーの場所は覚えておくだけ
		pred.sx, pred.sy = x, y
	else
		a.tx, a.ty = x, y
	end
	a.seen = true
	if opts.hp and a.fill then
		local r = math.clamp(opts.hp / math.max(1, opts.mh), 0, 1)
		a.fill.Size = UDim2.fromScale(r, 1)
		-- 満タンの敵のバーは隠す（画面をすっきりさせる）
		a.bar.Visible = not (kind == "enemy" and r >= 1)
	end
	if opts.f and not (a.faceHold and os.clock() < a.faceHold and a.moving < 0.5) then -- 歩いているときは攻撃の向きを保たない（後ろ向きに歩かない）
		setFlip(a, opts.f < 0)
	end
	a.img.Rotation = if opts.down then -90 else 0
	if a.kick then
		-- 当たった赤い光はアニメ側にまかせる
	elseif kind == "enemy" then
		a.img.ImageColor3 = if opts.br then Color3.fromRGB(150, 200, 255) elseif opts.ch then Color3.fromRGB(255, 150, 150) else Color3.new(1, 1, 1)
	elseif kind == "mon" then
		a.img.ImageColor3 = if opts.bf then Color3.fromRGB(255, 240, 170) else Color3.new(1, 1, 1)
	end
	return a
end

-- 街の人とモンスター（このクライアントだけで出す。サーバーには関係ない）
local function ensureTown()
	local function put(key, kind, x, y, o)
		local a = actors[key]
		if not a then
			o.x, o.y = x, y
			a = newActor(key, kind, o)
			a.npc = true
		end
		a.seen = true
		return a
	end
	for _, f in G.FAC do
		put("npc_" .. f.id, "player", f.r[1] + 112, f.r[2] + 170, { av = NPCAV[f.id] })
	end
	do
		-- レイドのメダル交換所の店員（門のほうを向く）
		local a = put("npc_raidshop", "player", RV.npc.x, RV.npc.y, { av = RV.npc.av })
		if a.flip ~= true then
			setFlip(a, true)
		end
	end
	-- 館のラウンジの受付の人（机のうしろ。机の絵が手前にかさなる）
	if RV.Lounge then
		put("npc_recep", "player", RV.Lounge.RECEP[1], RV.Lounge.RECEP[2], { av = "1,h9,4,f6,4,maid,0,beret,none,novice" })
		put("npc_barista", "player", RV.Lounge.BARISTA[1], RV.Lounge.BARISTA[2], { av = "1,h10,1,f10,0,suit,0,none,none,novice" })
	end
	for i, n in FOLK do
		local a = put("folk" .. i, "player", n.x, n.y, { av = n.av })
		if a.flip ~= (n.x > 640) then
			setFlip(a, n.x > 640)
		end
	end
	for i, w in WILD do
		if Monsters[w[3]] then
			put("wild" .. i, "mon", w[1], w[2], { k = w[3] })
		end
	end
	-- 訓練場のダミー（敵として置くので、技の弾・奥義・ダメージの数字がバトルと同じように当たる）
	for i, d in TRAIN_DUMMY do
		local a = put("etd" .. i, "enemy", d[1], d[2], { k = "slime_Fire" })
		if not a.dummy then
			a.dummy = true
			a.still = true
			local _, w, h = Sprite.content("Misc/dummy_" .. d[3])
			Sprite.apply(a.img, "Misc/dummy_" .. d[3])
			a.img.Size = UDim2.fromOffset(w, h)
			a.img.AnchorPoint = Vector2.new(0.5, 1)
			a.dh = h
		end
	end
end

R.State.OnClientEvent:Connect(function(st)
	if switching then
		return
	end
	setScene(st.scene, st.did)
	lastState = st
	for _, a in actors do
		a.seen = false
	end
	if st.scene == "town" then
		ensureTown()
		for _, p in st.pl do
			syncActor("p" .. p.u, "player", p.x, p.y, { name = p.n, av = p.av, c = p.c, bw = p.bw, ti = p.ti, vip = p.vip, adm = p.adm })
			local pa0 = actors["p" .. p.u]
			if pa0 then
				pa0.sit = p.st -- ラウンジで座っている（体を上げる高さ）
			end
			if p.pet then
				local key = "pet" .. p.u
				local pa = actors[key]
				if pa and pa.opts.k ~= p.pet then
					pa.root:Destroy()
					actors[key] = nil
					pa = nil
				end
				if not pa then
					pa = newActor(key, "mon", { k = p.pet, shiny = p.ps, x = p.x - 58, y = p.y + 4 })
				end
				pa.seen = true
				pa.owner = "p" .. p.u
				-- 顔ハメパネルの穴に入っているあいだは、モンスターをかくす（パネルの前に出て写真のじゃまになるので）
				local inPanel = false
				for _, sl in RV.PHOTO_SLOTS do
					if math.abs(p.x - sl[1]) < 8 and math.abs(p.y - sl[2]) < 8 then
						inPanel = true
						break
					end
				end
				pa.root.Visible = not inPanel
			end
		end
	else
		if st.baits and profile then
			profile.baits = st.baits
		end
		battleN = #st.pl
		for _, p in st.pl do
			syncActor("p" .. p.u, "player", p.x, p.y, { name = p.n, av = p.av, hp = p.hp, mh = p.mh, barCol = UI.C.green, down = p.dn, c = p.c, bw = p.bw, ti = p.ti, au = p.au })
			if p.u == myId then
				hpLabel.Text = (if profile then "Lv " .. profile.lv .. "   " else "") .. "HP " .. Panels.fmt(math.max(0, p.hp)) .. " / " .. Panels.fmt(p.mh)
				RV.ecoHp = { p.hp, p.mh } -- 省エネ画面に出す
				hpFill.Size = UDim2.fromScale(math.clamp(p.hp / math.max(1, p.mh), 0, 1), 1)
			end
		end
		for _, m in st.mo do
			syncActor("m" .. m.id, "mon", m.x, m.y, { k = m.k, f = m.f, shiny = m.s, bf = m.bf })
		end
		local rboss = nil
		for _, e in st.en do
			if RV.R.B[e.k] then
				-- レイドのボス：HPは上の大きなバーで出す
				rboss = e
				syncActor("e" .. e.id, "enemy", e.x, e.y, { k = e.k, hp = e.hp, mh = e.mh, f = e.f, ch = e.ch, br = e.br, boss = true })
				continue
			end
			-- el：ストーリーの中ボス（ボスと同じく1.5倍・名前つき）
			local nm = if e.boss or e.el then (Monsters[e.k] and Monsters[e.k].n) else nil
			syncActor("e" .. e.id, "enemy", e.x, e.y, { k = e.k, hp = e.hp, mh = e.mh, barCol = if e.boss or e.el then Color3.fromRGB(255, 60, 60) else UI.C.red, f = e.f, shiny = e.s, name = nm, ch = e.ch, br = e.br, boss = e.boss or e.el, evil = (st.sg ~= nil and (e.boss or e.el)) or nil })
		end
		RV.hud(st, rboss)
		-- ストーリーの宝箱：サーバーがランダムに決めた位置に置く（地面ができてから1回）
		if st.chp and RV.chpK ~= st.chp and not switching then
			RV.chpK = st.chp
			local k = 0
			for xs, ys in string.gmatch(st.chp, "(%-?%d+),(%-?%d+)") do
				k += 1
				local l = Sprite.new("Icon/chest")
				local _, w, h = Sprite.content("Icon/chest")
				l.Size = UDim2.fromOffset(w, h)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(tonumber(xs) or 0, tonumber(ys) or 0)
				l.ZIndex = 2
				l.Parent = ground
				chestImgs[k] = { l = l, open = false, gl = addGlint(l) }
			end
		end
		-- 宝箱は人ごと：自分が開けたものだけ開いて、3秒後に消える
		local myCs = st.me and st.me.cs or ""
		for i, c in chestImgs do
			local open = string.sub(myCs, i, i) == "1"
			if open and not c.open then
				c.open = true
				Sprite.apply(c.l, "Icon/chest_open")
				if c.gl then
					c.gl:Destroy()
					c.gl = nil
				end
				burst(c.l.Position.X.Offset, c.l.Position.Y.Offset - 12, UI.C.gold, 30)
				local l = c.l
				task.delay(3, function()
					if l.Parent then
						UI.tween(l, 0.6, { ImageTransparency = 1 })
						task.delay(0.6, function()
							l.Visible = false
						end)
					end
				end)
			end
		end
		-- クリスマス：降ってくるプレゼント
		local alive = {}
		for _, g in (st.me and st.me.gf) or {} do
			local id = g[1]
			alive[id] = true
			if not giftImgs[id] then
				local l = Sprite.new("Icon/present")
				local _, pw, ph = Sprite.content("Icon/present")
				l.Size = UDim2.fromOffset(pw, ph)
				l.AnchorPoint = Vector2.new(0.5, 1)
				l.Position = UDim2.fromOffset(g[2], g[3] - 260)
				l.ZIndex = 3
				l.Parent = ground
				UI.tween(l, 0.6, { Position = UDim2.fromOffset(g[2], g[3]) }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
				addGlint(l)
				giftImgs[id] = l
			end
		end
		for id, l in giftImgs do
			if not alive[id] then
				burst(l.Position.X.Offset, l.Position.Y.Offset - 14, UI.C.gold, 34)
				l:Destroy()
				giftImgs[id] = nil
			end
		end
		voteBtn.Visible = st.rd == nil and st.sg == nil
		RV.storyOn = st.sg ~= nil
		RV.pro = string.sub(tostring(st.did or ""), -2) == ":P" -- 序章：オートと自分のパーティは出さない
		RV.autoOk = st.rd == nil and not RV.pro -- オートのボタンはストーリーとダンジョン（レイドはなし）
		partyRow.Visible = not RV.pro
		storyHud(st)
		if st.sg then
			waveText.TextColor3 = if st.t > (st.sg.tm or 0) then UI.C.sub else Color3.new(1, 1, 1)
			dunText.Text = "ストーリー　" .. (st.dn or "")
			waveText.Text = st.sg.i .. "-" .. st.sg.n .. "　" .. UI.fmtTime(st.t)
		elseif st.rd then
			dunText.Text = "レイド　" .. (st.dn or "")
			waveText.Text = "残り " .. UI.fmtTime(st.rd.tl)
			waveText.TextColor3 = if st.rd.tl <= 30 then UI.C.red else Color3.new(1, 1, 1)
		else
			waveText.TextColor3 = Color3.new(1, 1, 1)
			dunText.Text = (st.dn or "") .. "　" .. (if st.diff == "Hard" then "ハード" else "ノーマル") .. "　次のボスまで " .. (10 - (st.wave - 1) % 10 - 1) .. "WAVE"
			local wv = "WAVE " .. st.wave .. (if st.wave % 10 == 0 then "  BOSS" else "")
			waveText.Text = wv .. "　" .. UI.fmtTime(st.t)
		end
		local sv, sn = st.sv or 0, st.sn or 1
		voteBtn.Text = (if myVote then "■" else "□") .. " WAVEスキップ " .. sv .. "/" .. sn .. (if sv == sn then "  敵×2" else "")
		voteBtn.BackgroundColor3 = if sv == sn then Color3.fromRGB(150, 110, 20) elseif myVote then Color3.fromRGB(50, 80, 150) else Color3.fromRGB(40, 52, 96)
		if st.fevT then
			fevLabel.Text = "UNISON FEVER!!  残り" .. st.fevT .. "秒"
			fevFill.Size = UDim2.fromScale(st.fevT / 20, 1)
			tint.BackgroundColor3 = UI.C.gold
			tint.BackgroundTransparency = 0.88
		else
			-- たまると何が起きるかを書く（バーだけだと意味がわからなかった）
			fevLabel.Text = "協力フィーバー " .. math.floor(st.fev or 0) .. "%（満タンで全員の攻撃UP）"
			fevFill.Size = UDim2.fromScale((st.fev or 0) / 100, 1)
		end
		local me = st.me
		RV.me = me -- 奥義ボタン（下の task.spawn）が見る
		if me then
			local bk = profile and (G.BOOKS[profile.weapon] or G.BOOKS.novice)
			gaugeLabel.Text = "魔導書ゲージ " .. me.g .. "%" .. (if bk then "　" .. bk.n else "")
			gaugeFill.Size = UDim2.fromScale(me.g / 100, 1)
			local ready = me.g >= 100
			local active = os.clock() < spellUntil
			spellBtn.Text = if ready then "魔導書\nタップ！" elseif active then spellDesc .. "\nのこり" .. math.ceil(spellUntil - os.clock()) .. "秒" else "魔導書\n" .. me.g .. "%"
			spellBtn.BackgroundColor3 = if ready then Color3.fromRGB(170, 90, 255) elseif active then Color3.fromRGB(110, 60, 170) else UI.C.panel
			downText.Visible = me.rev ~= nil
			downText.Text = if me.rev then "たおれた… " .. me.rev .. "秒で復活" else ""
			refreshParty(me)
			refreshItems(me)
			refreshDrops(me.dr)
			refreshBuffs(me.bf, me.sc)
		end
		applyFx(st.fx or {})
	end
	for k, a in actors do
		if not a.seen then
			a.root:Destroy()
			actors[k] = nil
		end
	end
end)
-- 表から外れたのに画面に残ったキャラ（ボスが歩いたあとに絵が帯のように残る不具合の対策）は、毎フレーム消す
-- （状態を受けとる処理がとちゅうで止まっても消えるように、別にまわす）
RunService.Heartbeat:Connect(function()
	for _, c in actorsLayer:GetChildren() do
		if c:GetAttribute("Actor") then
			local a = actors[c.Name]
			if not a or a.root ~= c then
				if os.clock() - (c:GetAttribute("T0") or 0) > 1 then
					local D = _G.MTRdbg
					if D then
						D.n += 1
					end
					c:Destroy()
				end
			end
		end
	end
end)

--------------------------------------------------------------------------------
-- 奥義ボタン（右下・スタンプ／オート／ダッシュの列の上）。通常攻撃と技はいつも自動、奥義だけ手で撃てる
-- ゲージ（RV.me.og 0〜100）がたまる間は灰色の絵の下から色つきの絵がせり上がる。満タンで手で撃つとき（RV.me.ogr）は
-- 後ろで光の輪（Fx/ougi_ring）が回って明るさが変わり、ボタンもゆっくり大きくなったり小さくなったりする。押すと R.Ougi
-- オートで撃つときは、満タンになるとすぐ撃つので光らない（ゲージだけ見せる）
task.spawn(function()
	local SZ = 84
	local box = UI.frame({ Name = "Ougi", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(SZ, SZ + 16), Position = UDim2.new(1, -8, 1, -178), Visible = false, Parent = battleHud })
	local ring = Sprite.new("Fx/ougi_ring")
	ring.ResampleMode = Enum.ResamplerMode.Default
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Size = UDim2.fromOffset(SZ * 1.55, SZ * 1.55)
	ring.Position = UDim2.fromOffset(SZ / 2, SZ / 2)
	ring.Visible = false
	ring.ZIndex = 1
	ring.Parent = box
	local btn = Instance.new("ImageButton")
	btn.BackgroundTransparency = 1
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Size = UDim2.fromOffset(SZ, SZ)
	btn.Position = UDim2.fromOffset(SZ / 2, SZ / 2)
	btn.ZIndex = 2
	Sprite.apply(btn :: any, "Icon/btn_ougi_off")
	btn.Parent = box
	-- ゆっくり大小：ボタンの大きさは変えず UIScale で中の絵ごと同じだけ大きくする（色つきの絵と灰色の絵がずれないように）
	local pulse = Instance.new("UIScale")
	pulse.Parent = btn
	-- 色つきの絵：下から切りぬきの枠で見せる（枠の高さ＝ゲージ）
	local clip = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), ZIndex = 3, Parent = btn })
	local col = Sprite.new("Icon/btn_ougi")
	col.AnchorPoint = Vector2.new(0, 1)
	col.Size = UDim2.fromOffset(SZ, SZ)
	col.Position = UDim2.fromScale(0, 1)
	col.ZIndex = 3
	col.Parent = clip
	local tx = UI.text({ Text = "奥義", TextSize = 13, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(SZ + 20, 16), Position = UDim2.new(0.5, 0, 0, SZ), ZIndex = 4, Parent = box })
	local sk = tx:FindFirstChildOfClass("UIStroke")
	if sk then
		sk.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	end
	local ready = false
	btn.Activated:Connect(function()
		if ready then
			UI.click()
			R.Ougi:FireServer()
		end
	end)
	RunService.RenderStepped:Connect(function()
		local me = RV.me
		local og = if scene == "battle" and me then me.og else nil
		box.Visible = og ~= nil
		if og == nil then
			return
		end
		ready = me.ogr == true
		clip.Size = UDim2.new(1, 0, og / 100, 0)
		ring.Visible = ready
		local t = os.clock()
		if ready then
			ring.Rotation = (t * 25) % 360
			ring.ImageTransparency = 0.15 + 0.3 * (0.5 + 0.5 * math.sin(t * 5))
			pulse.Scale = 1 + 0.04 * math.sin(t * 4)
			tx.Text = "奥義 タップ！"
			tx.TextColor3 = UI.C.gold
		else
			pulse.Scale = 1
			tx.Text = if og >= 100 then "奥義" else "奥義 " .. og .. "%"
			tx.TextColor3 = Color3.new(1, 1, 1)
		end
	end)
end)

--------------------------------------------------------------------------------
-- 入力：押したところへ歩く。敵の近くを押したらその敵を狙う。街では建物を押すと入る
local holding: InputObject? = nil
local pointer = Vector2.zero
local lastSend = 0

local function toWorld(p: Vector2): Vector2
	local l = p - view.AbsolutePosition
	local mp = Vector2.new(map.Position.X.Offset, map.Position.Y.Offset)
	return (l - mp) / s
end

OPENERS = {
	upgrade = function() Panels.upgrade() end,
	bait = function() Panels.bait() end,
	equip = function() Panels.equip() end,
	cloth = function() Panels.cloth() end,
	hair = function() Panels.hair() end,
	clinic = function() Panels.clinic() end,
	fusion = function() Panels.fusion() end,
	class = function() Panels.classShop() end,
	gate = function()
		if rooms and rooms.mine then
			Panels.room()
		else
			Panels.gate()
		end
	end,
}

-- タップした先に店員・敵などがあれば、それを押したことにする（歩かない）
local function target(p: Vector2): boolean
	local w = toWorld(p)
	-- 街の店員・看板・門はタップでは開かない（歩いている時にまちがえて押すため）。近くに行くと出る「話す」ボタンで開く
	if scene == "battle" and lastState then
		local best, bd = nil, 48
		for _, e in lastState.en do
			local a = actors["e" .. e.id]
			local cy = e.y - (if a then a.dh * 0.45 else 18)
			local d = (Vector2.new(e.x, cy) - w).Magnitude
			if d < bd then
				best, bd = e, d
			end
		end
		if best then
			R.Focus:FireServer(best.id)
			burst(best.x, best.y - 14, UI.C.gold, 26)
			floatText(best.x, best.y - 60, "ねらえ！", UI.C.gold, 13, 14)
			return true
		end
	end
	return false
end

-- 画面の左側をさわると、その場所に半透明のスティックが出る（さわっている間だけ）
local joy = UI.frame({ Name = "Joystick", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(120, 120), Visible = false, ZIndex = 60, Parent = view })
UI.corner(joy, 999)
UI.stroke(joy, Color3.new(1, 1, 1), 2, 0.5)
local knob = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(50, 50), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 61, Parent = joy })
UI.corner(knob, 999)
local joyIn: InputObject? = nil
local joyO = Vector2.zero
local joyV = Vector2.zero
local JR = 50

local function press(p: Vector2, noMove: boolean?): boolean
	local w = toWorld(p)
	if scene == "battle" and lastState then
		local best, bd = nil, 48
		for _, e in lastState.en do
			local a = actors["e" .. e.id]
			local cy = e.y - (if a then a.dh * 0.45 else 18)
			local d = (Vector2.new(e.x, cy) - w).Magnitude
			if d < bd then
				best, bd = e, d
			end
		end
		if best then
			R.Focus:FireServer(best.id)
			burst(best.x, best.y - 14, UI.C.gold, 26)
			floatText(best.x, best.y - 60, "ねらえ！", UI.C.gold, 13, 14)
			return false
		end
	end
	if noMove then
		-- スティックで動かしている最中の別の指：敵をねらうタップだけ受けて、そちらへは歩かない
		return false
	end
	R.Move:FireServer(w.X, w.Y)
	burst(w.X, w.Y, UI.C.green, 12, 2)
	lastSend = os.clock()
	return true
end

hit.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch and not joyIn and (scene == "town" or scene == "battle") then
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if p.X < view.AbsoluteSize.X * 0.45 and not target(p) then
			joyIn = input
			joyO = p
			joyV = Vector2.zero
			joy.Position = UDim2.fromOffset(p.X - view.AbsolutePosition.X, p.Y - view.AbsolutePosition.Y)
			knob.Position = UDim2.fromScale(0.5, 0.5)
			joy.Visible = true
			return
		end
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if joyIn and input ~= joyIn then
			press(Vector2.new(input.Position.X, input.Position.Y), true)
			return
		end
		pointer = Vector2.new(input.Position.X, input.Position.Y)
		if press(pointer) then
			holding = input
		end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if joyIn and input == joyIn then
		local d = Vector2.new(input.Position.X, input.Position.Y) - joyO
		if d.Magnitude > JR then
			d = d.Unit * JR
		end
		joyV = d / JR
		knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or (holding and input == holding) then
		pointer = Vector2.new(input.Position.X, input.Position.Y)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if joyIn and input == joyIn then
		joyIn = nil
		joy.Visible = false
		-- 離したらその場で止まる（画面の位置はサーバーより少し遅れているので、それを送ると後ろへ戻って振り向いてしまう。サーバーの今の位置で止める）
		local me = actors["p" .. myId]
		if pred.on then
			-- 手元で動かした場所で止まる：サーバーにはそこまで歩いてもらう
			R.Move:FireServer(pred.x, pred.y)
			lastSend = os.clock()
			pred.rel = os.clock()
		elseif me and joyV.Magnitude > 0.2 then
			R.Move:FireServer(me.x, me.y, true)
		end
		joyV = Vector2.zero
		return
	end
	if holding and (input == holding or input.UserInputType == Enum.UserInputType.MouseButton1) then
		holding = nil
	end
end)

--------------------------------------------------------------------------------
-- 毎フレーム：なめらかに動かす・カメラ・弾・タイマー
local tickT = 0
RunService.RenderStepped:Connect(function(dt)
	local vs = view.AbsoluteSize
	if vs.Y < 10 then
		return
	end
	-- 4人以上のバトルはカメラを少し引いて、みんなが画面に収まるようにする（6人で1.24倍の広さ）
	local wantH = if RV.on then RV.viewH elseif scene == "battle" then VIEW_H * (1 + 0.08 * math.max(0, battleN - 3)) else VIEW_H
	viewH += (wantH - viewH) * (1 - math.exp(-4 * dt))
	s = vs.Y / viewH
	mapScale.Scale = s
	local k = 1 - math.exp(-12 * dt)
	local me = actors["p" .. myId]
	-- 街のペット：主人の後ろについていく
	for _, a in actors do
		if a.owner then
			local o = actors[a.owner]
			if o then
				local f = if o.flip then -1 else 1
				-- 大きいペットほど主人から横にはなす（重ならないように）
				if not a.petOff then
					local mw = monSize(a.opts.k or "")
					a.petOff = math.max(52, mw / 2 + 30)
				end
				local po = a.petOff
				local bx, by = o.x - f * po, o.y + 4
				-- 街のペットも、建物・看板・柱などの上（TownMap）には行かない：後ろがだめなら前・下・上・すぐそばの順
				if scene == "town" and not TownMap.walkable(bx, by) then
					for _, c in { { o.x + f * po, o.y + 4 }, { o.x - f * po, o.y + 22 }, { o.x + f * po, o.y + 22 }, { o.x - f * 30, o.y - 18 }, { o.x, o.y + 6 } } do
						if TownMap.walkable(c[1], c[2]) then
							bx, by = c[1], c[2]
							break
						end
					end
				end
				if (Vector2.new(bx, by) - Vector2.new(a.tx, a.ty)).Magnitude > 14 then
					a.tx, a.ty = bx, by
				end
			end
		end
	end
	for _, a in actors do
		-- 1体でエラーが出ても、ほかの動き・演出（Fx.update）は止めない
		local ok, er = pcall(function()
			local dx, dy = a.tx - a.x, a.ty - a.y
			-- 遠くへとんだときだけ、すぐその場所へ。街のペットは主人がふり向くと反対側（大きいペットは200より遠い）へ回るので、
			-- ワープのとき（600より遠い）以外は歩いて追いかける（瞬間移動して見えないように）
			local far = if a.owner then 600 else 200
			if math.abs(dx) > far or math.abs(dy) > far then
				a.x, a.y = a.tx, a.ty
			else
				local kk = if a.owner then 1 - math.exp(-4 * dt) else k
				local nx, ny = a.x + dx * kk, a.y + dy * kk
				if a.owner and scene == "town" and TownMap.walkable(a.x, a.y) and not TownMap.walkable(nx, ny) then
					-- ペットが通れない所に入りそう：横か縦だけ進める（壁ぞいにすべる）。どちらもだめなら止まる
					if TownMap.walkable(nx, a.y) then
						ny = a.y
					elseif TownMap.walkable(a.x, ny) then
						nx = a.x
					else
						nx, ny = a.x, a.y
					end
				end
				a.x, a.y = nx, ny
			end
			local mv = math.abs(dx) + math.abs(dy)
			a.moving = if mv > 1.5 then math.min(1, a.moving + dt * 6) else math.max(0, a.moving - dt * 6)
			if a.owner then
				-- 街のペット：止まっていても歩いていても主人の方を向く
				local o = actors[a.owner]
				if o and math.abs(o.x - a.x) > 3 then
					setFlip(a, o.x < a.x)
				end
			elseif a.kind == "player" and math.abs(dx) > 1.5 then
				setFlip(a, dx < 0)
			end
			-- 動き（試作の stepActor と同じ）：主人公は手足を振るこま、モンスターは弾んで少し傾く
			a.t += dt
			stepAura(a, dt)
			if a.kind == "player" then
				-- パーティー中（落とし物の雨）は、止まっている間の息のこまも曲の拍（RV.BEAT 秒）にそろえる
				local ps = if a.moving > 0.3 then Sprite.WALK[math.floor(a.t / 0.05) % 8 + 1] elseif RV.party then (if math.floor(os.clock() / RV.BEAT) % 2 == 1 then "i1" else "i0") elseif math.floor(a.t / 0.35) % 2 == 1 then "i1" else "i0"
				if ps ~= a.pose then
					a.pose = ps
					Sprite.applyAvatar(a.img, a.opts.av, a.flip, ps)
				end
				-- 雪合戦：投げる（前へ少し出る）・当たる（青白くぶるっ）・すべって転ぶ（横になって起きあがる）
				local ox, oy, rot = 0, 0, 0
				local k = a.kick
				if k and (k.kind == "lunge" or k.kind == "snow") then
					k.t += dt
					local p = math.min(1, k.t / k.dur)
					if k.kind == "lunge" then
						local m = Fx.kf(p, { { 0, 0 }, { 0.3, -3 }, { 0.55, 7 }, { 1, 0 } })
						ox = math.floor(k.dx * m + 0.5)
					else
						local m = Fx.kf(p, { { 0, 0 }, { 0.2, 5 }, { 1, 0 } }) + (if p < 0.6 then (math.floor(k.t * 40) % 2) * 1.5 else 0)
						ox = math.floor(k.dx * m + 0.5)
						local r = Fx.kf(p, { { 0, 0.5 }, { 0.5, 0.25 }, { 1, 0 } })
						a.img.ImageColor3 = Color3.new(1 - r * 0.5, 1 - r * 0.2, 1)
					end
					if p >= 1 then
						a.kick = nil
						a.img.ImageColor3 = Color3.new(1, 1, 1)
					end
				end
				local fl = a.fall
				if fl then
					fl.t += dt
					local p = math.min(1, fl.t / fl.dur)
					local ang = Fx.kf(p, { { 0, 0 }, { 0.15, 96 }, { 0.21, 86 }, { 0.27, 90 }, { 0.8, 90 }, { 1, 0 } })
					rot = ang * fl.dx
					ox += math.floor(fl.dx * Fx.kf(p, { { 0, 0 }, { 0.25, 18 }, { 0.8, 18 }, { 1, 0 } }) + 0.5)
					oy += math.floor(30 * ang / 90 + 0.5)
					if p >= 1 then
						a.fall = nil
					end
				end
				if RV.party and a.moving <= 0.3 and not a.fall and not a.kick then
					-- パーティー中：拍に合わせて首をたてにふる（ズンッと下がって前へかたむき、すっともどる）。みんな同じ拍でそろう
					local b = os.clock() / RV.BEAT
					local d = (1 - b % 1) ^ 3
					oy += math.floor(4 * d + 0.5)
					rot += 7 * d * (if a.flip then -1 else 1) + (if math.floor(b / 2) % 2 == 0 then 2 else -2)
				end
				-- ラウンジのソファに座っている：マイルームと同じ形（こしから下をかくして、靴の裏を見せる）。a.sit＝座面の高さ
				local sit = if scene == "town" and not a.fall then a.sit else nil
				if sit and not a.sclip then
					a.sclip = UI.frame({ BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = a.root })
					local so = Sprite.new("Home/soles")
					so.Size = UDim2.fromOffset(20, 9)
					so.AnchorPoint = Vector2.new(0.5, 0)
					so.ZIndex = 3
					so.Parent = a.root
					a.soles = so
				end
				if a.sclip then
					a.sclip.Visible = sit ~= nil
					a.soles.Visible = sit ~= nil
					a.img.Parent = if sit then a.sclip else a.root
				end
				if sit then
					a.sclip.Position = UDim2.fromOffset(-70, -130)
					a.sclip.Size = UDim2.fromOffset(140, 130 - sit)
					a.soles.Position = UDim2.fromOffset(0, -sit - 1)
					ox, oy = ox + 70, oy + 130 - sit + 13
				end
				a.img.Position = UDim2.fromOffset(ox, oy)
				a.img.Rotation = rot
			else
				local oy, rot = 0, 0
				if a.moving > 0.3 then
					local ph = a.t * math.pi / 0.3
					oy = -math.floor(math.abs(math.sin(ph)) * 4 + 0.5)
					rot = math.sin(ph) * 6 * (if a.flip then -1 else 1)
				elseif a.raid then
					-- レイドのボス：ゆっくり息をするように上下。登場（born）から1.6秒で奈落からせり上がる
					oy = math.floor(math.sin(a.t * 1.6) * 4 + 0.5) + 18 -- 足もとは床のふちのうしろにかくす
					if a.born then
						local q = math.clamp(1 - (os.clock() - a.born) / 1.6, 0, 1)
						oy += math.floor(420 * q * q)
						a.img.ImageTransparency = q * 0.8
						if q <= 0 then
							a.born = nil
						end
					end
				elseif a.still then
					oy = 0
				elseif a.boss then
					oy = math.floor(math.sin(a.t * 2) * 2 + 0.5)
				elseif RV.party then
					-- パーティー中：拍に合わせてぴょんぴょん弾む
					local b = os.clock() / RV.BEAT
					oy = -math.floor(5 * math.sin(math.pi * (b % 1)) ^ 2 + 0.5)
					rot = (if math.floor(b) % 2 == 0 then 4 else -4) * (if a.flip then -1 else 1)
				else
					oy = if math.floor(a.t / 0.4) % 2 == 1 then -1 else 0
				end
				local ox = 0
				local k = a.kick
				if k then
					k.t += dt
					local p = math.min(1, k.t / k.dur)
					if k.kind == "lunge" then
						-- ためて（うしろへ3）→ 前へ9 → もどる
						local m = Fx.kf(p, { { 0, 0 }, { 0.3, -3 }, { 0.55, 9 }, { 1, 0 } })
						ox, oy = ox + math.floor(k.dx * m + 0.5), oy + math.floor(k.dy * m * 0.6 + 0.5)
					else
						-- 押されて（5）ぶるっとふるえてもどる。赤く光る
						local m = Fx.kf(p, { { 0, 0 }, { 0.2, 5 }, { 1, 0 } }) + (if p < 0.6 then (math.floor(k.t * 40) % 2) * 1.5 else 0)
						ox, oy = ox + math.floor(k.dx * m + 0.5), oy + math.floor(k.dy * m * 0.5 + 0.5)
						local r = Fx.kf(p, { { 0, 0.45 }, { 0.5, 0.2 }, { 1, 0 } })
						-- 雪玉が当たったときは青白く、ふつうは赤く光る
						a.img.ImageColor3 = if k.kind == "snow" then Color3.new(1 - r * 0.5, 1 - r * 0.2, 1) else Color3.new(1, 1 - r, 1 - r)
					end
					if p >= 1 then
						a.kick = nil
						a.img.ImageColor3 = Color3.new(1, 1, 1)
					end
				end
				local fl = a.fall
				if fl then
					-- 雪玉で転ぶ：0〜0.2 すべって横に倒れる → 寝ている → 0.8〜1 起きあがる（すべった分も戻る）
					fl.t += dt
					local p = math.min(1, fl.t / fl.dur)
					local ang = Fx.kf(p, { { 0, 0 }, { 0.2, 96 }, { 0.26, 88 }, { 0.32, 90 }, { 0.8, 90 }, { 1, 0 } })
					rot = ang * fl.dx
					ox += math.floor(fl.dx * Fx.kf(p, { { 0, 0 }, { 0.25, 16 }, { 0.8, 16 }, { 1, 0 } }) + 0.5)
					oy += math.floor(28 * ang / 90 + 0.5)
					if p >= 1 then
						a.fall = nil
					end
				end
				a.img.Position = UDim2.fromOffset(ox, oy)
				a.img.Rotation = rot
			end
			a.root.Position = UDim2.fromOffset(a.x, a.y)
			a.root.ZIndex = 2000 + math.floor(a.y)
		end)
		if not ok then
			a.kick = nil
			reportErr("actor " .. tostring(a.key) .. ": " .. tostring(er))
		end
	end
	-- 弾（サーバーと同じ時間で飛んで、当たったら属性ごとの演出）
	for i = #projectiles, 1, -1 do
		local pr = projectiles[i]
		-- 弾でエラーが出たら、その弾は消す（毎フレーム同じエラーで演出が止まるのを防ぐ）
		local ok, er = pcall(function()
			local tgt = actors["e" .. pr.eid]
			pr.t += dt
			if tgt then
				pr.tx, pr.ty = tgt.x, tgt.y - tgt.dh * 0.45
			end
			local p = math.min(1, pr.t / pr.T)
			local x, y = pr.step(p, pr.sx, pr.sy, pr.tx, pr.ty, dt)
			if p >= 1 then
				if tgt then
					Fx.hit(pr.tx, pr.ty, pr.el, pr.big, math.deg(math.atan2(pr.ty - pr.sy, pr.tx - pr.sx)))
					kick(tgt, "hit", pr.tx - pr.sx, pr.ty - pr.sy)
					if pr.sec then
						Fx.secWaza(pr.sec, tgt.x, tgt.y)
						shake(3, 0.14)
					elseif pr.big then
						Fx.sig(tgt.x, tgt.y, pr.el)
						shake(2, 0.12)
					end
				end
				pr.done = true
			end
			local _ = x + y
		end)
		if not ok then
			reportErr("shot " .. tostring(pr.eid) .. ": " .. tostring(er))
		end
		if pr.done or not ok then
			pcall(function()
				pr.p:Destroy()
			end)
			table.remove(projectiles, i)
		end
	end
	-- カメラ
	local b = (if RV.on then BOUNDS.raid else BOUNDS[scene]) or BOUNDS.town
	if scene == "town" and me and RV.Lounge and RV.Lounge.inLounge(me.x) then
		b = RV.Lounge.BOUNDS -- 館のラウンジ
		RV.Lounge.update(dt, lastState, me)
	end
	local sgv = scene == "battle" and lastState and lastState.sg
	if sgv then
		-- ストーリー：いま動ける画面の中だけ（よこ）。たては歩ける帯のまわり。
		-- 画面が切りかわったときは、はしをゆっくり動かして、カメラが自動で右へスクロールするように見せる
		local bx0, bx1 = RV.sbx0 or sgv.x0, RV.sbx1 or sgv.x1
		if math.abs(bx0 - sgv.x0) > 2000 then
			bx0, bx1 = sgv.x0, sgv.x1
		end
		local kk = 1 - math.exp(-2.5 * dt)
		bx0 += (sgv.x0 - bx0) * kk
		bx1 += (sgv.x1 - bx1) * kk
		RV.sbx0, RV.sbx1 = bx0, bx1
		b = { x0 = bx0, x1 = bx1, y0 = Story.Y0 - 110, y1 = Story.Y1 + 90 }
	else
		RV.sbx0, RV.sbx1 = nil, nil
	end
	if me then
		local ct = Vector2.new(me.x, me.y - 40)
		-- 館のドア⇔ラウンジのように遠くへ移ったときは、カメラもすぐそこへ
		cam = if (cam - ct).Magnitude > 900 then ct else cam:Lerp(ct, 1 - math.exp(-8 * dt))
	end
	local hw, hh = vs.X / s / 2, vs.Y / s / 2
	local cx = if (b.x1 - b.x0) <= hw * 2 then (b.x0 + b.x1) / 2 else math.clamp(cam.X, b.x0 + hw, b.x1 - hw)
	local cy = if (b.y1 - b.y0) <= hh * 2 then (b.y0 + b.y1) / 2 else math.clamp(cam.Y, b.y0 + hh, b.y1 - hh)
	local sx, sy = 0, 0
	if shakeT > 0 then
		shakeT -= dt
		sx, sy = (math.random() * 2 - 1) * shakeAmt * s * 0.5, (math.random() * 2 - 1) * shakeAmt * s * 0.5
	end
	map.Position = UDim2.fromOffset(math.floor(vs.X / 2 - cx * s + sx), math.floor(vs.Y / 2 - cy * s + sy))
	Fx.update(dt)
	-- スティック：倒した向きの少し先へ歩き続ける
	if scene == "town" and me and joyIn and joyV.Magnitude > 0.2 then
		if not pred.on then
			pred.on, pred.x, pred.y, pred.sx, pred.sy = true, me.tx, me.ty, me.tx, me.ty
		end
		pred.rel = 0
		local spd = 125 * (if RV.dashOn then 1.8 + 0.007 * (((profile and profile.up and profile.up.dspd) or 1) - 1) else 1)
		local st = math.min(dt, 0.1) * spd
		local d = joyV.Unit
		local nx, ny = pred.x + d.X * st, pred.y + d.Y * st
		local inL = RV.Lounge and RV.Lounge.inLounge(pred.x)
		local function ok(x, y)
			if inL then
				return TownMap.walkable(x, y) -- ラウンジ：床と家具の当たり（受付の机・ピアノの中に入らない）
			end
			return x >= -600 and x <= 1872 and y >= 200 and y <= 1040 and TownMap.walkable(x, y)
		end
		if ok(nx, ny) then
			pred.x, pred.y = nx, ny
		elseif math.abs(d.X) > 0.2 and ok(nx, pred.y) then
			pred.x = nx
		elseif math.abs(d.Y) > 0.2 and ok(pred.x, ny) then
			pred.y = ny
		end
		-- サーバーと大きくずれた（雪玉で止められた・まわりこみ方の違いなど）：サーバーの場所へ寄せる
		local gap = Vector2.new(pred.sx - pred.x, pred.sy - pred.y)
		if gap.Magnitude > 260 then
			pred.x, pred.y = pred.sx, pred.sy
		end
		if os.clock() - lastSend > 0.1 then
			R.Move:FireServer(pred.x + d.X * 60, pred.y + d.Y * 60)
			lastSend = os.clock()
		end
	end
	if pred.on and not joyIn then
		-- 離したあと：サーバーが手元の場所に追いついたら（または2秒たったら）ふつうに戻す
		if scene ~= "town" or not me or pred.rel == 0 or (Vector2.new(pred.sx - pred.x, pred.sy - pred.y)).Magnitude > 260 or (Vector2.new(pred.sx - pred.x, pred.sy - pred.y)).Magnitude < 6 or os.clock() - pred.rel > 2 then
			pred.on = false
			if me then
				me.tx, me.ty = pred.sx, pred.sy
			end
		end
	end
	if pred.on and me then
		me.tx, me.ty = pred.x, pred.y
	end
	if not pred.on and joyIn and joyV.Magnitude > 0.2 and os.clock() - lastSend > 0.1 then
		local me = actors["p" .. myId]
		if me then
			-- サーバーの最新の位置（tx,ty）から先を指す（画面の位置は少し遅れているので、そこからだと後ろを指して止まることがある）
			local tgt = Vector2.new(me.tx, me.ty) + joyV.Unit * 90
			R.Move:FireServer(tgt.X, tgt.Y)
			lastSend = os.clock()
		end
	end
	if (scene ~= "town" and scene ~= "battle") and joyIn then
		joyIn = nil
		joy.Visible = false
	end
	-- 押しっぱなしで歩き続ける
	if holding and os.clock() - lastSend > 0.12 then
		local w = toWorld(pointer)
		R.Move:FireServer(w.X, w.Y)
		lastSend = os.clock()
	end
	tickT += dt
	if tickT > 0.5 then
		tickT = 0
		Panels.tick()
		refreshProfile()
	end
end)

-- 先に絵を読む（固まりを減らす）
task.spawn(function()
	local names = {}
	for _, r in require(Shared.Config.Eggs).order do
		table.insert(names, "Misc/egg_" .. r)
	end
	Sprite.preload(names)
end)

print("[MTR] クライアント起動")
player:SetAttribute("MTRReady", true) -- ロード画面を閉じる合図
