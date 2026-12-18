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
	-- 窓の中の色（ドット絵っぽい紺色。太いふちで囲む）
	win = Color3.fromRGB(34, 44, 80),
	win2 = Color3.fromRGB(20, 25, 50),
	card = Color3.fromRGB(50, 64, 112),
	card2 = Color3.fromRGB(32, 41, 80),
	cardOn = Color3.fromRGB(70, 88, 150),
	cardOn2 = Color3.fromRGB(44, 57, 106),
	det = Color3.fromRGB(42, 53, 96),
	det2 = Color3.fromRGB(26, 33, 64),
	edge = Color3.fromRGB(96, 118, 190),
	on = Color3.fromRGB(255, 207, 74),
	lav = Color3.fromRGB(206, 214, 245),
	mute = Color3.fromRGB(152, 164, 204),
	ok = Color3.fromRGB(63, 154, 58),
	eq = Color3.fromRGB(216, 138, 24),
	dim = Color3.fromRGB(62, 72, 112),
	well = Color3.fromRGB(9, 11, 24),
	bar = Color3.fromRGB(58, 74, 132),
	bar2 = Color3.fromRGB(40, 52, 98),
	rim = Color3.fromRGB(118, 140, 214),
}
UI.RARITY = {
	Common = Color3.fromRGB(190, 195, 205),
	Rare = Color3.fromRGB(80, 160, 255),
	Epic = Color3.fromRGB(190, 100, 255),
	Legendary = Color3.fromRGB(255, 200, 60),
	Mythic = Color3.fromRGB(255, 80, 120),
	Ultra = Color3.fromRGB(120, 255, 230),
}

-- ボタンを押したときの音（init で UI.onClick を入れる）
UI.onClick = nil :: (() -> ())?
function UI.click()
	if UI.onClick then
		UI.onClick()
	end
end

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

-- ドット絵っぽい立体感：上にうすい光、下に暗いふち（中身より下に描く）
function UI.bevel(p: GuiObject, _col: Color3?, lip: number?)
	local hl = UI.frame({ Name = "Hi", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Size = UDim2.new(1, -8, 0, 2), Position = UDim2.fromOffset(4, 3), ZIndex = 0, Parent = p })
	UI.corner(hl, 1)
	local lp = UI.frame({ Name = "Lip", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.62, AnchorPoint = Vector2.new(0, 1), Size = UDim2.new(1, 0, 0, lip or 4), Position = UDim2.fromScale(0, 1), ZIndex = 0, Parent = p })
	UI.corner(lp, 4)
	return hl, lp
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
	-- 暗い文字に黒いふちをつけると潰れて読めないので、暗い文字にはふちをつけない
	local function fit()
		local c = t.TextColor3
		local dark = c.R * 0.3 + c.G * 0.59 + c.B * 0.11 < 0.45
		s.Enabled = not dark
	end
	fit()
	t:GetPropertyChangedSignal("TextColor3"):Connect(fit)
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
	UI.corner(b, 6)
	UI.stroke(b, Color3.new(0, 0, 0), 2.5, 0.1)
	UI.bevel(b, b.BackgroundColor3)
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	ts.Thickness = 1.5
	ts.Parent = b
	if onClick then
		b.Activated:Connect(function()
			UI.pop(b)
			-- quiet＝ボタンの「ピコン」を鳴らさない（押したあとに自分の音が鳴るもの：雪合戦など）
			if not b:GetAttribute("quiet") then
				UI.click()
			end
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
	g.CellSize = UDim2.new(1 / cols, -math.ceil(gap * (cols - 1) / cols) - 1, 0, cellH)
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
		b.Activated:Connect(function()
			UI.click()
			onClick()
		end)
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

--------------------------------------------------------------------------------
-- 窓の部品（試作の「ウィンドウの型」と同じ）
local Sprite = require(script.Parent.Sprite)

function UI.fmt(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function UI.grad(o: Instance, c1: Color3, c2: Color3, rot: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c1, c2)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end

function UI.pad(o: Instance, l: number, t: number?, r: number?, b: number?)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, l)
	p.PaddingTop = UDim.new(0, t or l)
	p.PaddingRight = UDim.new(0, r or l)
	p.PaddingBottom = UDim.new(0, b or t or l)
	p.Parent = o
	return p
end

function UI.hlist(o: Instance, gap: number?, center: boolean?)
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, gap or 4)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	if center then
		l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = o
	return l
