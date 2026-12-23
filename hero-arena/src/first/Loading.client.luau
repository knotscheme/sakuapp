--!strict
-- 起動時の トップメニュー（プレイ・設定）→ ロード画面（ReplicatedFirst から いちばん先に 出す）
-- メニューを 見て いる あいだに うしろで 絵を 読む。「プレイ」→ ロード画面 → HA_Go を たてる → ゲーム（はじめての 人は オープニング）
-- ClientInit が じゅんび できたら プレイヤーの 属性 HA_Ready を たてる → ここが きえる
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local TOP = "rbxassetid://132070418042500"
local B_PLAY = "rbxassetid://93365248406649"
local B_SET = "rbxassetid://78901496711654"
local B_OFF = "rbxassetid://119734515798155"
local IMG = "rbxassetid://86682696566211"
local BANNER = "rbxassetid://116538816389871"
local WIPE = "rbxassetid://125774653468165"
local INK = Color3.fromRGB(20, 10, 30)

local player = Players.LocalPlayer
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local function new(cls: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(cls)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local gui = new("ScreenGui", { Name = "HA_Loading", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 8, 32), BorderSizePixel = 0 }, gui)
local art = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = IMG, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1 }, bg)
-- 下を 暗く（ゲージを 見やすく）
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, bg)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.9), NumberSequenceKeypoint.new(1, 0.15) }) }, shade)

-- タイトル
local title = new("Frame", { Size = UDim2.fromOffset(300, 115), AnchorPoint = Vector2.new(0, 0), Position = UDim2.new(0, 14, 0, 12), BackgroundTransparency = 1 }, bg)
local tsc = new("UIScale", {}, title)
new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = BANNER, ScaleType = Enum.ScaleType.Fit, Rotation = -2 }, title)
new("TextLabel", { Size = UDim2.fromScale(0.6, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), BackgroundTransparency = 1, Text = "MUTANT BRAWL", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = Color3.fromRGB(120, 40, 200), Rotation = -2 }, title)
new("TextLabel", { Size = UDim2.fromScale(0.42, 0.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), BackgroundTransparency = 1, Text = "ミュータント・ブロウル", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(40, 20, 60), Rotation = -2 }, title)

-- ゲージ
local barBox = new("Frame", { Size = UDim2.new(0.5, 0, 0, 22), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), BackgroundColor3 = INK, BorderSizePixel = 0 }, bg)
new("UICorner", { CornerRadius = UDim.new(0, 11) }, barBox)
new("UIStroke", { Thickness = 3, Color = Color3.new(1, 1, 1) }, barBox)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(110, 255, 90), BorderSizePixel = 0 }, barBox)
new("UICorner", { CornerRadius = UDim.new(0, 11) }, fill)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(160, 70, 255), Color3.fromRGB(110, 255, 90)) }, fill)
local txt = new("TextLabel", { Size = UDim2.new(0.5, 0, 0, 34), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -66), BackgroundTransparency = 1, Text = "LOADING", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = Color3.fromRGB(255, 230, 40) }, bg)
new("UIStroke", { Thickness = 3, Color = INK }, txt)
local tips = {
	"攻撃ボタン連打で3段コンボ！",
	"スティックをはじいて すぐ攻撃でスマッシュ！",
	"%が高いほど遠くへふっとぶ",
	"空中で攻撃するとピタッと止まれる",
	"ゲージがMAXで奥義！",
}
local tip = new("TextLabel", { Size = UDim2.new(0.7, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), BackgroundTransparency = 1, Text = tips[math.random(1, #tips)], Font = Enum.Font.GothamBold, TextScaled = true, TextColor3 = Color3.new(1, 1, 1) }, bg)
new("UIStroke", { Thickness = 2, Color = INK }, tip)

----------------------------------------------------------------- トップメニュー
local GREEN = Color3.fromRGB(110, 255, 90)
local menu = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 6, 20), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 10 }, gui)
local key = new("ImageLabel", { Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Image = TOP, ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, ZIndex = 10 }, menu)
local keySc = new("UIScale", { Scale = 1.02 }, key)
-- 左を 暗く（文字を 見やすく）
local side = new("Frame", { Size = UDim2.fromScale(0.62, 1), BackgroundColor3 = Color3.fromRGB(8, 4, 18), BorderSizePixel = 0, ZIndex = 11 }, menu)
new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1) }) }, side)
local col = new("Frame", { Size = UDim2.fromOffset(420, 560), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.21, 0.55), BackgroundTransparency = 1, ZIndex = 12 }, menu)
local colSc = new("UIScale", {}, col)
local logo = new("Frame", { Size = UDim2.fromOffset(500, 222), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), BackgroundTransparency = 1, ZIndex = 12 }, col)
new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = BANNER, ScaleType = Enum.ScaleType.Fit, Rotation = -2, ZIndex = 12 }, logo)
new("TextLabel", { Size = UDim2.fromScale(0.52, 0.26), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.415), BackgroundTransparency = 1, Text = "MUTANT BRAWL", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = Color3.fromRGB(120, 40, 200), Rotation = -2, ZIndex = 13 }, logo)
new("TextLabel", { Size = UDim2.fromScale(0.42, 0.1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), BackgroundTransparency = 1, Text = "ミュータント・ブロウル", Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.fromRGB(40, 20, 60), Rotation = -2, ZIndex = 13 }, logo)

