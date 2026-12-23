--!strict
-- 期間イベントの 画面：右上の ふだ（週末 コイン2倍・お正月）、お年玉の まど、ロビーの お正月の かざり
--  * はじまり・おわりは サーバーの 時計で じどう（EventConfig）
--  * test＝持ち主が コードで 見た目だけ ためす とき
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("MissionConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))
local DiamondUI = require(script.Parent:WaitForChild("DiamondUI"))
local NewYearDeco = require(script.Parent:WaitForChild("NewYearDeco"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, GREEN, YELLOW, RED = Style.INK, Style.GREEN, Style.YELLOW, Style.RED
local JP2, EN = Style.JP2, Style.EN

local EventUI = {}
EventUI.__index = EventUI

function EventUI.new(ui: any)
	local self = setmetatable({}, EventUI)
	self.ui = ui
	self.test = false
	self.shown = ""
	self.now = DiamondUI.now
	self:_buildChips()
	self:_buildWindow()
	task.spawn(function()
		while ui.gui.Parent do
			self:tick()
			task.wait(1)
		end
		self:_deco(false)
	end)
	return self
end

function EventUI:_prof(): any
	return self.ui.ctx.state.profile or {}
end

-- お正月の 何日目か（ためし中は 1日目）
function EventUI:day(): (number?, number)
	local d, y = EventConfig.newYear(self.now())
	if not d and self.test then
		return 1, y
	end
	return d, y
end

----------------------------------------------------------------- 右上の ふだ（メニューの 左）
function EventUI:_buildChips()
	local ui = self.ui
	local box = new("Frame", { Name = "Events", Size = UDim2.fromOffset(216, 140), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, -14, 0, 0), BackgroundTransparency = 1 }, ui.menu)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Right }, box)
	-- 絵の ふだ（左に 絵、右の 無地に 文字）。x・w＝文字の 場所
	local function chip(order: number, img: string, h: number, x: number, w: number, y: number, fn: () -> ()): any
		local b = new("ImageButton", { Image = img, BackgroundTransparency = 1, AutoButtonColor = true, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromOffset(216, h), LayoutOrder = order, Visible = false }, box)
		local t = label(b, { Size = UDim2.fromScale(w, 0.44), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(x, y), Text = "", ZIndex = 2 })
		new("UIStroke", { Thickness = 2.5, Color = rgb(50, 8, 14) }, t)
		local dot = new("Frame", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -5, 0, 12), BackgroundColor3 = RED, Visible = false, ZIndex = 3 }, b)
		corner(dot, 9)
		stroke(dot, 2, Color3.new(1, 1, 1))
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			fn()
		end)
		return { b = b, t = t, dot = dot }
	end
	self.nyChip = chip(1, Art.Event.plate, 71, 0.31, 0.62, 0.52, function()
		self:open()
	end)
	self.wkChip = chip(2, Art.Event.week, 63, 0.36, 0.56, 0.54, function()
		ui:notice("土日は、試合・レイド・スライムのコインが2倍！", Art.Icon.coin)
	end)
end

----------------------------------------------------------------- お年玉の まど
function EventUI:_buildWindow()
	local win, body = Style.window(self.ui.gui, "お正月イベント", 780, 420, Art.Event.otoshi)
	self.win = win
	-- 初日の出の 絵（下は カードが 見やすい ように 少し 暗く）
	local bg = image(body, Art.Event.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 41 })
	corner(bg, 12)
	stroke(bg, 3)
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 41 }, body)
	corner(shade, 12)
	local head = label(body, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 12), Text = "1月1日〜3日は、毎日1回お年玉がもらえるよ", Font = JP2, ZIndex = 42 })
	new("UIStroke", { Thickness = 2.5, Color = INK }, head)
	local row = new("Frame", { Size = UDim2.new(1, -40, 0, 210), Position = UDim2.fromOffset(20, 50), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.cards = {}
	for i = 1, EventConfig.NewYear.To - EventConfig.NewYear.From + 1 do
		local c = new("Frame", { Size = UDim2.new(0, 158, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, LayoutOrder = i, ZIndex = 42 }, row)
		corner(c, 14)
		local st = stroke(c, 3)
		local grad = new("UIGradient", { Rotation = 90 }, c)
		label(c, { Size = UDim2.new(1, -10, 0, 26), Position = UDim2.fromOffset(5, 8), Text = Lang.f("1月%d日", i), AutoLocalize = false, Font = JP2, ZIndex = 43 })
		local pic = image(c, Art.Event.otoshi, { Size = UDim2.fromOffset(118, 118), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 92), ZIndex = 43 })
		image(c, Art.Dia.one, { Size = UDim2.fromOffset(36, 36), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -8), ZIndex = 43 })
		label(c, { Size = UDim2.fromOffset(70, 32), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 0, 1, -10), Text = "×" .. EventConfig.NewYear.Gift, AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
		local check = image(c, Art.UI.ic.check, { Size = UDim2.fromOffset(72, 72), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 94), ZIndex = 45, Visible = false })
		self.cards[i] = { stroke = st, grad = grad, check = check, pic = pic }
	end
	self.btn = button(body, "もらう", GREEN, { Size = UDim2.fromOffset(260, 54), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), ZIndex = 43 })
	self.btn.Activated:Connect(function()
		self:claim()
	end)
