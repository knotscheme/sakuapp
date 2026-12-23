--!strict
-- 起動時の ロード画面（ReplicatedFirst から いちばん先に 出す）
-- ClientInit が じゅんび できたら プレイヤーの 属性 HA_Ready を たてる → ここが きえる
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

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

local function fit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1000, 600)
	tsc.Scale = math.clamp(math.min(vp.Y / 620, vp.X / 900), 0.45, 1.2)
end
fit()
gui.Parent = player:WaitForChild("PlayerGui")

-- 絵が とどいたら ふわっと 出す
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync({ art, IMG, BANNER, WIPE })
	end)
	TweenService:Create(art, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
end)

local t0 = os.clock()
local MIN, MAX = 2.2, 40
local shown = 0
while true do
	-- 絵も ぜんぶ 読みおわるまで まつ（とちゅうで あらい 絵が 出ない ように）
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
