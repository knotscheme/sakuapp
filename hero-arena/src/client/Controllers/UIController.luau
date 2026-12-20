--!strict
-- 画面の 表示：コイン、タイトル、タイプえらび、たたかう、%カード、タイマー、KO の おしらせ、結果。
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))

local player = Players.LocalPlayer

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local INK = rgb(20, 12, 30)
local PURPLE = rgb(120, 50, 200)
local GREEN = rgb(110, 230, 70)
local JP = Enum.Font.GothamBlack
local EN = Enum.Font.Bangers

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(p: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

local function stroke(p: Instance, t: number, c: Color3?)
	new("UIStroke", { Thickness = t, Color = c or INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = JP,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = INK,
	}
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", base, parent)
end

local function image(parent: Instance, img: string, props: { [string]: any }): ImageLabel
	local base = { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit }
	for k, v in props do
		base[k] = v
	end
	return new("ImageLabel", base, parent)
end

local function button(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color,
		Font = JP,
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = INK,
		AutoButtonColor = true,
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	corner(b, 12)
	stroke(b, 3)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	return b
end

-- 画面の 大きさに あわせて ちぢめる（スマホの 横画面は 高さが 400 くらい）
local function autoScale(obj: Instance, base: number, lo: number, hi: number)
	local sc = new("UIScale", {}, obj)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.Y / base, vp.X / (base * 1.9)), lo, hi)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return sc
end

local UI = {}
UI.__index = UI

function UI.new(ctx: any)
	local self = setmetatable({}, UI)
	self.ctx = ctx
	self.mode = "lobby"
	self.inQueue = false
	self.timerEnds = 0
	self.cards = {} :: { [number]: any }
	local gui = new("ScreenGui", { Name = "HeroUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.gui = gui
	self:_buildTop()
	self:_buildLobby()
	self:_buildHud()
	self:_buildTouch()
	self:_buildResults()
	self:setMode("lobby")
	task.spawn(function()
		while gui.Parent do
			self:_tickTimer()
			task.wait(0.2)
		end
	end)
	return self
end

----------------------------------------------------------------- 上（コイン・タイトル）
function UI:_buildTop()
	local inset = GuiService.TopbarInset
	local top = math.max(inset.Max.Y, 58) + 6
	local coin = new("Frame", { Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(12, top), BackgroundColor3 = rgb(40, 20, 70) }, self.gui)
	corner(coin, 12)
	stroke(coin, 3)
	image(coin, Art.Icon.coin, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(-10, -3) })
	label(coin, { Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(42, 4), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left, Name = "T" })
	self.coin = coin.T
	autoScale(coin, 720, 0.6, 1)
	coin.AnchorPoint = Vector2.new(0, 0)

	local title = new("Frame", { Size = UDim2.fromOffset(420, 160), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 12), BackgroundTransparency = 1 }, self.gui)
	autoScale(title, 900, 0.45, 1)
	image(title, Art.Banner, { Size = UDim2.fromScale(1, 1), Rotation = -2 })
	local tl = label(title, { Size = UDim2.fromScale(0.62, 0.36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Text = GameConfig.TitleEn, Font = EN, TextColor3 = rgb(120, 40, 200), TextStrokeTransparency = 1, Rotation = -2 })
	tl.Name = "En"
	label(title, { Size = UDim2.fromScale(0.5, 0.14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Text = GameConfig.Title, TextColor3 = rgb(40, 20, 60), TextStrokeTransparency = 1, Rotation = -2 })
	self.title = title

	-- KO の おしらせ（右上）
	self.feed = new("Frame", { Size = UDim2.fromOffset(300, 200), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, top), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, self.feed)
	autoScale(self.feed, 720, 0.6, 1)

	-- まんなかの 大きな 文字（3,2,1,GO / KO）
	self.big = label(self.gui, { Size = UDim2.fromOffset(600, 160), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Text = "", Font = EN, TextColor3 = rgb(255, 230, 90), Visible = false, ZIndex = 20 })

	-- おしらせ
	self.toast = label(self.gui, { Size = UDim2.fromOffset(520, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top + 130), Text = "", Visible = false, ZIndex = 20 })

	-- タイマー
	local tm = new("Frame", { Size = UDim2.fromOffset(130, 48), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 2), BackgroundColor3 = rgb(40, 20, 70), Visible = false }, self.gui)
	corner(tm, 12)
	stroke(tm, 3)
	self.timer = tm
	autoScale(tm, 720, 0.6, 1)
	image(tm, Art.Icon.timer, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(-14, -2) })
	self.timerText = label(tm, { Size = UDim2.new(1, -44, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "3:00", Font = EN })
end

----------------------------------------------------------------- ロビー（タイプ・たたかう）
function UI:_buildLobby()
	local lob = new("Frame", { Size = UDim2.fromOffset(560, 230), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), BackgroundTransparency = 1 }, self.gui)
	self.lobby = lob
	local sc = new("UIScale", {}, lob)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.X / 700, vp.Y / 620), 0.5, 1.1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 140), BackgroundTransparency = 1 }, lob)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }, row)
	self.jobCards = {}
	for i, j in JobConfig.List do
		local c = new("TextButton", { Size = UDim2.fromOffset(175, 140), BackgroundColor3 = rgb(35, 20, 55), Text = "", LayoutOrder = i, AutoButtonColor = true }, row)
		corner(c, 14)
		local s = new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
		image(c, Art.Type[j.Id] or "", { Size = UDim2.fromOffset(58, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2) })
		label(c, { Size = UDim2.new(1, -10, 0, 30), Position = UDim2.fromOffset(5, 58), Text = j.Name, TextColor3 = j.Color })
		label(c, { Size = UDim2.new(1, -14, 0, 42), Position = UDim2.fromOffset(7, 92), Text = j.Desc, Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.6, TextWrapped = true })
		c.Activated:Connect(function()
			self.ctx.fx:play("click")
			self.ctx:selectJob(j.Id)
		end)
		self.jobCards[j.Id] = { btn = c, stroke = s, color = j.Color }
	end

	local fight = button(lob, "⚔️ たたかう！", rgb(230, 50, 60), { Size = UDim2.fromOffset(300, 70), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 152) })
	self.fightBtn = fight
	fight.Activated:Connect(function()
		self.ctx.fx:play("click")
		if self.inQueue then
			self.ctx:leaveQueue()
		else
			self.ctx:joinQueue()
		end
	end)
	self.queueText = label(lob, { Size = UDim2.fromOffset(420, 26), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 148), Text = "", Visible = false })

	-- PC の 操作説明
	if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		local help = new("Frame", { Size = UDim2.fromOffset(250, 150), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -16), BackgroundColor3 = rgb(25, 15, 40), BackgroundTransparency = 0.25 }, self.gui)
		corner(help, 10)
		stroke(help, 2)
		label(help, {
			Size = UDim2.new(1, -16, 1, -12),
			Position = UDim2.fromOffset(8, 6),
			TextScaled = false,
			TextSize = 15,
			Font = Enum.Font.GothamBold,
			TextStrokeTransparency = 0.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			Text = "A / D … いどう\nSpace … ジャンプ（空中で もう1回）\nJ / 左クリック … こうげき\nK / 右クリック … ひっさつ\nW を おしながら … 上わざ／ふっき\nS … 足場から おりる・はやおち",
		})
		self.help = help
	end
