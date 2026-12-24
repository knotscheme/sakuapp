--!strict
-- ホームの「対戦」ボタン（クエストの 下）：ひらくと 対戦・ストーリー・レイド・スライム・練習を えらべる
--  * 見た目と ひらきかたは クエストの パネルと おなじ。ひらくのは どちらか 1つ
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local LEFT = Enum.TextXAlignment.Left

local BattleUI = {}
BattleUI.__index = BattleUI

function BattleUI.new(ui: any)
	local self: any = setmetatable({ ui = ui, on = false, rows = {} }, BattleUI)
	local root, Q = ui.questRoot, ui.quest
	-- 小さな ボタン（クエストと おなじ 形）
	local mini = new("ImageButton", { Name = "BattleBtn", Size = UDim2.fromOffset(78, 74), BackgroundColor3 = rgb(120, 26, 44), AutoButtonColor = true }, root)
	corner(mini, 14)
	stroke(mini, 4)
	self.miniIcon = image(mini, Art.UI.ic.vs, { Size = UDim2.fromOffset(46, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3) })
	local t = label(mini, { Size = UDim2.new(1, -8, 0, 22), Position = UDim2.new(0, 4, 1, -25), Text = "対戦" })
	new("UIStroke", { Thickness = 2.5, Color = Style.INK }, t)
	self.mini, self.miniText = mini, t
	-- 今日の レイドが まだの ときの「！」（ボタンと レイドの 行）
	local function mark(p: Instance, pos: UDim2): Frame
		local f = new("Frame", { Name = "Mark", Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, BackgroundColor3 = Style.RED, Visible = false, ZIndex = 4 }, p)
		corner(f, 13)
		stroke(f, 2, Color3.new(1, 1, 1))
		label(f, { Size = UDim2.fromScale(1, 1), Text = "!", Font = Style.EN, ZIndex = 5 })
		return f
	end
	ui.raidBadge = mark(mini, UDim2.new(1, -4, 0, 4))
	-- ひらいた パネル
	local panel = new("Frame", { Name = "BattlePanel", Size = UDim2.new(1, 0, 0, 460), BackgroundColor3 = Style.PANEL, BackgroundTransparency = 0.08, Active = true, Visible = false }, root)
	corner(panel, 14)
	stroke(panel, 4)
	self.panel = panel
	image(panel, Art.UI.ic.vs, { Size = UDim2.fromOffset(42, 42), Position = UDim2.fromOffset(10, 9) })
	local head = label(panel, { Size = UDim2.new(1, -120, 0, 32), Position = UDim2.fromOffset(58, 14), Text = "モードを選ぶ", TextXAlignment = LEFT })
	new("UIStroke", { Thickness = 2.5, Color = Style.INK }, head)
	local close = new("ImageButton", { Name = "Close", Size = UDim2.fromOffset(44, 44), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), BackgroundColor3 = rgb(30, 18, 48), AutoButtonColor = true }, panel)
	corner(close, 10)
	stroke(close, 3)
	image(close, Art.UI.ic.left, { Size = UDim2.fromOffset(34, 34), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	close.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:set(false)
	end)
	mini.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:set(true)
	end)
	-- すぐ遊ぶ（いちばん 上に 大きく）
	local q = new("TextButton", { Name = "quick", Text = "", AutoButtonColor = true, Size = UDim2.new(1, -16, 0, 70), Position = UDim2.fromOffset(8, 62), BackgroundColor3 = Style.RED }, panel)
	corner(q, 12)
	stroke(q, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(160, 150, 170)) }, q)
	image(q, Art.UI.ic.start, { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(6, 7) })
	local qt = label(q, { Size = UDim2.new(1, -100, 0, 34), Position = UDim2.fromOffset(68, 6), Text = "すぐ遊ぶ", TextXAlignment = LEFT })
	new("UIStroke", { Thickness = 3, Color = Style.INK }, qt)
	ui.phoneQuickSub = label(q, { Size = UDim2.new(1, -100, 0, 20), Position = UDim2.fromOffset(68, 42), Text = "NPC入りですぐ始まる", Font = Style.JP2, TextXAlignment = LEFT })
	image(q, Art.UI.ic.right, { Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0) })
	q.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:set(false)
		ui:_call("quickPlay", not ui.quickIn)
	end)
	self.quick = q
	local boss = Art.Raid.Face[RaidConfig.today(os.time()).Id] or Art.Raid.Gate
	for i, r in {
		{ "room", "対戦", "部屋を作ってみんなと戦う", Art.UI.ic.vs, rgb(210, 40, 60), function()
			ui:openRooms()
		end },
		{ "story", "ストーリー", "キャラごとの物語とボス戦", Art.UI.ic.story, rgb(214, 116, 24), function()
			ui:openStory()
		end },
		{ "raid", "レイド", "みんなで今日のボスに挑戦", boss, rgb(150, 26, 60), function()
			ui:openRaid()
		end },
		{ "farm", "スライム・ラッシュ", "コインかせぎ・4人まで", Art.Farm.Icon, rgb(120, 54, 210), function()
			ui:openFarm()
		end },
		{ "practice", "練習部屋", "技とコンボを試す", Art.UI.ic.dummy, rgb(30, 120, 160), function()
			ui:_call("practice", true)
		end },
	} :: { any } do
		local b = new("TextButton", { Name = r[1], Text = "", AutoButtonColor = true, Size = UDim2.new(1, -16, 0, 56), Position = UDim2.fromOffset(8, 140 + (i - 1) * 63), BackgroundColor3 = r[5] }, panel)
		corner(b, 12)
		stroke(b, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(150, 150, 170)) }, b)
		local ic = image(b, r[4], { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(7, 5) })
		if r[1] == "raid" or r[1] == "farm" then
			corner(ic, 12)
		end
		if r[1] == "raid" then
			self.raidIcon, ui.menuRaidIcon = ic, ic
			local m = mark(b, UDim2.fromOffset(52, 8))
			ui.raidBadge:GetPropertyChangedSignal("Visible"):Connect(function()
				m.Visible = ui.raidBadge.Visible
			end)
		end
		local n = label(b, { Size = UDim2.new(1, -94, 0, 27), Position = UDim2.fromOffset(62, 4), Text = r[2], TextXAlignment = LEFT })
		new("UIStroke", { Thickness = 2.5, Color = Style.INK }, n)
		label(b, { Size = UDim2.new(1, -94, 0, 18), Position = UDim2.fromOffset(62, 32), Text = r[3], Font = Style.JP2, TextXAlignment = LEFT })
		image(b, Art.UI.ic.right, { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0) })
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self:set(false)
			r[6]()
		end)
		self.rows[r[1]] = b
	end
	-- クエストを ひらいたら こちらは とじる
	Q.panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if Q.panel.Visible and self.on then
			self.on, self.back = false, false
		end
		self:_place()
	end)
	self:_place()
	return self
