--!strict
-- ガチャ（ミュータント・ラボ／時と鬼の門）の 画面と 演出（見た目だけ。結果は サーバーが きめる）
--  * 画面は 16:9 の わくに おさめて、どの 端末でも おなじ 見え方
--  * 背景の 培養ポッドの 中に「あなたが 変異した すがた」を うかべる
--  * 演出は 本当の 結果に あわせて 色が 上がる（当たりそうに 見せて はずす ことは しない）
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Lang = require(Shared:WaitForChild("Lang"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Style = require(script.Parent:WaitForChild("Style"))
local ArtLoad = require(script.Parent:WaitForChild("ArtLoad"))

local player = Players.LocalPlayer
local rgb, new, corner, stroke, label, image = Style.rgb, Style.new, Style.corner, Style.stroke, Style.label, Style.image
local INK, YELLOW = Style.INK, Style.YELLOW
local JP, JP2, EN = Style.JP, Style.JP2, Style.EN

local GOLD = rgb(255, 205, 60)
local LIME = rgb(120, 255, 110)

-- ガチャごとの 見た目：背景・色・ポッドの いち・おちる カプセルの 絵
local LOOK: { [string]: any } = {
	lab = { tab = Art.UI.gacha.lab, bg = Art.Gacha.bg, col = LIME, pod = { 0.415, 0.2, 0.17, 0.56 }, cap = Art.Stamp.dna or Art.UI.ic.dna, line = "未確認の変異体を検知！" },
	rift = { tab = Art.UI.gacha.rift, bg = Art.Gacha.bg2, col = rgb(90, 225, 255), pod = { 0.437, 0.27, 0.126, 0.42 }, cap = Art.UI.ic.r_gear, line = "時と鬼の門が開く！" },
}

local GachaUI = {}
GachaUI.__index = GachaUI

local function tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

local function sc(x: number, y: number, w: number, h: number): (UDim2, UDim2)
	return UDim2.fromScale(x, y), UDim2.fromScale(w, h)
end

local function box(parent: Instance, x: number, y: number, w: number, h: number, props: { [string]: any }?): Frame
	local p, s = sc(x, y, w, h)
	local f = new("Frame", { Position = p, Size = s, BackgroundTransparency = 1 }, parent)
	for k, v in props or {} do
		(f :: any)[k] = v
	end
	return f
end

local function txt(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local t = label(parent, { Size = UDim2.fromScale(1, 1), Text = text, TextStrokeTransparency = 1 })
	for k, v in props do
		if k ~= "Stroke" and k ~= "StrokeT" and k ~= "StrokeC" then
			(t :: any)[k] = v
		end
	end
	if props.Stroke ~= false then
		new("UIStroke", { Thickness = props.StrokeT or 2.5, Color = props.StrokeC or INK }, t)
	end
	return t
end

-- アイテムの 絵
function GachaUI.iconOf(it: any): string
	if it.Kind == "aura" and Art.Aura[it.Ref] then
		return Art.Aura[it.Ref]
	end
	if it.Kind == "job" then
		return Art.Char[it.Ref] or Art.Type[it.Ref] or Art.UI.ic.star
	end
	if it.Icon == "coins" then
		return Art.Stamp.coin or Art.UI.ic.coins
	end
	return Art.UI.ic[it.Icon or "star"] or Art.UI.ic.star
end

local function stars(n: number): string
	return string.rep("★", n)
end

-- じぶんの アバターを ミュータントに して コピー（ViewportFrame・ポッド用）
function GachaUI.avatar(jobId: string, keepOrbit: boolean?): Model?
	local char = player.Character
	if not char then
		return nil
	end
	local ok, m = pcall(function()
		local was = char.Archivable
		char.Archivable = true
		local cl = char:Clone()
		char.Archivable = was
		return cl
	end)
	if not ok or not m then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Sound") or d:IsA("Trail") or d:IsA("Fire") then
			d:Destroy()
		elseif d:IsA("Model") and (d.Name == "HA_Gear") then
			d:Destroy()
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	pcall(Mutation.apply, m, jobId)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Anchored = not (keepOrbit and d.Name == "HA_Orbit")
		end
	end
	m.PrimaryPart = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not m.PrimaryPart then
		m:Destroy()
		return nil
	end
	return m
end

-- ViewportFrame に アバターを おいて まわす
local function viewport(parent: Instance, props: { [string]: any }): (ViewportFrame, Camera)
	local vp = new("ViewportFrame", { BackgroundTransparency = 1, Ambient = rgb(170, 170, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.3, -1, -0.7) }, parent)
	for k, v in props do
		(vp :: any)[k] = v
	end
	local cam = new("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	return vp, cam
end

-- 体の 高さ（頭の てっぺん〜足の うら）。角・トゲ・羽は 入れない＝どの キャラも おなじ 大きさに うつる
local FEET = { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" }
function GachaUI.bodySpan(m: Model): (number, number)
	local root = m.PrimaryPart :: BasePart
	local head = m:FindFirstChild("Head") :: BasePart?
	local top = head and head.Position.Y + head.Size.Y / 2 - root.Position.Y or 2.2
	local low = 0
	for _, n in FEET do
		local p = m:FindFirstChild(n) :: BasePart?
		if p then
			low = math.min(low, p.Position.Y - p.Size.Y / 2 - root.Position.Y)
		end
	end
	return math.clamp(top, 1.6, 3.6), low < -0.5 and math.clamp(low, -4.2, -2.2) or -3
end

-- part … 体の 高さが 枠の 高さの どれだけか
local function placeAvatar(vp: ViewportFrame, cam: Camera, jobId: string, part: number): Model?
	for _, c in vp:GetChildren() do
		if c:IsA("Model") then
			c:Destroy()
		end
	end
	local m = GachaUI.avatar(jobId)
	if not m then
		return nil
	end
	m:PivotTo(CFrame.Angles(0, math.rad(180), 0))
	local top, low = GachaUI.bodySpan(m)
	local mid = (top + low) / 2
	local dist = (top - low) / part / (2 * math.tan(math.rad(cam.FieldOfView / 2)))
	cam.CFrame = CFrame.lookAt(Vector3.new(0, mid, dist), Vector3.new(0, mid, 0))
	-- WorldModel の 中に 入れると、重ね着の 服も 体の いちに あわせて 描かれる
	m.Parent = new("WorldModel", {}, vp)
	return m
end

function GachaUI.new(ui: any)
	local self = setmetatable({}, GachaUI)
	self.ui = ui
	self.ctx = ui.ctx
	self.pick = 1
	self.banner = GachaConfig.Banners[1]
	self.look = LOOK.lab
	self.busy = false
	self.gui = new("ScreenGui", { Name = "GachaUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true }, player:WaitForChild("PlayerGui"))
	pcall(function()
		(self.gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	self:_buildMain()
	self:_buildShow()
	self:_buildSub()
	self:_buildNews()
	RunService.RenderStepped:Connect(function()
		self:_step()
	end)
	return self
end

----------------------------------------------------------------- メイン画面
function GachaUI:_buildMain()
	local root = new("Frame", { Name = "Main", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 6, 16), Visible = false, ZIndex = 1 }, self.gui)
	self.root = root
	-- うしろの ぼかし（16:9 より 広い 画面の すきまを うめる）
	self.bgWide = image(root, Art.Gacha.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.6, ImageColor3 = rgb(120, 110, 150) })
	local stage = new("Frame", { Name = "Stage", Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, root)
	new("UIAspectRatioConstraint", { AspectRatio = 16 / 9, AspectType = Enum.AspectType.FitWithinMaxSize }, stage)
	self.stage = stage
	self.bg = image(stage, Art.Gacha.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch })
	-- 16:9 より 広い 画面：はしを とかして、うしろの 絵との つぎ目を 見せない
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0), NumberSequenceKeypoint.new(0.9, 0), NumberSequenceKeypoint.new(1, 1) }) }, self.bg)
	-- 左右を すこし くらく（文字が 読みやすく）
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0 }, stage)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.4), NumberSequenceKeypoint.new(0.32, 0.85), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(0.62, 0.85), NumberSequenceKeypoint.new(0.9, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, shade)

	-- ポッドの 中の「あなたの すがた」
	local podVp, podCam = viewport(stage, { Position = UDim2.fromScale(0.37, 0.23), Size = UDim2.fromScale(0.26, 0.5), ImageTransparency = 0.08, Ambient = rgb(150, 255, 170), ZIndex = 2 }) -- イラストより 手前（かくれない）
	self.podVp, self.podCam = podVp, podCam
	local podCap = box(stage, 0.42, 0.88, 0.2, 0.05)
	self.podCap = txt(podCap, "", { Font = JP, TextColor3 = LIME })

	-- 上：タイトル・コイン・とじる
	local tbox = box(stage, 0.39, 0.03, 0.22, 0.09, { ZIndex = 3 })
	self.title = txt(tbox, "MUTANT LAB", { Font = EN, TextColor3 = LIME, StrokeT = 4, Rotation = -2 })
	local cb = box(stage, 0.62, 0.035, 0.2, 0.075, { BackgroundTransparency = 0.25, BackgroundColor3 = INK })
	corner(cb, 12)
	stroke(cb, 3, GOLD)
	image(cb, Art.Icon.coin, { Size = UDim2.fromScale(0.3, 1.25), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(-0.08, 0.5), ScaleType = Enum.ScaleType.Fit })
	local ct = box(cb, 0.24, 0.08, 0.72, 0.84)
	self.coinText = txt(ct, "0", { Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left })
	local close = Style.closeButton(stage, { Position = UDim2.fromScale(0.89, 0.005), Size = UDim2.fromScale(0.095, 0.15) })
	close.Activated:Connect(function()
		self:close()
	end)

	-- 左：ピックアップ（大きな イラスト）
	local rays = box(stage, -0.3, 0.0, 0.76, 1, { ClipsDescendants = true })
	self.rays = new("Frame", { Size = UDim2.fromScale(1.095, 1.6 * 16 / 9 * 0.52 / 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.658, 0.5), BackgroundTransparency = 1 }, rays)
	for i = 0, 11 do
		local r = new("Frame", { Size = UDim2.new(0.06, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * 15, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, self.rays)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	self.pickImg = image(stage, "", { Position = UDim2.fromScale(-0.05, 0.015), Size = UDim2.fromScale(0.5, 0.89), ScaleType = Enum.ScaleType.Fit })
	-- 名前の 帯
	local plate = box(stage, 0.02, 0.81, 0.35, 0.155, { BackgroundColor3 = INK, BackgroundTransparency = 0.15, Rotation = -2 })
	corner(plate, 12)
	stroke(plate, 4, GOLD)
	local p1 = box(plate, 0.04, 0.04, 0.92, 0.3)
	self.pickRate = txt(p1, "", { Font = JP, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left })
	local p2 = box(plate, 0.04, 0.3, 0.92, 0.42)
	self.pickName = txt(p2, "", { Font = EN, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, StrokeT = 3 })
	local p3 = box(plate, 0.04, 0.72, 0.92, 0.24)
	self.pickDesc = txt(p3, "", { Font = JP2, TextColor3 = rgb(220, 210, 240), TextXAlignment = Enum.TextXAlignment.Left, StrokeT = 1.5 })
	-- ガチャの しゅるい：左はしに 絵つきの バナーを たてに（上の 角は Roblox の メニューが あるので あける）
	self.bannerTabs = {}
	for i, bn in GachaConfig.Banners do
		local L = LOOK[bn.Id]
		local b = Style.artButton(stage, L.tab, { Name = "Banner_" .. bn.Id, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.004, 0.225 + (i - 1) * 0.135), Size = UDim2.fromScale(0.19, 0.1255), ZIndex = 4 }, { rgb(35, 30, 50) })
		local tb = box(b, 0.575, 0.12, 0.4, 0.74, { ZIndex = 5 })
		local t = txt(tb, bn.Tab, { Font = JP, ZIndex = 6, StrokeT = 2 })
		-- 「ミュータント」が とちゅうで おれない 大きさ まで
		local lim = new("UITextSizeConstraint", { MaxTextSize = 20 }, t)
		local function fit()
			lim.MaxTextSize = math.max(7, math.floor(tb.AbsoluteSize.X / 6.8))
		end
		tb:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:setBanner(bn.Id)
		end)
		self.bannerTabs[bn.Id] = { btn = b, text = t }
	end
	-- ★5 の きりかえ（名前の 帯の 右上）
	self.pickTabs = {}
	for i, id in self.banner.Pickup do
		local it = GachaConfig.get(id)
		local b = new("ImageButton", { Position = UDim2.fromScale(0.262 + (i - 1) * 0.062, 0.742), Size = UDim2.fromScale(0.058, 0.103), BackgroundColor3 = INK, AutoButtonColor = true, Image = it and Art.Type[it.Ref] or "", ZIndex = 4 }, stage)
		corner(b, 40)
		local st = stroke(b, 3, Color3.new(1, 1, 1))
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:setPick(i)
			self.pickAt = os.clock()
		end)
		self.pickTabs[i] = { btn = b, stroke = st }
	end

	-- 右：天井
	local pb = box(stage, 0.63, 0.15, 0.35, 0.15, { BackgroundColor3 = INK, BackgroundTransparency = 0.2 })
	corner(pb, 12)
	stroke(pb, 3)
	local pt = box(pb, 0.04, 0.06, 0.92, 0.38)
	self.pityText = txt(pt, "", { Font = JP, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left })
	local bar = box(pb, 0.04, 0.52, 0.92, 0.32, { BackgroundTransparency = 0, BackgroundColor3 = rgb(40, 30, 60) })
	corner(bar, 10)
	stroke(bar, 2)
	self.pityFill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, bar)
	corner(self.pityFill, 10)
	new("UIGradient", { Color = ColorSequence.new(rgb(255, 150, 40), rgb(255, 240, 120)) }, self.pityFill)
	self.pityBtn = new("TextButton", { Position = UDim2.fromScale(0.63, 0.15), Size = UDim2.fromScale(0.35, 0.15), BackgroundColor3 = GOLD, Text = "", Visible = false, AutoButtonColor = true, ZIndex = 3 }, stage)
	corner(self.pityBtn, 12)
	stroke(self.pityBtn, 4)
	txt(self.pityBtn, "天井！ ★5を選んでもらう", { Font = JP, ZIndex = 4 })
	self.pityBtn.Activated:Connect(function()
		self:openPity()
	end)

	-- むりょう・1回・10連
	local function bigBtn(img: string, x: number, y: number, w: number, h: number, back: Color3): TextButton
		local b = Style.artButton(stage, img, { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h) }, { back })
		local pic = b:FindFirstChild("Pic") :: ImageLabel
		pic.ScaleType = Enum.ScaleType.Stretch
		return b
	end
	local function price(b: TextButton, x: number, y: number, w: number, h: number, n: number): TextLabel
		local r = box(b, x, y, w, h, { ZIndex = 2 })
		image(r, Art.Icon.coin, { Size = UDim2.fromScale(0.36, 1), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
		return txt(box(r, 0.38, 0.05, 0.62, 0.9, { ZIndex = 3 }), tostring(n), { Font = EN, TextColor3 = YELLOW, StrokeT = 3, ZIndex = 4, TextXAlignment = Enum.TextXAlignment.Left })
	end
	self.freeBtn = bigBtn(Art.UI.gacha.green, 0.63, 0.292, 0.35, 0.118, rgb(35, 110, 65))
	self.freeText = txt(box(self.freeBtn, 0.1, 0.17, 0.8, 0.62, { ZIndex = 2 }), "", { Font = JP, StrokeT = 3, ZIndex = 3 })
	self.freeBtn.Activated:Connect(function()
		self:pull("free")
	end)
	-- 10連 … いちばん 大きく 金色
	self.tenBtn = bigBtn(Art.UI.gacha.gold, 0.625, 0.425, 0.36, 0.2, rgb(165, 120, 50))
	txt(box(self.tenBtn, 0.11, 0.24, 0.45, 0.5, { ZIndex = 2 }), "10連引く", { Font = JP, StrokeT = 3.5, ZIndex = 3 })
	self.tenCost = price(self.tenBtn, 0.59, 0.27, 0.32, 0.44, GachaConfig.Cost.Ten)
	do
		local rib = box(self.tenBtn, 0.56, -0.1, 0.38, 0.27, { BackgroundTransparency = 0, BackgroundColor3 = Style.RED, Rotation = 3, ZIndex = 4 })
		corner(rib, 6)
		stroke(rib, 2)
		self.tenRibbon = txt(box(rib, 0.05, 0.1, 0.9, 0.8, { ZIndex = 5 }), "", { Font = JP, ZIndex = 6, StrokeT = 2 })
	end
	self.tenBtn.Activated:Connect(function()
		self:pull("ten")
	end)
	self.oneBtn = bigBtn(Art.UI.gacha.blue, 0.665, 0.637, 0.28, 0.135, rgb(40, 85, 135))
	txt(box(self.oneBtn, 0.12, 0.2, 0.42, 0.56, { ZIndex = 2 }), "1回引く", { Font = JP, StrokeT = 3, ZIndex = 3 })
	price(self.oneBtn, 0.58, 0.23, 0.32, 0.5, GachaConfig.Cost.One)
	self.oneBtn.Activated:Connect(function()
		self:pull("one")
	end)
	local note = box(stage, 0.63, 0.777, 0.35, 0.04)
	txt(note, "10連は★3以上が1つ必ず出る", { Font = JP2, TextColor3 = rgb(220, 220, 240), StrokeT = 1.5 })

	-- 下の タブ
	local tabs = box(stage, 0.63, 0.825, 0.35, 0.1)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.02, 0), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
	for i, t in { { "確率", "odds", Art.UI.ic.odds }, { "図鑑", "coll", Art.UI.ic.book }, { "履歴", "hist", Art.UI.ic.hist } } do
		local b = new("TextButton", { Size = UDim2.fromScale(0.32, 1), BackgroundColor3 = rgb(45, 35, 70), Text = "", LayoutOrder = i, AutoButtonColor = true }, tabs)
		corner(b, 10)
		stroke(b, 3)
		image(b, t[3], { Size = UDim2.fromScale(0.42, 1.02), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.02, 0.48), ScaleType = Enum.ScaleType.Fit })
		local tb = box(b, 0.45, 0.2, 0.5, 0.6)
		txt(tb, t[1], { Font = JP })
		b.Activated:Connect(function()
			self.ctx.fx:play("click")
			self:openSub(t[2])
		end)
	end
	local legal = box(stage, 0.63, 0.94, 0.35, 0.04)
	txt(legal, "ガチャは コインだけで引けます", { Font = JP2, TextColor3 = rgb(170, 170, 200), StrokeT = 1 })
