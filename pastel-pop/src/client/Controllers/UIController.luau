--!strict
-- 画面：ロビー（部屋カード n/6・ステージ・状態）、待合室、試合中HUD、結果、ガチャ（確率表示つき）、
-- アイテム一覧（そうび）、せってい、お知らせ。
-- 1280×720 を基準に UIScale で拡大縮小（スマホでも同じ見た目）。
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local Img = require(Shared:WaitForChild("Img"))
local CostumeConfig = require(Shared:WaitForChild("Config"):WaitForChild("CostumeConfig"))
local Costume = require(Shared:WaitForChild("Costume"))

local player = Players.LocalPlayer

local COL = {
	pink = Color3.fromRGB(255, 120, 175),
	pinkL = Color3.fromRGB(255, 214, 232),
	lav = Color3.fromRGB(185, 150, 245),
	lavL = Color3.fromRGB(236, 226, 255),
	cream = Color3.fromRGB(255, 250, 252),
	ink = Color3.fromRGB(95, 40, 110),
	gold = Color3.fromRGB(255, 205, 70),
	mint = Color3.fromRGB(120, 220, 185),
	aqua = Color3.fromRGB(110, 205, 235),
	grey = Color3.fromRGB(200, 190, 205),
}

local ERR = {
	ROOM_FULL = "このおへやは いっぱいだよ",
	MATCH_ENDING = "もうすぐバトルが おわるので、つぎから参加してね",
	IN_MATCH = "バトル中は できないよ",
	INSUFFICIENT_FUNDS = "コインが たりないよ",
	NOT_HOST = "はじめられるのは ホストだけだよ",
	NEED_PLAYERS = "あと1人 そろったら はじめられるよ",
	NOT_READY = "まだ じゅんび中の子がいるよ",
	ROOM_TAKEN = "ほかの人が 先に募集したよ",
	NO_HOST = "かんばんの前で 募集してね",
	TOO_FAR = "かんばんの近くで えらんでね",
	ALREADY_IN_ROOM = "もう このおへやに いるよ",
	RATE_LIMITED = "ちょっと まってね",
	LOADING = "データを よみこみ中…",
	NOT_OWNED = "まだ もっていないよ",
	NETWORK = "つうしんエラー。もう一回ためしてね",
	BAD_INPUT = "うまく できなかったよ",
	SERVER_ERROR = "うまく できなかったよ",
}

local STAR_TXT = { Common = "★", Rare = "★★", Epic = "★★★", Legendary = "★★★★" }

local UI = {}
UI.__index = UI

---------------------------------------------------------------- 部品
local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(p: Instance, r: number?)
	new("UICorner", { CornerRadius = UDim.new(0, r or 18) }, p)
end

local function stroke(p: Instance, th: number?, col: Color3?): UIStroke
	return new("UIStroke", { Thickness = th or 4, Color = col or COL.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end

local function textStroke(p: Instance, th: number?, col: Color3?)
	new("UIStroke", { Thickness = th or 2, Color = col or COL.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, p)
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, ts: number, color: Color3?, outline: boolean?): TextLabel
	local l = new("TextLabel", {
		Size = size,
		Position = pos,
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.FredokaOne,
		TextSize = ts,
		TextColor3 = color or COL.ink,
		TextWrapped = true,
	}, parent)
	if outline then
		textStroke(l, 3)
	end
	return l
end

local function panel(parent: Instance, size: UDim2, pos: UDim2, bg: Color3?, anchor: Vector2?): Frame
	local f = new("Frame", { Size = size, Position = pos, BackgroundColor3 = bg or COL.cream, AnchorPoint = anchor or Vector2.zero }, parent)
	corner(f, 24)
	stroke(f, 5)
	return f
end

function UI:button(parent: Instance, text: string, size: UDim2, pos: UDim2, bg: Color3, onClick: () -> (), icon: string?): TextButton
	local b = new("TextButton", {
		Size = size,
		Position = pos,
		BackgroundColor3 = bg,
		Text = "",
		AutoButtonColor = true,
	}, parent)
	corner(b, 16)
	stroke(b, 4)
	local tx = 0
	if icon then
		local s = size.Y.Offset - 8
		new("ImageLabel", { Size = UDim2.fromOffset(s, s), Position = UDim2.fromOffset(6, 4), BackgroundTransparency = 1, Image = icon }, b)
		tx = s + 4
	end
	local l = label(b, text, UDim2.new(1, -tx - 8, 1, 0), UDim2.fromOffset(tx + 4, 0), math.min(26, size.Y.Offset * 0.5), Color3.new(1, 1, 1), true)
	l.Name = "Label"
	b.Activated:Connect(function()
		self.fx:play("click")
		onClick()
	end)
	return b
end

---------------------------------------------------------------- 本体
function UI.new(ctx: any)
	local self = setmetatable({}, UI)
	self.ctx = ctx
	self.net = ctx.net
	self.fx = ctx.fx
	self.state = ctx.state
	pcall(function()
		StarterGui:SetCore("ResetButtonCallback", false)
	end)
	local gui = new("ScreenGui", { Name = "MagicUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.gui = gui
	-- 1280×720 基準の箱
	local root = new("Frame", { Name = "Root", Size = UDim2.fromOffset(1280, 720), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, gui)
	self.root = root
	self.scale = new("UIScale", {}, root)
	local function rescale()
		local vp = workspace.CurrentCamera.ViewportSize
		local s = math.min(vp.X / 1280, vp.Y / 720)
		self.scale.Scale = math.clamp(s, 0.35, 2)
		root.Size = UDim2.fromOffset(vp.X / self.scale.Scale, vp.Y / self.scale.Scale)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	self.spinners = {}
	RunService.Heartbeat:Connect(function()
		self:_spinStep()
	end)
	self:_buildTop()
	self:_buildLobby()
	self:_buildRoom()
	self:_buildHud()
	self:_buildResults()
	self:_buildGacha()
	self:_buildGachaFx()
	self:_buildItems()
	self:_buildSettings()
	self:_buildProgress()
	self:_buildCostume()
	self:_buildLobbyExtras()
	self:_buildToast()
	self:showMode("lobby")
	return self
end

---------------------------------------------------------------- 上のバー（コイン・ボタン）
function UI:_buildTop()
	local top = new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 90), BackgroundTransparency = 1 }, self.root)
	self.top = top
	-- 左の列（Roblox のメニューボタンの 下に おく）
	local left = new("Frame", { Name = "Left", Size = UDim2.fromOffset(340, 270), BackgroundTransparency = 1 }, top)
	self.left = left
	local function place()
		local px = 0
		pcall(function()
			px = GuiService.TopbarInset.Max.Y
		end)
		if px <= 0 then
			px = GuiService:GetGuiInset().Y
		end
		px = math.max(px, 58)
		local s = self.scale and self.scale.Scale or 1
		left.Position = UDim2.fromOffset(0, math.max(0, px / s - 6))
	end
	pcall(function()
		GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
	end)
	self.scale:GetPropertyChangedSignal("Scale"):Connect(place)
	place()
	-- コイン
	local coin = panel(top, UDim2.fromOffset(200, 56), UDim2.new(1, -620, 0, 18), COL.cream)
	new("ImageLabel", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(-14, -4), BackgroundTransparency = 1, Image = Img.Coin }, coin)
	self.coinLabel = label(coin, "0", UDim2.new(1, -56, 1, 0), UDim2.fromOffset(50, 0), 32, COL.ink)
	self.coinLabel.TextXAlignment = Enum.TextXAlignment.Left
	self:button(top, "ガチャ", UDim2.fromOffset(130, 60), UDim2.new(1, -404, 0, 16), COL.pink, function()
		self:open("gacha")
	end, Img.Gacha)
	self:button(top, "アイテム", UDim2.fromOffset(150, 60), UDim2.new(1, -264, 0, 16), COL.lav, function()
		self:open("items")
	end, Img.Items)
	self:button(top, "", UDim2.fromOffset(60, 60), UDim2.new(1, -100, 0, 16), COL.mint, function()
		self:open("settings")
	end, Img.Settings)
end

function UI:setCoins(n: number)
	local old = tonumber(self.coinLabel.Text) or n
	self.coinLabel.Text = tostring(n)
	if n > old then
		self.fx:play("coin")
		local pop = label(self.coinLabel, "+" .. (n - old), UDim2.fromOffset(120, 30), UDim2.new(0, 0, 1, 4), 26, COL.gold, true)
		TweenService:Create(pop, TweenInfo.new(1.2), { Position = UDim2.new(0, 0, 1, 40), TextTransparency = 1 }):Play()
		task.delay(1.3, function()
			pop:Destroy()
		end)
	end
end

---------------------------------------------------------------- レベル・ミッション・ログインボーナス
function UI:_buildProgress()
	-- 左上：レベルと称号と けいけんち
	local lv = panel(self.left, UDim2.fromOffset(320, 66), UDim2.fromOffset(16, 14), COL.cream)
	self.lvPanel = lv
	local badge = new("Frame", { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(-10, -6), BackgroundColor3 = COL.pink }, lv)
	corner(badge, 37)
	stroke(badge, 4, Color3.new(1, 1, 1))
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 170, 210), Color3.fromRGB(255, 110, 170)) }, badge)
	local lvSmall = label(badge, "Lv", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 6), 18, Color3.new(1, 1, 1), true)
	lvSmall.TextYAlignment = Enum.TextYAlignment.Bottom
	self.lvNum = label(badge, "1", UDim2.new(1, -8, 0, 40), UDim2.fromOffset(4, 26), 34, Color3.new(1, 1, 1), true)
	self.lvNum.TextScaled = true
	self.lvTitle = label(lv, "みならい魔法少女", UDim2.new(1, -84, 0, 30), UDim2.fromOffset(72, 4), 22, COL.pink, false)
	self.lvTitle.TextScaled = true
	self.lvTitle.TextXAlignment = Enum.TextXAlignment.Left
	local bar = new("Frame", { Size = UDim2.new(1, -90, 0, 16), Position = UDim2.fromOffset(74, 38), BackgroundColor3 = COL.lavL }, lv)
	corner(bar, 8)
	self.xpFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COL.gold }, bar)
	corner(self.xpFill, 8)
	self.xpText = label(bar, "0 / 100", UDim2.fromScale(1, 1), UDim2.new(), 14, COL.ink)
	self.xpText.ZIndex = 3
	-- ミッションボタン
	local mb = self:button(self.left, "ミッション", UDim2.fromOffset(190, 52), UDim2.fromOffset(16, 92), COL.mint, function()
		self:open("missions")
	end, Img.Game.Mission)
	self.missionBtn = mb
	self:button(self.left, "きせかえ", UDim2.fromOffset(190, 52), UDim2.fromOffset(16, 152), COL.pink, function()
		self:open("costume")
	end)
	local dot = new("Frame", { Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -18, 0, -10), BackgroundColor3 = Color3.fromRGB(255, 90, 120), ZIndex = 5 }, mb)
	corner(dot, 15)
	stroke(dot, 3, Color3.new(1, 1, 1))
	self.missionDot = dot
	self.missionDotText = label(dot, "3", UDim2.fromScale(1, 1), UDim2.new(), 18, Color3.new(1, 1, 1))
	self.missionDotText.ZIndex = 6

	-- ミッションのパネル
	local f = panel(self.root, UDim2.fromOffset(600, 470), UDim2.fromScale(0.5, 0.53), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Missions"
	f.Visible = false
	self.missions = f
	label(f, "きょうの ミッション", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 34, COL.pink)
	new("ImageLabel", { Size = UDim2.fromOffset(64, 64), Position = UDim2.new(0.5, -200, 0, 2), BackgroundTransparency = 1, Image = Img.Game.Mission }, f)
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.lav, function()
		f.Visible = false
	end)
	self.missionRows = {}
	for i = 1, 3 do
		local row = new("Frame", { Size = UDim2.new(1, -40, 0, 96), Position = UDim2.fromOffset(20, 70 + (i - 1) * 106), BackgroundColor3 = Color3.new(1, 1, 1) }, f)
		corner(row, 22)
		stroke(row, 4, COL.lavL)
		local t = label(row, "", UDim2.new(1, -170, 0, 40), UDim2.fromOffset(18, 8), 24, COL.ink)
		t.TextScaled = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		local pb = new("Frame", { Size = UDim2.new(1, -190, 0, 22), Position = UDim2.fromOffset(18, 58), BackgroundColor3 = COL.lavL }, row)
		corner(pb, 11)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COL.pink }, pb)
		corner(fill, 11)
		local pt = label(pb, "", UDim2.fromScale(1, 1), UDim2.new(), 16, COL.ink)
		pt.ZIndex = 3
		local rw = new("Frame", { Size = UDim2.fromOffset(140, 70), Position = UDim2.new(1, -154, 0, 13), BackgroundColor3 = Color3.fromRGB(255, 246, 210) }, row)
		corner(rw, 20)
		stroke(rw, 3, COL.gold)
		new("ImageLabel", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(6, 12), BackgroundTransparency = 1, Image = Img.Coin }, rw)
		local rt = label(rw, "", UDim2.new(1, -56, 1, 0), UDim2.fromOffset(52, 0), 26, COL.ink)
		rt.TextScaled = true
		self.missionRows[i] = { row = row, text = t, fill = fill, prog = pt, reward = rt, rewardBox = rw }
	end
	local note = label(f, "ミッションは まいにち 0時に かわるよ。おわったら すぐ コインが もらえる！", UDim2.new(1, -40, 0, 30), UDim2.new(0, 20, 1, -54), 18, COL.lav)
	note.TextScaled = true
	-- ログインボーナス
	local lg = panel(self.root, UDim2.fromOffset(760, 380), UDim2.fromScale(0.5, 0.52), COL.cream, Vector2.new(0.5, 0.5))
	lg.Name = "Login"
	lg.Visible = false
	lg.ZIndex = 30
	self.login = lg
	self.loginTitle = label(lg, "ログインボーナス", UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 12), 40, COL.pink, true)
	new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0.5, -230, 0, 4), BackgroundTransparency = 1, Image = Img.Game.Gift }, lg)
	self.loginCells = {}
	for i = 1, 7 do
		local big = i == 7
		local cell = new("Frame", { Size = UDim2.fromOffset(big and 120 or 88, big and 150 or 130), Position = UDim2.fromOffset(20 + (i - 1) * 100, big and 82 or 92), BackgroundColor3 = Color3.new(1, 1, 1) }, lg)
		corner(cell, 18)
		local st = stroke(cell, 4, COL.lavL)
		local dl = label(cell, ("%dにちめ"):format(i), UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 6), 18, COL.lav)
		dl.TextScaled = true
		new("ImageLabel", { Size = UDim2.fromOffset(big and 64 or 48, big and 64 or 48), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), BackgroundTransparency = 1, Image = big and Img.Game.Gift or Img.Coin }, cell)
		local cl = label(cell, "", UDim2.new(1, -8, 0, 30), UDim2.new(0, 4, 1, -38), 22, COL.ink)
		cl.TextScaled = true
		local check = label(cell, "✔", UDim2.fromScale(1, 1), UDim2.new(), 64, COL.pink, true)
		check.Visible = false
		check.ZIndex = 5
		self.loginCells[i] = { cell = cell, stroke = st, coins = cl, check = check }
	end
	self.loginMsg = label(lg, "", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 250), 26, COL.ink)
	self.loginMsg.TextScaled = true
	local ok = self:button(lg, "うけとる！", UDim2.fromOffset(260, 64), UDim2.new(0.5, -130, 1, -84), COL.pink, function()
		lg.Visible = false
	end)
	ok.ZIndex = 31
	for _, d in lg:GetDescendants() do
		if d:IsA("GuiObject") and d.ZIndex < 30 then
			d.ZIndex = 30 + d.ZIndex
		end
	end
end

function UI:setProgress(pg: any)
	if typeof(pg) ~= "table" then
		return
	end
	self.lvNum.Text = tostring(pg.level or 1)
	self.lvTitle.Text = pg.title or ""
	local need = math.max(1, pg.need or 100)
	self.xpFill.Size = UDim2.fromScale(math.clamp((pg.xp or 0) / need, 0, 1), 1)
	self.xpText.Text = ("%d / %d"):format(pg.xp or 0, need)
	local left = 0
	for i, r in self.missionRows do
		local m = pg.missions and pg.missions[i]
		r.row.Visible = m ~= nil
		if m then
			r.text.Text = (m.done and "✅ " or "") .. m.text
			r.fill.Size = UDim2.fromScale(math.clamp(m.prog / math.max(1, m.goal), 0, 1), 1)
			r.fill.BackgroundColor3 = m.done and COL.mint or COL.pink
			r.prog.Text = m.done and "クリア！" or ("%d / %d"):format(m.prog, m.goal)
			r.reward.Text = m.done and "もらった" or ("+%d"):format(m.coins)
			r.rewardBox.BackgroundTransparency = m.done and 0.5 or 0
			if not m.done then
				left += 1
			end
		end
	end
	self.missionDot.Visible = left > 0
	self.missionDotText.Text = tostring(left)
end

function UI:showLogin(day: number, coins: number, rewards: { number })
	for i, c in self.loginCells do
		c.coins.Text = ("+%d"):format(rewards[i] or 0)
		c.check.Visible = i < day
		c.cell.BackgroundColor3 = i == day and COL.pinkL or (i < day and Color3.fromRGB(240, 236, 245) or Color3.new(1, 1, 1))
		c.stroke.Color = i == day and COL.pink or COL.lavL
		c.stroke.Thickness = i == day and 6 or 4
	end
	self.loginMsg.Text = day == 7 and ("7にちめ！ とくべつ +%d コイン（ガチャ1回ぶん）"):format(coins) or ("%dにちめ！ +%d コイン　あしたも きてね"):format(day, coins)
	self.login.Visible = true
	local sc = self.login:FindFirstChildOfClass("UIScale") or new("UIScale", {}, self.login)
	sc.Scale = 0.3
	TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	self.fx:play("fanfare")
	-- 今日のマスが ぴょこぴょこ
	local cell = self.loginCells[day] and self.loginCells[day].cell
	if cell then
		task.spawn(function()
			local t0 = os.clock()
			while self.login.Visible do
				cell.Rotation = math.sin((os.clock() - t0) * 6) * 4
				task.wait(1 / 30)
			end
			cell.Rotation = 0
		end)
	end
end

function UI:levelUp(level: number, title: string, newTitle: boolean)
	local f = new("Frame", { Size = UDim2.fromOffset(560, newTitle and 180 or 140), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), BackgroundColor3 = COL.gold, ZIndex = 40 }, self.root)
	corner(f, 40)
	stroke(f, 6, Color3.new(1, 1, 1))
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 225, 120), Color3.fromRGB(255, 160, 90)) }, f)
	local l1 = label(f, ("レベルアップ！ Lv.%d"):format(level), UDim2.new(1, -130, 0, 70), UDim2.fromOffset(115, 14), 52, Color3.new(1, 1, 1), true)
	local lvIcon = new("ImageLabel", { Size = UDim2.fromOffset(110, 110), Position = UDim2.fromOffset(4, -14), BackgroundTransparency = 1, Image = Img.Game.Level, ZIndex = 41 }, f)
	local _ = lvIcon
	l1.TextScaled = true
	l1.ZIndex = 41
	local l2 = label(f, newTitle and ("あたらしい称号「%s」！"):format(title) or "ボーナス +50 コイン", UDim2.new(1, -30, 0, 40), UDim2.fromOffset(15, 90), 30, Color3.new(1, 1, 1), true)
	l2.TextScaled = true
	l2.ZIndex = 41
	if newTitle then
		local l3 = label(f, "ボーナス +50 コイン", UDim2.new(1, -30, 0, 30), UDim2.fromOffset(15, 134), 22, Color3.new(1, 1, 1), true)
		l3.ZIndex = 41
	end
	local sc = new("UIScale", { Scale = 0.2 }, f)
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	self.fx:play("win")
	task.delay(3, function()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
end

---------------------------------------------------------------- きせかえ
local function fitCam(vp: ViewportFrame, m: Model, fov: number?): (CFrame)
	local bcf, bsz = m:GetBoundingBox()
	local r = math.max(bsz.Y * 0.5, math.sqrt(bsz.X * bsz.X + bsz.Z * bsz.Z) * 0.5) * 1.15
	local f = fov or 30
	local cam = new("Camera", { FieldOfView = f }, vp)
	vp.CurrentCamera = cam
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, r / math.tan(math.rad(f / 2))), Vector3.zero)
	return CFrame.new(-bcf.Position)
