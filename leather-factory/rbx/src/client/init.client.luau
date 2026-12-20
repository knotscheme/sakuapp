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

local S = { money = 0, earned = 0, made = 0, likes = 0, cash = 0, inv = {}, up = {}, dye = "br", prod = "kc", slot = 0, busy = nil, disp = {}, guns = { fluff = true }, gun = "fluff", reb = 0, dex = {}, dexm = {}, pdex = {}, pbest = {} }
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
-- BGM を なめらかに 切りかえる
local BGM_VOL = 0.22
local bgmName = "bgm_main"
local function setBgm(name)
	if name == bgmName or not Snd[name] then
		return
	end
	bgmName = name
	local old = bgm
	TweenService:Create(old, TweenInfo.new(1.2), { Volume = 0 }):Play()
	task.delay(1.3, function()
		old:Destroy()
	end)
	local nb = Instance.new("Sound")
	nb.SoundId = Snd[name]
	nb.Looped = true
	nb.Volume = 0
	nb.Parent = SoundService
	nb:Play()
	bgm = nb
	TweenService:Create(nb, TweenInfo.new(1.2), { Volume = muted and 0 or BGM_VOL }):Play()
end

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

local verL = txt(ui, "v17", UDim2.fromOffset(40, 12), UDim2.new(0, 6, 1, -4), 9, CREAM, Vector2.new(0, 1))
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
-- 案内は Roblox の 上の 列（メニューボタンの 横）に 出して 画面を ふさがない
local topGui = Instance.new("ScreenGui")
topGui.Name = "LeatherTop"
topGui.ResetOnSpawn = false
topGui.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
topGui.Parent = me:WaitForChild("PlayerGui")
guide.Size = UDim2.new(0, 360, 1, -10)
guide.AnchorPoint = Vector2.new(0.5, 0.5)
guide.Position = UDim2.fromScale(0.5, 0.5)
guide.Parent = topGui
local guideL = txt(guide, "", UDim2.new(1, -24, 1, -4), UDim2.fromOffset(12, 2), 16, CREAM)
guideL.TextScaled = true
local gsz = Instance.new("UITextSizeConstraint")
gsz.MaxTextSize = 17
gsz.Parent = guideL
local bossBar = frame(ui, UDim2.fromOffset(240, 16), UDim2.new(0.5, 30, 0, 10), Color3.fromRGB(60, 30, 20), Vector2.new(0.5, 0))
round(bossBar, 8)
stroke(bossBar, 2, GOLD)
local bossFill = frame(bossBar, UDim2.fromScale(1, 1), UDim2.new(), Color3.fromRGB(255, 120, 90))
round(bossFill, 8)
local bossT = txt(bossBar, "👑 ボス", UDim2.fromOffset(70, 16), UDim2.new(0, -76, 0, 0), 15, GOLD)
bossT.TextXAlignment = Enum.TextXAlignment.Right
bossBar.Visible = false

-- ================= トースト（2つまで） =================
local toastHolder = frame(ui, UDim2.fromOffset(420, 80), UDim2.new(0.5, 0, 0, 34), Color3.new(), Vector2.new(0.5, 0))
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
	boss = Color3.fromRGB(255, 200, 70),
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
	bgm.Volume = muted and 0 or BGM_VOL
end)
-- 図鑑・再生 ボタン（道具屋の 下）
local function sideBtn(iconText, imgKey, label, y)
	local b = Instance.new("ImageButton")
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromOffset(62, 62)
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = UDim2.new(1, -16, 0.5, y)
	b.Image = Img.uiBtnBrown
	b.ScaleType = Enum.ScaleType.Slice
	b.SliceCenter = Rect.new(66, 58, 360, 100)
	b.SliceScale = 0.3
	b.Parent = ui
	squish(b)
	if imgKey and Img[imgKey] then
		img(b, imgKey, UDim2.fromOffset(44, 44), UDim2.fromScale(0.5, 0.45), Vector2.new(0.5, 0.5))
	else
		local e = txt(b, iconText, UDim2.fromOffset(44, 44), UDim2.fromScale(0.5, 0.45), 32, CREAM, Vector2.new(0.5, 0.5))
		e.TextScaled = true
	end
	txt(b, label, UDim2.new(1, 16, 0, 16), UDim2.new(0.5, 0, 1, -8), 13, CREAM, Vector2.new(0.5, 0))
	return b
end
local dexB = sideBtn("📖", "icDex", "図鑑", 10)
local rebB = sideBtn("🌀", Img.icRebirth and "icRebirth" or "ic_rebirth", "再生", 88)
local dexDot = frame(dexB, UDim2.fromOffset(14, 14), UDim2.new(1, -2, 0, 2), Color3.fromRGB(255, 80, 80), Vector2.new(1, 0))
round(dexDot, 7)
dexDot.Visible = false

-- ================= 〇〇タイムの 看板（左） =================
local evBox = Instance.new("ImageLabel")
evBox.Image = Img.uiBtnBrown
evBox.ScaleType = Enum.ScaleType.Slice
evBox.SliceCenter = Rect.new(66, 58, 360, 100)
evBox.SliceScale = 0.24
evBox.BackgroundTransparency = 1
evBox.Size = UDim2.fromOffset(212, 50)
evBox.Position = UDim2.fromOffset(12, 92)
evBox.Parent = ui
local evName = txt(evBox, "", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 4), 18, GOLD)
evName.TextXAlignment = Enum.TextXAlignment.Left
local evTime = txt(evBox, "", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 27), 14, CREAM)
evTime.TextXAlignment = Enum.TextXAlignment.Left
local evGlow = Instance.new("UIStroke")
evGlow.Thickness = 0
evGlow.Color = GOLD
evGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
evGlow.Parent = evBox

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
	x.MouseButton1Click:Connect(function()
		sfx("sfx_close", 0.5)
		closeModal()
	end)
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
		sfx("sfx_close", 0.4)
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
-- 武器の カード
local gunCards = {}
local function refreshGuns()
	for k, c in gunCards do
		local g = Cfg.GUN[k]
		local own = S.guns[k]
		if S.gun == k then
			c.bl.Text = "そうび中"
			c.b.BackgroundColor3 = BROWN2
			c.st.Visible = true
		elseif own then
			c.bl.Text = "そうびする"
			c.b.BackgroundColor3 = GREEN
			c.st.Visible = false
		else
			c.bl.Text = "💰" .. Cfg.fmt(g.cost)
			c.b.BackgroundColor3 = S.money >= g.cost and GREEN or GREY
			c.st.Visible = false
		end
	end
