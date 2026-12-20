--!strict
-- 画面の 表示。
--  ロビー：コイン、メニュー（タイプ・へや・ショップ・せってい）、へやの まど、あそびかた
--  しあい：タイマー、%カード（奥義ゲージつき）、KO の おしらせ、カウントダウン、奥義カットイン、結果
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Style = require(script.Parent:WaitForChild("Style"))

local player = Players.LocalPlayer
local rgb, new, corner, stroke, label, image, button, autoScale =
	Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button, Style.autoScale
local INK, PURPLE, GREEN, RED, YELLOW, GREY = Style.INK, Style.PURPLE, Style.GREEN, Style.RED, Style.YELLOW, Style.GREY
local JP2, EN = Style.JP2, Style.EN

local TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local ERR = {
	IN_MATCH = "しあい中は できないよ",
	LOADING = "よみこみ中… すこし まってね",
	ROOM_TAKEN = "その へやは もう つかわれているよ",
	ROOM_FULL = "まんいん！",
	NO_HOST = "その へやは まだ だれも いないよ",
	NOT_READY = "みんなが「じゅんびOK」に なるまで まってね",
	NEED_PLAYERS = "あと 1人 ひつようだよ（NPC で うめる なら 1人でも OK）",
	NO_ARENA = "会場が いっぱい。すこし まってね",
	NO_COINS = "コインが たりないよ",
	RATE_LIMITED = "ちょっと まってね",
	NETWORK = "つうしんが うまく いかなかった",
}
local function errText(e: any): string
	return ERR[e] or "できなかった"
end

local UI = {}
UI.__index = UI

-- ctx の 関数を あんぜんに よぶ（まだ ない ときや エラーでも 画面を こわさない）
function UI:_call(name: string, ...)
	local fn = self.ctx[name]
	if type(fn) ~= "function" then
		return nil
	end
	local args = table.pack(...)
	local ok, res = pcall(function()
		return fn(self.ctx, table.unpack(args, 1, args.n))
	end)
	if not ok then
		warn("[UI] " .. name .. ": " .. tostring(res))
		return nil
	end
	return res
end

function UI.new(ctx: any)
	local self = setmetatable({}, UI)
	self.ctx = ctx
	self.mode = "lobby"
	self.timerEnds = 0
	self.cards = {} :: { [number]: any }
	self.rooms = {} :: { any }
	self.myRoom = nil :: any
	self.gui = new("ScreenGui", { Name = "HeroUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	self.top = math.max(GuiService.TopbarInset.Max.Y, 58) + 6
	self:_buildTop()
	self:_buildMenu()
	self:_buildHud()
	self:_buildTouch()
	self:_buildResults()
	self:_buildTypeWindow()
	self:_buildRoomWindows()
	self:_buildMyRoom()
	self:_buildShop()
	self:_buildSettings()
	self:_buildTutorial()
	self:_buildUltBanner()
	self:_buildTransition()
	self:setMode("lobby")
	task.spawn(function()
		while self.gui.Parent do
			self:_tickTimer()
			task.wait(0.2)
		end
	end)
	return self
end

----------------------------------------------------------------- 上
function UI:_buildTop()
	local top = self.top
	local coin = new("Frame", { Size = UDim2.fromOffset(160, 42), Position = UDim2.fromOffset(24, top), BackgroundTransparency = 1 }, self.gui)
	image(coin, Art.UI.btn.purple, { Size = UDim2.new(1, 12, 1, 10), Position = UDim2.fromOffset(-2, -4), ScaleType = Enum.ScaleType.Stretch })
	image(coin, Art.Icon.coin, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(-14, -3) })
	self.coin = label(coin, { Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
	autoScale(coin, 720, 0.6, 1)
	self.coinFrame = coin

	-- タイトル（ロビーに 来た ときだけ 大きく）
	local title = new("Frame", { Size = UDim2.fromOffset(420, 160), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 14), BackgroundTransparency = 1 }, self.gui)
	autoScale(title, 900, 0.45, 1)
	image(title, Art.Banner, { Size = UDim2.fromScale(1, 1), Rotation = -2 })
	label(title, { Size = UDim2.fromScale(0.62, 0.36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Text = GameConfig.TitleEn, Font = EN, TextColor3 = rgb(120, 40, 200), TextStrokeTransparency = 1, Rotation = -2 })
	label(title, { Size = UDim2.fromScale(0.5, 0.14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Text = GameConfig.Title, TextColor3 = rgb(40, 20, 60), TextStrokeTransparency = 1, Rotation = -2 })
	self.title = title

	self.feed = new("Frame", { Size = UDim2.fromOffset(300, 200), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, top), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }, self.feed)
	autoScale(self.feed, 720, 0.6, 1)

	self.big = label(self.gui, { Size = UDim2.fromOffset(600, 160), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Text = "", Font = EN, TextColor3 = YELLOW, Visible = false, ZIndex = 20 })
	autoScale(self.big, 700, 0.5, 1)

	-- おしらせ（アイコン ＋ 文字を まんなかに ならべる）
	local tf = new("Frame", { Name = "Toast", Size = UDim2.fromOffset(640, 38), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top + 58), BackgroundTransparency = 1, Visible = false, ZIndex = 60 }, self.gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tf)
	self.toastIcon = image(tf, "", { Size = UDim2.fromOffset(38, 38), LayoutOrder = 1, ZIndex = 60, Visible = false })
	self.toast = label(tf, { Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, TextScaled = false, TextSize = 26, LayoutOrder = 2, Text = "", ZIndex = 60 })
	self.toastFrame = tf
	autoScale(tf, 700, 0.6, 1)

	local tm = new("Frame", { Size = UDim2.fromOffset(140, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 2), BackgroundTransparency = 1, Visible = false }, self.gui)
	image(tm, Art.UI.btn.purple, { Size = UDim2.new(1, 14, 1, 10), Position = UDim2.fromOffset(-4, -4), ScaleType = Enum.ScaleType.Stretch })
	autoScale(tm, 720, 0.6, 1)
	image(tm, Art.Icon.timer, { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(-14, -2) })
	self.timerText = label(tm, { Size = UDim2.new(1, -44, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "3:00", Font = EN })
	self.timer = tm

	-- フラッシュ（奥義・KO）
	self.flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 50, Active = false }, self.gui)
end

----------------------------------------------------------------- ロビーの メニュー（左）
function UI:_buildMenu()
	local m = new("Frame", { Size = UDim2.fromOffset(84, 330), Position = UDim2.fromOffset(12, self.top + 50), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, m)
	autoScale(m, 760, 0.55, 1)
	self.menu = m
	local function item(order: number, img: string, text: string, color: Color3, fn: () -> ())
		local b = new("ImageButton", { Size = UDim2.fromOffset(78, 74), BackgroundColor3 = color, LayoutOrder = order, AutoButtonColor = true }, m)
		corner(b, 14)
		stroke(b, 4)
		-- つやと 網点で アメコミ風に
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170)) }, b)
		local dots = image(b, Art.UI.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(90, 90), ImageTransparency = 0.55 })
		corner(dots, 14)
		image(b, img, { Name = "Icon", Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2) })
		label(b, { Size = UDim2.new(1, -6, 0, 20), Position = UDim2.new(0, 3, 1, -22), Text = text })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			fn()
		end)
		return b
	end
	self.menuType = item(1, Art.Type.beast, "タイプ", rgb(50, 30, 90), function()
		self:open(self.typeWin)
	end)
	self.menuRoom = item(2, Art.Icon.trophy, "へや", RED, function()
		self:openRooms()
	end)
	item(3, Art.Icon.gem, "ショップ", rgb(40, 120, 70), function()
		self:openShop()
	end)
	item(4, Art.Icon.gear, "せってい", rgb(70, 70, 95), function()
		self:open(self.setWin)
	end)

	-- ゲートの 前に 立つと 出る ボタン
	local gp = button(self.gui, "", RED, { Size = UDim2.fromOffset(260, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Visible = false, ZIndex = 10 })
	autoScale(gp, 620, 0.6, 1)
	gp.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:openRooms()
	end)
	self.gatePrompt = gp

	if not TOUCH then
		local help = new("Frame", { Size = UDim2.fromOffset(250, 170), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), BackgroundColor3 = rgb(25, 15, 40), BackgroundTransparency = 0.25 }, self.gui)
		corner(help, 10)
		stroke(help, 2)
		autoScale(help, 760, 0.6, 1)
		label(help, {
			Size = UDim2.new(1, -16, 1, -12),
			Position = UDim2.fromOffset(8, 6),
			TextScaled = false,
			TextSize = 15,
			Font = JP2,
			TextStrokeTransparency = 0.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LineHeight = 1.15,
			Text = "A / D … いどう\nSpace … ジャンプ（空中で もう1回）\nJ / 左クリック … こうげき（れんだで 3だん）\nA/D を はじいて すぐ J … スマッシュ\nK / 右クリック … ひっさつ（れんだで 3だん）\nW を おしながら … 上わざ／ふっき\nS … 足場から おりる・はやおち\nL / Q … 奥義（ゲージ MAX で）",
		})
		self.help = help
	end
