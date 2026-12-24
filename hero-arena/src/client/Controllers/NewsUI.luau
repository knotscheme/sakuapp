--!strict
-- 大きな お知らせ（新しい キャラ・ペットなど）：ロビーに もどって 少し したら 1人 1回だけ。番号は OfferConfig.News
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local OfferConfig = require(Shared:WaitForChild("Config"):WaitForChild("OfferConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Style = require(script.Parent:WaitForChild("Style"))
local new, corner, stroke, label, image, button = Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button

local NewsUI = {}
NewsUI.__index = NewsUI

function NewsUI.new(ui: any)
	local self = setmetatable({}, NewsUI)
	self.ui = ui
	self.wait = 0
	local win, body = Style.window(ui.gui, "ペット登場！", 760, 440, Art.UI.ic.pet)
	self.win = win
	local pic = image(body, Art.Pet.news, { Size = UDim2.new(1, -12, 1, -86), Position = UDim2.fromOffset(6, 4), ScaleType = Enum.ScaleType.Crop, ZIndex = 41 })
	corner(pic, 14)
	stroke(pic, 3)
	-- 絵の 下：できる こと 3つ
	for i, r in {
		{ "6匹の仲間", "コインやたまごで仲間になる", Style.rgb(120, 235, 80) },
		{ "いっしょに育てる", "試合となでなででなつき度アップ", Style.rgb(255, 150, 195) },
		{ "進化して乗れる", "Lv.10で大きくなり、背中に乗れる", Style.rgb(120, 220, 255) },
	} do
		local f = new("Frame", { Size = UDim2.new(1 / 3, -14, 0, 64), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new((i - 0.5) / 3, 0, 1, -8), BackgroundColor3 = Style.rgb(14, 8, 26), BackgroundTransparency = 0.15, ZIndex = 42 }, pic)
		corner(f, 10)
		stroke(f, 2.5)
		local n = label(f, { Size = UDim2.new(1, -12, 0, 30), Position = UDim2.fromOffset(6, 3), Text = r[1], TextColor3 = r[3], ZIndex = 43 })
		new("UIStroke", { Thickness = 2.5, Color = Style.INK }, n)
		label(f, { Size = UDim2.new(1, -12, 0, 22), Position = UDim2.fromOffset(6, 36), Text = r[2], Font = Style.JP2, ZIndex = 43 })
	end
	label(body, { Size = UDim2.new(1, -366, 0, 48), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -16), Text = "見た目だけの仲間・強さは同じ", Font = Style.JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42 })
	local b = button(body, "ペットを見る", Style.GREEN, { Size = UDim2.fromOffset(316, 60), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), ZIndex = 42 })
	b.Activated:Connect(function()
		ui.ctx.fx:play("click")
		win.Visible = false
		ui.pet:open()
	end)
	self.go = b
	task.spawn(function()
		while ui.gui.Parent do
			self:tick()
			task.wait(1)
		end
	end)
	return self
end

function NewsUI:tick()
	local ui = self.ui
	local p = ui.ctx.state.profile
	local o = p and p.Offer
	local calm = typeof(o) == "table" and typeof(o.News) == "number" and o.News < OfferConfig.News and ui.mode == "lobby" and not ui.myRoom and ui.gui.Enabled and not ui:anyOpen() and not ui.offer.win.Visible and not (ui.guide and ui.guide.win and ui.guide.win.Visible)
	self.wait = calm and self.wait + 1 or 0
	if self.wait >= 4 then
		self.wait = 0
		o.News = OfferConfig.News
		ui:_call("newsSeen")
		ui:open(self.win)
	end
end

return NewsUI
