--!strict
-- 週間ランキング：ランキングの まどの「今週」タブ と、前の 週の けっか
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local WeekConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeekConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))
local ClanUI = require(script.Parent:WaitForChild("ClanUI"))

local rgb, new, corner, stroke, label, image, button = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image, Style.button
local INK, YELLOW, JP2, EN, GREEN = Style.INK, Style.YELLOW, Style.JP2, Style.EN, Style.GREEN
local WHITE = Color3.new(1, 1, 1)
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local MEDAL = { rgb(255, 205, 50), rgb(210, 220, 235), rgb(215, 140, 80), rgb(150, 130, 200), rgb(110, 200, 130) }

local WeekUI = {}
WeekUI.__index = WeekUI

function WeekUI.new(ui: any, body: Frame, season: Frame)
	local self: any = setmetatable({ ui = ui, season = season, queue = {} }, WeekUI)
	-- タブ
	self.tabs = {}
	for i, t in { "今週", "チーム", "今シーズン" } do
		local b = Style.roundButton(body, t, rgb(60, 45, 90), { Size = UDim2.new(1 / 3, -6, 0, 34), Position = UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 0), ZIndex = 43 })
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self:tab(i)
			if i == 2 then
				self.clan:open()
			end
		end)
		self.tabs[i] = b
	end
	local pane = new("Frame", { Name = "Week", Size = UDim2.new(1, 0, 1, -42), Position = UDim2.fromOffset(0, 42), BackgroundTransparency = 1, ZIndex = 41 }, body)
	self.pane = pane
	-- 自分の 今週
	local card = new("Frame", { Size = UDim2.new(1, 0, 0, 84), BackgroundColor3 = WHITE, ZIndex = 42 }, pane)
	corner(card, 14)
	stroke(card, 3, rgb(190, 150, 60))
	new("UIGradient", { Rotation = 20, Color = ColorSequence.new(rgb(120, 84, 24), rgb(44, 28, 70)) }, card)
	image(card, Art.UI.res.crown, { Size = UDim2.fromOffset(84, 61), Position = UDim2.fromOffset(12, 11), ZIndex = 43 })
	label(card, { Size = UDim2.fromOffset(170, 20), Position = UDim2.fromOffset(110, 9), Text = "今週の順位", Font = JP2, TextColor3 = rgb(230, 215, 190), TextXAlignment = LEFT, ZIndex = 43 })
	self.place = label(card, { Size = UDim2.fromOffset(180, 42), Position = UDim2.fromOffset(110, 32), Text = "", TextColor3 = YELLOW, TextXAlignment = LEFT, ZIndex = 43 })
	new("UIStroke", { Thickness = 3, Color = INK }, self.place)
	self.pts = label(card, { Size = UDim2.new(1, -312, 0, 34), Position = UDim2.fromOffset(300, 6), Text = "", Font = EN, TextXAlignment = RIGHT, ZIndex = 43 })
	self.join = label(card, { Size = UDim2.new(1, -312, 0, 19), Position = UDim2.fromOffset(300, 41), Text = "", Font = JP2, TextColor3 = rgb(170, 245, 170), TextXAlignment = RIGHT, ZIndex = 43 })
	self.ends = label(card, { Size = UDim2.new(1, -312, 0, 18), Position = UDim2.fromOffset(300, 61), Text = "", Font = JP2, TextColor3 = rgb(225, 220, 240), TextXAlignment = RIGHT, ZIndex = 43 })
	-- ごほうび
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 70), Position = UDim2.fromOffset(0, 92), BackgroundTransparency = 1, ZIndex = 42 }, pane)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local function prize(i: number, head: string, img: string, n: number, crown: boolean?)
		local c = new("Frame", { Size = UDim2.new(0.2, -5, 1, 0), BackgroundColor3 = rgb(34, 24, 58), LayoutOrder = i, ZIndex = 42 }, row)
		corner(c, 10)
		stroke(c, 2, MEDAL[i])
		label(c, { Size = UDim2.new(1, -10, 0, 22), Position = UDim2.fromOffset(5, 5), Text = head, AutoLocalize = false, TextColor3 = MEDAL[i], ZIndex = 43 })
		image(c, img, { Size = UDim2.fromOffset(34, 34), Position = UDim2.new(0.5, crown and -50 or -36, 0, 30), ZIndex = 43 })
		label(c, { Size = UDim2.fromOffset(42, 26), Position = UDim2.new(0.5, crown and -14 or 0, 0, 34), Text = tostring(n), AutoLocalize = false, Font = EN, TextXAlignment = LEFT, ZIndex = 43 })
		if crown then
			image(c, Art.UI.res.crown, { Size = UDim2.fromOffset(30, 22), Position = UDim2.new(0.5, 26, 0, 37), ZIndex = 43 })
		end
	end
	for i, p in WeekConfig.Prizes do
		prize(i, p.From == p.To and Lang.f("%d位", p.From) or Lang.f("%d〜%d位", p.From, p.To), Art.Dia.one, p.Dia, p.Crown)
	end
	prize(5, Lang.f("%d試合で参加賞", WeekConfig.Join.Games), Art.Icon.coin, WeekConfig.Join.Coins)
	self.note = label(pane, { Size = UDim2.new(1, 0, 0, 23), Position = UDim2.fromOffset(0, 166), Text = "", Font = JP2, TextColor3 = rgb(215, 205, 235), ZIndex = 42 })
	label(pane, { Size = UDim2.new(1, 0, 0, 23), Position = UDim2.fromOffset(0, 190), Text = "他の人との対戦で増えたBPの合計（NPC戦は0）", Font = JP2, TextColor3 = rgb(215, 205, 235), ZIndex = 42 })
	local list = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -216), Position = UDim2.fromOffset(0, 216), BackgroundTransparency = 1, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 42 }, pane)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 8) }, list)
	self.list = list
	self.empty = label(list, { Size = UDim2.new(1, 0, 0, 40), Text = "", Font = JP2, LayoutOrder = 0, ZIndex = 43 })
	self.clanPane = new("Frame", { Name = "Clan", Size = UDim2.new(1, 0, 1, -42), Position = UDim2.fromOffset(0, 42), BackgroundTransparency = 1, Visible = false, ZIndex = 41 }, body)
	self.clan = ClanUI.new(ui, self.clanPane)
	self:tab(1)
	self:_buildResult()
	return self
