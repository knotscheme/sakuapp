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

local S = { money = 0, earned = 0, made = 0, likes = 0, inv = {}, up = {}, dye = "br", prod = "kc", slot = 0, busy = nil, disp = {} }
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
-- ふっくらボタン
local function btn(parent, text, size, pos, col, anchor, ts)
	local holder = frame(parent, size, pos, Color3.new(), anchor)
	holder.BackgroundTransparency = 1
	local shade = frame(holder, UDim2.new(1, 0, 1, 0), UDim2.fromOffset(0, 4), col:Lerp(Color3.new(0, 0, 0), 0.45))
	round(shade, 14)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = col
	b.Size = UDim2.fromScale(1, 1)
	b.Parent = holder
	round(b, 14)
	stroke(b, 3)
	grad(b, Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215))
	local l = txt(b, text, UDim2.fromScale(1, 1), UDim2.new(), ts or 20)
	squish(b)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		shade.BackgroundColor3 = b.BackgroundColor3:Lerp(Color3.new(0, 0, 0), 0.45)
	end)
	return b, l, holder
end
local function panel(parent, size, pos, anchor)
	local f = frame(parent, size, pos, BROWN, anchor)
	f.BackgroundTransparency = 0.08
	round(f, 18)
	stroke(f, 3, GOLD)
	return f
end

local verL = txt(ui, "v1", UDim2.fromOffset(60, 14), UDim2.new(0, 8, 1, -6), 11, CREAM, Vector2.new(0, 1))
verL.TextXAlignment = Enum.TextXAlignment.Left
verL.TextTransparency = 0.45

-- ================= 左上：お金・もちもの =================
local moneyBox = panel(ui, UDim2.fromOffset(230, 50), UDim2.fromOffset(14, 12))
round(moneyBox, 25)
img(moneyBox, "icCoin", UDim2.fromOffset(40, 40), UDim2.fromOffset(6, 5))
local moneyL = txt(moneyBox, "0", UDim2.new(1, -56, 1, 0), UDim2.fromOffset(50, 0), 28, GOLD)
moneyL.TextXAlignment = Enum.TextXAlignment.Left

local invBox = panel(ui, UDim2.fromOffset(200, 176), UDim2.fromOffset(14, 70))
txt(invBox, "もちもの", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 4), 17, GOLD)
local ROWS = {
	{ k = "H", icon = "🐮", name = "ぬけがら" },
	{ k = "L", icon = "🟫", name = "鞣し革" },
	{ k = "F", icon = "🎨", name = "完成革" },
	{ k = "P", icon = "👜", name = "製品" },
}
local rowL = {}
for i, r in ROWS do
	local y = 30 + (i - 1) * 30
	local bg = frame(invBox, UDim2.new(1, -16, 0, 26), UDim2.fromOffset(8, y), BROWN2)
	round(bg, 10)
	local l = txt(bg, r.icon .. " " .. r.name, UDim2.new(1, -60, 1, 0), UDim2.fromOffset(8, 0), 15, CREAM)
	l.TextXAlignment = Enum.TextXAlignment.Left
	local n = txt(bg, "0", UDim2.fromOffset(54, 26), UDim2.new(1, -58, 0, 0), 17, CREAM)
	n.TextXAlignment = Enum.TextXAlignment.Right
	rowL[r.k] = { n = n, bg = bg }
end
local rareL = txt(invBox, "", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 150), 12, Color3.fromRGB(255, 220, 130))
rareL.TextXAlignment = Enum.TextXAlignment.Left

-- ================= 上：次に やること・大口注文・ボス =================
local guide = panel(ui, UDim2.fromOffset(460, 44), UDim2.new(0.5, 0, 0, 10), Vector2.new(0.5, 0))
round(guide, 22)
local guideL = txt(guide, "", UDim2.new(1, -20, 1, 0), UDim2.fromOffset(10, 0), 18, CREAM)
local orderBar = frame(ui, UDim2.fromOffset(420, 26), UDim2.new(0.5, 0, 0, 60), Color3.fromRGB(60, 40, 90), Vector2.new(0.5, 0))
orderBar.BackgroundTransparency = 0.15
round(orderBar, 13)
local orderL = txt(orderBar, "", UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), 14, CREAM)
orderBar.Visible = false
local bossBar = frame(ui, UDim2.fromOffset(360, 30), UDim2.new(0.5, 0, 0, 92), Color3.fromRGB(60, 30, 20), Vector2.new(0.5, 0))
round(bossBar, 15)
stroke(bossBar, 3, GOLD)
local bossFill = frame(bossBar, UDim2.fromScale(1, 1), UDim2.new(), GOLD)
round(bossFill, 15)
txt(bossBar, "👑 もふもふ大ウシ を みんなで うて！", UDim2.fromScale(1, 1), UDim2.new(), 15, CREAM)
bossBar.Visible = false

