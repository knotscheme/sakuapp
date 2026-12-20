--!strict
-- 画面：ロビー（部屋カード n/6・ステージ・状態）、待合室、試合中HUD、結果、ガチャ（確率表示つき）、
-- アイテム一覧（そうび）、せってい、お知らせ。
-- 1280×720 を基準に UIScale で拡大縮小（スマホでも同じ見た目）。
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Img = require(Shared:WaitForChild("Img"))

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

	self:_buildTop()
	self:_buildLobby()
	self:_buildRoom()
	self:_buildHud()
	self:_buildResults()
	self:_buildGacha()
	self:_buildItems()
	self:_buildSettings()
	self:_buildToast()
	self:showMode("lobby")
	return self
end

---------------------------------------------------------------- 上のバー（コイン・ボタン）
function UI:_buildTop()
	local top = new("Frame", { Name = "Top", Size = UDim2.new(1, 0, 0, 90), BackgroundTransparency = 1 }, self.root)
	self.top = top
	-- タイトル（ロゴ台座＋文字）
	local logo = new("ImageLabel", { Size = UDim2.fromOffset(300, 108), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1, Image = Img.Logo, ScaleType = Enum.ScaleType.Fit }, top)
	local t = label(logo, "マジカル☆ぽんぽん", UDim2.new(0.62, 0, 0.42, 0), UDim2.new(0.19, 0, 0.22, 0), 30, COL.pink, false)
	textStroke(t, 3, Color3.new(1, 1, 1))
	t.TextScaled = true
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
	local f = panel(self.root, UDim2.fromOffset(760, 430), UDim2.fromScale(0.5, 0.52), COL.cream, Vector2.new(0.5, 0.5))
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
	self:button(f, "募集する！", UDim2.fromOffset(300, 64), UDim2.fromOffset(18, 350), COL.pink, function()
		local r = self.net:invoke("CreateRoom", self.hostRoomId, self.hostStage, self.hostMax)
		if r.ok then
			self.host.Visible = false
		else
			self:toast(ERR[r.err] or "つくれなかったよ")
		end
	end, Img.Room.Megaphone)
	self:button(f, "やめる", UDim2.fromOffset(180, 64), UDim2.new(1, -198, 0, 350), COL.grey, function()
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
end

function UI:openHost(roomId: number)
	if self.mode ~= "lobby" or self.state.myRoom then
		return
	end
	self.hostRoomId = roomId
	self.gacha.Visible = false
	self.items.Visible = false
	self.settings.Visible = false
	self:_refreshHost()
	self.host.Visible = true
end

---------------------------------------------------------------- 待合室（親：スタート／子：じゅんびOK）
function UI:_buildRoom()
	local f = panel(self.root, UDim2.fromOffset(460, 400), UDim2.new(1, -24, 0.5, 30), COL.cream, Vector2.new(1, 0.5))
	f.Name = "Room"
	self.roomPanel = f
	self.roomTitle = label(f, "", UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, 10), 26, COL.pink)
	self.roomTitle.TextScaled = true
	self.roomStatus = label(f, "", UDim2.new(1, -24, 0, 34), UDim2.fromOffset(12, 52), 22, COL.ink)
	self.roomStatus.TextScaled = true
	self.roomMembers = label(f, "", UDim2.new(1, -24, 0, 210), UDim2.fromOffset(12, 92), 21, COL.ink)
	self.roomMembers.TextYAlignment = Enum.TextYAlignment.Top
	self.roomMembers.TextXAlignment = Enum.TextXAlignment.Left
	self.startBtn = self:button(f, "スタート！", UDim2.fromOffset(240, 64), UDim2.fromOffset(14, 320), COL.pink, function()
		local r = self.net:invoke("StartNow")
		if not r.ok then
			self:toast(ERR[r.err] or "まだ はじめられないよ")
		end
	end, Img.Room.Start)
	self.readyBtn = self:button(f, "じゅんびOK！", UDim2.fromOffset(240, 64), UDim2.fromOffset(14, 320), COL.mint, function()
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
	self:button(f, "でる", UDim2.fromOffset(170, 64), UDim2.fromOffset(272, 320), COL.lav, function()
		self.net:invoke("LeaveRoom")
		self.state.myRoom = nil
		self:refreshMyRoom(nil)
	end, Img.Room.Exit)
	f.Visible = false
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
	self.roomPanel.Visible = self.mode == "lobby"
	self:_lobbyVis(false)
	local st = StageConfig.ById[info.StageId]
	local isHost = info.HostUserId == player.UserId
	self.roomTitle.Text = ("%s %s（%s のおへや）"):format(st and st.Emoji or "", info.StageName, info.HostName or "?")
	local need = GameConfig.MinPlayers - info.Count
	local meReady = false
	local names = {}
	for _, m in info.Members do
		local mark
		if m.Host then
			mark = "👑 "
		elseif m.Ready then
			mark = "✅ "
		else
			mark = "⏳ "
		end
		if m.UserId == player.UserId then
			meReady = m.Ready
		end
		table.insert(names, mark .. m.Name .. (m.Host and "（おや）" or (m.Ready and "  じゅんびOK" or "  じゅんび中…")))
	end
	self.roomMembers.Text = ("%d / %d 人\n"):format(info.Count, info.Max) .. table.concat(names, "\n")
	if info.State == "Recruiting" then
		if need > 0 then
			self.roomStatus.Text = ("あと %d 人 まってるよ…"):format(need)
		elseif not info.AllReady then
			self.roomStatus.Text = "みんなの じゅんびを まってるよ"
		else
			self.roomStatus.Text = isHost and "みんな じゅんびOK！ スタートしてね" or "おやの スタートを まってるよ"
		end
	elseif info.State == "Countdown" then
		self.roomStatus.Text = ("はじまるまで %d"):format(info.TimeLeft)
		if info.TimeLeft <= 3 and info.TimeLeft > 0 then
			self.fx:play("countdown")
		end
	elseif info.State == "Results" then
		self.roomStatus.Text = "つぎのバトルの じゅんびをしてね"
	else
		self.roomStatus.Text = "バトル中！"
	end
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
		rl.Text = meReady and "じゅんびやめる" or "じゅんびOK！"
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
	-- スコア表
	local sb = panel(hud, UDim2.fromOffset(260, 200), UDim2.new(1, -276, 0, 96), COL.cream)
	sb.BackgroundTransparency = 0.15
	self.scoreLabel = label(sb, "", UDim2.new(1, -20, 1, -16), UDim2.fromOffset(10, 8), 20, COL.ink)
	self.scoreLabel.TextXAlignment = Enum.TextXAlignment.Left
	self.scoreLabel.TextYAlignment = Enum.TextYAlignment.Top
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
	local ammoBox = panel(hud, UDim2.fromOffset(220, 72), UDim2.new(1, -240, 1, -92), COL.cream)
	self.ammoLabel = label(ammoBox, "12 / 12", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 36, COL.ink)
	self.reloadBar = new("Frame", { Size = UDim2.new(0, 0, 0, 8), Position = UDim2.new(0, 10, 1, -14), BackgroundColor3 = COL.pink, BorderSizePixel = 0 }, ammoBox)
	corner(self.reloadBar, 4)
	-- タッチ用ボタン
	local touch = new("Frame", { Name = "Touch", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, hud)
	self.touchFrame = touch
	local fireBtn = new("ImageButton", { Size = UDim2.fromOffset(150, 150), Position = UDim2.new(1, -190, 1, -290), BackgroundTransparency = 1, Image = Img.Fire }, touch)
	fireBtn.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			self.ctx.fps:setFiring(true)
		end
	end)
	fireBtn.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			self.ctx.fps:setFiring(false)
		end
	end)
	local rl = new("ImageButton", { Size = UDim2.fromOffset(90, 90), Position = UDim2.new(1, -320, 1, -200), BackgroundTransparency = 1, Image = Img.Reload }, touch)
	rl.Activated:Connect(function()
		self.ctx.fps:reload()
	end)
	-- スタンプ
	local stampBtn = new("ImageButton", { Size = UDim2.fromOffset(76, 76), Position = UDim2.new(1, -100, 0.5, -60), BackgroundTransparency = 1, Image = Img.Stamp }, self.root)
	self.stampBtn = stampBtn
	local row = new("Frame", { Size = UDim2.fromOffset(180, 6 * 50), Position = UDim2.new(1, -290, 0.5, -170), BackgroundTransparency = 1, Visible = false }, self.root)
	new("UIListLayout", { Padding = UDim.new(0, 6) }, row)
	for i, s in GameConfig.Stamps do
		self:button(row, s, UDim2.fromOffset(170, 44), UDim2.new(), COL.pink, function()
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

function UI:addFeed(text: string)
	local f = new("Frame", { Size = UDim2.fromOffset(400, 34), BackgroundColor3 = COL.cream, BackgroundTransparency = 0.1 }, self.feed)
	corner(f, 17)
	stroke(f, 3, COL.pink)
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

function UI:setScoreboard(rows: { any })
	self.state.scoreboard = rows
	local lines = {}
	for i, r in rows do
		if i <= 6 then
			local me = r.UserId == player.UserId and "▶ " or ""
			local crown = i == 1 and "👑" or tostring(i) .. "."
			table.insert(lines, ("%s%s %s  %d"):format(me, crown, r.Name, r.Score))
		end
	end
	self.scoreLabel.Text = "ぽんっ！した数\n" .. table.concat(lines, "\n")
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

function UI:startTimer(secs: number)
	self.matchEnd = os.clock() + secs
	if self._timerConn then
		self._timerConn:Disconnect()
	end
	self._timerConn = game:GetService("RunService").Heartbeat:Connect(function()
		local left = math.max(0, math.ceil((self.matchEnd or 0) - os.clock()))
		self.timer.Text = ("%d:%02d"):format(left // 60, left % 60)
		self.timer.TextColor3 = left <= 10 and Color3.fromRGB(255, 80, 120) or COL.pink
	end)
end

---------------------------------------------------------------- 結果
function UI:_buildResults()
	local f = panel(self.root, UDim2.fromOffset(640, 520), UDim2.fromScale(0.5, 0.5), COL.cream, Vector2.new(0.5, 0.5))
	f.Name = "Results"
	f.Visible = false
	self.results = f
	new("ImageLabel", { Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0.5, -55, 0, -86), BackgroundTransparency = 1, Image = Img.Crown }, f)
	local ban = new("ImageLabel", { Size = UDim2.fromOffset(480, 110), Position = UDim2.new(0.5, -240, 0, 4), BackgroundTransparency = 1, Image = Img.Hud.Banner, ScaleType = Enum.ScaleType.Fit }, f)
	self.resTitle = label(ban, "けっか", UDim2.new(0.7, 0, 0.5, 0), UDim2.new(0.15, 0, 0.18, 0), 30, Color3.new(1, 1, 1), true)
	self.resTitle.TextScaled = true
	self.resGirl = new("ImageLabel", { Size = UDim2.fromOffset(280, 280), Position = UDim2.new(1, -30, 0, 120), BackgroundTransparency = 1, Image = Img.Girl.Win }, f)
	self.resList = new("Frame", { Size = UDim2.new(1, -40, 0, 310), Position = UDim2.fromOffset(20, 112), BackgroundTransparency = 1 }, f)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, self.resList)
	self:button(f, "つづけてあそぶ", UDim2.fromOffset(280, 64), UDim2.fromOffset(24, 430), COL.pink, function()
		f.Visible = false
	end)
	self:button(f, "ロビーへ", UDim2.fromOffset(280, 64), UDim2.fromOffset(336, 430), COL.lav, function()
		f.Visible = false
		self.net:invoke("LeaveRoom")
		self.state.myRoom = nil
		self:refreshMyRoom(nil)
	end)
