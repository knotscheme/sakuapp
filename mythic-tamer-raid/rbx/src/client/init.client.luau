-- クライアントの入口：絵を出す・タップで動く・HUD・たまご孵化の演出
-- 結果はぜんぶサーバーが決める。ここは見せるだけ
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monsters = require(Shared.Config.Monsters)
local Eggs = require(Shared.Config.Eggs)
local Bal = require(Shared.Config.Balance)
local Sprite = require(script.Sprite)
local UI = require(script.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local R = {}
for _, n in { "Profile", "Move", "Focus", "Sortie", "ReturnTown", "State", "Result", "Hatch" } do
	R[n] = Remotes:WaitForChild(n)
end

local player = Players.LocalPlayer
local myId = player.UserId
local pgui = player:WaitForChild("PlayerGui")

-- いらない Roblox の標準 UI を消す（チャットは残す）
for _, t in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(t, false)
	end)
end

--------------------------------------------------------------------------------
-- 状態
local profile = nil
local timeOffset = 0 -- サーバーの os.time() - 手元の os.time()
local canSave = false
local scene = "" -- "town" | "battle"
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
local actorsLayer = UI.frame({ Name = "Actors", BackgroundTransparency = 1, ZIndex = 2, Parent = map })
local fxLayer = UI.frame({ Name = "Fx", BackgroundTransparency = 1, ZIndex = 3, Parent = map })
local hit = Instance.new("TextButton")
hit.Name = "Hit"
hit.Text = ""
hit.BackgroundTransparency = 1
hit.AutoButtonColor = false
hit.Size = UDim2.fromScale(1, 1)
hit.ZIndex = 50
hit.Parent = view

local BOUNDS = {
	town = { x0 = 0, x1 = 1280, y0 = 0, y1 = 720 },
	battle = { x0 = -768, x1 = 768, y0 = -512, y1 = 512 },
}
local VIEW_H = 400 -- 画面の縦に入るワールドのピクセル
local cam = Vector2.new(640, 470)
local s = 1

local loading = UI.text({ Text = "", TextSize = 22, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromScale(0, 0.45), ZIndex = 60, Parent = view })

local function clearChildren(f: Instance)
	for _, c in f:GetChildren() do
		if not c:IsA("UIScale") then
			c:Destroy()
		end
	end
end

local function buildGround(sc: string)
	clearChildren(ground)
	loading.Text = "読み込み中…"
	if sc == "town" then
		for j = 0, 1 do
			for i = 0, 1 do
				local l = Sprite.new("Town/town_" .. i .. "_" .. j)
				l.Size = UDim2.fromOffset(640, 360)
				l.Position = UDim2.fromOffset(i * 640, j * 360)
				l.Parent = ground
				task.wait()
			end
		end
	else
		for i = -3, 2 do
			for j = -2, 1 do
				local nm = string.gsub("a" .. i .. "_" .. j, "%-", "m")
				local l = Sprite.new("ArenaGrassland/" .. nm)
				l.Size = UDim2.fromOffset(257, 257) -- 1px 重ねて継ぎ目を消す
				l.Position = UDim2.fromOffset(i * 256, j * 256)
				l.Parent = ground
				task.wait()
			end
		end
	end
	loading.Text = if Sprite.ok then "" else "絵が出せません：ゲーム設定→セキュリティ→「メッシュ/画像APIを許可」をオン"
end

--------------------------------------------------------------------------------
-- キャラ（主人公・モンスター・敵）
type Actor = { key: string, root: Frame, img: ImageLabel, bar: Frame?, fill: Frame?, name: TextLabel?, x: number, y: number, tx: number, ty: number, sprite: string, flip: boolean, shiny: boolean, kind: string, seen: boolean, moving: number }
local actors: { [string]: Actor } = {}

local function spriteSize(kind: string, w: number, h: number): (number, number, number)
	if kind == "player" then
		return 64, 64, 118 / 128
	end
	return w, h, 0.97
end

local function newActor(key: string, kind: string, sprite: string, shiny: boolean?, nameText: string?, barCol: Color3?)
	local root = UI.frame({ Name = key, BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = actorsLayer })
	local shadow = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, AnchorPoint = Vector2.new(0.5, 0.5), Parent = root })
	UI.corner(shadow, 100)
	local img = Sprite.new(sprite, false, shiny)
	local _, w, h = Sprite.content(sprite, false, shiny)
	local dw, dh, ay = spriteSize(kind, w, h)
	if dw == 0 then
		dw, dh = 32, 32
	end
	img.Size = UDim2.fromOffset(dw, dh)
	img.AnchorPoint = Vector2.new(0.5, ay)
	img.ZIndex = 2
	img.Parent = root
	shadow.Size = UDim2.fromOffset(dw * 0.6, math.max(6, dw * 0.18))
	shadow.ZIndex = 1
	local a: Actor = { key = key, root = root, img = img, x = 0, y = 0, tx = 0, ty = 0, sprite = sprite, flip = false, shiny = shiny == true, kind = kind, seen = true, moving = 0 }
	local top = -(dh * ay) - 4
	if kind == "player" then
		top = -50
	end
	if barCol then
		local bar, fill = UI.bar(root, { Size = UDim2.fromOffset(math.clamp(dw * 0.8, 26, 90), 5), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, top), ZIndex = 3 }, barCol)
		fill.ZIndex = 4
		a.bar, a.fill = bar, fill
		top -= 6
	end
	if nameText then
		a.name = UI.text({ Text = nameText, TextSize = 11, Size = UDim2.fromOffset(120, 14), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(0, top), ZIndex = 5, Parent = root })
	end
	actors[key] = a
	return a
