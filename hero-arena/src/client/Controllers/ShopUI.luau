--!strict
-- ショップの「日替わり」と「KO演出」の ページ（コインで 買う。見た目だけ）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local ShopConfig = require(Shared:WaitForChild("Config"):WaitForChild("ShopConfig"))
local Style = require(script.Parent:WaitForChild("Style"))
local GachaUI = require(script.Parent:WaitForChild("GachaUI"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local GREEN, PURPLE, YELLOW, GREY, INK, JP2 = Style.GREEN, Style.PURPLE, Style.YELLOW, Style.GREY, Style.INK, Style.JP2
local WHITE = Color3.new(1, 1, 1)
local KIND = { aura = "オーラ", num = "ナンバー", ko = "KO演出", back = "背中", hit = "ヒット", trail = "軌跡", hat = "頭", title = "称号" }

local ShopUI = {}
ShopUI.__index = ShopUI
ShopUI.now = os.time

function ShopUI.new(ui: any, body: Instance)
	local self: any = setmetatable({ ui = ui, cards = {}, today = {}, day = -1 }, ShopUI)
	local function page(): any
		return new("Frame", { Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1, Visible = false }, body)
	end
	-- 日替わり：3品を 大きく
	local d = page()
	self.daily = d
	local bar = new("Frame", { Size = UDim2.new(1, -8, 0, 34), Position = UDim2.fromOffset(4, 2), BackgroundColor3 = rgb(24, 14, 44), BackgroundTransparency = 0.15 }, d)
	corner(bar, 10)
	label(bar, { Size = UDim2.new(0.6, -12, 1, -8), Position = UDim2.fromOffset(12, 4), Text = "毎日0時に3品が入れかわる", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
	image(bar, Art.UI.ic.stopwatch, { Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -148, 0, 3) })
	self.clock = label(bar, { Size = UDim2.fromOffset(108, 26), Position = UDim2.new(1, -116, 0, 4), Text = "", AutoLocalize = false, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right })
	self.row = new("Frame", { Size = UDim2.new(1, -8, 1, -46), Position = UDim2.fromOffset(4, 44), BackgroundTransparency = 1 }, d)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, self.row)
	-- KO演出
	local k = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -52), Position = UDim2.fromOffset(0, 52), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, Visible = false }, body)
	new("UIGridLayout", { CellSize = UDim2.fromOffset(204, 258), CellPadding = UDim2.fromOffset(10, 12), SortOrder = Enum.SortOrder.LayoutOrder }, k)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, k)
	self.ko = k
	for i, it in ShopConfig.Ko do
		self.cards[it.Id] = self:_card(k, it, i, it.Price)
	end
	return self
end

