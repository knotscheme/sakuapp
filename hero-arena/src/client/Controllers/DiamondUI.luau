--!strict
-- ダイヤ（Robux で 買う お金）の 画面
--  * まど：のこり・4つの パック（買う 画面は Roblox が 出す）
--  * レイド／スライム・ラッシュの「今日の報酬 残り 3/5」と「+1回」ボタン
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, GREEN, YELLOW, PURPLE = Style.INK, Style.GREEN, Style.YELLOW, Style.PURPLE
local JP2, EN = Style.JP2, Style.EN
local ROBUX = "rbxasset://textures/ui/common/robux.png"
local player = Players.LocalPlayer

local DiamondUI = {}
DiamondUI.__index = DiamondUI

-- 虹色（ダイヤの 色）
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 150, 160)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 235, 140)),
	ColorSequenceKeypoint.new(0.5, rgb(150, 255, 190)),
	ColorSequenceKeypoint.new(0.75, rgb(140, 215, 255)),
	ColorSequenceKeypoint.new(1, rgb(225, 160, 255)),
})
function DiamondUI.rainbow(obj: Instance): UIGradient
	return new("UIGradient", { Color = RAINBOW }, obj)
end

function DiamondUI.now(): number
	local ok, t = pcall(function()
		return workspace:GetServerTimeNow()
	end)
	return ok and t or os.time()
end

function DiamondUI.new(ui: any)
	local self = setmetatable({}, DiamondUI)
	self.ui = ui
	self:_buildTop()
	self:_buildWindow()
	return self
end

function DiamondUI:have(): number
	return tonumber((self.ui.ctx.state.profile or {}).Diamonds) or 0
end

----------------------------------------------------------------- 上（コインの となり）
function DiamondUI:_buildTop()
	local f = new("TextButton", { Name = "Dia", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(150, 42), Position = UDim2.fromOffset(192, 0), BackgroundTransparency = 1 }, self.ui.coinFrame)
	image(f, Art.UI.btn.purple, { Size = UDim2.new(1, 12, 1, 10), Position = UDim2.fromOffset(-2, -4), ScaleType = Enum.ScaleType.Stretch })
	image(f, Art.Dia.one, { Size = UDim2.fromOffset(48, 48), Position = UDim2.fromOffset(-16, -4) })
	self.top = label(f, { Size = UDim2.new(1, -80, 1, -8), Position = UDim2.fromOffset(36, 4), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left })
	DiamondUI.rainbow(self.top)
	image(f, Art.UI.part.plus, { Name = "Plus", Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -14, 0.5, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	f.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:open()
	end)
	self.topFrame = f
end

----------------------------------------------------------------- まど
function DiamondUI:_buildWindow()
	local ui = self.ui
	local win, body = Style.window(ui.gui, "ダイヤ", 720, 450, Art.Dia.one)
	self.win = win
	local bg = image(body, Art.Dia.banner, { Size = UDim2.fromScale(1, 1), ImageRectOffset = Vector2.new(110, 80), ImageRectSize = Vector2.new(903, 496), ZIndex = 41 }) -- 宝石が カードに かくれない ところを 切りとる
	corner(bg, 12)
	stroke(bg, 3)
	local shade = new("Frame", { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.38), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 41 }, body)
	corner(shade, 12)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.15) }, shade)
	-- もっている 数
	local own = new("Frame", { Size = UDim2.fromOffset(330, 60), Position = UDim2.fromOffset(12, 14), BackgroundColor3 = rgb(24, 14, 42), BackgroundTransparency = 0.15, ZIndex = 42 }, body)
	corner(own, 12)
	stroke(own, 3)
	label(own, { Size = UDim2.fromOffset(120, 24), Position = UDim2.fromOffset(12, 18), Text = "持っている数", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	image(own, Art.Dia.one, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(138, 7), ZIndex = 43 })
	self.count = label(own, { Size = UDim2.new(1, -200, 0, 40), Position = UDim2.fromOffset(190, 10), Text = "0", Font = EN, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	DiamondUI.rainbow(self.count)
	label(body, { Size = UDim2.fromOffset(330, 54), Position = UDim2.fromOffset(14, 84), Text = "進化アバターや、報酬つきの追加プレイに使えます。強さは変わりません。", Font = JP2, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 42 })
	-- じぶんで コインの 雨（2回 おして けってい）
	local rb = button(body, "", PURPLE, { Name = "OwnRain", Size = UDim2.fromOffset(290, 60), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), ZIndex = 43 })
	Style.icon(rb, Art.Dia.one)
	self.rainBtn = rb
	local sure = 0
	local function face()
		rb.Text = sure > os.clock() and "もう一度押すと降る" or Lang.f("%d でコインの雨", DropConfig.OwnCost)
		rb.BackgroundColor3 = sure > os.clock() and GREEN or PURPLE
	end
	face()
	rb.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self.busy then
			return
		elseif self:have() < DropConfig.OwnCost then
			ui:error("NO_DIAMONDS")
		elseif sure <= os.clock() then
			sure = os.clock() + 4
			task.delay(4.1, face)
		else
			sure, self.busy = 0, true
			local res = ui:_call("ownRain")
			self.busy = false
			if res and res.ok then
				win.Visible = false -- 雨が 見える ように
			end
		end
		face()
	end)
	local rf = new("Frame", { Size = UDim2.fromOffset(290, 48), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 82), BackgroundColor3 = rgb(24, 14, 42), BackgroundTransparency = 0.15, ZIndex = 42 }, body)
	corner(rf, 10)
	label(rf, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = "ロビーの全員に30秒降ります。あなたの名前も出ます", Font = JP2, TextWrapped = true, ZIndex = 43 })
	-- パック
	local row = new("Frame", { Size = UDim2.new(1, -20, 0, 178), Position = UDim2.new(0, 10, 1, -188), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.packs = {}
	for i, p in DiamondConfig.Packs do
		local c = new("Frame", { Size = UDim2.new(0.25, -8, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i, ZIndex = 42 }, row)
		corner(c, 14)
		stroke(c, 3)
		Style.mark(c, p.Best == true, 40, 8)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(84, 56, 130), rgb(26, 14, 44)) }, c)
		image(c, (Art.Dia :: any)[p.Icon], { Size = UDim2.fromOffset(88, 88), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), ZIndex = 43 })
		local n = label(c, { Size = UDim2.new(1, -12, 0, 32), Position = UDim2.fromOffset(6, 90), Text = tostring(p.Amount), Font = EN, ZIndex = 44 })
		DiamondUI.rainbow(n)
		local b = button(c, tostring(p.Price), GREEN, { Size = UDim2.new(1, -16, 0, 46), Position = UDim2.new(0, 8, 1, -54), ZIndex = 43 })
		Style.icon(b, ROBUX)
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			pcall(function()
				MarketplaceService:PromptProductPurchase(player, p.Id)
			end)
		end)
		if p.Best then
			local rt = new("Frame", { Size = UDim2.fromOffset(116, 26), Position = UDim2.fromOffset(-6, -10), BackgroundColor3 = rgb(230, 50, 90), Rotation = -5, ZIndex = 50 }, c)
			corner(rt, 7)
			stroke(rt, 2)
			label(rt, { Size = UDim2.new(1, -8, 1, -4), Position = UDim2.fromOffset(4, 2), Text = "いちばんお得", ZIndex = 51 })
		end
		self.packs[i] = b
	end