end

----------------------------------------------------------------- しあい中の %カード
function UI:_buildHud()
	local hud = new("Frame", { Size = UDim2.new(1, -20, 0, 96), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, hud)
	self.hud = hud
	local sc = new("UIScale", {}, hud)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.Y / 760, vp.X / 1000), 0.5, 1)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
end

function UI:_card(f: any)
	local c = self.cards[f.id]
	if c then
		return c
	end
	local jc = JobConfig.get(f.job)
	local fr = new("Frame", { Size = UDim2.fromOffset(170, 90), BackgroundColor3 = rgb(30, 18, 48) }, self.hud)
	corner(fr, 12)
	local st = new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fr)
	local band = new("Frame", { Size = UDim2.new(0, 10, 1, 0), BackgroundColor3 = jc and jc.Color or Color3.new(1, 1, 1), BorderSizePixel = 0 }, fr)
	corner(band, 12)
	local icon = image(fr, Art.Type[f.job] or "", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(12, 4) })
	local pct = label(fr, { Size = UDim2.new(1, -60, 0, 50), Position = UDim2.fromOffset(52, 2), Text = "0%", Font = EN, TextXAlignment = Enum.TextXAlignment.Right })
	local name = label(fr, { Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(16, 52), Text = f.name, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left })
	local stocks = label(fr, { Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(16, 71), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1 })
	c = { frame = fr, stroke = st, band = band, icon = icon, pct = pct, name = name, stocks = stocks, last = -1 }
	self.cards[f.id] = c
	return c
end