end

-- きせかえ 1つを 3D で くるくる（見えない 頭と体に つけて 見せる）
function UI:costume3d(parent: Instance, id: string, size: UDim2, pos: UDim2): ViewportFrame
	local vp = new("ViewportFrame", { Size = size, Position = pos, BackgroundTransparency = 1, Ambient = Color3.fromRGB(220, 210, 230), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.6, -1, -0.8) }, parent)
	local dummy = Instance.new("Model")
	local head = new("Part", { Name = "Head", Size = Vector3.new(1.2, 1.2, 1.2), CFrame = CFrame.new(0, 1.5, 0), Transparency = 1, Anchored = true }, dummy)
	new("Part", { Name = "UpperTorso", Size = Vector3.new(2, 1.6, 1), CFrame = CFrame.new(0, 0, 0), Transparency = 1, Anchored = true }, dummy)
	local cm = Costume.attach(dummy, id)
	if not cm then
		return vp
	end
	-- 見本は 頭と体を ぬいて アイテムだけ
	cm.Parent = nil
	dummy:Destroy()
	local _ = head
	cm.WorldPivot = CFrame.new()
	cm.Parent = vp
	local off = fitCam(vp, cm)
	local spin = { vp = vp, m = cm, base = CFrame.Angles(math.rad(10), 0, 0), off = off, speed = 0.9, t0 = math.random() * 6 }
	cm:PivotTo(spin.base * off)
	table.insert(self.spinners, spin)
	return vp
end

-- じぶんの すがたを 3D で（きせかえの 見本）
function UI:_refreshMirror()
	local box = self.mirror
	for _, c in box:GetChildren() do
		if c:IsA("ViewportFrame") then
			c:Destroy()
		end
	end
	local char = player.Character
	if not char then
		return
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, clone = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not clone then
		return
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	-- ためしに きてみる（買うまえの 見本）
	if self.tryId then
		local m = Costume.attach(clone, self.tryId)
		if m then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
		end
	end
	local hum = clone:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(220, 210, 230), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.5, -1, -0.7) }, box)
	local root = clone:FindFirstChild("HumanoidRootPart") :: BasePart?
	clone.WorldPivot = root and root.CFrame or clone:GetPivot()
	clone:PivotTo(CFrame.new())
	clone.Parent = vp
	local off = fitCam(vp, clone, 28)
	local spin = { vp = vp, m = clone, base = CFrame.new(), off = off, speed = 0.7, t0 = 2.6 }
	clone:PivotTo(off)
	table.insert(self.spinners, spin)
end

function UI:_buildCostume()
	local f = panel(self.root, UDim2.fromOffset(980, 560), UDim2.fromScale(0.5, 0.54), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Costume"
	f.Visible = false
	self.costume = f
	label(f, "👗 きせかえ", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 36, COL.pink)
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.lav, function()
		f.Visible = false
	end)
	-- 左：じぶんの すがた
	local mirror = new("Frame", { Size = UDim2.fromOffset(260, 440), Position = UDim2.fromOffset(20, 76), BackgroundColor3 = COL.pinkL }, f)
	corner(mirror, 26)
	stroke(mirror, 4, COL.pink)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 236, 246), Color3.fromRGB(236, 222, 255)) }, mirror)
	self.mirror = mirror
	local note = label(f, "見た目だけ！ つよさは かわらないよ", UDim2.fromOffset(260, 24), UDim2.fromOffset(20, 522), 16, COL.lav)
	note.TextScaled = true
	-- 右：アイテム 5×2（季節げんていは その季節だけ ならぶ）
	self.costumeCards = {}
	local season = GameConfig.season()
	local shown = {}
	for _, def in CostumeConfig.List do
		if not def.Season or (season and season.Id == def.Season) then
			table.insert(shown, def)
		end
	end
	self.costumeShown = shown
	for i, def in shown do
		local col = (i - 1) % 5
		local row = (i - 1) // 5
		local card = new("Frame", { Size = UDim2.fromOffset(126, 214), Position = UDim2.fromOffset(300 + col * 132, 76 + row * 224), BackgroundColor3 = Color3.new(1, 1, 1) }, f)
		corner(card, 20)
		local st = stroke(card, 4, COL.lavL)
		local slot = label(card, CostumeConfig.SlotName[def.Slot] or "", UDim2.fromOffset(64, 22), UDim2.fromOffset(8, 6), 15, COL.lav)
		slot.TextXAlignment = Enum.TextXAlignment.Left
		if def.Season then
			local lim = new("Frame", { Size = UDim2.fromOffset(84, 24), Position = UDim2.new(1, -78, 0, -8), BackgroundColor3 = Color3.fromRGB(120, 190, 255), ZIndex = 3 }, card)
			corner(lim, 12)
			local lt = label(lim, "❄ きかんげんてい", UDim2.fromScale(1, 1), UDim2.new(), 13, Color3.new(1, 1, 1))
			lt.TextScaled = true
			lt.ZIndex = 4
		end
		local icon = Img.Costume and Img.Costume[def.Id]
		if icon then
			new("ImageLabel", { Size = UDim2.fromOffset(100, 100), Position = UDim2.fromOffset(13, 26), BackgroundTransparency = 1, Image = icon, ScaleType = Enum.ScaleType.Fit }, card)
		else
			self:costume3d(card, def.Id, UDim2.fromOffset(110, 110), UDim2.fromOffset(8, 22))
		end
		local nm = label(card, def.Name, UDim2.new(1, -10, 0, 28), UDim2.fromOffset(5, 134), 20, COL.ink)
		nm.TextScaled = true
		local btn = self:button(card, "", UDim2.new(1, -12, 0, 42), UDim2.fromOffset(6, 164), COL.pink, function()
			self:_costumeClick(def.Id)
		end)
		-- 絵を タップで ためしに きる
		local tap = new("TextButton", { Size = UDim2.new(1, 0, 0, 160), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, card)
		tap.Activated:Connect(function()
			self:_tryCostume(def.Id)
		end)
		self.costumeCards[def.Id] = { card = card, stroke = st, btn = btn }
	end
	self.costumeHint = label(f, "", UDim2.fromOffset(660, 30), UDim2.fromOffset(300, 522), 18, COL.ink)
	self.costumeHint.TextScaled = true
end

function UI:refreshCostume()
	local p = self.state.profile or {}
	local owned = p.OwnedCostumes or {}
	local wearing = p.Wearing or {}
	local lv = self.state.progress and self.state.progress.level or 1
	for _, def in self.costumeShown do
		local c = self.costumeCards[def.Id]
		local lab = c.btn:FindFirstChild("Label") :: TextLabel
		local on = wearing[def.Slot] == def.Id
		local trying = self.tryId == def.Id
		c.stroke.Color = trying and Color3.fromRGB(120, 190, 255) or (on and COL.gold or COL.lavL)
		c.stroke.Thickness = (on or trying) and 7 or 4
		c.card.BackgroundColor3 = on and Color3.fromRGB(255, 246, 214) or Color3.new(1, 1, 1)
		if owned[def.Id] then
			lab.Text = on and "はずす" or "きる ♡"
			c.btn.BackgroundColor3 = on and COL.lav or COL.pink
		elseif lv < def.ReqLevel then
			lab.Text = ("🔒 Lv%d から"):format(def.ReqLevel)
			c.btn.BackgroundColor3 = Color3.fromRGB(190, 180, 200)
		elseif def.Price == 0 then
			lab.Text = "🎁 もらう！"
			c.btn.BackgroundColor3 = COL.mint
		else
			lab.Text = ("🪙 %d"):format(def.Price)
			c.btn.BackgroundColor3 = (p.Coins or 0) >= def.Price and COL.gold or Color3.fromRGB(200, 190, 205)
		end
	end
end

function UI:_tryCostume(id: string)
	local def = CostumeConfig.get(id)
	if not def then
		return
	end
	if self.tryId == id then
		self.tryId = nil
		self.costumeHint.Text = "ためしぎを やめたよ"
	else
		self.tryId = id
		self.costumeHint.Text = ("「%s」を ためしぎ ちゅう ♡"):format(def.Name)
	end
	self.fx:play("equip")
	self:refreshCostume()
	self:_refreshMirror()
end

function UI:_costumeClick(id: string)
	local def = CostumeConfig.get(id)
	if not def then
		return
	end
	local p = self.state.profile or {}
	local owned = p.OwnedCostumes or {}
	local wearing = p.Wearing or {}
	local act = owned[id] and (wearing[def.Slot] == id and "off" or "wear") or "buy"
	task.spawn(function()
		local r = self.net:invoke("CostumeAct", act, id)
		if r.ok then
			p.OwnedCostumes = r.OwnedCostumes
			p.Wearing = r.Wearing
			self.tryId = nil
			if act == "buy" then
				self.fx:play("newitem")
				self.costumeHint.Text = ("「%s」を ゲット！ さっそく きてみたよ"):format(def.Name)
			else
				self.fx:play("equip")
				self.costumeHint.Text = act == "wear" and ("「%s」を きたよ！"):format(def.Name) or "はずしたよ"
			end
			self:refreshCostume()
			task.wait(0.35)
			self:_refreshMirror()
		else
			local msg = ({ INSUFFICIENT_FUNDS = "コインが たりないよ", LEVEL = ("Lv%d に なったら もらえるよ"):format(def.ReqLevel), IN_MATCH = "バトル中は きがえられないよ", SEASON = "いまは 買えない きせつの アイテムだよ" })[r.err or ""]
			self.costumeHint.Text = msg or "いまは できないみたい"
			self.fx:play("notice")
		end
	end)
end

---------------------------------------------------------------- フォト・キラキラパス・ロビーの文字
function UI:_buildLobbyExtras()
	-- 📸 ボタン（フォトスポットの上で 出る）
	self.photoBtn = self:button(self.root, "📸 しゃしん を とる", UDim2.fromOffset(300, 70), UDim2.new(0.5, -150, 1, -170), COL.pink, function()
		if self.onPhoto then
			self.onPhoto()
		end
	end)
	self.photoBtn.Visible = false
	-- しゃしん中の わく
	local pf = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 50 }, self.root)
	self.photoFrame = pf
	stroke(pf, 16, Color3.new(1, 1, 1))
	self.photoNum = label(pf, "", UDim2.fromOffset(200, 200), UDim2.new(0.5, -100, 0.5, -100), 150, Color3.new(1, 1, 1), true)
	self.photoNum.ZIndex = 51
	local hint = label(pf, "にっこり！ ポーズ！", UDim2.fromOffset(400, 50), UDim2.new(0.5, -200, 0, 40), 36, Color3.new(1, 1, 1), true)
	hint.ZIndex = 51
	self.flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 60 }, self.root)

	-- 💎 キラキラパス
	self.passBtn = self:button(self.left, "💎 キラキラパス", UDim2.fromOffset(190, 52), UDim2.fromOffset(16, 212), Color3.fromRGB(190, 150, 255), function()
		self:open("pass")
	end)
	local f = panel(self.root, UDim2.fromOffset(640, 470), UDim2.fromScale(0.5, 0.53), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Pass"
	f.Visible = false
	self.pass = f
	label(f, "💎 キラキラパス", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 36, Color3.fromRGB(150, 110, 230))
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.lav, function()
		f.Visible = false
	end)
	local perks = label(f, "✨ ロビーで キラキラの オーラが でるよ（色が えらべる）\n🌈 あたまの上の 名前が にじいろに！\n💖 見た目だけ。つよさは かわらないよ", UDim2.new(1, -60, 0, 120), UDim2.fromOffset(30, 70), 22, COL.ink)
	perks.TextWrapped = true
	perks.TextXAlignment = Enum.TextXAlignment.Left
	perks.TextYAlignment = Enum.TextYAlignment.Top
	self.passBuy = self:button(f, "Robux で かう", UDim2.fromOffset(300, 66), UDim2.new(0.5, -150, 0, 200), COL.gold, function()
		local id = GameConfig.Passes.Kirakira
		if id and id > 0 then
			pcall(function()
				game:GetService("MarketplaceService"):PromptGamePassPurchase(player, id)
			end)
		end
	end)
	self.passNote = label(f, "", UDim2.new(1, -40, 0, 30), UDim2.fromOffset(20, 274), 18, COL.lav)
	-- オーラの色
	self.kiraBtns = {}
	local cl = label(f, "オーラの いろ", UDim2.fromOffset(200, 30), UDim2.fromOffset(30, 310), 22, COL.ink)
	cl.TextXAlignment = Enum.TextXAlignment.Left
	for i, k in GameConfig.KiraColors do
		local b = self:button(f, k.Name, UDim2.fromOffset(92, 52), UDim2.fromOffset(24 + (i - 1) * 100, 348), k.Rainbow and Color3.fromRGB(255, 170, 120) or k.Color, function()
			if not self.passOwned then
				return
			end
			task.spawn(function()
				local r = self.net:invoke("UpdateSettings", { KiraColor = i })
				if r.ok and self.state.profile then
					self.state.profile.Settings = r.Settings
					self:refreshPass()
					self.fx:play("equip")
				end
			end)
		end)
		self.kiraBtns[i] = b
	end
end

function UI:setPasses(owned: any)
	self.passOwned = owned and owned.Kirakira == true
	if self.pass and self.pass.Visible then
		self:refreshPass()
	end
end

function UI:refreshPass()
	local id = GameConfig.Passes.Kirakira
	local lab = self.passBuy:FindFirstChild("Label") :: TextLabel
	local sel = self.state.profile and self.state.profile.Settings and self.state.profile.Settings.KiraColor or 1
	if self.passOwned then
		lab.Text = "もってるよ ♡"
		self.passBuy.BackgroundColor3 = COL.mint
		self.passNote.Text = "したの ボタンで オーラの色を かえられるよ"
	elseif id and id > 0 then
		local pr = GameConfig.PassPrices and GameConfig.PassPrices.Kirakira
		lab.Text = pr and ("\u{E002} %d で かう"):format(pr) or "Robux で かう"
		self.passBuy.BackgroundColor3 = COL.gold
		self.passNote.Text = "いちど 買うと ずっと つかえるよ"
	else
		lab.Text = "じゅんびちゅう"
		self.passBuy.BackgroundColor3 = Color3.fromRGB(200, 190, 205)
		self.passNote.Text = "もうすぐ 買えるように なるよ"
	end
	for i, b in self.kiraBtns do
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = (self.passOwned and i == sel) and 7 or 4
			st.Color = (self.passOwned and i == sel) and COL.ink or Color3.fromRGB(110, 70, 120)
		end
		b.BackgroundTransparency = self.passOwned and 0 or 0.5
	end
end

function UI:setPhotoButton(on: boolean)
	self.photoBtn.Visible = on and self.mode ~= "match"
end

function UI:photoMode(on: boolean)
	self.photoFrame.Visible = on
	self.top.Visible = not on and self.mode ~= "match"
	self.photoBtn.Visible = false
	self.stampBtn.Visible = not on
	self:_lobbyVis(not on and self.mode ~= "match" and self.state.myRoom == nil)
end

function UI:photoCount(t: string)
	self.photoNum.Text = t
	if t ~= "" then
		local sc = self.photoNum:FindFirstChildOfClass("UIScale") or new("UIScale", {}, self.photoNum)
		sc.Scale = 1.6
		TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

function UI:hideAll(on: boolean)
	self.gui.Enabled = not on
end

function UI:photoFlash()
	self.flash.BackgroundTransparency = 0
	TweenService:Create(self.flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
end

-- 画面の まん中に ふわっと 文字
function UI:floatText(text: string, color: Color3?)
	local l = label(self.root, text, UDim2.fromOffset(300, 50), UDim2.new(0.5, -150, 0.5, -120), 40, color or COL.pink, true)
	l.ZIndex = 30
	TweenService:Create(l, TweenInfo.new(0.9), { Position = UDim2.new(0.5, -150, 0.5, -190), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		l:Destroy()
	end)
end

---------------------------------------------------------------- ロビー（かんばんの前で募集・参加）
function UI:_buildLobby()
	-- 画面を広く使うため、ロビーでは小さなヒントだけ出す
	local lobby = new("Frame", { Name = "Lobby", Size = UDim2.fromOffset(620, 54), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), BackgroundColor3 = COL.cream, BackgroundTransparency = 0.1 }, self.root)
	corner(lobby, 27)
	stroke(lobby, 4)
	self.lobby = lobby
	new("ImageLabel", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(-8, -10), BackgroundTransparency = 1, Image = Img.Room.Gate }, lobby)
	local t = label(lobby, "おへやのかんばんの前で ボタンをおしてね", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(64, 0), 24, COL.ink)
	t.TextScaled = true
	self:_buildHost()
end

function UI:_lobbyVis(show: boolean)
	self.lobby.Visible = show
	if not show then
		self.host.Visible = false
	end
end

function UI:refreshRooms(list: { any })
	self.state.rooms = list
	-- 開いている募集画面のゲートがうまったら閉じる
	if self.host.Visible and self.hostRoomId then
		for _, r in list do
			if r.Id == self.hostRoomId and r.State ~= "Empty" then
				self.host.Visible = false
				self:toast("ほかの人が 先に募集したよ")
			end
		end
	end
	self:refreshMyRoom(self.state.myRoom)
end

-- 親：ステージと人数をえらんで募集
function UI:_buildHost()
	local f = panel(self.root, UDim2.fromOffset(760, 450), UDim2.fromScale(0.5, 0.52), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Host"
	f.ZIndex = 5
	self.host = f
	label(f, "🎀 おへやを つくろう", UDim2.new(1, -24, 0, 44), UDim2.fromOffset(12, 10), 32, COL.pink, false)
	label(f, "ステージを えらんでね", UDim2.new(1, -24, 0, 28), UDim2.fromOffset(12, 56), 22, COL.ink)
	self.hostStage = 1
	self.hostMax = GameConfig.MaxPlayers
	self.stageBtns = {}
	for i, st in StageConfig.List do
		local b = new("TextButton", { Size = UDim2.fromOffset(230, 180), Position = UDim2.fromOffset(18 + (i - 1) * 246, 90), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true }, f)
		corner(b, 16)
		local sk = stroke(b, 4)
		local img = new("ImageLabel", { Size = UDim2.new(1, -12, 0, 124), Position = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = Img.Stage[st.StageId] or "" }, b)
		corner(img, 12)
		local n = label(b, st.Emoji .. " " .. st.Name, UDim2.new(1, -12, 0, 40), UDim2.fromOffset(6, 134), 20, COL.ink)
		n.TextScaled = true
		b.MouseButton1Click:Connect(function()
			self.fx:play("click")
			self.hostStage = i
			self:_refreshHost()
		end)
		self.stageBtns[i] = { btn = b, stroke = sk }
	end
	-- あそびかた（チーム／サバイバル）
	self.hostMode = GameConfig.DefaultMode
	self.modeBtns = {}
	for i, id in { "Teams", "Survival" } do
		local md = GameConfig.Modes[id]
		local b = self:button(f, md.Name, UDim2.fromOffset(150, 50), UDim2.fromOffset(436 + (i - 1) * 158, 284), COL.lav, function()
			self.hostMode = id
			self:_refreshHost()
		end, Img.Mode[id])
		self.modeBtns[id] = b
	end
	self.hostModeDesc = label(f, "", UDim2.fromOffset(310, 22), UDim2.fromOffset(436, 334), 16, COL.lav)
	self.hostModeDesc.TextScaled = true
	new("ImageLabel", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(14, 282), BackgroundTransparency = 1, Image = Img.Room.Person }, f)
	label(f, "あそぶ人数", UDim2.fromOffset(120, 40), UDim2.fromOffset(62, 288), 24, COL.ink)
	self:button(f, "−", UDim2.fromOffset(56, 50), UDim2.fromOffset(180, 284), COL.lav, function()
		self.hostMax = math.max(GameConfig.MinPlayers, self.hostMax - 1)
		self:_refreshHost()
	end)
	self.hostMaxL = label(f, "", UDim2.fromOffset(120, 50), UDim2.fromOffset(240, 284), 30, COL.pink)
	self:button(f, "+", UDim2.fromOffset(56, 50), UDim2.fromOffset(364, 284), COL.lav, function()
		self.hostMax = math.min(GameConfig.MaxPlayers, self.hostMax + 1)
		self:_refreshHost()
	end)
	self:button(f, "募集する！", UDim2.fromOffset(300, 64), UDim2.fromOffset(18, 370), COL.pink, function()
		local r = self.net:invoke("CreateRoom", self.hostRoomId, self.hostStage, self.hostMax, self.hostMode)
		if r.ok then
			self.host.Visible = false
		else
			self:toast(ERR[r.err] or "つくれなかったよ")
		end
	end, Img.Room.Megaphone)
	self:button(f, "やめる", UDim2.fromOffset(180, 64), UDim2.new(1, -198, 0, 370), COL.grey, function()
		self.host.Visible = false
	end)
	f.Visible = false