end

-- まどを ひらく（ほかの まどは とじる）
function UI:open(win: Frame)
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.shopWin, self.setWin } do
		if w and w ~= win then
			w.Visible = false
		end
	end
	win.Visible = true
	self.title.Visible = false
end

function UI:closeAll()
	for _, w in { self.typeWin, self.roomsWin, self.createWin, self.shopWin, self.setWin, self.tutWin } do
		if w then
			w.Visible = false
		end
	end
end

----------------------------------------------------------------- タイプ
function UI:_buildTypeWindow()
	local win, body = Style.window(self.gui, "変異タイプを えらぶ", 760, 440)
	self.typeWin = win
	-- 研究所の 背景（カードの うしろ）
	local back = image(body, Art.UI.selectBg, { Size = UDim2.new(1, 0, 1, 0), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.15, ZIndex = 41 })
	corner(back, 12)
	stroke(back, 3)
	local sf = new("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -12),
		Position = UDim2.fromOffset(8, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = YELLOW,
		ZIndex = 42,
	}, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, sf)
	self.jobCards = {}
	for i, j in JobConfig.List do
		self.jobCards[j.Id] = self:_typeCard(sf, j, i)
	end
	-- ひらいて いる あいだ アバターを ゆらゆら まわす
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible then
			self:_refreshAvatars()
			if not self.spinConn then
				self.spinConn = RunService.RenderStepped:Connect(function()
					local t = os.clock()
					for _, c in self.jobCards do
						local m = c.model
						if m and m.PrimaryPart then
							local yaw = math.rad(180 + math.sin(t * 1.2 + c.phase) * 28)
							m:PivotTo(CFrame.new(0, 0, 0) * CFrame.Angles(0, yaw, 0))
						end
					end
				end)
			end
		elseif self.spinConn then
			self.spinConn:Disconnect()
			self.spinConn = nil
		end
	end)
end

-- タイプ 1つぶんの カード（アバターの 3D ＋ 名前の 帯 ＋ わざ）
function UI:_typeCard(parent: Instance, j: any, order: number): any
	local Z = 43
	local c = new("TextButton", { Size = UDim2.fromOffset(226, 356), BackgroundColor3 = rgb(22, 12, 36), Text = "", LayoutOrder = order, AutoButtonColor = false, ZIndex = Z }, parent)
	corner(c, 14)
	local st = stroke(c, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(j.Color:Lerp(Color3.new(0, 0, 0), 0.25), rgb(20, 10, 32)), Transparency = NumberSequence.new(0.05, 0) }, c)
	-- アバター
	local vp = new("ViewportFrame", {
		Size = UDim2.new(1, -12, 0, 196),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 190),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		ZIndex = Z,
	}, c)
	local cam = new("Camera", { FieldOfView = 32 }, vp)
	vp.CurrentCamera = cam
	-- タイプの アイコン（左上）
	image(c, Art.Type[j.Id] or "", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(-8, -10), ZIndex = Z + 2, Rotation = -8 })
	-- 名前の 帯
	local plateImg = Art.UI.plate[j.Id]
	local plate = image(c, plateImg or Art.UI.btn.grey, { Size = UDim2.new(1, 14, 0, 52), Position = UDim2.fromOffset(-7, 196), ScaleType = Enum.ScaleType.Stretch, ZIndex = Z + 1 })
	if not plateImg then
		plate.ImageColor3 = j.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	end
	local nm = label(plate, { Size = UDim2.new(1, -40, 0.7, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Text = j.Name, TextStrokeTransparency = 1, ZIndex = Z + 2 })
	new("UIStroke", { Thickness = 3, Color = INK }, nm)
	label(c, { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 250), Text = j.Desc, Font = JP2, TextStrokeTransparency = 0.5, TextWrapped = true, ZIndex = Z })
	local ult = j.Moves.ult
	local ub = new("Frame", { Size = UDim2.new(1, -16, 0, 28), Position = UDim2.fromOffset(8, 288), BackgroundColor3 = INK, BackgroundTransparency = 0.25, ZIndex = Z }, c)
	corner(ub, 8)
	label(ub, { Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "奥義  " .. (ult and ult.Name or ""), TextColor3 = YELLOW, ZIndex = Z })
	-- えらんでる しるし
	local sel = label(c, { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.new(0, 8, 1, -36), Text = "タップで へんしん", Font = JP2, ZIndex = Z })
	local stamp = label(c, { Size = UDim2.fromOffset(120, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -10), Text = "SELECTED", Font = EN, TextColor3 = YELLOW, Rotation = 8, Visible = false, ZIndex = Z + 3 })
	local card = { btn = c, stroke = st, color = j.Color, vp = vp, cam = cam, model = nil, sel = sel, stamp = stamp, phase = order * 1.7, id = j.Id }
	c.Activated:Connect(function()
		self.ctx.fx:play("click")
		-- ぽんと はねる
		local sc = c:FindFirstChildOfClass("UIScale") or new("UIScale", {}, c)
		sc.Scale = 0.94
		TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		self:_call("selectJob", j.Id)
	end)
	return card