-- ================= トースト =================
local toastHolder = frame(ui, UDim2.fromOffset(520, 200), UDim2.new(0.5, 0, 0, 128), Color3.new(), Vector2.new(0.5, 0))
toastHolder.BackgroundTransparency = 1
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.Padding = UDim.new(0, 6)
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
	local f = frame(toastHolder, UDim2.fromOffset(500, 34), UDim2.new(), TOASTCOL[kind or "info"] or BROWN2)
	f.LayoutOrder = toastN
	round(f, 17)
	stroke(f, 2, CREAM)
	local l = txt(f, s, UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), 15, CREAM)
	l.TextScaled = true
	local sz = Instance.new("UITextSizeConstraint")
	sz.MaxTextSize = 16
	sz.Parent = l
	local kids = toastHolder:GetChildren()
	local frames = {}
	for _, c in kids do
		if c:IsA("Frame") then
			table.insert(frames, c)
		end
	end
	if #frames > 4 then
		table.sort(frames, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		frames[1]:Destroy()
	end
	local sc = Instance.new("UIScale")
	sc.Scale = 0.6
	sc.Parent = f
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(4, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			task.wait(0.45)
			f:Destroy()
		end
	end)
end

-- ================= 右：ボタン =================
local shopB = btn(ui, "🔧 道具屋", UDim2.fromOffset(120, 54), UDim2.new(1, -14, 0.5, -60), Color3.fromRGB(80, 150, 220), Vector2.new(1, 0.5), 20)
local stockB = btn(ui, "🛍 並べる", UDim2.fromOffset(120, 46), UDim2.new(1, -14, 0.5, 0), Color3.fromRGB(230, 120, 70), Vector2.new(1, 0.5), 18)
local muteB, muteL = btn(ui, "🔊", UDim2.fromOffset(46, 46), UDim2.new(1, -14, 0, 14), BROWN2, Vector2.new(1, 0), 20)
muteB.MouseButton1Click:Connect(function()
	muted = not muted
	muteL.Text = muted and "🔇" or "🔊"
	bgm.Volume = muted and 0 or 0.22
end)
stockB.MouseButton1Click:Connect(function()
	sfx("sfx_tap", 0.4)
	R.Req:FireServer({ t = "stock" })
end)

-- ================= モーダル（道具屋・染め・作る） =================
local dim = frame(ui, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(0, 0, 0))
dim.BackgroundTransparency = 0.45
dim.Visible = false
dim.ZIndex = 5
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
	local p = panel(ui, UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.52), Vector2.new(0.5, 0.5))
	p.ZIndex = 6
	p.Active = true
	txt(p, title, UDim2.new(1, -80, 0, 40), UDim2.fromOffset(20, 8), 24, GOLD)
	local x = btn(p, "✕", UDim2.fromOffset(44, 44), UDim2.new(1, -10, 0, 10), Color3.fromRGB(220, 80, 80), Vector2.new(1, 0), 20)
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
local function openShop()
	local p = openModal("🔧 道具屋", 720, 420)
	local sf = Instance.new("ScrollingFrame")
	sf.Size = UDim2.new(1, -24, 1, -64)
	sf.Position = UDim2.fromOffset(12, 56)
	sf.BackgroundTransparency = 1
	sf.ScrollBarThickness = 8
	sf.BorderSizePixel = 0
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.CanvasSize = UDim2.new()
	sf.ZIndex = 7
	sf.Parent = p
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(336, 96)
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = sf
	shopCards = {}
	for i, k in Cfg.UP_ORDER do
		local def = Cfg.UP[k]
		local c = frame(sf, UDim2.new(), UDim2.new(), BROWN2)
		c.LayoutOrder = i
		round(c, 14)
		local nm = txt(c, def.icon .. " " .. def.name, UDim2.fromOffset(210, 28), UDim2.fromOffset(10, 6), 17, CREAM)
		nm.TextXAlignment = Enum.TextXAlignment.Left
		local lv = txt(c, "", UDim2.fromOffset(100, 22), UDim2.fromOffset(10, 32), 13, GOLD)
		lv.TextXAlignment = Enum.TextXAlignment.Left
		local now = txt(c, "", UDim2.fromOffset(210, 18), UDim2.fromOffset(10, 52), 11, Color3.fromRGB(220, 210, 190))
		now.TextXAlignment = Enum.TextXAlignment.Left
		local nxt = txt(c, "", UDim2.fromOffset(220, 20), UDim2.fromOffset(10, 70), 12, Color3.fromRGB(170, 240, 170))
		nxt.TextXAlignment = Enum.TextXAlignment.Left
		local b, bl = btn(c, "", UDim2.fromOffset(96, 52), UDim2.new(1, -8, 0.5, 0), GREEN, Vector2.new(1, 0.5), 17)
		b.MouseButton1Click:Connect(function()
			sfx("sfx_tap", 0.4)
			R.Req:FireServer({ t = "buy", k = k })
		end)
		shopCards[k] = { lv = lv, now = now, nxt = nxt, b = b, bl = bl }
	end
	refreshShop()