end

local function setFlip(a: Actor, flip: boolean)
	if a.flip ~= flip then
		a.flip = flip
		Sprite.apply(a.img, a.sprite, flip, a.shiny)
	end
end

local function clearActors()
	for _, a in actors do
		a.root:Destroy()
	end
	actors = {}
	clearChildren(fxLayer)
end

--------------------------------------------------------------------------------
-- 演出（ダメージの数字など）
local function floatText(x: number, y: number, txt: string, col: Color3, size: number)
	local t = UI.text({ Text = txt, TextColor3 = col, TextSize = size, Size = UDim2.fromOffset(80, 20), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x + math.random(-8, 8), y - 30), Parent = fxLayer })
	UI.tween(t, 0.7, { Position = UDim2.fromOffset(x, y - 62), TextTransparency = 0.1 })
	task.delay(0.55, function()
		UI.tween(t, 0.25, { TextTransparency = 1 })
		local st = t:FindFirstChildOfClass("UIStroke")
		if st then
			UI.tween(st, 0.25, { Transparency = 1 })
		end
	end)
	task.delay(0.85, function()
		t:Destroy()
	end)
end

local function burst(x: number, y: number, col: Color3, r: number)
	local c = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(4, 4), Parent = fxLayer })
	UI.corner(c, 999)
	local st = UI.stroke(c, col, 3, 0)
	UI.tween(c, 0.45, { Size = UDim2.fromOffset(r * 2, r * 2 * 0.6) })
	UI.tween(st, 0.45, { Transparency = 1 })
	task.delay(0.5, function()
		c:Destroy()
	end)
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
local W, H = 800, 400
local function fitHud()
	local abs = hud.AbsoluteSize
	if abs.X < 10 then
		return
	end
	local k = math.clamp(abs.Y / 420, 0.62, 1.8)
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

-- 左上：プロフィール
local prof = UI.frame({ Size = UDim2.fromOffset(210, 54), Position = UDim2.fromOffset(8, 6), BackgroundTransparency = 0.15, Parent = townHud })
UI.corner(prof, 12)
UI.stroke(prof, Color3.new(0, 0, 0), 2, 0.4)
local lvText = UI.text({ Text = "Lv 1", TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(60, 22), Position = UDim2.fromOffset(10, 5), TextColor3 = UI.C.gold, Parent = prof })
UI.text({ Text = player.DisplayName, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(130, 22), Position = UDim2.fromOffset(70, 5), TextTruncate = Enum.TextTruncate.AtEnd, Parent = prof })
local _, expFill = UI.bar(prof, { Size = UDim2.fromOffset(190, 8), Position = UDim2.fromOffset(10, 34) }, UI.C.green)

-- 右上：コイン・ジェム
local money = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(250, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Parent = townHud })
local function pill(x: number, icon: string, col: Color3)
	local p = UI.frame({ Size = UDim2.fromOffset(118, 32), Position = UDim2.fromOffset(x, 0), BackgroundTransparency = 0.15, Parent = money })
	UI.corner(p, 16)
	UI.stroke(p, col, 2, 0.2)
	UI.text({ Text = icon, TextSize = 16, Size = UDim2.fromOffset(28, 32), Position = UDim2.fromOffset(4, 0), Parent = p })
	return UI.text({ Text = "0", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.fromOffset(78, 32), Position = UDim2.fromOffset(32, 0), TextColor3 = col, Parent = p })
end
local coinText = pill(0, "🪙", UI.C.gold)
local gemText = pill(128, "💎", UI.C.gem)
local saveNote = UI.text({ Text = "", TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(260, 14), Position = UDim2.new(1, -10, 0, 42), Parent = townHud })

UI.text({ Text = "タップした場所へ歩くよ", TextSize = 13, TextColor3 = UI.C.sub, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(300, 16), Position = UDim2.new(0.5, 0, 1, -72), Parent = townHud })