local function plate(parent: Instance, text: string, img: string, props: { [string]: any }): (any, any, any)
	local b = new("ImageButton", { BackgroundTransparency = 1, Image = img, ScaleType = Enum.ScaleType.Stretch, AutoButtonColor = false, ZIndex = 13 }, parent)
	for k, v in props do
		b[k] = v
	end
	local l = new("TextLabel", { Size = UDim2.new(1, -36, 0.6, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.49), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), ZIndex = 14 }, b)
	new("UIStroke", { Thickness = 3, Color = INK }, l)
	local sc = new("UIScale", {}, b)
	b.MouseButton1Down:Connect(function()
		sc.Scale = 0.93
	end)
	for _, ev in { b.MouseButton1Up, b.MouseLeave } do
		ev:Connect(function()
			sc.Scale = 1
		end)
	end
	return b, l, sc
end
local home = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 12 }, col)
local play, _, playSc = plate(home, "プレイ", B_PLAY, { Size = UDim2.fromOffset(360, 108), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 252) })
local setB = plate(home, "設定", B_SET, { Size = UDim2.fromOffset(290, 84), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 378) })

-- 設定（音楽・ゆれ・オープニング）。かえた 分は ClientInit が 保存する
local set = new("Frame", { Size = UDim2.fromOffset(410, 284), Position = UDim2.fromOffset(5, 220), BackgroundColor3 = Color3.fromRGB(35, 18, 60), BackgroundTransparency = 0.06, Visible = false, ZIndex = 12 }, col)
new("UICorner", { CornerRadius = UDim.new(0, 16) }, set)
new("UIStroke", { Thickness = 4, Color = INK }, set)
local function row(y: number, text: string, attr: string, cam: boolean?)
	local l = new("TextLabel", { Size = UDim2.fromOffset(210, 32), Position = UDim2.fromOffset(20, y + 14), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBlack, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.new(1, 1, 1), ZIndex = 13 }, set)
	new("UIStroke", { Thickness = 2, Color = INK }, l)
	local b, bl = plate(set, "ON", B_PLAY, { Size = UDim2.fromOffset(140, 60), Position = UDim2.fromOffset(254, y) })
	local function show()
		local on = player:GetAttribute(attr) ~= false
		if cam then -- カメラ：横／3D（はじめは 横）
			on = player:GetAttribute(attr) == true
			bl.Text = on and "3D" or "横"
			b.Image = on and B_PLAY or B_SET
			return
		end
		bl.Text = on and "ON" or "OFF"
		b.Image = on and B_PLAY or B_OFF
	end
	show()
	player:GetAttributeChangedSignal(attr):Connect(show)
	b.Activated:Connect(function()
		if cam then
			player:SetAttribute(attr, player:GetAttribute(attr) ~= true)
		else
			player:SetAttribute(attr, player:GetAttribute(attr) == false)
		end
	end)
end
row(10, "音楽", "HA_Music")
row(76, "画面のゆれ", "HA_Shake")
row(142, "カメラ", "HA_Cam3D", true)
local again = plate(set, "オープニングを見る", B_SET, { Size = UDim2.fromOffset(256, 60), Position = UDim2.fromOffset(10, 212) })
local back = plate(set, "もどる", B_OFF, { Size = UDim2.fromOffset(130, 60), Position = UDim2.fromOffset(268, 212) })
local started = false
play.Activated:Connect(function()
	started = true
end)
again.Activated:Connect(function()
	player:SetAttribute("HA_Replay", true)
	started = true
end)
setB.Activated:Connect(function()
	home.Visible, set.Visible = false, true
end)
back.Activated:Connect(function()
	home.Visible, set.Visible = true, false
end)