end

-- ガチャを きりかえる（pick … どの ★5 を 大きく 見せるか）
function GachaUI:setBanner(id: string, pick: number?)
	local bn = GachaConfig.banner(id)
	if not bn or self.busy then
		return
	end
	self.banner = bn
	local L = LOOK[bn.Id]
	self.look = L
	self.bg.Image, self.bgWide.Image, self.sbg.Image = L.bg, L.bg, L.bg
	self.title.Text = bn.Title
	self.title.TextColor3 = L.col
	self.podCap.TextColor3 = L.col
	local p = L.pod
	for _, f in { self.liquid, self.bubbles } do
		f.Position = UDim2.fromScale(p[1], p[2])
		f.Size = UDim2.fromScale(p[3], p[4])
	end
	self.capsule.Image = L.cap
	self.warnLine.Text = L.line
	self.subStroke.Color = L.col
	for k, t in self.bannerTabs do
		local on = k == bn.Id
		-- えらんで いる 方：大きく 明るく
		tween(t.btn, 0.18, { Size = on and UDim2.fromScale(0.2, 0.132) or UDim2.fromScale(0.165, 0.109) })
		t.btn.Pic.ImageColor3 = on and Color3.new(1, 1, 1) or rgb(120, 120, 135)
		t.text.TextColor3 = on and L.col or rgb(190, 185, 205)
	end
	for i, t in self.pickTabs do
		local it = GachaConfig.get(bn.Pickup[i])
		t.btn.Image = it and Art.Type[it.Ref] or ""
	end
	self.pickAt = os.clock()
	self:setPick(pick or 1)
	self:refresh()