end

-- じぶんの アバターを コピーして、それぞれの 変異を つける
function UI:_refreshAvatars()
	local char = player.Character
	if not char then
		return
	end
	local Mutation = require(Shared:WaitForChild("Mutation"))
	for id, c in self.jobCards do
		if c.model then
			c.model:Destroy()
			c.model = nil
		end
		local ok, m = pcall(function()
			local was = char.Archivable
			char.Archivable = true
			local cl = char:Clone()
			char.Archivable = was
			return cl
		end)
		if ok and m then
			for _, d in m:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Attachment") and d.Name == "HA_Aura" then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			pcall(Mutation.apply, m, id)
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m.PrimaryPart = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if m.PrimaryPart then
				m:PivotTo(CFrame.Angles(0, math.rad(180), 0))
				local _, size = m:GetBoundingBox()
				local h = math.max(size.Y, 4)
				local dist = h * 1.75 + 2
				c.cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.06, dist), Vector3.new(0, 0, 0))
			end
			m.Parent = c.vp
			c.model = m
		end
	end
end

function UI:setJob(id: string)
	for jid, c in self.jobCards do
		local on = jid == id
		c.stroke.Color = on and YELLOW or INK
		c.stroke.Thickness = on and 6 or 4
		c.stamp.Visible = on
		c.sel.Text = on and "いまの タイプ" or "タップで へんしん"
		c.sel.TextColor3 = on and YELLOW or Color3.new(1, 1, 1)
	end
	local img = self.menuType:FindFirstChild("Icon") :: ImageLabel?
	if img then
		img.Image = Art.Type[id] or ""
	end
end

----------------------------------------------------------------- へや
local STATE_TEXT = { Empty = "あき", Recruiting = "ぼしゅう中", InMatch = "たいせん中" }
local STATE_COLOR = { Empty = GREY, Recruiting = GREEN, InMatch = RED }