end
local function gunCard(sf, g)
	local c = frame(sf, UDim2.new(), UDim2.new(), BROWN2)
	c.LayoutOrder = g.i
	round(c, 14)
	cardLook(c)
	local iconBg = frame(c, UDim2.fromOffset(66, 66), UDim2.new(0, 8, 0.5, 0), g.col, Vector2.new(0, 0.5))
	iconBg.BackgroundTransparency = 0.55
	round(iconBg, 12)
	local key = "gun_" .. g.k
	local ic = img(iconBg, Img[key] and key or "icGun", UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	if not Img[key] then
		ic.ImageColor3 = g.col:Lerp(Color3.new(1, 1, 1), 0.35)
	end
	local nm = fitText(txt(c, g.name, UDim2.fromOffset(176, 26), UDim2.fromOffset(82, 6), 19, CREAM), 19)
	nm.TextXAlignment = Enum.TextXAlignment.Left
	local stl = fitText(txt(c, Cfg.gunStats(g), UDim2.fromOffset(170, 20), UDim2.fromOffset(82, 34), 14, GOLD), 14)
	stl.TextXAlignment = Enum.TextXAlignment.Left
	local pk = Cfg.gunPerks(g)
	local d = fitText(txt(c, pk ~= "" and ("✨ " .. pk) or g.desc, UDim2.fromOffset(170, 22), UDim2.fromOffset(82, 56), 15, Color3.fromRGB(170, 245, 170)), 15)
	d.TextXAlignment = Enum.TextXAlignment.Left
	local d2 = fitText(txt(c, pk ~= "" and g.desc or "", UDim2.fromOffset(170, 20), UDim2.fromOffset(82, 80), 13, Color3.fromRGB(235, 225, 205)), 13)
	d2.TextXAlignment = Enum.TextXAlignment.Left
	local st = txt(c, "✅", UDim2.fromOffset(24, 24), UDim2.fromOffset(4, 4), 18, GREEN)
	local b, bl = btn(c, "", UDim2.fromOffset(96, 54), UDim2.new(1, -10, 0.5, 0), GREEN, Vector2.new(1, 0.5), 18)
	b.MouseButton1Click:Connect(function()
		if S.gun == g.k then
			return
		end
		sfx("sfx_tap", 0.4)
		R.Req:FireServer({ t = "gun", k = g.k })
	end)
	gunCards[g.k] = { b = b, bl = bl, st = st }
end
-- 強化の アイコン（絵が まだ ないものは 絵文字）
local UP_IMG = { tub = "icTan", dye = "icDye", machine = "icSew", knife = "icKnife", bench2 = "icBench", shelf = "icShelf", ad = "icAd", belt1 = "icBelt", belt2 = "icBelt", belt3 = "icBelt", appr = "icAppr", clerk = "icClerk", smith = "icSmith" }
local shopTab = "gun"
local function openShop()
	local p = openModal("道具屋", 780, 400)
	img(p, "uiShop", UDim2.fromOffset(40, 40), UDim2.new(0.5, -82, 0, 10))
	local body = frame(p, UDim2.new(1, 0, 1, -54), UDim2.fromOffset(0, 54), BROWN)
	body.BackgroundTransparency = 1
	local function draw()
		body:ClearAllChildren()
		shopCards = {}
		gunCards = {}
		-- タブ
		local tw = 136
		local mid = (#Cfg.UP_TABS + 1) / 2
		for i, t in Cfg.UP_TABS do
			local on = t.k == shopTab
			local b = btn(body, t.name, UDim2.fromOffset(tw, 38), UDim2.new(0.5, (i - mid) * (tw + 8), 0, 0), on and GREEN or BROWN2, Vector2.new(0.5, 0), on and 20 or 18)
			b.MouseButton1Click:Connect(function()
				if shopTab ~= t.k then
					sfx("sfx_tab", 0.6)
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
		if shopTab == "gun" then
			for _, gg in Cfg.GUNS do
				gunCard(sf, gg)
			end
			refreshGuns()
		end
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
				sfx("sfx_dye", 0.5)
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
				sfx("sfx_sew", 0.4)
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

-- 弾の 見た目（武器ごと）
local SHOTLOOK = {
	fluff = { col = Color3.new(1, 1, 1), size = 1, mat = Enum.Material.Fabric, trail = Color3.fromRGB(255, 200, 230) },
	bubble = { col = Color3.fromRGB(190, 235, 255), size = 0.9, mat = Enum.Material.Glass, trail = Color3.fromRGB(150, 220, 255), tr = 0.3 },
	twin = { col = Color3.fromRGB(180, 255, 190), size = 0.8, mat = Enum.Material.Fabric, trail = Color3.fromRGB(120, 230, 140) },
	net = { col = Color3.fromRGB(255, 190, 90), size = 0.6, mat = Enum.Material.Neon, trail = Color3.fromRGB(255, 170, 60), long = true },
	cannon = { col = Color3.fromRGB(230, 190, 255), size = 1.8, mat = Enum.Material.Fabric, trail = Color3.fromRGB(190, 120, 255) },
	rainbow = { col = Color3.fromRGB(255, 150, 200), size = 0.7, mat = Enum.Material.Neon, rainbow = true },
	star = { col = Color3.fromRGB(255, 225, 100), size = 1.3, mat = Enum.Material.Neon, trail = Color3.fromRGB(255, 200, 60), long = true },
}
local RAINBOW = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 110)), ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 70)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 230, 120)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 180, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 120, 255)) })
local function shotFx(a, b, gk)
	local L = SHOTLOOK[gk or "fluff"] or SHOTLOOK.fluff
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1, 1, 1) * L.size
	ball.Color = L.col
	ball.Material = L.mat
	ball.Transparency = L.tr or 0
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CFrame = CFrame.new(a)
	ball.Parent = fxFolder
	local tr = Instance.new("Trail")
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.3 * L.size, 0)
	a0.Parent = ball
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.3 * L.size, 0)
	a1.Parent = ball
	tr.Attachment0 = a0
	tr.Attachment1 = a1
	tr.Lifetime = L.long and 0.3 or 0.15
	tr.LightEmission = (L.mat == Enum.Material.Neon) and 1 or 0
	tr.Color = L.rainbow and RAINBOW or ColorSequence.new(L.trail)
	tr.Transparency = NumberSequence.new(0.2, 1)
	tr.Parent = ball
	local t = math.clamp((b - a).Magnitude / 170, 0.06, 0.4)
	TweenService:Create(ball, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.new(b) }):Play()
	task.delay(t, function()
		ball:Destroy()
		puffs(b, L.col, 3, 0.5 * L.size)
	end)