end

-- 天井と 初回半額は ガチャごと
function GachaUI:_slot(g: any): any
	return if self.banner.Id == "rift" then g.Rift or {} else g
end

function GachaUI:setPick(i: number)
	self.pick = i
	local it = GachaConfig.get(self.banner.Pickup[i])
	if not it then
		return
	end
	local j = JobConfig.get(it.Ref)
	self.pickImg.Image = Art.Char[it.Ref] or ""
	self.pickImg.ImageTransparency = 1
	tween(self.pickImg, 0.35, { ImageTransparency = 0 })
	self.pickName.Text = it.Name
	self.pickRate.Text = Lang.f("★5  ピックアップ  %g%%", GachaConfig.pct(it))
	self.pickDesc.Text = it.Desc
	for k, t in self.pickTabs do
		t.stroke.Color = k == i and GOLD or Color3.new(1, 1, 1)
		t.stroke.Thickness = k == i and 5 or 3
	end
	local col = j and j.Color or GOLD
	for _, r in self.rays:GetChildren() do
		if r:IsA("Frame") then
			r.BackgroundColor3 = col
		end
	end
	-- ポッドの 中の じぶん
	self.podModel = placeAvatar(self.podVp, self.podCam, it.Ref, 0.68)
	self.podCap.Text = Lang.f("あなたが%sになると…", it.Name)
end

function GachaUI:refresh()
	local prof = self.ctx.state.profile or {}
	local g = prof.Gacha or {}
	local sl = self:_slot(g)
	local coins = prof.Coins or 0
	self.coinText.Text = tostring(coins)
	local pity = sl.Pity or 0
	local left = math.max(0, GachaConfig.Pity - pity)
	self.pityText.Text = left > 0 and Lang.f("天井まで あと%d回（★5が選べる）", left) or "天井に到達！"
	self.pityFill.Size = UDim2.fromScale(math.clamp(pity / GachaConfig.Pity, 0, 1), 1)
	self.pityBtn.Visible = left == 0
	local freeOk = g.FreeDay ~= prof.GachaDay
	self.freeOk = freeOk
	self.freeText.Text = freeOk and "1日1回 無料で引く！" or "無料は また明日"
	local OFF, ON = rgb(105, 105, 115), Color3.new(1, 1, 1);
	(self.freeBtn :: any).Pic.ImageColor3 = freeOk and ON or OFF
	local tenCost = sl.FirstTen and GachaConfig.Cost.Ten or GachaConfig.Cost.FirstTen
	self.tenCost.Text = tostring(tenCost)
	self.tenRibbon.Text = sl.FirstTen and "★3以上 確定" or "初回半額！"
	for _, e in { { self.oneBtn, GachaConfig.Cost.One }, { self.tenBtn, tenCost } } :: { any } do
		e[1].Pic.ImageColor3 = coins >= e[2] and ON or OFF
	end
	if self.sub and self.sub.Visible and self.subKind then
		self:openSub(self.subKind)
	end