end

function UI:_refreshHost()
	for i, sb in self.stageBtns do
		local on = i == self.hostStage
		sb.stroke.Color = on and COL.pink or COL.ink
		sb.stroke.Thickness = on and 8 or 4
		sb.btn.BackgroundColor3 = on and COL.pinkL or Color3.new(1, 1, 1)
	end
	self.hostMaxL.Text = ("%d 人"):format(self.hostMax)
	for id, b in self.modeBtns do
		local on = id == self.hostMode
		b.BackgroundColor3 = on and COL.pink or Color3.fromRGB(205, 195, 215)
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = on and 6 or 3
		end
	end
	local md = GameConfig.Modes[self.hostMode]
	self.hostModeDesc.Text = (md and md.Desc or "") .. "（たりない分は NPC が 入るよ）"
end

function UI:openHost(roomId: number)
	if self.mode ~= "lobby" or self.state.myRoom then
		return
	end
	self.hostRoomId = roomId
	self.gacha.Visible = false
	if self.fx.curBgm == "gacha" then
		self.fx:playBgm("lobby")
	end
	self.items.Visible = false
	self.settings.Visible = false
	self:_refreshHost()
	self.host.Visible = true
end

---------------------------------------------------------------- 待合室（親：スタート／子：じゅんびOK）
-- 子どもが見てもわかるように：大きな手順（①あつまる ②じゅんび ③スタート）、顔つきの席、いまやることを1行で
local function headshot(userId: number): string
	if userId < 0 then
		return Img.Npc -- NPC
	end
	return ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(userId)
end

function UI:_buildRoom()
	local f = panel(self.root, UDim2.fromOffset(600, 520), UDim2.new(1, -16, 0.5, 34), COL.cream, Vector2.new(1, 0.5))
	f.Name = "Room"
	self.roomPanel = f
	-- 上：ステージの絵＋名前
	local ban = new("ImageLabel", { Size = UDim2.new(1, -20, 0, 78), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop }, f)
	corner(ban, 16)
	self.roomBanner = ban
	self.roomTitle = label(ban, "", UDim2.new(1, -20, 0, 44), UDim2.new(0, 10, 0.5, -22), 30, Color3.new(1, 1, 1), true)
	self.roomTitle.TextScaled = true
	-- 手順（3つ）
	self.steps = {}
	local stepDefs = { { Img.Room.Person, "あつまる" }, { Img.Room.Ready, "じゅんびOK" }, { Img.Room.Start, "スタート" } }
	for i, d in stepDefs do
		local x = 16 + (i - 1) * 194
		local box = new("Frame", { Size = UDim2.fromOffset(170, 64), Position = UDim2.fromOffset(x, 98), BackgroundColor3 = COL.lavL }, f)
		corner(box, 32)
		local sk = stroke(box, 3)
		local ic = new("ImageLabel", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, Image = d[1] }, box)
		local num = label(box, tostring(i), UDim2.fromOffset(24, 24), UDim2.fromOffset(40, -6), 20, COL.pink, true)
		num.ZIndex = 3
		local t = label(box, d[2], UDim2.new(1, -66, 1, 0), UDim2.fromOffset(62, 0), 22, COL.ink)
		t.TextScaled = true
		if i < 3 then
			label(f, "▶", UDim2.fromOffset(24, 64), UDim2.fromOffset(x + 170, 98), 22, COL.pink)
		end
		self.steps[i] = { box = box, stroke = sk, icon = ic, text = t }
	end
	-- いまやること
	self.roomStatus = label(f, "", UDim2.new(1, -24, 0, 46), UDim2.fromOffset(12, 170), 30, COL.pink, false)
	self.roomStatus.TextScaled = true
	textStroke(self.roomStatus, 2, Color3.new(1, 1, 1))
	-- 席（最大6）
	self.seats = {}
	for i = 1, GameConfig.MaxPlayers do
		local col = (i - 1) % 3
		local row = math.floor((i - 1) / 3)
		local seat = new("Frame", { Size = UDim2.fromOffset(180, 92), Position = UDim2.fromOffset(16 + col * 192, 224 + row * 100), BackgroundColor3 = Color3.new(1, 1, 1) }, f)
		corner(seat, 18)
		local sk = stroke(seat, 3)
		local face = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(8, 11), BackgroundColor3 = COL.pinkL }, seat)
		corner(face, 35)
		local badge = new("ImageLabel", { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(52, -8), BackgroundTransparency = 1, ZIndex = 3 }, seat)
		local nm = label(seat, "", UDim2.new(1, -90, 0, 34), UDim2.fromOffset(84, 12), 20, COL.ink)
		nm.TextScaled = true
		local st = label(seat, "", UDim2.new(1, -90, 0, 30), UDim2.fromOffset(84, 48), 18, COL.pink)
		st.TextScaled = true
		self.seats[i] = { frame = seat, stroke = sk, face = face, badge = badge, name = nm, state = st }
	end
	-- ボタン
	self.startBtn = self:button(f, "スタート！", UDim2.fromOffset(330, 74), UDim2.fromOffset(16, 432), COL.pink, function()
		local r = self.net:invoke("StartNow")
		if not r.ok then
			self:toast(ERR[r.err] or "まだ はじめられないよ")
		end
	end, Img.Room.Start)
	self.readyBtn = self:button(f, "じゅんびOK！", UDim2.fromOffset(330, 74), UDim2.fromOffset(16, 432), COL.mint, function()
		local info = self.state.myRoom
		local me = false
		if info then
			for _, m in info.Members do
				if m.UserId == player.UserId then
					me = m.Ready
				end
			end
		end
		local r = self.net:invoke("SetReady", not me)
		if not r.ok then
			self:toast(ERR[r.err] or "うまく できなかったよ")
		end
	end, Img.Room.Ready)
	self:button(f, "でる", UDim2.fromOffset(220, 74), UDim2.fromOffset(364, 432), COL.lav, function()
		self.net:invoke("LeaveRoom")
		self.state.myRoom = nil
		self:refreshMyRoom(nil)
	end, Img.Room.Exit)
	-- 押してほしいボタンの上で はねる矢印
	self.pointer = label(f, "⬇", UDim2.fromOffset(60, 50), UDim2.fromOffset(150, 380), 44, COL.pink, true)
	self.pointer.ZIndex = 6
	self.btnScale = {}
	for _, b in { self.startBtn, self.readyBtn } do
		local sc = new("UIScale", { Scale = 1 }, b)
		self.btnScale[b] = sc
	end
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local t = os.clock() - t0
			local bounce = math.abs(math.sin(t * 5))
			self.pointer.Position = UDim2.fromOffset(150, 372 + bounce * 12)
			for b, sc in self.btnScale do
				sc.Scale = (b.Visible and self.pulse == b) and (1 + 0.05 * math.sin(t * 7)) or 1
			end
			task.wait(1 / 30)
		end
	end)
	f.Visible = false
end

function UI:_setStep(n: number)
	for i, s in self.steps do
		local on = i == n
		local done = i < n
		s.box.BackgroundColor3 = on and COL.pink or (done and COL.mint or COL.lavL)
		s.stroke.Thickness = on and 5 or 3
		s.text.TextColor3 = (on or done) and Color3.new(1, 1, 1) or COL.ink
		s.icon.ImageTransparency = (on or done) and 0 or 0.45
	end
end

function UI:refreshMyRoom(info: any)
	self.state.myRoom = info
	local inMatch = self.mode == "match"
	if not info or inMatch then
		self.roomPanel.Visible = false
		if self.mode == "lobby" then
			self:_lobbyVis(true)
		end
		return
	end
	self.roomPanel.Visible = self.mode == "lobby" and not self.results.Visible
	self:_lobbyVis(false)
	local st = StageConfig.ById[info.StageId]
	local isHost = info.HostUserId == player.UserId
	self.roomBanner.Image = Img.Stage[info.StageId] or ""
	local md = GameConfig.Modes[info.Mode or GameConfig.DefaultMode]
	self.roomTitle.Text = ("%s %s ・ %s %s"):format(st and st.Emoji or "", info.StageName, md and md.Icon or "", md and md.Name or "")
	local need = GameConfig.StartMinPlayers - info.Count
	local meReady = false
	for i, seat in self.seats do
		local m = info.Members[i]
		seat.frame.Visible = i <= info.Max
		if m then
			seat.face.Image = headshot(m.UserId)
			seat.face.BackgroundTransparency = 0
			seat.name.Text = m.Name .. (m.UserId == player.UserId and "（あなた）" or "")
			if m.Host then
				seat.badge.Image = Img.Crown
				seat.state.Text = "おや"
				seat.state.TextColor3 = COL.gold
				seat.frame.BackgroundColor3 = Color3.fromRGB(255, 246, 210)
			elseif m.Ready then
				seat.badge.Image = Img.Room.Ready
				seat.state.Text = "じゅんびOK！"
				seat.state.TextColor3 = Color3.fromRGB(40, 170, 120)
				seat.frame.BackgroundColor3 = Color3.fromRGB(220, 250, 236)
			else
				seat.badge.Image = Img.Room.Wait
				seat.state.Text = "じゅんび中…"
				seat.state.TextColor3 = COL.lav
				seat.frame.BackgroundColor3 = Color3.new(1, 1, 1)
			end
			seat.stroke.Color = m.UserId == player.UserId and COL.pink or COL.ink
			seat.stroke.Thickness = m.UserId == player.UserId and 5 or 3
			if m.UserId == player.UserId then
				meReady = m.Ready
			end
		else
			seat.face.Image = ""
			seat.face.BackgroundTransparency = 0.5
			seat.badge.Image = ""
			seat.name.Text = "あいてるよ"
			seat.name.TextColor3 = COL.grey
			seat.state.Text = "まってるね"
			seat.state.TextColor3 = COL.grey
			seat.frame.BackgroundColor3 = Color3.fromRGB(248, 244, 250)
			seat.stroke.Color = COL.grey
			seat.stroke.Thickness = 3
		end
		if m then
			seat.name.TextColor3 = COL.ink
		end
	end
	-- いまの手順と、やること
	local step = 1
	local msg
	local pulse = nil
	if info.State == "Recruiting" then
		if need > 0 then
			step = 1
			msg = isHost and ("おともだちを まってるよ（あと %d 人）"):format(need) or ("あと %d 人 あつまるまで まってね"):format(need)
		elseif not info.AllReady then
			step = 2
			if isHost then
				msg = "みんなの じゅんびOKを まってるよ"
			elseif meReady then
				msg = "じゅんびOK！ おやの スタートを まってね"
			else
				msg = "したの「じゅんびOK！」を おしてね"
				pulse = self.readyBtn
			end
		else
			step = 3
			if isHost then
				msg = "みんな じゅんびOK！「スタート！」を おしてね"
				pulse = self.startBtn
			else
				msg = "おやが スタートするのを まってね"
			end
		end
	elseif info.State == "Countdown" then
		step = 3
		msg = ("もうすぐ はじまるよ！ %d"):format(info.TimeLeft)
		if info.TimeLeft <= 3 and info.TimeLeft > 0 then
			self.fx:play("countdown")
		end
	elseif info.State == "Results" then
		step = 2
		if isHost then
			msg = "つぎのバトル！ みんなの じゅんびを まってるよ"
		elseif meReady then
			msg = "じゅんびOK！ おやの スタートを まってね"
		else
			msg = "つぎも あそぶなら「じゅんびOK！」"
			pulse = self.readyBtn
		end
	else
		step = 3
		msg = "バトル中！"
	end
	self:_setStep(step)
	self.roomStatus.Text = msg
	self.pulse = pulse
	self.pointer.Visible = pulse ~= nil
	-- ボタン：親はスタート、子はじゅんびOK
	self.startBtn.Visible = isHost
	self.readyBtn.Visible = not isHost
	local canStart = info.State == "Recruiting" and need <= 0 and info.AllReady
	self.startBtn.BackgroundColor3 = canStart and COL.pink or COL.grey
	local sl = self.startBtn:FindFirstChild("Label") :: TextLabel?
	if sl then
		sl.Text = info.State == "Countdown" and "まもなく！" or "スタート！"
	end
	local rl = self.readyBtn:FindFirstChild("Label") :: TextLabel?
	if rl then
		rl.Text = meReady and "やっぱりまって" or "じゅんびOK！"
	end
	self.readyBtn.BackgroundColor3 = meReady and COL.grey or COL.mint
end

