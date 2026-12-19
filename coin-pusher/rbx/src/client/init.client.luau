--!strict
-- 小人になって 巨大コイン落とし！ クライアント（画面・ドンッ！・演出・音）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("Cfg"))
local Img = require(RS:WaitForChild("Shared"):WaitForChild("Img"))
local Snd = require(RS:WaitForChild("Shared"):WaitForChild("Snd"))
local ev = RS:WaitForChild("CP") :: RemoteEvent
local me = Players.LocalPlayer
local cam = workspace.CurrentCamera
local root = workspace:WaitForChild("Pusher")

local NAVY = Color3.fromRGB(38, 30, 84)
local NAVY2 = Color3.fromRGB(62, 50, 128)
local GOLD = Color3.fromRGB(255, 196, 48)
local CREAM = Color3.fromRGB(255, 246, 225)
local PINK = Color3.fromRGB(255, 92, 168)
local GREEN = Color3.fromRGB(80, 200, 110)
local GREY = Color3.fromRGB(150, 150, 170)
local FONT = Enum.Font.FredokaOne
local JFONT = Enum.Font.GothamBlack

-- 自分の 状態（サーバーから）
local S = { c = 0, te = 0, rb = 0, pw = 0, rg = 0, sp = 0, cv = 0 }
local shown = 0 -- 表示中の コイン（数字を なめらかに 増やす）
local muted = false
local lastPush = 0
local feverWas = false

-- ================= 音 =================
local function sfx(name: string, vol: number?, pitch: number?)
	if muted then
		return
	end
	local id = (Snd :: any)[name]
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(6, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

local bgm = Instance.new("Sound")
bgm.SoundId = Snd.bgm_main
bgm.Looped = true
bgm.Volume = 0.25
bgm.Parent = SoundService
bgm:Play()
local bgmF = Instance.new("Sound")
bgmF.SoundId = Snd.bgm_fest
bgmF.Looped = true
bgmF.Volume = 0
bgmF.Parent = SoundService

-- ================= 画面の 道具 =================
local gui = Instance.new("ScreenGui")
gui.Name = "CoinPusherUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

-- 900×500 を 基準に 画面に 合わせて 拡大縮小
local ui = Instance.new("Frame")
ui.BackgroundTransparency = 1
ui.AnchorPoint = Vector2.new(0.5, 0.5)
ui.Position = UDim2.fromScale(0.5, 0.5)
ui.Size = UDim2.fromOffset(900, 500)
ui.Parent = gui
local uis = Instance.new("UIScale")
uis.Parent = ui
local function fit()
	local v = gui.AbsoluteSize
	local k = math.min(v.X / 900, v.Y / 500)
	uis.Scale = k
	ui.Size = UDim2.fromOffset(v.X / k, v.Y / k)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

local function round(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o: GuiObject, th: number, col: Color3?)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = col or NAVY
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function grad(o: GuiObject, a: Color3, b: Color3, rot: number?)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end
local function frame(parent: Instance, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = col
	f.AnchorPoint = anchor or Vector2.zero
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function txt(parent: Instance, text: string, size: UDim2, pos: UDim2, ts: number, col: Color3?, anchor: Vector2?, font: Enum.Font?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Text = text
	l.TextSize = ts
	l.TextColor3 = col or CREAM
	l.Font = font or JFONT
	l.TextWrapped = true
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = math.max(1.5, ts / 9)
	s.Color = NAVY
	s.Parent = l
	return l
end
local function img(parent: Instance, key: string, size: UDim2, pos: UDim2, anchor: Vector2?): ImageLabel
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = (Img :: any)[key] or ""
	i.Size = size
	i.Position = pos
	i.AnchorPoint = anchor or Vector2.zero
	i.ScaleType = Enum.ScaleType.Fit
	i.Parent = parent
	return i
end
-- 押すと ぷにっと へこむ
local function squish(b: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.06), { Scale = 0.92 }):Play()
	end)
	local function up()
		TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
end
-- ふっくらボタン（下に 影の段）
local function btn(parent: Instance, text: string, size: UDim2, pos: UDim2, col: Color3, anchor: Vector2?, ts: number?): (TextButton, TextLabel, Frame)
	local holder = frame(parent, size, pos, Color3.new(), anchor)
	holder.BackgroundTransparency = 1
	local shade = frame(holder, UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 5), col:Lerp(Color3.new(0, 0, 0), 0.45))
	round(shade, 16)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = col
	b.Size = UDim2.fromScale(1, 1)
	b.Parent = holder
	round(b, 16)
	stroke(b, 3)
	grad(b, Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215))
	local l = txt(b, text, UDim2.fromScale(1, 1), UDim2.new(), ts or 22)
	squish(b)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		shade.BackgroundColor3 = b.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.45)
	end)
	return b, l, holder
