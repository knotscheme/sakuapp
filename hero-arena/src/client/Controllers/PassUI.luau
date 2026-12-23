--!strict
-- シーズンパスの 画面（全画面）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Pass: any = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPassConfig"))
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))
local GachaUI: any = require(script.Parent:WaitForChild("GachaUI"))
local DiamondUI = require(script.Parent:WaitForChild("DiamondUI"))
local RunService = game:GetService("RunService")

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW, GREEN, PURPLE, GREY = Style.INK, Style.YELLOW, Style.GREEN, Style.PURPLE, Style.GREY
local JP2, EN = Style.JP2, Style.EN
local WHITE = Color3.new(1, 1, 1)
local MOON, NAVY = rgb(170, 224, 255), rgb(12, 22, 54)
local CW = 106 -- 1段の はば

local PassUI = {}
PassUI.__index = PassUI

function PassUI.new(ui: any)
	local self = setmetatable({}, PassUI)
	self.ui = ui
	self.cards = {} :: { any }
	self.built = 0
	self:_build()
	self:_button()
	return self
end

function PassUI:_prof(): any
	return self.ui.ctx.state.profile or {}
end
function PassUI:_state(): any
	return self:_prof().Pass or Pass.defaultState()
end

-- ホームの ボタン（アバターの 下）
function PassUI:_button()
	local ui = self.ui
	local b = new("ImageButton", { Name = "PassBtn", Size = UDim2.fromOffset(92, 104), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -4, 0, 180), BackgroundTransparency = 1, AutoButtonColor = false, Visible = false }, ui.menu)
	image(b, Art.UI.ic.ps_icon, { Size = UDim2.fromOffset(88, 88), Position = UDim2.fromOffset(2, 0) })
	local t = label(b, { Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 1, -24), Text = "パス", TextStrokeTransparency = 1, ZIndex = 2 })
	new("UIStroke", { Thickness = 3, Color = INK }, t)
	local dot = new("Frame", { Name = "Dot", Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -12, 0, 12), BackgroundColor3 = Style.RED, Visible = false, ZIndex = 3 }, b)
	corner(dot, 14)
	stroke(dot, 2, WHITE)
	self.dotText = label(dot, { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3), Text = "", AutoLocalize = false, Font = EN, ZIndex = 4 })
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function()
		sc.Scale = 0.9
	end)
	for _, e in { b.MouseButton1Up, b.MouseLeave } do
		e:Connect(function()
			sc.Scale = 1
		end)
	end
	b.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:open()
	end)
	self.btn, self.dot = b, dot
end

