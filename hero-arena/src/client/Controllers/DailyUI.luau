--!strict
-- ログインボーナスの 画面（7日ぶんの カード）
--  * その日 はじめて ロビーに いるとき 1回だけ じどうで ひらく（はじめての 人は チュートリアルの あと）
--  * クエストらんの いちばん 上の 行からも ひらける
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("MissionConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, GREEN, YELLOW = Style.INK, Style.GREEN, Style.YELLOW
local JP2, EN = Style.JP2, Style.EN

local DailyUI = {}
DailyUI.__index = DailyUI

function DailyUI.new(ui: any)
	local self = setmetatable({}, DailyUI)
	self.ui = ui
	self.shownDay = 0
	self:_build()
	task.spawn(function()
		while ui.gui.Parent do
			task.wait(1)
			self:_auto()
		end
	end)
	return self
end

function DailyUI:_prof(): any
	return self.ui.ctx.state.profile or {}
end

function DailyUI:_build()
	local win, body = Style.window(self.ui.gui, "ログインボーナス", 760, 370, Art.UI.ic.gift)
	self.win = win
	label(body, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 2), Text = "毎日もらえるよ。休んでも続きからもらえます", Font = JP2, ZIndex = 42 })
	local row = new("Frame", { Size = UDim2.new(1, -8, 0, 186), Position = UDim2.fromOffset(4, 36), BackgroundTransparency = 1, ZIndex = 42 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.cards = {}
	for i, coins in MissionConfig.Login do
		local last = i == #MissionConfig.Login
		local c = new("Frame", { Size = UDim2.new(0, last and 142 or 88, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = i, ZIndex = 42 }, row)
		corner(c, 12)
		local st = stroke(c, 3)
		local grad = new("UIGradient", { Rotation = 90 }, c)
		label(c, { Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 8), Text = Lang.f("%d日目", i), AutoLocalize = false, Font = JP2, ZIndex = 43 })
		local w = last and 104 or 62
		image(c, last and Art.UI.ic.gift or Art.UI.ic.coins, { Size = UDim2.fromOffset(w, w), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 88), ZIndex = 43 })
		label(c, { Size = UDim2.new(1, -10, 0, 32), Position = UDim2.new(0, 5, 1, -42), Text = "+" .. coins, Font = EN, TextColor3 = YELLOW, ZIndex = 43 })
		local check = image(c, Art.UI.ic.check, { Size = UDim2.fromOffset(56, 56), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 88), ZIndex = 45, Visible = false })
		self.cards[i] = { frame = c, stroke = st, grad = grad, check = check }
	end
	self.btn = button(body, "もらう", GREEN, { Size = UDim2.fromOffset(240, 54), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), ZIndex = 43 })
	self.btn.Activated:Connect(function()
		self:claim()
	end)
	self:refresh()
end

function DailyUI:claim()
	local ui = self.ui
	ui.ctx.fx:play("click")
	local _, can = MissionConfig.login(self:_prof())
	if not can then
		self.win.Visible = false
		return
	end
	if self.busy then
		return
	end
	self.busy = true
	ui:_call("claimDaily", "login")
	self.busy = false
end

function DailyUI:refresh()
	local n, can = MissionConfig.login(self:_prof())
	-- もらった あとは、いま もらった 日を 光らせる（7日目を もらった 日は ぜんぶ チェック）
	local total = (self:_prof().Mission or {}).Login or 0
	local done = if not can and n == 1 and total > 0 then #MissionConfig.Login else n - 1
	for i, c in self.cards do
		local got, now = i <= done, can and i == n
		c.check.Visible = got
		c.stroke.Color = now and YELLOW or INK
		c.stroke.Thickness = now and 5 or 3
		c.grad.Color = ColorSequence.new(now and rgb(150, 90, 210) or got and rgb(56, 70, 84) or rgb(84, 56, 130), now and rgb(70, 36, 110) or rgb(26, 14, 44))
	end
	self.btn.Text = can and "もらう" or "また明日"
end

-- クエストらんの 行
function DailyUI:row(list: Instance, order: number)
	local n, can = MissionConfig.login(self:_prof())
	local fr = new("TextButton", { Text = "", AutoButtonColor = true, Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = can and rgb(70, 50, 20) or Style.ROW, LayoutOrder = order }, list)
	corner(fr, 10)
	stroke(fr, 2, can and YELLOW or INK)
	image(fr, Art.UI.ic.gift, { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(5, 4) })
	label(fr, { Size = UDim2.new(1, -110, 0, 24), Position = UDim2.fromOffset(54, 13), Text = "ログインボーナス", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left })
	if can then
		label(fr, { Size = UDim2.fromOffset(48, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Text = "+" .. MissionConfig.Login[n], Font = EN, TextColor3 = YELLOW })
	else
		image(fr, Art.UI.ic.check, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
	end
	fr.Activated:Connect(function()
		self.ui.ctx.fx:play("click")
		self:open()
	end)
end

function DailyUI:open()
	if self.ui.mode ~= "lobby" then
		return
	end
	self:refresh()
	self.ui:open(self.win)
end

-- じどうで まどを ひらいて いいか：チュートリアル・ほかの まど・部屋・ガチャ・アバターを 見て いる ときは じゃまを しない
function DailyUI:free(): boolean
	local ui, p = self.ui, self:_prof()
	if p.Tutorial ~= true or (p.Guide or 8) < 4 or not ui.guide or not ui.guide.live then
		return false
	end
	return ui.mode == "lobby" and not ui.myRoom and not ui.practice.on and not ui.tutorial.on and not ui.tutorial.pending and not ui.quickIn and ui.gui.Enabled and ui.questRoot.Visible
end

function DailyUI:_auto()
	local ui, p = self.ui, self:_prof()
	local s = p.Mission
	local _, can = MissionConfig.login(p)
	if not s or not can or self.shownDay == s.Day or not self:free() then
		return
	end
	self.shownDay = s.Day
	self:open()
end

return DailyUI