function UI:_buildRoomWindows()
	local win, body = Style.window(self.gui, "へやを えらぶ", 600, 380, Art.UI.ic.door)
	self.roomsWin = win
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	self.roomRows = {}
	for i = 1, GameConfig.Rooms.Count do
		local r = new("Frame", { Size = UDim2.new(1, 0, 0, 68), BackgroundColor3 = Style.ROW, LayoutOrder = i }, body)
		corner(r, 12)
		local st = stroke(r, 2)
		label(r, { Size = UDim2.fromOffset(70, 50), Position = UDim2.fromOffset(8, 9), Text = "ROOM\n" .. i, Font = EN, TextColor3 = YELLOW })
		local badge = new("Frame", { Size = UDim2.fromOffset(110, 26), Position = UDim2.fromOffset(86, 8), BackgroundColor3 = GREY }, r)
		corner(badge, 8)
		local bt = label(badge, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = "あき" })
		local info = label(r, { Size = UDim2.new(1, -350, 0, 24), Position = UDim2.fromOffset(86, 38), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
		local count = label(r, { Size = UDim2.fromOffset(90, 30), Position = UDim2.new(1, -250, 0, 6), Text = "", Font = EN })
		local host = label(r, { Size = UDim2.fromOffset(180, 22), Position = UDim2.new(1, -350, 0, 10), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Right, Visible = false })
		local b = button(r, "つくる", PURPLE, { Size = UDim2.fromOffset(140, 50), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0) })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			local info = self.rooms[i]
			if not info or info.state == "Empty" then
				self:openCreate(i)
			elseif info.state == "Recruiting" then
				self:_call("roomJoin", i)
			end
		end)
		self.roomRows[i] = { frame = r, stroke = st, badge = badge, badgeText = bt, info = info, count = count, host = host, btn = b }
	end

	-- つくる まど
	local cw, cb = Style.window(self.gui, "へやを つくる", 560, 360)
	self.createWin = cw
	self.createOpt = { stage = "random", max = 4, bots = true }
	local function section(y: number, text: string)
		label(cb, { Size = UDim2.fromOffset(140, 30), Position = UDim2.fromOffset(4, y + 10), Text = text, TextXAlignment = Enum.TextXAlignment.Left })
	end
	local function choices(y: number, opts: { { any } }, key: string)
		local btns = {}
		local holder = new("Frame", { Size = UDim2.new(1, -150, 0, 50), Position = UDim2.fromOffset(148, y), BackgroundTransparency = 1 }, cb)
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, holder)
		local function refresh()
			for _, bb in btns do
				local on = self.createOpt[key] == bb.value
				bb.btn.BackgroundColor3 = on and PURPLE or GREY
				bb.btn.TextColor3 = on and YELLOW or rgb(200, 200, 215)
			end
		end
		for _, o in opts do
			local w = math.floor((390 - 6 * (#opts - 1)) / #opts)
			local b = button(holder, o[2], GREY, { Size = UDim2.fromOffset(w, 48) })
			table.insert(btns, { btn = b, value = o[1] })
			b.Activated:Connect(function()
				self.ctx.fx:play("click")
				self.createOpt[key] = o[1]
				refresh()
			end)
		end
		refresh()
		return refresh
	end
	section(0, "ステージ")
	local stageOpts = { { "random", "ランダム" } }
	for _, st in StageConfig.List do
		table.insert(stageOpts, { st.Id, st.Name })
	end
	self.createRefresh = {}
	table.insert(self.createRefresh, choices(0, stageOpts, "stage"))
	section(62, "人数")
	table.insert(self.createRefresh, choices(62, { { 2, "2人" }, { 3, "3人" }, { 4, "4人" } }, "max"))
	section(124, "あいた せき")
	table.insert(self.createRefresh, choices(124, { { true, "NPC で うめる" }, { false, "人だけ" } }, "bots"))
	local go = button(cb, "この へやを つくる", GREEN, { Size = UDim2.fromOffset(300, 60), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4) })
	Style.icon(go, Art.UI.ic.check)
	go.Activated:Connect(function()
		self.ctx.fx:play("click")
		local o = self.createOpt
		self:_call("roomCreate", self.createRoomId or 1, o.stage, o.max, o.bots)
	end)
end

function UI:openRooms()
	self:open(self.roomsWin)
	self:_call("refreshRooms")
end

function UI:openCreate(id: number)
	self.createRoomId = id
	local t = self.createWin:FindFirstChild("Title", true) :: TextLabel?
	if t then
		t.Text = ("ROOM %d を つくる"):format(id)
	end
	self:open(self.createWin)
end

function UI:setRooms(list: { any })
	self.rooms = list
	local mine = self.myRoom and self.myRoom.id
	for i, row in self.roomRows do
		local r = list[i]
		if r then
			row.badge.BackgroundColor3 = STATE_COLOR[r.state] or GREY
			row.badgeText.Text = STATE_TEXT[r.state] or r.state
			row.stroke.Color = mine == i and YELLOW or INK
			if r.state == "Empty" then
				row.info.Text = "だれも いないよ。へやを つくろう！"
				row.count.Text = ""
				row.host.Visible = false
				row.btn.Text = "つくる"
				row.btn.BackgroundColor3 = PURPLE
				row.btn.Visible = mine == nil
			else
				row.info.Text = ("%s ・ %s"):format(r.stageName, r.bots and "NPCあり" or "人だけ")
				row.count.Text = ("%d/%d"):format(r.count, r.max)
				row.host.Visible = true
				row.host.Text = r.hostName or ""
				Style.icon(row.host, Art.Icon.crown)
				if mine == i then
					row.btn.Text = "入っている"
					row.btn.BackgroundColor3 = GREY
					row.btn.Visible = true
				elseif r.state == "InMatch" then
					row.btn.Visible = false
				elseif r.count >= r.max then
					row.btn.Text = "まんいん"
					row.btn.BackgroundColor3 = GREY
					row.btn.Visible = true
				else
					row.btn.Text = "入る"
					row.btn.BackgroundColor3 = GREEN
					row.btn.Visible = true
				end
			end
		end
	end
	self:_call("updateGates", list)
end

-- じぶんの へや（右がわの 小さな まど）
function UI:_buildMyRoom()
	local f = new("Frame", { Size = UDim2.fromOffset(250, 300), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, self.top + 6), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 5 }, self.gui)
	corner(f, 14)
	stroke(f, 3)
	autoScale(f, 760, 0.55, 1)
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = PURPLE }, f)
	corner(head, 14)
	self.myTitle = label(head, { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), Text = "ROOM 1", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
	self.myInfo = label(f, { Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(8, 44), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
	local list = new("Frame", { Size = UDim2.new(1, -16, 0, 130), Position = UDim2.fromOffset(8, 68), BackgroundTransparency = 1 }, f)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	self.myList = list
	self.myMain = button(f, "スタート！", GREEN, { Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -104) })
	self.myMain.Activated:Connect(function()
		self.ctx.fx:play("click")
		local r = self.myRoom
		if not r then
			return
		end
		if r.hostId == player.UserId then
			self:_call("roomStart")
		else
			local me
			for _, m in r.members do
				if m.id == player.UserId then
					me = m
				end
			end
			self:_call("roomReady", not (me and me.ready))
		end
	end)
	local leave = button(f, "へやを ぬける", rgb(90, 60, 70), { Size = UDim2.new(1, -16, 0, 40), Position = UDim2.new(0, 8, 1, -50) })
	leave.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("roomLeave")
	end)
	self.myRoomFrame = f
end

function UI:setMyRoom(info: any)
	self.myRoom = info
	local f = self.myRoomFrame
	if not info then
		f.Visible = false
		self.feed.Visible = true
		self:setRooms(self.rooms)
		return
	end
	f.Visible = self.mode == "lobby"
	self.feed.Visible = not f.Visible
	self.myTitle.Text = ("ROOM %d"):format(info.id)
	self.myInfo.Text = ("%s ・ %d/%d ・ %s"):format(info.stageName, info.count, info.max, info.bots and "NPCあり" or "人だけ")
	for _, c in self.myList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local amHost = info.hostId == player.UserId
	local meReady = false
	for i, m in info.members do
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Style.ROW, LayoutOrder = i }, self.myList)
		corner(row, 8)
		local mark = m.host and Art.Icon.crown or (m.ready and Art.UI.ic.check or Art.UI.ic.wait)
		local ml = label(row, { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3), Text = m.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = m.id == player.UserId and YELLOW or Color3.new(1, 1, 1) })
		Style.icon(ml, mark)
		if m.id == player.UserId then
			meReady = m.ready
		end
	end
	if info.state == "InMatch" then
		self.myMain.Text = "たいせん中…"
		self.myMain.BackgroundColor3 = GREY
		Style.icon(self.myMain, Art.UI.ic.wait)
	elseif amHost then
		self.myMain.Text = info.canStart and "スタート！" or "みんなを まっている…"
		Style.icon(self.myMain, info.canStart and Art.UI.ic.start or Art.UI.ic.wait)
		self.myMain.BackgroundColor3 = info.canStart and GREEN or GREY
	else
		self.myMain.Text = meReady and "じゅんび やめる" or "じゅんび OK！"
		Style.icon(self.myMain, (not meReady) and Art.UI.ic.ready or nil)
		self.myMain.BackgroundColor3 = meReady and GREY or GREEN
	end
	self:setRooms(self.rooms)
end

function UI:setGatePrompt(id: number?)
	if id and self.mode == "lobby" and not self.roomsWin.Visible and not self.createWin.Visible then
		self.gatePrompt.Text = ("ROOM %d を ひらく"):format(id)
		Style.icon(self.gatePrompt, Art.UI.ic.door)
		self.gatePrompt.Visible = true
	else
		self.gatePrompt.Visible = false
	end