-- 全画面：うしろに 忍の 絵、左上に 名前・レベル・買う、下に ごほうびの 道
function PassUI:_build()
	local ui = self.ui
	local win = new("Frame", { Name = "PassWin", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(6, 12, 24), BorderSizePixel = 0, Active = true, ClipsDescendants = true, Visible = false, ZIndex = 45 }, ui.gui)
	self.win = win
	self.bg = image(win, Art.PassBg, { Name = "PassBg", Size = UDim2.fromScale(1.06, 1.06), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ScaleType = Enum.ScaleType.Crop, ZIndex = 45 })
	-- 文字の うしろだけ 暗く
	local function dark(size: UDim2, pos: UDim2, rot: number, a: number)
		local d = new("Frame", { Size = size, Position = pos, BackgroundColor3 = rgb(5, 10, 26), BorderSizePixel = 0, ZIndex = 45 }, win)
		new("UIGradient", { Rotation = rot, Transparency = NumberSequence.new(a, 1) }, d)
	end
	dark(UDim2.fromScale(0.62, 1), UDim2.new(), 0, 0.12)
	dark(UDim2.fromScale(1, 0.55), UDim2.fromScale(0, 0.45), -90, 0)
	-- ただよう 月の 光
	self.motes = {}
	for i = 1, 14 do
		local s = 3 + i % 4 * 2
		local m = new("Frame", { Size = UDim2.fromOffset(s, s), BackgroundColor3 = i % 3 == 0 and WHITE or MOON, BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 46 }, win)
		corner(m, 6)
		table.insert(self.motes, m)
	end
	-- 高さ 640 の つもりで ならべて、画面に あわせて ちぢめる
	local body = new("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 47 }, win)
	local fitS = new("UIScale", {}, body)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local k = math.clamp(math.min(vp.Y / 640, vp.X / 1040), 0.35, 2)
		fitS.Scale = k
		body.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	-- 左上：シーズンの 名前・のこり
	local top = new("Frame", { Size = UDim2.fromOffset(620, 256), Position = UDim2.fromOffset(40, 88), BackgroundTransparency = 1, ZIndex = 47 }, body)
	new("Frame", { Size = UDim2.fromOffset(6, 92), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = MOON, BorderSizePixel = 0, ZIndex = 47 }, top)
	local tt = label(top, { Size = UDim2.fromOffset(210, 28), Position = UDim2.fromOffset(20, 0), Text = "シーズンパス", TextColor3 = MOON, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 48 })
	new("UIStroke", { Thickness = 2, Color = INK }, tt)
	local pill = new("Frame", { Size = UDim2.fromOffset(128, 30), Position = UDim2.fromOffset(238, 0), BackgroundColor3 = rgb(12, 22, 54), BackgroundTransparency = 0.15, ZIndex = 47 }, top)
	corner(pill, 15)
	stroke(pill, 2, YELLOW)
	self.left = label(pill, { Size = UDim2.new(1, -20, 1, -10), Position = UDim2.fromOffset(10, 5), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = YELLOW, ZIndex = 48 })
	self.name = label(top, { Size = UDim2.fromOffset(500, 62), Position = UDim2.fromOffset(20, 34), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 1, ZIndex = 48 })
	new("UIStroke", { Thickness = 4, Color = rgb(10, 24, 70) }, self.name)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, rgb(150, 205, 255)) }, self.name)
	-- レベル（満月の まる）と ゲージ
	local moon = new("Frame", { Size = UDim2.fromOffset(74, 74), Position = UDim2.fromOffset(4, 104), BackgroundColor3 = WHITE, ZIndex = 49 }, top)
	corner(moon, 37)
	stroke(moon, 4, rgb(14, 28, 78))
	new("UIGradient", { Rotation = 60, Color = ColorSequence.new(WHITE, rgb(120, 180, 240)) }, moon)
	local halo = new("Frame", { Size = UDim2.fromOffset(94, 94), Position = UDim2.fromOffset(-10, -10), BackgroundColor3 = MOON, BackgroundTransparency = 0.7, ZIndex = 48 }, moon)
	corner(halo, 47)
	self.halo = halo
	label(moon, { Size = UDim2.fromOffset(40, 16), Position = UDim2.fromOffset(17, 9), Text = "Lv.", AutoLocalize = false, Font = EN, TextColor3 = NAVY, TextStrokeTransparency = 1, ZIndex = 50 })
	self.lv = label(moon, { Size = UDim2.fromOffset(58, 38), Position = UDim2.fromOffset(8, 25), Text = "1", AutoLocalize = false, Font = EN, TextColor3 = NAVY, TextStrokeTransparency = 1, ZIndex = 50 })
	local bar = new("Frame", { Size = UDim2.fromOffset(400, 34), Position = UDim2.fromOffset(84, 112), ZIndex = 47 }, top)
	self.fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = MOON, BorderSizePixel = 0, ZIndex = 48 }, bar)
	Style.gauge(bar, 34, { self.fill })
	self.xp = label(bar, { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 7), Text = "", AutoLocalize = false, Font = JP2, ZIndex = 51 })
	self.desc = label(top, { Size = UDim2.fromOffset(410, 22), Position = UDim2.fromOffset(92, 150), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rgb(205, 225, 255), ZIndex = 48 })
	-- ボタン：買う（買った あとは まとめて 受け取る）・動きを 見る
	local row = new("Frame", { Size = UDim2.fromOffset(620, 60), Position = UDim2.fromOffset(4, 188), BackgroundTransparency = 1, ZIndex = 47 }, top)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.buy = button(row, "", GREEN, { Size = UDim2.fromOffset(206, 60), LayoutOrder = 1, ZIndex = 48 })
	self.buy.Activated:Connect(function()
		self:_buy()
	end)
	self.all = button(row, "まとめて受け取る", GREEN, { Size = UDim2.fromOffset(236, 60), LayoutOrder = 2, ZIndex = 48 })
	self.all.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:_claim("all", 0)
	end)
	local see = button(row, "動きを見る", PURPLE, { Size = UDim2.fromOffset(160, 60), LayoutOrder = 3, ZIndex = 48 })
	see.Activated:Connect(function()
		ui.ctx.fx:play("click")
		local sn = self:_season()
		win.Visible = false
		ui:openAvatar(sn and sn.Skin)
	end)
	-- 右上：ダイヤ と とじる
	local d = new("Frame", { Size = UDim2.fromOffset(170, 42), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -112, 0, 20), BackgroundTransparency = 1, ZIndex = 48 }, body)
	image(d, Art.UI.btn.purple, { Size = UDim2.new(1, 12, 1, 10), Position = UDim2.fromOffset(-2, -4), ScaleType = Enum.ScaleType.Stretch, ZIndex = 48 })
	image(d, Art.Dia.one, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(-16, -4), ZIndex = 49 })
	self.dia = label(d, { Size = UDim2.new(1, -50, 1, -8), Position = UDim2.fromOffset(38, 4), Text = "0", AutoLocalize = false, Font = EN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 49 })
	DiamondUI.rainbow(self.dia)
	local x = Style.closeButton(body, { Size = UDim2.fromOffset(68, 68), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -28, 0, 8), ZIndex = 49 })
	x.Activated:Connect(function()
		ui.ctx.fx:play("click")
		win.Visible = false
	end)
	-- 下：ごほうびの 道
	local road = new("Frame", { Size = UDim2.new(1, 0, 0, 286), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = rgb(7, 14, 38), BackgroundTransparency = 0.28, BorderSizePixel = 0, ZIndex = 47 }, body)
	local edge = new("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 48 }, road)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(40, 70, 150)), ColorSequenceKeypoint.new(0.5, MOON), ColorSequenceKeypoint.new(1, rgb(40, 70, 150)) }) }, edge)
	for i, L in { { "パス", 12, 132, rgb(90, 150, 255), rgb(20, 40, 120) }, { "無料", 186, 86, rgb(96, 108, 150), rgb(34, 40, 70) } } do
		local tg = new("Frame", { Size = UDim2.fromOffset(74, L[3] :: number), Position = UDim2.fromOffset(28, L[2] :: number), BackgroundColor3 = WHITE, ZIndex = 48 }, road)
		corner(tg, 12)
		stroke(tg, 2, i == 1 and MOON or INK)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(L[4], L[5]) }, tg)
		label(tg, { Size = UDim2.new(1, -8, 0, 28), Position = i == 1 and UDim2.new(0, 4, 1, -38) or UDim2.new(0, 4, 0.5, -14), Text = L[1], ZIndex = 49 })
		if i == 1 then
			image(tg, Art.UI.ic.ps_icon, { Size = UDim2.fromOffset(78, 78), Position = UDim2.fromOffset(-2, 10), ZIndex = 49 })
		end
	end
	self.sf = new("ScrollingFrame", { Size = UDim2.new(1, -322, 1, -4), Position = UDim2.fromOffset(112, 4), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = MOON, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), ZIndex = 47 }, road)
	-- 右はし：さいごの ごほうび（いつも 見える）
	local goal = new("TextButton", { Text = "", AutoButtonColor = false, ClipsDescendants = true, Size = UDim2.new(0, 184, 1, -24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 12), BackgroundColor3 = WHITE, ZIndex = 48 }, road)
	corner(goal, 14)
	stroke(goal, 3, rgb(255, 206, 84))
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(176, 118, 24), rgb(20, 11, 5)) }, goal)
	local gm = new("Frame", { Size = UDim2.fromOffset(160, 160), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 112), BackgroundColor3 = rgb(255, 216, 120), BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 48 }, goal)
	corner(gm, 80)
	self.goalPic = image(goal, "", { Size = UDim2.fromOffset(250, 250), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 122), ZIndex = 49 })
	local gl = new("Frame", { Size = UDim2.new(1, 0, 0, 66), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(12, 6, 2), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 50 }, goal)
	label(gl, { Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 6), Text = "Lv." .. Pass.Max, AutoLocalize = false, Font = EN, ZIndex = 51 })
	self.goalName = label(gl, { Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 32), Text = "", TextColor3 = YELLOW, ZIndex = 51 })
	self.goalCheck = image(goal, Art.UI.ic.check, { Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Visible = false, ZIndex = 52 })
	goal.Activated:Connect(function()
		ui.ctx.fx:play("click")
		local r: any = Pass.reward(self:_season(), "p", Pass.Max)
		win.Visible = false
		ui:openAvatar(r and r.Skin)
	end)
	self:_live()
	-- 本当に 買う？
	local ask = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(6, 10, 26), BackgroundTransparency = 0.3, Visible = false, Active = true, ZIndex = 60 }, body)
	local box = new("Frame", { Size = UDim2.fromOffset(460, 300), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), BackgroundColor3 = NAVY, ZIndex = 61 }, ask)
	corner(box, 14)
	stroke(box, 4, MOON)
	image(box, Art.UI.ic.ps_icon, { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(18, 18), ZIndex = 62 })
	local q = label(box, { Size = UDim2.new(1, -140, 0, 96), Position = UDim2.fromOffset(126, 18), Text = Lang.f("シーズンパスをダイヤ%dで買いますか？", Pass.Price), AutoLocalize = false, TextWrapped = true, ZIndex = 62 })
	Style.cap(q, 26)
	local note = label(box, { Size = UDim2.new(1, -36, 0, 66), Position = UDim2.fromOffset(18, 124), Text = "このシーズンだけ有効。もらった物はずっと残ります。見た目だけで、強さは変わりません", Font = JP2, TextWrapped = true, TextColor3 = rgb(205, 220, 250), ZIndex = 62 })
	Style.cap(note, 18)
	local yes = button(box, "買う", GREEN, { Size = UDim2.new(0.5, -26, 0, 66), Position = UDim2.new(0.5, 8, 1, -86), ZIndex = 62 })
	yes.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.busy then
			return
		end
		self.busy = true
		local res = ui:_call("passBuy")
		self.busy = false
		ask.Visible = false
		if res and res.ok then
			ui.ctx.fx:play("cheer", 1.2, 0.8)
			local sk: any = EvoConfig.skin((self:_season() or {}).Skin)
			ui:notice(Lang.f("限定アバター「%s」をゲット！", Lang.t(sk and sk.Name or "")), Art.UI.ic.ps_icon)
		else
			ui:error(res and res.err)
		end
		self:refresh()
	end)
	local no = button(box, "やめる", GREY, { Size = UDim2.new(0.5, -26, 0, 66), Position = UDim2.new(0, 18, 1, -86), ZIndex = 62 })
	no.Activated:Connect(function()
		ui.ctx.fx:play("click")
		ask.Visible = false
	end)
	self.ask = ask
