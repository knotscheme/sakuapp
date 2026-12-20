-- レザーファクトリー 画面（ClientController）
-- 所持金・もちもの・次にやること・道具屋／染め／作る の画面・ふわふわ銃・演出・音
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("GameConfig"))
local Img = require(Shared:WaitForChild("Img"))
local Snd = require(Shared:WaitForChild("Snd"))
local R = require(Shared:WaitForChild("Remotes"))
local me = Players.LocalPlayer
local cam = workspace.CurrentCamera
local mouse = me:GetMouse()

local BROWN = Color3.fromRGB(70, 44, 32)
local BROWN2 = Color3.fromRGB(110, 72, 48)
local GOLD = Color3.fromRGB(255, 196, 64)
local CREAM = Color3.fromRGB(255, 246, 225)
local GREEN = Color3.fromRGB(90, 200, 110)
local PINK = Color3.fromRGB(255, 120, 160)
local GREY = Color3.fromRGB(150, 140, 130)
local JFONT = Enum.Font.GothamBlack

local S = { money = 0, earned = 0, made = 0, likes = 0, cash = 0, inv = {}, up = {}, dye = "br", prod = "kc", slot = 0, busy = nil, disp = {} }
for _, k in Cfg.UP_ORDER do
	S.up[k] = 0
end
local shownMoney = 0
local muted = false
local lastShot = 0
local order = nil

-- ================= 音 =================
local function sfx(name, vol, pitch)
	if muted then
		return
	end
	local id = Snd[name]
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
	Debris:AddItem(s, 6)
end

local bgm = Instance.new("Sound")
bgm.SoundId = Snd.bgm_main
bgm.Looped = true
bgm.Volume = 0.22
bgm.Parent = SoundService
bgm:Play()

-- ================= 画面の 道具 =================
local gui = Instance.new("ScreenGui")
gui.Name = "LeatherUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = me:WaitForChild("PlayerGui")

-- 900×500 を 基準に 拡大縮小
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

local function round(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o, th, col)
	local s = Instance.new("UIStroke")
	s.Thickness = th
	s.Color = col or BROWN
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
local function grad(o, a, b, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(a, b)
	g.Rotation = rot or 90
	g.Parent = o
	return g
end
local function frame(parent, size, pos, col, anchor)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = col
	f.AnchorPoint = anchor or Vector2.zero
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end
local function txt(parent, text, size, pos, ts, col, anchor)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.AnchorPoint = anchor or Vector2.zero
	l.Text = text
	l.TextSize = ts
	l.TextColor3 = col or CREAM
	l.Font = JFONT
	l.TextWrapped = true
	l.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = math.max(1.5, ts / 9)
	s.Color = BROWN
	s.Parent = l
	return l
end
local function img(parent, key, size, pos, anchor)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = Img[key] or ""
	i.Size = size
	i.Position = pos
	i.AnchorPoint = anchor or Vector2.zero
	i.ScaleType = Enum.ScaleType.Fit
	i.Parent = parent
	return i
end
local function squish(b)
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
-- 革の ボタン（緑＝できる、茶＝ふつう、灰色＝できない）
local function btnLook(im, col)
	if col == GREEN then
		im.Image = Img.uiBtnGreen
		im.ImageColor3 = Color3.new(1, 1, 1)
	elseif col == GREY then
		im.Image = Img.uiBtnBrown
		im.ImageColor3 = Color3.fromRGB(160, 150, 145)
	else
		im.Image = Img.uiBtnBrown
		im.ImageColor3 = Color3.new(1, 1, 1)
	end
end
local function btn(parent, text, size, pos, col, anchor, ts)
	local holder = frame(parent, size, pos, Color3.new(), anchor)
	holder.BackgroundTransparency = 1
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = col
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(1, 1)
	b.Parent = holder
	local im = Instance.new("ImageLabel")
	im.Name = "Look"
	im.BackgroundTransparency = 1
	im.Size = UDim2.fromScale(1, 1)
	im.ScaleType = Enum.ScaleType.Slice
	im.SliceCenter = Rect.new(66, 58, 360, 100)
	im.SliceScale = math.clamp((size.Y.Offset > 0 and size.Y.Offset or 48) / 170, 0.15, 1)
	im.Parent = b
	btnLook(im, col)
	local l = txt(b, text, UDim2.fromScale(1, 1), UDim2.new(), ts or 20)
	l.ZIndex = 2
	squish(b)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		btnLook(im, b.BackgroundColor3)
	end)
	return b, l, holder
end
local function panel(parent, size, pos, anchor)
	local f = Instance.new("ImageLabel")
	f.Image = Img.uiPanel
	f.ScaleType = Enum.ScaleType.Slice
	f.SliceCenter = Rect.new(56, 52, 396, 182)
	f.SliceScale = 0.7
	f.BackgroundTransparency = 1
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.zero
	f.Parent = parent
	return f
end
-- カードの 見た目：上が 明るい グラデーション＋こげ茶の ふち
local function cardLook(f, on)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190))
	g.Rotation = 90
	g.Parent = f
	if not on then
		stroke(f, 2, Color3.fromRGB(60, 36, 24))
	end
end
-- 文字を 枠に おさめる（大きさの 上限つき）
local function fitText(l, max)
	l.TextScaled = true
	l.TextWrapped = true
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	return l
end

local verL = txt(ui, "v9", UDim2.fromOffset(40, 12), UDim2.new(0, 6, 1, -4), 9, CREAM, Vector2.new(0, 1))
verL.TextXAlignment = Enum.TextXAlignment.Left
verL.TextTransparency = 0.45

-- ================= 左上：お金・もちもの（小さく まとめる） =================
local moneyBox = Instance.new("ImageLabel")
moneyBox.Image = Img.uiBtnBrown
moneyBox.ScaleType = Enum.ScaleType.Slice
moneyBox.SliceCenter = Rect.new(66, 58, 360, 100)
moneyBox.SliceScale = 0.26
moneyBox.BackgroundTransparency = 1
moneyBox.Size = UDim2.fromOffset(176, 42)
moneyBox.Position = UDim2.fromOffset(12, 8)
moneyBox.Parent = ui
img(moneyBox, "lfCoin", UDim2.fromOffset(36, 36), UDim2.new(0, 4, 0.5, 0), Vector2.new(0, 0.5))
local moneyL = txt(moneyBox, "0", UDim2.new(1, -54, 1, 0), UDim2.fromOffset(46, 0), 25, GOLD)
moneyL.TextXAlignment = Enum.TextXAlignment.Left