---------------------------------------------------------------- 試合中HUD
function UI:_buildHud()
	local hud = new("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, self.root)
	self.hud = hud
	-- 照準（ハート）
	self.cross = new("ImageLabel", { Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0.5, -24, 0.5, -24), BackgroundTransparency = 1, Image = Img.Hud.Cross, ImageTransparency = 0.1 }, hud)
	self.hitMark = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.new(0.5, -35, 0.5, -35), BackgroundTransparency = 1, Image = Img.Hud.Hit, ImageTransparency = 1 }, hud)
	-- タイマー
	local tbox = panel(hud, UDim2.fromOffset(150, 56), UDim2.new(0.5, -75, 0, 12), COL.cream)
	new("ImageLabel", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(-30, -6), BackgroundTransparency = 1, Image = Img.Hud.Clock }, tbox)
	self.timer = label(tbox, "2:00", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(24, 0), 34, COL.pink)
	-- いまの じぶんの順位（タイマーの下）
	local chip = new("Frame", { Size = UDim2.fromOffset(420, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, GameConfig.TeamMode == "Teams" and 142 or 74), BackgroundColor3 = COL.pink }, hud)
	corner(chip, 20)
	stroke(chip, 3)
	self.rankChip = chip
	self.rankLabel = label(chip, "", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 22, Color3.new(1, 1, 1), true)
	self.rankLabel.TextScaled = true
	-- チーム戦のスコアバー（タイマーの下）：どっちが勝ってるか ひと目でわかる
	local tb = new("Frame", { Size = UDim2.fromOffset(640, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 72), BackgroundTransparency = 1, Visible = false }, hud)
	self.teamBar = tb
	local T = GameConfig.Teams
	self.teamBoxes = {}
	for i = 1, 2 do
		local t = T[i]
		local box = new("Frame", { Size = UDim2.fromOffset(200, 60), Position = i == 1 and UDim2.fromOffset(0, 0) or UDim2.new(1, -200, 0, 0), BackgroundColor3 = t.Color }, tb)
		corner(box, 30)
		local sk = stroke(box, 4)
		local nm = label(box, t.Icon .. " " .. t.Name, UDim2.new(1, -80, 1, 0), i == 1 and UDim2.fromOffset(14, 0) or UDim2.fromOffset(66, 0), 22, Color3.new(1, 1, 1), true)
		nm.TextScaled = true
		local sc = label(box, "0", UDim2.fromOffset(60, 56), i == 1 and UDim2.new(1, -66, 0, 2) or UDim2.fromOffset(6, 2), 44, Color3.new(1, 1, 1), true)
		local you = label(box, "あなた", UDim2.fromOffset(80, 24), UDim2.new(0.5, -40, 1, -4), 18, COL.ink)
		you.BackgroundColor3 = Color3.new(1, 1, 1)
		you.BackgroundTransparency = 0
		corner(you, 12)
		you.Visible = false
		local bump = new("UIScale", { Scale = 1 }, box)
		self.teamBoxes[i] = { box = box, score = sc, you = you, stroke = sk, bump = bump }
	end
	-- まんなかの つなひきバー
	local bar = new("Frame", { Size = UDim2.fromOffset(220, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = T[2].Color }, tb)
	corner(bar, 13)
	stroke(bar, 3)
	self.teamFill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = T[1].Color }, bar)
	corner(self.teamFill, 13)
	self.teamVs = label(bar, "VS", UDim2.fromScale(1, 1), UDim2.new(), 20, Color3.new(1, 1, 1), true)
	self.teamVs.ZIndex = 3
	self.teamScore = { 0, 0 }
	-- スコア表（顔つき）
	local sb = panel(hud, UDim2.fromOffset(270, 60 + 48 * GameConfig.MaxPlayers), UDim2.new(1, -286, 0, 96), COL.cream)
	sb.BackgroundTransparency = 0.12
	self.scorePanel = sb
	local head = label(sb, "ぽんっ！した数", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 6), 20, COL.pink)
	head.TextXAlignment = Enum.TextXAlignment.Left
	self.scoreRows = {}
	for i = 1, GameConfig.MaxPlayers do
		local row = new("Frame", { Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 38 + (i - 1) * 48), BackgroundColor3 = Color3.new(1, 1, 1) }, sb)
		corner(row, 14)
		local rk = new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(2, 4), BackgroundTransparency = 1 }, row)
		local rkT = label(row, "", UDim2.fromOffset(36, 40), UDim2.fromOffset(2, 2), 22, COL.ink)
		local face = new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(42, 4), BackgroundColor3 = COL.lavL }, row)
		corner(face, 18)
		local nm = label(row, "", UDim2.new(1, -150, 1, 0), UDim2.fromOffset(84, 0), 18, COL.ink)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextScaled = true
		local hi = new("ImageLabel", { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -66, 0, 8), BackgroundTransparency = 1, Image = Img.Hud.Heart }, row)
		local ko = label(row, "", UDim2.fromOffset(36, 40), UDim2.new(1, -38, 0, 2), 24, COL.pink)
		local sk = stroke(row, 3, COL.pink)
		local tband = new("Frame", { Size = UDim2.fromOffset(8, 34), Position = UDim2.fromOffset(-4, 5), BackgroundColor3 = COL.pink, Visible = false }, row)
		corner(tband, 4)
		row.Visible = false
		self.scoreRows[i] = { row = row, rk = rk, rkT = rkT, face = face, name = nm, ko = ko, stroke = sk, heart = hi, band = tband }
	end
	-- KOフィード
	self.feed = new("Frame", { Size = UDim2.fromOffset(420, 160), Position = UDim2.fromOffset(16, 120), BackgroundTransparency = 1 }, hud)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, self.feed)
	-- HP（ハート5つ）
	local hpBox = panel(hud, UDim2.fromOffset(300, 60), UDim2.new(0, 20, 1, -80), COL.cream)
	self.hpHearts = {}
	for i = 1, 5 do
		self.hpHearts[i] = new("ImageLabel", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(10 + (i - 1) * 56, 5), BackgroundTransparency = 1, Image = Img.Hud.Heart }, hpBox)
	end
	-- 弾数
	local ammoBox = panel(hud, UDim2.fromOffset(200, 64), UDim2.new(0.5, -100, 1, -80), COL.cream)
	self.ammoLabel = label(ammoBox, "12 / 12", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 36, COL.ink)
	self.reloadBar = new("Frame", { Size = UDim2.new(0, 0, 0, 8), Position = UDim2.new(0, 10, 1, -14), BackgroundColor3 = COL.pink, BorderSizePixel = 0 }, ammoBox)
	corner(self.reloadBar, 4)
	-- タッチ用ボタン
	local touch = new("Frame", { Name = "Touch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, hud)
	self.touchFrame = touch
	-- シューティングモード用の 撃つボタン（右に大きく・左に小さく）。おしているあいだ 撃ちつづける
	local function fireBtn(size: number, pos: UDim2)
		local b = new("ImageButton", { Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1, Image = Img.Fire }, touch)
		local sc = new("UIScale", { Scale = 1 }, b)
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				sc.Scale = 0.9
				self.ctx.fps:setFiring(true)
			end
		end)
		b.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				sc.Scale = 1
				self.ctx.fps:setFiring(false)
			end
		end)
		return b
	end
	self.fireR = fireBtn(124, UDim2.new(1, -330, 1, -250))
	self.fireL = fireBtn(92, UDim2.new(0, 34, 1, -330))
	-- ロックオンの まと（相手の上に出る）
	self.lockMark = new("ImageLabel", { Size = UDim2.fromOffset(110, 110), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = Img.Hud.Cross, ImageColor3 = Color3.fromRGB(255, 90, 150), Visible = false, ZIndex = 4 }, hud)
	-- 奥義ボタン（ゲージがたまると光る）
	local sp = new("TextButton", { Name = "Special", Size = UDim2.fromOffset(136, 136), Position = UDim2.new(1, -170, 1, -340), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = false }, touch.Parent)
	corner(sp, 68)
	self.spStroke = stroke(sp, 6)
	self.spFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COL.pink, BorderSizePixel = 0 }, sp)
	corner(self.spFill, 68)
	self.spGrad = new("UIGradient", { Rotation = -90, Color = ColorSequence.new(Color3.fromRGB(255, 120, 180), Color3.fromRGB(255, 215, 90)) }, self.spFill)
	self.spImg = new("ImageLabel", { Size = UDim2.fromOffset(170, 170), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1, Image = Img.Special, ZIndex = 2 }, sp)
	self.spLabel = label(sp, "おうぎ", UDim2.new(1, 20, 0, 34), UDim2.new(0, -10, 1, -22), 26, Color3.new(1, 1, 1), true)
	self.spLabel.ZIndex = 3
	self.spPct = label(sp, "0%", UDim2.new(1, 20, 0, 30), UDim2.new(0, -10, 0, -14), 24, Color3.new(1, 1, 1), true)
	self.spPct.ZIndex = 3
	self.spScale = new("UIScale", { Scale = 1 }, sp)
	self.spBtn = sp
	sp.Activated:Connect(function()
		self.ctx.fps:useSpecial()
	end)
	self:setGauge(0, 100)
	-- 奥義のカットイン（自分が使ったとき）：画面フラッシュ＋ななめの帯＋女の子＋スピード線
	self.ciFlash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 7 }, hud)
	local ci = new("Frame", { Size = UDim2.new(1.4, 0, 0, 190), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Rotation = -6, BackgroundColor3 = COL.pink, Visible = false, ZIndex = 8, ClipsDescendants = true }, hud)
	self.ciGrad = new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 215, 90)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 200, 255)) }) }, ci)
	stroke(ci, 6, Color3.new(1, 1, 1))
	self.ciLines = {}
	for i = 1, 12 do
		local ln = new("Frame", { Size = UDim2.fromOffset(math.random(120, 320), 5), Position = UDim2.new(math.random(), 0, (i - 0.5) / 12, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 8 }, ci)
		self.ciLines[i] = ln
	end
	self.ciGirl = new("ImageLabel", { Size = UDim2.fromOffset(300, 300), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 330, 0.5, 0), Rotation = 6, BackgroundTransparency = 1, Image = Img.Girl.Win, ZIndex = 10 }, ci)
	self.ciIcon = new("ImageLabel", { Size = UDim2.fromOffset(190, 190), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -400, 0.5, 0), Rotation = 6, BackgroundTransparency = 1, ZIndex = 10 }, ci)
	self.ciText = label(ci, "", UDim2.fromOffset(620, 110), UDim2.new(0.5, -330, 0.5, -70), 70, Color3.new(1, 1, 1), true)
	self.ciText.TextScaled = true
	self.ciText.Rotation = 6
	self.ciText.ZIndex = 11
	self.ciSub = label(ci, "おうぎ！", UDim2.fromOffset(300, 44), UDim2.new(0.5, -170, 0.5, 40), 34, COL.gold, true)
	self.ciSub.Rotation = 6
	self.ciSub.ZIndex = 11
	self.ciTextScale = new("UIScale", { Scale = 1 }, self.ciText)
	self.cutIn = ci
	-- ほかの人の おうぎ（上に小さく）
	local on = new("Frame", { Size = UDim2.fromOffset(560, 64), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 236), BackgroundColor3 = COL.cream, Visible = false, ZIndex = 6 }, hud)
	corner(on, 32)
	self.onStroke = stroke(on, 4, COL.pink)
	self.onIcon = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(-6, -4), BackgroundTransparency = 1, ZIndex = 7 }, on)
	self.onText = label(on, "", UDim2.new(1, -84, 1, -10), UDim2.fromOffset(70, 5), 26, COL.ink)
	self.onText.TextScaled = true
	self.onText.ZIndex = 7
	self.otherCut = on
	-- スタンプ
	local stampBtn = new("ImageButton", { Size = UDim2.fromOffset(76, 76), Position = UDim2.new(0, 16, 0.5, 0), BackgroundTransparency = 1, Image = Img.Stamp }, self.root)
	self.stampBtn = stampBtn
	-- えらぶ画面：絵のスタンプを 3×2 でならべる（下に小さく文字）
	local row = new("Frame", { Size = UDim2.fromOffset(3 * 124 + 24, 2 * 140 + 24), Position = UDim2.new(0, 100, 0.5, -140), BackgroundColor3 = COL.cream, BackgroundTransparency = 0.05, Visible = false, ZIndex = 5 }, self.root)
	corner(row, 22)
	stroke(row, 4)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12) }, row)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(116, 132), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, s in GameConfig.Stamps do
		local b = new("ImageButton", { BackgroundColor3 = COL.pinkL, LayoutOrder = i, Image = "", ZIndex = 6 }, row)
		corner(b, 16)
		new("ImageLabel", { Size = UDim2.fromOffset(104, 104), Position = UDim2.fromOffset(6, 2), BackgroundTransparency = 1, Image = Img.Stamps[i] or "", ZIndex = 7 }, b)
		local l = label(b, s, UDim2.new(1, -8, 0, 24), UDim2.new(0, 4, 1, -26), 18, COL.ink, false)
		l.TextScaled = true
		l.ZIndex = 7
		b.Activated:Connect(function()
			self.fx:play("click")
			self.net:send("SendStamp", i)
			row.Visible = false
		end)
	end
	stampBtn.Activated:Connect(function()
		row.Visible = not row.Visible
	end)
	-- たおれたとき
	self.downOverlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 200, 230), BackgroundTransparency = 0.45, Visible = false }, hud)
	new("ImageLabel", { Size = UDim2.fromOffset(260, 260), Position = UDim2.new(0.5, -130, 0.5, -300), BackgroundTransparency = 1, Image = Img.Hud.Pop }, self.downOverlay)
	new("ImageLabel", { Size = UDim2.fromOffset(240, 240), Position = UDim2.new(0.5, 240, 0.5, -60), BackgroundTransparency = 1, Image = Img.Girl.Oops }, self.downOverlay)
	self.downLabel = label(self.downOverlay, "", UDim2.fromOffset(700, 140), UDim2.new(0.5, -350, 0.5, -40), 48, Color3.new(1, 1, 1), true)
	-- 撃たれた方向の表示（画面ふちがピンクに光る）
	self.hurt = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, hud)
	stroke(self.hurt, 28, Color3.fromRGB(255, 120, 170))
	;(self.hurt:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	-- ボーナスタイムの にじ色の ふち
	self.bonusEdge = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, hud)
	local bst = stroke(self.bonusEdge, 14, Color3.new(1, 1, 1))
	self.bonusGrad = new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 90)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 170)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(120, 180, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 130, 255)),
		}),
	}, bst)
	self.bonusTag = label(self.bonusEdge, "🌈 ボーナスタイム ぽんっ×2", UDim2.fromOffset(340, 34), UDim2.new(0.5, -170, 0, 82), 24, Color3.new(1, 1, 1), true)
	-- れんぞく ぽんっ の 大きな文字
	self.streakText = label(hud, "", UDim2.fromOffset(600, 80), UDim2.new(0.5, -300, 0.5, -170), 56, COL.gold, true)
	self.streakText.TextScaled = true
	self.streakText.Visible = false
	self.streakScale = new("UIScale", { Scale = 1 }, self.streakText)
end

-- ボーナスタイム（のこり30秒）：大きな お知らせ＋にじ色の ふち＋曲が少し速く
function UI:bonusTime(secs: number, pts: number)
	self.bonusOn = true
	self.bonusEdge.Visible = true
	self.bonusTag.Text = ("🌈 ボーナスタイム ぽんっ = %dてん"):format(pts)
	self.fx:play("fanfare")
	self.fx:setBgmSpeed(1.12)
	local f = new("Frame", { Size = UDim2.fromOffset(660, 160), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 20 }, self.root)
	corner(f, 44)
	stroke(f, 6, Color3.new(1, 1, 1))
	new("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 130, 190)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 200, 110)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 130, 255)),
		}),
	}, f)
	local l1 = label(f, "🌈 ボーナスタイム！ 🌈", UDim2.new(1, -30, 0, 84), UDim2.fromOffset(15, 14), 60, Color3.new(1, 1, 1), true)
	l1.TextScaled = true
	l1.ZIndex = 21
	local l2 = label(f, ("のこり %dびょう！ ぽんっ = %dてん！"):format(secs, pts), UDim2.new(1, -30, 0, 40), UDim2.fromOffset(15, 102), 30, Color3.new(1, 1, 1), true)
	l2.TextScaled = true
	l2.ZIndex = 21
	local sc = new("UIScale", { Scale = 0.2 }, f)
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.4, function()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
	task.spawn(function()
		while self.bonusOn and self.bonusEdge.Parent do
			self.bonusGrad.Rotation = (os.clock() * 90) % 360
			self.bonusTag.TextColor3 = Color3.fromHSV((os.clock() * 0.4) % 1, 0.35, 1)
			task.wait(1 / 30)
		end
	end)
end

function UI:clearBonus()
	self.bonusOn = false
	if self.bonusEdge then
		self.bonusEdge.Visible = false
	end
	self.fx:setBgmSpeed(1)
end

-- れんぞく ぽんっ・ストップ などを 画面のまん中に 大きく
function UI:streakPop(text: string, color: Color3?)
	local t = self.streakText
	local token = (self.streakToken or 0) + 1
	self.streakToken = token
	t.Text = text
	t.TextColor3 = color or COL.gold
	t.TextTransparency = 0
	t.Visible = true
	self.streakScale.Scale = 0.3
	TweenService:Create(self.streakScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.3, function()
		if self.streakToken == token then
			TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.wait(0.3)
			if self.streakToken == token then
				t.Visible = false
			end
		end
	end)
end

-- そうさモードに合わせて まん中の まと・撃つボタンを 出し分け
function UI:_controlVis()
	local touch = UserInputService.TouchEnabled
	local s = self.state.profile and self.state.profile.Settings
	local shoot = s and s.ControlMode == "Shoot"
	local inMatch = self.mode == "match"
	-- タップモードのスマホでは まん中のハートは出さない
	self.cross.Visible = inMatch and (not touch or shoot)
	self.touchFrame.Visible = inMatch and touch and shoot
	if not shoot then
		self.lockMark.Visible = false
	end
end

function UI:setLock(part: BasePart?)
	local m = self.lockMark
	if not part or not part.Parent then
		m.Visible = false
		self.cross.ImageColor3 = Color3.new(1, 1, 1)
		return
	end
	local pos, on = workspace.CurrentCamera:WorldToViewportPoint(part.Position)
	if not on then
		m.Visible = false
		return
	end
	local sc = self.scale.Scale
	m.Position = UDim2.fromOffset(pos.X / sc, pos.Y / sc)
	m.Rotation = (os.clock() * 120) % 360
	m.Visible = true
	self.cross.ImageColor3 = Color3.fromRGB(255, 120, 170)
end

function UI:setGauge(v: number, max: number)
	local f = math.clamp(v / math.max(1, max), 0, 1)
	local full = f >= 1
	self.spFill.Size = UDim2.fromScale(1, 1)
	local e = math.clamp(f, 0.001, 0.999)
	self.spGrad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(e, 0), NumberSequenceKeypoint.new(math.min(e + 0.001, 1), 1), NumberSequenceKeypoint.new(1, 1) })
	self.spPct.Text = full and "つかえる！" or ("%d%%"):format(math.floor(f * 100))
	self.spLabel.TextColor3 = Color3.new(1, 1, 1)
	self.spStroke.Color = full and COL.gold or COL.ink
	self.spImg.ImageTransparency = full and 0 or 0.35
	self.spImg.ImageColor3 = full and Color3.new(1, 1, 1) or Color3.fromRGB(200, 190, 210)
	self.spStroke.Thickness = full and 9 or 6
	if full and not self.spPulse then
		self.spPulse = true
		self.fx:play("ready")
		task.spawn(function()
			local t = 0
			while self.spPulse do
				t += task.wait()
				self.spScale.Scale = 1 + 0.08 * math.sin(t * 7)
				self.spStroke.Color = Color3.fromHSV((t * 0.5) % 1, 0.5, 1)
			end
			self.spScale.Scale = 1
		end)
	elseif not full then
		self.spPulse = false
	end
end

function UI:specialCutIn(name: string, weaponId: string)
	local ci = self.cutIn
	local token = (self.ciToken or 0) + 1
	self.ciToken = token
	local w = WeaponConfig.get(weaponId)
	local c1 = w and w.Colors and w.Colors[1] or COL.pink
	self.ciIcon.Image = Img.Weapon[weaponId] or ""
	self.ciText.Text = name .. "！"
	self.ciGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 215, 90)), ColorSequenceKeypoint.new(1, c1:Lerp(Color3.new(1, 1, 1), 0.3)) })
	-- フラッシュ
	self.ciFlash.BackgroundColor3 = c1:Lerp(Color3.new(1, 1, 1), 0.5)
	self.ciFlash.BackgroundTransparency = 0.15
	TweenService:Create(self.ciFlash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	-- 帯が ズバッと 入る
	ci.Size = UDim2.new(1.4, 0, 0, 10)
	ci.Visible = true
	TweenService:Create(ci, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.new(1.4, 0, 0, 190) }):Play()
	self.ciGirl.Position = UDim2.new(0.5, 700, 0.5, 0)
	TweenService:Create(self.ciGirl, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 330, 0.5, 0) }):Play()
	self.ciIcon.Position = UDim2.new(0.5, -800, 0.5, 0)
	TweenService:Create(self.ciIcon, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, -400, 0.5, 0) }):Play()
	self.ciTextScale.Scale = 2.2
	TweenService:Create(self.ciTextScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	-- スピード線
	task.spawn(function()
		local t0 = os.clock()
		while self.ciToken == token and os.clock() - t0 < 1.4 do
			for i, ln in self.ciLines do
				local x = ln.Position.X.Scale - 0.04 - (i % 3) * 0.01
				if x < -0.3 then
					x = 1.05
				end
				ln.Position = UDim2.new(x, 0, ln.Position.Y.Scale, 0)
			end
			self.ciIcon.Rotation = 6 + math.sin(os.clock() * 20) * 4
			task.wait()
		end
	end)
	task.delay(1.25, function()
		if self.ciToken ~= token then
			return
		end
		TweenService:Create(ci, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.new(1.4, 0, 0, 0) }):Play()
		task.wait(0.22)
		if self.ciToken == token then
			ci.Visible = false
		end
	end)
end

function UI:specialNotice(who: string, name: string, weaponId: string)
	local on = self.otherCut
	local token = (self.onToken or 0) + 1
	self.onToken = token
	local w = WeaponConfig.get(weaponId)
	self.onStroke.Color = w and w.Colors and w.Colors[1] or COL.pink
	self.onIcon.Image = Img.Weapon[weaponId] or ""
	self.onText.Text = ("✨ %s の おうぎ「%s」！"):format(who, name)
	on.Position = UDim2.new(0.5, 0, 0, 200)
	on.Visible = true
	TweenService:Create(on, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 236) }):Play()
	task.delay(2, function()
		if self.onToken == token then
			on.Visible = false
		end
	end)
end

function UI:setAmmo(ammo: number, mag: number, reload: number)
	self.ammoLabel.Text = ("%d / %d"):format(ammo, mag)
	self.ammoLabel.TextColor3 = ammo == 0 and COL.pink or COL.ink
	if reload > 0 then
		self.ammoLabel.Text = "リロード中…"
		self.reloadBar.Size = UDim2.new(0, 0, 0, 8)
		TweenService:Create(self.reloadBar, TweenInfo.new(reload, Enum.EasingStyle.Linear), { Size = UDim2.new(1, -20, 0, 8) }):Play()
	else
		self.reloadBar.Size = UDim2.new(0, 0, 0, 8)
	end
end

function UI:setHp(hp: number)
	local per = GameConfig.MaxHealth / 5
	for i, h in self.hpHearts do
		local fill = math.clamp((hp - (i - 1) * per) / per, 0, 1)
		h.Image = fill > 0 and Img.Hud.Heart or Img.Hud.HeartEmpty
		h.ImageTransparency = (fill > 0 and fill <= 0.5) and 0.45 or 0
	end
end

function UI:hitMarker(ko: boolean)
	self.fx:play(ko and "pop" or "hit")
	self.hitMark.Image = ko and Img.Hud.Pop or Img.Hud.Hit
	self.hitMark.ImageTransparency = 0
	local sz = ko and 130 or 70
	self.hitMark.Size = UDim2.fromOffset(sz * 0.7, sz * 0.7)
	self.hitMark.Position = UDim2.new(0.5, -sz * 0.35, 0.5, -sz * 0.35)
	TweenService:Create(self.hitMark, TweenInfo.new(0.3, Enum.EasingStyle.Back), { ImageTransparency = 1, Size = UDim2.fromOffset(sz, sz), Position = UDim2.new(0.5, -sz / 2, 0.5, -sz / 2) }):Play()
end

function UI:hurtFlash()
	local st = self.hurt:FindFirstChildOfClass("UIStroke") :: UIStroke
	st.Transparency = 0.2
	TweenService:Create(st, TweenInfo.new(0.5), { Transparency = 1 }):Play()
end

function UI:addFeed(text: string, color: Color3?)
	local f = new("Frame", { Size = UDim2.fromOffset(400, 34), BackgroundColor3 = COL.cream, BackgroundTransparency = 0.1 }, self.feed)
	corner(f, 17)
	stroke(f, 3, color or COL.pink)
	label(f, text, UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 20, COL.ink)
	task.delay(4, function()
		f:Destroy()
	end)
	local kids = self.feed:GetChildren()
	local frames = {}
	for _, k in kids do
		if k:IsA("Frame") then
			table.insert(frames, k)
		end
	end
	if #frames > 4 then
		frames[1]:Destroy()
	end
end

