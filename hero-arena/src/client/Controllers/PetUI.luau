--!strict
-- ペットの 画面：6匹から えらぶ・つれて いく・コインで むかえる・ほかの 人の ペットを けす
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, GREEN, GREY, PURPLE, YELLOW, JP2 = Style.INK, Style.GREEN, Style.GREY, Style.PURPLE, Style.YELLOW, Style.JP2
local WHITE = Color3.new(1, 1, 1)
local LOCK = rgb(70, 60, 80)

local PetUI = {}
PetUI.__index = PetUI

function PetUI.new(ui: any)
	local self: any = setmetatable({ ui = ui, sel = PetConfig.First, cards = {} }, PetUI)
	self:_button()
	self:_window()
	self:setOthers(true)
	self:refresh()
	return self
end

function PetUI:_state(): any
	local p = self.ui.ctx.state.profile
	return p and p.Pets or PetConfig.defaultState()
end

-- ホームの ボタン（アバターの 下）
function PetUI:_button()
	local ui = self.ui
	local b = new("ImageButton", { Name = "PetBtn", Size = UDim2.fromOffset(66, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 188), BackgroundTransparency = 1, AutoButtonColor = false }, ui.menu)
	image(b, Art.UI.ic.pet, { Size = UDim2.fromOffset(66, 66) })
	-- たまごが かえる ときの しるし
	self.dot = new("Frame", { Size = UDim2.fromOffset(22, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(60, 8), BackgroundColor3 = Style.RED, Visible = false, ZIndex = 3 }, b)
	corner(self.dot, 11)
	stroke(self.dot, 2.5, WHITE)
	ui:_menuText(b, "ペット")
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
	self.btn = b
	local me = Players.LocalPlayer
	local function watch(c: Model)
		c:GetAttributeChangedSignal("HA_Ride"):Connect(function()
			self:_rideLook()
		end)
		self:_rideLook()
	end
	if me then
		me.CharacterAdded:Connect(watch)
		if me.Character then
			task.defer(watch, me.Character)
		end
	end
end

function PetUI:_riding(): boolean
	local r = self.ui.ctx.riding
	return r ~= nil and r() == true
end
function PetUI:_rideLook()
	if not self.ride then
		return
	end
	local on = self:_riding() and self:_state().On == self.sel
	self.ride.Text = on and "降りる" or "乗る"
	self.ride.BackgroundColor3 = on and GREY or GREEN
end
-- えらんで いる ペットに 乗る・おりる（るすばん中なら つれて いってから）。まどは とじる
function PetUI:toggleRide()
	local ui = self.ui
	if not self.ride.Visible or self.busy then
		return
	end
	ui.ctx.fx:play("click")
	local with = self:_state().On == self.sel
	local on = not (with and self:_riding())
	if on and not with then
		self.busy = true
		local res = ui:_call("petEquip", self.sel)
		self.busy = false
		if not (res and res.ok) then
			ui:error(res and res.err or "LOADING")
			return
		end
	end
	ui:closeAll()
	ui:_call("setRide", on)
end

function PetUI:_window()
	local ui = self.ui
	local win, body = Style.window(ui.gui, "ペット", 790, 456, Art.UI.ic.pet)
	self.win = win
	-- 左：えらんで いる ペットを 大きく
	local left = new("Frame", { Size = UDim2.new(0, 306, 1, 0), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 41 }, body)
	corner(left, 14)
	self.edge = stroke(left, 3)
	self.grad = new("UIGradient", { Rotation = 90 }, left)
	self.rays = image(left, Art.UI.res.rays, { Size = UDim2.fromOffset(330, 330), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(153, 110), ImageTransparency = 0.72, ZIndex = 41 })
	self.pic = image(left, "", { Size = UDim2.fromOffset(206, 206), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), ZIndex = 43 })
	self.name = label(left, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 212), Text = "", ZIndex = 43 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.name)
	-- なつき度
	local bond = new("Frame", { Name = "Bond", Size = UDim2.new(1, -36, 0, 46), Position = UDim2.fromOffset(18, 249), BackgroundTransparency = 1, ZIndex = 43 }, left)
	self.bond = bond
	self.bondText = label(bond, { Size = UDim2.new(1, 0, 0, 21), Text = "", AutoLocalize = false, Font = JP2, TextColor3 = rgb(255, 190, 215), ZIndex = 43 })
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 23), ZIndex = 43 }, bond)
	self.bondFill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = rgb(255, 110, 165), BorderSizePixel = 0 }, bar)
	Style.gauge(bar, 22, { self.bondFill })
	self.desc = label(left, { Size = UDim2.new(1, -32, 0, 48), Position = UDim2.fromOffset(16, 299), Text = "", Font = JP2, TextWrapped = true, ZIndex = 43 })
	Style.cap(self.desc, 19)
	self.foot = label(left, { Size = UDim2.new(1, -24, 0, 18), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -7), Text = "", Font = JP2, TextColor3 = rgb(200, 255, 200), ZIndex = 43 })
	-- 進化した ペットだけ：乗る・降りる
	self.ride = button(left, "乗る", GREEN, { Name = "Ride", Size = UDim2.new(1, -28, 0, 58), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -9), Visible = false, ZIndex = 44 })
	Style.icon(self.ride, Art.UI.ic.ride)
	self.ride.Activated:Connect(function()
		self:toggleRide()
	end)
	-- 右：6匹の カード
	local grid = new("Frame", { Size = UDim2.new(1, -320, 0, 312), Position = UDim2.fromOffset(320, 0), BackgroundTransparency = 1, ZIndex = 41 }, body)
	new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 150), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, d in PetConfig.List do
		local c = new("TextButton", { Name = d.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = Style.ROW, LayoutOrder = i, ZIndex = 42 }, grid)
		corner(c, 12)
		local st = stroke(c, 3)
		local pic = image(c, Art.Pet[d.Id], { Size = UDim2.fromOffset(88, 88), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), ZIndex = 43 })
		local nm = label(c, { Size = UDim2.new(1, -10, 0, 23), Position = UDim2.fromOffset(5, 94), Text = d.Name, ZIndex = 43 })
		local ic = image(c, "", { Name = "Ic", Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0.5, -36, 0, 121), ZIndex = 43 })
		local tag = label(c, { Name = "Tag", Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(6, 121), Text = "", Font = JP2, ZIndex = 43 })
		c.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self.sel, self.sure = d.Id, nil
			self:refresh()
		end)
		self.cards[d.Id] = { btn = c, stroke = st, pic = pic, name = nm, ic = ic, tag = tag }
	end
	-- 見出しの 右：ほかの 人の ペット
	self.hide = button(win, "", PURPLE, { Name = "Hide", Size = UDim2.fromOffset(190, 42), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -52, 0, 4), ZIndex = 44 })
	-- 下：たまご・きめる ボタン
	self.eggBtn = button(body, "たまご", PURPLE, { Name = "Egg", Size = UDim2.fromOffset(186, 62), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 322, 1, -1), ZIndex = 42 })
	self.eggBtn.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:openEggs()
	end)
	self.hide.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:toggleOthers()
	end)
	self.act = button(body, "", GREEN, { Name = "Act", Size = UDim2.new(1, -520, 0, 62), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -1), ZIndex = 42 })
	for _, b in { self.hide, self.act, self.eggBtn } do
		local t = (b :: any).Txt
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -46, 0.72, 0)
	end
	self.act.Activated:Connect(function()
		self:_action()
	end)
	self.main = { left, grid, self.hide, self.eggBtn, self.act }
	self:_eggs(body)
