--!strict
-- ペットの 画面：6匹から えらぶ・つれて いく・コインで むかえる・ほかの 人の ペットを けす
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

-- ホームの ボタン（パスの 左）
function PetUI:_button()
	local ui = self.ui
	local b = new("ImageButton", { Name = "PetBtn", Size = UDim2.fromOffset(66, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -84, 0, 188), BackgroundTransparency = 1, AutoButtonColor = false }, ui.menu)
	image(b, Art.UI.ic.pet, { Size = UDim2.fromOffset(66, 66) })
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
	self.rays = image(left, Art.UI.res.rays, { Size = UDim2.fromOffset(330, 330), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(153, 128), ImageTransparency = 0.72, ZIndex = 41 })
	self.pic = image(left, "", { Size = UDim2.fromOffset(238, 238), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), ZIndex = 43 })
	self.name = label(left, { Size = UDim2.new(1, -24, 0, 38), Position = UDim2.fromOffset(12, 250), Text = "", ZIndex = 43 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.name)
	self.desc = label(left, { Size = UDim2.new(1, -32, 0, 56), Position = UDim2.fromOffset(16, 290), Text = "", Font = JP2, TextWrapped = true, ZIndex = 43 })
	Style.cap(self.desc, 19)
	label(left, { Size = UDim2.new(1, -24, 0, 20), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Text = "見た目だけの仲間・強さは同じ", Font = JP2, TextColor3 = rgb(200, 255, 200), ZIndex = 43 })
	-- 右：6匹の カード
	local grid = new("Frame", { Size = UDim2.new(1, -320, 0, 312), Position = UDim2.fromOffset(320, 0), BackgroundTransparency = 1, ZIndex = 41 }, body)
	new("UIGridLayout", { CellSize = UDim2.new(1 / 3, -8, 0, 150), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }, grid)
	for i, d in PetConfig.List do
		local c = new("TextButton", { Name = d.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = Style.ROW, LayoutOrder = i, ZIndex = 42 }, grid)
		corner(c, 12)
		local st = stroke(c, 3)
		local pic = image(c, Art.Pet[d.Id], { Size = UDim2.fromOffset(88, 88), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), ZIndex = 43 })
		label(c, { Size = UDim2.new(1, -10, 0, 23), Position = UDim2.fromOffset(5, 94), Text = d.Name, ZIndex = 43 })
		local ic = image(c, "", { Name = "Ic", Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0.5, -36, 0, 121), ZIndex = 43 })
		local tag = label(c, { Name = "Tag", Size = UDim2.new(1, -12, 0, 20), Position = UDim2.fromOffset(6, 121), Text = "", Font = JP2, ZIndex = 43 })
		c.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self.sel, self.sure = d.Id, nil
			self:refresh()
		end)
		self.cards[d.Id] = { btn = c, stroke = st, pic = pic, ic = ic, tag = tag }
	end
	-- 下：ほかの 人の ペット・きめる ボタン
	self.hide = button(body, "", PURPLE, { Name = "Hide", Size = UDim2.fromOffset(186, 54), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 322, 1, -4), ZIndex = 42 })
	Style.cap((self.hide :: any).Txt, 19)
	self.hide.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:toggleOthers()
	end)
	self.act = button(body, "", GREEN, { Name = "Act", Size = UDim2.new(1, -520, 0, 62), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -1), ZIndex = 42 })
	for _, b in { self.hide, self.act } do
		local t = (b :: any).Txt
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -46, 0.72, 0)
	end
	self.act.Activated:Connect(function()
		self:_action()
	end)
end

function PetUI:open(id: string?)
	local on = self:_state().On
	self.sel = id or on ~= "" and on or self.sel
	self.sure = nil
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
		Style.mark(c.btn, id == self.sel, 40, 6)
		c.stroke.Color = on and GREEN or has and d.Color or rgb(84, 66, 120)
		c.btn.BackgroundColor3 = has and Style.ROW:Lerp(d.Color, 0.16) or Style.ROW
		c.pic.ImageTransparency = has and 0 or 0.25
		c.pic.ImageColor3 = has and WHITE or rgb(190, 185, 210)
		c.ic.Visible = not has
		c.ic.Image = d.How == "coins" and Art.Icon.coin or Art.Pet.egg
		c.tag.Text = on and "お供中" or has and "仲間" or d.How == "coins" and tostring(d.Price) or "たまご"
		c.tag.TextColor3 = on and GREEN or has and rgb(215, 205, 240) or YELLOW
		c.tag.Position = UDim2.fromOffset(has and 6 or 22, 121)
	end
	local d = PetConfig.get(self.sel) :: any
	self.pic.Image = Art.Pet[d.Id]
	self.name.Text, self.name.TextColor3 = d.Name, d.Color
	self.desc.Text = d.Desc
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
	else
		b.Text, b.BackgroundColor3 = "たまごは準備中", LOCK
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
	else
		ui:notice("たまごはもうすぐ登場するよ！", Art.Pet.egg)
	end
	self:refresh()
end

return PetUI