end
local function splashFx(p, r, gk)
	local L = SHOTLOOK[gk or "fluff"] or SHOTLOOK.fluff
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.Color = L.col
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.2
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Size = Vector3.new(0.3, r * 2, r * 2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.45)
	puffs(p, L.col, 10, 1.3)
	burst(p, L.col, 24, 1.4, 18)
end

-- --- 図鑑 ---
local VARNAME = { n = "ふつう", e = "エキゾチック", c = "クローム", g = "ゴールデン" }
local dexSpin = {}
local dexTab = "animal"
local function drawProductDex(body)
	local got = 0
	for _, pr in Cfg.PRODUCTS do
		for r = 1, #Cfg.RANKS do
			if (S.pdex[Cfg.pdexKey(pr.k, r)] or 0) > 0 then
				got += 1
			end
		end
	end
	local cnt = txt(body, "登録 " .. got .. " / " .. #Cfg.PRODUCTS * #Cfg.RANKS, UDim2.fromOffset(200, 24), UDim2.new(1, -70, 0, 20), 18, CREAM, Vector2.new(1, 0))
	cnt.TextXAlignment = Enum.TextXAlignment.Right
	local rm = Cfg.rebirthMul(S.reb or 0)
	local help = fitText(txt(body, "売値 ＝ 製品 × ランク（×1〜5）× 革の種類（×1〜3）× 色（×1〜1.8）× 再生（×" .. rm .. "）　ゴールドタイムは さらに ×2", UDim2.new(1, -48, 0, 20), UDim2.fromOffset(24, 56), 14, Color3.fromRGB(255, 225, 170)), 14)
	help.TextXAlignment = Enum.TextXAlignment.Left
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -40, 1, -98)
	sf.Position = UDim2.fromOffset(20, 82)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 8
	sf.BorderSizePixel = 0
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.Parent = body
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(366, 196)
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = sf
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = sf
	local models = RS:FindFirstChild("DexModels")
	local mach = S.up.machine or 0
	for i, pr in Cfg.PRODUCTS do
		local made, any = 0, false
		for r = 1, #Cfg.RANKS do
			local n = S.pdex[Cfg.pdexKey(pr.k, r)] or 0
			made += n
			any = any or n > 0
		end
		local c = frame(sf, UDim2.new(), UDim2.new(), any and BROWN2 or Color3.fromRGB(60, 46, 40))
		c.LayoutOrder = i
		round(c, 14)
		cardLook(c)
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.fromOffset(112, 112)
		vp.Position = UDim2.fromOffset(8, 8)
		vp.BackgroundColor3 = any and Color3.fromRGB(255, 240, 215) or Color3.fromRGB(40, 32, 30)
		vp.BackgroundTransparency = 0.1
		vp.Ambient = Color3.fromRGB(200, 200, 200)
		vp.LightColor = Color3.new(1, 1, 1)
		vp.LightDirection = Vector3.new(-1, -1.5, -1)
		vp.Parent = c
		round(vp, 10)
		if not any then
			vp.ImageColor3 = Color3.fromRGB(10, 8, 8)
		end
		local src = models and models:FindFirstChild("P_" .. pr.k)
		if src then
			local m = src:Clone()
			m.Parent = vp
			local cf, size = m:GetBoundingBox()
			local d = math.max(size.X, size.Y, size.Z)
			local vc = Instance.new("Camera")
			vc.FieldOfView = 40
			vc.CFrame = CFrame.lookAt(cf.Position + Vector3.new(d * 0.7, d * 0.6, -d * 1.3), cf.Position)
			vc.Parent = vp
			vp.CurrentCamera = vc
			dexSpin[m] = { cf = cf, t = i, base = m:GetPivot() }
		end
		local nm = fitText(txt(c, pr.name, UDim2.fromOffset(230, 26), UDim2.fromOffset(128, 6), 21, CREAM), 21)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		local need = "同じ色の 革 " .. pr.need .. "枚・" .. (pr.mach > 0 and ("ミシン Lv" .. pr.mach) or "ミシン なしでも OK") .. "・" .. pr.t .. "秒"
		local l1 = fitText(txt(c, need, UDim2.fromOffset(230, 20), UDim2.fromOffset(128, 34), 14, pr.mach > mach and Color3.fromRGB(255, 160, 140) or Color3.fromRGB(235, 220, 200)), 14)
		l1.TextXAlignment = Enum.TextXAlignment.Left
		local lo = math.floor(Cfg.price(pr.k, 1, "n", "br") * rm + 0.5)
		local hi = math.floor(Cfg.price(pr.k, #Cfg.RANKS, "g", "au") * rm + 0.5)
		local l2 = fitText(txt(c, "売値 💰" .. Cfg.fmt(lo) .. " 〜 💰" .. Cfg.fmt(hi), UDim2.fromOffset(230, 24), UDim2.fromOffset(128, 56), 18, GOLD), 18)
		l2.TextXAlignment = Enum.TextXAlignment.Left
		local best = S.pbest[pr.k]
		local l3 = fitText(txt(c, "作った数 " .. made .. (best and ("・最高 💰" .. Cfg.fmt(math.floor(best * rm + 0.5))) or ""), UDim2.fromOffset(230, 20), UDim2.fromOffset(128, 84), 14, Color3.fromRGB(190, 240, 190)), 14)
		l3.TextXAlignment = Enum.TextXAlignment.Left
		-- ランクごとの 登録（ふつうの 茶色での 売値）
		for r, rk in Cfg.RANKS do
			local on = (S.pdex[Cfg.pdexKey(pr.k, r)] or 0) > 0
			local chip = frame(c, UDim2.fromOffset(84, 60), UDim2.fromOffset(8 + (r - 1) * 89, 128), on and Color3.fromRGB(70, 50, 38) or Color3.fromRGB(45, 35, 30))
			round(chip, 10)
			stroke(chip, 2, on and rk.col or Color3.fromRGB(90, 75, 65))
			local rn = fitText(txt(chip, on and rk.name or "？？？", UDim2.new(1, -6, 0, 22), UDim2.fromOffset(3, 4), 15, on and rk.col or Color3.fromRGB(130, 115, 105)), 15)
			rn.ZIndex = 2
			local pv = fitText(txt(chip, "💰" .. Cfg.fmt(math.floor(Cfg.price(pr.k, r, "n", "br") * rm + 0.5)), UDim2.new(1, -6, 0, 22), UDim2.fromOffset(3, 30), 15, on and CREAM or Color3.fromRGB(150, 135, 125)), 15)
			pv.ZIndex = 2
		end
	end
end
local function openDex()
	local p = openModal("図鑑", 800, 420)
	local body = frame(p, UDim2.fromScale(1, 1), UDim2.new(), BROWN)
	body.BackgroundTransparency = 1
	local draw
	draw = function()
	body:ClearAllChildren()
	dexSpin = {}
	for i, t in { { k = "animal", name = "🐾 動物" }, { k = "prod", name = "👜 革製品" } } do
		local on = dexTab == t.k
		local b = btn(body, t.name, UDim2.fromOffset(128, 36), UDim2.fromOffset(24 + (i - 1) * 136, 14), on and GREEN or BROWN2, nil, on and 19 or 17)
		b.MouseButton1Click:Connect(function()
			if dexTab ~= t.k then
				sfx("sfx_tab", 0.6)
				dexTab = t.k
				draw()
			end
		end)
	end
	if dexTab == "prod" then
		drawProductDex(body)
		return
	end
	local have = 0
	for _, k in Cfg.DEX_ORDER do
		if (S.dex[k] or 0) > 0 then
			have += 1
		end
	end
	local cnt = txt(body, "登録 " .. have .. " / " .. #Cfg.DEX_ORDER, UDim2.fromOffset(200, 24), UDim2.new(1, -70, 0, 20), 18, CREAM, Vector2.new(1, 0))
	cnt.TextXAlignment = Enum.TextXAlignment.Right
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -40, 1, -76)
	sf.Position = UDim2.fromOffset(20, 60)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 8
	sf.BorderSizePixel = 0
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.Parent = body
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(180, 214)
	g.CellPadding = UDim2.fromOffset(8, 8)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = sf
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = sf
	local models = RS:FindFirstChild("DexModels")
	for i, k in Cfg.DEX_ORDER do
		local def = Cfg.creatureDef(k)
		local n = S.dex[k] or 0
		local got = n > 0
		local c = frame(sf, UDim2.new(), UDim2.new(), got and BROWN2 or Color3.fromRGB(60, 46, 40))
		c.LayoutOrder = i
		round(c, 14)
		cardLook(c)
		-- 動物の 見本（くるくる 回る）
		local vp = Instance.new("ViewportFrame")
		vp.Size = UDim2.new(1, -12, 0, 104)
		vp.Position = UDim2.fromOffset(6, 6)
		vp.BackgroundColor3 = got and Color3.fromRGB(255, 240, 215) or Color3.fromRGB(40, 32, 30)
		vp.BackgroundTransparency = 0.1
		vp.Ambient = Color3.fromRGB(200, 200, 200)
		vp.LightColor = Color3.new(1, 1, 1)
		vp.LightDirection = Vector3.new(-1, -1.5, -1)
		vp.Parent = c
		round(vp, 10)
		if not got then
			vp.ImageColor3 = Color3.fromRGB(10, 8, 8)
		end
		local src = models and models:FindFirstChild(k)
		if src then
			local m = src:Clone()
			m.Parent = vp
			local cf, size = m:GetBoundingBox()
			local d = math.max(size.X, size.Y, size.Z)
			local vc = Instance.new("Camera")
			vc.FieldOfView = 40
			vc.CFrame = CFrame.lookAt(cf.Position + Vector3.new(d * 0.75, d * 0.45, -d * 1.25), cf.Position)
			vc.Parent = vp
			vp.CurrentCamera = vc
			dexSpin[m] = { cf = cf, t = i, base = m:GetPivot() }
		end
		local stars = string.rep("★", def.rare or 1)
		local st = txt(c, stars, UDim2.fromOffset(90, 16), UDim2.fromOffset(10, 8), 13, GOLD)
		st.TextXAlignment = Enum.TextXAlignment.Left
		st.ZIndex = 3
		if S.dexm[k] then
			local mb = txt(c, "🧬変異", UDim2.fromOffset(70, 16), UDim2.new(1, -10, 0, 8), 13, Color3.fromRGB(120, 255, 210), Vector2.new(1, 0))
			mb.TextXAlignment = Enum.TextXAlignment.Right
			mb.ZIndex = 3
		end
		local nm = fitText(txt(c, got and def.name or "？？？", UDim2.new(1, -12, 0, 24), UDim2.fromOffset(6, 112), 19, CREAM), 19)
		nm.ZIndex = 2
		-- 落とす ぬけがら
		local row = frame(c, UDim2.new(1, -12, 0, 26), UDim2.fromOffset(6, 138), Color3.new(0, 0, 0))
		row.BackgroundTransparency = 0.75
		round(row, 8)
		local hi = img(row, "icHide", UDim2.fromOffset(26, 26), UDim2.fromOffset(2, 0))
		hi.ImageColor3 = VARCOL[def.v] or CREAM
		local dl = txt(row, VARNAME[def.v] .. " ×" .. def.n .. (def.extra and ("＋" .. VARNAME[def.extra] .. "×" .. def.extraN) or ""), UDim2.new(1, -32, 1, 0), UDim2.fromOffset(30, 0), 14, VARCOL[def.v] or CREAM)
		dl.TextXAlignment = Enum.TextXAlignment.Left
		fitText(dl, 14)
		local sub
		if def.bonus then
			sub = "まれに " .. VARNAME[def.bonus.v] .. " " .. math.floor(def.bonus.p * 100 + 0.5) .. "%"
		elseif def.fly then
			sub = "空を 飛んでいる"
		else
			sub = ""
		end
		local bl = fitText(txt(c, sub, UDim2.new(1, -12, 0, 18), UDim2.fromOffset(6, 166), 13, Color3.fromRGB(190, 240, 190)), 13)
		bl.ZIndex = 2
		local foot = fitText(txt(c, got and ("つかまえた数 " .. n .. "・体力 " .. def.hp) or def.habit, UDim2.new(1, -12, 0, 22), UDim2.fromOffset(6, 186), 12, Color3.fromRGB(235, 220, 200)), 12)
		foot.ZIndex = 2
	end
	end
	draw()
	dexDot.Visible = false
end
dexB.MouseButton1Click:Connect(function()
	sfx("sfx_tap", 0.4)
	openDex()
end)

-- --- 再生（リバース） ---
local function openRebirth()
	local p = openModal("再生（リバース）", 560, 360)
	local n = S.reb or 0
	local cost = Cfg.rebirthCost(n)
	img(p, Img.icRebirth and "icRebirth" or "ic_rebirth", UDim2.fromOffset(84, 84), UDim2.fromOffset(34, 66))
	local a = txt(p, "売上 ×" .. Cfg.rebirthMul(n) .. "  →  ×" .. Cfg.rebirthMul(n + 1), UDim2.fromOffset(380, 36), UDim2.fromOffset(136, 66), 28, GOLD)
	a.TextXAlignment = Enum.TextXAlignment.Left
	local b0 = txt(p, "いま " .. n .. "回 再生ずみ", UDim2.fromOffset(380, 22), UDim2.fromOffset(136, 104), 16, CREAM)
	b0.TextXAlignment = Enum.TextXAlignment.Left
	local box = frame(p, UDim2.new(1, -60, 0, 96), UDim2.fromOffset(30, 160), Color3.new(0, 0, 0))
	box.BackgroundTransparency = 0.7
	round(box, 12)
	local r1 = txt(box, "🔄 リセット：お金・道具・ベルト・やとい・持ちもの・棚", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 8), 16, Color3.fromRGB(255, 200, 180))
	r1.TextXAlignment = Enum.TextXAlignment.Left
	local r2 = txt(box, "✅ のこる：武器・図鑑・いいね", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 36), 16, Color3.fromRGB(180, 255, 180))
	r2.TextXAlignment = Enum.TextXAlignment.Left
	local r3 = txt(box, "⭐ 再生するほど 売上が ずっと 上がる！", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 64), 16, GOLD)
	r3.TextXAlignment = Enum.TextXAlignment.Left
	local ok = S.money >= cost
	local b, bl = btn(p, "再生する  💰" .. Cfg.fmt(cost), UDim2.fromOffset(300, 58), UDim2.new(0.5, 0, 1, -18), ok and GREEN or GREY, Vector2.new(0.5, 1), 22)
	local armed = false
	b.MouseButton1Click:Connect(function()
		if S.money < cost then
			sfx("sfx_tap", 0.3, 0.7)
			toast("あと 💰" .. Cfg.fmt(cost - S.money) .. " 必要だよ", "info")
			return
		end
		if not armed then
			armed = true
			bl.Text = "ほんとうに？ もう一度 押す"
			sfx("sfx_tap", 0.5, 1.2)
			return
		end
		R.Req:FireServer({ t = "rebirth" })
		closeModal()
	end)