function UI:setScoreboard(rows: { any }, teams: { number }?)
	self.state.scoreboard = rows
	self.scorePanel.Size = UDim2.fromOffset(270, 46 + 48 * math.clamp(#rows, 1, GameConfig.MaxPlayers))
	local myTeam = self.state.myTeam
	local T = GameConfig.Teams
	local myRank, myScore, top = nil, 0, rows[1] and rows[1].Score or 0
	for i, sr in self.scoreRows do
		local r = rows[i]
		sr.row.Visible = r ~= nil
		if r then
			local me = r.UserId == player.UserId
			sr.rk.Image = Img.Medal[i] or ""
			sr.rkT.Text = Img.Medal[i] and "" or tostring(i)
			sr.face.Image = headshot(r.UserId)
			sr.name.Text = r.Name
			sr.ko.Text = tostring(r.Score)
			local tc = r.Team and T and T[r.Team] and T[r.Team].Color or nil
			sr.band.Visible = tc ~= nil
			if tc then
				sr.band.BackgroundColor3 = tc
			end
			sr.row.BackgroundColor3 = me and COL.pinkL or Color3.new(1, 1, 1)
			sr.stroke.Enabled = me
			if me then
				myRank, myScore = i, r.Score
			end
		end
	end
	if teams then
		self:setTeamScore(teams)
		return
	end
	-- 個人戦：じぶんの いまの順位
	if myRank then
		local second = rows[2] and rows[2].Score or 0
		if myRank == 1 and top > second then
			self.rankLabel.Text = ("👑 いま 1位！ 2位と %d こ差"):format(top - second)
			self.rankChip.BackgroundColor3 = COL.gold
		elseif top == myScore then
			self.rankLabel.Text = top == 0 and "ぽんっと当てて 1位をめざそう！" or "1位と ならんでるよ！ あと1回！"
			self.rankChip.BackgroundColor3 = COL.pink
		else
			self.rankLabel.Text = ("いま %d位　1位まで あと %d"):format(myRank, top - myScore)
			self.rankChip.BackgroundColor3 = COL.lav
		end
		if self.lastRank and myRank < self.lastRank and myRank == 1 and top > 0 then
			self:toast("👑 1位になったよ！", 1.5)
		end
		self.lastRank = myRank
	end
end

-- チームの点数と「どっちが勝ってる？」
function UI:setTeamScore(teams: { number })
	local T = GameConfig.Teams
	local myTeam = self.state.myTeam
	local a, b = teams[1] or 0, teams[2] or 0
	local old = self.teamScore or { 0, 0 }
	self.teamScore = { a, b }
	self.teamBar.Visible = true
	for i, tb in self.teamBoxes do
		local v = i == 1 and a or b
		tb.score.Text = tostring(v)
		tb.you.Visible = myTeam == i
		tb.stroke.Thickness = myTeam == i and 6 or 4
		tb.stroke.Color = myTeam == i and Color3.new(1, 1, 1) or COL.ink
		if v > (old[i] or 0) then
			tb.bump.Scale = 1.18
			TweenService:Create(tb.bump, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	local total = a + b
	local frac = total == 0 and 0.5 or math.clamp(a / total, 0.08, 0.92)
	TweenService:Create(self.teamFill, TweenInfo.new(0.35), { Size = UDim2.fromScale(frac, 1) }):Play()
	-- ひとこと
	local lead = (a > b and 1) or (b > a and 2) or 0
	local diff = math.abs(a - b)
	if lead == 0 then
		self.rankLabel.Text = total == 0 and "チームで 力を あわせよう！" or "どうてん！ つぎの1回で きまるかも！"
		self.rankChip.BackgroundColor3 = COL.lav
	elseif lead == myTeam then
		self.rankLabel.Text = ("%s %s が リード！ %d こ差 このまま まもろう！"):format(T[lead].Icon, T[lead].Name, diff)
		self.rankChip.BackgroundColor3 = T[lead].Color
	elseif myTeam then
		self.rankLabel.Text = ("%s %s が リード… あと %d で おいつくよ！"):format(T[lead].Icon, T[lead].Name, diff)
		self.rankChip.BackgroundColor3 = T[lead].Color
	else
		self.rankLabel.Text = ("%s %s が リード！"):format(T[lead].Icon, T[lead].Name)
		self.rankChip.BackgroundColor3 = T[lead].Color
	end
	if self.lastLead ~= nil and lead ~= self.lastLead and lead ~= 0 then
		self:toast(lead == myTeam and "💪 リードした！" or "😮 ぬかされた！ まけないで！", 1.5)
	end
	self.lastLead = lead
end

-- 試合のはじめ：「あなたは ○○チーム！」
function UI:teamIntro(team: number?)
	local T = GameConfig.Teams
	self.lastLead = nil
	if not team or not T or not T[team] then
		self:toast("⚔️ サバイバル スタート！ みんな ライバルだよ！", 2.5)
		return
	end
	local t = T[team]
	local f = new("Frame", { Size = UDim2.fromOffset(620, 150), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), BackgroundColor3 = t.Color, ZIndex = 20 }, self.root)
	corner(f, 40)
	stroke(f, 6, Color3.new(1, 1, 1))
	local l1 = label(f, "あなたは", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 12), 28, Color3.new(1, 1, 1), true)
	l1.ZIndex = 21
	local l2 = label(f, t.Icon .. " " .. t.Name .. "！", UDim2.new(1, -20, 0, 70), UDim2.fromOffset(10, 52), 56, Color3.new(1, 1, 1), true)
	l2.TextScaled = true
	l2.ZIndex = 21
	local l3 = label(f, "おなじ色の なかまと いっしょに ぽんっ！", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -30), 20, Color3.new(1, 1, 1), true)
	l3.ZIndex = 21
	local sc = new("UIScale", { Scale = 0.2 }, f)
	TweenService:Create(sc, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	self.fx:play("win")
	task.delay(2.2, function()
		TweenService:Create(sc, TweenInfo.new(0.25), { Scale = 0 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
end

function UI:setDown(on: boolean, by: string?, secs: number?)
	self.downOverlay.Visible = on
	if on then
		task.spawn(function()
			local n = math.ceil(secs or GameConfig.RespawnTime)
			while n > 0 and self.downOverlay.Visible do
				self.downLabel.Text = ("ぽふっ！ %s に当てられちゃった\n%d"):format(by or "だれか", n)
				task.wait(1)
				n -= 1
			end
		end)
	end
end

function UI:startTimer(secs: number, mode: string?)
	self.matchMode = mode or GameConfig.DefaultMode
	self.rankChip.Position = UDim2.new(0.5, 0, 0, self.matchMode == "Teams" and 142 or 74)
	self.matchEnd = os.clock() + secs
	self.lastRank = nil
	self._announced = nil
	self.teamScore = { 0, 0 }
	if self.teamBar then
		self.teamBar.Visible = self.matchMode == "Teams"
		for _, tb in self.teamBoxes do
			tb.score.Text = "0"
		end
		self.teamFill.Size = UDim2.fromScale(0.5, 1)
	end
	if self._timerConn then
		self._timerConn:Disconnect()
	end
	self._timerConn = game:GetService("RunService").Heartbeat:Connect(function()
		local left = math.max(0, math.ceil((self.matchEnd or 0) - os.clock()))
		self.timer.Text = ("%d:%02d"):format(left // 60, left % 60)
		self.timer.TextColor3 = left <= 10 and Color3.fromRGB(255, 80, 120) or COL.pink
		if (left == 30 or left == 10) and self._announced ~= left then
			self._announced = left
			self:toast(("のこり %d びょう！"):format(left), 1.5)
		end
	end)
end

---------------------------------------------------------------- 結果
function UI:_buildResults()
	-- 画面いっぱいの けっか発表：表彰台（1〜3位）＋ 4位いか ＋ じぶんのカード（コインが数え上がる）
	local f = new("Frame", { Name = "Results", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(70, 30, 90), BackgroundTransparency = 0.35, ZIndex = 10, Active = true }, self.root)
	f.Visible = false
	self.results = f
	-- 紙吹雪の入れ物
	self.confetti = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 10 }, f)
	-- タイトル（リボン）
	local ban = new("Frame", { Size = UDim2.fromOffset(600, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), BackgroundColor3 = COL.pink, ZIndex = 12 }, f)
	corner(ban, 42)
	stroke(ban, 5, Color3.new(1, 1, 1))
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 160, 200), Color3.fromRGB(255, 100, 165)) }, ban)
	for _, sx in { 0, 1 } do
		local st = label(ban, "★", UDim2.fromOffset(60, 60), UDim2.new(sx, sx == 0 and -24 or -36, 0.5, -30), 48, COL.gold, true)
		st.ZIndex = 13
	end
	self.resBanner = ban
	self.resTitle = label(ban, "けっか はっぴょう！", UDim2.new(1, -90, 1, -16), UDim2.fromOffset(45, 8), 40, Color3.new(1, 1, 1), true)
	self.resTitle.TextScaled = true
	self.resTitle.ZIndex = 13
	new("UITextSizeConstraint", { MaxTextSize = 46 }, self.resTitle)
	-- チームの勝ち負けの帯
	local rt = new("Frame", { Size = UDim2.fromOffset(560, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -150, 0, 112), BackgroundColor3 = COL.pink, ZIndex = 12, Visible = false }, f)
	corner(rt, 30)
	stroke(rt, 5, Color3.new(1, 1, 1))
	self.resTeam = rt
	self.resTeamText = label(rt, "", UDim2.new(0.62, 0, 1, 0), UDim2.fromOffset(16, 0), 30, Color3.new(1, 1, 1), true)
	self.resTeamText.TextScaled = true
	self.resTeamScore = label(rt, "", UDim2.new(0.36, -10, 1, 0), UDim2.new(0.62, 0, 0, 0), 28, Color3.new(1, 1, 1), true)
	self.resTeamScore.TextScaled = true
	-- 表彰台
	local podium = new("Frame", { Size = UDim2.fromOffset(640, 380), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -150, 0, 175), BackgroundTransparency = 1, ZIndex = 11 }, f)
	self.podium = {}
	-- 2位・1位・3位の並び
	local layout = { { rank = 2, x = 0, h = 120, col = Color3.fromRGB(215, 220, 240) }, { rank = 1, x = 220, h = 170, col = Color3.fromRGB(255, 215, 110) }, { rank = 3, x = 440, h = 90, col = Color3.fromRGB(245, 190, 160) } }
	for _, d in layout do
		local col = new("Frame", { Size = UDim2.fromOffset(200, 380), Position = UDim2.fromOffset(d.x, 0), BackgroundTransparency = 1, ZIndex = 11 }, podium)
		local base = new("Frame", { Size = UDim2.fromOffset(200, d.h), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = d.col, ZIndex = 11 }, col)
		corner(base, 16)
		stroke(base, 5)
		local ms = math.min(70, d.h - 42)
		local medal = new("ImageLabel", { Size = UDim2.fromOffset(ms, ms), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), BackgroundTransparency = 1, Image = Img.Medal[d.rank], ZIndex = 12 }, base)
		local face = new("ImageLabel", { Size = UDim2.fromOffset(120, 120), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -d.h - 44), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 12 }, col)
		corner(face, 60)
		stroke(face, 5, d.rank == 1 and COL.gold or COL.ink)
		local crown = nil
		if d.rank == 1 then
			crown = new("ImageLabel", { Size = UDim2.fromOffset(84, 84), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 22), BackgroundTransparency = 1, Image = Img.Crown, ZIndex = 13 }, face)
		end
		local nm = label(col, "", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 1, -d.h - 40), 22, Color3.new(1, 1, 1), true)
		nm.TextScaled = true
		nm.ZIndex = 12
		local ko = label(base, "", UDim2.new(1, -10, 0, 28), UDim2.new(0, 5, 0, ms + 8), 20, COL.ink)
		ko.ZIndex = 12
		ko.TextScaled = true
		local sc = new("UIScale", { Scale = 1 }, col)
		self.podium[d.rank] = { col = col, face = face, name = nm, ko = ko, scale = sc, crown = crown, medal = medal }
	end
	-- とくべつ賞（左のたて列）
	self.resAwards = new("Frame", { Size = UDim2.fromOffset(156, 470), Position = UDim2.fromOffset(8, 120), BackgroundTransparency = 1, ZIndex = 11 }, f)
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, self.resAwards)
	-- 4位いか
	self.resOthers = new("Frame", { Size = UDim2.fromOffset(640, 120), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -150, 0, 560), BackgroundTransparency = 1, ZIndex = 11 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }, self.resOthers)
	-- じぶんのカード（右）
	local me = panel(f, UDim2.fromOffset(300, 484), UDim2.new(1, -24, 0, 64), COL.cream, Vector2.new(1, 0))
	me.ZIndex = 11
	self.resMe = me
	self.resGirl = new("ImageLabel", { Size = UDim2.fromOffset(190, 190), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -40), BackgroundTransparency = 1, Image = Img.Girl.Win, ZIndex = 12 }, me)
	self.resRank = label(me, "", UDim2.new(1, -20, 0, 56), UDim2.fromOffset(10, 150), 44, COL.pink, true)
	self.resRank.TextScaled = true
	self.resRank.ZIndex = 12
	self.resMsg = label(me, "", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 206), 22, COL.ink)
	self.resMsg.TextScaled = true
	self.resMsg.ZIndex = 12
	self.resStats = label(me, "", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 240), 20, COL.lav)
	self.resStats.TextScaled = true
	self.resStats.ZIndex = 12
	local coinBox = new("Frame", { Size = UDim2.new(1, -30, 0, 66), Position = UDim2.fromOffset(15, 276), BackgroundColor3 = Color3.fromRGB(255, 246, 210), ZIndex = 12 }, me)
	corner(coinBox, 33)
	stroke(coinBox, 4, COL.gold)
	new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(-6, -2), BackgroundTransparency = 1, Image = Img.Coin, ZIndex = 13 }, coinBox)
	self.resCoins = label(coinBox, "+0", UDim2.new(1, -80, 1, 0), UDim2.fromOffset(70, 0), 40, COL.ink, false)
	self.resCoins.TextScaled = true
	self.resCoins.ZIndex = 13
	-- ボタン
	local b1 = self:button(me, "つづけてあそぶ", UDim2.new(1, -30, 0, 62), UDim2.fromOffset(15, 352), COL.pink, function()
		self:_closeResults()
	end, Img.Room.Start)
	b1.ZIndex = 12
	self.resLobbyBtn = self:button(me, "ロビーへ", UDim2.new(1, -30, 0, 54), UDim2.fromOffset(15, 420), COL.lav, function()
		self:_closeResults()
		self.net:invoke("LeaveRoom")
		self.state.myRoom = nil
		self:refreshMyRoom(nil)
	end, Img.Room.Exit)
	self.resLobbyBtn.ZIndex = 12
	for _, d in f:GetDescendants() do
		if d:IsA("GuiObject") and d.ZIndex < 10 then
			d.ZIndex = 12
		end
	end
end

function UI:_closeResults()
	self.results.Visible = false
	if self.mode ~= "match" then
		self.fx:playBgm("lobby")
	end
	self.resToken = (self.resToken or 0) + 1
	for _, c in self.confetti:GetChildren() do
		c:Destroy()
	end
	self:refreshMyRoom(self.state.myRoom)
end

