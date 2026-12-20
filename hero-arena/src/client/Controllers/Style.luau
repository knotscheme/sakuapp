--!strict
-- UI の 見た目（アメコミ風：こい むらさき ＋ 黒い ふち）を まとめた 道具
local Style = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
Style.rgb = rgb

Style.INK = rgb(20, 12, 30)
Style.PURPLE = rgb(120, 50, 200)
Style.GREEN = rgb(110, 230, 70)
Style.RED = rgb(230, 50, 60)
Style.YELLOW = rgb(255, 230, 90)
Style.PANEL = rgb(35, 18, 60)
Style.ROW = rgb(25, 14, 40)
Style.GREY = rgb(90, 90, 110)
Style.JP = Enum.Font.GothamBlack
Style.JP2 = Enum.Font.GothamBold
Style.EN = Enum.Font.Bangers

function Style.new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end
local new = Style.new

function Style.corner(p: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

function Style.stroke(p: Instance, t: number, c: Color3?): UIStroke
	return new("UIStroke", { Thickness = t, Color = c or Style.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
end

function Style.label(parent: Instance, props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = Style.JP,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Style.INK,
	}
	for k, v in props do
		base[k] = v
	end
	return new("TextLabel", base, parent)
end

function Style.image(parent: Instance, img: string, props: { [string]: any }): ImageLabel
	local base = { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit }
	for k, v in props do
		base[k] = v
	end
	return new("ImageLabel", base, parent)
end

function Style.button(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color,
		Font = Style.JP,
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		TextStrokeTransparency = 0,
		TextStrokeColor3 = Style.INK,
		AutoButtonColor = true,
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	Style.corner(b, 12)
	Style.stroke(b, 3)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b)
	return b
end

-- 画面の 大きさに あわせて ちぢめる（スマホの 横画面は 高さが 400 くらい）
function Style.autoScale(obj: Instance, base: number, lo: number, hi: number): UIScale
	local sc = new("UIScale", {}, obj)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		sc.Scale = math.clamp(math.min(vp.Y / base, vp.X / (base * 1.9)), lo, hi)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return sc
end

-- まんなかの ウィンドウ（タイトル・とじるボタンつき）。中身を 入れる Frame を かえす
function Style.window(parent: Instance, title: string, w: number, h: number): (Frame, Frame, TextButton)
	local win = new("Frame", { Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 40 }, parent)
	Style.corner(win, 18)
	Style.stroke(win, 4)
	Style.autoScale(win, h + 90, 0.45, 1.1)
	local head = new("Frame", { Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Style.PURPLE, ZIndex = 41 }, win)
	Style.corner(head, 18)
	Style.label(head, { Size = UDim2.new(1, -80, 1, -12), Position = UDim2.fromOffset(16, 6), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 42, Name = "Title" })
	local close = Style.button(head, "✕", Style.RED, { Size = UDim2.fromOffset(44, 40), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), ZIndex = 43 })
	close.Activated:Connect(function()
		win.Visible = false
	end)
	local body = new("Frame", { Size = UDim2.new(1, -24, 1, -66), Position = UDim2.fromOffset(12, 58), BackgroundTransparency = 1, ZIndex = 41 }, win)
	return win, body, close
end

return Style