function UI:setFighters(list: { any })
	local seen = {}
	local myId = player.UserId
	for i, f in list do
		local show = self.mode == "match"
		if show then
			seen[f.id] = true
			local c = self:_card(f)
			local jc = JobConfig.get(f.job)
			c.frame.LayoutOrder = f.id == myId and 0 or i
			c.stroke.Color = f.id == myId and rgb(255, 230, 90) or INK
			c.band.BackgroundColor3 = jc and jc.Color or Color3.new(1, 1, 1)
			c.icon.Image = Art.Type[f.job] or ""
			c.name.Text = f.name
			local p = math.floor(f.pct)
			c.pct.Text = (f.out and "OUT") or (f.dead and "—") or (p .. "%")
			c.pct.TextColor3 = f.out and rgb(150, 150, 160) or GameConfig.pctColor(p)
			if p > c.last and c.last >= 0 and not f.dead then
				-- ぶるっと
				c.pct.Rotation = math.random(-8, 8)
				TweenService:Create(c.pct, TweenInfo.new(0.2), { Rotation = 0 }):Play()
			end
			c.last = p
			if self.mode == "match" then
				c.stocks.Text = string.rep("● ", math.max(0, f.stocks or 0))
				c.stocks.TextColor3 = jc and jc.Color or Color3.new(1, 1, 1)
			else
				c.stocks.Text = "れんしゅう中"
				c.stocks.TextColor3 = rgb(200, 200, 220)
			end
			c.frame.BackgroundTransparency = f.out and 0.5 or 0
		end
	end
	for id, c in self.cards do
		if not seen[id] then
			c.frame:Destroy()
			self.cards[id] = nil
		end
	end
end

----------------------------------------------------------------- タッチの ボタン
function UI:_buildTouch()
	if not UserInputService.TouchEnabled then
		return
	end
	-- べつの ScreenGui にして、Roblox の タッチ操作より 上に おく
	local tg = new("ScreenGui", { Name = "HeroTouch", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local holder = new("Frame", { Size = UDim2.fromOffset(250, 210), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), BackgroundTransparency = 1 }, tg)
	autoScale(holder, 600, 0.65, 1.1)
	local function round(img: string, pos: UDim2, size: number, kind: string)
		local b = new("ImageButton", { Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit, Active = true }, holder)
		local last = 0
		local function fire()
			local now = os.clock()
			if now - last < 0.08 then
				return
			end
			last = now
			b.Size = UDim2.fromOffset(size * 0.88, size * 0.88)
			task.delay(0.1, function()
				b.Size = UDim2.fromOffset(size, size)
			end)
			self.ctx.fighter:press(kind)
		end
		b.MouseButton1Down:Connect(fire)
		b.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch then
				fire()
			end
		end)
		return b
	end
	-- ジャンプボタン（右下）の 左と 上に ならべる
	round(Art.Icon.attack, UDim2.fromOffset(70, 160), 110, "attack")
	round(Art.Icon.special, UDim2.fromOffset(150, 60), 92, "special")
	self.touch = holder
end

----------------------------------------------------------------- 結果
function UI:_buildResults()
	local r = new("Frame", { Size = UDim2.fromOffset(520, 380), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(35, 18, 60), Visible = false, ZIndex = 30 }, self.gui)
	corner(r, 18)
	stroke(r, 4)
	local sc = new("UIScale", {}, r)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.X / 580, vp.Y / 440), 0.5, 1.2)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	self.resTitle = label(r, { Size = UDim2.new(1, -20, 0, 56), Position = UDim2.fromOffset(10, 8), Text = "RESULTS", Font = EN, TextColor3 = GREEN, ZIndex = 31 })
	self.resSub = label(r, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 64), Text = "", Font = Enum.Font.GothamBold, ZIndex = 31 })
	local list = new("Frame", { Size = UDim2.new(1, -30, 0, 220), Position = UDim2.fromOffset(15, 94), BackgroundTransparency = 1, ZIndex = 31 }, r)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	self.resList = list
	local ok = button(r, "OK", GREEN, { Size = UDim2.fromOffset(160, 48), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), ZIndex = 31 })
	ok.Activated:Connect(function()
		r.Visible = false
	end)
	self.results = r
end