-- 下：ドック
local dock = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(330, 56), Position = UDim2.new(0.5, 0, 1, -8), Parent = townHud })
local eggBtn
local openEggs -- 後で決める
eggBtn = UI.button({ Text = "🥚 たまご", Size = UDim2.fromOffset(158, 54), BackgroundColor3 = Color3.fromRGB(240, 170, 60), Parent = dock }, function()
	openEggs()
end)
local eggBadge = UI.text({ Text = "", TextSize = 13, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, 4, 0, -8), BackgroundTransparency = 0, BackgroundColor3 = UI.C.red, Visible = false, Parent = eggBtn })
UI.corner(eggBadge, 11)
local sortieBtn = UI.button({ Text = "⚔ 出撃", Size = UDim2.fromOffset(158, 54), Position = UDim2.fromOffset(172, 0), BackgroundColor3 = UI.C.red, Parent = dock }, function()
	R.Sortie:FireServer()
end)
local _ = sortieBtn

-- バトル HUD
local wavePanel = UI.frame({ AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(250, 50), Position = UDim2.new(0.5, 0, 0, 6), BackgroundTransparency = 0.2, Parent = battleHud })
UI.corner(wavePanel, 12)
UI.stroke(wavePanel, Color3.new(0, 0, 0), 2, 0.4)
local dunText = UI.text({ Text = "", TextSize = 12, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 4), Parent = wavePanel })
local waveText = UI.text({ Text = "", TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 21), Parent = wavePanel })
UI.button({ Text = "街へ戻る", TextSize = 14, Size = UDim2.fromOffset(96, 36), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), BackgroundColor3 = Color3.fromRGB(90, 96, 120), Parent = battleHud }, function()
	R.ReturnTown:FireServer()
end)
local myHp = UI.frame({ Size = UDim2.fromOffset(250, 86), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), BackgroundTransparency = 0.2, Parent = battleHud })
UI.corner(myHp, 12)
UI.stroke(myHp, Color3.new(0, 0, 0), 2, 0.4)
local hpLabel = UI.text({ Text = "HP", TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(230, 16), Position = UDim2.fromOffset(10, 4), Parent = myHp })
local _, hpFill = UI.bar(myHp, { Size = UDim2.fromOffset(230, 10), Position = UDim2.fromOffset(10, 22) }, UI.C.green)
local partyRow = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(230, 46), Position = UDim2.fromOffset(10, 36), Parent = myHp })
local downText = UI.text({ Text = "たおれた… すぐに起き上がるよ", TextSize = 20, TextColor3 = UI.C.red, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.3), Visible = false, Parent = battleHud })
local banner = UI.text({ Text = "", TextSize = 40, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.28), TextTransparency = 1, Parent = battleHud })

local function showBanner(txt: string, col: Color3?)
	banner.Text = txt
	banner.TextColor3 = col or UI.C.gold
	banner.TextTransparency = 0
	local st = banner:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 0.2
	end
	UI.pop(banner)
	task.delay(1.2, function()
		if banner.Text == txt then
			UI.tween(banner, 0.4, { TextTransparency = 1 })
			if st then
				UI.tween(st, 0.4, { Transparency = 1 })
			end
		end
	end)
end

-- トースト
local toastLabel = UI.text({ Text = "", TextSize = 15, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(360, 32), Position = UDim2.new(0.5, 0, 0, 64), BackgroundTransparency = 0.2, BackgroundColor3 = UI.C.panel, Visible = false, ZIndex = 40, Parent = root })
UI.corner(toastLabel, 10)
local toastId = 0
local function toast(txt: string)
	toastId += 1
	local my = toastId
	toastLabel.Text = txt
	toastLabel.Visible = true
	UI.pop(toastLabel)
	task.delay(2.2, function()
		if toastId == my then
			toastLabel.Visible = false
		end
	end)
end

--------------------------------------------------------------------------------
-- モーダル（画面からはみ出さない大きさにする）
local modal: Frame? = nil
local function closeModal()
	if modal then
		modal:Destroy()
		modal = nil
	end
end
local function openModal(title: string, wantW: number, wantH: number): (Frame, Frame)
	closeModal()
	local shade = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Active = true, Parent = modalLayer })
	modal = shade
	local w = math.min(wantW, W - 20)
	local h = math.min(wantH, H - 20)
	local box = UI.frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), Parent = shade })
	UI.corner(box, 16)
	UI.stroke(box, Color3.fromRGB(255, 255, 255), 2, 0.75)
	UI.text({ Text = title, TextSize = 20, Size = UDim2.new(1, -60, 0, 36), Position = UDim2.fromOffset(14, 4), TextXAlignment = Enum.TextXAlignment.Left, Parent = box })
	UI.button({ Text = "✕", TextSize = 18, Size = UDim2.fromOffset(36, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), BackgroundColor3 = UI.C.panel2 }, closeModal).Parent = box
	local body = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, -20, 1, -50), Position = UDim2.fromOffset(10, 42), Parent = box })
	UI.pop(box)
	return box, body
end