end
shopB.MouseButton1Click:Connect(openShop)

-- --- 染める ---
local function openDye()
	local c = counts()
	local p = openModal("🎨 何色に 染める？", 700, 300)
	txt(p, "鞣し革 " .. c.L .. "枚を 染めて 干すよ。色で 値段が 変わる！", UDim2.new(1, -40, 0, 24), UDim2.fromOffset(20, 50), 15, CREAM)
	for i, col in Cfg.COLORS do
		local x = 20 + (i - 1) * 94
		local open = col.lv <= (S.up.dye or 0)
		local card = frame(p, UDim2.fromOffset(86, 150), UDim2.fromOffset(x, 90), BROWN2)
		round(card, 14)
		local sw = frame(card, UDim2.fromOffset(60, 60), UDim2.fromOffset(13, 10), col.rgb)
		round(sw, 30)
		stroke(sw, 3, col.k == S.dye and GOLD or CREAM)
		txt(card, col.name, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 74), 18, CREAM)
		txt(card, "×" .. col.mul, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 98), 15, GOLD)
		local b = Instance.new("TextButton")
		b.BackgroundTransparency = 1
		b.Text = ""
		b.Size = UDim2.fromScale(1, 1)
		b.Parent = card
		squish(b)
		if open then
			local pick = txt(card, col.k == S.dye and "いまの色" or "えらぶ", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 122), 13, Color3.fromRGB(170, 240, 170))
			pick.Name = "P"
			b.MouseButton1Click:Connect(function()
				sfx("sfx_glow", 0.5)
				R.Req:FireServer({ t = "dye", col = col.k })
				closeModal()
			end)
		else
			card.BackgroundColor3 = Color3.fromRGB(70, 60, 56)
			sw.BackgroundTransparency = 0.6
			txt(card, "🔒 染料Lv" .. col.lv, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 122), 12, CREAM)
		end
	end
	txt(p, "染めるとき ふつうの革が まれに エキゾチック・クローム・ゴールデンに 化けるよ！", UDim2.new(1, -40, 0, 22), UDim2.fromOffset(20, 252), 13, Color3.fromRGB(255, 220, 130))
end