local CHIPS = { { k = "H", icon = "icHide" }, { k = "L", icon = "icLeather" }, { k = "F", icon = "icDyed" }, { k = "P", icon = "icGoods" } }
local rowL = {}
for i, c in CHIPS do
	local f = frame(ui, UDim2.fromOffset(50, 30), UDim2.fromOffset(14 + (i - 1) * 54, 56), BROWN)
	f.BackgroundTransparency = 0.15
	round(f, 15)
	stroke(f, 2, Color3.fromRGB(60, 36, 24))
	img(f, c.icon, UDim2.fromOffset(34, 34), UDim2.new(0, -6, 0.5, 0), Vector2.new(0, 0.5))
	local l = txt(f, "0", UDim2.new(1, -26, 1, 0), UDim2.fromOffset(24, 0), 17, CREAM)
	rowL[c.k] = { n = l, bg = f, icon = "" }
end

-- ================= 上：次に やること・ボス =================
local guide = Instance.new("ImageLabel")
guide.Image = Img.uiBtnBrown
guide.ScaleType = Enum.ScaleType.Slice
guide.SliceCenter = Rect.new(66, 58, 360, 100)
guide.SliceScale = 0.24
guide.BackgroundTransparency = 1
guide.Size = UDim2.fromOffset(440, 38)
guide.AnchorPoint = Vector2.new(0.5, 0)
guide.Position = UDim2.new(0.5, 0, 0, 8)
guide.Parent = ui
local guideL = txt(guide, "", UDim2.new(1, -30, 1, -6), UDim2.fromOffset(15, 3), 18, CREAM)
guideL.TextScaled = true
local gsz = Instance.new("UITextSizeConstraint")
gsz.MaxTextSize = 19
gsz.Parent = guideL
local bossBar = frame(ui, UDim2.fromOffset(240, 16), UDim2.new(0.5, 30, 0, 50), Color3.fromRGB(60, 30, 20), Vector2.new(0.5, 0))
round(bossBar, 8)
stroke(bossBar, 2, GOLD)
local bossFill = frame(bossBar, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 120, 90))
round(bossFill, 8)
local bossT = txt(bossBar, "👑 ボス", UDim2.fromOffset(70, 16), UDim2.new(0, -76, 0, 0), 15, GOLD)
bossT.TextXAlignment = Enum.TextXAlignment.Right
bossBar.Visible = false

-- ================= トースト（2つまで） =================
local toastHolder = frame(ui, UDim2.fromOffset(420, 80), UDim2.new(0.5, 0, 0, 72), Color3.new(), Vector2.new(0.5, 0))
toastHolder.BackgroundTransparency = 1
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Padding = UDim.new(0, 4)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = toastHolder
local TOASTCOL = {
	ok = Color3.fromRGB(60, 140, 80),
	info = BROWN2,
	rare = Color3.fromRGB(130, 80, 200),
	gold = Color3.fromRGB(200, 140, 20),
	boss = Color3.fromRGB(200, 60, 50),
}
local toastN = 0
local function toast(s, kind)
	toastN += 1
	local f = frame(toastHolder, UDim2.fromOffset(410, 32), UDim2.new(), TOASTCOL[kind or "info"] or BROWN2)
	f.LayoutOrder = toastN
	f.BackgroundTransparency = 0.05
	round(f, 16)
	stroke(f, 2, CREAM)
	cardLook(f, true)
	local l = txt(f, s, UDim2.new(1, -18, 1, -4), UDim2.fromOffset(9, 2), 16, CREAM)
	l.TextScaled = true
	local sz = Instance.new("UITextSizeConstraint")
	sz.MaxTextSize = 17
	sz.Parent = l
	local frames = {}
	for _, c in toastHolder:GetChildren() do
		if c:IsA("Frame") then
			table.insert(frames, c)
		end
	end
	table.sort(frames, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #frames > 2 do
		table.remove(frames, 1):Destroy()
	end
	task.delay(3.2, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			task.wait(0.35)
			f:Destroy()
		end
	end)
end

-- ================= 右：道具屋ボタンだけ =================
local shopB = Instance.new("ImageButton")
shopB.Image = Img.uiShop
shopB.BackgroundTransparency = 1
shopB.Size = UDim2.fromOffset(70, 70)
shopB.AnchorPoint = Vector2.new(1, 0.5)
shopB.Position = UDim2.new(1, -12, 0.5, -70)
shopB.Parent = ui
squish(shopB)
local shopL = txt(shopB, "道具屋", UDim2.new(1, 10, 0, 18), UDim2.new(0.5, 0, 1, -6), 14, CREAM, Vector2.new(0.5, 0))
local muteB, muteL = btn(ui, "🔊", UDim2.fromOffset(34, 34), UDim2.new(1, -12, 0, 8), BROWN2, Vector2.new(1, 0), 16)
muteB.MouseButton1Click:Connect(function()
	muted = not muted
	muteL.Text = muted and "🔇" or "🔊"
	bgm.Volume = muted and 0 or 0.22
end)

-- ================= モーダル（道具屋・染め・作る） =================
-- 画面ぜんぶ（上の Roblox ボタンの 帯や 左右の すきまも）を 暗くする 専用の 層
local mgui = Instance.new("ScreenGui")
mgui.Name = "LeatherModal"
mgui.ResetOnSpawn = false
mgui.IgnoreGuiInset = true
pcall(function()
	mgui.ScreenInsets = Enum.ScreenInsets.None
end)
mgui.ClipToDeviceSafeArea = false
mgui.DisplayOrder = 10
mgui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
mgui.Parent = me.PlayerGui
local dim = frame(mgui, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(0, 0, 0))
dim.BackgroundTransparency = 0.45
dim.Visible = false
-- パネルは ふだんの 画面と 同じ 大きさの わくに 置く（安全な 範囲の 中）
local mui = Instance.new("Frame")
mui.BackgroundTransparency = 1
mui.Parent = mgui
local muis = Instance.new("UIScale")
muis.Parent = mui
local function mfit()
	local k = uis.Scale
	mui.Size = UDim2.fromOffset(ui.AbsoluteSize.X / k, ui.AbsoluteSize.Y / k)
	mui.Position = UDim2.fromOffset(ui.AbsolutePosition.X - mgui.AbsolutePosition.X, ui.AbsolutePosition.Y - mgui.AbsolutePosition.Y)
	muis.Scale = k
end
ui:GetPropertyChangedSignal("AbsoluteSize"):Connect(mfit)
ui:GetPropertyChangedSignal("AbsolutePosition"):Connect(mfit)
mgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(mfit)
mfit()
local modal = nil
local function closeModal()
	if modal then
		modal:Destroy()
		modal = nil
	end
	dim.Visible = false
end
local function openModal(title, w, h)
	closeModal()
	sfx("sfx_open", 0.45)
	dim.Visible = true
	mfit()
	local p = panel(mui, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 0, 8 + h / 2), Vector2.new(0.5, 0.5))
	p.ZIndex = 6
	p.Active = true
	txt(p, title, UDim2.new(1, -80, 0, 40), UDim2.fromOffset(40, 10), 27, GOLD)
	local x = Instance.new("ImageButton")
	x.Image = Img.uiClose
	x.BackgroundTransparency = 1
	x.Size = UDim2.fromOffset(46, 46)
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -8, 0, 8)
	x.ZIndex = 3
	x.Parent = p
	squish(x)
	x.MouseButton1Click:Connect(closeModal)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.7
	sc.Parent = p
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	modal = p
	return p