end

function GachaUI:open()
	if self.root.Visible then
		return
	end
	self.root.Visible = true
	-- この 画面の 絵を さきに 読む（うしろの 読みこみの じゅん番を またない）
	task.spawn(function()
		local ic = Art.UI.ic
		local list: { any } = { Art.UI.part.close, Art.UI.gacha.gold, Art.UI.gacha.blue, Art.UI.gacha.green, Art.UI.gacha.lab, Art.UI.gacha.rift, ic.odds, ic.book, ic.hist }
		for _, bn in GachaConfig.Banners do
			table.insert(list, LOOK[bn.Id].bg)
			for _, id in bn.Pickup do
				local it = GachaConfig.get(id)
				if it then
					table.insert(list, Art.Type[it.Ref])
					table.insert(list, Art.Char[it.Ref])
				end
			end
		end
		ArtLoad.fetch(list, 3)
	end)
	self.pickAt = os.clock()
	self:setBanner(self.banner.Id, self.pick)
	self.stage.Position = UDim2.fromScale(0.5, 0.56)
	tween(self.stage, 0.3, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	self.ctx.fx:play("magnet", 0.8, 0.6)
	self.ui:_syncHud()
end

function GachaUI:close()
	if self.busy then
		return
	end
	self.ctx.fx:play("click")
	self.root.Visible = false
	self.sub.Visible = false
	self.ui:_syncHud()
end

function GachaUI:isOpen(): boolean
	return self.root.Visible or self.show.Visible
end

function GachaUI:_step()
	local t = os.clock()
	if self.root.Visible then
		self.rays.Rotation = (t * 12) % 360
		self.pickImg.Position = UDim2.fromScale(-0.05, 0.015 + math.sin(t * 1.6) * 0.008)
		-- 6びょうで ★5 を きりかえ
		if t - (self.pickAt or t) > 6 and not (self.sub and self.sub.Visible) then
			self.pickAt = t
			self:setPick(self.pick % #self.banner.Pickup + 1)
		end
		if self.podModel and self.podModel.Parent then
			self.podModel:PivotTo(CFrame.new(0, math.sin(t * 1.3) * 0.15, 0) * CFrame.Angles(0, math.rad(180 + t * 40), 0))
		end
		if self.freeOk then
			-- ひける 日だけ 文字が ひかる
			self.freeText.TextColor3 = Color3.new(1, 1, 1):Lerp(rgb(255, 235, 110), (math.sin(t * 5) + 1) / 2)
		else
			self.freeText.TextColor3 = rgb(190, 190, 200)
		end
	end
	if self.show.Visible and self.showModel and self.showModel.Parent then
		self.showModel:PivotTo(CFrame.Angles(0, math.rad(180 + math.sin(t * 0.9) * 35), 0))
	end
	if self.show.Visible and self.showRays.Visible then
		self.showRays.Rotation = (t * 20) % 360
	end
end

----------------------------------------------------------------- ひく
local ERR = { NO_COINS = "コインが足りないよ", FREE_USED = "無料は また明日！", LOADING = "読みこみ中…", NOT_YET = "まだ天井じゃないよ" }

function GachaUI:pull(mode: string)
	if self.busy then
		return
	end
	local prof = self.ctx.state.profile or {}
	local g = prof.Gacha or {}
	local cost = mode == "one" and GachaConfig.Cost.One or (mode == "ten" and (self:_slot(g).FirstTen and GachaConfig.Cost.Ten or GachaConfig.Cost.FirstTen)) or 0
	if mode == "free" and not self.freeOk then
		self.ui:notice(ERR.FREE_USED, Art.UI.ic.wait)
		return
	end
	if (prof.Coins or 0) < cost then
		self.ctx.fx:play("click", 0.6)
		self.ui:notice("コインが足りないよ（試合やクエストでためよう）", Art.Icon.coin)
		return
	end
	self.busy = true
	self.ctx.fx:play("click")
	local res = self.ctx:gachaPull(mode, self.banner.Id)
	if not res or not res.ok then
		self.busy = false
		self.ui:notice(ERR[res and res.err or ""] or "できなかった", Art.UI.ic.warn)
		return
	end
	self:play(res.results or {}, mode)
end

function GachaUI:openPity()
	self:openSub("pity")
end

----------------------------------------------------------------- 演出
function GachaUI:_buildShow()
	local show = new("Frame", { Name = "Show", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Visible = false, ZIndex = 50 }, self.gui)
	self.show = show
	local st = new("Frame", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 50 }, show)
	new("UIAspectRatioConstraint", { AspectRatio = 16 / 9 }, st)
	self.sst = st
	self.sbg = image(st, Art.Gacha.bg, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch, ZIndex = 50 })
	-- ポッドの 液体（色で レア度）
	self.liquid = new("Frame", { Position = UDim2.fromScale(0.415, 0.2), Size = UDim2.fromScale(0.17, 0.56), BackgroundColor3 = LIME, BackgroundTransparency = 0.55, ZIndex = 51 }, st)
	corner(self.liquid, 18)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }) }, self.liquid)
	self.bubbles = new("Frame", { Position = UDim2.fromScale(0.415, 0.2), Size = UDim2.fromScale(0.17, 0.56), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 52 }, st)
	-- カプセル
	self.capsule = image(st, Art.Stamp.dna or Art.UI.ic.dna, { Size = UDim2.fromScale(0.1, 0.18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, -0.2), ZIndex = 53 })
	-- ひび
	self.cracks = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 54, Visible = false }, st)
	for i = 1, 9 do
		local a = i / 9 * 360 + math.random(-12, 12)
		local c = new("Frame", { Size = UDim2.fromScale(0.004, 0.0), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.48), Rotation = a, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 54 }, self.cracks)
		c:SetAttribute("Len", 0.18 + math.random() * 0.22)
	end
	-- 警報
	self.alarm = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 20, 40), BackgroundTransparency = 1, ZIndex = 55 }, show)
	local warnBar = new("Frame", { Size = UDim2.fromScale(1.2, 0.16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.2), BackgroundColor3 = rgb(20, 0, 0), Rotation = -4, Visible = false, ZIndex = 56 }, show)
	stroke(warnBar, 4, rgb(255, 210, 0))
	self.warnBar = warnBar
	local wb = box(warnBar, 0.1, 0.05, 0.8, 0.6)
	txt(wb, "!! WARNING !!", { Font = EN, TextColor3 = rgb(255, 60, 60), ZIndex = 57, StrokeC = rgb(255, 230, 0) })
	local wb2 = box(warnBar, 0.1, 0.6, 0.8, 0.36)
	self.warnLine = txt(wb2, "未確認の変異体を検知！", { Font = JP, TextColor3 = rgb(255, 230, 0), ZIndex = 57 })
	-- しろい フラッシュ
	self.flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 60 }, show)

	-- ★5 キャラ 発表
	local hero = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 61 }, st)
	self.hero = hero
	self.showRays = new("Frame", { Size = UDim2.fromScale(1.6, 2.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.5), BackgroundTransparency = 1, ZIndex = 61 }, hero)
	for i = 0, 15 do
		local r = new("Frame", { Size = UDim2.new(0.05, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * 11.25, BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 61 }, self.showRays)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	self.heroImg = image(hero, "", { Position = UDim2.fromScale(0.06, 0.04), Size = UDim2.fromScale(0.6, 0.92), ScaleType = Enum.ScaleType.Fit, ZIndex = 62 })
	local hv, hc = viewport(hero, { Position = UDim2.fromScale(0.62, 0.1), Size = UDim2.fromScale(0.34, 0.56), ZIndex = 62 })
	self.heroVp, self.heroCam = hv, hc
	local hcap = box(hero, 0.62, 0.64, 0.34, 0.06)
	txt(hcap, "▲ あなたの姿", { Font = JP2, TextColor3 = rgb(220, 220, 240), ZIndex = 63, StrokeT = 1.5 })
	local hplate = box(hero, 0.56, 0.71, 0.42, 0.22, { BackgroundTransparency = 0.1, BackgroundColor3 = INK, Rotation = -2, ZIndex = 63 })
	corner(hplate, 14)
	stroke(hplate, 5, GOLD)
	local h1 = box(hplate, 0.04, 0.04, 0.92, 0.26)
	txt(h1, "★★★★★  LEGEND", { Font = EN, TextColor3 = GOLD, ZIndex = 64, TextXAlignment = Enum.TextXAlignment.Left })
	local h2 = box(hplate, 0.04, 0.3, 0.92, 0.4)
	self.heroName = txt(h2, "", { Font = EN, ZIndex = 64, TextXAlignment = Enum.TextXAlignment.Left, StrokeT = 4 })
	local h3 = box(hplate, 0.04, 0.7, 0.92, 0.26)
	self.heroLine = txt(h3, "", { Font = JP, TextColor3 = YELLOW, ZIndex = 64, TextXAlignment = Enum.TextXAlignment.Left })
	self.heroNew = image(hero, "", { Visible = false })
	local nb = box(hero, 0.5, 0.06, 0.16, 0.12, { BackgroundColor3 = Style.RED, BackgroundTransparency = 0, Rotation = 12, ZIndex = 65, Visible = false })
	corner(nb, 10)
	stroke(nb, 4, Color3.new(1, 1, 1))
	self.heroNewTxt = txt(nb, "NEW!", { Font = EN, ZIndex = 66, StrokeT = 3 })
	self.heroNewBox = nb

	-- カードの ならび（1まい／10まい）
	self.cards = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 70 }, st)
	self.cardDim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, ZIndex = 70 }, self.cards)
	-- ボタン
	self.skip = new("TextButton", { Position = UDim2.fromScale(0.86, 0.03), Size = UDim2.fromScale(0.12, 0.08), BackgroundColor3 = rgb(40, 30, 60), Text = "", ZIndex = 90, AutoButtonColor = true }, st)
	corner(self.skip, 10)
	stroke(self.skip, 3)
	txt(self.skip, "スキップ ▶▶", { Font = JP, ZIndex = 91 })
	self.skip.Activated:Connect(function()
		self.skipping = true
	end)
	local again = new("TextButton", { Position = UDim2.fromScale(0.3, 0.86), Size = UDim2.fromScale(0.18, 0.1), BackgroundColor3 = rgb(190, 80, 255), Text = "", Visible = false, ZIndex = 90, AutoButtonColor = true }, st)
	corner(again, 12)
	stroke(again, 4)
	self.againTxt = txt(again, "もう1回", { Font = JP, ZIndex = 91 })
	self.again = again
	local ok = new("TextButton", { Position = UDim2.fromScale(0.52, 0.86), Size = UDim2.fromScale(0.18, 0.1), BackgroundColor3 = Style.GREEN, Text = "", Visible = false, ZIndex = 90, AutoButtonColor = true }, st)
	corner(ok, 12)
	stroke(ok, 4)
	txt(ok, "OK", { Font = EN, ZIndex = 91 })
	self.okBtn = ok
	ok.Activated:Connect(function()
		self:_endShow()
	end)
	again.Activated:Connect(function()
		local mode = self.lastMode == "ten" and "ten" or "one"
		self:_endShow()
		task.defer(function()
			self:pull(mode)
		end)
	end)