end

-- 文字のふちを消す（明るい地に暗い字を置くとき）
function UI.noStroke(t: Instance)
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then
		s.Transparency = 1
	end
end

-- 値段（コイン／ダイヤの絵＋数）。kind = "coin" | "gem"
function UI.price(parent: Instance, kind: string, n: number, size: number?, props)
	size = size or 12
	local f = UI.frame({ BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 4), Parent = parent })
	UI.hlist(f, 3)
	local ic = Sprite.new("Icon/" .. kind)
	ic.Size = UDim2.fromOffset(size + 3, size + 3)
	ic.LayoutOrder = 1
	ic.Parent = f
	UI.text({ Text = UI.fmt(n), TextSize = size, TextColor3 = if kind == "gem" then UI.C.gem else UI.C.gold, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 4), LayoutOrder = 2, Parent = f })
	if props then
		for k, v in props do
			(f :: any)[k] = v
		end
	end
	return f
end

-- 右上の小さな札（所持・装備中・×3 など）
function UI.badge(parent: Instance, txt: string, col: Color3?, left: boolean?)
	local b = UI.text({ Text = txt, TextSize = 9, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 14), BackgroundTransparency = 0, BackgroundColor3 = col or UI.C.ok, ZIndex = 5, Parent = parent })
	b.AnchorPoint = if left then Vector2.new(0, 0) else Vector2.new(1, 0)
	b.Position = if left then UDim2.fromOffset(5, 5) else UDim2.new(1, -5, 0, 5)
	UI.corner(b, 7)
	UI.pad(b, 5, 0)
	return b
end

-- ボタン。o = { text, kind = "gold"|"sub"|"green"|"red", dis, price = {"coin", n}, ts }
local BK = {
	gold = { Color3.fromRGB(255, 226, 122), Color3.fromRGB(240, 168, 40), Color3.fromRGB(74, 42, 8) },
	sub = { Color3.fromRGB(96, 122, 204), Color3.fromRGB(62, 84, 160), nil },
	green = { Color3.fromRGB(120, 220, 110), Color3.fromRGB(60, 168, 70), nil },
	red = { Color3.fromRGB(255, 110, 100), Color3.fromRGB(200, 50, 60), nil },
	gray = { Color3.fromRGB(66, 72, 100), Color3.fromRGB(48, 52, 76), nil },
}
function UI.btn(parent: Instance, o, onClick): TextButton
	local k = BK[if o.dis then "gray" else (o.kind or "gold")]
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = not o.dis
	b.BorderSizePixel = 0
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.Size = o.size or UDim2.new(1, 0, 0, 34)
	if o.pos then
		b.Position = o.pos
	end
	if o.anchor then
		b.AnchorPoint = o.anchor
	end
	b.LayoutOrder = o.order or 0
	if o.text then
		b.Name = "btn:" .. o.text -- チュートリアルがボタンを名前で探す
	end
	b.Parent = parent
	UI.grad(b, k[1], k[2])
	UI.corner(b, 6)
	UI.stroke(b, Color3.new(0, 0, 0), 2, 0.15)
	UI.bevel(b, k[2], 3)
	-- 中身は別フレームに並べる（立体感のフレームが並びに入らないように）
	local ct = UI.frame({ Name = "Ct", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, -2), Parent = b })
	UI.hlist(ct, 6, true)
	local tc = if o.dis then UI.C.mute else (k[3] or UI.C.text)
	local t = UI.text({ Text = o.text or "", TextSize = o.ts or 14, TextColor3 = tc, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 1, Parent = ct })
	if k[3] and not o.dis then
		UI.noStroke(t)
	end
	if o.price then
		local pf = UI.price(ct, o.price[1], o.price[2], (o.ts or 14) - 1)
		pf.LayoutOrder = 2
		if k[3] and not o.dis then
			for _, c in pf:GetChildren() do
				if c:IsA("TextLabel") then
					c.TextColor3 = k[3]
					UI.noStroke(c)
				end
			end
		end
	end
	if onClick and not o.dis then
		b.Activated:Connect(function()
			UI.pop(b)
			if not b:GetAttribute("quiet") then
				UI.click()
			end
			onClick()
		end)
	end
	return b