end
dim.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		-- パネルの 外を 押したときだけ 閉じる
		if modal then
			local p, sz = modal.AbsolutePosition, modal.AbsoluteSize
			local x, y = i.Position.X, i.Position.Y
			if x >= p.X and x <= p.X + sz.X and y >= p.Y and y <= p.Y + sz.Y then
				return
			end
		end
		closeModal()
	end
end)
dim.Active = true

local function counts()
	local c = { H = 0, L = 0, F = 0, P = 0 }
	for k, n in S.inv do
		local p = Cfg.parse(k)
		if p then
			c[p.s] += n
		end
	end
	return c
end

-- --- 道具屋 ---
local shopCards = {}
local function refreshShop()
	for k, c in shopCards do
		local lv = S.up[k] or 0
		local def = Cfg.UP[k]
		c.lv.Text = def.max > 1 and ("Lv " .. lv .. " / " .. def.max) or (lv > 0 and "もってる！" or "")
		if lv >= def.max then
			c.now.Text = "✅ " .. Cfg.upEffect(k, lv)
			c.nxt.Text = "最大！"
			c.b.BackgroundColor3 = GREY
			c.bl.Text = "MAX"
		else
			c.now.Text = (def.max > 1 and lv > 0) and ("いま：" .. Cfg.upEffect(k, lv)) or ""
			c.nxt.Text = "→ " .. Cfg.upEffect(k, lv + 1)
			local cost = def.cost(lv)
			c.bl.Text = "💰" .. Cfg.fmt(cost)
			c.b.BackgroundColor3 = S.money >= cost and GREEN or GREY
		end
	end
end
-- 強化の アイコン（絵が まだ ないものは 絵文字）
local UP_IMG = { tub = "icTan", dye = "icDye", machine = "icSew", gun = "icGun", knife = "icKnife", bench2 = "icBench", shelf = "icShelf", ad = "icAd", belt1 = "icBelt", belt2 = "icBelt", belt3 = "icBelt", appr = "icAppr", clerk = "icClerk" }
local shopTab = "tool"
local function openShop()
	local p = openModal("道具屋", 780, 400)
	img(p, "uiShop", UDim2.fromOffset(40, 40), UDim2.new(0.5, -82, 0, 10))
	local body = frame(p, UDim2.new(1, 0, 1, -54), UDim2.fromOffset(0, 54), BROWN)
	body.BackgroundTransparency = 1
	local function draw()
		body:ClearAllChildren()
		shopCards = {}
		-- タブ
		local tw = 150
		for i, t in Cfg.UP_TABS do
			local on = t.k == shopTab
			local b = btn(body, t.name, UDim2.fromOffset(tw, 38), UDim2.new(0.5, (i - 2.5) * (tw + 10), 0, 0), on and GREEN or BROWN2, Vector2.new(0.5, 0), on and 20 or 18)
			b.MouseButton1Click:Connect(function()
				if shopTab ~= t.k then
					sfx("sfx_tap", 0.4)
					shopTab = t.k
					draw()
				end
			end)
		end
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.new(1, -48, 1, -76)
		sf.Position = UDim2.fromOffset(24, 48)
		sf.BackgroundTransparency = 1
		sf.ScrollBarThickness = 8
		sf.BorderSizePixel = 0
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.CanvasSize = UDim2.new()
		sf.Parent = body
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingLeft = UDim.new(0, 2)
		pad.Parent = sf
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromOffset(352, 108)
		g.CellPadding = UDim2.fromOffset(10, 10)
		g.SortOrder = Enum.SortOrder.LayoutOrder
		g.Parent = sf
		for i, k in Cfg.UP_ORDER do
			local def = Cfg.UP[k]
			if def.cat == shopTab or (shopTab == "tool" and not def.cat) then
				local c = frame(sf, UDim2.new(), UDim2.new(), BROWN2)
				c.LayoutOrder = i
				round(c, 14)
				cardLook(c)
				local key = UP_IMG[k]
				if key and Img[key] then
					img(c, key, UDim2.fromOffset(62, 62), UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5))
				else
					txt(c, def.icon, UDim2.fromOffset(62, 62), UDim2.new(0, 8, 0.5, 0), 38, CREAM, Vector2.new(0, 0.5))
				end
				local nm = fitText(txt(c, def.name, UDim2.fromOffset(170, 26), UDim2.fromOffset(78, 6), 19, CREAM), 19)
				nm.TextXAlignment = Enum.TextXAlignment.Left
				local lv = txt(c, "", UDim2.fromOffset(120, 20), UDim2.fromOffset(78, 32), 15, GOLD)
				lv.TextXAlignment = Enum.TextXAlignment.Left
				local now = fitText(txt(c, "", UDim2.fromOffset(170, 22), UDim2.fromOffset(78, 54), 15, Color3.fromRGB(235, 225, 205)), 15)
				now.TextXAlignment = Enum.TextXAlignment.Left
				local nxt = fitText(txt(c, "", UDim2.fromOffset(170, 24), UDim2.fromOffset(78, 78), 16, Color3.fromRGB(170, 245, 170)), 16)
				nxt.TextXAlignment = Enum.TextXAlignment.Left
				local b, bl = btn(c, "", UDim2.fromOffset(96, 54), UDim2.new(1, -10, 0.5, 0), GREEN, Vector2.new(1, 0.5), 19)
				b.MouseButton1Click:Connect(function()
					sfx("sfx_tap", 0.4)
					R.Req:FireServer({ t = "buy", k = k })
				end)
				shopCards[k] = { lv = lv, now = now, nxt = nxt, b = b, bl = bl }
			end
		end
		refreshShop()
	end
	draw()
end
shopB.MouseButton1Click:Connect(openShop)

-- --- 染める（色と 枚数を えらぶ。えらんだ 分だけ 染める） ---
local function amountRow(p, y, have, unit, allLabel, onPick)
	local opts = { { 1, "1" .. unit }, { 5, "5" .. unit }, { 0, allLabel .. "（" .. have .. unit .. "）" } }
	local w = { 150, 150, 260 }
	local x = -(w[1] + w[2] + w[3] + 24) / 2
	for i, o in opts do
		local ok = have >= math.max(1, o[1])
		local b = btn(p, o[2], UDim2.fromOffset(w[i], 52), UDim2.new(0.5, x, 0, y), ok and GREEN or GREY, nil, 21)
		x += w[i] + 12
		if ok then
			b.MouseButton1Click:Connect(function()
				onPick(o[1])
			end)
		end
	end