function UI:showResults(info: any)
	for _, c in self.resList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local myRank = 0
	for _, row in info.rows or {} do
		if row.id == info.myId then
			myRank = row.rank
		end
	end
	self.resTitle.Text = myRank == 1 and "YOU WIN!" or "RESULTS"
	self.resTitle.TextColor3 = myRank == 1 and rgb(255, 230, 90) or GREEN
	local why = info.why == "time" and "タイムアップ" or "けっちゃく"
	self.resSub.Text = (info.stageName or "") .. " ・ " .. why
	local medal = { "🥇", "🥈", "🥉", "4" }
	for _, row in info.rows or {} do
		local jc = JobConfig.get(row.job)
		local me = row.id == info.myId
		local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = me and rgb(80, 40, 130) or rgb(25, 14, 40), LayoutOrder = row.rank, ZIndex = 31 }, self.resList)
		corner(fr, 10)
		stroke(fr, 2, me and rgb(255, 230, 90) or INK)
		label(fr, { Size = UDim2.fromOffset(44, 38), Position = UDim2.fromOffset(6, 4), Text = medal[row.rank] or tostring(row.rank), TextStrokeTransparency = 1, ZIndex = 32 })
		image(fr, Art.Type[row.job] or "", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(52, 6), ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.5, -96, 0, 30), Position = UDim2.fromOffset(92, 8), Text = row.name, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.3, 0, 0, 26), Position = UDim2.new(0.5, 0, 0, 10), Text = ("KO %d ／ おち %d"):format(row.kos, row.falls), Font = Enum.Font.GothamBold, ZIndex = 32 })
		if not row.bot then
			label(fr, { Size = UDim2.new(0.2, -10, 0, 26), Position = UDim2.new(0.8, 0, 0, 10), Text = "+" .. row.coins .. "🪙", TextColor3 = rgb(255, 230, 90), ZIndex = 32 })
		end
	end
	self.results.Visible = true
	task.delay(GameConfig.Match.ResultsTime + 3, function()
		self.results.Visible = false
	end)
end

----------------------------------------------------------------- きりかえ
function UI:setMode(mode: string)
	self.mode = mode
	local lobby = mode == "lobby"
	self.lobby.Visible = lobby
	self.title.Visible = lobby
	self.timer.Visible = not lobby
	if self.help then
		self.help.Visible = lobby
	end
	for id, c in self.cards do
		c.frame:Destroy()
		self.cards[id] = nil
	end
	if lobby then
		self:setQueue({ inQueue = false })
	end
end

function UI:setCoins(n: number)
	self.coin.Text = tostring(n)
end

function UI:setJob(id: string)
	for jid, c in self.jobCards do
		local on = jid == id
		c.stroke.Color = on and c.color or INK
		c.stroke.Thickness = on and 5 or 3
		c.btn.BackgroundColor3 = on and rgb(60, 30, 95) or rgb(35, 20, 55)
	end
end

function UI:setQueue(info: any)
	self.inQueue = info.inQueue == true
	if self.inQueue then
		self.fightBtn.Text = "やめる"
		self.fightBtn.BackgroundColor3 = rgb(90, 90, 110)
		self.queueText.Visible = true
		local left = math.max(0, math.ceil(info.left or 0))
		self.queueText.Text = ("あいてを さがし中… %d/%d ・ あと %d秒"):format(info.count or 1, info.size or 4, left)
	else
		self.fightBtn.Text = "⚔️ たたかう！"
		self.fightBtn.BackgroundColor3 = rgb(230, 50, 60)
		self.queueText.Visible = false
	end
end

function UI:setTimer(seconds: number)
	self.timerEnds = os.clock() + seconds
	self:_tickTimer()
end

function UI:_tickTimer()
	if not self.timer.Visible then
		return
	end
	local s = math.max(0, math.ceil(self.timerEnds - os.clock()))
	self.timerText.Text = ("%d:%02d"):format(s // 60, s % 60)
	self.timerText.TextColor3 = s <= 10 and rgb(255, 80, 80) or Color3.new(1, 1, 1)
end

function UI:bigText(text: string, color: Color3?, dur: number?)
	local b = self.big
	b.Text = text
	b.TextColor3 = color or rgb(255, 230, 90)
	b.Visible = true
	b.Size = UDim2.fromOffset(900, 240)
	TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 160) }):Play()
	local token = {}
	self.bigToken = token
	task.delay(dur or 0.8, function()
		if self.bigToken == token then
			b.Visible = false
		end
	end)
end

function UI:notice(text: string)
	self.toast.Text = text
	self.toast.Visible = true
	local token = {}
	self.toastToken = token
	task.delay(2.5, function()
		if self.toastToken == token then
			self.toast.Visible = false
		end
	end)
end

function UI:feedKO(info: any)
	local text = info.byName and ("💥 %s が %s を KO！"):format(info.byName, info.name) or ("💫 %s が 場外へ…"):format(info.name)
	local fr = new("Frame", { Size = UDim2.fromOffset(300, 30), BackgroundColor3 = rgb(30, 15, 50), BackgroundTransparency = 0.15, LayoutOrder = -math.floor(os.clock() * 10) }, self.feed)
	corner(fr, 8)
	stroke(fr, 2)
	label(fr, { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = text, Font = Enum.Font.GothamBold })
	task.delay(4, function()
		fr:Destroy()
	end)
	local items = {}
	for _, c in self.feed:GetChildren() do
		if c:IsA("Frame") then
			table.insert(items, c)
		end
	end
	if #items > 5 then
		table.sort(items, function(a, b)
			return a.LayoutOrder > b.LayoutOrder
		end)
		items[1]:Destroy()
	end
end

return UI
