-- 小さな UI 部品
local TweenService = game:GetService("TweenService")

local UI = {}

UI.FONT = Enum.Font.GothamBold
UI.C = {
	panel = Color3.fromRGB(28, 32, 48),
	panel2 = Color3.fromRGB(40, 46, 68),
	line = Color3.fromRGB(255, 255, 255),
	gold = Color3.fromRGB(255, 205, 70),
	gem = Color3.fromRGB(110, 220, 255),
	green = Color3.fromRGB(70, 200, 110),
	red = Color3.fromRGB(235, 80, 80),
	blue = Color3.fromRGB(70, 140, 255),
	text = Color3.fromRGB(245, 245, 250),
	sub = Color3.fromRGB(170, 176, 200),
}
UI.RARITY = {
	Common = Color3.fromRGB(190, 195, 205),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 100, 255),
	Legendary = Color3.fromRGB(255, 200, 60),
	Mythic = Color3.fromRGB(255, 80, 120),
	Ultra = Color3.fromRGB(120, 255, 230),
}

function UI.corner(p: Instance, r: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = p
	return c
end

function UI.stroke(p: Instance, col: Color3?, th: number?, tr: number?)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.new(0, 0, 0)
	s.Thickness = th or 2
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

function UI.frame(props): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = UI.C.panel
	for k, v in props do
		(f :: any)[k] = v
	end
	return f
end

function UI.text(props): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = UI.FONT
	t.TextColor3 = UI.C.text
	t.TextScaled = false
	t.TextSize = 16
	for k, v in props do
		(t :: any)[k] = v
	end
	local s = Instance.new("UIStroke")
	s.Thickness = 1.5
	s.Color = Color3.new(0, 0, 0)
	s.Transparency = 0.2
	s.Parent = t
	return t
end

function UI.button(props, onClick): TextButton
	local b = Instance.new("TextButton")
	b.BorderSizePixel = 0
	b.Font = UI.FONT
	b.TextColor3 = UI.C.text
	b.TextSize = 18
	b.AutoButtonColor = true
	b.BackgroundColor3 = UI.C.blue
	for k, v in props do
		(b :: any)[k] = v
	end
	UI.corner(b, 10)
	UI.stroke(b, Color3.new(0, 0, 0), 2, 0.3)
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Thickness = 1.5
	ts.Parent = b
	if onClick then
		b.Activated:Connect(function()
			UI.pop(b)
			onClick()
		end)
	end
	return b
end

function UI.pop(g: GuiObject)
	local s = g:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	s.Parent = g
	s.Scale = 0.9
	TweenService:Create(s, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function UI.bar(parent: Instance, props, col: Color3)
	local bg = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 20, 26), Parent = parent })
	for k, v in props do
		(bg :: any)[k] = v
	end
	UI.corner(bg, 4)
	local fill = UI.frame({ Name = "Fill", BackgroundColor3 = col, Size = UDim2.fromScale(1, 1), Parent = bg })
	UI.corner(fill, 4)
	return bg, fill
end

function UI.tween(o: Instance, t: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function UI.fmtTime(s: number): string
	s = math.max(0, math.floor(s))
	local h = s // 3600
	local m = (s % 3600) // 60
	local ss = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, ss)
	end
	return string.format("%d:%02d", m, ss)
end

function UI.hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 縦にスクロールする入れ物
function UI.scroll(parent: Instance, size: UDim2, pos: UDim2?): ScrollingFrame
	local sf = Instance.new("ScrollingFrame")
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.Size = size
	sf.Position = pos or UDim2.new()
	sf.CanvasSize = UDim2.new()
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.ScrollBarThickness = 6
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.Parent = parent
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 2)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = sf
	return sf
end

-- 列の数を決めて並べる（幅は親に合わせて割る）
function UI.grid(parent: Instance, cols: number, cellH: number, gap: number?)
	local g = Instance.new("UIGridLayout")
	gap = gap or 6
	g.CellPadding = UDim2.fromOffset(gap, gap)
	g.CellSize = UDim2.new(1 / cols, -gap * (cols - 1) / cols, 0, cellH)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = parent
	return g
end

function UI.vlist(parent: Instance, gap: number?)
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, gap or 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = parent
	return l
end

-- 箱（タップできる）
function UI.cell(props, onClick): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = onClick ~= nil
	b.BorderSizePixel = 0
	b.BackgroundColor3 = UI.C.panel2
	for k, v in props do
		(b :: any)[k] = v
	end
	UI.corner(b, 10)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

function UI.select(cell: GuiObject, on: boolean, col: Color3?)
	local st = cell:FindFirstChild("Sel") :: UIStroke?
	if on then
		if not st then
			local s2 = UI.stroke(cell, col or UI.C.gold, 3, 0)
			s2.Name = "Sel"
		end
	elseif st then
		st:Destroy()
	end
end

-- 「見出し＋えらぶボタンの並び」（折り返す）。opts = { {key, 表示, 小さい字} }
function UI.chips(parent: Instance, order: number, title: string, opts, sel, onPick)
	local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order, Parent = parent })
	UI.text({ Text = title, TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 18), Parent = f })
	local row = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = f })
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Wraps = true
	l.Padding = UDim.new(0, 5)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = row
	for i, o in opts do
		local on = o[1] == sel
		local b = UI.button({ Text = o[2] .. (if o[3] and o[3] ~= "" then "  " .. o[3] else ""), TextSize = 13, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(40, 30), BackgroundColor3 = if on then Color3.fromRGB(230, 160, 40) else UI.C.panel, LayoutOrder = i, Parent = row }, function()
			onPick(o[1])
		end)
		local pd = Instance.new("UIPadding")
		pd.PaddingLeft = UDim.new(0, 9)
		pd.PaddingRight = UDim.new(0, 9)
		pd.Parent = b
	end
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = f
	return f
end

-- 色えらび。cols＝"#rrggbb" の配列、sel＝0から数えた番号
function UI.swatches(parent: Instance, order: number, title: string, cols, sel: number, onPick)
	local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), LayoutOrder = order, Parent = parent })
	UI.text({ Text = title, TextSize = 13, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 18), Parent = f })
	for i, h in cols do
		local b = UI.cell({ Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset((i - 1) * 40, 22), BackgroundColor3 = Color3.fromHex(h), Parent = f }, function()
			onPick(i - 1)
		end)
		UI.stroke(b, Color3.new(0, 0, 0), 1.5, 0.4)
		UI.select(b, i - 1 == sel, Color3.new(1, 1, 1))
	end
	return f
end

return UI