end

-- ひらいて いる あいだだけ うごく：絵が ゆっくり ゆれる・光が のぼる・もらえる カードが 光る
function PassUI:_live()
	local t, seed = 0, Random.new(7)
	local mv = {}
	for i = 1, #self.motes do
		mv[i] = { x = seed:NextNumber(0.05, 0.98), v = seed:NextNumber(0.03, 0.08), p = seed:NextNumber(), w = seed:NextNumber(0.6, 1.6) }
	end
	RunService.RenderStepped:Connect(function(dt)
		if not self.win.Visible then
			return
		end
		t += dt
		self.bg.Position = UDim2.fromScale(0.5 + math.sin(t * 0.25) * 0.012, 0.5 + math.cos(t * 0.31) * 0.012)
		for i, m in self.motes do
			local c = mv[i]
			local y = (c.p + t * c.v) % 1
			m.Position = UDim2.fromScale(c.x + math.sin(t * c.w + i) * 0.012, 1 - y)
			m.BackgroundTransparency = 1 - math.sin(y * math.pi) * 0.75
		end
		local g = 0.5 + 0.5 * math.sin(t * 4)
		self.halo.BackgroundTransparency = 0.62 + g * 0.2
		for _, c in self.cards do
			if c.can then
				c.stroke.Color = YELLOW:Lerp(WHITE, g * 0.7)
				c.scale.Scale = 1 + g * 0.03
			end
		end
	end)