end

----------------------------------------------------------------- ショップ
function UI:_buildShop()
	local win, body = Style.window(self.gui, "オーラ ショップ（見た目だけ）", 640, 400, Art.UI.ic.shop)
	self.shopWin = win
	local grid = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0 }, body)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(140, 150), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	self.shopCards = {}
	for _, a in CosmeticConfig.Auras do
		local c = new("Frame", { BackgroundColor3 = Style.ROW, LayoutOrder = a.Order }, grid)
		corner(c, 12)
		local st = stroke(c, 3)
		local sw = new("Frame", { Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), BackgroundColor3 = a.Colors[1] }, c)
		corner(sw, 31)
		stroke(sw, 3)
		if #a.Colors > 1 then
			local kps = {}
			for i, col in a.Colors do
				table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#a.Colors - 1), col))
			end
			sw.BackgroundColor3 = Color3.new(1, 1, 1)
			new("UIGradient", { Color = ColorSequence.new(kps), Rotation = 45 }, sw)
		end
		if a.Style == "none" then
			sw.BackgroundColor3 = rgb(60, 60, 70)
		end
		label(c, { Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 72), Text = a.Name })
		local b = button(c, "", GREEN, { Size = UDim2.new(1, -14, 0, 42), Position = UDim2.new(0, 7, 1, -48) })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			local prof = self.ctx.state.profile or {}
			if (prof.OwnedAuras or {})[a.Id] then
				self:_call("equipAura", a.Id)
			else
				self:_call("buyAura", a.Id)
			end
		end)
		self.shopCards[a.Id] = { btn = b, stroke = st, aura = a }
	end
end

function UI:openShop()
	self:refreshShop()
	self:open(self.shopWin)
end

function UI:refreshShop()
	local prof = self.ctx.state.profile or {}
	local owned = prof.OwnedAuras or { none = true }
	local coins = prof.Coins or 0
	for id, c in self.shopCards do
		local a = c.aura
		if prof.Aura == id then
			c.btn.Text = "そうび中"
			c.btn.BackgroundColor3 = GREY
			c.stroke.Color = YELLOW
		elseif owned[id] then
			c.btn.Text = "つける"
			c.btn.BackgroundColor3 = PURPLE
			c.stroke.Color = INK
		else
			c.btn.Text = tostring(a.Price)
			Style.icon(c.btn, Art.Icon.coin)
			c.btn.BackgroundColor3 = coins >= a.Price and GREEN or rgb(70, 60, 80)
			c.stroke.Color = INK
		end
	end
end

----------------------------------------------------------------- せってい
function UI:_buildSettings()
	local win, body = Style.window(self.gui, "せってい", 460, 260, Art.Icon.gear)
	self.setWin = win
	Style.icon(label(body, { Size = UDim2.fromOffset(180, 36), Position = UDim2.fromOffset(10, 14), Text = "BGM", TextXAlignment = Enum.TextXAlignment.Left }), Art.UI.ic.music)
	local mb = button(body, "ON", GREEN, { Size = UDim2.fromOffset(150, 50), Position = UDim2.new(1, -160, 0, 8) })
	mb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:_call("setMusic", not self.ctx.fx.musicOn)
	end)
	self.musicBtn = mb
	local hb = button(body, "あそびかた", PURPLE, { Size = UDim2.new(1, -20, 0, 54), Position = UDim2.fromOffset(10, 80) })
	Style.icon(hb, Art.UI.ic.help)
	hb.Activated:Connect(function()
		self.ctx.fx:play("click")
		self:closeAll()
		self:showTutorial()
	end)
end

function UI:setMusic(on: boolean)
	self.musicBtn.Text = on and "ON" or "OFF"
	self.musicBtn.BackgroundColor3 = on and GREEN or GREY
end