-- 1まい：絵・★・名前・説明・ボタン
function ShopUI:_card(parent: Instance, it: any, order: number, price: number): any
	local col = GachaConfig.Rarity[it.Rarity].Color
	local c = new("Frame", { Size = UDim2.new(1 / 3, -9, 1, 0), BackgroundColor3 = WHITE, LayoutOrder = order }, parent)
	corner(c, 14)
	local st = stroke(c, 3, col)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, col:Lerp(rgb(30, 16, 50), 0.5)), ColorSequenceKeypoint.new(0.6, rgb(32, 18, 52)), ColorSequenceKeypoint.new(1, rgb(20, 11, 34)) }) }, c)
	local stage = new("Frame", { Size = UDim2.new(1, -16, 1, -146), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = rgb(18, 10, 32), BackgroundTransparency = 0.25 }, c)
	corner(stage, 10)
	local art = image(stage, GachaUI.iconOf(it), { Size = UDim2.new(1, -8, 1, -8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
	label(stage, { Size = UDim2.fromOffset(72, 17), Position = UDim2.fromOffset(6, 4), Text = string.rep("★", it.Rarity), TextColor3 = col:Lerp(WHITE, 0.25), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 })
	label(c, { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0, 8, 1, -134), Text = it.Name })
	local ds = label(c, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.new(0, 10, 1, -106), Text = it.Desc, Font = JP2, TextColor3 = rgb(214, 204, 234), TextWrapped = true })
	ds.Name = "Desc"
	local see = it.Kind == "ko"
	local b = button(c, "", GREEN, { Size = UDim2.new(1, see and -88 or -16, 0, 44), Position = UDim2.new(0, 8, 1, -54) })
	b.Activated:Connect(function()
		self:_press(it)
	end)
	if see then
		local v = button(c, "見る", PURPLE, { Size = UDim2.fromOffset(66, 44), Position = UDim2.new(1, -74, 1, -54) })
		v.Activated:Connect(function()
			self:preview(it)
		end)
	else
		label(stage, { Size = UDim2.fromOffset(64, 17), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Text = KIND[it.Kind] or "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
	end
	return { card = c, btn = b, stroke = st, it = it, price = price, art = art, col = col }
end

function ShopUI:_prof(): any
	return self.ui.ctx.state.profile or {}
end

function ShopUI:_on(it: any): boolean
	local p = self:_prof()
	if it.Kind == "aura" then
		return p.Aura == it.Ref
	elseif it.Kind == "num" then
		return p.Number == it.Ref
	end
	return p.Gacha ~= nil and p.Gacha.Equip ~= nil and p.Gacha.Equip[it.Kind] == it.Id
end

function ShopUI:_press(it: any)
	local ui = self.ui
	ui.ctx.fx:play("click")
	if not ShopConfig.has(self:_prof(), it) then
		ui:_call("buyShop", it.Id)
	elseif it.Kind == "aura" then
		ui:_call("equipAura", it.Ref)
	elseif it.Kind == "num" then
		ui:_call("equipNumber", self:_on(it) and "classic" or it.Ref)
	else
		ui:_call("gachaEquip", it.Kind, self:_on(it) and "none" or it.Id)
	end
	self:refresh()
end

-- KO演出を ロビーで ためしに 見る（まどを しばらく 閉じる）
function ShopUI:preview(it: any)
	local ui = self.ui
	local ch = game:GetService("Players").LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or ui.mode ~= "lobby" then
		return
	end
	local tab = ui.shopTab
	ui.ctx.fx:play("click")
	ui:closeAll()
	ui.ctx.fx:koSkin(it.Ref, root.Position + Vector3.new(0, 9, 0), Vector3.zero, true)
	task.delay(2.3, function()
		if ui.mode == "lobby" and not ui:anyOpen() then
			ui:openShop(tab)
		end
	end)
end

function ShopUI:tick()
	local now = ShopUI.now()
	if GachaConfig.day(now) ~= self.day then
		self:refresh()
	end
	local s = ShopConfig.left(now)
	self.clock.Text = ("%d:%02d:%02d"):format(s // 3600, s // 60 % 60, s % 60)
end

function ShopUI:refresh()
	local day = GachaConfig.day(ShopUI.now())
	if day ~= self.day then -- 日が かわったら 3品を ならべなおす
		self.day = day
		for _, c in self.today do
			c.card:Destroy()
		end
		self.today = {}
		for i, it in ShopConfig.daily(day) do
			self.today[i] = self:_card(self.row, it, i, ShopConfig.DailyPrice[it.Rarity])
		end
	end
	local coins = self:_prof().Coins or 0
	for _, set in { self.cards, self.today } :: { any } do
		for _, c in set do
			local has, on = ShopConfig.has(self:_prof(), c.it), self:_on(c.it)
			Style.icon(c.btn, nil)
			c.stroke.Color = on and YELLOW or c.col
			if on then
				c.btn.Text, c.btn.BackgroundColor3 = "装備中", GREY
			elseif has then
				c.btn.Text, c.btn.BackgroundColor3 = "つける", PURPLE
			else
				c.btn.Text = tostring(c.price)
				Style.icon(c.btn, Art.Icon.coin)
				c.btn.BackgroundColor3 = coins >= c.price and GREEN or rgb(70, 60, 80)
			end
		end
	end
end

return ShopUI