end

function EventUI:claim()
	local ui = self.ui
	ui.ctx.fx:play("click")
	if not EventConfig.canClaim(self:_prof(), self.now()) then
		self.win.Visible = false
		return
	end
	if self.busy then
		return
	end
	self.busy = true
	ui:_call("claimDaily", "newyear")
	self.busy = false
	self:refresh()
end

function EventUI:refresh()
	local p = self:_prof()
	local day, year = self:day()
	local real = EventConfig.newYear(self.now())
	local can = EventConfig.canClaim(p, self.now())
	for i, c in self.cards do
		local got = EventConfig.got(p, i, year)
		local now = day == i and not got
		local missed = day ~= nil and i < day and not got
		c.check.Visible = got
		c.pic.ImageTransparency = missed and 0.65 or got and 0.35 or 0
		c.stroke.Color = now and YELLOW or INK
		c.stroke.Thickness = now and 5 or 3
		c.grad.Color = ColorSequence.new(now and rgb(235, 70, 70) or got and rgb(56, 70, 84) or rgb(110, 40, 70), now and rgb(120, 16, 40) or rgb(34, 12, 34))
	end
	self.btn.Text = can and "もらう" or not real and "1月1日から" or real < #self.cards and "また明日" or "また来年"
end

function EventUI:open()
	if self.ui.mode ~= "lobby" then
		return
	end
	self:refresh()
	self.ui:open(self.win)
end

----------------------------------------------------------------- 1びょうごと
function EventUI:_deco(on: boolean)
	-- お正月の 大かんばんの うしろに なる ふだんの タイトルは しまう（この人の 画面だけ）
	local lobby = workspace:FindFirstChild("Stages") and workspace.Stages:FindFirstChild("Lobby")
	local sign = lobby and lobby:FindFirstChild("Sign")
	local sg = sign and sign:FindFirstChildWhichIsA("SurfaceGui")
	if sg and sg.Enabled == on then
		sg.Enabled = not on
	end
	if on and not self.deco then
		local d = NewYearDeco.build(StageConfig.LobbyCenter, workspace)
		self.deco = d
		local last = 0
		self.decoTurn = game:GetService("RunService").Heartbeat:Connect(function()
			local cam = self.ui.ctx.cam
			local yaw = cam and cam.is3D and cam.yaw or 0
			if math.abs(yaw - last) > 0.3 then
				last = yaw
				NewYearDeco.face(d, math.rad(yaw))
			end
		end)
	elseif not on and self.deco then
		self.decoTurn:Disconnect()
		self.deco:Destroy()
		self.deco = nil
	end
end

function EventUI:tick()
	local t = self.now()
	local p = self:_prof()
	local day, year = self:day()
	local soon = EventConfig.soon(t)
	local can = EventConfig.canClaim(p, t)
	self.wkChip.b.Visible = EventConfig.weekend(t) or self.test
	self.wkChip.t.Text = "コイン2倍"
	self.nyChip.b.Visible = day ~= nil or soon ~= nil
	self.nyChip.t.Text = day and "お年玉" or soon and Lang.f("お正月まで%d日", soon) or ""
	self.nyChip.dot.Visible = can
	self:_deco(day ~= nil)
	-- 日が かわったら 開いて いる まども あたらしく
	local key = year .. "-" .. tostring(day) .. tostring(can)
	if self.key ~= key then
		self.key = key
		self:refresh()
	end
	self:_auto(can, year .. "-" .. tostring(day))
end

-- その日 はじめて ロビーに いるとき 1回だけ ひらく（ログインボーナスの あと）
function EventUI:_auto(can: boolean, key: string)
	local ui, p = self.ui, self:_prof()
	if not can or not p.NewYear or self.shown == key or not ui.daily:free() then
		return
	end
	local _, login = MissionConfig.login(p)
	if login and ui.daily.shownDay ~= (p.Mission or {}).Day then
		return
	end
	self.shown = key
	self:open()
end

return EventUI