--------------------------------------------------------------------------------
-- たまご
local RANK_TIER = { white = 0, silver = 0, gold = 1, red = 1, pink = 2, rainbow = 3 }
local RANK_COL = {
	white = Color3.fromRGB(240, 240, 235),
	silver = Color3.fromRGB(200, 215, 235),
	gold = Color3.fromRGB(255, 205, 70),
	red = Color3.fromRGB(255, 90, 80),
	pink = Color3.fromRGB(255, 130, 200),
	rainbow = Color3.fromRGB(150, 255, 230),
}
local hatchShow -- 後で決める

local function eggLeft(e): number?
	if not e.t0 or e.t0 == 0 then
		return nil
	end
	return Eggs.def[e.r].t - (now() - e.t0)
end

local eggRows = {}
local function tryHatch(e, useGem: boolean)
	local res = R.Hatch:InvokeServer(e.uid, useGem)
	if not res then
		toast("孵せませんでした")
	elseif res.err then
		toast(res.err)
	else
		closeModal()
		hatchShow(e.r, res)
	end
end

openEggs = function()
	if not profile then
		return
	end
	local _, body = openModal("たまご（" .. #profile.eggs .. "/" .. Eggs.MAX .. "）", 460, 360)
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 6
	list.Parent = body
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = list
	eggRows = {}
	if #profile.eggs == 0 then
		UI.text({ Text = "たまごはまだないよ。出撃してボスを倒そう！", TextSize = 15, TextColor3 = UI.C.sub, Size = UDim2.new(1, 0, 0, 60), Parent = list })
		return
	end
	-- 孵化器に入っているもの → 待っているもの の順
	local sorted = table.clone(profile.eggs)
	table.sort(sorted, function(a, b)
		local la, lb = eggLeft(a), eggLeft(b)
		if (la == nil) ~= (lb == nil) then
			return la ~= nil
		end
		return (la or 0) < (lb or 0)
	end)
	for i, e in sorted do
		local row = UI.frame({ Size = UDim2.new(1, -8, 0, 62), BackgroundColor3 = UI.C.panel2, LayoutOrder = i, Parent = list })
		UI.corner(row, 10)
		UI.stroke(row, RANK_COL[e.r], 1.5, 0.5)
		local img = Sprite.new("Misc/egg_" .. e.r)
		img.Size = UDim2.fromOffset(42, 48)
		img.Position = UDim2.fromOffset(8, 7)
		img.Parent = row
		UI.text({ Text = Eggs.def[e.r].n, TextSize = 15, TextColor3 = RANK_COL[e.r], TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(170, 20), Position = UDim2.fromOffset(58, 9), Parent = row })
		local st = UI.text({ Text = "", TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(190, 18), Position = UDim2.fromOffset(58, 33), Parent = row })
		local btn = UI.button({ Text = "", TextSize = 15, Size = UDim2.fromOffset(104, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) }, function()
			local left = eggLeft(e)
			if left == nil then
				toast("孵化器が空くのを待っています")
				return
			end
			tryHatch(e, left > 0)
		end)
		btn.Parent = row
		table.insert(eggRows, { e = e, st = st, btn = btn })
	end
end

local function refreshEggRows()
	for _, r in eggRows do
		if r.btn.Parent then
			local left = eggLeft(r.e)
			if left == nil then
				r.st.Text = "孵化器の空き待ち"
				r.btn.Text = "待機中"
				r.btn.BackgroundColor3 = UI.C.panel
			elseif left <= 0 then
				r.st.Text = "孵せるよ！"
				r.btn.Text = "孵す"
				r.btn.BackgroundColor3 = UI.C.green
			else
				r.st.Text = "あと " .. UI.fmtTime(left)
				r.btn.Text = "💎" .. math.max(1, math.ceil(left / 600)) .. " で孵す"
				r.btn.BackgroundColor3 = Color3.fromRGB(60, 120, 200)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- 孵化の演出：3回タップで割れる → 光って生まれる。レア度で派手さが変わる
local hatchGui = Instance.new("ScreenGui")
hatchGui.Name = "Hatch"
hatchGui.IgnoreGuiInset = true
hatchGui.ScreenInsets = Enum.ScreenInsets.None
hatchGui.ResetOnSpawn = false
hatchGui.DisplayOrder = 20
hatchGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hatchGui.Parent = pgui

local RTIER = { Common = 0, Rare = 0, Epic = 1, Legendary = 2, Mythic = 3, Ultra = 4 }
local STAMP = { Legendary = "LEGEND!", Mythic = "MYTHIC!!", Ultra = "ULTRA!!!" }
local RNAME = { Common = "コモン", Rare = "レア", Epic = "エピック", Legendary = "レジェンド", Mythic = "ミシック", Ultra = "ウルトラ" }

hatchShow = function(rank: string, res)
	local mon = Monsters[res.id] or { n = res.id, r = "Common" }
	local rar = mon.r or "Common"
	local tier = RTIER[rar] or 0
	local eggTier = RANK_TIER[rank] or 0
	local glow = RANK_COL[rank] or Color3.new(1, 1, 1)
	local rcol = UI.RARITY[rar] or Color3.new(1, 1, 1)

	local bg = UI.frame({ BackgroundColor3 = Color3.fromRGB(8, 10, 20), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = hatchGui })
	UI.tween(bg, 0.3, { BackgroundTransparency = 0.15 })
	local scaleK = math.clamp(bg.AbsoluteSize.Y / 420, 0.6, 2)
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 400), Parent = bg })
	local sk = Instance.new("UIScale")
	sk.Scale = scaleK
	sk.Parent = stage

	-- 後ろの光
	local aura = UI.frame({ BackgroundColor3 = glow, BackgroundTransparency = 0.8, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(180, 180), Parent = stage })
	UI.corner(aura, 999)
	local auraIn = UI.tween(aura, 1.2, { Size = UDim2.fromOffset(210, 210), BackgroundTransparency = 0.7 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	auraIn.Completed:Connect(function() end)

	local egg = Sprite.new("Misc/egg_" .. rank)
	egg.Size = UDim2.fromOffset(112, 128)
	egg.AnchorPoint = Vector2.new(0.5, 0.5)
	egg.Position = UDim2.fromScale(0.5, 0.45)
	egg.ZIndex = 3
	egg.Parent = stage
	local hint = UI.text({ Text = "タップして割ろう！ 0/3", TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromScale(0, 0.78), Parent = stage })

	local cracks = {}
	local function addCrack(n: number)
		-- ギザギザのひび（3本の線をつなぐ）
		local y0 = 128 * (0.3 + n * 0.12)
		local pts = {}
		for i = 0, 5 do
			table.insert(pts, Vector2.new(12 + i * 17.6, y0 + (if i % 2 == 0 then -6 else 6)))
		end
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local mid = (a + b) / 2
			local d = b - a
			local ln = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 20, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(mid.X, mid.Y), Size = UDim2.fromOffset(d.Magnitude + 2, 3), Rotation = math.deg(math.atan2(d.Y, d.X)), ZIndex = 4, Parent = egg })
			local g = UI.frame({ BackgroundColor3 = glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 1), ZIndex = 5, Parent = ln })
			table.insert(cracks, ln)
			table.insert(cracks, g)
		end
	end

	local taps = 0
	local busy = false
	local tapBtn = Instance.new("TextButton")
	tapBtn.Text = ""
	tapBtn.BackgroundTransparency = 1
	tapBtn.Size = UDim2.fromScale(1, 1)
	tapBtn.ZIndex = 20
	tapBtn.Parent = bg

	local function flash(alpha: number, t: number, col: Color3?)
		local f = UI.frame({ BackgroundColor3 = col or Color3.new(1, 1, 1), BackgroundTransparency = 1 - alpha, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
		UI.tween(f, t, { BackgroundTransparency = 1 })
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
	local function shakeStage(amp: number, n: number)
		task.spawn(function()
			for i = 1, n do
				stage.Position = UDim2.new(0.5, math.random(-amp, amp), 0.5, math.random(-amp, amp))
				task.wait(0.03)
			end
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end)
	end

	local function reveal()
		hint.Visible = false
		-- 割れる：大きくなって白く光る
		UI.tween(egg, 0.25, { Size = UDim2.fromOffset(140, 160) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.25)
		flash(1, 0.6 + tier * 0.15)
		shakeStage(4 + tier * 3, 8 + tier * 4)
		egg:Destroy()
		-- 殻のかけら
		for i = 1, 10 + tier * 4 do
			local p = UI.frame({ BackgroundColor3 = glow, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(8, 8), Rotation = math.random(0, 90), ZIndex = 6, Parent = stage })
			local ang = math.random() * math.pi * 2
			local d = math.random(90, 170)
			UI.tween(p, 0.7, { Position = UDim2.new(0.5, math.cos(ang) * d, 0.45, math.sin(ang) * d), BackgroundTransparency = 1, Rotation = math.random(180, 540) })
			task.delay(0.75, function()
				p:Destroy()
			end)
		end
		-- 光の筋（レア度が高いほど多い）
		local rays = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(10, 10), ZIndex = 2, Parent = stage })
		local nr = 6 + tier * 3
		for i = 1, nr do
			local r = UI.frame({ BackgroundColor3 = if rar == "Ultra" then Color3.fromHSV(i / nr, 0.6, 1) else rcol, BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 10 + tier * 3), Rotation = i * 180 / nr, ZIndex = 2, Parent = rays })
			local gr = Instance.new("UIGradient")
			gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
			gr.Parent = r
		end
		task.spawn(function()
			while rays.Parent do
				rays.Rotation += 0.6 + tier * 0.3
				task.wait()
			end
		end)
		aura.BackgroundColor3 = rcol
		-- モンスター
		local m = Sprite.new("Mon/" .. res.id, false, res.shiny)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromScale(0.5, 0.45)
		m.Size = UDim2.fromOffset(10, 10)
		m.ZIndex = 5
		m.Parent = stage
		local big = if mon.boss then 200 else 144
		UI.tween(m, 0.5, { Size = UDim2.fromOffset(big, big) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.wait(0.35)
		local nm = UI.text({ Text = mon.n, TextSize = 26, TextColor3 = rcol, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.68), ZIndex = 8, Parent = stage })
		UI.pop(nm)
		local tags = RNAME[rar] or rar
		if res.shiny then
			tags ..= "　✨色違い！"
		end
		if res.new then
			tags ..= "　NEW!"
		end
		UI.text({ Text = tags, TextSize = 16, TextColor3 = UI.C.text, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromScale(0, 0.77), ZIndex = 8, Parent = stage })
		if STAMP[rar] then
			local st = UI.text({ Text = STAMP[rar], TextSize = 44, TextColor3 = rcol, Rotation = -12, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.05), ZIndex = 9, Parent = stage })
			local ss = Instance.new("UIScale")
			ss.Scale = 3
			ss.Parent = st
			UI.tween(ss, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			task.delay(0.3, function()
				shakeStage(6 + tier * 2, 10)
			end)
		end
		task.wait(0.6)
		local ok = UI.button({ Text = "やったね！", Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.86), BackgroundColor3 = UI.C.green, ZIndex = 30 }, function()
			bg:Destroy()
		end)
		ok.Parent = stage
		tapBtn:Destroy()
	end

	tapBtn.Activated:Connect(function()
		if busy or taps >= 3 then
			return
		end
		taps += 1
		hint.Text = "タップして割ろう！ " .. taps .. "/3"
		addCrack(taps)
		-- 揺れ
		busy = true
		task.spawn(function()
			for i = 1, 6 do
				egg.Rotation = (if i % 2 == 0 then -1 else 1) * (6 + taps * 3 + eggTier * 2) * (1 - i / 7)
				task.wait(0.035)
			end
			egg.Rotation = 0
			busy = false
		end)
		flash(0.15 + taps * 0.1, 0.25, glow)
		UI.tween(aura, 0.3, { Size = UDim2.fromOffset(200 + taps * 30, 200 + taps * 30), BackgroundTransparency = 0.75 - taps * 0.1 })
		if taps >= 3 then
			busy = true
			task.delay(0.3, reveal)
		end
	end)