end

-- まつ（スキップ中は すぐ）
function GachaUI:_wait(t: number)
	local t0 = os.clock()
	while os.clock() - t0 < t and not self.skipping do
		task.wait()
	end
end

function GachaUI:_bubbles(color: Color3, n: number)
	for _ = 1, n do
		local d = 0.05 + math.random() * 0.07
		local b = new("Frame", { Size = UDim2.fromScale(d, d * 0.17 / 0.56 * 16 / 9), Position = UDim2.fromScale(math.random(), 1.05), BackgroundColor3 = Color3.new(1, 1, 1):Lerp(color, 0.3), BackgroundTransparency = 0.3, ZIndex = 52 }, self.bubbles)
		corner(b, 99)
		tween(b, 0.8 + math.random() * 0.7, { Position = UDim2.fromScale(b.Position.X.Scale + (math.random() - 0.5) * 0.2, -0.15), BackgroundTransparency = 0.8 }, Enum.EasingStyle.Sine)
		task.delay(1.6, function()
			b:Destroy()
		end)
	end
end

function GachaUI:_shake(t: number, amp: number)
	if self.ui.ctx.fx.shakeOff then -- 設定「画面のゆれ」OFF
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < t do
			self.sst.Position = UDim2.new(0.5, math.random(-amp, amp), 0.5, math.random(-amp, amp))
			task.wait(0.03)
		end
		self.sst.Position = UDim2.fromScale(0.5, 0.5)
	end)
end

function GachaUI:_flash(t: number)
	self.flash.BackgroundTransparency = 0
	tween(self.flash, t, { BackgroundTransparency = 1 })
end