end
rebB.MouseButton1Click:Connect(function()
	sfx("sfx_tap", 0.4)
	openRebirth()
end)

-- ================= 動物の 名前と 体力：うった 動物だけ 出す =================
local hpFocus = setmetatable({}, { __mode = "k" })
local HP_SHOW = 5
local hpAcc = 0
local function updateHpBars(dt)
	hpAcc += dt
	if hpAcc < 0.15 then
		return
	end
	hpAcc = 0
	local cf = workspace:FindFirstChild("Creatures")
	if not cf then
		return
	end
	local t = os.clock()
	for _, c in cf:GetChildren() do
		local bb = c.PrimaryPart and c.PrimaryPart:FindFirstChild("HP")
		if bb then
			local f = hpFocus[c]
			bb.Enabled = c:GetAttribute("Boss") == true or (f ~= nil and t - f < HP_SHOW)
		end
	end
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
	if working ~= e.moving then
		-- ミシンの 音（近くに いると ダダダ…と きこえる）
		if working and not muted and Snd.sfx_sew then
			local snd = Instance.new("Sound")
			snd.Name = "SewSnd"
			snd.SoundId = Snd.sfx_sew
			snd.Looped = true
			snd.Volume = 0.22
			snd.RollOffMaxDistance = 45
			snd.RollOffMinDistance = 6
			snd.PlaybackSpeed = 0.9 + math.random() * 0.2
			snd.Parent = p
			snd:Play()
			e.snd = snd
		elseif e.snd then
			e.snd:Destroy()
			e.snd = nil
		end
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
	bb.StudsOffsetWorldSpace = Vector3.new(0, kind == "dry" and 9 or kind == "tan" and 8 or 5.5, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	bb.AlwaysOnTop = true -- 桶の かきまぜ棒や 看板に かくれない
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
	elseif c.L > 0 and (S.up.dyer or 0) == 0 then
		text, target = "② 染色で 色を えらぼう", stationPos("dye")
	elseif c.F > 0 and (S.up.smith or 0) == 0 then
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

-- ================= 落ちた 毛皮に 白い ふちどり =================
task.spawn(function()
	local dm = workspace:WaitForChild("Drops")
	local hl = Instance.new("Highlight")
	hl.Name = "DropOutline"
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 0.82
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = dm
	hl.Parent = dm
	-- ゆっくり 光って 目立たせる
	while hl.Parent do
		local t = os.clock() * 3
		hl.OutlineTransparency = 0.25 - math.sin(t) * 0.25
		hl.FillTransparency = 0.8 - math.sin(t) * 0.08
		task.wait(0.05)
	end
end)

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

local function myGun()
	return Cfg.GUN[S.gun or "fluff"] or Cfg.GUNS[1]
end
local stowed, stowToast = false, false
local function inMyPlotArea()
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return hrp ~= nil and Cfg.inPlot(hrp.Position)
end
local function hookTool(tool)
	if not tool:IsA("Tool") or not tool:GetAttribute("LFGun") or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true)
	tool.Activated:Connect(function()
		local g = myGun()
		local t = os.clock()
		if t - lastShot < g.cd then
			return
		end
		if inMyPlotArea() then
			return
		end
		lastShot = t
		local target = aimPoint()
		local char = me.Character
		local head = char and char:FindFirstChild("Head")
		local h = tool:FindFirstChild("Handle")
		local tip = h and h:FindFirstChild("Tip")
		local from = tip and tip.WorldPosition or cam.CFrame.Position
		local origin = head and head.Position or from
		local aim = (target - origin)
		if aim.Magnitude < 0.5 then
			return
		end
		aim = aim.Unit
		for _, dir in Cfg.shotDirs(g, aim) do
			local res = workspace:Raycast(origin, dir * g.range, rayP)
			local stop = res and res.Position or origin + dir * g.range
			shotFx(from, stop, g.k)
		end
		sfx("sfx_shot_" .. g.k, 0.4, 0.95 + math.random() * 0.1)
		R.Shoot:FireServer(target)
	end)
	tool.Equipped:Connect(function()
		if inMyPlotArea() then
			local hum = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				task.defer(function()
					hum:UnequipTools()
				end)
			end
			stowed = true
		else
			sfx("sfx_equip", 0.35)
		end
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

-- ================= 〇〇タイムの 雰囲気（空・光・霧・色・舞うもの・BGM） =================
local Lighting = game:GetService("Lighting")
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atm.Parent = Lighting
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "LFTime"
cc.Parent = Lighting
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
bloom.Parent = Lighting
local MOOD = {
	none = { clock = 14.2, bright = 2.4, amb = Color3.fromRGB(125, 115, 110), out = Color3.fromRGB(150, 140, 135), dens = 0.28, acol = Color3.fromRGB(200, 205, 220), decay = Color3.fromRGB(110, 120, 140), haze = 0.6, tint = Color3.new(1, 1, 1), sat = 0.1, con = 0.04, bloom = 0.6 },
	fluff = { clock = 12.5, bright = 3, amb = Color3.fromRGB(200, 205, 225), out = Color3.fromRGB(215, 225, 255), dens = 0.34, acol = Color3.fromRGB(235, 240, 255), decay = Color3.fromRGB(200, 215, 255), haze = 1.4, tint = Color3.fromRGB(245, 248, 255), sat = 0.05, con = 0, bloom = 1 },
	rare = { clock = 16.6, bright = 2.6, amb = Color3.fromRGB(160, 120, 165), out = Color3.fromRGB(210, 160, 215), dens = 0.36, acol = Color3.fromRGB(255, 185, 230), decay = Color3.fromRGB(180, 140, 255), haze = 2, tint = Color3.fromRGB(255, 232, 248), sat = 0.3, con = 0.06, bloom = 1.4 },
	gold = { clock = 17.6, bright = 2.6, amb = Color3.fromRGB(170, 130, 80), out = Color3.fromRGB(255, 200, 120), dens = 0.34, acol = Color3.fromRGB(255, 200, 110), decay = Color3.fromRGB(255, 150, 70), haze = 1.6, tint = Color3.fromRGB(255, 238, 205), sat = 0.25, con = 0.08, bloom = 1.3 },
	mutant = { clock = 21.5, bright = 1.6, amb = Color3.fromRGB(100, 60, 150), out = Color3.fromRGB(120, 80, 180), dens = 0.42, acol = Color3.fromRGB(130, 70, 210), decay = Color3.fromRGB(60, 255, 190), haze = 2.2, tint = Color3.fromRGB(215, 195, 255), sat = 0.2, con = 0.16, bloom = 1.6 },
	boss = { clock = 19.2, bright = 1.9, amb = Color3.fromRGB(85, 95, 140), out = Color3.fromRGB(105, 115, 165), dens = 0.42, acol = Color3.fromRGB(120, 130, 175), decay = Color3.fromRGB(70, 80, 140), haze = 2.2, tint = Color3.fromRGB(225, 232, 255), sat = -0.08, con = 0.18, bloom = 1.3 },
}
local evPart = Instance.new("Part")
evPart.Name = "TimeFx"
evPart.Anchored = true
evPart.CanCollide = false
evPart.CanQuery = false
evPart.CanTouch = false
evPart.Transparency = 1
evPart.Size = Vector3.new(170, 1, 170)
evPart.Parent = fxFolder
local evPE = Instance.new("ParticleEmitter")
evPE.Texture = Img.fxSpark
evPE.Shape = Enum.ParticleEmitterShape.Box
evPE.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
evPE.Rate = 0
evPE.Parent = evPart
local SKYFX = {
	fluff = { col = ColorSequence.new(Color3.new(1, 1, 1)), size = { 1.6, 2.6 }, speed = { 4, 8 }, rate = 70, life = 9, dir = Enum.NormalId.Bottom, light = 0.2, y = 40 },
	rare = { col = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 120)), ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 230, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 140, 255)) }), size = { 0.5, 1 }, speed = { 2, 5 }, rate = 80, life = 10, dir = Enum.NormalId.Bottom, light = 1, y = 34 },
	gold = { col = ColorSequence.new(Color3.fromRGB(255, 215, 90)), size = { 0.6, 1.1 }, speed = { 9, 15 }, rate = 90, life = 5, dir = Enum.NormalId.Bottom, light = 0.8, y = 40 },
	mutant = { col = ColorSequence.new(Color3.fromRGB(90, 255, 190), Color3.fromRGB(190, 110, 255)), size = { 0.4, 0.9 }, speed = { 2, 5 }, rate = 90, life = 8, dir = Enum.NormalId.Top, light = 1, y = -6 },
	boss = { col = ColorSequence.new(Color3.fromRGB(255, 235, 150), Color3.fromRGB(255, 190, 60)), size = { 0.25, 0.6 }, speed = { 3, 7 }, rate = 70, life = 7, dir = Enum.NormalId.Top, light = 1, y = -6 },
}
local curMood = nil
local function setMood(k, fast)
	k = k or "none"
	if curMood == k then
		return
	end
	curMood = k
	local d = MOOD[k] or MOOD.none
	local ti = TweenInfo.new(fast and 0 or 2.5, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, ti, { ClockTime = d.clock, Brightness = d.bright, Ambient = d.amb, OutdoorAmbient = d.out }):Play()
	TweenService:Create(atm, ti, { Density = d.dens, Color = d.acol, Decay = d.decay, Haze = d.haze }):Play()
	TweenService:Create(cc, ti, { TintColor = d.tint, Saturation = d.sat, Contrast = d.con }):Play()
	TweenService:Create(bloom, ti, { Intensity = d.bloom }):Play()
	local f = SKYFX[k]
	if f then
		evPE.Color = f.col
		evPE.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, f.size[1]), NumberSequenceKeypoint.new(0.5, f.size[2]), NumberSequenceKeypoint.new(1, 0) })
		evPE.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
		evPE.Speed = NumberRange.new(f.speed[1], f.speed[2])
		evPE.Lifetime = NumberRange.new(f.life * 0.6, f.life)
		evPE.EmissionDirection = f.dir
		evPE.LightEmission = f.light
		evPE.SpreadAngle = Vector2.new(20, 20)
		evPE.RotSpeed = NumberRange.new(-60, 60)
		evPE.Rotation = NumberRange.new(0, 360)
		evPE.Rate = f.rate
		evPart:SetAttribute("Y", f.y)
	else
		evPE.Rate = 0
	end
	setBgm(k == "none" and "bgm_main" or ("bgm_" .. k))