end

function WeekUI:tab(i: number)
	self.pane.Visible = i == 1
	self.clanPane.Visible = i == 2
	self.season.Visible = i == 3
	for k, b in self.tabs do
		b.BackgroundColor3 = k == i and rgb(214, 150, 30) or rgb(60, 45, 90)
	end
end

function WeekUI:fill(w: any)
	for _, c in self.list:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local top = w and w.top
	self.empty.Visible = top == nil or #top == 0
	self.empty.Text = top == nil and "読みこみ中…" or "まだだれもいないよ。1位を目指そう！"
	self.place.Text = w and (w.place and Lang.f("%d位", w.place) or (w.pts > 0 and "圏外" or "まだ順位なし")) or ""
	self.pts.Text = w and (w.pts .. " BP") or ""
	local left = w and WeekConfig.Join.Games - w.games or 0
	self.join.Text = w and (left > 0 and Lang.f("あと%d試合で参加賞", left) or "参加賞ゲット確定！") or ""
	local s = w and math.max(0, w.ends) or 0
	self.ends.Text = w and (s >= 86400 and Lang.f("終了まで %d日", math.ceil(s / 86400)) or Lang.f("終了まで %d時間", math.max(1, math.ceil(s / 3600)))) or ""
	self.note.Text = w and (w.people >= WeekConfig.Full and Lang.f("今 %d人が参加中。ダイヤは満額！", w.people) or Lang.f("今 %d人が参加中（%d人より少ないとダイヤ半分）", w.people, WeekConfig.Full)) or ""
	for i, e in top or {} do
		self.ui:_rankRow(self.list, i, e, nil)
	end