end

-- 版
local verL = txt(ui, "v5", UDim2.fromOffset(60, 14), UDim2.new(0, 8, 1, -6), 11, CREAM, Vector2.new(0, 1))
verL.TextXAlignment = Enum.TextXAlignment.Left
verL.TextTransparency = 0.45

-- ================= 左上：コイン =================
local coinBox = frame(ui, UDim2.fromOffset(240, 56), UDim2.fromOffset(14, 12), NAVY)
coinBox.BackgroundTransparency = 0.1
round(coinBox, 28)
stroke(coinBox, 3, GOLD)
grad(coinBox, NAVY2, NAVY)
local coinIc = img(coinBox, "icCoin", UDim2.fromOffset(54, 54), UDim2.fromOffset(-6, 1))
local coinL = txt(coinBox, "0", UDim2.new(1, -60, 1, -6), UDim2.fromOffset(52, 3), 32, GOLD, nil, FONT)
coinL.TextXAlignment = Enum.TextXAlignment.Left
local rbL = txt(ui, "", UDim2.fromOffset(240, 18), UDim2.fromOffset(28, 122), 14, CREAM)
rbL.TextXAlignment = Enum.TextXAlignment.Left

-- ================= 上のまん中：大なだれゲージ =================
-- 左上の コインの下に 小さく（台の モニターを ふさがない）
local gBox = frame(ui, UDim2.fromOffset(240, 44), UDim2.fromOffset(14, 74), NAVY)
gBox.BackgroundTransparency = 0.1
round(gBox, 18)
stroke(gBox, 3, GOLD)
grad(gBox, NAVY2, NAVY)
local gTitle = txt(gBox, "大なだれゲージ", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(12, 3), 12, CREAM)
gTitle.TextXAlignment = Enum.TextXAlignment.Left
local gPct = txt(gBox, "0%", UDim2.fromOffset(120, 16), UDim2.new(1, -12, 0, 3), 13, GOLD, Vector2.new(1, 0), FONT)
gPct.TextXAlignment = Enum.TextXAlignment.Right
local gTrack = frame(gBox, UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 21), Color3.fromRGB(18, 12, 44))
round(gTrack, 8)
local gFill = frame(gTrack, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1))
round(gFill, 11)
local gGrad = grad(gFill, Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 232, 90), 0)
local gShine = frame(gFill, UDim2.new(1, -8, 0.35, 0), UDim2.fromOffset(4, 3), Color3.new(1, 1, 1))
gShine.BackgroundTransparency = 0.6
round(gShine, 6)
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 60)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 230, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(80, 180, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 110, 255)),
})
local NORMAL = ColorSequence.new(Color3.fromRGB(255, 140, 40), Color3.fromRGB(255, 232, 90))

