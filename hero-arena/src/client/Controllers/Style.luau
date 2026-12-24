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

-- 画面の はし（カメラの 切り欠きの ところ）まで とどかせる。ScreenGui は ClipToDeviceSafeArea = false に する
local EDGE = 140
-- 左右へ ひろげる（中に ならべた ものが ない 絵・黒い 帯に）
function Style.wide(f: GuiObject): any
	local a = f.AnchorPoint.X
	f.Size += UDim2.fromOffset(EDGE * 2, 0)
	f.Position += UDim2.fromOffset((a * 2 - 1) * EDGE, 0)
	return f
end
-- 左右に 同じ 色の 板を たす（中に ならべた ものが ある とき）
function Style.bleed(f: GuiObject)
	for i = 0, 1 do
		local s = new("Frame", { Name = "Edge", Size = UDim2.new(0, EDGE, 1, 0), AnchorPoint = Vector2.new(1 - i, 0), Position = UDim2.fromScale(i, 0), BorderSizePixel = 0, ZIndex = f.ZIndex }, f)
		local function sync()
			s.BackgroundColor3, s.BackgroundTransparency = f.BackgroundColor3, f.BackgroundTransparency
		end
		f:GetPropertyChangedSignal("BackgroundColor3"):Connect(sync)
		f:GetPropertyChangedSignal("BackgroundTransparency"):Connect(sync)
		sync()
	end
end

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

-- おすと へこむ
local function press(b: GuiButton)
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function()
		sc.Scale = 0.9
	end)
	b.MouseButton1Up:Connect(function()
		sc.Scale = 1
	end)
	b.MouseLeave:Connect(function()
		sc.Scale = 1
	end)
end