end

------------------------------------------------------------ たまごの 画面（おなじ まどの 中で 切りかわる）
function PetUI:_eggs(body: Frame)
	local ui = self.ui
	local view = new("Frame", { Name = "Eggs", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 42 }, body)
	self.eggView = view
	-- 1) えらぶ
	local shop = new("Frame", { Name = "Shop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 42 }, view)
	self.eggShop, self.eggCards = shop, {}
	for i, e in PetConfig.Eggs do
		local c = new("Frame", { Name = e.Id, Size = UDim2.new(0.5, -8, 1, -44), Position = UDim2.new((i - 1) * 0.5, (i - 1) * 8, 0, 0), BackgroundColor3 = WHITE, ZIndex = 42 }, shop)
		corner(c, 14)
		stroke(c, 3, e.Color)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(70, 45, 110):Lerp(e.Color, 0.28), rgb(24, 14, 42)) }, c)
		image(c, Art.UI.res.rays, { Size = UDim2.fromOffset(150, 150), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(78, 116), ImageTransparency = 0.6, ImageColor3 = e.Color, ZIndex = 42 })
		image(c, Art.Pet.egg, { Size = UDim2.fromOffset(136, 136), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(78, 122), ImageColor3 = WHITE:Lerp(e.Color, e.New and 0.65 or 0), ZIndex = 43 })
		local n = label(c, { Size = UDim2.new(1, -20, 0, 32), Position = UDim2.fromOffset(10, 8), Text = e.Name, TextColor3 = e.Color, ZIndex = 43 })
		new("UIStroke", { Thickness = 3, Color = INK }, n)
		label(c, { Size = UDim2.fromOffset(140, 22), Position = UDim2.fromOffset(8, 194), Text = Lang.f("%d試合でかえる", e.Matches), AutoLocalize = false, Font = JP2, ZIndex = 43 })
		local head = label(c, { Size = UDim2.new(1, -168, 0, 20), Position = UDim2.fromOffset(158, 46), Text = "", Font = JP2, TextColor3 = rgb(215, 205, 240), ZIndex = 43 })
		local rows = {}
		for _, d in PetConfig.List do
			if e.Weight[d.Id] then
				local r = new("TextButton", { Name = d.Id, Text = "", AutoButtonColor = false, Size = UDim2.new(1, -168, 0, 46), BackgroundColor3 = rgb(30, 18, 48), ZIndex = 43 }, c)
				corner(r, 10)
				local st = stroke(r, 2)
				image(r, Art.Pet[d.Id], { Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(4, 3), ZIndex = 44 })
				label(r, { Size = UDim2.new(1, -52, 0, 20), Position = UDim2.fromOffset(48, 3), Text = d.Name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
				local pct = label(r, { Size = UDim2.new(1, -52, 0, 18), Position = UDim2.fromOffset(48, 25), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 44 })
				r.Activated:Connect(function()
					if e.Diamonds and self:_choose() and not self:_state().Own[d.Id] then
						ui.ctx.fx:play("click")
						self.pick = d.Id
						self:refresh()
					end
				end)
				table.insert(rows, { id = d.Id, btn = r, stroke = st, pct = pct })
			end
		end
		label(c, { Size = UDim2.new(1, -24, 0, 36), Position = UDim2.fromOffset(12, 226), Text = e.New and "まだいない仲間が必ず出る" or Lang.f("同じ仲間が出たら なつき度 +%d", PetConfig.Same), AutoLocalize = e.New == true, Font = JP2, TextWrapped = true, ZIndex = 43 })
		local buy = button(c, "", GREEN, { Name = "Buy", Size = UDim2.new(1, -40, 0, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 43 })
		buy.Activated:Connect(function()
			self:_buyEgg(e)
		end)
		self.eggCards[e.Id] = { head = head, rows = rows, buy = buy }
	end
	-- 2) あたためて いる・かえる
	local warm = new("Frame", { Name = "Warm", Size = UDim2.new(1, 0, 1, -44), BackgroundColor3 = WHITE, ClipsDescendants = true, Visible = false, ZIndex = 42 }, view)
	corner(warm, 14)
	stroke(warm, 3)
	self.warm = warm
	self.warmGrad = new("UIGradient", { Rotation = 90 }, warm)
	self.warmRays = image(warm, Art.UI.res.rays, { Size = UDim2.fromOffset(460, 460), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 116), ImageTransparency = 0.6, ZIndex = 42 })
	self.warmPic = image(warm, Art.Pet.egg, { Size = UDim2.fromOffset(212, 212), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 218), ZIndex = 43 })
	self.warmName = label(warm, { Size = UDim2.new(1, -40, 0, 38), Position = UDim2.fromOffset(20, 222), Text = "", AutoLocalize = false, ZIndex = 44 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.warmName)
	local wbar = new("Frame", { Size = UDim2.fromOffset(320, 26), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 276), ZIndex = 43 }, warm)
	self.warmBar = wbar
	self.warmFill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = YELLOW, BorderSizePixel = 0 }, wbar)
	Style.gauge(wbar, 26, { self.warmFill })
	self.warmBtn = button(warm, "かえす", GREEN, { Size = UDim2.fromOffset(280, 58), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 264), ZIndex = 44 })
	self.warmBtn.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.born then
			-- かえった なかまを 見る
			local id = self.born.id
			self.born = nil
			self:closeEggs()
			self.sel = id
			self:refresh()
		else
			self:_hatch()
		end
	end)
	-- 下の だん
	self.eggBack = button(view, "もどる", PURPLE, { Name = "Back", Size = UDim2.fromOffset(150, 38), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), ZIndex = 43 })
	self.eggBack.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:closeEggs()
	end)
	self.eggNote = label(view, { Size = UDim2.new(1, -170, 0, 24), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -6), Text = "見た目だけの仲間・強さは同じ", Font = JP2, TextColor3 = rgb(200, 255, 200), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43 })
