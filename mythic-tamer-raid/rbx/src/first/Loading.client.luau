-- ロード画面：背景・7クラスの立ち絵・ロゴ・ロードバー。試作の #load と同じ並び（960×540 の中に置いて画面に合わせて拡大）
-- クライアントの準備ができたら（プレイヤーの属性 MTRReady）フェードして消える
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local ART = require(script.Parent:WaitForChild("LoadArt"))
local player = Players.LocalPlayer

ReplicatedFirst:RemoveDefaultLoadingScreen()

local gui = Instance.new("ScreenGui")
gui.Name = "MTRLoading"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 100
gui.ResetOnSpawn = false

local function img(name: string, parent: Instance): ImageLabel
	local a = ART[name]
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Image = "rbxassetid://" .. a[1]
	l.ImageRectOffset = Vector2.new(a[2], a[3])
	l.ImageRectSize = Vector2.new(a[4], a[5])
	l.Parent = parent
	return l
end

local back = Instance.new("Frame")
back.BackgroundColor3 = Color3.fromRGB(12, 16, 36)
back.BorderSizePixel = 0
back.Size = UDim2.fromScale(1, 1)
back.Parent = gui
local bg = img("bg", back)
bg.Size = UDim2.fromScale(1, 1)
bg.ScaleType = Enum.ScaleType.Crop

-- 960×540 の板を画面の真ん中に置いて拡大する
local stage = Instance.new("Frame")
stage.BackgroundTransparency = 1
stage.Size = UDim2.fromOffset(960, 540)
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.fromScale(0.5, 0.5)
stage.Parent = back
local sc = Instance.new("UIScale")
sc.Parent = stage
local function fit()
	local v = gui.AbsoluteSize
	if v.X > 0 then
		sc.Scale = math.min(v.X / 960, v.Y / 540)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

-- 7人：真ん中ほど手前・大きく、外ほど奥・小さく
local ORD = { "Summoner", "Alchemist", "Guardian", "BeastTamer", "Hunter", "Elementalist", "TreasureHunter" }
local chars = {}
for i, k in ORD do
	local d = math.abs(i - 4)
	local a = ART["art_" .. k]
	local hh = 215 - d * 22
	local c = img("art_" .. k, stage)
	c.Size = UDim2.fromOffset(math.floor(hh * a[4] / a[5]), hh)
	c.AnchorPoint = Vector2.new(0.5, 1)
	c.Position = UDim2.fromOffset(480 + (i - 4) * 122, 540 - 18 - d * 16)
	c.ZIndex = 10 - d
	c.ImageTransparency = 1
	table.insert(chars, { c = c, y = 540 - 18 - d * 16, d = d, ph = i * 0.3 })
end

local logo = img("logo", stage)
logo.Size = UDim2.fromOffset(400, math.floor(400 * ART.logo[5] / ART.logo[4]))
logo.AnchorPoint = Vector2.new(0.5, 0)
logo.Position = UDim2.fromOffset(480, 26)
logo.ZIndex = 20
local ls = Instance.new("UIScale")
ls.Scale = 0.6
ls.Parent = logo

local bar = Instance.new("Frame")
bar.BackgroundColor3 = Color3.fromRGB(11, 15, 34)
bar.BackgroundTransparency = 0.2
bar.Size = UDim2.fromOffset(360, 18)
bar.AnchorPoint = Vector2.new(0.5, 0)
bar.Position = UDim2.fromOffset(480, 238)
bar.ZIndex = 20
bar.Parent = stage
local bc = Instance.new("UICorner")
bc.CornerRadius = UDim.new(0, 9)
bc.Parent = bar
local bs = Instance.new("UIStroke")
bs.Color = Color3.fromRGB(6, 8, 15)
bs.Thickness = 3
bs.Parent = bar
local fill = Instance.new("Frame")
fill.BorderSizePixel = 0
fill.BackgroundColor3 = Color3.new(1, 1, 1)
fill.Size = UDim2.fromScale(0, 1)
fill.ZIndex = 21
fill.Parent = bar
local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0, 9)
fc.Parent = fill
local fg = Instance.new("UIGradient")
fg.Color = ColorSequence.new(Color3.fromRGB(255, 229, 138), Color3.fromRGB(240, 168, 48))
fg.Rotation = 90
fg.Parent = fill
local txt = Instance.new("TextLabel")
txt.BackgroundTransparency = 1
txt.Font = Enum.Font.FredokaOne
txt.TextSize = 15
txt.TextColor3 = Color3.new(1, 1, 1)
txt.Text = "Loading... 0%"
txt.Size = UDim2.fromOffset(360, 20)
txt.AnchorPoint = Vector2.new(0.5, 0)
txt.Position = UDim2.fromOffset(480, 260)
txt.ZIndex = 20
txt.Parent = stage
local ts = Instance.new("UIStroke")
ts.Thickness = 2
ts.Color = Color3.fromRGB(6, 8, 15)
ts.Parent = txt

gui.Parent = player:WaitForChild("PlayerGui")
fit()

-- 絵を先に読む（ロード画面そのものの絵）
pcall(function()
	ContentProvider:PreloadAsync({ bg, logo })
end)
-- 出てくる演出
TweenService:Create(ls, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
for _, ch in chars do
	ch.c.Position = UDim2.fromOffset(ch.c.Position.X.Offset, ch.y + 30)
	task.delay(0.1 + ch.d * 0.12, function()
		TweenService:Create(ch.c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0, Position = UDim2.fromOffset(ch.c.Position.X.Offset, ch.y) }):Play()
	end)
end
local t0 = os.clock()
local bob = RunService.RenderStepped:Connect(function()
	if os.clock() - t0 < 1 then
		return
	end
	for _, ch in chars do
		ch.c.Position = UDim2.fromOffset(ch.c.Position.X.Offset, ch.y - math.max(0, math.sin((os.clock() + ch.ph) * math.pi / 1.2)) * 5)
	end
end)

-- 進み：ゲームの読みこみ → クライアントの準備（絵のアトラスを読み終わる）。見た目は少しずつ追いかける
local shown = 0
local function want(): number
	if player:GetAttribute("MTRReady") then
		return 1
	end
	local base = if game:IsLoaded() then 0.5 else 0.1
	-- 待っている間もゆっくり進む（0.95 で止まる）
	return math.min(0.95, base + (os.clock() - t0) * 0.04)
end
while true do
	local w = want()
	shown += (w - shown) * 0.12
	if w >= 1 and shown > 0.985 then
		shown = 1
	end
	fill.Size = UDim2.fromScale(shown, 1)
	txt.Text = if shown >= 1 then "Ready!" else ("Loading... " .. math.floor(shown * 100) .. "%")
	if shown >= 1 or os.clock() - t0 > 40 then
		break
	end
	task.wait()
end
task.wait(math.max(0.4, 2.6 - (os.clock() - t0)))

-- フェードして消す
local ti = TweenInfo.new(0.5)
for _, o in gui:GetDescendants() do
	if o:IsA("ImageLabel") then
		TweenService:Create(o, ti, { ImageTransparency = 1 }):Play()
	elseif o:IsA("TextLabel") then
		TweenService:Create(o, ti, { TextTransparency = 1 }):Play()
	elseif o:IsA("UIStroke") then
		TweenService:Create(o, ti, { Transparency = 1 }):Play()
	end
	if o:IsA("Frame") then
		TweenService:Create(o, ti, { BackgroundTransparency = 1 }):Play()
	end
end
TweenService:Create(back, ti, { BackgroundTransparency = 1 }):Play()
task.wait(0.55)
bob:Disconnect()
gui:Destroy()
