--!strict
-- UI の 見た目（アメコミ風：こい むらさき ＋ 黒い ふち）を まとめた 道具
local Style = {}
local Art = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Art"))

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

-- おなじ 種類の 文は 大きさを そろえる（ながい 文だけ 小さく なる）
function Style.cap(l: Instance, max: number)
	new("UITextSizeConstraint", { MaxTextSize = max, MinTextSize = 8 }, l)
end

function Style.image(parent: Instance, img: string, props: { [string]: any }): ImageLabel
	local base = { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Fit }
	for k, v in props do
		base[k] = v
	end
	return new("ImageLabel", base, parent)
end

-- 色 → ボタンの 台の 画像（いちばん 近い 色を えらぶ）
local PLATES = {
	{ c = Color3.fromRGB(110, 230, 70), img = Art.UI.btn.green },
	{ c = Color3.fromRGB(120, 50, 200), img = Art.UI.btn.purple },
	{ c = Color3.fromRGB(230, 50, 60), img = Art.UI.btn.red },
	{ c = Color3.fromRGB(255, 230, 90), img = Art.UI.btn.yellow },
	{ c = Color3.fromRGB(40, 190, 240), img = Art.UI.btn.blue },
	{ c = Color3.fromRGB(90, 90, 110), img = Art.UI.btn.grey },
}
function Style.plateFor(c: Color3): string
	local best, bd = PLATES[1].img, math.huge
	local h, s, v = c:ToHSV()
	for _, p in PLATES do
		local h2, s2, v2 = p.c:ToHSV()
		local dh = math.min(math.abs(h - h2), 1 - math.abs(h - h2))
		-- くすんだ 色は グレーへ
		local d = dh * 3 * math.min(s, s2) + math.abs(s - s2) * 1.2 + math.abs(v - v2) * 0.6
		if d < bd then
			best, bd = p.img, d
		end
	end
	return best
end

-- アメコミ調の ボタン。ふつうの TextButton として あつかえる（Text・BackgroundColor3 を あとから かえても OK）
function Style.button(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextButton
	local b = new("TextButton", {
		BackgroundColor3 = color,
		BackgroundTransparency = 1,
		Font = Style.JP,
		Text = text,
		TextTransparency = 1,
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
		AutoButtonColor = false,
	}, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	local z = b.ZIndex
	local plate = new("ImageLabel", {
		Name = "Plate",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 10, 1, 8),
		Position = UDim2.fromOffset(-5, -3),
		Image = Style.plateFor(b.BackgroundColor3),
		ScaleType = Enum.ScaleType.Stretch,
		ZIndex = z,
	}, b)
	local t = new("TextLabel", {
		Name = "Txt",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -16, 1, -12),
		Position = UDim2.fromOffset(8, 5),
		Font = b.Font,
		Text = b.Text,
		TextColor3 = b.TextColor3,
		TextScaled = true,
		ZIndex = z,
	}, b)
	new("UIStroke", { Thickness = 2.5, Color = Style.INK }, t)
	new("UITextSizeConstraint", { MaxTextSize = 30 }, t)
	b:GetPropertyChangedSignal("Text"):Connect(function()
		t.Text = b.Text
	end)
	b:GetPropertyChangedSignal("TextColor3"):Connect(function()
		t.TextColor3 = b.TextColor3
	end)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		plate.Image = Style.plateFor(b.BackgroundColor3)
	end)
	b:GetPropertyChangedSignal("ZIndex"):Connect(function()
		plate.ZIndex = b.ZIndex
		t.ZIndex = b.ZIndex
	end)
	-- おすと ぐっと へこむ
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function()
		sc.Scale = 0.92
	end)
	b.MouseButton1Up:Connect(function()
		sc.Scale = 1
	end)
	b.MouseLeave:Connect(function()
		sc.Scale = 1
	end)
	-- マウスを のせると 少し 大きく（タッチでは なし）
	if game:GetService("UserInputService").MouseEnabled then
		b.MouseEnter:Connect(function()
			sc.Scale = 1.04
		end)
	end
	return b
end

