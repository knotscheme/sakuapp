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

return UI