-- 火の粉
local sparks = {}
for i = 1, 16 do
	local s = new("Frame", { Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = i % 3 == 0 and GREEN or Color3.fromRGB(255, 150, 50), BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 11 }, menu)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, s)
	sparks[i] = { f = s, x = math.random(), v = 0.06 + math.random() * 0.1, p = math.random(), r = 2 + math.random() * 4 }
end

local function fit()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1000, 600)
	colSc.Scale = math.clamp(math.min(vp.Y / 600, vp.X / 1250), 0.4, 1.5)
	-- 左の 空いて いる ところの まん中（せまい 画面では 端から はみ出さない）
	col.Position = UDim2.new(0, math.max(vp.X * 0.21, 255 * colSc.Scale + 10), 0.55, 0)
	tsc.Scale = math.clamp(math.min(vp.Y / 620, vp.X / 900), 0.45, 1.2)
end
fit()
-- 画面の 大きさが きまる・かわる たびに あわせる
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
end
gui.Parent = player:WaitForChild("PlayerGui")

-- 絵が とどいたら ふわっと 出す
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ key, TOP, BANNER, B_PLAY, B_SET, B_OFF })
	end)
	TweenService:Create(key, TweenInfo.new(0.7), { ImageTransparency = 0 }):Play()
	pcall(function()
		ContentProvider:PreloadAsync({ art, IMG, WIPE })
	end)
	TweenService:Create(art, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
end)

-- 「プレイ」を おすまで（絵は ゆっくり 近づく）
while not started do
	local t = os.clock()
	keySc.Scale = 1.06 + math.sin(t * 0.22) * 0.04
	playSc.Scale = playSc.Scale < 1 and playSc.Scale or 1.02 + math.sin(t * 3.2) * 0.02
	for _, s in sparks do
		local k = (s.p + t * s.v) % 1
		s.f.Position = UDim2.fromScale(s.x + math.sin(t + s.p * 9) * 0.02, 1.02 - k)
		s.f.Size = UDim2.fromOffset(s.r, s.r)
		s.f.BackgroundTransparency = 0.25 + k * 0.75
	end
	task.wait()
end
menu:Destroy()

local t0 = os.clock()
local MIN, MAX = 1, 20
local shown = 0
while true do
	-- ロビーで すぐ 見える 絵だけ まつ（のこりは うしろで 読む。ArtLoad）
	local artK = tonumber(player:GetAttribute("HA_Art")) or 0
	local ready = game:IsLoaded() and player:GetAttribute("HA_Ready") == true and artK >= 1
	local t = os.clock() - t0
	-- ゲージ：はじめの 1割は じゅんび、のこりは 絵の 読みこみ
	local goal = ready and 1 or math.min(0.1, t / 20) + artK * 0.88
	fill.Size = UDim2.fromScale(fill.Size.X.Scale + (goal - fill.Size.X.Scale) * 0.15, 1)
	shown = math.max(shown, math.floor(fill.Size.X.Scale * 100))
	txt.Text = "LOADING " .. shown .. "%"
	if (ready and t >= MIN and fill.Size.X.Scale > 0.97) or t > MAX then
		break
	end
	task.wait()
end
fill.Size = UDim2.fromScale(1, 1)
txt.Text = "READY!"
task.wait(0.25)
player:SetAttribute("HA_Go", true)
task.wait(0.1)
-- フェードアウト
for _, d in gui:GetDescendants() do
	local goal: { [string]: any } = {}
	if d:IsA("Frame") then
		goal.BackgroundTransparency = 1
	elseif d:IsA("ImageLabel") then
		goal.ImageTransparency = 1
	elseif d:IsA("TextLabel") then
		goal.TextTransparency = 1
	elseif d:IsA("UIStroke") then
		goal.Transparency = 1
	end
	if next(goal) then
		TweenService:Create(d :: any, TweenInfo.new(0.45), goal):Play()
	end
end
task.wait(0.5)
gui:Destroy()