-- --- 作る ---
local PICON = { kc = "🔑", wl = "👛", lw = "👝", bg = "👜" }
local function openCraft()
	local p = openModal("🧵 何を 作る？", 760, 340)
	-- 完成革の 内訳
	local groups = {}
	for k, n in S.inv do
		local q = Cfg.parse(k)
		if q and q.s == "F" then
			table.insert(groups, (q.v ~= "n" and (Cfg.VARIANTS[q.v].name .. "・") or "") .. Cfg.COLOR[q.col].name .. "×" .. n)
		end
	end
	local gtxt = #groups > 0 and ("完成革：" .. table.concat(groups, "　")) or "完成革が ないよ（染色ラックで 作ろう）"
	txt(p, gtxt, UDim2.new(1, -40, 0, 22), UDim2.fromOffset(20, 50), 14, CREAM)
	-- ランクの 出やすさ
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
	txt(p, "ランクの 出やすさ：" .. table.concat(parts, "・") .. "（革包丁と ミシンで 上がる）", UDim2.new(1, -40, 0, 20), UDim2.fromOffset(20, 74), 12, Color3.fromRGB(255, 220, 130))
	for i, pr in Cfg.PRODUCTS do
		local x = 20 + (i - 1) * 182
		local open = pr.mach <= (S.up.machine or 0)
		local card = frame(p, UDim2.fromOffset(172, 220), UDim2.fromOffset(x, 104), open and BROWN2 or Color3.fromRGB(70, 60, 56))
		round(card, 14)
		if pr.k == S.prod then
			stroke(card, 3, GOLD)
		end
		txt(card, PICON[pr.k], UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 6), 44, CREAM)
		txt(card, pr.name, UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 64), 19, CREAM)
		txt(card, "同じ色の 革 ×" .. pr.need, UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 92), 13, CREAM)
		txt(card, "💰" .. pr.base .. "〜", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 114), 18, GOLD)
		txt(card, string.format("%.1f秒", Cfg.craftTime(pr.k, S.up.machine or 0, S.up.knife or 0)), UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 140), 12, Color3.fromRGB(220, 210, 190))
		if open then
			local b = btn(card, pr.k == S.prod and "これを作る" or "えらぶ", UDim2.new(1, -20, 0, 42), UDim2.new(0.5, 0, 1, -10), GREEN, Vector2.new(0.5, 1), 16)
			b.MouseButton1Click:Connect(function()
				sfx("sfx_glow", 0.5)
				R.Req:FireServer({ t = "craft", prod = pr.k })
				closeModal()
			end)
		else
			txt(card, "🔒 ミシンLv" .. pr.mach, UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 1, -40), 15, CREAM)
		end
	end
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
local ST_NAME = { tan = "① 鞣し桶", dye = "② 染色ラック", craft = "③ 作業台" }

local function plotOf(inst)
	local m = inst
	while m and m.Parent ~= plotsF do
		m = m.Parent
	end
	return m
end

local function addStation(p)
	local kind = p:GetAttribute("Station")
	if not kind or stationUI[p] then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Adornee = p
	bb.Size = UDim2.fromOffset(170, 62)
	bb.StudsOffsetWorldSpace = Vector3.new(0, kind == "dye" and 10.5 or 7, 0)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Parent = me.PlayerGui
	local bg = frame(bb, UDim2.fromScale(1, 1), UDim2.new(), BROWN)
	bg.BackgroundTransparency = 0.15
	round(bg, 12)
	stroke(bg, 2, GOLD)
	local title = txt(bg, ST_NAME[kind], UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 2), 15, GOLD)
	local info = txt(bg, "", UDim2.new(1, -8, 0, 16), UDim2.fromOffset(4, 22), 11, CREAM)
	local barBg = frame(bg, UDim2.new(1, -16, 0, 12), UDim2.fromOffset(8, 42), Color3.fromRGB(40, 26, 20))
	round(barBg, 6)
	local bar = frame(barBg, UDim2.fromScale(0, 1), UDim2.new(), GREEN)
	round(bar, 6)
	stationUI[p] = { bb = bb, info = info, bar = bar, title = title, kind = kind }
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
local markL = Instance.new("TextLabel")
markL.BackgroundTransparency = 1
markL.Size = UDim2.fromScale(1, 1)
markL.Text = "▼"
markL.TextColor3 = GOLD
markL.TextSize = 40
markL.Font = JFONT
markL.Parent = marker
local ms = Instance.new("UIStroke")
ms.Thickness = 3
ms.Color = BROWN
ms.Parent = markL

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
		if d:IsA("BasePart") and d:GetAttribute("Station") == kind then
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
	if c.H > 0 and (S.up.appr or 0) == 0 then
		text, target = "① ぬけがらを 鞣し桶へ！（近づいて E／タップ）", stationPos("tan")
	elseif c.L > 0 then
		text, target = "② 染色ラックで 色を えらんで 染めよう", stationPos("dye")
	elseif c.F > 0 then
		text, target = "③ 作業台で 製品を 作ろう", stationPos("craft")
	elseif c.P > 0 then
		text = "④ 陳列棚に 並べよう（右の「並べる」でも OK）"
		local m = myPlot()
		local st = m and m:FindFirstChild("Stand1")
		target = st and st.Position
	elseif busy.tan + busy.dye + busy.craft > 0 then
		text = "工房が 作業中…！ その間に 森で もふもふを うとう"
		target = hrp and nearestCreature(hrp.Position)
	elseif stocked > 0 and c.H == 0 then
		text = "お客さんが 来るのを 待ちながら 森で 狩ろう！"
		target = hrp and nearestCreature(hrp.Position)
	else
		text = "🔫 森の もふもふを ふわふわ銃で うとう！（クリック／タップ）"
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
		marker.Enabled = true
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
		r.bg.BackgroundColor3 = c[k] > 0 and Color3.fromRGB(140, 96, 60) or BROWN2
	end
	-- レアの 内訳
	local rare = {}
	for k, n in S.inv do
		local p = Cfg.parse(k)
		if p and p.v ~= "n" then
			rare[p.v] = (rare[p.v] or 0) + n
		end
	end
	local rt = {}
	for _, v in Cfg.VAR_ORDER do
		if rare[v] then
			table.insert(rt, Cfg.VARIANTS[v].name .. "×" .. rare[v])
		end
	end
	rareL.Text = #rt > 0 and ("✨ " .. table.concat(rt, " ")) or ""
	if modal and next(shopCards) and shopCards.gun and shopCards.gun.b.Parent then
		refreshShop()
	end