end

--------------------------------------------------------------------------------
-- リザルト
R.Result.OnClientEvent:Connect(function(res)
	local _, body = openModal(if res.clear then "クリア！" else "おつかれさま", 420, 330)
	local y = 0
	local function line(txt: string, col: Color3?, size: number?)
		UI.text({ Text = txt, TextSize = size or 16, TextColor3 = col or UI.C.text, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, y), Parent = body })
		y += 26
	end
	line(res.dname .. "　進みぐあい " .. math.floor(res.prog * 100) .. "%", UI.C.sub, 14)
	line("🪙 +" .. res.coins .. "　　EXP +" .. res.exp, UI.C.gold, 18)
	line("与えたダメージ " .. math.floor(res.dmg or 0), UI.C.sub, 14)
	if #res.eggs > 0 then
		line("たまごをゲット！", UI.C.text, 16)
		local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, y), Parent = body })
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Horizontal
		lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
		lay.Padding = UDim.new(0, 10)
		lay.Parent = row
		for _, r in res.eggs do
			local img = Sprite.new("Misc/egg_" .. r)
			img.Size = UDim2.fromOffset(42, 48)
			img.Parent = row
			UI.pop(img)
		end
		y += 58
	else
		line("たまごは 60% 以上進むと出るよ", UI.C.sub, 13)
	end
	local b = UI.button({ Text = "街へ戻る", Size = UDim2.fromOffset(170, 44), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), BackgroundColor3 = UI.C.green }, function()
		closeModal()
		R.ReturnTown:FireServer()
	end)
	b.Parent = body