-- 紙吹雪（ハートと星がふる）
function UI:_confetti(token: number)
	local shapes = { "💖", "⭐", "✨", "💜", "🌟", "🎀" }
	task.spawn(function()
		for _ = 1, 60 do
			if self.resToken ~= token or not self.results.Visible then
				return
			end
			local c = label(self.confetti, shapes[math.random(#shapes)], UDim2.fromOffset(40, 40), UDim2.new(math.random(), 0, 0, -50), math.random(24, 40), Color3.new(1, 1, 1))
			c.ZIndex = 11
			c.Rotation = math.random(-30, 30)
			local dur = 2.5 + math.random() * 2
			TweenService:Create(c, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Position = UDim2.new(c.Position.X.Scale + (math.random() - 0.5) * 0.2, 0, 1, 40), Rotation = c.Rotation + math.random(-180, 180) }):Play()
			task.delay(dur, function()
				c:Destroy()
			end)
			task.wait(0.08)
		end
	end)
end

function UI:showResults(info: any)
	self.resToken = (self.resToken or 0) + 1
	local token = self.resToken
	for _, c in self.resOthers:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, c in self.confetti:GetChildren() do
		c:Destroy()
	end
	local byRank = {}
	local mine = nil
	for _, r in info.results or {} do
		byRank[r.Rank] = r
		if r.UserId == player.UserId then
			mine = r
		end
	end
	-- 表彰台
	for rank, pd in self.podium do
		local r = byRank[rank]
		pd.col.Visible = r ~= nil
		if r then
			pd.face.Image = headshot(r.UserId)
			pd.name.Text = r.Name
			pd.ko.Text = ("ぽんっ %d回"):format(r.KOs)
			pd.scale.Scale = 0
		end
	end
	-- 4位いか
	for rank = 4, 6 do
		local r = byRank[rank]
		if r then
			local card = new("Frame", { Size = UDim2.fromOffset(200, 100), BackgroundColor3 = r.UserId == player.UserId and COL.pinkL or COL.cream, ZIndex = 12, LayoutOrder = rank }, self.resOthers)
			corner(card, 18)
			stroke(card, 4)
			local face = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(8, 15), BackgroundColor3 = COL.lavL, Image = headshot(r.UserId), ZIndex = 13 }, card)
			corner(face, 35)
			local rk = label(card, rank .. "位", UDim2.fromOffset(100, 34), UDim2.fromOffset(88, 12), 26, COL.pink)
			rk.ZIndex = 13
			local nm = label(card, r.Name, UDim2.fromOffset(104, 26), UDim2.fromOffset(86, 48), 18, COL.ink)
			nm.TextScaled = true
			nm.ZIndex = 13
		end
	end
	-- とくべつ賞
	for _, c in self.resAwards:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local AW = {
		KO = { img = Img.Game.Crown, col = Color3.fromRGB(255, 200, 80), unit = "回" },
		Special = { img = Img.Game.Medal, col = Color3.fromRGB(190, 140, 255), unit = "回" },
		Pickup = { img = Img.Game.Bag, col = Color3.fromRGB(120, 210, 170), unit = "こ" },
		Friendly = { img = Img.Game.Chat, col = Color3.fromRGB(255, 150, 190), unit = "回" },
	}
	local awardCards = {}
	for i, a in info.awards or {} do
		local d = AW[a.Id] or AW.KO
		local card = new("Frame", { Size = UDim2.fromOffset(156, 104), BackgroundColor3 = a.UserId == player.UserId and COL.pinkL or COL.cream, ZIndex = 12, LayoutOrder = i }, self.resAwards)
		corner(card, 18)
		stroke(card, 4, d.col)
		local ic = new("ImageLabel", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(4, 2), BackgroundTransparency = 1, Image = d.img }, card)
		ic.ZIndex = 13
		local nm = label(card, a.Name, UDim2.new(1, -56, 0, 34), UDim2.fromOffset(50, 8), 22, d.col:Lerp(COL.ink, 0.35), false)
		nm.TextScaled = true
		nm.ZIndex = 13
		local face = new("ImageLabel", { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(8, 52), BackgroundColor3 = COL.lavL, Image = headshot(a.UserId), ZIndex = 13 }, card)
		corner(face, 23)
		local who = label(card, a.Who, UDim2.new(1, -66, 0, 26), UDim2.fromOffset(60, 50), 20, COL.ink)
		who.TextScaled = true
		who.ZIndex = 13
		local v = label(card, ("%d%s"):format(a.Value or 0, d.unit), UDim2.new(1, -66, 0, 22), UDim2.fromOffset(60, 76), 18, COL.lav)
		v.ZIndex = 13
		local sc = new("UIScale", { Scale = 0 }, card)
		table.insert(awardCards, sc)
	end
	if info.reason == "not_enough" then
		local n = label(self.resOthers, "人数がへったので はやめに おわったよ", UDim2.fromOffset(420, 40), UDim2.new(), 22, Color3.new(1, 1, 1), true)
		n.ZIndex = 13
		n.LayoutOrder = 99
	end
	-- チーム戦の 勝ち負け
	local T = GameConfig.Teams
	local winner = info.winner
	local myTeam = mine and mine.Team or nil
	if info.teams and T then
		self.resTeam.Visible = true
		local a, b = info.teams[1] or 0, info.teams[2] or 0
		self.resTeamScore.Text = ("%s %d  -  %d %s"):format(T[1].Icon, a, b, T[2].Icon)
		if winner and winner ~= 0 then
			self.resTeam.BackgroundColor3 = T[winner].Color
			self.resTeamText.Text = ("%s %s の かち！"):format(T[winner].Icon, T[winner].Name)
		else
			self.resTeam.BackgroundColor3 = COL.lav
			self.resTeamText.Text = "ひきわけ！"
		end
	else
		self.resTeam.Visible = false
	end
	-- じぶん
	local myRank = mine and mine.Rank or nil
	self.resGirl.Image = (myRank and myRank <= 3) and Img.Girl.Win or Img.Girl.Oops
	if myRank == 1 then
		self.resTitle.Text = "ゆうしょう！ おめでとう！"
		self.resRank.Text = "1位！"
		self.resMsg.Text = "いちばん かがやいてたよ！"
	elseif myRank and myRank <= 3 then
		self.resTitle.Text = "けっか はっぴょう！"
		self.resRank.Text = myRank .. "位！"
		self.resMsg.Text = "すごーい！ メダルゲット！"
	elseif myRank then
		self.resTitle.Text = "けっか はっぴょう！"
		self.resRank.Text = myRank .. "位"
		self.resMsg.Text = "ナイスファイト！ つぎもがんばろう"
	else
		self.resTitle.Text = "けっか はっぴょう！"
		self.resRank.Text = "おつかれさま！"
		self.resMsg.Text = ""
	end
	if info.teams and myTeam then
		if winner == myTeam then
			self.resRank.Text = "かったよ！"
			self.resMsg.Text = ("チームで かった！ %s"):format(myRank and (myRank .. "位の かつやく") or "")
			self.resGirl.Image = Img.Girl.Win
		elseif winner == 0 then
			self.resRank.Text = "ひきわけ！"
			self.resMsg.Text = "いいしょうぶだったね！"
			self.resGirl.Image = Img.Girl.Wow
		else
			self.resRank.Text = "おしかった！"
			self.resMsg.Text = "つぎは かてるよ！ がんばろう"
			self.resGirl.Image = Img.Girl.Oops
		end
	end
	self.resStats.Text = mine and ("ぽんっ %d回 ／ ぽふっ %d回"):format(mine.KOs, mine.Downs or 0) .. ((mine.TeamBonus or 0) > 0 and ("（チームボーナス +%d）"):format(mine.TeamBonus) or "") or ""
	if mine and (mine.FriendBonus or 0) > 0 then
		self.resStats.Text ..= ("　💞なかよし +%d"):format(mine.FriendBonus)
	end
	if mine and mine.Xp then
		self.resStats.Text ..= ("　⭐+%d"):format(mine.Xp)
	end
	self.resCoins.Text = "+0"
	self.roomPanel.Visible = false
	self.results.Visible = true
	-- 演出：3位 → 2位 → 1位 の順にぽんっと出る → コインが数え上がる
	task.spawn(function()
		self.fx:play("countdown")
		for _, rank in { 3, 2, 1 } do
			if self.resToken ~= token then
				return
			end
			local pd = self.podium[rank]
			if byRank[rank] then
				TweenService:Create(pd.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				self.fx:play(rank == 1 and "win" or "pop")
				task.wait(rank == 1 and 0.2 or 0.55)
			end
		end
		if self.resToken ~= token then
			return
		end
		self:_confetti(token)
		for _, sc in awardCards do
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			self.fx:play("stamp")
			task.wait(0.15)
		end
		local total = mine and mine.Reward or 0
		local steps = 20
		for i = 1, steps do
			if self.resToken ~= token then
				return
			end
			self.resCoins.Text = "+" .. math.floor(total * i / steps)
			if i % 4 == 0 then
				self.fx:play("coin")
			end
			task.wait(0.04)
		end
		-- 1位の王冠がゆれる
		local crown = self.podium[1].crown
		local t0 = os.clock()
		while self.resToken == token and self.results.Visible do
			if crown then
				crown.Rotation = math.sin((os.clock() - t0) * 4) * 10
			end
			task.wait(1 / 30)
		end
	end)
end

---------------------------------------------------------------- ガチャ
---------------------------------------------------------------- 3Dのアイテム表示（ViewportFrame でくるくる回す）
-- モデルはサーバーが ReplicatedStorage.WandModels に置く。まだ無いときは 2Dの絵で代わりに出す。
function UI:wand3d(parent: Instance, weaponId: string, size: UDim2, pos: UDim2, z: number?, opts: any?): GuiObject
	local o = opts or {}
	local folder = ReplicatedStorage:FindFirstChild("WandModels")
	local tpl = folder and folder:FindFirstChild(weaponId)
	local anchor = o.anchor or Vector2.zero
	if not tpl or not tpl:IsA("Model") then
		return new("ImageLabel", { Size = size, Position = pos, AnchorPoint = anchor, BackgroundTransparency = 1, Image = Img.Weapon[weaponId] or "", ScaleType = Enum.ScaleType.Fit, ZIndex = z or 1 }, parent)
	end
	local vp = new("ViewportFrame", {
		Size = size,
		Position = pos,
		AnchorPoint = anchor,
		BackgroundTransparency = 1,
		ZIndex = z or 1,
		Ambient = Color3.fromRGB(215, 205, 225),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
	}, parent)
	local m = (tpl :: Model):Clone()
	m:PivotTo(CFrame.new())
	local bcf, bsz = m:GetBoundingBox()
	local center = bcf.Position
	local r = math.max(bsz.Y * 0.5, math.sqrt(bsz.X * bsz.X + bsz.Z * bsz.Z) * 0.5) * 1.1
	local cam = new("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, r / math.tan(math.rad(15))), Vector3.zero)
	m.Parent = vp
	local spin = {
		vp = vp,
		m = m,
		base = CFrame.Angles(0, 0, math.rad(o.tilt or -16)),
		off = CFrame.new(-center),
		speed = o.speed or 1.1,
		t0 = math.random() * 6,
	}
	m:PivotTo(spin.base * spin.off)
	table.insert(self.spinners, spin)
	return vp
end

function UI:_spinStep()
	local t = os.clock()
	local i = 1
	while i <= #self.spinners do
		local sp = self.spinners[i]
		if not sp.vp.Parent then
			table.remove(self.spinners, i)
		else
			if sp.vp.Visible then
				sp.m:PivotTo(sp.base * CFrame.Angles(0, (t + sp.t0) * sp.speed, 0) * sp.off)
			end
			i += 1
		end
	end
end

---------------------------------------------------------------- ガチャ（入口の画面）
-- 左：キラキラのステージ（ガチャマシン＋ウルトラレアの3Dピックアップ）と 天井までのゲージ
-- 右：ラインナップ（もってる印つき）・レア度ごとの確率・大きな まわすボタン
local function gradient(p: Instance, a: Color3, b: Color3, rot: number?)
	new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new(a, b) }, p)
end

function UI:_buildGacha()
	local f = panel(self.root, UDim2.fromOffset(1080, 580), UDim2.new(0.5, 0, 0.5, 40), Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
	f.Name = "Gacha"
	f.Visible = false
	self.gacha = f
	gradient(f, Color3.fromRGB(255, 232, 244), Color3.fromRGB(232, 222, 255))
	-- タイトルのリボン（パネルから少しとびだす）
	local rib = new("Frame", { Size = UDim2.fromOffset(440, 66), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 0), BackgroundColor3 = COL.pink, ZIndex = 3 }, f)
	corner(rib, 33)
	stroke(rib, 4, Color3.new(1, 1, 1))
	gradient(rib, Color3.fromRGB(255, 160, 205), Color3.fromRGB(255, 100, 165))
	local tt = label(rib, "✨ まほうのガチャ ✨", UDim2.new(1, -30, 1, -12), UDim2.fromOffset(15, 6), 36, Color3.new(1, 1, 1), true)
	tt.TextScaled = true
	tt.ZIndex = 4
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 14), COL.lav, function()
		f.Visible = false
		self.fx:playBgm("lobby")
	end)

	-- ===== 左：ステージ
	local stage = new("Frame", { Size = UDim2.fromOffset(500, 400), Position = UDim2.fromOffset(24, 46), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true }, f)
	corner(stage, 24)
	stroke(stage, 4, Color3.new(1, 1, 1))
	gradient(stage, Color3.fromRGB(255, 250, 230), Color3.fromRGB(255, 215, 235))
	-- くるくる回る光
	local rays = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1 }, stage)
	self.gRays = rays
	for i = 1, 12 do
		local ray = new("Frame", { Size = UDim2.fromOffset(60, 900), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * 15, BackgroundColor3 = i % 2 == 0 and Color3.fromRGB(255, 225, 120) or Color3.fromRGB(255, 190, 220), BackgroundTransparency = 0.55, BorderSizePixel = 0 }, rays)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	end
	local glow = new("Frame", { Size = UDim2.fromOffset(280, 280), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25 }, stage)
	corner(glow, 140)
	-- キラキラ
	self.gStars = {}
	for i = 1, 12 do
		local st = label(stage, i % 2 == 0 and "✦" or "✧", UDim2.fromOffset(30, 30), UDim2.fromScale(0.05 + math.random() * 0.85, 0.08 + math.random() * 0.8), math.random(18, 32), i % 3 == 0 and COL.pink or COL.gold)
		self.gStars[i] = st
	end
	-- ガチャマシン
	local cap = new("ImageLabel", { Size = UDim2.fromOffset(230, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), BackgroundTransparency = 1, Image = Img.Gacha }, stage)
	self.gachaCap = cap
	-- ピックアップ（ウルトラレアを3Dで）
	local legs = {}
	for _, w in WeaponConfig.List do
		if w.Rarity == "Legendary" and not GachaConfig.Excluded[w.WeaponId] then
			table.insert(legs, w)
		end
	end
	local pk = new("Frame", { Size = UDim2.fromOffset(300, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), BackgroundColor3 = COL.gold, ZIndex = 3 }, stage)
	corner(pk, 20)
	stroke(pk, 3, Color3.new(1, 1, 1))
	gradient(pk, Color3.fromRGB(255, 225, 110), Color3.fromRGB(255, 170, 60))
	local pkl = label(pk, "ピックアップ！ ★★★★ ウルトラレア", UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), 22, Color3.new(1, 1, 1), true)
	pkl.TextScaled = true
	pkl.ZIndex = 4
	for i, w in legs do
		if i > 2 then
			break
		end
		local side = i == 1 and 0 or 1
		local box = new("Frame", { Size = UDim2.fromOffset(150, 300), Position = UDim2.new(side, side == 0 and 6 or -156, 0, 70), BackgroundTransparency = 1 }, stage)
		local vp = self:wand3d(box, w.WeaponId, UDim2.fromOffset(150, 250), UDim2.new(), 2, { tilt = side == 0 and -18 or 18, speed = side == 0 and 1 or -1 })
		vp.ZIndex = 2
		local nm = label(box, w.Name, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 246), 20, COL.ink, false)
		nm.TextScaled = true
		textStroke(nm, 3, Color3.new(1, 1, 1))
	end
	-- 天井ゲージ
	local pity = new("Frame", { Size = UDim2.fromOffset(500, 104), Position = UDim2.fromOffset(24, 456), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15 }, f)
	corner(pity, 20)
	stroke(pity, 3)
	self.pityLabel = label(pity, "", UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 6), 24, COL.ink)
	self.pityLabel.TextScaled = true
	local track = new("Frame", { Size = UDim2.new(1, -90, 0, 30), Position = UDim2.fromOffset(16, 56), BackgroundColor3 = COL.lavL }, pity)
	corner(track, 15)
	stroke(track, 3)
	self.pityFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = COL.gold, BorderSizePixel = 0 }, track)
	corner(self.pityFill, 15)
	gradient(self.pityFill, Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 215, 90), 0)
	self.pityPct = label(track, "", UDim2.fromScale(1, 1), UDim2.new(), 18, COL.ink, false)
	textStroke(self.pityPct, 2, Color3.new(1, 1, 1))
	label(pity, "🌈", UDim2.fromOffset(60, 60), UDim2.new(1, -70, 0, 40), 44, COL.ink)

	-- ===== 右：ラインナップ
	local rx = 548
	local h = label(f, "ラインナップ", UDim2.fromOffset(220, 40), UDim2.fromOffset(rx, 40), 30, COL.pink, false)
	h.TextXAlignment = Enum.TextXAlignment.Left
	textStroke(h, 3, Color3.new(1, 1, 1))
	local cnt = new("Frame", { Size = UDim2.fromOffset(170, 36), Position = UDim2.fromOffset(rx + 248, 42), BackgroundColor3 = COL.mint }, f)
	corner(cnt, 18)
	stroke(cnt, 3)
	self.gCount = label(cnt, "", UDim2.new(1, -12, 1, -6), UDim2.fromOffset(6, 3), 20, Color3.new(1, 1, 1), true)
	self.gCount.TextScaled = true
	local grid = new("Frame", { Size = UDim2.fromOffset(508, 226), Position = UDim2.fromOffset(rx, 88), BackgroundTransparency = 1 }, f)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(119, 108), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	self.gLine = {}
	local order = 0
	for li = #WeaponConfig.RarityOrder, 1, -1 do
		local rar = WeaponConfig.RarityOrder[li]
		for _, w in WeaponConfig.List do
			if w.Rarity == rar and not GachaConfig.Excluded[w.WeaponId] then
				order += 1
				local col = WeaponConfig.RarityColor[rar]
				local c = new("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = order }, grid)
				corner(c, 16)
				stroke(c, 4, col)
				new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), col:Lerp(Color3.new(1, 1, 1), 0.55)) }, c)
				new("ImageLabel", { Size = UDim2.fromOffset(74, 74), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), BackgroundTransparency = 1, Image = Img.Weapon[w.WeaponId] or "", ScaleType = Enum.ScaleType.Fit }, c)
				local st = label(c, STAR_TXT[rar], UDim2.new(1, -6, 0, 24), UDim2.new(0, 3, 1, -28), 20, col, true)
				st.TextScaled = true
				local ok = new("Frame", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -26, 0, -8), BackgroundColor3 = COL.mint, Visible = false, ZIndex = 3 }, c)
				corner(ok, 17)
				stroke(ok, 3, Color3.new(1, 1, 1))
				local okl = label(ok, "✓", UDim2.fromScale(1, 1), UDim2.new(), 24, Color3.new(1, 1, 1), true)
				okl.ZIndex = 4
				self.gLine[w.WeaponId] = ok
			end
		end
	end
	-- レア度ごとの確率（ひと目でわかる）＋ くわしく
	local chips = new("Frame", { Size = UDim2.fromOffset(508, 52), Position = UDim2.fromOffset(rx, 322), BackgroundTransparency = 1 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, chips)
	self.gChip = {}
	for i, rar in WeaponConfig.RarityOrder do
		local col = WeaponConfig.RarityColor[rar]
		local c = new("Frame", { Size = UDim2.fromOffset(96, 52), BackgroundColor3 = col, LayoutOrder = i }, chips)
		corner(c, 14)
		stroke(c, 3)
		local l = label(c, WeaponConfig.RarityName[rar], UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 3), 16, Color3.new(1, 1, 1), true)
		l.TextScaled = true
		self.gChip[rar] = label(c, "", UDim2.new(1, -8, 0, 24), UDim2.fromOffset(4, 25), 22, Color3.new(1, 1, 1), true)
	end
	local more = self:button(chips, "くわしく", UDim2.fromOffset(88, 52), UDim2.new(), COL.lav, function()
		self.oddsPop.Visible = not self.oddsPop.Visible
	end)
	more.LayoutOrder = 9
	-- まわすボタン
	local function bigBtn(x: number, w: number, top: string, cost: number, a: Color3, b: Color3, count: number, tag: string?)
		local bt = new("TextButton", { Size = UDim2.fromOffset(w, 104), Position = UDim2.fromOffset(x, 388), BackgroundColor3 = a, Text = "", AutoButtonColor = true }, f)
		corner(bt, 24)
		stroke(bt, 5)
		gradient(bt, a, b)
		local t1 = label(bt, top, UDim2.new(1, -20, 0, 50), UDim2.fromOffset(10, 8), 36, Color3.new(1, 1, 1), true)
		t1.TextScaled = true
		local cr = new("Frame", { Size = UDim2.new(1, -40, 0, 38), Position = UDim2.fromOffset(20, 58), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15 }, bt)
		corner(cr, 19)
		new("ImageLabel", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(-6, -3), BackgroundTransparency = 1, Image = Img.Coin }, cr)
		label(cr, tostring(cost), UDim2.new(1, -44, 1, 0), UDim2.fromOffset(40, 0), 28, COL.ink)
		if tag then
			local tg = new("Frame", { Size = UDim2.fromOffset(110, 34), Position = UDim2.new(1, -96, 0, -18), BackgroundColor3 = COL.pink, Rotation = 8, ZIndex = 3 }, bt)
			corner(tg, 17)
			stroke(tg, 3, Color3.new(1, 1, 1))
			local tl = label(tg, tag, UDim2.new(1, -8, 1, -4), UDim2.fromOffset(4, 2), 18, Color3.new(1, 1, 1), true)
			tl.TextScaled = true
			tl.ZIndex = 4
		end
		local sc = new("UIScale", { Scale = 1 }, bt)
		bt.Activated:Connect(function()
			self.fx:play("click")
			self:roll(count)
		end)
		return bt, sc
	end
	local b1, s1 = bigBtn(rx, 240, "1かい まわす", GachaConfig.Cost, Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 95, 160), 1)
	local b10, s10 = bigBtn(rx + 256, 252, "10かい まわす", GachaConfig.MultiCost, Color3.fromRGB(255, 215, 90), Color3.fromRGB(255, 150, 60), GachaConfig.MultiCount, "まとめて！")
	self.gBtn = { { b = b1, s = s1, cost = GachaConfig.Cost }, { b = b10, s = s10, cost = GachaConfig.MultiCost } }
	self.gNote = label(f, "", UDim2.fromOffset(508, 54), UDim2.fromOffset(rx, 504), 16, COL.ink)
	self.gNote.TextXAlignment = Enum.TextXAlignment.Left
	self.gNote.TextWrapped = true

	-- くわしい確率（ポップアップ）
	local pop = panel(f, UDim2.fromOffset(560, 470), UDim2.fromScale(0.5, 0.53), COL.cream, Vector2.new(0.5, 0.5))
	pop.Visible = false
	pop.ZIndex = 6
	self.oddsPop = pop
	local pt = label(pop, "でる確率", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 8), 28, COL.pink)
	pt.ZIndex = 7
	local px = self:button(pop, "×", UDim2.fromOffset(48, 48), UDim2.new(1, -60, 0, 10), COL.lav, function()
		pop.Visible = false
	end)
	px.ZIndex = 7
	self.oddsList = new("Frame", { Size = UDim2.new(1, -30, 1, -64), Position = UDim2.fromOffset(15, 56), BackgroundTransparency = 1, ZIndex = 7 }, pop)
	new("UIListLayout", { Padding = UDim.new(0, 2) }, self.oddsList)

	-- うごき（ひらいている間だけ）
	RunService.Heartbeat:Connect(function()
		if not f.Visible then
			return
		end
		local t = os.clock()
		rays.Rotation = t * 14
		cap.Position = UDim2.new(0.5, 0, 0.45, math.sin(t * 2.2) * 8)
		if not self.rolling then
			cap.Rotation = math.sin(t * 1.3) * 3
		end
		for i, st in self.gStars do
			st.TextTransparency = 0.15 + 0.7 * (0.5 + 0.5 * math.sin(t * 2.5 + i * 1.7))
		end
		local coins = self.state.profile and self.state.profile.Coins or 0
		for i, gb in self.gBtn do
			local can = coins >= gb.cost
			gb.s.Scale = can and (1 + 0.025 * math.sin(t * 4 + i)) or 1
			gb.b.BackgroundTransparency = can and 0 or 0.45
		end
	end)