end
-- ボスラッシュ中は ときどき 稲光（画面が 一瞬 白く 光る）
task.spawn(function()
	while true do
		task.wait(4 + math.random() * 6)
		if curMood == "boss" then
			for _, b in { 0.45, 0.25 } do
				cc.Brightness = b
				TweenService:Create(cc, TweenInfo.new(0.18), { Brightness = 0 }):Play()
				task.wait(0.22)
			end
		end
	end
end)
setMood("none", true)

-- タイム開始の 大きな 文字
local function eventSplash(k)
	local e = Cfg.EVENTS[k]
	if not e then
		return
	end
	local f = frame(ui, UDim2.fromOffset(620, 120), UDim2.new(0.5, 0, 0.38, 0), Color3.new(), Vector2.new(0.5, 0.5))
	f.BackgroundTransparency = 1
	local big = txt(f, e.icon .. " " .. e.name .. "！", UDim2.new(1, 0, 0, 70), UDim2.new(), 56, e.col)
	big.TextScaled = true
	local sub = txt(f, e.desc, UDim2.new(1, 0, 0, 34), UDim2.fromOffset(0, 76), 22, CREAM)
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = f
	TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local wob = TweenService:Create(big, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 4, true), { Rotation = 3 })
	wob:Play()
	task.delay(3.2, function()
		TweenService:Create(big, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(sub, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TweenService:Create(sc, TweenInfo.new(0.5), { Scale = 1.3 }):Play()
		task.wait(0.55)
		f:Destroy()
	end)
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		burst(hrp.Position + Vector3.new(0, 6, 0), e.col, 60, 2, 30)
	end
end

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
	local _, anyGun = next(gunCards)
	if modal and anyGun and anyGun.b.Parent then
		refreshGuns()
	end
	rebB.ImageColor3 = S.money >= Cfg.rebirthCost(S.reb or 0) and Color3.fromRGB(255, 240, 150) or Color3.new(1, 1, 1)
end

-- ================= サーバーからの 知らせ =================
R.Msg.OnClientEvent:Connect(function(m)
	local t = m.t
	if t == "state" then
		S.money, S.earned, S.made, S.likes, S.cash = m.money, m.earned, m.made, m.likes, m.cash
		S.inv, S.up, S.dye, S.prod, S.slot, S.busy, S.disp = m.inv or {}, m.up or S.up, m.dye, m.prod, m.slot, m.busy, m.disp or {}
		S.guns, S.gun, S.reb, S.dex, S.dexm = m.guns or S.guns, m.gun or S.gun, m.reb or 0, m.dex or {}, m.dexm or {}
		S.pdex, S.pbest = m.pdex or {}, m.pbest or {}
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
		shotFx(Vector3.new(m.ax, m.ay, m.az), Vector3.new(m.bx, m.by, m.bz), m.g)
	elseif t == "splash" then
		local p = Vector3.new(m.x, m.y, m.z)
		splashFx(p, m.r or 8, m.g)
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if hrp and (hrp.Position - p).Magnitude < 90 then
			sfx("sfx_splash", 0.45)
		end
	elseif t == "pdex" then
		sfx("sfx_dex", 0.6)
		dexDot.Visible = true
	elseif t == "dex" then
		if m.first or m.mut then
			sfx("sfx_dex", 0.6)
			dexDot.Visible = true
			local def = Cfg.creatureDef(m.k)
			local f = frame(ui, UDim2.fromOffset(300, 64), UDim2.new(1, -90, 0.5, 10), BROWN2, Vector2.new(1, 0.5))
			round(f, 14)
			stroke(f, 3, GOLD)
			local l = txt(f, "📖 図鑑に 登録！\n" .. (def and def.name or ""), UDim2.fromScale(1, 1), UDim2.new(), 20, GOLD)
			l.TextWrapped = true
			local sc = Instance.new("UIScale")
			sc.Scale = 0.3
			sc.Parent = f
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			task.delay(2.6, function()
				f:Destroy()
			end)
		end
	elseif t == "gunGot" then
		sfx("sfx_buy", 0.6)
		local g = Cfg.GUN[m.k]
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if hrp and g then
			burst(hrp.Position, g.col, 40, 1.4, 18)
			floatText(hrp.Position + Vector3.new(0, 5, 0), "🔫 " .. g.name .. " ゲット！", g.col, 30, 1.8)
		end
	elseif t == "reborn" then
		sfx("sfx_rebirth", 0.7)
		local hrp = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			burst(hrp.Position, Color3.fromRGB(150, 220, 255), 80, 2.2, 36)
			floatText(hrp.Position + Vector3.new(0, 6, 0), "🌀 再生！ 売上 ×" .. Cfg.rebirthMul(m.n), Color3.fromRGB(150, 220, 255), 40, 2.4)
		end
	elseif t == "event" then
		if m.k then
			sfx("sfx_event", 0.7)
			eventSplash(m.k)
			setMood(m.k)
		else
			sfx("sfx_event_end", 0.5)
			setMood("none")
		end
	elseif t == "hit" then
		local p = Vector3.new(m.x, m.y, m.z)
		if m.u == me.UserId then
			if typeof(m.m) == "Instance" then
				hpFocus[m.m] = os.clock()
			end
			sfx("sfx_hit", 0.45, 0.9 + math.random() * 0.3)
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
			sfx(m.boss and "sfx_hanabi" or "sfx_pop", m.boss and 0.7 or 0.55, m.boss and 1 or (0.9 + math.random() * 0.2))
			if m.v ~= "n" then
				sfx("sfx_rare", 0.45)
			end
			if m.mut then
				sfx("sfx_mutant", 0.5)
			end
		end
	elseif t == "pick" then
		local p = Vector3.new(m.x, m.y, m.z)
		local col = VARCOL[m.v] or CREAM
		floatText(p + Vector3.new(0, 2, 0), "+1 " .. (m.v ~= "n" and (Cfg.VARIANTS[m.v].name .. "の ") or "") .. "ぬけがら", col, m.v ~= "n" and 26 or 20, 1.2)
		sfx(m.v ~= "n" and "sfx_rare" or "sfx_pick", m.v ~= "n" and 0.35 or 0.45, 1 + math.random() * 0.1)
	elseif t == "made" then
		if m.w == "craft" then
			local q = Cfg.parse(m.k)
			if q then
				toast((PICON[q.prod] or "") .. " " .. Cfg.nameOf(m.k) .. " が できた！", m.rank >= 4 and "gold" or (m.rank >= 3 and "rare" or "ok"))
				sfx(m.rank >= 3 and "sfx_perfect" or "sfx_craft", 0.5)
			end
		elseif m.w == "tan" then
			toast("🛁 鞣し革 " .. m.n .. "枚 できた → 染色へ！", "ok")
			sfx("sfx_tan", 0.45)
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
			sfx("sfx_sell", 0.45)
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
		sfx("sfx_buy", 0.55)
		sfx("sfx_tierup", 0.4)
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
		sfx("sfx_boss", 0.6)
		sfx("sfx_riser", 0.35)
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
	updateHpBars(dt)
	guide.Visible = modal == nil
	-- ボス
	local bhp = workspace:FindFirstChild("World") and workspace.World:GetAttribute("BossHP")
	-- ボスの 近く（森の 中）に いるときだけ 出す
	local nearBoss = false
	if bhp and bhp > 0 and hrpA then
		local cf = workspace:FindFirstChild("Creatures")
		local bm = cf and cf:FindFirstChild("Boss")
		if bm and bm.PrimaryPart then
			nearBoss = (bm.PrimaryPart.Position - hrpA.Position).Magnitude < 150
		end
	end
	bossBar.Visible = nearBoss
	if bhp then
		bossFill.Size = UDim2.fromScale(math.clamp(bhp, 0, 1), 1)
	end
	-- 〇〇タイムの 空の つぶ（カメラの まわり）
	local fy = evPart:GetAttribute("Y") or 30
	evPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, fy, 0))
	-- 図鑑の 見本を くるくる
	if modal then
		for mdl, d in dexSpin do
			if mdl.Parent then
				local c = d.cf.Position
				mdl:PivotTo(CFrame.new(c) * CFrame.Angles(0, math.sin(os.clock() * 0.8 + d.t) * 0.7, 0) * CFrame.new(-c) * d.base)
			end
		end
	end
	guideAcc += dt
	if guideAcc > 0.25 then
		guideAcc = 0
		updateGuide()
		-- 〇〇タイムの 看板
		local wa = workspace:FindFirstChild("World")
		local ev = wa and wa:GetAttribute("Event")
		local st = workspace:GetServerTimeNow()
		if ev and Cfg.EVENTS[ev] then
			local e = Cfg.EVENTS[ev]
			local left = math.max(0, math.floor((wa:GetAttribute("EventEnd") or st) - st))
			evName.Text = e.icon .. " " .. e.name
			evName.TextColor3 = e.col
			evTime.Text = string.format("のこり %d:%02d", left // 60, left % 60)
			evGlow.Color = e.col
			evGlow.Thickness = 2 + math.abs(math.sin(os.clock() * 4)) * 2
			setMood(ev)
		else
			local nx = wa and wa:GetAttribute("NextEvent")
			local left = nx and math.max(0, math.floor(nx - st)) or 0
			evName.Text = "⏰ 次の タイム"
			evName.TextColor3 = CREAM
			evTime.Text = nx and string.format("あと %d:%02d", left // 60, left % 60) or ""
			evGlow.Thickness = 0
			setMood("none")
		end
		-- お店の 中では 銃を しまう／出たら もどす
		local char = me.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			local tool = char:FindFirstChildOfClass("Tool")
			if inMyPlotArea() then
				if tool and tool:GetAttribute("LFGun") then
					hum:UnequipTools()
					if not stowed then
						sfx("sfx_stow", 0.4)
					end
					stowed = true
					if not stowToast then
						stowToast = true
						toast("🏠 お店・工房の 中では 銃を しまうよ（外に 出ると もどる）", "info")
					end
				end
			elseif stowed then
				stowed = false
				if not tool then
					for _, t2 in me.Backpack:GetChildren() do
						if t2:IsA("Tool") and t2:GetAttribute("LFGun") then
							hum:EquipTool(t2)
							break
						end
					end
				end
			end
		end
	end
end)

refresh()