-- ================= お知らせ =================
local toastL = txt(ui, "", UDim2.fromOffset(600, 30), UDim2.new(0.5, 0, 0, 80), 22, CREAM, Vector2.new(0.5, 0))
toastL.TextTransparency = 1
toastL.UIStroke.Transparency = 1
local toastId = 0
local function toast(s: string, col: Color3?)
	toastId += 1
	local id = toastId
	toastL.Text = s
	toastL.TextColor3 = col or CREAM
	toastL.TextTransparency = 0
	toastL.UIStroke.Transparency = 0
	toastL.Position = UDim2.new(0.5, 0, 0, 90)
	TweenService:Create(toastL, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 80) }):Play()
	task.delay(2.6, function()
		if id == toastId then
			TweenService:Create(toastL, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(toastL.UIStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
	end)
end

-- コインが 増えたときの ポップ
local function popGain(n: number, share: boolean)
	local l = txt(ui, (share and "+" .. Cfg.fmt(n) .. " みんなから" or "+" .. Cfg.fmt(n)), UDim2.fromOffset(220, 24), UDim2.fromOffset(66, share and 100 or 76), share and 16 or 22, share and Color3.fromRGB(140, 230, 255) or GOLD, nil, share and JFONT or FONT)
	l.TextXAlignment = Enum.TextXAlignment.Left
	TweenService:Create(l, TweenInfo.new(1.1, Enum.EasingStyle.Quad), { Position = l.Position - UDim2.fromOffset(0, 26), TextTransparency = 1 }):Play()
	TweenService:Create(l.UIStroke, TweenInfo.new(1.1), { Transparency = 1 }):Play()
	task.delay(1.2, function()
		l:Destroy()
	end)
	local sc = coinIc:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	sc.Parent = coinIc
	sc.Scale = 1.25
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- ================= 右下：ドンッ！ボタン（ジャンプの 左どなり） =================
local pushB, pushL, pushH = btn(ui, "ドンッ！", UDim2.fromOffset(118, 118), UDim2.new(1, -150, 1, -40), Color3.fromRGB(255, 120, 60), Vector2.new(1, 1), 30)
pushL.TextColor3 = CREAM
for _, o in { pushB, pushH:FindFirstChildOfClass("Frame") } do
	local c = o and o:FindFirstChildOfClass("UICorner")
	if c then
		c.CornerRadius = UDim.new(0.5, 0)
	end
end
local cdRing = frame(pushB, UDim2.new(1, -24, 0, 8), UDim2.new(0.5, 0, 1, -22), CREAM, Vector2.new(0.5, 0))
round(cdRing, 4)
cdRing.BackgroundTransparency = 0.2
local hint = txt(ui, "コインを 手前の ふちへ 押し出そう！　E キー / クリック / ボタンで ドンッ！", UDim2.fromOffset(560, 18), UDim2.new(0.5, 0, 1, -12), 13, CREAM, Vector2.new(0.5, 1))
hint.TextTransparency = 0.15

-- ================= 右：メニュー =================
local function tile(icon: string, text: string, y: number, col: Color3): TextButton
	local b, l = btn(ui, "", UDim2.fromOffset(72, 72), UDim2.new(1, -14, 0.5, y), col, Vector2.new(1, 0.5))
	img(b, icon, UDim2.fromOffset(46, 46), UDim2.new(0.5, 0, 0, 4), Vector2.new(0.5, 0))
	local t = txt(b, text, UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 1, -21), 14)
	_ = l
	_ = t
	return b
end
local upB = tile("ic_shop", "強化", -100, Color3.fromRGB(90, 170, 255))
local rbB = tile("ic_rebirth", "転生", -16, Color3.fromRGB(200, 120, 255))
local sndB = tile("ic_snd", "音", 68, Color3.fromRGB(110, 110, 150))
local upDot = frame(upB, UDim2.fromOffset(18, 18), UDim2.new(1, -4, 0, -4), Color3.fromRGB(255, 70, 70), Vector2.new(0.5, 0.5))
round(upDot, 9)
stroke(upDot, 2, CREAM)
upDot.Visible = false

-- ================= 強化パネル =================
local dim = Instance.new("TextButton")
dim.Text = ""
dim.AutoButtonColor = false
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.Size = UDim2.fromScale(1, 1)
dim.Visible = false
dim.ZIndex = 5
dim.Parent = ui

local panel = frame(ui, UDim2.fromOffset(660, 400), UDim2.fromScale(0.5, 0.52), NAVY, Vector2.new(0.5, 0.5))
panel.Visible = false
panel.ZIndex = 6
round(panel, 22)
stroke(panel, 4, GOLD)
grad(panel, NAVY2, NAVY)
local panelS = Instance.new("UIScale")
panelS.Parent = panel
local panelT = txt(panel, "強化", UDim2.new(1, -120, 0, 40), UDim2.fromOffset(24, 10), 28, GOLD)
panelT.TextXAlignment = Enum.TextXAlignment.Left
local closeB = btn(panel, "×", UDim2.fromOffset(48, 48), UDim2.new(1, -12, 0, 10), Color3.fromRGB(230, 80, 90), Vector2.new(1, 0), 28)
local body = frame(panel, UDim2.new(1, -36, 1, -76), UDim2.fromOffset(18, 62), NAVY)
body.BackgroundTransparency = 1

local mode = "" -- "up" / "rb"
local function openPanel(m: string)
	mode = m
	panel.Visible = true
	dim.Visible = true
	panelS.Scale = 0.85
	TweenService:Create(panelS, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	sfx("sfx_open", 0.5)
end
local function closePanel()
	panel.Visible = false
	dim.Visible = false
	mode = ""
end
closeB.MouseButton1Click:Connect(closePanel)
dim.MouseButton1Click:Connect(closePanel)

-- 強化カード
type Card = { buy: TextButton, buyL: TextLabel, lv: TextLabel, eff: TextLabel, k: string }
local cards: { Card } = {}
local upView = frame(body, UDim2.fromScale(1, 1), UDim2.new(), NAVY)
upView.BackgroundTransparency = 1
do
	local list = { { "pw", "💥", "ドンッ！で 押す 力が 強くなる。間かくも 短く" }, { "rg", "🌀", "ドンッ！が とどく はんいが 広がる" }, { "sp", "👟", "走る 速さが 上がる" }, { "cv", "✨", "コイン1まいの 価値が 上がる（山分けにも かかる）" } }
	for i, it in list do
		local k = it[1]
		local c = frame(upView, UDim2.fromOffset(150, 318), UDim2.fromOffset((i - 1) * 158, 0), CREAM)
		round(c, 18)
		stroke(c, 3)
		grad(c, Color3.new(1, 1, 1), Color3.fromRGB(235, 225, 205))
		local ic = txt(c, it[2], UDim2.fromOffset(70, 60), UDim2.new(0.5, 0, 0, 10), 46, CREAM, Vector2.new(0.5, 0), Enum.Font.GothamBold)
		ic.UIStroke.Enabled = false
		local nm = txt(c, Cfg.UP[k].name, UDim2.new(1, -12, 0, 28), UDim2.fromOffset(6, 74), 17, NAVY)
		nm.UIStroke.Enabled = false
		local lv = txt(c, "Lv 0", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 102), 17, PINK, nil, FONT)
		lv.UIStroke.Enabled = false
		local ds = txt(c, it[3], UDim2.new(1, -16, 0, 48), UDim2.fromOffset(8, 128), 12, Color3.fromRGB(90, 80, 120))
		ds.UIStroke.Enabled = false
		local effBox = frame(c, UDim2.new(1, -20, 0, 54), UDim2.fromOffset(10, 180), NAVY)
		round(effBox, 12)
		local eff = txt(effBox, "", UDim2.new(1, -10, 1, -6), UDim2.fromOffset(5, 3), 14, CREAM)
		local buy, buyL = btn(c, "", UDim2.new(1, -16, 0, 56), UDim2.new(0.5, 0, 1, -14), GREEN, Vector2.new(0.5, 1), 18)
		buy.MouseButton1Click:Connect(function()
			ev:FireServer({ t = "buy", k = k })
		end)
		table.insert(cards, { buy = buy, buyL = buyL, lv = lv, eff = eff, k = k })
	end
end

-- 転生
local rbView = frame(body, UDim2.fromScale(1, 1), UDim2.new(), NAVY)
rbView.BackgroundTransparency = 1
local rbInfo = txt(rbView, "", UDim2.new(1, 0, 0, 120), UDim2.fromOffset(0, 6), 19, CREAM)
local rbTrack = frame(rbView, UDim2.new(1, -60, 0, 30), UDim2.fromOffset(30, 150), Color3.fromRGB(18, 12, 44))
round(rbTrack, 15)
stroke(rbTrack, 3, GOLD)
local rbFill = frame(rbTrack, UDim2.fromScale(0, 1), UDim2.new(), Color3.new(1, 1, 1))
round(rbFill, 15)
local rbG = grad(rbFill, Color3.fromRGB(200, 120, 255), Color3.fromRGB(255, 140, 220), 0)
_ = rbG
local rbPct = txt(rbTrack, "", UDim2.fromScale(1, 1), UDim2.new(), 15, CREAM, nil, FONT)
local rbGo, rbGoL = btn(rbView, "転生する", UDim2.fromOffset(260, 64), UDim2.new(0.5, 0, 1, -10), Color3.fromRGB(200, 120, 255), Vector2.new(0.5, 1), 24)
local rbWarn = txt(rbView, "コインと 強化は 0に もどります。転生の回数は ずっと のこります。", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 196), 14, Color3.fromRGB(255, 200, 200))
_ = rbWarn
local rbArm = 0
rbGo.MouseButton1Click:Connect(function()
	if S.c < Cfg.rebirthNeed(S.rb) then
		sfx("sfx_tap", 0.4, 0.7)
		return
	end
	if os.clock() - rbArm > 3 then
		rbArm = os.clock()
		rbGoL.Text = "もう一度 おして 決定"
		rbGo.BackgroundColor3 = Color3.fromRGB(230, 70, 120)
		return
	end
	rbArm = 0
	ev:FireServer({ t = "rebirth" })
end)