end)

--------------------------------------------------------------------------------
-- プロフィール
local function refreshProfile()
	if not profile then
		return
	end
	lvText.Text = "Lv " .. profile.lv
	expFill.Size = UDim2.fromScale(math.clamp(profile.exp / Bal.expNext(profile.lv), 0, 1), 1)
	coinText.Text = tostring(profile.coins)
	gemText.Text = tostring(profile.gems)
	saveNote.Text = if canSave then "" else "セーブ：オフ（Studio の API アクセスがオフ）"
	local ready = 0
	for _, e in profile.eggs do
		local l = eggLeft(e)
		if l and l <= 0 then
			ready += 1
		end
	end
	eggBadge.Visible = ready > 0
	eggBadge.Text = tostring(ready)
end

R.Profile.OnClientEvent:Connect(function(d, serverTime, cs)
	profile = d
	timeOffset = serverTime - os.time()
	canSave = cs
	refreshProfile()
end)

--------------------------------------------------------------------------------
-- 画面の切りかえ
local switching = false
local function setScene(sc: string)
	if scene == sc then
		return
	end
	scene = sc
	switching = true
	closeModal()
	clearActors()
	townHud.Visible = sc == "town"
	battleHud.Visible = sc == "battle"
	buildGround(sc)
	switching = false