-- 結果を 見せる（results = サーバーの 結果）
function GachaUI:play(results: { any }, mode: string)
	self.lastMode = mode
	self.skipping = false
	self.show.Visible = true
	self.again.Visible = false
	self.okBtn.Visible = false
	self.skip.Visible = true
	self.cards.Visible = false
	self.hero.Visible = false
	self.cracks.Visible = false
	self.warnBar.Visible = false
	self.alarm.BackgroundTransparency = 1
	for _, c in self.cards:GetChildren() do
		if c ~= self.cardDim then
			c:Destroy()
		end
	end
	local best = 2
	for _, r in results do
		best = math.max(best, r.rarity or 2)
	end
	task.spawn(function()
		local fx = self.ctx.fx
		-- 1) カプセルが ポッドに おちる
		self.liquid.BackgroundColor3 = self.look.col
		self.sbg.Size = UDim2.fromScale(1, 1)
		self.sbg.Position = UDim2.fromScale(0, 0)
		tween(self.sbg, 2.2, { Size = UDim2.fromScale(1.25, 1.25), Position = UDim2.fromScale(-0.125, -0.08) }, Enum.EasingStyle.Sine)
		self.capsule.Position = UDim2.fromScale(0.5, -0.2)
		self.capsule.Rotation = -30
		self.capsule.ImageTransparency = 0
		fx:play("magnet", 0.7, 0.7)
		tween(self.capsule, 0.55, { Position = UDim2.fromScale(0.5, 0.5), Rotation = 15 }, Enum.EasingStyle.Bounce)
		self:_wait(0.6)
		tween(self.capsule, 0.25, { ImageTransparency = 1, Size = UDim2.fromScale(0.04, 0.07) })
		fx:play("charge", 0.9, 0.8)
		self:_bubbles(self.look.col, 14)
		self:_wait(0.5)
		-- 2) 液体の 色が 本当の レア度まで 上がる
		for r = 3, best do
			if self.skipping then
				break
			end
			local col = GachaConfig.Rarity[r].Color
			tween(self.liquid, 0.25, { BackgroundColor3 = col, BackgroundTransparency = 0.35 })
			self:_bubbles(col, 10 + r * 3)
			self:_flash(0.3)
			fx:play(r >= 4 and "zap" or "magnet", 0.8 + r * 0.1, 0.7)
			self:_shake(0.25, r * 2)
			self:_wait(r >= 4 and 0.55 or 0.4)
		end
		self.capsule.Size = UDim2.fromScale(0.1, 0.18)
		-- 3) ★5：警報 → ひび → 発表
		if best >= 5 and not self.skipping then
			self.warnBar.Visible = true
			self.warnBar.Position = UDim2.fromScale(1.6, 0.2)
			tween(self.warnBar, 0.3, { Position = UDim2.fromScale(0.5, 0.2) }, Enum.EasingStyle.Back)
			for i = 1, 4 do
				if self.skipping then
					break
				end
				fx:play("countdown", 1.6, 0.8)
				self.alarm.BackgroundTransparency = 0.55
				tween(self.alarm, 0.28, { BackgroundTransparency = 1 })
				self:_shake(0.2, 6 + i * 2)
				self:_wait(0.32)
			end
			self.cracks.Visible = true
			for _, c in self.cracks:GetChildren() do
				c.Size = UDim2.fromScale(0.004, 0)
				tween(c, 0.25, { Size = UDim2.fromScale(0.006, c:GetAttribute("Len") or 0.2) })
			end
			fx:play("heavy", 0.8, 1)
			self:_shake(0.4, 14)
			self:_wait(0.6)
			self.warnBar.Visible = false
		end
		self:_flash(best >= 5 and 0.8 or 0.4)
		fx:play(best >= 5 and "bigBoom" or "boom", 1, 0.8)
		self.cracks.Visible = false
		-- 4) ★5 キャラは 大きく 発表
		local heroR = nil
		for _, r in results do
			local it = GachaConfig.get(r.id)
			if it and it.Kind == "job" then
				heroR = r
			end
		end
		self.skipping = false
		if heroR then
			self:_hero(heroR)
			self:_waitTap(1.2)
			self.hero.Visible = false
		end
		-- 5) カード
		self:_cards(results)
	end)
end

function GachaUI:_waitTap(minT: number)
	self:_wait(minT)
	self.skipping = false
	self.skip.Visible = true
	local tapped = false
	local cn = self.skip.Activated:Connect(function()
		tapped = true
	end)
	local t0 = os.clock()
	while not tapped and os.clock() - t0 < 4 do
		task.wait()
	end
	cn:Disconnect()
	self.skipping = false
end

function GachaUI:_hero(r: any)
	local it = GachaConfig.get(r.id)
	if not it then
		return
	end
	local j = JobConfig.get(it.Ref)
	self.hero.Visible = true
	self.heroImg.Image = Art.Char[it.Ref] or ""
	self.heroImg.Position = UDim2.fromScale(-0.4, 0.04)
	tween(self.heroImg, 0.5, { Position = UDim2.fromScale(0.06, 0.04) }, Enum.EasingStyle.Back)
	for _, x in self.showRays:GetChildren() do
		if x:IsA("Frame") then
			x.BackgroundColor3 = j and j.Color:Lerp(GOLD, 0.4) or GOLD
		end
	end
	self.showRays.Visible = true
	self.heroName.Text = it.Name
	self.heroLine.Text = r.metal and "メタリックカラーが開いた！" or (r.new and Lang.f("あなたは%sに変異した！", it.Name) or Lang.f("+%d コイン", r.refund or 0))
	self.heroNewBox.Visible = r.new == true or r.metal == true
	self.heroNewTxt.Text = r.metal and "METAL!" or "NEW!"
	self.showModel = placeAvatar(self.heroVp, self.heroCam, it.Ref, 0.74)
	self.ctx.fx:play("cheer", 1, 0.8)
	self.ctx.fx:play("ko", 1.1, 0.6)
end