local function fmtSec(x: number): string
	return string.format("%.2f秒", x)
end

local function refresh()
	coinL.Text = Cfg.fmt(shown)
	rbL.Text = S.rb > 0 and string.format("転生 %d回　コインの価値 ×%.1f", S.rb, 1 + 0.5 * S.rb) or ""
	-- 強化カード
	local canAny = false
	for _, c in cards do
		local k = c.k
		local lv = (S :: any)[k] :: number
		local mx = Cfg.UP[k].max
		c.lv.Text = "Lv " .. lv .. " / " .. mx
		local nx = math.min(lv + 1, mx)
		if k == "pw" then
			c.eff.Text = "強さ " .. Cfg.pushPower(lv) .. "・" .. fmtSec(Cfg.pushCooldown(lv)) .. "\n→ " .. Cfg.pushPower(nx) .. "・" .. fmtSec(Cfg.pushCooldown(nx))
		elseif k == "rg" then
			c.eff.Text = string.format("広さ %.1f\n→ %.1f", Cfg.pushRange(lv), Cfg.pushRange(nx))
		elseif k == "sp" then
			c.eff.Text = string.format("速さ %.1f\n→ %.1f", Cfg.walkSpeed(lv), Cfg.walkSpeed(nx))
		else
			c.eff.Text = "1まい " .. Cfg.fmt(Cfg.value(lv, S.rb)) .. "\n→ " .. Cfg.fmt(Cfg.value(nx, S.rb))
		end
		if lv >= mx then
			c.buyL.Text = "さいだい！"
			c.buy.BackgroundColor3 = GREY
		else
			local cost = Cfg.cost(k, lv)
			c.buyL.Text = "🪙 " .. Cfg.fmt(cost)
			local ok = S.c >= cost
			c.buy.BackgroundColor3 = ok and GREEN or GREY
			canAny = canAny or ok
		end
	end
	upDot.Visible = canAny
	-- 転生
	local need = Cfg.rebirthNeed(S.rb)
	rbInfo.Text = string.format("いま %d回 転生\n\n転生すると コインの価値が ずっと ×%.1f → ×%.1f\n必要：コイン %s", S.rb, 1 + 0.5 * S.rb, 1 + 0.5 * (S.rb + 1), Cfg.fmt(need))
	local f = math.clamp(S.c / need, 0, 1)
	rbFill.Size = UDim2.fromScale(f, 1)
	rbPct.Text = Cfg.fmt(math.min(S.c, need)) .. " / " .. Cfg.fmt(need)
	if os.clock() - rbArm > 3 then
		rbGoL.Text = f >= 1 and "転生する" or "コインが たりない"
		rbGo.BackgroundColor3 = f >= 1 and Color3.fromRGB(200, 120, 255) or GREY
	end
	upView.Visible = mode == "up"
	rbView.Visible = mode == "rb"
	panelT.Text = mode == "rb" and "転生" or "強化"