end

function PassUI:_season(): any
	return Pass.byId(self:_state().Season)
end

-- ごほうびの 名前・絵
local function info(r: any): (string, string, boolean)
	if r.Coins then
		return "+" .. r.Coins, Art.Icon.coin, false
	elseif r.Skin then
		local sk: any = EvoConfig.skin(r.Skin)
		return sk.Short, Art.Skin[r.Skin], true
	end
	local it: any = GachaConfig.get(r.Item)
	return it.Kind == "title" and "称号" or it.Kind == "aura" and "オーラ" or it.Kind == "num" and "ナンバー" or GachaConfig.SlotName[it.Kind], GachaUI.iconOf(it), true
end

function PassUI:_road(sn: any)
	if self.built == sn.Id then
		return
	end
	self.built = sn.Id
	self.sf:ClearAllChildren()
	self.cards = {}
	-- よこの いち（目玉の 段は ひろい）
	local xs, x = {}, 8
	for i = 1, Pass.Max do
		local r = Pass.reward(sn, "p", i)
		local w = r and r.Skin and 190 or (r and i % 5 == 0) and 128 or CW
		xs[i] = { x = x, w = w }
		x += w
	end
	self.xs = xs
	self.sf.CanvasSize = UDim2.fromOffset(x + 20, 0)
	local mid = xs[1].x + (xs[1].w - 8) / 2
	new("Frame", { Size = UDim2.fromOffset(xs[Pass.Max].x + (xs[Pass.Max].w - 8) / 2 - mid, 8), Position = UDim2.fromOffset(mid, 157), BackgroundColor3 = rgb(40, 56, 110), BorderSizePixel = 0, ZIndex = 47 }, self.sf)
	self.line = new("Frame", { Size = UDim2.fromOffset(0, 8), Position = UDim2.fromOffset(mid, 157), BackgroundColor3 = MOON, BorderSizePixel = 0, ZIndex = 47 }, self.sf)
	for i = 1, Pass.Max do
		local px, w = xs[i].x, xs[i].w - 8
		-- 段の 数字（ひし形）
		local n = new("Frame", { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px + w / 2, 161), Rotation = 45, BackgroundColor3 = rgb(40, 52, 96), ZIndex = 48 }, self.sf)
		corner(n, 6)
		local nst = stroke(n, 2)
		label(self.sf, { Size = UDim2.fromOffset(30, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px + w / 2, 161), Text = tostring(i), AutoLocalize = false, Font = EN, ZIndex = 50 })
		for _, lane in { "p", "f" } do
			local r = Pass.reward(sn, lane, i)
			local c: any = { lane = lane, tier = i, node = n, nodeStroke = nst }
			if r then
				local text, pic, looks = info(r)
				local paid = lane == "p"
				local h = paid and 132 or 82
				local gold = r.Skin == "moong"
				local b = new("TextButton", { Text = "", AutoButtonColor = true, ClipsDescendants = true, Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px + w / 2, (paid and 10 or 184) + h / 2), BackgroundColor3 = WHITE, ZIndex = 48 }, self.sf)
				corner(b, 12)
				c.scale = new("UIScale", {}, b)
				c.base = gold and rgb(255, 206, 84) or r.Skin and MOON or (paid and i % 5 == 0) and rgb(130, 180, 255) or INK
				c.stroke = stroke(b, 2, c.base)
				local top, low = rgb(44, 58, 110), rgb(18, 24, 56)
				if gold then
					top, low = rgb(190, 132, 30), rgb(28, 16, 6)
				elseif r.Skin then
					top, low = rgb(90, 160, 245), rgb(12, 24, 70)
				elseif paid and i % 5 == 0 then
					top, low = rgb(96, 110, 230), rgb(26, 20, 84)
				elseif looks then
					top, low = rgb(62, 92, 180), rgb(18, 26, 72)
				end
				new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top, low) }, b)
				-- 絵の うしろの 月あかり
				if looks then
					local gs = paid and 84 or 58
					local gl = new("Frame", { Size = UDim2.fromOffset(gs, gs), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, paid and 52 or 32), BackgroundColor3 = gold and rgb(255, 214, 110) or MOON, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 48 }, b)
					corner(gl, math.floor(gs / 2))
				end
				local s = r.Skin and 150 or paid and 82 or looks and 56 or 48
				c.icon = image(b, pic, { Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, r.Skin and 58 or paid and 52 or 32), ZIndex = 49 })
				local lh = paid and 26 or 20
				local shade = new("Frame", { Size = UDim2.new(1, 0, 0, lh + 6), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(6, 10, 28), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 50 }, b)
				local t = label(shade, { Size = UDim2.new(1, -8, 0, lh), Position = UDim2.fromOffset(4, 3), Text = text, AutoLocalize = looks, Font = looks and JP2 or EN, TextColor3 = gold and YELLOW or looks and WHITE or YELLOW, ZIndex = 51 })
				Style.cap(t, 22)
				c.check = image(b, Art.UI.ic.check, { Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, paid and 52 or 32), Visible = false, ZIndex = 53 })
				c.dim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(5, 9, 24), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false, ZIndex = 52 }, b)
				corner(c.dim, 12)
				c.lock = image(b, Art.UI.ic.lock, { Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Visible = false, ZIndex = 53 })
				c.reward = r
				c.btn = b
				b.Activated:Connect(function()
					self:_tap(c)
				end)
			end
			table.insert(self.cards, c)
		end
	end