end

-- ダイヤの たまごは 中身を えらんで 買う 人か（まだ わからない ときも えらぶ ほう）
function PetUI:_choose(): boolean
	local me = Players.LocalPlayer
	return not me or me:GetAttribute("HA_EggPick") ~= false
end

function PetUI:_showEggs(on: boolean)
	self.eggView.Visible = on
	for _, f in self.main do
		f.Visible = not on
	end
end
function PetUI:openEggs()
	self.sure, self.eggSure, self.pick, self.born = nil, nil, nil, nil
	self:_showEggs(true)
	self:refresh()
	if not self.win.Visible then
		self.ui:open(self.win)
	end
end
function PetUI:closeEggs()
	if self.hatching then
		return
	end
	self.born = nil
	self:_showEggs(false)
	self:refresh()
end

function PetUI:_refreshEggs()
	local s = self:_state()
	local prof = self.ui.ctx.state.profile or {}
	local egg = s.Egg
	self.dot.Visible = egg ~= nil and egg.Left <= 0
	self.eggBtn.Text = not egg and "たまご" or egg.Left > 0 and Lang.f("たまご あと%d", egg.Left) or "たまごがかえる！"
	self.eggBtn.BackgroundColor3 = egg and egg.Left <= 0 and rgb(230, 160, 20) or PURPLE
	if self.hatching or self.born then
		return
	end
	self.eggShop.Visible = egg == nil
	self.warm.Visible = egg ~= nil
	if egg then
		local e = PetConfig.egg(egg.Id)
		local ready = egg.Left <= 0
		self.warmGrad.Color = ColorSequence.new(rgb(70, 45, 110):Lerp(e.Color, 0.35), rgb(24, 14, 42))
		self.warmRays.ImageColor3 = e.Color
		self.warmPic.Image, self.warmPic.Rotation = Art.Pet.egg, 0
		self.warmPic.ImageColor3 = WHITE:Lerp(e.Color, e.New and 0.65 or 0)
		self.warmName.Text = ready and Lang.t("もうすぐ生まれそう！") or Lang.f("あと %d試合でかえる", egg.Left)
		self.warmBar.Visible, self.warmBtn.Visible = not ready, ready
		self.warmFill.Size = UDim2.fromScale(1 - egg.Left / e.Matches, 1)
		self.warmBtn.Text = "かえす"
		return
	end
	for id, c in self.eggCards do
		local e = PetConfig.egg(id)
		local choose = e.Diamonds ~= nil and self:_choose()
		local done = e.New and PetConfig.complete(e, s.Own)
		if choose and self.pick and s.Own[self.pick] then
			self.pick = nil
		end
		c.head.Text = done and "全部そろった！" or choose and "中身を選べる" or "出る確率"
		local pct = {}
		for _, o in PetConfig.odds(e, s.Own) do
			pct[o.Id] = o.Pct
		end
		for i, r in c.rows do
			local p = not done and pct[r.id]
			r.btn.Position = UDim2.fromOffset(158, 70 + (i - 1) * 52)
			r.btn.BackgroundTransparency = p and 0 or 0.5
			r.stroke.Color = choose and self.pick == r.id and GREEN or INK
			r.pct.Text = (done or not p) and "仲間" or choose and (self.pick == r.id and "これにする" or "選ぶ") or (string.gsub(string.format("%.1f", p), "%.0$", "")) .. "%"
			r.pct.TextColor3 = p and YELLOW or rgb(170, 160, 195)
		end
		local cost = e.Diamonds or e.Coins
		local have = e.Diamonds and (prof.Diamonds or 0) or self.ui.ctx.state.coins or 0
		if done then
			c.buy.Text, c.buy.BackgroundColor3 = "全部そろった！", LOCK
			Style.icon(c.buy, "")
		else
			c.buy.Text = self.eggSure == id and "もう一度押して決定" or tostring(cost)
			c.buy.BackgroundColor3 = have < cost and LOCK or self.eggSure == id and rgb(230, 160, 20) or GREEN
			Style.icon(c.buy, self.eggSure == id and "" or e.Diamonds and Art.Dia.one or Art.Icon.coin)
		end
	end