----------------------------------------------------------------- あそびかた
function UI:_buildTutorial()
	local win, body, close = Style.window(self.gui, "あそびかた", 700, 390)
	self.tutWin = win
	local ctrl
	if TOUCH then
		ctrl = "左の スティックで いどう\nジャンプボタンで ジャンプ（空中で もう1回）\nこうげき／ひっさつボタン（れんだで 3だん）\nスティックを 横に はじいて すぐ こうげきで スマッシュ！\nスティックを 上に たおしながら おすと 上わざ・ふっき"
	else
		ctrl = "A / D … いどう　Space … ジャンプ\nJ・左クリック … こうげき（れんだで 3だん）\nA/D を はじいて すぐ J … スマッシュ\nK・右クリック … ひっさつ\nW を おしながら … 上わざ・ふっき\nS … 足場を おりる"
	end
	local pages = {
		{ img = Art.UI.tutorial[1], head = "当てて % を ためろ！", text = "こうげきを 当てると あいての % が たまる。\n% が 高いほど、遠くへ ふっとぶよ！" },
		{ img = Art.UI.tutorial[2], head = "場外へ ふっとばせ！", text = "ステージの 外まで ふっとばせば KO！\nじぶんも 落ちないように 空中ジャンプで もどろう。" },
		{ img = Art.Icon.attack, head = "そうさ", text = ctrl },
		{ img = Art.UI.tutorial[3], head = "奥義で 一発逆転！", text = (TOUCH and "ゲージが MAX で 奥義ボタンが 光る！" or "ゲージが MAX に なったら L（Q）で 奥義！") .. "\n左の「へや」から へやを つくって 友だちと たいせんしよう。" },
	}
	local pic = image(body, "", { Size = UDim2.fromOffset(250, 250), Position = UDim2.fromOffset(4, 8), ScaleType = Enum.ScaleType.Crop, ZIndex = 42 })
	corner(pic, 10)
	stroke(pic, 4)
	local head = label(body, { Size = UDim2.new(1, -290, 0, 40), Position = UDim2.fromOffset(276, 8), Text = "", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 42 })
	new("UIStroke", { Thickness = 3, Color = INK }, head)
	local text = label(body, { Size = UDim2.new(1, -290, 0, 190), Position = UDim2.fromOffset(276, 58), Text = "", Font = JP2, TextWrapped = true, TextScaled = false, TextSize = 19, LineHeight = 1.3, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	local pageNo = label(body, { Size = UDim2.fromOffset(90, 32), Position = UDim2.new(0, 12, 1, -46), Text = "", Font = EN, ZIndex = 42 })
	local nextB = button(body, "つぎへ ▶", GREEN, { Size = UDim2.fromOffset(210, 54), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -6), ZIndex = 42 })
	local i = 1
	local function show()
		local pg = pages[i]
		pic.Image = pg.img
		pic.ScaleType = pg.img == Art.Icon.attack and Enum.ScaleType.Fit or Enum.ScaleType.Crop
		head.Text = pg.head
		text.Text = pg.text
		pageNo.Text = ("%d / %d"):format(i, #pages)
		nextB.Text = i < #pages and "つぎへ ▶" or "はじめる！"
	end
	self.tutShow = function()
		i = 1
		show()
	end
	nextB.Activated:Connect(function()
		self.ctx.fx:play("click")
		if i < #pages then
			i += 1
			show()
		else
			win.Visible = false
			self:_call("tutorialDone")
		end
	end)
	close.Activated:Connect(function()
		self:_call("tutorialDone")
	end)
end

function UI:showTutorial()
	self.tutShow()
	self.tutWin.Visible = true
	self.title.Visible = false
end

----------------------------------------------------------------- 場面の きりかえ（ロード画面）
function UI:_buildTransition()
	local tg = new("ScreenGui", { Name = "HeroTrans", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(18, 8, 32), BorderSizePixel = 0 }, tg)
	local art = image(bg, Art.UI.loading, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop })
	local wipe = image(bg, Art.UI.wipe, { Size = UDim2.fromScale(0.9, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.6, 0.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	local t = label(wipe, { Size = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = "", Font = Style.JP, Rotation = -8, ZIndex = 3, TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 4, Color = INK }, t)
	self.trans = { gui = tg, bg = bg, art = art, wipe = wipe, text = t }
end

-- きりかえの ときに 一瞬 ロード画面を はさむ（テレポートを かくす）
function UI:transition(text: string?, hold: number?)
	local T = self.trans
	if not T then
		return
	end
	local token = {}
	self.transToken = token
	T.text.Text = text or ""
	T.gui.Enabled = true
	T.bg.BackgroundTransparency = 1
	T.art.ImageTransparency = 1
	T.wipe.ImageTransparency = 0
	T.text.TextTransparency = 0
	T.wipe.Position = UDim2.fromScale(-0.6, 0.5)
	TweenService:Create(T.bg, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
	TweenService:Create(T.art, TweenInfo.new(0.12), { ImageTransparency = 0.15 }):Play()
	TweenService:Create(T.wipe, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	self.ctx.fx:play("swing", 0.8, 0.6)
	task.delay(0.22 + (hold or 0.6), function()
		if self.transToken ~= token then
			return
		end
		TweenService:Create(T.wipe, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(1.6, 0.5) }):Play()
		TweenService:Create(T.bg, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(T.art, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		task.delay(0.32, function()
			if self.transToken == token then
				T.gui.Enabled = false
			end
		end)
	end)
end

----------------------------------------------------------------- 奥義カットイン
function UI:_buildUltBanner()
	-- 画面を ふさがない 小さな タグ（上の まんなか、奥義ゲージの 下）
	local tag = new("Frame", { Name = "UltTag", Size = UDim2.fromOffset(330, 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.top + 100), BackgroundColor3 = PURPLE, Visible = false, ZIndex = 45 }, self.gui)
	corner(tag, 25)
	stroke(tag, 4)
	self.ultIcon = image(tag, "", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(6, 3), ZIndex = 47 })
	label(tag, { Size = UDim2.fromOffset(70, 26), Position = UDim2.fromOffset(52, 2), Text = "奥義！", TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 47 })
	self.ultWho = label(tag, { Size = UDim2.fromOffset(190, 22), Position = UDim2.fromOffset(126, 5), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 47 })
	self.ultName = label(tag, { Size = UDim2.fromOffset(266, 24), Position = UDim2.fromOffset(52, 24), Text = "", Font = Style.JP, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 47 })
	self.ultScale = autoScale(tag, 520, 0.55, 1)
	self.ultBar = tag
	-- 画面の ふちが 光る（まんなかは 見える）
	local edge = new("Frame", { Name = "UltEdge", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 44 }, self.gui)
	local sides = {}
	local function side(size: UDim2, pos: UDim2, rot: number)
		local f = new("Frame", { Size = size, Position = pos, BackgroundColor3 = YELLOW, BorderSizePixel = 0, ZIndex = 44 }, edge)
		new("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(0.15, 1) }, f)
		table.insert(sides, f)
	end
	side(UDim2.new(1, 0, 0, 70), UDim2.fromScale(0, 0), 90)
	side(UDim2.new(1, 0, 0, 70), UDim2.new(0, 0, 1, -70), -90)
	side(UDim2.new(0, 70, 1, 0), UDim2.fromScale(0, 0), 0)
	side(UDim2.new(0, 70, 1, 0), UDim2.new(1, -70, 0, 0), 180)
	self.ultEdge = edge
	self.ultSides = sides
end

function UI:ultBanner(job: string, moveName: string, isMe: boolean, who: string?)
	local jc = JobConfig.get(job)
	local col = jc and jc.Color or YELLOW
	local tag = self.ultBar
	tag.BackgroundColor3 = col:Lerp(Color3.new(0, 0, 0), 0.35)
	self.ultIcon.Image = Art.Type[job] or ""
	self.ultName.Text = moveName
	self.ultWho.Text = isMe and "" or (who or "")
	tag.Visible = true
	tag.Rotation = -6
	local base = self.ultScale:GetAttribute("Base") or 1
	self.ultScale.Scale = base * 1.6
	TweenService:Create(self.ultScale, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Scale = base }):Play()
	TweenService:Create(tag, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Rotation = 0 }):Play()
	-- ふちの 光
	self.ultEdge.Visible = true
	for _, f in self.ultSides do
		f.BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.25)
		f.BackgroundTransparency = 0
		TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end
	self.flash.BackgroundTransparency = 0.8
	TweenService:Create(self.flash, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	local token = {}
	self.ultToken = token
	task.delay(1.1, function()
		if self.ultToken ~= token then
			return
		end
		TweenService:Create(self.ultScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.delay(0.13, function()
			if self.ultToken == token then
				tag.Visible = false
				self.ultEdge.Visible = false
			end
		end)
	end)
end

----------------------------------------------------------------- しあい中の %カード
function UI:_buildHud()
	local hud = new("Frame", { Size = UDim2.new(1, -20, 0, 126), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), BackgroundTransparency = 1 }, self.gui)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, hud)
	self.hud = hud
	-- じぶんの 奥義ゲージ（上の まんなか、タイマーの 下）
	local um = image(self.gui, Art.UI.meter, { Name = "UltMeter", Size = UDim2.fromOffset(300, 45), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, self.top + 52), ScaleType = Enum.ScaleType.Stretch, Visible = false, ZIndex = 3 })
	local track = new("Frame", { Size = UDim2.fromScale(0.71, 0.36), Position = UDim2.fromScale(0.145, 0.31), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3 }, um)
	self.ultFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0, ZIndex = 3 }, track)
	new("UIGradient", { Color = ColorSequence.new(rgb(255, 210, 40), rgb(130, 255, 90)) }, self.ultFill)
	self.ultLabel = label(um, { Size = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Text = "奥義", Font = JP2, ZIndex = 4 })
	self.ultMeter = um
	autoScale(um, 520, 0.55, 1)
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
	-- 入った じゅんに 色（赤・青・黄・緑）
	self.slotN = (self.slotN or 0) + 1
	local slot = (self.slotN - 1) % 4 + 1
	local fr = new("Frame", { Size = UDim2.fromOffset(176, 124), BackgroundTransparency = 1 }, self.hud)
	local art = image(fr, Art.UI.card[slot], { Size = UDim2.fromOffset(176, 113), ScaleType = Enum.ScaleType.Stretch })
	local icon = image(art, Art.Type[f.job] or "", { Size = UDim2.fromScale(0.3, 0.47), Position = UDim2.fromScale(0.115, 0.27) })
	local pct = label(art, { Size = UDim2.fromScale(0.46, 0.42), Position = UDim2.fromScale(0.46, 0.17), Text = "0%", Font = EN, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 1 })
	new("UIStroke", { Thickness = 3, Color = INK }, pct)
	local name = label(art, { Size = UDim2.fromScale(0.46, 0.15), Position = UDim2.fromScale(0.46, 0.58), Text = f.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Right })
	if f.bot then
		Style.icon(name, Art.Icon.bot)
	end
	local stocks = label(art, { Size = UDim2.fromScale(0.46, 0.12), Position = UDim2.fromScale(0.46, 0.73), Text = "", TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 1 })
	-- 奥義ゲージ（カードの 下）
	local mback = new("Frame", { Size = UDim2.new(1, -30, 0, 8), Position = UDim2.new(0, 14, 1, -10), BackgroundColor3 = rgb(15, 8, 25), BorderSizePixel = 0 }, fr)
	corner(mback, 4)
	stroke(mback, 2)
	local mfill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0 }, mback)
	corner(mfill, 4)
	local you = label(fr, { Size = UDim2.fromOffset(52, 22), Position = UDim2.fromOffset(4, -10), Text = "YOU", Font = EN, TextColor3 = YELLOW, Visible = false, Rotation = -8 })
	c = { frame = fr, art = art, icon = icon, pct = pct, name = name, stocks = stocks, mfill = mfill, you = you, slot = slot, last = -1 }
	self.cards[f.id] = c
	return c