end

----------------------------------------------------------------- 前の 週の けっか
function WeekUI:_buildResult()
	local ui = self.ui
	local win, body = Style.window(ui.gui, "先週のランキング結果", 560, 370, Art.Icon.trophy)
	self.win = win
	self.rays = image(body, Art.UI.res.rays, { Size = UDim2.fromOffset(330, 330), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 84), ImageColor3 = YELLOW, ImageTransparency = 0.55, ZIndex = 41 })
	self.crown = image(body, Art.UI.res.crown, { Size = UDim2.fromOffset(104, 75), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), ZIndex = 43 })
	self.big = label(body, { Size = UDim2.new(1, -40, 0, 58), Position = UDim2.fromOffset(20, 74), Text = "", TextColor3 = YELLOW, ZIndex = 43 })
	new("UIStroke", { Thickness = 4, Color = INK }, self.big)
	self.sub = label(body, { Size = UDim2.new(1, -40, 0, 22), Position = UDim2.fromOffset(20, 134), Text = "", Font = JP2, ZIndex = 43 })
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 164), BackgroundTransparency = 1, ZIndex = 43 }, body)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	self.prize = {}
	for i, img in { Art.Dia.one, Art.Icon.coin } do
		local c = new("Frame", { Size = UDim2.fromOffset(180, 56), BackgroundColor3 = rgb(24, 18, 44), LayoutOrder = i, ZIndex = 43 }, row)
		corner(c, 12)
		stroke(c, 2.5, rgb(190, 150, 85))
		image(c, img, { Size = UDim2.fromOffset(46, 46), Position = UDim2.fromOffset(12, 5), ZIndex = 44 })
		self.prize[i] = { f = c, t = label(c, { Size = UDim2.new(1, -78, 0, 36), Position = UDim2.fromOffset(66, 10), Text = "", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, ZIndex = 44 }) }
	end
	self.more = label(body, { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 228), Text = "", Font = JP2, TextColor3 = rgb(225, 215, 245), ZIndex = 43 })
	local ok = button(body, "OK", GREEN, { Size = UDim2.fromOffset(200, 46), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0), ZIndex = 43 })
	ok.Activated:Connect(function()
		ui.ctx.fx:play("click")
		win.Visible = false
	end)
end

-- サーバーから：もう ほうびは もらって いる。ロビーで 手が あいたら 見せる
function WeekUI:push(r: any)
	table.insert(self.queue, r)
end

function WeekUI:tick()
	if self.queue[1] and self.ui.daily:free() then
		self:showResult(table.remove(self.queue, 1))
	end
end

function WeekUI:showResult(r: any)
	local ui = self.ui
	self.crown.Image = r.crown and Art.UI.res.crown or Art.Icon.trophy
	self.crown.Size = r.crown and UDim2.fromOffset(104, 75) or UDim2.fromOffset(72, 72)
	self.big.Text = r.place and Lang.f("先週は %d位！", r.place) or "参加ありがとう！"
	self.sub.Text = Lang.f("%d BP ・ %d試合", r.pts, r.games)
	self.prize[1].f.Visible, self.prize[1].t.Text = r.dia > 0, "+" .. r.dia
	self.prize[2].f.Visible, self.prize[2].t.Text = r.coins > 0, "+" .. r.coins
	self.more.Text = r.crown and "1週間、名前の上に王冠が付くよ！" or r.dia > 0 and r.half and Lang.f("参加が%d人より少なかったので、ダイヤは半分", WeekConfig.Full) or "今週も上位を目指そう！"
	ui:open(self.win)
	ui.ctx.fx:play("cheer", 1, 0.7)
end

return WeekUI