end

function BattleUI:_place()
	local Q = self.ui.quest
	self.panel.Visible = self.on
	Q.mini.Visible = not Q.open and not self.on
	self.mini.Visible = not self.on
	-- クエストが ひらいて いる ときは、その 下に 横長の ボタン（PC の 操作説明に 重ねない）
	local wide = Q.open
	self.mini.Position = UDim2.fromOffset(0, wide and 278 or 86)
	self.mini.Size = wide and UDim2.new(1, 0, 0, 52) or UDim2.fromOffset(78, 74)
	self.miniIcon.Position = wide and UDim2.new(0.5, -52, 0, 3) or UDim2.new(0.5, 0, 0, 3)
	self.miniText.Size = wide and UDim2.fromOffset(100, 30) or UDim2.new(1, -8, 0, 22)
	self.miniText.Position = wide and UDim2.new(0.5, -22, 0, 11) or UDim2.new(0, 4, 1, -25)
end

function BattleUI:set(on: boolean)
	local Q = self.ui.quest
	if on == self.on then
		return
	end
	if on then
		self.back = Q.open -- とじたら クエストを もとに もどす
		self.raidIcon.Image = Art.Raid.Face[RaidConfig.today(os.time()).Id] or Art.Raid.Gate
		if Q.open then
			self.ui.setQuestOpen(false)
		end
		self.on = true
	else
		self.on = false
		if self.back then
			self.ui.setQuestOpen(true)
		end
	end
	self:_place()
end

return BattleUI