end

local function orderText()
	if not order then
		orderBar.Visible = false
		return
	end
	orderBar.Visible = true
	local left = math.max(0, order.ends - os.time())
	orderL.Text = string.format("📦 大口注文：%sの %s %d/%d（森の まん中へ）のこり %d:%02d", Cfg.COLOR[order.col].name, Cfg.PROD[order.prod].name, order.have, order.need, left // 60, left % 60)
end

-- ================= サーバーからの 知らせ =================
R.Msg.OnClientEvent:Connect(function(m)
	local t = m.t
	if t == "state" then
		S.money, S.earned, S.made, S.likes = m.money, m.earned, m.made, m.likes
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
			toast("🛁 鞣し革 " .. m.n .. "枚 できた → 染色ラックへ！", "ok")
			sfx("sfx_merge", 0.4)
		else
			toast("🎨 完成革 " .. m.n .. "枚 できた → 作業台へ！", "ok")
			sfx("sfx_merge", 0.4)
		end
	elseif t == "sold" then
		local p = Vector3.new(m.x, m.y, m.z)
		local mine = m.u == me.UserId
		floatText(p + Vector3.new(0, 3, 0), "💰+" .. Cfg.fmt(m.price), m.rank >= 3 and GOLD or Color3.fromRGB(255, 240, 150), mine and 32 or 22, 1.6)
		if mine then
			burst(p, GOLD, 16, 1, 10)
			sfx("sfx_coin", 0.55)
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
		if m.prod then
			order = { prod = m.prod, col = m.col, need = m.need, have = m.have, ends = m.ends }
		else
			order = nil
		end
		orderText()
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
	for p, u in stationUI do
		local q = p:GetAttribute("Q") or 0
		local t0, t1 = p:GetAttribute("T0") or 0, p:GetAttribute("T1") or 0
		local working = t1 > 0 and now < t1 + 0.2
		local a = working and math.clamp((now - t0) / math.max(0.01, t1 - t0), 0, 1) or 0
		u.bar.Size = UDim2.fromScale(a, 1)
		local inf = p:GetAttribute("Info") or ""
		if working and inf ~= "" then
			u.info.Text = inf .. (q > 0 and ("（待ち " .. q .. "）") or "")
		elseif q > 0 then
			u.info.Text = "待ち " .. q
		else
			u.info.Text = u.kind == "tan" and "ぬけがらを 入れてね" or (u.kind == "dye" and "鞣し革を 染めるよ" or "完成革で 作るよ")
		end
	end
	-- ボス
	local bhp = workspace:FindFirstChild("World") and workspace.World:GetAttribute("BossHP")
	bossBar.Visible = bhp ~= nil
	if bhp then
		bossFill.Size = UDim2.fromScale(math.clamp(bhp, 0, 1), 1)
	end
	guideAcc += dt
	if guideAcc > 0.25 then
		guideAcc = 0
		updateGuide()
		orderText()
	end
end)

refresh()