end

function UI:showResults(info: any)
	for _, c in self.resList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local myRank = nil
	for _, r in info.results or {} do
		local me = r.UserId == player.UserId
		if me then
			myRank = r.Rank
		end
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = me and COL.pinkL or COL.cream, LayoutOrder = r.Rank }, self.resList)
		corner(row, 14)
		if Img.Medal[r.Rank] then
			new("ImageLabel", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(4, 1), BackgroundTransparency = 1, Image = Img.Medal[r.Rank] }, row)
		else
			label(row, tostring(r.Rank), UDim2.fromOffset(44, 44), UDim2.fromOffset(4, 1), 26, COL.ink)
		end
		local nm = label(row, r.Name .. (me and "（あなた）" or ""), UDim2.new(0.5, -56, 1, 0), UDim2.fromOffset(56, 0), 22, COL.ink)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		label(row, ("ぽんっ %d"):format(r.KOs), UDim2.fromOffset(110, 46), UDim2.new(0.5, 0, 0, 0), 22, COL.pink)
		new("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -140, 0, 6), BackgroundTransparency = 1, Image = Img.Coin }, row)
		label(row, "+" .. r.Reward, UDim2.fromOffset(96, 46), UDim2.new(1, -104, 0, 0), 24, COL.ink)
	end
	if info.reason == "not_enough" then
		label(self.resList, "（人数がへったので はやめに おわったよ）", UDim2.new(1, 0, 0, 30), UDim2.new(), 18, COL.ink).LayoutOrder = 99
	end
	self.resGirl.Image = (myRank and myRank <= 3) and Img.Girl.Win or Img.Girl.Oops
	self.resTitle.Text = myRank == 1 and "ゆうしょう！ おめでとう！" or (myRank and ("%d位！ ナイスファイト！"):format(myRank) or "けっか")
	self.results.Visible = true
	if myRank == 1 then
		self.fx:play("win")
	end
end

---------------------------------------------------------------- ガチャ
function UI:_buildGacha()
	local f = panel(self.root, UDim2.fromOffset(820, 560), UDim2.fromScale(0.5, 0.52), COL.pinkL, Vector2.new(0.5, 0.5))
	f.Name = "Gacha"
	f.Visible = false
	self.gacha = f
	label(f, "まほうのガチャ", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 38, COL.pink, false)
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.lav, function()
		f.Visible = false
	end)
	local cap = new("ImageLabel", { Size = UDim2.fromOffset(240, 240), Position = UDim2.fromOffset(40, 90), BackgroundTransparency = 1, Image = Img.Gacha }, f)
	self.gachaCap = cap
	self.pityLabel = label(f, "", UDim2.fromOffset(300, 60), UDim2.fromOffset(10, 335), 20, COL.ink)
	self:button(f, "1かい  100", UDim2.fromOffset(260, 66), UDim2.fromOffset(30, 400), COL.pink, function()
		self:roll(1)
	end, Img.Coin)
	self:button(f, "10かい  1000", UDim2.fromOffset(260, 66), UDim2.fromOffset(30, 476), COL.lav, function()
		self:roll(10)
	end, Img.Coin)
	-- 確率表
	local odds = panel(f, UDim2.fromOffset(460, 420), UDim2.fromOffset(330, 90), COL.cream)
	label(odds, "でる確率", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 6), 26, COL.pink)
	self.oddsList = new("Frame", { Size = UDim2.new(1, -20, 1, -50), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1 }, odds)
	new("UIListLayout", { Padding = UDim.new(0, 2) }, self.oddsList)
	-- 当たり表示
	local reveal = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(80, 40, 100), BackgroundTransparency = 0.25, Visible = false, ZIndex = 5 }, f)
	corner(reveal, 24)
	self.reveal = reveal
	new("ImageLabel", { Size = UDim2.fromOffset(220, 220), Position = UDim2.new(0, -150, 1, -230), BackgroundTransparency = 1, Image = Img.Girl.Wow, ZIndex = 6 }, reveal)
	self.revealGrid = new("Frame", { Size = UDim2.new(1, -40, 1, -120), Position = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 5 }, reveal)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(148, 200), CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }, self.revealGrid)
	local ok = self:button(reveal, "やったね！", UDim2.fromOffset(260, 60), UDim2.new(0.5, -130, 1, -80), COL.pink, function()
		reveal.Visible = false
	end)
	ok.ZIndex = 6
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
	for _, row in r.rows do
		local w = WeaponConfig.get(row.WeaponId)
		local line = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1 }, self.oddsList)
		new("ImageLabel", { Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Image = Img.Weapon[row.WeaponId] or "" }, line)
		local l = label(line, ("%s  [%s]"):format(w and w.Name or row.WeaponId, WeaponConfig.RarityName[row.Rarity]), UDim2.new(1, -150, 1, 0), UDim2.fromOffset(44, 0), 19, COL.ink)
		l.TextXAlignment = Enum.TextXAlignment.Left
		label(line, ("%.1f%%"):format(row.Chance * 100), UDim2.fromOffset(90, 40), UDim2.new(1, -96, 0, 0), 20, WeaponConfig.RarityColor[row.Rarity], true)
	end
	local note = label(self.oddsList, ("※ %d回目までに ウルトラレアが かならず出るよ\n※ もっているアイテムが出たら コインにかわるよ"):format(r.pity or 0), UDim2.new(1, 0, 0, 56), UDim2.new(), 16, COL.ink)
	note.TextXAlignment = Enum.TextXAlignment.Left
