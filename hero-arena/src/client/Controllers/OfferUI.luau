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
	corner(image(f, Art.SkinFace[OfferConfig.Skin], { Size = UDim2.new(1, 0, 1, 0) }), 30)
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
	local win, body = Style.window(ui.gui, "はじめての人だけ", 700, 400, Art.UI.ic.avatar)
	self.win = win
	-- 絵を いっぱいに（ひよこは 右）、文字は 左
	local pic = image(body, Art.Offer.bg, { Size = UDim2.new(1, -12, 1, -10), Position = UDim2.fromOffset(6, 4), ScaleType = Enum.ScaleType.Crop, ZIndex = 41 })
	corner(pic, 14)
	stroke(pic, 3)
	local w = 316
	local box = new("Frame", { Size = UDim2.new(0, w, 1, -26), Position = UDim2.fromOffset(14, 12), BackgroundColor3 = rgb(14, 8, 26), BackgroundTransparency = 0.18, ZIndex = 42 }, body)
	corner(box, 12)
	stroke(box, 2.5)
	local name = label(box, { Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 8), Text = e.Name, TextColor3 = e.Color, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	new("UIStroke", { Thickness = 3, Color = INK }, name)
	label(box, { Size = UDim2.new(1, -24, 0, 66), Position = UDim2.fromOffset(12, 54), Text = e.Desc, Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 43 })
	label(box, { Size = UDim2.new(0.5, -14, 0, 28), Position = UDim2.fromOffset(12, 129), Text = "残り時間", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.time = label(box, { Size = UDim2.new(0.5, -14, 0, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 126), Text = "", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 43 })
	label(box, { Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 164), Text = Lang.f("買えるのは1人1回だけ。このあともダイヤ%dでいつでも買えます", e.Price), AutoLocalize = false, Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	-- 奥義の あとの すがた
	local ult = new("Frame", { Size = UDim2.fromOffset(104, 104), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -18), BackgroundColor3 = rgb(200, 60, 40), ZIndex = 43 }, body)
	corner(ult, 12)
	stroke(ult, 3)
	corner(image(ult, Art.Offer.ult, { Size = UDim2.fromScale(1, 1), ZIndex = 44 }), 12)
	local ut = label(ult, { Size = UDim2.new(1, -8, 0, 20), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -3), Text = "奥義で変身", ZIndex = 45 })
	new("UIStroke", { Thickness = 2.5, Color = INK }, ut)
	local b = button(box, tostring(OfferConfig.Price), GREEN, { Size = UDim2.new(1, -24, 0, 62), Position = UDim2.new(0, 12, 1, -72), ZIndex = 43 })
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