end

local function openDye()
	local c = counts()
	local p = openModal("🎨 何色に 染める？", 740, 340)
	local sel = S.dye
	if not Cfg.COLOR[sel] or Cfg.COLOR[sel].lv > (S.up.dye or 0) then
		sel = "br"
	end
	local body = frame(p, UDim2.new(1, 0, 1, -50), UDim2.fromOffset(0, 50), BROWN)
	body.BackgroundTransparency = 1
	local function draw()
		body:ClearAllChildren()
		local cc = Cfg.COLOR[sel]
		txt(body, c.L > 0 and ("鞣し革 " .. c.L .. "枚。色を えらんで、何枚 染めるか きめてね") or "鞣し革が ないよ（色だけ えらべるよ）", UDim2.new(1, -60, 0, 24), UDim2.fromOffset(30, 0), 18, CREAM)
		for i, col in Cfg.COLORS do
			local x = 370 - (7 * 94 - 8) / 2 + (i - 1) * 94
			local open = col.lv <= (S.up.dye or 0)
			local on = col.k == sel
			local card = frame(body, UDim2.fromOffset(86, 124), UDim2.fromOffset(x, 32), open and BROWN2 or Color3.fromRGB(70, 60, 56))
			round(card, 14)
			cardLook(card, on)
			if on then
				stroke(card, 4, GOLD)
			end
			local sw = frame(card, UDim2.fromOffset(54, 54), UDim2.fromOffset(16, 8), col.rgb)
			round(sw, 27)
			stroke(sw, 3, on and GOLD or CREAM)
			txt(card, col.name, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 64), 20, CREAM)
			if open then
				txt(card, "×" .. col.mul, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 92), 18, GOLD)
				local b = Instance.new("TextButton")
				b.BackgroundTransparency = 1
				b.Text = ""
				b.Size = UDim2.fromScale(1, 1)
				b.Parent = card
				squish(b)
				b.MouseButton1Click:Connect(function()
					sfx("sfx_tap", 0.4)
					sel = col.k
					draw()
				end)
			else
				sw.BackgroundTransparency = 0.6
				txt(card, "🔒Lv" .. col.lv, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 92), 16, CREAM)
			end
		end
		if c.L > 0 then
			amountRow(body, 170, c.L, "枚", cc.name .. "で ぜんぶ", function(n)
				sfx("sfx_glow", 0.5)
				R.Req:FireServer({ t = "dye", col = sel, n = n })
				closeModal()
			end)
		else
			local b = btn(body, "いつもの色を " .. cc.name .. " に する", UDim2.fromOffset(320, 52), UDim2.new(0.5, 0, 0, 170), GREEN, Vector2.new(0.5, 0), 20)
			b.MouseButton1Click:Connect(function()
				sfx("sfx_glow", 0.5)
				R.Req:FireServer({ t = "dye", col = sel, n = 0 })
				closeModal()
			end)
		end
		txt(body, "ベルトで 流れてくる 革は「いつもの色」（最後に えらんだ色）で 染まるよ。ふつうの革が まれに 化けることも！", UDim2.new(1, -80, 0, 44), UDim2.fromOffset(40, 230), 15, CREAM)
	end
	draw()
end