end

function UI:loadOdds()
	if self.oddsLoaded then
		return
	end
	local r = self.net:invoke("GetOdds")
	if not r.ok then
		return
	end
	self.oddsLoaded = true
	self.state.odds = r
	local byRar = {}
	for _, row in r.rows do
		local w = WeaponConfig.get(row.WeaponId)
		byRar[row.Rarity] = (byRar[row.Rarity] or 0) + row.Chance
		local line = new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, ZIndex = 7 }, self.oddsList)
		new("ImageLabel", { Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Image = Img.Weapon[row.WeaponId] or "", ZIndex = 7 }, line)
		local l = label(line, ("%s  [%s]"):format(w and w.Name or row.WeaponId, WeaponConfig.RarityName[row.Rarity]), UDim2.new(1, -150, 1, 0), UDim2.fromOffset(46, 0), 19, COL.ink)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.ZIndex = 7
		local pc = label(line, ("%.1f%%"):format(row.Chance * 100), UDim2.fromOffset(90, 42), UDim2.new(1, -96, 0, 0), 20, WeaponConfig.RarityColor[row.Rarity], true)
		pc.ZIndex = 7
	end
	for rar, chip in self.gChip do
		chip.Text = ("%.0f%%"):format((byRar[rar] or 0) * 100)
		chip.TextScaled = true
	end
	local txt = ("※ %d回目までに ウルトラレアが かならず出るよ\n※ もっているアイテムが出たら コインにかわるよ"):format(r.pity or 0)
	self.gNote.Text = txt
	local note = label(self.oddsList, txt, UDim2.new(1, 0, 0, 56), UDim2.new(), 16, COL.ink)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.ZIndex = 7
end

function UI:setPity(n: number)
	local th = (self.state.odds and self.state.odds.pity) or GachaConfig.PityThreshold
	local left = math.max(1, th - n)
	self.pityLabel.Text = ("ウルトラレア かくていまで あと %d回！"):format(left)
	local pr = math.clamp(n / th, 0, 1)
	TweenService:Create(self.pityFill, TweenInfo.new(0.4), { Size = UDim2.fromScale(math.max(pr, 0.04), 1) }):Play()
	self.pityPct.Text = ("%d / %d"):format(math.min(n, th), th)
	self:refreshGacha()
end

function UI:refreshGacha()
	local p = self.state.profile
	local owned = p and p.OwnedWeapons or {}
	local have, total = 0, 0
	for id, ok in self.gLine do
		total += 1
		ok.Visible = not not owned[id]
		if owned[id] then
			have += 1
		end
	end
	self.gCount.Text = ("あつめた %d / %d"):format(have, total)
end

function UI:roll(count: number)
	if self.rolling then
		return
	end
	self.rolling = true
	-- ボタンを押したら カプセルが ぷるぷる
	local cap = self.gachaCap
	for i = 1, 6 do
		cap.Rotation = (i % 2 == 0) and 12 or -12
		task.wait(0.05)
	end
	cap.Rotation = 0
	local r = self.net:invoke("RollGacha", count)
	if not r.ok then
		self.rolling = false
		self:toast(ERR[r.err] or "ガチャを まわせなかったよ")
		return
	end
	self:setPity(r.pity or 0)
	self:showPulls(r.pulls, count)
end

---------------------------------------------------------------- ガチャ演出
-- 流れ：夜空に暗転 → 魔法陣がまわる → カプセルがおりてくる（いちばん良いレア度まで色が段階的に変わる）
--       → タップでわる → 光のすじ＋フラッシュ → 1回なら大きく発表／10回なら並んだカプセルを順番に開ける
-- 予告の色は「実際に出たもの」と必ず一致させる（ニセの予告はしない）
local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
local RANK_LIST = { "Common", "Rare", "Epic", "Legendary" }
local STARS = { "★", "★★", "★★★", "★★★★" }

function UI:_buildGachaFx()
	local g = new("TextButton", { Name = "GachaFx", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, self.root)
	self.gfx = g
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 238, 247), Color3.fromRGB(228, 220, 255)) }, g)
	-- 星空
	self.gfxStars = {}
	for i = 1, 40 do
		local st = label(g, i % 3 == 0 and "✦" or "·", UDim2.fromOffset(24, 24), UDim2.fromScale(math.random(), math.random() * 0.8), math.random(14, 30), i % 2 == 0 and Color3.fromRGB(255, 200, 80) or Color3.fromRGB(255, 150, 200))
		st.ZIndex = 31
		st.TextTransparency = 1
		self.gfxStars[i] = st
	end
	-- 光のすじ（中心から放射）
	local rays = new("Frame", { Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), BackgroundTransparency = 1, ZIndex = 31 }, g)
	self.gfxRays = rays
	self.gfxRayParts = {}
	for i = 1, 16 do
		local ray = new("Frame", { Size = UDim2.fromOffset(46, 1400), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * (180 / 16), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 31 }, rays)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, ray)
		self.gfxRayParts[i] = ray
	end
	-- 魔法陣
	self.gfxCircle = new("ImageLabel", { Size = UDim2.fromOffset(520, 520), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), BackgroundTransparency = 1, Image = Img.Hud.Circle, ImageTransparency = 1, ZIndex = 32 }, g)
	-- 大きいカプセル
	self.gfxCap = new("ImageLabel", { Size = UDim2.fromOffset(300, 300), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, -0.3), BackgroundTransparency = 1, Image = Img.Capsule.Common, ZIndex = 34 }, g)
	self.gfxCapScale = new("UIScale", { Scale = 1 }, self.gfxCap)
	-- 1回のときの 大きな発表
	local big = new("Frame", { Size = UDim2.fromOffset(560, 560), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 35, Visible = false }, g)
	self.gfxBig = big
	self.gfxBigScale = new("UIScale", { Scale = 1 }, big)
	-- うしろの白い光（アイテムが目立つように）
	self.gfxBigGlow = new("Frame", { Size = UDim2.fromOffset(360, 360), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, ZIndex = 35 }, big)
	corner(self.gfxBigGlow, 180)
	self.gfxBigRing = stroke(self.gfxBigGlow, 8, COL.gold)
	self.gfxBigIcon = new("Frame", { Size = UDim2.fromOffset(380, 380), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), BackgroundTransparency = 1, ZIndex = 36 }, big)
	self.gfxBigStars = label(big, "", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 360), 44, COL.gold, true)
	self.gfxBigStars.ZIndex = 36
	self.gfxBigName = label(big, "", UDim2.new(1, 0, 0, 66), UDim2.fromOffset(0, 408), 54, Color3.new(1, 1, 1), true)
	self.gfxBigName.TextScaled = true
	self.gfxBigName.ZIndex = 36
	self.gfxBigTag = label(big, "", UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 478), 34, COL.gold, true)
	self.gfxBigTag.ZIndex = 36
	-- 10回のときの ならび
	self.gfxGrid = new("Frame", { Size = UDim2.fromOffset(1000, 440), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), BackgroundTransparency = 1, ZIndex = 35, Visible = false }, g)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(180, 210), CellPadding = UDim2.fromOffset(16, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, self.gfxGrid)
	-- 大きな文字（「ウルトラレア！！」など）
	self.gfxShout = label(g, "", UDim2.new(1, 0, 0, 90), UDim2.new(0, 0, 0, 30), 70, Color3.new(1, 1, 1), true)
	self.gfxShout.TextScaled = true
	self.gfxShout.ZIndex = 37
	self.gfxShoutScale = new("UIScale", { Scale = 1 }, self.gfxShout)
	-- 案内
	self.gfxHint = label(g, "", UDim2.new(1, 0, 0, 50), UDim2.new(0, 0, 1, -170), 34, Color3.new(1, 1, 1), true)
	self.gfxHint.ZIndex = 37
	-- マスコット
	self.gfxGirl = new("ImageLabel", { Size = UDim2.fromOffset(260, 260), Position = UDim2.new(0, 10, 1, 40), BackgroundTransparency = 1, Image = Img.Girl.Wow, ZIndex = 36 }, g)
	-- フラッシュ
	self.gfxFlash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 38 }, g)
	-- ボタン
	self.gfxSkip = self:button(g, "スキップ", UDim2.fromOffset(170, 54), UDim2.new(1, -190, 0, 20), COL.lav, function()
		self.gfxSkipReq = true
	end)
	self.gfxSkip.ZIndex = 39
	self.gfxOk = self:button(g, "やったね！", UDim2.fromOffset(260, 66), UDim2.new(0.5, -270, 1, -90), COL.pink, function()
		self:_closeGachaFx()
	end)
	self.gfxAgain = self:button(g, "もう1回！", UDim2.fromOffset(260, 66), UDim2.new(0.5, 10, 1, -90), COL.gold, function()
		local c = self.gfxCount or 1
		self:_closeGachaFx()
		self:roll(c)
	end, Img.Coin)
	for _, d in g:GetDescendants() do
		if d:IsA("GuiObject") and d.ZIndex < 30 then
			d.ZIndex = 39
		end
	end
	g.MouseButton1Click:Connect(function()
		self.gfxTapped = true
	end)
end

function UI:_closeGachaFx()
	self.gfxToken = (self.gfxToken or 0) + 1
	self.gfx.Visible = false
	self.rolling = false
	if self.mode == "lobby" then
		self.gacha.Visible = true
	end
end

-- タップ（またはスキップ）を待つ。最大 secs 秒
function UI:_waitTap(token: number, secs: number): boolean
	self.gfxTapped = false
	local t0 = os.clock()
	while os.clock() - t0 < secs do
		if self.gfxToken ~= token then
			return false
		end
		if self.gfxTapped or self.gfxSkipReq then
			return true
		end
		task.wait()
	end
	return true
end

function UI:_wait(token: number, secs: number): boolean
	if self.gfxSkipReq then
		return self.gfxToken == token
	end
	local t0 = os.clock()
	while os.clock() - t0 < secs do
		if self.gfxToken ~= token then
			return false
		end
		if self.gfxSkipReq then
			return true
		end
		task.wait()
	end
	return self.gfxToken == token
end

function UI:_flash(strength: number)
	self.gfxFlash.BackgroundTransparency = 1 - strength
	TweenService:Create(self.gfxFlash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
end

function UI:_setRays(rar: string, visible: boolean)
	local col = WeaponConfig.RarityColor[rar] or Color3.new(1, 1, 1)
	for i, ray in self.gfxRayParts do
		ray.BackgroundTransparency = visible and (rar == "Legendary" and 0.45 or 0.65) or 1
		if rar == "Legendary" then
			ray.BackgroundColor3 = Color3.fromHSV((i / #self.gfxRayParts) % 1, 0.55, 1)
		else
			ray.BackgroundColor3 = col
		end
	end
end

-- 1枚のカード（10回用）
function UI:_pullCard(p: any, order: number)
	local w = WeaponConfig.get(p.WeaponId)
	local col = WeaponConfig.RarityColor[p.Rarity]
	local card = new("Frame", { BackgroundColor3 = Color3.fromRGB(255, 250, 252), LayoutOrder = order, ZIndex = 35 }, self.gfxGrid)
	corner(card, 18)
	local sk = stroke(card, 5, col)
	local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, BackgroundTransparency = 0.75, ZIndex = 35 }, card)
	corner(glow, 18)
	local capImg = new("ImageLabel", { Size = UDim2.fromOffset(150, 150), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.45, 0), BackgroundTransparency = 1, Image = Img.Capsule[p.Rarity], ZIndex = 36 }, card)
	local icon: any = self:wand3d(card, p.WeaponId, UDim2.fromOffset(140, 140), UDim2.new(0.5, 0, 0.36, 0), 36, { anchor = Vector2.new(0.5, 0.5), tilt = -16, speed = 1.2 })
	icon.ImageTransparency = 1
	local iconScale = new("UIScale", { Scale = 0.3 }, icon)
	local nm = label(card, w and w.Name or p.WeaponId, UDim2.new(1, -10, 0, 30), UDim2.new(0, 5, 0, 142), 20, COL.ink)
	nm.TextScaled = true
	nm.ZIndex = 37
	nm.TextTransparency = 1
	local stars = label(card, STARS[RANK[p.Rarity]], UDim2.new(1, -10, 0, 24), UDim2.new(0, 5, 0, 172), 20, col, true)
	stars.ZIndex = 37
	stars.TextTransparency = 1
	local badge = nil
	if p.IsNew then
		badge = new("ImageLabel", { Size = UDim2.fromOffset(66, 66), Position = UDim2.new(1, -50, 0, -18), BackgroundTransparency = 1, Image = Img.Hud.Badge, ImageTransparency = 1, ZIndex = 38 }, card)
		local nt = label(badge, "NEW", UDim2.fromScale(1, 1), UDim2.new(), 18, Color3.new(1, 1, 1), true)
		nt.ZIndex = 39
	end
	local cardScale = new("UIScale", { Scale = 0 }, card)
	return {
		card = card,
		scale = cardScale,
		open = function(fast: boolean)
			local t = fast and 0.12 or 0.3
			TweenService:Create(capImg, TweenInfo.new(t), { ImageTransparency = 1, Size = UDim2.fromOffset(210, 210) }):Play()
			TweenService:Create(icon, TweenInfo.new(t), { ImageTransparency = 0 }):Play()
			TweenService:Create(iconScale, TweenInfo.new(t * 1.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(nm, TweenInfo.new(t), { TextTransparency = 0 }):Play()
			TweenService:Create(stars, TweenInfo.new(t), { TextTransparency = 0 }):Play()
			TweenService:Create(glow, TweenInfo.new(t), { BackgroundTransparency = RANK[p.Rarity] >= 3 and 0.45 or 0.8 }):Play()
			if badge then
				TweenService:Create(badge, TweenInfo.new(t), { ImageTransparency = 0 }):Play()
			end
			if not p.IsNew then
				local rf = label(card, ("+%d"):format(p.Refund or 0) .. (p.Stars and (" ✨%d"):format(p.Stars) or ""), UDim2.fromOffset(80, 30), UDim2.new(1, -86, 0, 6), 22, COL.gold, true)
				rf.ZIndex = 38
			end
			sk.Thickness = RANK[p.Rarity] >= 3 and 8 or 5
		end,
	}
end

function UI:showPulls(pulls: { any }, count: number?)
	self.gfxToken = (self.gfxToken or 0) + 1
	local token = self.gfxToken
	self.gfxCount = count or #pulls
	self.gfxSkipReq = false
	self.gacha.Visible = false
	local g = self.gfx
	-- いちばん良いレア度
	local best = "Common"
	for _, p in pulls do
		if RANK[p.Rarity] > RANK[best] then
			best = p.Rarity
		end
	end
	-- 初期化
	for _, c in self.gfxGrid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	g.Visible = true
	g.BackgroundTransparency = 1
	self.gfxBig.Visible = false
	self.gfxGrid.Visible = false
	self.gfxOk.Visible = false
	self.gfxAgain.Visible = false
	self.gfxSkip.Visible = true
	self.gfxShout.Text = ""
	self.gfxHint.Text = ""
	self.gfxGirl.Position = UDim2.new(0, 10, 1, 40)
	self:_setRays(best, false)
	self.gfxCircle.ImageTransparency = 1
	self.gfxCap.Image = Img.Capsule.Common
	self.gfxCap.Position = UDim2.fromScale(0.5, -0.3)
	self.gfxCap.Rotation = 0
	self.gfxCap.ImageTransparency = 0
	self.gfxCapScale.Scale = 1
	for _, st in self.gfxStars do
		st.TextTransparency = 1
	end
	-- 毎フレームの動き（魔法陣・光・星のまたたき）
	task.spawn(function()
		local t0 = os.clock()
		while self.gfxToken == token do
			local t = os.clock() - t0
			self.gfxCircle.Rotation = t * 40
			self.gfxRays.Rotation = t * 18
			for i, st in self.gfxStars do
				if st.TextTransparency < 1 then
					st.TextTransparency = 0.2 + 0.6 * (0.5 + 0.5 * math.sin(t * 3 + i))
				end
			end
			if best == "Legendary" then
				self.gfxShout.TextColor3 = Color3.fromHSV((t * 0.6) % 1, 0.5, 1)
			end
			task.wait()
		end
	end)
	task.spawn(function()
		-- ① 暗転して夜空
		self.fx:play("gacha")
		TweenService:Create(g, TweenInfo.new(0.35), { BackgroundTransparency = 0 }):Play()
		for _, st in self.gfxStars do
			st.TextTransparency = 0.6
		end
		if not self:_wait(token, 0.35) then
			return
		end
		-- ② 魔法陣が あらわれる
		TweenService:Create(self.gfxCircle, TweenInfo.new(0.5), { ImageTransparency = 0.45 }):Play()
		-- ③ カプセルが ふわっと おりてくる
		TweenService:Create(self.gfxCap, TweenInfo.new(0.8, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		if not self:_wait(token, 0.8) then
			return
		end
		-- ④ いちばん良いレア度まで、色が1段ずつ かわる（ほんとうに出たぶんだけ）
		for lv = 2, RANK[best] do
			if self.gfxSkipReq then
				break
			end
			if not self:_wait(token, 0.45) then
				return
			end
			local rar = RANK_LIST[lv]
			self.gfxCap.Image = Img.Capsule[rar]
			self.gfxCapScale.Scale = 1.25
			TweenService:Create(self.gfxCapScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			self:_flash(0.35)
			self.fx:play("pop", 1 + lv * 0.12)
		end
		self.gfxCap.Image = Img.Capsule[best]
		-- ⑤ タップしてね
		self.gfxHint.Text = "👆 タップして あけてね！"
		local shaking = true
		task.spawn(function()
			local i = 0
			while shaking and self.gfxToken == token do
				i += 1
				self.gfxCap.Rotation = (i % 2 == 0) and 8 or -8
				task.wait(0.09)
			end
			self.gfxCap.Rotation = 0
		end)
		if not self:_waitTap(token, 6) then
			return
		end
		shaking = false
		self.gfxHint.Text = ""
		-- ⑥ ぱかっ！ 光のすじ＋フラッシュ
		TweenService:Create(self.gfxCapScale, TweenInfo.new(0.18), { Scale = 1.6 }):Play()
		TweenService:Create(self.gfxCap, TweenInfo.new(0.18), { ImageTransparency = 1 }):Play()
		self:_flash(1)
		self:_setRays(best, true)
		self.fx:play("crack")
		if RANK[best] >= 3 then
			self.fx:play(best == "Legendary" and "legend" or "fanfare")
		end
		if best == "Legendary" then
			self.fx:play("fanfare")
		end
		if RANK[best] >= 3 then
			self.gfxShout.Text = best == "Legendary" and "ウルトラレア！！" or "スーパーレア！"
			self.gfxShout.TextColor3 = WeaponConfig.RarityColor[best]
			self.gfxShoutScale.Scale = 0.2
			TweenService:Create(self.gfxShoutScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(self.gfxGirl, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, 10, 1, -250) }):Play()
		end
		if not self:_wait(token, RANK[best] >= 3 and 0.9 or 0.4) then
			return
		end
		if #pulls == 1 then
			-- ⑦a 1回：大きく発表
			local p = pulls[1]
			local w = WeaponConfig.get(p.WeaponId)
			for _, c in self.gfxBigIcon:GetChildren() do
				c:Destroy()
			end
			self:wand3d(self.gfxBigIcon, p.WeaponId, UDim2.fromScale(1, 1), UDim2.new(), 36, { tilt = -14, speed = 1.4 })
			self.gfxBigRing.Color = WeaponConfig.RarityColor[p.Rarity]
			-- 見やすいように 魔法陣と光は うすく
			TweenService:Create(self.gfxCircle, TweenInfo.new(0.4), { ImageTransparency = 0.8 }):Play()
			self:_setRays(best, false)
			self.gfxBigStars.Text = STARS[RANK[p.Rarity]] .. "  " .. (WeaponConfig.RarityName[p.Rarity] or "")
			self.gfxBigStars.TextColor3 = WeaponConfig.RarityColor[p.Rarity]
			self.gfxBigName.Text = w and w.Name or p.WeaponId
			self.gfxBigTag.Text = p.IsNew and "✨ NEW！ はじめて ゲット！ ✨" or (("もってたので コイン +%d"):format(p.Refund or 0) .. (p.Stars and ("　✨キラキラ %d/5"):format(p.Stars) or ""))
			self.gfxBigScale.Scale = 0.1
			self.gfxBig.Visible = true
			TweenService:Create(self.gfxBigScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			self.gfxShout.Text = RANK[p.Rarity] >= 3 and self.gfxShout.Text or ""
			if p.IsNew then
				self.fx:play("newitem")
			end
		else
			-- ⑦b 10回：カプセルが ならんで、順番に ひらく（良いものほど ためる）
			self:_setRays(best, false)
			self.gfxShout.Text = ""
			self.gfxGrid.Visible = true
			local cards = {}
			for i, p in pulls do
				cards[i] = self:_pullCard(p, i)
			end
			for i, c in cards do
				TweenService:Create(c.scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				if not self.gfxSkipReq then
					self:_wait(token, 0.05)
				end
			end
			self.gfxHint.Text = "👆 タップで ぜんぶ ひらくよ"
			self.gfxTapped = false
			for i, p in pulls do
				if self.gfxToken ~= token then
					return
				end
				local fast = self.gfxSkipReq or self.gfxTapped
				local lv = RANK[p.Rarity]
				if not fast and lv >= 3 then
					-- ためて… ぱかっ
					local sc = cards[i].scale
					for k = 1, 4 do
						sc.Scale = (k % 2 == 0) and 1.08 or 0.95
						self:_wait(token, 0.08)
					end
					sc.Scale = 1
					self:_flash(lv == 4 and 0.9 or 0.5)
					self.fx:play(lv == 4 and "legend" or "pop")
					if lv == 4 then
						self.gfxShout.Text = "ウルトラレア！！"
						self.gfxShoutScale.Scale = 0.2
						TweenService:Create(self.gfxShoutScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
						TweenService:Create(self.gfxGirl, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, 10, 1, -250) }):Play()
					end
				elseif not fast then
					self.fx:play("click", 1 + lv * 0.1)
				end
				cards[i].open(fast)
				if not fast then
					self:_wait(token, lv >= 3 and 0.6 or 0.22)
				end
			end
			self.gfxHint.Text = ""
		end
		-- ⑧ おわり
		self.gfxSkip.Visible = false
		self.gfxOk.Visible = true
		self.gfxAgain.Visible = true
		local againL = self.gfxAgain:FindFirstChild("Label") :: TextLabel?
		if againL then
			againL.Text = self.gfxCount == 10 and "もう10回！" or "もう1回！"
		end
	end)
end

---------------------------------------------------------------- アイテム一覧（上：くわしく／下：横スクロールのならび）
local STAR_N = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
-- 強さを 1〜5 のハートで（子どもが見てわかるように）
local function hearts(v: number, lo: number, hi: number): number
	return math.clamp(math.floor((v - lo) / (hi - lo) * 4 + 0.5) + 1, 1, 5)
end

function UI:_buildItems()
	local f = panel(self.root, UDim2.fromOffset(1000, 600), UDim2.fromScale(0.5, 0.53), COL.lavL, Vector2.new(0.5, 0.5))
	f.Name = "Items"
	f.Visible = false
	self.items = f
	label(f, "まほうのアイテム", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 8), 36, COL.lav, false)
	self.itemCount = label(f, "", UDim2.fromOffset(240, 36), UDim2.fromOffset(24, 16), 22, COL.pink)
	self.itemCount.TextXAlignment = Enum.TextXAlignment.Left
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 10), COL.pink, function()
		f.Visible = false
	end)
	-- くわしく（えらんだもの）
	local d = panel(f, UDim2.new(1, -40, 0, 290), UDim2.fromOffset(20, 66), Color3.new(1, 1, 1))
	self.itemDetail = d
	self.itemGlow = new("Frame", { Size = UDim2.fromOffset(270, 270), Position = UDim2.fromOffset(10, 10), BackgroundColor3 = COL.pinkL }, d)
	corner(self.itemGlow, 135)
	self.itemBig = new("ImageLabel", { Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(20, 20), BackgroundTransparency = 1 }, d)
	self.itemQ = label(d, "？", UDim2.fromOffset(250, 250), UDim2.fromOffset(20, 20), 120, Color3.new(1, 1, 1), true)
	self.itemName = label(d, "", UDim2.fromOffset(600, 56), UDim2.fromOffset(300, 14), 42, COL.ink)
	self.itemName.TextXAlignment = Enum.TextXAlignment.Left
	self.itemRar = label(d, "", UDim2.fromOffset(600, 36), UDim2.fromOffset(300, 70), 28, COL.pink, true)
	self.itemRar.TextXAlignment = Enum.TextXAlignment.Left
	self.itemStats = {}
	for i, nm in { "いりょく", "れんしゃ", "とどく" } do
		local y = 116 + (i - 1) * 44
		local l = label(d, nm, UDim2.fromOffset(120, 40), UDim2.fromOffset(300, y), 24, COL.ink)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local hs = {}
		for k = 1, 5 do
			hs[k] = new("ImageLabel", { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(420 + (k - 1) * 42, y + 1), BackgroundTransparency = 1, Image = Img.Hud.Heart }, d)
		end
		self.itemStats[i] = hs
	end
	self.itemEquip = self:button(d, "そうびする", UDim2.fromOffset(300, 70), UDim2.new(1, -320, 1, -86), COL.pink, function()
		local id = self.itemSel
		local w = id and WeaponConfig.get(id)
		local p = self.state.profile
		if not w or not p or not (p.OwnedWeapons and p.OwnedWeapons[id]) then
			self:open("gacha")
			return
		end
		if p.EquippedWeaponId == id then
			return
		end
		local r = self.net:invoke("EquipWeapon", id)
		if r.ok then
			p.EquippedWeaponId = id
			self.fx:play("equip")
			self:refreshItems()
			self:toast(r.nextMatch and "つぎのバトルから つかえるよ" or (w.Name .. " を そうびしたよ！"))
		else
			self:toast(ERR[r.err] or "そうびできなかったよ")
		end
	end)
	-- 下：横スクロール
	local strip = new("ScrollingFrame", {
		Size = UDim2.new(1, -40, 0, 210),
		Position = UDim2.fromOffset(20, 370),
		BackgroundTransparency = 1,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 10,
		ScrollBarImageColor3 = COL.pink,
		ElasticBehavior = Enum.ElasticBehavior.Always,
	}, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center }, strip)
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, strip)
	self.itemCards = {}
	for i, w in WeaponConfig.List do
		local col = WeaponConfig.RarityColor[w.Rarity]
		local card = new("TextButton", { Size = UDim2.fromOffset(160, 186), BackgroundColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true, LayoutOrder = i }, strip)
		corner(card, 18)
		local sk = stroke(card, 5, col)
		local band = new("Frame", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -30), BackgroundColor3 = col }, card)
		corner(band, 14)
		local st = label(band, string.rep("★", STAR_N[w.Rarity]), UDim2.fromScale(1, 1), UDim2.new(), 20, Color3.new(1, 1, 1), true)
		st.TextScaled = true
		local icon = new("ImageLabel", { Size = UDim2.fromOffset(120, 120), Position = UDim2.new(0.5, -60, 0, 6), BackgroundTransparency = 1, Image = Img.Weapon[w.WeaponId] or "" }, card)
		local q = label(card, "？", UDim2.fromOffset(120, 120), UDim2.new(0.5, -60, 0, 6), 64, Color3.new(1, 1, 1), true)
		local nm = label(card, w.Name, UDim2.new(1, -10, 0, 26), UDim2.fromOffset(5, 126), 18, COL.ink)
		nm.TextScaled = true
		local eq = new("Frame", { Size = UDim2.fromOffset(78, 30), Position = UDim2.new(1, -70, 0, -10), BackgroundColor3 = COL.gold, Visible = false, ZIndex = 3 }, card)
		corner(eq, 15)
		stroke(eq, 3)
		local et = label(eq, "そうび中", UDim2.fromScale(1, 1), UDim2.new(), 15, Color3.new(1, 1, 1), true)
		et.ZIndex = 4
		card.MouseButton1Click:Connect(function()
			self.fx:play("click")
			self:selectItem(w.WeaponId)
		end)
		self.itemCards[w.WeaponId] = { card = card, stroke = sk, icon = icon, q = q, name = nm, eq = eq }
	end
