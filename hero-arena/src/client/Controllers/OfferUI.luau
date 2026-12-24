--!strict
-- はじめての 人だけの ひよこさん（3日・1回）：はじめての 対戦の あとに 大きく 1回、あとは ホームの 小さな アイコン
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local OfferConfig = require(Shared:WaitForChild("Config"):WaitForChild("OfferConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))
local DiamondUI = require(script.Parent:WaitForChild("DiamondUI"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, GREEN, YELLOW = Style.INK, Style.GREEN, Style.YELLOW
local JP2, EN = Style.JP2, Style.EN

local OfferUI = {}
OfferUI.__index = OfferUI

function OfferUI.new(ui: any)
	local self = setmetatable({}, OfferUI)
	self.ui = ui
	self.wait = 0 -- ロビーで なにも ひらいて いない 秒
	self:_button()
	self:_window()
	task.spawn(function()
		while ui.gui.Parent do
			self:tick()
			task.wait(1)
		end
	end)
	return self
end

function OfferUI:left(): number
	return OfferConfig.left(self.ui.ctx.state.profile, DiamondUI.now())
end

-- ホームの 小さな アイコン（パスの 下）
function OfferUI:_button()
	local ui = self.ui
	local b = new("ImageButton", { Name = "OfferBtn", Size = UDim2.fromOffset(66, 84), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, AutoButtonColor = false, Visible = false }, ui.menu)
	local f = new("Frame", { Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = rgb(70, 150, 225) }, b)
	corner(f, 30)
	stroke(f, 3)
	image(f, Art.Skin[OfferConfig.Skin], { Size = UDim2.fromOffset(54, 54), Position = UDim2.fromOffset(3, 3) })
	ui:_menuText(b, "")
	self.btnText = b:FindFirstChild("Text")
	self.btnText.AutoLocalize = false
	self.btnText.TextColor3 = YELLOW
	b.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:open()
	end)
	self.btn = b
end

function OfferUI:_window()
	local ui = self.ui
	local e: any = EvoConfig.skin(OfferConfig.Skin)
	local win, body = Style.window(ui.gui, "はじめての人だけ", 640, 390, Art.UI.ic.avatar)
	self.win = win
	local pic = new("Frame", { Size = UDim2.new(0, 262, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 41 }, body)
	corner(pic, 14)
	stroke(pic, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(120, 200, 250), rgb(40, 90, 170)) }, pic)
	image(pic, Art.Skin[OfferConfig.Skin], { Size = UDim2.new(1, -20, 1, -20), Position = UDim2.fromOffset(10, 10), ZIndex = 42 })
	local x = 284
	local name = label(body, { Size = UDim2.new(1, -x - 10, 0, 42), Position = UDim2.fromOffset(x, 6), Text = e.Name, TextColor3 = e.Color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	new("UIStroke", { Thickness = 3, Color = INK }, name)
	label(body, { Size = UDim2.new(1, -x - 10, 0, 66), Position = UDim2.fromOffset(x, 52), Text = e.Desc, Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 42 })
	local box = new("Frame", { Size = UDim2.new(1, -x - 10, 0, 92), Position = UDim2.fromOffset(x, 124), BackgroundColor3 = rgb(14, 8, 26), BackgroundTransparency = 0.15, ZIndex = 41 }, body)
	corner(box, 10)
	stroke(box, 2.5)
	label(box, { Size = UDim2.new(0.5, -12, 0, 30), Position = UDim2.fromOffset(10, 6), Text = "残り時間", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	self.time = label(box, { Size = UDim2.new(0.5, -12, 0, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4), Text = "", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 42 })
	label(box, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 44), Text = Lang.f("買えるのは1人1回だけ。このあともダイヤ%dでいつでも買えます", e.Price), AutoLocalize = false, Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	local b = button(body, tostring(OfferConfig.Price), GREEN, { Size = UDim2.new(1, -x - 10, 0, 62), Position = UDim2.new(0, x, 1, -70), ZIndex = 43 })
	Style.icon(b, "rbxasset://textures/ui/common/robux.png")
	b.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self:left() > 0 then
			pcall(function()
				MarketplaceService:PromptProductPurchase(game:GetService("Players").LocalPlayer, OfferConfig.Id)
			end)
		else
			win.Visible = false
		end
	end)
	self.buy = b
end

function OfferUI:open()
	if self.ui.mode == "lobby" and self:left() > 0 then
		self:refresh()
		self.ui:open(self.win)
	end
end

function OfferUI:refresh()
	local n = self:left()
	local ui = self.ui
	self.btn.Visible = n > 0 and not ui.myRoom
	self.btn.Position = UDim2.new(0.5, 0, 0, ui.pass.btn.Visible and 282 or 188)
	if n <= 0 then
		self.win.Visible = false -- 時間切れ・もう もっている
		return
	end
	local t = OfferConfig.clock(n)
	self.btnText.Text = t
	self.time.Text = t
end

function OfferUI:tick()
	local ui = self.ui
	self:refresh()
	local p = ui.ctx.state.profile
	-- 大きな お知らせは 1人 1回：はじめての 対戦を おえて、ロビーに もどって 少し してから
	local calm = self:left() > 0 and not p.Offer.Seen and ui.mode == "lobby" and not ui.myRoom and p.Stats and (tonumber(p.Stats.Matches) or 0) > 0 and ui.gui.Enabled and not ui:anyOpen() and not (ui.guide and ui.guide.win and ui.guide.win.Visible)
	self.wait = calm and self.wait + 1 or 0
	if self.wait >= 4 then
		self.wait = 0
		p.Offer.Seen = true
		ui:_call("offerSeen")
		self:open()
	end
end

return OfferUI