end

function PassUI:_claim(lane: string, tier: number)
	if self.busy then
		return
	end
	self.busy = true
	local res = self.ui:_call("passClaim", lane, tier)
	self.busy = false
	if res and res.ok then
		self.ui.ctx.fx:play("cheer", 1.3, 0.5)
		if lane == "all" then
			self.ui:notice("ごほうびを受け取った！", Art.UI.ic.gift)
		end
	else
		self.ui:error(res and res.err)
	end
	self:refresh()
end

-- おす：もらえる → もらう ／ もらった → つける ／ まだ → なにかを しらせる
function PassUI:_tap(c: any)
	local ui, s, r = self.ui, self:_state(), c.reward
	ui.ctx.fx:play("click")
	local it: any = r.Item and GachaConfig.get(r.Item)
	local sk: any = r.Skin and EvoConfig.skin(r.Skin)
	if Pass.can(s, c.lane, c.tier) then
		self:_claim(c.lane, c.tier)
		local name = it and Lang.t(it.Name) or sk and Lang.t(sk.Name)
		ui:notice(name and Lang.f("「%s」をゲット！もう一度押すとつけられます", name) or Lang.f("コイン +%d", r.Coins), select(2, info(r)))
	elseif s.Got[c.lane .. c.tier] then
		if sk then
			ui:_call("equipEvo", sk.Id, true)
			ui:notice(Lang.f("「%s」をつけた！", Lang.t(sk.Name)), Art.Skin[sk.Id])
		elseif it then
			if it.Kind == "aura" then
				ui:_call("equipAura", it.Ref)
			elseif it.Kind == "num" then
				ui:_call("equipNumber", it.Ref)
			else
				ui:_call("gachaEquip", it.Kind, it.Id)
			end
			ui:notice(Lang.f("「%s」をつけた！", Lang.t(it.Name)), GachaUI.iconOf(it))
		end
	elseif sk then
		ui:notice(Lang.t(sk.Name) .. "：" .. Lang.t(sk.Desc), Art.Skin[sk.Id])
	elseif it then
		ui:notice(Lang.t(it.Name) .. "：" .. Lang.t(it.Desc), GachaUI.iconOf(it))
	else
		ui:notice(Lang.f("Lv.%dでもらえるよ", c.tier), Art.Icon.coin)
	end
