--!strict
-- 練習部屋の メニュー（左）と コンボの きろく
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local UserInputService = game:GetService("UserInputService")
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Style = require(script.Parent:WaitForChild("Style"))

local new, corner, stroke, label, image = Style.new, Style.corner, Style.stroke, Style.label, Style.image
local JP2, INK, YELLOW = Style.JP2, Style.INK, Style.YELLOW
local rgb = Color3.fromRGB

local PracticeUI = {}
PracticeUI.__index = PracticeUI

local ROWS = {
	{ key = "mode", name = "人形の動き", icon = "dummy", opts = { "立つ", "ガード", "ジャンプ", "戦う" } },
	{ key = "pct", name = "人形のダメージ", icon = "ko", opts = { "0%", "50%", "100%", "150%" } },
	{ key = "max", name = "奥義ゲージ", icon = "star", opts = { "いつもMAX", "ふつう" } },
}

function PracticeUI.new(ui: any)
	local self = setmetatable({ ui = ui, on = false, val = {}, rows = {}, hits = 0, dmg = 0, bestHits = 0, bestDmg = 0, last = 0 }, PracticeUI) :: any
	local touch = UserInputService.TouchEnabled
	local root = new("Frame", { Name = "Practice", Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0, 14, 0, ui.top + 54), BackgroundTransparency = 1, Visible = false, ZIndex = 20 }, ui.gui)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, root)
	Style.autoScale(root, 720, 0.62, 1)
	self.root = root

	-- ひらく・とじる
	local head = new("TextButton", { Name = "Head", Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = rgb(30, 130, 170), Text = "", AutoButtonColor = true, LayoutOrder = 1, ZIndex = 20 }, root)
	corner(head, 12)
	stroke(head, 3)
	image(head, Art.UI.ic.dummy, { Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(6, 5), ZIndex = 21 })
	label(head, { Size = UDim2.new(1, -86, 1, -12), Position = UDim2.fromOffset(44, 6), Text = "練習メニュー", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	self.arrow = label(head, { Size = UDim2.fromOffset(26, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Text = "▼", ZIndex = 21 })

	local box = new("Frame", { Name = "Box", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = rgb(24, 16, 40), BackgroundTransparency = 0.12, LayoutOrder = 2, ZIndex = 20 }, root)
	corner(box, 12)
	stroke(box, 3)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, box)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	self.box = box
	local function open(on: boolean)
		box.Visible = on
		self.arrow.Text = on and "▲" or "▼"
	end
	head.Activated:Connect(function()
		ui.ctx.fx:play("click")
		open(not box.Visible)
	end)
	open(not touch)

	for i, r in ROWS do
		-- おすたびに つぎの ものへ
		local b = new("TextButton", { Name = r.key, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = rgb(56, 44, 80), Text = "", AutoButtonColor = true, LayoutOrder = i, ZIndex = 21 }, box)
		corner(b, 10)
		stroke(b, 2)
		image(b, (Art.UI.ic :: any)[r.icon], { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(6, 7), ZIndex = 22 })
		label(b, { Size = UDim2.new(0.62, -38, 1, -18), Position = UDim2.fromOffset(36, 9), Text = r.name, Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22 })
		local v = label(b, { Size = UDim2.new(0.38, -10, 1, -16), Position = UDim2.new(0.62, 0, 0, 8), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 22 })
		self.val[r.key] = 1
		self.rows[r.key] = { btn = b, text = v, opts = r.opts }
		b.Activated:Connect(function()
			ui.ctx.fx:play("click")
			local n = self.val[r.key] % #r.opts + 1
			local res = ui:_call("practiceSet", r.key, n)
			if res and res.ok then
				self.val[r.key] = n
				self:_paint()
			end
		end)
	end
	local two = new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = 9, ZIndex = 21 }, box)
	local re = Style.button(two, "やり直す", rgb(60, 170, 90), { Size = UDim2.new(0.5, -3, 1, 0), ZIndex = 21 })
	re.Activated:Connect(function()
		ui.ctx.fx:play("click")
		self:_clear()
		ui:_call("practiceSet", "reset")
	end)
	local ty = Style.button(two, "タイプ", rgb(100, 70, 190), { Size = UDim2.new(0.5, -3, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), ZIndex = 21 })
	ty.Activated:Connect(function()
		ui.ctx.fx:play("click")
		ui:open(ui.typeWin)
	end)

	-- コンボの きろく
	local rec = new("Frame", { Name = "Record", Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = rgb(24, 16, 40), BackgroundTransparency = 0.12, LayoutOrder = 3, ZIndex = 20 }, root)
	corner(rec, 12)
	stroke(rec, 3)
	self.now = label(rec, { Size = UDim2.new(1, -20, 0, 28), Position = UDim2.fromOffset(10, 6), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	self.best = label(rec, { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 38), Text = "", Font = JP2, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 21 })
	self.open = open
	self:_paint()
	return self
end

function PracticeUI:_clear()
	self.hits, self.dmg, self.last = 0, 0, 0
	self:_paint()
end

function PracticeUI:_paint()
	for k, r in self.rows do
		r.text.Text = r.opts[self.val[k]]
	end
	self.now.Text = Lang.f("%dヒット ・ %d%% ダメージ", self.hits, self.dmg)
	self.best.Text = Lang.f("最高 %dヒット ・ %d%%", self.bestHits, self.bestDmg)
end

function PracticeUI:show(on: boolean)
	if on and not self.on then
		for k in self.val do
			self.val[k] = 1
		end
		self.bestHits, self.bestDmg = 0, 0
		self:_clear()
	end
	self.on = on
	self.root.Visible = on
end

-- じぶんの 攻撃が 当たった
function PracticeUI:hit(dmg: number)
	if not self.on then
		return
	end
	local now = os.clock()
	if now - self.last > GameConfig.Combo.Gap then
		self.hits, self.dmg = 0, 0
	end
	self.last = now
	self.hits += 1
	self.dmg += dmg
	self.bestHits = math.max(self.bestHits, self.hits)
	self.bestDmg = math.max(self.bestDmg, self.dmg)
	self:_paint()
end

return PracticeUI