-- --- 作る（どの革で・何を・何こ） ---
local PICON = { kc = "🔑", wl = "👛", lw = "👝", bg = "👜" }
local PIMG = { kc = "icKc", wl = "icWl", lw = "icLw", bg = "icBg" }
local function openCraft()
	local p = openModal("🧵 何を 作る？", 780, 384)
	local selProd = S.prod
	if not Cfg.PROD[selProd] or Cfg.PROD[selProd].mach > (S.up.machine or 0) then
		selProd = "kc"
	end
	local selKey = nil -- nil = おまかせ（いちばん いい革から）
	local body = frame(p, UDim2.new(1, 0, 1, -50), UDim2.fromOffset(0, 50), BROWN)
	body.BackgroundTransparency = 1
	local function draw()
		body:ClearAllChildren()
		if selKey and (S.inv[selKey] or 0) == 0 then
			selKey = nil
		end
		-- 完成革の 組（色・種類ごと）
		local groups = {}
		for k, n in S.inv do
			local q = Cfg.parse(k)
			if q and q.s == "F" and n > 0 then
				table.insert(groups, { k = k, n = n, q = q, val = Cfg.leatherValue(q.v, q.col) })
			end
		end
		table.sort(groups, function(a, b)
			return a.val > b.val
		end)
		local pr = Cfg.PROD[selProd]
		local can = 0
		for _, g in groups do
			if not selKey or g.k == selKey then
				can += math.floor(g.n / pr.need)
			end
		end
		txt(body, "どの革で？", UDim2.fromOffset(100, 36), UDim2.fromOffset(32, 0), 18, GOLD)
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.new(1, -176, 0, 42)
		sf.Position = UDim2.fromOffset(138, 0)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 4
		sf.ScrollingDirection = Enum.ScrollingDirection.X
		sf.AutomaticCanvasSize = Enum.AutomaticSize.X
		sf.CanvasSize = UDim2.new()
		sf.Parent = body
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Horizontal
		lay.Padding = UDim.new(0, 6)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = sf
		local function chip(order, label, col, on, fn)
			local cbtn = Instance.new("TextButton")
			cbtn.Text = ""
			cbtn.AutoButtonColor = false
			cbtn.BackgroundColor3 = on and Color3.fromRGB(150, 100, 60) or BROWN2
			cbtn.Size = UDim2.fromOffset(0, 34)
			cbtn.AutomaticSize = Enum.AutomaticSize.X
			cbtn.LayoutOrder = order
			cbtn.Parent = sf
			round(cbtn, 17)
			stroke(cbtn, on and 3 or 1.5, on and GOLD or CREAM)
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, col and 32 or 12)
			pad.PaddingRight = UDim.new(0, 12)
			pad.Parent = cbtn
			if col then
				local d = frame(cbtn, UDim2.fromOffset(22, 22), UDim2.new(0, -26, 0.5, 0), col, Vector2.new(0, 0.5))
				round(d, 11)
			end
			local l = txt(cbtn, label, UDim2.fromOffset(0, 34), UDim2.new(), 16, CREAM)
			l.AutomaticSize = Enum.AutomaticSize.X
			l.TextWrapped = false
			cbtn.MouseButton1Click:Connect(function()
				sfx("sfx_tap", 0.4)
				fn()
			end)
		end
		chip(0, "おまかせ", nil, selKey == nil, function()
			selKey = nil
			draw()
		end)
		for i, g in groups do
			local nm = (g.q.v ~= "n" and (Cfg.VARIANTS[g.q.v].name .. "・") or "") .. Cfg.COLOR[g.q.col].name .. " ×" .. g.n
			chip(i, nm, Cfg.lookColor(g.q.v, g.q.col), selKey == g.k, function()
				selKey = g.k
				draw()
			end)
		end
		-- 製品
		for i, d in Cfg.PRODUCTS do
			local x = 35 + (i - 1) * 180
			local open = d.mach <= (S.up.machine or 0)
			local on = d.k == selProd
			local card = frame(body, UDim2.fromOffset(172, 156), UDim2.fromOffset(x, 48), open and BROWN2 or Color3.fromRGB(70, 60, 56))
			round(card, 14)
			cardLook(card, on)
			if on then
				stroke(card, 4, GOLD)
			end
			img(card, PIMG[d.k], UDim2.fromOffset(48, 48), UDim2.new(0.5, 0, 0, 2), Vector2.new(0.5, 0))
			txt(card, d.name, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 50), 21, CREAM)
			txt(card, "革 ×" .. d.need .. "　" .. string.format("%.1f秒", Cfg.craftTime(d.k, S.up.machine or 0, S.up.knife or 0)), UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 77), 16, CREAM)
			txt(card, "💰" .. d.base .. "〜", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 100), 21, GOLD)
			if open then
				txt(card, on and "✔ えらんでる" or "タップで えらぶ", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 128), 16, Color3.fromRGB(170, 245, 170))
				local b = Instance.new("TextButton")
				b.BackgroundTransparency = 1
				b.Text = ""
				b.Size = UDim2.fromScale(1, 1)
				b.Parent = card
				squish(b)
				b.MouseButton1Click:Connect(function()
					sfx("sfx_tap", 0.4)
					selProd = d.k
					draw()
				end)
			else
				txt(card, "🔒 ミシンLv" .. d.mach, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 128), 16, CREAM)
			end
		end
		if can > 0 then
			amountRow(body, 214, can, "こ", "作れるだけ", function(n)
				sfx("sfx_glow", 0.5)
				R.Req:FireServer({ t = "craft", prod = selProd, key = selKey, n = n })
				closeModal()
			end)
		else
			txt(body, #groups > 0 and ("同じ色の 革が " .. pr.need .. "枚 いるよ") or "完成革が ないよ（染めて 干すと できる）", UDim2.new(1, -80, 0, 50), UDim2.fromOffset(40, 214), 19, CREAM)
		end
		local w = Cfg.rankWeights(S.up.knife or 0, S.up.machine or 0)
		local tot = 0
		for _, x in w do
			tot += x
		end
		local parts = {}
		for i = 2, 4 do
			if w[i] > 0 then
				table.insert(parts, Cfg.RANKS[i].name .. " " .. string.format("%.1f", w[i] / tot * 100) .. "%")
			end
		end
		txt(body, "ランクの 出やすさ：" .. table.concat(parts, "・") .. "（革包丁と ミシンで 上がる）", UDim2.new(1, -80, 0, 22), UDim2.fromOffset(40, 274), 16, CREAM)
		txt(body, "ベルトで 流れてくる 革は 最後に えらんだ 製品に なるよ", UDim2.new(1, -80, 0, 20), UDim2.fromOffset(40, 298), 14, Color3.fromRGB(255, 235, 190))
	end
	draw()
end

-- ================= 世界の 演出 =================
local fxFolder = Instance.new("Folder")
fxFolder.Name = "LocalFx"
fxFolder.Parent = workspace

local function anchorAt(pos)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = fxFolder
	return p
end

-- ふわっと 浮かぶ 文字
local function floatText(pos, text, col, size, life)
	local a = anchorAt(pos)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(240, 60)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 150
	bb.Parent = a
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextColor3 = col or CREAM
	l.TextSize = size or 26
	l.Font = JFONT
	l.Parent = bb
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = BROWN
	s.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(bb, TweenInfo.new(life or 1.4), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
	task.delay((life or 1.4) * 0.6, function()
		TweenService:Create(l, TweenInfo.new((life or 1.4) * 0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new((life or 1.4) * 0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, (life or 1.4) + 0.1)
end

local function burst(pos, col, n, size, speed)
	local a = anchorAt(pos)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = Img.fxSpark
	pe.Color = ColorSequence.new(col)
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 1), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.5, 0.9)
	pe.Speed = NumberRange.new((speed or 14) * 0.5, speed or 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 3
	pe.Rate = 0
	pe.Parent = a
	pe:Emit(n or 20)
	Debris:AddItem(a, 1.2)
end

-- もこもこの 毛玉が はじける
local function puffs(pos, col, n, s)
	for _ = 1, n do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		local d = math.random() * 1.2 + 0.8
		b.Size = Vector3.new(d, d, d) * (s or 1)
		b.Color = col
		b.Material = Enum.Material.Fabric
		b.Anchored = true
		b.CanCollide = false
		b.CanQuery = false
		b.CFrame = CFrame.new(pos)
		b.Parent = fxFolder
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5).Unit
		local to = pos + dir * (math.random() * 5 + 4) * (s or 1)
		TweenService:Create(b, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(to), Size = b.Size * 0.2, Transparency = 0.6 }):Play()
		Debris:AddItem(b, 0.65)
	end
end

local VARCOL = { n = CREAM, e = Color3.fromRGB(120, 220, 120), c = Color3.fromRGB(200, 220, 255), g = GOLD }

-- ふわふわ弾
local function shotFx(a, b)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1, 1, 1)
	ball.Color = Color3.new(1, 1, 1)
	ball.Material = Enum.Material.Fabric
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CFrame = CFrame.new(a)
	ball.Parent = fxFolder
	local tr = Instance.new("Trail")
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3, 0)
	a1.Parent = ball
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = 0.15
	tr.Color = ColorSequence.new(Color3.fromRGB(255, 200, 230))
	tr.Transparency = NumberSequence.new(0.3, 1)
	tr.Parent = ball
	local t = math.clamp((b - a).Magnitude / 160, 0.08, 0.4)
	TweenService:Create(ball, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.new(b) }):Play()
	task.delay(t, function()
		ball:Destroy()
		puffs(b, Color3.new(1, 1, 1), 3, 0.5)
	end)
end

-- ================= 工房の 台の 表示（待ち数・進み） =================
local plotsF = workspace:WaitForChild("Plots")
local stationUI = {}
local ST_ICON = { tan = "icTan", dye = "icDye", dry = "icDry", craft = "icSew" }

local function plotOf(inst)
	local m = inst
	while m and m.Parent ~= plotsF do
		m = m.Parent
	end
	return m
end