end

upB.MouseButton1Click:Connect(function()
	openPanel("up")
	refresh()
end)
rbB.MouseButton1Click:Connect(function()
	openPanel("rb")
	refresh()
end)
sndB.MouseButton1Click:Connect(function()
	muted = not muted
	bgm.Volume = muted and 0 or (feverWas and 0 or 0.25)
	bgmF.Volume = muted and 0 or (feverWas and 0.35 or 0)
	local i = sndB:FindFirstChildOfClass("ImageLabel")
	if i then
		i.Image = muted and Img.ic_sndoff or Img.ic_snd
	end
end)
-- ================= ドンッ！ =================
local function tryPush()
	local t = os.clock()
	if t - lastPush < Cfg.pushCooldown(S.pw) then
		return
	end
	lastPush = t
	ev:FireServer({ t = "push" })
	sfx("sfx_throw", 0.45, 0.8 + math.random() * 0.1)
	local sc = pushB:FindFirstChildOfClass("UIScale")
	if sc then
		sc.Scale = 0.85
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end
pushB.MouseButton1Down:Connect(tryPush)
UIS.InputBegan:Connect(function(input, gp)
	if gp or panel.Visible then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonX or input.UserInputType == Enum.UserInputType.MouseButton1 then
		tryPush()
	end
end)