end

-- カード。o = { order, art = function(frame), artH, name, nameCol, foot = "文字" | {"coin", n}, badge, bcol, rc, tl, on, dim }
function UI.card(parent: Instance, o, onClick): TextButton
	local c = Instance.new("TextButton")
	c.Text = ""
	c.AutoButtonColor = false
	c.BorderSizePixel = 0
	c.BackgroundColor3 = Color3.new(1, 1, 1)
	c.LayoutOrder = o.order or 0
	c.Parent = parent
	UI.grad(c, if o.on then UI.C.cardOn else UI.C.card, if o.on then UI.C.cardOn2 else UI.C.card2)
	UI.corner(c, 6)
	-- レア度の色で太くふちどる（選択中は金色）
	UI.stroke(c, if o.on then UI.C.on elseif o.rc then o.rc else UI.C.edge, if o.on then 3 elseif o.rc then 2 else 1.5, if o.on or o.rc then 0 else 0.4)
	if o.rc then
		local rb = UI.frame({ BackgroundColor3 = o.rc, BackgroundTransparency = 0.75, Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromScale(0, 0), ZIndex = 0, Parent = c })
		UI.corner(rb, 6)
	end
	local artH = o.artH or 48
	local art = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, artH), Position = UDim2.fromOffset(0, 9), Parent = c })
	if o.art then
		o.art(art)
	end
	if o.dim then
		art.BackgroundTransparency = 1
		for _, d in art:GetDescendants() do
			if d:IsA("ImageLabel") then
				d.ImageColor3 = Color3.new(0, 0, 0)
				d.ImageTransparency = 0.45
			end
		end
	end
	local y = 9 + artH + 2
	if o.name then
		UI.text({ Text = o.name, TextSize = 11, TextColor3 = o.nameCol or UI.C.text, Size = UDim2.new(1, -6, 0, 14), Position = UDim2.fromOffset(3, y), TextTruncate = Enum.TextTruncate.AtEnd, Parent = c })
		y += 15
	end
	if o.foot then
		if type(o.foot) == "table" then
			UI.price(c, o.foot[1], o.foot[2], 11, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y) })
		else
			UI.text({ Text = o.foot, TextSize = 10, TextColor3 = UI.C.lav, Size = UDim2.new(1, -6, 0, 14), Position = UDim2.fromOffset(3, y), TextTruncate = Enum.TextTruncate.AtEnd, RichText = true, Parent = c })
		end
	end
	if o.tl then
		UI.text({ Text = o.tl, TextSize = 9, TextColor3 = UI.C.on, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 12), Position = UDim2.fromOffset(6, 8), ZIndex = 4, Parent = c })
	end
	if o.badge and o.badge ~= "" then
		UI.badge(c, o.badge, o.bcol)
	end
	if onClick then
		c.Activated:Connect(function()
			UI.click()
			onClick()
		end)
	end
	return c
end