end

function UI:selectItem(id: string)
	self.itemSel = id
	local p = self.state.profile
	local w = WeaponConfig.get(id)
	if not w then
		return
	end
	local owned = p and p.OwnedWeapons and p.OwnedWeapons[id]
	local col = WeaponConfig.RarityColor[w.Rarity]
	self.itemBig.Image = Img.Weapon[id] or ""
	self.itemBig.ImageColor3 = owned and Color3.new(1, 1, 1) or Color3.fromRGB(70, 50, 90)
	self.itemQ.Visible = not owned
	self.itemGlow.BackgroundColor3 = col
	self.itemGlow.BackgroundTransparency = owned and 0.6 or 0.85
	self.itemName.Text = owned and w.Name or (w.Name .. "（まだ もってない）")
	local kira = owned and p.Stars and p.Stars[id] or 0
	self.itemRar.Text = string.rep("★", STAR_N[w.Rarity]) .. "  " .. (WeaponConfig.RarityName[w.Rarity] or "") .. (kira > 0 and ("　✨キラキラ %d/5"):format(kira) or "")
	self.itemRar.TextColor3 = col
	local vals = {
		hearts(w.Damage * w.Pellets, 9, 70),
		hearts(w.FireRate, 1, 10),
		hearts(w.Range, 70, 400),
	}
	for i, hs in self.itemStats do
		for k, h in hs do
			h.Image = k <= vals[i] and Img.Hud.Heart or Img.Hud.HeartEmpty
		end
	end
	local lab = self.itemEquip:FindFirstChild("Label") :: TextLabel?
	if not owned then
		if lab then
			lab.Text = "ガチャで ゲット！"
		end
		self.itemEquip.BackgroundColor3 = COL.lav
	elseif p.EquippedWeaponId == id then
		if lab then
			lab.Text = "そうび中 ♡"
		end
		self.itemEquip.BackgroundColor3 = COL.gold
	else
		if lab then
			lab.Text = "そうびする"
		end
		self.itemEquip.BackgroundColor3 = COL.pink
	end
	for cid, c in self.itemCards do
		local on = cid == id
		c.stroke.Thickness = on and 9 or 5
		c.card.BackgroundColor3 = on and COL.pinkL or Color3.new(1, 1, 1)
	end
end

function UI:refreshItems()
	local p = self.state.profile
	if not p then
		return
	end
	local n = 0
	for id, c in self.itemCards do
		local owned = p.OwnedWeapons and p.OwnedWeapons[id]
		if owned then
			n += 1
		end
		c.icon.ImageColor3 = owned and Color3.new(1, 1, 1) or Color3.fromRGB(70, 50, 90)
		c.icon.ImageTransparency = owned and 0 or 0.3
		c.q.Visible = not owned
		c.eq.Visible = p.EquippedWeaponId == id
	end
	self.itemCount.Text = ("あつめた数 %d / %d"):format(n, #WeaponConfig.List)
	self:selectItem(self.itemSel or p.EquippedWeaponId or WeaponConfig.List[1].WeaponId)
end

---------------------------------------------------------------- せってい
function UI:_buildSettings()
	local f = panel(self.root, UDim2.fromOffset(520, 440), UDim2.fromScale(0.5, 0.52), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Settings"
	f.Visible = false
	self.settings = f
	label(f, "せってい", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 36, COL.pink)
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.lav, function()
		f.Visible = false
	end)
	local function row(y: number, title: string, get: () -> string, minus: () -> (), plus: () -> ())
		local l = label(f, title, UDim2.fromOffset(200, 50), UDim2.fromOffset(20, y), 24, COL.ink)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local v = label(f, get(), UDim2.fromOffset(110, 50), UDim2.fromOffset(300, y), 26, COL.pink)
		self:button(f, "－", UDim2.fromOffset(60, 50), UDim2.fromOffset(234, y), COL.lav, function()
			minus()
			v.Text = get()
		end)
		self:button(f, "＋", UDim2.fromOffset(60, 50), UDim2.fromOffset(414, y), COL.pink, function()
			plus()
			v.Text = get()
		end)
		return v
	end
	local function S()
		return self.state.profile and self.state.profile.Settings or { Sensitivity = 0.5, Volume = 0.7, AimAssist = true, ControlMode = "Tap" }
	end
	local function push(t)
		task.spawn(function()
			local r = self.net:invoke("UpdateSettings", t)
			if r.ok and self.state.profile then
				self.state.profile.Settings = r.Settings
				self:applySettings()
			end
		end)
	end
	self.sensV = row(90, "カメラのはやさ", function()
		return ("%d"):format(math.round(S().Sensitivity * 10))
	end, function()
		local s = S()
		s.Sensitivity = math.clamp(math.round(s.Sensitivity * 10 - 1) / 10, 0.1, 1)
		push({ Sensitivity = s.Sensitivity })
	end, function()
		local s = S()
		s.Sensitivity = math.clamp(math.round(s.Sensitivity * 10 + 1) / 10, 0.1, 1)
		push({ Sensitivity = s.Sensitivity })
	end)
	self.volV = row(160, "おとの大きさ", function()
		return ("%d"):format(math.round(S().Volume * 10))
	end, function()
		local s = S()
		s.Volume = math.clamp(math.round(s.Volume * 10 - 1) / 10, 0, 1)
		self.fx:setVolume(s.Volume)
		push({ Volume = s.Volume })
	end, function()
		local s = S()
		s.Volume = math.clamp(math.round(s.Volume * 10 + 1) / 10, 0, 1)
		self.fx:setVolume(s.Volume)
		push({ Volume = s.Volume })
	end)
	local modeL = label(f, "スマホのそうさ", UDim2.fromOffset(200, 50), UDim2.fromOffset(20, 230), 24, COL.ink)
	modeL.TextXAlignment = Enum.TextXAlignment.Left
	self.modeBtn = self:button(f, "タップ", UDim2.fromOffset(240, 50), UDim2.fromOffset(234, 230), COL.pink, function()
		local s = S()
		s.ControlMode = (s.ControlMode == "Shoot") and "Tap" or "Shoot"
		self:applySettings()
		push({ ControlMode = s.ControlMode })
	end)
	self.modeHint = label(f, "", UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, 282), 16, COL.lav)
	self.modeHint.TextXAlignment = Enum.TextXAlignment.Left
	local aimL = label(f, "ねらいサポート", UDim2.fromOffset(200, 50), UDim2.fromOffset(20, 316), 24, COL.ink)
	aimL.TextXAlignment = Enum.TextXAlignment.Left
	self.aimBtn = self:button(f, "ON", UDim2.fromOffset(240, 50), UDim2.fromOffset(234, 316), COL.mint, function()
		local s = S()
		s.AimAssist = not s.AimAssist
		self:applySettings()
		push({ AimAssist = s.AimAssist })
	end)
	self.saveNote = label(f, "", UDim2.new(1, -40, 0, 50), UDim2.fromOffset(20, 376), 16, COL.ink)
end

function UI:applySettings()
	local p = self.state.profile
	if not p then
		return
	end
	local s = p.Settings
	self.fx:setVolume(s.Volume)
	self.ctx.fps:setSensitivity(s.Sensitivity)
	local lab = self.aimBtn:FindFirstChild("Label") :: TextLabel
	lab.Text = s.AimAssist and "ON" or "OFF"
	self.aimBtn.BackgroundColor3 = s.AimAssist and COL.mint or COL.grey
	self.sensV.Text = ("%d"):format(math.round(s.Sensitivity * 10))
	local shoot = s.ControlMode == "Shoot"
	local ml = self.modeBtn:FindFirstChild("Label") :: TextLabel
	ml.Text = shoot and "シューティング" or "タップ"
	self.modeBtn.BackgroundColor3 = shoot and COL.aqua or COL.pink
	self.modeHint.Text = shoot and "まん中の まとで ねらって、撃つボタンで ぽんっ！" or "あいてを タップすると そこへ 魔法が とぶよ"
	self.ctx.fps:setMode(s.ControlMode or "Tap")
	self:_controlVis()
	self.volV.Text = ("%d"):format(math.round(s.Volume * 10))
	self.saveNote.Text = p.SaveBlocked and "⚠ いまは データが保存されません（入り直すと直ることがあります）" or ""
end

---------------------------------------------------------------- お知らせ
function UI:_buildToast()
	local t = new("TextLabel", {
		Size = UDim2.fromOffset(620, 54),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 110),
		BackgroundColor3 = COL.cream,
		Font = Enum.Font.FredokaOne,
		TextSize = 24,
		TextColor3 = COL.ink,
		TextWrapped = true,
		Visible = false,
		ZIndex = 20,
	}, self.root)
	corner(t, 27)
	stroke(t, 4, COL.pink)
	self.toastL = t
end

function UI:toast(text: string, secs: number?)
	self.toastL.Text = text
	self.toastL.Visible = true
	self.fx:play("notice")
	local id = (self._toastId or 0) + 1
	self._toastId = id
	task.delay(secs or 2.5, function()
		if self._toastId == id then
			self.toastL.Visible = false
		end
	end)
end

---------------------------------------------------------------- 画面切り替え
function UI:open(which: string)
	if self.mode == "match" then
		return
	end
	self.host.Visible = false
	self.gacha.Visible = which == "gacha"
	self.items.Visible = which == "items"
	self.settings.Visible = which == "settings"
	self.missions.Visible = which == "missions"
	self.costume.Visible = which == "costume"
	self.pass.Visible = which == "pass"
	if which == "pass" then
		self:refreshPass()
	end
	if which == "costume" then
		self.tryId = nil
		self.costumeHint.Text = "👀 アイテムの 絵を タップすると ためしに きられるよ"
		self:refreshCostume()
		self:_refreshMirror()
	end
	self.fx:playBgm(which == "gacha" and "gacha" or "lobby")
	if which == "gacha" then
		self:loadOdds()
		self:setPity(self.state.profile and self.state.profile.PityCount or 0)
	elseif which == "items" then
		self:refreshItems()
	elseif which == "settings" then
		self:applySettings()
	end
end

function UI:showMode(mode: string)
	self.mode = mode
	local inMatch = mode == "match"
	self.hud.Visible = inMatch
	self.top.Visible = not inMatch
	self:_lobbyVis(not inMatch and self.state.myRoom == nil)
	self.roomPanel.Visible = not inMatch and self.state.myRoom ~= nil
	self.gacha.Visible = false
	self.items.Visible = false
	self.settings.Visible = false
	self.missions.Visible = false
	self.costume.Visible = false
	self.pass.Visible = false
	self.photoBtn.Visible = false
	self.login.Visible = self.login.Visible and not inMatch
	self:_controlVis()
	self.stampBtn.Visible = true
	self:clearBonus()
	if inMatch then
		self.results.Visible = false
		self:setHp(GameConfig.MaxHealth)
		self:setDown(false)
	end
end

return UI