-- 絵だけの ボタン（バツ・スマホなど）
-- back … 絵が まだ 出て いない ときの かわり { 色, 文字 }（ボタンが 消えて おせなく ならない ように）
function Style.artButton(parent: Instance, img: string, props: { [string]: any }, back: { any }?): TextButton
	local b = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false }, parent)
	for k, v in props do
		(b :: any)[k] = v
	end
	local pic = new("ImageLabel", { Name = "Pic", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = img, ScaleType = Enum.ScaleType.Fit, ZIndex = b.ZIndex }, b)
	press(b)
	if back then
		task.delay(1.5, function()
			local f: Frame? = nil
			while b.Parent and not pic.IsLoaded do
				if not f then
					f = new("Frame", { Name = "Back", Size = UDim2.fromScale(0.9, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = back[1], ZIndex = b.ZIndex - 1 }, b)
					Style.corner(f :: any, 10)
					Style.stroke(f :: any, 3)
					if back[2] then
						Style.label(f :: any, { Size = UDim2.fromScale(1, 1), Text = back[2], TextScaled = true })
					end
				end
				task.wait(0.5)
			end
			if f then
				f:Destroy()
			end
		end)
	end
	return b
end
function Style.closeButton(parent: Instance, props: { [string]: any }): TextButton
	return Style.artButton(parent, Art.UI.part.close, props, { Style.RED, "×" })
end

-- 1まいの 絵を 角・辺・まん中に 切って はる（角は つぶれず、辺だけ のびる）
--  cut … 絵の 角の 大きさ（px） ／ edge … 画面での 角の 大きさ ／ out … 外へ はみだす ぶん
local function nine(f: GuiObject, name: string, img: string, w: number, h: number, cut: number, edge: number, out: number, z: number, center: boolean): Frame
	local r = new("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, out * 2, 1, out * 2), Position = UDim2.fromOffset(-out, -out), ZIndex = z }, f)
	local px = { { 0, cut }, { cut, w - cut * 2 }, { w - cut, cut } }
	local py = { { 0, cut }, { cut, h - cut * 2 }, { h - cut, cut } }
	-- { いち Scale, いち Offset, 大きさ Scale, 大きさ Offset }
	local at = { { 0, 0, 0, edge }, { 0, edge, 1, -edge * 2 }, { 1, -edge, 0, edge } }
	for i = 1, 3 do
		for k = 1, 3 do
			if center or i ~= 2 or k ~= 2 then
				local x, y = at[i], at[k]
				new("ImageLabel", {
					BackgroundTransparency = 1,
					Image = img,
					ImageRectOffset = Vector2.new(px[i][1], py[k][1]),
					ImageRectSize = Vector2.new(px[i][2], py[k][2]),
					Position = UDim2.new(x[1], x[2], y[1], y[2]),
					Size = UDim2.new(x[3], x[4], y[3], y[4]),
					ScaleType = Enum.ScaleType.Stretch,
					ZIndex = z,
				}, r)
			end
		end
	end
	return r
end

-- 中の 箱（鉄の わく）。corner・stroke の かわりに つかう
function Style.box(f: GuiObject)
	f.BackgroundTransparency = 1
	nine(f, "BoxArt", Art.UI.part.box, 389, 390, 60, 26, 3, f.ZIndex - 1, true)
end

-- えらんでいる しるし（金の わく）。はじめて えらんだ ときに つくる
function Style.mark(f: GuiObject, on: boolean, edge: number?, out: number?)
	local m = f:FindFirstChild("SelFrame") :: Frame?
	if on and not m then
		m = nine(f, "SelFrame", Art.UI.part.select, 448, 450, 125, edge or 44, out or 9, f.ZIndex + 6, false)
	end
	if m then
		m.Visible = on
	end
end

-- 横長の 絵を 左の はし・まん中・右の はしに 切って はる。h … 画面での 高さ
local function three(parent: Instance, img: string, w: number, ih: number, cut: number, h: number, z: number): Frame
	local r = new("Frame", { Name = "Pic", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, parent)
	local c = cut / ih * h
	for _, v in {
		{ 0, cut, UDim2.new(), UDim2.new(0, c, 1, 0) },
		{ cut, w - cut * 2, UDim2.fromOffset(c, 0), UDim2.new(1, -c * 2, 1, 0) },
		{ w - cut, cut, UDim2.new(1, -c, 0, 0), UDim2.new(0, c, 1, 0) },
	} do
		new("ImageLabel", { BackgroundTransparency = 1, Image = img, ImageRectOffset = Vector2.new(v[1], 0), ImageRectSize = Vector2.new(v[2], ih), Position = v[3], Size = v[4], ScaleType = Enum.ScaleType.Stretch, ZIndex = z }, r)
	end
	return r
end

-- ゲージ：back を 鉄の わくに して、fills（うしろから じゅんに）を 中に 入れる
-- fills は いままで どおり Size.X.Scale と BackgroundColor3 を かえれば うごく
function Style.gauge(back: GuiObject, h: number, fills: { Frame })
	back.BackgroundTransparency = 1
	three(back, Art.UI.part.bar, 576, 95, 66, h, back.ZIndex)
	local inner = new("Frame", { Name = "Inner", BackgroundTransparency = 1, Position = UDim2.fromOffset(h * 0.353, h * 0.247), Size = UDim2.new(1, -h * 0.69, 0, h * 0.484), ZIndex = back.ZIndex + 1 }, back)
	for i, f in fills do
		f.BackgroundTransparency = 1
		f.ClipsDescendants = true
		f.ZIndex = back.ZIndex + i
		f.Parent = inner
		local pic = three(f, Art.UI.part.barfill, 561, 66, 38, h * 0.484, f.ZIndex)
		local function size()
			pic.Size = UDim2.fromScale(1 / math.max(f.Size.X.Scale, 0.001), 1)
			pic.Visible = f.Size.X.Scale > 0.001
		end
		local function tint()
			for _, im in pic:GetChildren() do
				(im :: ImageLabel).ImageColor3 = f.BackgroundColor3
			end
		end
		f:GetPropertyChangedSignal("Size"):Connect(size)
		f:GetPropertyChangedSignal("BackgroundColor3"):Connect(tint)
		size()
		tint()
	end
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
	-- 見出しの 帯（上に 30 はみ出す）が Roblox の メニューの 下から 始まる 大きさ・場所に
	local fitS = new("UIScale", {}, win)
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local top = math.max(game:GetService("GuiService").TopbarInset.Max.Y, 58)
		local sc = math.clamp(math.min(vp.Y / (h + 110), vp.X / ((h + 110) * 1.9), (vp.Y - top - 6) / (h + 38)), 0.4, 1.1)
		fitS:SetAttribute("Base", sc)
		fitS.Scale = sc
		win.Position = UDim2.new(0.5, 0, 0, math.max(vp.Y * 0.54, top + (h / 2 + 30) * sc))
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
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
	local close = Style.closeButton(win, { Name = "Close", Size = UDim2.fromOffset(62, 62), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 2), ZIndex = 44 })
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