end

function PetUI:_buyEgg(e: any)
	local ui = self.ui
	local s = self:_state()
	if self.busy or s.Egg then
		return
	end
	ui.ctx.fx:play("click")
	if e.New and PetConfig.complete(e, s.Own) then
		ui:notice("全部そろった！", Art.UI.ic.pet)
		return
	end
	local choose = e.Diamonds ~= nil and self:_choose()
	if choose and not self.pick then
		ui:error("EGG_PICK")
		return
	end
	if e.Diamonds and ((ui.ctx.state.profile or {}).Diamonds or 0) < e.Diamonds then
		ui:error("NO_DIAMONDS")
		return
	elseif e.Coins and (ui.ctx.state.coins or 0) < e.Coins then
		ui:error("NO_COINS")
		return
	end
	if self.eggSure ~= e.Id then
		self.eggSure = e.Id
		local t = {}
		self.eggTok = t
		self:refresh()
		task.delay(4, function()
			if self.eggTok == t and self.eggSure then
				self.eggSure = nil
				self:refresh()
			end
		end)
		return
	end
	self.eggSure, self.busy = nil, true
	local res = ui:_call("petEgg", e.Id, choose and self.pick or "")
	self.busy = false
	if res and res.ok then
		ui.ctx.fx:play("cheer", 1.2, 0.7)
	else
		ui:error(res and res.err or "LOADING")
	end
	self:refresh()