end

function UI:setFighters(list: { any })
	local seen = {}
	local myId = player.UserId
	local myMeter = 0
	for i, f in list do
		if f.id == myId then
			myMeter = f.meter or 0
		end
		if self.mode == "match" then
			seen[f.id] = true
			local c = self:_card(f)
			local jc = JobConfig.get(f.job)
			c.frame.LayoutOrder = f.id == myId and 0 or i
			c.you.Visible = f.id == myId
			c.icon.Image = Art.Type[f.job] or ""
			c.name.Text = f.name
			local p = math.floor(f.pct)
			c.pct.Text = (f.out and "OUT") or (f.dead and "—") or (p .. "%")
			c.pct.TextColor3 = f.out and rgb(150, 150, 160) or GameConfig.pctColor(p)
			if p > c.last and c.last >= 0 and not f.dead then
				c.pct.Rotation = math.random(-8, 8)
				c.pct.Size = UDim2.fromScale(0.52, 0.5)
				TweenService:Create(c.pct, TweenInfo.new(0.2), { Rotation = 0, Size = UDim2.fromScale(0.46, 0.42) }):Play()
			end
			c.last = p
			c.stocks.Text = string.rep("● ", math.max(0, f.stocks or 0))
			c.stocks.TextColor3 = jc and jc.Color or Color3.new(1, 1, 1)
			local m = math.clamp((f.meter or 0) / 100, 0, 1)
			c.mfill.Size = UDim2.fromScale(m, 1)
			c.mfill.BackgroundColor3 = m >= 1 and Color3.fromHSV((os.clock() * 0.8) % 1, 0.6, 1) or YELLOW
			c.art.ImageTransparency = f.out and 0.5 or 0
		end
	end
	for id, c in self.cards do
		if not seen[id] then
			c.frame:Destroy()
			self.cards[id] = nil
		end
	end
	if next(self.cards) == nil then
		self.slotN = 0
	end
	self:setMeter(myMeter)
end

----------------------------------------------------------------- タッチの ボタン
function UI:_buildTouch()
	if not UserInputService.TouchEnabled then
		return
	end
	local tg = new("ScreenGui", { Name = "HeroTouch", ResetOnSpawn = false, DisplayOrder = 5, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local holder = new("Frame", { Size = UDim2.fromOffset(300, 250), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), BackgroundTransparency = 1 }, tg)
	autoScale(holder, 600, 0.65, 1.1)
	local function round(img: string, pos: UDim2, size: number, kind: string): ImageButton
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
			if kind == "jump" then
				self.ctx.fighter:touchJump()
			else
				self.ctx.fighter:press(kind)
			end
		end
		b.MouseButton1Down:Connect(fire)
		b.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch then
				fire()
			end
		end)
		return b
	end
	-- ならび：右下 ジャンプ、その左 こうげき、上に わざ・奥義（かさならない）
	round(Art.Icon.jump, UDim2.fromOffset(246, 196), 100, "jump")
	round(Art.Icon.attack, UDim2.fromOffset(128, 188), 112, "attack")
	round(Art.Icon.special, UDim2.fromOffset(210, 80), 90, "special")
	local ult = round(Art.Icon.burst, UDim2.fromOffset(84, 74), 82, "ult")
	-- Roblox の ジャンプボタンは かくす（じぶんの ボタンと かさなるので）
	task.spawn(function()
		while tg.Parent do
			local tgui = player.PlayerGui:FindFirstChild("TouchGui")
			local jb = tgui and tgui:FindFirstChild("JumpButton", true)
			if jb and jb:IsA("GuiObject") and jb.Visible then
				jb.Visible = false
			end
			task.wait(0.5)
		end
	end)
	ult.ImageTransparency = 0.6
	self.ultBtn = ult
	self.touch = tg