-- 台の 上の 小さな 進みバー（世界の 大きさで 表示＝近くでも 大きくならない）
-- ===== 作業中の 動き（ミシンの 針・はずみ車・糸巻き、作業台の 目打ち） =====
local animBase = setmetatable({}, { __mode = "k" })
local animList = {} -- [station part] = { parts, dirty, moving }
local function animParts(p)
	local e = animList[p]
	if not e then
		e = { parts = {}, dirty = true, moving = false }
		animList[p] = e
		local m = p.Parent
		if m then
			m.DescendantAdded:Connect(function()
				e.dirty = true
			end)
			m.DescendantRemoving:Connect(function()
				e.dirty = true
			end)
		end
	end
	if e.dirty and p.Parent then
		e.dirty = false
		table.clear(e.parts)
		for _, d in p.Parent:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Anim") then
				if animBase[d] == nil then
					animBase[d] = d.CFrame
				end
				table.insert(e.parts, d)
			end
		end
	end
	return e
end
local function animate(p, working, t)
	local e = animParts(p)
	if not working and not e.moving then
		return
	end
	e.moving = working
	for _, d in e.parts do
		local base = animBase[d]
		if base then
			if not working then
				d.CFrame = base
			else
				local kind = d:GetAttribute("Anim")
				local sp, amp = d:GetAttribute("Speed") or 1, d:GetAttribute("Amp") or 1
				if kind == "bob" then
					d.CFrame = base * CFrame.new(0, -amp * (0.5 + 0.5 * math.sin(t * sp)), 0)
				elseif kind == "slide" then
					d.CFrame = base * CFrame.new(math.sin(t * sp) * amp, 0, 0)
				elseif kind == "spin" then
					local pv = d:GetAttribute("Pivot")
					if pv then
						d.CFrame = pv * CFrame.Angles(t * sp, 0, 0) * pv:Inverse() * base
					end
				end
			end
		end
	end
end

local function addStation(p)
	local kind = p:GetAttribute("Station")
	if not kind or stationUI[p] then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = p
	bb.Size = UDim2.fromScale(5, 1.2)
	bb.StudsOffsetWorldSpace = Vector3.new(0, kind == "dry" and 9 or 5.5, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = me.PlayerGui
	local bg = frame(bb, UDim2.fromScale(1, 1), UDim2.new(), BROWN)
	bg.BackgroundTransparency = 0.25
	round(bg, 8)
	local icon = img(bg, ST_ICON[kind] or "", UDim2.fromScale(0.3, 1.5), UDim2.fromScale(0.1, 0.5), Vector2.new(0.5, 0.5))
	icon.ZIndex = 2
	local barBg = frame(bg, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.26, 0.32), Color3.fromRGB(40, 26, 20))
	round(barBg, 4)
	local bar = frame(barBg, UDim2.fromScale(0, 1), UDim2.new(), GREEN)
	round(bar, 4)
	local info = txt(bg, "", UDim2.fromScale(0.22, 1), UDim2.fromScale(0.77, 0), 14, CREAM)
	info.TextScaled = true
	stationUI[p] = { bb = bb, info = info, bar = bar, kind = kind }
	p.AncestryChanged:Connect(function()
		if not p:IsDescendantOf(workspace) then
			bb:Destroy()
			stationUI[p] = nil
		end
	end)
end

-- 他の人の 工房の 操作は 出さない（いいね だけは 他の人の 店に 出す）
local function fixPrompt(pp)
	local m = plotOf(pp)
	if not m then
		return
	end
	local function apply()
		local mine = m:GetAttribute("Owner") == me.UserId
		local want
		if pp.Name == "LikePrompt" then
			want = not mine
		else
			want = mine
		end
		if not want and pp.Enabled then
			pp.Enabled = false
		end
	end
	apply()
	pp:GetPropertyChangedSignal("Enabled"):Connect(apply)
	m:GetAttributeChangedSignal("Owner"):Connect(apply)
end

local function scan(d)
	if d:IsA("BasePart") and d:GetAttribute("Station") then
		addStation(d)
	elseif d:IsA("ProximityPrompt") then
		fixPrompt(d)
	end
end
for _, d in plotsF:GetDescendants() do
	scan(d)
end
plotsF.DescendantAdded:Connect(scan)

-- 自分の 工房
local function myPlot()
	if S.slot == 0 then
		return nil
	end
	return plotsF:FindFirstChild("Plot" .. S.slot)
end

-- ================= 道しるべ（光の 線） =================
local guideAtt = Instance.new("Attachment")
local guidePart = anchorAt(Vector3.zero)
guidePart.Name = "GuideTarget"
guideAtt.Parent = guidePart
local beam = Instance.new("Beam")
beam.Attachment1 = guideAtt
beam.Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 240, 160))
beam.Width0 = 0.9
beam.Width1 = 0.9
beam.FaceCamera = true
beam.LightEmission = 1
beam.Texture = Img.tx_dot
beam.TextureMode = Enum.TextureMode.Static
beam.TextureLength = 2
beam.TextureSpeed = 2
beam.Transparency = NumberSequence.new(0.15)
beam.Segments = 20
beam.CurveSize0 = 4
beam.CurveSize1 = -4
beam.Parent = guidePart
local marker = Instance.new("BillboardGui")
marker.Size = UDim2.fromOffset(60, 60)
marker.AlwaysOnTop = true
marker.StudsOffset = Vector3.new(0, 4, 0)
marker.Parent = guidePart
local markL = Instance.new("ImageLabel")
markL.BackgroundTransparency = 1
markL.Size = UDim2.fromScale(1, 1)
markL.Image = Img.uiArrow
markL.Parent = marker

local function nearestCreature(from)
	local best, bd = nil, math.huge
	local cf = workspace:FindFirstChild("Creatures")
	if not cf then
		return nil
	end
	for _, m in cf:GetChildren() do
		local r = m.PrimaryPart
		local hp = r and r:FindFirstChild("HP")
		if r and hp and hp.Bg.Visible then
			local d = (r.Position - from).Magnitude
			if d < bd then
				best, bd = r.Position, d
			end
		end
	end
	return best
end

local function stationPos(kind)
	local m = myPlot()
	if not m then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Station") == kind and not d:GetAttribute("Off") then
			return d.Position
		end
	end
	return nil
end