-- ================= 受けとり =================
local shake = 0

local burstAt = Instance.new("Attachment")
burstAt.Parent = workspace.Terrain
local burst = Instance.new("ParticleEmitter")
burst.Texture = Img.fxSpark
burst.Rate = 0
burst.Lifetime = NumberRange.new(0.4, 0.9)
burst.Speed = NumberRange.new(10, 18)
burst.SpreadAngle = Vector2.new(35, 35)
burst.EmissionDirection = Enum.NormalId.Top
burst.Acceleration = Vector3.new(0, -40, 0)
burst.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0) })
burst.LightEmission = 1
burst.Color = ColorSequence.new(GOLD, CREAM)
burst.Parent = burstAt

-- 大きい 文字の 演出
local function bigBanner(a: string, b: string, col: Color3)
	local f = frame(ui, UDim2.fromOffset(700, 130), UDim2.fromScale(0.5, 0.4), NAVY, Vector2.new(0.5, 0.5))
	f.BackgroundTransparency = 1
	local t1 = txt(f, a, UDim2.new(1, 0, 0, 80), UDim2.new(), 64, col, nil, JFONT)
	local t2 = txt(f, b, UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 84), 26, CREAM)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = f
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(1.8, function()
		TweenService:Create(sc, TweenInfo.new(0.3), { Scale = 1.3 }):Play()
		TweenService:Create(t1, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(t2, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(t1.UIStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		TweenService:Create(t2.UIStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
		task.delay(0.35, function()
			f:Destroy()
		end)
	end)
end

-- 画面のふちを 光らせる（大なだれ中）
local edge = frame(gui, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1))
edge.BackgroundTransparency = 1
local edgeS = Instance.new("UIStroke")
edgeS.Thickness = 14
edgeS.Transparency = 1
edgeS.Color = GOLD
edgeS.Parent = edge
local edgeG = Instance.new("UIGradient")
edgeG.Color = RAINBOW
edgeG.Parent = edgeS

-- ドンッ！の 衝撃波（自分も ほかの人も 見える）
local function pushFx(m: any)
	local pos = Vector3.new(m.x, m.y - 2.6, m.z)
	local dir = Vector3.new(m.dx, 0, m.dz)
	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = m.u == me.UserId and Color3.fromRGB(255, 170, 80) or Color3.fromRGB(140, 200, 255)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.3, 4, 4)
	ring.CFrame = CFrame.new(pos + dir * (m.r * 0.35)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace
	local d = m.r * 2
	TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = Vector3.new(0.3, d, d), Transparency = 1 }):Play()
	task.delay(0.4, function()
		ring:Destroy()
	end)
	burstAt.WorldPosition = pos + dir * 4
	burst:Emit(m.n > 0 and 14 or 6)
	if m.u == me.UserId and m.n > 0 then
		shake = math.max(shake, 0.25)
	end
end

local coinSndT = 0
ev.OnClientEvent:Connect(function(m: any)
	if type(m) ~= "table" then
		return
	end
	if m.t == "me" then
		local firstC = S.c == 0 and shown == 0
		for k, v in m do
			if k ~= "t" then
				(S :: any)[k] = v
			end
		end
		if firstC then
			shown = S.c
		end
		refresh()
	elseif m.t == "gain" then
		S.c = m.c
		if m.own > 0 then
			popGain(m.own, false)
		end
		if m.share >= 1 then
			popGain(m.share, true)
		end
		local t = os.clock()
		if t - coinSndT > 0.12 then
			coinSndT = t
			sfx("sfx_coin", 0.35, 0.95 + math.random() * 0.2)
		end
		refresh()
	elseif m.t == "fx" then
		for _, e in m.l do
			burstAt.WorldPosition = Vector3.new(e[1], Cfg.Y0 - 3, Cfg.FRONT + 3)
			burst:Emit(e[2] == 1 and 4 or 25)
			if e[2] ~= 1 then
				sfx("sfx_gold", 0.6)
				shake = math.max(shake, 0.5)
			end
		end
	elseif m.t == "orb" then
		bigBanner("にじ玉！", m.who .. " さんの にじ玉で みんなに ボーナス", Color3.fromRGB(255, 150, 230))
		sfx("sfx_hanabi", 0.7)
	elseif m.t == "fever" then
		bigBanner("大なだれ！", "コインの価値 ×" .. Cfg.FEVER_MUL .. "　空から コインが ふってくる！", GOLD)
		sfx("sfx_burst", 0.8)
		shake = 1.2
	elseif m.t == "bought" then
		sfx("sfx_tierup", 0.6)
		toast(Cfg.UP[m.k].name .. " が Lv " .. m.lv .. " に なった！", Color3.fromRGB(150, 255, 160))
	elseif m.t == "reborn" then
		closePanel()
		bigBanner("転生！", string.format("コインの価値 ずっと ×%.1f", 1 + 0.5 * m.rb), Color3.fromRGB(220, 150, 255))
		sfx("sfx_perfect", 0.8)
		shown = 0
	elseif m.t == "msg" then
		toast(m.s, Color3.fromRGB(220, 190, 255))
	elseif m.t == "push" then
		pushFx(m)
	elseif m.t == "fell" then
		toast("落ちちゃった！ スタート台から もう一度", Color3.fromRGB(255, 200, 200))
		sfx("sfx_tap", 0.5, 0.6)
	elseif m.t == "chest" then
		bigBanner("巨大な 宝箱！", "みんなで 押して 手前に 落とそう！ 押した人 全員に ボーナス", Color3.fromRGB(255, 190, 90))
		sfx("sfx_open", 0.7)
	elseif m.t == "chestGot" then
		bigBanner("宝箱 ゲット！", (m.who ~= "" and m.who .. " さん ナイス！" or "みんなに ボーナス！"), GOLD)
		sfx("sfx_hanabi", 0.8)
		shake = 1
	end
end)

-- ================= 毎フレーム =================
local bulbsL: { BasePart } = {}
local stars: { BasePart } = {}
local function scan(d: Instance)
	if d:IsA("BasePart") and d.Name == "Bulb" then
		table.insert(bulbsL, d)
	elseif d:IsA("BasePart") and d.Name == "Star" then
		table.insert(stars, d)
	end
end
for _, d in root:GetDescendants() do
	scan(d)
end
root.DescendantAdded:Connect(scan)
local coinsF = root:WaitForChild("Coins")
local bulbT = 0
local riserT = 0

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	-- 数字を なめらかに
	if shown ~= S.c then
		local d = S.c - shown
		shown = math.abs(d) < 1 and S.c or shown + d * math.min(1, dt * 8)
		coinL.Text = Cfg.fmt(shown)
	end
	-- ドンッ！の クールダウン
	local f = math.clamp((t - lastPush) / Cfg.pushCooldown(S.pw), 0, 1)
	cdRing.Size = UDim2.new(f, -24 * f, 0, 8)
	pushB.BackgroundColor3 = f >= 1 and Color3.fromRGB(255, 120, 60) or Color3.fromRGB(170, 110, 90)
	-- ゲージ
	local g = (root:GetAttribute("Gauge") :: number? or 0) / Cfg.GAUGE_MAX
	local fe = root:GetAttribute("FeverEnd") :: number? or 0
	local left = fe - workspace:GetServerTimeNow()
	local fever = left > 0
	if fever then
		gFill.Size = UDim2.fromScale(math.clamp(left / Cfg.FEVER_TIME, 0, 1), 1)
		gGrad.Color = RAINBOW
		gGrad.Offset = Vector2.new((t * 0.6) % 1 - 0.5, 0)
		gTitle.Text = "大なだれ中！ コイン ×" .. Cfg.FEVER_MUL
		gPct.Text = string.format("のこり %d秒", math.ceil(left))
		edgeS.Transparency = 0.25 + 0.2 * math.sin(t * 8)
		edgeG.Rotation = (t * 120) % 360
	else
		gFill.Size = UDim2.fromScale(math.max(g, 0.001), 1)
		gGrad.Color = NORMAL
		gGrad.Offset = Vector2.zero
		gTitle.Text = "大なだれゲージ"
		gPct.Text = math.floor(g * 100) .. "%"
		edgeS.Transparency = 1
		if g >= 0.9 and t - riserT > 6 then
			riserT = t
			sfx("sfx_riser", 0.35)
		end
	end
	if fever ~= feverWas then
		feverWas = fever
		if not muted then
			TweenService:Create(bgm, TweenInfo.new(0.8), { Volume = fever and 0 or 0.25 }):Play()
			TweenService:Create(bgmF, TweenInfo.new(0.8), { Volume = fever and 0.35 or 0 }):Play()
		end
		if fever then
			bgmF:Play()
		else
			task.delay(1, function()
				if not feverWas then
					bgmF:Stop()
				end
			end)
		end
	end
	-- 電球
	bulbT += dt
	if bulbT > (fever and 0.06 or 0.18) then
		bulbT = 0
		local step = math.floor(t * (fever and 16 or 5))
		for _, b in bulbsL do
			local i = b:GetAttribute("I") :: number? or 0
			if fever then
				b.Color = Color3.fromHSV(((i * 0.07) + t * 0.8) % 1, 0.6, 1)
			else
				b.Color = (i + step) % 4 == 0 and GOLD or CREAM
			end
		end
		for i, s in stars do
			s.CFrame = CFrame.new(s.Position) * CFrame.Angles(0, t * 0.8 + i, math.rad(45))
		end
	end
	-- にじ玉の 色
	for _, c in coinsF:GetChildren() do
		if c.Name == "Orb" and c:IsA("BasePart") then
			c.Color = Color3.fromHSV((t * 0.5) % 1, 0.55, 1)
		end
	end
	-- ゆれ（ドンッ！・宝箱）
	if shake > 0 then
		shake = math.max(0, shake - dt * 1.6)
		local h = cam.CFrame
		cam.CFrame = h * CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
	end
end)

-- 背面パネルの モニター演出
task.spawn(function()
	local Mon = require(script:WaitForChild("Monitor") :: ModuleScript) :: any
	Mon.start({ root = root, ev = ev, Cfg = Cfg, Img = Img, sfx = sfx })
end)

-- 少し ようすを 見てから あいさつ
task.delay(2, function()
	toast("ようこそ 小人さん！ 台へ 飛びおりて コインを 押し出そう", GOLD)
end)