end

function UI:setPity(n: number)
	local th = (self.state.odds and self.state.odds.pity) or 40
	self.pityLabel.Text = ("ウルトラレア かくていまで あと %d回"):format(math.max(1, th - n))
end

function UI:roll(count: number)
	if self.rolling then
		return
	end
	self.rolling = true
	-- カプセルがゆれる
	local cap = self.gachaCap
	for i = 1, 6 do
		cap.Rotation = (i % 2 == 0) and 12 or -12
		task.wait(0.06)
	end
	cap.Rotation = 0
	local r = self.net:invoke("RollGacha", count)
	self.rolling = false
	if not r.ok then
		self:toast(ERR[r.err] or "ガチャを まわせなかったよ")
		return
	end
	self:setPity(r.pity or 0)
	self:showPulls(r.pulls)
end

function UI:showPulls(pulls: { any })
	for _, c in self.revealGrid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	self.reveal.Visible = true
	local best = "Common"
	local order = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }
	for _, p in pulls do
		if order[p.Rarity] > order[best] then
			best = p.Rarity
		end
	end
	self.fx:play(best == "Legendary" and "legend" or "gacha")
	for i, p in pulls do
		local w = WeaponConfig.get(p.WeaponId)
		local card = new("Frame", { BackgroundColor3 = WeaponConfig.RarityColor[p.Rarity], ZIndex = 6 }, self.revealGrid)
		corner(card, 16)
		stroke(card, 4)
		local capImg = new("ImageLabel", { Size = UDim2.fromScale(1, 0.7), BackgroundTransparency = 1, Image = Img.Capsule[p.Rarity], ZIndex = 7 }, card)
		local icon = new("ImageLabel", { Size = UDim2.fromScale(1, 0.7), BackgroundTransparency = 1, Image = Img.Weapon[p.WeaponId] or "", ImageTransparency = 1, ZIndex = 7 }, card)
		local nm = label(card, w and w.Name or p.WeaponId, UDim2.new(1, -8, 0, 40), UDim2.new(0, 4, 0.68, 0), 17, Color3.new(1, 1, 1), true)
		nm.ZIndex = 8
		nm.TextTransparency = 1
		if p.IsNew then
			new("ImageLabel", { Size = UDim2.fromOffset(54, 54), Position = UDim2.new(1, -40, 0, -14), BackgroundTransparency = 1, Image = Img.Hud.Badge, ZIndex = 9 }, card)
		end
		local tag = label(card, p.IsNew and "NEW!" or ("+%d"):format(p.Refund), UDim2.new(1, -8, 0, 26), UDim2.new(0, 4, 1, -30), 20, p.IsNew and COL.gold or Color3.new(1, 1, 1), true)
		tag.ZIndex = 8
		tag.TextTransparency = 1
		task.delay(0.25 + i * 0.18, function()
			TweenService:Create(capImg, TweenInfo.new(0.2), { ImageTransparency = 1, Size = UDim2.fromScale(1.3, 0.9) }):Play()
			TweenService:Create(icon, TweenInfo.new(0.3), { ImageTransparency = 0 }):Play()
			TweenService:Create(nm, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
			TweenService:Create(tag, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
			if p.Rarity == "Legendary" or p.Rarity == "Epic" then
				self.fx:play("pop")
			end
		end)
	end
end

---------------------------------------------------------------- アイテム一覧
function UI:_buildItems()
	local f = panel(self.root, UDim2.fromOffset(900, 560), UDim2.fromScale(0.5, 0.52), COL.lavL, Vector2.new(0.5, 0.5))
	f.Name = "Items"
	f.Visible = false
	self.items = f
	label(f, "まほうのアイテム", UDim2.new(1, 0, 0, 50), UDim2.fromOffset(0, 10), 38, COL.lav, false)
	self:button(f, "×", UDim2.fromOffset(56, 56), UDim2.new(1, -70, 0, 12), COL.pink, function()
		f.Visible = false
	end)
	local grid = new("Frame", { Size = UDim2.new(1, -40, 1, -90), Position = UDim2.fromOffset(20, 76), BackgroundTransparency = 1 }, f)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(206, 228), CellPadding = UDim2.fromOffset(10, 10) }, grid)
	self.itemCards = {}
	for _, w in WeaponConfig.List do
		local card = new("Frame", { BackgroundColor3 = COL.cream }, grid)
		corner(card, 16)
		stroke(card, 4, WeaponConfig.RarityColor[w.Rarity])
		local icon = new("ImageLabel", { Size = UDim2.fromOffset(100, 100), Position = UDim2.new(0.5, -50, 0, 4), BackgroundTransparency = 1, Image = Img.Weapon[w.WeaponId] or "" }, card)
		label(card, w.Name, UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 102), 19, COL.ink)
		label(card, WeaponConfig.RarityName[w.Rarity], UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 126), 16, WeaponConfig.RarityColor[w.Rarity], true)
		label(card, ("いりょく%d  れんしゃ%.1f  とどく%d"):format(w.Damage * w.Pellets, w.FireRate, w.Range), UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 146), 13, COL.ink)
		local btn = self:button(card, "そうび", UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 174), COL.pink, function()
			local r = self.net:invoke("EquipWeapon", w.WeaponId)
			if r.ok then
				self.state.profile.EquippedWeaponId = w.WeaponId
				self:refreshItems()
				self:toast(r.nextMatch and "つぎのバトルから つかえるよ" or (w.Name .. " を そうびしたよ"))
			else
				self:toast(ERR[r.err] or "そうびできなかったよ")
			end
		end)
		self.itemCards[w.WeaponId] = { icon = icon, btn = btn }
	end