end
townHud.Visible = false
battleHud.Visible = false

-- パーティのアイコン（バトル）
local partyIcons = {}
local function refreshParty(mo)
	local mine = {}
	for _, m in mo do
		if m.o == myId then
			table.insert(mine, m)
		end
	end
	for i, m in mine do
		local ic = partyIcons[i]
		if not ic or ic.k ~= m.k then
			if ic then
				ic.f:Destroy()
			end
			local f = UI.frame({ Size = UDim2.fromOffset(70, 44), Position = UDim2.fromOffset((i - 1) * 76, 0), BackgroundColor3 = UI.C.panel2, Parent = partyRow })
			UI.corner(f, 8)
			local img = Sprite.new("Mon/" .. m.k, false, m.s)
			img.Size = UDim2.fromOffset(32, 32)
			img.Position = UDim2.fromOffset(2, 2)
			img.Parent = f
			local _, fill = UI.bar(f, { Size = UDim2.fromOffset(32, 6), Position = UDim2.fromOffset(35, 30) }, UI.C.green)
			local lb = UI.text({ Text = "", TextSize = 11, Size = UDim2.fromOffset(34, 24), Position = UDim2.fromOffset(34, 2), Parent = f })
			ic = { f = f, k = m.k, fill = fill, lb = lb }
			partyIcons[i] = ic
		end
		ic.fill.Size = UDim2.fromScale(math.clamp(m.hp / m.mh, 0, 1), 1)
		ic.lb.Text = if m.dead then "💤" else ""
		ic.f.BackgroundTransparency = if m.dead then 0.6 else 0
	end
	for i = #mine + 1, #partyIcons do
		partyIcons[i].f:Destroy()
		partyIcons[i] = nil
	end
end

local function applyFx(list)
	for _, e in list do
		local kind, x, y, a, b = e[1], e[2], e[3], e[4], e[5]
		if kind == "dmg" then
			floatText(x, y, tostring(a) .. (if b then "!" else ""), if b then UI.C.gold else Color3.new(1, 1, 1), if b then 20 else 15)
		elseif kind == "hurt" then
			floatText(x, y, tostring(a), Color3.fromRGB(255, 110, 110), 14)
		elseif kind == "kill" then
			burst(x, y - 14, if a == 1 then UI.C.gold else Color3.new(1, 1, 1), if a == 1 then 120 else 30)
		elseif kind == "aoe" then
			burst(x, y, UI.C.red, a or 130)
		elseif kind == "wave" then
			if lastState and a > (lastState.waves or 5) - 1 then
				showBanner("BOSS!", UI.C.red)
			else
				showBanner("WAVE " .. tostring(a))
			end
		elseif kind == "revive" then
			burst(x, y - 20, UI.C.green, 40)
		elseif kind == "spawn" then
			burst(x, y - 10, Color3.fromRGB(180, 120, 255), 24)
		end
	end
end

local function syncActor(key: string, kind: string, sprite: string, x: number, y: number, opts)
	local a = actors[key]
	if not a then
		a = newActor(key, kind, sprite, opts.shiny, opts.name, opts.barCol)
		a.x, a.y = x, y
	end
	a.tx, a.ty = x, y
	a.seen = true
	if opts.hp and a.fill then
		a.fill.Size = UDim2.fromScale(math.clamp(opts.hp / math.max(1, opts.mh), 0, 1), 1)
	end
	if opts.f then
		setFlip(a, opts.f < 0)
	end
	a.img.ImageTransparency = if opts.dead then 0.65 else 0
	a.img.Rotation = if opts.down then -90 else 0
	return a
end

R.State.OnClientEvent:Connect(function(st)
	if switching then
		return
	end
	setScene(st.scene)
	lastState = st
	for _, a in actors do
		a.seen = false
	end
	if st.scene == "town" then
		for _, p in st.pl do
			syncActor("p" .. p.u, "player", "Misc/avatar", p.x, p.y, { name = p.n })
		end
	else
		for _, p in st.pl do
			syncActor("p" .. p.u, "player", "Misc/avatar", p.x, p.y, { name = p.n, hp = p.hp, mh = p.mh, barCol = UI.C.green, down = p.dn })
			if p.u == myId then
				hpLabel.Text = "HP " .. p.hp .. " / " .. p.mh
				hpFill.Size = UDim2.fromScale(math.clamp(p.hp / math.max(1, p.mh), 0, 1), 1)
				downText.Visible = p.dn == true
			end
		end
		for _, m in st.mo do
			syncActor("m" .. m.id, "mon", "Mon/" .. m.k, m.x, m.y, { hp = m.hp, mh = m.mh, barCol = Color3.fromRGB(110, 200, 255), f = m.f, dead = m.dead, shiny = m.s })
		end
		for _, e in st.en do
			syncActor("e" .. e.id, "enemy", "Mon/" .. e.k, e.x, e.y, { hp = e.hp, mh = e.mh, barCol = UI.C.red, f = e.f, shiny = e.s, name = if e.boss then (Monsters[e.k] and Monsters[e.k].n) else nil })
		end
		dunText.Text = st.dn or ""
		local wv = if st.wave >= (st.waves or 5) then "BOSS" else ("WAVE " .. st.wave .. "/" .. ((st.waves or 5) - 1))
		waveText.Text = wv .. "　⏱ " .. UI.fmtTime(st.t)
		refreshParty(st.mo)
		applyFx(st.fx or {})
	end
	for k, a in actors do
		if not a.seen then
			a.root:Destroy()
			actors[k] = nil
		end
	end
end)

