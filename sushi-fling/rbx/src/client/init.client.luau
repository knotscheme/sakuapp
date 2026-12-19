--!strict
-- 寿司を飛ばして届けろ：クライアント（画面・ゲージ・飛ぶ寿司・カメラ）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Cfg"))
local Flight = require(Shared:WaitForChild("Flight"))
local IMG = require(Shared:WaitForChild("Img"))
local SND = require(Shared:WaitForChild("Snd"))
local ev = RS:WaitForChild("SF") :: RemoteEvent
local me = Players.LocalPlayer
local pgui = me:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera

local YEL = Color3.fromRGB(255, 210, 40)
local NAVY = Color3.fromRGB(122, 80, 44) -- 木の板の色
local CREAM = Color3.fromRGB(255, 246, 225)
local RED = Color3.fromRGB(225, 60, 55)
local GREEN = Color3.fromRGB(110, 200, 70)

local prof: any = nil

-- ===== 音 =====
local SoundService = game:GetService("SoundService")
local muted = false
local function sfx(name: string, vol: number?)
	if muted or not SND[name] then
		return
	end
	local so = Instance.new("Sound")
	so.SoundId = SND[name]
	so.Volume = vol or 0.6
	so.Parent = SoundService
	so:Play()
	so.Ended:Connect(function()
		so:Destroy()
	end)
	task.delay(6, function()
		if so.Parent then
			so:Destroy()
		end
	end)
end
local bgm = Instance.new("Sound")
bgm.Looped = true
bgm.Volume = 0.3
bgm.Parent = SoundService
local bgmName = ""
local function setBgm(name: string)
	if name == bgmName then
		return
	end
	bgmName = name
	bgm:Stop()
	bgm.SoundId = SND[name] or ""
	if not muted then
		bgm:Play()
	end
end
local mode = "idle" -- idle / aim / fly / land

-- ===== 画面 =====
local gui = Instance.new("ScreenGui")
gui.Name = "SF_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
-- 子は親の上にかならず出す（ボタンの文字が隠れないように）
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pgui
local ui = Instance.new("Frame")
ui.BackgroundTransparency = 1
ui.Size = UDim2.fromScale(1, 1)
ui.Parent = gui
local uis = Instance.new("UIScale")
uis.Parent = ui
local function fit()
	local vp = cam.ViewportSize
	local k = math.clamp(math.min(vp.X / 900, vp.Y / 500), 0.55, 1.3)
	uis.Scale = k
	ui.Size = UDim2.fromScale(1 / k, 1 / k)
end
fit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o: GuiObject, t: number, col: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = t
	s.Color = col or Color3.fromRGB(60, 36, 18)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
end
local function txt(parent: Instance, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Font = Enum.Font.GothamBlack
	l.TextSize = ts
	l.TextColor3 = col or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.4
	l.TextStrokeColor3 = Color3.fromRGB(60, 36, 18)
	l.Parent = parent
	return l
end
local function img(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = IMG[name] or ""
	i.ScaleType = Enum.ScaleType.Fit
	i.Size = size
	i.Position = pos
	i.AnchorPoint = anchor or Vector2.zero
	i.Parent = parent
	return i
end
-- ===== UI の絵（木の枠・カード・ぷっくりボタン）=====
local SLICE = {
	ui_frame = { Rect.new(40, 40, 250, 174), 0.45 },
	ui_card = { Rect.new(24, 24, 256, 177), 0.45 },
	ui_plank = { Rect.new(30, 30, 216, 73), 0.7 },
	ui_banner = { Rect.new(52, 30, 247, 74), 0.6 },
	ui_green = { Rect.new(56, 40, 214, 70), 0 },
	ui_red = { Rect.new(56, 40, 214, 70), 0 },
	ui_yellow = { Rect.new(56, 40, 214, 70), 0 },
	ui_gray = { Rect.new(56, 40, 214, 70), 0 },
}
local function skin(o: GuiObject, name: string, scale: number?): ImageLabel?
	if not IMG[name] then
		return nil
	end
	local sl = SLICE[name]
	local i = o:FindFirstChild("Skin") :: ImageLabel?
	if not i then
		i = Instance.new("ImageLabel")
		i.Name = "Skin"
		i.BackgroundTransparency = 1
		i.Size = UDim2.fromScale(1, 1)
		i.ZIndex = -100
		i.Parent = o
		-- あとで重なり順をまとめて変えられても、絵はいつも一番下（文字を隠さない）
		local si = i :: ImageLabel
		si:GetPropertyChangedSignal("ZIndex"):Connect(function()
			if si.ZIndex ~= -100 then
				si.ZIndex = -100
			end
		end)
	end
	local im = i :: ImageLabel
	im.Image = IMG[name]
	im.ScaleType = Enum.ScaleType.Slice
	im.SliceCenter = sl[1]
	im.SliceScale = scale or sl[2]
	o.BackgroundTransparency = 1
	for _, d in o:GetChildren() do
		if d:IsA("UIStroke") or d:IsA("UIGradient") then
			d:Destroy()
		end
	end
	return im
end
local function skinBtn(b: GuiObject, l: TextLabel)
	local c = b.BackgroundColor3
	local function near(a: Color3): boolean
		return math.abs(a.R - c.R) + math.abs(a.G - c.G) + math.abs(a.B - c.B) < 0.25
	end
	local name = if near(Color3.fromRGB(110, 200, 70)) then "ui_green"
		elseif near(Color3.fromRGB(225, 60, 55)) then "ui_red"
		elseif near(Color3.fromRGB(255, 210, 40)) then "ui_yellow"
		elseif c.R == c.G and c.G == c.B or near(Color3.fromRGB(150, 150, 160)) then "ui_gray"
		else nil
	if not name then
		return
	end
	local h = b.AbsoluteSize.Y
	if h < 2 then
		h = b.Size.Y.Offset
	end
	skin(b, name, math.clamp(h / 110, 0.2, 1))
	l.TextStrokeColor3 = if name == "ui_green" then Color3.fromRGB(30, 90, 20) elseif name == "ui_red" then Color3.fromRGB(120, 20, 20) elseif name == "ui_yellow" then Color3.fromRGB(120, 70, 10) else Color3.fromRGB(70, 70, 70)
	l.TextStrokeTransparency = 0.1
	l.Position = UDim2.fromOffset(0, -2)
end
-- 押すとむにっとつぶれる
local function squish(b: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.MouseButton1Down:Connect(function()
		TS:Create(sc, TweenInfo.new(0.08), { Scale = 0.88 }):Play()
	end)
	local function up()
		TS:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
end
local function btn(parent: Instance, text: string, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.BackgroundColor3 = col
	b.Size = size
	b.Position = pos
	b.AnchorPoint = anchor or Vector2.zero
	b.Parent = parent
	round(b, 16)
	stroke(b, 3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
	g.Rotation = 90
	g.Parent = b
	local l = txt(b, UDim2.fromScale(1, 1), UDim2.new(), 24)
	l.Text = text
	skinBtn(b, l)
	squish(b)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		skinBtn(b, l)
	end)
	return b, l
end

-- 版の番号（新しい版で遊べているか見分ける用）
local verL = txt(ui, UDim2.fromOffset(80, 16), UDim2.new(0, 8, 1, -4), 12, CREAM, Vector2.new(0, 1))
verL.TextXAlignment = Enum.TextXAlignment.Left
verL.TextTransparency = 0.4
verL.Text = "v153"
-- 左上：コインと自己ベスト
local info = Instance.new("Frame")
info.BackgroundColor3 = NAVY
info.BackgroundTransparency = 0.15
info.Size = UDim2.fromOffset(220, 100)
info.Position = UDim2.fromOffset(16, 96)
info.Parent = ui
round(info, 14)
stroke(info, 3)
skin(info, "ui_plank")
img(info, "icCoin", UDim2.fromOffset(34, 34), UDim2.fromOffset(8, 4))
img(info, "icTrophy", UDim2.fromOffset(26, 26), UDim2.fromOffset(12, 42))
local coinL = txt(info, UDim2.new(1, -56, 0, 34), UDim2.fromOffset(48, 4), 26, YEL)
coinL.TextXAlignment = Enum.TextXAlignment.Left
local bestL = txt(info, UDim2.new(1, -56, 0, 26), UDim2.fromOffset(48, 42), 17, CREAM)
bestL.TextXAlignment = Enum.TextXAlignment.Left
-- のれん分けの回数（右上の小さな札）
local norenTag = txt(info, UDim2.fromOffset(64, 22), UDim2.new(1, -6, 0, -10), 14, Color3.fromRGB(80, 45, 20), Vector2.new(1, 0))
norenTag.BackgroundColor3 = YEL
norenTag.BackgroundTransparency = 0
norenTag.TextStrokeTransparency = 1
norenTag.Visible = false
round(norenTag, 8)
local incL = txt(info, UDim2.new(1, -20, 0, 24), UDim2.fromOffset(12, 70), 17, GREEN)
incL.TextXAlignment = Enum.TextXAlignment.Left
local incN = 0
local mulN = 1
local fx: any = {}
local function wasE(): number
	return if fx.we then fx.we else prof.was
end
local function laneE(): number
	return if fx.le then fx.le else prof.lane
end

local updateLane: () -> () = function() end
local openDetail: (string) -> () = function(_) end
local setGold: (number) -> () = function(_) end
local goldNow = 0
local sushiVP: (Instance, string, number, UDim2, boolean) -> ViewportFrame

-- 右：強化
local upF = Instance.new("Frame")
upF.BackgroundTransparency = 1
upF.Size = UDim2.fromOffset(450, 274)
upF.AnchorPoint = Vector2.new(0.5, 0.5)
upF.Position = UDim2.fromScale(0.5, 0.36)
upF.Visible = false
upF.Parent = ui
local upT = txt(upF, UDim2.new(1, 0, 0, 34), UDim2.new(), 26, YEL)
upT.Text = "板前道場"
upT.TextStrokeTransparency = 0
local function card(x: number, y: number, icon: string): (ImageButton, TextLabel)
	local b = Instance.new("ImageButton")
	b.BackgroundTransparency = 1
	b.Image = IMG.pnWood or ""
	b.ScaleType = Enum.ScaleType.Stretch
	b.Size = UDim2.fromOffset(220, 74)
	b.Position = UDim2.fromOffset(x, y + 40)
	b.Parent = upF
	squish(b)
	img(b, icon, UDim2.fromOffset(46, 46), UDim2.new(0, 14, 0.5, 0), Vector2.new(0, 0.5))
	local l = txt(b, UDim2.new(1, -78, 1, -10), UDim2.fromOffset(68, 5), 17, Color3.fromRGB(80, 45, 20))
	l.TextStrokeTransparency = 1
	l.RichText = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	return b, l
end
local armB, armL = card(0, 0, "icArm")
local wasB, wasL = card(230, 0, "btnWasabi")
local laneB, laneL = card(0, 80, "n_salmon")
local gateB, gateL = card(230, 80, "icPin")
local norenB, norenL = card(115, 160, "pnNoren")
norenL.Text = "のれん分け\n<font size=\"15\">2号店を出す</font>"
laneB.Activated:Connect(function()
	sfx("sfx_coin", 0.5)
	ev:FireServer({ t = "buy", k = "lane" })
end)
gateB.AutoButtonColor = false
armB.Activated:Connect(function()
	sfx("sfx_coin", 0.5)
	ev:FireServer({ t = "buy", k = "arm" })
end)
wasB.Activated:Connect(function()
	sfx("sfx_coin", 0.5)
	ev:FireServer({ t = "buy", k = "was" })
end)

-- 下：投げるボタンとゲージ
local mainB = Instance.new("ImageButton")
squish(mainB)
mainB.BackgroundTransparency = 1
mainB.Image = IMG.btnThrow or ""
mainB.ScaleType = Enum.ScaleType.Fit
mainB.Size = UDim2.fromOffset(130, 134)
mainB.AnchorPoint = Vector2.new(1, 1)
mainB.Position = UDim2.new(1, -170, 1, -40)
mainB.Parent = ui
local mainL = txt(mainB, UDim2.fromOffset(240, 34), UDim2.new(0.5, 0, 1, 2), 28, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
mainL.Text = "投げる！"
mainL.TextStrokeTransparency = 0
local function mainLook(name: string, dim: boolean)
	mainB.Image = IMG[name] or ""
	mainB.ImageColor3 = if dim then Color3.fromRGB(120, 120, 120) else Color3.new(1, 1, 1)
end
-- 縦長のパワーゲージ（屋台の右）
local gauge = Instance.new("Frame")
gauge.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
gauge.Size = UDim2.fromOffset(58, 330)
gauge.AnchorPoint = Vector2.new(0.5, 0.5)
gauge.Position = UDim2.new(0.5, 170, 0.5, -20)
gauge.Visible = false
gauge.Parent = ui
round(gauge, 16)
stroke(gauge, 5)
local needle: Frame
do
	local gGrad = Instance.new("UIGradient")
	gGrad.Rotation = 90
	gGrad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 80, 60)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(250, 200, 60)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 220, 80)), ColorSequenceKeypoint.new(0.7, Color3.fromRGB(250, 200, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 80, 60)) })
	gGrad.Parent = gauge
	gauge.BackgroundColor3 = Color3.new(1, 1, 1)
	local perfZ = Instance.new("Frame")
	perfZ.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	perfZ.BackgroundTransparency = 0.35
	perfZ.BorderSizePixel = 0
	perfZ.AnchorPoint = Vector2.new(0.5, 0.5)
	perfZ.Position = UDim2.fromScale(0.5, 0.5)
	perfZ.Size = UDim2.new(1, -6, Cfg.PERFECT_ZONE, 0)
	perfZ.Parent = gauge
	-- 完璧のところは ぴかぴか光る
	TS:Create(perfZ, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0 }):Play()
	-- うしろの木の板（メーターを目立たせる）
	local back = Instance.new("Frame")
	back.BackgroundColor3 = Color3.fromRGB(60, 36, 18)
	back.BackgroundTransparency = 0.25
	back.Size = UDim2.fromOffset(58 + 150, 330 + 90)
	back.AnchorPoint = Vector2.new(0.5, 0.5)
	back.Position = UDim2.new(0.5, 170 + 48, 0.5, -20 + 25)
	back.ZIndex = 0
	back.Visible = false
	back.Parent = ui
	round(back, 18)
	gauge:GetPropertyChangedSignal("Visible"):Connect(function()
		back.Visible = gauge.Visible
	end)
	local perfL = txt(gauge, UDim2.fromOffset(90, 30), UDim2.new(1, 10, 0.5, 0), 24, YEL, Vector2.new(0, 0.5))
	perfL.Text = "完璧！"
	perfL.TextXAlignment = Enum.TextXAlignment.Left
	perfL.TextStrokeTransparency = 0
	needle = Instance.new("Frame")
	needle.BackgroundColor3 = Color3.new(1, 1, 1)
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Size = UDim2.fromOffset(86, 16)
	needle.Position = UDim2.fromScale(0.5, 0)
	needle.Parent = gauge
	round(needle, 8)
	stroke(needle, 3)
	local gHint = txt(gauge, UDim2.fromOffset(260, 30), UDim2.new(0.5, 36, 1, 14), 22, CREAM, Vector2.new(0.5, 0))
	gHint.Text = "タップで止める！ まん中で遠くへ"
	gHint.TextStrokeTransparency = 0
end
-- 上のまん中：飛んでいるきょり
local distL = txt(ui, UDim2.fromOffset(400, 60), UDim2.new(0.5, 0, 0, 108), 36, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
distL.Visible = false
img(distL, "icPin", UDim2.fromOffset(34, 46), UDim2.new(0.5, -130, 0.5, 0), Vector2.new(0, 0.5))
-- エリアの名前の帯（アイコンつき）
local bannerF = Instance.new("ImageLabel")
bannerF.BackgroundTransparency = 1
bannerF.Image = IMG.ui_banner or ""
bannerF.ScaleType = Enum.ScaleType.Slice
bannerF.SliceCenter = Rect.new(52, 30, 247, 74)
bannerF.SliceScale = 0.45
bannerF.Size = UDim2.fromOffset(250, 40)
bannerF.AnchorPoint = Vector2.new(0.5, 0)
bannerF.Position = UDim2.new(0.5, 0, 0, 64)
bannerF.Visible = false
bannerF.Parent = ui
local bannerI = img(bannerF, "st1", UDim2.fromOffset(46, 46), UDim2.new(0, 4, 0.5, 0), Vector2.new(0, 0.5))
local areaL = txt(bannerF, UDim2.new(1, -60, 1, 0), UDim2.fromOffset(50, -1), 22, CREAM)
areaL.TextStrokeTransparency = 0
local function setBanner(ai: number)
	local a = Cfg.AREAS[ai]
	areaL.Text = a.name
	bannerI.Image = IMG[a.icon] or ""
	bannerF.Size = UDim2.fromOffset(200, 32)
	TS:Create(bannerF, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(250, 40) }):Play()
end
-- 金の皿の倍率
local mulL = txt(ui, UDim2.fromOffset(300, 28), UDim2.new(0.5, 0, 0, 150), 30, YEL, Vector2.new(0.5, 0))
mulL.Visible = false
mulL.RichText = true
mulL.Size = UDim2.fromOffset(360, 50)
local barF: Frame
local barShow: (boolean, number?) -> ()
local barSet: (number) -> ()
do
	-- 上のバー：コースのどこまで来たか（エリアごとに同じ幅）
	local END_X = Cfg.END_X
	local function prog(x: number): number
		local n = #Cfg.AREAS
		for i = n, 1, -1 do
			local a = Cfg.AREAS[i]
			if x >= a.x then
				local x1 = if Cfg.AREAS[i + 1] then Cfg.AREAS[i + 1].x else END_X
				return math.clamp((i - 1 + (x - a.x) / (x1 - a.x)) / n, 0, 1)
			end
		end
		return 0
	end
	local BAR_COL = { Color3.fromRGB(120, 200, 90), Color3.fromRGB(240, 160, 70), Color3.fromRGB(80, 170, 230), Color3.fromRGB(90, 170, 120), Color3.fromRGB(240, 180, 220), Color3.fromRGB(120, 100, 190) }
	barF = Instance.new("Frame")
	barF.BackgroundColor3 = Color3.fromRGB(60, 36, 18)
	barF.Size = UDim2.fromOffset(620, 44)
	barF.AnchorPoint = Vector2.new(0.5, 0)
	barF.Position = UDim2.new(0.5, 50, 0, 10)
	barF.Visible = false
	barF.Parent = ui
	round(barF, 12)
	stroke(barF, 4)
	for i, a in Cfg.AREAS do
		local seg = Instance.new("Frame")
		seg.BorderSizePixel = 0
		seg.BackgroundColor3 = BAR_COL[i] or Color3.new(1, 1, 1)
		seg.BackgroundTransparency = 0
		seg.Size = UDim2.new(1 / #Cfg.AREAS, -2, 1, -4)
		seg.Position = UDim2.new((i - 1) / #Cfg.AREAS, 1, 0, 2)
		seg.Name = "s" .. i
		seg.Parent = barF
		round(seg, 6)
		-- エリアのアイコン（絵がなければ名前の 1 文字目）
		if IMG[a.icon] then
			local ic = img(barF, a.icon, UDim2.fromOffset(46, 46), UDim2.new((i - 0.5) / #Cfg.AREAS, 0, 0.5, -2), Vector2.new(0.5, 0.5))
			ic.ZIndex = 2
		else
			local l = txt(barF, UDim2.fromOffset(30, 22), UDim2.new((i - 0.5) / #Cfg.AREAS, 0, 0.5, 0), 15, CREAM, Vector2.new(0.5, 0.5))
			l.Text = string.sub(a.name, 1, 3)
			l.TextStrokeTransparency = 0
			l.ZIndex = 2
		end
	end
	-- まだ行っていないところは暗く
	local barFill = Instance.new("Frame")
	barFill.BackgroundColor3 = Color3.new(0, 0, 0)
	barFill.BackgroundTransparency = 0.5
	barFill.BorderSizePixel = 0
	barFill.AnchorPoint = Vector2.new(1, 0)
	barFill.Size = UDim2.new(1, -4, 1, -4)
	barFill.Position = UDim2.new(1, -2, 0, 2)
	barFill.ZIndex = 1
	barFill.Parent = barF
	round(barFill, 6)
	local function mark(col: Color3, w: number): Frame
		local m = Instance.new("Frame")
		m.BackgroundColor3 = col
		m.BorderSizePixel = 0
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Size = UDim2.fromOffset(w + 2, 50)
		m.Position = UDim2.fromScale(0, 0.5)
		m.ZIndex = 3
		m.Parent = barF
		round(m, 2)
		return m
	end
	local barBest = mark(Color3.fromRGB(255, 205, 50), 4)
	local barGate = mark(Color3.fromRGB(225, 60, 55), 6)
	local barIcon = img(barF, "n_salmon", UDim2.fromOffset(56, 56), UDim2.fromScale(0, 0.5), Vector2.new(0.5, 0.5))
	barIcon.Name = "Icon"
	barIcon.ZIndex = 4
	function barShow(on: boolean, gateX: number?)
		barF.Visible = on
		if on and prof then
			barBest.Visible = (prof.best or 0) >= 10
			barBest.Position = UDim2.fromScale(prog(Cfg.LAUNCH.X + (prof.best or 0)), 0.5)
			barGate.Visible = gateX ~= nil and gateX < END_X
			if gateX and gateX < END_X then
				barGate.Position = UDim2.fromScale(prog(gateX), 0.5)
			end
		end
	end
	function barSet(x: number)
		local p0 = prog(x)
		barIcon.Position = UDim2.fromScale(p0, 0.5)
		barFill.Size = UDim2.new(1 - p0, -2, 1, -4)
	end
end
-- 大きな文字（パーフェクト！など）
local pop = txt(ui, UDim2.fromOffset(600, 70), UDim2.fromScale(0.5, 0.36), 46, YEL, Vector2.new(0.5, 0.5))
pop.TextTransparency = 1
pop.TextStrokeTransparency = 1
local popFx = img(ui, "fxSpark", UDim2.fromOffset(200, 200), UDim2.fromScale(0.5, 0.36), Vector2.new(0.5, 0.5))
popFx.ZIndex = 0
popFx.ImageTransparency = 1
local function popText(s: string, col: Color3?, fx: string?)
	if fx then
		popFx.Image = IMG[fx] or ""
		popFx.ImageTransparency = 0
		popFx.Size = UDim2.fromOffset(120, 120)
		popFx.Rotation = math.random(-20, 20)
		TS:Create(popFx, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(260, 260) }):Play()
		task.delay(0.6, function()
			TS:Create(popFx, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
		end)
	end
	pop.Text = s
	pop.TextColor3 = col or YEL
	pop.TextTransparency = 0
	pop.TextStrokeTransparency = 0.2
	pop.Size = UDim2.fromOffset(420, 50)
	TS:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(600, 70) }):Play()
	task.delay(0.9, function()
		if pop.Text == s then
			TS:Create(pop, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

-- 結果
local resF = Instance.new("ImageLabel")
resF.BackgroundTransparency = 1
resF.Image = IMG.pnNoren or ""
resF.ScaleType = Enum.ScaleType.Stretch
resF.Size = UDim2.fromOffset(380, 260)
resF.AnchorPoint = Vector2.new(0.5, 0.5)
resF.Position = UDim2.fromScale(0.5, 0.45)
resF.Visible = false
resF.Parent = ui
local rib = img(resF, "ribbon", UDim2.new(1, 40, 0, 84), UDim2.new(0.5, 0, 0, -30), Vector2.new(0.5, 0))
rib.ScaleType = Enum.ScaleType.Stretch
rib.ZIndex = 2
local resD = txt(rib, UDim2.new(1, 0, 0.7, 0), UDim2.fromScale(0, 0.05), 44, Color3.new(1, 1, 1))
resD.ZIndex = 3
local DARK = Color3.fromRGB(60, 40, 30)
local resW = txt(resF, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0.42, 0), 20, DARK)
local resC = txt(resF, UDim2.new(1, -40, 0, 40), UDim2.new(0, 20, 0.56, 0), 32, Color3.fromRGB(220, 130, 20))
local resB = txt(resF, UDim2.new(1, -40, 0, 26), UDim2.new(0, 20, 0.74, 0), 20, Color3.fromRGB(40, 150, 60))
-- もらったネタ（のれんの下）
local netaRow = Instance.new("Frame")
netaRow.BackgroundTransparency = 1
netaRow.Size = UDim2.new(1, 0, 0, 58)
netaRow.Position = UDim2.new(0, 0, 1, 6)
netaRow.Parent = resF
local nrl = Instance.new("UIListLayout")
nrl.FillDirection = Enum.FillDirection.Horizontal
nrl.HorizontalAlignment = Enum.HorizontalAlignment.Center
nrl.Padding = UDim.new(0, 10)
nrl.Parent = netaRow
for _, l in { resW, resC, resB } do
	l.TextStrokeTransparency = 1
end

local setBestFlag: (number) -> ()
local showCoins: (number) -> ()
do
	-- 自己ベストの旗と線（道の上）
	local bestFlag: Model? = nil
	local bestFlagAt = -1
	function setBestFlag(best: number)
		if best < 30 or math.floor(best) == bestFlagAt then
			return
		end
		bestFlagAt = math.floor(best)
		if bestFlag then
			bestFlag:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = "BestFlag"
		local x = Cfg.LAUNCH.X + best
		local function bp(size: Vector3, cf: CFrame, col: Color3, neon: boolean?)
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Size = size
			p.CFrame = cf
			p.Color = col
			p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Parent = m
		end
		local gold = Color3.fromRGB(255, 205, 50)
		bp(Vector3.new(0.6, 0.12, 16), CFrame.new(x, 0.2, 0), gold, true)
		bp(Vector3.new(0.35, 9, 0.35), CFrame.new(x, 4.5, -8.6), Color3.fromRGB(240, 240, 235))
		bp(Vector3.new(0.15, 2.4, 3.6), CFrame.new(x, 7.6, -6.7), gold)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(160, 36)
		bb.StudsOffsetWorldSpace = Vector3.new(x, 10.6, -8.6)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 300
		bb.Parent = m
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = gold
		l.TextStrokeTransparency = 0.2
		l.TextStrokeColor3 = Color3.fromRGB(80, 45, 20)
		l.Text = "自己ベスト " .. math.floor(best) .. "m"
		l.Parent = bb
		m.Parent = workspace
		bestFlag = m
	end
	-- コインはカウントアップで増える
	local coinShown = -1
	local coinTw: Tween? = nil
	local coinNV = Instance.new("NumberValue")
	coinNV.Changed:Connect(function(v)
		coinL.Text = "コイン " .. Cfg.fmt(v + 0.5)
	end)
	function showCoins(n: number)
		if coinShown < 0 or n < coinShown then
			coinShown = n
			coinNV.Value = n
			coinL.Text = "コイン " .. Cfg.fmt(n)
			return
		end
		if n == coinShown then
			return
		end
		coinShown = n
		if coinTw then
			coinTw:Cancel()
		end
		coinTw = TS:Create(coinNV, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Value = n })
		coinTw:Play()
	end
end
local function draw()
	if not prof or not prof.gate then
		coinL.Text = "読み込み中…"
		return
	end
	showCoins(prof.coins)
	setBestFlag(prof.best or 0)
	bestL.Text = "自己ベスト " .. math.floor(prof.best) .. " m"
	norenTag.Visible = (prof.noren or 0) > 0
	norenTag.Text = (prof.noren + 1) .. "号店"
	if prof.arm >= Cfg.ARM_MAX then
		armL.Text = "うで力 Lv" .. prof.arm .. "\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.armCost(prof.arm)
		armL.Text = "うで力 Lv" .. prof.arm .. " → " .. (prof.arm + 1) .. "\n<font size=\"15\">" .. Cfg.fmt(c) .. " コイン</font>"
		armB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	if prof.was >= Cfg.WAS_MAX then
		wasL.Text = "わさび " .. (prof.was + 1) .. "回\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.wasCost(prof.was)
		wasL.Text = "わさび " .. (prof.was + 1) .. " → " .. (prof.was + 2) .. "回\n<font size=\"15\">" .. c .. " コイン</font>"
		wasB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	local plates = Cfg.LANE_START + prof.lane
	if prof.lane >= Cfg.LANE_MAX then
		laneL.Text = "下駄 " .. plates .. "まい\n<font size=\"15\">さいこう！</font>"
	else
		local c = Cfg.laneCost(prof.lane)
		laneL.Text = "下駄 " .. plates .. " → " .. (plates + 1) .. "\n<font size=\"15\">" .. Cfg.fmt(c) .. " コイン</font>"
		laneB.ImageColor3 = if prof.coins >= c then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	end
	if prof.gate >= #Cfg.AREAS then
		gateL.Text = "ステージ\n<font size=\"15\">ぜんぶ行った！</font>"
	else
		local c = Cfg.GATE_COST[prof.gate + 1]
		local _ = c
		gateL.Text = "つぎは " .. Cfg.AREAS[prof.gate + 1].name .. "\n<font size=\"15\">" .. math.floor(Cfg.AREAS[prof.gate + 1].x - Cfg.LAUNCH.X) .. " m まで飛ぼう</font>"
		gateB.ImageColor3 = Color3.new(1, 1, 1)
	end
	incL.Text = "下駄の寿司 +" .. Cfg.fmt(incN) .. " / 秒"
	norenL.Text = "のれん分け\n<font size=\"15\">" .. ((prof.noren or 0) + 2) .. "号店を出す</font>"
	norenB.ImageColor3 = if prof.gate >= Cfg.NOREN_GATE then Color3.new(1, 1, 1) else Color3.fromRGB(150, 140, 140)
	-- 開けたゲートは通れる（見えなくする）
	local w = workspace:FindFirstChild("SF_World")
	local gf = w and w:FindFirstChild("Gates")
	if gf then
		for i = 2, #Cfg.AREAS do
			local g = gf:FindFirstChild("g" .. i)
			if g then
				for _, nm in { "Barrier", "Lock" } do
					local b = g:FindFirstChild(nm)
					if b and b:IsA("BasePart") then
						b.LocalTransparencyModifier = if i <= prof.gate then 1 else 0
						for _, d in b:GetChildren() do
							if d:IsA("SurfaceGui") then
								d.Enabled = i > prof.gate
							elseif d:IsA("BillboardGui") then
								-- 文字は次のゲートだけ
								d.Enabled = i == prof.gate + 1
							end
						end
					end
				end
			end
		end
	end
	updateLane()
end
draw()

-- ===== 寿司（部品で作る）=====
-- ネタごとの見た目（色・のりを巻くか）
type Look = { c: Color3, rice: Color3?, nori: boolean?, mat: Enum.Material?, small: boolean? }
local LOOK: { [string]: Look } = {
	tamago = { c = Color3.fromRGB(250, 210, 70), mat = Enum.Material.SmoothPlastic },
	kappa = { c = Color3.fromRGB(110, 180, 60), nori = true, small = true },
	inari = { c = Color3.fromRGB(190, 125, 55), rice = Color3.fromRGB(200, 135, 65), mat = Enum.Material.SmoothPlastic },
	salmon = { c = Color3.fromRGB(250, 130, 80) },
	ebi = { c = Color3.fromRGB(255, 120, 90) },
	ika = { c = Color3.fromRGB(245, 245, 238) },
	maguro = { c = Color3.fromRGB(215, 40, 60) },
	hamachi = { c = Color3.fromRGB(245, 195, 175) },
	tako = { c = Color3.fromRGB(175, 50, 80) },
	otoro = { c = Color3.fromRGB(245, 150, 165) },
	uni = { c = Color3.fromRGB(240, 170, 40), nori = true, small = true },
	ikura = { c = Color3.fromRGB(245, 90, 30), nori = true, small = true, mat = Enum.Material.Neon },
	natto = { c = Color3.fromRGB(170, 120, 50), nori = true, small = true },
	corn = { c = Color3.fromRGB(250, 215, 60), nori = true, small = true },
	tunamayo = { c = Color3.fromRGB(240, 225, 200), nori = true, small = true },
	hamburg = { c = Color3.fromRGB(120, 70, 40), mat = Enum.Material.SmoothPlastic },
	aburi = { c = Color3.fromRGB(250, 140, 85) },
	aji = { c = Color3.fromRGB(190, 195, 205) },
	hotate = { c = Color3.fromRGB(250, 240, 225) },
	kanikama = { c = Color3.fromRGB(250, 245, 240), mat = Enum.Material.SmoothPlastic },
	amaebi = { c = Color3.fromRGB(255, 160, 150) },
	tai = { c = Color3.fromRGB(250, 235, 230) },
	engawa = { c = Color3.fromRGB(245, 238, 225) },
	negitoro = { c = Color3.fromRGB(235, 120, 140), nori = true, small = true },
	buri = { c = Color3.fromRGB(240, 185, 170) },
	unagi = { c = Color3.fromRGB(140, 80, 40), mat = Enum.Material.SmoothPlastic },
	anago = { c = Color3.fromRGB(175, 120, 70), mat = Enum.Material.SmoothPlastic },
	chutoro = { c = Color3.fromRGB(230, 95, 110) },
	kani = { c = Color3.fromRGB(250, 240, 235) },
	nodoguro = { c = Color3.fromRGB(250, 225, 215) },
	kinme = { c = Color3.fromRGB(250, 230, 220) },
	hoshi = { c = Color3.fromRGB(80, 60, 160), nori = true, small = true, mat = Enum.Material.Neon },
	tsukimi = { c = Color3.fromRGB(255, 200, 60), nori = true, small = true },
	kinpaku = { c = Color3.fromRGB(245, 150, 165) },
	-- クリスマス限定
	xchicken = { c = Color3.fromRGB(165, 90, 35), mat = Enum.Material.SmoothPlastic },
	xichigo = { c = Color3.fromRGB(252, 248, 240), mat = Enum.Material.SmoothPlastic },
	xsanta = { c = Color3.fromRGB(215, 40, 60) },
}
local function faceGui(p: BasePart, face: Enum.NormalId, ghost: boolean)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 100
	sg.Parent = p
	local fi = Instance.new("ImageLabel")
	fi.Name = "Face"
	fi.BackgroundTransparency = 1
	fi.Image = (if p.Parent and p.Parent:GetAttribute("FaceB") then IMG.faceb1 else nil) or IMG.face1 or ""
	fi.ScaleType = Enum.ScaleType.Fit
	fi.AnchorPoint = Vector2.new(0.5, 0.5)
	fi.Position = UDim2.fromScale(0.5, 0.52)
	fi.Size = UDim2.fromScale(0.92, 0.92)
	fi.ImageTransparency = if ghost then 0.5 else 0
	fi.Parent = sg
end
local function makeSushi(ghost: boolean, id: string?, bothSides: boolean?): Model
	local lk = LOOK[id or "maguro"] or LOOK.maguro
	local m = Instance.new("Model")
	m.Name = "Sushi"
	local rice = Instance.new("Part")
	rice.Name = "Rice"
	rice.Size = Vector3.new(2.8, 1.4, 1.6)
	rice.Color = lk.rice or Color3.fromRGB(252, 250, 242)
	rice.Material = Enum.Material.SmoothPlastic
	rice.Anchored, rice.CanCollide, rice.CanQuery, rice.CanTouch = true, false, false, false
	rice.Parent = m
	local neta = Instance.new("Part")
	neta.Name = "Neta"
	neta.Size = if lk.small then Vector3.new(2.5, 0.5, 1.3) else Vector3.new(3.3, 0.55, 1.8)
	neta.Color = lk.c
	neta.Material = lk.mat or Enum.Material.Glass
	neta.Reflectance = 0.15
	neta.Anchored, neta.CanCollide, neta.CanQuery, neta.CanTouch = true, false, false, false
	neta.Parent = m
	m.PrimaryPart = rice
	-- ネタの作りこみ（Off = シャリから見た位置。placeSushi で並べる）
	do
		local function add(sz: Vector3, col: Color3, off: CFrame, mat: Enum.Material?, ball: boolean?)
			local d = Instance.new("Part")
			d.Name = "Deco"
			d.Size = sz
			d.Color = col
			d.Material = mat or Enum.Material.SmoothPlastic
			if ball then
				-- だ円の玉（Ball だと 同じ大きさの 丸になってしまうので メッシュで）
				local sp = Instance.new("SpecialMesh")
				sp.MeshType = Enum.MeshType.Sphere
				sp.Parent = d
			end
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			d:SetAttribute("Off", off)
			d.Parent = m
			return d
		end
		local TOP = 0.95 + neta.Size.Y / 2
		local function stripes(n: number, col: Color3, ang: number, w: number)
			for i = 1, n do
				local x = -1.3 + (i - 0.5) * (2.6 / n)
				add(Vector3.new(w, 0.04, 1.6), col, CFrame.new(x, TOP + 0.01, 0) * CFrame.Angles(0, math.rad(ang), 0))
			end
		end
		local k = id or "maguro"
		if k == "tamago" then
			neta.Size = Vector3.new(3.0, 0.85, 1.7)
			TOP = 0.95 + 0.85 / 2
			-- 焼き目と のりの帯
			add(Vector3.new(2.9, 0.05, 1.6), Color3.fromRGB(225, 160, 50), CFrame.new(0, TOP + 0.01, 0))
			stripes(4, Color3.fromRGB(190, 120, 40), 0, 0.08)
			add(Vector3.new(0.55, 0.95, 1.78), Color3.fromRGB(30, 45, 30), CFrame.new(0, 0.95, 0))
		elseif k == "kappa" then
			-- 白いシャリの上に きゅうり
			neta.Color = Color3.fromRGB(250, 248, 240)
			neta.Material = Enum.Material.SmoothPlastic
			for i = -1, 1 do
				add(Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(70, 150, 50), CFrame.new(i * 0.75, TOP + 0.15, 0))
				add(Vector3.new(0.3, 0.6, 0.3), Color3.fromRGB(190, 230, 140), CFrame.new(i * 0.75, TOP + 0.16, 0))
			end
		elseif k == "inari" then
			-- ふくろの口（ひだ）
			neta.Material = Enum.Material.Fabric
			neta.Size = Vector3.new(2.9, 0.7, 1.7)
			TOP = 0.95 + 0.35
			add(Vector3.new(2.7, 0.25, 0.35), Color3.fromRGB(150, 90, 35), CFrame.new(0, TOP + 0.05, -0.5), Enum.Material.Fabric)
			add(Vector3.new(2.7, 0.25, 0.35), Color3.fromRGB(150, 90, 35), CFrame.new(0, TOP + 0.05, 0.5), Enum.Material.Fabric)
			for i = -1, 1 do
				add(Vector3.new(0.12, 0.3, 1.4), Color3.fromRGB(165, 100, 40), CFrame.new(i * 0.8, TOP + 0.08, 0), Enum.Material.Fabric)
			end
		elseif k == "salmon" then
			-- 白い脂のすじ（ななめ）
			stripes(5, Color3.fromRGB(255, 235, 215), 35, 0.13)
		elseif k == "ebi" then
			-- しまもよう と しっぽ
			neta.Color = Color3.fromRGB(255, 225, 200)
			stripes(5, Color3.fromRGB(240, 85, 45), 0, 0.22)
			add(Vector3.new(0.9, 0.12, 0.7), Color3.fromRGB(235, 70, 40), CFrame.new(1.95, TOP, -0.3) * CFrame.Angles(0, math.rad(-30), math.rad(15)))
			add(Vector3.new(0.9, 0.12, 0.7), Color3.fromRGB(235, 70, 40), CFrame.new(1.95, TOP, 0.3) * CFrame.Angles(0, math.rad(30), math.rad(15)))
		elseif k == "ika" then
			-- すきとおった白に 細かい切れ目
			neta.Reflectance = 0.3
			stripes(9, Color3.fromRGB(215, 220, 225), 50, 0.04)
		elseif k == "maguro" then
			-- 赤身のすじ
			stripes(4, Color3.fromRGB(180, 25, 45), 30, 0.06)
		elseif k == "hamachi" then
			-- 血合い（赤茶の帯）
			add(Vector3.new(3.2, 0.05, 0.4), Color3.fromRGB(170, 70, 70), CFrame.new(0, TOP + 0.01, -0.6))
			stripes(4, Color3.fromRGB(255, 225, 210), 30, 0.08)
		elseif k == "tako" then
			-- 白い身に 赤むらさきのふち と きゅうばん
			neta.Color = Color3.fromRGB(250, 235, 235)
			add(Vector3.new(3.3, 0.6, 0.35), Color3.fromRGB(165, 45, 80), CFrame.new(0, 0.97, -0.75))
			for i = 0, 3 do
				add(Vector3.new(0.38, 0.38, 0.38), Color3.fromRGB(240, 200, 210), CFrame.new(-1.2 + i * 0.8, TOP + 0.05, -0.75), nil, true)
			end
		elseif k == "otoro" then
			-- 白いさし（脂）がたっぷり
			stripes(8, Color3.fromRGB(255, 240, 240), 40, 0.1)
		elseif k == "uni" or k == "ikura" or k == "natto" or k == "corn" or k == "tunamayo" or k == "negitoro" or k == "hoshi" or k == "tsukimi" then
			-- ===== 軍艦：のりの つつの中に シャリ、その上に こんもり のせもの =====
			neta.Size = Vector3.new(0.05, 0.05, 0.05)
			neta.Transparency = 1
			neta:SetAttribute("Hid", true)
			local R = 1.1 -- のりの ふちの 高さ
			-- のりの内がわに 見える シャリの ふち
			add(Vector3.new(2.6, 0.1, 1.4), Color3.fromRGB(252, 250, 242), CFrame.new(0, R + 0.01, 0)):SetAttribute("Of", "Rice")
			local function rnd(i: number, a: number): number
				return math.sin(i * 12.9898 + a * 78.233) * 0.5
			end
			-- 土台の 山（つつから もり上がる）
			local function mound(col: Color3, h: number, mat: Enum.Material?)
				add(Vector3.new(2.45, h, 1.3), col, CFrame.new(0, R + h * 0.22, 0), mat, true)
			end
			-- つぶを 山の形に つむ（まん中ほど 高い）
			local function grains(n: number, sz: Vector3, col: (number) -> Color3, mat: Enum.Material?, h: number): { BasePart }
				local out = {}
				for i = 0, n - 1 do
					local x = rnd(i, 1) * 2.1
					local z = rnd(i, 2) * 1.0
					local up = h * (1 - (x / 1.25) ^ 2) * (1 - (z / 0.75) ^ 2)
					local d = add(sz, col(i), CFrame.new(x, R + 0.12 + math.max(0, up), z) * CFrame.Angles(rnd(i, 3), rnd(i, 4) * 6, rnd(i, 5)), mat, true)
					table.insert(out, d)
				end
				return out
			end
			-- きゅうりの 輪切り（かざり）
			local function kyuri(x: number)
				add(Vector3.new(0.7, 0.1, 0.7), Color3.fromRGB(60, 130, 45), CFrame.new(x, R + 0.35, -0.35) * CFrame.Angles(math.rad(-55), 0, 0), nil, true)
				add(Vector3.new(0.55, 0.11, 0.55), Color3.fromRGB(200, 235, 150), CFrame.new(x, R + 0.355, -0.345) * CFrame.Angles(math.rad(-55), 0, 0), nil, true)
			end
			-- ねぎ（小さな 緑の輪）
			local function negi(n: number, h: number)
				for i = 0, n - 1 do
					add(Vector3.new(0.2, 0.07, 0.2), if i % 3 == 0 then Color3.fromRGB(190, 230, 120) else Color3.fromRGB(80, 170, 60), CFrame.new(rnd(i, 7) * 1.6, R + h + rnd(i, 8) * 0.08, rnd(i, 9) * 0.7) * CFrame.Angles(rnd(i, 3), 0, rnd(i, 4)), nil, true)
				end
			end
			if k == "uni" then
				mound(Color3.fromRGB(235, 150, 35), 0.55)
				-- 舌の形の うに（ほそながい ふくらみ）
				for i = 0, 6 do
					local x = -1.05 + i * 0.35
					local z = if i % 2 == 0 then -0.22 else 0.22
					add(Vector3.new(0.5, 0.42, 1.05), Color3.fromRGB(245, 165 + (i % 3) * 12, 40 + (i % 2) * 10), CFrame.new(x, R + 0.3 + (1 - math.abs(x)) * 0.1, z) * CFrame.Angles(0, math.rad(15 - (i % 3) * 15), math.rad(10)), Enum.Material.SmoothPlastic, true).Reflectance = 0.08
				end
				kyuri(-1.0)
			elseif k == "ikura" then
				mound(Color3.fromRGB(230, 70, 20), 0.5, Enum.Material.Glass)
				for _, d in grains(22, Vector3.new(0.4, 0.4, 0.4), function(i)
					return Color3.fromRGB(250, 85 + (i % 3) * 12, 20)
				end, Enum.Material.Glass, 0.3) do
					d.Reflectance = 0.35
				end
				kyuri(-1.0)
			elseif k == "natto" then
				mound(Color3.fromRGB(150, 100, 40), 0.5)
				for _, d in grains(22, Vector3.new(0.42, 0.3, 0.32), function(i)
					return Color3.fromRGB(165 + (i % 3) * 10, 110 + (i % 2) * 10, 45)
				end, Enum.Material.SmoothPlastic, 0.28) do
					d.Reflectance = 0.15
				end
				negi(7, 0.42)
				-- からし
				add(Vector3.new(0.35, 0.18, 0.3), Color3.fromRGB(240, 200, 50), CFrame.new(0.8, R + 0.42, 0.25), nil, true)
			elseif k == "corn" then
				mound(Color3.fromRGB(255, 250, 230), 0.55)
				grains(26, Vector3.new(0.3, 0.26, 0.28), function(i)
					return Color3.fromRGB(250, 205 + (i % 3) * 12, 45)
				end, Enum.Material.SmoothPlastic, 0.3)
				-- マヨの すじ
				for i = 0, 2 do
					add(Vector3.new(2.0, 0.08, 0.12), Color3.fromRGB(255, 252, 235), CFrame.new(0, R + 0.5, -0.4 + i * 0.4) * CFrame.Angles(0, math.rad(15), 0), nil, true)
				end
			elseif k == "tunamayo" then
				mound(Color3.fromRGB(230, 215, 185), 0.75)
				-- ほぐした ツナの かたまり
				grains(9, Vector3.new(0.7, 0.35, 0.5), function(i)
					return Color3.fromRGB(225 - (i % 3) * 10, 200 - (i % 3) * 12, 165)
				end, Enum.Material.SmoothPlastic, 0.3)
				for i = 0, 2 do
					add(Vector3.new(1.9, 0.08, 0.12), Color3.fromRGB(255, 252, 235), CFrame.new(0, R + 0.55, -0.35 + i * 0.35) * CFrame.Angles(0, math.rad(-15), 0), nil, true)
				end
				negi(4, 0.6)
			elseif k == "negitoro" then
				mound(Color3.fromRGB(230, 110, 135), 0.8)
				grains(10, Vector3.new(0.65, 0.3, 0.5), function(i)
					return Color3.fromRGB(235 + (i % 2) * 10, 115 + (i % 3) * 12, 140)
				end, Enum.Material.SmoothPlastic, 0.3)
				negi(14, 0.6)
			elseif k == "hoshi" then
				mound(Color3.fromRGB(60, 40, 130), 0.5, Enum.Material.Neon)
				local cols = { Color3.fromRGB(255, 230, 90), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 140, 220), Color3.fromRGB(200, 150, 255) }
				grains(18, Vector3.new(0.38, 0.38, 0.38), function(i)
					return cols[(i % 4) + 1]
				end, Enum.Material.Neon, 0.3)
			else
				-- 月見：まぐろの たたきに うずらの 黄身
				mound(Color3.fromRGB(205, 40, 60), 0.75)
				grains(10, Vector3.new(0.65, 0.3, 0.5), function(i)
					return Color3.fromRGB(215 + (i % 2) * 15, 45, 65)
				end, Enum.Material.SmoothPlastic, 0.25)
				add(Vector3.new(0.95, 0.6, 0.95), Color3.fromRGB(255, 185, 25), CFrame.new(0, R + 0.6, 0), Enum.Material.Glass, true).Reflectance = 0.3
				add(Vector3.new(0.25, 0.12, 0.2), Color3.fromRGB(255, 245, 210), CFrame.new(-0.2, R + 0.87, -0.2), Enum.Material.Neon, true)
				negi(5, 0.55)
			end
		elseif k == "hamburg" then
			-- ハンバーグに デミグラスと マヨ
			neta.Size = Vector3.new(3.0, 0.8, 1.7)
			TOP = 0.95 + 0.4
			add(Vector3.new(2.8, 0.08, 1.5), Color3.fromRGB(90, 40, 20), CFrame.new(0, TOP + 0.02, 0))
			stripes(3, Color3.fromRGB(255, 250, 230), 20, 0.1)
		elseif k == "aburi" then
			-- とろけた チーズと こげめ
			stripes(4, Color3.fromRGB(255, 235, 215), 35, 0.1)
			add(Vector3.new(2.6, 0.12, 1.4), Color3.fromRGB(255, 220, 90), CFrame.new(0, TOP + 0.05, 0))
			for i = 0, 3 do
				add(Vector3.new(0.4, 0.05, 0.4), Color3.fromRGB(150, 80, 30), CFrame.new(-1 + i * 0.7, TOP + 0.12, (i % 2) * 0.4 - 0.2))
			end
		elseif k == "aji" then
			-- 銀の皮と しょうが・ねぎ
			add(Vector3.new(3.2, 0.05, 0.6), Color3.fromRGB(110, 130, 160), CFrame.new(0, TOP + 0.01, -0.5), Enum.Material.Metal)
			add(Vector3.new(0.6, 0.25, 0.5), Color3.fromRGB(250, 220, 170), CFrame.new(0.2, TOP + 0.12, 0.2), nil, true)
			add(Vector3.new(0.25, 0.12, 0.25), Color3.fromRGB(90, 180, 60), CFrame.new(0.6, TOP + 0.2, 0.1))
		elseif k == "hotate" then
			-- ぶあつい 貝柱
			neta.Size = Vector3.new(2.6, 0.75, 1.6)
			TOP = 0.95 + 0.37
			stripes(3, Color3.fromRGB(235, 225, 205), 90, 0.05)
		elseif k == "kanikama" then
			add(Vector3.new(3.3, 0.08, 0.7), Color3.fromRGB(230, 50, 40), CFrame.new(0, TOP + 0.02, -0.5))
			stripes(6, Color3.fromRGB(240, 235, 225), 0, 0.04)
		elseif k == "amaebi" then
			stripes(3, Color3.fromRGB(255, 125, 120), 0, 0.2)
			for _, z in { -0.3, 0.3 } do
				add(Vector3.new(0.9, 0.12, 0.6), Color3.fromRGB(240, 80, 70), CFrame.new(1.9, TOP, z) * CFrame.Angles(0, math.rad(z * 100), math.rad(15)))
			end
		elseif k == "tai" or k == "kinme" or k == "nodoguro" then
			-- 皮のふち（たい：ピンク、金目・のどぐろ：赤）
			local edge = if k == "tai" then Color3.fromRGB(240, 150, 160) else Color3.fromRGB(220, 50, 45)
			add(Vector3.new(3.3, 0.06, 0.45), edge, CFrame.new(0, TOP + 0.01, -0.68))
			stripes(4, Color3.fromRGB(255, 245, 240), 30, 0.06)
			if k == "nodoguro" then
				for i = 0, 2 do
					add(Vector3.new(0.45, 0.04, 0.45), Color3.fromRGB(140, 70, 30), CFrame.new(-0.8 + i * 0.8, TOP + 0.03, 0.2))
				end
			end
		elseif k == "engawa" then
			stripes(10, Color3.fromRGB(230, 220, 200), 0, 0.04)
		elseif k == "buri" then
			add(Vector3.new(3.2, 0.05, 0.45), Color3.fromRGB(160, 60, 60), CFrame.new(0, TOP + 0.01, -0.6))
			stripes(5, Color3.fromRGB(255, 230, 220), 30, 0.08)
		elseif k == "unagi" or k == "anago" then
			-- やき目と たれ、のりの帯
			neta.Reflectance = 0.25
			stripes(5, if k == "unagi" then Color3.fromRGB(80, 40, 15) else Color3.fromRGB(130, 80, 40), 0, 0.12)
			add(Vector3.new(0.5, 1.0, 1.75), Color3.fromRGB(30, 45, 30), CFrame.new(0, 0.95, 0))
		elseif k == "chutoro" then
			stripes(6, Color3.fromRGB(255, 200, 205), 40, 0.08)
		elseif k == "kani" then
			stripes(5, Color3.fromRGB(235, 70, 50), 0, 0.14)
		elseif k == "kinpaku" then
			-- 大トロに 金ぱく
			stripes(8, Color3.fromRGB(255, 240, 240), 40, 0.1)
			for i = 0, 5 do
				add(Vector3.new(0.45, 0.04, 0.45), Color3.fromRGB(255, 210, 60), CFrame.new(-1.1 + i * 0.45, TOP + 0.05, (i % 2) * 0.5 - 0.25) * CFrame.Angles(0, math.rad(i * 30), 0), Enum.Material.Neon)
			end
		elseif k == "xchicken" then
			-- てりやきの ローストチキン：照り・焼き目・ほねと 赤いリボン
			neta.Size = Vector3.new(3.0, 0.9, 1.7)
			TOP = 0.95 + 0.45
			neta.Reflectance = 0.2
			stripes(4, Color3.fromRGB(110, 55, 20), 20, 0.1)
			add(Vector3.new(1.0, 0.28, 0.28), Color3.fromRGB(250, 245, 230), CFrame.new(1.85, TOP - 0.15, 0) * CFrame.Angles(0, 0, math.rad(12)), nil, true)
			add(Vector3.new(0.4, 0.42, 0.42), Color3.fromRGB(250, 245, 230), CFrame.new(2.35, TOP - 0.05, 0), nil, true)
			add(Vector3.new(0.2, 0.36, 0.36), Color3.fromRGB(220, 30, 40), CFrame.new(1.55, TOP - 0.12, 0), Enum.Material.Fabric)
			add(Vector3.new(0.25, 0.08, 0.25), Color3.fromRGB(80, 160, 60), CFrame.new(-0.6, TOP + 0.03, 0.3))
		elseif k == "xichigo" then
			-- ショートケーキふう：生クリームの ネタに いちごと ミントの葉
			neta.Size = Vector3.new(2.9, 0.9, 1.7)
			TOP = 0.95 + 0.45
			add(Vector3.new(2.9, 0.12, 1.72), Color3.fromRGB(240, 90, 110), CFrame.new(0, 0.95 + 0.25, 0))
			for i = -1, 1 do
				add(Vector3.new(0.6, 0.55, 0.6), Color3.fromRGB(230, 30, 50), CFrame.new(i * 0.85, TOP + 0.25, 0), Enum.Material.SmoothPlastic, true).Reflectance = 0.15
				add(Vector3.new(0.3, 0.1, 0.18), Color3.fromRGB(70, 170, 60), CFrame.new(i * 0.85, TOP + 0.55, 0))
				add(Vector3.new(0.45, 0.25, 0.45), Color3.new(1, 1, 1), CFrame.new(i * 0.85 + 0.42, TOP + 0.08, 0.35), nil, true)
			end
		elseif k == "xsanta" then
			-- まぐろに サンタの ぼうし
			stripes(4, Color3.fromRGB(180, 25, 45), 30, 0.06)
			add(Vector3.new(1.6, 0.3, 1.2), Color3.new(1, 1, 1), CFrame.new(-0.5, TOP + 0.12, 0), Enum.Material.Fabric, true)
			add(Vector3.new(1.2, 0.7, 0.9), Color3.fromRGB(220, 30, 40), CFrame.new(-0.4, TOP + 0.55, 0) * CFrame.Angles(0, 0, math.rad(-15)), Enum.Material.Fabric, true)
			add(Vector3.new(0.6, 0.5, 0.5), Color3.fromRGB(220, 30, 40), CFrame.new(0.05, TOP + 0.85, 0) * CFrame.Angles(0, 0, math.rad(-40)), Enum.Material.Fabric, true)
			add(Vector3.new(0.38, 0.38, 0.38), Color3.new(1, 1, 1), CFrame.new(0.38, TOP + 0.85, 0), Enum.Material.Fabric, true)
		elseif Cfg.NETA_BY[k] and Cfg.NETA_BY[k].side then
			-- ===== サイドメニュー：本体（顔がつく）＋ のせもの =====
			neta.Size = Vector3.new(0.05, 0.05, 0.05)
			neta.Transparency = 1
			neta:SetAttribute("Hid", true)
			m:SetAttribute("Side", true)
			local function body(sz: Vector3, col: Color3, mat: Enum.Material?, r: number?)
				rice.Size = sz
				rice.Color = col
				rice.Material = mat or Enum.Material.SmoothPlastic
				m:SetAttribute("RR", r or 0.42)
				return sz.Y / 2
			end
			local W = Color3.new(1, 1, 1)
			-- 中身の絵（上から見た図）を 上の面に はる
			local function topImg(pt: BasePart): boolean
				local img = (IMG :: any)["top_" .. k]
				if not img then
					return false
				end
				local dc = Instance.new("Decal")
				dc.Face = Enum.NormalId.Top
				dc.Texture = img
				dc.Parent = pt
				return true
			end
			if k == "miso" or k == "arajiru" or k == "udon" or k == "ramen" or k == "ikuradon" then
				-- おわん・どんぶり
				local bowl = ({ miso = Color3.fromRGB(150, 30, 30), arajiru = Color3.fromRGB(90, 55, 30), udon = Color3.fromRGB(40, 60, 120), ramen = Color3.fromRGB(200, 40, 40), ikuradon = Color3.fromRGB(30, 25, 25) })[k]
				local wide = k ~= "miso" and k ~= "arajiru"
				local T = body(if wide then Vector3.new(2.8, 1.5, 2.6) else Vector3.new(2.5, 1.4, 2.3), bowl, Enum.Material.SmoothPlastic, 0.55)
				add(Vector3.new(if wide then 2.85 else 2.55, 0.14, if wide then 2.65 else 2.35), Color3.fromRGB(235, 200, 90), CFrame.new(0, T - 0.12, 0))
				local soup = ({ miso = Color3.fromRGB(190, 130, 60), arajiru = Color3.fromRGB(230, 210, 170), udon = Color3.fromRGB(210, 160, 90), ramen = Color3.fromRGB(225, 170, 80), ikuradon = Color3.fromRGB(250, 250, 245) })[k]
				local sp = add(Vector3.new(if wide then 2.6 else 2.3, 0.08, if wide then 2.4 else 2.1), soup, CFrame.new(0, T + 0.02, 0))
				if topImg(sp) then
					sp.Color = bowl
				elseif k == "miso" then
					for i = 0, 2 do
						add(Vector3.new(0.4, 0.3, 0.4), W, CFrame.new(-0.7 + i * 0.7, T + 0.12, (i % 2) * 0.4 - 0.2))
					end
					add(Vector3.new(0.9, 0.06, 0.3), Color3.fromRGB(40, 90, 40), CFrame.new(0.3, T + 0.08, 0.3) * CFrame.Angles(0, 0.6, 0))
					add(Vector3.new(0.2, 0.08, 0.2), Color3.fromRGB(90, 180, 60), CFrame.new(-0.3, T + 0.1, 0.4))
				elseif k == "arajiru" then
					add(Vector3.new(1.2, 0.35, 0.6), Color3.fromRGB(245, 200, 190), CFrame.new(-0.3, T + 0.15, 0), nil, true)
					add(Vector3.new(0.9, 0.12, 0.12), Color3.fromRGB(240, 240, 230), CFrame.new(0.6, T + 0.18, 0.2) * CFrame.Angles(0, 0.5, 0))
					add(Vector3.new(0.2, 0.08, 0.2), Color3.fromRGB(90, 180, 60), CFrame.new(0.2, T + 0.1, -0.4))
				elseif k == "udon" then
					for i = 0, 5 do
						add(Vector3.new(2.4, 0.16, 0.16), Color3.fromRGB(250, 248, 235), CFrame.new(0, T + 0.1, -0.6 + i * 0.24) * CFrame.Angles(0, 0, math.sin(i) * 0.08))
					end
					add(Vector3.new(0.8, 0.3, 0.25), W, CFrame.new(0.7, T + 0.25, 0.3))
					add(Vector3.new(0.8, 0.12, 0.26), Color3.fromRGB(240, 110, 140), CFrame.new(0.7, T + 0.4, 0.3))
					add(Vector3.new(0.2, 0.08, 0.2), Color3.fromRGB(90, 180, 60), CFrame.new(-0.6, T + 0.22, 0.4))
				elseif k == "ramen" then
					for i = 0, 5 do
						add(Vector3.new(2.4, 0.15, 0.15), Color3.fromRGB(245, 215, 110), CFrame.new(0, T + 0.1, -0.6 + i * 0.24) * CFrame.Angles(0, 0, math.sin(i * 2) * 0.12))
					end
					add(Vector3.new(0.15, 1.0, 1.0), Color3.fromRGB(190, 120, 90), CFrame.new(-0.7, T + 0.3, 0.1) * CFrame.Angles(0, 0, 1.3), nil, true)
					add(Vector3.new(0.7, 0.5, 0.7), W, CFrame.new(0.5, T + 0.25, 0.3), nil, true)
					add(Vector3.new(0.4, 0.3, 0.4), Color3.fromRGB(255, 180, 40), CFrame.new(0.5, T + 0.42, 0.35), nil, true)
					add(Vector3.new(0.9, 1.0, 0.06), Color3.fromRGB(30, 45, 30), CFrame.new(0.2, T + 0.5, -0.75))
					add(Vector3.new(0.5, 0.1, 0.5), Color3.fromRGB(255, 240, 245), CFrame.new(1.0, T + 0.15, -0.2))
				else
					-- いくら丼
					for i = 0, 13 do
						add(Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(250, 80, 20), CFrame.new(-1.0 + (i % 7) * 0.33, T + 0.18, if i < 7 then -0.3 else 0.3), Enum.Material.Glass, true)
					end
					add(Vector3.new(0.7, 0.05, 0.5), Color3.fromRGB(70, 150, 60), CFrame.new(0.9, T + 0.2, -0.5) * CFrame.Angles(0, 0.5, 0))
				end
			elseif k == "ocha" then
				-- ゆのみ
				local T = body(Vector3.new(1.9, 2.0, 1.7), Color3.fromRGB(150, 190, 140), Enum.Material.SmoothPlastic, 0.5)
				add(Vector3.new(1.6, 0.08, 1.4), Color3.fromRGB(130, 175, 60), CFrame.new(0, T + 0.02, 0))
				add(Vector3.new(1.95, 0.2, 1.75), Color3.fromRGB(110, 150, 100), CFrame.new(0, -0.5, 0))
				for i = 0, 1 do
					add(Vector3.new(0.4, 0.4, 0.4), W, CFrame.new(-0.3 + i * 0.5, T + 0.6 + i * 0.4, 0), nil, true).Transparency = 0.5
				end
			elseif k == "potato" then
				-- 赤い入れものに ポテト
				local T = body(Vector3.new(2.4, 1.7, 1.4), Color3.fromRGB(220, 40, 40), Enum.Material.SmoothPlastic, 0.3)
				for i = 0, 8 do
					local x = -0.9 + (i % 5) * 0.45
					add(Vector3.new(0.26, 1.3, 0.26), Color3.fromRGB(250, 205, 70), CFrame.new(x, T + 0.3 + (i % 3) * 0.12, (i % 2) * 0.35 - 0.17) * CFrame.Angles(0, 0, (i % 3 - 1) * 0.15))
				end
				add(Vector3.new(1.0, 0.5, 0.06), Color3.fromRGB(255, 210, 40), CFrame.new(0, 0, 0.71))
			elseif k == "karaage" then
				-- からっと 揚がった かたまり
				local T = body(Vector3.new(2.6, 1.7, 1.9), Color3.fromRGB(205, 120, 40), Enum.Material.Sand, 0.7)
				for i = 0, 4 do
					add(Vector3.new(0.7, 0.5, 0.6), Color3.fromRGB(190 + (i % 2) * 20, 105, 35), CFrame.new(-0.8 + i * 0.4, T + 0.05, (i % 2) * 0.5 - 0.25), Enum.Material.Sand, true)
				end
				add(Vector3.new(0.2, 0.7, 0.9), Color3.fromRGB(250, 230, 70), CFrame.new(1.1, T + 0.2, -0.3) * CFrame.Angles(0, 0, 0.5))
				add(Vector3.new(3.0, 0.1, 2.2), Color3.fromRGB(110, 190, 70), CFrame.new(0, -T + 0.05, 0))
			elseif k == "chawan" then
				local T = body(Vector3.new(2.1, 1.6, 2.0), Color3.fromRGB(235, 240, 250), Enum.Material.SmoothPlastic, 0.3)
				-- ふち（ほかの おわんと 同じ。絵が うかないように）
				add(Vector3.new(2.16, 0.16, 2.06), Color3.fromRGB(120, 160, 210), CFrame.new(0, T - 0.1, 0))
				local cp = add(Vector3.new(1.85, 0.08, 1.75), Color3.fromRGB(235, 240, 250), CFrame.new(0, T + 0.0, 0))
				if not topImg(cp) then
				add(Vector3.new(0.6, 0.06, 0.35), Color3.fromRGB(80, 170, 60), CFrame.new(-0.3, T + 0.08, 0.2) * CFrame.Angles(0, 0.7, 0))
				add(Vector3.new(0.5, 0.25, 0.35), Color3.fromRGB(255, 140, 110), CFrame.new(0.4, T + 0.12, -0.2), nil, true)
				end
				add(Vector3.new(2.2, 0.15, 2.1), Color3.fromRGB(80, 110, 170), CFrame.new(0, -0.3, 0))
			elseif k == "ramune" or k == "melon" or k == "parfait" then
				-- 背の高い グラス
				local col = ({ ramune = Color3.fromRGB(120, 200, 240), melon = Color3.fromRGB(90, 220, 90), parfait = Color3.fromRGB(250, 235, 230) })[k]
				local T = body(Vector3.new(1.7, 2.2, 1.5), col, Enum.Material.Glass, 0.4)
				if k == "ramune" then
					add(Vector3.new(0.9, 0.7, 0.9), Color3.fromRGB(110, 190, 235), CFrame.new(0, T + 0.3, 0), Enum.Material.Glass)
					add(Vector3.new(0.55, 0.55, 0.55), Color3.fromRGB(200, 240, 255), CFrame.new(0, T + 0.2, 0), Enum.Material.Glass, true)
					add(Vector3.new(0.7, 0.3, 0.7), Color3.fromRGB(60, 120, 230), CFrame.new(0, T + 0.75, 0))
				elseif k == "melon" then
					add(Vector3.new(1.4, 1.0, 1.3), W, CFrame.new(0, T + 0.3, 0), nil, true)
					add(Vector3.new(0.45, 0.45, 0.45), Color3.fromRGB(220, 20, 40), CFrame.new(0.2, T + 0.85, 0), Enum.Material.Glass, true)
					add(Vector3.new(0.12, 1.6, 0.12), Color3.fromRGB(230, 50, 60), CFrame.new(-0.5, T + 0.4, -0.2) * CFrame.Angles(0, 0, 0.3))
				else
					-- パフェ：中の だん と 上の かざり
					add(Vector3.new(1.75, 0.4, 1.55), Color3.fromRGB(230, 60, 80), CFrame.new(0, -0.5, 0))
					add(Vector3.new(1.75, 0.35, 1.55), Color3.fromRGB(240, 200, 120), CFrame.new(0, 0, 0))
					add(Vector3.new(1.75, 0.35, 1.55), Color3.fromRGB(110, 60, 30), CFrame.new(0, 0.45, 0))
					add(Vector3.new(1.5, 1.0, 1.4), W, CFrame.new(0, T + 0.3, 0), nil, true)
					add(Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(230, 40, 60), CFrame.new(0.1, T + 0.9, 0), nil, true)
					add(Vector3.new(0.15, 1.4, 0.15), Color3.fromRGB(120, 70, 30), CFrame.new(-0.5, T + 0.8, -0.2) * CFrame.Angles(0, 0, 0.35))
					add(Vector3.new(0.6, 0.9, 0.1), Color3.fromRGB(240, 200, 120), CFrame.new(0.55, T + 0.7, -0.2) * CFrame.Angles(0, 0, -0.3))
				end
			elseif k == "takoyaki" and (IMG :: any).top_takoyaki then
				-- 舟（木のトレー）に たこ焼きの絵
				local T = body(Vector3.new(2.6, 1.0, 2.4), Color3.fromRGB(215, 175, 115), Enum.Material.WoodPlanks, 0.25)
				local tp = add(Vector3.new(2.4, 0.1, 2.2), Color3.fromRGB(140, 80, 40), CFrame.new(0, T + 0.04, 0))
				topImg(tp)
			elseif k == "takoyaki" then
				-- まるい たこ焼き（ソース・マヨ・青のり）
				local T = body(Vector3.new(2.2, 1.9, 1.9), Color3.fromRGB(205, 140, 60), Enum.Material.SmoothPlastic, 0.85)
				add(Vector3.new(1.9, 0.12, 1.6), Color3.fromRGB(100, 45, 20), CFrame.new(0, T + 0.02, 0))
				for i = 0, 2 do
					add(Vector3.new(1.8, 0.06, 0.12), Color3.fromRGB(255, 250, 230), CFrame.new(0, T + 0.1, -0.5 + i * 0.5) * CFrame.Angles(0, 0.3, 0))
				end
				for i = 0, 5 do
					add(Vector3.new(0.15, 0.05, 0.15), Color3.fromRGB(60, 150, 50), CFrame.new(-0.7 + i * 0.28, T + 0.14, (i % 2) * 0.4 - 0.2))
				end
				add(Vector3.new(0.5, 0.05, 0.4), Color3.fromRGB(240, 180, 140), CFrame.new(0.3, T + 0.16, 0.1) * CFrame.Angles(0, 0.4, 0.2))
			elseif k == "ebiten" then
				-- えびの てんぷら（しっぽつき）
				local T = body(Vector3.new(3.0, 1.3, 1.4), Color3.fromRGB(235, 180, 80), Enum.Material.Sand, 0.55)
				for i = 0, 5 do
					add(Vector3.new(0.4, 0.3, 0.4), Color3.fromRGB(240, 195, 95), CFrame.new(-1.1 + i * 0.44, T, (i % 2) * 0.4 - 0.2), Enum.Material.Sand, true)
				end
				for _, z in { -0.3, 0.3 } do
					add(Vector3.new(0.8, 0.12, 0.6), Color3.fromRGB(235, 70, 40), CFrame.new(1.75, 0.2, z) * CFrame.Angles(0, z * 1.6, 0.3))
				end
			elseif k == "purin" then
				local T = body(Vector3.new(2.2, 1.8, 1.8), Color3.fromRGB(250, 215, 100), Enum.Material.SmoothPlastic, 0.6)
				add(Vector3.new(2.1, 0.35, 1.7), Color3.fromRGB(150, 80, 20), CFrame.new(0, T - 0.1, 0), Enum.Material.Glass)
				add(Vector3.new(0.9, 0.6, 0.9), W, CFrame.new(0, T + 0.3, 0), nil, true)
				add(Vector3.new(0.4, 0.4, 0.4), Color3.fromRGB(220, 20, 40), CFrame.new(0, T + 0.7, 0), Enum.Material.Glass, true)
				add(Vector3.new(3.0, 0.12, 2.4), W, CFrame.new(0, -T + 0.05, 0))
			elseif k == "matcha" then
				-- カップに 抹茶アイス
				local T = body(Vector3.new(2.0, 1.4, 1.6), Color3.fromRGB(250, 245, 235), Enum.Material.SmoothPlastic, 0.4)
				add(Vector3.new(1.9, 1.4, 1.7), Color3.fromRGB(125, 175, 70), CFrame.new(0, T + 0.45, 0), nil, true)
				add(Vector3.new(0.2, 1.0, 0.5), Color3.fromRGB(240, 200, 130), CFrame.new(0.6, T + 0.9, -0.2) * CFrame.Angles(0, 0, -0.4))
				add(Vector3.new(0.45, 0.25, 0.3), Color3.fromRGB(110, 50, 40), CFrame.new(-0.4, T + 1.05, 0.2), nil, true)
			elseif k == "xcake" then
				-- クリスマスケーキ：白い 2 だんの ケーキに いちご・ひいらぎ・サンタの かざり
				local T = body(Vector3.new(2.6, 1.4, 2.2), W, Enum.Material.SmoothPlastic, 0.7)
				add(Vector3.new(2.62, 0.18, 2.22), Color3.fromRGB(240, 90, 110), CFrame.new(0, 0, 0))
				add(Vector3.new(1.7, 0.7, 1.5), W, CFrame.new(0, T + 0.3, 0), nil, true)
				for i = 0, 5 do
					local a = i / 6 * math.pi * 2
					add(Vector3.new(0.42, 0.4, 0.42), Color3.fromRGB(230, 30, 50), CFrame.new(math.cos(a) * 1.05, T + 0.1, math.sin(a) * 0.85), Enum.Material.SmoothPlastic, true)
				end
				add(Vector3.new(0.5, 0.08, 0.25), Color3.fromRGB(40, 140, 50), CFrame.new(-0.2, T + 0.7, 0) * CFrame.Angles(0, 0.5, 0))
				add(Vector3.new(0.5, 0.08, 0.25), Color3.fromRGB(40, 140, 50), CFrame.new(0.2, T + 0.7, 0) * CFrame.Angles(0, -0.5, 0))
				add(Vector3.new(0.22, 0.22, 0.22), Color3.fromRGB(220, 20, 30), CFrame.new(0, T + 0.75, 0.05), nil, true)
				add(Vector3.new(0.25, 0.9, 0.25), Color3.fromRGB(250, 220, 90), CFrame.new(0.55, T + 1.05, 0.3), Enum.Material.Neon)
				add(Vector3.new(3.1, 0.12, 2.7), Color3.fromRGB(230, 200, 120), CFrame.new(0, -T + 0.05, 0), Enum.Material.Metal)
			end
		end
	end
	-- のり（軍艦・巻き）：顔はのりの上に
	local facePart: BasePart = rice
	if lk.nori then
		local nori = Instance.new("Part")
		nori.Name = "Nori"
		nori.Size = if id == "kappa" then Vector3.new(2.9, 1.5, 1.7) else Vector3.new(2.9, 1.8, 1.7)
		nori.Color = Color3.fromRGB(32, 48, 36)
		nori.Material = Enum.Material.SmoothPlastic
		nori.Anchored, nori.CanCollide, nori.CanQuery, nori.CanTouch = true, false, false, false
		nori.Parent = m
		facePart = nori
	end
	-- かどを まるく：本体を少し細くして、横長の板と 4 すみの円柱で 角を うめる（顔の見える面が 角まる四角に）
	local function roundOff(src: Part, base: CFrame, r: number)
		local sz = src.Size
		if src == facePart then
			-- 顔は もとの大きさの 見えない板に のせる（細くしても 顔は小さくならない）
			local fp = Instance.new("Part")
			fp.Name = "FaceP"
			fp.Size = sz + Vector3.new(0, 0, 0.02)
			fp.Transparency = 1
			fp.Anchored, fp.CanCollide, fp.CanQuery, fp.CanTouch, fp.CastShadow = true, false, false, false, false
			fp:SetAttribute("Off", base)
			fp:SetAttribute("Hid", true)
			fp.Parent = m
			facePart = fp
		end
		src.Size = Vector3.new(sz.X - 2 * r, sz.Y, sz.Z)
		src:SetAttribute("W0", sz.X)
		local function piece(size: Vector3, off: CFrame, cyl: boolean)
			local d = Instance.new("Part")
			d.Name = "Round"
			d.Size = size
			d.Color = src.Color
			d.Material = src.Material
			if cyl then
				d.Shape = Enum.PartType.Cylinder
			end
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d:SetAttribute("Off", base * off)
			d:SetAttribute("Of", src.Name)
			d.Parent = m
		end
		piece(Vector3.new(sz.X, sz.Y - 2 * r, sz.Z), CFrame.new(), false)
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				piece(Vector3.new(sz.Z, 2 * r, 2 * r), CFrame.new(sx * (sz.X / 2 - r), sy * (sz.Y / 2 - r), 0) * CFrame.Angles(0, math.pi / 2, 0), true)
			end
		end
	end
	if lk.nori then
		local nori = m:FindFirstChild("Nori") :: Part
		roundOff(nori, CFrame.new(0, 0.05 + (nori.Size.Y - 1.5) / 2, 0), 0.4)
	else
		roundOff(rice, CFrame.new(), (m:GetAttribute("RR") :: number?) or 0.42)
	end
	-- 顔（カメラのある +Z 側。レーンでは両側）
	faceGui(facePart, Enum.NormalId.Back, ghost)
	if bothSides then
		faceGui(facePart, Enum.NormalId.Front, ghost)
	end
	if ghost then
		for _, d in m:GetChildren() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				d.Transparency = 0.5
			end
		end
	else
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.5, 0)
		a0.Parent = rice
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.5, 0)
		a1.Parent = rice
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.35
		tr.Color = ColorSequence.new(Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.3, 1)
		tr.Parent = rice
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Wasabi"
		pe.Color = ColorSequence.new(Color3.fromRGB(140, 220, 60))
		pe.Size = NumberSequence.new(1.2, 0)
		pe.Speed = NumberRange.new(10, 20)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Rate = 0
		pe.Parent = rice
	end
	m.Parent = workspace
	return m
end

local function placeSushi(m: Model, x: number, y: number, spin: number)
	-- 顔はうしろ（カメラ）を向く
	local cf = CFrame.new(x, y, 0) * CFrame.Angles(0, 0, spin) * CFrame.Angles(0, -math.pi / 2, 0)
	local rice = m:FindFirstChild("Rice") :: Part
	local neta = m:FindFirstChild("Neta") :: Part
	rice.CFrame = cf
	neta.CFrame = cf * CFrame.new(0, 0.95, 0)
	local nori = m:FindFirstChild("Nori") :: Part?
	if nori then
		nori.CFrame = cf * CFrame.new(0, 0.05 + (nori.Size.Y - 1.5) / 2, 0)
	end
	for _, d in m:GetChildren() do
		local off = d:GetAttribute("Off")
		if typeof(off) == "CFrame" and d:IsA("BasePart") then
			d.CFrame = cf * off
		end
	end
end

-- 寿司の顔：base はふだんの顔。1 のときだけまばたきする。flash は少しの間だけ別の顔
type FaceSt = { imgs: { ImageLabel }, base: number, tmp: number, tmpT: number, nextBlink: number, b: boolean }
local faces: { [Instance]: FaceSt } = {}
-- 顔の絵をまばたきさせる（key が消えたら終わり）
local function regFace(key: Instance, imgs: { ImageLabel }): FaceSt
	-- 顔 B（点の目）の 寿司もある
	local st: FaceSt = { imgs = imgs, base = 1, tmp = 0, tmpT = 0, nextBlink = os.clock() + 0.5 + math.random() * 3, b = key:GetAttribute("FaceB") == true }
	faces[key] = st
	key.Destroying:Connect(function()
		faces[key] = nil
	end)
	return st
end
local function faceOf(m: Model): FaceSt?
	local f = faces[m]
	if f then
		return f
	end
	local imgs = {}
	for _, d in m:GetDescendants() do
		if d.Name == "Face" and d:IsA("ImageLabel") then
			table.insert(imgs, d)
		end
	end
	if #imgs == 0 then
		return nil
	end
	return regFace(m, imgs)
end
local function setFace(m: Model?, n: number)
	local f = m and faceOf(m)
	if f then
		f.base = n
	end
end
local function flashFace(m: Model?, n: number, dur: number)
	local f = m and faceOf(m)
	if f then
		f.tmp, f.tmpT = n, os.clock() + dur
	end
end
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for _, f in faces do
		local n = f.base
		if f.tmp > 0 and t < f.tmpT then
			n = f.tmp
		elseif n == 1 and not f.b then
			-- まばたき：開く → 半分 → 閉じる → 半分 → 開く（点の目は まばたき なし）
			local k = t - f.nextBlink
			if k >= 0 then
				n = if k < 0.05 then 2 elseif k < 0.11 then 3 elseif k < 0.16 then 2 else 1
				if k >= 0.16 then
					f.nextBlink = t + 2 + math.random() * 2.5
				end
			end
		end
		local want = (if f.b then IMG["faceb" .. n] else nil) or IMG["face" .. n] or ""
		for _, im in f.imgs do
			if im.Image ~= want then
				im.Image = want
			end
		end
	end
end)

-- お客さんのキャッチ
local function custModel(i: number): Model?
	local w = workspace:FindFirstChild("SF_World")
	local f = w and w:FindFirstChild("Cust")
	return f and f:FindFirstChild("c" .. i) :: Model?
end
local function custEat(i: number, perfect: boolean)
	local m = custModel(i)
	local head = m and m:FindFirstChild("Head") :: BasePart?
	if not m or not head then
		return
	end
	-- 顔がぴょんぴょん
	local av = m:FindFirstChild("Av") :: Model?
	if av then
		-- アバターがぴょんと跳ねる
		local base = av:GetPivot()
		local v = Instance.new("NumberValue")
		v.Changed:Connect(function(h)
			av:PivotTo(base + Vector3.new(0, h, 0))
		end)
		TS:Create(v, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, if perfect then 3 else 1, true), { Value = 2.2 }):Play()
		task.delay(1.5, function()
			av:PivotTo(base)
			v:Destroy()
		end)
	end
	local fb = head:FindFirstChild("FaceBB")
	if fb and fb:IsA("BillboardGui") and fb.Enabled then
		TS:Create(fb, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 3, true), { StudsOffset = Vector3.new(0, 0.8, 0), Size = UDim2.fromScale(4, 4) }):Play()
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = head
	bb.Parent = head
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = if perfect then 30 else 24
	l.TextColor3 = if perfect then YEL else Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.1
	l.Text = if perfect then "おいしい！！" else "いただきます！"
	l.Parent = bb
	task.delay(2, function()
		bb:Destroy()
	end)
end

-- かさがぽよんと跳ねる
-- ===== 手ごたえ（ゆれ・カメラの勢い・速さの線・土けむり）=====
local Lighting = game:GetService("Lighting")
local shakeA = 0
local fovK = 0
local function shake(a: number)
	shakeA = math.max(shakeA, a)
end
local function kick(k: number)
	fovK = math.max(fovK, k)
end
local speedF = Instance.new("Frame")
speedF.BackgroundTransparency = 1
speedF.Size = UDim2.fromScale(1, 1)
speedF.ClipsDescendants = true
speedF.ZIndex = 0
speedF.Parent = gui
-- 速さの線：画面のまん中から外へ（うしろから追いかける見た目）
local lines: { { f: Frame, a: number, r: number, v: number } } = {}
for i = 1, 22 do
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Parent = speedF
	table.insert(lines, { f = f, a = math.random() * math.pi * 2, r = 0.2 + math.random() * 0.5, v = 0.8 + math.random() * 1.2 })
end
local function speedLines(dt: number, amt: number)
	speedF.Visible = amt > 0.02
	if not speedF.Visible then
		return
	end
	for _, l in lines do
		l.r += dt * l.v * (0.5 + amt)
		if l.r > 0.85 then
			l.r = 0.18 + math.random() * 0.1
			l.a = math.random() * math.pi * 2
		end
		local cx, cy = math.cos(l.a), math.sin(l.a)
		l.f.Position = UDim2.fromScale(0.5 + cx * l.r * 0.75, 0.45 + cy * l.r)
		l.f.Rotation = math.deg(math.atan2(cy, cx * 0.75))
		l.f.Size = UDim2.fromOffset(40 + amt * 120 * l.r, 3)
		l.f.BackgroundTransparency = 1 - amt * 0.6 * math.min(1, l.r * 2)
	end
end
local function dust(pos: Vector3, n: number)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(Color3.fromRGB(225, 210, 185))
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.5) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.5, 0.9)
	pe.Speed = NumberRange.new(6, 14)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Drag = 4
	pe.Rate = 0
	pe.Parent = p
	pe:Emit(n)
	task.delay(1.5, function()
		p:Destroy()
	end)
end
-- コインが左上へ飛んでいく
local function coinFly(n: number)
	local from = resF.AbsolutePosition + resF.AbsoluteSize / 2
	local to = coinL.AbsolutePosition + Vector2.new(10, coinL.AbsoluteSize.Y / 2)
	for i = 1, n do
		task.delay(i * 0.05, function()
			local c = Instance.new("ImageLabel")
			c.BackgroundTransparency = 1
			c.Image = IMG.icCoin or ""
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.Size = UDim2.fromOffset(34, 34)
			c.Position = UDim2.fromOffset(from.X + math.random(-60, 60), from.Y + math.random(-30, 30))
			c.ZIndex = 50
			c.Parent = gui
			local tw = TS:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(22, 22) })
			tw:Play()
			tw.Completed:Connect(function()
				c:Destroy()
				coinL.TextSize = 32
				TS:Create(coinL, TweenInfo.new(0.15), { TextSize = 26 }):Play()
			end)
		end)
	end
end
local areaSky: (number, number) -> ()
do
	-- エリアごとに空気をかえる（時間・空気の色・もや・色味）
	local C3 = Color3.new
	local AFX = {
		{ t = 14.5, ac = C3(0.85, 0.92, 1), ad = 0.18, tint = C3(1, 0.99, 0.96), sat = 0.25, br = 0.05, amb = C3(0.7, 0.7, 0.75) }, -- 店の前：明るい昼
		{ t = 16.9, ac = C3(1, 0.82, 0.62), ad = 0.26, tint = C3(1, 0.9, 0.78), sat = 0.32, br = 0.04, amb = C3(0.78, 0.66, 0.58) }, -- 商店街：夕方の金色
		{ t = 18.6, ac = C3(1, 0.55, 0.45), ad = 0.3, tint = C3(1, 0.82, 0.75), sat = 0.4, br = 0.02, amb = C3(0.75, 0.5, 0.5) }, -- お祭り通り：夕やけの赤
		{ t = 10.2, ac = C3(0.72, 0.87, 1), ad = 0.3, tint = C3(0.9, 0.97, 1), sat = 0.22, br = 0.06, amb = C3(0.62, 0.72, 0.82) }, -- 港：朝の青
		{ t = 12.5, ac = C3(0.75, 0.95, 1), ad = 0.15, tint = C3(1, 1, 0.92), sat = 0.38, br = 0.08, amb = C3(0.8, 0.8, 0.72) }, -- 砂浜：まぶしい夏
		{ t = 13.5, ac = C3(0.7, 0.9, 0.7), ad = 0.4, tint = C3(0.88, 1, 0.88), sat = 0.2, br = 0.02, amb = C3(0.55, 0.7, 0.55) }, -- 竹林：みどりのかげ
		{ t = 12, ac = C3(0.92, 0.96, 0.95), ad = 0.42, tint = C3(0.94, 1, 0.94), sat = 0.12, br = 0.04, amb = C3(0.66, 0.74, 0.68) }, -- 山の上：きり
		{ t = 16.2, ac = C3(1, 0.75, 0.55), ad = 0.34, tint = C3(1, 0.88, 0.75), sat = 0.35, br = 0.03, amb = C3(0.8, 0.62, 0.5) }, -- 温泉郷：秋の夕方
		{ t = 11, ac = C3(0.85, 0.92, 1), ad = 0.38, tint = C3(0.9, 0.95, 1.05), sat = 0.05, br = 0.06, amb = C3(0.75, 0.8, 0.9) }, -- 雪山：白と青
		{ t = 13, ac = C3(1, 0.88, 0.96), ad = 0.22, tint = C3(1, 0.94, 1), sat = 0.12, br = 0.04, amb = C3(0.85, 0.8, 0.9) }, -- 雲の上：パステル
		{ t = 22.5, ac = C3(0.35, 0.25, 0.7), ad = 0.32, tint = C3(0.85, 0.8, 1.05), sat = 0.3, br = 0.03, amb = C3(0.45, 0.38, 0.7) }, -- 天の川：星空のむらさき
		{ t = 21, ac = C3(0.3, 0.3, 0.45), ad = 0.25, tint = C3(0.85, 0.88, 1), sat = 0.02, br = 0.02, amb = C3(0.45, 0.45, 0.55) }, -- 月：しずかな夜
	}
	-- おまつりタイムの 店の前：夜空（花火が見える）
	AFX[0] = { t = 20.6, ac = C3(0.22, 0.18, 0.38), ad = 0.2, tint = C3(1, 0.9, 0.86), sat = 0.38, br = 0.05, amb = C3(0.62, 0.5, 0.55) }
	-- 満月タイム：まよなかの 青い夜（大きな 月が出る）
	AFX[-1] = { t = 0.2, ac = C3(0.2, 0.25, 0.45), ad = 0.18, tint = C3(0.85, 0.9, 1.08), sat = 0.1, br = 0.06, amb = C3(0.5, 0.55, 0.75) }
	-- 大漁タイム：少し 青く すんだ 海の色
	AFX[-2] = { t = 14, ac = C3(0.25, 0.75, 0.85), ad = 0.42, tint = C3(0.78, 0.95, 1.05), sat = 0.4, br = 0.03, amb = C3(0.45, 0.7, 0.8) }
	-- 追い風タイム：すみきった 朝の 青空（雲が 速く 流れる）
	AFX[-3] = { t = 8.5, ac = C3(0.75, 0.9, 1), ad = 0.12, tint = C3(0.95, 1, 1.05), sat = 0.45, br = 0.08, amb = C3(0.75, 0.82, 0.9) }
	-- クリスマスタイム：雪の ふる 夕ぐれ（青い 空に あたたかい 明かり）
	AFX[-4] = { t = 18.3, ac = C3(0.62, 0.7, 0.9), ad = 0.34, tint = C3(0.95, 0.97, 1.06), sat = 0.3, br = 0.05, amb = C3(0.62, 0.62, 0.78) }
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	function areaSky(x: number, dt: number)
		local _, ai = Cfg.areaAt(x)
		local ev = Lighting:GetAttribute("Ev")
		local w = AFX[if ai == 1 and ev == "fest" then 0 elseif ai == 1 and ev == "moon" then -1 elseif ai == 1 and ev == "tairyo" then -2 elseif ai == 1 and ev == "kaze" then -3 elseif ai == 1 and ev == "xmas" then -4 else ai] or AFX[1]
		local k = 1 - math.exp(-dt * 1.5)
		Lighting.ClockTime += (w.t - Lighting.ClockTime) * k
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(w.amb, k)
		if atmo then
			atmo.Color = atmo.Color:Lerp(w.ac, k)
			atmo.Density += (w.ad - atmo.Density) * k
		end
		if cc then
			cc.TintColor = cc.TintColor:Lerp(w.tint:Lerp(Color3.new(1, 1, 1), 0.25), k)
			cc.Saturation += (math.max(w.sat, 0.25) - cc.Saturation) * k
			cc.Brightness += (w.br - cc.Brightness) * k
		end
	end
end
RunService.RenderStepped:Connect(function(dt)
	-- 店にいるときは もとの空気へもどす
	if mode == "idle" or mode == "aim" then
		areaSky(0, dt)
	end
end)

local function bounceFx(i: number)
	local w = workspace:FindFirstChild("SF_World")
	local f = w and w:FindFirstChild("Bouncers")
	local top = f and f:FindFirstChild("b" .. i) :: BasePart?
	if top then
		local s0 = top.Size
		top.Size = Vector3.new(s0.X * 0.5, s0.Y * 1.2, s0.Z * 1.2)
		TS:Create(top, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Size = s0 }):Play()
	end
end

-- ===== 自分の投げ =====
local gPhase = 0
local gVal = 0.5
local st: Flight.State? = nil
local taps: { number } = {}
local tapReq = false
local acc = 0
local prevX, prevY = 0, 0
local lastHundred = 0
local gateShown = false
local camY = 0
local sushi: Model? = nil
local spin = 0
local camPos = Vector3.zero
local lastRes: any = nil
-- 時間の演出：ヒットストップ（一瞬とめる）とスロー
local stopT, slowT, slowK = 0, 0, 1
-- 画面が一瞬白く光る
local flashF = Instance.new("Frame")
flashF.BackgroundColor3 = Color3.new(1, 1, 1)
flashF.BackgroundTransparency = 1
flashF.BorderSizePixel = 0
flashF.Size = UDim2.fromScale(1, 1)
flashF.ZIndex = 40
flashF.Parent = gui
local function flash(a: number)
	flashF.BackgroundTransparency = 1 - a
	TS:Create(flashF, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
end
local function hitStop(t: number)
	stopT = math.max(stopT, t)
end
local function slowMo(t: number, k: number)
	slowT, slowK = t, k
end
local camX, camZ = 0, 13
local bestAt = 0
local areaNow = 1
local recDone = false
local predDone = false
local focusX: number? = nil

local itemsReset: () -> ()
local itemGot: (number, number) -> ()
do
	-- ===== 空中の金の皿 =====
	local itemF = Instance.new("Folder")
	itemF.Name = "SF_Items"
	itemF.Parent = workspace
	local itemP: { BasePart } = {}
	for k, v in Cfg.ITEMS do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Size = Vector3.new(0.5, 3.2, 3.2)
		p.Color = Color3.fromRGB(255, 200, 50)
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(v.X, Cfg.visY(v.Y), 0)
		p.Parent = itemF
		local c = Instance.new("Part")
		c.Shape = Enum.PartType.Cylinder
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
		c.CastShadow = false
		c.Size = Vector3.new(0.55, 1.8, 1.8)
		c.Color = Color3.fromRGB(255, 240, 160)
		c.Material = Enum.Material.Neon
		c.CFrame = CFrame.new(v.X, Cfg.visY(v.Y), 0)
		c.Name = "C"
		c.Parent = p
		itemP[k] = p
	end
	local itemT = 0
	RunService.RenderStepped:Connect(function(dt)
		itemT += dt
		-- 金の皿は 飛んでいるあいだだけ 見せる（着地したら 消える）
		local on = mode == "fly"
		if (itemF.Parent ~= nil) ~= on then
			itemF.Parent = if on then workspace else nil
		end
		if not on then
			return
		end
		local cx = cam.CFrame.Position.X
		local cf = CFrame.Angles(0, math.sin(itemT * 2) * 0.6, 0)
		for k, v in Cfg.ITEMS do
			if v.X > cx - 10 and v.X < cx + 160 then
				local p = itemP[k]
				local c2 = CFrame.new(v.X, Cfg.visY(v.Y) + math.sin(itemT * 3 + k) * 0.4, 0) * cf
				p.CFrame = c2
				local inner = p:FindFirstChild("C") :: BasePart
				inner.CFrame = c2
			end
		end
	end)
	function itemsReset()
		for _, p in itemP do
			p.Transparency = 0
			local inner = p:FindFirstChild("C") :: BasePart
			inner.Transparency = 0
		end
	end
	function itemGot(k: number, n: number)
		local p = itemP[k]
		if p then
			p.Transparency = 1
			local inner = p:FindFirstChild("C") :: BasePart
			inner.Transparency = 1
		end
		sfx("sfx_coin", 0.35)
		mulL.Visible = true
		mulL.Text = "×" .. string.format("%.2f", 1 + math.min(n, Cfg.ITEM_MAX) * Cfg.ITEM_BONUS) .. " <font size=\"16\">金の皿 " .. n .. "まい</font>"
		mulL.TextSize = 50
		TS:Create(mulL, TweenInfo.new(0.2, Enum.EasingStyle.Back), { TextSize = 38 }):Play()
	end
end
local Cine: any = {}
local function setIdle()
	mainB.AnchorPoint = Vector2.new(1, 1)
	mainB.Position = UDim2.new(1, -170, 1, -40)
	mode = "idle"
	cam.FieldOfView = 70
	speedF.Visible = false
	gauge.Visible = false
	distL.Visible = false
	bannerF.Visible = false
	mulL.Visible = false
	barF.Visible = false
	resF.Visible = false
	info.Visible = true
	mainL.Text = "投げる！"
	mainLook("btnThrow", false)
	if Cine.reset then
		Cine.reset()
	end
	if sushi then
		sushi:Destroy()
		sushi = nil
	end
	-- カメラを自分のキャラのうしろに戻してから、ふつうのカメラへ
	do
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if hrp and cam.CameraType == Enum.CameraType.Scriptable then
			local back = hrp.CFrame.LookVector * -12 + Vector3.new(0, 6, 0)
			cam.CFrame = CFrame.lookAt(hrp.Position + back, hrp.Position)
		end
		if hum then
			cam.CameraSubject = hum
		end
	end
	cam.CameraType = Enum.CameraType.Custom
end

-- ===== 投げるシーンの演出（場面の切りかえ・ねらうカメラ・投げた瞬間の止め絵とアップ）=====
do
	-- 画面のはしまで（切りかきの横も）うめる専用の画面
	local cg = Instance.new("ScreenGui")
	cg.Name = "SF_Cine"
	cg.ResetOnSpawn = false
	cg.IgnoreGuiInset = true
	cg.ScreenInsets = Enum.ScreenInsets.None
	cg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	cg.DisplayOrder = 5
	cg.Parent = pgui
	-- 映画のような上下の黒い帯
	local barT = Instance.new("Frame")
	barT.BackgroundColor3 = Color3.new(0, 0, 0)
	barT.BorderSizePixel = 0
	barT.Size = UDim2.new(1, 0, 0, 0)
	barT.ZIndex = 35
	barT.Parent = cg
	local barB = barT:Clone()
	barB.AnchorPoint = Vector2.new(0, 1)
	barB.Position = UDim2.fromScale(0, 1)
	barB.Parent = cg
	local function bars(on: boolean)
		local h = if on then UDim2.new(1, 0, 0.09, 0) else UDim2.new(1, 0, 0, 0)
		TS:Create(barT, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = h }):Play()
		TS:Create(barB, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = h }):Play()
	end
	Cine.bars = bars
	-- 場面の切りかえ：木の戸が左右から閉じて、開く（まん中に寿司のマーク）
	local wipeL = Instance.new("Frame")
	wipeL.BackgroundColor3 = Color3.fromRGB(122, 80, 44)
	wipeL.BorderSizePixel = 0
	wipeL.Size = UDim2.fromScale(0.5, 1)
	wipeL.Position = UDim2.fromScale(-0.5, 0)
	wipeL.ZIndex = 38
	wipeL.Parent = cg
	local edge = Instance.new("Frame")
	edge.BackgroundColor3 = Color3.fromRGB(70, 42, 20)
	edge.BorderSizePixel = 0
	edge.Size = UDim2.new(0, 10, 1, 0)
	edge.Position = UDim2.new(1, -10, 0, 0)
	edge.Parent = wipeL
	local wipeR = wipeL:Clone()
	wipeR.Position = UDim2.fromScale(1, 0)
	local e2 = wipeR:FindFirstChildOfClass("Frame")
	if e2 then
		e2.Position = UDim2.new(0, 0, 0, 0)
	end
	wipeR.Parent = cg
	local mark = Instance.new("ImageLabel")
	mark.BackgroundTransparency = 1
	mark.Image = IMG.btnThrow or ""
	mark.Size = UDim2.fromOffset(0, 0)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	mark.ZIndex = 39
	mark.Parent = cg
	-- 閉じた状態から 開ける（カメラはもう切りかわっている）
	function Cine.wipeOpen()
		wipeL.Position = UDim2.fromScale(0, 0)
		wipeR.Position = UDim2.fromScale(0.5, 0)
		mark.Size = UDim2.fromOffset(150, 150)
		mark.ImageTransparency = 0
		mark.Rotation = -15
		TS:Create(mark, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Rotation = 0, Size = UDim2.fromOffset(180, 180) }):Play()
		task.delay(0.22, function()
			TS:Create(wipeL, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(-0.5, 0) }):Play()
			TS:Create(wipeR, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(1, 0) }):Play()
			TS:Create(mark, TweenInfo.new(0.2), { ImageTransparency = 1, Size = UDim2.fromOffset(260, 260) }):Play()
		end)
	end

	-- ねらう：横の低いところから、うしろの定位置へ ゆっくり回りこむ
	local aimT = 0
	local AIM_POS = Vector3.new(0.8, 8.5, 3)
	local AIM_AT = Vector3.new(30, 6.5, 0)
	function Cine.aimStart()
		aimT = 0
		bars(true)
		Cine.wipeOpen()
	end
	function Cine.aim(dt: number, g: number)
		aimT += dt
		local L = Cfg.LAUNCH
		local k = math.clamp(aimT / 1.1, 0, 1)
		k = 1 - (1 - k) ^ 3
		-- 最初は 寿司の横・低め（アップ）→ うしろの定位置
		local p0 = Vector3.new(L.X + 3, L.Y + 0.6, 9)
		local a0 = Vector3.new(L.X, L.Y + 0.6, 0)
		local pos = p0:Lerp(AIM_POS, k)
		local at = a0:Lerp(AIM_AT, k)
		-- 回りこんだら カメラは止める（メーターに集中できるように）
		local _ = g
		cam.CFrame = CFrame.lookAt(pos, at)
		cam.FieldOfView = 70
	end

	-- 投げた瞬間：止め絵のアップ → いっきに引いて追いかけるカメラへ
	local flyT = 99
	local ring: BasePart? = nil
	function Cine.launch(q: number, perfect: boolean)
		flyT = 0
		local L = Cfg.LAUNCH
		-- しょうげきの輪
		local r = Instance.new("Part")
		r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch, r.CastShadow = true, false, false, false, false
		r.Shape = Enum.PartType.Cylinder
		r.Material = Enum.Material.Neon
		r.Color = if perfect then Color3.fromRGB(255, 220, 80) else Color3.fromRGB(255, 255, 255)
		r.Size = Vector3.new(0.2, 2, 2)
		r.CFrame = CFrame.new(L.X + 1, L.Y, 0) * CFrame.Angles(0, 0, 0)
		r.Transparency = 0.1
		r.Parent = workspace
		TS:Create(r, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, 18, 18), Transparency = 1 }):Play()
		task.delay(0.5, function()
			r:Destroy()
		end)
		ring = r
		-- 火花
		local sp = Instance.new("Part")
		sp.Anchored, sp.CanCollide, sp.CanQuery, sp.CanTouch = true, false, false, false
		sp.Transparency = 1
		sp.Size = Vector3.new(1, 1, 1)
		sp.CFrame = CFrame.new(L.X + 1, L.Y, 0)
		sp.Parent = workspace
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = IMG.tx_dot or ""
		pe.Color = ColorSequence.new(if perfect then Color3.fromRGB(255, 210, 60) else Color3.fromRGB(255, 255, 255))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new(0.6, 0)
		pe.Lifetime = NumberRange.new(0.3, 0.6)
		pe.Speed = NumberRange.new(25, 45)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 0
		pe.Parent = sp
		pe:Emit(if perfect then 60 else 30)
		task.delay(1, function()
			sp:Destroy()
		end)
		-- 寿司の 光の尾
		if sushi then
			local rice = (sushi :: Model):FindFirstChild("Rice") :: BasePart?
			if rice then
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(0, 0.7, 0)
				a0.Parent = rice
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(0, -0.7, 0)
				a1.Parent = rice
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Lifetime = 0.35
				tr.LightEmission = 0.8
				tr.Color = ColorSequence.new(if perfect then Color3.fromRGB(255, 220, 90) else Color3.new(1, 1, 1))
				tr.Transparency = NumberSequence.new(0.2, 1)
				tr.WidthScale = NumberSequence.new(1, 0)
				tr.Parent = rice
			end
		end
		-- 投げの できばえ
		if not perfect then
			if q >= 0.85 then
				popText("ナイス！", YEL)
			elseif q >= 0.65 then
				popText("グッド", CREAM)
			else
				popText("おしい…", Color3.fromRGB(200, 200, 210))
			end
		end
		task.delay(1.2, function()
			if mode == "fly" then
				bars(false)
			end
		end)
	end
	-- 飛びはじめのカメラ：止め絵のアップ（0.18 秒）→ 0.45 秒で追いかけカメラへ
	function Cine.fly(dt: number, chase: CFrame, sp: Vector3): CFrame
		flyT += dt
		if flyT > 0.65 then
			return chase
		end
		local close = CFrame.lookAt(sp + Vector3.new(2.2, 1.0, 5.5), sp + Vector3.new(1.5, 0.3, 0))
		if flyT < 0.18 then
			cam.FieldOfView = 55
			return close
		end
		local k = math.clamp((flyT - 0.18) / 0.47, 0, 1)
		k = k * k * (3 - 2 * k)
		cam.FieldOfView = 55 + (cam.FieldOfView - 55) * k
		return close:Lerp(chase, k)
	end
	function Cine.reset()
		flyT = 99
		bars(false)
		if Cine.revealClean then
			Cine.revealClean()
		end
		if ring then
			ring = nil
		end
	end
end

local function startAim()
	if not prof or mode ~= "idle" or not Cine.near then
		return
	end
	mode = "aim"
	sfx("sfx_tap")
	barShow(false)
	barSet(Cfg.LAUNCH.X)
	gPhase = 0
	gauge.Visible = true
	upF.Visible = false
	mainL.Text = "とめる！"
	mainLook("btnThrow", false)
	sushi = makeSushi(false)
	placeSushi(sushi :: Model, Cfg.LAUNCH.X, Cfg.LAUNCH.Y, 0)
	cam.CameraType = Enum.CameraType.Scriptable
	-- うしろからコースの先を見る（演出で 横から回りこむ）
	camPos = Vector3.new(0.8, 8.5, 3)
	cam.CFrame = CFrame.lookAt(camPos, Vector3.new(30, 6.5, 0))
	Cine.aimStart()
end

local function launch()
	-- ゲージを止めたら まず 投げるシーン（おわったら もう一度 ここへ来る）
	if Cine.windSkip then
		Cine.windSkip = false
	elseif Cine.wind then
		mode = "wind"
		gauge.Visible = false
		sfx("sfx_stop")
		Cine.wind(function()
			if mode == "wind" then
				Cine.windSkip = true
				launch()
			end
		end)
		return
	end
	if mode ~= "wind" then
		sfx("sfx_stop")
	end
	mode = "fly"
	sfx("sfx_throw", 0.7)
	gauge.Visible = false
	st = Flight.new(prof.arm, wasE(), gVal, Cfg.gateX(prof.gate or 1), Cfg.yakumi(prof.yk).mul, if Cfg.eventKey(workspace:GetServerTimeNow()) == "kaze" then Cfg.WIND else 1)
	barShow(true, Cfg.gateX(prof.gate or 1))
	prevX, prevY = Cfg.LAUNCH.X, Cfg.LAUNCH.Y
	gateShown = false
	lastHundred = 0
	kick(1.2)
	shake(0.6)
	hitStop(0.18)
	flash(0.35)
	do
		local q, pf = Flight.quality(gVal)
		Cine.launch(q, pf)
	end
	slowT = 0
	camX = Cfg.LAUNCH.X
	camZ = 13
	camY = camPos.Y - 1
	bestAt = if prof then prof.best or 0 else 0
	recDone = false
	areaNow = 1
	itemsReset()
	predDone = false
	focusX = nil
	taps = {}
	tapReq = false
	acc = 0
	spin = 0
	distL.Visible = true
	info.Visible = false
	bannerF.Visible = true
	setBanner(1)
	mulL.Visible = false
	mainLook("btnWasabi", false)
	mainL.Text = Cfg.yakumi(prof.yk).n .. " ×" .. (wasE() + 1)
	-- 飛んでいるあいだは わさびボタンを右下へ（寿司が見えるように）
	mainB.AnchorPoint = Vector2.new(1, 1)
	mainB.Position = UDim2.new(1, -170, 1, -40)
	setFace(sushi, 4)
	if (st :: Flight.State).perfect then
		popText("パーフェクト！", nil, "fxSpark")
		flashFace(sushi, 6, 0.9)
	end
end

local function landed()
	local s = st :: Flight.State
	mode = "land"
	local r = Flight.finish(s)
	-- 上のバーは 飛んでいるあいだだけ
	barShow(false)
	info.Visible = true
	mainL.Text = "…"
	speedF.Visible = false
	dust(Vector3.new(s.x, 0.6, 0), if r.cust then 14 else 30)
	shake(if r.cust then 0.3 else 0.7)
	mainLook("btnWasabi", true)
	if r.cust then
		sfx(if r.catchPerfect then "sfx_perfect" else "sfx_catch", 0.7)
		kick(if r.catchPerfect then 1 else 0.5)
		-- 寿司は地面に残す（このあと お客さんが歩いてきて食べる）
		if sushi then
			Cine.landSushi = sushi
			sushi = nil
		end
		Cine.landX = s.x
	else
		sfx("sfx_miss")
		setFace(sushi, 8)
	end
	ev:FireServer({ t = "throw", g = gVal, taps = taps })
	-- 結果が来なかったときのため
	local myRes = lastRes
	task.delay(5, function()
		if mode == "land" and lastRes == myRes then
			setIdle()
		end
	end)
end

local function onMain()
	if mode == "idle" then
		startAim()
	elseif mode == "aim" then
		launch()
	elseif mode == "fly" then
		tapReq = true
	end
end
mainB.Activated:Connect(onMain)
UIS.InputBegan:Connect(function(input, gp)
	if gp then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E then
		onMain()
	elseif mode == "aim" and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
		-- ゲージ中は 画面のどこをタップしても止まる
		onMain()
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if mode == "aim" then
		gPhase += dt * 1.5
		gVal = 1 - math.abs((gPhase % 2) - 1)
		needle.Position = UDim2.fromScale(0.5, 1 - gVal)
		Cine.aim(dt, gVal)
	elseif mode == "fly" and st then
		local s = st :: Flight.State
		local sdt = dt
		if stopT > 0 then
			stopT -= dt
			sdt = 0
		elseif slowT > 0 then
			slowT -= dt
			sdt = dt * slowK
		end
		acc += math.min(sdt, 0.1)
		while acc >= Flight.DT and not s.done do
			acc -= Flight.DT
			prevX, prevY = s.x, s.y
			local used, hit, gotIt = Flight.step(s, tapReq)
			if gotIt then
				itemGot(gotIt, s.pick)
			end
			tapReq = false
			if used then
				table.insert(taps, s.frame)
				local left = s.was - s.used
				mainL.Text = Cfg.yakumi(prof and prof.yk).n .. " ×" .. left
				if left <= 0 then
					mainLook("btnWasabi", true)
				end
				popText(Cfg.yakumi(prof and prof.yk).n .. "ブースト！", Cfg.yakumi(prof and prof.yk).col, "fxSplash")
				predDone = false
				focusX = nil
				flashFace(sushi, 7, 0.6)
				sfx("sfx_wasabi")
				kick(1)
				shake(0.4)
				local rice = sushi and (sushi :: Model):FindFirstChild("Rice")
				local pe = rice and rice:FindFirstChild("Wasabi")
				if pe and pe:IsA("ParticleEmitter") then
					pe.Color = ColorSequence.new(Cfg.yakumi(prof and prof.yk).col)
					pe:Emit(30)
				end
			end
			if s.gateHit and not gateShown then
				gateShown = true
				sfx("sfx_gate", 0.8)
				shake(1.4)
				popText("ゴン！ ゲートが閉まってる", RED)
				flashFace(sushi, 8, 1.2)
			end
			if hit then
				bounceFx(hit)
				sfx("sfx_bounce", 0.9)
				hitStop(0.12)
				shake(0.7)
				kick(0.6)
				popText("ぽよーん！", Color3.fromRGB(255, 150, 200))
				flashFace(sushi, 5, 0.5)
			end
		end
		-- 60 コマの計算のあいだを なめらかにつなぐ（カメラのガタガタ防止）
		local a = if s.done then 1 else math.clamp(acc / Flight.DT, 0, 1)
		local rx = prevX + (s.x - prevX) * a
		local ry = Cfg.visY(prevY + (s.y - prevY) * a)
		spin += dt
		if sushi then
			-- くるくる回すと顔が見えないので、ゆらゆら傾けるだけ（上がるときは上向き）
			local tilt = math.clamp(s.vy / 60, -0.5, 0.5) + math.sin(spin * 7) * 0.15
			placeSushi(sushi :: Model, rx, ry, if s.done then 0 else tilt)
		end
		local dm = math.floor(math.max(0, s.x - Cfg.LAUNCH.X))
		if dm // 100 > lastHundred then
			-- 100m ごとに数字がぽんっ
			lastHundred = dm // 100
			distL.TextSize = 64
			TS:Create(distL, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 48 }):Play()
		end
		distL.Text = dm .. " m"
		barSet(rx)
		-- 新しいエリアに入ったら名前を大きく
		local _, ai = Cfg.areaAt(rx)
		if ai ~= areaNow then
			areaNow = ai
			setBanner(ai)
			if ai > 1 then
				flash(0.15)
				sfx("sfx_lane", 0.4)
			end
		end
		-- 自己ベストの線をこえた瞬間：スローで「新記録！」
		if not recDone and bestAt >= 30 and dm > bestAt and not s.done then
			recDone = true
			slowMo(1.0, 0.25)
			flash(0.3)
			kick(0.8)
			sfx("sfx_perfect", 0.6)
			popText("新記録！", YEL, "fxSpark")
		end
		-- 落ちてきたら先読み：お客さんがキャッチしそうならスローで寄る
		if not predDone and not s.done and s.vy < 0 and s.y < 10 then
			predDone = true
			local c = table.clone(s)
			c.bounced = table.clone(s.bounced)
			c.gotI = table.clone(s.gotI)
			local n = 0
			while not c.done and n < 3000 do
				Flight.step(c, false)
				n += 1
			end
			local r = Flight.finish(c)
			if r.cust then
				focusX = r.x
				slowMo(if r.catchPerfect then 1.2 else 0.8, if r.catchPerfect then 0.25 else 0.4)
			end
		end
		areaSky(rx, dt)
		-- 速さの線とカメラの勢い
		local spd = math.sqrt(s.vx * s.vx + s.vy * s.vy)
		speedLines(dt, if s.done then 0 else math.clamp((spd - 35) / 50, 0, 1))
		fovK = math.max(0, fovK - dt * 1.6)
		shakeA = math.max(0, shakeA - dt * 2.5)
		cam.FieldOfView = 70 + fovK * 14 + math.clamp((spd - 40) / 8, 0, 6)
		-- カメラ：横から追いかける
		-- 横はぴったり付いていき、高さだけふんわり
		-- 寿司が画面のまん中より少し上に来るように（下のボタンに隠れない）
		local k = 1 - math.exp(-dt * 12)
		camY += (ry + 1.5 - camY) * k
		-- 横は少しだけ遅れてついていく（スピード感）
		camX += (rx - camX) * (1 - math.exp(-dt * 9))
		camX = math.clamp(camX, rx - 3, rx + 1)
		-- 高く・速いほど引いて広く見せる。キャッチの直前は寄る
		local wantZ = 12 + math.clamp(ry / 6, 0, 4) + math.clamp((spd - 30) / 10, 0, 4)
		if focusX and not s.done then
			wantZ = 9
		end
		camZ += (wantZ - camZ) * (1 - math.exp(-dt * 3))
		-- うしろ・少し上・少し横から追いかける
		camPos = Vector3.new(camX - camZ, camY + 1, 3)
		local sh = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shakeA * 1.2
		local chase = CFrame.lookAt(camPos + sh, Vector3.new(camX + 25, camY - 4, 0) + sh * 0.5)
		cam.CFrame = Cine.fly(dt, chase, Vector3.new(rx, ry, 0))
		if s.done then
			landed()
		end
	end
end)

local function showRes(m: any)
	lastRes = m
	resF.Visible = true
	resD.Text = math.floor(m.dist) .. " m"
	if m.cust then
		local who = Cfg.custWho(m.cust)
		local cm = custModel(m.cust)
		local nm = cm and cm:GetAttribute("N")
		resW.Text = (if type(nm) == "string" then nm else who.n) .. "がキャッチ！" .. (if m.cp then "　ぴったり ×2" else "")
	else
		resW.Text = "とどかなかった…"
	end
	-- 0 からカウントアップ
	local total = m.dc + m.pay
	local nv = Instance.new("NumberValue")
	nv.Changed:Connect(function(v)
		resC.Text = "+" .. Cfg.fmt(v + 0.5) .. " コイン"
	end)
	resC.Text = "+0 コイン"
	local tw = TS:Create(nv, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Value = total })
	tw:Play()
	tw.Completed:Connect(function()
		resC.Text = "+" .. Cfg.fmt(total) .. " コイン"
		resC.TextSize = 40
		TS:Create(resC, TweenInfo.new(0.2, Enum.EasingStyle.Back), { TextSize = 32 }):Play()
		nv:Destroy()
	end)
	distL.Visible = false
	task.delay(0.4, function()
		sfx("sfx_coin", 0.5)
		coinFly(math.clamp(math.floor((m.dc + m.pay) / 20) + 4, 4, 12))
	end)
	resB.Text = if m.nb then "自己ベスト更新！" elseif m.gate then "ゲートにゴン！ コインで開けよう" else ""
	if resB.Text == "" and (m.picks or 0) > 0 then
		resB.Text = "金の皿 " .. m.picks .. "まい　コイン ×" .. string.format("%.2f", 1 + math.min(m.picks, Cfg.ITEM_MAX) * Cfg.ITEM_BONUS)
	end
	for _, c in netaRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for _, k in (m.got or {}) do
		local id, tier = Cfg.parseKey(k)
		if id then
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Size = UDim2.fromOffset(150, 56)
			f.Parent = netaRow
			sushiVP(f, k, 56, UDim2.new(), true)
			local l = txt(f, UDim2.new(1, -58, 1, 0), UDim2.fromOffset(58, 0), 15, if tier > 0 then Cfg.TIER_COL[tier + 1] else CREAM)
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.Text = Cfg.netaName(k) .. "\nゲット！"
			if tier >= 2 and not m.revealed then
				sfx("sfx_glow", 0.8)
				popText(Cfg.TIER_NAME[tier + 1] .. "のネタ！", Cfg.TIER_COL[tier + 1], "fxSpark")
			end
		end
	end
	resF.Size = UDim2.fromOffset(300, 160)
	TS:Create(resF, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(380, 200) }):Play()
	task.delay(2.6, function()
		if lastRes == m and mode == "land" then
			setIdle()
		end
	end)
end

-- ===== ほかの人の投げ（同じ手順で飛ばす）=====
local function replay(m: any)
	local s = Flight.new(m.arm or 0, m.was or 0, m.g or 0.5, m.gx, m.ym)
	local set: { [number]: boolean } = {}
	for _, f in (m.taps or {}) do
		set[f] = true
	end
	local sm = makeSushi(true)
	setFace(sm, 4)
	local a = 0
	local sp = 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		a += math.min(dt, 0.1)
		while a >= Flight.DT and not s.done do
			a -= Flight.DT
			local _, hit = Flight.step(s, set[s.frame + 1] == true)
			if hit then
				bounceFx(hit)
			end
		end
		sp -= dt * 9
		placeSushi(sm, s.x, Cfg.visY(s.y), sp)
		if s.done then
			conn:Disconnect()
			-- ほかの人の寿司：落ちたら消えるだけ（お客さんの演出は自分の投げだけ）
			task.delay(0.2, function()
				sm:Destroy()
			end)
		end
	end)
end

-- 特上はキラッ、光るはピカピカ
local function glowUp(sm: Model, tier: number, fx: boolean?, mut: boolean?)
	local function g()
		-- 寿司ぜんぶ（シャリ・ネタ・かざり）をレアの色に。もとの明るさは残して もようが見えるように
		local rice = sm:FindFirstChild("Rice") :: BasePart?
		if not rice or tier <= 0 then
			return
		end
		local parts: { BasePart } = {}
		for _, d in sm:GetChildren() do
			if d:IsA("BasePart") and not d:GetAttribute("Hid") then
				table.insert(parts, d)
			end
		end
		-- まるめた部品は 本体と 同じ色で
		local same: { [number]: number } = {}
		for i, p in parts do
			local of = p:GetAttribute("Of")
			if of then
				for j, q in parts do
					if q.Name == of then
						same[i] = j
					end
				end
			end
		end
		local lums: { number } = {}
		for i, p in parts do
			local c = p.Color
			lums[i] = math.clamp((c.R + c.G + c.B) / 3, 0, 1)
			if tier == 1 then
				-- 金：こい金〜白っぽい金。きらっと反射
				p.Color = Color3.fromRGB(150, 95, 15):Lerp(Color3.fromRGB(255, 236, 150), lums[i])
				p.Material = Enum.Material.Foil
				p.Reflectance = 0.15
			elseif tier == 2 then
				-- ダイヤ：すきとおった青い水晶
				p.Color = Color3.fromRGB(30, 80, 210):Lerp(Color3.fromRGB(190, 240, 255), lums[i])
				p.Material = Enum.Material.Glass
				p.Reflectance = 0.15
				p.Transparency = math.max(p.Transparency, 0.12)
			else
				p.Material = Enum.Material.Glass
				p.Reflectance = 0.1
			end
		end
		-- 光のまく（ゆらゆら動く まく）
		local shells: { BasePart } = {}
		-- 顔は シャリ／のりに あるので、光のまくは ネタだけ（顔が まぶしく ならないように）
		for _, nm in { "Neta" } do
			local src = sm:FindFirstChild(nm) :: BasePart?
			if src and not src:GetAttribute("Hid") and src.Transparency < 1 then
				local sh = Instance.new("Part")
				sh.Name = "Aura"
				sh.Anchored, sh.CanCollide, sh.CanQuery, sh.CanTouch, sh.CastShadow = true, false, false, false, false
				sh.Shape = src.Shape
				sh.Size = src.Size * 1.06 + Vector3.new(0.06, 0.06, 0.06)
				sh.CFrame = src.CFrame
				sh.Material = Enum.Material.ForceField
				sh.Color = Cfg.TIER_COL[tier + 1]
				sh.Transparency = 0
				sh:SetAttribute("Off", rice.CFrame:ToObjectSpace(src.CFrame))
				sh.Parent = sm
				table.insert(shells, sh)
			end
		end
		if tier == 3 then
			-- 虹：パーツごとに少しずつずれた色が 流れていく
			local cn: RBXScriptConnection
			cn = RunService.Heartbeat:Connect(function()
				if not rice.Parent then
					cn:Disconnect()
					return
				end
				local t = os.clock() * 0.3
				for i, p in parts do
					local j = same[i] or i
					p.Color = Color3.fromHSV((t + j * 0.09) % 1, 0.55, 0.6 + 0.4 * lums[j])
				end
				for i, p in shells do
					p.Color = Color3.fromHSV((t + 0.5 + i * 0.2) % 1, 0.8, 1)
				end
			end)
		end
		if fx == false then
			return
		end
		local col = Cfg.TIER_COL[tier + 1]
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = IMG.fxSpark or ""
		pe.Color = if tier == 3 then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 140, 255)) }) else ColorSequence.new(col)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4 + tier * 0.2), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Speed = NumberRange.new(0.3, 1.2)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-90, 90)
		pe.Rate = tier * 1.5
		pe.LightEmission = 0.5
		pe.Parent = rice
		local pl = Instance.new("PointLight")
		pl.Color = col
		pl.Range = 3 + tier
		pl.Brightness = 0.3 + tier * 0.2
		pl.Parent = rice
		-- ゆっくり 明るくなったり暗くなったり（息をしているように）
		TS:Create(pl, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Brightness = 0.1 + tier * 0.1 }):Play()
	end
	g()
	-- 突然変異「赤シャリ」：シャリを ピンクに、顔は 点の目
	if mut then
		sm:SetAttribute("FaceB", true)
		for _, d in sm:GetDescendants() do
			if d:IsA("BasePart") and (d.Name == "Rice" or d:GetAttribute("Of") == "Rice") then
				d.Color = Color3.fromRGB(255, 150, 185)
				d.Material = Enum.Material.SmoothPlastic
			elseif d:IsA("ImageLabel") and d.Name == "Face" then
				d.Image = IMG.faceb1 or d.Image
			end
		end
		local st = faces[sm]
		if st then
			st.b = true
		end
	end
end

-- 小さな枠の中の 3D 寿司（顔は上に重ねる）
sushiVP = function(parent: Instance, k: string, size: number, pos: UDim2, owned: boolean): ViewportFrame
	local id, tier, sz, mut = Cfg.parseKey(k)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(size, size)
	vp.Position = pos
	vp.ZIndex = 13
	vp.Parent = parent
	local sm = makeSushi(true, id)
	for _, d in sm:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = if d:GetAttribute("Hid") then 1 else 0
		elseif d:IsA("SurfaceGui") then
			d:Destroy()
		end
	end
	placeSushi(sm, 0, 0, 0)
	sm:PivotTo(CFrame.Angles(0, math.rad(-18), 0))
	glowUp(sm, tier, false, mut)
	sm.Parent = vp
	local vc = Instance.new("Camera")
	vc.FieldOfView = 40
	vc.CFrame = CFrame.lookAt(Vector3.new(0, 1.3, 5.6), Vector3.new(0, 0.2, 0))
	vc.Parent = vp
	vp.CurrentCamera = vc
	if owned then
		local fc = img(vp, "face1", UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.5, 0.6), Vector2.new(0.5, 0.5))
		fc.ZIndex = 14
		regFace(fc, { fc })
		if tier > 0 then
			-- レアは色のふち
			local st0 = Instance.new("UIStroke")
			st0.Thickness = 3
			st0.Color = Cfg.TIER_COL[tier + 1]
			st0.Parent = vp
			round(vp, 10)
		end
		if sz ~= 2 then
			-- 大きさ（小・大・特大）
			local zl = txt(vp, UDim2.fromScale(0.6, 0.3), UDim2.fromScale(1, 0), 14, if sz >= 3 then YEL else CREAM, Vector2.new(1, 0))
			zl.Text = Cfg.SIZE_NAME[sz]
			zl.TextScaled = true
			zl.TextStrokeTransparency = 0
			zl.TextXAlignment = Enum.TextXAlignment.Right
			zl.ZIndex = 15
		end
	else
		vp.ImageColor3 = Color3.new(0, 0, 0)
		vp.ImageTransparency = 0.4
	end
	return vp
end

-- ===== 陣地の下駄（みんなの店の寿司を見せる。自分の下駄はタップで置く／つつく）=====
local openGeta: (number) -> () = function(_) end
local myPlot: () -> Instance? = function()
	return nil
end
do
	local folder = Instance.new("Folder")
	folder.Name = "SF_Geta"
	folder.Parent = workspace
	type Slot = { k: string, s: Model?, bb: BillboardGui?, bump: number, gp: BasePart, cn: RBXScriptConnection? }
	local shown: { [number]: { [number]: Slot } } = {}
	local keyOf: { [number]: string } = {}
	local function plotsF(): Instance?
		local w = workspace:FindFirstChild("SF_World")
		return w and w:FindFirstChild("Plots")
	end
	myPlot = function(): Instance?
		local i = me:GetAttribute("Plot")
		local pf = plotsF()
		if pf and type(i) == "number" then
			return pf:FindFirstChild("p" .. i)
		end
		return nil
	end
	local function floatTxt(at: BasePart, s0: string)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(120, 40)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Adornee = at
		bb.Parent = folder
		local l = txt(bb, UDim2.fromScale(1, 1), UDim2.new(), 26, YEL)
		l.TextStrokeTransparency = 0
		l.Text = s0
		TS:Create(bb, TweenInfo.new(0.8), { StudsOffset = Vector3.new(0, 6, 0) }):Play()
		TS:Create(l, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.8, function()
			bb:Destroy()
		end)
	end
	local function render(pi: number, f: Instance, owner: Player?)
		local geta = if owner then tostring(owner:GetAttribute("Geta") or "") else ""
		local mine = owner == me
		local key = (if owner then owner.UserId else 0) .. "|" .. geta
		if keyOf[pi] == key then
			return
		end
		keyOf[pi] = key
		for _, sl in shown[pi] or {} do
			if sl.s then
				sl.s:Destroy()
			end
			if sl.bb then
				sl.bb:Destroy()
			end
			if sl.cn then
				sl.cn:Disconnect()
			end
		end
		local t: { [number]: Slot } = {}
		shown[pi] = t
		local list = if geta == "" then {} else string.split(geta, ",")
		local gf = f:FindFirstChild("Geta")
		for i = 1, Cfg.GETA_MAX do
			local gp = gf and gf:FindFirstChild("g" .. i) :: BasePart?
			if gp then
				local active = owner ~= nil and i <= #list
				for _, d in { gp, unpack(gp:GetChildren()) } do
					if d:IsA("BasePart") then
						d.Transparency = if active then 0 else 0.8
					end
				end
				if active then
					local k = list[i] or ""
					local sl: Slot = { k = k, s = nil, bb = nil, bump = 0, gp = gp }
					local base, tier, size, mut = nil :: string?, 0, 2, false
					if k ~= "" then
						base, tier, size, mut = Cfg.parseKey(k)
					end
					if base then
						local sm = makeSushi(true, base, true)
						if not mine then
							-- ほかの人の店：かどの まるみを はずして 軽く（遠いので 見た目は ほぼ同じ）
							for _, d in sm:GetChildren() do
								if d.Name == "Round" then
									d:Destroy()
								elseif d:IsA("BasePart") and d:GetAttribute("W0") then
									d.Size = Vector3.new(d:GetAttribute("W0") :: number, d.Size.Y, d.Size.Z)
								end
							end
						end
						for _, d in sm:GetDescendants() do
							if d:IsA("BasePart") then
								d.Transparency = if d:GetAttribute("Hid") then 1 else 0
							elseif d:IsA("ImageLabel") then
								d.ImageTransparency = 0
							end
						end
						placeSushi(sm, 0, 0, 0)
						-- 大きさ：下駄からはみ出しすぎないように少しおさえる
						sm:ScaleTo(({ 0.5, 0.6, 0.95, 1.9 })[size] or 0.6) -- 特大は ずばぬけて
						glowUp(sm, tier, nil, mut)
						sm.Parent = folder
						sm:PivotTo(CFrame.new(gp.Position + Vector3.new(0, 0.95, 0)))
						for _, d in sm:GetDescendants() do
							if d:IsA("BasePart") then
								d.CanQuery = false
							end
						end
						setFace(sm, 1)
						sl.s = sm
					end
					if mine and not base then
						-- 自分の空の下駄だけ「+」ボタン（寿司のある下駄は タップに反応しない＝移動のじゃまをしない）
						local bb = Instance.new("BillboardGui")
						bb.Size = UDim2.fromScale(3.2, 3.2)
						bb.StudsOffset = Vector3.new(0, 1.2, 0)
						bb.LightInfluence = 0
						bb.MaxDistance = 70
						bb.Active = true
						bb.Adornee = gp
						bb.ResetOnSpawn = false
						bb.Parent = pgui
						local b = Instance.new("ImageButton")
						b.BackgroundTransparency = 1
						b.Size = UDim2.fromScale(1, 1)
						b.Image = ""
						b.Parent = bb
						do
							b.BackgroundColor3 = Color3.new(1, 1, 1)
							b.BackgroundTransparency = 0.25
							b.Size = UDim2.fromScale(0.55, 0.55)
							b.AnchorPoint = Vector2.new(0.5, 0.5)
							b.Position = UDim2.fromScale(0.5, 0.5)
							round(b, 999)
							local pl = txt(b, UDim2.fromScale(1, 1), UDim2.new(), 30, Color3.fromRGB(80, 45, 20))
							pl.TextStrokeTransparency = 1
							pl.TextScaled = true
							pl.Text = "+"
							b.Activated:Connect(function()
								sfx("sfx_tap")
								local hk0 = tostring(me:GetAttribute("Hold") or "")
								if hk0 ~= "" and not Cfg.isSide(hk0) then
									ev:FireServer({ t = "put", i = i })
									return
								end
								openGeta(i)
							end)
						end
						sl.bb = bb
						-- 下駄そのものをタップしても同じ
						local cd = gp:FindFirstChildOfClass("ClickDetector")
						if cd then
							sl.cn = cd.MouseClick:Connect(function()
								local hk0 = tostring(me:GetAttribute("Hold") or "")
								if hk0 ~= "" and not Cfg.isSide(hk0) then
									ev:FireServer({ t = "put", i = i })
								elseif sl.k ~= "" then
									return
								else
									sfx("sfx_tap")
									openGeta(i)
								end
							end)
						end
					end
					t[i] = sl
				end
			end
		end
	end
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc > 0.4 then
			acc = 0
			local pf = plotsF()
			if pf then
				for pi = 1, #Cfg.PLOTS do
					local f = pf:FindFirstChild("p" .. pi)
					if f then
						local uid = f:GetAttribute("Owner")
						local owner = if type(uid) == "number" and uid ~= 0 then Players:GetPlayerByUserId(uid) else nil
						render(pi, f, owner)
					end
				end
			end
		end
		-- つつくと ぴょんと跳ねる
		for _, t in shown do
			for _, sl in t do
				if sl.s and sl.bump > 0 then
					sl.bump = math.max(0, sl.bump - dt * 3)
					local h = math.sin(sl.bump * math.pi) * 1.2
					sl.s:PivotTo(CFrame.new(sl.gp.Position + Vector3.new(0, 0.95 + h, 0)) * CFrame.Angles(0, 0, math.sin(sl.bump * 12) * 0.2 * sl.bump))
				end
			end
		end
	end)
end
-- 強化屋（自分の陣地の奥）の前に立つと 強化メニュー
RunService.Heartbeat:Connect(function()
	local ch = me.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = false
	local f = myPlot()
	local mt = f and f:FindFirstChild("Mat") :: BasePart?
	if hrp and mt and mode == "idle" then
		local d = (hrp.Position - mt.Position) * Vector3.new(1, 0, 1)
		near = d.Magnitude < 6
	end
	-- 強化は みんなの「強化屋」で（窓は 下の 強化屋の窓）
	upF.Visible = false
	local _ = near
end)

-- ===== ネタ帳 =====
-- とじるボタン（右上の小さな丸い ×）
local function closeBtn(parent: Instance, z: number): TextButton
	local x, l = btn(parent, "×", UDim2.fromOffset(44, 44), UDim2.new(1, -10, 0, 8), RED, Vector2.new(1, 0))
	local c = x:FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(1, 0)
	end
	x.ZIndex = z
	l.ZIndex = z + 1
	l.TextSize = 30
	if IMG.ui_close then
		x.BackgroundTransparency = 1
		for _, d in x:GetChildren() do
			if d:IsA("UIStroke") or d:IsA("UIGradient") or d.Name == "Skin" then
				d:Destroy()
			end
		end
		l.Text = ""
		x.Size = UDim2.fromOffset(50, 50)
		x.Position = UDim2.new(1, 10, 0, -10)
		img(x, "ui_close", UDim2.fromScale(1, 1), UDim2.new())
	end
	return x
end
-- 右はしの小さな木の札ボタン（アイコンがあれば絵、なければ短い文字）
local iconBtns: { GuiObject } = {}
local function iconBtn(name: string, text: string, row: number, _col: Color3): (TextButton, TextLabel)
	local b, l = btn(ui, if IMG[name] then "" else text, UDim2.fromOffset(58, 58), UDim2.new(1, -14, 0.5, -150 + row * 62), Color3.fromRGB(150, 98, 52), Vector2.new(1, 0))
	l.TextSize = 15
	local c = b:FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(0, 10)
	end
	for _, d in b:GetChildren() do
		if d:IsA("UIGradient") then
			d.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 200, 185))
		end
	end
	if IMG[name] then
		img(b, name, UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	end
	table.insert(iconBtns, b)
	return b, l
end
-- 画面の上：ホーム（自分の店）・屋台 へ ワープ（小さめ。飛んでいる あいだは かくす）
do
	local function warpB(text: string, x: number, col: Color3, to: string)
		local b, l = btn(ui, text, UDim2.fromOffset(88, 34), UDim2.new(0.5, x, 0, 12), col, Vector2.new(0.5, 0))
		l.TextSize = 16
		table.insert(iconBtns, b)
		b.Activated:Connect(function()
			if mode ~= "idle" then
				return
			end
			sfx("sfx_tap", 0.6)
			ev:FireServer({ t = "warp", to = to })
		end)
	end
	warpB("ホーム", -48, Color3.fromRGB(60, 150, 90), "home")
	warpB("屋台", 48, Color3.fromRGB(200, 60, 50), "stall")
end
local bookB = iconBtn("ic_book", "ネタ帳", 0, Color3.fromRGB(230, 120, 60))
local bookF = Instance.new("Frame")
bookF.BackgroundColor3 = NAVY
bookF.Size = UDim2.fromOffset(560, 360)
bookF.AnchorPoint = Vector2.new(0.5, 0.5)
bookF.Position = UDim2.fromScale(0.5, 0.5)
bookF.Visible = false
bookF.ZIndex = 10
bookF.Parent = ui
round(bookF, 18)
stroke(bookF, 4)
local bookT = txt(bookF, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 6), 26, YEL)
bookT.Text = "ネタ帳"
bookT.ZIndex = 11
local bookX = closeBtn(bookF, 11)
local grid = Instance.new("ScrollingFrame")
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.ScrollBarThickness = 6
grid.CanvasSize = UDim2.new()
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.ScrollingDirection = Enum.ScrollingDirection.Y
grid.Size = UDim2.new(1, -24, 1, -64)
grid.Position = UDim2.fromOffset(12, 54)
grid.ZIndex = 11
grid.Parent = bookF
local gl = Instance.new("UIGridLayout")
gl.CellSize = UDim2.fromOffset(126, 92)
gl.CellPadding = UDim2.fromOffset(8, 8)
gl.SortOrder = Enum.SortOrder.LayoutOrder
gl.Parent = grid
-- 木の枠と、上の看板にタイトル
local function frameSkin(f: Frame, t: TextLabel)
	if not IMG.ui_frame then
		return
	end
	skin(f, "ui_frame")
	if IMG.ui_banner then
		local bn = Instance.new("ImageLabel")
		bn.Name = "Banner"
		bn.BackgroundTransparency = 1
		bn.Image = IMG.ui_banner
		bn.ScaleType = Enum.ScaleType.Slice
		bn.SliceCenter = SLICE.ui_banner[1]
		bn.SliceScale = 0.5
		bn.Size = UDim2.fromOffset(240, 50)
		bn.AnchorPoint = Vector2.new(0.5, 0)
		bn.Position = UDim2.new(0.5, 0, 0, -18)
		bn.Parent = f
		t.Parent = bn
		t.Size = UDim2.fromScale(1, 1)
		t.Position = UDim2.fromOffset(0, -1)
		t.TextColor3 = CREAM
		t.TextStrokeTransparency = 0
		t.TextSize = 24
	end
end
frameSkin(bookF, bookT)
-- ===== パネルの土台 =====
local function panel(w: number, h: number, title: string, z: number): (Frame, TextButton)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = NAVY
	f.Size = UDim2.fromOffset(w, h)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Visible = false
	f.ZIndex = z
	f.Parent = ui
	round(f, 18)
	stroke(f, 4)
	local t = txt(f, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 6), 26, YEL)
	t.Name = "Title"
	t.Text = title
	t.ZIndex = z + 1
	frameSkin(f, t)
	local x = closeBtn(f, z + 1)
	x.Activated:Connect(function()
		f.Visible = false
	end)
	return f, x
end

-- ネタのくわしく（ランクと合体）
local detF = panel(560, 400, "", 20)
local detBody = Instance.new("Frame")
detBody.BackgroundTransparency = 1
detBody.Size = UDim2.new(1, -24, 1, -60)
detBody.Position = UDim2.fromOffset(12, 52)
detBody.ZIndex = 21
detBody.Parent = detF
local detId = ""
local function drawDetail()
	for _, c in detBody:GetChildren() do
		c:Destroy()
	end
	local inv = (prof and prof.inv) or {}
	local nt = Cfg.NETA_BY[detId]
	if not nt then
		return
	end
	local tl = detF:FindFirstChild("Title", true) :: TextLabel
	tl.Text = nt.n
	-- レアごとに 1 行。大きさは行の中に数で出す
	for t = 0, Cfg.TIER_MAX do
		local cnt = 0
		local zs = {}
		local mk: string? = nil
		local showK = Cfg.keyOf(detId, t, 2)
		for zi = 1, 8 do
			-- 5〜8 は 突然変異「赤シャリ」
			local z, mu = (zi - 1) % 4 + 1, zi > 4
			local k = Cfg.keyOf(detId, t, z, mu)
			local n = inv[k] or 0
			cnt += n
			if n > 0 then
				table.insert(zs, (if mu then "赤" else "") .. Cfg.SIZE_NAME[z] .. n)
				showK = k
			end
			if n >= 3 and not mk then
				mk = k
			end
		end
		local row = Instance.new("Frame")
		row.BackgroundColor3 = CREAM
		row.Size = UDim2.new(1, 0, 0, 72)
		row.Position = UDim2.fromOffset(0, t * 80)
		row.ZIndex = 21
		row.Parent = detBody
		round(row, 12)
		skin(row, "ui_card")
		sushiVP(row, showK, 66, UDim2.fromOffset(4, 3), cnt > 0)
		local l = txt(row, UDim2.new(0, 280, 1, 0), UDim2.fromOffset(76, 0), 18, Color3.fromRGB(80, 45, 20))
		l.TextStrokeTransparency = 1
		l.RichText = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.ZIndex = 22
		local rn = if t == 0 then "ふつう" else Cfg.TIER_NAME[t + 1]
		local zt = if #zs > 0 then "（" .. table.concat(zs, "・") .. "）" else ""
		l.Text = rn .. "　× " .. cnt .. "<font size=\"13\">" .. zt .. "</font>\n<font size=\"14\" color=\"#2E9640\">中 1 皿で +" .. Cfg.fmt(Cfg.incOf(Cfg.keyOf(detId, t, 2)) * mulN) .. " / 秒</font>"
		if t < Cfg.TIER_MAX then
			local can = mk ~= nil
			local b = btn(row, "3つで" .. Cfg.TIER_NAME[t + 2] .. "に", UDim2.fromOffset(160, 48), UDim2.new(1, -10, 0.5, 0), if can then GREEN else Color3.fromRGB(150, 150, 150), Vector2.new(1, 0.5))
			b.ZIndex = 22
			for _, d in b:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 23
				end
			end
			b.Activated:Connect(function()
				if mk then
					ev:FireServer({ t = "merge", k = mk })
				end
			end)
		end
	end
end
openDetail = function(id: string)
	detId = id
	if not detF.Visible then
		detF:SetAttribute("FromBook", bookF.Visible)
	end
	detF.Visible = true
	drawDetail()
end

local function drawBook()
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local inv = (prof and prof.inv) or {}
	for i, nt in Cfg.NETA do
		local ks = Cfg.keysOf(inv, nt.id)
		local cnt = 0
		for _, k in ks do
			cnt += inv[k] or 0
		end
		local c = Instance.new("TextButton")
		c.Text = ""
		c.AutoButtonColor = cnt > 0
		c.BackgroundColor3 = Color3.fromRGB(255, 246, 225)
		c.LayoutOrder = i
		c.ZIndex = 12
		c.Parent = grid
		round(c, 12)
		skin(c, "ui_card")
		-- 顔つきの 3D 寿司（いちばん上のランクで見せる）
		local topK = ks[1] or nt.id
		sushiVP(c, topK, 60, UDim2.fromOffset(2, 2), cnt > 0)
		local nm = txt(c, UDim2.new(1, -62, 0, 22), UDim2.fromOffset(60, 6), 15, Color3.fromRGB(80, 45, 20))
		nm.TextStrokeTransparency = 1
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextScaled = true
		nm.ZIndex = 13
		local ct = txt(c, UDim2.new(1, -62, 0, 26), UDim2.fromOffset(60, 30), 20, Color3.fromRGB(220, 130, 20))
		ct.TextStrokeTransparency = 1
		ct.TextXAlignment = Enum.TextXAlignment.Left
		ct.ZIndex = 13
		local ic = txt(c, UDim2.new(1, -8, 0, 22), UDim2.fromOffset(6, 64), 14, Color3.fromRGB(40, 150, 60))
		ic.TextStrokeTransparency = 1
		ic.TextXAlignment = Enum.TextXAlignment.Left
		ic.ZIndex = 13
		ic.Text = if nt.side then "サイド棚で +" .. (nt.pct or 0) .. "%" else "レーンで +" .. Cfg.fmt(nt.inc) .. " / 秒"
		if cnt > 0 then
			nm.Text = nt.n
			ct.Text = "× " .. cnt
			c.Activated:Connect(function()
				openDetail(nt.id)
			end)
		else
			-- まだ持っていないネタはかげだけ
			nm.Text = "？？？"
			ct.Text = ""
		end
	end
end
bookB.Activated:Connect(function()
	sfx("sfx_open")
	bookF.Visible = not bookF.Visible
	if bookF.Visible then
		drawBook()
	end
end)
bookX.Activated:Connect(function()
	bookF.Visible = false
end)

-- ===== 毎日ボーナス =====
local dailyShown = false
local dailyF = panel(560, 250, "毎日ボーナス", 30)
local dRow = Instance.new("Frame")
dRow.BackgroundTransparency = 1
dRow.Size = UDim2.new(1, -24, 0, 110)
dRow.Position = UDim2.fromOffset(12, 56)
dRow.ZIndex = 31
dRow.Parent = dailyF
local dl = Instance.new("UIListLayout")
dl.FillDirection = Enum.FillDirection.Horizontal
dl.HorizontalAlignment = Enum.HorizontalAlignment.Center
dl.Padding = UDim.new(0, 6)
dl.Parent = dRow
local dGet = btn(dailyF, "受け取る", UDim2.fromOffset(200, 54), UDim2.new(0.5, 0, 1, -14), GREEN, Vector2.new(0.5, 1))
dGet.ZIndex = 31
for _, d in dGet:GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex = 32
	end
end
dGet.Activated:Connect(function()
	ev:FireServer({ t = "daily" })
end)
local function openDaily(td: number)
	for _, c in dRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	-- 今日もらうのは何日目か
	local day = if prof.dday == td - 1 then (prof.streak % 7) + 1 else 1
	for i = 1, 7 do
		local b = Instance.new("Frame")
		b.BackgroundColor3 = if i == day then YEL elseif i < day then Color3.fromRGB(150, 150, 160) else CREAM
		b.Size = UDim2.fromOffset(68, 104)
		b.ZIndex = 32
		b.Parent = dRow
		round(b, 10)
		local t1 = txt(b, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 4), 16, Color3.fromRGB(80, 45, 20))
		t1.TextStrokeTransparency = 1
		t1.Text = i .. "日目"
		t1.ZIndex = 33
		local ic = img(b, if i == 7 then "fxSpark" else "icCoin", UDim2.fromOffset(40, 40), UDim2.new(0.5, 0, 0, 30), Vector2.new(0.5, 0))
		ic.ZIndex = 33
		local t2 = txt(b, UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 1, -26), 13, Color3.fromRGB(80, 45, 20))
		t2.TextStrokeTransparency = 1
		t2.TextScaled = true
		t2.Text = if i == 7 then "光るネタ" else "×" .. Cfg.DAILY[i]
		t2.ZIndex = 33
	end
	dailyF.Visible = true
end

-- ===== ショップ =====
local MPS = game:GetService("MarketplaceService")
local shopB = iconBtn("ic_shop", "ショップ", 2, Color3.fromRGB(230, 180, 40))
local shopF = panel(620, 380, "ショップ", 30)
local sndB, sndL = iconBtn("ic_snd", "音", 3, Color3.fromRGB(120, 120, 140))
local sndI = sndB:FindFirstChildOfClass("ImageLabel")
sndB.Activated:Connect(function()
	muted = not muted
	if sndI then
		sndI.Image = IMG[if muted then "ic_sndoff" else "ic_snd"] or ""
	else
		sndL.Text = if muted then "音なし" else "音"
	end
	if muted then
		bgm:Stop()
	else
		bgm:Play()
	end
end)
local shopG = Instance.new("ScrollingFrame")
shopG.BorderSizePixel = 0
shopG.ScrollBarThickness = 8
shopG.AutomaticCanvasSize = Enum.AutomaticSize.Y
shopG.CanvasSize = UDim2.new()
shopG.BackgroundTransparency = 1
shopG.Size = UDim2.new(1, -24, 1, -60)
shopG.Position = UDim2.fromOffset(12, 52)
shopG.ZIndex = 31
shopG.Parent = shopF
local sgl = Instance.new("UIGridLayout")
sgl.CellSize = UDim2.fromOffset(186, 150)
sgl.CellPadding = UDim2.fromOffset(8, 10)
sgl.SortOrder = Enum.SortOrder.LayoutOrder
sgl.Parent = shopG
local function drawShop()
	for _, c in shopG:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local function item(o: any, isPass: boolean, order: number)
		local c = Instance.new("Frame")
		c.BackgroundColor3 = if isPass then Color3.fromRGB(255, 236, 200) else CREAM
		c.LayoutOrder = order
		c.ZIndex = 32
		c.Parent = shopG
		round(c, 12)
		skin(c, "ui_card")
		local ic = img(c, o.icon, UDim2.fromOffset(52, 52), UDim2.fromOffset(6, 4))
		ic.ZIndex = 33
		local nm = txt(c, UDim2.new(1, -62, 0, 46), UDim2.fromOffset(58, 8), 18, Color3.fromRGB(80, 45, 20))
		nm.TextStrokeTransparency = 1
		nm.TextXAlignment = Enum.TextXAlignment.Left
		nm.TextWrapped = true
		nm.Text = o.n .. (if isPass then "\n<font size=\"13\">ずっと使える</font>" else "")
		nm.RichText = true
		nm.ZIndex = 33
		local d = txt(c, UDim2.new(1, -16, 0, 44), UDim2.fromOffset(8, 56), 13, Color3.fromRGB(90, 70, 50))
		d.TextStrokeTransparency = 1
		d.Font = Enum.Font.GothamBold
		d.TextWrapped = true
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.TextYAlignment = Enum.TextYAlignment.Top
		d.Text = o.d
		d.ZIndex = 33
		local owned = isPass and fx[o.k] == true
		local label = if owned then "持っている" elseif o.id == 0 then "じゅんび中" else "R$ " .. o.price
		local b, bl = btn(c, label, UDim2.new(1, -16, 0, 38), UDim2.new(0.5, 0, 1, -8), if owned or o.id == 0 then Color3.fromRGB(150, 150, 150) else GREEN, Vector2.new(0.5, 1))
		bl.TextSize = 20
		b.ZIndex = 33
		for _, x in b:GetDescendants() do
			if x:IsA("GuiObject") then
				x.ZIndex = 34
			end
		end
		b.Activated:Connect(function()
			if owned or o.id == 0 then
				return
			end
			if isPass then
				MPS:PromptGamePassPurchase(me, o.id)
			else
				MPS:PromptProductPurchase(me, o.id)
			end
		end)
	end
	for i, o in Cfg.PASS do
		item(o, true, i)
	end
	for i, o in Cfg.PROD do
		item(o, false, 10 + i)
	end
end
shopB.Activated:Connect(function()
	sfx("sfx_open")
	shopF.Visible = not shopF.Visible
	if shopF.Visible then
		drawShop()
	end
end)

-- ===== イベント：おまつりタイム・スーパーわさびの残り =====
local evL = txt(ui, UDim2.fromOffset(330, 28), UDim2.new(1, -16, 0, 70), 19, YEL, Vector2.new(1, 0))
evL.TextXAlignment = Enum.TextXAlignment.Right
evL.RichText = true
local function mmss(n: number): string
	n = math.max(0, math.floor(n))
	return string.format("%d:%02d", n // 60, n % 60)
end
task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local lines = {}
		local ei, left = Cfg.eventAt(now)
		local e = Cfg.EVENTS[ei]
		local nx = Cfg.EVENTS[(Cfg.eventAt(now + Cfg.EV_LEN))]
		Lighting:SetAttribute("Fest", e.k == "fest")
		if Lighting:GetAttribute("Ev") ~= e.k then
			local first = Lighting:GetAttribute("Ev") == nil
			Lighting:SetAttribute("Ev", e.k)
			if not first and Cine.evBanner then
				Cine.evBanner(e)
			end
		end
		-- 〇〇タイムごとに 曲を かえる
		setBgm(({ fest = "bgm_fest", kaze = "bgm_kaze", tairyo = "bgm_tairyo", moon = "bgm_moon", xmas = "bgm_xmas" } :: { [string]: string })[e.k] or "bgm_main")
		table.insert(lines, "<font color=\"#" .. e.col:ToHex() .. "\">" .. e.n .. "</font> " .. e.d .. "　あと " .. mmss(left))
		table.insert(lines, "<font size=\"15\" color=\"#FFFFFF\">つぎ：" .. nx.n .. "</font>")
		if prof and (prof.boost or 0) > now then
			table.insert(lines, "スーパーわさび ×3　あと " .. mmss(prof.boost - now))
		end
		evL.Text = table.concat(lines, "\n")
		-- 飛んでいるあいだは出さない（すっきり）
		evL.Visible = mode == "idle"
		for _, ib in iconBtns do
			ib.Visible = mode == "idle"
		end
		evL.Size = UDim2.fromOffset(460, 26 * #lines)
		task.wait(1)
	end
end)

-- ===== 金のお客さん =====
local goldFx: { Instance } = {}
setGold = function(i: number)
	for _, o in goldFx do
		o:Destroy()
	end
	goldFx = {}
	goldNow = i
	local m = if i > 0 then custModel(i) else nil
	if not m then
		return
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.fromRGB(255, 210, 40)
	hl.FillTransparency = 0.45
	hl.OutlineColor = Color3.fromRGB(255, 240, 150)
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	table.insert(goldFx, hl)
	local head = m:FindFirstChild("Head") :: BasePart?
	if head then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(120, 30)
		bb.StudsOffset = Vector3.new(0, 4.2, 0)
		bb.MaxDistance = 120
		bb.LightInfluence = 0
		bb.Adornee = head
		bb.Parent = head
		local l = txt(bb, UDim2.fromScale(1, 1), UDim2.new(), 17, YEL)
		l.TextStrokeTransparency = 0
		l.Text = "金のお客さん"
		table.insert(goldFx, bb)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = IMG.fxSpark or ""
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1.2), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(0.6, 1)
		pe.Speed = NumberRange.new(2, 4)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 8
		pe.Parent = head
		table.insert(goldFx, pe)
	end
end

-- ===== コード =====
local codeB = iconBtn("ic_code", "コード", 1, Color3.fromRGB(90, 120, 220))
local codeF = panel(420, 220, "コード", 30)
local codeBox = Instance.new("TextBox")
codeBox.Size = UDim2.fromOffset(300, 50)
codeBox.AnchorPoint = Vector2.new(0.5, 0)
codeBox.Position = UDim2.new(0.5, 0, 0, 60)
codeBox.BackgroundColor3 = CREAM
codeBox.Font = Enum.Font.GothamBlack
codeBox.TextSize = 24
codeBox.PlaceholderText = "コードを入れてね"
codeBox.Text = ""
codeBox.ClearTextOnFocus = false
codeBox.ZIndex = 31
codeBox.Parent = codeF
round(codeBox, 10)
local codeMsg = txt(codeF, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 116), 18, CREAM)
codeMsg.ZIndex = 31
local codeGo = btn(codeF, "つかう", UDim2.fromOffset(160, 50), UDim2.new(0.5, 0, 1, -14), GREEN, Vector2.new(0.5, 1))
codeGo.ZIndex = 31
for _, d in codeGo:GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex = 32
	end
end
codeGo.Activated:Connect(function()
	ev:FireServer({ t = "code", c = codeBox.Text })
end)
codeB.Activated:Connect(function()
	sfx("sfx_open")
	codeMsg.Text = ""
	codeF.Visible = not codeF.Visible
end)

-- ===== のれん分け（強化屋のカード）=====
local norenF = panel(640, 440, "のれん分け", 30)
local norenT = txt(norenF, UDim2.new(1, -48, 0, 270), UDim2.fromOffset(24, 56), 26, CREAM)
norenT.TextXAlignment = Enum.TextXAlignment.Left
norenT.TextYAlignment = Enum.TextYAlignment.Top
norenT.LineHeight = 1.15
norenT.TextWrapped = true
norenT.RichText = true
norenT.ZIndex = 31
local norenGo, norenGoL = btn(norenF, "2号店を出す！", UDim2.fromOffset(280, 64), UDim2.new(0.5, 0, 1, -18), RED, Vector2.new(0.5, 1))
norenGo.ZIndex = 31
for _, d in norenGo:GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex = 32
	end
end
norenGo.Activated:Connect(function()
	if prof and prof.gate >= Cfg.NOREN_GATE then
		ev:FireServer({ t = "noren" })
		norenF.Visible = false
	end
end)
Cine.openNoren = function()
	if not prof then
		return
	end
	local lv = prof.noren or 0
	local ok = prof.gate >= Cfg.NOREN_GATE
	norenT.Text = "<font color=\"#FFD228\"><b>もらえる：</b> ずっと かせぎ ×" .. Cfg.norenMul(lv) .. " → ×" .. Cfg.norenMul(lv + 1) .. "</font>\n\n<font color=\"#7CE07C\"><b>のこる：</b></font> ネタ（寿司・サイド）ぜんぶ・サイド棚・パス\n\n<font color=\"#FF9A5A\"><b>はじめから：</b></font> コイン・強化・薬味・行けたステージ・下駄の数"
		.. (if ok then "" else "\n\n<font color=\"#FF7070\"><b>" .. Cfg.AREAS[Cfg.NOREN_GATE].name .. "まで飛ぶとできる</b></font>")
	norenGo.Visible = ok
	norenGoL.Text = (lv + 2) .. "号店を出す！"
	norenF.Visible = true
end
norenB.Activated:Connect(function()
	Cine.openNoren()
end)

ev.OnClientEvent:Connect(function(m: any)
	if m.t == "ykGot" then
		local y = Cfg.yakumi(m.lv)
		sfx("sfx_glow", 0.8)
		popText(y.n .. " を手に入れた！", y.col, "fxSpark")
		if Cine.ykDraw then
			task.defer(Cine.ykDraw)
		end
	end
	if type(m) ~= "table" then
		return
	end
	if m.t == "data" then
		prof = m.p
		incN = m.inc or incN
		mulN = m.mul or mulN
		fx = m.fx or fx
		if m.gold ~= nil and m.gold ~= goldNow then
			setGold(m.gold)
		end
		draw()
		if bookF.Visible then
			drawBook()
		end
		if detF.Visible then
			drawDetail()
		end
		-- 毎日ボーナス（まだなら出す）
		if m.td and prof.dday ~= m.td and not dailyShown then
			dailyShown = true
			openDaily(m.td)
		end
	elseif m.t == "sold" then
		if Cine.sellDraw then
			task.delay(0.15, Cine.sellDraw)
		end
		sfx("sfx_coin", 0.8)
		popText(m.n .. " こ 売った！ +" .. Cfg.fmt(m.c) .. " コイン", YEL, "fxSpark")
	elseif m.t == "shelfPut" then
		sfx("sfx_glow", 0.8)
		popText("棚に置いた！ " .. Cfg.netaName(m.k) .. "　+" .. Cfg.sidePct(m.k) .. "%", Color3.fromRGB(120, 255, 120), "fxSpark")
	elseif m.t == "put" then
		-- 下駄に置いた／入れかえた
		if type(m.old) == "string" and m.old ~= "" and m.old ~= m.k then
			sfx("sfx_merge", 0.8)
			popText("入れかえ！ " .. Cfg.netaName(m.old) .. " を持った", YEL, "fxSpark")
		else
			sfx("sfx_glow", 0.8)
			popText("置いた！ +" .. Cfg.fmt(Cfg.incOf(m.k) * mulN) .. " / 秒", Color3.fromRGB(120, 255, 120), "fxSpark")
		end
		if Cine.putFx then
			Cine.putFx(m.i)
		end
	elseif m.t == "merged" then
		sfx("sfx_merge")
		popText(Cfg.netaName(m.k) .. " ができた！", YEL, "fxSpark")
	elseif m.t == "noren" then
		sfx("sfx_glow")
		popText("のれん分け！ " .. (m.lv + 1) .. "号店オープン", YEL, "fxSpark")
	elseif m.t == "dailyOk" then
		sfx("sfx_coin")
		dailyF.Visible = false
		popText("+" .. Cfg.fmt(m.c) .. " コイン" .. (if m.k then "　" .. Cfg.netaName(m.k) else ""), YEL, "fxSpark")
	elseif m.t == "gold" then
		setGold(m.i)
		if m.i > 0 then
			sfx("sfx_gold", 0.5)
		end
		if m.by then
			popText(m.by .. " が金のお客さんに届けた！", YEL)
		end
	elseif m.t == "goldGot" then
		sfx("sfx_glow")
		popText("金のお客さん！ お代×" .. Cfg.GOLD_PAY .. "　" .. Cfg.netaName(m.k), YEL, "fxSpark")
	elseif m.t == "thanks" then
		sfx("sfx_glow")
		popText("ありがとう！", YEL, "fxSpark")
	elseif m.t == "codeRes" then
		codeMsg.Text = m.msg
		codeMsg.TextColor3 = if m.ok then GREEN else RED
	elseif m.t == "c" then
		if prof then
			prof.coins = m.c
			incN = m.inc or incN
			draw()
		end
	elseif m.t == "res" then
		if Cine.reveal and m.cust and m.got and #m.got > 0 and mode == "land" then
			Cine.reveal(m, showRes)
		else
			if Cine.revealClean then
				Cine.revealClean()
			end
			showRes(m)
		end
	elseif m.t == "other" then
		replay(m)
	end
end)

setIdle()

-- 窓はひとつずつ：新しく開いたら、ほかは閉じる（ネタのくわしくはネタ帳の上に重ねてよい）
local modals: { GuiObject } = { bookF, detF, dailyF, shopF, codeF, norenF }
for _, m in modals do
	m:GetPropertyChangedSignal("Visible"):Connect(function()
		if not m.Visible then
			return
		end
		-- ポヨンと開く
		local sc = m:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		sc.Parent = m
		sc.Scale = 0.8
		TS:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		for _, o in modals do
			if o ~= m and o.Visible then
				o.Visible = false
			end
		end
	end)
end
-- ネタのくわしくを閉じたら、ネタ帳にもどる（重ねずに切りかえる）
detF:GetPropertyChangedSignal("Visible"):Connect(function()
	if not detF.Visible and detF:GetAttribute("FromBook") then
		detF:SetAttribute("FromBook", false)
		-- ほかの窓が開いていなければ ネタ帳へ
		for _, o in modals do
			if o.Visible then
				return
			end
		end
		bookF.Visible = true
	end
end)

-- 空中を舞う粒（エリアごと：桜・火の粉・雪・星など）と、倍率の文字の色
do
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 160, 60)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 110, 170)) })
	gr.Rotation = 90
	gr.Parent = mulL
	mulL.TextStrokeColor3 = Color3.fromRGB(70, 30, 20)
	mulL.TextStrokeTransparency = 0

	local rgb = Color3.fromRGB
	-- { 色, 絵, 数, 光る }
	local FX = {
		{ rgb(255, 180, 210), "tx_petal", 8, 0 },
		{ rgb(255, 190, 215), "tx_petal", 8, 0 },
		{ rgb(255, 150, 60), "tx_dot", 18, 1 },
		{ rgb(200, 235, 255), "tx_dot", 6, 0.3 },
		{ rgb(255, 255, 230), "tx_dot", 6, 0.6 },
		{ rgb(120, 200, 90), "tx_petal", 10, 0 },
		{ rgb(255, 185, 210), "tx_petal", 8, 0 },
		{ rgb(240, 110, 40), "tx_petal", 10, 0 },
		{ rgb(255, 255, 255), "tx_dot", 35, 0.2 },
		{ rgb(255, 210, 240), "tx_dot", 8, 0.5 },
		{ rgb(200, 170, 255), "tx_dot", 30, 1 },
		{ rgb(235, 235, 255), "tx_dot", 6, 0.6 },
	}
	local box = Instance.new("Part")
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch = true, false, false, false
	box.Transparency = 1
	box.Size = Vector3.new(50, 24, 40)
	box.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Size = NumberSequence.new(0.5)
	pe.Lifetime = NumberRange.new(3, 5)
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(-2, -1.2, 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.LightInfluence = 0
	pe.Parent = box
	local cur = 0
	-- クリスマスの あいだは 桜の 花びらの かわりに 雪
	local SNOW = { rgb(255, 255, 255), "tx_dot", 22, 0.3 }
	local xm, xmT = false, 0
	RunService.RenderStepped:Connect(function()
		local c = cam.CFrame
		box.CFrame = CFrame.new(c.Position + c.LookVector * 30)
		local _, ai = Cfg.areaAt(c.Position.X + 30)
		if os.clock() > xmT then
			xmT = os.clock() + 5
			xm = Cfg.isXmas(workspace:GetServerTimeNow())
		end
		local f0 = FX[ai] or FX[1]
		local snow = xm and f0[2] == "tx_petal" and f0[1].R > 0.9 and f0[1].G < 0.8 and f0[1].B > 0.7
		local key = ai * 2 + (if snow then 1 else 0)
		if key ~= cur then
			cur = key
			local f = if snow then SNOW else f0
			pe.Acceleration = if snow then Vector3.new(-0.5, -1.5, 0) else Vector3.new(-2, -1.2, 0)
			pe.Color = ColorSequence.new(f[1])
			pe.Texture = IMG[f[2]] or ""
			pe.Rate = f[3]
			pe.LightEmission = f[4]
		end
	end)
end

-- 道のまん中に ならぶ光る粒（取ると寿司に吸いこまれる。見た目の演出で、コインは距離の分と同じ）
do
	local rgb = Color3.fromRGB
	local GEM = { rgb(255, 210, 60), rgb(255, 150, 190), rgb(255, 120, 50), rgb(90, 200, 255), rgb(255, 230, 120), rgb(140, 230, 90), rgb(255, 200, 80), rgb(255, 130, 60), rgb(170, 220, 255), rgb(255, 170, 230), rgb(190, 140, 255), rgb(230, 230, 255) }
	local GAP, N = 5, 48
	local fold = Instance.new("Folder")
	fold.Name = "SF_Trail"
	fold.Parent = workspace
	local pool: { BasePart } = {}
	local slotK: { number } = {}
	for j = 1, N do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Size = Vector3.new(0.9, 0.9, 0.9)
		p.Transparency = 1
		p.Parent = fold
		pool[j] = p
		slotK[j] = -1
	end
	local got: { [number]: boolean } = {}
	local wasFly = false
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local flying = mode == "fly" or mode == "land"
		if mode == "fly" and not wasFly then
			got = {}
			for j = 1, N do
				slotK[j] = -1
			end
		end
		wasFly = mode == "fly"
		if not flying or not sushi then
			for j = 1, N do
				pool[j].Transparency = 1
			end
			return
		end
		local sp = (sushi :: Model):GetPivot().Position
		local base = math.max(3, math.floor((cam.CFrame.Position.X - 6) / GAP))
		for k = base, base + N - 1 do
			local j = (k % N) + 1
			local p = pool[j]
			local x = k * GAP
			if slotK[j] ~= k then
				slotK[j] = k
				local _, ai = Cfg.areaAt(x)
				p.Color = GEM[ai] or GEM[1]
				p.Size = Vector3.new(0.9, 0.9, 0.9)
				p.Transparency = if got[k] or x > Cfg.END_X then 1 else 0
			end
			if not got[k] and x <= Cfg.END_X then
				if mode == "fly" and sp.X >= x then
					got[k] = true
					-- 寿司へ吸いこまれる
					local tw = TS:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = sp + Vector3.new(2, 0, 0), Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 0.6 })
					tw:Play()
					tw.Completed:Connect(function()
						if slotK[j] == k then
							p.Transparency = 1
						end
					end)
					if k % 4 == 0 then
						sfx("sfx_coin", 0.12)
					end
				else
					p.CFrame = CFrame.new(x, 1.6 + math.sin(t * 4 + k) * 0.35, 0) * CFrame.Angles(0, t * 3 + k, math.rad(45))
				end
			end
		end
	end)
end

-- ===== 下駄にならべる窓（空いた下駄をタップ／右の「下駄」ボタン）=====
do
	local getaF = panel(660, 390, "下駄にならべる", 40)
	local DARK = Color3.fromRGB(80, 45, 20)
	local sel = 1
	-- 左：下駄の一覧
	local gridF = Instance.new("Frame")
	gridF.BackgroundTransparency = 1
	gridF.Size = UDim2.fromOffset(330, 220)
	gridF.Position = UDim2.fromOffset(18, 60)
	gridF.Parent = getaF
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(36, 36)
	gl.CellPadding = UDim2.fromOffset(5, 6)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = gridF
	-- 右：持っているネタ
	local listF = Instance.new("ScrollingFrame")
	listF.BackgroundColor3 = CREAM
	listF.BackgroundTransparency = 0.2
	listF.Size = UDim2.fromOffset(280, 260)
	listF.Position = UDim2.fromOffset(362, 60)
	listF.ScrollBarThickness = 6
	listF.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listF.CanvasSize = UDim2.new()
	listF.Parent = getaF
	round(listF, 10)
	local ll = Instance.new("UIListLayout")
	ll.Padding = UDim.new(0, 4)
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Parent = listF
	local lp = Instance.new("UIPadding")
	lp.PaddingTop = UDim.new(0, 4)
	lp.PaddingLeft = UDim.new(0, 4)
	lp.PaddingRight = UDim.new(0, 8)
	lp.Parent = listF
	local infoL = txt(getaF, UDim2.fromOffset(330, 40), UDim2.fromOffset(18, 286), 15, CREAM)
	infoL.TextWrapped = true
	local offB = btn(getaF, "はずす", UDim2.fromOffset(130, 46), UDim2.fromOffset(18, 330), RED)
	local autoB = btn(getaF, "つよい順に ならべる", UDim2.fromOffset(250, 46), UDim2.fromOffset(160, 330), GREEN)
	local function cur(): { string }
		local g = tostring(me:GetAttribute("Geta") or "")
		return if g == "" then {} else string.split(g, ",")
	end
	local function tint(tier: number): Color3
		return Cfg.TIER_COL[tier + 1] or Color3.new(1, 1, 1)
	end
	local draw: () -> ()
	draw = function()
		for _, c in gridF:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for _, c in listF:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local g = cur()
		if sel > #g then
			sel = math.max(1, #g)
		end
		local used: { [string]: number } = {}
		for _, k in g do
			if k ~= "" then
				used[k] = (used[k] or 0) + 1
			end
		end
		for i, k in g do
			local b = Instance.new("ImageButton")
			b.LayoutOrder = i
			b.BackgroundColor3 = if i == sel then YEL else Color3.fromRGB(215, 170, 115)
			b.AutoButtonColor = true
			b.Image = ""
			b.Parent = gridF
			round(b, 8)
			stroke(b, if i == sel then 3 else 2, if i == sel then Color3.fromRGB(255, 255, 255) else nil)
			local id, tier = Cfg.parseKey(k)
			if id then
				-- 顔つきの寿司キャラ
				local vp = sushiVP(b, k, 36, UDim2.fromScale(0.5, 0.5), true)
				vp.AnchorPoint = Vector2.new(0.5, 0.5)
				vp.ZIndex = 1
				if tier > 0 then
					local s0 = Instance.new("UIStroke")
					s0.Thickness = 3
					s0.Color = tint(tier)
					s0.Parent = b
				end
			end
			b.Activated:Connect(function()
				sel = i
				sfx("sfx_tap")
				draw()
			end)
		end
		-- ネタの一覧（かせぎの多い順）
		local keys = {}
		if prof and prof.inv then
			for k, n in prof.inv do
				if type(n) == "number" and n > 0 and Cfg.isSushi(k) then
					table.insert(keys, k)
				end
			end
		end
		table.sort(keys, function(a, b)
			local x, y = Cfg.incOf(a), Cfg.incOf(b)
			if x ~= y then
				return x > y
			end
			return a < b
		end)
		for o, k in keys do
			local id, tier = Cfg.parseKey(k)
			local left = (prof.inv[k] or 0) - (used[k] or 0)
			local r = Instance.new("TextButton")
			r.Text = ""
			r.LayoutOrder = o
			r.Size = UDim2.new(1, 0, 0, 44)
			r.BackgroundColor3 = if left > 0 then Color3.new(1, 1, 1) else Color3.fromRGB(205, 200, 195)
			r.AutoButtonColor = left > 0
			r.Parent = listF
			round(r, 8)
			if id then
				local vp = sushiVP(r, k, 42, UDim2.fromOffset(3, 1), true)
				vp.ZIndex = 1
				if tier > 0 then
					local s0 = Instance.new("UIStroke")
					s0.Thickness = 2
					s0.Color = tint(tier)
					s0.Parent = vp
				end
			end
			local nm = txt(r, UDim2.new(1, -56, 0, 22), UDim2.fromOffset(48, 2), 15, DARK)
			nm.TextStrokeTransparency = 1
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.Text = Cfg.netaName(k)
			local sub = txt(r, UDim2.new(1, -56, 0, 18), UDim2.fromOffset(48, 23), 12, Color3.fromRGB(120, 90, 60))
			sub.TextStrokeTransparency = 1
			sub.TextXAlignment = Enum.TextXAlignment.Left
			sub.Text = "+" .. Cfg.fmt(Cfg.incOf(k) * mulN) .. " / 秒　のこり " .. left .. " こ"
			r.Activated:Connect(function()
				if left <= 0 then
					return
				end
				sfx("sfx_coin", 0.4)
				ev:FireServer({ t = "geta", i = sel, k = k })
				-- つぎの空いた下駄へ
				local g2 = cur()
				for j = sel + 1, #g2 do
					if g2[j] == "" then
						sel = j
						break
					end
				end
			end)
		end
		if #keys == 0 then
			local e = txt(listF, UDim2.new(1, 0, 0, 60), UDim2.new(), 15, DARK)
			e.TextStrokeTransparency = 1
			e.TextWrapped = true
			e.Text = "まだネタがない。お客さんに届けて もらおう"
		end
		local k0 = g[sel] or ""
		infoL.Text = sel .. " 番の下駄：" .. (if k0 ~= "" then Cfg.netaName(k0) else "あいている") .. "\n下駄 " .. #g .. " まい（板前道場で ふやせる）"
	end
	offB.Activated:Connect(function()
		ev:FireServer({ t = "geta", i = sel, k = "" })
	end)
	autoB.Activated:Connect(function()
		sfx("sfx_coin", 0.5)
		ev:FireServer({ t = "getaAuto" })
	end)
	me:GetAttributeChangedSignal("Geta"):Connect(function()
		if getaF.Visible then
			draw()
		end
	end)
	openGeta = function(i: number)
		sel = i
		getaF.Visible = true
		local ok, err = pcall(draw)
		if not ok then
			warn("[SF] geta draw: " .. tostring(err))
		end
	end
	-- 自分の陣地にいるあいだは 画面下に「寿司をならべる」
	local setB = btn(ui, "寿司をならべる", UDim2.fromOffset(230, 56), UDim2.new(0.5, 0, 1, -24), GREEN, Vector2.new(0.5, 1))
	setB.Visible = false
	setB.Activated:Connect(function()
		local g = cur()
		local first = 1
		for j, k in g do
			if k == "" then
				first = j
				break
			end
		end
		openGeta(first)
	end)
	RunService.Heartbeat:Connect(function()
		local on = false
		local pi = me:GetAttribute("Plot")
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if mode == "idle" and hrp and type(pi) == "number" and Cfg.PLOTS[pi] then
			local c = Cfg.PLOTS[pi]
			local d = hrp.Position - c
			on = math.abs(d.X) < Cfg.PLOT_SIZE / 2 + 2 and math.abs(d.Z) < Cfg.PLOT_SIZE / 2 + 2
		end
		-- 「ならべる」は かばんの列の右はしに出す（ここでは 自分の店にいるかだけ伝える）
		setB.Visible = false
		Cine.inPlot = on and not getaF.Visible
	end)
	local getaB = iconBtn("ic_geta", "下駄", 4, Color3.fromRGB(150, 98, 52))
	getaB.Activated:Connect(function()
		local g = cur()
		local first = 1
		for j, k in g do
			if k == "" then
				first = j
				break
			end
		end
		openGeta(first)
	end)
	-- 窓はひとつずつ
	local others: { GuiObject } = { bookF, detF, dailyF, shopF, codeF, norenF }
	getaF:GetPropertyChangedSignal("Visible"):Connect(function()
		if getaF.Visible then
			local sc = getaF:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
			sc.Parent = getaF
			sc.Scale = 0.8
			TS:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			for _, o in others do
				o.Visible = false
			end
		end
	end)
	for _, o in others do
		o:GetPropertyChangedSignal("Visible"):Connect(function()
			if o.Visible then
				getaF.Visible = false
			end
		end)
	end
end

-- 投げる屋台（通りの先）：ここに来たときだけ 投げるボタンが出る
do
	local SPOT = Vector3.new(-10, 0, 0)
	local ring = Instance.new("Part")
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 120, 80)
	ring.Size = Vector3.new(0.2, 12, 12)
	ring.CFrame = CFrame.new(SPOT + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = 0.45
	ring.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 50)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 45
	bb.AlwaysOnTop = true
	bb.Parent = ring
	local l = txt(bb, UDim2.fromScale(1, 1), UDim2.new(), 24, YEL)
	l.TextStrokeTransparency = 0
	l.Text = "ここで投げる！"
	TS:Create(bb, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffsetWorldSpace = Vector3.new(0, 10, 0) }):Play()
	local wasNear = false
	RunService.Heartbeat:Connect(function()
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = false
		if hrp then
			near = ((hrp.Position - SPOT) * Vector3.new(1, 0, 1)).Magnitude < 9
		end
		Cine.near = near
		if mode == "idle" then
			mainB.Visible = near
			if near and not wasNear then
				-- ポンと出る
				local sc = mainB:FindFirstChildOfClass("UIScale")
				if sc then
					sc.Scale = 0.5
					TS:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				end
			end
		else
			-- わさびボタンは 飛んでいるあいだだけ（着地したら しまう）
			mainB.Visible = mode == "fly"
		end
		wasNear = near
		bb.Enabled = mode == "idle" and not near
		ring.Transparency = if near then 0.2 else 0.45
	end)
end

-- 陣地の空に 持ち主のアバターの顔（遠くからも見える）
do
	local shown: { [number]: number } = {}
	local bbs: { [number]: BillboardGui } = {}
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 then
			return
		end
		acc = 0
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		if not pf then
			return
		end
		for i, c in Cfg.PLOTS do
			local f = pf:FindFirstChild("p" .. i)
			local uid = f and f:GetAttribute("Owner")
			uid = if type(uid) == "number" then uid else 0
			if shown[i] ~= uid then
				shown[i] = uid
				if bbs[i] then
					bbs[i]:Destroy()
					bbs[i] = nil
				end
				local owner = if uid ~= 0 then Players:GetPlayerByUserId(uid) else nil
				if owner and f then
					local anchor = Instance.new("Part")
					anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
					anchor.Transparency = 1
					anchor.Size = Vector3.new(1, 1, 1)
					anchor.Position = Vector3.new(c.X, 46, c.Z)
					anchor.Parent = workspace
					local bb = Instance.new("BillboardGui")
					-- 大きさは スタッド（近いと大きすぎない・遠いと小さく）
					bb.Size = UDim2.fromScale(9, 11)
					bb.Adornee = anchor
					bb.Destroying:Connect(function()
						anchor:Destroy()
					end)
					bb.LightInfluence = 0
					bb.MaxDistance = 1000
					bb.AlwaysOnTop = false
					bb.ResetOnSpawn = false
					bb.Parent = pgui
					local ring = Instance.new("Frame")
					ring.BackgroundColor3 = if owner == me then YEL else CREAM
					ring.Size = UDim2.fromScale(0.86, 0.7)
					local ar = Instance.new("UIAspectRatioConstraint")
					ar.AspectRatio = 1
					ar.Parent = ring
					ring.AnchorPoint = Vector2.new(0.5, 0)
					ring.Position = UDim2.fromScale(0.5, 0)
					ring.Parent = bb
					round(ring, 999)
					stroke(ring, 4)
					local face = Instance.new("ImageLabel")
					face.BackgroundColor3 = Color3.fromRGB(200, 225, 245)
					face.Size = UDim2.fromScale(0.89, 0.89)
					face.AnchorPoint = Vector2.new(0.5, 0.5)
					face.Position = UDim2.fromScale(0.5, 0.5)
					face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. uid .. "&w=150&h=150"
					face.Parent = ring
					round(face, 999)
					local nm = txt(bb, UDim2.fromScale(1, 0.22), UDim2.fromScale(0.5, 0.75), 22, if owner == me then YEL else Color3.new(1, 1, 1), Vector2.new(0.5, 0))
					nm.TextStrokeTransparency = 0
					nm.TextScaled = true
					nm.Text = owner.DisplayName
					bbs[i] = bb
				end
			end
		end
	end)
end

-- 上のバーの寿司アイコン：顔つきのまぐろキャラ
do
	local ic = barF:FindFirstChild("Icon") :: ImageLabel?
	if ic then
		ic.ImageTransparency = 1
		local vp = sushiVP(ic, "maguro", 60, UDim2.fromScale(0.5, 0.5), true)
		vp.AnchorPoint = Vector2.new(0.5, 0.5)
		vp.ZIndex = 5
		for _, d in vp:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 6
			end
		end
	end
end

-- お客さんは道に並べない（金のお客さんだけ見せる）
task.spawn(function()
	local acc = 1
	local hooked: Instance? = nil
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local w = workspace:FindFirstChild("SF_World")
		local f = w and w:FindFirstChild("Cust")
		if not f then
			return
		end
		if hooked ~= f then
			hooked = f
			-- アバターを着せかえたら もう一度かくす
			f.DescendantAdded:Connect(function(d)
				local mm = d
				while mm and mm.Parent ~= f do
					mm = mm.Parent
				end
				if mm then
					mm:SetAttribute("Dirty", true)
				end
			end)
			for _, mm in f:GetChildren() do
				mm:SetAttribute("Dirty", true)
			end
		end
		for _, m in f:GetChildren() do
			local i = tonumber(string.sub(m.Name, 2)) or 0
			local show = i > 0 and i == goldNow
			if m:GetAttribute("Shown") ~= show then
				m:SetAttribute("Shown", show)
				m:SetAttribute("Dirty", true)
			end
			if m:GetAttribute("Dirty") then
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = if show then 0 else 1
					elseif d:IsA("BillboardGui") and d.Name == "NameBB" then
						if not show and d.Enabled then
							d.Enabled = false
							d:SetAttribute("WasOn", true)
						elseif show and d:GetAttribute("WasOn") then
							d.Enabled = true
						end
					end
				end
				m:SetAttribute("Dirty", false)
			end
		end
	end)
end)

-- 着地のあと：寿司が落ちたところに お客さんが歩いてきて、拾って食べて 去っていく
-- → 空から光の玉。レアの色が 白→金→青→虹 と上がっていく（どこで止まるか ドキドキ）
-- → はじけて 新しい寿司。名前が 1 文字ずつうまって、大きさ・レア・かせぎ
task.spawn(function()
	local rg = Instance.new("ScreenGui")
	rg.Name = "SF_Reveal"
	rg.ResetOnSpawn = false
	rg.IgnoreGuiInset = true
	rg.ScreenInsets = Enum.ScreenInsets.None
	rg.DisplayOrder = 6
	rg.Parent = pgui
	local white = Instance.new("Frame")
	white.BackgroundColor3 = Color3.new(1, 1, 1)
	white.BackgroundTransparency = 1
	white.BorderSizePixel = 0
	white.Size = UDim2.fromScale(1, 1)
	white.ZIndex = 50
	white.Parent = rg
	local rareL = txt(rg, UDim2.new(1, 0, 0, 50), UDim2.fromScale(0.5, 0.6), 40, YEL, Vector2.new(0.5, 0.5))
	rareL.TextStrokeTransparency = 0
	rareL.Visible = false
	local nameL = txt(rg, UDim2.new(1, 0, 0, 60), UDim2.fromScale(0.5, 0.7), 48, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
	nameL.TextStrokeTransparency = 0
	nameL.Visible = false
	local incL = txt(rg, UDim2.new(1, 0, 0, 48), UDim2.fromScale(0.5, 0.8), 36, YEL, Vector2.new(0.5, 0.5))
	incL.TextStrokeTransparency = 0
	incL.Visible = false
	local function rainbowOn(l: TextLabel): UIGradient
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
		})
		g.Enabled = false
		g.Parent = l
		return g
	end
	local rbInc = rainbowOn(incL)
	local rbName = rainbowOn(nameL)
	local rbRare = rainbowOn(rareL)
	local skipHint = txt(rg, UDim2.fromOffset(240, 24), UDim2.new(0.5, 0, 1, -18), 16, CREAM, Vector2.new(0.5, 1))
	skipHint.Text = "タップでとばす"
	skipHint.TextStrokeTransparency = 0.3
	skipHint.Visible = false
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "SF_RevealCC"
	cc.Parent = game:GetService("Lighting")

	local token = 0
	local trash: { Instance } = {}
	local skip = false
	-- 降臨シーンで 鳴らした音（とばしたら 止める）
	local revSnd: { Sound } = {}
	local function stopRevSnd()
		for _, so in revSnd do
			if so.Parent then
				so:Stop()
				so:Destroy()
			end
		end
		revSnd = {}
	end
	function Cine.revealClean()
		Cine.bgmPh = nil
		stopRevSnd()
		pcall(function()
			local jb = pgui:FindFirstChild("TouchGui") and (pgui :: any).TouchGui:FindFirstChild("JumpButton", true)
			if jb then
				jb.Visible = true
			end
		end)
		token += 1
		for _, d in trash do
			d:Destroy()
		end
		trash = {}
		if Cine.landSushi then
			Cine.landSushi:Destroy()
			Cine.landSushi = nil
		end
		nameL.Visible = false
		incL.Visible = false
		rareL.Visible = false
		skipHint.Visible = false
		rbInc.Enabled, rbName.Enabled, rbRare.Enabled = false, false, false
		cc.Brightness, cc.Saturation, cc.Contrast = 0, 0, 0
	end
	UIS.InputBegan:Connect(function(input, gp)
		if gp or not skipHint.Visible then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
			skip = true
			stopRevSnd()
		end
	end)
	local function ease(k: number): number
		return 1 - (1 - k) ^ 3
	end
	local function inout(k: number): number
		return if k < 0.5 then 4 * k * k * k else 1 - (-2 * k + 2) ^ 3 / 2
	end
	-- お客さん（道に並んでいた人の すがたを借りる）
	local function makeWalker(i: number): (Model?, BasePart?, number)
		local src = custModel(i)
		if not src then
			return nil, nil, 0
		end
		local m = src:Clone()
		m.Name = "SF_Walker"
		local avM = m:FindFirstChild("Av")
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
				-- アバターの体は 関節で動かす（根っこだけ固定）
				d.Anchored = avM == nil or not d:IsDescendantOf(avM) or d.Name == "HumanoidRootPart"
				d.CanCollide = false
			elseif d:IsA("Highlight") or d:IsA("ParticleEmitter") then
				d:Destroy()
			elseif d:IsA("BillboardGui") and d.Name ~= "NameBB" and d.Name ~= "FaceBB" then
				d:Destroy()
			end
		end
		local av = m:FindFirstChild("Av") :: Model?
		local root: BasePart? = nil
		local hy = 0
		if av then
			local hrp = av:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp then
				m.PrimaryPart = hrp
				root = hrp
				hy = hrp.Position.Y
			end
			local nb = m:FindFirstChild("NameBB", true) :: BillboardGui?
			if nb then
				nb.Enabled = true
			end
		end
		if not root then
			-- アバターがまだ：顔の絵の人
			local body = m:FindFirstChild("Body") :: BasePart?
			if body then
				body.Transparency = 0
			end
			local fb = m:FindFirstChild("FaceBB", true) :: BillboardGui?
			if fb then
				fb.Enabled = true
			end
			root = m.PrimaryPart
			hy = if root then root.Position.Y else 4.3
		end
		m.Parent = workspace
		table.insert(trash, m)
		return m, root, hy
	end
	local function headOf(m: Model): BasePart?
		local av = m:FindFirstChild("Av")
		local h = av and av:FindFirstChild("Head") :: BasePart?
		return h or m:FindFirstChild("Head") :: BasePart?
	end
	local function bubble(m: Model, text: string, col: Color3)
		local h = headOf(m)
		if not h then
			return
		end
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(220, 50)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.Adornee = h
		bb.Parent = m
		local l = txt(bb, UDim2.fromScale(1, 1), UDim2.new(), 30, col)
		l.TextStrokeTransparency = 0
		l.Text = text
		l.TextSize = 10
		TS:Create(l, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 30 }):Play()
	end

	function Cine.reveal(m: any, done: (any) -> ())
		lastRes = m
		token += 1
		local my = token
		Cine.bgmPh = "eat"
		skip = false
		local alive = function()
			return token == my and mode == "land"
		end
		local best = m.got[1]
		for _, k in m.got do
			if Cfg.incOf(k) > Cfg.incOf(best) then
				best = k
			end
		end
		local bid, bTier, bSize = Cfg.parseKey(best)
		local P = Vector3.new(Cine.landX or Cfg.LAUNCH.X, 0, 0)
		local ls = Cine.landSushi
		if ls then
			placeSushi(ls, P.X, 0.8, 0)
			setFace(ls, 1)
		end
		info.Visible = false
		-- 着地したら 場所・きょり・金の皿・わさび／ジャンプのボタンは しまう（結果の板に きょりは出る）
		distL.Visible, bannerF.Visible, mulL.Visible, mainB.Visible, speedF.Visible = false, false, false, false, false
		pcall(function()
			local jb = pgui:FindFirstChild("TouchGui") and (pgui :: any).TouchGui:FindFirstChild("JumpButton", true)
			if jb then
				jb.Visible = false
			end
		end)
		if Cine.bars then
			Cine.bars(true)
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 60
		-- はじめての キャラと 虹は さいごまで 見てもらう（とばせない）
		skipHint.Visible = not (m.fresh == true or bTier == 3)
		local function run(dur: number, f: (number) -> ())
			local t = 0
			while t < dur and alive() and not skip do
				t += RunService.RenderStepped:Wait()
				f(math.clamp(t / dur, 0, 1))
			end
		end
		task.spawn(function()
			local okW, errW = pcall(function()
				local side = if math.random() < 0.5 then 1 else -1
				local wm, root, hy = makeWalker(m.cust)
				local start = Vector3.new(P.X + math.random(-4, 4), hy, side * 17)
				local stand = Vector3.new(P.X, hy, side * 2.2)
				local look0 = Vector3.new(P.X, hy, 0)
				if wm then
					wm:PivotTo(CFrame.lookAt(start, look0))
				end
				-- 歩く・立つ アニメと、腕の形（寿司を持つ・口へ運ぶ）
				local hum = if wm then wm:FindFirstChildWhichIsA("Humanoid", true) else nil
				local walkT: any = nil
				local idleT: any = nil
				local rs: Motor6D? = nil
				local re: Motor6D? = nil
				local rs0, re0 = CFrame.new(), CFrame.new()
				local hand: BasePart? = nil
				if hum and wm then
					local an = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
					an.Parent = hum
					local a1 = Instance.new("Animation")
					a1.AnimationId = "rbxassetid://507777826"
					local a2 = Instance.new("Animation")
					a2.AnimationId = "rbxassetid://507766388"
					pcall(function()
						walkT = (an :: Animator):LoadAnimation(a1)
						idleT = (an :: Animator):LoadAnimation(a2)
					end)
					local av = wm:FindFirstChild("Av")
					local ua = av and av:FindFirstChild("RightUpperArm")
					local la = av and av:FindFirstChild("RightLowerArm")
					rs = ua and ua:FindFirstChild("RightShoulder") :: Motor6D?
					re = la and la:FindFirstChild("RightElbow") :: Motor6D?
					if rs then
						rs0 = rs.C0
					end
					if re then
						re0 = re.C0
					end
					hand = av and av:FindFirstChild("RightHand") :: BasePart?
					-- 関節が書きかえられないアバターもある（C0 が読みとり専用）→ 腕は動かさず 口の前で食べる
					local okJ = pcall(function()
						if rs then
							(rs :: any).C0 = rs0
						end
						if re then
							(re :: any).C0 = re0
						end
					end)
					if not okJ or not rs or not re then
						rs, re, hand = nil, nil, nil
					end
				end
				-- 腕の形：sh=肩を前へ上げる角度、el=ひじを曲げる角度、yw=内側へ
				local pose = { sh = 0, el = 0, yw = 0 }
				local function setPose(sh: number, el: number, yw: number)
					pose.sh, pose.el, pose.yw = sh, el, yw
					if rs and re then
						local ok = pcall(function()
							(rs :: any).C0 = rs0 * CFrame.Angles(math.rad(sh), math.rad(yw), 0);
							(re :: any).C0 = re0 * CFrame.Angles(math.rad(el), 0, 0)
						end)
						if not ok then
							rs, re, hand = nil, nil, nil
						end
					end
				end
				local function poseTo(dur: number, sh: number, el: number, yw: number, f: ((number) -> ())?)
					local a, b, c = pose.sh, pose.el, pose.yw
					run(dur, function(k)
						local e = ease(k)
						setPose(a + (sh - a) * e, b + (el - b) * e, c + (yw - c) * e)
						if f then
							f(k)
						end
					end)
					setPose(sh, el, yw)
				end
				-- 寿司を手に持たせる（手がなければ 顔の前）
				local held = false
				local function holdSushi()
					if not (ls and ls.Parent and held) then
						return
					end
					if hand then
						local fwd = if wm then (wm:GetPivot().LookVector) else Vector3.new(0, 0, -1)
						local p = hand.Position - hand.CFrame.UpVector * 0.45
						ls:PivotTo(CFrame.lookAt(p, p + fwd) * CFrame.Angles(0, math.pi / 2, 0))
					elseif wm then
						local h = headOf(wm)
						if h then
							-- 腕のかわりに 寿司が 口へ近づいたり はなれたり（パクッ）
							local f = math.clamp(pose.el / 105, 0, 1)
							local lv = wm:GetPivot().LookVector
							local p = h.Position + lv * (1.7 - 0.9 * f) - Vector3.new(0, 1.1 - 0.75 * f, 0)
							ls:PivotTo(CFrame.lookAt(p, p + lv) * CFrame.Angles(0, math.pi / 2, 0))
						end
					end
				end
				local function faceTo(pos: Vector3, at: Vector3)
					if wm then
						local d = Vector3.new(at.X - pos.X, 0, at.Z - pos.Z)
						if d.Magnitude < 0.05 then
							d = Vector3.new(0, 0, -1)
						end
						wm:PivotTo(CFrame.lookAt(pos, pos + d))
					end
				end
				-- ① 寿司のアップ → お客さんが歩いてくる（歩くアニメ・一定の速さ）
				local camA = P + Vector3.new(-6, 2.2, -side * 5)
				local walkDur = (start - stand).Magnitude / 7
				if walkT then
					walkT:Play(0.1)
				end
				run(walkDur + 0.4, function(k)
					local t = k * (walkDur + 0.4)
					local wk = math.clamp(t / walkDur, 0, 1)
					local pos = start:Lerp(stand, wk)
					faceTo(pos, look0)
					if wk >= 1 and walkT and walkT.IsPlaying then
						walkT:Stop(0.2)
						if idleT then
							idleT:Play(0.2)
						end
					end
					local mid = (P + Vector3.new(0, 1, 0)):Lerp(Vector3.new(pos.X, 2.2, pos.Z), 0.4)
					cam.CFrame = CFrame.lookAt(camA:Lerp(P + Vector3.new(-4.5, 1.6, -side * 4), ease(k)), mid)
				end)
				if walkT and walkT.IsPlaying then
					walkT:Stop(0.2)
					if idleT then
						idleT:Play(0.2)
					end
				end
				faceTo(stand, look0)
				if not alive() then
					return
				end
				-- ② 手をのばして拾う → 手に持って 3 口で食べる
				local head = if wm then headOf(wm) else nil
				local camB = (if head then head.Position else P + Vector3.new(0, 4, side * 2)) + Vector3.new(-5, 0.4, -side * 4.5)
				local function camLook()
					local at = if ls and ls.Parent then ls:GetPivot().Position else (if head then head.Position else P)
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position:Lerp(camB, 0.12), at:Lerp(if head then head.Position else at, 0.5))
				end
				poseTo(0.35, 40, 0, 0, function()
					camLook()
				end)
				sfx("sfx_tap", 0.7)
				if ls and ls.Parent then
					ls:ScaleTo(0.5)
				end
				held = true
				poseTo(0.35, 45, 70, 10, function()
					holdSushi()
					camLook()
				end)
				for b = 1, 3 do
					if not alive() then
						break
					end
					-- 口へ
					poseTo(0.2, 70, 105, 30, function()
						holdSushi()
						camLook()
					end)
					sfx("sfx_tap", 0.9)
					if ls and ls.Parent then
						if b >= 3 then
							ls:Destroy()
						else
							ls:ScaleTo(0.5 * (1 - b * 0.3))
						end
					end
					if head then
						dust(head.Position + (if wm then wm:GetPivot().LookVector else Vector3.zero) * 0.8 - Vector3.new(0, 0.4, 0), 4)
					end
					-- もぐもぐ
					poseTo(0.22, 45, 70, 10, function()
						holdSushi()
						camLook()
					end)
				end
				held = false
				poseTo(0.25, 0, 0, 0)
				if not alive() then
					return
				end
				if wm then
					bubble(wm, if m.cp then "おいしい！！" else "ごちそうさま！", if m.cp then YEL else Color3.new(1, 1, 1))
				end
				sfx(if m.cp then "sfx_perfect" else "sfx_catch", 0.8)
				-- ③ 歩いて去っていく（最後まで見送る）→ 見えなくなってから カメラが空を見上げる
				local away = Vector3.new(P.X + side * 3, hy, side * 22)
				local camC = P + Vector3.new(-9, 1.5, -side * 9)
				if idleT then
					idleT:Stop(0.2)
				end
				if walkT then
					walkT:Play(0.2)
				end
				local leaveDur = (away - stand).Magnitude / 7
				local wParts: { BasePart } = {}
				if wm then
					for _, d in wm:GetDescendants() do
						if d:IsA("BasePart") and d.Transparency < 1 then
							table.insert(wParts, d)
						end
					end
				end
				-- ③-1 背中を見送る。遠くで すうっと消える
				run(leaveDur, function(k)
					local pos = stand:Lerp(away, k)
					faceTo(pos, away + Vector3.new(0, 0, side))
					local at = Vector3.new(pos.X, 2.2, pos.Z):Lerp(P + Vector3.new(0, 2, 0), 0.35)
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position:Lerp(camC, 0.05), at)
					local fade = math.clamp((k - 0.7) / 0.3, 0, 1)
					for _, d in wParts do
						d.LocalTransparencyModifier = fade
					end
				end)
				if wm then
					wm:Destroy()
					wm = nil
				end
				if not alive() then
					return
				end
				-- ③-2 しん…と静かになって 空を見上げる
				local look1 = cam.CFrame.Position + cam.CFrame.LookVector * 20
				run(1.1, function(k)
					local e = inout(k)
					local up = look1:Lerp(Vector3.new(P.X, 32, 0), e)
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position:Lerp(camC, 0.08), up)
					cc.Brightness = -0.12 * e
					cc.Contrast = 0.15 * e
				end)
				if wm then
					wm:Destroy()
				end
				if not alive() then
					return
				end
			end)
			if not okW then
				-- 食べる演出で こけても 先へすすむ（原因を 画面に小さく出す）
				skipHint.Text = "タップでとばす  [" .. string.sub(tostring(errW), -90) .. "]"
				local w = workspace:FindFirstChild("SF_Walker")
				if w then
					w:Destroy()
				end
				if ls and ls.Parent then
					ls:Destroy()
				end
			end
			if not alive() then
				return
			end
			-- ④ 光の玉が ゆっくり降りてくる。かせぎの数字も いっしょに。色が上がるたびに ピカッ
			Cine.bgmPh = "orb"
			local steps = { 0 }
			for t = 1, bTier do
				table.insert(steps, t)
			end
			local orb = Instance.new("Part")
			orb.Anchored, orb.CanCollide, orb.CanQuery, orb.CanTouch, orb.CastShadow = true, false, false, false, false
			orb.Shape = Enum.PartType.Ball
			orb.Material = Enum.Material.Neon
			orb.Color = Color3.new(1, 1, 1)
			orb.Size = Vector3.new(3, 3, 3)
			orb.Parent = workspace
			table.insert(trash, orb)
			local beam = Instance.new("Part")
			beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = true, false, false, false, false
			beam.Shape = Enum.PartType.Cylinder
			beam.Material = Enum.Material.Neon
			beam.Color = Color3.new(1, 1, 1)
			beam.Transparency = 0.6
			beam.Size = Vector3.new(80, 2.4, 2.4)
			beam.CFrame = CFrame.new(P + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90))
			beam.Parent = workspace
			table.insert(trash, beam)
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = IMG.fxSpark or ""
			pe.LightEmission = 1
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1.2), NumberSequenceKeypoint.new(1, 0) })
			pe.Lifetime = NumberRange.new(0.4, 0.8)
			pe.Speed = NumberRange.new(3, 7)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Rate = 25
			pe.Parent = orb
			local H = 34
			local camD = P + Vector3.new(-11, 2.5, 9)
			local stepAt = {}
			for i = 2, #steps do
				-- だんだん間をつめて ドキドキさせる
				stepAt[i] = 0.3 + 0.55 * ((i - 1) / #steps) ^ 0.8
			end
			local cur = 1
			local baseSize = 2.6 + bSize * 0.5
			-- かせぎの数字：玉といっしょに 上から降りてくる。ドクン、ドクンと脈打ちながら 数がふえる
			-- レアが上がると 色が変わって 数が一気にはね上がる（ふつう → ゴールド → ダイヤ → 虹）
			local incAt = {}
			for t = 0, bTier do
				incAt[t] = math.max(1, math.floor(Cfg.incOf(Cfg.keyOf(bid :: string, t, bSize)) * mulN + 0.5))
			end
			-- 画面の上に出す（玉の すぐ上。画面の外へは はみ出さない）
			local nb = Instance.new("Frame")
			nb.Name = "SF_IncBB"
			nb.BackgroundTransparency = 1
			nb.AnchorPoint = Vector2.new(0.5, 1)
			nb.Size = UDim2.fromOffset(460, 170)
			nb.Position = UDim2.fromScale(0.5, 0.4)
			nb.Parent = rg
			table.insert(trash, nb)
			local function placeNum()
				local vs = cam.ViewportSize
				local top = orb.Position + Vector3.new(0, orb.Size.Y * 0.5 + 0.2, 0)
				local v = cam:WorldToViewportPoint(top)
				local x = math.clamp(v.X, math.min(240, vs.X * 0.5), math.max(vs.X - 240, vs.X * 0.5))
				-- 下は 画面の 7 割まで、上は 黒帯の下（数字が 全部見える高さ）
				local y = math.clamp(v.Y, math.min(vs.Y * 0.14 + 170, vs.Y * 0.7), vs.Y * 0.7)
				nb.Position = UDim2.fromOffset(x, y)
			end
			-- うしろの 光のすじ（くるくる回る）
			local rays = Instance.new("Frame")
			rays.BackgroundTransparency = 1
			rays.AnchorPoint = Vector2.new(0.5, 0.5)
			rays.Position = UDim2.fromScale(0.5, 0.6)
			rays.Size = UDim2.fromOffset(300, 300)
			rays.ZIndex = 1
			rays.Parent = nb
			local rayFr: { Frame } = {}
			for i = 0, 5 do
				local r = Instance.new("Frame")
				r.BorderSizePixel = 0
				r.BackgroundColor3 = Color3.new(1, 1, 1)
				r.AnchorPoint = Vector2.new(0.5, 0.5)
				r.Position = UDim2.fromScale(0.5, 0.5)
				r.Size = UDim2.new(0, 26, 1, 0)
				r.Rotation = i * 30
				r.ZIndex = 1
				local g = Instance.new("UIGradient")
				g.Rotation = 90
				g.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				})
				g.Parent = r
				r.Parent = rays
				table.insert(rayFr, r)
			end
			-- レアの名前（上がるたびに ポン）
			local tierL = Instance.new("TextLabel")
			tierL.BackgroundTransparency = 1
			tierL.AnchorPoint = Vector2.new(0.5, 0.5)
			tierL.Position = UDim2.fromScale(0.5, 0.17)
			tierL.Size = UDim2.new(1, 0, 0, 44)
			tierL.Font = Enum.Font.FredokaOne
			tierL.TextSize = 34
			tierL.TextColor3 = Color3.new(1, 1, 1)
			tierL.Text = ""
			tierL.ZIndex = 3
			local tStroke = Instance.new("UIStroke")
			tStroke.Thickness = 3
			tStroke.Color = Color3.fromRGB(30, 18, 10)
			tStroke.Parent = tierL
			local tGrad = rainbowOn(tierL)
			tierL.Parent = nb
			-- 数字（太い ふちどり・上から光るグラデ）
			local numL = Instance.new("TextLabel")
			numL.BackgroundTransparency = 1
			numL.AnchorPoint = Vector2.new(0.5, 0.5)
			numL.Position = UDim2.fromScale(0.5, 0.62)
			numL.Size = UDim2.new(1, 0, 0, 110)
			numL.Font = Enum.Font.FredokaOne
			numL.RichText = true
			numL.TextSize = 64
			numL.TextColor3 = Color3.new(1, 1, 1)
			numL.ZIndex = 3
			local nStroke = Instance.new("UIStroke")
			nStroke.Thickness = 5
			nStroke.Color = Color3.fromRGB(30, 18, 10)
			nStroke.Parent = numL
			local nGrad = Instance.new("UIGradient")
			nGrad.Rotation = 90
			nGrad.Parent = numL
			numL.Parent = nb
			local RAINBOW = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
			})
			local function paintNum(t: number)
				if t >= 3 then
					nGrad.Color = RAINBOW
					nGrad.Rotation = 0
					nStroke.Color = Color3.fromRGB(70, 20, 90)
				else
					local c = if t == 0 then Color3.fromRGB(150, 255, 150) else Cfg.TIER_COL[t + 1]
					nGrad.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(c, 0.25), c)
					nGrad.Rotation = 90
					nStroke.Color = if t == 0 then Color3.fromRGB(20, 70, 30) elseif t == 1 then Color3.fromRGB(110, 60, 0) else Color3.fromRGB(10, 50, 110)
				end
				for _, r in rayFr do
					r.BackgroundColor3 = if t == 0 then Color3.fromRGB(255, 255, 230) else Cfg.TIER_COL[t + 1]
				end
			end
			paintNum(0)
			-- 心臓の音（ドクン：低い音を 2 つ重ねる）
			local function beatSnd(v: number, sp: number, nm: string?)
				local id = SND[nm or "sfx_heart"] or SND.sfx_bounce
				-- とばしたあとは はじける音だけ
				if muted or not id or (skip and nm ~= "sfx_burst") then
					return
				end
				local so = Instance.new("Sound")
				so.SoundId = id
				so.Volume = v
				so.PlaybackSpeed = sp
				so.Parent = SoundService
				so:Play()
				table.insert(revSnd, so)
				so.Ended:Connect(function()
					so:Destroy()
				end)
				task.delay(8, function()
					if so.Parent then
						so:Destroy()
					end
				end)
			end
			local disp = 0 -- いま 見えている数
			local rollFrom, rollTo, rollT = 0, 0, -1 -- 一気に はね上がる 途中
			local nextBeat, dubAt = 0.25, -1
			local lubK, dubK = -9, -9 -- 最後に ドクンとした時刻
			local popK = -9 -- レアが上がった時刻
			local dur = 3.4 + 0.35 * bTier
			local clock = 0
			local lastTick = 0
			local function setNum(n: number, ts: number)
				numL.TextSize = ts
				numL.Text = "+" .. Cfg.fmt(n) .. "<font size=\"" .. math.floor(ts * 0.5) .. "\"> / 秒</font>"
			end
			setNum(0, 64)
			-- ===== 召喚の 演出の 種類（v138）=====
			-- 虹のときは 半分の確率で「虹確定」：さいしょから 虹色で 降りてくる
			-- 〇〇タイム中は その タイムの かざり（花火・月の光・泡・風・雪とプレゼント）
			local rv = { ev = tostring(Lighting:GetAttribute("Ev") or ""), kaku = bTier == 3 and math.random() < 0.5, parts = {} :: { Instance } }
			do
				local function emit(col: ColorSequence, sp: NumberRange, life: NumberRange, acc: Vector3, rate: number, sz: number): ParticleEmitter
					local q = Instance.new("ParticleEmitter")
					q.Texture = IMG.fxSpark or "rbxasset://textures/particles/sparkles_main.dds"
					q.LightEmission = 0.8
					q.Color = col
					q.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, sz), NumberSequenceKeypoint.new(1, 0) })
					q.Speed = sp
					q.Lifetime = life
					q.Acceleration = acc
					q.SpreadAngle = Vector2.new(180, 180)
					q.Rate = rate
					q.Parent = orb
					return q
				end
				local cs = ColorSequence.new
				if rv.kaku then
					steps = { 3 }
					tierL.Text = "虹確定！！！"
					tGrad.Enabled = true
					paintNum(3)
					popK = 0
					flash(1)
					sfx("sfx_tierup", 1)
					sfx("sfx_glow", 1)
					emit(cs({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 140, 255)) }), NumberRange.new(6, 12), NumberRange.new(0.6, 1.1), Vector3.zero, 60, 1.6)
				elseif rv.ev == "fest" then
					tierL.Text = "おまつり召喚！"
				elseif rv.ev == "moon" then
					tierL.Text = "満月召喚…"
				elseif rv.ev == "tairyo" then
					tierL.Text = "大漁召喚！"
				elseif rv.ev == "kaze" then
					tierL.Text = "追い風召喚！"
				elseif rv.ev == "xmas" then
					tierL.Text = "クリスマス召喚！"
				end
				if rv.ev == "moon" then
					-- 金色の 光の つぶが ふりそそぐ ＋ うしろに 月の輪
					emit(cs(Color3.fromRGB(255, 230, 140)), NumberRange.new(1, 2), NumberRange.new(1.5, 2.5), Vector3.new(0, -3, 0), 30, 0.8)
					local halo = Instance.new("Part")
					halo.Anchored, halo.CanCollide, halo.CanQuery, halo.CanTouch, halo.CastShadow = true, false, false, false, false
					halo.Shape = Enum.PartType.Cylinder
					halo.Material = Enum.Material.Neon
					halo.Color = Color3.fromRGB(255, 235, 160)
					halo.Transparency = 0.7
					halo.Size = Vector3.new(0.2, baseSize * 3.2, baseSize * 3.2)
					halo.Parent = workspace
					halo:SetAttribute("Halo", true)
					table.insert(trash, halo)
					rv.halo = halo
				elseif rv.ev == "tairyo" then
					-- 泡が のぼる
					emit(cs(Color3.fromRGB(150, 210, 255)), NumberRange.new(2, 4), NumberRange.new(1.2, 2), Vector3.new(0, 6, 0), 40, 0.6)
				elseif rv.ev == "kaze" then
					-- 風の すじが まわる
					local w = emit(cs(Color3.fromRGB(235, 250, 255)), NumberRange.new(14, 20), NumberRange.new(0.3, 0.6), Vector3.zero, 45, 0.5)
					w.Orientation = Enum.ParticleOrientation.VelocityParallel
					w.Squash = NumberSequence.new(-3)
				elseif rv.ev == "xmas" then
					-- 雪と 赤・みどりの きらきら ＋ 鈴の音
					emit(cs(Color3.new(1, 1, 1)), NumberRange.new(1, 3), NumberRange.new(1.5, 2.5), Vector3.new(0, -4, 0), 35, 0.7)
					emit(cs({ ColorSequenceKeypoint.new(0, Color3.fromRGB(230, 40, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 200, 90)) }), NumberRange.new(4, 8), NumberRange.new(0.5, 0.9), Vector3.zero, 25, 1)
					sfx("sfx_xmas", 0.8)
				elseif rv.ev == "fest" then
					-- まわりで 花火が あがる
					task.spawn(function()
						local cols = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 220, 80), Color3.fromRGB(90, 220, 255), Color3.fromRGB(200, 120, 255), Color3.fromRGB(120, 255, 140) }
						local n = 0
						while orb.Parent and orb.Transparency < 1 and n < 8 do
							n += 1
							local hp = Instance.new("Part")
							hp.Anchored, hp.CanCollide, hp.CanQuery, hp.CanTouch, hp.Transparency = true, false, false, false, 1
							hp.Size = Vector3.one
							hp.Position = P + Vector3.new(math.random(-14, 10), 22 + math.random(0, 14), math.random(-14, 6))
							hp.Parent = workspace
							table.insert(trash, hp)
							local fw = Instance.new("ParticleEmitter")
							fw.Texture = IMG.fxSpark or "rbxasset://textures/particles/sparkles_main.dds"
							fw.LightEmission = 1
							fw.Color = ColorSequence.new(cols[math.random(1, #cols)])
							fw.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
							fw.Speed = NumberRange.new(10, 16)
							fw.Lifetime = NumberRange.new(0.8, 1.3)
							fw.Acceleration = Vector3.new(0, -8, 0)
							fw.Drag = 2
							fw.SpreadAngle = Vector2.new(180, 180)
							fw.Rate = 0
							fw.Parent = hp
							fw:Emit(60)
							sfx("sfx_hanabi", 0.35)
							task.delay(2, function()
								hp:Destroy()
							end)
							task.wait(0.45 + math.random() * 0.25)
						end
					end)
				end
			end
			-- 降りてくる音：だんだん高く 明るく（はじけるところで ちょうど終わる）
			beatSnd(0.8, 4.4 / dur, "sfx_riser")
			run(dur, function(k)
				local dt = (k * dur) - clock
				clock = k * dur
				local y = 2 + H * (1 - inout(k))
				-- レアが上がる：色が変わって 数が一気に ふえる
				if steps[cur + 1] and k >= stepAt[cur + 1] then
					cur += 1
					local t = steps[cur]
					orb.Color = Cfg.TIER_COL[t + 1]
					beam.Color = orb.Color
					pe.Color = ColorSequence.new(orb.Color)
					flash(0.3 + 0.12 * t)
					beatSnd(0.95, 1 + 0.12 * (t - 1), "sfx_tierup")
					if t >= 2 then
						sfx("sfx_glow", 0.7)
					end
					rollFrom, rollTo, rollT = disp, incAt[t], 0
					popK = clock
					paintNum(t)
					tierL.Text = Cfg.TIER_NAME[t + 1] .. string.rep("！", t)
					tierL.TextColor3 = if t >= 3 then Color3.new(1, 1, 1) else Cfg.TIER_COL[t + 1]
					tGrad.Enabled = t >= 3
					-- 上がったら 心臓が はやくなる
					nextBeat = clock + 0.18
				end
				-- 心臓：ドクン（lub）・ドクッ（dub）。だんだん はやく
				local period = math.max(0.26, 0.66 - 0.3 * k - 0.05 * (cur - 1))
				if clock >= nextBeat and k < 0.97 then
					lubK = clock
					dubAt = clock + period * 0.28
					nextBeat = clock + period
					beatSnd(0.9, 1)
					-- ドクンのたびに 数が ふえる（いまのレアの数に 近づいていく）
					if rollT < 0 then
						local goal = incAt[steps[cur]]
						if steps[cur + 1] then
							-- つぎに上がる前は 少し手前で止めて じらす
							goal = math.max(1, math.floor(goal * 0.85))
						end
						if disp < goal then
							disp = math.min(goal, disp + math.max(1, math.ceil((goal - disp) * 0.4)))
							-- ピッ（数が大きくなるほど 高い音）
							beatSnd(0.5, 0.85 + 0.5 * math.clamp(disp / incAt[bTier], 0, 1) + 0.15 * (cur - 1), "sfx_count")
						end
					end
				end
				if dubAt > 0 and clock >= dubAt then
					dubAt = -1
					dubK = clock
					beatSnd(0.55, 1.15)
				end
				-- 一気に はね上がる（カラカラ回る）
				if rollT >= 0 then
					rollT += dt
					local rk = math.clamp(rollT / 0.4, 0, 1)
					disp = math.floor(rollFrom + (rollTo - rollFrom) * ease(rk) + 0.5)
					if clock - lastTick > 0.045 and rk < 1 then
						lastTick = clock
						-- ピピピピッ（どんどん高く）
						beatSnd(0.4, 1 + 0.9 * rk + 0.15 * (cur - 1), "sfx_count")
					end
					if rk >= 1 then
						rollT = -1
					end
				end
				-- 脈打つ大きさ
				local pump = 0.3 * math.exp(-(clock - lubK) * 12) + 0.17 * math.exp(-(clock - dubK) * 12)
				local pop = 0.9 * math.exp(-(clock - popK) * 7)
				local s = 1 + pump + pop
				setNum(disp, math.floor(64 * s + 0.5))
				numL.Rotation = math.sin(clock * 9) * 2 * (1 + pop * 3)
				tierL.TextSize = math.floor(34 * (1 + pop * 0.9) + 0.5)
				tierL.Rotation = -4 + math.sin(clock * 7) * 3
				rays.Rotation = (clock * (40 + 30 * (cur - 1))) % 360
				rays.Size = UDim2.fromOffset(240 * (1 + pump * 0.8 + pop) + 30 * (cur - 1), 240 * (1 + pump * 0.8 + pop) + 30 * (cur - 1))
				for _, r in rayFr do
					r.BackgroundTransparency = 0.55 - 0.35 * math.min(1, pump * 2 + pop) - 0.06 * (cur - 1)
				end
				if steps[cur] == 3 then
					local c = Color3.fromHSV((os.clock() * 0.8) % 1, 0.6, 1)
					orb.Color, beam.Color = c, c
					nGrad.Offset = Vector2.new(math.sin(os.clock() * 3) * 0.3, 0)
					tGrad.Rotation = (os.clock() * 120) % 360
					for _, r in rayFr do
						r.BackgroundColor3 = c
					end
				end
				-- 玉も 心臓といっしょに ふくらむ
				orb.Size = Vector3.one * baseSize * (1 + pump * 0.6 + pop * 0.5)
				orb.CFrame = CFrame.new(P + Vector3.new(0, y, 0))
				if rv.halo then
					-- 月の輪：玉の うしろで カメラの ほうを 向く
					local hc = CFrame.lookAt(orb.Position, cam.CFrame.Position)
					rv.halo.CFrame = hc * CFrame.new(0, 0, 1.5) * CFrame.Angles(0, math.rad(90), 0)
					rv.halo.Transparency = 0.65 - 0.2 * pump
				end
				cc.Brightness = -0.12 - 0.06 * pump
				local sh = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * (0.12 * (cur - 1) + 0.5 * pop + 0.15 * pump)
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position:Lerp(camD, 0.06) + sh, P + Vector3.new(0, y * 0.85, 0))
				cam.FieldOfView = 60 - 8 * k - 2.5 * pump
				placeNum()
			end)
			-- とばしても 最後の数に
			setNum(incAt[bTier], 64)
			nb.Visible = false
			if token ~= my then
				return
			end
			-- ⑤ はじける！ 新しい寿司（曲が どーんと もどる）
			Cine.bgmPh = "burst"
			orb.Transparency = 1
			pe.Enabled = false
			TS:Create(beam, TweenInfo.new(1.5), { Transparency = 1 }):Play()
			cc.Brightness, cc.Contrast = 0, 0
			flash(0.8)
			sfx(if bTier >= 1 then "sfx_glow" else "sfx_coin", 0.8)
			beatSnd(1, 1, "sfx_burst")
			local ring = Instance.new("Part")
			ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
			ring.Shape = Enum.PartType.Cylinder
			ring.Material = Enum.Material.Neon
			ring.Color = Cfg.TIER_COL[bTier + 1]
			ring.Size = Vector3.new(0.3, 2, 2)
			ring.CFrame = CFrame.new(P + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Parent = workspace
			table.insert(trash, ring)
			TS:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Size = Vector3.new(0.3, 30, 30), Transparency = 1 }):Play()
			local conf = Instance.new("ParticleEmitter")
			conf.Texture = IMG.fxSpark or ""
			conf.LightEmission = 1
			conf.Color = if bTier == 3 then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 255, 140)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 140, 255)) }) else ColorSequence.new(Cfg.TIER_COL[bTier + 1])
			conf.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 1.4), NumberSequenceKeypoint.new(1, 0) })
			conf.Lifetime = NumberRange.new(0.8, 1.4)
			conf.Speed = NumberRange.new(12, 26)
			conf.SpreadAngle = Vector2.new(70, 70)
			conf.Acceleration = Vector3.new(0, -25, 0)
			conf.Rate = 0
			conf.EmissionDirection = Enum.NormalId.Top
			conf.Parent = ring
			conf:Emit(40 + bTier * 30)
			dust(P + Vector3.new(0, 0.3, 0), 18)
			if rv.halo then
				TS:Create(rv.halo, TweenInfo.new(0.6), { Transparency = 1, Size = rv.halo.Size * 1.8 }):Play()
			end
			if rv.ev == "xmas" then
				-- プレゼントの 箱が あいて ふたが とぶ
				local function box(sz: Vector3, col: Color3, cf: CFrame, mat: Enum.Material?): Part
					local b = Instance.new("Part")
					b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
					b.Size = sz
					b.Color = col
					b.Material = mat or Enum.Material.SmoothPlastic
					b.CFrame = cf
					b.Parent = workspace
					table.insert(trash, b)
					return b
				end
				local bc = CFrame.new(P + Vector3.new(2.6, 0.9, 2.6))
				local red, gold = Color3.fromRGB(220, 35, 45), Color3.fromRGB(255, 205, 60)
				local base = box(Vector3.new(1.8, 1.6, 1.8), red, bc)
				local rb1 = box(Vector3.new(0.35, 1.62, 1.82), gold, bc, Enum.Material.Neon)
				local rb2 = box(Vector3.new(1.82, 1.62, 0.35), gold, bc, Enum.Material.Neon)
				local lid = box(Vector3.new(2.0, 0.4, 2.0), red, bc * CFrame.new(0, 1.0, 0))
				local bow = box(Vector3.new(0.9, 0.5, 0.5), gold, bc * CFrame.new(0, 1.45, 0), Enum.Material.Neon)
				TS:Create(lid, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = bc * CFrame.new(-1.5, 4.5, -1) * CFrame.Angles(0.8, 0.4, 1.2), Transparency = 1 }):Play()
				TS:Create(bow, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = bc * CFrame.new(-1.6, 5.2, -1) * CFrame.Angles(0.6, 0.8, 1), Transparency = 1 }):Play()
				task.delay(2.6, function()
					for _, b in { base, rb1, rb2 } do
						if b.Parent then
							TS:Create(b, TweenInfo.new(0.6), { Transparency = 1 }):Play()
						end
					end
				end)
				local gp = Instance.new("ParticleEmitter")
				gp.Texture = IMG.fxSpark or "rbxasset://textures/particles/sparkles_main.dds"
				gp.LightEmission = 1
				gp.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, red), ColorSequenceKeypoint.new(0.5, gold), ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 200, 90)) })
				gp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
				gp.Speed = NumberRange.new(8, 14)
				gp.Lifetime = NumberRange.new(0.8, 1.2)
				gp.Acceleration = Vector3.new(0, -15, 0)
				gp.SpreadAngle = Vector2.new(40, 40)
				gp.EmissionDirection = Enum.NormalId.Top
				gp.Rate = 0
				gp.Parent = base
				gp:Emit(50)
				sfx("sfx_xmas", 0.9)
			elseif rv.ev == "tairyo" then
				-- 水しぶきの 輪
				local sp = ring:Clone()
				sp.Color = Color3.fromRGB(120, 200, 255)
				sp.Material = Enum.Material.Glass
				sp.Transparency = 0.3
				sp.Size = Vector3.new(2.5, 2, 2)
				sp.Parent = workspace
				table.insert(trash, sp)
				TS:Create(sp, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Size = Vector3.new(0.5, 22, 22), Transparency = 1 }):Play()
			end
			if rv.kaku then
				-- 虹確定は 紙ふぶきを 多めに
				conf:Emit(80)
			end
			-- 寿司（2 つもらったときは となりにもう 1 つ）
			local shown: { { sm: Model, z: number, q: Vector3 } } = {}
			for i, k in m.got do
				local id, tier, size, mut = Cfg.parseKey(k)
				if id then
					local sm = makeSushi(false, id, true)
					placeSushi(sm, 0, 0, 0)
					glowUp(sm, tier, nil, mut)
					setFace(sm, 1)
					table.insert(trash, sm)
					local q = P + (if k == best and #shown == 0 then Vector3.zero else Vector3.new(-2.5, 0, -2.5 * i))
					table.insert(shown, { sm = sm, z = Cfg.SIZE_SCALE[size], q = q })
					sm:ScaleTo(0.2)
				end
			end
			local camE0 = cam.CFrame.Position
			local camE1 = P + Vector3.new(-8, 8 + bSize, 9)
			-- 名前の穴うめ（ランダムな順で 1 文字ずつ）
			local chars = {}
			for _, c in utf8.codes(Cfg.NETA_BY[bid :: string].n) do
				table.insert(chars, utf8.char(c))
			end
			local shownC = {}
			local order = {}
			for i, _ in chars do
				shownC[i] = "＿"
				table.insert(order, i)
			end
			for i = #order, 2, -1 do
				local j = math.random(1, i)
				order[i], order[j] = order[j], order[i]
			end
			nameL.Text = table.concat(shownC)
			nameL.TextColor3 = if bTier == 3 then Color3.new(1, 1, 1) elseif bTier > 0 then Cfg.TIER_COL[bTier + 1] else Color3.new(1, 1, 1)
			nameL.Visible = true
			rbName.Enabled = bTier == 3
			local inc = math.floor(Cfg.incOf(best) * mulN + 0.5)
			local nRev = 0
			local rareShown, incShown = false, false
			run(3.4, function(k)
				for _, d in shown do
					local s = d.z * (0.2 + 0.8 * math.min(1, ease(math.clamp(k / 0.18, 0, 1)) * 1.12))
					d.sm:ScaleTo(math.max(0.05, s))
					d.sm:PivotTo(CFrame.new(d.q + Vector3.new(0, 0.9 * s + math.max(0, math.sin(k * 10)) * 0.4 * (1 - k), 0)) * CFrame.Angles(0, -math.pi / 2 + (1 - ease(k)) * 6, 0))
				end
				local e = ease(math.clamp(k / 0.6, 0, 1))
				cam.CFrame = CFrame.lookAt(camE0:Lerp(camE1, e), P + Vector3.new(0, 1.2, 0))
				cam.FieldOfView = 52 + 10 * e
				-- 1 文字ずつ（カチ、カチ）
				local want = math.floor(math.clamp((k - 0.1) / 0.4, 0, 1) * #order + 0.5)
				while nRev < want do
					nRev += 1
					local i = order[nRev]
					shownC[i] = chars[i]
					nameL.Text = table.concat(shownC)
					sfx("sfx_tap", 0.6)
					nameL.TextSize = 56
					TS:Create(nameL, TweenInfo.new(0.12), { TextSize = 48 }):Play()
				end
				-- 大きさ・レア（ドン）
				if k > 0.55 and not rareShown then
					rareShown = true
					local parts = {}
					if bSize ~= 2 then
						table.insert(parts, Cfg.SIZE_NAME[bSize])
					end
					if bTier > 0 then
						table.insert(parts, Cfg.TIER_NAME[bTier + 1])
					end
					if #parts > 0 then
						rareL.Text = table.concat(parts, "・") .. string.rep("！", math.max(1, bTier + (if bSize >= 3 then 1 else 0)))
						rareL.TextColor3 = if bTier == 3 then Color3.new(1, 1, 1) elseif bTier > 0 then Cfg.TIER_COL[bTier + 1] else YEL
						rbRare.Enabled = bTier == 3
						rareL.Visible = true
						rareL.TextSize = 90
						TS:Create(rareL, TweenInfo.new(0.3, Enum.EasingStyle.Back), { TextSize = 42 }):Play()
						flash(0.4)
						sfx("sfx_glow", 0.9)
					end
				end
				-- かせぎ（数がふえていく）
				if k > 0.7 then
					if not incShown then
						incShown = true
						incL.TextColor3 = if bTier == 3 then Color3.new(1, 1, 1) elseif bTier > 0 then Cfg.TIER_COL[bTier + 1] else Color3.fromRGB(120, 255, 120)
						rbInc.Enabled = bTier == 3
						incL.Visible = true
						incL.TextSize = 64
						TS:Create(incL, TweenInfo.new(0.3, Enum.EasingStyle.Back), { TextSize = 36 }):Play()
						sfx("sfx_coin", 0.7)
					end
					incL.Text = "+" .. Cfg.fmt(inc) .. " / 秒"
				end
				local rot = (os.clock() * 120) % 360
				rbInc.Rotation, rbName.Rotation, rbRare.Rotation = rot, rot, rot
			end)
			if token ~= my then
				return
			end
			-- ⑥ 白くフェードして もとの画面へ
			skipHint.Visible = false
			TS:Create(white, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
			task.wait(0.32)
			if token ~= my then
				white.BackgroundTransparency = 1
				return
			end
			Cine.revealClean()
			if Cine.bars then
				Cine.bars(false)
			end
			cam.FieldOfView = 70
			info.Visible = true
			m.revealed = true
			done(m)
			TS:Create(white, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		end)
	end
end)

-- 薬味屋：いい薬味を買うと わさびブーストが強くなる（買ったら それを使う）
task.spawn(function()
	local yakF = panel(640, 450, "薬味屋", 30)
	local sc = Instance.new("ScrollingFrame")
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.Size = UDim2.new(1, -30, 1, -66)
	sc.Position = UDim2.fromOffset(15, 54)
	sc.ScrollBarThickness = 8
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.ZIndex = 31
	sc.Parent = yakF
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 8)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = sc
	local function draw()
		for _, c in sc:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local lv = (prof and prof.yk) or 1
		for i, y in Cfg.YAKUMI do
			local row = Instance.new("Frame")
			row.BackgroundColor3 = CREAM
			row.Size = UDim2.new(1, -12, 0, 84)
			row.LayoutOrder = i
			row.ZIndex = 31
			row.Parent = sc
			round(row, 12)
			skin(row, "ui_card")
			local ic = img(row, y.img, UDim2.fromOffset(76, 68), UDim2.fromOffset(6, 8))
			ic.ScaleType = Enum.ScaleType.Fit
			ic.ZIndex = 32
			local locked = i > lv + 1
			if locked then
				ic.ImageColor3 = Color3.fromRGB(60, 60, 60)
			end
			local l = txt(row, UDim2.new(0, 300, 1, 0), UDim2.fromOffset(92, 0), 20, Color3.fromRGB(80, 45, 20))
			l.TextStrokeTransparency = 1
			l.RichText = true
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.ZIndex = 32
			l.Text = (if locked then "？？？" else y.n) .. "\n<font size=\"15\" color=\"#2E9640\">ブーストの強さ ×" .. y.mul .. "</font>"
			local label, col, can = "", Color3.fromRGB(150, 150, 150), false
			if i == lv then
				label = "つかっている"
				col = Color3.fromRGB(60, 150, 220)
			elseif i < lv then
				label = "持っている"
			elseif i == lv + 1 then
				can = prof ~= nil and prof.coins >= y.cost
				label = Cfg.fmt(y.cost) .. " コイン"
				col = if can then GREEN else Color3.fromRGB(150, 150, 150)
			else
				label = "まだ買えない"
			end
			local b = btn(row, label, UDim2.fromOffset(180, 52), UDim2.new(1, -10, 0.5, 0), col, Vector2.new(1, 0.5))
			b.ZIndex = 32
			for _, d in b:GetDescendants() do
				if d:IsA("GuiObject") then
					d.ZIndex = 33
				end
			end
			if i == lv + 1 then
				b.Activated:Connect(function()
					if prof and prof.coins >= y.cost then
						ev:FireServer({ t = "buy", k = "yk" })
					else
						sfx("sfx_miss", 0.5)
						popText("コインが たりない", RED)
					end
				end)
			end
		end
	end
	Cine.ykDraw = function()
		if yakF.Visible then
			draw()
		end
	end
	-- ほかの窓と 1 つずつ
	table.insert(modals, yakF)
	yakF:GetPropertyChangedSignal("Visible"):Connect(function()
		if not yakF.Visible then
			return
		end
		local us = yakF:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		us.Parent = yakF
		us.Scale = 0.8
		TS:Create(us, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		for _, o in modals do
			if o ~= yakF and o.Visible then
				o.Visible = false
			end
		end
	end)
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
		if pr.Name == "YakumiPrompt" and mode == "idle" then
			sfx("sfx_open")
			yakF.Visible = true
			draw()
		end
	end)
	-- お金が変わったら 買えるかどうかを 描きなおす
	local last = ""
	RunService.Heartbeat:Connect(function()
		if yakF.Visible and prof then
			local nx = Cfg.YAKUMI[(prof.yk or 1) + 1]
			local key = (prof.yk or 1) .. ":" .. tostring(nx ~= nil and prof.coins >= nx.cost)
			if key ~= last then
				last = key
				draw()
			end
		end
	end)
end)

-- ===== もらった寿司は 手に持って（頭の上にかかげて）、自分の店の下駄へ運んで置く =====
-- 下駄に寿司があれば 入れかえて、そっちを持つ
task.spawn(function()
	local folder = Instance.new("Folder")
	folder.Name = "SF_Hold"
	folder.Parent = workspace
	type H = { k: string, m: Model, t0: number, s: number, done: boolean }
	local held: { [Player]: H } = {}
	local function build(k: string): (Model?, number)
		local id, tier, size, mut = Cfg.parseKey(k)
		if not id then
			return nil, 1
		end
		local sm = makeSushi(true, id, true)
		for _, d in sm:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if d:GetAttribute("Hid") then 1 else 0
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			elseif d:IsA("ImageLabel") then
				d.ImageTransparency = 0
			end
		end
		placeSushi(sm, 0, 0, 0)
		-- 手に持つと 大きめに（特大は かなり大きく）：小・中・大・特大
		local sc = ({ 0.8, 1.05, 1.9, 5.5 })[size] or 1.05
		sm:ScaleTo(sc)
		glowUp(sm, tier, nil, mut)
		setFace(sm, 1)
		sm.Parent = folder
		return sm, sc
	end
	-- 自分のキャラ：持っているあいだは 腕を前に出す（道具を持つときのアニメ。ほかの人にも見える）
	local holdTr: AnimationTrack? = nil
	local holdHum: Humanoid? = nil
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		do
			local want = tostring(me:GetAttribute("Hold") or "") ~= "" and mode == "idle"
			local mch = me.Character
			local hum = mch and mch:FindFirstChildOfClass("Humanoid")
			if hum ~= holdHum then
				if holdTr then
					holdTr:Stop(0)
				end
				holdTr, holdHum = nil, hum
			end
			if want and hum and not holdTr then
				local an = hum:FindFirstChildOfClass("Animator")
				if an then
					local a = Instance.new("Animation")
					a.AnimationId = if hum.RigType == Enum.HumanoidRigType.R15 then "rbxassetid://507768375" else "rbxassetid://182393478"
					local ok, tr = pcall(function()
						return an:LoadAnimation(a)
					end)
					if ok and tr then
						tr.Priority = Enum.AnimationPriority.Action
						tr.Looped = true
						holdTr = tr
					end
				end
			end
			if holdTr then
				if want and not holdTr.IsPlaying then
					holdTr:Play(0.15)
				elseif not want and holdTr.IsPlaying then
					holdTr:Stop(0.15)
				end
			end
		end
		for _, plr in Players:GetPlayers() do
			local k = tostring(plr:GetAttribute("Hold") or "")
			-- 自分のは 演出が終わってから出す
			if plr == me and mode ~= "idle" then
				k = ""
			end
			local ch = plr.Character
			local head = ch and ch:FindFirstChild("Head") :: BasePart?
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not head or not hrp then
				k = ""
			end
			local h = held[plr]
			if h and h.k ~= k then
				h.m:Destroy()
				held[plr] = nil
				h = nil
			end
			if not h and k ~= "" then
				local sm, sc = build(k)
				if sm then
					h = { k = k, m = sm, t0 = now, s = sc, done = false }
					held[plr] = h
					if plr == me then
						sfx("sfx_glow", 0.6)
					end
				end
			end
			if h and head and hrp then
				-- ポンと出る
				local a = math.clamp((now - h.t0) / 0.35, 0, 1)
				if not h.done then
					h.m:ScaleTo(math.max(0.05, h.s * (a + math.sin(a * math.pi) * 0.35)))
					h.done = a >= 1
				end
				-- 右手の ひらの上に のせる（手が見つからなければ 頭の上）
				local hand = (ch :: Model):FindFirstChild("RightHand") or (ch :: Model):FindFirstChild("Right Arm")
				local grip = hand and hand:FindFirstChild("RightGripAttachment") :: Attachment?
				local p: Vector3
				if grip then
					-- 大きい寿司は 体に めりこまないよう 少し前へ
					p = grip.WorldPosition + Vector3.new(0, 0.25 + 0.55 * h.s, 0) + hrp.CFrame.LookVector * math.max(0, h.s - 1) * 0.9
				elseif hand and hand:IsA("BasePart") then
					p = hand.Position - hand.CFrame.UpVector * (hand.Size.Y * 0.5) + Vector3.new(0, 0.55 * h.s, 0)
				else
					p = head.Position + Vector3.new(0, head.Size.Y * 0.5 + 0.9 * h.s + 0.6 + math.sin(now * 3) * 0.15, 0)
				end
				-- 顔は いつも こちら（カメラ）を向く
				local d = (cam.CFrame.Position - p) * Vector3.new(1, 0, 1)
				if d.Magnitude < 0.05 then
					d = Vector3.new(0, 0, 1)
				end
				-- 顔は 寿司の +Z がわ（棚と同じ向き）。+Z を カメラへ
				h.m:PivotTo(CFrame.lookAt(p, p - d))
			end
		end
		for plr, h in held do
			if not plr.Parent then
				h.m:Destroy()
				held[plr] = nil
			end
		end
	end)

	-- 自分用：「店の下駄に置こう」の案内・光のすじ・しまうボタン
	local tipF = Instance.new("Frame")
	tipF.AnchorPoint = Vector2.new(0.5, 1)
	tipF.Position = UDim2.new(0.5, 0, 1, -104)
	tipF.Size = UDim2.fromOffset(440, 56)
	tipF.BackgroundColor3 = Color3.fromRGB(70, 44, 24)
	tipF.BackgroundTransparency = 0.15
	tipF.Visible = false
	tipF.Parent = ui
	round(tipF, 16)
	stroke(tipF, 3, Color3.fromRGB(255, 210, 120))
	local tipL = txt(tipF, UDim2.new(1, -130, 1, 0), UDim2.fromOffset(14, 0), 20, CREAM)
	tipL.TextXAlignment = Enum.TextXAlignment.Left
	tipL.TextStrokeTransparency = 0.5
	local stowB = btn(tipF, "しまう", UDim2.fromOffset(110, 42), UDim2.new(1, -7, 0.5, 0), RED, Vector2.new(1, 0.5))
	stowB.Activated:Connect(function()
		ev:FireServer({ t = "stow" })
		popText("ネタ帳に しまった", CREAM)
	end)
	-- 光のすじ（自分 → 置く下駄）
	local tgt = Instance.new("Part")
	tgt.Name = "SF_HoldTarget"
	tgt.Anchored, tgt.CanCollide, tgt.CanQuery, tgt.CanTouch = true, false, false, false
	tgt.Transparency = 1
	tgt.Size = Vector3.one * 0.2
	tgt.Parent = folder
	local a1 = Instance.new("Attachment")
	a1.Parent = tgt
	local beam = Instance.new("Beam")
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(YEL)
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Width0, beam.Width1 = 0.4, 0.9
	beam.FaceCamera = true
	beam.CurveSize0, beam.CurveSize1 = 0, 6
	beam.Enabled = false
	beam.Parent = tgt
	local a0: Attachment? = nil
	local mark = Instance.new("BillboardGui")
	mark.Size = UDim2.fromOffset(160, 60)
	mark.StudsOffset = Vector3.new(0, 3, 0)
	mark.AlwaysOnTop = true
	mark.LightInfluence = 0
	mark.Adornee = tgt
	TS:Create(mark, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 4, 0) }):Play()
	mark.Enabled = false
	mark.Parent = folder
	local markL = txt(mark, UDim2.fromScale(1, 1), UDim2.new(), 26, YEL)
	markL.TextStrokeTransparency = 0
	markL.Text = "ここに置く"

	-- 下駄ごとの「置く／入れかえ」ボタン（近づくと出る）
	local prompts: { ProximityPrompt } = {}
	local sig = ""
	local function rebuild(k: string, list: { string })
		for _, pp in prompts do
			pp:Destroy()
		end
		prompts = {}
		if k == "" then
			return
		end
		local f = myPlot()
		local gf = f and f:FindFirstChild("Geta")
		if not gf then
			return
		end
		for i = 1, #list do
			local gp = gf:FindFirstChild("g" .. i) :: BasePart?
			if gp then
				local pp = Instance.new("ProximityPrompt")
				pp.ActionText = if list[i] == "" then "置く" else "入れかえ"
				pp.ObjectText = if list[i] == "" then Cfg.netaName(k) else Cfg.netaName(list[i]) .. " と " .. Cfg.netaName(k)
				pp.HoldDuration = 0
				pp.MaxActivationDistance = 7
				pp.RequiresLineOfSight = false
				pp.KeyboardKeyCode = Enum.KeyCode.F -- E は 投げるボタンと同じなので F
				pp.Parent = gp
				pp.Triggered:Connect(function()
					ev:FireServer({ t = "put", i = i })
				end)
				table.insert(prompts, pp)
			end
		end
	end
	Cine.putFx = function(i: number)
		local f = myPlot()
		local gf = f and f:FindFirstChild("Geta")
		local gp = gf and gf:FindFirstChild("g" .. i) :: BasePart?
		if gp then
			dust(gp.Position + Vector3.new(0, 1, 0), 16)
		end
	end
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		local k = tostring(me:GetAttribute("Hold") or "")
		local on = k ~= "" and mode == "idle"
		local geta = tostring(me:GetAttribute("Geta") or "")
		local list = if geta == "" then {} else string.split(geta, ",")
		local s0 = (if on then k else "") .. "|" .. geta .. "|" .. tostring(me:GetAttribute("Plot"))
		if s0 ~= sig then
			sig = s0
			rebuild(if on and not Cfg.isSide(k) then k else "", list)
			if on then
				local full = table.find(list, "") == nil
				tipL.Text = if full then "下駄がいっぱい！ 寿司と 入れかえよう" else "自分の店の 下駄に置こう！"
			end
		end
		-- 案内の板は出さない（しまうのは かばんで もう一度タップ）
		tipF.Visible = false
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not on or not hrp then
			beam.Enabled = false
			mark.Enabled = false
			return
		end
		if not a0 or a0.Parent ~= hrp then
			a0 = Instance.new("Attachment")
			a0.Name = "SF_HoldA"
			a0.Parent = hrp
			beam.Attachment0 = a0
		end
		-- 置く下駄：いちばん近い 空き。なければ いちばん かせぎの少ない下駄（入れかえ）
		acc += dt
		if acc > 0.2 then
			acc = 0
			local f = myPlot()
			local gf = f and f:FindFirstChild("Geta")
			local best: BasePart? = nil
			local bv = math.huge
			if Cfg.isSide(k) then
				-- サイドは 棚へ（空いている所。なければ 棚の台）
				local shf = f and f:FindFirstChild("Shelf")
				local sh = string.split(tostring(me:GetAttribute("Shelf") or ""), ",")
				for i = 1, tonumber(me:GetAttribute("ShelfN")) or Cfg.SHELF_START do
					local sp = shf and shf:FindFirstChild("s" .. i) :: BasePart?
					if sp and (sh[i] or "") == "" then
						best = sp
						break
					end
				end
				best = best or (shf and shf:FindFirstChild("Counter") :: BasePart?)
				if best then
					tgt.Position = best.Position + Vector3.new(0, 1.6, 0)
					beam.Enabled = (best.Position - hrp.Position).Magnitude > 9
					mark.Enabled = true
					markL.Text = "棚に置く"
				else
					beam.Enabled = false
					mark.Enabled = false
				end
				return
			end
			for i = 1, #list do
				local gp = gf and gf:FindFirstChild("g" .. i) :: BasePart?
				if gp then
					local v = if list[i] == "" then (gp.Position - hrp.Position).Magnitude else 1e6 + Cfg.incOf(list[i])
					if v < bv then
						bv, best = v, gp
					end
				end
			end
			if best then
				tgt.Position = best.Position + Vector3.new(0, 1.2, 0)
				local near = (best.Position - hrp.Position).Magnitude < 9
				beam.Enabled = not near
				mark.Enabled = true
				markL.Text = if table.find(list, "") then "ここに置く" else "入れかえ"
			else
				beam.Enabled = false
				mark.Enabled = false
			end
		end
	end)
end)

-- ===== BGM の強弱：町はふつう、ためると小さく、飛んでいる・食べているあいだは こもって静か、
-- 玉が降りてくるときは 無音（心臓の音だけ）、はじけたら どーんと大きく もどる =====
task.spawn(function()
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = 0, 0, 0
	eq.Priority = 0
	eq.Parent = bgm
	local BASE = 0.3
	local vol, hi, sp = 1, 0, 1
	-- 飛んでいるあいだの ハラハラ曲
	local flyS = Instance.new("Sound")
	flyS.SoundId = SND.bgm_fly or ""
	flyS.Looped = true
	flyS.Volume = 0
	flyS.Parent = SoundService
	local fv = 0
	local wasFlyM = false
	RunService.RenderStepped:Connect(function(dt)
		-- ねらう・投げる（ため）・飛ぶ あいだは ずっと ハラハラ曲（ねらう間は 少し小さく）
		local isFly = mode == "aim" or mode == "wind" or mode == "fly"
		if isFly and not wasFlyM and not muted then
			flyS.TimePosition = 0
			flyS:Play()
		end
		wasFlyM = isFly
		fv += ((if isFly then 1 else 0) - fv) * (1 - math.exp(-dt * (if isFly then 8 else 4)))
		flyS.Volume = (if mode == "aim" then 0.3 else 0.45) * fv
		if (muted or fv < 0.01) and flyS.IsPlaying and not isFly then
			flyS:Stop()
		elseif muted and flyS.IsPlaying then
			flyS:Stop()
		end
		local ph = Cine.bgmPh
		-- tv: 音の大きさ（ふつう＝1）、th: 高い音（マイナスで こもる）、ts: 速さ
		local tv, th, ts = 1, 0, 1
		local fast = false
		if mode == "aim" or mode == "wind" or mode == "fly" then
			-- 町の曲は消して ハラハラ曲に
			tv, th = 0, -24
		elseif mode == "land" then
			if resF.Visible or ph == "burst" then
				tv, th, ts = 1.5, 0, 1.04
				fast = true
			elseif ph == "orb" then
				tv, th = 0, -30
			else
				tv, th = 0.25, -26
			end
		end
		-- 小さくするのは ゆっくり、もどるときは いっきに
		local r = if fast and tv > vol then 12 else 2.5
		local a = 1 - math.exp(-dt * r)
		vol += (tv - vol) * a
		hi += (th - hi) * a
		sp += (ts - sp) * a
		bgm.Volume = BASE * vol
		eq.HighGain = hi
		eq.MidGain = hi * 0.35
		bgm.PlaybackSpeed = sp
	end)
end)

-- ===== おまつりタイムの花火（町のまわりの夜空に ドーン）=====
task.spawn(function()
	local folder = Instance.new("Folder")
	folder.Name = "SF_Fireworks"
	folder.Parent = workspace
	local COLS = {
		Color3.fromRGB(255, 80, 80),
		Color3.fromRGB(255, 200, 60),
		Color3.fromRGB(90, 220, 255),
		Color3.fromRGB(120, 255, 140),
		Color3.fromRGB(255, 120, 230),
		Color3.fromRGB(190, 140, 255),
		Color3.fromRGB(255, 255, 255),
	}
	local function boom(at: Vector3)
		-- 花火の ドーン（前は ぽよんの音を おそくして 使っていて「ぶーん」と 聞こえていた）
		local id = (SND :: any).sfx_hanabi
		if muted or not id then
			return
		end
		local so = Instance.new("Sound")
		so.SoundId = id
		so.PlaybackSpeed = 0.9 + math.random() * 0.2
		so.Volume = 0.3
		so.Parent = SoundService
		so:Play()
		task.delay(3, function()
			so:Destroy()
		end)
	end
	local function launchOne()
		local base = cam.CFrame.Position
		-- カメラの前方の 空のほうへ（町の上の夜空）
		local fwd = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		if fwd.Magnitude < 0.1 then
			fwd = Vector3.new(1, 0, 0)
		end
		fwd = fwd.Unit
		local side = fwd:Cross(Vector3.yAxis)
		local from = base + fwd * (140 + math.random() * 120) + side * (math.random() * 260 - 130)
		from = Vector3.new(from.X, 0, from.Z)
		local topY = 70 + math.random() * 60
		local col = COLS[math.random(1, #COLS)]
		local col2 = if math.random() < 0.4 then COLS[math.random(1, #COLS)] else col
		-- のぼっていく 火の玉
		local r = Instance.new("Part")
		r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch, r.CastShadow = true, false, false, false, false
		r.Shape = Enum.PartType.Ball
		r.Material = Enum.Material.Neon
		r.Color = Color3.fromRGB(255, 230, 180)
		r.Size = Vector3.one * 1.2
		r.Position = from
		r.Parent = folder
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.5, 0)
		a0.Parent = r
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.5, 0)
		a1.Parent = r
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.5
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(Color3.fromRGB(255, 220, 150))
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.Parent = r
		local up = 1.1 + math.random() * 0.4
		local t = 0
		while t < up do
			t += RunService.Heartbeat:Wait()
			local k = math.min(1, t / up)
			r.Position = from + Vector3.new(math.sin(t * 9) * 0.4, topY * (1 - (1 - k) ^ 2), 0)
		end
		local at = r.Position
		r.Transparency = 1
		-- ひらく
		local holder = Instance.new("Part")
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
		holder.Transparency = 1
		holder.Size = Vector3.one
		holder.Position = at
		holder.Parent = folder
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = IMG.fxSpark or ""
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Color = ColorSequence.new(col, col2)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.5), NumberSequenceKeypoint.new(0.7, 2.5), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(1.6, 2.4)
		pe.Speed = NumberRange.new(38, 48)
		pe.Drag = 2.2
		pe.Acceleration = Vector3.new(0, -6, 0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 0
		pe.Parent = holder
		pe:Emit(90 + math.random(0, 40))
		-- まんなかの 光
		local pl = Instance.new("PointLight")
		pl.Color = col
		pl.Range = 60
		pl.Brightness = 6
		pl.Parent = holder
		TS:Create(pl, TweenInfo.new(1.2), { Brightness = 0 }):Play()
		boom(at)
		r:Destroy()
		task.delay(3, function()
			holder:Destroy()
		end)
	end
	while true do
		if Lighting:GetAttribute("Fest") and (mode == "idle" or mode == "aim") then
			task.spawn(launchOne)
			-- たまに 連発
			if math.random() < 0.3 then
				task.wait(0.25)
				task.spawn(launchOne)
				task.wait(0.25)
				task.spawn(launchOne)
			end
			task.wait(0.9 + math.random() * 1.6)
		else
			task.wait(1)
		end
	end
end)

-- ===== かばん：下駄に置いていない寿司（画面の下の列）。タップで 手に持つ／もう一度で しまう =====
task.spawn(function()
	local SLOT = 66
	local MAXS = 8
	local bar = Instance.new("Frame")
	bar.Name = "SF_Bag"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -8)
	bar.Size = UDim2.fromOffset(100, SLOT + 12)
	bar.BackgroundColor3 = Color3.fromRGB(70, 44, 24)
	bar.BackgroundTransparency = 0.25
	bar.Visible = false
	bar.Parent = ui
	round(bar, 14)
	stroke(bar, 3)
	local title = txt(bar, UDim2.fromOffset(90, 20), UDim2.new(0, 10, 0, -12), 16, CREAM)
	title.Text = "かばん"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextStrokeTransparency = 0
	title.ZIndex = 14
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(6, 6)
	row.Size = UDim2.new(1, -12, 0, SLOT)
	row.Parent = bar
	local lay = Instance.new("UIListLayout")
	lay.FillDirection = Enum.FillDirection.Horizontal
	lay.Padding = UDim.new(0, 6)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = row
	local keys: { string } = {}
	local sig = ""
	local function bagList(): ({ string }, { [string]: number })
		local placed: { [string]: number } = {}
		local geta = tostring(me:GetAttribute("Geta") or "")
		for _, k in (if geta == "" then {} else string.split(geta, ",")) do
			if k ~= "" then
				placed[k] = (placed[k] or 0) + 1
			end
		end
		for _, k in string.split(tostring(me:GetAttribute("Shelf") or ""), ",") do
			if k ~= "" then
				placed[k] = (placed[k] or 0) + 1
			end
		end
		local cnt: { [string]: number } = {}
		local list: { string } = {}
		for k, n in (prof and prof.inv or {}) do
			local left = n - (placed[k] or 0)
			if left > 0 and Cfg.parseKey(k) then
				cnt[k] = left
				table.insert(list, k)
			end
		end
		-- サイドを先に（棚に置くまでの あいだだけ かばんにいる）、つぎに かせぎの多い寿司
		table.sort(list, function(a, b)
			local sa, sb = Cfg.isSide(a), Cfg.isSide(b)
			if sa ~= sb then
				return sa
			end
			local ia, ib = if sa then Cfg.sidePct(a) else Cfg.incOf(a), if sb then Cfg.sidePct(b) else Cfg.incOf(b)
			if ia ~= ib then
				return ia > ib
			end
			return a < b
		end)
		return list, cnt
	end
	local function pick(k: string)
		if tostring(me:GetAttribute("Hold") or "") == k then
			ev:FireServer({ t = "stow" })
		else
			ev:FireServer({ t = "hold", k = k })
		end
		sfx("sfx_tap", 0.6)
	end
	-- かばんの マス（寿司・サイド）。ほかのボタンも 同じ大きさ・同じ形にそろえる
	local function cell(parent: Instance, k: string, cnt: number, hold: string, num: number?): TextButton
		local _, tier = Cfg.parseKey(k)
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = true
		b.Size = UDim2.fromOffset(SLOT, SLOT)
		b.BackgroundColor3 = if k == hold then Color3.fromRGB(255, 225, 120) else Color3.fromRGB(255, 246, 225)
		b.Parent = parent
		round(b, 12)
		stroke(b, if k == hold then 4 else 3, if tier > 0 then Cfg.TIER_COL[tier + 1] else Color3.fromRGB(60, 36, 18))
		sushiVP(b, k, SLOT - 6, UDim2.fromOffset(3, 1), true)
		-- かせぎ（+○/秒・+○%）と レア・大きさの しるし
		Cfg.cellInfo(b, k, SLOT, 13, mulN)
		if cnt > 1 then
			local c = txt(b, UDim2.fromOffset(40, 18), UDim2.new(1, -3, 1, -14), 15, Color3.new(1, 1, 1), Vector2.new(1, 1))
			c.Text = "×" .. cnt
			c.TextXAlignment = Enum.TextXAlignment.Right
			c.TextStrokeTransparency = 0
			c.ZIndex = 15
		end
		if num then
			local nl = txt(b, UDim2.fromOffset(16, 16), UDim2.fromOffset(4, 2), 13, Color3.fromRGB(120, 80, 40))
			nl.Text = tostring(num)
			nl.TextStrokeTransparency = 1
			nl.ZIndex = 15
		end
		-- サイドは 下の数字が オレンジの「+○%」になる（寿司は みどりの「+○/秒」）
		return b
	end
	local function act(text: string, col: Color3, order: number, fn: () -> ()): TextButton
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = true
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(SLOT, SLOT)
		b.BackgroundColor3 = col
		b.Parent = row
		round(b, 12)
		stroke(b, 3)
		local l = txt(b, UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2), 15, Color3.new(1, 1, 1))
		l.Text = text
		l.TextWrapped = true
		l.TextStrokeTransparency = 0.3
		l.ZIndex = 15
		b.Activated:Connect(function()
			sfx("sfx_tap", 0.6)
			fn()
		end)
		return b
	end
	-- 入りきらない分も ぜんぶ見られる窓
	local allF = panel(600, 380, "かばん", 30)
	local allS = Instance.new("ScrollingFrame")
	allS.BackgroundTransparency = 1
	allS.BorderSizePixel = 0
	allS.ScrollBarThickness = 6
	allS.CanvasSize = UDim2.new()
	allS.AutomaticCanvasSize = Enum.AutomaticSize.Y
	allS.Size = UDim2.new(1, -24, 1, -124)
	allS.Position = UDim2.fromOffset(12, 54)
	allS.ZIndex = 31
	allS.Parent = allF
	-- 下の ボタン：「もつ／売る」の 切りかえ と「いらない分を まとめて売る」
	local sellMode = false
	local sureT = 0
	local modeB = Instance.new("TextButton")
	modeB.Text = ""
	modeB.Size = UDim2.fromOffset(200, 48)
	modeB.Position = UDim2.new(0, 16, 1, -62)
	modeB.ZIndex = 32
	modeB.Parent = allF
	round(modeB, 12)
	stroke(modeB, 3)
	local modeL = txt(modeB, UDim2.fromScale(1, 1), UDim2.new(), 17, Color3.new(1, 1, 1))
	modeL.ZIndex = 33
	modeL.TextStrokeTransparency = 0.3
	local extB = Instance.new("TextButton")
	extB.Text = ""
	extB.Size = UDim2.new(1, -250, 0, 48)
	extB.Position = UDim2.new(0, 232, 1, -62)
	extB.BackgroundColor3 = Color3.fromRGB(220, 150, 30)
	extB.ZIndex = 32
	extB.Parent = allF
	round(extB, 12)
	stroke(extB, 3)
	local extL = txt(extB, UDim2.new(1, -8, 1, 0), UDim2.fromOffset(4, 0), 16, Color3.new(1, 1, 1))
	extL.ZIndex = 33
	extL.TextWrapped = true
	extL.TextStrokeTransparency = 0.3
	local function extra(): (number, number)
		local list, cnt = bagList()
		local hold = tostring(me:GetAttribute("Hold") or "")
		local c, n = 0, 0
		for _, k in list do
			local a = math.max(0, (cnt[k] or 0) - (if k == hold then 1 else 0) - 3)
			n += a
			c += a * Cfg.sellPrice(k)
		end
		return c, n
	end
	local agl = Instance.new("UIGridLayout")
	agl.CellSize = UDim2.fromOffset(SLOT, SLOT)
	agl.CellPadding = UDim2.fromOffset(8, 10)
	agl.SortOrder = Enum.SortOrder.LayoutOrder
	agl.Parent = allS
	local function drawAll()
		for _, c in allS:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list, cnt = bagList()
		local hold = tostring(me:GetAttribute("Hold") or "")
		modeB.BackgroundColor3 = if sellMode then Color3.fromRGB(210, 60, 50) else Color3.fromRGB(70, 150, 210)
		modeL.Text = if sellMode then "売るモード（タップで 1 こ売る）" else "もつモード（タップで 手に持つ）"
		local ec, en = extra()
		sureT = 0
		extB.Visible = en > 0
		extL.Text = "いらない分を まとめて売る（" .. en .. " こ +" .. Cfg.fmt(ec) .. "）\n1 種類 3 こは のこす"
		for i, k in list do
			local b = cell(allS, k, cnt[k] or 0, hold, nil)
			b.LayoutOrder = i
			if sellMode then
				local pl = txt(b, UDim2.new(1, -4, 0, 16), UDim2.new(0, 2, 0, 2), 12, YEL)
				pl.Text = "+" .. Cfg.fmt(Cfg.sellPrice(k))
				pl.TextStrokeTransparency = 0
				pl.ZIndex = 16
			end
			b.Activated:Connect(function()
				if sellMode then
					if k == hold and (cnt[k] or 0) <= 1 then
						popText("手に持っている分は 売れないよ", CREAM)
						return
					end
					ev:FireServer({ t = "sell", k = k, n = 1 })
				else
					pick(k)
					allF.Visible = false
				end
			end)
		end
	end
	modeB.Activated:Connect(function()
		sfx("sfx_tap", 0.6)
		sellMode = not sellMode
		drawAll()
	end)
	extB.Activated:Connect(function()
		local ec, en = extra()
		if en <= 0 then
			return
		end
		if os.clock() - sureT > 3 then
			-- 1 回目は かくにん
			sureT = os.clock()
			sfx("sfx_tap", 0.6)
			extL.Text = "もう一度 おすと 売るよ（" .. en .. " こ +" .. Cfg.fmt(ec) .. "）"
			return
		end
		sureT = 0
		ev:FireServer({ t = "sellExtra" })
	end)
	local function rebuild(list: { string }, cnt: { [string]: number }, hold: string, inPlot: boolean)
		for _, c in row:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		keys = {}
		-- 画面の はばに 入るだけ（スマホは 右下の ジャンプボタンを よける）
		local W = cam.ViewportSize.X / uis.Scale
		local maxW = W - (if UIS.TouchEnabled then 380 else 120)
		local cells = math.max(3, math.floor((maxW - 12 + 6) / (SLOT + 6)))
		-- 「ぜんぶ」ボタン（売るのも ここ）の 1 マスは いつも とっておく
		local room = cells - (if inPlot then 2 else 0) - 1
		local n = math.min(#list, math.max(1, room), MAXS)
		local more = #list > 0
		for i = 1, n do
			local k = list[i]
			keys[i] = k
			local b = cell(row, k, cnt[k] or 0, hold, i)
			b.LayoutOrder = i
			b.Activated:Connect(function()
				pick(k)
			end)
		end
		if more then
			local mb = act(if #list > n then "+" .. (#list - n) .. "\nぜんぶ" else "ぜんぶ\n売る", Color3.fromRGB(150, 98, 52), 99, function()
				allF.Visible = true
				drawAll()
			end)
			mb.Name = "More"
		end
		if inPlot then
			act("下駄に\nならべる", Color3.fromRGB(70, 170, 70), 100, function()
				local g = string.split(tostring(me:GetAttribute("Geta") or ""), ",")
				local first = 1
				for j, k in g do
					if k == "" then
						first = j
						break
					end
				end
				openGeta(first)
			end)
			act("サイド\n棚", Color3.fromRGB(230, 140, 50), 101, function()
				if Cine.openShelf then
					Cine.openShelf()
				end
			end)
		end
		local w = 0
		for _, c in row:GetChildren() do
			if c:IsA("GuiObject") then
				w += 1
			end
		end
		w = math.max(1, w)
		bar.Size = UDim2.fromOffset(12 + w * SLOT + (w - 1) * 6, SLOT + 12)
	end
	UIS.InputBegan:Connect(function(input, gp)
		if gp or mode ~= "idle" or not bar.Visible then
			return
		end
		local nums = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight }
		local i = table.find(nums, input.KeyCode)
		if i and keys[i] then
			pick(keys[i])
		end
	end)
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.3 then
			return
		end
		acc = 0
		local list, cnt = bagList()
		local hold = tostring(me:GetAttribute("Hold") or "")
		-- 屋台の前（投げるボタンが出る所）では じゃまなので しまう
		local inPlot = Cine.inPlot == true
		bar.Visible = mode == "idle" and (#list > 0 or inPlot) and prof ~= nil and not Cine.near
		local parts = { hold }
		for i = 1, #list do
			parts[i + 1] = list[i] .. "=" .. cnt[list[i]]
		end
		local s0 = table.concat(parts, ",") .. "#" .. #list .. (if inPlot then "P" else "") .. math.floor(cam.ViewportSize.X)
		if s0 ~= sig then
			sig = s0
			rebuild(list, cnt, hold, inPlot)
			if allF.Visible then
				drawAll()
			end
		end
	end)
end)

-- ===== 強化屋（みんなで使うお店）の窓：うで力・わさび・下駄・のれん分け =====
task.spawn(function()
	local upW = panel(660, 470, "板前道場", 30)
	-- つぎのステージ（上に 小さく）
	local nextL = txt(upW, UDim2.new(1, -40, 0, 24), UDim2.fromOffset(20, 48), 17, CREAM)
	nextL.RichText = true
	nextL.ZIndex = 31
	local sc = Instance.new("ScrollingFrame")
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.Size = UDim2.new(1, -30, 1, -90)
	sc.Position = UDim2.fromOffset(15, 78)
	sc.ScrollBarThickness = 8
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.ZIndex = 31
	sc.Parent = upW
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 8)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.Parent = sc
	local BROWN = Color3.fromRGB(80, 45, 20)
	local function zAll(o: Instance, z: number)
		for _, d in o:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = z
			end
		end
	end
	local function row(i: number, icon: string, title: string, sub: string, lv: number?, mx: number?, label: string, col: Color3, onBuy: (() -> ())?)
		local r = Instance.new("Frame")
		r.BackgroundColor3 = CREAM
		r.Size = UDim2.new(1, -12, 0, 92)
		r.LayoutOrder = i
		r.ZIndex = 31
		r.Parent = sc
		round(r, 12)
		skin(r, "ui_card")
		local ic = img(r, icon, UDim2.fromOffset(70, 70), UDim2.fromOffset(10, 11))
		ic.ZIndex = 32
		local t = txt(r, UDim2.fromOffset(300, 30), UDim2.fromOffset(92, 8), 22, BROWN)
		t.TextStrokeTransparency = 1
		t.RichText = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.ZIndex = 32
		t.Text = title
		local d = txt(r, UDim2.fromOffset(300, 20), UDim2.fromOffset(92, 38), 15, Color3.fromRGB(46, 150, 64))
		d.TextStrokeTransparency = 1
		d.RichText = true
		d.TextXAlignment = Enum.TextXAlignment.Left
		d.ZIndex = 32
		d.Text = sub
		if lv and mx then
			-- レベルの メーター
			local bg = Instance.new("Frame")
			bg.BackgroundColor3 = Color3.fromRGB(90, 60, 35)
			bg.Size = UDim2.fromOffset(280, 12)
			bg.Position = UDim2.fromOffset(92, 66)
			bg.ZIndex = 32
			bg.Parent = r
			round(bg, 6)
			local fill = Instance.new("Frame")
			fill.BackgroundColor3 = if lv >= mx then YEL else GREEN
			fill.Size = UDim2.fromScale(math.clamp(lv / mx, 0.03, 1), 1)
			fill.ZIndex = 33
			fill.Parent = bg
			round(fill, 6)
		end
		local b = btn(r, label, UDim2.fromOffset(170, 56), UDim2.new(1, -12, 0.5, 0), col, Vector2.new(1, 0.5))
		b.ZIndex = 32
		zAll(b, 33)
		if onBuy then
			b.Activated:Connect(onBuy)
		end
		return r
	end
	local function buy(k: string, cost: number)
		return function()
			if prof and prof.coins >= cost then
				sfx("sfx_coin", 0.6)
				ev:FireServer({ t = "buy", k = k })
			else
				sfx("sfx_miss", 0.5)
				popText("コインが たりない", RED)
			end
		end
	end
	local GRAY = Color3.fromRGB(150, 150, 150)
	local BLUE = Color3.fromRGB(60, 150, 220)
	local function draw()
		for _, c in sc:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		if not prof then
			return
		end
		local p = prof
		-- うで力
		if p.arm >= Cfg.ARM_MAX then
			row(1, "icArm", "うで力 Lv" .. p.arm, "遠くまで 投げられる", p.arm, Cfg.ARM_MAX, "さいこう！", BLUE, nil)
		else
			local c = Cfg.armCost(p.arm)
			row(1, "icArm", "うで力 Lv" .. p.arm .. " <font color=\"#2E9640\">→ " .. (p.arm + 1) .. "</font>", "遠くまで 投げられる", p.arm, Cfg.ARM_MAX, Cfg.fmt(c) .. " コイン", if p.coins >= c then GREEN else GRAY, buy("arm", c))
		end
		-- わさび
		if p.was >= Cfg.WAS_MAX then
			row(2, "btnWasabi", "わさび " .. (p.was + 1) .. "回", "飛んでいるとき ブーストできる回数", p.was, Cfg.WAS_MAX, "さいこう！", BLUE, nil)
		else
			local c = Cfg.wasCost(p.was)
			row(2, "btnWasabi", "わさび " .. (p.was + 1) .. "回 <font color=\"#2E9640\">→ " .. (p.was + 2) .. "回</font>", "飛んでいるとき ブーストできる回数", p.was, Cfg.WAS_MAX, Cfg.fmt(c) .. " コイン", if p.coins >= c then GREEN else GRAY, buy("was", c))
		end
		-- 下駄
		local plates = Cfg.LANE_START + p.lane
		if p.lane >= Cfg.LANE_MAX then
			row(3, "ic_geta", "下駄 " .. plates .. "まい", "店に ならべられる寿司の数", p.lane, Cfg.LANE_MAX, "さいこう！", BLUE, nil)
		else
			local c = Cfg.laneCost(p.lane)
			row(3, "ic_geta", "下駄 " .. plates .. "まい <font color=\"#2E9640\">→ " .. (plates + 1) .. "まい</font>", "店に ならべられる寿司の数", p.lane, Cfg.LANE_MAX, Cfg.fmt(c) .. " コイン", if p.coins >= c then GREEN else GRAY, buy("lane", c))
		end
		-- サイド棚
		do
			local shl = (p :: any).shl or 0
			local n0 = Cfg.shelfN(shl)
			local mx = Cfg.SHELF_MAX - Cfg.SHELF_START
			if shl >= mx then
				row(4, "ic_geta", "サイド棚 " .. n0 .. "マス", "サイドメニューを ならべる数", shl, mx, "さいこう！", BLUE, nil)
			else
				local c = Cfg.shelfCost(shl)
				row(4, "ic_geta", "サイド棚 " .. n0 .. "マス <font color=\"#2E9640\">→ " .. (n0 + 1) .. "マス</font>", "ちがう品 " .. (n0 + 1) .. " 種で 定食 +" .. (Cfg.TEI_PCT[n0 + 1] or 0) .. "%", shl, mx, Cfg.fmt(c) .. " コイン", if p.coins >= c then GREEN else GRAY, buy("shelf", c))
			end
			-- アイコンは 唐揚げの 3D
			for _, r in sc:GetChildren() do
				if r:IsA("Frame") and r.LayoutOrder == 4 then
					for _, ic in r:GetChildren() do
						if ic:IsA("ImageLabel") and ic.Size == UDim2.fromOffset(70, 70) then
							ic.Visible = false
						end
					end
					local vp = sushiVP(r, "karaage", 70, UDim2.fromOffset(10, 11), true)
					vp.ZIndex = 32
				end
			end
		end
		-- のれん分け
		local nl = p.noren or 0
		local ok = p.gate >= Cfg.NOREN_GATE
		row(5, "pnNoren", "のれん分け（" .. (nl + 2) .. "号店）", "かせぎ ×" .. Cfg.norenMul(nl) .. " → ×" .. Cfg.norenMul(nl + 1) .. (if ok then "" else "　" .. Cfg.AREAS[Cfg.NOREN_GATE].name .. "まで飛ぶと できる"), nil, nil, "くわしく", if ok then RED else GRAY, function()
			sfx("sfx_tap")
			upW.Visible = false
			Cine.openNoren()
		end)
		if p.gate >= #Cfg.AREAS then
			nextL.Text = "ステージは ぜんぶ行った！"
		else
			nextL.Text = "つぎのステージ：<font color=\"#FFD228\">" .. Cfg.AREAS[p.gate + 1].name .. "</font>　" .. math.floor(Cfg.AREAS[p.gate + 1].x - Cfg.LAUNCH.X) .. " m まで飛ぼう"
		end
	end
	table.insert(modals, upW)
	upW:GetPropertyChangedSignal("Visible"):Connect(function()
		if not upW.Visible then
			return
		end
		local us = upW:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		us.Parent = upW
		us.Scale = 0.8
		TS:Create(us, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		for _, o in modals do
			if o ~= upW and o.Visible then
				o.Visible = false
			end
		end
	end)
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
		if pr.Name == "UpPrompt" and mode == "idle" then
			sfx("sfx_open")
			upW.Visible = true
			draw()
		end
	end)
	-- レベル・買えるかどうかが 変わったら 描きなおす
	local last = ""
	RunService.Heartbeat:Connect(function()
		if upW.Visible and prof then
			local p = prof
			local key = table.concat({
				p.arm,
				p.was,
				p.lane,
				p.gate,
				p.noren or 0,
				tostring(p.coins >= Cfg.armCost(p.arm)),
				tostring(p.coins >= Cfg.wasCost(p.was)),
				tostring(p.coins >= Cfg.laneCost(p.lane)),
				(p :: any).shl or 0,
				tostring(p.coins >= Cfg.shelfCost((p :: any).shl or 0)),
			}, ":")
			if key ~= last then
				last = key
				draw()
			end
		end
	end)
end)

-- ===== 下駄に たまった コイン：上に 数を出す。近づくと 吸い取って コインが 体へ飛んでくる =====
task.spawn(function()
	local folder = Instance.new("Folder")
	folder.Name = "SF_Bank"
	folder.Parent = workspace
	type BB = { bb: BillboardGui, l: TextLabel, ic: ImageLabel, n: number }
	local shown: { [string]: BB } = {}
	local function getaPart(pi: number, i: number): BasePart?
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		local f = pf and pf:FindFirstChild("p" .. pi)
		local gf = f and f:FindFirstChild("Geta")
		return gf and gf:FindFirstChild("g" .. i) :: BasePart?
	end
	local function make(gp: BasePart): BB
		-- 見た目は ひかえめに：大きさは スタッド（遠いと 小さい）、少し すける
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(3.4, 0.85)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.0, 0)
		bb.LightInfluence = 0
		bb.MaxDistance = 45
		bb.Adornee = gp
		bb.Parent = folder
		local ic = img(bb, "icCoin", UDim2.fromScale(0.26, 1), UDim2.new(0, 0, 0.5, 0), Vector2.new(0, 0.5))
		ic.ImageTransparency = 0.15
		local l = txt(bb, UDim2.fromScale(0.72, 0.9), UDim2.fromScale(0.28, 0.05), 18, Color3.fromRGB(255, 230, 140))
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextStrokeTransparency = 0.5
		l.TextTransparency = 0.1
		return { bb = bb, l = l, ic = ic, n = 0 }
	end
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local seen: { [string]: boolean } = {}
		for _, plr in Players:GetPlayers() do
			local pi = plr:GetAttribute("Plot")
			local bs = tostring(plr:GetAttribute("Bank") or "")
			-- 自分の店の 分だけ 出す（ほかの店のは じゃまなので 出さない）
			if plr == me and type(pi) == "number" and bs ~= "" then
				for i, v in string.split(bs, ",") do
					local n = tonumber(v) or 0
					if n >= 1 then
						local key = pi .. ":" .. i
						local gp = getaPart(pi, i)
						if gp then
							seen[key] = true
							local e = shown[key]
							if not e then
								e = make(gp)
								shown[key] = e
							end
							if e.n ~= n then
								e.n = n
								e.l.Text = Cfg.fmt(n)
							end
						end
					end
				end
			end
		end
		for key, e in shown do
			if not seen[key] then
				e.bb:Destroy()
				shown[key] = nil
			end
		end
	end)
	-- ふわふわ
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for key, e in shown do
			local ph = (#key % 7) * 0.6
			e.bb.StudsOffsetWorldSpace = Vector3.new(0, 3.0 + math.sin(t * 2 + ph) * 0.1, 0)
		end
	end)
	-- 吸い取った！：コインが 下駄から 体へ飛んでくる
	local function flyCoins(from: Vector3, n: number)
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp then
			return
		end
		local cnt = math.clamp(2 + math.floor(math.log10(math.max(n, 1))), 3, 8)
		for j = 1, cnt do
			local c = Instance.new("Part")
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			c.Shape = Enum.PartType.Cylinder
			c.Material = Enum.Material.Neon
			c.Color = Color3.fromRGB(255, 205, 40)
			c.Size = Vector3.new(0.18, 0.9, 0.9)
			c.Parent = folder
			local s0 = from + Vector3.new(math.random() * 2 - 1, 1 + math.random(), math.random() * 2 - 1)
			local delay = (j - 1) * 0.04
			task.delay(delay, function()
				local t = 0
				local dur = 0.35 + math.random() * 0.15
				while t < dur and c.Parent do
					t += RunService.Heartbeat:Wait()
					local k = math.min(1, t / dur)
					local e = k * k
					local to = hrp.Position + Vector3.new(0, 0.5, 0)
					local mid = s0:Lerp(to, 0.5) + Vector3.new(0, 3, 0)
					local p = s0:Lerp(mid, e):Lerp(mid:Lerp(to, e), e)
					c.CFrame = CFrame.new(p) * CFrame.Angles(0, t * 12, math.rad(90))
				end
				c:Destroy()
			end)
		end
	end
	ev.OnClientEvent:Connect(function(m: any)
		if type(m) == "table" and m.t == "welcome" then
			task.delay(2, function()
				sfx("sfx_gold", 0.7)
				popText("おかえり！ 店に " .. Cfg.fmt(m.n) .. " コイン たまってるよ", YEL, "fxSpark")
			end)
			return
		end
		if type(m) ~= "table" or m.t ~= "suck" then
			return
		end
		local pi = me:GetAttribute("Plot")
		local tot = 0
		for _, sl in m.s or {} do
			tot += sl.n
			local gp = if type(pi) == "number" then getaPart(pi, sl.i) else nil
			if gp then
				flyCoins(gp.Position, sl.n)
				-- 数字が ぽんと消える
				local e = shown[pi .. ":" .. sl.i]
				if e then
					e.bb:Destroy()
					shown[pi .. ":" .. sl.i] = nil
				end
			end
		end
		if tot > 0 then
			sfx("sfx_coin", 0.6)
			popText("+" .. Cfg.fmt(tot) .. " コイン", YEL)
		end
	end)
end)

-- ===== 回収の案内：コインの回収を 3 回するまで「下駄に近づいて回収しよう」と 光のすじで 教える =====
task.spawn(function()
	local tip = txt(ui, UDim2.fromOffset(520, 34), UDim2.new(0.5, 0, 0, 150), 24, YEL, Vector2.new(0.5, 0))
	tip.TextStrokeTransparency = 0
	tip.Text = "店の下駄に コインが たまってる！ 近づいて 回収しよう"
	tip.Visible = false
	local tgt = Instance.new("Part")
	tgt.Name = "SF_BankTarget"
	tgt.Anchored, tgt.CanCollide, tgt.CanQuery, tgt.CanTouch = true, false, false, false
	tgt.Transparency = 1
	tgt.Size = Vector3.one * 0.2
	tgt.Parent = workspace
	local a1 = Instance.new("Attachment")
	a1.Parent = tgt
	local beam = Instance.new("Beam")
	beam.Attachment1 = a1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 200, 40))
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.1) })
	beam.Width0, beam.Width1 = 0.4, 1
	beam.FaceCamera = true
	beam.CurveSize0, beam.CurveSize1 = 0, 6
	beam.Enabled = false
	beam.Parent = tgt
	local a0: Attachment? = nil
	TS:Create(tip, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { TextSize = 27 }):Play()
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		local sk = tonumber(me:GetAttribute("Sucks")) or 99
		local holding = tostring(me:GetAttribute("Hold") or "") ~= ""
		local ch = me.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local pi = me:GetAttribute("Plot")
		local best: BasePart? = nil
		if sk < 3 and mode == "idle" and not holding and hrp and type(pi) == "number" then
			local bs = tostring(me:GetAttribute("Bank") or "")
			local bv = 0
			local w = workspace:FindFirstChild("SF_World")
			local pf = w and w:FindFirstChild("Plots")
			local f = pf and pf:FindFirstChild("p" .. pi)
			local gf = f and f:FindFirstChild("Geta")
			for i, v in (if bs == "" then {} else string.split(bs, ",")) do
				local n = tonumber(v) or 0
				local gp = gf and gf:FindFirstChild("g" .. i) :: BasePart?
				if n >= 1 and n > bv and gp then
					bv, best = n, gp
				end
			end
		end
		if not best or not hrp then
			tip.Visible = false
			beam.Enabled = false
			return
		end
		tip.Visible = true
		if not a0 or a0.Parent ~= hrp then
			a0 = Instance.new("Attachment")
			a0.Parent = hrp
			beam.Attachment0 = a0
		end
		tgt.Position = best.Position + Vector3.new(0, 1, 0)
		beam.Enabled = (best.Position - hrp.Position).Magnitude > 8
	end)
end)

-- ===== 自動回収の オン／オフ（パスを持っている人だけ、コイン札の下に出る） =====
task.spawn(function()
	local b = Instance.new("TextButton")
	b.Name = "SF_AutoT"
	b.Size = UDim2.fromOffset(150, 30)
	b.Position = UDim2.new(0, 4, 1, 8)
	b.AutoButtonColor = true
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.4
	b.Visible = false
	b.Parent = info
	round(b, 10)
	stroke(b, 2)
	local function draw()
		local on = me:GetAttribute("AutoOn") ~= false
		b.Visible = me:GetAttribute("AutoP") == true
		b.Text = if on then "自動回収 ON" else "自動回収 OFF"
		b.BackgroundColor3 = if on then Color3.fromRGB(60, 175, 80) else Color3.fromRGB(120, 120, 130)
	end
	me:GetAttributeChangedSignal("AutoP"):Connect(draw)
	local asked = false
	me:GetAttributeChangedSignal("AutoOn"):Connect(function()
		draw()
		if not asked then
			return
		end
		asked = false
		popText(if me:GetAttribute("AutoOn") ~= false then "自動回収 ON：コインが ひとりでに 入るよ" else "自動回収 OFF：下駄に 近づいて 回収しよう", YEL)
	end)
	draw()
	b.Activated:Connect(function()
		sfx("sfx_tap")
		asked = true
		ev:FireServer({ t = "autoT" })
	end)
end)

-- ===== 投げるシーン：ゲージのあと 自分のキャラが いきおいよく 投げる。ときどき レア演出（コイン ×倍）=====
task.spawn(function()
	local og = Instance.new("ScreenGui")
	og.Name = "SF_Wind"
	og.ResetOnSpawn = false
	og.IgnoreGuiInset = true
	og.ScreenInsets = Enum.ScreenInsets.None
	og.DisplayOrder = 4
	og.Parent = pgui
	local function snd(nm: string, v: number, sp: number?)
		if muted or not SND[nm] then
			return
		end
		local so = Instance.new("Sound")
		so.SoundId = SND[nm]
		so.Volume = v
		so.PlaybackSpeed = sp or 1
		so.Parent = SoundService
		so:Play()
		task.delay(8, function()
			so:Destroy()
		end)
	end
	local function fullF(col: Color3, tr: number, z: number): Frame
		local f = Instance.new("Frame")
		f.BackgroundColor3 = col
		f.BackgroundTransparency = tr
		f.BorderSizePixel = 0
		f.Size = UDim2.fromScale(1, 1)
		f.ZIndex = z
		f.Parent = og
		return f
	end
	-- キラン：十字の光
	local function twinkle(pos: UDim2, sz: number, col: Color3)
		local hold = Instance.new("Frame")
		hold.BackgroundTransparency = 1
		hold.AnchorPoint = Vector2.new(0.5, 0.5)
		hold.Position = pos
		hold.Size = UDim2.fromOffset(sz, sz)
		hold.ZIndex = 8
		hold.Parent = og
		for k = 0, 3 do
			local bar = Instance.new("Frame")
			bar.BackgroundColor3 = col
			bar.BorderSizePixel = 0
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Position = UDim2.fromScale(0.5, 0.5)
			local long = k < 2
			bar.Size = if long then UDim2.fromScale(0.07, 1) else UDim2.fromScale(0.05, 0.55)
			bar.Rotation = k * 90 + (if long then 0 else 45)
			bar.ZIndex = 8
			round(bar, 99)
			bar.Parent = hold
		end
		local dot = Instance.new("Frame")
		dot.BackgroundColor3 = Color3.new(1, 1, 1)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.Size = UDim2.fromScale(0.22, 0.22)
		dot.ZIndex = 9
		round(dot, 999)
		dot.Parent = hold
		local sc = Instance.new("UIScale")
		sc.Scale = 0
		sc.Parent = hold
		TS:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 }):Play()
		TS:Create(hold, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Rotation = 90 }):Play()
		task.delay(0.35, function()
			TS:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		end)
		task.delay(0.8, function()
			hold:Destroy()
		end)
	end
	-- 大きな文字（右から すべりこむ）
	local function title(n: string, sub: string, col: Color3, sc: Color3, rainbow: boolean)
		local l = txt(og, UDim2.fromOffset(700, 80), UDim2.new(1.3, 0, 0.3, 0), 64, col, Vector2.new(0.5, 0.5))
		l.Text = n
		l.ZIndex = 10
		l.TextStrokeTransparency = 1
		local st = Instance.new("UIStroke")
		st.Color = sc
		st.Thickness = 5
		st.Parent = l
		local l2 = txt(og, UDim2.fromOffset(500, 50), UDim2.new(1.3, 0, 0.3, 64), 40, YEL, Vector2.new(0.5, 0.5))
		l2.Text = sub
		l2.ZIndex = 10
		l2.TextStrokeTransparency = 1
		local st2 = st:Clone()
		st2.Thickness = 4
		st2.Color = Color3.fromRGB(60, 30, 10)
		st2.Parent = l2
		if rainbow then
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 60)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 170, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)),
			})
			g.Parent = l
			TS:Create(g, TweenInfo.new(0.8, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Offset = Vector2.new(1, 0) }):Play()
		end
		TS:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0.3, 0) }):Play()
		task.delay(0.12, function()
			TS:Create(l2, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0.3, 64) }):Play()
		end)
		return { l, l2 }
	end

	-- 自分のキャラの そっくりさん（ローカルだけ）
	local function actor(): Model?
		local ch = me.Character
		if not ch then
			return nil
		end
		local was = ch.Archivable
		ch.Archivable = true
		local ok, c = pcall(function()
			return ch:Clone()
		end)
		ch.Archivable = was
		if not ok or not c then
			return nil
		end
		local m = c :: Model
		for _, d in m:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("BillboardGui") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
				d.Anchored = false
				d.LocalTransparencyModifier = 0
			end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		local hrp = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hum or not hrp then
			m:Destroy()
			return nil
		end
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		pcall(function()
			hum.EvaluateStateMachine = false
		end)
		local an = hum:FindFirstChildOfClass("Animator")
		if an then
			an:Destroy()
		end
		-- 新しい関節（AnimationConstraint）のアバターは、むかしの関節（Motor6D）に つけかえて 動かせるように
		for _, d in m:GetDescendants() do
			if d:IsA("AnimationConstraint") then
				local a0, a1 = d.Attachment0, d.Attachment1
				local p0 = a0 and a0.Parent
				local p1 = a1 and a1.Parent
				if a0 and a1 and p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
					local mo = Instance.new("Motor6D")
					mo.Name = d.Name
					mo.Part0 = p0
					mo.Part1 = p1
					mo.C0 = a0.CFrame
					mo.C1 = a1.CFrame
					mo.Parent = p1
				end
				d:Destroy()
			elseif d:IsA("BallSocketConstraint") or d:IsA("HingeConstraint") then
				d:Destroy()
			end
		end
		hrp.Anchored = true
		m.Name = "SF_Actor"
		return m
	end
	local function motor(m: Model, a: string, b: string): Motor6D?
		for _, d in m:GetDescendants() do
			if d:IsA("Motor6D") and (d.Name == a or d.Name == b) then
				return d
			end
		end
		return nil
	end
	local function setT(mo: Motor6D?, cf: CFrame)
		if mo then
			pcall(function()
				mo.Transform = cf
			end)
		end
	end
	local function lerp(a: number, b: number, k: number): number
		return a + (b - a) * k
	end
	local function ease(k: number): number
		k = math.clamp(k, 0, 1)
		return 1 - (1 - k) ^ 3
	end

	local busy = false
	Cine.wind = function(done: () -> ())
		if busy then
			done()
			return
		end
		busy = true
		local rk = tostring(me:GetAttribute("Rare") or "")
		local rr = Cfg.rare(rk)
		local ch = me.Character
		local act = actor()
		if not act then
			busy = false
			done()
			return
		end
		local a = act :: Model
		local hum = a:FindFirstChildOfClass("Humanoid") :: Humanoid
		local hrp = a:FindFirstChild("HumanoidRootPart") :: BasePart
		local r15 = hum.RigType == Enum.HumanoidRigType.R15
		-- 立つ場所：寿司の少しうしろの 地面
		local L = Cfg.LAUNCH
		local gx = L.X - 2.6
		local gy = 0
		do
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { a, ch :: any, sushi :: any }
			local hit = workspace:Raycast(Vector3.new(gx, L.Y + 4, 0.6), Vector3.new(0, -30, 0), rp)
			if hit then
				gy = hit.Position.Y
			end
		end
		local hipY = gy + hum.HipHeight + hrp.Size.Y / 2
		if not r15 then
			hipY = gy + 3
		end
		local base = CFrame.new(gx, hipY, 0.6) * CFrame.Angles(0, -math.pi / 2, 0) -- +X を向く
		hrp.CFrame = base
		a.Parent = workspace
		-- 本物のキャラ（と 手に持った寿司）は 見えなくする
		local holdF = workspace:FindFirstChild("SF_Hold")
		if holdF then
			holdF.Parent = nil
		end
		local hid: { BasePart } = {}
		if ch then
			for _, d in ch:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
					table.insert(hid, d)
				end
			end
		end
		local rs = if r15 then motor(a, "RightShoulder", "Right Shoulder") else motor(a, "Right Shoulder", "RightShoulder")
		local re = motor(a, "RightElbow", "RightElbow")
		local ls = motor(a, "LeftShoulder", "Left Shoulder")
		local wa = if r15 then motor(a, "Waist", "Waist") else motor(a, "RootJoint", "Root Hip")
		local hand = (a:FindFirstChild("RightHand") or a:FindFirstChild("Right Arm")) :: BasePart?
		local head = a:FindFirstChild("Head") :: BasePart?
		local function arm(mo: Motor6D?, x: number)
			-- R15 は X まわり、R6 は Z まわりで 腕を前に上げる
			setT(mo, if r15 then CFrame.Angles(x, 0, 0) else CFrame.Angles(0, 0, x))
		end

		-- レア演出の 道具
		local junk: { Instance } = {}
		local function keep<T>(x: T): T
			table.insert(junk, x :: any)
			return x
		end
		local saved = { ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient }
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		local atS = if atmo then { atmo.Color, atmo.Decay, atmo.Density, atmo.Haze } else nil
		local cc = keep(Instance.new("ColorCorrectionEffect"))
		cc.Parent = Lighting
		local function onParts(fn: (BasePart) -> ())
			for _, nm in { "UpperTorso", "Torso", "RightHand", "Right Arm", "LeftHand", "Left Arm", "RightLowerArm", "LeftLowerArm", "LowerTorso" } do
				local pt = a:FindFirstChild(nm)
				if pt and pt:IsA("BasePart") then
					fn(pt)
				end
			end
		end
		local function aura(col: Color3, rate: number, sz: number)
			onParts(function(pt)
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = IMG.tx_dot or ""
				pe.Color = ColorSequence.new(col)
				pe.LightEmission = 1
				pe.Size = NumberSequence.new(sz, 0)
				pe.Lifetime = NumberRange.new(0.4, 0.8)
				pe.Speed = NumberRange.new(2, 6)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe.Acceleration = Vector3.new(0, 8, 0)
				pe.Rate = rate
				pe.Parent = pt
			end)
			local li = Instance.new("PointLight")
			li.Color = col
			li.Range = 16
			li.Brightness = 3
			li.Parent = hrp
		end
		local shakeW = 0
		local intro = 0
		local labels: { Instance } = {}
		local tick: ((number) -> ())? = nil
		if rr then
			intro = 2.4
			snd("sfx_riser", 0.7, 2.2)
			-- 始まり：画面が 白く 光る
			do
				local fl = fullF(Color3.new(1, 1, 1), 0, 20)
				TS:Create(fl, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
				task.delay(0.6, function()
					fl:Destroy()
				end)
			end
			-- 寿司にも レアの エフェクト（飛んでいるあいだ ずっと）
			if Cine.sushiFx and sushi then
				Cine.sushiFx(sushi :: Model, rk)
			end
			-- 背景（空・景色）を かえる。カメラの うしろがわ（-Z）の 遠くに 3D で置く
			local o = hrp.Position
			local function bgPart(size: Vector3, cf: CFrame, col: Color3, shape: Enum.PartType?): Part
				local bp = keep(Instance.new("Part"))
				bp.Anchored, bp.CanCollide, bp.CanQuery, bp.CanTouch, bp.CastShadow = true, false, false, false, false
				bp.Material = Enum.Material.Neon
				bp.Color = col
				bp.Size = size
				if shape then
					bp.Shape = shape
				end
				bp.CFrame = cf
				bp.Parent = workspace
				return bp
			end
			local function sky(ct: number, ac: Color3, ad: number, dc: Color3?, haze: number?)
				Lighting.ClockTime = ct
				if atmo then
					atmo.Color = ac
					atmo.Density = ad
					atmo.Decay = dc or atmo.Decay
					atmo.Haze = haze or atmo.Haze
				end
			end
			if rk == "moon" then
				-- 夜空と 大きな月（キラン）
				sky(0, Color3.fromRGB(40, 50, 110), 0.25, Color3.fromRGB(20, 25, 70), 0)
				Lighting.Brightness = 1.5
				Lighting.Ambient = Color3.fromRGB(110, 120, 180)
				Lighting.OutdoorAmbient = Color3.fromRGB(110, 120, 180)
				cc.TintColor = Color3.fromRGB(190, 205, 255)
				local mp = o + Vector3.new(-40, 60, -200)
				local moon = bgPart(Vector3.new(46, 46, 46), CFrame.new(mp), Color3.fromRGB(255, 244, 200), Enum.PartType.Ball)
				moon.Transparency = 1
				TS:Create(moon, TweenInfo.new(0.6), { Transparency = 0 }):Play()
				local halo = bgPart(Vector3.new(70, 70, 70), CFrame.new(mp + Vector3.new(0, 0, -10)), Color3.fromRGB(255, 240, 190), Enum.PartType.Ball)
				halo.Transparency = 1
				TS:Create(halo, TweenInfo.new(0.6), { Transparency = 0.85 }):Play()
				local ml = Instance.new("PointLight")
				ml.Range = 60
				ml.Color = Color3.fromRGB(200, 210, 255)
				ml.Brightness = 2
				ml.Parent = moon
				-- 星
				for _ = 1, 40 do
					local st = bgPart(Vector3.new(1.2, 1.2, 1.2), CFrame.new(o + Vector3.new(math.random(-200, 120), math.random(25, 110), -230 + math.random(-20, 20))), Color3.new(1, 1, 0.9), Enum.PartType.Ball)
					st.Transparency = 0.2
				end
				-- キラン：月のふちで 光の十字
				local bb = keep(Instance.new("BillboardGui"))
				bb.Adornee = moon
				bb.AlwaysOnTop = true
				bb.LightInfluence = 0
				bb.Size = UDim2.fromScale(70, 70)
				bb.StudsOffsetWorldSpace = Vector3.new(16, 16, 20)
				bb.Parent = og
				task.delay(0.75, function()
					snd("sfx_tierup", 0.9, 1.6)
					local hold = Instance.new("Frame")
					hold.BackgroundTransparency = 1
					hold.AnchorPoint = Vector2.new(0.5, 0.5)
					hold.Position = UDim2.fromScale(0.5, 0.5)
					hold.Size = UDim2.fromScale(1, 1)
					hold.Parent = bb
					for k = 0, 3 do
						local bar = Instance.new("Frame")
						bar.BackgroundColor3 = Color3.fromRGB(255, 255, 235)
						bar.BorderSizePixel = 0
						bar.AnchorPoint = Vector2.new(0.5, 0.5)
						bar.Position = UDim2.fromScale(0.5, 0.5)
						bar.Size = if k < 2 then UDim2.fromScale(0.06, 1) else UDim2.fromScale(0.04, 0.5)
						bar.Rotation = k * 90 + (if k < 2 then 0 else 45)
						round(bar, 99)
						bar.Parent = hold
					end
					local sc2 = Instance.new("UIScale")
					sc2.Scale = 0
					sc2.Parent = hold
					TS:Create(sc2, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1.1 }):Play()
					TS:Create(hold, TweenInfo.new(0.7), { Rotation = 90 }):Play()
					task.delay(0.4, function()
						TS:Create(sc2, TweenInfo.new(0.3), { Scale = 0 }):Play()
					end)
				end)
				labels = title(rr.n, "コイン ×" .. rr.mul, Color3.fromRGB(255, 245, 200), Color3.fromRGB(20, 30, 90), false)
			elseif rk == "fire" then
				-- 真っ赤な空と 燃えあがる 炎の壁
				sky(18.4, Color3.fromRGB(255, 70, 20), 0.45, Color3.fromRGB(180, 20, 0), 2)
				Lighting.OutdoorAmbient = Color3.fromRGB(200, 90, 60)
				cc.TintColor = Color3.fromRGB(255, 175, 140)
				cc.Contrast = 0.25
				cc.Saturation = 0.35
				for k = -6, 6 do
					local fp = bgPart(Vector3.new(4, 4, 4), CFrame.new(o + Vector3.new(k * 14, 0, -45 - math.abs(k) * 2)), Color3.new(1, 0.4, 0))
					fp.Transparency = 1
					local fi = Instance.new("Fire")
					fi.Size = 25
					fi.Heat = 25
					fi.Color = Color3.fromRGB(255, 150, 20)
					fi.SecondaryColor = Color3.fromRGB(255, 30, 0)
					fi.Parent = fp
				end
				local sun = bgPart(Vector3.new(60, 60, 60), CFrame.new(o + Vector3.new(-30, 30, -220)), Color3.fromRGB(255, 80, 20), Enum.PartType.Ball)
				sun.Transparency = 0.1
				onParts(function(pt)
					local fi = Instance.new("Fire")
					fi.Size = 5
					fi.Heat = 14
					fi.Color = Color3.fromRGB(255, 140, 20)
					fi.SecondaryColor = Color3.fromRGB(255, 40, 0)
					fi.Parent = pt
				end)
				aura(Color3.fromRGB(255, 120, 30), 30, 0.5)
				shakeW = 0.15
				task.delay(0.35, function()
					snd("sfx_bounce", 1, 0.45)
				end)
				labels = title(rr.n, "コイン ×" .. rr.mul, Color3.fromRGB(255, 200, 60), Color3.fromRGB(140, 10, 0), false)
			elseif rk == "thunder" then
				-- 黒い雲の空に 雷が落ちる
				sky(19.5, Color3.fromRGB(50, 55, 75), 0.55, Color3.fromRGB(30, 30, 45), 3)
				Lighting.Brightness = 0.6
				Lighting.OutdoorAmbient = Color3.fromRGB(90, 95, 130)
				cc.Brightness = -0.1
				cc.TintColor = Color3.fromRGB(175, 185, 255)
				for _ = 1, 14 do
					local cl = bgPart(Vector3.new(math.random(40, 80), math.random(12, 22), math.random(20, 40)), CFrame.new(o + Vector3.new(math.random(-180, 120), math.random(35, 65), -170 + math.random(-30, 30))), Color3.fromRGB(45, 45, 60))
					cl.Material = Enum.Material.SmoothPlastic
				end
				aura(Color3.fromRGB(120, 200, 255), 40, 0.4)
				local function bolt(at: Vector3, big: boolean)
					local top = at + Vector3.new(math.random(-8, 8), if big then 80 else 120, 0)
					local prev = top
					for k = 1, 8 do
						local nx = if k == 8 then at else top:Lerp(at, k / 8) + Vector3.new(math.random(-5, 5), 0, math.random(-3, 3))
						local seg = Instance.new("Part")
						seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
						seg.Material = Enum.Material.Neon
						seg.Color = Color3.fromRGB(210, 235, 255)
						seg.Size = Vector3.new(if big then 0.6 else 2, if big then 0.6 else 2, (nx - prev).Magnitude)
						seg.CFrame = CFrame.lookAt((prev + nx) / 2, nx)
						seg.Parent = workspace
						TS:Create(seg, TweenInfo.new(0.4), { Transparency = 1 }):Play()
						task.delay(0.45, function()
							seg:Destroy()
						end)
						prev = nx
					end
				end
				local function strike(near: boolean)
					snd("sfx_bounce", 1, 0.35)
					snd("sfx_burst", 0.5, 1.3)
					-- 空が いっしゅん 光る
					cc.Brightness = 0.6
					TS:Create(cc, TweenInfo.new(0.35), { Brightness = -0.1 }):Play()
					shakeW = 0.6
					if near then
						bolt(hrp.Position + Vector3.new(0, 2.5, 0), true)
					end
					bolt(o + Vector3.new(math.random(-120, 40), 0, -150 + math.random(-20, 20)), false)
					bolt(o + Vector3.new(math.random(-120, 40), 0, -190 + math.random(-20, 20)), false)
				end
				task.delay(0.45, function()
					strike(false)
				end)
				task.delay(1.05, function()
					strike(true)
				end)
				tick = function()
					shakeW = math.max(0.1, shakeW * 0.9)
				end
				labels = title(rr.n, "コイン ×" .. rr.mul, Color3.fromRGB(255, 240, 90), Color3.fromRGB(20, 40, 120), false)
			elseif rk == "niji" then
				-- 青い空に 大きな虹の アーチ
				sky(13, Color3.fromRGB(200, 230, 255), 0.2, Color3.fromRGB(255, 230, 255), 0)
				cc.Saturation = 0.5
				cc.Brightness = 0.05
				local RB = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 150, 40), Color3.fromRGB(255, 230, 60), Color3.fromRGB(80, 220, 100), Color3.fromRGB(60, 170, 255), Color3.fromRGB(90, 90, 230), Color3.fromRGB(190, 90, 240) }
				local ctr = o + Vector3.new(-30, -55, -210)
				local bands: { Part } = {}
				for bi, col in RB do
					local rad = 150 - bi * 7
					local N = 26
					for k = 0, N - 1 do
						local a0 = math.pi * k / N
						local a1 = math.pi * (k + 1) / N
						local p0 = ctr + Vector3.new(math.cos(a0) * rad, math.sin(a0) * rad, 0)
						local p1 = ctr + Vector3.new(math.cos(a1) * rad, math.sin(a1) * rad, 0)
						local bp = bgPart(Vector3.new(7.5, 1, (p1 - p0).Magnitude + 0.6), CFrame.lookAt((p0 + p1) / 2, p1), col)
						bp.Transparency = 1
						table.insert(bands, bp)
					end
				end
				-- 虹が 左から 右へ かかる
				for k, bp in bands do
					local idx = (k - 1) % 26
					task.delay(0.15 + idx * 0.025, function()
						TS:Create(bp, TweenInfo.new(0.3), { Transparency = 0.3 }):Play()
					end)
				end
				aura(Color3.fromRGB(255, 220, 90), 60, 0.6)
				task.delay(0.5, function()
					snd("sfx_tierup", 1, 1.2)
					task.delay(0.2, function()
						snd("sfx_burst", 0.6, 1.1)
					end)
				end)
				labels = title(rr.n, "コイン ×" .. rr.mul, Color3.new(1, 1, 1), Color3.fromRGB(70, 30, 110), true)
			elseif Cine.rareBg and Cine.rareBg[rk] then
				-- 桜・氷・龍（べつの ところに 書いてある）
				labels = Cine.rareBg[rk]({
					o = o,
					hrp = hrp,
					bgPart = bgPart,
					sky = sky,
					cc = cc,
					aura = aura,
					onParts = onParts,
					title = title,
					snd = snd,
					keep = keep,
					rr = rr,
					rel = intro + 1.42,
					shake = function(v: number)
						shakeW = v
					end,
					setTick = function(f: (number) -> ())
						tick = f
					end,
				})
			end
		end
		local function cleanup()
			for _, x in junk do
				x:Destroy()
			end
			for _, l in labels do
				TS:Create(l :: any, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
				local s2 = (l :: any):FindFirstChildOfClass("UIStroke")
				if s2 then
					TS:Create(s2, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				end
				task.delay(0.35, function()
					l:Destroy()
				end)
			end
			labels = {}
			Lighting.ClockTime = saved.ClockTime
			Lighting.Brightness = saved.Brightness
			Lighting.Ambient = saved.Ambient
			Lighting.OutdoorAmbient = saved.OutdoorAmbient
			if atmo and atS then
				atmo.Color, atmo.Decay, atmo.Density, atmo.Haze = atS[1], atS[2], atS[3], atS[4]
			end
		end

		-- 動き：（レアなら 顔のアップ）→ 野球のピッチャーのように 足を上げて ふりかぶり、ふみこんで 投げる
		local ext = a:GetExtentsSize()
		local bh = math.clamp(math.max(ext.Y, ext.X * 0.8), 4, 30)
		local dist = math.max(13, bh * 2.5)
		local sc = bh / 5 -- 体の大きさで ふみこむ はばを かえる
		local lh = motor(a, "LeftHip", "Left Hip")
		local lk = motor(a, "LeftKnee", "LeftKnee")
		local rh = motor(a, "RightHip", "Right Hip")
		local rk = motor(a, "RightKnee", "RightKnee")
		local le = motor(a, "LeftElbow", "LeftElbow")
		-- ポーズの表（時間, 右うで, 右ひじ, 左うで, 左ひじ, 左もも, 左ひざ, 右もも, 右ひざ, 前かがみ, ひねり, 前へ, 下へ）
		local KEYS = {
			{ 0.0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
			{ 0.3, 0.9, 1.7, 0.9, 1.7, 0, 0, 0, 0, 0, -0.2, 0, 0 }, -- セット（むねの前で かまえる）
			{ 0.85, 1.0, 1.8, 1.0, 1.8, 1.6, -1.8, 0.1, -0.2, 0.15, -1.0, -0.3, 0 }, -- 足を高く上げる
			{ 1.25, -2.3, 1.7, 1.5, 0.2, 0.9, -0.4, -0.4, -0.7, 0, -0.8, 0.9, 0.7 }, -- ふみこんで うでを 後ろへ
			{ 1.42, -4.3, 0.1, -0.4, 1.0, 0.9, -0.3, -0.6, -0.9, -0.5, 0.6, 1.6, 0.8 }, -- リリース
			{ 1.75, -5.4, 0.4, -0.6, 1.4, 0.8, -0.4, -1.1, -1.5, -0.7, 0.9, 2.0, 0.9 }, -- フォロースルー
			{ 9.0, -5.4, 0.4, -0.6, 1.4, 0.8, -0.4, -1.1, -1.5, -0.7, 0.9, 2.0, 0.9 },
		}
		local function poseAt(pt: number): { number }
			local out = table.create(13, 0)
			for i = 1, #KEYS - 1 do
				local k0, k1 = KEYS[i], KEYS[i + 1]
				if pt <= k1[1] or i == #KEYS - 1 then
					local u = math.clamp((pt - k0[1]) / (k1[1] - k0[1]), 0, 1)
					-- リリースに向かう ところは いっきに（加速）、ほかは なめらかに
					u = if i == 4 then u * u else u * u * (3 - 2 * u)
					for j = 2, 13 do
						out[j] = lerp(k0[j], k1[j], u)
					end
					return out
				end
			end
			return out
		end
		local function limb(mo: Motor6D?, x: number, left: boolean)
			if r15 then
				setT(mo, CFrame.Angles(x, 0, 0))
			else
				setT(mo, CFrame.Angles(0, 0, if left then -x else x))
			end
		end
		local PITCH = 1.42 -- リリースまで
		local REL = intro + PITCH
		local FLY = if rr then 1.0 else 0.45 -- 投げたあと 寿司が 手を はなれて とんでいくのを 見せる（レアは 長く）
		local frz = 0 -- 氷：時間が とまる
		local t = 0
		local pt = 0
		local speed = 1
		local released = false
		local handed = false
		local relPos = Vector3.zero
		local skipCn = UIS.InputBegan:Connect(function(input)
			-- タップで 早送り
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space then
				speed = 2.5
			end
		end)
		local cn: RBXScriptConnection? = nil
		cn = RunService.RenderStepped:Connect(function(dt0)
			local dt = dt0 * speed
			if rr then
				-- はなす しゅんかんは スローモーション
				if t > REL - 0.15 and t < REL + 0.12 then
					dt *= 0.3
				end
				-- 氷：飛び出した しゅんかんに 時間が とまる
				if os.clock() < frz then
					dt = 0
				end
			end
			t += dt
			pt = math.max(0, t - intro)
			local q = poseAt(pt)
			if t < intro then
				-- ため：小さく 息をする
				q[2] = math.sin(t * 6) * 0.08
			end
			limb(rs, q[2], false)
			setT(re, CFrame.Angles(q[3], 0, 0))
			limb(ls, q[4], true)
			setT(le, CFrame.Angles(q[5], 0, 0))
			limb(lh, q[6], true)
			setT(lk, CFrame.Angles(q[7], 0, 0))
			limb(rh, q[8], false)
			setT(rk, CFrame.Angles(q[9], 0, 0))
			if r15 then
				setT(wa, CFrame.Angles(q[10], 0, 0) * CFrame.Angles(0, q[11], 0))
			else
				setT(wa, CFrame.Angles(0, 0, q[11]))
			end
			hrp.CFrame = base * CFrame.new(0, -q[13] * sc * 0.6, -q[12] * sc)
			if tick then
				tick(t)
			end
			for _, d in hid do
				d.LocalTransparencyModifier = 1
			end
			-- 寿司：はなすまでは 右手に、はなしたら まっすぐ 前へ とんでいく
			if sushi then
				if not handed and hand then
					(sushi :: Model):PivotTo(hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - 0.4, 0))
				elseif handed then
					local u = math.clamp((t - REL) / FLY, 0, 1)
					local fx = if rr then 70 else 45;
					(sushi :: Model):PivotTo(CFrame.new(relPos + Vector3.new(u * fx, u * 8 - u * u * 3, 0)) * CFrame.Angles(0, 0, -u * 12))
				end
			end
			-- カメラ：横から 全身（右手の がわ）。足を上げるあたりで 少し よる
			if not released then
				local sh = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * shakeW
				local c = (base * CFrame.new(0, 0, -sc)).Position + Vector3.new(0, bh * 0.1, 0)
				if t < intro - 0.2 and head then
					local hp = head.Position
					local z0 = math.max(1, bh / 5)
					if t < intro * 0.42 then
						-- カット 1：顔の ななめ下から アップ（少しずつ よる）
						local z = (1 - t / intro * 0.5) * z0
						cam.CFrame = CFrame.lookAt(hp + Vector3.new(2.2 * z, -1.4 * z, 4.6 * z) + sh, hp + Vector3.new(-0.6 * z, 0.9 * z, 0))
						cam.FieldOfView = 55
					else
						-- カット 2：いっきに 引いて、かわった 空と 景色を 見せる
						local u = ease((t - intro * 0.42) / (intro * 0.58 - 0.2))
						local from = hp + Vector3.new(3 * z0, -1 * z0, 6 * z0)
						local to = hp + Vector3.new(16 * z0, 3 * z0, 30 * z0)
						cam.CFrame = CFrame.lookAt(from:Lerp(to, u) + sh * 2, hp + Vector3.new(-6 * z0 * u, 4 * z0 * u, -30 * u))
						cam.FieldOfView = 55 + 15 * u
					end
				elseif rr and hand and t > REL - 0.15 and t < REL + 0.05 then
					-- カット 3：はなす しゅんかん、手に よる
					local hp = hand.Position
					local z0 = math.max(1, bh / 5)
					cam.CFrame = CFrame.lookAt(hp + Vector3.new(2.5 * z0, 0.8 * z0, 5 * z0) + sh, hp)
					cam.FieldOfView = 40
				elseif rr and handed and sushi then
					-- カット 4：寿司の すぐ うしろに ついて 背景の中へ（桜は まわりを 一周）
					local sp = (sushi :: Model):GetPivot().Position
					local u = math.clamp((t - REL) / FLY, 0, 1)
					local off = Vector3.new(-8, 3, 4)
					if rr.k == "sakura" then
						local ang = u * math.pi * 2
						off = Vector3.new(-math.cos(ang) * 8, 2.5, math.sin(ang) * 8 + 1)
					elseif rr.k == "dragon" then
						off = Vector3.new(-9, 5 + u * 6, 6)
					end
					cam.CFrame = CFrame.lookAt(sp + off + sh, sp + Vector3.new(4, 0, 0))
					cam.FieldOfView = 65
				else
					local kk = math.clamp(pt / PITCH, 0, 1)
					local d = dist * (1 - kk * 0.12)
					local want = Vector3.new(bh * 0.5, bh * 0.2, d)
					local rp = RaycastParams.new()
					rp.FilterType = Enum.RaycastFilterType.Exclude
					rp.FilterDescendantsInstances = { a, ch :: any, sushi :: any }
					local hit = workspace:Raycast(c, want, rp)
					if hit then
						want = want.Unit * math.max(4, (hit.Position - c).Magnitude - 1)
					end
					-- 投げたあとは 寿司の とぶ方へ 少し ふる
					local lookX = bh * 0.35 + (if handed then math.clamp((t - REL) / FLY, 0, 1) * bh * 0.8 else 0)
					cam.CFrame = CFrame.lookAt(c + want + sh, c + Vector3.new(lookX, 0, 0))
					cam.FieldOfView = 50
				end
			end
			if not handed and t >= REL then
				handed = true
				relPos = if sushi then (sushi :: Model):GetPivot().Position else Cfg.LAUNCH
				snd("sfx_throw", 0.8, 1.1)
				-- 倍率が 高いほど 大きく ゆれる
				shakeW = math.max(shakeW, 0.25 + (if rr then rr.mul * 0.05 else 0))
				if rr then
					snd("sfx_burst", 0.7, 1)
					local fl = fullF(Color3.new(1, 1, 1), 0.2, 20)
					TS:Create(fl, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
					task.delay(0.4, function()
						fl:Destroy()
					end)
					if rr.k == "ice" then
						-- 時間が とまって、ピシッ
						frz = os.clock() + 0.45
						snd("sfx_tierup", 0.9, 2.2)
						task.delay(0.45, function()
							snd("sfx_burst", 0.8, 1.6)
						end)
					end
				end
			end
			if not released and t >= REL + FLY then
				released = true
				skipCn:Disconnect()
				if sushi then
					placeSushi(sushi :: Model, Cfg.LAUNCH.X, Cfg.LAUNCH.Y, 0)
				end
				done()
				task.delay(0.25, cleanup)
			end
			if t >= REL + FLY + 1.2 then
				if cn then
					cn:Disconnect()
				end
				a:Destroy()
				for _, d in hid do
					d.LocalTransparencyModifier = 0
				end
				hid = {}
				if holdF then
					holdF.Parent = workspace
				end
				busy = false
			end
		end)
	end

	-- 結果：レアのときは ボーナスを 知らせる
	ev.OnClientEvent:Connect(function(m: any)
		if type(m) == "table" and m.t == "res" and type(m.rare) == "string" and m.rare ~= "" then
			local rr = Cfg.rare(m.rare)
			if rr then
				task.delay(0.6, function()
					popText(rr.n .. "ボーナス！ コイン ×" .. rr.mul, YEL, "fxSpark")
				end)
			end
		end
	end)
end)

-- ===== 作者だけ：レア演出テスト（オンにすると 月→炎→雷→虹 の順に 毎回出る）=====
task.spawn(function()
	local b = Instance.new("TextButton")
	b.Name = "SF_RareT"
	b.Size = UDim2.fromOffset(150, 30)
	b.Position = UDim2.new(0, 4, 1, 44)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 15
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.4
	b.Visible = false
	b.Parent = info
	round(b, 10)
	stroke(b, 2)
	local function draw()
		local on = me:GetAttribute("RareTest") == true
		b.Visible = me:GetAttribute("Dev") == true
		local rr = Cfg.rare(tostring(me:GetAttribute("Rare") or ""))
		b.Text = if on then "レアテスト ON" .. (if rr then "（つぎ " .. rr.n .. "）" else "") else "レアテスト OFF"
		b.TextScaled = on
		b.BackgroundColor3 = if on then Color3.fromRGB(150, 70, 200) else Color3.fromRGB(120, 120, 130)
	end
	me:GetAttributeChangedSignal("Dev"):Connect(draw)
	me:GetAttributeChangedSignal("RareTest"):Connect(draw)
	me:GetAttributeChangedSignal("Rare"):Connect(draw)
	draw()
	b.Activated:Connect(function()
		sfx("sfx_tap")
		ev:FireServer({ t = "rareT" })
	end)
end)

-- ===== トレード：ほかの人に 近づいて「トレード」→ 寿司どうしを 交換 =====
task.spawn(function()
	local GRAY = Color3.fromRGB(140, 140, 150)
	local DARK = Color3.fromRGB(80, 45, 20)
	local SLOT = 64
	-- ほかの人の 体に「トレード」ボタン（近づくと出る）
	local prompts: { [Player]: ProximityPrompt } = {}
	local function addPrompt(pl: Player)
		if pl == me then
			return
		end
		local function onChar(ch: Model)
			local hrp = ch:WaitForChild("HumanoidRootPart", 10)
			if not hrp then
				return
			end
			local old = prompts[pl]
			if old then
				old:Destroy()
			end
			local pp = Instance.new("ProximityPrompt")
			pp.Name = "TradePrompt"
			pp.ActionText = "トレード"
			pp.ObjectText = pl.DisplayName
			pp.KeyboardKeyCode = Enum.KeyCode.T
			pp.HoldDuration = 0.25
			pp.MaxActivationDistance = 12
			pp.RequiresLineOfSight = false
			pp.Parent = hrp
			pp.Triggered:Connect(function()
				ev:FireServer({ t = "trReq", u = pl.UserId })
			end)
			prompts[pl] = pp
		end
		if pl.Character then
			task.spawn(onChar, pl.Character)
		end
		pl.CharacterAdded:Connect(onChar)
	end
	for _, pl in Players:GetPlayers() do
		addPrompt(pl)
	end
	Players.PlayerAdded:Connect(addPrompt)
	Players.PlayerRemoving:Connect(function(pl)
		prompts[pl] = nil
	end)

	-- 申しこまれた ときの 小さな窓
	local ask = Instance.new("Frame")
	ask.AnchorPoint = Vector2.new(0.5, 0)
	ask.Position = UDim2.new(0.5, 0, 0, 70)
	ask.Size = UDim2.fromOffset(420, 120)
	ask.BackgroundColor3 = NAVY
	ask.Visible = false
	ask.ZIndex = 60
	ask.Parent = ui
	round(ask, 14)
	stroke(ask, 3)
	local askL = txt(ask, UDim2.new(1, -20, 0, 50), UDim2.fromOffset(10, 6), 22, CREAM)
	askL.ZIndex = 61
	askL.TextWrapped = true
	local yesB = btn(ask, "うける", UDim2.fromOffset(150, 46), UDim2.new(0.5, -160, 1, -56), GREEN)
	local noB = btn(ask, "ことわる", UDim2.fromOffset(150, 46), UDim2.new(0.5, 10, 1, -56), RED)
	yesB.ZIndex, noB.ZIndex = 61, 61
	local askU = 0
	local askTok = 0
	local function answer(ok: boolean)
		if askU ~= 0 then
			ev:FireServer({ t = "trAns", u = askU, ok = ok })
		end
		askU = 0
		ask.Visible = false
	end
	yesB.Activated:Connect(function()
		sfx("sfx_tap")
		answer(true)
	end)
	noB.Activated:Connect(function()
		sfx("sfx_tap")
		answer(false)
	end)

	-- トレードの窓
	local win, closeX = panel(720, 450, "トレード", 50)
	local function box(x: number, label: string): (Frame, TextLabel, TextLabel)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = CREAM
		f.BackgroundTransparency = 0.15
		f.Position = UDim2.fromOffset(x, 56)
		f.Size = UDim2.fromOffset(330, 190)
		f.ZIndex = 51
		f.Parent = win
		round(f, 12)
		local l = txt(f, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, 4), 18, DARK)
		l.Text = label
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextStrokeTransparency = 1
		l.ZIndex = 52
		local okL = txt(f, UDim2.fromOffset(110, 26), UDim2.new(1, -8, 0, 4), 18, GRAY, Vector2.new(1, 0))
		okL.TextXAlignment = Enum.TextXAlignment.Right
		okL.TextStrokeTransparency = 1
		okL.ZIndex = 52
		local g = Instance.new("Frame")
		g.Name = "G"
		g.BackgroundTransparency = 1
		g.Position = UDim2.fromOffset(8, 34)
		g.Size = UDim2.new(1, -16, 1, -62)
		g.ZIndex = 52
		g.Parent = f
		-- 出している寿司の 合計の かせぎ（くらべやすいように）
		local sum = txt(f, UDim2.new(1, -16, 0, 22), UDim2.new(0, 8, 1, -26), 17, Color3.fromRGB(40, 110, 40))
		sum.Name = "Sum"
		sum.TextXAlignment = Enum.TextXAlignment.Left
		sum.TextStrokeTransparency = 1
		sum.ZIndex = 52
		local gl = Instance.new("UIGridLayout")
		gl.CellSize = UDim2.fromOffset(SLOT + 8, SLOT + 8)
		gl.CellPadding = UDim2.fromOffset(6, 6)
		gl.SortOrder = Enum.SortOrder.LayoutOrder
		gl.Parent = g
		return f, l, okL
	end
	local meF, _, meOk = box(20, "あなたが 出す")
	local themF, themL, themOk = box(370, "あいてが 出す")
	local bagL = txt(win, UDim2.new(1, -40, 0, 22), UDim2.fromOffset(20, 252), 17, CREAM)
	bagL.Text = "かばん（タップで 出す／出したものを タップで もどす）"
	bagL.TextXAlignment = Enum.TextXAlignment.Left
	bagL.ZIndex = 51
	local bagS = Instance.new("ScrollingFrame")
	bagS.BackgroundTransparency = 1
	bagS.BorderSizePixel = 0
	bagS.Position = UDim2.fromOffset(20, 276)
	bagS.Size = UDim2.new(1, -40, 0, SLOT + 18)
	bagS.ScrollingDirection = Enum.ScrollingDirection.X
	bagS.AutomaticCanvasSize = Enum.AutomaticSize.X
	bagS.CanvasSize = UDim2.new()
	bagS.ScrollBarThickness = 6
	bagS.ZIndex = 51
	bagS.Parent = win
	local bl = Instance.new("UIListLayout")
	bl.FillDirection = Enum.FillDirection.Horizontal
	bl.Padding = UDim.new(0, 6)
	bl.SortOrder = Enum.SortOrder.LayoutOrder
	bl.Parent = bagS
	local okB, okBL = btn(win, "OK", UDim2.fromOffset(200, 52), UDim2.new(0.5, -210, 1, -66), GREEN)
	local quitB = btn(win, "やめる", UDim2.fromOffset(200, 52), UDim2.new(0.5, 10, 1, -66), RED)
	okB.ZIndex, quitB.ZIndex = 52, 52
	local cdL = txt(win, UDim2.fromOffset(300, 30), UDim2.new(0.5, 0, 1, -100), 22, YEL, Vector2.new(0.5, 0))
	cdL.ZIndex = 52

	local cur = { me = {} :: { [string]: number }, them = {} :: { [string]: number }, okMe = false, okThem = false }
	local open = false
	local function cell(parent: Instance, k: string, n: number, order: number, onTap: (() -> ())?)
		local _, tier = Cfg.parseKey(k)
		local b = Instance.new("TextButton")
		b.Text = ""
		b.AutoButtonColor = onTap ~= nil
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(SLOT + 8, SLOT + 8)
		b.BackgroundColor3 = Color3.fromRGB(255, 246, 225)
		b.ZIndex = 53
		b.Parent = parent
		round(b, 10)
		stroke(b, 3, if tier > 0 then Cfg.TIER_COL[tier + 1] else Color3.fromRGB(60, 36, 18))
		local vp = sushiVP(b, k, SLOT, UDim2.fromOffset(4, 2), true)
		vp.ZIndex = 54
		Cfg.cellInfo(b, k, SLOT + 8, 54, mulN)
		local c = txt(b, UDim2.fromOffset(44, 18), UDim2.new(1, -3, 1, -16), 15, Color3.new(1, 1, 1), Vector2.new(1, 1))
		c.Text = "×" .. n
		c.TextXAlignment = Enum.TextXAlignment.Right
		c.TextStrokeTransparency = 0
		c.ZIndex = 55
		if onTap then
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.6)
				onTap()
			end)
		end
	end
	local function sorted(t: { [string]: number }): { string }
		local l = {}
		for k in t do
			table.insert(l, k)
		end
		table.sort(l, function(a, b)
			local ia, ib = Cfg.incOf(a), Cfg.incOf(b)
			if ia ~= ib then
				return ia > ib
			end
			return a < b
		end)
		return l
	end
	local function avail(): { [string]: number }
		local placed: { [string]: number } = {}
		local geta = tostring(me:GetAttribute("Geta") or "")
		for _, k in (if geta == "" then {} else string.split(geta, ",")) do
			if k ~= "" then
				placed[k] = (placed[k] or 0) + 1
			end
		end
		local hk = tostring(me:GetAttribute("Hold") or "")
		for _, k in string.split(tostring(me:GetAttribute("Shelf") or ""), ",") do
			if k ~= "" then
				placed[k] = (placed[k] or 0) + 1
			end
		end
		local out: { [string]: number } = {}
		for k, n in (prof and prof.inv or {}) do
			local left = n - (placed[k] or 0) - (if hk == k then 1 else 0)
			if left > 0 and Cfg.parseKey(k) then
				out[k] = left
			end
		end
		return out
	end
	local function draw()
		for _, f in { meF:FindFirstChild("G"), themF:FindFirstChild("G"), bagS } do
			for _, c in (f :: Instance):GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
		end
		for i, k in sorted(cur.me) do
			cell(meF:FindFirstChild("G") :: Frame, k, cur.me[k], i, function()
				ev:FireServer({ t = "trSet", k = k, n = cur.me[k] - 1 })
			end)
		end
		for i, k in sorted(cur.them) do
			cell(themF:FindFirstChild("G") :: Frame, k, cur.them[k], i, nil)
		end
		-- 合計：寿司は 毎秒の かせぎ（あなたの店に置いたとき）、サイドは +%
		for _, side in { { f = meF, t = cur.me }, { f = themF, t = cur.them } } do
			local inc, pct = 0, 0
			for k, n in side.t do
				if Cfg.isSide(k) then
					pct += Cfg.sidePct(k) * n
				else
					inc += Cfg.incOf(k) * n
				end
			end
			local sl = side.f:FindFirstChild("Sum") :: TextLabel?
			if sl then
				local s = "合計 +" .. Cfg.fmt(inc * mulN) .. " / 秒"
				if pct > 0 then
					s ..= "　サイド +" .. (math.floor(pct * 10 + 0.5) / 10) .. "%"
				end
				sl.Text = s
			end
		end
		local av = avail()
		local any = false
		for i, k in sorted(av) do
			local left = av[k] - (cur.me[k] or 0)
			if left > 0 then
				any = true
				cell(bagS, k, left, i, function()
					ev:FireServer({ t = "trSet", k = k, n = (cur.me[k] or 0) + 1 })
				end)
			end
		end
		bagL.Text = if any then "かばん（タップで 出す／出したものを タップで もどす）" else "かばん：出せる寿司が ありません（下駄に置いた寿司は 出せません）"
		meOk.Text = if cur.okMe then "OK!" else "まだ"
		meOk.TextColor3 = if cur.okMe then Color3.fromRGB(40, 150, 60) else GRAY
		themOk.Text = if cur.okThem then "OK!" else "まだ"
		themOk.TextColor3 = if cur.okThem then Color3.fromRGB(40, 150, 60) else GRAY
		okBL.Text = if cur.okMe then "OK を とりけす" else "OK"
		okB.BackgroundColor3 = if cur.okMe then GRAY else GREEN
	end
	okB.Activated:Connect(function()
		sfx("sfx_tap")
		ev:FireServer({ t = "trOk", ok = not cur.okMe })
	end)
	local function quit()
		if open then
			ev:FireServer({ t = "trEnd" })
		end
		open = false
		win.Visible = false
	end
	quitB.Activated:Connect(function()
		sfx("sfx_tap")
		quit()
	end)
	closeX.Activated:Connect(quit)
	local cdTok = 0
	ev.OnClientEvent:Connect(function(m: any)
		if type(m) ~= "table" then
			return
		end
		if m.t == "trAsk" then
			askU = m.u
			askL.Text = tostring(m.n) .. " さんから トレードの 申しこみ！"
			ask.Visible = true
			sfx("sfx_gold", 0.5)
			askTok += 1
			local my = askTok
			task.delay(20, function()
				if askTok == my and ask.Visible then
					answer(false)
				end
			end)
		elseif m.t == "trSent" then
			popText(tostring(m.n) .. " さんに 申しこんだよ", CREAM)
		elseif m.t == "trOpen" then
			open = true
			cur = { me = {}, them = {}, okMe = false, okThem = false }
			local tl = win:FindFirstChild("Title") :: TextLabel?
			if tl then
				tl.Text = tostring(m.n) .. " さんと トレード"
			end
			themL.Text = tostring(m.n) .. " さんが 出す"
			cdL.Text = ""
			win.Visible = true
			draw()
		elseif m.t == "trUpd" then
			cur = { me = m.me or {}, them = m.them or {}, okMe = m.okMe == true, okThem = m.okThem == true }
			cdTok += 1
			if type(m.cd) == "number" then
				local my = cdTok
				task.spawn(function()
					for i = m.cd, 1, -1 do
						if cdTok ~= my then
							return
						end
						cdL.Text = "ふたりとも OK！ " .. i .. " びょうで 交換…"
						sfx("sfx_count", 0.5)
						task.wait(1)
					end
				end)
			else
				cdL.Text = ""
			end
			draw()
		elseif m.t == "trClose" then
			open = false
			win.Visible = false
			ask.Visible = false
			popText(tostring(m.why or "トレードを やめました"), CREAM)
		elseif m.t == "trDone" then
			open = false
			win.Visible = false
			cdTok += 1
			sfx("sfx_tierup", 0.8)
			local n = 0
			for _, c in (m.got or {}) do
				n += c
			end
			popText("トレード成立！ " .. tostring(m.n) .. " さんから 寿司を " .. n .. " こ もらった", YEL, "fxSpark")
		end
	end)
	-- 投げているあいだは 「トレード」ボタンを 出さない
	local lastBag = ""
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local on = mode == "idle" and not open
		for _, pp in prompts do
			pp.Enabled = on
		end
		if open then
			-- かばんの中身が かわったら かきなおす
			local av = avail()
			local parts = {}
			for _, k in sorted(av) do
				table.insert(parts, k .. "=" .. av[k])
			end
			local sg = table.concat(parts, ",")
			if sg ~= lastBag then
				lastBag = sg
				draw()
			end
		end
	end)
end)

-- ===== 展示台：どの店も 入口で「いちばん かせぐ 寿司」を くるくる 見せる =====
task.spawn(function()
	local folder = Instance.new("Folder")
	folder.Name = "SF_Stand"
	folder.Parent = workspace
	local cur: { [number]: { key: string, m: Model?, bb: BillboardGui?, spot: BasePart? } } = {}
	local function best(owner: Player?): string?
		if not owner then
			return nil
		end
		local bk, bv = nil :: string?, -1
		for _, k in string.split(tostring(owner:GetAttribute("Geta") or ""), ",") do
			if k ~= "" then
				local v = Cfg.incOf(k)
				if v > bv then
					bk, bv = k, v
				end
			end
		end
		return bk
	end
	local function show(pi: number, f: Instance, owner: Player?)
		local k = best(owner)
		local key = (if owner then owner.UserId else 0) .. "|" .. (k or "")
		local c = cur[pi]
		if c and c.key == key then
			return
		end
		if c then
			if c.m then
				c.m:Destroy()
			end
			if c.bb then
				c.bb:Destroy()
			end
		end
		local st = f:FindFirstChild("Stand")
		local spot = st and st:FindFirstChild("Spot") :: BasePart?
		local beam = st and st:FindFirstChild("Beam") :: BasePart?
		if beam then
			beam.LocalTransparencyModifier = 1
		end
		local e = { key = key, m = nil :: Model?, bb = nil :: BillboardGui?, spot = spot }
		cur[pi] = e
		if not spot then
			return
		end
		-- 字は スタッドの 大きさで（遠くても 近くても つぶれない）
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(16, 0, 5.4, 0)
		bb.StudsOffset = Vector3.new(0, 11, 0)
		bb.MaxDistance = 260
		bb.LightInfluence = 0
		bb.Adornee = spot
		bb.Parent = folder
		local function line(y0: number, h: number, col: Color3): TextLabel
			local t = txt(bb, UDim2.fromScale(1, h), UDim2.fromScale(0, y0), 20, col)
			t.TextScaled = true
			t.TextStrokeTransparency = 0
			return t
		end
		e.bb = bb
		local id, tier, size, mut = nil :: string?, 0, 2, false
		if k then
			id, tier, size, mut = Cfg.parseKey(k)
		end
		if not id or not k then
			line(0.6, 0.3, Color3.new(1, 1, 1)).Text = if owner then "下駄に 寿司を おくと ここに かざられるよ" else "展示台"
			return
		end
		line(0, 0.24, Color3.new(1, 1, 1)).Text = "この店のイチオシ"
		line(0.26, 0.42, YEL).Text = "★ " .. Cfg.netaName(k)
		line(0.7, 0.3, Color3.new(1, 1, 1)).Text = Cfg.valText(k)
		-- 光の 柱：ランクが 高いほど こく
		if beam then
			beam.Color = Cfg.TIER_COL[tier + 1] or Color3.new(1, 1, 1)
			beam.LocalTransparencyModifier = ({ 0.5, 0.3, 0.15, 0 })[tier + 1] or 0.4
		end
		local sm = makeSushi(true, id, false)
		for _, d in sm:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = if d:GetAttribute("Hid") then 1 else 0
				d.CanQuery = false
			elseif d:IsA("ImageLabel") then
				d.ImageTransparency = 0
			end
		end
		placeSushi(sm, 0, 0, 0)
		sm:ScaleTo((({ 0.8, 1, 1.25, 1.6 })[size] or 1) * 2.4)
		glowUp(sm, tier, nil, mut)
		setFace(sm, 1)
		sm.Parent = folder
		e.m = sm
	end
	local acc, rot = 1, 0
	RunService.Heartbeat:Connect(function(dt)
		rot += dt * 0.8
		for _, e in cur do
			if e.m and e.spot then
				local s0 = e.m:GetScale()
				e.m:PivotTo(CFrame.new(e.spot.Position + Vector3.new(0, 0.9 * s0 + math.sin(rot * 2) * 0.15, 0)) * CFrame.Angles(0, rot, 0))
			end
		end
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		if not pf then
			return
		end
		for pi = 1, #Cfg.PLOTS do
			local f = pf:FindFirstChild("p" .. pi)
			if f then
				local uid = f:GetAttribute("Owner")
				local owner = if type(uid) == "number" and uid ~= 0 then Players:GetPlayerByUserId(uid) else nil
				show(pi, f, owner)
			end
		end
	end)
end)

-- ===== サイド棚：店の奥の棚に サイドメニューを 5 つ ならべる（店のかせぎ +%）=====
task.spawn(function()
	local GRAY = Color3.fromRGB(140, 140, 150)
	local DARK = Color3.fromRGB(80, 45, 20)
	-- 3D：どの店の棚にも ならべて 見せる
	local folder = Instance.new("Folder")
	folder.Name = "SF_Shelf"
	folder.Parent = workspace
	local shownS: { [number]: { key: string, ms: { Model } } } = {}
	local function renderShelf(pi: number, f: Instance, owner: Player?)
		local sh = if owner then tostring(owner:GetAttribute("Shelf") or "") else ""
		local shN = if owner then (tonumber(owner:GetAttribute("ShelfN")) or Cfg.SHELF_START) else Cfg.SHELF_START
		local key = (if owner then owner.UserId else 0) .. "|" .. sh .. "|" .. shN
		local cur = shownS[pi]
		if cur and cur.key == key then
			return
		end
		if cur then
			for _, x in cur.ms do
				x:Destroy()
			end
		end
		local ms: { Model } = {}
		shownS[pi] = { key = key, ms = ms }
		local shf = f:FindFirstChild("Shelf")
		local back = Cfg.PLOT_BACK[pi] or Vector3.new(0, 0, 1)
		-- まだ ふやしていない 棚の おぼんは 出さない
		for n = 1, Cfg.SHELF_MAX do
			local tr = shf and shf:FindFirstChild("t" .. n) :: BasePart?
			if tr then
				tr.LocalTransparencyModifier = if n <= shN then 0 else 1
			end
		end
		for i, k in (if sh == "" then {} else string.split(sh, ",")) do
			local spot = shf and shf:FindFirstChild("s" .. i) :: BasePart?
			local id, tier, size, mut = Cfg.parseKey(k)
			if spot and id then
				local zs = ({ 0.8, 1, 1.45, 2.4 })[size] or 1
				local sm = makeSushi(true, id, false)
				for _, d in sm:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = if d:GetAttribute("Hid") then 1 else 0
						d.CanQuery = false
					elseif d:IsA("ImageLabel") then
						d.ImageTransparency = 0
					end
				end
				placeSushi(sm, 0, 0, 0)
				sm:ScaleTo(0.9 * zs)
				glowUp(sm, tier, nil, mut)
				local p = spot.Position + Vector3.new(0, 1.0 * zs, 0)
				sm:PivotTo(CFrame.lookAt(p, p + back))
				setFace(sm, 1)
				sm.Parent = folder
				table.insert(ms, sm)
			end
		end
	end
	local acc = 1
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		if not pf then
			return
		end
		for pi = 1, #Cfg.PLOTS do
			local f = pf:FindFirstChild("p" .. pi)
			if f then
				local uid = f:GetAttribute("Owner")
				local owner = if type(uid) == "number" and uid ~= 0 then Players:GetPlayerByUserId(uid) else nil
				renderShelf(pi, f, owner)
			end
		end
	end)

	-- 窓
	local win = panel(640, 430, "サイド棚", 40)
	local sumL = txt(win, UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, 48), 20, YEL)
	sumL.RichText = true
	sumL.ZIndex = 41
	local slotsF = Instance.new("Frame")
	slotsF.BackgroundTransparency = 1
	slotsF.Position = UDim2.fromOffset(20, 80)
	slotsF.Size = UDim2.new(1, -40, 0, 110)
	slotsF.ZIndex = 41
	slotsF.Parent = win
	local sl = Instance.new("UIListLayout")
	sl.FillDirection = Enum.FillDirection.Horizontal
	sl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	sl.Padding = UDim.new(0, 10)
	sl.SortOrder = Enum.SortOrder.LayoutOrder
	sl.Parent = slotsF
	local hint = txt(win, UDim2.new(1, -40, 0, 22), UDim2.fromOffset(20, 196), 16, CREAM)
	hint.ZIndex = 41
	local listS = Instance.new("ScrollingFrame")
	listS.BackgroundColor3 = CREAM
	listS.BackgroundTransparency = 0.2
	listS.BorderSizePixel = 0
	listS.Position = UDim2.fromOffset(20, 224)
	listS.Size = UDim2.new(1, -40, 0, 140)
	listS.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listS.CanvasSize = UDim2.new()
	listS.ScrollBarThickness = 8
	listS.ZIndex = 41
	listS.Parent = win
	round(listS, 12)
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(188, 62)
	gl.CellPadding = UDim2.fromOffset(8, 8)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = listS
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingTop = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = listS
	local offB = btn(win, "はずす", UDim2.fromOffset(160, 44), UDim2.new(0.5, -175, 1, -54), RED, Vector2.new(0.5, 0))
	offB.ZIndex = 42
	local autoS = btn(win, "つよい順に ならべる", UDim2.fromOffset(300, 44), UDim2.new(0.5, 70, 1, -54), GREEN, Vector2.new(0.5, 0))
	autoS.ZIndex = 42
	autoS.Activated:Connect(function()
		sfx("sfx_coin", 0.5)
		ev:FireServer({ t = "shelfAuto" })
	end)
	local sel = 1
	local function shN(): number
		return tonumber(me:GetAttribute("ShelfN")) or Cfg.SHELF_START
	end
	local function shelf(): { string }
		local t = string.split(tostring(me:GetAttribute("Shelf") or ""), ",")
		local r = {}
		for i = 1, shN() do
			r[i] = t[i] or ""
		end
		return r
	end
	local function draw()
		for _, f in { slotsF, listS } do
			for _, c in f:GetChildren() do
				if c:IsA("GuiObject") then
					c:Destroy()
				end
			end
		end
		local sh = shelf()
		local pct, tei, tp = Cfg.shelfPct(sh)
		local N = #sh
		local nextT = if N > Cfg.SHELF_START then "（ちがう品 5 種で +20%・" .. N .. " 種で +" .. (Cfg.TEI_PCT[N] or 0) .. "%）" else "（5 つとも ちがう品で 定食ボーナス +20%）"
		sumL.Text = "店のかせぎ <font color=\"#8CFF6E\">+" .. pct .. "%</font>" .. (if tei then "　<font color=\"#FF9BD2\">定食ボーナス +" .. tp .. "%こみ！</font>" else "　" .. nextT)
		local used: { [string]: number } = {}
		local bw = math.min(100, math.floor((600 - (N - 1) * 10) / N))
		for i = 1, N do
			local k = sh[i]
			if k ~= "" then
				used[k] = (used[k] or 0) + 1
			end
			local b = Instance.new("TextButton")
			b.Text = ""
			b.LayoutOrder = i
			b.Size = UDim2.fromOffset(bw, 110)
			b.BackgroundColor3 = if i == sel then Color3.fromRGB(255, 225, 120) else CREAM
			b.ZIndex = 42
			b.Parent = slotsF
			round(b, 12)
			local _, tier = Cfg.parseKey(k)
			stroke(b, if i == sel then 4 else 3, if k ~= "" and tier > 0 then Cfg.TIER_COL[tier + 1] else DARK)
			if k ~= "" then
				local vs = math.min(80, bw - 6)
				local vp = sushiVP(b, k, vs, UDim2.fromOffset(math.floor((bw - vs) / 2), 2), true)
				vp.ZIndex = 43
				local l = txt(b, UDim2.new(1, -4, 0, 22), UDim2.new(0, 2, 1, -24), 15, Color3.fromRGB(40, 150, 60))
				l.Text = "+" .. Cfg.sidePct(k) .. "%"
				l.TextStrokeTransparency = 1
				l.ZIndex = 43
			else
				local l = txt(b, UDim2.fromScale(1, 1), UDim2.new(), 30, GRAY)
				l.Text = "+"
				l.TextStrokeTransparency = 1
				l.ZIndex = 43
			end
			b.Activated:Connect(function()
				sfx("sfx_tap", 0.6)
				sel = i
				draw()
			end)
		end
		-- 持っている サイド（棚に のせていない分）
		local keys: { string } = {}
		local left: { [string]: number } = {}
		for k, n in (prof and prof.inv or {}) do
			if type(n) == "number" and Cfg.isSide(k) then
				local l = n - (used[k] or 0)
				if l > 0 then
					left[k] = l
					table.insert(keys, k)
				end
			end
		end
		table.sort(keys, function(a, b)
			local x, y = Cfg.sidePct(a), Cfg.sidePct(b)
			if x ~= y then
				return x > y
			end
			return a < b
		end)
		hint.Text = if #keys > 0 then sel .. " ばんの 棚に のせる品を えらんでね" else "サイドメニューは お客さんの お礼で ときどき もらえるよ"
		for i, k in keys do
			local c = Instance.new("TextButton")
			c.Text = ""
			c.LayoutOrder = i
			c.BackgroundColor3 = Color3.fromRGB(255, 250, 238)
			c.ZIndex = 42
			c.Parent = listS
			round(c, 10)
			local vp = sushiVP(c, k, 56, UDim2.fromOffset(3, 3), true)
			vp.ZIndex = 43
			local nm = txt(c, UDim2.new(1, -66, 0, 24), UDim2.fromOffset(62, 6), 15, DARK)
			nm.Text = Cfg.netaName(k) .. " ×" .. left[k]
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextScaled = true
			nm.TextStrokeTransparency = 1
			nm.ZIndex = 43
			local pl = txt(c, UDim2.new(1, -66, 0, 22), UDim2.fromOffset(62, 32), 16, Color3.fromRGB(40, 150, 60))
			pl.Text = "+" .. Cfg.sidePct(k) .. "%"
			pl.TextXAlignment = Enum.TextXAlignment.Left
			pl.TextStrokeTransparency = 1
			pl.ZIndex = 43
			c.Activated:Connect(function()
				sfx("sfx_tap")
				ev:FireServer({ t = "shelf", i = sel, k = k })
				-- つぎの 空いている棚へ
				local s2 = shelf()
				local n2 = #s2
				for j = 1, n2 do
					local jj = ((sel + j - 1) % n2) + 1
					if s2[jj] == "" and jj ~= sel then
						sel = jj
						break
					end
				end
			end)
		end
	end
	offB.Activated:Connect(function()
		sfx("sfx_tap")
		ev:FireServer({ t = "shelf", i = sel, k = "" })
	end)
	function Cine.openShelf()
		if mode ~= "idle" then
			return
		end
		-- サイドを持っていて 棚に空きがあれば そのまま置く
		local hk = tostring(me:GetAttribute("Hold") or "")
		if Cfg.isSide(hk) and table.find(shelf(), "") then
			ev:FireServer({ t = "shelfPut" })
			return
		end
		sfx("sfx_open")
		local sh = shelf()
		sel = 1
		for i = 1, #sh do
			if sh[i] == "" then
				sel = i
				break
			end
		end
		win.Visible = true
		draw()
	end
	for _, a in { "Shelf", "ShelfN" } do
		me:GetAttributeChangedSignal(a):Connect(function()
			if win.Visible then
				draw()
			end
		end)
	end
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
		if pr.Name ~= "ShelfPrompt" then
			return
		end
		-- 自分の店の棚だけ
		local f = pr.Parent and pr.Parent.Parent and pr.Parent.Parent.Parent
		if f and f:GetAttribute("Owner") == me.UserId then
			Cine.openShelf()
		else
			popText("自分の店の 棚だけ さわれるよ", CREAM)
		end
	end)
	-- ほかの人の店の 棚では ボタンを出さない
	local acc2 = 0
	RunService.Heartbeat:Connect(function(dt)
		acc2 += dt
		if acc2 < 1 then
			return
		end
		acc2 = 0
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		if not pf then
			return
		end
		for _, f in pf:GetChildren() do
			local shf = f:FindFirstChild("Shelf")
			local ctr = shf and shf:FindFirstChild("Counter")
			local pp = ctr and ctr:FindFirstChild("ShelfPrompt") :: ProximityPrompt?
			if pp then
				pp.Enabled = f:GetAttribute("Owner") == me.UserId and mode == "idle"
			end
		end
	end)
end)

-- ===== タイムの 切りかわり：大きく 名前を出す ＋ 追い風・大漁・満月の 見た目 =====
task.spawn(function()
	local bn = Instance.new("Frame")
	bn.AnchorPoint = Vector2.new(0.5, 0.5)
	bn.Position = UDim2.fromScale(0.5, 0.3)
	bn.Size = UDim2.fromOffset(560, 110)
	bn.BackgroundColor3 = Color3.fromRGB(40, 26, 16)
	bn.BackgroundTransparency = 0.2
	bn.Visible = false
	bn.ZIndex = 60
	bn.Parent = ui
	round(bn, 18)
	stroke(bn, 4)
	local t1 = txt(bn, UDim2.new(1, 0, 0, 60), UDim2.fromOffset(0, 8), 44, YEL)
	t1.ZIndex = 61
	local t2 = txt(bn, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 70), 22, Color3.new(1, 1, 1))
	t2.ZIndex = 61
	local us = Instance.new("UIScale")
	us.Parent = bn
	local seq = 0
	Cine.evBanner = function(e: any)
		seq += 1
		local my = seq
		t1.Text = e.n .. " スタート！"
		t1.TextColor3 = e.col
		t2.Text = e.d .. "（10 分間）"
		bn.Visible = mode == "idle"
		us.Scale = 0.6
		TS:Create(us, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		sfx("sfx_glow", 0.9)
		task.delay(3.5, function()
			if seq == my then
				bn.Visible = false
			end
		end)
	end
	-- カメラの まわりに 出す つぶ（風の すじ・あわ）
	local holder = Instance.new("Part")
	holder.Name = "SF_EvFx"
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(60, 20, 60)
	holder.Parent = workspace
	local wind = Instance.new("ParticleEmitter")
	wind.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	wind.Color = ColorSequence.new(Color3.fromRGB(235, 250, 255))
	wind.LightEmission = 0.4
	wind.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	wind.Size = NumberSequence.new(0.25)
	wind.Squash = NumberSequence.new(-3) -- 横に のびた すじ
	wind.Lifetime = NumberRange.new(0.8, 1.4)
	wind.Speed = NumberRange.new(45, 70)
	wind.EmissionDirection = Enum.NormalId.Right
	wind.SpreadAngle = Vector2.new(3, 3)
	wind.Orientation = Enum.ParticleOrientation.VelocityParallel
	wind.Rate = 0
	wind.Parent = holder
	local bub = Instance.new("ParticleEmitter")
	bub.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bub.Color = ColorSequence.new(Color3.fromRGB(150, 210, 255))
	bub.LightEmission = 0.3
	bub.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 1) })
	bub.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.6) })
	bub.Lifetime = NumberRange.new(2, 3.5)
	bub.Speed = NumberRange.new(2, 4)
	bub.EmissionDirection = Enum.NormalId.Top
	bub.SpreadAngle = Vector2.new(20, 20)
	bub.Rate = 0
	bub.Parent = holder
	-- クリスマスタイム：雪（ゆっくり ふわふわ 落ちる）
	local snow = Instance.new("ParticleEmitter")
	snow.Name = "Snow"
	snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
	snow.LightEmission = 0.5
	snow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	snow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.25) })
	snow.Lifetime = NumberRange.new(5, 8)
	snow.Speed = NumberRange.new(1, 3)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(25, 25)
	snow.Acceleration = Vector3.new(0.6, -2.2, 0)
	snow.RotSpeed = NumberRange.new(-60, 60)
	snow.Rate = 0
	snow.Parent = holder
	-- 追い風：空を 速く 流れる 大きな 雲／大漁：空を 泳ぐ 魚の むれ
	local bgF = Instance.new("Folder")
	bgF.Name = "SF_EvBg"
	bgF.Parent = workspace
	local function bp(sz: Vector3, col: Color3, shape: Enum.PartType?): Part
		local q = Instance.new("Part")
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
		q.Size = sz
		q.Color = col
		q.Material = Enum.Material.SmoothPlastic
		if shape == Enum.PartType.Ball then
			-- たまご形（大きさの ちがう たま）
			local mh = Instance.new("SpecialMesh")
			mh.MeshType = Enum.MeshType.Sphere
			mh.Parent = q
		end
		q.Parent = bgF
		return q
	end
	type Cl = { parts: { { p: BasePart, off: Vector3 } }, x: number, y: number, z: number, v: number }
	local clouds: { Cl } = {}
	for i = 1, 14 do
		local c: Cl = { parts = {}, x = -260 + i * 30, y = 55 + (i * 37 % 40), z = -170 + (i * 53 % 340), v = 30 + (i * 7 % 20) }
		for j = 1, 4 do
			local r = 14 + ((i + j) * 5 % 12)
			local q = bp(Vector3.new(r * 1.6, r, r * 1.2), Color3.new(1, 1, 1), Enum.PartType.Ball)
			q.Transparency = 1
			table.insert(c.parts, { p = q, off = Vector3.new((j - 2.5) * 12, (j % 2) * 4, (j % 3) * 5) })
		end
		table.insert(clouds, c)
	end
	type Fish = { body: BasePart, tail: BasePart, r: number, y: number, ph: number, sp: number, cx: number, cz: number }
	local fish: { Fish } = {}
	local FC = { Color3.fromRGB(70, 130, 220), Color3.fromRGB(230, 90, 80), Color3.fromRGB(240, 180, 60), Color3.fromRGB(200, 210, 230) }
	for i = 1, 36 do
		local col = FC[i % #FC + 1]
		local sz = 3 + (i % 4)
		local body = bp(Vector3.new(sz * 2.2, sz, sz * 0.8), col, Enum.PartType.Ball)
		local tail = bp(Vector3.new(sz * 0.3, sz * 0.9, sz * 0.9), col)
		body.Transparency, tail.Transparency = 1, 1
		local grp = i % 3
		table.insert(fish, { body = body, tail = tail, r = 30 + (i * 13 % 40), y = 28 + (i * 11 % 30), ph = i * 0.7, sp = 0.25 + (i % 5) * 0.04, cx = -100 + grp * 60, cz = (grp - 1) * 40 })
	end
	local cloudA, fishA = 0, 0
	RunService.RenderStepped:Connect(function(dt)
		local ev = Lighting:GetAttribute("Ev")
		local cpos = cam.CFrame.Position
		local near = cpos.X < 200 -- 店の まわりだけ
		cloudA = math.clamp(cloudA + (if ev == "kaze" and near then dt else -dt) * 0.6, 0, 1)
		fishA = math.clamp(fishA + (if ev == "tairyo" and near then dt else -dt) * 0.6, 0, 1)
		if cloudA > 0 then
			for _, c in clouds do
				c.x += c.v * dt
				if c.x > 220 then
					c.x = -300
				end
				for _, q in c.parts do
					q.p.CFrame = CFrame.new(c.x + q.off.X, c.y + q.off.Y, c.z + q.off.Z)
					q.p.Transparency = 1 - cloudA * 0.9
				end
			end
		elseif clouds[1].parts[1].p.Transparency < 1 then
			for _, c in clouds do
				for _, q in c.parts do
					q.p.Transparency = 1
				end
			end
		end
		if fishA > 0 then
			local t = os.clock()
			for _, f in fish do
				local a = t * f.sp + f.ph
				local p = Vector3.new(f.cx + math.cos(a) * f.r, f.y + math.sin(a * 3) * 2, f.cz + math.sin(a) * f.r)
				local fw = Vector3.new(-math.sin(a), 0, math.cos(a))
				local cf = CFrame.lookAt(p, p + fw) * CFrame.Angles(0, math.pi / 2, 0)
				f.body.CFrame = cf
				f.tail.CFrame = cf * CFrame.new(-f.body.Size.X * 0.55, 0, 0) * CFrame.Angles(0, math.sin(t * 8 + f.ph) * 0.5, 0)
				f.body.Transparency = 1 - fishA
				f.tail.Transparency = 1 - fishA
			end
		elseif fish[1].body.Transparency < 1 then
			for _, f in fish do
				f.body.Transparency, f.tail.Transparency = 1, 1
			end
		end
	end)
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		-- ない時は ふつうの 空と 同じ Sky を つくる（月の 大きさを かえるため）
		local nsky = Instance.new("Sky")
		nsky.Parent = Lighting
		sky = nsky
	end
	local moon0 = if sky then sky.MoonAngularSize else 11
	RunService.RenderStepped:Connect(function()
		local ev = Lighting:GetAttribute("Ev")
		local on = mode == "idle" or mode == "aim" or mode == "fly"
		holder.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(-25, -2, 0))
		wind.Rate = if on and ev == "kaze" then 40 else 0
		bub.Rate = if on and ev == "tairyo" then 25 else 0
		snow.Rate = if on and ev == "xmas" then 70 else 0
		if sky then
			local want = if ev == "moon" then 45 else moon0
			if sky.MoonAngularSize ~= want then
				sky.MoonAngularSize = want
			end
		end
	end)
end)

-- ===== レア演出：桜・氷・龍 の 背景 ＋ 投げた 寿司の エフェクト =====
task.spawn(function()
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	local RBW = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 170, 50)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 235, 60)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 230, 110)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(70, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255)),
	})
	local function emit(parent: Instance, col: ColorSequence, rate: number, size: number, life: number, speed: number, tex: string?): ParticleEmitter
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = tex or SPARK
		pe.Color = col
		pe.LightEmission = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime = NumberRange.new(life * 0.6, life)
		pe.Speed = NumberRange.new(speed * 0.5, speed)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rotation = NumberRange.new(0, 360)
		pe.RotSpeed = NumberRange.new(-180, 180)
		pe.Rate = rate
		pe.Parent = parent
		return pe
	end

	-- 背景 3 つ。ctx は 投げるシーンから もらう 道具（返り値は 大きな文字）
	Cine.rareBg = {}
	Cine.rareBg.sakura = function(c: any)
		-- ピンクの 夕空、桜の 木の 列、花びらの うず
		c.sky(16.8, Color3.fromRGB(255, 170, 200), 0.35, Color3.fromRGB(255, 120, 170), 1.5)
		Lighting.OutdoorAmbient = Color3.fromRGB(230, 170, 200)
		c.cc.TintColor = Color3.fromRGB(255, 215, 235)
		c.cc.Saturation = 0.3
		local o = c.o
		for k = -7, 7 do
			local base = o + Vector3.new(k * 16 + math.random(-3, 3), 0, -55 - math.random(0, 25))
			local tr = c.bgPart(Vector3.new(2.2, 12, 2.2), CFrame.new(base + Vector3.new(0, 6, 0)), Color3.fromRGB(110, 70, 50))
			tr.Material = Enum.Material.SmoothPlastic
			for j = 1, 3 do
				local b = c.bgPart(Vector3.new(14, 11, 14) * (0.8 + j * 0.15), CFrame.new(base + Vector3.new(math.random(-4, 4), 12 + j * 2, math.random(-4, 4))), Color3.fromRGB(255, 170 + j * 15, 205), Enum.PartType.Ball)
				b.Material = Enum.Material.SmoothPlastic
			end
		end
		local sun = c.bgPart(Vector3.new(50, 50, 50), CFrame.new(o + Vector3.new(-20, 35, -230)), Color3.fromRGB(255, 200, 220), Enum.PartType.Ball)
		sun.Transparency = 0.2
		-- 花びら：まわりに いっぱい ＋ キャラの まわりで うず
		local area = c.bgPart(Vector3.new(120, 1, 60), CFrame.new(o + Vector3.new(0, 30, -10)), Color3.new(1, 1, 1))
		area.Transparency = 1
		local pe = emit(area, ColorSequence.new(Color3.fromRGB(255, 180, 210)), 160, 0.9, 6, 6)
		pe.Acceleration = Vector3.new(4, -4, 0)
		pe.LightEmission = 0.2
		pe.Squash = NumberSequence.new(0.5)
		local sw = emit(c.hrp, ColorSequence.new(Color3.fromRGB(255, 160, 200)), 90, 0.7, 1.4, 14)
		sw.LightEmission = 0.2
		sw.Acceleration = Vector3.new(0, 10, 0)
		c.aura(Color3.fromRGB(255, 160, 210), 30, 0.5)
		task.delay(0.6, function()
			c.snd("sfx_tierup", 0.9, 1.4)
		end)
		return c.title(c.rr.n, "コイン ×" .. c.rr.mul, Color3.fromRGB(255, 220, 235), Color3.fromRGB(150, 40, 90), false)
	end
	Cine.rareBg.ice = function(c: any)
		-- 吹雪の 銀世界。地面から 氷の 柱が 生える
		c.sky(12, Color3.fromRGB(220, 240, 255), 0.5, Color3.fromRGB(180, 220, 255), 2.5)
		Lighting.OutdoorAmbient = Color3.fromRGB(190, 220, 255)
		c.cc.TintColor = Color3.fromRGB(205, 230, 255)
		c.cc.Brightness = 0.08
		c.cc.Saturation = -0.2
		local o = c.o
		local floor = c.bgPart(Vector3.new(400, 1, 300), CFrame.new(o + Vector3.new(0, -0.4, -150)), Color3.fromRGB(235, 245, 255))
		floor.Material = Enum.Material.SmoothPlastic
		for k = 1, 22 do
			local h = math.random(18, 55)
			local w = math.random(5, 11)
			local at = o + Vector3.new(math.random(-160, 120), 0, -40 - math.random(0, 160))
			local pl = c.bgPart(Vector3.new(w, h, w), CFrame.new(at + Vector3.new(0, -h / 2, 0)) * CFrame.Angles(math.rad(math.random(-12, 12)), math.rad(math.random(0, 90)), math.rad(math.random(-12, 12))), Color3.fromRGB(150, 210, 255))
			pl.Material = Enum.Material.Glass
			pl.Transparency = 0.25
			pl.Reflectance = 0.3
			local up = pl.CFrame + Vector3.new(0, h, 0)
			task.delay(0.2 + k * 0.04, function()
				TS:Create(pl, TweenInfo.new(0.35, Enum.EasingStyle.Back), { CFrame = up }):Play()
			end)
		end
		task.delay(0.25, function()
			c.snd("sfx_bounce", 0.9, 0.7)
		end)
		local area = c.bgPart(Vector3.new(140, 1, 70), CFrame.new(o + Vector3.new(0, 30, -15)), Color3.new(1, 1, 1))
		area.Transparency = 1
		local sn = emit(area, ColorSequence.new(Color3.new(1, 1, 1)), 260, 0.5, 4, 25)
		sn.EmissionDirection = Enum.NormalId.Bottom
		sn.SpreadAngle = Vector2.new(25, 25)
		sn.Acceleration = Vector3.new(20, 0, 0)
		sn.LightEmission = 0.3
		c.aura(Color3.fromRGB(150, 220, 255), 40, 0.45)
		c.shake(0.12)
		return c.title(c.rr.n, "コイン ×" .. c.rr.mul, Color3.fromRGB(225, 245, 255), Color3.fromRGB(20, 70, 140), false)
	end
	Cine.rareBg.dragon = function(c: any)
		-- 黒い 雲と 稲光。金の 龍が 雲の中を 泳ぎ、投げた 寿司と ならんで 飛ぶ
		c.sky(19, Color3.fromRGB(60, 50, 70), 0.5, Color3.fromRGB(40, 30, 50), 2.5)
		Lighting.Brightness = 0.8
		Lighting.OutdoorAmbient = Color3.fromRGB(130, 110, 120)
		c.cc.TintColor = Color3.fromRGB(255, 225, 190)
		c.cc.Contrast = 0.2
		local o = c.o
		for _ = 1, 16 do
			local cl = c.bgPart(Vector3.new(math.random(40, 90), math.random(10, 20), math.random(20, 40)), CFrame.new(o + Vector3.new(math.random(-200, 140), math.random(30, 70), -150 + math.random(-40, 30))), Color3.fromRGB(55, 45, 65))
			cl.Material = Enum.Material.SmoothPlastic
		end
		-- 龍：金の からだ（たま の つらなり）＋ あたま
		local N = 26
		local segs: { BasePart } = {}
		for i = 1, N do
			local sz = 7 - i * 0.18
			local sg = c.bgPart(Vector3.new(sz, sz, sz), CFrame.new(o), if i % 2 == 0 then Color3.fromRGB(255, 200, 60) else Color3.fromRGB(240, 170, 40), Enum.PartType.Ball)
			sg.Material = Enum.Material.Foil
			sg.Reflectance = 0.2
			table.insert(segs, sg)
			if i % 3 == 0 then
				-- せびれ
				local fin = c.bgPart(Vector3.new(0.6, sz * 0.8, sz * 0.6), CFrame.new(o), Color3.fromRGB(230, 60, 40))
				fin.Material = Enum.Material.SmoothPlastic
				fin:SetAttribute("Fin", i)
				table.insert(segs, fin)
			end
		end
		local hd = c.bgPart(Vector3.new(10, 7, 8), CFrame.new(o), Color3.fromRGB(255, 205, 60))
		hd.Material = Enum.Material.Foil
		local eyes: { BasePart } = {}
		for _, sd in { -1, 1 } do
			local e = c.bgPart(Vector3.new(1.6, 1.6, 1.6), CFrame.new(o), Color3.fromRGB(255, 40, 30), Enum.PartType.Ball)
			e:SetAttribute("Sd", sd)
			table.insert(eyes, e)
		end
		local horns: { BasePart } = {}
		for _, sd in { -1, 1 } do
			local hn = c.bgPart(Vector3.new(0.8, 6, 0.8), CFrame.new(o), Color3.fromRGB(255, 245, 220))
			hn.Material = Enum.Material.SmoothPlastic
			hn:SetAttribute("Sd", sd)
			table.insert(horns, hn)
		end
		local li = Instance.new("PointLight")
		li.Color = Color3.fromRGB(255, 200, 80)
		li.Range = 40
		li.Brightness = 3
		li.Parent = hd
		-- 道すじ：はじめは 奥の 雲の中、投げたら 寿司の よこへ 来て いっしょに 前へ
		local rel = c.rel
		local function path(tt: number): Vector3
			if tt < rel then
				local u = tt / rel
				return o + Vector3.new(-120 + u * 150, 40 + math.sin(tt * 2.2) * 10, -110 + u * 60)
			end
			local u = tt - rel
			return o + Vector3.new(30 + u * 70, 18 + u * 8 + math.sin(tt * 3) * 3, -18 + math.min(u, 1) * 8)
		end
		local hist: { Vector3 } = {}
		c.setTick(function(tt: number)
			local p = path(tt)
			table.insert(hist, 1, p)
			if #hist > 200 then
				table.remove(hist)
			end
			local function at(i: number): Vector3
				-- からだは 少し前の あたまの 位置を なぞる
				local tb = math.max(0, tt - i * 0.035)
				return path(tb) + Vector3.new(0, math.sin(tb * 6 + i * 0.5) * 2.2, 0)
			end
			local look = (p - at(1))
			if look.Magnitude < 0.01 then
				look = Vector3.new(1, 0, 0)
			end
			local hcf = CFrame.lookAt(p, p + look)
			hd.CFrame = hcf
			for _, e in eyes do
				e.CFrame = hcf * CFrame.new((e:GetAttribute("Sd") :: number) * 3, 1.5, -3.2)
			end
			for _, hn in horns do
				hn.CFrame = hcf * CFrame.new((hn:GetAttribute("Sd") :: number) * 2.4, 4.5, 2) * CFrame.Angles(math.rad(-35), 0, math.rad((hn:GetAttribute("Sd") :: number) * -15))
			end
			local bi = 0
			for _, sg in segs do
				local fi = sg:GetAttribute("Fin") :: number?
				if fi then
					local q = at(fi)
					sg.CFrame = CFrame.lookAt(q, at(fi - 1)) * CFrame.new(0, sg.Size.Y * 0.7, 0)
				else
					bi += 1
					sg.CFrame = CFrame.new(at(bi))
				end
			end
		end)
		-- 稲光
		local function flashSky()
			c.cc.Brightness = 0.5
			TS:Create(c.cc, TweenInfo.new(0.3), { Brightness = 0 }):Play()
			c.snd("sfx_bounce", 0.8, 0.4)
		end
		task.delay(0.5, flashSky)
		task.delay(1.4, flashSky)
		task.delay(0.9, function()
			c.snd("sfx_riser", 0.6, 1.2)
		end)
		c.aura(Color3.fromRGB(255, 200, 60), 50, 0.55)
		c.shake(0.15)
		return c.title(c.rr.n, "コイン ×" .. c.rr.mul, Color3.fromRGB(255, 215, 80), Color3.fromRGB(110, 20, 10), false)
	end

	-- 投げた 寿司の エフェクト（投げるシーンから 着地まで）
	Cine.sushiFx = function(sm: Model, k: string)
		local rice = sm:FindFirstChild("Rice") :: BasePart?
		if not rice then
			return
		end
		local made: { Instance } = {}
		local cols: { [BasePart]: Color3 } = {}
		local function add<T>(x: T): T
			table.insert(made, x :: any)
			return x
		end
		local ext = sm:GetExtentsSize()
		local a0 = add(Instance.new("Attachment"))
		a0.Position = Vector3.new(0, rice.Size.Y * 0.5, 0)
		a0.Parent = rice
		local a1 = add(Instance.new("Attachment"))
		a1.Position = Vector3.new(0, -rice.Size.Y * 0.5, 0)
		a1.Parent = rice
		local function trail(col: ColorSequence, life: number, emis: number)
			local tr = add(Instance.new("Trail"))
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = col
			tr.Lifetime = life
			tr.LightEmission = emis
			tr.FaceCamera = true
			tr.WidthScale = NumberSequence.new(1, 0)
			tr.Transparency = NumberSequence.new(0.2, 1)
			tr.Parent = rice
		end
		local function light(col: Color3, br: number, range: number): PointLight
			local l = add(Instance.new("PointLight"))
			l.Color = col
			l.Brightness = br
			l.Range = range
			l.Parent = rice
			return l
		end
		local flick: PointLight? = nil
		local rainbow = false
		if k == "moon" then
			add(emit(rice, ColorSequence.new(Color3.fromRGB(220, 230, 255)), 40, 0.6, 0.8, 3))
			trail(ColorSequence.new(Color3.fromRGB(200, 220, 255)), 0.5, 0.8)
			light(Color3.fromRGB(190, 205, 255), 2, 12)
		elseif k == "sakura" then
			local pe = add(emit(rice, ColorSequence.new(Color3.fromRGB(255, 170, 205)), 60, 0.7, 1.2, 4))
			pe.LightEmission = 0.2
			pe.Acceleration = Vector3.new(0, -3, 0)
			trail(ColorSequence.new(Color3.fromRGB(255, 160, 200)), 0.6, 0.3)
		elseif k == "fire" then
			-- 燃えながら 飛ぶ
			local fi = add(Instance.new("Fire"))
			fi.Size = math.max(4, ext.X * 1.6)
			fi.Heat = 12
			fi.Color = Color3.fromRGB(255, 150, 20)
			fi.SecondaryColor = Color3.fromRGB(255, 40, 0)
			fi.Parent = rice
			local em = add(emit(rice, ColorSequence.new(Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 40, 0)), 50, 0.45, 0.8, 6))
			em.Acceleration = Vector3.new(0, 8, 0)
			trail(ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 40, 0)), 0.45, 1)
			light(Color3.fromRGB(255, 130, 40), 3, 14)
		elseif k == "ice" then
			-- 氷の かたまりに つつまれる
			local sh = add(Instance.new("Part"))
			sh.Name = "IceShell"
			sh.Anchored, sh.CanCollide, sh.CanQuery, sh.CanTouch, sh.CastShadow = true, false, false, false, false
			sh.Size = ext * 1.25 + Vector3.new(0.3, 0.3, 0.3)
			sh.CFrame = sm:GetBoundingBox()
			sh.Material = Enum.Material.Glass
			sh.Color = Color3.fromRGB(170, 225, 255)
			sh.Transparency = 0.55
			sh.Reflectance = 0.3
			sh.Parent = sm
			add(emit(rice, ColorSequence.new(Color3.fromRGB(200, 240, 255)), 45, 0.5, 0.9, 5))
			trail(ColorSequence.new(Color3.fromRGB(190, 235, 255)), 0.5, 0.6)
			light(Color3.fromRGB(160, 220, 255), 2, 12)
		elseif k == "thunder" then
			-- バチバチ
			local pe = add(emit(rice, ColorSequence.new(Color3.fromRGB(255, 245, 120), Color3.fromRGB(120, 200, 255)), 80, 0.5, 0.25, 14))
			pe.LightEmission = 1
			trail(ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(110, 190, 255)), 0.35, 1)
			flick = light(Color3.fromRGB(200, 225, 255), 3, 14)
		elseif k == "dragon" then
			add(emit(rice, ColorSequence.new(Color3.fromRGB(255, 210, 70)), 70, 0.7, 1, 5))
			trail(ColorSequence.new(Color3.fromRGB(255, 225, 90), Color3.fromRGB(255, 120, 30)), 0.6, 1)
			light(Color3.fromRGB(255, 200, 80), 3, 16)
		elseif k == "niji" then
			-- 寿司が 虹色に かわりつづける
			rainbow = true
			for _, d in sm:GetDescendants() do
				if d:IsA("BasePart") and not d:GetAttribute("Hid") and d.Transparency < 1 then
					cols[d] = d.Color
				end
			end
			local pe = add(emit(rice, RBW, 60, 0.6, 1, 5))
			pe.LightEmission = 0.8
			trail(RBW, 0.8, 0.8)
			light(Color3.new(1, 1, 1), 2, 12)
		else
			return
		end
		-- 着地したら（投げる・飛ぶ が おわったら）元に もどす
		local started = false
		local cn: RBXScriptConnection
		cn = RunService.Heartbeat:Connect(function()
			local on = mode == "wind" or mode == "fly"
			if on then
				started = true
			end
			if not sm.Parent or (started and not on) then
				cn:Disconnect()
				for _, x in made do
					x:Destroy()
				end
				for p, c0 in cols do
					if p.Parent then
						p.Color = c0
					end
				end
				return
			end
			local t = os.clock()
			if rainbow then
				local i = 0
				for p in cols do
					i += 1
					p.Color = Color3.fromHSV((t * 0.6 + i * 0.07) % 1, 0.6, 1)
				end
			end
			if flick then
				flick.Brightness = if math.random() < 0.3 then 6 else 1
			end
		end)
	end
end)

-- ===== ライブ中継モニター：すし屋の上の 大きな画面に、いま 投げている人の 寿司を 生で うつす =====
-- 投げている人の 画面から 寿司の 位置が とどき、モニターの中に 本物のコースを うつして カメラで 追いかける
task.spawn(function()
	local live = RS:WaitForChild("SF_Live", 30) :: UnreliableRemoteEvent?
	if not live then
		return
	end
	-- ① 自分が 投げているあいだ：寿司の 位置を 送る（1 秒に 15 回）
	local sendT = 0
	local landT = 0
	RunService.Heartbeat:Connect(function(dt)
		-- 着地は 少しだけ 送る（そのあとの 演出の あいだ ずっと 送ると モニターを ひとりじめしてしまう）
		landT = if mode == "land" then landT + dt else 0
		sendT += dt
		if sendT < 1 / 15 then
			return
		end
		sendT = 0
		local ph = if mode == "wind" then 1 elseif mode == "fly" then 2 elseif mode == "land" and landT < 0.6 then 3 else 0
		local sm = sushi
		local rice = sm and sm:FindFirstChild("Rice") :: BasePart?
		if ph == 0 or not rice then
			return
		end
		local p = rice.Position
		local up = rice.CFrame.UpVector
		live:FireServer(p.X, p.Y, math.atan2(-up.X, up.Y), ph)
	end)

	-- ② モニター本体（町の 広場から 見える 位置。すし屋の 屋根の上）
	local mon = Instance.new("Model")
	mon.Name = "SF_LiveMonitor"
	local W, H = 64, 36
	-- 通りの いちばん奥（海がわ）から、すし屋の ほう（+X）を 向く
	local C0 = CFrame.new(Cfg.PLOTS[5].X - Cfg.PLOT_SIZE / 2 - 6, 58, 0) -- 区画5・6の うしろ、高い 所（区画の 手前に かからない）
	local function mp(sz: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size = sz
		p.CFrame = cf
		p.Color = col
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Parent = mon
		return p
	end
	local frameP = mp(Vector3.new(1.6, H + 2.4, W + 2.4), C0 * CFrame.new(-0.4, 0, 0), Color3.fromRGB(35, 30, 30))
	frameP.CastShadow = false
	local screen = mp(Vector3.new(0.4, H, W), C0 * CFrame.new(0.5, 0, 0), Color3.new(0, 0, 0))
	screen.CastShadow = false
	-- 柱と 赤い かざり
	for _, z in { -W / 2 + 3, W / 2 - 3 } do
		mp(Vector3.new(1.4, C0.Y - H / 2, 1.4), CFrame.new(C0.X - 1.5, (C0.Y - H / 2) / 2, z), Color3.fromRGB(70, 60, 60))
	end
	mp(Vector3.new(2.4, 1.4, W + 4), C0 * CFrame.new(-0.2, H / 2 + 1.6, 0), Color3.fromRGB(200, 50, 40))
	mon.Parent = workspace

	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Right -- 通りの 手前（+X）がわ
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(960, 540)
	sg.LightInfluence = 0
	sg.Brightness = 1.4
	sg.ClipsDescendants = true
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = screen
	-- 3D の 映像（ViewportFrame）は モニターの 中だと 映らないので、2D で 中継を 描く
	local function fr(parent: Instance, sz: UDim2, pos: UDim2, col: Color3, z: number, ap: Vector2?): Frame
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Size = sz
		f.Position = pos
		f.AnchorPoint = ap or Vector2.zero
		f.BackgroundColor3 = col
		f.ZIndex = z
		f.Parent = parent
		return f
	end
	local sky = fr(sg, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1), 1)
	local skyG = Instance.new("UIGradient")
	skyG.Rotation = 90
	skyG.Parent = sky
	local function lab(sz: UDim2, pos: UDim2, ts: number, col: Color3, ap: Vector2?): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = sz
		l.Position = pos
		l.AnchorPoint = ap or Vector2.zero
		l.Font = Enum.Font.GothamBlack
		l.TextSize = ts
		l.TextColor3 = col
		l.TextStrokeTransparency = 0.2
		l.TextStrokeColor3 = Color3.fromRGB(30, 20, 20)
		l.ZIndex = 5
		l.Parent = sg
		return l
	end
	-- LIVE の 赤い しるし
	local liveF = Instance.new("Frame")
	liveF.Size = UDim2.fromOffset(150, 52)
	liveF.Position = UDim2.fromOffset(20, 18)
	liveF.BackgroundColor3 = Color3.fromRGB(220, 30, 40)
	liveF.ZIndex = 5
	liveF.Parent = sg
	Instance.new("UICorner", liveF).CornerRadius = UDim.new(0, 10)
	local liveL = lab(UDim2.fromScale(1, 1), UDim2.new(), 34, Color3.new(1, 1, 1))
	liveL.Text = "● LIVE"
	liveL.Parent = liveF
	liveL.ZIndex = 6
	local face = Instance.new("ImageLabel")
	face.Size = UDim2.fromOffset(64, 64)
	face.Position = UDim2.fromOffset(186, 12)
	face.BackgroundColor3 = Color3.fromRGB(255, 240, 220)
	face.ZIndex = 5
	face.Parent = sg
	Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)
	local nameL = lab(UDim2.fromOffset(520, 64), UDim2.fromOffset(262, 12), 36, Color3.new(1, 1, 1))
	nameL.TextXAlignment = Enum.TextXAlignment.Left
	local distT = lab(UDim2.fromOffset(420, 90), UDim2.new(1, -24, 0, 6), 80, Color3.fromRGB(255, 225, 90), Vector2.new(1, 0))
	distT.TextXAlignment = Enum.TextXAlignment.Right
	local rareT = lab(UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 1, -40), 44, Color3.new(1, 1, 1), Vector2.new(0, 1))
	local bigT = lab(UDim2.new(1, 0, 0, 120), UDim2.fromScale(0, 0.5), 96, Color3.fromRGB(255, 230, 90), Vector2.new(0, 0.5))
	local idleT = lab(UDim2.new(1, 0, 0, 80), UDim2.fromScale(0, 0.62), 40, Color3.new(1, 1, 1), Vector2.new(0, 0.5))
	idleT.Text = "つぎの 一投を まっています…"

	-- ③ 2D の コース（よこから 見た 絵）。寿司は 画面の 左よりに いて、まわりが 流れる
	local SX, GY, PX = 340, 430, 6 -- 寿司の 横位置・地面の 高さ・1 スタッドの ピクセル
	local SKY = {
		{ Color3.fromRGB(110, 185, 250), Color3.fromRGB(205, 235, 255) },
		{ Color3.fromRGB(255, 140, 90), Color3.fromRGB(255, 215, 150) },
		{ Color3.fromRGB(20, 25, 70), Color3.fromRGB(70, 60, 140) },
	}
	local function skyOf(i: number)
		return if i >= 11 then SKY[3] elseif i == 3 or i == 8 then SKY[2] else SKY[1]
	end
	local world = fr(sg, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(), 2)
	world.BackgroundTransparency = 1
	-- 雲（ゆっくり 流れる）
	local clouds: { Frame } = {}
	for i = 1, 5 do
		local c = fr(world, UDim2.fromOffset(150 + (i % 3) * 40, 46), UDim2.new(), Color3.new(1, 1, 1), 2, Vector2.new(0.5, 0.5))
		c.BackgroundTransparency = 0.25
		Instance.new("UICorner", c).CornerRadius = UDim.new(1, 0)
		clouds[i] = c
	end
	-- 遠くの 山（もっと ゆっくり）
	local hills: { Frame } = {}
	for i = 1, 4 do
		local h = fr(world, UDim2.fromOffset(420, 420), UDim2.new(), Color3.new(), 2, Vector2.new(0.5, 0))
		Instance.new("UICorner", h).CornerRadius = UDim.new(1, 0)
		hills[i] = h
	end
	-- 地面（エリアの さかいめで 色が かわる）と 道
	local gA = fr(world, UDim2.new(), UDim2.new(), Color3.new(), 3)
	local gB = fr(world, UDim2.new(), UDim2.new(), Color3.new(), 3)
	local road = fr(world, UDim2.new(1, 0, 0, 16), UDim2.new(), Color3.fromRGB(240, 235, 225), 4)
	road.BackgroundTransparency = 0.35
	-- エリアの 赤い 門
	local gate = fr(world, UDim2.fromOffset(110, 150), UDim2.new(), Color3.new(), 5, Vector2.new(0.5, 1))
	gate.BackgroundTransparency = 1
	local RED2 = Color3.fromRGB(215, 50, 40)
	fr(gate, UDim2.new(0, 14, 1, 0), UDim2.fromOffset(8, 0), RED2, 5)
	fr(gate, UDim2.new(0, 14, 1, 0), UDim2.new(1, -22, 0, 0), RED2, 5)
	fr(gate, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 6), RED2, 5)
	fr(gate, UDim2.new(1, -16, 0, 10), UDim2.fromOffset(8, 30), RED2, 5)
	local gateL = lab(UDim2.fromOffset(260, 40), UDim2.new(0.5, 0, 0, -44), 30, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
	gateL.Parent = gate
	-- 50m ごとの 黄色い 柱と 数字
	local posts: { Frame } = {}
	for i = 1, 5 do
		local p = fr(world, UDim2.fromOffset(8, 46), UDim2.new(), Color3.fromRGB(255, 210, 40), 6, Vector2.new(0.5, 1))
		local pl = lab(UDim2.fromOffset(120, 30), UDim2.new(0.5, 0, 0, -32), 24, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
		pl.Name = "L"
		pl.Parent = p
		posts[i] = p
	end
	-- 寿司（しゃり＋ネタの 絵）と 軌跡の 点
	local trail: { Frame } = {}
	for i = 1, 10 do
		local d = fr(world, UDim2.fromOffset(26 - i * 2, 26 - i * 2), UDim2.new(), Color3.new(1, 1, 1), 6, Vector2.new(0.5, 0.5))
		d.BackgroundTransparency = 0.2 + i * 0.07
		Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
		trail[i] = d
	end
	local hist: { Vector2 } = {}
	local sus = fr(world, UDim2.fromOffset(120, 54), UDim2.new(), Color3.fromRGB(250, 248, 240), 8, Vector2.new(0.5, 0.5))
	Instance.new("UICorner", sus).CornerRadius = UDim.new(0, 14)
	local susS = Instance.new("UIStroke")
	susS.Thickness = 3
	susS.Color = Color3.fromRGB(60, 40, 30)
	susS.Parent = sus
	local neta = Instance.new("ImageLabel")
	neta.BackgroundTransparency = 1
	neta.Size = UDim2.fromOffset(150, 94)
	neta.Position = UDim2.new(0.5, 0, 0, 30)
	neta.AnchorPoint = Vector2.new(0.5, 1)
	neta.Image = IMG.n_maguro or ""
	neta.ZIndex = 9
	neta.Parent = sus
	-- ★ はでな かざり
	-- エリアの 目印の 絵（屋台・灯台・ヤシの木…）
	local marks: { ImageLabel } = {}
	for i = 1, 3 do
		local m = Instance.new("ImageLabel")
		m.BackgroundTransparency = 1
		m.Size = UDim2.fromOffset(250, 230)
		m.AnchorPoint = Vector2.new(0.5, 1)
		m.ZIndex = 4
		m.Parent = world
		marks[i] = m
	end
	-- スピード線
	local lines: { Frame } = {}
	for i = 1, 10 do
		local l = fr(world, UDim2.fromOffset(120 + (i % 4) * 50, 4), UDim2.new(), Color3.new(1, 1, 1), 7, Vector2.new(0.5, 0.5))
		l.BackgroundTransparency = 1
		lines[i] = l
	end
	local lineX = table.create(10, 0)
	-- 画面の ふちの 電球（ちかちか）
	local bulbs: { Frame } = {}
	for i = 0, 23 do
		local top = i < 12
		local k = i % 12
		local b = fr(sg, UDim2.fromOffset(16, 16), UDim2.fromOffset(20 + k * 83, if top then 4 else 520), Color3.new(1, 1, 1), 9, Vector2.new(0, 0))
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		bulbs[#bulbs + 1] = b
	end
	-- 下の コース地図（どこまで 行ったか）
	local bar = fr(sg, UDim2.new(1, -40, 0, 14), UDim2.new(0, 20, 1, -32), Color3.fromRGB(40, 30, 30), 6)
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	for i, ar in Cfg.AREAS do
		local x0 = ar.x / Cfg.END_X
		local x1 = (if Cfg.AREAS[i + 1] then Cfg.AREAS[i + 1].x else Cfg.END_X) / Cfg.END_X
		local seg = fr(bar, UDim2.new(x1 - x0, -2, 1, -4), UDim2.new(x0, 1, 0, 2), ar.ground, 7)
		Instance.new("UICorner", seg).CornerRadius = UDim.new(1, 0)
	end
	local barDot = fr(bar, UDim2.fromOffset(26, 26), UDim2.fromScale(0, 0.5), Color3.fromRGB(255, 80, 70), 8, Vector2.new(0.5, 0.5))
	Instance.new("UICorner", barDot).CornerRadius = UDim.new(1, 0)
	local bdS = Instance.new("UIStroke")
	bdS.Thickness = 3
	bdS.Color = Color3.new(1, 1, 1)
	bdS.Parent = barDot
	-- 紙ふぶき（着地や エリア とうたつで ぱっと 出す）
	local conf: { { f: Frame, vx: number, vy: number, t: number } } = {}
	for i = 1, 36 do
		local f = fr(sg, UDim2.fromOffset(14, 9), UDim2.new(), Color3.fromHSV((i * 0.13) % 1, 0.7, 1), 8, Vector2.new(0.5, 0.5))
		f.Visible = false
		conf[i] = { f = f, vx = 0, vy = 0, t = 0 }
	end
	local function burst(x: number, y: number, n: number)
		local k = 0
		for _, c in conf do
			if c.t <= 0 and k < n then
				k += 1
				local a = math.random() * math.pi * 2
				local sp = 250 + math.random() * 450
				c.vx, c.vy, c.t = math.cos(a) * sp, math.sin(a) * sp - 300, 1.6
				c.f.Position = UDim2.fromOffset(x, y)
				c.f.Visible = true
			end
		end
	end
	-- エリア とうたつの 大きな 文字
	local popL = lab(UDim2.new(1, 0, 0, 90), UDim2.fromScale(0.5, 0.36), 70, Color3.fromRGB(255, 240, 120), Vector2.new(0.5, 0.5))
	popL.ZIndex = 10
	local popS = Instance.new("UIScale")
	popS.Parent = popL
	local function pop(t: string)
		popL.Text = t
		popL.Visible = true
		popS.Scale = 0.3
		TS:Create(popS, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(1.4, function()
			if popL.Text == t then
				popL.Visible = false
			end
		end)
	end
	popL.Visible = false
	local hue = 0
	local susXY = Vector2.zero
	-- 毎フレームの かざり（spd：1 秒に 進む スタッド）
	local function fx(dt: number, spd: number)
		local now = os.clock()
		for i, b in bulbs do
			local on = (math.floor(now * 6) + i) % 2 == 0
			b.BackgroundColor3 = if on then Color3.fromHSV((i / 24 + now * 0.2) % 1, 0.6, 1) else Color3.fromRGB(90, 80, 70)
		end
		local a = math.clamp((spd - 40) / 120, 0, 1)
		for i, l in lines do
			lineX[i] -= dt * (900 + spd * 8) * (0.7 + (i % 3) * 0.2)
			if lineX[i] < -200 then
				lineX[i] = 1000 + math.random() * 400
				l.Position = UDim2.fromOffset(lineX[i], 80 + math.random() * 380)
			end
			l.Position = UDim2.fromOffset(lineX[i], l.Position.Y.Offset)
			l.BackgroundTransparency = 1 - a * 0.75
		end
		for _, c in conf do
			if c.t > 0 then
				c.t -= dt
				c.vy += 900 * dt
				local p = c.f.Position
				c.f.Position = UDim2.fromOffset(p.X.Offset + c.vx * dt, p.Y.Offset + c.vy * dt)
				c.f.Rotation += dt * 600
				c.f.Visible = c.t > 0
			end
		end
		hue = (hue + dt * 1.5) % 1
	end
	local function areaAt(x: number): number
		local ai = 1
		for i, ar in Cfg.AREAS do
			if x >= ar.x then
				ai = i
			end
		end
		return ai
	end
	-- x, y：寿司の 位置（スタッド）、camY：上へ 持ち上げる ピクセル
	local function scenery(x: number, y: number, rot: number, camY: number)
		local function sx(wx: number): number
			return SX + (wx - x) * PX
		end
		local gy = GY + camY
		local ai = areaAt(x)
		local sk = skyOf(ai)
		skyG.Color = ColorSequence.new(sk[1], sk[2])
		local ar = Cfg.AREAS[ai]
		local nx = Cfg.AREAS[ai + 1]
		local bx = if nx then sx(nx.x) else 99999
		local ex = math.clamp(bx, 0, 960)
		gA.BackgroundColor3 = ar.ground
		gA.Position = UDim2.fromOffset(0, gy)
		gA.Size = UDim2.fromOffset(ex, 600)
		gB.Visible = nx ~= nil and bx < 960
		if nx then
			gB.BackgroundColor3 = nx.ground
			gB.Position = UDim2.fromOffset(ex, gy)
			gB.Size = UDim2.fromOffset(960 - ex, 600)
		end
		road.Position = UDim2.fromOffset(0, gy + 14)
		-- 門：見えている さかいめ（前の 門か 次の 門）
		local gx, gi = 99999, 0
		if nx and bx < 1100 then
			gx, gi = bx, ai + 1
		elseif ai >= 2 and sx(ar.x) > -100 then
			gx, gi = sx(ar.x), ai
		end
		gate.Visible = gi > 0
		if gi > 0 then
			gate.Position = UDim2.fromOffset(gx, gy + 2)
			gateL.Text = Cfg.AREAS[gi].name
		end
		-- 柱
		local p0 = math.floor((x - SX / PX) / 50) * 50
		for i, p in posts do
			local wx = p0 + (i - 1) * 50
			p.Position = UDim2.fromOffset(sx(wx), gy + 4)
			local m = math.floor(wx - Cfg.LAUNCH.X + 0.5)
			p.Visible = m > 0
			;(p:FindFirstChild("L") :: TextLabel).Text = m .. "m"
		end
		-- 山と 雲は ゆっくり 流す
		for i, h in hills do
			local hx = ((i - 1) * 330 - x * PX * 0.15) % 1320 - 180
			h.Position = UDim2.fromOffset(hx, gy - 150 - (i % 2) * 50 + camY * 0.3)
			h.BackgroundColor3 = ar.ground:Lerp(sk[1], 0.55)
		end
		for i, c in clouds do
			local cx = ((i - 1) * 240 - x * PX * 0.35) % 1200 - 120
			c.Position = UDim2.fromOffset(cx, 90 + (i * 53) % 170 + camY * 0.5)
		end
		-- 寿司と 軌跡
		local syp = gy - 14 - y * PX
		sus.Position = UDim2.fromOffset(SX, syp)
		susXY = Vector2.new(SX, syp)
		barDot.Position = UDim2.fromScale(math.clamp(x / Cfg.END_X, 0, 1), 0.5)
		-- 目印：いまの エリアと 前後の エリアの はじめ ＋ 少し 先
		for k, m in marks do
			local i = ai + k - 2
			local a2 = Cfg.AREAS[i]
			m.Visible = a2 ~= nil and a2.icon ~= nil
			if a2 then
				m.Image = IMG[a2.icon] or ""
				m.Position = UDim2.fromOffset(sx(a2.x + 30), gy + 6)
			end
		end
		sus.Rotation = -math.deg(rot)
		table.insert(hist, 1, Vector2.new(x, y))
		if #hist > 30 then
			hist[31] = nil
		end
		for i, d in trail do
			local h = hist[i * 3]
			d.Visible = h ~= nil
			if h then
				d.Position = UDim2.fromOffset(sx(h.X), gy - 14 - h.Y * PX)
				d.BackgroundColor3 = Color3.fromHSV((hue + i * 0.08) % 1, 0.65, 1)
			end
		end
	end

	-- ④ 中継の 中身
	local cur: Player? = nil
	local lastRecv = 0
	local tx, ty, tr, tph = 0, 0, 0, 0
	local px, py, pr = 0, 0, 0
	local camY = 0
	local lastAi, lastHm = 1, 0
	local maxX = 0
	local endT = -1
	local function setIdle()
		cur = nil
		sus.Visible = false
		table.clear(hist)
		camY = 0
		scenery(Cfg.LAUNCH.X - 20, 0, 0, 0)
		for _, d in trail do
			d.Visible = false
		end
		liveF.Visible = false
		face.Visible = false
		nameL.Text = ""
		distT.Text = ""
		rareT.Text = ""
		bigT.Text = ""
		idleT.Visible = true
	end
	setIdle()
	local function start(plr: Player)
		cur = plr
		maxX = 0
		endT = -1
		idleT.Visible = false
		bigT.Text = ""
		liveF.Visible = true
		face.Visible = true
		face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. plr.UserId .. "&w=150&h=150"
		nameL.Text = plr.DisplayName .. " さんの 一投"
		local rk = plr:GetAttribute("Rare")
		local ra = Cfg.rare(if type(rk) == "string" then rk else nil)
		rareT.Text = if ra then ra.n .. "！" else ""
		rareT.TextColor3 = Color3.fromRGB(255, 200, 90)
		sus.Visible = true
		table.clear(hist)
		px, py, pr = tx, ty, tr
		camY = 0
		lastAi = areaAt(tx)
		lastHm = 0
		popL.Visible = false
	end
	live.OnClientEvent:Connect(function(plr: Player, x: number, y: number, r: number, ph: number)
		if not plr or not plr.Parent then
			return
		end
		if cur ~= plr then
			-- だれも うつしていない／いまの人が 終わったら 次の人へ（投げはじめ・飛んでいる人だけ）
			if (cur ~= nil and endT < 0) or ph == 3 then
				return
			end
			tx, ty, tr, tph = x, y, r, ph
			start(plr)
		end
		if endT > 0 then
			-- 終わった人の 残りの 知らせは むし
			if ph == 3 then
				return
			end
			start(plr)
		end
		tx, ty, tr, tph = x, y, r, ph
		lastRecv = os.clock()
	end)
	Players.PlayerRemoving:Connect(function(plr)
		if plr == cur then
			setIdle()
		end
	end)

	RunService.RenderStepped:Connect(function(dt)
		-- （モニターを workspace から 出し入れすると 中の 映像が 止まって しまうので、ずっと 出しておく）
		local spd = if cur and endT < 0 then math.abs(tx - px) * 14 else 0
		fx(dt, spd)
		if not cur then
			return
		end
		local now = os.clock()
		-- とどかなくなったら 結果を出して 少しあとに 待ち画面へ
		if endT < 0 and (now - lastRecv > 1.5 or tph == 3) then
			endT = now
			bigT.Text = math.floor(math.max(0, maxX - Cfg.LAUNCH.X)) .. " m！"
			bigT.TextSize = 40
			TS:Create(bigT, TweenInfo.new(0.35, Enum.EasingStyle.Back), { TextSize = 110 }):Play()
			burst(susXY.X, susXY.Y, 36)
			popL.Visible = false
		end
		if endT > 0 and now - endT > 4 then
			setIdle()
			return
		end
		-- 遠く はなれていたら すぐ 追いつく（おくれて 寿司が 見えなくならないように）
		if math.abs(tx - px) > 120 then
			px = tx - 40
		end
		local a = 1 - math.exp(-dt * 14)
		px += (tx - px) * a
		py += (ty - py) * a
		pr += (tr - pr) * a
		if tph >= 2 then
			maxX = math.max(maxX, px)
		end
		-- 高く 飛んだら 画面を 上に ずらして 寿司を まん中より 上に たもつ
		local want = math.max(0, py * PX - 220)
		camY += (want - camY) * (1 - math.exp(-dt * 6))
		scenery(px, py, pr, camY)
		-- 新しい エリアに 入ったら おおきく 知らせる
		local ai = areaAt(px)
		if endT < 0 and tph >= 2 and ai > lastAi then
			lastAi = ai
			if ai >= 2 then
				pop(Cfg.AREAS[ai].name .. " とうたつ！")
				burst(480, 200, 18)
			end
		end
		-- 100m ごとに きょりの 数字が はねる
		local hm = math.floor(math.max(0, px - Cfg.LAUNCH.X) / 100)
		if endT < 0 and hm > lastHm then
			lastHm = hm
			distT.TextSize = 100
			TS:Create(distT, TweenInfo.new(0.3, Enum.EasingStyle.Back), { TextSize = 80 }):Play()
		end
		if endT < 0 then
			distT.Text = math.floor(math.max(0, px - Cfg.LAUNCH.X)) .. " m"
			liveF.BackgroundTransparency = if (now % 1) < 0.5 then 0 else 0.35
		end
	end)
end)

-- ===== 寿司問屋：かばんと 同じ カードを タップで えらんで、まとめて 売る =====
-- 「登録」した 寿司は えらべない（売らない）。右下：「登録以外を ぜんぶ えらぶ」と「売る」
task.spawn(function()
	local W, H = 840, 470
	local sf = panel(W, H, "寿司問屋　いらない寿司を おろして コインに", 30)
	local BR = Color3.fromRGB(122, 74, 34)
	local function zi(o: Instance, z: number)
		for _, d in o:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = z
			end
		end
		if o:IsA("GuiObject") then
			o.ZIndex = z
		end
	end
	-- 上：しゅるいの タブ
	local TABS: { { n: string, t: number } } = { { n = "ぜんぶ", t = -2 }, { n = "ふつう", t = 0 }, { n = "ゴールド", t = 1 }, { n = "ダイヤ", t = 2 }, { n = "虹", t = 3 }, { n = "サイド", t = -1 } }
	local tab = -2
	local tabBs: { TextButton } = {}
	local draw: () -> () = function() end
	for i, t in TABS do
		local b, l = btn(sf, t.n, UDim2.fromOffset(92, 34), UDim2.fromOffset(16 + (i - 1) * 98, 46), CREAM)
		l.TextSize = 16
		zi(b, 32)
		tabBs[i] = b
		b.Activated:Connect(function()
			sfx("sfx_tap", 0.5)
			tab = t.t
			draw()
		end)
	end
	local hint = txt(sf, UDim2.fromOffset(170, 34), UDim2.new(1, -16, 0, 46), 13, Color3.fromRGB(255, 240, 200), Vector2.new(1, 0))
	hint.Text = "かせぎが 少ない じゅん\n「登録」で 売らない"
	hint.ZIndex = 31
	local sc = Instance.new("ScrollingFrame")
	sc.BackgroundTransparency = 1
	sc.BorderSizePixel = 0
	sc.Size = UDim2.new(1, -24, 1, -160)
	sc.Position = UDim2.fromOffset(12, 86)
	sc.ScrollBarThickness = 8
	sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sc.CanvasSize = UDim2.new()
	sc.ZIndex = 31
	sc.Parent = sf
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(124, 150)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = sc
	local gp = Instance.new("UIPadding")
	gp.PaddingLeft, gp.PaddingTop = UDim.new(0, 6), UDim.new(0, 4)
	gp.Parent = sc
	-- 下の バー
	local bar = Instance.new("Frame")
	bar.BackgroundColor3 = CREAM
	bar.Size = UDim2.new(1, -390, 0, 60)
	bar.Position = UDim2.new(0, 12, 1, -70)
	bar.ZIndex = 31
	bar.Parent = sf
	round(bar, 14)
	stroke(bar, 3, BR)
	local sumL = txt(bar, UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 18, Color3.fromRGB(70, 40, 25))
	sumL.TextStrokeTransparency = 1
	sumL.RichText = true
	sumL.TextXAlignment = Enum.TextXAlignment.Left
	sumL.TextWrapped = true
	sumL.ZIndex = 32
	local allB, allL = btn(sf, "", UDim2.fromOffset(170, 60), UDim2.new(1, -200, 1, -10), Color3.fromRGB(60, 140, 215), Vector2.new(1, 1))
	allL.TextSize = 17
	zi(allB, 32)
	local sellB, sellL = btn(sf, "売る", UDim2.fromOffset(176, 60), UDim2.new(1, -12, 1, -10), Color3.fromRGB(230, 150, 40), Vector2.new(1, 1))
	sellL.TextSize = 26
	zi(sellB, 32)

	local function avail(): { [string]: number }
		local placed: { [string]: number } = {}
		for _, at in { "Geta", "Shelf" } do
			for _, k in string.split(tostring(me:GetAttribute(at) or ""), ",") do
				if k ~= "" then
					placed[k] = (placed[k] or 0) + 1
				end
			end
		end
		local hk = tostring(me:GetAttribute("Hold") or "")
		local out: { [string]: number } = {}
		for k, n in (prof and prof.inv or {}) do
			local left = n - (placed[k] or 0) - (if hk == k then 1 else 0)
			if left > 0 and Cfg.parseKey(k) then
				out[k] = left
			end
		end
		return out
	end
	local function locked(k: string): boolean
		return prof ~= nil and prof.lk ~= nil and prof.lk[k] == true
	end
	local function tierOf(k: string): number
		if Cfg.isSide(k) then
			return -1
		end
		local _, t = Cfg.parseKey(k)
		return t
	end
	local sel: { [string]: boolean } = {}
	local armedSell = false
	local function selected(av: { [string]: number }): ({ string }, number, number, boolean)
		local ks, n, c, rare = {}, 0, 0, false
		for k in sel do
			local a = av[k]
			if a and not locked(k) then
				table.insert(ks, k)
				n += a
				c += Cfg.sellPrice(k) * a
				local _, t, z = Cfg.parseKey(k)
				if (t or 0) >= 2 or z == 4 then
					rare = true
				end
			end
		end
		return ks, n, c, rare
	end
	draw = function()
		for _, c in sc:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, b in tabBs do
			local on = TABS[i].t == tab
			b.BackgroundColor3 = if on then BR else CREAM
			local l = b:FindFirstChildWhichIsA("TextLabel", true)
			if l then
				l.TextColor3 = if on then Color3.new(1, 1, 1) else BR
			end
		end
		local av = avail()
		for k in sel do
			if not av[k] or locked(k) then
				sel[k] = nil
			end
		end
		local keys: { string } = {}
		for k in av do
			local t = tierOf(k)
			if tab == -2 or t == tab then
				table.insert(keys, k)
			end
		end
		-- 寿司を 先に、かせぎが 少ない じゅん（売りやすい ものが 前）
		table.sort(keys, function(a, b)
			local sa, sb = Cfg.isSide(a), Cfg.isSide(b)
			if sa ~= sb then
				return not sa
			end
			local va = if sa then Cfg.sidePct(a) else Cfg.incOf(a)
			local vb = if sb then Cfg.sidePct(b) else Cfg.incOf(b)
			if va ~= vb then
				return va < vb
			end
			return a < b
		end)
		for i, k in keys do
			local n = av[k]
			local isL = locked(k)
			local isS = sel[k] == true
			local card = Instance.new("TextButton")
			card.Text = ""
			card.AutoButtonColor = false
			card.BackgroundColor3 = if isL then Color3.fromRGB(225, 215, 200) else Color3.fromRGB(255, 248, 234)
			card.LayoutOrder = i
			card.ZIndex = 32
			card.Parent = sc
			round(card, 14)
			stroke(card, if isS then 5 else 2, if isS then RED else Color3.fromRGB(200, 165, 120))
			local box = Instance.new("Frame")
			box.BackgroundTransparency = 1
			box.Size = UDim2.fromOffset(76, 76)
			box.Position = UDim2.fromOffset(24, 4)
			box.ZIndex = 33
			box.Parent = card
			local vp = sushiVP(box, k, 76, UDim2.new(), true)
			vp.ZIndex = 33
			Cfg.cellInfo(box, k, 76, 33, mulN)
			local cnt = txt(card, UDim2.fromOffset(40, 22), UDim2.fromOffset(5, 5), 15, Color3.new(1, 1, 1))
			cnt.BackgroundTransparency = 0
			cnt.BackgroundColor3 = Color3.fromRGB(60, 36, 20)
			cnt.Text = "×" .. n
			cnt.ZIndex = 36
			round(cnt, 8)
			local nm = txt(card, UDim2.new(1, -8, 0, 20), UDim2.fromOffset(4, 81), 16, Color3.fromRGB(70, 40, 25))
			nm.TextStrokeTransparency = 1
			nm.TextScaled = true
			nm.Text = Cfg.netaName(k)
			nm.ZIndex = 33
			local pr = txt(card, UDim2.new(1, -8, 0, 18), UDim2.fromOffset(4, 101), 14, Color3.fromRGB(185, 80, 40))
			pr.TextStrokeTransparency = 1
			pr.Text = "1こ " .. Cfg.fmt(Cfg.sellPrice(k)) .. " コイン"
			pr.ZIndex = 33
			-- 登録ボタン（売らない しるし）
			local lb, ll = btn(card, if isL then "登録中" else "登録", UDim2.new(1, -14, 0, 24), UDim2.new(0.5, 0, 1, -4), if isL then Color3.fromRGB(215, 160, 30) else Color3.fromRGB(150, 140, 130), Vector2.new(0.5, 1))
			ll.TextSize = 14
			zi(lb, 34)
			lb.Activated:Connect(function()
				sfx("sfx_tap", 0.5)
				sel[k] = nil
				ev:FireServer({ t = "lock", k = k })
			end)
			if isS then
				local ck = txt(card, UDim2.fromOffset(28, 28), UDim2.new(1, -5, 0, 5), 18, Color3.new(1, 1, 1), Vector2.new(1, 0))
				ck.BackgroundTransparency = 0
				ck.BackgroundColor3 = RED
				ck.Text = "✓"
				ck.ZIndex = 37
				round(ck, 14)
			end
			if isL then
				card.BackgroundTransparency = 0.15
			end
			card.Activated:Connect(function()
				if isL then
					popText("「登録」した 寿司は 売らないよ", Color3.fromRGB(255, 220, 120), "fxSpark")
					return
				end
				sfx("sfx_tap", 0.5)
				sel[k] = if sel[k] then nil else true
				armedSell = false
				draw()
			end)
		end
		if #keys == 0 then
			local e = txt(sc, UDim2.fromOffset(400, 60), UDim2.new(), 20, Color3.fromRGB(255, 240, 200))
			e.Text = "売れる 寿司が ありません"
			e.ZIndex = 32
		end
		-- 下の バー
		local ks, n, c, rare = selected(av)
		local canAll = false
		for k in av do
			if not locked(k) and not sel[k] then
				canAll = true
			end
		end
		sumL.Text = if #ks == 0 then "カードを タップして 売る 寿司を えらぶ" else "えらんだ分：<b>" .. #ks .. " しゅるい " .. n .. " こ</b>\n→ <font color=\"#B8502A\"><b>+" .. Cfg.fmt(c) .. " コイン</b></font>"
		allL.Text = if canAll then "登録以外を\nぜんぶ えらぶ" else "えらぶのを\nやめる"
		sellB.BackgroundColor3 = if #ks == 0 then Color3.fromRGB(175, 135, 100) elseif armedSell then Color3.fromRGB(205, 45, 30) else Color3.fromRGB(230, 150, 40)
		sellL.Text = if armedSell then "もう一度で\n売る" else "売る"
		sellL.TextSize = if armedSell then 19 else 26
		_ = rare
	end
	allB.Activated:Connect(function()
		sfx("sfx_tap", 0.5)
		local av = avail()
		local canAll = false
		for k in av do
			if not locked(k) and not sel[k] then
				canAll = true
			end
		end
		sel = {}
		if canAll then
			for k in av do
				if not locked(k) then
					sel[k] = true
				end
			end
		end
		armedSell = false
		draw()
	end)
	sellB.Activated:Connect(function()
		local ks, _, _, rare = selected(avail())
		if #ks == 0 then
			return
		end
		-- ダイヤ・虹・特大が 入っているときは もう一度 おして たしかめる
		if rare and not armedSell then
			armedSell = true
			draw()
			return
		end
		armedSell = false
		sel = {}
		ev:FireServer({ t = "sellMany", ks = ks })
	end)
	-- 持ち物・登録が かわったときだけ 描きなおす
	local lastSig = ""
	local function sig(): string
		local t = {}
		for k, n in avail() do
			table.insert(t, k .. "=" .. n .. (if locked(k) then "L" else ""))
		end
		table.sort(t)
		return table.concat(t, ",")
	end
	Cine.sellDraw = function()
		if sf.Visible then
			local sg2 = sig()
			if sg2 ~= lastSig then
				lastSig = sg2
				draw()
			end
		end
	end
	table.insert(modals, sf)
	sf:GetPropertyChangedSignal("Visible"):Connect(function()
		if not sf.Visible then
			return
		end
		for _, o in modals do
			if o ~= sf and o.Visible then
				o.Visible = false
			end
		end
	end)
	local sellAt: BasePart? = nil -- 窓を ひらいた カウンター（はなれたら 閉じる）
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pr)
		if pr.Name == "SellPrompt" and mode == "idle" then
			sellAt = if pr.Parent and pr.Parent:IsA("BasePart") then pr.Parent else nil
			sfx("sfx_open")
			sel, armedSell = {}, false
			tab = -2
			sf.Visible = true
			lastSig = sig()
			draw()
		end
	end)
	-- はなれたら 閉じる。持ち物の 変化も 見る
	local chk = 0
	RunService.Heartbeat:Connect(function(dt)
		chk += dt
		if sf.Visible and chk > 0.3 then
			chk = 0
			Cine.sellDraw()
			local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if hrp and sellAt and ((hrp.Position - sellAt.Position) * Vector3.new(1, 0, 1)).Magnitude > 30 then
				sf.Visible = false
			end
		end
	end)
end)

-- ===== のれん分け（再生）ボタン：コイン札の 右に いつも出す。できるように なったら 金色に光って 「！」 =====
task.spawn(function()
	local b = Instance.new("ImageButton")
	b.Name = "SF_NorenBtn"
	b.Size = UDim2.fromOffset(52, 52)
	b.Position = UDim2.new(1, 8, 0, 4)
	b.BackgroundColor3 = Color3.fromRGB(120, 105, 95)
	b.AutoButtonColor = true
	b.Parent = info
	round(b, 26)
	stroke(b, 3)
	local ic = img(b, if IMG.ic_rebirth then "ic_rebirth" else "pnNoren", UDim2.fromOffset(40, 40), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local l = txt(b, UDim2.fromOffset(70, 16), UDim2.new(0.5, 0, 1, 2), 12, Color3.new(1, 1, 1), Vector2.new(0.5, 0))
	l.TextStrokeTransparency = 0.3
	local badge = txt(b, UDim2.fromOffset(20, 20), UDim2.new(1, 6, 0, -6), 16, Color3.new(1, 1, 1), Vector2.new(1, 0))
	badge.BackgroundColor3 = RED
	badge.BackgroundTransparency = 0
	badge.Text = "!"
	badge.ZIndex = 3
	round(badge, 10)
	local us = Instance.new("UIScale")
	us.Parent = b
	local wasOk: boolean? = nil
	local function draw()
		if not prof or not prof.gate then
			b.Visible = false
			return
		end
		local ok = prof.gate >= Cfg.NOREN_GATE
		b.Visible = ok
		local nx = (prof.noren or 0) + 2
		if ok then
			b.BackgroundColor3 = Color3.fromRGB(240, 170, 30)
			ic.ImageColor3 = Color3.new(1, 1, 1)
			l.Text = "のれん分け"
		else
			b.BackgroundColor3 = Color3.fromRGB(120, 105, 95)
			ic.ImageColor3 = Color3.fromRGB(170, 170, 170)
			l.Text = "のれん分け"
		end
		badge.Visible = ok
		-- できるように なった しゅんかんに 知らせる
		if ok and wasOk == false then
			sfx("sfx_tierup", 0.8)
			popText("のれん分けが できるように なった！ " .. nx .. "号店を 出そう", YEL, "fxSpark")
		end
		wasOk = ok
	end
	b.Activated:Connect(function()
		sfx("sfx_open")
		if Cine.openNoren then
			Cine.openNoren()
		end
	end)
	-- できるときは ぷくぷく ゆれる
	RunService.RenderStepped:Connect(function()
		if badge.Visible then
			local t = os.clock()
			us.Scale = 1 + 0.06 * math.sin(t * 5)
			badge.Rotation = math.sin(t * 9) * 12
		else
			us.Scale = 1
		end
	end)
	local last = ""
	RunService.Heartbeat:Connect(function()
		local key = if prof and prof.gate then (prof.gate .. ":" .. (prof.noren or 0)) else ""
		if key ~= last then
			last = key
			draw()
		end
	end)
end)