-- 文字の 左に 小さな アイコン（絵文字の かわり）。img が nil なら けす
function Style.icon(obj: GuiObject, img: string?): ImageLabel?
	local ic = obj:FindFirstChild("Ic") :: ImageLabel?
	local txt = obj:FindFirstChild("Txt") :: GuiObject?
	local target = txt or obj
	local pad = target:FindFirstChild("IcPad") :: UIPadding?
	if not img or img == "" then
		if ic then
			ic.Visible = false
		end
		if pad then
			pad.PaddingLeft = UDim.new(0, 0)
		end
		return nil
	end
	if not ic then
		ic = new("ImageLabel", {
			Name = "Ic",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, txt and 8 or 0, 0.5, 0),
			Size = UDim2.fromScale(1, txt and 0.78 or 1),
			ZIndex = obj.ZIndex,
		}, obj)
		new("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height }, ic)
		pad = new("UIPadding", { Name = "IcPad" }, target) :: UIPadding
		local function fit()
			local h = obj.AbsoluteSize.Y * (txt and 0.78 or 1)
			if pad and ic and ic.Visible then
				local w = math.floor(h + 4)
				pad.PaddingLeft = UDim.new(0, w)
				-- ふつうの ラベル（Txt なし）は すきま（UIPadding）が アイコンも おしてしまうので、そのぶん 左へ もどす
				if not txt then
					ic.Position = UDim2.new(0, -w, 0.5, 0)
				end
			end
		end
		obj:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		ic:GetPropertyChangedSignal("Visible"):Connect(fit)
		obj:GetPropertyChangedSignal("ZIndex"):Connect(function()
			if ic then
				ic.ZIndex = obj.ZIndex
			end
		end)
		task.defer(fit)
	end
	local i = ic :: ImageLabel
	i.Image = img
	i.Visible = true
	if pad then
		pad.PaddingLeft = UDim.new(0, math.floor(obj.AbsoluteSize.Y * (txt and 0.78 or 1) + 4))
	end
	return i
end

-- 小さい 丸ボタン（✕ など）
function Style.roundButton(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextButton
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
	Style.corner(b, 10)
	Style.stroke(b, 3)
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	return b
end

-- 画面の 大きさに あわせて ちぢめる（スマホの 横画面は 高さが 400 くらい）
function Style.autoScale(obj: Instance, base: number, lo: number, hi: number): UIScale
	local sc = new("UIScale", {}, obj)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local v = math.clamp(math.min(vp.Y / base, vp.X / (base * 1.9)), lo, hi)
		sc:SetAttribute("Base", v)
		sc.Scale = v
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
	return sc
end

-- 網点の 背景を はる
function Style.panelBg(f: GuiObject, z: number?)
	local bg = new("ImageLabel", {
		Name = "Bg",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Image = Art.UI.bg,
		ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(260, 260),
		ZIndex = z or f.ZIndex,
	}, f)
	Style.corner(bg, 14)
	return bg
end

-- まんなかの ウィンドウ（見出し帯・とじるボタンつき）。中身を 入れる Frame を かえす
-- ％の 数字の きせかえを 文字に つける（HUD・ヒットの 数字・ショップの 見本）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local function seqOf(cols: { Color3 }, shift: number): ColorSequence
	if #cols == 1 then
		return ColorSequence.new(cols[1])
	end
	local kps = {}
	for i = 0, 6 do
		local u = i / 6
		local x = ((u + shift) % 1) * (#cols - 1)
		local a = math.floor(x)
		local b = math.min(#cols, a + 2)
		table.insert(kps, ColorSequenceKeypoint.new(u, cols[a + 1]:Lerp(cols[b], x - a)))
	end
	return ColorSequence.new(kps)
end
function Style.number(lbl: TextLabel, skinId: string?, pct: number)
	local n = CosmeticConfig.number(skinId) or CosmeticConfig.number("classic")
	if not n then
		return
	end
	local ok, font = pcall(function()
		return (Enum.Font :: any)[n.Font]
	end)
	lbl.Font = ok and font or Style.EN
	local st = lbl:FindFirstChildOfClass("UIStroke")
	if not st then
		st = new("UIStroke", {}, lbl)
	end
	local stroke = st :: UIStroke
	stroke.Thickness = n.Thick
	local g = lbl:FindFirstChild("NumGrad") :: UIGradient?
	local t = os.clock()
	-- 100% を こえたら ふちが 赤く なる（あぶない しるしは どの きせかえでも のこす）
	local danger = math.clamp((pct - 100) / 60, 0, 1)
	stroke.Color = n.Stroke:Lerp(rgb(230, 30, 40), danger * 0.85)
	stroke.Transparency = 0
	if n.Heat then
		lbl.TextColor3 = GameConfig.pctColor(pct)
		if g then
			g.Enabled = false
		end
		return
	end
	lbl.TextColor3 = Color3.new(1, 1, 1)
	if not g then
		g = new("UIGradient", { Name = "NumGrad", Rotation = 90 }, lbl)
	end
	local gg = g :: UIGradient
	gg.Enabled = true
	gg.Rotation = 90
	gg.Offset = Vector2.zero
	if n.Anim == "rainbow" then
		gg.Rotation = 0
		gg.Color = seqOf(n.Colors, (t * 0.5) % 1)
	else
		gg.Color = seqOf(n.Colors, 0)
		if n.Anim == "flicker" then
			-- ほのおが ゆらぐ：色の 上下と ふちの 赤〜オレンジが ちらちら
			gg.Offset = Vector2.new(0, math.sin(t * 17) * 0.12 + math.sin(t * 7) * 0.08)
			local k = math.clamp(0.5 + math.sin(t * 13) * 0.3 + math.sin(t * 29) * 0.2, 0, 1)
			stroke.Color = n.Stroke:Lerp(rgb(255, 120, 20), k * 0.75):Lerp(rgb(230, 30, 40), danger * 0.6)
		elseif n.Anim == "pulse" then
			stroke.Transparency = 0.25 + math.sin(t * 4) * 0.25
		end
	end
end

function Style.window(parent: Instance, title: string, w: number, h: number, icon: string?): (Frame, Frame, TextButton)
	local win = new("Frame", { Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), BackgroundColor3 = Style.PANEL, Visible = false, ZIndex = 40 }, parent)
	Style.corner(win, 14)
	Style.stroke(win, 5)
	Style.autoScale(win, h + 110, 0.45, 1.1)
	Style.panelBg(win, 40)
	-- 黒い かげ
	local sh = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = Style.INK, BackgroundTransparency = 0.2, ZIndex = 39 }, win)
	Style.corner(sh, 14)
	-- 見出し帯（ななめの リボン）
	local head = new("ImageLabel", { Name = "Head", BackgroundTransparency = 1, Image = Art.UI.header, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.new(1, 40, 0, 74), Position = UDim2.fromOffset(-30, -30), ZIndex = 42 }, win)
	Style.label(head, {
		Name = "Title",
		Size = UDim2.new(1, -170, 0, 40),
		Position = UDim2.fromOffset(84, 12),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 1,
		ZIndex = 43,
	})
	local tl = head:FindFirstChild("Title") :: TextLabel
	if icon then
		new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = icon, Size = UDim2.fromOffset(58, 58), Position = UDim2.fromOffset(18, 4), ZIndex = 43 }, head)
	end
	new("UIStroke", { Thickness = 3, Color = Style.INK }, tl)
	local close = Style.roundButton(win, "X", Style.RED, { Size = UDim2.fromOffset(46, 42), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 14, 0, -18), ZIndex = 44 })
	close.Activated:Connect(function()
		win.Visible = false
	end)
	local body = new("Frame", { Size = UDim2.new(1, -28, 1, -70), Position = UDim2.fromOffset(14, 58), BackgroundTransparency = 1, ZIndex = 41 }, win)
	-- ひらく ときに ポンと 出る
	local sc = win:FindFirstChildOfClass("UIScale")
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible and sc then
			local base = sc:GetAttribute("Base") or sc.Scale
			sc.Scale = base * 0.85
			game:GetService("TweenService"):Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = base }):Play()
		end
	end)
	return win, body, close
end

-- まどの 色：こい 紫は そのまま、うちがわの 細い ふちと 見出しの 下の かすかな 光だけ
function Style.accent(win: Frame, col: Color3)
	local glow = new("Frame", { Name = "Glow", Size = UDim2.new(1, -8, 0, 120), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = col, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 40 }, win)
	Style.corner(glow, 11)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	local rim = new("Frame", { Name = "Rim", Size = UDim2.new(1, -8, 1, -8), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1, ZIndex = 40 }, win)
	Style.corner(rim, 11)
	Style.stroke(rim, 1.5, col:Lerp(Style.PANEL, 0.3))
end

return Style