--------------------------------------------------------------------------------
-- 入力：押したところへ歩く。敵の近くを押したらその敵を狙う
local holding: InputObject? = nil
local pointer = Vector2.zero
local lastSend = 0

local function toWorld(p: Vector2): Vector2
	local l = p - view.AbsolutePosition
	local mp = Vector2.new(map.Position.X.Offset, map.Position.Y.Offset)
	return (l - mp) / s
end

local function press(p: Vector2)
	local w = toWorld(p)
	if scene == "battle" and lastState then
		local best, bd = nil, 34
		for _, e in lastState.en do
			local d = (Vector2.new(e.x, e.y - 16) - w).Magnitude
			if d < bd then
				best, bd = e, d
			end
		end
		if best then
			R.Focus:FireServer(best.id)
			burst(best.x, best.y - 10, UI.C.gold, 26)
			return false
		end
	end
	R.Move:FireServer(w.X, w.Y)
	lastSend = os.clock()
	return true
end

hit.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		pointer = Vector2.new(input.Position.X, input.Position.Y)
		if press(pointer) then
			holding = input
		end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or (holding and input == holding) then
		pointer = Vector2.new(input.Position.X, input.Position.Y)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if holding and (input == holding or input.UserInputType == Enum.UserInputType.MouseButton1) then
		holding = nil
	end
end)

--------------------------------------------------------------------------------
-- 毎フレーム：なめらかに動かす・カメラ・タイマー
local eggTick = 0
RunService.RenderStepped:Connect(function(dt)
	local vs = view.AbsoluteSize
	if vs.Y < 10 then
		return
	end
	s = vs.Y / VIEW_H
	mapScale.Scale = s
	local k = 1 - math.exp(-12 * dt)
	local me = actors["p" .. myId]
	for _, a in actors do
		local dx, dy = a.tx - a.x, a.ty - a.y
		if math.abs(dx) > 200 or math.abs(dy) > 200 then
			a.x, a.y = a.tx, a.ty
		else
			a.x += dx * k
			a.y += dy * k
		end
		local mv = math.abs(dx) + math.abs(dy)
		a.moving = if mv > 1.5 then math.min(1, a.moving + dt * 6) else math.max(0, a.moving - dt * 6)
		if a.kind == "player" and math.abs(dx) > 1.5 then
			setFlip(a, dx < 0)
		end
		local bob = math.abs(math.sin(os.clock() * 12)) * 3 * a.moving
		a.img.Position = UDim2.fromOffset(0, -bob)
		a.root.Position = UDim2.fromOffset(a.x, a.y)
		a.root.ZIndex = 2000 + math.floor(a.y)
	end
	-- カメラ
	local b = BOUNDS[scene] or BOUNDS.town
	if me then
		cam = cam:Lerp(Vector2.new(me.x, me.y - 20), 1 - math.exp(-8 * dt))
	end
	local hw, hh = vs.X / s / 2, vs.Y / s / 2
	local cx = if (b.x1 - b.x0) <= hw * 2 then (b.x0 + b.x1) / 2 else math.clamp(cam.X, b.x0 + hw, b.x1 - hw)
	local cy = if (b.y1 - b.y0) <= hh * 2 then (b.y0 + b.y1) / 2 else math.clamp(cam.Y, b.y0 + hh, b.y1 - hh)
	map.Position = UDim2.fromOffset(math.floor(vs.X / 2 - cx * s), math.floor(vs.Y / 2 - cy * s))
	-- 押しっぱなしで歩き続ける
	if holding and os.clock() - lastSend > 0.12 then
		local w = toWorld(pointer)
		R.Move:FireServer(w.X, w.Y)
		lastSend = os.clock()
	end
	eggTick += dt
	if eggTick > 0.5 then
		eggTick = 0
		refreshEggRows()
		refreshProfile()
	end
end)

-- 先に絵を読む（固まりを減らす）
task.spawn(function()
	local names = { "Misc/avatar" }
	for _, r in Eggs.order do
		table.insert(names, "Misc/egg_" .. r)
	end
	Sprite.preload(names)
end)

print("[MTR] クライアント起動")