end

-- たまごが ゆれて、われて、生まれる
function PetUI:_hatch()
	local ui = self.ui
	if self.hatching then
		return
	end
	self.hatching = true
	self.warmBtn.Visible = false
	local res = ui:_call("petHatch")
	if not (res and res.ok and res.pet) then
		self.hatching = false
		ui:error(res and res.err or "LOADING")
		self:refresh()
		return
	end
	self.eggBack.Visible = false
	local TS = game:GetService("TweenService")
	local pic = self.warmPic
	self.warmName.Text = ""
	for i = 1, 3 do
		ui.ctx.fx:play("click", 0.7 + i * 0.2, 0.8)
		for _, a in { -9 - i * 3, 9 + i * 3, -5, 0 } do
			TS:Create(pic, TweenInfo.new(0.07), { Rotation = a }):Play()
			task.wait(0.08)
		end
		task.wait(0.32 - i * 0.07)
	end
	pic.Image = Art.Pet.egg2
	pic.Size = UDim2.fromOffset(236, 236)
	ui.ctx.fx:play("cheer", 1.4, 0.8)
	task.wait(0.55)
	local d = PetConfig.get(res.pet.id) :: any
	pic.Image, pic.ImageColor3, pic.Rotation = Art.Pet[d.Id], WHITE, 0
	pic.Size = UDim2.fromOffset(90, 90)
	TS:Create(pic, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(212, 212) }):Play()
	self.warmGrad.Color = ColorSequence.new(rgb(70, 45, 110):Lerp(d.Color, 0.4), rgb(24, 14, 42))
	self.warmRays.ImageColor3 = d.Color
	self.warmName.Text = res.pet.new and Lang.f("%sが仲間になった！", Lang.t(d.Name)) or Lang.f("%sの なつき度 +%d", Lang.t(d.Name), res.pet.xp)
	self.born = res.pet
	self.warmBtn.Text, self.warmBtn.Visible, self.warmBar.Visible = "OK", true, false
	self.eggBack.Visible = true
	self.hatching = false
	ui:_call("applyPets", res.profile)
	self:refresh()