end

function PassUI:_buy()
	local ui, s = self.ui, self:_state()
	ui.ctx.fx:play("click")
	if s.Paid or not self:_season() then
		return
	elseif (tonumber(self:_prof().Diamonds) or 0) < Pass.Price then
		self.win.Visible = false
		ui.diamond:open()
		ui:error("NO_DIAMONDS")
	else
		self.ask.Visible = true
	end
end

function PassUI:open()
	if self.ui.mode ~= "lobby" or not self:_season() then
		return
	end
	self.ask.Visible = false
	self.ui:open(self.win)
	self:refresh()
	-- いまの レベルが 見える ところへ
	self.sf.CanvasPosition = Vector2.new(math.max(0, self.xs[math.max(1, Pass.level(self:_state().Xp) - 1)].x - 8), 0)
end

function PassUI:refresh()
	local s, sn = self:_state(), self:_season()
	local n = sn and Pass.waiting(s) or 0
	self.btn.Visible = sn ~= nil and not self.ui.myRoom
	self.dot.Visible = n > 0
	self.dotText.Text = tostring(n)
	if not sn or not self.win.Visible then
		return
	end
	self:_road(sn)
	local lv = Pass.level(s.Xp)
	local now = os.time()
	self.name.Text = sn.Name
	local last: any = Pass.reward(sn, "p", Pass.Max)
	local gk: any = EvoConfig.skin(last.Skin)
	self.goalPic.Image = Art.Skin[gk.Id]
	self.goalName.Text = gk.Short
	self.goalCheck.Visible = s.Got["p" .. Pass.Max] == true
	self.left.Text = Lang.f("あと%d日", math.max(0, math.ceil((Pass.endsAt(sn, now) - now) / 86400)))
	self.lv.Text = tostring(lv)
	local r = lv >= Pass.Max and 1 or s.Xp % Pass.Need / Pass.Need
	self.fill.Size = UDim2.fromScale(r, 1)
	self.xp.Text = lv >= Pass.Max and "MAX" or (s.Xp % Pass.Need) .. " / " .. Pass.Need
	self.all.Visible = n > 1
	local a, z = self.xs[1], self.xs[lv]
	self.line.Size = UDim2.fromOffset(z.x + z.w / 2 - a.x - a.w / 2, 8)
	for _, c in self.cards do
		local on = c.tier <= lv
		c.node.BackgroundColor3 = on and rgb(70, 140, 240) or rgb(40, 52, 96)
		c.nodeStroke.Color = on and WHITE or INK
		if c.btn then
			local got, can = s.Got[c.lane .. c.tier] == true, Pass.can(s, c.lane, c.tier)
			c.check.Visible = got
			c.lock.Visible = c.lane == "p" and not s.Paid
			c.can = can
			c.scale.Scale = 1
			c.dim.Visible = got
			c.stroke.Color = can and YELLOW or c.base
			c.stroke.Thickness = can and 4 or 2
					end
	end
	local have = tonumber(self:_prof().Diamonds) or 0
	self.dia.Text = tostring(have)
	self.buy.Visible = not s.Paid
	Style.icon(self.buy, nil)
	if s.Paid then
		self.buy.Text = "購入済み"
		self.buy.BackgroundColor3 = GREY
		self.desc.Text = "カードを押すと受け取り・つけ替えができます"
	else
		self.buy.Text = tostring(Pass.Price)
		Style.icon(self.buy, Art.Dia.one)
		self.buy.BackgroundColor3 = have >= Pass.Price and GREEN or rgb(110, 90, 150)
		self.desc.Text = "買うとすぐ限定アバターが使える"
	end
end

return PassUI