end

function UI:setMeter(m: number)
	local full = m >= 100
	if self.ultFill then
		self.ultFill.Size = UDim2.fromScale(math.clamp(m / 100, 0, 1), 1)
		self.ultLabel.Text = full and "奥義 OK!" or ("奥義 %d%%"):format(math.floor(m))
		self.ultLabel.TextColor3 = full and YELLOW or Color3.new(1, 1, 1)
		if full then
			self.ultFill.BackgroundColor3 = Color3.fromHSV((os.clock() * 0.8) % 1, 0.5, 1)
		end
	end
	if self.ultBtn then
		self.ultBtn.ImageTransparency = full and 0 or 0.65
		self.ultBtn.Rotation = full and math.sin(os.clock() * 6) * 8 or 0
	end
	if full and not self.meterWasFull and self.mode == "match" then
		self:notice(TOUCH and "奥義ボタンが つかえる！" or "奥義 OK！ L キーで はなて！", Art.UI.ic.star)
		self.ctx.fx:play("charge", 1.4, 0.5)
	end
	self.meterWasFull = full
end

----------------------------------------------------------------- 結果
function UI:_buildResults()
	local r = new("Frame", { Size = UDim2.fromOffset(620, 400), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 30, ClipsDescendants = true }, self.gui)
	corner(r, 18)
	stroke(r, 5)
	autoScale(r, 490, 0.5, 1.2)
	-- 表彰台の 背景 ＋ 下を 暗く
	local bgi = image(r, Art.UI.results, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 30 })
	corner(bgi, 18)
	local dim = new("Frame", { Size = UDim2.new(1, -24, 0, 232), Position = UDim2.fromOffset(12, 92), BackgroundColor3 = INK, BackgroundTransparency = 0.25, ZIndex = 30 }, r)
	corner(dim, 12)
	self.resTitle = label(r, { Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 6), Text = "RESULTS", Font = EN, TextColor3 = GREEN, TextStrokeTransparency = 1, ZIndex = 31 })
	new("UIStroke", { Thickness = 4, Color = INK }, self.resTitle)
	self.resSub = label(r, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 64), Text = "", Font = JP2, ZIndex = 31 })
	local list = new("Frame", { Size = UDim2.new(1, -40, 0, 216), Position = UDim2.fromOffset(20, 100), BackgroundTransparency = 1, ZIndex = 31 }, r)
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
	self.resTitle.TextColor3 = myRank == 1 and YELLOW or GREEN
	local why = info.why == "time" and "タイムアップ" or "けっちゃく"
	self.resSub.Text = (info.stageName or "") .. " ・ " .. why
	local medal = { Art.Icon.crown, "", "", "" }
	for _, row in info.rows or {} do
		local me = row.id == info.myId
		local fr = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = me and rgb(80, 40, 130) or Style.ROW, LayoutOrder = row.rank, ZIndex = 31 }, self.resList)
		corner(fr, 10)
		stroke(fr, 2, me and YELLOW or INK)
		if medal[row.rank] ~= "" then
			image(fr, medal[row.rank], { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 3), ZIndex = 32 })
		else
			label(fr, { Size = UDim2.fromOffset(40, 34), Position = UDim2.fromOffset(6, 6), Text = tostring(row.rank), Font = EN, ZIndex = 32 })
		end
		image(fr, Art.Type[row.job] or "", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(52, 6), ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.5, -96, 0, 30), Position = UDim2.fromOffset(92, 8), Text = row.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
		label(fr, { Size = UDim2.new(0.3, 0, 0, 26), Position = UDim2.new(0.5, 0, 0, 10), Text = ("KO %d ／ おち %d"):format(row.kos, row.falls), Font = JP2, ZIndex = 32 })
		if not row.bot then
			label(fr, { Size = UDim2.new(0.2, -10, 0, 26), Position = UDim2.new(0.8, 0, 0, 10), Text = "+" .. row.coins, TextColor3 = YELLOW, ZIndex = 32 })
			image(fr, Art.Icon.coin, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 8), ZIndex = 33 })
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
	self.menu.Visible = lobby
	self.timer.Visible = not lobby
	if self.ultMeter then
		self.ultMeter.Visible = not lobby
	end
	if self.help then
		self.help.Visible = lobby
	end
	if not lobby then
		self:closeAll()
		self.title.Visible = false
		self.gatePrompt.Visible = false
	end
	for id, c in self.cards do
		c.frame:Destroy()
		self.cards[id] = nil
	end
	self:setMyRoom(self.myRoom)
end

-- さいしょに タイトルを 見せて、すこししたら けす
function UI:introTitle()
	self.title.Visible = true
	task.delay(6, function()
		self.title.Visible = false
	end)
end

function UI:setCoins(n: number)
	self.coin.Text = tostring(n)
	if self.shopWin and self.shopWin.Visible then
		self:refreshShop()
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
	b.TextColor3 = color or YELLOW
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

function UI:notice(text: string, icon: string?)
	self.toast.Text = text
	self.toastIcon.Image = icon or ""
	self.toastIcon.Visible = icon ~= nil and icon ~= ""
	self.toastFrame.Visible = true
	local token = {}
	self.toastToken = token
	task.delay(2.5, function()
		if self.toastToken == token then
			self.toastFrame.Visible = false
		end
	end)
end

function UI:error(e: any)
	self:notice(errText(e), Art.UI.ic.warn)
end

function UI:feedKO(info: any)
	local text = info.byName and ("%s が %s を KO！"):format(info.byName, info.name) or ("%s が 場外へ…"):format(info.name)
	local fr = new("Frame", { Size = UDim2.fromOffset(300, 30), BackgroundColor3 = rgb(30, 15, 50), BackgroundTransparency = 0.15, LayoutOrder = -math.floor(os.clock() * 10) }, self.feed)
	corner(fr, 8)
	stroke(fr, 2)
	image(fr, info.byName and Art.UI.ic.ko or Art.UI.ic.fall, { Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(4, 0) })
	label(fr, { Size = UDim2.new(1, -42, 1, -6), Position = UDim2.fromOffset(36, 3), Text = text, Font = JP2 })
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