end

function PetUI:open(id: string?)
	local on = self:_state().On
	self.sel = id or on ~= "" and on or self.sel
	self.sure = nil
	if not self.hatching then
		self.born = nil
		self:_showEggs(false)
	end
	self:refresh()
	self.ui:open(self.win)
end

-- ほかの 人の ペット（設定の 画面と おなじ スイッチ）
function PetUI:toggleOthers()
	self.ui:_call("setPets", self.others == false)
end
function PetUI:setOthers(on: boolean)
	self.others = on
	self.hide.Text = on and "ほかの人：表示" or "ほかの人：非表示"
	self.hide.BackgroundColor3 = on and PURPLE or GREY
end

function PetUI:refresh()
	local s = self:_state()
	local coins = self.ui.ctx.state.coins or (self.ui.ctx.state.profile or {}).Coins or 0
	for id, c in self.cards do
		local d = PetConfig.get(id) :: any
		local has, on = s.Own[id] == true, s.On == id
		local clv = PetConfig.level((s.Xp or {})[id])
		c.pic.Image = Art.Pet[has and PetConfig.form(id, clv) or id]
		c.name.Text = has and PetConfig.name(d, clv) or d.Name
		Style.mark(c.btn, id == self.sel, 40, 6)
		c.stroke.Color = on and GREEN or has and d.Color or rgb(84, 66, 120)
		c.btn.BackgroundColor3 = has and Style.ROW:Lerp(d.Color, 0.16) or Style.ROW
		c.pic.ImageTransparency = has and 0 or 0.25
		c.pic.ImageColor3 = has and WHITE or rgb(190, 185, 210)
		c.ic.Visible = not has
		c.ic.Image = d.How == "coins" and Art.Icon.coin or d.How == "rush" and Art.Farm.Icon or Art.Pet.egg
		c.tag.Text = on and "お供中" or has and "仲間" or d.How == "coins" and tostring(d.Price) or d.How == "rush" and "ラッシュ" or "たまご"
		c.tag.TextColor3 = on and GREEN or has and rgb(215, 205, 240) or YELLOW
		c.tag.Position = UDim2.fromOffset(has and 6 or 22, 121)
	end
	local d = PetConfig.get(self.sel) :: any
	local evo = PetConfig.evolved({ Pets = { Own = s.Own, Xp = s.Xp or {} } }, d.Id)
	self.pic.Image = Art.Pet[evo and d.Id .. "2" or d.Id]
	self.name.Text, self.name.TextColor3 = evo and d.Name2 or d.Name, d.Color
	self.desc.Text = evo and d.Desc2 or d.Desc
	self.ride.Visible = evo
	self.foot.Visible = not evo
	-- ボタンの ぶん 上に つめる
	local up = evo and 34 or 0
	self.pic.Size = UDim2.fromOffset(206 - up, 206 - up)
	self.name.Position = UDim2.fromOffset(12, 212 - up)
	self.bond.Position = UDim2.fromOffset(18, 249 - up)
	self:_rideLook()
	-- なつき度（もって いる ペットだけ）
	local mine = s.Own[d.Id] == true
	local xp = (s.Xp or {})[d.Id] or 0
	local lv = PetConfig.level(xp)
	self.bond.Visible = mine
	self.desc.Position = UDim2.fromOffset(16, (mine and 299 or 262) - up)
	self.bondText.Text = lv >= PetConfig.Max and Lang.f("なつき度 Lv.%d（最大）", lv) or Lang.f("なつき度 Lv.%d", lv) .. ("　%d / %d"):format(xp, PetConfig.Need[lv + 1])
	self.bondFill.Size = UDim2.fromScale(PetConfig.ratio(xp), 1)
	self.foot.Text = not mine and d.How == "rush" and "スライム・ラッシュを1回クリアで仲間に" or mine and lv < PetConfig.Gesture and "Lv.5で新しいしぐさ・強さは同じ" or mine and not evo and "Lv.10で進化して乗れる・強さは同じ" or "見た目だけの仲間・強さは同じ"
	self:_refreshEggs()
	self.edge.Color = d.Color
	self.rays.ImageColor3 = d.Color
	self.grad.Color = ColorSequence.new(rgb(70, 45, 110):Lerp(d.Color, 0.22), rgb(24, 14, 42))
	local has, on = s.Own[d.Id] == true, s.On == d.Id
	local b = self.act
	Style.icon(b, "")
	if on then
		b.Text, b.BackgroundColor3 = "お留守番にする", GREY
	elseif has then
		b.Text, b.BackgroundColor3 = "連れていく", GREEN
	elseif d.How == "coins" then
		b.Text = self.sure and "もう一度押して決定" or Lang.f("%dコインで仲間に", d.Price)
		b.BackgroundColor3 = coins >= d.Price and (self.sure and rgb(230, 160, 20) or GREEN) or LOCK
	elseif d.How == "rush" then
		b.Text, b.BackgroundColor3 = "スライム・ラッシュへ！", GREEN
	else
		b.Text, b.BackgroundColor3 = "たまごを見る", GREEN
	end