-- カードを うらがえしで ならべ、ひくい じゅんに めくる（いちばん いいのは さいご）
function GachaUI:_cards(results: { any })
	self.cards.Visible = true
	local n = #results
	local order = {}
	for i, r in results do
		table.insert(order, { r = r, i = i })
	end
	table.sort(order, function(a, b)
		if (a.r.rarity or 2) ~= (b.r.rarity or 2) then
			return (a.r.rarity or 2) < (b.r.rarity or 2)
		end
		return a.i < b.i
	end)
	local cols = n == 1 and 1 or 5
	local cw, ch = 0.15, 0.36
	if n == 1 then
		cw, ch = 0.26, 0.62
	end
	local cards = {}
	for k, o in order do
		local col = (k - 1) % cols
		local row = math.floor((k - 1) / cols)
		local x = n == 1 and 0.5 or (0.5 + (col - 2) * (cw + 0.02))
		local y = n == 1 and 0.45 or (0.25 + row * (ch + 0.04))
		local c = new("Frame", { Size = UDim2.fromScale(cw, ch), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 1.4), BackgroundTransparency = 1, ZIndex = 72 }, self.cards)
		local scl = new("UIScale", { Scale = 1 }, c)
		local back = new("Frame", { Size = UDim2.fromScale(0.86, 0.9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(30, 20, 50), ZIndex = 72 }, c)
		corner(back, 10)
		stroke(back, 3, self.look.col)
		image(back, self.look.cap, { Size = UDim2.fromScale(0.7, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 73, ImageTransparency = 0.3 })
		table.insert(cards, { frame = c, back = back, r = o.r, scale = scl, x = x, y = y })
	end
	for k, cd in cards do
		task.delay((k - 1) * 0.04, function()
			tween(cd.frame, 0.35, { Position = UDim2.fromScale(cd.x, cd.y) }, Enum.EasingStyle.Back)
		end)
	end
	self:_wait(0.45 + n * 0.04)
	for k, cd in cards do
		local rr = cd.r.rarity or 2
		if not self.skipping then
			self:_wait(rr >= 4 and 0.35 or 0.16)
		end
		self:_flip(cd, k == #cards and n > 1)
	end
	self.skip.Visible = false
	self.okBtn.Visible = true
	self.again.Visible = true
	local prof = self.ctx.state.profile or {}
	local g = prof.Gacha or {}
	self.againTxt.Text = self.lastMode == "ten" and Lang.f("もう10連（%d）", self:_slot(g).FirstTen and GachaConfig.Cost.Ten or GachaConfig.Cost.FirstTen) or Lang.f("もう1回（%d）", GachaConfig.Cost.One)
end

function GachaUI:_flip(cd: any, last: boolean)
	local r = cd.r
	local it = GachaConfig.get(r.id)
	if not it then
		return
	end
	local rr = it.Rarity
	local fx = self.ctx.fx
	-- よこに つぶして うら → おもて
	local frame: Frame = cd.frame
	local tw = tween(frame, 0.09, { Size = UDim2.fromScale(0.001, frame.Size.Y.Scale) })
	tw.Completed:Wait()
	cd.back:Destroy()
	local face = image(frame, Art.Gacha.card[rr] or "", { Size = UDim2.fromScale(1, 1), ZIndex = 72, ScaleType = Enum.ScaleType.Stretch })
	local inner = new("Frame", { Size = UDim2.fromScale(0.74, 0.76), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), BackgroundColor3 = GachaConfig.Rarity[rr].Color, BackgroundTransparency = 0.75, ZIndex = 71 }, frame)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.3, 0.9) }, inner)
	image(frame, GachaUI.iconOf(it), { Size = UDim2.fromScale(0.7, 0.5), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.14), ZIndex = 73 })
	local s = box(frame, 0.1, 0.62, 0.8, 0.1, { ZIndex = 73 })
	txt(s, stars(rr), { Font = JP, TextColor3 = GachaConfig.Rarity[rr].Color, ZIndex = 74, StrokeT = 2 })
	local nm = box(frame, 0.1, 0.72, 0.8, 0.11, { ZIndex = 73 })
	txt(nm, it.Name, { Font = JP, ZIndex = 74, StrokeT = 2 })
	local sub = box(frame, 0.1, 0.83, 0.8, 0.08, { ZIndex = 73 })
	local subText = r.coins and r.coins > 0 and Lang.f("+%d コイン", r.coins) or (r.metal and "メタリック解放！" or ((r.refund or 0) > 0 and Lang.f("ダブり → +%d コイン", r.refund) or ""))
	txt(sub, subText, { Font = JP2, TextColor3 = YELLOW, ZIndex = 74, StrokeT = 1.5 })
	if r.new then
		local nb = box(frame, 0.55, -0.04, 0.5, 0.12, { BackgroundTransparency = 0, BackgroundColor3 = Style.RED, Rotation = 10, ZIndex = 75 })
		corner(nb, 8)
		stroke(nb, 3, Color3.new(1, 1, 1))
		txt(nb, "NEW!", { Font = EN, ZIndex = 76, StrokeT = 2 })
	end
	if rr >= 4 then
		local glow = new("Frame", { Size = UDim2.fromScale(1.15, 1.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = GachaConfig.Rarity[rr].Color, BackgroundTransparency = 0.4, ZIndex = 70 }, frame)
		corner(glow, 16)
		tween(glow, 0.8, { BackgroundTransparency = 1, Size = UDim2.fromScale(1.5, 1.4) })
	end
	local w = (#self.cards:GetChildren() > 3) and 0.15 or 0.26
	if frame.Size.Y.Scale > 0.5 then
		w = 0.26
	end
	tween(frame, 0.12, { Size = UDim2.fromScale(w, frame.Size.Y.Scale) }, Enum.EasingStyle.Back)
	cd.scale.Scale = rr >= 4 and 1.25 or 1.1
	tween(cd.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	if rr >= 5 then
		fx:play("bigBoom", 1.2, 0.6)
	elseif rr == 4 then
		fx:play("zap", 1, 0.7)
		fx:play("cheer", 1.2, 0.35)
	elseif rr == 3 then
		fx:play("magnet", 1.3, 0.5)
	else
		fx:play("click", 1, 0.6)
	end
end

function GachaUI:_endShow()
	self.show.Visible = false
	self.busy = false
	self.showModel = nil
	for _, c in self.heroVp:GetChildren() do
		if c:IsA("Model") then
			c:Destroy()
		end
	end
	self:refresh()
	self.ui:_syncHud()
end

----------------------------------------------------------------- 確率・コレクション・りれき・天井
function GachaUI:_buildSub()
	local sub = new("Frame", { Size = UDim2.fromScale(0.62, 0.78), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53), BackgroundColor3 = rgb(18, 14, 32), Visible = false, ZIndex = 30 }, self.stage)
	corner(sub, 16)
	self.subStroke = stroke(sub, 5, LIME)
	self.sub = sub
	local head = box(sub, 0.03, 0.02, 0.8, 0.1, { ZIndex = 31 })
	self.subTitle = txt(head, "", { Font = JP, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32 })
	local x = Style.closeButton(sub, { Position = UDim2.fromScale(0.88, 0), Size = UDim2.fromScale(0.11, 0.14), ZIndex = 32 })
	x.Activated:Connect(function()
		self.ctx.fx:play("click")
		sub.Visible = false
	end)
	local list = new("ScrollingFrame", { Position = UDim2.fromScale(0.03, 0.15), Size = UDim2.fromScale(0.94, 0.82), BackgroundTransparency = 1, ScrollBarThickness = 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, ZIndex = 31 }, sub)
	self.subList = list
end

function GachaUI:_clearSub()
	for _, c in self.subList:GetChildren() do
		if not c:IsA("UIGridLayout") and not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	for _, c in self.subList:GetChildren() do
		c:Destroy()
	end
end

local KIND_NAME = { job = "ミュータント", aura = "オーラ", num = "ナンバー", ko = "KO演出", back = "背中", hit = "ヒット", trail = "軌跡", hat = "頭", title = "称号", coins = "コイン", badge = "バッジ" }

function GachaUI:openSub(kind: string)
	self.subKind = kind
	self.sub.Visible = true
	self:_clearSub()
	local prof = self.ctx.state.profile or {}
	local g = prof.Gacha or {}
	local owned = g.Owned or {}
	local equip = g.Equip or {}
	local list = self.subList
	local h = self.subList.AbsoluteSize.Y
	local rowH = math.max(36, math.floor(h / 9))
	if kind == "odds" then
		self.subTitle.Text = Lang.f("%s の提供割合（確率）", self.banner.Name)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local order = 0
		for r = 5, 2, -1 do
			order += 1
			local hd = new("Frame", { Size = UDim2.new(1, -10, 0, rowH), BackgroundColor3 = GachaConfig.Rarity[r].Color, BackgroundTransparency = 0.3, LayoutOrder = order, ZIndex = 31 }, list)
			corner(hd, 8)
			txt(hd, Lang.f("%s %s  合計 %.1f%%", stars(r), GachaConfig.Rarity[r].Name, GachaConfig.rarityPct(r, self.banner.Id)), { Font = JP, ZIndex = 32, TextXAlignment = Enum.TextXAlignment.Left })
			for _, it in self.banner.Items do
				if it.Rarity == r then
					order += 1
					local row = new("Frame", { Size = UDim2.new(1, -10, 0, math.floor(rowH * 0.8)), BackgroundColor3 = rgb(30, 24, 50), LayoutOrder = order, ZIndex = 31 }, list)
					corner(row, 6)
					local a = box(row, 0.03, 0.1, 0.7, 0.8, { ZIndex = 32 })
					txt(a, Lang.f("%s（%s）", it.Name, KIND_NAME[it.Kind] or ""), { Font = JP2, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, StrokeT = 1.5 })
					local b = box(row, 0.74, 0.1, 0.23, 0.8, { ZIndex = 32 })
					txt(b, ("%.1f%%"):format(GachaConfig.pct(it)), { Font = EN, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 33, StrokeT = 1.5 })
				end
			end
		end
		order += 1
		local note = new("Frame", { Size = UDim2.new(1, -10, 0, rowH * 3), BackgroundTransparency = 1, LayoutOrder = order, ZIndex = 31 }, list)
		txt(note, Lang.f("10連は最後の1回が★3以上を保証。\n★5が%d回出ないと、好きな★5を選んでもらえる（天井）。\n天井の回数はガチャごとに数えます。", GachaConfig.Pity), { Font = JP2, TextWrapped = true, TextScaled = true, ZIndex = 32, StrokeT = 1 })
	elseif kind == "hist" then
		self.subTitle.Text = "履歴（最近30回）"
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		for i, hst in g.Hist or {} do
			local it = GachaConfig.get(hst.id)
			if it then
				local row = new("Frame", { Size = UDim2.new(1, -10, 0, math.floor(rowH * 0.85)), BackgroundColor3 = rgb(30, 24, 50), LayoutOrder = i, ZIndex = 31 }, list)
				corner(row, 6)
				stroke(row, 2, GachaConfig.Rarity[it.Rarity].Color)
				local a = box(row, 0.03, 0.1, 0.62, 0.8, { ZIndex = 32 })
				txt(a, ("%s  %s"):format(stars(it.Rarity), it.Name), { Font = JP2, TextColor3 = GachaConfig.Rarity[it.Rarity].Color:Lerp(Color3.new(1, 1, 1), 0.4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33, StrokeT = 1.5 })
				local b = box(row, 0.66, 0.1, 0.31, 0.8, { ZIndex = 32 })
				txt(b, os.date("%m/%d %H:%M", hst.t) :: string, { Font = JP2, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 33, StrokeT = 1 })
			end
		end
		if #(g.Hist or {}) == 0 then
			local e = new("Frame", { Size = UDim2.new(1, -10, 0, rowH), BackgroundTransparency = 1, ZIndex = 31 }, list)
			txt(e, "まだ引いていないよ", { Font = JP2, ZIndex = 32 })
		end
	elseif kind == "pity" then
		self.subTitle.Text = "天井！ 好きな★5を選ぼう"
		new("UIGridLayout", { CellSize = UDim2.new(0.48, 0, 0, math.floor(h * 0.95)), CellPadding = UDim2.fromScale(0.03, 0), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		for i, id in self.banner.Pickup do
			local it = GachaConfig.get(id)
			if it then
				local c = new("TextButton", { BackgroundColor3 = rgb(40, 28, 70), Text = "", LayoutOrder = i, ZIndex = 31, AutoButtonColor = true }, list)
				corner(c, 12)
				stroke(c, 4, GOLD)
				image(c, Art.Char[it.Ref] or "", { Size = UDim2.fromScale(0.9, 0.72), Position = UDim2.fromScale(0.05, 0.03), ZIndex = 32 })
				local n = box(c, 0.05, 0.76, 0.9, 0.2, { ZIndex = 32 })
				txt(n, Lang.f("%s をもらう", it.Name), { Font = JP, ZIndex = 33 })
				c.Activated:Connect(function()
					if self.busy then
						return
					end
					self.busy = true
					local res = self.ctx:gachaPity(id)
					self.sub.Visible = false
					if res and res.ok then
						self:play(res.results or {}, "pity")
					else
						self.busy = false
						self.ui:notice(ERR[res and res.err or ""] or "できなかった", Art.UI.ic.warn)
					end
				end)
			end
		end
	else
		-- コレクション（そうび できる ものは タップで つける／はずす）
		local have, total = 0, 0
		for _, it in GachaConfig.Items do
			if it.Kind ~= "coins" then
				total += 1
				if (owned[it.Id] or 0) > 0 then
					have += 1
				end
			end
		end
		self.subTitle.Text = Lang.f("図鑑  %d / %d", have, total)
		local cw = math.floor(self.subList.AbsoluteSize.X / 5) - 8
		new("UIGridLayout", { CellSize = UDim2.fromOffset(cw, math.floor(cw * 1.25)), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local order = 0
		-- シーズンパスの ものは もっている ときだけ ならべる
		local all = table.clone(GachaConfig.Items)
		for _, l in { GachaConfig.Pass, GachaConfig.Extra, GachaConfig.Shop } do
			for _, it in l do
				if (owned[it.Id] or 0) > 0 then
					table.insert(all, it)
				end
			end
		end
		for r = 5, 2, -1 do
			for _, it in all do
				if it.Rarity == r and it.Kind ~= "coins" then
					order += 1
					local has = (owned[it.Id] or 0) > 0
					local on = equip[it.Kind] == it.Id or (it.Kind == "aura" and prof.Aura == it.Ref) or (it.Kind == "job" and prof.Job == it.Ref) or (it.Kind == "num" and prof.Number == it.Ref)
					local c = new("TextButton", { BackgroundColor3 = has and rgb(40, 30, 66) or rgb(20, 18, 28), Text = "", LayoutOrder = order, ZIndex = 31, AutoButtonColor = has }, list)
					corner(c, 10)
					stroke(c, on and 4 or 2, on and YELLOW or GachaConfig.Rarity[r].Color)
					local ic = image(c, GachaUI.iconOf(it), { Size = UDim2.fromScale(0.8, 0.55), Position = UDim2.fromScale(0.1, 0.05), ZIndex = 32 })
					if not has then
						ic.ImageColor3 = Color3.new(0, 0, 0)
						ic.ImageTransparency = 0.4
					end
					local s = box(c, 0.05, 0.6, 0.9, 0.13, { ZIndex = 32 })
					txt(s, stars(r), { Font = JP, TextColor3 = GachaConfig.Rarity[r].Color, ZIndex = 33, StrokeT = 1 })
					local n = box(c, 0.04, 0.73, 0.92, 0.24, { ZIndex = 32 })
					txt(n, has and (on and "装備中" or it.Name) or "？？？", { Font = JP2, TextWrapped = true, ZIndex = 33, StrokeT = 1.5, TextColor3 = on and YELLOW or Color3.new(1, 1, 1) })
					c.Activated:Connect(function()
						if not has then
							self.ui:notice("ガチャで手に入るよ", Art.UI.ic.dna)
							return
						end
						self.ctx.fx:play("click")
						if it.Kind == "job" then
							self.ctx:selectJob(it.Ref)
						elseif it.Kind == "aura" then
							self.ctx:equipAura(it.Ref)
						elseif it.Kind == "num" then
							self.ctx:equipNumber(on and "classic" or it.Ref)
						elseif GachaConfig.isGear(it.Kind) then
							self.ctx:gachaEquip(it.Kind, on and "none" or it.Id)
						end
						task.delay(0.3, function()
							if self.sub.Visible and self.subKind == "coll" then
								self:openSub("coll")
							end
						end)
					end)
				end
			end
		end
	end
end

----------------------------------------------------------------- だれかが ★5 を 当てた
function GachaUI:_buildNews()
	local f = new("Frame", { Size = UDim2.fromOffset(520, 70), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -120), BackgroundColor3 = INK, BackgroundTransparency = 0.1, ZIndex = 95 }, self.gui)
	corner(f, 14)
	stroke(f, 4, GOLD)
	Style.autoScale(f, 700, 0.6, 1)
	self.newsIcon = image(f, "", { Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(-18, -12), ZIndex = 96 })
	local t = box(f, 0, 0, 1, 1, { ZIndex = 96 })
	t.Position = UDim2.fromOffset(74, 4)
	t.Size = UDim2.new(1, -84, 1, -8)
	self.newsText = txt(t, "", { Font = JP, TextColor3 = YELLOW, ZIndex = 97, TextXAlignment = Enum.TextXAlignment.Left, StrokeT = 2.5 })
	self.newsFrame = f
end

function GachaUI:news(info: any)
	local it = GachaConfig.get(info.id)
	if not it then
		return
	end
	self.newsIcon.Image = Art.Type[it.Ref] or ""
	self.newsText.Text = Lang.f("%sが%sに変異した！ ★5", tostring(info.name), it.Name)
	self.newsFrame.Position = UDim2.new(0.5, 0, 0, -120)
	tween(self.newsFrame, 0.4, { Position = UDim2.new(0.5, 0, 0, 70) }, Enum.EasingStyle.Back)
	self.ctx.fx:play("ko", 1.2, 0.5)
	task.delay(4.5, function()
		tween(self.newsFrame, 0.3, { Position = UDim2.new(0.5, 0, 0, -120) })
	end)
end

return GachaUI
