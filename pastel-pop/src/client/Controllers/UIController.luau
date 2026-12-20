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
	self:_buildGachaFx()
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
-- 子どもが見てもわかるように：大きな手順（①あつまる ②じゅんび ③スタート）、顔つきの席、いまやることを1行で
local function headshot(userId: number): string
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
	self.roomTitle.Text = ("%s %s"):format(st and st.Emoji or "", info.StageName)
	local need = GameConfig.MinPlayers - info.Count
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
	local chip = new("Frame", { Size = UDim2.fromOffset(360, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), BackgroundColor3 = COL.pink }, hud)
	corner(chip, 20)
	stroke(chip, 3)
	self.rankChip = chip
	self.rankLabel = label(chip, "", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 22, Color3.new(1, 1, 1), true)
	self.rankLabel.TextScaled = true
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
		row.Visible = false
		self.scoreRows[i] = { row = row, rk = rk, rkT = rkT, face = face, name = nm, ko = ko, stroke = sk, heart = hi }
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
	local myRank, myScore, top = nil, 0, rows[1] and rows[1].Score or 0
	for i, sr in self.scoreRows do
		local r = rows[i]
		sr.row.Visible = r ~= nil
		if r then
			local me = r.UserId == player.UserId
			sr.rk.Image = Img.Medal[i] or ""
			sr.rkT.Text = Img.Medal[i] and "" or tostring(i)
			sr.face.Image = headshot(r.UserId)
			sr.name.Text = r.Name .. (me and "（あなた）" or "")
			sr.ko.Text = tostring(r.Score)
			sr.row.BackgroundColor3 = me and COL.pinkL or Color3.new(1, 1, 1)
			sr.stroke.Enabled = me
			if me then
				myRank, myScore = i, r.Score
			end
		end
	end
	-- じぶんの いまの順位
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
	self.lastRank = nil
	self._announced = nil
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
	local ban = new("ImageLabel", { Size = UDim2.fromOffset(620, 130), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundTransparency = 1, Image = Img.Hud.Banner, ScaleType = Enum.ScaleType.Fit, ZIndex = 12 }, f)
	self.resBanner = ban
	self.resTitle = label(ban, "けっか はっぴょう！", UDim2.new(0.66, 0, 0.42, 0), UDim2.new(0.17, 0, 0.2, 0), 34, Color3.new(1, 1, 1), true)
	self.resTitle.TextScaled = true
	self.resTitle.ZIndex = 13
	-- 表彰台
	local podium = new("Frame", { Size = UDim2.fromOffset(640, 380), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -150, 0, 130), BackgroundTransparency = 1, ZIndex = 11 }, f)
	self.podium = {}
	-- 2位・1位・3位の並び
	local layout = { { rank = 2, x = 0, h = 120, col = Color3.fromRGB(215, 220, 240) }, { rank = 1, x = 220, h = 170, col = Color3.fromRGB(255, 215, 110) }, { rank = 3, x = 440, h = 90, col = Color3.fromRGB(245, 190, 160) } }
	for _, d in layout do
		local col = new("Frame", { Size = UDim2.fromOffset(200, 380), Position = UDim2.fromOffset(d.x, 0), BackgroundTransparency = 1, ZIndex = 11 }, podium)
		local base = new("Frame", { Size = UDim2.fromOffset(200, d.h), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = d.col, ZIndex = 11 }, col)
		corner(base, 16)
		stroke(base, 5)
		local medal = new("ImageLabel", { Size = UDim2.fromOffset(70, 70), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundTransparency = 1, Image = Img.Medal[d.rank], ZIndex = 12 }, base)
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
		local ko = label(base, "", UDim2.new(1, -10, 0, 30), UDim2.new(0, 5, 0, 80), 20, COL.ink)
		ko.ZIndex = 12
		ko.TextScaled = true
		local sc = new("UIScale", { Scale = 1 }, col)
		self.podium[d.rank] = { col = col, face = face, name = nm, ko = ko, scale = sc, crown = crown, medal = medal }
	end
	-- 4位いか
	self.resOthers = new("Frame", { Size = UDim2.fromOffset(640, 120), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -150, 0, 520), BackgroundTransparency = 1, ZIndex = 11 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }, self.resOthers)
	-- じぶんのカード（右）
	local me = panel(f, UDim2.fromOffset(300, 430), UDim2.new(1, -24, 0, 150), COL.cream, Vector2.new(1, 0))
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
	self.resLobbyBtn = self:button(f, "ロビーへ", UDim2.fromOffset(220, 60), UDim2.new(1, -244, 1, -76), COL.lav, function()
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
	if info.reason == "not_enough" then
		local n = label(self.resOthers, "人数がへったので はやめに おわったよ", UDim2.fromOffset(420, 40), UDim2.new(), 22, Color3.new(1, 1, 1), true)
		n.ZIndex = 13
		n.LayoutOrder = 99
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
	self.resStats.Text = mine and ("ぽんっ %d回 ／ ぽふっ %d回"):format(mine.KOs, mine.Downs or 0) or ""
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
	local g = new("TextButton", { Name = "GachaFx", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(30, 15, 55), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 }, self.root)
	self.gfx = g
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(70, 40, 130), Color3.fromRGB(20, 10, 40)) }, g)
	-- 星空
	self.gfxStars = {}
	for i = 1, 40 do
		local st = label(g, i % 3 == 0 and "✦" or "·", UDim2.fromOffset(24, 24), UDim2.fromScale(math.random(), math.random() * 0.8), math.random(14, 30), Color3.fromRGB(255, 245, 200))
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
	self.gfxBigIcon = new("ImageLabel", { Size = UDim2.fromOffset(340, 340), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), BackgroundTransparency = 1, ZIndex = 36 }, big)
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
		ray.BackgroundTransparency = visible and (rar == "Legendary" and 0.25 or 0.5) or 1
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
	local icon = new("ImageLabel", { Size = UDim2.fromOffset(130, 130), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.38, 0), BackgroundTransparency = 1, Image = Img.Weapon[p.WeaponId] or "", ImageTransparency = 1, ZIndex = 36 }, card)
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
				local rf = label(card, ("+%d"):format(p.Refund or 0), UDim2.fromOffset(80, 30), UDim2.new(1, -86, 0, 6), 22, COL.gold, true)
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
		TweenService:Create(self.gfxCircle, TweenInfo.new(0.5), { ImageTransparency = 0.1 }):Play()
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
		self.fx:play(best == "Legendary" and "legend" or "gacha")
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
			self.gfxBigIcon.Image = Img.Weapon[p.WeaponId] or ""
			self.gfxBigStars.Text = STARS[RANK[p.Rarity]] .. "  " .. (WeaponConfig.RarityName[p.Rarity] or "")
			self.gfxBigStars.TextColor3 = WeaponConfig.RarityColor[p.Rarity]
			self.gfxBigName.Text = w and w.Name or p.WeaponId
			self.gfxBigTag.Text = p.IsNew and "✨ NEW！ はじめて ゲット！ ✨" or ("もってたので コイン +%d"):format(p.Refund or 0)
			self.gfxBigScale.Scale = 0.1
			self.gfxBig.Visible = true
			TweenService:Create(self.gfxBigScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			self.gfxShout.Text = RANK[p.Rarity] >= 3 and self.gfxShout.Text or ""
			if p.IsNew then
				self.fx:play("win")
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