end

function PetUI:_action()
	local ui = self.ui
	local s = self:_state()
	local d = PetConfig.get(self.sel) :: any
	if self.busy then
		return
	end
	ui.ctx.fx:play("click")
	if s.Own[d.Id] then
		self.busy = true
		local res = ui:_call("petEquip", s.On == d.Id and "" or d.Id)
		self.busy = false
		if not (res and res.ok) then
			ui:error(res and res.err or "LOADING")
		end
	elseif d.How == "coins" then
		if (ui.ctx.state.coins or 0) < d.Price then
			ui:error("NO_COINS")
			return
		end
		if not self.sure then
			local t = {}
			self.sure = t
			self:refresh()
			task.delay(4, function()
				if self.sure == t then
					self.sure = nil
					self:refresh()
				end
			end)
			return
		end
		self.sure, self.busy = nil, true
		local res = ui:_call("petBuy", d.Id)
		self.busy = false
		if res and res.ok then
			ui.ctx.fx:play("cheer", 1, 0.8)
			ui:notice(Lang.f("%sが仲間になった！", Lang.t(d.Name)), Art.Pet[d.Id])
		else
			ui:error(res and res.err or "LOADING")
		end
	elseif d.How == "rush" then
		ui:openFarm()
		return
	else
		self:openEggs()
	end
	self:refresh()
end

return PetUI
