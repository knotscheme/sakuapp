--!strict
-- 熟練度の まど：左に タイプの 一覧（Lv と バー）、右に えらんだ タイプの ごほうび（Lv2〜10）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local MasteryConfig = require(Shared:WaitForChild("Config"):WaitForChild("MasteryConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Style = require(script.Parent:WaitForChild("Style"))

local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local INK, YELLOW, GREEN, PURPLE = Style.INK, Style.YELLOW, Style.GREEN, Style.PURPLE
local JP2, EN = Style.JP2, Style.EN

local MasteryUI = {}
MasteryUI.__index = MasteryUI

function MasteryUI.new(ui: any)
	local self = setmetatable({}, MasteryUI)
	self.ui = ui
	local win, body = Style.window(ui.gui, "熟練度", 800, 450, Art.UI.ic.medal)
	self.win = win
	local sf = new("ScrollingFrame", { Size = UDim2.new(0, 230, 1, -4), Position = UDim2.fromOffset(2, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = YELLOW, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42 }, body)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sf)
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 12) }, sf)
	self.tabs = {}
	for i, j in JobConfig.List do
		local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = j.Color:Lerp(INK, 0.6), Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = 42 }, sf)
		corner(b, 10)
		local st = stroke(b, 3)
		image(b, Art.Type[j.Id] or "", { Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(4, 6), ZIndex = 43 })
		label(b, { Size = UDim2.new(1, -116, 0, 24), Position = UDim2.fromOffset(58, 7), Text = j.Name, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
		local lv = label(b, { Size = UDim2.fromOffset(54, 24), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 7), Text = "", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, ZIndex = 43 })
		local bar = new("Frame", { Size = UDim2.new(1, -68, 0, 18), Position = UDim2.fromOffset(58, 36), ZIndex = 43 }, b)
		local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0, ZIndex = 44 }, bar)
		Style.gauge(bar, 18, { fill })
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			self.job = j.Id
			self:refresh()
		end)
		self.tabs[j.Id] = { btn = b, stroke = st, lv = lv, fill = fill }
	end
	local right = new("Frame", { Size = UDim2.new(1, -244, 1, 0), Position = UDim2.fromOffset(242, 0), BackgroundColor3 = rgb(14, 8, 26), BackgroundTransparency = 0.15, ZIndex = 41 }, body)
	corner(right, 12)
	stroke(right, 2.5)
	self.icon = image(right, "", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(10, 8), ZIndex = 43 })
	self.name = label(right, { Size = UDim2.new(1, -200, 0, 34), Position = UDim2.fromOffset(84, 8), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	self.lv = label(right, { Size = UDim2.fromOffset(100, 38), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Text = "", AutoLocalize = false, Font = EN, TextColor3 = YELLOW, ZIndex = 43 })
	self.need = label(right, { Size = UDim2.new(1, -96, 0, 22), Position = UDim2.fromOffset(84, 46), Text = "", Font = JP2, AutoLocalize = false, TextColor3 = rgb(215, 205, 240), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
	local list = new("ScrollingFrame", { Size = UDim2.new(1, -12, 1, -114), Position = UDim2.fromOffset(6, 80), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = YELLOW, ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 42 }, right)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 12) }, list)
	self.list = list
	self.rows = {}
	for lv = 2, MasteryConfig.Max do
		local r = MasteryConfig.Reward[lv]
		-- 1つの レベルに 称号と 色ちがい 両方 ある ことも（1行ずつ）
		for _, kind in { "Coins", "Title", "Pose", "Color" } do
			if r[kind] then
				local f = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Style.ROW, LayoutOrder = #self.rows + 1, ZIndex = 42 }, list)
				corner(f, 9)
				local st = stroke(f, 2)
				local t = label(f, { Size = UDim2.fromOffset(62, 26), Position = UDim2.fromOffset(8, 9), Text = "Lv." .. lv, AutoLocalize = false, Font = EN, ZIndex = 43 })
				if kind == "Coins" then
					image(f, Art.Icon.coin, { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(80, 6), ZIndex = 43 })
				elseif kind == "Pose" then
					image(f, Art.Stamp and Art.Stamp.flex or Art.UI.ic.star, { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(77, 3), ZIndex = 43 })
				elseif kind == "Title" then
					image(f, Art.UI.ic.medal, { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(79, 5), ZIndex = 43 })
				else
					local dot = new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(82, 8), BackgroundColor3 = r.Color == "gold" and rgb(255, 205, 70) or rgb(205, 218, 235), ZIndex = 43 }, f)
					corner(dot, 14)
					stroke(dot, 2, Color3.new(1, 1, 1))
				end
				local txt = label(f, { Size = UDim2.new(1, -240, 0, 28), Position = UDim2.fromOffset(120, 8), Text = "", Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 43 })
				local b = Style.roundButton(f, "", PURPLE, { Size = UDim2.fromOffset(100, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 43 })
				b.Activated:Connect(function()
					if MasteryConfig.level(self:_state().XP[self.job]) < lv or kind == "Coins" then
						return
					end
					ui.ctx.fx:play("click")
					ui:_call("masteryEquip", self.job, kind, lv)
				end)
				table.insert(self.rows, { frame = f, stroke = st, lvText = t, text = txt, btn = b, lv = lv, kind = kind, reward = r })
			end
		end
	end
	label(right, { Size = UDim2.new(1, -20, 0, 22), Position = UDim2.new(0, 10, 1, -27), Text = "試合で使うほど上がります。強さは変わりません", Font = JP2, TextColor3 = rgb(190, 180, 215), ZIndex = 43 })
	return self
end

function MasteryUI:_state(): any
	local s = (self.ui.ctx.state.profile or {}).Mastery
	return s or { XP = {}, Color = {} }
end

function MasteryUI:open(job: string?)
	self.job = job or self.job or (self.ui.ctx.state.profile or {}).Job or "beast"
	self.ui:closeAll()
	self.win.Visible = true
	self:refresh()
end

function MasteryUI:refresh()
	local s = self:_state()
	-- タイプの カードの「Lv」
	for id, c in self.ui.jobCards do
		if c.mastery then
			c.mastery.Text = "Lv." .. MasteryConfig.level(s.XP[id])
		end
	end
	if not self.win.Visible then
		return
	end
	for id, t in self.tabs do
		local xp = s.XP[id] or 0
		t.lv.Text = "Lv." .. MasteryConfig.level(xp)
		t.fill.Size = UDim2.fromScale(MasteryConfig.ratio(xp), 1)
		t.stroke.Color = id == self.job and YELLOW or INK
	end
	local j = JobConfig.get(self.job)
	local xp = s.XP[self.job] or 0
	local lv = MasteryConfig.level(xp)
	self.icon.Image = Art.Type[self.job] or ""
	self.name.Text = j and j.Name or ""
	self.lv.Text = "Lv." .. lv
	local nx = MasteryConfig.Need[lv + 1]
	self.need.Text = nx and Lang.f("次のレベルまで あと%d", nx - xp) or Lang.t("最高レベル！")
	for _, r in self.rows do
		local got = lv >= r.lv
		if r.kind == "Coins" then
			r.text.Text = "+" .. r.reward.Coins
			r.btn.Text = got and "受け取り済み" or "まだ"
		elseif r.kind == "Title" then
			r.text.Text = MasteryConfig.titleOf(self.job, r.lv) or ""
			local on = s.Title ~= nil and s.Title.Job == self.job and s.Title.Lv == r.lv
			r.btn.Text = not got and "まだ" or on and "はずす" or "つける"
			r.on = on
		elseif r.kind == "Pose" then
			r.text.Text = "専用ポーズ（勝利・エモート）"
			local on = (s.Pose or {})[self.job] == true
			r.btn.Text = not got and "まだ" or on and "はずす" or "つける"
			r.on = on
		else
			r.text.Text = MasteryConfig.Colors[r.reward.Color].Name
			local on = (s.Color or {})[self.job] == r.reward.Color
			r.btn.Text = not got and "まだ" or on and "はずす" or "つける"
			r.on = on
		end
		r.btn.BackgroundColor3 = (not got or r.kind == "Coins") and rgb(60, 52, 80) or r.on and rgb(255, 170, 30) or PURPLE
		r.frame.BackgroundTransparency = got and 0 or 0.45
		r.stroke.Color = r.on and YELLOW or INK
		r.text.TextTransparency = got and 0 or 0.4
		r.lvText.TextColor3 = got and YELLOW or rgb(150, 140, 175)
	end
end

return MasteryUI