local function updateGuide()
	local c = counts()
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local text, target
	local busy = S.busy or { tan = 0, dye = 0, craft = 0 }
	local stocked = 0
	for _ in S.disp do
		stocked += 1
	end
	local m = myPlot()
	local function partPos(name)
		local p = m and m:FindFirstChild(name, true)
		return p and p.Position
	end
	if (S.cash or 0) > 0 and (c.H + c.L + c.F + c.P == 0 or (S.cash or 0) >= 50) then
		text, target = "💰 レジの となりで お金を 回収しよう（" .. Cfg.fmt(S.cash) .. "）", partPos("CashPad")
	elseif c.H > 0 and (S.up.appr or 0) == 0 then
		text, target = "① ぬけがらを 鞣し桶へ", stationPos("tan")
	elseif c.L > 0 then
		text, target = "② 染色で 色を えらぼう", stationPos("dye")
	elseif c.F > 0 then
		text, target = "③ 工房の 作業場で 製品を 作ろう", stationPos("craft")
	elseif c.P > 0 then
		text, target = "④ お店の 棚に 並べよう", partPos("ShelfBody")
	elseif busy.tan + busy.dye + busy.craft > 0 then
		text = "作業中…！ その間に 森で 狩ろう"
		target = hrp and nearestCreature(hrp.Position)
	elseif stocked > 0 then
		text = "お客さんを 待ちながら 森で 狩ろう"
		target = hrp and nearestCreature(hrp.Position)
	else
		text = "🔫 森の もふもふを うとう（タップ／クリック）"
		target = hrp and nearestCreature(hrp.Position)
	end
	guideL.Text = text
	local show = S.earned < 3000 and target ~= nil and hrp ~= nil
	if show then
		local rootAtt = hrp:FindFirstChild("GuideAtt")
		if not rootAtt then
			rootAtt = Instance.new("Attachment")
			rootAtt.Name = "GuideAtt"
			rootAtt.Position = Vector3.new(0, -1.5, 0)
			rootAtt.Parent = hrp
		end
		beam.Attachment0 = rootAtt
		guidePart.CFrame = CFrame.new(target + Vector3.new(0, 1, 0))
		local near = (hrp.Position - target).Magnitude < 10
		beam.Enabled = not near
		marker.Enabled = not near
	else
		beam.Enabled = false
		marker.Enabled = false
	end
end

-- ================= ふわふわ銃 =================
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
local function aimPoint()
	local ray = cam:ScreenPointToRay(mouse.X, mouse.Y)
	local ex = { fxFolder }
	if me.Character then
		table.insert(ex, me.Character)
	end
	local d = workspace:FindFirstChild("Drops")
	if d then
		table.insert(ex, d)
	end
	rayP.FilterDescendantsInstances = ex
	local res = workspace:Raycast(ray.Origin, ray.Direction * 400, rayP)
	return res and res.Position or (ray.Origin + ray.Direction * 200)
end

local function hookTool(tool)
	if not tool:IsA("Tool") or tool.Name ~= "ふわふわ銃" or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true)
	tool.Activated:Connect(function()
		local t = os.clock()
		if t - lastShot < Cfg.gunCd(S.up.gun or 0) then
			return
		end
		lastShot = t
		local target = aimPoint()
		local h = tool:FindFirstChild("Handle")
		local tip = h and h:FindFirstChild("Tip")
		local from = tip and tip.WorldPosition or cam.CFrame.Position
		shotFx(from, target)
		sfx("sfx_throw", 0.35, 1.3 + math.random() * 0.2)
		R.Shoot:FireServer(target)
	end)
end
local function onChar(char)
	for _, c in char:GetChildren() do
		hookTool(c)
	end
	char.ChildAdded:Connect(hookTool)
end
me.CharacterAdded:Connect(onChar)
if me.Character then
	onChar(me.Character)
end
me:WaitForChild("Backpack").ChildAdded:Connect(hookTool)

-- ================= 状態の 表示 =================
local function refresh()
	local c = counts()
	for k, r in rowL do
		r.n.Text = tostring(c[k])
		r.bg.BackgroundColor3 = c[k] > 0 and Color3.fromRGB(150, 100, 60) or BROWN
	end
	local _, anyCard = next(shopCards)
	if modal and anyCard and anyCard.b.Parent then
		refreshShop()
	end
end