-- タブ。list = { {key, 表示} }
function UI.tabs(parent: Instance, list, cur, onPick, y: number?)
	local f = UI.frame({ BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, y or 0), Parent = parent })
	local row = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = f })
	UI.hlist(row, 4)
	local pd = if #list > 9 then 7 else 12 -- タブが多いときは文字の左右をつめる（家具屋）
	for i, t in list do
		local on = t[1] == cur
		local b = Instance.new("TextButton")
		b.BorderSizePixel = 0
		b.AutoButtonColor = not on
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.Text = t[2]
		b.Font = UI.FONT
		b.TextSize = 13
		b.TextColor3 = if on then Color3.fromRGB(74, 42, 8) else UI.C.lav
		b.AutomaticSize = Enum.AutomaticSize.X
		b.Size = UDim2.new(0, 0, 1, -2)
		b.LayoutOrder = i
		b.Parent = row
		UI.pad(b, pd, 0)
		UI.corner(b, 5)
		UI.stroke(b, Color3.new(0, 0, 0), 2, 0.15)
		-- 選んでいるタブは黄色（色の帯は下の別フレームに。文字に色がうつらないように）
		-- 子は親の文字より上に描かれるので、ボタンの文字は消して（大きさを決めるためだけに使う）、色の帯の上にラベルを重ねる
		b.BackgroundTransparency = 1
		b.TextTransparency = 1
		local bg = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, pd * 2, 1, 0), Position = UDim2.fromOffset(-pd, 0), ZIndex = 1, Parent = b })
		UI.corner(bg, 5)
		local lb = Instance.new("TextLabel")
		lb.BackgroundTransparency = 1
		lb.Size = UDim2.fromScale(1, 1)
		lb.Text = t[2]
		lb.Font = UI.FONT
		lb.TextSize = 13
		lb.TextColor3 = b.TextColor3
		lb.ZIndex = 2
		lb.Parent = b
		if on then
			UI.grad(bg, Color3.fromRGB(255, 230, 120), Color3.fromRGB(240, 170, 40))
		else
			UI.grad(bg, UI.C.bar, UI.C.bar2)
		end
		b.Activated:Connect(function()
			UI.click()
			onPick(t[1])
		end)
	end
	return f
end

-- 切りかえスイッチ。list = { {key, 表示, 小さい字} }。cols を指定すると段に分ける
function UI.seg(parent: Instance, list, cur, onPick, cols: number?, order: number?)
	cols = cols or #list
	local rows = math.ceil(#list / cols)
	local small = false
	for _, t in list do
		if t[3] then
			small = true
		end
	end
	local rh = if small then 30 else 22
	local f = UI.frame({ BackgroundColor3 = UI.C.well, BackgroundTransparency = 0.35, Size = UDim2.new(1, 0, 0, rows * rh + (rows - 1) * 2 + 4), LayoutOrder = order or 0, Parent = parent })
	UI.corner(f, 8)
	UI.stroke(f, Color3.new(1, 1, 1), 1, 0.92)
	UI.pad(f, 2)
	local g = Instance.new("UIGridLayout")
	g.CellPadding = UDim2.fromOffset(2, 2)
	g.CellSize = UDim2.new(1 / cols, -math.ceil(2 * (cols - 1) / cols) - 1, 0, rh)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = f
	for i, t in list do
		local on = t[1] == cur
		local b = Instance.new("TextButton")
		b.BorderSizePixel = 0
		b.AutoButtonColor = false
		b.Font = UI.FONT
		b.TextSize = 12
		b.RichText = true
		b.Text = t[2] .. (if t[3] then "\n<font size=\"9\">" .. t[3] .. "</font>" else "")
		b.TextColor3 = if on then Color3.fromRGB(74, 42, 8) else UI.C.lav
		b.BackgroundTransparency = if on then 0 else 1
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.LayoutOrder = i
		b.Parent = f
		UI.corner(b, 6)
		if on then
			UI.grad(b, BK.gold[1], BK.gold[2])
		end
		b.Activated:Connect(function()
			onPick(t[1])
		end)
	end
	return f
end

-- 小さな見出し
function UI.lhd(parent: Instance, txt: string, y: number?, order: number?)
	return UI.text({ Text = txt, TextSize = 11, TextColor3 = UI.C.mute, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, y or 0), LayoutOrder = order or 0, Parent = parent })
end

-- 色つきの小さな札（クラス名・属性など）
function UI.chip(parent: Instance, txt: string, col: Color3, order: number?)
	local t = UI.text({ Text = txt, TextSize = 10, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 16), BackgroundTransparency = 0.55, BackgroundColor3 = col, LayoutOrder = order or 0, Parent = parent })
	UI.corner(t, 8)
	UI.pad(t, 7, 0)
	return t
end

return UI