end

function UI:refreshItems()
	local p = self.state.profile
	if not p then
		return
	end
	for id, c in self.itemCards do
		local owned = p.OwnedWeapons and p.OwnedWeapons[id]
		c.icon.ImageColor3 = owned and Color3.new(1, 1, 1) or Color3.fromRGB(60, 40, 70)
		c.icon.ImageTransparency = owned and 0 or 0.5
		local lab = c.btn:FindFirstChild("Label") :: TextLabel
		if not owned then
			lab.Text = "ガチャで ゲット"
			c.btn.BackgroundColor3 = COL.grey
			c.btn.Active = false
		elseif p.EquippedWeaponId == id then
			lab.Text = "そうび中 ♡"
			c.btn.BackgroundColor3 = COL.gold
			c.btn.Active = false
		else
			lab.Text = "そうび"
			c.btn.BackgroundColor3 = COL.pink
			c.btn.Active = true
		end
	end
end

---------------------------------------------------------------- せってい
function UI:_buildSettings()
	local f = panel(self.root, UDim2.fromOffset(520, 380), UDim2.fromScale(0.5, 0.5), COL.cream, Vector2.new(0.5, 0.5))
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
		return self.state.profile and self.state.profile.Settings or { Sensitivity = 0.5, Volume = 0.7, AimAssist = true }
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
	local aimL = label(f, "ねらいサポート", UDim2.fromOffset(200, 50), UDim2.fromOffset(20, 230), 24, COL.ink)
	aimL.TextXAlignment = Enum.TextXAlignment.Left
	self.aimBtn = self:button(f, "ON", UDim2.fromOffset(240, 50), UDim2.fromOffset(234, 230), COL.mint, function()
		local s = S()
		s.AimAssist = not s.AimAssist
		self:applySettings()
		push({ AimAssist = s.AimAssist })
	end)
	self.saveNote = label(f, "", UDim2.new(1, -40, 0, 60), UDim2.fromOffset(20, 300), 16, COL.ink)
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
	local touch = UserInputService.TouchEnabled
	self.touchFrame.Visible = inMatch and touch
	self.stampBtn.Visible = true
	if inMatch then
		self.results.Visible = false
		self:setHp(GameConfig.MaxHealth)
		self:setDown(false)
	end
end

return UI