-- ================= サーバーからの 知らせ =================
R.Msg.OnClientEvent:Connect(function(m)
	local t = m.t
	if t == "state" then
		S.money, S.earned, S.made, S.likes, S.cash = m.money, m.earned, m.made, m.likes, m.cash
		S.inv, S.up, S.dye, S.prod, S.slot, S.busy, S.disp = m.inv or {}, m.up or S.up, m.dye, m.prod, m.slot, m.busy, m.disp or {}
		refresh()
	elseif t == "toast" then
		toast(m.s, m.k)
		if m.k == "gold" and m.all then
			sfx("sfx_hanabi", 0.4)
		elseif m.k == "rare" and m.all then
			sfx("sfx_gold", 0.4)
		end
	elseif t == "open" then
		if m.w == "dye" then
			openDye()
		elseif m.w == "craft" then
			openCraft()
		elseif m.w == "shop" then
			openShop()
		end
	elseif t == "shot" then
		shotFx(Vector3.new(m.ax, m.ay, m.az), Vector3.new(m.bx, m.by, m.bz))
	elseif t == "hit" then
		local p = Vector3.new(m.x, m.y, m.z)
		if m.u == me.UserId then
			sfx("sfx_tap", 0.5, 0.9 + math.random() * 0.3)
			floatText(p + Vector3.new(0, 2, 0), "ぽふっ", Color3.new(1, 1, 1), 20, 0.7)
		end
		puffs(p, Color3.new(1, 1, 1), 2, 0.6)
	elseif t == "pop" then
		local p = Vector3.new(m.x, m.y, m.z)
		local col = VARCOL[m.v] or CREAM
		puffs(p, col, m.boss and 26 or 12, m.boss and 2.5 or 1)
		burst(p, col, m.boss and 80 or 30, m.boss and 3 or 1.4, m.boss and 40 or 18)
		floatText(p + Vector3.new(0, 3, 0), "ポンッ！", col, m.boss and 52 or 34, 1.2)
		local char = me.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local near = hrp and (hrp.Position - p).Magnitude < 90
		if near then
			sfx(m.boss and "sfx_hanabi" or "sfx_burst", m.boss and 0.7 or 0.45, m.boss and 1 or 1.2)
			if m.v ~= "n" then
				sfx("sfx_gold", 0.45)
			end
		end
	elseif t == "pick" then
		local p = Vector3.new(m.x, m.y, m.z)
		local col = VARCOL[m.v] or CREAM
		floatText(p + Vector3.new(0, 2, 0), "+1 " .. (m.v ~= "n" and (Cfg.VARIANTS[m.v].name .. "の ") or "") .. "ぬけがら", col, m.v ~= "n" and 26 or 20, 1.2)
		sfx(m.v ~= "n" and "sfx_gold" or "sfx_coin", 0.35, 1.5)
	elseif t == "made" then
		if m.w == "craft" then
			local q = Cfg.parse(m.k)
			if q then
				toast((PICON[q.prod] or "") .. " " .. Cfg.nameOf(m.k) .. " が できた！", m.rank >= 4 and "gold" or (m.rank >= 3 and "rare" or "ok"))
				sfx(m.rank >= 3 and "sfx_perfect" or "sfx_merge", 0.5)
			end
		elseif m.w == "tan" then
			toast("🛁 鞣し革 " .. m.n .. "枚 できた → 染色へ！", "ok")
			sfx("sfx_merge", 0.4)
		elseif m.w == "dry" then
			toast("☀ 革が 乾いた（" .. m.n .. "枚）→ 工房の 作業場へ！", "ok")
			sfx("sfx_merge", 0.4)
		end
	elseif t == "sold" then
		local p = Vector3.new(m.x, m.y, m.z)
		local mine = m.u == me.UserId
		floatText(p + Vector3.new(0, 3, 0), "💰+" .. Cfg.fmt(m.price), m.rank >= 3 and GOLD or Color3.fromRGB(255, 240, 150), mine and 32 or 22, 1.6)
		if mine then
			burst(p, GOLD, 16, 1, 10)
			sfx("sfx_coin", 0.45)
			if m.rank >= 3 then
				sfx("sfx_perfect", 0.4)
			end
		end
	elseif t == "belt" then
		local plot = plotsF:FindFirstChild("Plot" .. m.s)
		local bm = plot and plot:FindFirstChild(m.b)
		local belt = bm and bm:FindFirstChild("Belt")
		if belt then
			local len = belt.Size.Z
			local a = (belt.CFrame * CFrame.new(0, 0.5, len / 2)).Position
			local b = (belt.CFrame * CFrame.new(0, 0.5, -len / 2)).Position
			local col = m.col == "leather" and Color3.fromRGB(196, 146, 96) or Cfg.lookColor(m.v or "n", m.col)
			for i = 1, math.min(4, m.n or 1) do
				task.delay((i - 1) * 0.25, function()
					local tile = Instance.new("Part")
					tile.Size = m.prod and Vector3.new(1.4, 1, 1.2) or Vector3.new(1.8, 0.2, 1.4)
					tile.Color = col
					tile.Material = Enum.Material.Leather
					tile.Anchored = true
					tile.CanCollide = false
					tile.CanQuery = false
					tile.CFrame = belt.CFrame.Rotation + a + Vector3.new(0, m.prod and 0.5 or 0.1, 0)
					tile.Parent = fxFolder
					TweenService:Create(tile, TweenInfo.new(1.3, Enum.EasingStyle.Linear), { CFrame = belt.CFrame.Rotation + b + Vector3.new(0, m.prod and 0.5 or 0.1, 0) }):Play()
					Debris:AddItem(tile, 1.35)
				end)
			end
		end
	elseif t == "bought" then
		sfx("sfx_tierup", 0.55)
		local def = Cfg.UP[m.k]
		toast("⬆ " .. def.icon .. " " .. def.name .. (def.max > 1 and (" Lv" .. m.lv) or "") .. "！ " .. Cfg.upEffect(m.k, m.lv), "gold")
		local char = me.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			burst(hrp.Position, GOLD, 24, 1.2, 14)
		end
	elseif t == "order" then
		local was = order
		if m.prod then
			order = { prod = m.prod, col = m.col, need = m.need, have = m.have }
			if not was then
				toast("📦 大口注文：" .. Cfg.COLOR[m.col].name .. "の " .. Cfg.PROD[m.prod].name .. " ×" .. m.need .. "（森の まん中へ）", "info")
			end
		else
			order = nil
		end
	elseif t == "cash" then
		local p = Vector3.new(m.x, m.y, m.z)
		floatText(p + Vector3.new(0, 3, 0), "💰+" .. Cfg.fmt(m.n), GOLD, 34, 1.4)
		burst(p, GOLD, 30, 1.2, 14)
		sfx("sfx_count", 0.6)
		sfx("sfx_coin", 0.5, 1.2)
	elseif t == "orderDone" then
		sfx("sfx_hanabi", 0.5)
	elseif t == "deliver" then
		sfx("sfx_count", 0.5)
	elseif t == "boss" then
		sfx("sfx_riser", 0.5)
	elseif t == "like" then
		local plot = plotsF:FindFirstChild("Plot" .. m.s)
		local h = plot and plot:FindFirstChild("LikeHeart")
		if h then
			burst(h.Position, PINK, 20, 1.2, 10)
			floatText(h.Position + Vector3.new(0, 2, 0), "♥", PINK, 40, 1)
		end
	elseif t == "hello" then
		if m.first then
			task.delay(1.5, function()
				toast("ようこそ レザー工房へ！ 森の もふもふから ぬけがらを 集めて 革製品を 作って 売ろう", "gold")
				task.wait(2.5)
				toast("ふわふわ銃で うつと もふもふは ツルツルに なって 逃げるだけ。だれも 傷つかないよ", "info")
			end)
		else
			task.delay(1.5, function()
				toast("おかえりなさい！ 工房は そのまま 残ってるよ", "ok")
			end)
		end
	end
end)

-- ================= 毎フレーム =================
local guideAcc = 0
RunService.RenderStepped:Connect(function(dt)
	-- お金の 数字を なめらかに
	if shownMoney ~= S.money then
		local d = S.money - shownMoney
		if math.abs(d) < 1 then
			shownMoney = S.money
		else
			shownMoney += d * math.min(1, dt * 8)
		end
		moneyL.Text = Cfg.fmt(math.floor(shownMoney + 0.5))
	end
	-- 台の 進み
	local now = workspace:GetServerTimeNow()
	local tAnim = os.clock()
	local hrpA = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	for p, u in stationUI do
		if u.kind == "craft" and hrpA and (p.Position - hrpA.Position).Magnitude < 140 then
			local t1 = p:GetAttribute("T1") or 0
			animate(p, t1 > 0 and now < t1 + 0.1 and not p:GetAttribute("Off"), tAnim)
		end
		local off = p:GetAttribute("Off")
		local mine = plotOf(p) == myPlot()
		u.bb.Enabled = mine and not off and modal == nil
		if u.bb.Enabled then
			local q = p:GetAttribute("Q") or 0
			local t0, t1 = p:GetAttribute("T0") or 0, p:GetAttribute("T1") or 0
			local working = t1 > 0 and now < t1 + 0.2
			local a = working and math.clamp((now - t0) / math.max(0.01, t1 - t0), 0, 1) or 0
			u.bar.Size = UDim2.fromScale(a, 1)
			u.info.Text = q > 0 and tostring(q) or ""
		end
	end
	-- ボス
	local bhp = workspace:FindFirstChild("World") and workspace.World:GetAttribute("BossHP")
	bossBar.Visible = bhp ~= nil and bhp > 0
	if bhp then
		bossFill.Size = UDim2.fromScale(math.clamp(bhp, 0, 1), 1)
	end
	guideAcc += dt
	if guideAcc > 0.25 then
		guideAcc = 0
		updateGuide()
	end
end)

refresh()