end

function DiamondUI:open()
	local ui = self.ui
	if ui.mode ~= "lobby" then
		return
	end
	self:refresh()
	ui:open(self.win)
end

function DiamondUI:refresh()
	local n = tostring(self:have())
	self.top.Text = n
	self.count.Text = n
	for _, d in self.dailies or {} do
		d()
	end
end

----------------------------------------------------------------- 1日の 回数（レイド・スライムの まどに 入れる）
-- others＝ボタンが 出ている あいだ せまくする 文字
function DiamondUI:daily(parent: Instance, kind: string, y: number, others: { TextLabel })
	local ui = self.ui
	local cfg = DiamondConfig.Daily[kind]
	local txt = label(parent, { Name = "Daily", Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, y), Text = "", Font = JP2, ZIndex = 42 })
	local b = button(parent, "", PURPLE, { Name = "BuyRun", Size = UDim2.fromOffset(136, 54), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Visible = false, ZIndex = 44 })
	Style.icon(b, Art.Dia.one)
	b.Text = Lang.f("%d で +1回", cfg.Cost)
	local function refresh()
		local d = (ui.ctx.state.profile or {}).Daily
		local t = DiamondUI.now()
		local left = DiamondConfig.left(d, kind, t)
		local can = left <= 0 and DiamondConfig.buysLeft(d, kind, t) > 0
		b.Visible = can
		if left > 0 then
			txt.Text = Lang.f("今日の報酬 残り %d/%d", left, math.max(cfg.Free, left))
			txt.TextColor3 = YELLOW
		else
			txt.Text = can and "今日の報酬は受け取り済み" or "報酬は明日0時に戻ります（遊ぶのは自由）"
			txt.TextColor3 = rgb(255, 170, 170)
		end
		for _, o in { txt, table.unpack(others) } do
			o.Size = UDim2.new(1, can and -144 or 0, 0, o.Size.Y.Offset)
		end
	end
	b.Activated:Connect(function()
		ui.ctx.fx:play("click")
		if self:have() < cfg.Cost then
			ui:error("NO_DIAMONDS")
			self:open()
			return
		end
		if self.busy then
			return
		end
		self.busy = true
		ui:_call("buyRun", kind)
		self.busy = false
	end)
	self.dailies = self.dailies or {}
	table.insert(self.dailies, refresh)
	refresh()
	return refresh
end

function DiamondUI:left(kind: string): number
	return DiamondConfig.left((self.ui.ctx.state.profile or {}).Daily, kind, DiamondUI.now())
end

return DiamondUI
